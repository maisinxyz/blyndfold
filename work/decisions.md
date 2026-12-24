# Decisions

What Vince decided and why, in his words. The lead adds them to the right spec after his yes.

| Date | Decision | Why (Vince's words) |
| --- | --- | --- |
| 2026-12-23 | Step 1 has no lean control on screen. Lean is checked by the tests in step 2 | "wait until tests" |
| 2026-12-23 | Phone is portrait only, set in Package.swift in step 1 | "portrait only" |
| 2026-12-23 | Step 1 checks leaning on screen too, as its "done when" says. This replaces "wait until tests" | "just go ahead and check leaning too" |
| 2026-12-23 | T-10 and T-15 run when their step needs them: T-15 before flashcards in step 3, T-10 before step 7 | "run each step when it needs it" |
| 2026-12-23 | Step 1 leaning on screen: a Turn / Lean switch under the head stands in for the engine's hint. Removed in step 3 | "go with the recommended fix" |
| 2026-12-23 | Xcode installed so agents can build and use the Simulator. Vince keeps using Swift Playground | "i just downloaded Xcode" |
| 2026-12-23 | The cloud session only reviews step 1 and writes the step report. Simulator tests stay on the Mac | "Review and report" |
| 2026-12-23 | Commit and push the specs, ui-kit and the UI book PDF to GitHub, so the cloud can read them | "Everything" |
| 2026-12-23 | New build order: 15 modules in a straight line, each testable without a later one (engineering-spec 6) | "works should be linear rather than depending on something that needs to be done later" |
| 2026-12-23 | Vince is always the last tester. Agents test and polish a module first, then wait for his OK before the next | "I will ALWAYS be the last line of testing" |
| 2026-12-23 | Models follow difficulty: Opus for code, design and review, Sonnet for checking, Haiku for repeated runs. The main chat leads, decides what it can, and asks when needed | "allocate model usage depending on subagent activities" |
| 2026-12-23 | At most 3 subagents at the same time, not counting the main chat | "limit to using 3 subagents MAXIMUM" |
| 2026-12-23 | Use free agent places to clear bottlenecks, still 3 at most | "this is just to speed up any bottle necks. use as needed" |
| 2026-12-23 | Quick automated check after each task, one full check and one review at the end of each module, from module 2 on | "Yes" to the lead's question |
| 2026-12-23 | Module 1, the head: tested on the iPhone 13 and passed by Vince | "ok it looks good. this is passed from me" |
| 2026-12-23 | Control Centre during a drag, and Reduce Motion, are good on the iPhone 13 | "it was good" to the lead's question about both |
| 2026-12-23 | Module 3 runs in the cloud next to module 2, with the same workflow and up to 4 agents at once for that module | "for this module you can use up to 4 parallel agents at once" |
| 2026-12-23 | Starter questions: fix the 3 with a second possible answer, make the 3 unclear ones clear, improve the 11 others. The appendix of engineering-spec changes with them (task 14) | "fix the wrong answers, fix the unclear ones by wording differntly ... and try to make the 11 that are just okay into better" |
| 2026-12-23 | Physics 5 stays "Ohm, volt, ampere, watt", without "the" | "that should be okay without adding the before the unit" |
| 2026-12-23 | Module 2, reading movements: tested on the iPhone 13 and passed by Vince | "module 2 passed." |
| 2026-12-23 | The app is named Blyndfold (not all capitals), with the sleep mask icon from the UI kit and the category Education, set by Vince in Xcode | "it should be Blyndfold not all caps. the icon is good to" |
| 2026-12-23 | Module 3 pictures checked and good. Module 4 may start before module 3 is passed, because it does not depend on it | "checked the images they are good ... coud we get started with module 4 or is module 4 dependent on module 3" |
| 2026-12-24 | Module 3, cards and starter sets: tested on the iPhone 13 and passed by Vince, the 75 questions included | "okay looks good!" |
| 2026-12-24 | Ahead of the normal order: the logic of modules 5 and 7 in one cloud run with up to 4 agents and no connected apps, and the test recorder of module 13. Nothing goes to main before Vince has passed the modules in order | "yeah do that in the cloud. ill do the module 4 test now" |
| 2026-12-24 | The Right sounds change: they build up with each right answer in a row to a final tune at 5, in the spirit of the Valorant ace sound, but our own tune. Replaces the approved Right sound and the climbing note of ui-spec 6. Three versions first, Vince picks | "they are too generic and boring. make it so that it is like the valorat acesound, the music should build up to a final tune after 5 answers corret" |
| 2026-12-24 | The voice of module 4 is too robotic and monotone. It must be very pleasant, because it is crucial. Open: natural recordings shipped with the app for the fixed texts (changes D-43, D-44), waiting for his choice | "the speaker is too robotic and monotone ... the speaker is crucial to the experince so it should be very pleasant" |
| 2026-12-24 | The Right sounds are version B, Rise: five sounds that build up, the fifth is the finale | "I like B, rise" |
| 2026-12-24 | Download the free Kokoro voice to the Mac and make samples of a few voices reading the real questions. The app and the spec change only after Vince has picked a voice | "yes" |
| 2026-12-24 | Kokoro voice Heart (draft, lines 1 to 4) is not good enough. The voice stays open. Work on the Mac stops for the night, the cloud run goes on | "its okay but it doesnt have the intonation or human-like sound quality that I wanted" |
| 2026-12-24 | Download Qwen3-TTS (3 GB) to the Mac and make voice samples | "yes, download Qwen3-TTS and make the samples" |
| 2026-12-24 | Keep a list of everything downloaded for the project and its size. Clear what is not needed any more | "keep track of everthing downloaded for this project", "please delete whatever is not needed anymore" |
| 2026-12-24 | Voice round 1: none. Wanted: natural, smooth, with intonation, between Calm and Lively but closer to Calm, not too fast, every word clear | "it should be upbeast but not too mcuh, somewhere between Calm and lively, but closer to calm" |
