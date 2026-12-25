# 35 Review of the voice

Read: everything in the app that changed from `4583564` to `bd9a9e1`, and how we call Phonon. Not run: app, Simulator, iPhone. No sound was made. Logic tests: 401 passed, 399 of ours and 2 temporary ones that are removed again. "Proven" means shown by a test, "read" means found in the code only.

## Must fix
None found.

## Should fix
**1. A first load that breaks off can leave the app without Zoey for good.** `Output/PhononModel.swift:49-64`, `App/SessionModel.swift:29`. Read, also in Phonon's public source of the same commit.
- **How:** at the first start, Core ML prepares the model and Phonon copies the result, `.mlmodelc`, file by file into its folder. If the app is killed or the phone is full during that copy, half a folder stays. Phonon only looks whether the folder exists (`precompile`: `if compiled.exists() { return }`), so it never makes it again. `install` does not see it either: it checks only the files in `bundle.json`.
- **For the user:** Apple's voice at every start from then on, and only the voice test page says why. Only deleting the app helps, and that deletes their sets. The moment is short, so it is rare.
- **Also:** any other failed load, such as with little memory, is not tried again until the app is closed.
- **Smallest fix:** when loading fails, delete `PhononModels.defaultDirectory` and load once more. Nothing of the user is in that folder.

**2. A text that is made but never reported as heard leaves the session waiting for ever.** `Output/PhononVoice.swift:113-118`. Proven with the fakes: one hour later no report, and no timer runs.
- **How:** the 4 s timer stops when all sound is made. From there only the player's "heard" ends the text. `PiecePlayer.add` (`PiecePlayer.swift:42`) also drops that report silently when it has no engine or no buffer, against the promise at line 37 of `PhononVoice`. I found no normal way to get there: calls, lost headphones, a reset and leaving the app all report first.
- **For the user:** silence, with eyes closed. No 8 s repeat and no pause, because those start only after the text.
- **Smallest fix:** do not cancel the timer there. Set it to the length of the sound still to play, divided by the rate, plus `longestWait`. This also fixes 3.

**3. The 4 s limit also cuts off sound that is still playing.** `Output/PhononVoice.swift:109`. Proven: 10 s of sound waited in the player, the next piece took 4 s, the player was stopped and Apple began the text again.
- **How:** the model works ahead of the voice, but the limit counts from the last piece made, not from the end of the sound.
- **For the user:** Zoey stops in the middle of a sentence and Apple's voice starts over. Only with a long text and a model that stalls.
- **Smallest fix:** the same as for 2.

**4. Connecting headphones during a text can change the voice in the middle of a sentence.** `Output/PiecePlayer.swift:20-26`, `Output/SessionVoice.swift:30-34`. The switch to Apple is covered by our own test (`otherHeadphones`). Whether AirPods cause it on the iPhone is not checked.
- **How:** if iOS restarts the sound for the new headphones, it counts as "Phonon could not read".
- **For the user:** half a sentence by Zoey, then all of it by Apple. Spec 4.1 has Apple only while Phonon loads and when it fails, and here Phonon is fine.
- **Smallest fix:** after such a change, let Phonon read that text again once, and only then Apple. First check on the iPhone: start a long question on the speaker, connect AirPods halfway.

## Small
1. **The sounds' engine keeps running in silence** on the pause page and on Set finished, until the phone locks or the app is left (`SoundPlayer.swift:27-33`, started by `SessionEnginePause.swift:27` and `SessionEngineStartAndEnd.swift:90`). The voice rests after 30 s, the sounds do not. Costs battery only. Fix: the same rest for `SoundPlayer`. Already a question in `vince-checks.md` ("does the phone get warm?").
2. **`PhononVoice.speak` is the part Vince could not explain in one minute** (`PhononVoice.swift:68-123`): one task holds a function inside it, two ways to play (short and long), and `timer` means two things (line 59). Fix: two timers with their own names, and the reading loop in its own function.
3. **A comment is not exact** (`PhononVoice.swift:10`): for a short text the 4 s are for the whole text, not for each piece.
4. **The note on what goes with the voice test page is too short** (`VoiceTestView.swift:4`). Then nobody uses `onFirstSound` in `PhononVoice`, `status`, `timesFaster`, `isBusy` and `isLoaded` in `PhononModel`, and `SessionModel.phonon` can be private. Fix: name them in the note.
5. **Opening the voice test page leaves its voice in memory each time** (`VoiceTestView.swift:52-55`): the closure holds the page and the page holds the voice. Read, not measured. It is small, and it goes with the page.
6. **No test covers `PhononModel`**, not even a failed load. Fix 1 needs a check by hand: delete the app, install it, open it, leave at once, come back, wait, start a set. Then the same with closing it instead of leaving.

## Checked and found right
- **Reports:** every other text reports exactly once, through both voices. A stop or a new text while Phonon's failure is on its way never starts Apple.
- **Two voices:** Phonon is stopped before Apple begins, late pieces are dropped, and Apple hands over only between two texts.
- **Cut off:** a call, Siri, lost headphones, a reset of the sound system and leaving the app all end in a pause. Nothing starts again by itself.
- **Speaker:** both players drop their engine when headphones go, also when the engine change comes before that news. No Pause sound plays then.
- **Opening the app:** during a call both voices fail and the session pauses. With headphones the state is read at the start and at every change.
- **Timers:** the 30 s rest is cancelled by a new text, can never hit one that is read, and does not keep a closed page alive.
- **Main thread:** copying, preparing and making sound happen away from it. Starting a sound engine does happen on it, as before; its time is not measured.
- **Races:** `NowReading` and the text number in the engine cover stop, new text and late pieces. All of it runs on the main thread.
- **Swift concurrency:** no mistake found by reading. Not built in Swift 6 mode.
- **No way back:** nothing is left of it in code or saved data. First and last option stay and are read again. Practice plays in both ears.
- **Data:** removed fields in old files are ignored, a failed save keeps the old file, and Reset stats clears open rounds and keeps sets and settings.
- **Numbers page:** follows the phone's first day of the week and works with damaged numbers.
- **Package:** no URL in either `Package.swift`, and nothing calls Phonon's download. The licences and credits are in the project.
- **Settings:** no tunable number of the voice is outside `PhononSettings`.

Not checked: real timing, heat, memory and Bluetooth, and Phonon in the Simulator.
