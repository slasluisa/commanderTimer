# User Needs Research Skill — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Create a Claude Code skill that researches user needs for CommanderTimer by analyzing the codebase, web discussions, and competitor apps, producing a prioritized recommendation list with evidence.

**Architecture:** A single SKILL.md file defines the skill's trigger, process (4 phases: codebase analysis, user research, competitor analysis, synthesis), and output format. The skill uses existing Claude Code tools (Read, Glob, Grep, WebSearch, WebFetch, Write, Agent). No custom scripts needed.

**Tech Stack:** Claude Code skill system (SKILL.md with YAML frontmatter), Markdown output

---

## File Map

| Action | File | Responsibility |
|--------|------|----------------|
| Create | `user-needs-research/SKILL.md` | Skill definition — trigger, process, output format |
| Create | `docs/superpowers/research/.gitkeep` | Ensure output directory exists in repo |

---

### Task 1: Create the output directory

**Files:**
- Create: `docs/superpowers/research/.gitkeep`

- [ ] **Step 1: Create the research output directory**

```bash
mkdir -p docs/superpowers/research
touch docs/superpowers/research/.gitkeep
```

- [ ] **Step 2: Commit**

```bash
git add docs/superpowers/research/.gitkeep
git commit -m "chore: add research output directory"
```

---

### Task 2: Write the SKILL.md

**Files:**
- Create: `user-needs-research/SKILL.md`

- [ ] **Step 1: Create the skill directory**

```bash
mkdir -p user-needs-research
```

- [ ] **Step 2: Write SKILL.md with frontmatter and full skill body**

Create `user-needs-research/SKILL.md` with the following content:

```markdown
---
name: user-needs-research
description: Research what users need from this application by analyzing the codebase, searching web discussions (Reddit, forums, app reviews), and reviewing competitor apps. Produces a prioritized list of feature recommendations backed by evidence. Use this skill whenever the user asks to research user needs, find out what features to build next, understand what users want, do competitive analysis, analyze user pain points, or investigate feature gaps — even if they don't say "research" explicitly. Also trigger when the user asks what to build next, what's missing, or what competitors do differently.
---

# User Needs Research

Research what users need from the application being built. Analyze the codebase to understand current state, search the web for user discussions and pain points, review competitor apps, and synthesize findings into prioritized recommendations.

## Invocation

Accepts an optional focus area argument:
- No argument: broad sweep of the app's full domain
- With argument: narrow all research to that specific area (e.g., "turn timers", "commander damage UX")

Extract the focus area from the user's message. If they say `/research-needs turn timers`, the focus is "turn timers". If they just say `/research-needs`, it's a broad sweep.

## Process

Execute these four phases in order. For each phase, summarize what you found before moving to the next.

### Phase 1 — Codebase Analysis

Understand what the app currently offers so you can identify gaps.

1. Read project documentation — look for feature docs, specs, UX rules, gameplay flows, architecture docs in `docs/`
2. Read design specs in `docs/superpowers/specs/` for planned or in-progress features
3. Use Glob and Grep to scan source files (Views, Models, Stores, Services directories) to identify what's implemented
4. Identify thin areas: features with minimal UI, missing edge cases, incomplete implementations

Produce a list of **current features** and **identified gaps**. In focused mode, limit scanning to files relevant to the focus area.

### Phase 2 — User Research (Web)

Search for what users of this type of application want and complain about.

1. Identify the app's domain from the codebase analysis (e.g., "MTG Commander life tracker" for a Magic: The Gathering app)
2. Use WebSearch to find:
   - Reddit discussions about apps in this domain (feature requests, complaints, recommendations)
   - App store reviews of competing apps
   - Forum posts, blog articles, community discussions about tools in this space
3. Use WebFetch to read the most relevant pages found via search (aim for 5-10 substantive sources)
4. In focused mode, narrow all search queries to the focus area (e.g., "MTG commander turn timer complaints" not just "MTG life tracker")

Produce a list of **user pain points**, **feature requests**, and **praise**, each with source links or quotes.

### Phase 3 — Competitor Analysis

Identify what competing apps offer that this app doesn't, and vice versa.

1. From Phase 2 results, identify the top 4-6 competing apps in this domain
2. Use WebSearch and WebFetch to research their feature sets via app store listings, marketing sites, and community mentions
3. Build a feature comparison: what competitors have that this app lacks, and what this app has that competitors lack (differentiators)
4. In focused mode, narrow analysis to how competitors handle the specific focus area

Produce a **competitor feature matrix** and **gap analysis**.

### Phase 4 — Synthesis

Cross-reference all findings into a prioritized recommendation list.

1. Match user pain points (Phase 2) to codebase gaps (Phase 1) and competitor features (Phase 3)
2. For each recommendation, determine:
   - **Need:** What users want, stated as a user need
   - **Evidence:** Specific sources — Reddit thread URLs, review quotes, competitor examples
   - **Priority:** High / Medium / Low based on frequency of mention, alignment with app direction, and user impact
   - **Effort:** Small / Medium / Large based on codebase analysis
   - **Competitor coverage:** Which competing apps already address this
3. Sort by priority (High first), then by effort (Small first within same priority)
4. Discard any recommendation that lacks at least one concrete evidence source

## Output

Save the full report to `docs/superpowers/research/YYYY-MM-DD-<topic>-needs.md` where `<topic>` is the focus area in kebab-case, or "broad-sweep" if no focus was given. Use today's actual date.

Use this document structure:

```
# User Needs Research: <topic or "Broad Sweep">
**Date:** YYYY-MM-DD
**Focus:** <focus area or "None (broad sweep)">

