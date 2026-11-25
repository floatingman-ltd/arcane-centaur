## ADDED Requirements

### Requirement: Starter installs the distribution at release tags
A repository `floatingman-ltd/arcane-centaur-starter` SHALL exist. Cloned into `~/.config/nvim`, it SHALL bootstrap lazy.nvim on first launch and install `floatingman-ltd/arcane-centaur` with `import = "arcane.plugins"` and `version = "*"`, then import its own `lua/plugins/`.

#### Scenario: Fresh machine install
- **WHEN** the starter is cloned into an empty `~/.config/nvim` and Neovim is launched
- **THEN** lazy.nvim SHALL be cloned and `arcane-centaur` SHALL be installed at the latest release tag
- **THEN** every plugin the distribution declares SHALL be installed

### Requirement: Starter carries the plugin pins
The starter SHALL set `defaults.version = false` and SHALL commit `lazy-lock.json`. The distribution SHALL NOT contain a `lazy-lock.json`.

#### Scenario: Pins travel between machines
- **WHEN** a plugin bump is committed to the starter's `lazy-lock.json` on one machine and pulled on another
- **THEN** `:Lazy restore` on the second machine SHALL check out the same plugin commits

### Requirement: Starter overrides plugins by spec
A spec in the starter's `lua/plugins/` naming a plugin the distribution declares SHALL be merged with the distribution's spec by lazy.nvim, so the starter can change `opts`, `keys`, or set `enabled = false`.

#### Scenario: Disable a distribution plugin
- **WHEN** the starter's `lua/plugins/` contains `{ "yetone/avante.nvim", enabled = false }`
- **THEN** avante.nvim SHALL NOT load and `<leader>aa` SHALL NOT be mapped

### Requirement: Development runs under a separate app name
A development starter SHALL exist at `~/.config/arcane-dev`, launched with `NVIM_APPNAME=arcane-dev`, that loads the distribution from the dev clone at `~/fun-time/arcane-centaur` through lazy.nvim's `dev` option. Its data, state and lockfile SHALL be separate from the release starter's.

#### Scenario: Uncommitted change is visible only in development
- **WHEN** a file in `~/fun-time/arcane-centaur` is edited and not committed
- **THEN** a Neovim started with `NVIM_APPNAME=arcane-dev` SHALL run the edited file
- **THEN** a Neovim started without `NVIM_APPNAME` SHALL run the installed release
