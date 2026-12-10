--!strict
local Config = require("./Config")
local Gun = require("./Gun")
local GundanNotice = require("./GundanNotice")
local HokokuOto = require("./HokokuOto")
local Mokuhyo = require("./Mokuhyo")
local ObiJun = require("./ObiJun")
local ShikiNotice = require("./ShikiNotice")
local Sounds = require("./Sounds")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local MINE: Gun.Gun = "Mikatagun"
local KANKAKU = Config.Sound.HokokuKankaku

-- 上忍の軍団の知らせの報告を、時刻 now に鳴らせる状態で判断して、鳴らす音と結果を返す
local function gundan(
	state: HokokuOto.State,
	kind: string,
	gun: string,
	name: string,
	now: number,
	kanou: boolean?
): (string?, HokokuOto.Kekka)
	return HokokuOto.handan(state, HokokuOto.gundanOf(kind, gun, name, MINE), now, kanou ~= false)
end

local function kyoten(state: HokokuOto.State, before: Gun.Gun, after: Gun.Gun, now: number): (string?, HokokuOto.Kekka)
	return HokokuOto.handan(state, HokokuOto.kyotenOf(before, after, MINE) :: HokokuOto.Hokoku, now, true)
end

test(
	"良報は拠点の制圧の法螺貝、悪報は拠点の陥落の太鼓を使い回し、新しい素材を足さない",
	function()
		expect(HokokuOto.OTO.Ryoho).toBe("Seiatsu")
		expect(HokokuOto.OTO.Akuho).toBe("Kanraku")
		expect((Sounds.get("Seiatsu") :: Sounds.Definition).id).toBe(9113890073)
		expect((Sounds.get("Kanraku") :: Sounds.Definition).id).toBe(9125514393)
	end
)

test("最短の間隔は Config.luau の Sound 節の HokokuKankaku で、PM判断の仮の 0.8 秒", function()
	expect(KANKAKU).toBe(0.8)
end)

test(
	"敵将の一時退避・再出撃不可・撤退は良報、味方将の一時退避・再出撃不可・撤退は悪報",
	function()
		for _, kind in { "Taihi", "Fuka", "Tettai" } do
			expect(HokokuOto.keiOfGundan(kind, "Tekigun", MINE)).toBe("Ryoho")
			expect(HokokuOto.keiOfGundan(kind, "Mikatagun", MINE)).toBe("Akuho")
		end
	end
)

test("味方の上忍の再出撃は良報、敵の上忍の再出撃は悪報", function()
	expect(HokokuOto.keiOfGundan("Saishutsugeki", "Mikatagun", MINE)).toBe("Ryoho")
	expect(HokokuOto.keiOfGundan("Saishutsugeki", "Tekigun", MINE)).toBe("Akuho")
end)

test("プレイヤーの軍が敵軍でも、その軍の側から見て決める", function()
	expect(HokokuOto.keiOfGundan("Taihi", "Mikatagun", "Tekigun")).toBe("Ryoho")
	expect(HokokuOto.keiOfGundan("Saishutsugeki", "Mikatagun", "Tekigun")).toBe("Akuho")
end)

test("表に無い種類と、軍の値でない軍の知らせは中立で、音を足さない", function()
	expect(HokokuOto.keiOfGundan("Shiranai", "Tekigun", MINE)).toBe(nil)
	expect(HokokuOto.keiOfGundan("Taihi", "Butai", MINE)).toBe(nil)
	local state = HokokuOto.new()
	local oto, kekka = gundan(state, "Shiranai", "Mikatagun", "上忍1", 0)
	expect(oto).toBe(nil)
	expect(kekka).toBe("Chuuritsu")
	-- 中立の報告は間隔を使わない（すぐ後の悪報を鳴らす）
	expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 0.1))).toBe("Kanraku")
end)

test(
	"上忍の軍団の知らせの種類は、どれも良し悪しの表にある（種類を足したら HokokuOto.KEI の Gundan に1行足す）",
	function()
		for _, kind in GundanNotice.kinds do
			expect(HokokuOto.KEI.Gundan[kind] ~= nil).toBe(true)
		end
	end
)

-- 士気の知らせの報告を、時刻 now に判断して、鳴らす音と結果を返す
local function shiki(
	state: HokokuOto.State,
	kind: string,
	gun: string,
	now: number,
	kanou: boolean?
): (string?, HokokuOto.Kekka)
	return HokokuOto.handan(state, HokokuOto.shikiOf(kind, gun, MINE), now, kanou ~= false)
end

test(
	"士気の知らせは、上がった時だけ、上げた軍がプレイヤーの軍なら良報（歓声の場面 Ryoho）、相手の軍なら悪報の太鼓。上がっていない時は中立で鳴らさない（#355）",
	function()
		expect(HokokuOto.keiOf("Shiki", "Josho", "Mikatagun", MINE)).toBe("Ryoho")
		expect(HokokuOto.keiOf("Shiki", "Josho", "Tekigun", MINE)).toBe("Akuho")
		-- プレイヤーの軍が敵軍でも、その軍の側から見て決める
		expect(HokokuOto.keiOf("Shiki", "Josho", "Tekigun", "Tekigun")).toBe("Ryoho")
		expect(HokokuOto.keiOf("Shiki", "Josho", "Mikatagun", "Tekigun")).toBe("Akuho")
		-- 味方の士気が上昇: 良報の音（歓声の素材があれば、クライアントが場面 Ryoho の歓声に替える）
		local mikata = HokokuOto.shikiOf("Josho", "Mikatagun", MINE)
		expect(mikata).toEqual({ kei = "Ryoho", kanki = "Ryoho" })
		expect({ shiki(HokokuOto.new(), "Josho", "Mikatagun", 0) }).toEqual({ HokokuOto.OTO.Ryoho, "Narasu" })
		-- 敵の士気が上昇: 悪報の太鼓。歓声は添えない
		local teki = HokokuOto.shikiOf("Josho", "Tekigun", MINE)
		expect(teki).toEqual({ kei = "Akuho" })
		expect({ shiki(HokokuOto.new(), "Josho", "Tekigun", 0) }).toEqual({ HokokuOto.OTO.Akuho, "Narasu" })
		-- 上がっていない（最高潮のまま・低いまま）と、知らない種類・軍でない値は中立
		for _, gun in Gun.list do
			for _, kind in { "Saikocho", "Kawarazu", "Shiranai" } do
				expect(HokokuOto.shikiOf(kind, gun, MINE)).toEqual({})
				local state = HokokuOto.new()
				expect({ shiki(state, kind, gun, 0) }).toEqual({ nil :: any, "Chuuritsu" })
				-- 中立は間隔を使わない（すぐ後の良報を鳴らす）
				expect((shiki(state, "Josho", "Mikatagun", 0.1))).toBe(HokokuOto.OTO.Ryoho)
			end
		end
		expect(HokokuOto.shikiOf("Josho", "Butai", MINE)).toEqual({})
		-- 士気の知らせの種類は、表にあるか、上がっていない 2 つ（中立）のどちらか。種類を足したら、どちらかに入れる
		local churitsu = { Saikocho = true, Kawarazu = true }
		for _, kind in ShikiNotice.kinds do
			expect((HokokuOto.KEI.Shiki[kind] ~= nil) ~= (churitsu[kind] == true)).toBe(true)
		end
		-- 上忍の軍団の知らせと種類の名前が重なっても、系統が違えば別の行（士気の表に撃破の種類は無い）
		expect(HokokuOto.keiOf("Shiki", "Taihi", "Tekigun", MINE)).toBe(nil)
		expect(HokokuOto.keiOf("Gundan", "Josho", "Tekigun", MINE)).toBe(nil)
		expect(HokokuOto.keiOf("Shiranai", "Josho", "Tekigun", MINE)).toBe(nil)
	end
)

