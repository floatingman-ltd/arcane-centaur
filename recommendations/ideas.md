# Ideas, defects and things to keep an eye on

## Priority order — what to pick up next

Agreed running order. Details live in the sections below; this is just the queue.

1. **Visual buffer tabbing / full-screen panels** — *Things we'd like to add*, entry 2. **Explored 2026-09-11 and ready to propose.** Moved to the head of the queue on the user's instruction the same day, ahead of the editing-at-distance issues. The exploration rejected the right-hand sidebar the request started from and landed on native tabpages for the console plus avante's existing `zen_mode()` for avante. One decision is open before a proposal can be written (⑤: what `<leader>T` becomes), and one prerequisite defect should land first or alongside — `nvim_list_wins()` is tabpage-blind at four call sites, see *Things that seem broken*.

2. **Editing at distance — GitHub issues #187–192** — *Things we'd like to add*. Six open enhancements that are really one theme with a dependency order. `#189` is the enabler and should land first; `#191` is a project in its own right and should land last. Two caveats not recorded in the issues themselves make the sequencing matter — see the entry.

3. **Lua cheatsheet** — *Things we'd like to add*, entry 1d. Lua is the only language in `nav.adoc` with a Guide and no Cheatsheet. Docs-only, no runtime risk, no TEST_PLAN section; the cheapest item in this file. Queued 2026-09-11 ahead of Terraform deliberately, so the inconsistency closes before new languages add to it.
4. **Terraform support** — *Things we'd like to add*, entry 1c. Every answer is official and `conform` already ships `terraform_fmt`. One decision is open before implementation: how the `terraform` binary is provided, given it is not installed and the containers principle. Kept as a change entirely separate from the Lua work.
5. **JavaScript / TypeScript** — *Things we'd like to add*, entry 1a. **Explored 2026-09-11; still not ready to propose.** The exploration found that the three original unknowns (`ts_ls` vs `vtsls`, prettier vs biome, eslint as a second server) are all downstream of one unanswered question: whether this is for editing the occasional JS file or for real frontend application work. Those are a weekend and a project respectively. It also found that the Node dependency is already carried and that `javascript` is already a loaded filetype, so two arguments against it turned out to be false. See the entry for what a proposal would need.
6. **Ansible support** — *Things we'd like to add*, entry 8. **Explored 2026-12-10; experiment passed 2026-12-11.** Builds on `add-yaml-support` (on `feat/add-yaml-support`, 31/32 tasks). For authoring only; full route (`ansiblels` + container) chosen 2026-12-11. The 2026-12-11 experiment showed `ansiblels`'s own execution-environment setting reaches the container with the right mount, so no wrapper scripts are needed; ready to propose once `add-yaml-support` merges.

Shipped work is **deleted from this file**, not archived in it. The record lives in three places
that are already authoritative: the implementation in `openspec/changes/archive/<date>-<name>/`, the
validation in `openspec/TEST_PLAN.md`, and anything a *user* needs in the Antora docs under
`docs/modules/ROOT/pages/`. A wish list that also serves as a changelog goes stale in both roles —
this file carried two items as shipped *and* pending simultaneously before the 2026-09-09 audit.

Before deleting an entry, check its facts are recorded in one of those three places. If a shipped
entry is the only place something is written down, that thing is in the wrong place: move it, then
delete the entry.

**Declined** — decisions taken, not work waiting. Things that were adopted and then removed are in `tried-and-backed-out.md` instead:

- ~~Spell suggestions never reach the blink menu~~ — **not applying the fix; current behaviour accepted.** The analysis below stands and the one-line change still works, but it was reviewed and judged not worth its trade-off: `keep_all_entries = true` stops filtering spelling suggestions *at all*, so every word of three or more characters would offer the full `spellsuggest` list while `'spell'` is on. Noisier in exactly the prose buffers where spelling help matters. Native `z=` in normal mode already lists suggestions, and `<C-x>s` is available in insert mode. **Open to revisiting** if the absence starts to bite in practice — the detailed entry is kept below precisely so a change of heart does not have to re-derive it.

  **`<C-x>s` confirmed live:** it opens the native spelling popup as advertised, so blink does not swallow `<C-x>` — which was the one open question and the reason this could not be settled from the config alone (`<C-x>` is bound nowhere in insert mode, and blink binds only `<C-f> <C-p> <C-b> <C-k> <C-n> <C-e> <C-y>`). That makes the decision above better founded than a bare deferral: a working native route exists. Now documented in `editor/code-intelligence.adoc`, `editor/keybindings.adoc` and `cheatsheets/core.md`, none of which mentioned spelling suggestions at all before.

- ~~`open_url` never reaches `open` on macOS~~ — **won't fix. macOS is out of scope for this configuration.** The diagnosis was sound and the fix was a one-line exemption, but nobody here runs macOS and nobody intends to, so it would ship an unverifiable behaviour change to serve a platform this config does not target. Anyone wanting Neovim tooling on a Mac should expect to do their own platform work. Do not re-log this; the `open` entry left in `lua/config/util.lua`'s opener lists is harmless dead weight on Linux and WSL, where `open` is not an executable.

- ~~Publish the config as a lazy.nvim distribution (`publish-as-lazy-distribution`)~~ — **declined 2026-11-25 in favour of `make install` plus mise (`add-makefile-installer`).** The proposal turned the repository into a LazyVim-style plugin: every module renamed under `arcane.*`, a second `arcane-centaur-starter` repository holding `lazy-lock.json`, release-please tagging every merge, and machines updating through `:Lazy sync`. Both changes answered "how does this config get onto a machine". Make plus mise answers it without breaking anything, and it also installs the host tools (Neovim, `tree-sitter`, Node, language servers), which the distribution left as manual doc steps. The distribution was declined for its cost against a config still under active development: a breaking rename of every Lua module, two in-flight branches to rebase, a second repository to keep in step, and an unresolved open question (whether release-please can tag every merge without a PAT or a manual merge). **What is given up:** isolation between development and daily use. `~/.config/nvim` stays both the checkout and the live editor. A `git worktree` for branch work keeps the live tree on `main` without the restructure. The proposal was never mirrored onto `main`. Its full text, restored from commit `49b4b27`, and the upstream findings behind it are in `recommendations/declined/publish-as-lazy-distribution/`; the empty `feat/publish-as-lazy-distribution` branch was deleted on 2026-12-10.

Everything else in this file is unranked and can be picked up opportunistically.

# Things we'd like to add

