#!/usr/bin/env bash
# agy-kit: UserPromptSubmit router hook
#
# Classifies the incoming prompt deterministically and injects a routing hint
# that Claude reads as additional context. Non-blocking — Claude can still
# choose to ignore the hint if the situation warrants.
#
# Input: JSON on stdin with { "prompt": "..." }
# Output: JSON on stdout with { "additionalContext": "..." } OR empty for no-op
# Exit 0: success, hint may have been injected
# Exit 2: block (we don't use this — routing is advisory)

set -euo pipefail

# Read prompt from stdin
INPUT=$(cat)
PROMPT=$(echo "$INPUT" | jq -r '.prompt // ""')

# Empty prompt? No-op.
if [ -z "$PROMPT" ]; then
  exit 0
fi

# Lowercase for matching
PROMPT_LC=$(echo "$PROMPT" | tr '[:upper:]' '[:lower:]')

# Pattern matching — order matters, first match wins
HINT=""

# Skip routing if the prompt is already a slash command
if echo "$PROMPT" | grep -qE '^/'; then
  exit 0
fi

# Pattern 1: New feature build → recommend /specify pipeline
if echo "$PROMPT_LC" | grep -qE '^(build|implement|add|create) (a|the|an |new )?.*\b(feature|module|component|page|endpoint|api|service|system)'; then
  HINT="agy-kit routing: This looks like a new feature request. Consider running /specify \"$PROMPT\" to enter the spec-driven pipeline. Reason: feature builds benefit from the full spec → plan → tasks → implement flow to avoid scope creep and parallelize execution. If this is a one-file change under ~50 LOC, use /implement --quick instead."

# Pattern 2: Multi-file refactor → recommend pipeline
elif echo "$PROMPT_LC" | grep -qE 'refactor.*(across|whole|entire|all|every|throughout)'; then
  HINT="agy-kit routing: Multi-file refactor detected. Recommend /specify to scope the blast radius before changes. Parallel engineers can take different modules in worktrees."

# Pattern 3: Bug fix → recommend /implement --quick OR pipeline based on phrasing
elif echo "$PROMPT_LC" | grep -qE '^(fix|debug|resolve|repair) '; then
  if echo "$PROMPT_LC" | grep -qE '(typo|comment|formatting|import|variable name)'; then
    HINT="agy-kit routing: Trivial fix — proceed directly in main session. No pipeline needed."
  else
    HINT="agy-kit routing: Bug fix detected. If you have a clear single-file reproduction, use /implement --quick \"$PROMPT\". If root cause is unclear or spans multiple files, run /specify \"Fix: $PROMPT\" first."
  fi

# Pattern 4: Research / analysis → recommend background subagent
elif echo "$PROMPT_LC" | grep -qE '^(research|analyze|investigate|summarize|compare|explain how)'; then
  HINT="agy-kit routing: Research task. Consider spawning in background: claude --bg \"$PROMPT — read-only, no file modifications\". Results return to Agent View without blocking your current session."

# Pattern 5: Question (not action) → direct answer, no pipeline
elif echo "$PROMPT_LC" | grep -qE '^(what|where|when|why|how|who|is|are|does|do|can|should|which) '; then
  : # No hint — let main session handle the question directly
  HINT=""

# Pattern 6: Multiple "and" features → recommend split
elif [ "$(echo "$PROMPT_LC" | grep -oE ' and ' | wc -l)" -ge 2 ]; then
  HINT="agy-kit routing: This prompt contains multiple 'and's — possibly multiple features. Consider asking the user to split into separate /specify calls. Topic independence matters for spec quality."

fi

# Emit the hint if we have one
if [ -n "$HINT" ]; then
  jq -nc --arg hint "$HINT" '{additionalContext: $hint}'
fi

exit 0
