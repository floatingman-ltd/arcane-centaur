# ansible-lsp Specification

## Purpose
Defines Ansible language-server support for writing playbooks and roles: `ansiblels` registered through the native `vim.lsp` API with the shared `on_attach`, attaching to `yaml.ansible` buffers only, and supplying module and option completion, module documentation on hover, and `ansible-lint` diagnostics. Ansible and `ansible-lint` run inside the image pinned in `docker/ansible/image` through the server's execution environment, never on the host, and the editor never pulls that image. The server is pinned in `mise/ansible.toml`; `make ansible` installs it and pulls the image, and `make doctor` reports both. Running playbooks is out of scope.

## Requirements
### Requirement: ansiblels is configured as the Ansible language server
The configuration SHALL register `ansiblels` in `lua/config/lsp.lua` with `vim.lsp.config` using the shared `on_attach` and `capabilities`, and SHALL enable it with `vim.lsp.enable("ansiblels")`, keeping `nvim-lspconfig`'s default command, filetype (`yaml.ansible`) and root markers.

#### Scenario: Server attaches to an Ansible buffer
- **WHEN** a file detected as `yaml.ansible` is opened, `ansible-language-server` is on `$PATH` and the pinned image is present
- **THEN** `ansiblels` SHALL appear in `vim.lsp.get_clients({ bufnr = 0 })`
- **AND** `yamlls` SHALL NOT
- **AND** the shared `on_attach` keymaps (`gd`, `K`, `gr`, `<leader>ca`, `[d`, `]d`) SHALL be set for that buffer

#### Scenario: Plain YAML keeps yamlls only
- **WHEN** a `.yaml` file not detected as Ansible is opened
- **THEN** `yamlls` SHALL be attached and `ansiblels` SHALL NOT

#### Scenario: Missing server does not block editing
- **WHEN** `ansible-language-server` is not installed
- **THEN** an Ansible file SHALL open and save normally, with no error beyond Neovim's own LSP start-up message

### Requirement: Ansible runs in a container, never on the host
`ansiblels` SHALL run Ansible and `ansible-lint` through its execution-environment setting, using the image pinned in `docker/ansible/image` with Docker as the container engine. The host SHALL need no Ansible, `ansible-lint` or Python for it. The server SHALL NOT pull the image itself; `make ansible` does.

#### Scenario: Hover shows module documentation
- **WHEN** the cursor is on `ansible.builtin.copy` in a task and `K` is pressed
- **THEN** a hover window SHALL show that module's documentation

#### Scenario: Completion lists module options
- **WHEN** completion is requested on a new option line under `ansible.builtin.copy` that already sets `src` and `dest`
- **THEN** the candidates SHALL include `mode` and `owner`
- **AND** SHALL NOT include `src` or `dest`

#### Scenario: Lint diagnostics are published
- **WHEN** a task uses `ansible.builtin.copy` with no `mode`
- **THEN** a `risky-file-permissions` diagnostic SHALL be published on that task

#### Scenario: No host Ansible
- **WHEN** `ansible`, `ansible-lint` and `python` are absent from the host `$PATH`
- **THEN** hover, completion and lint SHALL still work

#### Scenario: Image absent
- **WHEN** the pinned image is not present locally and an Ansible file is opened
- **THEN** no image SHALL be downloaded
- **AND** the file SHALL open and save normally

### Requirement: Server and image are pinned and installed by make
`ansible-language-server` SHALL be pinned in `mise/ansible.toml` and the image in `docker/ansible/image`, each in that one place. A `make ansible` target SHALL install the server following the existing mise group pattern and pull the pinned image if it is absent, and `make doctor` SHALL report the server, the pin file's state and whether the image is present.

#### Scenario: make ansible installs both
- **WHEN** `make ansible` is run on a host where `make install` has run and Docker is running
- **THEN** `ansible-language-server` SHALL resolve through the mise shim at the pinned version
- **AND** `docker image inspect` SHALL find the pinned image
- **AND** `mise/ansible.toml` SHALL be copied into `~/.config/mise/conf.d/` only after the server installs

#### Scenario: make ansible is idempotent
- **WHEN** `make ansible` is run a second time
- **THEN** it SHALL download nothing and report both as already present

#### Scenario: make ansible before the base toolchain is active
- **WHEN** `make ansible` is run on a host where the Node pinned in `mise/base.toml` is not active
- **THEN** it SHALL stop before installing anything, with a message to run `make install` first

#### Scenario: make ansible without Docker
- **WHEN** `make ansible` is run with no `docker` on `PATH`, or with the daemon not answering
- **THEN** it SHALL stop before installing anything, with a message naming `make docker`

