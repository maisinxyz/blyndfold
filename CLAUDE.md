# Blyndfold

iPhone app for the Swift Student Challenge 2027. Specs: `engineering-spec.md` (logic, build order, process) and `ui-spec.md` with `ui-kit/` (looks, words). Looks: ui-spec wins. Logic: engineering-spec wins. Unclear: stop and ask Vince.

The main session is the lead (engineering-spec 8.2): it plans, hands out tasks and talks to Vince. It never writes features or passes its own work. Agents: `.claude/agents/` coder, checker, reviewer, runner.

Models follow difficulty (engineering-spec 8.2): coder and reviewer on Opus, checker on Sonnet (Opus for design polish), runner on Haiku for builds, test suites and screenshots. Unsure or wrong: move the task to a bigger model. On this Mac never more than 3 subagents at once. A task that runs in the cloud may use up to 10 of its own (Vince, 2026-12-24), and work that needs no Xcode goes to the cloud. The lead does not count. When one agent holds up the rest, use a free place for work that shortens the wait, on files the others do not touch. Leave a place empty when nothing useful fits.

The lead decides small details and [P] items itself and logs them in `work/ai-log.md`. It asks Vince before changing anything [S] or an approved picture, adding or dropping a feature, or building "Open, no default".

## Building
Xcode 27 is at /Applications/Xcode.app but not selected: prefix every `xcodebuild`, `xcrun` and `simctl` with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`. Scheme `Blyndfold`, open from `My App.swiftpm`. Logic tests: `swift test` in `LogicTests/`. This Mac has 8 GB: only one Simulator booted at a time, across all agents.

## Marks
- **[S]** settled: build it, never change it without Vince's yes.
- **[P]** / "Proposed": build as written, easy to change, list it in the step report.
- **Open, with a default**: build the default, list it in the step report.
- **Open, no default**: do not build. Ask Vince, go on with other work.
- **[T-xx]**: waits for a hardware test in engineering-spec 5. Do not build on it until its result is written there.
- **[later]**: Part 2 of section 6. Not with the core. Pictures are built only when ui-spec section 2 says Approved.

## Rules
- Code and a spec disagree: stop and ask. Do not quietly change either one.
- Nothing [later], nothing from engineering-spec 11.
- App playground first (`My App.swiftpm`). Code stays movable to a normal Xcode app: only the seven folders, `Package.swift` holds settings only, files load only through `AppFiles`, `Logic/` has no SwiftUI or sensors. Anything that works in only one project type: ask Vince.
- No third-party packages except Phonon for the voice (inside the project, never downloaded), no network calls, no analytics.
- Small commits. Never commit a failing test.
- Small details no spec covers: do what good iPhone apps do and note it. A whole screen or a rule is not small: ask.
- Never remove error handling, accessibility labels, tests or comments that explain a decision.

## The loop
From module 2 on, checks have two sizes (Vince, 2026-12-23). After each task: the runner builds and runs the automated tests, and the lead reads the change. At the end of the module: one full check by the checker (steps 3 to 5) and one review, before Vince tests.

1. Lead writes `work/tasks/NN-name.md`: goal, sections and D numbers, files it may touch, pictures to match, what done means.
2. Coder builds it, runs the tests, lists what changed and what it is unsure about.
3. Checker writes `work/reports/NN-round.md`: pass or fail, each check, exact steps, expected, actual, screenshots, what could not be tested here.
4. Fail: back to the same coder, who fixes the cause. Checker retests that and everything before.
5. Three fails on the same problem: stop and ask Vince, with what was tried.
6. Pass: lead commits with the D numbers and adds a line to `work/ai-log.md`.
7. End of a module (engineering-spec 6): reviewer reads it, its list goes through the same loop. Lead writes the module report: every [P] and default built, and a plain walkthrough of the code. Then hand it to Vince. He is always the last tester: never start the next module before his OK.
8. Vince's decisions and test results go in `work/decisions.md`, then into the right spec after his yes.

## Done means
- [ ] Builds with no warnings, every test passes.
- [ ] Works in every mode built so far, and in airplane mode. Hardware parts are checked by Vince.
- [ ] Screens match their pictures.
- [ ] Reduce Motion, larger text and VoiceOver labels work.
- [ ] Each file has one job, and Vince has had the tricky parts explained.
