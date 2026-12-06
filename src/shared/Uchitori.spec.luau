--!strict
local Config = require("./Config")
local Gun = require("./Gun")
local Gundan = require("./Gundan")
local GundanNotice = require("./GundanNotice")
local HokokuOto = require("./HokokuOto")
local Serifu = require("./Serifu")
local Uchitori = require("./Uchitori")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local MINE: Gun.Gun = "Mikatagun"
local DELAY = Config.Gundan.SaikiDelay

-- 帳簿と、GundanService（撃破の帰属を覚え、複製のたびに上忍の軍団の様子の移りを知らせる）・HokokuOtoKanri（音）・
-- UchitoriService（台詞）と同じ順の判断を流す場。ここで数える撃破数は JoninService と同じく、体力が 0 になった撃破ごとに
-- 倒したプレイヤーへ1回だけ足す
type Ba = {
	state: Gundan.State,
	yosu: { [string]: GundanNotice.Yosu },
	uchitori: Uchitori.State<string>,
	oto: HokokuOto.State,
	-- 出撃メンバー（台詞を出せるプレイヤー）
	members: { [string]: boolean },
	-- 送った知らせ（「軍団 ID:種類」）・鳴らした音・台詞の判断（「帰属:結果」）・撃破数
	shirase: { string },
	naratta: { string },
	serifu: { string },
	gekihasu: { [string]: number },
	now: number,
}

-- 敵軍の上忍の軍団 Teki1・Teki2（部隊 30・予備兵 60）と、味方軍の上忍の軍団 Mikata1（同じ）を置いた場
local function newBa(): Ba
	local state = Gundan.new()
	for _, spec in
		{
			{ id = "Teki1", gun = "Tekigun" },
			{ id = "Teki2", gun = "Tekigun" },
			{ id = "Mikata1", gun = "Mikatagun" },
		} :: { { id: string, gun: Gun.Gun } }
	do
		assert(Gundan.add(state, {
			id = spec.id,
			gun = spec.gun,
			kind = "Jonin",
			jonin = `{spec.id}Jonin`,
			saihenMax = 30,
			heisu = { [spec.id] = 30 },
			butai = spec.id,
			yobihei = 60,
		}))
	end
	return {
		state = state,
		yosu = {},
		uchitori = Uchitori.new(),
		oto = HokokuOto.new(),
		members = { yhei = true, hayate = true },
		shirase = {},
		naratta = {},
		serifu = {},
		gekihasu = {},
		now = 0,
	}
end

local function gundanOf(ba: Ba, id: string): Gundan.Gundan
	return Gundan.get(ba.state, id) :: Gundan.Gundan
end

-- 複製（GundanService.notifyChanges）。上忍の軍団の様子が移ったら知らせ、音を判断し、最終撃破なら台詞を判断する
local function fukusei(ba: Ba)
	for _, gundan in Gundan.list(ba.state) do
		local ima = GundanNotice.yosuOf(gundan.jotai, gundan.reason)
		local mae = ba.yosu[gundan.id] or "Ikiteru"
		if ima == mae then
			continue
		end
		ba.yosu[gundan.id] = ima
		local kind = GundanNotice.kindFor(mae, ima, gundan.gun, MINE)
		if not kind then
			continue
		end
		table.insert(ba.shirase, `{gundan.id}:{kind}`)
		local oto = HokokuOto.handan(ba.oto, HokokuOto.gundanOf(kind, gundan.gun, gundan.id, MINE), ba.now, true)
		if oto then
			table.insert(ba.naratta, oto)
		end
		if kind == "Uchitori" then
			local by = Uchitori.kakutei(ba.uchitori, gundan.id)
			local kekka = Uchitori.serifuOf(ba.uchitori, ba.now, by ~= nil, by ~= nil and ba.members[by] == true)
			table.insert(ba.serifu, `{by or "-"}:{kekka}`)
		end
	end
end

-- 上忍の撃破（JoninService.defeated → GundanService.onDefeated）。by は倒したプレイヤー（AI なら nil）
local function gekiha(ba: Ba, id: string, by: string?)
	if by then
		ba.gekihasu[by] = (ba.gekihasu[by] or 0) + 1
	end
	local _, counted = Gundan.gekiha(ba.state, id, ba.now)
	Uchitori.gekiha(ba.uchitori, id, by, counted)
	fukusei(ba)
end

-- 軍団の残った兵（上忍なしで残った部隊）を戦闘で失う
local function nokoriWoUshinau(ba: Ba, id: string)
	Gundan.removeButai(ba.state, id, "Haiso")
	fukusei(ba)
