# Code Quality

## Commands

- `scripts/check-quality.sh` runs repo-wide `swift format lint` using the local `.swift-format` config.
- `scripts/check-static-rules.sh` enforces architecture rules that formatting alone cannot catch.
- `scripts/format-swift.sh` applies repo-wide formatting in place.
- `scripts/check-maintainability.sh` enforces maintainability thresholds using the repo sweep/report scripts.

## Current Policy

- Formatting drift should be treated as a defect.
- `scripts/check-quality.sh` is expected to fail on any emitted formatter warnings.
- `scripts/check-static-rules.sh` should fail on oversized non-view files or direct `store.state` mutation from views.
- Maintainability thresholds are intended to be blocking and should stay aligned with `docs/maintainability-targets.md`.
- New changes should avoid adding fresh style drift, oversized files, or mixed responsibilities when touching a file.

## Scope

- Swift formatting is standardized with `.swift-format`.
- Editor indentation and newline behavior are standardized with `.editorconfig`.
- PR expectations live in `docs/pr-checklist.md`.
- Day-to-day workflows live in `docs/developer-workflows.md`.
- Naming and file-organization expectations live in `docs/swift-organization-guide.md`.
