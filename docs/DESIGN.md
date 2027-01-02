# Design direction

Every screen in `src/game` follows this page. A change that breaks a rule here
changes the rule here first.

> Reading this as: the battle screen of a turn-based fan game, for someone who
> likes fighting manga, printed in ink on paper. ENERGY 4, RHYTHM 4, MOTION 4.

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
word "Target" and only the first is in colour. Whom a freeze would pass by has the words
"Must act first" in that place. The result is the one moment that breaks
this rule: everyone who still stands on the winning side is in colour. The main menu shows
two fighters in colour as well, the two who can stop time.

Colour never carries a meaning alone. The target also has the word "Target", the
acting fighter also has the larger panel and the first place in the turn order. A
fighter at a quarter of the HP or less has the words "Low HP".

**A frozen fighter's panel is printed in negative** until the freeze ends. Its ground
and its ink trade places, so every contrast above holds and nobody gets a new
colour. The panel also says "frozen" and for how many ticks.

**High contrast** is a setting. Ink becomes black, paper white, and the accents move with
them, so nothing else changes. Text then has a contrast of 7:1 or more everywhere, where it
is 5.7:1 or more without it. The lowest are a command that costs too much and ink on
Diavolo's red.

## Screen

The canvas is 1280 wide and 720 high. A window wider than 16:9 gets a lower one, down to 576
at 20:9, the whole screen of a phone, so everything is larger there and no bars are left. In a
battle the fighters give up that height and the menu keeps its own: five rows of 41 pixels,
which are 24 CSS pixels where a browser leaves a phone 340 of them. Full-screen scenes keep
their proportions and get wider.

On a phone Play fills the screen, unless the player has turned that off, and the hints speak of
taps and not of keys.

## Type

- **Dela Gothic One** for names, damage and headings: a heavy poster face whose
  weight holds up over screentone.
- **Barlow Semi Condensed** for everything read as text: narrow enough for
  `1471 / 1770 HP` in a small panel, with tabular figures so numbers do not shift.

Both are under the SIL Open Font License 1.1. The licence files ship beside the
fonts. Nothing below 15 px on the canvas. Sentence case, no wide tracking.

