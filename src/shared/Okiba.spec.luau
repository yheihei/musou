--!strict
-- サーバーが置き、誰かが近づく物（Okiba.luau）と、拠点・出撃地点・退避地点・大火計地域が、どのステージでも道の障壁の通れる
-- 範囲（MichiShoheki.luau）の中にあることを、配置の目印の表（Haichi.luau の shikenMejirushi）だけで確かめる（#282 の PM判断
-- 2026-12-05 02:06）。目印がプレースにあるステージ（伊賀1）は、置物の表に行が無いこと（範囲を足す物が無い）を確かめる。
-- Studio の歩きの確かめの代わりにはしない
local Config = require("./Config")
local Haichi = require("./Haichi")
local MichiShoheki = require("./MichiShoheki")
local Okiba = require("./Okiba")
local Stages = require("./Stages")
local Wana = require("./Wana")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local FUCHI = Config.MichiShoheki.KotaiFuchi

-- 区画の中心からの目印の位置で、範囲の入力を作る（置物の場所も区画の中心から）
local function nyuryokuOf(stageId: string, mejirushi: Haichi.ShikenMejirushi): (MichiShoheki.Nyuryoku, { string })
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
	local taihi = {}
	for _, chiten in mejirushi.taihiChiten or {} do
		table.insert(taihi, { id = chiten.id, x = chiten.x, z = chiten.z })
	end
	local rakuseki = {}
	for _, chiten in mejirushi.rakusekiChiten do
		table.insert(
			rakuseki,
			{ id = chiten.id, kyotenA = chiten.kyotenA, kyotenB = chiten.kyotenB, x = chiten.x, z = chiten.z }
		)
	end
	local okimono, mondai = Okiba.resolve(Okiba.listOf(stageId), { x = 0, z = 0 }, function(ref)
		local item = mejirushi.kyoten[ref]
		return if item then { x = item.x, z = item.z } else nil
	end, function(ref)
		for _, chiiki in mejirushi.daikakeiChiiki do
			if chiiki.id == ref then
				return { x = chiiki.x, z = chiiki.z }
			end
		end
		return nil
	end)
	return {
		kyoten = kyoten,
		tsunagari = tsunagari,
		shutsugeki = shutsugeki,
		taihi = taihi,
		rakuseki = rakuseki,
		okimono = okimono,
	},
		mondai
end

-- 範囲の外の物を「ステージ 物 (x, z)」の文で返す
local function sotoOf(stageId: string, mejirushi: Haichi.ShikenMejirushi): { string }
	local nyuryoku, mondai = nyuryokuOf(stageId, mejirushi)
	local hani = MichiShoheki.build(nyuryoku)
	local soto = table.clone(mondai)
	local function miru(name: string, x: number, z: number)
		if not MichiShoheki.contains(hani, x, z, FUCHI) then
			table.insert(soto, `{stageId} {name} ({x}, {z})`)
		end
	end
	for _, chiten in nyuryoku.okimono or {} do
		miru(chiten.id, chiten.x, chiten.z)
	end
	for _, item in nyuryoku.kyoten do
		miru(`Kyoten:{item.id}`, item.x, item.z)
	end
	for _, chiten in nyuryoku.shutsugeki do
		miru(`Shutsugeki:{chiten.id}`, chiten.x, chiten.z)
	end
	for _, chiten in nyuryoku.taihi do
		miru(`Taihi:{chiten.id}`, chiten.x, chiten.z)
	end
	local chiiki = {}
	for _, item in mejirushi.daikakeiChiiki do
		table.insert(
			chiiki,
			{ id = item.id, x = item.x, z = item.z, ux = 1, uz = 0, hu = item.sizeX / 2, hv = item.sizeZ / 2 }
		)
	end
	for _, id in MichiShoheki.hairenaiOf(hani, chiiki) do
		table.insert(soto, `{stageId} Daikakei:{id}`)
	end
	return soto
end

local function sortedStageIds(): { string }
	local ids = {}
	for id in Stages.definitions do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

