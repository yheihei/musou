"""型の見た目の重さを、録画なしで普段と低画質の両方で測る（Skill の ranbu-enshutsu）。

  python3 -B omosa.py --studio <studio の id> --stage Iga4 KariKuon:KuonRanbu KariSeori:SeoriRanbu

- 手元の道具 ~/musou-work/qa/r-1214m/common.py（StudioMCP へ直接つなぐ）を使う。Edit でなければ何もせずに止まる
- 1 回ごとに workspace.KataOmosa の記録を消し、最大が変わるたびに、型を出し始めてからの秒を書く
  （T は部品を作ったフレーム、U は動かすだけのフレーム。「後」は型が終わった後 = 片付け）
- 終わった後に残った部品と、途中（--kesu 秒）で将を消した後に残った部品を数える
- 画質は始めに読んだ値へ戻し、Edit でも読み返す
"""

import argparse
import os
import sys

QA = os.path.expanduser("~/musou-work/qa/r-1214m")
P = argparse.ArgumentParser()
P.add_argument("--studio", required=True)
P.add_argument("--stage", required=True)
P.add_argument("--kazu", type=int, default=3, help="画質ごとに測る回数")
P.add_argument("--byo", type=float, default=7, help="1 回に待つ秒（型の長さ + 1）")
P.add_argument("--kesu", type=float, default=2.9, help="途中で将を消す秒")
P.add_argument("--junbi", default="", help="出撃の後に送る窓口の命令（; 区切り。例: TochakuJonin）")
P.add_argument("hito", nargs="+")
A_ = P.parse_args()
HITO = [h.split(":") for h in A_.hito]
if any(len(h) != 2 for h in HITO):
    P.error("人物は CharacterId:型 ID で渡す")
open(os.path.join(QA, "id"), "w").write(A_.studio)
sys.argv = ["x"]
exec(open(os.path.join(QA, "common.py")).read())

JOGEN_MS, JOGEN_BUHIN = 2, 120  # Config.luau の Omosa 節と同じ値
MIRU = """_G.qaLog={} local f=workspace.KataOmosa
local function ki(k) k.AttributeChanged:Connect(function(n)
 if n~="MsUgoku" and n~="MsTsukuru" then return end
 local at for _,c in workspace.JoninKotai:GetChildren() do if c:GetAttribute("KusariKata")==k.Name then at=c:GetAttribute("KusariAt") end end
 table.insert(_G.qaLog,string.format("%s@%s=%.2f",n=="MsUgoku" and "U" or "T",at and string.format("%.2f",workspace:GetServerTimeNow()-at) or "ato",k:GetAttribute(n)))
end) end
for _,k in f:GetChildren() do ki(k) end f.ChildAdded:Connect(ki) return 1"""
YOMU = """local k=workspace.KataOmosa:FindFirstChild("%s") if not k then return "nai" end
local v=workspace:FindFirstChild("KataEnshutsu")
return string.format("%%d|%%.2f|%%.2f|%%d|%%s",k:GetAttribute("Buhin"),k:GetAttribute("MsTsukuru"),k:GetAttribute("MsUgoku"),v and #v:GetChildren() or 0,table.concat(_G.qaLog," "))"""
NOKORI = 'local f=workspace:FindFirstChild("KataEnshutsu") return f and #f:GetChildren() or 0'
ARU = 'for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")=="%s" then return "yes" end end return "no"'
KESU = 'for _,k in workspace.JoninKotai:GetChildren() do if k:GetAttribute("CharacterId")=="%s" then k:Destroy() return "kesita" end end return "nashi"'
GASHITSU = "return settings().Rendering.QualityLevel.Name"


def gashitsu(name):
    return clua("settings().Rendering.QualityLevel=Enum.QualityLevel.%s %s" % (name, GASHITSU)).strip()


def yobu(cid):
    for _ in range(9):
        d("WarpToJonin", NAME, cid)
        time.sleep(2)
        if slua(ARU % cid) == "yes":
            return True
        d("SusumeDankai")
        time.sleep(2)
        d("SkipEventScene", NAME)
    return False


koeta = []
start_play()
moto = clua(GASHITSU).strip()
try:
    d("Shutsugeki", NAME, A_.stage)
    time.sleep(5)
    d("SkipEventScene", NAME)
    heal_loop()
    d("SetEnemyAI", False)
    for meirei in filter(None, A_.junbi.split(";")):
        d(*meirei.split())
    clua(MIRU)
    for cid, kata in HITO:
        if not yobu(cid):
            print(cid, "が出てこない。飛ばす")
            continue
        d("SetJoninAI", False)
        time.sleep(4)
        for q in ("Level21", "Level01"):
            gashitsu(q)
            saidai = 0.0
            for i in range(A_.kazu):
                clua('workspace.KataOmosa:SetAttribute("OmosaKesu",true) return 1')
                time.sleep(1)
                clua("_G.qaLog={} return 1")
                d("WarpToJonin", NAME, cid)
                time.sleep(1.2)
                d("UseKata", cid, kata, NAME)
                time.sleep(A_.byo)
                r = clua(YOMU % kata).strip().split("|")
                if len(r) < 5:
                    print(f"{kata} {q} {i + 1} 回目: 記録なし")
                    continue
                ms = max(float(r[1]), float(r[2]))
                saidai = max(saidai, ms)
                yama = max(r[4].split(), key=lambda x: float(x.split("=")[1]), default="-").replace("ato", "後")
                print(f"{kata} {q} {i + 1} 回目: 部品 {r[0]}・{ms:.2f} ms（山 {yama}）残り {r[3]}")
                if ms > JOGEN_MS or int(r[0]) > JOGEN_BUHIN:
                    koeta.append(f"{kata} {q} 部品 {r[0]}・{ms:.2f} ms 山 {yama}")
            print(f"{kata} {q} 最大 {saidai:.2f} ms")
        d("WarpToJonin", NAME, cid)
        time.sleep(1.2)
        d("UseKata", cid, kata, NAME)
        time.sleep(A_.kesu)
        mae = clua(NOKORI).strip()
        slua(KESU % cid)
        time.sleep(1.5)
        print(f"{kata} 途中で将を消す: 部品 {mae} → {clua(NOKORI).strip()}")
    print("エラー", ERR())
finally:
    print("画質", gashitsu(moto))
    slua("_G.qaHeal=false return 1")
    stop_play()
    print("Edit の画質", elua(GASHITSU).strip())
    print(state()[:40].replace("\n", " "))
print("上限を超えた:", "; ".join(koeta) if koeta else "なし")
