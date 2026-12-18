## Context

`add-yaml-support` gave plain YAML treesitter highlighting, `yamlls` and `yamlfmt`, and deliberately left `yaml.ansible` alone (its design D5). Ansible was explored on 2026-12-10 and tried on 2026-12-11; the findings are in `recommendations/ideas.md`, *Things we'd like to add*, entry 8. The full route was chosen there: `ansiblels`, backed by the `community-ansible-dev-tools` image through the server's own execution-environment setting.

Measured on 2026-12-17 against this config as it stands (Neovim 0.12.6, a role task file):

- **No detection.** A file at `roles/web/tasks/main.yml` opens as `yaml`.
- **Treesitter does not start for `yaml.ansible`.** With the filetype set at detection, the `FileType` autocmd fires once, with the match `yaml.ansible`; the treesitter hook's `yaml` pattern does not match it, and `vim.treesitter.highlighter.active[buf]` is nil. `vim.treesitter.language.get_lang("yaml.ansible")` already returns `yaml`, so no `language.register` call is needed.
- **The runtime YAML ftplugin, syntax and indent do apply**, because Neovim splits a dotted filetype for those: `shiftwidth` 2, `expandtab`, `commentstring` `# %s`, `indentexpr` `GetYAMLIndent(v:lnum)`.
- **conform resolves `yaml.ansible` to the `yaml` entry**: `list_formatters_to_run` returned `yamlfmt`, measured with conform already loaded. lazy.nvim does not load it for such a buffer on its own (D6).
- **`nvim-lspconfig`'s `ansiblels`** defaults: `cmd = { "ansible-language-server", "--stdio" }`, filetypes `{ "yaml.ansible" }`, root markers `ansible.cfg` and `.ansible-lint`, `python.interpreterPath = "python"`, `executionEnvironment.enabled = false`, lint on with path `ansible-lint`.
- **The image.** `ghcr.io/ansible/community-ansible-dev-tools:latest` pulled here is digest `sha256:27fa7152...`, created 2026-11-25, 2.06 GB. The registry's `v26.11.1` tag has the same digest, so the 2026-12-11 experiment ran against `v26.11.1`. The repository also publishes daily date tags (`20261217`) and commit tags.
- **The server** is not installed on this host. `npm view @ansible/ansible-language-server version` prints `26.6.0`, the version the experiment used; mise's npm backend lists it.

## Goals / Non-Goals

**Goals:**
- Ansible files are recognised by where they sit, with no per-file annotation.
- Ansible buffers keep everything plain YAML has: treesitter highlighting, the runtime indent, `yamlfmt` on save.
- Module and option completion, hover documentation, syntax checks and `ansible-lint` diagnostics, with no Ansible or Python on the host.
- Server and image pinned, installed by `make ansible`, reported by `make doctor`.

**Non-Goals:**
- Running anything against a host: no `ansible-playbook`, `--check`, `ansible-console`, vault editing, or SSH or inventory secrets in a container.
- An `ansible-lint --fix` keymap and an `ansible-doc` keymap. They follow once this works (entry 8, piece 6).
- Jinja highlighting, inside `{{ }}` or in `*.j2` files (entry 8, piece 7).
- Updating the image pin through `make outdated` / `make update`. Those cover `mise/*.toml` and `lazy-lock.json`; the image pin joins the other non-mise pins in entry 9 of `ideas.md`.

## Decisions

### D1 - Detect `yaml.ansible` by path, and by an `ansible.cfg` beside the file

A `*.yml` / `*.yaml` file is `yaml.ansible` when any of these holds:

| Rule | Covers |
|---|---|
| Under `roles/<role>/` in `tasks/`, `handlers/`, `defaults/`, `vars/` or `meta/` | Every role, wherever the roles directory lives |
| Under a `playbooks/` directory | The common playbook layout |
| Under `group_vars/` or `host_vars/`, at any depth | Inventory variables |
| In a directory that also holds an `ansible.cfg` | A project root laid out as in `other/ansible.adoc`: `site.yml`, `<host>.yml`, `inventory.yml` beside `ansible.cfg` |

