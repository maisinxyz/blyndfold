# Task 28, plan of the lead

The task: `work/tasks/28-sets-logic.md`. This file settles the types, who owns which file, and every choice the specs leave open. If a spec and this file disagree, stop and say so. All choices here are [P] and go in the report.

## Settled for everyone
- New code in new files, flat in `Logic/` and `Store/`. No SwiftUI, sensors, Apple-only frameworks or `NaturalLanguage`. Tunable numbers in a settings struct. Our names `Result` and `Progress` hide Swift's.
- Everything is English in the app's words. No words for the user in logic, except where this plan names them. Notes themselves can be in any alphabet.
- Same style as the code that is there: short files with one job, `///` comments that say why, plain words, no force unwraps, no crash on damaged files (duplicate ids, `wrong` too short or too long, unknown folder).
- Comparing typed text: trimmed of spaces and line ends. Blank = nothing left after trimming.

### Types (engineering-spec 4.3)
```swift
struct Folder: Codable, Identifiable { var id: UUID; var name: String; var made: Date; static let premade: UUID /* fixed id of Premade sets */ }
struct DraftCard: Codable, Identifiable { var id: UUID; var card: Card; var originalWords: String?; var textAnswer: String? }
struct Draft: Codable { var editing: UUID?; var name, cover: String; var cards: [DraftCard]; var notes: String }
```
- `DraftCard.id` is always `card.id`.
- `textAnswer` is new: the typed answer, kept while the card is True or false, so changing the type and back loses nothing.
- `Store.folders: [Folder]` in `folders.json`, `Store.drafts: [Draft]` in `draft.json`. A list, not one: at most one draft for a new set (`editing == nil`) and one for each set being edited. With one single draft, opening Edit would throw away a half-typed new set.
- `sets.json` becomes version 2: the step puts every set with `isStarter` true and no folder into `Folder.premade`. A new user's starter sets get that folder in `Store.init`. No `folders.json` yet: one folder, Premade sets. Nothing is written until something changes (an existing test).
- A set whose `folder` is not in `folders` counts as in no folder, everywhere.

### Notes to cards
```swift
struct MadeCards { var cards: [DraftCard]; var skipped: [String] }   // needs help first; skipped: original lines, in order
protocol CardMaking: Sendable { func cards(from notes: String) async throws -> MadeCards }  // rules and, on the Mac later, the model
protocol NoteLanguage: Sendable {                     // NaturalLanguage on the Mac, PlainNoteLanguage here
    func sentences(in line: String) -> [String]
    func distance(_ a: String, _ b: String) -> Double // 0 the same meaning, 2 nothing in common, like NLEmbedding's cosine distance
}
```

## Part 0: the shared base (one coder, first)
`Logic/Folder.swift`, `Logic/Draft.swift` (types only), `Logic/CardMaking.swift` (the types and protocols above), and the smallest change to `Store/Store.swift` for folders, drafts and version 2 of the sets. Tests in `StoreFoldersAndDraftsTests.swift`: old file, new user, broken file, nothing written before a change.

