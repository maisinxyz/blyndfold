# 10 The plain screen names each movement (module 2, second half)

**Goal:** drag the head, and the screen says what the app read.
**Covers:** engineering-spec 6 module 2, 3.2 movement label and the drag table, 4.2 `MotionSource`, ui-spec 4.7 "Movement label" and the words above the head in 5.4. D-04, D-54, D-70, D-167.
**May touch:** `Screens/ContentView.swift`, `Screens/HeadView.swift`, `Screens/HeadRig.swift`, new files in `Inputs/` (remove its `.gitkeep`) and `Logic/`, `LogicTests/`, `work/ui-tests/`.

1. The finger's angle moves out of the rig into a manual source in `Inputs/`. It feeds the detector every frame while the finger is down, also when the finger is still, all on one clock. The rig only draws.
2. Letting go sends one clean return to the middle, and that call returns the answer. A drag the system cancels (a call, Control Centre, the Home swipe) must not answer.
3. The switch below the head gets three choices instead of Turn / Lean, so every row of the drag table can be tried: **Multiple choice**, **True or false**, **This or that**. Sideways leans only in This or that. Which movements count follows the 3.2 table. Still a stand-in, removed in module 5.
4. Words above the head: **Drag the head** at rest, and after a movement its label for 1 second: Yes, No, Lean left, Lean right, Next, Previous, Repeat. Colours and sizes from ui-spec. Live words while dragging come in module 8.
5. VoiceOver announces the label. Larger text cuts nothing off.
6. The table of which movements count per card type is tested in `LogicTests`. The drag test tool also checks the label for each drag, a hold, a shake and a cancelled drag. Build it here; it is run when the Simulator is free.

**Not in this task:** the arrow keys, the hint "Go left and right to shake", live words, sounds, questions.

**Lead's decisions on task 09:** in True or false, letting go on one side is nothing and only a hold to the left is Previous (3.2). Quick down and back is a nod (ui-spec 4.8); slow down and back is nothing [P].

**Done when:** no warnings, `swift test` passes, and the head looks and moves as in module 1.
