--!strict
local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local OiteMugen = require("./OiteMugen")
local PartySize = require("./PartySize")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整しても変わらないよう、判断のテストでは決まった値を使う
local SETTEI: OiteMugen.Settei = {
	Kankaku = 60,
	MumeiMax = 2,
	Heisu = { Iga2Shin = { TekiSakuya = 80, TekiKohaku = 80 } },
	AkiMachi = 5,
	OiKankaku = 2,
	OiNaoshi = 8,
	MonMae = 16,
	TankiOu = true,
	TankiKireMachi = 4,
}

local TEIGI = OiteMugen.teigiOf("Iga2Shin") :: Dankai.OiteMugen
local HYO = OiteMugen.wakuOf("Iga2Shin") :: OiteMugen.WakuHyo

-- 襲来の段が済んだ直後の様子。名の無い上忍の枠はまだ出していない。咲耶と狐白（最初の出会い）は倒れて、兵も尽きている
local function jokyoOf(kae: { [string]: any }?): OiteMugen.Jokyo
	local jokyo: OiteMugen.Jokyo = {
		sentoChu = true,
		kyotenAri = true,
		kirikae = false,
		waku = { TekiMugen1 = "Machi", TekiMugen2 = "Machi", TekiSakuya = "Aki", TekiKohaku = "Aki" },
		ikiteru = {},
	}
	for key, value in kae or {} do
		(jokyo :: any)[key] = value
	end
	return jokyo
end

-- 始まった記録（次の判断まで 60 秒）
local function hajimatta(): OiteMugen.State
	local state = OiteMugen.new()
	OiteMugen.hajimeru(state, SETTEI)
	return state
end

-- 今すぐ判断して、出す枠の部隊 ID か、見送った理由などを 1 つの文字列で返す。出したら数える
local function handan(state: OiteMugen.State, jokyo: OiteMugen.Jokyo, teigi: Dankai.OiteMugen?): string
	local kekka = OiteMugen.imasugu(teigi or TEIGI, HYO, state, jokyo, SETTEI)
	if not kekka then
		return "nil"
	end
	local dasu = kekka.dasu
	if dasu then
		OiteMugen.dashita(HYO, state, dasu)
		return dasu.butai
	elseif kekka.katazuke then
		return `Katazuke:{kekka.katazuke.butai}`
	elseif kekka.matsu then
		return `Matsu:{kekka.matsu.butai}`
	end
	return `Miokuri:{tostring(kekka.miokuri)}`
end

