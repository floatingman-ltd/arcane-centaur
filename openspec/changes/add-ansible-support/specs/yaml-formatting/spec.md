## MODIFIED Requirements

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