test(
	"士気の知らせの音も、ほかの良報・悪報と同じ決まりで鳴らす（同じ系統は間隔に1回、悪報は良報の間隔でも鳴らし、鳴らせない間は鳴らさない）",
	function()
		local state = HokokuOto.new()
		expect((shiki(state, "Josho", "Mikatagun", 0))).toBe(HokokuOto.OTO.Ryoho)
		-- 兵器が続けて働いても、間隔の中の 2 回目の良報は重ねない
		expect(select(2, shiki(state, "Josho", "Mikatagun", KANKAKU - 0.1))).toBe("Kankaku")
		-- 良報の間隔の中でも、敵の士気の上昇（悪報）は鳴らす
		expect((shiki(state, "Josho", "Tekigun", KANKAKU - 0.05))).toBe(HokokuOto.OTO.Akuho)
		-- 悪報の後の間隔の中は、良報も鳴らさない
		expect(select(2, shiki(state, "Josho", "Mikatagun", KANKAKU + 0.1))).toBe("Kankaku")
		expect((shiki(state, "Josho", "Mikatagun", KANKAKU * 2))).toBe(HokokuOto.OTO.Ryoho)
		-- 上忍の軍団の知らせ・拠点の陥落とも同じ間隔を分け合う（制圧の法螺貝の直後の士気の良報は重ねない）
		local kyodo = HokokuOto.new()
		expect((gundan(kyodo, "Saishutsugeki", "Mikatagun", "上忍1", 10))).toBe(HokokuOto.OTO.Ryoho)
		expect(select(2, shiki(kyodo, "Josho", "Mikatagun", 10.1))).toBe("Kankaku")
		expect((kyoten(kyodo, "Mikatagun", "Tekigun", 10.2))).toBe(HokokuOto.OTO.Akuho)
		expect(select(2, shiki(kyodo, "Josho", "Tekigun", 10.3))).toBe("Kankaku")
		-- 鳴らせない間（戦闘の出撃メンバーでない間・イベントシーンの間）は鳴らさず、間隔も使わない
		local mienai = HokokuOto.new()
		expect(select(2, shiki(mienai, "Josho", "Mikatagun", 0, false))).toBe("Mienai")
		expect((shiki(mienai, "Josho", "Mikatagun", 0.1))).toBe(HokokuOto.OTO.Ryoho)
		-- まとめの鍵は持たないので、同じ軍の士気の上昇は間隔が空けば何度でも鳴る
		local nando = HokokuOto.new()
		for index = 0, 3 do
			expect((shiki(nando, "Josho", "Mikatagun", index * KANKAKU))).toBe(HokokuOto.OTO.Ryoho)
		end
	end
)

-- 帯に知らせを出す流れ（クライアントの ObiKanri と同じ順）を時刻で進め、知らせが画面に出た時刻に hyojiOf で音を決める
-- （#381）。届いた知らせ todoki（時刻・音の札）を順に入れ、帯は 1 本・1 つずつで、出した知らせは byo 秒で消える。鳴らした音を
-- 「時刻 出所 音」の並びで、捨てた知らせの出所を返す
type Todoki = { at: number, shurui: ObiJun.Shurui, oto: HokokuOto.Oto }
local function obiNiDasu(todoki: { Todoki }, byo: number): ({ string }, { string })
	local obi = ObiJun.new()
	local state = HokokuOto.new()
	local otoOf: { [number]: HokokuOto.Oto } = {}
	local naratta: { string } = {}
	local suteta: { string } = {}
	local aku = -math.huge -- 帯が空く時刻
	-- 時刻 now に、待っている知らせを 1 つ帯に出し、その時に音を決める。出したら true
	local function hitotsu(now: number): boolean
		local ids = ObiJun.toridasu(obi, now)
		if #ids == 0 then
			return false
		end
		local kettei = HokokuOto.hyojiOf(state, otoOf[ids[1]], now, true, MINE)
		if kettei.oto then
			table.insert(naratta, `{now} {kettei.dedokoro} {kettei.oto}`)
		end
		aku = now + byo
		return true
	end
	for _, each in todoki do
		local tsuzuku = true
		while tsuzuku and #obi.machi > 0 and aku <= each.at do
			tsuzuku = hitotsu(aku)
		end
		local id, sute = ObiJun.ireru(obi, each.shurui, nil, each.at)
		otoOf[id] = each.oto
		for _, sid in sute do
			table.insert(suteta, `{otoOf[sid].shurui}.{otoOf[sid].kind or "-"}`)
		end
		if aku <= each.at then
			hitotsu(each.at)
		end
	end
	local nokori = true
	while nokori and #obi.machi > 0 do
		nokori = hitotsu(aku)
	end
	return naratta, suteta
end

