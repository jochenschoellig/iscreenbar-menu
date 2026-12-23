#!/bin/zsh
# Builds "build/iScreenBar Menu.app" from iScreenBar.xcodeproj (Release, Apple silicon only) and
# signs it ad hoc for this Mac, so that it needs no signing team. Releases are signed with
# Developer ID instead.
set -euo pipefail

project_dir=${0:A:h:h}
cd "$project_dir"

xcodebuild -quiet -project iScreenBar.xcodeproj -scheme iScreenBar -configuration Release \
  -derivedDataPath build/DerivedData \
  CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= \
  build

app="build/iScreenBar Menu.app"
rm -rf "$app"
ditto "build/DerivedData/Build/Products/Release/iScreenBar Menu.app" "$app"
codesign --verify --strict "$app"
# macOS registers the Control Center extension of every built copy of the app, and a build copy can
# then stand in for the installed app's extension. Unregister the copies under build/.
for appex in build/**/"iScreenBar Controls.appex"(N/); do
  pluginkit -r "$appex" 2>/dev/null || true
done

echo "Built: $project_dir/$app"
