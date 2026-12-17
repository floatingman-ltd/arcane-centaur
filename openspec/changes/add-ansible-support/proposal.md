## Why

Ansible playbooks and roles open as plain YAML here: `yamlls` gives structural checks, but no module names, no module options, no module documentation and no lint. Writing a task means looking up each module's options elsewhere. `add-yaml-support` (merged 2026-12-14, PR #212) left `yaml.ansible` free for an Ansible server, and the experiment of 2026-12-11 (`recommendations/ideas.md`, *Things we'd like to add*, entry 8) showed `ansiblels` getting module docs and lint from a container with no Ansible on the host.

This change is for writing playbooks and roles, not running them. It never connects to a host.

## What Changes

- **Detect Ansible YAML.** Neovim 0.12 has no Ansible detection, so this config sets `yaml.ansible` by path: role subdirectories, `playbooks/`, `group_vars/`, `host_vars/`, and any YAML file sitting next to an `ansible.cfg`. A modeline still overrides it.
- **Keep treesitter on Ansible buffers.** `yaml.ansible` joins the treesitter highlight list and, like `yaml`, keeps the runtime indent. Today a `yaml.ansible` buffer gets regex syntax only, because the treesitter `FileType` hook matches `yaml` and not `yaml.ansible` (measured 2026-12-17).
- **Register `ansiblels`** in `lua/config/lsp.lua` with the shared `on_attach` and `capabilities`. It runs Ansible and `ansible-lint` inside a pinned `ghcr.io/ansible/community-ansible-dev-tools` image through its own execution-environment setting, so the host needs only Docker and the server. This gives module and option completion, hover documentation, syntax checks and lint diagnostics.
- **Format Ansible files with `yamlfmt` on save**, the same whitespace-only formatting as plain YAML.
- **Pin and install.** `ansible-language-server` is pinned in a new `mise/ansible.toml`; the image is pinned by tag in one file. A new `make ansible` installs the server and pulls the image, and `make doctor` reports both.
- **Document it**: `languages/ansible.adoc` and `languages/ansible-cheatsheet.adoc`, nav entries, an Ansible row and section in `languages/setup.adoc`, and links from the YAML guide and the existing Ansible provisioning guide.

Not breaking. Plain YAML files keep `yamlls`. A YAML file that the new rules detect as Ansible moves from `yamlls` to `ansiblels`.

Left for later changes: an `ansible-lint --fix` keymap, an `ansible-doc` keymap, and Jinja highlighting inside `{{ }}` and in `*.j2` templates.

## Capabilities

### New Capabilities

- `ansible-filetype`: which files are detected as `yaml.ansible`, and which are deliberately not.
- `ansible-lsp`: the `ansiblels` registration, its containerised execution environment, what it supplies, the pinned server and image, and `make ansible`.

### Modified Capabilities

- `treesitter-editing`: the highlight requirement gains Ansible buffers, and the runtime-indent exception covers `yaml.ansible` as well as `yaml`.
- `yaml-formatting`: the format-on-save requirement covers `yaml.ansible` buffers as well as `yaml`.
- `host-provisioning`: the list of opt-in feature targets gains `ansible`.
- `docs-language-setup`: the Language Setup matrix gains an Ansible row and section.

## Impact

| Area | Change |
|---|---|
| `lua/config/` | New filetype rules for `yaml.ansible`; `ansiblels` in `lsp.lua` |
| `lua/plugins/treesitter.lua` | `yaml.ansible` in `HIGHLIGHT_FILETYPES` and `KEEP_RUNTIME_INDENT` |
| `lua/plugins/conform.lua` | `yaml.ansible` in the `ft` lazy-load list, if measurement shows it is needed |
| `mise/ansible.toml`, image pin file | New |
| `Makefile` | `make ansible`; `make doctor` reports the server and the image |
| Docs | Ansible guide and cheatsheet, nav, setup matrix, YAML guide, provisioning guide |
| `openspec/TEST_PLAN.md` | A `Change` section for this change |
| Host | Docker, and a 2.06 GB image pulled once by `make ansible` |
