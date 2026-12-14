## MODIFIED Requirements

### Requirement: Canonical getting-started guide exists
A `documentation/guides/getting-started.md` file SHALL exist as the single canonical
reference for system-level prerequisites and Neovim installation. It SHALL cover:
- Neovim version requirement (≥ 0.12) with install instructions (AppImage and tarball)
- Docker Engine / Docker Compose install and verification (`docker compose version`)
- General system dependencies shared across language plugins (git, curl, etc.)
- First-run steps after installing the `arcane-centaur-starter` repository into `~/.config/nvim`

> **Note — Docker coverage gap:** Docker is currently assumed to be present throughout
> the guides (markserv, plantuml-server, pandoc/extra, marp-cli, ollama, SBCL/Swank all
> use `docker compose`) but no guide explains how to install it. The only prior mention
> was in `validation.md` which is being removed from the site. `getting-started.md` is
> the correct home for Docker Engine / Docker Desktop install instructions and a
> `docker compose version` verification step.

#### Scenario: Getting started guide is the install authority
- **WHEN** a reader needs to install or upgrade Neovim
- **THEN** `getting-started.md` SHALL contain the complete AppImage and tarball install instructions
- **THEN** no other guide SHALL duplicate these instructions

#### Scenario: Install clones the starter, not the distribution
- **WHEN** a reader follows the getting-started install steps on a new machine
- **THEN** the steps SHALL clone `floatingman-ltd/arcane-centaur-starter` into `~/.config/nvim`
- **THEN** the steps SHALL NOT clone `floatingman-ltd/arcane-centaur` into `~/.config/nvim`
- **THEN** the guide SHALL state that updates arrive through `:Lazy sync`
