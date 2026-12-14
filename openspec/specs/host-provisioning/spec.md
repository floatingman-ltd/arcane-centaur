# host-provisioning Specification

## Purpose
Defines how a host is provisioned for this config: one route, the root `Makefile`, with release binaries pinned in `mise/<group>.toml` and installed by mise. `make install` installs the apt base packages, mise, Neovim, the `tree-sitter` CLI and Node at the `mise/base.toml` pins, then the plugins at their `lazy-lock.json` versions and the treesitter parsers. Language and service tooling is opt-in through its own target. Every step can run on its own, is safe to re-run and stops at the first error; only system-package steps use `sudo`, and running as root is refused. A pin group takes effect only once its target succeeds, so editing a pin file changes nothing on the machine until then. `make doctor` reports the state of the host without changing it, including other Neovim installs that resolve ahead of mise's, which are reported and never removed. `make test-fresh` checks fresh-install behaviour in a throwaway `ubuntu:24.04` container.
## Requirements
### Requirement: The default make target installs nothing
Running `make` with no target in the repository root SHALL print the available targets with a one-line description each and SHALL NOT install, download or modify anything.

#### Scenario: Bare make prints help
- **WHEN** a user runs `make` in the repository root
- **THEN** the output SHALL list `install`, `doctor`, `test-fresh` and every opt-in target with a description
- **AND** no file outside the repository SHALL be created or changed

### Requirement: make install provisions the base toolchain
`make install` SHALL install everything the docs list as required for everyone: the apt base packages, then mise, then Neovim ≥ 0.12, the `tree-sitter` CLI ≥ 0.26.1 and Node.js at the versions pinned in `mise/base.toml`. It SHALL then install plugins at their `lazy-lock.json` versions and build the treesitter parsers before exiting.

#### Scenario: Fresh Ubuntu host
- **GIVEN** an Ubuntu 24.04 host with only `git` and `make` installed and the repository cloned to `~/.config/nvim`
- **WHEN** the user runs `make install`
- **THEN** it SHALL exit 0
- **AND** `nvim --version` SHALL report 0.12 or later and `tree-sitter --version` 0.26.1 or later
- **AND** every parser in the configured parser list SHALL be installed when the command returns

#### Scenario: Plugins match the lockfile
- **WHEN** `make install` completes
- **THEN** each plugin SHALL be checked out at the commit recorded in `lazy-lock.json`
- **AND** `lazy-lock.json` SHALL be unmodified by the run

### Requirement: Each provisioning step is independently runnable
Each base and opt-in step SHALL be a separately invocable make target, e.g. `make tree-sitter`, so a single tool can be installed or repaired on its own.

#### Scenario: Repair one tool
- **WHEN** a user runs `make tree-sitter` on a host where only that tool is missing
- **THEN** only the `tree-sitter` CLI SHALL be installed
- **AND** no other step SHALL download or install anything

### Requirement: Provisioning steps are idempotent
Each step SHALL detect a tool already installed at its pin (for tools pinned in `mise/`) or at a sufficient version (for the others) and skip installing it. Re-running `make install` on a provisioned host SHALL change nothing and exit 0.

#### Scenario: Re-run on a provisioned host
- **GIVEN** a host on which `make install` has already succeeded
- **WHEN** the user runs `make install` again
- **THEN** each step SHALL report that it is already satisfied
- **AND** nothing SHALL be downloaded or reinstalled

#### Scenario: Other install elsewhere on PATH
- **GIVEN** `nvim` 0.12 or later is already on `PATH` from a location mise does not manage
- **WHEN** `make install` runs its Neovim step
- **THEN** the step SHALL install the version pinned in `mise/base.toml`
- **AND** SHALL warn, naming the other install, while that install resolves first in the user's shell

#### Scenario: Too-old tool is upgraded
- **GIVEN** `tree-sitter` 0.20.8 is on `PATH`
- **WHEN** `make tree-sitter` runs
- **THEN** it SHALL install the version pinned in `mise/base.toml`
- **AND** SHALL warn if the older binary still resolves first on `PATH`

### Requirement: Provisioning fails loudly at the first error
Any failing command SHALL stop the run immediately with a non-zero exit. The output SHALL name the step that failed. A step SHALL NOT report success unless its tool can be run and reports the expected version afterwards.

#### Scenario: Download fails mid-step
- **WHEN** a release download returns an HTTP error during `make install`
- **THEN** make SHALL exit non-zero without running any later step
- **AND** the output SHALL name the failed target
- **AND** no partially written binary SHALL be left at the install destination

#### Scenario: Post-install verification
- **WHEN** a step finishes installing a binary
- **THEN** it SHALL run that binary's version command
- **AND** SHALL fail the step if the binary does not resolve or reports a version below the minimum

### Requirement: Tool versions are pinned in one place each
Every release-binary tool mise can install SHALL be pinned once, in the `mise/<group>.toml` file for its install group, and installed by mise. Every other downloaded tool SHALL be pinned once as a Makefile variable, which a user SHALL be able to override on the command line.

#### Scenario: Bump a mise pin
- **GIVEN** the `tree-sitter` pin in `mise/base.toml` is changed to another release
- **WHEN** the user runs `make tree-sitter`
- **THEN** that release SHALL be installed and SHALL be the `tree-sitter` that resolves through the mise shims

#### Scenario: Override a Makefile pin
- **WHEN** a user runs `make dotnet ROSLYN_VERSION=<version>`
- **THEN** that Roslyn version SHALL be downloaded instead of the default pin

