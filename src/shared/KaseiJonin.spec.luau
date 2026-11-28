--!strict
local Characters = require("./Characters")
local Config = require("./Config")
local Gundan = require("./Gundan")
local Haichi = require("./Haichi")
local Jonin = require("./Jonin")
local KaseiJonin = require("./KaseiJonin")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、値を固定する
local PARAMS: KaseiJonin.Params = {
	Ninzu = { 0, 1, 2, 3 },
	Heisu = 45,
	HeisuStage = { Test = 30 },
	YobiheiRate = 2,
	Hoshin = "Boei",
	Zure = 12,
	ZureKazu = 6,
	ZureWariai = 0.35,
}

local IGA1 = Haichi.get("Iga1") :: Haichi.Haichi
local IGA1_STAGE = Stages.get("Iga1") :: Stages.Stage
local TEST = Haichi.get("Test") :: Haichi.Haichi
local TEST_STAGE = Stages.get("Test") :: Stages.Stage

-- 部隊の並びを、行ごとに写した表（書き換えを比べる用）
local function utsushi(butai: { Haichi.Butai }): { Haichi.Butai }
	local result = {}
	for _, item in butai do
		table.insert(result, table.clone(item))
	end
	return result
end

local function kyotenOf(hensei: { KaseiJonin.Hensei }): { string }
	local result = {}
	for _, item in hensei do
		table.insert(result, item.butai.kyoten)
	end
	return result
end

-- 拠点が敵軍の通常拠点 tsujo 個（T1〜）と、honjin が true なら敵軍の本陣（TH）、味方軍の本陣（MH）だけの配置。部隊は butai
local function chiisai(tsujo: number, honjin: boolean, butai: { Haichi.Butai }?): Haichi.Haichi
	local kyoten: { Haichi.Kyoten } = { { id = "MH", honjin = true, gun = "Mikatagun" } }
	for index = 1, tsujo do
		table.insert(kyoten, { id = `T{index}`, honjin = false, gun = "Tekigun" })
	end
	if honjin then
		table.insert(kyoten, { id = "TH", honjin = true, gun = "Tekigun" })
	end
	return { stageId = "Chiisai", kyoten = kyoten, tsunagari = {}, butai = butai or {} }
end

test("足す人数は出撃人数 N に N−1 人（1〜4 人で 0〜3 人）", function()
	expect(KaseiJonin.ninzuOf(1, PARAMS)).toBe(0)
	expect(KaseiJonin.ninzuOf(2, PARAMS)).toBe(1)
	expect(KaseiJonin.ninzuOf(3, PARAMS)).toBe(2)
	expect(KaseiJonin.ninzuOf(4, PARAMS)).toBe(3)
end)

