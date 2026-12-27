# Audio sources

Every file in this folder is [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/):
anyone may copy, change and share it, also as a separate file. Only CC0 audio goes in
here, because this repository hands out the raw files. `tools/godot_smoke.py` fails when a
file is missing from this page.

The effects are from three packs by [Kenney](https://kenney.nl), and each pack's own
licence file says CC0. All files were downloaded on 2026-12-23. These were renamed and not
changed, except that the three themes were encoded again on 2026-12-27, from about 280 to
160 kbit/s, with `ffmpeg -i old.ogg -map_metadata -1 -c:a libvorbis -q:a 5 new.ogg`. Start
from the originals if they have to change again, because each round costs some quality:

| File | Original | Source |
| --- | --- | --- |
| `boss_theme.ogg` | "Boss Battle Theme" by Cleyton Kauffman, `CleytonRX - Battle RPG Theme Var.ogg` | [OpenGameArt](https://opengameart.org/content/boss-battle-theme) |
| `heat_theme.ogg` | "Heat Battle" by MintoDog, `heat_battle_bpm180.ogg` | [OpenGameArt](https://opengameart.org/content/heat-battle) |
| `space_theme.ogg` | "Space Battle" by MintoDog, `space_battle_bpm130.ogg` | [OpenGameArt](https://opengameart.org/content/space-battle) |
| `hit_1.ogg` | `impactPunch_medium_000.ogg` | [Impact Sounds](https://kenney.nl/assets/impact-sounds) |
| `hit_2.ogg` | `impactPunch_medium_001.ogg` | Impact Sounds |
| `hit_3.ogg` | `impactPunch_medium_003.ogg` | Impact Sounds |
| `critical.ogg` | `impactPlate_heavy_004.ogg` | Impact Sounds |
| `condition_damage.ogg` | `impactGeneric_light_000.ogg` | Impact Sounds |
| `downed.ogg` | `impactBell_heavy_001.ogg` | Impact Sounds |
| `miss.ogg` | `knifeSlice2.ogg` | [RPG Audio](https://kenney.nl/assets/rpg-audio) |
| `heal.ogg` | `confirmation_002.ogg` | [Interface Sounds](https://kenney.nl/assets/interface-sounds) |
| `condition.ogg` | `question_004.ogg` | Interface Sounds |
| `freeze.ogg` | `glass_004.ogg` | Interface Sounds |
| `move.ogg` | `select_002.ogg` | Interface Sounds |
| `choose.ogg` | `confirmation_001.ogg` | Interface Sounds |

These were made for this game, most of them from the same three packs, and are CC0 as well.
All of them are mono.

| File | Made from | How |
| --- | --- | --- |
| `blade.ogg` | `knifeSlice2.ogg`, RPG Audio | One swing cut out |
| `cord.ogg` | `creak3.ogg`, RPG Audio | Made louder |
| `drain.ogg` | Noise and a tone | Both sweep down |
| `flame.ogg` | Noise | Filtered, with sparks on top |
| `mend.ogg` | `impactGlass_light` and `impactGlass_medium`, `000` to `004`, and `impactGlass_heavy_003.ogg`, Impact Sounds | Thirteen shards played backwards, then the heavy one |
| `paper.ogg` | `bookFlip2.ogg`, RPG Audio | The first third of a second, saturated |
| `slam.ogg` | `impactMining_000.ogg`, `impactMining_002.ogg`, `impactSoft_heavy_003.ogg`, `impactPlate_heavy_002.ogg`, Impact Sounds | Layered and saturated |
| `stone.ogg` | `impactGlass_light_002.ogg`, Impact Sounds | Only turned to mono |
| `thread.ogg` | `pluck_001.ogg`, Interface Sounds | Only turned to mono |
| `time_breaks.ogg` | The glass of `mend.ogg`, `impactGlass_heavy_001.ogg`, `impactPlate_heavy_001.ogg`, `impactMining_001.ogg`, Impact Sounds, with tones and noise | A break, 34 falling shards and a low hum |
| `time_slows.ogg` | `tick_004.ogg`, Interface Sounds, with a tone and noise | Seven ticks, each later than the last, while the rest sinks |
| `time_stops.ogg` | `impactSoft_heavy_003.ogg`, `impactBell_heavy_001.ogg`, `impactPlate_heavy_000.ogg`, Impact Sounds, with a tone and noise | Layered, with an echo, and saturated |
| `toll.ogg` | `impactBell_heavy_001.ogg`, Impact Sounds | Two copies at 0.55 and 1.1 of its speed, layered and saturated |
