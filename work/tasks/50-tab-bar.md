# Task 50: the tab bar and the parts every tab needs

Module 9. engineering-spec 3.9, 3.12, 9. ui-spec 3.1, 3.5, 3.6, 3.9, 3.11, 5.1, 7. D-49, D-86, D-93, D-109, D-126, D-132, D-171.
**Pictures:** 01 and 29 for the top row and the bar. Exact CSS values: `ui-kit/drawings/Study.html`, `SetsFolders.html`.
**Branch:** `wip-tabs-bar`, from `module-9`.

## Goal
The app opens on five tabs with the real bar and top row. Each tab is its own file with a plain stand-in, so that five people can build them side by side without touching each other's files.

## Build
1. **Icons.** The SVG files of `ui-kit/icons`, unchanged, as image sets in `Assets.xcassets/Icons` (vector kept, template). For the chosen tab a second set each, the same SVG with its shapes filled #16235A as in the pictures. `Screens/Icon.swift` is the one place that names them.
2. **Covers.** The nine webp files unchanged in `Resources`, loaded once through `AppFiles`. `Screens/CoverPicture.swift`: name, size and corner go in. An unknown or missing cover shows the empty colour, never a crash. Every `Covers.all` name has a file: a test.
3. **Top row.** `Screens/TopRow.swift`: logo, seven lines, streak words. The facts come from a small type in `Logic` built on `StudyDays` (no second counting), with tests. VoiceOver: "Last 7 days: 6 studied, 1 missed" and the streak.
4. **Tab bar.** `Screens/TabBar.swift` as in ui-spec 3.6: pill that glides, jumps with Reduce Motion, dividers. Each tab is a button with its name and the selected trait. It must not sit under the home indicator.
5. **The tabs.** `Screens/TabsView.swift`: the bar, and the tab that is open. Order: Settings, Sets, Study, Stats, Break. Opens on Study. Tap, or a swipe that starts anywhere the tab itself does not use (ui-spec 9.3 no. 1). A tab must be able to take a horizontal swipe for itself (card stack, cover). `Logic/AppTab.swift` holds the order, names and what a swipe does, with tests. One tab is made at a time, so Study is made anew when it opens (its look is random each time).
6. **What the tabs share.** `App/TabsModel.swift`, `@MainActor @Observable`, made from `SessionModel`: store, keeper, today, the open tab, `open(tab)`, `showSet(id)` (chooses the set and opens Study), `start(RoundRequest)`, top row facts, problems with files. It follows a change of day (`NSCalendarDayChanged`, and coming back to the app). Nothing the store can say itself is kept twice.
7. **The one place that opens a session.** Every button of every tab goes through `TabsModel.start`, and the session page of `ContentView` shows it. When the session ends the user is back on the tab where it began, and that tab shows the new numbers.
8. `SessionModel`: only the smallest edit. `store`, `keeper`, sounds and haptics can be read, `start(_ request: RoundRequest)` exists. Another session owns that file.
9. The plain test pages stay reachable: one row "Test pages" at the bottom of the Settings stand-in, opening Sounds and voice and Voice test. The page Numbers and `Logic/Numbers` go away with their tests only if nothing else uses them; Stats replaces them later, so leave them for the Stats task.
10. Stand-ins, one file each, with the top row and a title: `StudyTabView`, `SetsTabView`, `StatsTabView`, `BreakTabView`, `SettingsTabView`. In the Study stand-in a plain list of sets that can be started, so the app works at every step.

## Shared look
Colours, type and buttons come from the branch `look-base` of another session. If `origin/look-base` exists when you need them, `git merge` it. If not, keep the few you need in one private enum at the top of the file that needs it, and say so: they are replaced soon.

## Done means
All logic tests pass without warnings. Larger text, Reduce Motion and VoiceOver labels are there from the start. Nothing leads nowhere. Every app file was read once more for compile errors, for iOS 26 and Swift 5 language mode.
