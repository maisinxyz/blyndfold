# Task 16: the logic of modules 5 and 7

December 24, 2026. Branch `brains-5-and-7`. Nothing went to `main`.

**Update on the Mac, 2026-12-24 (task 20):** the open mistake N3 is fixed with the saved field `isCorrecting`, approved by Vince. Merged with module 4 (8040c1c). 322 tests pass on the Mac with no compiler warnings, and the app builds in Xcode for the Simulator. Changed since the text below: only the card being corrected is marked for correction, Previous question works once per question also after flipping back, and any answer ends a correction [P]. This replaces what the text below says about N3 and "used up on both cards". Question 9 is answered. Not yet done: a check and review of the merged code.

## For Vince, in short
- **The rules of a study session and the saving are built and tested.** There are no screens yet, so there is nothing to try on your iPhone. The Mac connects it first.
- A test plays your whole Biology set: right, wrong and skipped answers, one correction, the app closed halfway and opened again. The place, the score, the missed cards and the study time come out right.
- **All 317 tests pass** on Linux, with no warnings. The app itself was **not** built: there is no Xcode here.
- A checker and a reviewer looked for mistakes. Almost everything they found is fixed. **One rare mistake is still open.** It cannot happen until flipping cards is connected (module 9). See "Check and review".
- There are 10 questions for you below. Nothing waits for them: each has a working default.

**The tricky parts in plain words**
- *Late voice.* Every text the voice reads gets a number. When the voice says "done", the engine looks at the number. An old question can never push the new one forward.
- *Nothing gets lost.* Your answer is saved before the sound plays. The place already points at the next card.
- *Round and sitting.* A round is all the cards. A sitting is one time you sit down. One round can take several sittings, and each sitting has its own line in Stats.
- *Safe files.* The app writes a new file next to the old one and then swaps the names. After a crash you have the old one or the new one, never half of one.

## What was built
| Part | Files | What it does |
| --- | --- | --- |
| Shared types | `Logic/SessionTypes`, `AppSettings`, `SessionPorts` | The types of 4.3, and the agreements between the parts |
| Session engine | `Logic/SessionEngine` and its five parts (`StartAndEnd`, `Question`, `Answer`, `Pause`, `Round`), `SessionEngineSettings`, `SessionState`, `LiveClock` | 4.4, 3.4 and 3.5 for multiple choice, true or false, this or that |
| Card order | `Logic/CardPicker` | Order, hard cards spaced, practice, a saved place repaired after a set was edited |
| Numbers | `Logic/Score`, `StudyDays`, `Stats`, `Flipping` | Score, best run, minutes, streak, calendar, periods, filters, flipping time |
| Saving | `Store/JSONFile`, `Store`, `SessionKeeper` and its two parts (`Progress`, `Rounds`) | `sets`, `progress`, `sessions`, `settings` and `app-state` files, sessions, places, missed cards, reset |

**Left out on purpose**
- `Folder`, `Draft`, `DraftCard`, `HeadProfile`, `Move`, `PhoneSample` and their files: only later modules need them.
- Flashcards. Their places are marked `MODULE 6`. Until then they are left out of a round, and a set of only flashcards does not start.
- The first run's round of 5 Biology cards, and the warm-up rules (module 11).
- Marking a card as "looked at" when the tape is peeled: the field is saved, the screen of module 9 sets it.

No existing file was changed.

## Test output
```text
swift test   (Swift 6.1.3, Linux, clean build, 0 warnings)
Test run with 317 tests passed after 8.170 seconds.
Test run with 317 tests passed after 8.309 seconds.
Test run with 317 tests passed after 8.081 seconds.
```
90 of these tests were there before. How it was run: swift.org is blocked on this machine, so Swift came from Ubuntu's own package archive.

## Questions for Vince
**All answered on 2026-12-24, see `work/decisions.md`.** Questions 1, 2, 4 and 10 change something: task 24.
Each one says what is built now.
1. **"This round was finished"** has no field in `SessionRecord` (4.3), but the streak needs it. Built: a list of finished sessions next to them in `sessions.json`. Add a field to the spec instead?
2. **Reset stats with a round still open.** Built: the place and its answers stay, as 3.9 says. So old misses from that round can come back on the missed list. Is that what you expect?
3. **"Nod to go again" in pocket mode.** Built: the whole set, and if you missed some it asks which. Or straight to the missed ones?
4. **After the 8 seconds in pocket mode** the session closes, so Set finished is gone when you take the phone out. Is that right?
5. **Lost headphones or a call:** built without the Pause sound, because it could come out of the phone speaker. OK?
6. **Exactly 3 cards left:** a missed card should come back after 3 others, but the round ends after the last new card. Built: it does not come back then.
7. **Practice or hard cards:** near the end of a round, a practice card can make a third hard card in a row. Built: practice still comes back. Or leave it out?
8. **Hard cards at the end:** the rule spreads hard cards only while easier ones are left, so a round can end with several hard ones. Fine?
9. **Flipping back on Study and then Continue:** built: the card is asked again, but your first answer stays in the score (one rare exception, see the open mistake). To fix that, may 4.3 get one extra field?
10. **The week in Stats:** built from Sunday to Saturday, like your calendar picture. Or follow the phone's setting?

