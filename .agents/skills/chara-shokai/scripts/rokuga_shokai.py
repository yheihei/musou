"""敵将・上忍のキャラ紹介動画の素材を Studio の実画面で録る（Skill の chara-shokai）。

python3 -B rokuga_shokai.py --studio <id> --stage Iga3 --cid KariUka --out ~/Movies/Musou/x_post_uka/work \
    --tsujo UkaFudaUchi --charge UkaHomuraOgi --ranbu UkaKyubi [--tag u1] [--shots intro,tsujo,charge,ranbu,hashiru]

- 手元の道具 ~/musou-work/qa/bot.py（StudioMCP へ直接つなぐ）と ~/musou-work/qa/r-1219u/common.py を使う
- 書き出し: <out>/<tag>_intro.mp4・<tag>_kao.mp4・<tag>_<型>.mp4・<tag>_hashiru.mp4 と、それぞれの _ft.json（コマの時刻）。
  段の時刻の記録は ~/musou-work/qa/r-1219u/logs/<tag>_<型>_dan.txt

- 始める前に Edit を確かめ、自分のテストプレイを始めて、終わりに止める（common.py の start_play）
- 伊賀3 に出撃 → 体力を戻し続ける → 下忍の AI を止める → 宇迦の前へ飛ぶ → 宇迦の AI を止める
- 宇迦を始めの場所に北（+z）向きで置き、プレイヤーを正面 7 に錨で置いて、UseKata で型を出させる
- カメラは自分の画面だけで固定する。画面の UI・名札は消し、下忍は自分の画面でだけ隠す。左上に型の名前と秒を出す（切り出しの目印。編集で消す）
"""
import argparse, os, sys, shutil, json, time
P_ = argparse.ArgumentParser()
P_.add_argument("--studio", required=True)
P_.add_argument("--stage", required=True)
P_.add_argument("--cid", required=True, help="人物の CharacterId（例 KariUka）")
P_.add_argument("--out", required=True, help="録画を置くフォルダ")
P_.add_argument("--tsujo", default="", help="通常 1 段目の型 ID（続きの段はそのまま続いて出る）")
P_.add_argument("--charge", default="", help="チャージの型 ID")
P_.add_argument("--ranbu", default="", help="奥義（乱舞）の型 ID")
P_.add_argument("--tag", default="u1")
P_.add_argument("--shots", default="intro,tsujo,charge,ranbu,hashiru")
P_.add_argument("--byo-tsujo", type=float, default=4.2, help="通常の 1 回に待つ秒（段が多い人物は延ばす）")
P_.add_argument("--byo-charge", type=float, default=4.2)
P_.add_argument("--byo-ranbu", type=float, default=6.8)
P_.add_argument("--player", action="store_true", help="操作キャラ（SelectCharacter で選び、模擬キーで攻撃する）")
P_.add_argument("--hold-tsujo", type=float, default=4.5, help="操作キャラ: 通常攻撃 Z を押し続ける秒（6 段が終わるまで）")
P_.add_argument("--hold-charge", type=float, default=1.0, help="操作キャラ: チャージの前に Z を押し続ける秒（段の数で C2〜C6 が変わる）")
P_.add_argument("--byo-ougi", type=float, default=6.0, help="操作キャラ: 奥義 Q の後に待つ秒")
P_.add_argument("--aite", default="", help="UseKata の相手（省くとプレイヤー。味方の将は - で一番近い敵の下忍。近くに敵の下忍が要る）")
P_.add_argument("--junbi", default="", help="出撃の後に送る窓口の命令（; 区切り。後の段で出る将など）")
A_ = P_.parse_args()
TAG, SHOTS, CID = A_.tag, A_.shots.split(","), A_.cid
OUTD = os.path.expanduser(A_.out)
os.makedirs(OUTD, exist_ok=True)
QA = os.path.expanduser("~/musou-work/qa/r-1219u")
open(os.path.join(QA, "id"), "w").write(A_.studio)
sys.argv = ["x"]
exec(open(os.path.join(QA, "common.py")).read())

