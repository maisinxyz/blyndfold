# 08 Drag test: prove the direction

**Goal:** items 1 and 2 of `work/reports/module1-review.md`. A pass must mean that the head moved the right way.
**May touch:** `work/ui-tests/` only.

1. Each drag proves its direction from the held picture: left, right, up, down, lean left and lean right are all told apart. A head that turns the wrong way, or turns instead of leaning, fails.
2. The flick and Control Centre tests fail if the head never moved.
3. Prove the tests can fail: run the direction checks on the saved held pictures with left and right swapped, and with lean and turn swapped. Every swapped pair must fail.

**Done when:** the checks pass on real held pictures and fail on swapped ones, and it compiles without warnings.
