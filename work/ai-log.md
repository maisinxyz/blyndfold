# AI log

What AI did in each step, for the Swift Student Challenge disclosure.

- 2026-12-23, setup: Claude Code (lead) made the folder layout from engineering-spec 9, moved the playground's `MyApp.swift` to `App/` and `ContentView.swift` to `Screens/` (no code changed), wrote the three agent files from 8.4 word for word, `CLAUDE.md` and these work files, and planned step 1.
- 2026-12-23, step 1 task 01 (coder agent, checked by checker agent): Package.swift gets Resources and iPhone portrait only, head USDZ copied in, `App/AppFiles.swift` written.
- 2026-12-23, step 1 task 02 (coder agent, checked by checker agent): `Logic/DragAngle.swift` (drag to angle, 3.2) and the `LogicTests` package with 8 tests, linked to `Logic/` by a symlink.
- 2026-12-23, module 1 build tests (checker agent): T-14 passed. T-07 passed for the Xcode playground and a scratch normal Xcode app with no Swift file changed; Swift Playground is left for Vince. Reports: `work/reports/T-14.md`, `T-07-module1.md`.
- 2026-12-23, lead decision: one Simulator at a time. Two of them overloaded the 8 GB Mac and an Apple widget process in the Simulator was stopped by its watchdog.
- 2026-12-23, module 1 task 05 (coder agent): spinner and memory leak fixed, size, shoulder fade and light matched to picture 15 and the drawing's own head pictures. `HeadView` split into `HeadView`, `HeadRig`, `HeadSettings`.
- 2026-12-23, lead decisions on the head: camera, lamps, shoulder fade 0.74 to 0.97 and a 0.2 s fade-in follow the drawings. The file's invisible clear coat is made rough in code, because RealityKit drew black dots with it; the file itself is unchanged.
