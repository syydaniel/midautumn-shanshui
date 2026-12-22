# 中秋水墨山水

<!-- series:head 由 syydaniel/skills 生成，请到那边改 -->
<picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/syydaniel/syydaniel/main/assets/banner/midautumn-shanshui-dark.svg"><img src="https://raw.githubusercontent.com/syydaniel/syydaniel/main/assets/banner/midautumn-shanshui-light.svg" width="100%" alt="中秋水墨山水：三十秒的水墨山水，一张图片都没用"></picture>
<!-- /series:head -->

[English](README.en.md)

三十秒的竖屏动画，一轮月亮从山后面升起来。没有用任何图片素材，画面全是一个着色器（跑在显卡上的绘图程序）实时算的。

[![从白纸到云雾升起，六个画面](docs/keyframes.jpg)](../../releases/latest)

[下载成片](../../releases/latest)，1080×1920，每秒 60 帧，带配乐。

## 画的是什么

开头是一张空白的宣纸，古筝拨一下，纸上落一笔墨，一共五下。等乐队进来，远山才慢慢晕开。

构图学的是倪瓒的「一河两岸」：近处一道矮坡，上面一座亭子、两棵疏疏的树，隔着很宽的水面看远山。山脊下的墨最浓，到山脚就化进雾里。月亮没有画，那块地方留的是纸本来的颜色，四周用淡墨围出来，国画里叫「烘云托月」。

后面还有一条点着灯的小船，一行雁从月亮前面飞过去，还有一枝桂花，开了又落。

## 跟着音乐走

配乐是 ACE-Step 1.5 在我自己电脑上做的，出了八段，挑了一段开头音很少、中间有个停顿的，画面再照着它对：

| 时间 | 音乐 | 画面 |
| --- | --- | --- |
| 1.75 到 3.55 秒 | 古筝拨五下 | 每一下落一笔 |
| 4.5 秒 | 乐队进来 | 山晕开 |
| 10.7 秒 | 一个重音 | 船上的灯亮了 |
| 15.5 秒 | 停了一下再展开 | 月亮升过山头 |
| 18 秒 | 又两声 | 雁飞到月亮前面 |
| 28 秒 | 慢慢收 | 起雾，淡出 |

做完我量了一遍，墨落下去的时间和拨弦差不到 0.1 秒。

## 自己渲染

要 Python 3.10 以上、ffmpeg，还有支持 OpenGL 3.3 的显卡。我在 M3 Max 上跑的，整片大概九分钟。

```bash
python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
.venv/bin/python render.py still 2.4 11 18.6   # 先出几张静帧看看，在 frames/
.venv/bin/python render.py video 60 2          # 整片，每秒 60 帧，按两倍大小算再缩回来，边缘更细
.venv/bin/python render.py mux                 # 把配乐合进去，出来的在 renders/
```

想改画面就改 [`scene.glsl`](scene.glsl)。时间都在 `main()` 里，镜头怎么走在 `setupCamera()`，墨色在那些 `glaze(...)` 里。

配乐已经放在 `music/score_final.wav`。想换一段自己的，先装好 ACE-Step 1.5，用 `music/ace_run.py` 生成，再用 `music/master.py` 修一下头尾，然后照着新曲子的重音把 `main()` 里的时间改一遍。ACE-Step 换台机器，出来的不一定一样。

## 许可

代码是 [MIT](LICENSE)，是跟 [Claude Code](https://claude.com/claude-code) 一起写的。
