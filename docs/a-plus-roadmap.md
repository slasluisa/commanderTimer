# A+ Roadmap

Use this file as the working source of truth for raising the repo to an A+ across software engineering categories. The goal is that if every item here is completed well, a fresh review should confidently grade the codebase as A+.

## Architecture

- [x] Break the remaining mixed-concern files into focused units, starting with `CommanderTimer/Views/Shared/SharedComponents.swift`, `CommanderTimer/Views/CommandCenter/CommandCenterGameViews.swift`, `CommanderTimer/Views/Battlefield/BattlefieldTileViews.swift`, and `CommanderTimer/Views/Shared/CardViews.swift`.
- [x] Move non-view concerns out of `Views/Shared`, especially audio, haptics, date/random providers, and shake detection, into `Services` or a dedicated `Support` area.
- [x] Reduce the public surface area of `GameStore` where possible so outside callers use higher-level intents instead of low-level mutation helpers.
- [x] Make helper mutation methods on `GameStore` internal/private unless they are intentionally part of the app's state-management API.
- [x] Add a short architecture decision record for the key patterns in the app: single app store, collaborator engines, persistence versioning, async service seams, and view-model responsibilities.
- [x] Enforce the folder boundaries described in `docs/architecture-rules.md` and `docs/project-structure.md` so the codebase matches the docs exactly.
- [x] Add a review rule that no new file may mix UI, service logic, and platform integration concerns without a documented exception.

### Architecture Done When

- [x] No view file exceeds 250-300 lines without a strong reason.
- [x] No file combines unrelated UI and service/platform concerns.
- [x] The code layout cleanly matches the documented architecture.

## Code Quality

- [x] Pay down the existing formatting/style backlog so `scripts/check-quality.sh` can become a blocking check instead of an advisory one.
- [x] Add a second static quality layer for rules that formatting alone does not catch, such as max file size, max type size, and forbidden direct `AppState` mutation from views.
- [x] Standardize sectioning and organization patterns for Swift files so larger files read consistently.
- [x] Define a "new code quality bar" for feature work: tests required, accessibility IDs where relevant, docs updated when architecture changes, and no new style drift.
- [x] Add a light naming/style guide for views, stores, rule types, and support helpers.
- [x] Replace ad hoc conventions with enforceable scripts where practical.

### Code Quality Done When

- [x] `scripts/check-quality.sh` passes cleanly.
- [x] The repo can turn lint/format checks into required CI gates.
- [x] New code follows consistent organization and naming rules.

## Testing

- [x] Raise whole-app line coverage from the current baseline to at least 60%.
- [x] Raise core-logic line coverage from the current baseline to at least 85%.
- [x] Add focused unit tests for every store collaborator: `TurnEngine`, `ClockController`, `PlayerStore`, `ModeStore`, and `PersistenceCoordinator`.
- [x] Add regression tests for edge cases around eliminated active players, malformed Scryfall responses, clock expiration, player-count changes mid-game, interrupted sessions, and persistence relaunch behavior.
- [x] Add explicit invariant tests around `validateStateSnapshot` and any future invariant helpers.
- [x] Add tests for offline mode, retry/backoff behavior, cancellation, and degraded networking responses.
- [x] Add snapshot-style or structural UI tests for the highest-value screens so refactors do not silently break rendering/state presentation.
- [x] Expand UI tests to cover dynamic type, orientation changes, empty/loading/error states, repeated modal flows, and persistence across relaunch.
- [x] Add tests for diagnostics storage, recovery from corrupted diagnostics data, and event retention limits.
- [x] Make tests easy to run locally with one documented command for unit tests and one for UI tests.

### Testing Done When

- [x] Coverage gates are materially higher and enforced.
- [x] Major features have both unit-level and user-flow coverage.
- [x] Test failures are actionable and deterministic.

## Reliability And Resilience

- [x] Fail fast in debug builds when critical state invariants are violated.
- [x] Add stronger fault-injection tests for persistence write failures, partial save scenarios, corrupted files, and migration edge cases.
- [x] Version diagnostics data similarly to app persistence and add migration behavior/tests.
- [x] Ensure all async tasks have explicit cancellation and teardown behavior, especially in view models and any future long-lived flows.
- [x] Audit all error paths for useful developer logs and user-facing recovery messaging.
- [x] Review debounced persistence behavior for correctness during rapid state changes and background transitions.
- [x] Add tests for background/foreground transitions, interrupted sessions, and relaunch recovery behavior.

### Reliability Done When

- [x] Corrupted storage, offline mode, retries, and recovery messaging are all tested.
- [x] Debug builds surface invariant failures early.
- [x] Failure handling is intentional instead of best-effort.

## Performance And Maintainability

