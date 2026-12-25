# Pick up here

Updated 2026-12-25 by the cloud run of task 40. This replaces the older handoff.

**Nothing runs on Vince's Mac for now** (his words, `work/decisions.md`): work goes to the cloud, up to 6 agents in parallel. The Mac steps below wait for his yes.

**Vince, to start:** open a terminal and paste
`cd "/Users/vincee_ong/Desktop/blyndfold/.claude/worktrees/brains" && claude`
then say: **"Read CLAUDE.md and work/handoff.md. You are the lead. Continue."**

## Where things stand
| Module | State |
| --- | --- |
| 1 to 3 | Done |
| 4. Voice, sounds, vibration | Built. Open: the Simulator recheck, a review of the new Right sounds, Vince's test |
| 5 and 7. Study session, saving, stats | Built. **Waits for Vince's iPhone test on `brains-5-and-7`** |
| 6, 9, 10 and 12. Flashcards, tabs, sets, notes to cards | Only the rules, no screens. All on `joined-logic` |

| Branch | What it holds |
| --- | --- |
| `brains-5-and-7` | Modules 1 to 5 and 7, with task 36. This is what Vince tests |
| `voiceover-fix` | `brains-5-and-7` and a small VoiceOver fix (task 40). **Not merged, not built in Xcode** |
| `joined-logic` | `voiceover-fix`, `all-logic` (6, 10, 12) and `tabs-logic` (9). **Not built in Xcode.** Report: `work/reports/40-joined.md` |
| `all-logic`, `tabs-logic`, `module-6-logic`, `sets-logic`, `last-fixes-5-7` | Older steps, all inside the ones above. Do not build on them |

Nothing of this is on `main`.

## What to do next, in this order
1. **Merge `voiceover-fix`** into `brains-5-and-7`: four small edits in `Screens` and `Output`.
2. **On the Mac, when Vince allows it:** build `brains-5-and-7` for the iPhone. No warnings from our code. Then the logic tests with the real Accelerate, the drag tests, and what is left of "What the Mac must still do" in `36-last-fixes.md` (see `34-mac-check.md` and `39-read-rest.md` for what is done).
3. **Vince tests** modules 5, 7 and the voice with `work/vince-checks.md`. With VoiceOver on: is it silent after Skip and Keep going? Passed already: Zoey in airplane mode, both AirPods out pauses. One AirPod out does nothing yet: that is T-13, modules 13 and 15.
4. **Swift Playground:** Vince opens the project there once. Then the page "Voice test" and `Logic/VoiceTestCard` go.
5. **Only after his OK:** `joined-logic`. Read `work/reports/40-joined.md`, build it, then module 6. Ask Vince its questions, one at a time, when their module comes.

## Vince's rules for working
- **Cloud runs are allowed again**, up to 6 agents in parallel, and nothing runs on his Mac for now.
- **No sound on his Mac, ever.** Simulator only with a temporary copy where all three outputs have volume 0: `Speaker` (`utterance.volume`), `SoundPlayer` and `PiecePlayer` (`mainMixerNode.outputVolume`). Never the Mac's volume.
- Short, plain words. One question at a time. Say whether he has to do something.
- Remind him to go through the edge cases when the app is almost done.
- He does not want to email Apple about the voice or AI help.

## The voice (decided)
- Phonon 31M, Zoey by default, Toby and Easton later in Settings. Apple's voice reads while it loads and when it fails. Options at normal speed: slowing made them fuzzy.
- Everything is inside `My App.swiftpm`: Apple wants every resource in the ZIP. ZIP about 132 MB, the limit is 500 MB.
- The model and Phonon's compiled core are **not in git**. They are in place in this folder. In a new copy run `work/voice-test/get-model.sh` (184 MB), or copy `Output/VoiceModel` and `Phonon/PhononCore.xcframework` from here. Without the core the app does not build.

## Decided on 2026-12-24 (all in `work/decisions.md`)
- No way back to an answered question. Multiple choice stays at its first and last option. Practice plays in both ears.
- Streak: only a finished set counts, on the day it is finished, whatever the score. Minutes alone do not count.
- Questions of the cloud check that wait for their module are in `work/ai-log.md` and `work/reports/26-cloud-check.md`.

## Traps
- Vince's Xcode has **this** folder open. Merge only when `pgrep -x xcodebuild` is empty and he is not building.
- Never `git checkout .`, `stash` or `clean` in `~/Desktop/blyndfold`: it holds old files of module 4 that are not committed.
- Every `xcodebuild`: prefix `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`, add `-packageAuthorizationProvider netrc`. Simulator builds need `ARCHS=arm64` or a named Simulator.
- 8 GB of memory and about 16 GB of free disk: one build and one Simulator at a time, delete build output afterwards.
- Coders work in their own worktree (`isolation: "worktree"`) on a branch from `origin/brains-5-and-7`. The lead merges here.

## Small things still open
- Copy the Phonon samples from `~/Library/Caches/blyndfold-voice/phonon-samples` to the branch `worktree-voice-samples`, and add Phonon's downloads to its `work/storage.md`.
- Delete the old Qwen voice (3.4 GB: `qwen-design`, `qwen-venv`, `qwen-takes` in `~/Library/Caches/blyndfold-voice`), now that Phonon is chosen. Tell Vince first.
- Measure on the iPhone 13: saving with a long history, and the slowest start of the voice (the limit is 4 s).
- Rotate check, T-07 in Swift Playground, ui-spec 4.6 with a finger yes or no, the recorder's "Check first" (module 13).
