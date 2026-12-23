# Handoff: tonight, and what comes next

Updated 2026-12-23, late. Paste one prompt at a time, in order. Each prompt stands alone: it starts a fresh session if needed and stops when its part is done. Run them in Claude Code on this Mac, in `/Users/vincee_ong/Desktop/blyndfold`. Cloud sessions have no Xcode, so they can only do prompt R and prompt S.

## What was done tonight
- **Setup:** the folders from engineering-spec 9, the coder, checker and reviewer agents in `.claude/agents/`, `CLAUDE.md`, and the files in `work/`. Pushed to GitHub with the specs, `ui-kit/` and the UI book.
- **Xcode 27.3 and the iOS 27.3 Simulator are installed.** Xcode is not the selected copy, so every build command starts with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`. This is written in `CLAUDE.md`.
- **Your decisions** are in `work/decisions.md`:
  - The phone is portrait only.
  - A Turn / Lean switch sits under the head in step 1, and is removed in step 3.
  - T-10 and T-15 wait until their steps need them.
  - The cloud only reviews.
  - Everything is pushed.
- **Step 1, the head.** Task files are in `work/tasks/`, checker reports in `work/reports/`.
  - **01 shell**, passed and committed: resources, iPhone portrait only, `App/AppFiles.swift`. Finding: this playground keeps its files in `Bundle.main`, like a normal app. engineering-spec 9 says they differ. The spec is not changed yet.
  - **02 drag angle**, passed and committed: `Logic/DragAngle.swift` and the `LogicTests` package, 8 tests, `swift test`.
  - **04 head**, built but **failed round 1** (`work/reports/04-round1.md`). It shows a white screen for about 3 s at cold launch in light mode (D-89 says dark only), and the spring mass is not in `HeadSettings`. Everything else passed: a real drag, the neck bends while the shoulders stay still, the spring numbers, Reduce Motion, 60 fps, no crash when the head file is missing.
  - **The fix was stopped halfway, uncommitted, on this Mac.** It added `App/Info.plist` (dark from the first frame) and one line in `Package.swift` that points to it. The coder said the white frame was gone, but nobody has checked that. The spring-mass fix and the "drag cancelled by the system" fix may not be done.

## Uncommitted on this Mac right now
`Package.swift`, `App/Info.plist`, `Screens/ContentView.swift` and `Screens/HeadView.swift`. Do not run `git checkout .` or `git clean`, or this is lost. The round 1 report and its screenshots are committed.

## The prompts

### Prompt A: finish the task 04 fix
> Read CLAUDE.md and work/handoff.md. You are the lead. The coder fixing task 04 was stopped halfway; its uncommitted changes are on disk. Send a coder agent to finish the fix for every point in work/reports/04-round1.md: F1 the white launch screen (check what App/Info.plist and Package.swift already do), F2 the spring mass into HeadSettings, and, if small, the drag that the system cancels. The coder does not commit. Then send the checker agent to write work/reports/04-round2.md, testing the fixes and everything that passed in round 1. If it fails, loop coder and checker (stop after three fails on the same problem and ask me). On a pass, commit with the D numbers, add lines to work/ai-log.md and the iPhone checks from the report to work/vince-checks.md, update work/progress.md and this handoff, and push. Then stop.

### Prompt B: T-14, building from the command line
> Read CLAUDE.md and work/handoff.md. You are the lead. Run T-14 from engineering-spec 5 with the checker agent: can the project build, launch and take a Simulator screenshot from the command line, and can Logic be tested with swift test? Report in work/reports/T-14.md. Write the result in work/decisions.md as "waiting for Vince's yes"; do not edit the spec. Commit, push, stop.

### Prompt C: T-07, the same folders in a normal Xcode app
> Read CLAUDE.md and work/handoff.md. You are the lead. Run T-07 for step 1 (engineering-spec 2 and 5) with the checker agent: in a scratch folder outside the repo, make an empty normal Xcode iOS app, add the seven folders from My App.swiftpm (as references or copies), set the same settings (portrait, dark, iOS 26), build and launch it in the Simulator, and check the head loads. Delete the scratch project afterwards. Report in work/reports/T-07-step1.md, including whether Bundle.main works in both, so I can decide on the engineering-spec 9 sentence about resources. Commit the report, push, stop. If it fails, list what stops it and ask me.

### Prompt R: review step 1 (works in a cloud session too)
> Read CLAUDE.md and work/handoff.md. You are the lead. Prompts A, B and C must have passed (check work/progress.md); if not, stop and tell me. Send the reviewer agent on step 1 with fresh eyes, writing work/reports/step1-review.md. Then send each item that matters to a coder agent and a checker agent through the loop in CLAUDE.md. Items that need a Simulator wait for a Mac session: list them in this handoff. Commit, push, stop.

### Prompt S: the step 1 report for me
> Read CLAUDE.md and work/handoff.md. You are the lead. Write work/reports/step1-report.md for me: every [P] and default that was built in step 1 (take them from the coder reports and the code), anything still open, and a plain walkthrough of each file in App/, Logic/ and Screens/ that I can read in ten minutes and explain afterwards. Then give me the list in work/vince-checks.md to do on my iPhone 13. Commit, push, stop.

### Step V: you, on your iPhone 13 (no prompt)
- Plug the iPhone in, open `My App.swiftpm` in Xcode, choose your iPhone and press Run.
- Go through `work/vince-checks.md`: rotation, smoothness, the neck, how the spring feels, Reduce Motion, and Swift Playground.
- Tell Claude the results with prompt V.

### Prompt V: record my test results
> Read CLAUDE.md and work/handoff.md. You are the lead. Here are my results from work/vince-checks.md: <paste>. Put them in work/decisions.md in my words and tick the list. For anything that failed, write a task and run the coder and checker loop. When step 1 is fully done, mark it in work/progress.md, commit, push, stop.

### Prompt 2: plan step 2
> Read CLAUDE.md and work/handoff.md. You are the lead. Step 1 is done (check work/progress.md). Plan step 2 of engineering-spec 6, reading movements: a list of tasks with the sections they cover, and every [P] and question for me. Write no code. Wait for my OK.
