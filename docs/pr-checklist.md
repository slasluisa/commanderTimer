# PR Checklist

- Build the app locally before review.
- Run `scripts/check-quality.sh` and fix new style findings.
- Run `scripts/check-maintainability.sh` and fix threshold regressions.
- Keep feature logic in the right layer: views render, stores coordinate, services perform side effects.
- Prefer focused files over adding another responsibility to an existing large file.
- Add or update tests when changing pure rules, persistence behavior, or view models.
- Surface meaningful developer diagnostics instead of swallowing failures.
- Update docs when changing persisted state shape, gameplay flow, or project structure.
- Use `docs/reviewer-guide.md` to explain design intent and the chosen test scope in the PR summary when the change is non-trivial.
- Call out any architecture, persistence, or workflow changes explicitly in the PR summary.
