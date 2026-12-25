# Task 33, cloud: the last matcher mistakes of task 27

**Goal.** Part B.2 of `31-cloud-round-2.md`. **May touch:** `Logic/SpeechMatcher.swift`, `Logic/SpokenNumbers.swift`, `SpeechMatcherTests.swift`, `FakeWords.swift` (only honest words, kinds and distances). Nothing else.
**Read:** engineering-spec 3.3 "How speech is matched" (4 rules, "Numbers and 'not' must match exactly"), `27-plan.md` part A.

1. **"Second" is not the number 2, and 2 is not "second".** Now "Distance in 2 seconds" accepts "distance in one second", and "Distance per second" accepts "distance per 2". Only the rank may be both: Elizabeth II, 2nd, "the second". A plain 2 and the unit of time never match each other, in both directions, in the key words and in the number rule.
2. **"One thousandth" accepts "one".** The same for every part of a whole: hundredth, millionth, half, third, quarter, "two thirds", "three quarters", also when only the card or only the heard text has the part, and when the word is not known to Apple. "A thousandth" and "one thousandth" are the same. Digits against words for fractions (1/2 against "one half") only if it costs little, else it stays in the list of disagreements.
3. Look for other fixes of the first round that hold only for the example they were made for: each table in `SpeechMatcherTests` (H2O and B12, raised digits, roman numbers, minus, "non", lead-ins, one word for one key word), tried the other way round, as a term and as a meaning, with the number first, in the middle and last. Fix the mistakes against the rule of the spec. A case where the rule and a person disagree goes to the list `disagreements`.

Write the failing pairs first. Smallest change, no growing pile of special cases: if a rule can replace two exceptions, take the rule. Every number and word list stays in the settings struct or in `SpokenNumber`.
**Done:** the full run is green without warnings, every pair above is a test, and the report lists each new pair that failed before.
