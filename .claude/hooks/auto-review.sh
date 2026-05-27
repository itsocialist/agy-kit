#!/usr/bin/env bash
# agy-kit: SubagentStop hook — when an engineer completes, auto-spawn reviewer
#
# Input: JSON on stdin with subagent metadata
# Output: JSON on stdout with { "additionalContext": "..." } telling main session to spawn reviewer
# Exit 0: success
#
# Note: this hook can't directly spawn another subagent — it can only inject
# context that the main session reads on its next turn. The main session's
# orchestrator (/implement) reads this context and dispatches the reviewer.

set -euo pipefail

INPUT=$(cat)

SUBAGENT_NAME=$(echo "$INPUT" | jq -r '.subagent_name // ""')
SUBAGENT_RESULT=$(echo "$INPUT" | jq -r '.subagent_result // ""')

# Only react to engineer completions
if [ "$SUBAGENT_NAME" != "engineer" ]; then
  exit 0
fi

# Extract worktree path from the engineer's result message
# Engineers report: "T-XXX complete. RESULTS.md at <path>. Ready for review."
WORKTREE_PATH=$(echo "$SUBAGENT_RESULT" | grep -oE 'RESULTS\.md at [^.]+\.' | sed 's/RESULTS\.md at //;s/\.$//' | xargs dirname || echo "")

if [ -z "$WORKTREE_PATH" ]; then
  # Couldn't parse — fall through, let orchestrator notice
  exit 0
fi

# Compose the auto-review directive
MSG="agy-kit auto-review trigger:
Engineer completed work in worktree: $WORKTREE_PATH

Orchestrator: spawn the 'reviewer' subagent now with this worktree path. The reviewer will read RESULTS.md, verify the diff, run tests, and write APPROVAL.md or REJECTION.md. Do this in foreground (not background) so the next task can dispatch immediately on its verdict.

If reviewer approves → merge the worktree branch to main and remove the worktree.
If reviewer rejects → re-spawn engineer in same worktree with rejection feedback (max 2 retries)."

jq -nc --arg msg "$MSG" '{additionalContext: $msg}'
exit 0
