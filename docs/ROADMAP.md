# Roadmap

Milestones are ordered so that each one is independently demonstrable. For a
portfolio project, a finished vertical slice beats a half-built epic every time.

Each milestone maps to exactly one version tag. The mapping is authoritative in
[RELEASING.md](RELEASING.md); it is repeated here so the two documents can be
checked against each other.

| Milestone | Version | Exit criterion | State |
| --- | --- | --- | --- |
| M0 Foundation | `0.1.0` | Simulation tested, deterministic, reaching Godot | Released |
| M1 Playable battle loop | `0.2.0` | One battle playable start to finish | Released |
| M2 Balance harness | `0.3.0` | Headless mass simulation reporting win rates | Released |
| M3 Content depth | `0.4.0` | Full roster, statuses and elemental resistances | Released |
| Scorer and schema | `0.5.0` | `score_action` in one unit; unknown content keys fail the load | Released |
| M4 Playable build | `0.6.0` | A stranger can play it in under 60 seconds | Next |
| M5 Polish | `1.0.0` | Sound, a stable content schema and a written account of the design | Planned |

## M0 - Foundation (done)

- [x] Engine/architecture decision recorded (ADR-0001)
- [x] Correct `.gitignore`, Git LFS configured before any binary asset
- [x] Data-driven content schema in `data/`
- [x] Deterministic battle core with tempo scheduler and event pipeline
- [x] Determinism regression test
- [x] Python data validator + CI on every push
- [x] `godot` crate version pinned; GDExtension loads in the editor and in the
      exported console binary
- [x] End-to-end proof: a full battle runs from GDScript through the FFI to a
      decisive outcome

## M1 - Playable battle loop (done, `0.2.0`)

**Exit criterion:** one full battle, start to victory screen, playable with mouse
and keyboard, no placeholder crashes.

**Met.** A full battle was played start to finish in Godot 4.7.1 on
2026-07-28: commands issued by hand, targets chosen by hand, events animated in
order, ending on a resolution screen (a defeat) with a clean console: no
errors, no warnings, no placeholder crash.

- [x] `BattleView` scene: HP/SP bars, tempo order preview, command menu
- [x] Event animator: queue events, play one at a time, never block input forever
- [x] Target selection UI, including multi-target skills
- [x] Replace the placeholder command stub, which always attacks the first living
      foe. Until this is gone, any enemy after the first can go a whole battle
      untouched, and no balance conclusion drawn from a stub-driven run is valid
- [x] Surface `status_damaged` separately from `damaged` in the combat log, and
      suppress the meaningless `potency` on binary statuses such as stun
- [x] Victory / defeat resolution and transition

The milestone is closed on its stated exit criterion, which is playability, not
quality. What the first real playthrough exposed is recorded as M2 input rather
than quietly folded into M1:

- The party lost with the boss still on 389 of 1520 HP, and three of five
  combatants ended on 0 HP. One data point is not a balance finding, but it is
  the first evidence that the numbers are not merely untuned, they are
  one-sided.
- The log is the only feedback channel. Damage numbers do not appear on the
  combatants themselves, so a player reads the fight by scrolling text.
- The tempo readout collapses to a single entry once everyone else is downed,
  which is correct but reads as a bug. It is a presentation problem, not a
  scheduler one.

## M2 - Balance harness (done, `0.3.0`)

**Exit criterion:** `N` AI-vs-AI battles run headless in CI, reporting win rate,
median turn count and damage taken per combatant.

**Met.** 36 battles per run (three encounters over twelve fixed seeds each)
play headless in the `balance` CI job and in `cargo test`, reporting exactly
those three quantities plus damage dealt, SP spent, miss rate and survival rate
per combatant. The job fails the build when a measured win rate leaves the band
its encounter declares in `data/matchups.json`.

| Encounter | Win rate | Declared band | Median length |
| --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 85..100 | 3 turns |
| `matchup.assassin_ambush` | 67% | 45..90 | 19 turns |
| `matchup.dio_boss` | 50% | 35..75 | 50 turns |

These are the figures as released. They no longer reproduce: M3 steps 1 and 2
changed the rules, so the same seeds now produce different battles. The
re-measured series is below.

