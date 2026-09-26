# 中秋 · 水墨山水

[English](README.md) | **中文**

一段 30 秒的竖屏（9:16）中秋动画，采用中国水墨山水画的风格。全片没有文字，也没有使用任何图片素材：每一帧都由一个 GLSL 片元着色器实时计算。配乐由本地部署的 [ACE-Step 1.5](https://github.com/ACE-Step/ACE-Step-1.5) 生成，画面节奏按配乐卡点。

<p align="center"><img src="docs/poster.jpg" width="360" alt="雾中水墨远山上方一轮明月，雁阵飞过月亮，湖上一叶孤舟点着灯"></p>

**观看：** [midautumn-shanshui-9x16.mp4](../../releases/latest)（1080×1920，60fps，30 秒，含配乐）

![从空白宣纸到结尾云雾的六个关键帧](docs/keyframes.jpg)

| 2.4 秒 | 4.8 秒 | 11.0 秒 | 15.6 秒 | 18.6 秒 | 26.5 秒 |
|---|---|---|---|---|---|
| 白纸落下第一笔墨 | 群山晕开 | 暮色渲染，明月初升 | 月满 | 雁阵过月 | 云雾升起，淡出 |

## 画面构成

- **纸与墨**：宣纸纹理固定在画框上，墨色以相乘的方式叠加，所以墨层重叠处会像真实水墨一样加深。每个形体都以"湿墨晕开"的方式出现（按噪声阈值逐渐扩散），扩散的边缘有积墨。
- **近岸**：取法倪瓒，一道低缓的坡岸，上有一座赏月小亭和两株疏树，隔着开阔的水面望向远山，即"一河两岸"的构图。
- **山**：中景和远景的山逐峰绘制。墨色在山脊下最浓，到山脚化入云雾，每座山脚下的雾会遮住它身后的景物。背光一侧用披麻皴，山顶加点苔。
- **天与月**：夜空用淡墨围着月亮渲染，月亮本身保留纸的底色，即"烘云托月"。明月从远山后升起，在水面上投下一道破碎的月光。
- **点景**：一叶孤舟提灯划过湖面，一行雁阵飞过月亮，一枝桂花开放后随风飘落。
- **镜头**：从贴近水面的位置开始，向上摇起并带出各层之间的视差，最后缓慢推向月亮。

## 画面与配乐卡点

| 时间 | 音乐 | 画面 |
|---|---|---|
| 1.75 / 2.21 / 2.65 / 3.09 / 3.55 秒 | 五声古筝拨弦 | 每一声落一笔墨：亭子所在的土坡、坡岸尖端、亭子、左侧土坡、前景土坡 |
| 4.51 / 5.01 秒 | 乐队整体进入 | 中景群山、远景群山依次晕开 |
| 10.67 秒 | 起音 | 船灯点亮 |
| 15.47 秒 | 停顿后的展开 | 明月升过群山，光晕放大 |
| 约 18 秒 | 17.99 与 18.57 秒的起音 | 雁阵飞到月前 |
| 28 至 30 秒 | 渐弱 | 云雾升起，画面淡出 |

从成片中实测，晕墨的爆发点与对应拨弦的误差都在 0.1 秒以内（1.73 对 1.75、2.13 对 2.21、3.58 对 3.55、4.47 对 4.51 秒）。

## 配乐

在 Apple M3 Max 上用 ACE-Step 1.5 生成：XL-sft DiT 模型，text2music 模式，纯器乐，24 步，CFG 7，66 BPM，时长 34 秒。任务文件 [`music/jobsA.json`](music/jobsA.json) 用两组提示词生成了 8 段候选。最终选用的一段（A 小调，seed 24）是根据频谱和起音分析挑出来的，因为它的结构和画面最契合：开头稀疏的拨弦，14.5 秒的停顿，15.47 秒的展开，30 秒前自然收尾。由 [`music/master.py`](music/master.py) 做母带处理，响度为 −15 LUFS，真峰值 −1.5 dBTP。

所选配乐的提示词：

> Minimalist Chinese ambient film score, ink-wash landscape mood: sparse guzheng plucks, a dizi flute melody drifting over warm sustained strings, faint wind, pentatonic, poetic and tranquil, gradual swell then fading to silence, cinematic, no drums, no percussion, acoustic instruments

## 自己构建

环境要求：Python 3.10 以上、ffmpeg、支持 OpenGL 3.3 的显卡。已在搭载 Apple M3 Max 的 macOS 上测试。

```bash
python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
.venv/bin/python render.py still 2.4 11 18.6   # 输出静帧到 frames/
.venv/bin/python render.py video 60 2          # 1800 帧，2 倍超采样 -> renders/midautumn_silent.mp4（M3 Max 约 9 分钟）
.venv/bin/python render.py mux                 # 合入 music/score_final.wav -> renders/midautumn_9x16.mp4
```

重新生成配乐是可选步骤，需要本地安装 ACE-Step 1.5 并下载 XL-sft 模型：

```bash
ACESTEP_DIR=~/ACE-Step-1.5 ~/ACE-Step-1.5/.venv/bin/python music/ace_run.py music/jobsA.json
python3 music/master.py music/outA/<选中的音频>.wav
```

ACE-Step 在不同机器上的输出不保证完全一致，所以仓库里附带了处理好的配乐。如果换用其他配乐，需要按新配乐的起音点重新调整 `scene.glsl` 中 `main()` 里的 `S(a, b, t)` 时间参数。

## 文件说明

| 路径 | 用途 |
|---|---|
| `scene.glsl` | 整部动画：一个片元着色器，以 `iTime`（秒）驱动 |
| `render.py` | 离线渲染器（moderngl）：输出静帧、60fps 视频，以及最终合成 |
| `music/jobsA.json` | ACE-Step 任务：两组提示词，8 个种子 |
| `music/ace_run.py` | 运行 ACE-Step 任务 |
| `music/master.py` | 裁剪、淡出、两遍响度标准化 |
| `music/score_final.wav` | 处理好的配乐（48 kHz，24 bit） |
| `docs/` | 本说明中使用的图片 |

想改画面就编辑 `scene.glsl`：时间线和图层顺序在 `main()` 里，镜头路径在 `setupCamera()` 里，墨色在各处 `glaze(...)` 调用里。渲染整片之前，先出几张静帧检查。

## 许可

代码采用 [MIT 许可证](LICENSE)。配乐由 ACE-Step 1.5（MIT 许可）生成。本项目通过 [Claude Code](https://claude.com/claude-code) 以 vibe coding 的方式完成。
