--!strict
local Config = require("./Config")
local Dankai = require("./Dankai")
local Ketchaku = require("./Ketchaku")
local Kyoteki = require("./Kyoteki")
local Serifu = require("./Serifu")
local SerifuNarabi = require("./SerifuNarabi")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 伊賀3 の倒せない強敵の行（#369。表は 1 行だけ）
local function iga3Kyoteki(): Dankai.Kyoteki
	local list = Dankai.kyotekiOf("Iga3")
	expect(#list).toBe(1)
	return list[1]
end

-- 送った結果の見込みを、行ごとの { id, 秒, 判断, 理由 } に縮める
local function kekkaOf(okuri: { SerifuNarabi.Okuri }): { { any } }
	local result = {}
	for _, item in okuri do
		table.insert(result, { item.id, item.at, item.handan, item.riyu or "" })
	end
	return result
end

-- 話者がみな話せる（戦場の将で、倒れておらず、着いている）
local function minaHanaseru(_speaker: string, _at: number): SerifuNarabi.Yosu?
	return { gekiha = false, tochakuMachi = false }
end

test("行の秒は省くと 0。送る順は秒の小さい順で、同じ秒は表の順のまま", function()
	expect(SerifuNarabi.atOf({ speaker = "Atoza", hyojo = "Tsujo", id = "Iga3KyotekiDeru" })).toBe(0)
	expect(SerifuNarabi.atOf({ speaker = "Atoza", hyojo = "Tsujo", id = "Iga3KyotekiDeru", at = 6 })).toBe(6)
	local narabi: SerifuNarabi.Narabi = {
		{ speaker = "A", hyojo = "Tsujo", id = "B", at = 5 },
		{ speaker = "A", hyojo = "Tsujo", id = "A" },
		{ speaker = "A", hyojo = "Tsujo", id = "C", at = 5 },
		{ speaker = "A", hyojo = "Tsujo", id = "D", at = 0 },
	}
	local ids = {}
	for _, gyo in SerifuNarabi.junOf(narabi) do
		table.insert(ids, gyo.id)
	end
	expect(ids).toEqual({ "A", "D", "B", "C" })
	-- 元の表は変えない
	expect(narabi[1].id).toBe("B")
end)

test(
	"話せないのは、話者が戦場の将で撃破中か到着待ちの時だけ。決着の締めは撃破中でも話す（taoretemo）",
	function()
		-- 戦場の将でない話者（プレイヤーのキャラクター・戦場にいない人物）は話せる
		expect(SerifuNarabi.tobasuRiyuOf(nil)).toBe(nil)
		expect(SerifuNarabi.tobasuRiyuOf({ gekiha = false, tochakuMachi = false })).toBe(nil)
		expect(SerifuNarabi.tobasuRiyuOf({ gekiha = true, tochakuMachi = false })).toBe("Gekiha")
		expect(SerifuNarabi.tobasuRiyuOf({ gekiha = false, tochakuMachi = true })).toBe("TochakuMachi")
		expect(SerifuNarabi.tobasuRiyuOf({ gekiha = true, tochakuMachi = false }, true)).toBe(nil)
		expect(SerifuNarabi.tobasuRiyuOf({ gekiha = false, tochakuMachi = true }, true)).toBe("TochakuMachi")
		-- 起点のフェーズ・出撃でなくなったら、話者によらず残りを送らない
		expect({ SerifuNarabi.handanOf(nil, false) } :: { any }).toEqual({ "Yameru" })
		expect({ SerifuNarabi.handanOf({ gekiha = true, tochakuMachi = false }, true) } :: { any }).toEqual({
			"Tobasu",
			"Gekiha",
		})
		expect({ SerifuNarabi.handanOf(nil, true) } :: { any }).toEqual({ "Okuru" })
	end
)

test(
	"表の検査: 伊賀3 の強敵の並びの各行の ID は Serifu.luau にあり、秒は 0 以上で増えていく。書き間違いは拾う",
	function()
		local nise = iga3Kyoteki()
		for name, narabi in { deru = nise.deru, saru = nise.saru } :: { [string]: SerifuNarabi.Narabi? } do
			local list = narabi :: SerifuNarabi.Narabi
			expect(#list > 0).toBe(true)
			expect(SerifuNarabi.kensa(list, name)).toEqual({})
			local mae = 0
			for _, gyo in list do
				expect(Serifu.definitions[gyo.id] ~= nil).toBe(true)
				local at = SerifuNarabi.atOf(gyo)
				expect(at >= mae).toBe(true)
				mae = at
			end
		end
		expect(nise.taoseru).toBe(nil)
		-- どのステージの強敵の表も、並びを含めて問題なし（Kyoteki.kensa が並びの検査を呼ぶ）
		for stageId, teigi in Dankai.definitions do
			local danIds = {}
			for _, dan in teigi.dan do
				table.insert(danIds, dan.id)
			end
			expect(Kyoteki.kensa(Dankai.kyotekiOf(stageId), danIds)).toEqual({})
		end
		-- 書き間違い
		expect(SerifuNarabi.kensa({}, "Nise の deru")).toEqual({ "Nise の deru の台詞の並びに行が無い" })
		expect(SerifuNarabi.kensa({
			{ speaker = "Atoza", hyojo = "Tsujo", id = "Iga3KyotekiDeru", at = 6 },
			{ speaker = "Atoza", hyojo = "Tsujo", id = "Iga3KyotekiDeruKohaku", at = 3 },
			{ speaker = "Atoza", hyojo = "Tsujo", id = "NaiSerifu", at = 9 },
			{ speaker = "Atoza", hyojo = "Tsujo", id = "Iga3KyotekiSaruAtoza", at = -1 },
			{ speaker = "Ato za", hyojo = "Warau" :: any, id = "Iga3KyotekiSaruHayate", at = 10 },
		}, "Nise の saru")).toEqual({
			"Nise の saru の 2 行目の秒 3 が前の行の 6 より小さい",
			"Nise の saru の 3 行目の台詞 NaiSerifu は Serifu.luau の表に無い",
			"Nise の saru の 4 行目の秒 -1 は 0 以上の数でない",
			"Nise の saru の 5 行目の話者 Ato za が正しくない",
			"Nise の saru の 5 行目の表情 Warau は無い",
		})
		-- 強敵の表の検査からも、行の頭に将と欄の名前を付けて拾う
		expect(Kyoteki.kensa({
			{ jonin = "Nise", deru = { { speaker = "Atoza", hyojo = "Ikari", id = "Iga3KyotekiSaru" } } },
		}, {})).toEqual({ "Nise の deru の 1 行目の台詞 Iga3KyotekiSaru は Serifu.luau の表に無い" })
		-- 前の去る時の行（Iga3KyotekiSaru）は消した（先へ進む役はハヤテの行）
		expect(Serifu.definitions.Iga3KyotekiSaru).toBe(nil)
	end
)

test(
	"伊賀3 の強敵が出た時は狐白 → アトザ、去る時は狐白 → アトザ → ハヤテ（秒は表のまま）",
	function()
		local nise = iga3Kyoteki()
		local deru = nise.deru :: SerifuNarabi.Narabi
		local saru = nise.saru :: SerifuNarabi.Narabi
		expect(kekkaOf(SerifuNarabi.okuriOf(deru, minaHanaseru))).toEqual({
			{ "Iga3KyotekiDeruKohaku", 0, "Okuru", "" },
			{ "Iga3KyotekiDeru", 6, "Okuru", "" },
		})
		expect(kekkaOf(SerifuNarabi.okuriOf(saru, minaHanaseru))).toEqual({
			{ "Iga3KyotekiSaruKohaku", 0, "Okuru", "" },
			{ "Iga3KyotekiSaruAtoza", 7, "Okuru", "" },
			{ "Iga3KyotekiSaruHayate", 13, "Okuru", "" },
		})
		-- 話者と表情（狐白は強敵の将その人。顔は狐白の顔を引く）
		local hanashite = {}
		for _, gyo in saru do
			table.insert(hanashite, `{gyo.speaker}:{gyo.hyojo}`)
		end
		expect(hanashite).toEqual({ "KariKohakuJo:Tsujo", "Atoza:Odoroki", "Hayate:Ikari" })
		expect(deru[1].speaker).toBe(nise.jonin)
		expect(saru[1].speaker).toBe(nise.jonin)
		-- 去る時の本人の行は秒 0（送り手は秒 0 の行を呼び出しの中で送るので、幻として消す前に届く）
		expect(SerifuNarabi.atOf(saru[1])).toBe(0)
		-- 物語の行（待ちが重なっても短くしない）
		for _, gyo in { deru[1], deru[2], saru[1], saru[2], saru[3] } do
			expect(Serifu.isMonogatari(gyo.id)).toBe(true)
		end
	end
)

test(
	"話者が撃破中か到着待ちの行だけ飛ばし、ほかの行の秒は変えない。話者の様子は送る時のもの（人物 ID では分けない）",
	function()
		local saru = iga3Kyoteki().saru :: SerifuNarabi.Narabi
		-- アトザが退避中（撃破中）: 狐白 → ハヤテ の 2 行。ハヤテの秒は 13 のまま（詰めない）
		local atozaTaihi = function(speaker: string, _at: number): SerifuNarabi.Yosu?
			return { gekiha = speaker == "Atoza", tochakuMachi = false }
		end
		expect(kekkaOf(SerifuNarabi.okuriOf(saru, atozaTaihi))).toEqual({
			{ "Iga3KyotekiSaruKohaku", 0, "Okuru", "" },
			{ "Iga3KyotekiSaruAtoza", 7, "Tobasu", "Gekiha" },
			{ "Iga3KyotekiSaruHayate", 13, "Okuru", "" },
		})
		-- まだ着いていない話者も飛ばす
		local atozaMachi = function(speaker: string, _at: number): SerifuNarabi.Yosu?
			return { gekiha = false, tochakuMachi = speaker == "Atoza" }
		end
		expect(kekkaOf(SerifuNarabi.okuriOf(saru, atozaMachi))).toEqual({
			{ "Iga3KyotekiSaruKohaku", 0, "Okuru", "" },
			{ "Iga3KyotekiSaruAtoza", 7, "Tobasu", "TochakuMachi" },
			{ "Iga3KyotekiSaruHayate", 13, "Okuru", "" },
		})
		-- 送る時の様子で決める: 出た時のアトザの行（6 秒）の前に、アトザが 3 秒で倒れた
		local deru = iga3Kyoteki().deru :: SerifuNarabi.Narabi
		local tochuDeTaoreru = function(speaker: string, at: number): SerifuNarabi.Yosu?
			return { gekiha = speaker == "Atoza" and at >= 3, tochakuMachi = false }
		end
		expect(kekkaOf(SerifuNarabi.okuriOf(deru, tochuDeTaoreru))).toEqual({
			{ "Iga3KyotekiDeruKohaku", 0, "Okuru", "" },
			{ "Iga3KyotekiDeru", 6, "Tobasu", "Gekiha" },
		})
		-- 狐白が先に倒れていれば（窓口で体力 0 にした時など）、狐白の行も同じ決まりで飛ぶ（強敵だけの分かれ道は無い）
		local kohakuTaoreta = function(speaker: string, _at: number): SerifuNarabi.Yosu?
			return { gekiha = speaker == "KariKohakuJo", tochakuMachi = false }
		end
		expect(kekkaOf(SerifuNarabi.okuriOf(saru, kohakuTaoreta))).toEqual({
			{ "Iga3KyotekiSaruKohaku", 0, "Tobasu", "Gekiha" },
			{ "Iga3KyotekiSaruAtoza", 7, "Okuru", "" },
			{ "Iga3KyotekiSaruHayate", 13, "Okuru", "" },
		})
		-- 戦場の将でない話者（nil）は、いつでも話せる
		local senjoNi = function(_speaker: string, _at: number): SerifuNarabi.Yosu?
			return nil
		end
		for _, item in SerifuNarabi.okuriOf(saru, senjoNi) do
			expect(item.handan).toBe("Okuru")
		end
	end
)

test("決着したら（起点のフェーズを抜けたら）残りの行は送らない", function()
	local saru = iga3Kyoteki().saru :: SerifuNarabi.Narabi
	-- 10 秒で決着した: ハヤテの行（13 秒）は送らない
	local made10 = function(at: number): boolean
		return at < 10
	end
	expect(kekkaOf(SerifuNarabi.okuriOf(saru, minaHanaseru, made10))).toEqual({
		{ "Iga3KyotekiSaruKohaku", 0, "Okuru", "" },
		{ "Iga3KyotekiSaruAtoza", 7, "Okuru", "" },
		{ "Iga3KyotekiSaruHayate", 13, "Yameru", "" },
	})
	-- 一度やめたら、後でフェーズが戻ったように見えても送らない
	local tochuDake = function(at: number): boolean
		return at ~= 7
	end
	expect(kekkaOf(SerifuNarabi.okuriOf(saru, minaHanaseru, tochuDake))).toEqual({
		{ "Iga3KyotekiSaruKohaku", 0, "Okuru", "" },
		{ "Iga3KyotekiSaruAtoza", 7, "Yameru", "" },
		{ "Iga3KyotekiSaruHayate", 13, "Yameru", "" },
	})
end)

test(
	"決着の締めと続ける行も同じ並びで送る。倒れた首領も話し（taoretemo）、まだ着いていない話者だけ飛ばす（#237 のまま）",
	function()
		local plan = Ketchaku.planOf(Stages.get("Iga3") :: Stages.Stage, true, "TekigunShuryoGekiha")
		local narabi = Ketchaku.narabiOf(plan)
		expect(SerifuNarabi.kensa(narabi, "Iga3 の締め")).toEqual({})
		local ids = {}
		for _, gyo in narabi do
			table.insert(ids, `{gyo.speaker}:{gyo.id}`)
		end
		expect(ids).toEqual({
			"KariGanziJo:Iga3GanziTaoreru",
			"KariRei:Iga3Shori1",
			"KariGanziJo:Iga3Shori2",
			"Atoza:Iga3Shori3",
		})
		-- 秒は計画のまま（締め台詞は SerifuDelay、続ける行は tsuzuki の at）
		local tsuzuki = plan.tsuzuki :: { Ketchaku.Tsuzuki }
		expect(SerifuNarabi.atOf(narabi[1])).toBe(Config.Ketchaku.SerifuDelay)
		for i, gyo in tsuzuki do
			expect(SerifuNarabi.atOf(narabi[i + 1])).toBe(gyo.at)
		end
		-- 岩爺は倒れて（撃破中）いても話す
		local ganziTaoreta = function(speaker: string, _at: number): SerifuNarabi.Yosu?
			return { gekiha = speaker == "KariGanziJo", tochakuMachi = false }
		end
		for _, item in SerifuNarabi.okuriOf(narabi, ganziTaoreta, nil, true) do
			expect(item.handan).toBe("Okuru")
		end
		-- まだ着いていない話者の行は飛ばす（ほかの秒は変えない）
		local reiMachi = function(speaker: string, _at: number): SerifuNarabi.Yosu?
			return { gekiha = speaker == "KariGanziJo", tochakuMachi = speaker == "KariRei" }
		end
		local okuri = SerifuNarabi.okuriOf(narabi, reiMachi, nil, true)
		expect({ okuri[2].handan, okuri[2].riyu } :: { any }).toEqual({ "Tobasu", "TochakuMachi" })
		expect({ okuri[1].handan, okuri[3].handan, okuri[4].handan }).toEqual({ "Okuru", "Okuru", "Okuru" })
		expect(okuri[3].at).toBe(tsuzuki[2].at)
		-- 締め台詞の無い計画は空の並び
		expect(Ketchaku.narabiOf({
			victory = false,
			reason = "MikatagunHonjinKanraku",
			title = "",
			serifuSeconds = 1,
			yoinSeconds = 1,
		})).toEqual({})
	end
)
