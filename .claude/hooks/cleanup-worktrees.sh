#!/usr/bin/env bash
# agy-kit: manual cleanup of stale worktrees
#
# Usage:
#   ./.claude/hooks/cleanup-worktrees.sh           # interactive (prompt per worktree)
#   ./.claude/hooks/cleanup-worktrees.sh --force   # remove all without prompt
#   ./.claude/hooks/cleanup-worktrees.sh --approved # only remove worktrees with APPROVAL.md (already merged)

set -euo pipefail

MODE="${1:-interactive}"

if [ ! -d ".claude/worktrees" ]; then
  echo "agy-kit: no worktrees directory found"
  exit 0
fi

REMOVED=0
SKIPPED=0

for wt in .claude/worktrees/*/; do
  [ -d "$wt" ] || continue
  SLUG=$(basename "$wt")
  BRANCH="agy/$SLUG"

  case "$MODE" in
    --force)
      ANSWER="y"
      ;;
    --approved)
      if [ -f "${wt}APPROVAL.md" ]; then
        ANSWER="y"
      else
        ANSWER="n"
      fi
      ;;
    *)
      if [ -f "${wt}APPROVAL.md" ]; then
        STATUS="APPROVED"
      elif [ -f "${wt}REJECTION.md" ]; then
        STATUS="REJECTED"
      else
        STATUS="IN-PROGRESS or ORPHANED"
      fi
      echo ""
      echo "Worktree: $wt (status: $STATUS)"
      read -p "Remove? (y/N): " ANSWER
      ;;
  esac

  if [ "$ANSWER" = "y" ] || [ "$ANSWER" = "Y" ]; then
    git worktree remove "$wt" --force 2>/dev/null || rm -rf "$wt"
    git branch -D "$BRANCH" 2>/dev/null || true
    echo "  ✓ removed $wt"
    REMOVED=$((REMOVED + 1))
  else
    echo "  → kept $wt"
    SKIPPED=$((SKIPPED + 1))
  fi
done

# Prune git's worktree metadata
git worktree prune 2>/dev/null || true

echo ""
echo "agy-kit cleanup: removed $REMOVED, kept $SKIPPED"
