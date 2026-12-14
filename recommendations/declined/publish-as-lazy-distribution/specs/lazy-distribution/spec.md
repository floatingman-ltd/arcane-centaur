## ADDED Requirements

### Requirement: Repository installs as a lazy.nvim plugin
`floatingman-ltd/arcane-centaur` SHALL be installable as a lazy.nvim plugin with `import = "arcane.plugins"`. It SHALL contain no root `init.lua` and no `lua/loader/`. Its own spec in `lua/arcane/plugins/init.lua` SHALL declare it with `lazy = false` and `priority = 10000` and call `require("arcane").setup()`.

#### Scenario: Starter loads the full config
- **WHEN** Neovim starts with the starter installed
- **THEN** every plugin, option, keymap, LSP server and `:ClaudeSuggest`, `:OpenSpec*`, `:Research*` and `:LazyGit` command present before this change SHALL be present
- **THEN** `:messages` SHALL contain no errors

### Requirement: Modules live under the arcane namespace
Every Lua module the distribution provides SHALL be under `lua/arcane/`: options and keymaps as `arcane.config.options` and `arcane.config.keymaps`, integration modules as `arcane.config.*`, plugin specs as `arcane.plugins.*`. The distribution SHALL NOT provide any module named `options`, `keymaps`, `loader`, `config.*` or `plugins.*`.

#### Scenario: Starter module names do not collide
- **WHEN** the starter contains `lua/config/options.lua` and `lua/plugins/overrides.lua`
- **THEN** both SHALL load, and no distribution module SHALL be shadowed or loaded in their place

### Requirement: Starter hook files load after the distribution's
For each of `options`, `keymaps` and `autocmds`, the distribution SHALL load `arcane.config.<name>` and then, if the starter provides it, `config.<name>`. Options SHALL load before any other plugin spec is sourced; keymaps and autocmds SHALL load on `User VeryLazy`. A missing hook file SHALL be skipped without a message; a hook file that raises an error SHALL be reported with `vim.notify` and SHALL NOT stop the remaining setup.

#### Scenario: Starter option overrides the distribution
- **WHEN** the distribution sets `relativenumber` and the starter's `lua/config/options.lua` sets `vim.opt.relativenumber = false`
- **THEN** `:set relativenumber?` SHALL report `norelativenumber` after startup

#### Scenario: Starter keymap overrides the distribution
- **WHEN** the starter's `lua/config/keymaps.lua` maps a key the distribution's keymaps also map
- **THEN** `:map <key>` SHALL show the starter's mapping after startup

#### Scenario: Broken hook file does not break startup
- **WHEN** the starter's `lua/config/keymaps.lua` raises an error
- **THEN** a notification SHALL name the failing module
- **THEN** the distribution's keymaps and `lua/config/autocmds.lua`, if present, SHALL still load

### Requirement: Bundled assets resolve from the plugin directory
`cheatsheets/`, `guides/`, `scripts/` and `docker/` SHALL be located relative to the distribution's own directory, not `stdpath("config")`. This applies to the cheatsheet float, `:ResearchLocal`, Markdown-to-PDF export, Confluence publishing and LazyGit's editor helper. Confluence's lookup order SHALL be unchanged apart from the location of the bundled fallback.

#### Scenario: Cheatsheet opens from an installed release
- **WHEN** the cheatsheet float is opened in a Neovim whose `~/.config/nvim` contains only the starter
- **THEN** the float SHALL show the contents of `cheatsheets/core.md` from the distribution's directory

#### Scenario: Markdown-to-PDF mounts the bundled filters
- **WHEN** a Markdown file is exported to PDF from an installed release
- **THEN** the container SHALL mount the distribution's `docker/md2pdf` directory

### Requirement: Runtime directories load from the plugin directory
`after/ftplugin/*.lua` and `indent/fsharp.vim` SHALL take effect when the distribution is installed through lazy.nvim, with the same results as when the repository was `~/.config/nvim`. A file in the starter's own `after/ftplugin/` SHALL run after the distribution's file of the same name.

#### Scenario: Filetype maps from after/ftplugin
- **WHEN** an F# file is opened from an installed release
- **THEN** the `<localleader>` maps defined in `after/ftplugin/fsharp.lua` SHALL be present in that buffer

#### Scenario: Vendored F# indent with treesitter callback
- **WHEN** a new line is opened after `let x =` in an F# buffer from an installed release
- **THEN** `indentexpr` SHALL be the one set by `indent/fsharp.vim`
- **THEN** the cursor SHALL be indented one level, with no `luaeval` error in `:messages`
