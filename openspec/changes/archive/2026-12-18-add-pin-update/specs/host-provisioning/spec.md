## ADDED Requirements

### Requirement: make outdated reports pins that are behind without changing anything
`make outdated` SHALL report every pin in `mise/*.toml` that is behind, and every plugin in `lazy-lock.json` with a pending update, and SHALL change no file and install nothing. For each mise pin it SHALL show the pinned version, the newest release in the pin's line, and the newest release overall. The line is the pin's major version, or `0.minor` for a `0.x` version. Versions SHALL be read against the repository's pin files, not the copies in `~/.config/mise/conf.d/`, so a group never installed on the machine is still reported. It SHALL exit 0 whatever it finds.

#### Scenario: A mise pin is behind
- **WHEN** `mise/base.toml` pins `neovim = "0.12.6"` and the newest releases are 0.12.7 in the 0.12 line and 0.13.0 overall
- **THEN** `make outdated` shows neovim with 0.12.6, 0.12.7 and 0.13.0

#### Scenario: A group not installed on this machine
- **WHEN** a `mise/<group>.toml` has never been installed here, so no copy of it exists in `conf.d`
- **THEN** `make outdated` still reports that group's pins

#### Scenario: A plugin has a pending update
- **WHEN** a plugin's remote has commits newer than its `lazy-lock.json` commit
- **THEN** `make outdated` shows the plugin's name with the locked commit and the newest commit

#### Scenario: Nothing changes
- **WHEN** `make outdated` has run
- **THEN** `git status` shows no change, no file in `~/.config/mise/conf.d/` has changed, and every plugin's checked-out commit and working tree are unchanged

### Requirement: make update bumps the repository pin files, not the active copies
`make update` SHALL write bumped versions only to `mise/<group>.toml` in the repository, changing only the version on each bumped pin's line, and SHALL NOT write to `~/.config/mise/conf.d/`. It SHALL NOT install the bumped versions. Afterwards it SHALL name, for each changed group, the target that installs it: `make install` for `base` and `make <group>` for every other group.

#### Scenario: A bump changes one line
- **WHEN** `make update` bumps neovim from 0.12.6 to 0.12.7
- **THEN** `git diff mise/base.toml` shows that one line changed, with comments and other pins as they were
- **AND** `~/.config/mise/conf.d/arcane-centaur-base.toml` still pins 0.12.6
- **AND** `make update` names `make install` as the target that installs it

#### Scenario: The bump takes effect only through its target
- **WHEN** `make update` has bumped a pin and the group's target has not been run
- **THEN** the tool still resolves to the previously installed version

### Requirement: Bumps that cross a version line are held back
`make update` with no arguments SHALL apply only bumps that stay within the pin's line, and SHALL list every bump that would cross a line together with the command that applies it. `make update TOOL=<name>` SHALL bump that one tool to the newest release overall. A pinned version that is not `major.minor.patch` SHALL be treated as crossing whenever it differs from the newest release.

#### Scenario: An in-line bump and a crossing bump
- **WHEN** neovim is pinned at 0.12.6, the newest 0.12 release is 0.12.7, and the newest release overall is 0.13.0
- **THEN** `make update` sets the pin to 0.12.7
- **AND** lists the bump to 0.13.0 with `make update TOOL=neovim`

#### Scenario: A minor release of a 1.x-or-later tool stays in line
- **WHEN** node is pinned at 24.22.3, the newest 24 release is 24.24.0, and the newest release overall is 26.15.0
- **THEN** `make update` sets the pin to 24.24.0
- **AND** lists the bump to 26.15.0 with `make update TOOL=node`

#### Scenario: A crossing bump named explicitly
- **WHEN** `make update TOOL=neovim` runs
- **THEN** the neovim pin is set to the newest release overall and no other pin changes

#### Scenario: A version that is not major.minor.patch
- **WHEN** netcoredbg is pinned at `3.2.0-1092` and a different newest release exists
- **THEN** `make update` lists it as a crossing bump and does not apply it

### Requirement: make update updates plugins through the lockfile
`make update` SHALL update plugins with a headless lazy update that writes `lazy-lock.json`, SHALL fail if a plugin's update or build step fails, and SHALL report which plugins changed commit. It SHALL print the command that restores the previous plugins: `git checkout lazy-lock.json` followed by `make plugins`.

#### Scenario: Plugins are updated
- **WHEN** `make update` runs and a plugin has a pending update
- **THEN** `lazy-lock.json` records the new commit, the plugin is installed at it, and the plugin is named in the report

#### Scenario: A build step fails
- **WHEN** a plugin's build step fails during the update
- **THEN** `make update` exits non-zero and names the plugin

#### Scenario: The update is reverted
- **WHEN** `git checkout lazy-lock.json` and `make plugins` run after an update
- **THEN** every plugin is back at its previous commit

### Requirement: make update lists docs lines that state a bumped version
After bumping a pin, `make update` SHALL list each line under `docs/modules/ROOT/pages/` that contains the old version string, as `file:line`, and SHALL NOT edit the docs. When no line contains it, it SHALL say so.

#### Scenario: A bumped version is stated in the docs
- **WHEN** `make update` bumps neovim from 0.12.6 and `getting-started.adoc` contains `v0.12.6`
- **THEN** the report lists each `getting-started.adoc` line containing `0.12.6`
- **AND** the docs files are unchanged

### Requirement: make update can be limited to one kind of pin
`make update ONLY=mise` SHALL update only the mise pins, and `make update ONLY=plugins` SHALL update only `lazy-lock.json`.

#### Scenario: Mise pins only
- **WHEN** `make update ONLY=mise` runs
- **THEN** `lazy-lock.json` and the installed plugins are unchanged
