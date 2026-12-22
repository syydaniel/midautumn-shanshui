"""Render scene.glsl offline with moderngl.
  stills: .venv/bin/python render.py still 3 8 14 20 27   -> frames/still_XX.png
  video:  .venv/bin/python render.py video [fps] [ss]      -> renders/midautumn_silent.mp4
  mux:    .venv/bin/python render.py mux                    -> renders/midautumn_9x16.mp4 (+ music/score_final.wav)
"""
import sys, subprocess, time
from pathlib import Path
import numpy as np
import moderngl
from PIL import Image

ROOT = Path(__file__).parent
W, H = 1080, 1920
DUR = 30.0

def make(ss):
    ctx = moderngl.create_standalone_context(require=330)
    src = "#version 330\n" + (ROOT / "scene.glsl").read_text()
    vs = "#version 330\nin vec2 pos; void main(){ gl_Position = vec4(pos, 0., 1.); }"
    prog = ctx.program(vertex_shader=vs, fragment_shader=src)
    vbo = ctx.buffer(np.array([-1, -1, 1, -1, -1, 1, 1, 1], dtype="f4").tobytes())
    vao = ctx.vertex_array(prog, [(vbo, "2f", "pos")])
    fbo = ctx.simple_framebuffer((W * ss, H * ss), components=3)
    fbo.use()
    prog["iResolution"].value = (float(W * ss), float(H * ss))
    def frame(t):
        prog["iTime"].value = float(t)
        vao.render(moderngl.TRIANGLE_STRIP)
        a = np.frombuffer(fbo.read(components=3, alignment=1), dtype=np.uint8).reshape(H * ss, W * ss, 3)
        if ss > 1:  # box downsample in linear-ish float
            a = a.reshape(H, ss, W, ss, 3).astype(np.float32).mean(axis=(1, 3)).round().astype(np.uint8)
        return a[::-1]
    return frame

if __name__ == "__main__":
    mode = sys.argv[1]
    for d in ("frames", "renders"):
        (ROOT / d).mkdir(exist_ok=True)
    if mode == "still":
        frame = make(2)
        for s in sys.argv[2:]:
            t = float(s)
            Image.fromarray(frame(t)).save(ROOT / f"frames/still_{t:05.1f}.png")
            print("still", t)
    elif mode == "video":
        fps = int(sys.argv[2]) if len(sys.argv) > 2 else 60
        ss = int(sys.argv[3]) if len(sys.argv) > 3 else 2
        out = ROOT / "renders" / "midautumn_silent.mp4"
        frame = make(ss)
        n = int(round(DUR * fps))
        ff = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
                               "-s", f"{W}x{H}", "-r", str(fps), "-i", "-",
                               "-c:v", "libx264", "-preset", "slow", "-crf", "12", "-pix_fmt", "yuv420p",
                               "-tune", "grain", "-movflags", "+faststart", str(out)], stdin=subprocess.PIPE)
        t0 = time.time()
        for i in range(n):
            ff.stdin.write(frame(i / fps).tobytes())
            if i % 120 == 0:
                print(f"{i}/{n}  {time.time() - t0:.0f}s", flush=True)
        ff.stdin.close(); ff.wait()
        print("done", out, f"{time.time() - t0:.0f}s")
    elif mode == "mux":
        out = ROOT / "renders" / "midautumn_9x16.mp4"
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(ROOT / "renders" / "midautumn_silent.mp4"),
                        "-i", str(ROOT / "music" / "score_final.wav"), "-map", "0:v", "-map", "1:a", "-c:v", "copy",
                        "-c:a", "aac", "-b:a", "256k", "-ar", "48000", "-shortest", "-movflags", "+faststart", str(out)], check=True)
        print("done", out)
