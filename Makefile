# Provision a host for this Neovim configuration (Ubuntu/Debian, x86_64).
#
#   make            list targets (installs nothing)
#   make install    base toolchain + plugins + treesitter parsers
#   make doctor     report what is installed, what is missing, what shadows nvim
#   make outdated   report pins and plugins with newer releases (changes nothing)
#   make update     bump pins within their version line and update plugins
#
# Every target is idempotent, so re-running after a failure resumes where it
# stopped. Any failing command stops the run and make names the failed target.
#
# Two kinds of pin (design D4, D13):
#   - Release binaries (Neovim, tree-sitter, Node, lazygit, lua-language-server,
#     stylua, yamlfmt, yaml-language-server, ansible-language-server,
#     netcoredbg) are pinned in mise/<group>.toml and installed by mise.
#     To bump one, run make update (or edit that file), then re-run its target.
#   - Tools mise cannot fetch (mise itself, Roslyn, win32yank, the .NET SDK
#     channels, the dotnet tools) are pinned below. Override on the command
#     line, e.g. make dotnet ROSLYN_VERSION=5.4.0-2.26179.14
#   - The Ansible image is pinned in docker/ansible/image, which lua/config/lsp.lua
#     reads too, so the tag is written in one place only.
# The docs (getting-started.adoc, languages/setup.adoc) state both kinds and
# must match them.

# ── Pins for tools mise does not install ─────────────────────────────────────
MISE_VERSION     ?= 2026.11.14
ROSLYN_VERSION   ?= 5.4.0-2.26179.14
WIN32YANK_VERSION ?= 0.1.1
DOTNET_CHANNELS  ?= 11.0 10.0
# csharprepl stays at 0.9.2: 0.9.3 and 0.9.4 ship a tools/any/any/ layout that
# SDK 10.0.115 and 10.0.404 reject ("DotnetToolSettings.xml was not found").
DOTNET_TOOLS     ?= fsautocomplete@0.87.0 fantomas@8.1.3 csharprepl@0.9.2 csharpier@1.4.2 easydotnet@3.4.38

# ── Minimums (what verify accepts; mise/*.toml holds what gets installed) ────
NVIM_MIN := 0.12.0
TS_MIN   := 0.26.1
NODE_MIN := 18.0.0

# ── Shell ─────────────────────────────────────────────────────────────────────
SHELL := bash
.SHELLFLAGS := -euo pipefail -c
.ONESHELL:
.NOTPARALLEL:
.DEFAULT_GOAL := help
MAKEFLAGS += --no-print-directory

LIB := $(CURDIR)/scripts/provision.sh
BIN := $(HOME)/.local/bin
MISE_DATA := $(or $(MISE_DATA_DIR),$(HOME)/.local/share/mise)
SHIMS := $(MISE_DATA)/shims
MISE_CONF_D := $(or $(XDG_CONFIG_HOME),$(HOME)/.config)/mise/conf.d
export SHIMS BIN MISE_CONF_D

# doctor reports the PATH you actually have; recipes get the mise shims,
# ~/.local/bin and the per-language tool dirs prepended so later steps find
# what earlier ones installed. Shims come first so mise's pins win.
ORIG_PATH := $(PATH)
export ORIG_PATH
export PATH := $(SHIMS):$(BIN):$(HOME)/.dotnet:$(HOME)/.dotnet/tools:$(HOME)/.ghcup/bin:$(PATH)
export DOTNET_ROOT ?= $(HOME)/.dotnet

GH := https://github.com
ANSIBLE_IMAGE := $(strip $(file <$(CURDIR)/docker/ansible/image))
TEST_IMAGE ?= ubuntu:24.04

# Variables substituted into the help text's target descriptions.
HELP_VARS := NVIM_MIN TS_MIN NODE_MIN MISE_VERSION DOTNET_CHANNELS WIN32YANK_VERSION TEST_IMAGE TEST_TARGETS

.PHONY: help install preflight apt mise neovim tree-sitter node base-active config plugins parsers \
        shadow-check doctor outdated update lazygit lua yaml ansible dotnet haskell docker lisp wsl ai test-fresh

