# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

This is a personal Neovim configuration ("arcane-centaur" / "Magical NeoVIM") targeting **Neovim ≥ 0.12**, geared toward REPL-driven development, AI assistance, and AsciiDoc/Antora documentation tooling. There is no build system — it is loaded by Neovim at startup.

## Architecture

`init.lua` loads, in order: `options` → `loader` → `keymaps` → `config.lsp`, then sets up the selected AI agent's one-shot commands (`config.claude_cli`, or `config.copilot_cli` + `config.copilot_session`) and `config.openspec.setup()`.

- **`lua/loader/init.lua`** — bootstraps lazy.nvim (clones it on first launch) and imports all plugin specs via `{ import = "plugins" }`. `checker.enabled = true`, so lazy auto-checks for plugin updates.
- **`lua/plugins/`** — one file per plugin group, each returning a lazy.nvim spec table. Everything here is auto-imported; you never register a new file by hand. `lua/plugins/init.lua` holds bare-string specs for plugins needing no config.
- **`lua/config/`** — non-plugin Lua modules (LSP, terminal capability detection, and feature integrations like `claude_cli`, `openspec`, `jira`, `confluence`, `marp`, `mdpreview`). Modules that need bootstrapping expose `M.setup()` and are wired in from `init.lua`.
- **`after/ftplugin/<ft>.lua`** — filetype-specific overrides (indent, `<localleader>` REPL/eval maps, extra keymaps). Loaded automatically by Neovim's runtime for each filetype.

Lazy-loading is filetype-driven: plugins use lazy.nvim's `ft = { ... }` field so language tooling (Lisp/Clojure/Scheme/Fennel, F#, Haskell, Janet) loads only when you open those files.

## Key conventions