## Part A: the draft (`Logic/DraftEditing.swift`, `Store/Store+Drafts.swift`, tests `DraftEditingTests.swift`, `DraftStoreTests.swift`)
- New: name empty, cover `contours`, three blank flashcards. `Covers`: the nine file names in the order of ui-spec 4.4.
- From a set: same ids, nothing lost.
- Add at the end (blank flashcard), delete, put back at its old place (Undo), move, change the type.
- **Type change:** `prompt` always stays. Multiple choice shows 3 wrong fields, this or that 1, the others 0. Texts in fields that do not show stay in the draft and come back when the type changes back. They are cut only when the set is saved. To True or false: `answer` becomes "true" and the typed answer moves to `textAnswer`. Away from it: it comes back, else blank. Choosing the type it already has changes nothing.
- **State of a card:** empty (every field that shows is blank; for True or false only the statement counts), half-filled (with the list of blank fields that show), full. An answer choice that repeats another one (ignoring case) in multiple choice or this or that: that field counts as not filled, because the card would have two right answers or the same option twice.
- **Needs your help:** `originalWords` is set and the card is not full. It shows first when it comes from the maker. It does not jump while the user types.
- **Save works** with a name and at least one full card (the button). A half-filled card makes the save wait and gives back which card and which fields. A card under Needs your help is half-filled by definition, so it waits too. A needs-help card that the user emptied completely is an empty card and is dropped.
- The finished cards: empty ones gone, texts trimmed, hidden texts cut.
- Store: open the draft for a new set (the saved one, or a fresh one), open the one for an edit (saved, else from the set; nil if the set is gone), keep it, throw it away. A draft that equals a fresh one is not kept. An edit draft whose set changed since then (deleted cards cannot come back by it) does not occur, because only the edit screen changes cards.
- Cards made from notes go into the new-set draft: typed cards that are not empty stay, blank ones go, needs-help cards come first, a card with the same content as one that is there is not added twice. The notes text stays in the draft until the set is saved. Notes without cards yet are also a draft, so the pasted text survives closing the app.

## Part B: saving and deleting sets (`Store/Store+Sets.swift`, `Logic/ProgressCleaning.swift`, tests `SavingSetsTests.swift`, `DeletingSetsTests.swift`)
- `save(draft)`: refuses the way part A says. Part B owns no rules about cards: it takes a `Draft` and calls part A's functions. Until A is merged, B works against the signatures below.
- New set: new id, `made` now, never studied, no folder, `isStarter` false. Its draft goes. Returns the set's id.
- Edit: same set id, `folder`, `made`, `lastStudied`, `isStarter` stay. A card keeps its id, changed or not, so difficulty, missed and the open round stay (a corrected typo must not lose them). If the set is gone meanwhile, it is saved as a new set, so nothing typed is lost.
- Cards gone from the set: their `CardProgress` goes, and they go out of every place of that set (queue, position, answers). A place with no new card ahead is ended the way the existing code ends one (`Progress.end`) and removed. New cards do not join an open round: they come in the next one.
- Delete a set: the set, its places, the progress of its cards, its edit draft, and `currentSet` if it was this one. **Its sessions stay**, so study time and streak stay true. Cards whose id is also in another set keep their progress.
- Order of writing: a crash between two files may leave extra data behind, never a set without its cards or a crash at the next start.
- Starter sets: can be changed and deleted like any other. "Bring back": adds only the starter sets whose id is gone, into Premade sets, makes that folder again if it is gone, and never touches a changed one.

## Part C: folders (`Store/Store+Folders.swift`, `Logic/SetList.swift`, `Logic/FolderStats.swift`, tests `FolderTests.swift`, `SetListTests.swift`, `FolderStatsTests.swift`)
- Make (trimmed name, nil when blank), rename (a blank name changes nothing), delete (its sets move to no folder), move a set to a folder or to none. An unknown folder or set changes nothing. Two folders may have the same name. Premade sets can be renamed and deleted like the others.
- Order of sets, one function used everywhere: last studied first, then never studied, newest `made` first. Ties: the order in the file. Folders: oldest `made` first, so Premade sets stays first.
- Sets in a folder, sets in none, number of sets and cards, words "5 sets, 75 cards", "1 set, 1 card", "0 sets, 0 cards" (ui-spec 4.2), the first three covers and how many more.
- Folder stats: minutes (whole, rounded down), percent right, questions, for all time, over the sets now in the folder, built on the existing `Stats`. Percent is right out of all questions, like `Score`. Empty: 0, 0, 0.