test(
	"どのステージでも、兵器・罠の置物・ずれて出る将・拠点・出撃地点・退避地点が範囲の中で、入れない大火計地域が無い（#282）",
	function()
		local soto = {}
		local mita = {}
		for _, id in sortedStageIds() do
			local haichi = Haichi.get(id)
			local mejirushi = if haichi then haichi.shikenMejirushi else nil
			if mejirushi and next(mejirushi.kyoten) ~= nil then
				table.insert(mita, id)
				for _, line in sotoOf(id, mejirushi) do
					table.insert(soto, line)
				end
			end
		end
		expect(soto).toEqual({})
		-- 伊賀2 の新しい配置と伊賀3 は、目印の表で確かめている
		expect(table.find(mita, "Iga2Shin") ~= nil).toBe(true)
		expect(table.find(mita, "Iga3") ~= nil).toBe(true)
	end
)

test("目印がプレースにあるステージ（伊賀1）には、範囲へ足す置物が無い", function()
	for _, id in sortedStageIds() do
		local haichi = Haichi.get(id)
		local mejirushi = if haichi then haichi.shikenMejirushi else nil
		if haichi and not (mejirushi and next(mejirushi.kyoten) ~= nil) then
			expect(`{id} {#Okiba.listOf(id)}`).toBe(`{id} 0`)
		end
	end
end)

test(
	"伊賀3 の置物は、投石機・衝車・火矢台・6 段の衝車と、ずれて出る将を並べ、櫓は並べない。罠の置物は外したので無い（#342）。段の効果で秘計を使う場所は、於兎の伏兵を窮地に置き換えたので無い（#339）",
	function()
		local ids = {}
		for _, basho in Okiba.listOf("Iga3") do
			table.insert(ids, basho.id)
		end
		expect(ids).toEqual({
			"Heiki:Tosekiki",
			"Heiki:Shosha",
			"Heiki:Hiyadai",
			"Heiki:Seiro",
			"Deru:TekiBan1",
			"Deru:TekiBan2",
			"Deru:TekiBan3",
			"Deru:TekiNise",
			"Deru:TekiBan4",
		})
		for _, id in ids do
			expect(string.find(id, "Yagura", 1, true)).toBe(nil)
			expect(string.find(id, "Koka:", 1, true)).toBe(nil)
			expect(string.find(id, "Wana:", 1, true)).toBe(nil)
		end
	end
)

