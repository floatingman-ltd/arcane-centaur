## Context

`~/.config/nvim` is both the git checkout of `floatingman-ltd/arcane-centaur` and the editor in daily use. Root `init.lua` runs `options` → `loader` (bootstraps lazy.nvim, `{ import = "plugins" }`) → `keymaps` → `config.lsp`, then four `setup()` calls (`claude_cli`, `openspec`, `research`, `lazygit`). Modules use bare top-level names: `options`, `keymaps`, `loader`, `config.*`, `plugins.*`.

Facts checked on 2026-11-09 that shape this design:

- **LazyVim's layout.** `LazyVim/starter` `lua/config/lazy.lua` installs `{ "LazyVim/LazyVim", import = "lazyvim.plugins" }` then `{ import = "plugins" }`, with `defaults.version = false`. `LazyVim/LazyVim` `lua/lazyvim/plugins/init.lua:16` declares itself `{ "LazyVim/LazyVim", priority = 10000, lazy = false, opts = {}, cond = true, version = "*" }`. Nothing under its `lua/` mentions `lockfile` or `lazy-lock`; the starter's `.gitignore` does not exclude `lazy-lock.json`.
- **LazyVim's hook files.** `M.load(name)` in `lua/lazyvim/config/init.lua:286` requires `lazyvim.config.<name>`, then `config.<name>` if `require("lazy.core.cache").find` locates it, then fires `User LazyVim<Name>`. Options load in `M.init()`, before plugin specs are sourced; keymaps and autocmds load on `VeryLazy`.
- **lazy.nvim adds a plugin's `after/` to the runtimepath.** `Loader.add_to_rtp` (`lua/lazy/core/loader.lua:467`) inserts `plugin.dir` and, if it exists, `plugin.dir .. "/after"`, the latter just before the first existing `/after` entry. So a plugin's `after/ftplugin/` sorts before the starter's own `after/`. Whether this survives the actual ftplugin trigger order, including `indent/fsharp.vim` calling `luaeval` into `fsharp_indent`, has not been exercised; that is the spike.
- **lazy.nvim `dev` defaults.** `dev.path = "~/projects"`, `patterns = {}`, `fallback = false` (`lua/lazy/core/config.lua:69`). With `fallback = false`, a spec marked `dev = true` whose local directory is missing does not fall back to git.
- **Asset paths.** `cheatsheet.lua:3`, `research.lua:39`, `mdpdf.lua:31`, `confluence.lua:101,129` build paths from `vim.fn.stdpath("config")`. `lazygit.lua:19` already resolves `scripts/lazygit-edit.lua` from its own file with `debug.getinfo(1, "S").source`.
- **Commit subjects.** Of the last 30 first-parent commits on `main`, 28 are conventional; the 2 that are not are the squash titles of feature PRs #199 (`Run LazyGit in a floating window`) and #201 (`Label every which-key entry and list all extensions`).
- `~/projects` does not exist on this machine; other projects live under `~/fun-time/` and `~/src/`.

## Goals / Non-Goals

**Goals:**

- Every machine, this one included, runs a tagged release of the distribution and updates through `:Lazy sync`.
- Work in progress in the dev clone never reaches the editor in daily use until it is merged and tagged.
- Plugin pins still travel between machines.
- Per-machine options, keymaps and plugin overrides are possible without forking the distribution.
- No feature changes behaviour because of the move.

**Non-Goals:**

- Supporting users other than the owner: no extras system, no LazyVim-style `lazyvim.json`, no news popup.
- Splitting the self-built modules into a separate `arcane.nvim` plugin.
- Shipping a lockfile in the distribution.
- Moving `docs/`, `openspec/` or `docker/` out of the repository. They are cloned along with the plugin; only `docker/` is used at runtime.

## Decisions

### D1. LazyVim's two-repository shape

`floatingman-ltd/arcane-centaur` is the distribution; `floatingman-ltd/arcane-centaur-starter` is the user config in `~/.config/nvim`. The starter's `lua/config/lazy.lua` bootstraps lazy.nvim and declares:

