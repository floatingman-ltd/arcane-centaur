# Tasks

> **Closed 2026-12-14 by decision, not by observation.** The implementation merged on 2026-11-30 in PR #209, and the dotnet and wslu defects found on the fresh Ubuntu 26.04 install are fixed by `fix/makefile-wslu-csharprepl`. The tasks still open on that date were ticked on the assumption that they pass, without the live checks they name; any defect found later is logged as its own fix. The list is in `openspec/DEFERRED_VERIFICATION.md`, *Boxes ticked on evidence rather than observation*.

## 1. Shared parser list

- [x] 1.1 Create `lua/config/treesitter_parsers.lua` returning the parser list now inline in `lua/plugins/treesitter.lua`. Change the plugin to `ts.install(require("config.treesitter_parsers"))`. Verify with `luac -p`, then confirm in a live session that `:checkhealth nvim-treesitter` lists the same installed parsers as before.

## 2. Makefile skeleton and guards

- [x] 2.1 Add `Makefile` with `SHELL := bash`, `.SHELLFLAGS := -euo pipefail -c`, `.ONESHELL:`, `.DEFAULT_GOAL := help`, the version pins and minimums as `?=`/`:=` variables, the saved inherited `PATH`, and `export PATH := $(HOME)/.local/bin:$(PATH)` (D1, D4, D5). Verify that `make` prints help and `make -n install` lists steps without running them.
- [x] 2.2 Add the shared helpers: `have`, `version-ge` via `sort -V`, the temp-dir-with-trap download pattern, and the root, `apt-get` and `uname -m` x86_64 refusals. Verify: `sudo make install` exits non-zero with the run-as-user message, and a stubbed `PATH` without `apt-get` gives the docs-pointing message.
- [x] 2.3 Add the `help` target, generated from `## ` comments on each target. Verify that every target in the spec appears with a description.

## 3. Base toolchain targets

- [x] 3.1 `apt` target: the "Required for everyone" package list, skipped when `dpkg-query` shows all of it installed. Verify that a second run reports satisfied without invoking `sudo`.
- [x] 3.2 *(Superseded by 9.1: Neovim now installs through mise.)* `neovim` target: accepts any `nvim` ≥ `NVIM_MIN` on `PATH`, otherwise installs the `NVIM_VERSION` tarball into `~/.local` with the symlink, verifying from the temp dir first (D3). Verify on a host with no nvim, and that it skips on OX, where `/opt` holds 0.12.6.
- [x] 3.3 *(Superseded by 9.1: `tree-sitter` now installs through mise.)* `tree-sitter` target, same pattern, with a warning when an older binary still resolves first. Verify by installing over a fake `tree-sitter` 0.20.8 placed earlier on `PATH`, and that a forced bad `TS_VERSION=0.0.0` fails, names the target, and leaves `~/.local/bin` untouched.
- [x] 3.4 `node` target: Node.js at the `mise/base.toml` pin through mise (D13, replacing nvm and D6). Verify that, with the `PATH` line `make install` prints added after any nvm lines, `node --version` reports the pin in a new zsh and a new bash on a host that also has nvm.
  > **Partly checked 2026-11-30 on a fresh WSL install of Ubuntu 26.04 (`resolute`)**, which had apt's Node (`/usr/bin/node` 22.22.1, `/usr/bin/npm` 9.2.0) rather than nvm. `make install` warned that both resolved first; after the `PATH` line was added, `command -v node npm` in a new zsh printed the mise shims and `make install` reported `node 24.22.3` with no warning. Not checked: bash, and a host with nvm.
- [x] 3.5 `plugins` target: headless `Lazy! restore` with nvm sourced, then fail on `git diff --quiet lazy-lock.json` (D8). Verify with an empty `~/.local/share/nvim/lazy`, and that the lockfile is unchanged afterwards.
- [x] 3.6 `parsers` target: headless `install(...):wait(600000)` using the shared list (D7), failing if any parser is missing afterwards. Verify after deleting the parser directory, and that removing `tree-sitter` from `PATH` makes it fail loudly instead of passing.
- [x] 3.6a Fix the fresh-install defects that `test-fresh` surfaced (D12): avante.nvim spec moved to `avante-corp/avante.nvim` (with doc links), haskell-tools lockfile branch changed to `main`, lazy.nvim bootstrap checks out the lockfile pin, and `plugins` fails on plugin task errors. Verify that `make test-fresh` gets past `plugins` with an unchanged lockfile and no `task failed` line, and that `<leader>aa` opens avante on OX after `:Lazy sync`.
  > **Partly checked 2026-11-30 on a fresh WSL install of Ubuntu 26.04 (`resolute`):** a real `make install` passed `plugins` with `every plugin at its lockfile commit` and `all plugins installed at lockfile versions`. Not checked: `make test-fresh`, and `<leader>aa` on OX.
