# Tasks: [FEATURE_NAME]

**Spec:** `specs/[feature-slug]/spec.md`
**Plan:** `specs/[feature-slug]/plan.md`
**Created:** [DATE]

---

## Task Graph

<!-- Mark parallelizable groups. Each task is atomic — one engineer, one worktree. -->

### Group P1 (parallel, independent)
- [ ] **T-001** Create `src/foo.ts` with `FooService` class
  - **Files:** `src/foo.ts`, `src/types/foo.ts`
  - **Acceptance:** Class exports `create()`, `read()`, `update()`, `delete()`. Each method has a unit test.
  - **Depends on:** none
  - **Worktree:** `t-001-foo`

- [ ] **T-002** Create `src/bar.ts` with `BarHandler`
  - **Files:** `src/bar.ts`, `src/types/bar.ts`
  - **Acceptance:** Handler accepts X, returns Y, validates Z.
  - **Depends on:** none
  - **Worktree:** `t-002-bar`

### Group P2 (parallel, depends on P1)
- [ ] **T-003** Wire `FooService` into `src/router.ts`
  - **Files:** `src/router.ts`
  - **Acceptance:** Routes registered, integration test passes.
  - **Depends on:** T-001
  - **Worktree:** `t-003-router`

### Sequential after P2
- [ ] **T-004** Write integration test suite
  - **Files:** `tests/integration/foo-bar.test.ts`
  - **Acceptance:** All US acceptance criteria covered.
  - **Depends on:** T-001, T-002, T-003
  - **Worktree:** `t-004-integration`

- [ ] **T-005** Update docs (`README.md`, `docs/api.md`)
  - **Files:** `README.md`, `docs/api.md`
  - **Acceptance:** Examples are runnable; new endpoints documented.
  - **Depends on:** T-003
  - **Worktree:** `t-005-docs`

---

## Execution Order (computed)

```
Phase 1 (parallel): T-001, T-002
Phase 2 (parallel, after Phase 1): T-003
Phase 3 (parallel, after Phase 2): T-004, T-005
```

## Per-Task Invocation Contract

Each engineer receives:
1. This entire `tasks.md` (for context on neighbors)
2. The relevant `plan.md` section
3. The full `spec.md`
4. `CLAUDE.md` (project constitution)
5. Their specific task ID
6. Their worktree path
7. Explicit "stay-out-of" files (any file touched by parallel siblings)

## Definition of Done (per task)

- [ ] Acceptance criteria met
- [ ] Lint passes
- [ ] Tests pass (unit + any relevant integration)
- [ ] `RESULTS.md` written to worktree with summary of changes
- [ ] No files outside task's declared `Files:` list were modified
- [ ] Reviewer subagent approves

---

**Approval:**
- [ ] Task graph is complete (covers all plan items)
- [ ] No circular dependencies
- [ ] Parallelization claims verified (no shared files in parallel groups)
