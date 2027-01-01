--!strict
-- 待たずに攻める部隊（配置の matanai）が、閉じた門の手前で開くのを待つ決まり（#705）。Roblox に依存しない計算だけを置く。
-- 判断に使うのは Hoshin.decide、入力を集めるのは HoshinService
local Config = require("./Config")
local Gun = require("./Gun")
local Mon = require("./Mon")

-- 閉じた門の手前。temae は門の手前の、自分の軍の拠点、saki は門の先の、相手の軍の拠点、position は並んで待つ位置。
-- semeru は、出撃メンバーが先の拠点を攻めている（もうすぐ開く）門か
export type Mae = {
	temae: string,
	saki: string,
	position: { x: number, z: number },
	semeru: boolean?,
}

-- 閉じた門（MonService.tojitaOf の形のうち、計算に使う分）。tojiTomeru は閉じている間止める軍
export type Tojita = Mon.Kabe & {
	kyotenA: string,
	kyotenB: string,
	tojiTomeru: { Gun.Gun }?,
}

-- 戦線の隊。sensen は攻める先の並び
export type Tai = { id: string, sensen: { string } }

-- 拠点の今の軍・中心・攻められているか（中心の無い拠点は、待つ所に使わない）
export type Kyoten = { gun: Gun.Gun, x: number, z: number, kogeki: boolean }

local MonMae = {}

-- 戦線の並び sensen のうち、軍 gun の物でない最初の拠点（次に攻める先）。無ければ nil
function MonMae.sakiOf(sensen: { string }, kyoten: { [string]: Kyoten }, gun: Gun.Gun): string?
	for _, id in sensen do
		local ima = kyoten[id]
		if ima and ima.gun ~= gun then
			return id
		end
	end
	return nil
end

-- 軍 gun の隊 tai が待てる門の並びと、出撃メンバーが攻めている門の先の拠点（次の呼び出しに semeruMae で渡す）。
-- - 待てるのは、その軍を止める閉じた門のうち、片側が自分の軍、反対側が相手の軍の拠点の物だけ
-- - 待つ位置は門の手前 MonMaeKyori。次に攻める先がその門の先の隊が前、ほかの隊はその後ろで、どちらも tachi の中の ID の順に
--   MonMaeKan おき
-- - 1 度攻めた門は、開くか、ほかの門が攻められるまで、攻めている門のまま（拠点の範囲を出入りするたびに、隊を引き返させない）
function MonMae.listOf(
	tai: Tai,
	tachi: { Tai },
	gun: Gun.Gun,
	kyoten: { [string]: Kyoten },
	tojita: { Tojita },
	semeruMae: string?
): ({ Mae }, string?)
	local result: { Mae } = {}
	local semeru: string? = nil
	for _, mon in tojita do
		local temae, saki = mon.kyotenA, mon.kyotenB
		if kyoten[temae] and kyoten[temae].gun ~= gun then
			temae, saki = saki, temae
		end
		local mae, oku = kyoten[temae], kyoten[saki]
		if not mae or not oku or mae.gun ~= gun or oku.gun == gun or not table.find(mon.tojiTomeru or {}, gun) then
			continue
		end
		if oku.kogeki and (not semeru or semeruMae == saki) then
			semeru = saki
		end
		local sento = MonMae.sakiOf(tai.sensen, kyoten, gun) == saki
		local jun, sentoSu = 0, 0
		for _, hoka in tachi do
			local hokaSento = MonMae.sakiOf(hoka.sensen, kyoten, gun) == saki
			if hokaSento then
				sentoSu += 1
			end
			if hokaSento == sento and hoka.id < tai.id then
				jun += 1
			end
		end
		if not sento then
			jun += math.max(sentoSu, 1)
		end
		local x, z = Mon.temaeOf(mon, mae.x, mae.z, Config.Hoshin.MonMaeKyori + Config.Hoshin.MonMaeKan * jun)
		table.insert(result, { temae = temae, saki = saki, position = { x = x, z = z } })
	end
	semeru = semeru or semeruMae
	for _, mae in result do
		mae.semeru = if mae.saki == semeru then true else nil
	end
	return result, semeru
end

-- 並び list から、隊が待つ門を選ぶ。出撃メンバーが先の拠点を攻めている門（semeru）があればそれ、無ければ、自分の戦線の次の拠点 saki を
-- 塞ぐ門。手前の拠点へたどれない（reach に無い）門は選ばない。無ければ nil
function MonMae.erabu(list: { Mae }?, saki: string?, reach: { [string]: any }): Mae?
	local jibun: Mae? = nil
	for _, mae in list or {} do
		if reach[mae.temae] then
			if mae.semeru then
				return mae
			end
			if mae.saki == saki then
				jibun = mae
			end
		end
	end
	return jibun
end

return MonMae
