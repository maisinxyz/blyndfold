# Pick up here

Updated 2026-12-23, 17:30. Open Claude Code in `~/Desktop/blyndfold` and paste one prompt at a time, in order. Each one stands alone, also in a new chat.

## Where things stand
| Module | State |
| --- | --- |
| 1. The head | Done. You passed it, and it is on `main` |
| 2. Reading movements | Code finished and reviewed twice. 64 of 64 logic tests pass. A few Simulator checks are left, then your iPhone test |
| 3. Cards and starter sets | Finished in the cloud, on the branch `module-3-cards`. The list screen has never been built. You have not read the 75 questions yet |

- The newest module 2 code is on GitHub in the branch `review/module-2`, and on this Mac in `.claude/worktrees/agent-a0459dbe24f4c218f`.
- **Pressing Run in Xcode now still gives you module 1.** Step 1 changes that.

## Step 1: finish the checks of module 2 (Mac, about half an hour if nothing fails)
Plug the laptop in and leave it open. Paste:

> Read CLAUDE.md and work/handoff.md. You are the lead. Finish module 2: send one checker (Sonnet) to do only the checks listed under "Not finished on version 2" in work/reports/module2-round1.md, on the code of the branch review/module-2. One Simulator at a time. If something fails, send it to a coder and check that part again. When all pass, copy the module 2 code (My App.swiftpm, LogicTests, work/ui-tests) from that branch into this folder without committing, build it once, and tell me to press Run in Xcode.

## Step 2: you, on your iPhone 13 (about 10 minutes)
1. Connect the iPhone, open `My App.swiftpm` in Xcode, choose your iPhone and press Run. If Xcode says a file changed on disk, take the version on disk.
2. Go through "Module 2, on the iPhone 13" in `work/vince-checks.md`.
3. Think about these most:
   - Do your normal, slightly crooked nods always say Yes?
   - Does a slow, careful nod turn into Repeat too easily?
   - True or false: a nod that starts sideways says nothing. Is that annoying?
4. Want to understand the code first? Read `work/reports/module2-report.md`.

## Step 3: close module 2
If something felt wrong, say it in your own words, and it gets fixed first. If it is good, paste:

> Module 2 is passed from me on the iPhone. Record it in work/decisions.md, tick my checks, commit module 2 on main with the D numbers, and push. My answer on the spec change at the end of work/reports/module2-report.md (0.17 and no waiting time for the finger) is: yes / no.

## Step 4: module 3
1. Read the 75 questions and the fact check. On GitHub: branch `module-3-cards`, file `work/reports/module3-cloud.md`. No marked answer is wrong. Three questions have a second answer that can be defended, three are unclear, and eleven could be a little better.
2. After module 2 is on `main`, paste:

> Read CLAUDE.md and work/handoff.md. You are the lead. Bring the branch module-3-cards into main without committing yet. Connect the card list so I can open it on my iPhone, then do the Mac checks listed in work/reports/module3-cloud.md. About the fact check: use all suggested wordings / use only these: ... / keep mine.

## Do not
- Run `git checkout .`, `git stash` or `git clean`, or delete `.claude/worktrees`, before module 2 is on `main`.
- Start module 4 before you have passed module 3.

## Still open for you, any time
- Turn the iPhone sideways: the app must stay upright.
- The Swift Playground test in `work/vince-checks.md`.
