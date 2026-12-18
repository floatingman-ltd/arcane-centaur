## 1. Measure the assumptions before building on them

Each item below is an assumption in `design.md` that has not been measured. Record the outcome inline as a `>` note, and correct the design where it was wrong.

- [x] 1.1 Run `mise latest <tool>` and `mise latest <tool>@<line>` for every pin in every `mise/*.toml`, and record which resolve, how long the whole pass takes, and what a failure looks like (exit code, stderr) when a tool cannot be resolved (D2)
  > 2026-12-14, mise 2026.11.14: all nine pins resolve, both forms. The whole pass (18 calls) took 3.4 s with an empty `MISE_CACHE_DIR` and 0.5 s warm. An unknown tool exits 1 with three `mise ERROR` lines on stderr, the first naming the tool (`nosuchtool-xyz not found in mise tool registry`). Results: neovim 0.12.6 → 0.12.7 in line, 0.13.0 overall; tree-sitter 0.27.1 → 0.27.2 both; node 24.22.3 → 24.22.3 in `24.22`, 26.15.0 overall; lazygit 0.65.1 → 0.68.0 overall; lua-language-server 3.18.2 → 3.19.4 overall; stylua 2.6.0 → 2.7.0 overall; netcoredbg, yamlfmt and yaml-language-server current.
- [x] 1.2 Check how `mise latest <tool>@<line>` behaves for a line with no newer release than the pin, and for the non-semver netcoredbg pin (D3)
  > A line whose newest release is the pin returns the pin (`lazygit@0.65` → 0.65.1). A prefix with no release at all (`neovim@9.9`) exits **0 with empty output**, so the code must treat empty as "no release in line", not as success. `github:Samsung/netcoredbg@3.2` and `@3.2.0-1092` both return `3.2.0-1092`.
- [x] 1.3 Run `mise latest` for a `github:` tool with `GH_TOKEN` set to a bad token and with it unset, and record what each prints (Risks)
  > Both print `3.2.0-1092` and exit 0: `mise latest` reads `github:` tools from the `mise-versions.jdx.dev` proxy (`MISE_VERBOSE=1` shows `GET https://mise-versions.jdx.dev/api/github/repos/Samsung/netcoredbg/releases/latest 200 OK`), and sends no token. The token is used only when the proxy fails: with the proxy pointed at a closed port, mise retried, then fell back to api.github.com and failed with exit 1, `401 Unauthorized`, `github auth: yes (token from GITHUB_TOKEN)` and a hint naming the variable. The design's Risks entry is corrected to say so.
- [x] 1.4 In a throwaway copy of the plugin directory (`XDG_DATA_HOME` pointed at a temporary directory, populated by `make plugins`), run a headless `Lazy! update` with `scripts/lazy-headless-errors.lua` loaded, and confirm it writes `lazy-lock.json`, exits 0, and leaves no prompt waiting (D5)
  > `XDG_DATA_HOME`, `XDG_STATE_HOME` and `XDG_CACHE_HOME` under `/tmp/pinupd`, `MISE_DATA_DIR` kept at `~/.local/share/mise` (otherwise mise follows `XDG_DATA_HOME` and finds no tools). `make plugins` populated 48 plugin directories in 11.6 s (`lazy-lock.json` has 49 entries; one is disabled by `cond`). `nvim --headless --cmd "luafile scripts/lazy-headless-errors.lua" "+Lazy! update" +qa </dev/null` exited 0 in 1 s with no prompt, and rewrote `lazy-lock.json` with one line changed: nvim-lspconfig 6b6f65d → be6090f, the only plugin whose HEAD moved. It wrote 307 lines of per-plugin log. Exit 0 alone does not prove the build steps passed, so the update step runs `scripts/lazy-restore-check.lua` after it, as `make plugins` does.
- [x] 1.5 Confirm that `git checkout lazy-lock.json` followed by `make plugins` returns every plugin in that copy to its previous commit (D5)
  > Confirmed: after the revert all 48 plugin HEADs matched the list recorded before the update, and `make plugins` exited 0.
