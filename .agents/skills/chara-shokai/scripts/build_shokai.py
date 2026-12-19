"""キャラ紹介動画（横長・1440x1120・60fps）を、録画と字幕の設定ファイルから作る（Skill の chara-shokai）。

    /opt/homebrew/bin/python3.11 -I build_shokai.py <設定.json>

設定の例は Skill の shokai_uka.json（2026-12-19 の宇迦の回）。
- 録画（rokuga_shokai.py の書き出し、976x672）の上 34px（型の名前と秒の黄色い札）を切って 1440x990 にする
- 型のカット（kata: true）は、その黄色い札の字が出たコマを型の始まりとし、a〜b はそこからの秒
- 頭の札は立ち絵と名前を headless Chrome で 2 倍に書き出し、ゆっくり寄せる。締めはアイキャッチに寄せる
- 字幕の帯は 1 行。tag（通常・チャージ・速さ・奥義）を付けると左に色の札が付く
- BGM は頭から流し、締めの間にフェードアウト
"""
import json
import subprocess
import sys
from pathlib import Path

SPEC = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
WORK = Path(SPEC["work"]).expanduser()
CUTS = WORK / "cuts"
OUT = Path(SPEC["out"]).expanduser()
BGM = SPEC["bgm"]
EYECATCH = SPEC["eyecatch"]  # 1672x941 のアイキャッチ
TACHIE = SPEC["tachie"]
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SR = 48000
FPS = 60
W, GAME_H, BAND = 1440, 990, 130
H = GAME_H + BAND
END_SILENT = 0.3
# 録画は 976x672。上 34px（黄色い札）を切り、1440x990 と同じ縦横比にする
CROP = "crop=928:638:24:34"
CROP_KAO = "crop=820:564:78:34"

# kata は型の始まり（札の字が出たコマ）から a〜b 秒。src だけのものは録画の a〜b 秒。crop が "kao" なら顔に寄せる
CLIPS = SPEC["clips"]
for _c in CLIPS:
    if _c.get("crop") == "kao":
        _c["crop"] = CROP_KAO
    if _c.get("end"):
        _c["still"] = EYECATCH
        _c.setdefault("html", 'CryptoNinja 1000 Slash<span style="color:#e8c547;margin-left:28px">Robloxで公開中！</span>')
TAG_COLOR = {"通常": "#3a3d46", "チャージ": "#c2461e", "速さ": "#2f6f8f", "奥義": "#e8c547"}

CSS = f"""
html,body{{margin:0;background:transparent}}
.c{{position:relative;width:{W}px;height:{H}px}}
.band{{position:absolute;left:0;top:{GAME_H}px;width:{W}px;height:{BAND}px;background:#0f1013;
  display:flex;align-items:center;justify-content:center}}
.cap{{font-family:'Hiragino Sans','Hiragino Kaku Gothic ProN',sans-serif;font-weight:700;font-size:52px;
  color:#fff;letter-spacing:0.01em;white-space:nowrap;display:flex;align-items:center}}
.tag{{font-size:34px;font-weight:800;padding:6px 18px;border-radius:8px;margin-right:24px;line-height:1.2}}
"""


def chrome_shot(html, path, w, h, scale=1):
    hp = path.with_suffix(".html")
    hp.write_text(html, encoding="utf-8")
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--force-device-scale-factor={scale}",
                    "--default-background-color=00000000", f"--window-size={w},{h}", f"--screenshot={path}",
                    "--allow-file-access-from-files", f"file://{hp}"], check=True, capture_output=True)


def render_caption(c, path):
    tag = ""
    if c.get("tag"):
        fg = "#111" if c["tag"] == "奥義" else "#fff"
        tag = f'<span class="tag" style="background:{TAG_COLOR[c["tag"]]};color:{fg}">{c["tag"]}</span>'
    html = f"""<html><head><meta charset="utf-8"><style>{CSS}</style></head><body><div class="c">
<div class="band"><div class="cap" id="cap">{tag}<span id="t">{c.get("html", c["cap"])}</span></div></div></div>
<script>const t=document.getElementById('t');const cap=document.getElementById('cap');let fs=52;
while(cap.getBoundingClientRect().width>{W - 70}&&fs>30){{fs-=2;t.style.fontSize=fs+'px';}}</script></body></html>"""
    chrome_shot(html, path, W, H)


def render_card(path):
    """頭の札（2 倍で書き出し、ゆっくり寄せる）。右に立ち絵、左に名前"""
    html = f"""<html><head><meta charset="utf-8"><style>
html,body{{margin:0}}
.c{{position:relative;width:{W}px;height:{GAME_H}px;overflow:hidden;
  background:radial-gradient(circle at 70% 55%,#7a2a12 0%,#3a1410 38%,#120c0c 72%)}}
.img{{position:absolute;right:-20px;bottom:-30px;width:840px;height:840px;object-fit:contain;
  filter:drop-shadow(0 0 40px rgba(255,150,40,.45))}}
.name{{position:absolute;left:110px;top:300px;font-family:'Hiragino Mincho ProN','Hiragino Sans',serif;font-weight:800;
  font-size:210px;color:#fff;letter-spacing:.08em;line-height:1}}
.en{{position:absolute;left:118px;top:540px;font-family:'Hiragino Sans',sans-serif;font-weight:800;font-size:54px;
  color:#e8c547;letter-spacing:.35em}}
.sub{{position:absolute;left:118px;top:640px;font-family:'Hiragino Sans',sans-serif;font-weight:700;font-size:42px;color:#f2e6da}}
</style></head><body><div class="c">
<img class="img" src="file://{TACHIE}">
<div class="name">{SPEC["name"]}</div><div class="en">{SPEC["name_en"]}</div><div class="sub">{SPEC["sub"]}</div>
</div></body></html>"""
    chrome_shot(html, path, W, GAME_H, scale=2)


