"""敵将に型を出させて実画面で録り、コマの並びの画・動画・骨の位置の記録を残す（Skill の ugoki-motion）。

使い方:
  python3 rokuga.py --studio <studio の id> --stage Iga4 --tag t1 KariSeori:SeoriUchi KariNagisa:NagisaUchi
  python3 rokuga.py ... --camera futsu ...      普段のカメラ（プレイヤーの後ろ）から録る。省くと横から

- Mac の手元の道具 ~/musou-work/qa/bot.py（StudioMCP へ直接つなぐ）と ~/musou-work/qa/r-1214m/ の common.py を使う
- 始める前に Edit を確かめ、Edit でなければ何もせずに止まる。終わったら自分のテストプレイを止める
- 1 段目の型だけを渡す（続きの型はそのまま続いて出る）。人物は CharacterId:型 ID。出ていない人物は SusumeDankai で段を進めて待つ
- 書き出し（~/musou-work/qa/r-1214m/）: <tag>_<人物>.mp4（元の録画）、shots/<tag>_<人物>.jpg（コマの並び）、logs/tr-<tag>-<人物>.txt
- 終わりに、段の継ぎ目の前後のコマの差（頭の高さ・手・足）を出す
- Studio が背面だと録画は 1 秒に約 15 コマ。滑らかさと足の滑りの合計はこれで判断しない（滑りは hito_shindan.py で見る）
"""

import argparse
import math
import os
import shutil
import subprocess
import sys

QA = os.path.expanduser("~/musou-work/qa/r-1214m")
P = argparse.ArgumentParser()
P.add_argument("--studio", required=True)
P.add_argument("--stage", required=True)
P.add_argument("--tag", required=True)
P.add_argument("--camera", choices=("yoko", "futsu"), default="yoko")
P.add_argument("--kazu", type=int, default=2, help="1 人に型を出させる回数")
P.add_argument("--byo", type=float, default=3.8, help="1 回に待つ秒（3 段が終わるまで）")
P.add_argument("--matsu", type=float, default=8, help="録る前に待つ秒（鉄砲隊の煙などが引くまで）")
P.add_argument("--zurasu", action="append", default=[], help="立つ所をずらす（CharacterId:x,y,z。壁ぎわでカメラが埋まる将）")
P.add_argument("--kara", type=int, default=0, help="並べる最初のコマ（型の始まりから）")
P.add_argument("--tobi", type=int, default=1, help="何コマおきに並べるか")
P.add_argument("--junbi", default="", help="出撃の後に送る窓口の命令（; 区切り。例: SetKyotenGun OteKuruwa Mikatagun）")
P.add_argument("--hiki", type=float, default=12, help="普段のカメラの、プレイヤーからの距離")
P.add_argument("--zentai", action="store_true", help="切り抜かずに画面全体を並べる（乱舞・大技）")
P.add_argument("--aite", default="", help="UseKata の相手の名前（省くとプレイヤー。味方軍の将は - で一番近い敵の下忍。近くに敵がいないと出せない）")
P.add_argument("--hanasu", action="store_true", help="型を出した直後にプレイヤーを 60 スタッド離す（続きの段が出ない時に、構えへ戻る姿を見る）")
P.add_argument("hito", nargs="+")
A_ = P.parse_args()
HITO = [h.split(":") for h in A_.hito]
if any(len(h) != 2 for h in HITO):
    P.error("人物は CharacterId:型 ID で渡す")
ZURASU = dict(z.split(":", 1) for z in A_.zurasu)
open(os.path.join(QA, "id"), "w").write(A_.studio)
sys.argv = ["x"]
exec(open(os.path.join(QA, "common.py")).read())

