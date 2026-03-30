#!/bin/zsh
set -euo pipefail

repo_root="${1:-/Users/solomon/code/commanderTimer}"
config_path="$repo_root/.swift-format"

swift format format \
  --configuration "$config_path" \
  --in-place \
  --recursive \
  --parallel \
  "$repo_root/CommanderTimer" \
  "$repo_root/CommanderTimerTests" \
  "$repo_root/CommanderTimerUITests"
