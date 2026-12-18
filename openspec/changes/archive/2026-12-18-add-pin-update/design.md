## Context

Pins live in two kinds of place. Release binaries are pinned in `mise/<group>.toml` (`base`, `lazygit`, `lua`, `yaml`, `dotnet`), one `tool = "version"` line each. A group's target installs every pin in it and only then copies the file to `~/.config/mise/conf.d/arcane-centaur-<group>.toml`, so a pin takes effect only when its target succeeds (design D13 of `add-makefile-installer`). Plugins are pinned by commit in `lazy-lock.json`, and `make plugins` restores them headless with `Lazy! restore`, with `scripts/lazy-headless-errors.lua` turning failed build steps into errors.

Nothing reports when a pin is behind. Each fact below was measured on 2026-12-14 with mise 2026.11.14:

- `mise outdated --bump` reads the active `conf.d` copies, not the repo files. A group that has never been installed on the machine is not reported at all.
- `mise upgrade --bump --pin` writes the new version into the config file it read, which is the `conf.d` copy. That bypasses D13: the machine's pin moves with no repo change behind it.
- `mise latest <tool>` resolves a version from the tool name alone, with no config involved, and `mise latest <tool>@<prefix>` resolves the newest release in a line. `neovim` gave 0.13.0, `neovim@0.12` gave 0.12.7, `node` gave 26.15.0 and `node@24` gave 24.24.0. It accepts backend-prefixed names (`npm:yaml-language-server`, `github:Samsung/netcoredbg`).
- One pin is not semver: netcoredbg is `3.2.0-1092`.
- `nvim --headless '+lua require("lazy").check({wait=true, show=false})'` fetches every plugin and records pending updates in each plugin's `_.updates` (`from.commit`, `to.commit`) without applying them. `lazy-lock.json` was unchanged afterwards. It printed one log line per plugin, so its output needs filtering. One plugin had an update: `nvim-lspconfig 6b6f65d -> be6090f`.
- The `docs-getting-started` spec requires every docs page that states a pinned version to change in the same commit as the pin. Versions are stated in `getting-started.adoc` (neovim, tree-sitter, node, lazygit), `languages/lua.adoc` (lua-language-server) and `languages/yaml.adoc` (yamlfmt).

## Goals / Non-Goals

**Goals:**
- One command that reports every mise pin and every plugin that is behind, without changing anything.
- One command that bumps the repo's pin files and lockfile, leaving a diff to review and commit.
- A bump never takes effect on the machine until its normal target runs.
- A bump that crosses a version line, where breaking changes are expected, is never applied by default.

**Non-Goals:**
- The `Makefile` pins (`MISE_VERSION`, `ROSLYN_VERSION`, `WIN32YANK_VERSION`, `DOTNET_TOOLS`, `DOTNET_CHANNELS`). Each needs its own lookup (GitHub releases, the Azure DevOps feed, the NuGet API) and is left to a later change.
- Treesitter parsers and apt packages.
- Committing. `make update` leaves the working tree changed and stops.
- Rewriting the docs. `make update` lists the lines; a person edits them.

## Decisions

### D1 - Two targets: `outdated` reports, `update` writes

`make outdated` changes nothing and exits 0 whatever it finds, as `make doctor` does. `make update` rewrites files and does nothing else.

*Alternative considered:* one `make update` with a `DRY_RUN=1` flag. Rejected because the safe action should be the one that takes no options to remember, and `doctor` already sets the pattern of a read-only report target.

### D2 - Versions come from `mise latest`, read against the repo files

For each `tool = "version"` line in each `mise/<group>.toml`, the targets run `mise latest <tool>@<line>` for the newest release in the pin's line and `mise latest <tool>` for the newest overall. The pin's line is its major version, as in semver's caret range; for a `0.x` version, `0.minor` is the line, because in 0.x releases a minor bump is where breaking changes go. node 24.22.3 is therefore in line `24` (newest 24.24.0), and stylua 2.6 → 2.7 stays in line. A first draft used `major.minor` for every version; measured, that hid node 24.24.0 from the report altogether and held back every minor release of a 1.x-or-later tool, so it was dropped on 2026-12-14. neovim 0.12 → 0.13 is the case this protects against: plugins that call private Neovim APIs have broken this config on version changes before.

