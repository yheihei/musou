# 伊賀4 本山の描画負荷（#446）

2026-12-12、main `2fda31db`、Studio のテストプレイ各1人。開始前に Edit と Rojo 接続を確認。iPhone 14 模擬の横画面（`iphone_14`、Viewport 749×388）、Level01。伊賀3と伊賀4は同じ Studio で順に出撃した。端末実測と4人の確認は残る。

## 拠点ごとの比較

各地点で体込みを先に、体なしを後に測った。各列は30回の平均。CPU とコマはミリ秒、描画は1コマあたりのドローコール数。[測定値](stats.csv) の時間はマイクロ秒。

| 場所（中心から南への距離） | 体込み CPU | コマ | 描画 | 体なし CPU | コマ | 描画 |
|---|---:|---:|---:|---:|---:|---:|
| 伊賀3 本陣 40 | 7.263 | 66.856 | 156.0 | 6.910 | 67.024 | 73.0 |
| 伊賀3 前線の陣 40 | 6.503 | 66.550 | 120.1 | 6.153 | 66.621 | 48.0 |
| 伊賀3 奥曲輪 40 | 7.271 | 66.633 | 95.9 | 6.309 | 66.952 | 81.5 |
| 伊賀3 本丸 40 | 6.757 | 67.349 | 230.3 | 5.052 | 66.848 | 136.3 |
| 伊賀4 鉄砲櫓 40 | 5.096 | 66.756 | 184.0 | 4.794 | 67.053 | 131.9 |
| 伊賀4 鉄砲櫓 69 | 5.222 | 66.789 | 235.5 | 4.712 | 66.614 | 151.0 |
| 伊賀4 鉄砲櫓 85 | 5.379 | 66.991 | 351.0 | 4.583 | 67.004 | 121.0 |

体込みでは伊賀4の描画回数は最大351。描画CPUとコマ時間はどの地点も伊賀3の最大以下だった。体なしの南40だけ、コマ時間が伊賀3の最大を0.029 ms上回った。両ステージとも約15 fpsに揃い、この条件でスマホのフレームレートは推定できない。

### 体なしでの再測定

南40と描画回数の多かった南85で、伊賀4の大物見櫓（Jin 内の MonomiOyagura 3基）、木（Keshiki 内の Mori 3群）、遠景（Enkei）を順に1群ずつクライアントで隠し、毎回戻した。各セルは描画CPU / コマ時間 / 描画回数。CSV の paired40、paired85 に対応する。

| 南 | 全群表示 | 大物見櫓なし | 木なし | 遠景なし | 全群を戻した後 |
|---|---|---|---|---|---|
| 40 | 4.933 / 66.611 / 139 | 4.861 / 66.630 / 139 | 5.064 / 66.526 / 134 | 4.837 / 66.862 / 137 | 4.929 / 66.732 / 137 |
| 85 | 4.728 / 66.843 / 120 | 4.783 / 67.028 / 120 | 4.770 / 66.701 / 117 | 5.001 / 66.584 / 120 | 5.170 / 66.405 / 120 |

全群表示のままでも南40の超過は再現しなかった。木を隠すと描画回数は3〜5減るが、描画CPUは両地点で上がった。敵の体数と景観は維持した。兵の出現数や会話の進行には揺れがあり、南40の Enemies 直下は初回88、再測定112だった。

## 再現手順

Studio で各ステージを別のテストプレイで開始。サーバーのコマンドバーで以下を実行する。伊賀4では先頭の Iga3 を Iga4 に替える。

```luau
local stage = "Iga3"
local d = game.ServerStorage.DebugCommand
local n = game.Players:GetPlayers()[1].Name
print(d:Invoke("Shutsugeki", n, stage))
task.wait(0.5)
for _, k in {"SetEnemyAI", "SetJoninAI", "SetHoshinAI"} do print(d:Invoke(k, false)) end
d:Invoke("SetTouchControls", n, "on")
d:Invoke("SetInputKind", n, "Touch")
if stage == "Iga4" then
    for i = 1, 10 do
        if game.HttpService:JSONDecode(d:Invoke("DumpDankai")).ima == "Chufuku" then break end
        print(d:Invoke("SusumeDankai"))
        task.wait(0.15)
    end
end
```

サーバーで `print(game.ServerStorage.DebugCommand:Invoke("WarpToKyoten", "yhei_hei", "RengoJin"))` を実行。伊賀3は RengoJin、ZensenJin、OkuNaka、Honmaru の順。伊賀4は Yagura へ一度移動する。各地点で次を**クライアント**のコマンドバーに貼り、伊賀4では距離を40、69、85に替える。目線の高さは伊賀3が9、伊賀4が56。移動後2秒、非表示の後0.65秒待ってから標本を取る。

```luau
local distance = 40
local p, c, s = game.Players.LocalPlayer, workspace.CurrentCamera, game.Stats
local eye = p.Character:GetPivot().Position + Vector3.new(0, 6, distance)
local oldType = c.CameraType
c.CameraType = Enum.CameraType.Scriptable
c.Focus = CFrame.new(eye + Vector3.new(0, -7, -40))
c.CFrame = CFrame.lookAt(eye, c.Focus.Position)
local function sample()
    local cpu, frame, draw = 0, 0, 0
    for i = 1, 30 do
        task.wait(0.1)
        cpu += s.RenderCPUFrameTime * 1000
        frame += s.FrameTime * 1000
        draw += s.SceneDrawcallCount
    end
    print(c.CFrame.Position, cpu / 30, frame / 30, draw / 30)
end
task.wait(2)
sample()
local saved = {}
for _, g in {workspace.Enemies, workspace.JoninKotai, p.Character} do
    for _, x in g:GetDescendants() do
        if x:IsA("BasePart") then
            table.insert(saved, {x, "LocalTransparencyModifier", x.LocalTransparencyModifier})
            x.LocalTransparencyModifier = 1
        elseif x:IsA("BillboardGui") then
            table.insert(saved, {x, "Enabled", x.Enabled})
            x.Enabled = false
        end
    end
end
task.wait(0.65)
sample()
for _, v in saved do v[1][v[2]] = v[3] end
c.CameraType = oldType
```

## 段7の木戸から鉄砲櫓まで

段を進めて木戸を開け、測定後に次をサーバーで実行。中の柵からの経路に絞った。通常進行での通しプレイは未確認。

```luau
local d = game.ServerStorage.DebugCommand
for _, id in {"SekiJin", "NakaHayashi", "SakuNaka"} do print(d:Invoke("SetKyotenGun", id, "Mikatagun")) end
print(d:Invoke("SetButaiPosition", "MikataRei", 0, -11600))
print(d:Invoke("MoveButai", "MikataRei", "Yagura"))
for i = 1, 45 do
    for _, v in game.HttpService:JSONDecode(d:Invoke("DumpButai")) do
        if v.id == "MikataRei" then print(v.jotai, v.position[2]) end
    end
    task.wait(0.55)
end
```

令の隊は木戸（Z = -11720）の南 -11717.2 から北 -11723.4 へ進み、櫓前 -11772.5 で交戦した。令本人の Z も -11760.75、-11770.11 と門の北で確認。サーバーとクライアントの MessageError は0。Studio では Missing Head とアセット 203785492 の種類の警告を観測した。

| [櫓前の敵兵](crowd2.jpg) | [敵兵と将のAIを再開した後](crowd4.jpg) |
|---|---|
| ![刃の周囲に集まる敵兵](crowd2.jpg) | ![令と味方兵が刃のいる戦闘に合流](crowd4.jpg) |
