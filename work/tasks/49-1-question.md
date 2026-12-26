# Task 49.1: the question screen in manual mode (module 8)

**Goal.** Pictures 13, 14, 15, 64, 65, 76. Read `49-common.md` first. ui-spec 4.6 (layout, states of an answer, bottom row, mode switch), 4.7 (table of words), 4.8, 5.4, 3.7, 3.8, 3.13. engineering-spec 3.2 (manual and keys), 4.4. D-39, D-48, D-54, D-70, D-106, D-111, D-113, D-114, D-116, D-130, D-164, D-167.

**Files (only yours).** `Screens/QuestionView.swift` (the frame), new `Screens/QuestionTopBar.swift`, `ModeSwitch.swift`, `AnswersView.swift`, `BottomRow.swift`, `HeadPanel.swift`, `HeadView.swift` only if needed. New `Logic/LiveWords.swift` with tests, `Inputs/ManualSource.swift` with its tests.

- Frame: top bar, name and question with the pause button, then the middle, then the bottom row. The middle is answers and head, or `FlashcardView(model:)` when the card is a flashcard. 49.2 makes that view with `let model: SessionModel`: until it is merged keep `PlainFlashcardView`.
- For a flashcard the title is `flashcardLine`, never `card.prompt`.
- Answers in 160 points, 19/720, all states of 4.6. No "Left:" on the answers, the pictures have none; VoiceOver may say it. Four answers 34 high.
- `LiveWords`: what the head is doing now from the finger's angles (4.7, manual column), with the limits in the detector settings, "Go left and right to shake" for 1.6 s after a short drag to one side in true or false, the movement label for 1 s after letting go. Pure, tested. The source publishes it; the engine still decides what counts.
- The words above the head, the arrows with their labels by card type, fading in 0.2 s while dragging, "Nod to pick" and "Nod for true" at the bottom.
- A drag counts anywhere on the head area, from the words down to the bottom row, the width of the screen. The angle still uses the head's 360 width. The 3D head itself stays as it is.
- [P] a soft tick when the finger passes the point where a movement counts, off when Vibration is off.
- Keys (3.2): arrows, space, S, for an iPad or Mac keyboard and the Simulator. Same meaning as in the table. Down arrow is a nod, up repeats. They count as touch.
- The bar of pieces with a current piece, Skip with its 44 touch area.

**Done means.** Tests pass, types check, 49-common holds, every [P] is listed.
