---
description: "Generate plan.md from an approved spec.md. Invokes the architect subagent (opus). Second phase of the pipeline."
argument-hint: "[feature-slug] (defaults to current feature branch)"
---

# /plan

Generate a technical plan from an approved spec.

## Pre-conditions

- `specs/$SLUG/spec.md` exists
- spec.md "Approval" section is marked complete (or human confirms approval in chat)
- No `specs/$SLUG/plan.md` exists yet (or user wants to regenerate — confirm first)

## Steps

1. Determine the active feature (same logic as /clarify).

2. **Read the spec aloud** (summarize back to user in 2-3 lines) to confirm understanding before spending opus tokens. If user disagrees, STOP.

3. **Invoke the `architect` subagent** with:
   - Input: `specs/$SLUG/spec.md`
   - Output path: `specs/$SLUG/plan.md`
   - Template: `.specify/templates/plan-template.md`

4. The architect will:
   - Read CLAUDE.md (tech stack, conventions)
   - Read spec.md end-to-end
   - Map the codebase blast radius (10-15 tool calls)
   - Make architecture decisions with justification
   - Identify parallelization groups
   - Run constitution check
   - Write plan.md

5. After architect completes, output:
   ```
   Plan at specs/$SLUG/plan.md
   N parallel groups identified.
   M files will change.
   Estimated cost: <opus + sonnet breakdown if computable>

   Review and approve, then run /tasks.
   ```

## Cost warning

The architect runs on opus. Each invocation costs significantly more than other agents. The orchestrator should:
- Run /plan once per feature (not iteratively)
- Cache architecture decisions in agent-memory for future reference
- If user wants major plan revisions, prefer editing plan.md directly with main session (sonnet) rather than re-invoking architect

## Stop conditions

- spec.md missing or unapproved: "Cannot plan without approved spec. Run /specify first."
- plan.md already exists: "Overwrite plan.md, or edit it directly?"
