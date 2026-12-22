#!/bin/zsh
# Builds build/iScreenBar.app from the Swift package and signs it ad hoc for this Mac.
set -euo pipefail

project_dir=${0:A:h:h}
cd "$project_dir"

swift build -c release --product iScreenBarMenu
bin_path="$(swift build -c release --show-bin-path)"
binary="$bin_path/iScreenBarMenu"

app="build/iScreenBar.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/iScreenBarMenu"
cp App/Info.plist "$app/Contents/Info.plist"
# The menu's translations; the library finds its resource bundle in the app's Resources.
ditto "$bin_path/iScreenBarMenu_LampMenuUI.bundle" "$app/Contents/Resources/iScreenBarMenu_LampMenuUI.bundle"
# The MIT licence requires its notice in every copy, including the built app.
cp LICENSE NOTICE.md "$app/Contents/Resources/"
plutil -lint "$app/Contents/Info.plist" > /dev/null
codesign --force --sign - "$app"

echo "Built: $project_dir/$app"