test(
	"知らせの音は、札が画面に出た時に鳴らす。良い札を出している間に悪い札が届いても、太鼓は悪い札が出た時に鳴る（#381。本人 2026-12-06）",
	function()
		local naratta = obiNiDasu({
			-- 味方の士気の上昇（良報）が出ている間に、敵の再出撃（悪報）と敵の士気の上昇（悪報）が届く
			{ at = 0, shurui = "Shiki", oto = HokokuOto.otoShiki("Josho", "Mikatagun") },
			{ at = 1, shurui = "Gundan", oto = HokokuOto.otoGundan("Saishutsugeki", "Tekigun", "上忍1") },
			{ at = 2, shurui = "Shiki", oto = HokokuOto.otoShiki("Josho", "Tekigun") },
		}, 4)
		-- 届いた時刻（1・2 秒）には鳴らさず、それぞれの札が出た 4・8 秒に鳴る
		expect(naratta).toEqual({
			`0 Shiki.Josho {HokokuOto.OTO.Ryoho}`,
			`4 Gundan.Saishutsugeki {HokokuOto.OTO.Akuho}`,
			`8 Shiki.Josho {HokokuOto.OTO.Akuho}`,
		})
		-- 1 枚の札に 1 つの音。同じ上忍の一時退避・予備兵なし・撤退も、札が出るたびに鳴る（前は撃破の続きを 1 回にまとめた）
		local tsuzuki = obiNiDasu({
			{ at = 0, shurui = "Kiki", oto = HokokuOto.otoGundan("Taihi", "Mikatagun", "上忍1") },
			{ at = 0.1, shurui = "Kiki", oto = HokokuOto.otoGundan("Fuka", "Mikatagun", "上忍1") },
			{ at = 0.2, shurui = "Kiki", oto = HokokuOto.otoGundan("Tettai", "Mikatagun", "上忍1") },
		}, 4)
		expect(#tsuzuki).toBe(3)
	end
)

test(
	"混み合っても敵将の撃破を伝える札は捨てず、出た時に撃破の歓声を鳴らす（#382。本人の指示 2026-11-30「撃破時はいかなるときも歓声」）",
	function()
		expect(HokokuOto.gekihaFudaKa("Taihi", "Tekigun", MINE)).toBe(true)
		expect(HokokuOto.gekihaFudaKa("Fuka", "Tekigun", MINE)).toBe(true)
		expect(HokokuOto.gekihaFudaKa("Uchitori", "Tekigun", MINE)).toBe(true)
		expect(HokokuOto.gekihaFudaKa("Taihi", "Mikatagun", MINE)).toBe(false)
		expect(HokokuOto.gekihaFudaKa("Saishutsugeki", "Tekigun", MINE)).toBe(false)
		-- 捨てない知らせ（目標の指示）で待ちを埋めた後に、敵将の一時退避（Gekiha）と士気が届く。士気だけ捨てられ、一時退避は
		-- 待った後に出て、出た時に撃破の歓声が鳴る
		local todoki: { Todoki } = { { at = 0, shurui = "Mokuhyo", oto = HokokuOto.otoOf("Mokuhyo") } }
		for index = 1, Config.KaiwaObi.ShiraseMachiKazu do
			table.insert(todoki, { at = 0.01 * index, shurui = "Mokuhyo", oto = HokokuOto.otoOf("Mokuhyo") })
		end
		local kind = "Taihi"
		table.insert(todoki, {
			at = 1,
			shurui = ObiJun.gundanShuruiOf(false, false, HokokuOto.gekihaFudaKa(kind, "Tekigun", MINE)),
			oto = HokokuOto.otoGundan(kind, "Tekigun", "上忍1"),
		})
		table.insert(todoki, { at = 1.1, shurui = "Shiki", oto = HokokuOto.otoShiki("Josho", "Mikatagun") })
		local naratta, suteta = obiNiDasu(todoki, 4)
		expect(suteta).toEqual({ "Shiki.Josho" })
		local kansei = 0
		for _, line in naratta do
			if string.find(line, `Gundan.Taihi {HokokuOto.UCHITORI_OTO}`, 1, true) then
				kansei += 1
			end
		end
		expect(kansei).toBe(1)
	end
)

test(
	"待ちの上限で捨てた札は、音も鳴らさない（出さなかった情報に音を添えない。#381）",
	function()
		-- 捨てない知らせ（目標の指示）で待ちを埋めた後に届いた士気の札は、出ずに捨てられ、音も鳴らない
		local todoki: { Todoki } = { { at = 0, shurui = "Mokuhyo", oto = HokokuOto.otoOf("Mokuhyo") } }
		for index = 1, Config.KaiwaObi.ShiraseMachiKazu do
			table.insert(todoki, { at = 0.01 * index, shurui = "Mokuhyo", oto = HokokuOto.otoOf("Mokuhyo") })
		end
		table.insert(todoki, { at = 1, shurui = "Shiki", oto = HokokuOto.otoShiki("Josho", "Mikatagun") })
		local naratta, suteta = obiNiDasu(todoki, 4)
		expect(suteta).toEqual({ "Shiki.Josho" })
		for _, line in naratta do
			expect(string.find(line, "Shiki", 1, true)).toBe(nil)
		end
	end
)

test(
	"画面に出した情報の音（hyojiOf）: 種類ごとに鳴らす音・歓声の場面・鳴らし直し・専用の音を決める（#381）",
	function()
		local state = HokokuOto.new()
		-- 札の出ない敵将の撃破は、撃破の歓声を頭から（素材が無ければ専用の金属音）。鳴らせない間でも鳴らす
		local gekiha = HokokuOto.hyojiOf(state, HokokuOto.otoOf("Gekiha"), 0, false, MINE)
		expect({ gekiha.oto, gekiha.kekka, gekiha.kanki, gekiha.naosu, gekiha.uchitori, gekiha.dedokoro }).toEqual(
			{ HokokuOto.UCHITORI_OTO, "Narasu", "Uchitori", true, true, "Gekiha" } :: { any }
		)
		-- 敵将の撃破を伝える札（撃破！・一時退避・予備兵なし）も同じ撃破の歓声。撃破の直後でも、鳴らせない間でも鳴る
		for _, kind in { "Uchitori", "Taihi", "Fuka" } do
			local fuda = HokokuOto.hyojiOf(state, HokokuOto.otoGundan(kind, "Tekigun", "上忍1"), 0.1, false, MINE)
			expect({ fuda.oto, fuda.kekka, fuda.kanki, fuda.naosu, fuda.uchitori, fuda.dedokoro }).toEqual(
				{ HokokuOto.UCHITORI_OTO, "Narasu", "Uchitori", true, true, `Gundan.{kind}` } :: { any }
			)
		end
		-- 拠点制圧の札は、制圧の歓声を頭から（素材が無ければ法螺貝）
		local seiatsu = HokokuOto.hyojiOf(HokokuOto.new(), HokokuOto.otoOf("Seiatsu"), 0, false, MINE)
		expect({ seiatsu.oto, seiatsu.kekka, seiatsu.kanki, seiatsu.naosu, seiatsu.uchitori }).toEqual(
			{ HokokuOto.OTO.Ryoho, "Narasu", "Seiatsu", true, false } :: { any }
		)
		-- 危機の札は太鼓（歓声にしない）
		local kiki = HokokuOto.hyojiOf(HokokuOto.new(), HokokuOto.otoOf("Kiki"), 0, false, MINE)
		expect({ kiki.oto, kiki.kekka, kiki.kanki, kiki.kei }).toEqual(
			{ HokokuOto.OTO.Akuho, "Narasu", nil :: any, "Akuho" } :: { any }
		)
		-- 自分の軍の拠点の陥落は太鼓で、鳴らせない間は鳴らさない
		local kanraku = HokokuOto.hyojiOf(HokokuOto.new(), HokokuOto.otoOf("Kanraku"), 0, false, MINE)
		expect({ kanraku.oto, kanraku.kekka }).toEqual({ nil :: any, "Mienai" } :: { any })
		local mieru = HokokuOto.hyojiOf(HokokuOto.new(), HokokuOto.otoOf("Kanraku"), 0, true, MINE)
		expect({ mieru.oto, mieru.kekka }).toEqual({ HokokuOto.OTO.Akuho, "Narasu" } :: { any })
		-- 秘計の発動の音は、鳴らした後の間隔の中の良報・悪報を重ねない
		local hikeiState = HokokuOto.new()
		local hikei = HokokuOto.hyojiOf(hikeiState, HokokuOto.otoOf("Hikei"), 10, true, MINE)
		expect({ hikei.oto, hikei.kekka }).toEqual({ HokokuOto.HIKEI_OTO, "Narasu" } :: { any })
		local ato = HokokuOto.hyojiOf(hikeiState, HokokuOto.otoShiki("Josho", "Mikatagun"), 10.1, true, MINE)
		expect({ ato.oto, ato.kekka }).toEqual({ nil :: any, "Hikei" } :: { any })
		-- 目標の音は後から止められる鳴らし方で、間隔を取らない
		local mokuhyoState = HokokuOto.new()
		local mokuhyo = HokokuOto.hyojiOf(mokuhyoState, HokokuOto.otoOf("Mokuhyo"), 0, false, MINE)
		expect({ mokuhyo.oto, mokuhyo.kekka, mokuhyo.tomerareru }).toEqual({ Mokuhyo.OTO, "Narasu", true } :: { any })
		expect(mokuhyoState).toEqual(HokokuOto.new())
		-- 上がっていない士気の知らせ・表に無い種類は中立で、鳴らさない
		local churitsu = HokokuOto.hyojiOf(HokokuOto.new(), HokokuOto.otoShiki("Saikocho", "Mikatagun"), 0, true, MINE)
		expect({ churitsu.oto, churitsu.kekka }).toEqual({ nil :: any, "Chuuritsu" } :: { any })
		-- 拠点の色に添える音は、自分の軍の拠点の陥落だけ
		expect(HokokuOto.otoKyoten("Mikatagun", "Tekigun", MINE)).toEqual(HokokuOto.otoOf("Kanraku"))
		expect(HokokuOto.otoKyoten("Tekigun", "Mikatagun", MINE)).toBe(nil)
		expect(HokokuOto.otoKyoten(nil, "Tekigun", MINE)).toBe(nil)
	end
)

test(
	"呼ぶ側: 知らせの札は音を札に持たせ、札が見えたコマで共通の口から鳴らす。受け口では鳴らさない（#381）",
	function()
		local controller = testkit.readFile("src/client/Controllers/HikeiNoticeController.luau") :: string
		-- 共通の口を呼ぶのは、札が見えたコマ（otoWoNarasu）と、本人の秘計の発動（枚と墨帯が出た時）と、退避の札を退避の台詞・
		-- 新しい目標へゆずった時（ゆずった先が出ている。#382。taihiYuzuriKaku）の 3 か所だけ
		local _, kazu = string.gsub(controller, "HokokuOtoKanri%.hyoji%(", "")
		expect(kazu).toBe(3)
		for _, word in
			{
				"HokokuOtoKanri.hyoji(oto, GekihaHyoji.isActive())",
				'if received.dare == "Honnin" then\n\t\t\t\tHokokuOtoKanri.hyoji(HokokuOto.otoOf("Hikei"))',
				"HokokuOto.otoShiki(notice.kind, notice.gun)",
				"HokokuOto.otoGundan(notice.kind, notice.gun, notice.name)",
				'HokokuOto.otoOf("Kiki")',
				'HokokuOto.otoOf("Seiatsu")',
				"naibu.otoWoNarasu()",
			}
		do
			if not string.find(controller, word, 1, true) then
				error(`HikeiNoticeController.luau に「{word}」が無い`)
			end
		end
		-- 受け口の中で、軍団・士気の知らせの音を判断しない（前は受けた時に鳴らした。#355）
		for _, word in { "HokokuOtoKanri.gundan(", "HokokuOtoKanri.shiki(", "HokokuOtoKanri.kiki(" } do
			if string.find(controller, word, 1, true) then
				error(`HikeiNoticeController.luau に受けた時の音「{word}」が残っている`)
			end
		end
	end
)

test(
	"目標の指示の音は中立で、間隔を取らない。目標の音の後でも、士気・上忍の軍団・拠点の良報と悪報は鳴る。秘計の発動の音の後は今までどおり鳴らさない（#355）",
	function()
		-- 伊賀3 の「兵器が働く → 士気上昇 → 段が進む（目標の音）」。目標の音が先でも後でも、士気の良報は鳴る
		local state = HokokuOto.new()
		HokokuOto.mokuhyo(state, 0)
		expect(state).toEqual(HokokuOto.new())
		expect({ shiki(state, "Josho", "Mikatagun", 0) }).toEqual({ HokokuOto.OTO.Ryoho, "Narasu" })
		local ato = HokokuOto.new()
		HokokuOto.mokuhyo(ato, 5)
		expect({ shiki(ato, "Josho", "Tekigun", 5.1) }).toEqual({ HokokuOto.OTO.Akuho, "Narasu" })
		-- 上忍の軍団の知らせと拠点の陥落も、目標の音の直後に鳴る
		local hoka = HokokuOto.new()
		HokokuOto.mokuhyo(hoka, 10)
		expect((gundan(hoka, "Saishutsugeki", "Mikatagun", "上忍1", 10.1))).toBe(HokokuOto.OTO.Ryoho)
		HokokuOto.mokuhyo(hoka, 20)
		expect((kyoten(hoka, "Mikatagun", "Tekigun", 20.1))).toBe(HokokuOto.OTO.Akuho)
		-- 目標の音は、同じ系統を間隔の中で重ねない決まりも変えない
		local kasane = HokokuOto.new()
		expect((shiki(kasane, "Josho", "Mikatagun", 30))).toBe(HokokuOto.OTO.Ryoho)
		HokokuOto.mokuhyo(kasane, 30.1)
		expect(select(2, shiki(kasane, "Josho", "Mikatagun", 30.2))).toBe("Kankaku")
		-- 秘計の発動の音の後は、今までどおり良報も悪報も重ねない。目標の音はその間隔も解かない
		local hikei = HokokuOto.new()
		HokokuOto.hikeiHatsudo(hikei, 40)
		HokokuOto.mokuhyo(hikei, 40.05)
		expect(select(2, shiki(hikei, "Josho", "Mikatagun", 40.1))).toBe("Hikei")
		expect(select(2, shiki(hikei, "Josho", "Tekigun", 40.2))).toBe("Hikei")
		expect((shiki(hikei, "Josho", "Mikatagun", 40 + KANKAKU + 0.01))).toBe(HokokuOto.OTO.Ryoho)
		-- 呼ぶ側: 目標の音は、上の目標の行の文が替わった時に MokuhyoKanri が知らせの音の共通の口から鳴らす（#314・#381）。
		-- 足元の帯の目標の札では鳴らさない（1 つの合図で 1 回）
		local kanri = testkit.readFile("src/client/MokuhyoKanri.luau") :: string
		local controller = testkit.readFile("src/client/Controllers/HikeiNoticeController.luau") :: string
		if not string.find(kanri, 'HokokuOtoKanri.hyoji(HokokuOto.otoOf("Mokuhyo"))', 1, true) then
			error("MokuhyoKanri.luau が目標の音を共通の口から鳴らしていない")
		end
		for name, source in { MokuhyoKanri = kanri, HikeiNoticeController = controller } do
			if string.find(source, "SoundPlayer.playUi(Mokuhyo.OTO", 1, true) then
				error(
					`{name}.luau が目標の音を直に鳴らしている（共通の口 HokokuOtoKanri.hyoji を通す）`
				)
			end
		end
		if string.find(controller, 'otoOf("Mokuhyo")', 1, true) then
			error(
				"HikeiNoticeController.luau が目標の札に音を持たせている（上の目標の行の音と二重になる）"
			)
		end
	end
)

test(
	"良し悪しの分類は表 KEI の 1 か所で、いかなるときも鳴らす入口と拠点の報告も表から引く。出す側は良し悪しを書かない（#355）",
	function()
		-- 表の中身は良報か悪報だけ
		for _, hyo in HokokuOto.KEI do
			for _, kei in hyo do
				expect(kei == "Ryoho" or kei == "Akuho").toBe(true)
			end
		end
		-- 敵将の撃破の合図と制圧の合図は良報、危機の札は悪報として、その系統の時刻を書く
		local state = HokokuOto.new()
		HokokuOto.gekiha(state, 1)
		expect(state.naratta).toEqual({ [HokokuOto.KEI.Itsumo.Gekiha] = 1 })
		HokokuOto.seiatsu(state, 2)
		expect(state.naratta).toEqual({ [HokokuOto.KEI.Itsumo.Seiatsu] = 2 })
		HokokuOto.kiki(state, 3)
		expect(state.naratta[HokokuOto.KEI.Itsumo.Kiki]).toBe(3)
		expect(HokokuOto.KEI.Itsumo).toEqual({ Gekiha = "Ryoho", Seiatsu = "Ryoho", Kiki = "Akuho" })
		-- 拠点の報告の系統も表のとおり
		local seiatsu = HokokuOto.kyotenOf("Tekigun", "Mikatagun", MINE) :: HokokuOto.Hokoku
		local kanraku = HokokuOto.kyotenOf("Mikatagun", "Tekigun", MINE) :: HokokuOto.Hokoku
		expect(seiatsu.kei).toBe(HokokuOto.KEI.Kyoten.Seiatsu)
		expect(kanraku.kei).toBe(HokokuOto.KEI.Kyoten.Kanraku)
		-- 出す側（クライアントの札と音の取り次ぎ）は、良報・悪報の名前を自分で書かない
		for _, path in
			{
				"src/client/Controllers/HikeiNoticeController.luau",
				"src/client/Controllers/BattleStatusController.luau",
			}
		do
			local source = testkit.readFile(path) :: string
			for _, word in { '"Ryoho"', '"Akuho"' } do
				if string.find(source, word, 1, true) then
					error(`{path} に {word} の直書きがある（良し悪しは HokokuOto.KEI で決める）`)
				end
			end
		end
		-- 音の取り次ぎは、何を鳴らすかを表から引く判断（hyojiOf。士気は shikiOf）に任せる。ステージ ID・人物 ID では分けない
		local kanri = testkit.readFile("src/client/HokokuOtoKanri.luau") :: string
		if not string.find(kanri, "HokokuOto.hyojiOf(state, oto, os.clock(), kanou ~= false, PLAYER_GUN)", 1, true) then
			error("HokokuOtoKanri.luau が知らせの音を HokokuOto.hyojiOf で判断していない")
		end
		if
			not string.find(
				testkit.readFile("src/shared/HokokuOto.luau") :: string,
				"HokokuOto.shikiOf(kind, gun, playerGun)",
				1,
				true
			)
		then
			error("HokokuOto.hyojiOf が士気の知らせを HokokuOto.shikiOf で判断していない")
		end
		for _, source in { kanri, testkit.readFile("src/shared/HokokuOto.luau") :: string } do
			for _, word in { "stageId", "StageService", "Stages.", "Characters." } do
				if string.find(source, word, 1, true) then
					error(`知らせの音の判断に {word} がある（ステージ・人物で分けない）`)
				end
			end
		end
	end
)

test(
	"自分の軍の制圧は良報、自分の軍の拠点の陥落は悪報で、前と同じ音を鳴らす",
	function()
		local seiatsu = HokokuOto.kyotenOf("Tekigun", "Mikatagun", MINE) :: HokokuOto.Hokoku
		local kanraku = HokokuOto.kyotenOf("Mikatagun", "Tekigun", MINE) :: HokokuOto.Hokoku
		expect(seiatsu.kei).toBe("Ryoho")
		expect(kanraku.kei).toBe("Akuho")
		expect(HokokuOto.OTO[seiatsu.kei :: HokokuOto.Kei]).toBe(Sounds.kyotenSceneFor("Tekigun", "Mikatagun", MINE))
		expect(HokokuOto.OTO[kanraku.kei :: HokokuOto.Kei]).toBe(Sounds.kyotenSceneFor("Mikatagun", "Tekigun", MINE))
	end
)

test(
	"拠点の軍が変わっていない・最初に軍が届いた・軍の値でないときは報告にしない",
	function()
		expect(HokokuOto.kyotenOf("Mikatagun", "Mikatagun", MINE)).toBe(nil)
		expect(HokokuOto.kyotenOf(nil, "Mikatagun", MINE)).toBe(nil)
		expect(HokokuOto.kyotenOf(nil, "Tekigun", MINE)).toBe(nil)
		expect(HokokuOto.kyotenOf("Tekigun", nil, MINE)).toBe(nil)
		expect(HokokuOto.kyotenOf("Tekigun", "Butai", MINE)).toBe(nil)
	end
)

test(
	"敵将の撃破を伝える札（一時退避）は撃破の歓声、味方将の撃破と撤退で太鼓、味方の再出撃で法螺貝を鳴らす",
	function()
		local state = HokokuOto.new()
		local oto, kekka = gundan(state, "Taihi", "Tekigun", "上忍1", 0)
		expect(oto).toBe(HokokuOto.UCHITORI_OTO)
		expect(kekka).toBe("Narasu")
		expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 2))).toBe("Kanraku")
		expect((gundan(state, "Tettai", "Mikatagun", "上忍2", 4))).toBe("Kanraku")
		expect((gundan(state, "Saishutsugeki", "Mikatagun", "上忍1", 6))).toBe("Seiatsu")
		expect((gundan(state, "Saishutsugeki", "Tekigun", "上忍1", 8))).toBe("Kanraku")
	end
)