CAM = r'''
local RS=game:GetService("RunService") local cam=workspace.CurrentCamera
local lp=game.Players.LocalPlayer local pg=lp.PlayerGui
local g=pg:FindFirstChild("qaG") or Instance.new("ScreenGui") g.Name="qaG" g.DisplayOrder=9999 g.IgnoreGuiInset=true g.Parent=pg
local l=g:FindFirstChild("L") or Instance.new("TextLabel") l.Name="L" l.Size=UDim2.fromOffset(330,30) l.Position=UDim2.fromOffset(4,4) l.BackgroundColor3=Color3.new(0,0,0) l.TextColor3=Color3.new(1,1,0) l.TextSize=22 l.Font=Enum.Font.Code l.TextXAlignment=Enum.TextXAlignment.Left l.Parent=g
for _,x in pg:GetChildren() do if x:IsA("ScreenGui") and x~=g then x.Enabled=false end end
local m if _G.qaPlayer then m=lp.Character else for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")=="@CID@" then m=k end end end
_G.qaM=m
local n=0
pcall(function() RS:UnbindFromRenderStep("qaCam") end)
RS:BindToRenderStep("qaCam",Enum.RenderPriority.Last.Value+5,function(dt)
 n+=1
 if n%15==1 then
  for _,b in workspace:GetDescendants() do if b:IsA("BillboardGui") then b.Enabled=false end end
  for _,x in pg:GetDescendants() do if (x:IsA("ScreenGui") or x:IsA("BillboardGui") or x:IsA("SurfaceGui")) and x~=g and x.Enabled then x.Enabled=false end end
  for _,x in pg:GetDescendants() do if x:IsA("TextLabel") and string.find(x.Text,"\232\128\144\228\185\133",1,true) then local a=x for _=1,4 do if a.Parent and a.Parent:IsA("GuiObject") then a=a.Parent end end if a.Visible then a.Visible=false _G.qaPanel=a:GetFullName() end end end
  for _,fn in {"Enemies","KotaiPool","JoninKotai","Heiki"} do local f=workspace:FindFirstChild(fn) if f then for _,o in f:GetChildren() do if o~=m and not (_G.qaKeep or {})[o.Name] then for _,p in o:GetDescendants() do if p:IsA("BasePart") or p:IsA("Decal") then p.LocalTransparencyModifier=1 end end end end end end
  for _,k in workspace:GetDescendants() do if k:IsA("Humanoid") then local o=k.Parent if o~=m and o~=lp.Character and not (_G.qaKeep or {})[o.Name] then for _,p in o:GetDescendants() do if p:IsA("BasePart") or p:IsA("Decal") then p.LocalTransparencyModifier=1 end end end end end
  local hide=_G.qaHideMe and 1 or 0
  if lp.Character then for _,p in lp.Character:GetDescendants() do if p:IsA("BasePart") or p:IsA("Decal") then p.LocalTransparencyModifier=hide end end end
 end
 local q=_G.qa if not q or not m.PrimaryPart then return end
 if q.mode=="fix" then
  local P,f,s=q.P,q.mae,q.yoko
  cam.CFrame=CFrame.lookAt(P+f*q.f+s*q.s+Vector3.new(0,q.u,0),P+f*q.lf+Vector3.new(0,q.lu,0)) cam.FieldOfView=q.fov
 elseif q.mode=="orbit" then
  q.a=(q.a or q.a0)+dt*q.w
  local c=m.PrimaryPart.Position
  cam.CFrame=CFrame.lookAt(c+Vector3.new(math.sin(q.a)*q.r,q.u,math.cos(q.a)*q.r),c+Vector3.new(0,q.lu,0)) cam.FieldOfView=q.fov
 elseif q.mode=="fixp" then
  local c,f,s=m.PrimaryPart.Position,q.mae,q.yoko
  cam.CFrame=CFrame.lookAt(c+f*q.f+s*q.s+Vector3.new(0,q.u,0),c+f*q.lf+Vector3.new(0,q.lu,0)) cam.FieldOfView=q.fov
 elseif q.mode=="follow" then
  local c=m.PrimaryPart.Position
  cam.CFrame=CFrame.lookAt(c+q.off,c+Vector3.new(0,q.lu,0)) cam.FieldOfView=q.fov
 end
 local at,mei=m:GetAttribute("UgokiAt"),m:GetAttribute("UgokiMei") local t=at and workspace:GetServerTimeNow()-at
 l.Text=t and string.format("%s %.2f",tostring(mei),t*(m:GetAttribute("KataHayasa") or 1)) or "-"
end)
return "cam" '''

