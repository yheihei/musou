"""進捗・紹介動画（X 用、1440x1120・60fps・ロマ子さまの声つき）の組み立て。Skill の shinchoku-douga の雛形。

~/Movies/Musou/x_post_<題>/build.py に写し、BGM・ART・V・SCENES をその回の中身に書き替えて使う。
中身は 2026-12-24 のネムとシャオランの回の例のまま。

    REDO=all /opt/homebrew/bin/python3.11 -I build.py          全部の場面を切り直す
    REDO=nemu,tora /opt/homebrew/bin/python3.11 -I build.py    直した場面だけ切り直す（場面を足した・並べ替えた時は all）

- 読むもの: rec/*.mp4（録画）、voice/*.wav（声）、img/（一枚絵）
- 書くもの: work/media_new.mp4、work/timeline.json。post/ には書かない（確認が済んだら手で写す）
- 録画の音は使わない。音は声と BGM だけ
"""
import json
import os
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).parent
WORK = HERE / "work"
CUTS = WORK / "cuts"
VOICE = HERE / "voice"
OUT = WORK / "media_new.mp4"  # 確認が済んだら post/media.mp4 へ写す
MM = Path.home() / "Movies/Musou"
# 紹介するステージの曲。番号は src/shared/Bgm.luau
BGM = str(Path.home() / "Downloads/Fukubukuro_Emotion/Fukubukuro_Emotion/51682_スポーツ、ワイルド、挑戦、闘志、スリル.wav")
END_BG = MM / "intro_1000slash/remotion/public/img/end_bg.jpg"
LOGO = MM / "intro_1000slash/remotion/public/img/logo.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SR = 48000
FPS = 60
W, GAME_H, BAND = 1440, 990, 130
H = GAME_H + BAND

ART = HERE / "img/koga-1-v2a.png"
R = {p.stem: p for p in (HERE / "rec").glob("*.mp4")}