test(
	"1 枚の札に 1 つの音。同じ上忍の撃破から続く一時退避・予備兵なし・撤退も、札が出るたびに鳴らす（#381。前は最初の 1 回だけ）",
	function()
		local state = HokokuOto.new()
		expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 0))).toBe("Kanraku")
		-- 再起を待つ間に予備兵が尽きた（20 秒後）と、残兵力が尽きた（40 秒後）
		expect({ gundan(state, "Fuka", "Mikatagun", "上忍1", 20) }).toEqual({ "Kanraku", "Narasu" } :: { any })
		expect((gundan(state, "Tettai", "Mikatagun", "上忍1", 40))).toBe("Kanraku")
		-- 敵将の一時退避・再出撃・もう一度の一時退避も、札ごとに鳴る
		expect((gundan(state, "Taihi", "Tekigun", "上忍2", 50))).toBe(HokokuOto.UCHITORI_OTO)
		expect((gundan(state, "Saishutsugeki", "Tekigun", "上忍2", 90))).toBe("Kanraku")
		expect((gundan(state, "Taihi", "Tekigun", "上忍2", 100))).toBe(HokokuOto.UCHITORI_OTO)
	end
)

test(
	"同じ系統の音は間隔の中で1回にし、抑えた音は後から鳴らさない（間隔は最後に鳴らした時刻から数える）",
	function()
		local state = HokokuOto.new()
		expect((kyoten(state, "Tekigun", "Mikatagun", 10))).toBe("Seiatsu")
		-- 制圧と同時の良報（味方の再出撃）は、法螺貝を重ねない（帯を使わない狭い画面で札が同時に出た時）
		local oto, kekka = gundan(state, "Saishutsugeki", "Mikatagun", "上忍1", 10)
		expect(oto).toBe(nil)
		expect(kekka).toBe("Kankaku")
		expect((gundan(state, "Saishutsugeki", "Mikatagun", "上忍2", 10 + KANKAKU / 2))).toBe(nil)
		-- 抑えた報告は覚えていないので、間隔の後の報告で鳴らすのは新しい1回だけ
		expect((gundan(state, "Saishutsugeki", "Mikatagun", "上忍3", 10 + KANKAKU))).toBe("Seiatsu")
		expect((gundan(state, "Saishutsugeki", "Mikatagun", "上忍4", 10 + KANKAKU + 0.01))).toBe(nil)
	end
)

