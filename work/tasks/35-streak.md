# Task 35: the streak counts only finished sets

**Rule:** engineering-spec 3.9, Streak, as changed on 2026-12-24.
**May touch:** `Logic/StudyDays.swift`, `Logic/SessionTypes.swift` (`SessionRecord`), `Store/SessionKeeper.swift`, their tests. `Logic/Numbers.swift` or `Screens/NumbersView.swift` only if a word there is no longer true.

1. Five active minutes no longer count: the setting and its tests go.
2. A finished round counts for the local day it was finished on, not the day it started. The day is fixed when it is saved, so another time zone never moves it. Smallest form: one optional field in the record for the day of the end, saved only when it differs from `day`. Then old files stay valid without a new version, and an old record counts for `day`.
3. Study time, minutes and the calendar stay with the day the session started.
4. What counts as finished stays: also only the missed ones, and flipping through a whole set.

**Tests, failing first:** ends at 23:59:59; starts 23:59 and ends 00:01, then only the second day counts; paused overnight; left on Monday, continued and finished on Tuesday; six minutes without finishing does not count; two rounds over midnight; an old file without the field; another time zone afterwards; best streak.
**Done:** all tests pass, the iPhone build has no warnings from our code.
