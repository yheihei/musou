--!strict
-- 伊賀4「雑賀の山の決戦」の 9 段から後（#415。Dankai.luau の Iga4 の Uragiri・Tsuigeki・Kessen）の検査。8 段 → 9 段の裏切り
-- → 追撃（60 秒）→ 10 段の決着 → 勝ち、を雨の回と雨なしの回（雨乞いの失敗）の両方で段の記録から確かめる。狐白（絵巻蔵の
-- 別の出会い）と孫市の倒せない強敵の行、狐白の兵、景色の進みも見る。Studio の出撃と通しの確かめの代わりにはしない
local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local Keshiki = require("./Keshiki")
local Kyoteki = require("./Kyoteki")
local Stages = require("./Stages")
local Ugoki = require("./Ugoki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local STAGE_ID = "Iga4"
local teigi = Dankai.get(STAGE_ID) :: Dankai.Teigi

local function danOf(id: string): Dankai.Dan
	return Dankai.danOf(STAGE_ID, id) :: Dankai.Dan
end

local function kyotekiOf(jonin: string): Dankai.Kyoteki
	for _, row in teigi.kyoteki or {} do
		if row.jonin == jonin then
			return row
		end
	end
	error(`強敵の行 {jonin} が無い`, 0)
end

-- 段 danId の効果のうち、今の記録で起こすものを「種類:中身」で並べる
local function okoruKoka(state: Dankai.State, danId: string): { string }
	local result: { string } = {}
	for _, koka in danOf(danId).koka or {} do
		if Dankai.kokaOkoruKa(state, koka) then
			local nakami = koka.tenki
				or koka.mon
				or koka.ryo
				or (if koka.butai then table.concat(koka.butai, ",") else nil)
				or (if koka.jonin then table.concat(koka.jonin, ",") else nil)
				or (if koka.narabi then koka.narabi[1].id else nil)
				or "-"
			table.insert(result, `{koka.shurui}:{nakami}`)
		end
	end
	return result
end

-- 1〜8 段を通す。ame が true なら最後の祈りを済ませて雨、false なら番の間に岩爺が倒れて雨乞い失敗。返すのは、8 段が
-- 済んだ時刻と記録
local function hachiDanMade(ame: boolean): (Dankai.State, number)
	local state = Dankai.new(STAGE_ID) :: Dankai.State
	Dankai.susumu(state, false, 1000)
	for _, id in { "SekiJin", "MonomiNishi", "NakaHayashi", "HigashiSawa", "OneGuchi", "KuraNishi", "KuraHigashi" } do
		Dankai.seiatsu(state, id)
	end
	Dankai.susumu(state, false, 1001)
	for _, id in { "TomoshibiKita", "TomoshibiHigashi", "TomoshibiMinami", "TomoshibiNishi" } do
		Dankai.hataraita(state, id)
	end
	Dankai.susumu(state, false, 1050)
	if not ame then
		Dankai.okiru(state, "KariGanziRen")
	end
	Dankai.susumu(state, false, 1080)
	expect(Dankai.kekkaOf(state, "Inori")).toBe(if ame then "Seiko" else "Shippai")
	for _, id in { "SakuNishi", "SakuNaka", "SakuHigashi", "OneToride", "HigashiFumoto" } do
		Dankai.seiatsu(state, id)
	end
	Dankai.okiru(state, "KariBenten")
	Dankai.susumu(state, false, 1100)
	expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Chufuku")
	Dankai.seiatsu(state, "Norito")
	Dankai.seiatsu(state, "Yagura")
	local kekka = Dankai.susumu(state, false, 1200)
	expect(kekka.sunda).toEqual({ "Chufuku" })
	return state, 1200
end

test(
	"9 段から後の段の並び: 8 段 Chufuku → 9 段 Uragiri → 追撃 Tsuigeki → 10 段 Kessen。勝ちの理由は孫市の撃破",
	function()
		local ids = {}
		for _, dan in teigi.dan do
			table.insert(ids, dan.id)
		end
		local n = #ids
		expect({ ids[n - 3], ids[n - 2], ids[n - 1], ids[n] }).toEqual({ "Chufuku", "Uragiri", "Tsuigeki", "Kessen" })
		expect(teigi.shori).toBe("TekigunShuryoGekiha")
		-- 9 段と追撃は、絵巻蔵の狐白（倒せない強敵）が倒れずに秒が過ぎれば済む（耐える段の形）。制限時間は書かない
		local uragiri, tsuigeki = danOf("Uragiri"), danOf("Tsuigeki")
		expect(uragiri.joken).toEqual({ shurui = "Taeru", jonin = "KariKohakuUra", byo = 20, kyoten = "Emakigura" })
		expect(tsuigeki.joken).toEqual({ shurui = "Taeru", jonin = "KariKohakuUra", byo = 60, kyoten = "Emakigura" })
		expect(uragiri.seigenByo).toBe(nil)
		expect(tsuigeki.seigenByo).toBe(nil)
		local kessen = danOf("Kessen")
		expect(kessen.joken).toEqual({ shurui = "JoninGekiha", jonin = "KariMagoichi" })
		expect(Stages.get(STAGE_ID).shuryo.tekigun).toBe("KariMagoichi")
		-- 目標の文は 9 段から後の頭（#415）で、表にある
		expect({ uragiri.mokuhyo, tsuigeki.mokuhyo, kessen.mokuhyo }).toEqual({
			"Iga4Dan9Mokuhyo",
			"Iga4TsuigekiMokuhyo",
			"Iga4Dan10Mokuhyo",
		})
	end
)

for _, ame in { true, false } do
	test(
		`{if ame then "雨の回" else "雨なしの回（雨乞いの失敗）"}: 8 → 9 → 追撃 → 10 → 勝ち。9 段と追撃は秒で済み、失敗にならない。決着で雨を止める`,
		function()
			local state, t = hachiDanMade(ame)
			-- 8 段が済んだ時: 孫市とハヤテの 2 行、狐白の陣の狐白が消え、絵巻蔵に狐白が現れる
			expect(okoruKoka(state, "Chufuku")).toEqual({
				"MonAkeru:HonjinKido",
				"Serifu:Iga4Dan9Fukusho",
				"JoninKieru:KariKohakuSai",
				"Shutsugen:TekiKohakuUra",
			})
			expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Uragiri")
			-- 20 秒の前は済まない
			expect(#Dankai.susumu(state, false, t + 19).sunda).toBe(0)
			local kekka = Dankai.susumu(state, false, t + 20)
			expect(kekka.sunda).toEqual({ "Uragiri" })
			expect(kekka.shippai).toEqual({})
			expect(okoruKoka(state, "Uragiri")).toEqual({ "HeisuSongai:UragiriSongai", "Serifu:Iga4Dan9Magoichi" })
			-- 追撃: 60 秒で済む（追いつけなくても失敗にしない）
			expect(#Dankai.susumu(state, false, t + 79).sunda).toBe(0)
			kekka = Dankai.susumu(state, false, t + 80)
			expect(kekka.sunda).toEqual({ "Tsuigeki" })
			expect(kekka.shippai).toEqual({})
			expect(Dankai.kekkaOf(state, "Uragiri")).toBe("Seiko")
			expect(Dankai.kekkaOf(state, "Tsuigeki")).toBe("Seiko")
			expect(okoruKoka(state, "Tsuigeki")).toEqual({
				"Serifu:Iga4TsuigekiSakuya",
				"JoninKieru:KariKohakuUra",
			})
			-- 10 段: 孫市を倒すまで済まず、倒すと勝ち。雨を止める効果は、雨の回でも雨なしの回でも起こす
			expect(Dankai.susumu(state, false, t + 500).owari).toBe(false)
			Dankai.okiru(state, "KariMagoichi")
			kekka = Dankai.susumu(state, false, t + 501)
			expect(kekka.sunda).toEqual({ "Kessen" })
			expect(kekka.owari).toBe(true)
			expect(okoruKoka(state, "Kessen")).toEqual({ "Tenki:Hare" })
			-- 雨は最後の祈りが成功した回だけ降っていた
			local ameKoka = false
			for _, koka in danOf("Inori").koka or {} do
				if koka.shurui == "Tenki" and Dankai.kokaOkoruKa(state, koka) then
					ameKoka = true
				end
			end
			expect(ameKoka).toBe(ame)
		end
	)
end

test("窓口で段を飛ばしても（tobasu）、9 段・追撃は失敗にならず、決着まで進む", function()
	local state = hachiDanMade(true)
	Dankai.tobasu(state, true)
	Dankai.tobasu(state, true)
	-- 耐える段は失敗として飛ばせるが、そのときも次の段へ進む（効果の条件 moshi はどの効果にも無い）
	expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Kessen")
	for _, id in { "Uragiri", "Tsuigeki" } do
		for _, koka in danOf(id).koka or {} do
			expect(koka.moshi).toBe(nil)
		end
	end
	expect(Dankai.tobasu(state).owari).toBe(true)
end)

test(
	"絵巻蔵の狐白（KariKohakuUra）: 狐白の陣の狐白とは別の出会い。倒せない強敵で、秒で去る前に追撃の効果で消える",
	function()
		local ura = kyotekiOf("KariKohakuUra")
		expect(ura.taoseruDan).toBe(nil)
		expect(ura.shizukaniDeru).toBe(nil)
		expect(ura.aura).toBe("Kyoteki")
		-- 現れるのは 8 段が済んだ時。9 段（20 秒）と追撃（60 秒）を合わせても、秒（Kyoteki 節の Byo）で去るより前に消す
		local saru = Kyoteki.saruByoOf(ura, Config.Kyoteki.Byo) :: number
		expect(saru > danOf("Uragiri").joken.byo :: number + danOf("Tsuigeki").joken.byo :: number).toBe(true)
		-- 倒せない（段が無いので、ずっと）
		expect(Kyoteki.taosenaiKa(ura, { Chufuku = true, Uragiri = true, Tsuigeki = true })).toBe(true)
		-- 追撃が済んで消える時は、持ち場へ移す時・登場と同じ共通の煙（#415 の side②。走らせない）。狐白の陣の狐白
		-- （8 段で消える）は欄を書かず、今までの幻の煙
		local kemuri: { [string]: string } = {}
		for _, id in { "Chufuku", "Tsuigeki" } do
			for _, koka in danOf(id).koka or {} do
				if koka.shurui == "JoninKieru" then
					kemuri[(koka.jonin :: { string })[1]] = koka.kemuri or "-"
				end
			end
		end
		expect(kemuri).toEqual({ KariKohakuUra = "Tojo", KariKohakuSai = "-" })
		-- 狐白の陣の狐白は 8 段が済むと倒せる行のまま（倒せるようになった時の一言を言って、同じ段の効果で消える）
		local sai = kyotekiOf("KariKohakuSai")
		expect(sai.taoseruDan).toBe("Chufuku")
		expect((sai.taoseru :: any)[1].id).toBe("Iga4KohakuTaoseru")
		-- 同じ人物の別の出会い: 体・型・動きは同じ表を指す（写さない）
		local chara = Characters.get("KariKohakuUra") :: Characters.Character
		expect(chara.honnin).toBe("KariKohaku")
		expect(Stages.get(STAGE_ID).karada.KariKohakuUra).toBe("Kohaku")
		expect(table.find(Stages.get(STAGE_ID).npcs, "KariKohakuUra") ~= nil).toBe(true)
		local kojin = Config.Kata.Kojin :: { [string]: any }
		expect(kojin.KariKohakuUra).toBe(kojin.KariKohaku)
		expect(Ugoki.HITO.KariKohakuUra).toBe(Ugoki.HITO.KariKohakuSai)
		-- 兵は絵巻蔵の待つ部隊（再起しない）
		local haichi = Haichi.get(STAGE_ID) :: Haichi.Haichi
		local butai: Haichi.Butai? = nil
		for _, row in haichi.butai do
			if row.id == "TekiKohakuUra" then
				butai = row
			end
		end
		expect(butai ~= nil).toBe(true)
		local b = butai :: Haichi.Butai
		expect({ b.gun, b.jonin, b.kyoten, b.machi, b.saikiNashi }).toEqual({
			"Tekigun",
			"KariKohakuUra",
			"Emakigura",
			true,
			true,
		})
		expect(Config.Butai.Heisu.Iga4.TekiKohakuUra > 0).toBe(true)
	end
)

test(
	"孫市は追撃が済むまで倒せない（9 段や追撃の間に倒して決着を飛ばさない）。開始時の知らせは出さず、倒せる時に 2 行",
	function()
		local row = kyotekiOf("KariMagoichi")
		expect(row.taoseruDan).toBe("Tsuigeki")
		expect(row.shizukaniDeru).toBe(true)
		expect(Kyoteki.arawareWoShiraseruKa(row)).toBe(false)
		expect(Kyoteki.taosenaiKa(row, { Chufuku = true, Uragiri = true })).toBe(true)
		expect(Kyoteki.taosenaiKa(row, { Tsuigeki = true })).toBe(false)
		-- 秒では去らない
		expect(Kyoteki.saruByoOf(row, Config.Kyoteki.Byo)).toBe(nil)
		local ids = {}
		for _, gyo in row.taoseru :: any do
			table.insert(ids, gyo.id)
		end
		expect(ids).toEqual({ "Iga4Dan10Kessen", "Iga4Dan10Atoza" })
		-- 咲耶の「…狐白？」（追撃の効果。1 秒後）より後に出す
		expect((row.taoseru :: any)[1].at > (danOf("Tsuigeki").koka :: any)[1].narabi[1].at).toBe(true)
		expect(Kyoteki.kensa(
			teigi.kyoteki or {},
			(function()
				local danIds = {}
				for _, dan in teigi.dan do
					table.insert(danIds, dan.id)
				end
				return danIds
			end)()
		)).toEqual({})
	end
)

test(
	"景色の進み: 9 段 0.44・追撃 0.47・10 段 0.5（真昼）。8 段より先へ進み、勝つと終わりの姿へ",
	function()
		local def = Keshiki.of("Iga4") :: any
		local hyo = def.DanSusumi
		expect({ hyo.Chufuku < hyo.Uragiri, hyo.Uragiri, hyo.Tsuigeki, hyo.Kessen }).toEqual({ true, 0.44, 0.47, 0.5 })
		expect(Config.Dankai.Ryo.Iga4.UragiriSongai > 0 and Config.Dankai.Ryo.Iga4.UragiriSongai <= 1).toBe(true)
	end
)

test(
	"勝った時（#415）: 決着の演出の中で孫市の一言、続けて勝った後のシーン → エンディング（暗転で幕）。裏ステージは開かない",
	function()
		local EventScenes = require("./EventScenes")
		local Ketchaku = require("./Ketchaku")
		local Progress = require("./Progress")
		local stage = Stages.get(STAGE_ID) :: Stages.Stage
		expect(stage.eventScenes.kachiKaiwa).toBe("Iga4KachiKaiwa")
		expect(stage.eventScenes.victory).toBe("Iga4Kachi")
		expect(stage.eventScenes.start).toBe(nil)
		expect(stage.eventScenes.defeat).toBe(nil)
		local kaiwa = EventScenes.get("Iga4KachiKaiwa") :: EventScenes.EventScene
		expect(kaiwa.senjo).toBe(true)
		expect(((kaiwa.steps :: { EventScenes.Step })[1]).text).toBe("絵巻を取り返すまで、鉄砲を貸す")
		expect(Ketchaku.planOf(stage, true, teigi.shori).kaiwa).toBe("Iga4KachiKaiwa")
		-- 勝った後のシーンは、終わるとエンディングを続けて流す。どちらも表の誤りが無い
		local kachi = EventScenes.get("Iga4Kachi") :: EventScenes.EventScene
		expect(kachi.tsugi).toBe("Iga4Ending")
		local ending = EventScenes.get("Iga4Ending") :: EventScenes.EventScene
		expect(ending.tsugi).toBe(nil)
		for _, scene in { kaiwa, kachi, ending } do
			expect(EventScenes.check(scene)).toEqual({})
		end
		-- 勝った後のシーンに結は出ない（いなくなっている）。エンディングは岩爺の「結…」の後に暗転で終わる
		expect(table.find(EventScenes.yakushaOf(kachi), "KariYui")).toBe(nil)
		local steps = ending.steps :: { EventScenes.Step }
		local yui, anten = 0, 0
		for index, step in steps do
			if step.kind == "Serifu" and step.text == "結…" then
				yui = index
			elseif step.kind == "Anten" then
				anten = index
			end
		end
		expect(yui > 0 and anten == yui + 1).toBe(true)
		expect(steps[#steps].kind).toBe("Wait")
		-- 役者とカメラは目印の無い間、拠点のそば。拠点は配置にある
		local haichi = Haichi.get(STAGE_ID) :: Haichi.Haichi
		local kyoten: { [string]: boolean } = {}
		for _, row in haichi.kyoten do
			kyoten[row.id] = true
		end
		for _, scene in { kachi, ending } do
			for _, id in scene.shotBasho or {} do
				expect(kyoten[id]).toBe(true)
			end
			for name, id in scene.yakushaBasho or {} do
				expect(kyoten[id]).toBe(true)
				expect(Characters.get(name) ~= nil).toBe(true)
			end
		end
		-- 裏ステージは開かない（次のステージは無く、勝っても伊賀4 のクリアが残るだけ。本編入りは #458）
		expect(stage.next).toBe(nil)
		local _, newly = Progress.recordClear(Progress.new(), STAGE_ID)
		expect(newly).toEqual({ STAGE_ID })
	end
)

test(
	"暗転の手順（Anten）と続けて流すシーン（tsugi）の検査: 秒の無い暗転、無いシーン・戦闘画面の会話・自分への続きを拾う",
	function()
		local EventScenes = require("./EventScenes")
		expect(table.find(EventScenes.stepKinds, "Anten") ~= nil).toBe(true)
		local function check(scene: any): number
			return #EventScenes.check(scene)
		end
		expect(check({ id = "A", steps = { { kind = "Anten", time = 1 } } })).toBe(0)
		expect(check({ id = "A", steps = { { kind = "Anten" } } })).toBe(1)
		expect(check({ id = "A", senjo = true, steps = { { kind = "Anten", time = 1 } } })).toBe(1)
		expect(check({ id = "A", tsugi = "Nai" })).toBe(1)
		expect(check({ id = "A", tsugi = "A" })).toBe(1)
		expect(check({ id = "A", tsugi = "Iga4KachiKaiwa" })).toBe(1)
		expect(check({ id = "A", tsugi = "Iga4Ending" })).toBe(0)
		-- 暗転の秒は台本の長さに数える（黒になってから幕）
		local scene = { id = "A", steps = { { kind = "Anten", time = 2.5 }, { kind = "Wait", time = 1.5 } } } :: any
		expect(EventScenes.lengthOf(scene)).toBe(4)
	end
)
