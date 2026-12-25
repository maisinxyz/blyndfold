#!/bin/bash
# Puts the Phonon voice in the app: the voice model and the compiled core, which are too big for git. A 184 MB download.
# usage: get-model.sh [folder that already has both zips of the release]
set -euo pipefail
release=https://github.com/gradium-ai/xn-ptts/releases/download/v0.10.1
# The builds of the core that stay: for the iPhone and iPad, and for the Simulator.
# shortcut: a Mac Catalyst build cannot link without "ios-arm64-maccatalyst". Add it if Swift Playground on the Mac must build the app.
builds='["ios-arm64", "ios-arm64-simulator"]'
app="$(cd "$(dirname "$0")/../../My App.swiftpm" && pwd)"

tmp=$(mktemp -d)
trap 'rm -rf "${tmp:?}"' EXIT
zips=${1:-$tmp}
get() {  # name, checksum
    [ -f "$zips/$1" ] || curl -fL --progress-bar -o "$zips/$1" "$release/$1"
    echo "$2  $zips/$1" | shasum -a 256 -c -
}
get phonon-31m-en-coreml.zip 4019f3cda8e9922872243e5fdbcf33b359ff47f09b66050d7715f993450a4d14
get PhononCore.xcframework.zip dbea482f72283338c04f590b6586aadd170ae0373e848b286b7379ae2a116c15

unzip -q "$zips/phonon-31m-en-coreml.zip" 'phonon-31m-en/*' -d "$tmp"
model=$tmp/phonon-31m-en
find "$model/voices" -type f ! -name Zoey.safetensors ! -name Toby.safetensors ! -name Easton.safetensors -delete
# The list must name only files that are there, or the package copies and prepares the model again at every start.
# `built` + 1, so a phone that has the full model takes this one.
jq '["Easton", "Toby", "Zoey"] as $keep | .built += 1 | .voices = $keep
    | .files |= map(select((.path | startswith("voices/") | not) or (.path | IN($keep[] | "voices/\(.).safetensors"))))' \
    "$model/bundle.json" > "$tmp/bundle.json"
mv "$tmp/bundle.json" "$model/bundle.json"

unzip -q "$zips/PhononCore.xcframework.zip" -d "$tmp"
core=$tmp/PhononCore.xcframework
for build in "$core"/*/; do
    jq -e --arg build "$(basename "$build")" 'index($build)' <<< "$builds" > /dev/null || rm -r "$build"
done
plutil -convert json -o - "$core/Info.plist" \
    | jq --argjson keep "$builds" '.AvailableLibraries |= map(select(.LibraryIdentifier | IN($keep[])))' \
    | plutil -convert xml1 -o "$tmp/Info.plist" -
mv "$tmp/Info.plist" "$core/Info.plist"

find "$app/Output/VoiceModel" -mindepth 1 ! -name .gitkeep -delete
mv "$model"/* "$app/Output/VoiceModel/"
rm -rf "$app/Phonon/PhononCore.xcframework"
mv "$core" "$app/Phonon/"
du -sh "$app/Output/VoiceModel" "$app/Phonon/PhononCore.xcframework"
