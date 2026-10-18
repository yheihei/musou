--!strict
-- テストプレイ（F5）か実行（F8）を始めると、合成した刃の骨と R15 を出現地点の前に並べ、往路と復路を交互に流す。
-- スクリプトから AnimationRigData:LoadFromModel が呼べないときは往路だけを流す（復路はコマンドバーで MeshyRig.demo()）。
-- 取り込んだモデル（workspace.Jin）で比べるときは、コマンドバー（サーバー表示）で orai・fukuro・hikaku を呼ぶ（見本は片づく）

local ServerStorage = game:GetService("ServerStorage")

local MeshyRig = require(ServerStorage:WaitForChild("MeshyRig"))

local ok, result = pcall(MeshyRig.demo)
print(`[MeshyRig] {if ok then result else "見本を流せなかった: " .. tostring(result)}`)