# 声の文（ファイル, 頭, 終わり）。区切りは音量の谷から（koe_yomi.py の「谷」）。文の途中では切らない
V = {
    "A": ("m1_v2", 0.00, 3.72), "B": ("m1_v2", 3.88, 6.45), "C": ("m1_v2", 6.55, 8.45), "D": ("m1_v2", 8.58, 10.18), "E": ("m1_v2", 10.20, 12.45),
    "F": ("m2_v2", 0.08, 1.75), "G": ("m2_v2", 1.80, 4.62), "H": ("m2_v2", 4.66, 7.36), "I": ("m2_v2", 7.40, 10.12), "J": ("m2_v2", 10.14, 11.78), "K": ("m2_v2", 11.78, 13.00),
    "L": ("m3_v2", 0.08, 1.50), "M": ("m3_v2", 1.50, 3.34), "N": ("m3_v2", 3.34, 4.80), "O": ("m3_v2", 4.82, 7.80), "P": ("m3_v2", 7.82, 10.36), "Q": ("m3_v2", 10.38, 11.70),
}
# 録画は 1360x768。人物はほぼ真ん中（x 680）
F0 = (1116, 768, 122, 0)
# 場面。dur は秒、voice は [(V の記号, 場面の頭からの秒)]、cap は字幕、tag は字幕の左の札、han は画面に押す判。src は (ファイル, 頭の秒)。crop は元の画の (幅, 高さ, x, y)。speed は早送り（1 より小さいとスロー）。録画の音は使わない
SCENES = [
    dict(name="atama_a", dur=0.90, src=(R["n1_ougi"], 2.16), speed=0.55, crop=F0, voice=[("A", 0.1)], cap="甲賀編の操作キャラに……"),
    dict(name="atama_b", dur=0.82, src=(R["s10_kaku"], 4.33), speed=0.7, crop=F0, voice=[], cap="甲賀編の操作キャラに……"),
    dict(name="futari", dur=2.20, split=[(R["n6_kao"], 0.2, (400, 550, 500, 100)), (R["s6_kao"], 0.2, (400, 550, 545, 100))], voice=[], cap="<b>新しい仲間が、ふたり！</b>"),
    dict(name="nemu", dur=1.65, src=(R["n6_kao"], 1.95), crop=(800, 550, 290, 100), voice=[("B", 0.05)], cap="1人目は、絵筆で戦う<b>ネム</b>！"),
    dict(name="fude", dur=1.00, src=(R["n2_kaku"], 0.42), speed=0.68, crop=(700, 481, 340, 287), voice=[], cap="1人目は、絵筆で戦う<b>ネム</b>！"),
    dict(name="tobi", dur=1.60, src=(R["n1_cha"], 1.05), speed=0.62, crop=F0, voice=[("C", 0.05)], tag="ネム", cap="描いた絵が、<b>飛び出してくる！</b>"),
    dict(name="tora", dur=1.00, src=(R["n1_cha"], 14.06), speed=0.36, crop=(800, 550, 290, 216), voice=[("D", 0.42)], tag="ネム", cap="虎に……"),
    dict(name="botan", dur=1.10, src=(R["n1_cha"], 6.92), speed=0.5, crop=F0, voice=[], tag="ネム", cap="虎に、牡丹に……"),
    dict(name="houou_a", dur=0.95, src=(R["n1_ougi"], 1.10), crop=F0, voice=[("E", 0.05)], tag="ネムの奥義", cap="奥義は……"),
    dict(name="houou_b", dur=1.55, src=(R["n1_ougi"], 2.12), speed=0.46, crop=F0, voice=[], tag="ネムの奥義", cap="<b>鳳凰だーっ！</b>"),
    dict(name="shaoran", dur=1.75, src=(R["s6_kao"], 2.3), crop=(800, 550, 330, 100), voice=[("F", 0.03)], cap="2人目は、<b>シャオラン</b>！"),
    dict(name="kakutou", dur=2.90, src=(R["s10_kaku"], 0.45), speed=0.85, crop=F0, voice=[("G", 0.03)], tag="シャオラン", cap="素手の<b>格闘</b>が、とにかくすごい！"),
    dict(name="keri_a", dur=1.02, src=(R["s3_suburi"], 0.76), speed=0.33, crop=(800, 550, 300, 110), voice=[("H", 0.02)], tag="シャオラン", cap="<b>回し蹴り</b>からの……"),
    dict(name="keri_b", dur=1.72, src=(R["s3_suburi"], 1.09), speed=0.3, crop=(800, 550, 300, 110), voice=[], tag="シャオラン", cap="<b>後ろ回し蹴り！</b>"),
    dict(name="riri", dur=1.55, src=(R["s1_hashiri"], 0.75), crop=(900, 619, 230, 149), voice=[("I", 0.02)], cap="そして、相棒の<b>リーリー</b>"),
    dict(name="riri_b", dur=1.23, src=(R["s4_yoko"], 0.98), speed=0.8, crop=(720, 495, 190, 175), voice=[], cap="そして、相棒の<b>リーリー</b>"),
    dict(name="choko", dur=1.68, src=(R["s4_yoko"], 1.96), speed=0.7, crop=(550, 378, 385, 235), voice=[("J", 0.02)], tag="リーリー", cap="ちょこちょこ、ついてくる……"),
    dict(name="kawaii", dur=1.45, src=(R["s4_yoko"], 3.05), speed=0.7, crop=(480, 330, 500, 270), voice=[("K", 0.0)], tag="リーリー", cap="<b>かわいい！</b>"),
    dict(name="omottara", dur=1.46, src=(R["s10_ougi"], 0.30), speed=0.6, crop=F0, voice=[("L", 0.02)], tag="シャオランの奥義", cap="と、思ったら……"),
    dict(name="kyodai", dur=1.86, src=(R["s10_ougi"], 1.17), speed=0.6, crop=F0, voice=[("M", 0.0)], tag="シャオランの奥義", cap="奥義で、<b>巨大化</b>して……"),
    dict(name="don", dur=1.52, src=(R["s10_ougi"], 2.28), speed=0.4, crop=F0, voice=[("N", 0.10)], tag="シャオランの奥義", cap="<b>どーーん！！</b>"),
    dict(name="yoko", dur=3.05, src=(R["s8_ougiyoko"], 1.28), speed=0.5, crop=(900, 619, 230, 110), voice=[("O", 0.02)], tag="横から見ると", cap="<b>ダイナミックすぎる！</b>"),
    dict(name="kaihatsu", dur=2.60, src=(R["s1_cha"], 3.30), crop=F0, voice=[("P", 0.03)], cap="甲賀編は、まだまだ開発中！", han="開発中"),
    dict(name="kitai", dur=1.75, still=ART, voice=[("Q", 0.05)], cap="甲賀編、<b>乞うご期待！</b>"),
    dict(name="end", dur=2.60, end=True, voice=[], cap="<b>伊賀編</b>はRobloxで公開中！<i>／</i>甲賀編は開発中"),
]

