# Task 28, cloud: the rules of modules 10 and 12, making sets, folders and notes to cards

**Goal.** What the New set, Edit set, folder and Paste notes screens need, as pure tested Swift without screens. The Mac connects it when those modules come.
**Branch:** `sets-logic`, from `brains-5-and-7`. **Report:** `work/reports/28-sets.md`.
**Read:** CLAUDE.md, engineering-spec 3.8, 3.9, 4.2, 4.3 (Folder, DraftCard, Draft and the files), 7, 11. ui-spec: New set, Edit set, Paste notes, folders. `work/decisions.md`. `Store/`, `Logic/CardPicker.swift`.

1. **The draft** of a set (3.8): three blank cards, adding, deleting, changing the type (say what happens to what was typed), what is empty, half-filled or full, when Save works, dropping empty cards, editing an existing set, "Needs your help". Kept in a file as it is typed, through `Store` with the version steps that exist.
2. **Saving a set:** ids of cards that did not change stay, so difficulty, missed cards and open rounds survive an edit. Deleting a card or a set, and what happens to its place, its missed cards and its sessions. Changed starter sets.
3. **Folders:** make, rename, delete, move sets, a set in one folder at most, the Premade sets folder, numbers of sets and cards, the folder's own stats, the order of sets.
4. **`QuestionMaker`, the rules method** of 3.8. Splitting into sentences and closeness in meaning come from NaturalLanguage: behind a protocol, with a plain fallback of our own. The on-device model waits for T-10: only the protocol and the checks on what it returns. Test it with at least 30 notes as students write them: lists, headings, "term - meaning", full paragraphs, tables, typing mistakes, other alphabets, 10,000 words, nothing usable. Judge the cards by reading them and put a sample of 40 in the report with what is weak.

Put new code in new files. Nothing marked [later].

## Rules for a cloud task
- Linux: no Xcode, SwiftUI, Simulator or Apple-only frameworks. What was not run is called not run. Swift 6.1.3 worked last time.
- `Logic/` and `Store/` have no SwiftUI, sensors or Apple-only frameworks. Something only Apple has goes behind a small protocol with a fake in the tests, and the report says what the Mac must write.
- Every tunable number in a settings struct. Failing test first. No third-party packages.
- Existing files: only the smallest needed change, named in the report. Never the specs, `CLAUDE.md`, `Package.swift`, `Screens/`, `App/`, `Output/` or `work/decisions.md`.
- On the Mac, task 25 now changes `SessionEngineAnswer`, `SessionEngineStartAndEnd`, `SessionState`, `SessionWords`, `SoundPlayer` and `StartView`. Do not fix the points of `work/reports/22-review.md` too.
- Unclear in the spec: the smallest safe choice, marked [P], in the report under "Questions for Vince", in short plain words with what is built now. Change nothing marked [S].