# 人物の段の記録（サーバー。UgokiMei の変わり目の時刻）
DANLOG = r'''
_G.qaDan={} local m for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")=="@CID@" then m=k end end
local t0=os.clock()
if _G.qaDanCon then _G.qaDanCon:Disconnect() end
_G.qaDanCon=m.AttributeChanged:Connect(function(k) if k=="UgokiMei" or k=="UgokiAt" then table.insert(_G.qaDan,string.format("%.3f %s=%s",os.clock()-t0,k,tostring(m:GetAttribute(k)))) end end)
return "danlog"'''

# 人物を始めの場所へ戻して北向きに錨で置き、プレイヤーを正面 dist に錨で置く。
# 錨と MoveTo で、その時の姿のまま固まる（紹介のカットでは使わない）
OKU = """local m for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")=="@CID@" then m=k end end
local c=game.Players.%s.Character _G.qaHome=_G.qaHome or m:GetPivot().Position local p=_G.qaHome
c.HumanoidRootPart.Anchored=true c:PivotTo(CFrame.lookAt(p+Vector3.new(0,0,%s),p)) local h=m:FindFirstChildOfClass("Humanoid") if h then h:MoveTo(p) end m.PrimaryPart.Anchored=true m:PivotTo(CFrame.lookAt(p,p+Vector3.new(0,0,1))) if h then h:MoveTo(p) end
return string.format("%%.2f,%%.2f,%%.2f",p.X,p.Y,p.Z)"""
IKARI = 'for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")=="@CID@" then k.PrimaryPart.Anchored=%s end end return 1'
KYORI = 'for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")=="@CID@" then return string.format("%%.2f",(k:GetPivot().Position-Vector3.new(%s)).Magnitude) end end return "99"'
ARU = 'for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")=="@CID@" then return "yes" end end return "no"'


CAM, DANLOG, OKU, IKARI, ARU, KYORI = (x.replace("@CID@", CID) for x in (CAM, DANLOG, OKU, IKARI, ARU, KYORI))


def vstart(): return _txt(M.tool("video_capture", {"studio_id": ID, "datamodel_type": "Client", "is_start": True}))[:60]


def vstop(name):
    t = _txt(M.tool("video_capture", {"studio_id": ID, "datamodel_type": "Client", "is_start": False}))
    j = json.loads(t)["artifacts"]
    shutil.copy(j["video"], OUTD + "/%s.mp4" % name)
    shutil.copy(j["frame_times"], OUTD + "/%s_ft.json" % name)
    pts = [x["pts"] for x in json.load(open(j["frame_times"]))]
    W("saved", name, len(pts), "fps=%.1f" % (len(pts) / max(0.01, (pts[-1] - pts[0]) / 90000)))


def cam(**k):
    parts = []
    for a, v in k.items():
        parts.append("%s=%s" % (a, ('"%s"' % v) if isinstance(v, str) and not v.startswith("Vector3") else v))
    return clua("_G.qa={%s} return 1" % ",".join(parts))


def kata(name, byo, kazu=2, dist=7, **camk):
    for i in range(kazu):
        for _ in range(5):
            p = slua(OKU % (NAME, dist)); time.sleep(0.7)
            dd = slua(KYORI % p)
            if float(dd or 99) < 1.5: break
            W("oku retry", dd)
        if i == 0:
            cam(mode="fix", P="Vector3.new(%s)" % p, mae="Vector3.new(0,0,1)", yoko="Vector3.new(-1,0,0)", **camk)
            time.sleep(1.0)
            W(slua(DANLOG))
            W("v", vstart())
            time.sleep(0.8)
        slua(IKARI % "true"); time.sleep(0.6); slua(IKARI % "false")
        W("kata", name, A(d("UseKata", CID, name, A_.aite or NAME), 90))
        time.sleep(byo)
    vstop("%s_%s" % (TAG, name))
    open(SP + "/logs/%s_%s_dan.txt" % (TAG, name), "w").write(slua('return table.concat(_G.qaDan or {},"\\n")'))


# 下忍を正面（北）の扇に並べ、プレイヤーの方を向かせる（金鬼の回の rec.py と同じ）
ARR = r"""
local p=Vector3.new(%s) local f=Vector3.new(0,0,-1) local r=Vector3.new(1,0,0)
local L={} for _,nm in {%s} do local m=workspace.Enemies:FindFirstChild(nm) if m then table.insert(L,m) end end
for i,m in L do local row=math.floor((i-1)/3) local col=(i-1)%%3
 local q=p+f*(6+row*3)+r*((col-1)*5+(row%%2)*1.5) local y=m:GetPivot().Position.Y
 q=Vector3.new(q.X,y,q.Z) m:PivotTo(CFrame.lookAt(q,Vector3.new(p.X,y,p.Z))) end
return "arr "..#L"""