1. **Additional language support — JavaScript/TypeScript, assembler, Terraform, Lua.** Expanded 2026-09-11 from a bare list into what each would actually cost. No implementation implied; the point is that these four are not comparable in size, and one of them is nearly done.

   **What "adding a language" means here**, derived from the existing ones rather than invented. Every entry below is measured against this list:

   | Surface | Where |
   |---|---|
   | LSP | `lua/config/lsp.lua` — `vim.lsp.config`/`vim.lsp.enable` with the shared `on_attach` |
   | Formatting | `lua/plugins/conform.lua` — `formatters_by_ft` |
   | Treesitter | `lua/plugins/treesitter.lua` — the `ts.install{...}` list |
   | Filetype maps | `after/ftplugin/<ft>.lua` — `<localleader>` REPL/eval maps, indent |
   | Guide + cheatsheet | `docs/modules/ROOT/pages/languages/<lang>.adoc` and `<lang>-cheatsheet.adoc` |
   | Nav | `docs/modules/ROOT/nav.adoc` — one `xref:` per page |
   | Setup matrix | a row in `languages/setup.adoc`, per the `docs-language-setup` capability |
   | Spec + validation | an OpenSpec change and a `TEST_PLAN.md` section |

   Guides must follow `docs-guide-template`: usage-first, a dynamic jump menu, and Prerequisites distinct from Setup.

   ---

   **1a. JavaScript + TypeScript — explored 2026-09-11, deliberately not proposed.** Grouped as one piece of work: for frontend the toolchain is shared, and splitting them would duplicate every surface above. The exploration changed the shape of this entry enough that the original scoping is superseded rather than extended.

   **Correction to what this entry first claimed.** It said picking a formatter "commits the repo to a Node-ecosystem dependency it does not currently carry." That was wrong. The dependency is already carried: `lua/plugins/html.lua` builds `bracey.vim` with `npm install --prefix server`, node v24.14.0 is installed, and Neovim resolves it — `vim.fn.exepath("node")` returns `~/.nvm/versions/node/v24.14.0/bin/node`. One argument against this work therefore does not exist.

   **`javascript` is already a filetype this config loads a plugin for.** bracey declares `ft = { "html", "css", "javascript" }`, and `after/ftplugin/html.lua` binds `<localleader>p`/`x`/`r` to the live preview. There is a frontend foothold already; this would extend it rather than start cold.

   **The central finding, which reframes all three of the open questions.** JavaScript/TypeScript would be the first language here whose toolchain is *project-defined* rather than *editor-defined*:

   | Language | Who chooses the formatter |
   |---|---|
   | F# | the config — Fantomas, via the LSP |
   | Lua | the config — stylua |
   | Lisp family | the config — LSP format |
   | Terraform | nobody; `terraform fmt` is the only answer |
   | **JS/TS** | **the repository you open** |

   Formatting a repo with prettier when its CI runs biome does not produce a style disagreement, it produces a failing pipeline and a diff touching every file. So *prettier versus biome* is not a preference question — it is **does this config impose a formatter, or detect the project's?** `conform` supports either, but `formatters_by_ft` as written here is a static global table, a shape that assumes the editor decides. The same reframing applies to eslint: its config is per-project, so the real question is whether the server attaches conditionally on one existing, not whether it attaches at all.

   **The two-server question is not virgin territory, and the existing stance is narrower than it looks.** `openspec/specs/dotnet-debugging` requires that enabling easy-dotnet "SHALL NOT start a second C# language server", with exactly one client on a `.cs` buffer. That was about two *rival* servers answering the same questions. `eslint` and `ts_ls` are complementary — types and navigation versus lint rules and fixes. Whether the existing requirement means "never two clients on a buffer" or "never two servers answering the same question" is a decision about intent, not something readable off the spec. The second reading is the defensible one, but it should be stated deliberately if this proceeds.

   **What blocks a proposal is none of the three original questions.** It is the one underneath them: *what is JS/TS for here?*

   - **Editing the occasional JS file** — `package.json`, config files, whatever bracey previews. `ts_ls` plus a formatter, no jsx, no eslint, no DAP. Small, and arguably already three-quarters justified by bracey's existence.
   - **Real frontend application work** — the framework choice then drives everything. React means `tsx`/`jsx` and two more filetypes; Vue means `volar` and a different server entirely; Svelte means a third. A dev-server story follows, which is where the containers principle finally does bite. That is a project, not a language addition.

   Related and worth answering at the same time: **is there a real project driving this?** Every language here arrived for a reason — F# and Haskell for REPL work, Lua because the configuration is written in it, AsciiDoc because the documentation is. JS/TS arriving "because frontend" with no repository to point at is how four filetypes get maintained and opened twice a year.

   **Two smaller threads surfaced and left open.** node is nvm-managed, so `exepath` is version-pinned and an nvm upgrade moves it silently — anything spawned by conform or an LSP follows `$PATH` at spawn time, which is the same class of trap as `nvim` being a shell alias. And `after/ftplugin/html.lua` uses `<localleader>p`/`x`/`r` for preview while every language ftplugin uses `<localleader>s*` for a REPL; if JS/TS lands with a node REPL, that inconsistency needs resolving or entrenching.

   **1b. Assembler — the smallest surface and the largest unanswered question.** Everything hinges on something the wish list never said: *which* assembler, and what for.

   Architecture and syntax are not one choice but two — x86-64 versus ARM versus RISC-V, and GAS versus Intel/NASM syntax within x86. They select different tooling. `asm-lsp` covers x86/x86-64/ARM/RISC-V and is the obvious LSP candidate; `nasm_language_server` exists if NASM is the target. nvim-treesitter has an `asm` parser. **There is effectively no formatter** — nothing comparable to stylua or Fantomas exists for assembly, so `conform` would simply have no entry, which is a first for this config.

   The prior question is purpose. Reading compiler output, embedded work, and CTF-style reverse engineering want different things — the first needs little more than highlighting and would be satisfied by treesitter alone, while the last wants a debugger. **Answer that before costing it**, because the honest range runs from "a parser and a guide" to "a DAP integration".

   **1c. Terraform — the cleanest fit of the four.** Every surface has an obvious, official answer, which is unusual.

   `terraformls` is HashiCorp's own server. Formatting is `terraform fmt`, which `conform` already ships as a built-in formatter, so that line is a one-liner. Treesitter needs `terraform` and `hcl`. Filetypes are `terraform`, `hcl` and `terraform-vars`.

   Two things are specific rather than generic. `terraform console` is a genuine REPL and would fit the existing iron.nvim pattern the way `dotnet fsi` does for F# — an unusually good match for a language nobody thinks of as having a REPL. And the `terraform` binary is a prerequisite the docs must state: `terraformls` leans on it, and `terraform fmt` *is* it. It is a CLI tool rather than a service, so it sits with tmux and ripgrep rather than with the Docker-hosted services.

   **1d. Lua — already ~90% done; this is a finishing job, not an addition.** It has `lua_ls` with a full workspace configuration (as of `configure-lua-ls-workspace`), `stylua` in conform, the `lua` treesitter parser, `after/ftplugin/lua.lua`, `docs/.../languages/lua.adoc`, and three capability specs — `lua-lsp`, `lua-ftplugin`, `lua-formatting`.

   **~~What is actually missing is the cheatsheet.~~ Written 2026-09-11**, closing the `Guide` / `Cheatsheet` asymmetry that made Lua the odd one out in `nav.adoc`.

   **The driver, recorded 2026-09-11 because it is obvious now and invisible in six months: Battle for Wesnoth add-ons.** The user plays occasionally and would build Lua tooling out in order to write or modify enhancements. That answers, for Lua, the *"is a real project driving this?"* question that entry 1a leaves open for JavaScript/TypeScript — and it changes which gaps are worth closing, because add-on Lua runs inside the Wesnoth engine rather than inside Neovim.

   **It also corrects this entry's own earlier suggestion.** `jbyuki/one-small-step-for-vimkind` debugs Lua running *inside Neovim*, so it is useless for Wesnoth work. The debugging gap is therefore both harder to close and less valuable than first recorded: Wesnoth offers an in-game Lua console and `wesnoth.message`, and print-debugging is the realistic fallback unless it exposes a debug protocol nobody here has looked for.

   **What Wesnoth work would actually want, cheapest first:**

   . **`wesnoth` in `diagnostics.globals`** — and likely `wml` and `gui` too. Exactly the fix already applied twice, for `vim` and then `pandoc`: each embedding host injects its own global, and `lua_ls` reports every line as `Undefined global` until told which host it is looking at. One line, and most of the practical benefit.
   . **Check whether LuaLS type definitions exist for the Wesnoth API**, from the project or the community. If they do, pointing `workspace.library` at them buys completion and hover over `wesnoth.units.*` — the same difference `$VIMRUNTIME` made for configuration work, which is the gap between "no false errors" and "actually useful". Nobody has looked; do that before assuming either way.
   . **WML is the larger unknown.** Add-ons are mostly `.cfg` files in Wesnoth Markup Language with Lua embedded in `[lua]` tags. That is a separate filetype, with no treesitter parser and no language server as far as anyone here knows. Depending on the split in what actually gets written, WML support may matter more than anything on the Lua side.
   . **Testing is more tractable than debugging** — Wesnoth has a scenario-based unit-test mode (`wesnoth --unit-test`), which is a command to wire up rather than a protocol to implement. Separately, `plenary.nvim` is already loaded at startup as a transitive dependency and already provides `:PlenaryBustedFile` and `:PlenaryBustedDirectory`, undocumented and unbound — that covers plain Lua libraries, not Wesnoth scenarios.

   **The honest caveat, recorded rather than argued away.** "From time to time, as time permits" is hobby cadence, and tooling for something opened occasionally rots between uses — the same trap entry 1a names for JavaScript/TypeScript. The difference is that the cheap end here is genuinely cheap. Do step 1, possibly step 2, and stop; let actual use say whether WML support or a test runner earns its keep.

   There is still **no REPL binding**, which matters less than it appears: Neovim is itself the Lua runtime, so `:lua`, `:lua =`, `:luafile %` and `:source %` stand in for one, and the cheatsheet now says so outright rather than leaving the absence to look like an omission.

   ---

   **If these are ever ranked:** Lua's cheatsheet first, because it closes a visible inconsistency for almost nothing. Terraform second, because every answer is official and the REPL fit is genuinely nice. JavaScript/TypeScript third and treated as a project, since it introduces a Node dependency and the first two-server buffer. Assembler last, and not costed at all until the purpose question is answered.

