# Task 55: Settings

Module 9. ui-spec 3.7, 4.16, 4.17. engineering-spec 3.1, 3.11, 3.12. D-43, D-44, D-73, D-75, D-115, D-119, D-127. `work/reports/38-tabs-logic.md`, "What the Mac must do" 7.
**Pictures:** 23, 24, 80 to 84. Drawing: Settings.
**Rules:** `/home/user/tools/RULES.md`. Rows, tiles and buttons of later features stay out, and the parts next to them close the gap (ui-spec 1.2). Sessions start only through `TabsModel.start`.
**Files:** `Screens/SettingsTabView.swift`, new `Screens/Settings*.swift`, `App/SettingsModel.swift` if it helps. New small parts in `Logic/` with tests.

## Build
1. Rows from `SettingsRow.groups(of:)`, words from `SettingsWords`. Hidden: Redo the warm-up, Replay the walkthrough, bus mode, reminder, background.
2. **Answer with** shows only the modes that are built (`AnswerModes`): today only manual. One choice leads nowhere, so hide the row until a second mode is built, with one line that turns it on [P]. Build the page all the same.
3. Voice: only Zoey, Toby, Easton until `Speaker` follows an Apple voice. Then the second sentence of the note about "the others" is wrong: show only the first [P]. Hear it reads the sample with the voice chosen, also right after a change, and stops when the page is left. Voice speed the same.
4. Sounds: only Tap to listen, without the sounds of later features.
5. **A change works at once,** also in a session that starts right after: strictness, number of answers, voice, speed, vibration on the engine, `Haptics`, `PhononModel`. One function does this for the start of the app and for every change, so the two can never differ. `SessionModel.init` calls it too (smallest edit, tell the lead).
6. Vibration off turns off every light tap and tick of the app (3.8), through the value that look-base has for it.
7. Reset stats: its page, then the button does it (the page is the question). Afterwards the button says that it is done [P], Study and Stats show the new state. The card stack must not bring old numbers back.
8. About: the text exactly as in `SettingsRow.page`.
9. Under the last group a plain group "Tests" with Sounds and voice and Voice test, as today. It is taken out at the end.
10. Pages slide 36 points in 0.3 s, fade with Reduce Motion. A swipe from the left edge goes back.
11. **Make `TabsModel` once.** Today `SessionView.init` in `ContentView` makes it, and SwiftUI may run that init often: each time a second break timer would start and take the notification of the real one away. Make it in `MyApp` together with the `SessionModel` (smallest edit), and hand it down.
