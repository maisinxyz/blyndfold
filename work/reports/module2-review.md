# Module 2 review (reviewer agent, 2026-12-23, read and played through the real logic, no Simulator)

| # | Finding | Lead's decision |
| --- | --- | --- |
| 1 | A slanted drag down reads as Next, Previous or a lean | Fix, task 11.1 |
| 2 | A short drag down, held, answers Yes instead of Repeat | Fix, 11.2 |
| 3 | A quick down and back is remembered until the finger lifts | Fix, 11.3 |
| 4 | Changing the card type during a drag answers for the new type | Fix, 11.4 |
| 5 | Drag tests cannot see a movement that fires twice | Fix, 11.5 |
| 6 | Quick swipes are lost in the 0.4 s ignore time | Fix, 11.6: 0 s for the finger [P] |
| 7 | A stalled app turns a quick drag into a hold | Fix, 11.7 |
| 8 | A drag before the head has loaded can answer | Fix, 11.8 |
| 9 | `ContentView` and `ManualSource` hold each other | Fix, 11.9 |
| 10 | A long slow drag down can count as still | Logged, rare |
| 11 | No iPhone checks for module 2 | Added when it is ready for Vince |

Left for later on purpose: arrow keys, and the hint "Go left and right to shake" (modules 5 and 8).
