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
- Editing the user's shell rc files. (nvm's installer used to be the exception; nvm is gone since D13.)
- ~~Upgrading tools that already meet the minimum.~~ **Reversed by D13 for the mise-managed tools:** they converge to the pin. Idempotence now means "a tool at its pin is left alone". The vendor-installed tools (.NET SDKs, Roslyn, ghcup, win32yank) still keep "sufficient is left alone".
- Replacing the manual docs.

## Decisions

### D1 — Make, with bash and strict flags, one shell per recipe
`SHELL := bash`, `.SHELLFLAGS := -euo pipefail -c` and `.ONESHELL:`.

Every recipe then runs as one strict bash script. Any failing command aborts it, and make prints `make: *** [<target>] Error N`, which names the step for free. That is the "fail loudly" requirement met by make rather than by our own code.

`.ONESHELL` lets a recipe hold an early `exit 0` for the already-satisfied case without contorting the logic.

- *Alternative: a bash `install.sh` with a step function.* It would work, but it reimplements targets, dependencies and per-step invocation, all of which make already has. The user asked for make.
- *Alternative: Ansible.* It adds a dependency to install a dependency.

### D2 — Phony targets with in-recipe version checks, not file targets
> **Partly superseded by D13.** Targets stay phony. The mise-managed tools no longer accept "a sufficient version elsewhere on `PATH`": mise installs the pin, and an other install that resolves first is reported instead.

Every target is `.PHONY` and starts with a `have`/`version-ge` guard. File targets like `~/.local/bin/tree-sitter` were rejected for three reasons:
- They cannot express "a sufficient version exists elsewhere on `PATH`", which is the `/opt/nvim-linux-x86_64` case on OX.
- A too-old file would look up to date.
- A partial download would satisfy them.

Version comparison uses `sort -V`, which is available on every target host.

### D3 — Download to a temp dir, verify, then `install` into place
> **Now applies only to `mise` itself, Roslyn and win32yank.** mise downloads, verifies and installs everything pinned in `mise/` (D13).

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
> **Superseded by D13 for release binaries,** which are pinned in `mise/<group>.toml`. The Makefile keeps `?=` pins only for what mise does not install: `MISE_VERSION`, `ROSLYN_VERSION`, `WIN32YANK_VERSION`, `DOTNET_CHANNELS`.

`NVIM_VERSION ?= v0.12.6`, `TS_VERSION ?= 0.27.1`, `NVM_VERSION ?= 0.40.8`, `LAZYGIT_VERSION ?= 0.65.1`, plus the language tools.

Neovim moves from the docs' floating `stable` tag to an exact pin. A fresh machine provisioned next month should get what was tested.

Minimums are separate variables (`NVIM_MIN := 0.12.0`, `TS_MIN := 0.26.1`), because "what we install" and "what we accept" differ.

### D5 — `PATH` is extended inside make only
The Makefile exports `PATH := $(HOME)/.local/bin:$(PATH)`, so later steps find tools installed by earlier ones even on a fresh account where `~/.local/bin` is not yet on `PATH`. `doctor` checks the *inherited* `PATH`, saved before the export, and prints the line to add. It never appends to `~/.bashrc` or `~/.zshrc`.

### D6 — Node through nvm, sourced per recipe
> **Superseded by D13.** Node is a mise tool. Recipes reach it through the shims on `PATH`, so nothing is sourced and nothing edits a shell rc file.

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
> **Amended by D13.** `lazygit`, `lua` and netcoredbg (in `dotnet`) install through mise, and each group stays opt-in by having its own pin file. The rest of the split is unchanged.
>
> **Amended 2026-12-10.** `dotnet` installs channels 11 and 10: Microsoft ended support for .NET 8 on 2026-11-10, and .NET 11 (STS) is released and in support (`releases-index.json`, read 2026-12-10). Branch `fix/makefile-wslu-csharprepl`.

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

### D13 — Release binaries are pinned in `mise/` and installed by mise; the Makefile stays the entry point
**Decided 2026-11-25.** Every release-binary tool moves from a hand-written download recipe to a line in a mise pin file:

| File | Tools | Installed by |
|---|---|---|
| `mise/base.toml` | `neovim`, `tree-sitter`, `node` | `make install` (`neovim`, `tree-sitter`, `node` targets) |
| `mise/lazygit.toml` | `lazygit` | `make lazygit` |
| `mise/lua.toml` | `lua-language-server`, `stylua` | `make lua` |
| `mise/dotnet.toml` | `github:Samsung/netcoredbg` | `make dotnet` |

Each target runs `mise install <tool>@<pin>` with the version read from the repository file, then **activates** the group: it copies the file to `~/.config/mise/conf.d/arcane-centaur-<group>.toml`, and only once every pin in it is installed. Files in `conf.d` are global, so the pinned tools resolve from any directory. A `mise.toml` at the repo root would only apply inside `~/.config/nvim`, and `nvim` started from another project would not see it. One file per group keeps the opt-in split of D11: a group's tools are only active once its target has run.

**Copy, not symlink.** The first version symlinked the repository file into `conf.d`. A container check showed the flaw: with a symlink, editing a pin applies to the whole machine at once, before any `make` runs. A bad `tree-sitter = "0.0.0"` made every later `tree-sitter` call try to auto-install 0.0.0 through the shim and fail. The same would follow from checking out a branch with different pins in the live `~/.config/nvim`. With the copy, nothing changes until a target succeeds. After the same bad bump, `make tree-sitter` failed naming the target and `tree-sitter` still ran 0.27.1. `make doctor` reports each group as active, not active, or differing from the repository (the cue to run its target).

