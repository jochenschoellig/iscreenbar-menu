#!/bin/zsh
# Runs the demo: the app's menu with a simulated lamp, for working on the menu without an
# iScreenBar. It adds its own lamp icon to the menu bar and never talks to a real lamp.
# Arguments go to the demo, for example: -DemoAppearance dark -AppleLanguages '(de)'
set -euo pipefail

project_dir=${0:A:h:h}
cd "$project_dir"
swift build --product iScreenBarDemo
exec "$(swift build --show-bin-path)/iScreenBarDemo" "$@"