## Every [P]
**From the specs, built as written:** all times and numbers of 3.4 (1 s, 8 s, 1.1 s, difficulty steps, over 0.6 is hard, practice after 3 to 5 cards, at most twice), the types of 4.3, the states of 4.4, strictness of 4.5, the [P] rows of 3.2, 3.3, 3.5 and 3.9.

**Sound and time**
- Pocket words start 1.5 s after Set finished begins. Practice plays in the right ear. Without headphones it has no side.
- Without headphones the voice says "Left: ..." and "Right: ...". For one missed card it says "Nod for only that one."
- Answer now plays again whenever the window opens again.
- One repeat after silence for each question. Turning to another option does not give a new one, a resume does. In the check, the 8 s start when "True?" has been said.
- No Pause sound when the app is left, headphones are lost, a call comes in, or iOS cuts the voice. No Play again when only Set finished follows.
- If iOS stops the voice and nobody says why, the session pauses. A text that was cut off never counts as heard.

**Movements**
- In the check and at "whole set or missed", drags and keys do nothing: only the head and the buttons. Three stem presses do nothing in the check, and no presses count at "whole set or missed".
- An unclear nod or shake at "whole set or missed", or at the end in pocket mode, counts without a check.
- Multiple choice, while the question is first read: a finger nod does nothing, a turn right goes to option 1.
- A head can turn left on this or that (4.4), a finger cannot (3.2): `ManualSource` never sends it.
- Switching the mode lets the voice read on, and drops a half-done movement.

**Pause and end**
- An iOS permission box is no pause. While it is open, leaving the app does not pause.
- A pause at "whole set or missed" saves nothing and asks again on resume.
- The pocket offer ends when the phone comes out or the app is left.
- A round is saved as finished right after the last answer, before its sound.

**Previous question**
- It goes one card back, also to a practice card. It is used up on both cards. The session then goes on where it was. After flipping back, a card that already had an answer can use it once more.
- A corrected answer takes the place of the old one. A card met again after flipping back keeps its first answer. Previous question can still replace it. One mistake is open here, see "Check and review".
- Right in a row counts practice too, and starts at 0 after Continue.

**Card order**
- True or false always shows True, then False. Shown answers are saved with the place.
- The first time through keeps the set's order, also when some cards are hard. "First time" ends when the whole set was finished or flipped through once.
- Practice always stands before the last new card. Coming back after 3 to 5 cards wins over the two-hard rule. Waiting new cards may change places to keep that rule.
- Cards added during a round wait for the next one. Answers that no longer fit an edited card are made again.

**Missed, difficulty and rounds**
- Missed follows your newest first try, at every answer. Difficulty changes once per round: when it ends, or when a new round takes its place. A picked round counts at every save, because it cannot be continued.
- Practice is never saved as an answer.
- After a picked round, Study missed and Study again stay picked. Study again after a round of missed cards is the whole set.
- Picked cards from several sets move all those sets to the front, but not the set on Study.
- Continue opens the place that was saved last. A set has one whole-set place and one for the missed cards. Flipping moves the whole-set place.

**Days and stats**
- Minutes are rounded down. Any finished round counts for the streak. "Days studied" is a day with any active time. One session counts for at most 24 hours, against damaged files.
- Week, month and year are the calendar's. Picked cards from several sets share the time by number of answers.
- "Missed" in a period is the newest first try in that period.
- A sitting is saved once something was answered, also only practice or a correction. Only listening and leaving is not. So a session can have 0 answers and still have minutes.
- Flipping: the 30 s after the last touch count.

**Files**
- A file that cannot be read is renamed, such as `sets-unreadable-1.json`, and the app starts fresh. A file of a newer app version is treated the same way. If a file cannot be opened at all, nothing is written over it.
- The words for the user are in `StoreProblem.text`. No spec has them yet.

## Check and review
Details: `brains-check.md` (cell by cell for 4.4), `brains-review.md`, `brains-tests.md`.

| Found | Fixed |
| --- | --- |
| A picked round lost its missed cards when iOS closed the app | Yes, counted at every save |
| Starting a new round instead of Continue lost the old misses | Yes, they count and the app asks about them |
| An old round could put a card back on the missed list | Yes, the newest answer wins |
| A sitting with only practice or a correction lost its time | Yes |
| Practice could make three hard cards in a row | Yes, except near the end (question 7) |
| A damaged number in `sessions.json` crashed Stats | Yes |
| The Pause sound could play out of the phone speaker | Yes (question 5) |
| Flipping back could change the score | Yes (question 9) |
| A correction after Continue could change the next question | Yes |
| A correction was dropped if the next card was deleted in between | Yes, but see the open mistake below |
| A round with nothing to ask could give a streak day | Yes |
| Tests that proved too little (stops of sound, engine and files together) | Yes, new tests |

