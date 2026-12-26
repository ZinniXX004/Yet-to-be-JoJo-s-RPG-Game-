# The win-rate curve

> Re-measured 2026-12-26 at commit `5b3417a` with `tools/probe/`, over 300 seeds
> per row, and over 10,000 where a claim needs more precision. Supersedes the sweep
> of 2026-07-30, kept below under *The July table*, and the `0.3.0` sweep, under
> *The retracted table*. Companion to `BALANCE-LOG.md`, which records changes; this
> file records the one measurement that changes have been guessing at.
>
> Older sections use the names of their day. The Flame Assassin is now Renzo Brand,
> the Iron Brawler is Goran Pike and the Hex Weaver is Odile Marrow; their ids did
> not change.

## Why this exists

Six content changes (A through F) moved the enemy-to-party damage ratio of
`matchup.assassin_ambush` from 0.32 to 0.65 and left the win rate at 100% every
single time. Each change was sized against a threshold of "about 0.8" that
appears in the Change D entry as if it were a finding. It was not. It was a
guess, and nothing between 0.69 and 0.92 had ever been measured on any
encounter.

A sweep costs one run. Six changes cost six rounds of edit, push, pull, run,
read. The sweep should have come first.

## Method

`tools/probe/combatants.probe.json` holds eight shipped combatants plus seven
clones of Goran Pike that differ in exactly one field: `atk`. Same hp, def, spd,
will, stand, skills, AI profile **and resistance table**.

`tools/probe/matchups.probe.json` holds seven copies of `matchup.assassin_ambush`
that differ in one field that matters: which clone stands beside Renzo Brand. Same
party, same 300 seeds (`1..=300`), same 300-turn limit.

```text
cd src
cargo run -q -p rpg-core --bin balance -- \
    --combatants ../tools/probe/combatants.probe.json \
    --matchups   ../tools/probe/matchups.probe.json \
    --no-fail
```

Neither file is reachable from the game, the data validator or the CI gate. The
gate is `balance` with no arguments, which can only read the content compiled
into the binary by `include_str!`.

### What this sweep had to fix before it could run

The clones had fallen behind again. Goran Pike shipped with `def` 15 and `atk` 155
while all six clones kept `def` 48, and no row had his `atk`, so there was no
control. The clones now have `def` 15 and `probe.curve_a155` is new. Their skill
list also named `blood_drain`, which he now gets from his Stand; that changed no
battle.

### The control

`probe.curve_a155` is the shipped encounter with the combatant renamed. Both
report 300 battles, 178 won, 122 lost, 59%, 19 turns median, 10 shortest, 28
longest, and agree on every combatant row and every skill-use count. The report on
shipped content has the sha256 `3e1cc47e` that `BALANCE-LOG.md` recorded on
2026-12-24, and two runs of each sweep are byte-identical.

## The curve

Party HP is **1140**: Jotaro 620, Kakyoin 520. Neither Star Platinum nor
Hierophant Green grants `hp`, so no stand bonus applies. Foe HP is **1340**: Renzo
Brand 640, probe 620 plus Iron Hymn's `hp: 80`.

"Output" is damage dealt per battle, summed across a side. The interval is Wilson's.

| Probe | `atk` | Foe out/b | Party out/b | Foe out / party HP | Exchange ratio | Win rate (won) | 95% interval | Over 10,000 seeds | Jotaro alive | Turns |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `a075` | 75 | 648 | 1339 | 0.57 | 0.57 | **98%** (294) | 96..99 | 98.0% | 96% | 20 |
| `a105` | 105 | 784 | 1318 | 0.69 | 0.70 | **86%** (259) | 82..90 | 90.4% | 82% | 20 |
| `a135` | 135 | 910 | 1266 | 0.80 | 0.85 | **70%** (209) | 64..75 | 73.5% | 65% | 20 |
| `a155` | 155 | 956 | 1232 | 0.84 | 0.91 | **59%** (178) | 54..65 | 60.2% | 55% | 19 |
| `a165` | 165 | 985 | 1207 | 0.86 | 0.96 | **53%** (160) | 48..59 | 53.5% | 49% | 18 |
| `a195` | 195 | 1047 | 1118 | 0.92 | 1.10 | **36%** (107) | 30..41 | 37.3% | 33% | 18 |
| `a225` | 225 | 1077 | 1038 | 0.94 | 1.22 | **24%** (71) | 19..29 | 25.8% | 22% | 16 |

`a155` is the shipped encounter. **Exchange ratio** is
`(foe out / party HP) / (party out / foe HP)`: how fast each side is being
killed, relative to each other. See *Pricing a new enemy* for why it is there.

