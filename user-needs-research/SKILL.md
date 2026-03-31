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
