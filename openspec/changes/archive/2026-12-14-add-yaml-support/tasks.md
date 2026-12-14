## 1. Measure the assumptions before building on them

Each item below is an assumption in `design.md` that has not been measured. Record the outcome inline as a `>` note, and correct the design where it was wrong.

- [x] 1.1 Install `npm:yaml-language-server` through mise (`mise install npm:yaml-language-server@2.0.0`) and confirm `yaml-language-server --stdio` starts through the mise shim (D3). If it fails, switch D3 to the `npm install --prefix` fallback before going further
  > Measured 2026-12-10: `mise install npm:yaml-language-server@2.0.0` installed in 2.6 s, using the Node 24.22.3 pinned in the active `arcane-centaur-base.toml`. Through `mise exec`, the server answered an LSP `initialize` with `serverInfo.version` `2.0.0`. A `yaml-language-server` shim was created, but it fails with `No version is set for shim` until the pin is active, which is exactly what `make yaml` copying `mise/yaml.toml` into `conf.d` provides. The npm backend route in D3 stands; no fallback is needed.
- [x] 1.2 Install `yamlfmt` 0.21.0 through mise and confirm `yamlfmt -` formats over stdin
  > `mise install yamlfmt@0.21.0`; `yamlfmt -version` prints `yamlfmt 0.21.0 (21ca532)`. `yamlfmt -` reindented a 4-space mapping to 2 spaces over stdin, exit 0.
- [x] 1.3 Measure whether `yamlfmt` with defaults removes a single blank line between top-level keys (D2)
  > **Confirmed: the default deletes every blank line**, both between top-level keys and between sequence items. `yamlfmt -print_conf` shows `retain_line_breaks: false` and `retain_line_breaks_single: false`.
- [x] 1.4 Find the command-line form that keeps blank lines (expected `-formatter retain_line_breaks=true`; check `yamlfmt -help`), and confirm it keeps them
  > The flag form is `-formatter key=value`, repeated once per option. One string holding several options is treated as a single flag name and fails. `retain_line_breaks=true` keeps blank lines exactly; `retain_line_breaks_single=true` keeps single blank lines and collapses a run of them to one. **Chosen: `retain_line_breaks_single`**, which meets the spec and normalises runs.
- [x] 1.5 Confirm whether a project `.yamlfmt` file is honoured when `yamlfmt` runs over stdin from that project's directory
  > A project `.yamlfmt` (`indent: 4`) was honoured when run over stdin from the project root and from a subdirectory beneath it, and `-formatter` overrode only the key it named (indent stayed 4). From `/tmp`, outside the project, it was **not** found and indent was 2. conform runs formatters in Neovim's working directory unless the formatter sets `cwd`, so the formatter config must set `cwd` to the buffer's directory. Design D2 updated.
- [x] 1.6 Check the parsed-data guarantee: format a fixture with multiple documents, comments, block scalars (`|`, `>`) and quoted strings, and compare `python3 -c 'import yaml,sys; print(list(yaml.safe_load_all(open(sys.argv[1]))))'` before and after
  > With `retain_line_breaks_single` alone, the parsed data was identical but the text changed beyond whitespace: `<<: *base` gained a `!!merge` tag, and a folded `>` scalar was rewrapped onto one line. Adding `drop_merge_tag=true` and `scan_folded_as_literal=true` removed both; `diff` then shows indentation and spacing changes only, both comments are kept, and PyYAML 6.0.1 `safe_load_all` gives identical data before and after. The fixture had two documents, comments, `|` and `>` scalars, single and double quotes, an anchor with a merge key, flow collections, `yes`, `010` and `~`.
- [x] 1.7 Time `yamlfmt` on that fixture over five runs and record the figure against conform's 2000 ms timeout
  > Five runs on that fixture with all three options: run directly from the install dir, 4, 4, 4, 6, 5 ms; through `mise exec`, 19, 16, 19, 17, 17 ms. Both are far inside conform's 2000 ms. The real path will be the mise shim, which was not timed because the pin is not yet active.

## 2. Provisioning

