# Task 32: two loose ends of the Phonon voice

**Goal.** Close the two risks that task 29 left open. Nothing about how the voice sounds changes.
**May touch:** `Output/PiecePlayer.swift`, `Output/PhononVoice.swift` (with `PhononSettings`), `Output/SessionVoice.swift`, their tests and fakes. `App/SessionModel.swift` only if there is no other way.

1. **The sound engine keeps running silently after a session.** It should stop when nothing has been read for a while, so it costs no battery. The next text must start as quickly as now while a session runs: a pause between two questions, or a user who thinks for ten seconds, may not add a delay. Look first how `SoundPlayer` handles this and do it the same way if that fits.
2. **A model that hangs leaves the question waiting for ever.** If no first sound comes within a set time, Apple's voice reads that text, as it does after an error. The time is one number in `PhononSettings`: well above the slowest seen (0.43 s for a whole short text on the Mac, and an iPhone 13 is slower), so it never cuts off a working voice. Also when pieces stop coming halfway. A late piece of a text that was given up is never heard.

**Done:** failing tests first, with fakes and no real waiting; all tests pass; the iPhone build has no warnings from our code. Nothing may be heard on this Mac: no Simulator run is needed, and if you do one, all three outputs are at volume 0 in a temporary copy, checked before the run.
