# claudecode-session Specification

## Purpose
Provides a persistent, editor-aware Claude Code session through `coder/claudecode.nvim`, which speaks the WebSocket MCP protocol so the running `claude` CLI can see the buffers you are working in — session toggle and focus, adding a buffer as context, sending a visual selection, and accepting or rejecting a proposed diff, all under the `<leader>gc` group.

Two constraints shape the configuration as much as the features do. It uses Neovim's native terminal provider rather than pulling in `snacks.nvim`, and it stays entirely out of the `<leader>a` namespace, which belongs to avante. A keymap collision between two AI assistants is precisely the failure this capability is written to prevent.

It coexists with the one-shot `claude_cli` commands rather than replacing them: the session is for sustained work, while `<leader>gcs` and `<leader>gce` remain for a single question about the buffer in front of you.
## Requirements
### Requirement: Editor-aware Claude Code session via MCP
A persistent, editor-aware Claude session SHALL be provided by `coder/claudecode.nvim` over the WebSocket MCP protocol, exposing session toggle/focus, context add, selection send, and diff accept/reject, with maps under the `<leader>gc` "Claude" group.

#### Scenario: Start and connect a session
- **WHEN** the user presses `<leader>gcc`
- **THEN** a Claude Code session SHALL start in a terminal and the `claude` CLI SHALL connect to the plugin's MCP server

#### Scenario: Send a selection as context
- **WHEN** the user visually selects lines and presses `<leader>gcv`
- **THEN** the selection SHALL be sent to the running Claude session as context

#### Scenario: Accept or reject a proposed diff
- **WHEN** Claude proposes a diff and the user presses `<leader>gca` or `<leader>gcr`
- **THEN** the diff SHALL be accepted (applied) or rejected (discarded) respectively

### Requirement: Snacks-free, no avante-namespace collision
claudecode.nvim SHALL be configured to use Neovim's native terminal provider and SHALL NOT introduce a snacks.nvim dependency, and its keymaps SHALL NOT use the `<leader>a` (avante) prefix.

#### Scenario: No snacks dependency
- **WHEN** plugins are synced after this change
- **THEN** `:Lazy` SHALL NOT list snacks.nvim as a newly installed dependency

#### Scenario: Avante maps preserved
- **WHEN** the user presses `<leader>aa` or `<leader>ao` (the config's avante maps; the Claude provider map `<leader>ac` is intentionally disabled)
- **THEN** avante SHALL respond exactly as before, and no claudecode / `ClaudeCode` map SHALL occupy the `<leader>a` namespace

### Requirement: One-shot claude_cli commands preserved
The existing `claude_cli` one-shot integration SHALL continue to work alongside the session integration.

#### Scenario: Suggest/Explain still work
- **WHEN** the user presses `<leader>gcs` or `<leader>gce`
- **THEN** `:ClaudeSuggest` / `:ClaudeExplain` SHALL run `claude -p` and show the result in a floating window, exactly as before this change

### Requirement: claudecode.nvim loads only when Claude is selected
`coder/claudecode.nvim` SHALL load, and its `<leader>gcc/gcf/gcb/gcv/gca/gcr` maps SHALL be bound, only when `config.ai_agent` selects Claude.

#### Scenario: Claude selected
- **WHEN** `$NVIM_AI_AGENT` is unset
- **THEN** `<leader>gcc` SHALL toggle a Claude Code session exactly as before this change

#### Scenario: Copilot selected
- **WHEN** `NVIM_AI_AGENT=copilot`
- **THEN** `:ClaudeCode` SHALL NOT exist and none of claudecode's maps SHALL be bound

