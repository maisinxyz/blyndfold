# Task 26: full check of modules 5 and 7

2026-12-25, branch `cloud-check-5-7`, with `brains-5-and-7` merged in up to 0706c84. The checks ran on the code before tasks 32 and 33 (Phonon voice). Those change nothing in the session or the saving. The suite ran again after them.

## Short summary
- **Checked:** every rule and table of the session, saving under stress, Vince's nine answers, the words, days and clocks, long random runs. Then every old finding again on the new code.
- **Tests:** all 399 logic tests pass on Linux, no warnings (Swift 6.1.3).
- **Found:** no crash, no question that waits for ever, no lost answer in normal use. About 25,000 random rounds with 116,000 answers and 15,000 force-quits broke no rule except two small ones about card order, listed below.
- **Fixed: 3 saving mistakes**, each with a test that failed first. Another agent retested them: all pass.
- **Gone by itself: 2**, with Previous question.
- **Still open:** a few things for Vince, and things that can only happen from a later module. See the table.
- **The Mac must still:** build the app with no warnings, run the logic tests, and Vince tests on his iPhone. Nothing here ran on Xcode, a Simulator or an iPhone.

## Findings
Paths are in `My App.swiftpm/`. Details: `26-recheck.md`, `26-days.md`, `26-random.md`, `26-retest.md`.

| What | Weight | Result |
| --- | --- | --- |
| On a full phone, a failed save kept the last free space, so the place was not saved either (`Store/JSONFile`) | medium | **fixed**, 156f0c1 |
| App closes right after the last answer: the round never counted as finished (`Store/SessionKeeper`) | small | **fixed**, 95fdda2 |
| Reset stats cut off halfway looked done, but old misses stayed (`Store/Store`) | small | **fixed**, b620d64 |
| Every answer writes the whole history again, so it gets slower after months | medium | open, question 1 |
| A round that ended on a full phone is only saved at the next answer | small | open, question 2 |
| No Space or arrow keys, no hint "Go left and right to shake" | small | open, question 3. Screen work, not `Logic/` or `Store/` |
| A picked round, app closed between two files: the wrong answer is in Stats but not on the missed list | small | not fixed, costs more code than it is worth |
| A head movement that began before the Answer now sound still counts | medium | module 14 |
| Switching to camera or AirPods at "whole set or missed" does not say how to answer | small | module 14 |
| The exit card can say the wrong thing about the saved place, both ways round | small | modules 9 to 11, one fix for both: put `round.isOver` in the state |
| Flipping back lets a card be practised 4 times, not 2 | small | module 9, question 9 |
| A nod after picked cards does not ask which cards | small | modules 9 and 15, question 8 |
| Phone clock set back by hand: a card answered right still counts as missed in Stats | small | module 9: remove the sort in `Logic/Stats.swift:56` |
| Starting again after a missed round can replace an open whole-set round | small | module 9 |
| Flipping back after the last new card, in the same sitting, would not be saved | small | module 9, by reading. Comes with the fix of 95fdda2 |
| "Only the missed" before the set was ever finished: hard cards are not spread, up to three in a row | small | module 9. One line in `Logic/SessionEngineStartAndEnd.swift`: `request.inSetOrder = false`. Tried, works |
| A third hard card in a row after the top card was deleted | small | module 10 |
| `sets.json` cannot be opened once: Continue damages the saved place | small | module 10, settle this first |
| "Start, 1 cards" | small | module 10, no set has one card yet |
| Reset stats during a pause brings old answers back | small | not possible today. Matters if a pause screen ever offers it |
| A correction changed an older round. Stats and the missed list disagreed | - | gone with Previous question |

**Known and left as it is.** If the app dies in the few milliseconds between two files at the last answer, that card is asked again and the round is in the history twice. The streak counts days, so it stays right, unless the round is continued on another day: then both days count. The missed list and difficulty stay right.

## Questions for Vince
Each one says what is built now.
1. **Speed after months of study.** Each answer saves all old sessions again. Here on Linux that took about 0.1 s with 1,000 sessions and 0.4 s with 5,000, before the Right sound plays. It was not measured on an iPhone. First measure it on the iPhone 13. If you can feel it: may the app get one more small file for the round you are playing?
2. **Full phone.** A round that ended while the phone was full is saved again only at your next answer. If the app closes before that, the round is lost. Should the app also try when you come back to it?
3. **Keys and the hint.** Space, arrows and "Go left and right to shake" are in the spec but not built. Now, or with module 8? I would take module 8.
4. **Pause over midnight.** You pause at night and go on the next morning: all of it counts for the first day. Should the next morning count as a new day?
5. **Screen while paused.** It may turn off on the pause page. The spec says it stays on during a session. Is off right?
6. **Flying over the date line.** The streak starts again at 1 if your calendar skips a day. Keep it? I would.
7. **"Whole set or missed" in your pocket.** After 16 seconds the voice stops, but the app keeps listening. Should it stop too?
8. **Picked cards, then "Nod to go again".** All of them start again. Should it ask "all, or only the missed"?
9. **Flipping back.** Do cards you see again also get two new practice turns? Built: yes.
10. **This or that, "No" to a check** while the first answer is still being read: the second answer is never read. Read it first?
11. **Small ones.** 199 of 200 right shows 100%. And the spec says a missed card does not come back with "fewer than 3" cards left, while the app also stops at exactly 3, as you chose: may the spec sentence be changed? With 3 new cards and one practice card left it does come back.

**[P], the lead's choice in this run:** only mistakes that can happen in today's app were fixed. Those that need a later module are listed, also when the fix is one line. No new behaviour was built.

## Not run
- Xcode, app build, Simulator, screens, drag tests, `App/`, `Screens/`, and all of `Output/` that needs iOS.
- Real voice and ears, calls, headphones, AirPods, camera, vibration, a real iPhone disk, killing the process by signal (copies of the folder at each write stood for that).
- `LoudnessTests` ran against a small stand-in for Apple's Accelerate, which Linux does not have. So the real `Loudness.swift` maths is only tested on the Mac.
- swift.org is blocked in this cloud setup. Swift 6.1.3 came from Ubuntu's own archive.

## For the Mac
1. Merge `cloud-check-5-7`, run `swift test`, build for iPhone and Simulator, no warnings.
2. Vince's list in `work/vince-checks.md`, modules 5 and 7. Nothing on it changes.
3. Put the points marked with a later module into those task files.
