## 1. Measure the assumptions before building on them

Each item below is an assumption in `design.md` that has not been measured. Record the outcome inline as a `>` note, and correct the design where it was wrong.

- [x] 1.1 Install `npm:@ansible/ansible-language-server@26.6.0` through mise and confirm `ansible-language-server --stdio` answers an LSP `initialize` through `mise exec` (D5)
  > Measured 2026-12-18: `mise install npm:@ansible/ansible-language-server@26.6.0` took 2.8 s. The binary is `node_modules/.bin/ansible-language-server` under `mise where`; `--version` prints `26.6.0`, so `mise_verify` can read it. Over stdio, `initialize` answered in 0.4 s with hover, completion, definition and semantic-token capabilities. The shim fails with `No version is set for shim` until the pin is active, as `yaml-language-server`'s did.
- [x] 1.2 With conform not yet loaded, start Neovim on a `yaml.ansible` file and record whether lazy.nvim's `ft = { "yaml" }` loads conform (D6)
  > **Needed.** Started headless on a file detected as `yaml.ansible`: conform was not loaded (`package.loaded.conform` nil, lazy's `_.loaded` nil). The same check on a `.yaml` file loaded it. lazy's `ft` handler matches the whole filetype, so `yaml` does not match `yaml.ansible`. Task 6.1 adds it.
- [x] 1.3 Check the server's settings schema in 26.6.0 for the pull-policy setting's name and accepted values, and whether `python.interpreterPath` must be empty when the execution environment is on (D3)
  > From 26.6.0's `SettingsManager` and `executionEnvironment.js`: `pull.policy` accepts `always`, `missing`, `never` and `tag`, default `missing`; the server honours `never` for its own pull. **But that is not enough:** every Ansible command runs as `docker run`, and Docker pulls a missing image on `run` by default. With `never` alone, opening a file with an absent tag (`v26.11.0`) pulled that image in the background. Adding `containerOptions = "--pull=never"` stopped it: no results, and no image after a further 20 s wait. The pulled `v26.11.0` was removed. Design D3 updated.
  > `python.interpreterPath` is ignored with the execution environment on: the command runner uses `python3` inside the container and wraps the command. `nvim-lspconfig`'s `python` default is harmless, so D3 no longer overrides it.
  > The `volumeMounts` bug is in `_settingsAdjustment`, which collapses a `{ default, description }` entry only when the default is not an object; `[]` is an object.
  > The log shows `Invalid ansible.executionEnvironment.containerOptions: contains disallowed shell metacharacters` on every start, whatever `containerOptions` holds. The server passes its own command strings through the same check (`Re(i)` calls `B`) and reports the failure under the `containerOptions` name. Hover, completion and lint still answer. Upstream noise, not a setting of ours.
- [x] 1.4 Open an Ansible file with no `ansible.cfg` or `.ansible-lint` above it, and record the client's root and what the server mounts into the container (`docker ps`, `docker inspect`) (D3)
  > With `ansible.cfg` at the project root: `root_dir` is that directory; each command runs in a short-lived `als_<uuid>` container with `-v <root>:<root>`, working directory `<root>`, `--user=1000`; the docs container (`ghcr_io_..._v26_11_1`, `bash`, root, no project mount) is gone when the client exits.
  > With no `ansible.cfg` or `.ansible-lint`: `root_dir` nil, no workspace folders, and the server mounts only the file's own directory (`.../roles/web/tasks`) at the same path. Hover, completion and lint all answered. **No `.git` fallback added**: it works, and mounts less. Lint sees only that directory, which matters for rules that look at the whole role.
  > Dangling Docker volumes: 10 before and 10 after these runs, so the per-command containers leave none behind.
- [x] 1.5 Time from opening a task file to the first hover answer, cold (no server container running) and warm; and record what happens with the Docker daemon stopped (D5, risks)
  > Headless, from opening a task file, `ansible.cfg` root: cold (no server container running) lint diagnostics at 4.5 s and first hover at 6.0 s; warm, hover 3.3 s and diagnostics 4.0 s. Completion follows hover within 10 ms.
  > No daemon (`DOCKER_HOST` pointed at a missing socket, rather than stopping Docker): the client starts and stays attached, Neovim exits 0, and there is no hover, completion or diagnostic. The image absent with `--pull=never`: the same.
- [x] 1.6 Confirm `ghcr.io/ansible/community-ansible-dev-tools:v26.11.1` still resolves to digest `sha256:27fa7152...` and that the experiment's results (hover, completion, lint) hold against the tag, not `latest` (D4)
  > `docker pull ...:v26.11.1` took 1.3 s, downloaded no layers, and tagged the existing image: ID `sha256:27fa7152...`, the same as `latest`. Hover on `ansible.builtin.copy` returned the module documentation; completion on a new option line under it returned 20 options, including `mode` and `owner` but not `src` or `dest`; lint reported `risky-file-permissions` on the task. Only `ansiblels` attached; `yamlls` did not.

## 2. Provisioning

- [x] 2.1 Create `docker/ansible/image` holding the pinned image reference, one line (D4)
- [x] 2.2 Create `mise/ansible.toml` pinning `npm:@ansible/ansible-language-server`, with the header comment the other group files carry
- [x] 2.3 Add a `make ansible` target following `make yaml`: the `node` shim check, a Docker check naming `make docker`, `mise_install` / `mise_verify`, activation, then `docker pull` only when `docker image inspect` misses (D5)
  > The Docker check is the target's own (`have docker`, `docker info`), not a dependency on `make docker`, which also requires Compose. Both messages name `make docker`. The image reference comes from `$(file <docker/ansible/image)` as `ANSIBLE_IMAGE`; the Makefile header now lists `ansible-language-server` with the mise pins and says where the image pin lives.
- [x] 2.4 Add the server, the pin file and the image to `make doctor`, and `ansible` to `.PHONY` and the help text
- [x] 2.5 Run `make ansible` twice on this machine; the second run downloads nothing. Confirm `make doctor` shows the server version, `mise/ansible.toml active` and the image present
  > Measured 2026-12-18. First run: server already installed (task 1.1), `activated mise/ansible.toml as ~/.config/mise/conf.d/arcane-centaur-ansible.toml`, `ansible-language-server 26.6.0` verified from the pin and through the shim, image `already present - skipping`; exit 0. Second run: `mise/ansible.toml already active`, nothing installed or downloaded; exit 0. The pull branch was exercised with `make ansible ANSIBLE_IMAGE=hello-world:latest` (pulled, then `present`, exit 0; the image was removed afterwards). `make doctor` shows `ansible-language-server 26.6.0`, `Ansible image present ghcr.io/ansible/community-ansible-dev-tools:v26.11.1` and `mise/ansible.toml active`.
- [x] 2.6 Run `make test-fresh TEST_TARGETS="install ansible"` and record the result. A container without Docker should stop at the Docker check with the `make docker` message; record whether that is the outcome
  > Measured 2026-12-18: in the fresh `ubuntu:24.04` container, `make install` completed (14 parsers built). `make ansible` then stopped at the Docker check, as designed: `docker not found - Ansible runs in a container; run make docker for what to install`, and `test-fresh` exited 2. The container has no Docker, so the install half of `make ansible` cannot be exercised there; task 2.5 covers it on this host.

## 3. Filetype detection

- [x] 3.1 Write `lua/config/ansible.lua` with the D1 rules in one `vim.filetype.add` call, and wire it from `init.lua`
  > Wired from `init.lua` just before `config.lsp`, so the rules exist before any file opens. `config.ansible` also reads the image pin for `lsp.lua`.
  > **Defect found and fixed:** the `ansible.cfg` rule was first registered at priority -1, to run after the path rules. Neovim tries negative-priority patterns only after the extension table, which had already made `site.yml` `yaml`, so the rule never ran. It now has priority 0 and the path rules priority 1. Design D1 updated.
- [x] 3.2 Confirm headless, for every scenario in `specs/ansible-filetype/spec.md`, the filetype each fixture path gets, including `antora-playbook.yml` in this repository and `ci/tasks/build.yml`
  > Headless, 13 fixture paths: `roles/web/{tasks,defaults}/main.yml`, `roles/web/handlers/main.yaml`, `group_vars/all.yml`, `inventory/host_vars/devbox/main.yml`, `playbooks/site.yml`, and `site.yml` beside an `ansible.cfg` are `yaml.ansible`; `docs/notes.yml` under that project, `roles/web/files/x.yml`, `ci/tasks/build.yml`, a plain `.yaml` and this repository's `antora-playbook.yml` are `yaml`.
- [x] 3.3 Confirm a `# vim: ft=yaml` modeline on a role task file leaves it `yaml`
  > A role task file ending `# vim: ft=yaml` opened as `yaml`.

## 4. Treesitter

- [x] 4.1 Add `yaml.ansible` to `HIGHLIGHT_FILETYPES` and `KEEP_RUNTIME_INDENT` in `lua/plugins/treesitter.lua`, extending the YAML comment beside `KEEP_RUNTIME_INDENT` to say why (D2)
- [x] 4.2 Confirm headless that an Ansible buffer has an active highlighter with the `yaml` language, and `indentexpr` `GetYAMLIndent(v:lnum)`
  > Role task file: `vim.treesitter.highlighter.active[buf]` set, language `yaml`, `indentexpr` `GetYAMLIndent(v:lnum)`. A plain `.yaml` buffer is unchanged.

## 5. Language server

- [x] 5.1 Register `ansiblels` in `lua/config/lsp.lua` with the shared `on_attach` and `capabilities` and the D3 settings, reading the image from `docker/ansible/image`; comment the `volumeMounts` workaround with the server version that needs it
- [x] 5.2 Confirm an Ansible buffer gets `ansiblels` and no `yamlls`, and a plain YAML buffer gets `yamlls` and no `ansiblels`
  > Measured with the real config, no overrides: a role task file in a project with `ansible.cfg` has `ansiblels` only, and all six shared keymaps (`gd`, `K`, `gr`, `<leader>ca`, `[d`, `]d`) are buffer-local; a plain `.yaml` file has `yamlls` only.
- [x] 5.3 Confirm hover on `ansible.builtin.copy`, option completion under it, and the `risky-file-permissions` diagnostic
  > Hover on `ansible.builtin.copy` at 3.2 s (warm); completion under it includes `mode` and `owner`, not `src` or `dest`; diagnostics `risky-file-permissions` and `yaml[trailing-spaces]` (the fixture's blank option line) at 4.0 s.
- [x] 5.4 Confirm Neovim starts cleanly and an Ansible file opens and saves with `ansible-language-server` absent from `$PATH`, and again with the image absent (no download starts)
  > Server absent (pin moved out of `conf.d`, so the shim fails): Neovim prints `Client ansiblels quit with exit code 1`, the file is written, no other error. Image absent (`docker/ansible/image` pointed at the unpulled `v26.11.0`): the client attaches, the server shows `Ansible-lint is not available. Kindly check the path or disable validation using ansible-lint`, the file is written, no diagnostics, and no image was pulled (checked 15 s later). The pin and the image file were restored afterwards.
- [x] 5.5 Syntax-check: `find . -name '*.lua' -print0 | xargs -0 luac -p`
  > `luac -p` clean on every file.
- [x] 5.6 Run `stylua --check` on the changed Lua files
  > Clean on `init.lua`, `lua/config/ansible.lua`, `lua/config/lsp.lua` and `lua/plugins/conform.lua`. `lua/plugins/treesitter.lua` reports two diffs, on the `[f` and `[F` keymap lines this change does not touch; `origin/main`'s copy reports the same two, so they predate it and are left alone.

## 6. Formatting

- [x] 6.1 Add `yaml.ansible` to conform's `ft` list (D6; task 1.2 found it needed)
- [x] 6.2 Start Neovim on an untidy Ansible file, save, and confirm `yamlfmt` reformatted it
  > Started headless on a role task file whose options were indented 8 spaces: conform was loaded on open, and `:write` reindented them to 4.

## 7. Documentation

- [x] 7.1 Write `docs/modules/ROOT/pages/languages/ansible.adoc` following the language guide template: Prerequisites (`make ansible`, Docker, pinned versions), what is detected as Ansible and how to override it, the language server and its container, formatting, and what is not covered (running playbooks, Jinja)
  > Written from the measurements in groups 1 to 6. Two claims were checked against the config before committing and corrected: completion is triggered by `<C-n>` here (`lua/plugins/blink.lua`), not `<C-Space>`; and there is no `:LspLog` command, so the page names the log file through `vim.lsp.log.get_filename()`. The image's tool versions were read from the image: `ansible [core 2.22.0]`, `ansible-lint 26.11.1`.
- [x] 7.2 Write `docs/modules/ROOT/pages/languages/ansible-cheatsheet.adoc`
- [x] 7.3 Add both pages to `docs/modules/ROOT/nav.adoc`, Guide then Cheatsheet
- [x] 7.4 Add the Ansible row and section to `docs/modules/ROOT/pages/languages/setup.adoc`
  > Row in the matrix (server; the image as the runtime; `yamlfmt`; no debugger; `yaml` parser), a quick-navigation entry, and an `[[ansible]]` section. Also a row in the LSP server table in `editor/code-intelligence.adoc`. The in-editor `<leader>?` cheatsheet (`lua/config/cheatsheet.lua`) has no YAML section, so Ansible gets none either.
- [x] 7.5 Update `languages/yaml.adoc` and its cheatsheet, which say `yaml.ansible` is reserved for an Ansible server, to link the Ansible guide; link it from `other/ansible.adoc` too
- [x] 7.6 Update `recommendations/ideas.md` entry 8 to point at this change, and record the remaining pieces (lint fix and `ansible-doc` keymaps, Jinja) there
  > Entry 8 gains a dated note naming the branch, what the change measured beyond the experiment, and the remaining pieces 6 and 7; the summary line at the top of the file points at the change.
- [x] 7.7 Build the site with `./docker/antora/run.sh antora-playbook.yml` and check the new pages render and the xrefs resolve
  > Built 2026-12-18: no unresolved xrefs in any changed page; the only warnings are the five that predate this change (missing attributes `name`, `pat`, `feed` in `code-intelligence`, `navigation` and `dotnet`). The guide, cheatsheet, setup page, YAML guide, provisioning guide and LSP table all link the new pages.

## 8. Manual validation

- [x] 8.1 Add `## Change · add-ansible-support` to `openspec/TEST_PLAN.md` with Prepare / Validate / Raise PR & merge / Post-merge subsections, one Validate step per spec scenario
  > Added 2026-12-18: Prepare, Validate AN.1 to AN.10 (one per spec scenario, plus the docs build), Raise PR & merge, Post-merge. No box is ticked; the headless pass is recorded as a note, not as ticks.
- [ ] 8.2 Walk every Validate step in a live Neovim session, ticking each only once confirmed, and logging any defect and its fix inline
  > **Not done, by decision 2026-12-18:** the change was raised and merged after the headless pass only. Defects are to be opened as they are found in use. Recorded in `openspec/TEST_PLAN.md` under the change's Raise PR & merge.
- [x] 8.3 Refresh the mirror of this change's artifacts on `main` whenever a branch commit changes them
  > Mirrored on `main` on 2026-12-18 (byte-identical to the branch), then dropped unpushed when the change was merged the same day; the merge made the mirror redundant.

## 9. Close

- [x] 9.1 Raise the PR with an explicit `--title` once every validation step is ticked
  > PR #216, "Add Ansible editor support", merged into `main` as 590f8c7 on 2026-12-18.
- [x] 9.2 Archive the change, then write the Purpose of `ansible-filetype` and `ansible-lsp` by hand, and check the `treesitter-editing`, `yaml-formatting`, `host-provisioning` and `docs-language-setup` Purposes still match their requirements
  > Archived 2026-12-18; Purposes written and checked in the same commit.
