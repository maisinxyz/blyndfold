# Task 57: folders and Paste notes

Module 12, the part without T-10. engineering-spec 3.8 "From notes to a set", 3.9, 4.2. ui-spec 3.10, 4.2 (Name a folder, holding down), 4.3, 4.4 (Cards made from notes), 4.5. D-35 to D-38, D-98, D-102, D-131.
**Pictures:** 71, 74, 75. Drawings: PasteNotes, EditHelp, FolderName.
**Rules:** `/home/user/tools/RULES.md`. **Branch:** from `module-12-screens`, which starts at the end of module-10.

## Part A, folders
New folder with the sheet of picture 75 (`store.makeFolder`). Hold a folder: Rename (the same sheet, filled in [P]: title "Rename folder", button "Save the name"), Delete with the question. `deleteFolder` can say no: tell the user. Hold a set: Move to a folder (also "Not in a folder"). Drag a set onto a folder card. VoiceOver has all of it through the menu. The empty folder now says "Nothing in here yet. Hold a set and drag it in."

## Part B, Paste notes
The page of picture 71 with its states: empty, working, nothing found. The text is kept in the draft. `CardMaker` with the rules only: **no on-device model**, that waits for T-10. The language part goes through `NoteLanguage`: `NaturalLanguage` where it is there; its limit `sameBelow` cannot be tuned here, so use `PlainNoteLanguage` until the Mac measured it, with one line to change.
Off the main thread, back stops it and keeps the text.

## Part C, cards from notes in New set
Line above the cards, skipped lines behind a tap, cards that need help first, with outline, words and the original line (picture 74). The marks go away when the card is full.
