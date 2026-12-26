# Task 54: Break

Module 9. ui-spec 4.15 (without the game), 3.7, 7. engineering-spec 3.10, 3.11. D-50, D-118, D-125. `work/reports/38-tabs-logic.md`, "What the Mac must do" 6.
**Pictures:** 21 (top part), 22, 79. Drawing: Break.
**Rules:** `/home/user/tools/RULES.md`. Rows, tiles and buttons of later features stay out, and the parts next to them close the gap (ui-spec 1.2). Sessions start only through `TabsModel.start`.
**Files:** `Screens/BreakTabView.swift`, `Screens/BreakRing.swift`, `App/BreakModel.swift`, `Output/BreakNotice.swift`. New small parts in `Logic/` with tests.

## Build
1. `BreakModel`: holds the one `BreakTimer`, also while another tab is open or a question is asked. Opened with `store.openBreak`. Ticks every second, exactly when the app comes back, and exactly at the end. `store.keep(timer)` after each call. ContinuousClock, never systemUptime. As much of it as possible in `Logic` behind small protocols, with tests: start, pause, add, end, app closed, clock changed.
2. At `.over`: the sound Set finished and "Break is over"; at `.finished`: Study opens, then `end()`. During a session nothing happens on screen and no sound plays: only the timer says it is over (question 16 in `40-joined.md`).
3. `BreakNotice`: the notification at `notificationTime(at:)`, taken away and planned anew when it changes, asked for at the first Start break, and the break works without it. Text from `BreakTimer.notification`. No notification shows while the app is open. The app opens on Study then.
4. The ring burns smoothly (`TimelineView`), with the spark, the glow and the clock in digits of one width. Paused: no spark, no movement. Reduce Motion: the ring steps once a second, no spark flicker, glow without fade.
5. Minus, 5, 10, 15, 20, plus: ticks, firmer at the ends, off when not possible. VoiceOver: minus and plus say the new length, the clock says "6 minutes 53 seconds left" and does not talk every second.
6. No "Follow the sound" and no empty place for it.
