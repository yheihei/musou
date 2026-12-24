#!/usr/bin/env python3
"""ElevenLabs から落とした Romaco の MP3 2 本を、落ちた順に <名前>_v1・_v2 として声のフォルダへ移し、WAV も作る。

    python3 koe_toru.py <声のフォルダ> <名前>     例: koe_toru.py ~/Movies/Musou/x_post_xxx/voice m1

~/Downloads の Romaco の MP3 がちょうど 2 本のときだけ動く。1 つの台本を落とすたびに走らせる。
"""
import glob, os, shutil, subprocess, sys

dst, name = os.path.expanduser(sys.argv[1]), sys.argv[2]
os.makedirs(dst, exist_ok=True)
fs = sorted(glob.glob(os.path.expanduser("~/Downloads/ElevenLabs_*Romaco*.mp3")), key=lambda f: (os.stat(f).st_birthtime, f))
if len(fs) != 2:
    sys.exit(f"2本のはずが {len(fs)} 本: {fs}")
outs = [f"{dst}/{name}_v{i}.mp3" for i in (1, 2)]
if any(os.path.exists(o) for o in outs):
    sys.exit(f"{name} はもうある。名前を変える")
for f, out in zip(fs, outs):
    shutil.move(f, out)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", out, "-ar", "48000", out[:-4] + ".wav"], check=True)
    d = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", out], capture_output=True, text=True).stdout.strip()
    print(os.path.basename(out), d)
