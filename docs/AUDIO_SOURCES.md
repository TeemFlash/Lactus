# Lactus Sound Effects

The island game uses four short 8-bit effects that match the pixel art. They
are synthesized from square waves by [tool/synth_sounds.py](../tool/synth_sounds.py),
so they are original, contain no recordings and come out byte-identical on
every run.

| App file | When it plays | How it is made | Length |
| --- | --- | --- | --- |
| `assets/audio/land.wav` | The ball lands without scoring: back on the same island or on the hill | Square wave sliding 260 → 90 Hz plus a puff of seeded noise | 0.11 s |
| `assets/audio/coin.wav` | First landing on a new island | Two square notes, 988 Hz then 1319 Hz | 0.22 s |
| `assets/audio/perfect.wav` | A landing in the middle of a new island | Rising arpeggio 1047, 1319, 1568, 2093 Hz with a 25% pulse | 0.345 s |
| `assets/audio/warp.wav` | The ball flies into a portal | Wobbling square sweep rising from 180 Hz over 2.6 octaves | 0.7 s |

All four are mono PCM16 at 22.05 kHz. To change one, edit the script and run
`python3 tool/synth_sounds.py` (needs numpy); it rewrites the files in place.

SHA-256:

```text
b58b55e847a9a27f88c9055c264253492303dd1bbf326b5b02b15288af17bdb8  land.wav
914f3c7b3797a0ee153a50b3c47f72808fcf773fb85664ae8763b3e92c19df4b  coin.wav
71907f35548c9d809f6d73f364623cafdcdbaf95fbb7229760824b334228ccac  perfect.wav
222aa23c3e1516e9163eb9e673529f73f8d1072e64d09a3771f3561273329b56  warp.wav
```

The recorded basketball swish and rim sounds from the basket version of the
game (CC0 recordings from Freesound) were removed together with the hoops.

## No delay when the ball lands

The menu preloads two players for each effect in `PlayerMode.lowLatency`
(SoundPool on Android). The landing handler plays a ready sound, does not
call `load`, does not wait for haptics, and does not create players when the
pool is full. Since SoundPool does not report completion, a timer returns the
player to the pool a little after the clip ends (35 to 50 ms). If two instances of the same
effect are already playing, the next one is skipped until a player becomes
available. A failed load can only be retried by an explicit menu preload.

Perceived loudness through the phone speaker still needs to be checked on a
device; the build machine cannot play audio.
