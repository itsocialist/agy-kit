---
description: "Execute the task graph. Spawns engineer subagents in parallel worktrees per the parallelization plan. Auto-invokes reviewer on each completion. Watch progress in `claude agents` (Agent View)."
argument-hint: "[feature-slug] [--quick] [--max-parallel N] [--dry-run]"
---

# /implement

The orchestrator. Reads tasks.md and dispatches engineers.

This command delegates to the **`implement` skill** at `.claude/skills/implement/SKILL.md`. The skill has the full execution logic.

## Pre-conditions

- `specs/$SLUG/tasks.md` exists and is approved
- Working tree is clean (no uncommitted changes) — engineers need a clean base
- Git is initialized

## Flags

- `--quick`: Skip the spec/plan/tasks pipeline. Treat $ARGUMENTS as a direct task description for a single engineer. Use for trivial work.
- `--max-parallel N`: Cap concurrent engineers at N (default: 3). Use to control quota burn.
- `--dry-run`: Print the dispatch plan without spawning engineers. For debugging.

## Steps

1. Read the skill: `.claude/skills/implement/SKILL.md`. Follow its protocol.

2. The skill will:
   - Validate pre-conditions
   - Build the dispatch plan from tasks.md
   - Honor the --max-parallel cap
   - For each parallel phase: create worktrees, spawn engineers in background
   - Wire SubagentStop hook for auto-review
   - Watch Agent View for completions
   - Surface blockers to user

3. After all tasks complete and pass review:
   - Merge worktree branches to main
   - Clean up worktrees
   - Auto-invoke `qa` subagent for integration test pass
   - Generate final summary

## Cost discipline (the whole point)

This kit exists because Antigravity was burning your tokens. The orchestrator's job is to NOT burn yours:
- **Cap parallelism** at --max-parallel (default 3) to keep concurrent token burn bounded
- **Sonnet for engineers**, opus only for the architect (already spent)
- **Background tasks** so you can monitor via Agent View instead of opening N terminals
- **Stop spawning** if any engineer hits an error — fail fast, don't multiply waste
- **Cache architecture context** via subagent memory — don't re-discover patterns each run

## What you'll do during /implement

1. Run `/implement` and let the orchestrator dispatch
2. Open Agent View (`claude agents` or left-arrow from current session)
3. Watch for sessions that need input (highlighted at top)
4. Approve or redirect as needed
5. When all sessions show ✅, run `git log --oneline -20` to verify the merge

## Stop conditions

- tasks.md missing or unapproved: error, run /tasks first
- Uncommitted changes in main: "Stash or commit first."
- Out of disk space for worktrees: error before spawning
- --max-parallel 0: error, must be ≥ 1
