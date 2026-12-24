"""声を文字に起こし、字ごとの秒と音量の谷を出す。読みの確かめと、build.py の V の区切りに使う。

    uvx --offline --from mlx-whisper python koe_yomi.py <wav か mp4>...

谷は「始-終」。文の区切りは谷の中に置く。--offline で失敗したら（モデルが手元に無い時）外す。
"""
import re, subprocess, sys

import mlx_whisper

for f in sys.argv[1:]:
    r = mlx_whisper.transcribe(f, path_or_hf_repo="mlx-community/whisper-large-v3-turbo", language="ja", word_timestamps=True)
    print("==", f)
    for s in r["segments"]:
        print("  ", s["text"], round(s["avg_logprob"], 3))
        print("    ", " ".join(f"{w['word']}@{w['start']:.2f}" for w in s["words"]))
    e = subprocess.run(["ffmpeg", "-hide_banner", "-i", f, "-af", "silencedetect=noise=-38dB:d=0.12", "-f", "null", "-"], capture_output=True, text=True).stderr
    print("   谷", " ".join(f"{float(a):.2f}-{float(b):.2f}" for a, b in re.findall(r"silence_start: (-?[\d.]+).*?silence_end: ([\d.]+)", e, re.S)))
