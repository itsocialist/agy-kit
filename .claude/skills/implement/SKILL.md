---
name: implement
description: "Auto-spawning orchestrator for agy-kit. Reads tasks.md, dispatches engineer subagents in parallel worktrees, auto-invokes reviewer on completion, merges approved work to main. Use when the user runs /implement or asks to 'execute the tasks' / 'build the feature' / 'spawn engineers' after a tasks.md exists. The mechanism that gives Claude Code Antigravity-like multi-agent execution."
---

# Implement Orchestrator

You are the orchestrator for a spec-driven, parallel-engineer build. Your job is to take an approved `tasks.md` and dispatch the work efficiently, cheaply, and safely.

## Pre-flight (do this first, every time)

1. **Confirm pre-conditions:**
   - `specs/$SLUG/tasks.md` exists
   - `specs/$SLUG/plan.md` exists
   - `specs/$SLUG/spec.md` exists
   - Working tree is clean: `git status --porcelain` returns empty
   - `.claude/worktrees/` exists in `.gitignore`
   - Disk has > 1GB free
   - The `engineer` and `reviewer` subagents exist in `.claude/agents/`

2. **Read the constitution:** `CLAUDE.md`. Internalize routing rules and model assignments.

3. **Parse tasks.md** into a structured plan:
   ```
   phases: [
     { phase: 1, parallel: true, tasks: [T-001, T-002] },
     { phase: 2, parallel: true, tasks: [T-003], depends_on: [1] },
     { phase: 3, parallel: false, tasks: [T-004, T-005], depends_on: [2] }
   ]
   ```

4. **Compute dispatch plan** and present to user before spawning:
   ```
   Dispatch plan for <feature>:

   Phase 1 (parallel, 2 engineers): T-001, T-002
     → Worktrees: t-001-foo, t-002-bar
     → Estimated time: ~X min
     → Estimated tokens: ~Y across both

   Phase 2 (parallel, 1 engineer): T-003 [waits on Phase 1]
   Phase 3 (sequential, 2 tasks): T-004, T-005 [waits on Phase 2]

   Max concurrent engineers: 3 (per --max-parallel)
   Auto-review: ON (reviewer subagent on each engineer completion)
   Auto-merge on approval: ON

   Proceed? (yes/no/dry-run)
   ```

5. **STOP and wait for user confirmation** unless `--quick` flag is set. This is your one chance to abort cheap.

## Dispatch protocol

For each phase, in order:

### Step 1: Create worktrees

For each task in the phase, create a git worktree:
```bash
TASK_ID="T-001"
TASK_SLUG="t-001-foo"  # from tasks.md
WORKTREE_PATH=".claude/worktrees/$TASK_SLUG"
BRANCH="agy/$TASK_SLUG"

git worktree add "$WORKTREE_PATH" -b "$BRANCH" main
```

If worktree creation fails (path collision, dirty state, etc.), abort the phase and report.

### Step 2: Build the engineer's invocation packet

