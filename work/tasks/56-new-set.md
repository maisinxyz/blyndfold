# Task 56: New set and Edit set

Module 10. engineering-spec 3.8, module 10. ui-spec 3.7, 3.8, 3.10, 4.4, 5.1, 7. D-36, D-120, D-172, D-174. `work/reports/28-sets.md`.
**Pictures:** 05, 06, 72, 90. Drawings: NewSet, EditSet, NewSetType, NewSetCover.
**Rules:** `/home/user/tools/RULES.md`. **Branch:** from `module-10`, which starts at the end of module-9.

The rules exist: `Draft`, `DraftEditing`, `Store+Drafts`, `Store+Sets`, `Covers`. Use them.

## Part A, the page
`Screens/EditSetView.swift`, `App/DraftModel.swift`, new `Screens/EditSet*.swift`.
1. One page for New set and Edit set, over the tabs, without the tab bar: bar with back, title, Save; cover with pencil; name; cards; Add a question at the bottom over a fade, above the keyboard.
2. `DraftModel` holds the draft and saves it with `keepDraft` as it is typed. Typing with 200 cards may not stutter: the write may come a moment after the last key [P], but always at back, at leaving the app and before Save.
3. Save: `store.save`. `.notReady`: dimmed. `.waits`: scroll to the first card, the line of every empty field #B5545A, focus on the first, VoiceOver hears what is missing. `.notSaved`: say so, the draft stays. `.saved`: Sets.
4. Back: Sets, or where the page was opened from; the draft stays. A swipe from the left edge does the same.
5. Bin: "Card deleted" and Undo for 5 seconds, longer with VoiceOver on [P]. Add: scroll to the new card, focus on its first field.
6. Hold a card to drag it to a new place [P]; VoiceOver: "Move up" and "Move down".
7. An edited set: `CardStack` of Study must be made anew (see its comment), and an open session of this set cannot be there.

## Part B, the card
`Screens/DraftCardView.swift`, `Screens/CardTypeMenu.swift`, `Screens/CoverSheet.swift`.
1. The card with its fields by type, hints and labels exactly from the table. Long texts grow over more lines. Return goes to the next field [P].
2. True and False buttons.
3. The type menu as in picture 72: under its button, over the page, closes by a tap elsewhere, VoiceOver can use it like a menu.
4. The cover sheet as in picture 90, nine covers with their names for VoiceOver.

## Part C, the way in
Create a new set on Sets, on Study without sets, and the card there; Edit when holding a set. All with the one switch that module 9 left.

## Done means
A set made by hand can be saved, edited and studied. No typed word is ever lost: back, closing the app, a failed write. All words are those of ui-spec.
