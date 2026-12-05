--!strict
-- サーバーが置き、誰かが近づく物の場所の一覧（#282 の PM判断 2026-12-05 02:06「サーバーが置く物が全部、そのステージの
-- 通れる範囲の中」）。道の障壁（MichiShoheki.luau）は、この場所が拠点と道の中に無ければ足場で範囲へ入れる
-- （Nyuryoku.okimono）。Roblox の API は使わない。
--
-- - 兵器（Heiki.luau。守りに来る・壊しに来る部隊と操作キャラが近づく）。区画の中心から
-- - 罠の置物（Wana.luau。壊しに近づく）。罠の地域（大火計地域）の中心から
-- - 拠点の中心からずれて出る将（配置の deruZure）。拠点の中心から。ずれの無い部隊は拠点の中心に出るので並べない
-- - 段の効果で秘計を使う場所（Dankai.luau の HikeiTsukau の ichi。伏兵が潜む。#320）。拠点の中心から。伊賀3 の於兎の
--   伏兵は窮地（#339）に置き換えたので、今この効果を使うステージは無い。窮地の伏兵は囲む将のそば（将が立てる所）に出るので
--   並べない
-- - 櫓（Heiki.yaguraListOf）は並べない。投石機の働きで崩すだけで、誰も近づかない（城の壁の線の一部）
-- - ステージごとの分岐は書かない。置く物の表に行を足せば、ここにも並ぶ
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local Heiki = require("./Heiki")
local Wana = require("./Wana")

-- moto は場所の基準。Kukaku は区画の中心、Kyoten は拠点 ref の中心、Chiiki は大火計地域 ref の中心。x は東、z は南が +
export type Moto = "Kukaku" | "Kyoten" | "Chiiki"
export type Basho = { id: string, moto: Moto, ref: string?, x: number, z: number }
export type Point = { x: number, z: number }

local Okiba = {}

function Okiba.listOf(stageId: string): { Basho }
	local list: { Basho } = {}
	for _, teigi in Heiki.listOf(stageId) do
		table.insert(list, { id = `Heiki:{teigi.id}`, moto = "Kukaku", x = teigi.x, z = teigi.z })
	end
	local wana = Wana.get(stageId)
	for _, teigi in if wana then wana.list else {} do
		table.insert(
			list,
			{ id = `Wana:{teigi.id}`, moto = "Chiiki", ref = teigi.chiiki, x = teigi.okimono.x, z = teigi.okimono.z }
		)
	end
	local haichi = Haichi.get(stageId)
	for _, butai in if haichi then haichi.butai else {} do
		local zure = butai.deruZure
		if zure then
			table.insert(list, { id = `Deru:{butai.id}`, moto = "Kyoten", ref = butai.kyoten, x = zure.x, z = zure.z })
		end
	end
	local dankai = Dankai.get(stageId)
	for _, dan in if dankai then dankai.dan else {} do
		for _, koka in dan.koka or {} do
			local ichi = koka.ichi
			if ichi then
				table.insert(list, {
					id = `Koka:{dan.id}:{koka.hikei or koka.shurui}`,
					moto = "Kyoten",
					ref = ichi.kyoten,
					x = ichi.zure.x,
					z = ichi.zure.z,
				})
			end
		end
	end
	return list
end

-- 場所を、基準の中心（kukaku・kyotenOf・chiikiOf が返す。同じ座標系）に足して返す。基準の中心が引けない場所は mondai に
-- 文で返す
function Okiba.resolve(
	list: { Basho },
	kukaku: Point,
	kyotenOf: (string) -> Point?,
	chiikiOf: (string) -> Point?
): ({ { id: string, x: number, z: number } }, { string })
	local result = {}
	local mondai = {}
	for _, basho in list do
		local center: Point? = if basho.moto == "Kukaku"
			then kukaku
			elseif basho.moto == "Kyoten" and basho.ref then kyotenOf(basho.ref)
			elseif basho.moto == "Chiiki" and basho.ref then chiikiOf(basho.ref)
			else nil
		if not center then
			table.insert(mondai, `置物 {basho.id} の基準（{basho.moto} {basho.ref or ""}）が無い`)
			continue
		end
		table.insert(result, { id = basho.id, x = center.x + basho.x, z = center.z + basho.z })
	end
	return result, mondai
end

return Okiba
