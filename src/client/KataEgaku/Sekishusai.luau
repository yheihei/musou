--!strict
-- 石舟斎（甲賀3 の敵将の剣士）の型の見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す（形と道具は KataEgakuDogu.luau。
-- 呼ぶのは KataEnshutsuController で、種類で引くだけ）。描くだけで、判定・ダメージ・予兆の印には触らない。
--
-- - MutoDori（大典太乱舞）: 操作の石舟斎の奥義と同じ仕組み（MutoDoriController）に、将の体と型の秒を渡して描く。輪郭の輪は予備動作の
--   間に広がり、連斬の間は腰と腕の骨もそちらが書く
-- 通常 3 段とチャージ（大回転）の跡は型の So の筆（FudeSo）が描く

local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local MutoDoriController = require(script.Parent.Parent.Controllers.MutoDoriController)
local ActionState = require(game:GetService("ReplicatedStorage").Shared.ActionState)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 最初の判定を、操作の奥義と同じ打ち上げの弧で描く（見た目だけ。サーバーの判定は型のまま、のけぞり）
local function mitameNo(timeline: ActionState.Timeline): ActionState.Timeline
	local hits = timeline.Hits
	if not hits or not hits[1] then
		return timeline
	end
	local utsushi, narabi, saisho = table.clone(timeline), table.clone(hits), table.clone(hits[1])
	saisho.Reaction = "Launch"
	narabi[1] = saisho
	utsushi.Hits = narabi
	return utsushi
end

return {
	MutoDori = {
		hajime = function(_dogu: Dogu, bamen: Bamen)
			local kai = MutoDoriController.hajimeru(bamen.model, bamen.jotai.at, mitameNo(bamen.timeline))
			if kai then
				table.insert(bamen.jotai.kesu, function()
					MutoDoriController.tomeru(kai)
				end)
			end
		end,
		-- 締めの一撃だけ、近くのプレイヤーのカメラを揺らす
		atari = function(dogu: Dogu, bamen: Bamen, ban: number, kazu: number)
			if ban == kazu then
				dogu.shime(bamen.def, bamen.root.Position, bamen.hankei)
			end
		end,
	},
} :: { [string]: KataEgakuDogu.Egakite }
