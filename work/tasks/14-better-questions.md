# 14 Better starter questions (module 3)

**Goal:** Vince's decision on the fact check (2026-12-23): fix the 3 with a second possible answer, make the 3 unclear ones clear, improve the 11 that were just fine.
**May touch:** `Resources/starter-sets.json`, the appendix and the example card in 4.3 of `engineering-spec.md`. Nothing else.

Ids, kinds, order and set stay the same. The right answer comes first. Every answer starts with a capital in the JSON and with a small letter in the appendix, as now.

| Card | New question | Answers, right one first |
| --- | --- | --- |
| Biology 2 | An adult human usually has 206 bones. | True |
| Biology 3 | Which part of a cell releases most of the energy from food? | Mitochondria, nucleus, ribosome, cell wall |
| Biology 9 | Which uses sunlight to make its food? | A plant, a mushroom |
| Biology 11 | How many chromosomes are in a typical human body cell? | 46, 23, 44, 48 |
| Biology 12 | Which carries your genetic information? | DNA, fat |
| Biology 13 | Which group of animals is warm-blooded? | Birds, fish, frogs, snakes |
| Biology 14 | Plants release energy from their food only at night. | False |
| Chemistry 3 | Which is acidic? | Lemon juice, soap |
| Chemistry 7 | At room temperature, a pH below 7 is acidic. | True |
| Chemistry 8 | Which metal is liquid at room temperature? | Mercury, copper, tin, zinc |
| Chemistry 10 | The symbol for gold is spelled G, O. | False |
| Chemistry 11 | What is the number of protons in an atom called? | Atomic number, mass number, neutron number, isotope number |
| Chemistry 13 | What forms when water boils? | Steam, ice, snow, frost |
| Chemistry 15 | Which element has a symbol spelled N, A? | Sodium, nitrogen, nickel, neon |
| Physics 10 | The net force on an object equals its mass times its acceleration. | True |
| Physics 15 | What is the unit of power? | The watt, the volt, the newton, the ohm |
| Geography 6 | Which country has more land? | Russia, China |
| History 12 | Which city did Julius Caesar rule from? | Rome, Athens |

Chemistry 10 is not one of the 17. It changes with Chemistry 15, because "G O" on the screen taught the wrong way to write a symbol.

**Done when:** `swift test` passes, and a diff shows only these 18 cards and the example in 4.3 (Biology 3).