**Still open: one mistake (N3 in `brains-check.md`). The last check round is a FAIL because of it.**
- What happens: a card that already has an answer can lose its first answer, although you never went back to it.
- When: you flip back on Study, press Continue, use Previous question from a card you had already answered, leave right then, flip on or delete a card, and Continue again. In 5,500 random rounds it happened 4 times.
- Why: the saved place has one mark, `usedPrevious`. It cannot tell "this card is being corrected" from "Previous question was used here".
- Why it is not fixed: it was the third miss on the same rule, so the work stopped there, as the task says.
- Way out: save which card is being corrected, as one extra field in `Place` or `QueuedCard`. That changes 4.3, so it needs your yes. Do it before module 9.

**Known and left**
- If no card of a set can be asked any more, its old answers stay in the place and do not reach the missed list.
- If the app dies between writing two files, the last card is asked again and Stats counts it twice. Very rare. The score stays right.
- The strictness numbers are in `AppSettings.swift`. 4.5 wants them in `DetectorSettings`, but that file could not change in this task. Move them in module 14.
- `sessions.json` is written whole after every answer. With 1,000 sessions that took about 0.08 s on this machine. Measure it on the iPhone 13.

## Not tested
- **Not run at all:** the app in Xcode, on iOS, in the Simulator or in Swift Playground. The code uses only Foundation, but only the Mac build proves that it compiles in the app.
- Real voice, sounds, vibration, headphones, calls, Siri, permission boxes, stem presses, AirPods and camera. Tests used stand-ins.
- `LiveClock` with real touches. A phone that is locked or runs out of battery during a write.
- How the sounds feel together: Play again and the question start at the same moment, and so do Got it and the next option. Listen on the iPhone.

## What the Mac must do to connect it
1. Merge `brains-5-and-7`. Run `swift test` in `LogicTests/`, then build the app with Xcode. Look for warnings about our names `Result` and `Progress`. Where Swift's own is meant, write `Swift.Result` or `Foundation.Progress`.
2. **Change `Inputs/ManualSource.swift`,** and the two files that call it. Today it makes its own question id, so the engine would drop every drag. Exact change:
   ```swift
   func setUp(for kind: CardKind, question: UUID) {
       sideways = kind.sideways
       detector.counting = kind.counting
       detector.question = question
   }
   ```
   Remove the comment line that starts with "shortcut:". `ContentView.swift` (lines 83 and 85) and `ManualSourceTests.swift` call the old one and must pass an id.
3. Make the parts once, when the app starts:
   ```swift
   let folder = URL.applicationSupportDirectory
   let starters = (try? StarterSets.load(from: AppFiles.url("starter-sets", ext: "json"))) ?? []
   let store = Store(folder: folder, starterSets: starters)
   let keeper = SessionKeeper(store: store, date: { Date() }, calendar: { Calendar.current })
   let engine = SessionEngine(voice: speaker, sounds: soundPlayer, vibration: haptics,
                              clock: LiveClock(), picker: CardPicker(), keeper: keeper)
   ```
   Handle a failed load of the starter sets as `CardListView` does today. An empty list would be saved as "no sets".
4. Copy `engine.onChange` into a small `@Observable` object, and let the plain screen draw `state`. Screens only read `state`.
5. When `state.question` changes, call `source.setUp(for: state.kind, question: state.question)`. Send `source.onMovement` to `engine.movement`.
6. Buttons: `tapAnswer`, `skip`, `pause(.button)`, `back`, `resume`, `exit`, `chooseScope(onlyMissed:)`, `confirm`, `studyMissed`, `studyAgain`. Remove the Turn / Lean switch (module 5).
7. Start with `keeper.continueRound(of:)`, else `keeper.newRound(of:)`, and give it to `engine.start`. `nil` means there is nothing to play: say so on the screen. If the phase stays `idle` after `start`, the same.
8. Pauses: the scene is not active `pause(.leftApp)`, headphones gone `.headphonesLost`, a call or Siri `.interruption`. `AudioSession.swift` is the place for the last two. Around an iOS permission question: `permissionBox(isOpen: true)`, then `false`.
9. Set `engine.hasHeadphones` at the start and when the audio route changes. Set `mode`, `strictness`, `voiceSpeed` and `haptics.isOn` from `store.settings`. `inputIsLive`, `pocketMode` and `stemPress` wait for modules 14 and 15.
10. Show `store.problems` to the user. In lists, skip a set id that no longer exists, and expect sessions with 0 answers.
11. Before the first question the pause screen has no number: when `state.card` is nil, leave out "question 0 of 15".
12. Plain screens for module 7: `Score`, `StudyDays`, `Stats`. Give `Stats` the set of every card that still exists.
13. Later modules: camera and AirPods must look for `state.head`, not `kind.counting`, or they miss the shake in the check and the turn left on this or that. Flipping (module 9) must send `.started` first and hand over the answers the place already has, or they are lost.
14. Then the normal check on the Simulator, T-07 at the end of module 5, and Vince's test on the iPhone.

**Line for `work/ai-log.md`** (that file could not change in this task):
"2026-12-24, modules 5 and 7 logic (task 16, cloud session; coders and reviewer on Opus, checker on Sonnet, runner on Haiku): session engine, card order, score, study days, stats and saving, 317 tests on Linux. Not built in Xcode yet. Report: `work/reports/brains-report.md`."