- [x] 1.6 Find how to silence lazy's per-plugin log lines in the headless check while keeping errors visible (D5)
  > lazy's `headless = { process, log, task, colors }` options (`lazy/core/config.lua`) gate every headless line. Setting all four to false on `require("lazy.core.config").options` after `setup()` silences them; failures stay readable through `require("lazy.core.plugin").has_errors(p)`, which `scripts/lazy-outdated.lua` names on stderr. In the throwaway directory the check took 2 s and printed only `nvim-lspconfig 6b6f65d be6090f`. `check()` runs `git fetch`, so it writes under each plugin's `.git`; checked-out commits and working trees are unchanged.

## 2. Version comparison and pin rewriting

- [x] 2.1 Add a helper to `scripts/provision.sh` that lists every `tool = "version"` pin in a `mise/<group>.toml`, keeping quoted backend-prefixed names such as `"npm:yaml-language-server"` intact
  > The existing `mise_pins` already strips the quotes from a key such as `"npm:yaml-language-server"` and keeps the backend prefix; `mise_pins_all` wraps it to list `group tool version` across every group file.
- [x] 2.2 Add a helper that returns a version's line (`major`, or `0.minor` for `0.x`) and reports a version that is not `major.minor.patch` as having no line
  > `pin_line`: 0.12.6 → `0.12`, 24.22.3 → `24`, 2.6.0 → `2`; `3.2.0-1092` and `1.2` fail with no output.
- [x] 2.3 Add a helper that rewrites one pin's version in place, changing only that line, and fails if the pin is not found exactly once
  > `pin_set`: on a scratch copy, one line changed for `neovim` and for `npm:yaml-language-server`; a missing pin and a duplicated pin each fail naming the count (0, 2).
- [x] 2.4 Add a helper that lists `file:line` for every line under `docs/modules/ROOT/pages/` containing a given version string
  > `docs_lines`: matches `v0.12.6` but not a longer version containing the string. It also finds `languages/setup.adoc`, which the design's list of version-stating pages omitted, and the example 401 message at `getting-started.adoc:756`, the kind of coincidental hit D6 is there for.

## 3. `make outdated`

- [x] 3.1 Add the `outdated` target: for each group file, show each pin with the newest release in its line and overall, marking pins that are current; continue past a tool that cannot be resolved and name it
  > Measured 2026-12-14: the table showed neovim 0.12.6 / 0.12.7 / 0.13.0, node 24.22.3 / 24.24.0 / 26.15.0, and the rest as in 1.1, each marked current, behind in line, newer line, or both. With a scratch pin file holding `nosuchtool-xyz`, the report named it with mise's first error line and went on to the next pin; exit 0.
- [x] 3.2 Add the plugin section: headless lazy check, then each plugin with a pending update with its locked and newest commit
  > Printed `nvim-lspconfig 6b6f65d be6090f` and `apply with: make update ONLY=plugins`. Runs `scripts/lazy-outdated.lua` (from 1.6). Skips the plugin section with a warning, still exit 0, when nvim is missing or this checkout is not the config nvim loads.
- [x] 3.3 Confirm `make outdated` changes nothing: `git status` clean, `conf.d` and the plugin directory unchanged
  > On this machine: md5 of every `~/.config/mise/conf.d/` file, each plugin's HEAD and `git status --porcelain` count, and the repo's `git status` were identical before and after. Took 2.4 s.

## 4. `make update`

- [x] 4.1 Add the `update` target for mise pins: apply in-line bumps, list crossing bumps with `make update TOOL=<name>`, and name the install target for each changed group
  > `make update ONLY=mise`: neovim 0.12.6 → 0.12.7, tree-sitter → 0.27.2, node → 24.24.0, lua-language-server → 3.19.4, stylua → 2.7.0, one diff line each; held back neovim → 0.13.0, node → 26.15.0, lazygit → 0.68.0 with their `TOOL=` commands; named `make install` for base and `make lua` for lua. conf.d md5s unchanged and `nvim --version` still 0.12.6. A tool mise cannot resolve is named and skipped, the other bumps still apply, and the target then exits 1 naming it.
- [x] 4.2 Support `TOOL=<name>`: bump that tool to the newest release overall, fail with the list of pin names if no pin has that name
  > `TOOL=neovim` changed only `neovim = "0.13.0"`; `TOOL=bogus` failed listing the nine pin names; `TOOL=yamlfmt` said it was already the newest. `TOOL=` implies mise only: plugins are not updated.
