# Balance log

Every balance change to `data/*.json`, the measurement that motivated it, and the
measurement that followed it. One entry per change.

The rule this file exists to enforce: **change one number, re-run, record.** Two
numbers at once and the result is uninterpretable, because either change could
have produced it. This is slower and it is the only version that produces
knowledge rather than opinion.

Predictions are written before the run. Each entry scores its own, the wrong
ones included; there is no running total here, because it went stale.

All numbers come from:

```powershell
cd src
cargo run -q -p rpg-core --bin balance
```

over the fixed seed list in [`data/matchups.json`](../data/matchups.json).
Seeds are fixed precisely so two rows of this table can be compared.

> **How to read a win rate in this file.** Every figure recorded here is an
> estimate from a finite sample, and until issue #12 this file consistently
> understated how coarse that estimate was. See
> [the #12 entry](#issue-12-the-seed-list-widens-and-the-instrument-turns-out-to-have-been-misread)
> before comparing any two numbers. In short: readings taken at twelve seeds
> carry roughly **+/-14 points** of standard error, not 8.3, and most of the
> differences argued over in the entries below are inside that.

> **Comparability boundary 1.** Change C alters `ai::choose`, which changes both
> the decisions taken and the order in which the RNG is drawn. Every number
> recorded above that entry is historical. Do not compare it to anything below.

> **Comparability boundary 2.** The `0.4.0` scored-choice change (issue #9)
> alters which skill `ai::choose` selects. Every number recorded *above* that
> entry describes rules in which three skills could never be chosen. Do not
> compare across it either.

> **Comparability boundary 3: what the earlier bands were really measuring.**
> Issue #9 established that the pre-`0.4.0` AI did not merely ignore three
> skills: it compared the ones it did use in **mixed units**, and it spent SP as
> though SP were free. Every band in this file above the #9 entry was therefore
> fitted against an opponent that misplayed in a specific, now-corrected way.
> `matchup.dio_boss` at 50% was not a boss fight tuned to 50%; it was a boss who
> could not price his own signature skill. Those bands are not a baseline to
> return to.

> **Comparability boundary 4: SP now comes back.** Issue #9 also found that no
> combatant ever recovered a single point of SP in the entire history of this
> project. `SP_REGEN_PER_TURN = 4` is new in `state.rs`. Every band, every ratio
> and the whole curve in [`BALANCE-CURVE.md`](BALANCE-CURVE.md) were measured in
> an engine where a combatant's lifetime output was hard-capped by its starting
> pool.

> **Comparability boundary 5: elemental resistances now modify damage.** Issue
> #10 adds resistance lookups to `resolve::compute_damage`. Any figure measured
> before `feat/element-resistance` was built on a flat damage model where every
> element hit for the same amount regardless of target. Do not compare across
> this boundary. The `thug_solo` control remained bit-identical because no
> combatant in that fight carries a resistance table and no skill in it deals a
> typed element, which is why the Street Thug is the explicit control row.

> **Comparability boundary 6: `matchup.dio_boss` gains a fourth party member.**
> Issue #15 adds `pc.polnareff` to the boss encounter's party. Nothing in the
> rules changed and no other encounter moved, but the boss fight now has four
> party members where every figure recorded above it has three. 47% and 68% are
> not two readings of the same encounter, and the difference between them is not
> a measurement of anything. **This boundary applies to `matchup.dio_boss` only**:
> `thug_solo` and `assassin_ambush` reproduce bit for bit across it, which is
> what makes the scope of the boundary a measured claim rather than an assertion.
>
> It is also the first boundary in this file that comes from **content** rather
> than from rules, and that is worth naming. The five above it were all edits to
> `src/`, which made them easy to spot: change `resolve.rs` and obviously the
> numbers move. A roster edit looks like ordinary tuning and is not. Adding a
> combatant to a party changes the denominator of every per-battle average in
> that encounter, changes how long the fight runs, and (as this entry
> discovered) can change what the *enemy* chooses to do.

> **Issues #11, #12, #14 and #16 created no boundary, and it matters that they
> did not.** #11 changed reporting only; #12 changed the sample size only; #14
> changed instrumentation that no build reads; **#16 added three enemies and
> three encounters without touching a single existing one**. None touched a rule
> or an existing roster, so every figure spanning them remains an estimate of the
> same underlying quantity. What changed at #12 is how *precisely* those
> quantities are known, which is not the same thing as the quantities having
> moved. A boundary marks "these numbers describe a different game"; a wider
> sample marks "these numbers describe the same game, better"; and a new
> encounter beside the old ones marks "there is more game, and the old part of it
> is untouched". #16 is the strongest case of that last kind in the file, because
> it was verified at **ten consecutive commits** rather than once.

> **Boundaries after #16 were declared in their own entries and never listed
> here**, which made this list read as though there had been none. Rules: #29
> (`is_candidate` admits ally-facing skills), #33 (the defence toll enters
> `score_action`), 0.4.1 (#60, a guard priced over the hits aimed at
> its holder), #63 (every effect priced in HP) and #85 with #82 (active
> statuses, landing chances, the guard's percentage). Content: #24
> (`matchup.diavolo_boss` only), 0.4.1's snare
> reprice, Diavolo's resistance table and the two boss `hp` values, and Jotaro's
> own stop (the four two-on-two encounters). Both, for the
> two boss encounters only: Dio's time stop with the turn between two tempo locks,
> and then the signature moves of Josuke and Jotaro. For all but `thug_solo` and
> `diavolo_boss`: a frozen fighter cannot dodge, with Dio's `hp`. For `dio_boss` alone:
> it cannot resist a condition either. #22 argued
> it opened none; #33's reasoning, which is about the same kind of change, says
> otherwise, so do not compare across it either. **Only `matchup.thug_solo` is
> comparable across 0.4.1, #63 and #85.**

## Current status

After [the rule for conditions in stopped time](#nobody-resists-a-condition-in-stopped-time),
measured over **300 seeds** per encounter:

| Matchup | Win rate | Wilson 95% | Band | Status |
| --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 98.7..100.0 | 85..100 | ok |
| `matchup.assassin_ambush` | 59% | 53.7..64.7 | 45..90 | ok |
| `matchup.dio_boss` | 44% | 38.8..50.0 | 35..75 | ok |
| `matchup.dancer_rush` | 77% | 71.9..81.4 | 60..90 | ok |
| `matchup.weaver_gambit` | 85% | 80.2..88.3 | 58..86 | ok |
| `matchup.bell_race` | 73% | 67.4..77.4 | 48..80 | ok |
| `matchup.diavolo_boss` | 38% | 33.0..43.9 | 25..55 | ok |

Seven encounters, 2100 battles, every win rate inside its band. One interval
crosses its ceiling: `weaver_gambit`, 88.3 against 86. The gate fails it at 260
wins, six more than now, so it is the row to watch. See
[the #85 entry](#issues-85-and-82-the-scorer-sees-active-statuses).

## Issue #16: three enemies

The entry for issue #16 is a separate document:
[`BALANCE-M3-ENEMIES.md`](BALANCE-M3-ENEMIES.md). It is separate because this
file can only be written whole, and writing it whole truncated it, twice. The
annotations #16 makes to the entries below sit beside the claims they amend; the
entry proper, with the ten readings and the scorecards, is there.

## The throughput model

Added after Change E, because five of six failed predictions failed for the same
reason: they estimated "damage per turn" by intuition. The engine is not
mysterious, so the estimate does not have to be. From `resolve.rs`:

```
hit = max(power * atk / 100 - def / 2, 1)   then variance, then crit x 3/2
```

and a "turn" in the report is **one action by one combatant**, not a round. The
tempo scheduler hands out actions in proportion to speed, so for a batch:

```
actions_i = T * spd_i / sum(spd)                       (share of a T-turn fight)
T         = sum(foe HP) / (party damage per action * party speed share)
D_enemy   = T * sum over foes of (spd_i / sum(spd)) * damage per action_i
```

Calibrated against the Change E run of `matchup.assassin_ambush`: speeds are
Jotaro 102, Kakyoin 86, Assassin 94, Brawler 72, so the party takes 53% of the
actions; party damage per action is 1349 / 10.0 = 134; foe HP is 640 + 700 =
1340; T = 1340 / 71 = **18.8** against a measured median of **19**, and D = 18.8
x 32.4 = **609** against a measured **617**.

**Change F tested it out of sample and it held**: predicted 122 damage per action
against a measured 116, predicted 468 per battle against a measured 428, predicted
800 enemy damage against a measured 736. Errors of 5-9%, all in the same
direction, because the model uses average party defence and the AI actually
focus-fires the softer target.

**The sweep in [`BALANCE-CURVE.md`](BALANCE-CURVE.md) then found its ceiling.**
Predicted against measured enemy damage per battle at `atk` 135, 165, 195 and
225: -5%, -11%, -14%, -13%. The error grows with attack because **SP is a hard
ceiling**: `sp/b` reads 57 on every row of the sweep, so beyond that budget the
extra attack only scales `skill.strike` and damage grows more slowly than the
stat does. Use the model to size a change in ratio; do not trust it to convert a
stat into damage past the point where a combatant runs out of SP.

> **Amended by issue #9.** That SP ceiling was real but it was also partly a
> bug: SP never regenerated, so "the budget" was the starting pool for the whole
> battle no matter how long the battle ran. With `SP_REGEN_PER_TURN = 4` the
> ceiling is now a *rate* rather than a total, and it scales with fight length.
> Measured consequence in `matchup.dio_boss`: Dio's `sp/b` went 191 -> **252**
> from a pool of 200. Any sizing done with this model before `7f72a4f`
> understates long-fight output.

> **Amended by issue #10.** The formula above now includes a resistance modifier:
> `max(damage * (100 - resist) / 100, 1)`. The model underestimates damage
> against a resistant target and overestimates it against a vulnerable one by the
> resistance percentage. Calibrate against a post-#10 run before using the model
> to size a change that targets a resistant or vulnerable enemy.

> **Amended by issue #12.** Every calibration above was fitted against a
> twelve-seed run, so each "measured" figure it was checked against carries about
> 14 points of sampling error on win rate and a smaller but real error on the
> per-battle averages. The agreements of 5-9% quoted above are therefore better
> than the data could actually support; they are partly luck. The model is
> still the right way to size a change; the confidence it earned from those
> checks was overstated.

> **Amended by issue #14, and the SP-ceiling explanation is withdrawn.** The
> re-sweep at 300 seeds reads `sp/b` as 64, 66, 67, 64, 61, 56 across the range.
> It is not pinned at 57 or at anything else, because SP regen arrived after the
> original sweep. The model's error is no longer a uniform over-prediction; it is
> a **slope error**, 15% low at `atk` 135 and 15% high at `atk` 225, crossing zero
> near 175. The cause is battle length: per-*turn* output is `0.22 x atk` to
> within 4% across a threefold range, while battle length falls from 22 turns to
> 16. A model that converts a stat into per-battle damage without modelling
> battle length must get the slope wrong. **Estimate per-turn output first, then
> multiply by expected length.**

> **Amended by issue #15: the model has no term for the defence toll, and that
> is where it broke.** Every calibration above varies `atk` while holding `power`
> at or above 100. Issue #15 varied `power` instead, to 85, and the model as
> written says a power-85 skill delivers 85% of a power-100 skill. It does not.
> The defence subtraction happens *after* the power scaling, so the loss is
> `power_deficit x atk / 100` against a hit that has already had `def / 2`
> removed: against the Iron Brawler that is 45 damage falling to 34, a 24% loss
> from a 15% power cut, and against Dio 42 falling to 27, a **36% loss**. The
> multiplier the model implies is right only when defence is zero, and it gets
> worse as the target hardens. **When sizing a change to `power` rather than to
> `atk`, compute the hit against each specific target's defence; do not scale.**

> **Superseded for foe sizing by issue #16, which measured the model's own
> quantities ten times and found a better form.** The version above estimates a
> foe's output from speed shares of a battle length that is itself estimated. #16
> inverted it, because the quantity that is actually stable across fixtures is
> **party damage per party action**, measured at 87 to 110 across every reading
> in this file:
>
> ```
> foe actions/battle ~ (foe HP / party damage per party action)
>                    x (foe action rate / party combined action rate)
> ```
>
> where `action rate = spd / mean tempo cost`, weighted by the measured skill
> mix. The party's combined rate is **0.169**. Measured rates: Jotaro 0.091,
> Kakyoin 0.078, Blade Dancer 0.137, Flame Assassin 0.088, Hex Weaver 0.0833,
> Iron Brawler 0.058, Requiem Bell **0.0242**. This form back-checks to within
> ~13% on the Iron Brawler across six fixtures and it is the only version that
> predicted the Requiem Bell's 1.24 actions per battle in advance. **A skill's
> `tempo_cost` is as much a part of a foe's output as its speed is, and the
> earlier model has no term for it.**

> **One further correction from #16, on the focus-fire discount.** When
> estimating how much damage will land on **one** particular foe, this file had
> been multiplying the party's output by 0.6-0.65, taken from
> `FOCUS_FIRE_CHANCE = 55`. That discount is **too pessimistic when the low-HP
> foe stays the low-HP foe**, because every re-selection finds the same target
> and the redirection compounds in one direction instead of averaging out.
> `bell_race` recorded both models before the run and the reading chose between
> them: undiscounted 95.6 damage per action predicted death near tick 48 and
> won; the discounted ~64 predicted tick 52 and lost.

The two things it makes obvious, both of which the Change E prediction missed:

- **A slow foe is a cheap foe.** The Brawler's 72 speed buys it 20% of the
  actions in the fight, so its 73 damage per action becomes 285 per battle.
  Speed multiplies damage as directly as attack does.

  > **Sharpened by issue #16.** "A slow foe is a cheap foe" is true and it is not
  > about speed alone. The Requiem Bell has the lowest `spd` in the game at 40
  > *and* the highest `tempo_cost` at 2000, giving it an action rate of 0.0242
  > against the Blade Dancer's 0.137, a factor of 5.7 from two fields rather
  > than one. It took **1.24 actions per battle** against the Dancer's 5.03.
- **A foe's output is capped by its SP, not by the clock.** *(True until
  `7f72a4f`; withdrawn entirely by issue #14; see the amendment above. The
  clock is now the binding constraint.)*

---

## Baseline: 2026-07-28, commit `0fcfd86`

First measurement of the shipped `0.2.0` content. No changes yet.

| Matchup | Win rate | Band | Verdict |
| --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 85..100 | ok |
| `matchup.assassin_ambush` | 100% | 45..90 | out of band |
| `matchup.dio_boss` | 92% | 35..75 | out of band |

`matchup.dio_boss`, per battle:

| Combatant | Dealt | Taken | SP | Miss | Alive |
| --- | --- | --- | --- | --- | --- |
| Jotaro | 1241 | 423 | 72 | 6% | 75% |
| Josuke | 412 | 113 | 83 | 10% | 92% |
| Kakyoin | 290 | 1166 | 134 | 12% | 0% |
| Dio | 1564 | 1462 | 155 | 6% | 8% |
| Flame Assassin | 137 | 480 | 22 | 19% | 0% |

### What the baseline says

1. **The party is winning, not losing.** The first manual playthrough ended in a
   defeat, which made the content look brutally hard. Over 12 unattended battles
   the party wins 11. One playthrough was never evidence; this is the first
   number in the project that is.

2. **Kakyoin dies in every single battle** and absorbs 1166 of the roughly 1700
   damage the enemy side deals, 63% of it, on the lowest HP pool in the party.
   This is not a content accident. `ai::choose` focus-fires the enemy with the
   lowest current HP, so every hostile actor picks Kakyoin on turn one and keeps
   picking Kakyoin. A party member who is guaranteed to die is a rules problem,
   not a tuning problem, and no HP number fixes it.

3. **Flame Assassin is not a participant.** It deals 137 damage per battle in the
   boss fight and 318 in the ambush, dying in both. Its 480 HP is below
   Kakyoin's 520, so the party's own focus-fire rule deletes it before it acts
   more than a few times.

4. **Dio's SP economy is real, and it is exhausted.** 155 SP spent per battle
   against a pool of 160 plus his stand bonus. The manual playthrough showed him
   spending 22 SP total, which looked like proof that SP was decorative; that
   reading was wrong. The fight simply ended before he could spend it.

5. **Josuke is the reason the party survives.** He takes 113 damage per battle
   and spends 83 SP. At `skill.restore`'s 230 healing for 20 SP, that is roughly
   950 HP returned per battle, an entire extra party member, and more than half
   of what the enemy side deals.

   > **Superseded by issue #11, which measured it directly rather than inferring
   > it from SP.** The estimate above was arrived at by dividing SP spent by the
   > skill's cost, because nothing in the report could attribute a heal to a
   > healer. Measured: **1044 HP per battle** at twelve seeds, **1088** at three
   > hundred. The inference was sound in method and roughly 9% low. The original
   > figure stays on the record because the point of this file is what was
   > believed when a decision was taken: the `skill.restore` nerf in Change B
   > was argued against 950, not against 1088.

---

## Change A: Flame Assassin hp 480 -> 640

Commit `4f21d1f`.

**Motivation:** finding 3. The Assassin is priced as a threat and behaves as a
speed bump, because the party's focus-fire rule targets the lowest HP pool and
480 is below Kakyoin's 520.

**Prediction:** `matchup.assassin_ambush` drops out of 100%. `matchup.dio_boss`
drops by less.

**Result: the prediction was wrong in both directions.**

| Matchup | Before | After | Predicted |
| --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 100% | unchanged |
| `matchup.assassin_ambush` | 100% | **100%** | drop |
| `matchup.dio_boss` | 92% | **83%** | small drop |

### Why HP could never have fixed the ambush

Lifetime damage is DPS multiplied by lifetime, and adding HP only touches the
second factor. In the ambush the party out-damages the enemy side by roughly
2.3 to 1, so lengthening the fight lengthens it for both sides and leaves the
ratio untouched. To close a 2.8x shortfall with HP alone, the Assassin would
need roughly 1790 HP.

> **Issue #16 found the exception, and it is a narrow one.** HP is inert on a
> *damage dealer* for exactly the reason given above. It is the strongest
> available lever on a **support** enemy, because a debuffer's contribution is
> its uptime and uptime is HP. The Hex Weaver went 480 -> 560 -> 690 and the
> encounter moved 92% -> 88% -> 77%; the Blade Dancer went 340 -> 620 and it
> moved 95% -> 70%. **HP on a debuffer is an uptime knob, not a durability
> knob**, and the two behave nothing alike.

### The structural finding

Both sides focus-fire the lowest-HP target, so the side with more damage per turn
deletes the opposing roster one member at a time while the loser's output decays
with every death. No number in `data/*.json` fixes this. It is `ai::choose`.

---

## Change B: Restore heal power 230 -> 140

Commit `b13e8f9`.

**Prediction:** `matchup.dio_boss` lands between 60% and 78%.

**Result: no movement whatsoever.** 83% before, 83% after.

| Matchup | Before | After |
| --- | --- | --- |
| `matchup.thug_solo` | 100% | 100% |
| `matchup.assassin_ambush` | 100% | 100% |
| `matchup.dio_boss` | 83% | **83%** |

**Conclusion: healing magnitude is a third-order lever in this encounter, and
targeting is the first-order one.**

> **Revisited after issue #11.** This conclusion was drawn from a single
> unchanged win rate at twelve seeds, where the standard error is around 14
> points, so "no movement whatsoever" means only that the change did not move
> the number by more than the noise floor. Issue #11 measured what the skill
> actually does: 1088 HP per battle, offsetting 38% of everything the enemy side
> deals in the boss fight. A lever that large being invisible in the win rate is
> a statement about the encounter's shape, not about the lever. Whether 140 is
> the right potency is issue #24.

---

## Change C: weighted target selection in `ai::choose`

Commit `87c8220`. **This is a rules change, not a content change.**

**The change:** `FOCUS_FIRE_CHANCE = 55`. Every hostile action now commits to
the weakest enemy 55% of the time and picks uniformly random otherwise.

**Prediction:** `thug_solo` 100%; `assassin_ambush` 80-95%; `dio_boss` 70-88%.

**Result: one of three predictions correct. The boss fight went up, to 100%.**

| Matchup | Before | After | Predicted |
| --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 100% | 100%, correct |
| `matchup.assassin_ambush` | 100% | **100%** | 80-95%, wrong |
| `matchup.dio_boss` | 83% | **100%** | 70-88%, wrong, and above the range |

`matchup.dio_boss`, per battle, before -> after:

| Combatant | Dealt | Taken | SP | Alive |
| --- | --- | --- | --- | --- |
| Jotaro | 1284 -> 1304 | 547 -> **422** | 72 -> 72 | 42% -> **83%** |
| Josuke | 461 -> 446 | 273 -> 336 | 83 -> 83 | 83% -> 92% |
| Kakyoin | 295 -> **410** | 1053 -> **956** | 122 -> 144 | 0% -> **33%** |
| Dio | 1665 -> **1474** | 1400 -> **1520** | 177 -> 176 | 17% -> **0%** |
| Flame Assassin | 209 -> 215 | 640 -> 640 | 33 -> 26 | 16% -> 0% |

### The ambush is not reachable by any combatant stat

Enemy lifetime damage 353 + 13 = 366 against party pool 1140. The enemy side
needs roughly 3.1x its current output before the party is at risk.

> **Issue #16 records the design consequence of `FOCUS_FIRE_CHANCE` that this
> entry did not anticipate: it makes any non-damaging enemy self-defeating.** A
> pure support foe deals little damage, so it is the lowest-HP foe for most of
> the fight, so the party's own focus fire deletes it first, and the more
> valuable its debuff, the less of it the party ever sees. The Hex Weaver needed
> 690 HP, the largest foe pool outside Dio, purely to survive long enough to
> cast. The Requiem Bell inverted the problem deliberately by hitting hard
> enough to draw fire on purpose, and the inversion held: its `alive%` reads
> **7%**, so the party did aim at it. Filed as a separate issue.

---

## Change D: Dio atk 100 -> 130

Commit `b279cda`.

**Prediction:** 78-92%.

**Result: 50%. In band, dead centre, and 28 points below the bottom of the
predicted range.**

| Matchup | Before | After | Predicted | Band |
| --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 100% | 100% | 85..100 ok |
| `matchup.assassin_ambush` | 100% | 100% | 100% | 45..90 out of band |
| `matchup.dio_boss` | 100% | **50%** | 78-92% | 35..75 **ok** |

`matchup.dio_boss`, per battle, before -> after:

| Combatant | Dealt | Taken | SP | Alive |
| --- | --- | --- | --- | --- |
| Jotaro | 1304 -> 1258 | 422 -> **541** | 72 -> 72 | 83% -> **33%** |
| Josuke | 446 -> 425 | 336 -> **763** | 83 -> 83 | 92% -> **25%** |
| Kakyoin | 410 -> 389 | 956 -> 971 | 144 -> 142 | 33% -> 8% |
| Dio | 1474 -> **2023** | 1520 -> **1431** | 176 -> 179 | 0% -> **50%** |
| Flame Assassin | 215 -> 227 | 640 -> 640 | 26 -> 28 | 0% -> 0% |

### The sensitivity finding

The fight is a race, and a race resolves as a **step function around parity**,
not as a slope. At 69% of the party's pool the enemy loses every time; at 92%
it wins half.

> **Retracted.** This entry originally named 0.8 as the start of the responsive
> zone. That number was never measured. The sweep in
> [`BALANCE-CURVE.md`](BALANCE-CURVE.md) puts the bend between 0.65 and 0.74.

> **Retracted a second time, by issue #14.** The replacement claim above (a
> bend between 0.65 and 0.74) was itself read off five twelve-seed points. At
> 300 seeds there is no bend and no step function. The response is a smooth
> monotone decline from 96% to 12%, steepest where it passes 50%, with no flat
> region at either end of the measured range. "A race resolves as a step function
> around parity" is the wrong mental model; it resolves as an ordinary sigmoid,
> and every point on it is reachable by tuning.

> **Quantified by issue #16, and the slope is three times steeper than this file
> has been using.** The Hex Weaver produced a clean measurement of it: party
> damage per party action moved 89.8 -> 96.0, a rise of **6.9%**, and the win
> rate moved **ten points**, 77% -> 87%. That is **~1.45 points of win rate per
> 1% of party damage per action**, against the ~0.4 assumed in six consecutive
> #16 predictions and in the sizing arguments above. Two consequences, both
> retroactive. First, most of the "wrong direction" prediction misses in this
> file were the right direction with the wrong gain. Second, **the minimum
> defensible band width is about 25 points**, because a 1% error in a foe's
> effective output (which is inside what any of these models can resolve)
> moves the win rate by 1.45. Bands this file has called generous were closer to
> the floor than to the ceiling.

---

## Change E: the ambush's second foe becomes the Iron Brawler

Commits `2a9564d` (Stand), `3362d16` (combatant), `a6a906e` (roster).

**Sizing:** party throughput 940 over 13 turns = ~72 per turn; party HP 1140;
target enemy damage ~950 (ratio 0.83); Brawler designed as hp 620, atk 80,
spd 62, sp 80, carrying `stand.iron_hymn`.

**Prediction:** `assassin_ambush` 55-85%.

**Result: 100%. The encounter did not move a single point.**

| Matchup | Before | After | Predicted | Band |
| --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 100% | 100% | 85..100 ok |
| `matchup.assassin_ambush` | 100% | **100%** | 55-85% | 45..90 out of band |
| `matchup.dio_boss` | 50% | 50% | 50% | 35..75 ok |

Enemy lifetime damage 366 -> **617**, ratio **0.54**, for zero points of win rate.
The parity rule says a ratio far from 1.0 does not respond, and 0.54 is far.

---

## Change F: Iron Brawler atk 80 -> 105

Commit `99a4c94`.

**Arithmetic:** `concussive_slam` at effective 126 atk: hit = 144, action = 122,
battle = 468, enemy = 800, ratio = 0.70.

**Prediction: 70-90%, in band.**

**Result: 100%. The first named failure mode.**

| Matchup | Before | After | Predicted | Band |
| --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 100% | 100% | 85..100 ok |
| `matchup.assassin_ambush` | 100% | **100%** | 70-90% | 45..90 out of band |
| `matchup.dio_boss` | 50% | 50% | 50% | 35..75 ok |

Enemy lifetime damage 617 -> **736**, ratio **0.65**. The model works: predicted
116 damage per action, measured 116; predicted 428 per battle, measured 428.

### The encounter has a structural ceiling, and it is Jotaro

Jotaro deals 1031 of the party's 1350 damage (76%) and has survived 100% of
every battle in every run. Any enemy sized to threaten him deletes Kakyoin first.

Four options for the design decision; one was chosen:

1. Remove Jotaro from the encounter
2. Nerf `skill.rush_barrage` (risky: shared with boss fight at 50%)
3. Accept a boss-tier ambush enemy
4. Re-declare the band as 85..100

Option 5: **measure the curve first**. See Change G.

> **Strengthened by issue #14.** "Jotaro is the structural ceiling" was inferred
> here from one run. The re-sweep measures it directly across six enemy strengths:
> his survival tracks the encounter's win rate to within three points at every
> point on the curve (93/96, 78/81, 51/53, 33/34, 19/20, 12/12), while Kakyoin's
> sits far below it throughout (48, 28, 15, 8, 6, 2). The party essentially never
> wins without Jotaro and rarely loses with him. This is now the best-supported
> claim in either document.

> **Bounded by issue #15, which tested it the only way it can be tested: by
> taking Jotaro out.** `probe.chariot_duel` is `assassin_ambush` with Polnareff
> in Jotaro's place and reads **4%**, against the control's 53%. So the claim
> survives as a statement about *this* encounter. What #15 adds is that the
> tracking relationship does not generalise: in the four-person boss fight
> Jotaro's survival reads 62% against a 68% win rate, and Polnareff's 53% and
> Josuke's 59% are close behind it. A party of three with one carry produces a
> survival figure that tracks the win rate; a party of four does not, because no
> single member is load-bearing enough. **"Jotaro is the win condition" is a
> property of the two-person ambush, not a law of the game.**

> **Issue #16 adds three more two-person fixtures and the tracking holds in all
> three**, which is the strongest form of the bounded claim: Jotaro's `alive%` is
> 67% against a 70% win rate in `dancer_rush`, 76% against 77% in
> `weaver_gambit`, and 67% against 68% in `bell_race`. Three points, all within
> three points of the win rate, on encounters designed independently of the
> claim. **In a two-person party this relationship is now measured nine times and
> has never failed.**

---

## Change G: Iron Brawler atk 105 -> 135

Commit `e3d4a85`. **The first content change in this document that is a
measurement rather than a prediction.**

The curve (`tools/probe/`, one run, five points):

| Enemy `atk` | Foe output/battle | Ratio | Win rate |
| --- | --- | --- | --- |
| 105 (control) | 736 | 0.65 | 100% |
| **135** | **847** | **0.74** | **67%** |
| 165 | 925 | 0.81 | 67% |
| 195 | 993 | 0.87 | 42% |
| 225 | 1128 | 0.99 | 8% |

**No prediction recorded.** `probe.curve_a135` *is* the shipped encounter with
this stat; the expectation was equality, not a range.

**Result: equality, to the digit.**

| Matchup | Before | After | Band |
| --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 100% | 85..100 ok |
| `matchup.assassin_ambush` | 100% | **67%** | 45..90 **ok** |
| `matchup.dio_boss` | 50% | 50% | 35..75 ok |

`matchup.assassin_ambush`, per battle:

| Combatant | Dealt | Taken | SP | Miss | Alive |
| --- | --- | --- | --- | --- | --- |
| Jotaro | 1031 -> 985 | 238 -> **339** | 70 -> 70 | 4% -> 8% | 100% -> **67%** |
| Kakyoin | 319 -> 304 | 504 -> 514 | 86 -> 82 | 21% -> 20% | 17% -> 17% |
| Flame Assassin | 308 -> 324 | 640 -> 640 | 38 -> 41 | 9% -> 9% | 0% -> 0% |
| Iron Brawler | 428 -> **523** | 709 -> **648** | 57 -> 57 | 12% -> 12% | 0% -> **33%** |

Six changes were spent moving a ratio along the flat part of a curve nobody had
plotted. **Measure the response curve before sizing the first change, not after
the sixth.**

> **Revisited after issue #12, and the lesson is now larger than it was.** Each
> of the five curve points is a twelve-seed reading with roughly 14 points of
> standard error. The two middle points, 67% and 67%, and the neighbouring 42%,
> are not reliably distinguishable from one another. The curve's *shape* (flat
> at low ratio, collapsing near parity) survives, because the endpoints are 100%
> and 8% and no amount of sampling error bridges that. Its *resolution* does not.
> The six wasted changes were partly chasing a flat curve and partly chasing
> noise, and at the time there was no way to tell those two apart.