```lua
spec = {
  { "floatingman-ltd/arcane-centaur", import = "arcane.plugins", version = "*" },
  { import = "plugins" },
},
defaults = { version = false },
checker = { enabled = true },
```

Alternatives: a `starter/` directory inside this repository (cannot itself be updated, and couples the two histories); no starter, only a documented snippet (nothing to commit `lazy-lock.json` into).

### D2. Namespace everything under `arcane`

| Today | After |
|---|---|
| `lua/options.lua` | `lua/arcane/config/options.lua` |
| `lua/keymaps.lua` | `lua/arcane/config/keymaps.lua` |
| `lua/config/*.lua` | `lua/arcane/config/*.lua` |
| `lua/plugins/*.lua` | `lua/arcane/plugins/*.lua` |
| `lua/loader/init.lua`, `init.lua` | `lua/arcane/init.lua` (`setup()`) and the distribution's self-spec in `lua/arcane/plugins/init.lua` |

Options and keymaps go under `arcane.config` so that the hook names line up one-to-one with LazyVim's (`arcane.config.options` → `config.options`). The starter owns the bare `config.*` and `plugins.*` names. `after/`, `indent/`, `scripts/`, `docker/`, `cheatsheets/` and `guides/` keep their paths at the repository root.

The rename is one commit of `git mv` plus a mechanical rewrite of `require` strings, so rename detection survives and the two branches in flight can be rebased onto it.

### D3. Setup ordering moves into the distribution's self-spec

`lua/arcane/plugins/init.lua` declares `{ "floatingman-ltd/arcane-centaur", priority = 10000, lazy = false, opts = {}, config = function(_, opts) require("arcane").setup(opts) end }`. `arcane.setup()` reproduces today's `init.lua` order:

