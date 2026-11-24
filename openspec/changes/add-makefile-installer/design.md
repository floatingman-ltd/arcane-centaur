# Design

## Context

The prerequisites currently live only as prose and shell blocks in `docs/modules/ROOT/pages/getting-started.adoc` (base toolchain, Docker, per-feature tools, WSL) and `languages/setup.adoc` (per language). Versions are pinned there by hand: tree-sitter 0.27.1, nvm 0.40.8, lazygit 0.65.1. Neovim is the floating `stable` tag.

The treesitter parser list is inline in `lua/plugins/treesitter.lua`'s `config`, which calls `ts.install{...}` asynchronously at startup. A headless `nvim +qa` exits before those builds finish, so parsers can only be built from a script if the script waits on them explicitly. nvim-treesitter `main` supports this: `install()` returns a task with `:wait(ms)`.

Target hosts are Ubuntu 24.04, native or under WSL2. Both machines seen so far run zsh, while the docs' snippets assume bash.

## Goals / Non-Goals

**Goals:**
- One file to read to know what gets installed and at which version.
- Make's own dependency and failure semantics do the work. No hand-written step runner.
- `make doctor` is safe to run anywhere at any time.

**Non-Goals:**
- Editing the user's shell rc files. The one exception is nvm's installer, which does this itself (see D6).
- Upgrading tools that already meet the minimum. Idempotence means "sufficient is left alone", not "converge to the pin".
- Replacing the manual docs.

## Decisions

### D1 — Make, with bash and strict flags, one shell per recipe
`SHELL := bash`, `.SHELLFLAGS := -euo pipefail -c` and `.ONESHELL:`.

Every recipe then runs as one strict bash script. Any failing command aborts it, and make prints `make: *** [<target>] Error N`, which names the step for free. That is the "fail loudly" requirement met by make rather than by our own code.

`.ONESHELL` lets a recipe hold an early `exit 0` for the already-satisfied case without contorting the logic.

- *Alternative: a bash `install.sh` with a step function.* It would work, but it reimplements targets, dependencies and per-step invocation, all of which make already has. The user asked for make.
- *Alternative: Ansible.* It adds a dependency to install a dependency.

### D2 — Phony targets with in-recipe version checks, not file targets
Every target is `.PHONY` and starts with a `have`/`version-ge` guard. File targets like `~/.local/bin/tree-sitter` were rejected for three reasons:
- They cannot express "a sufficient version exists elsewhere on `PATH`", which is the `/opt/nvim-linux-x86_64` case on OX.
- A too-old file would look up to date.
- A partial download would satisfy them.

Version comparison uses `sort -V`, which is available on every target host.

### D3 — Download to a temp dir, verify, then `install` into place
Each download recipe works the same way:
1. `mktemp -d` with a `trap` that removes it.
2. `curl -fSL` (`-f` turns HTTP errors into failures; the 2026-11-23 one-liner lacked it).
3. Unpack.
4. Run the new binary's `--version` **from the temp dir**.
5. Only then `install -m 755` it into `~/.local/bin`, or move the unpacked tree into `~/.local`.
6. Re-check the version through `PATH`.

A failure at any point leaves the destination untouched.

Each step's post-check warns, without failing, when the binary that resolves on `PATH` is not the one just installed.

### D4 — Pins as `?=` variables at the top of the Makefile
`NVIM_VERSION ?= v0.12.6`, `TS_VERSION ?= 0.27.1`, `NVM_VERSION ?= 0.40.8`, `LAZYGIT_VERSION ?= 0.65.1`, plus the language tools.

Neovim moves from the docs' floating `stable` tag to an exact pin. A fresh machine provisioned next month should get what was tested.

Minimums are separate variables (`NVIM_MIN := 0.12.0`, `TS_MIN := 0.26.1`), because "what we install" and "what we accept" differ.

