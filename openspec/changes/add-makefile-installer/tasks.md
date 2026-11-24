# Tasks

## 1. Shared parser list

- [ ] 1.1 Create `lua/config/treesitter_parsers.lua` returning the parser list now inline in `lua/plugins/treesitter.lua`. Change the plugin to `ts.install(require("config.treesitter_parsers"))`. Verify with `luac -p`, then confirm in a live session that `:checkhealth nvim-treesitter` lists the same installed parsers as before.

## 2. Makefile skeleton and guards

- [x] 2.1 Add `Makefile` with `SHELL := bash`, `.SHELLFLAGS := -euo pipefail -c`, `.ONESHELL:`, `.DEFAULT_GOAL := help`, the version pins and minimums as `?=`/`:=` variables, the saved inherited `PATH`, and `export PATH := $(HOME)/.local/bin:$(PATH)` (D1, D4, D5). Verify that `make` prints help and `make -n install` lists steps without running them.
- [x] 2.2 Add the shared helpers: `have`, `version-ge` via `sort -V`, the temp-dir-with-trap download pattern, and the root, `apt-get` and `uname -m` x86_64 refusals. Verify: `sudo make install` exits non-zero with the run-as-user message, and a stubbed `PATH` without `apt-get` gives the docs-pointing message.
- [x] 2.3 Add the `help` target, generated from `## ` comments on each target. Verify that every target in the spec appears with a description.

## 3. Base toolchain targets

- [x] 3.1 `apt` target: the "Required for everyone" package list, skipped when `dpkg-query` shows all of it installed. Verify that a second run reports satisfied without invoking `sudo`.
- [x] 3.2 `neovim` target: accepts any `nvim` ≥ `NVIM_MIN` on `PATH`, otherwise installs the `NVIM_VERSION` tarball into `~/.local` with the symlink, verifying from the temp dir first (D3). Verify on a host with no nvim, and that it skips on OX, where `/opt` holds 0.12.6.
- [x] 3.3 `tree-sitter` target, same pattern, with a warning when an older binary still resolves first. Verify by installing over a fake `tree-sitter` 0.20.8 placed earlier on `PATH`, and that a forced bad `TS_VERSION=0.0.0` fails, names the target, and leaves `~/.local/bin` untouched.
- [ ] 3.4 `node` target: nvm `NVM_VERSION` installer, downloaded and then run (no pipe), then `nvm install --lts` and `nvm alias default lts/*`. Skips if nvm and node are already present (D6). Verify that `node --version` works in a new zsh and a new bash.
- [x] 3.5 `plugins` target: headless `Lazy! restore` with nvm sourced, then fail on `git diff --quiet lazy-lock.json` (D8). Verify with an empty `~/.local/share/nvim/lazy`, and that the lockfile is unchanged afterwards.
- [ ] 3.6 `parsers` target: headless `install(...):wait(600000)` using the shared list (D7), failing if any parser is missing afterwards. Verify after deleting the parser directory, and that removing `tree-sitter` from `PATH` makes it fail loudly instead of passing.
- [ ] 3.6a Fix the fresh-install defects that `test-fresh` surfaced (D12): avante.nvim spec moved to `avante-corp/avante.nvim` (with doc links), haskell-tools lockfile branch changed to `main`, lazy.nvim bootstrap checks out the lockfile pin, and `plugins` fails on plugin task errors. Verify that `make test-fresh` gets past `plugins` with an unchanged lockfile and no `task failed` line, and that `<leader>aa` opens avante on OX after `:Lazy sync`.
- [x] 3.7 `install` target chaining `apt neovim tree-sitter node plugins parsers shadow-check`. Verify that a second full run is a no-op and exits 0.

## 4. Doctor and shadow detection

