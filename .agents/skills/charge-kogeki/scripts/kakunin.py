"""チャージ攻撃の見返りと手応えを、Studio の自分のテストプレイで確かめる（Skill の charge-kogeki）。

使い方:
  python3 -B kakunin.py --studio <studio の id> Jin Nemu            C4 で無傷の下忍 3 体が一撃か、締めの重さが Tame で出たか
  python3 -B kakunin.py --studio <id> --roku Nemu                   通常 6 段目と C4 を続けて録画もする（普段のカメラ）

- 1 回のテストプレイで 1 人約 12 秒（人物を初めて測る時は、段の間を測るので +7 秒）。1 分に収めるには 4 人まで
- 手元の道具 ~/musou-work/qa/r-1224d/cap.py（StudioMCP へ直接つなぐ）を使う。Edit でなければ何もせずに止まり、終わったら自分のテストプレイを止める
- 「== 人物 C4」の行に、下忍の何体が一撃で倒れたか（残った体が後で倒れたら、その秒も。毒）。次の行の TomeTame が締めの止めの数
- 試験用ステージでは周りの兵も戦っているので、将に当たったのと同じ時刻に減った下忍だけを数える。全部の記録は log.txt
- C4 が全周にその場で当たる形の時の道具。将は前、下忍 3 体は後ろに置き、将と同じ時刻に減った下忍を数える。前だけに当たる C4 や
  飛び道具の C4 は、下忍の置き場所と時刻の幅を変えないと 0 体と出る
- 戦闘中の人物の替え方は、サーバーで Player の Attribute CharacterId を書く（窓口の SetCharacter はロビーだけ）
- 書き出しは ~/musou-work/qa/charge-kogeki/（log.txt、段の間 D_<人物>.json、録画 <人物>_<技>.mp4）
"""

import argparse
import json
import os
import signal
import sys
import time

P = argparse.ArgumentParser()
P.add_argument("--studio", required=True)
P.add_argument("--roku", action="store_true")
P.add_argument("hito", nargs="+")
A_ = P.parse_args()
DASU = os.path.expanduser("~/musou-work/qa/charge-kogeki")
os.makedirs(DASU, exist_ok=True)


def _owari(*_):
    raise TimeoutError("時間切れ")


signal.signal(signal.SIGALRM, _owari)
signal.alarm(45 + 25 * len(A_.hito))
exec(open(os.path.expanduser("~/musou-work/qa/r-1224d/cap.py")).read())
ID = SVID = A_.studio
OUTD = DASU
OUT[0] = open(DASU + "/log.txt", "a")


def K(key, action):
    return {"action": action, "key_code": key}


def WT(ms):
    return {"action": "wait", "wait_time_ms": int(ms)}


OKU = """local c=game.Players.%s.Character local p=c:GetPivot().Position _G.moto=_G.moto or p p=_G.moto
c:PivotTo(CFrame.lookAt(p,p+Vector3.new(0,0,-40))) return string.format("%%.1f,%%.1f",p.X,p.Z)""" % NAME
# 敵の体力の変わり目を、その時の技と一緒に覚える（サーバー）
MITE = """_G.o={} _G.ban=(_G.ban or 0)+1 local ban=_G.ban local H=game:GetService("HttpService") local D=game.ServerStorage.DebugCommand
local c=game.Players.%s.Character local t0=os.clock() local hp={}
local function waza() return tostring(c:GetAttribute("Action"))..tostring(c:GetAttribute("ActionStep") or "") end
task.spawn(function() while _G.ban==ban and os.clock()-t0<5.5 do game:GetService("RunService").Heartbeat:Wait()
local ok,j=pcall(function() return H:JSONDecode(D:Invoke("DumpEnemies")) end)
if ok then local ima={} for i,e in j do ima[tostring(e.id or e.name or i)]=e.health end
for k,v in ima do local m=hp[k] if m and m~=v then table.insert(_G.o,string.format("%%.2f %%s %%g>%%g %%s",os.clock()-t0,k,m,v,waza())) end hp[k]=v end
for k,m in hp do if not ima[k] then hp[k]=nil table.insert(_G.o,string.format("%%.2f %%s %%g>kieta %%s",os.clock()-t0,k,m,waza())) end end end end end) return "mite\"""" % NAME
KESU = "local f=workspace:FindFirstChild('TegotaeKiroku') if f then for k in f:GetAttributes() do f:SetAttribute(k,nil) end end return 1"
YOMU = """local f=workspace:FindFirstChild('TegotaeKiroku') if not f then return "TegotaeKiroku nashi" end
local o={} for k,v in f:GetAttributes() do table.insert(o,k.."="..tostring(v)) end table.sort(o) return table.concat(o," ")"""
DAN = """_G.al={} local c=game.Players.LocalPlayer.Character local t0=os.clock()
c:GetAttributeChangedSignal("ActionStartedAt"):Connect(function() if c:GetAttribute("Action")=="Attack" then table.insert(_G.al,string.format("%.3f",os.clock()-t0)) end end) return 1"""