test(
	"表と数値に誤りが無い。伊賀2 は、襲来の段の後に八の砦から、岩爺の撃破までは名の無い上忍、後は咲耶と狐白（#212 の本人の依頼 2026-11-29）",
	function()
		expect(OiteMugen.check()).toEqual({})
		expect(OiteMugen.check(SETTEI)).toEqual({})
		expect(TEIGI.kyoten).toBe("Toride8")
		expect(TEIGI.hajime).toBe("Shurai")
		expect(TEIGI.kirikae).toBe("KariGanzi")
		expect(TEIGI.mumei).toEqual({ "TekiMugen1", "TekiMugen2" })
		expect(TEIGI.namae).toEqual({ "TekiSakuya", "TekiKohaku" })
		-- 既定は、八の砦が敵軍の拠点である間だけ出す
		expect(TEIGI.dareNoKyotenDemo).toBe(nil)
		-- 表（Dankai.luau の oiteMugen）を持つステージをたどる。持つステージだけ表と枠の並びが引け、どのステージでも、枠は表の
		-- 順に並び、名の無い枠は同時に出る数の上限に足り、どの枠にも兵数がある。持たないステージは引けない
		local motsu = 0
		for stageId in Stages.definitions do
			local dankai = Dankai.get(stageId)
			local aru = dankai ~= nil and dankai.oiteMugen ~= nil
			local teigi, hyo = OiteMugen.teigiOf(stageId), OiteMugen.wakuOf(stageId)
			expect(teigi ~= nil).toBe(aru)
			expect(hyo ~= nil).toBe(aru)
			if not teigi or not hyo then
				continue
			end
			motsu += 1
			expect(#teigi.mumei >= Config.OiteMugen.MumeiMax).toBe(true)
			for _, kumi in { { teigi.mumei, hyo.mumei, false }, { teigi.namae, hyo.namae, true } } :: { any } do
				local ids = {}
				for _, waku in kumi[2] :: { OiteMugen.Waku } do
					table.insert(ids, waku.butai)
					expect(waku.namae).toBe(kumi[3])
					expect((OiteMugen.heisuOf(stageId, waku, nil) :: number) > 0).toBe(true)
				end
				expect(ids).toEqual(kumi[1])
			end
		end
		-- 伊賀2 の新しい配置は表を持つ（上の TEIGI）
		expect(motsu >= 1).toBe(true)
		expect(OiteMugen.teigiOf("Iga2Shin")).toBe(TEIGI)
		expect(OiteMugen.teigiOf(nil)).toBe(nil)
		expect(OiteMugen.wakuOf("Nowhere")).toBe(nil)
		-- 本人「1分間に1回」。名の無い上忍の枠の数は、同時に出る数の上限と同じ
		expect(Config.OiteMugen.Kankaku).toBe(60)
		expect(Config.OiteMugen.MumeiMax).toBe(2)
		expect(#TEIGI.mumei).toBe(Config.OiteMugen.MumeiMax)
		expect(Config.OiteMugen.AkiMachi < Config.OiteMugen.Kankaku).toBe(true)
		-- 出し直しは、倒れた将の体と、外した部隊の下忍の個体が消えた後（同じ将・同じ部隊 ID を使い直す）
		expect(Config.OiteMugen.AkiMachi > Config.Jittaikaken.CorpseLifetime).toBe(true)
		expect(Config.OiteMugen.AkiMachi > Config.GeninKotai.Interval).toBe(true)
		expect(Config.OiteMugen.OiKankaku).toBe(Config.Hoshin.Interval)
		expect(Config.OiteMugen.MonMae).toBe(Config.Tsuiju.Shinro.MonMae)
		-- 兵を失って単騎になった追手の将も追わせる（追わせないと、離れた将が枠を空けずに次の出撃が止まる）
		expect(Config.OiteMugen.TankiOu).toBe(true)
		-- 道を切られた単騎の追手は、追う先の見直しの 2 回ぶん切られたままなら退く（#334。1 回だけの食い違いでは退かせない）
		expect(Config.OiteMugen.TankiKireMachi).toBe(Config.OiteMugen.OiKankaku * 2)
		expect(Config.OiteMugen.TankiKireMachi < Config.OiteMugen.Kankaku).toBe(true)
		local fu = table.clone(SETTEI)
		fu.TankiKireMachi = -1
		expect(#OiteMugen.check(fu) > 0).toBe(true)
		-- 始まりの段は、最初の追手 3 隊（一の砦）が出る段。その効果は変えていない
		local shurai = Dankai.danOf("Iga2Shin", "Shurai") :: Dankai.Dan
		local shutsugen: { string } = {}
		for _, koka in shurai.koka or {} do
			if koka.shurui == "Shutsugen" then
				shutsugen = koka.butai or {}
			end
		end
		expect(shutsugen).toEqual({ "TekiOite1", "TekiOite2", "TekiOite3" })
	end
)

test(
	"枠は配置の上忍の率いる部隊。名の無い上忍は追手と同じ体・兵数、咲耶と狐白は最初の出会いの 2 人をそのまま出し直す（同じ体・型）",
	function()
		expect(HYO.mumei).toEqual({
			{ butai = "TekiMugen1", jonin = "KariMugen1", honnin = "KariMugen1", gun = "Tekigun", namae = false },
			{ butai = "TekiMugen2", jonin = "KariMugen2", honnin = "KariMugen2", gun = "Tekigun", namae = false },
		})
		expect(HYO.namae).toEqual({
			{ butai = "TekiSakuya", jonin = "KariSakuya", honnin = "KariSakuya", gun = "Tekigun", namae = true },
			{ butai = "TekiKohaku", jonin = "KariKohaku", honnin = "KariKohaku", gun = "Tekigun", namae = true },
		})
		-- 七の砦の 2 度目の出会いは、同じ人物として数える
		expect(Characters.honninOf("KariSakuyaAto")).toBe(HYO.namae[1].honnin)
		expect(Characters.honninOf("KariKohakuAto")).toBe(HYO.namae[2].honnin)
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local stage = Stages.get("Iga2Shin") :: Stages.Stage
		for _, butai in haichi.butai do
			if butai.id == "TekiMugen1" or butai.id == "TekiMugen2" then
				-- 名の無い上忍の枠は八の砦で待つ部隊で、今の追手（TekiOite1〜3）と同じ攻略の部隊
				expect(butai.machi).toBe(true)
				expect(butai.kyoten).toBe("Toride8")
				expect(butai.hoshin).toBe("Koryaku")
				expect(butai.gun).toBe("Tekigun")
				local jonin = butai.jonin :: string
				expect(table.find(stage.npcs, jonin) ~= nil).toBe(true)
				-- 下忍の体のまま（体の型紙を着せない）で、黙らせない
				expect(Stages.karadaOf("Iga2Shin")[jonin]).toBe(nil)
				expect(Stages.mugonKa("Iga2Shin", jonin)).toBe(false)
				expect((Config.Kata.Kojin :: any)[jonin]).toBe(nil)
				local character = Characters.get(jonin) :: Characters.Character
				expect(character.clan).toBe((Characters.get("KariOite1") :: Characters.Character).clan)
				expect(character.kari).toBe(true)
			end
		end
		-- 咲耶と狐白の枠は、本番の体と人物の型を持つ最初の出会いの ID
		expect(Stages.karadaOf("Iga2Shin").KariSakuya).toBe("Sakuya")
		expect(Stages.karadaOf("Iga2Shin").KariKohaku).toBe("Kohaku")
		expect((Config.Kata.Kojin :: any).KariSakuya ~= nil).toBe(true)
		expect((Config.Kata.Kojin :: any).KariKohaku ~= nil).toBe(true)
	end
)

test(
	"兵数は、名の無い上忍が今の追手と同じ 100、咲耶と狐白が七の砦の 2 度目と同じ 80（最初の出会いの 120 ではない）。出撃人数の倍率も同じ",
	function()
		for _, partySize in { 1, 2, 3, 4 } do
			for _, waku in HYO.mumei do
				expect(OiteMugen.heisuOf("Iga2Shin", waku, partySize)).toBe(
					Haichi.heisuOf("Iga2Shin", "TekiOite1", partySize)
				)
			end
			expect(OiteMugen.heisuOf("Iga2Shin", HYO.namae[1], partySize)).toBe(
				Haichi.heisuOf("Iga2Shin", "TekiSakuyaAto", partySize)
			)
			expect(OiteMugen.heisuOf("Iga2Shin", HYO.namae[2], partySize)).toBe(
				Haichi.heisuOf("Iga2Shin", "TekiKohakuAto", partySize)
			)
		end
		expect(OiteMugen.heisuOf("Iga2Shin", HYO.mumei[1], nil)).toBe(100)
		expect(OiteMugen.heisuOf("Iga2Shin", HYO.namae[1], nil)).toBe(80)
		expect(OiteMugen.heisuOf("Iga2Shin", HYO.namae[2], nil)).toBe(80)
		expect(Haichi.heisuOf("Iga2Shin", "TekiSakuya")).toBe(120)
		-- 表に無いステージ・表に無い枠は配置の兵数
		local nashi = table.clone(SETTEI)
		nashi.Heisu = {}
		expect(OiteMugen.heisuOf("Iga2Shin", HYO.namae[1], nil, nashi)).toBe(120)
		nashi.Heisu = { Iga2Shin = { TekiKohaku = 80 } }
		expect(OiteMugen.heisuOf("Iga2Shin", HYO.namae[1], nil, nashi)).toBe(120)
		expect(OiteMugen.heisuOf("Iga2Shin", HYO.namae[2], nil, nashi)).toBe(80)
		-- 今の表（Config.luau の OiteMugen 節の Heisu）は、ステージ ID が先
		expect(Config.OiteMugen.Heisu.Iga2Shin).toEqual({ TekiSakuya = 80, TekiKohaku = 80 })
	end
)

test(
	"兵数の表はステージ ID が先で、別のステージの同じ部隊 ID に別の数を置ける。ほかのステージに書いた数は引かない（#159）",
	function()
		-- 仮のステージ ID と仮の設定（本物の表にステージを足さない）。仮のステージは倍率の表（Butai 節の HeisuBairitsu）に無いので 1 倍
		local KARI = "OiteMugenKariStage"
		expect(Stages.get(KARI)).toBe(nil)
		expect(Haichi.get(KARI)).toBe(nil)
		local sakuya = HYO.namae[1]
		expect(sakuya.butai).toBe("TekiSakuya")
		local futatsu = table.clone(SETTEI)
		futatsu.Heisu = { Iga2Shin = { TekiSakuya = 80 }, [KARI] = { TekiSakuya = 55 } }
		expect(OiteMugen.heisuOf("Iga2Shin", sakuya, nil, futatsu)).toBe(80)
		expect(OiteMugen.heisuOf(KARI, sakuya, nil, futatsu)).toBe(55)
		-- 出撃人数の倍率は、どのステージの数にも同じく掛かる
		for _, partySize in { 1, 2, 3, 4 } do
			local a = OiteMugen.heisuOf("Iga2Shin", sakuya, partySize, futatsu) :: number
			local b = OiteMugen.heisuOf(KARI, sakuya, partySize, futatsu) :: number
			expect(a).toBe(Haichi.shokiHeiryokuOf("Iga2Shin", "Tekigun", 80, PartySize.joninHeisuOf(partySize)))
			expect(b).toBe(Haichi.shokiHeiryokuOf(KARI, "Tekigun", 55, PartySize.joninHeisuOf(partySize)))
			expect(a > b).toBe(true)
		end
		-- 別のステージにだけ書いた数は、伊賀2 には効かない（配置の最初の出会いの 120 のまま）。逆も同じ（仮のステージは配置に
		-- 無いので、兵数が無い）
		local hokaDake = table.clone(SETTEI)
		hokaDake.Heisu = { [KARI] = { TekiSakuya = 55 } }
		expect(OiteMugen.heisuOf("Iga2Shin", sakuya, nil, hokaDake)).toBe(120)
		expect(OiteMugen.heisuOf(KARI, sakuya, nil, SETTEI)).toBe(nil)
		-- 検査は、無限の追手の表を持たないステージの兵数を見つける（仮のステージも、表を持たない本物のステージも）
		expect(OiteMugen.check(futatsu)).toEqual({
			`OiteMugen 節の Heisu のステージ {KARI} は、無限の追手の表（Dankai.luau の oiteMugen）を持たない`,
		})
		local iga1 = table.clone(SETTEI)
		iga1.Heisu = { Iga2Shin = { TekiSakuya = 80, TekiKohaku = 80 }, Iga1 = { TekiSakuya = 80 } }
		expect(OiteMugen.teigiOf("Iga1")).toBe(nil)
		expect(#OiteMugen.check(iga1)).toBe(1)
	end
)

test(
	"始まりの段が済むまでは数えず、済んでから 60 秒ごとに 1 回だけ判断する。出しても見送っても次は 60 秒後",
	function()
		local state = OiteMugen.new()
		local jokyo = jokyoOf()
		-- 始まる前は、何秒たっても判断しない
		expect(OiteMugen.susumu(TEIGI, HYO, state, 600, jokyo, SETTEI)).toBe(nil)
		expect(state.hajimatta).toBe(false)
		OiteMugen.hajimeru(state, SETTEI)
		expect(state.hajimatta).toBe(true)
		expect(state.nokori).toBe(60)
		-- 最初の判断は 60 秒後（始まりの段の効果で出る追手 3 隊が最初の 1 回）
		expect(OiteMugen.susumu(TEIGI, HYO, state, 30, jokyo, SETTEI)).toBe(nil)
		expect(OiteMugen.susumu(TEIGI, HYO, state, 29.5, jokyo, SETTEI)).toBe(nil)
		expect(state.nokori).toBeNear(0.5)
		local kekka = OiteMugen.susumu(TEIGI, HYO, state, 0.5, jokyo, SETTEI) :: OiteMugen.Handan
		expect((kekka.dasu :: OiteMugen.Waku).butai).toBe("TekiMugen1")
		expect(state.nokori).toBe(60)
		OiteMugen.dashita(HYO, state, kekka.dasu :: OiteMugen.Waku)
		expect(state.kaisu).toBe(1)
		expect(state.saigo).toBe("TekiMugen1")
		-- もう 1 度始めても、数え直さない
		OiteMugen.hajimeru(state, SETTEI)
		expect(state.nokori).toBe(60)
		-- 次の 60 秒の間は判断しない
		for _ = 1, 59 do
			expect(OiteMugen.susumu(TEIGI, HYO, state, 1, jokyo, SETTEI)).toBe(nil)
		end
		-- 見送った回も、次は 60 秒後
		local jogen = jokyoOf({ waku = { TekiMugen1 = "Deteiru", TekiMugen2 = "Deteiru" } })
		local miokuri = OiteMugen.susumu(TEIGI, HYO, state, 1, jogen, SETTEI) :: OiteMugen.Handan
		expect(miokuri.dasu).toBe(nil)
		expect(miokuri.miokuri).toBe("Jogen")
		expect(state.nokori).toBe(60)
		expect(state.miokuri).toBe("Jogen")
		expect(state.miokuriKaisu).toBe(1)
		expect(state.kaisu).toBe(1)
		-- 10 分で 10 回の判断（1 コマずつ進めても、間隔が縮まない）
		local kai = 0
		local nagai = hajimatta()
		for _ = 1, 600 * 30 do
			if OiteMugen.susumu(TEIGI, HYO, nagai, 1 / 30, jogen, SETTEI) then
				kai += 1
			end
		end
		expect(kai >= 9 and kai <= 10).toBe(true)
	end
)

test(
	"岩爺を倒すまでは名の無い上忍。並びの順に空いた枠を使い、倒された枠は出し直し、同時に 2 人までで、届いていればその回は出さない",
	function()
		local state = hajimatta()
		expect(handan(state, jokyoOf())).toBe("TekiMugen1")
		-- 1 人出ている: もう 1 つの枠
		expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Deteiru", TekiMugen2 = "Machi" } }))).toBe("TekiMugen2")
		-- 2 人出ている: 上限なので見送る（咲耶と狐白の枠が空いていても、岩爺の前は出さない）
		expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Deteiru", TekiMugen2 = "Deteiru" } }))).toBe(
			"Miokuri:Jogen"
		)
		expect(state.kaisu).toBe(2)
		-- 1 人倒された（残りの兵は敗走して、枠が空いた）: 同じ枠を出し直す
		expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Aki", TekiMugen2 = "Deteiru" } }))).toBe("TekiMugen1")
		expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Deteiru", TekiMugen2 = "Aki" } }))).toBe("TekiMugen2")
		-- 2 人とも倒された: 先頭から
		expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Aki", TekiMugen2 = "Aki" } }))).toBe("TekiMugen1")
		expect(state.kaisu).toBe(5)
		-- 何度でも出る（無限）
		for _ = 1, 50 do
			expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Aki", TekiMugen2 = "Deteiru" } }))).toBe("TekiMugen1")
		end
		expect(state.kaisu).toBe(55)
		-- 上限を 1 にすれば、1 人出ているだけで見送る
		local hitori = table.clone(SETTEI)
		hitori.MumeiMax = 1
		local kekka = OiteMugen.erabu(
			TEIGI,
			HYO,
			state,
			jokyoOf({ waku = { TekiMugen1 = "Deteiru", TekiMugen2 = "Machi" } }),
			hitori
		)
		expect(kekka.miokuri).toBe("Jogen")
		expect(kekka.dasu).toBe(nil)
		-- 倒されたばかりの枠（部隊を外したばかり）より、今すぐ出せる枠を先に選ぶ
		expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Katazuke", TekiMugen2 = "Aki" } }))).toBe("TekiMugen2")
		-- 出せる枠が無く、外したばかりの枠だけなら、待ち（5 秒）の後にもう 1 度判断する
		expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Katazuke", TekiMugen2 = "Deteiru" } }))).toBe(
			"Matsu:TekiMugen1"
		)
		expect(state.nokori).toBe(5)
		-- 様子の分からない枠は選ばない
		expect(handan(state, jokyoOf({ waku = {} }))).toBe("Miokuri:WakuNashi")
	end
)

test(
	"岩爺を倒した後は咲耶と狐白を交互に。片方が出ていればもう片方、2 人とも出ていればその回は出さない（重複出撃なし）",
	function()
		local state = hajimatta()
		local function ato(waku: { [string]: OiteMugen.WakuJotai }, ikiteru: { [string]: boolean }?): OiteMugen.Jokyo
			waku.TekiMugen1 = waku.TekiMugen1 or "Aki"
			waku.TekiMugen2 = waku.TekiMugen2 or "Aki"
			return jokyoOf({ kirikae = true, waku = waku, ikiteru = ikiteru or {} })
		end
		-- 最初は咲耶（名の無い枠が空いていても、もう名の無い上忍は出さない）
		expect(handan(state, ato({ TekiSakuya = "Aki", TekiKohaku = "Aki" }))).toBe("TekiSakuya")
		expect(state.junban).toBe(2)
		-- 次は狐白（咲耶が出ている）
		expect(handan(state, ato({ TekiSakuya = "Deteiru", TekiKohaku = "Aki" }, { KariSakuya = true }))).toBe(
			"TekiKohaku"
		)
		expect(state.junban).toBe(1)
		-- 2 人とも出ている: 見送る
		expect(
			handan(
				state,
				ato({ TekiSakuya = "Deteiru", TekiKohaku = "Deteiru" }, { KariSakuya = true, KariKohaku = true })
			)
		).toBe("Miokuri:Deteiru")
		expect(state.miokuri).toBe("Deteiru")
		expect(state.kaisu).toBe(2)
		-- 2 人とも倒された: 交互の続きで咲耶、次は狐白、また咲耶
		expect(handan(state, ato({ TekiSakuya = "Aki", TekiKohaku = "Aki" }))).toBe("TekiSakuya")
		expect(state.miokuri).toBe(nil)
		expect(handan(state, ato({ TekiSakuya = "Aki", TekiKohaku = "Aki" }))).toBe("TekiKohaku")
		expect(handan(state, ato({ TekiSakuya = "Aki", TekiKohaku = "Aki" }))).toBe("TekiSakuya")
		-- 狐白の番でも、狐白が出ていれば咲耶（同じ人物を続けて出してよい。戦場に 2 人はいない）
		expect(state.junban).toBe(2)
		expect(handan(state, ato({ TekiSakuya = "Aki", TekiKohaku = "Deteiru" }, { KariKohaku = true }))).toBe(
			"TekiSakuya"
		)
		-- 名の無い上忍がまだ 2 人出ていても、咲耶と狐白は出る（上限は名の無い上忍の数）
		expect(
			handan(
				state,
				ato({ TekiMugen1 = "Deteiru", TekiMugen2 = "Deteiru", TekiSakuya = "Aki", TekiKohaku = "Aki" }, {
					KariMugen1 = true,
					KariMugen2 = true,
				})
			)
		).toBe("TekiKohaku")
	end
)

test(
	"七の砦の 2 度目の咲耶・狐白も同じ人物として数える。まだ出ていない・倒された後は妨げず、生きて出ている間だけ出さない",
	function()
		local function ato(ikiteru: { [string]: boolean }): OiteMugen.Jokyo
			return jokyoOf({
				kirikae = true,
				waku = { TekiMugen1 = "Aki", TekiMugen2 = "Aki", TekiSakuya = "Aki", TekiKohaku = "Aki" },
				ikiteru = ikiteru,
			})
		end
		-- 生きて出ている上忍の集合は、同じ人物かを見分ける ID で渡す（OiteMugenService が Characters.honninOf で引く）
		local nanaban = { [Characters.honninOf("KariSakuyaAto")] = true, [Characters.honninOf("KariKohakuAto")] = true }
		expect(nanaban).toEqual({ KariSakuya = true, KariKohaku = true })
		-- 七の砦の 2 人がまだ出ていない（七の砦へ入る前）: 妨げない
		local state = hajimatta()
		expect(handan(state, ato({}))).toBe("TekiSakuya")
		-- 七の砦の咲耶だけが生きて出ている: 咲耶の番でも狐白を出す
		state = hajimatta()
		expect(handan(state, ato({ KariSakuya = true }))).toBe("TekiKohaku")
		expect(handan(state, ato({ KariSakuya = true }))).toBe("TekiKohaku")
		-- 七の砦の 2 人とも生きて出ている: 枠が空いていても出さない
		state = hajimatta()
		expect(handan(state, ato(nanaban))).toBe("Miokuri:Deteiru")
		expect(state.kaisu).toBe(0)
		-- 七の砦の 2 人を倒した後: また出る
		expect(handan(state, ato({}))).toBe("TekiSakuya")
		expect(handan(state, ato({ KariSakuya = true }))).toBe("TekiKohaku")
		-- 岩爺（別の人物）が出ていても関係ない
		state = hajimatta()
		expect(handan(state, ato({ KariGanzi = true, KariOite1 = true }))).toBe("TekiSakuya")
	end
)

test(
	"上忍が倒れて兵だけ残った枠（最初の出会いの残兵）は、片付けてから待ち（5 秒）の後に出す。同じ判断の中で外して作り直さない",
	function()
		local state = hajimatta()
		local function ato(sakuya: OiteMugen.WakuJotai, kohaku: OiteMugen.WakuJotai): OiteMugen.Jokyo
			return jokyoOf({
				kirikae = true,
				waku = { TekiMugen1 = "Aki", TekiMugen2 = "Aki", TekiSakuya = sakuya, TekiKohaku = kohaku },
			})
		end
		-- 咲耶の番で、最初の出会いの咲耶の兵が味方拠点に残っている: 出さずに片付ける
		expect(handan(state, ato("Nokori", "Nokori"))).toBe("Katazuke:TekiSakuya")
		expect(state.nokori).toBe(5)
		expect(state.kaisu).toBe(0)
		expect(state.miokuri).toBe(nil)
		-- 片付けた直後は待つ（5 秒たつまで何度判断しても出さない）
		expect(handan(state, ato("Katazuke", "Nokori"))).toBe("Matsu:TekiSakuya")
		expect(state.nokori).toBe(5)
		expect(state.kaisu).toBe(0)
		-- 5 秒は自分で数える
		expect(OiteMugen.susumu(TEIGI, HYO, state, 4, ato("Katazuke", "Nokori"), SETTEI)).toBe(nil)
		local kekka = OiteMugen.susumu(TEIGI, HYO, state, 1, ato("Aki", "Nokori"), SETTEI) :: OiteMugen.Handan
		expect((kekka.dasu :: OiteMugen.Waku).butai).toBe("TekiSakuya")
		OiteMugen.dashita(HYO, state, kekka.dasu :: OiteMugen.Waku)
		-- 出した後の次の判断は 60 秒後
		expect(state.nokori).toBe(60)
		-- 次の回は狐白の番。残兵を片付けて、5 秒後に出す
		expect(handan(state, ato("Deteiru", "Nokori"))).toBe("Katazuke:TekiKohaku")
		expect(handan(state, ato("Deteiru", "Aki"))).toBe("TekiKohaku")
		expect(state.kaisu).toBe(2)
		-- 名の無い枠も同じ（今すぐ出せる枠が無いときだけ片付ける）
		expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Nokori", TekiMugen2 = "Deteiru" } }))).toBe(
			"Katazuke:TekiMugen1"
		)
		expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Nokori", TekiMugen2 = "Aki" } }))).toBe("TekiMugen2")
	end
)

test(
	"八の砦が敵軍の拠点でなくなったら出さない（既定）。表で切り替えれば誰の拠点でも出す",
	function()
		local state = hajimatta()
		expect(handan(state, jokyoOf({ kyotenAri = false }))).toBe("Miokuri:KyotenNashi")
		expect(handan(state, jokyoOf({ kyotenAri = false, kirikae = true }))).toBe("Miokuri:KyotenNashi")
		expect(state.kaisu).toBe(0)
		expect(state.miokuriKaisu).toBe(2)
		-- 取り返されたら、また出る
		expect(handan(state, jokyoOf())).toBe("TekiMugen1")
		-- 欄 1 つ（dareNoKyotenDemo）で、誰の拠点でも出す
		local dareDemo = table.clone(TEIGI)
		dareDemo.dareNoKyotenDemo = true
		expect(handan(state, jokyoOf({ kyotenAri = false, waku = { TekiMugen1 = "Aki" } }), dareDemo)).toBe(
			"TekiMugen1"
		)
		expect(handan(state, jokyoOf({ kyotenAri = false, kirikae = true }), dareDemo)).toBe("TekiSakuya")
	end
)

test("勝ちの後（戦闘のフェーズの外）は数えず、出さない", function()
	local state = hajimatta()
	local owari = jokyoOf({ sentoChu = false })
	expect(OiteMugen.susumu(TEIGI, HYO, state, 1000, owari, SETTEI)).toBe(nil)
	expect(state.nokori).toBe(60)
	expect(OiteMugen.imasugu(TEIGI, HYO, state, owari, SETTEI)).toBe(nil)
	expect(state.kaisu).toBe(0)
	expect(state.miokuriKaisu).toBe(0)
	-- 窓口の「今すぐ」は、始まる前でも始めて判断する（戦闘のフェーズの間だけ）
	local mae = OiteMugen.new()
	expect(handan(mae, jokyoOf())).toBe("TekiMugen1")
	expect(mae.hajimatta).toBe(true)
	expect(mae.nokori).toBe(60)
	-- 出そうとして出せなかったら、見送りに数える（回数は増えない）
	OiteMugen.shippai(mae)
	expect(mae.miokuri).toBe("Shippai")
	expect(mae.miokuriKaisu).toBe(1)
	expect(mae.kaisu).toBe(1)
	for _, miokuri in { "KyotenNashi", "Jogen", "Deteiru", "WakuNashi", "Shippai" } do
		expect(OiteMugen.miokuriBun(miokuri :: OiteMugen.Miokuri) ~= nil).toBe(true)
	end
	expect(OiteMugen.miokuriBun(nil)).toBe(nil)
end)

test(
	"追う先は、いちばん近い出撃メンバーの今の位置。メンバーが動けば先も動き、誰もいなければ今のまま",
	function()
		local ichi = { x = -100, z = -100 }
		expect(OiteMugen.oisakiOf(ichi, {}, {}, 16)).toBe(nil)
		expect(OiteMugen.oisakiOf(ichi, { { x = 230, z = -100 } }, {}, 16)).toEqual({ x = 230, z = -100 })
		-- 2 人なら近い方
		expect(OiteMugen.oisakiOf(ichi, { { x = 230, z = -100 }, { x = -120, z = -150 } }, {}, 16)).toEqual({
			x = -120,
			z = -150,
		})
		-- 先へ進めば追う
		expect(OiteMugen.oisakiOf(ichi, { { x = 100, z = -290 } }, {}, 16)).toEqual({ x = 100, z = -290 })
		expect(OiteMugen.oisakiOf({ x = 100, z = -280 }, { { x = -120, z = -370 } }, {}, 16)).toEqual({
			x = -120,
			z = -370,
		})
		-- 壁の線が 2 点の間に無い閉じた門は関係ない（先の最後の門・後ろの一の門）
		local kankeiNai = { { x = -120, z = -470 }, { x = 0, z = 440 } }
		expect(OiteMugen.oisakiOf(ichi, { { x = 230, z = -100 } }, kankeiNai, 16)).toEqual({ x = 230, z = -100 })
	end
)

test(
	"閉じた門の壁の向こうのメンバーは、門が開くまで手前で待つ。壁を挟まないメンバーがいれば、遠くてもそちらを追う",
	function()
		-- 伊賀2 の八の砦（二の門の壁 z 0 と三の門の壁 z -200 の間）。区画の中心からの位置で書く
		local ichi = { x = -100, z = -100 }
		local mon2 = { x = 230, z = 0 }
		local mon3 = { x = 100, z = -200 }
		-- 二の門が閉じている間、味方拠点のメンバー（壁の南）へは、二の門の北（八の砦の側）の手前まで
		expect(OiteMugen.oisakiOf(ichi, { { x = 0, z = 100 } }, { mon2, mon3 }, 16)).toEqual({ x = 230, z = -16 })
		-- 二の門が開いたら、そのまま追う
		expect(OiteMugen.oisakiOf(ichi, { { x = 0, z = 100 } }, { mon3 }, 16)).toEqual({ x = 0, z = 100 })
		-- 門の手前は部隊のいる側（南から北へ追うときは壁の南）
		expect(OiteMugen.oisakiOf({ x = 0, z = 100 }, { { x = 230, z = -100 } }, { mon2 }, 16)).toEqual({
			x = 230,
			z = 16,
		})
		-- 壁を 2 枚挟むなら、最初の（部隊に近い）閉じた門の手前
		expect(OiteMugen.oisakiOf({ x = 0, z = 100 }, { { x = -120, z = -370 } }, { mon3, mon2 }, 16)).toEqual({
			x = 230,
			z = 16,
		})
		-- 近いメンバーが壁の向こうで、遠いメンバーが同じ側にいれば、同じ側のメンバーを追う
		expect(OiteMugen.oisakiOf(ichi, { { x = -100, z = 30 }, { x = 230, z = -150 } }, { mon2, mon3 }, 16)).toEqual({
			x = 230,
			z = -150,
		})
		-- 追う先を書き直すのは、前の先から 8 以上動いたときだけ
		expect(OiteMugen.naosuKa(nil, { x = 0, z = 0 }, 8)).toBe(true)
		expect(OiteMugen.naosuKa({ x = 0, z = 0 }, { x = 5, z = 5 }, 8)).toBe(false)
		expect(OiteMugen.naosuKa({ x = 0, z = 0 }, { x = 8, z = 0 }, 8)).toBe(true)
		expect(OiteMugen.naosuKa({ x = 0, z = 0 }, { x = 0, z = -30 }, 8)).toBe(true)
	end
)

test(
	"咲耶か狐白が出る時の台詞は狐白の一言で、台本が書いた一言。出撃のたびに出るので物語の行ではない（#212）",
	function()
		local serifu = TEIGI.serifu :: { speaker: string, hyojo: string, id: string }
		expect(serifu.speaker).toBe("KariKohaku")
		expect(serifu.id).toBe("Iga2ShinOiteMugen")
		expect(Serifu.textOf(serifu.id)).toBe("逃げても無駄。兵はまだまだある。")
		-- 狐白はもう黙らせていない（#229 の PM判断 2026-12-01）。台本の一言の印は残してあるので、黙らせても置ける行のまま
		expect(Stages.mugonKa("Iga2Shin", serifu.speaker)).toBe(false)
		expect(Serifu.mugonGaIeru(serifu.id)).toBe(true)
		expect(Serifu.isMonogatari(serifu.id)).toBe(false)
		-- 戦闘中の台詞の枠に出る長さ
		expect(Serifu.length(Serifu.textOf(serifu.id) :: string) <= Config.Serifu.BattleKijunMoji).toBe(true)
	end
)

test(
	"無限の追手として出した回の将は追手の強さの組。名の無い枠は配置の部隊も同じ組で、名のある枠（最初の出会いの咲耶・狐白）は配置に組が無い（#232）",
	function()
		expect(TEIGI.tsuyosa).toBe("Oite")
		expect(Config.Stats.TsuyosaKumi[TEIGI.tsuyosa :: string]).toEqual({ MaxHealth = 1.5, Attack = 1.5 })
		local kumiOf: { [string]: string } = {}
		for _, butai in (Haichi.get("Iga2Shin") :: Haichi.Haichi).butai do
			if butai.tsuyosa then
				kumiOf[butai.id] = butai.tsuyosa
			end
		end
		-- 配置で組を持つのは、追手として出る 5 隊だけ（一の砦の追手 3 隊と、無限の追手の名の無い 2 隊）
		expect(kumiOf).toEqual({
			TekiOite1 = "Oite",
			TekiOite2 = "Oite",
			TekiOite3 = "Oite",
			TekiMugen1 = "Oite",
			TekiMugen2 = "Oite",
		})
		for _, id in TEIGI.mumei do
			expect(kumiOf[id]).toBe(TEIGI.tsuyosa)
		end
		for _, id in TEIGI.namae do
			expect(kumiOf[id]).toBe(nil)
		end
	end
)

test("表の誤りを見つける", function()
	local teigi = (Dankai.get("Iga2Shin") :: Dankai.Teigi).oiteMugen :: Dankai.OiteMugen
	local function tameshi(kae: (Dankai.OiteMugen) -> ()): { string }
		local moto = table.clone(teigi)
		kae(teigi)
		local problems = OiteMugen.check(SETTEI)
		for key in teigi :: any do
			(teigi :: any)[key] = nil
		end
		for key, value in moto :: any do
			(teigi :: any)[key] = value
		end
		return problems
	end
	expect(#tameshi(function(t)
		t.kyoten = "Inai"
	end) > 0).toBe(true)
	expect(#tameshi(function(t)
		t.hajime = "Inai"
	end)).toBe(1)
	expect(#tameshi(function(t)
		t.kirikae = "Hayate"
	end)).toBe(1)
	-- 枠は上忍の率いる配置の部隊（守備の部隊・配置に無い部隊は置けない）
	expect(#tameshi(function(t)
		t.namae = { "TekiSakuya", "TekiKohaku", "Teki8" }
	end)).toBe(1)
	expect(#tameshi(function(t)
		t.namae = { "TekiSakuya", "TekiKohaku", "TekiSakuya" }
	end)).toBe(1)
	-- 名の無い枠は、同時に出る数の上限以上
	expect(#tameshi(function(t)
		t.mumei = { "TekiMugen1" }
	end)).toBe(1)
	-- 切り替えの上忍は枠にできない
	expect(#tameshi(function(t)
		t.namae = { "TekiSakuya", "TekiKohaku", "TekiGanzi" }
	end)).toBe(1)
	-- 黙らせる人物に、台本の一言でない行は言わせない。黙らせる人物を置いたステージは今は無い（#229 の PM判断 2026-12-01）ので、
	-- 仕組みを確かめる間だけ置く。置かなければ誤りにしない
	local kohakuNiIwaseru = function(t: Dankai.OiteMugen)
		t.serifu = { speaker = "KariKohaku", hyojo = "Tsujo", id = "Iga2ShinKaishi7" }
	end
	local stage = Stages.get("Iga2Shin") :: Stages.Stage
	expect(stage.mugon).toBe(nil)
	expect(#tameshi(kohakuNiIwaseru)).toBe(0)
	stage.mugon = { "KariKohaku" }
	local damaraseta = tameshi(kohakuNiIwaseru)
	local daihon = OiteMugen.check(SETTEI)
	stage.mugon = nil
	expect(#damaraseta).toBe(1)
	expect(daihon).toEqual({})
	-- 強さの組は Config の表（Stats 節の TsuyosaKumi）にある組だけ。省ける（#232）
	expect(#tameshi(function(t)
		t.tsuyosa = "Inai"
	end)).toBe(1)
	expect(#tameshi(function(t)
		t.tsuyosa = nil
	end)).toBe(0)
	-- 元に戻っている
	expect(OiteMugen.check(SETTEI)).toEqual({})
	-- 兵数の表に、そのステージの枠でない部隊は置けない
	local yokei = table.clone(SETTEI)
	yokei.Heisu = { Iga2Shin = { TekiSakuya = 80, TekiKohaku = 80, TekiGanzi = 80 } }
	expect(OiteMugen.check(yokei)).toEqual({
		"OiteMugen 節の Heisu の Iga2Shin の部隊 TekiGanzi は、そのステージの枠でない",
	})
