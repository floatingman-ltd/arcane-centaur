# publish-as-lazy-distribution - declined

**Declined 2026-11-25** in favour of `make install` plus mise (`add-makefile-installer`, merged as #209). The decision and its reasoning are in `recommendations/ideas.md`, *Declined*. The branch `feat/publish-as-lazy-distribution` held no work of its own (it pointed at a commit already on `main`) and was deleted on 2026-12-10.

The files beside this one are the OpenSpec proposal as written, restored byte for byte from commit `49b4b27` ("Propose publish-as-lazy-distribution", 2026-11-25). That commit was on `feat/add-makefile-installer`, which was deleted after its squash merge, so it was reachable from no branch and would have been lost to garbage collection. They sit here rather than under `openspec/` because the change was never built: `openspec list` should not show it as in flight, and the archive holds only shipped work.

## What the proposal was

Turn this repository into a lazy.nvim plugin, the shape LazyVim uses, so that development and daily use are separate. Every machine would install tagged releases from a second `arcane-centaur-starter` repository and update through `:Lazy sync`. Development would move to a dev clone at `~/fun-time/arcane-centaur`.

## Findings

Read from upstream sources and this repository on 2026-11-25, recorded in `design.md` *Context*:

- **LazyVim's layout is two repositories.** `LazyVim/starter` installs `{ "LazyVim/LazyVim", import = "lazyvim.plugins" }`, then `{ import = "plugins" }`, with `defaults.version = false`. The distribution declares itself `priority = 10000, lazy = false, version = "*"`. The starter commits `lazy-lock.json`; the distribution never touches it.
- **Hook files.** LazyVim's `M.load(name)` requires `lazyvim.config.<name>`, then the user's `config.<name>` if `lazy.core.cache.find` locates it. Options load before plugin specs; keymaps and autocmds load on `VeryLazy`.
- **A plugin's `after/` joins the runtimepath** (`Loader.add_to_rtp`), sorted before the starter's own `after/`. Whether `after/ftplugin/` and `indent/fsharp.vim` (which calls `luaeval` into `fsharp_indent`) behave from a plugin directory was never tested; it was to be the first spike.
- **lazy.nvim `dev` mode** defaults to `~/projects` with `fallback = false`, so a `dev = true` spec whose directory is missing does not fall back to git.
- **Asset paths.** `cheatsheet.lua`, `research.lua`, `mdpdf.lua` and `confluence.lua` build paths from `stdpath("config")` and would break once the config lives in lazy's plugin directory. `lazygit.lua` already resolves its script relative to its own file, which is the pattern they would need.
- **Commit subjects.** 28 of the last 30 first-parent commits on `main` were conventional; the two exceptions were squash titles of feature PRs. release-please would need every PR title written conventionally.

## Why it was declined

- **Cost.** A breaking rename of every Lua module under `arcane.*`; two in-flight branches (`feat/add-remote-session-profile`, `feat/add-terraform-support`) to rebase over it; a second repository to keep in step; release-please tagging to set up.
- **An unanswered question.** Whether release-please can tag every merge without a personal access token or a manual merge of its release PR. A release PR merged with the default `GITHUB_TOKEN` does not trigger further workflows.
- **Make plus mise does more of the job.** Both changes answer "how does this config get onto a machine". The installer does it without a rename, and also installs the host tools (Neovim, `tree-sitter`, Node, language servers), which the distribution left as manual doc steps.

## What was given up

Isolation between development and daily use: `~/.config/nvim` stays both the checkout and the live editor, so a half-finished branch is the editor in use. A `git worktree` for branch work keeps the live tree on `main` without the restructure.

## If it comes back

Start from `design.md` *Migration Plan* step 1, the spike: install a scratch branch through lazy under `NVIM_APPNAME` and confirm `after/ftplugin/`, `indent/fsharp.vim` and `VeryLazy` keymaps work from a plugin directory. Answer the release-please question before relying on tagging. The module rename now also has to cover everything merged since 2026-11-25, including the Makefile's assumption that the repository is `~/.config/nvim`.