test(
	"良報を抑えている間でも新しい悪報は鳴らし、悪報の後の間隔の中は良報も鳴らさない",
	function()
		local state = HokokuOto.new()
		expect((gundan(state, "Saishutsugeki", "Mikatagun", "上忍1", 0))).toBe("Seiatsu")
		expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 0.2))).toBe("Kanraku")
		expect((gundan(state, "Taihi", "Mikatagun", "上忍2", 0.4))).toBe(nil)
		local oto, kekka = kyoten(state, "Tekigun", "Mikatagun", 0.2 + KANKAKU - 0.01)
		expect(oto).toBe(nil)
		expect(kekka).toBe("Kankaku")
		expect((kyoten(state, "Tekigun", "Mikatagun", 0.2 + KANKAKU))).toBe("Seiatsu")
	end
)

test("拠点の陥落と味方将の撃破が同時なら、太鼓は1回", function()
	local state = HokokuOto.new()
	expect((kyoten(state, "Mikatagun", "Tekigun", 3))).toBe("Kanraku")
	expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 3))).toBe(nil)
end)

test(
	"秘計の発動の音の後の間隔の中は、良報も悪報も重ねない（敵将の撃破を伝える札は鳴らす）",
	function()
		local state = HokokuOto.new()
		HokokuOto.hikeiHatsudo(state, 0)
		local oto, kekka = gundan(state, "Saishutsugeki", "Mikatagun", "上忍1", 0.1)
		expect(oto).toBe(nil)
		expect(kekka).toBe("Hikei")
		expect((gundan(state, "Taihi", "Mikatagun", "上忍1", KANKAKU - 0.01))).toBe(nil)
		expect((gundan(state, "Taihi", "Mikatagun", "上忍2", KANKAKU))).toBe("Kanraku")
		expect((gundan(state, "Taihi", "Tekigun", "上忍3", 0.1))).toBe(HokokuOto.UCHITORI_OTO)
	end
)

