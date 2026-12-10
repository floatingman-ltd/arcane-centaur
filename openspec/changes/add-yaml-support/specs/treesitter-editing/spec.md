## MODIFIED Requirements

### Requirement: Syntax highlighting active for supported non-core languages

The configuration SHALL enable treesitter syntax highlighting for F#, C#, Haskell, Lua and YAML buffers by starting the core highlighter for those filetypes.

#### Scenario: Highlight attaches in an F# buffer
- **WHEN** a `.fsx`/`.fs` file is opened and its parser is installed
- **THEN** `vim.treesitter.highlighter.active[bufnr]` is non-nil for that buffer

#### Scenario: Highlight attaches in a C# buffer
- **WHEN** a `.cs` file is opened and its parser is installed
- **THEN** `vim.treesitter.highlighter.active[bufnr]` is non-nil for that buffer

#### Scenario: Highlight attaches in a YAML buffer
- **WHEN** a `.yaml` or `.yml` file is opened and the `yaml` parser is installed
- **THEN** `vim.treesitter.highlighter.active[bufnr]` is non-nil for that buffer
- **AND** because `nvim-treesitter` ships `queries/yaml/indents.scm`, `indentexpr` SHALL be the treesitter indent expression
