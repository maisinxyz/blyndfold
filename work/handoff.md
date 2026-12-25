# Pick up here

Updated 2026-12-24, 18:00. This replaces the older handoff.

**Vince, to start:** open a terminal and paste
`cd "/Users/vincee_ong/Desktop/blyndfold/.claude/worktrees/brains" && claude`
then say: **"Read CLAUDE.md and work/handoff.md. You are the lead. Continue."**

## Where things stand
| Module | State |
| --- | --- |
| 1 to 3 | Done |
| 4. Voice, sounds, vibration | Built. Open: the Simulator recheck, a review of the new Right sounds, Vince's test |
| 5 and 7. Study session, saving, stats | Built and checked. Open: task 36, then Vince's last test |
| 6. Spoken flashcards | Only the rules are written, on branch `module-6-logic`. **Not read by the lead, not merged** |
| 10 and 12. Sets, folders, notes to cards | Only the rules are written, on branch `sets-logic`. **Not read by the lead, not merged** |

All work is on the branch **`brains-5-and-7`**, pushed. 409 logic tests pass. The last iPhone build was at bd9a9e1, before the streak rule: **build again before Vince tests**. Nothing of this is on `main`.

## What to do next, in this order
1. **The Mac check** (`work/reports/34-mac-check.md`, merged) was cut short. What ran passed, except three open points, now in task 36: a build warning, 15 fast taps on Skip counted as 9, and VoiceOver may reach buttons behind the pause page. **Not run:** Reset stats, "The whole set" on the missed sheet, the voice test page, whether Phonon really loaded, largest text, Reduce Motion, labels, iPad. Run only those, after task 36. The worktree `agent-ae9de6d3c85d62cab` can go once its agent has stopped.
2. **Task 36** (`work/tasks/36-last-fixes-5-7.md`): one coder, then the lead reads it, runs the tests and builds.
3. **Module report** for 5 and 7: every [P] and default built, a plain walkthrough of the code.
4. **Vince tests** modules 5, 7 and the voice with `work/vince-checks.md`. Passed already: Zoey in airplane mode, both AirPods out pauses. One AirPod out does nothing yet: that is T-13, modules 13 and 15.
5. **Swift Playground:** Vince opens the project there once. Then the page "Voice test" and `Logic/VoiceTestCard` go.
6. After his OK, module 6: read `work/reports/27-flashcards.md` on `module-6-logic`, merge, then the microphone and the screen.

## Vince's rules for working
- **Save usage:** one agent at a time. No cloud session without his yes.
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