> **The plateau is retracted outright by issue #14.** The 67% at `atk` 135 and the
> 67% at `atk` 165 were not two independent points agreeing. At 300 seeds they
> read **53%** and **34%**, nineteen points apart, with about three points of
> error each. Two draws of 8/12 landing on the same value is the single most
> likely coincidence available to a twelve-seed instrument.
>
> This reaches a real decision. `atk` 135 was chosen over 165 partly *because*
> they measured the same win rate, so 135 could be taken as the near edge of a
> flat region that would absorb a later party buff rather than push the encounter
> off a cliff. **There is no flat region, and there is no cliff.** The choice of
> 135 survives on its other two grounds (effective `atk` stays under Dio's, and
> it leaves Kakyoin alive some of the time), but the plateau argument behind it is
> void, and the shipped encounter sits on the *steepest* part of the curve rather
> than a stable one. It must be re-measured after any change touching its four
> participants.
>
> The prior annotation also over-credited the shape. "Flat at low ratio" is not
> supported either: the new lowest rung, `atk` 75, reads 96% rather than 100%.
> What survives is only that the curve is monotone and spans the full range.

---

## Issue #8: `miss%` counted per action instead of per accuracy roll

Commits `2808a26` (`report.rs`), `387d02a` (`sim.rs`), `cec68f7` (CLI legend).
**A reporting fix, not a rules change: no win rate moved and every battle is
bit-identical.**

**What was wrong.** An `all_enemies` skill against two foes produced two accuracy
rolls and one action; `misses / actions` could exceed the real miss rate.
`CombatantStats` gained `attack_rolls`; `miss%` is now `misses / attack_rolls`.

| Combatant | Encounter | Released `0.3.0` | Corrected | Cause |
| --- | --- | --- | --- | --- |
| Kakyoin | `assassin_ambush` | **20%** | **11%** | Two rolls per `blade_volley` |
| Kakyoin | `dio_boss` | 9% | 9% | Same skill, rounding absorbs it |
| Everyone else | all | unchanged | unchanged | Single-target only |

**The released `0.3.0` report is wrong in that one column, and it stays on the
record** rather than being edited to match.

> **Issue #16 turned this column into a measurement instrument, using the rule
> this entry established.** Because `rolls` counts one accuracy check per target
> per attack, the count decomposes. `grave_toll` is an area attack used 232 times
> beside 140 uses of `strike`, and the Requiem Bell's `rolls` reads **578**. If
> every toll had found two party members that would be 232 x 2 + 140 = 604, so
> 578 means **206 tolls landed on two targets and 26 on one**: the party was
> already down to a single survivor for **11.2%** of the tolls. No other column
> in the report can count that. The corollary is that a **status-only** skill
> draws no roll at all, measured four times on the Hex Weaver at 295/295,
> 370/370, 524/524 and 594/594, and that is not a property of area skills but of
> skills with no damage effect.

---

## Issue #9: the AI scores utility, and SP acquires a price and a refill

Commits: `1602dc5` and `38b775a` (scoring), `6ab2c8c` (unit fix),
`d1c1741` / `cd947af` / `4a5f76f` (per-skill accounting), `bcc46cb` (SP priced),
`5fd20df` / `3825de8` / `1ba5ef2` (content), `1c5cda7` / `89f0edc` / `7f72a4f`
(SP recovery). **A rules change. Boundaries 2, 3 and 4 begin here.**

**What was wrong.** `ai::best_offensive` ranked by summed damage power. A skill
with no damage effect scored zero. Power was read per target, not per encounter.

**The unit.** Every effect priced in damage-equivalent points.

**Prediction scorecard.**

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | `thug_solo` stays at 100% | 100%, bit-identical | **correct** |
| 2 | `dio_boss` falls to 8-33% | 8% on first run | correct on the first run |
| 3 | `assassin_ambush` moves to 42-67% | 33% | **wrong** |
| 4 | `rage_focus` stays unused | unused; `guard_stance` too | correct as a floor, **wrong in scope** |

### The six runs, in order

| Commit | What changed | thug | ambush | boss |
| --- | --- | --- | --- | --- |
| `f485b5a` | pre-#9 baseline | 100% | 67% | 50% |
| `6ab2c8c` | scoring + unit fix | 100% | **33%** | **8%** |
| `4a5f76f` | per-skill accounting (reporting only) | 100% | 33% | 8% |
| `bcc46cb` | SP priced at its best other use | 100% | **58%** | **0%** |
| `1ba5ef2` | `emerald_splash`, Hierophant swap, volley 24 -> 40 SP | 100% | 50% | **0%** |
| `7f72a4f` | SP recovers 4/turn, volley **36** SP | 100% | **67%** | **42%** |

> **Read this table with issue #12 in hand.** Every cell is a twelve-battle
> reading. The ambush moving 33 -> 58 -> 50 -> 67 looks like a response curve and
> is largely inside one standard error end to end. The *boss* column is the
> trustworthy one: 50 -> 8 -> 0 -> 42 spans far more than noise, and the SP-regen
> row in particular moved a genuinely large distance. Findings 1 and 2 below rest
> on the boss column and on direct inspection of the code, not on the ambush
> column, so they stand.

### Finding 1: the choice function was never the binding constraint

Dio's SP pool of 200 was exhausted by turn twenty of a fifty-one-turn fight.
A choice function cannot allocate a budget that does not exist.

### Finding 2: SP never came back, in any battle, ever

No code path anywhere in `state.rs`, `battle.rs` or `resolve.rs` added SP to a
combatant. Every fight in the entire history of this project was fought on the
starting pool. `SP_REGEN_PER_TURN = 4`, applied in `end_turn`, is the fix.
Two tests pin the semantics. Measured effect in `matchup.dio_boss`, `sp/b`:

| Combatant | SP pool | Before (`1ba5ef2`) | After (`7f72a4f`) |
| --- | --- | --- | --- |
| Jotaro | 80 | 70 | **115** |
| Josuke | ~155 | 82 | **127** |
| Kakyoin | 145 | 112 | **121** |
| Dio | **200** | 191 | **252** |

Dio now spends more SP in one battle than he owns. So does Jotaro.

### Finding 3: repricing `blade_volley` to 40 SP deleted the skill

At 40 SP the volley loses to a free attack before the halt is even considered.
36 SP is the price at which it is chosen only when the halt is unaffordable and
only because the pool regenerates. A skill reachable for one specific reason is
fragile.

> **Issue #15 found the other end of this.** `blade_volley` at 36 SP was 3% of
> Dio's actions for two milestones and is **46%** of them once the party has four
> members, because `affected_count` prices an `all_enemies` skill per target. The
> skill was not fragile because 36 was a knife-edge price; it was fragile because
> its value depends on a number nobody thought of as a tuning input: how many
> people are standing opposite it.

> **Issue #16 found a third face of the same mechanism, and this one is a
> ceiling rather than a knife edge.** `AGGRESSIVE_SKILL_CHANCE = 65` is rolled
> **before** `best_action` is ever called, so an aggressive combatant uses its
> best skill on at most about 65% of its turns no matter how the pricing is
> arranged. Measured shares across #16: `flurry_cut` 66%, `wither_hex` 62%,
> `grave_toll` 62%. **Content built around a single signature action gets that
> action roughly two turns in three, and there is no per-skill override.** For
> the Requiem Bell, which takes 1.24 actions per battle, that means 0.77 tolls
> per battle and **38% of battles in which the bell never rings at all**. Filed
> as a separate issue; it is a design limit rather than a defect, but it is a
> limit no amount of tuning reaches past.

### The final measurement: commit `7f72a4f`

`matchup.thug_solo` **bit-identical** to the pre-#9 baseline. `matchup.dio_boss`
(5 won, 7 lost, turns 51 / 43 / 65):

| Combatant | dealt/b | taken/b | sp/b | rolls | miss% | alive% |
| --- | --- | --- | --- | --- | --- | --- |
| Jotaro | 1413 | 996 | 115 | 155 | 8% | 33% |
| Josuke | 379 | 895 | 127 | 88 | 7% | 42% |
| Kakyoin | 209 | 937 | 121 | 117 | 12% | 8% |
| Dio | 2486 | 1360 | 252 | 308 | 4% | 58% |
| Flame Assassin | 305 | 640 | 41 | 45 | 9% | 0% |

`matchup.assassin_ambush` (8 won, 4 lost, turns 19 / 14 / 24):

| Combatant | dealt/b | taken/b | sp/b | rolls | miss% | alive% |
| --- | --- | --- | --- | --- | --- | --- |
| Jotaro | 976 | 367 | 76 | 83 | 8% | 67% |
| Kakyoin | 295 | 516 | 73 | 76 | 7% | 8% |
| Flame Assassin | 330 | 631 | 42 | 47 | 9% | 17% |
| Iron Brawler | 547 | 639 | 65 | 53 | 13% | 33% |

### What this entry does not authorise

- **The bands are not re-declared here.** Re-declaring with evidence is issue #12.
- **The curve is void for the fifth time.** Re-sweep is issue #14.
- **"Zero unreachable skills" is not met.** Twelve skills, ten reachable, two not:
  `guard_stance` and `rage_focus`. Tracked as issue **#29**.

  > **Correction, filed with #29.** This line read "Issues #15 and #16" from the
  > day it was written until #29 was opened. It was wrong the whole time: #15 is
  > a third playable character and #16 is three more enemies, and neither body
  > mentions either skill. A search across every issue in the repository for
  > `guard_stance` or `rage_focus` returned nothing. Two skills were recorded as
  > tracked, in two places in this file, for two milestones, with no issue behind
  > either citation, and the claim was carried forward verbatim into `1eadf86`
  > without being checked. A cross-reference is a claim like any other and decays
  > the same way the probe roster did.

  > **Restated after issue #15.** Thirteen skills now, eleven reachable, the same
  > two not. #15 added `skill.riposte`, which is reachable and heavily used, and
  > it did **not** make `guard_stance` or `rage_focus` reachable: `ai.rs`
  > already carries tests pinning both as correctly declined at the potencies the
  > game ships. #29 is untouched.

  > **Restated again after issue #16. Sixteen skills, fourteen reachable, the
  > same two not.** `flurry_cut`, `wither_hex` and `grave_toll` are all reachable
  > and all heavily used, at 66%, 62% and 62% of their carriers' turns, which
  > is the `AGGRESSIVE_SKILL_CHANCE` ceiling rather than a pricing result. #29 is
  > still untouched, and it now has a ready answer: `ai.rs` carries
  > `bracing_is_declined_at_the_potency_the_game_ships` and
  > `an_attack_buff_worth_less_than_one_hit_is_declined`, so both skills are
  > declined correctly on their own numbers and the issue can be closed by
  > citation rather than by measurement.

---

## Issue #10: elemental resistances applied in damage resolution

Commits: `46a06df` (data schema), followed by state.rs (runtime field),
`f8f7592` (resolve pipeline), `a684c7c` (initial tables), `5644ee7` (validator
checks), `482be74` (battle fixture fix), `f6ba445` (sim fixture fix).
**A rules change. Boundary 5 at the top of this file begins here.**

**What was wrong.** The engine carried `element` on `Effect::Damage` and on every
`Event::Damaged` since `0.1.0`. `resolve::compute_damage` passed it through the
pipeline and then did nothing with it. Every hit landed as if the target had zero
resistance to everything.

**The schema.** `data.rs` gains:
- `type Resistances = HashMap<Element, i32>` with `MAX_RESISTANCE = 100` and
  `MIN_RESISTANCE = -100`
- `CombatantDef.resist: Resistances` with `resistance(element) -> i32`
- `#[serde(default)]` on `state::Combatant.resist` so existing save data loads
  without a field

**The formula.** `compute_damage` now calls `target.resistance(element)` after
the base-minus-defence step:

```
damage = max(damage * (100 - resist) / 100, 1)
```

Positive resist cuts damage, floored at 1: a 100% resistant element deals 1,
not 0, which prevents an accidental heal-on-hit. Negative resist amplifies.
Three unit tests cover the modifier, the immunity edge case, and element
isolation.

