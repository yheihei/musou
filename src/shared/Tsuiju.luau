--!strict
-- 助けた後にパーティのリーダーへ付いてくる人物（#159 の PM判断 2026-11-20。Dankai.luau の tsuiju）の決まり。
-- Roblox に依存しない部分だけを置く。体を出して動かすのは TsuijuService、数値は Config.luau の Tsuiju 節。
--
-- - 付いてくる前は、拠点の中心の近くに、同じ拠点の人物どうしが重ならないよう横へ並んで立つ（tachiOf）
-- - 段が済むか、拠点が味方軍に制圧されたら付いてくる（danDeTsuku・seiatsuDeTsuku）
-- - 追う相手はパーティのリーダー。リーダーがいない・倒れている間は、生きている出撃メンバーの先頭。誰もいなければ待つ（aiteOf）
-- - 相手の後ろの、人物ごとに決まった位置へ歩く（sakiOf）。相手がその場で向きを変えただけでは位置を取り直さない
--   （torinaosuka。取り直すと、相手が回るたびに周りを回ってしまう）
-- - 相手から離れすぎたとき、高さが違いすぎるとき、決まった位置から遠いまま追いつけないときは、相手の近くへ直接移す（utsusuka）

local Config = require("./Config")
local Dankai = require("./Dankai")

local Tsuiju = {}

-- 人物の並び。ban は並びの番号（1 から。相手の後ろの位置を決める）、tachiBan と tachiKazu は、付いてくる前の拠点での
-- 順番と人数（1 から）
export type Hito = {
	id: string,
	teigi: Dankai.Tsuiju,
	ban: number,
	tachiBan: number,
	tachiKazu: number,
}

-- 追う相手の候補（出撃メンバーの順）
export type Kouho = {
	leader: boolean,
	ikiteiru: boolean,
}

-- 段の表の tsuiju から、人物の並びを作る。並びの番号は書いた順、拠点での順番は同じ拠点の中で書いた順
function Tsuiju.narabu(list: { Dankai.Tsuiju }?): { Hito }
	local kazu: { [string]: number } = {}
	local result: { Hito } = {}
	for ban, teigi in list or {} do
		local tachiBan = (kazu[teigi.kyoten] or 0) + 1
		kazu[teigi.kyoten] = tachiBan
		table.insert(result, { id = teigi.id, teigi = teigi, ban = ban, tachiBan = tachiBan, tachiKazu = 0 })
	end
	for _, hito in result do
		hito.tachiKazu = kazu[hito.teigi.kyoten]
	end
	return result
end

-- 付いてくる前に立つ位置。拠点の中心 (cx, cz) から、同じ拠点の tachiKazu 人が中心をはさんで x の向きに TachiKankaku ずつ並ぶ
function Tsuiju.tachiOf(cx: number, cz: number, tachiBan: number, tachiKazu: number): (number, number)
	return cx + (tachiBan - (tachiKazu + 1) / 2) * Config.Tsuiju.TachiKankaku, cz
end

-- 段 danId が済んだら付いてくる人物か
function Tsuiju.danDeTsuku(teigi: Dankai.Tsuiju, danId: string): boolean
	return teigi.dan ~= nil and teigi.dan == danId
end

-- 拠点 kyotenId が軍 gun に制圧されたら付いてくる人物か（味方軍の制圧だけ）
function Tsuiju.seiatsuDeTsuku(teigi: Dankai.Tsuiju, kyotenId: string, gun: string): boolean
	return gun == "Mikatagun" and teigi.seiatsu ~= nil and teigi.seiatsu == kyotenId
end

-- 追う相手の、候補の中の番号。生きているリーダー、いなければ生きている先頭の候補。誰も生きていなければ nil（その場で待つ）
function Tsuiju.aiteOf(kouho: { Kouho }): number?
	local sento: number? = nil
	for index, hito in kouho do
		if hito.ikiteiru then
			if hito.leader then
				return index
			end
			sento = sento or index
		end
	end
	return sento
end

-- 並びの番号 ban の位置の、相手の後ろへの距離と右への距離（左は負）。Narabi の数より後の番号は、1 巡ごとに Retsu だけ
-- 後ろへ下げて同じ並びをくり返す
function Tsuiju.narabiOf(ban: number): (number, number)
	local narabi = Config.Tsuiju.Narabi
	local kazu = #narabi
	local index = (math.max(ban, 1) - 1) % kazu + 1
	local shu = (math.max(ban, 1) - 1) // kazu
	local ichi = narabi[index]
	return ichi.Ushiro + shu * Config.Tsuiju.Retsu, ichi.Yoko
end

-- 相手の位置 (ax, az) と向き (lx, lz)（水平の成分。長さは問わない）から、並びの番号 ban の人物が向かう位置。
-- 向きが取れない（長さ 0）ときは -z を向いているとみなす
function Tsuiju.sakiOf(ax: number, az: number, lx: number, lz: number, ban: number): (number, number)
	local length = math.sqrt(lx * lx + lz * lz)
	if length < 1e-6 then
		lx, lz = 0, -1
	else
		lx, lz = lx / length, lz / length
	end
	local ushiro, yoko = Tsuiju.narabiOf(ban)
	-- 右は、向き (0, -1) のとき (1, 0)
	local rx, rz = -lz, lx
	return ax - lx * ushiro + rx * yoko, az - lz * ushiro + rz * yoko
end

-- 向かう位置を取り直すか。(dx, dz) は、前に位置を決めたときからの相手の水平の動き
function Tsuiju.torinaosuka(dx: number, dz: number): boolean
	return math.sqrt(dx * dx + dz * dz) > Config.Tsuiju.Torinaoshi
end

-- 歩くか。(dx, dz) は向かう位置までの水平の差。Tochaku より近ければ着いたとみなして歩かない
function Tsuiju.arukuka(dx: number, dz: number): boolean
	return math.sqrt(dx * dx + dz * dz) > Config.Tsuiju.Tochaku
end

-- 向かう位置から遅れているか。kyori は向かう位置までの水平の距離
function Tsuiju.okureteiru(kyori: number): boolean
	return kyori > Config.Tsuiju.OkureKyori
end

-- 相手の近くへ直接移すか。kyori は相手までの水平の距離、takasa は相手との高さの差（符号は問わない）、
-- okureByo は向かう位置から遅れたまま（okureteiru）続いた秒数
function Tsuiju.utsusuka(kyori: number, takasa: number, okureByo: number): boolean
	local params = Config.Tsuiju
	return kyori > params.UtsusuKyori or math.abs(takasa) > params.UtsusuTakasa or okureByo >= params.OkureByo
end

return Tsuiju
