# Diagnostics

## What It Captures

- Local unclean-termination detection on next launch.
- Failure events for persistence saves/removals, diagnostics storage, card search, printings lookup, mode-deck loading, bounty fallbacks, theme-image file handling, and audio-session/audio-engine setup.
- Lightweight analytics for app launch, scene active/background, game start/reset, and flow completion or abandonment.

## Storage

- Events are stored locally in `diagnostics-events.json` inside the app support directory.
- The last-session clean-exit flag is stored in `UserDefaults` under `CommanderTimer.lastSessionCleanExit`.

## Current Flow Tracking

- `settings`
- `player_detail`

## MetricKit Integration

`DiagnosticsCenter` subscribes to `MXMetricManager` to capture real-device performance data:

- **`metrickit_launch`**: Application resume time histogram from `applicationLaunchMetrics`.
- **`metrickit_responsiveness`**: Hang time histogram from `applicationResponsivenessMetrics`.
- **`metrickit_disk_io`**: Cumulative logical writes from `diskIOMetrics`.

These payloads are delivered by the OS approximately once per day. Events are recorded as analytics entries in the local diagnostics log.

To enable: call `DiagnosticsCenter.shared.startMetricKitCollection()` at app launch. Collection stops automatically when the subscriber is removed or the app terminates.

## Notes

- This is intentionally local and dependency-free for now.
- It gives developers a practical breadcrumb trail without committing the project to a third-party crash vendor yet.
- Failure handling is designed to prefer graceful degradation over silent failure: corrupted files are quarantined, user-visible recovery messages are surfaced for persistence issues, networking paths expose retry/fallback behavior, and diagnostics retain enough metadata to reconstruct the failure path later.
