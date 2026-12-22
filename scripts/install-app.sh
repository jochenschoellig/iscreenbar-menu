#!/bin/zsh
# Builds the app and installs it in /Applications, where Finder, Spotlight and Open at Login
# find it. Quits a running copy first and opens the new one.
set -euo pipefail

project_dir=${0:A:h:h}
"$project_dir/scripts/build-app.sh"

target="/Applications/iScreenBar Menu.app"
osascript -e 'tell application id "io.github.jochenschoellig.iscreenbar-menu" to quit' 2>/dev/null || true
# Remove the copy installed under the app's earlier name, "iScreenBar".
rm -rf "/Applications/iScreenBar.app"
rm -rf "$target"
ditto "$project_dir/build/iScreenBar Menu.app" "$target"
open "$target"
echo "Installed: $target"
