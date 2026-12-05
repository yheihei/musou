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
