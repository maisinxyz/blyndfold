# Task 23: a page to test the Phonon voice on the iPhone

**Goal.** Vince hears Phonon 31M live on his iPhone 13, on an extra page in the app, and we learn if it is good enough. The page is removed at the end. The session keeps the Apple voice for now.

**Why.** Vince, 2026-12-24 (`work/decisions.md`): an exception for Phonon's code only, tested on an extra page in the current app. No other third-party code, no network calls in the app. Specs are not changed by you.

## Build
1. Package `https://github.com/gradium-ai/xn-ptts.git`, product `ptts`, module `PhononTTS`, an exact release version. Guide: `ios/PhononTTS/README.md` in that repository. Only settings go in `Package.swift`. Exclude x86_64 only if a build needs it.
2. Model: `phonon-31m-en-coreml.zip` from the same GitHub release. Only this model: the 40M ones are non-commercial. It ships inside the app as a folder copied whole (`.copy`, never `.process`: Xcode must not compile the models). Keep only the voices Zoey, Toby and Easton if the bundle still loads then, else keep all.
   - The model does not go into git. Add it to `.gitignore`, with a small script `work/voice-test/get-model.sh` that downloads it, checks its checksum and puts it in place. Without the model the app must still build and the page must say what is missing.
   - Files are reached through `AppFiles`.
3. One class in `Output/` that follows `Speaking`, with the same promises as `Speaker` (read the comments in `Logic/Outputs.swift`): `whenDone` exactly once, never before `speak` or `stop` returns, true when cut off. It stops at once, plays in the left ear, the right ear or both, and follows slow, normal and fast. `NowReading` and `AudioSession` exist: use them.
   - Our own `AVAudioEngine` is fine instead of `PhononPlayer` if the ears, the speed or stopping need it. Speed is a time stretch that keeps the pitch (`AVAudioUnitTimePitch`).
4. One page in `Screens/`, opened from a button beside "Sounds and voice" on `StartView`, marked `shortcut: a page to test the voice, remove when Vince has decided`:
   - Load, with how long it took, and if it was the first load. Loading never blocks the screen.
   - Voice: Zoey, Toby, Easton. Speed: slow, normal, fast.
   - One card of each kind from the Biology set, read as the app reads it: the question at normal speed, then one option at a time, each after a tap on Next (D-23). Options are read about 20% slower. The last option starts with "or". For a multiple choice question the options are written as in `~/Library/Caches/blyndfold-voice/phonon-samples/make-samples.py` (`SAID`), such as "the nucleus".
   - A field to type any text, and Speak. Stop. Left ear, right ear, both.
   - Numbers, also readable aloud to Vince later: seconds from tap to first sound (last and slowest), memory in use, heat state, and how much faster than real time.
   - The same text with the Apple voice, to compare.
   - "Use this voice in the session" as a switch that lasts until the app is closed, off at first, if that is only a line or two in `SessionModel`. Else leave it out and say so.
5. Plain look, as `PlainPage`. VoiceOver labels, larger text and Reduce Motion as everywhere.

## Rules
- **Nothing may be heard on Vince's Mac.** Simulator runs only with a temporary copy whose voices and sounds are at volume 0, checked before each run. Never change the Mac's volume. Unsure: do not run it, list it as not tested.
- One Simulator, one build at a time. Slow in the Simulator is expected: its numbers say nothing about the iPhone.
- Record every download and its size in your report (Swift package, framework, model, DerivedData). Clean up what you made in temporary folders.
- No commit, no push. No worktree switch.
- Do not touch `Logic/SessionEngine*`, `Store/` or the specs.

## Done means
- Builds for the iPhone (signing off) and for the Simulator without warnings from our code. All logic tests pass. What can be tested without sound has a test, such as `whenDone` once, when stopped, replaced or when the model is missing.
- In the Simulator, muted: the page loads the model and speaks all three voices to the end.
- The size of the built app with and without the model.
- Whether the package has a chance in Swift Playground (binary target, tools version 6.0), as far as you can tell from documentation. Say what you know and what you guess.
- A list, in plain words, of what Vince must do and listen for on the iPhone.
