#!/usr/bin/env bash
# agy-kit: Stop hook — prevent main session exit if background engineers are still working
#
# Input: JSON on stdin
# Exit 0: allow stop
# Exit 2: block stop (message on stderr returned to Claude)

set -euo pipefail

# Check for active worktrees with no APPROVAL.md or REJECTION.md
ACTIVE_WORKTREES=()
if [ -d ".claude/worktrees" ]; then
  for wt in .claude/worktrees/*/; do
    [ -d "$wt" ] || continue
    if [ ! -f "${wt}APPROVAL.md" ] && [ ! -f "${wt}REJECTION.md" ]; then
      ACTIVE_WORKTREES+=("$wt")
    fi
  done
fi

if [ "${#ACTIVE_WORKTREES[@]}" -gt 0 ]; then
  echo "agy-kit: cannot stop — ${#ACTIVE_WORKTREES[@]} engineer worktree(s) still active without verdict:" >&2
  for wt in "${ACTIVE_WORKTREES[@]}"; do
    echo "  - $wt" >&2
  done
  echo "" >&2
  echo "Options:" >&2
  echo "  1. Wait for engineers to complete (check 'claude agents' / Agent View)" >&2
  echo "  2. Cancel specific engineers from Agent View" >&2
  echo "  3. Force-clean worktrees: ./.claude/hooks/cleanup-worktrees.sh" >&2
  exit 2
fi

exit 0