### Goran Pike's defence moved the curve, the rules hardly did

On the six rows it shares with July the curve is higher by 2 to 20 points. To see
why, the July build and today's each ran both rosters. Win rates over 10,000 seeds:

| `atk` | July build, `def` 48 | Today's build, `def` 48 | July build, `def` 15 | Today's build, `def` 15 |
| --- | --- | --- | --- | --- |
| 75 | 95.3 | 95.7 | 97.9 | 98.0 |
| 105 | 80.3 | 81.6 | 89.4 | 90.4 |
| 135 | 56.5 | 58.6 | 71.4 | 73.5 |
| 165 | 36.3 | 37.0 | 52.3 | 53.5 |
| 195 | 22.7 | 23.4 | 37.2 | 37.3 |
| 225 | 15.0 | 14.9 | 26.3 | 25.8 |

- **`def` 48 to 15** is worth 2 to 17 points to the party, most at `atk` 165.
- **Everything else since July** (the scorer, the skills, stopped time) is worth 2.1
  points at most. That is the net of all of it, in this encounter alone; the single
  steps are in `BALANCE-LOG.md`.

### Writing the ratio out in full

The definition above has been misread three times in this project's own history,
twice in `BALANCE-LOG.md`, so here it is at full width, including the healing
term that `matchup.dio_boss` needs:

`ratio = (foe out/b / (party HP pool + party healing/b)) / (party out/b / foe HP pool)`

- It is **not** `foe out/b / party out/b`. That quantity ignores both HP pools,
  and it is the form the log twice recorded by mistake.
- Healing belongs in the **defending** pool. Josuke heals 853 per battle in
  `matchup.dio_boss`, more than Jotaro's entire HP bar; leaving it out
  understates the party pool by a quarter.
- Both outputs are per battle, summed across a side, as everywhere else here.

### The axis is nearly degenerate in fixtures the party wins

| Encounter, shipped | Party out/b | Foe HP pool | Quotient |
| --- | --- | --- | --- |
| `weaver_gambit` | 1366 | 1390 | 0.98 |
| `dancer_rush` | 1278 | 1320 | 0.97 |
| `bell_race` | 1201 | 1260 | 0.95 |
| `assassin_ambush` | 1232 | 1340 | 0.92 |

The party stops dealing damage the moment the last foe dies, so in any encounter
it usually wins, its per-battle output is pinned to the pool it had to chew
through. The second term of the ratio is therefore close to 1 by construction,
and the ratio quietly collapses onto `foe out/b / party HP`, the axis that
finding 6 below declares dead above 0.9. Use the exchange ratio to **size** an
encounter that has not been run. Do not use it to **explain** one that has.

### What the axis gets wrong on the 0.4.0 encounters

| Encounter | Ratio | Curve says | Measured | Error | Error in August |
| --- | --- | --- | --- | --- | --- |
| `dancer_rush` | 0.783 | 77% | 77% | 0 | +1 |
| `bell_race` | 0.797 | 75% | 73% | +2 | +2 |
| `weaver_gambit` | 0.670 | 89% | 85% | +4 | +8 |

The first two misses are inside the sampling error. The largest is still Odile
Marrow, whose signature skill deals no damage at all: the numerator credits her
with `strike` alone, and a party HP pool cannot record a debuff. Four points are
also close to the sampling error, so this sweep alone would not prove it. Keep
pricing an enemy on its damage, with its status effects treated as unmeasured.

### What the shape says

1. **It is a smooth monotone decline. There is no plateau and no cliff.**
   Win rate falls 98, 86, 70, 59, 53, 36, 24. Rows 30 `atk` apart have intervals
   that do not overlap; `a155` overlaps both neighbours, which 10,000 seeds
   separate.

2. **The shipped encounter still sits on the steepest part of the curve.** Over
   10,000 seeds a point of enemy `atk` costs 0.25, 0.56, 0.67, 0.67, 0.54 and 0.38
   points of win rate from one row to the next. The steepest stretch is now `atk`
   135 to 165, where it was 105 to 135, and it is gentler than July's 0.8. A
   ten-point change to `atk` moves this encounter by about seven points, so
   re-measure it after any change touching Jotaro, Kakyoin, Renzo Brand or Goran
   Pike.

3. **Jotaro's HP bar is the win condition, a little less strictly than in July.**
   He is alive in 96, 82, 65, 55, 49, 33 and 22% of the battles, 1 to 5 points
   under the win rate, where the gap was 3 at most. Kakyoin finishes a few fights
   without him. Kakyoin's own survival is 58, 36, 25, 20, 17, 11 and 7%, far below
   the win rate everywhere, so his death is still a symptom.

