# Task 51: Study

Module 9. ui-spec 3.8, 3.12, 3.13, 4.1, 7. engineering-spec 3.9. D-60, D-72, D-94, D-132, D-168, D-169. `work/reports/38-tabs-logic.md`, "What the Mac must do" 2 and 3.
**Pictures:** 01, 02, 03, 69. Drawings: Study, StudyFull, StudyRecent, StudyEmpty.
**Rules:** `/home/user/tools/RULES.md`. Rows, tiles and buttons of later features stay out, and the parts next to them close the gap (ui-spec 1.2). Sessions start only through `TabsModel.start`.
**Files:** `Screens/StudyTabView.swift` and new `Screens/Study*.swift`. A model of the tab in `App/StudyModel.swift` if it helps. New small parts in `Logic/` with tests.

## Build
1. The three looks from `StudyTab`, chosen when the tab opens. Name, "Card 7 of 15", bar, arrows and Continue or Start are one shared part for all looks. Words from `keeper.progress(of:)`.
2. **Cards:** `CardStack(keeper.flipRound(of:), ...)`. Tap flips, drag follows and tilts, past 70 it flies off, under it springs back. The angle, the throw and where the cards behind sit are pure functions in `Logic` with tests. With Reduce Motion: fades. VoiceOver: the card is one element with its words, "Flip card" and "Next card" as actions; both sides are never read at once.
3. The life of the stack: read the comment on `CardStack` and follow it exactly. `left()` before the questions start, before another set, when the tab or the app is left. A new stack after a session, another set, a reset, an edit. The session "logic" is making this safer on next-base; do it right anyway.
4. **Cover:** 560 square behind the status bar, fades out, cross-fade in 0.5 s, a swipe changes the set.
5. **Recent sets:** the neighbours at the edges, snap in 0.45 s, a tick when a cover lands, three tiles, See all.
6. **No sets** (69). "Create a new set" stays hidden until module 10: one constant turns it on. "Look at the starter sets" brings them back when they are gone (`Store.bringBack`) and opens the Premade sets folder on Sets. If Premade sets itself is gone or renamed, follow its id.
7. Each arrow, tile and swipe calls `store.choose`. A set where nothing can be asked: the button is off and says why to VoiceOver.
8. Everything fits an iPhone SE height (667) and larger text by scrolling, never cut off. On iPad the cover look, in the middle.

## Done means
Every row of the table in ui-spec 4.1 is there. Start with missed cards leads to the question of picture 67 through the engine, as it does today.
