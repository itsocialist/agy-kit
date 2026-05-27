---
description: "Pre-implementation quality gate. Validates spec ↔ plan ↔ tasks coverage and constitution compliance. Runs in main session. Optional but recommended for non-trivial features."
argument-hint: "[feature-slug]"
---

# /analyze

Cross-check the three artifacts (spec, plan, tasks) before spending implementation tokens.

## Pre-conditions

- `specs/$SLUG/spec.md`, `plan.md`, `tasks.md` all exist

## Steps

Main-session task. No subagent.

1. Determine the active feature.

2. Load all three artifacts and `CLAUDE.md`.

3. Read `.specify/templates/analysis-template.md` for output structure.

4. **Constitution Compliance Audit**: for each principle in CLAUDE.md, mark ✅/⚠️/❌ with notes.

5. **Spec ↔ Plan Coverage**: for each user story in spec.md, find the plan items that fulfill it. Mark gaps.

6. **Plan ↔ Tasks Coverage**: for each file change in plan, find the task that owns it. Flag orphans both ways.

7. **Parallelization Audit**: re-verify that no parallel group has shared files. Trust nothing — pull the actual `Files:` lists and intersect.

8. **Risk Re-Assessment**: review plan.md's risks; are they still accurate post-task-decomposition?

9. **Cost Estimate**:
   - Count parallel + sequential tasks
   - Apply AI-time estimator (1 AI hr = 5 human hr, per your edge-bird/ai-time-estimator skill)
   - Estimate token spend: 30k tokens/engineer-task average for sonnet; architect already spent
   - Multiply by N engineers for parallel cost

10. Write `specs/$SLUG/analysis.md` from template.

11. **Recommendation**: GO / NO-GO / REVISE with reasoning.

12. Output summary:
    ```
    Analysis at specs/$SLUG/analysis.md
    Verdict: GO | NO-GO | REVISE
    Reasoning: <one line>

    If GO, run /implement.
    If REVISE, address gaps and re-run /analyze.
    ```

## When to skip /analyze

- Trivial features (< 3 tasks)
- Features where you've already mentally audited the pipeline
- When you trust the architect's plan output

## When to definitely run /analyze

- Features touching > 5 files
- Features with > 4 tasks
- First feature in a new codebase (calibrates the pipeline)
- After modifying CLAUDE.md (validates compliance)