end

-- 予備兵を戦闘で尽きさせる
local function yobiheiWoTsukusu(ba: Ba, id: string)
	Gundan.sonmoYobihei(ba.state, id, gundanOf(ba, id).yobihei)
	fukusei(ba)
end

test(
	"直接の退場: 予備兵も部隊も無い敵将をプレイヤーが倒したら、撃破の知らせ・専用の音・その人の台詞を1回ずつ出す",
	function()
		local ba = newBa()
		yobiheiWoTsukusu(ba, "Teki1")
		nokoriWoUshinau(ba, "Teki1")
		-- 部隊を失って予備兵も無い上忍は突撃で戦場に残る（まだ確定しない）
		expect(gundanOf(ba, "Teki1").jotai).toBe("Totsugeki")
		expect(ba.shirase).toEqual({})
		ba.now = 10
		gekiha(ba, "Teki1", "yhei")
		expect(gundanOf(ba, "Teki1").jotai).toBe("Taijo")
		expect(ba.shirase).toEqual({ "Teki1:Uchitori" })
		expect(ba.naratta).toEqual({ HokokuOto.UCHITORI_OTO })
		expect(ba.serifu).toEqual({ "yhei:Dasu" })
		expect(ba.gekihasu).toEqual({ yhei = 1 })
		-- 重ねて複製しても、知らせ・音・台詞を重ねない
		fukusei(ba)
		expect(#ba.shirase).toBe(1)
		expect(#ba.naratta).toBe(1)
		expect(#ba.serifu).toBe(1)
	end
)

test(
	"一時退避→予備兵なし→退場: 敵将の撃破を伝える札が出るたびに撃破の音を鳴らし（#381）、台詞は最初に倒した人の帰属を使う",
	function()
		local ba = newBa()
		gekiha(ba, "Teki1", "yhei")
		expect(ba.shirase).toEqual({ "Teki1:Taihi" })
		expect(ba.naratta).toEqual({ HokokuOto.UCHITORI_OTO })
		-- 待つ間に予備兵が尽きた（伏兵の返却で戻れるので、まだ確定しない。予備兵なしの札も撃破の札として鳴らす。#381）
		ba.now = 0.3
		yobiheiWoTsukusu(ba, "Teki1")
		expect(gundanOf(ba, "Teki1").jotai).toBe("Saikimachi")
		expect(ba.shirase).toEqual({ "Teki1:Taihi", "Teki1:Fuka" })
		expect(ba.naratta).toEqual({ HokokuOto.UCHITORI_OTO, HokokuOto.UCHITORI_OTO })
		expect(ba.serifu).toEqual({})
		-- 残った兵が戦場で尽きて遅れて退場（前の撃破の音から 0.2 秒でも専用の音は消さない）。退場させたのはプレイヤーの手ではないが、
		-- 退場の前の最後の撃破の帰属を使う
		ba.now = 0.5
		nokoriWoUshinau(ba, "Teki1")
		expect(gundanOf(ba, "Teki1").jotai).toBe("Taijo")
		expect(ba.shirase).toEqual({ "Teki1:Taihi", "Teki1:Fuka", "Teki1:Uchitori" })
		expect(ba.naratta).toEqual({ HokokuOto.UCHITORI_OTO, HokokuOto.UCHITORI_OTO, HokokuOto.UCHITORI_OTO })
		expect(ba.serifu).toEqual({ "yhei:Dasu" })
		-- 撃破数は撃破の1回だけ（遅れた最終撃破の演出で足さない）
		expect(ba.gekihasu).toEqual({ yhei = 1 })
	end
)

test(
	"予備兵なし→伏兵の返却→再起: 予備兵なしの一時退避は確定せず、戻って再出撃する（撃破の知らせ・台詞を出さない。音は予備兵なしの札の撃破の音と、敵の再出撃の太鼓だけ。#381）",
	function()
		local ba = newBa()
		-- 上忍が伏兵を出した後、残りの予備兵を失ってから倒される
		local moved = Gundan.fukuhei(ba.state, "Tekigun", "Teki1Jonin", "Teki1Fukuhei", 20)
		expect(moved).toBe(20)
		yobiheiWoTsukusu(ba, "Teki1")
		gekiha(ba, "Teki1", "yhei")
		expect(gundanOf(ba, "Teki1").reason).toBe("NoYobihei")
		expect(ba.shirase).toEqual({ "Teki1:Fuka" })
		-- 戦闘中に潜んだまま外した伏兵を返し、予備兵が戻る（知らせ直さない）
		ba.now = 5
		Gundan.removeButai(ba.state, "Teki1Fukuhei", "Henkyaku")
		fukusei(ba)
		expect(gundanOf(ba, "Teki1").yobihei).toBe(20)
		expect(ba.yosu.Teki1).toBe("Taihi")
		expect(ba.shirase).toEqual({ "Teki1:Fuka" })
		-- 再起する
		ba.now = DELAY + 1
		expect((Gundan.saiki(ba.state, "Teki1", "Fumoto", ba.now))).toBe(Config.Gundan.SaikiHealth)
		fukusei(ba)
		expect(ba.shirase).toEqual({ "Teki1:Fuka", "Teki1:Saishutsugeki" })
		expect(ba.naratta).toEqual({ HokokuOto.UCHITORI_OTO, "Kanraku" })
		expect(ba.serifu).toEqual({})
	end
)

test(
	"安全な再起先が無く待つ間は一時退避のまま確定しない（撃破の知らせ・専用の音・台詞を出さず、帰属も残す）",
	function()
		local ba = newBa()
		gekiha(ba, "Teki2", "yhei")
		ba.now = DELAY + 1
		local health, failure = Gundan.saiki(ba.state, "Teki2", nil, ba.now, "Kiken")
		expect(health).toBe(nil)
		expect(failure).toBe("NoDestination")
		fukusei(ba)
		expect(ba.yosu.Teki2).toBe("Taihi")
		expect(ba.shirase).toEqual({ "Teki2:Taihi" })
		expect(ba.serifu).toEqual({})
		expect(ba.uchitori.kizoku.Teki2).toBe("yhei")
		-- 再起先が戻れば再出撃する
		expect((Gundan.saiki(ba.state, "Teki2", "Fumoto", ba.now + 1))).toBe(Config.Gundan.SaikiHealth)
		fukusei(ba)
		expect(ba.shirase).toEqual({ "Teki2:Taihi", "Teki2:Saishutsugeki" })
	end
)

test(
	"AI の撃破: 撃破の知らせと専用の音は出し、プレイヤーの台詞は出さない（誰にも帰属を付けない）",
	function()
		local ba = newBa()
		yobiheiWoTsukusu(ba, "Teki1")
		nokoriWoUshinau(ba, "Teki1")
		gekiha(ba, "Teki1", nil)
		expect(ba.shirase).toEqual({ "Teki1:Uchitori" })
		expect(ba.naratta).toEqual({ HokokuOto.UCHITORI_OTO })
		expect(ba.serifu).toEqual({ "-:Kizokunashi" })
		expect(ba.gekihasu).toEqual({})
	end
)

test(
	"プレイヤーが倒して再起した上忍を、後で AI が倒して退場させたら、前の帰属を使わない",
	function()
		local ba = newBa()
		gekiha(ba, "Teki1", "yhei")
		ba.now = DELAY + 1
		expect((Gundan.saiki(ba.state, "Teki1", "Fumoto", ba.now))).toBe(Config.Gundan.SaikiHealth)
		fukusei(ba)
		-- 再起の後に予備兵も、前の撃破で残った兵も尽きた上忍を、AI が倒す
		yobiheiWoTsukusu(ba, "Teki1")
		nokoriWoUshinau(ba, "Teki1")
		expect(Gundan.zanheiryokuOf(gundanOf(ba, "Teki1"))).toBe(0)
		expect(gundanOf(ba, "Teki1").jotai ~= "Taijo").toBe(true)
		ba.now += 30
		gekiha(ba, "Teki1", nil)
		expect(ba.shirase).toEqual({ "Teki1:Taihi", "Teki1:Saishutsugeki", "Teki1:Uchitori" })
		expect(ba.serifu).toEqual({ "-:Kizokunashi" })
	end
)

test("重ねての撃破の知らせ（帳簿が数えない）では帰属を取り替えない", function()
	local ba = newBa()
	gekiha(ba, "Teki1", "yhei")
	-- 再起待ちの上忍への重ねての知らせ（別の人）は数えず、帰属も替えない
	local _, counted = Gundan.gekiha(ba.state, "Teki1", ba.now)
	expect(counted).toBe(false)
	Uchitori.gekiha(ba.uchitori, "Teki1", "hayate", counted)
	expect(ba.uchitori.kizoku.Teki1).toBe("yhei")
	yobiheiWoTsukusu(ba, "Teki1")
	nokoriWoUshinau(ba, "Teki1")
	expect(ba.serifu).toEqual({ "yhei:Dasu" })
end)

test(
	"同時の最終撃破は知らせも専用の音もどれも出し（撃破の音は消さない）、台詞は1回にまとめる（別の人が倒しても台詞は1本）",
	function()
		local ba = newBa()
		for _, id in { "Teki1", "Teki2" } do
			yobiheiWoTsukusu(ba, id)
		end
		gekiha(ba, "Teki1", "yhei")
		gekiha(ba, "Teki2", "hayate")
		expect(ba.shirase).toEqual({ "Teki1:Fuka", "Teki2:Fuka" })
		-- 1つの秘計で両方の残った兵が同時に尽きる
		ba.now = 20
		Gundan.removeButai(ba.state, "Teki1", "Haiso")
		Gundan.removeButai(ba.state, "Teki2", "Haiso")
		fukusei(ba)
		expect(ba.shirase).toEqual({ "Teki1:Fuka", "Teki2:Fuka", "Teki1:Uchitori", "Teki2:Uchitori" })
		expect(ba.naratta).toEqual({
			HokokuOto.UCHITORI_OTO,
			HokokuOto.UCHITORI_OTO,
			HokokuOto.UCHITORI_OTO,
			HokokuOto.UCHITORI_OTO,
		})
		expect(ba.serifu).toEqual({ "yhei:Dasu", "hayate:Matome" })
		expect(ba.gekihasu).toEqual({ yhei = 1, hayate = 1 })
	end
)

test(
	"自分の軍の上忍の退場は今までどおり撤退（悪報の太鼓。撃破の知らせ・専用の音・台詞は出さない）",
	function()
		local ba = newBa()
		yobiheiWoTsukusu(ba, "Mikata1")
		nokoriWoUshinau(ba, "Mikata1")
		gekiha(ba, "Mikata1", nil)
		expect(ba.shirase).toEqual({ "Mikata1:Tettai" })
		expect(ba.naratta).toEqual({ "Kanraku" })
		expect(ba.serifu).toEqual({})
	end
)

test("台詞は帰属の人が出撃メンバーでなければ出さず、SerifuMatome 秒に1本まで", function()
	local state = Uchitori.new() :: Uchitori.State<string>
	expect(Uchitori.serifuOf(state, 0, false, false)).toBe("Kizokunashi")
	expect(Uchitori.serifuOf(state, 0, true, false)).toBe("Inai")
	expect(Uchitori.serifuOf(state, 0, true, true)).toBe("Dasu")
	local matome = Config.Uchitori.SerifuMatome
	expect(Uchitori.serifuOf(state, matome - 0.01, true, true)).toBe("Matome")
	expect(Uchitori.serifuOf(state, matome, true, true)).toBe("Dasu")
	-- 帰属が無い・いない判断は、まとめる時刻を使わない
	local other = Uchitori.new() :: Uchitori.State<string>
	expect(Uchitori.serifuOf(other, 0, false, false)).toBe("Kizokunashi")
	expect(Uchitori.serifuOf(other, 0, true, false)).toBe("Inai")
	expect(Uchitori.serifuOf(other, 0.1, true, true)).toBe("Dasu")
end)

test(
	"台詞は本人指定の文で、音の後に出し、戦闘中の台詞を出しておく間は重ねない（順番待ちに積まない）",
	function()
		expect(Serifu.textOf("Uchitori")).toBe("敵将、討ち取った！！")
		expect(Config.Uchitori.SerifuDelay > 0).toBe(true)
		expect(Config.Uchitori.SerifuMatome >= Config.Serifu.BattleTime).toBe(true)
	end
)

test(
	"同じ撃破の Gekiha を省くのは、直接の最終撃破で討ち取りの台詞を出すかまとめたときだけ（#125 の PM判断 11/05 22:59）",
	function()
		expect(Uchitori.habuku("Ikiteru", "Tettai", "Dasu")).toBe(true)
		expect(Uchitori.habuku("Ikiteru", "Tettai", "Matome")).toBe(true)
		-- AI の撃破・帰属の人がいないときは討ち取りの台詞が出ないので省かない
		expect(Uchitori.habuku("Ikiteru", "Tettai", "Kizokunashi")).toBe(false)
		expect(Uchitori.habuku("Ikiteru", "Tettai", "Inai")).toBe(false)
		-- 一時退避の後の遅れた退場は、撃破の知らせと同じ時ではない
		expect(Uchitori.habuku("Taihi", "Tettai", "Dasu")).toBe(false)
		expect(Uchitori.habuku("Fuka", "Tettai", "Dasu")).toBe(false)
		expect(Uchitori.habuku("Ikiteru", "Taihi", "Dasu")).toBe(false)
	end
)
