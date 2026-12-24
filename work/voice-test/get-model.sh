#!/bin/bash
# Puts the Phonon 31M voice model (Apache 2.0) in the app, for the voice test page. A 96 MB download.
# usage: get-model.sh [phonon-31m-en-coreml.zip that is already here]
set -euo pipefail
url=https://github.com/gradium-ai/xn-ptts/releases/download/v0.10.1/phonon-31m-en-coreml.zip
sum=4019f3cda8e9922872243e5fdbcf33b359ff47f09b66050d7715f993450a4d14
place="$(cd "$(dirname "$0")/../../My App.swiftpm/Output/VoiceModel" && pwd)"

tmp=$(mktemp -d)
trap 'rm -rf "${tmp:?}"' EXIT
zip=${1:-$tmp/model.zip}
[ $# -gt 0 ] || curl -fL --progress-bar -o "$zip" "$url"
echo "$sum  $zip" | shasum -a 256 -c -

unzip -q "$zip" 'phonon-31m-en/*' -d "$tmp"
model=$tmp/phonon-31m-en
find "$model/voices" -type f ! -name Zoey.safetensors ! -name Toby.safetensors ! -name Easton.safetensors -delete
# The list must name only files that are there, or the package copies and prepares the model again at every start.
# `built` + 1, so a phone that has the full model takes this one.
jq '["Easton", "Toby", "Zoey"] as $keep | .built += 1 | .voices = $keep
    | .files |= map(select((.path | startswith("voices/") | not) or (.path | IN($keep[] | "voices/\(.).safetensors"))))' \
    "$model/bundle.json" > "$tmp/bundle.json"
mv "$tmp/bundle.json" "$model/bundle.json"

find "$place" -mindepth 1 ! -name .gitkeep -delete
mv "$model"/* "$place/"
du -sh "$place"
