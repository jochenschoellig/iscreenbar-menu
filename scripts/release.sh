#!/bin/zsh
# Builds a release: archives iScreenBar.xcodeproj, signs the app with Developer ID, has Apple
# notarize it, staples the ticket and packs build/release/iScreenBar-Menu-<version>.zip with its
# SHA-256 checksum. Publishing it (tag, GitHub release) is a separate, manual step.
#
# Needs, outside the repository:
# - Config/Local.xcconfig with your team ID (see Config/Local.xcconfig.example)
# - a "Developer ID Application" certificate with its private key in the keychain
# - an App Store Connect API key for notarytool: ~/.appstoreconnect/private_keys/AuthKey_<id>.p8
#   and an env file with ASC_KEY_ID and ASC_ISSUER_ID, by default ~/.appstoreconnect/notary.env
#   (another file with ASC_ENV_FILE=...)
# Refuses a working tree with uncommitted changes, so that the release matches a commit;
# ALLOW_DIRTY=1 builds anyway, for trying the script.
set -euo pipefail

project_dir=${0:A:h:h}
cd "$project_dir"

if [[ "${ALLOW_DIRTY:-0}" != 1 && -n "$(git status --porcelain)" ]]; then
  echo "The working tree has uncommitted changes; commit them first (or set ALLOW_DIRTY=1 to try)." >&2
  exit 1
fi
version=$(sed -n 's/^MARKETING_VERSION *= *//p' Config/Project.xcconfig)
if ! scripts/changelog-section.py "$version" > /dev/null; then
  exit 1
fi
if [[ ! -f Config/Local.xcconfig ]]; then
  echo "Config/Local.xcconfig is missing; copy Config/Local.xcconfig.example and enter your team ID." >&2
  exit 1
fi
if ! security find-identity -v -p codesigning | grep -q '"Developer ID Application:'; then
  echo "No Developer ID Application certificate in the keychain." >&2
  exit 1
fi
env_file=${ASC_ENV_FILE:-$HOME/.appstoreconnect/notary.env}
if [[ ! -f "$env_file" ]]; then
  echo "$env_file is missing; it needs ASC_KEY_ID and ASC_ISSUER_ID of an App Store Connect API key." >&2
  exit 1
fi
set -a; source "$env_file"; set +a
key_file="$HOME/.appstoreconnect/private_keys/AuthKey_${ASC_KEY_ID}.p8"
if [[ ! -f "$key_file" ]]; then
  echo "The API key file for ASC_KEY_ID is missing in ~/.appstoreconnect/private_keys." >&2
  exit 1
fi

out="build/release"
rm -rf "$out"
mkdir -p "$out"

echo "Archiving..."
xcodebuild -quiet -project iScreenBar.xcodeproj -scheme iScreenBar -configuration Release \
  -archivePath "$out/iScreenBar.xcarchive" -allowProvisioningUpdates archive

echo "Signing with Developer ID..."
cat > "$out/ExportOptions.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>developer-id</string>
    <key>signingStyle</key>
    <string>automatic</string>
</dict>
</plist>
PLIST
xcodebuild -quiet -exportArchive -archivePath "$out/iScreenBar.xcarchive" -exportPath "$out/export" \
  -exportOptionsPlist "$out/ExportOptions.plist" -allowProvisioningUpdates
app="$out/export/iScreenBar Menu.app"
codesign --verify --strict --deep "$app"

echo "Notarizing (this takes a few minutes)..."
ditto -c -k --keepParent "$app" "$out/notarize.zip"
xcrun notarytool submit "$out/notarize.zip" --key "$key_file" --key-id "$ASC_KEY_ID" \
  --issuer "$ASC_ISSUER_ID" --wait --output-format plist > "$out/notarize.plist"
notary_status=$(/usr/libexec/PlistBuddy -c "Print :status" "$out/notarize.plist")
if [[ "$notary_status" != Accepted ]]; then
  echo "Notarization ended with status $notary_status; see the log: xcrun notarytool log <id> (id in $out/notarize.plist)." >&2
  exit 1
fi
xcrun stapler staple -q "$app"
spctl --assess --type exec "$app"

version=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$app/Contents/Info.plist")
zip_name="iScreenBar-Menu-$version.zip"
ditto -c -k --keepParent "$app" "$out/$zip_name"
(cd "$out" && shasum -a 256 "$zip_name" > "$zip_name.sha256")
rm "$out/notarize.zip"

echo "Released: $project_dir/$out/$zip_name"
cat "$out/$zip_name.sha256"
# macOS registers the Control Center extension of every built copy of the app, and a build copy can
# then stand in for the installed app's extension. Unregister the copies under build/.
for appex in build/**/"iScreenBar Controls.appex"(N/); do
  pluginkit -r "$appex" 2>/dev/null || true
done
