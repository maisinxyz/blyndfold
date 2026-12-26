# Task 44: single words sound smooth

Vince, iPhone 13: Zoey says "iron" well inside "The answer is iron." but not as the single word "Iron", which is how an answer is read. Other spellings do not help.

**Read:** engineering-spec 3.3, 3.9, 4.1 (D-43), task 42. **Aim:** Vince compares the ways by ear on the Voice test page and picks one. Until then a session sounds exactly as today.

## The ways
One enum, `ShortWay`, and one line that chooses: `PhononSettings.shortWay = .today`. It is for texts of one to three words that are also at most `shortText` letters. All numbers in `PhononSettings`, all [P].

| Case | Page | What it does |
|---|---|---|
| `today` | A | as now |
| `calm` | B | temperature 0.3 |
| `calmest` | C | temperature 0. Every take is probably the same |
| `sentence` | D | "The answer is: Iron." and only "Iron" is played |
| `calmSentence` | E | D at 0.3 |

## Design
1. **Temperature.** Phonon can set it, but not tell or restore the model's own value, and that number is not in the repo. So a guess would change every later text, also in sessions. Instead `PhononModel` loads a **second copy** of the model only for calm texts, and the first copy's temperature is never touched. Nothing can leak. Cost: memory, and a short load.
   - `SpeechMaking.pieces(of:, temperature: Float?)`: nil is the model's own.
   - Loaded only when asked: `loadCalm()`, by a button on the page, or after the normal load if `PhononSettings().shortWay` needs it. Not loaded: the first copy says it, as today. The page disables B, C and E until then, so nobody compares the wrong thing.
   - Both copies follow the chosen voice. If that fails for one, let go of the calm copy.
   - Two calm texts at different temperatures: setting it and speaking are two steps, so a calm making waits until the calm making before it has ended.
2. **Sentence.** One wrapper gives back a stream like the maker's: it reads the whole sentence, cuts, and yields only the word. No safe cut: it makes the text as today (same temperature as the way) and yields that. So preparing ahead, stopping and the 4 s limit work unchanged. Careful: a cancelled `for await` ends as if all was made, so then nothing may be cut or made again. Failure of the maker goes through.
   - The lead-in has no full stop: Phonon speaks sentence by sentence, and then the word would stand alone again. The word is spelled by `Spelling` first. It keeps its own end mark ("Iron?"), else it gets a full stop.
3. **The cut**, a pure function `WordCut` in `Output/`: nil if it is not safe.
   - Quiet part: at least 0.2 s in which no sample is higher than a small height, with speech on both sides.
   - It counts only if the lead-in before it lasts a believable time, from the first speech: 0.35 to 0.9 s. So the gap in "cell | wall" is too late to be taken.
   - One spoken word: the last one that counts. Several spoken words ("cell wall", "dee en ay"): exactly one may count, else nil.
   - After it at least 0.1 s from the first to the last speech, or nil.
   - Cut in the middle of the quiet, so a soft s, f or h that is under the height stays. `QuietEdges` and `Loudness` do the rest as today.
4. **`PhononVoice.shortWay`** starts as the setting. A change throws a prepared text away, as `speed` does. It tells the page when no safe cut was found (`shortcut:`, goes with the page).
5. **Page**, section "One word" above "Tricky words": Iron, Sulfur, Fat, Mitochondria, Osmosis, Paris, Cell wall, DNA, True, and one typed word. Each has buttons A to E in a row that wraps or stays usable at the largest text, 44 pt, with VoiceOver labels such as "Iron, way B". Above them what each letter means. After a tap: the word, the way, the seconds from the tap to the first sound, and "No safe cut, so this was A" when that is so. A tap always makes a new take. Nothing plays by itself. Every other button on the page uses the setting, not the last way.

**May touch:** `Output/PhononVoice`, `PhononModel`, new files in `Output/`, `Screens/VoiceTestView`, one small list in `Logic/`, `LogicTests/` (new files of `Output` need a symlink in `Sources/`). Never `Phonon/`, never the engine.

## Tests first
The cut on made-up sound: no gap, two gaps, "cell wall", a word with a gap and no pause before it, soft first sound, too short after it, quiet only, lead-in too short or long. The voice for each way: what the maker is asked (text and temperature), long texts and four words untouched, prepared ahead, stopped or replaced while the sentence is made (nothing more is made, nothing heard), no safe cut, failure, changed way. `today` asks exactly what it asks now.

**Done:** all logic tests pass without warnings, the review is handled, `work/vince-checks.md` and `work/reports/44-single-words.md` are written.
