## ADDED Requirements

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