end)

test(
	"追手が生きている間に同じ人物の別の出会い（七の砦の 2 度目）が出たら、追手の側の枠だけを退かせる（#212 の ask 1）",
	function()
		local function butaiOf(list: { OiteMugen.Waku }): string
			local ids = {}
			for _, waku in list do
				table.insert(ids, waku.butai)
			end
			return table.concat(ids, ",")
		end
		local dashita = { TekiSakuya = true, TekiKohaku = true, TekiMugen1 = true }
		-- 同じ人物かは人物の定義表の honnin で見分ける（七の砦の 2 度目は最初の出会いと同じ人物）
		expect(Characters.honninOf("KariSakuyaAto")).toBe("KariSakuya")
		expect(Characters.honninOf("KariKohakuAto")).toBe("KariKohaku")
		-- 追手だけが出ている間は、誰も退かせない
		local oiteDake = { "KariSakuya", "KariKohaku", "KariMugen1", "Hayate" }
		expect(butaiOf(OiteMugen.shirizokuOf(HYO, dashita, oiteDake))).toBe("")
		-- 2 度目の咲耶が出たら、追手の咲耶だけ
		local sakuya = { "KariSakuya", "KariKohaku", "KariMugen1", "KariSakuyaAto" }
		expect(butaiOf(OiteMugen.shirizokuOf(HYO, dashita, sakuya))).toBe("TekiSakuya")
		-- 2 度目の 3 人が出たら、追手の咲耶と狐白（岩爺と名の無い追手は同じ人物がいないので退かない）
		local sannin = { "KariSakuya", "KariKohaku", "KariMugen1", "KariGanziAto", "KariSakuyaAto", "KariKohakuAto" }
		expect(butaiOf(OiteMugen.shirizokuOf(HYO, dashita, sannin))).toBe("TekiSakuya,TekiKohaku")
		-- 追手の上忍がもう倒れている枠・出していない枠は退かせない（最初の出会いの残兵は片付けの番で外す）
		local taoreta = { "KariKohaku", "KariSakuyaAto", "KariKohakuAto" }
		expect(butaiOf(OiteMugen.shirizokuOf(HYO, dashita, taoreta))).toBe("TekiKohaku")
		expect(butaiOf(OiteMugen.shirizokuOf(HYO, { TekiSakuya = true }, sannin))).toBe("TekiSakuya")
		expect(butaiOf(OiteMugen.shirizokuOf(HYO, {}, sannin))).toBe("")
		-- 退いた後（追手の上忍が生きていない）は、2 度目が出ている間は出撃の判断も同じ人物を選ばない
		local state = OiteMugen.new()
		local erabi = OiteMugen.erabu(
			TEIGI,
			HYO,
			state,
			jokyoOf({ kirikae = true, ikiteru = { KariSakuya = true, KariKohaku = true } }),
			SETTEI
		)
		expect(erabi.miokuri).toBe("Deteiru")
	end
)