2. **visual buffer tabbing — explored 2026-09-11; the answer is probably native tabpages, and the original framing was wrong.**

   The note this replaces read: the sidebar panels for claude.cli and avante.nvim are awkward to read and both seem to want to be "full screen"; the terminal at the bottom of the screen requires scrolling and wants the same. The request that prompted the exploration was more specific — a **tabbed buffer control on the right side of the screen**, sitting where nvim-tree sits on the left, listing open buffers including the console and the avante buffer, with the avante entry needing to remain *interactive with a text buffer*. The motivation is remote work: locally the console problem is solved by opening another terminal-emulator tab, and over a single SSH connection that is not available.

   **The finding that decides the design: avante can never be a tab.** `M.sidebars` is keyed by tabpage handle (`avante/init.lua:501-507`), `Sidebar:new(id)` documents `id` as "the tabpage id retrieved from `api.nvim_get_current_tabpage()`" (`avante/sidebar.lua:157`), and `Sidebar:initialize()` binds `code.winid`/`code.bufnr` to whatever window is current at open time. An avante opened in its own tabpage therefore gets its own sidebar instance bound to that tab's scratch buffer, not to your code. The "shared context" objection is structural, not a preference.

   **Avante already ships the full-screen behaviour, and ships it correctly.** `require("avante.api").zen_mode()` (alias of `full_view_ask`, `avante/api.lua:120-131`, default binding `<leader>az` per `avante/config.lua:923`) calls `Sidebar:toggle_code_window()`, which sets the code window's **width to 0** rather than closing it and stashes every non-sidebar window's dimensions in `win_size_store` for restore. `code.winid` stays valid, so apply-diff, selection and `auto_add_current_file` keep working, and `Sidebar:close()` un-maximizes first so the layout cannot be stranded. This is exactly the trap a generic buffer-list control would fall into: closing the code window to make room would sever the binding.

   **So the two halves of this entry have different answers, and that is the correct decomposition rather than a compromise.** The console is context-free — a shell does not care which buffer you were in — so it takes a dedicated tabpage. Avante is context-bound and stays in the code tab, made large by zen mode. The "tabbed control" then collapses into Neovim's native tabline, which only ever has to list *tabs*, never buffers.

   **The cost comparison seals it.** A permanent right-hand sidebar costs 25-30 columns always — roughly 35% of an 80-column SSH terminal, which is in direct tension with the full-screen goal that motivated it. `showtabline` is at its default `1` and `tabline` is `""`, so the native strip costs one row and only appears once a second tab exists. Cheaper *and* better-behaved.

   **No off-the-shelf plugin does the sidebar version anyway.** `bufferline.nvim` and `tabby.nvim` are horizontal-only. `neo-tree.nvim` has a `buffers` source and can sit `position = "right"` — the closest fit — but it enumerates listed file buffers, so avante's unlisted nui buffers would never appear and a custom source would be most of the work. `folke/edgy.nvim` (stacked, collapsible titled panels in one edge) is the only serious candidate and was **not** investigated; its Neovim 0.12 status is unknown and CLAUDE.md's API-drift warning makes that a real question. Only worth reopening if tabpages are rejected.

   **What would remain to build, if tabpages are adopted:**

   | # | Item | Note |
   |---|---|---|
   | ① | `nvim_list_wins()` → `nvim_tabpage_list_wins(0)` | a **defect in shipped behaviour** — see *Things that seem broken*. Standalone, four lines, and a prerequisite for all of the below |
   | ② | tab labels | the default tabline would render a console tab as `term://…//4213:/bin/zsh`. lualine is installed with its `tabline` section unused, and `add-remote-session-profile` is already adding `options.refresh` for `statusline`/`tabline`/`winbar` — land that first and the budget is already there |
   | ③ | tab navigation keymaps + which-key entries | `gt`/`gT` work natively but are bound and described nowhere, so which-key cannot surface them |
   | ④ | a create-or-switch way to reach the console tab | must be idempotent, like `<leader>L` is |
   | ⑤ | decide `<leader>T`'s fate | see below — the one genuinely open decision |
   | ⑥ | nvim-tree `tab.sync` | currently unset, so it is undecided whether a new tab gets a tree. A console tab should not have one |

   **⑤ is the open decision.** A single global `term_buf` means a bottom split and a console tab would show the *same* shell. Three readings: **keep both** (`<leader>T` stays the 15-line glance, the tab is where you work, one shell two viewports); **`<leader>T` becomes "go to the console tab"** (the bottom split disappears and `ide-layout`'s *Full-width terminal toggle* requirement is rewritten rather than extended); or **two shells** (the glance keeps `term_buf`, the tab gets its own — more state, but the glance stops scrolling away what you were doing).

   **Reading ⑤ as "the console tab replaces the split" would retire the reduced-width terminal defect** recorded under *Things that seem broken* instead of fixing it, which is the cheapest available outcome. Weigh that before anyone touches the current geometry.

   **Unsettled, one live session away from an answer:** does zen mode behave under the IDE layout? `toggle_code_window` only zeroes *widths* in vertical layout, and the terminal is a full-width `botright` row — a different axis — so 15 lines of shell probably survive underneath "full screen" avante. It also closes every floating window unconditionally on the way in. Headless probing of whether the default `<leader>az` binding actually lands was **inconsistent across runs** and should not be trusted; the `<Plug>(AvanteZenMode)` map and the `zen_mode()` API exist regardless, so the capability is reachable either way.

   **Spec impact.** This modifies `openspec/specs/ide-layout/spec.md`, three of whose requirements name the bottom split by geometry. Depending on ⑤ it either extends or replaces *Full-width terminal toggle*. Item ① is arguably its own hotfix — a defect in shipped behaviour, not a new capability — and does not need the rest of this to be worth doing.

   **Also open:** is one console tab enough, or do you want several (a shell per concern — build, logs, git — which is the tmux habit and which tabpages do natively)? That turns ④ into a create-or-switch-*which* problem and pushes toward naming tabs.
3. signature help, and a way to browse method overloads. Today there is no way to see a method's
   other overloads. Roslyn collapses them into a *single* completion item and just notes the count
   ("+16 overloads"), so the completion documentation window cannot page through them — it renders
   one item's docs and there is no second item to move to. Overloads belong to a different LSP
   request, `textDocument/signatureHelp`, which is switched off here on both available paths:
   blink's own module has `signature.enabled = false`, and `on_attach` in `lua/config/lsp.lua`
   binds no `vim.lsp.buf.signature_help`. Enabling blink's would not be sufficient on its own
   either: its window renders only `signatures[(activeSignature or 0) + 1]`
   (`signature/window.lua:54`) and the command set is just `show_signature` / `hide_signature` /
   `scroll_signature_up` / `scroll_signature_down` — there is **no overload-cycling command**. So
   this needs signature help turned on *plus* something that actually cycles signatures, with its
   own keybindings and doc updates. Surfaced while validating `fix-blink-completion-keymap`; well
   outside that change, which is a keymap consolidation.

4. port the vendored F# indent script from Vimscript to Lua. `add-fsharp-indent` vendors
   `indent/fsharp.vim` from Ionide-vim — 283 lines, ~200 of code, 8 functions — rather than
   installing the plugin. Since we own the file anyway, Lua would match the rest of this
   configuration and, more usefully, would be **unit-testable**: upstream ships no tests at all,
   so today the only safety net is the TEST_PLAN cases.

   **The honest catch is that most of it cannot actually become Lua.** The logic rests on 31
   `=~`/`!~` comparisons across ~21 Vim-flavoured regexes — `'^\(let\|type\).*=\(\s\({\|[\|[|\)\)\?$'`,
   `'\v^\s*(.{-})\s*$'` and the like. Lua patterns have no alternation, no grouped quantifiers,
   no `\v` magic and no `.\{-}`, so every one would have to stay a Vim regex behind
   `vim.regex()` or `vim.fn.match()`. The built-ins are the same story: `shiftwidth()` ×17,
   `indent()` ×10, `getline()` ×7, and one `searchpairpos()` with a skip predicate. And
   `indentexpr` must remain a Vim expression regardless — `vim.bo.indentexpr =
   "v:lua.require'...'.indentexpr()"`, the pattern `lua/plugins/treesitter.lua` already uses.

   So the realistic result is Lua control flow wrapping the same regexes and the same built-ins:
   roughly 85% of the substance unchanged, a syntax change more than an idiom change.

   **Costs, in order.** It kills the upstream diff path, which is the whole maintenance strategy
   recorded in that change's D1 and D5 — refreshing becomes a re-port rather than a diff against
   a known commit. There are 31 branch points to translate with no upstream test suite to check
   the translation against. And it resets the battle-testing on a file whose value is precisely
   that real editing has found and fixed bugs in it since 2014.

   **If it is ever done**, it should be its own change *after* the vendoring has been lived with,
   so a misindent is unambiguously a translation error rather than an inherited one, and so the
   TEST_PLAN corpus from `add-fsharp-indent` exists to port against. Note that the treesitter
   comment/string predicate from that change (`lua/config/fsharp_indent.lua`) is already Lua, so
   the genuinely environment-specific part is Lua either way — which is a reason the rest is less
   urgent than it first looks.

5. report the vendored F# indent script's `synID` problem upstream. Sits next to idea 4 because it
   is the other half of the same question: what our relationship with `ionide/Ionide-vim` should be.

   `add-fsharp-indent` deviates from upstream in exactly one function. Upstream's
   `s:IsInCommentOrString()` detects comments and strings with `synID()`/`synIDattr()`, which
   require a Vim `:syntax` file. Under treesitter highlighting no syntax file is sourced at all —
   measured on `lua` and `markdown` buffers, both of which Neovim *does* ship syntax files for:
   `b:current_syntax` is `nil` and `synID()` returns `0`. So the predicate always answers "not a
   comment", and since it is the skip function handed to `searchpairpos()`, brace, bracket and
   paren matching cannot skip delimiters written inside comments or string literals.

   **Scope it accurately if reporting it.** This is not "every Ionide-vim user" — the plugin ships
   its own `syntax/fsharp.vim`, so anyone relying on that is unaffected. It hits users who
   highlight F# with nvim-treesitter instead, which suppresses the syntax file. Still a real
   population, but the narrower claim is the true one.

   **Why bother, given we have already fixed it locally.** Our fix lives in
   `lua/config/fsharp_indent.lua` and is a declared deviation, which means every future refresh of
   the vendored file has to re-apply it — and would revert it *silently* if it did not, because the
   reverted predicate returns a plausible answer rather than erroring. An upstream fix is the only
   thing that ends that obligation and lets the file go back to byte-identical.

   Deliberately **not** a task in `add-fsharp-indent`. It depends on a third party's review cycle,
   and a change should not sit permanently incomplete waiting on someone else — which is precisely
   the limbo `install-language-servers` was in for weeks. Zero effect on this repository either
   way; it is upstream hygiene with a long-term payoff, so it belongs here rather than in a task
   list.

6. **editing at distance — the SSH/tmux cluster, GitHub issues #187–192.** Six open `enhancement`
   issues, all raised 2026-09-08. Treat them as one piece of work with an order, not six tickets:
   `#189` enables two of the others, and `#190` and `#191` actively collide.

   Every claim in them was verified against the code on 2026-09-09; they are accurate.

   **Dependency shape.**

   ```
   #189 (is_remote flag)  ─┬─> #187 (lualine refresh)
                           └─> #188 (ttimeoutlen)
   #191 (capability detection)  ─> independent, and the hard one
   #190 (docs)  ─> independent; #192's docs half folds into it
   ```

   | # | Effort | Risk | Grounding |
   |---|---|---|---|
   | `#189` detect remote once in `options.lua` | small, ~3 lines | low | slots into the existing `term.is_wsl` / `term.is_console` pattern at `options.lua:66-96` |
   | `#188` set `ttimeoutlen` explicitly | trivial, 3 lines | low but **felt** | confirmed unset, so on the 50 ms default; 100 ms makes `<Esc>` measurably slower locally, so it needs a live feel-test rather than a headless check |
   | `#187` raise lualine `refresh` when remote | small, ~6 lines in a 39-line file | low | `refresh` confirmed absent. Check first that nothing in `lualine_b` depends on the timer rather than autocommands, or it goes stale at 5000 ms |
   | `#192` preview servers bind to the wrong host | medium, or small if docs-only | low | all three ports confirmed fixed — `mdpreview` 8090, `marp` 8880, `http_preview` 8092 — which is what makes a documented `LocalForward` block sufficient |
   | `#190` document the terminal-side setup | medium, docs only | none | new page plus a `nav.adoc` entry; tmux, `ControlMaster`, mosh. No runtime change, so no TEST_PLAN section |
   | `#191` capability detection fails over SSH and in tmux | **large** | **high** | see below |

   **Why `#191` is the outlier.** `detect()` returns a terminal *name* and the three capabilities are
   derived by membership in name lists. `sshd` forwards none of the identifying variables, so a remote
   session falls to `"unknown"` and `has_nerd_font`, `has_undercurl` and `has_truecolor` all go false
   together — losing the colorscheme on a terminal that renders it perfectly. The issue's framing is
   right and it is architectural: **the capability belongs to the local emulator, not the host Neovim
   runs on.** Fixing it means changing what `terminal.lua` is, from "which terminal" to "what can the
   display do", with per-capability detection. That reaches **10 require sites and 23 flag uses**, and
   `console-detection` is an existing capability spec, so it is spec-affecting and needs its own
   OpenSpec change plus validation across local, WSL, console, SSH and tmux.

   **Two caveats that are not in the issues, and that decide the order.** The first was recorded wrongly on 2026-09-09 and is corrected below; read the correction rather than the claim it replaces.

   - **~~`#190` and `#191` collide.~~ Corrected 2026-09-10 — the collision is far narrower than first recorded, and does not affect this machine.** The original claim was that `detect()` short-circuits on `$TMUX` before identifying the real terminal, and that recommending tmux therefore *costs the colorscheme*. Both halves are wrong. The `$TMUX` test is **sixth of seven** in `detect()` (`lua/config/terminal.lua:43`) — after Alacritty, Windows Terminal, VTE, Apple Terminal and the Linux TTY — so it is a last resort before `"unknown"`, not a short-circuit. Measured on WSL + Windows Terminal, outside and then inside a tmux pane: `name=wt nerd=true undercurl=true truecolor=true` both times, because `WT_SESSION` is inherited by the pane. tmux costs nothing on the machine this config is developed on.

     The real collision is this: tmux rewrites `$TERM` to `tmux-256color`, so a terminal identified **only** by `$TERM` degrades inside it. Alacritty on Linux is the one such case in `detect()` today, since `TERM_PROGRAM` is macOS-only for it (see the comment at `terminal.lua:19`). Terminals that export their own variable — `WT_SESSION`, `VTE_VERSION` — are unaffected. Over SSH the question is moot: bare SSH already lands on `"unknown"` with all three capabilities false, so tmux adds no loss there. `#191` is what costs the colorscheme over SSH; tmux is not.

     **Consequence for the order: `#191` does not block `#190`.** What `#190` needs is not a warning but two tmux settings — `set -g default-terminal "tmux-256color"` and `set -ga terminal-overrides ",*:Tc"`. Without the second, tmux downsamples 24-bit colour even when `has_truecolor` reports true, because that flag is derived from the terminal *name* and not from anything tmux actually passes through. A flag that reads true while the rendering is wrong needs an eyes-on check, not a headless one.

   - **`is_remote` will be wrong in exactly the setup `#190` recommends — but it is resolvable.** `SSH_TTY` and `SSH_CONNECTION` are both absent inside a tmux session started *before* the SSH connection, because tmux cannot update the environment of panes that already exist; `#189`'s own notes say so and propose accepting it. **Verified 2026-09-10 (tmux 3.4):** `SSH_CONNECTION` is in tmux's default `update-environment`, so the server holds the attached client's value even when the pane does not. `tmux show-environment SSH_CONNECTION` returns it, printing a leading `-` when tmux knows the variable to be unset — which makes "unset" and "no answer" distinguishable, and the check reliable. Querying it when `$TMUX` is set closes the gap for one subprocess at startup, inside tmux only. Decide this before `#187` and `#188` are built on the flag, or remote behaviour applies in some remote sessions and not others.

   **Suggested order:** `#189`, then `#188`+`#187` bundled as one change with a shared TEST_PLAN section, then `#190` with `#192`'s `LocalForward` table folded into it, then `#191` alone. The first four are plausibly an afternoon and two OpenSpec changes; the last is its own project. The correction above frees `#190` to be picked up independently of `#191` if convenient, provided it carries the two tmux settings.

7. **reviewing changes in the editor — Claude Code's edits and colleagues' MRs/PRs. Explored 2026-12-10; not ready to propose.** Replaces the patch-file review guide drafted on `docs/reviewing-patches` (deleted 2026-12-10, never pushed), which started from the wrong place: changes here rarely arrive as a `.patch` file, the worktree-apply-commit-clean-up sequence was too much ceremony for how often this happens, it was a list of shell commands with no editor tooling, and exporting `REVIEW:` comments as a diff is not how feedback needs to travel. The target is generic, for any repository.

   **The shape: one review loop with two entry points.**

   - **Open a change set.** Either Claude Code's uncommitted edits in the working tree, or a colleague's MR/PR branch fetched locally.
   - **Walk it hunk by hunk**, and for each one: keep, drop, edit, comment, or explore ("what would be the effect if this were …").
   - **Close out**, depending on the source. For Claude's edits, commit what survived; whether to commit at all is the go/no-go. For an MR, comments go back to the author and any fixes of your own are kept.

   **Decided 2026-12-10 (operator):**

   - **Claude Code's edits are reviewed in a batch, after it finishes**, not per edit as claudecode.nvim proposes them (`<leader>gca`/`<leader>gcr` stay for the per-edit case). Claude writes to the working tree; the review walks every uncommitted hunk, where staging a hunk keeps it, resetting it drops it, and the staged set is then committed.
   - **Exploratory "what if" changes happen in a throwaway worktree**, so experiments never mix with the change under review, and are deleted afterwards.

   **Open:**

   - **How MR comments reach the author.** Either posted from Neovim as line comments on the MR, which needs one plugin per forge (GitLab and GitHub) and a token in the editor, or drafted in the editor with file and line and pasted into the web UI by hand. Undecided.
   - **Fetching an MR/PR by number generically.** GitLab exposes `refs/merge-requests/<n>/head`, GitHub `refs/pull/<n>/head`; a generic command has to detect the forge from the remote URL. Not yet tried.
   - **The base for an MR diff.** `origin/main...HEAD` (three-dot, from the merge base) shows only the MR's own changes; which branch is the target has to come from the forge or be given.

   **Already in this config:** gitsigns hunk stage/reset/preview/navigation (`<leader>hs`, `<leader>hr`, `<leader>hp`, `]h`/`[h`), diffview for the working tree (`<leader>gD`) and file history (`<leader>gH`), fugitive status and blame, claudecode.nvim's per-edit accept/reject. **Missing:** a single command to start a review from either source, a diffview range on a key (everything since the merge base), MR/PR fetch by number, any route for comments back to a forge, and a one-step throwaway worktree for exploring. `<leader>hu` (undo stage hunk) calls a deprecated gitsigns function (*Things that seem broken*), which matters more once staging is the accept action.

   Before proposing: check `tried-and-backed-out.md` for any forge plugin, and explore the comment route first, since it decides whether the editor holds a forge token at all.

8. **Ansible support. Explored 2026-12-10; experiment passed 2026-12-11.** For writing playbooks and roles on a personal machine, not running them: no `ansible-console`, no `--check` runs, no vault editing, and no SSH, inventory or vault secrets inside a container. YAML support was split out to stand on its own and is built as `add-yaml-support`; Ansible layers on top of it.

   **Decided 2026-12-11: the full route.** Module option completion is relied on while writing tasks, so `ansiblels` backed by the dev-tools image is the target. The lighter route, `yamlls` with the SchemaStore Ansible schemas and no container, was considered and declined: it gives keyword completion and structural validation but no per-module options, hover or lint, and it would reverse `add-yaml-support` D5. Authoring-only means the container is a source of module docs and lint rules and never executes against a host, which favours option A below.

   **Measured 2026-12-10:**

   - **Neovim has no Ansible detection.** The 0.12.6 runtime's `filetype.lua` and `filetype/detect.lua` never mention Ansible, so this config must decide which YAML is Ansible and set `yaml.ansible`.
   - **`nvim-lspconfig` ships `ansiblels`.** Filetypes `{ "yaml.ansible" }` only; root markers `ansible.cfg`, `.ansible-lint`; settings for `ansible.path`, `python.interpreterPath`, `validation.lint.path`, and `executionEnvironment.enabled` (default `false`).
   - **Install route.** `ansible-language-server` is not in the mise registry; `npm view @ansible/ansible-language-server version` printed `26.6.0`, so it can use the same `npm:` backend as `yaml-language-server`. `ansible-lint` is not in the registry either (`pipx:ansible-lint` resolves to `26.11.1`, `pipx:ansible-core` to `2.22.1`), but the containers rule puts both in a container, not on the host.
   - **Image.** `ghcr.io/ansible/community-ansible-dev-tools:latest` resolves (`docker manifest inspect`). Upstream documents it as bundling `ansible-core`, `ansible-lint` and `ansible-navigator`; its contents were not inspected.
   - **conform ships an `ansible-lint` formatter**, but it is `--fix=all` on the file on disk (`stdin = false`), so it rewrites the file rather than filtering the buffer. Not for format-on-save; usable as a deliberate keymap.
   - **Jinja.** nvim-treesitter defines `jinja` and `jinja_inline` parsers, not installed here. The YAML injection query has no Jinja injection, so `"{{ var }}"` inside YAML highlights as a plain string.
   - **One server per buffer already holds.** `add-yaml-support` measured that `yamlls` does not attach to a `yaml.ansible` buffer, whether the filetype comes from `vim.filetype.add` or a modeline.

   **Candidate pieces:**

   | # | Piece | What it gives | Size |
   |---|---|---|---|
   | 1 | Filetype detection for `yaml.ansible` by path | Everything keys off this: `playbooks/`, `roles/*/tasks/`, `handlers/`, `group_vars/`, `host_vars/`, `site.yml` | small |
   | 2 | Treesitter for `yaml.ansible` | Register the `yaml` parser for the filetype so highlighting and indent survive; the `FileType yaml` hook does not fire for it | small |
   | 3 | `ansiblels` | Module and option completion, hover docs, syntax check, lint diagnostics | medium |
   | 4 | Containerised `ansible` / `ansible-lint` | What `ansiblels` calls, from the dev-tools image | medium; the risk |
   | 5 | `yamlfmt` on save for Ansible files | The same whitespace-only formatting as plain YAML | small, if conform resolves `yaml.ansible` to the `yaml` entry (unchecked) |
   | 6 | `<localleader>` maps | `ansible-lint --fix` on demand; `ansible-doc` for the module under the cursor if hover does not cover it | small |
   | 7 | Jinja | `*.j2` via the `jinja` parser; `{{ }}` inside YAML strings needs a custom injection query | small / medium |
   | 8 | `make ansible`, docs, TEST_PLAN | The `make yaml` shape | medium |

   **Open: how `ansiblels` reaches Ansible (piece 4).** Everything after it depends on the answer.

   - **A. Its execution-environment setting**, pointed at the dev-tools image. No wrapper to maintain, and collections come with the image. Untested; how it mounts the project is unknown.
   - **B. Wrapper scripts on `PATH`**, with the identity mount (`-v "$PWD:$PWD" -w "$PWD" --user`) measured in `add-terraform-support` design D4. Known-good mechanics, but `ansible-doc` lookups and installed collections become this config's problem, and `python.interpreterPath` assumes a host Python that can import Ansible. If B is chosen, lift the Terraform wrapper into a shared helper rather than writing a second copy.

   **The experiment:** install `ansiblels`, point it at the image under A, open a playbook, and check diagnostics, hover and completion. Repeat under B if A fails.

   **Experiment result 2026-12-11: A works; B is not needed.** Headless run, `ansible-language-server` 26.6.0 from npm, image `community-ansible-dev-tools:latest` (digest `sha256:27fa7152…`, 2.06 GB; `ansible-core` 2.22.0, `ansible-lint` 26.11.1, Python 3.14.10). A live interactive pass is still to do.

   - **Settings bug, with a workaround.** 26.6.0 turns its own `volumeMounts` default into `{ default = [], description = ... }` instead of `[]`, so enabling the execution environment fails with `e is not iterable` and every later call logs `ExecutionEnvironment service not correctly initialized`. Passing `volumeMounts = {}` fixes it; Neovim encodes an empty Lua table as `[]`.
   - **Mount.** The server mounts the project itself, at the same path inside and out: `docker run --rm --workdir <root> -v <root>:<root> --user=1000`. This is the identity mount `add-terraform-support` D4 needed, with no wrapper.
   - **Hover** on `ansible.builtin.copy` returned the module documentation.
   - **Completion** on a new option line under `ansible.builtin.copy` returned 19 options and left out the `src`, `dest` and `mode` already present.
   - **Lint** reported `risky-file-permissions` on the task with no `mode`. A misspelt `destination:` on `copy` was not flagged, and running `ansible-lint` directly in the container does not flag it either: lint's `args` rule did flag a missing `path` on `ansible.builtin.file`, so the gap is lint's coverage of `copy`, not the integration.
   - **Docs cache.** On start the server runs a long-lived container named after the image (`docker run -i --rm -d ... bash`) and `docker cp`s the module and plugin trees out of it for hover and completion.
   - **Host needs** only `docker` and the npm-installed server. No host Python or Ansible, so `python.interpreterPath` stays empty.

   **Suggested first change:** pieces 1, 2, 3, 5 and 8, using A with the `volumeMounts` workaround. Pieces 6 and 7 follow once the base works. Depends on `add-yaml-support` merging first.

## Things to keep an eye on

Not defects — they work as designed — but ergonomics we are not yet sure about. Left to settle with
use before deciding.

- **`<C-n>` carries several meanings, separated only by mode.** In normal mode it opens the file
  tree (`lua/keymaps.lua`); in insert mode it is both the manual completion trigger *and*
  select-next; on the command line it is select-next. The separation is clean and was verified
  (TEST_PLAN BC.10: `:verbose nmap <C-n>` resolves to `:NvimTreeOpen<CR>`, `:verbose imap <C-n>` to
  the blink mapping, no leakage either way) — but "same chord, four jobs" is a lot to hold, and it
  already caused one false failure during validation, where pressing it a moment before entering
  insert mode opened the tree instead of the completion menu.

  Worth noting if this is revisited: **the tree role is the cheapest to give up.** Since
  `fix-tree-terminal-keymaps` landed (2026-08-24), the tree answers to `<leader>t` (toggle), `<C-t>` (toggle),
  `<leader>n` (open) and `<C-f>` (reveal) — so dropping `<C-n>` would remove nothing that is not
  already covered twice over, and would leave `<C-n>` meaning one thing: completion, in both modes
  that have it. The alternative, moving the completion trigger instead, is worse — it is constrained
  to plain `Ctrl`-plus-letter chords by the WSL console, and `<C-n>` is what stock Vim already means
  in insert mode.

  Deferred deliberately: see how it feels in daily use first.

- **kulala.nvim's upstream repository moved; the plugin is pinned to `dcad056` at its new home.**

  **Update 2026-11-10:** `:Lazy` failed at every start on a second machine with `Local plugin does not exist at ~/.local/share/nvim/vendor/kulala.nvim`, because the vendor copy was never placed there. `api.github.com/repos/mistweaverco/kulala.nvim` now returns 301 to repository id 819582362, which is `dont-be-evil-company/kulala.nvim`: created 2024-06-24, not a fork, commits by the same maintainer, last push 2026-11-09. It contains `dcad056`. `lua/plugins/rest.lua` now uses that repository with `commit = dcad056…`, kulala is back in `lazy-lock.json`, and the vendor directory is no longer read. Upstream `main` since then includes `125751e` ("feat!: clean-up env, rm ts+lua scripting, update tree-sitter") and `e60b6d4` ("feat(core): daemon over ipc + go backend"), so moving the pin needs its own change. The replacement table below is kept for that decision. The same check found that `dcad056` defines no `:Kulala` command, so the cheatsheet's command table, which listed seven, was replaced with the Lua functions.

  **Original entry:** Found 2026-09-29 when `:Lazy sync` failed on it with `fatal: could not read Username for 'https://github.com': terminal prompts disabled`. That message is git's response to a 404, not a credentials problem: `github.com/mistweaverco/kulala.nvim` returns 404 on both the web page and the API, while the `mistweaverco` account and its other repositories (`kulala-ls`, `kulala-cmp-graphql.nvim`, `kulala-github-action`) are still public. getkulala.net still links to the dead URL.

  **What was done** (`f0ca665`, straight to main): the existing clone, at lockfile commit `dcad056` (2026-08-29), was copied to `~/.local/share/nvim/vendor/kulala.nvim`, and `lua/plugins/rest.lua` loads it with `dir =`. lazy.nvim runs no git on a `dir` plugin outside its own root, and does not lock it, so kulala has left `lazy-lock.json`. Two lighter fixes were tried first and did not work: `pin = true` stops the checkout but lazy still fetches, and a `dir` pointing inside `~/.local/share/nvim/lazy/` is still handled as a git plugin (lazy also tried a checkout against the partial clone's missing blobs). `Lazy! sync` exits 0 with no `fatal` lines afterwards, and opening an `.http` file loads kulala from the vendor path. The sync then removed the old clone from lazy's root, so the vendor directory is the only copy on this machine. **A fresh machine has no REST client** until that directory is put in place by hand; `content/rest.adoc` says so. No TEST_PLAN section was written — checked headlessly only.

  **Usage is light.** The only `.http` request file under `~` (excluding package caches) is `testdocs/hello.http`, a fixture added 2026-07-08. kulala's cache in `~/.cache/nvim/kulala/` was last written 2026-03-25, the day it was installed. That covers this machine only.

  **History: this is the second REST client.** rest.nvim was tried first and failed to install; see `tried-and-backed-out.md`. kulala needs the `tree-sitter` CLI to compile its `kulala_http` grammar on first launch, or `setup()` fails and every keymap silently does nothing (Troubleshooting section of `content/rest.adoc`). `best-of-breed-evaluation.md` rated kulala KEEP on the strength of active development, which no longer holds.

  **Replacement candidates**, activity from the GitHub API on 2026-09-29:

  | Option | Last push | Stars | Format | Needs |
  |---|---|---|---|---|
  | `rest-nvim/rest.nvim` | 2025-12-27 | 2062 | `.http` | `curl`, `tree-sitter-http`, LuaRocks deps (lazy ≥ v11) |
  | `jellydn/hurl.nvim` | 2026-09-25 | 259 | `.hurl` | `hurl` CLI, `nui.nvim`, `plenary.nvim`, treesitter `hurl` |
  | `oysandvik94/curl.nvim` | 2026-02-25 | 179 | `.curl` (raw curl commands) | `curl` |
  | `BlackLight/nvim-http` | 2026-01-13 | 115 | `.http` | not checked |
  | `andycowan/kulala.nvim` | 2026-09-27 | 5 | `.http` | as kulala |

  Ruled out: `diepm/vim-rest-console` (last push 2024-02-29) and `httpyac.nvim` (404).

  - **rest.nvim** keeps the `.http` files and the workflow, but it is the plugin that already failed to install here, and its LuaRocks route is the part that failed. Last release 3.13.0 (2025-06-11), last commit 2025-12-12. Retrying it means proving the rock build works under Neovim 0.12 first.
  - **hurl.nvim** is the most active, and Hurl can assert on responses, which suits scripted API checks. Requests move to Hurl's format, so `testdocs/hello.http` would need rewriting. Hurl publishes `ghcr.io/orange-opensource/hurl`, so under the containers-first rule the CLI would sit behind a wrapper on `$PATH` the way `terraform` does — same-path mount and `--user`.
  - **curl.nvim** is the smallest: it runs curl commands from a buffer. No environments or JetBrains-style request files.
  - **The andycowan fork** was created 2026-09-27 as a "personal recovery fork". Its history is rewritten — the commit matching `dcad056` is `ace7819` there — and its newest commits are "Recover personal fork and use independently hosted dependencies". kulala downloads parsers and binaries, so that commit changes where code comes from, under a single unknown maintainer. Do not adopt it without reading that diff.

  **Recommendation (2026-09-29, superseded by the 2026-11-10 update above): leave it on the vendor copy for now.** It works and usage does not justify a change. If a maintained client is wanted, hurl.nvim is the better bet given rest.nvim's history here; either is a full change (branch, OpenSpec proposal, TEST_PLAN section, and the four docs pages that name kulala: `content/rest.adoc`, `content/rest-cheatsheet.adoc`, `editor/keybindings.adoc`, `other/architecture.adoc`). Revisit if the upstream repository reappears, in which case restore `"mistweaverco/kulala.nvim"` in `rest.lua` and delete the vendor copy.

## Things that seem broken

- **`make wsl` stops on a missing `wslu` package and never installs win32yank.** The `wsl` target calls `apt_ensure wslu unzip` before the win32yank download, so any release that does not package `wslu` fails the whole target with `E: Unable to locate package wslu` and `Error 100`, leaving the clipboard bridge uninstalled. Measured 2026-11-30 on a fresh WSL install of Ubuntu 26.04 (`resolute`): the package is not found with `universe` enabled. `make test-fresh` runs on `ubuntu:24.04`, so it does not catch this. win32yank was installed by hand with the target's own three steps (download the 0.1.1 zip, unzip, `install -m 755` into `~/.local/bin`).

  The fix is to make `wslu` best-effort: try it, warn and continue if apt cannot locate it, then install win32yank regardless. `wslview` is optional — `util.open_url` falls back to PowerShell's `Start-Process` — whereas win32yank is the only clipboard bridge. `make doctor` has the same assumption: under WSL it reports `wslview` as missing with `make wsl` as the remedy, which on 26.04 is a remedy that cannot work.

- **`make dotnet` installs every dotnet tool unpinned, and csharprepl 0.9.3 broke it.** The target runs `dotnet tool install -g <tool>` with no `--version` for fsautocomplete, fantomas, csharprepl, csharpier and easydotnet, so each install takes whatever was published last. csharprepl 0.9.3 and 0.9.4 moved their tool files from `tools/net10.0/any/` to `tools/any/any/`, and the SDK rejects them: `Settings file 'DotnetToolSettings.xml' was not found in the package`, then `make: *** [Makefile:252: dotnet] Error 1`. Measured 2026-11-30: fails on SDK 10.0.404 (fresh WSL install) and on SDK 10.0.115 (this laptop, into an empty `--tool-path`); 0.9.2, 0.9.1, 0.9.0 and 0.6.8 install on 10.0.115. Whether any SDK reads the new layout was not checked. Worked around with `dotnet tool install -g csharprepl --version 0.9.2`, after which a re-run of `make dotnet` completed.

  The fix is to pin the dotnet tools at the top of the `Makefile` beside `ROSLYN_VERSION`, which is already pinned because mise cannot fetch it, and state the pins in `languages/setup.adoc`. csharprepl needs it now; the other four have the same exposure.

- **`make doctor` does not report the `copilot` CLI.** Its optional section reports `claude` only (`Makefile`, the `report claude 0 "ai (check-only)"` line), whatever `NVIM_AI_AGENT` is set to. On a Copilot machine the agent's own CLI is therefore absent from the one command documented as reporting every tool, and only `make ai` checks it. The fix is to report `copilot` alongside `claude` when `NVIM_AI_AGENT` is `copilot`, mirroring the `ai` target. Found 2026-11-30 setting up a Copilot WSL machine.

- **`make install` prints a `mise WARN ... installed but not activated` for every tool on first install.** `mise_install` in `scripts/provision.sh` runs `mise install <tool>@<pin>` before the group file is copied into `~/.config/mise/conf.d/`, which is deliberate (design D13 of `add-makefile-installer`: a group activates only once every pin in it is installed). mise does not know that and suggests `mise use <tool>`, which would be the wrong remedy — it writes a pin outside the repository's pin files. The run itself is correct: the group activates once the last tool installs and the following shim check passes. Seen 2026-11-30 on a fresh install for neovim, tree-sitter and node; the `lazygit`, `lua` and `dotnet` groups go through the same function. The fix is to suppress or filter that one warning in `mise_install`; whether mise has a setting for it was not checked.

- **The clipboard provider is chosen without asking whether the session is remote, and `is_wsl` wins first.** `lua/options.lua` branches `is_wsl` -> `win32yank.exe`, then `is_console` -> OSC 52, then Neovim's auto-detection. `is_remote` is not consulted at any point.

  Measured 2026-09-21: that ordering is real, and `is_wsl` is simply `vim.env.WSL_DISTRO_NAME ~= nil`.

  **Not yet measured, and the reason this is filed rather than fixed:** whether `sshd` into this WSL box leaves `WSL_DISTRO_NAME` set in the session it spawns. If it does, branch 1 wins for a remote user and every yank lands in the Windows clipboard of *this* machine instead of reaching the person at the far end, where OSC 52 would have worked. If it does not, there is nothing here.

  The same question applies more weakly to SSH with X11 forwarding, where `is_console` is `false` and Neovim auto-detects `xclip` against the forwarded display. That should be correct but slow, rather than wrong.

  Needs the remote host, so it is logged against `add-remote-session-profile`'s validation in `openspec/DEFERRED_VERIFICATION.md` rather than guessed at. Do not change the branch order until it is measured — three of the four cases currently work.

- **`SSH_TTY` is absent from tmux's default `update-environment`, which constrains `detect_remote`'s tmux step more than the code comment says.** Measured 2026-09-21 against tmux 3.4: the default list is `DISPLAY`, `KRB5CCNAME`, `SSH_ASKPASS`, `SSH_AUTH_SOCK`, `SSH_AGENT_PID`, `SSH_CONNECTION`, `WINDOWID`, `XAUTHORITY`. `SSH_CONNECTION` is there; `SSH_TTY` is not.

  So the choice of variable in the tmux query is load-bearing, not incidental. The top-level check can use either variable; the tmux fallback can only use `SSH_CONNECTION`, and querying `SSH_TTY` through tmux would fail on every correctly configured system. `lua/config/terminal.lua` on `feat/add-remote-session-profile` already queries the right one — this records *why*, so nobody simplifies the two checks into one later.

  Not a defect. **Fold it into the `Remote Session Detection` section of `other/architecture.adoc` when that branch merges**; it is here rather than there to avoid editing a page the branch is already rewriting.

- **`nvim_list_wins()` is global across tabpages, and four call sites assume it is not.** Confirmed headlessly: with two tabpages open, `nvim_list_wins()` returns both tabs' windows while `nvim_tabpage_list_wins(0)` returns only the current tab's. Harmless today because nothing in this configuration creates a second tabpage — and live the moment anyone does, which is exactly what the tabpage exploration above proposes.

  | Site | Behaviour once a second tabpage exists |
  |---|---|
  | `lua/keymaps.lua:133` `toggle_terminal` | `<leader>T` in tab 2 finds tab 1's terminal window, **closes it there**, and returns. Tab 2 gets no terminal and tab 1 silently loses its own — no error, nothing on screen in the tab you are looking at |
  | `lua/keymaps.lua:156` `ide_layout` | `editor_win` may be picked from another tabpage, and the closing `nvim_set_current_win(editor_win)` then **switches you to that tabpage** |
  | `lua/keymaps.lua:171` `ide_layout` | tab 1's terminal counts as "visible", so `<leader>L` in tab 2 opens no terminal there |
  | `lua/plugins/nvim-tree.lua:57` `QuitPre` guard | tab 1's editor window lands in `remaining`, hits the early `return`, and **the guard disables itself** — in precisely the situation where nvim-tree can be left as a lone full-width window |

  `lua/keymaps.lua:227` (`:Bd`) uses the same call and is **correct as written**: clearing the target buffer out of every window in every tabpage before `bdelete` is the intended behaviour. Do not change that one.

  The fix is `nvim_list_wins()` → `nvim_tabpage_list_wins(0)` at the four sites above. It is correct independently of whether the tabpage work proceeds, and it contradicts `openspec/specs/ide-layout/spec.md`'s *Tree never left as the last window* requirement, which is written without any tabpage qualifier.

  **Not ours to fix, but present:** `claudecode.nvim` has the same blindness at `lua/claudecode/terminal/native.lua:33`, `:181` and `:265`, so a Claude Code session in one tab is discoverable and mutable from another.

- the terminal opens at **reduced width when toggled from inside the tree window**, instead of full width. Measured in a 171-column terminal: opened from the text pane `winwidth(0)` is 171 (correct); opened from the tree it is 140 — which is 171 minus the 30-column tree minus its separator, i.e. the split lands below the *editor column* rather than spanning the screen. The tree stays full height beside it.

  This contradicts an existing requirement. `openspec/specs/ide-layout/spec.md` — *Requirement: Full-width terminal toggle* — says the terminal SHALL open full-width at the bottom "regardless of which window has focus when invoked", with a scenario explicitly stating "not inside the tree column". `toggle_terminal` in `lua/keymaps.lua` does use `botright split`, which should be unconditional, so something is relocating the window afterwards; nvim-tree re-establishing its own layout on `WinNew` is the obvious suspect but is **unconfirmed**. Not reproducible headlessly — a scripted run with the same arrangement produced a correct full-width 171 split, so the trigger is not understood.

  `<leader>L` (IDE layout assembly) is **not** affected — it opens its terminal full-width through the same `botright split` code, which narrows the fault to `toggle_terminal` invoked with focus already in the tree window rather than to the split call itself.

  Found during `fix-tree-terminal-keymaps` validation (TEST_PLAN TK.3/TK.4) and deliberately **not fixed there**: the terminal panel's split approach is itself under review (see the full-screen panel idea above), so effort spent on the current geometry may be wasted. Revisit if the panel survives in its present form.

  **Update 2026-09-11:** that review has now happened — see entry 2 under *Things we'd like to add*. If decision ⑤ there goes the way of "the console tab replaces the bottom split", this defect is retired rather than fixed. Do not spend effort on it until ⑤ is answered.

- **spell suggestions never reach the blink menu, because blink filters them out.** **Reviewed and accepted as-is — see *Declined* above. Kept for the analysis, not as pending work.** Typing a misspelled word and pressing `<C-n>` shows nothing. Reported as "worked when the word was incomplete, does nothing once it is complete", which is exactly the shape of the bug.

  The source is wired up correctly and does work: `f3fora/cmp-spell` is bridged through `blink.compat` as the `spell` provider (`lua/plugins/blink.lua:74-84`), enabled whenever `'spell'` is on, and `vim.fn.spellsuggest("recieve")` returns `{ receive, relieve, reserve, receiver, deceive }`. The suggestions are fetched and then discarded.

  `cmp-spell` sets each suggestion's `filterText` to **the suggestion itself** when `keep_all_entries = false` (`cmp-spell/lua/cmp-spell/init.lua:67`), and blink filters candidates on `filterText` (`blink.cmp/lua/blink/cmp/fuzzy/lua/init.lua:56`). A correction is by definition not a fuzzy match of its own misspelling — `receive` is not a subsequence of `recieve`, the transposed `ie`/`ei` breaks the ordering — so every candidate is dropped and the menu closes with nothing in it.

  Measured against blink's own matcher rather than reasoned about:

  ```
  spellsuggest: { "receive", "relieve", "reserve", "receiver", "deceive" }
  keep_all_entries=false (current config)    typed=recieve   kept=0  {}
  keep_all_entries=true  (filterText=input)  typed=recieve   kept=5  { "receive", "relieve", ... }
  control: real prefix, filterText=label     typed=rec       kept=2  { "receive", "receiver" }
  ```

  The control line explains the "worked when incomplete" half: `rec` is a true prefix, so it survives filtering. Finishing the word into a misspelling breaks the match.

  **Fix, if revisited:** one line — `opts = { keep_all_entries = true }` at `lua/plugins/blink.lua:84`. The menu then opens on a misspelled word and is navigated with the keys that already work: `<C-n>`/`<C-p>` to move, `<C-y>` to accept, `<C-e>` to dismiss. It is the same menu, so no new keymap is needed and nothing has to be routed out of `z=`.

  **The trade-off is why this was reviewed rather than just applied, and is the reason it was declined.** With `keep_all_entries = true`, spelling suggestions stop being filtered *at all*: every word of three or more characters offers the full `spellsuggest` list while `'spell'` is on, not only misspelled ones. That is the documented purpose of the option, but it is materially noisier in prose-heavy buffers. `score_offset = -3` keeps the entries below LSP items, which may or may not be enough. Worth trying live before committing to it.

  **Not a defect, but the thing that made it look like one:** normal-mode `<C-n>` is `:NvimTreeOpen` (`lua/keymaps.lua:99`), and blink's keys are insert-mode and buffer-local (`preset = "none"`). Leave insert mode and `<C-n>` opens the file tree. `<C-t>` is not bound anywhere in the config at all — nvim-tree claims it buffer-locally inside the tree window for *Open: New Tab*. This is the same confusion as `fix-blink-completion-keymap`'s BC.1.

  **Unverified, and left that way deliberately:** native `<C-x>s` (insert-mode spell completion) would give a navigable popup with no config change, and blink binds no `<C-x>`. Whether it coexists cleanly with blink's auto-show could not be tested here — headless Neovim will not drive insert-mode input, which defeated two end-to-end probes before the matcher was called directly instead. Worth thirty seconds in a live session before adopting the config change, since it may make it unnecessary.

  Surfaced while validating `install-language-servers`, and entirely unrelated to it.

- **two spec requirements are out of date, found while writing the Purposes on 2026-09-11.** Neither is a code defect; both are specs that describe a state the repository has moved on from, and correcting a requirement needs its own change rather than a prose edit.

  **`treesitter-textobjects` — *Branch-consistent treesitter setup* requires the `master` branch.** Both plugins are pinned to `main` (`lua/plugins/treesitter.lua`), changed by `align-treesitter-providers` because the master-branch API crashes on Neovim 0.12. The requirement's *intent* is still exactly right — the two plugins must share a branch so the configured API is the one that runs — so this is a one-word correction to the branch it names, not a rethink.

  **`asciidoc-inbuffer-preview` specifies a capability that does not exist.** markview is not installed and there is no `<localleader>mv` toggle; it needs `cathaysia/tree-sitter-asciidoc`, absent from nvim-treesitter. The deferral is recorded at `lua/plugins/asciidoc.lua` and in `CLAUDE.md`, but the spec reads as though the feature shipped. Its Purpose now says plainly that the requirements describe intent rather than behaviour, which is the honest stopgap; the real question is whether an unimplemented capability should hold a spec at all.

- **`is_console` answers the wrong question.** `M.is_console` is derived solely from `$DISPLAY`/`$WAYLAND_DISPLAY` (`lua/config/terminal.lua:77`), which asks "is a display exported?" when most callers want "can a browser be reached?". `open_url` already carries a narrow WSL exemption for exactly this reason, and the macOS case that exposed the same flaw has been declined as out of scope.

  The flag itself is used at six other call sites, where "no display" means something different in each, so widening the definition is not a one-line change. The narrow exemptions are probably right, but the `console-detection` capability deserves a look eventually. Recorded here because the underlying confusion outlived the macOS bug that surfaced it.

- snippet placeholders cannot be navigated. `snippets` is an active completion source
  (`lua/plugins/blink.lua:26`), so snippet completions are offered and expand — but
  `snippet_forward` / `snippet_backward` are bound nowhere in the config, and the insert-mode
  keymap uses `preset = "none"`, so nothing supplies them by default either. Once a snippet is
  accepted there is no way to jump between its placeholders. A pre-existing gap rather than a
  regression; explicitly out of scope for the `fix-blink-completion-keymap` change, which only
  addresses the manual trigger and the cross-mode accept key.

- **eight real Lua diagnostics, six of them newly visible.** Surfaced on 2026-09-11 by `configure-lua-ls-workspace`, which gave `lua_ls` the workspace configuration it had never had. **Not introduced by that change** — it touched none of these files; they were simply invisible underneath 659 `Undefined global` reports. Recorded here rather than fixed there, because they are unrelated to each other and to the configuration that hid them.

  | File | Line | Finding |
  |---|---|---|
  | `lua/config/http_preview.lua` | 99, 103, 110, 115 | `Need check nil` ×4 |
  | `lua/config/http_preview.lua` | 115 | `Cannot assign (uv.uv_tcp_t)? to parameter uv.uv_stream_t` |
  | `lua/config/claude_cli.lua` | 61 | `Cannot assign (integer\|unknown)? to parameter integer` |
  | `lua/plugins/fzf-lua.lua` | 8 | `Undefined type or alias fzf-lua.Config` — **pre-existing**, visible before the fix |
  | `testdocs/hello.lua` | 13 | `Unused local x` — **pre-existing**, and only a fixture |

  The five `http_preview.lua` entries are worth taking first: four missing nil checks and an optional-type assignment, all in the same file, all in socket-handling code where a nil is precisely what you would expect to have to handle. That those two pre-existing entries were the *only* findings visible beforehand is the measure of what the noise was costing.

  **Do not let the count grow back.** `openspec/TEST_PLAN.md` § `Change · configure-lua-ls-workspace` records the expected total so a later reader has something to compare against.


- **`:TodoTelescope` exists but cannot run.** todo-comments' `plugin/todo.vim` defines it unconditionally as `Telescope todo-comments todo`, and Telescope is not installed. Measured 2026-11-10: `E492: Not an editor command: Telescope todo-comments todo`. It never worked in this configuration: Telescope was replaced by fzf-lua on 2025-09-02 (`45e1a45`) and deleted on 2026-03-10 (`0659125`), four months before todo-comments arrived on 2026-07-01 (`6773222`), and that change was designed around `:TodoFzfLua` (`<leader>xT`) and `:TodoTrouble` (`<leader>xt`), both of which work. Nothing depends on it. Optional fix: `vim.api.nvim_del_user_command("TodoTelescope")` after todo-comments loads, so `:Todo<Tab>` stops offering it. Documented as unavailable in `editor/code-intelligence.adoc`.

- **`:GBrowse` has no handler.** fugitive builds `:GBrowse` URLs through a per-host handler plugin, and none is installed. Measured 2026-11-10: `fugitive: no GBrowse handler installed for 'git@github.com:…'`. Never wired up rather than removed: fugitive arrived on 2026-03-10 (`d6fbda9`) and no commit mentions `rhubarb` or `GBrowse`. Fix: `tpope/vim-rhubarb` for GitHub remotes, `shumphrey/fugitive-gitlab.vim` for GitLab remotes; the opened URL then goes through fugitive's browser call, which under WSL needs checking against `util.open_url`'s opener logic. Config change with its own branch and test plan. Documented as unavailable in `editor/git/vim-fugitive.adoc#gbrowse`.

- **Bracey does not work: no Python 3 provider.** bracey.vim runs its server through Neovim's Python 3 provider (`pynvim`), which is not a listed prerequisite. Measured headless 2026-11-10: `has('python3')` is `0`; `:Bracey` prints "It looks like your vim does not have python support" and fails with `E117: Unknown function: bracey#start`. Options: install `pynvim` into a dedicated venv and set `g:python3_host_prog`, or remove bracey. Documented in `content/markdown-cheatsheet.adoc`.

- **vim-asciidoctor's compile and paste commands have no tools behind them.** `:Asciidoctor2HTML`/`2PDF`/`2DOCX` need `asciidoctor`, `asciidoctor-pdf` and `pandoc`; `:AsciidoctorPasteImage` defaults to `gm convert clipboard:`, which the plugin's own comment calls a placeholder on Linux. None is installed. Measured headless 2026-11-10: `:Asciidoctor2HTML` put `command not found: asciidoctor` in the quickfix list and wrote no file. Per the containers-first rule the fix is a wrapper on `$PATH` around the existing Antora/Asciidoctor image, not a native install; `:AsciidoctorOpen*` also cannot find `,p` output, which goes to `~/.cache/nvim/asciidoc-preview/`. Documented in `content/asciidoc.adoc#vim-asciidoctor-commands`.

- **`:AvanteModels` does not list `ollama`.** avante's ollama provider returns `false` from `is_env_set()` and this config does not override it. Measured headless 2026-11-10: the picker listed only `vertex/gemini-1.5-flash-002` and `vertex_claude/claude-3-5-sonnet-v2@20241022`. `:AvanteSwitchProvider` lists every provider avante ships, including the disabled `claude`. Switching models therefore means editing `model` in `lua/plugins/avante.lua`. Possible fix: override `is_env_set` for the ollama provider. Documented in `ai/ai-tools.adoc`.

- **`<leader>hu` calls a deprecated gitsigns function.** `lua/plugins/git.lua` maps it to `gs.undo_stage_hunk`, which the installed gitsigns (`d4854fa`) marks DEPRECATED in favour of `stage_hunk` on a staged hunk, which now toggles. Not yet broken; will break when upstream removes it. Read from source, not run.

- **mkdnflow's default `<leader>f` and `<leader>p` may shadow format and paste in Markdown buffers.** mkdnflow runs with `opts = {}`, so its defaults apply: `<leader>f` folds a section and `<leader>p` creates a link from the clipboard. If those are buffer-local they take precedence over conform's `<leader>f` and the clipboard `<leader>p` in Markdown. **Not measured** — from mkdnflow's defaults only; check `:verbose nmap <leader>f` in a `.md` buffer before changing anything.
