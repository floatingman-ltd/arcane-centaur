## Why

YAML has no support in this configuration: no treesitter parser, no language server, no formatter. A YAML buffer gets Neovim's built-in regex syntax and indent and nothing else. YAML is also the base layer a later `add-ansible-support` change needs, so it is scoped here to stand on its own, with no Ansible awareness, and that change builds on it.

## What Changes

- **Add the `yaml` treesitter parser** to `lua/config/treesitter_parsers.lua` and `yaml` to `HIGHLIGHT_FILETYPES` in `lua/plugins/treesitter.lua`. YAML keeps Neovim's runtime indent (`GetYAMLIndent(v:lnum)`) rather than treesitter's, because the treesitter query does not indent after a bare `key:`; the `treesitter-editing` spec names the exception (design D6).
- **Register `yamlls`** (`yaml-language-server`) in `lua/config/lsp.lua` through `vim.lsp.config`/`vim.lsp.enable`, using the shared `on_attach` and `capabilities`.
- **Format on save with `yamlfmt`** through `conform`, which already includes a `yamlfmt` formatter. It changes whitespace only, never values. `yamlls` formatting stays unused.
- **Pin both tools in a new `mise/yaml.toml`**, installed by a new `make yaml` target, the way `make lua` installs `mise/lua.toml`.
- **Document it**: `languages/yaml.adoc` and `languages/yaml-cheatsheet.adoc`, two `nav.adoc` entries, and a YAML row and section in `languages/setup.adoc`.

Not breaking. No existing filetype, keymap or server changes.

## Capabilities

### New Capabilities

- `yaml-lsp`: the `yamlls` registration, its schema behaviour, what it supplies, and that it attaches to plain `yaml` only. A buffer detected as `yaml.ansible` is left to a later Ansible server, so no buffer gets two servers.
- `yaml-formatting`: `yamlfmt` as the format-on-save path for YAML, whitespace-only, with the `yamlls` formatter unused.

### Modified Capabilities

- `treesitter-editing`: the requirement listing the languages that get treesitter highlighting gains YAML, and the indent requirement gains a listed exception that keeps YAML on its runtime indent.
- `docs-language-setup`: the Language Setup matrix gains a YAML row. The requirement that the matrix lists every supported language is unchanged; this adds an entry to it.

## Impact

| Area | Change |
|---|---|
| `lua/config/treesitter_parsers.lua` | `yaml` added |
| `lua/plugins/treesitter.lua` | `yaml` added to `HIGHLIGHT_FILETYPES` |
| `lua/config/lsp.lua` | `yamlls` registered |
| `lua/plugins/conform.lua` | `yaml = { "yamlfmt" }`; `yaml` in the `ft` lazy-load list |
| `mise/yaml.toml` | new: `yamlfmt`, `npm:yaml-language-server` |
| `Makefile` | new `yaml` target; `doctor` reports both tools |
| `docs/.../languages/yaml.adoc` + cheatsheet | new |
| `docs/.../nav.adoc`, `languages/setup.adoc` | two xrefs, one matrix row and section |
| `openspec/TEST_PLAN.md` | new `## Change · add-yaml-support` section |

**Both tools run natively.** They are editor machinery, the same category as `lua-language-server` and `stylua`. Nothing is operated against a system, so the containers-first rule does not apply.

**Two new prerequisites, neither installed on this machine yet.** `mise registry` lists `yamlfmt` (`aqua:google/yamlfmt`); `mise latest yamlfmt` returned `0.21.0` on 2026-12-10. `yaml-language-server` is not in the mise registry. `mise latest npm:yaml-language-server` resolved `2.0.0` through mise's npm backend, but installing through that backend has not been tried. It is the first task, because the install route in the design depends on it.

**Runtime behaviour changes, so manual validation in a live session is required** before push.

**Out of scope.**
- Ansible: filetype detection, `ansiblels`, `ansible-lint`. That is `add-ansible-support`, which depends on this change.
- `yamllint` as a second diagnostic source.
- Jinja templates.
- A schema-catalogue plugin such as `SchemaStore.nvim`; see the schema decision in `design.md`.
