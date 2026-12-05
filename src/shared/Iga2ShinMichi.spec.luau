--!strict
-- 伊賀2 の新しい配置（Iga2Shin）の目印の位置（Haichi.luau の shikenMejirushi）で、道の障壁（MichiShoheki.luau。#154 の
-- PM判断 2026-11-21、本人「通路は通路以外通れないように塀をたてて」）の通れる範囲を作り、位置だけで決まることを確かめる。
-- つながりの道を行き来でき、拠点の戦う広さを削らず、門の壁は口の所だけで横切り、兵站だけのつながりには通路ができず、
-- 近道が無いこと。Studio の歩きと戦いの確かめの代わりにはしない
local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local Hoshin = require("./Hoshin")
local MichiShoheki = require("./MichiShoheki")
local OiteMugen = require("./OiteMugen")
local Rakuseki = require("./Rakuseki")
local Stages = require("./Stages")
local Tsuiju = require("./Tsuiju")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi

local function nyuryoku(): MichiShoheki.Nyuryoku
	local kyoten = {}
	for id, item in mejirushi.kyoten do
		table.insert(kyoten, { id = id, x = item.x, z = item.z, sizeX = item.sizeX, sizeZ = item.sizeZ })
	end
	table.sort(kyoten, function(a, b)
		return a.id < b.id
	end)
	local tsunagari = {}
	for _, item in mejirushi.tsunagari do
		table.insert(tsunagari, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = item.keiyuten })
	end
	local shutsugeki = {}
	for index, chiten in mejirushi.shutsugekiChiten or {} do
		table.insert(shutsugeki, { id = tostring(index), x = chiten.x, z = chiten.z })
	end
	local rakuseki = {}
	for _, chiten in mejirushi.rakusekiChiten do
		table.insert(
			rakuseki,
			{ id = chiten.id, kyotenA = chiten.kyotenA, kyotenB = chiten.kyotenB, x = chiten.x, z = chiten.z }
		)
	end
	return { kyoten = kyoten, tsunagari = tsunagari, shutsugeki = shutsugeki, taihi = {}, rakuseki = rakuseki }
end

local hani = MichiShoheki.build(nyuryoku())
local FUCHI = Config.MichiShoheki.KotaiFuchi

-- つながりの道筋（拠点の中心 → 経由点 → 相手の拠点の中心）
local function michisujiOf(item: Haichi.TsunagariIchi): { MichiShoheki.Point }
	local a, b = mejirushi.kyoten[item.kyotenA], mejirushi.kyoten[item.kyotenB]
	local points = { { x = a.x, z = a.z } }
	for _, point in item.keiyuten do
		table.insert(points, { x = point.x, z = point.z })
	end
	table.insert(points, { x = b.x, z = b.z })
	return points
end

test(
	"道の障壁を使うのは、伊賀1 の区画のステージと伊賀2 の新しい配置と伊賀3（#282。試験用ステージは今までどおり）",
	function()
		for id, stage in Stages.definitions do
			local tsukau = stage.kukaku == "Iga1" or id == "Iga2Shin" or id == "Iga3"
			expect(stage.michiShoheki == true).toBe(tsukau)
		end
	end
)

test(
	"つながりの道は、道筋の上のどこも範囲の中で、拠点の間を歩いて行き来できる",
	function()
		-- 13 本に、八の砦 → 七の砦の抜け道（#334）
		expect(#mejirushi.tsunagari).toBe(14)
		for _, item in mejirushi.tsunagari do
			local points = michisujiOf(item)
			for index = 1, #points - 1 do
				local p, q = points[index], points[index + 1]
				for step = 0, 20 do
					local t = step / 20
					local x, z = p.x + (q.x - p.x) * t, p.z + (q.z - p.z) * t
					expect(MichiShoheki.contains(hani, x, z, FUCHI)).toBe(true)
				end
			end
			-- 道筋をそのままたどれる（壁を回り込む必要が無い）
			local first = points[1]
			local nokori = {}
			for index = 2, #points do
				table.insert(nokori, points[index])
			end
			expect(MichiShoheki.route(hani, first.x, first.z, nokori, FUCHI)).toEqual(nokori)
		end
	end
)

test(
	"拠点の範囲は四隅まで通れる（戦う広さを削らない）。出撃地点も範囲の中",
	function()
		for _, item in mejirushi.kyoten do
			for _, kado in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 }, { 0, 0 } } do
				local x = item.x + kado[1] * (item.sizeX / 2 - 1)
				local z = item.z + kado[2] * (item.sizeZ / 2 - 1)
				expect(MichiShoheki.contains(hani, x, z, 0)).toBe(true)
			end
		end
		for _, chiten in mejirushi.shutsugekiChiten or {} do
			expect(MichiShoheki.contains(hani, chiten.x, chiten.z, FUCHI)).toBe(true)
		end
	end
)

test(
	"門の壁の線を範囲が横切るのは、門の口の幅の中だけ（口の外では壁の端が範囲に入らない）",
	function()
		for _, mon in mejirushi.mon or {} do
			local han = mon.haba / 2
			for x = -400, 400, 2 do
				local naka = MichiShoheki.contains(hani, x, mon.z, 0)
				if math.abs(x - mon.x) <= han - 1 then
					-- 口の中は通れる
					expect(naka).toBe(true)
				elseif math.abs(x - mon.x) >= han + 1 then
					-- 同じ壁に並ぶ別の門の口（三の門と抜け道の門。#334）の中は、その門の番で確かめる
					local betsu = false
					for _, tonari in mejirushi.mon or {} do
						betsu = betsu
							or (
								tonari.id ~= mon.id
								and tonari.z == mon.z
								and math.abs(x - tonari.x) < tonari.haba / 2 + 1
							)
					end
					if naka and not betsu then
						error(`{mon.id} の壁の線 (x {x}, z {mon.z}) が口の外で範囲に入っている`)
					end
				end
			end
		end
	end
)

