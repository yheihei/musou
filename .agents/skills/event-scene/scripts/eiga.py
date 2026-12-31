"""イベントシーンを Studio の自分のテストプレイで流して録り、並べ画像と記録を残す（Skill の event-scene）。

使い方:
  python3 -B eiga.py --studio <id> --stage Koga2 --scene Koga2Kachi --tag t1
      シーンだけを流す（約 25 秒 + シーンの長さ）
  python3 -B eiga.py --studio <id> --stage Koga2 --scene Koga2Kachi --tag h1 --honban --dan 8 --matsu 6
      勝った後のシーンを本番の入り方で録る。段を --dan 回進め、--matsu 秒待ち、勝たせて勝利の画面から入る
  ... --ashi KariSakuyaNe:Aruku     歩きの動きの間、着けた足が地面からずれた長さも測る（何人でも）
  ... --skip 20                     シーンの 20 秒目でスキップし、画角・カメラ・曲・色・役者が戻るかを読む

- Edit でなければ何もせずに止まる。終わりと失敗では、自分のテストプレイを止める。途中でやめる時も kill -9 を使わない
- 書き出しは ~/musou-work/qa/event-scene/。<札>_1.mp4・<札>_2.mp4（録画は 1 本 30 秒までなので --kugiri 秒で分ける）、
  <札>_<n>_zentai.jpg（0.5 秒ごと。左上から右へ）、<札>_atama.jpg（1 行が 1 カット。頭から 0・0.07・0.13・0.2・0.4 秒）、<札>.log
- 画面の左上の小さい四角は、カットの変わり目を録画から拾うための印（カットごとに白と黒が入れ替わる）。人に渡す録画は --kirei で消す
- Studio が背面だとコマが減る（1 秒に 15〜30）。滑らかさはこれで判断しない
- 音は録画に入らない。鳴った音の名前と大きさ（PlaybackLoudness × Volume の最大）は log に出る
"""

import argparse
import json
import os
import shutil
import signal
import subprocess
import sys
import time

BIN = "/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP"
DASU = os.path.expanduser("~/musou-work/qa/event-scene")
P = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
P.add_argument("--studio", required=True, help="list_roblox_studios の id")
P.add_argument("--stage", required=True)
P.add_argument("--scene", required=True)
P.add_argument("--tag", required=True)
P.add_argument("--chara", default="Jin")
P.add_argument("--honban", action="store_true", help="勝利の画面から入る（勝った後のシーンだけ）")
P.add_argument("--dan", type=int, default=0, help="--honban で、勝たせる前に SusumeDankai を送る回数")
P.add_argument("--junbi", default="", help="--honban で、勝たせる前に送る窓口の命令（; 区切り）")
P.add_argument("--matsu", type=float, default=1, help="--honban で、勝たせる前に待つ秒")
P.add_argument("--byo", type=float, default=58, help="録る秒の上限")
P.add_argument("--kugiri", type=float, default=22, help="2 本目に替える秒")
P.add_argument("--ashi", action="append", default=[], help="CharacterId:動きの名前")
P.add_argument("--skip", type=float, default=0)
P.add_argument("--kirei", action="store_true")
A_ = P.parse_args()
os.makedirs(DASU, exist_ok=True)
T0 = time.time()
LOG = open(f"{DASU}/{A_.tag}.log", "w")


def W(*a):
    line = "%6.1f %s" % (time.time() - T0, " ".join(str(x) for x in a))
    print(line, flush=True)
    LOG.write(line + "\n")
    LOG.flush()


def _owari(*_):
    raise TimeoutError("時間切れか中断")


signal.signal(signal.SIGALRM, _owari)
signal.signal(signal.SIGTERM, _owari)