## Current State
Summary of what the app currently offers relevant to the research scope.

## User Pain Points
Findings from web research, organized by theme. Each point includes source links/quotes.

## Competitor Landscape
Feature matrix comparing this app vs. top competitors. Gap analysis highlighting what's missing and what differentiates.

## Recommendations
Prioritized list. Each entry includes:
- **Need:** user need statement
- **Evidence:** source links, quotes
- **Priority:** High / Medium / Low with reasoning
- **Effort:** Small / Medium / Large with reasoning
- **Competitor coverage:** which competitors address this

## Sources
Numbered list of all URLs and references consulted.
```

After saving the file, present a summary of the **top 5 recommendations** in the conversation with a link to the full report.

## Scope Rules

- Every recommendation must cite at least one evidence source — no speculation
- This skill only reads and researches; it never modifies application code or creates issues
- When web search returns limited results, note this honestly rather than padding with speculation
- If the app's domain is unclear from the codebase, ask the user before proceeding
```

- [ ] **Step 3: Verify the skill file is well-formed**

Read back `user-needs-research/SKILL.md` and confirm:
- Frontmatter has `name` and `description` fields
- Description includes trigger phrases
- All four phases are documented with concrete steps
- Output format is fully specified
- No TBDs or placeholders

- [ ] **Step 4: Commit**

```bash
git add user-needs-research/SKILL.md
git commit -m "feat: add user-needs-research skill"
```

---

### Task 3: Install the skill as a local plugin

**Files:**
- Create: `user-needs-research/.claude-plugin/plugin.json`

- [ ] **Step 1: Create the plugin manifest**

Create `user-needs-research/.claude-plugin/plugin.json`:

```json
{
  "name": "user-needs-research",
  "description": "Research user needs by analyzing codebase, web discussions, and competitor apps",
  "version": "1.0.0"
}
```

- [ ] **Step 2: Move SKILL.md into the skills subdirectory**

The plugin structure requires skills to be in a `skills/` subdirectory:

```bash
mkdir -p user-needs-research/skills/user-needs-research
mv user-needs-research/SKILL.md user-needs-research/skills/user-needs-research/SKILL.md
```

- [ ] **Step 3: Install the plugin locally**

```bash
claude plugins add /Users/solomon/code/commanderTimer/user-needs-research
```

If the CLI command doesn't work, add it manually to the project's `.claude/settings.json`:

```json
{
  "permissions": {},
  "enabledPlugins": {
    "user-needs-research": true
  }
}
```

- [ ] **Step 4: Commit**

```bash
git add user-needs-research/
git commit -m "feat: package user-needs-research as local plugin"
```

---

### Task 4: Test the skill with a focused invocation

- [ ] **Step 1: Start a new Claude Code session and invoke the skill**

Run `/research-needs commander damage` to test focused mode. Verify:
- The skill triggers from the description
- Phase 1 reads codebase files correctly
- Phase 2 runs web searches and fetches results
- Phase 3 identifies competitors
- Phase 4 produces a prioritized list with evidence
- Output file is saved to `docs/superpowers/research/`

- [ ] **Step 2: Review the output file**

Check that the markdown file:
- Has the correct structure (all sections present)
- Contains real evidence with source links
- Recommendations are sorted by priority then effort
- No placeholder text or speculation without sources

- [ ] **Step 3: Test broad sweep mode**

Run `/research-needs` with no argument. Verify it does a broad domain sweep instead of focused research.

---

### Task 5: Commit the spec and plan docs

**Files:**
- Existing: `docs/superpowers/specs/2026-03-31-user-needs-research-skill-design.md`
- Existing: `docs/superpowers/plans/2026-03-31-user-needs-research-skill.md`

- [ ] **Step 1: Commit both docs**

```bash
git add docs/superpowers/specs/2026-03-31-user-needs-research-skill-design.md
git add docs/superpowers/plans/2026-03-31-user-needs-research-skill.md
git commit -m "docs: add user-needs-research skill spec and plan"
```