### D5 — `PATH` is extended inside make only
The Makefile exports `PATH := $(HOME)/.local/bin:$(PATH)`, so later steps find tools installed by earlier ones even on a fresh account where `~/.local/bin` is not yet on `PATH`. `doctor` checks the *inherited* `PATH`, saved before the export, and prints the line to add. It never appends to `~/.bashrc` or `~/.zshrc`.

### D6 — Node through nvm, sourced per recipe
nvm is a shell function, not a binary, so every recipe that needs `node` sources `$NVM_DIR/nvm.sh` first. That covers `node` itself and `plugins`, because bracey's `npm install` build runs under the headless nvim.

nvm's installer is left to append its standard lines to the user's rc file, which it picks from `$SHELL`, so zsh works. Suppressing that with `PROFILE=/dev/null` would leave `node` missing in new shells, which is the more surprising outcome.

### D7 — Parser list moves to `lua/config/treesitter_parsers.lua`
It is a module returning the list. `lua/plugins/treesitter.lua` calls `ts.install(require("config.treesitter_parsers"))`, and the `parsers` target runs:

```
nvim --headless "+lua require('nvim-treesitter').install(require('config.treesitter_parsers')):wait(600000)" +qa
```

with a non-zero exit if any parser is missing afterwards. One list, so the Makefile can't drift from the editor.

- *Alternative: `:TSUpdate`.* It only updates parsers that are already installed.
- *Alternative: duplicate the list in the Makefile.* Rejected for drift.

### D8 — Plugins via `Lazy! restore`, with the lockfile guarded
The `plugins` target runs `nvim --headless "+Lazy! restore" +qa`. It copies `lazy-lock.json` first, and fails with a diff if the file differs afterwards (spec: the lockfile is unmodified). The comparison is against the copy, not `git diff`, so a working tree with uncommitted lockfile changes is not mistaken for one the restore modified.

`Lazy! restore` fetches every plugin even when nothing needs to move. That would make every re-run hit the network, so it is skipped when `scripts/lazy-lock-satisfied.lua` finds every enabled plugin already at its pinned commit.

There is a catch. lazy installs missing plugins, and runs their builds, during startup, before that script runs. On a fresh machine the check's own startup therefore does the install. The script reports any task error from that startup with exit code 2, and the target fails on it. A later restore would not re-run a build, so that startup is the only session that can see the failure.

**Headless lazy does not record failed builds as errors.** `Task:spawn` streams the process output but logs at ERROR level only in its non-headless branch, so `has_errors()` is always false for a failed build in a headless session. Both checks were inert until this was found. A container run with avante deliberately reverted to `yetone/avante.nvim` passed `make install` with the build failing.

`scripts/lazy-headless-errors.lua` is loaded with `nvim --cmd` before `init.lua`. It hooks the module loader, because lazy is not yet cloned on a fresh machine, and wraps `Task:spawn` to call `self:error()` on a non-zero exit. Output still streams. A local reproduction against a scratch `XDG_*` tree then exited 2 and named `avante.nvim`.

