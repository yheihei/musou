--!strict
local Config = require("./Config")
local Dankai = require("./Dankai")
local HojuTempo = require("./HojuTempo")
local Aura = require("./Aura")
local DaiEnshutsu = require("./DaiEnshutsu")
local GundanNotice = require("./GundanNotice")
local HokokuOto = require("./HokokuOto")
local KataOmomi = require("./KataOmomi")
local Kyoteki = require("./Kyoteki")
local Kyoten = require("./Kyoten")
local Stats = require("./Stats")
local Muteki = require("./Muteki")
local Serifu = require("./Serifu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整しても変わらないよう、判断のテストでは決まった秒を使う
local BYO = 60

-- 倒せるようになった時の台詞の並び（#369。1 本でも 1 行の並び）
local TAOSERU_GYO = { speaker = "Atoza", hyojo = "Ikari" :: any, id = "KyotekiTaoseru" }
local TAOSERU = { TAOSERU_GYO }

-- 作り物の表（使うステージがまだ無い。#309）。段は Deru（強敵が出る）→ Tokeru（済むと倒せる）→ Taosu の順のつもり
local DAN_IDS = { "Deru", "Tokeru", "Taosu" }
-- 段だけ（秒では去らない。伊賀4 の見込みの形）
local DAN: Dankai.Kyoteki = { jonin = "Nise", ashidome = "MikataA", taoseruDan = "Tokeru", taoseru = TAOSERU }
-- 段と秒の両方
local RYOHO: Dankai.Kyoteki = { jonin = "Nise", taoseruDan = "Tokeru", byoDeSaru = true, taoseru = TAOSERU }
-- 秒だけ（#249 の形。何も足さない）
local BYO_DAKE: Dankai.Kyoteki = { jonin = "Nise", ashidome = "MikataA" }

-- KyotekiService の見直しをなぞる（1 秒ごと。無敵は JoninService.setMuteki と同じ、理由ごとの「この時刻まで」。#310）。
-- sundaAt は段 ID → 済む時刻。owari 秒まで流し、時刻ごとの判断と、その時刻に当たるか（無敵でないか）を返す。
-- musou は、強敵が出す無双（大技）の並び（at に出し、判定の終わりは at + nagasa。yameru は途中でやめる時刻。
-- JoninKotaiService は出す時に無双の理由で掛け、やめた時に無双の理由だけ外す）
type Koma = { t: number, handan: Kyoteki.Handan, ataru: boolean, riyu: { string } }
type Musou = { at: number, nagasa: number, yameru: number? }
local function nagasu(
	teigi: Dankai.Kyoteki,
	byo: number,
	sundaAt: { [string]: number },
	owari: number,
	musou: { Musou }?
): { Koma }
	local function sundaOf(t: number): Kyoteki.Sunda
		local sunda = {}
		for id, at in sundaAt do
			if at <= t then
				sunda[id] = true
			end
		end
		return sunda
	end
	local koma: { Koma } = {}
	local saruByo = Kyoteki.saruByoOf(teigi, byo)
	local made: number? = saruByo
	local muteki: Muteki.Jotai = {}
	-- 現れた時に 1 回だけ、強敵の理由で掛ける
	local taosenai = Kyoteki.taosenaiKa(teigi, sundaOf(0))
	local hajime = Kyoteki.mutekiByoOf(teigi, byo, sundaOf(0), 10)
	if hajime then
		Muteki.kakeru(muteki, "Kyoteki", hajime)
	end
	for t = 0, owari do
		for _, m in musou or {} do
			if m.at == t then
				Muteki.kakeru(muteki, "Musou", m.at + m.nagasa)
			end
			if m.yameru == t then
				Muteki.kakeru(muteki, "Musou", nil)
			end
		end
		local sunda = sundaOf(t)
		local handan = Kyoteki.handanOf(teigi, if made then made - t else nil, sunda)
		if handan == "Saru" then
			Muteki.kakeru(muteki, "Kyoteki", nil)
		elseif taosenai and not Kyoteki.taosenaiKa(teigi, sunda) then
			-- 倒せるようになった変わり目に、強敵の理由だけ外す
			taosenai = false
			Muteki.kakeru(muteki, "Kyoteki", nil)
		end
		table.insert(koma, {
			t = t,
			handan = handan,
			ataru = handan ~= "Saru" and not Muteki.ka(muteki, t),
			riyu = Muteki.riyuOf(muteki, t),
		})
		if handan == "Saru" then
			break
		end
	end
	return koma
end

test(
	"段が済む前は当たらず（倒せない）、済むと当たる（倒せる）。秒では去らない",
	function()
		-- 段が済む前
		expect(Kyoteki.taosenaiKa(DAN, {})).toBe(true)
		expect(Kyoteki.taosenaiKa(DAN, { Deru = true })).toBe(true)
		expect(Kyoteki.handanOf(DAN, nil, { Deru = true })).toBe("Taosenai")
		-- 済んだ後
		expect(Kyoteki.taosenaiKa(DAN, { Deru = true, Tokeru = true })).toBe(false)
		expect(Kyoteki.handanOf(DAN, nil, { Deru = true, Tokeru = true })).toBe("Taoseru")
		-- 秒では去らない（去る時刻を持たない）
		expect(Kyoteki.byoDeSaruKa(DAN)).toBe(false)
		expect(Kyoteki.saruByoOf(DAN, BYO)).toBe(nil)
		-- 倒せない間は切れない期限で無敵を掛け（終わりの時刻が決まらない）、倒せるなら掛けない
		expect(Kyoteki.mutekiByoOf(DAN, BYO, {})).toBe(math.huge)
		expect(Kyoteki.mutekiByoOf(DAN, BYO, { Deru = true })).toBe(math.huge)
		expect(Kyoteki.mutekiByoOf(DAN, BYO, { Tokeru = true })).toBe(nil)

		-- 見直しをなぞる: 150 秒で段が済む。秒（60）を過ぎても去らず、済むまで 1 度も当たらない
		local koma = nagasu(DAN, BYO, { Deru = 0, Tokeru = 150 }, 300)
		expect(#koma).toBe(301)
		for _, k in koma do
			if k.t < 150 then
				expect({ k.t, k.handan, k.ataru } :: { any }).toEqual({ k.t, "Taosenai", false })
			else
				-- 強敵の理由だけを外すので、済んだ見直しのその場で当たる（前の掛け直しの残りを待つ遅れは無い。#310）
				expect({ k.t, k.handan, k.ataru } :: { any }).toEqual({ k.t, "Taoseru", true })
			end
		end
		-- 大技の途中に段が済んだら、無双の判定の終わりまでは当たらず（無双の理由が残る）、その後に当たる
		local waza = nagasu(DAN, BYO, { Deru = 0, Tokeru = 150 }, 160, { { at = 148, nagasa = 5 } })
		expect({ waza[150].t, waza[150].ataru } :: { any }).toEqual({ 149, false })
		expect(waza[150].riyu).toEqual({ "Kyoteki", "Musou" })
		expect({ waza[151].t, waza[151].handan, waza[151].ataru } :: { any }).toEqual({ 150, "Taoseru", false })
		expect(waza[151].riyu).toEqual({ "Musou" })
		expect({ waza[153].t, waza[153].ataru } :: { any }).toEqual({ 152, false })
		expect({ waza[154].t, waza[154].ataru } :: { any }).toEqual({ 153, true })
	end
)

test("現れた時にもう段が済んでいれば、始めから倒せる（無敵を掛けない）", function()
	local koma = nagasu(DAN, BYO, { Deru = 0, Tokeru = 0 }, 5)
	for _, k in koma do
		expect({ k.handan, k.ataru } :: { any }).toEqual({ "Taoseru", true })
	end
end)

test(
	"秒と段の両方（byoDeSaru = true）: 段は倒せるようになるまで、秒は去るまで。段が済む前でも後でも、秒が尽きたら去る",
	function()
		expect(Kyoteki.byoDeSaruKa(RYOHO)).toBe(true)
		expect(Kyoteki.saruByoOf(RYOHO, BYO)).toBe(BYO)
		-- 残りがある間は段で決まる
		expect(Kyoteki.handanOf(RYOHO, 30, {})).toBe("Taosenai")
		expect(Kyoteki.handanOf(RYOHO, 30, { Tokeru = true })).toBe("Taoseru")
		expect(Kyoteki.handanOf(RYOHO, 0.01, { Tokeru = true })).toBe("Taoseru")
		-- 秒が尽きたら、段が済んでいてもいなくても去る（去るほうが先）
		expect(Kyoteki.handanOf(RYOHO, 0, {})).toBe("Saru")
		expect(Kyoteki.handanOf(RYOHO, 0, { Tokeru = true })).toBe("Saru")
		expect(Kyoteki.handanOf(RYOHO, -3, { Tokeru = true })).toBe("Saru")
		-- 無敵は段の行と同じ掛け方（倒せない間は切れない期限、倒せるなら掛けない）
		expect(Kyoteki.mutekiByoOf(RYOHO, BYO, {})).toBe(math.huge)
		expect(Kyoteki.mutekiByoOf(RYOHO, BYO, { Tokeru = true })).toBe(nil)

		-- 20 秒で段が済む: 20 秒までは当たらず、その後は当たり、60 秒で去る
		local hayai = nagasu(RYOHO, BYO, { Tokeru = 20 }, 200)
		expect(#hayai).toBe(61)
		expect({ hayai[20].handan, hayai[20].ataru } :: { any }).toEqual({ "Taosenai", false })
		expect({ hayai[25].handan, hayai[25].ataru } :: { any }).toEqual({ "Taoseru", true })
		expect(hayai[61].handan).toBe("Saru")
		-- 段が済まないまま: 1 度も当たらず、60 秒で去る
		local sumanai = nagasu(RYOHO, BYO, {}, 200)
		expect(#sumanai).toBe(61)
		for i = 1, 60 do
			expect({ sumanai[i].handan, sumanai[i].ataru } :: { any }).toEqual({ "Taosenai", false })
		end
		expect(sumanai[61].handan).toBe("Saru")

		-- byoDeSaru = false は、段があれば省いたのと同じ（去らない）
		local saranai: Dankai.Kyoteki = { jonin = "Nise", taoseruDan = "Tokeru", byoDeSaru = false, taoseru = TAOSERU }
		expect(Kyoteki.saruByoOf(saranai, BYO)).toBe(nil)
		-- byoDeSaru = true は、段が無ければ省いたのと同じ（#249 の形）
		local saru: Dankai.Kyoteki = { jonin = "Nise", byoDeSaru = true }
		expect(Kyoteki.saruByoOf(saru, BYO)).toBe(BYO)
		expect(Kyoteki.mutekiByoOf(saru, BYO, {})).toBe(BYO + Config.Kyoteki.MutekiYoyu)
	end
)

test(
	"新しい欄が無い行（#249 の形）は今までと同じ: いる間ずっと倒せず、秒が尽きたら去る。無敵は現れた時に 1 回（秒 + 10）",
	function()
		expect(Kyoteki.byoDeSaruKa(BYO_DAKE)).toBe(true)
		expect(Kyoteki.saruByoOf(BYO_DAKE, BYO)).toBe(BYO)
		-- 現れた時に 1 回だけ、秒 + 10（#249 の KyotekiService の os.clock() + byo + 10。余りは Kyoteki 節の MutekiYoyu へ
		-- 移した。#310。値は同じ）
		expect(Config.Kyoteki.MutekiYoyu).toBe(10)
		expect(Kyoteki.mutekiByoOf(BYO_DAKE, BYO, {})).toBe(BYO + 10)
		expect(Kyoteki.mutekiByoOf(BYO_DAKE, BYO, {}, 4)).toBe(BYO + 4)
		-- どの段が済んでも変わらない
		local zenbu = { Deru = true, Tokeru = true, Taosu = true }
		for _, sunda in { {}, { Deru = true }, zenbu } :: { Kyoteki.Sunda } do
			expect(Kyoteki.taosenaiKa(BYO_DAKE, sunda)).toBe(true)
			expect(Kyoteki.mutekiByoOf(BYO_DAKE, BYO, sunda)).toBe(BYO + 10)
			for nokori = BYO, 1, -1 do
				expect(Kyoteki.handanOf(BYO_DAKE, nokori, sunda)).toBe("Taosenai")
			end
			expect(Kyoteki.handanOf(BYO_DAKE, 0, sunda)).toBe("Saru")
		end
		-- 見直しをなぞる: 段が途中で済んでも、60 秒まで 1 度も当たらず、60 秒で去る
		for _, sundaAt in { {}, { Deru = 0, Tokeru = 10, Taosu = 30 } } :: { { [string]: number } } do
			local koma = nagasu(BYO_DAKE, BYO, sundaAt, 200)
			expect(#koma).toBe(BYO + 1)
			for i = 1, BYO do
				expect({ koma[i].handan, koma[i].ataru } :: { any }).toEqual({ "Taosenai", false })
				expect(koma[i].riyu).toEqual({ "Kyoteki" })
			end
			expect(koma[BYO + 1].handan).toBe("Saru")
		end
	end
)

test(
	"伊賀3 の「狐白でない者」（#249）の秒の振る舞いは変わらない: 新しい欄は無く、180 秒は倒せず、180 秒で去り、無敵は現れた時の 190 秒を 1 回（#364 で 60 → 180）",
	function()
		local list = Dankai.kyotekiOf("Iga3")
		expect(#list).toBe(1)
		local nise = list[1]
		expect(nise.jonin).toBe("KariKohakuJo")
		-- 新しい欄は 1 つも書いていない
		expect(nise.taoseruDan).toBe(nil)
		expect(nise.byoDeSaru).toBe(nil)
		expect(nise.taoseru).toBe(nil)
		-- 秒は Config の値 1 つ（#364 の本人の依頼 2026-12-06「3分ぐらい滞在してくれない？」で 60 → 180。無敵は余りの 10 を足す）
		local byo = Config.Kyoteki.Byo
		expect(byo).toBe(180)
		expect(Kyoteki.saruByoOf(nise, byo)).toBe(180)
		expect(Kyoteki.mutekiByoOf(nise, byo, {})).toBe(190)
		-- 伊賀3 の段がどこまで済んでいても（強敵は 3 段が済んだ時に出る）、判断は残りの秒だけで決まる
		local teigi = Dankai.get("Iga3") :: Dankai.Teigi
		local sundaAt: { [string]: number } = {}
		local zenbu: Kyoteki.Sunda = {}
		for i, dan in teigi.dan do
			-- 1〜3 段は出る前に済み、4 段より後は出ている間に 10 秒おきに済む
			sundaAt[dan.id] = math.max(i - 3, 0) * 10
			zenbu[dan.id] = true
		end
		for _, sunda in { {}, zenbu } :: { Kyoteki.Sunda } do
			for nokori = byo, 1, -1 do
				expect(Kyoteki.handanOf(nise, nokori, sunda)).toBe("Taosenai")
			end
			expect(Kyoteki.handanOf(nise, 0, sunda)).toBe("Saru")
			expect(Kyoteki.handanOf(nise, -1, sunda)).toBe("Saru")
		end
		for _, each in { {}, sundaAt } do
			local koma = nagasu(nise, byo, each, 400)
			expect(#koma).toBe(181)
			for i = 1, 180 do
				expect({ koma[i].t, koma[i].handan, koma[i].ataru } :: { any }).toEqual({ i - 1, "Taosenai", false })
			end
			expect({ koma[181].t, koma[181].handan } :: { any }).toEqual({ 180, "Saru" })
		end
	end
)

test(
	"伊賀3 の「狐白でない者」は、乱舞を出し終えても・途中でやめても、180 秒の間 1 度も当たらない（#310。前は乱舞を 1 回出すと無敵が外れた）",
	function()
		local nise = Dankai.kyotekiOf("Iga3")[1]
		local byo = Config.Kyoteki.Byo
		-- 乱舞（KohakuRanbu）は出てから 30 秒より後に自然に出る（HajimeMachi 30）。予兆 2 秒 + 判定
		local ranbu = (Config.Kata.Kojin :: any).KariKohakuJo.KohakuRanbu
		expect(ranbu.MusouHatsudo).toBe(true)
		expect(ranbu.HajimeMachi).toBe(30)
		local nagasa = math.ceil(ranbu.YobiDosa + ranbu.Active)
		for _, musou in
			{
				-- 出し終える（期限が切れる）
				{ { at = 31, nagasa = nagasa } },
				-- のけぞりなどで途中でやめる（無双の理由だけ外す）
				{ { at = 31, nagasa = nagasa, yameru = 32 } },
				-- 現れてすぐ（窓口の UseKata）と、去る間際の 2 回
				{ { at = 2, nagasa = nagasa }, { at = byo - 3, nagasa = nagasa } },
			} :: { { any } }
		do
			local koma = nagasu(nise, byo, {}, 400, musou)
			expect(#koma).toBe(181)
			for i = 1, 180 do
				expect({ koma[i].t, koma[i].handan, koma[i].ataru } :: { any }).toEqual({ i - 1, "Taosenai", false })
				expect(table.find(koma[i].riyu, "Kyoteki") ~= nil).toBe(true)
			end
			expect({ koma[181].t, koma[181].handan } :: { any }).toEqual({ 180, "Saru" })
		end
		-- 乱舞の間は、強敵と無双の両方の理由が残る
		local koma = nagasu(nise, byo, {}, 200, { { at = 31, nagasa = nagasa } })
		expect(koma[33].riyu).toEqual({ "Kyoteki", "Musou" })
		expect(koma[32 + nagasa].riyu).toEqual({ "Kyoteki" })
	end
)

test(
	"撃破として終えるのは、倒せる間の撃破と、秒で去らない行の撃破。倒せない間に倒れた秒で去る行（#249 の形）は今までどおり去る道で終える",
	function()
		-- 倒れていなければ終えない
		for _, taosenai in { true, false } do
			for _, saruAri in { true, false } do
				expect(Kyoteki.taosaretaKa(taosenai, saruAri, false)).toBe(false)
			end
		end
		-- 倒せる間の撃破（秒で去る行も去らない行も）
		expect(Kyoteki.taosaretaKa(false, false, true)).toBe(true)
		expect(Kyoteki.taosaretaKa(false, true, true)).toBe(true)
		-- 秒で去らない行は、倒せない間に倒れても終える（撃破のほかに終わりが無い）
		expect(Kyoteki.taosaretaKa(true, false, true)).toBe(true)
		-- #249 の形（倒せないまま・秒で去る）は、倒れていても撃破として終えない
		expect(Kyoteki.taosaretaKa(true, true, true)).toBe(false)
	end
)

test(
	"幻として消えた強敵は、欄や倒せるかにかかわらず Kieta（部隊も同時に外す。#415 の side⑤）。消えていなければ撃破の判断のまま",
	function()
		for _, taosenai in { true, false } do
			for _, saruAri in { true, false } do
				-- 消された将は体力 0 なので taoreta も立つ。どちらでも消えたのが先
				expect(Kyoteki.owariOf(taosenai, saruAri, true, true)).toBe("Kieta")
				expect(Kyoteki.owariOf(taosenai, saruAri, false, true)).toBe("Kieta")
				expect(Kyoteki.owariOf(taosenai, saruAri, false, false)).toBe(nil)
				local taosareta = Kyoteki.taosaretaKa(taosenai, saruAri, true)
				expect(Kyoteki.owariOf(taosenai, saruAri, true, false)).toBe(if taosareta then "Taosareta" else nil)
			end
		end
		-- 伊賀4 の 3 行（欄の無い絵巻蔵の狐白・倒せる段のある孫市・狐白の陣の狐白）は、どれも消えたら Kieta
		for _, row in (Dankai.get("Iga4") :: Dankai.Teigi).kyoteki or {} do
			local saruAri = Kyoteki.saruByoOf(row, BYO) ~= nil
			expect(Kyoteki.owariOf(Kyoteki.taosenaiKa(row, {}), saruAri, true, true)).toBe("Kieta")
		end
	end
)

test(
	"表の検査: 段の ID の書き間違い・倒せず去らない行・台詞の過不足を拾う。今のステージの表は問題なし",
	function()
		expect(Kyoteki.kensa({ DAN, RYOHO, BYO_DAKE }, DAN_IDS)).toEqual({})
		expect(Kyoteki.kensa({}, DAN_IDS)).toEqual({})
		-- 段の ID が同じステージの段に無い（ずっと倒せないままになる）
		expect(Kyoteki.kensa({ { jonin = "Nise", taoseruDan = "Tokero", taoseru = TAOSERU } }, DAN_IDS)).toEqual({
			"Nise の taoseruDan Tokero は段の表に無い",
		})
		-- 段が無いのに秒で去らない（倒せず、去らない）
		local izuwaru: Dankai.Kyoteki = { jonin = "Nise", byoDeSaru = false }
		expect(Kyoteki.taosenaiKa(izuwaru, { Deru = true, Tokeru = true, Taosu = true })).toBe(true)
		expect(Kyoteki.saruByoOf(izuwaru, BYO)).toBe(nil)
		expect(Kyoteki.kensa({ izuwaru }, DAN_IDS)).toEqual({
			"Nise は倒せず、去らない（taoseruDan が無く byoDeSaru が false）",
		})
		-- 倒せるようになった時の台詞が無い・出ない台詞がある
		expect(Kyoteki.kensa({ { jonin = "Nise", taoseruDan = "Tokeru" } }, DAN_IDS)).toEqual({
			"Nise は taoseruDan があるのに taoseru の台詞が無い",
		})
		expect(Kyoteki.kensa({ { jonin = "Nise", taoseru = TAOSERU } }, DAN_IDS)).toEqual({
			"Nise は taoseruDan が無いのに taoseru の台詞がある",
		})
		-- 今のステージの表（伊賀3 の狐白でない者と、伊賀4 の狐白。#406）
		local mita = 0
		for stageId, teigi in Dankai.definitions do
			local danIds = {}
			for _, dan in teigi.dan do
				table.insert(danIds, dan.id)
			end
			local list = Dankai.kyotekiOf(stageId)
			expect(Kyoteki.kensa(list, danIds)).toEqual({})
			for _, each in list do
				mita += 1
				-- 台詞の並び（#369）の行は Serifu.luau の表にある
				for _, narabi in { each.deru or {}, each.saru or {}, each.taoseru or {} } :: { { any } } do
					for _, gyo in narabi do
						expect(Serifu.definitions[gyo.id] ~= nil).toBe(true)
					end
				end
			end
		end
		-- 伊賀3 の狐白でない者・伊賀4 の狐白の陣の狐白と、#415 の絵巻蔵の狐白・孫市
		expect(mita).toBe(4)
		-- 倒せるようになった時の汎用の一言（物語の行でない。待ちが重なったら早送りしてよい）
		expect(Serifu.textOf(TAOSERU_GYO.id)).toBe("奴の守りが解けた！ 今なら倒せるぞ！")
		expect(Serifu.isMonogatari(TAOSERU_GYO.id)).toBe(false)
	end
)

test(
	"伊賀3 の「狐白でない者」の行に、全身のオーラと現れの演出の種類がある。見た目の欄として渡すだけで、無敵とは結ばない（#331）",
	function()
		local list = Dankai.kyotekiOf("Iga3")
		local nise = list[1]
		expect({ nise.aura, nise.araware } :: { any }).toEqual({ "Kyoteki", "Kitsunebi" })
		expect(Kyoteki.mitameOf(nise)).toEqual({ aura = "Kyoteki", araware = "Kitsunebi" })
		expect(Kyoteki.mitameOfJonin(list, "KariKohakuJo")).toEqual({ aura = "Kyoteki", araware = "Kitsunebi" })
		-- 表に無い将と、欄を書いていない行は無し
		expect(Kyoteki.mitameOfJonin(list, "KariGanziJo")).toBe(nil)
		expect(Kyoteki.mitameOf(BYO_DAKE)).toBe(nil)
		expect(Kyoteki.mitameOf({ jonin = "Nise", aura = "Kyoteki" })).toEqual({ aura = "Kyoteki" })
		-- 種類は Aura 節の表にある
		expect(Aura.teigiOf(nise.aura) ~= nil).toBe(true)
		expect(Aura.arawareOf(nise.araware) ~= nil).toBe(true)
		-- 見た目の欄は、倒せるか・済んだ段・残りの秒を引数に取らない（戦場にいる間ずっと同じ。無敵が外れても出たまま）
		for _, sunda in { {}, { Tokeru = true } } :: { Kyoteki.Sunda } do
			local dan: Dankai.Kyoteki =
				{ jonin = "Nise", taoseruDan = "Tokeru", taoseru = TAOSERU, aura = "Kyoteki", araware = "Kitsunebi" }
			expect(Kyoteki.mutekiByoOf(dan, BYO, sunda) ~= nil).toBe(sunda.Tokeru == nil)
			expect(Kyoteki.mitameOf(dan)).toEqual({ aura = "Kyoteki", araware = "Kitsunebi" })
		end
		-- 書き間違いは検査が拾う
		expect(Kyoteki.kensa({ { jonin = "Nise", aura = "Kyotek" } }, DAN_IDS)).toEqual({
			"Nise の aura Kyotek は Aura 節の Shurui に無い",
		})
		expect(Kyoteki.kensa({ { jonin = "Nise", araware = "Kitsune" } }, DAN_IDS)).toEqual({
			"Nise の araware Kitsune は Aura 節の Araware に無い",
		})
	end
)

test(
	"伊賀4 の表に同じ行を書けば、同じ見た目と速さになる（#272。表に書くだけで、人物・ステージの分かれ道は無い）",
	function()
		-- 作り物の伊賀4 の行（段が済むまで倒せない形。#309）と、強さの組を書いた部隊
		local iga4: Dankai.Kyoteki = {
			jonin = "NiseIga4",
			ashidome = "MikataA",
			taoseruDan = "Tokeru",
			taoseru = TAOSERU,
			aura = "Kyoteki",
			araware = "Kitsunebi",
		}
		expect(Kyoteki.kensa({ iga4 }, DAN_IDS)).toEqual({})
		local mitame = Kyoteki.mitameOfJonin({ iga4 }, "NiseIga4") :: Kyoteki.Mitame
		-- オーラ: 行の種類から、伊賀3 と同じ定義・同じタグ
		local iga3 = Kyoteki.mitameOfJonin(Dankai.kyotekiOf("Iga3"), "KariKohakuJo") :: Kyoteki.Mitame
		expect(mitame).toEqual(iga3)
		expect(Aura.tagOf(mitame.aura)).toBe(Aura.tagOf(iga3.aura))
		expect(Aura.teigiOf(mitame.aura)).toEqual(Aura.teigiOf(iga3.aura))
		expect(Aura.arawareOf(mitame.araware)).toBe(Aura.arawareOf(iga3.araware))
		-- 速さ: 部隊の強さの組を書けば、人物によらず同じ倍率
		local moto = Stats.npcBaseOf(false, "NiseIga4")
		local hayai = Stats.npcBaseOf(false, "NiseIga4", "Kyoteki")
		expect(hayai.WalkSpeed).toBeNear(moto.WalkSpeed * 1.6, 1e-9)
		expect(hayai.AttackSpeed).toBeNear(moto.AttackSpeed * 1.4, 1e-9)
		expect(hayai).toEqual(Stats.npcBaseOf(false, "KariKohakuJo", "Kyoteki"))
		-- 変わり身の重みも、組で決まる（人物の ID を見ない）
		expect(KataOmomi.hyoOf("Kyoteki")).toEqual({ Kawashi = 2 })
	end
)

test(
	"強敵が現れた知らせは、今ある上忍の軍団の知らせの種類の 1 つ。「強敵 狐白 現る」と悪報の太鼓（#331。新しい HUD は足さない）",
	function()
		local notice: GundanNotice.Notice =
			{ kind = "Kyoteki", name = "狐白", gun = "Tekigun", yobihei = 0, id = "KariKohakuJo" }
		expect(table.find(GundanNotice.kinds, "Kyoteki") ~= nil).toBe(true)
		expect(GundanNotice.isNotice(notice)).toBe(true)
		expect(GundanNotice.titleOf(notice)).toBe("強敵 狐白 現る")
		-- 添える文は無い（見出しだけ）
		expect(GundanNotice.detailOf(notice)).toBe("")
		-- 敵軍の強敵は、プレイヤーにとって悪報（太鼓）。味方軍の強敵なら良報
		expect(HokokuOto.keiOfGundan("Kyoteki", "Tekigun", "Mikatagun")).toBe("Akuho")
		expect(HokokuOto.keiOfGundan("Kyoteki", "Mikatagun", "Mikatagun")).toBe("Ryoho")
		-- 知らせの並びでは今までの上忍の軍団の知らせと同じ扱い（危機の知らせの枠は自分の軍の退避のまま）
		expect(DaiEnshutsu.shiraseShuruiOfGundan("Kyoteki", "Tekigun", "Mikatagun")).toBe("Tsujo")
		-- 黙らせる人物・撃破の札を出した将の決まりは、退避の札だけに効く（強敵の知らせは止めない）
		expect(GundanNotice.damaruOf("Kyoteki", true)).toBe(false)
		expect(GundanNotice.gekihaZumiOf("Kyoteki", true)).toBe(false)
	end
)

test(
	"倒せない将が範囲の中にいても、拠点は制圧できる（#272 side 2）: 将がいると守備のいない減りが遅くなるだけで、止まらない",
	function()
		-- 敵軍の通常拠点。耐久を減らす道は 2 つ（Kyoten.luau）で、どちらも将の体力・無敵を見ない
		local kyoten = Kyoten.new("Hokora", false, "Tekigun")
		local hajime = kyoten.taikyu
		expect(hajime > 0).toBe(true)
		local settei = HojuTempo.defaultSettei()
		-- 範囲の中の倒せない将は、倒れていない拠点の軍の将として「守る者」に数わる（KyotenService の joninNakaOf。無敵は見ない）
		local mamoru = HojuTempo.mamoruOf(1, 0, false)
		expect(mamoru).toBe(1)

		-- 1: 将の率いる兵（守備の兵数に数わる）がいる間は、時間では減らない。兵が範囲の中で倒れるたびに減る（兵は無敵でない）
		expect({ HojuTempo.mushubiDamage(40, 1, mamoru, false, 1, settei) }).toEqual({ 0, false })
		expect(Kyoten.gekihaDamage(1) > 0).toBe(true)
		expect(Kyoten.damage(kyoten, Kyoten.gekihaDamage(40))).toBe(false)
		expect(kyoten.taikyu).toBe(hajime - Kyoten.gekihaDamage(40))

		-- 2: 兵が尽きて将だけになったら、攻める軍が範囲の中にいる間、時間で減る。将がいるので加速（C）は効かないが、0 にはならない
		local gensho, kasoku = HojuTempo.mushubiDamage(0, 1, mamoru, false, 1, settei)
		expect(kasoku).toBe(false)
		expect(gensho).toBe(Config.Kyoten.MushubiGensho)
		expect(gensho > 0).toBe(true)
		local byo = 0
		local seiatsu = false
		while not seiatsu and byo < 3600 do
			byo += 1
			seiatsu = Kyoten.damage(kyoten, gensho)
		end
		expect(seiatsu).toBe(true)
		expect(kyoten.gun).toBe("Mikatagun")
		-- 将だけになってからの秒（残りの耐久 ÷ 毎秒の減り）
		expect(byo).toBe(math.ceil((hajime - Kyoten.gekihaDamage(40)) / gensho))
	end
)

test(
	"静かに出る行（#406。表の shizukaniDeru）: true の行だけ、現れた時の士気の下げと「強敵 現る」を出さない。欄の無い行（伊賀3）は今のまま出す。無敵・見た目は欄で変わらない",
	function()
		local shizuka: Dankai.Kyoteki = {
			jonin = "Nise",
			taoseruDan = "Tokeru",
			taoseru = TAOSERU,
			aura = "Kyoteki",
			shizukaniDeru = true,
		}
		expect(Kyoteki.arawareWoShiraseruKa(shizuka)).toBe(false)
		-- 省いた行と false の行は出す
		expect(Kyoteki.arawareWoShiraseruKa(DAN)).toBe(true)
		expect(Kyoteki.arawareWoShiraseruKa(BYO_DAKE)).toBe(true)
		local dasu: Dankai.Kyoteki = { jonin = "Nise", taoseruDan = "Tokeru", taoseru = TAOSERU, shizukaniDeru = false }
		expect(Kyoteki.arawareWoShiraseruKa(dasu)).toBe(true)
		-- 欄は無敵・去り方・見た目・表の検査に効かない
		local onaji: Dankai.Kyoteki = { jonin = "Nise", taoseruDan = "Tokeru", taoseru = TAOSERU, aura = "Kyoteki" }
		local byo = Config.Kyoteki.Byo
		expect(Kyoteki.mutekiByoOf(shizuka, byo, {})).toBe(Kyoteki.mutekiByoOf(onaji, byo, {}))
		expect(Kyoteki.saruByoOf(shizuka, byo)).toBe(Kyoteki.saruByoOf(onaji, byo))
		expect(Kyoteki.mitameOf(shizuka)).toEqual(Kyoteki.mitameOf(onaji))
		expect(Kyoteki.kensa({ shizuka }, DAN_IDS)).toEqual({})
		-- 伊賀3 の「狐白でない者」は欄を書かず、今までどおり士気の下げと知らせを出す
		for _, teigi in Dankai.kyotekiOf("Iga3") do
			expect(teigi.shizukaniDeru).toBe(nil)
			expect(Kyoteki.arawareWoShiraseruKa(teigi)).toBe(true)
		end
	end
)