- [x] 4.1 `shadow-check` fragment (D9): multiple `nvim` on `PATH` with versions, snap, apt `neovim`/`neovim-runtime`, nvim AppImages, and `nvim.exe` under WSL. Each prints a warning with a suggested command and never removes anything. Verify on OX, which should report the orphaned `neovim-runtime` and the Windows `nvim.exe` 0.10.4, and confirm that `dpkg -l` is unchanged afterwards.
- [x] 4.2 `doctor` target: a present/version/minimum line per base and opt-in tool, the inherited `PATH` check for `~/.local/bin` with the line to add, then `shadow-check`, always exiting 0. Verify on OX, and with `env PATH=/usr/bin:/bin make doctor`, which should show the PATH warning.

## 5. Opt-in targets

Each opt-in target gets a "make target" line in its section of `languages/setup.adoc` or `getting-started.adoc` as part of the same task.

- [ ] 5.1 `lazygit` (release binary, `LAZYGIT_VERSION`). Verify `lazygit --version` and that `<leader>gg` opens the float.
- [ ] 5.2 `lua`: lua-language-server and stylua release binaries. Verify that `:checkhealth vim.lsp` shows lua_ls attached on a Lua buffer, and that format-on-save runs stylua.
- [ ] 5.3 `dotnet`: `dotnet-install.sh` for channels 8 and 10 into `~/.dotnet`, the dotnet tools from `languages/setup.adoc`, and the netcoredbg release. Verify that `dotnet --list-sdks` shows both, and that an `.fs` buffer attaches fsautocomplete.
- [ ] 5.4 `haskell`: ghcup non-interactive, then ghc, cabal and hls. Verify that `haskell-language-server-wrapper --version` runs.
- [ ] 5.5 `docker` (check Docker and Compose v2, then build `docker/lisp-swank`) and `lisp` (depends on `docker`, plus `mit-scheme`; Clojure, Fennel and Janet check-only). Verify that without Docker running it fails with the docs link, and with Docker it builds the images.
- [x] 5.6 `wsl` (wslu via apt, win32yank release) and `ai` (check-only for `claude`/`copilot`). Verify that `make ai` without `claude` on `PATH` reports and exits without installing, and that `make wsl` on a non-WSL host says it is not applicable.

## 6. Fresh-install test

- [x] 6.1 `test-fresh` target (D10): `docker run --rm` on `ubuntu:24.04` with the tree bind-mounted read-only, a non-root sudo user, the copy into `~/.config/nvim`, then `make install`, propagating the exit status. Verify that it passes on the current tree, and that a deliberately broken pin makes it fail with the target named.

## 7. Documentation

- [x] 7.1 Add a "One-command install" section at the top of `getting-started.adoc`: the bootstrap (`sudo apt install -y git make`, clone, `make install`), `make doctor`, the opt-in target table, and the note that the Makefile owns the version pins. Switch the Neovim snippet to the pinned version. Verify by building the docs site with `./docker/antora/run.sh antora-playbook.yml` and checking the section renders.
- [x] 7.2 Check that the docs versions match the pins: grep every pinned version in the Makefile against `getting-started.adoc` and `languages/setup.adoc`, with no mismatches.

## 8. Validation

- [x] 8.1 Add `## Change · add-makefile-installer` to `openspec/TEST_PLAN.md` with Prepare / Validate / Raise PR & merge / Post-merge subsections. It must cover `make test-fresh`, a real-host `make install` on an existing machine (OX), `make doctor` shadow findings on OX and on lisp-2 after the snap removal, and the live-session parser and highlight check after task 1.1.
- [ ] 8.2 Walk the TEST_PLAN section interactively, ticking items only when confirmed. Run `find . -name '*.lua' -print0 | xargs -0 luac -p` and `openspec validate add-makefile-installer --strict`.

## Workflow follow-up

- Mirror the change artifacts onto `main` while the work is on a branch, per CLAUDE.md, and refresh the mirror whenever an artifact changes on the branch.
- After merge, run `/openspec-archive-change`, then write the `host-provisioning` Purpose by hand if archive leaves the TBD placeholder.