test(
	"単騎の追手は、歩いて行ける出撃メンバーから追う相手を選ぶ。誰へも行けない（落石の岩で道を切られた）まま 4 秒続いたら退く（#334）",
	function()
		local a, b, c = { x = 0, z = 0 }, { x = 10, z = 0 }, { x = 20, z = 0 }
		-- 岩が無い（全員へ行ける）: 候補は全員で、切られていない（今までと同じ追う先）
		local kouho, kireta = OiteMugen.tankiKouhoOf({ a, b, c }, { true, true, true })
		expect(kouho).toEqual({ a, b, c })
		expect(kireta).toBe(false)
		-- 近い人が岩の向こうでも、行ける人がいればその人たちだけを追う（切られていない）
		kouho, kireta = OiteMugen.tankiKouhoOf({ a, b, c }, { false, true, true })
		expect(kouho).toEqual({ b, c })
		expect(kireta).toBe(false)
		expect(OiteMugen.oisakiOf({ x = -5, z = 0 }, kouho, {}, 16)).toEqual(b)
		-- 誰へも行けない: 切られた。追う先は今までどおり（候補は全員のまま）
		kouho, kireta = OiteMugen.tankiKouhoOf({ a, b }, { false, false })
		expect(kouho).toEqual({ a, b })
		expect(kireta).toBe(true)
		-- 出撃メンバーがいない（全員倒れている）間は、切られたとしない
		kouho, kireta = OiteMugen.tankiKouhoOf({}, {})
		expect(kouho).toEqual({})
		expect(kireta).toBe(false)
		-- 切られ始めた時刻は、切られている間は持ち越し、行けるようになったら消える
		expect(OiteMugen.kireHajimeOf(nil, false, 100)).toBe(nil)
		expect(OiteMugen.kireHajimeOf(nil, true, 100)).toBe(100)
		expect(OiteMugen.kireHajimeOf(100, true, 102)).toBe(100)
		expect(OiteMugen.kireHajimeOf(100, false, 102)).toBe(nil)
		-- 退くのは、切られたまま TankiKireMachi 秒たってから
		local machi = SETTEI.TankiKireMachi
		expect(OiteMugen.tankiShirizokuKa(nil, 200, machi)).toBe(false)
		expect(OiteMugen.tankiShirizokuKa(100, 100, machi)).toBe(false)
		expect(OiteMugen.tankiShirizokuKa(100, 102, machi)).toBe(false)
		expect(OiteMugen.tankiShirizokuKa(100, 104, machi)).toBe(true)
		-- 見直し（2 秒ごと）をたどる: 切られて 3 回目の見直しで退く。途中で 1 度でも行ければ数え直す
		local hajime: number? = nil
		local shirizoku: { boolean } = {}
		for index, todoku in { false, false, true, false, false, false } do
			local now = 100 + index * SETTEI.OiKankaku
			local _, kire = OiteMugen.tankiKouhoOf({ a }, { todoku })
			hajime = OiteMugen.kireHajimeOf(hajime, kire, now)
			table.insert(shirizoku, OiteMugen.tankiShirizokuKa(hajime, now, machi))
		end
		expect(shirizoku).toEqual({ false, false, false, false, false, true })
	end
)