The shim reaches into a lazy internal (`lazy.manage.task`'s `spawn`). If lazy renames it, the shim stops wrapping and the checks go inert again, without failing. The negative container test in TEST_PLAN MI.5 exists to catch that.

### D9 — Shadow detection is a shared shell fragment
`doctor` and `install` both run the same checks:
- `type -ap nvim`, with each result's resolved path and version
- `snap list nvim`
- `dpkg-query` for `neovim` and `neovim-runtime`
- `*.appimage` named nvim in `~/.local/bin`, `/usr/local/bin` and `~/Applications`
- under WSL (`/proc/version` contains `microsoft`), `command -v nvim.exe`.

Each finding prints the source and a suggested removal command, as a warning. Nothing is removed. Removing someone's editor is not an installer's call, and the Windows install may be in deliberate use.

### D10 — `test-fresh` copies the tree into `ubuntu:24.04`
`docker run --rm` with the working tree bind-mounted read-only. Inside, a non-root user with passwordless sudo copies it to `~/.config/nvim`, so uncommitted changes are tested, and runs `apt-get install git make sudo && make install`.

This follows the containers-first rule: the fresh-machine claim is tested in a container instead of on a host someone has to wipe. It cannot exercise WSL- or snap-specific paths, which is why the manual validation also includes a real host.

### D11 — Opt-in target split: install vs check-only
The rule for each tool:
- **Install** when it is a pinned release binary or a non-interactive vendor installer: `lua` (lua-language-server and stylua releases), `dotnet` (`dotnet-install.sh` 8 and 10, the dotnet tools, the netcoredbg release), `haskell` (ghcup with `BOOTSTRAP_HASKELL_NONINTERACTIVE=1`), `lazygit`, and `wsl` (wslu via apt, win32yank release).
- **Check-only** for anything account-bound or needing a re-login: `ai` (claude, copilot) and Docker itself. `docker` checks Docker plus Compose v2, then builds `docker/lisp-swank`.
- `lisp` depends on `docker`, plus `mit-scheme` via apt. Clojure, Fennel and Janet are check-only with links, because their install routes vary too much to pin honestly.

### D12 — Fresh-install defects found by `test-fresh` are fixed in this change
The first two container runs on 2026-11-23 failed on three defects. None of them was caused by the Makefile; they are latent breakage that any fresh install hits, and only the existing machines' state had been hiding them. They are fixed here because `make install` cannot meet its spec until they are:

- **avante.nvim's build never ran.** Upstream moved `yetone/avante.nvim` to `avante-corp/avante.nvim`. git follows the redirect, but avante's `build.sh` calls the GitHub API with `curl -s` and no `-L`, so it gets a 301 and an empty artifact URL. OX had no avante `build/` directory either. Fix: the spec now names `avante-corp/avante.nvim`. lazy's `origin` task switches existing clones' remotes on their next sync. The doc links are updated too.
- **haskell-tools.nvim's lockfile branch was stale.** Upstream renamed its default branch from `master` to `main`. A fresh clone records `main`, so the lockfile was rewritten. Fix: the lockfile entry now says `main`, with the same commit.
- **lazy.nvim was never at its pinned commit on a fresh machine.** The bootstrap in `lua/loader/init.lua` clones the `stable` tag, and `Lazy restore` does not move lazy.nvim itself, so the lockfile was rewritten to whatever `stable` was that day. Fix: after cloning, the bootstrap checks out the commit pinned in `lazy-lock.json`. This also helps the manual route.

The `plugins` target now also fails when any plugin's build task errored (`scripts/lazy-restore-check.lua`), and prints the lockfile diff when the lockfile changes. Before this, the avante failure scrolled past in the clone output.

## Risks / Trade-offs

- **Docs and Makefile versions drift.** → The spec requires them to match. The tasks include a grep check. The guide says the Makefile owns the pins.
- **Vendor installer URLs change** (ghcup, dotnet-install, nvm). → They are pinned where the vendor allows it (nvm tag). `curl -f` makes a moved URL fail loudly rather than piping an HTML error page into bash.
- **Piping vendor scripts into bash** is a trust decision the manual docs already make. → The Makefile downloads each script to the temp dir and runs it from there, no `curl | bash`. That way a truncated download fails instead of half-executing.
- **`test-fresh` is slow** (apt, Neovim, Node, every plugin, every parser compile, several minutes) and needs network. → It is opt-in and documented as such, not part of `install`.
- **WSL-specific and shadow-detection paths can't run in the container.** → They are covered by the manual TEST_PLAN section on a real host.
- **x86_64 only.** The release asset names are architecture-specific. → `uname -m` is checked once and the run refuses on anything else, rather than downloading the wrong binary.

## Migration Plan

Additive. Existing machines can run `make doctor` to see where they stand. Rollback is deleting the `Makefile` and reverting the treesitter module move, which is behaviour-neutral.