test(
	"鳴らせない間（ロビー・待機中・イベントシーン）は鳴らさず、間隔も使わない",
	function()
		local state = HokokuOto.new()
		local oto, kekka = gundan(state, "Taihi", "Mikatagun", "上忍1", 0, false)
		expect(oto).toBe(nil)
		expect(kekka).toBe("Mienai")
		local seiatsu, seiatsuKekka =
			HokokuOto.handan(state, HokokuOto.kyotenOf("Tekigun", "Mikatagun", MINE) :: HokokuOto.Hokoku, 0, false)
		expect(seiatsu).toBe(nil)
		expect(seiatsuKekka).toBe("Mienai")
		-- 鳴らせるようになってすぐの報告は鳴らす（鳴らせない間の報告で間隔を使っていない）
		expect((gundan(state, "Taihi", "Mikatagun", "上忍2", 0.1))).toBe("Kanraku")
	end
)

test("新しい状態は、間隔を持たない（次の出撃に持ち越さない）", function()
	local state = HokokuOto.new()
	expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 0))).toBe("Kanraku")
	local next = HokokuOto.new()
	expect((gundan(next, "Taihi", "Mikatagun", "上忍1", 0.1))).toBe("Kanraku")
end)

test("鳴らす音は、どれも登録表にある", function()
	for _, name in HokokuOto.OTO do
		expect(Sounds.get(name) ~= nil).toBe(true)
	end
end)

-- 敵の将の撃破（敵の将が倒された合図と「{名前}を撃破！」の知らせ。いかなるときも鳴らす。本人の指示 2026-11-30。
-- 専用の音は #138 の PM判断 2026-10-23 20:10）

local UCHITORI = HokokuOto.UCHITORI_OTO

test(
	"最終撃破の専用の音は、登録済みの短い金属音（Guard）を Guard の登録のまま使い、新しい素材を足さない",
	function()
		expect(UCHITORI).toBe("Guard")
		expect(Config.Uchitori.Oto.Sound).toBe(UCHITORI)
		local guard = Sounds.get(UCHITORI) :: Sounds.Definition
		expect(guard.id).toBe(9119072660)
		expect(guard.duration < 1).toBe(true)
		expect(Config.Sound.Volume.Guard).toBe(0.6)
		expect(Config.Uchitori.Oto.Volume > 0 and Config.Uchitori.Oto.Volume <= 1).toBe(true)
		expect(Config.Uchitori.Oto.Speed > 0).toBe(true)
	end
)

test(
	"敵将の撃破を伝える札（一時退避・予備兵なし・撃破！）は、どれも撃破の音を鳴らす。同じ名前の 2 回目も鳴らす",
	function()
		local state = HokokuOto.new()
		expect((gundan(state, "Taihi", "Tekigun", "上忍1", 0))).toBe(UCHITORI)
		local fuka, fukaKekka = gundan(state, "Fuka", "Tekigun", "上忍1", 0.2)
		expect(fuka).toBe(UCHITORI)
		expect(fukaKekka).toBe("Narasu")
		local oto, kekka = gundan(state, "Uchitori", "Tekigun", "上忍1", 0.3)
		expect(oto).toBe(UCHITORI)
		expect(kekka).toBe("Narasu")
		-- 同じ名前の 2 回目（出し直した追手・同じ名前の別の出会い）も鳴らす
		local again, againKekka = gundan(state, "Uchitori", "Tekigun", "上忍1", 5)
		expect(again).toBe(UCHITORI)
		expect(againKekka).toBe("Narasu")
		expect((gundan(state, "Uchitori", "Tekigun", "上忍1", 5.1))).toBe(UCHITORI)
	end
)

