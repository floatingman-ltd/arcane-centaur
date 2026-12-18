## ADDED Requirements

### Requirement: The Language Setup matrix lists Ansible
`docs/modules/ROOT/pages/languages/setup.adoc` SHALL carry an Ansible row and section stating its language server (`ansible-language-server`), that Ansible and `ansible-lint` run in the pinned `community-ansible-dev-tools` image, its formatter (`yamlfmt`, shared with YAML), its treesitter parser (`yaml`), and the `make ansible` target with the pinned server version and image tag.

#### Scenario: Reader consults the setup matrix
- **WHEN** a reader looks up Ansible in the Language Setup page
- **THEN** the row SHALL name `ansible-language-server`, the image, `yamlfmt` and the `yaml` parser
- **AND** the section SHALL state the `make ansible` target, the pinned server version and the image tag

#### Scenario: Guide and cheatsheet are registered in the nav
- **WHEN** a reader browses `nav.adoc`
- **THEN** `languages/ansible.adoc` and `languages/ansible-cheatsheet.adoc` SHALL both appear
- **AND** they SHALL follow the Guide-then-Cheatsheet pairing every other language uses
