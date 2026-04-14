#!/bin/zsh
set -euo pipefail

repo_root="${1:-/Users/solomon/code/speedCommander}"
config_path="$repo_root/.swift-format"

swift format format \
  --configuration "$config_path" \
  --in-place \
  --recursive \
  --parallel \
  "$repo_root/SpeedCommander" \
  "$repo_root/SpeedCommanderTests" \
  "$repo_root/SpeedCommanderUITests"
