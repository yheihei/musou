--!strict
-- 敵軍の名前のある将と首領の既定の強さの組（#483。Config.luau の Stats 節の TsuyosaKihon。Jonin.kihonTsuyosaOf）。
-- 部隊にもステージにも組を書かない敵軍の将は既定の組 Binsoku、名前の無い役（Characters.luau の yaku）と味方軍の将は組なし、
-- 違う組（Oite・Kyoteki・Doko）を書いた将はその組のまま。伊賀1〜4 の敵軍の上忍と首領を全部並べて確かめる
local Characters = require("./Characters")
local Config = require("./Config")
local Haichi = require("./Haichi")
local Jonin = require("./Jonin")
local Kata = require("./Kata")
local KaseiJonin = require("./KaseiJonin")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local KIHON = "Binsoku"
-- 組なし（名前の無い役）
local NASHI = "-"

-- 加勢の上忍（KaseiJonin.luau。出撃の人数で足す名の無い上忍）は、どのステージでも組なし
local KASEI = { KaseiJonin1 = NASHI, KaseiJonin2 = NASHI, KaseiJonin3 = NASHI }

-- ステージごとの、敵軍の上忍と首領の組（加勢の上忍を除く）
local KITAI: { [string]: { [string]: string } } = {
	Iga1 = {
		Aun = KIHON,
		Karma = KIHON,
		ShikenJonin4 = NASHI,
		Atoza = KIHON,
	},
	Iga2Shin = {
		KariSakuya = KIHON,
		KariKohaku = KIHON,
		KariOite1 = "Oite",
		KariOite2 = "Oite",
		KariOite3 = "Oite",
		KariGanzi = KIHON,
		KariGoei1 = NASHI,
		KariGoei2 = NASHI,
		KariGanziAto = KIHON,
		KariSakuyaAto = KIHON,
		KariKohakuAto = KIHON,
		KariGanziGen1 = KIHON,
		KariGanziGen2 = KIHON,
		KariGanziGen3 = KIHON,
		KariMugen1 = "Oite",
		KariMugen2 = "Oite",
	},
	Iga3 = {
		KariSakuyaJo = KIHON,
		KariOto = KIHON,
		KariUka = KIHON,
		KariKogaBan1 = NASHI,
		KariKogaBan2 = KIHON,
		KariKogaBan3 = NASHI,
		KariKohakuJo = "Kyoteki",
		KariKogaBan4 = KIHON,
		KariOen = KIHON,
		KariKakomi1 = NASHI,
		KariKakomi2 = NASHI,
		KariKakomi3 = NASHI,
		KariKakomi4 = NASHI,
		KariKakomi5 = NASHI,
		KariGanziJo = KIHON,
	},
	Iga4 = {
		KariKohakuSai = KIHON,
		KariBenten = KIHON,
		KariNagisa = KIHON,
		KariIchiya = KIHON,
		KariKuon = KIHON,
		KariSeori = KIHON,
		KariKohakuUra = KIHON,
		KariTeppo1 = NASHI,
		KariTeppo2 = NASHI,
		KariTeppo3 = NASHI,
		KariTeppo4 = NASHI,
		KariTeppo5 = NASHI,
		KariTeppo6 = NASHI,
		KariTeppo7 = NASHI,
		KariTeppo8 = NASHI,
		KariKage1 = NASHI,
		KariKage2 = NASHI,
		KariYobi = NASHI,
		KariFuse = NASHI,
		KariBetsu = NASHI,
		KariFuseKusa = NASHI,
		KariFuseSawa = NASHI,
		KariKuonFuse1 = NASHI,
		KariKuonFuse2 = NASHI,
		KariKuonFuse3 = NASHI,
		KariMagoichi = KIHON,
	},
}

local function entriesOf(stageId: string): { Jonin.Entry }
	local stage = Stages.get(stageId) :: Stages.Stage
	local haichi = Haichi.get(stageId) :: Haichi.Haichi
	return Jonin.entriesOf(KaseiJonin.haichiOf(haichi, Config.Party.MaxMembers, nil, stage), stage)
end

test("既定の組は TsuyosaKumi にある Binsoku（移動・型の速さ 1.2 倍、型の間隔 1/1.2）", function()
	expect(Config.Stats.TsuyosaKihon).toBe(KIHON)
	expect(Config.Stats.TsuyosaKumi[KIHON] ~= nil).toBe(true)
	expect(Kata.hayasaOf(KIHON)).toBeNear(1.2, 1e-9)
	expect(Kata.kankakuBairitsuOf(KIHON)).toBeNear(1 / 1.2, 1e-9)
end)

