## 1. Measure the assumptions before building on them

Each item below is an assumption in `design.md` that has not been measured. Record the outcome inline as a `>` note, and correct the design where it was wrong.

- [ ] 1.1 Run `mise latest <tool>` and `mise latest <tool>@<line>` for every pin in every `mise/*.toml`, and record which resolve, how long the whole pass takes, and what a failure looks like (exit code, stderr) when a tool cannot be resolved (D2)
- [ ] 1.2 Check how `mise latest <tool>@<line>` behaves for a line with no newer release than the pin, and for the non-semver netcoredbg pin (D3)
- [ ] 1.3 Run `mise latest` for a `github:` tool with `GH_TOKEN` set to a bad token and with it unset, and record what each prints (Risks)
- [ ] 1.4 In a throwaway copy of the plugin directory (`XDG_DATA_HOME` pointed at a temporary directory, populated by `make plugins`), run a headless `Lazy! update` with `scripts/lazy-headless-errors.lua` loaded, and confirm it writes `lazy-lock.json`, exits 0, and leaves no prompt waiting (D5)
- [ ] 1.5 Confirm that `git checkout lazy-lock.json` followed by `make plugins` returns every plugin in that copy to its previous commit (D5)
- [ ] 1.6 Find how to silence lazy's per-plugin log lines in the headless check while keeping errors visible (D5)

## 2. Version comparison and pin rewriting

- [ ] 2.1 Add a helper to `scripts/provision.sh` that lists every `tool = "version"` pin in a `mise/<group>.toml`, keeping quoted backend-prefixed names such as `"npm:yaml-language-server"` intact
- [ ] 2.2 Add a helper that returns a version's line (`major.minor`, or `0.minor` for `0.x`) and reports a version that is not `major.minor.patch` as having no line
- [ ] 2.3 Add a helper that rewrites one pin's version in place, changing only that line, and fails if the pin is not found exactly once
- [ ] 2.4 Add a helper that lists `file:line` for every line under `docs/modules/ROOT/pages/` containing a given version string

## 3. `make outdated`

- [ ] 3.1 Add the `outdated` target: for each group file, show each pin with the newest release in its line and overall, marking pins that are current; continue past a tool that cannot be resolved and name it
- [ ] 3.2 Add the plugin section: headless lazy check, then each plugin with a pending update with its locked and newest commit
- [ ] 3.3 Confirm `make outdated` changes nothing: `git status` clean, `conf.d` and the plugin directory unchanged

## 4. `make update`

- [ ] 4.1 Add the `update` target for mise pins: apply in-line bumps, list crossing bumps with `make update TOOL=<name>`, and name the install target for each changed group
- [ ] 4.2 Support `TOOL=<name>`: bump that tool to the newest release overall, fail with the list of pin names if no pin has that name
- [ ] 4.3 After each bump, list the docs lines containing the old version, or say there are none
- [ ] 4.4 Add the plugin step: headless `Lazy! update` with the error shim, then the lockfile diff and the plugins that changed commit, then the revert command
- [ ] 4.5 Support `ONLY=mise` and `ONLY=plugins`
- [ ] 4.6 Add `outdated` and `update` to `.PHONY` and confirm `make help` lists both

## 5. Documentation

- [ ] 5.1 Add a section on checking for and applying updates to `getting-started.adoc`, giving the order: `make outdated`, `make update`, review the diff and the listed docs lines, run the install target, commit
- [ ] 5.2 State in that section that crossing a version line needs `TOOL=`, and why, and how to revert a plugin update
- [ ] 5.3 Build the docs and check the new section renders

## 6. Validation

- [ ] 6.1 Add `## Change · add-pin-update` to `openspec/TEST_PLAN.md` with Prepare / Validate / Raise PR & merge / Post-merge subsections, one Validate step per spec scenario
- [ ] 6.2 Run `find . -name '*.lua' -print0 | xargs -0 luac -p` and `openspec validate add-pin-update --strict`
- [ ] 6.3 Walk every Validate step on this machine, ticking each only once confirmed, and logging any defect and its fix inline
- [ ] 6.4 Refresh the mirror of this change's artifacts on `main` whenever a branch commit changes them

## 7. Close out

- [ ] 7.1 Raise the PR with an explicit `--title` once every validation step is ticked
- [ ] 7.2 Archive the change, then check the `host-provisioning` and `docs-getting-started` Purposes still match their requirements, since archive does not touch existing Purpose prose
- [ ] 7.3 Add a later change for the `Makefile` pins to `recommendations/ideas.md`
