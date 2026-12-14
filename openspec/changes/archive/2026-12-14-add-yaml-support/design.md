## Context

The configuration has no YAML support: `yaml` is not in `lua/config/treesitter_parsers.lua`, no server in `lua/config/lsp.lua` handles it, and `lua/plugins/conform.lua` has no entry for it. A YAML buffer gets Neovim's built-in regex syntax and the runtime `GetYAMLIndent()`.

All three pieces already exist upstream in plugins this configuration loads. Each was checked in the installed copies on 2026-12-10:

- `nvim-treesitter` (main) defines a `yaml` parser and ships `highlights.scm`, `indents.scm`, `folds.scm`, `injections.scm` and `locals.scm` for it.
- `nvim-lspconfig` ships `lsp/yamlls.lua`. Its defaults: filetypes `yaml`, `yaml.docker-compose`, `yaml.gitlab`, `yaml.helm-values`; root marker `.git`; Red Hat telemetry off; `yaml.format.enable = true`; an `on_init` that forces `documentFormattingProvider` on.
- `conform.nvim` ships a `yamlfmt` formatter definition (`yamlfmt -`, stdin to stdout).
- `nvim-treesitter-textobjects` ships a YAML `textobjects.scm` with no `@function` or `@class` captures, so `af`/`if`/`ac`/`ic` do nothing in YAML. That is harmless and needs no gating.

This change is the base for a later `add-ansible-support` change. That change will add a `yaml.ansible` filetype and its own language server, so this one must leave room for it without knowing anything about Ansible.

## Goals / Non-Goals

**Goals:**
- Treesitter highlighting for `yaml` buffers, with indenting left to the runtime `GetYAMLIndent(v:lnum)` (D6).
- `yamlls` diagnostics, completion, hover and schema validation for `yaml` buffers.
- Format-on-save that does not change what the document means.
- Both tools pinned and installed by `make`, through mise, like `make lua`.

**Non-Goals:**
- Anything Ansible-specific, including filetype detection.
- `yamllint` or any second diagnostic source.
- Jinja templates.
- A `<localleader>` REPL or ftplugin. YAML has no REPL, and Neovim's runtime ftplugin already sets 2-space expanded indent.

## Decisions

### D1 - `yamlls` registered exactly like the existing servers

`vim.lsp.config("yamlls", { on_attach = on_attach, capabilities = capabilities, settings = ... })` then `vim.lsp.enable("yamlls")`, alongside `marksman` and `lua_ls`. `vim.lsp.config` merges into `nvim-lspconfig`'s defaults, so the filetype list, root marker and telemetry setting are kept without being restated.

*Alternative rejected - a narrower filetype list.* The defaults name only `yaml` and three `yaml.*` variants, and not `yaml.ansible`, which is the separation the Ansible change needs (see D5). Restating the list here would only add a copy to keep in step with upstream.

### D2 - Formatting by `yamlfmt` through `conform`; the `yamlls` formatter switched off

`conform` gets `yaml = { "yamlfmt" }`, and `yaml` joins its `ft` lazy-load list. `yamlls` gets `settings.yaml.format.enable = false`, overriding the `nvim-lspconfig` default.

`conform` would not call the server's formatter anyway: an explicit formatter list means `lsp_format` defaults to `"never"`. The server's formatter is switched off so that a direct `vim.lsp.buf.format()` cannot produce a second, different style. `yamlls` formats through a bundled Prettier, whose output is not guaranteed to match `yamlfmt`'s.

**Three `yamlfmt` options are passed as `prepend_args`, and `cwd` is set to the buffer's directory.** Measured 2026-12-10 against `yamlfmt` 0.21.0 (tasks 1.3 to 1.6):

```lua
prepend_args = {
  "-formatter", "retain_line_breaks_single=true",
  "-formatter", "drop_merge_tag=true",
  "-formatter", "scan_folded_as_literal=true",
},
cwd = function(_, ctx) return vim.fs.dirname(ctx.filename) end,
```

