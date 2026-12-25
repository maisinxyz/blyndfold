# Task 42: shorter waits between spoken texts

Vince, iPhone 13, 2026-12-25: "the time between saying the question and saying the first option takes a bit long, half this time. also slightly long between the options for this or that questions."

**Read:** engineering-spec 3.3, 3.4, 3.9, 4.1, 4.4 (D-23, D-43). **Aim:** the first option starts after about half of today's wait. The two answers of This or that are about 0.3 s apart, from the last speech to the first speech.

## Where the wait comes from
1. A text is only made after the one before was heard. A short one is made as a whole before it plays.
2. The made sound has quiet at its start and end.
3. The way to the ear: the player and the headphones. This stays, and Bluetooth makes it longer.

Two texts cannot be made at once: Phonon makes them in line. Cancelling stops the making at the next 80 ms of sound, so a prepared text that is not wanted costs the wanted one at most that.

## Design
1. **`Speaking.prepare(_ text:, pause:)`** [P]: "this text probably comes right after the one being read, with this many seconds between the speech of the two". Only a hint. Ignored when nothing is being read. Default: does nothing, so Apple's voice keeps its own timing.
2. **`PhononVoice`** keeps one such text. Once all of the current text is made, it asks the maker for the next one and keeps that stream **unread**: the stream holds the pieces. `speak()` of the same text takes that stream, also when it is half made. The ear does not matter, it is chosen while playing.
   - Thrown away: another text, `stop()` (also when nothing is read, between two texts), cut off, voice failed, speed changed, the player's rest. A stream that is dropped ends its making. The text remembers the voice it was made with (`SpeechMaking.voice`); another voice now: made again.
   - The 4 s limit counts from `speak()`, as today. A prepared text that failed: Apple reads it, as today.
3. **`QuietEdges`** (new, `Output/`): cuts the quiet at both ends down to a fixed amount, piece by piece, so it works for long texts too. It holds quiet back until sound follows. "Quiet" is a very low height of single samples, and 0.05 s next to the speech is always kept, so soft s, f and h stay. It is applied before `Loudness`.
4. **The pause** is added as quiet samples before the prepared text: the wanted pause, minus the time gone since the end of the last text was heard, minus the quiet kept at both edges and the markers. Never below 0. At slow and fast speed it is still that many seconds.
5. **The engine** says what comes: question, then the first option (or the option that is read again); This or that: question, then left; left, then right. The step from question to option must no longer call `hush()`, because that throws the prepared text away. All other ways still do.
6. **Numbers:** `SessionSettings.questionToOption = 0.5` and `betweenOptions = 0.3`; `PhononSettings` gets the kept edge and the height of quiet. All [P]. 0.5 is a guess of half of today: nobody has measured today's wait.
7. **Voice test page** (temporary): one button plays the question and its options in a row as a session does (Multiple choice: only the first option), and the page shows the measured waits.

**May touch:** `Logic/Outputs.swift`, `SessionEngineSettings`, `SessionEngineQuestion`, `SessionEngineAnswer`, `Output/` (`PhononVoice`, `PhononModel`, `SessionVoice`, `QuietEdges`), `Screens/VoiceTestView`, `LogicTests/`. Never `Phonon/`.

## Must stay
Each text reports exactly once and never before `speak()` or `stop()` returns. Stop is silent at once. Two voices never overlap. Apple reads what Phonon cannot. 4 s limit, 30 s rest. Movements count when they did. Multiple choice reads one option and waits (D-23).

## Tests first
Order and one maker call per text. Making starts only when the current text is all made. Prepared but half made. Nothing prepared is heard, and its making ends, after a stop, skip, pause, repeat, other text, other voice, other speed, cut off. The stop between two texts. Apple's fallback. The pause in samples, also at slow and fast, and when time has already gone by. Quiet edges: soft sounds stay, pauses inside stay, any size of pieces. The engine: what it prepares for each card type, and that windows and movements are unchanged.

**Done:** all logic tests pass without warnings, the review is handled, `work/reports/42-shorter-waits.md` is written.
