# 36 Review of the last fixes for modules 5 and 7

Read: `git diff 10c9551` up to `7234567`, its callers and Phonon's source. On Linux: 417 logic tests pass. No Xcode build, no iPhone, no sound. "Proven" means shown by a test, "read" means found in the code only.

## Verdict
Good. Nothing must be fixed before the Mac check. The fixes do what the task asks for the voice, the load, the sounds and Skip.

## Must fix
None found.

## Should fix
None found.

## Small
1. **Choosing the voice is outside the second try** (`Output/PhononModel.swift:65`). Read.
   - **How:** only copying and loading are tried again. `setVoice` comes after that, and it is the first time the model works. If a damaged copy loads but fails there, the copy stays.
   - **For the user:** Apple's voice at every start, the same problem as before. I could not see whether damage can show up that late, because that part of Phonon is closed.
   - **Smallest fix:** call `setVoice` in `prepareAndLoad`. The saved voice name is always a valid one, so that is safe.
2. **"Once more" is once per start, and it also throws away a good copy** (`Output/PhononModel.swift:55-64`). Read.
   - **How:** any failure deletes the copy, also a passing one such as too little memory. If loading always fails, every start copies 100 MB and prepares it again.
   - **For the user:** Apple's voice for longer after that start, and some battery. No data is lost.
   - **Smallest fix:** none now, the task asks for this. If the log shows it on the iPhone: first load again without deleting.
3. **After Phonon gives up, Apple's voice has no time limit** (`Output/SessionVoice.swift:40-42`, `Output/Speaker.swift:36-61`). Read.
   - **How:** if iOS never reports the end of Apple's text, the session still waits for ever. I know no normal way to get there.
   - **For the user:** silence, until they press something.
   - **Smallest fix:** none now. But "the session never waits for ever" in the module report is only true for Zoey.

## Checked and right
- **Time limit:** never cut off sound in my tests: slow, normal and fast, 60 s of waiting sound, late pieces, and a model slower than the voice. A lost end goes to Apple 4 s after the last sound.
- **Two timers:** neither acts on the next text. Rest never comes during a text.
- **Retry:** once per text, in the same ear. Stop, a new text, Pause and lost headphones right after the change: nobody starts again (proven, Pause and lost headphones with the real engine). In a call the text ends as cut off. A second change in the same text goes to Apple, as the task says.
- **Phone speaker:** if the headphones are gone when the change comes in, there is no retry. One gap of a moment is left: they go between the change and the retry. Then the retry starts on the speaker until iOS reports the loss, which stops it. Zoey needs about that long for her first sound. Apple's voice had the same gap before. Read.
- **Full disk:** the old copy is deleted first, which frees its space. If the second try fails too, Apple reads, and the next start tries again. Read.
- **Sounds:** the rest counts from the end of the sound, so it cannot cut off the finale. On the pause page and Set finished it comes after 30 s. In a session only a text of over 30 s can cause it, and the next sound starts the engine again. Read.
- **Skip:** the app loses no tap. I played Chemistry 6,000 times with random order: most often 9 new and 6 practice (87%), else 10 and 5 or 8 and 7. "Question 10 of 15" with 9 skipped came in 71%. A whole set takes 26 to 29 taps. This is what 3.4 asks: skipped is missed, practice comes back after 3 to 5 cards, does not count, and does not come back when skipped.
- **Tests:** I broke the code in 12 ways. 11 made tests fail. The other one, not clearing `canReadAgain` for a new text, changes nothing the user can notice.
- **Swift:** `PhononModel`, `PhononVoice` and `SessionVoice` give no errors or warnings in Swift 5 and Swift 6 mode, with stand-ins for Apple's parts and Phonon (Swift 6.1, not Xcode's). `SoundPlayer` and `PiecePlayer`: only read, no mistake found.
- **Numbers and explaining:** no tunable number outside the settings. `PhononVoice` can now be explained in one minute per part.

## Not checked
- The real build and its warnings, and task points 5 (VoiceOver behind the pause page) and 6 (`Assets.xcassets`): this diff changes nothing for them.
- `PhononModel` and `SoundPlayer` have no automated test. By hand: close the app during its first load and open it again. Leave the pause page for 40 s, then Keep going.
- What iOS really sends when AirPods connect. If it sends two changes, Apple still takes over in the middle of a sentence. By hand: start a long question on the speaker and connect AirPods halfway. Neither this nor the first load is in `vince-checks.md` yet.
