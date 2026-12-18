# yaml-formatting Specification

## Purpose
Defines how YAML, including Ansible YAML (`yaml.ansible`), is formatted: `yamlfmt` through `conform.nvim` on save and on `<leader>f`, changing layout only, so the parsed data, comments, single blank lines and folded-block line breaks survive a format. A project's own `.yamlfmt` applies whatever directory Neovim was started in, because the formatter runs from the buffer's directory. `yamlfmt` is the only YAML formatter; `yaml-lsp` turns the language server's off. `yamlfmt` and `yaml-language-server` are pinned in `mise/yaml.toml` and installed by `make yaml`, which refuses to run until the Node pinned in `mise/base.toml` is active.
## Requirements
### Requirement: YAML files are formatted with yamlfmt on save
The configuration SHALL add `yaml = { "yamlfmt" }` to `conform.nvim`'s `formatters_by_ft` and `yaml` to its `ft` lazy-load list, so that YAML buffers are formatted with `yamlfmt` on save. Ansible buffers (`yaml.ansible`) SHALL be formatted the same way, through the same `yaml` entry, and conform SHALL load for an Ansible buffer opened first in a session.

#### Scenario: Format on save triggers yamlfmt
- **WHEN** the user saves a YAML file with inconsistent indentation and `yamlfmt` is on `$PATH`
- **THEN** `yamlfmt` SHALL reformat the buffer before write, within the 2000 ms timeout

#### Scenario: Manual format keybinding works for YAML
- **WHEN** the user presses `<leader>f` in a YAML buffer
- **THEN** `conform.format({ async = true })` SHALL run `yamlfmt` on the buffer

#### Scenario: Missing yamlfmt does not block save
- **WHEN** `yamlfmt` is not installed
- **THEN** the file SHALL be saved without formatting

#### Scenario: Ansible file is formatted on save
- **WHEN** Neovim is started on a file detected as `yaml.ansible` with inconsistent indentation, and the file is saved
- **THEN** `yamlfmt` SHALL reformat the buffer before write

### Requirement: Formatting does not change the document's data
Formatting SHALL change layout only. The parsed data of a YAML file SHALL be identical before and after a format, comments SHALL be kept, and single blank lines separating blocks SHALL be kept.

#### Scenario: Parsed data is unchanged
- **WHEN** a multi-document YAML file containing comments, block scalars and quoted strings is saved
- **THEN** parsing the file before and after the save SHALL yield equal data

#### Scenario: Blank lines between blocks survive
- **WHEN** a YAML file with a single blank line between top-level keys is saved
- **THEN** that blank line SHALL still be present after formatting

#### Scenario: Merge keys and folded scalars keep their text
- **WHEN** a YAML file containing a `<<: *anchor` merge key and a folded `>` scalar is saved
- **THEN** the merge key SHALL NOT gain a `!!merge` tag
- **AND** the folded scalar's line breaks SHALL be kept

### Requirement: A project's own yamlfmt config applies
A `.yamlfmt` file in the directory of the file being formatted, or in one of its parents, SHALL apply regardless of Neovim's working directory. The options this configuration passes SHALL override only the keys they name.

#### Scenario: Project config found from outside the project
- **WHEN** Neovim's working directory is outside a project that has a `.yamlfmt` setting `indent: 4`, and a YAML file in that project is saved
- **THEN** the file SHALL be formatted with 4-space indentation
- **AND** single blank lines SHALL still be kept

### Requirement: YAML tools are pinned and installed by make
`yamlfmt` and `yaml-language-server` SHALL be pinned in `mise/yaml.toml` and installed by a `make yaml` target that follows the existing mise group pattern, and `make doctor` SHALL report both.

#### Scenario: make yaml installs both tools
- **WHEN** `make yaml` is run on a host with mise installed
- **THEN** `yamlfmt` and `yaml-language-server` SHALL resolve through the mise shims at the pinned versions
- **AND** `mise/yaml.toml` SHALL be copied into `~/.config/mise/conf.d/` only after both install

#### Scenario: make yaml before the base toolchain is active
- **WHEN** `make yaml` is run on a host where the Node pinned in `mise/base.toml` is not active
- **THEN** it SHALL stop before installing anything, with a message to run `make install` first

#### Scenario: Fresh host install
- **WHEN** `make test-fresh TEST_TARGETS="install yaml"` is run
- **THEN** it SHALL complete without error