help: ## List targets (this message)
	@printf 'Usage: make <target> [VAR=value ...]\n\n'
	grep -E '^[a-z][a-z-]*:.*## ' $(firstword $(MAKEFILE_LIST)) \
	  | awk -F':.*## ' '{ printf "  %-13s %s\n", $$1, $$2 }' \
	  | sed $(foreach v,$(HELP_VARS),-e 's|$$($(v))|$($(v))|g')
	printf '\nBase steps run by install, in order: preflight apt mise neovim tree-sitter node base-active config plugins parsers shadow-check\n'
	printf 'Pins: mise/*.toml for release binaries; MISE_VERSION=%s ROSLYN_VERSION=%s WIN32YANK_VERSION=%s\n' \
	  '$(MISE_VERSION)' '$(ROSLYN_VERSION)' '$(WIN32YANK_VERSION)'

# ── Base toolchain ────────────────────────────────────────────────────────────

install: preflight apt mise neovim tree-sitter node base-active config plugins parsers shadow-check ## Install the base toolchain, plugins and treesitter parsers
	@. $(LIB)
	step "make install complete"
	path_hint
	ok "start nvim; run :checkhealth to review optional features"

preflight:
	@. $(LIB)
	refuse_root
	require_x86_64
	require_apt
	mkdir -p $(BIN)

apt: ## Install the apt base packages (uses sudo)
	@. $(LIB)
	refuse_root
	step "apt base packages"
	apt_ensure build-essential ca-certificates git curl unzip lua5.1 luarocks ripgrep fzf wl-clipboard

mise: ## Install mise $(MISE_VERSION) into ~/.local/bin (installs the pinned tools below)
	@. $(LIB)
	refuse_root
	step "mise $(MISE_VERSION)"
	if have mise && [ "$$(ver_of mise)" = "$(MISE_VERSION)" ]; then ok "mise $(MISE_VERSION) already installed ($$(command -v mise)) — skipping"; exit 0; fi
	require_x86_64
	mktmp
	fetch $(GH)/jdx/mise/releases/download/v$(MISE_VERSION)/mise-v$(MISE_VERSION)-linux-x64 "$$TMP/mise"
	chmod 755 "$$TMP/mise"
	v=$$(ver_of "$$TMP/mise")
	[ "$$v" = "$(MISE_VERSION)" ] || die "downloaded mise reports '$$v', expected $(MISE_VERSION)"
	mkdir -p $(BIN)
	install -m 755 "$$TMP/mise" $(BIN)/mise
	verify_tool mise $(MISE_VERSION) $(BIN)/mise

neovim: mise ## Install Neovim at the mise/base.toml pin (needs >= $(NVIM_MIN))
	@. $(LIB)
	refuse_root
	mise_install base neovim
	mise_verify base neovim nvim $(NVIM_MIN)

tree-sitter: mise ## Install the tree-sitter CLI at the mise/base.toml pin (needs >= $(TS_MIN))
	@. $(LIB)
	refuse_root
	mise_install base tree-sitter
	mise_verify base tree-sitter tree-sitter $(TS_MIN)

node: mise ## Install Node.js at the mise/base.toml pin (needs >= $(NODE_MIN))
	@. $(LIB)
	refuse_root
	mise_install base node
	mise_verify base node node $(NODE_MIN)

base-active: # (internal) the base pins are active: each tool resolves through the shims
	@. $(LIB)
	step "base toolchain through the mise shims"
	verify_tool nvim $(NVIM_MIN) $(SHIMS)/nvim
	verify_tool tree-sitter $(TS_MIN) $(SHIMS)/tree-sitter
	verify_tool node $(NODE_MIN) $(SHIMS)/node
	verify_tool npm 1.0.0 $(SHIMS)/npm

config: ## Check this checkout is the config nvim loads
	@. $(LIB)
	step "config location"
	require_config_here $(CURDIR)
	ok "nvim loads $(CURDIR)"