Because the shims follow only the active copy, the per-tool targets verify the pinned install directly (`mise exec <tool>@<pin> -- <cmd> --version`). The internal `base-active` step in `make install` then checks that `nvim`, `tree-sitter`, `node` and `npm` resolve through the shims.

`mise` itself is the one new download recipe (D3 pattern, `MISE_VERSION`). Tools reach the user's shell through `~/.local/share/mise/shims` on `PATH`, ahead of `~/.local/bin`. Shims work in any process that inherits `PATH`, including the language servers Neovim spawns. `mise activate` works through a shell hook instead, so it only applies where the rc file has run. Nothing edits a shell rc file; `make install` and `make doctor` print the line to add.

**Why.** The config is under active development, and its prerequisites change with it. Under D3/D4, every new or bumped tool was a recipe to write or edit (download URL, asset name, unpack, verify, install, re-verify); those recipes were most of the Makefile. Under D13 it is one line in a pin file, the pins become one place the docs can point at, and Node no longer needs nvm sourced in every recipe that uses it (D6).

**Checked before deciding**, in a throwaway `ubuntu:24.04` container with mise 2026.11.14: the registry resolves `neovim`, `tree-sitter`, `lazygit`, `lua-language-server` and `stylua` to their aqua backends and `node` to mise's core plugin. `netcoredbg` is not in the registry; `github:Samsung/netcoredbg` installs its release asset. All seven installed from a `conf.d` file in 7.7 s, and each one's `--version` ran through the shims at the pinned version (lua-language-server prints `3.18.2-dev`).

**What changes in behaviour:**
- Converge to the pin, not "sufficient is left alone" (Non-Goals, D2). A host with a sufficient Neovim under `/opt` now also gets mise's 0.12.6, and `shadow-check` warns while the `/opt` one resolves first. Every machine then runs the version that was tested, which matters more while the config is changing than avoiding a duplicate install.
- `shadow-check` gains `mise_shadow_check`: for each mise-managed command with a shim, it warns when the user's own `PATH` resolves the command elsewhere (an nvm `node`, an `/opt` `nvim`, a `~/.local/bin` copy from the earlier recipes).
- Pins for mise tools are no longer overridable as make variables. Changing one is an edit to `mise/<group>.toml` and a re-run of its target, which under active development is a commit anyway.

**Stays in the Makefile:** apt (needs `sudo`), the .NET SDKs via `dotnet-install.sh` (side by side in `~/.dotnet`), the dotnet global tools, Roslyn (an Azure NuGet feed, not a release asset), ghcup (a vendor installer), win32yank (a Windows `.exe` that mise's Linux asset matching would not choose), the check-only targets, `doctor`, `plugins`, `parsers` and `test-fresh`.

- *Alternative: keep D3/D4 recipes.* Already working, but every tool change costs a recipe edit, which is the cost this decision removes.
- *Alternative: mason.nvim for the language servers.* Covers only editor tooling (not Neovim, Node, `tree-sitter` or the .NET SDK) and changes how the config resolves binaries. Not taken.
- *Alternative: publish the config as a lazy.nvim distribution (`publish-as-lazy-distribution`).* It answered the other half of "getting the config onto a machine" (installing and updating the config itself through `:Lazy sync`) and was declined the same day; see `recommendations/ideas.md`, *Declined*. With it gone, this change is the single install route.

## Risks / Trade-offs

- **Docs and pin drift.** → The spec requires the docs to match `mise/*.toml` and the Makefile's own pins. The tasks include a grep check. The guide says where the pins live.
- **mise is a new dependency and a registry the config does not control.** A registry entry can change backend between mise releases. → `MISE_VERSION` is pinned, so the registry only moves when that pin is bumped, and `make test-fresh` is the check to run when it is.
- **Shims add a process hop** to every `nvim` and language-server start. Measured in a container, averaged over 20 runs: `nvim --headless --clean +qa` took 19 ms through the shim against 9 ms direct; `tree-sitter --version` 12 ms both ways. → About 10 ms per `nvim` start, paid once per launch, not per keystroke. If it is ever felt, the fallback is putting `$(mise where neovim)/bin` on `PATH` for `nvim` alone.
- **Vendor installer URLs change** (ghcup, dotnet-install). → `curl -f` makes a moved URL fail loudly rather than piping an HTML error page into bash.
- **Piping vendor scripts into bash** is a trust decision the manual docs already make. → The Makefile downloads each script to the temp dir and runs it from there, no `curl | bash`. That way a truncated download fails instead of half-executing.
- **`test-fresh` is slow** (apt, Neovim, Node, every plugin, every parser compile, several minutes) and needs network. → It is opt-in and documented as such, not part of `install`.
- **WSL-specific and shadow-detection paths can't run in the container.** → They are covered by the manual TEST_PLAN section on a real host.
- **x86_64 only.** The release asset names are architecture-specific. → `uname -m` is checked once and the run refuses on anything else, rather than downloading the wrong binary.

## Migration Plan

Additive. Existing machines can run `make doctor` to see where they stand. On a machine provisioned by hand or by the pre-D13 recipes, `make install` adds the mise copies alongside what is there; `shadow-check` names each older copy that still resolves first (nvm's `node`, `/opt` or `~/.local/bin` `nvim`, `~/.local/bin/tree-sitter`), and removing those is left to the user. Rollback is deleting the `Makefile`, `mise/` and the `~/.config/mise/conf.d/arcane-centaur-*.toml` copies, and reverting the treesitter module move, which is behaviour-neutral.