## Part D: the rules method (`Logic/FactFinder.swift`, `Logic/QuestionMaker.swift`, tests `FactFinderTests.swift`, `QuestionMakerTests.swift`)
- Two steps: notes to facts (term, how it was linked, meaning, original line, or: uncertain, or: skipped), then facts to cards. Settings struct for every limit. Random source is passed in, so tests repeat.
- Matches of 3.8: "X: Y", "X - Y" (also – and —, with spaces, so "well-known" is no fact), "X is/are/was/were Y", "X means Y", "X is called Y" (then Y is the term and X the meaning). Also: tabs and table rows with | or two columns, "Q: ... A: ...", a question line followed by its answer. Bullets, numbers, markdown marks and headings are taken off or skipped. No dates or times split at their colon, no web addresses.
- Skipped, and listed: very long, starts with it/this/that/these/they and the like, no fact. Blank lines, headings and table lines such as |---| are neither made nor listed.
- **Uncertain** (Needs your help, always half-filled, never a guess): a question without an answer, or a term with nothing behind it ("Osmosis:"). It becomes a flashcard with the known side filled in. If the heading before a list looks like "Organelles:", it is a heading, not a term.
- One card per fact. The types take turns so a set is mixed. Under four facts: no multiple choice. One fact: only a flashcard. A type that finds no good wrong answers falls back to one that needs fewer.
- True or false: the real pair, or another term's meaning. About half are false. Uses the fact's own linking word, so it reads as a sentence.
- Wrong answers: from the same notes, close in length and meaning, never the same word, never nearly the same meaning, never a term that is also right for that meaning. All different, ignoring case.
- No card has an answer that is not in the notes. The same fact twice gives one card. Two meanings for one term are not used as true against false.
- Can be cancelled (`Task.checkCancellation`), 10,000 words in under 2 seconds in a debug build, no limit on the number of cards.

## Part E: language fallback, model checks, choosing the method (`Logic/PlainNoteLanguage.swift`, `Logic/MadeCardCheck.swift`, `Logic/CardMaker.swift`, tests of the same names)
- `PlainNoteLanguage`: sentences without cutting at "e.g.", "Dr.", "3.5", "U.S."; also ends such as 。 ؟ ।. Distance from shared words and shared letter groups, honest about what it cannot see.
- `MadeCardCheck`: what a model returns is checked card by card: reject a card whose answer is not in the notes (spaces, case and end marks do not count, whole words only), a multiple choice card without four different answers, a this or that without two, a blank side, true or false that is not "true" or "false", a repeated card. New ids for all.
- `CardMaker`: takes an optional model method and the rules. Uses the model where there is one; missing, failing or nothing left after the check: the rules. Cancelling is passed on and never starts the rules. No model code: T-10 has no result.

## Part F: 30 notes (tests only: `SampleNotes.swift`, `SampleNotesTests.swift`)
Written by an agent that did not write the maker, from the spec and part D of this plan: at least 30 notes as students write them, each with the facts that must come out, lines that must be skipped, and what must never appear. Plus checks that hold for every note.

## How to work
Each part has its own git worktree and branch. Touch only the files of your part. `swift test` in its `LogicTests/`, with `--filter` while working and once in full at the end. Do not commit: the lead does. Do not push. Failing test first.

## Signatures between the parts
```swift
// Part A, used by B
enum DraftField: Equatable { case prompt, answer, wrong(Int) }
struct HalfFilledCard: Equatable { var card: UUID; var fields: [DraftField] }
extension Draft {
    static func new() -> Draft                 // three blank cards
    init(editing set: StudySet)
    var hasName: Bool { get }
    var halfFilled: [HalfFilledCard] { get }   // in the order of the cards
    var finishedCards: [Card] { get }          // the full ones, trimmed, hidden texts cut
    var canSave: Bool { get }                  // the button: a name and at least one full card
}
extension Store { func discardDraft(editing: UUID?) }
// Part B
enum SaveOutcome: Equatable { case saved(UUID), notReady, waits([HalfFilledCard]) }
extension Store { func save(_ draft: Draft, now: Date) -> SaveOutcome; func deleteSet(_ id: UUID); func bringBack(_ starterSets: [StudySet]) }
// Parts D and E
struct RulesCardMaker: CardMaking { init(language: any NoteLanguage, settings: ..., random: ...) }   // in QuestionMaker.swift
struct PlainNoteLanguage: NoteLanguage { init(settings: ...) }
struct CardMaker { init(model: (any CardMaking)?, rules: any CardMaking) }                          // itself a CardMaking
```
