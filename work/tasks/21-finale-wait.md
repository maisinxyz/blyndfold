# 21 The next question waits for the finale (module 5)

**Goal:** the finale at five right in a row is heard to its end.
**Spec:** engineering-spec 3.4 step 4: "The next question comes after 1.1 seconds, but after the finale at five in a row (ui-spec 6) only when that sound has ended." D-62.
**Now:** `SessionEngineAnswer.swift:101` always waits `feedbackTime`.

**Build**
- After a right answer whose `RightStep` is the finale: wait for `sounds.length(of:)` of that sound, never shorter than `feedbackTime` (a missing file has length 0). Every other answer keeps 1.1 seconds. Do not guess the step again: use `RightStep`.
- A pause, exit or leaving during that wait must act as it does in the feedback time today: the answer is saved, a late timer does nothing, resume goes to the next question.
- The last question of a round: read what 3.4 and ui-spec 6 say about Set finished, and make sure it does not cut off the finale either, if they agree. If they do not say it, do the same as for a next question and list it as [P].
- `FakeSounds` gets settable lengths.

**Files:** `Logic/SessionEngineAnswer`, `Logic/SessionPorts` or `Outputs` only for comments, the fakes and the engine tests.
**Done means:** a failing test first for five and ten in a row, for four and six in a row (1.1 s), for a missing sound, and for a pause during the finale. `swift test` passes, no warnings.
