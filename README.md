# Mid-Autumn · Ink Landscape

**English** | [中文](README.zh-CN.md)

A 30-second vertical (9:16) Mid-Autumn Festival animation in the style of Chinese ink-wash landscape painting (水墨山水). It has no text and no image assets. Every frame is computed by one GLSL fragment shader. The soundtrack was generated locally with [ACE-Step 1.5](https://github.com/ACE-Step/ACE-Step-1.5), and the picture is timed to it.

<p align="center"><img src="docs/poster.jpg" width="360" alt="Full moon over misty ink mountains, geese crossing the moon, a lantern boat on the lake"></p>

**Watch:** [midautumn-shanshui-9x16.mp4](../../releases/latest) (1080×1920, 60 fps, 30 s, with sound)

![Six key frames from blank paper to the closing mist](docs/keyframes.jpg)

| 2.4 s | 4.8 s | 11.0 s | 15.6 s | 18.6 s | 26.5 s |
|---|---|---|---|---|---|
| First ink on blank paper | Mountains bloom in | Dusk wash, moon rising | Full moon | Geese cross the moon | Mist rises, fade out |

## The scene

- **Paper and ink.** A rice-paper (宣纸) texture is fixed to the frame. Ink is glazed on multiplicatively, so overlapping washes darken the way real ink does. Each shape appears through a noise-threshold "wet bloom" with pigment pooling at the spreading edge.
- **Near bank.** Composed after Ni Zan (倪瓒): a low slope with a small moon-viewing pavilion and two sparse trees, looking across open water ("one river, two banks", 一河两岸).
- **Mountains.** The middle and far ranges are painted peak by peak. Ink is heaviest under the ridge and dissolves into mist at the foot, and each peak's mist hides what is behind it. The shaded flanks carry hemp-fibre texture strokes (披麻皴) and the crowns carry moss dots (点苔).
- **Sky and moon.** The night sky is washed around the moon and leaves the moon as unpainted paper (烘云托月, "paint the clouds to hold up the moon"). The moon rises from behind the far range and throws a broken column of light across the water.
- **Life in the scene.** A boat with a lantern drifts across the lake, a skein of geese crosses the moon, and an osmanthus (桂花) branch opens its flowers and lets them fall.
- **Camera.** It starts close on the water, tilts up with parallax between the layers, then pushes slowly toward the moon.

## Picture timed to the music

| Time | Music | Picture |
|---|---|---|
| 1.75 / 2.21 / 2.65 / 3.09 / 3.55 s | Five guzheng plucks | Each pluck drops one stroke of ink: the pavilion mound, the bank tip, the pavilion, the left slope, the front slope |
| 4.51 / 5.01 s | Full ensemble enters | The middle range, then the far range bloom in |
| 10.67 s | Onset | The boat lantern lights |
| 15.47 s | Swell after a breath | The moon clears the peaks and its glow opens |
| ~18 s | Onsets at 17.99 and 18.57 s | The geese reach the moon |
| 28 to 30 s | Decay | Mist rises and the frame fades out |

The ink bursts, measured from the rendered video, land within 0.1 s of the plucks they follow (1.73 vs 1.75, 2.13 vs 2.21, 3.58 vs 3.55, 4.47 vs 4.51 s).

## Soundtrack

Generated with ACE-Step 1.5 on an Apple M3 Max: XL-sft DiT, text2music, instrumental, 24 steps, CFG 7, 66 BPM, 34 s. The job file [`music/jobsA.json`](music/jobsA.json) produced eight takes from two prompts. The chosen take (A minor, seed 24) was picked from spectrograms and onset analysis, because its shape fits the picture: sparse plucks, a breath at 14.5 s, a swell at 15.47 s and a natural decay by 30 s. It is mastered to −15 LUFS and −1.5 dBTP by [`music/master.py`](music/master.py).

Prompt of the chosen take:

> Minimalist Chinese ambient film score, ink-wash landscape mood: sparse guzheng plucks, a dizi flute melody drifting over warm sustained strings, faint wind, pentatonic, poetic and tranquil, gradual swell then fading to silence, cinematic, no drums, no percussion, acoustic instruments

## Build it yourself

Requirements: Python 3.10+, ffmpeg, and a GPU with OpenGL 3.3. Tested on macOS with an Apple M3 Max.

```bash
python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
.venv/bin/python render.py still 2.4 11 18.6   # stills -> frames/
.venv/bin/python render.py video 60 2          # 1800 frames, 2x supersampled -> renders/midautumn_silent.mp4 (about 9 min on an M3 Max)
.venv/bin/python render.py mux                 # adds music/score_final.wav -> renders/midautumn_9x16.mp4
```

Regenerating the music is optional. It needs a local ACE-Step 1.5 install with the XL-sft checkpoint:

```bash
ACESTEP_DIR=~/ACE-Step-1.5 ~/ACE-Step-1.5/.venv/bin/python music/ace_run.py music/jobsA.json
python3 music/master.py music/outA/<take>.wav
```

ACE-Step output is not guaranteed to be identical across machines, so the mastered soundtrack ships in the repo. If you use a different take, re-time the `S(a, b, t)` calls in `main()` of `scene.glsl` to its onsets.

## Files

| Path | Purpose |
|---|---|
| `scene.glsl` | The whole film: one fragment shader, driven by `iTime` in seconds |
| `render.py` | Offline renderer (moderngl): stills, the 60 fps video, and the final mux |
| `music/jobsA.json` | ACE-Step jobs: two prompts, eight seeds |
| `music/ace_run.py` | Runs the ACE-Step jobs |
| `music/master.py` | Trim, fade and two-pass loudness normalisation |
| `music/score_final.wav` | The mastered soundtrack (48 kHz, 24 bit) |
| `docs/` | Images used in this README |

To change the look, edit `scene.glsl`: the timeline and the layer order live in `main()`, the camera path in `setupCamera()`, and the ink colours in the `glaze(...)` calls. Check a few stills before rendering the full video.

## License

Code is released under the [MIT License](LICENSE). The soundtrack was generated with ACE-Step 1.5 (MIT). Made by vibe coding with [Claude Code](https://claude.com/claude-code).
