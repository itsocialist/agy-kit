#!/usr/bin/env bash
# agy-kit global bootstrap
#
# Sets up everything you need for the 'agy' command on a fresh machine:
#   1. Copies the kit to ~/.agy-kit/
#   2. Installs the 'agy' wrapper script to ~/.local/bin/agy (or your chosen prefix)
#   3. Adds ~/.local/bin to PATH if needed
#   4. Verifies dependencies (claude, git, jq)
#
# Run this ONCE from inside the unzipped agy-kit directory.
#
# Usage:
#   ./bootstrap-global.sh                    # install to ~/.agy-kit and ~/.local/bin
#   ./bootstrap-global.sh --prefix /usr/local # install agy bin to /usr/local/bin (needs sudo)
#   ./bootstrap-global.sh --kit-home /opt/agy-kit  # custom kit location

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KIT_SRC="$SCRIPT_DIR"
KIT_HOME="${AGY_KIT_HOME:-$HOME/.agy-kit}"
BIN_PREFIX="$HOME/.local/bin"

# Parse args
while [ $# -gt 0 ]; do
  case "$1" in
    --prefix)       BIN_PREFIX="$2/bin"; shift 2 ;;
    --kit-home)     KIT_HOME="$2"; shift 2 ;;
    --help|-h)
      cat <<EOF
Usage: bootstrap-global.sh [options]

Options:
  --prefix <path>     Install 'agy' to <path>/bin (default: ~/.local/bin)
  --kit-home <path>   Install kit to <path> (default: ~/.agy-kit)
  --help              Show this help

Examples:
  ./bootstrap-global.sh
  ./bootstrap-global.sh --prefix /usr/local
EOF
      exit 0
      ;;
    *) echo "unknown option: $1"; exit 1 ;;
  esac
done

# ─── Color helpers ──────────────────────────────────────────────
if [ -t 1 ]; then
  C_BLUE='\033[0;34m'
  C_GREEN='\033[0;32m'
  C_YELLOW='\033[0;33m'
  C_RED='\033[0;31m'
  C_RESET='\033[0m'
else
  C_BLUE=''; C_GREEN=''; C_YELLOW=''; C_RED=''; C_RESET=''
fi