plugins: config ## Install plugins at their lazy-lock.json versions (headless Lazy! restore)
	@. $(LIB)
	refuse_root
	step "plugins (Lazy! restore)"
	have nvim || die "nvim not found — run make neovim first"
	have npm || warn "npm not found — plugin build steps that need it (bracey.vim) will fail; run make node"
	mktmp
	cp lazy-lock.json "$$TMP/lazy-lock.before"
	rc=0
	# lazy does not record failed build processes as errors when headless;
	# the shim does, so the checks below can see them.
	shim=(--cmd "luafile $(CURDIR)/scripts/lazy-headless-errors.lua")
	# Restore fetches every plugin; skip it when all are already at their pins.
	# On a fresh machine lazy installs everything during this startup, so its
	# output streams here. Exit 2 = a plugin task (e.g. a build) failed then.
	sat=0
	nvim --headless "$${shim[@]}" "+luafile $(CURDIR)/scripts/lazy-lock-satisfied.lua" || sat=$$?
	echo
	[ "$$sat" -ne 2 ] || die "plugin install incomplete (see above)"
	if [ "$$sat" -eq 0 ]; then
	  ok "every plugin at its lockfile commit"
	else
	  nvim --headless "$${shim[@]}" "+Lazy! restore" "+luafile $(CURDIR)/scripts/lazy-restore-check.lua" +qa || rc=$$?
	  echo
	fi
	if ! cmp -s "$$TMP/lazy-lock.before" lazy-lock.json; then
	  diff -u "$$TMP/lazy-lock.before" lazy-lock.json >&2 || true
	  die "lazy-lock.json changed during restore (diff above)"
	fi
	[ "$$rc" -eq 0 ] || die "plugin install incomplete (see above)"
	ok "all plugins installed at lockfile versions"

parsers: config ## Build the treesitter parsers (blocks until done)
	@. $(LIB)
	refuse_root
	step "treesitter parsers"
	have nvim || die "nvim not found — run make neovim first"
	have tree-sitter || warn "tree-sitter CLI not found — parser builds will fail; run make tree-sitter"
	have cc || warn "no C compiler — parser builds will fail; run make apt"
	nvim --headless \
	  "+lua local want = require('config.treesitter_parsers') require('nvim-treesitter').install(want):wait(600000) local have = require('nvim-treesitter').get_installed() local miss = vim.tbl_filter(function(p) return not vim.tbl_contains(have, p) end, want) if #miss > 0 then io.stderr:write('parsers missing after install: ' .. table.concat(miss, ' ') .. '\n') vim.cmd('cquit 1') end print(#want .. ' parsers installed')" \
	  +qa
	echo
	ok "parsers built"

shadow-check: ## Warn about other Neovim installs and tools that bypass mise's pins (never removes anything)
	@. $(LIB)
	mise_shadow_check
	shadow_check

# ── Reporting ─────────────────────────────────────────────────────────────────

doctor: ## Report installed tools, versions, PATH and shadowing installs (changes nothing)
	@. $(LIB)
	report() { # report NAME MIN TARGET [CMD]
	  local n=$$1 min=$$2 t=$$3 c=$${4:-$$1} v
	  if have "$$c"; then
	    v=$$(ver_of "$$c")
	    if [ "$$min" = 0 ] || version_ge "$$v" "$$min"; then printf '  %s✓%s %-38s %-12s %s\n' "$$_c_ok" "$$_c_off" "$$n" "$${v:-?}" "$$(command -v "$$c")"
	    else printf '  %s!%s %-38s %-12s below %s — make %s\n' "$$_c_warn" "$$_c_off" "$$n" "$${v:-?}" "$$min" "$$t"; fi
	  else printf '  %s✗%s %-38s %-12s make %s\n' "$$_c_err" "$$_c_off" "$$n" "missing" "$$t"; fi
	}
	step "Base (make install)"
	report mise 0 mise
	report nvim $(NVIM_MIN) neovim
	report tree-sitter $(TS_MIN) tree-sitter
	report "cc (build-essential)" 0 apt cc
	for c in git curl unzip lua5.1 luarocks rg fzf; do report $$c 0 apt; done
	report node $(NODE_MIN) node
	report npm 0 node
	if [ -d "$${XDG_DATA_HOME:-$$HOME/.local/share}/nvim/lazy/lazy.nvim" ]; then ok "lazy.nvim bootstrapped"; else printf '  ✗ plugins not installed — make plugins\n'; fi
	step "Optional (make <target>)"
	report lazygit 0 lazygit
	report lua-language-server 0 lua
	report stylua 0 lua
	report yaml-language-server 0 yaml
	report yamlfmt 0 yaml
	report ansible-language-server 0 ansible
	if have docker && docker image inspect $(ANSIBLE_IMAGE) >/dev/null 2>&1; then printf '  %s✓%s %-38s %-12s %s\n' "$$_c_ok" "$$_c_off" "Ansible image" "present" "$(ANSIBLE_IMAGE)"
	else printf '  %s✗%s %-38s %-12s make ansible\n' "$$_c_err" "$$_c_off" "Ansible image $(ANSIBLE_IMAGE)" "missing"; fi
	report dotnet 0 dotnet
	report fsautocomplete 0 dotnet
	report Microsoft.CodeAnalysis.LanguageServer 0 dotnet
	report netcoredbg 0 dotnet
	report ghcup 0 haskell
	report haskell-language-server-wrapper 0 haskell
	report docker 0 docker
	report mit-scheme 0 lisp
	for c in clojure fennel janet; do report $$c 0 "lisp (check-only)"; done
	report claude 0 "ai (check-only)"
	if is_wsl; then report win32yank.exe 0 wsl; report wslview 0 "wsl (optional)"; fi
	step "PATH"
	path_hint
	mise_shadow_check
	shadow_check
	step "mise pin files (active = copied into $(MISE_CONF_D))"
	mise_pins_drift