4. **Fights hardly get shorter as the enemy gets stronger.** The median is 20, 20,
   20, 19, 18, 18, 16, and 19 on the first five rows over 10,000 seeds. July's
   clean fall from 22 to 16 is gone. Median turn count is not a difficulty signal.

5. **Damage is close to proportional to `atk` per action, and saturates per
   battle.** One probe action deals 0.99, 0.98, 0.97, 0.96, 0.95, 0.93 and 0.89
   times `atk`. The likely cause of the slow fall is that a hit is cut off at the
   HP its target has left (inferred, not measured). Per battle the probe deals 289,
   428, 558, 624, 656, 721 and 759: `atk` triples and output grows 2.6 times. Per
   median turn that is 0.19 to 0.22 times `atk`, not constant to 4% as in July.

6. **The ratio axis dies above 0.9.** `Foe out / party HP` moves only 0.92 to 0.94
   across the last two rows while the win rate falls from 36% to 24%. It is partly
   an *outcome* of the fight rather than an input to it. The exchange ratio does
   not have this problem: it moves 1.10 to 1.22 over the same rows. A 50% win rate
   falls at a ratio of about 0.97, or `atk` 171.

## How sensitive the win rate is, and how wide a band must be

The 0.4.0 readings of August supplied the measurement this file was missing: the
same encounter, twice, differing only in one status duration. It was not repeated
in December, so read it as an order of magnitude.

`matchup.weaver_gambit` with `wither_hex` at duration 8 delivered 89.8 damage per
party action and won 77% (232 of 300). At duration 3 it delivered 96.0 and won
87% (260 of 300). Same roster, same stats, same 300 seeds, same engine.

- +6.9% party damage per party action produced +10 points of win rate.
- **About 1.45 win-rate points per 1% of party throughput.**

Two consequences, both of which have already cost this project commits:

1. **A ten-point band is unreachable.** A 1% throughput change is smaller than
   almost any single-field content edit, and the 1.45 points it buys are smaller
   than the 6-point sampling interval at 300 seeds. A band narrower than about
   25 points will be crossed by changes too small to predict in advance. The
   shipped widths are `weaver_gambit` 28, `dancer_rush` 30, `bell_race` 32,
   `diavolo_boss` 30, `dio_boss` 40, `assassin_ambush` 45.
2. **A prediction range of plus or minus four points is not honest here.** It
   claims to know the party's throughput to within 3% before the run, which no
   reading in this project has ever supported.

This is a local slope near 80% win rate, on this party, from one pair of
readings. Finding 2 above states the same sensitivity in the enemy's units:
about 0.7 win-rate points per point of enemy `atk`.

## The July table

Measured 2026-07-30 at commit `60667aa0`, over the same 300 seeds, with
`npc.iron_brawler` at `def` 48. Superseded by the table above and kept as history.
Built again from that commit on 2026-12-26, it reproduces in every win rate. Its
intervals are the normal approximation, not Wilson's.

| Probe | `atk` | Foe out/b | Party out/b | Foe out / party HP | Exchange ratio | Win rate | 95% interval | Jotaro alive | Turns |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `a075` | 75 | 694 | 1337 | 0.61 | 0.61 | **96%** | 94..98 | 93% | 22 |
| `a105` | 105 | 845 | 1310 | 0.74 | 0.76 | **81%** | 77..85 | 78% | 21 |
| `a135` | 135 | 975 | 1244 | 0.86 | 0.92 | **53%** | 47..59 | 51% | 21 |
| `a165` | 165 | 1044 | 1150 | 0.92 | 1.07 | **34%** | 29..39 | 33% | 19 |
| `a195` | 195 | 1080 | 1048 | 0.95 | 1.21 | **20%** | 16..25 | 19% | 17 |
| `a225` | 225 | 1101 | 953 | 0.97 | 1.36 | **12%** | 8..16 | 12% | 16 |

`a135` was the control: 158 won, 142 lost, and the shipped encounter in every digit.

### Two things that sweep had to fix before it could run

The probe roster had silently stopped being a clone.

1. **No combatant in it had a `resist` table.** Issue #10 added elemental
   resistance, and the field is `#[serde(default)]`, so a file written before it
   loads without complaint as an empty table. The clones were taking full
   physical damage from Jotaro where the shipped Iron Brawler takes 25% less, and
   ordinary psychic damage from Kakyoin where the shipped one takes 25% more.
   Every clone was given `{ physical: 25, psychic: -25 }` verbatim.
