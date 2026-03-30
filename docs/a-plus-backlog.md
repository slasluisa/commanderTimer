# CommanderTimer A+ Backlog

This is the prioritized backlog to move the codebase from its current state toward A+ quality. The order is intentional: fix correctness first, then durability, then architecture and polish.

## Priority Order

1. Fix commander-damage reset so clearing damage also restores the life that damage previously subtracted in `CommanderTimer/GameStore.swift`.
2. Make roulette and new-game animation callbacks cancellable or generation-scoped so an old reset cannot mutate a newer game in `CommanderTimer/GameStore.swift`.
3. Fix card-detail state so printings belong to the selected card and stale printings never appear in `CommanderTimer/CardViews.swift`.
4. Add user-visible error handling for Planechase and Archenemy deck loading failures in `CommanderTimer/CommandCenterViews.swift`.
5. Stop storing picked background images inside the full persisted app-state blob; move image storage to files and persist only references in `CommanderTimer/Models.swift` and `CommanderTimer/GameStore.swift`.
6. Replace the "entire app in one UserDefaults blob" approach with a more deliberate persistence layer, including corruption and migration handling in `CommanderTimer/GameStore.swift`.
7. Split `CommanderTimer/GameStore.swift` into smaller responsibilities: game rules and state transitions, persistence, timers, and tool/history handling.
8. Split `CommanderTimer/CommandCenterViews.swift` into per-feature files such as settings, history, modes, tools, and player detail views.
9. Introduce small view models where async loading or screen-specific state is getting heavy, especially for card search and mode deck loading.
10. Add a real test target to `CommanderTimer.xcodeproj/project.pbxproj`.
11. Add unit tests for elimination rules, commander damage, undo, turn advancement, chess clock behavior, history archiving, and settings persistence.
12. Add a few UI smoke tests for new game, player editing, manual life entry, card search, and mode deck loading.
13. Harden `CommanderTimer/ScryfallService.swift` with HTTP status validation, better decoding and error mapping, cancellation support, and search debouncing.
14. Improve accessibility and resilience: VoiceOver labels, Dynamic Type behavior, loading and offline states, and recovery from bad saved data.
15. Do a final polish pass on naming, file organization, and small duplicate logic once the bigger architectural work is done.

## Suggested Milestones

### Milestone 1: Correctness

- Items 1-4

### Milestone 2: Persistence and Reliability

- Items 5-6
- Item 13

### Milestone 3: Architecture

- Items 7-9

### Milestone 4: Confidence and Polish

- Items 10-12
- Items 14-15
