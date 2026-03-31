#!/bin/zsh
set -euo pipefail

pattern="${1:-iPhone}"
project_root="${2:-/Users/solomon/code/commanderTimer}"

simulator_id="$(
  xcrun simctl list devices available |
    grep -E "${pattern} \\([0-9A-F-]+\\)" |
    head -n 1 |
    sed -E 's/.*\(([0-9A-F-]+)\).*/\1/'
)"

if [[ -n "$simulator_id" ]]; then
  print -- "$simulator_id"
  exit 0
fi

xcodebuild -showdestinations \
  -scheme CommanderTimer \
  -project "$project_root/CommanderTimer.xcodeproj" |
  grep -E "platform:iOS Simulator.*name:${pattern}" |
  head -n 1 |
  sed -E 's/.*id:([0-9A-F-]+).*/\1/'