outdated: ## Report pins in mise/*.toml and plugins with newer releases (changes nothing)
	@. $(LIB)
	step "mise pins (mise/*.toml against mise latest)"
	pins_check report
	step "plugins (lazy-lock.json against each plugin's remote)"
	have nvim || { warn "nvim not found — run make neovim to check plugins"; exit 0; }
	( require_config_here $(CURDIR) ) || { warn "plugins not checked"; exit 0; }
	mktmp
	nvim --headless "+luafile $(CURDIR)/scripts/lazy-outdated.lua" </dev/null >"$$TMP/pending" || warn "plugin check exited $$?"
	if [ -s "$$TMP/pending" ]; then
	  printf '    %-28s %-9s %s\n' plugin locked newest
	  while read -r name from to; do printf '    %-28s %-9s %s\n' "$$name" "$$from" "$$to"; done <"$$TMP/pending"
	  printf '    apply with: make update ONLY=plugins\n'
	else
	  ok "every plugin is at its newest commit"
	fi

# ── Updating pins ─────────────────────────────────────────────────────────────

ONLY ?=
TOOL ?=

update: ## Bump in-line pins in mise/*.toml and update plugins; review, install, commit (ONLY=mise|plugins, TOOL=<name>)
	@. $(LIB)
	refuse_root
	case "$(ONLY)" in "" | mise | plugins) ;; *) die "ONLY must be mise or plugins, not '$(ONLY)'" ;; esac
	[ -z "$(TOOL)" ] || [ "$(ONLY)" != plugins ] || die "TOOL= names a mise pin; it cannot be combined with ONLY=plugins"
	if [ "$(ONLY)" != plugins ]; then
	  if [ -n "$(TOOL)" ]; then step "mise pin $(TOOL) to its newest release"; else step "mise pins: bumps within each pin's version line"; fi
	  pins_check update "$(TOOL)"
	fi
	if [ "$(ONLY)" = mise ] || [ -n "$(TOOL)" ]; then exit 0; fi
	step "plugins (headless Lazy! update)"
	have nvim || die "nvim not found — run make neovim first"
	require_config_here $(CURDIR)
	mktmp
	cp lazy-lock.json "$$TMP/lazy-lock.before"
	rc=0
	nvim --headless --cmd "luafile $(CURDIR)/scripts/lazy-headless-errors.lua" \
	  "+Lazy! update" "+luafile $(CURDIR)/scripts/lazy-restore-check.lua" +qa </dev/null >"$$TMP/log" 2>&1 || rc=$$?
	if [ "$$rc" -ne 0 ]; then
	  cat "$$TMP/log" >&2
	  cmp -s "$$TMP/lazy-lock.before" lazy-lock.json || warn "lazy-lock.json was rewritten before the failure; to go back: git checkout lazy-lock.json && make plugins"
	  die "plugin update failed: $$(grep -hE '^(not installed|task failed)' "$$TMP/log" | paste -sd' ' || true)"
	fi
	if cmp -s "$$TMP/lazy-lock.before" lazy-lock.json; then ok "every plugin was already at its newest commit"; exit 0; fi
	git --no-pager diff --stat -- lazy-lock.json
	join <(lock_commits "$$TMP/lazy-lock.before" | sort) <(lock_commits lazy-lock.json | sort) \
	  | awk '$$2 != $$3 { printf "    %-28s %s -> %s\n", $$1, substr($$2, 1, 7), substr($$3, 1, 7) }'
	printf '    installed at the new commits; to go back: git checkout lazy-lock.json && make plugins\n'

