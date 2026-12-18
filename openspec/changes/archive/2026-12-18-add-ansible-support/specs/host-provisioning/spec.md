## MODIFIED Requirements

### Requirement: Feature-specific tooling is opt-in
Tooling the docs list as required only per feature or per language SHALL be installed only by its own target (`lua`, `dotnet`, `haskell`, `lisp`, `lazygit`, `wsl`, `docker`, `ai`, `ansible`) and never by `make install`. A tool that cannot be pinned and installed non-interactively SHALL be check-only, reporting its state and the docs section for it.

#### Scenario: Base install leaves feature tools alone
- **WHEN** a user runs `make install`
- **THEN** no .NET SDK, GHC, language server or lazygit SHALL be installed
- **AND** no container image for Ansible SHALL be pulled

#### Scenario: Account-bound tool is check-only
- **WHEN** a user runs `make ai` without `claude` on `PATH`
- **THEN** it SHALL report `claude` as missing with the documentation link
- **AND** it SHALL NOT attempt to install it
