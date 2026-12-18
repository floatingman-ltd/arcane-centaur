## Purpose

Defines the canonical getting-started guide and its relationship to language-specific guides.
## Requirements
### Requirement: Canonical getting-started guide exists
A `documentation/guides/getting-started.md` file SHALL exist as the single canonical
reference for system-level prerequisites and Neovim installation. It SHALL cover:
- Neovim version requirement (≥ 0.12) with install instructions (AppImage and tarball)
- Docker Engine / Docker Compose install and verification (`docker compose version`)
- General system dependencies shared across language plugins (git, curl, etc.)
- First-run steps after cloning the config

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

### Requirement: Language guides cross-reference getting-started for shared prereqs
Language guides SHALL cross-reference `getting-started.md` for shared system
prerequisites rather than duplicating Neovim version requirements or install
instructions. Each guide SHALL retain only its own language-specific prerequisites.

#### Scenario: dotnet guide no longer contains Neovim upgrade instructions
- **WHEN** a reader opens the .NET guide
- **THEN** it SHALL NOT contain AppImage or tarball install instructions
- **THEN** it SHALL contain a link to getting-started.md for Neovim version requirements

#### Scenario: Language-specific prereqs remain in the language guide
- **WHEN** a guide has prerequisites specific to that language (e.g. Roslyn LSP server)
- **THEN** those prerequisites SHALL remain in the language guide's Prerequisites section
- **THEN** only cross-cutting system prereqs SHALL be moved to getting-started.md

### Requirement: Getting-started documents the complete base toolchain

The getting-started guide SHALL document every shared external tool the config depends on, organised into "required for everyone" versus "required per feature", so a new machine can be provisioned from one page. It SHALL include a feature→dependency table.

#### Scenario: C compiler for treesitter parsers is called out
- **WHEN** a reader provisions a fresh machine
- **THEN** getting-started SHALL state that a C compiler (`cc`/`gcc`; `build-essential`) is required to compile nvim-treesitter parsers
- **THEN** it SHALL note that a missing compiler causes parsers to fail to install silently (no syntax highlighting for those languages)

#### Scenario: Node/npm build requirement is listed
- **WHEN** a reader reviews base dependencies
- **THEN** getting-started SHALL list Node.js + npm as required by plugin build steps, naming both `markdown-preview.nvim` and `bracey.vim`

#### Scenario: Docker feature matrix is present
- **WHEN** a reader wants to know which features require Docker
- **THEN** getting-started SHALL provide a table mapping each Docker-backed feature (AI/Ollama, diagrams/PlantUML, Markdown export, presentations/MARP, AsciiDoc/Antora preview, Lisp REPL containers) to its Docker service/compose file

### Requirement: Getting-started links to the Language Setup matrix

The getting-started guide SHALL link to the Language Setup matrix page for language-specific prerequisites instead of duplicating per-language tool lists.

#### Scenario: Reader is directed to per-language setup
- **WHEN** a reader finishes the base setup and needs language-specific tools
- **THEN** getting-started SHALL link (xref) to the Language Setup page

### Requirement: Getting-started documents the one-command install
The getting-started guide SHALL document `make install` before the manual steps. It SHALL also cover the bootstrap needed to obtain the Makefile (installing `git` and `make`, then cloning), `make doctor`, and the opt-in targets. The manual instructions for every tool SHALL remain.

#### Scenario: Reader provisions a fresh machine
- **WHEN** a reader opens getting-started to set up a new machine
- **THEN** the first install section SHALL give the bootstrap and `make install` commands
- **AND** each tool's manual install instructions SHALL still be present further down the page

#### Scenario: Reader looks for language tooling
- **WHEN** a reader consults the Language Setup page for a language that has a make target
- **THEN** that language's section SHALL name its `make` target

### Requirement: Documented tool versions match the pins
Every tool version stated in getting-started or Language Setup instructions SHALL equal the corresponding pin in `mise/*.toml` or the `Makefile`. The guide SHALL state where each kind of pin is maintained.

#### Scenario: Pin is bumped
- **WHEN** a pin in `mise/*.toml` or the Makefile is changed
- **THEN** the same change SHALL update every docs page that states that version

### Requirement: Getting-started documents checking for and applying updates
The getting-started guide SHALL document `make outdated` and `make update`: that `outdated` changes nothing, that `update` writes the repository pin files and `lazy-lock.json` for review, that a bump crossing a version line needs `TOOL=`, that a bumped pin takes effect only when its install target runs, and that the docs lines `make update` lists are corrected in the same commit as the pin.

#### Scenario: A reader wants newer tools
- **WHEN** a reader looks for how to update the pinned tools
- **THEN** getting-started gives the order: `make outdated`, `make update`, review the diff and the listed docs lines, run the install target, commit