test(
	"道を切られた単騎の追手が退くと枠が空き、次の番で同じ枠がまた出る。とどまったままだと、上限に届いて次の追手が出ない（#334）",
	function()
		local state = hajimatta()
		expect(handan(state, jokyoOf())).toBe("TekiMugen1")
		expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Deteiru", TekiMugen2 = "Machi" } }))).toBe("TekiMugen2")
		-- 直す前: 単騎の将が岩の手前にとどまる間、枠は出たまま（Deteiru）で、次の番は見送りが続く
		for _ = 1, 3 do
			expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Deteiru", TekiMugen2 = "Deteiru" } }))).toBe(
				"Miokuri:Jogen"
			)
		end
		-- 退いた直後（将は幻として消え、部隊は無い）: 外したばかりなので待ち（AkiMachi）
		expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Katazuke", TekiMugen2 = "Deteiru" } }))).toBe(
			"Matsu:TekiMugen1"
		)
		expect(state.nokori).toBe(SETTEI.AkiMachi)
		-- 待ちの後: 枠が空いて、同じ枠がまた出る
		expect(handan(state, jokyoOf({ waku = { TekiMugen1 = "Aki", TekiMugen2 = "Deteiru" } }))).toBe("TekiMugen1")
		expect(state.kaisu).toBe(3)
		-- 岩爺を倒した後の咲耶・狐白の枠も同じ（退いた将は生きて出ている人物に数えない）
		expect(handan(
			state,
			jokyoOf({
				kirikae = true,
				waku = { TekiMugen1 = "Deteiru", TekiMugen2 = "Deteiru", TekiSakuya = "Aki", TekiKohaku = "Deteiru" },
				ikiteru = { [Characters.honninOf("KariKohaku")] = true },
			})
		)).toBe("TekiSakuya")
	end
)
