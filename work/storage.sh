#!/bin/zsh
# Shows what Blyndfold put on this Mac and how big it is now, in GB as macOS counts them. Only reads, deletes nothing.
# Anything downloaded for the project gets a line here and in storage.md.
sizes=$(mktemp -d)
names=()
row() {   # name, folder. Measured side by side, because the big folders are slow
  names+=("$1")
  { [[ -e $2 ]] && du -sk "$2" 2>/dev/null | cut -f1 > $sizes/${#names} } &
}
voice=~/Library/Caches/blyndfold-voice
row "Simulator iPhones and iPads" ~/Library/Developer/CoreSimulator
row "iOS 27.3 for the Simulator" /System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime
row "Files Xcode copied from Vince's iPhone" ~/Library/Developer/Xcode/"iOS DeviceSupport"
row "Xcode" /Applications/Xcode.app
row "Xcode build files" ~/Library/Developer/Xcode/DerivedData
row "Voice: Qwen3-TTS model" $voice/qwen-design
row "Voice: Qwen3-TTS tools" $voice/qwen-venv
row "Voice: Qwen3-TTS takes" $voice/qwen-takes
row "Python 3.12 for the voice tools" ~/.local/share/uv/python
row "The project folder, worktrees included" ~/Desktop/blyndfold
wait
total=0
for i in {1..${#names}}; do
  kb=$(cat $sizes/$i 2>/dev/null)
  (( total += ${kb:=0} ))
  printf "%6.1f GB  %s\n" $(( kb * 1024 / 1e9 )) "$names[i]"
done
rm -r $sizes
printf "%6.1f GB  TOTAL\n" $(( total * 1024 / 1e9 ))
df -k /System/Volumes/Data | awk 'NR==2 { printf "%6.1f GB  free on this Mac\n", $4 * 1024 / 1e9 }'
