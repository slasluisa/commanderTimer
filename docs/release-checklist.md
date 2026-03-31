# Release Checklist

## Before Release

- [ ] `make format`
- [ ] `make lint`
- [ ] `make maintainability`
- [ ] `make performance`
- [ ] `make build`
- [ ] Run the relevant unit and UI test suites.
- [ ] Review persisted state changes and migration implications.
- [ ] Review diagnostics/logging impact for new failure paths.
- [ ] Confirm docs are up to date for structure, state, and workflows.
- [ ] Confirm `docs/feature-flows.md` still matches any gameplay, persistence, or async flow changes.
- [ ] Update `CHANGELOG.md` for any notable behavior, migration, or release-process changes.
- [ ] Smoke test launch, reset game, player editing, card search, and mode loading.

## If Persistence Changed

- [ ] Update `docs/app-state.md` if the state shape or invariants changed.
- [ ] Update `docs/persistence-format.md` if storage format or migration logic changed.
- [ ] Add or update migration/recovery tests.

## If Architecture Changed

- [ ] Update `docs/project-structure.md`.
- [ ] Update `docs/architecture-rules.md` or `docs/architecture-decisions.md` if responsibilities shifted.
- [ ] Confirm maintainability thresholds still pass.
