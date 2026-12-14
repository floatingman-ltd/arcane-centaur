# yaml-lsp Specification

## Purpose
Defines YAML language-server support: `yamlls` registered through the native `vim.lsp` API with the shared `on_attach`, supplying hover, code actions, alias-to-anchor definition, structural diagnostics, and validation against a JSON schema chosen by a `# yaml-language-server: $schema=` modeline or the SchemaStore catalogue. It stays off `yaml.ansible` buffers, leaving them to an Ansible server, and its own formatter is disabled so that `yaml-formatting` is the only one.
## Requirements
### Requirement: yamlls is configured as the YAML language server
The configuration SHALL register `yamlls` in `lua/config/lsp.lua` with `vim.lsp.config` using the shared `on_attach` and `capabilities`, and SHALL enable it with `vim.lsp.enable("yamlls")`, keeping `nvim-lspconfig`'s default filetypes, root marker and telemetry setting.

#### Scenario: Server attaches to a YAML buffer
- **WHEN** a `.yaml` or `.yml` file is opened and `yaml-language-server` is on `$PATH`
- **THEN** `yamlls` SHALL appear in `vim.lsp.get_clients({ bufnr = 0 })`
- **AND** the shared `on_attach` keymaps (`gd`, `K`, `gr`, `<leader>ca`, `[d`, `]d`) SHALL be set for that buffer

#### Scenario: Syntax errors are reported
- **WHEN** a YAML buffer contains a syntax error, such as a mapping key indented inconsistently with its siblings
- **THEN** `yamlls` SHALL publish a diagnostic on that line

#### Scenario: Missing server does not block editing
- **WHEN** `yaml-language-server` is not installed
- **THEN** a YAML file SHALL open and save normally, with no error beyond Neovim's own LSP start-up message

### Requirement: yamlls attaches only to plain YAML filetypes
`yamlls` SHALL NOT attach to a buffer whose filetype is `yaml.ansible`, so that a later Ansible language server is the only server on Ansible buffers.

#### Scenario: Compound Ansible filetype gets no yamlls
- **WHEN** a YAML buffer's filetype is set to `yaml.ansible`
- **THEN** no `yamlls` client SHALL be attached to that buffer

### Requirement: yamlls formatting is disabled
The `yamlls` configuration SHALL set `settings.yaml.format.enable = false`, so YAML has one formatter, the one defined by `yaml-formatting`.

#### Scenario: LSP format request does not reformat
- **WHEN** `vim.lsp.buf.format({ name = "yamlls" })` is called in a YAML buffer
- **THEN** the buffer SHALL NOT be changed by `yamlls`

### Requirement: Schema validation for well-known YAML files
`yamlls` SHALL validate a YAML file against a JSON schema when one is associated with it, either by a `# yaml-language-server: $schema=...` modeline or by `yamlls`'s SchemaStore catalogue lookup (design D4).

#### Scenario: Modeline schema is applied
- **WHEN** a YAML file's first line is a `# yaml-language-server: $schema=<url>` modeline and the file violates that schema
- **THEN** `yamlls` SHALL publish a schema diagnostic

#### Scenario: GitHub workflow validates without a modeline
- **WHEN** a file under `.github/workflows/` contains a key the workflow schema does not allow, and the SchemaStore catalogue is reachable
- **THEN** `yamlls` SHALL publish a schema diagnostic for that key

