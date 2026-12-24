# AI log

What AI did in each step, for the Swift Student Challenge disclosure.

- 2026-12-23, setup: Claude Code (lead) made the folder layout from engineering-spec 9, moved the playground's `MyApp.swift` to `App/` and `ContentView.swift` to `Screens/` (no code changed), wrote the three agent files from 8.4 word for word, `CLAUDE.md` and these work files, and planned step 1.
- 2026-12-23, step 1 task 01 (coder agent, checked by checker agent): Package.swift gets Resources and iPhone portrait only, head USDZ copied in, `App/AppFiles.swift` written.
- 2026-12-23, step 1 task 02 (coder agent, checked by checker agent): `Logic/DragAngle.swift` (drag to angle, 3.2) and the `LogicTests` package with 8 tests, linked to `Logic/` by a symlink.
- 2026-12-23, module 1 build tests (checker agent): T-14 passed. T-07 passed for the Xcode playground and a scratch normal Xcode app with no Swift file changed; Swift Playground is left for Vince. Reports: `work/reports/T-14.md`, `T-07-module1.md`.
- 2026-12-23, lead decision: one Simulator at a time. Two of them overloaded the 8 GB Mac and an Apple widget process in the Simulator was stopped by its watchdog.
- 2026-12-23, module 1 task 05 (coder agent): spinner and memory leak fixed, size, shoulder fade and light matched to picture 15 and the drawing's own head pictures. `HeadView` split into `HeadView`, `HeadRig`, `HeadSettings`.
- 2026-12-23, lead decisions on the head: camera, lamps, shoulder fade 0.74 to 0.97 and a 0.2 s fade-in follow the drawings. The file's invisible clear coat is made rough in code, because RealityKit drew black dots with it; the file itself is unchanged.
- 2026-12-23, module 1 task 07 (coder agent): fixes from the review: 120 Hz allowed, three ready-made springs, light setup in its own function, VoiceOver skips the head until it has loaded.
- 2026-12-23, lead: `bundleIdentifier: "maisinxyz.blyndfold"` added to `Package.swift`. Apple refused the automatic ID when Vince ran the app on the iPhone. Xcode added the `teamIdentifier` line when Vince picked a team.
- 2026-12-23, lead: module 2 logic (task 09) starts while the last Mac check of module 1 runs. Vince passed module 1 and asked to use free agent places. It lives in the worktree until module 1 is committed.
- 2026-12-23, module 1 look check (checker on Opus): PASS from screenshots, `work/reports/module1-look.md`. Lead: the thin light line between the lips and the light in the right nostril are left as they are, since Vince passed the look. Recheck the place on screen in module 8.
- 2026-12-23, module 2 task 09 (coder agent): `HeadSample`, `Gesture`, `GestureEvent` and `GestureDetector`, 24 new tests. Lead read it and reran the tests: 32 of 32. A shake answers when the finger lets go, so one long shake is one answer [P].
- 2026-12-23, lead: the test switch in module 2 gets three card types instead of Turn / Lean, because yes / no and next / previous cannot all count at the same time (3.2).
- 2026-12-23, lead: corrected my own choice on "down and back up". ui-spec 4.8 says a quick one is a nod. A slow one stays nothing [P].
- 2026-12-23, module 2 tasks 09 and 10 (coder agent): movement logic, `ManualSource`, `HeadTouch`, labels above the head, quick down and back is a nod (`nodReturnTime` 0.7 s [P]). Not yet run on a Simulator.
- 2026-12-23, module 2 review: 11 findings, 9 go to task 11. Lead [P] choices: direction from the finger distance, Repeat from the same depth as Yes, no ignore time for touch, quick nod within 1 s.
- 2026-12-23, module 2 task 11 (coder agent): all review fixes, 58 tests, 20 of 20 deliberate breaks caught. Lead: dragging up at a slant is nothing. A stall of over 0.25 s near the end of a hold can still read Yes [P].
- 2026-12-23, module 1 round 3 (checker agent): PASS on all checks. 41 heads made and 41 freed, memory flat, 27.4 % overshoot, 0 % with Reduce Motion. Control Centre passed by Vince. The drag test tool is committed with module 2, once it has run clean.
- 2026-12-23, lead: task 12 (module 3) written for a cloud session, on its own branch, from a snapshot of module 2 that has not passed yet.
- 2026-12-23, module 2: first Simulator run 25 of 28, second 27 of 28 (Control Centre is the known one). Quick nod lost during a stall and a side drag read as Yes: both being fixed. Second review logged in `module2-review.md`.
- 2026-12-23, module 2 (coder agent): every finger place and its own time is read, a side drag is never a down-and-back nod. 64 tests. Lead leaves two cases for Vince to feel [P]: in Multiple choice a side drag that ends low is Yes; in True or false a nod that starts sideways is nothing.
- 2026-12-23, lead: module 2 stopped at Vince's request with checks (d) to (g) open. Module 3 finished in the cloud: 67 tests pass on Linux, the list screen is not built yet. `work/handoff.md` says how to go on.
- 2026-12-23, module 2 last checks (checker agent): (d) to (g) PASS on version 2. Module 3 (coder, reviewer): list connected (task 13), 18 questions reworded (task 14), no findings that must change.
- 2026-12-23, module 2 committed after Vince passed it on the iPhone 13. The drag test tool `work/ui-tests` comes with it.
- 2026-12-23, name and icon set by Vince in Xcode. The build scheme is now `Blyndfold` (CLAUDE.md, `work/ui-tests/run.sh`). Builds. One Xcode note to look at: "Skipping duplicate build file" for Assets.xcassets.
- 2026-12-23, module 4 (task 15, coder on Opus): built, reviewed on Opus, 3 must-fix findings fixed (a lost finished report, refused audio in a call, voices of other apps). 81 tests. Not run on a Simulator or iPhone yet. For module 5: ignore a finished report of an old question, pause when the scene is not active, say "left" and "right" without headphones.
- 2026-12-24, module 3 round 1 (checker agent): all 8 checks PASS. Merged with the new name and icon, 73 tests, builds for the iPhone.
- 2026-12-24, module 3 committed after Vince passed it on the iPhone 13.
- 2026-12-24, modules 5 and 7 logic (task 16, cloud session; coders and reviewer on Opus, checker on Sonnet, runner on Haiku): session engine, card order, score, study days, stats and saving. Report: `work/reports/brains-report.md`.
- 2026-12-24, task 20 (coder on Opus, read and rerun by the lead): merged with module 4, N3 fixed with the saved field `isCorrecting` (D-70), 322 tests on the Mac, first Xcode build passed.
- 2026-12-24, voice samples (lead): Phonon 31M run on the Mac, voices Harper, Toby, Tilly, Zoey and Easton read the Biology set. Vince chose Phonon 31M.
- 2026-12-24, tasks 21, 22 and 24 (coders on Opus, read and rerun by the lead): the finale plays to its end, the plain session screen, and Vince's answers to the cloud questions. Lead's choices [P]: Skip stops any sound that plays, the day letters in Stats turn with the first day of the week, Reset stats says that places go too. Open: the sound engine keeps running silently after a session.
- 2026-12-24, task 23 (coder on Opus, read and rerun by the lead): a page to test the Phonon voice live, removed when Vince has decided. Uses the package xn-ptts 0.10.1 by Gradium (MIT or Apache 2.0) and the model Phonon 31M (Apache 2.0). [P]: slow 0.85, fast 1.2, options 0.83 on top, the last option starts with "or".
- 2026-12-24, task 25 (coder on Opus, reviewer on Opus, read and rerun by the lead): six fixes from the review of modules 5 and 7, and the plain page Numbers with Reset stats. [P]: all four periods under each other, minutes under each day, a normal iPhone alert for Reset stats, month and day names always in English.
