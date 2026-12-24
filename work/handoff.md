# Pick up here

Updated 2026-12-24, about 02:00. In a new chat in `~/Desktop/blyndfold`, paste:

> Read CLAUDE.md and work/handoff.md. You are the lead. Tell me in a few lines where we are and what came back from the cloud, then start with the voice.

## The modules
| # | Module | State |
| --- | --- | --- |
| 1 | The 3D head | Passed by Vince, on `main` |
| 2 | Reading head movements | Passed by Vince, on `main` |
| 3 | Cards and starter sets | Passed by Vince, on `main` |
| 4 | Voice, sounds, vibration | Built, not passed. The voice must be replaced, and Vince's iPhone results are missing |
| 5 | Study session | Rules written in the cloud, last fixes and retest were running. No screen yet |
| 6 | Spoken flashcards | Not started. Needs T-15 on a real iPhone first |
| 7 | Saving and score | Logic written in the cloud, together with 5 |
| 8 | Question screens | Not started |
| 9 | Tabs | Not started |
| 10 | New and Edit set | Not started |
| 11 | First run | Not started |
| 12 | Folders and notes | Not started |
| 13 | AirPods recorder and its tests | Recorder built, 31 tests, reviewed twice. Never run on a phone |
| 14 | Camera | Not started |
| 15 | AirPods | Not started. Needs recordings from 13 |

Vince tests every module last. Nothing from 5, 7 or 13 goes to `main` before he has passed the modules in order.

## 1. The voice (Vince's main wish)
- The iPhone voice is "too robotic and monotone", and the voice "should be very pleasant".
- He heard a draft of Kokoro's voice Heart: "its okay but it doesnt have the intonation or human-like sound quality that I wanted". That was lines 1 to 4. He has not heard Bella. The other four planned voices were never made.
- The plan itself is not rejected: natural recordings of all fixed texts ship as sound files and play offline. Sets people make themselves keep the best Apple voice on the iPhone.
- Qwen3-TTS round 1 (2026-12-24): Warm "too droozy", with static. Calm "too calm". Lively "way too high, sounds unnatural". He wants: natural, smooth, with intonation, upbeat but not too much, between Calm and Lively but closer to Calm, not too fast, every word pronounced.
- Round 2: Nora, Sam, Ava, Leo. Listen: `work/voice-options/qwen/listen.html` on branch `worktree-voice-samples`. Waiting for his pick. The words are not checked by ear. Separate recordings of one description do not sound like one person, so the real recordings need long takes that are cut, or the Base model (another download, ask first).
- Still possible: his own voice or a friend's, or a paid ElevenLabs plan.
- Changing to recordings touches D-43 and D-44 [S]: show him the exact sentences and get his yes first.
- Files: `work/tasks/19-voice-samples.md`. Heart and Bella are in `work/voice-options/` of the main folder; the Kokoro model is deleted. Everything downloaded and its size: `work/storage.md`, measured by `work/storage.sh`.

## 2. Finish module 4
- Code: branch `module-4-sound`, `8040c1c`, pushed. The same app code and tests lie uncommitted in this folder, so Run in Xcode gives this version. **Do not run `git checkout .`, `git stash` or `git clean` here.**
- New Right sounds (version B, Rise, picked by Vince): 89 tests pass. He heard them on the Mac.
- The Simulator recheck was stopped when Vince ended the night. Only the test run (point 6) is done. Still to do, on 8040c1c: all sounds load and play, the row "Right, 1 to 6 in a row" and everything that ends it, a missing `right-5.wav`, the page at normal and largest text, opening and closing 10 times. Task: `work/tasks/18-streak-sounds.md`. Throwaway Simulator: "Blyndfold module 4 check", `3F826974-B28C-40BE-BA19-A4D7E1A20EA5`, shut down. The new part also had no separate review yet.
- Then Vince goes through "Module 4" in `work/vince-checks.md` on the iPhone 13. No results from him yet. After his OK: commit on `main`.

## 3. What came back from the cloud
- Branch `brains-5-and-7`. At 01:58 the session rules, card order, score and saving were pushed, up to `877f33f`. The cloud's own check (3 fails) and review (2 must fix, 4 should fix) are answered with fixes, and 311 tests pass there by its own count. A last small round of fixes and a full retest were still to come. Nothing of it was compiled in Xcode, and the lead on the Mac has not read the code.
- Run: trigger `trig_018ciFeJKetpjA3JTwZNcN7L`, session `cse_01MjqZDGosgXm1uimsAquprE`, https://claude.ai/code/session_01MjqZDGosgXm1uimsAquprE. "Idle" can mean that its lead waits for an agent.
- It should end with `work/reports/brains-report.md` on that branch. Read it, and bring its questions to Vince. One is known: `SessionRecord` has no field for "round finished".
- Then on the Mac: merge the newest module 4 into it, build, run the tests. Check that:
  - the next question waits for the finale: the task was written with a fixed 1.1 seconds, now use `SoundPlaying.length(of:)`
  - late reports from an old question are ignored
  - it pauses when the app is not in front
  - without headphones the voice says left and right

## 4. AirPods recorder (any time, no hurry)
Branch `recorder`, `2a68b61`, pushed. Vince opens it with
`open "/Users/vincee_ong/Desktop/blyndfold/.claude/worktrees/recorder/Recorder/Recorder.swiftpm"`, runs it on the iPhone with AirPods in, and does only **Check first**. It says READY TO RECORD or NOT READY. He AirDrops the file, and the lead checks it before any long recording. After that: T-01, T-02, T-03, T-06, T-13, prompts, no prompts, T-05. Known gap: on a bus, GPS stops when the phone is locked.

## Still open for Vince
- Rotate the iPhone: the app stays upright.
- T-07, the Swift Playground test in `work/vince-checks.md`.
- Spec 4.6, finger yes and no: 0.17 for head down and no 0.4 second wait. Yes or no?

## How Vince wants to work
- At most 3 agents at once on this Mac, not counting the lead. One Simulator at a time.
- Short messages in plain words that say whether he has to do something. A module that is ready starts with "Ready for your iPhone".