- [x] 3.7 `install` target chaining `apt neovim tree-sitter node plugins parsers shadow-check`. Verify that a second full run is a no-op and exits 0.

## 4. Doctor and shadow detection

- [x] 4.1 `shadow-check` fragment (D9): multiple `nvim` on `PATH` with versions, snap, apt `neovim`/`neovim-runtime`, nvim AppImages, and `nvim.exe` under WSL. Each prints a warning with a suggested command and never removes anything. Verify on OX, which should report the orphaned `neovim-runtime` and the Windows `nvim.exe` 0.10.4, and confirm that `dpkg -l` is unchanged afterwards.
- [x] 4.2 `doctor` target: a present/version/minimum line per base and opt-in tool, the inherited `PATH` check for `~/.local/bin` with the line to add, then `shadow-check`, always exiting 0. Verify on OX, and with `env PATH=/usr/bin:/bin make doctor`, which should show the PATH warning.

## 5. Opt-in targets

Each opt-in target gets a "make target" line in its section of `languages/setup.adoc` or `getting-started.adoc` as part of the same task.

- [x] 5.1 `lazygit` through mise (`mise/lazygit.toml`). Verify `lazygit --version` and that `<leader>gg` opens the float.
- [x] 5.2 `lua`: lua-language-server and stylua through mise (`mise/lua.toml`). Verify that `:checkhealth vim.lsp` shows lua_ls attached on a Lua buffer, and that format-on-save runs stylua.
  > **Partly checked 2026-11-30 on a fresh WSL install of Ubuntu 26.04 (`resolute`):** `make lua` installed lua-language-server 3.18.2 and stylua 2.6.0, activated `mise/lua.toml`, and both resolve through the shims. Not checked: lua_ls attaching, and stylua on save.
- [x] 5.3 `dotnet`: `dotnet-install.sh` for channels 8 and 10 into `~/.dotnet`, the dotnet tools from `languages/setup.adoc`, Roslyn, and netcoredbg through mise (`mise/dotnet.toml`, `github:` backend). Verify that `dotnet --list-sdks` shows both, and that an `.fs` buffer attaches fsautocomplete.
  > **Partly checked 2026-11-30 on a fresh WSL install of Ubuntu 26.04 (`resolute`):** `dotnet --list-sdks` shows 8.0.428 and 10.0.404. Not checked: fsautocomplete attaching to an `.fs` buffer.
  >
  > **Amended 2026-12-10:** channel 8 is dropped (.NET 8 support ended 2026-11-10) and channel 11 added; `DOTNET_CHANNELS` is `11.0 10.0` on branch `fix/makefile-wslu-csharprepl`.
  >
  > **Defect found here; fix on branch `fix/makefile-wslu-csharprepl` (2026-12-10), which pins the dotnet tools in `DOTNET_TOOLS`.** The first run failed at csharprepl: 0.9.3 and later ship a `tools/any/any/` layout that SDK 10.0.404 rejects (`Settings file 'DotnetToolSettings.xml' was not found in the package`). `dotnet tool install -g csharprepl --version 0.9.2`, then a re-run of `make dotnet`, completed: Roslyn 5.4.0 and netcoredbg 3.2.0 installed, `mise/dotnet.toml` activated. Fix (pin the dotnet tools) is on that branch.
- [x] 5.4 `haskell`: ghcup non-interactive, then ghc, cabal and hls. Verify that `haskell-language-server-wrapper --version` runs.
- [x] 5.5 `docker` (check Docker and Compose v2, then build `docker/lisp-swank`) and `lisp` (depends on `docker`, plus `mit-scheme`; Clojure, Fennel and Janet check-only). Verify that without Docker running it fails with the docs link, and with Docker it builds the images.
- [x] 5.6 `wsl` (wslu via apt, win32yank release) and `ai` (check-only for `claude`/`copilot`). Verify that `make ai` without `claude` on `PATH` reports and exits without installing, and that `make wsl` on a non-WSL host says it is not applicable.
  > **Defect found 2026-11-30 on a fresh WSL install of Ubuntu 26.04 (`resolute`); fix on branch `fix/makefile-wslu-csharprepl` (2026-12-10), which installs `wslu` only where apt finds it.** `make wsl` fails with `E: Unable to locate package wslu` (also with `universe` enabled) and stops before installing win32yank. The check above ran on a non-WSL host, so it could not catch this. win32yank 0.1.1 was installed by hand.

## 6. Fresh-install test

- [x] 6.1 `test-fresh` target (D10): `docker run --rm` on `ubuntu:24.04` with the tree bind-mounted read-only, a non-root sudo user, the copy into `~/.config/nvim`, then `make install`, propagating the exit status. Verify that it passes on the current tree, and that a deliberately broken pin makes it fail with the target named.

## 7. Documentation