def label_starts(name):
    """左上の札の字が出たコマ（型の始まり）の pts 秒"""
    ft = [x["pts"] / 90000 for x in json.loads((WORK / f"{name}_ft.json").read_text())]
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(WORK / f"{name}.mp4"), "-vf", "crop=200:20:30:5,scale=1:1",
                          "-fps_mode", "passthrough", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
                         capture_output=True, check=True).stdout
    ji = [raw[i] + raw[i + 1] for i in range(0, len(raw), 3)]
    sakai = max(ji) * 0.35
    idx = [i for i in range(1, len(ji)) if ji[i] > sakai >= ji[i - 1]]
    return [ft[i] - ft[0] for i in idx]


def cut_still(c, path, src):
    n = c["frames"]
    if c.get("card"):
        vf = (f"scale={W * 2}:{GAME_H * 2},zoompan=z='1+0.04*on/{n}':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d={n}:s={W}x{GAME_H}:fps={FPS},"
              f"setsar=1")
    else:
        cw = round(941 * W / GAME_H)
        vf = (f"crop={cw}:941:{(1672 - cw) // 2}:0,scale={W * 2}:{GAME_H * 2}:flags=lanczos,"
              f"zoompan=z='1+0.05*on/{n}':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d={n}:s={W}x{GAME_H}:fps={FPS},"
              f"setsar=1,fade=t=in:st=0:d=0.25")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-loop", "1", "-framerate", "1", "-t", "1", "-i", str(src),
                    "-vf", vf, "-frames:v", str(n), "-an", "-c:v", "libx264", "-crf", "12", "-preset", "medium",
                    "-pix_fmt", "yuv420p", "-r", str(FPS), str(path)], check=True)


def cut_clip(c, path):
    a = c["a"]
    if c.get("kata"):
        s = label_starts(c["src"])
        print(f"   {c['src']} 型の始まり {[round(x, 2) for x in s]}")
        a += s[0]
    vf = f"fps={FPS},{c.get('crop', CROP)},scale={W}:{GAME_H}:flags=lanczos,setsar=1,setpts=PTS-STARTPTS"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{a:.4f}", "-t", f"{c['dur'] + 0.3:.4f}",
                    "-i", str(WORK / f"{c['src']}.mp4"), "-vf", vf, "-frames:v", str(c["frames"]), "-an",
                    "-c:v", "libx264", "-crf", "12", "-preset", "medium", "-pix_fmt", "yuv420p", "-r", str(FPS),
                    str(path)], check=True)


def main():
    CUTS.mkdir(exist_ok=True)
    t = 0
    for c in CLIPS:
        if "dur" not in c:
            c["dur"] = c["b"] - c["a"]
        c["frames"] = round(c["dur"] * FPS)
        c["T"] = t / FPS
        t += c["frames"]
    total = t / FPS
    for c in CLIPS:
        print(f"{c['name']:7s} out {c['T']:6.2f}  {c['frames'] / FPS:5.2f}s  {c['cap']}")
    print(f"total {total:.2f}s")

    lst, ov = [], []
    for k, c in enumerate(CLIPS):
        p = CUTS / f"clip{k:02d}_{c['name']}.mp4"
        if c.get("card"):
            card = CUTS / "card.png"
            render_card(card)
            cut_still(c, p, card)
        elif c.get("still"):
            cut_still(c, p, c["still"])
        else:
            cut_clip(c, p)
        lst.append(f"file '{p}'")
        png = CUTS / f"cap{k:02d}_{c['name']}.png"
        render_caption(c, png)
        ov.append(f"file '{png}'\nduration {c['frames'] / FPS:.6f}")
    ov.append(f"file '{png}'")
    (CUTS / "clips.txt").write_text("\n".join(lst) + "\n")
    (CUTS / "overlay.txt").write_text("\n".join(ov) + "\n")

    subprocess.run([
        "ffmpeg", "-v", "error", "-y",
        "-f", "concat", "-safe", "0", "-i", str(CUTS / "clips.txt"),
        "-f", "concat", "-safe", "0", "-i", str(CUTS / "overlay.txt"),
        "-i", BGM,
        "-filter_complex",
        f"[0:v]setpts=PTS-STARTPTS,pad={W}:{H}:0:0:color=#0f1013[g];"
        f"[1:v]fps={FPS},format=rgba,setpts=PTS-STARTPTS[o];"
        f"[g][o]overlay=0:0:eof_action=repeat:shortest=0,format=yuv420p[v];"
        f"[2:a]atrim=0:{total:.4f},asetpts=PTS-STARTPTS,aresample={SR},"
        f"loudnorm=I=-14:TP=-1.5:LRA=11,alimiter=limit=0.79:attack=2:release=60:level=false,"
        f"afade=t=out:st={CLIPS[-1]['T']:.4f}:d={total - CLIPS[-1]['T'] - END_SILENT:.4f},aresample={SR}[a]",
        "-map", "[v]", "-map", "[a]", "-t", f"{total:.4f}", "-r", str(FPS),
        "-c:v", "libx264", "-crf", "17", "-preset", "slow", "-profile:v", "high", "-pix_fmt", "yuv420p",
        "-movflags", "+faststart", "-c:a", "aac_at", "-b:a", "192k", str(OUT)], check=True)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
