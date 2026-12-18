# ansible-filetype Specification

## Purpose
Defines which YAML files are Ansible: `lua/config/ansible.lua` sets the filetype `yaml.ansible` by path, on files in a role's `tasks`, `handlers`, `defaults`, `vars` or `meta` directory, under `playbooks`, `group_vars` or `host_vars`, and on any YAML file whose own directory holds an `ansible.cfg`. Everything else stays `yaml`, including a file name containing `playbook` (such as `antora-playbook.yml`) and a `tasks` directory outside a role. A modeline overrides detection either way. Every Ansible-specific behaviour, the language server, treesitter and formatting, keys off this filetype.

## Requirements
### Requirement: Ansible YAML is detected by path
The configuration SHALL set the filetype `yaml.ansible` on a `.yml` or `.yaml` file that sits in a role's `tasks`, `handlers`, `defaults`, `vars` or `meta` directory, under a `playbooks` directory, or under a `group_vars` or `host_vars` directory at any depth. The rules SHALL be registered in one module, `lua/config/ansible.lua`, through `vim.filetype.add`.

#### Scenario: Role task file
- **WHEN** a file at `roles/web/tasks/main.yml` is opened
- **THEN** its filetype SHALL be `yaml.ansible`

#### Scenario: Role defaults and handlers
- **WHEN** a file at `roles/web/defaults/main.yml` or `roles/web/handlers/main.yaml` is opened
- **THEN** its filetype SHALL be `yaml.ansible`

#### Scenario: Inventory variables
- **WHEN** a file at `group_vars/all.yml` or `inventory/host_vars/devbox/main.yml` is opened
- **THEN** its filetype SHALL be `yaml.ansible`

#### Scenario: Playbooks directory
- **WHEN** a file at `playbooks/site.yml` is opened
- **THEN** its filetype SHALL be `yaml.ansible`

### Requirement: YAML beside an ansible.cfg is Ansible
A `.yml` or `.yaml` file whose own directory contains a file named `ansible.cfg` SHALL be detected as `yaml.ansible`. Only the file's own directory SHALL be checked, not its parents.

#### Scenario: Playbook at a project root
- **WHEN** `site.yml` is opened from a directory that also holds `ansible.cfg`
- **THEN** its filetype SHALL be `yaml.ansible`

#### Scenario: YAML in a subdirectory of an Ansible project
- **WHEN** `docs/notes.yml` is opened in a project whose `ansible.cfg` is at the root, and no other rule matches it
- **THEN** its filetype SHALL be `yaml`

### Requirement: Other YAML stays plain
A YAML file matched by no rule above SHALL keep the filetype `yaml`. A file name containing `playbook` SHALL NOT by itself make a file Ansible, and a `tasks` directory outside a role SHALL NOT either.

#### Scenario: Antora playbook
- **WHEN** `antora-playbook.yml` is opened in this repository
- **THEN** its filetype SHALL be `yaml`

#### Scenario: Tasks directory outside a role
- **WHEN** a file at `ci/tasks/build.yml` is opened, with no `ansible.cfg` beside it
- **THEN** its filetype SHALL be `yaml`

### Requirement: A modeline overrides detection
A `vim:` modeline setting `ft=yaml` or `ft=yaml.ansible` SHALL take precedence over path detection.

#### Scenario: Ansible file marked plain
- **WHEN** `roles/web/tasks/main.yml` carries the modeline `# vim: ft=yaml`
- **THEN** its filetype SHALL be `yaml`