- **Leader keys**: `<leader>` is Space (global maps in `lua/keymaps.lua`); `<localleader>` is `,` (per-filetype REPL/eval maps in `after/ftplugin/`). All keymaps set a `desc` — which-key surfaces them.
- **which-key labels**: a plugin keymap without a `desc` shows in the which-key popup as its raw rhs. `lua/plugins/which-key.lua` fills the gap: `<Plug>(plugin_action)` names are turned into `plugin: action` by a `replace.desc` rule passed through `opts` (which-key rebuilds its options at load, so mutating the config table after `setup()` is lost), other maps are labelled with `owned_by()`, and prefixes with `group()`. Both check `maparg` at display time, so a label never covers another plugin's map on the same key or a map that is itself the prefix.
- **Keymap registration**: plugin keymaps normally go in the lazy spec's `keys` field. **Exception**: a `<leader>` map whose keystrokes traverse a native operator (e.g. visual `<leader>gcv` → `gc` comment) must be bound **eagerly** in the spec's `init` via `vim.keymap.set` (keep `cmd`/`ft` lazy-load). A lazy `keys` map is only created when the plugin loads — *after* which-key builds its triggers — so on fast input the prefix isn't held and the keys fall through to the native operator. See `lua/plugins/claudecode.lua`.
- **LSP**: every server shares one `on_attach` in `lua/config/lsp.lua`. Add servers there with `lspconfig.<server>.setup{ on_attach = on_attach }`.
- **Formatting**: `lua/plugins/conform.lua` does format-on-save; add filetypes to its `formatters_by_ft`. F# uses `lsp_format = "prefer"`.
- **Terminal capabilities**: branch on `lua/config/terminal.lua`'s flags (`has_nerd_font`, `has_undercurl`, `name`) rather than hardcoding terminal-specific behavior.
- **Neovim 0.12 plugin API drift**: this config targets 0.12, and plugins calling private treesitter or decoration APIs crash there. The fix is usually already on the plugin's `main`/`master` **ahead of any tagged release**, so pinning to a release can be the thing keeping you broken — check upstream `main` before concluding a plugin is incompatible. Bit `nvim-treesitter` and `trouble.nvim`.
- **Before proposing a plugin or approach**, check `recommendations/tried-and-backed-out.md` — it records what was adopted here and then removed, and why (e.g. rest.nvim failed to install via LuaRocks; glow orphans words when wrapping). Add to it whenever something is backed out.
- **Colorscheme**: TokyoNight; change the `style` variable at the top of `lua/plugins/colorscheme.lua`.
- **Diagnostics panel**: `folke/trouble.nvim` v3 (`lua/plugins/trouble.lua`) provides `<leader>x` maps for project/buffer diagnostics, symbols, LSP refs, quickfix, and loclist. Native `[d`/`]d`/`<leader>e` are preserved.
- **TODO annotations**: `folke/todo-comments.nvim` (`lua/plugins/todo-comments.lua`) highlights `TODO`/`FIXME`/`HACK`/`NOTE`/`WARN`; list via `<leader>xT` (fzf-lua) or `<leader>xt` (trouble). `]t`/`[t` remain vim-unimpaired tag navigation.
- **Debugging**: `nvim-dap` + `nvim-dap-ui` (`lua/plugins/dap.lua`) with function-key maps (`<F5>`/`<F9>`/`<F10>`/`<F11>`/`<F12>`/`<S-F5>`) and `<leader>b` group. netcoredbg auto-registered by easy-dotnet; haskell-tools auto-discovers Haskell DAP configs.
- **easy-dotnet**: `GustavEikaas/easy-dotnet.nvim` (`lua/plugins/dotnet.lua`, `ft = cs/fsharp`) — solution management, test runner, netcoredbg DAP registration. `lsp.enabled = false` (roslyn.nvim owns C# LSP). `<localleader>tt`/`tr`/`tb` in C# and F# ftplugins.

## Language support

| Language | LSP | REPL/eval |
|---|---|---|
| Common Lisp | — | Conjure + Swank (port 4005) |
| Clojure / Scheme / Fennel / Janet | — | Conjure built-in |
| F# | `fsautocomplete` | iron.nvim → `dotnet fsi` |
| Haskell | haskell-language-server | haskell-tools → GHCi |

## AI assistance

**One agent per machine, chosen by `$NVIM_AI_AGENT`** (`lua/config/ai_agent.lua`): unset or `claude` selects Claude, `copilot` selects GitHub Copilot. Only the selected agent's plugins (`cond`), commands and `<leader>gc` maps exist, and the which-key `<leader>gc` label follows it. Copilot surfaces: `lua/config/copilot_session.lua` (the `copilot` CLI in a terminal split on `gcc/gcf/gcb/gcv`, no `gca/gcr`), `lua/config/copilot_cli.lua` (`gcs/gce`), and `lua/plugins/copilot.lua` (copilot.vim inline completion). Avante has no Copilot provider: tagged avante releases read Copilot's token only from `apps.json`/`hosts.json`, which copilot.vim 1.59 no longer writes (it uses `auth.db`). The research popup is not gated and uses `claude` on both. Test both paths: `NVIM_AI_AGENT=copilot nvim` on a Claude machine exercises the Copilot wiring, though this laptop's Copilot account is policy-blocked from making requests.

- **`lua/config/claude_cli.lua`** — `:ClaudeSuggest` / `:ClaudeExplain` (`<leader>gcs` / `<leader>gce`). These shell out to the `claude` CLI via `claude -p <prompt>` (`vim.system`) and show the result in a floating scratch window — they rely on Claude Code's own auth and the `claude` binary being on `$PATH`, **not** on `ANTHROPIC_API_KEY`.
- **`lua/plugins/claudecode.lua`** — `coder/claudecode.nvim`: persistent, editor-aware Claude Code session via WebSocket MCP (`<leader>gcc` toggle, `gcf` focus, `gcb` add buffer, `gcv` send selection, `gca`/`gcr` accept/reject diff). Uses native terminal provider (no snacks). Coexists with `claude_cli`; both use the same `claude` binary (Claude Code auth, not `ANTHROPIC_API_KEY`).
- **`lua/plugins/avante.lua`** — Avante.nvim chat, **Ollama-only** (offline, small `qwen2.5:0.5b` model): `<leader>aa` open with current provider, `<leader>ao` (re)select ollama and open. The Claude/Anthropic provider is intentionally disabled (subscription-OAuth ToS risk); re-enable via an API key per the avante guide if needed.

OpenCode has been removed, and Copilot is now a per-machine option rather than the default; the OpenSpec/feature workflows now live as Claude Code skills in `.claude/skills/` (see below).

## OpenSpec (spec-driven workflow)

This repo uses **OpenSpec** (`openspec/`, `schema: spec-driven`) to drive changes. Capabilities are documented as specs under `openspec/specs/<capability>/`, change proposals live in `openspec/changes/` and are moved to `openspec/changes/archive/` once shipped. `lua/config/openspec.lua` provides in-editor commands. When making a substantive feature change, check whether an OpenSpec proposal/spec is expected for it.

The OpenSpec and project workflows are also available as Claude Code skills in **`.claude/skills/`** — invoke them as slash commands: `/openspec-propose`, `/openspec-apply-change`, `/openspec-continue-change`, `/openspec-verify-change`, `/openspec-archive-change`, `/openspec-explore`, `/openspec-sync-specs`, `/openspec-onboard`, plus `/add-neovim-feature`.

### In-flight changes are mirrored on `main`

Change artifacts for work that is still on a branch are **copied onto `main` as well**, so `openspec list` and a plain `ls openspec/changes/` show everything in flight without having to know which branches exist. Decided 2026-09-11, after a paused change spent a fortnight discoverable only to someone who already knew its branch name.

**The branch copy is authoritative.** The mirror is a snapshot for discovery; read task state, and any decision, from the branch rather than from `main`.

> **Corrected 2026-09-11, the same day this was written.** The original note claimed `tasks.md` would be the file that drifts, with `proposal.md`, `design.md` and the specs stable by comparison. `design.md` drifted first, when `add-terraform-support`'s D4 was settled on the branch — and it matters more than a checkbox would, because a stale checkbox is visibly stale whereas a stale *decision* reads as current. **Refresh the mirror whenever a branch commit changes an artifact, not only when a change merges.**

Keep the copies byte-identical. Editing the mirror is how the two versions start disagreeing, and a conflict at merge time is the cheap outcome — a silently stale plan is the expensive one. When a change merges, git reconciles the two copies on its own; when it archives, the move to `openspec/changes/archive/` resolves the duplication entirely.

### Archive gotchas

`openspec archive` has three behaviours worth knowing before you run it:

- **It leaves a placeholder Purpose** on every capability it creates: `TBD - created by archiving change <name>. Update Purpose after archive.` Deltas operate on requirements, not Purpose prose, so archiving can never fill it in. **Write it by hand immediately.** 14 specs accumulated the placeholder because nobody did; all 14 were written on 2026-09-11 and the count is now zero. It took one pass to clear and one archive to recreate, so the discipline matters more than the backlog did.
- **It does not touch existing Purpose prose either.** A change that overturns something a Purpose asserts leaves that Purpose stating the opposite of its own requirements. `code-folding` and `fsharp-lsp` both had to be corrected by hand for exactly this.
- **It aborts on legacy specs missing `## Purpose`, and is not atomic** — it partial-writes specs before aborting, so a failed archive can leave the tree half-updated. Check `git status` after a failure rather than assuming nothing happened.

Deferred verification across all changes is inventoried in **`openspec/DEFERRED_VERIFICATION.md`** — read it before claiming validation is complete for the repository as a whole, and add to it whenever a box is ticked on programmatic evidence with a human check deferred.

## Documentation

**AsciiDoc under `docs/modules/ROOT/pages/` is the source of truth** (Antora site). The only Markdown in the repo is the root `readme.md` (metadata + link to the hosted site). Pages are organized by area: `languages/`, `editor/`, `ai/`, `content/`, `tooling/`, `other/`. Each guide typically has a matching `*-cheatsheet.adoc`. The nav is `docs/modules/ROOT/nav.adoc` — add an `xref:` entry there when you add a page.

AsciiDoc filetype in-editor is **`asciidoctor`** (not `asciidoc`) — registered by `lua/plugins/asciidoc.lua` via `vim.filetype.add`. All `after/ftplugin/` and filetype-keyed config must use `asciidoctor`. Syntax/folding: `habamax/vim-asciidoctor`. In-buffer `markview.nvim` rendering was **deferred** (it needs `cathaysia/tree-sitter-asciidoc`, which is absent from nvim-treesitter master) — there is no `markview`/`<localleader>mv` toggle; re-enable when the grammar is available. Docker/Antora preview: `after/ftplugin/asciidoctor.lua`.

**User-visible changes must update the matching docs** (new/changed plugin → the relevant `languages|editor|ai|content|tooling` guide + cheatsheet; new keybinding → the relevant cheatsheet; new language → a new guide + cheatsheet + nav entries).

Build the docs site locally (requires Docker; output goes to `build/site/`, gitignored):

```sh
./docker/antora/run.sh antora-playbook.yml
```

## Validation

No CI, no test suite — validation is manual. Syntax-check all Lua from the repo root:

```sh
find . -name '*.lua' -print0 | xargs -0 luac -p
```

If `luac` is unavailable, run `:luafile %` / `:source %` inside Neovim, or `lua -e 'loadfile("<file>")()'` per file.

**Manual verification before push/PR is required for every change that touches runtime behavior**
(plugin configs, keymaps, LSP/treesitter/formatter wiring — not pure docs-only changes). Before
pushing a branch or raising a PR:

1. Add a dedicated section to `openspec/TEST_PLAN.md` for the change (`## Change · <name>`, branch
   name, prerequisites, then numbered `Prepare` / `Validate` / `Raise PR & merge` / `Post-merge`
   subsections — follow the structure of the existing `Change NN`/`Hotfix` sections there).
2. Walk through each validation step **interactively in a live Neovim session** — headless/scripted
   checks (`luac -p`, `:messages` capture) are a useful first pass but do not substitute for this;
   they can miss things like actual rendered highlight colors or real keystroke timing.
3. Check off each `- [ ]` as `- [X]` only once genuinely confirmed (not before). Log any defect found
   and its fix inline (blockquote `>` note), the way `§8.3` documents the `<leader>gcv` race-condition
   fix.
4. Only push / raise the PR once every validation step for the change is checked off.

This is the repo's standing practice — see the `Change 03`–`Change 08` and `Hotfix` sections in
`openspec/TEST_PLAN.md` for the expected level of detail.

## Dependencies: containers first

**Services run in Docker. Do not reach for a native install as the fallback — fix the container instead.** Ollama, Antora, PlantUML, MARP and the Lisp REPL containers all follow this, and it is why `docker/` exists.

The line is not "everything in a container", and `add-terraform-support` is where it had to be drawn precisely. Two categories sit outside it:

- **Editor machinery runs natively.** Language servers and formatters that the editor spawns to function — `lua-language-server`, `marksman`, `fsautocomplete`, `stylua`, `terraform-ls` — are on the host. Containerising them buys nothing and costs start-up latency on every keystroke-adjacent operation.
- **Host CLIs the editor merely calls** — `ripgrep`, `fzf`, `tmux`, `git` — are documented prerequisites in `getting-started.adoc`.

**The tool being *operated* is containerised**, even when a language's tooling surrounds it. `terraform` is the worked example: the CLI runs in a pinned `hashicorp/terraform` image behind a wrapper on `$PATH`, while `terraform-ls` — the language server — stays native.

That split has a consequence worth knowing before repeating it. A native process invoking a containerised CLI must agree with it on what a path means, so the wrapper mounts the working directory **at the same path inside and out** (`-v "$PWD:$PWD" -w "$PWD"`) and drops to the invoking user (`--user`). A renamed mount such as `-w /work` breaks absolute paths — measured failing on 2026-09-11 — and without `--user` everything written is root-owned on the host. Budget for the latency too: a containerised format-on-save measured ~530-606 ms against conform's 2000 ms timeout, where a native binary is 10-30 ms.

## Host provisioning: make + mise

`make install` (root `Makefile`) provisions a host; `make doctor` reports and changes nothing; `make outdated` reports pins and plugins with newer releases and changes nothing; `make update` bumps the repo's `mise/*.toml` pins within their version line (major, or `0.minor` for `0.x`; `TOOL=<name>` to cross one) and updates `lazy-lock.json` with a headless `Lazy! update`; `make test-fresh` runs the install in a throwaway `ubuntu:24.04` container and is the check to run after changing either. Decided 2026-11-25 as the single install route; publishing the config as a lazy.nvim distribution was declined the same day (`recommendations/ideas.md`, *Declined*).

- **Release binaries are pinned in `mise/<group>.toml`** (`base`, `lazygit`, `lua`, `yaml`, `dotnet`) and installed by mise. Adding or bumping a host tool that ships a release binary is a line in one of these files, not a new Makefile recipe; `make update` writes the bump for you, and lists the docs lines that state the old version. Check the tool resolves with `mise registry <name>`; anything missing from the registry can use the `github:<owner>/<repo>` backend, as netcoredbg does, or `npm:<package>`, as yaml-language-server does. An `npm:` tool runs on the Node from `mise/base.toml`, which is active only after `make install`, so its target must check the `node` shim first (see `make yaml`).
- **A pin takes effect only when its target succeeds.** The target copies the group file into `~/.config/mise/conf.d/` after every pin in it is installed. Editing a pin file or checking out a branch changes nothing on the machine until then — do not replace the copy with a symlink; that was tried and a bad pin broke the tool machine-wide (design D13 of `add-makefile-installer`).
- **The Makefile pins only what mise cannot fetch:** mise itself, Roslyn, win32yank, the .NET SDK channels. Docs state both kinds of pin and must match them.

## GitHub CLI gotchas

Three behaviours that cost time on 2026-09-11 and will do so again, because each fails quietly rather than loudly.

- **`gh pr edit` is broken against this repo.** It queries `repository.pullRequest.projectCards`, which GitHub has sunset, and the GraphQL error **aborts the edit** rather than warning — the command appears to half-succeed and changes nothing. Verify after running it, or avoid it: `gh api -X PATCH repos/{owner}/{repo}/pulls/<n> -f title="..."` touches no project fields and works. Add `--jq .title` unless you want the whole PR object back.
- **`gh pr create --fill` only lifts a commit message when the branch has exactly one commit.** With two or more it falls back to the *branch name* as the title, producing things like `fix/configure lua ls workspace`. Pass `--title` explicitly whenever the branch has more than one commit — which, given the repo's split of implementation and test-plan commits, is most of the time.
- **`gh pr merge --delete-branch` silently skips its local half** when the local default branch has unpushed commits. It merges on the remote and deletes the remote branch, then cannot pull, and says nothing at all — no output, exit 0. The result reads as "nothing happened" and invites re-running it. Check `gh api .../pulls/<n> --jq .merged` and `git fetch` before concluding either way; the fix is `git pull --rebase`, which keeps this repo's linear history.

Long commands are also worth avoiding for a separate reason: anything long enough to wrap on paste arrives with the newline embedded. A PR title was set to `Give lua_ls the workspace\n  config it never had` exactly this way. Prefer `{owner}/{repo}` placeholders and short titles.

## Other tooling

- **`scripts/confluence_publish.sh`** — publish/pull a Markdown file to/from a Confluence page (`--pull`, `--comments`, `--force`); needs `CONFLUENCE_EMAIL` + related env vars. `lua/config/confluence.lua` / `lua/config/jira.lua` wrap Atlassian integration in-editor.
- **Serena MCP** (semantic code navigation) is configured for Claude Code at the user level in `~/.claude.json` (`serena start-mcp-server --context=claude-code --project-from-cwd` — it picks up `.serena/project.yml` in the repo root).