def player_pos():
    return slua('local p=game.Players.%s.Character:GetPivot().Position return string.format("%%.2f,%%.2f,%%.2f",p.X,p.Y,p.Z)' % NAME)


def narabu(p):
    """周りの敵を倒し、北を向いて止まり、下忍を 8 人正面に出す"""
    d("SetEnemyAI", True)
    d("DefeatEnemies", NAME, "60"); time.sleep(1.5)
    slua('local c=game.Players.%s.Character c.HumanoidRootPart.Anchored=true local p=Vector3.new(%s) c:PivotTo(CFrame.lookAt(p,p+Vector3.new(0,0,-1))) return 1' % (NAME, p))
    import re as _re
    sp = d("SpawnEnemies", NAME, "21", "8"); time.sleep(2.5)
    names = _re.findall(r"Genin\d+", sp)
    d("SetEnemyAI", False); time.sleep(0.5)
    W("arr", slua(ARR % (p, ",".join('"%s"' % x for x in names))))
    clua('_G.qaKeep={' + ",".join('["%s"]=true' % x for x in names) + '} return 1')
    time.sleep(1.0)
    slua('game.Players.%s.Character.HumanoidRootPart.Anchored=false return 1' % NAME)


def player_run():
    W("stage", A(d("SelectStage", NAME, A_.stage), 120))
    W("sel", A(d("SelectCharacter", NAME, CID), 120))
    W("go", A(d("Shutsugeki", NAME, A_.stage), 120)); time.sleep(6)
    d("SkipEventScene", NAME); time.sleep(2); W(heal_loop())
    clua("_G.qaPlayer=true _G.qaHideMe=false return 1")
    time.sleep(3)
    p = player_pos(); W("pos", p)
    d("SetEnemyAI", True); d("DefeatEnemies", NAME, "60"); time.sleep(1.5); d("SetEnemyAI", False)
    slua('local c=game.Players.%s.Character c.HumanoidRootPart.Anchored=true local p=Vector3.new(%s) c:PivotTo(CFrame.lookAt(p,p+Vector3.new(0,0,-1))) return 1' % (NAME, p))
    W(clua(CAM))
    time.sleep(1)
    if "intro" in SHOTS:
        cam(mode="orbit", r=8, u=0.3, lu=-0.3, fov=50, a0=0.9 + 3.1416, w=-0.32)
        time.sleep(1.2)
        W("v", vstart()); time.sleep(7.5); vstop("%s_intro" % TAG)
        cam(mode="orbit", r=5.5, u=0.9, lu=0.6, fov=32, a0=0.35 + 3.1416, w=-0.12)
        time.sleep(0.8)
        W("v", vstart()); time.sleep(5.0); vstop("%s_kao" % TAG)
    slua('game.Players.%s.Character.HumanoidRootPart.Anchored=false return 1' % NAME)
    # 北（-z）へ攻めるのを、前斜め横から撮る
    fixp = dict(mode="fixp", mae="Vector3.new(0,0,-1)", yoko="Vector3.new(1,0,0)")
    if "tsujo" in SHOTS:
        narabu(p)
        cam(f=4, s=9, u=3.5, lf=3, lu=0.5, fov=55, **fixp); time.sleep(0.5)
        W("v", vstart()); time.sleep(0.8)
        hold("Z", A_.hold_tsujo * 1000); time.sleep(1.8)
        vstop("%s_tsujo" % TAG)
    if "charge" in SHOTS:
        narabu(p)
        cam(f=5, s=11, u=4.5, lf=4, lu=0.5, fov=58, **fixp); time.sleep(0.5)
        W("v", vstart()); time.sleep(0.8)
        keys([{"action": "keyDown", "key_code": "Z"}, {"action": "wait", "wait_time_ms": int(A_.hold_charge * 1000)},
              {"action": "keyUp", "key_code": "Z"}, {"action": "keyPress", "key_code": "X"}])
        time.sleep(3.2)
        vstop("%s_charge" % TAG)
    if "ranbu" in SHOTS:
        narabu(p)
        W("gauge", A(d("SetOugiGauge", NAME, "400"), 80)); time.sleep(0.5)
        cam(f=7, s=15, u=7, lf=5, lu=0.5, fov=62, **fixp); time.sleep(0.5)
        W("v", vstart()); time.sleep(0.8)
        press("Q", 200); time.sleep(A_.byo_ougi)
        vstop("%s_ougi" % TAG)
    if "hashiru" in SHOTS:
        d("SetEnemyAI", True); d("DefeatEnemies", NAME, "60"); time.sleep(1.5); d("SetEnemyAI", False)
        cam(mode="follow", off="Vector3.new(11,2.5,-4)", lu=0.2, fov=55); time.sleep(0.8)
        W("v", vstart()); time.sleep(0.5)
        hold("D", 3200); time.sleep(0.3)
        vstop("%s_hashiru" % TAG)