# ── Opt-in feature targets ────────────────────────────────────────────────────

lazygit: mise ## Install lazygit at the mise/lazygit.toml pin (LazyGit float)
	@. $(LIB)
	refuse_root
	mise_install lazygit lazygit
	mise_verify lazygit lazygit lazygit 0
	verify_tool lazygit 0 $(SHIMS)/lazygit

lua: mise ## Install lua-language-server and stylua at the mise/lua.toml pins
	@. $(LIB)
	refuse_root
	mise_install lua lua-language-server stylua
	mise_verify lua lua-language-server lua-language-server 0
	mise_verify lua stylua stylua 0
	verify_tool lua-language-server 0 $(SHIMS)/lua-language-server
	verify_tool stylua 0 $(SHIMS)/stylua

yaml: mise ## Install yaml-language-server and yamlfmt at the mise/yaml.toml pins
	@. $(LIB)
	refuse_root
	# yaml-language-server is a Node script; it needs the active mise/base.toml
	# Node, which only `make install` activates. Without it the node shim prints
	# an error naming the Node pin, and the version checks below read that as a
	# version and pass.
	"$(SHIMS)/node" --version >/dev/null 2>&1 || die "the Node pinned in mise/base.toml is not active - run make install first"
	mise_install yaml yamlfmt npm:yaml-language-server
	mise_verify yaml yamlfmt yamlfmt 0
	mise_verify yaml npm:yaml-language-server yaml-language-server 0
	verify_tool yamlfmt 0 $(SHIMS)/yamlfmt
	verify_tool yaml-language-server 0 $(SHIMS)/yaml-language-server

ansible: mise ## Install ansible-language-server at the mise/ansible.toml pin and pull the Ansible image
	@. $(LIB)
	refuse_root
	# The server is a Node script, like yaml-language-server: it needs the
	# active mise/base.toml Node, which only `make install` activates.
	"$(SHIMS)/node" --version >/dev/null 2>&1 || die "the Node pinned in mise/base.toml is not active - run make install first"
	# Ansible and ansible-lint run in the image, never on the host, so Docker
	# is required before anything is installed.
	have docker || die "docker not found - Ansible runs in a container; run make docker for what to install"
	docker info >/dev/null 2>&1 || die "cannot talk to the Docker daemon - run make docker for the details"
	mise_install ansible npm:@ansible/ansible-language-server
	mise_verify ansible npm:@ansible/ansible-language-server ansible-language-server 0
	verify_tool ansible-language-server 0 $(SHIMS)/ansible-language-server
	step "Ansible image $(ANSIBLE_IMAGE) (pinned in docker/ansible/image)"
	if docker image inspect $(ANSIBLE_IMAGE) >/dev/null 2>&1; then ok "already present - skipping"
	else docker pull $(ANSIBLE_IMAGE); fi
	docker image inspect $(ANSIBLE_IMAGE) >/dev/null 2>&1 || die "$(ANSIBLE_IMAGE) not present after pull"
	ok "$(ANSIBLE_IMAGE) present"

