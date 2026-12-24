# What this project put on Vince's Mac

`work/storage.sh` measures everything below again, in a few seconds. It deletes nothing.
Rule for the lead: every new download gets a line here and in `storage.sh`. Say the size and the free space before asking for it.

Measured 2026-12-24, in GB as macOS counts them. The Mac has 245 GB, 18.6 GB was free after the clean-up.

| What | GB | Where | Needed? |
| --- | --- | --- | --- |
| Simulator iPhones and iPads (13) | 5.8 | `~/Library/Developer/CoreSimulator` | Yes. They grow with use. Empty one with `xcrun simctl erase <name>` |
| iOS 27.3 for the Simulator | 8.9 | `/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime` | Yes |
| Files Xcode copied from the iPhone 13 | 7.0 | `~/Library/Developer/Xcode/iOS DeviceSupport` | Xcode copies them again when the iPhone is connected |
| Xcode 27 | 4.1 | `/Applications/Xcode.app` | Yes |
| Voice: Qwen3-TTS model (downloaded 2026-12-24) | 3.1 | `~/Library/Caches/blyndfold-voice/qwen-design` | Until the voice is chosen and recorded |
| Xcode build files | 0.0 | `~/Library/Developer/Xcode/DerivedData` | Made again at the next build |
| The project folder with its worktrees | 0.8 | `~/Desktop/blyndfold` | Yes |
| Voice: Qwen3-TTS tools and Python 3.12 (2026-12-24) | 0.6 | `~/Library/Caches/blyndfold-voice/qwen-venv`, `~/.local/share/uv` | Same as the Qwen3-TTS model |

Not counted: `~/.cache/uv` (0.8 GB) is an older download store that the voice tools share with other projects.

## Removed on 2026-12-24, with Vince's yes: 21 GB (51.3 to 30.3)
- Five Simulators emptied, not removed, because the drag test uses the iPhone 18 Pro Max and the 17e is our smallest screen: 18 Pro Max, 17e, iPad Air 11-inch, iPad mini, "Blyndfold module 4 check". The log of the unfinished module 4 recheck is kept in `work/reports/module4-recheck-probe.log`.
- Old module 1 test files, Xcode build files, and the Kokoro model with its tools. The Heart and Bella samples are kept.

Vince's Mac grew by 70 GB. About 19 GB of that was not from the list above and is not explained yet.
