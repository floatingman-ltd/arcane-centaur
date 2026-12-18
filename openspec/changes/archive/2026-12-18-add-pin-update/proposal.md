## Why

`make install` and the group targets apply whatever the pins say, but nothing says when a pin is behind. Finding out means running `mise latest` per tool by hand, or `mise outdated --bump`, which reads the machine's `~/.config/mise/conf.d/` copies rather than the repo's `mise/<group>.toml`, and whose `upgrade --bump --pin` would write the new version into that copy, which is the wrong file. Plugins have the same gap: `lazy-lock.json` moves only when someone runs `:Lazy update` interactively. Measured 2026-12-14, the pins were behind on neovim (0.12.6, newest 0.12.7 in its line and 0.13.0 overall), node (24.22.3; 24.24.0 and 26.15.0), tree-sitter, lazygit, lua-language-server and stylua, and one plugin had an update pending.

## What Changes

- **`make outdated`**: reports every pin in `mise/*.toml` against the newest release in its own line and the newest release overall, and every plugin in `lazy-lock.json` with a pending update. It changes nothing, like `make doctor`.
- **`make update`**: rewrites the repo pin files, never the `conf.d` copies, and leaves the diff for review. By default it applies only bumps that stay within a pin's version line: its major version, or `0.minor` for a `0.x` version. A bump that crosses a line, such as neovim 0.12 → 0.13 or node 24 → 26, is listed with the command that applies it, and is applied only when named explicitly with `TOOL=`.
- **`make update` for plugins**: runs a headless lazy update, so `lazy-lock.json` and the installed plugins move together, and reports the lockfile diff.
- **Docs pins**: after a bump, `make update` lists every docs line that still states the old version, so the same commit can correct them.
- Installing a bumped pin still goes through the normal targets (`make install`, `make <group>`), so a pin takes effect only when its target succeeds.
- **Out of scope**, left to a later change: the `Makefile` pins (`MISE_VERSION`, `ROSLYN_VERSION`, `WIN32YANK_VERSION`, `DOTNET_TOOLS`, `DOTNET_CHANNELS`), treesitter parsers, and apt packages.

Not breaking. No existing target changes behaviour.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `host-provisioning`: gains requirements for reporting outdated pins without changing anything, for bumping the repo pin files and not the active copies, for holding back bumps that cross a version line, and for updating plugins through the lockfile.
- `docs-getting-started`: gains a requirement that the guide documents `make outdated` and `make update`, including that a pin bump is reviewed, installed through its target and committed with its docs.

## Impact

| Area | Change |
|---|---|
| `Makefile` | new `outdated` and `update` targets; `help` lists them |
| `scripts/provision.sh` | version-line comparison, pin-file rewrite, docs-pin scan |
| `scripts/` | a headless lazy check/update helper, reusing `lazy-headless-errors.lua` for failures |
| `docs/.../getting-started.adoc` | a section on checking for and applying updates |
| `openspec/TEST_PLAN.md` | new `## Change · add-pin-update` section |

Needs network access to the mise registry and to each plugin's git remote. `mise latest` for `github:` tools goes through the GitHub API, so the stale-token HTTP 401 already documented in getting-started applies here too.
