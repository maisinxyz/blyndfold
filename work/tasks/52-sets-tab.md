# Task 52: Sets and the inside of a folder

Module 9. ui-spec 3.12, 4.2, 4.3, 3.10. engineering-spec 3.9. D-96, D-98, D-102, D-131.
**Pictures:** 29, 30. Drawings: SetsFolders, Folder.
**Rules:** `/home/user/tools/RULES.md`. Rows, tiles and buttons of later features stay out, and the parts next to them close the gap (ui-spec 1.2). Sessions start only through `TabsModel.start`.
**Files:** `Screens/SetsTabView.swift`, `Screens/SetRow.swift`, `Screens/FolderCard.swift`, `Screens/FolderView.swift`. New small parts in `Logic/` with tests.

## Build
1. Sets: title, Folders with cards two across, "Not in a folder" with rows, hidden without loose sets. Order and numbers only from `store.setList`, `FolderSize`, `FolderCovers`, `keeper.progress(of:)`.
2. "Create a new set", the three tiles and "New folder" are not there yet. Leave one clear place for each, so that module 10 and 12 add a line. No dead buttons.
3. Inside a folder: back arrow, name, size, stats card from `store.stats(ofFolder:)`, rows with gaps of 8, the empty box. The words "Hold a set and drag it in" may only show once dragging works (module 12). Until then: "Nothing in here yet." [P].
4. Slides in 36 points from the right in 0.3 s, fades with Reduce Motion. A swipe from the left edge goes back, as on every iPhone. Tapping the Sets tab again also goes back to Sets.
5. A row: `TabsModel.showSet`. One VoiceOver element: name, how much is done.
6. Holding a set: only Delete with its question works now (`store.deleteSet` can say no: then tell the user). Edit comes with module 10, Move and folders with module 12. Before a set is deleted the card stack of Study is not open, but check that nothing holds it.
7. The page can be opened from Study on the Premade sets folder ("Look at the starter sets"): `TabsModel` holds which folder is open.
8. With hundreds of sets it must stay quick: lazy rows, and no counting of all sessions for each row at each redraw.