**The initial tables** in `data/combatants.json`:
- `pc.jotaro`: `{ "temporal": 50 }` (Star Platinum's time-stop affinity)
- `npc.dio`: `{ "temporal": 50, "psychic": 20 }` (The World's domain)
- `npc.flame_assassin`: `{ "fire": 75 }` (Magicians' Red fire immunity)
- `npc.iron_brawler`: `{ "physical": 25, "psychic": -25 }` (armour and
  psychic exposure)
- All others carry empty tables (intentional control: `thug_solo` must not move)

> **All three of issue #16's enemies carry no resistance table at all**, and that
> was a deliberate choice rather than an omission: three new encounters that each
> vary one axis of enemy design are only readable if the damage pipeline is held
> flat across them. The Iron Brawler is the constant foe in all three and does
> carry its table, which is why its eight measured `dealt/b` values are
> comparable to each other and to `assassin_ambush`.

**Schema defect, owned here.** Adding `resist` to `CombatantDef` broke every
struct literal that initialises it without sweeping all files. Both failures
(`battle.rs:359`, `sim.rs:310`) were inside `#[cfg(test)]`, so
`cargo run --bin balance` compiled and produced a full report while
`cargo clippy --all-targets` and `cargo test` could not build.

> **A second instance of the same defect surfaced in issue #14.** `#[serde(default)]`
> on `resist` means a roster file written before this change loads without error
> as an empty table. `tools/probe/combatants.probe.json` did exactly that for two
> milestones, silently, and would have produced a full and entirely wrong sweep.
> The field that made migration painless also made drift invisible. Any hand-
> maintained copy of `data/*.json` must be diffed against the original before it
> is trusted, and the probe README now says so.
>
> **The manual instruction above is superseded by issues #30 and #31.** "Diff it
> before you trust it" was the right diagnosis and the wrong remedy: it asked a
> human to remember something, every time, forever. `validate_data.py --mirror`
> now compares the seven `MIRROR_FIELDS` of every mirrored combatant against
> `data/` and exits non-zero on any difference, and CI runs it on every push. The
> guard was verified in both directions: green on the real files, and red on a
> one-point change to a single `hp` value. Diffing by hand is no longer the
> procedure; it is the fallback for a case the guard does not cover, and the
> known gap is that the mirror check protects only combatants that appear in the
> probe roster at all.
>
> **Issue #16 walked straight into that known gap and it cost nothing, this
> time.** None of the Blade Dancer, Hex Weaver or Requiem Bell appears in any
> probe fixture, so none of the three is mirrored and none is checked. The mirror
> run still reads `8 mirrored` with 10 warnings, exactly as before, which is
> correct behaviour and is also the shape of a silent gap: adding three
> combatants moved the guard's coverage from five of eight to **five of eleven**
> without producing a single line of output anywhere.

### The two runs, in order

| Commit | What changed | thug | ambush | boss |
| --- | --- | --- | --- | --- |
| `7f72a4f` | pre-#10 baseline (step 1 final) | 100% | 67% | 42% |
| `5644ee7` | resistance schema + tables + validator (gate broken) | 100% | 50% | 42% |
| `f6ba445` | fixture fixes (gate green) | 100% | 50% | 42% |

### Scorecard for the first run

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | `thug_solo` bit-identical | bit-identical in every column | correct |
| 2 | Validator 0 errors / 0 warnings | 0 errors, 0 warnings | correct |
| 3 | 67 tests pass | build broken (0 tests ran) | **wrong** |
| 4 | `balance_bounds` FAILED, bands break | all three in band | **wrong** |
| 5 | ambush rises from 67%, boss falls from 42% | ambush fell to 50%, boss held | **wrong** |

Two of five. The second run scored five of five, mechanically: the fixture fixes
touch no production code path.

### Finding 1: the ambush fell because the AI is resistance-blind

The Iron Brawler carries `physical: 25`, which cuts Jotaro's `rush_barrage` and
`strike` by 25%. It also carries `psychic: -25`, which amplifies Kakyoin's
psychic skills by 25%. The net was a **17-point drop**, 67% -> 50%.

That drop is not symmetric. Jotaro's physical barrage was blunted without any
compensating routing toward the Brawler's psychic vulnerability, because
`score_action` prices `Effect::Damage` from its `power` field without calling
`target.resistance(element)`. Filed as issue #22.

> **Amended by issue #12.** The 17-point drop was a twelve-seed reading and sits
> close to one standard error, so its *magnitude* is not established. The
> mechanism is, because it was found by reading `score_action` rather than by
> reading the win rate. The scorer genuinely does not consult resistance tables.
> What cannot be claimed from that run is that resistance-blindness costs the
> party seventeen points; only that it costs them something.

> **Issue #15 found the same blindness with a larger price tag.** #22 is about
> the scorer ignoring the target's resistance table. #33 is about the scorer
> ignoring the target's *defence*, which is not a table but the oldest number in
> the game. Both come from `score_action` pricing `Effect::Damage` from `power`
> alone, with no access to the thing it is about to hit. They should be fixed
> together or neither, because either fix alone changes every AI test's
> arithmetic and voids the curve.

> **Issue #16 names the third member of the family, and it is the one with no
> issue number until now.** #22 is resistance-blindness, #33 is
> defence-blindness, and both are about `score_action` not seeing its target.
> The third is that `score_action` **has no term for `tempo_cost` at all**, not
> a blindness to the target but to the actor's own cost. It priced
> `flurry_cut`'s 700 and `grave_toll`'s 2000 identically to `strike`'s 1000. The
> Requiem Bell is designed *entirely* around `tempo_cost`, so its whole design
> premise is invisible to the AI that plays it. This is the mirror image of #33:
> #33 is a skill chosen despite being worse than free, and this is a skill's
> single most important property never entering the comparison.

### Finding 2: `thug_solo` is the control, and it held

Street Thug carries no resistance table. No skill in `matchup.thug_solo` deals a
typed element that any combatant there resists. The report is **bit-identical**
to the pre-#10 run in every column, which is the strongest available evidence
that the resistance formula reached only combatants and elements it was supposed
to reach. Note that bit-identity is a far stronger signal than an unchanged win
rate, and it is not affected by sample size: two runs either produce the same
event stream or they do not.

### Finding 3: the boss win rate held at 42%, but every row moved

Dio deals `temporal` damage; Jotaro resists temporal at 50%. Jotaro's `dealt/b`
rose 1413 -> **1466** while Dio's fell 2486 -> **2392**.

The Flame Assassin's row changed by exactly one `dealt/b` point (305 -> 304)
despite carrying `fire: 75` and receiving no fire damage in this fight. This
anomaly was first noted in the #9 entry and is still undiagnosed.

---

## Issue #11: healing is attributed to the combatant that performed it

Commits: `a7bfadc` (`event.rs`), `c9d9b45` (`resolve.rs`), `ea74551`
(`battle.rs`), `d49ab4c` (`report.rs`), `883eddb` (`sim.rs`), `4b74979`
(`bin/balance.rs`), `e15b05a` (`battle_view.gd`). **A reporting change, not a
rules change. No comparability boundary.**

**What was wrong.** `Event::Healed` carried a target and no source, so no report
could say who did the healing. The party's dedicated healer appeared in every
published table as a row of zeroes in the only column that measured
contribution.

**The decision it forced.** Three sites emit `Healed`, and one of them has no
actor to name: regeneration ticks belong to a status, not to a combatant.
Filling `actor` with the carrier's own index would have produced a log claiming
a character healed itself through an action it never took, exactly the defect
`Event::StatusDamaged` was added in `0.1.0` to fix, with the sign flipped. So
`Healed` gained an actor and regeneration moved to a new `Event::StatusHealed`.

**Result: every pre-existing figure is bit-identical.** No RNG is drawn by adding
a field to an event, so the pass condition was that nothing moves, and nothing
did: `dealt/b`, `taken/b`, `sp/b`, `rolls`, `miss%` and `alive%` reproduce digit
for digit across all fifteen combatant rows, and every `actions by skill` line is
identical.

### Scorecard

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | 72 tests (59 lib + 5 bin + 5 bounds + 3 det.) | exactly 72 | correct |
| 2 | Every existing figure unchanged | unchanged, digit for digit | correct |
| 3 | Josuke's `heal/b` non-zero | 1044 | correct |
| 4 | Dio's `heal/b` non-zero via `blood_drain` | 183 | correct |
| 5 | No new inert warning | none | correct |

**An earlier prediction, made before the code and superseded before the run, is
recorded here because only recording the corrected one would be dishonest:** it
stated that `heal/b` would read **0 for every combatant**, on the reasoning that
"the shipped roster has no reachable healing skill and `blood_drain` is not in
any current matchup". Both halves were false. `skill.restore` is 39% of Josuke's
boss turns and `blood_drain` is used in both the ambush and the boss fight. It
was corrected by reading `data/skills.json` rather than by running anything.

### What the column showed on its first run

1. **Josuke restores 1044 HP per battle while dealing 358.** Against roughly 2740
   HP of incoming damage per battle, the healer undoes 38% of everything the
   enemy side does. It looked like the party's weakest member and was second only
   to Jotaro in contribution.
2. **Dio self-heals 183 per battle** through `blood_drain`, around 12% of its
   effective durability, on a boss whose printed pool is 1520.
3. **The Iron Brawler heals 6 per battle**, from three uses in a whole batch.
   Recorded precisely because it is negligible: a column that only ever printed
   large numbers would be a column nobody checked.
4. **The `0.3.0` estimate was sound and 9% low.** See the annotation on baseline
   finding 5.

### Also fixed

`MatchupReport::inert_combatants` tested `damage_dealt == 0`, which would have
accused a dedicated healer of sitting out a fight it was carrying. It now
requires zero damage **and** zero healing.

> **Issue #16 found the gap this guard still leaves, and had to design around
> it.** The guard asks whether a combatant did *something* measurable. It cannot
> ask whether that something mattered. A pure debuffer deals no damage and heals
> nobody, so `no_combatant_sits_out_the_whole_batch` would have failed the Hex
> Weaver as inert while it was quietly cutting Jotaro's hits by 31%. The fix in
> the content was to give it `skill.strike`, which it uses on 38% of its turns,
> so the guard is satisfied by the one thing the character is *not* for. **No
> column in this report can attribute a mitigation, and the guard that exists to
> catch a do-nothing combatant is satisfied by a token attack.** Filed as a
> separate issue.

---

## Issue #12: the seed list widens, and the instrument turns out to have been misread

Commits `08a40c4` (12 -> 24 seeds) and `1f5aaed` (24 -> 300 seeds). **Data only.
No code, no rules, no content. No comparability boundary**; see the note at the
top of this file on why a wider sample is not a boundary.

This entry is the most consequential in the file, and not for the reason the
issue anticipated. The issue expected to re-declare bands against changed rules.
What actually happened is that the project discovered it had been misreading its
own instrument since the harness was built.

### The error

Every document here (this file, `ROADMAP.md`, half a dozen commit messages)
has described twelve seeds as "resolving to 8.3 percentage points". That is
**granularity**: 1/12, the distance between two adjacent possible readings. It is
not the measurement error, and the two were used interchangeably.

The sampling error of a proportion is `sqrt(p(1-p)/n)`:

| Seeds | Standard error at p~0.5 | 95% interval width |
| --- | --- | --- |
| 12 | **+/-14.4 points** | +/-28 |
| 24 | +/-10.2 | +/-20 |
| 300 | **+/-2.9** | +/-5.7 |

So the true uncertainty at twelve seeds was roughly **three times** the figure
this file kept quoting. Every entry above that argues about a ten- or
fifteen-point movement is arguing inside the noise floor.

### The two runs

| Seeds | thug | ambush | boss | Gate |
| --- | --- | --- | --- | --- |
| 12 (`f6ba445`) | 100% | 50% | 42% | green |
| **24** (`08a40c4`) | 100% | **42%** | **29%** | **RED, two out of band** |
| **300** (`1f5aaed`) | 100% | **53%** | **47%** | green |

### The mistake I made in between, recorded because it is the whole lesson

The 24-seed run put two encounters out of band. Because the twelve original seeds
were kept as a subset, the twelve added ones could be isolated: they gave the
ambush 4 wins from 12 and the boss 2 from 12. I concluded from this that **the
original twelve seeds had been a lucky sample** and that every band in the
project had been fitted against an optimistic instrument.

That conclusion was wrong, and it was wrong by exactly the error it was
diagnosing. At 300 seeds the ambush reads 53% and the boss 47%, both *above* the
twelve-seed readings of 50% and 42%. The twelve added seeds were an unlucky
sample, not the original twelve a lucky one. I over-read a difference that was
comfortably inside one standard error, in the middle of writing an argument about
over-reading differences inside one standard error.

**The practical consequence, had the harness been trusted at 24 seeds:** the next
commit would have been a content commit buffing the party to rescue a boss fight
reading 29%. The boss fight was never at 29%. That buff would have shipped, and
the 300-seed run would then have shown a party that was far too strong.

### Scorecard: run 1, 24 seeds

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | `thug_solo` 100%, unchanged | 100% | correct |
| 2 | ambush 45-58% | 42% | **wrong** |
| 3 | boss 38-50% | 29% | **wrong** |
| 4 | Gate green but uncomfortable | red, two encounters | **wrong** |
| 5 | Ambush likelier of the two to fail | both failed; boss failed by more | **wrong** |

### Scorecard: run 2, 300 seeds

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | `thug_solo` 100% | 100% | correct |
| 2 | ambush 38-46%, **out of band** | 53%, in band | **wrong** |
| 3 | boss 25-33%, **out of band** | 47%, in band | **wrong** |
| 4 | Gate stays red | green | **wrong** |

One of four, and the one correct prediction was that a guaranteed win would
remain a guaranteed win. Both scorecards are bad in the same direction: I twice
projected the most recent reading forward as though it were the true value, which
is the specific error a confidence interval exists to prevent.

### The bands are correct, and nothing else changes

Issue #12 was written expecting to re-declare bands and warning that widening a
band because CI is red "converts the gate into decoration". The measured answer
is that **no band needs to move**. All three encounters sit inside the bands
declared before any of the M3 rules changes, and now the intervals sit inside
them too. The bands were a statement of design intent, and the content meets the
intent.

This is a much better outcome than a band adjustment would have been, and it was
only reachable by refusing to touch content while the instrument was still too
coarse to justify touching it.

### Why 300, and why a contiguous range

300 seeds puts the 95% interval at about +/-5.7 points, finer than any distance
this project has argued over. The cost is nothing: `balance_bounds` runs 900
battles in **0.36 seconds**. Three releases of content decisions were taken on
+/-14 points of noise when removing that noise cost a third of a second and one
edit to a JSON array.

Seeds are now the contiguous range `1..=300`. SplitMix64 places the seed directly
into state and passes it through a Murmur3-style finalizer, so sequential seeds
produce decorrelated streams; a scattered list buys no independence and only makes
the set harder to audit. All twelve original Fibonacci seeds are <= 233, so this
run remains a superset of every figure measured before it.

> **The cost of the array itself is now six times what it was.** Each shipped
> matchup carries its own literal 300-entry seed list, about 6031 bytes, and
> issue #16 took the count from three to **six**, plus seven probe fixtures.
> Roughly 78 KB of `data/` is now a contiguous integer sequence written out by
> hand, repeated thirteen times. A `seed_count` / `seed_base` declaration would
> express the same thing in two fields. Filed; it overlaps issue #31.

### `matchup.thug_solo`: 300 battles, 300 won, turns 3 / 1 / 7

| Combatant | dealt/b | taken/b | heal/b | sp/b | rolls | miss% | alive% |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Jotaro | 300 | 15 | 0 | 24 | 656 | 10% | 100% |
| Street Thug | 15 | 300 | 0 | 0 | 260 | 5% | 0% |

Actions: Jotaro `rush_barrage 412 (63%), strike 244 (37%)`; Street Thug
`strike 260 (100%)`.

The control row is instructive about small samples in a different way. At twelve
seeds the Street Thug's `miss%` read **0%** over ten rolls; over 260 rolls it
reads **5%**. Nothing changed but the number of observations. The same is true of
Jotaro's 4% -> 10% and of the longest battle, 4 turns -> 7.

### `matchup.assassin_ambush`: 300 battles, 158 won, 142 lost, turns 21 / 13 / 32

| Combatant | dealt/b | taken/b | heal/b | sp/b | rolls | miss% | alive% |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Jotaro | 900 | 487 | 0 | 81 | 2232 | 8% | 51% |
| Kakyoin | 344 | 497 | 0 | 78 | 2018 | 10% | 15% |
| Flame Assassin | 344 | 611 | 0 | 43 | 1290 | 8% | 16% |
| Iron Brawler | 631 | 632 | 6 | 67 | 1514 | 11% | 42% |

Actions: Jotaro `rush_barrage 1356 (61%), strike 876 (39%)`; Kakyoin
`emerald_splash 843 (72%), emerald_snare 326 (28%), strike 6 (1%)`; Assassin
`sun_flare 823 (64%), strike 467 (36%)`; Brawler `concussive_slam 899 (59%),
strike 574 (38%), blood_drain 41 (3%)`.

The Iron Brawler's `miss%` was recorded in the #10 entry as **16%**, "the highest
recorded for any combatant", from 61 rolls. Over 1514 rolls it is **11%**, in
line with everyone else. That superlative was noise and is retracted here.

Kakyoin uses `strike` six times in 300 battles, 1% of its turns, invisible at
twelve seeds. Rare branches only appear when the sample is large enough to
contain them.

### `matchup.dio_boss`: 300 battles, 141 won, 159 lost, turns 54 / 28 / 84

| Combatant | dealt/b | taken/b | heal/b | sp/b | rolls | miss% | alive% |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Jotaro | 1489 | 773 | 0 | 114 | 4028 | 7% | 44% |
| Josuke | 373 | 930 | **1088** | 123 | 2014 | 7% | 34% |
| Kakyoin | 231 | 985 | 0 | 131 | 3321 | 9% | 15% |
| Dio | 2304 | 1453 | **162** | 249 | 7765 | 4% | 53% |
| Flame Assassin | 369 | 639 | 0 | 46 | 1393 | 9% | 1% |

Actions: Jotaro `strike 2119 (53%), rush_barrage 1909 (47%)`; Josuke
`strike 1492 (45%), restore 1273 (39%), concussive_slam 522 (16%)`; Kakyoin
`emerald_snare 1394 (56%), emerald_splash 847 (34%), strike 233 (9%)`; Dio
`strike 2698 (53%), tempo_halt 1188 (23%), blood_drain 745 (15%),
concussive_slam 341 (7%), blade_volley 139 (3%)`; Assassin `sun_flare 874 (63%),
strike 519 (37%)`.

Three things worth noting:

1. **Josuke's survival was badly understated.** 17% at twelve seeds, **34%** at
   three hundred. The healer is twice as durable as the report claimed, which
   matters because "the healer dies early" was an assumption behind more than one
   tuning argument.
2. **Josuke's healing is confirmed at 1088/battle**, close to the 1044 measured at
   twelve seeds. Per-battle averages converge much faster than win rates, because
   each battle contributes hundreds of observations rather than one.
3. **The Flame Assassin survives 1% of boss battles.** At twelve and twenty-four
   seeds it read 0%, which invited the conclusion that it never survives. It
   does, about three times in three hundred.

### What this entry does not authorise

- **No content change.** The bands hold and the intervals hold. Any content edit
  now needs its own justification, not this run's.
- **The curve is still void.** [`BALANCE-CURVE.md`](BALANCE-CURVE.md) was swept
  at twelve seeds under pre-`0.4.0` rules; it is now invalid on both counts.
  Re-sweep is issue #14, and it must be swept at 300. *(Done; see below.)*
- **The historical entries are not rewritten.** Their annotations mark what is
  now known to be inside the noise. A retracted measurement is evidence too.

---

## Issue #14: the response curve is re-swept, and the plateau it published never existed

Commits `60667aa` (probe roster repaired and widened to 300 seeds) and `9c8a88f`
(`BALANCE-CURVE.md` rewritten). **Instrumentation only. No code, no rules, no
content, no comparability boundary**: nothing under `tools/probe/` is reachable
from the game, the validator or the CI gate.

Six probes, 1800 battles, `atk` 75 to 225. Full write-up and the pricing tool are
in [`BALANCE-CURVE.md`](BALANCE-CURVE.md); this entry records what it changes
about the rest of this file.

### The instrument had drifted, silently, and would have produced a wrong sweep

Before anything could be measured, `tools/probe/combatants.probe.json` had to be
repaired. Three faults, of which the first is the serious one:

1. **Not one combatant in it carried a `resist` table.** The file predates issue
   #10, and `resist` is `#[serde(default)]`, so it loaded without complaint as
   empty. The Iron Brawler clones were taking full physical damage from Jotaro
   where the shipped one takes 25% less, and ordinary psychic damage from Kakyoin
   where the shipped one takes 25% more.
2. **The control had moved and nobody had moved it.** Change G shipped `atk`
   105 -> 135 two milestones ago, so `probe.curve_a105` had quietly stopped being
   the shipped creature. The control is now `probe.curve_a135`.
3. **The seed lists were still the twelve Fibonacci seeds.**

Issue #14 asked for the gap between control and shipped encounter and called that
gap the measurement of what the rules changes did. Run uncorrected, the gap would
have mixed six rules changes with one missing resistance table, and there would
have been no way to separate them afterwards. This is the same failure the
"change one number" rule at the top of this file exists to prevent, arriving
through a file nobody thought of as content.

### The control

`probe.curve_a135` reproduced the shipped `matchup.assassin_ambush` in **every
digit**: 158 won, 142 lost, turns 21/13/32, all four combatant rows, and every
skill-use count down to Kakyoin's six uses of `strike`. Two different roster
files describing the same combatants produce the same 300-battle event stream.

### The curve

| Probe | `atk` | Win rate | 95% interval | Jotaro alive | Turns |
| --- | --- | --- | --- | --- | --- |
| `a075` | 75 | **96%** | 94..98 | 93% | 22 |
| `a105` | 105 | **81%** | 77..85 | 78% | 21 |
| `a135` | 135 | **53%** | 47..59 | 51% | 21 |
| `a165` | 165 | **34%** | 29..39 | 33% | 19 |
| `a195` | 195 | **20%** | 16..25 | 19% | 17 |
| `a225` | 225 | **12%** | 8..16 | 12% | 16 |

Monotone throughout. No plateau, no cliff, and no flat region at either end of
the measured range.

### Scorecard

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | `a075` 95-100% | 96% | correct |
| 2 | `a105` 72-85% | 81% | correct |
| 3 | `a135` exactly 53%, every digit | exactly that | correct (arithmetic, not a forecast) |
| 4 | `a165` 30-42% | 34% | correct |
| 5 | `a195` 15-27% | 20% | correct |
| 6 | `a225` 3-12% | 12% | correct, on the boundary |
| 7 | The 67% plateau does not reappear | it did not | correct |
| 8 | The bend moves to a lower `atk` | steepest segment is still 105-135 | **wrong** |
| 9 | The control matches bit for bit | it did | correct |

Eight of nine, the best run this project has recorded, and three things keep that
honest: row 3 is arithmetic, the ranges were 10-13 points wide against an
instrument with 3 points of error, and row 6 landed on its boundary. The one miss
is informative: the curve moved **down** without moving **sideways**. Six rules
changes lowered the whole response without relocating the point of maximum
sensitivity.

### What this retracts

- **The 67% plateau.** See the annotation on Change G. Two draws of 8/12 landing
  on the same value.
- **"A race resolves as a step function around parity."** See the second
  retraction on Change D. It resolves as an ordinary sigmoid.
- **The SP ceiling as the explanation for the throughput model's error.** See the
  amendment in the model section. The binding constraint is battle length.

### What it could not deliver, and why that is the finding

Issue #14's second acceptance criterion says the gap between the old control row
and the new one **is** the measurement of what the rules changes did. It is not.
Put 95% intervals on the five old twelve-seed points and compare:

| `atk` | Old | Old 95% interval | New | Contradicted? |
| --- | --- | --- | --- | --- |
| 105 | 100% | 76..100 | 81% | no |
| 135 | 67% | 39..94 | 53% | no |
| 165 | 67% | 39..94 | 34% | **yes** |
| 195 | 42% | 15..72 | 20% | no |
| 225 | 8% | 0..36 | 12% | no |

**Four of five old points cannot disagree with anything.** Their intervals are
wide enough to contain the new values, so the differences are equally consistent
with "the rules changed the curve" and with "the old instrument could not see".
Differencing the tables would yield five numbers of which four are noise, with no
way to identify which four. The old table is therefore **retracted, not
differenced**, and what six rules changes did to this curve is not recoverable
from the record.

That is the same conclusion issue #12 reached from the opposite direction. A
measurement taken with an instrument too coarse is not a cheap version of the
real thing; it is an absence of information shaped like a number, and it cannot
be rescued later by measuring properly, because there is nothing to compare
against.

### What it establishes

1. **Jotaro is the win condition, and this is now the best-supported claim in the
   project.** His survival tracks the win rate to within three points at all six
   points on the curve. Kakyoin's sits far below it throughout. See the
   annotation on Change F. *(Bounded by issue #15: this holds for the two-person
   ambush and does not generalise to a four-person party. Extended by issue #16:
   it holds in three further two-person fixtures, nine measurements in all.)*
2. **Per-turn output is linear in `atk`; only per-battle output saturates.**
   `0.22 x atk` holds to within 4% across a threefold range. The saturation
   visible in per-battle figures is battle-length compression, 22 turns down to
   16.
3. **The shipped ambush sits on the steepest part of the curve**, about 0.8 win
   rate points per point of enemy `atk`. It is tunable and it is not stable.
4. **The one-sided ratio axis is unusable above 0.9.** `Foe out / party HP` moves
   0.92 -> 0.97 while the win rate falls 34% -> 12%, because per-battle output is
   depressed by the very short battles a strong enemy causes. The replacement is
   the exchange ratio, `(foe out / party HP) / (party out / foe HP)`, which
   crosses 1.0 exactly where the win rate crosses 50%.

   > **Issue #16 used the replacement axis ten times and measured where it fails.**
   > It is calibrated to about two points between 0.43 and 0.92, and it
   > **over-calls the win rate below `a075`'s 0.61 by 3-4 points and by a full 8
   > points at 0.716**. It is also **near-degenerate in any fixture the party
   > usually wins**, because party `out/b` is then pinned to the foe HP pool by
   > definition (1179 against 1180, 1256 against 1260, 1368 against 1390), so
   > the denominator carries almost no information and the axis reduces to foe
   > output over party HP. Two of the ten readings were wrongly sized by trusting it
   > past that point. The formula is also easy to misread and was misread here for
   > three consecutive commits: it is `(foe out/b / party HP pool) / (party out/b
   > / foe HP pool)`, **not** foe output divided by party output.

### An unexplained trend, filed rather than guessed at

Kakyoin abandons `emerald_snare` as the enemy gets stronger: 35%, 32%, 28%, 21%,
19%, 14% of his turns across the six rows. Six points, monotone, 1800 battles:
not noise. It is not merely shorter battles either: his turns per battle fall by
a factor of 1.8 while his snare uses fall by 4.4.

The probe's `spd` is 62 on every row and only `atk` differs, so the thing
`spd_down` counters has not changed at all. The mechanism is somewhere in
`ai.rs`. **Filed as issue #27 rather than explained here**, with the condition
that the explanation and any fix must not share a commit; the curve above was
measured with the current behaviour, and if that behaviour is a defect then part
of this curve is measuring the defect.

> **Issue #15 supplies a candidate mechanism, and it is not in `ai.rs`.** #33
> establishes that `emerald_snare` at power 75 against Kakyoin's atk 78 already
> deals less than his free `strike`, and that the deficit **widens with the
> target's defence**. The probes vary `atk` and hold `def` at 48, so that cannot
> be the whole story here, but the same skill's share of Kakyoin's turns also
> moves from 28% in the ambush to 70% against Dio, whose defence is more than
> twice as high. Any explanation of #27 must account for both directions, and
> #33 is the more likely root than anything in the scorer's `atk` handling.

> **Issue #16 adds three more points and they do not settle it either.** Against
> the Blade Dancer (def 38) the snare is 40% of Kakyoin's turns, against the Hex
> Weaver (def 55) 32%, against the Requiem Bell (def 60) 35%. The Iron Brawler at
> def 48 is present in all three. Three foes spanning 22 points of defence and
> the share moves eight points non-monotonically, so whatever drives #27, a
> single foe's defence is not it in a two-foe fight where the AI also chooses its
> target. #27 remains open and unexplained.

### What this entry does not authorise

- **No content change.** Nothing in `data/` moved and nothing needs to.
- **The curve is valid only for the current rules.** It is now correct on both
  counts that invalidated it (swept at 300 seeds, under `0.4.0` rules), but
  issues #15, #16, #17, #22, #27 and #29 all touch rules or the roster, and any
  of them voids it again.

  > **Issue #16 did not void it, and that is worth recording because the line
  > above expected it to.** All six probe rows reproduce their recorded values
  > exactly. None of the three new enemies appears in any probe fixture and none
  > of the four curve participants changed, so the curve survives a milestone
  > step that was listed in advance as likely to invalidate it. **What voids a
  > curve is touching its participants, not adding content beside it.**
- **The probe roster is not self-maintaining.** Diff it against
  `data/combatants.json` before every sweep.

  > **Superseded by issues #30 and #31.** `validate_data.py --mirror data` now
  > enforces this and CI runs it on every push, so the roster *is* self-
  > maintaining for every combatant that appears in it. Issue #15 is the first
  > entry to benefit: `pc.polnareff` was added to both files in one commit and
  > the guard proves them byte-identical. The residual risk is narrower than the
  > line above suggests but it is not zero: a combatant absent from the probe
  > roster entirely is not mirrored and not checked.

---

## Issue #15: a fourth playable character, and a paid skill that was worse than the free one

Commits `3d59744` (content, measured red) and `07af985a` (reprice and relocate).
**A content change. Comparability boundary 6 begins here, and it is the first
boundary in this file that comes from content rather than from rules.**

### What shipped

Four additions to `data/`, nothing in `src/`:

- `skill.riposte`: 14 SP, one enemy, 90% accuracy, power **110** physical,
  plus `atk_down` 35 potency / 3 turns / 75% chance.
- `stand.silver_chariot`: `{ atk 16, def 14, spd 26, will 18 }`, one skill.
  The single-skill Stand has precedent in `stand.iron_hymn`.
- `pc.polnareff`: 570 / 100 / 78 / 66 / 74 / 80, `support` profile, effective
  **atk 94, def 80, spd 100, will 98** after the Stand bonus. Speed sits
  deliberately under Jotaro's 102 so the party's action order is unchanged.
- `pc.polnareff` joins `matchup.dio_boss`.

### The design was decided by reading the engine, not by guessing at it

The character was conceived as a debuffer, on the assumption that debuffs would
need engine support. Reading `ai.rs` and `state.rs` first proved otherwise:
`AtkDown`, `DefDown`, `SpdUp` and `Regen` are all implemented, priced by
`status_points` and validated. They simply had no shipped skill using them. **No
`src/` change was needed, and one was very nearly written.**

The same read killed the original concept. An ally-facing buff is **unreachable
by construction**: `is_candidate` admits only `OneEnemy | AllEnemies | SelfOnly`,
so a `one_ally` buff can never be selected for an action slot no matter how it is
priced. That is the #29 defect exactly, and it would have shipped a dead skill
into a milestone whose acceptance criteria include reducing the count of dead
skills. It was caught by reading a function, not by running anything.

> **Issue #16 kept this practice and it paid for itself twice, then failed once
> in a way that named its own limit.** It paid when a pure debuffer was checked
> against `MatchupReport::inert_combatants` before being written, and again when
> `tick_statuses` was read rather than assumed, establishing that duration is
> counted in the *bearer's* own turns. It failed when the Requiem Bell's tempo
> arithmetic was done against `battle.rs` and `state.rs` correctly and the
> **`aggressive` profile's 65% roll in `ai.rs` was left out of the picture
> entirely**. Reading the engine is necessary and it is not a single act:
> **tempo, damage and duration are properties of the engine, but whether a skill
> is used at all is a property of `ai.rs`, and the two must be read together.**

### The two runs

| Commit | `riposte` power | `chariot_duel` lives in | thug | ambush | boss | Gate |
| --- | --- | --- | --- | --- | --- | --- |
| `4588c33` | n/a | n/a | 100% | 53% | **47%** | green |
| `3d59744` | **85** | `data/matchups.json` | 100% | 53% | **56%** | **RED** |
| `07af985a` | **110** | `tools/probe/` | 100% | 53% | **68%** | green |

`thug_solo` and `assassin_ambush` reproduce bit for bit across both runs.
Polnareff is in neither, so they are the control, and they are the evidence that
boundary 6 applies to the boss fight alone.

### Run 1 scorecard: one of four

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | `chariot_duel` lands 25-40% | **0%**, 300 losses from 300 | **wrong** |
| 2 | `dio_boss` rises from 47% | 56% | correct |
| 3 | `dio_boss` may breach the 75 ceiling | 56% | **wrong** |
| 4 | Jotaro's survival keeps tracking the win rate | 48% against 56% | **wrong** |

Prediction 1 is the worst single miss in this file. A 25-40% range against a
measured 0% is not a near-miss; it is a claim about the encounter's shape that
was wrong in kind. **The error was treating a defensive rider as compensation for
a 40% loss of party damage output.** Polnareff replacing Jotaro drops party
throughput from 1244 per battle to 744 against 1340 HP of foes, and no amount of
mitigation closes that in an attrition race. A debuff slows the loss; it does not
win the race.

### Run 2 scorecard: three of three

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | `dio_boss` rises to 60-70 | 68% | correct |
| 2 | `probe.chariot_duel` off zero, under 25% | 4% | correct |
| 3 | Mirror green at 8, warnings stay at 10 | 8 mirrored, 7 band + 3 unencountered | correct |

A fourth was recorded ("may breach the 75 ceiling, and if it does the fix is
Polnareff's `atk` or `riposte`'s SP cost, never the band") and is **not scored**,
because "may" is not falsifiable. It is kept on the record as a pre-committed
remedy rather than as a forecast.

Prediction 1 landed and its reasoning did not. It argued Polnareff's output would
roughly double, from the arithmetic that his hit on Dio goes from 27 to 51.
Measured, his `dealt/b` went 321 -> **483**, half the predicted increase, because
the fight also shortened from 54 turns to 49 and he therefore acted less. **A
right answer from wrong reasoning is a failure that happens to score as a
success**, and it is recorded that way here.

### `matchup.dio_boss`: 300 battles, 203 won, 97 lost, turns 49 / 30 / 74

| Combatant | dealt/b | taken/b | heal/b | sp/b | rolls | miss% | alive% |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Jotaro | 1186 | 688 | 0 | 98 | 3040 | 9% | 62% |
| Josuke | 231 | 741 | **1091** | 112 | 1213 | 8% | 59% |
| Kakyoin | **177** | 822 | 0 | **137** | 3173 | 10% | 45% |
| Polnareff | 483 | 740 | 0 | 125 | 2984 | 10% | 53% |
| Dio | 2833 | 1436 | 34 | 205 | 7757 | 11% | 32% |
| Flame Assassin | 150 | 640 | 0 | 23 | 694 | 8% | 0% |

Actions: Jotaro `rush_barrage 1637 (54%), strike 1403 (46%)`; Josuke
`restore 1276 (51%), strike 838 (34%), concussive_slam 375 (15%)`; Kakyoin
`emerald_snare 1740 (70%), emerald_splash 692 (28%), strike 49 (2%)`; Polnareff
`riposte 2690 (90%), strike 294 (10%)`; Dio `blade_volley 1464 (46%),
strike 1349 (42%), blood_drain 205 (6%), concussive_slam 97 (3%),
tempo_halt 95 (3%)`; Assassin `sun_flare 435 (63%), strike 259 (37%)`.

### Finding 1: the shipped skill was strictly worse than the free attack it displaced

This is the reason run 1 failed, and it is the most transferable thing in the
entry. Damage is `max(power * atk / 100 - def / 2, 1)`. The defence toll is
subtracted **after** the power scaling, so at Polnareff's effective atk 94:

| Target | `riposte` at power 85 | free `strike` at power 100 |
| --- | --- | --- |
| Iron Brawler (def 66, physical 25) | 79 - 33 = 46 -> **34** | 94 - 33 = 61 -> **45** |
| Flame Assassin (def 60) | **49** | **64** |
| Dio (def 104) | **27** | **42** |

A 15% cut in power produced a 24% cut in damage against the Brawler and a **36%**
cut against Dio. The skill cost 14 SP to deal less damage than the free option,
at worse accuracy, and the gap widened against exactly the targets it was
designed for.

**The AI chose it on 99% of Polnareff's turns anyway.** `status_points` prices
`AtkDown` at `baseline * potency / 100 * duration`, roughly 98 power-units for a
35/3 debuff, and an 11-to-15 point damage deficit disappears inside that. The
scorer was not malfunctioning; it cannot see the defence toll, because
`score_action` never receives the target. Power 110 is the minimum that puts the
paid skill above the free one against every current target.

**The defect is in shipped content too, and predates this branch.**
`skill.emerald_snare` is power 75 against Kakyoin's effective atk 78. Against Dio
it delivers **4 damage** where his free `strike` delivers 26, and he spends 15 SP
on it for 70% of his turns, which is why his `dealt/b` in the table above is 177
against 344 in the ambush, on nearly double the SP. **Filed as #33 and
deliberately not fixed here**, because raising `emerald_snare` moves
`assassin_ambush`, which sits on the steepest part of the measured curve and is
the control for this entire entry.

The validator warns when a *free* skill's total power exceeds 130 and dominates
the basic attack. It has no warning for the inverse, which is the failure that
actually shipped.

> **Issue #16 used this finding as a design constraint rather than rediscovering
> it.** Every new skill was priced against the free attack before it was written:
> `flurry_cut` at power 105 and 10 SP on a 92-atk carrier, `grave_toll` at power
> 240, and `wither_hex` deliberately given **no damage effect at all** so the
> comparison does not arise. `wither_hex` is the first skill in the game with no
> `damage` effect, and it is reachable precisely because `status_points` prices
> an `atk_down` at 26/8 across two targets at 354 points against a baseline of
> around 100.

### Finding 2: the debuff works, and the first analysis of it was confounded

The first check compared damage per **battle turn** between `chariot_duel` and
the control: 44.9 against 45.5, about 1%, which reads as "the status is inert".
That comparison is wrong, because foe survival differs sharply between the two
fixtures (94% and 100% in the duel against 16% and 42% in the ambush), so the
same number of battle turns contains very different numbers of foe actions.

Normalised per **foe action**, at an average party defence of 72 in both
fixtures: chariot `1078 / 13.1 = 82` against ambush `975 / 9.3 = 105`. A **22%
cut in enemy damage per swing**, close to the intended potency and uptime.

**Normalise per actor action, not per battle turn, whenever two fixtures differ
in how long their combatants survive.** The confounded version was one sentence
from being published as evidence that a working feature did nothing.

### Finding 3: a debuff's value scales with party size, and this was not stated in advance

The same character moved `dio_boss` up 21 points and left `chariot_duel` at 4%.
The reason is structural rather than numeric: a debuff protects **everyone**, so
its value scales with the number of allies benefiting, while the cost (the
offence forgone by the debuffer) is fixed. In a two-person party the debuffer is
half the party's damage. In a four-person party he is a quarter of it and
protects three others.

This should have been written down before the fixture was designed. It is
predictable from the design of `status_points` without running anything.

### Finding 4: a fourth party member changed the boss's behaviour, not just his difficulty

Nothing on Dio's sheet changed. His action mix did:

| Skill | Three-person party | Four-person party |
| --- | --- | --- |
| `blade_volley` | 139 uses, **3%** | 1464 uses, **46%** |
| `tempo_halt` | 1188 uses, **23%** | 95 uses, **3%** |
| `strike` | 2698 uses, 53% | 1349 uses, 42% |

`affected_count` multiplies an `all_enemies` skill's value by the number of
targets, so a fourth body reorganised the boss around his area attack. His
`dealt/b` rose 2304 -> 2833 while his action count per battle fell 17.0 -> 11.9.

**Party composition is an input to enemy behaviour, not only to enemy
difficulty.** Issue #16 adds three enemies, at least one of which is likely to
carry an area skill, and this is the mechanism that will decide whether they are
threatening or trivial. It also retroactively explains issue #9's finding 3:
`blade_volley` looked fragile at 36 SP because its value was being measured
against three targets.

### Finding 5: "Jotaro is the win condition" is a property of the ambush, not a law

`probe.chariot_duel` is the direct test: remove Jotaro, keep everything else, and
the encounter reads 4% against the control's 53%. So the claim holds where it was
made.

It does not generalise. In the four-person boss fight Jotaro's survival is 62%
against a 68% win rate, with Polnareff at 53% and Josuke at 59% close behind.
The tight tracking measured across all six curve rows is a property of a
two-person party with one carry, not of the engine. See the bound added to
Change F.

### Why moving `chariot_duel` to the probe file is not band-fitting

It is worth stating explicitly, because it has the same shape as the thing this
file exists to prevent. The argument is **categorical, not numeric**:
`chariot_duel` was authored as "`assassin_ambush` with one variable changed",
which is the definition of a probe. It would belong in `tools/probe/` at 53%
exactly as much as at 0%. The reading is preserved, not discarded; it is in the
sweep and in the table above.

The test of that claim is the counterfactual: had it read 15% against a 20..60
band, widening the band to 10..60 would have been the dishonest fix, and the file
would **still** have been the wrong home for it. Both statements are true at
once, which is what distinguishes relocating a fixture from rescuing a number.

### What this entry does not authorise

- **No band is re-declared.** `dio_boss` at 68% is inside 35..75. It is 7 points
  under the ceiling against a +/-6 interval, so it is inside but not comfortably,
  and the pre-committed remedy if a future change pushes it out is Polnareff's
  `atk` or `riposte`'s SP cost, never the band.
- **`emerald_snare` is not touched.** See #33 and the note in finding 1.
- **#29 is not closed.** Eleven of thirteen skills reachable; the same two are
  not, and `ai.rs` already pins both as correctly declined.
- **The curve is not voided.** Polnareff appears in no curve probe, and all six
  rows reproduce their recorded values exactly: 96 / 81 / 53 / 34 / 20 / 12.
  `probe.curve_a135` reports 158 won and 142 lost, identical to the shipped
  ambush in every digit, which is what makes the other six readable.
- **The 47% -> 68% movement is not a measurement of anything.** See boundary 6.

---

## Issue #22: the scorer learns a target's resistance table

**A rules change.** `ai.rs` is touched directly, not `data/`. No comparability
boundary opens by itself (nothing about the rules that produce a given
encounter's numbers changed, only how accurately the AI estimates them before
acting), but every encounter with a resistance table anywhere in it was
re-measured anyway, because the fix's own effect is exactly to make behaviour
shift in exactly those encounters.

### The problem, restated precisely

`score_action` priced `Effect::Damage` and `Effect::Drain` by `power * targets`
alone. `resolve.rs`'s `compute_damage` has applied the target's resistance
since issue #10, but the AI choosing the skill never looked. Two identical
power values against a physically-resistant target and a psychically-vulnerable
one scored identically, even though the real hits landing on each would not be.

### What changed

`Situation` gained a `target_resist: Resistances` field: the resistance table
of whichever hostile target `choose` has already picked for this turn, empty
(neutral) when no hostile target applies. `effect_points` now weights
`Effect::Damage` and `Effect::Drain` by `(100 - resist) / 100`, clamped to the
same `MIN_RESISTANCE..MAX_RESISTANCE` range `compute_damage` already uses.
Extended to `Drain` as well as `Damage`, on inspection of `resolve.rs`: both
go through `compute_damage`, so limiting the fix to `Damage` alone would have
left the identical defect sitting under a different effect kind.

**The RNG draw order everything else in this file depends on is unchanged.**
`choose` used to build one `Situation` before picking a hostile target; it now
builds `Situation` separately inside the `Support` and `Aggressive` branches,
after the hostile pick, but that pick already happened in the same relative
position it always has, and constructing a struct draws nothing from the RNG.
`same_seed_produces_identical_logs` and the full band suite both stayed green,
which is what that guarantee is for.

### Control: `matchup.thug_solo`

Street Thug carries no resistance table. Required to come out bit-identical,
and it did: `dealt/b`, `taken/b`, `rolls`, every column, unchanged to the
integer.

### Re-measured, 300 seeds

| Encounter | Before | After | Band | Status |
| --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 100% | 85..100 | ok, bit-identical |
| `matchup.assassin_ambush` | 53% | 54% | 45..90 | ok |
| `matchup.dio_boss` | 69% | 69% | 35..75 | ok |
| `matchup.dancer_rush` | 70% | 77% | 60..90 | ok |
| `matchup.weaver_gambit` | 73% | 69% | 58..86 | ok |
| `matchup.bell_race` | 68% | 66% | 48..80 | ok |
| `matchup.diavolo_boss` | 33% | 33% | 25..55 | ok, unaffected: Diavolo carries a resistance table, but nothing on the party side changed and Diavolo's own targets (the party) were already being priced without one on his side of the fight either. **Corrected in 0.4.1 (#62): he carried none. The table sat under `"resistances"`, a key nothing read, so there was nothing for the party's scorer to price; that, not the reasoning before it, is why this row did not move.** |

`matchup.assassin_ambush` and `matchup.dio_boss` are the two the issue named.
`matchup.dancer_rush`, `matchup.weaver_gambit` and `matchup.bell_race` all
share the Iron Brawler (`physical: 25, psychic: -25`) as their second foe and
moved too, unprompted by the issue text, checked rather than assumed to
still be `ok`, which they are. `npc.blade_dancer` itself carries no
resistance table at all; `matchup.dancer_rush`'s +7 points is entirely the
Iron Brawler half of that encounter.

### The qualitative story behind `matchup.dio_boss`'s unmoved win rate

An unchanged aggregate can still hide a real, correctly-directed shift. `Dio`
(`temporal: 50, psychic: 20`, and the party's Jotaro also carries
`temporal: 50`) used `skill.tempo_halt` (the only `temporal` skill Dio holds)
97 times pre-fix, 77 post-fix, down from 3% to 2% of his actions, in the
direction the issue predicted, just not far enough to move the win rate on
its own. `blade_volley`'s share absorbed the difference. Recorded so the
"nothing changed" reading of an unmoved percentage is not mistaken for the
fix having no effect here.

### Acceptance criteria

- [x] `score_action` consults the target's resistance table when pricing
      damage effects
- [x] The three existing `resolve` unit tests still pass
- [x] `matchup.assassin_ambush` win rate re-measured and recorded above
- [x] `matchup.dio_boss` win rate re-measured and recorded above

## Issue #33: the scorer learns the defence toll, and Iron Brawler gets retuned

**A rules change, and it opens a new comparability boundary.** `ai.rs` is
touched directly (Option 3 from the issue), plus `src/data-pipeline/validate_data.py`
gets a cheap authoring tripwire (Option 1). Unlike #22, this one did not stay
inside its own numbers: three bands broke and needed a real content retune
to close, not just a re-measurement.

### The problem, restated precisely

`score_action` priced `Effect::Damage`/`Effect::Drain` as raw `power`, scaled
by `#22`'s resistance weighting. `resolve.rs`'s `compute_damage` has always
subtracted a flat defence toll *after* scaling `power` by the attacker's
`atk` (`max(power * atk / 100 - def / 2, 1)`), and the scorer never did
either half of that. A power-75 skill and a power-100 skill scored
75-points-cheaper-than-100 to the AI, when the real gap after atk scaling
and a real target's defence could be far larger, or could vanish the
75-power skill into the floor entirely.

### What changed, part 1: the scorer (Option 3)

`Situation` gained `target_def: i32`, the `def` stat of whichever hostile
target `choose` already picked this turn, zero when none applies, populated
the same way and at the same point as `#22`'s `target_resist` (after the
hostile pick, same RNG position, verified again via
`same_seed_produces_identical_logs`). `effect_points` now computes
`base = power * atk / 100`, floors `base - def / 2` at 1, then applies
`#22`'s resistance weighting to that floored result, then the target-count
multiplier, the same shape and the same two floors `compute_damage` uses,
not a new approximation.

This was flagged in the issue itself as the largest of the three options,
written before #22 landed: "the largest change... would alter every existing
AI test's arithmetic." That part held: seven of the existing `ai.rs` tests
needed their expected numbers recalculated, because `atk` had never entered
the scorer's arithmetic at all before this, even for a target with zero
defence. All seven were fixed by recomputing the new formula by hand and
confirming against the compiler's own output, not by rewriting the tests'
intent.

### What changed, part 2: the validator (Option 1)

`validate_data.py` now warns when a paid skill's only damage effect is under
100 power (the free `skill.strike`'s power), mirroring the existing
free-skill-dominates check already in the same function. Deliberately dumb:
it does not know that `skill.tempo_halt`'s real value is mostly its
`tempo_lock`, so it warns on that too, alongside the issue's named example,
`skill.emerald_snare`. Both are accepted as correct warnings, not false
positives; the check was never meant to weigh a skill's other effects, only
to catch this specific shape on sight during authoring.

### The behaviour this actually produced, and why a data-only re-measurement was not enough

Re-measuring with no content changes broke three bands, not zero:

| Encounter | Before #33 | Scorer fix alone | Band | Status |
| --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 100% | 85..100 | ok, bit-identical |
| `matchup.assassin_ambush` | 54% | 36% | 45..90 | **OUT, -9** |
| `matchup.dio_boss` | 69% | 60% | 35..75 | ok |
| `matchup.dancer_rush` | 77% | 58% | 60..90 | **OUT, -2** |
| `matchup.weaver_gambit` | 69% | 41% | 58..86 | **OUT, -17** |
| `matchup.bell_race` | 66% | 54% | 48..80 | ok |
| `matchup.diavolo_boss` | 33% | 27% | 25..55 | ok |

The mechanism, traced rather than assumed: `Josuke`'s `skill.guard_stance`
(repriced in #29 against a scorer that could not see defence at all) went
from single digits to **60% of his turns in `matchup.diavolo_boss`**, because
every damage-dealing alternative got honestly discounted while
`guard_stance`'s own value, priced through an unrelated code path, did not
move. Reverting `guard_stance` to its pre-#29 numbers recovered some ground
(`weaver_gambit` 41% -> 46%) but left all three bands broken; the shift was
not guard_stance alone.

The three broken encounters are the four that include `npc.iron_brawler` minus
the one that does not break (`matchup.bell_race`). Iron Brawler's `def` (48)
is not the highest in the roster; `npc.requiem_bell`'s is (60), so this is
not simply "whichever enemy has the most defence." `matchup.bell_race`'s
median fight length (17-18 turns) is the shortest of the four; the three that
broke run longer (21-28), giving more turns for the discount to compound.
Recorded as the best available explanation, not a fully closed one: the
exact mechanism by which fight length interacts with the discount was not
traced turn-by-turn the way #27's was.

### Retune: `npc.iron_brawler` `def` 48 -> 15

Converged on by measurement, the same way `matchup.diavolo_boss` was sized:
48 (unchanged) left three bands broken; 35 recovered two of three;
25 left `weaver_gambit` one point short (57%, needs 58); 20 cleared all
seven but landed `weaver_gambit` exactly on its floor (58%), too fragile to
ship; 15 was the first value with comfortable margin on every previously-broken
band and was kept rather than pushed further toward 10, which measured
almost identically.

### Re-measured, 300 seeds, final state

| Encounter | Before #33 | Final (scorer + retune) | Band | Status |
| --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 100% | 85..100 | ok, bit-identical |
| `matchup.assassin_ambush` | 54% | 58% | 45..90 | ok |
| `matchup.dio_boss` | 69% | 60% | 35..75 | ok |
| `matchup.dancer_rush` | 77% | 75% | 60..90 | ok |
| `matchup.weaver_gambit` | 69% | 67% | 58..86 | ok |
| `matchup.bell_race` | 66% | 66% | 48..80 | ok |
| `matchup.diavolo_boss` | 33% | 27% | 25..55 | ok |

All seven inside their declared band. `matchup.thug_solo` bit-identical, as
every control in this file has been since #22 established the expectation.

### Acceptance criteria

- [x] `score_action` weighs `Effect::Damage`/`Effect::Drain` by the target's
      defence, mirroring `compute_damage`'s formula shape
- [x] `validate_data.py` warns on a paid skill below `strike`'s power
      (Option 1)
- [x] All seven encounters re-measured; three that broke were retuned, not
      silently redeclared
- [x] `matchup.thug_solo` remains bit-identical
- [ ] Option 2 (repricing `skill.emerald_snare` directly) intentionally not
      done here, deferred per the decision to fix the scorer first and
      revisit content only if still warranted after. Still warranted:
      `emerald_snare` is still below 100 power and still trips the new
      validator warning. Left as a candidate for its own future pass, now
      informed by a scorer that can actually see what it is worth.

## Issue #24 and the Diavolo rebalance: the healer stays at 140, the boss gets shorter

**A content change of one number: `npc.diavolo` `hp` 3400 -> 3200.** It opens a
comparability boundary for `matchup.diavolo_boss` **only**: the other six
encounters were re-measured and reproduce bit for bit, which is what makes the
scope a measured claim. `skill.restore` stays at 140, and that is #24's
decision, recorded here with the measurement behind it. Dio's `blood_drain` is
left alone, also measured.

### Why one entry

#24 asked whether `skill.restore` at 140 is right now that healing is measured.
Separately, #33 left `matchup.diavolo_boss` at 27% against a 25..55 band: two
points, under one standard error at 300 seeds, so the next change anywhere
near this fight would turn the gate red for reasons unrelated to it. A change to
`restore` moves both boss fights and nothing else (Josuke fights only in those
two), so the two questions could not be answered in separate runs without one
answer silently depending on the other.

All variants below ran as probe overrides of copies of `data/` (`--skills`,
`--combatants`, `--stands`); shipped content was not touched until a decision
existed. Each variant changes exactly one number.

### Predictions, written before the runs

Mechanism assumed: `Effect::Heal` is priced `WORTHLESS` by `score_action`, and
the support triage rule decides *when* Josuke heals, so `restore`'s power should
change how much is healed rather than how often. "Right" below means the right
direction and within two points.

| Variant | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| `restore` 140 -> 180 | dio 65, diavolo 32, other five bit-identical | dio **75.0**, diavolo 38.3, others identical | wrong |
| `restore` 140 -> 230 | dio 71, diavolo 38 | dio **82.7** (out of band), diavolo 47.3 | wrong |
| `emerald_snare` power 75 -> 100 | ambush 62, dio 63, diavolo 30, others +3 | ambush 65.3, dio 68.0, diavolo 36.0, dancer 83.3, weaver 75.7, bell 72.7 | wrong (direction right, effect two to three times larger) |
| `emerald_snare` power 75 -> 110 | as above, +1 to +2 more | ambush 69.3, dio 72.3, diavolo 40.0, dancer 85.0 | wrong |
| `guard_stance` duration 3 -> 2 | Josuke's guard share ~30%; diavolo 24, dio 58, weaver 66 | Josuke's guard share **0%**; diavolo **32.7**, dio **69.7**, weaver **72.3** | wrong (wrong direction) |
| `crimson_rage` power 130 -> 120 | diavolo 33, others bit-identical | diavolo 32.0, others identical | right |
| `blood_drain` untouched | Dio heal/b about 60, under 5% of what he takes | 60 per battle against 2052 dealt to him by the party | right |
| `npc.diavolo` hp 3300 | 33, median ~80 | 30.3, median 80 | wrong |
| `npc.diavolo` hp 3250 | 36, median ~79 | 33.0, median 79 | wrong |
| `npc.diavolo` hp 3200 | 39, median ~78 | 37.7, median 79 | right |

Measured without a prediction, so not scored: `restore` 160 (dio 66.7, diavolo
34.0); Josuke without `guard_stance` (identical to the duration-2 row for both
boss fights, others untouched); `crimson_rage` 115 and 110 (36.0, 38.0);
Diavolo `atk` 180 and 175 (34.7, 41.3); Diavolo `hp` 3100, 2900 and 2700
(44.7, 54.3, 69.3).

**Scorecard: three of ten.** The heal mechanism held (`restore`'s share of
Josuke's turns barely moved with its power: 40% -> 37% -> 31% in `dio_boss`),
and the magnitude it implied did not: forty points of potency moved `dio_boss`
by fifteen.

### Decision 1 (#24): `skill.restore` stays at 140

The healer is the strongest single lever measured on `dio_boss`. +20 potency
moves it by 6.7 points, +40 puts it exactly on its 75% ceiling, and the
pre-`0.3.0` value of 230 takes it out of band. At 140, `dio_boss` sits at 60%
against a centre of 55. Raising `restore` to rescue Diavolo would have traded one
band on its floor for another on its ceiling. The `0.3.0` nerf was sized against
an inferred 950 HP per battle; the measured figure at 140 is now 1193 in
`dio_boss` and 1096 in `diavolo_boss`, and that is the amount this decision
keeps.

### Decision 2: Dio's `blood_drain` is not changed

#24 asked for the boss's self-heal to be considered with the healer, so that
nerfing one and ignoring the other was not two decisions taken as one. At
shipped numbers Dio heals 60 per battle while the party deals him 2052, about
3%. The 183 that #24 was filed against was a twelve-seed reading under the
pre-#9 rules. There is nothing here worth a boundary.

### Decision 3: Diavolo's `hp` 3400 -> 3200

Three Diavolo-only levers were measured, and each leaves the other six
encounters bit-identical: `crimson_rage` power (120, 115, 110 -> 32.0, 36.0,
38.0), `atk` (180, 175 -> 34.7, 41.3) and `hp` (3300 down to 2700). `hp` is the
only one that also shortens the fight: median 82 -> 79 turns, longest 124 ->
106, where the other two left the median at 85-86. At 3200 the fight measures
37.7%, 12.7 points (about 4.5 standard errors) above the floor and 17.3 below
the ceiling.

**Is this band-fitting?** It is a boss's own number moved to put its fight back
in the middle of a band it was designed for, after a scorer fix moved it, and
it is done knowing the cause rather than instead of finding it. The cause is
the next section, and it is recorded because it will move this fight again.

### What the probes found that this entry deliberately does not fix

1. **`skill.guard_stance` is chosen often and costs the party.** Since #29
   repriced it to duration 3, Josuke uses it on 47% of his turns against Dio
   and 59% against Diavolo, and Jotaro on 17% in `weaver_gambit`. At duration
   2 it falls to 0% everywhere except 4% of Jotaro's turns in
   `weaver_gambit`, and the fights it left get easier, not harder:
   `dio_boss` 60 -> 70, `diavolo_boss` 27 -> 33, `weaver_gambit` 67 -> 72,
   `assassin_ambush` 58 -> 60, the rest within a point. Removing it from Josuke
   alone gives the same two boss figures. The scorer prices the damage a guard
   prevents above what the turn spent on it would have bought. That is #33's
   lesson again in another unit: a share of turns is not evidence a skill is
   good. Reverting to duration 2 is a possible data fix and keeps the skill
   barely reachable, but it moves four encounters at once and puts `dio_boss`
   five points under its ceiling, and it would leave the mispricing in
   `ai.rs` in place. Candidate issue, with both routes on it.
2. **`skill.emerald_snare` at power 75 still costs Kakyoin most of his damage.**
   At 100 his `dealt/b` against Diavolo goes from 128 to 304 and six encounters
   rise by seven to nine points; at 110, `dancer_rush` reaches 85 against a
   ceiling of 90. This is #33's deferred Option 2 with numbers on it. It moves
   `assassin_ambush`, the M3 control, so it is its own entry. Candidate issue.
3. **Consequence for the band set today.** Fixing either of the above raises
   `matchup.diavolo_boss` again (by roughly six and nine points if they add),
   and it will need re-centring when they land. Written down now so that
   is a scheduled step and not a surprise.

The Iron Brawler question carried in from M2 ("hits at an effective 157 against
Dio's 160") was deferred to this rebalance. #33 has since cut its `def` from 48
to 15 and nothing measured here argues for touching its attack; it stays
deferred, on purpose.

### Re-measured, shipped content, 300 seeds

| Encounter | Before | After | Band | Median turns |
| --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 100% | 85..100 | 3, bit-identical |
| `matchup.assassin_ambush` | 58% | 58% | 45..90 | 23, bit-identical |
| `matchup.dio_boss` | 60% | 60% | 35..75 | 56, bit-identical |
| `matchup.dancer_rush` | 75% | 75% | 60..90 | 22, bit-identical |
| `matchup.weaver_gambit` | 67% | 67% | 58..86 | 29, bit-identical |
| `matchup.bell_race` | 66% | 66% | 48..80 | 19, bit-identical |
| `matchup.diavolo_boss` | 27% | **38%** | 25..55 | 82 -> 79 (longest 124 -> 106) |

### Acceptance (#24)

- [x] A decision recorded with the prediction written before the run: no
      change to `restore`
- [x] If it changes, `data/skills.json` only: it did not; the one data edit
      in this entry is Diavolo's `hp` in `data/combatants.json`, which is D3
- [x] All bands re-measured; the boundary is declared and scoped to
      `matchup.diavolo_boss`
- [x] Dio's `blood_drain` considered in the same entry

## 0.4.1: guard priced per ally, snare repriced, Diavolo's table loaded, bosses re-centred

**A rules change and four content changes; only `matchup.thug_solo` is
comparable across this entry.** The rules change: `status_points` divides the
damage a guard prevents by the number of living allies (#60). The
content: `skill.emerald_snare` power 75 -> 100 and SP 15 -> 20 (#61);
`npc.diavolo`'s resistance table moved from `"resistances"`, a key nothing ever
read, to `resist` (#62); `npc.dio` `hp` 1400 -> 1650; `npc.diavolo`
`hp` 3200 -> 2900. The last two are re-centring, and the entry says why rather
than letting them pass as tuning. `matchup.thug_solo` reproduces bit for bit:
Jotaro fights it alone, so the divisor is one, and no Kakyoin, Dio or Diavolo
is in it.

### What reading the code found before anything ran

1. **Diavolo never had a resistance table.** `data/combatants.json` declared
   `"resistances": {"physical": 20, "psychic": 15}`; the field in
   `CombatantDef` is `resist`. serde drops a key it does not know, and
   `validate_data.py` only ever inspected `resist`, so the boss fought every
   battle measured since #17 with full exposure to everything. The #22 entry
   recorded `matchup.diavolo_boss` as unaffected by a scorer that reads its
   target's table "because nothing on the party side changed". The reason was
   simpler: there was no table to read. That row now carries a correction.
2. **The guard was priced as if every enemy hit its holder.**
   `potency / 2 * enemies * own_turns` counts each living enemy as one hit on
   the guarding combatant per round. Enemies spread their attacks over the
   living party (55% at the weakest, 45% at random), so in a party of four
   a guard stops about one hit in four of those it was credited with. Josuke's
   effective atk is exactly 100, so the HP-to-power conversion changes nothing
   for him: his 47% guard share against Dio and 59% against Diavolo come from
   this assumption alone. The #33 entry recorded the jump from single digits
   to 60% and called the alternatives "honestly discounted". They were; the
   guard was not, because its price came through this line.
3. **The scorer mixes units again.** Since #33, `effect_points` prices damage
   in HP (`power * atk / 100`, minus `def / 2`) while `Bleed` and `DefUp` are
   converted into power units and every action-valued status rides on a
   nominal baseline that ignores the target's defence. #9 fixed the first
   instance of exactly this. It is **not** fixed here; see the last section.

### Predictions and results

Probes ran as overrides of copies of `data/` on three scorer builds: shipped,
guard divided by allies, and damage in power units. "Right" means the right
direction and within two points, as in the #24 entry; a row is wrong if any
claim on it is.

| Round | Variant | Prediction | Measured | Verdict |
| --- | --- | --- | --- | --- |
| 1 | Diavolo's table under `resist` | other six bit-identical; diavolo 37.7 -> 10 | six bit-identical; diavolo **9.3** | right |
| 1 | snare power 100 | the five #24 figures exactly; diavolo 46 | 65.3 / 68.0 / 83.3 / 75.7 / 72.7 exactly; diavolo 48.0, and `emerald_splash` **never used**, which nobody predicted | right on the numbers |
| 1 | guard divided by allies | thug identical; ambush 59.5, dio 69, dancer unmoved, weaver 72, bell 66.5, diavolo 44; `guard_stance` close to unreachable | thug identical; 59.7, **66.3**, 74.7, 69.0, 65.0, 43.0; `guard_stance` **973** uses, Josuke 9% in both boss fights | wrong |
| 1 | damage in power units | ambush 54, dio 58, dancer 71, weaver 63, bell 63, diavolo 40 | **94.0, 95.0, 89.0, 87.0, 82.7**; diavolo bit-identical; `sun_flare` never used | wrong, every direction |
| 1 | both scorer changes | ambush 56, dio 66, dancer 72, weaver 68, bell 64, diavolo 45 | 95.7, 98.3, 89.7, 88.7, 78.0, 43.0 | wrong |
| 2 | guard fix + snare 100 | ambush 66.5, dio 73.5, dancer 83.3, weaver 77.5, bell 72, diavolo 52; splash unused | 65.3, **76.3**, 83.0, **81.7**, 73.3, **57.3**; splash unused | wrong |
| 2 | + snare at 18 SP | ambush 64, dio 72, dancer 81, weaver 76, bell 71, diavolo 50; splash used again | 65.0, 76.3, 83.0, 81.0, 73.3, 55.3; splash **still unused** | wrong |
| 2 | guard fix + snare 90 | ambush 64, dio 71, dancer 80, weaver 75, bell 70, diavolo 50; splash used again | 59.7, 72.7, 78.3, 75.0, 69.0, 53.0; splash **unused** | wrong |
| 3 | guard fix + snare 100 at 20 SP | ambush 64, dio 75.5, dancer 82, weaver 79.5, bell 72.5, diavolo 54.5; splash used again | **69.3**, 75.7, **85.3**, 81.0, 74.7, 55.0; splash used again | wrong |
| 3 | + Diavolo's table | six identical to the row above; diavolo 26 | six identical; diavolo **16.7** | wrong |
| 3 | + Dio `hp` 1500 | dio 69, others identical | 67.7, others identical | right |
| 3 | + Dio `hp` 1600 | dio 63 | 62.7 | right |
| 3 | + Dio `hp` 1700 | dio 57 | 56.7 | right |
| 3 | no table, Diavolo `hp` 3400 | diavolo 43.5 | 42.0 | right |
| 3 | no table, Diavolo `hp` 3500 | diavolo 38 | 36.7 | right |
| 3 | table, Diavolo `hp` 3000 | diavolo 33 | **29.7** | wrong |
| 3 | table, Diavolo `hp` 2900 | diavolo 37 | 38.7 | right |
| 3 | table, Diavolo `hp` 2800 | diavolo 41 | 43.0 | right |
| 4 | + Dio `hp` 1650 | dio 59.7, others identical | 61.0, others identical | right |
| n/a | shipped content, everything at once | each encounter bit-identical to the probe that isolated it | all seven bit-identical | right |

Measured without a prediction, so not scored: no table, Diavolo `hp` 3600
(31.3); table, Diavolo `hp` 2700 (50.7).

**Scorecard: eleven of twenty.** Two misses are worth naming. The snare model
in round 2 forgot that the Iron Brawler resists physical, so the free `strike`
it compares against is worth 53 to Kakyoin there, not 88; redone with
`best_action`'s own integer arithmetic it calls rounds 2 and 3 exactly (at 18
SP the snare nets 72 against splash's 52; at 20 SP, 62 against 74). And the
power-units probe moved the opposite way to every prediction on it, because
the HP pricing undervalues damage most for the party's weakest attacker,
Kakyoin.

### Decision 1 (#60): divide by allies, rather than duration 2

Both routes the issue named were measured. Duration 2 (the #24 probe) takes
the guard out of almost every fight and leaves the reason in `ai.rs`; the
divisor removes the reason. It also keeps the skill where the arithmetic says
it belongs: Josuke still guards on 10% of his turns in both boss fights and
Jotaro on 8% in `matchup.weaver_gambit`, and by the formula those are mostly
turns after the party has thinned and the enemy's attention has fewer places
to go. Uniform over `allies` is crude on purpose: focus fire on the weakest
is the enemy's rule, and a price read from content alone cannot know who that
is. Two unit tests pin the divisor and the decision it changes.

In the shipped result Josuke deals 244 per battle against Dio (132 at `0.4.0`)
and 372 against Diavolo (243).

### Decision 2 (#61): power 100 at 20 SP

Power 100 makes the snare what its description says, a strike that also
slows, and clears the validator warning it has carried since #33. On its own it
also made `skill.emerald_splash` unreachable: at 15 SP a power-100 snare
out-earns splash per SP even in the one case splash used to win, two foes up
with the Iron Brawler targeted. Splash wins that case again from 19 SP; 20
leaves a margin of 12 points in the comparison instead of 7. Every skill in the
game is chosen by someone again.

In the shipped result Kakyoin deals 208 per battle against Dio (77 at `0.4.0`),
237 against Diavolo (123), and 65 to 76 more in each of the four Iron Brawler
fights.

### Decision 3 (#62): the table loads, and the validator rejects unknown keys

The data said Diavolo resists physical 20 and psychic 15, and the #22 entry
reasoned as though he did, so the fix makes that true rather than deleting the
claim. Measured on its own it takes `matchup.diavolo_boss` from 37.7% to 9.3%:
96% of the party's damage against him at `0.4.0` was physical. The guard
against the next one is in code rather than in a checklist: `validate_data.py`
knows every key each kind of object may carry and reports any other one, for
every object at once, and CI runs it. Run against `0.4.0`'s data it says
`combatants.json[11] (npc.diavolo): unknown keys ['resistances']`.

The loader was made strict as well (`deny_unknown_fields` on every content
struct, with tests) and taken out again before release. It changes what the
content files may contain: the `provenance` block `docs/DATA-SOURCES.md`
reserves would stop loading the day an entry carried one. `docs/RELEASING.md`
puts a schema change in a minor version, so the strict loader goes to 0.5.0
(#65) together with declaring that block. Until then the validator accepts
`provenance` on the three kinds of entry the document reserves it for.

### Decision 4: `npc.dio` `hp` 1400 -> 1650

The guard and snare fixes together take `matchup.dio_boss` to 75.7%, out of its
35..75 band. Dio is the lever because he appears in that fight and nowhere
else, so the other six reproduce bit for bit, and `hp` because the fight had
shortened (median 56 -> 46 turns) for exactly the reason the party got better
at it. 1650 measures 61.0% against 60.0% at `0.4.0`, median 52.

### Decision 5: `npc.diavolo` `hp` 3200 -> 2900

With the table loading and both fixes in, the fight measures 16.7%. `hp` is the
lever for the reason the #24 entry gave: of the Diavolo-only levers it is the
one that also governs length. 2900 measures 38.7% against 37.7% at `0.4.0`,
median 73 turns, longest 102 of 500. Both options for the table were measured
before the choice was made: deleting the dead key and raising `hp` to 3500
measures 36.7%, median 70. They are about as hard as each other; the one chosen
is the one where the data means what it says.

**Is this band-fitting?** Each boss's own number moved back to where its fight
stood in `0.4.0`, after party-side defects were fixed and with each cause named
in its own issue. That is the line the #24 entry drew, and it is drawn again
here on purpose.

### What this entry deliberately does not fix

1. **Mixed units in `score_action`** (#63). Pricing damage in power units,
   a one-line change, sends four encounters out of their bands (ambush 94, dio
   95, weaver 87, bell 83) and leaves `matchup.diavolo_boss` bit for bit where
   it was. That is not a patch: it voids every band and needs its own retune,
   so it gets its own milestone.
2. **Three encounters sit close to their ceilings.** `matchup.dancer_rush`,
   `matchup.weaver_gambit` and `matchup.bell_race` are inside their bands by
   less than a point at the 95% interval's upper end. They share the Iron
   Brawler, and the next change that helps the party will push one out; when
   it does, the answer is the regular enemies' numbers, not a wider band.
3. **The guard's tempo cost.** `guard_stance` costs 600 tempo against
   `strike`'s 1000, and no score prices tempo at all. Noted, not measured.
4. **The loader still drops a key it does not know.** Only the validator
   notices one, so a misspelled key in an edit that has not been through the
   gate or CI loads without a word, as Diavolo's table did. Planned for
   0.5.0 (#65); see Decision 3.

### Re-measured, shipped content, 300 seeds

| Encounter | `0.4.0` | 0.4.1 | Band | Median turns |
| --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 100% | 85..100 | 3, bit-identical |
| `matchup.assassin_ambush` | 58% | 69% | 45..90 | 23 -> 22 |
| `matchup.dio_boss` | 60% | 61% | 35..75 | 56 -> 52 |
| `matchup.dancer_rush` | 75% | 85% | 60..90 | 22 -> 20 |
| `matchup.weaver_gambit` | 67% | 81% | 58..86 | 29 -> 26 |
| `matchup.bell_race` | 66% | 75% | 48..80 | 19 -> 17 |
| `matchup.diavolo_boss` | 38% | 39% | 25..55 | 79 -> 73 (longest 106 -> 102) |

### Acceptance

- [x] #60: a guard is priced over the hits aimed at its holder, pinned by
      two unit tests; the boundary is declared; all seven re-measured with
      predictions first; `guard_stance` still chosen; `thug_solo`
      bit-identical
- [x] #61: no paid-below-free warning on the snare; every skill chosen by
      someone; every band re-measured, and the two that left re-centred
- [x] #62: Diavolo's table applies; an unknown key fails the validator,
      and so CI, and the message names it, checked against `0.4.0`'s data;
      the loader's own refusal moves to 0.5.0 (#65, Decision 3)

## Issue #63: `score_action` prices every effect in HP

**A rules change: comparability boundary for every encounter but
`matchup.thug_solo`.** `ai.rs` priced damage in HP after the defence toll
(since #33), `Bleed` and `DefUp` in power units, and every action-valued
effect on a nominal power baseline that ignores the target's defence. One
decision compared three units. This entry measures the scorer change alone,
on 0.4.1 content, then probes the retune levers, then records the owner's
choice (option A, below) and the shipped measurement.

### What reading the code found before anything ran

1. **The unit was never the question.** Within one decision the actor's
   attack is constant, so "everything in HP" and "everything in power units"
   rank candidates identically up to integer rounding. What #63's one-line
   probe in the 0.4.1 entry changed was the *mix*: it moved damage to
   `HP * 100 / atk` after the defence toll and left the action-valued
   effects on a baseline before it. Its figures (ambush 94, dio 95, dancer
   89, weaver 87, bell 83) are therefore not a forecast of this fix.
2. **The fix, per branch.** Damage and Drain unchanged. `Bleed` and `DefUp`
   lose the `as_power_units` conversion. `TempoLock`, `Stun`, `SpdDown` and
   `SpdUp` are priced at `baseline_hp`: the HP the actor's best affordable
   hit deals to the chosen target, through the same defence, resistance and
   floor as a Damage effect. `AtkUp`, and `AtkDown` by symmetry, are priced
   at `baseline * atk / 100 * potency / 100`, the HP a percentage of attack
   adds to a hit before the toll (the toll is flat, so it does not scale).
   `DefDown` becomes `target_def * potency / 200` per hit; no content uses
   it. RNG draws are untouched: `baseline_hp` is computed from the target
   that `choose` already drew.
3. **Found and left for its own issue.** `DefUp` treats `potency` as flat
   defence points; `state.rs` applies it as a percentage of the holder's
   defence. At shipped stats Josuke's guard prevents 29 per hit, not 30, and
   Jotaro's 24. Not fixed here: one change per measurement.

### Predictions, written before the run

Derived by scoring each actor's candidates by hand, old and new, against the
targets it actually faces. "Right" means the right direction and within two
points.

| Encounter | 0.4.1 | Prediction | Mechanism |
| --- | --- | --- | --- |
| `matchup.thug_solo` | 100.0 | bit-identical | Jotaro's ordering unchanged (rush 196 net vs halt below zero) |
| `matchup.assassin_ambush` | 69.3 | 62 | Kakyoin's slow is now priced at his own hit (about 80 HP) rather than at 105 nominal, so `emerald_splash` outbids `emerald_snare` while both foes stand; the Brawler is slowed less |
| `matchup.dio_boss` | 61.0 | 56 | the same flip for Kakyoin while the Flame Assassin stands; Dio's stun and lock rise a little at two party members |
| `matchup.dancer_rush` | 85.3 | 80 | as the ambush |
| `matchup.weaver_gambit` | 81.0 | 77 | as the ambush, partly offset: under `wither_hex` Jotaro's guard no longer inflates as his attack falls (68 -> 60 points against a 54-61 strike) |
| `matchup.bell_race` | 74.7 | 69 | as the ambush |
| `matchup.diavolo_boss` | 38.7 | bit-identical | every ordering checked unchanged: Diavolo's lock still wins at 50 SP, Josuke's slam, Polnareff's rage over riposte, Kakyoin's snare against one foe |

Behaviour, scored the same way: in the four Iron Brawler fights Kakyoin's
`emerald_splash` share rises from 14-19% to at least 40%; the Flame
Assassin, Hex Weaver, Blade Dancer, Requiem Bell and Iron Brawler move by
under two points of share each; Jotaro's `guard_stance` share in
`matchup.weaver_gambit` falls from 8% to at most 5%.

### Measured, the scorer change alone, 300 seeds

The 0.4.1 table was reproduced first, battle for battle (208, 183, 256, 243,
224 and 116 wins; Diavolo's median 73 turns), so the binary and the content
are the ones the 0.4.1 entry measured. Two runs of the new build are
byte-identical.

| Encounter | 0.4.1 | Predicted | Measured | 95% interval | Band | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100.0 | bit-identical | 100.0, bit-identical | n/a | 85..100 | right |
| `matchup.assassin_ambush` | 69.3 | 62 | **97.3** (292) | 95.5..99.2 | 45..90 | wrong, direction |
| `matchup.dio_boss` | 61.0 | 56 | 61.3 (184) | 55.8..66.8 | 35..75 | wrong |
| `matchup.dancer_rush` | 85.3 | 80 | **92.0** (276) | 88.9..95.1 | 60..90 | wrong, direction |
| `matchup.weaver_gambit` | 81.0 | 77 | **91.0** (273) | 87.8..94.2 | 58..86 | wrong, direction |
| `matchup.bell_race` | 74.7 | 69 | **80.7** (242) | 76.2..85.1 | 48..80 | wrong, direction |
| `matchup.diavolo_boss` | 38.7 | bit-identical | 38.0 (114), median 73 | 32.5..43.5 | 25..55 | wrong |

Behaviour: Kakyoin's `emerald_splash` share in the four Iron Brawler fights
is 61-70% (right); Jotaro's `guard_stance` in `matchup.weaver_gambit` is 4%
(right); the other enemies hold their shares within two points (**wrong**:
the Flame Assassin's `sun_flare` falls from 19% to **0** in the ambush and from
7% to 0 against Dio, and `rage_focus` rises from 44% to 65%).

**Scorecard: three of ten.** Four encounters leave their bands, and three of
them on the side the prediction said they would not. Two mechanisms were
missed:

1. **The slow was the overpriced side, not the splash.** The prediction
   assumed a slowed Brawler was worth more than Kakyoin's second target. The
   fights say otherwise: dancer, weaver and bell have no Flame Assassin, no
   enemy moved a share by more than five points, and all three rose by six
   to ten points as Kakyoin switched to the splash.
2. **The attack buff now scales with the attack it has already raised.**
   `attack_share_hp` reads the actor's *current* attack, which includes an
   active `rage_focus`. Once the Flame Assassin is buffed its next
   `rage_focus` is priced higher than the first, while re-applying a status
   only refreshes it (`state.rs` keeps the stronger potency). The scorer has
   never known which statuses are already active; 0.4.1 priced the buff on a
   nominal baseline that did not grow, and that hid it. The assassin now
   spends its turns refreshing a buff it already holds.

`matchup.diavolo_boss` is not bit-identical because a lone Jotaro now guards
(64 uses): alone against one enemy the guard prevents 60 HP against a 58 HP
strike, where it was 50 power points before.

### Retune probes: predictions, written before the runs

Each P and O probe changes content in a copy of `data/` and runs through
`--combatants`, `--stands` or `--skills`. Q1 and Q2 are temporary scorer
builds, measured and reverted; Q2 then ships (see the decision). P runs on
the new scorer; O combines a Q build with one content number, each of which
was first measured alone.

| Probe | Change | Prediction |
| --- | --- | --- |
| P1 | `npc.iron_brawler` `atk` 135 -> 150 | ambush 95, dancer 88, weaver 87, bell 76; the other three bit-identical |
| P2 | `npc.iron_brawler` `atk` 135 -> 165 | ambush 91, dancer 83, weaver 82, bell 70; the other three bit-identical |
| P3 | `npc.iron_brawler` `hp` 620 -> 720 | ambush 95, dancer 89, weaver 88, bell 77; the other three bit-identical |
| P4 | `skill.emerald_splash` `sp_cost` 22 -> 28 | ambush 95, dio 60, dancer 89, weaver 88, bell 78; thug and diavolo bit-identical |
| P5 | `stand.magicians_red` without `skill.rage_focus` (diagnostic) | ambush 85, dio 58; the other five bit-identical |
| P6 | `npc.flame_assassin` `hp` 640 -> 760 | ambush 95, dio 58; the other five bit-identical |
| Q1 | a status the recipient already carries is priced at zero (a buff on the actor, a debuff on the chosen target) | ambush 80, dio 58, dancer 92, weaver 85, bell 81, diavolo 42; thug bit-identical |
| Q2 | `attack_share_hp` reads the actor's base attack, so an active buff does not raise the next one's price | ambush 85, dio 59; dancer, weaver and bell within one point; diavolo within one point; thug bit-identical |
| O1 | Q2 and P1 together (`atk` 150) | additive: ambush 64, dio 55.7, dancer 81.7, weaver 84.7, bell 71.7, diavolo 38.0, thug 100 |
| O2 | Q2 and `npc.iron_brawler` `atk` 135 -> 145 | ambush 66, dio 55.7, dancer 85, weaver 87, bell 75, diavolo 38.0, thug 100 |
| O3 | Q1 and P1 together | ambush 64, dio 54.7, dancer 81, weaver 86, bell 72, diavolo 39.7, thug 100 |
| O4 | Q2 and `npc.iron_brawler` `atk` 135 -> 155 | ambush 56, dio 55.7, dancer 79, weaver 82, bell 69, diavolo 38.0, thug 100 |
| O5 | Q2 and P3 together (`hp` 720) | ambush 62, dio 55.7, dancer 84.0, weaver 82.0, bell 73.0, diavolo 38.0, thug 100 |

### Retune probes: results, 300 seeds

Win rates in percent; `thug_solo` won 300 of 300 in every probe. A
prediction of "bit-identical" was checked on win counts only, and every
such count matched.

| Probe | ambush | dio | dancer | weaver | bell | diavolo | Verdict |
| --- | --- | --- | --- | --- | --- | --- | --- |
| scorer alone | 97.3 | 61.3 | 92.0 | 91.0 | 80.7 | 38.0 | n/a |
| P1 | 92.3 | 61.3 | 81.7 | 84.7 | 71.7 | 38.0 | wrong |
| P2 | 81.7 | 61.3 | 76.0 | 77.7 | 65.3 | 38.0 | wrong |
| P3 | 91.0 | 61.3 | 84.0 | 82.0 | 73.0 | 38.0 | wrong |
| P4 | 96.0 | 59.7 | 91.3 | 92.7 | 80.0 | 38.0 | wrong, weaver direction |
| P5 | 76.3 | 58.7 | 92.0 | 91.0 | 80.7 | 38.0 | wrong |
| P6 | 96.7 | 53.3 | 92.0 | 91.0 | 80.7 | 38.0 | wrong |
| Q1 | 69.3 | 54.7 | 91.7 | 93.3 | 80.3 | 39.7 | wrong |
| Q2 | 68.7 | 55.7 | 92.0 | 91.0 | 80.7 | 38.0 | wrong |
| O1 | 59.3 | 55.7 | 81.7 | 84.7 | 71.7 | 38.0 | wrong (ambush; the other five exact) |
| O2 | 62.3 | 55.7 | 85.3 | **86.7** | 75.0 | 38.0 | wrong (ambush) |
| O3 | 58.7 | 54.7 | 81.3 | **88.3** | 70.7 | 39.7 | wrong |
| O4 | 56.7 | 55.7 | 80.0 | 82.3 | 70.3 | 38.0 | right |
| O5 | 54.3 | 55.7 | 84.0 | 82.0 | 73.0 | 38.0 | wrong (ambush) |

**Scorecard: one of thirteen**, four of twenty-three for the entry. Once Q2
is in, the Brawler's numbers move the three fights without the Flame
Assassin exactly as they did alone (O1 against P1, O5 against P3: the same
win counts), and move the ambush by more than they did alone: with the
assassin no longer refreshing its buff, the Brawler is the fight.

### What the probes say

1. **Q2 is a correction to this change, not a new rule.** `state.rs` stacks
   a modifier additively on the *base* stat, `base * (100 + sum) / 100`, so
   a +35% buff adds `base * 35 / 100` whether or not another buff is
   active. Pricing it off the current attack, as the scorer-alone build
   does, counts the active buff twice. Q2 prices it the way the rules apply
   it, and with it the ambush returns to 68.7, within a point of 0.4.1.
   P5 says the same from the content side: take `rage_focus` away from the
   assassin and the ambush falls 21 points.
2. **Q1 is the deeper defect, and it is not this issue.** The scorer has
   never known which statuses are active, so it re-buffs a buffed actor and
   re-debuffs a debuffed target. Q1 fixes the ambush as Q2 does, and also
   moves `matchup.weaver_gambit` to 93.3 (the Hex Weaver's `wither_hex` falls
   from 803 uses to 535 and its strike rises from 470 to 693) and Diavolo
   to 39.7. It is a second rules change with its own boundary; it should be
   its own issue.
3. **The three Brawler fights without the assassin rose because Kakyoin now
   plays better.** Nothing else changed in them: no enemy moved a share by
   more than five points, and Q2 leaves them exactly where the scorer alone
   put them. The 0.4.1 entry already named the answer for them: the regular
   enemies' numbers, not a wider band. The Iron Brawler is in all four.
4. **Repricing the splash is the wrong lever.** P4 (`sp_cost` 28) lowers
   nothing that needs lowering and raises `matchup.weaver_gambit` to 92.7.
5. **`matchup.dio_boss` falls to 55.7 under Q2**, inside its band (35..75)
   and five points under 0.4.1. It needs no re-centring to pass; whether it
   should be re-centred is the owner's call under the boss rule.

### Decision: the owner chose option A (Q2, and `npc.iron_brawler` `atk` 135 -> 155)

Recorded on 2026-11-02, from the options above: Q2 ships as part of #63,
and the Iron Brawler's attack goes from 135 to 155. Not taken: B (`hp` 620
-> 720), which returns the three Brawler fights closest to 0.4.1 but leaves
the ambush's interval 3.7 points above its floor; C (`atk` 150), whose
`matchup.weaver_gambit` interval reaches 88.7 against a ceiling of 86.
`matchup.dio_boss` is not re-centred: it stays in band at 55.7, and the
causes that moved it (#63, Q2) are named here. Q1 and the `DefUp` percentage
are not fixed in this change.

Predictions for the shipped build, before it ran: Q2 as shipped reproduces
probe Q2 win for win (68.7, 55.7, 92.0, 91.0, 80.7, 38.0, thug 100), and Q2
with the content change reproduces O4 win for win (56.7, 55.7, 80.0, 82.3,
70.3, 38.0, thug 100), because the shipped code computes exactly what the
probes did.

### Re-measured, shipped build, 300 seeds

Both predictions right: Q2 as shipped reproduces probe Q2 win for win (206,
167, 276, 273, 242, 114, 300), and the shipped build with the content change
reproduces O4 (below). Two runs are byte-identical, and `matchup.thug_solo`'s
report is byte-identical to 0.4.1's. **Scorecard for the entry: six of
twenty-five.**

| Encounter | 0.4.1 | Now | 95% interval | Band | Median turns |
| --- | --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 100%, bit-identical | n/a | 85..100 | 3 |
| `matchup.assassin_ambush` | 69.3% | 56.7% (170) | 51.1..62.3 | 45..90 | 22 -> 19 |
| `matchup.dio_boss` | 61.0% | 55.7% (167) | 50.0..61.3 | 35..75 | 52 |
| `matchup.dancer_rush` | 85.3% | 80.0% (240) | 75.5..84.5 | 60..90 | 20 -> 19 |
| `matchup.weaver_gambit` | 81.0% | 82.3% (247) | 78.0..86.6 | 58..86 | 26 -> 23 |
| `matchup.bell_race` | 74.7% | 70.3% (211) | 65.2..75.5 | 48..80 | 17 -> 15 |
| `matchup.diavolo_boss` | 38.7% | 38.0% (114) | 32.5..43.5 | 25..55 | 73 |

**Is this band-fitting?** No band moved, and no number was chosen to land
on one. The content change answers a named cause (Kakyoin's better play in
the three Brawler fights, #63), and was taken from three measured levers by
the owner. Neither boss was re-centred.

### What this entry deliberately does not fix

1. **The scorer does not know which statuses are active** (probe Q1). It
   still re-buffs a buffed actor and re-debuffs a debuffed target; Q2 only
   stops a refresh from looking better than the first application. A rules
   change of its own, unfiled.
2. **`DefUp` reads its potency as flat defence**, where `state.rs` applies
   it as a percentage of the holder's defence. Small at shipped stats (29 or
   24 per hit against the 30 priced), unfiled.
3. **Denial is priced at the actor's own hit.** A stun, a lock or a slow is
   worth one of *our* actions, not the target's; a weak attacker therefore
   undervalues slowing a strong one. This is the proxy that made the
   prediction for Kakyoin wrong in both directions at once.
4. **`matchup.weaver_gambit` sits close to its ceiling again**: 86.6 at the
   interval's upper end against 86, as it stood at 85.4 in 0.4.1.

### Acceptance (#63)

- [x] One unit throughout `score_action`: every effect kind pinned in HP by
      `every_effect_kind_is_priced_in_hp`, the attack multiplier kept out of
      HP-valued effects by `only_hit_valued_effects_follow_the_actors_attack`,
      and an attack buff priced on the base attack by
      `an_attack_buff_is_priced_on_the_base_attack_not_the_buffed_one`
- [x] Predictions written before every run, and scored
- [x] Comparability boundary declared, here and in the list at the top
- [x] Scorer change measured alone; retune options brought to the owner with
      measurements; the owner's choice recorded with the options not taken
- [x] All seven encounters inside their bands; `matchup.thug_solo`
      bit-identical; no band widened

## M4 audit: four balance questions, measured, nothing shipped changed

**No rule, content or band changed, so this entry opens no comparability
boundary.** It answers four questions asked while planning `1.0.0`: which
single change would push the encounters closest to their ceilings out (Q1),
what pricing the guard's tempo would do (Q2), how Dio wins and loses on SP
(Q3), and what bounds the thug and Iron Brawler fights after #63 (Q4). Every
probe ran on a throwaway local build or on a copy of one `data/` file, and none
of them is in the repository. Each section ends with the options its
measurements leave; choosing between them is the owner's decision, and this
entry makes none.

### Method

- **Baseline.** `development` at `8b51e34` (#79). Its `--json` report is
  byte-identical to the one `f575394` (#76) writes, so #77 to #79 moved
  nothing, and it reproduces the #63 table win for win: 300, 170, 167, 240,
  247, 211 and 114, with Diavolo's median at 73 turns.
- **Sample and interval.** Seeds 1 to 300 per encounter. Intervals are the
  Wilson score interval at 95%, the one `tools/balance_diff.py` computes. The
  #63 entry and "Current status" quote the normal approximation instead
  (`weaver_gambit` 78.0..86.6 there, 77.6..86.2 here, from the same 247 of
  300), although that script's docstring says this file quotes Wilson; at
  these counts the two differ by under half a point.
- **One change per probe**, always against the shipped build and never
  stacked. Rule probes are patches on local `exp/*` branches; content probes
  are copies of one data file passed with `--combatants`, `--skills` or
  `--matchups`.
- **Traces** come from a throwaway tracer that replays the loop of
  `Battle::run_to_completion` one step at a time and records the state before
  every action. Over all seven encounters it reproduces every win, loss and
  median of the report.
- **Predictions** were written in seven sittings between 13:08 and 13:27 UTC
  on 2026-11-03, each before the runs it covers. "Right" means the right
  direction and within two points; a measured change of zero has no direction
  to miss; a row is wrong if any claim on it is.
- **Gate edges.** The gate compares the whole percent, rounded half up, so
  `weaver_gambit` fails at 260 wins (13 more than now),
  `dancer_rush` at 272 (32 more) and `bell_race` at 242 (31 more).

| Encounter | Won of 300 | Win rate | Wilson 95% | Band | Median turns |
| --- | --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 300 | 100.0 | 98.7..100.0 | 85..100 | 3 |
| `matchup.assassin_ambush` | 170 | 56.7 | 51.0..62.2 | 45..90 | 19 |
| `matchup.dio_boss` | 167 | 55.7 | 50.0..61.2 | 35..75 | 52 |
| `matchup.dancer_rush` | 240 | 80.0 | 75.1..84.1 | 60..90 | 19 |
| `matchup.weaver_gambit` | 247 | 82.3 | 77.6..86.2 | 58..86 | 23 |
| `matchup.bell_race` | 211 | 70.3 | 64.9..75.2 | 48..80 | 15 |
| `matchup.diavolo_boss` | 114 | 38.0 | 32.7..43.6 | 25..55 | 73 |

### Q1: what would push `weaver_gambit`, `dancer_rush` and `bell_race` out

Fourteen single changes in Round C (written at 13:21 UTC), five more in
Rounds F and G (13:24 and 13:26) aimed at what Round C found, and the three
guard prototypes of Q2. C1 to C3 are scorer defects this file already names,
C4 is one this entry found (see the last section), C11 is a rule constant,
and C5 to C14 are content.

| Probe | Change | Prediction |
| --- | --- | --- |
| C1 | a buff the actor already carries, or a debuff the chosen target carries, is priced at zero (#63's probe Q1) | thug bit-identical; ambush 55.0, dio 54.7, dancer 80.0, weaver 84.6, bell 70.0, diavolo 39.7 |
| C2 | `DefUp` priced as a percentage of the actor's base defence, as `state.rs` applies it: 24 per hit for Jotaro and 29 for Josuke, not 30 | thug bit-identical; ambush 58.7, dio 56.2, dancer 80.5, weaver 83.3, bell 70.8, diavolo 39.0 |
| C3 | a stun, lock or slow priced at the target's basic strike on the actor, not at the actor's own best hit | thug bit-identical; ambush 54.0, dio 55.7, dancer 75.0, weaver 77.0, bell 66.0, diavolo 38.0 |
| C4 | a hostile status priced at the chance `resolve.rs` rolls, `chance - will / 2` floored at 5 | thug bit-identical; ambush 62.0, dio 35.0, dancer 82.0, weaver 84.0, bell 72.0, diavolo 25.0 |
| C11 | `SP_REGEN_PER_TURN` 4 -> 5 | thug bit-identical; ambush 58.0, dio 54.0, dancer 81.5, weaver 83.5, bell 71.5, diavolo 37.0 |
| C5 | `npc.iron_brawler` `atk` 155 -> 145 | #63's O2 win for win: ambush 62.3, dancer 85.3, weaver 86.7, bell 75.0; thug, dio and diavolo bit-identical |
| C6 | `npc.iron_brawler` `atk` 155 -> 165 | ambush 51.5, dancer 75.5, weaver 78.0, bell 65.5; the other three bit-identical |
| C7 | `npc.iron_brawler` `hp` 620 -> 560 | ambush 64.5, dancer 84.5, weaver 87.5, bell 75.0; the other three bit-identical |
| C8 | `pc.kakyoin` `atk` 70 -> 75 | thug bit-identical; ambush 61.5, dio 58.5, dancer 84.5, weaver 86.0, bell 75.0, diavolo 40.0 |
| C9 | `pc.kakyoin` `hp` 520 -> 570 | thug bit-identical; ambush 59.5, dio 57.5, dancer 83.0, weaver 85.0, bell 73.5, diavolo 39.5 |
| C10 | `pc.jotaro` `atk` 95 -> 100 | thug 100 but not bit-identical; ambush 61.0, dio 59.0, dancer 84.5, weaver 86.5, bell 74.5, diavolo 42.0 |
| C12 | each third foe's `hp` 10% lower: Hex Weaver 620, Blade Dancer 560, Requiem Bell 500 | dancer 83.0, weaver 84.8, bell 73.8; the other four bit-identical |
| C13 | `skill.emerald_splash` power 105 -> 115 | ambush 61.5, dio 57.0, dancer 85.0, weaver 87.0, bell 75.0; thug and diavolo bit-identical |
| C14 | `skill.concussive_slam` stun chance 40 -> 30; it lands at the 5% floor on every target either way, so only prices move | dio within a point and not bit-identical; the other six bit-identical |
| C, ranking | across C1 to C14 | the largest rise in weaver is party-side (C10 or C13); at least three of C5, C7, C8, C10 and C13 push weaver out; none pushes dancer or bell out |
| F1 | `npc.iron_brawler` `hp` 620 -> 590, to see whether C7 is a slope | ambush 60.5, dancer 81.5, weaver 88.5, bell 73.0; the other three bit-identical |
| F2 | `npc.hex_weaver` `hp` 690 -> 760 | weaver 76.8; the other six bit-identical |
| F3 | `skill.wither_hex` potency 26 -> 30 | weaver 78.3; the other six bit-identical |
| G1 | `npc.hex_weaver` `hp` 690 -> 700, a tie with the Brawler that breaks toward the Weaver | weaver 81.0, and the Weaver downed first in at least 70% of battles |
| G2 | `npc.hex_weaver` `hp` 690 -> 710 | weaver 89.0, and the Brawler downed first in at least 60% of battles |

Results, 300 seeds. "bit" is a report bit-identical to the shipped one for
that encounter; bold is outside its band.

| Probe | thug | ambush | dio | dancer | weaver | bell | diavolo | Verdict |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| C1 | bit | 56.0 | 54.7 | 79.3 | 85.7 | 69.7 | 39.7 | right |
| C2 | bit | bit | bit | 80.0 | 85.0 | bit | 38.7 | right |
| C3 | bit | 50.0 | 57.0 | 75.0 | 84.7 | 72.3 | bit | wrong: ambush, weaver and bell |
| C4 | bit | 89.7 | **9.3** (out) | bit | bit | bit | **2.0** (out) | wrong: ambush, dio, diavolo |
| C11 | bit | 55.7 | 62.0 | 79.0 | 82.7 | 72.0 | 44.3 | wrong: four directions |
| C5 | bit | 62.3 | bit | 85.3 | **86.7** (out) | 75.0 | bit | right, O2 win for win |
| C6 | bit | 49.3 | bit | 76.0 | 77.7 | 65.3 | bit | wrong: ambush by 2.2 |
| C7 | bit | 64.0 | bit | 83.0 | **95.0** (out) | 75.7 | bit | wrong: weaver |
| C8 | bit | 61.7 | 57.3 | 82.0 | **86.7** (out) | 73.7 | 41.7 | wrong: dancer by 2.5 |
| C9 | bit | 64.3 | 58.7 | 88.0 | 84.3 | 76.7 | 42.0 | wrong: four |
| C10 | 100.0 | 62.7 | 58.7 | 81.7 | **87.7** (out) | 74.7 | 42.3 | wrong: dancer by 2.8 |
| C12 | bit | bit | bit | 84.0 | **88.3** (out) | 78.3 | bit | wrong: weaver and bell |
| C13 | bit | 63.7 | 58.0 | 82.3 | **86.7** (out) | 74.7 | bit | wrong: ambush, dancer |
| C14 | bit | bit | bit | bit | bit | bit | bit | wrong: dio is bit-identical too |
| C, ranking | | | | | | | | wrong: the largest rise is C7, a Brawler number |
| F1 | bit | 60.3 | bit | 81.3 | **92.0** (out) | 72.3 | bit | wrong: weaver |
| F2 | bit | bit | bit | bit | **89.0** (out) | bit | bit | wrong: direction |
| F3 | bit | bit | bit | bit | 80.7 | bit | bit | wrong: by 2.4 |
| G1 | bit | bit | bit | bit | 81.3 | bit | bit | right: Weaver first in 212 of 300 |
| G2 | bit | bit | bit | bit | **89.0** (out) | bit | bit | wrong: Brawler first in 179 of 300, 59.7% |

The three encounters in wins, with their Wilson intervals, for every probe
that moved one of them:

| Probe | dancer won, Wilson 95% | weaver won, Wilson 95% | bell won, Wilson 95% |
| --- | --- | --- | --- |
| shipped | 240, 75.1..84.1 | 247, 77.6..86.2 | 211, 64.9..75.2 |
| B1 | 227, 70.5..80.2 | 243, 76.2..85.0 | 200, 61.2..71.8 |
| B2 | 177, 53.4..64.4 | 173, 52.0..63.1 | 170, 51.0..62.2 |
| B3 | 232, 72.3..81.7 | 247, 77.6..86.2 | 203, 62.2..72.7 |
| C1 | 238, 74.4..83.5 | 257, 81.2..89.2 | 209, 64.2..74.6 |
| C2 | 240, 75.1..84.1 | 255, 80.5..88.6 | 211, 64.9..75.2 |
| C3 | 225, 69.8..79.6 | 254, 80.2..88.3 | 217, 67.0..77.1 |
| C11 | 237, 74.0..83.2 | 248, 78.0..86.5 | 216, 66.7..76.8 |
| C5 | 256, 80.9..88.9 | 260, 82.4..90.1 | 225, 69.8..79.6 |
| C6 | 228, 70.9..80.5 | 233, 72.6..82.0 | 196, 59.8..70.5 |
| C7 | 249, 78.3..86.8 | 285, 91.9..96.9 | 227, 70.5..80.2 |
| C8 | 246, 77.3..85.9 | 260, 82.4..90.1 | 221, 68.4..78.3 |
| C9 | 264, 83.8..91.2 | 253, 79.8..88.0 | 230, 71.6..81.1 |
| C10 | 245, 76.9..85.6 | 263, 83.5..90.9 | 224, 69.5..79.3 |
| C12 | 252, 79.4..87.7 | 265, 84.2..91.5 | 235, 73.3..82.6 |
| C13 | 247, 77.6..86.2 | 260, 82.4..90.1 | 224, 69.5..79.3 |
| F1 | 244, 76.5..85.3 | 276, 88.4..94.6 | 217, 67.0..77.1 |
| F2 | 240, 75.1..84.1 | 267, 85.0..92.1 | 211, 64.9..75.2 |
| F3 | 240, 75.1..84.1 | 242, 75.8..84.7 | 211, 64.9..75.2 |
| G1 | 240, 75.1..84.1 | 244, 76.5..85.3 | 211, 64.9..75.2 |
| G2 | 240, 75.1..84.1 | 267, 85.0..92.1 | 211, 64.9..75.2 |

What the measurements show:

1. **`weaver_gambit` is the fragile one.** Nine of the 22 single changes
   measured push it out (C5, C7, C8, C10, C12, C13, F1, F2, G2), by 0.7 to 9.0
   points over its ceiling, and three of them (C5, C8, C13) by exactly the one
   win the gate needs. `dancer_rush` and `bell_race` crossed their ceilings
   under none of the 22. Their largest rises are 8.0 points each, C9 for the
   dancer (264 wins against the 272 that fail it) and C12 for the bell (235
   against 242).
2. **The most likely way out for `weaver_gambit` is any hit-point edit that
   reverses which of its two foes has fewer HP.** The Hex Weaver's 690 sits
   under the Iron Brawler's 700 (620 plus Iron Hymn's 80), and each party
   member aims at the foe with the lowest current HP 55% of the time and at a
   random foe otherwise, so 83% of the single-target attacks among the
   party's first four actions go at the Weaver, who falls first in 219 of 300
   battles. At 700, a tie that breaks toward the Weaver, the opening is the
   same (83%) and the result within three wins (244). At 710 the opening goes
   58% at the Brawler, he falls first in 179 battles, and the party wins 267:
   **7.7 points for 10 HP**, and no more at 760 (267 again). C7 is the same
   flip from the Brawler's side: traced, 60% of the opening goes at the
   Brawler and he falls first in 206. It is a threshold, not a slope, which is
   why the prediction for F2 had the wrong sign: more HP on the Weaver makes
   the fight easier, and so does less (C12, 265 wins, with the opening still
   on the Weaver, 87%).
3. **The pending scorer fixes push it the same way, by less.** C1 +3.3 (257
   wins, three short of failing), C2 +2.7 (255), C3 +2.3 (254). None fails
   alone, and each is inside one run's noise of shipped. Whether two of them
   together fail it is not measured.
4. **`dancer_rush`'s nearest measured exit is its floor.** B2, tempo priced
   for every skill, takes it to 59.0, with Kakyoin back on the snare for 99%
   of his turns. `bell_race` left its band under none of the 22.
5. **The Brawler's attack stays the smooth lever #63 used.** `atk` 145
   reproduces #63's O2 win for win (187, 167, 256, 260, 225, 114), and 165
   lowers the four Brawler fights by 4.0 to 7.3 points.

Options for Q1, measured:

- **A. Leave the encounter as it is**, and treat any `hp` edit to the Hex
  Weaver or the Iron Brawler as a change to `weaver_gambit` that must be
  re-measured. Nine of the 22 measured single changes fail it today.
- **B. Widen its margin with a Weaver-only number that keeps the Weaver the
  first target**: `skill.wither_hex` potency 26 -> 30 reads 80.7 (242 wins, 18
  from failing instead of 13) and moves nothing else. A Weaver `hp` edit does
  not do it: 620 and 710 both raise the win rate (88.3 and 89.0), and 700 is
  within three wins of shipped.
- **C. Raise the Brawler's attack**, `atk` 155 -> 165: weaver 77.7 (233 wins,
  27 from failing), at the cost of the ambush (49.3, four points above its
  floor), the dancer (76.0) and the bell (65.3).

### Q2: pricing the guard's tempo

The 0.4.1 entry noted this and did not measure it: `guard_stance` costs 600
tempo against `strike`'s 1000, and no score prices tempo at all. Three
prototypes, each measured alone:

- **B1** multiplies the guard's price by `1000 / tempo_cost`, 5/3 for the
  guard. Only `DefUp` reads it, and in shipped content only `guard_stance`
  carries `DefUp`.
- **B3** prices the guard over the window it really covers. Its holder's next
  turn comes after 600 tempo rather than 1000, so the two rounds it is priced
  over are 1.6, and the turn it costs is 0.6: `(600 + 1000) / 600` in place of
  2, which is 4/3 of the shipped price.
- **B2** multiplies every candidate's score by `1000 / tempo_cost`: tempo
  priced for every skill, in one unit, which is what the question becomes once
  it is asked of more than the guard.

Predictions (Round B, written at 13:16 UTC):

| Probe | Prediction |
| --- | --- |
| B1 | thug bit-identical; ambush 54.7, dio 53.7, dancer 79.0, weaver 80.3, bell 68.3, diavolo 36.0; Josuke's guard share 11 -> 20% against Dio and 10 -> 18% against Diavolo; Jotaro's 5 to 12% in the four Brawler fights |
| B2 | thug bit-identical; ambush 52, dio 48, dancer 74, weaver 77, bell 65, diavolo 32: Kakyoin back to the snare, Jotaro's lock dropped, Polnareff's `rage_focus` over `riposte` |
| B3 | thug bit-identical; every other encounter within 1.5 points of shipped |

Results, 300 seeds:

| Probe | thug | ambush | dio | dancer | weaver | bell | diavolo | Verdict |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| B1 | bit | 45.7 | 54.3 | 75.7 | 81.0 | 66.7 | 33.0 | wrong: ambush, dancer, diavolo, two guard shares |
| B2 | bit | 60.3 | **11.7** (out) | **59.0** (out) | 57.7 | 56.7 | **2.3** (out) | wrong: all but the thug |
| B3 | bit | 47.7 | 55.3 | 77.3 | 82.3 | 67.7 | bit | wrong: ambush, dancer, bell |

| Build | Jotaro's guard share: ambush, dancer, weaver, bell | Jotaro alive, ambush | Josuke's guard share: dio, diavolo |
| --- | --- | --- | --- |
| shipped | 3, 1, 5, 2% | 52% | 11, 10% |
| B1 | 15, 9, 15, 10% | 42% | 22, 25% |
| B3 | 11, 8, 13, 7% | 43% | 11, 10% |
| C2 | 3, 1, 2, 2% | 52% | 11, 10% |

What the measurements show:

1. **Pricing the guard's tempo raises the guard's use and lowers the party's
   win rate wherever the guard is used.** B1 takes the ambush down 11.0
   points to 45.7, under a point above its floor, diavolo down 5.0, the other
   Brawler fights down 1.3 to 4.3 and Dio's fight down 1.3. B3, the smaller
   correction, takes the ambush down 9.0 and the dancer and bell 2.7, and
   leaves both bosses within 0.4 points. In the ambush Jotaro guards five
   times as often under B1 and survives less, 52% -> 42%.
2. **Inference** [medium confidence, resting on C2 and on B1 and B3 moving the
   opposite way]: the guard is already priced above what it delivers, so a
   correct tempo term lands on a price that is too high for other reasons. It
   prices 30 HP a hit where `state.rs` gives Jotaro 24 and Josuke 29, it
   spreads every enemy hit evenly over the holder's side, and it counts two
   rounds of cover. C2, which corrects only the first, lowers Jotaro's guard
   share in `weaver_gambit` from 5% to 2% and raises that encounter 2.7
   points; nothing else moves by more than 0.7.
3. **B2 is not a guard change, and it fails three bands** (dio 11.7, dancer
   59.0, diavolo 2.3). What breaks is not tempo. Polnareff's `rage_focus`, at
   700 tempo, becomes his best action on 80% of his turns against Dio and 86%
   against Diavolo, buying again a buff he already holds because the scorer
   cannot see it (the defect C1 removes), and his `riposte` falls from 2543
   casts to 559 against Dio and from 2020 to none against Diavolo. Kakyoin goes
   back to the snare on 95 to 99% of his turns in the Brawler fights, the
   reverse of the change #63 measured there.
4. **`matchup.thug_solo` is bit-identical under all three.** Jotaro never
   holds less than `rush_barrage`'s 18 SP there, so the guard never wins a
   turn.

Options for Q2, measured:

- **A. Do not price the guard's tempo.** The shipped scorer stays; the item
  0.4.1 noted is now measured. No effect.
- **B. Correct the `DefUp` percentage first (C2)**, then measure B3 on top of
  it as a change of its own. C2 alone: weaver 85.0 (+2.7), diavolo 38.7
  (+0.7), dancer on the same wins, the other four bit-identical. The pair is
  not measured.
- **C. Price tempo for every skill (B2) only after the status-aware scorer
  (C1).** Alone it fails three bands; on top of C1 it is not measured.

### Q3: Dio's SP economy

Round A (13:08 UTC) and Round A2 (13:10 UTC, after Round A's results) read
the shipped traces of `matchup.dio_boss`. Dio is downed in 167 battles and
outlives the party in 133.

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| A1 | Dio opens with `blade_volley` in 60..70% | 193 of 300, 64.3% | right |
| A2 | his SP when downed: median 15..35, and at least 36 in under 25% | median 24, mean 41.3; at least 36 in 74 of 167, 44.3% | wrong |
| A3 | his SP when the party falls: median 10..30 | median 8, mean 11.5 | wrong |
| A4 | mean SP at his death exceeds mean SP at the party's wipe by at least 5 | by 29.8 | right |
| A5 | more volleys into a full party in his wins, by at least 0.5 | 4.57 in his wins, 4.81 in his losses | wrong |
| A6 | his fifth volley, where there is one, by his ninth action (median) | seventh action, 256 battles | right |
| A7 | the Flame Assassin downed before any party member in at least 70% | 289 of 300, 96.3% | right |
| A8 | Kakyoin the first party member down in at least half | 109 of 253, 43.1% | wrong |
| A9 | `blade_volley` at least 60% of his damage | 78.8% | right |
| A15 | strikes while holding at least 36 SP (the skill roll) differ by under 0.3 a battle between his wins and losses | 2.47 in his wins, 3.65 in his losses | wrong |
| A16 | at his dry point (the first action that leaves him under 36 SP) the party holds under half its HP in at least 60% of his wins and over half in at least 60% of his losses | under half in 124 of 124 wins, and in 89 of 94 losses | wrong |
| A17 | where he dies holding at least 36 SP, after 9 actions or fewer on average | 9.36 | wrong |
| A18 | Josuke heals more in Dio's losses, by at least 0.5 a battle | 4.47 in Dio's wins, 4.03 in his losses | wrong |

**How he spends.** The pool is spent up front, at the pace the skill roll
allows. His SP before each action averages 200, 179, 159, 140, 120, 101, 81,
65, 50 and 38 over his first ten. What he does with a given amount is a
ladder:

| SP held | Actions | Chosen |
| --- | --- | --- |
| 45 or more | 2470 | volley 62%, strike 35%, slam 3% |
| 36..44 | 167 | volley 46%, strike 41%, slam 13% |
| 22..35 | 87 | slam 63%, strike 37% |
| 12..21 | 410 | drain 65%, strike 35% |
| 0..11 | 326 | strike 100% |

In every band but the lowest, 35 to 41% of his turns are strikes, and most
of that is `AGGRESSIVE_SKILL_CHANCE` (65), rolled before any score is read:
not a choice. `skill.tempo_halt` is never chosen.

**How he wins** (133). He lives longer, 13.3 actions against 10.1, spends
everything (236.5 SP a battle, his 200 plus regeneration) and finishes dry:
his SP when the party falls has a median of 8, and is under 10 in 87 of the
133. He reaches his dry point in 124 of them, and the party then holds 12% of
its pool on average (median 11%). The volleys do most of the damage (78.8%
of his total); strikes and drains finish it.

**How he loses** (167), by one of two routes:

- **Killed mid-budget**: 74 of the 167 (44.3%) die holding at least the 36 SP
  of another volley, median 64, after 9.4 actions on average. The party
  out-raced the volley phase, and SP was never what limited him.
- **Dry against a party still standing**: 94 reach the dry point, with the
  party at 28% of its pool on average (median 27%), and lose the rest of the
  fight on strikes and drains. The two routes share one battle, in which he
  went dry and had regained 36 SP when he fell.

Across both outcomes, the party's share of its pool at his dry point
separates them: Dio wins 98 of 125 battles where it is under 20%, 23 of 57
between 20 and 30%, 3 of 22 between 30 and 40%, and none of 14 above that.
What does not separate his wins from his losses: the volleys he casts into a
full party (4.57 against 4.81), and Josuke's heals (4.47 against 4.03). What
does: the rolled strikes while he could afford a volley, 2.47 a battle in his
wins and 3.65 in his losses. That is a correlation within one batch, since a
slower spend also leaves him holding SP for longer; E1 below is the causal
test.

Round E (13:21 UTC) measured three Dio-only changes, and Round C's C11 is the
rule constant:

| Probe | Change | Prediction | dio won, Wilson 95% | Win rate | Verdict |
| --- | --- | --- | --- | --- | --- |
| E1 | Dio's skill roll still drawn, no longer obeyed | 40.0 | 91, 25.4..35.8 | **30.3** (out) | wrong |
| E2 | `npc.dio` `sp` 160 -> 124, a pool of 164 | 60.5 | 190, 57.7..68.6 | 63.3 | wrong |
| E3 | `skill.blade_volley` `sp_cost` 36 -> 30 | 48.0 | 160, 47.7..58.9 | 53.3 | wrong |
| C11 | `SP_REGEN_PER_TURN` 4 -> 5, for everyone | 54.0 | 186, 56.4..67.3 | 62.0 | wrong (scored in Round C) |

The other six encounters are bit-identical in E1, E2 and E3. The skill roll
is the largest brake on him: without it his drains go from 266 to 660 and his
volleys from 1606 to 1768 over the batch, he outlives the party in 69.7% of
battles, and the fight leaves its band. A smaller pool moves the fight more
than a cheaper volley (+7.7 points for the party against -2.3), and faster
regeneration helps the party of four more than it helps him (+6.3; his
volleys move from 1606 to 1620).

Options for Q3, measured:

- **A. Leave Dio as he is.** 55.7, in band; the economy works as described
  above.
- **B. A smaller pool**, `sp` 160 -> 124 (a pool of 164): 63.3, in band.
- **C. Let a boss spend every turn its score allows**, the roll drawn and not
  obeyed. That needs a profile or a flag in the schema, and it reads 30.3, out
  of band, so it would come with a re-centre of its own.

### Q4: what bounds the thug and the Iron Brawler fights

Round A (13:08 UTC) read the shipped traces of the five fights first:

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| A10 | the thug deals at most 60 in any battle, and Jotaro never ends below 558 HP | at most 42; Jotaro's lowest finish 578 | right |
| A11 | the thug acts at most twice in any battle | 0, 1 or 2 times | right |
| A12 | in the losses of each Brawler fight, Kakyoin falls before Jotaro in at least 70% | 77.7, 85.0, 71.7, 76.4% (ambush, dancer, weaver, bell) | right |
| A13 | in the wins of each, the Brawler is downed after the other foe in at least 70% | 81.8, 93.3, 70.4, 91.0% | right |
| A14 | the Brawler deals at least 55% of what the party takes in each, and at least 60% in the ambush | 67.8, 72.0, 95.1, 68.6% | right |

**`matchup.thug_solo` is bounded by Jotaro's kill clock.** The thug acts
never (63 battles), once (214) or twice (23), deals at most 42 in a battle,
and Jotaro never ends below 578 of 620. Round D (13:21 UTC) asked what it
would take:

| # | Change | Prediction | Measured | Verdict |
| --- | --- | --- | --- | --- |
| D1 | `npc.thug` `atk` 58 -> 350 | 96.5 (95..98) | 293 of 300, 97.7 (95.3..98.9) | right |
| D2 | `npc.thug` `atk` 58 -> 700 | 33 (30..36) | 92 of 300, **30.7** (25.7..36.1), out | right |
| D3 | `npc.thug` `hp` 300 -> 600 | 100; median 6 or 7 turns; at most 100 damage in any battle | 300 of 300, median 6, at most 72 | right |

Its floor of 85 holds against a thug that hits for half of Jotaro's HP
(`atk` 350) and falls only when one hit can kill him (`atk` 700). The fight
was also bit-identical under all nine rule prototypes in this entry (B1, B2,
B3, C1, C2, C3, C4, C11, E1), including the three that failed a boss: it is a
control for the engine, and it saw none of them.

**The four Iron Brawler fights are bounded by the pair, not by either foe.**
Round D's last probe put Jotaro and Kakyoin against each foe alone:

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| D4 | Brawler alone 88; Flame Assassin 97; Blade Dancer 99; Hex Weaver 100; Requiem Bell 98 | 300 of 300 against every one | wrong: Brawler and Assassin |

Alone, the Brawler deals 340 a battle and Kakyoin survives 96.7% of the
fights. In the shipped pairs he deals 647, 593, 704 and 591 a battle (ambush,
dancer, weaver, bell), 67.8, 72.0, 95.1 and 68.6% of what the party takes,
and the other foe falls before him in 81.8, 93.3, 70.4 and 91.0% of the wins.
The likely mechanism [inference, from A13 and D4]: the party's focus takes
the other foe first, which leaves the Brawler acting for longer than he lasts
alone. In `weaver_gambit` the order itself is the bound, as Q1 found: a 10 HP
edit that reverses it is worth 7.7 points.

Kakyoin also finishes some of these fights alone now: 14, 21, 16 and 13 of
the 300. In a party of two, the win rate is Jotaro's survival plus those
battles, so the tracking the #16 annotation recorded nine times within three
points now reads 4.3 to 7.0 points apart (52.0 against 56.7, 73.0 against
80.0, 77.0 against 82.3, 66.0 against 70.3).

Options for Q4, measured:

- **A. Keep `matchup.thug_solo` as the engine control it is**, and record
  that its band fails only somewhere between a thug six and twelve times as
  strong (97.7 at `atk` 350, 30.7 at 700).
- **B. Check the control as a control**: pin its report byte for byte in a
  test, since it stayed bit-identical under every rule prototype here and its
  band cannot detect a change short of D2. No win rate moves.
- **C. Retune a single Brawler fight through its third foe, and all four
  through the Brawler.** C12 (each third foe's `hp` 10% lower) moved the
  dancer 4.0, the weaver 6.0 and the bell 8.0 and nothing else; C5 to C7 and
  F1 move all four together, and in `weaver_gambit` an `hp` edit to either foe
  can cross the focus threshold.

### What the measurements do not show

- **Any combination.** Every probe is one change against shipped. None were
  stacked, including the ones that plainly need each other: C4 and B2 both
  need C1, and Q2's option B is a pair.
- **The best version of each rule.** The prototypes are the least code that
  states the idea, and their simplifications set their numbers. C3 values a
  denied action at the target's basic strike on the actor; C3 and C4 read
  the chosen target's attack or will for every target of an area skill; B1
  and B3 reach `DefUp` and so, in shipped content, the guard alone.
- **A cause for every contrast in Q3.** Dio's wins and losses are compared
  within one batch; E1 is the only causal test, and it removes the roll for
  him alone.
- **How a person plays.** Every figure is the AI against the AI.
- **Differences smaller than one run's noise.** The Wilson half-width is 4.3
  to 5.6 points at these rates; a smaller gap between two probes is not a
  finding. The gate's verdict is exact for the seed list, which is why the
  edges above are given in wins.
- **The removal probes as exact bounds.** A foe taken out of a fight also
  changes what Kakyoin's splash is worth, so D4 shows each foe beatable
  alone, not what tuning one of them could reach.

### Found and not fixed

This entry changed no file outside itself; Decisions, below, says where
each item went.

1. **Hostile statuses are priced at their raw `chance`, while `resolve.rs`
   rolls `chance - target will / 2`, floored at 5.** Round H (13:26 UTC)
   predicted the landing rates from that formula and got all four right:
   `concussive_slam`'s stun, priced at 40, lands on 4.7% of rolls (146 of
   3128); `riposte`'s cut lands on Dio 13.4% (priced at 75); the snare's slow
   lands on the Brawler 44.2% (priced at 80); `wither_hex` lands on Jotaro
   33.9% and on Kakyoin 28.9% (priced at 85). C4 corrects the price and sends
   both bosses out through Polnareff's buying the same buff again, so it is a
   change that depends on C1, not a patch.
2. **`ai.rs`'s module documentation still says SP does not regenerate.** It
   has, 4 a turn, since #9.
3. **`tools/balance_diff.py`'s docstring says this file quotes Wilson
   intervals**; the #63 entry and "Current status" quote the normal
   approximation (see Method).

**Scorecard: twenty-one of fifty-two.** Round A ten of fourteen, A2 none of
four, B none of three, C three of fifteen, D three of four, E none of three,
F none of three, G one of two, H four of four. Predictions derived from the
code or from an earlier measurement held (C5, D1 to D3, H). Predictions of
how the AI would answer a new price or budget mostly failed (B1 to B3, C3,
C4, C11, E1 to E3, against C1 and C2 right), and nothing before Round F
foresaw the focus threshold in `weaver_gambit`.

### Decisions, recorded on 2026-11-03

The owner chose from the options above and filed each question on the
`1.0.0` milestone. Nothing in `data/` or the rules changes, so every figure
in this entry stays the shipped game's.

- **Q1, #81: option A.** `weaver_gambit` stays as it is, and an `hp` edit to
  the Hex Weaver or the Iron Brawler counts as a change to that encounter, to
  be re-measured. Not taken: B (`wither_hex` potency 30) and C (Brawler `atk`
  165). Each pending scorer fix moves the encounter by 2.3 to 3.3 points, so
  a retune measured on today's scorer would have to be redone.
- **Q2, #82: option A now, and option B if the scorer is reopened.** The
  guard's tempo stays unpriced. If `score_action` changes again, the `DefUp`
  percentage (C2) goes first and B3 is measured on top of it as a change of
  its own. Not taken: C, tempo for every skill, which fails three bands alone
  and waits on the status-aware scorer.
- **Q3, #83: option A.** Dio stays as he is. Not taken: B (`sp` 124: 63.3)
  and C (a boss that obeys its scored choice every turn: 30.3, out of band).
- **Q4, #84: option A, then option B.** `matchup.thug_solo` stays the engine
  control, and pinning its report byte for byte in a test comes next, as a
  change of its own. Not taken: C, since no Brawler fight is being retuned.
- **The first item under "Found and not fixed" is #85.** The other two go to
  a follow-up docs branch.

## Notes moved out of the content files

Skill and encounter descriptions in `data/` used to carry measurement notes.
They are now one sentence for the player. Most of the notes were already in
this file, in [`BALANCE-M3-ENEMIES.md`](BALANCE-M3-ENEMIES.md) or in the
changelog; these were not. Nothing was measured again, and each figure belongs
to the version it was read at.

- **`matchup.thug_solo`** may be a guaranteed win. What it may not do is take
  as long as a boss fight.
- **`matchup.dancer_rush`, readings 1 and 2.** With the Flame Assassin as the
  second foe, foe output was 487 per battle against the ambush's 975. At 340 HP
  the Dancer took 2.61 actions per battle beside the Assassin and 2.60 beside
  the Brawler, so its partner did not decide how long it lived. The Brawler fell
  from 631 to 531 damage per battle beside it. 620 HP also puts the foe pool at
  1320, close to the 1340 the curve was measured at.
- **`matchup.bell_race`, the band.** 48..80 is 32 points wide because the fight
  turns on whether one action happens. The first reading, 68%, did not need that
  width, and the band was not narrowed after the fact.
- **`matchup.bell_race`, the second toll.** The Bell acts near ticks 25 and 50,
  and the party has to win between them. The second toll landed in about 24% of
  battles, where a coin flip was predicted.
- **`matchup.diavolo_boss`.** At 0.4.1 Kakyoin was alive at the end of about 6%
  of battles, against 20 to 33% for the rest of the party. Known and accepted.
- **`skill.wither_hex`, a correction.** Its note said potency 40 cuts
  `emerald_splash` from 48 to 11. That is potency 45, the value
  `BALANCE-M3-ENEMIES.md` gives; at 40 the hit falls to 15.

## Issues #85 and #82: the scorer sees active statuses

**A rules change: comparability boundary for every encounter but
`matchup.thug_solo`.** `ai.rs` never knew which statuses were active, so it
bought again what its recipient still had. This entry measures the fix for that
together with the two defects the M4 audit left waiting for it. No band and no
file in `data/` changed.

### What changed

| Rule | Now | Before |
| --- | --- | --- |
| C1 | A status its recipient still carries is worth nothing. A buff is looked up on the actor and a debuff on the chosen target, who stands for everyone an area skill hits | Priced in full, every time |
| C4 (#85) | A debuff is priced at the chance `resolve.rs` rolls: `chance - will / 2`, at least 5%. Both files call the same function | Priced at its raw chance |
| C2 (#82) | A guard is priced as a share of its holder's base defence, as `state.rs` applies it | `potency / 2` a hit, whoever held it |

The names are the M4 audit's. Two more rules were measured and not taken. S1,
in place of C1, prices a refresh by the turns it adds: its duration minus what
is left. B3 prices the guard over its real window, x 4/3, the second half of
#82's option B.

### Predictions, written before the runs

One throwaway build with a switch per rule, on `development` at `91a79dc`, 300
seeds. With every switch off it writes the shipped report byte for byte, and
C1, C2, C4 and B3 alone repeat the M4 audit win for win. "Right" means the
right direction and within two points, for every claim on the row. First
sitting, 2026-12-23 21:55 UTC; the thug was predicted bit-identical throughout:

| Build | ambush | dio | dancer | weaver | bell | diavolo |
| --- | --- | --- | --- | --- | --- | --- |
| C1 | 56.0 | 54.7 | 79.3 | 85.7 | 69.7 | 39.7 |
| S1 | 56 | 55 | 79.3 | 85 | 70 | 39 |
| C1 + C4 | 57 | 57 | 79.3 | 85.7 | 69.7 | 39 |
| S1 + C4 | 57 | 57 | 79.3 | 85 | 70 | 39 |
| C1 + C2 | 56.0 | 54.7 | 79.3 | 88.0, out | 69.7 | 40.3 |
| C1 + C4 + C2 | 57 | 57 | 79.3 | 88.0, out | 69.7 | 39.7 |
| C1 + C4 + C2 + B3 | 50 | 57 | 77 | 87, out | 67.5 | 39.7 |

Behaviour under C1 + C4: Polnareff's `rage_focus` on at most 26% of his turns
against either boss, Kakyoin's `emerald_splash` on about 85% of his in the
ambush, and neither boss out of its band.

### Results, 300 seeds

| Build | ambush | dio | dancer | weaver | bell | diavolo | Verdict |
| --- | --- | --- | --- | --- | --- | --- | --- |
| before | 56.7 | 55.7 | 80.0 | 82.3 | 70.3 | 38.0 | n/a |
| C1 | 56.0 | 54.7 | 79.3 | 85.7 | 69.7 | 39.7 | right |
| S1 | 57.0 | 53.7 | 80.0 | 83.7 | 70.0 | 40.3 | wrong: ambush direction |
| C1 + C4 | 56.0 | 47.3 | 79.3 | 85.7 | 69.7 | 39.7 | wrong: dio |
| S1 + C4 | 60.3 | 43.3 | 80.0 | 83.0 | 70.0 | 33.0 | wrong: ambush, dio, diavolo |
| C1 + C2 | 56.0 | 54.7 | 79.3 | 85.3 | 69.7 | 41.0 | wrong: weaver |
| **C1 + C4 + C2** | 56.0 | 47.3 | 79.3 | 85.3 | 69.7 | 41.0 | wrong: dio, weaver |
| C1 + C4 + C2 + B3 | 56.0 | 47.3 | 79.3 | 86.3 | 69.7 | 39.7 | wrong: ambush, dio, dancer, bell |

The thug is bit-identical in every row, and every row is inside every band.
Behaviour: `rage_focus` 28% against Dio (wrong) and 26% against Diavolo, the
splash 85% (right), both bosses in band (right).

The harness plays 2,100 battles in under a tenth of a second, so 10,000 seeds
cost nothing and narrow the interval from about 5.6 points to one:

| Build | ambush | dio | dancer | weaver | bell | diavolo |
| --- | --- | --- | --- | --- | --- | --- |
| before | 58.0 | 54.8 | 76.6 | 81.8 | 72.1 | 35.5 |
| C1 | 57.6 | 56.0 | 76.8 | 83.8 | 72.3 | 41.0 |
| C1 + C4 | 57.6 | 49.5 | 76.8 | 83.8 | 72.3 | 41.0 |
| S1 + C4 | 61.0 | 43.9 | 76.9 | 83.2 | 72.2 | 34.3 |
| **C1 + C4 + C2** | 57.6 | 49.5 | 77.2 | 84.4 | 72.3 | 41.5 |
| C1 + C4 + C2 + B3 | 57.6 | 49.5 | 76.8 | 83.8 | 72.3 | 41.0 |

### Content levers, and whose play moved Dio

On top of C1 + C4 + C2, each written before its run (22:19 to 22:52 UTC):

| Probe | Predicted, 300 seeds | 300 seeds | 10,000 seeds | Verdict |
| --- | --- | --- | --- | --- |
| `skill.wither_hex` potency 26 -> 30 | weaver 83.5 | 84.3, the others unchanged | 82.5 | right |
| `npc.iron_brawler` `atk` 155 -> 165 | ambush 49, dancer 75.5, weaver 81, bell 65 | 47.3, 75.0, 82.0, 65.3 | 51.1, 71.7, 79.4, 67.2 | right |
| `npc.dio` `hp` 1650 -> 1600 | dio 51.5 | 50.0 | 53.0 | right |
| `npc.dio` `hp` 1650 -> 1550 | dio 56 | 53.7 | 56.0 | wrong by 2.3 |
| `npc.dio` `hp` 1650 -> 1500 | dio 60 | 56.7 | 59.1 | wrong by 3.3 |
| C4 for the party's side only | dio 48 | 49.7 | 50.3 | right |
| C4 for the foes' side only | dio 54 | 54.7 | 55.2 | right |
| C4 for every debuff but the slow | dio 55, and 56 over 10,000 seeds | 54.0 | 58.0 | wrong by 0.02 on the larger sample |
| C4 for every debuff but the attack cut | dio 47 | 46.0 | 46.3 | right |
| C3 on top: a denied action priced at the target's strike, not at the actor's own hit | dio 53, ambush 50, dancer 75, weaver 84, bell 71 | 54.0, 55.7, 74.0, **86.7** (out), 70.3 | 58.0, 57.4, 74.5, 85.2, 72.1 | wrong: ambush, weaver |

### What it shows

1. **#85 stops being dangerous once C1 is in.** Alone it sent both bosses out
   (9.3 and 2.0), because Polnareff bought a buff he already held.
2. **Zero beats the finer price.** S1 is closer to what a refresh is worth and
   plays worse with C4, so the simpler rule is the one that ships.
3. **The guard's tempo no longer matters.** On top of the three, B3 moves
   nothing by more than 1.4 points and takes `weaver_gambit` three wins closer
   to its ceiling. #82 closes without it.
4. **Dio's fight fell because Kakyoin stopped slowing him.** Against Dio alone
   `emerald_snare` deals 20 HP and his free strike 26. The slow lands 18% of the
   time, not 80%, and at that chance the scorer no longer thinks it pays: the
   snare goes from 62% of his turns to none, and the strike from 11% to 68%. He
   prices the action he denies at his own hit of 26 HP, though Dio's strike
   takes 128 off him, so the old price was too high and the new one is too low.
   C3 corrects it and gives those points back.
5. **A person meets almost the same Dio.** With C4 on the foes' side alone he
   moves by 0.8 points over 10,000 seeds, and a person plays the party by hand.
6. **Two foes stop wasting turns.** Renzo Brand (`npc.flame_assassin`) spends
   33% of his turns beside Dio on his attack buff, where it was 45%, and Odile
   Marrow (`npc.hex_weaver`) casts her curse on 43% of hers, where it was 63%.
   Dio, Diavolo and the others keep their shares within four points.
7. **`weaver_gambit` is fragile.** 256 wins, and the gate fails at 260. At its
   rate of 84.4 over 10,000 seeds, a later change that only reshuffles the dice
   turns the gate red 15% of the time, where it was 1.4%. The other six are at
   0.1% or less. If it happens, measure 10,000 seeds first; the lever measured
   here is `wither_hex` at potency 30.

### Decision, recorded on 2026-12-24

The owner chose C1 + C4 + C2 with the content as it is. Not taken: `npc.dio`
`hp` 1500, which would bring his fight back to 56.7. It would answer the
party's autoplay and not the fight a person plays (points 4 and 5).

### Re-measured, shipped build, 300 seeds

Predicted before its first run: the probe win for win and byte for byte, the
thug bit-identical, the 10,000-seed row above, and all 18 skills used without a
stalemate. All five right. Two runs are byte-identical, and the report's sha256
goes from `01afe90c` to `c6f8fad0`.

| Encounter | Before | Now | Wilson 95% | Band | Median turns |
| --- | --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 100%, bit-identical | 98.7..100.0 | 85..100 | 3 |
| `matchup.assassin_ambush` | 56.7% | 56.0% (168) | 50.3..61.5 | 45..90 | 19 |
| `matchup.dio_boss` | 55.7% | 47.3% (142) | 41.8..53.0 | 35..75 | 52 -> 48 |
| `matchup.dancer_rush` | 80.0% | 79.3% (238) | 74.4..83.5 | 60..90 | 19 |
| `matchup.weaver_gambit` | 82.3% | 85.3% (256) | 80.9..88.9 | 58..86 | 23 -> 22 |
| `matchup.bell_race` | 70.3% | 69.7% (209) | 64.2..74.6 | 48..80 | 15 |
| `matchup.diavolo_boss` | 38.0% | 41.0% (123) | 35.6..46.6 | 25..55 | 73 -> 72 |

**Scorecard: fourteen of twenty-five.** Three of ten in the first sitting, six
of ten for the levers and the causes, five of five for the shipped build.

### Found and not fixed

- **A denied action is priced at the actor's own hit** (C3, first named in the
  #63 entry). It is now the scorer's largest measured error: 8.5 points in
  `dio_boss` over 10,000 seeds. Correcting it takes `weaver_gambit` one win over
  its ceiling, so it needs a retune with it and an entry of its own.

## Dio stops time

**A rules change and a content change: comparability boundary for
`matchup.dio_boss` and `matchup.diavolo_boss`.** The other five encounters are
bit-identical across it. Stopping time is what Dio is known for, and he had
stopped doing it: on none of his 111,743 actions over 10,000 seeds. It had been
23% of them against a party of three, 3% once Polnareff joined, and none by the
M4 audit. Every win rate stayed in its band meanwhile, so nothing failed.

### What changed

| What | Now | Before |
| --- | --- | --- |
| Content | `stand.the_world` carries `skill.time_stop`: 40 SP, the whole party frozen for 12 ticks, 250 tempo, no damage | `skill.tempo_halt`, shared with Jotaro: 45 SP, 6 ticks, 1,500 tempo, 60 power |
| Rule | A frozen fighter takes a turn before another lock lands on it. A turn lost to a stun does not count | Locks could be chained while the SP lasted |
| Scorer | A lock is priced once for each fighter it would hold | Once for each living target, held or not |
| Guard | One test fails when a fighter leaves a skill unused in every encounter, and on the old content it names Dio's and no other. A second fails when he stops time less than once in an average battle | Only win rates were held |

Twelve ticks is one action of an average fighter, so a stop costs each party
member about a turn. At 250 tempo Dio is up again two or three ticks later,
inside his own stop. Making `tempo_halt` cheaper was measured first and weakens
him, because it costs him a whole turn as well: at 40 SP he uses it on 25% of
his actions and the party wins 86%, at 36 SP 90% (10,000 seeds). Four
predictions there were all wrong, and three of them expected a stronger Dio.

### Predictions, written before the runs

A throwaway build on `ca47e7d`, 2026-12-23 23:53 UTC. The skill freezes for T
ticks and costs K tempo and S SP. The scorer prices a lock on a target that is
still frozen at nothing, and no rule limits the chain. "Right" is as in the
entry above.

| Row | T, K, S | Party wins, predicted | 300 seeds | 10,000 seeds | Verdict |
| --- | --- | --- | --- | --- | --- |
| A | 12, 300, 50 | 47 | 60.0 | 59.9 | wrong |
| B | 10, 300, 40 | 46 | 65.7 | 64.0 | wrong |
| C | 8, 300, 30 | 47 | 66.0 | 64.6 | wrong |
| D | 16, 300, 50 | 38 | 36.0 | 39.3 | right |
| E | 12, 1000, 50 | 60 | 88.3 | 85.3 | wrong |
| F | the scorer rule, shipped content | bit-identical | bit-identical | n/a | right |
| G | A without the scorer rule | under 30 or over 60 | 93.3 | 92.0 | right, but it named both sides |

1. **The low tempo cost carries the design.** Row E is row A with a full turn's
   cost, and Dio loses 25 points by it.
2. **Without a rule the party can be kept from acting.** With the shipped numbers
   and only the scorer to hold him back, the longest run of foe actions in a
   battle has a median of 6 and reached 20. With the rule it is 4, and 7 at most.
3. **The scorer has to count.** Reading only the chosen target, as it does for a
   status, 10% of his stops froze part of the party, and the party won 52.9%
   instead of 47.1%. Four predictions at 15 ticks and 50 SP (23:58 UTC), two of
   them right: how many stops the count repairs was guessed too high.

### Choosing the numbers

A search, so nothing here was predicted: 10,000 seeds a cell, the rule and the
count in place. The party won 49.5% before.

| Ticks, tempo | 38 SP | 40 SP | 42 SP |
| --- | --- | --- | --- |
| 12, 200 | 41.6 | 43.4 | 48.9 |
| 12, 250 | 45.3 | **47.1** | 52.1 |
| 12, 300 | 47.6 | 48.9 | 53.5 |
| 14, 300 | 36.1 | 37.9 | 43.5 |

15 ticks for 50 SP at 300 tempo is as strong, 47.6. It was not taken: he stops
time 2.2 times a battle instead of 2.7, and more of the party falls while it
cannot answer.

### Re-measured, shipped build, 300 seeds

Predicted before its first run (2026-12-24 00:08 UTC): the five encounters
bit-identical, `dio_boss` 47% and 47.1 over 10,000 seeds, `diavolo_boss` 42% and
43.5, a stop in every battle at 2.7 on average, and every skill in use. All
right. Two runs are byte-identical, and the report's sha256 goes from `c6f8fad0`
to `3ad7ff81`.

| Encounter | Before | Now | Wilson 95% | Band | Median turns |
| --- | --- | --- | --- | --- | --- |
| `matchup.dio_boss` | 47.3% | 47.0% (141) | 41.4..52.6 | 35..75 | 48 -> 60 |
| `matchup.diavolo_boss` | 41.0% | 42.0% (126) | 36.6..47.7 | 25..55 | 72 -> 71 |
| the other five | | bit-identical | | | |

What a player meets in `dio_boss`, over 10,000 seeds:

| In one battle | Before | Now |
| --- | --- | --- |
| Dio stops time | never | 2.7 times, at least once in every battle |
| He throws blades | 5.5 times | 3.1 times, on 58% of the turns right after a stop |
| Party turns, median | 35 | 37 |
| Foe turns, median | 13 | 24 |
| Longest run of foe turns, median and most | 2 and 3 | 4 and 7 |

Diavolo moves because he can no longer erase the same fighter's time twice
before that fighter has acted.

**Scorecard: eleven of twenty-four.** None of four for a cheaper `tempo_halt`,
three of seven for the designs, two of four for the count, one of four for the
two measurements below, five of five for the shipped build.

### Found and not fixed

- **A tempo cost above about 1,100 does nothing.** `end_turn` stops tempo at
  zero, and nobody acts with more than 1,000 plus one tick of speed. Capping
  every cost at 1,100 leaves the report byte for byte the same, so `grave_toll`
  at 2,000 delays its user by at most one tick more than a strike. Owing the rest
  takes `dio_boss` to 54, `diavolo_boss` to 32 and `weaver_gambit` to 88, out of
  its band (10,000 seeds). Three predictions, all wrong: `bell_race`, expected to
  leave its band, moves 3 points.
- **Josuke heals himself,** 1.3 times a battle against Dio, though his Stand's
  description says it never restores itself. Without that the party wins 5.5
  points less against Dio and 5.0 less against Diavolo; 6 each was predicted.
  Fixed in [the next entry](#signature-moves-of-the-others), as is Diavolo's Stand.
- **Jotaro's `tempo_halt` is a trap against the bosses.** Used whenever he can pay
  for it, it costs the party 5.2 points against Dio and 17.6 against Diavolo. The
  AI never picks it there; a person might.
- **Diavolo has no Stand in `data/`,** so the screen never names one.
- **`spd_up` is still in no skill,** though Silver Chariot's description promises
  speed without the armour.

## Signature moves of the others

**A rules change and a content change: comparability boundary for
`matchup.dio_boss` and `matchup.diavolo_boss`.** The other five encounters are
bit-identical across it. After Dio, the other five fighters from the series were
held against what it shows them doing, and every move of all twelve was banned
and then forced over 10,000 seeds. Three differed in a way that needed no new
skill. Kakyoin fits, and Polnareff's speed without the armour needs one.

### What changed

| Fighter | Now | Before |
| --- | --- | --- |
| Josuke | `skill.restore` has a new target kind, `other_ally`: one ally, never the user | `one_ally`. A quarter of his heals against Dio went to himself, though his Stand's description says it never restores itself |
| Jotaro | A tempo lock is shortened by the target's temporal resistance, to one tick at least. His 50% turns Dio's 13 ticks into 6, so he moves while time stands still | Resistance only lowered damage |
| Diavolo | `stand.king_crimson` carries his two moves, without a bonus | No Stand, so the screen never named one |
| Dio | A stop holds for 13 ticks | 12, too little once Jotaro thaws early |

Resistance works both ways: Dio has 50% too, so Jotaro's `tempo_halt` holds him
for 3 ticks and no longer for 6. `resolve.rs` and `ai.rs` call one function for
the ticks, so the price and the rule cannot drift apart.

### Measured before choosing, 10,000 seeds

In the throwaway build of the entry above, on top of its 12 ticks. Predictions
were written at 2026-12-24 00:06 and 00:07 UTC, before the runs.

| Change | dio | diavolo | Predicted | Verdict |
| --- | --- | --- | --- | --- |
| none | 47.1 | 43.5 | n/a | n/a |
| Josuke heals the others only | 41.6 | 38.5 | 6 lower each | right |
| A lock is shortened by resistance | 59.5 | 45.4 | 8 and 2 higher | wrong: dio, 12.4 higher |
| King Crimson | 47.1 | 43.5 | bit-identical | right |
| all three, 12 ticks | 53.6 | 40.6 | 54 and 40 | right |
| **all three, 13 ticks** | 48.5 | 40.6 | 49 and 40 | right |
| all three, 14 ticks | 42.4 | 40.6 | 44 and 40 | right |

Measured and not taken:

- **Jotaro's `tempo_halt` at 250 tempo.** He uses it no more often, and over 10,000
  seeds `weaver_gambit` goes to 86.3, past its ceiling of 86. Without its damage
  he drops it.
- **Renzo Brand frozen in Dio's stop as well.** In the series only Dio, or someone
  with his power, moves in it. The party then wins 62.5% at 12 ticks and 49.6% at
  15, or 67.2% and 54.1% with the changes above, and the content has no target
  kind for "everyone else".

### Re-measured, shipped build, 300 seeds

Seven predictions, written before its first run (2026-12-24 08:08 UTC):

| Prediction | Result | Verdict |
| --- | --- | --- |
| King Crimson alone leaves the report byte-identical | it does | right |
| five encounters bit-identical | they are | right |
| `dio_boss` 50%, and 48.5 over 10,000 seeds | 50.3 and 48.6 | right |
| `diavolo_boss` 38%, and 40.6 over 10,000 seeds | 38.3 and 40.6 | right |
| a stop in every battle, 2.6 to 2.9 on average, under 1 in 100 of them partial | every battle, 2.72, one of 27,227 | right |
| Jotaro takes a turn inside a third of the stops or more, and nobody else does | inside half; Josuke did too, once, in the partial one | wrong |
| the longest run of foe turns has a median of 4 and reaches 7 at most | 5, and 6 at most | wrong |

Two runs are byte-identical, and the report's sha256 goes from `3ad7ff81` to
`057dd907`.

| Encounter | Before | Now | Wilson 95% | Band | Median turns |
| --- | --- | --- | --- | --- | --- |
| `matchup.dio_boss` | 47.0% | 50.3% (151) | 44.7..56.0 | 35..75 | 60 -> 53 |
| `matchup.diavolo_boss` | 42.0% | 38.3% (115) | 33.0..43.9 | 25..55 | 71 -> 69 |
| the other five | | bit-identical | | | |

Over 10,000 seeds they go from 47.1 to 48.6 and from 43.5 to 40.6.

**Scorecard: ten of seventeen.** Five of six in the first table, none of four for
what was not taken, five of seven for the shipped build.

### Found and not fixed

- **Jotaro's `tempo_halt` is still a trap against the bosses.** Used whenever he
  can pay for it, it costs the party 5.2 points against Dio and 15.9 against
  Diavolo. Fixed in [the next entry](#jotaros-own-stop).
- **The support AI attacks with the SP its heals need.** Without
  `concussive_slam` Josuke heals 4.8 times a battle against Diavolo and not 2.9,
  and the party wins 61.8%. It is the party's autoplay, so a person never meets
  it, but it makes that win rate a low floor.
- **A drain is priced without the HP it returns.** Goran Pike uses `blood_drain`
  on 1% of his turns. Used whenever he can pay for it, it takes 33 to 54 points
  off the party's win rate in his four encounters. A right price needs a retune
  of all four with it.

## Jotaro's own stop

**A content change: comparability boundary for `matchup.assassin_ambush`,
`matchup.dancer_rush`, `matchup.weaver_gambit` and `matchup.bell_race`.**
`thug_solo` and both boss encounters are bit-identical across it. The owner played
the previous build by hand and reported that both bosses are hard, and that Tempo
Halt can be seen and not felt. The measurements below agree, and the entry above
had made the second one worse.

### What changed

| `skill.tempo_halt` | Now | Before |
| --- | --- | --- |
| Cost | 25 SP | 45 SP |
| Tempo | 1, so Jotaro acts again at once | a whole turn |
| Freeze | 7 ticks, for Dio too | 6 ticks, and 3 for Dio |
| Damage | none | 10 HP to Dio, 42 to Renzo Brand |

- `npc.dio` loses his 50% temporal resistance. In the last fight of the series he
  cannot move in Jotaro's stopped time, so the entry above was wrong to halve it
  for him.
- `skill.wither_hex` weakens attacks by 30% and not 26%, the lever recorded for
  `weaver_gambit` in the #85 entry. Without it that encounter would sit at 85.9
  over 10,000 seeds, under a ceiling of 86.

No rule changed.

### Why nobody felt it

Turns the party takes in a row before the next foe acts, over 4,000 battles:

| After | dio | diavolo | ambush |
| --- | --- | --- | --- |
| Tempo Halt, before | 2.0, once a battle | 4.0, once | 1.0, once |
| **Tempo Halt, now** | 4.7, twice a battle | 6.1, twice | 2.5, twice |
| Rush Barrage, before | 1.0 | 1.9 | 0.2 |

A player who tries every command in 800 imagined continuations and takes the best
chose the old Tempo Halt on none of Jotaro's 1,542 turns against Dio and on 4 of
1,217 against Diavolo. The new one is 12% and 10% of his turns.

### What a boss is like for a person

The bands measure the harness AI. These policies stand for people, in a throwaway
build, 10,000 seeds each. The casual player uses the dearest attack a fighter can
pay for on the first foe of the list, and Restore when an ally is below half. Each
row keeps the habits of the rows above it.

| How the party is played | No Tempo Halt: dio, diavolo | The old one at every chance | The new one at every chance |
| --- | --- | --- | --- |
| casually | 19.1, 15.3 | 7.4, 7.1 | 22.3, 12.4 |
| Renzo Brand first | 52.1, 15.3 | 38.4, 7.1 | 61.5, 12.4 |
| Josuke keeps his SP for Restore | 52.8, 36.8 | 43.5, 29.5 | 69.4, 41.0 |
| Kakyoin uses Emerald Snare, not Splash | 59.8, 57.4 | 49.9, 49.1 | 75.6, 61.3 |
| Polnareff opens with Rage Focus, Josuke guards when idle | 66.4, 63.3 | 62.7, 57.3 | 86.1, 67.2 |

- **The win rate is far above a casual player's,** 48.6 and 40.6 against 19.1 and
  15.3, and below a careful one's. The player of 800 continuations won 84 of 100
  against Dio and 36 of 60 against Diavolo. With the new stop and 300 continuations
  it is 59 of 60 and 36 of 60.
- **A few habits decide the bosses:** who falls first against Dio, and what Josuke
  and Kakyoin spend their SP on against Diavolo. The game says none of it.

### Measured before choosing, 10,000 seeds

51 variants of the stop, with the AI on both sides. What decides is whether the AI
chooses it, and that flips within one SP. At 7 ticks and 24 SP the stop is 7 to 12%
of Jotaro's turns in the four small encounters, and `weaver_gambit` leaves its band
at 91.1. At 25 SP it is 2 to 3%. Longer or cheaper stops put three of the four out:
10 ticks at 30 SP gives 85.2, 93.9, 95.9 and 89.6.

Of ten predictions written at 09:23 and 09:38 UTC, two were right: that random
commands win nothing, and that the careful player ignores the old stop. The others
expected casual play to do better than it does, and the small encounters to move
by 5 points and not by 20.

### Re-measured, shipped build, 300 seeds

Five predictions, written before its first run (2026-12-24 10:02 UTC): the three
bit-identical encounters, the wins of the other four, their rates over 10,000
seeds, no stalemate and no band touched, and one validator warning less. **Five of
five.** The last one had company: the validator then said that no skill deals
temporal damage. It now counts a freeze as temporal, since resistance shortens it.

| Encounter | Before | Now | Wilson 95% | Band | Over 10,000 seeds |
| --- | --- | --- | --- | --- | --- |
| `matchup.assassin_ambush` | 56.0% | 58.3% (175) | 52.7..63.8 | 45..90 | 57.6 -> 59.7 |
| `matchup.dancer_rush` | 79.3% | 77.0% (231) | 71.9..81.4 | 60..90 | 77.2 -> 76.6 |
| `matchup.weaver_gambit` | 85.3% | 84.3% (253) | 79.8..88.0 | 58..86 | 84.4 -> 84.4 |
| `matchup.bell_race` | 69.7% | 71.7% (215) | 66.3..76.5 | 48..80 | 72.3 -> 73.3 |

Two runs are byte-identical, and the report's sha256 goes from `057dd907` to
`072a7842`.

**Scorecard: seven of fifteen.**

### Found and not fixed

- **The AI does not price the turn a skill gives back,** so it stops time on under
  4% of Jotaro's turns, and never against a boss. Made to do it whenever it holds
  everyone, it wins 70.5% against Dio and 36.8% against Diavolo. A right price would
  move all six encounters and needs a retune with it.
- **Against Diavolo the stop is for the right moment.** Used at every chance it
  costs a casual player 3 points: he is one foe, and the SP is worth more in Rush
  Barrage. It costs nothing since [the next entry](#nobody-dodges-in-stopped-time).

## Nobody dodges in stopped time

**A rules change: comparability boundary for every encounter except
`matchup.thug_solo` and `matchup.diavolo_boss`,** which are bit-identical across it.
The owner asked for it after playing the previous build: an attack on someone who is
frozen has to land, unless that someone can stop time too.

### What changed

- **A fighter with ticks of a freeze left cannot dodge.** The exception is a fighter
  who knows a skill that freezes every opponent, which today means Jotaro and Dio. The
  accuracy roll is drawn all the same, so a battle runs as before up to the first miss
  that becomes a hit.
- **`npc.dio` `hp` 1650 -> 1550.** The rule helps him more than it helps the party. His
  own stop holds three fighters who could still sidestep his blades.

### Why Diavolo is no exception

He erases time and does not stop it, and the series does not say what happens when the
two meet. Measured for a person, 10,000 seeds, with the policies of
[the entry above](#what-a-boss-is-like-for-a-person):

| A frozen Diavolo | Casual, the stop at every chance | Every habit in the table |
| --- | --- | --- |
| dodges as before | 12.4 | 67.2 |
| **cannot dodge** | 15.2 | 69.3 |
| saw it coming: the first blow misses, the rest land | 4.4 | 51.3 |
| is never frozen, because the player does not use it | 15.3 | 63.3 |

The third row is the most tempting on paper and makes Tempo Halt a trap. The second one
also fits what the series does say: in stopped time only
[someone with the same power](https://jojowiki.com/The_World) can move.

### What it does to Dio, and the lever

With his old HP the party wins 42.3% of 10,000 battles, where it won 48.6%, and a casual
player 15.3%, where it was 19.1%. The goal was the fight the owner had just called fair.

| Lever | AI, 10,000 seeds | Casual | Casual with the stop | Every habit |
| --- | --- | --- | --- | --- |
| before this entry | 48.6 | 19.1 | 22.3 | 86.1 |
| `hp` 1650 | 42.3 | 15.3 | 17.5 | 84.6 |
| `hp` 1600 | 44.7 | 18.3 | 21.1 | 86.2 |
| **`hp` 1550** | 47.1 | 21.8 | 25.4 | 87.7 |
| `hp` 1500 | 49.6 | 25.8 | 30.2 | 89.0 |
| his stop at 12 ticks and not 13 | 46.9 | 17.2 | 22.0 | 88.3 |

A shorter stop does it too. The owner had approved its length, so the HP moved.

### Re-measured, shipped build, 300 seeds

Four predictions, written before its first run (2026-12-24 11:54 UTC): the two
bit-identical encounters, the wins of the other five, their rates over 10,000 seeds, and
no stalemate, no band and no signature-move test touched. **Four of four.**

| Encounter | Before | Now | Wilson 95% | Band | Over 10,000 seeds |
| --- | --- | --- | --- | --- | --- |
| `matchup.assassin_ambush` | 58.3% | 59.3% (178) | 53.7..64.7 | 45..90 | 59.7 -> 60.2 |
| `matchup.dio_boss` | 50.3% | 47.7% (143) | 42.1..53.3 | 35..75 | 48.6 -> 47.1 |
| `matchup.dancer_rush` | 77.0% | 77.0% (231) | 71.9..81.4 | 60..90 | 76.6 -> 77.0 |
| `matchup.weaver_gambit` | 84.3% | 84.7% (254) | 80.2..88.3 | 58..86 | 84.4 -> 84.6 |
| `matchup.bell_race` | 71.7% | 72.7% (218) | 67.4..77.4 | 48..80 | 73.3 -> 73.7 |

Two runs are byte-identical, and the report's sha256 goes from `072a7842` to `3e1cc47e`.

Of the thirteen predictions before it, written at 11:31 and 11:32 UTC, seven were right.
The rule alone cost the party 6.3 points against Dio where 2.6 were expected.

**Scorecard: eleven of seventeen.**

### What every skill is worth to a person

The owner asked which skills are a must and which are useless. Every combination of one
simple habit per fighter was played: whom to hit first, when to stop time, what each of
the four spends SP on. That is 5,592 plans against Dio, 1,584 against Diavolo and 75 in
each small encounter. The best plan wins 95.3% and 84.4% of 10,000 battles against the
two bosses, and at least 97% of every small encounter:

1. Jotaro stops time whenever it holds everyone. Between two stops he uses Strike, to
   have the SP for the next one.
2. Josuke spends SP on Restore alone, for anyone below 70%.
3. Kakyoin slows the target with Emerald Snare, and uses Strike while it is slow.
4. Polnareff keeps Rage Focus up, and uses Riposte on a target it has not weakened.
5. Against Dio, Renzo Brand falls first.

The table is the best plan with the skill minus the best plan without it, in points.

| Skill | dio | diavolo | ambush | dancer | weaver | bell | Verdict |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Josuke, Restore | +51.1 | +63.4 | n/a | n/a | n/a | n/a | a must |
| Jotaro, Tempo Halt | +29.6 | +16.2 | +14.8 | +7.2 | +0.2 | +3.9 | a must |
| Polnareff, Riposte | +3.8 | +19.0 | n/a | n/a | n/a | n/a | a must against Diavolo |
| Kakyoin, Emerald Snare | +3.3 | +17.1 | -0.9 | -0.1 | 0.0 | +1.9 | a must against Diavolo |
| Polnareff, Rage Focus | +2.8 | +5.5 | n/a | n/a | n/a | n/a | useful |
| Jotaro, Rush Barrage | -0.8 | -1.4 | +7.9 | +1.4 | 0.0 | +8.4 | for the small encounters |
| Kakyoin, Emerald Splash | -0.3 | -17.1 | +0.9 | +0.1 | 0.0 | -1.9 | for two foes, never for one |
| Josuke, Concussive Slam | -4.6 | -10.2 | n/a | n/a | n/a | n/a | never worth its SP |

- **Concussive Slam is the one skill of the party that is useless,** and Josuke fights
  only in the two boss encounters. Its stun lands 5% of the time on either boss, and its
  22 SP are more than a Restore.
- A casual player is better off with Splash than with Snare in the small encounters, by 4
  to 12 points. The Snare gains from what the others do and the Splash does not.
- Guard is worth 2 points or less to Josuke. A player who tries every command in 300
  imagined continuations still guards on 6 to 29% of the turns against the bosses.
- **Among the foes, the AI plays one of them wrong.** Goran Pike uses Concussive Slam on
  60% of his turns, and without it he turns to Blood Drain and takes 16 to 28 points off
  the party's win rate. The price of a drain is why, see
  [the signature moves](#signature-moves-of-the-others).
- Erase Time is on 29% of Diavolo's turns and worth 4 points to him, Crimson Rage 37.

### One tip per encounter

After a defeat the screen now gives the one habit that helps most. Win rate of the casual
player over 10,000 seeds, without the tip and with it:

| Encounter | The tip | Without | With |
| --- | --- | --- | --- |
| `matchup.assassin_ambush` | stop time whenever you can | 73.9 | 94.6 |
| `matchup.dio_boss` | Renzo Brand first | 21.8 | 51.0 |
| `matchup.dancer_rush` | stop time often | 88.2 | 97.9 |
| `matchup.weaver_gambit` | Goran Pike first | 80.6 | 99.5 |
| `matchup.bell_race` | stop time, and use it on Ansel Crow | 79.0 | 95.8 |
| `matchup.diavolo_boss` | SP for Restore, and Emerald Snare | 15.3 | 57.4 |

`matchup.thug_solo` has one too, and nobody loses it.

## Nobody resists a condition in stopped time

**A rules change: comparability boundary for `matchup.dio_boss` only.** The other six
reports are bit-identical across it. The owner asked for it after four boss fights: a
frozen Diavolo kept resisting, and someone who cannot move should not. Whoever can stop
time too is the exception, as for the dodge.

### What changed

- **A frozen fighter who cannot stop time takes every condition that reaches it.** The
  draw is made all the same, so the dice after it do not shift. The scorer knows.
- **The word on the screen was wrong as well.** A second freeze that finds its target
  still owed a turn said "resist" too. It now says "no effect".

Before this, a freeze did nothing for a condition, and half of Diavolo's 110 will came off
every chance: Riposte 75% to 20%, Emerald Snare 80% to 25%, Concussive Slam 40% to 5%.

### Measured before choosing, 10,000 seeds

"Half way" is the middle between the old chance and the printed one. The casual players
and the plans are those of [the entry above](#what-every-skill-is-worth-to-a-person).

| Party's win rate | Before | Half way | The printed chance | Certain, but not a stun | **Certain** |
| --- | --- | --- | --- | --- | --- |
| Dio, AI | 47.1 | 46.2 | 46.1 | 45.3 | 45.9 |
| Dio, casual | 21.8 | 21.2 | 21.2 | 20.5 | 22.0 |
| Dio, casual with the stop | 25.4 | 25.1 | 24.8 | 24.4 | 26.3 |
| Dio, the best plan | 95.3 | 95.2 | 95.3 | 95.5 | 95.7 |
| Diavolo, AI | 40.6 | 40.6 | 40.6 | 40.6 | 40.6 |
| Diavolo, casual | 15.3 | 15.3 | 15.3 | 15.3 | 15.3 |
| Diavolo, casual with the stop | 15.2 | 21.2 | 22.0 | 24.1 | 27.4 |
| Diavolo, the best plan | 84.4 | 92.8 | 94.6 | 96.7 | 96.7 |
| Diavolo, the same with Concussive Slam on him while frozen | 80.6 | 95.4 | 96.2 | 98.2 | 99.4 |

- **Certain won, because it is one rule with the dodge** and moves no other number much.
- **Diavolo is no exception.** With one, this change would do nothing for the player
  against either boss, and [the reason from the dodge](#why-diavolo-is-no-exception) holds.
- **Concussive Slam is worth its SP at last,** 2.7 points of it, on a frozen Diavolo. It
  was the one useless skill of the party. A player who tries every command used it 39 times
  on a frozen Diavolo in 60 battles, and 13 times otherwise. The other rows of the table of
  skills are from before this rule.
- **Tempo Halt helps a casual player against Diavolo now,** by 12 points. Without better
  habits it had been worth nothing there.

If he turns out too easy, 15% temporal resistance is the lever: the last three rows become
24.6, 86.0 and 95.9 ([done](#diavolo-shortens-a-freeze)). More HP is not. At 3,200 the party still wins 97.7% with the last
plan, and a casual player who never stops time falls from 15.3 to 4.3.

### The tip against Diavolo

It named two habits, SP for Restore and Emerald Snare. With the stop as a third the casual
player wins 79.9% and not 57.4%, where the stop added 6.7 points before. So the tip names
all three.

### Re-measured, shipped build, 300 seeds

| Encounter | Before | Now | Wilson 95% | Band | Over 10,000 seeds |
| --- | --- | --- | --- | --- | --- |
| `matchup.dio_boss` | 47.7% | 44.3% (133) | 38.8..50.0 | 35..75 | 47.1 -> 45.9 |

The report's sha256 goes from `3e1cc47e` to `a326d8c7`. A player who tries every command in
300 imagined continuations beats Diavolo in 56 of 60 battles, where it was 36, and Dio in 39
of 40, where it was 38.

Seven predictions were written before any run (2026-12-28 05:58 UTC) and five before the
first 300-seed run (06:20 UTC).
**Scorecard: eight of twelve.**

- The AI was expected to gain against Diavolo. It never stops time against a single foe,
  so nothing moved.
- Dio's 300 seeds were expected to give 136 to 142 wins. The guess was 2 to 4 points over
  10,000 seeds for the rule itself, and it cost 1.2.
- Slam was expected to pay only where a stun is certain. It pays 1.6 points at its printed
  chance too.

## Diavolo shortens a freeze

**A content change that no report shows.** All seven are bit-identical across it, sha256
`a326d8c7`, because the harness AI never stops time against a single foe. It changes the
fight for a person. The owner chose it after playing the build of
[the entry above](#nobody-resists-a-condition-in-stopped-time), which had named it as the
lever.

`npc.diavolo` gets `"temporal": 15` in its `resist` table. Ticks are whole numbers and
rounded down, so Tempo Halt holds him for 5 ticks and not 7, and any value from 15 to 28
does the same. From 1 to 14 it is 6 ticks. In the best plan the party takes 4.9 turns
after a stop before he acts, and not 5.5.

### Measured, 10,000 seeds

| Party's win rate | None | 10%, 6 ticks | **15%, 5 ticks** | 30%, 4 ticks |
| --- | --- | --- | --- | --- |
| AI | 40.6 | 40.6 | 40.6 | 40.6 |
| Casual | 15.3 | 15.3 | 15.3 | 15.3 |
| Casual with the stop | 27.4 | 26.9 | 24.6 | 17.5 |
| Casual with every habit of the tip | 79.9 | 81.5 | 79.6 | 77.0 |
| The best plan | 96.7 | 93.7 | 86.0 | 79.7 |
| The same with Concussive Slam on him while frozen | 99.4 | 98.4 | 95.9 | 82.2 |
| Every command tried in 300 continuations, 60 battles | 56 | not run | 56 | 56 |

- **It takes the edge off a fixed plan and leaves the rest alone.** The tip is as good as
  before, and a player who never stops time notices nothing.
- **It does not stop a player who thinks ahead.** Not even 30% does, so more of it would
  only punish the simple plans. A harder Diavolo for that player needs another lever.
- **Slam is worth 9.9 points on a frozen Diavolo now,** where it was 2.7.

Five predictions were written before any run (2026-12-31 14:36 UTC). The wrong one expected
45 to 53 wins from the player who thinks ahead.
**Scorecard: four of five.**

## Known limitations of the harness itself

Recorded here so a number is not over-read:

- **~~Healing is not attributed.~~ Fixed in issue #11.** `Event::Healed` now
  carries an actor and `CombatantStats` reports `healing_done`. Regeneration is
  reported as `Event::StatusHealed` and is deliberately credited to nobody.
- **~~Twelve seeds is a small sample.~~ Fixed in issue #12**, and it was worse
  than this list claimed. The figure quoted here for a year was 8.3 points, which
  is granularity rather than sampling error; the true standard error at twelve
  seeds was around 14. Now 300 seeds and about +/-2.9.
- **~~`miss%` is inflated for area skills.~~ Fixed in issue #8.**
- **~~The curve is void.~~ Re-swept at 300 seeds in issue #14**, under current
  rules, with the control reproducing shipped content exactly.
- **~~The probe roster is a hand-maintained copy and drifts silently.~~ Guarded
  since issues #30 and #31.** It carried no resistance tables for two milestones
  without any error, because `resist` is `#[serde(default)]`: a schema field that
  defaults gracefully makes migration painless and makes drift invisible.
  `validate_data.py --mirror data` now compares the seven `MIRROR_FIELDS` of every
  mirrored combatant against `data/` and exits non-zero on any difference, and CI
  runs it on every push. The guard was verified in both directions, including a
  deliberate one-point `hp` change that correctly turned it red. **Two gaps
  remain:** a combatant absent from the probe roster entirely is not mirrored and
  therefore not checked, and `stand` is deliberately outside `MIRROR_FIELDS`
  because the probe clones legitimately differ there. A control row that does not
  reproduce shipped content in every digit is still proof the sweep is void.
- **Cross-references in this file decay the same way.** Two skills were recorded
  as "tracked by issues #15 and #16" for two milestones while no such issue
  existed; see the correction in the #9 entry. A citation is a claim and should
  be checked when it is carried forward, not assumed to have been checked by
  whoever wrote it first.
- **Confidence is not reported, only the point estimate.** `balance_bounds`
  compares a single measured percentage against a band and says nothing about how
  precisely that percentage is known. At 300 seeds the interval is narrow enough
  that this rarely matters, but the gate would report a 47% reading and a 34%
  reading with identical confidence. Reporting the interval alongside the
  estimate would make the instrument honest about itself.
- **~~The scorer prices a skill without ever seeing its target.~~ Fixed in #22
  (resistance), #33 (defence) and #85 (will and active statuses).** It still does
  not see what the target would have done, so it prices a denied action at the
  actor's own hit. The #85 entry has what that costs.
- **~~Nothing warns when a paid skill is weaker than the basic attack.~~**
  `validate_data.py` does, below a total power of 100.
- **SP recovery is silent.** `recover_sp` deliberately emits no event, so the
  Godot HUD cannot show a player where their SP came from. `sp/b` above a
  combatant's `max_sp` is the only visible signal.
- **`sp/b` is derived by the CLI, not by the report.** `bin/balance.rs` computes
  it with truncating integer division while every neighbouring column rounds half
  up through `divide_rounded`. Cosmetic in size; tracked as issue #25.
- **A rules change resets the series.** RNG draw order is part of the rules, so
  after any edit to `ai.rs`, `resolve.rs`, `state.rs` or `battle.rs` the same seed
  no longer reproduces the same battle. Issue #9 crossed this boundary six times;
  issue #10 crossed it once; issues #11, #12, #14 and #15 crossed it zero times.
- **A roster change resets it too, and that is easier to miss.** Issue #15 added
  one combatant to one party and every figure in that encounter moved, including
  the *enemy's* choice of skill. A content edit that changes who is standing in a
  fight is a comparability boundary even though no code changed. See boundary 6.
- **One row survived a boundary it should not have.** `Flame Assassin` in
  `dio_boss` was effectively constant across two boundaries (305 at `7f72a4f`,
  304 at `f6ba445`). Until that is explained, treat "bit-identical" as evidence
  only when a *whole matchup* reproduces, never a single row.
- **The harness plays worse than a careful player and better than a casual one.**
  Auto-battle scores each affordable skill once and never sets up a combination
  across turns. An AI-vs-AI win rate is therefore a floor for a competent player,
  not an estimate of anyone's experience. Measured against both bosses in
  [Jotaro's own stop](#what-a-boss-is-like-for-a-person), and with 7,476 simple
  plans in [the entry after it](#what-every-skill-is-worth-to-a-person).
- **The AI's skill choice responds to enemy `atk` through an unidentified
  channel.** Kakyoin's `emerald_snare` share falls monotonically as the enemy
  gets stronger, with nothing the skill counters having changed. Tracked as issue
  #27, with a candidate mechanism from #33 noted in the #14 entry. Until it is
  explained, treat any measured action mix as descriptive rather than as evidence
  of intended behaviour.
- **An enemy's action mix depends on how many people it is fighting.** Dio's
  `blade_volley` share went 3% -> 46% when the party gained a fourth member,
  because `affected_count` prices an area skill per target. Any action mix
  recorded in this file is a property of the party that was standing opposite it.
- **~~Only five of eleven skills are ever used.~~ Eleven of thirteen as of
  `07af985a`.** Two remain: `guard_stance` and `rage_focus`, both declined
  correctly on their own numbers, and unlike earlier statements of this line,
  "correctly" is now verified: `ai.rs` carries
  `bracing_is_declined_at_the_potency_the_game_ships` and
  `an_attack_buff_worth_less_than_one_hit_is_declined`. Tracked as issue **#29**
  (previously miscited here as #15 and #16).
- **`skill.tempo_halt` is still mispriced, in the other direction.** The scorer
  values a lock as the actions it *denies*; a lock defers, not removes. Dio used
  it on 23% of his turns against a three-person party and 3% against a
  four-person one, so the mispricing was masked rather than fixed. He now has
  [a time stop of his own](#dio-stops-time), and Jotaro's gives him his turn back,
  which is not priced either. If #29 finds a missing payoff horizon, this and #29
  are the same defect seen from opposite sides.
- **The curve in [`BALANCE-CURVE.md`](BALANCE-CURVE.md) is a property of the
  current rules, not a constant.** Replace the table rather than appending to it,
  and re-sweep after any change to `resolve.rs`, `ai.rs`, the party roster or the
  skill list.