> **Retracted in part by M3 step 4.** "Twelve fixed seeds each" was not merely a
> small sample, it was a sample this project believed was three times more
> precise than it was. Each figure in the table above carries roughly +/-14
> points of standard error, not the +/-8.3 claimed throughout these documents.
> The harness met its exit criterion; the confidence attached to its output did
> not. See [step 4 as measured](#step-4-as-measured).

The M1 suspicion was half right and half backwards: the numbers were indeed
one-sided, but in the party's favour. Unattended, the party won the boss fight
that the first playthrough lost, 11 times out of 12.

- [x] Batch runner over `step_with_ai`, seeded from a fixed list so results are
      comparable between commits
- [x] Report per-combatant damage dealt and received, to catch enemies the AI
      never targets
- [x] Assert bounds in CI: a matchup that is a guaranteed win or a guaranteed
      loss fails the build
- [x] Rebalance `data/*.json` against the harness output, not against intuition
- [x] Re-examine the SP economy: if a skill can be spammed for an entire battle
      without running dry, SP is not a resource and the AI is not choosing

On that last item, the answer turned out to be the opposite of the M1 reading.
SP **is** binding: the Flame Assassin's per-battle damage is effectively constant
across fights of 13, 19 and 18 turns because 70 SP buys four expensive casts and
nothing more. The `176 SP` figure from M1 was a fight that ended early, not a
pool that could not be drained.

That conclusion was right and incomplete, and the incompleteness cost most of
M3's step 1. SP was binding because it was **never returned**: a pool was a
one-off budget for a whole battle, so in a 52-turn boss fight every combatant
spent its interesting options in the first few turns and threw basic attacks for
the rest. See M3 step 1 below.

### Planned changes, by file, and what was actually delivered

The table below was written before any code. It is kept, rather than rewritten to
match the outcome, because the gap between the two is the interesting part.

| Path | Change | Delivered |
| --- | --- | --- |
| `src/core/src/sim.rs` *(new)* | `run_batch(matchup, seeds) -> BatchReport`, pure, no I/O | Yes |
| `src/core/src/report.rs` *(new)* | `BatchReport`, `MatchupReport`, `CombatantStats`, all `Serialize` | Yes |
| `src/core/src/lib.rs` | Export the two new modules | Yes |
| `src/core/src/bin/balance.rs` *(new)* | Thin CLI: parse args, call `run_batch`, print a table or `--json` | Yes, plus `--only`, `--no-fail` and external-content flags |
| `src/core/tests/balance_bounds.rs` *(new)* | Assert every shipped matchup lands inside its declared win-rate band | Yes, five tests |
| `data/matchups.json` *(new)* | Declared encounters: party, foes, seed list, acceptable win-rate band | Yes |
| `src/data-pipeline/validate_data.py` | Validate `matchups.json`: ids resolve, bands are ordered and within 0..100 | Yes, plus duplicate seeds, both-sides membership and orphan combatants |
| `.github/workflows/ci.yml` | New `balance` job running the bounds test and uploading the JSON report | Job yes, **artefact no** |
| `data/*.json` | Rebalanced numbers, driven by harness output | Yes, five stat changes and one new enemy |
| `CHANGELOG.md`, `README.md` | Record the harness and the measured win rates | Yes |

Two deviations, both worth stating plainly:

1. **The plan contained no rules change, and the milestone turned on one.** Every
   finding reduced to `ai.rs` targeting the lowest-HP enemy unconditionally,
   which made a damage advantage compound and killed the same party member in 12
   of 12 battles. `FOCUS_FIRE_CHANCE = 55` is the single most consequential edit
   in `0.3.0`, and no line of this table anticipated it. A plan that survives
   contact with measurement unchanged is usually a plan that was not measured
   against.
2. **The `balance` job does not upload a JSON artefact.** The report is printed
   to the job log and `--json` exists for local use; an artefact nobody
   downloads is a cost without a reader. `balance-report.json` is gitignored so
   a local run cannot be committed by accident.

Two files were delivered that no plan mentioned: [`BALANCE-LOG.md`](BALANCE-LOG.md),
one entry per change with the prediction written before the run, and
[`BALANCE-CURVE.md`](BALANCE-CURVE.md), the swept response curve that ended six
rounds of guessing.

---

## M3 - Content depth (done, `0.4.0`)

**Exit criterion:** three playable characters, six enemies and two boss fights,
authored purely in `data/`, with every encounter declaring a win-rate band that
the harness measures and CI enforces.

**Met.** Four playable characters, six regular enemies and two bosses, authored
in `data/` alone, fight across seven encounters that each declare a win-rate
band. The harness plays every encounter over 300 seeds, and the `balance` CI job
fails the build when a measured rate leaves its band. The addition below holds
too: all eighteen skills are chosen by the AI in at least one encounter. Both
boss fights were recorded end to end in Godot 4.7.1 on 2026-10-25 at seed 7
(the Dio fight played by hand, the Diavolo fight on `--autoplay`), and both logs
end in `party_wins` with no `ERROR` or `WARNING` line (#18, PR #57).

| Encounter | Win rate | Declared band | Median length |
| --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 85..100 | 3 turns |
| `matchup.assassin_ambush` | 58% | 45..90 | 23 turns |
| `matchup.dio_boss` | 60% | 35..75 | 56 turns |
| `matchup.dancer_rush` | 75% | 60..90 | 22 turns |
| `matchup.weaver_gambit` | 67% | 58..86 | 29 turns |
| `matchup.bell_race` | 66% | 48..80 | 19 turns |
| `matchup.diavolo_boss` | 38% | 25..55 | 79 turns |

One addition to the original criterion, and it is not negotiable: **no skill may
be unreachable.** `0.3.0` shipped eleven skills of which the AI could choose
eight. Naming them rather than counting them turned out to matter, because the
count moved twice while the work was done:

- `skill.tempo_halt` was called unreachable because a 140-power slam dominated
  it. That reading was wrong in a way only measurement could show: it is now
  Dio's opening move, used on 23% of its turns, and it was unreachable because
  the old chooser ranked raw damage, not because its numbers were weak.
  > **And the 23% was itself a property of the party it faced.** Against a
  > four-person party it falls to 3%, because `affected_count` makes the area
  > attack it competes with worth a quarter more. See step 5.
- `skill.blade_volley` was never unreachable at all under the old rules; it was
  *dominant*, which is why the `miss%` defect in #8 was already live on shipped
  content. It went briefly unused at 40 SP and is reachable at 36.
- `skill.guard_stance` (potency 60) and `skill.rage_focus` (potency 40 for 10 SP)
  are still declined, now for a reason with arithmetic behind it: both are worth
  less than hitting something once, and two unit tests pin that conclusion at
  the numbers the game currently ships. These are content problems, fixed under
  step 5, not AI problems.

Current content is **sixteen skills, fourteen reachable**, after
`skill.emerald_splash` was added so Hierophant Green stops borrowing Dio's
thrown knives `skill.riposte` arrived with the fourth character, and issue #16 added `skill.flurry_cut`, `skill.wither_hex` and `skill.grave_toll`, each measured in use at 66%, 62% and 62% of its bearer's turns. Adding
content on top of an AI that cannot use part of it would multiply the blind spot
instead of closing it.

> **Resolved by #29 (PR #47).** Issue #15 added a reachable skill; it did not
> reprice the unreachable ones, and this document and `BALANCE-LOG.md` both
> cited #15 and #16 for that work for two milestones before #29 was named.
> `skill.guard_stance` and `skill.rage_focus` are now chosen in some fights and
> not others, which is what a priced option should look like.

### Order of work, and why this order

Rules first, seeds second, content third, presentation last. The reason is
mechanical rather than stylistic: **RNG draw order is part of the rules**, so the
moment `ai.rs` or `resolve.rs` changes, every win rate measured before it becomes
incomparable: the same seed no longer produces the same battle. Authoring
content before the rules settle means measuring it twice and trusting neither
number.

> **Step 5 found a hole in that reasoning.** Rules changes are not the only thing
> that resets comparability. Adding one combatant to one party changed every
> figure in that encounter, including which skills the *enemy* chose, without a
> line of `src/` moving. "Content third" protects the rules-to-content ordering
> and does nothing for content-to-content comparability, which now has its own
> comparability boundary in `BALANCE-LOG.md`.

1. **Make every skill reachable.** `ai::best_offensive` ranked candidates by total
   damage, so a skill with no damage effect could not be a candidate at all, and
   an area attack was worth the same as a single-target one. Replaced with a
   scored choice that values buffs, area attacks, tempo locks and guards in one
   unit (the damage a plain attack from that actor would deal) and that pays
   for SP at what the same SP would have bought from the actor's own remaining
   options. **Delivered; see the result below.**
2. **Apply elemental resistances in damage resolution.** The schema and the
   events already carry an element; `resolve.rs` ignores it. This is the last
   rules change of the milestone, so it lands immediately after step 1 and the
   two are re-measured together. `skill.emerald_splash` is psychic, so this step
   now has one more skill riding on it. **Delivered; see the result below.**
3. **Attribute healing.** `Event::Healed` has a target and no actor, so healing
   done cannot be reported and support characters are invisible in the report.
   Adding the actor is a one-field change that makes a whole class of content
   measurable, and it must precede any support-focused character. **Delivered;
   see the result below.**
4. **Widen the seed list, in a commit that changes nothing else.**
   ~~Twelve seeds resolve to 8.3 percentage points, which is coarser than several
   of the decisions taken in `0.3.0` and coarser than the margin by which the
   boss fight now passes. Twenty-four seeds halve that.~~ **The premise was
   wrong and the target was too small.** 8.3 is `1/12`, the granularity of the
   reading, the distance between two adjacent possible answers. The
   *uncertainty* is `sqrt(p(1-p)/n)`, about **14 points** at twelve seeds, so the
   figure this document reasoned from understated the noise roughly threefold,
   and twenty-four seeds would only have brought it to 10. Delivered at **300
   seeds**, +/-2.9. Do this alone, so the only thing that can explain a moved
   number is the resolution. **Delivered; see the result below.**
5. **Then the content**, one entity per commit, each with its declared band and
   a log entry: a third playable character, three more enemies to reach six, and
   a second boss fight. `skill.guard_stance` and `skill.rage_focus` are repriced
   here, because that is where the unreachable-skill criterion is actually met.
   **Delivered: the character (#15), three enemies (#16), the second boss
   (#17, PR #43) and the repricing (#29, PR #47). #22 and #33 followed as scorer
   fixes and moved every band except `thug_solo`; `matchup.diavolo_boss` ended
   two points above its floor and is rebalanced before the tag (checklist
   below).**
6. **Then the presentation defects** carried from M1: floating damage numbers,
   status icons with durations, and a tempo readout that stays legible when one
   combatant is left. CI now plays every declared encounter headless in Godot
   (the `godot` job), which catches a scene that fails to load, a battle that
   never reaches an outcome and an event kind the screen has no case for. It
   cannot judge what the screen shows, so each item still closes on a recorded
   playthrough, exactly as M1 was.

### Step 1 as measured

Six runs of the harness separate the released rules from the current ones. The
intermediate figures are kept because the path is the evidence: a single before
and after would suggest the answer was obvious.

| Rules at | `thug_solo` | `assassin_ambush` | `dio_boss` |
| --- | --- | --- | --- |
| `0.3.0`, as released | 100% | 67% | 50% |
| Scored choice, first draft | 100% | 33% | 8% |
| Units fixed (HP vs power) | 100% | 33% | 8% |
| SP priced at its best other use | 100% | 58% | 0% |
| `emerald_splash`, volley at 40 SP | 100% | 50% | 0% |
| **SP recovery, volley at 36 SP** | **100%** | **67%** | **42%** |

Four things this table says that no plan predicted:

1. **The choice function was not the binding constraint; the SP economy was.**
   A better chooser made the boss fight *worse* (50% to 8%), because scoring
   correctly means spending correctly, and there was nothing to spend after the
   first few turns. Dio's pool of 200 bought four tempo halts and then nothing
   for forty turns.
2. **Nothing in the engine ever returned SP.** `state::SP_REGEN_PER_TURN = 4`,
   applied on a combatant's own turn and capped at its starting pool, is the fix
   and it is the largest unplanned change of the milestone. It is charged per
   turn rather than per tick so the engine keeps one notion of "a turn", and it
   is flat rather than proportional because 4 is 5% of Jotaro's pool and 2% of
   Dio's, deliberately anti-boss.
3. **`thug_solo` never moved, through all six runs.** Not because nothing
   changed, but because a three-turn fight cannot exhaust a pool, so no SP rule
   can reach it. A figure that does not move is worth as much as one that does.
   It has now not moved through eleven runs and two more milestone steps.
4. ~~**The boss now passes at 42% against a floor of 35**, a margin of 7 points
   where one battle is worth 8.3. It is inside its band and it is not decisively
   inside it, which moves step 4 up in importance.~~ **Half retracted by step 4.**
   Moving step 4 up was the right call for the wrong reason. The margin was not
   7 points against an 8.3-point instrument; it was 7 points against a
   +/-14-point one, so the reading was consistent with anything from 14% to 70%.
   The boss fight was never marginal: measured at 300 seeds it is **47%**, dead
   centre of a 35..75 band. What was marginal was the evidence.

> **The ambush column of that table cannot bear the weight put on it.** 33 -> 33
> -> 58 -> 50 -> 67 is a 34-point spread across readings whose standard error is
> 14 points each. The boss column is the trustworthy one, spanning 50 -> 8 -> 0
> -> 42, and findings 1 and 2 rest on it and on direct inspection of the source.
> They stand. The precise shape of the ambush's path does not.

All figures published before the last row of that table are void, not merely
old: three of the changes touch `ai.rs`, `battle.rs` or `state.rs`.

### Step 2 as measured

One gate run separates step 1 from the post-resistance rules.

| Rules at | `thug_solo` | `assassin_ambush` | `dio_boss` |
| --- | --- | --- | --- |
| Step 1 final (`7f72a4f`) | 100% | 67% | 42% |
| **Step 2: resistances applied** | **100%** | **50%** | **42%** |

Three things this table says:

1. **`thug_solo` is bit-identical in every column.** The Street Thug carries no
   resistance table and no skill in that fight deals a typed element, so the
   report is a direct falsifiability check: if anything moved here, the change
   reached further than `resolve.rs`. Note that bit-identity is immune to sample
   size in a way a win rate is not: two runs either produce the same event stream
   or they do not.
2. **The ambush fell 67 -> 50.** The Iron Brawler carries `physical: 25` (cuts
   physical damage by 25%) and `psychic: -25` (amplifies psychic damage by 25%).
   The fall happened even though Kakyoin's psychic skills *should* benefit from
   the vulnerability: the AI scorer does not read resistance tables, so it does
   not prefer them.
   > **Amended by step 4.** The *mechanism* is established, because it was found
   > by reading `score_action`, which genuinely never consults a resistance
   > table. The *size* is not: a 17-point move between two twelve-seed readings
   > is roughly one standard error. Resistance-blindness costs the party
   > something; this run cannot say it costs them seventeen points.
   > **Widened by step 5.** The scorer is blind to the target's **defence** as
   > well as to its resistance table, and that is the more expensive of the two:
   > it let a paid skill deal less damage than the free basic attack while being
   > chosen on 99% of a character's turns. Filed as issue #33, alongside #22.
   > Both have the same root (`score_action` prices an effect without ever
   > seeing what it is about to hit), so they should be fixed together.
3. ~~**The boss is unchanged at 42%.** Every individual row moved (Dio dealt/b
   2486 -> 2392 as Jotaro's `temporal: 50` cuts halt and drain; Jotaro dealt/b
   1413 -> 1466), but the win rate sat on the same integer. The instrument's
   8.3-point resolution is the explanation.~~ The per-combatant movements are
   real and reproduce at 300 seeds. The explanation offered for the unchanged
   win rate was the wrong statistic: an unmoved integer across two twelve-seed
   runs says only that the change was smaller than +/-14, which is not a
   discriminating statement about anything.

Prediction scorecard for the step 2 gate:

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | `thug_solo` bit-identical | bit-identical in every column | correct |
| 2 | Validator 0 errors / 0 warnings | 0 errors, 0 warnings | correct |
| 3 | 67 tests pass | 67 tests pass (54 lib + 5 bin + 5 bounds + 3 det.) | correct |
| 4 | `balance_bounds` 5/5 | 5/5 | correct |
| 5 | balance digit-identical to previous run | digit-identical | correct |

All five correct. The reason is mechanical: the fixture fixes do not touch any
production code path, so the only thing the second run was testing was whether
the compile error was the sole failure. It was.

### Step 3 as measured

| Rules at | `thug_solo` | `assassin_ambush` | `dio_boss` |
| --- | --- | --- | --- |
| Step 2 final (`f6ba445`) | 100% | 50% | 42% |
| **Step 3: healing attributed** | **100%** | **50%** | **42%** |

**Every column in all three tables is unchanged**, not only the win rates:
`dealt/b`, `taken/b`, `sp/b`, `rolls`, `miss%` and `alive%` reproduce digit for
digit across fifteen combatant rows, and every `actions by skill` line is
identical. That was the stated pass condition rather than a hoped-for outcome.
No RNG is drawn by adding a field to an event, so any movement at all would have
meant the change reached somewhere it had no business reaching, and the run
would have been a failure regardless of which direction the number went.

This is the first step of the milestone that opens **no new comparability
boundary**. `BALANCE-LOG.md` now has six; steps 3 and 4 added none between them,
and step 5 added the sixth.

What the new column showed on its first run is the whole point of the step:

1. **Josuke restores 1044 HP per battle while dealing 358.** The healer's real
   output is close to three times its damage, and against 2740 HP of incoming
   damage per battle it undoes 38% of everything the enemy does. Under the old
   report Josuke was the party's weakest-looking member; it was second only to
   Jotaro in contribution and the table could not say so. *(1088 at 300 seeds,
   and 1091 in the four-person boss fight; three separate measurements now.)*
2. **Dio self-heals 183 per battle through `blood_drain`.** Sustain that never
   appeared anywhere, on a boss whose printed pool is 1520. Roughly 12% of its
   effective durability was invisible, which means every previous estimate of
   how much damage the party needs to win the boss fight was low. *(162 at 300
   seeds; 34 against a four-person party, because he spends his turns on
   `blade_volley` instead.)*
3. **The Iron Brawler heals 6 per battle** from three `blood_drain` uses across
   the whole batch: negligible, and worth recording precisely because it is
   negligible. A column that only ever printed large numbers would be a column
   nobody checked. *(6 at 300 seeds, from 41 uses; the per-battle figure was
   right for the wrong sample.)*
4. **`0.3.0`'s estimate was close and low.** The `skill.restore` nerf was argued
   against "roughly 950 HP per battle", inferred from SP spent. Measured
   directly, it is 1044; the inference was sound, and 9% short.

Prediction scorecard for the step 3 gate:

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | 72 tests (59 lib + 5 bin + 5 bounds + 3 det.) | exactly 72 | correct |
| 2 | All three win rates and every table figure unchanged | unchanged, digit for digit | correct |
| 3 | Josuke's `heal/b` non-zero | 1044 | correct |
| 4 | Dio's `heal/b` non-zero via `blood_drain` | 183 | correct |
| 5 | No new inert warning | none | correct |

Five of five. That is a weaker result than it looks: predicting that a change
which draws no RNG will move no number is close to predicting arithmetic. The
predictions worth having in this step were the two structural ones made *before*
any code: that regeneration could not be given an honest actor and needed its
own variant, and that the Godot bridge reads fields by name so only a new
*variant* could break it. Both held, and both were checked against the source
rather than guessed.

### Step 4 as measured

Two runs, and the second one overturns the conclusion drawn from the first.

| Seeds | `thug_solo` | `assassin_ambush` | `dio_boss` | Gate |
| --- | --- | --- | --- | --- |
| 12 (`f6ba445`) | 100% | 50% | 42% | green |
| **24** (`08a40c4`) | 100% | **42%** | **29%** | **RED, two out of band** |
| **300** (`1f5aaed`) | **100%** | **53%** | **47%** | **green** |

**All three encounters are in band, and for the first time so are their
intervals**: ambush 47..59 against a 45..90 band, boss 41..53 against 35..75.
Every previous "in band" in this document meant a point estimate landed inside
a range. This one means the measurement does.

**No band moves. No content moves.** Issue #12 was written expecting to
re-declare bands and warning that widening a band because CI is red converts the
gate into decoration. The measured answer is that the bands were right all along
and the instrument was too blunt to show it.

#### The mistake in the middle, which is the actual finding

The 24-seed run put two encounters out of band. Because the twelve original seeds
were retained as a subset, the twelve new ones could be isolated by subtraction:
they gave the ambush 4 wins from 12 and the boss 2 from 12. I concluded that the
original twelve had been a **favourable sample** and that every band in the
project had been fitted against a biased instrument.

That conclusion was wrong, and wrong by precisely the error it was diagnosing.
At 300 seeds the ambush reads 53% and the boss 47%, both *above* the twelve-seed
figures. The added twelve were an unlucky draw; the original twelve were fine. I
read a difference well inside one standard error as a signal, in the middle of
writing an argument about not reading differences inside one standard error as
signals.

**What it would have cost.** Trusting the 24-seed gate meant a content commit
buffing the party to rescue a boss fight reading 29%. The boss fight was never at
29%. That buff would have shipped, and the next honest measurement would have
found a party far too strong, with a `data/` diff in between making the cause
hard to see.

#### Scorecards

Run 1, 24 seeds:

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | `thug_solo` 100% | 100% | correct |
| 2 | ambush 45-58% | 42% | **wrong** |
| 3 | boss 38-50% | 29% | **wrong** |
| 4 | Gate green but uncomfortable | red, two encounters | **wrong** |
| 5 | Ambush likelier to fail than the boss | both failed, boss by more | **wrong** |

Run 2, 300 seeds:

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | `thug_solo` 100% | 100% | correct |
| 2 | ambush 38-46%, out of band | 53%, in band | **wrong** |
| 3 | boss 25-33%, out of band | 47%, in band | **wrong** |
| 4 | Gate stays red | green | **wrong** |

Two of nine, and both correct answers were that a guaranteed win would stay a
guaranteed win. Both runs failed the same way: I projected the most recent
reading forward as if it were the true value, which is exactly what a confidence
interval exists to stop. The step whose entire subject was sampling error was
scored worst of the four.

Running total **as of step 4**: forty-five predictions, twenty-eight wrong. The
milestone's later totals are at the end of step 5 below; this line is left in
place rather than overwritten, because it is what the record said when step 5 was
planned.

#### Three smaller things the sample size exposed

1. **A superlative evaporated.** The Iron Brawler's `miss%` was recorded in the
   step 2 entry as 16%, "the highest recorded for any combatant", from 61 rolls.
   Over 1514 rolls it is 11%, in line with everyone else.
2. **Josuke is twice as durable as reported.** 17% survival at twelve seeds,
   **34%** at three hundred. "The healer dies early" sat behind more than one
   tuning argument.
3. **Rare branches only exist in large samples.** Kakyoin uses `strike` six times
   in 300 ambush battles (1% of its turns) and the Flame Assassin survives 1% of
   boss battles. Both read as exact zeroes at twelve and twenty-four seeds, and
   an exact zero invites a structural claim that is not true.

#### Why 300, and why `1..=300`

300 puts the 95% interval near +/-5.7 points, finer than any distance this
project has argued over. The cost is nothing: `balance_bounds` runs 900 battles
in **0.36 seconds**. Three releases of content decisions were taken against
+/-14 points of noise that cost a third of a second to remove.

The seeds are a contiguous range because `rng.rs` is SplitMix64: `new(seed)`
puts the seed straight into state, and `next_u64` adds the golden-ratio constant
before a Murmur3-style finalizer, so sequential seeds give decorrelated streams.
A scattered list buys no independence and is harder to audit. Every original
Fibonacci seed is <= 233, so this run is a strict superset of every figure ever
measured here. All 300 are far below the 2^53 ceiling the risk register names.

### Step 5 as measured: the fourth playable character

The first entity of step 5 is `pc.polnareff`, a debuffer carrying
`stand.silver_chariot` and `skill.riposte`. Two runs, because the first one was
red.

| Commit | `riposte` power | `thug_solo` | `assassin_ambush` | `dio_boss` | Gate |
| --- | --- | --- | --- | --- | --- |
| `4588c33` (step 4 final) | n/a | 100% | 53% | **47%** | green |
| `3d59744` | **85** | 100% | 53% | **56%** | **RED** |
| `07af985a` | **110** | 100% | 53% | **68%** | **green** |

The first two columns are bit-identical across all three rows. Polnareff appears
in neither, so they are the control, and they are what proves the boss fight's
movement came from the roster change and nothing else.

**`matchup.dio_boss` is now measured at 68% against a 35..75 band**, interval
62..74. In band, and 7 points from the ceiling against a 6-point interval, so it
is inside without much room. The pre-committed remedy if a later change pushes it
out is Polnareff's `atk` or `riposte`'s SP cost, **never the band**.

**This is comparability boundary 6**, the first in the project caused by content
rather than by rules. 47% and 68% are not two readings of the same encounter;
one is a three-person party and the other is four.

#### Scorecards

Run 1, `3d59744`:

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | `chariot_duel` lands 25-40% | **0%**, 300 losses from 300 | **wrong** |
| 2 | `dio_boss` rises from 47% | 56% | correct |
| 3 | `dio_boss` may breach the 75 ceiling | 56% | **wrong** |
| 4 | Jotaro's survival keeps tracking the win rate | 48% against 56% | **wrong** |

Run 2, `07af985a`:

| # | Prediction | Measured | Verdict |
| --- | --- | --- | --- |
| 1 | `dio_boss` rises to 60-70 | 68% | correct |
| 2 | `probe.chariot_duel` off zero, under 25% | 4% | correct |
| 3 | Mirror check green at 8 mirrored, 10 warnings | exactly that | correct |

Four of seven. **Running total across the milestone: sixty-one predictions,
thirty-two wrong.** The three enemies of issue #16 took that to **one hundred
and seventeen predictions, fifty-seven wrong**; the entry with the ten
readings and the per-commit scorecards is in
[`BALANCE-M3-ENEMIES.md`](BALANCE-M3-ENEMIES.md).

Run 2's first prediction landed and its reasoning did not, which is recorded
here because a right answer from wrong reasoning scores as a success and is not
one. It argued Polnareff's damage would roughly double, from his per-hit
arithmetic going 27 to 51. Measured, his `dealt/b` went 321 to **483**, half
the predicted rise, because the fight also shortened from 54 turns to 49 and he
therefore took fewer actions. **A per-hit improvement must be multiplied by the
expected action count, and the action count moves when the fight length moves.**

#### What the two runs found

1. **A paid skill can be strictly worse than the free attack it displaces, and
   the scorer cannot tell.** `riposte` at power 85 dealt 34 against the Iron
   Brawler where the free `strike` dealt 45, and 27 against Dio where `strike`
   dealt 42, because defence is subtracted *after* power scaling, so a 15% cut
   in power is a 24% to 36% cut in damage depending on the target's armour. The
   AI chose it on 99% of Polnareff's turns anyway, because `status_points`
   prices the `atk_down` rider at around 98 power-units and an 11-to-15 point
   deficit vanishes inside that. **The same defect is in shipped content:**
   `emerald_snare` at power 75 against Kakyoin's atk 78 deals **4** damage to Dio
   where his free `strike` deals 26, for 15 SP, on 70% of his turns. Filed as
   **issue #33** and deliberately not fixed here, because repricing
   `emerald_snare` moves `assassin_ambush`, which is the control for this entire
   step and sits on the steepest part of the measured curve.
2. **A defensive rider cannot substitute for offensive throughput.** That is why
   prediction 1 of run 1 missed by 25 points and not by 5. Replacing Jotaro with
   Polnareff drops party output from 1244 per battle to 744 against 1340 HP of
   foes. A debuff slows the loss; it does not win the race. The debuff itself
   works fine: normalised per foe *action* rather than per battle turn, it cuts
   incoming damage 105 to 82, a **22% mitigation** at identical average party
   defence.
3. **A debuff's value scales with party size and its cost does not.** It protects
   everyone; the offence forgone is one character's. In a two-person party the
   debuffer is half the damage, in a four-person party a quarter of it while
   protecting three others. This should have been written down before the two-
   person fixture was designed, and it was predictable from `status_points`
   without running anything.
4. **A fourth party member changed the boss's behaviour, not only his
   difficulty.** Nothing on Dio's sheet moved, but `blade_volley` went from 3% of
   his actions to **46%** and `tempo_halt` collapsed from 23% to 3%, because
   `affected_count` prices an area skill per target. **Party composition is an
   input to enemy behaviour.** Step 5's remaining enemies must be measured
   against the party they will actually face.
5. **"Jotaro is the win condition" is a property of the ambush, not a law.**
   `probe.chariot_duel` tests it directly (remove Jotaro and the encounter
   reads 4% against 53%), so it holds where it was claimed. It does not
   generalise: in the four-person boss fight his survival is 62% against a 68%
   win rate, with Polnareff at 53% and Josuke at 59% close behind.

#### An experiment that was briefly shipped as content

`matchup.chariot_duel` was authored into `data/matchups.json` with a 20..60 band
and measured 0%, turning the CI gate red. It was a **probe by definition**
(`assassin_ambush` with one variable changed), and it has been moved to
`tools/probe/matchups.probe.json` where the other seven fixtures live.

The reasoning is categorical rather than numeric, and the test of that is the
counterfactual: had it read 15%, widening the band to 10..60 would have been the
dishonest fix and the file would **still** have been the wrong home for it. Both
are true at once, which is what separates relocating a fixture from rescuing a
number. The 0% reading is not discarded; it is in the sweep and in
`BALANCE-LOG.md`.

The mirror guard from issues #30 and #31 earned its keep on its first real use:
`pc.polnareff` had to be added to `tools/probe/combatants.probe.json` as well,
and `--mirror` is what said so rather than a human remembering to diff.

### Checklist

- [x] AI can choose buffs, guards and area attacks; zero unreachable skills
      *(scored choice delivered; two skills still declined on their own numbers,
      which the rest of step 5 fixes: issue #29)*
- [x] Elemental resistances applied in `resolve.rs` and covered by a unit test
- [x] `Event::Healed` carries an actor; `CombatantStats` reports healing done
      *(and `Event::StatusHealed` added, which the plan did not contain)*
- [x] Seed list widened in an isolated commit, bands re-measured
      *(300 seeds, not the planned 24; all three bands hold unchanged)*
- [x] Third playable character, authored in `data/` only
      *(`pc.polnareff`, and this line was already satisfied before it was
      written. The shipped roster has carried Jotaro, Josuke and Kakyoin since
      `0.2.0`, so the criterion asked for a character the game already had.
      Polnareff is the fourth, and the exit criterion should have said four.
      Recorded rather than quietly edited)*
- [x] `BALANCE-CURVE.md` re-swept after the rules changes, with the stale curve
      marked rather than deleted *(1800 battles at 300 seeds; the plateau it
      previously published turned out not to exist)*
- [x] Six enemies total, each exercised by at least one declared encounter
      *(seven, not six. Issue #16 added the Blade Dancer, Hex Weaver and
      Requiem Bell one per commit, each with its own declared encounter:
      `dancer_rush` 70%, `weaver_gambit` 77%, `bell_race` 68%)*
- [x] Second boss fight with its own band *(issue #17: `npc.diavolo`, King
      Crimson simplified to its "erase time" ability via the existing
      `tempo_lock` primitive; Epitaph has no engine equivalent and was not
      attempted. `matchup.diavolo_boss` measured 40% at merge, band 25..55, the
      lowest declared band in the project; #29 took it to 33% and #33 to 27%)*
- [x] `skill.guard_stance` and `skill.rage_focus` repriced *(issue #29, split
      out of the first checklist line, which was ticking a criterion it did not
      meet. Turned out to be three separate things: `is_candidate` widened to
      admit `OneAlly`/`AllAllies` (`resolved_target` already defaulted
      non-hostile skills to the caster, so no ally-selection logic had to be
      invented); `guard_stance` repriced (`duration` 2->3); `rage_focus`
      assigned to `pc.polnareff` and repriced (`potency` 40->35, `duration`
      3->4). The mirror guard from #30/#31 caught a real omission before
      merge: `pc.polnareff`'s probe entry needed the same skill added, and
      `--mirror` is what said so.)*
- [x] `matchup.diavolo_boss` rebalanced away from its band's floor *(27%
      against 25..55 after #33: two points, under one standard error at 300
      seeds. Measured with #24 in one entry: `restore` kept at 140 because it
      moves `dio_boss` to its ceiling first, and `npc.diavolo` `hp` 3400 ->
      3200 puts the fight at 38%, median 79 turns. The probes also found
      `guard_stance` chosen often at a net cost and `emerald_snare` still
      underpowered; fixing either moves this fight again. 0.4.1 fixed both
      (#60, #61), loaded the resistance table he never had (#62) and
      re-centred him at `hp` 2900: 39%, median 73 turns)*
- [x] Floating damage numbers, status icons, legible tempo readout *(#18:
      every floating number is one event's own amount, badges come from the
      state snapshot's `statuses` and `tempo_lock`, and the tempo panel fills
      toward the scheduler's threshold read through the bridge. Text badges
      until the project has art. Checked in rendered frames from a Movie Maker
      recording against the log of the same seed; the playthrough below is
      still the acceptance)*
- [x] A recorded playthrough of both boss fights, console clean *(seed 7 for
      both, recorded with Movie Maker in Godot 4.7.1 on 2026-10-25: Dio played
      by hand, Diavolo on `--autoplay`, both ending `party_wins` with no `ERROR`
      or `WARNING` line in either log. The first attempt produced no video,
      because the documented `--write-movie` path was relative and `--path`
      resolves it from `src/game`; `DEVELOPMENT.md` section 3.3 now uses an
      absolute path. PR #57)*

### Planned changes, by file

Written before the work, so it can be scored honestly afterwards the way M2's
was. The `Delivered` column is filled in as each lands.

| Path | Change | Delivered |
| --- | --- | --- |
| `src/core/src/ai.rs` | Replace `best_offensive` with a scored choice covering buffs, guards, tempo locks and area attacks; keep every draw on the battle RNG | Yes, plus an SP price the plan did not contain |
| `src/core/src/resolve.rs` | Apply elemental resistance to computed damage; add the rounding rule to the module docs | Yes, plus three unit tests |
| `src/core/src/event.rs` | `Event::Healed` gains an `actor` field | Yes, **plus `Event::StatusHealed`**, which the plan did not contain and which the actor field made unavoidable |
| `src/core/src/report.rs` | `CombatantStats` gains healing done; fix `miss%` so an area skill counts one action, not one per target | Yes to both, plus per-skill action accounting the plan did not contain, plus an `inert_combatants` correction the plan did not foresee |
| `data/matchups.json` | 24 seeds; two more encounters, including the second boss | Seeds delivered at **300**, not 24; the plan's target was set from the wrong statistic. Step 5 added Polnareff to `matchup.dio_boss`; issue #16 then added three encounters (`dancer_rush`, `weaver_gambit`, `bell_race`), leaving the second boss as issue #17 |
| `data/combatants.json`, `data/stands.json`, `data/skills.json` | Third playable character, three enemies, the skills and stands they need | Character delivered in step 5 (`pc.polnareff`, `stand.silver_chariot`, `skill.riposte`), and it needed **no `src/` change**: every status it uses was already implemented and priced. The three enemies landed under issue #16 (`npc.blade_dancer`, `npc.hex_weaver` and `npc.requiem_bell`, carrying `skill.flurry_cut`, `skill.wither_hex` and `skill.grave_toll`), and they needed no `src/` change either. Earlier: `skill.emerald_splash` and the `blade_volley` reprice (step 1), resistance tables for four combatants (step 2) |
| `src/core/src/state.rs`, `src/core/src/battle.rs` | *Not planned.* SP recovery per turn, without which step 1 makes the boss fight unwinnable | Yes; `battle.rs` also carried the regeneration fix in step 3 |
| `src/core/src/data.rs` | *Not planned.* `Resistances` type, `MAX_RESISTANCE`, `MIN_RESISTANCE`, `CombatantDef.resist` | Yes (step 2) |
| `src/core/src/sim.rs` | *Not planned.* Credit healing to the healer in `accumulate`, and deliberately credit `StatusHealed` to nobody | Yes (step 3) |
| `src/data-pipeline/validate_data.py` | Warn on a skill no combatant can use, mirroring the existing orphan-combatant warning | Not yet; cwd-relative default path was fixed instead; resistance validation added in step 2; **`--mirror` added between steps 4 and 5**, which checks the probe roster against `data/` in CI. A second gap is now known and unfilled: nothing warns when a *paid* skill is weaker than the free basic attack (issue #33) |
| `tools/probe/` | *Not planned.* Roster repaired, widened to 300 seeds, control moved to `a135`, and the composition probe added in step 5 | Yes, and it exposed that a `#[serde(default)]` field lets a hand-maintained copy drift silently for two milestones |
| `src/game/battle_view.gd` | Floating numbers, status icons with durations, tempo readout fix | Step 6, but step 3 landed here early: `status_healed` needed a case or every regen tick would have printed raw JSON |
| `docs/BALANCE-CURVE.md` | Re-sweep; the current curve describes rules that step 1 replaces | **Delivered.** 1800 battles across six enemy strengths at 300 seeds; the old five-point table is retracted rather than differenced, because four of its five points had intervals wide enough to contain the new values |
| `docs/BALANCE-LOG.md` | One entry per change, prediction written before the run | Yes, with a scorecard per run |

### What this is expected to break

A risk register is worth more than a wish list, because these are the issues that
will actually be filed. Each is stated with its symptom, so it can be recognised
rather than rediscovered.

| Risk | Symptom you will see | Response |
| --- | --- | --- |
| **The curve goes stale** the instant `ai.rs` changes | `BALANCE-CURVE.md` numbers stop reproducing; a probe sweep disagrees with the document | **Fired, and cleared.** Six changes invalidated it, not one, and step 4 added a second reason: it was swept at twelve seeds. Re-swept at 300 with the old table marked rather than deleted. Step 5 did not void it again: Polnareff appears in no probe and all six rows reproduce exactly |
| **Bands break in CI** after steps 1 and 2 | `balance_bounds` fails with `outside the declared band` on encounters nobody touched | **Fired, four runs in step 1, once in step 4, once in step 5**. Steps 2 and 3 did not fire it. Step 4's firing was a false alarm from a 24-battle sample; step 5's was a real defect in a fixture that should not have been in `data/` at all |
| **A red gate is believed without checking its precision** | Two encounters out of band, an obvious content fix, and no interval computed | **Fired in step 4 and caught before any content was touched.** A gate that compares a point estimate to a band cannot distinguish a real regression from an unlucky draw. Compute `sqrt(p(1-p)/n)` before editing `data/` in response to a red bounds test |
| **`miss%` was already wrong**, not about to become wrong | Miss rates inflated on anyone holding an area skill | **Resolved before step 1, in #8.** Released `0.3.0` Kakyoin at 20% was two accuracy rolls counted as one action; true rate is 11% |
| **Stalemates** as statuses and heals multiply | `BattleOutcome::Stalemate`, or `no_encounter_stalls` failing on the 500-turn limit | Not yet fired, and the margin narrowed again in step 5: the longest boss battle is 74 turns against a 500-turn limit, with a fourth party member now extending fights. Issue #16 added three more enemies and did not fire it: the longest of the three new encounters has a median of 26 turns and a maximum of 48 against a 300-turn limit, and `no_encounter_stalls` reported zero stalls across 900 battles. Issue #17's second boss is now the likeliest trigger |
| **New skills are unaffordable** and quietly never used | A skill appears in `data/` but never in any report | **Fired, by my own hand.** `skill.blade_volley` at 40 SP went unused across twelve boss battles |
| **A new skill is used constantly and is still a downgrade** | A skill dominates a character's action list while that character's `dealt/b` falls | **Fired in step 5, and this row did not exist before it.** `skill.riposte` at power 85 was chosen on 99% of Polnareff's turns while dealing less than his free attack, because subtractive defence makes any paid skill below power 100 a downgrade and `score_action` never sees the target. Usage share is not evidence a skill is good. Issue #33 |
| **A scored buff is still declined** even after step 1 | Zero unreachable skills was the goal, and a buff remains unchosen | **Fired, as predicted.** `skill.rage_focus` returns 0.8 of a hit for the price of one; declining it is correct on wrong numbers. Fix is in `data/skills.json`, issue #29 |
| **A skill is authored that the AI structurally cannot select** | A new skill never appears in any report and no amount of repricing changes that | **Nearly fired in step 5 and caught by reading `ai.rs` before writing content.** `is_candidate` admits only `OneEnemy`, `AllEnemies` and `SelfOnly`, so an ally-facing buff can never fill an action slot at any price. The original design for the fourth character was exactly that and was abandoned |
| **Adding a field to `Event` breaks every exhaustive match** | Compile errors across the crate and the bridge | **Fired and contained in step 3.** The field was the easy half; the new *variant* was the risk this row did not name |
| **A new `Event` variant is silently unhandled by the presentation layer** | Nothing fails to compile; the Godot log prints raw JSON where a sentence should be | **Fired in step 3 and caught before merge**, by reading `battle_view.gd` rather than trusting that a compiling bridge means a correct one. GDScript matches on a string and reads fields by name, so it cannot fail loudly. A note now sits in that file's header stating the rule, **and since the `godot` CI job the catch-all pushes a warning that fails the build**, so the rule no longer depends on someone reading the file |
| **A roster change silently invalidates a comparison** | Two win rates for the same matchup id that describe different fights | **Fired in step 5.** Adding one party member moved every figure in `matchup.dio_boss` and changed which skills Dio chose. Comparability boundary 6. A content edit that changes who is standing in a fight is a boundary even though no code changed |
| **Godot layer regressions** invisible to CI | Nothing fails; the game misbehaves when played | **Fired, and found in a review rather than a playthrough:** the committed `src/game/data/` had stayed at `0.1.0` content and `battle_view.gd` fought a roster no encounter declared, through all of M2 and M3. Partly closed by the `godot` CI job, which plays every encounter headless through the real bridge with a clean console required. What the screen looks like closed on a recorded playthrough of both boss fights, with the console output kept (#18, PR #57) |
| **The 2^53 seed ceiling** resurfaces when seeds are widened | A battle launched from GDScript does not replay | **Not fired.** Step 4 uses `1..=300`; the previous list reached 75025. Both are far below the ceiling. Keep every seed well below 2^53, or pass it across the boundary as a string |

Issue handling, labels and the reproduction a balance report must contain are in
[TRIAGE.md](TRIAGE.md).

### Carried in from M2, still open

- **The ambush is decided by one character.** Jotaro deals 900 of the party's
  1244 damage per battle (72%) and his survival rate tracks the win rate closely
  (51% survival against a 53% win rate over 300 battles). The band is closed;
  the roster imbalance behind it is not. Step 5 tested it directly by removing
  him: `probe.chariot_duel` reads 4%. It also showed the relationship is a
  property of a two-person party and does not hold at four.
- **The Iron Brawler hits at an effective 157 against Dio's 160.** The third
  playable character and the second boss both change the frame this sits in, so
  the decision waits for them rather than being taken twice. Both now exist
  (#15, #17), and #33 has since retuned the Brawler's `def` 48 -> 15; the
  attack figure is reviewed with the Diavolo rebalance rather than on its own.
- **Kakyoin is the weakest link in both encounters it appears in**, and step 5
  found the mechanism rather than another excuse. 177 damage per battle in the
  four-person boss fight against Jotaro's 1186, on the **highest SP spend in the
  party** at 137. He is not idle and he is not unlucky: `emerald_snare` at power
  75 is below his own atk of 78, so against Dio's defence it deals 4 damage where
  his free `strike` deals 26, and the scorer picks it on 70% of his turns for the
  `spd_down` rider. This is issue #33, and it is a content fix, not another
  skill. **Addressed in 0.4.1 (#61):** power 100 at 20 SP. He deals 208
  per battle against Dio and 237 against Diavolo, still the least of the four,
  now because he is the support and not because his main skill took damage
  away.
- **The SP economy is now the loudest unexplained number.** Dio spends 205 SP per
  battle against a party spending 98 to 137 each, on a pool of 200 that refills
  at 4 per turn. Still to be filed as its own issue rather than folded into step
  5, because it is a rules question and step 5 is content.
- **~~`skill.restore` at potency 140 has never been evaluated against a
  measurement.~~ Evaluated in #24 and kept.** +20 potency moves `dio_boss` by
  6.7 points and +40 puts it on its 75% ceiling, so 140 stays; the healer
  returns 1193 HP per battle against Dio and 1096 against Diavolo. See
  `BALANCE-LOG.md`.

### Explicitly not in `0.4.0`

Overworld navigation, party management, equipment, levelling, saves and dialogue
are all real features and none of them are content depth. They stay listed here
so the milestone cannot quietly absorb them:

- [ ] Overworld or node-based map navigation
- [ ] Party management, equipment, levelling
- [ ] Save/load (serialise the whole state; determinism makes this cheap)
- [ ] Dialogue system fed from `data/`

---

## 0.5.0 - Scorer and schema (done)

**Exit criterion:** `score_action` prices every effect in one unit, and a
content key the core does not read fails the load instead of being dropped.

**Met** on 2026-11-03: every effect is priced in HP (#63), every content
struct and a matchup's band refuse an unknown key and name it (#65), and
all seven encounters are inside their bands over 300 seeds.

Two defects M3 left behind. Each changes something `0.4.x` guaranteed (every
band, or which content files load), so they make a minor version rather than
a patch (`docs/RELEASING.md` section 1).

- [x] Damage, defence and action-valued effects priced in one unit, then every
      band re-measured and retuned, predictions first (#63): every effect in
      HP, an attack buff priced on the base attack, and `npc.iron_brawler`
      `atk` 135 -> 155; all seven encounters in band (ambush 57, dio 56,
      dancer 80, weaver 82, bell 70, diavolo 38, thug 100)
- [x] The loader refuses unknown keys, and `provenance` is declared in the
      structs (#65)

---

## M4 - Playable build (`0.6.0`)

**Exit criterion:** a stranger downloads a release, opens it and finishes a
battle in under 60 seconds, with no Rust toolchain and no Godot editor.

Until this ships, the rules in `rpg-core` and the numbers in `data/` do not
change, so the balance report stays the same.

- [ ] `docs/DESIGN.md`: palette, fonts, panel rules, one accent per combatant
- [x] Skill and encounter descriptions written for the player
- [ ] Battle screen: its own theme, party and foes on opposite sides, usable
      from the keyboard alone
- [ ] Title screen that starts any encounter, and a way back after the result
- [ ] Original names and Stands for the six regular foes
- [ ] Headless Godot export for Windows and Linux in `release.yml`
- [ ] README pictures retaken from the new screen

## M5 - Polish (`1.0.0`)

**Exit criterion:** every item below is done or struck out with a reason.

- [ ] Audio: SFX per event type, one battle track
- [ ] Web export, tried once; godot-rust calls its web support experimental
- [ ] An AI scorer that sees active statuses, then #85 and #82
- [x] `matchup.thug_solo`'s report pinned byte for byte in a test (#84)
- [ ] Write-up of the determinism design with a replay demo
- [ ] `v1.0.0-rc.1` published as a pre-release before the final tag

## Explicit non-goals

Scope discipline is the whole game. These are out until `1.0.0` ships:

- Multiplayer or netplay
- Procedural content generation
- 3D
- Mod support / plugin API
- Mobile ports