YOKO = """cam.CFrame=CFrame.lookAt(_G.qaP+_G.qaYoko*9+_G.qaMae*1.6+Vector3.new(0,1.2,0),_G.qaP+_G.qaMae*1.6+Vector3.new(0,-0.2,0)) cam.FieldOfView=50"""
FUTSU = """local h=game.Players.LocalPlayer.Character.PrimaryPart.Position local w=(_G.qaMae+_G.qaYoko*0.3).Unit cam.CFrame=CFrame.lookAt(h+w*@H@+Vector3.new(0,@H@/2,0),h+Vector3.new(0,1.5,0)) cam.FieldOfView=70"""
# カメラを固定し、下忍を自分の画面でだけ隠し、左上に動きの名前と秒を出し、骨の位置を毎コマ書く
CAM = r"""
local RS=game:GetService("RunService") local cam=workspace.CurrentCamera
local pg=game.Players.LocalPlayer.PlayerGui
local g=pg:FindFirstChild("qaG") or Instance.new("ScreenGui") g.Name="qaG" g.DisplayOrder=9999 g.IgnoreGuiInset=true g.Parent=pg
local l=g:FindFirstChild("L") or Instance.new("TextLabel") l.Name="L" l.Size=UDim2.fromOffset(330,30) l.Position=UDim2.fromOffset(4,4) l.BackgroundColor3=Color3.new(0,0,0) l.TextColor3=Color3.new(1,1,0) l.TextSize=22 l.Font=Enum.Font.Code l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=g
for _,x in pg:GetChildren() do if x:IsA("ScreenGui") and x~=g then x.Enabled=false end end
_G.qaTr={}
local m for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")==_G.qaCid then m=k end end
local B={} for _,b in m:GetDescendants() do if b:IsA("Bone") then B[b.Name]=b end end
local n=0
pcall(function() RS:UnbindFromRenderStep("qaCam") end)
RS:BindToRenderStep("qaCam",Enum.RenderPriority.Last.Value+5,function()
 n+=1
 if n%20==1 then for _,k in workspace:GetDescendants() do if k:IsA("Model") and string.sub(k.Name,1,5)=="Genin" and k:FindFirstChildOfClass("Humanoid") then for _,p in k:GetDescendants() do if p:IsA("BasePart") then p.LocalTransparencyModifier=1 end end end end end
 if _G.qaP then @CAMERA@ end
 local at,mei=m:GetAttribute("UgokiAt"),m:GetAttribute("UgokiMei") local t=at and workspace:GetServerTimeNow()-at
 l.Text=t and string.format("%s %.2f",mei,t*(m:GetAttribute("KataHayasa") or 1)) or "-"
end)
if _G.qaCon then _G.qaCon:Disconnect() end
_G.qaCon=RS.PreRender:Connect(function()
 local at=m:GetAttribute("UgokiAt") if not at or not _G.qaP or not m.PrimaryPart then return end
 local t=(workspace:GetServerTimeNow()-at)*(m:GetAttribute("KataHayasa") or 1)
 local function f(p) local d=p-_G.qaP return string.format("%.2f,%.2f",d:Dot(_G.qaMae),d.Y) end
 local function bp(x) return f(B[x].TransformedWorldCFrame.Position) end
 table.insert(_G.qaTr,string.format("%.2f %s %.3f %s %s %s %s %s",at,m:GetAttribute("UgokiMei"),t,f(m.PrimaryPart.Position),bp("LeftToeBase"),bp("RightToeBase"),bp("RightHand"),bp("Head")))
end)
return "ok" """.replace("@CAMERA@", YOKO if A_.camera == "yoko" else FUTSU.replace("@H@", str(A_.hiki)))
# 将を始めの場所へ戻し、プレイヤーを正面 7 スタッドに錨で置く
OKU = """local m for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")=="%s" then m=k end end
local c=game.Players.%s.Character _G.qaHome=_G.qaHome or m:GetPivot().Position+Vector3.new(%s) local p=_G.qaHome
c.HumanoidRootPart.Anchored=true c:PivotTo(CFrame.lookAt(p+Vector3.new(0,0,7),p)) m:PivotTo(CFrame.lookAt(p,p+Vector3.new(0,0,1)))
return string.format("%%.2f,%%.2f,%%.2f",p.X,p.Y,p.Z)"""
IKARI = 'for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")=="%s" then k.PrimaryPart.Anchored=%s end end return 1'
ARU = 'for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")=="%s" then return "yes" end end return "no"'


def rokuga(hajimeru):
    return _txt(M.tool("video_capture", {"studio_id": ID, "datamodel_type": "Client", "is_start": hajimeru}))


