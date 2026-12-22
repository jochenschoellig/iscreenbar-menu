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

echo "Built: $project_dir/$app"
