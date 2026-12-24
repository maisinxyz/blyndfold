# Task 30: no way back to a question, and practice in both ears

**Goal.** Two decisions of Vince (2026-12-24). Both specs are changed already: read the git diff of this commit first.

1. **Previous question is gone.** An answered or skipped question cannot be reached again. Remove it whole: `goBack`, `usedPrevious`, `isCorrecting`, `corrected`, correcting an earlier record, and what only served them in the card picker, the ports, the store, fakes and tests. Deleting beats changing. Files saved by today's build must still open without a problem message or a lost answer.
2. **Multiple choice:** turn left at the first option stays there, turn right at the last one stays there. Both play Got it and read that option again. One rule for both.
3. **True or false, this or that, flashcard:** a turn to the left does nothing and shows no label. In true or false a drag held to the left still never answers "false".
4. **The hints and words** on the question screen no longer speak of a previous question. The label "Previous" stays for the option before.
5. **Practice plays in both ears.** Remove `practiceEar`. The two answers of this or that keep their own ear, also in practice.
6. `work/vince-checks.md` and the drag tests follow.

**Rules.** Failing test first. Nothing may be heard on this Mac: logic tests only, except the drag tests that change, and those only with a muted temporary copy, checked before the run. Another coder works on task 29 (`Output/`, `VoiceTestView`, `SessionModel`): leave those files alone. Wait while another build runs. Leave the specs and `work/decisions.md` alone.

**Done means.** All logic tests pass without warnings, the app builds for iPhone and Simulator, `grep` finds nothing left of the removed names, and the report lists how many lines went.
