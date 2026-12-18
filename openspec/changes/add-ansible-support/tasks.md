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

- [ ] 2.1 Create `docker/ansible/image` holding the pinned image reference, one line (D4)
- [ ] 2.2 Create `mise/ansible.toml` pinning `npm:@ansible/ansible-language-server`, with the header comment the other group files carry
- [ ] 2.3 Add a `make ansible` target following `make yaml`: the `node` shim check, a Docker check naming `make docker`, `mise_install` / `mise_verify`, activation, then `docker pull` only when `docker image inspect` misses (D5)
- [ ] 2.4 Add the server, the pin file and the image to `make doctor`, and `ansible` to `.PHONY` and the help text
- [ ] 2.5 Run `make ansible` twice on this machine; the second run downloads nothing. Confirm `make doctor` shows the server version, `mise/ansible.toml active` and the image present
- [ ] 2.6 Run `make test-fresh TEST_TARGETS="install ansible"` and record the result. A container without Docker should stop at the Docker check with the `make docker` message; record whether that is the outcome

## 3. Filetype detection

- [ ] 3.1 Write `lua/config/ansible.lua` with the D1 rules in one `vim.filetype.add` call, and wire it from `init.lua`
- [ ] 3.2 Confirm headless, for every scenario in `specs/ansible-filetype/spec.md`, the filetype each fixture path gets, including `antora-playbook.yml` in this repository and `ci/tasks/build.yml`
- [ ] 3.3 Confirm a `# vim: ft=yaml` modeline on a role task file leaves it `yaml`

## 4. Treesitter

- [ ] 4.1 Add `yaml.ansible` to `HIGHLIGHT_FILETYPES` and `KEEP_RUNTIME_INDENT` in `lua/plugins/treesitter.lua`, extending the YAML comment beside `KEEP_RUNTIME_INDENT` to say why (D2)
- [ ] 4.2 Confirm headless that an Ansible buffer has an active highlighter with the `yaml` language, and `indentexpr` `GetYAMLIndent(v:lnum)`

## 5. Language server

- [ ] 5.1 Register `ansiblels` in `lua/config/lsp.lua` with the shared `on_attach` and `capabilities` and the D3 settings, reading the image from `docker/ansible/image`; comment the `volumeMounts` workaround with the server version that needs it
- [ ] 5.2 Confirm an Ansible buffer gets `ansiblels` and no `yamlls`, and a plain YAML buffer gets `yamlls` and no `ansiblels`
- [ ] 5.3 Confirm hover on `ansible.builtin.copy`, option completion under it, and the `risky-file-permissions` diagnostic
- [ ] 5.4 Confirm Neovim starts cleanly and an Ansible file opens and saves with `ansible-language-server` absent from `$PATH`, and again with the image absent (no download starts)
- [ ] 5.5 Syntax-check: `find . -name '*.lua' -print0 | xargs -0 luac -p`
- [ ] 5.6 Run `stylua --check` on the changed Lua files

## 6. Formatting

- [ ] 6.1 Add `yaml.ansible` to conform's `ft` list (D6; task 1.2 found it needed)
- [ ] 6.2 Start Neovim on an untidy Ansible file, save, and confirm `yamlfmt` reformatted it

## 7. Documentation

- [ ] 7.1 Write `docs/modules/ROOT/pages/languages/ansible.adoc` following the language guide template: Prerequisites (`make ansible`, Docker, pinned versions), what is detected as Ansible and how to override it, the language server and its container, formatting, and what is not covered (running playbooks, Jinja)
- [ ] 7.2 Write `docs/modules/ROOT/pages/languages/ansible-cheatsheet.adoc`
- [ ] 7.3 Add both pages to `docs/modules/ROOT/nav.adoc`, Guide then Cheatsheet
- [ ] 7.4 Add the Ansible row and section to `docs/modules/ROOT/pages/languages/setup.adoc`
- [ ] 7.5 Update `languages/yaml.adoc` and its cheatsheet, which say `yaml.ansible` is reserved for an Ansible server, to link the Ansible guide; link it from `other/ansible.adoc` too
- [ ] 7.6 Update `recommendations/ideas.md` entry 8 to point at this change, and record the remaining pieces (lint fix and `ansible-doc` keymaps, Jinja) there
- [ ] 7.7 Build the site with `./docker/antora/run.sh antora-playbook.yml` and check the new pages render and the xrefs resolve

## 8. Manual validation

- [ ] 8.1 Add `## Change · add-ansible-support` to `openspec/TEST_PLAN.md` with Prepare / Validate / Raise PR & merge / Post-merge subsections, one Validate step per spec scenario
- [ ] 8.2 Walk every Validate step in a live Neovim session, ticking each only once confirmed, and logging any defect and its fix inline
- [ ] 8.3 Refresh the mirror of this change's artifacts on `main` whenever a branch commit changes them

## 9. Close

- [ ] 9.1 Raise the PR with an explicit `--title` once every validation step is ticked
- [ ] 9.2 Archive the change, then write the Purpose of `ansible-filetype` and `ansible-lsp` by hand, and check the `treesitter-editing`, `yaml-formatting`, `host-provisioning` and `docs-language-setup` Purposes still match their requirements
