"""Master the chosen ACE-Step take to the 30 s picture: trim, tail fade, two-pass EBU R128 loudnorm.
usage: python3 music/master.py [take.wav]   -> music/score_final.wav (-15 LUFS, -1.5 dBTP, 48 kHz / 24 bit)
"""
import json, re, subprocess, sys
from pathlib import Path

HERE = Path(__file__).parent
SRC = Path(sys.argv[1]) if len(sys.argv) > 1 else HERE / "outA" / "798064b0-4768-8497-f64e-342e1e9f1f77.wav"
OUT = HERE / "score_final.wav"
BASE = "atrim=0:30,afade=t=out:st=29.2:d=0.8"
TARGET = "I=-15:TP=-1.5:LRA=11"

probe = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(SRC), "-af", f"{BASE},loudnorm={TARGET}:print_format=json",
                        "-f", "null", "-"], capture_output=True, text=True).stderr
m = json.loads(re.search(r"\{[^{}]*\"input_i\"[^{}]*\}", probe).group(0))
af = (f"{BASE},loudnorm={TARGET}:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}"
      f":measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true,aresample=48000")
subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(SRC), "-af", af, "-c:a", "pcm_s24le", str(OUT)], check=True)
print("wrote", OUT)