test(
	"兵站だけのつながりには通路ができない。開かない門 (-120, 0) とその南北は範囲の外",
	function()
		for _, item in haichi.heitanTsunagari or {} do
			for _, point in item.keiyuten or {} do
				expect(MichiShoheki.contains(hani, point.x, point.z, 0)).toBe(false)
			end
		end
		for _, z in { -30, 0, 30, 200 } do
			expect(MichiShoheki.contains(hani, -120, z, 0)).toBe(false)
		end
		-- 一の砦から八の砦へ、三の砦から八の砦へは、まっすぐ歩けない（範囲の外を通る）
		local function soto(ax: number, az: number, bx: number, bz: number): boolean
			for step = 1, 39 do
				local t = step / 40
				if not MichiShoheki.contains(hani, ax + (bx - ax) * t, az + (bz - az) * t, 0) then
					return true
				end
			end
			return false
		end
		local k = mejirushi.kyoten
		expect(soto(k.Toride1.x, k.Toride1.z, k.Toride8.x, k.Toride8.z)).toBe(true)
		expect(soto(k.Toride3.x, k.Toride3.z, k.Toride8.x, k.Toride8.z)).toBe(true)
		-- 段を飛ばす斜めの近道も無い（味方拠点から五の砦・八の砦、四の砦から六の砦）
		expect(soto(k.MikataKyoten.x, k.MikataKyoten.z, k.Toride8.x, k.Toride8.z)).toBe(true)
		expect(soto(k.MikataKyoten.x, k.MikataKyoten.z, k.Toride5.x, k.Toride5.z)).toBe(true)
		expect(soto(k.Toride4.x, k.Toride4.z, k.Toride6.x, k.Toride6.z)).toBe(true)
		-- 八の砦 → 七の砦は、抜け道（#334）で歩ける（抜け道の門が開くまでは扉が塞ぐ。下の検査）
		expect(soto(k.Toride8.x, k.Toride8.z, k.Toride7.x, k.Toride7.z)).toBe(false)
		-- 抜け道から東の道へ（六の砦）と、三の砦から七の砦への近道は無い
		expect(soto(k.Toride8.x, k.Toride8.z, k.Toride6.x, k.Toride6.z)).toBe(true)
		expect(soto(k.Toride3.x, k.Toride3.z, k.Toride7.x, k.Toride7.z)).toBe(true)
	end
)

test("別のつながりの道どうしが、拠点の外で重なる近道は無い", function()
	expect(MichiShoheki.chikamichiOf(hani)).toEqual({})
end)

