#!/usr/bin/env bash
# agy-kit: PreToolUse hook for Write/Edit — block writes to secret files
#
# Input: JSON on stdin with { "tool_input": { "file_path": "..." } }
# Exit 0: allow
# Exit 2: block (error msg on stderr is returned to Claude)

set -euo pipefail

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // ""')

if [ -z "$FILE_PATH" ]; then
  exit 0
fi

# Block patterns — sensitive files
BLOCKED_PATTERNS=(
  '\.env$'
  '\.env\.'
  '\.envrc$'
  '\.key$'
  '\.pem$'
  '\.pfx$'
  '\.p12$'
  'secrets/'
  '\.aws/credentials'
  '\.ssh/'
  'id_rsa'
  'id_ed25519'
  '\.netrc$'
  'wallet\.dat'
)

for pattern in "${BLOCKED_PATTERNS[@]}"; do
  if echo "$FILE_PATH" | grep -qE "$pattern"; then
    echo "agy-kit: BLOCKED write to '$FILE_PATH' — matches secret pattern '$pattern'. If this is intentional, edit the file manually or remove the protect-secrets hook." >&2
    exit 2
  fi
done

exit 0
