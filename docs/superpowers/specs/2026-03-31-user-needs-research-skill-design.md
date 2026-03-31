# User Needs Research Skill — Design Spec

## Overview

A Claude Code skill (`/research-needs`) that researches what users need from CommanderTimer by analyzing the codebase, searching web discussions, and reviewing competitor apps. Produces a prioritized list of feature recommendations backed by evidence.

## Invocation

- **Skill name:** `user-needs-research`
- **Trigger:** `/research-needs [optional focus area]`
- **Examples:**
  - `/research-needs` — broad sweep of the MTG Commander life tracker/timer domain
  - `/research-needs turn timers` — focused research on turn timer UX
  - `/research-needs commander damage` — focused research on commander damage tracking

## Process

### Phase 1 — Codebase Analysis

Understand what CommanderTimer currently offers:

- Read `docs/feature-flows.md`, `docs/gameplay-flows.md`, `docs/ux-rules.md` to catalog current features
- Read design specs in `docs/superpowers/specs/` for planned/in-progress features
- Scan source files in `Views/`, `Models/`, `Stores/` to identify implemented vs. stubbed functionality
- Identify thin areas: features with minimal UI, missing edge cases, or no tests

Output: a list of current features and identified gaps.

### Phase 2 — User Research (Web)

Search for what MTG Commander players want from life tracker/timer apps:

- **Reddit:** Search r/EDH, r/magicTCG, r/CompetitiveEDH for posts about life tracker apps, feature requests, complaints, recommendations
- **App reviews:** Search for reviews of competing apps (Manabox, Carbon, Lifelinker, Commander Damage Tracker, MTG Familiar) on app store review sites
- **Forums/communities:** Search MTG community sites, Discord summaries, blog posts about Commander game management tools
- **Focused mode:** When a focus area is provided, narrow all searches to that topic (e.g., "MTG commander turn timer complaints" instead of broad queries)

Output: a list of user pain points, feature requests, and praise, each with source links/quotes.

### Phase 3 — Competitor Analysis

Identify what competing apps offer:

- Research feature sets of top MTG life tracker apps via app store listings, marketing sites, and community mentions
- Key competitors: Manabox, Carbon, Lifelinker, MTG Familiar, Commander Damage Tracker, Helvault
- Note features they have that CommanderTimer lacks
- Note features CommanderTimer has that competitors lack (differentiators)
- **Focused mode:** When a focus area is provided, narrow analysis to how competitors handle that specific area

Output: a competitor feature matrix and gap analysis.

### Phase 4 — Synthesis

Cross-reference all findings into prioritized recommendations:

- Match user pain points to codebase gaps and competitor features
- For each recommendation, include:
  - **Need:** What users want, stated as a user need
  - **Evidence:** Specific sources — links to Reddit threads, review quotes, competitor examples
  - **Priority:** High / Medium / Low, based on:
    - Frequency: how often this need appears across sources
    - Alignment: how well it fits CommanderTimer's direction
    - Impact: how many users it would affect
  - **Effort:** Small / Medium / Large, based on codebase analysis of what it would take to implement
  - **Competitor coverage:** Which competing apps already address this need
- Sort recommendations by priority (High first), then by effort (Small first within same priority)

### Output

**File:** `docs/superpowers/research/YYYY-MM-DD-<topic>-needs.md`

The document structure:

```markdown
# User Needs Research: <topic or "Broad Sweep">
**Date:** YYYY-MM-DD
**Focus:** <focus area or "None (broad sweep)">

## Current State
Summary of what CommanderTimer currently offers relevant to the research scope.

## User Pain Points
Findings from web research, organized by theme, with sources.

## Competitor Landscape
Feature matrix and gap analysis.

## Recommendations
Prioritized list with Need, Evidence, Priority, Effort, and Competitor Coverage for each.

## Sources
Full list of URLs and references consulted.
```

**Conversation:** After saving the file, present a summary of the top 5 recommendations in the conversation.

## Scope Rules

- Broad mode: covers the full MTG Commander life tracker/timer domain across all phases
- Focused mode: narrows web searches, competitor analysis, and codebase scanning to the specified area
- Every recommendation must cite at least one evidence source — no speculation without backing
- The skill reads and researches only; it does not modify code or create issues

## Tool Usage

The skill uses these Claude Code tools:
- **Read, Glob, Grep:** For codebase analysis (Phase 1)
- **WebSearch:** For finding relevant discussions, reviews, competitor info (Phases 2-3)
- **WebFetch:** For reading specific pages found via search (Phases 2-3)
- **Write:** For saving the output document (Phase 4)
- **Agent (Explore):** For thorough codebase exploration when in focused mode

## Limitations

- Web research quality depends on what's publicly indexed and accessible via WebSearch/WebFetch
- App store reviews may not be fully accessible; the skill uses what it can find via web search
- The skill produces recommendations, not decisions — the user decides what to act on