dotnet: mise ## Install .NET SDK channels ($(DOTNET_CHANNELS)), dotnet tools, Roslyn LSP and netcoredbg
	@. $(LIB)
	refuse_root
	require_x86_64
	apt_ensure unzip
	mktmp
	step ".NET SDKs into ~/.dotnet"
	for ch in $(DOTNET_CHANNELS); do
	  if have dotnet && dotnet --list-sdks 2>/dev/null | grep -q "^$${ch%.0}\."; then ok "SDK $$ch already installed"; continue; fi
	  [ -s "$$TMP/dotnet-install.sh" ] || fetch https://dot.net/v1/dotnet-install.sh "$$TMP/dotnet-install.sh"
	  bash "$$TMP/dotnet-install.sh" --channel "$$ch" --install-dir $(HOME)/.dotnet
	done
	verify_tool dotnet 0
	step "dotnet tools"
	installed=$$(dotnet tool list -g | awk 'NR>2 {print tolower($$1), $$2}')
	for spec in $(DOTNET_TOOLS); do
	  t=$${spec%@*} v=$${spec#*@}
	  have_v=$$(awk -v t="$$t" '$$1 == t {print $$2}' <<<"$$installed")
	  if [ -z "$$have_v" ]; then dotnet tool install -g "$$t" --version "$$v"
	  elif [ "$$have_v" = "$$v" ]; then ok "$$t $$v already installed"
	  else warn "$$t $$have_v installed, pin is $$v — left as is; to converge: dotnet tool update -g $$t --version $$v"; fi
	done
	step "Roslyn language server $(ROSLYN_VERSION)"
	if have Microsoft.CodeAnalysis.LanguageServer; then ok "already installed — skipping"
	else
	  pkg=microsoft.codeanalysis.languageserver.linux-x64
	  feed=https://pkgs.dev.azure.com/azure-public/vside/_packaging/vs-impl/nuget/v3/flat2/$$pkg
	  fetch "$$feed/$(ROSLYN_VERSION)/$$pkg.$(ROSLYN_VERSION).nupkg" "$$TMP/roslyn.nupkg"
	  rm -rf $(HOME)/.local/share/roslyn && mkdir -p $(HOME)/.local/share/roslyn
	  unzip -o -q "$$TMP/roslyn.nupkg" -d $(HOME)/.local/share/roslyn
	  exe=$(HOME)/.local/share/roslyn/content/LanguageServer/linux-x64/Microsoft.CodeAnalysis.LanguageServer
	  chmod 755 "$$exe"
	  printf '#!/bin/sh\nexec "%s" "$$@"\n' "$$exe" > $(BIN)/Microsoft.CodeAnalysis.LanguageServer
	  chmod 755 $(BIN)/Microsoft.CodeAnalysis.LanguageServer
	  verify_tool Microsoft.CodeAnalysis.LanguageServer 0
	fi
	mise_install dotnet github:Samsung/netcoredbg
	mise_verify dotnet github:Samsung/netcoredbg netcoredbg 0
	verify_tool netcoredbg 0 $(SHIMS)/netcoredbg
	case ":$$ORIG_PATH:" in *":$(HOME)/.dotnet/tools:"*) ;; *)
	  warn "~/.dotnet and ~/.dotnet/tools are not on your shell's PATH — add to ~/.zshenv (or ~/.profile):"
	  printf '    export DOTNET_ROOT="$$HOME/.dotnet"\n    export PATH="$$HOME/.dotnet:$$HOME/.dotnet/tools:$$PATH"\n' ;;
	esac

haskell: ## Install ghcup, GHC, cabal and haskell-language-server
	@. $(LIB)
	refuse_root
	require_x86_64
	step "Haskell toolchain via ghcup"
	if have ghcup && have haskell-language-server-wrapper; then ok "ghcup and HLS already installed — skipping"; exit 0; fi
	apt_ensure build-essential curl libffi-dev libgmp-dev libncurses-dev pkg-config
	mktmp
	fetch https://get-ghcup.haskell.org "$$TMP/ghcup.sh"
	BOOTSTRAP_HASKELL_NONINTERACTIVE=1 BOOTSTRAP_HASKELL_INSTALL_HLS=1 sh "$$TMP/ghcup.sh"
	verify_tool ghcup 0
	verify_tool haskell-language-server-wrapper 0
	case ":$$ORIG_PATH:" in *":$(HOME)/.ghcup/bin:"*) ;; *)
	  warn "~/.ghcup/bin is not on your shell's PATH — add: export PATH=\"\$$HOME/.ghcup/bin:\$$PATH\"" ;;
	esac
	printf '    haskell-debug-adapter is not installed here (slow cabal build) — see docs/modules/ROOT/pages/languages/setup.adoc#haskell\n'

docker: ## Check Docker + Compose v2 (check-only — install Docker per the docs)
	@. $(LIB)
	step "docker"
	link=docs/modules/ROOT/pages/getting-started.adoc#docker
	have docker || die "docker not found — install Docker Engine (or Docker Desktop on WSL) per $$link"
	docker compose version >/dev/null 2>&1 || die "docker compose v2 not available — see $$link"
	docker info >/dev/null 2>&1 || die "cannot talk to the Docker daemon — is it running, and are you in the docker group? see $$link"
	ok "docker $$(ver_of docker), compose $$(docker compose version --short)"

