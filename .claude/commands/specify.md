---
description: "Draft a spec for a new feature. Invokes the PM subagent. First phase of the agy-kit spec-driven pipeline."
argument-hint: "<feature description>"
---

# /specify

Start the spec-driven pipeline for a new feature.

## Steps

1. Compute a feature slug from `$ARGUMENTS`:
   - Lowercase, dashes for spaces, no special chars
   - Example: "Add OAuth login" → `add-oauth-login`

2. Create the feature directory:
   ```bash
   FEATURE_SLUG="<computed-slug>"
   mkdir -p specs/$FEATURE_SLUG
   ```

3. Create a feature branch (optional, but recommended):
   ```bash
   git checkout -b spec/$FEATURE_SLUG 2>/dev/null || git checkout spec/$FEATURE_SLUG
   ```

4. **Invoke the `pm` subagent** with the following context:
   - Feature request: `$ARGUMENTS`
   - Output path: `specs/$FEATURE_SLUG/spec.md`
   - Template: `.specify/templates/spec-template.md`

5. The PM subagent will:
   - Read CLAUDE.md
   - Scout the codebase briefly
   - Ask up to 3 clarifying questions
   - Wait for human answers
   - Draft `spec.md` from the template

6. After PM completes, output:
   ```
   Spec drafted at specs/$FEATURE_SLUG/spec.md
   Review and approve, then run /clarify (if questions remain) or /plan.
   ```

## Stop conditions

- If `$ARGUMENTS` is empty: respond "Usage: /specify <feature description>"
- If a spec for this slug already exists: ask "Overwrite, append, or cancel?"
- If PM asks clarifying questions: STOP — user must answer before continuing.
