# Task 49: the question screens, what all parts share (module 8)

Everyone who builds 49.1, 49.2 or 49.3 reads this first.

- **Pictures** of module 8: 13 to 17, 28, 50 to 53, 64, 65, 67, 68, 76. All Approved. The exact CSS is in `ui-kit/drawings`. Picture and ui-spec differ: ui-spec wins only where 9.2 or the text says so, else write it down and build the text.
- **Manual mode only.** The switch shows only the modes that work, so only Manual, silver ([P], ui-spec 1.2). Pictures 50 to 53, 64, 65, 76 show other modes: take the flashcard, the states of an answer and the fourth answer from them, on the manual layout.
- **See answers stays hidden** until module 9. The other two buttons close the gap ([P]).
- **Logic decides, screens show.** All words come from `SessionWords` where they exist. New words or rules: a small file in `Logic/` with tests. No timers in screens that decide something.
- **Shared look:** colours, type, corners, buttons, bars, sheet, covers, logo only from `Screens/Look*`, `Icon`, `CoverPicture`. A missing part: say so, or make the smallest addition there.
- **Layout:** normal SwiftUI layout that lands within 2 points of the picture at 390 by 844, no fixed positions for other sizes. Status bar 47 high there. Other phones: margins stay, the rest grows. iPad: the phone layout in the middle.
- **Larger text:** nothing cut off or on top of something else. Questions and answers shrink to 70% at most, then that part scrolls (3.13). Keep what the old `QuestionView` does: the marked answer scrolls into view, less room for the head with very large text.
- **VoiceOver:** labels as in the drawings, screen change announced, `.startsMediaSession` on everything after which the voice reads, values such as "Reading". The hidden side of a flashcard is never spoken.
- **Reduce Motion:** fades in place of springs, slides and flips.
- Keep the accessibility identifiers the drag tests use ("Hint ...", "Movement...") and the plain test pages.
- Every tunable number in one settings struct for each screen, with its ui-spec section.