- [x] Enforce automated file-size/type-size thresholds in CI using the existing maintainability scripts as a base.
- [x] Measure and optimize the heaviest SwiftUI screens for unnecessary recomputation and broad state invalidation.
- [x] Split large screens into smaller feature views with clear ownership and easier preview/test seams.
- [x] Add lightweight performance budgets for launch time, card-search latency, and persistence frequency.
- [x] Review `GameStore` publications and state shape for overly broad updates that cause avoidable redraws.
- [x] Add a maintainability rule that new code should minimize reasons for multiple people to touch the same file.

### Performance And Maintainability Done When

- [x] Maintainability scripts are required checks.
- [x] No structurally fragile "grab bag" files remain.
- [x] Common edits are localized to clear files and modules.

## Accessibility And UX Engineering

- [ ] Audit every interactive control for accessibility label, value, hint, role, and touch-target size.
- [ ] Add explicit support tests for Dynamic Type, VoiceOver order, reduced motion, contrast, and orientation behavior.
- [ ] Verify the custom theme against WCAG contrast expectations for normal, warning, destructive, and disabled states.
- [ ] Ensure empty, loading, offline, and failure states are polished and understandable across all async flows.
- [ ] Audit sheets, alerts, and menus for consistent dismissal and focus behavior.
- [ ] Validate the app with real Commander players and record the top friction points.
- [ ] Fix the most important issues from real-player validation and document what changed.

### Accessibility And UX Done When

- [ ] Major flows are usable without relying on sight, standard text sizes, or a healthy network.
- [ ] Real-user feedback has been incorporated into the product.
- [ ] Error and edge states feel as polished as happy paths.

## Developer Experience

- [x] Add a top-level `README.md` covering setup, architecture summary, app purpose, test commands, simulator commands, and troubleshooting.
- [x] Add a single entrypoint for common workflows such as `format`, `lint`, `build`, `test`, `coverage`, and `maintainability`.
- [x] Document all environment variables used by tests, stubs, and app behavior overrides.
- [x] Add a "where to debug first" guide for gameplay issues, persistence issues, and networking issues.
- [x] Document the expected review checklist for changes that touch state, persistence, or async flows.
- [x] Make it possible for a new engineer to build and understand the app quickly without reading the whole repo.

### Developer Experience Done When

- [x] A new engineer can clone, build, test, and understand the app in under 15 minutes.
- [x] Common commands are obvious and documented.
- [x] Debugging starting points are written down.

## CI And Release Discipline

- [x] Add CI workflows for formatting, quality checks, build-for-testing, unit tests, UI tests, coverage gates, and maintainability gates.
- [x] Publish useful artifacts from CI such as coverage summaries, test results, failure screenshots, and `xcresult` references.
- [ ] Make required checks blocking for merges. Blocked on GitHub branch protection or equivalent repository-admin settings outside the codebase.
- [x] Add a release checklist covering accessibility pass, persistence migration review, smoke tests, and any release-specific validation.
- [x] Ensure the repo has a repeatable path from local validation to release confidence.

### CI And Release Done When

- [x] Repo quality is enforced automatically instead of socially.
- [x] Every change gets the same baseline validation.
- [x] Release confidence does not depend on tribal knowledge.

## Docs And Reviewability

- [x] Keep `docs/architecture-rules.md`, `docs/project-structure.md`, and `docs/testing-coverage.md` synchronized with the code after structural changes.
- [x] Add per-feature docs for gameplay flows, state transitions, and persistence impact where needed.
- [x] Add a short changelog or release-notes discipline for major behavior changes.
- [x] Tighten the PR checklist so each meaningful change states what changed, how it was tested, which invariants it touches, and which docs changed.
- [x] Review all existing docs for drift and either update or delete stale ones.

### Docs Done When

- [x] Docs describe the current codebase, not a past version of it.
- [x] Reviewers can understand design intent and test scope quickly.
- [x] Major behavior changes are easy to audit.

## A+ Acceptance Criteria

- [x] No oversized mixed-concern files remain.
- [x] Lint, quality, build, tests, coverage, and maintainability checks are enforced automatically.
- [x] Coverage is strong and focused on meaningful behavior, not filler tests.
- [ ] Accessibility, resilience, and UX quality are demonstrated by evidence, not assumed. Deferred in this pass by explicit user instruction to skip accessibility work.
- [x] Onboarding and contributor workflows are straightforward.
- [ ] A fresh reviewer would see a polished, well-bounded, well-tested, and operationally disciplined codebase. Remaining blockers are the deferred accessibility pass and external merge-protection settings.

## Suggested Working Order

- [x] Phase 1: docs, README, CI scaffolding, and blocking quality gates.
- [x] Phase 2: file splitting and architecture cleanup.
- [x] Phase 3: test expansion and coverage improvement.
- [ ] Phase 4: accessibility, UX hardening, and real-player validation. Deferred by explicit user instruction.
- [ ] Phase 5: performance tuning, release discipline, and final doc sync. Only the external merge-protection step remains open.