2. **The control had moved and nobody had moved it.** Change G shipped
   `npc.iron_brawler.stats.atk` 105 -> 135, so `a105` stopped being the shipped
   creature two releases ago. The control became `probe.curve_a135`.

Had the sweep run without these, the gap between control and shipped encounter
would have mixed six rules changes with one missing resistance table, and there
would have been no way to separate them afterwards.

## The retracted table

Measured 2026-07-29 at commit `75eba6d6`, twelve Fibonacci seeds, `0.3.0` rules,
no resistance in the engine. Kept because a retracted measurement is still
evidence, and because this project has already retracted one curve claim (the
invented "bend at 0.8", actually 0.65-0.74).

| Probe | Enemy `atk` | Foe output/battle | Ratio | Win rate | Turns (median) |
| --- | --- | --- | --- | --- | --- |
| ~~`a105`~~ | ~~105~~ | ~~736~~ | ~~0.65~~ | ~~**100%**~~ | ~~18~~ |
| ~~`a135`~~ | ~~135~~ | ~~847~~ | ~~0.74~~ | ~~**67%**~~ | ~~19~~ |
| ~~`a165`~~ | ~~165~~ | ~~925~~ | ~~0.81~~ | ~~**67%**~~ | ~~17~~ |
| ~~`a195`~~ | ~~195~~ | ~~993~~ | ~~0.87~~ | ~~**42%**~~ | ~~17~~ |
| ~~`a225`~~ | ~~225~~ | ~~1128~~ | ~~0.99~~ | ~~**8%**~~ | ~~16~~ |

### The comparison issue #14 asked for cannot be made

Issue #14 says the gap between the control and the shipped encounter "**is** the
measurement of what the rules changes did". It is not, and the reason is
instructive.

A twelve-seed reading carries roughly +/-14 points of standard error. Put 95%
intervals on the old rows and compare them to July's:

| `atk` | Old | Old 95% interval | July | Contradicted? |
| --- | --- | --- | --- | --- |
| 105 | 100% | 76..100 | 81% | no |
| 135 | 67% | 39..94 | 53% | no |
| 165 | 67% | 39..94 | 34% | **yes** |
| 195 | 42% | 15..72 | 20% | no |
| 225 | 8% | 0..36 | 12% | no |

**Four of the five old points cannot disagree with anything.** Their intervals
are so wide that the new values fall inside them, so the differences are not
evidence that the rules changed the curve; they are equally consistent with the
old instrument having been unable to see. Differencing the two tables would
produce five numbers of which four are noise, and there would be no way to know
which four.

So the old table is **retracted, not differenced**. What the six rules changes
did to this curve is not recoverable from the record, and the honest response is
to say so rather than publish a delta the data does not support. The lesson is
the same one issue #12 arrived at from the other direction: a measurement taken
with an instrument too coarse is not a cheap version of the real thing, it is an
absence of information that looks like a number.

### The one thing that is genuinely overturned

> **There is a plateau at 67% spanning ratio 0.74 to 0.81.** Two independent
> points, `a135` and `a165`, both report 8 won / 4 lost. Sitting a shipped
> encounter on a plateau is worth more than sitting it on a slope.

Retracted. In July, at 300 seeds, those two points read **53%** and **34%**,
nineteen points apart with about 3 points of error each. In December they read 70%
and 53%. "Two independent points agree"
was two draws of 8/12 landing on the same value, which is the single most
likely coincidence available to a twelve-seed instrument.