- [x] 4.3 After each bump, list the docs lines containing the old version, or say there are none
  > Listed for each bump, e.g. 0.12.6 → `getting-started.adoc:154`, `:180`, `:756`; 3.18.2 → `languages/lua.adoc:122`, `languages/setup.adoc:126`.
- [x] 4.4 Add the plugin step: headless `Lazy! update` with the error shim, then the lockfile diff and the plugins that changed commit, then the revert command
  > In the throwaway plugin directory: printed the `--stat`, `nvim-lspconfig 6b6f65d -> be6090f` and the revert command; a second run said every plugin was already newest. With bracey.vim moved back one commit and an `npm` stub exiting 1 ahead of the shims, the target failed naming bracey.vim, printed the full lazy log, and, because nvim-lspconfig had already been written to `lazy-lock.json`, printed the revert command too.
  > Defect found and fixed: the first version of the failure path did not mention that `lazy-lock.json` may already be rewritten; it now warns with the revert command when it differs from the copy taken before the update.
- [x] 4.5 Support `ONLY=mise` and `ONLY=plugins`
  > `ONLY=mise` left `lazy-lock.json` unchanged; `ONLY=plugins` left `mise/` unchanged; `ONLY=both` and `ONLY=plugins TOOL=node` each fail with a message.
- [x] 4.6 Add `outdated` and `update` to `.PHONY` and confirm `make help` lists both
  > `make help` lists `outdated` and `update` beneath `doctor`.

## 5. Documentation

- [x] 5.1 Add a section on checking for and applying updates to `getting-started.adoc`, giving the order: `make outdated`, `make update`, review the diff and the listed docs lines, run the install target, commit
  > `getting-started.adoc` `[[updating-pins]]` "Checking for and applying updates", after the Makefile variables, with the five steps as an ordered list. The pin note now points to it.
- [x] 5.2 State in that section that crossing a version line needs `TOOL=`, and why, and how to revert a plugin update
  > Covered in the same section, with `ONLY=` and the build-failure case. The section's examples avoid exact pinned versions, so they do not go stale on a bump (found during the PU.8 walk).
- [x] 5.3 Build the docs and check the new section renders
  > Antora build exit 0; the five warnings are the ones `main` already has, none from `getting-started.adoc`. Checked in the built HTML, not in a browser.

## 6. Validation

- [x] 6.1 Add `## Change · add-pin-update` to `openspec/TEST_PLAN.md` with Prepare / Validate / Raise PR & merge / Post-merge subsections, one Validate step per spec scenario
  > PU.1-PU.13; the netcoredbg scenario is exercised by temporarily pinning `3.1.3-1062`, since the real pin is current.
- [x] 6.2 Run `find . -name '*.lua' -print0 | xargs -0 luac -p` and `openspec validate add-pin-update --strict`
  > `luac -p` clean; `Change 'add-pin-update' is valid`.
- [x] 6.3 Walk every Validate step on this machine, ticking each only once confirmed, and logging any defect and its fix inline
  > Walked 2026-12-14 from the shell (every step is a `make` run; none involves the editor UI), plugin updates in the throwaway directory. Two defects found and fixed, logged under PU.8 and PU.11.
- [x] 6.4 Refresh the mirror of this change's artifacts on `main` whenever a branch commit changes them
  > Refreshed 2026-12-14 after `7656fad`, which changed the proposal, design, host-provisioning spec and tasks. Re-run on every later branch commit that touches an artifact.

## 7. Close out

- [x] 7.1 Raise the PR with an explicit `--title` once every validation step is ticked
  > PR #214, `feat/add-pin-update`, merged into `main` as b3d2162.
- [x] 7.2 Archive the change, then check the `host-provisioning` and `docs-getting-started` Purposes still match their requirements, since archive does not touch existing Purpose prose
  > Archived 2026-12-18; Purposes checked in the same commit.
- [x] 7.3 Add a later change for the `Makefile` pins to `recommendations/ideas.md`
  > Entry 9 in *Things we'd like to add*.
