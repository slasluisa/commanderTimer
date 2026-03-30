# Project Structure

## Source Folders

- `CommanderTimer/App` holds app entry points and app-wide bootstrapping.
- `CommanderTimer/Models` holds shared domain models and state types.
- `CommanderTimer/Stores` holds observable stores and store concern extensions.
- `CommanderTimer/Services` holds persistence, networking, and other side-effecting services.
- `CommanderTimer/ViewModels` holds feature-facing observable view models that are narrower than the app store.
- `CommanderTimer/Theme` holds theming and visual asset helpers.
- `CommanderTimer/Views/Battlefield` holds battlefield screens and battlefield-only support views.
- `CommanderTimer/Views/CommandCenter` holds command center screens and settings/tooling views.
- `CommanderTimer/Views/Shared` holds reusable UI pieces that are not owned by one feature.

## Naming Rules

- Name screen files after the primary screen or sheet they own.
- Keep feature support views in the same feature folder until they become truly shared.
- Reserve `Shared` for components reused across features, not just because a file is convenient.
- Move non-view platform helpers out of `Views/Shared` and into `Services` once they are clearly infrastructure.
- Use `+Concern` suffixes only for focused store extensions such as `GameStore+Modes`.
- Prefer feature-first names over vague utility names.
