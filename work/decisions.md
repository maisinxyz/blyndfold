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
| 2026-12-24 | One extra saved field, `isCorrecting`, marks the card that is being corrected (engineering-spec 4.3). It fixes mistake N3 of the cloud run | "sure you can add th saved field" |
| 2026-12-24 | Go on with modules 5 and 7 on their branch, before module 4 is passed: the finale wait, a plain session screen, check and review. `main` still waits for his OK of each module in order | "go ahead and do the todos for module 5 and 7" |
| 2026-12-24 | The cloud run's open questions wait until the voice is chosen. **The lead reminds Vince then** | "remind me after we determine the voice" |
| 2026-12-24 | The voice is Phonon 31M (Apache 2.0), run on the device or recorded: still to choose. Not the 40M model, which is non-commercial. Candidates shown last: Zoey, Toby, Easton. Lead's reading: Zoey first, the others in Settings | "okay go ahead and use 31m params then please" |
| 2026-12-24 | Options are read as one spoken question, slower than the question itself, about 0.3 seconds apart, without "Is it": "DNA, or fat?" The 0.3 seconds were for one spoken sentence, see the next line about D-23 | "Dont add the \"is it\" just \"DNA, or fat\"? and make the delay between options closer to 0.3 seconds" |
| 2026-12-24 | Nothing we run may be heard on his Mac. Simulator tests use a muted copy of the app | "do not play these out loud for me" |
| 2026-12-24 | Exception for Phonon's code only: it may be in the app as a third-party package, so the voice also reads people's own sets, offline. The rule stays for everything else. If the iPhone 13 test fails: recordings only. The exact spec sentences still go to Vince | "okay then yes you may make that exception" |
| 2026-12-24 | The voice is tested on an extra page in the current app, not in a separate app. The page is removed at the end | "do the testing withing another page of the current app ... and then we can just remove iut at the end" |
| 2026-12-24 | D-23 stays: one option at a time, and the app waits after each. Turn right for the next, nod to pick. He first chose "read all, nod any time" and corrected it at once | "sorry i meant go with the original plan of reading each option one at a time" |
| 2026-12-24 | Cloud question 1, streak: "round finished" becomes one field on the saved session, instead of a separate list | Chose "Add it to the session" |
| 2026-12-24 | Cloud question 2: Reset stats also ends a round that is still open, so no old misses come back. Changes 3.9 | Chose "End the round too" |
| 2026-12-24 | Cloud question 3: "Nod to go again" in pocket mode asks which cards when some were missed. With nothing missed the whole set starts. As built | Chose "Ask which cards" |
| 2026-12-24 | Reminder for the lead: when the app is almost done, go through all edge cases with Vince before the last changes | "remind me to go thorugh edgecases later once the app is almsot done for any final last minute changes" |
| 2026-12-24 | Cloud question 4: when pocket mode closes after the 8 seconds, Set finished is still there when the phone comes out. Sound and head tracking do stop | Chose "The Set finished screen" |
| 2026-12-24 | Cloud question 5: no Pause sound when headphones are lost or a call comes in. As built | Chose "No sound" |
| 2026-12-24 | Cloud question 6: a card missed with only 3 cards left does not come back, the round ends. As built | Chose "No, the round ends" |
| 2026-12-24 | Cloud question 7: practice comes back even if it is a third hard card in a row. As built | Chose "Practice wins" |
| 2026-12-24 | Cloud question 8: a round may end with several hard cards. As built | Chose "Yes, that's fine" |
| 2026-12-24 | Cloud question 10: the week in Stats starts on the phone's own first day of the week | Chose "Follow the phone" |
| 2026-12-24 | Work that can be done in the cloud goes there. Each cloud task may use up to 10 subagents. The Mac stays at 3. Started: tasks 26 (full check of modules 5 and 7), 27 (rules of module 6) and 28 (rules of modules 10 and 12). Vince still tests and passes the modules in order | "do any work that can be done on the cloud. you have new permissions to use up to 10 subagents each for each task done in the cloud" |
| 2026-12-24 | No way back to a question that was answered or skipped. This replaces the previous question of D-70. In multiple choice, turn left at the first option and turn right at the last one stay there. Lead's detail [P]: that option is read again | "once a question is done (Answered), make it so that they cannot go back to that quesiton. if the user is trying to go to previous or next in a MC question let them go back and stay at the first option and similarly to go to next" |
| 2026-12-24 | Practice cards play in both ears, not in one. This replaces a part of D-12. The two answers of This or that stay in their own ear | "the quesition is ONLY said in the right side (right airpod). it hshould be said in both" |
| 2026-12-24 | The Phonon voice works on the iPhone 13 and starts quickly after a tap. Regular questions must use it too | "the voice works (The custom one from photon) but only in the Read the question buttons" |
| 2026-12-24 | Options are no longer slowed: they are read at the same speed as the question. The slowing made them fuzzy and muffled. This replaces the slower options of the samples. Short answers are made equally loud | "the audio slows down, not read as fast as normally speakign the questiosn adn the audio start sounding buggy and fuzzy" |
| 2026-12-24 | Options at normal speed sound clear in a study session on the iPhone, as the lead understood it. No answer yet on which voice is the default | "yes continue", to "Do the options sound clear now?" |
| 2026-12-24 | Phonon is the normal voice, Zoey is the default (D-43, D-44). The spec sentences of `work/voice-spec-proposal.md` are approved, on condition that they fit Apple's rules | "yes zoey should be the default voice. double check if these policies fit with apple's swift challenge rules" |
| 2026-12-24 | Checked by the lead on Apple's 2027 pages (eligibility and policy): open source code is allowed "with credit and an explanation of why it was used". "Any resources used in your app must be included locally in the ZIP file." So Phonon's code must be inside the project, not fetched from GitHub. Voices and models of others are not mentioned: no ban, no written yes | The lead's reading, told to Vince |
| 2026-12-24 | Tested on the iPhone 13: Zoey reads in airplane mode. With **one** AirPod out the voice goes on. That is not a mistake of the voice: one AirPod out waits for T-13 (module 13) and is built in module 15 (D-64). Both out pauses: tested by him, passed | "the voice does not stop arter taking out my airpods, but it does still use zoey;s voice after airplain mode is tuned on" |
| 2026-12-24 | Streak (D-150 changed): a day counts only when a set is finished on that day, whatever the score. Five active minutes no longer count. A set that crosses midnight, by a pause or late study, does not count for the first day. The lead reads "done exactly on the day" as: it counts for the day it is finished on. Confirmed by him: "yeah so it would set count on tuesday" | "make it so that it ONLY continues the streak if you finish a set (regardless of accuracy) within the day. if it crosses over to the next day because you pasued or the user was studying late (11:59), then it doesnt count unless the set is done EXACLY on the day" |
| 2026-12-24 | Save usage: one agent at a time, and no new cloud session without his yes. The maximums in CLAUDE.md stay as the upper limit | "yeah i want to save usage, slow down a bit" |
| 2026-12-24 | Cloud runs are allowed again, with up to 6 agents in parallel. Nothing runs on his Mac for now. This replaces "no new cloud session without his yes" | "continue with the cloud agents. you may utilize up to 6 agents in parallel" and "do NOT run anything locally. ensure all work is done on the cloud" |
