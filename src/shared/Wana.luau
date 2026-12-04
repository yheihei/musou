--!strict
-- 敵の罠（#270 の PM判断 2026-12-04 13:20。伊賀3 の確定の「敵の罠」）。罠 = 地域 + 壊せる置物。Roblox の API は使わない。
-- 動かすのは WanaService、値は Config.luau の Wana 節。
--
-- - 地域は配置の大火計地域（Haichi.luau の daikakeiChiiki の id）。発動の効果は今ある秘計（hikei）を敵軍の側で、地域の中心で使う
--   （HikeiService.useAt。予兆・知らせは秘計の入口のまま。敵軍の大火計は 2 秒の予兆。#269）
-- - 置物は地域の外に置く（okimono は地域の中心からのずれ。地域の中に置くと、壊しに近づくだけで発動する。check で確かめる）
-- - 置物が残っている（kakatte）間に、味方軍の部隊か操作キャラが地域の外から入る = 発動してかかった（味方の士気 −ShikiKakaru）。
--   置物が戻った時に地域の中にいた者ではかからない（一度出て入り直せばかかる。#275）
-- - 地域で使う秘計は地域の形で効く（HikeiService.useAt に地域を渡す。#275）: 大火計は地域を焼く、落石は道を塞がずに地域へ石を
--   落とす（石のダメージだけ）、爆破罠は地域の中心で爆ぜる。どれも 2 秒の予兆（地域の枠の点滅）と知らせの後に当たる
-- - 置物の近く（KowasuKyori）の味方軍の部隊（兵数 × DamagePerHei）と操作キャラ（人数 × DamagePerPlayer）が置物を削り、
--   耐久が 0 = 外した（味方の士気 +ShikiHazusu）
-- - 掛け直し: 罠の掛け手（kakete。おえん）が生きている間は、外した・発動した罠の置物が ModoruByo 秒で戻る。掛け手が倒れたら
--   戻らない（戻る時刻も捨てる）
-- - 罠ごとの専用の処理は書かない。足すときはこの表の行だけ

local Config = require("./Config")

export type Teigi = {
	id: string,
	-- 画面の名前（置物の札・知らせ）
	name: string,
	-- 発動する秘計の ID（Daikakei・Rakuseki・Bakuhawana。地域の形で効く。#275）
	hikei: string,
	-- 地域（配置の大火計地域の id）
	chiiki: string,
	-- 置物の場所。地域の中心からのずれ（スタッド。x は東、z は南が +）
	okimono: { x: number, z: number },
}

export type StageTeigi = {
	-- 掛け直す将のキャラクター ID（配置の部隊の上忍）。省くと掛け直さない
	kakete: string?,
	list: { Teigi },
}

export type Jotai = {
	-- 置物が残っている（罠が掛かっている）か
	kakatte: boolean,
	taikyu: number,
	-- 戻る時刻（掛け直しを待つ間だけ）
	modoruAt: number?,
	-- 前の見回りで地域の中にいた者（部隊 ID・操作キャラの ID。#275。外から入った時だけかける）
	naka: { [string]: boolean },
}

export type Dekigoto = "Hazureta" | "Kakatta" | "Modotta"

export type Nyuryoku = {
	now: number,
	dt: number,
	-- 置物の近くの味方軍の兵数と操作キャラの人数
	heisu: number,
	ninzu: number,
	-- 地域の中にいる味方軍の部隊と操作キャラ（ID の集まり。#275）
	naka: { [string]: boolean },
	-- 掛け手が生きているか
	kaketeIkiteru: boolean,
}

local Wana = {}

local definitions: { [string]: StageTeigi } = {
	Iga3 = {
		kakete = "KariOen",
		list = {
			-- 火の堀（大手門の前。大火計地域 D2）。置物は堀の東の外
			{ id = "HiNoHori", name = "火の堀", hikei = "Daikakei", chiiki = "D2", okimono = { x = 45, z = 8 } },
			-- 油の沢（本陣から東の沢へ向かう道の上。地域 D3。沢の拠点の外。#275）。置物は道の北の外
			{ id = "AburaNoSawa", name = "油の沢", hikei = "Daikakei", chiiki = "D3", okimono = { x = 0, z = -40 } },
			-- 落石（本陣から西の竹林へ向かう斜面の道。地域 D4。道を塞がず石のダメージだけ。#275）。置物は道の北の外
			{ id = "Rakuseki", name = "落石", hikei = "Rakuseki", chiiki = "D4", okimono = { x = 0, z = -40 } },
			-- 爆破罠（二の丸門の下、大手曲輪の側。地域 D5。地域の中心で爆ぜる。#275）。置物は地域の東の外
			{ id = "Bakuha", name = "爆破罠", hikei = "Bakuhawana", chiiki = "D5", okimono = { x = 35, z = 0 } },
		},
	},
}

Wana.definitions = definitions

function Wana.get(stageId: string?): StageTeigi?
	return if stageId then definitions[stageId] else nil
end

function Wana.shoki(): Jotai
	return { kakatte = true, taikyu = Config.Wana.Taikyu, modoruAt = nil, naka = {} }
end

-- 1 回の見回りで罠を進める。起きたことを返す（無ければ nil）。jotai を書き換える
function Wana.susumeru(jotai: Jotai, nyuryoku: Nyuryoku, params: Config.WanaSection?): Dekigoto?
	local p = params or Config.Wana
	-- 外から地域に入った者がいるか（前の見回りで中にいなかった者が今は中にいる）。置物が戻った時に中にいた者は数えない
	local mae = jotai.naka
	jotai.naka = table.clone(nyuryoku.naka)
	local haitta = false
	for id in nyuryoku.naka do
		if not mae[id] then
			haitta = true
			break
		end
	end
	if not nyuryoku.kaketeIkiteru then
		jotai.modoruAt = nil
	end
	if not jotai.kakatte then
		local modoruAt = jotai.modoruAt
		if modoruAt and nyuryoku.now >= modoruAt then
			jotai.kakatte = true
			jotai.taikyu = p.Taikyu
			jotai.modoruAt = nil
			return "Modotta"
		end
		return nil
	end
	local function hazusu()
		jotai.kakatte = false
		jotai.taikyu = 0
		jotai.modoruAt = if nyuryoku.kaketeIkiteru then nyuryoku.now + p.ModoruByo else nil
	end
	if haitta then
		hazusu()
		return "Kakatta"
	end
	local damage = (nyuryoku.heisu * p.DamagePerHei + nyuryoku.ninzu * p.DamagePerPlayer) * nyuryoku.dt
	if damage > 0 then
		jotai.taikyu = math.max(0, jotai.taikyu - damage)
		if jotai.taikyu <= 0 then
			hazusu()
			return "Hazureta"
		end
	end
	return nil
end

-- 置物が地域の外か（地域の中心からのずれ okimono が、大きさ sizeX × sizeZ の地域の縁より外。向きは回さない）
function Wana.sotoKa(teigi: Teigi, sizeX: number, sizeZ: number): boolean
	return math.abs(teigi.okimono.x) > sizeX / 2 or math.abs(teigi.okimono.z) > sizeZ / 2
end

return Wana
