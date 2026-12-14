## 1. Spike: runtime directories and ordering from a plugin directory

- [ ] 1.1 On a scratch branch, add a minimal `lua/arcane/init.lua` and self-spec (D3) without renaming anything else; push it.
- [ ] 1.2 Create a throwaway starter under `NVIM_APPNAME=arcane-spike` that installs the scratch branch through lazy.nvim (`branch = "<scratch>"`).
- [ ] 1.3 Open an F# file: confirm `after/ftplugin/fsharp.lua` maps are present and `indentexpr` is `FSharpIndent()`; open a line after `let x =` and confirm indentation with no `luaeval` error in `:messages`.
- [ ] 1.4 Add `after/ftplugin/fsharp.lua` to the throwaway starter; confirm it runs after the distribution's (record `:scriptnames` order).
- [ ] 1.5 Load global keymaps on `User VeryLazy`; confirm which-key shows them and fast `<leader>` sequences still resolve, including `<leader>gcv` in visual mode.
- [ ] 1.6 Confirm `require("lazy.core.cache").find("config.options")` finds the throwaway starter's module at the point options load (design Open Question 2).
- [ ] 1.7 Record findings in `design.md`; amend D3/D4 if any check failed. Delete the scratch branch and `~/.config/arcane-spike`, `~/.local/share/arcane-spike`, `~/.local/state/arcane-spike`.

## 2. Spike: release-please tagging every merge

- [ ] 2.1 Determine whether release-please can create the tag in the same run that auto-merges its release PR with `GITHUB_TOKEN`, or whether a PAT or GitHub App token is needed; resolve design Open Question 1 and amend D7.

## 3. Rename into the arcane namespace

- [ ] 3.1 One commit of `git mv` only: `lua/options.lua` → `lua/arcane/config/options.lua`, `lua/keymaps.lua` → `lua/arcane/config/keymaps.lua`, `lua/config/` → `lua/arcane/config/`, `lua/plugins/` → `lua/arcane/plugins/` (D2).
- [ ] 3.2 Rewrite every `require("config.…")`, `require("options")`, `require("keymaps")` and `luaeval('require("config.…")')` (including `indent/fsharp.vim`) to the `arcane.` names; grep confirms no old module name remains.
- [ ] 3.3 Add `lua/arcane/init.lua` with `setup()` and `M.load(name)` (D3, D4); add the self-spec to `lua/arcane/plugins/init.lua`.
- [ ] 3.4 Remove root `init.lua` and `lua/loader/`.
- [ ] 3.5 Add `arcane.util.root()` (D5); switch `cheatsheet`, `research`, `mdpdf`, `confluence` and `lazygit` to it; grep confirms no `stdpath("config")` remains under `lua/arcane/`.
- [ ] 3.6 `find . -name '*.lua' -print0 | xargs -0 luac -p` passes.

## 4. Starter repositories

- [ ] 4.1 Create `floatingman-ltd/arcane-centaur-starter`: `init.lua`, `lua/config/lazy.lua` per D1, empty `lua/plugins/`, `.gitignore`, `readme.md`.
- [ ] 4.2 Move `lazy-lock.json` from this repository into the starter; remove it here.
- [ ] 4.3 Create the development starter `~/.config/arcane-dev` (D8) with `dev = { path = "~/fun-time" }` and `dev = true` on the distribution spec; decide whether it lives in the starter repository as a second entry point or as local files, and record it in `design.md`.

## 5. Release tagging

- [ ] 5.1 Add `.github/workflows/release-please.yml`, `release-please-config.json` and `.release-please-manifest.json` (`release-type: simple`) per the result of 2.1.
- [ ] 5.2 Record in `CLAUDE.md` that squash-merge PR titles must be conventional commits.

## 6. Documentation

- [ ] 6.1 `getting-started.adoc`: install by cloning the starter; updates via `:Lazy sync`; `:Lazy restore` to apply committed pins.
- [ ] 6.2 Architecture page and `CLAUDE.md` Architecture section: new layout, `arcane.setup()` order, hook files, `NVIM_APPNAME=arcane-dev` development flow, `lazy-lock.json` now in the starter.
- [ ] 6.3 `readme.md`: install instructions point at the starter.
- [ ] 6.4 Update every docs page and cheatsheet that names `lua/config/…`, `lua/plugins/…`, `lua/options.lua` or `lua/keymaps.lua`.

## 7. Validation

- [ ] 7.1 Add `## Change · publish-as-lazy-distribution` to `openspec/TEST_PLAN.md` covering every scenario in `specs/`.
- [ ] 7.2 Walk the test plan interactively under `NVIM_APPNAME=arcane-dev` against the branch; check off only what was confirmed.

## 8. Release and migrate this machine

- [ ] 8.1 Raise the PR with a conventional title; merge; confirm the first release tag exists.
- [ ] 8.2 Move the checkout from `~/.config/nvim` to `~/fun-time/arcane-centaur`; clone the starter into `~/.config/nvim`; launch and confirm the release tag is installed and `:messages` is clean.
- [ ] 8.3 Move `~/.claude/projects/-home-walt--config-nvim/memory/` to `~/.claude/projects/-home-walt-fun-time-arcane-centaur/memory/`; rewrite `lazy-lock-straight-to-main.md` to point at the starter repository (D9).
- [ ] 8.4 Update `.serena/project.yml` and the Serena MCP entry in `~/.claude.json` if either names `~/.config/nvim`.

## 9. Rebase branches in flight

- [ ] 9.1 Rebase `feat/add-remote-session-profile` onto the rename; resolve `require` rewrites in `terminal.lua`, `options.lua`, `lualine.lua`; refresh its mirror on `main`.
- [ ] 9.2 Rebase `feat/add-terraform-support`; move the new `lua/plugins/iron.lua` into `lua/arcane/plugins/`; resolve `lsp.lua`, `conform.lua`, `dotnet.lua`, `treesitter.lua`; refresh its mirror on `main`.
- [ ] 9.3 Check `feat/add-antora-diagram-rendering` touches no renamed file; refresh its mirror if its artifacts mention old paths.

## 10. Post-merge

- [ ] 10.1 On a second machine (or a clean `NVIM_APPNAME`), install from the starter alone and confirm the full config loads; log in `openspec/DEFERRED_VERIFICATION.md` if no second machine is available.
