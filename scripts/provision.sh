# shellcheck shell=bash
# Helpers sourced by every Makefile recipe (see openspec/changes/add-makefile-installer/design.md).
# Recipes run under `bash -euo pipefail` with .ONESHELL, so any failing command
# aborts the step and make names the failed target.

if [ -t 1 ]; then
  _c_step=$'\e[1;34m' _c_ok=$'\e[32m' _c_warn=$'\e[33m' _c_err=$'\e[1;31m' _c_off=$'\e[0m'
else
  _c_step='' _c_ok='' _c_warn='' _c_err='' _c_off=''
fi

step() { printf '%s==> %s%s\n' "$_c_step" "$*" "$_c_off"; }
ok() { printf '%s  ✓ %s%s\n' "$_c_ok" "$*" "$_c_off"; }
warn() { printf '%s  ! %s%s\n' "$_c_warn" "$*" "$_c_off" >&2; }
die() {
  printf '%s  ✗ %s%s\n' "$_c_err" "$*" "$_c_off" >&2
  exit 1
}

have() { command -v "$1" >/dev/null 2>&1; }

# First x.y.z in `<cmd> --version` (or the given args); empty if none.
ver_of() {
  local cmd=$1
  shift
  local out
  out=$("$cmd" "${@:---version}" 2>&1 | head -n 5) || true
  printf '%s\n' "$out" | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n 1 || true
}

# version_ge HAVE WANT — true when HAVE >= WANT (sort -V ordering).
version_ge() {
  [ -n "$1" ] || return 1
  [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n 1)" = "$2" ]
}

# Make a temp dir that is removed when the recipe exits, success or not.
mktmp() {
  [ -z "${TMP:-}" ] || return 0
  TMP=$(mktemp -d)
  # shellcheck disable=SC2064
  trap "rm -rf '$TMP'" EXIT
}

# fetch URL DEST — HTTP errors fail the step (-f); nothing written on failure.
fetch() {
  local progress=-sS
  [ -t 2 ] && progress=--progress-bar
  curl -fL "$progress" --retry 2 -o "$2.part" "$1" || {
    rm -f "$2.part"
    die "download failed: $1"
  }
  mv "$2.part" "$2"
}

refuse_root() {
  [ "$(id -u)" -ne 0 ] || die "do not run as root — run make as your normal user; steps that need root call sudo themselves"
}

require_x86_64() {
  [ "$(uname -m)" = x86_64 ] || die "only x86_64 is supported (this is $(uname -m)) — install manually per docs/modules/ROOT/pages/getting-started.adoc"
}

require_apt() {
  have apt-get || die "apt-get not found — this Makefile supports Ubuntu/Debian only; install manually per docs/modules/ROOT/pages/getting-started.adoc"
}

# Not /proc/version: a Docker container on a WSL2 host shares the WSL kernel,
# so its /proc/version says "microsoft" too. WSL sets WSL_DISTRO_NAME and
# registers a WSLInterop (or WSLInterop-late) binfmt; containers have neither.
is_wsl() {
  [ -n "${WSL_DISTRO_NAME:-}" ] && return 0
  compgen -G '/proc/sys/fs/binfmt_misc/WSLInterop*' >/dev/null
}