This matters beyond the table. Change G chose `atk` 135 over 165 partly *because*
they were believed to measure the same win rate, so 135 could be taken as the
near edge of a flat region that would absorb a later party buff. There is no
flat region. The choice of 135 remains correct for its other two reasons
(effective `atk` stays under Dio's, and it leaves Kakyoin alive some of the time),
but the plateau argument behind it is void.

### What survives

- **Jotaro is the win condition.** Stated from five points, confirmed on six in
  July and on seven in December.
- **Kakyoin's death is not the mechanism.** Confirmed.
- **The probe harness reproduces shipped content exactly.** Confirmed again, on
  a different row, after a resistance system was added to the engine.

## Where the throughput model failed

This section is July's. The model's predictions were made under `0.3.0`, and the
measurements below on 2026-07-30. The comparison is therefore about the model's
*shape*, not a controlled test.

| `atk` | Predicted | Measured (300 seeds) | Error |
| --- | --- | --- | --- |
| 135 | 551 | 631 | **+15%** |
| 165 | 677 | 700 | +3% |
| 195 | 799 | 745 | -7% |
| 225 | 921 | 781 | **-15%** |

The old file recorded a uniform over-prediction of 5-14% and blamed a hard SP
ceiling, noting `sp/b` read 57 on every row. That is no longer the failure mode.
`sp/b` now reads 64, 66, 67, 64, 61, 56; it is not pinned, because SP regen
arrived after that sweep. The error is now a **slope error**: the model is 15%
low at the bottom of the range and 15% high at the top, crossing zero near
`atk` 175.

Damage per *turn* was very nearly proportional to `atk`; damage per *battle* was
not, because battle length fell from 22 turns to 16 across the range. A model that
converts a stat into per-battle damage without modelling battle length must get the
slope wrong, and will do so in exactly this direction.

**Replacement rule of thumb, for this skill kit:** per-turn output is about
`0.2 x atk` in December, where it was `0.22 x atk` in July. Multiply by the expected
battle length rather than fitting per-battle damage directly.

## A trend that July could not explain

Kakyoin abandons `emerald_snare` as the enemy gets stronger, and does it very
smoothly:

| Probe | `emerald_splash` | `emerald_snare` | Snare uses per battle | Kakyoin turns per battle |
| --- | --- | --- | --- | --- |
| `a075` | 77% | 23% | 1.03 | 4.39 |
| `a105` | 81% | 19% | 0.76 | 3.96 |
| `a135` | 84% | 16% | 0.58 | 3.67 |
| `a155` | 86% | 14% | 0.48 | 3.45 |
| `a165` | 86% | 13% | 0.45 | 3.35 |
| `a195` | 89% | 10% | 0.31 | 3.03 |
| `a225` | 91% | 9% | 0.24 | 2.81 |

The July sweep recorded this without a cause and filed it as issue #27. A test in
`ai.rs` has held the answer since: an area skill is worth its power once per living
enemy, so `emerald_splash` wins while two foes stand and `emerald_snare` when one is
left, and against a stronger enemy Kakyoin rarely sees one left. He uses the snare
less than in July on every row, 23% to 9% where it was 35% to 14%.

## Pricing a new enemy

For an encounter shaped like this one (two foes, this party, no healer):

1. Estimate each foe's per-turn output as `0.2 x atk`, adjusted for its skill
   kit, then multiply by the party's HP-weighted expected battle length.
2. Compute the **exchange ratio**, not the one-sided ratio. Use
   `(foe out / party HP) / (party out / foe HP)`.
3. Read across: 0.57 -> 98%, 0.70 -> 86%, 0.85 -> 70%, 0.91 -> 59%,
   0.96 -> 53%, 1.10 -> 36%, 1.22 -> 24%. Parity (1.0) lands near 46%.
4. Expect to be wrong, and measure. Every number above is a property of the
   current rules and the current party.

## Prediction scorecard

The sweep of 2026-12-26 had no predictions beyond the control matching, which it
did. These are July's, pre-registered in the commit message of `60667aa0`, before
the run:

| Probe | Predicted | Measured | Verdict |
| --- | --- | --- | --- |
| `a075` | 95-100% | 96% | correct |
| `a105` | 72-85% | 81% | correct |
| `a135` | exactly 53%, every digit | 53%, every digit | correct (a determinism check, not a forecast) |
| `a165` | 30-42% | 34% | correct |
| `a195` | 15-27% | 20% | correct |
| `a225` | 3-12% | 12% | correct, on the boundary |
| shape | no 67% plateau | monotone throughout | correct |
| shape | bend moves to lower `atk` | steepest segment is still 105-135 | **wrong** |
| control | matches bit for bit | it did | correct |

Eight of nine, the best run this project has recorded. Three caveats keep it
honest: the control row is arithmetic rather than a forecast, the ranges were
10-13 points wide against an instrument with 3 points of error, and `a225`
landed on the edge of its interval.

The one miss is the interesting one. The curve did shift **down** (53% where
67% was published at the shipped stat), but it did not shift **sideways**. The
steepest region is where it was. Enemy strength moved the whole response down
rather than relocating the point of maximum sensitivity, which is not what
"the bend moves" would have implied.

## Re-running this

The curve is a property of the current rules, not a constant. Any change to
`resolve.rs`, `ai.rs`, the party roster or the skill list invalidates it. Re-run
the sweep after any of those before sizing another encounter, and replace the
table above rather than appending to it.

**Before re-running, compare the clones with `npc.iron_brawler` in
`data/combatants.json`, field by field.** CI compares the eight mirrored
combatants and cannot see the clones, which have drifted twice: once through a
schema field that defaults to empty, once through his `def`. A control row that
does not reproduce the shipped encounter in every digit means the sweep is void,
and it is the first thing to check in the output.
