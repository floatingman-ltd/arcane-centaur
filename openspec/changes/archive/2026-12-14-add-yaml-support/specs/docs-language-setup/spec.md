## ADDED Requirements

### Requirement: The Language Setup matrix lists YAML
`docs/modules/ROOT/pages/languages/setup.adoc` SHALL carry a YAML row and section stating its language server (`yaml-language-server`), its formatter (`yamlfmt`), its treesitter parser (`yaml`), and the `make yaml` target with the versions pinned in `mise/yaml.toml`.

#### Scenario: Reader consults the setup matrix
- **WHEN** a reader looks up YAML in the Language Setup page
- **THEN** the row SHALL name `yaml-language-server`, `yamlfmt` and the `yaml` parser
- **AND** the section SHALL state the `make yaml` target and the pinned versions

#### Scenario: Guide and cheatsheet are registered in the nav
- **WHEN** a reader browses `nav.adoc`
- **THEN** `languages/yaml.adoc` and `languages/yaml-cheatsheet.adoc` SHALL both appear
- **AND** they SHALL follow the Guide-then-Cheatsheet pairing every other language uses
