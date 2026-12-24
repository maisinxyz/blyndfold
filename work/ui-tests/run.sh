#!/bin/bash
# usage: run.sh [app folder] [simulator name or id] [output folder]
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
here=$(cd "$(dirname "$0")" && pwd)
app=${1:-$here/../../My App.swiftpm}
sim=${2:-iPhone 18 Pro Max}
out=${3:-$(mktemp -d)}
mkdir -p "$out" && out=$(cd "$out" && pwd) || exit 1

id=$(xcrun simctl list devices available | grep -F -e "    $sim (" -e "($sim)" | head -1 | grep -oE '[0-9A-F-]{36}')
[ -n "$id" ] || { echo "No simulator called $sim"; exit 1; }

# Two Simulators overload an 8 GB Mac: system processes get killed and timings cannot be trusted.
alone() {
    others=$(xcrun simctl list devices | grep "(Booted)" | grep -v "$id")
    [ -z "$others" ] || { echo "Shut down the other Simulator first:"; echo "$others"; exit 1; }
}
alone

tmp=$(mktemp -d) || exit 1
trap 'xcrun simctl shutdown "$id" 2>/dev/null; rm -rf "${tmp:?}"' EXIT

fail() { echo "FAIL $1 (log: $2)"; grep -E "error:" "$2" | head -10; exit 1; }

# Build a copy, so nothing is written into the app folder and edits during the run do not matter.
cp -R "$app" "$tmp/app.swiftpm" || exit 1
cp -R "$here/DragUITests" "$here/DragUITests.xcodeproj" "$tmp/"
(cd "$tmp/app.swiftpm" && xcodebuild -scheme "Blyndfold" -destination "platform=iOS Simulator,id=$id" \
    -derivedDataPath "$tmp/dd" build) > "$out/build.log" 2>&1 || fail "app build" "$out/build.log"

built=$(echo "$tmp"/dd/Build/Products/Debug-iphonesimulator/*.app)
bundle=$(plutil -extract CFBundleIdentifier raw "$built/Info.plist")
alone  # again: the build takes a while
xcrun simctl bootstatus "$id" -b > /dev/null || exit 1
xcrun simctl uninstall "$id" "$bundle" 2>/dev/null
xcrun simctl install "$id" "$built" || exit 1

TEST_RUNNER_OUT="$out" TEST_RUNNER_BUNDLE_ID="$bundle" xcodebuild test -project "$tmp/DragUITests.xcodeproj" \
    -scheme DragUITests -destination "platform=iOS Simulator,id=$id" -derivedDataPath "$tmp/dd-ui" \
    -parallel-testing-enabled NO > "$out/test.log" 2>&1
status=$?

sed -nE "s/^Test Case '-\[DragUITests\.DragTests test(.*)\]' (passed|failed) \((.*) seconds\).*/\2 \1 \3 s/p" "$out/test.log" |
    sed -e 's/^passed/PASS/' -e 's/^failed/FAIL/'
grep -E "error: -\[" "$out/test.log" | sed -E 's/.*DragTests test([A-Za-z]+)\] : /  \1: /'
grep -qE "^Test Case .* (passed|failed)" "$out/test.log" || fail "no test ran" "$out/test.log"
echo "Screenshots and logs: $out"
exit $status
