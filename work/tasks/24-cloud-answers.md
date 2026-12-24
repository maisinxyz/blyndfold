# Task 24: Vince's answers to the cloud questions

**Goal.** Build the four answers that change something (`work/decisions.md`, 2026-12-24). The specs are already changed: engineering-spec 3.4 step 9, 3.9, 4.3 and 4.4, ui-spec 4.11 and Reset stats.

1. **Finished field.** `SessionRecord` gets `finished: Bool`. The separate list in `sessions.json` goes, with the code that only served it. A file saved by an earlier build must still open without losing a session, and the rounds in its old list count as finished. No such file exists outside our own test devices, so keep this small.
2. **Reset stats** also removes every open round (all places). Afterwards every set starts at its first question, and no old miss comes back.
3. **Set finished after pocket mode.** After the 8 seconds the offer "Nod to go again" ends: voice, sounds and head stop, a late nod does nothing, but the page stays with its buttons. Being on that page must not keep the screen or the sound session on. Leaving the app or taking the phone out ends the offer as before.
4. **First day of the week** in Stats follows the phone's calendar. Check first: the keeper gets `.current` already, so this may need only a test with a calendar that starts on Monday and one that starts on Sunday.

Questions 3, 5, 6, 7 and 8 stay as built. If one has no test, add it.

**Files.** `Logic/`, `Store/`, `LogicTests/`. `App/SessionModel.swift` and `Screens/` only if it does not compile without: another coder works on task 23 (voice test page) in the same folder at the same time, in `Output/`, `Screens/`, `Package.swift`, `App/`. Never undo or format files you did not change.

**Rules.** Failing test first. This Mac has 8 GB: before `swift test`, wait until no `xcodebuild` runs. No Simulator, no app build: the lead does that after task 23. Nothing may be heard. No commit, no push, no worktree switch. Leave `work/decisions.md` and the specs alone.

**Done means.** All logic tests pass without warnings. Report: what changed, new [P], unsure points.
