# Task 49.2: the flashcard on the question screen (module 8)

**Goal.** Pictures 50, 51, 52, 53. Read `49-common.md` first. ui-spec 4.25 (all of it), 3.3, 3.13, 7, 9.1. engineering-spec 3.3. Drawings `Flash.html`, `FlashRight.html`, `FlashDef.html`, `FlashMiss.html`. D-161, D-162, D-164, D-166.

**Files (only yours).** New `Screens/FlashcardView.swift` (`let model: SessionModel`), `Screens/FlashcardPaper.swift`, `Screens/ListeningBars.swift`, the font and its licence in `Resources/`, `Screens/LookHandwriting.swift` for loading it.

- The view fills the space between question and bottom row: card in the middle of what is left, below it 206 for bars or result, and heard words.
- Font: `PatrickHand-Regular.ttf` unchanged, found through `AppFiles`, registered once with Core Text, no Info.plist. If it cannot be loaded, the system's rounded font.
- Paper, lines, two cards behind, tilt: exact values from the table. The words stand on the blue lines. A long term shrinks to one line, a long meaning to 20 points and then scrolls.
- Which side shows: `state.shownSide` and `flashcard.showsTerm`. The hidden side is not in the view, or hidden from VoiceOver, until it turns. Flip 0.55 s, a fade with Reduce Motion. A new card never shows its answer for a moment while the old one turns back: give it the question's id.
- States: reading (bars still), listening (bars move, "Listening"), heard words (matching ones white 720, the rest #A4A8B2), Right with a tick, Not quite in #F0A9AD, skipped, and without a microphone Knew it and Missed it.
- VoiceOver: the card is a button, "Term, Osmosis" with the hint "Tap to flip", the result is announced, bars are hidden.

**Done means.** Types check, 49-common holds, every [P] is listed. Remove `PlainFlashcardView` only when nothing uses it.