start_play()
try:
    if A_.player:
        player_run()
        raise SystemExit(0)
    W("go", A(d("Shutsugeki", NAME, A_.stage), 120)); time.sleep(5)
    d("SkipEventScene", NAME); time.sleep(1); W(heal_loop())
    d("SetEnemyAI", False)
    for c in [x.split() for x in A_.junbi.split(";") if x.strip()]:
        W("junbi", A(d(*c), 120))
    for _ in range(6):
        d("WarpToJonin", NAME, CID); time.sleep(2)
        if slua(ARU) == "yes": break
        W("susume", A(d("SusumeDankai"), 60)); time.sleep(2); d("SkipEventScene", NAME)
    d("SetJoninAI", False)
    time.sleep(6)
    slua("_G.qaHome=nil return 1")
    W(clua(CAM))
    time.sleep(1)
    if "intro" in SHOTS:
        W("hanare", slua('local m for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")=="@CID@" then m=k end end local c=game.Players.%s.Character local p=m:GetPivot().Position c.HumanoidRootPart.Anchored=true c:PivotTo(CFrame.lookAt(p+Vector3.new(0,0,40),p)) return "ok"'.replace("@CID@", CID) % NAME))
        time.sleep(2)
        clua("_G.qaHideMe=true return 1")
        cam(mode="orbit", r=9, u=0.8, lu=0.2, fov=50, a0=0.9, w=-0.32)
        time.sleep(1.2)
        W("v", vstart()); time.sleep(7.5); vstop("%s_intro" % TAG)
        cam(mode="orbit", r=6, u=1.2, lu=1.0, fov=32, a0=0.35, w=-0.12)
        time.sleep(0.8)
        W("v", vstart()); time.sleep(5.0); vstop("%s_kao" % TAG)
        clua("_G.qaHideMe=false return 1")
    if "tsujo" in SHOTS and A_.tsujo:
        kata(A_.tsujo, A_.byo_tsujo, f=10, s=11, u=2.5, lf=3, lu=0.5, fov=55)
    if "charge" in SHOTS and A_.charge:
        kata(A_.charge, A_.byo_charge, f=20, s=13, u=8, lf=7, lu=1.5, fov=60)
    if "ranbu" in SHOTS and A_.ranbu:
        kata(A_.ranbu, A_.byo_ranbu, f=27, s=17, u=11, lf=8, lu=2.5, fov=62, dist=10)
    if "hashiru" in SHOTS:
        p = slua(OKU % (NAME, 40))
        clua("_G.qaHideMe=true return 1")
        cam(mode="follow", off="Vector3.new(-13,3.5,4)", lu=2.2, fov=55)
        time.sleep(1.0)
        W("v", vstart()); time.sleep(0.6)
        W("move", slua('local m=_G.qaM or nil for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")=="@CID@" then m=k end end local h=m:FindFirstChildOfClass("Humanoid") m.PrimaryPart.Anchored=false local p=m:GetPivot().Position h:MoveTo(p+Vector3.new(0,0,45)) return string.format("ws=%.2f",h.WalkSpeed)'.replace("@CID@", CID)))
        time.sleep(3.6)
        vstop("%s_hashiru" % TAG)
        clua("_G.qaHideMe=false return 1")
    W("panel", clua('return tostring(_G.qaPanel)'))
    W("err", ERR())
finally:
    slua('_G.qaHeal=false return 1'); stop_play(); time.sleep(2); W(state()[:80].replace("\n", " "))
