# agy-kit

**Antigravity-style spec-driven multi-agent workflow for Claude Code.**

Designed to give Claude Code the Antigravity feel without the Antigravity token burn.

---

## What this is

A drop-in kit that turns Claude Code into a spec-driven, auto-spawning, parallel-agent build system. You get:

- **Constitution** (`CLAUDE.md`) — the operating principles every agent reads
- **5 spec-driven slash commands** (`/specify`, `/clarify`, `/plan`, `/tasks`, `/analyze`, `/implement`)
- **6 specialized subagents** (pm, architect, engineer, reviewer, qa, devops) with proper model routing
- **An orchestrator skill** that dispatches parallel engineers in git worktrees
- **A router skill** that classifies prompts and recommends the right pipeline
- **5 hooks** (route, protect-secrets, post-edit-lint, auto-review, check-background) for deterministic enforcement
- **Spec-Kit-derived templates** for spec, plan, tasks, analysis artifacts

The goal: feel like Antigravity (artifacts, Agent Manager, autonomous parallel agents) on your Claude Code Max subscription.

---

## Why this exists

Antigravity burned through tokens. This kit lets you run the same workflow on Claude Code's existing primitives:

- **Subagents** → Antigravity's `agents.md` personas
- **Skills** → Antigravity's `skills/` progressive disclosure
- **Slash commands** → Antigravity's `workflows/` macros
- **Worktrees + background subagents** → Antigravity's Agent Manager parallelism
- **Plan mode artifacts** → Antigravity's reviewable Artifacts
- **Agent View (`claude agents`)** → Antigravity's Agent Manager surface
- **Hooks** → Deterministic enforcement (Antigravity has none of this — this is better)

No Antigravity binary. No Gemini quota. Your Claude Code Max subscription does the work.

---

## Requirements

- **Claude Code v2.1.139 or later** (for Agent View and `/goal`)
- **Claude Pro, Max, Team, Enterprise, or API plan** (Agent View is not on Free)
- **git** with worktree support (any git ≥ 2.5)
- **bash 4+**, **jq**, **standard Unix utilities**
- **Optional but recommended:** ripgrep, ruff/eslint/gofmt depending on your stack

Verify:
```bash
claude --version             # need v2.1.139+
git --version                # need 2.5+
jq --version                 # need any
```

---

## Install

### Option A — Global install (recommended)

One-time setup. Gives you the `agy` command anywhere on your system.

```bash
# 1. Unzip the kit
unzip agy-kit.zip
cd agy-kit

# 2. Run the global bootstrap (installs kit to ~/.agy-kit/ and agy command to ~/.local/bin/)
./bootstrap-global.sh

# 3. Restart your shell or source your rc file
source ~/.zshrc   # or ~/.bashrc

# 4. Verify
agy version
agy doctor
```

Then for every project:

```bash
cd ~/projects/your-project
agy install        # deploys the kit into this project
vim CLAUDE.md      # fill in Tech Stack & Conventions
agy specify "your first feature"
```

### Option B — Per-project install (no global command)

If you don't want the `agy` command globally:

```bash
unzip agy-kit.zip
./agy-kit/install.sh /path/to/your/project
```

Then run pipeline phases via Claude Code's slash commands directly:

```bash
cd /path/to/your/project
export CLAUDE_CODE_SUBAGENT_MODEL=claude-sonnet-4-5-20250929
claude
> /specify "your feature"
```

### What install does

