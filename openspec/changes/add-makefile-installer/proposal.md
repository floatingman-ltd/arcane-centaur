# Proposal

## Why

Provisioning a machine for this config is a manual walk through `getting-started.adoc` and `languages/setup.adoc`. These are a dozen copy-paste blocks, and some of them fail without making it obvious. On 2026-11-23 a pasted `tree-sitter` one-liner aborted part-way and nothing was installed. Nvim then reported `ENOENT: 'tree-sitter'` for every parser, and it took two rounds to work out that the binary had never landed in `~/.local/bin`. The same session found shadowing Neovim installs on two machines: a snap on `lisp-2`, and on `OX` an orphaned apt `neovim-runtime` plus a Windows `nvim.exe` on the WSL `PATH`. Today nothing detects these.

A `Makefile` at the repo root gives one entry point (`make install`) that is resumable, stops at the first failure with the failing target named, and leaves out what you don't use. The docs already sort the prerequisites into "required for everyone" and "required per feature". That split maps directly onto a default target plus opt-in targets.

## What Changes

- **Add `Makefile`** at the repo root. Plain `make` prints help and installs nothing.
- **`make install`** covers the base toolchain from "Required for everyone":
  - the apt packages (the only step that uses `sudo`)
  - mise, which then installs Neovim 0.12.6, the `tree-sitter` CLI 0.27.1 and Node.js 24.22.3 at the pins in `mise/base.toml`
  - then a headless `Lazy! restore` and a blocking parser build.
- **Each step is its own target** and is idempotent: a tool already at its pin is left alone, so re-running after a failure resumes from the failed step.
- **Release binaries are pinned in `mise/<group>.toml`** and installed by mise (design D13). When its target succeeds, each group file is copied into `~/.config/mise/conf.d/`, so the pins apply globally while their source stays in the repository. Bumping a tool is a one-line edit followed by its target. Tools mise cannot fetch (mise itself, Roslyn, win32yank, the .NET SDK channels) keep overridable Make variables, e.g. `make dotnet ROSLYN_VERSION=…`.
- **Opt-in targets** mirror the docs: `lua`, `dotnet`, `haskell`, `lisp`, `lazygit`, `wsl`, `docker`, `ai`. Tools that can't be pinned and scripted cleanly are check-only. They report and link to the docs rather than installing.
- **`make doctor`** is report-only:
  - checks every prerequisite's presence and version
  - warns about shadowing Neovim installs (snap, apt `neovim`/`neovim-runtime`, AppImage, Windows `nvim.exe`, and more than one `nvim` on `PATH`)
  - checks that `~/.local/bin` is on `PATH`.

  It never removes anything. `make install` runs the same shadow check and warns.
- **`make test-fresh`** runs `make install` inside a throwaway `ubuntu:24.04` container. This is the honest test of "a fresh machine", in keeping with the containers-first rule.
- **Move the treesitter parser list** out of `lua/plugins/treesitter.lua` into `lua/config/treesitter_parsers.lua`. The plugin spec and the Makefile's parser build then read one list.
- **Document it.** `getting-started.adoc` gains a "One-command install" section ahead of the manual steps. The manual steps stay, because they explain *why* each tool is needed.

Not breaking. The manual route still works.

## Capabilities

### New Capabilities

- `host-provisioning`: how a machine is provisioned for this config. This covers the `Makefile` entry points, the idempotent and fail-loud contract, pinned versions, opt-in feature targets, the shadow-install detection, and the containerised fresh-install test.

### Modified Capabilities

- `docs-getting-started`: getting-started must document the one-command install. It must keep stating the manual steps for every tool, and the versions it states must match the pins in `mise/*.toml` and the Makefile.

## Impact

| Area | Change |
|---|---|
| `Makefile` | new |
| `mise/base.toml`, `mise/lazygit.toml`, `mise/lua.toml`, `mise/dotnet.toml` | new — release-binary pins, one file per install group (D13) |
| `lua/config/treesitter_parsers.lua` | new — the parser list |
| `lua/plugins/treesitter.lua` | reads the list from the new module; behaviour unchanged |
| `docs/.../getting-started.adoc` | "One-command install" section; version notes point at the Makefile pins |
| `docs/.../languages/setup.adoc` | a line per language naming its `make` target |
| `openspec/TEST_PLAN.md` | new `## Change · add-makefile-installer` section |
| `lua/plugins/avante.lua`, `lazy-lock.json`, `lua/loader/init.lua` | fresh-install defects found by `make test-fresh`: avante's transferred repo, haskell-tools' renamed branch, lazy.nvim's bootstrap pin (design D12) |

**Runtime behaviour changes only via the parser-list move.** The Makefile itself runs outside Neovim. Manual validation must still cover a real `make install` on a clean host, not only `make test-fresh`.

**Out of scope:**
- Installing Docker Engine. It needs a vendor apt repo, a group change and a re-login, and on WSL it is Docker Desktop. `make docker` verifies it and builds the repo's images.
- Installing Claude Code or the Copilot CLI. Both are account-bound, so `make ai` checks only.
- Removing shadowing installs.
- Non-Ubuntu/Debian hosts and macOS. The Makefile refuses with a clear message where `apt-get` is absent.
- Terraform. `add-terraform-support` is still on its branch, and it can add a `terraform` target when it lands.