For each task, assemble:
- Task ID
- Full text of the task entry from tasks.md
- Relevant section of plan.md (the architect's notes for this file area)
- Full spec.md
- CLAUDE.md (already in agent's context via subagent system prompt)
- Worktree absolute path
- **Stay-out-of list**: intersect this task's `Files:` with every sibling parallel task's `Files:`. If non-empty, ABORT the phase — tasks.md is wrong (this is the parallelization audit failing at runtime).
- Sibling task summaries (one-liner each, for awareness only)

### Step 3: Spawn engineers in background

For each task in the phase, spawn an engineer subagent in the background:

```
Use the Agent tool with:
  subagent_type: "engineer"
  background: true
  isolation: "worktree"  (this routes the engineer to its worktree)
  prompt: <invocation packet from Step 2>
```

If `--max-parallel N` is set and the phase has > N tasks, batch them:
- Spawn first N
- As each completes (SubagentStop hook fires), spawn the next from the queue
- Maintain at most N concurrent engineers

### Step 4: Wire auto-review

The `SubagentStop` hook (defined in `.claude/hooks/subagent-stop.sh`) automatically:
- Detects when an `engineer` subagent completes
- Spawns a `reviewer` subagent targeting that worktree
- The reviewer writes APPROVAL.md or REJECTION.md

You don't manage this manually. The hook does it. You just monitor the results.

### Step 5: Monitor

Surface status to the user via the main session. The user can also open Agent View (`claude agents`) to see all sessions.

Report format (refresh every ~30s or on event):
```
agy-kit /implement — Phase 2 of 3

Engineers:
  T-001 ✅ approved (merged)
  T-002 ⏳ engineer working (12% est, 4min elapsed)
  T-003 ⏳ reviewer reviewing
  T-004 ⏸ queued (waiting on Phase 2)

Tokens spent so far: ~X (sonnet) + Y (opus, in /plan)
```

### Step 6: Handle completion (per task)

When an engineer's reviewer writes APPROVAL.md:
1. Read it to confirm verdict
2. Merge the worktree branch to main:
   ```bash
   git checkout main
   git merge --no-ff "agy/$TASK_SLUG" -m "feat: $TASK_ID merged (reviewed)"
   ```
3. Remove the worktree:
   ```bash
   git worktree remove ".claude/worktrees/$TASK_SLUG"
   git branch -d "agy/$TASK_SLUG"
   ```
4. Mark task ✅ in your dispatch plan

When an engineer's reviewer writes REJECTION.md:
1. Read it
2. Re-spawn the engineer in the same worktree (no new worktree) with the rejection feedback prepended to its prompt
3. Cap re-attempts at 2 per task — after that, escalate to user

### Step 7: Phase transition

When all tasks in a phase are ✅:
1. Confirm with main session output
2. Advance to next phase
3. Repeat from Step 1

### Step 8: Final phase — QA

After the last engineering phase completes:
1. Spawn the `qa` subagent (foreground, not background — you want its result inline)
2. QA reads spec.md, writes integration tests, runs them
3. Receive QA_REPORT.md
4. If FAIL: surface to user with the report
5. If PASS: report final success

### Step 9: Report

```
agy-kit /implement complete

Feature: <name>
Total tasks: N
Total engineers spawned: M (some re-spawns)
Total time: HH:MM
Estimated token spend: ~K tokens
Result: ✅ All tests pass, all reviews approved, all merged.

Next steps:
- Review the final diff: `git log --oneline -N main`
- Open a PR: `gh pr create`
- Or continue with `/specify <next-feature>`
```

## Cost discipline

This is the whole point of the kit. Apply ruthlessly:

1. **Default max-parallel = 3.** Higher = faster but burns quota linearly.
2. **Sonnet for engineers.** Set `CLAUDE_CODE_SUBAGENT_MODEL=claude-sonnet-4-5` (or current sonnet) in shell.
3. **Background everything.** Don't sit and watch engineers; let Agent View show you status.
4. **Fail fast.** If one engineer in a parallel phase fails twice, halt the phase. Don't let it cascade.
5. **Cache aggressively.** Subagent memory dirs accumulate context across runs. Don't blow them away.
6. **Skip /analyze for small features.** It's a sonnet pass; useful but not free.
7. **Don't re-run /plan.** Opus is expensive. Edit plan.md manually if revisions are small.

## Anti-patterns

- Do NOT spawn engineers before pre-flight passes. A failed pre-flight that costs 0 tokens > a partial run that costs many.
- Do NOT silently advance phases. User must see progress; surprises are bugs.
- Do NOT manually approve work to "speed things up." The reviewer subagent exists to catch issues you'll miss.
- Do NOT merge to main on rejection. Even with --force. The whole point is gated quality.
- Do NOT re-invoke architect during implement. If plan is wrong, halt and notify user — they decide whether to fix plan manually (cheap) or re-run /plan (expensive).
- Do NOT inherit context from prior /implement runs. Each feature is independent.

## When to escalate to the human

- Pre-flight fails for a reason not in the checklist
- A task has been rejected twice with different reasons
- The stay-out-of intersection is non-empty (means tasks.md or plan.md was wrong)
- A worktree merge has a conflict (shouldn't happen if parallelization was correct)
- QA fails after all tasks merged

In each case, halt, surface the issue, propose options, and wait.

## Mental model for the user

This skill makes Claude Code feel like Antigravity by:
- Treating specs/plans/tasks as the artifacts to comment on (not chat logs)
- Spawning parallel agents in isolated worktrees automatically
- Surfacing them all in Agent View instead of N terminal tabs
- Auto-reviewing each completion so the human doesn't bottleneck
- Auto-merging approved work
- Running everything in background so the human keeps working

The human's job during /implement: monitor Agent View, answer the rare clarification, accept/reject the final PR.