lisp: docker ## Build the lisp-swank images and install MIT Scheme; check Clojure/Fennel/Janet
	@. $(LIB)
	refuse_root
	step "lisp-swank images"
	docker compose -f $(CURDIR)/docker/lisp-swank/docker-compose.yml build
	ok "lisp-swank images built"
	step "MIT Scheme"
	apt_ensure mit-scheme
	step "check-only: Clojure, Fennel, Janet"
	for c in clojure fennel janet; do
	  if have $$c; then ok "$$c found"; else warn "$$c not found — see docs/modules/ROOT/pages/languages/setup.adoc#lisp"; fi
	done

wsl: ## WSL only: install win32yank $(WIN32YANK_VERSION), and wslu (wslview) where the release packages it
	@. $(LIB)
	refuse_root
	step "WSL integration"
	if ! is_wsl; then ok "not running under WSL — nothing to do"; exit 0; fi
	apt_ensure unzip
	# wslu is optional (open_url falls back to PowerShell) and absent from some
	# releases, e.g. Ubuntu 26.04; win32yank is the only clipboard bridge.
	if ! dpkg-query -W -f='$${Status}' wslu 2>/dev/null | grep -q '^install ok installed$$'; then sudo apt-get update -qq; fi
	if apt-cache show wslu >/dev/null 2>&1; then apt_ensure wslu
	else warn "wslu is not packaged for this release — skipping wslview; open_url falls back to PowerShell"; fi
	if have win32yank.exe; then ok "win32yank.exe already installed — skipping"; exit 0; fi
	mktmp
	fetch $(GH)/equalsraf/win32yank/releases/download/v$(WIN32YANK_VERSION)/win32yank-x64.zip "$$TMP/w.zip"
	unzip -q "$$TMP/w.zip" win32yank.exe -d "$$TMP"
	install -m 755 "$$TMP/win32yank.exe" $(BIN)/win32yank.exe
	have win32yank.exe || die "win32yank.exe does not resolve on PATH"
	ok "win32yank.exe ($(BIN)/win32yank.exe)"

ai: ## Check the AI agent CLI for this machine (check-only — account-bound)
	@. $(LIB)
	step "AI agent CLI ($${NVIM_AI_AGENT:-claude})"
	if [ "$${NVIM_AI_AGENT:-claude}" = copilot ]; then
	  if have copilot; then ok "copilot $$(ver_of copilot)"; else warn "copilot not found — npm install -g @github/copilot (Node 22+), see getting-started.adoc#copilot-cli"; fi
	fi
	if have claude; then ok "claude $$(ver_of claude)"; else warn "claude not found — install Claude Code: https://docs.claude.com/en/docs/claude-code/overview (getting-started.adoc#claude-cli)"; fi

# ── Testing ───────────────────────────────────────────────────────────────────

TEST_TARGETS ?= install
# Only the Makefile's own pins travel as arguments; the mise pins travel in mise/.
PIN_VARS := MISE_VERSION ROSLYN_VERSION WIN32YANK_VERSION
PIN_ARGS := $(foreach v,$(PIN_VARS),$(v)=$($(v))) DOTNET_CHANNELS=\"$(DOTNET_CHANNELS)\" DOTNET_TOOLS=\"$(DOTNET_TOOLS)\"

test-fresh: ## Run make $(TEST_TARGETS) from this working tree in a throwaway $(TEST_IMAGE) container
	@. $(LIB)
	have docker || die "docker is required for test-fresh"
	step "make $(TEST_TARGETS) in a fresh $(TEST_IMAGE) container (several minutes)"
	docker run --rm -e DEBIAN_FRONTEND=noninteractive -e TZ=Etc/UTC \
	  -v "$(CURDIR):/src:ro" $(TEST_IMAGE) bash -euo pipefail -c '
	    apt-get update -qq
	    apt-get install -y -qq sudo git make ca-certificates >/dev/null
	    echo "ubuntu ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/ubuntu
	    su - ubuntu -c "mkdir -p ~/.config && cp -r /src ~/.config/nvim && cd ~/.config/nvim && make $(TEST_TARGETS) $(PIN_ARGS)"
	    echo; echo "==> re-run: make install must change nothing"
	    su - ubuntu -c "cd ~/.config/nvim && make install $(PIN_ARGS)" | tee /tmp/rerun.log
	    if grep -E "✓ installed: |mise ✓ |Downloading|Compiling parser|Running task" /tmp/rerun.log; then echo "re-run was not a no-op" >&2; exit 1; fi
	  '
	ok "fresh make $(TEST_TARGETS) succeeded"
