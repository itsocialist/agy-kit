#!/usr/bin/env bash
# agy-kit installer
# Drops the kit into a target project, preserving existing .claude/ files.
#
# Usage:
#   ./install.sh                    # install into current directory
#   ./install.sh /path/to/project   # install into target directory

set -euo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${1:-$(pwd)}"

if [ ! -d "$TARGET" ]; then
  echo "agy-kit: target $TARGET does not exist"
  exit 1
fi

cd "$TARGET"

echo "agy-kit: installing into $TARGET"

# Confirm git repo
if [ ! -d ".git" ]; then
  echo "agy-kit: $TARGET is not a git repository. Run 'git init' first."
  exit 1
fi

# Confirm Claude Code installed
if ! command -v claude >/dev/null 2>&1; then
  echo "agy-kit: WARNING — 'claude' command not found in PATH. Install Claude Code first: https://claude.com/code"
  echo "Continuing anyway. You'll need it before running /specify."
fi

# Create directories
mkdir -p .claude/agents .claude/commands .claude/hooks .claude/skills .specify/templates specs

# Copy with conflict detection
copy_safe() {
  local src="$1"
  local dst="$2"
  if [ -e "$dst" ]; then
    echo "agy-kit: SKIP $dst (already exists — review manually)"
    cp "$src" "${dst}.agy-new"
    echo "         → new version at ${dst}.agy-new for diff"
  else
    cp "$src" "$dst"
    echo "agy-kit: + $dst"
  fi
}

copy_dir_safe() {
  local src="$1"
  local dst="$2"
  mkdir -p "$dst"
  for f in "$src"/*; do
    [ -e "$f" ] || continue
    local name=$(basename "$f")
    if [ -d "$f" ]; then
      copy_dir_safe "$f" "$dst/$name"
    else
      copy_safe "$f" "$dst/$name"
    fi
  done
}

# CLAUDE.md (constitution)
copy_safe "$KIT_DIR/CLAUDE.md" "./CLAUDE.md"

# Agents
copy_dir_safe "$KIT_DIR/.claude/agents" ".claude/agents"

# Commands
copy_dir_safe "$KIT_DIR/.claude/commands" ".claude/commands"

# Hooks (executable)
copy_dir_safe "$KIT_DIR/.claude/hooks" ".claude/hooks"
chmod +x .claude/hooks/*.sh 2>/dev/null || true

# Skills
copy_dir_safe "$KIT_DIR/.claude/skills" ".claude/skills"

# Settings (hooks wiring)
if [ -f ".claude/settings.json" ]; then
  echo "agy-kit: SKIP .claude/settings.json (exists — merge agy-kit hooks manually)"
  cp "$KIT_DIR/.claude/settings.json" ".claude/settings.json.agy-new"
  echo "         → reference at .claude/settings.json.agy-new"
else
  cp "$KIT_DIR/.claude/settings.json" ".claude/settings.json"
  echo "agy-kit: + .claude/settings.json"
fi

# Spec templates
copy_dir_safe "$KIT_DIR/.specify/templates" ".specify/templates"

# Gitignore
if [ -f ".gitignore" ]; then
  if ! grep -q ".claude/worktrees/" .gitignore; then
    echo "" >> .gitignore
    cat "$KIT_DIR/.gitignore.agy" >> .gitignore
    echo "agy-kit: + appended to .gitignore"
  fi
else
  cp "$KIT_DIR/.gitignore.agy" .gitignore
  echo "agy-kit: + .gitignore"
fi

# Verify hook executability
chmod +x .claude/hooks/*.sh 2>/dev/null || true

# Sanity check
echo ""
echo "agy-kit: install complete."
echo ""
echo "Next steps:"
echo "  1. Edit CLAUDE.md — fill in 'Tech Stack & Conventions' section for your project"
echo "  2. Verify Claude Code version: claude --version  (need v2.1.139+ for Agent View)"
echo "  3. Set sonnet as default subagent model:"
echo "       export CLAUDE_CODE_SUBAGENT_MODEL=claude-sonnet-4-5-20250929"
echo "  4. Test the pipeline on a tiny feature:"
echo "       claude"
echo "       > /specify add a hello-world endpoint"
echo ""
echo "Read .claude/skills/implement/SKILL.md to understand the orchestrator."
echo "Read CLAUDE.md to understand the constitution all agents follow."
