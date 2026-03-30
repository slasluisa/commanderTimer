# Maintainability Targets

## File Size Targets

- SwiftUI screen files should target `<= 300` lines.
- Support view files should target `<= 250` lines.
- Extensions should target `<= 200` lines and stay focused on one concern.
- Any file over `400` lines should be treated as an active refactor candidate.

## Ownership Targets

- Each view file should have one primary job.
- Shared support views should move into separate files once they are reused or make a parent file harder to scan.
- Avoid mixing battlefield, command center, persistence, and settings concerns in the same file.

## Editing Targets

- Prefer changing one focused file instead of one large file with many unrelated responsibilities.
- When a new feature adds a second clear responsibility to a file, split it before the next feature lands in the same area.
- When a type becomes hard to skim in one screenful, split the support pieces out rather than adding another nested helper.
