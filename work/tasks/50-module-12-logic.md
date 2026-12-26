# Task 50: the logic of module 12 that is still missing

Branch `module-12-logic`, from `next-base`. No screens. T-10 (Apple's model) has no result: nothing is built on it.
**Spec:** engineering-spec 3.8, 3.9. ui-spec 4.2, 4.3, 4.4 "Cards made from notes", 4.5. D-35 to D-37, D-102, D-131. **Pictures** (words only): 71, 74, 75.

There already (tasks 28, 37, 47): folders, sets, drafts, notes to facts to cards, model or rules.

1. **The Paste notes page as a state** (`Logic/PasteNotes.swift`): typing, working, nothing found, done. Make cards is off while the field is blank and while it works. Back stops the work and keeps the text. A late result after Back, or of an older text, does nothing. The text is kept in the draft as it is typed. The cards go into the draft of the new set, also when it had cards already. A second try uses only new lines (`notesToUse`). An error of the maker never leaves the page stuck.
2. **Words** (`Logic/NotesWords.swift`): "We made 12 cards from your notes. One needs your help." with all numbers, "2 lines were skipped.", the line above a card that needs help for each missing part, "No cards found. ...", labels for VoiceOver.
3. **Folder and set menus** (`Logic/FolderWords.swift`): the menu rows, "Delete Biology?", the text when `deleteFolder`, `deleteSet` or a save did not reach the disk, when the name sheet's button works, the four squares of a folder card ("+2"), "1 set", "0 sets, 0 cards", the empty folder.
4. Look at `work/reports/28-sets.md`, "Open mistakes": fix those that decide nothing for Vince.

**Done:** every test passes, reviewed, `work/reports/50-module-12-logic.md` with what the screens must call, every [P], what needs Vince and the Mac.
