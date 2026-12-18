## MODIFIED Requirements

### Requirement: Syntax highlighting active for supported non-core languages

The configuration SHALL enable treesitter syntax highlighting for F#, C#, Haskell, Lua, YAML and Ansible (`yaml.ansible`) buffers by starting the core highlighter for those filetypes. An Ansible buffer SHALL use the `yaml` parser.

#### Scenario: Highlight attaches in an F# buffer
- **WHEN** a `.fsx`/`.fs` file is opened and its parser is installed
- **THEN** `vim.treesitter.highlighter.active[bufnr]` is non-nil for that buffer

#### Scenario: Highlight attaches in a C# buffer
- **WHEN** a `.cs` file is opened and its parser is installed
- **THEN** `vim.treesitter.highlighter.active[bufnr]` is non-nil for that buffer

#### Scenario: Highlight attaches in a YAML buffer
- **WHEN** a `.yaml` or `.yml` file is opened and the `yaml` parser is installed
- **THEN** `vim.treesitter.highlighter.active[bufnr]` is non-nil for that buffer
- **AND** `indentexpr` SHALL be the runtime's `GetYAMLIndent(v:lnum)`, not the treesitter indent expression, under the exception in "Treesitter indentation only where a query exists"

#### Scenario: Highlight attaches in an Ansible buffer
- **WHEN** a file detected as `yaml.ansible` is opened and the `yaml` parser is installed
- **THEN** `vim.treesitter.highlighter.active[bufnr]` is non-nil for that buffer, with the `yaml` language
- **AND** `indentexpr` SHALL be the runtime's `GetYAMLIndent(v:lnum)`, under the same exception as YAML

### Requirement: Treesitter indentation only where a query exists

Treesitter indentation SHALL be enabled for a filetype only when `nvim-treesitter` ships an `indents.scm` query for that filetype's language and the filetype is not listed as keeping its runtime indent. Where no query exists, `indentexpr` SHALL be left unset so the filetype's own indent handling applies — `'lisp'` and `lispwords` in the Lisp-family ftplugins, and `autoindent`/`smartindent` elsewhere.

The check SHALL be performed at runtime against the queries actually present, rather than against a hardcoded list of filetypes, so it remains correct as queries are added or removed upstream. Because filetype and treesitter language names differ (`lisp` is `commonlisp`, `janet` is `janet_simple`, `cs` is `c_sharp`), the filetype SHALL be resolved to its language before the query is looked up.

A filetype MAY be listed as keeping its runtime indent only where its runtime `indentexpr` was measured indenting a common edit better than the treesitter query. Each listed filetype SHALL carry the measurement and the gap it accepts in a comment beside the list. YAML is listed, and so is `yaml.ansible`, which is YAML parsed by the same query: the query gives no indent after a bare mapping key (`key:` with no value yet), where `GetYAMLIndent(v:lnum)` indents it. The accepted gap is that `GetYAMLIndent(v:lnum)` gives no indent after a key with an anchor (`key: &anchor`), where the query does.

#### Scenario: A filetype with an indent query gets treesitter indenting
- **WHEN** a Lua buffer is opened
- **THEN** `indentexpr` SHALL be set to the treesitter indent expression

#### Scenario: A filetype without an indent query is left alone
- **WHEN** a C# or Haskell buffer is opened
- **THEN** `indentexpr` SHALL be empty
- **AND** pressing Enter on an indented line SHALL produce a new line at the same indent, via `autoindent`/`smartindent`

#### Scenario: Lisp-family indent configuration is not suppressed
- **WHEN** a Common Lisp, Clojure, Scheme or Janet buffer is opened
- **THEN** `indentexpr` SHALL be empty
- **AND** the `'lisp'` option set by that filetype's ftplugin SHALL govern indentation
- **AND** the `lispwords` entries added for Common Lisp SHALL take effect

#### Scenario: Filetype names are resolved to language names
- **WHEN** the query lookup is performed for the `lisp`, `janet` or `cs` filetypes
- **THEN** it SHALL resolve them to `commonlisp`, `janet_simple` and `c_sharp` respectively before checking for a query

#### Scenario: The rule follows upstream rather than a fixed list
- **WHEN** `nvim-treesitter` adds an `indents.scm` for a language already in use and not listed as keeping its runtime indent
- **THEN** that filetype SHALL gain treesitter indenting with no configuration change

#### Scenario: YAML keeps its runtime indent
- **WHEN** a YAML buffer is opened and the `yaml` parser is installed
- **THEN** treesitter highlighting SHALL be active and `indentexpr` SHALL be `GetYAMLIndent(v:lnum)`
- **AND** pressing `o` on a line `key:` with no value SHALL indent the new line by one level