CSS = f"""
html,body{{margin:0;background:transparent}}
.c{{position:relative;width:{W}px;height:{H}px}}
.band{{position:absolute;left:0;top:{GAME_H}px;width:{W}px;height:{BAND}px;background:#0f1013;
  display:flex;align-items:center;justify-content:center}}
.cap{{font-family:'Hiragino Sans','Hiragino Kaku Gothic ProN',sans-serif;font-weight:800;font-size:54px;
  color:#fff;letter-spacing:0.01em;white-space:nowrap;display:flex;align-items:center;gap:26px}}
.cap b{{color:#ff4d4d;font-weight:900}}
.cap i{{font-style:normal;color:#5b5f69;font-size:.7em;margin:0 22px;vertical-align:.12em}}
.on{{color:#fff;background:#c8301f;padding:4px 22px;border-radius:8px}}
.off{{color:#7d818c}}
.tag{{font-size:36px;font-weight:800;background:#8a8d96;color:#111;padding:6px 20px;border-radius:10px;line-height:1.2}}
.han{{position:absolute;left:30%;top:270px;transform:translate(-50%,-50%) rotate(-7deg);font-family:'Hiragino Mincho ProN',serif;
  font-weight:600;font-size:150px;letter-spacing:.12em;padding:26px 34px 26px 52px;color:#fff;background:rgba(190,38,24,.93);
  border:8px solid #fff;outline:8px solid rgba(190,38,24,.93);box-shadow:0 14px 50px rgba(0,0,0,.55);white-space:nowrap}}
"""


def run(args, **k):
    subprocess.run(args, check=True, **k)


def render_caption(c, path):
    tag = f'<span class="tag">{c["tag"]}</span>' if c.get("tag") else ""
    han = f'<div class="han">{c["han"]}</div>' if c.get("han") else ""
    html = f"""<html><head><meta charset="utf-8"><style>{CSS}</style></head><body><div class="c">{han}
<div class="band"><div class="cap" id="cap">{tag}<span id="t">{c["cap"]}</span></div></div></div>
<script>const t=document.getElementById('t');const cap=document.getElementById('cap');let fs=54;
while(cap.getBoundingClientRect().width>{W - 70}&&fs>30){{fs-=2;t.style.fontSize=fs+'px';}}</script></body></html>"""
    hp = path.with_suffix(".html")
    hp.write_text(html, encoding="utf-8")
    prof = path.with_suffix(".prof")
    run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1", f"--user-data-dir={prof}",
         "--default-background-color=00000000", f"--window-size={W},{H}", f"--screenshot={path}", f"file://{hp}"], stderr=subprocess.DEVNULL)