The rules live in one place, `lua/config/ansible.lua`, registered with `vim.filetype.add`. The first three are `pattern` entries at priority 1; the fourth is a function at priority 0 that checks for `ansible.cfg` in the file's own directory only, one `stat` per YAML file the path rules did not claim. **Measured 2026-12-18:** it cannot have a negative priority. Neovim tries negative-priority patterns only after the extension table, and the extension table has already made a `.yml` file `yaml` by then.

*Not matched: a file name containing `playbook`.* `antora-playbook.yml` in this repository is an Antora file, not an Ansible one.

*Not matched: a `tasks/` directory outside `roles/`.* Too common in unrelated projects.

*Not matched: content sniffing* (a top-level `- hosts:`). It needs the buffer read before the filetype is known, and the path rules cover every layout in the Ansible guide.

A modeline (`# vim: ft=yaml.ansible` or `ft=yaml`) still overrides detection either way, since modelines apply after filetype detection.

### D2 - Treesitter: `yaml.ansible` joins both lists in `treesitter.lua`

Add `yaml.ansible` to `HIGHLIGHT_FILETYPES` and to `KEEP_RUNTIME_INDENT`. The hook already resolves the language with `get_lang`, which returns `yaml` (measured), so highlighting starts with the `yaml` parser. Keeping the runtime indent carries over `add-yaml-support` D6 unchanged: an Ansible task file is YAML, and the bare-`key:` gap that decided D6 is the same here.

*Alternative rejected - match the `FileType` autocmd on `yaml*`.* It would also catch every future `yaml.*` filetype silently, which is the hardcoded-list failure the indent comment in `treesitter.lua` warns about, in reverse.

### D3 - `ansiblels` through its execution environment, not wrappers

Register `ansiblels` in `lua/config/lsp.lua` beside `yamlls`, with the shared `on_attach` and `capabilities`, and these settings on top of `nvim-lspconfig`'s defaults:

```lua
settings = {
  ansible = {
    executionEnvironment = {
      enabled = true,
      containerEngine = "docker",
      image = <the pin, D4>,
      pull = { policy = "never" },
      containerOptions = "--pull=never",
      volumeMounts = {},
    },
  },
}
```

- **`volumeMounts = {}`** works around a bug in server 26.6.0: its settings code collapses a `{ default, description }` entry into its default only when the default is not an object, and this setting's default is `[]`, so it arrives as the whole entry. Enabling the execution environment then fails with `e is not iterable`. Neovim encodes an empty Lua table as `[]`. Drop it when a server release fixes the default.
- **Never pull from the editor.** `pull.policy = "never"` stops the server's own `docker pull`. **Measured 2026-12-18 (task 1.3): that alone is not enough.** Every Ansible command runs as `docker run`, and Docker pulls a missing image on `run` by default, so opening a file with an absent tag downloaded it in the background. `containerOptions = "--pull=never"` is passed to every `docker run` the server makes and stops that. With both, an absent image gives no hover, completion or lint, and nothing downloads. `make ansible` pulls the image (D5).
- **`python.interpreterPath` is left at `nvim-lspconfig`'s `python`.** With the execution environment on, the server's command runner ignores it and runs `python3` inside the container (measured from the 26.6.0 source, task 1.3).
- **The mount.** The server mounts the workspace root at the same path inside and out (`-v <root>:<root>`, working directory `<root>`, `--user=<uid>`), measured 2026-12-11 and again 2026-12-18. That is the identity mount `add-terraform-support` D4 needed a wrapper for. **Measured 2026-12-18 with no root marker:** the client runs with no root, and the server mounts the file's own directory instead; hover, completion and lint all work. No `.git` fallback root is added. The cost is that lint sees only that directory, so rules that look across a whole role need an `ansible.cfg` or `.ansible-lint` at the project root.
- **Start-up cost** (task 1.5, headless, from opening the file): cold, lint at 4.5 s and hover at 6.0 s; warm, hover at 3.3 s and lint at 4.0 s.
- **Known log noise.** Every start logs `Invalid ansible.executionEnvironment.containerOptions: contains disallowed shell metacharacters`. The server checks its own internal command strings with the same function and reports a failure under that name; it is not caused by the setting above, and hover, completion and lint still answer.