*Alternative considered:* `mise outdated --bump --json`. Rejected because it reads the `conf.d` copies (so it reports the machine, not the repo), and a group never installed on the machine is missing from its output.

### D3 - `make update` applies in-line bumps; crossing a line needs `TOOL=`

With no arguments, `make update` applies every bump that stays in its line (neovim 0.12.6 → 0.12.7) and lists every bump that would cross a line (→ 0.13.0) with the exact command that applies it: `make update TOOL=neovim`. Naming a tool bumps that tool to the newest release overall, and only that tool.

A version that is not `major.minor.patch` (netcoredbg `3.2.0-1092`) has no line that can be computed safely. A difference is therefore always treated as crossing: reported, never applied without `TOOL=`.

*Alternative considered:* an `ALLOW_MAJOR=1` flag applying every crossing bump at once. Rejected: crossing bumps are the ones to take one at a time, each with its own validation.

### D4 - Rewrite only the version on the pin's own line

`make update` changes the quoted version on the matching `tool = "…"` line and nothing else, so comments and ordering in the pin file survive and the diff shows one line per bump. It never touches `~/.config/mise/conf.d/`. Afterwards it prints, per changed group, the target that installs it: `make install` for `base`, `make <group>` for the rest.

### D5 - Plugins: lazy's check to report, lazy's update to apply

`make outdated` runs the headless `require("lazy").check({wait=true, show=false})` and prints, for each plugin with a pending update, its name and the from and to commits. lazy's per-plugin log output is suppressed.

`make update` runs a headless `Lazy! update`, loading `scripts/lazy-headless-errors.lua` as `make plugins` does, so a failed build step fails the target. It then prints `git diff --stat lazy-lock.json` and the plugins whose commit changed.

lazy has no way to bump the lockfile without installing, so unlike the mise pins this moves the installed plugins too. Reverting is `git checkout lazy-lock.json` followed by `make plugins`, which restores every plugin to the lockfile. `make update` prints that command.

Plugins have no version lines, so D3 does not apply to them. All pending plugin updates are applied together, and catching a breaking plugin change is left to reviewing the diff and the change's validation.

*Alternative considered:* a `TOOL=` filter for plugins. Deferred: `:Lazy update <plugin>` already covers single plugins interactively.

### D6 - List docs lines that state a bumped version

For each pin it bumps, `make update` searches `docs/modules/ROOT/pages/` for the old version string and lists `file:line` for each hit, so the same commit can satisfy the `docs-getting-started` pin requirement. It does not rewrite them. A version such as `2.6.0` or `0.21.0` can appear for unrelated reasons, so a blind replace would corrupt text. If there are no hits it says so.

### D7 - Scope selection

`make outdated` and `make update` cover both kinds of pin. `make update ONLY=mise` and `make update ONLY=plugins` restrict the update to one kind, so a mise bump and a plugin update can be reviewed and committed separately.

## Risks / Trade-offs

- [`mise latest` for `github:` tools reads the `mise-versions.jdx.dev` proxy, with no token. Only when the proxy fails does mise fall back to the GitHub API, and there a stale token fails with HTTP 401 (measured 2026-12-14)] → the error is shown against that tool and the other tools are still reported; getting-started already documents the 401 cause.
- [A newer release in the registry may lack an asset for this platform] → `update` changes only the repo file; the group target fails on install, and D13 leaves the previous copy active.
- [`Lazy! update` moves installed plugins before review] → the revert command is printed, and the lockfile diff is the review point.
- [A version string in a docs line matches by coincidence] → D6 lists lines and does not edit them.
- [Network access is required] → both targets fail at the first tool or plugin that cannot be reached and name it.

## Migration Plan

Additive. No existing target changes. Rollback is reverting the commit.

## Open Questions

- Whether `make outdated` should exit non-zero when something is behind, so a scheduled job could use it. Left at exit 0, matching `doctor`, until such a job exists.