test("人数は 1 から表の長さまでに収め、用意した上忍の数を超えない", function()
	expect(KaseiJonin.ninzuOf(0, PARAMS)).toBe(0)
	expect(KaseiJonin.ninzuOf(-2, PARAMS)).toBe(0)
	expect(KaseiJonin.ninzuOf(5, PARAMS)).toBe(3)
	expect(KaseiJonin.ninzuOf(99, PARAMS)).toBe(3)
	expect(KaseiJonin.ninzuOf(2.9, PARAMS)).toBe(1)
	expect(KaseiJonin.ninzuOf(0 / 0, PARAMS)).toBe(0)
	local oi = table.clone(PARAMS)
	oi.Ninzu = { 0, 2, 5, 9 }
	expect(KaseiJonin.ninzuOf(2, oi)).toBe(2)
	expect(KaseiJonin.ninzuOf(4, oi)).toBe(#KaseiJonin.joninIds)
	local kara = table.clone(PARAMS)
	kara.Ninzu = {}
	expect(KaseiJonin.ninzuOf(4, kara)).toBe(0)
	local fu = table.clone(PARAMS)
	fu.Ninzu = { -1, 1.8 }
	expect(KaseiJonin.ninzuOf(1, fu)).toBe(0)
	expect(KaseiJonin.ninzuOf(2, fu)).toBe(1)
end)

test(
	"Config の表は、人数の上限（Party 節の MaxMembers）まであり、1 人では足さず、N 人で N−1 人",
	function()
		expect(#Config.KaseiJonin.Ninzu).toBe(Config.Party.MaxMembers)
		for ninzu = 1, Config.Party.MaxMembers do
			expect(KaseiJonin.ninzuOf(ninzu)).toBe(ninzu - 1)
		end
		expect(#KaseiJonin.joninIds >= Config.Party.MaxMembers - 1).toBe(true)
	end
)

test("伊賀1は、将のいない敵軍の通常拠点から配置の順に、別々の拠点へ置く", function()
	expect(KaseiJonin.kouhoOf(IGA1)).toEqual({
		"Gakeshita",
		"Kawakami",
		"Chufuku",
		"Suigen",
		"Gakeue",
		"Fumoto",
		"FumaHonjin",
	})
	expect(KaseiJonin.henseiOf(IGA1, 1, PARAMS, IGA1_STAGE)).toEqual({})
	expect(KaseiJonin.henseiOf(IGA1, 2, PARAMS, IGA1_STAGE)).toEqual({
		{
			jonin = "KaseiJonin1",
			butai = {
				id = "TekiKasei1",
				gun = "Tekigun",
				jonin = "KaseiJonin1",
				hoshin = "Boei",
				kyoten = "Gakeshita",
			},
			narabi = 0,
		},
	} :: { any })
	expect(kyotenOf(KaseiJonin.henseiOf(IGA1, 3, PARAMS, IGA1_STAGE))).toEqual({ "Gakeshita", "Kawakami" })
	local yonin = KaseiJonin.henseiOf(IGA1, 4, PARAMS, IGA1_STAGE)
	expect(kyotenOf(yonin)).toEqual({ "Gakeshita", "Kawakami", "Chufuku" })
	for _, item in yonin do
		expect(item.narabi).toBe(0)
	end
end)

test(
	"試験用ステージは、通常拠点2つの後に敵軍の本陣へ置き、先にいる将の数を持つ",
	function()
		expect(KaseiJonin.kouhoOf(TEST)).toEqual({ "Chuo", "Higashi", "TekiHonjin" })
		local yonin = KaseiJonin.henseiOf(TEST, 4, PARAMS, TEST_STAGE)
		expect(kyotenOf(yonin)).toEqual({ "Chuo", "Higashi", "TekiHonjin" })
		-- 中央と東には配置の上忍、敵軍の本陣には首領が先にいる
		expect(yonin[1].narabi).toBe(1)
		expect(yonin[2].narabi).toBe(1)
		expect(yonin[3].narabi).toBe(1)
		expect(kyotenOf(KaseiJonin.henseiOf(TEST, 2, PARAMS, TEST_STAGE))).toEqual({ "Chuo" })
	end
)

test("置く拠点は開始時に敵軍の拠点だけで、味方軍の拠点へは置かない", function()
	for stageId, haichi in Haichi.definitions do
		local tekigun: { [string]: boolean } = {}
		for _, kyoten in haichi.kyoten do
			tekigun[kyoten.id] = kyoten.gun == "Tekigun"
		end
		for _, item in KaseiJonin.henseiOfStage(stageId, 4) do
			expect(tekigun[item.butai.kyoten]).toBe(true)
			expect(item.butai.gun).toBe("Tekigun")
		end
	end
end)

test(
	"敵軍の拠点が足りなければ、通常拠点・本陣の順でもう一度使い、同じ拠点では並びの番号を進める",
	function()
		-- 通常拠点1つと本陣
		local hitotsu = KaseiJonin.henseiOf(chiisai(1, true), 4, PARAMS)
		expect(kyotenOf(hitotsu)).toEqual({ "T1", "TH", "T1" })
		expect({ hitotsu[1].narabi, hitotsu[2].narabi, hitotsu[3].narabi }).toEqual({ 0, 0, 1 })
		-- 本陣だけ
		local honjin = KaseiJonin.henseiOf(chiisai(0, true), 4, PARAMS)
		expect(kyotenOf(honjin)).toEqual({ "TH", "TH", "TH" })
		expect({ honjin[1].narabi, honjin[2].narabi, honjin[3].narabi }).toEqual({ 0, 1, 2 })
		-- 通常拠点2つで本陣なし
		expect(kyotenOf(KaseiJonin.henseiOf(chiisai(2, false), 4, PARAMS))).toEqual({ "T1", "T2", "T1" })
		-- 将のいる拠点は後ろへ回す
		local sho =
			chiisai(2, true, { { id = "Teki1", gun = "Tekigun", jonin = "Aun", hoshin = "Boei", kyoten = "T1" } })
		local narabi = KaseiJonin.henseiOf(sho, 4, PARAMS)
		expect(kyotenOf(narabi)).toEqual({ "T2", "T1", "TH" })
		expect({ narabi[1].narabi, narabi[2].narabi, narabi[3].narabi }).toEqual({ 0, 1, 0 })
	end
)

test("敵軍の拠点が1つも無ければ足さず、配置をそのまま返す", function()
	local nashi = chiisai(0, false)
	expect(KaseiJonin.kouhoOf(nashi)).toEqual({})
	expect(KaseiJonin.henseiOf(nashi, 4, PARAMS)).toEqual({})
	expect(KaseiJonin.haichiOf(nashi, 4, PARAMS)).toBe(nashi)
end)

test("上忍と部隊の ID は、配置・ステージの NPC・首領・互いに重ならない", function()
	for stageId, haichi in Haichi.definitions do
		local stage = Stages.get(stageId) :: Stages.Stage
		local composed = KaseiJonin.haichiOfStage(stageId, 4) :: Haichi.Haichi
		local butaiIds: { [string]: boolean } = {}
		for _, butai in composed.butai do
			expect(butaiIds[butai.id]).toBe(nil)
			butaiIds[butai.id] = true
		end
		local joninIds: { [string]: boolean } = {}
		for _, entry in Jonin.entriesOf(composed, stage) do
			expect(joninIds[entry.id]).toBe(nil)
			joninIds[entry.id] = true
		end
		expect(#composed.butai).toBe(#haichi.butai + 3)
		for _, id in KaseiJonin.joninIds do
			expect(joninIds[id]).toBe(true)
			expect(table.find(stage.npcs, id)).toBe(nil)
		end
	end
end)

test("使われている ID は飛ばし、残りの上忍から足す", function()
	local tsukatta = chiisai(3, true, {
		{ id = "Teki1", gun = "Tekigun", jonin = "KaseiJonin1", hoshin = "Boei", kyoten = "T1" },
	})
	local hensei = KaseiJonin.henseiOf(tsukatta, 4, PARAMS)
	expect(#hensei).toBe(2)
	expect(hensei[1].jonin).toBe("KaseiJonin2")
	expect(hensei[1].butai.id).toBe("TekiKasei2")
	expect(hensei[2].jonin).toBe("KaseiJonin3")
end)

test(
	"加勢の上忍は汎用の敵軍の上忍で、物語の人物の ID を使わず、台詞と持ち込みと途中で着く条件に入らない",
	function()
		for index, id in KaseiJonin.joninIds do
			local character = Characters.get(id) :: Characters.Character
			expect(character ~= nil).toBe(true)
			expect(character.playable).toBe(false)
			expect(character.shiken).toBe(true)
			expect(KaseiJonin.isJonin(id)).toBe(true)
			expect(KaseiJonin.isButai(`TekiKasei{index}`)).toBe(true)
		end
		for _, id in { "Aun", "Karma", "Atoza", "ShikenJonin4" } do
			expect(KaseiJonin.isJonin(id)).toBe(false)
		end
		for _, id in { "Teki1", "TekiKasei", "TekiKaseiX", "TekiKasei1Saihen1", "Tsuika1", "ShubiFumoto" } do
			expect(KaseiJonin.isButai(id)).toBe(false)
		end
		for stageId in Haichi.definitions do
			local stage = Stages.get(stageId) :: Stages.Stage
			local mochikomi = Haichi.mochikomiOf(stageId)
			for _, id in KaseiJonin.joninIds do
				expect(mochikomi[id]).toBe(nil)
				if stage.tochaku then
					expect(stage.tochaku.jonin ~= id).toBe(true)
					expect(stage.tochaku.taijo ~= id).toBe(true)
				end
			end
		end
	end
)

test("配置の表を書き換えない（伊賀1と同じ表を引くステージも変わらない）", function()
	local mae: { [string]: { Haichi.Butai } } = {}
	for stageId, haichi in Haichi.definitions do
		mae[stageId] = utsushi(haichi.butai)
	end
	local iga1Butai = IGA1.butai
	for _ = 1, 3 do
		for stageId, haichi in Haichi.definitions do
			for ninzu = 1, 4 do
				local composed = KaseiJonin.haichiOfStage(stageId, ninzu) :: Haichi.Haichi
				if ninzu > 1 then
					expect(composed ~= haichi).toBe(true)
					expect(composed.butai ~= haichi.butai).toBe(true)
				end
				expect(composed.kyoten).toBe(haichi.kyoten)
				expect(composed.tsunagari).toBe(haichi.tsunagari)
				expect(composed.stageId).toBe(stageId)
			end
		end
	end
	for stageId, haichi in Haichi.definitions do
		expect(haichi.butai).toEqual(mae[stageId])
	end
	expect((Haichi.get("Iga1") :: Haichi.Haichi).butai).toBe(iga1Butai)
	expect((Haichi.get("Iga1Gundan") :: Haichi.Haichi).butai).toBe(iga1Butai)
end)

test(
	"1人なら配置をそのまま返し、4人で出た後に1人で出直すと加勢は残らない（積み重ならない）",
	function()
		expect(KaseiJonin.haichiOf(IGA1, 1, PARAMS, IGA1_STAGE)).toBe(IGA1)
		local yonin = KaseiJonin.haichiOf(IGA1, 4, PARAMS, IGA1_STAGE)
		expect(#yonin.butai).toBe(#IGA1.butai + 3)
		-- 次の出撃は元の配置から作る
		local hitori = KaseiJonin.haichiOf(IGA1, 1, PARAMS, IGA1_STAGE)
		expect(#hitori.butai).toBe(#IGA1.butai)
		expect(#KaseiJonin.haichiOf(IGA1, 4, PARAMS, IGA1_STAGE).butai).toBe(#IGA1.butai + 3)
		-- 足した配置をもう一度通しても、前の加勢の部隊を除いてから足す
		local kasane = KaseiJonin.haichiOf(yonin, 4, PARAMS, IGA1_STAGE)
		expect(kasane.butai).toEqual(yonin.butai)
		local modoshi = KaseiJonin.haichiOf(yonin, 1, PARAMS, IGA1_STAGE)
		expect(modoshi.butai).toEqual(IGA1.butai)
		expect(#yonin.butai).toBe(#IGA1.butai + 3)
		local futari = KaseiJonin.haichiOf(yonin, 2, PARAMS, IGA1_STAGE)
		expect(#futari.butai).toBe(#IGA1.butai + 1)
		expect(futari.butai[#futari.butai].id).toBe("TekiKasei1")
	end
)

test("加勢の部隊の兵数は Config の KaseiJonin 節で引き、敵軍の倍率を掛ける", function()
	local kasei = Config.KaseiJonin
	for stageId in Haichi.definitions do
		local moto = kasei.HeisuStage[stageId] or kasei.Heisu
		for index = 1, #KaseiJonin.joninIds do
			expect(Haichi.heisuOf(stageId, `TekiKasei{index}`)).toBe(Haichi.shokiHeiryokuOf(stageId, "Tekigun", moto))
		end
	end
	-- 初期値は、そのステージの配置の上忍の部隊と同じ
	expect(Haichi.heisuOf("Iga1", "TekiKasei1")).toBe(Haichi.heisuOf("Iga1", "Teki6"))
	expect(Haichi.heisuOf("Test", "TekiKasei1")).toBe(Haichi.heisuOf("Test", "Teki1"))
	expect(Haichi.heisuOf("Iga1Haiboku", "TekiKasei1")).toBe(Haichi.heisuOf("Iga1Haiboku", "Teki1"))
	-- 配置の部隊の兵数は変わらない
	expect(Haichi.heisuOf("Iga1", "Teki1")).toBe(68)
	expect(Haichi.heisuOf("Iga1", "TekiKasei1Saihen1")).toBe(nil)
end)

test(
	"帳簿は、加勢の上忍を上忍の軍団として足し、敵軍の総兵力だけが増え（敵将の兵数は人数の倍率でも増える）、味方軍は変わらない",
	function()
		for stageId in Haichi.definitions do
			local moto, motoMondai = Gundan.forStage(stageId)
			expect(motoMondai).toEqual({})
			local hitori, hitoriMondai = Gundan.forStage(stageId, nil, 1)
			expect(hitoriMondai).toEqual({})
			local motoState, hitoriState = moto :: Gundan.State, hitori :: Gundan.State
			expect(Gundan.soheiryokuOf(hitoriState, "Tekigun")).toBe(Gundan.soheiryokuOf(motoState, "Tekigun"))
			expect(#Gundan.list(hitoriState)).toBe(#Gundan.list(motoState))
			for ninzu = 2, 4 do
				local state, mondai = Gundan.forStage(stageId, nil, ninzu)
				expect(mondai).toEqual({})
				local current = state :: Gundan.State
				-- 敵将の部隊の兵数は人数の倍率（PartySize 節の JoninHeisu。本人 2026-11-15）を掛けた数
				local heisu = Haichi.heisuOf(stageId, "TekiKasei1", ninzu) :: number
				-- 敵軍に予備兵を持たせないステージ（Stages.luau の tekiHojuNashi。#159）では、加勢の上忍も予備兵 0
				local yobihei = if Stages.tekiHojuNashiKa(stageId)
					then 0
					else math.floor(heisu * Config.KaseiJonin.YobiheiRate)
				local hitoriBun = heisu + yobihei
				-- 配置の敵将の軍団が、人数の倍率で増えた分
				local fueta = 0
				for _, gundan in Gundan.list(motoState) do
					if gundan.gun == "Tekigun" and gundan.kind == "Jonin" then
						local ima = Gundan.get(current, gundan.id) :: Gundan.Gundan
						expect(Gundan.genzaiheiOf(ima)).toBe(Haichi.heisuOf(stageId, gundan.id, ninzu))
						fueta += ima.shoki - gundan.shoki
					end
				end
				expect(Gundan.soheiryokuOf(current, "Mikatagun")).toBe(Gundan.soheiryokuOf(motoState, "Mikatagun"))
				expect(Gundan.soheiryokuOf(current, "Tekigun")).toBe(
					Gundan.soheiryokuOf(motoState, "Tekigun") + fueta + hitoriBun * (ninzu - 1)
				)
				expect(#Gundan.list(current)).toBe(#Gundan.list(motoState) + ninzu - 1)
				for index = 1, ninzu - 1 do
					local gundan = Gundan.ofJonin(current, `KaseiJonin{index}`) :: Gundan.Gundan
					expect(gundan.id).toBe(`TekiKasei{index}`)
					expect(gundan.kind).toBe("Jonin")
					expect(gundan.gun).toBe("Tekigun")
					expect(gundan.butai).toBe(`TekiKasei{index}`)
					expect(Gundan.genzaiheiOf(gundan)).toBe(heisu)
					expect(gundan.yobihei).toBe(yobihei)
				end
				expect(Gundan.ofJonin(current, `KaseiJonin{ninzu}`)).toBe(nil)
				-- 配置の軍団は、敵将の軍団（上で確かめた。人数の倍率で兵が増える）のほかは元のまま
				for _, gundan in Gundan.list(motoState) do
					if not (gundan.gun == "Tekigun" and gundan.kind == "Jonin") then
						local onaji = Gundan.get(current, gundan.id) :: Gundan.Gundan
						expect(Gundan.describe(onaji)).toEqual(Gundan.describe(gundan))
					end
				end
			end
		end
	end
)

test(
	"先に将のいない拠点では中心に置き、いる拠点では中心からずらして、互いに重ならない",
	function()
		local center = { x = 100, z = -50 }
		local point, index = KaseiJonin.ichiOf(center, 80, 80, 0, nil, PARAMS)
		expect(point).toEqual(center)
		expect(index).toBe(0)
		local points = {}
		for narabi = 1, 8 do
			local ichi, bango = KaseiJonin.ichiOf(center, 80, 80, narabi, nil, PARAMS)
			expect(bango).toBe(narabi)
			local kyori = math.sqrt((ichi.x - center.x) ^ 2 + (ichi.z - center.z) ^ 2)
			-- 中心の将から離れ、拠点の範囲の中
			expect(kyori >= PARAMS.Zure - 1e-6).toBe(true)
			expect(kyori <= 80 * PARAMS.ZureWariai + 1e-6).toBe(true)
			for _, other in points do
				expect(math.sqrt((ichi.x - other.x) ^ 2 + (ichi.z - other.z) ^ 2) > 5).toBe(true)
			end
			table.insert(points, ichi)
		end
		-- 1 番目は北（-Z）
		local dx, dz = KaseiJonin.zureOf(1, 80, 80, PARAMS)
		expect(dx).toBeNear(0)
		expect(dz).toBeNear(-12)
		-- 狭い拠点では範囲の短い辺の割合まで
		dx, dz = KaseiJonin.zureOf(1, 20, 80, PARAMS)
		expect(dz).toBeNear(-7)
	end
)

test(
	"ずらした位置が使えなければ次の位置を見て、1周どこも駄目なら中心に置く",
	function()
		local center = { x = 0, z = 0 }
		local mita = 0
		local point, index = KaseiJonin.ichiOf(center, 80, 80, 1, function()
			mita += 1
			return mita >= 3
		end, PARAMS)
		expect(index).toBe(3)
		expect(mita).toBe(3)
		local dx, dz = KaseiJonin.zureOf(3, 80, 80, PARAMS)
		expect(point.x).toBeNear(dx)
		expect(point.z).toBeNear(dz)
		mita = 0
		point, index = KaseiJonin.ichiOf(center, 80, 80, 2, function()
			mita += 1
			return false
		end, PARAMS)
		expect(mita).toBe(PARAMS.ZureKazu)
		expect(index).toBe(0)
		expect(point).toEqual(center)
	end
)

-- 同じ拠点から始まる将の率いる部隊の並び（#196）
test(
	"同じ拠点から始まる将の率いる部隊は、2 隊目から中心からずらす番号を持つ。咲耶と狐白（伊賀2 の新しい配置）とアウンとカルマ（伊賀1）",
	function()
		local shin = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local narabi = KaseiJonin.motoNarabiOf(shin, Stages.get("Iga2Shin"))
		expect(narabi.TekiSakuya).toBe(0)
		expect(narabi.TekiKohaku).toBe(1)
		-- 段の効果で後から出す部隊は、出すときにずらす（ButaiService.dasuMachi）ので持たない。将のいない部隊も持たない
		expect(narabi.TekiGanzi).toBe(nil)
		expect(narabi.TekiOite1).toBe(nil)
		expect(narabi.Teki2).toBe(nil)
		local iga1 = KaseiJonin.motoNarabiOf(IGA1, IGA1_STAGE)
		local fumoto: { [number]: boolean } = {}
		local kazu = 0
		for _, butai in IGA1.butai do
			if butai.jonin and (butai.jonin == "Aun" or butai.jonin == "Karma") then
				local n = iga1[butai.id]
				expect(n ~= nil and fumoto[n :: number] == nil).toBe(true)
				fumoto[n :: number] = true
				kazu += 1
			end
		end
		expect(kazu).toBe(2)
	end
)

test(
	"どのステージでも、同じ拠点から始まる将（配置の将・首領・加勢の上忍）の並びの番号は重ならず、置く位置も離れる",
	function()
		for stageId, haichi in Haichi.definitions do
			local stage = Stages.get(stageId)
			local moto = KaseiJonin.motoNarabiOf(haichi, stage)
			for partySize = 1, 4 do
				local bangoOf: { [string]: { [number]: string } } = {}
				local function oku(kyoten: string, narabi: number, id: string)
					bangoOf[kyoten] = bangoOf[kyoten] or {}
					if bangoOf[kyoten][narabi] then
						error(
							`{stageId}（{partySize} 人）: {kyoten} で {id} と {bangoOf[kyoten][narabi]} の並びが同じ {narabi}`
						)
					end
					bangoOf[kyoten][narabi] = id
				end
				for _, butai in haichi.butai do
					if moto[butai.id] then
						oku(butai.kyoten, moto[butai.id], butai.id)
					end
				end
				for _, hensei in KaseiJonin.henseiOf(haichi, partySize, nil, stage) do
					oku(hensei.butai.kyoten, hensei.narabi, hensei.butai.id)
				end
				-- 首領は本陣の中心（0 番）にいるので、本陣から始まる部隊は 0 番を使わない
				if stage then
					for _, gun in { "Mikatagun", "Tekigun" } :: { "Mikatagun" | "Tekigun" } do
						local shuryo = if gun == "Mikatagun" then stage.shuryo.mikatagun else stage.shuryo.tekigun
						local honjin = if shuryo then Haichi.honjinOf(haichi, gun) else nil
						if honjin and bangoOf[honjin] then
							expect(bangoOf[honjin][0]).toBe(nil)
						end
					end
				end
				-- 番号が違えば、広い拠点では置く位置が上忍の体 2 つぶんより離れる
				for _, bango in bangoOf do
					local ten: { KaseiJonin.Point } = {}
					for narabi in bango do
						local dx, dz = KaseiJonin.zureOf(narabi, 200, 200)
						for _, other in ten do
							expect(math.sqrt((dx - other.x) ^ 2 + (dz - other.z) ^ 2) > 5).toBe(true)
						end
						table.insert(ten, { x = dx, z = dz })
					end
				end
			end
		end
	end
)

test(
	"akiOf は、中心の近くに将がいなければ中心、いれば並びの中から空いた最初の位置、どこも駄目なら中心",
	function()
		local center = { x = 100, z = -50 }
		expect(KaseiJonin.akiOf(center, 200, 200, {}, 6, nil, PARAMS)).toEqual(center)
		expect(KaseiJonin.akiOf(center, 200, 200, { { x = 130, z = -50 } }, 6, nil, PARAMS)).toEqual(center)
		local dx1, dz1 = KaseiJonin.zureOf(1, 200, 200, PARAMS)
		local ichi = KaseiJonin.akiOf(center, 200, 200, { { x = 101, z = -50 } }, 6, nil, PARAMS)
		expect(ichi.x).toBeNear(center.x + dx1, 1e-9)
		expect(ichi.z).toBeNear(center.z + dz1, 1e-9)
		-- 1 番にも将がいれば 2 番
		local dx2, dz2 = KaseiJonin.zureOf(2, 200, 200, PARAMS)
		ichi =
			KaseiJonin.akiOf(center, 200, 200, { center, { x = center.x + dx1, z = center.z + dz1 } }, 6, nil, PARAMS)
		expect(ichi.x).toBeNear(center.x + dx2, 1e-9)
		expect(ichi.z).toBeNear(center.z + dz2, 1e-9)
		-- 置けるかを確かめる関数が全部だめと言えば中心
		ichi = KaseiJonin.akiOf(center, 200, 200, { center }, 6, function(): boolean
			return false
		end, PARAMS)
		expect(ichi).toEqual(center)
	end
)

test(
	"同じ位置の部隊を率いる将は、ID の順でいちばん前が部隊の位置のまま、2 人目からは北から時計回りにずらす",
	function()
		-- ほかにいなければずらさない
		local dx, dz = KaseiJonin.doshinZureOf("Karma", {}, 5, PARAMS)
		expect(dx).toBe(0)
		expect(dz).toBe(0)
		-- いちばん前
		dx, dz = KaseiJonin.doshinZureOf("Karma", { "ShikenJonin4" }, 5, PARAMS)
		expect(dx).toBe(0)
		expect(dz).toBe(0)
		-- 2 人目は北（-Z）へ 5
		dx, dz = KaseiJonin.doshinZureOf("ShikenJonin4", { "Karma" }, 5, PARAMS)
		expect(dx).toBeNear(0)
		expect(dz).toBeNear(-5)
		-- 3 人いれば、互いに 5 以上離れる
		local ids = { "Aun", "Karma", "ShikenJonin4" }
		local points = {}
		for _, id in ids do
			local doshin = {}
			for _, other in ids do
				if other ~= id then
					table.insert(doshin, other)
				end
			end
			local x, z = KaseiJonin.doshinZureOf(id, doshin, 5, PARAMS)
			for _, q in points do
				expect(math.sqrt((x - q.x) ^ 2 + (z - q.z) ^ 2) >= 5 - 1e-6).toBe(true)
			end
			table.insert(points, { x = x, z = z })
		end
		-- 距離が 0 ならずらさない（前と同じ動き）
		dx, dz = KaseiJonin.doshinZureOf("ShikenJonin4", { "Karma" }, 0, PARAMS)
		expect(dx).toBe(0)
		expect(dz).toBe(0)
	end
)
