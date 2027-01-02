# Content files

Everything that fights is in four files: [`skills.json`](../data/skills.json),
[`stands.json`](../data/stands.json), [`combatants.json`](../data/combatants.json) and
[`matchups.json`](../data/matchups.json). Each is an array of entries. This page names every
key and every value they accept, and a test fails when it misses one or has one too many.

- **A key that is not on this page is refused**, by name, so a typing mistake cannot pass as a
  default. The game does this for the first three files when a battle starts, and the balance
  harness for the encounters.
- [`validate_data.py`](../src/data-pipeline/validate_data.py) is stricter. What only the
  validator asks for is marked *checked* below. CI runs it.
- All numbers are whole numbers.
- An `id` is unique in its file and has the form `namespace.name`: `skill.`, `stand.`, `pc.`,
  `npc.` or `matchup.`. The part after the dot is also the name of a picture
  ([DESIGN.md](DESIGN.md#out-of-bounds)).
- The rules know two ids: `skill.strike` is the Attack command and `skill.guard_stance` the
  Guard command. The screen knows more, for a colour, a picture or a sound, and a battle works
  without them.

## Skills

| Key | If left out | Meaning |
| --- | --- | --- |
| `id` | refused | |
| `name` | refused | What the menu and the log call it |
| `description` | empty | Shown beside the command. *Checked:* one sentence of 25 words at most |
| `sp_cost` | 0 | SP the user pays, whether it hits or not |
| `target` | refused | Who it reaches, see [targets](#targets) |
| `accuracy` | 100 | Chance to hit in percent, rolled for each opponent. *Checked:* 1 to 100. A skill for the own side never misses |
| `tempo_cost` | 1000 | How long until the user's next turn. 600 is quick. Above about 1,100 it makes no difference |
| `effects` | refused | One or more [effects](#effects), applied to each target in this order |
| `provenance` | hand-authored | Where the numbers come from, see [provenance](#provenance) |

### Targets

| Value | Reaches |
| --- | --- |
| `self_only` | The user |
| `one_enemy` | One opponent |
| `all_enemies` | Every opponent who stands |
| `one_ally` | One of the own side, the user included |
| `other_ally` | One of the own side, never the user |
| `all_allies` | Everyone on the own side who stands |

## Effects

Each effect has a `kind`, which decides what other keys it takes.

| Kind | What it does |
| --- | --- |
| `damage` | Takes HP ([formula](ARCHITECTURE.md#damage-formula)) |
| `drain` | The same, and the user gets half of it back |
| `heal` | Gives HP back. It never revives |
| `status` | Puts a [status](#statuses) on the target |
| `tempo_lock` | Freezes the target. It takes a turn of its own before it can be frozen again |

### Keys of damage

| Key | If left out | Meaning |
| --- | --- | --- |
| `power` | refused | Percent of the user's ATK |
| `element` | refused | One of the [elements](#elements) |
| `variance` | 0 | How far one hit may differ from the next, in percent up or down. *Checked:* 0 to 99 |

### Keys of drain

| Key | If left out | Meaning |
| --- | --- | --- |
| `power` | refused | Percent of the user's ATK |
| `element` | refused | One of the [elements](#elements) |

### Keys of heal

| Key | If left out | Meaning |
| --- | --- | --- |
| `power` | refused | HP given back, and one percent more for each point of the user's WILL |

### Keys of status

| Key | If left out | Meaning |
| --- | --- | --- |
| `status` | refused | One of the [statuses](#statuses) |
| `potency` | refused | How strong, see the table of statuses |
| `duration` | refused | How many turns of its carrier it lasts. *Checked:* 1 to 99 |
| `chance` | 100 | Percent. An opponent takes half of their WILL off it, down to 5. *Checked:* 1 to 100 |

### Keys of tempo lock

| Key | If left out | Meaning |
| --- | --- | --- |
| `ticks` | refused | How long the freeze lasts. A fighter with 84 SPD takes a turn every 12 ticks. *Checked:* 1 to 60 |

### Statuses

| Value | What its potency is |
| --- | --- |
| `atk_up` | Percent of ATK gained |
| `atk_down` | Percent of ATK lost |
| `def_up` | Percent of DEF gained |
| `def_down` | Percent of DEF lost |
| `spd_up` | Percent of SPD gained |
| `spd_down` | Percent of SPD lost |
| `bleed` | HP lost at the end of each turn of its carrier |
| `regen` | HP gained there |
| `stun` | Nothing. The next turns are lost, as many as the duration says |

- The same status twice does not add up. The stronger potency and the longer duration stay.
- The turn in which a fighter gives themselves a status counts, so a guard of 2 turns covers
  one round of attacks.

### Elements

| Value | |
| --- | --- |
| `physical` | |
| `fire` | |
| `ice` | |
| `electric` | |
| `psychic` | |
| `temporal` | Resistance to it also shortens a freeze |

An element matters only through the `resist` of a combatant.

## Stands

| Key | If left out | Meaning |
| --- | --- | --- |
| `id` | refused | |
| `name` | refused | Shown in the panel of its user, and in the scene when it acts |
| `description` | empty | For whoever draws it. The game does not show it |
| `bonus` | nothing | [Stats](#stats) added to those of its user. Any of them can be left out |
| `skills` | none | Ids of skills. One that is used from here gets a scene with the Stand |
| `provenance` | hand-authored | See [provenance](#provenance) |

## Combatants

| Key | If left out | Meaning |
| --- | --- | --- |
| `id` | refused | |
| `name` | refused | |
| `team` | refused | `party` or `foe`. The encounter decides the side, and the validator warns when the two differ |
| `stats` | refused | See [stats](#stats) |
| `stand` | none | Id of a Stand, or `null` |
| `skills` | none | Ids of skills, in the order of the menu. Those of the Stand follow. Without any skill the game refuses the entry |
| `ai` | aggressive | How it plays on its own, see [AI profiles](#ai-profiles) |
| `resist` | none | Percent taken off a hit, by [element](#elements), from -100 to 100. Less than 0 adds damage |
| `provenance` | hand-authored | See [provenance](#provenance) |

### Stats

| Key | If left out | Meaning |
| --- | --- | --- |
| `hp` | 0 | *Checked* in a combatant: 1 or more, as for all but `sp`. The game itself refuses one without HP or SPD |
| `sp` | 0 | Pays for skills. Each own turn gives a little back |
| `atk` | 0 | What `power` is a percentage of |
| `def` | 0 | Half of it comes off each hit |
| `spd` | 0 | How soon the next turn comes |
| `will` | 0 | Critical hits, resisting a status, and healing |

The screen shows the sum with the bonus of the Stand, so Dio has more HP there than in
`combatants.json`.

### Teams

| Value | |
| --- | --- |
| `party` | The player's side |
| `foe` | |

### AI profiles

| Value | What it does |
| --- | --- |
| `aggressive` | Usually the skill worth most HP right now, otherwise Strike. Never heals |
| `support` | Heals whoever is below about half of their HP, otherwise the skill worth most |
| `trickster` | A skill aimed at the opponents that it can pay for, and an opponent, both at random |

The AI also plays the party when the balance is measured. Three things it does not see:

- `regen` is worth nothing to it, so it never picks a skill that does only that.
- A skill for one ally that is no healing lands on its user.
- A weakening counts as gain wherever it lands. Do not put one on the own side.

## Encounters

| Key | If left out | Meaning |
| --- | --- | --- |
| `id` | refused | |
| `name` | empty | *Checked:* needed |
| `description` | empty | Shown in the list. *Checked:* one sentence of 25 words at most |
| `tip` | empty | Shown after a defeat. *Checked:* as the description |
| `party` | refused | Ids of combatants, at least one. *Checked:* each once |
| `foes` | refused | The same |
| `seeds` | refused | The battles the balance is measured on, each number once. The shipped encounters use 1 to 300 |
| `band` | refused | The win rate this encounter should have, see [band](#band) |
| `max_turns` | 500 | A measured battle that takes longer counts as a stalemate |

### Band

| Key | If left out | Meaning |
| --- | --- | --- |
| `min_percent` | refused | 0 to 100, and the limit itself is inside |
| `max_percent` | refused | The same |

It says what the encounter is meant to be, so it is written before the first measurement and
never widened to make CI pass ([ROADMAP.md](ROADMAP.md#decided)).

## Provenance

Optional on a skill, a Stand and a combatant. No rule reads it.
[DATA-SOURCES.md](DATA-SOURCES.md#2-content-schema-provenance-fields) says when it is needed.

| Key | If left out | Meaning |
| --- | --- | --- |
| `origin` | refused | See [origins](#origins) |
| `source` | | The name of the source |
| `source_url` | | |
| `retrieved` | | The date it was read |
| `licence` | | |
| `transform` | | How the source's value became this number |

### Origins

| Value | |
| --- | --- |
| `hand-authored` | Written for this project |
| `derived` | Calculated from the source |
| `imported` | Copied as it stands |

## An example

A new foe with a Stand, a skill and an encounter needs four entries and no code. The test
loads these four together with the shipped content.

In `skills.json`:

```json
{
  "id": "skill.undertow",
  "name": "Undertow",
  "description": "Pulls one opponent under cold water and slows them for two turns.",
  "sp_cost": 20,
  "target": "one_enemy",
  "accuracy": 90,
  "effects": [
    { "kind": "damage", "power": 120, "element": "ice", "variance": 10 },
    { "kind": "status", "status": "spd_down", "potency": 25, "duration": 2, "chance": 80 }
  ]
}
```

In `stands.json`:

```json
{
  "id": "stand.high_tide",
  "name": "High Tide",
  "bonus": { "hp": 40, "will": 10 },
  "skills": ["skill.undertow"]
}
```

In `combatants.json`:

```json
{
  "id": "npc.ferry_keeper",
  "name": "Ilse Fenn",
  "team": "foe",
  "stats": { "hp": 480, "sp": 60, "atk": 90, "def": 60, "spd": 78, "will": 50 },
  "stand": "stand.high_tide",
  "skills": ["skill.strike", "skill.guard_stance"],
  "resist": { "ice": 50, "fire": -25 }
}
```

In `matchups.json`:

```json
{
  "id": "matchup.ferry_keeper",
  "name": "Jotaro vs Ilse Fenn",
  "description": "A ferry keeper lets nobody cross, and the water fights on her side.",
  "tip": "Save your SP for the turns in which she cannot slow you down.",
  "party": ["pc.jotaro"],
  "foes": ["npc.ferry_keeper"],
  "seeds": [1, 2, 3],
  "band": { "min_percent": 50, "max_percent": 90 }
}
```

Then check the files, copy them into the game and measure the encounter. For CMD and
PowerShell, from the repository root:

```bat
py -3 src\data-pipeline\validate_data.py
powershell -ExecutionPolicy Bypass -File tools\sync_data.ps1
cd src
cargo run -q -p rpg-core --bin balance -- --only matchup.ferry_keeper
```

Three seeds are enough to see it run. A band needs at least 100, and the validator says so.

## What may change

From `1.0.0` on, content written for one version loads in every later one with the same first
number. So these wait for the next first number:

- taking a key or a value away, or giving it another name
- refusing what was accepted, or needing a key that could be left out
- giving a key, a value or a default another meaning

A new key that can be left out, or a new value, is a minor version. The numbers of the shipped
content are no part of this promise: they change in any version, and a recorded battle plays
only with the version it came from.
