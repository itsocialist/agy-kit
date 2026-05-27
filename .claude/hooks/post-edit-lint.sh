#!/usr/bin/env bash
# agy-kit: PostToolUse hook for Write/Edit — run linter on the edited file
#
# Project-aware: detects common linters and runs whatever matches the file type.
# Failures are surfaced to Claude as additional context (advisory, not blocking),
# so the engineer subagent can self-correct without waiting for the reviewer.
#
# Input: JSON on stdin with { "tool_input": { "file_path": "..." } }
# Output: JSON on stdout with { "additionalContext": "..." } if lint failed
# Exit 0: always (this hook never blocks)

set -euo pipefail

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // ""')

if [ -z "$FILE_PATH" ] || [ ! -f "$FILE_PATH" ]; then
  exit 0
fi

# Skip non-source files
case "$FILE_PATH" in
  *.md|*.txt|*.json|*.yaml|*.yml|*.toml|*.lock|*.log)
    exit 0
    ;;
esac

LINT_OUTPUT=""
LINT_EXIT=0

# Detect linter based on file extension and project setup
case "$FILE_PATH" in
  *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs)
    if [ -f "package.json" ] && jq -e '.scripts.lint' package.json >/dev/null 2>&1; then
      LINT_OUTPUT=$(npm run lint -- "$FILE_PATH" 2>&1) || LINT_EXIT=$?
    elif command -v eslint >/dev/null 2>&1 && [ -f ".eslintrc.json" -o -f ".eslintrc.js" -o -f "eslint.config.js" ]; then
      LINT_OUTPUT=$(eslint "$FILE_PATH" 2>&1) || LINT_EXIT=$?
    fi
    ;;
  *.py)
    if command -v ruff >/dev/null 2>&1; then
      LINT_OUTPUT=$(ruff check "$FILE_PATH" 2>&1) || LINT_EXIT=$?
    elif command -v flake8 >/dev/null 2>&1; then
      LINT_OUTPUT=$(flake8 "$FILE_PATH" 2>&1) || LINT_EXIT=$?
    fi
    ;;
  *.go)
    if command -v gofmt >/dev/null 2>&1; then
      DIFF=$(gofmt -d "$FILE_PATH" 2>&1)
      if [ -n "$DIFF" ]; then
        LINT_OUTPUT="gofmt suggests changes:
$DIFF"
        LINT_EXIT=1
      fi
    fi
    if command -v go >/dev/null 2>&1; then
      VET=$(go vet "$FILE_PATH" 2>&1) || true
      [ -n "$VET" ] && LINT_OUTPUT="$LINT_OUTPUT
go vet:
$VET"
    fi
    ;;
  *.rs)
    if command -v cargo >/dev/null 2>&1; then
      LINT_OUTPUT=$(cargo clippy --quiet -- 2>&1 | head -50) || LINT_EXIT=$?
    fi
    ;;
  *)
    exit 0
    ;;
esac

# If lint passed, no-op
if [ "$LINT_EXIT" -eq 0 ]; then
  exit 0
fi

# Lint failed — emit additional context so Claude sees it next turn
TRUNC=$(echo "$LINT_OUTPUT" | head -30)
MSG="agy-kit: lint failed on $FILE_PATH (exit $LINT_EXIT). Output:
$TRUNC

Engineer subagent: fix these before completing the task."

jq -nc --arg msg "$MSG" '{additionalContext: $msg}'
exit 0