Dela Gothic One comes with 9,000 characters, most of them Japanese, that the game never
shows. The file here holds Latin letters, figures and punctuation only, 53 KB instead of
2.5 MB, and `tools/godot_smoke.py` fails when the content needs a character it lacks. Then
`pip install fonttools`, and cut the [original](https://github.com/syakuzen/DelaGothic) again
with a longer list:

```sh
pyftsubset original.ttf --output-file=src/game/fonts/DelaGothicOne-Regular.ttf \
  --layout-features="*" --name-IDs="*" --notdef-outline --glyph-names \
  --unicodes="U+0020-024F,U+2010-205E,U+20A0-20BF,U+2100-214F,U+2190-2193,U+2212,U+25A0-25CF"
```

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

The battle stops for six things. Each covers the panels, runs once, and says what
happened in the largest type on the screen. Enter or a click ends it early.

| Moment | What it shows | Seconds |
| --- | --- | --- |
| A Stand at work | Its user steps back as a shadow in ink. The Stand comes forward on paper and does what the skill says, with the pattern of the skill behind it | 1.2, and 0.7 when that skill comes again |
| Time stops | The same, until a circle spreads from the Stand over the whole screen and leaves it in negative. From then on nothing moves | 2.4, and 1.4 when it comes again |
| Time is erased | The same, until the battle breaks like a pane and falls away. In the dark behind it only the one who erased the time and their Stand are whole, and the one they strike stands in six places at once | 2.4, and 1.4 when it comes again |
| A critical hit | The number, on the accent of the one who hit | 1.2 |
| A fighter goes down | Their panel breaks in two, and the halves drift apart | 1.8 |
| The result | The winning side, one panel each, sliding in by turns, with the fallen in tone | 2.4 |

- A Stand is faint behind its user before it comes forward: in the menu, while one of
  its skills is in focus, and for the beat after the skill is chosen.
- A skill belongs to a Stand when `data/stands.json` lists it there. The others have a
  pattern and no moment.
- A stop takes hold of everyone in the same instant, together with the blow that may come
  with it.
- What moves in a moment is the deed itself, and the words land once, like a number. A moment
  ends as a still picture and is gone with a cut.

## Patterns

- One per skill, in `src/game/scripts/marks.gd`, so two fighters never look alike when
  they act: a stopped dial for Jotaro's stop, wide rays for Dio's, splinters that close
  for Restore, missing strips for Erase Time, the rings of a bell for Grave Toll.
- A pattern says what the skill does with flat shapes. Paper on an accent, ink on paper,
  and never a colour of its own.
- A pattern arrives piece by piece, at the pace of the deed: blow after blow for a barrage,
  one heavy star and then its cracks for a slam, two plates that close for a guard. What a
  Stand throws flies past in front of it and is gone when the pattern is complete.
- A skill without a pattern keeps the speed lines, so new content still needs no code.

## Menus

- The main menu is Play, Settings and Quit, with Play in focus. A browser has no Quit. From
  there Enter twice leads into a battle: **a new player is never more than two keys away
  from the first command.**
- The list describes the encounter in focus. Esc or its button goes back to the main menu.
- A result leads on to Fight again, Watch it again or Back to the list. While a battle is
  watched again, the line at the top right starts with "Replay:".
- The settings slide in from the right over any screen, and the battle stands still behind
  them. `S` or the button at the lower right opens them, and so does Esc in a battle while no
  target is being chosen. There a battle can also be left before it is over.
- Every setting holds at once and is remembered. Difficulty is not a setting, because each
  level would need its own win-rate bands.

## Motion

- Damage lands large and tilted on the panel that took it, then leaves. The figure is knocked
  back, and the bar slides after the number.
- A fighter who acts without a Stand steps in, and the blow lands at the end of the step.
- A panel changes to colour when its turn starts, with no fade on the others.
- **Nothing flickers.** Light and dark that trade places more than three times in a second can
  cause a seizure, so at most a quarter of any window of 341 by 256 pixels may do that
  ([WCAG 2.3.1](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html)).
  Pieces come one after another and stay, nothing spins fast, and large letters do not sweep
  over the picture. Only a recording shows whether a new pattern keeps to this.
- Reduced motion shows every moment and pattern complete at once, with the same sounds, and
  time is erased without breaking the battle or moving the music. The system decides, on
  Windows, on macOS and in a browser, unless the player has chosen in the settings.
- The fast battle speed runs everything 1.6 times as fast but the sounds. It keeps to the
  limit above.
- Nothing on screen loops while the player is choosing. The engine then draws nothing at
  all, which spares the battery of a phone.

## Sound

- A sound never says anything alone. The number, the word or the log says it too.
- Eight kinds of event have a sound: damage, damage from a condition, a miss, a heal, a
  heal from a condition, a new condition, a tempo freeze and a fighter going down. A
  critical hit has its own. The events that come with almost every turn are silent, so
  these can be heard.
- A skill has a sound of its own, heard as often as the picture strikes: up to sixteen blows
  for a barrage, four rips for Crimson Rage, one bell for Grave Toll. More than fourteen in a
  second would blur into a buzz. Strike and Guard have none.
- **The music is in the same time as the fighters.** When time stops it winds down like a
  tape and stands still, then it drags at half speed until nobody is frozen. Silence for that
  long would sound like a fault, because a player can take a minute over those turns. When
  time is erased only the break is heard, and the music goes on six seconds further along.
  In a browser it goes on as far along as the break was long.
- Music is quiet in the menus and after a result, and rises over three seconds when
  a battle starts. Both bosses have their own theme; the other fights share two.
- Every effect stands clear of the music, which dips while one plays. In a battle each is
  at least 15 dB above the loudest theme. A step through a menu causes no dip and is at
  least 10 dB above it. Measured A-weighted: the loudest 50 ms of the sound against the
  level the music stays under 90% of the time.
- A browser has no dip and no limiter. There the music is 6 dB lower and everything another
  3 dB, so the effects stay clear and nothing goes past full scale.
- `M` turns all sound off and on, anywhere. Music and effects each have a volume in ten
  steps, and at 50% they seem half as loud. The music plays on under the settings, so a
  change can be heard.
- Every file is CC0 and is listed in
  [`SOURCES.md`](../src/game/audio/SOURCES.md) with its origin.

## Input

- A menu always opens with an item focused. Arrows move, Enter confirms, Esc
  goes back. The mouse does everything the keyboard does.
- The focused command shows its one-sentence description, target and SP left.
- What a key does, a click does. A volume can be dragged.
- A finger cannot rest on a row to read it. So its first tap on an encounter, a command or a
  target only puts it in focus, and the second one confirms.

## Out of bounds

- Official art, logos, panels, poses, lettering or character silhouettes.
- The sound-effect lettering the series is known for. Impact here is the number.
- Copying another game's menus.
- Music, voices, battle cries or effects from the series, and imitations of them. Stopped
  time and erased time do not sound as they do in the anime.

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
