---
description: "Re-run PM subagent against an existing spec.md to surface and resolve ambiguities. Optional quality gate before /plan."
argument-hint: "[feature-slug] (defaults to current feature branch)"
---

# /clarify

Quality gate: re-runs the PM subagent against an existing `spec.md` looking for unresolved ambiguities.

## Steps

1. Determine the active feature:
   - If `$ARGUMENTS` provided, use as slug
   - Else, infer from current branch (`spec/<slug>` or `feat/<slug>`)
   - Else, ask user which feature

2. Confirm `specs/$SLUG/spec.md` exists. If not: error.

3. **Invoke the `pm` subagent** with:
   - Mode: "clarify" (not "draft")
   - Input: existing `specs/$SLUG/spec.md`
   - Task: Audit Section 7 (Open Questions) and the spec body for ambiguity. Surface up to 5 new questions OR confirm spec is clear.

4. PM will either:
   - Output a list of new clarifying questions (STOP, wait for human)
   - Output "Spec is clear, ready for /plan"
   - Revise spec.md inline if user has provided answers in the conversation

5. After PM completes, output the verdict.

## Stop conditions

- If no spec exists for the slug: "No spec found at specs/$SLUG/spec.md. Run /specify first."
- If PM has questions: STOP, do not advance to /plan.