- **`retain_line_breaks_single`**: the default deletes every blank line. This keeps single blank lines and collapses a run of them to one. `retain_line_breaks` (keep them exactly) was the alternative; collapsing runs is the normalisation a formatter is for.
- **`drop_merge_tag`**: without it, `<<: *base` is rewritten as `!!merge <<: *base`. The data is unchanged, but it is a text change no author asked for.
- **`scan_folded_as_literal`**: without it, a folded `>` scalar is rewrapped. Again the data is unchanged, but the author's line breaks are lost.

With all three, the measured diff on the test fixture is indentation and spacing only, and the parsed data is identical. Each option needs its own `-formatter` flag; a comma-joined value fails.

The options come from this repository rather than from a global `~/.config/yamlfmt` file, so the behaviour is versioned with the configuration. A project's own `.yamlfmt` still applies: `-formatter` overrides only the keys it names, measured with a project `indent: 4` that survived the flags.

**`cwd` is required for that.** `yamlfmt` finds a project `.yamlfmt` from the working directory and its parents. It was found from a subdirectory of the project, and not found from outside it. conform runs formatters in Neovim's working directory unless the formatter sets `cwd`, so without this line, a project's style would apply only when Neovim was started inside that project.

*Alternative rejected - Prettier.* It works, but needs Node at format time, and its YAML output reflows prose in block scalars under some settings. `yamlfmt` is a single static binary.

*Alternative rejected - `yamlls` formatting only.* The server must be running and attached before a save can format, and its output depends on server settings rather than on a pinned tool version.

### D3 - Both tools pinned in `mise/yaml.toml`, installed by `make yaml`

```toml
[tools]
yamlfmt = "<pin>"
"npm:yaml-language-server" = "<pin>"
```

`make yaml` follows the `make lua` pattern exactly: `mise_install`, `mise_verify`, then copy the group file into `~/.config/mise/conf.d/` once every pin installs. `make doctor` reports both tools.

Measured on 2026-12-10: `mise latest yamlfmt` printed `0.21.0` and `mise latest npm:yaml-language-server` printed `2.0.0`. Both were installed and exercised at those versions, and they are the pins. Both are native: they are editor machinery, in the same category as `lua-language-server` and `stylua`.

**Verified 2026-12-10 - mise's npm backend installs the server (task 1.1).** `mise install npm:yaml-language-server@2.0.0` took 2.6 s, using the Node pinned by `mise/base.toml`. **Corrected 2026-12-10 after a fresh-container run:** the server also *runs* on that Node, through the `node` shim, and the shim works only once `mise/base.toml` is active, which happens when all of its pins are installed (`make install`). `make node` alone is not enough. In a container with only `apt mise node`, `yaml-language-server --version` printed the mise error `No version is set for shim: node ... node@24.22.3`, and `mise_verify` read `24.22.3` from that message as the server's version and passed. `make yaml` therefore checks the `node` shim first and stops with `run make install first` if it fails; measured both ways in a fresh container. The installed server answered an LSP `initialize` request. Its shim resolves only once the pin is active, which is the `conf.d` copy `make yaml` performs. The `npm install --prefix` fallback is not needed.

*Alternative rejected - `npm install -g` under nvm.* The version is unpinned, and the tool disappears when nvm switches Node versions.

### D4 - **DECIDED 2026-12-10: `yamlls`'s built-in SchemaStore lookup (option a)**

Three options:

| Option | Network | What matches a file to a schema |
|---|---|---|
| **a. Keep `yamlls`'s built-in SchemaStore lookup** | The catalogue at server start, and each schema on first use | File name globs in the SchemaStore catalogue: GitHub workflows, docker-compose, `.gitlab-ci.yml` and others |
| b. Turn the lookup off | None | Only `# yaml-language-server: $schema=...` modelines and explicit `yaml.schemas` entries |
| c. `SchemaStore.nvim` plugin | Each schema on first use | A catalogue bundled as Lua, updated with the plugin |

Option c does not make validation offline; it only moves the catalogue into the plugin. That leaves a against b, and the trade-off is automatic validation of well-known files against the server making network requests.

**Decided: a.** It needs no settings, and it is what makes a GitHub workflow file validate without a modeline. The server makes network requests for the catalogue and schemas; that was accepted. **Unverified:** that `yaml.schemaStore.enable` defaults to `true` in `yaml-language-server` 2.0.0. Task 4.4 confirms it by opening a workflow file and checking for schema diagnostics; if the default turns out to be `false`, the setting is turned on explicitly.

