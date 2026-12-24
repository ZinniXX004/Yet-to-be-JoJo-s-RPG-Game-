# Design direction

Every screen in `src/game` follows this page. A change that breaks a rule here
changes the rule here first.

> Reading this as: the battle screen of a turn-based fan game, for someone who
> likes fighting manga, printed in ink on paper. ENERGY 4, RHYTHM 4, MOTION 2.

## Colour

| Name | Value | Use |
| --- | --- | --- |
| Ink | `#15120F` | Gutters, outlines, text on paper and on every accent |
| Paper | `#F3ECDD` | Panels at rest, text on ink |

Each fighter owns one accent:

| Fighter | Accent | Ink on accent |
| --- | --- | --- |
| Jotaro | `#6F9BFF` | 6.9:1 |
| Josuke | `#FF8FB8` | 8.8:1 |
| Kakyoin | `#56C98A` | 9.0:1 |
| Polnareff | `#A9BCCB` | 9.5:1 |
| Dio | `#F2C230` | 11.1:1 |
| Diavolo | `#F2616B` | 6.0:1 |
| The six regular foes | `#FF8A4C` | 8.0:1 |

**Only two panels are in colour at once:** the fighter who acts, and the fighter
being aimed at. Everyone else is ink on paper. Colour therefore always answers
"who, and at whom". Paper on an accent needs an ink outline or an ink box; alone it
fails contrast. When an action reaches several fighters, each of them has the
word "Target" and only the first is in colour. The result is the one moment that breaks
this rule: everyone who still stands on the winning side is in colour.

Colour never carries a meaning alone. The target also has the word "Target", the
acting fighter also has the larger panel and the first place in the turn order. A
fighter at a quarter of the HP or less has the words "Low HP".

**A frozen fighter's panel is printed in negative** until the freeze ends. Its ground
and its ink trade places, so every contrast above holds and nobody gets a new
colour. The panel also says "frozen" and for how many ticks.

## Type

- **Dela Gothic One** for names, damage and headings: a heavy poster face whose
  weight holds up over screentone.
- **Barlow Semi Condensed** for everything read as text: narrow enough for
  `1471 / 1770 HP` in a small panel, with tabular figures so numbers do not shift.

Both are under the SIL Open Font License 1.1. The licence files ship beside the
fonts. Nothing below 15 px at 1280 x 720. Sentence case, no wide tracking.

## Panels

- The party stands left, the foes right. The gutters lean the same way everywhere.
- Panels are cut by ink gutters. No rounded corners, shadows, glows or gradients.
- The acting fighter gets the largest panel. That is the one focal point.
- Screentone marks a fighter at rest; speed lines mark the two in colour. Neither
  is used as background decoration.
- A skill that lands prints its pattern on every panel it reaches, in place of the
  speed lines or the tone. A miss prints nothing.
- HP is a number and a bar, always both.
- The last event is written as a caption, in the words the log uses. After a defeat a
  tip takes its place: one sentence per encounter, from `tip` in `data/matchups.json`.
- The line at the top lists the turns to come, as far as they fit. A foe's name stands
  on paper.

## Moments

The battle stops for four things. Each covers the panels, holds still, and says what
happened in the largest type on the screen. Enter or a click ends it early.

| Moment | What it shows | Seconds |
| --- | --- | --- |
| A Stand at work | Its user steps back as a shadow in ink. The Stand comes forward on paper, with the pattern of the skill behind it | 1.2, and 0.7 when that skill comes again |
| A critical hit | The number, on the accent of the one who hit | 1.2 |
| A fighter goes down | Their panel, broken in two | 1.8 |
| The result | The winning side, one panel each, with the fallen in tone | 2.4 |

- A Stand is faint behind its user before it comes forward: in the menu, while one of
  its skills is in focus, and for the beat after the skill is chosen.
- A skill belongs to a Stand when `data/stands.json` lists it there. The others have a
  pattern and no moment.
- Nothing moves inside a moment. It lands once, like a number, and it is gone with a cut.

## Patterns

- One per skill, in `src/game/scripts/marks.gd`, so two fighters never look alike when
  they act: a stopped dial for Jotaro's stop, wide rays for Dio's, splinters that close
  for Restore, missing strips for Erase Time, the rings of a bell for Grave Toll.
- A pattern says what the skill does with flat shapes. Paper on an accent, ink on paper,
  and never a colour of its own.
- A skill without a pattern keeps the speed lines, so new content still needs no code.

## Motion

- Damage lands large and tilted on the panel that took it, then leaves.
- A panel changes to colour when its turn starts, with no fade on the others.
- The system's reduce-motion setting makes damage and moments appear without the
  landing. Godot reads it on Windows and macOS. Nothing on screen loops while the player is
  choosing.

## Sound

- A sound never says anything alone. The number, the word or the log says it too.
- Eight kinds of event have a sound: damage, damage from a condition, a miss, a heal, a
  heal from a condition, a new condition, a tempo freeze and a fighter going down. A
  critical hit has its own. The events that come with almost every turn are silent, so
  these can be heard.
- Music is quiet on the title screen and after a result, and rises over three seconds when
  a battle starts. Both bosses have their own theme; the other fights share two.
- Every effect stands clear of the music, which dips while one plays. In a battle each is
  at least 15 dB above the loudest theme. A step through a menu causes no dip and is at
  least 10 dB above it. Measured A-weighted: the loudest 50 ms of the sound against the
  level the music stays under 90% of the time.
- `M`, or the button at the lower right, steps through sound on, music off and sound off.
  The game remembers the choice.
- Every file is CC0 and is listed in
  [`SOURCES.md`](../src/game/audio/SOURCES.md) with its origin.

## Input

- A menu always opens with an item focused. Arrows move, Enter confirms, Esc
  goes back. The mouse does everything the keyboard does.
- The focused command shows its one-sentence description, target and SP left.

## Out of bounds

- Official art, logos, panels, poses, lettering or character silhouettes.
- The sound-effect lettering the series is known for. Impact here is the number.
- Copying another game's menus.
- Music, voices, battle cries or effects from the series, and imitations of them. The
  tempo freeze does not sound like stopped time in the anime.

Figures are original silhouettes. Until they are drawn, a plain stand-in figure
is used and is not presented as finished art. Every Stand has the same one, a suit of
plates that belongs to nobody, whatever its description says.

A figure is one file, `src/game/art/figures/<name>.svg`, where `<name>` is the
combatant id after the dot: `jotaro.svg` for `pc.jotaro`. The screen uses it as
soon as it exists. It is one solid shape in ink and is drawn unchanged, in colour, at
rest and in a moment. In a panel it takes 80% of the height or less, stands on the lower
edge and is cropped by the sides. Leave the background transparent.

A Stand is one file too, `src/game/art/stands/<name>.svg`: `star_platinum.svg` for
`stand.star_platinum`. A moment draws it unchanged, 640 pixels tall with the lowest 40
cut off. Behind its user it is the same picture at 35%.