say()  { printf '%bbootstrap:%b %s\n' "$C_BLUE" "$C_RESET" "$*"; }
ok()   { printf '%bbootstrap:%b %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf '%bbootstrap:%b %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
err()  { printf '%bbootstrap:%b %s\n' "$C_RED" "$C_RESET" "$*" >&2; }

# ─── Sanity checks ──────────────────────────────────────────────

if [ ! -f "$KIT_SRC/install.sh" ] || [ ! -f "$KIT_SRC/bin/agy" ]; then
  err "this script must be run from inside the unzipped agy-kit directory"
  err "  expected to find: $KIT_SRC/install.sh and $KIT_SRC/bin/agy"
  exit 1
fi

echo ""
say "agy-kit global bootstrap"
echo ""
say "kit source:    $KIT_SRC"
say "kit dest:      $KIT_HOME"
say "bin dest:      $BIN_PREFIX/agy"
echo ""

# ─── Dependency check ───────────────────────────────────────────

MISSING=0
check_dep() {
  if command -v "$1" >/dev/null 2>&1; then
    ok "$1: $(command -v "$1")"
  else
    warn "$1 not found ($2)"
    MISSING=$((MISSING + 1))
  fi
}

say "checking dependencies..."
check_dep claude "install Claude Code: https://claude.com/code"
check_dep git    "install git: https://git-scm.com"
check_dep jq     "install jq: brew install jq / apt install jq"
check_dep unzip  "install unzip"

if [ "$MISSING" -gt 0 ]; then
  echo ""
  warn "$MISSING dependency missing. You can continue, but agy commands may fail."
  read -p "continue anyway? (y/N): " ans
  [ "$ans" = "y" ] || [ "$ans" = "Y" ] || { say "aborted"; exit 0; }
fi

echo ""

# ─── Step 1: Install kit to KIT_HOME ────────────────────────────

if [ -d "$KIT_HOME" ]; then
  warn "kit already exists at $KIT_HOME"
  read -p "overwrite? (y/N): " ans
  if [ "$ans" != "y" ] && [ "$ans" != "Y" ]; then
    say "skipping kit install (using existing)"
  else
    rm -rf "$KIT_HOME"
    say "copying kit to $KIT_HOME ..."
    mkdir -p "$KIT_HOME"
    # Copy everything except .git and the bootstrap script itself
    (cd "$KIT_SRC" && tar cf - --exclude='.git' --exclude='bootstrap-global.sh' .) | (cd "$KIT_HOME" && tar xf -)
    ok "kit installed at $KIT_HOME"
  fi
else
  say "copying kit to $KIT_HOME ..."
  mkdir -p "$KIT_HOME"
  (cd "$KIT_SRC" && tar cf - --exclude='.git' --exclude='bootstrap-global.sh' .) | (cd "$KIT_HOME" && tar xf -)
  ok "kit installed at $KIT_HOME"
fi

# Ensure executables
chmod +x "$KIT_HOME"/install.sh 2>/dev/null || true
chmod +x "$KIT_HOME"/bin/agy 2>/dev/null || true
chmod +x "$KIT_HOME"/.claude/hooks/*.sh 2>/dev/null || true

# ─── Step 2: Install agy bin ────────────────────────────────────

mkdir -p "$BIN_PREFIX"

# Symlink if possible (so kit updates propagate), copy as fallback
if ln -sf "$KIT_HOME/bin/agy" "$BIN_PREFIX/agy" 2>/dev/null; then
  ok "linked $BIN_PREFIX/agy -> $KIT_HOME/bin/agy"
else
  cp "$KIT_HOME/bin/agy" "$BIN_PREFIX/agy"
  chmod +x "$BIN_PREFIX/agy"
  ok "copied $KIT_HOME/bin/agy -> $BIN_PREFIX/agy"
fi

# ─── Step 3: PATH check ─────────────────────────────────────────

PATH_OK=0
case ":$PATH:" in
  *":$BIN_PREFIX:"*) PATH_OK=1 ;;
esac

if [ "$PATH_OK" -eq 0 ]; then
  warn "$BIN_PREFIX is not in your PATH"

  # Detect shell and offer to add
  local_shell="${SHELL:-/bin/bash}"
  case "$local_shell" in
    */zsh)  rc_file="$HOME/.zshrc" ;;
    */bash) rc_file="$HOME/.bashrc" ;;
    */fish) rc_file="$HOME/.config/fish/config.fish" ;;
    *)      rc_file="" ;;
  esac

  if [ -n "$rc_file" ]; then
    echo ""
    say "to fix, add this line to $rc_file:"
    if [[ "$local_shell" == */fish ]]; then
      echo "    set -gx PATH $BIN_PREFIX \$PATH"
    else
      echo "    export PATH=\"$BIN_PREFIX:\$PATH\""
    fi
    echo ""
    read -p "add it automatically? (y/N): " ans
    if [ "$ans" = "y" ] || [ "$ans" = "Y" ]; then
      if [[ "$local_shell" == */fish ]]; then
        echo "set -gx PATH $BIN_PREFIX \$PATH" >> "$rc_file"
      else
        echo "" >> "$rc_file"
        echo "# agy-kit" >> "$rc_file"
        echo "export PATH=\"$BIN_PREFIX:\$PATH\"" >> "$rc_file"
      fi
      ok "added to $rc_file (restart shell or 'source $rc_file' to apply)"
    fi
  else
    say "add $BIN_PREFIX to your PATH manually"
  fi
else
  ok "$BIN_PREFIX already in PATH"
fi

# ─── Step 4: Optional env vars ──────────────────────────────────

echo ""
say "recommended environment variables (add to your shell profile):"
echo ""
echo "    # agy-kit cost-control defaults"
echo "    export AGY_SUBAGENT_MODEL=claude-sonnet-4-5-20250929"
echo "    export AGY_MAX_PARALLEL=3"
echo "    export CLAUDE_CODE_FORK_SUBAGENT=1   # enable worktree-isolated subagents"
echo ""

# ─── Summary ────────────────────────────────────────────────────

echo ""
ok "bootstrap complete"
echo ""
say "next steps:"
echo "  1. Restart your shell (or 'source ~/.zshrc' / ~/.bashrc)"
echo "  2. Verify install:    agy version"
echo "  3. Run diagnostics:   agy doctor"
echo "  4. In a project:      cd ~/your-project && agy install"
echo "  5. First feature:     agy specify \"your feature description\""
echo ""
say "documentation: $KIT_HOME/README.md"
echo ""
