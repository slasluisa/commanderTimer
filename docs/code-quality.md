# Code Quality

## Commands

- `scripts/check-quality.sh` runs repo-wide `swift format lint` using the local `.swift-format` config.
- `scripts/format-swift.sh` applies repo-wide formatting in place.

## Current Policy

- Lint is advisory right now because the existing codebase still has a backlog of style warnings.
- New changes should avoid adding fresh style drift when touching a file.
- Once the backlog is reduced, `scripts/check-quality.sh` can be tightened into a blocking check.

## Scope

- Swift formatting is standardized with `.swift-format`.
- Editor indentation and newline behavior are standardized with `.editorconfig`.
- PR expectations live in `docs/pr-checklist.md`.