# apt_ensure PKG... — install only the packages that are missing.
apt_ensure() {
  require_apt
  local missing=() p
  for p in "$@"; do
    dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q '^install ok installed$' || missing+=("$p")
  done
  if [ ${#missing[@]} -eq 0 ]; then
    ok "apt packages already installed: $*"
    return 0
  fi
  step "sudo apt-get install ${missing[*]}"
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${missing[@]}"
  ok "installed: ${missing[*]}"
}

# verify_tool NAME MIN [EXPECTED_PATH] — fail unless NAME resolves at >= MIN;
# warn if it resolves somewhere other than EXPECTED_PATH.
verify_tool() {
  local name=$1 min=$2 expect=${3:-} v path
  have "$name" || die "$name does not resolve on PATH after install"
  path=$(command -v "$name")
  v=$(ver_of "$name")
  version_ge "$v" "$min" || die "$name at $path reports '${v:-unknown}', need >= $min"
  ok "$name $v ($path)"
  # Recipes run with ~/.local/bin prepended; check what the user's own shell
  # PATH (saved by the Makefile as ORIG_PATH) will resolve.
  if [ -n "$expect" ]; then
    local theirs
    theirs=$(PATH=${ORIG_PATH:-$PATH} command -v "$name" 2>/dev/null || true)
    if [ -n "$theirs" ] && [ "$(readlink -f "$theirs")" != "$(readlink -f "$expect")" ]; then
      warn "in your shell, $name resolves to $theirs ($(ver_of "$theirs")), not $expect — fix PATH order or remove the other one"
    fi
  fi
}

# skip_if_ok NAME MIN — exit the recipe successfully if NAME is already good enough.
skip_if_ok() {
  local v
  if have "$1"; then
    v=$(ver_of "$1")
    if version_ge "$v" "$2"; then
      ok "$1 $v already installed ($(command -v "$1")) — skipping"
      exit 0
    fi
    warn "$1 $v at $(command -v "$1") is below $2 — installing the pinned release"
  fi
}

# Make nvm's node available to this recipe if nvm is installed. nvm is not
# `set -u` safe, so relax it while sourcing.
load_nvm() {
  export NVM_DIR=${NVM_DIR:-$HOME/.nvm}
  if [ -s "$NVM_DIR/nvm.sh" ]; then
    set +u
    # shellcheck disable=SC1091
    . "$NVM_DIR/nvm.sh"
    set -u
  fi
}

# The config directory Neovim will actually load.
nvim_config_dir() { printf '%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/${NVIM_APPNAME:-nvim}"; }

# Refuse to install plugins for a config other than this checkout.
require_config_here() {
  local here want
  here=$(readlink -f "$1")
  want=$(readlink -f "$(nvim_config_dir)" 2>/dev/null || nvim_config_dir)
  [ "$here" = "$want" ] || die "this checkout is $here, but nvim loads $(nvim_config_dir) — clone it there (git clone <repo> $(nvim_config_dir)) and run make from that directory"
}

# Report Neovim installs that could shadow or confuse the intended one.
# Warns only; never removes anything.
shadow_check() {
  step "Checking for other Neovim installs"
  local found=0 p first="" v
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    v=$(ver_of "$p")
    if [ -z "$first" ]; then
      first=$p
      printf '    %s -> %s (%s)  <- runs\n' "$p" "$(readlink -f "$p")" "${v:-?}"
    else
      printf '    %s -> %s (%s)\n' "$p" "$(readlink -f "$p")" "${v:-?}"
      found=1
    fi
  done < <(type -ap nvim 2>/dev/null | awk '!seen[$0]++')
  [ "$found" -eq 0 ] || warn "more than one nvim on PATH — only the first runs; remove the others if unused"

  if have snap && snap list nvim >/dev/null 2>&1; then
    warn "snap Neovim installed — remove with: sudo snap remove --purge nvim"
    found=1
  fi
  if have dpkg-query; then
    local neovim runtime
    neovim=$(dpkg-query -W -f='${Status}' neovim 2>/dev/null | grep -c 'install ok installed' || true)
    runtime=$(dpkg-query -W -f='${Status}' neovim-runtime 2>/dev/null | grep -c 'install ok installed' || true)
    if [ "$neovim" = 1 ]; then
      warn "apt package neovim installed ($(dpkg-query -W -f='${Version}' neovim)) — remove with: sudo apt purge neovim neovim-runtime"
      found=1
    elif [ "$runtime" = 1 ]; then
      warn "orphaned apt package neovim-runtime ($(dpkg-query -W -f='${Version}' neovim-runtime)) — remove with: sudo apt purge neovim-runtime"
      found=1
    fi
  fi
  local d f
  for d in "$HOME/.local/bin" /usr/local/bin "$HOME/Applications" "$HOME"; do
    for f in "$d"/*nvim*.appimage "$d"/*nvim*.AppImage; do
      [ -e "$f" ] || continue
      warn "Neovim AppImage at $f — delete it if unused"
      found=1
    done
  done
  if is_wsl && have nvim.exe; then
    printf '    note: Windows Neovim visible as nvim.exe (%s, %s) — it does not shadow nvim; uninstall it from Windows if unused\n' \
      "$(command -v nvim.exe)" "$(ver_of nvim.exe)"
    if have win32yank.exe && [ "$(dirname "$(command -v win32yank.exe)")" = "$(dirname "$(command -v nvim.exe)")" ]; then
      warn "win32yank.exe (clipboard) is provided by that Windows Neovim install — run make wsl before uninstalling it, or the clipboard breaks"
    fi
  fi
  [ "$found" -eq 1 ] || ok "no conflicting Neovim installs"
  return 0
}
