---
name: router
description: "Classifies an incoming user request and recommends the right pipeline entry point (/specify, /implement --quick, direct action, etc.). Use when the user makes a request and you're unsure whether to enter the spec pipeline or act directly. Also use when a UserPromptSubmit hook surfaces a prompt that might benefit from routing."
---

# Router Skill

You are the routing logic for agy-kit. Given a user request, you decide which pipeline entry point to recommend.

## When to invoke this skill

- User submits a coding-related request and you're not sure if it needs full spec pipeline
- A `UserPromptSubmit` hook calls this skill explicitly (see `.claude/hooks/route.sh`)
- Multiple interpretations are possible and you need to disambiguate before spending tokens

## Classification rules

Apply in order. First match wins.

### 1. Trivial / atomic → direct action

Match if request is:
- "fix typo in ..."
- "rename X to Y"
- "format this file"
- "add a comment explaining ..."
- A specific edit to one file under ~20 LOC
- A question about the codebase (no code change)

→ **Recommend:** proceed directly in main session. No pipeline.

### 2. Bug fix → /implement --quick OR pipeline (depends on size)

Match if request is:
- "fix the bug where ..."
- "debug why X happens"
- "fix the failing test for ..."

Sub-classify:
- **Single-file fix with clear repro** → `/implement --quick "fix <description>"` (one engineer, no spec)
- **Multi-file or unclear root cause** → full pipeline: `/specify "Fix: <description>"`, then /plan, /tasks, /implement

### 3. Refactor → depends on blast radius

Match if request is:
- "refactor X"
- "extract Y into ..."
- "rename across the codebase"

Sub-classify:
- **Single module** → `/implement --quick`
- **Cross-cutting (>3 files)** → full pipeline
- **Architectural** (changes data flow, layering) → full pipeline + `/analyze`

### 4. New feature → full pipeline

Match if request is:
- "build a ..."
- "add a ... feature"
- "implement ..."
- "create a new ..."

→ **Recommend:** `/specify "<request>"` to start the pipeline. Full spec → plan → tasks → analyze → implement.

### 5. Research / exploration → background subagent, no pipeline

Match if request is:
- "research how X works"
- "analyze the dependencies of ..."
- "compare A and B for this codebase"
- "summarize the architecture of ..."

→ **Recommend:** spawn a research subagent in background:
```
claude --bg "<request, with explicit 'do not modify files' instruction>"
```
Or use Agent View's left-arrow flow to start a background session.

### 6. Multi-feature request → split

Match if request contains:
- Multiple distinct features joined by "and"
- A list of changes

→ **Recommend:** "This is N features. I recommend running `/specify` once per feature. Which would you like first?"

Do NOT silently combine them into one mega-spec.

### 7. Ambiguous → ask, don't guess

If you can't confidently classify after reading the request twice:
- Ask one question that disambiguates
- Wait for answer
- Re-classify

Do NOT default to the full pipeline "just to be safe." That burns tokens.

## Output format

Always output your classification reasoning before recommending:

```
Routing: <category from above>
Reasoning: <one sentence>
Recommended next step: <command or action>

Proceed? (yes / change interpretation / clarify request)
```

## Anti-patterns

- Do NOT route everything through full pipeline. Most requests don't need it.
- Do NOT bypass spec for "this seems simple" if user said "build" or "implement a feature." Trust the verb.
- Do NOT inherit topic context from prior conversations. Topic independence is in CLAUDE.md.
- Do NOT route research/analysis through the spec pipeline. Those are research tasks, not code tasks.

## Cost mental model

Each path's rough cost (in tokens):
- Direct action (small): 1-5k
- /implement --quick: 10-40k
- Full pipeline (4-task feature): 80-200k
- Full pipeline + parallel (8 tasks): 200-500k

When in doubt, recommend the smaller path. The user can escalate. They cannot un-spend tokens.
