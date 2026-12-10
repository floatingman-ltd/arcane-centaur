## ADDED Requirements

### Requirement: YAML files are formatted with yamlfmt on save
The configuration SHALL add `yaml = { "yamlfmt" }` to `conform.nvim`'s `formatters_by_ft` and `yaml` to its `ft` lazy-load list, so that YAML buffers are formatted with `yamlfmt` on save.

#### Scenario: Format on save triggers yamlfmt
- **WHEN** the user saves a YAML file with inconsistent indentation and `yamlfmt` is on `$PATH`
- **THEN** `yamlfmt` SHALL reformat the buffer before write, within the 2000 ms timeout

#### Scenario: Manual format keybinding works for YAML
- **WHEN** the user presses `<leader>f` in a YAML buffer
- **THEN** `conform.format({ async = true })` SHALL run `yamlfmt` on the buffer

#### Scenario: Missing yamlfmt does not block save
- **WHEN** `yamlfmt` is not installed
- **THEN** the file SHALL be saved without formatting

### Requirement: Formatting does not change the document's data
Formatting SHALL change layout only. The parsed data of a YAML file SHALL be identical before and after a format, comments SHALL be kept, and single blank lines separating blocks SHALL be kept.

#### Scenario: Parsed data is unchanged
- **WHEN** a multi-document YAML file containing comments, block scalars and quoted strings is saved
- **THEN** parsing the file before and after the save SHALL yield equal data

#### Scenario: Blank lines between blocks survive
- **WHEN** a YAML file with a single blank line between top-level keys is saved
- **THEN** that blank line SHALL still be present after formatting

### Requirement: YAML tools are pinned and installed by make
`yamlfmt` and `yaml-language-server` SHALL be pinned in `mise/yaml.toml` and installed by a `make yaml` target that follows the existing mise group pattern, and `make doctor` SHALL report both.

#### Scenario: make yaml installs both tools
- **WHEN** `make yaml` is run on a host with mise installed
- **THEN** `yamlfmt` and `yaml-language-server` SHALL resolve through the mise shims at the pinned versions
- **AND** `mise/yaml.toml` SHALL be copied into `~/.config/mise/conf.d/` only after both install

#### Scenario: Fresh host install
- **WHEN** `make test-fresh TEST_TARGETS="install yaml"` is run
- **THEN** it SHALL complete without error