*Alternative rejected - wrapper scripts on `PATH` (option B in `ideas.md`).* Not needed once the experiment showed the execution environment working, and it would make `ansible-doc` lookups and collections this config's problem.

*Alternative rejected - Ansible and `ansible-lint` installed on the host through `pipx:`.* The containers rule: the tool being operated runs in a container. The server itself is editor machinery and stays native, like `terraform-ls`.

### D4 - The image is pinned by version tag, in one file

`ghcr.io/ansible/community-ansible-dev-tools:v26.11.1`, the release the experiment ran against (same digest as `latest` on 2026-12-17). A version tag, not `latest` and not a daily date tag, so a bump is a deliberate edit with a version to read release notes for.

The pin is one line in `docker/ansible/image`. `lua/config/lsp.lua` reads it at start-up; the `Makefile` reads it with `$(shell cat ...)`. One place, per the `host-provisioning` rule that each pin lives in one place.

*Alternative rejected - the tag written in both `lsp.lua` and the `Makefile`.* Two copies drift.

*Alternative rejected - pin by digest.* Exact, but a digest says nothing to a reader, and `make doctor` could not show a version. The tag is checked against the pulled image's digest once, in this change, and recorded here.

### D5 - `make ansible`, following `make yaml`

`ansible-language-server` is pinned in a new `mise/ansible.toml` as `"npm:@ansible/ansible-language-server" = "26.6.0"`. `make ansible`:

1. Stops with `run make install first` unless the `node` shim works, as `make yaml` does, for the same reason (`add-yaml-support` D3).
2. Stops with a message naming `make docker` unless `docker` is on `PATH` and the daemon answers.
3. `mise_install` and `mise_verify` the server, then activates `mise/ansible.toml`.
4. `docker pull` the pinned image unless `docker image inspect` already finds it.

`make doctor` reports the server version, whether `mise/ansible.toml` is active, and whether the pinned image is present locally.

### D6 - Formatting reuses the `yaml` entry

conform already resolves `yaml.ansible` to `yamlfmt` (measured). lazy.nvim's `ft = { "yaml" }` does **not** load conform for a buffer whose filetype is `yaml.ansible` (measured 2026-12-18, task 1.2), so `yaml.ansible` is added to conform's `ft` list. `formatters_by_ft` gets no new entry.

## Risks / Trade-offs

- **[Risk] A YAML file is detected as Ansible when it is not.** → It loses `yamlls` and its schema checks. The rules are narrow (D1), and a modeline overrides them. The `ansible.cfg` rule is the broadest: any YAML file beside an `ansible.cfg` counts, including a CI file kept at that root.
- **[Risk] The server's execution-environment settings change between releases.** → The server is pinned. The `volumeMounts` workaround is commented with the version that needs it.
- **[Risk] Docker is not running.** → Measured (task 1.5): the client starts and stays attached, with no hover, completion or lint; editing and saving are not blocked, and plain YAML is unaffected.
- **[Trade-off] 2.06 GB of disk** for the image, and the server starts a long-lived container and copies module and plugin trees out of it on start-up. Measured (task 1.5): the first hover arrives 6.0 s after opening a file cold and 3.3 s warm.
- **[Trade-off] Lint coverage is `ansible-lint`'s.** The experiment found a misspelt `destination:` on `copy` unflagged by lint itself. Hover and completion still list the real options.

## Migration Plan

None for existing files except those the new rules detect as Ansible, which move from `yamlls` to `ansiblels`. To roll back, revert the commits; removing `~/.config/mise/conf.d/arcane-centaur-ansible.toml` deactivates the server pin, and `docker image rm` frees the image.

## Open Questions

None. Task group 1 measured the points this design left open on 2026-12-17; the results are in D3 and D6.
