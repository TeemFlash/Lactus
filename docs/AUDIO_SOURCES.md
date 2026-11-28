# HoopFlick Sound Recordings

The game build uses real recordings, replacing the synthetic effects.

| App file | Recording and creator | License | Processing |
| --- | --- | --- | --- |
| `assets/audio/swish_recorded.wav` | [Basketball Swish - vhschool2019](https://freesound.org/people/vhschool2019/sounds/716930/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Full 0.5 s; mono PCM16 / 44.1 kHz; 100 Hz / 12 kHz filters, short fades, -4 dB |
| `assets/audio/rim_recorded.wav` | [basketball.wav - reedhos](https://freesound.org/people/reedhos/sounds/244348/) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | First impact: 0.11-1.01 s; mono PCM16 / 44.1 kHz; 85 Hz / 11 kHz filters, short fades, -5 dB |

The creator of the first recording describes a ball passing through a net, recorded on an iPad. The creator of the second describes several basketball impacts against a rim, recorded on a Samsung Galaxy S3. Both pages explicitly state CC0. The files were prepared from Freesound's public HQ MP3 previews, not the uncompressed source WAV files.

Links to the files used:

- [Swish HQ](https://cdn.freesound.org/previews/716/716930_9589340-hq.mp3)
- [Rim HQ](https://cdn.freesound.org/previews/244/244348_4468535-hq.mp3)

Final parameters were checked programmatically: one channel, PCM16, 44.1 kHz, durations of 0.5 / 0.9 s, and peaks of -5.14 / -4.52 dBFS. The game also applies a volume of 0.85. There is no additional loss from MP3 re-encoding: the results are stored as WAV files.

SHA-256:

```text
0e18b49ecdc5e7e3c398fd044d5fa971192e9973cc82f75c1e1036338adbc5c1  swish_recorded.wav
82f725b9996ab14b8f845bb6f7745a75049c6734ef7aa0ab0b22a130e988e1b7  rim_recorded.wav
```

## Delay on a successful shot

Before the change, `FlameAudio.createPool` used the default `MediaPlayer` mode. The scoring event handler waited for haptics and audio loading or reloading in sequence. If an error occurred or the initial preload was still incomplete, the handler could create and prepare native audio players.

The menu now preloads two players for each short effect in `PlayerMode.lowLatency` (SoundPool on Android). The scoring event handler plays a ready sound, does not call `load`, does not wait for haptics, and does not create players when the pool is full. Since SoundPool does not report completion, a timer returns the player to the pool after the clip duration plus 50 ms. If two instances of the same effect are already playing, the next one is skipped until a player becomes available. A failed load can only be retried by an explicit menu preload.

This removes the identified path that initialized audio late. A severe freeze on a particular phone cannot be attributed solely to this path without profiling. Perceived loudness and playback through the phone speaker need to be checked on the device; the local tool does not support audio playback.
