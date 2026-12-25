--!strict
-- 型の見た目を、操作キャラの技と同じ筆の一筆で描く描き手（#614。今は味方の令・餡音・紫苑の通常とチャージ）。種類（型の Enshutsu の
-- Kind）→ 描き手の表を返す。形と道具は KataEgakuDogu.luau、呼ぶのは KataEnshutsuController（種類で引くだけ）。描くだけで、判定・
-- ダメージ・予兆には触らない。前はサーバーの仮の見た目（当たる範囲の薄い箱）だった。
--
-- - 何をどこへ描くかは、型の定義（Config）の Enshutsu の So に層で書く。層の欄は操作キャラの技と同じ（WazaMitameSoDef）で、使える
--   種類 Shu は Fude・Obi・Kami。描くのは KataFude。人物・ステージの分岐は書かない（見た目を足す時は型に層を書く）
-- - 層は、合わせる判定（Hit）の時刻より Hayame 秒早く描き始める。描き始めた帯は、描いた所に残って消える（体には付いて動かない）
-- - ほかの描き手は下忍の頭より上に描くが、筆は刃の跡なので、切っ先の高さ（層の Takasa）に合わせる
-- - 層の秒は型の速さ（KataHayasa）では縮めない。速さが 1 でない人物の型に使う時は、短い段の次と重ならないかを見る

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataFude = require(script.Parent.Parent.KataFude)

-- 描き始める時刻を過ぎてから知った層を、出し始める遅れの上限（秒。WazaEgaku/KataWaza と同じ）
local OKURE = 0.25

type Ban = {
	-- 描き始める時刻と、片付ける時刻（型を出し始めてからの秒）
	at: number,
	owari: number,
	egaki: KataFude.Egaki,
	deta: boolean,
	kieta: boolean,
}

local function hajime(dogu: KataEgakuDogu.Dogu, bamen: KataEgakuDogu.Bamen)
	local def = bamen.def
	local sos = def.So
	if not sos then
		return
	end
	local hits = ActionState.hits(bamen.timeline)
	local list: { Ban } = {}
	for _, so in sos do
		local hit = hits[so.Hit]
		if not hit then
			continue
		end
		local egaki = KataFude.egakiOf(dogu, so, hit.at, dogu.iroOf(so.Iro or def.Iro), dogu.iroOf(so.Iro2 or def.Iro2))
		if egaki then
			local at = math.max(hit.at - (so.Hayame or 0), 0)
			-- 輪（Kami）は Hayame があっても判定の時刻から広がるので、片付けも判定の時刻から数える
			local owari = math.max(at, hit.at) + so.Nobi + so.Nokori
			table.insert(list, { at = at, owari = owari, egaki = egaki, deta = false, kieta = false })
		end
	end
	local function kesu(ban: Ban)
		if not ban.kieta then
			ban.kieta = true
			ban.egaki.kesu()
		end
	end
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		for _, ban in list do
			if ban.kieta then
				continue
			end
			if t >= ban.owari then
				kesu(ban)
				continue
			end
			if not ban.deta and t >= ban.at then
				ban.deta = true
				if t - ban.at > OKURE then
					kesu(ban)
					continue
				end
				ban.egaki.atari(root, ashimoto, 1, 1)
			end
			if ban.egaki.koshin then
				ban.egaki.koshin(t, root, ashimoto)
			end
		end
	end
	-- 型の途中で止まった時・体が消えた時は、KataEnshutsuController がここを呼ぶ
	table.insert(bamen.jotai.kesu, function()
		for _, ban in list do
			kesu(ban)
		end
	end)
end

return { FudeSo = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
