#!/bin/zsh
# Runs Vids's tests on a Debug build.
# Usage: ./scripts/test.sh [xcodebuild options, e.g. -only-testing:VidsTests/WindowTests]
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/private-temp.sh  # nothing stays in the Mac's temporary folders
command -v xcodegen >/dev/null || { echo "Install XcodeGen first: brew install xcodegen"; exit 1; }
xcodegen generate --quiet
# The whole log goes to build/Test/test.log; a failure shows what failed and why.
mkdir -p build/Test
log=build/Test/test.log
if xcodebuild -project Vids.xcodeproj -scheme Vids -configuration Debug -destination 'platform=macOS,arch=arm64' \
     -derivedDataPath build/Test test "$@" > "$log" 2>&1; then
  grep -E 'Executed [0-9]+ tests?,' "$log" | tail -1 | sed 's/^[[:space:]]*//'
else
  sed -n '/: error: /,/Test Case .* failed/p' "$log" | cut -c1-1500 | head -60
  echo "Full log: $log"
  exit 1
fi