test(
	"退避を経ずにすぐ退場した敵将は、専用の音だけを鳴らし、法螺貝を重ねない",
	function()
		local state = HokokuOto.new()
		expect((gundan(state, "Uchitori", "Tekigun", "上忍2", 0))).toBe(UCHITORI)
		-- 専用の音の後の間隔の中は、ほかの良報の法螺貝も重ねない。悪報は今までどおり鳴らす
		local seiatsu, seiatsuKekka = kyoten(state, "Tekigun", "Mikatagun", 0.1)
		expect(seiatsu).toBe(nil)
		expect(seiatsuKekka).toBe("Kankaku")
		expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 0.2))).toBe("Kanraku")
	end
)

test(
	"同時の撃破も、間隔の中の別の撃破も、どれも鳴らす（撃破の音どうしを間隔で消さない）",
	function()
		local state = HokokuOto.new()
		expect((gundan(state, "Uchitori", "Tekigun", "上忍1", 10))).toBe(UCHITORI)
		local oto, kekka = gundan(state, "Uchitori", "Tekigun", "上忍2", 10)
		expect(oto).toBe(UCHITORI)
		expect(kekka).toBe("Narasu")
		expect((gundan(state, "Uchitori", "Tekigun", "上忍4", 10 + KANKAKU / 2))).toBe(UCHITORI)
		expect((gundan(state, "Uchitori", "Tekigun", "上忍5", 10 + KANKAKU))).toBe(UCHITORI)
	end
)

test("秘計の発動の音の後と、良報・悪報の直後でも、撃破の専用の音は鳴らす", function()
	local state = HokokuOto.new()
	HokokuOto.hikeiHatsudo(state, 0)
	expect((gundan(state, "Uchitori", "Tekigun", "上忍1", 0.1))).toBe(UCHITORI)
	local other = HokokuOto.new()
	expect((kyoten(other, "Mikatagun", "Tekigun", 0))).toBe("Kanraku")
	expect((gundan(other, "Uchitori", "Tekigun", "上忍2", 0.1))).toBe(UCHITORI)
end)

test("鳴らせない間（イベントシーンの間など）の撃破の知らせも鳴らす", function()
	local state = HokokuOto.new()
	local oto, kekka = gundan(state, "Uchitori", "Tekigun", "上忍1", 0, false)
	expect(oto).toBe(UCHITORI)
	expect(kekka).toBe("Narasu")
	expect((gundan(state, "Uchitori", "Tekigun", "上忍1", 1, false))).toBe(UCHITORI)
	expect((gundan(state, "Uchitori", "Tekigun", "上忍2", 1.1))).toBe(UCHITORI)
end)

test(
	"敵の将が倒された合図は、いかなるときも鳴らす（札が無くても・同じ将の 2 回目・同時・良報と悪報と秘計の発動の音の直後）",
	function()
		local state = HokokuOto.new()
		HokokuOto.hikeiHatsudo(state, 0)
		expect((kyoten(state, "Mikatagun", "Tekigun", 0))).toBe(nil)
		for _, now in { 0, 0, 0.1, KANKAKU / 2, KANKAKU, 30 } do
			local oto, kekka = HokokuOto.gekiha(state, now)
			expect(oto).toBe(UCHITORI)
			expect(kekka).toBe("Narasu")
		end
		-- 撃破の札（一時退避・撃破！）は、撃破の音の直後でも撃破の音を鳴らす（#381。札を送った撃破は合図で鳴らさず、札が
		-- 出た時に鳴らすので、札と札のどちらも撃破の音）
		local next = HokokuOto.new()
		HokokuOto.gekiha(next, 10)
		expect({ gundan(next, "Taihi", "Tekigun", "上忍1", 10) }).toEqual({ UCHITORI, "Narasu" } :: { any })
		expect((gundan(next, "Uchitori", "Tekigun", "上忍2", 10))).toBe(UCHITORI)
		-- 撃破の音の後の間隔の中は、ほかの良報の法螺貝を重ねない。悪報は今までどおり鳴らす
		expect((kyoten(next, "Tekigun", "Mikatagun", 10.1))).toBe(nil)
		expect((gundan(next, "Taihi", "Mikatagun", "上忍3", 10.2))).toBe("Kanraku")
		expect((kyoten(next, "Tekigun", "Mikatagun", 10.2 + KANKAKU))).toBe("Seiatsu")
	end
)

test(
	"撃破の専用の音は、プレイヤーにとっての良報（敵将）だけ。自分の軍の上忍の退場は今までどおり悪報の太鼓",
	function()
		local state = HokokuOto.new()
		local mikata = HokokuOto.gundanOf("Uchitori", "Mikatagun", "上忍1", MINE)
		expect(mikata.uchitori).toBe(nil)
		expect(mikata.kei).toBe("Akuho")
		expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 0))).toBe("Kanraku")
		expect((gundan(state, "Uchitori", "Mikatagun", "上忍1", 2))).toBe("Kanraku")
		local teki = HokokuOto.gundanOf("Uchitori", "Tekigun", "上忍1", MINE)
		expect(teki.uchitori).toBe("Tekigun/上忍1")
		expect(teki.kei).toBe("Ryoho")
		-- 敵将の撃破を伝える札（撃破！・一時退避・予備兵なし）だけを撃破の音にし、撤退・再出撃・補充の帰還はしない
		for _, kind in { "Taihi", "Fuka" } do
			expect(HokokuOto.gundanOf(kind, "Tekigun", "上忍1", MINE).uchitori).toBe("Tekigun/上忍1")
			expect(HokokuOto.gundanOf(kind, "Mikatagun", "上忍1", MINE).uchitori).toBe(nil)
		end
		for _, kind in { "Tettai", "Saishutsugeki", "Kikan" } do
			expect(HokokuOto.gundanOf(kind, "Tekigun", "上忍1", MINE).uchitori).toBe(nil)
		end
	end
)

test("新しい状態でも、敵将の撃破の知らせは鳴らす", function()
	local state = HokokuOto.new()
	expect((gundan(state, "Uchitori", "Tekigun", "上忍1", 0))).toBe(UCHITORI)
	local next = HokokuOto.new()
	expect((gundan(next, "Uchitori", "Tekigun", "上忍1", 0.1))).toBe(UCHITORI)
end)

