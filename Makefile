# Provision a host for this Neovim configuration (Ubuntu/Debian, x86_64).
#
#   make            list targets (installs nothing)
#   make install    base toolchain + plugins + treesitter parsers
#   make doctor     report what is installed, what is missing, what shadows nvim
#
# Every target is idempotent: a tool already present at a sufficient version is
# left alone, so re-running after a failure resumes where it stopped. Any
# failing command stops the run and make names the failed target.
#
# Version pins live here and are the source of truth for the docs
# (docs/modules/ROOT/pages/getting-started.adoc, languages/setup.adoc).
# Override any of them on the command line: make tree-sitter TS_VERSION=0.27.2

# ── Pins (what gets installed) ────────────────────────────────────────────────
NVIM_VERSION     ?= v0.12.6
TS_VERSION       ?= 0.27.1
NVM_VERSION      ?= 0.40.8
LAZYGIT_VERSION  ?= 0.65.1
LUALS_VERSION    ?= 3.18.2
STYLUA_VERSION   ?= 2.6.0
NETCOREDBG_VERSION ?= 3.2.0-1092
ROSLYN_VERSION   ?= 5.4.0-2.26179.14
WIN32YANK_VERSION ?= 0.1.1
DOTNET_CHANNELS  ?= 10.0 8.0

# ── Minimums (what gets accepted if already installed) ───────────────────────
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

# doctor reports the PATH you actually have; recipes get ~/.local/bin (and the
# per-language tool dirs) prepended so later steps find what earlier ones put there.
ORIG_PATH := $(PATH)
export ORIG_PATH
export PATH := $(BIN):$(HOME)/.dotnet:$(HOME)/.dotnet/tools:$(HOME)/.ghcup/bin:$(PATH)
export DOTNET_ROOT ?= $(HOME)/.dotnet

GH := https://github.com
TEST_IMAGE ?= ubuntu:24.04

# Variables substituted into the help text's target descriptions.
HELP_VARS := NVIM_VERSION NVIM_MIN TS_VERSION TS_MIN NVM_VERSION NODE_MIN LAZYGIT_VERSION \
             LUALS_VERSION STYLUA_VERSION DOTNET_CHANNELS WIN32YANK_VERSION TEST_IMAGE TEST_TARGETS

.PHONY: help install preflight apt neovim tree-sitter node config plugins parsers \
        shadow-check doctor lazygit lua dotnet haskell docker lisp wsl ai test-fresh

help: ## List targets (this message)
	@printf 'Usage: make <target> [VAR=value ...]\n\n'
	grep -E '^[a-z][a-z-]*:.*## ' $(firstword $(MAKEFILE_LIST)) \
	  | awk -F':.*## ' '{ printf "  %-13s %s\n", $$1, $$2 }' \
	  | sed $(foreach v,$(HELP_VARS),-e 's|$$($(v))|$($(v))|g')
	printf '\nBase steps run by install, in order: preflight apt neovim tree-sitter node config plugins parsers shadow-check\n'
	printf 'Pins: NVIM_VERSION=%s TS_VERSION=%s NVM_VERSION=%s LAZYGIT_VERSION=%s\n' \
	  '$(NVIM_VERSION)' '$(TS_VERSION)' '$(NVM_VERSION)' '$(LAZYGIT_VERSION)'

# ── Base toolchain ────────────────────────────────────────────────────────────

install: preflight apt neovim tree-sitter node config plugins parsers shadow-check ## Install the base toolchain, plugins and treesitter parsers
	@. $(LIB)
	step "make install complete"
	case ":$$ORIG_PATH:" in *":$(BIN):"*) ;; *) warn "$(BIN) is not on your shell's PATH — add to your rc file: export PATH=\"\$$HOME/.local/bin:\$$PATH\"" ;; esac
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

neovim: ## Install Neovim $(NVIM_VERSION) into ~/.local (skips if >= $(NVIM_MIN) is on PATH)
	@. $(LIB)
	refuse_root
	step "neovim (>= $(NVIM_MIN))"
	skip_if_ok nvim $(NVIM_MIN)
	require_x86_64
	mktmp
	fetch $(GH)/neovim/neovim/releases/download/$(NVIM_VERSION)/nvim-linux-x86_64.tar.gz "$$TMP/nvim.tar.gz"
	tar -xzf "$$TMP/nvim.tar.gz" -C "$$TMP"
	v=$$(ver_of "$$TMP/nvim-linux-x86_64/bin/nvim")
	version_ge "$$v" $(NVIM_MIN) || die "downloaded nvim reports '$$v', need >= $(NVIM_MIN)"
	mkdir -p $(HOME)/.local $(BIN)
	if [ -d $(HOME)/.local/nvim-linux-x86_64 ]; then mv $(HOME)/.local/nvim-linux-x86_64 "$$TMP/old"; fi
	mv "$$TMP/nvim-linux-x86_64" $(HOME)/.local/
	ln -sfn $(HOME)/.local/nvim-linux-x86_64/bin/nvim $(BIN)/nvim
	verify_tool nvim $(NVIM_MIN) $(BIN)/nvim

