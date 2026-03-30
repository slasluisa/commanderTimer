#!/bin/zsh
set -euo pipefail

pattern="${1:-iPhone}"
project_root="${2:-/Users/solomon/code/commanderTimer}"

xcodebuild -showdestinations \
  -scheme CommanderTimer \
  -project "$project_root/CommanderTimer.xcodeproj" |
  grep -E "platform:iOS Simulator.*name:${pattern}" |
  head -n 1 |
  sed -E 's/.*\(([0-9A-F-]+)\).*/\1/'
