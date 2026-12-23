# Module 1 review (reviewer agent, 2026-12-23, commit e1ff381)

Read only, on this Mac in a separate worktree. No bug in the app code that must stop Vince's test.

| # | Finding | Lead's decision |
| --- | --- | --- |
| 1 | Drag tests pass when the head moves the wrong way (`Drag.swift`) | Fix, task 08 |
| 2 | Control Centre and flick tests can pass without the head moving (`DragTests.swift`) | Fix, task 08 |
| 3 | No report yet for memory, Reduce Motion and a drag before the head has loaded on this version. iPhone checks missing in `vince-checks.md` | Checker round 3. Checks added |
| 4 | `CADisableMinimumFrameDurationOnPhone` missing, so 120 Hz iPhones may be held to 60 (D-55) | Fix, task 07 |
| 5 | Spring setup hard to explain: use three ready-made springs in `HeadSettings` | Fix, task 07 |
| 6 | `HeadRig.attach` also does light and material. `clearcoatRoughness` is outside `HeadSettings` | Fix, task 07 |
| 7 | "Turn the whole bust" fallback can go once the iPhone passes | Keep for now: [P] and error handling. Ask Vince after his test |
| 8 | `target` is private to the view, module 2 needs it in `Inputs/` | Comment fixed in task 07. Move it in module 2 |
| 9 | No fast tests for motion, because `Logic/` cannot use SwiftUI's `Spring` | Accepted. The drag test covers it |
| 10 | If the head file fails to load, VoiceOver still says "Head" | Fix, task 07 |
| 11 | Shoulders at 420 wide: check on iPad and Pro Max | Checker round 3 |
| 12 | `AppFiles` comment and engineering-spec 9 say the two project types differ | After Vince's Swift Playground test |

Parts to explain to Vince: the springs, `apply` (three turns, one per axis, lean is mirrored), `[weak self]`, `@GestureState`.
