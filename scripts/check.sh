#!/bin/zsh
# Builds the package and the app without warnings, runs the tests and scans the tracked files for secrets, personal
# paths and Chinese, Japanese or Korean text (the project is English only).
set -euo pipefail

project_dir=${0:A:h:h}
cd "$project_dir"

swift build -Xswiftc -warnings-as-errors
swift test
# The app target of iScreenBar.xcodeproj (warnings are errors there), signed ad hoc.
xcodebuild -quiet -project iScreenBar.xcodeproj -scheme iScreenBar -configuration Debug \
  -derivedDataPath build/DerivedData \
  CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= \
  build
# macOS registers the Control Center extension of every built copy of the app, and a build copy can
# then stand in for the installed app's extension. Unregister the copies under build/.
for appex in build/**/"iScreenBar Controls.appex"(N/); do
  pluginkit -r "$appex" 2>/dev/null || true
done

# grep exits 1 when nothing matches and 2 on errors; only a match (0) fails the check.
# Files are listed by git so that ignored build output is not scanned.
pattern='(gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|/Users/[A-Za-z]|/home/[a-z])'
files=(${(0)"$(git ls-files -z --cached --others --exclude-standard -- ':!scripts/check.sh')"})
if (( ${#files} == 0 )); then
  echo "Secret scan found no files to scan." >&2
  exit 1
fi
scan_status=0
grep -n -I -E "$pattern" -- $files || scan_status=$?
if [[ $scan_status -eq 0 ]]; then
  echo "Potential secret or personal path found." >&2
  exit 1
elif [[ $scan_status -ne 1 ]]; then
  echo "Secret scan failed to run (exit $scan_status)." >&2
  exit 1
fi

# Script= matches a character's own script only. Plain \p{Han} also matches shared punctuation such
# as the middle dot on newer Perl versions (Script_Extensions).
# perl exits 0 when it found CJK text, 1 when not, anything else on errors.
cjk_status=0
perl -CSD -ne 'if (/[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Hangul}]/) { print "$ARGV:$.: $_"; $found = 1 }
  close ARGV if eof; END { exit($found ? 0 : 1) }' -- $files || cjk_status=$?
if [[ $cjk_status -eq 0 ]]; then
  echo "Chinese, Japanese or Korean text found; the project is English only." >&2
  exit 1
elif [[ $cjk_status -ne 1 ]]; then
  echo "Language scan failed to run (exit $cjk_status)." >&2
  exit 1
fi

echo "Checks passed."