tree-sitter: ## Install the tree-sitter CLI $(TS_VERSION) (skips if >= $(TS_MIN))
	@. $(LIB)
	refuse_root
	step "tree-sitter CLI (>= $(TS_MIN))"
	skip_if_ok tree-sitter $(TS_MIN)
	require_x86_64
	mktmp
	fetch $(GH)/tree-sitter/tree-sitter/releases/download/v$(TS_VERSION)/tree-sitter-linux-x64.gz "$$TMP/tree-sitter.gz"
	gunzip "$$TMP/tree-sitter.gz"
	chmod 755 "$$TMP/tree-sitter"
	v=$$(ver_of "$$TMP/tree-sitter")
	version_ge "$$v" $(TS_MIN) || die "downloaded tree-sitter reports '$$v', need >= $(TS_MIN)"
	mkdir -p $(BIN)
	install -m 755 "$$TMP/tree-sitter" $(BIN)/tree-sitter
	verify_tool tree-sitter $(TS_MIN) $(BIN)/tree-sitter

node: ## Install Node.js LTS via nvm $(NVM_VERSION) (skips if node >= $(NODE_MIN))
	@. $(LIB)
	refuse_root
	step "node (>= $(NODE_MIN)) via nvm"
	load_nvm
	skip_if_ok node $(NODE_MIN)
	if [ ! -s "$$NVM_DIR/nvm.sh" ]; then
	  mktmp
	  fetch https://raw.githubusercontent.com/nvm-sh/nvm/v$(NVM_VERSION)/install.sh "$$TMP/nvm-install.sh"
	  bash "$$TMP/nvm-install.sh"
	  load_nvm
	fi
	set +u
	nvm install --lts
	nvm alias default 'lts/*'
	set -u
	verify_tool node $(NODE_MIN)
	verify_tool npm 1.0.0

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
	load_nvm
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

shadow-check: ## Warn about other Neovim installs (never removes anything)
	@. $(LIB)
	shadow_check

# ── Reporting ─────────────────────────────────────────────────────────────────

doctor: ## Report installed tools, versions, PATH and shadowing installs (changes nothing)
	@. $(LIB)
	load_nvm
	report() { # report NAME MIN TARGET [CMD]
	  local n=$$1 min=$$2 t=$$3 c=$${4:-$$1} v
	  if have "$$c"; then
	    v=$$(ver_of "$$c")
	    if [ "$$min" = 0 ] || version_ge "$$v" "$$min"; then printf '  %s✓%s %-38s %-12s %s\n' "$$_c_ok" "$$_c_off" "$$n" "$${v:-?}" "$$(command -v "$$c")"
	    else printf '  %s!%s %-38s %-12s below %s — make %s\n' "$$_c_warn" "$$_c_off" "$$n" "$${v:-?}" "$$min" "$$t"; fi
	  else printf '  %s✗%s %-38s %-12s make %s\n' "$$_c_err" "$$_c_off" "$$n" "missing" "$$t"; fi
	}
	step "Base (make install)"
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
	if is_wsl; then report win32yank.exe 0 wsl; report wslview 0 wsl; fi
	step "PATH"
	case ":$$ORIG_PATH:" in
	  *":$(BIN):"*) ok "$(BIN) is on PATH" ;;
	  *) warn "$(BIN) is not on PATH — add to your shell rc file: export PATH=\"\$$HOME/.local/bin:\$$PATH\"" ;;
	esac
	shadow_check

# ── Opt-in feature targets ────────────────────────────────────────────────────

lazygit: ## Install lazygit $(LAZYGIT_VERSION) (LazyGit float)
	@. $(LIB)
	refuse_root
	step "lazygit"
	skip_if_ok lazygit 0
	require_x86_64
	mktmp
	fetch $(GH)/jesseduffield/lazygit/releases/download/v$(LAZYGIT_VERSION)/lazygit_$(LAZYGIT_VERSION)_linux_x86_64.tar.gz "$$TMP/lg.tgz"
	tar -xzf "$$TMP/lg.tgz" -C "$$TMP" lazygit
	"$$TMP/lazygit" --version >/dev/null
	install -m 755 "$$TMP/lazygit" $(BIN)/lazygit
	verify_tool lazygit 0 $(BIN)/lazygit