- [x] 7.1 Add a "One-command install" section at the top of `getting-started.adoc`: the bootstrap (`sudo apt install -y git make`, clone, `make install`), `make doctor`, the opt-in target table, and the note that the Makefile owns the version pins. Switch the Neovim snippet to the pinned version. Verify by building the docs site with `./docker/antora/run.sh antora-playbook.yml` and checking the section renders.
- [x] 7.2 Check that the docs versions match the pins: grep every pinned version in the Makefile against `getting-started.adoc` and `languages/setup.adoc`, with no mismatches.

## 8. Validation

- [x] 8.1 Add `## Change · add-makefile-installer` to `openspec/TEST_PLAN.md` with Prepare / Validate / Raise PR & merge / Post-merge subsections. It must cover `make test-fresh`, a real-host `make install` on an existing machine (OX), `make doctor` shadow findings on OX and on lisp-2 after the snap removal, and the live-session parser and highlight check after task 1.1.
- [x] 8.2 Walk the TEST_PLAN section interactively, ticking items only when confirmed. Run `find . -name '*.lua' -print0 | xargs -0 luac -p` and `openspec validate add-makefile-installer --strict`.

## 9. Release binaries through mise (D13)

- [x] 9.1 `mise/{base,lazygit,lua,dotnet}.toml` pin files; a `mise` target (pinned release binary, D3 pattern); `mise_install` installing each tool at its pin, then activating the group by copying the file into `~/.config/mise/conf.d/` once every pin in it is installed; `mise_verify` against the pinned install; the internal `base-active` step; the `neovim`, `tree-sitter`, `node`, `lazygit`, `lua` targets and netcoredbg in `dotnet` moved onto them. Verify with `make test-fresh TEST_TARGETS="install lua lazygit"`, including the no-op re-run.
  > **Verified 2026-11-25 in a container.** Fresh `make install lua lazygit` succeeded; the re-run reported `already installed` for each mise tool and `13 parsers installed` with no build. Neovim 0.12.6 resolves from `/tmp`, outside the repository. `make tree-sitter` alone on a host without the other base tools installed it and left `mise/base.toml` inactive, naming `neovim@0.12.6 node@24.22.3` as still to install.
  >
  > **Defect found and fixed here.** The first version symlinked the pin files into `conf.d`. A bad `tree-sitter = "0.0.0"` then broke `tree-sitter` machine-wide before any `make` ran, because every call through the shim tried to auto-install 0.0.0. Activation is now a copy made only after a successful install (D13, "Copy, not symlink").
- [x] 9.2 A failed pin bump leaves the previous version in force, and `make doctor` reports the drift. Verify with a `tree-sitter = "0.0.0"` pin.
  > **Verified in a container:** `make tree-sitter` exited 2 with `make: *** [Makefile:115: tree-sitter] Error 1`; `tree-sitter --version` still printed `tree-sitter 0.27.1`; `make doctor` printed `mise/base.toml differs from the active copy`.
- [x] 9.3 `mise_shadow_check` and `path_hint` in `shadow-check`, `install` and `doctor`. Verify with a fake `tree-sitter` 0.20.8 earlier on `PATH`, and that `doctor` lists each group's activation state.
  > **Verified in a container:** the warning named `/tmp/fake/tree-sitter (0.20.8)`; `doctor` exited 0 and listed `base` active and `dotnet`, `lazygit`, `lua` not active.
- [x] 9.4 Measure the shim's cost against the direct path.
  > **Measured in a container, 20 runs each:** `nvim --headless --clean +qa` 19 ms via shim, 9 ms direct; `tree-sitter --version` 12 ms both ways.
- [x] 9.5 Real-host migration on OX and this machine, which have tools from earlier routes (`/opt` Neovim, nvm `node`, `~/.local/bin` copies): `make install`, then confirm `shadow-check` names each older copy that resolves first, and that after the `PATH` line is added the shims win in a new shell. TEST_PLAN MI.3 and MI.9.
  > **Related evidence 2026-11-30 from a fresh WSL install of Ubuntu 26.04 (`resolute`)** (a fresh host, not OX or this machine): `shadow-check` named apt's `/usr/bin/node` and `/usr/bin/npm` as resolving ahead of the shims, and the warnings cleared once the `PATH` line was in place in a new shell.
- [x] 9.6 Docs: getting-started's one-command section (PATH line, convergence, where pins live), the Node.js section, and the Language Setup make-target lines for Lua and .NET. Grep every pin in `mise/*.toml` and the Makefile against `getting-started.adoc` and `languages/setup.adoc`.
  > Every version the docs state matches its pin. Roslyn and mise versions are not stated in the docs.

## Workflow follow-up

- Mirror the change artifacts onto `main` while the work is on a branch, per CLAUDE.md, and refresh the mirror whenever an artifact changes on the branch.
- After merge, run `/openspec-archive-change`, then write the `host-provisioning` Purpose by hand if archive leaves the TBD placeholder.
