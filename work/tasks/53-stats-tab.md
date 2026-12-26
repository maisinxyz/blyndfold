# Task 53: Stats, One session, See answers

Module 9. ui-spec 4.12, 4.13, 7. engineering-spec 3.9. D-42, D-59, D-68, D-101, D-104, D-105, D-150. `work/reports/38-tabs-logic.md`, "What the Mac must do" 4, 5 and 8.
**Pictures:** 18, 19, 70, 78. Drawings: StatsMix, StatsEmpty, Session.
**Rules:** `/home/user/tools/RULES.md`. Rows, tiles and buttons of later features stay out, and the parts next to them close the gap (ui-spec 1.2). Sessions start only through `TabsModel.start`.
**Files:** `Screens/StatsTabView.swift`, new `Screens/Stats*.swift`, `Screens/OneSessionView.swift`, `Screens/Tape.swift`. New small parts in `Logic/` with tests.

## Build
1. Stats from `StatsPage`: today, streak, calendar with chosen day, legend, top sets with the period switch, last sessions, Study the ones I missed. "See your recap" stays out. The page is made anew only when sessions, sets or the day change, never at every redraw.
2. No data (70), "Start studying" goes to Study.
3. All sessions: plain page with a back arrow and lazy rows.
4. One session from `SessionFacts`: filters, bar, cards under tape, button that stays at the bottom. Peeling from right to left in 0.4 s, light crackle [P], again covers it. VoiceOver: "Peel to see the answer", "Cover the answer"; the answer is never read while the tape is on. Reduce Motion: fade. The tape is drawn as in the drawing: woven, shine, torn ends.
   After `keeper.peel(row)` the tags and numbers are as in `40-joined.md` question 15: they change when the page is opened again.
5. See answers: a button on Set finished that opens the same page with `SessionFacts(round: engine.finishedRound, ...)`. The page of Set finished belongs to the session "questions" (pictures 17 and 68): make the smallest edit in today's `SessionPageView` or `ContentView` and tell the lead, so that they keep it.
6. Take away the page Numbers, `Logic/Numbers` and its test, when nothing else uses them.
7. Bars, colours and calendar say their meaning in words too (labels, "39 right"). The calendar keeps seven columns with larger text.
