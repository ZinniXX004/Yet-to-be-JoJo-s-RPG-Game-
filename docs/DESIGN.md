# Design direction

Every screen in `src/game` follows this page. A change that breaks a rule here
changes the rule here first.

> Reading this as: the battle screen of a turn-based fan game, for someone who
> likes fighting manga, printed in ink on paper. ENERGY 3, RHYTHM 3, MOTION 2.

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
word "Target" and only the first is in colour.

Colour never carries a meaning alone. The target also has the word "Target", the
acting fighter also has the larger panel and the first place in the turn order.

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
- HP is a number and a bar, always both.
- The last event is written as a caption, in the words the log uses.

## Motion

- Damage lands large and tilted on the panel that took it, then leaves.
- A panel changes to colour when its turn starts, with no fade on the others.
- The system's reduce-motion setting makes damage appear without the landing.
  Godot reads it on Windows and macOS. Nothing loops while the player is choosing.

## Input

- A menu always opens with an item focused. Arrows move, Enter confirms, Esc
  goes back. The mouse does everything the keyboard does.
- The focused command shows its one-sentence description, target and SP left.

## Out of bounds

- Official art, logos, panels, poses, lettering or character silhouettes.
- The sound-effect lettering the series is known for. Impact here is the number.
- Copying another game's menus.

Figures are original silhouettes. Until they are drawn, a plain stand-in figure
is used and is not presented as finished art.

A figure is one file, `src/game/art/figures/<name>.svg`, where `<name>` is the
combatant id after the dot: `jotaro.svg` for `pc.jotaro`. The screen uses it as
soon as it exists. It is drawn unchanged, both in colour and at rest, at 80% of
the panel's height or less, standing on the panel's lower edge and cropped by
its sides. Leave the background transparent.
