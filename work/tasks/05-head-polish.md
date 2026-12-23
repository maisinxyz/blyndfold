# 05 Head: round 2 fixes and polish

**Goal:** fix F3 and F4 from `work/reports/04-round2.md`, and make the head look like the approved pictures 13 to 15 before Vince tries it.
**Covers:** engineering-spec 3.1, 3.2, 4.7. ui-spec 4.8 (head 360 by 360, fades out at the shoulders), 5.4, 7. Reports 04-round1 and 04-round2.
**May touch:** `Screens/HeadView.swift`, `Screens/ContentView.swift`. If HeadView.swift gets more than one job, split it into files inside `Screens/`. Nothing in `Logic/` changes.
**Pictures:** the head in 13, 14, 15 only (`ui-kit/screens`). Not the arrows, words, dots or answers: those are module 8.

Fixes
1. F3: no spinner. The head's space stays empty until the head is there, then the head fades in over about 0.2 s, also with Reduce Motion.
2. F4: no retain cycle between the rig and its frame subscription.
3. While the head is at rest, skip the joint update once the spring has settled. A new drag must start at once.
4. The comment on the Turn / Lean switch now says "remove in module 5", the comment on the rig "module 2 reads this" (the build order changed).

Look (lead's decision, listed for Vince in the module report)
5. Size and place as in the pictures. Start from cameraDistance 6.6, bustMiddleY +0.01.
6. Fade at the shoulders. Start from solid to 0.80 of the height, clear at 0.97.
7. No clipping in any pose, also the largest turn and nod together: draw the 3D view wider than 360 if needed. The drag maths and the touch area keep 360.
8. Light as in the pictures: soft from the left, dark in the middle of the face, a pale blue edge on the right, matt surface, dark overall. First look for the original light numbers (the .blend file, the drawings in `ui-kit/drawings` and their assets) and use them if they exist. The file's own material stays. The lights stay still when the head turns.

Every number goes in `HeadSettings`.

**Done when:** no warnings, `swift test` passes, F3 and F4 are gone (show the memory numbers), and a side-by-side of picture 15 and the app looks like the same head, at rest and in every largest pose. Iterate on screenshots until it does. Save the final side-by-side as `work/reports/05-look.png`.
