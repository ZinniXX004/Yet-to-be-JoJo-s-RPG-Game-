# README picture and film

`battle-dio-boss.png` is the picture in the [README](../../README.md). It is kept
in plain Git rather than Git LFS (see `.gitattributes`), because GitHub then shows
it without spending LFS bandwidth. Keep it under 300 KB. Game assets still go to
LFS.

It is frame 721 of `matchup.dio_boss` at seed 7: Dio has stopped time, and Jotaro,
who can move in it, hits him with a Rush Barrage. Godot 4.7.1 Movie Maker wrote it
from a battle on autoplay, on 2027-01-02, on Linux with the compatibility renderer. The file is the frame as
written, with nothing added.

To retake it, build the bridge and sync `data/`
([DEVELOPMENT.md section 3](../DEVELOPMENT.md#3-building-the-gdextension)), then
run this from the repository root in `cmd.exe`:

```bat
mkdir recordings\dio7
"C:\Tools\Godot\Godot_v4.7.1-stable_win64_console.exe" --path src\game --write-movie "%CD%\recordings\dio7\f.png" --fixed-fps 10 -- --encounter=matchup.dio_boss --seed=7 --autoplay --quit-on-end
```

It writes one numbered image per frame, and the frame above is `f00000721.png`.
The movie path has to be absolute;
[section 3.3](../DEVELOPMENT.md#33-recording-a-playthrough) says why.

The same seed replays the same fight as long as the rules and `data/` stay the
same. Retake the picture when the battle screen changes, and choose the frame
again if the fight or its timing has changed too.

The film is an attachment of an issue comment, because GitHub plays a video in a
README only from there. It is 29 seconds of 1280 x 720 at 30 fps, cut from two
recordings with nothing added, and it stays under GitHub's limit of 10 MB. Before a
new one goes up, check it for flashes ([DESIGN.md](../DESIGN.md)). The rules have
changed since it was recorded. The two fights:

- `matchup.dio_boss` at seed 7. Jotaro uses Tempo Halt and Rush Barrage on Dio, Polnareff
  Riposte on Dio, Kakyoin Emerald Splash, Josuke Concussive Slam on Dio. Then Dio stops time.
- `matchup.diavolo_boss` at seed 3. Jotaro uses Rush Barrage and Polnareff Riposte. Then
  Diavolo erases time.