class Mcp:
    """StudioMCP へ直接つなぐ（録画の始めと終わりの遅れを小さくするため）"""

    def __init__(self):
        self.p = subprocess.Popen([BIN], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        self.n = 0
        self.call("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "qa", "version": "1"}})
        self.send({"jsonrpc": "2.0", "method": "notifications/initialized"})

    def send(self, obj):
        self.p.stdin.write((json.dumps(obj) + "\n").encode())
        self.p.stdin.flush()

    def call(self, method, params):
        self.n += 1
        ban = self.n
        self.send({"jsonrpc": "2.0", "id": ban, "method": method, "params": params})
        while True:
            line = self.p.stdout.readline()
            if not line:
                raise RuntimeError("StudioMCP が閉じた")
            try:
                msg = json.loads(line)
            except ValueError:
                continue
            if msg.get("id") == ban:
                return msg

    def tool(self, name, **args):
        r = self.call("tools/call", {"name": name, "arguments": dict(studio_id=A_.studio, **args)})
        return " ".join(c.get("text", "") for c in r.get("result", {}).get("content", []) if c.get("type") == "text")


M = Mcp()


def luau(doko, code):
    return M.tool("execute_luau", datamodel_type=doko, code=code)


# 返す文から ASCII の外を落とす（バイトで切れた日本語を返すと、返事が来ない）
def mado(*args, wait=6):
    a = ", ".join(json.dumps(x, ensure_ascii=False) for x in args)
    return luau("Server", '_G.qaR = nil task.spawn(function() local ok, res = pcall(function() return game.ServerStorage.DebugCommand:Invoke(%s) end) _G.qaR = tostring(res) end) local t = 0 while _G.qaR == nil and t < %d do task.wait(0.1) t += 0.1 end return (string.gsub(tostring(_G.qaR), "[\\128-\\255]", ""))' % (a, wait))


def rokuga_hajime():
    M.tool("video_capture", datamodel_type="Client", is_start=True)


def rokuga_owari(ban):
    j = json.loads(M.tool("video_capture", datamodel_type="Client", is_start=False))["artifacts"]
    saki = f"{DASU}/{A_.tag}_{ban}.mp4"
    shutil.copy(j["video"], saki)
    pts = [x["pts"] / 90000 for x in json.load(open(j["frame_times"]))]
    W("録画", saki, "%.1f 秒" % (pts[-1] - pts[0]), "%d コマ" % len(pts))
    return saki, [t - pts[0] for t in pts]


NAGASHITE = 'return tostring(workspace:FindFirstChild("EventSceneYakusha") ~= nil)'
KIROKU = r"""
local RS, ASHI, SHIRUSHI = game:GetService("RunService"), {@ASHI@}, @SHIRUSHI@
_G.es = {t0 = os.clock(), cut = {}, ashi = {}, oto = {}}
local es, cam = _G.es, workspace.CurrentCamera
local g = Instance.new("ScreenGui") g.Name = "EsShirushi" g.DisplayOrder = 9999 g.IgnoreGuiInset = true g.ResetOnSpawn = false g.Enabled = SHIRUSHI
local f = Instance.new("Frame") f.Size = UDim2.fromOffset(24, 24) f.BorderSizePixel = 0 f.BackgroundColor3 = Color3.new() f.Parent = g g.Parent = game.Players.LocalPlayer.PlayerGui
es.g = g
es.c1 = workspace.DescendantAdded:Connect(function(s) if not s:IsA("Sound") then return end
 local r = {s.Name, 0, false, os.clock() - es.t0} table.insert(es.oto, r)
 task.spawn(function() for _ = 1, 40 do if not s.Parent then break end r[2] = math.max(r[2], s.PlaybackLoudness * s.Volume) r[3] = r[3] or s.IsLoaded task.wait(0.03) end end) end)
local mae, maeFov = cam.CFrame, cam.FieldOfView
RS:BindToRenderStep("EsShirushi", Enum.RenderPriority.Last.Value + 5, function()
 local ima = cam.CFrame
 if (ima.Position - mae.Position).Magnitude > 2 or ima.LookVector:Dot(mae.LookVector) < 0.985 or math.abs(cam.FieldOfView - maeFov) > 4 then
  table.insert(es.cut, os.clock() - es.t0) f.BackgroundColor3 = if #es.cut % 2 == 1 then Color3.new(1, 1, 1) else Color3.new() end
 mae, maeFov = ima, cam.FieldOfView end)
es.c2 = RS.PreRender:Connect(function()
 local y = workspace:FindFirstChild("EventSceneYakusha") if not y then return end
 for _, m in y:GetChildren() do local mei = m:GetAttribute("UgokiMei") local k = tostring(m:GetAttribute("CharacterId")) .. ":" .. tostring(mei)
  if ASHI[k] then local l, r, o = m:FindFirstChild("LeftToeBase", true), m:FindFirstChild("RightToeBase", true), m.PrimaryPart
   if l and r and o then es.ashi[k] = es.ashi[k] or {} table.insert(es.ashi[k], {l.TransformedWorldCFrame.Position, r.TransformedWorldCFrame.Position, o.Position.Y}) end end end end)
return "ok" """
YOMU = r"""
local es = _G.es game:GetService("RunService"):UnbindFromRenderStep("EsShirushi") es.c1:Disconnect() es.c2:Disconnect() es.g:Destroy()
local ashi = {}
for k, a in es.ashi do local o = {}
 for i = 1, 2 do local hikui = math.huge for _, v in a do hikui = math.min(hikui, v[i].Y - v[3]) end
  local s, zure = nil, 0
  for _, v in a do local p = Vector3.new(v[i].X, 0, v[i].Z)
   if v[i].Y - v[3] < hikui + 0.06 then s = s or p zure = math.max(zure, (p - s).Magnitude) elseif s then table.insert(o, math.round(zure * 100) / 100) s, zure = nil, 0 end end end
 ashi[k] = o end
local oto = {} for _, r in es.oto do table.insert(oto, {string.gsub(r[1], "[\128-\255]", "?"), math.round(r[2]), r[3], math.round(r[4] * 100) / 100}) end
return game:GetService("HttpService"):JSONEncode({cut = es.cut, ashi = ashi, oto = oto})"""
# カメラから 90 スタッドの中に見えている、役者でない体
NOKORI = r"""
local y, c, n = workspace:FindFirstChild("EventSceneYakusha"), workspace.CurrentCamera.CFrame.Position, {}
for _, m in workspace:GetDescendants() do
 if m:IsA("Model") and not (y and m:IsDescendantOf(y)) and (m:FindFirstChildOfClass("Humanoid") or m:FindFirstChildOfClass("AnimationController")) and (m:GetPivot().Position - c).Magnitude < 90 then
  for _, d in m:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 1 and d.LocalTransparencyModifier < 1 then
   local k = m.Parent.Name .. "/" .. tostring(m:GetAttribute("CharacterId") or m.Name) n[k] = (n[k] or 0) + 1 break end end end end
local o = {} for k, v in n do table.insert(o, k .. "=" .. v) end table.sort(o)
return if #o == 0 then "nashi" else (string.gsub(table.concat(o, " "), "[\128-\255]", "?")):sub(1, 900)"""
MODORI = r"""
local L, c, o = game:GetService("Lighting"), workspace.CurrentCamera, {} table.insert(o, string.format("fov=%.0f camera=%s", c.FieldOfView, c.CameraType.Name))
local g = game:GetService("SoundService"):FindFirstChild("BgmOnryo") table.insert(o, "bgm=" .. (if g then string.format("%.2f", g.Volume) else "nil"))
for _, p in {L, c} do for _, e in p:GetChildren() do if e:IsA("ColorCorrectionEffect") and e.Enabled then table.insert(o, string.format("%s b=%.2f c=%.2f", e.Name, e.Brightness, e.Contrast)) end end end
local y = workspace:FindFirstChild("EventSceneYakusha") table.insert(o, "yakusha=" .. (if y then #y:GetChildren() else "nil")) return table.concat(o, " | ")"""
HYOJI = r"""
local n, o = 0, {} for _, e in game:GetService("LogService"):GetLogHistory() do
 if e.messageType == Enum.MessageType.@SHU@ and not string.find(e.message, "Humanoid Desc") and not string.find(e.message, "Asset type") then
  n += 1 if #o < 6 then table.insert(o, (string.gsub(string.sub(e.message, 1, 180), "[\128-\255]", ""))) end end end return n .. " " .. table.concat(o, " | ")"""
# 自分の体を、シーンの役者の立ち位置へ移す（遠くで勝つと、渡し場の地形を読み込む前に始まる）
UTSURU = r"""
for _, k in workspace.Stages:GetChildren() do local m = k:FindFirstChild("Mejirushi") local e = m and m:FindFirstChild("EventScene") local s = e and e:FindFirstChild("@SCENE@")
 local y = s and s:FindFirstChild("Yakusha") local p = y and y:FindFirstChildWhichIsA("BasePart")
 if p then local h = workspace:Raycast(p.Position + Vector3.new(0, 300, 0), Vector3.new(0, -700, 0)) game.Players:GetPlayers()[1].Character:PivotTo(CFrame.new(if h then h.Position + Vector3.new(0, 3, 0) else p.Position)) return "ok" end end return "mejirushi nashi" """


def naraberu(ban, video, pts):
    """0.5 秒ごとの並びと、カットの頭のコマ（印の白黒が替わったコマから）"""
    zentai = f"{DASU}/{A_.tag}_{ban}_zentai.jpg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", video, "-vf", "fps=2,scale=300:-1,tile=8x%d" % (int(pts[-1] * 2) // 8 + 1), "-frames:v", "1", zentai], check=True)
    if A_.kirei:
        return []
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", video, "-vf", "crop=12:12:4:4,scale=1:1,format=gray", "-fps_mode", "passthrough", "-f", "rawvideo", "-"], capture_output=True, check=True).stdout
    kireme = [i for i in range(1, min(len(raw), len(pts))) if (raw[i] > 128) != (raw[i - 1] > 128)]
    koma = []
    for i in kireme:
        for okure in (0, 0.07, 0.13, 0.2, 0.4):
            koma.append(min((k for k in range(i, len(pts)) if pts[k] - pts[i] >= okure - 0.005), default=len(pts) - 1))
    out = f"{DASU}/koma_{A_.tag}_{ban}"
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(out)
    if koma:
        erabu = "+".join(f"eq(n\\,{k})" for k in sorted(set(koma)))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", video, "-vf", f"select='{erabu}',scale=420:-1", "-fps_mode", "passthrough", f"{out}/%03d.png"], check=True)
    junban = {k: f"{out}/{n + 1:03d}.png" for n, k in enumerate(sorted(set(koma)))}
    return [junban[k] for k in koma]


jotai = M.tool("get_studio_state")
if "Current Studio Mode: Edit" not in jotai:
    sys.exit("Edit ではないので、何もせずに止まる: " + jotai[:80].replace("\n", " "))
totta, kiroku, tomeru = [], {}, True
signal.alarm(int(90 + A_.dan + A_.matsu + A_.byo))
try:
    M.tool("start_stop_play", is_start=True)
    time.sleep(7)
    # start は、ほかの人のテストプレイ中でも成功を返す。始まってからの秒が長ければ自分の回ではないので、触らず、止めもしない
    byo = luau("Server", 'return string.format("%.1f", workspace.DistributedGameTime)').strip()
    if byo.replace(".", "", 1).isdigit() and float(byo) > 20:
        tomeru = False
        raise SystemExit(f"始まってから {byo} 秒たっている。自分のテストプレイではないので離れる")
    na = luau("Server", "return game.Players:GetPlayers()[1].Name").strip()
    # 題字の画面を抜ける
    M.tool("user_keyboard_input", datamodel_type="Client", actions=[{"action": "keyPress", "key_code": "Return"}, {"action": "wait", "wait_time_ms": 1000}])
    mado("SelectStage", na, A_.stage)
    time.sleep(0.5)
    mado("SetCharacter", na, A_.chara)
    if A_.honban:
        W("出撃", mado("Shutsugeki", na, A_.stage, wait=10))
        # 開始のシーンがあるステージ（甲賀3）は、流れ始めてから飛ばす。戦闘に入るまで待つ
        t = time.time()
        while '"phase":"Battle"' not in mado("DumpStage").replace(" ", ""):
            assert time.time() - t < 25, "戦闘が始まらない"
            if luau("Client", NAGASHITE).startswith("true"):
                mado("SkipEventScene", na)
            time.sleep(0.5)
        while luau("Client", NAGASHITE).startswith("true"):
            assert time.time() - t < 30, "開始のシーンが片付かない"
            time.sleep(0.2)
        luau("Server", '_G.qaHeal = true task.spawn(function() while _G.qaHeal do pcall(function() game.ServerStorage.DebugCommand:Invoke("SetHealth", "%s", "max") end) task.wait(0.5) end end) return 1' % na)
        time.sleep(0.6)
        for _ in range(A_.dan):
            W("段", mado("SusumeDankai"))
            time.sleep(0.5)
        for meirei in filter(None, (x.strip() for x in A_.junbi.split(";"))):
            W(meirei, mado(*meirei.split())[:120])
        W("立つ所", luau("Server", UTSURU.replace("@SCENE@", A_.scene)))
        time.sleep(A_.matsu)
        W("勝たせる", mado("Finish", "victory"))
    else:
        W("流す", mado("StartEventScene", A_.scene, A_.stage, wait=10))
    t = time.time()
    while not luau("Client", NAGASHITE).startswith("true"):
        assert time.time() - t < 25, "シーンが始まらない"
        time.sleep(0.1)
    t = time.time()
    luau("Client", KIROKU.replace("@ASHI@", ", ".join('["%s"] = true' % x for x in A_.ashi)).replace("@SHIRUSHI@", "false" if A_.kirei else "true"))
    rokuga_hajime()
    ban, mita = 1, False
    while time.time() - t < A_.byo and luau("Client", NAGASHITE).startswith("true"):
        time.sleep(0.25)
        nagare = time.time() - t
        if not mita and nagare > 3:
            mita = True
            W("役者でない体", luau("Client", NOKORI))
        if A_.skip and nagare >= A_.skip:
            W("スキップの前", luau("Client", MODORI))
            mado("SkipEventScene", na)
            for matsu in (0.3, 1.5):
                time.sleep(matsu)
                W("後 +%.1f" % matsu, luau("Client", MODORI))
            break
        if ban == 1 and nagare > A_.kugiri:
            totta.append(rokuga_owari(1))
            rokuga_hajime()
            ban = 2
    W("シーンの長さ %.1f 秒" % (time.time() - t))
    time.sleep(0.6)
    totta.append(rokuga_owari(ban))
    kiroku = json.loads(luau("Client", YOMU))
    for doko in ("Server", "Client"):
        for shu in ("MessageError", "MessageWarning"):
            W(doko, shu, luau(doko, HYOJI.replace("@SHU@", shu)))
finally:
    signal.alarm(0)
    if tomeru:
        M.tool("start_stop_play", is_start=False)
        time.sleep(1)
    W(M.tool("get_studio_state")[:40].replace("\n", " "))
W("カットの変わり目", " ".join("%.2f" % x for x in kiroku["cut"]))
for k, v in dict(kiroku["ashi"]).items():  # 空の時は [] で返る
    W("足のずれ", k, "着けた所ごとの最大（スタッド）", v)
for oto in kiroku["oto"]:
    W("音", "%.2f 秒 %s 大きさ %d%s" % (oto[3], oto[0], oto[1], "" if oto[2] else " 読み込めていない"))
koma = [x for i, (v, pts) in enumerate(totta) for x in naraberu(i + 1, v, pts)]
if koma:
    subprocess.run(["magick", "montage", *koma, "-tile", "5x", "-geometry", "+2+2", f"{DASU}/{A_.tag}_atama.jpg"], check=True)
for i in range(len(totta)):
    shutil.rmtree(f"{DASU}/koma_{A_.tag}_{i + 1}", ignore_errors=True)
W("書き出し", f"{DASU}/{A_.tag}_*")
