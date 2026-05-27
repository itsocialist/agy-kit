# Analysis: [FEATURE_NAME]

**Spec:** `specs/[feature-slug]/spec.md`
**Plan:** `specs/[feature-slug]/plan.md`
**Tasks:** `specs/[feature-slug]/tasks.md`
**Created:** [DATE]

---

## 1. Constitution Compliance

| Principle | Status | Notes |
|---|---|---|
| Spec-before-code | ✅ / ⚠️ / ❌ | ... |
| Artifacts over chat | ✅ / ⚠️ / ❌ | ... |
| One task per engineer | ✅ / ⚠️ / ❌ | ... |
| Anti-validation | ✅ / ⚠️ / ❌ | ... |
| Topic independence | ✅ / ⚠️ / ❌ | ... |
| Novelty check | ✅ / ⚠️ / ❌ | ... |

## 2. Spec ↔ Plan Coverage

<!-- Does every user story have plan items that fulfill it? -->

| User Story | Plan Items | Coverage |
|---|---|---|
| US-1 | AD-1, files: foo.ts, bar.ts | ✅ Full / ⚠️ Partial / ❌ Missing |
| US-2 | ... | ... |

**Gaps:** ...

## 3. Plan ↔ Tasks Coverage

<!-- Does every file change in plan have a task? -->

| Plan File | Task | Coverage |
|---|---|---|
| `src/foo.ts` | T-001 | ✅ |
| ... | ... | ... |

**Orphan tasks (no plan backing):** ...
**Orphan plan items (no task):** ...

## 4. Parallelization Audit

<!-- Verify that parallel groups don't share files. -->

| Parallel Group | Tasks | Shared Files | Safe? |
|---|---|---|---|
| P1 | T-001, T-002 | none | ✅ |
| P2 | T-003 | (single task) | ✅ |

## 5. Risk Re-Assessment

<!-- After tasks exist, are the risks from plan.md still accurate? New ones surfaced? -->

- **Plan risk #1:** Still valid? Mitigated by task X?
- **New risk:** ...

## 6. Estimated Cost

<!-- Rough AI-time and token estimate. -->

- **Tasks:** N parallel + M sequential
- **AI-time estimate:** ~X minutes (1 AI hr = 5 human hr)
- **Token budget estimate:** ~Y tokens across all engineers
- **Model mix:** N tasks on sonnet, M on opus (architect-level only)

## 7. Recommendation

**GO / NO-GO / REVISE**

**Reasoning:** ...

**If REVISE:** Required changes:
- [ ] ...
- [ ] ...

---

**Approval:**
- [ ] Recommendation accepted by human
- [ ] All gaps resolved before /implement
