# Developer Workflows

## Daily Commands

- `make format`: apply repo-wide Swift formatting.
- `make lint`: run `swift format lint` with the repo config.
- `make maintainability`: enforce file-size and maintainability thresholds.
- `make performance`: validate launch, card-search, and persistence budgets.
- `make build`: compile the app for the iOS simulator.
- `make build-for-testing`: build test artifacts with coverage enabled.
- `make unit-test`: run `SpeedCommanderTests`.
- `make ui-test`: run `SpeedCommanderUITests`.
- `make test`: run both unit and UI tests sequentially.
- `make coverage`: run both test suites then enforce coverage thresholds.
- `make all`: full local validation: `lint → build → test → coverage`.
- `scripts/find-simulator-id.sh 'iPhone'`: print a usable simulator id for local scripts or CI.

## Direct Script Equivalents

- `scripts/format-swift.sh /path/to/repo`
- `scripts/check-quality.sh /path/to/repo`
- `scripts/check-maintainability.sh /path/to/repo`
- `scripts/check-performance-budgets.sh /path/to/repo`
- `scripts/check-coverage.sh /path/to/unit.xcresult /path/to/ui.xcresult`

## Recommended Local Validation

For non-trivial product or architecture changes:

1. `make format`
2. `make lint`
3. `make maintainability`
4. `make performance`
5. `make build`
6. Run relevant tests before review

## Test Discipline

- Treat test coverage as part of the implementation, not follow-up cleanup.
- Any behavior change must add or update tests, or carry a short explicit note in the PR explaining why automated coverage is not feasible.
- Run the existing tests that cover the changed area before review; do not assume older expectations are still valid.
- If the change intentionally alters behavior, update the old tests in the same change so the suite describes the new contract.
- For gameplay, persistence, timers, diagnostics, and critical UI flows, default to adding regression tests alongside the production code change.
- **Push tests down**: prefer unit tests (Tier 1) over wiring tests (Tier 2) over UI tests (Tier 3). Only use UI tests when the behavior requires the simulator. See `docs/testing-coverage.md` for the full tier definitions.
- When adding or changing a view-to-store binding, add a ViewInspector wiring test in `ViewWiringTests.swift` to verify the button triggers the correct store method.

## Branch Protection

The `main` branch should be configured with the following GitHub branch protection rules:

- **Require status checks to pass before merging:** `quality`, `unit-tests`, `ui-tests`, `coverage`.
- **Require pull request reviews:** at least 1 approval before merge.
- **Require branches to be up to date before merging:** ensures CI runs against the latest base.
- **Do not allow force pushes to `main`.**

To configure: Settings → Branches → Add rule → Branch name pattern: `main`.

## When To Update Docs

- Update `docs/project-structure.md` when files move or folders gain new responsibilities.
- Update `docs/app-state.md` when persisted state shape or invariants change.
- Update `docs/persistence-format.md` when storage schema, versioning, or recovery behavior changes.
- Update `docs/testing-coverage.md` when thresholds or test commands change.
