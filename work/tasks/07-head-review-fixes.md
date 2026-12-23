# 07 Head: fixes from the review

**Goal:** items 4, 5, 6, 8 and 10 of `work/reports/module1-review.md`. The head must look and move exactly as before.
**May touch:** `App/Info.plist`, `Screens/HeadView.swift`, `Screens/HeadRig.swift`, `Screens/HeadSettings.swift`.

1. `Info.plist`: `CADisableMinimumFrameDurationOnPhone` = true, with a comment naming D-55.
2. Three springs in `HeadSettings`: while dragging (stiffness 420, damping fraction 0.8), let go (257, damping 12.2), let go with Reduce Motion (257, no wobble). The view only picks one. The spec's numbers stay readable.
3. Move the light and material lines out of `attach` into their own small function. `clearcoatRoughness` goes into `HeadSettings`.
4. The comment on `target` says that module 2 moves it into `Inputs/`.
5. VoiceOver does not announce the head while it is not loaded.

**Done when:** no warnings, `swift test` passes, and old and new springs give the same numbers (show it).