1. Copies `CLAUDE.md` to your project root (skips if you already have one — saves as `.agy-new` for review)
2. Drops 6 subagents into `.claude/agents/`
3. Drops 6 slash commands into `.claude/commands/`
4. Drops 6 hooks into `.claude/hooks/` (chmod +x'd)
5. Drops orchestrator + router skills into `.claude/skills/`
6. Drops hook-wiring into `.claude/settings.json` (merge manually if exists)
7. Drops Spec-Kit templates into `.specify/templates/`
8. Appends `.claude/worktrees/`, `.claude/agent-memory/`, `.claude/settings.local.json` to `.gitignore`

After install, **edit `CLAUDE.md`** — fill in the "Tech Stack & Conventions" section for your project. The architect and engineer agents read this. Run `agy doctor` to check.

---

## The `agy` command

If you installed globally, you get a wrapper command. Subcommands:

### Setup
```
agy bootstrap <kit.zip>     One-time: install kit globally to ~/.agy-kit/
agy install                 Deploy kit into the current project
agy migrate                 Translate an Antigravity project to Claude Code
agy update                  Re-deploy kit (preserves customizations)
agy uninstall               Remove agy files from current project
```

### Workflow
```
agy specify <description>   Start the spec pipeline for a feature
agy clarify [slug]          Run PM against existing spec to surface ambiguity
agy plan [slug]             Generate plan.md from spec (uses opus)
agy tasks [slug]            Generate tasks.md from plan
agy analyze [slug]          Quality gate: validate spec ↔ plan ↔ tasks
agy implement [slug]        Dispatch engineers (the big one)
agy quick <description>     One-engineer fast path, no spec
```

### Inspection
```
agy status                  Show kit status for current project
agy features                List features in specs/ with phase progress
agy agents                  Open Claude Code's Agent View (shortcut)
agy doctor                  Diagnose setup problems
agy config                  Show effective configuration
```

### Maintenance
```
agy clean                   Remove stale worktrees (interactive)
agy clean --force           Remove ALL worktrees without prompt
agy clean --approved        Remove only approved (merged) worktrees
```

All `agy` workflow commands automatically:
- Set `CLAUDE_CODE_SUBAGENT_MODEL` to sonnet (cost control)
- Set `CLAUDE_CODE_FORK_SUBAGENT=1` (enables worktree subagents)
- Pass `--max-parallel 3` to `/implement` by default
- Verify you're inside an agy-kit project (errors clearly if not)

Override defaults via env vars:
```bash
export AGY_SUBAGENT_MODEL=claude-opus-4-7   # use opus for engineers (expensive)
export AGY_MAX_PARALLEL=5                    # 5 parallel engineers
export AGY_KIT_HOME=/opt/agy-kit             # custom kit location
```

---

## Usage

### Full pipeline (recommended for non-trivial features)

```bash
agy specify "add OAuth login with Google and GitHub providers"
# PM subagent asks clarifying questions
# You answer
# PM writes specs/add-oauth-login/spec.md
# Review, approve

agy plan
# Architect subagent (opus) reads spec, maps codebase, writes plan.md
# Review, approve

agy tasks
# Main session converts plan → numbered tasks.md with parallelization groups
# Review, approve

agy analyze
# (Optional) cross-checks spec ↔ plan ↔ tasks, runs constitution check
# Approve or revise

agy implement
# Orchestrator dispatches engineers in parallel worktrees
# Watch in Agent View: agy agents
# SubagentStop hook auto-invokes reviewer on each completion
# Approved tasks auto-merge to main
# QA subagent runs at the end
```

### Quick path (trivial fixes)

```bash
agy quick "fix the typo in src/login.ts line 42"
# Single engineer, no spec, no plan
```

### Background research (no code changes)

```bash
claude --bg "research how Postgres advisory locks work in our codebase"
# Returns to Agent View when done; doesn't block your main session
```

### Monitor progress

```bash
agy agents          # Opens Agent View (or use Claude Code's claude agents directly)
agy status          # One-shot summary of current project state
agy features        # All features in specs/ with phase progress
```

### Without `agy` (raw Claude Code)

If you skipped the global install, every command is still available as a slash command inside `claude`:

```bash
cd /path/to/project
export CLAUDE_CODE_SUBAGENT_MODEL=claude-sonnet-4-5-20250929
claude
> /specify add OAuth login...
> /plan
> /tasks
> /implement --max-parallel 3
```

---

## Migrating from Antigravity

If you have an existing Antigravity project, `agy migrate` translates its `.agent/`, `GEMINI.md`, skills, workflows, and accumulated memory into Claude Code / agy-kit format. **Non-destructive** — your Antigravity files stay in place; the migrator writes Claude Code equivalents alongside them.

### What gets migrated

| Source (Antigravity) | Destination (Claude Code) |
|---|---|
| `GEMINI.md` / `AGENTS.md` | `CLAUDE.md` (merged with kit defaults) |
| `.agent/rules/*.md` | `CLAUDE.md` (appended sections) |
| `.agent/agents.md` | `.claude/agents/*.md` (one file per persona) |
| `.agent/agents/*.md` | `.claude/agents/*.md` (frontmatter rewritten) |
| `.agent/skills/<name>/SKILL.md` | `.claude/skills/<name>/SKILL.md` |
| `.agent/skills/<name>.md` (flat) | `.claude/skills/<name>/SKILL.md` |
| `.agent/workflows/*.md` | `.claude/commands/*.md` |
| `MEMORY.md`, `memory/`, `.agent/memory/` | `.claude/agent-memory/imported/` |
| `.agent/.shared/*` | `.claude/agent-memory/imported/shared/` |
| `specs/`, `.specify/` | preserved as-is (already compatible) |

### Translations applied automatically

- **Tool names** normalized: `read_file` → `Read`, `write_file` → `Write`, `run_command` → `Bash`, `grep_search` → `Grep`, `list_files` → `Glob`, etc.
- **Frontmatter fields** mapped: `when_to_use` → `description`, `trigger` → `description`, `uses_tools` → `tools`, `persona`/`role` → `name`, `gemini_model` → `model`
- **Antigravity-only fields** dropped: `scope`, `visibility`, `tier`, `gemini_config`
- **Model references** mapped: `gemini-3-pro` → `claude-opus-4-7`, `gemini-3-flash` → `claude-sonnet-4-5`
- **Antigravity-specific tools** (`browse`, `screenshot`, `vision`, `view_image`) are **preserved in content but flagged** for manual review — Claude Code has no direct equivalents, but you can wire MCP servers (Playwright MCP, Claude in Chrome) for similar capability

### Usage

```bash
cd /path/to/your/antigravity-project

# 1. Dry-run first to see the plan (writes nothing)
agy migrate

# Review the proposed actions and flagged items. Then:

# 2a. Stage outputs as .agy-migrated files for manual review/merge
agy migrate --stage

# OR

# 2b. Write directly to final destinations
agy migrate --apply

# If conflicts exist (files already at destination):
agy migrate --apply --force    # overwrite without prompting
```

After migration, `MIGRATION_REPORT.md` is written summarizing every action and flagging items that need manual review (typically references to `browse`/`screenshot`/`vision`).

### Recommended workflow

```bash
# 1. Sanity check the source
cd ~/projects/my-antigravity-project
ls -la .agent/ memory/ GEMINI.md 2>/dev/null

# 2. Dry-run, read the plan, fix anything obvious in the source first
agy migrate

# 3. Stage for safety
agy migrate --stage

# 4. Diff each .agy-migrated file against any existing equivalent
# (e.g. if you already had a CLAUDE.md from agy install)
diff CLAUDE.md CLAUDE.md.agy-migrated

# 5. Promote files you're happy with
mv CLAUDE.md.agy-migrated CLAUDE.md
# repeat for each .agy-migrated file you accept

# 6. Run doctor to verify
agy doctor

# 7. Address the flagged items (browse/vision/etc.) by either:
#    - Removing references that don't apply to your Claude Code workflow
#    - Wiring MCP equivalents (Claude in Chrome MCP for browse, Playwright MCP, etc.)
```

### What doesn't migrate

- **Active Antigravity sessions** (in-progress agent state) — those are runtime, not artifacts
- **Antigravity's "Manager View" specifics** — Claude Code's Agent View is the equivalent, but you access it differently
- **Gemini-specific prompt engineering** — Gemini-tuned prompts may underperform on Claude; review and adjust personas
- **`.agent/` plugin configurations** that depend on Antigravity-only binaries

---

## Architecture

```
your-project/
├── CLAUDE.md                        # Constitution (edit per-project)
├── .claude/
│   ├── settings.json                # Hook wiring
│   ├── agents/                      # 6 subagent definitions
│   │   ├── pm.md          (sonnet)
│   │   ├── architect.md   (opus)
│   │   ├── engineer.md    (sonnet, isolation: worktree)
│   │   ├── reviewer.md    (sonnet)
│   │   ├── qa.md          (sonnet)
│   │   └── devops.md      (haiku)
│   ├── commands/                    # Slash command macros
│   │   ├── specify.md
│   │   ├── clarify.md
│   │   ├── plan.md
│   │   ├── tasks.md
│   │   ├── analyze.md
│   │   └── implement.md
│   ├── hooks/                       # Deterministic enforcement
│   │   ├── route.sh                 # UserPromptSubmit: classify & hint
│   │   ├── protect-secrets.sh       # PreToolUse: block secret writes
│   │   ├── post-edit-lint.sh        # PostToolUse: auto-lint
│   │   ├── auto-review.sh           # SubagentStop: spawn reviewer
│   │   ├── check-background.sh      # Stop: block exit on active engineers
│   │   └── cleanup-worktrees.sh     # Utility
│   ├── skills/
│   │   ├── implement/SKILL.md       # The orchestrator
│   │   └── router/SKILL.md          # Prompt classification
│   ├── agent-memory/                # (gitignored) per-agent learning
│   └── worktrees/                   # (gitignored) parallel engineer workspaces
├── .specify/templates/              # Spec/plan/tasks/analysis templates
│   ├── spec-template.md
│   ├── plan-template.md
│   ├── tasks-template.md
│   └── analysis-template.md
└── specs/                           # Per-feature artifacts
    └── add-oauth-login/
        ├── spec.md
        ├── plan.md
        ├── tasks.md
        ├── analysis.md
        └── QA_REPORT.md
```

---

## Cost discipline

This kit was built specifically because Antigravity was burning your tokens. Defaults are tuned for cost:

| Lever | Default | Why |
|---|---|---|
| `--max-parallel` in /implement | 3 | Caps concurrent token burn |
| Engineer model | sonnet | Bulk of work; sonnet is the sweet spot |
| Architect model | opus | Heavy reasoning, but ONE invocation per /plan |
| DevOps model | haiku | Cheap, mechanical work |
| QA model | sonnet | Needs reasoning on test design |
| Subagent isolation | `worktree` | Their tool calls don't bloat your main context |
| Background dispatch | default ON | Engineers don't block you; quota burns in parallel but visibility is centralized |
| Memory caching | enabled per-agent | Don't re-discover codebase patterns each run |

**Realistic cost per pipeline run** (5-task feature, full pipeline):
- /specify (pm, sonnet): ~5-15k tokens
- /plan (architect, opus): ~20-60k tokens — biggest single cost
- /tasks (main, sonnet): ~5-10k tokens
- /analyze (main, sonnet): ~5-15k tokens
- /implement (5 engineers + 5 reviews + 1 qa, sonnet): ~100-300k tokens

**Total: ~135-400k tokens per feature**, spread across runs. On Max 5x ($100/mo) this is comfortably affordable for daily use. On Antigravity, the equivalent burned through your quota in hours.

---

## Tuning levers

### Cut cost further

- Set `--max-parallel 1` to run engineers sequentially (slower, same total tokens, lower peak burn)
- Skip `/analyze` for small features
- Hand-write `plan.md` instead of running `/plan` (skip opus entirely)
- Override `architect` model to sonnet in `.claude/agents/architect.md` frontmatter (lower quality plans but cheaper)

### Increase speed

- Set `--max-parallel 5` or 7 (burns quota faster but parallelizes more)
- Set `permissions.defaultMode: "auto"` in `.claude/settings.json` for the auto-approve mode (Team/Enterprise/API only)
- Pre-warm subagent memory by running a no-op feature first (architect caches codebase map)

### Increase rigor

- Always run `/clarify` after `/specify`
- Always run `/analyze` before `/implement`
- Set max-retries on rejection to 1 instead of 2 (forces tighter feedback)

---

## Known sharp edges

These I want you to know about up front, not discover the hard way:

1. **`isolation: "worktree"` in subagent frontmatter is experimental** as of Claude Code v2.1.x. May require `CLAUDE_CODE_FORK_SUBAGENT=1` in your environment. Test with one engineer first. If it fails, fall back to spawning each engineer manually with `claude --bg --worktree <name> "<task>"` — the orchestrator skill can be edited to do this.

2. **The auto-review hook can't directly spawn a subagent** — it injects context telling the main session to spawn one. If you exit the main session before the next turn, the reviewer never spawns. The `check-background.sh` Stop hook prevents this, but if you `kill -9` Claude Code, worktrees can be left orphaned. Run `./.claude/hooks/cleanup-worktrees.sh` to recover.

3. **Quota math is brutal at scale.** 5 parallel engineers = 5x quota burn during that window. The kit caps at 3 by default. Don't override without watching `/extra-usage`.

4. **The router hook is advisory, not blocking.** Claude can ignore the hint. This is intentional — deterministic hooks are great for safety, not for forcing routing decisions. If you find Claude consistently ignoring routes, tighten the patterns in `route.sh`.

5. **Subagent memory grows unbounded** under `.claude/agent-memory/`. Periodically review and trim. A future kit version will include a `/agent-memory-prune` command.

6. **Spec-Kit drift.** The templates in `.specify/templates/` are derived from GitHub Spec-Kit conventions but adapted for this pipeline. If you also use Spec-Kit directly elsewhere, expect minor format differences.

---

## Troubleshooting

**"Subagent 'engineer' not found"**
→ Check `.claude/agents/engineer.md` exists and has valid YAML frontmatter. Run `claude` and try `/agents` to list available subagents.

**"git worktree add: fatal: '...' already exists"**
→ Stale worktree from a previous run. `./.claude/hooks/cleanup-worktrees.sh --force`.

**Reviewer never spawns after engineer completes**
→ Check `.claude/hooks/auto-review.sh` is executable. Check `.claude/settings.json` includes the `SubagentStop` hook entry. Check the engineer's final message includes "RESULTS.md at <path>" — the hook parses this.

**Hook scripts don't run on Windows**
→ The shell hooks assume bash. On Windows, install Git Bash or WSL, or port the hooks to PowerShell.

**`/implement` spawns engineers but they don't make changes**
→ Engineer subagents may be blocked by `protect-secrets.sh` if they try to write to a sensitive path. Check `.claude/hooks/protect-secrets.sh` patterns. Or check that `CLAUDE.md` "Tech Stack & Conventions" section is filled in — engineers can't infer build/lint commands from an empty section.

**Architect plan looks generic / not codebase-specific**
→ Make sure `CLAUDE.md` "Tech Stack & Conventions" is detailed. Architect reads it. Also seed `.claude/agent-memory/architect/` with a one-time codebase map for big repos.

---

## Customization

This is a starting point. Edit aggressively:

- **`CLAUDE.md`** — your principles, your stack
- **`.claude/agents/*.md`** — adjust personalities, models, tool access per your project
- **`.claude/commands/*.md`** — add custom slash commands (`/deploy`, `/release-notes`, etc.)
- **`.claude/hooks/*.sh`** — add per-project enforcement (license checks, naming conventions, etc.)
- **`.specify/templates/*.md`** — adjust artifact shape to fit your team conventions

The kit is intentionally minimal. Don't be precious about it.

---

## Credits

- **Antigravity** (Google DeepMind) — the workflow this kit emulates
- **GitHub Spec-Kit** — the spec-driven framework this kit borrows templates from
- **waveupHQ/spec-kit-antigravity, vudovn/ag-kit** — community kits that proved the patterns
- **Anthropic Claude Code team** — for shipping Agent View, hooks, subagents, skills, worktrees on May 11, 2026

The kit is yours. No license, no attribution required. Ship it.

The kit is yours. No license, no attribution required. Ship it.
