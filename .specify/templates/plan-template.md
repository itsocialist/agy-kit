# Plan: [FEATURE_NAME]

**Status:** Draft | Approved
**Spec:** `specs/[feature-slug]/spec.md`
**Created:** [DATE]
**Architect:** [AGENT-NAME or human]

---

## 1. Approach Summary

<!-- 3-5 sentences. The technical strategy in plain language. -->

## 2. Architecture Decisions

<!-- For each non-obvious choice: what, alternatives considered, why this one. -->

### AD-1: [Decision name]
- **Choice:** ...
- **Alternatives:** ...
- **Rationale:** ...
- **Tradeoff:** ...

### AD-2: ...

## 3. File Changes

<!-- Every file the implementation will touch, with intent. -->

| File | Change Type | Reason |
|---|---|---|
| `src/foo.ts` | Create | New module for X |
| `src/bar.ts` | Modify | Add Y handler |
| `tests/foo.test.ts` | Create | Unit tests |

## 4. Data Model Changes

<!-- Schema, types, migrations. Omit if none. -->

```typescript
// Example
interface NewType {
  id: string;
  // ...
}
```

## 5. API / Interface Changes

<!-- Public surface area. Breaking? Versioned? -->

- **New:** `POST /api/v1/foo` → ...
- **Modified:** `GET /api/v1/bar` → ...
- **Breaking:** None | List

## 6. Dependencies

<!-- New libraries, services, env vars. -->

- **npm:** `package-name@version` — for X
- **env:** `NEW_VAR` — for Y
- **service:** Z — for W

## 7. Risks & Mitigations

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| ... | Low/Med/High | Low/Med/High | ... |

## 8. Rollout Plan

<!-- How does this ship? Feature flag? Migration? Direct? -->

## 9. Constitution Check

<!-- Does this plan respect every principle in CLAUDE.md? -->

- [ ] Spec-before-code: spec.md exists and is approved
- [ ] Tech stack matches CLAUDE.md
- [ ] No new principles introduced without explicit constitution update
- [ ] Test framework aligned

## 10. Parallelization Hint

<!-- Tells /tasks how to split work. -->

**Parallel-safe groups:**
- Group A (independent): file1, file2
- Group B (depends on A): file3, file4

**Strictly sequential:** ...

---

**Approval:**
- [ ] Human approved
- [ ] Constitution check passes
- [ ] All architecture decisions justified
