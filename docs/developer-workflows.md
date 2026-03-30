# Developer Workflows

## Daily Commands

- `make format`: apply repo-wide Swift formatting.
- `make lint`: run `swift format lint` with the repo config.
- `make maintainability`: enforce file-size and maintainability thresholds.
- `make build`: compile the app for the iOS simulator.
- `make build-for-testing`: build test artifacts with coverage enabled.
- `make unit-test`: run `CommanderTimerTests`.
- `make ui-test`: run `CommanderTimerUITests`.
- `scripts/find-simulator-id.sh 'iPhone'`: print a usable simulator id for local scripts or CI.

## Direct Script Equivalents

- `scripts/format-swift.sh /path/to/repo`
- `scripts/check-quality.sh /path/to/repo`
- `scripts/check-maintainability.sh /path/to/repo`
- `scripts/check-coverage.sh /path/to/unit.xcresult /path/to/ui.xcresult`

## Recommended Local Validation

For non-trivial product or architecture changes:

1. `make format`
2. `make lint`
3. `make maintainability`
4. `make build`
5. Run relevant tests before review

## When To Update Docs

- Update `docs/project-structure.md` when files move or folders gain new responsibilities.
- Update `docs/app-state.md` when persisted state shape or invariants change.
- Update `docs/persistence-format.md` when storage schema, versioning, or recovery behavior changes.
- Update `docs/testing-coverage.md` when thresholds or test commands change.