ENC = ["-an", "-c:v", "libx264", "-crf", "12", "-preset", "medium", "-pix_fmt", "yuv420p", "-r", str(FPS),
       "-color_range", "tv", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709"]


def cut_src(c, path):
    f, ss = c["src"]
    n = c["frames"]
    sp = c.get("speed", 1)
    head = f"setpts=(PTS-STARTPTS)/{sp},fps={FPS}"
    if c.get("crop"):
        cw, ch, x, y = c["crop"]
        body = f"[0:v]{head},crop={cw}:{ch}:{x}:{y},scale={W}:{GAME_H}:flags=lanczos,setsar=1"
    elif c.get("zentai"):
        body = f"[0:v]{head},crop=ih*{W}/{GAME_H}:ih,scale={W}:{GAME_H}:flags=lanczos,setsar=1"  # 札の無い画は中央を切って画面いっぱいに
    else:
        # 選択画面は端まで大事なので切らず、上下を同じ画のぼかしで埋める
        z = f",zoompan=z='1+{c['yoru']}*on/{n}':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s={W}x{GAME_H}:fps={FPS}" if c.get("yoru") else ""
        body = (f"[0:v]{head},setsar=1,split[a][b];[b]scale=-2:{GAME_H},crop={W}:{GAME_H},gblur=sigma=26,eq=brightness=-0.14[bg];"
                f"[a]scale={W}:-2:flags=lanczos[fg];[bg][fg]overlay=0:(H-h)/2{z},setsar=1")
    if c.get("flash"):
        body += ",fade=t=in:st=0:d=0.28:color=white"
    run(["ffmpeg", "-v", "error", "-y", "-ss", f"{ss:.3f}", "-t", f"{c['dur'] * sp + 0.5:.3f}", "-i", str(f),
         "-filter_complex", body + ",tpad=stop_mode=clone:stop_duration=1[v]", "-map", "[v]", "-frames:v", str(n)] + ENC + [str(path)])


def cut_split(c, path):
    """2 人を左右に並べる"""
    n = c["frames"]
    vin, fc = [], []
    for i, (f, ss, (cw, ch, x, y)) in enumerate(c["split"]):
        vin += ["-ss", f"{ss:.3f}", "-t", f"{c['dur'] + 0.5:.3f}", "-i", str(f)]
        fc.append(f"[{i}:v]setpts=PTS-STARTPTS,fps={FPS},crop={cw}:{ch}:{x}:{y},scale={W // 2}:{GAME_H}:flags=lanczos,setsar=1,tpad=stop_mode=clone:stop_duration=2[p{i}]")
    fc.append(f"[p0][p1]hstack,drawbox=x={W // 2 - 4}:y=0:w=8:h={GAME_H}:color=white:t=fill[v]")
    run(["ffmpeg", "-v", "error", "-y"] + vin + ["-filter_complex", ";".join(fc), "-map", "[v]", "-frames:v", str(n)] + ENC + [str(path)])


def cut_still(c, path):
    n = c["frames"]
    z = f"1.015-0.015*on/{n}" if c["name"] == "title" else f"1+0.015*on/{n}"
    vf = (f"scale={W * 2}:{GAME_H * 2}:force_original_aspect_ratio=increase:flags=lanczos,crop={W * 2}:{GAME_H * 2}:(iw-ow)/2+55:0,"
          f"zoompan=z='{z}':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d={n}:s={W}x{GAME_H}:fps={FPS},setsar=1,"
          f"scale=out_range=tv,format=yuv420p")
    run(["ffmpeg", "-v", "error", "-y", "-loop", "1", "-framerate", "1", "-t", "1", "-i", str(c["still"]), "-vf", vf, "-frames:v", str(n)] + ENC + [str(path)])


def cut_end(c, path):
    n = c["frames"]
    fc = (f"[0:v]scale=-2:{GAME_H},crop={W}:{GAME_H},setsar=1,eq=brightness=-0.08[bg];"
          f"[1:v]scale=1080:-1[lg];[bg][lg]overlay=(W-w)/2:(H-h)/2-30,"
          f"zoompan=z='1+0.04*on/{n}':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d={n}:s={W}x{GAME_H}:fps={FPS},"
          f"fade=t=in:st=0:d=0.25,scale=out_range=tv,format=yuv420p[v]")
    run(["ffmpeg", "-v", "error", "-y", "-loop", "1", "-framerate", "1", "-t", "1", "-i", str(END_BG),
         "-loop", "1", "-framerate", "1", "-t", "1", "-i", str(LOGO),
         "-filter_complex", fc, "-map", "[v]", "-frames:v", str(n)] + ENC + [str(path)])


# 切り直す場面の名前（カンマ区切り。all ですべて）。無ければ既にある切り出しを使う
REDO = set(os.environ.get("REDO", "").split(","))


def work(kc):
    k, c = kc
    p = CUTS / f"clip{k:02d}_{c['name']}.mp4"
    if not p.exists() or c["name"] in REDO:
        (cut_end if c.get("end") else cut_split if c.get("split") else cut_still if c.get("still") else cut_src)(c, p)
    png = CUTS / f"cap{k:02d}_{c['name']}.png"
    render_caption(c, png)
    return p, png


def main():
    if "all" in REDO:
        REDO.update(c["name"] for c in SCENES)
    CUTS.mkdir(parents=True, exist_ok=True)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    t = 0
    for c in SCENES:
        c["frames"] = round(c["dur"] * FPS)
        c["T"] = t / FPS
        t += c["frames"]
    total = t / FPS
    voice, prev = [], (0, "")
    for c in SCENES:
        for key, off in c["voice"]:
            f, a, b = V[key]
            at = c["T"] + off
            print(f"  {key} {at:6.2f}-{at + b - a:6.2f}  間 {at - prev[0]:+.2f}")
            prev = (at + b - a, key)
            voice.append(dict(key=key, file=f, a=a, b=b, at=at))
        print(f"{c['name']:8s} {c['T']:6.2f} +{c['dur']:.2f}")
    print(f"total {total:.2f}s")
    (WORK / "timeline.json").write_text(json.dumps(dict(total=total, scenes=[dict(name=c["name"], T=c["T"], dur=c["dur"], cap=c["cap"]) for c in SCENES],
                                                        voice=voice), ensure_ascii=False, indent=1))
    with ThreadPoolExecutor(4) as ex:
        done = list(ex.map(work, enumerate(SCENES)))
    (CUTS / "clips.txt").write_text("".join(f"file '{p}'\n" for p, _ in done))
    (CUTS / "overlay.txt").write_text("".join(f"file '{g}'\nduration {c['frames'] / FPS:.6f}\n" for (_, g), c in zip(done, SCENES)) + f"file '{done[-1][1]}'\n")

    def track(items, path):
        vin, fc = [], []
        for i, (f, a, b, at, gain) in enumerate(items):
            vin += ["-i", str(f)]
            ms = round(at * 1000)
            fc.append(f"[{i}:a]atrim={a:.3f}:{b:.3f},asetpts=PTS-STARTPTS,aresample={SR},aformat=channel_layouts=stereo,volume={gain}dB,"
                      f"afade=t=in:d=0.02,afade=t=out:st={b - a - 0.05:.3f}:d=0.05,adelay={ms}|{ms}[s{i}]")
        run(["ffmpeg", "-v", "error", "-y"] + vin + ["-filter_complex", ";".join(fc) + ";" + "".join(f"[s{i}]" for i in range(len(items)))
             + f"amix=inputs={len(items)}:normalize=0:duration=longest,apad=whole_dur={total:.4f}[o]", "-map", "[o]", "-t", f"{total:.4f}", "-ar", str(SR), "-ac", "2", str(path)])

    track([(VOICE / f"{v['file']}.wav", v["a"], v["b"], v["at"], 0) for v in voice], WORK / "voice_track.wav")
    mix = WORK / "mix.wav"
    run(["ffmpeg", "-v", "error", "-y", "-i", str(WORK / "voice_track.wav"), "-i", BGM, "-filter_complex",
         f"[1:a]atrim=0:{total:.4f},asetpts=PTS-STARTPTS,aresample={SR},volume=0.22,afade=t=out:st={total - 1.6:.4f}:d=1.5[bg];"
         f"[0:a]asplit=2[vo1][vo2];[bg][vo2]sidechaincompress=threshold=0.03:ratio=4:attack=20:release=300[bgd];"
         f"[bgd][vo1]amix=inputs=2:normalize=0:duration=first,"
         f"loudnorm=I=-14:TP=-1.5:LRA=11,alimiter=limit=0.84:attack=2:release=60:level=false,aresample={SR}[a]",
         "-map", "[a]", "-t", f"{total:.4f}", str(mix)])
    fc = (f"[0:v]setpts=PTS-STARTPTS,pad={W}:{H}:0:0:color=#0f1013[g];[1:v]fps={FPS},format=rgba,setpts=PTS-STARTPTS[o];"
          f"[g][o]overlay=0:0:eof_action=repeat:shortest=0,format=yuv420p[v]")
    run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", str(CUTS / "clips.txt"),
         "-f", "concat", "-safe", "0", "-i", str(CUTS / "overlay.txt"), "-i", str(mix), "-filter_complex", fc,
         "-map", "[v]", "-map", "2:a", "-t", f"{total:.4f}", "-r", str(FPS), "-c:v", "libx264", "-crf", "17", "-preset", "medium", "-profile:v", "high",
         "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-c:a", "aac_at", "-b:a", "192k", str(OUT)])
    print("wrote", OUT)


if __name__ == "__main__":
    main()