lua: ## Install lua-language-server $(LUALS_VERSION) and stylua $(STYLUA_VERSION)
	@. $(LIB)
	refuse_root
	require_x86_64
	apt_ensure unzip
	step "lua-language-server"
	if have lua-language-server; then ok "lua-language-server $$(ver_of lua-language-server) already installed — skipping"
	else
	  mktmp
	  fetch $(GH)/LuaLS/lua-language-server/releases/download/$(LUALS_VERSION)/lua-language-server-$(LUALS_VERSION)-linux-x64.tar.gz "$$TMP/luals.tgz"
	  mkdir -p "$$TMP/luals" && tar -xzf "$$TMP/luals.tgz" -C "$$TMP/luals"
	  "$$TMP/luals/bin/lua-language-server" --version >/dev/null
	  rm -rf $(HOME)/.local/opt/lua-language-server && mkdir -p $(HOME)/.local/opt
	  mv "$$TMP/luals" $(HOME)/.local/opt/lua-language-server
	  # It resolves its scripts relative to itself, so wrap rather than symlink.
	  printf '#!/bin/sh\nexec "$$HOME/.local/opt/lua-language-server/bin/lua-language-server" "$$@"\n' > $(BIN)/lua-language-server
	  chmod 755 $(BIN)/lua-language-server
	  verify_tool lua-language-server 0 $(BIN)/lua-language-server
	fi
	step "stylua"
	if have stylua; then ok "stylua $$(ver_of stylua) already installed — skipping"
	else
	  mktmp
	  fetch $(GH)/JohnnyMorganz/StyLua/releases/download/v$(STYLUA_VERSION)/stylua-linux-x86_64.zip "$$TMP/stylua.zip"
	  unzip -q "$$TMP/stylua.zip" -d "$$TMP"
	  chmod 755 "$$TMP/stylua" && "$$TMP/stylua" --version >/dev/null
	  install -m 755 "$$TMP/stylua" $(BIN)/stylua
	  verify_tool stylua 0 $(BIN)/stylua
	fi

dotnet: ## Install .NET SDKs ($(DOTNET_CHANNELS)), dotnet tools, Roslyn LSP and netcoredbg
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
	installed=$$(dotnet tool list -g | awk 'NR>2 {print tolower($$1)}')
	for t in fsautocomplete fantomas csharprepl csharpier easydotnet; do
	  if grep -qx "$$t" <<<"$$installed"; then ok "$$t already installed"; else dotnet tool install -g "$$t"; fi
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
	step "netcoredbg $(NETCOREDBG_VERSION)"
	if have netcoredbg; then ok "already installed — skipping"
	else
	  fetch $(GH)/Samsung/netcoredbg/releases/download/$(NETCOREDBG_VERSION)/netcoredbg-linux-amd64.tar.gz "$$TMP/ncdbg.tgz"
	  rm -rf $(HOME)/.local/share/netcoredbg && mkdir -p $(HOME)/.local/share/netcoredbg
	  tar -xzf "$$TMP/ncdbg.tgz" -C $(HOME)/.local/share/netcoredbg
	  printf '#!/bin/sh\nexec "$$HOME/.local/share/netcoredbg/netcoredbg/netcoredbg" "$$@"\n' > $(BIN)/netcoredbg
	  chmod 755 $(BIN)/netcoredbg
	  verify_tool netcoredbg 0
	fi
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

wsl: ## WSL only: install wslu (wslview) and win32yank $(WIN32YANK_VERSION)
	@. $(LIB)
	refuse_root
	step "WSL integration"
	if ! is_wsl; then ok "not running under WSL — nothing to do"; exit 0; fi
	apt_ensure wslu unzip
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
PIN_VARS := NVIM_VERSION TS_VERSION NVM_VERSION LAZYGIT_VERSION LUALS_VERSION STYLUA_VERSION \
            NETCOREDBG_VERSION ROSLYN_VERSION WIN32YANK_VERSION
PIN_ARGS := $(foreach v,$(PIN_VARS),$(v)=$($(v))) DOTNET_CHANNELS=\"$(DOTNET_CHANNELS)\"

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
	    if grep -E "✓ installed: |Downloading|Compiling parser|Running task" /tmp/rerun.log; then echo "re-run was not a no-op" >&2; exit 1; fi
	  '
	ok "fresh make $(TEST_TARGETS) succeeded"
