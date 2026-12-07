--!strict
-- 攻城兵器（#244 の PM判断 2026-12-03 17:10）の状態の移りとダメージの計算、兵器の表を確かめる
local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local Gundan = require("./Gundan")
local Heiki = require("./Heiki")
local Hoshin = require("./Hoshin")
local OkimonoMitame = require("./OkimonoMitame")
local Serifu = require("./Serifu")
local Shiki = require("./Shiki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 検査用の値（Config の値を変えても、移り方の検査は変わらない）
local PARAMS: Heiki.Params = {
	Interval = 1,
	MamoruByo = 60,
	DashiNaoshiByo = 60,
	DashiNaoshiTaiRate = 0.6,
	MaxTaikyu = 1000,
	KogekiKyori = 30,
	DamagePerHei = 0.5,
	GoeiChuBairitsu = 0.5,
	KikiRate = 0.5,
	UtsuKnockback = 30,
	UtsuYoseMin = 10,
	UtsuTodoku = 45,
	ShikiMamotta = 15,
	ShikiKowasareta = 25,
	YaguraShikiSage = 8,
	HatarakiShikiSage = { Mihon = { Hiyadai = 20 } },
}

local function nyuryoku(ban: boolean, kyotenMikata: boolean, damage: number?): Heiki.Nyuryoku
	return { ban = ban, kyotenMikata = kyotenMikata, damage = damage or 0 }
end

-- state を秒 byo だけ、1 秒ずつ進める。起きた出来事を順に返す
local function susumeru(state: Heiki.State, byo: number, input: Heiki.Nyuryoku): { Heiki.Dekigoto }
	local result: { Heiki.Dekigoto } = {}
	for _ = 1, byo do
		for _, dekigoto in Heiki.susumu(state, 1, input, PARAMS) do
			table.insert(result, dekigoto)
		end
	end
	return result
end

local function kyotenOf(stageId: string): { [string]: boolean }?
	local haichi = Haichi.get(stageId)
	if not haichi then
		return nil
	end
	local result = {}
	for _, kyoten in haichi.kyoten do
		result[kyoten.id] = true
	end
	return result
end

local function monOf(stageId: string): { [string]: boolean }?
	local haichi = Haichi.get(stageId)
	local result = {}
	for _, mon in if haichi and haichi.shikenMejirushi then haichi.shikenMejirushi.mon or {} else {} do
		result[mon.id] = true
	end
	return result
end

local function danOf(stageId: string): { [string]: boolean }?
	local teigi = Dankai.get(stageId)
	if not teigi then
		return nil
	end
	local result = {}
	for _, dan in teigi.dan do
		result[dan.id] = true
	end
	return result
end

test("段の番の前と、手前の拠点が味方軍のものでない間は出ない", function()
	local state = Heiki.new("Shosha")
	expect(state.jotai).toBe("Machi")
	expect(susumeru(state, 5, nyuryoku(false, true))).toEqual({})
	expect(state.jotai).toBe("Machi")
	expect(susumeru(state, 5, nyuryoku(true, false))).toEqual({})
	expect(state.jotai).toBe("Machi")
	expect(Heiki.mukauKa(state, false, true)).toBe(false)
	expect(Heiki.mukauKa(state, true, false)).toBe(false)
	expect(Heiki.nokoriTextOf(state)).toBe("")
end)

test(
	"出る → 守る → 働く。段の番で手前の拠点が味方軍のものなら、耐久を満たして出て、60 秒残れば働く",
	function()
		local state = Heiki.new("Shosha")
		expect(Heiki.susumu(state, 1, nyuryoku(true, true), PARAMS)).toEqual({ "Deta" })
		expect(state).toEqual({
			id = "Shosha",
			jotai = "Mamoru",
			taikyu = 1000,
			nokori = 60,
			deta = 1,
			kowasareta = 0,
			kiki = false,
		})
		expect(Heiki.mukauKa(state, true, true)).toBe(true)
		expect(Heiki.nokoriTextOf(state)).toBe("あと 60 秒")
		expect(susumeru(state, 59, nyuryoku(true, true))).toEqual({})
		expect(state.jotai).toBe("Mamoru")
		expect(state.nokori).toBe(1)
		expect(Heiki.susumu(state, 1, nyuryoku(true, true), PARAMS)).toEqual({ "Hataraita" })
		expect(state.jotai).toBe("Hataraita")
		expect(state.nokori).toBe(0)
		expect(Heiki.mukauKa(state, true, true)).toBe(false)
		expect(Heiki.nokoriTextOf(state)).toBe("作動")
		-- 働いた兵器は、ダメージを受けても、段の番が過ぎても、働いたまま
		expect(susumeru(state, 3, nyuryoku(true, true, 5000))).toEqual({})
		expect(susumeru(state, 3, nyuryoku(false, false))).toEqual({})
		expect(state.jotai).toBe("Hataraita")
		expect(state.kowasareta).toBe(0)
	end
)

test("出た後に手前の拠点を取り返されても、兵器は残って秒を数える", function()
	local state = Heiki.new("Shosha")
	Heiki.susumu(state, 1, nyuryoku(true, true), PARAMS)
	expect(susumeru(state, 60, nyuryoku(true, false))).toEqual({ "Hataraita" })
end)

test(
	"壊れる → 待つ → 出し直し → 守り直して働く。耐久が尽きたら壊され、60 秒後に同じ耐久と秒で出し直す",
	function()
		local state = Heiki.new("Tosekiki")
		Heiki.susumu(state, 1, nyuryoku(true, true), PARAMS)
		-- 10 秒守った所で、毎秒 400 のダメージ。半分以下で危機を 1 回、3 秒目に壊される
		susumeru(state, 10, nyuryoku(true, true))
		expect(Heiki.susumu(state, 1, nyuryoku(true, true, 400), PARAMS)).toEqual({})
		expect(Heiki.susumu(state, 1, nyuryoku(true, true, 400), PARAMS)).toEqual({ "Kiki" })
		expect(state.taikyu).toBe(200)
		expect(Heiki.susumu(state, 1, nyuryoku(true, true, 400), PARAMS)).toEqual({ "Kowasareta" })
		expect(state.jotai).toBe("Kowasareta")
		expect(state.taikyu).toBe(0)
		expect(state.nokori).toBe(60)
		expect(state.kowasareta).toBe(1)
		expect(Heiki.mukauKa(state, true, true)).toBe(false)
		expect(Heiki.nokoriTextOf(state)).toBe("再設置まで 60 秒")
		-- 待つ間はダメージを受けない。60 秒後に出し直す
		expect(susumeru(state, 59, nyuryoku(true, true, 400))).toEqual({})
		expect(Heiki.susumu(state, 1, nyuryoku(true, true, 400), PARAMS)).toEqual({ "Deta" })
		expect(state.jotai).toBe("Mamoru")
		expect(state.taikyu).toBe(1000)
		expect(state.nokori).toBe(60)
		expect(state.deta).toBe(2)
		expect(state.kiki).toBe(false)
		-- 守り直して働く。壊された回数は残る
		expect(susumeru(state, 60, nyuryoku(true, true))).toEqual({ "Hataraita" })
		expect(state.kowasareta).toBe(1)
	end
)

test(
	"出し直す時に手前の拠点が味方軍のものでなければ、味方軍のものになるまで待つ",
	function()
		local state = Heiki.new("Tosekiki")
		Heiki.susumu(state, 1, nyuryoku(true, true), PARAMS)
		expect(Heiki.susumu(state, 1, nyuryoku(true, true, 1000), PARAMS)).toEqual({ "Kowasareta" })
		expect(susumeru(state, 90, nyuryoku(true, false))).toEqual({})
		expect(state.jotai).toBe("Kowasareta")
		expect(state.nokori).toBe(0)
		expect(Heiki.susumu(state, 1, nyuryoku(true, true), PARAMS)).toEqual({ "Deta" })
	end
)

test(
	"同じ回に耐久が尽きて秒も満ちたら、壊された方を先にする。危機は出るたびに 1 回だけ",
	function()
		local state = Heiki.new("Hiyadai")
		Heiki.susumu(state, 1, nyuryoku(true, true), PARAMS)
		susumeru(state, 59, nyuryoku(true, true))
		expect(Heiki.susumu(state, 1, nyuryoku(true, true, 1000), PARAMS)).toEqual({ "Kowasareta" })
		local kiki = Heiki.new("Hiyadai")
		Heiki.susumu(kiki, 1, nyuryoku(true, true), PARAMS)
		expect(Heiki.susumu(kiki, 1, nyuryoku(true, true, 600), PARAMS)).toEqual({ "Kiki" })
		expect(Heiki.susumu(kiki, 1, nyuryoku(true, true, 100), PARAMS)).toEqual({})
	end
)

test(
	"段の番が過ぎたら、守っている兵器と壊されて待つ兵器は片付ける。出ていない兵器は待ったまま",
	function()
		local mamoru = Heiki.new("Shosha")
		Heiki.susumu(mamoru, 1, nyuryoku(true, true), PARAMS)
		expect(Heiki.susumu(mamoru, 1, nyuryoku(false, true), PARAMS)).toEqual({ "Owari" })
		expect(mamoru.jotai).toBe("Owari")
		expect(susumeru(mamoru, 5, nyuryoku(true, true))).toEqual({})
		local koware = Heiki.new("Shosha")
		Heiki.susumu(koware, 1, nyuryoku(true, true), PARAMS)
		Heiki.susumu(koware, 1, nyuryoku(true, true, 1000), PARAMS)
		expect(Heiki.susumu(koware, 1, nyuryoku(false, true), PARAMS)).toEqual({ "Owari" })
		local machi = Heiki.new("Shosha")
		expect(Heiki.susumu(machi, 1, nyuryoku(false, true), PARAMS)).toEqual({})
		expect(machi.jotai).toBe("Machi")
	end
)

test("窓口の耐久は、守っている間だけ決められる（0 にすると次に壊される）", function()
	local state = Heiki.new("Shosha")
	expect(Heiki.setTaikyu(state, 0, PARAMS)).toBe(false)
	Heiki.susumu(state, 1, nyuryoku(true, true), PARAMS)
	expect(Heiki.setTaikyu(state, 5000, PARAMS)).toBe(true)
	expect(state.taikyu).toBe(1000)
	expect(Heiki.setTaikyu(state, 0, PARAMS)).toBe(true)
	expect(Heiki.susumu(state, 1, nyuryoku(true, true), PARAMS)).toEqual({ "Kowasareta" })
end)

test(
	"ダメージは、範囲の中の壊しに来る隊の兵数に比例する（交戦しているかは見ない）。範囲の外と全滅は 0",
	function()
		-- 兵 100 の兵が減らなければ毎秒 50（20 秒で壊す）
		expect(Heiki.damageOf({ { heisu = 100, kyori = 10 } }, 1, PARAMS)).toBe(50)
		expect(Heiki.damageOf({ { heisu = 100, kyori = 30 } }, 2, PARAMS)).toBe(100)
		-- 範囲の外・全滅
		expect(Heiki.damageOf({ { heisu = 100, kyori = 30.1 } }, 1, PARAMS)).toBe(0)
		expect(Heiki.damageOf({ { heisu = 0, kyori = 10 } }, 1, PARAMS)).toBe(0)
		expect(Heiki.damageOf({}, 1, PARAMS)).toBe(0)
		-- 2 隊は足す
		expect(Heiki.damageOf({ { heisu = 40, kyori = 5 }, { heisu = 20, kyori = 5 } }, 1, PARAMS)).toBe(30)
		-- 兵を倒して減らすと、減りが遅くなる（兵数に比例）。33 より少なくすれば、60 秒では壊れない
		expect(Heiki.damageOf({ { heisu = 50, kyori = 5 } }, 1, PARAMS)).toBe(25)
		expect(Heiki.damageOf({ { heisu = 33, kyori = 5 } }, 60, PARAMS) < PARAMS.MaxTaikyu).toBe(true)
		expect(Heiki.damageOf({ { heisu = 100, kyori = 5 } }, 60, PARAMS) > PARAMS.MaxTaikyu).toBe(true)
	end
)

test(
	"兵器を護衛している隊と交戦している壊しに来る隊だけ、ダメージが GoeiChuBairitsu 倍になる（#346）。交戦が切れたら戻る",
	function()
		-- 護衛と交戦中の兵 100 は毎秒 25（半分）。交戦が切れたら毎秒 50 に戻る
		expect(Heiki.damageOf({ { heisu = 100, kyori = 10, goeiChu = true } }, 1, PARAMS)).toBe(25)
		expect(Heiki.damageOf({ { heisu = 100, kyori = 10, goeiChu = false } }, 1, PARAMS)).toBe(50)
		-- 護衛のいない兵器（欄なし）と、護衛でない相手と交戦している隊（kosen だけ）は今までどおり
		expect(Heiki.damageOf({ { heisu = 100, kyori = 10 } }, 1, PARAMS)).toBe(50)
		expect(Heiki.damageOf({ { heisu = 100, kyori = 10, kosen = true } }, 1, PARAMS)).toBe(50)
		-- 2 隊のうち護衛と交戦している隊の分だけ半分
		expect(Heiki.damageOf({ { heisu = 40, kyori = 5, goeiChu = true }, { heisu = 20, kyori = 5 } }, 1, PARAMS)).toBe(
			20
		)
		-- 範囲の外は護衛と交戦していても 0
		expect(Heiki.damageOf({ { heisu = 100, kyori = 30.1, goeiChu = true } }, 1, PARAMS)).toBe(0)
		-- 倍率 1 なら変わらない
		local onaji = table.clone(PARAMS)
		onaji.GoeiChuBairitsu = 1
		expect(Heiki.damageOf({ { heisu = 100, kyori = 10, goeiChu = true } }, 1, onaji)).toBe(50)
	end
)

test(
	"護衛と交戦しているかは、交戦の相手にその兵器を護衛している隊がいるかで決める（#346）",
	function()
		local goei = { MikataA = true }
		expect(Heiki.goeiChuKa({ "MikataA" }, goei)).toBe(true)
		expect(Heiki.goeiChuKa({ "MikataB", "MikataA" }, goei)).toBe(true)
		-- 護衛でない隊（着く前の守りの隊・ほかの戦線の隊）との交戦、交戦なし、護衛のいない兵器
		expect(Heiki.goeiChuKa({ "MikataB" }, goei)).toBe(false)
		expect(Heiki.goeiChuKa({}, goei)).toBe(false)
		expect(Heiki.goeiChuKa({ "MikataA" }, {})).toBe(false)
	end
)

test(
	"両軍が兵器へ向かうのは、守っている間と、次に進めた時に出る間（出る前の判断で手前の拠点へ歩き出さない）",
	function()
		local state = Heiki.new("Shosha")
		-- まだ出ていない: 段の番で手前の拠点が味方軍のものなら、次に進めた時に出るので向かう
		expect(Heiki.mukauKa(state, true, true)).toBe(true)
		expect(Heiki.mukauKa(state, false, true)).toBe(false)
		expect(Heiki.mukauKa(state, true, false)).toBe(false)
		Heiki.susumu(state, 1, nyuryoku(true, true), PARAMS)
		-- 守っている間は、出た後に手前の拠点を取り返されても向かう
		expect(Heiki.mukauKa(state, true, false)).toBe(true)
		-- 壊されて待つ間は向かわない。秒が尽きて、手前の拠点が味方軍のものになるのを待っている間は、なった回から向かう
		Heiki.susumu(state, 1, nyuryoku(true, true, 5000), PARAMS)
		expect(state.jotai).toBe("Kowasareta")
		expect(Heiki.mukauKa(state, true, true)).toBe(false)
		susumeru(state, 60, nyuryoku(true, false))
		expect(state.jotai).toBe("Kowasareta")
		expect(Heiki.mukauKa(state, true, false)).toBe(false)
		expect(Heiki.mukauKa(state, true, true)).toBe(true)
		-- 働いた後と片付けた後は向かわない
		local hataraita = Heiki.new("Shosha")
		Heiki.susumu(hataraita, 1, nyuryoku(true, true), PARAMS)
		susumeru(hataraita, 60, nyuryoku(true, true))
		expect(hataraita.jotai).toBe("Hataraita")
		expect(Heiki.mukauKa(hataraita, true, true)).toBe(false)
		local owari = Heiki.new("Shosha")
		Heiki.susumu(owari, 1, nyuryoku(true, true), PARAMS)
		Heiki.susumu(owari, 1, nyuryoku(false, true), PARAMS)
		expect(owari.jotai).toBe("Owari")
		expect(Heiki.mukauKa(owari, true, true)).toBe(false)
	end
)

test("耐久の割合と、危機の合図の文字列", function()
	local state = Heiki.new("Shosha")
	expect(Heiki.wariaiOf(state, PARAMS)).toBe(0)
	Heiki.susumu(state, 1, nyuryoku(true, true), PARAMS)
	expect(Heiki.wariaiOf(state, PARAMS)).toBe(1)
	Heiki.susumu(state, 1, nyuryoku(true, true, 250), PARAMS)
	expect(Heiki.wariaiOf(state, PARAMS)).toBe(0.75)
	expect(Heiki.kikiTextOf(3, "Shosha")).toBe("3:Shosha")
	expect(Heiki.kikiIdOf("3:Shosha")).toBe("Shosha")
	expect(Heiki.kikiIdOf(nil)).toBe(nil)
	expect(Heiki.kikiIdOf("Shosha")).toBe(nil)
	expect(Heiki.nameOf("Shosha")).toBe("衝車")
	expect(Heiki.nameOf("Nai")).toBe(nil)
end)

test(
	"Config の値（仮）: 60 秒守る・60 秒後に出し直す・守り切り +15・壊され +25・火矢台の士気 20",
	function()
		expect(Config.Heiki).toEqual({
			Interval = 1,
			MamoruByo = 60,
			DashiNaoshiByo = 60,
			DashiNaoshiTaiRate = 0.6,
			MaxTaikyu = 750,
			KogekiKyori = 30,
			DamagePerHei = 0.15,
			GoeiChuBairitsu = 0.5,
			KikiRate = 0.5,
			UtsuKnockback = 30,
			UtsuYoseMin = 10,
			UtsuTodoku = 45,
			ShikiMamotta = 15,
			ShikiKowasareta = 25,
			YaguraShikiSage = 8,
			HatarakiShikiSage = { Iga3 = { Hiyadai = 20 } },
			-- 値の組（#405）。伊賀4 の祭壇の灯（45 秒守る。火薬の策を落とすと 60 秒の組へ）
			Kumi = {
				Tomoshibi = {
					MamoruByo = 45,
					DashiNaoshiByo = 60,
					MaxTaikyu = 400,
					ShikiMamotta = 0,
					ShikiKowasareta = 0,
				},
				TomoshibiNagai = {
					MamoruByo = 60,
					DashiNaoshiByo = 60,
					MaxTaikyu = 400,
					ShikiMamotta = 0,
					ShikiKowasareta = 0,
				},
			},
		})
		expect(Heiki.shikiSageOf("Iga3", "Hiyadai")).toBe(20)
		expect(Heiki.shikiSageOf("Iga3", "Shosha")).toBe(nil)
		expect(Heiki.shikiSageOf("Iga1", "Hiyadai")).toBe(nil)
	end
)

test(
	"士気を下げる入口（Shiki.sageru）は、下がる側の軍の倍率を通し、相手の軍を変えない",
	function()
		local gun = Shiki.newGun(nil, "Iga3")
		local mikata = gun.Mikatagun
		local mae, ato = Shiki.sageru(gun, "Tekigun", 20)
		expect(mae).toBe(80)
		expect(ato).toBe(80 - 20 * Config.Shiki.SageBairitsu.Tekigun)
		expect(gun.Tekigun).toBe(ato)
		expect(gun.Mikatagun).toBe(mikata)
		-- 下限で止まる
		local _, soko = Shiki.sageru(gun, "Tekigun", 100000)
		expect(soko).toBe(Config.Shiki.Min)
	end
)

test(
	"兵器の表に誤りが無い。表のあるステージは伊賀3 と伊賀4（祭壇の灯。#405）で、伊賀1・伊賀2 には兵器も、兵器を狙う部隊も無い",
	function()
		expect(Heiki.check(kyotenOf, monOf, danOf)).toEqual({})
		local stageIds = {}
		for stageId in Heiki.definitions do
			table.insert(stageIds, stageId)
		end
		table.sort(stageIds)
		expect(stageIds).toEqual({ "Iga3", "Iga4" })
		expect(Heiki.listOf("Iga1")).toEqual({})
		expect(Heiki.listOf("Iga2Shin")).toEqual({})
		expect(Heiki.listOf(nil)).toEqual({})
		for stageId, haichi in Haichi.definitions do
			for _, butai in haichi.butai do
				if stageId ~= "Iga3" and stageId ~= "Iga4" then
					expect(butai.heiki).toBe(nil)
					-- 兵器の表が無いので、戦線の部隊が守りに行く兵器も無い
					for _, teigi in Heiki.listOf(stageId) do
						expect(Heiki.mamoruKa(teigi, butai.sensen)).toBe(false)
					end
				end
			end
		end
		-- 誤りは見つかる（門が無い・段が無い）
		local nashi = Heiki.check(kyotenOf, function()
			return {}
		end, function()
			return {}
		end)
		expect(table.find(nashi, "Iga3 の兵器 Shosha の門 OteMon が配置に無い") ~= nil).toBe(true)
		expect(table.find(nashi, "Iga3 の兵器 Shosha の段 Kojo が無い") ~= nil).toBe(true)
	end
)

test(
	"伊賀3 の兵器は 4 つ（投石機 = 竹林・搦手門と櫓 2 つ、衝車 = 前線の陣・大手門、火矢台 = 沢・士気と水門、6 段の衝車 = 中の櫓台・二の丸門）。衝車と火矢台の場所は図から、投石機は竹林の北の口の先（#311）",
	function()
		local list = Heiki.listOf("Iga3")
		local yoyaku = {}
		for _, teigi in list do
			local hataraki = {}
			for _, item in teigi.hataraki do
				table.insert(hataraki, `{item.shurui}:{item.mon or item.gun or table.concat(item.yagura or {}, ",")}`)
			end
			table.insert(
				yoyaku,
				`{teigi.id}/{teigi.name}/{teigi.dan}/{teigi.kyoten}/{teigi.x},{teigi.z}/{table.concat(hataraki, "+")}`
			)
		end
		expect(yoyaku).toEqual({
			-- 図の 400,625・712,700（x − 400、y − 500）。投石機は、図の 165,760（-235,260。壁に囲まれた足場）から、西の竹林の
			-- 拠点の北の口を出てすぐの道の上へ動かした（#311）
			"Tosekiki/投石機/Kojo/NishiTake/-244,110/MonAkeru:KarameteMon+YaguraKuzusu:NinoYaguraNishi,NinoYaguraHigashi",
			"Shosha/衝車/Kojo/ZensenJin/0,125/MonAkeru:OteMon",
			"Hiyadai/火矢台/Kojo/HigashiSawa/312,200/ShikiSageru:Tekigun+MonAkeru:SuiMon",
			-- 6 段の衝車（#245。#344 で井楼から替えた。ID は Seiro のまま）。二の丸門（0,-155）の外側（南）43。手前の拠点は中の櫓台（#340。前は大手曲輪・0,-100）
			"Seiro/衝車/Ninomaru/OkuNaka/0,-112/MonAkeru:NinomaruMon",
		})
		-- 壊しに来る隊（配置の部隊の heiki）: 搦手番 → 投石機、大手番 → 衝車、水門番 → 火矢台。ほかの部隊は狙わない
		local nerau = {}
		for _, butai in (Haichi.get("Iga3") :: Haichi.Haichi).butai do
			if butai.heiki then
				table.insert(nerau, `{butai.id}:{butai.heiki}`)
				expect(butai.gun).toBe("Tekigun")
				expect(butai.hoshin).toBe("Koryaku")
			end
		end
		expect(nerau).toEqual({ "TekiBan1:Tosekiki", "TekiBan2:Shosha", "TekiBan3:Hiyadai", "TekiBan4:Seiro" })
		-- 守りに来る隊（#244 の PM判断 2026-12-03 20:15）: 兵器の手前の拠点が戦線の攻める先の並びにある味方の部隊。
		-- 西の手 → 投石機、大手 → 衝車、東の手 → 火矢台。並びの無い部隊（本陣の守備・敵軍）は守りに来ない
		local mamoru = {}
		for _, butai in (Haichi.get("Iga3") :: Haichi.Haichi).butai do
			for _, teigi in Heiki.listOf("Iga3") do
				if Heiki.mamoruKa(teigi, butai.sensen) then
					table.insert(mamoru, `{butai.id}:{teigi.id}`)
					expect(butai.gun).toBe("Mikatagun")
				end
			end
		end
		-- 6 段の衝車（手前の拠点は中の櫓台。#340）は、7 部隊とも守りに来る（3 つの戦線の並びのどれにも中の櫓台がある。#245）
		expect(mamoru).toEqual({
			"MikataKarma:Tosekiki",
			"MikataKarma:Seiro",
			"MikataRei:Tosekiki",
			"MikataRei:Seiro",
			"MikataYui:Tosekiki",
			"MikataYui:Seiro",
			"MikataAtoza:Shosha",
			"MikataAtoza:Seiro",
			"MikataAun:Hiyadai",
			"MikataAun:Seiro",
			"MikataAnne:Hiyadai",
			"MikataAnne:Seiro",
			"MikataShion:Hiyadai",
			"MikataShion:Seiro",
		})
		local shosha = Heiki.get("Iga3", "Shosha") :: Heiki.Teigi
		expect(Heiki.mamoruKa(shosha, nil)).toBe(false)
		expect(Heiki.mamoruKa(shosha, {})).toBe(false)
		expect(Heiki.mamoruKa(shosha, { "NishiTake", "NishiKuruwa" })).toBe(false)
	end
)

test(
	"壊しに来る攻略の部隊は、兵器の場所を渡されている間だけ兵器へまっすぐ向かう（渡されなければ今までどおり）",
	function()
		local butai: Hoshin.Butai = {
			id = "TekiBan2",
			gun = "Tekigun",
			position = { x = 0, z = 270 },
			hoshin = "Koryaku",
			tanto = "A",
			kyoten = "A",
			atKyoten = true,
		}
		local kyotenList: { Hoshin.Kyoten } = {
			{ id = "A", gun = "Tekigun", honjin = true, x = 0, z = 270, taikyuRate = 1, kogeki = false },
			{ id = "B", gun = "Mikatagun", honjin = true, x = 0, z = 400, taikyuRate = 1, kogeki = false },
		}
		local tsunagari: { Hoshin.Tsunagari } = { { kyotenA = "A", kyotenB = "B" } }
		expect(Hoshin.heikiOf(butai)).toBe(nil)
		local mae = Hoshin.decide(butai, kyotenList, tsunagari, {})
		expect(mae.kind).toBe("Kyoten")
		expect(mae.kyoten).toBe("B")
		butai.heiki = { x = 0, z = 125 }
		local decision = Hoshin.decide(butai, kyotenList, tsunagari, {})
		expect(decision.kind).toBe("Butai")
		expect(decision.butai).toBe(nil)
		-- 兵器の中心でなく、部隊の側へ OkimonoTemae 手前で止まる（#291。箱に将の体が埋まらない）
		expect(decision.position).toEqual({ x = 0, z = 125 + Config.Hoshin.OkimonoTemae })
		expect(decision.riyu).toBe("Koryaku")
		-- 手前に着いた後は、その場にとどまる
		butai.position = { x = 0, z = 125 + Config.Hoshin.OkimonoTemae }
		expect((Hoshin.decide(butai, kyotenList, tsunagari, {})).position).toEqual(butai.position)
		-- 攻略でない部隊は、渡されても向かわない
		butai.hoshin = "Boei"
		expect(Hoshin.heikiOf(butai)).toBe(nil)
	end
)

test(
	"戦線の拠点で待つ部隊は、待つ拠点が手前の拠点の兵器が守られている間、兵器のそばで護衛する。済んだら拠点で待つ（#244 の PM判断 2026-12-03 20:15・#346）",
	function()
		-- A（自分の軍の本陣）— B（落とした自分の戦線の拠点）— C（相手の拠点。B—C は門が閉じていて通れない）
		local kyotenList: { Hoshin.Kyoten } = {
			{ id = "A", gun = "Mikatagun", honjin = true, x = 0, z = 400, taikyuRate = 1, kogeki = false },
			{ id = "B", gun = "Mikatagun", honjin = false, x = 0, z = 270, taikyuRate = 1, kogeki = false },
			{ id = "C", gun = "Tekigun", honjin = true, x = 0, z = 0, taikyuRate = 1, kogeki = false },
		}
		local toji = { Mikatagun = true }
		local tsunagari: { Hoshin.Tsunagari } = {
			{ kyotenA = "A", kyotenB = "B" },
			{ kyotenA = "B", kyotenB = "C", blocked = toji, heitansen = toji },
		}
		local butai: Hoshin.Butai = {
			id = "Mikata",
			gun = "Mikatagun",
			position = { x = 0, z = 270 },
			hoshin = "Koryaku",
			tanto = "A",
			kyoten = "B",
			atKyoten = true,
			sensen = { "B", "C" },
		}
		-- 兵器が出ていない間は、今までどおり戦線の拠点で待つ
		local mae = Hoshin.decide(butai, kyotenList, tsunagari, {})
		expect(mae.kind).toBe("Kyoten")
		expect(mae.kyoten).toBe("B")
		expect(mae.riyu).toBe("Shubi")
		-- 待つ拠点 B が手前の拠点の兵器が守られている間は、兵器のそばで護衛する（理由は護衛。守る兵器の場所と名前を添える。#346）
		butai.heikiMachi = { B = { x = 0, z = 125, name = "衝車" } }
		local mamoru = Hoshin.decide(butai, kyotenList, tsunagari, {})
		expect(mamoru.kind).toBe("Butai")
		expect(mamoru.butai).toBe(nil)
		-- 兵器の中心でなく、部隊の側（拠点 B の側）へ OkimonoTemae 手前（#291）
		local temae = { x = 0, z = 125 + Config.Hoshin.OkimonoTemae }
		expect(mamoru.position).toEqual(temae)
		expect(mamoru.riyu).toBe("Goei")
		expect(mamoru.okimono).toEqual({ x = 0, z = 125, name = "衝車" })
		-- 止まる場所は、護衛の隊がとどまる半径の内
		expect(Config.Hoshin.OkimonoTemae <= Config.Hoshin.GoeiHankei).toBe(true)
		-- 兵器の手前に着いた後（拠点の外）も、同じ判断のままとどまる
		butai.position = temae
		butai.atKyoten = false
		butai.previous = mamoru
		local tsuita = Hoshin.decide(butai, kyotenList, tsunagari, {})
		expect(tsuita.kind).toBe("Butai")
		expect(tsuita.position).toEqual(temae)
		expect(tsuita.riyu).toBe("Goei")
		-- ほかの拠点が手前の兵器だけなら、拠点で待つ
		butai.heikiMachi = { A = { x = 0, z = 330 } }
		expect(Hoshin.decide(butai, kyotenList, tsunagari, {}).kyoten).toBe("B")
		-- 兵器が働いたか壊されたら（表から消えたら）、元の方針へ戻って戦線の拠点へ帰る
		butai.heikiMachi = nil
		local modoru = Hoshin.decide(butai, kyotenList, tsunagari, {})
		expect(modoru.kind).toBe("Kyoten")
		expect(modoru.kyoten).toBe("B")
		-- 攻める先へたどれる間（門が開いた）は、兵器が守られていても攻める
		butai.heikiMachi = { B = { x = 0, z = 125 } }
		local aita: { Hoshin.Tsunagari } = { { kyotenA = "A", kyotenB = "B" }, { kyotenA = "B", kyotenB = "C" } }
		local semeru = Hoshin.decide(butai, kyotenList, aita, {})
		expect(semeru.kind).toBe("Kyoten")
		expect(semeru.kyoten).toBe("C")
		expect(semeru.riyu).toBe("Koryaku")
		-- 戦線の攻める先の並びの無い部隊（伊賀1・伊賀2 の部隊）は、表を渡されても今までどおり
		local narabiNashi: Hoshin.Butai = {
			id = "Mikata",
			gun = "Mikatagun",
			position = { x = 0, z = 270 },
			hoshin = "Koryaku",
			tanto = "A",
			kyoten = "B",
			atKyoten = true,
		}
		local moto = Hoshin.decide(narabiNashi, kyotenList, tsunagari, {})
		narabiNashi.heikiMachi = { A = { x = 0, z = 330 }, B = { x = 0, z = 125 } }
		expect(Hoshin.decide(narabiNashi, kyotenList, tsunagari, {})).toEqual(moto)
	end
)

test(
	"兵器を出し直した時の壊しに来る隊の兵数は、配置の兵数に倍率 0.6 を壊された回数だけ重ねる（1 回目 60、2 回目 36。1 人は残す。#267）",
	function()
		expect(Config.Heiki.DashiNaoshiTaiRate).toBe(0.6)
		expect(Heiki.dashiNaoshiTaiHeisuOf(100, 0)).toBe(100)
		expect(Heiki.dashiNaoshiTaiHeisuOf(100, 1)).toBe(60)
		expect(Heiki.dashiNaoshiTaiHeisuOf(100, 2)).toBe(36)
		expect(Heiki.dashiNaoshiTaiHeisuOf(100, 3)).toBe(22)
		expect(Heiki.dashiNaoshiTaiHeisuOf(150, 1)).toBe(90)
		expect(Heiki.dashiNaoshiTaiHeisuOf(1, 9)).toBe(1)
		expect(Heiki.dashiNaoshiTaiHeisuOf(0, 1)).toBe(0)
		-- 倍率は渡した値でも引ける
		local hanbun = table.clone(Config.Heiki)
		hanbun.DashiNaoshiTaiRate = 0.5
		expect(Heiki.dashiNaoshiTaiHeisuOf(100, 2, hanbun)).toBe(25)
		-- 将が生きて残っている隊は、出し直す兵数まで減らす（多くなければ減らさない）
		expect(Heiki.taiHerasuOf(100, 100, 1)).toBe(40)
		expect(Heiki.taiHerasuOf(60, 100, 2)).toBe(24)
		expect(Heiki.taiHerasuOf(36, 100, 2)).toBe(0)
		expect(Heiki.taiHerasuOf(5, 100, 1)).toBe(0)
		expect(Heiki.taiHerasuOf(60, 100, 2, hanbun)).toBe(35)
	end
)

test(
	"兵器を出し直す時の隊の扱い: 将が生きていれば出し直さない。将が倒れて兵が残るか軍団が退場していなければ残りを片付け、退場していれば出し直す（#267）",
	function()
		local function handan(joninAru: boolean, shuryo: boolean, taoreta: boolean, butaiAru: boolean, taijo: boolean)
			return Heiki.taiHandanOf({
				joninAru = joninAru,
				shuryo = shuryo,
				taoreta = taoreta,
				butaiAru = butaiAru,
				taijo = taijo,
			})
		end
		expect(handan(false, false, false, false, true)).toBe("Nashi")
		expect(handan(true, true, true, false, true)).toBe("Nashi")
		expect(handan(true, false, false, true, false)).toBe("Iru")
		-- 将だけ生きて兵が尽きた（単騎）も、将がいる間は出し直さない
		expect(handan(true, false, false, false, false)).toBe("Iru")
		expect(handan(true, false, true, true, false)).toBe("Katazuke")
		expect(handan(true, false, true, false, false)).toBe("Katazuke")
		expect(handan(true, false, true, true, true)).toBe("Katazuke")
		expect(handan(true, false, true, false, true)).toBe("Dasu")
	end
)

test(
	"兵器を出し直す時の隊の扱い: 倒れた将が待てば自分で戻る間（帳簿の再起待ち。#366）は、残りを片付けず出し直さない（Matsu）。戻った後は Iru、もう戻らない撃破の後は今までどおり",
	function()
		-- 欄 modoru だけで決まる（兵器の側は、戻る仕組みを知らない）
		local function handan(taoreta: boolean, butaiAru: boolean, taijo: boolean, modoru: boolean?)
			return Heiki.taiHandanOf({
				joninAru = true,
				shuryo = false,
				taoreta = taoreta,
				butaiAru = butaiAru,
				taijo = taijo,
				modoru = modoru,
			})
		end
		expect(handan(true, true, false, true)).toBe("Matsu")
		expect(handan(true, false, false, true)).toBe("Matsu")
		-- 将が生きていれば、欄があっても Iru。欄が false・省いた時は今までどおり
		expect(handan(false, true, false, true)).toBe("Iru")
		expect(handan(true, true, false, false)).toBe("Katazuke")
		expect(handan(true, false, true, false)).toBe("Dasu")
		expect(handan(true, false, true, nil)).toBe("Dasu")
		expect(Heiki.taiHandanOf({
			joninAru = false,
			shuryo = false,
			taoreta = true,
			butaiAru = false,
			taijo = true,
			modoru = true,
		})).toBe("Nashi")

		-- 帳簿と合わせて通す（HeikiService の taiHandan と同じ読み方。再起してよい回数 1 の隊）
		local state = Gundan.new()
		assert(Gundan.add(state, {
			id = "Tai",
			gun = "Tekigun",
			kind = "Jonin",
			jonin = "TaiSho",
			saihenMax = 30,
			heisu = { Tai = 30 },
			butai = "Tai",
			yobihei = 60,
			saikiKaisu = 1,
		}))
		local gundan = Gundan.get(state, "Tai") :: Gundan.Gundan
		local function ima(): Heiki.TaiHandan
			local taoreta = gundan.jotai == "Saikimachi" or gundan.jotai == "Taijo"
			return handan(taoreta, gundan.heisu.Tai ~= nil, gundan.jotai == "Taijo", Gundan.modoruMachiKa(gundan))
		end
		expect(ima()).toBe("Iru")
		-- 1 回目の撃破: 再起を待つ。残った兵がいても、敗走で外された後も、出し直さない（帳簿も出し直しを断る）
		Gundan.gekiha(state, "Tai", 100)
		expect(ima()).toBe("Matsu")
		expect(Gundan.removeButai(state, "Tai", "Haiso")).toBe(30)
		expect(ima()).toBe("Matsu")
		expect(Gundan.dashinaosu(state, "Tai", "Tai", 20) ~= nil).toBe(true)
		-- 再起で戻った: 戦場にいる
		expect(Gundan.saiki(state, "Tai", "Kyoten", 100 + Config.Gundan.SaikiDelay, nil)).toBe(
			Config.Gundan.SaikiHealth
		)
		expect(ima()).toBe("Iru")
		-- 2 回目の撃破: もう戻らない。軍団が退場しているので出し直す（今までどおり）
		expect(Gundan.gekiha(state, "Tai", 300)).toBe("Taijo")
		expect(ima()).toBe("Dasu")
		expect(Gundan.dashinaosu(state, "Tai", "Tai", 20)).toBe(nil)
		expect(ima()).toBe("Iru")
		-- 出し直した隊は、将が倒れたら戻らない（残った兵が敗走する印。#212）。兵が残る間は片付け
		Gundan.gekiha(state, "Tai", 400)
		expect(Gundan.modoruMachiKa(gundan)).toBe(false)
		expect(ima()).toBe("Katazuke")
		expect(Gundan.removeButai(state, "Tai", "Haiso")).toBe(20)
		expect(ima()).toBe("Dasu")
	end
)

test(
	"櫓（#245・#311）: 伊賀3 は外の門の線の壁の上の、搦手門の東脇と大手門の西脇の 2 つ。投石機の働きで崩れ、2 つとも崩れるまで 6 段の衝車は出ない（段の番で、手前の拠点が味方軍のものでも待つ）。井楼が働くと二の丸門。伊賀1・伊賀2 に櫓は無い",
	function()
		local ichi = {}
		for _, yagura in Heiki.yaguraListOf("Iga3") do
			table.insert(ichi, `{yagura.id}/{yagura.name}/{yagura.x},{yagura.z}`)
		end
		-- 門の線（z 65）の上の、門の中心（搦手門 -240・大手門 0）から 42。前は門の線の内側の高い台（-174,48 と 56,48）で、通常の
		-- カメラでは画の右上の HUD の下になった。その前は図の 227,337・573,337（二の丸門の東西）で、どこからも見えなかった（#311）
		expect(ichi).toEqual({
			"NinoYaguraNishi/搦手門の櫓/-198,65",
			"NinoYaguraHigashi/大手門の櫓/-42,65",
		})
		expect(Heiki.yaguraListOf("Iga1")).toEqual({})
		expect(Heiki.yaguraListOf("Iga2Shin")).toEqual({})
		expect(Heiki.yaguraListOf(nil)).toEqual({})
		expect(Config.Heiki.YaguraShikiSage).toBe(8)
		-- 崩すのは投石機（3 段）。二の丸門の衝車（6 段）は 2 つとも崩れるまで出ない
		local tosekiki = Heiki.get("Iga3", "Tosekiki") :: Heiki.Teigi
		local seiro = Heiki.get("Iga3", "Seiro") :: Heiki.Teigi
		expect(tosekiki.hataraki[2]).toEqual({
			shurui = "YaguraKuzusu",
			yagura = { "NinoYaguraNishi", "NinoYaguraHigashi" },
		})
		expect(seiro.yagura).toEqual({ "NinoYaguraNishi", "NinoYaguraHigashi" })
		expect(seiro.hataraki).toEqual({ { shurui = "MonAkeru", mon = "NinomaruMon" } })
		expect(Heiki.dekiruKa(seiro, {})).toBe(false)
		expect(Heiki.dekiruKa(seiro, { NinoYaguraNishi = true })).toBe(false)
		expect(Heiki.dekiruKa(seiro, { NinoYaguraNishi = true, NinoYaguraHigashi = true })).toBe(true)
		-- 欄の無い兵器は、櫓を見ない
		expect(Heiki.dekiruKa(tosekiki, {})).toBe(true)
		-- 櫓が残る間は待ったまま。両軍も兵器の場所へ向かわない
		local state = Heiki.new("Seiro")
		local matsu = nyuryoku(true, true)
		matsu.dekiru = false
		for _ = 1, 5 do
			expect(Heiki.susumu(state, 1, matsu, PARAMS)).toEqual({})
		end
		expect(state.jotai).toBe("Machi")
		expect(Heiki.mukauKa(state, true, true, false)).toBe(false)
		expect(Heiki.mukauKa(state, true, true, true)).toBe(true)
		-- 崩れたら出る。守り切ると働く
		local deru = nyuryoku(true, true)
		deru.dekiru = true
		expect(Heiki.susumu(state, 1, deru, PARAMS)).toEqual({ "Deta" })
		local hataraita = false
		for _ = 1, PARAMS.MamoruByo do
			for _, dekigoto in Heiki.susumu(state, 1, deru, PARAMS) do
				hataraita = hataraita or dekigoto == "Hataraita"
			end
		end
		expect(hataraita).toBe(true)
		-- 壊された後の出し直しも、櫓を見る
		local kowasu = Heiki.new("Seiro")
		Heiki.susumu(kowasu, 1, deru, PARAMS)
		expect(Heiki.susumu(kowasu, 1, nyuryoku(true, true, PARAMS.MaxTaikyu), PARAMS)).toEqual({ "Kowasareta" })
		for _ = 1, PARAMS.DashiNaoshiByo + 3 do
			expect(Heiki.susumu(kowasu, 1, matsu, PARAMS)).toEqual({})
		end
		expect(Heiki.susumu(kowasu, 1, deru, PARAMS)).toEqual({ "Deta" })
		-- 表の誤り: 崩す兵器の無い櫓を待つ兵器・表に無い櫓
		expect(Heiki.check(kyotenOf, monOf, danOf)).toEqual({})
	end
)

test(
	"罠の置物の場所を渡された部隊は、渡されている間、方針によらず置物の手前へ向かう。渡されなくなれば元の判断（#289）",
	function()
		local butai: Hoshin.Butai = {
			id = "MikataRei",
			gun = "Mikatagun",
			position = { x = 0, z = 400 },
			hoshin = "Koryaku",
			tanto = "B",
			kyoten = "B",
			atKyoten = true,
		}
		local kyotenList: { Hoshin.Kyoten } = {
			{ id = "A", gun = "Tekigun", honjin = true, x = 0, z = 270, taikyuRate = 1, kogeki = false },
			{ id = "B", gun = "Mikatagun", honjin = true, x = 0, z = 400, taikyuRate = 1, kogeki = false },
		}
		local tsunagari: { Hoshin.Tsunagari } = { { kyotenA = "A", kyotenB = "B" } }
		expect(Hoshin.wanaOf(butai)).toBe(nil)
		local mae = Hoshin.decide(butai, kyotenList, tsunagari, {})
		expect(mae.kind).toBe("Kyoten")
		expect(mae.kyoten).toBe("A")
		butai.wana = { x = 45, z = 330 }
		local decision = Hoshin.decide(butai, kyotenList, tsunagari, {})
		expect(decision.kind).toBe("Butai")
		expect(decision.butai).toBe(nil)
		-- 置物の手前（OkimonoTemae。#291）で止まる
		local temae = Hoshin.okimonoTemaeOf(butai, { x = 45, z = 330 })
		local kyori = math.sqrt((temae.x - 45) ^ 2 + (temae.z - 330) ^ 2)
		expect(math.abs(kyori - Config.Hoshin.OkimonoTemae) < 1e-6).toBe(true)
		expect(kyori < Config.Wana.KowasuKyori).toBe(true)
		expect(decision.position).toEqual(temae)
		-- 防衛の部隊も向かう（罠ごと・方針ごとの分岐は無い）
		butai.hoshin = "Boei"
		expect((Hoshin.decide(butai, kyotenList, tsunagari, {})).position).toEqual(temae)
		-- 壊した後（渡されない）は元の目標へ戻る
		butai.hoshin = "Koryaku"
		butai.wana = nil
		expect((Hoshin.decide(butai, kyotenList, tsunagari, {})).kyoten).toBe("A")
		-- 兵器を壊しに行く隊は兵器が先
		butai.heiki = { x = 0, z = 125 }
		butai.wana = { x = 45, z = 330 }
		expect((Hoshin.decide(butai, kyotenList, tsunagari, {})).position).toEqual(
			Hoshin.okimonoTemaeOf(butai, { x = 0, z = 125 })
		)
		expect(Config.Hoshin.OkimonoTemae < Config.Heiki.KogekiKyori).toBe(true)
	end
)

test(
	"手前の拠点を待つ兵器（#300）: 段の番で、出る前か壊された後で、拠点が味方軍のものでない間だけ",
	function()
		local state = Heiki.new("Seiro")
		expect(Heiki.kyotenMachiKa(state, true, false)).toBe(true)
		-- 拠点が味方軍のもの・段の番でない・櫓が残っている間は、拠点を待っているのではない
		expect(Heiki.kyotenMachiKa(state, true, true)).toBe(false)
		expect(Heiki.kyotenMachiKa(state, false, false)).toBe(false)
		expect(Heiki.kyotenMachiKa(state, true, false, false)).toBe(false)
		-- 出た後に拠点を取り返されても、兵器は残って秒を数える（待っていない）
		Heiki.susumu(state, 1, nyuryoku(true, true), PARAMS)
		expect(state.jotai).toBe("Mamoru")
		expect(Heiki.kyotenMachiKa(state, true, false)).toBe(false)
		-- 壊された後は、出し直しの秒の途中でも、拠点が戻らなければ待っている
		Heiki.susumu(state, 1, nyuryoku(true, false, PARAMS.MaxTaikyu), PARAMS)
		expect(state.jotai).toBe("Kowasareta")
		expect(state.nokori > 0).toBe(true)
		expect(Heiki.kyotenMachiKa(state, true, false)).toBe(true)
		expect(Heiki.kyotenMachiKa(state, true, true)).toBe(false)
		-- 働いた兵器と片付けた兵器は待たない
		local hataraita = Heiki.new("Shosha")
		Heiki.susumu(hataraita, 1, nyuryoku(true, true), PARAMS)
		Heiki.susumu(hataraita, PARAMS.MamoruByo, nyuryoku(true, false), PARAMS)
		expect(hataraita.jotai).toBe("Hataraita")
		expect(Heiki.kyotenMachiKa(hataraita, true, false)).toBe(false)
	end
)

test(
	"手前の拠点を待つ間の目標の文（#300）: 名前を並べ、3 つからは「拠点」。1 度も落としていなければ「落とせ」",
	function()
		expect(Heiki.torikaeseTextOf({}, true)).toBe(nil)
		expect(Heiki.torikaeseTextOf({ "大手曲輪" }, true)).toBe("大手曲輪を取り返せ！")
		expect(Heiki.torikaeseTextOf({ "西の竹林", "東の沢" }, true)).toBe(
			"西の竹林・東の沢を取り返せ！"
		)
		expect(Heiki.torikaeseTextOf({ "前線の陣", "西の竹林", "東の沢" }, true)).toBe(
			"拠点を取り返せ！"
		)
		expect(Heiki.torikaeseTextOf({ "西の竹林" }, false)).toBe("西の竹林を落とせ！")
		expect(Heiki.torikaeseTextOf({ "前線の陣", "西の竹林", "東の沢" }, false)).toBe(
			"拠点を落とせ！"
		)
		-- 兵器の表の手前の拠点は、配置の拠点の名前から文が作れる
		for stageId, list in Heiki.definitions do
			local haichi = Haichi.get(stageId)
			for _, teigi in list do
				local name: string? = nil
				for _, kyoten in if haichi then haichi.kyoten else {} do
					if kyoten.id == teigi.kyoten then
						name = kyoten.name
					end
				end
				expect(name ~= nil).toBe(true)
				expect(Heiki.torikaeseTextOf({ name :: string }, true)).toBe(`{name :: string}を取り返せ！`)
			end
		end
	end
)

test(
	"窓口で残り秒を決めると、守っている兵器は次に進めた時に働き、壊された兵器は出し直す。待っている・済んだ兵器は変えない",
	function()
		local state = Heiki.new("Tosekiki")
		expect(Heiki.setNokori(state, 3)).toBe(false)
		Heiki.susumu(state, 1, { ban = true, kyotenMikata = true, damage = 0 })
		expect(state.jotai).toBe("Mamoru")
		expect(state.nokori).toBe(Config.Heiki.MamoruByo)
		expect(Heiki.setNokori(state, 3)).toBe(true)
		expect(state.nokori).toBe(3)
		expect(Heiki.susumu(state, 1, { ban = true, kyotenMikata = true, damage = 0 })).toEqual({})
		-- 負の値は 0。次に進めた時に働く
		expect(Heiki.setNokori(state, -5)).toBe(true)
		expect(state.nokori).toBe(0)
		expect(Heiki.susumu(state, 1, { ban = true, kyotenMikata = true, damage = 0 })).toEqual({ "Hataraita" })
		expect(Heiki.setNokori(state, 3)).toBe(false)
		-- 壊された兵器は、出し直しまでの秒
		local kowasu = Heiki.new("Shosha")
		Heiki.susumu(kowasu, 1, { ban = true, kyotenMikata = true, damage = 0 })
		Heiki.susumu(kowasu, 1, { ban = true, kyotenMikata = true, damage = Config.Heiki.MaxTaikyu })
		expect(kowasu.jotai).toBe("Kowasareta")
		expect(Heiki.setNokori(kowasu, 0)).toBe(true)
		expect(Heiki.susumu(kowasu, 1, { ban = true, kyotenMikata = true, damage = 0 })).toEqual({ "Deta" })
	end
)

test(
	"兵器が出るのは、段の番と手前の拠点（と櫓）だけで決まる。守りに来る部隊が着くのを待たない（#346 の do 0。#322 の 110 秒の Machi は手前の拠点を待っていた）",
	function()
		-- 段の番でも、手前の拠点が味方軍のものでない間は、何秒進めても出ない（待っているのは拠点）
		local state = Heiki.new("Shosha")
		for _ = 1, 110 do
			expect(Heiki.susumu(state, 1, { ban = true, kyotenMikata = false, damage = 0 })).toEqual({})
		end
		expect(state.jotai).toBe("Machi")
		expect(Heiki.machiRiyuOf(state, true, false)).toBe("Kyoten")
		-- 手前の拠点が味方軍のものになった次の回に出る。入力に部隊は無い（守りに来る部隊がどこにいても同じ）
		expect(Heiki.machiRiyuOf(state, true, true)).toBe(nil)
		expect(Heiki.susumu(state, 1, { ban = true, kyotenMikata = true, damage = 0 })).toEqual({ "Deta" })
		expect(state.jotai).toBe("Mamoru")
		expect(Heiki.machiRiyuOf(state, true, true)).toBe(nil)
		-- 待っているものは、段の番 → 手前の拠点 → 櫓 の順に見る
		local machi = Heiki.new("Seiro")
		expect(Heiki.machiRiyuOf(machi, false, false, false)).toBe("Ban")
		expect(Heiki.machiRiyuOf(machi, true, false, false)).toBe("Kyoten")
		expect(Heiki.machiRiyuOf(machi, true, true, false)).toBe("Yagura")
		expect(Heiki.machiRiyuOf(machi, true, true, true)).toBe(nil)
	end
)

test(
	"伊賀3 の 6 段の頭の兵器（ID は Seiro）は、見た目の種類も名前も衝車で、働きは二の丸門を開ける。大手門の衝車と同じ形と動きを、行の門で使う（#344）",
	function()
		local seiro = Heiki.get("Iga3", "Seiro") :: Heiki.Teigi
		local shosha = Heiki.get("Iga3", "Shosha") :: Heiki.Teigi
		expect(seiro.mitame).toBe("Shosha")
		expect(seiro.mitame).toBe(shosha.mitame)
		expect(seiro.name).toBe("衝車")
		expect(Heiki.nameOf("Seiro")).toBe("衝車")
		expect(seiro.hataraki).toEqual({ { shurui = "MonAkeru", mon = "NinomaruMon" } })
		-- 出る段・手前の拠点・櫓が 2 つとも崩れるまで出ない決まりは前のまま
		expect(seiro.dan).toBe("Ninomaru")
		expect(seiro.kyoten).toBe("OkuNaka")
		expect(seiro.yagura).toEqual({ "NinoYaguraNishi", "NinoYaguraHigashi" })
		expect(Heiki.dekiruKa(seiro, { NinoYaguraNishi = true })).toBe(false)
		expect(Heiki.dekiruKa(seiro, { NinoYaguraNishi = true, NinoYaguraHigashi = true })).toBe(true)
		-- 見た目の種類は、門の前まで進んで打つ形（#312）。狙う先（進む先・揺らす扉）は、行の働きの門から引く
		local mitame = OkimonoMitame.get(seiro.mitame) :: OkimonoMitame.Teigi
		expect(mitame.susumu ~= nil).toBe(true)
		expect(mitame.nerai).toBe("Mon")
		local function monIchiOf(id: string): OkimonoMitame.Ten?
			for _, mon in ((Haichi.get("Iga3") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi).mon or {} do
				if mon.id == id then
					return { x = mon.x, z = mon.z }
				end
			end
			return nil
		end
		local function nashi(_id: string): OkimonoMitame.Ten?
			return nil
		end
		expect(OkimonoMitame.neraiOf(seiro.mitame, seiro.hataraki, monIchiOf, nashi)).toEqual({
			{ x = 0, z = -155, mon = "NinomaruMon" },
		})
		expect(OkimonoMitame.neraiOf(shosha.mitame, shosha.hataraki, monIchiOf, nashi)).toEqual({
			{ x = 0, z = 65, mon = "OteMon" },
		})
		-- 働いてから二の丸門が開くまで（門まで 43: 進む 27 ÷ 9 = 3 秒 + 最後の一打 2.31 秒）
		expect(math.abs(OkimonoMitame.monAkeruMachiOf(seiro.mitame, 43) - 5.31) < 1e-9).toBe(true)
		-- 目標の文は衝車
		expect(Serifu.textOf("DankaiIga3Ninomaru")).toBe("衝車を守り、二の丸の拠点を 2 つ落とせ！")
		-- 井楼の形は表に残してある（ほかのステージで使える）。伊賀3 の行は使わない
		expect(OkimonoMitame.katachiOf("Seiro", "Mamoru") ~= nil).toBe(true)
		for _, teigi in Heiki.listOf("Iga3") do
			expect(teigi.mitame ~= "Seiro").toBe(true)
			expect(string.find(teigi.name, "井楼", 1, true)).toBe(nil)
		end
	end
)

--------------------------------------------------------------------------------------------------------------------
-- 守っている間に撃ち続ける（#345）
--------------------------------------------------------------------------------------------------------------------

test(
	"撃ち続ける欄（#345）: 伊賀3 は投石機と火矢台だけ。撃つ間隔・着弾の中心・散らばり・当たりの半径・1 発の上限を表の行から引ける。着弾は、兵器から見て門の手前（壁の陰にならない側）で、壊しに来る隊が出る所のそば",
	function()
		local yoyaku: { [string]: string } = {}
		for _, teigi in Heiki.listOf("Iga3") do
			local utsu = teigi.utsu
			if utsu then
				yoyaku[teigi.id] =
					`{utsu.hajime}/{utsu.kankaku}/{utsu.x},{utsu.z}/{utsu.chirashi}/{utsu.hankei}/{utsu.kazu}/{tostring(
						utsu.futtobi
					)}`
			end
		end
		expect(yoyaku).toEqual({
			-- 投石機: 約 6 秒ごと。搦手門の前の土橋の北の端。石は吹き飛ばす
			Tosekiki = "2/6/-240,78/8/9/3/true",
			-- 火矢台: 約 4 秒ごと。東の沢の北寄り。火矢はその場で倒す
			Hiyadai = "2/4/300,168/8/8/2/nil",
		})
		-- 衝車 2 つは撃たない（守っている間は丸太を引いて構えるだけ。形の表）
		expect((Heiki.get("Iga3", "Shosha") :: Heiki.Teigi).utsu).toBe(nil)
		expect((Heiki.get("Iga3", "Seiro") :: Heiki.Teigi).utsu).toBe(nil)
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
		for _, teigi in Heiki.listOf("Iga3") do
			local utsu = teigi.utsu
			if utsu then
				-- 60 秒の間に撃つ数（約 6 秒ごとなら 10 発、約 4 秒ごとなら 15 回）。1 発で倒すのは数体まで（控えめ）
				local kazu = OkimonoMitame.utsuKazuOf(utsu.hajime, utsu.kankaku, Config.Heiki.MamoruByo - 0.01)
				expect(kazu).toBe(if teigi.id == "Tosekiki" then 10 else 15)
				expect(utsu.kazu >= 1 and utsu.kazu <= 3).toBe(true)
				-- 着弾の中心は、兵器から 25〜40（通常のカメラで、兵器のそばから弧と着弾が画に入る距離）
				local dx, dz = utsu.x - teigi.x, utsu.z - teigi.z
				local kyori = math.sqrt(dx * dx + dz * dz)
				expect(kyori >= 25 and kyori <= 40).toBe(true)
				-- 門の線（壁。上の端 26.6）の手前（南）で、散らばりと半径を足しても壁の向こうへ出ない
				for _, mon in mejirushi.mon :: { Haichi.MonIchi } do
					if mon.z < teigi.z then
						expect(utsu.z - utsu.chirashi / 2 > mon.z + Config.Mon.Atsusa / 2).toBe(true)
					end
				end
				-- 壊しに来る隊が兵器を削る所が、着弾の半径 + 下忍の個体の広がりの内（倒れる個体がいる所）。削る所は、持ち場
				-- （配置の拠点 + deruZure）が兵器を壊せる距離の内ならそこ、外なら持ち場から兵器へまっすぐ来て、兵器を壊せる距離の
				-- 縁に着いた所（水門番は沢の外の持ち場から火矢台へ歩く。#367）
				for _, butai in haichi.butai do
					if butai.heiki == teigi.id then
						local kyoten = mejirushi.kyoten[butai.kyoten]
						local zure = butai.deruZure or { x = 0, z = 0 }
						local mx, mz = kyoten.x + zure.x - teigi.x, kyoten.z + zure.z - teigi.z
						local made = math.sqrt(mx * mx + mz * mz)
						local fuchi = math.min(made, Config.Heiki.KogekiKyori) / math.max(made, 1e-6)
						local bx, bz = teigi.x + mx * fuchi - utsu.x, teigi.z + mz * fuchi - utsu.z
						expect(math.sqrt(bx * bx + bz * bz) <= utsu.hankei + Config.GeninKotai.Spread).toBe(true)
					end
				end
			end
		end
	end
)

test(
	"着弾の当たり（#345）: 着弾から半径の内の、相手の軍の下忍の個体を、近い順に上限まで倒す。味方の軍の体と将の体には当たらない",
	function()
		local utsu: Heiki.Utsu = { hajime = 2, kankaku = 6, x = 0, z = 0, chirashi = 0, hankei = 9, kazu = 3 }
		local mato: { Heiki.Mato } = {
			{ x = 108, z = 50, gun = "Tekigun", shurui = "Genin" }, -- 1: 8
			{ x = 101, z = 50, gun = "Mikatagun", shurui = "Genin" }, -- 2: 味方の下忍（いちばん近い）
			{ x = 100, z = 52, gun = "Tekigun", shurui = "Jonin" }, -- 3: 敵の将の体
			{ x = 100, z = 47, gun = "Tekigun", shurui = "Genin" }, -- 4: 3
			{ x = 100, z = 59.1, gun = "Tekigun", shurui = "Genin" }, -- 5: 9.1（半径の外）
			{ x = 95, z = 50, gun = "Tekigun", shurui = "Genin" }, -- 6: 5
			{ x = 100, z = 41, gun = "Tekigun", shurui = "Genin" }, -- 7: 9（半径ちょうど）
			{ x = 100, z = 50, gun = "Tekigun", shurui = "" }, -- 8: 種類の分からない体
		}
		-- 近い順に 3 体。味方・将・種類の分からない体・半径の外は選ばない
		expect(Heiki.ataruOf(utsu, 100, 50, mato, "Mikatagun")).toEqual({ 4, 6, 1 })
		-- 上限を増やすと、半径ちょうどの体まで
		local oi = table.clone(utsu)
		oi.kazu = 10
		expect(Heiki.ataruOf(oi, 100, 50, mato, "Mikatagun")).toEqual({ 4, 6, 1, 7 })
		-- 半径を狭めると減る。上限 0 と候補なしは空
		local semai = table.clone(oi)
		semai.hankei = 4
		expect(Heiki.ataruOf(semai, 100, 50, mato, "Mikatagun")).toEqual({ 4 })
		local zero = table.clone(oi)
		zero.kazu = 0
		expect(Heiki.ataruOf(zero, 100, 50, mato, "Mikatagun")).toEqual({})
		expect(Heiki.ataruOf(utsu, 100, 50, {}, "Mikatagun")).toEqual({})
		-- 着弾が離れていれば誰にも当たらない
		expect(Heiki.ataruOf(utsu, 300, 300, mato, "Mikatagun")).toEqual({})
		-- 同じ距離は、候補の並びの順
		local onaji: { Heiki.Mato } = {
			{ x = 3, z = 0, gun = "Tekigun", shurui = "Genin" },
			{ x = -3, z = 0, gun = "Tekigun", shurui = "Genin" },
			{ x = 0, z = 3, gun = "Tekigun", shurui = "Genin" },
		}
		local futatsu = table.clone(utsu)
		futatsu.kazu = 2
		expect(Heiki.ataruOf(futatsu, 0, 0, onaji, "Mikatagun")).toEqual({ 1, 2 })
		-- 持ち主の軍を替えると、当たる軍が替わる（軍の名前を決め打ちにしていない）
		expect(Heiki.ataruOf(oi, 100, 50, mato, "Tekigun")).toEqual({ 2 })
	end
)

test(
	"着く所を敵へ寄せる（#345 の PM判断 2026-12-06）: 敵の下忍の個体がいなければ行の場所。味方の軍の体と将の体は数えない。兵器から 10 未満と、届く距離の外は数えない",
	function()
		local utsu: Heiki.Utsu = { hajime = 2, kankaku = 6, x = 0, z = 0, chirashi = 8, hankei = 9, kazu = 3 }
		-- 兵器は (100, 200)、行の場所は (104, 168)
		local function yose(mato: { Heiki.Mato }, kae: Heiki.Utsu?, mochinushi: string?): { number }
			return { Heiki.yoseOf(kae or utsu, 100, 200, 104, 168, mato, mochinushi or "Mikatagun", PARAMS) }
		end
		-- 誰もいなければ行の場所（数えた体は 0）
		expect(yose({})).toEqual({ 104, 168, 0 })
		-- 味方の軍の下忍・敵の将の体・種類の分からない体だけなら、行の場所のまま
		expect(yose({
			{ x = 100, z = 180, gun = "Mikatagun", shurui = "Genin" },
			{ x = 100, z = 180, gun = "Tekigun", shurui = "Jonin" },
			{ x = 100, z = 180, gun = "Tekigun", shurui = "" },
		})).toEqual({ 104, 168, 0 })
		-- 兵器から 10 未満（9.9）と、届く距離 45 の外（45.1）は数えない
		expect(yose({
			{ x = 100, z = 190.1, gun = "Tekigun", shurui = "Genin" },
			{ x = 100, z = 154.9, gun = "Tekigun", shurui = "Genin" },
			{ x = 107, z = 207, gun = "Tekigun", shurui = "Genin" },
		})).toEqual({ 104, 168, 0 })
		-- ちょうど 10 と、ちょうど 45 は数える（1 体なら、その体の所）
		expect(yose({ { x = 100, z = 190, gun = "Tekigun", shurui = "Genin" } })).toEqual({ 100, 190, 1 })
		expect(yose({ { x = 145, z = 200, gun = "Tekigun", shurui = "Genin" } })).toEqual({ 145, 200, 1 })
		-- 数えない体は、固まりの数にも重心にも入らない
		expect(yose({
			{ x = 100, z = 180, gun = "Tekigun", shurui = "Genin" },
			{ x = 102, z = 180, gun = "Mikatagun", shurui = "Genin" },
			{ x = 104, z = 180, gun = "Tekigun", shurui = "Jonin" },
			{ x = 100, z = 192, gun = "Tekigun", shurui = "Genin" }, -- 兵器から 8
		})).toEqual({ 100, 180, 1 })
		-- 持ち主の軍を替えると、数える軍が替わる（軍の名前を決め打ちにしていない）
		expect(yose({
			{ x = 100, z = 180, gun = "Tekigun", shurui = "Genin" },
			{ x = 120, z = 200, gun = "Mikatagun", shurui = "Genin" },
		}, nil, "Tekigun")).toEqual({ 120, 200, 1 })
	end
)

test(
	"着く所を敵へ寄せる（#345）: いちばん固まっている所（半径の内の数が多い中心）の、仲間の重心。同じ数なら兵器に近い方。届く距離は行の欄 todoku で替えられる",
	function()
		local utsu: Heiki.Utsu = { hajime = 2, kankaku = 6, x = 0, z = 0, chirashi = 8, hankei = 9, kazu = 3 }
		local function teki(x: number, z: number): Heiki.Mato
			return { x = x, z = z, gun = "Tekigun", shurui = "Genin" }
		end
		local function yose(mato: { Heiki.Mato }, kae: Heiki.Utsu?): { number }
			return { Heiki.yoseOf(kae or utsu, 0, 0, 4, -32, mato, "Mikatagun", PARAMS) }
		end
		-- 近くの 1 体（兵器から 12）より、遠くの 3 体の固まり（兵器から約 30）へ。着く所は 3 体の重心
		expect(yose({ teki(12, 0), teki(0, -30), teki(3, -30), teki(-3, -33) })).toEqual({ 0, -31, 4 })
		-- 半径 9 の外の体は、同じ固まりに数えない（2 体と 1 体。2 体の重心へ）
		expect(yose({ teki(20, 0), teki(26, 0), teki(40, 0) })).toEqual({ 23, 0, 3 })
		-- 同じ数の固まりが 2 つなら、中心の体が兵器に近い方（並びの順では決めない）
		expect(yose({ teki(0, -30), teki(0, -34), teki(15, 0), teki(19, 0) })).toEqual({ 17, 0, 4 })
		expect(yose({ teki(15, 0), teki(19, 0), teki(0, -30), teki(0, -34) })).toEqual({ 17, 0, 4 })
		-- 兵器からの距離も同じなら、並びの先
		expect(yose({ teki(0, -20), teki(20, 0) })).toEqual({ 0, -20, 2 })
		-- 長く並んだ列は、半径の内の数がいちばん多い中心の周りだけを数える（列の全部の重心にしない）
		expect(yose({ teki(12, 0), teki(18, 0), teki(24, 0), teki(30, 0), teki(36, 0) })).toEqual({ 18, 0, 5 })
		-- 兵器を囲む固まりは、重心が兵器から 10 より近くなる。その時は中心の体の所（兵器の足もとへ落とさない）
		-- （中心 (10, 0) の両脇の 2 体は、兵器からちょうど 10・中心から約 8.9。3 体の重心は兵器から約 7.3）
		expect(yose({ teki(6, 8), teki(10, 0), teki(6, -8) })).toEqual({ 10, 0, 3 })
		-- 届く距離は、省くと Config の値（45）。行の欄 todoku で替えられる
		expect(Heiki.todokuOf(utsu, PARAMS)).toBe(45)
		expect(Heiki.todokuOf(utsu)).toBe(Config.Heiki.UtsuTodoku)
		local mijikai = table.clone(utsu)
		mijikai.todoku = 25
		expect(Heiki.todokuOf(mijikai, PARAMS)).toBe(25)
		expect(yose({ teki(0, -30), teki(3, -30), teki(-3, -33), teki(12, 0) }, mijikai)).toEqual({ 12, 0, 1 })
		local nagai = table.clone(utsu)
		nagai.todoku = 60
		expect(yose({ teki(0, -55) }, nagai)).toEqual({ 0, -55, 1 })
		expect(yose({ teki(0, -55) })).toEqual({ 4, -32, 0 })
		-- 寄せた所へ落とせば、固まりの体に当たる（当たりは今までどおり、近い順に上限 3 体）
		local mato = { teki(12, 0), teki(0, -30), teki(3, -30), teki(-3, -33), teki(1, -36) }
		local x, z = Heiki.yoseOf(utsu, 0, 0, 4, -32, mato, "Mikatagun", PARAMS)
		expect(#Heiki.ataruOf(utsu, x, z, mato, "Mikatagun")).toBe(3)
		-- 行の場所（前の決まった 1 点）が遠ければ、前は当たらなかった
		expect(#Heiki.ataruOf(utsu, 30, 30, mato, "Mikatagun")).toBe(0)
	end
)

test(
	"伊賀3 の撃ち続ける兵器（#345）: 届く距離は Config の値（行で替えていない）。行の場所は届く距離の内で、兵器から 10 以上",
	function()
		for _, teigi in Heiki.listOf("Iga3") do
			local utsu = teigi.utsu
			if utsu then
				expect(utsu.todoku).toBe(nil)
				local dx, dz = utsu.x - teigi.x, utsu.z - teigi.z
				local kyori = math.sqrt(dx * dx + dz * dz)
				expect(kyori >= Config.Heiki.UtsuYoseMin and kyori <= Heiki.todokuOf(utsu)).toBe(true)
			end
		end
		-- 値（仮。#345 の PM判断 2026-12-06）
		expect(Config.Heiki.UtsuYoseMin).toBe(10)
		expect(Config.Heiki.UtsuTodoku).toBe(45)
	end
)

test(
	"撃ち続ける欄の誤り（間隔 0・1 発目が守る秒より後・半径 0・上限 0）は、表の検査に出る",
	function()
		local teigi = Heiki.get("Iga3", "Tosekiki") :: Heiki.Teigi
		local moto = teigi.utsu :: Heiki.Utsu
		local function kensa(kae: { [string]: number }): { string }
			local utsu = table.clone(moto)
			for key, value in kae do
				(utsu :: any)[key] = value
			end
			teigi.utsu = utsu
			local problems = Heiki.check(kyotenOf, monOf, danOf)
			teigi.utsu = moto
			return problems
		end
		expect(kensa({})).toEqual({})
		expect(kensa({ kankaku = 0 })).toEqual({
			"Iga3 の兵器 Tosekiki の撃つ間隔か 1 発目の秒が正しくない",
		})
		expect(kensa({ hajime = Config.Heiki.MamoruByo })).toEqual({
			"Iga3 の兵器 Tosekiki の撃つ間隔か 1 発目の秒が正しくない",
		})
		expect(kensa({ hankei = 0 })).toEqual({
			"Iga3 の兵器 Tosekiki の着弾の半径・数・散らばりが正しくない",
		})
		expect(kensa({ kazu = 0 })).toEqual({
			"Iga3 の兵器 Tosekiki の着弾の半径・数・散らばりが正しくない",
		})
		-- 届く距離が、寄せる時のいちばん近い距離（10）より短い
		expect(kensa({ todoku = 9 })).toEqual({
			"Iga3 の兵器 Tosekiki の届く距離が正しくない",
		})
		expect(kensa({ todoku = 10 })).toEqual({})
		expect(Heiki.check(kyotenOf, monOf, danOf)).toEqual({})
	end
)