test(
	"独立した軍団の 4 人と部隊は、段ごとの持ち場から次の目標の持ち場へ、範囲の中だけを通って歩いて行ける（#197 の本人の依頼 2026-11-24。直接は移さない）",
	function()
		-- 段の順に、いる拠点 → 目指す拠点（Dankai.luau の gunMokuhyo。救出の段はどちらの砦が先でも）
		local susumi = {
			{ "MikataKyoten", "Toride3" },
			{ "MikataKyoten", "Toride4" },
			{ "Toride3", "MikataKyoten" },
			{ "Toride4", "MikataKyoten" },
			{ "Toride3", "Toride4" },
			{ "Toride4", "Toride3" },
			{ "Toride3", "Toride5" },
			{ "Toride4", "Toride5" },
			{ "Toride5", "Toride7" },
			{ "Toride5", "Toride6" },
			{ "Toride6", "Toride7" },
			{ "Toride7", "DasshutsuChi" },
		}
		for _, pair in susumi do
			local kara, made = mejirushi.kyoten[pair[1]], mejirushi.kyoten[pair[2]]
			expect(kara ~= nil and made ~= nil).toBe(true)
			for ban = 1, 4 do
				local fx, fz = Tsuiju.mokuhyoIchiOf(kara.x, kara.z, ban, 4)
				local tx, tz = Tsuiju.mokuhyoIchiOf(made.x, made.z, ban, 4)
				-- 持ち場は範囲の中（寄せ直さなくてよい）
				expect(MichiShoheki.contains(hani, fx, fz, FUCHI)).toBe(true)
				expect(MichiShoheki.contains(hani, tx, tz, FUCHI)).toBe(true)
				-- 部隊のデータの道筋（ButaiService.setMokutekichi が引くのと同じ直し方）は、持ち場で終わり、どの区間も範囲の中
				local michi = MichiShoheki.route(hani, fx, fz, { { x = tx, z = tz } }, FUCHI)
				expect(#michi >= 1).toBe(true)
				local saigo = michi[#michi]
				expect(math.abs(saigo.x - tx) < 1e-6 and math.abs(saigo.z - tz) < 1e-6).toBe(true)
				local px, pz = fx, fz
				for _, point in michi do
					for step = 0, 40 do
						local t = step / 40
						local x, z = px + (point.x - px) * t, pz + (point.z - pz) * t
						if not MichiShoheki.contains(hani, x, z, 0) then
							error(
								`{pair[1]} → {pair[2]} の {ban} 人目の道筋が ({x}, {z}) で範囲の外へ出る`
							)
						end
					end
					px, pz = point.x, point.z
				end
				-- 人物の歩き（次に歩く点を順にたどる）も、壁を回り込んで持ち場へ着く
				local hx, hz = fx, fz
				local tsuita = false
				for _ = 1, 400 do
					local nx, nz = MichiShoheki.nextPoint(hani, hx, hz, tx, tz)
					local dx, dz = nx - hx, nz - hz
					local nagasa = math.sqrt(dx * dx + dz * dz)
					if nagasa < 1e-6 then
						break
					end
					local ho = math.min(nagasa, 8)
					hx, hz = hx + dx / nagasa * ho, hz + dz / nagasa * ho
					if math.abs(hx - tx) < 1 and math.abs(hz - tz) < 1 then
						tsuita = true
						break
					end
				end
				if not tsuita then
					error(
						`{pair[1]} → {pair[2]} の {ban} 人目の歩きが持ち場へ着かない（({hx}, {hz}) で止まった）`
					)
				end
			end
		end
	end
)

--------------------------------------------------------------------------------------------------------------------
-- 八の砦 → 七の砦の抜け道と落石地点（#334。本人の依頼 2026-12-05「終盤に8の砦の増援を遠回りさせるようなところに落石地点」）
--------------------------------------------------------------------------------------------------------------------

local NUKE = Haichi.pairKey("Toride8", "Toride7")
local R1 = mejirushi.rakusekiChiten[1]

-- 落石地点 R1 に落とした岩の並び（RakusekiService の narabiOf と同じ形。並ぶ向きは、区間の両端の拠点の中心を結ぶ向きに直角。
-- 左右の岩の外の端まで 11 + 10 / 2、真ん中の岩の太さ 14）
local function iwaNoNarabi(): MichiShoheki.Shikaku
	local a, b = mejirushi.kyoten[R1.kyotenA], mejirushi.kyoten[R1.kyotenB]
	local dx, dz = b.x - a.x, b.z - a.z
	local nagasa = math.sqrt(dx * dx + dz * dz)
	return {
		id = `Fusagi:{R1.id}`,
		kind = "Fusagi",
		x = R1.x,
		z = R1.z,
		ux = dz / nagasa,
		uz = -dx / nagasa,
		hu = 16,
		hv = 7,
		ref = R1.id,
	}
end

local function nagasaOf(fx: number, fz: number, michi: { MichiShoheki.Point }): number
	local total, px, pz = 0, fx, fz
	for _, point in michi do
		total += math.sqrt((point.x - px) ^ 2 + (point.z - pz) ^ 2)
		px, pz = point.x, point.z
	end
	return total
end

-- 道筋のどこかが、拠点 id の範囲の中を通るか
local function tooru(fx: number, fz: number, michi: { MichiShoheki.Point }, id: string): boolean
	local item = mejirushi.kyoten[id]
	local px, pz = fx, fz
	for _, point in michi do
		for step = 0, 40 do
			local t = step / 40
			local x, z = px + (point.x - px) * t, pz + (point.z - pz) * t
			if math.abs(x - item.x) <= item.sizeX / 2 and math.abs(z - item.z) <= item.sizeZ / 2 then
				return true
			end
		end
		px, pz = point.x, point.z
	end
	return false
end

test(
	"抜け道の配置: つながり 八の砦—七の砦、同じ壁（z -200）の西の門の口（幅 40）、門より七の砦の側の落石地点が 1 つ。配置の検査に通る",
	function()
		expect(Haichi.validate(haichi, Stages.get("Iga2Shin") :: Stages.Stage)).toEqual({})
		local aru = false
		for _, item in haichi.tsunagari do
			aru = aru or Haichi.pairKey(item.kyotenA, item.kyotenB) == NUKE
		end
		expect(aru).toBe(true)
		local mon3: Haichi.MonIchi? = nil
		local nuke: Haichi.MonIchi? = nil
		local mon3Ban, nukeBan = 0, 0
		for index, mon in mejirushi.mon :: { Haichi.MonIchi } do
			if mon.id == "Mon3" then
				mon3, mon3Ban = mon, index
			elseif mon.id == "NukeMon" then
				nuke, nukeBan = mon, index
			end
		end
		local m3, nk = mon3 :: Haichi.MonIchi, nuke :: Haichi.MonIchi
		expect(nk.z).toBe(m3.z)
		expect(nk.haba).toBe(40)
		expect(nk.x < m3.x).toBe(true)
		expect(Haichi.pairKey(nk.kyotenA, nk.kyotenB)).toBe(NUKE)
		expect(nk.aki).toBe(false)
		-- 同じ壁の門を見る所（門の手前で待つ位置）が三の門を選ぶよう、抜け道の門は三の門より後ろに並べる
		expect(nukeBan > mon3Ban).toBe(true)
		-- 落石地点は 1 つで、抜け道の区間。門の壁と七の砦の範囲の間（七の砦の側）
		expect(#mejirushi.rakusekiChiten).toBe(1)
		expect(Haichi.pairKey(R1.kyotenA, R1.kyotenB)).toBe(NUKE)
		local toride7 = mejirushi.kyoten.Toride7
		expect(R1.z < nk.z - 28).toBe(true)
		expect(R1.z > toride7.z + toride7.sizeZ / 2 + 14).toBe(true)
		-- 秘計の落石を使える距離（Hikei 節の TargetRange.Rakuseki）の内に、七の砦の範囲の南の端が入る
		local hashi = toride7.z + toride7.sizeZ / 2
		expect(math.sqrt((R1.x - toride7.x) ^ 2 + (R1.z - hashi) ^ 2) < Config.Hikei.TargetRange.Rakuseki).toBe(true)
	end
)

test(
	"抜け道の門は、三の門と同じ段の効果（五の砦の 3 人を倒す）で一緒に開く。閉じている間は両軍のつながりを止める（前に通れない）",
	function()
		local teigi = Dankai.get("Iga2Shin") :: Dankai.Teigi
		local akeru: { [string]: string } = {}
		for _, dan in teigi.dan do
			for _, koka in dan.koka or {} do
				if koka.shurui == "MonAkeru" and koka.mon then
					akeru[koka.mon] = dan.id
				end
			end
		end
		expect(akeru.Mon3).toBe("GobanGekiha")
		expect(akeru.NukeMon).toBe("GobanGekiha")
		for _, mon in mejirushi.mon :: { Haichi.MonIchi } do
			if mon.id == "NukeMon" then
				local tomeru = table.clone(mon.tojiTomeru or {})
				table.sort(tomeru)
				expect(tomeru).toEqual({ "Mikatagun", "Tekigun" })
			else
				-- ほかの門は今までどおり（開始時から閉じている門は止めない）
				expect(mon.tojiTomeru).toBe(nil)
			end
		end
	end
)

test(
	"同じ壁に閉じた門が 2 つ並んでも、無限の追手が手前で待つのは今までどおり三の門の手前（抜け道の門を足す前と同じ位置）",
	function()
		local tojita: { OiteMugen.Ten } = {}
		local mae: { OiteMugen.Ten } = {}
		for _, mon in mejirushi.mon :: { Haichi.MonIchi } do
			if not mon.aki then
				table.insert(tojita, { x = mon.x, z = mon.z })
				if mon.id ~= "NukeMon" then
					table.insert(mae, { x = mon.x, z = mon.z })
				end
			end
		end
		local toride8 = mejirushi.kyoten.Toride8
		local ichi = { x = toride8.x, z = toride8.z }
		local members = { { x = mejirushi.kyoten.Toride7.x, z = mejirushi.kyoten.Toride7.z } }
		local saki = OiteMugen.oisakiOf(ichi, members, tojita, 16)
		expect(saki).toEqual(OiteMugen.oisakiOf(ichi, members, mae, 16))
		expect(saki).toEqual({ x = 100, z = -184 })
	end
)

test(
	"落石地点の狭めの岩と落石の岩の並びで、抜け道が端から端まで塞がる（岩の並ぶ線の上に、通れる所が残らない）",
	function()
		local narabi = iwaNoNarabi()
		expect(#hani.sebame).toBe(2)
		local aki = 0
		for u = -30, 30, 0.5 do
			local x, z = narabi.x + narabi.ux * u, narabi.z + narabi.uz * u
			if MichiShoheki.contains(hani, x, z, 0) then
				aki += 1
				-- 通れる所は、落石の岩の並びの幅の中
				if math.abs(u) > narabi.hu then
					error(`岩の並ぶ線の上の u = {u} が、落石の岩の外で通れる`)
				end
			end
		end
		-- 岩を落とす前は、狭めの岩の間（幅 SebameHaba）を通れる
		expect(aki >= Config.MichiShoheki.SebameHaba * 2 - 2).toBe(true)
		expect(aki <= Config.MichiShoheki.SebameHaba * 2 + 2).toBe(true)
	end
)

test(
	"岩を落とす前、八の砦から七の砦へは抜け道で約 270。落とした後は、岩を迂回させる道筋が五の砦・六の砦を回って約 880（岩の手前で止まらない）",
	function()
		local k = mejirushi.kyoten
		local fx, fz = k.Toride8.x, k.Toride8.z
		local saki = { { x = k.Toride7.x, z = k.Toride7.z } }
		local kisei: MichiShoheki.Kisei = { fusagi = { iwaNoNarabi() } }
		-- 落とす前（岩の並びを渡さない・空）: 抜け道
		local mae = MichiShoheki.route(hani, fx, fz, saki, 0)
		expect(MichiShoheki.route(hani, fx, fz, saki, 0, { fusagi = {} })).toEqual(mae)
		local maeNagasa = nagasaOf(fx, fz, mae)
		expect(maeNagasa > 265 and maeNagasa < 280).toBe(true)
		expect(tooru(fx, fz, mae, "Toride5")).toBe(false)
		-- 落とした後: 五の砦と六の砦を通る
		local ato = MichiShoheki.route(hani, fx, fz, saki, 0, kisei)
		local atoNagasa = nagasaOf(fx, fz, ato)
		expect(atoNagasa > 840 and atoNagasa < 900).toBe(true)
		expect(tooru(fx, fz, ato, "Toride5")).toBe(true)
		expect(tooru(fx, fz, ato, "Toride6")).toBe(true)
		local saigo = ato[#ato]
		expect(saigo).toEqual(saki[1])
		-- 迂回路は範囲の中だけを通り、岩の並びを越えない
		local px, pz = fx, fz
		for _, point in ato do
			expect(MichiShoheki.segmentClear(hani, px, pz, point.x, point.z, 0)).toBe(true)
			expect(MichiShoheki.iwaKakaru(hani, px, pz, point.x, point.z, kisei)).toBe(false)
			px, pz = point.x, point.z
		end
		-- 抜け道の途中（門をくぐった先。岩の南）にいる部隊も、引き返して回る
		local tochu = MichiShoheki.route(hani, -110, -240, saki, 0, kisei)
		expect(tooru(-110, -240, tochu, "Toride8")).toBe(true)
		expect(tooru(-110, -240, tochu, "Toride6")).toBe(true)
		-- 七の砦の側から八の砦へも同じ（岩の北から南へ）
		local gyaku = MichiShoheki.route(hani, k.Toride7.x, k.Toride7.z, { { x = fx, z = fz } }, 0, kisei)
		expect(tooru(k.Toride7.x, k.Toride7.z, gyaku, "Toride6")).toBe(true)
		expect(nagasaOf(k.Toride7.x, k.Toride7.z, gyaku) > 840).toBe(true)
	end
)

test(
	"岩にかからない道筋は、岩の並びを渡しても今までと同じ（味方の進む道 五の砦 → 六の砦 → 七の砦 は変わらない）",
	function()
		local k = mejirushi.kyoten
		local kisei: MichiShoheki.Kisei = { fusagi = { iwaNoNarabi() } }
		for _, pair in
			{
				{ "Toride5", "Toride6" },
				{ "Toride6", "Toride7" },
				{ "Toride5", "Toride7" },
				{ "Toride4", "Toride5" },
				{ "Toride5", "Toride8" },
				{ "Toride7", "Toride9" },
				{ "MikataKyoten", "Toride7" },
			}
		do
			local a, b = k[pair[1]], k[pair[2]]
			local saki = { { x = b.x, z = b.z } }
			local mae = MichiShoheki.route(hani, a.x, a.z, saki, 0)
			expect(MichiShoheki.route(hani, a.x, a.z, saki, 0, kisei)).toEqual(mae)
			-- 五の砦から七の砦へは、抜け道でなく今までどおり六の砦を通る
			if pair[1] == "Toride5" and pair[2] == "Toride7" then
				expect(tooru(a.x, a.z, mae, "Toride6")).toBe(true)
				expect(tooru(a.x, a.z, mae, "Toride8")).toBe(false)
			end
		end
	end
)

test(
	"抜け道の岩は一本道でないので、試合の終わりまで残る（Rakuseki 節の Eizoku）。足す前の八の砦—五の砦は一本道だった",
	function()
		expect(Config.Rakuseki.Eizoku.Enabled).toBe(true)
		local stage = Stages.get("Iga2Shin") :: Stages.Stage
		local hazusu = Rakuseki.hazusuOf(stage.kukaku)
		expect(hazusu).toEqual({})
		local tsunagari: { Rakuseki.Kukan } = {}
		local mae: { Rakuseki.Kukan } = {}
		for _, item in haichi.tsunagari do
			table.insert(tsunagari, { kyotenA = item.kyotenA, kyotenB = item.kyotenB })
			if Haichi.pairKey(item.kyotenA, item.kyotenB) ~= NUKE then
				table.insert(mae, { kyotenA = item.kyotenA, kyotenB = item.kyotenB })
			end
		end
		local kouka = Rakuseki.koukaOf("Mikatagun")
		local iwa: Rakuseki.Iwa = {
			chiten = R1.id,
			kukan = { kyotenA = R1.kyotenA, kyotenB = R1.kyotenB },
			gun = kouka.heitansen,
			tomeru = kouka.tomeru,
		}
		expect(Rakuseki.kimeru({ iwa }, true, hazusu, tsunagari)).toEqual({ { nokosu = true } })
		-- 抜け道を足す前の形（木）では、八の砦から出る道に落としても一本道で残らなかった
		expect(Rakuseki.ukaiDekiru(mae, { kyotenA = "Toride5", kyotenB = "Toride8" })).toBe(false)
		expect(Rakuseki.ukaiDekiru(tsunagari, { kyotenA = "Toride5", kyotenB = "Toride8" })).toBe(true)
		-- 岩のある区間は、方針の道のりで両軍とも通れない
		expect(Rakuseki.tsukoFukaOf(iwa.kukan, nil, { iwa })).toEqual({ Mikatagun = true, Tekigun = true })
	end
)

test(
	"方針の道のり: 門が開くまでは抜け道を足す前と同じ。開いた後、敵軍は八の砦から七の砦へ約 270。五の砦から七の砦へは六の砦が近いまま",
	function()
		local function sekai(tomeru: { [string]: boolean }?, nuki: boolean): ({ Hoshin.Kyoten }, { Hoshin.Tsunagari })
			local kyotenList: { Hoshin.Kyoten } = {}
			for _, item in haichi.kyoten do
				local at = mejirushi.kyoten[item.id]
				table.insert(kyotenList, {
					id = item.id,
					gun = item.gun,
					x = at.x,
					z = at.z,
					taikyuRate = 1,
					kogeki = false,
					honjin = item.honjin,
				})
			end
			local tsunagariList: { Hoshin.Tsunagari } = {}
			for _, item in mejirushi.tsunagari do
				local key = Haichi.pairKey(item.kyotenA, item.kyotenB)
				if not (nuki and key == NUKE) then
					local points = michisujiOf(item)
					local first = table.remove(points, 1) :: MichiShoheki.Point
					table.insert(tsunagariList, {
						kyotenA = item.kyotenA,
						kyotenB = item.kyotenB,
						length = nagasaOf(first.x, first.z, points),
						blocked = if key == NUKE then tomeru :: any else nil,
					})
				end
			end
			return kyotenList, tsunagariList
		end
		local ryogun = { Mikatagun = true, Tekigun = true }
		-- 足す前
		local maeK, maeT = sekai(nil, true)
		local mae = Hoshin.reach(maeK, maeT, "Tekigun", "Toride8")
		expect(mae.Toride7.next).toBe("Toride5")
		expect(mae.Toride7.distance > 870 and mae.Toride7.distance < 890).toBe(true)
		-- 門が閉じている間（両軍を止める）と、岩を落とした後（両軍を止める）は、足す前と同じ道のり
		local tojiK, tojiT = sekai(ryogun, false)
		for _, gun in { "Mikatagun", "Tekigun" } :: { "Mikatagun" | "Tekigun" } do
			for _, item in haichi.kyoten do
				expect(Hoshin.reach(tojiK, tojiT, gun, item.id)).toEqual(Hoshin.reach(maeK, maeT, gun, item.id))
			end
		end
		-- 開いた後
		local akiK, akiT = sekai(nil, false)
		local aki = Hoshin.reach(akiK, akiT, "Tekigun", "Toride8")
		expect(aki.Toride7.next).toBe("Toride7")
		expect(aki.Toride7.distance > 265 and aki.Toride7.distance < 280).toBe(true)
		-- 五の砦から七の砦へは、開いた後も六の砦が近い（味方の進む向きは変わらない）
		expect(Hoshin.reach(akiK, akiT, "Tekigun", "Toride5").Toride7.next).toBe("Toride6")
	end
)

--------------------------------------------------------------------------------------------------------------------
-- 岩の後の単騎の追手と、付いてくる人物・ハヤテの歩き（#334 の PM判断 2026-12-05 13:20 の do 1・do 2）
--------------------------------------------------------------------------------------------------------------------

test(
	"岩で道が切れ回り道が無い単騎の追手（五の砦か六の砦が味方軍）は、岩の向こうの出撃メンバーへ歩いて行けず、退いて枠が空く",
	function()
		local k = mejirushi.kyoten
		local iwa = iwaNoNarabi()
		-- 敵軍の単騎の上忍の歩きの決まり（OiteMugenService が MichiShohekiService.tsujiru に聞くのと同じ。通り抜けない拠点は
		-- 相手の軍 = 味方軍の拠点）
		local function yukeru(fx: number, fz: number, tx: number, tz: number, tooranai: { [string]: boolean }): boolean
			return MichiShoheki.tsujiru(hani, fx, fz, tx, tz, FUCHI, { fusagi = { iwa }, tooranai = tooranai })
		end
		-- 単騎の将のいる所（八の砦・抜け道の門をくぐった先の岩の南）と、岩の向こうの出撃メンバー（岩のすぐ北・七の砦）
		local sho = { { x = k.Toride8.x, z = k.Toride8.z }, { x = -110, z = -240 } }
		local member = { { x = -114, z = -305 }, { x = k.Toride7.x, z = k.Toride7.z } }
		for _, s in sho do
			for _, m in member do
				-- 五の砦・六の砦のどちらかが味方軍なら、回り道が無い
				expect(yukeru(s.x, s.z, m.x, m.z, { Toride5 = true })).toBe(false)
				expect(yukeru(s.x, s.z, m.x, m.z, { Toride6 = true })).toBe(false)
				expect(yukeru(s.x, s.z, m.x, m.z, { Toride5 = true, Toride6 = true })).toBe(false)
				-- どちらも敵軍のままなら、回り道がある（退かない。歩いて回る）
				expect(yukeru(s.x, s.z, m.x, m.z, {})).toBe(true)
				-- 岩が無ければ、行ける（今までと同じ）
				expect(MichiShoheki.tsujiru(hani, s.x, s.z, m.x, m.z, FUCHI, nil)).toBe(true)
				expect(
					MichiShoheki.tsujiru(
						hani,
						s.x,
						s.z,
						m.x,
						m.z,
						FUCHI,
						{ fusagi = {}, tooranai = { Toride5 = true } }
					)
				).toBe(true)
			end
			-- 岩と同じ側のメンバー（八の砦—五の砦の道の上・味方軍の五の砦の中）へは、行ける（退かない）
			expect(yukeru(s.x, s.z, 60, -100, { Toride5 = true })).toBe(true)
			expect(yukeru(s.x, s.z, k.Toride5.x, k.Toride5.z, { Toride5 = true })).toBe(true)
		end
		-- 判断をたどる: 岩の向こうのメンバーだけ → 切られた → TankiKireMachi 秒で退く → 枠が空いて、次の番で同じ枠が出る
		local shoIchi = sho[2]
		local members = { member[2] }
		local todoku = { yukeru(shoIchi.x, shoIchi.z, members[1].x, members[1].z, { Toride5 = true }) }
		local _, kireta = OiteMugen.tankiKouhoOf(members, todoku)
		expect(kireta).toBe(true)
		local machi = Config.OiteMugen.TankiKireMachi
		local hajime = OiteMugen.kireHajimeOf(nil, kireta, 10)
		expect(OiteMugen.tankiShirizokuKa(hajime, 10, machi)).toBe(false)
		expect(OiteMugen.tankiShirizokuKa(hajime, 10 + machi, machi)).toBe(true)
		local teigi = OiteMugen.teigiOf("Iga2Shin") :: Dankai.OiteMugen
		local hyo = OiteMugen.wakuOf("Iga2Shin") :: OiteMugen.WakuHyo
		local state = OiteMugen.new()
		OiteMugen.hajimeru(state)
		local function erabu(waku: { [string]: OiteMugen.WakuJotai }): OiteMugen.Handan
			return OiteMugen.erabu(
				teigi,
				hyo,
				state,
				{ sentoChu = true, kyotenAri = true, kirikae = false, waku = waku, ikiteru = {} }
			)
		end
		-- とどまっている間（直す前）は、名の無い上忍の上限に届いて次の追手が出ない
		expect(erabu({ TekiMugen1 = "Deteiru", TekiMugen2 = "Deteiru" }).miokuri).toBe("Jogen")
		-- 退いた後は枠が空き、同じ枠が出る
		local dasu = erabu({ TekiMugen1 = "Aki", TekiMugen2 = "Deteiru" }).dasu :: OiteMugen.Waku
		expect(dasu.butai).toBe("TekiMugen1")
		-- 同じ側にも行けるメンバーがいれば、その人を追う（切られていない）
		local futari = { member[2], { x = 60, z = -100 } }
		local kouho, kire = OiteMugen.tankiKouhoOf(futari, {
			yukeru(shoIchi.x, shoIchi.z, futari[1].x, futari[1].z, { Toride5 = true }),
			yukeru(shoIchi.x, shoIchi.z, futari[2].x, futari[2].z, { Toride5 = true }),
		})
		expect(kire).toBe(false)
		expect(kouho).toEqual({ futari[2] })
	end
)

test(
	"部隊を率いる追手は、五の砦・六の砦が味方軍でも今のまま岩を回る（部隊の道筋は通り抜けない拠点を見ない。退かない）",
	function()
		local k = mejirushi.kyoten
		local iwa = iwaNoNarabi()
		local saki = { { x = k.Toride7.x, z = k.Toride7.z } }
		-- OiteMugenService → HoshinService.overridePosition → ButaiService.setMokutekichi の ukai が渡す決まり（岩の並びだけ）
		local kisei: MichiShoheki.Kisei = { fusagi = { iwa } }
		for _, s in { { x = k.Toride8.x, z = k.Toride8.z }, { x = -110, z = -240 } } do
			local michi = MichiShoheki.route(hani, s.x, s.z, saki, 0, kisei)
			expect(tooru(s.x, s.z, michi, "Toride5")).toBe(true)
			expect(tooru(s.x, s.z, michi, "Toride6")).toBe(true)
			expect(michi[#michi]).toEqual(saki[1])
			local px, pz = s.x, s.z
			for _, point in michi do
				expect(MichiShoheki.iwaKakaru(hani, px, pz, point.x, point.z, kisei)).toBe(false)
				px, pz = point.x, point.z
			end
			-- 同じ所の単騎の将は、五の砦が味方軍だと歩いて行けない（上の検査）。部隊は行ける
			expect(MichiShoheki.tsujiru(hani, s.x, s.z, saki[1].x, saki[1].z, FUCHI, {
				fusagi = { iwa },
				tooranai = { Toride5 = true },
			})).toBe(false)
		end
	end
)

-- 付いてくる人物の歩きの模擬。次の点（tsugi）へ 1 回に ippo ずつ歩き、落石の岩の並びは体を止める。着いたか・止まった回数の
-- 最大・岩の線を越えたか・通った点を返す
local function arukuMogi(
	tsugi: (x: number, z: number) -> (number, number),
	kisei: MichiShoheki.Kisei?,
	sx: number,
	sz: number,
	gx: number,
	gz: number,
	ippo: number
): (boolean, number, boolean, { MichiShoheki.Point })
	local x, z = sx, sz
	local tomari, tomariMax, koeta = 0, 0, false
	local ato: { MichiShoheki.Point } = {}
	for _ = 1, 1200 do
		if math.sqrt((gx - x) ^ 2 + (gz - z) ^ 2) <= Config.Tsuiju.Tochaku then
			return true, tomariMax, koeta, ato
		end
		local nx, nz = tsugi(x, z)
		local kyori = math.sqrt((nx - x) ^ 2 + (nz - z) ^ 2)
		local tx, tz = x, z
		if kyori > 1e-6 then
			local susumu = math.min(ippo, kyori)
			tx, tz = x + (nx - x) / kyori * susumu, z + (nz - z) / kyori * susumu
		end
		if MichiShoheki.iwaKakaru(hani, x, z, tx, tz, kisei) then
			tx, tz = x, z
		end
		koeta = koeta or MichiShoheki.iwaKoeru(hani, x, z, tx, tz, kisei)
		if tx == x and tz == z then
			tomari += 1
			tomariMax = math.max(tomariMax, tomari)
			if tomari > 20 then
				return false, tomariMax, koeta, ato
			end
		else
			tomari = 0
		end
		x, z = tx, tz
		table.insert(ato, { x = x, z = z })
	end
	return false, tomariMax, koeta, ato
end

test(
	"岩の後、付いてくる人物の次の点が岩を避ける。八の砦の西寄り（五の砦—八の砦の道の x 205 より西）と抜け道の岩の南から七の砦へ歩いて、止まらずに着く",
	function()
		local k = mejirushi.kyoten
		local kisei: MichiShoheki.Kisei = { fusagi = { iwaNoNarabi() } }
		local gx, gz = k.Toride7.x, k.Toride7.z
		local function mae(x: number, z: number): (number, number)
			return MichiShoheki.nextPoint(hani, x, z, gx, gz, FUCHI)
		end
		local function ato(x: number, z: number): (number, number)
			return MichiShoheki.nextPointUkai(hani, x, z, gx, gz, FUCHI, kisei)
		end
		-- 道の上（x 60・0・200）・八の砦・抜け道の門の手前・門をくぐった先・岩のすぐ南
		local hajime = {
			{ x = 60, z = -100 },
			{ x = 0, z = -100 },
			{ x = 200, z = -100 },
			{ x = k.Toride8.x, z = k.Toride8.z },
			{ x = -110, z = -172 },
			{ x = -110, z = -240 },
			{ x = -112, z = -272 },
		}
		for _, s in hajime do
			for _, ippo in { 3, 8 } do
				-- 直す前の歩き（岩を見ない次の点）は、抜け道を選んで岩の南で止まる
				local maeTsuita = arukuMogi(mae, kisei, s.x, s.z, gx, gz, ippo)
				expect(maeTsuita).toBe(false)
				-- 直した歩きは、止まらずに着き、岩の線を越えず、五の砦と六の砦を回る
				local tsuita, tomari, koeta, michi = arukuMogi(ato, kisei, s.x, s.z, gx, gz, ippo)
				if not tsuita or tomari > 0 or koeta then
					error(
						`({s.x}, {s.z}) から七の砦へ歩けない（着いた {tostring(tsuita)}、止まった {tomari}、岩を越えた {tostring(
							koeta
						)}）`
					)
				end
				expect(tooru(s.x, s.z, michi, "Toride5")).toBe(true)
				expect(tooru(s.x, s.z, michi, "Toride6")).toBe(true)
				for _, point in michi do
					expect(MichiShoheki.contains(hani, point.x, point.z, 0)).toBe(true)
				end
			end
		end
		-- 道の上（x 60）からの最初の一歩: 直す前は西（抜け道）へ、直した後は東（五の砦）へ
		local mx = mae(60, -100)
		local ax = ato(60, -100)
		expect(mx < 60).toBe(true)
		expect(ax > 60).toBe(true)
		-- 七の砦の側から八の砦へ（岩の北から南へ）と、八の砦から九の砦へも、止まらずに着く
		for _, pair in { { "Toride7", "Toride8" }, { "Toride8", "Toride9" } } do
			local a, b = k[pair[1]], k[pair[2]]
			local tsuita, tomari, koeta = arukuMogi(function(x: number, z: number): (number, number)
				return MichiShoheki.nextPointUkai(hani, x, z, b.x, b.z, FUCHI, kisei)
			end, kisei, a.x, a.z, b.x, b.z, 3)
			expect(tsuita).toBe(true)
			expect(tomari).toBe(0)
			expect(koeta).toBe(false)
		end
		-- 同行する首領のとどまる範囲の中心も、同じ次の点を歩く速さでたどって着く（Tsuiju.susumuIchiOf。0.25 秒ごと）
		local ima: Tsuiju.Point = { x = k.Toride8.x, z = k.Toride8.z }
		local tsuita = false
		for _ = 1, 600 do
			if math.sqrt((gx - ima.x) ^ 2 + (gz - ima.z) ^ 2) <= Config.Tsuiju.Tochaku then
				tsuita = true
				break
			end
			local nx, nz = ato(ima.x, ima.z)
			local tsugi = Tsuiju.susumuIchiOf(ima, { x = nx, z = nz }, 16, 0.25)
			expect(MichiShoheki.iwaKakaru(hani, ima.x, ima.z, tsugi.x, tsugi.z, kisei)).toBe(false)
			ima = tsugi
		end
		expect(tsuita).toBe(true)
		-- 付いてくる人物の部隊とハヤテの直属の部隊の道筋（ButaiService.setMokutekichi の ukai。追手と同じ口）も、道の上から回る
		local michi = MichiShoheki.route(hani, 60, -100, { { x = gx, z = gz } }, 0, kisei)
		expect(tooru(60, -100, michi, "Toride5")).toBe(true)
		expect(tooru(60, -100, michi, "Toride6")).toBe(true)
		expect(tooru(60, -100, MichiShoheki.route(hani, 60, -100, { { x = gx, z = gz } }, 0), "Toride5")).toBe(false)
	end
)

test(
	"岩が無い時と、道筋が岩にかからない時は、岩を迂回する歩きの次の点は前と同じ（門が開くまでの歩きと、五の砦 → 六の砦 → 七の砦の歩きを変えない）",
	function()
		local k = mejirushi.kyoten
		local kisei: MichiShoheki.Kisei = { fusagi = { iwaNoNarabi() } }
		local ids: { string } = {}
		for id in k do
			table.insert(ids, id)
		end
		table.sort(ids)
		-- 始まりの点: 拠点の中心と、範囲の中の格子の点
		local hajime: { MichiShoheki.Point } = {}
		for _, id in ids do
			table.insert(hajime, { x = k[id].x, z = k[id].z })
		end
		for x = -300, 300, 30 do
			for z = -960, 600, 30 do
				if MichiShoheki.contains(hani, x, z, 0) then
					table.insert(hajime, { x = x, z = z })
				end
			end
		end
		expect(#hajime > 200).toBe(true)
		local function onaji(a: { MichiShoheki.Point }, b: { MichiShoheki.Point }): boolean
			if #a ~= #b then
				return false
			end
			for index, point in a do
				if point.x ~= b[index].x or point.z ~= b[index].z then
					return false
				end
			end
			return true
		end
		local kawatta, kawaranai = 0, 0
		for _, s in hajime do
			for _, id in ids do
				local g = k[id]
				local mx, mz = MichiShoheki.nextPoint(hani, s.x, s.z, g.x, g.z, FUCHI)
				-- 岩が無い（決まりを渡さない・岩の並びが空）: いつも前と同じ
				local nx, nz = MichiShoheki.nextPointUkai(hani, s.x, s.z, g.x, g.z, FUCHI, nil)
				local ex, ez = MichiShoheki.nextPointUkai(hani, s.x, s.z, g.x, g.z, FUCHI, { fusagi = {} })
				if nx ~= mx or nz ~= mz or ex ~= mx or ez ~= mz then
					error(`岩が無いのに ({s.x}, {s.z}) → {id} の次の点が変わった`)
				end
				-- 岩がある: 変わるのは、今までの道筋（部隊の道筋と同じ見方）が岩にかかって迂回路に替わる所だけ
				local ax, az = MichiShoheki.nextPointUkai(hani, s.x, s.z, g.x, g.z, FUCHI, kisei)
				local saki = { { x = g.x, z = g.z } }
				local kaeta = MichiShoheki.contains(hani, s.x, s.z, FUCHI)
					and not onaji(
						MichiShoheki.route(hani, s.x, s.z, saki, FUCHI, kisei),
						MichiShoheki.route(hani, s.x, s.z, saki, FUCHI)
					)
				if not kaeta then
					if ax ~= mx or az ~= mz then
						error(
							`道筋が岩にかからないのに ({s.x}, {s.z}) → {id} の次の点が変わった`
						)
					end
					kawaranai += 1
				elseif ax ~= mx or az ~= mz then
					kawatta += 1
				end
			end
		end
		-- 変わる組は一部（八の砦の側 ↔ 七の砦から先）で、大半は変わらない
		expect(kawatta > 0).toBe(true)
		expect(kawaranai > kawatta * 5).toBe(true)
		-- 味方の進む道（五の砦 → 六の砦 → 七の砦、四の砦 → 五の砦、五の砦 ↔ 八の砦）は、岩があっても歩きの全部が前と同じ
		for _, pair in
			{
				{ "Toride5", "Toride6" },
				{ "Toride6", "Toride7" },
				{ "Toride5", "Toride7" },
				{ "Toride4", "Toride5" },
				{ "Toride5", "Toride8" },
				{ "Toride8", "Toride5" },
				{ "MikataKyoten", "Toride7" },
			}
		do
			local a, b = k[pair[1]], k[pair[2]]
			local tsuitaMae, _, _, michiMae = arukuMogi(function(x: number, z: number): (number, number)
				return MichiShoheki.nextPoint(hani, x, z, b.x, b.z, FUCHI)
			end, kisei, a.x, a.z, b.x, b.z, 3)
			local tsuitaAto, _, _, michiAto = arukuMogi(function(x: number, z: number): (number, number)
				return MichiShoheki.nextPointUkai(hani, x, z, b.x, b.z, FUCHI, kisei)
			end, kisei, a.x, a.z, b.x, b.z, 3)
			expect(tsuitaMae).toBe(true)
			expect(tsuitaAto).toBe(true)
			expect(onaji(michiMae, michiAto)).toBe(true)
		end
		-- 岩の並びの鍵: 岩が無ければ空、同じ並びなら同じ鍵（岩が落ちた・消えたを知って道筋を引き直すきっかけ）
		expect(MichiShoheki.fusagiKagiOf({})).toBe("")
		expect(MichiShoheki.fusagiKagiOf({ iwaNoNarabi() })).toBe(MichiShoheki.fusagiKagiOf({ iwaNoNarabi() }))
		expect(MichiShoheki.fusagiKagiOf({ iwaNoNarabi() }) ~= "").toBe(true)
	end
)
