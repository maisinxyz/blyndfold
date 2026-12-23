# Handoff: where to pick up

Updated 2026-12-23. Read this, then `CLAUDE.md`, `work/progress.md` and `work/decisions.md`. The specs are `engineering-spec.md` and `ui-spec.md`.

## Where we are
- Setup is done: folders, agents, `CLAUDE.md` and the work files.
- **Step 1, the head.** The plan is in `work/tasks/`.
  - **01 shell:** passed and committed (`f13bb94`). It covers resources, iPhone portrait only and `AppFiles`.
  - **02 drag angle:** passed and committed. It covers `Logic/DragAngle.swift` and the `LogicTests` package (8 tests).
  - **04 head:** built in `Screens/HeadView.swift` and `ContentView.swift`. Round 1 **failed** (`work/reports/04-round1.md`): a white screen for about 3 s at cold launch in light mode (D-89), and the spring mass is not in `HeadSettings`. A coder was fixing it on 2026-12-23. If the code is still uncommitted and there is no `04-round2.md`, check where the fix stands, then run the checker again.

## What is left in step 1, in order
1. **Task 04 checker.**
   - Pass: commit, and add a line to `ai-log.md`.
   - Fail: send the report to a coder, then check again (loop in `CLAUDE.md`).
2. **T-14:** build, launch and take a Simulator screenshot from the command line. `swift test` already works, as task 02 showed. Write the result for Vince, and put it in spec section 5 only after his yes.
3. **T-07:** copy the seven folders into an empty normal Xcode app in a scratch folder, outside the repo. Build it, then delete it.
4. **Reviewer agent** on the whole step. Its list goes through the same loop.
5. **Step report for Vince:** every [P] that was built (see the coder reports), plus a plain walkthrough of the code.
6. **Vince tries it** on his iPhone 13 and does `work/vince-checks.md`. Step 2 starts only after that (engineering-spec 6).

## Things to know
- **Xcode:** it is at `/Applications/Xcode.app` but not selected. Prefix every build command with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`. Simulator: iOS 27.3, iPhone 18 Pro.
- **Building:** iOS builds, the Simulator and T-07/T-14 need this Mac. A cloud session can only read, review, write documents and run `swift test` on `Logic/`, if it has Swift.
- **Resources:** this playground keeps them in `Bundle.main`, not `Bundle.module`. engineering-spec 9 says the two project types differ. This is not changed in the spec yet; ask Vince first.
- **The Turn / Lean switch:** it is a stand-in, to be removed in step 3.
- Specs, ui-kit and the UI book PDF are in git (Vince, 2026-12-23).

## To resume, paste this
> Read work/handoff.md and CLAUDE.md. You are the lead. Carry on from "What is left in step 1", using the coder, checker and reviewer agents in the loop. Stop and ask me before step 2.