def dan_no_aida(hito):
    """通常 6 段の、段の始まりから次の段までの秒（押しっぱなしで測り、覚えておく）"""
    f = DASU + "/D_%s.json" % hito
    if not os.path.exists(f):
        clua(DAN)
        keys([K("Z", "keyDown"), WT(4600), K("Z", "keyUp"), WT(700)])
        ts = [float(t) for t in clua('return table.concat(_G.al," ")').split()]
        assert len(ts) >= 6, "通常 6 段が出ていない %s" % ts
        json.dump([b - a for a, b in zip(ts, ts[1:])], open(f, "w"))
    return json.load(open(f))


def matomeru(kiroku, waza):
    """将に当たった時刻の、下忍の減り方をまとめる"""
    gyo = [g.split(" ") for g in kiroku.split(" | ") if g.count(" ") == 3]
    sho = [float(g[0]) for g in gyo if g[1].startswith("Jonin") and g[3] == waza]
    if not sho:
        return "%s が将に当たっていない" % waza
    if waza == "Attack6":
        return "%.2f 秒に当たり" % sho[0]
    genin = [g for g in gyo if g[1].startswith("Genin") and abs(float(g[0]) - sho[0]) < 0.04]
    nokori = {g[1]: g[2] for g in genin if not g[2].endswith("kieta")}
    ato = ["%.1f 秒後" % (float(g[0]) - sho[0]) for g in gyo if g[1] in nokori and g[2].endswith("kieta")]
    return "%.2f 秒に当たり。下忍 %d 体のうち一撃 %d 体%s" % (
        sho[0], len(genin), len(genin) - len(nokori),
        "、残り %s。後で倒れた %s" % (list(nokori.values()), ato or "なし") if nokori else "",
    )


start_play()
try:
    server(["SetMaxKotai", "0"])
    server(["SetCharacter", NAME, A_.hito[0]])
    time.sleep(0.6)
    W(A(server(["Shutsugeki", NAME, "Test"], 10)))
    time.sleep(4.5)
    d("SkipEventScene", NAME, wait=2)
    heal_loop()
    server(["SetTekiGuard", "all", "0"])
    server(["SetEnemyAI", "false"])
    x, z = map(float, slua(OKU).split(","))
    for ban, hito in enumerate(A_.hito):
        if ban:
            slua('game.Players.%s:SetAttribute("CharacterId","%s") return 1' % (NAME, hito))
            time.sleep(1.5)
        ima = slua('return tostring(game.Players.%s.Character:GetAttribute("CharacterId"))' % NAME)
        assert ima == hito, "人物が替わっていない: %s" % ima
        server(["ClearEnemies"])
        slua(OKU)
        D = dan_no_aida(hito)
        for waza in ("N6", "C4"):
            server(["ClearEnemies"])
            slua(OKU)
            time.sleep(0.2)
            server(["SpawnEnemy", "Jonin", "%.1f" % x, "%.1f" % (z - 4.5)])
            if waza == "C4":
                for dx, dz in ((-3, 4), (0, 5), (3, 4)):
                    server(["SpawnEnemy", "Genin", "%.1f" % (x + dx), "%.1f" % (z + dz)])
            time.sleep(0.3)
            clua(KESU)
            slua(MITE)
            if A_.roku:
                clua("workspace.CurrentCamera.CameraType=Enum.CameraType.Custom return 1")
                vstart()
            if waza == "N6":
                keys([K("Z", "keyDown"), WT(1000 * (sum(D[:5]) + 0.25)), K("Z", "keyUp"), WT(1200)])
            else:
                keys([K("Z", "keyDown"), WT(1000 * (sum(D[:3]) - 0.12)), K("Z", "keyUp"), K("X", "keyPress")])
                time.sleep(3.3 if hito == "Torika" else 1.2)  # 酉花は毒 2 回で倒れる
            if A_.roku:
                vstop("%s_%s" % (hito, waza))
            kiroku = slua('return table.concat(_G.o," | ")')
            OUT[0].write("%s %s %s\n" % (hito, waza, kiroku))
            W("==", hito, waza, matomeru(kiroku, "Attack6" if waza == "N6" else "ChargeKogeki4"))
            W("    ", clua(YOMU))
    W(ERR())
finally:
    signal.alarm(20)
    try:
        slua("_G.qaHeal=false return 1")
    except Exception as e:
        W(e)
    stop_play()
    time.sleep(1.2)
    W(state()[:60].replace("\n", " "))
