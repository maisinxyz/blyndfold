# Task 29: hear the new voice in a study session

**Goal.** Vince tested the app and heard only the Apple voice, because the session does not use Phonon yet. For his test, a session can use the Phonon voice. Still a test: it goes or stays with the voice page (task 23).

1. On the voice test page, once the voice is loaded, a switch **"Use this voice when I study"**. Off at first. It counts until the app is closed.
2. On: the session speaks with the voice chosen on the page (Zoey, Toby or Easton), at the speed from the settings. The model stays loaded when the page closes, so it loads once per app start.
3. One small class that follows `Speaking` and hands each text to the Apple voice or to Phonon. It keeps the promises in `Logic/Outputs.swift`, also when the switch changes while something is being read: the old voice stops, `whenDone` comes exactly once. No change in `Logic/SessionEngine*`.
4. If the Phonon voice cannot read, the session goes on with the Apple voice for that text and does not hang or pause by itself. A real interruption (call, headphones lost) still counts as cut off.
5. The words stay as they are in the session. Options are read slower only if that needs no change in the engine: else leave it and say so.
6. On the voice page, say in one line that a study session uses the Apple voice until the switch is on. Make "Load the voice" easy to see: it is the first thing on the page.

**Rules.** As in task 23 and 25: nothing may be heard on this Mac (muted temporary copy, checked before each Simulator run), wait while any other Xcode build runs, `-packageAuthorizationProvider netrc`, delete your build data. The model is not in a new worktree: `work/voice-test/get-model.sh` fetches it, or copy `Output/VoiceModel` from the `brains` worktree, only reading there.

**Done means.** All logic tests pass, with tests for the new class (once, stopped, switched in the middle, fallback). In the muted Simulator: a session started with the switch on goes through several questions with Phonon, pause and Skip stop it at once, and with the switch off nothing changed. iPhone and Simulator builds without new warnings.
