## Why

The config is used and developed in the same checkout, `~/.config/nvim`. A half-finished branch is therefore the editor in use, and getting the config onto another machine means `git clone` plus `git pull` by hand. Publishing it as a lazy.nvim distribution, the pattern LazyVim uses, separates the two: development happens in a dev clone, and every machine, this one included, installs tagged releases and updates through `:Lazy sync`.

## What Changes

- **BREAKING** The repository becomes a lazy.nvim plugin. Every Lua module moves under the `arcane` namespace: `lua/options.lua` → `lua/arcane/config/options.lua`, `lua/keymaps.lua` → `lua/arcane/config/keymaps.lua`, `lua/config/*` → `lua/arcane/config/*`, `lua/plugins/*` → `lua/arcane/plugins/*`. `lua/loader/` and the root `init.lua` are removed; their ordering moves into `require("arcane").setup()`, run from the distribution's own spec with `lazy = false` and `priority = 10000`.
- New `arcane-centaur-starter` repository that lives in `~/.config/nvim`. It bootstraps lazy.nvim, installs `floatingman-ltd/arcane-centaur` with `import = "arcane.plugins"` and `version = "*"`, imports its own `lua/plugins/` for overrides, sets `defaults.version = false`, and commits `lazy-lock.json`.
- Hook files: after its own options, keymaps and autocmds, the distribution loads the starter's `config.options`, `config.keymaps` and `config.autocmds` if they exist.
- `cheatsheet.lua`, `research.lua`, `mdpdf.lua` and `confluence.lua` resolve `cheatsheets/`, `guides/`, `docker/` and `scripts/` relative to the plugin's own directory instead of `stdpath("config")`, as `lazygit.lua` already does.
- release-please runs on every push to `main` and cuts a semver tag and `CHANGELOG.md` entry for each merge.
- Development moves to a dev clone at `~/fun-time/arcane-centaur`. On this machine the starter sets lazy's `dev = { path = "~/fun-time" }` so the dev clone can be loaded on demand without a release.
- `lazy-lock.json` leaves this repository; plugin pins are committed in the starter instead.
- Documentation: the getting-started install flow installs the starter, not a clone of this repository; `readme.md` and `CLAUDE.md` describe the new layout.

Not taken: extracting only the self-built feature modules into a smaller `arcane.nvim` plugin. It would leave plugin specs and options outside `:Lazy sync`, which is the point of the change.

## Capabilities

### New Capabilities

- `lazy-distribution`: the repository installs as a lazy.nvim plugin; namespaced modules, setup ordering, starter hook files, plugin-relative asset paths, and loading of `after/ftplugin/` and `indent/` from the plugin directory.
- `starter-config`: the `arcane-centaur-starter` repository; what it installs, how it pins, how it overrides, and how a machine switches to the dev clone.
- `release-tagging`: release-please tags and changelogs every merge to `main`.

### Modified Capabilities

- `docs-getting-started`: first-run steps install the starter instead of cloning this repository into `~/.config/nvim`.

## Impact

- Every file under `lua/`, plus `init.lua`; every `require("config.…")`, `require("options")` and `require("keymaps")` call site.
- `after/ftplugin/*.lua` and `indent/fsharp.vim` keep their paths but load from the plugin directory; `indent/fsharp.vim` calls back into `lua/config/fsharp_indent.lua` through `luaeval`, which must follow the rename.
- `lazy-lock.json` is removed from this repository; the "lock-only commits go straight to main" workflow applies to the starter.
- New repository `floatingman-ltd/arcane-centaur-starter`; new GitHub Action and `release-please-config.json`.
- Two branches in flight touch renamed files and are rebased after the rename: `feat/add-remote-session-profile` (`lua/config/terminal.lua`, `lua/options.lua`, `lua/plugins/lualine.lua`) and `feat/add-terraform-support` (`lua/config/lsp.lua`, `lua/plugins/{conform,dotnet,iron,treesitter}.lua`, `after/ftplugin/terraform.lua`).
- This machine: `~/.config/nvim` becomes the starter, the repository moves to `~/fun-time/arcane-centaur`, and the Claude Code project memory moves from `~/.claude/projects/-home-walt--config-nvim/memory/` to `~/.claude/projects/-home-walt-fun-time-arcane-centaur/memory/`.
- Docs: `getting-started.adoc`, `readme.md`, `CLAUDE.md`, and the architecture page.