def toru(cid, kata):
    for _ in range(9):
        d("WarpToJonin", NAME, cid)
        time.sleep(2)
        if slua(ARU % cid) == "yes":
            break
        kaeri = A(d("SusumeDankai"), 60)
        W(cid, "まだ出ていない。段を進める", kaeri)
        if "NoDankai" in str(kaeri):
            # 進める段がもう無いので、待っても出ない
            W("飛ばす", cid)
            return False
        time.sleep(2)
        d("SkipEventScene", NAME)
    else:
        W("飛ばす", cid)
        return False
    d("SetJoninAI", False)
    time.sleep(A_.matsu)
    slua("_G.qaHome=nil return 1")
    clua('_G.qaP=nil _G.qaCid="%s" return 1' % cid)
    W(cid, clua(CAM))
    time.sleep(1)
    for i in range(A_.kazu):
        p = slua(OKU % (cid, NAME, ZURASU.get(cid, "0,0,0")))
        if i == 0:
            clua("_G.qaP=Vector3.new(%s) _G.qaMae=Vector3.new(0,0,1) _G.qaYoko=Vector3.new(-1,0,0) return 1" % p)
            time.sleep(1.2)
            rokuga(True)
        # 歩き回る将は、技を出す直前まで錨で止めておく
        slua(IKARI % (cid, "true"))
        time.sleep(0.8)
        slua(IKARI % (cid, "false"))
        W("型", A(d("UseKata", cid, kata, A_.aite or NAME), 90))
        if A_.hanasu:
            slua('local c=game.Players.%s.Character c:PivotTo(c:GetPivot()+Vector3.new(0,0,60)) return 1' % NAME)
        time.sleep(A_.byo)
    shutil.copy(json.loads(rokuga(False))["artifacts"]["video"], f"{QA}/{A_.tag}_{cid}.mp4")
    open(f"{QA}/logs/tr-{A_.tag}-{cid}.txt", "w").write(clua('return table.concat(_G.qaTr,"\\n")'))
    slua("game.Players.%s.Character.HumanoidRootPart.Anchored=false return 1" % NAME)
    return True


def naraberu(cid):
    """録画をコマに分け、型の始まり（左上の字が出た所）からのコマを並べる"""
    v, out = f"{QA}/{A_.tag}_{cid}.mp4", f"{QA}/fr_{A_.tag}_{cid}"
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(out)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", v, "-fps_mode", "passthrough", f"{out}/%04d.png"], check=True)
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", v, "-vf", "crop=200:22:40:4,scale=1:1", "-fps_mode", "passthrough", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout
    ji = [raw[i] + raw[i + 1] for i in range(0, len(raw), 3)]
    sakai = max(ji) * 0.35
    hajime = [i for i in range(1, len(ji)) if ji[i] > sakai >= ji[i - 1]] or [0]
    # 歩き回る将は 1 回目が遠いことがあるので、最後の回を並べる
    s = hajime[min(A_.kazu, len(hajime)) - 1]
    koma = [f"{out}/{i:04d}.png" for i in range(s + 1 + A_.kara, s + 1 + A_.kara + 40 * A_.tobi, A_.tobi) if os.path.exists(f"{out}/{i:04d}.png")]
    kiri = "700x560+230+80" if A_.camera == "yoko" else "640x520+170+60"
    jpg = f"{QA}/shots/{A_.tag}_{cid}.jpg"
    katachi = ["-resize", "480x", "-tile", "4x"] if A_.zentai else ["-crop", kiri, "+repage", "-resize", "280x", "-tile", "10x"]
    subprocess.run(["magick", "montage", *koma, *katachi, "-geometry", "+1+1", jpg], check=True)
    return jpg


def kurabe(cid):
    """継ぎ目の前後のコマの差"""
    rows = []
    for line in open(f"{QA}/logs/tr-{A_.tag}-{cid}.txt"):
        a = line.split()
        if len(a) == 8:
            rows.append((a[0], a[1], float(a[2]), [tuple(map(float, p.split(","))) for p in a[3:]]))
    for p, q in zip(rows, rows[1:]):
        # 2.2 秒より離れていれば別の回
        if p[0] != q[0] and float(q[0]) - float(p[0]) < 2.2:
            _, hidari, migi, te, atama = ((b[0] - a[0], b[1] - a[1]) for a, b in zip(p[3], q[3]))
            print(f"  継ぎ目 {p[1]} → {q[1]}: 頭の高さの差 {abs(atama[1]):.2f} 手 {math.hypot(*te):.2f} 足 {abs(hidari[0]):.2f}・{abs(migi[0]):.2f}")


totta = []
start_play()
try:
    W("出撃", A(d("Shutsugeki", NAME, A_.stage)))
    time.sleep(5)
    d("SkipEventScene", NAME)
    heal_loop()
    d("SetEnemyAI", False)
    for meirei in filter(None, A_.junbi.split(";")):
        d(*meirei.split())
    for cid, kata in HITO:
        if toru(cid, kata):
            totta.append(cid)
    W("エラー", ERR())
finally:
    slua("_G.qaHeal=false return 1")
    stop_play()
    W(state()[:60].replace("\n", " "))
for cid in totta:
    print(cid, naraberu(cid))
    kurabe(cid)
