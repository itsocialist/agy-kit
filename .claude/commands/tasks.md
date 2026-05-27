---
description: "Convert approved plan.md into numbered tasks.md with parallelization groups. Runs in main session (sonnet) — no subagent needed."
argument-hint: "[feature-slug] (defaults to current feature branch)"
---

# /tasks

Translate plan.md into a numbered, parallelizable task list.

## Pre-conditions

- `specs/$SLUG/plan.md` exists and is approved

## Steps

This is a main-session task. No subagent. You (the orchestrator) do this directly.

1. Determine the active feature.

2. Read `specs/$SLUG/plan.md` completely. Pay special attention to:
   - File Changes table (Section 3)
   - Parallelization Hint (Section 10)

3. Read `.specify/templates/tasks-template.md` for the output structure.

4. For each file change in the plan:
   - Determine if it's atomic (one task) or needs to be split (multiple tasks)
   - Identify dependencies (does this need other tasks done first?)
   - Group tasks by parallelization safety

5. Apply the parallelization rules from CLAUDE.md:
   - **Parallel-safe:** 3+ tasks, no shared state, no shared files, no order dependency
   - **Sequential:** any shared file, any data dependency
   - **Background-eligible:** research/analysis tasks (rare in /tasks output)

6. Number tasks T-001, T-002, ... in execution order (within group, order doesn't matter).

7. For each task, fill:
   - Files (exact paths from plan)
   - Acceptance criteria (concrete, testable)
   - Depends on (other task IDs)
   - Worktree name (`t-001-<short-slug>`)

8. Compute execution phases (Phase 1 = all P1 tasks parallel; Phase 2 = depends on P1; etc.)

9. Write `specs/$SLUG/tasks.md` from the template.

10. Output a summary:
    ```
    Tasks at specs/$SLUG/tasks.md
    Phase 1 (parallel): T-001, T-002, ...
    Phase 2 (after P1): ...
    Total: N tasks, ~M parallel engineers max

    Review the task graph. If correct, run /analyze (optional) or /implement.
    ```

## Anti-patterns

- Do NOT mark tasks parallel if they touch any shared file. Be paranoid here — false parallelism causes merge conflicts.
- Do NOT create tasks that depend on themselves or form cycles.
- Do NOT under-specify acceptance criteria. "Implement X" is not testable; "X.method() returns Y given Z" is.
- Do NOT skip the worktree naming — engineers depend on it.

## Stop conditions

- plan.md missing: "Cannot generate tasks without plan. Run /plan first."
- tasks.md already exists: "Overwrite or append?"