test(
	"伊賀3 の 3 段の兵器・壊しに来る隊の出る所・護衛の隊の止まる所は、足場が無くても拠点か道の中（範囲の外の足場の先・壁の陰に置かない。#311）",
	function()
		local Heiki = require("./Heiki")
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
		local nyuryoku = nyuryokuOf("Iga3", mejirushi)
		-- 足場になった置物（置物の表を入れた範囲で、足場の四角を持つもの）。投石機と搦手番は、前は竹林の南の足場にあった
		local ashiba: { [string]: boolean } = {}
		for _, s in MichiShoheki.build(nyuryoku).shikaku do
			if s.kind == "Ashiba" and string.find(s.id, "Okimono", 1, true) then
				ashiba[s.ref] = true
			end
		end
		for _, id in { "Tosekiki", "Shosha", "Hiyadai" } do
			expect(ashiba[`Okimono:Heiki:{id}`]).toBe(nil)
		end
		for _, id in { "TekiBan1", "TekiBan2", "TekiBan3" } do
			expect(ashiba[`Okimono:Deru:{id}`]).toBe(nil)
		end
		-- 置物を省いた範囲（拠点と道と出撃地点だけ）でも中
		nyuryoku.okimono = nil
		local hani = MichiShoheki.build(nyuryoku)
		local soto = {}
		local function miru(name: string, x: number, z: number)
			if not MichiShoheki.contains(hani, x, z, FUCHI) then
				table.insert(soto, `{name} ({x}, {z})`)
			end
		end
		local mita = 0
		for _, heiki in Heiki.listOf("Iga3") do
			if heiki.dan ~= "Kojo" then
				continue
			end
			mita += 1
			miru(`兵器 {heiki.id}`, heiki.x, heiki.z)
			-- 護衛の隊が止まる所（手前の拠点の中心から来て、兵器の OkimonoTemae 手前。Hoshin.okimonoTemaeOf）と、そこまでの道筋
			local kyoten = mejirushi.kyoten[heiki.kyoten]
			local dx, dz = kyoten.x - heiki.x, kyoten.z - heiki.z
			local kyori = math.sqrt(dx * dx + dz * dz)
			if kyori > Config.Hoshin.OkimonoTemae then
				local tx = heiki.x + dx / kyori * Config.Hoshin.OkimonoTemae
				local tz = heiki.z + dz / kyori * Config.Hoshin.OkimonoTemae
				miru(`護衛の止まる所 {heiki.id}`, tx, tz)
				if not MichiShoheki.segmentClear(hani, kyoten.x, kyoten.z, tx, tz) then
					table.insert(soto, `護衛の道筋 {heiki.id}`)
				end
			end
			for _, butai in haichi.butai do
				local zure = butai.deruZure
				if butai.heiki == heiki.id and zure then
					local c = mejirushi.kyoten[butai.kyoten]
					miru(`出る所 {butai.id}`, c.x + zure.x, c.z + zure.z)
					-- 出た所から兵器へ、範囲の中をまっすぐ歩ける
					if not MichiShoheki.segmentClear(hani, c.x + zure.x, c.z + zure.z, heiki.x, heiki.z) then
						table.insert(soto, `壊しに来る道筋 {butai.id}`)
					end
				end
			end
		end
		expect(mita).toBe(3)
		expect(soto).toEqual({})
		-- 投石機は西の竹林の拠点の範囲の外で、範囲の縁から護衛の半径（GoeiHankei）以上離れる（護衛の隊が兵器のそばに着いて
		-- 交戦を始める所が拠点の範囲に入らない。範囲の中で味方の兵が倒れると拠点の耐久が減る）
		local tosekiki = Heiki.get("Iga3", "Tosekiki") :: Heiki.Teigi
		local take = mejirushi.kyoten.NishiTake
		local ex = math.max(math.abs(tosekiki.x - take.x) - take.sizeX / 2, 0)
		local ez = math.max(math.abs(tosekiki.z - take.z) - take.sizeZ / 2, 0)
		expect(math.sqrt(ex * ex + ez * ez) >= Config.Hoshin.GoeiHankei).toBe(true)
	end
)

test("範囲の外の置物だけに足場を足し、拠点と道の中の置物には足さない", function()
	local nyuryoku: MichiShoheki.Nyuryoku = {
		kyoten = {
			{ id = "A", x = 0, z = 0, sizeX = 80, sizeZ = 80 },
			{ id = "B", x = 300, z = 0, sizeX = 80, sizeZ = 80 },
		},
		tsunagari = { { kyotenA = "A", kyotenB = "B", keiyuten = {} } },
		shutsugeki = {},
		taihi = {},
		rakuseki = {},
		okimono = { { id = "Naka", x = 150, z = 0 }, { id = "Soto", x = 150, z = 60 } },
	}
	local hani = MichiShoheki.build(nyuryoku)
	local ashiba = {}
	for _, s in hani.shikaku do
		if s.kind == "Ashiba" then
			table.insert(ashiba, s.id)
		end
	end
	expect(ashiba).toEqual({ "Ashiba:Okimono:Soto" })
	expect(MichiShoheki.contains(hani, 150, 60, FUCHI)).toBe(true)
	-- 通路で道へつながる（道の真ん中から歩いて行ける）
	expect(MichiShoheki.contains(hani, 150, 40, FUCHI)).toBe(true)
	-- 置物を省くと今までと同じ
	nyuryoku.okimono = nil
	expect(MichiShoheki.contains(MichiShoheki.build(nyuryoku), 150, 60, FUCHI)).toBe(false)
end)

test("伊賀3 の置物の足場は、別のつながりの道どうしをつなぐ近道を作らない", function()
	local haichi = Haichi.get("Iga3") :: Haichi.Haichi
	local nyuryoku = nyuryokuOf("Iga3", haichi.shikenMejirushi :: Haichi.ShikenMejirushi)
	expect(MichiShoheki.chikamichiOf(MichiShoheki.build(nyuryoku))).toEqual({})
end)