test(
	"伊賀1〜4 の敵軍の上忍と首領: 名前のある将は既定の組、名前の無い役は組なし、違う組を書いた将はその組",
	function()
		for stageId, kitai in KITAI do
			local mita: { [string]: boolean } = {}
			for _, e in entriesOf(stageId) do
				if e.gun ~= "Tekigun" then
					continue
				end
				local hoshii = kitai[e.id] or KASEI[e.id]
				expect({ stageId, e.id, hoshii ~= nil } :: { any }).toEqual({ stageId, e.id, true } :: { any })
				expect({ stageId, e.id, e.tsuyosa or NASHI } :: { any }).toEqual({ stageId, e.id, hoshii } :: { any })
				-- 名前のある将は型の速さ 1.2、名前の無い役は 1（DumpJoninKotai の kataByo.hayasa）
				if hoshii == KIHON then
					expect(Kata.hayasaOf(e.tsuyosa)).toBeNear(1.2, 1e-9)
				elseif hoshii == NASHI then
					expect(Kata.hayasaOf(e.tsuyosa)).toBe(1)
				end
				mita[e.id] = true
			end
			for id in kitai do
				expect({ stageId, id, mita[id] == true } :: { any }).toEqual({ stageId, id, true } :: { any })
			end
		end
	end
)

test(
	"名前のある敵将は移動が 1.2 倍。体力・攻撃・防御・攻撃の速さは組なしと同じ",
	function()
		for stageId, kitai in KITAI do
			for _, e in entriesOf(stageId) do
				if e.gun ~= "Tekigun" or kitai[e.id] ~= KIHON then
					continue
				end
				local sho = Jonin.new(e, { x = 0, z = 0 })
				local nashi = table.clone(e)
				nashi.tsuyosa = nil
				local moto = Jonin.new(nashi, { x = 0, z = 0 })
				expect(sho.stats.WalkSpeed).toBeNear(moto.stats.WalkSpeed * 1.2, 1e-9)
				expect(sho.stats.MaxHealth).toBeNear(moto.stats.MaxHealth, 1e-9)
				expect(sho.stats.Attack).toBeNear(moto.stats.Attack, 1e-9)
				expect(sho.stats.Defense).toBeNear(moto.stats.Defense, 1e-9)
				expect(sho.stats.AttackSpeed).toBeNear(moto.stats.AttackSpeed, 1e-9)
			end
		end
	end
)

test(
	"味方軍の上忍と首領には既定の組を付けない（伊賀2 の同行するハヤテは Doko のまま）",
	function()
		for _, stageId in { "Iga1", "Iga2Shin", "Iga3", "Iga4" } do
			for _, e in entriesOf(stageId) do
				if e.gun ~= "Mikatagun" then
					continue
				end
				local hoshii = if stageId == "Iga2Shin" and e.id == "Hayate" then "Doko" else NASHI
				expect({ stageId, e.id, e.tsuyosa or NASHI } :: { any }).toEqual({ stageId, e.id, hoshii } :: { any })
			end
		end
		expect(Jonin.kihonTsuyosaOf("Atoza", "Mikatagun")).toBe(nil)
		expect(Jonin.kihonTsuyosaOf("Atoza", "Tekigun")).toBe(KIHON)
		expect(Jonin.kihonTsuyosaOf("KariTeppo1", "Tekigun")).toBe(nil)
	end
)

test(
	"既定と同じ組は部隊にもステージにも書かない。試験の上忍は名前の無い役",
	function()
		for haichiId, haichi in Haichi.definitions do
			for _, butai in haichi.butai do
				expect({ haichiId, butai.id, butai.tsuyosa == KIHON } :: { any }).toEqual(
					{ haichiId, butai.id, false } :: { any }
				)
			end
		end
		for stageId, stage in Stages.definitions do
			local kumi = stage.shuryoTsuyosa
			expect({ stageId, kumi ~= nil and kumi.tekigun == KIHON } :: { any }).toEqual({ stageId, false } :: { any })
		end
		for id, character in Characters.definitions do
			if character.shiken then
				expect({ id, Characters.yakuKa(id) } :: { any }).toEqual({ id, true } :: { any })
			end
		end
	end
)
