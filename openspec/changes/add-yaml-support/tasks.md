## 1. Measure the assumptions before building on them

Each item below is an assumption in `design.md` that has not been measured. Record the outcome inline as a `>` note, and correct the design where it was wrong.

- [ ] 1.1 Install `npm:yaml-language-server` through mise (`mise install npm:yaml-language-server@2.0.0`) and confirm `yaml-language-server --stdio` starts through the mise shim (D3). If it fails, switch D3 to the `npm install --prefix` fallback before going further
- [ ] 1.2 Install `yamlfmt` 0.21.0 through mise and confirm `yamlfmt -` formats over stdin
- [ ] 1.3 Measure whether `yamlfmt` with defaults removes a single blank line between top-level keys (D2)
- [ ] 1.4 Find the command-line form that keeps blank lines (expected `-formatter retain_line_breaks=true`; check `yamlfmt -help`), and confirm it keeps them
- [ ] 1.5 Confirm whether a project `.yamlfmt` file is honoured when `yamlfmt` runs over stdin from that project's directory
- [ ] 1.6 Check the parsed-data guarantee: format a fixture with multiple documents, comments, block scalars (`|`, `>`) and quoted strings, and compare `python3 -c 'import yaml,sys; print(list(yaml.safe_load_all(open(sys.argv[1]))))'` before and after
- [ ] 1.7 Time `yamlfmt` on that fixture over five runs and record the figure against conform's 2000 ms timeout

## 2. Provisioning

- [ ] 2.1 Create `mise/yaml.toml` pinning `yamlfmt` and `npm:yaml-language-server` at the versions measured in group 1, with the header comment the other group files carry
- [ ] 2.2 Add a `make yaml` target following `make lua`: `mise_install`, `mise_verify` for both, copy into `conf.d` only after both succeed
- [ ] 2.3 Add both tools to `make doctor`'s Optional section, and `yaml` to `.PHONY` and the help text
- [ ] 2.4 Run `make yaml` on this machine and confirm `make doctor` shows both with the pinned versions
- [ ] 2.5 Run `make test-fresh TEST_TARGETS="install yaml"` and confirm it completes

## 3. Treesitter

- [ ] 3.1 Add `yaml` to `lua/config/treesitter_parsers.lua`
- [ ] 3.2 Add `yaml` to `HIGHLIGHT_FILETYPES` in `lua/plugins/treesitter.lua`
- [ ] 3.3 Confirm the parser installs, highlighting is active in a `.yaml` buffer, and `indentexpr` is the treesitter expression (the computed rule, design D6)

## 4. Language server

- [ ] 4.1 Register `yamlls` in `lua/config/lsp.lua` with the shared `on_attach` and `capabilities`, and `settings.yaml.format.enable = false` (D2)
- [ ] 4.2 Confirm Neovim starts cleanly and a YAML file opens and saves with `yaml-language-server` absent from `$PATH`
- [ ] 4.3 Confirm with `:set filetype=yaml.ansible` that no `yamlls` client attaches (D5); record the result inline either way
- [ ] 4.4 Confirm the SchemaStore lookup default (D4): open a `.github/workflows/*.yml` fixture with an invalid key and record whether a schema diagnostic appears
- [ ] 4.5 Syntax-check: `find . -name '*.lua' -print0 | xargs -0 luac -p`
- [ ] 4.6 Run `stylua --check .` on the changed Lua files

## 5. Formatting

- [ ] 5.1 Add `yaml = { "yamlfmt" }` to `formatters_by_ft` and `yaml` to the `ft` list in `lua/plugins/conform.lua`, with the blank-line arguments found in 1.4 as `prepend_args`
- [ ] 5.2 Confirm `:ConformInfo` in a YAML buffer lists `yamlfmt` as available

## 6. Documentation

- [ ] 6.1 Write `docs/modules/ROOT/pages/languages/yaml.adoc` following the language guide template: Prerequisites (`make yaml`, pinned versions), language server, schemas (modeline and SchemaStore), formatting, the blank-line setting and why
- [ ] 6.2 Write `docs/modules/ROOT/pages/languages/yaml-cheatsheet.adoc`
- [ ] 6.3 Add both pages to `docs/modules/ROOT/nav.adoc`, Guide then Cheatsheet
- [ ] 6.4 Add the YAML row and section to `docs/modules/ROOT/pages/languages/setup.adoc`
- [ ] 6.5 Build the site with `./docker/antora/run.sh antora-playbook.yml` and check the new pages render and the xrefs resolve

## 7. Manual validation

- [ ] 7.1 Add `## Change · add-yaml-support` to `openspec/TEST_PLAN.md` with Prepare / Validate / Raise PR & merge / Post-merge subsections, one Validate step per spec scenario
- [ ] 7.2 Walk every Validate step in a live Neovim session, ticking each only once confirmed, and logging any defect and its fix inline
- [ ] 7.3 Include a step comparing treesitter indenting against the runtime `GetYAMLIndent()` when pressing Enter after a sequence item and after a mapping key (D6)
- [ ] 7.4 Refresh the mirror of this change's artifacts on `main` whenever a branch commit changes them