Kubernetes manifests have no SchemaStore glob and need an explicit `yaml.schemas` entry, per the `nvim-lspconfig` notes. They are out of scope until a Kubernetes need appears.

### D5 - `yaml.ansible` is left alone

`yamlls` attaches only to the filetypes in its list. A buffer whose filetype is `yaml.ansible` should therefore get no `yamlls`, which leaves exactly one server per buffer once the Ansible change adds `ansiblels`. **Unverified:** that `vim.lsp.enable` compares the whole compound filetype and does not split it on the dot. A spec scenario covers it, tested by `:set filetype=yaml.ansible` in a YAML buffer.

The same applies to treesitter. The `FileType` autocmd pattern `yaml` is expected not to match `yaml.ansible`, so this change does not start highlighting there. Whether that holds, and what Ansible buffers need, belongs to the Ansible change; this change only records it.

### D6 - YAML keeps the runtime indent

`yaml` ships an `indents.scm`, so the existing computed rule would turn on treesitter `indentexpr` for it. The first draft of this design did exactly that and left the comparison with `GetYAMLIndent(v:lnum)` to manual validation. The live pass on 2026-12-11 found treesitter worse on the most common edit, and YAML now keeps the runtime `indentexpr` through a `KEEP_RUNTIME_INDENT` list in `lua/plugins/treesitter.lua`. Highlighting is unchanged.

Measured headless on 2026-12-11 with `o` on each line of a fixture, confirmed live for the first row:

| Edit | Treesitter | `GetYAMLIndent(v:lnum)` |
|---|---|---|
| `o` on a bare `key:` | 0 | 2 |
| `o`, `- a`, Enter on `items:` | 2 / 2 | 2 / 2 |
| `o` on `defaults: &defaults` | 2 | 0 |

The query begins an indent only for `(block_mapping_pair value: (block_node))`, and a key with no value yet has none. **Accepted gap:** a key with an anchor (`key: &anchor`) gets no indent from `GetYAMLIndent(v:lnum)`. A bare key is typed far more often than an anchored one.

*Alternative rejected - a local `;; extends` indent query.* Adding `((block_mapping_pair !value) @indent.begin (#set! indent.immediate 1))` fixed `key:` but dropped `o` on `items:` and on `defaults: &defaults` to column 0.

*Alternative rejected - keep treesitter indenting and document the `key:` gap.* It leaves the common edit broken to keep the rare one working.

The exception is an explicit, commented list, not a quiet one, and the `treesitter-editing` spec now names it. Drop the `yaml` entry when upstream's query indents a bare key.

## Risks / Trade-offs

- **[Risk] `yamlfmt` rewrites content on save.** → Measured in tasks 1.3 to 1.6: the defaults delete blank lines, add `!!merge` tags and rewrap folded scalars. The three options in D2 stop all three on the test fixture. Constructs the fixture did not contain are untested; the spec's parsed-data check is the guard, and the manual validation repeats it on a real file.
- **[Risk] The npm backend install fails or the shim does not resolve.** → The fallback in D3 keeps the version pinned. The spike runs first, so nothing is built on an untested route.
- **[Risk] The SchemaStore catalogue cannot be fetched (offline, proxy).** → The server still starts and validates syntax; only schema-specific checks are lost. Not measured offline; validation step.
- **[Risk] Treesitter YAML indenting is worse than the runtime's.** → It was, after a bare `key:`. Resolved by D6: the spec names YAML as keeping its runtime indent, and the anchored-key gap that trades in is recorded there.
- **[Trade-off] Format-on-save touches every YAML file opened and saved,** including files owned by other tools. A first save of an untidy file produces a whitespace-only diff. A project `.yamlfmt` is honoured (measured, task 1.5), so a repository can keep its own style.

## Migration Plan

None. Nothing existing changes behaviour. To roll back, revert the commit; nothing else needs undoing. Removing `~/.config/mise/conf.d/yaml.toml` deactivates the pins, and the installed versions stay in mise's data directory until `mise prune`.

## Open Questions

None. D2's formatter options were resolved by measurement on 2026-12-10, and D4 (schemas) was settled the same day: keep the built-in SchemaStore lookup.
