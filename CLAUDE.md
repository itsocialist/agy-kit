# Project Constitution (agy-kit)

This project uses **agy-kit** — an Antigravity-style spec-driven workflow running on Claude Code.

## Operating Principles (non-negotiable)

1. **Spec-before-code.** No production code is written until a `spec.md` and `tasks.md` exist for the work. Bug fixes under 20 LOC and pure refactors of single files are exempt.
2. **Artifacts over chat.** All planning lives in markdown files under `specs/<feature>/`. Reviewable, versionable, comment-able.
3. **One task at a time per engineer.** Engineers implement one numbered task from `tasks.md` per worktree. No drift.
4. **Anti-validation.** Push back, name tradeoffs, ask disconfirming questions. No enthusiasm loops. Truth over comfort.
5. **Topic independence.** Do NOT auto-correlate new requests to prior projects unless explicitly asked. Treat each new request as independent by default.
6. **Novelty check.** Before claiming a pattern is novel, search prior art. Separate "useful to you" from "new to the world."

## Phase Gates

A feature flows through these phases. Each produces a reviewable artifact under `specs/<feature>/`:

| Phase | Command | Output | Approval Required |
|---|---|---|---|
| Specify | `/specify <feature>` | `spec.md` | Yes |
| Clarify (optional) | `/clarify` | revised `spec.md` | Yes |
| Plan | `/plan` | `plan.md` | Yes |
| Tasks | `/tasks` | `tasks.md` | Yes |
| Analyze (optional) | `/analyze` | `analysis.md` | Auto if no conflicts |
| Implement | `/implement` | code + `RESULTS.md` per worktree | Per-task |

**Never skip phases.** If a request needs more rigor, route through `/specify`. If it's trivial, use `--quick` flag (documented in `/implement`).

## Subagent Routing Rules

The orchestrator (`/implement` skill) uses these rules to dispatch work:

**Parallel dispatch** (ALL conditions must be met):
- 3+ unrelated tasks or independent domains
- No shared state between tasks
- Clear file boundaries with no overlap
- Each engineer gets `isolation: "worktree"`

**Sequential dispatch** (ANY condition triggers):
- Tasks have dependencies (B needs output from A)
- Shared files or state (merge conflict risk)
- Unclear scope (need to understand before proceeding)

**Background dispatch**:
- Research, analysis, or test runs (not file modifications)
- Results aren't blocking your current work
- Spawn with `claude --bg` or `/bg`

## Model Routing (cost control)

Default model assignments — override per-task only with justification:

| Role | Model | Why |
|---|---|---|
| Main orchestrator | sonnet | Reasoning + cost balance |
| `pm` (specs) | sonnet | Structured writing |
| `architect` (plans) | opus | Heavy reasoning, codebase comprehension |
| `engineer` (code) | sonnet | Bulk of work, cost-sensitive |
| `reviewer` | sonnet | Review needs nuance |
| `qa` (tests) | sonnet | Test logic |
| `devops` (mechanical) | haiku | Cheap, deterministic |

Set `CLAUDE_CODE_SUBAGENT_MODEL` env var to override the default subagent model.

## Tech Stack & Conventions

<!-- Fill these in per-project. The orchestrator reads them. -->

- **Language(s):** [TBD per project]
- **Test framework:** [TBD per project]
- **Lint/format:** [TBD per project]
- **Branch strategy:** Engineers work in `.claude/worktrees/<task-id>/`; reviewer merges to `main`.
- **Commit convention:** Conventional Commits (feat:, fix:, refactor:, etc.)

## Quality Gates (enforced by hooks)

- **PreToolUse on Write/Edit** → block if file matches `.env*`, `*.key`, `*.pem`, `secrets/**`
- **PostToolUse on Write/Edit** → auto-run linter; failures bounce to engineer
- **SubagentStop** → auto-invoke `reviewer` on engineer subagents
- **Stop** → block main session exit if any background subagent is still running

## Reading Order for Subagents

Every subagent's first action is to read:
1. This file (`CLAUDE.md`)
2. `specs/<current-feature>/` if one is active
3. Their own memory dir at `.claude/agent-memory/<agent-name>/`

## Pointers

- Spec templates: `.specify/templates/`
- Subagent definitions: `.claude/agents/`
- Slash commands: `.claude/commands/`
- Hooks: `.claude/hooks/`
- Orchestrator: `.claude/skills/implement/SKILL.md`
- Router: `.claude/skills/router/SKILL.md`
- Active specs: `specs/`
- Worktrees: `.claude/worktrees/` (gitignored)