### Requirement: mise pins apply globally without editing shell files
A target that installs mise tools SHALL activate its group's pin file by copying it into mise's global `conf.d` directory, so the pinned tools resolve from any working directory through the mise shims. It SHALL activate the file only after every pin in it is installed, so that editing a pin file or checking out a branch changes nothing until a target succeeds. No target SHALL edit a shell rc file. When the mise shims or `~/.local/bin` are missing from the user's `PATH`, `make install` and `make doctor` SHALL print the line to add.

#### Scenario: Tool resolves outside the repository
- **GIVEN** `make install` has succeeded and the shims are on `PATH`
- **WHEN** the user runs `nvim --version` from a directory outside the repository
- **THEN** it SHALL report the version pinned in `mise/base.toml`

#### Scenario: Opt-in group stays opt-in
- **GIVEN** `make install` has run and `make lua` has not
- **THEN** `lua-language-server` SHALL NOT be installed or active in mise's global configuration

#### Scenario: Failed pin bump leaves the previous version in force
- **GIVEN** `make install` has succeeded and the `tree-sitter` pin in `mise/base.toml` is then changed to a version that cannot be downloaded
- **WHEN** the user runs `make tree-sitter`
- **THEN** it SHALL fail naming the target
- **AND** `tree-sitter --version` SHALL still report the previously pinned version
- **AND** `make doctor` SHALL report that `mise/base.toml` differs from its active copy

#### Scenario: Shims not on PATH
- **WHEN** the user's `PATH` lacks the mise shims directory
- **THEN** `make install` SHALL print the `export PATH=…` line to add, and SHALL NOT modify any rc file

### Requirement: Privilege escalation is confined to system packages
Only steps that install system packages SHALL invoke `sudo`. Every other tool SHALL install under the user's home directory, and running `make install` as root SHALL be refused.

#### Scenario: Run as root
- **WHEN** `make install` is run with effective UID 0
- **THEN** it SHALL exit non-zero with a message to run it as the normal user

### Requirement: Unsupported hosts are refused clearly
On a host without `apt-get`, the system-package steps SHALL exit non-zero with a message naming the docs page for manual installation, rather than failing on a missing command.

#### Scenario: Non-Debian host
- **WHEN** `make install` runs on a host where `apt-get` is not found
- **THEN** it SHALL stop with a message pointing at `getting-started.adoc`

### Requirement: Shadowing Neovim installs are detected and reported, never removed
`make doctor` and `make install` SHALL warn about each Neovim install that could shadow or confuse the intended one. They SHALL name its location and source and suggest a removal command. They SHALL NOT remove anything.

#### Scenario: Snap install present
- **GIVEN** an `nvim` snap is installed
- **WHEN** the user runs `make doctor`
- **THEN** it SHALL warn that a snap Neovim is installed and suggest `sudo snap remove --purge nvim`

#### Scenario: Orphaned apt runtime
- **GIVEN** the apt package `neovim-runtime` is installed but `neovim` is not
- **WHEN** the user runs `make doctor`
- **THEN** it SHALL warn about the orphaned package and suggest `sudo apt purge neovim-runtime`

#### Scenario: Windows Neovim visible from WSL
- **GIVEN** the host is WSL and `nvim.exe` resolves on `PATH`
- **WHEN** the user runs `make doctor`
- **THEN** it SHALL note the Windows install and that it does not shadow `nvim`

#### Scenario: More than one nvim on PATH
- **WHEN** more than one `nvim` resolves on `PATH`
- **THEN** `make doctor` SHALL list each one with its version and mark the one that runs

### Requirement: make doctor reports provisioning state without changing it
`make doctor` SHALL report, for every base and opt-in tool, whether it is present and whether its version meets the minimum. It SHALL also report whether the mise shims and `~/.local/bin` are on `PATH`, and, for each mise pin file, whether it is active and whether its active copy matches the repository. It SHALL NOT install or modify anything, and it SHALL exit 0.

#### Scenario: Missing optional tool
- **GIVEN** `lazygit` is not installed
- **WHEN** the user runs `make doctor`
- **THEN** it SHALL report `lazygit` as missing and name `make lazygit`
- **AND** it SHALL exit 0

#### Scenario: Local bin not on PATH
- **WHEN** the mise shims or `~/.local/bin` are not on `PATH`
- **THEN** `make doctor` SHALL say so and print the line to add to the shell's rc file

### Requirement: Feature-specific tooling is opt-in
Tooling the docs list as required only per feature or per language SHALL be installed only by its own target (`lua`, `dotnet`, `haskell`, `lisp`, `lazygit`, `wsl`, `docker`, `ai`) and never by `make install`. A tool that cannot be pinned and installed non-interactively SHALL be check-only, reporting its state and the docs section for it.

#### Scenario: Base install leaves feature tools alone
- **WHEN** a user runs `make install`
- **THEN** no .NET SDK, GHC, language server or lazygit SHALL be installed

#### Scenario: Account-bound tool is check-only
- **WHEN** a user runs `make ai` without `claude` on `PATH`
- **THEN** it SHALL report `claude` as missing with the documentation link
- **AND** it SHALL NOT attempt to install it

### Requirement: Fresh-install behaviour is testable in a container
`make test-fresh` SHALL run `make install` against a copy of the working tree inside a throwaway Ubuntu 24.04 container. It SHALL exit with that run's status and leave nothing on the host besides Docker's image cache.

#### Scenario: Containerised fresh install
- **GIVEN** Docker is available
- **WHEN** a user runs `make test-fresh`
- **THEN** `make install` SHALL run inside a new container from the current working tree
- **AND** the target's exit status SHALL be that of the in-container run
- **AND** the container SHALL be removed afterwards