test(
	"罠の置物の足場が道とつながる口は、その罠の地域の外（壊しに行く途中で地域に入らない。#282）",
	function()
		local yoyu = Config.MichiShoheki.AshibaHaba / 2
		local naka = {}
		for _, id in sortedStageIds() do
			local haichi = Haichi.get(id)
			local mejirushi = if haichi then haichi.shikenMejirushi else nil
			local wana = Wana.get(id)
			if not (mejirushi and wana) then
				continue
			end
			local hani = MichiShoheki.build((nyuryokuOf(id, mejirushi)))
			for _, teigi in wana.list do
				local chiiki
				for _, item in mejirushi.daikakeiChiiki do
					if item.id == teigi.chiiki then
						chiiki = item
					end
				end
				if not chiiki then
					continue
				end
				for i, s in hani.shikaku do
					if string.find(s.id, `Wana:{teigi.id}`, 1, true) == nil then
						continue
					end
					for j, kuchi in hani.kuchi[i] or {} do
						if string.find(hani.shikaku[j].id, "Okimono", 1, true) == nil then
							local dx = math.max(math.abs(kuchi.x - chiiki.x) - chiiki.sizeX / 2, 0)
							local dz = math.max(math.abs(kuchi.z - chiiki.z) - chiiki.sizeZ / 2, 0)
							if math.sqrt(dx * dx + dz * dz) < yoyu then
								table.insert(naka, `{id} {teigi.id}`)
							end
						end
					end
				end
			end
		end
		expect(naka).toEqual({})
	end
)

test(
	"罠の置物の模型（残骸を含む広がり OkimonoMitame.hankeiOf の円）は、どのステージでも範囲の縁（道の障壁の壁）から離れ、兵器・櫓・ほかの罠の置物の模型に重ならない（#313。今は罠の行のあるステージが無い（#342）ので、行を足した時に効く）",
	function()
		local Heiki = require("./Heiki")
		local OkimonoMitame = require("./OkimonoMitame")
		local mondai = {}
		for _, id in sortedStageIds() do
			local haichi = Haichi.get(id)
			local mejirushi = if haichi then haichi.shikenMejirushi else nil
			local wana = Wana.get(id)
			if not (mejirushi and wana) then
				continue
			end
			local hani = MichiShoheki.build((nyuryokuOf(id, mejirushi)))
			-- 置物の模型の円 { 名前, x, z, 半径 }（区画の中心から）
			local en: { { any } } = {}
			for _, heiki in Heiki.listOf(id) do
				table.insert(en, { `Heiki:{heiki.id}`, heiki.x, heiki.z, OkimonoMitame.hankeiOf(heiki.mitame) })
			end
			for _, yagura in Heiki.yaguraListOf(id) do
				table.insert(en, { `Yagura:{yagura.id}`, yagura.x, yagura.z, OkimonoMitame.hankeiOf(yagura.mitame) })
			end
			for _, teigi in wana.list do
				local chiiki
				for _, item in mejirushi.daikakeiChiiki do
					if item.id == teigi.chiiki then
						chiiki = item
					end
				end
				if not chiiki then
					table.insert(mondai, `{id} Wana:{teigi.id} の地域 {teigi.chiiki} が無い`)
					continue
				end
				local x, z = chiiki.x + teigi.okimono.x, chiiki.z + teigi.okimono.z
				local han = OkimonoMitame.hankeiOf(teigi.mitame)
				if not MichiShoheki.contains(hani, x, z, han) then
					table.insert(mondai, `{id} Wana:{teigi.id} の模型（半径 {han}）が範囲の縁にかかる`)
				end
				for _, item in en do
					local dx, dz = x - item[2], z - item[3]
					if math.sqrt(dx * dx + dz * dz) < han + item[4] then
						table.insert(mondai, `{id} Wana:{teigi.id} の模型が {item[1]} の模型に重なる`)
					end
				end
				table.insert(en, { `Wana:{teigi.id}`, x, z, han })
			end
		end
		expect(mondai).toEqual({})
	end
)

test(
	"伊賀2 の新しい配置の範囲は、置物を入れても変わらない（足す置物が無い）",
	function()
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local nyuryoku = nyuryokuOf("Iga2Shin", haichi.shikenMejirushi :: Haichi.ShikenMejirushi)
		local ari = #MichiShoheki.build(nyuryoku).shikaku
		nyuryoku.okimono = nil
		expect(ari).toBe(#MichiShoheki.build(nyuryoku).shikaku)
	end
)
