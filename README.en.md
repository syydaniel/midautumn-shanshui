# Mid-Autumn Ink Landscape

<!-- series:head 由 syydaniel/skills 生成，请到那边改 -->
<picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/syydaniel/syydaniel/main/assets/banner/midautumn-shanshui-dark.svg"><img src="https://raw.githubusercontent.com/syydaniel/syydaniel/main/assets/banner/midautumn-shanshui-light.svg" width="100%" alt="中秋水墨山水：三十秒的水墨山水，一张图片都没用"></picture>
<!-- /series:head -->

[中文](README.md)

Thirty seconds of a moon coming up behind the mountains, in a vertical frame. There are no image files in it. Everything is drawn by one shader, a small program that runs on the graphics card.

[![Six frames, from blank paper to rising mist](docs/keyframes.jpg)](../../releases/latest)

[Download the film](../../releases/latest): 1080×1920, 60 fps, with sound.

## What you see

It starts on blank rice paper. Each pluck of the guzheng drops one stroke of ink, five in all, and when the other instruments come in the mountains bleed into view.

The layout follows the painter Ni Zan: a low bank with a pavilion and two thin trees, then a wide stretch of water, then the far hills. The ink is darkest under the ridges and fades into mist at the foot. The moon isn't painted. It is bare paper with a light wash around it, which is an old technique in Chinese ink painting.

Later a small boat goes by with a lamp, some geese cross the moon, and a branch of osmanthus flowers and drops its petals.

## Timed to the music

I generated eight takes with ACE-Step 1.5 on my own Mac and picked one that starts sparse and has a pause in the middle. Then I timed the picture to it.

| Time | Music | Picture |
| --- | --- | --- |
| 1.75 to 3.55 s | five plucks | one stroke of ink each |
| 4.5 s | everyone comes in | the mountains appear |
| 10.7 s | an accent | the lamp on the boat lights |
| 15.5 s | a pause, then it opens up | the moon clears the peaks |
| 18 s | two more notes | the geese reach the moon |
| 28 s | fades | mist rises |

I measured it afterwards. The ink lands within 0.1 s of the plucks.

## Render it yourself

You need Python 3.10 or later, ffmpeg and a GPU with OpenGL 3.3. On an M3 Max the whole film takes about nine minutes.

```bash
python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
.venv/bin/python render.py still 2.4 11 18.6   # a few stills first, in frames/
.venv/bin/python render.py video 60 2          # the whole film, 60 fps, 2x supersampling
.venv/bin/python render.py mux                 # adds the music, output in renders/
```

To change the picture, edit [`scene.glsl`](scene.glsl). The timing is in `main()`, the camera path in `setupCamera()`, and the ink in the `glaze(...)` calls.

The finished track is `music/score_final.wav`. For a different one, install ACE-Step 1.5, use `music/ace_run.py` and `music/master.py`, then move the times in `main()` to match. ACE-Step may give you something different on another machine.

## License

[MIT](LICENSE). Written together with [Claude Code](https://claude.com/claude-code).
