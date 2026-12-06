--!strict
local Config = require("./Config")
local GundanNotice = require("./GundanNotice")
local Haichi = require("./Haichi")
local HokokuOto = require("./HokokuOto")
local Jakutai = require("./Jakutai")
local Jonin = require("./Jonin")
local Kyuchi = require("./Kyuchi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

local function joninOf(id: string): Jonin.Jonin
	local entry: Jonin.Entry = { id = id, gun = "Mikatagun", butai = "B", shuryo = false, kyoten = "K" }
	return Jonin.new(entry, { x = 0, z = 0 })
end

-- 伊賀3 の 5 段の大伏兵（#343）の 3 人を、段が済む時に予兆へ入れて、出来事を順に返す並びを作る
local function iga3(): (Kyuchi.State, { Kyuchi.Sho })
	local haichi = Haichi.get("Iga3") :: Haichi.Haichi
	local shoList: { Kyuchi.Sho } = {}
	for _, butai in haichi.butai do
		if butai.gun == "Mikatagun" and butai.jonin then
			table.insert(shoList, { id = butai.jonin, butai = butai.id, x = 0, z = 425, health = 1000, heisu = 100 })
		end
	end
	return Kyuchi.new("Iga3") :: Kyuchi.State, shoList
end

local function mimawaru(
	state: Kyuchi.State,
	shoList: { Kyuchi.Sho },
	now: number,
	nushiTaoreta: { [string]: boolean }?
): { Kyuchi.Dekigoto }
	local hei = { kashira = true, heisu = 200 }
	return Kyuchi.susumeru(state, {
		now = now,
		dt = 0.5,
		dan = "Ninomaru",
		sho = shoList,
		chushin = {},
		fukuhei = { OenNishi = hei, OenOte = hei, OenHigashi = hei },
		nushiTaoreta = nushiTaoreta,
	})
end

test(
	"定義（#372。仮の値）: 糸脈は 攻撃 ×0.7・防御 ×0.8・移動速度 ×0.75・攻撃の速さ ×0.8。体力の最大は変えない",
	function()
		local teigi = Jakutai.teigiOf("Shimyaku") :: Config.JakutaiTeigi
		expect(teigi.Na).toBe("糸脈")
		expect(teigi.Mitame).toBe("Ito")
		expect(teigi.Tokeru).toBe("Nushi")
		expect(Jakutai.hoseiOf("Shimyaku")).toEqual({
			{ stat = "Attack", multiply = 0.7 },
			{ stat = "Defense", multiply = 0.8 },
			{ stat = "WalkSpeed", multiply = 0.75 },
			{ stat = "AttackSpeed", multiply = 0.8 },
		})
		for id, each in Config.Jakutai.Teigi do
			expect({ id, each.Hosei.MaxHealth } :: { any }).toEqual({ id } :: { any })
		end
		expect(Jakutai.hoseiOf("Nai")).toEqual({})
		expect(Jakutai.keyOf("Shimyaku")).toBe("Jakutai:Shimyaku")
		-- 低い画質の本数は少ないほう
		local ito = Config.Jakutai.Ito
		expect(ito.KazuHikui < ito.Kazu).toBe(true)
		expect(ito.KireByo > 0).toBe(true)
	end
)

test(
	"掛かる（#372）: 糸の罠が囲んだ時に掛かり、予兆では掛からない。伊賀3 の 5 段で 3 人に掛かる。伏兵の行（弱体なし）では掛からない",
	function()
		local state, shoList = iga3()
		local jakutai = Jakutai.new()
		local d = Kyuchi.danOwariOkosu(state, "Okukuruwa", shoList, 100)
		expect(Jakutai.kyuchiKara(jakutai, d, state)).toEqual({})
		expect(Jakutai.shoListOf(jakutai)).toEqual({})
		d = mimawaru(state, shoList, 100 + Config.Kyuchi.YochoByo)
		local kaketa = Jakutai.kyuchiKara(jakutai, d, state)
		expect(kaketa).toEqual({
			{ sho = "Karma", id = "Shimyaku", nushi = "TekiOen" },
			{ sho = "Atoza", id = "Shimyaku", nushi = "TekiOen" },
			{ sho = "Aun", id = "Shimyaku", nushi = "TekiOen" },
		})
		expect(Jakutai.mitameOf(jakutai, "Atoza")).toBe("Shimyaku")
		-- 同じ将にもう 1 度は掛けない（重ねない）
		expect(Jakutai.kakeru(jakutai, "Karma", "Shimyaku", "TekiOen")).toBe(false)
		expect(Jakutai.listOf(jakutai, "Karma")).toEqual({ "Shimyaku" })
		-- 2 段の伏兵の行（見た目 Fukuhei）の囲みでは掛からない
		local niDan = Kyuchi.new("Iga3") :: Kyuchi.State
		local fukuheiRow = niDan.list[1]
		expect(fukuheiRow.teigi.mitame ~= "Ito").toBe(true)
		local jakutai2 = Jakutai.new()
		expect(Jakutai.kyuchiKara(jakutai2, {
			{ shurui = "Kakomu", wana = fukuheiRow.teigi.id, sho = "KariRei" },
		}, niDan)).toEqual({})
	end
)

test(
	"続く・解ける（#372）: 救えた後も残り、罠の主（おえん）が 1 度倒れたら全員から外れる。主が再出撃しても掛け直さず、主が倒れた後の囲みには掛けない",
	function()
		local state, shoList = iga3()
		local jakutai = Jakutai.new()
		Kyuchi.danOwariOkosu(state, "Okukuruwa", shoList, 100)
		Jakutai.kyuchiKara(jakutai, mimawaru(state, shoList, 101), state)
		-- カルマの伏兵の頭を倒して救えた。弱体は残る
		local hei = { kashira = true, heisu = 200 }
		local d = Kyuchi.susumeru(state, {
			now = 102,
			dt = 0.5,
			dan = "Ninomaru",
			sho = shoList,
			chushin = {},
			fukuhei = { OenNishi = { kashira = false, heisu = 100 }, OenOte = hei, OenHigashi = hei },
		})
		expect(d[1].shurui).toBe("Tasuketa")
		expect(Jakutai.tokeru(jakutai, {})).toEqual({})
		expect(Jakutai.shoListOf(jakutai)).toEqual({ "Karma", "Atoza", "Aun" })
		-- ほかの主が倒れても外れない
		expect(Jakutai.tokeru(jakutai, { TekiUka = true })).toEqual({})
		-- おえん（主の部隊 TekiOen）が 1 度倒れた: 救えた将も囲まれている将も、全員から外れる
		local taoreta = { TekiOen = true }
		local toketa = Jakutai.tokeru(jakutai, taoreta)
		expect(#toketa).toBe(3)
		expect(Jakutai.shoListOf(jakutai)).toEqual({})
		expect(Jakutai.mitameOf(jakutai, "Karma")).toBe(nil)
		-- 再出撃しても「1 度倒れた」は true のまま（GundanService.taoretaKotoAru）。掛け直さない
		expect(Jakutai.tokeru(jakutai, taoreta)).toEqual({})
		expect(Jakutai.kakeru(jakutai, "Karma", "Shimyaku", "TekiOen", taoreta)).toBe(false)
		-- 主で解ける弱体は、主の無い行では掛けない
		expect(Jakutai.kakeru(jakutai, "Karma", "Shimyaku", nil)).toBe(false)
		-- 確認用の記録は解けても残る
		expect(jakutai.kiroku.Karma).toEqual({ "Shimyaku" })
	end
)

test(
	"能力値（#372）: キー付きの補正で掛け外しし、兵站切断の 0.8 とは掛け算で重なる（累積しない）。体力の最大と今の体力は変えない。外すと 1 に戻る",
	function()
		local karma = joninOf("Karma")
		local kihon = table.clone(karma.stats)
		local key = Jakutai.keyOf("Shimyaku")
		karma.health = 300
		Jonin.setHosei(karma, key, Jakutai.hoseiOf("Shimyaku"))
		expect(near(karma.stats.Attack, kihon.Attack * 0.7)).toBe(true)
		expect(near(karma.stats.Defense, kihon.Defense * 0.8)).toBe(true)
		expect(near(karma.stats.WalkSpeed, kihon.WalkSpeed * 0.75)).toBe(true)
		expect(near(karma.stats.AttackSpeed, kihon.AttackSpeed * 0.8)).toBe(true)
		expect(karma.stats.MaxHealth).toBe(kihon.MaxHealth)
		expect(karma.health).toBe(300)
		-- 同じキーで何度掛けても重ならない
		Jonin.setHosei(karma, key, Jakutai.hoseiOf("Shimyaku"))
		expect(near(karma.stats.Attack, kihon.Attack * 0.7)).toBe(true)
		-- 兵站切断と掛け算
		Jonin.setHeitanSetsudan(karma, true)
		local s = Config.HeitanSetsudan
		expect(near(karma.stats.Attack, kihon.Attack * 0.7 * s.Attack)).toBe(true)
		expect(near(karma.stats.WalkSpeed, kihon.WalkSpeed * 0.75 * s.WalkSpeed)).toBe(true)
		-- 確認用の倍率は、ほかの補正（兵站切断・支配エリア）の分を除いた弱体の分だけ
		Jonin.setShihaiArea(karma, true)
		local bai = Jonin.hoseiBaiOf(karma, key)
		expect({ near(bai.Attack, 0.7), near(bai.Defense, 0.8), near(bai.WalkSpeed, 0.75), near(bai.AttackSpeed, 0.8) }).toEqual({
			true,
			true,
			true,
			true,
		})
		expect(bai.MaxHealth).toBe(1)
		-- 外すと 1 に戻り、兵站切断の分は残る
		Jonin.setHosei(karma, key, nil)
		bai = Jonin.hoseiBaiOf(karma, key)
		expect({ bai.Attack, bai.Defense, bai.WalkSpeed, bai.AttackSpeed }).toEqual({ 1, 1, 1, 1 })
		Jonin.setShihaiArea(karma, false)
		expect(near(karma.stats.Attack, kihon.Attack * s.Attack)).toBe(true)
		Jonin.setHeitanSetsudan(karma, false)
		expect(near(karma.stats.Attack, kihon.Attack)).toBe(true)
		-- 秘計の呼び方（setHikeiHosei）も同じ表に足す
		Jonin.setHikeiHosei(karma, "Kishinka", { { stat = "Attack", multiply = 2 } })
		Jonin.setHosei(karma, key, Jakutai.hoseiOf("Shimyaku"))
		expect(near(karma.stats.Attack, kihon.Attack * 2 * 0.7)).toBe(true)
	end
)

test(
	"将の一時退避・再起の後も残る（#372）: 作り直された上忍（補正の無い将）には、動かす側が tarinaiOf で掛け直す。掛かっている将には何もしない",
	function()
		local jakutai = Jakutai.new()
		expect(Jakutai.kakeru(jakutai, "Atoza", "Shimyaku", "TekiOen")).toBe(true)
		local atoza = joninOf("Atoza")
		local function aruOf(jonin: Jonin.Jonin): (string) -> boolean
			return function(key: string): boolean
				return jonin.hikeiHosei[key] ~= nil
			end
		end
		expect(Jakutai.tarinaiOf(jakutai, "Atoza", aruOf(atoza))).toEqual({ "Shimyaku" })
		Jonin.setHosei(atoza, Jakutai.keyOf("Shimyaku"), Jakutai.hoseiOf("Shimyaku"))
		expect(Jakutai.tarinaiOf(jakutai, "Atoza", aruOf(atoza))).toEqual({})
		-- 倒れて再起（同じデータで体力だけ戻す）しても補正は残る
		Jonin.setHealth(atoza, 0)
		Jonin.setTsuyosa(atoza, nil)
		Jonin.setHealth(atoza, atoza.stats.MaxHealth)
		expect(Jakutai.tarinaiOf(jakutai, "Atoza", aruOf(atoza))).toEqual({})
		-- 作り直された上忍は補正が無いので、掛け直す分になる
		local tsukurinaoshi = joninOf("Atoza")
		expect(Jakutai.tarinaiOf(jakutai, "Atoza", aruOf(tsukurinaoshi))).toEqual({ "Shimyaku" })
		-- 弱体の無い将は何も返さない
		expect(Jakutai.tarinaiOf(jakutai, "Aun", aruOf(tsukurinaoshi))).toEqual({})
	end
)

test(
	"知らせ（#372）: 弱体の知らせは窮地の知らせ（Kyuchi）のままで、音は悪報の太鼓（#355。札は 1 枚）",
	function()
		local notice: GundanNotice.Notice = {
			kind = "Kyuchi",
			name = GundanNotice.kyuchiNameOf({ "カルマ", "アトザ", "アウン" }),
			gun = "Mikatagun",
			yobihei = 0,
			ninzu = 3,
			jakutai = "Shimyaku",
		}
		expect(GundanNotice.isNotice(notice)).toBe(true)
		expect(GundanNotice.titleOf(notice)).toBe("カルマ・アトザ・アウンが糸脈で弱体化！")
		expect(HokokuOto.keiOfGundan("Kyuchi", "Mikatagun", "Mikatagun")).toBe("Akuho")
	end
)