1. `M.load("options")` — run from the spec module itself, at import time, so options are set before any other plugin spec is sourced (as LazyVim's `M.init()` does).
2. `arcane.config.lsp`, then the `claude_cli`, `openspec`, `research` and `lazygit` `setup()` calls.
3. On `User VeryLazy`: `M.load("keymaps")`, `M.load("autocmds")`.

Keymaps move from "immediately after lazy setup" to `VeryLazy`. Global keymaps are not traversed by which-key's trigger capture the way plugin `init` maps are (see the `<leader>gcv` eager-binding convention), but this timing shift is checked in the spike rather than assumed.

### D4. Hook files

`M.load(name)` requires `arcane.config.<name>`, then `config.<name>` if `require("lazy.core.cache").find("config.<name>")` returns a hit, then fires `User Arcane<Name>`. A missing hook file is skipped silently; a hook file that errors is reported through `vim.notify` and does not stop the rest of setup.

Alternative: plugin-spec overrides only. They cannot reach `vim.opt` or global keymaps, and code placed after `lazy.setup()` in the starter has no ordering guarantee against `VeryLazy`.

### D5. Plugin-relative asset paths

One helper, `require("arcane.util").root()`, returns the repository root derived from `debug.getinfo(1, "S").source` in `arcane/util.lua`. `cheatsheet`, `research`, `mdpdf`, `confluence` and `lazygit` use it. `confluence`'s precedence (project-local `<git-root>/scripts/` first) is unchanged; only the fallback location moves.

Alternative: `require("lazy.core.config").plugins["arcane-centaur"].dir`. It ties every module to lazy's internals and fails if the module is required before lazy has registered the plugin.

### D6. Pins live in the starter

Plugins follow their latest commit (`defaults.version = false`), as LazyVim recommends, and `lazy-lock.json` is committed in the starter. `:Lazy restore` on another machine reproduces the pins. The distribution itself is pinned by `version = "*"`, so it follows release tags, not `main`.

### D7. release-please tags every merge

A `release-please` GitHub Action on push to `main`, `release-type: simple`, writes `CHANGELOG.md` and a `version.txt`. release-please computes versions from conventional commit subjects, so squash-merged PR titles must be conventional (`feat: run LazyGit in a floating window`); two of the last 30 were not.

release-please's normal flow opens a release PR and tags only when that PR merges. Tagging on every merge therefore needs the release PR merged automatically. A release PR merged with the default `GITHUB_TOKEN` does not trigger further workflows; whether release-please's own tag-creation step runs in the same job after an auto-merge is not yet verified (see Open Questions).

### D8. Development isolation through a second app name

Daily use runs `~/.config/nvim` (the starter, release-pinned). Development uses a second starter at `~/.config/arcane-dev` launched with `NVIM_APPNAME=arcane-dev`, whose spec sets `dev = true` and `dev = { path = "~/fun-time" }`, so it loads `~/fun-time/arcane-centaur` directly. `NVIM_APPNAME` also separates data, state and the lockfile, so testing a plugin bump in development cannot move the pins used daily.

Alternative: one starter with `dev = true` toggled by hand. Forgetting to toggle it back is exactly the coupling this change removes.

### D9. Claude Code project memory follows the dev clone

`~/.claude/projects/-home-walt--config-nvim/memory/` moves to `~/.claude/projects/-home-walt-fun-time-arcane-centaur/memory/`, since development sessions start in the dev clone. `lazy-lock-straight-to-main.md` is rewritten to point at the starter repository.

## Risks / Trade-offs

- [`after/ftplugin/` or `indent/fsharp.vim` misbehave from a plugin directory] → Spike before the rename, against a scratch copy installed through lazy; the change does not proceed until it passes.
- [Keymaps moving to `VeryLazy` change which-key behaviour or race fast input] → Exercised in the spike; if it regresses, global keymaps load at the end of `setup()` instead.
- [release-please cannot tag every merge without a manual step] → Verified before the workflow is relied on. Fallback: merge the release PR by hand as part of the merge routine.
- [A non-conventional PR title produces no release] → PR titles are written conventionally; the merge routine checks the title before merging.
- [Two branches in flight conflict with the rename] → Rename lands as a pure move-and-rewrite commit; `feat/add-remote-session-profile` and `feat/add-terraform-support` are rebased afterwards. Files those branches add under `lua/` (`lua/plugins/iron.lua` on `feat/add-terraform-support`) are moved by hand; files under `after/` and `docker/` keep their paths.
- [Pins drift between machines that forget to commit the starter's lockfile] → Same discipline as today, moved to the starter repository.
- [The whole repository, `docs/` and `openspec/` included, is cloned into every machine's lazy directory] → Accepted; it is a few MB and keeps one repository.

## Migration Plan

1. Spike: install a scratch branch of the distribution through lazy under `NVIM_APPNAME`, confirm `after/ftplugin/`, `indent/fsharp.vim` and `VeryLazy` keymaps.
2. Rename and setup restructure on a branch in the current checkout; validate under `NVIM_APPNAME=arcane-dev` against the branch.
3. Create `arcane-centaur-starter`; move `lazy-lock.json` into it.
4. Add release-please; merge; confirm the first tag exists.
5. On this machine: move the checkout to `~/fun-time/arcane-centaur`, install the starter into `~/.config/nvim`, create `~/.config/arcane-dev`, move the Claude memory directory.
6. Rebase `feat/add-remote-session-profile` and `feat/add-terraform-support`; refresh their mirrors on `main`.

Rollback: until step 5, `~/.config/nvim` is untouched. After step 5, move the checkout back to `~/.config/nvim` and check out the last pre-rename commit.

## Open Questions

- Can release-please create the tag in the same workflow run that auto-merges its release PR, or does tagging every merge need a PAT or a manual merge?
- Does `lazy.core.cache.find` locate a starter `config.*` module before the starter's directory is fully on the runtimepath at `M.init()` time? LazyVim relies on it; confirm in the spike.