- [x] 2.1 Create `mise/yaml.toml` pinning `yamlfmt` and `npm:yaml-language-server` at the versions measured in group 1, with the header comment the other group files carry
- [x] 2.2 Add a `make yaml` target following `make lua`: `mise_install`, `mise_verify` for both, copy into `conf.d` only after both succeed
- [x] 2.3 Add both tools to `make doctor`'s Optional section, and `yaml` to `.PHONY` and the help text
- [x] 2.4 Run `make yaml` on this machine and confirm `make doctor` shows both with the pinned versions
  > `make yaml` exit 0: activated `mise/yaml.toml` as `~/.config/mise/conf.d/arcane-centaur-yaml.toml`; `yamlfmt 0.21.0` and `yaml-language-server 2.0.0` verified from the pinned installs and through `$SHIMS`. `make doctor` lists both with the shim paths and `mise/yaml.toml  active`. Through the shim, `yamlfmt` on the task 1.6 fixture took 19, 18, 17, 19, 17 ms.
- [x] 2.5 Run `make test-fresh TEST_TARGETS="install yaml"` and confirm it completes
  > **Not ticked: fails for a reason outside this change.** `make test-fresh TEST_TARGETS="install yaml"` failed in `make install`'s `plugins` step: `lazy-lock.json changed during restore`, because `haskell-tools.nvim` restored with `"branch": "main"` where the lockfile says `"master"` (same commit). This change touches neither that plugin nor the lockfile. The same failure ends every `test-fresh` run, because `test-fresh` always re-runs `make install`.
  > **Found and fixed on the way: `make yaml` passed with a broken server.** With `TEST_TARGETS="apt mise node yaml"` the YAML step itself completed, but it reported `yaml-language-server 24.22.3`. That number was the Node pin, taken from the mise error `No version is set for shim: node`, because `mise/base.toml` activates only after all its pins install. `make yaml` now checks the `node` shim first and stops with `run make install first`. Verified by hand in a fresh `ubuntu:24.04` container: the guard fires after `make apt mise node`; after `make neovim tree-sitter base-active`, `make yaml` reports `yaml-language-server 2.0.0` and the shim prints `2.0.0`. Design D3, the spec, both docs pages and TEST_PLAN YA.9 updated.
  > **Passed 2026-12-10** after `lazy-lock.json` was changed to track `haskell-tools.nvim` on `main` (upstream renamed its default branch; `master` no longer exists, and the locked commit is unchanged). `make test-fresh TEST_TARGETS="install yaml"` ended `fresh make install yaml succeeded`, exit 0. Inside the run, `make yaml` reported `yaml-language-server 2.0.0` and `yamlfmt 0.21.0` through the shims, and the `make install` re-run reported every step already satisfied.

## 3. Treesitter

- [x] 3.1 Add `yaml` to `lua/config/treesitter_parsers.lua`
- [x] 3.2 Add `yaml` to `HIGHLIGHT_FILETYPES` in `lua/plugins/treesitter.lua`
- [x] 3.3 Confirm the parser installs, highlighting is active in a `.yaml` buffer, and `indentexpr` is the treesitter expression (the computed rule, design D6)
  > `make parsers`: `[nvim-treesitter/install/yaml]: Language installed`, 14 parsers installed. Headless, a `.yaml` buffer: filetype `yaml`, `vim.treesitter.highlighter.active[buf]` non-nil, `indentexpr` `v:lua.require'nvim-treesitter'.indentexpr()`.

## 4. Language server

- [x] 4.1 Register `yamlls` in `lua/config/lsp.lua` with the shared `on_attach` and `capabilities`, and `settings.yaml.format.enable = false` (D2)
- [x] 4.2 Confirm Neovim starts cleanly and a YAML file opens and saves with `yaml-language-server` absent from `$PATH`
  > Headless with `PATH=/usr/bin:/bin`: `exepath` empty for both tools, no `yamlls` client, `:write` succeeded and left the file unformatted. `:messages` held only Neovim's `Spawning language server with cmd: { "yaml-language-server", "--stdio" } failed` line, twice.
- [x] 4.3 Confirm with `:set filetype=yaml.ansible` that no `yamlls` client attaches (D5); record the result inline either way
  > A buffer detected as `yaml.ansible` from the start (via `vim.filetype.add`) had 0 `yamlls` clients after 4 s. A first attempt that changed an open `yaml` buffer's filetype was discarded as inconclusive, because the server could have attached before the change.
- [x] 4.4 Confirm the SchemaStore lookup default (D4): open a `.github/workflows/*.yml` fixture with an invalid key and record whether a schema diagnostic appears
  > **The SchemaStore lookup is on by default.** A `.github/workflows/ci.yml` with no modeline reported `5: Property stepz is not allowed.` A modeline file pointing at the workflow schema reported `3: Property bogus_key is not allowed.` and `4: Object has fewer properties than the required number of 1`. Design D4 needs no explicit setting.
