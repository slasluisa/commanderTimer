# Project Structure

## Source Folders

- `SpeedCommander/App` holds app entry points and app-wide bootstrapping.
- `SpeedCommander/Models` holds shared domain models and state types.
- `SpeedCommander/Stores` holds observable stores and store concern extensions.
- `SpeedCommander/Services` holds persistence, networking, and other side-effecting services.
- `SpeedCommander/ViewModels` holds feature-facing observable view models that are narrower than the app store.
- `SpeedCommander/Theme` holds theming and visual asset helpers.
- `SpeedCommander/Views/Battlefield` holds battlefield screens and battlefield-only support views.
- `SpeedCommander/Views/CommandCenter` holds command center screens and settings/tooling views.
- `SpeedCommander/Views/Shared` holds reusable UI pieces that are not owned by one feature.

## Naming Rules

- Name screen files after the primary screen or sheet they own.
- Keep feature support views in the same feature folder until they become truly shared.
- Reserve `Shared` for components reused across features, not just because a file is convenient.
- Move non-view platform helpers out of `Views/Shared` and into `Services` once they are clearly infrastructure.
- Use `+Concern` suffixes only for focused store extensions such as `GameStore+Modes`.
- Prefer feature-first names over vague utility names.
