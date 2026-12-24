"""進捗・紹介動画の素材を、Studio のテストプレイで録る（操作キャラ用。Skill の shinchoku-douga）。

    python3 -B rokuga.py <tag> <CharacterId> <場面,場面…> [hud]     書き出し ~/musou-work/qa/r-1225x/shots/<tag>_<場面>.mp4

- 先に tanmatsu.py on（1360x768 で録るため）、終わりに tanmatsu.py off
- 場面: kaku 通常 6 段を 2 回 / cha チャージ 5 種 / ougi 奥義 2 回（後ろから） / ougiyoko・ougihiku 奥義を別の角度から
        kao 正面から寄る / suburi 敵なしで型を横の寄りから / yori 敵ありで寄り / hashiri 走り / yoko 走りを横から
- ougiyoko・ougihiku の後はカメラが横を向いたままになる。後ろからの場面とは別の回で録る
- 味方の将は、サーバーで遠くへ移し、自分の画面でも毎コマ透明にする。UI・名札も自分の画面だけで消す（hud を付けると UI を残す）
- ステージは環境変数 STAGE（既定 Koga1。ほかのステージでは未確認）
- Edit でなければ始めない。自分で始めたテストプレイは最後に止める
- StudioMCP へつなぐ共通の道具は ~/musou-work/qa（bot.py と r-1225x の base.py・lib.py・common.py・cap.py）
"""
import sys, time
TAG, CH, BA = sys.argv[1:4]; HUD = len(sys.argv) > 4
import os
exec(open(os.path.expanduser("~/musou-work/qa/r-1225x/cap.py")).read())
STAGE = os.environ.get("STAGE", "Koga1")
K = lambda c, a: {"action": a, "key_code": c}
WT = lambda ms: {"action": "wait", "wait_time_ms": int(ms)}
# 通常 6 段の、次の段が出るまでの秒。チャージ（段の途中で X）の間合いに使う。ほかの人物は、その人物の段の間隔を足す
D = {"Nemu": [.30, .29, .33, .355, .38, .73], "Shaoran": [.324, .314, .352, .40, .42, .78]}.get(CH)
if D is None and "cha" in BA.split(","): sys.exit("D に %s の段の秒を足す" % CH)
KESU = '''local RS=game:GetService("RunService") local k=0 RS:BindToRenderStep("QaH",Enum.RenderPriority.Last.Value,function() k+=1 for _,g in game.Players.LocalPlayer.PlayerGui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled=false end end local m=workspace:FindFirstChild("MokuhyoHikari") if m then m.Parent=nil end if k%30==1 then for _,x in workspace:GetDescendants() do if x:IsA("BillboardGui") and not x:FindFirstAncestor("WazaEgaku") and x:FindFirstChildWhichIsA("TextLabel",true) then x.Enabled=false x.MaxDistance=0.1 end end end end) return "h"'''
YOKO = '''local RS=game:GetService("RunService") RS:BindToRenderStep("QaKita",Enum.RenderPriority.First.Value,function() local r=game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart") if r then local p=r.Position workspace.CurrentCamera.CFrame=CFrame.lookAt(p+Vector3.new(0,6,14),p) end end) RS:BindToRenderStep("QaYoko",Enum.RenderPriority.Last.Value+1,function() local r=game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart") if r then local c=r.CFrame workspace.CurrentCamera.CFrame=CFrame.lookAt(c*Vector3.new(-9,1.2,-8),c*Vector3.new(-1.2,-0.8,1.0)) end end) return "yoko"'''
def oku(x=14, z=-20): return slua('local c=game.Players.%s.Character local p=c:GetPivot().Position+Vector3.new(%f,1,%f) c:PivotTo(CFrame.lookAt(p,p+Vector3.new(0,0,-40))) return tostring(c:GetAttribute("CharacterId"))' % (NAME, x, z))
def waku(n="14", r="9"): return A(server(["SpawnEnemies", NAME, n, r]), 60)
start_play()
try:
    server(["SetMaxKotai", "0"]); W(A(server(["SelectStage", NAME, STAGE]))); W(A(server(["SetCharacter", NAME, CH]))); time.sleep(.8)
    W(A(server(["Shutsugeki", NAME, STAGE], 10))); time.sleep(4.5); d("SkipEventScene", NAME); W(heal_loop())
    server(["SetMaxKotai", "24"]); W(oku()); time.sleep(.6)
    if not HUD: W(clua(KESU))
    server(["SetEnemyAI", False])
    W(slua('''local f=workspace:FindFirstChild("JoninKotai") local n=0 _G.qaMikata=true local me=game.Players.%s.Character task.spawn(function() while _G.qaMikata do if f then for _,m in f:GetChildren() do local r=m:FindFirstChild("HumanoidRootPart") if r and me and me.Parent and (r.Position-me:GetPivot().Position).Magnitude<140 then r.Anchored=true m:PivotTo(me:GetPivot()+Vector3.new(0,0,260)) end end end task.wait() end end) return f and #f:GetChildren() or "nil"''' % NAME))
    W(clua('''game:GetService("RunService"):BindToRenderStep("QaKakusu",Enum.RenderPriority.Last.Value+2,function() local f=workspace:FindFirstChild("JoninKotai") if f then for _,x in f:GetDescendants() do if x:IsA("BasePart") or x:IsA("Decal") then x.LocalTransparencyModifier=1 elseif x:IsA("BillboardGui") then x.Enabled=false elseif x:IsA("ParticleEmitter") or x:IsA("Trail") or x:IsA("Beam") then x.Enabled=false end end end end) return "kakusu"'''))
    for ba in BA.split(","):
        W("==", ba)
        if ba == "kaku":
            W(waku()); time.sleep(1.2); W(vstart()); time.sleep(.3)
            keys([K("Z", "keyDown"), WT(2350), K("Z", "keyUp")]); time.sleep(.5); waku(); time.sleep(.5)
            keys([K("Z", "keyDown"), WT(2350), K("Z", "keyUp")]); time.sleep(.8); vstop(TAG + "_kaku")
        elif ba == "kao":
            # 正面から、相棒ごと。ゆっくり寄る
            slua('_G.qaMikata=false return 1')
            W(clua('''game:GetService("RunService"):BindToRenderStep("QaKakusu",Enum.RenderPriority.Last.Value+2,function() local f=workspace:FindFirstChild("JoninKotai") if f then for _,x in f:GetDescendants() do if x:IsA("BasePart") or x:IsA("Decal") then x.LocalTransparencyModifier=1 elseif x:IsA("BillboardGui") then x.Enabled=false elseif x:IsA("ParticleEmitter") or x:IsA("Trail") or x:IsA("Beam") then x.Enabled=false end end end end) return "kakusu"'''))
            server(["SetMaxKotai", "0"]); W(clua('''local RS=game:GetService("RunService") local r=game.Players.LocalPlayer.Character.HumanoidRootPart local c=r.CFrame local t0=os.clock() RS:BindToRenderStep("QaKao",Enum.RenderPriority.Last.Value+1,function() local a=math.clamp((os.clock()-t0-0.6)/4,0,1) workspace.CurrentCamera.CFrame=CFrame.lookAt(c*Vector3.new(1.6-a*0.6,0.9,-9.5+a*2),c*Vector3.new(0,-0.5,0)) end) return "kao"''')); time.sleep(.5)
            W(vstart()); time.sleep(4.2); vstop(TAG + "_kao"); clua('game:GetService("RunService"):UnbindFromRenderStep("QaKao") return 1')
        elif ba == "suburi":
            # 敵なしで、型を横の寄りから
            server(["SetMaxKotai", "0"]); W(clua('''game:GetService("RunService"):BindToRenderStep("QaSub",Enum.RenderPriority.Last.Value+1,function() local r=game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart") if r then local p=r.Position workspace.CurrentCamera.CFrame=CFrame.lookAt(p+Vector3.new(6.5,1.6,-6.5),p+Vector3.new(0,0.1,-1.0)) end end) return "sub"''')); time.sleep(.5)
            W(vstart()); time.sleep(.3); keys([K("Z", "keyDown"), WT(2350), K("Z", "keyUp"), WT(900), K("Z", "keyDown"), WT(2350), K("Z", "keyUp"), WT(900)]); vstop(TAG + "_suburi")
            clua('game:GetService("RunService"):UnbindFromRenderStep("QaSub") return 1')
        elif ba == "yori":
            W(clua('''game:GetService("RunService"):BindToRenderStep("QaYori",Enum.RenderPriority.Last.Value+1,function() local r=game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart") if r then local p=r.Position workspace.CurrentCamera.CFrame=CFrame.lookAt(p+Vector3.new(7.5,2.6,-7.5),p+Vector3.new(0,0.2,-1.2)) end end) return "yori"''')); W(waku("12", "8")); time.sleep(1.2); W(vstart()); time.sleep(.3)
            keys([K("Z", "keyDown"), WT(2350), K("Z", "keyUp")]); time.sleep(.5); waku("12", "8"); time.sleep(.5)
            keys([K("Z", "keyDown"), WT(2350), K("Z", "keyUp")]); time.sleep(.8); vstop(TAG + "_yori")
            clua('game:GetService("RunService"):UnbindFromRenderStep("QaYori") return 1')
        elif ba == "cha":
            W(waku()); time.sleep(1.2); W(vstart()); time.sleep(.3)
            for n in range(1, 6):
                waku("12", "8"); time.sleep(.3)
                keys([K("Z", "keyDown"), WT(1000 * (sum(D[:n]) - .12)), K("Z", "keyUp"), K("X", "keyPress"), WT(1350)]); time.sleep(.2)
            vstop(TAG + "_cha")
        elif ba == "ougi":
            server(["SetOugiStock", NAME, "4"]); W(waku("20", "12")); time.sleep(1.2); W(vstart()); time.sleep(.3)
            keys([K("Q", "keyPress"), WT(4300)]); waku("20", "12"); time.sleep(.8)
            keys([K("Q", "keyPress"), WT(4300)]); vstop(TAG + "_ougi")
        elif ba in ("ougiyoko", "ougihiku"):
            # 奥義を別の角度から。カメラは技を出した所に置いたまま
            P = {"ougiyoko": "Vector3.new(30,5,-10)|Vector3.new(0,7,-15)", "ougihiku": "Vector3.new(6,-0.6,10)|Vector3.new(-0.5,6.5,-14)"}[ba].split("|")
            server(["SetMaxKotai", "24"]); server(["SetOugiStock", NAME, "4"]); W(waku("20", "12")); time.sleep(.6)
            W(clua('''local p=game.Players.LocalPlayer.Character.HumanoidRootPart.Position local RS=game:GetService("RunService") pcall(function() RS:UnbindFromRenderStep("QaOu") end) RS:BindToRenderStep("QaOu",Enum.RenderPriority.Last.Value+1,function() workspace.CurrentCamera.CFrame=CFrame.lookAt(p+%s,p+%s) end) return "ou"''' % (P[0], P[1]))); time.sleep(.6)
            W(vstart()); time.sleep(.3); keys([K("Q", "keyPress"), WT(4200)]); vstop(TAG + "_" + ba); clua('game:GetService("RunService"):UnbindFromRenderStep("QaOu") return 1')
        elif ba in ("hashiri", "yoko"):
            if ba == "yoko": server(["SetMaxKotai", "0"]); W(slua('''local c=game.Players.%s.Character local p=c:GetPivot().Position+Vector3.new(%s) local q=RaycastParams.new() q.FilterType=Enum.RaycastFilterType.Include q.FilterDescendantsInstances={workspace.Terrain} local h=workspace:Raycast(p+Vector3.new(0,150,0),Vector3.new(0,-400,0),q) local y=h and h.Position.Y+3.2 or p.Y c:PivotTo(CFrame.lookAt(Vector3.new(p.X,y,p.Z),Vector3.new(p.X,y,p.Z-40))) return string.format("%%.1f %%.1f",p.Y,y)''' % (NAME, os.environ.get("YOKO", "0,0,-55")))); time.sleep(1.2); W(clua(YOKO)); time.sleep(.4)
            W(vstart())
            if ba == "yoko": keys([WT(400), K("W", "keyDown"), WT(4200), K("W", "keyUp"), WT(900)])
            else: keys([WT(500), K("W", "keyDown"), WT(2600), K("D", "keyDown"), WT(800), K("W", "keyUp"), WT(700), K("D", "keyUp"), WT(900), K("Space", "keyPress"), WT(1300)])
            vstop(TAG + "_" + ba)
            if ba == "yoko": clua('local R=game:GetService("RunService") R:UnbindFromRenderStep("QaYoko") R:UnbindFromRenderStep("QaKita") return 1')
    W(ERR())
finally:
    slua('_G.qaHeal=false _G.qaMikata=false return 1'); stop_play(); time.sleep(1.2); W(state()[:60].replace("\n", " "))