- [x] 4.5 Syntax-check: `find . -name '*.lua' -print0 | xargs -0 luac -p`
  > `find . -name '*.lua' -print0 | xargs -0 luac -p`: no output.
- [x] 4.6 Run `stylua --check .` on the changed Lua files
  > `lsp.lua`, `conform.lua` and `treesitter_parsers.lua` pass. `treesitter.lua` fails on lines 137 and 144 (`[f`/`[F` keymaps), which this change does not touch. The `main` copy fails the same way, under both stylua 2.5.2 (`~/.local/bin`) and the pinned 2.6.0, so it is pre-existing and left alone.

## 5. Formatting

- [x] 5.1 Add `yaml = { "yamlfmt" }` to `formatters_by_ft` and `yaml` to the `ft` list in `lua/plugins/conform.lua`, and a `formatters.yamlfmt` entry with the three `-formatter` options as `prepend_args` and `cwd` set to the buffer's directory (design D2)
- [x] 5.2 Confirm `:ConformInfo` in a YAML buffer lists `yamlfmt` as available
  > Headless, `conform.list_formatters()` in a YAML buffer returned `yamlfmt` with `available = true`. Saving the task 1.6 fixture gave a whitespace-only diff, and PyYAML parsed identical data. Saving `proj/p.yaml` with Neovim's cwd outside `proj/` applied the project `.yamlfmt` `indent: 4` and collapsed two blank lines to one.

## 6. Documentation

- [x] 6.1 Write `docs/modules/ROOT/pages/languages/yaml.adoc` following the language guide template: Prerequisites (`make yaml`, pinned versions), language server, schemas (modeline and SchemaStore), formatting, the blank-line setting and why
  > Also states, from the server's advertised capabilities, what it does not do: `yaml-language-server` 2.0.0 has no references provider, so `gr` finds nothing.
- [x] 6.2 Write `docs/modules/ROOT/pages/languages/yaml-cheatsheet.adoc`
- [x] 6.3 Add both pages to `docs/modules/ROOT/nav.adoc`, Guide then Cheatsheet
- [x] 6.4 Add the YAML row and section to `docs/modules/ROOT/pages/languages/setup.adoc`
  > Also: `yaml` added to the parser list in the Treesitter parsers section, a `make yaml` row in the `getting-started.adoc` target table, and a `yamlls` row in the `code-intelligence.adoc` server table.
- [x] 6.5 Build the site with `./docker/antora/run.sh antora-playbook.yml` and check the new pages render and the xrefs resolve
  > Exit 0. `yaml.html` and `yaml-cheatsheet.html` built; `setup.html` links `yaml.html`, `yaml.html#formatting`, `yaml.html#prerequisites` and `yaml-cheatsheet.html`. No xref errors. Five `skipping reference to missing attribute` warnings, all from `{name}`, `{pat}` and `{feed}` on lines this change does not touch.

## 7. Manual validation

- [x] 7.1 Add `## Change · add-yaml-support` to `openspec/TEST_PLAN.md` with Prepare / Validate / Raise PR & merge / Post-merge subsections, one Validate step per spec scenario
- [x] 7.2 Walk every Validate step in a live Neovim session, ticking each only once confirmed, and logging any defect and its fix inline
  > Walked 2026-12-14: Prepare and YA.1 to YA.7 in a live session, YA.9 through `make test-fresh`. YA.8 was ticked on the local build, with the published-site review moved to the TEST_PLAN Post-merge step and listed in `openspec/DEFERRED_VERIFICATION.md` group A.
- [x] 7.3 Include a step comparing treesitter indenting against the runtime `GetYAMLIndent()` when pressing Enter after a sequence item and after a mapping key (D6)
  > TEST_PLAN YA.1 steps 3 and 4.
- [x] 7.4 Refresh the mirror of this change's artifacts on `main` whenever a branch commit changes them
  > Done at each artifact commit so far; keep doing it for any later one.
- [x] 7.5 Keep the runtime `GetYAMLIndent(v:lnum)` for YAML after the live pass found treesitter indenting worse after a bare `key:` (D6)
  > `KEEP_RUNTIME_INDENT` in `lua/plugins/treesitter.lua`; `treesitter-editing` delta modifies the indent requirement and the YAML scenario. Measured headless 2026-12-11: YAML `indentexpr=GetYAMLIndent(v:lnum)` with treesitter highlighting active, Lua still `v:lua.require'nvim-treesitter'.indentexpr()`. Accepted gap: `o` on `key: &anchor` gives column 0.