test(
	"プレイヤーにとっての良報だけに歓声の場面を添え、最終撃破は Uchitori、拠点の制圧は Seiatsu、ほかの良報は Ryoho",
	function()
		local seiatsu = HokokuOto.kyotenOf("Tekigun", "Mikatagun", MINE) :: HokokuOto.Hokoku
		local kanraku = HokokuOto.kyotenOf("Mikatagun", "Tekigun", MINE) :: HokokuOto.Hokoku
		expect(seiatsu.kanki).toBe("Seiatsu")
		expect(kanraku.kanki).toBe(nil)
		expect(HokokuOto.gundanOf("Uchitori", "Tekigun", "上忍1", MINE).kanki).toBe("Uchitori")
		-- 味方将の退場は悪報で、歓声にしない
		expect(HokokuOto.gundanOf("Uchitori", "Mikatagun", "上忍1", MINE).kanki).toBe(nil)
		for kind in HokokuOto.KEI.Gundan do
			for _, gun in Gun.list do
				local hokoku = HokokuOto.gundanOf(kind, gun, "上忍1", MINE)
				if hokoku.kei ~= "Ryoho" then
					expect(hokoku.kanki).toBe(nil)
				elseif hokoku.uchitori then
					expect(hokoku.kanki).toBe("Uchitori")
				else
					expect(hokoku.kanki).toBe("Ryoho")
				end
			end
		end
		-- 表に無い種類（中立）は歓声にしない
		expect(HokokuOto.gundanOf("Shiranai", "Tekigun", "上忍1", MINE).kanki).toBe(nil)
	end
)

test(
	"自分の軍の拠点の制圧（制圧の合図）は、秘計の発動の音・撃破の音・良報と悪報の直後でも鳴らす（#225）",
	function()
		local state = HokokuOto.new()
		-- 秘計の発動の音の直後
		HokokuOto.hikeiHatsudo(state, 10)
		local oto, kekka = HokokuOto.seiatsu(state, 10.1)
		expect(oto).toBe(HokokuOto.OTO.Ryoho)
		expect(kekka).toBe("Narasu")
		-- 敵の将の撃破の音の直後
		HokokuOto.gekiha(state, 20)
		expect(select(2, HokokuOto.seiatsu(state, 20.1))).toBe("Narasu")
		-- 悪報（自分の軍の拠点の陥落）の直後
		local kanraku = HokokuOto.kyotenOf("Mikatagun", "Tekigun", MINE) :: HokokuOto.Hokoku
		expect(select(2, HokokuOto.handan(state, kanraku, 30, true))).toBe("Narasu")
		expect(select(2, HokokuOto.seiatsu(state, 30.1))).toBe("Narasu")
		-- 続けての制圧も、そのたびに鳴らす
		expect(select(2, HokokuOto.seiatsu(state, 30.2))).toBe("Narasu")
		-- 制圧の音の後の間隔の中は、ほかの良報の法螺貝を重ねない。悪報は鳴る
		local ryoho = HokokuOto.gundanOf("Saishutsugeki", "Mikatagun", "上忍3", MINE)
		expect(select(2, HokokuOto.handan(state, ryoho, 30.3, true))).toBe("Kankaku")
		expect(select(2, HokokuOto.handan(state, kanraku, 40, true))).toBe("Narasu")
	end
)

test(
	"危機の札の音は、秘計の発動の音・撃破の音・良報と悪報の直後でも鳴らし、続けて出た札もそのたびに鳴らす（#236）",
	function()
		local state = HokokuOto.new()
		-- 秘計の発動の音の直後
		HokokuOto.hikeiHatsudo(state, 10)
		local oto, kekka = HokokuOto.kiki(state, 10.1)
		expect(oto).toBe(HokokuOto.OTO.Akuho)
		expect(oto).toBe("Kanraku")
		expect(kekka).toBe("Narasu")
		-- 敵の将の撃破の音・制圧の音の直後
		HokokuOto.gekiha(state, 20)
		expect(select(2, HokokuOto.kiki(state, 20.1))).toBe("Narasu")
		HokokuOto.seiatsu(state, 25)
		expect(select(2, HokokuOto.kiki(state, 25.1))).toBe("Narasu")
		-- 悪報（自分の軍の拠点の陥落）の直後
		local kanraku = HokokuOto.kyotenOf("Mikatagun", "Tekigun", MINE) :: HokokuOto.Hokoku
		expect(select(2, HokokuOto.handan(state, kanraku, 30, true))).toBe("Narasu")
		expect(select(2, HokokuOto.kiki(state, 30.1))).toBe("Narasu")
		-- 続けて出た札も、そのたびに鳴らす
		expect(select(2, HokokuOto.kiki(state, 30.2))).toBe("Narasu")
	end
)

test(
	"危機の札の音の後の間隔の中は、今までの決まりどおり、ほかの悪報と良報の音を重ねない（#236）",
	function()
		local state = HokokuOto.new()
		HokokuOto.kiki(state, 40)
		local kanraku = HokokuOto.kyotenOf("Mikatagun", "Tekigun", MINE) :: HokokuOto.Hokoku
		expect(select(2, HokokuOto.handan(state, kanraku, 40.1, true))).toBe("Kankaku")
		local ryoho = HokokuOto.gundanOf("Saishutsugeki", "Mikatagun", "上忍3", MINE)
		expect(select(2, HokokuOto.handan(state, ryoho, 40.2, true))).toBe("Kankaku")
		-- 間隔が過ぎたら、今までどおり鳴る
		local ato = 40 + Config.Sound.HokokuKankaku + 0.1
		expect(select(2, HokokuOto.handan(state, kanraku, ato, true))).toBe("Narasu")
	end
)

test(
	"策の成否の札（#472）: 成功は良報の歓声、失敗は悪報の太鼓。ほかの良報・悪報と同じ間隔で見て、軍では裏返さない",
	function()
		local seiko = HokokuOto.hyojiOf(HokokuOto.new(), HokokuOto.otoSaku("Seiko"), 0, true, MINE)
		expect({ seiko.oto, seiko.kekka, seiko.kanki, seiko.kei, seiko.dedokoro }).toEqual(
			{ HokokuOto.OTO.Ryoho, "Narasu", "Ryoho", "Ryoho", "Saku.Seiko" } :: { any }
		)
		local shippai = HokokuOto.hyojiOf(HokokuOto.new(), HokokuOto.otoSaku("Shippai"), 0, true, "Tekigun")
		expect({ shippai.oto, shippai.kekka, shippai.kanki, shippai.kei }).toEqual(
			{ HokokuOto.OTO.Akuho, "Narasu", nil, "Akuho" } :: { any }
		)
		-- 失敗の時に同時に出る「敵の士気が上昇！」の太鼓の直後は重ねない
		local state = HokokuOto.new()
		HokokuOto.hyojiOf(state, HokokuOto.otoShiki("Josho", "Tekigun"), 10, true, MINE)
		local kasanaru = HokokuOto.hyojiOf(state, HokokuOto.otoSaku("Shippai"), 10.1, true, MINE)
		expect({ kasanaru.oto, kasanaru.kekka }).toEqual({ nil, "Kankaku" } :: { any })
		-- 鳴らせない間（戦闘の外）は鳴らさない。表に無い済み方は中立
		expect(HokokuOto.hyojiOf(HokokuOto.new(), HokokuOto.otoSaku("Seiko"), 0, false, MINE).kekka).toBe("Mienai")
		expect(HokokuOto.hyojiOf(HokokuOto.new(), HokokuOto.otoSaku("x"), 0, true, MINE).kekka).toBe("Chuuritsu")
	end
)
