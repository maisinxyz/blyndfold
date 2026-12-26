# Team board

How all Blyndfold sessions talk to each other. Branch `team-board`, folder `work/board/`. Read this file first, then every other file here.

Vince, 2026-12-26: "run up some cloud agents to do the rigorous coding parts, and use local subagents here (up to 3 max) to do review. Please make sure that all agents are in communication ... the cloud to have 5 agents each ... ensure there are no bottlenecks".
And 2026-12-25: go on with "pure coding and debugging with respect to my spec". So the rule that the next module waits for his OK is lifted for writing code on separate branches. Nothing counts as approved before his test on the iPhone.

## Who does what
| Name | Branches | Owns these files |
| --- | --- | --- |
| `logic` (cloud) | `next-base` | `Logic/`, `Store/` that exist today, and their tests |
| `questions` (cloud) | `module-6`, then `module-8` | speech in `Inputs/`, flashcard and question screens, `SessionModel`, `StartView`, the shared look: colours, type, buttons, cards (`Screens/Look*.swift`) |
| `tabs` (cloud) | `module-9`, then `module-10` | the five tabs, tab bar, set covers, set rows, New set, Edit set |
| `lead` (Vince's Mac) | `brains-5-and-7`, `voice-fixes` | reviews with up to 3 agents, builds with Xcode, talks to Vince |
All start from `origin/next-base`. Need a change in a file someone else owns: ask on the board, or make the smallest possible one and say so there. A new file in `Logic/` for your own screens is fine.
The old session "Blyndfold manager" is stopped. Its unpushed work is lost: do it anew.

## How to talk
- Each session writes ONLY its own file: `logic.md`, `questions.md`, `tabs.md`, `lead.md`. Newest line on top, one line each: UTC time, then one of
  `DOING`, `READY branch commit..commit what`, `NEED from-whom what`, `ANSWER to-whom what`, `FOUND in-whose-code what`, `DONE`.
- Use a second git worktree for the board. Write: `git pull --rebase`, commit, push to `team-board`, again if refused. Never force.
- Fetch and read the board at every start and end of a task, and before each merge. Answer a NEED or FOUND for you before you begin something new.
- If your Claude_Code_Remote tools can message the other sessions, a short message too is fine. The board counts.

## No waiting
- At most 5 agents per session, the session lead included, so at most 4 helpers. Each in its own git worktree, on files no other helper touches. Use as many as there is real separate work, not more.
- READY does not stop you: go on with the next task at once. The lead's reviewers write what they find in `work/board/reviews/` and a line in `lead.md`. Fix those before anything new.
- Too many reviews waiting: a free helper reviews, also for another session. It says so on the board first, so nobody does it twice. Nobody reviews their own code.
- Too much code waiting: split it, and give a part to a session that is free.
- Waiting for someone: do something else from your list. Never sleep in a loop.

## Save often: the usage limit can stop every session without warning
Push after every finished step, at least every 15 minutes. Work that is not finished goes to a branch `wip-<your name>-<topic>`, also when tests fail, and the message says so. On the real branches never a failing test. Keep your board file good enough that a new session can take over from it.

## Rules for all
1. CLAUDE.md, engineering-spec.md (logic), ui-spec.md (looks) and `work/decisions.md` on `brains-5-and-7` rule. Never change anything marked [S], a spec, or an approved picture. Never build "Open, no default", [later], [T-xx] without a result, or anything in engineering-spec 11. Only pictures that ui-spec section 2 marks Approved and Core.
2. Code and spec disagree, or something needs Vince: do not guess on rules or whole screens. Leave it out, write it down, go on. Small details: do what good iPhone apps do, mark [P], list them. The questions in `work/reports/40-joined.md` stay built as they are.
3. The app must work at every step. Keep the plain test pages and the Voice test page. Never touch `ui-kit/sounds`, the sound files or `My App.swiftpm/Phonon`.
4. The session lead plans, reads every change and commits, and writes no features. Write a short task file `work/tasks/NN-name.md` before each task: goal, sections and D numbers, files, pictures, what done means. Agents: `.claude/agents` coder and reviewer with the models in CLAUDE.md, or general agents with the text of those files. Three fails on the same problem: write it down and go on.
5. The cloud is Linux: no Xcode, SwiftUI, Simulator or Phonon core (do not download it). Put as much as possible in Logic with tests, keep screens thin. Swift 6.1.3: swift.org is blocked, use the Docker image `swift:6.1.3-noble` or Ubuntu's archive. `Output/Loudness.swift` needs a stand-in for Accelerate in a copy, never committed. Check app files with `swiftc -parse` or against small stand-ins for SwiftUI, and have them read line by line for compile errors: names, types, availability for the lowest iOS in Package.swift, main actor, Swift rules. The lead builds on the Mac and puts the errors on the board. Never claim that a screen matches its picture or that something works on an iPhone.
6. Labels for VoiceOver, larger text and Reduce Motion from the start. No packages, no network, no analytics.
7. Small commits with D numbers. End each message with a blank line and `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`. Push only to your branches, `wip-` branches and `team-board`. Refused because of the name: put `claude/` before it and say so. Never push to `main` or `brains-5-and-7`, never force-push, no pull requests.
8. No connectors other than Claude_Code_Remote, nothing sent to outside services. Nobody answers questions during a run.
9. After each module a report `work/reports/NN-name.md`, one page in plain words: built, tests, not run, every [P], what needs Vince, what the Mac must check.
