--!strict
local Config = require("./Config")
local Hikei = require("./Hikei")
local InputMap = require("./InputMap")
local Moji = require("./Moji")
local RemoteSchema = require("./RemoteSchema")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local M1_HIKEI = { "Fukuhei", "Rakuseki", "Daikakei", "Hyoroko", "Bakuhawana", "Chohatsu", "Kishinka", "Daikatsu" }

test("定義にある秘計は M1 の8種で、設計の表の順に並ぶ", function()
	expect(Hikei.selectable()).toEqual(M1_HIKEI)
end)

test("定義の ID は表のキーと一致し、表示名がある", function()
	local count = 0
	for key, definition in Hikei.definitions do
		count += 1
		expect(definition.id).toBe(key)
		expect(#definition.displayName > 0).toBe(true)
	end
	expect(count).toBe(#M1_HIKEI)
end)

test("強化の秘計は鬼神化だけで、発動者自身にかかる", function()
	for id, definition in Hikei.definitions do
		expect(definition.kyoka).toBe(id == "Kishinka")
	end
	local kishinka = Hikei.get("Kishinka") :: Hikei.Definition
	expect(kishinka.target).toBe("Self")
	expect(kishinka.affects).toBe("Own")
end)

test("秘計ごとの対象の取り方", function()
	local targets = {}
	for _, id in M1_HIKEI do
		targets[id] = (Hikei.get(id) :: Hikei.Definition).target
	end
	expect(targets).toEqual({
		Fukuhei = "Underfoot",
		Rakuseki = "RakusekiChiten",
		Daikakei = "DaikakeiChiiki",
		Hyoroko = "OwnKyoten",
		Bakuhawana = "OwnKyoten",
		Chohatsu = "Nearby",
		Kishinka = "Self",
		Daikatsu = "Nearby",
	})
end)

test("持ち込みの上限は3枚", function()
	expect(Hikei.MOCHIKOMI_MAX).toBe(3)
end)

test("上限以下で重なりの無い持ち込みは受け付ける", function()
	expect(Hikei.checkMochikomi({ "Fukuhei", "Rakuseki", "Kishinka" }, { "Daikatsu" })).toBe(nil)
	expect(Hikei.checkMochikomi({ "Fukuhei" }, {})).toBe(nil)
	expect(Hikei.checkMochikomi({}, {})).toBe(nil)
end)

test("上限を超える持ち込みは拒否する", function()
	expect(Hikei.checkMochikomi({ "Fukuhei", "Rakuseki", "Kishinka", "Daikatsu" }, {})).toBe("HikeiLimit")
end)

test("本人の重複と存在しない秘計は拒否する", function()
	expect(Hikei.checkMochikomi({ "Fukuhei", "Fukuhei" }, {})).toBe("HikeiDuplicate")
	expect(Hikei.checkMochikomi({ "Fukuhei", "Musou" }, {})).toBe("UnknownHikei")
end)

test("パーティーの他のメンバーの秘計を含む持ち込みは拒否する", function()
	expect(Hikei.checkMochikomi({ "Fukuhei", "Kishinka" }, { "Rakuseki", "Kishinka" })).toBe("HikeiTaken")
end)

test("検証の理由は Remote の拒否の理由に含まれる", function()
	for _, reason in { "UnknownHikei", "HikeiDuplicate", "HikeiTaken", "HikeiLimit" } do
		expect(table.find(RemoteSchema.rejectReasons, reason :: any) ~= nil).toBe(true)
	end
end)

test(
	"1枚も選んでいない人には、誰も選んでいない秘計を表の順に1枚ずつ順に配る",
	function()
		expect(Hikei.assignMochikomi({ {}, {}, {}, {} })).toEqual({
			{ "Fukuhei", "Bakuhawana" },
			{ "Rakuseki", "Chohatsu" },
			{ "Daikakei", "Kishinka" },
			{ "Hyoroko", "Daikatsu" },
		})
		expect(Hikei.assignMochikomi({ {} })).toEqual({ { "Fukuhei", "Rakuseki", "Daikakei" } })
		expect(Hikei.assignMochikomi({ {}, {} })).toEqual({
			{ "Fukuhei", "Daikakei", "Bakuhawana" },
			{ "Rakuseki", "Hyoroko", "Chohatsu" },
		})
	end
)

test("選んだ人の持ち込みは選んだままで、配る秘計は選んだ秘計と重ならない", function()
	local result = Hikei.assignMochikomi({
		{ "Kishinka", "Fukuhei", "Daikatsu" },
		{},
		{ "Rakuseki" },
		{},
	})
	expect(result[1]).toEqual({ "Kishinka", "Fukuhei", "Daikatsu" })
	expect(result[3]).toEqual({ "Rakuseki" })
	expect(result[2]).toEqual({ "Daikakei", "Bakuhawana" })
	expect(result[4]).toEqual({ "Hyoroko", "Chohatsu" })
	local seen: { [string]: boolean } = {}
	for _, mochikomi in result do
		expect(Hikei.checkMochikomi(mochikomi, {})).toBe(nil)
		for _, id in mochikomi do
			expect(seen[id]).toBe(nil)
			seen[id] = true
		end
	end
end)

test("全員が選んでいれば何も足さず、引数の表は書き換えない", function()
	local selections = { { "Kishinka" }, { "Daikatsu", "Fukuhei" } }
	expect(Hikei.assignMochikomi(selections)).toEqual({ { "Kishinka" }, { "Daikatsu", "Fukuhei" } })
	expect(Hikei.assignMochikomi({})).toEqual({})
	local empty = { {} }
	Hikei.assignMochikomi(empty)
	expect(empty).toEqual({ {} })
end)

test("配る秘計が足りなければ、残りの分だけ配る", function()
	local result = Hikei.assignMochikomi({
		{ "Fukuhei", "Rakuseki", "Daikakei" },
		{ "Hyoroko", "Bakuhawana", "Chohatsu" },
		{},
		{},
	})
	expect(result[3]).toEqual({ "Kishinka" })
	expect(result[4]).toEqual({ "Daikatsu" })
end)

test(
	"覚えた秘計を渡すと、1枚も選んでいない人にはその人が覚えた秘計だけを配る",
	function()
		local result = Hikei.assignMochikomi({ {}, {} }, {
			{ "Fukuhei", "Rakuseki", "Kishinka" },
			{ "Fukuhei", "Rakuseki", "Daikakei", "Kishinka", "Daikatsu" },
		})
		-- 表の順（伏兵・落石・大火計・…・鬼神化・大喝）に、覚えていない秘計を飛ばして1枚ずつ配る
		expect(result).toEqual({
			{ "Fukuhei", "Kishinka" },
			{ "Rakuseki", "Daikakei", "Daikatsu" },
		})
	end
)

test(
	"最初の秘計だけを覚えた4人が誰も選ばなければ、3人に1枚ずつ配り、残る1人には配れない",
	function()
		local initial = { "Fukuhei", "Rakuseki", "Kishinka" }
		local result = Hikei.assignMochikomi({ {}, {}, {}, {} }, { initial, initial, initial, initial })
		expect(result).toEqual({ { "Fukuhei" }, { "Rakuseki" }, { "Kishinka" }, {} })
	end
)

test(
	"覚えた秘計を渡しても、選んだ人の持ち込みは選んだままで、配る秘計は選んだ秘計と重ならない",
	function()
		local result = Hikei.assignMochikomi(
			{ { "Kishinka" }, {} },
			{ { "Kishinka" }, { "Fukuhei", "Rakuseki", "Kishinka" } }
		)
		expect(result).toEqual({ { "Kishinka" }, { "Fukuhei", "Rakuseki" } })
	end
)

test("ステージ開始の使用記録は空で、どの枚も使える", function()
	local usage = Hikei.newUsage()
	local mochikomi = { "Fukuhei", "Kishinka" }
	for slot, id in mochikomi do
		expect(Hikei.isUsed(usage, "1", id)).toBe(false)
		expect(Hikei.checkUse(usage, "1", mochikomi, slot)).toBe(id)
	end
end)

test("使用済みの枚の2回目は失敗する", function()
	local usage = Hikei.newUsage()
	local mochikomi = { "Fukuhei", "Kishinka" }
	local id = Hikei.checkUse(usage, "1", mochikomi, 2)
	expect(id).toBe("Kishinka")
	expect(Hikei.markUsed(usage, "1", "Kishinka")).toBe(true)

	local again, failure = Hikei.checkUse(usage, "1", mochikomi, 2)
	expect(again).toBe(nil)
	expect(failure).toBe("Used")
	expect(Hikei.markUsed(usage, "1", "Kishinka")).toBe(false)
	-- 他の枚と他の発動者には影響しない
	expect(Hikei.checkUse(usage, "1", mochikomi, 1)).toBe("Fukuhei")
	expect(Hikei.checkUse(usage, "2", { "Kishinka" }, 1)).toBe("Kishinka")
end)

test("持ち込んでいない番号の枚は使えない", function()
	local usage = Hikei.newUsage()
	local id, failure = Hikei.checkUse(usage, "1", { "Fukuhei" }, 2)
	expect(id).toBe(nil)
	expect(failure).toBe("NoSlot")
	local _, zero = Hikei.checkUse(usage, "1", { "Fukuhei" }, 0)
	expect(zero).toBe("NoSlot")
end)

test("使わずに失敗した枚は未使用のまま残る", function()
	local usage = Hikei.newUsage()
	Hikei.checkUse(usage, "1", { "Rakuseki" }, 1)
	expect(Hikei.isUsed(usage, "1", "Rakuseki")).toBe(false)
end)

-- 落石地点も大火計地域もあるステージ、落石地点だけのステージ、どちらも無いステージ（#359）
local BASHO_RYOHO: Hikei.Basho = { rakusekiChiten = 5, daikakeiChiiki = 3 }
local BASHO_RAKUSEKI: Hikei.Basho = { rakusekiChiten = 1, daikakeiChiiki = 0 }
local BASHO_NASHI: Hikei.Basho = { rakusekiChiten = 0, daikakeiChiiki = 0 }

test(
	"使える場所があるかは対象の取り方で決まり、落石は落石地点、大火計は大火計地域が 1 つ以上要る。ほかの秘計はいつも使える（#359）",
	function()
		for _, id in M1_HIKEI do
			expect(Hikei.bashoAru(id, BASHO_RYOHO)).toBe(true)
			-- 場所が要るのは落石と大火計だけ
			expect(Hikei.bashoAru(id, BASHO_NASHI)).toBe(id ~= "Rakuseki" and id ~= "Daikakei")
			expect(Hikei.bashoAru(id, BASHO_RAKUSEKI)).toBe(id ~= "Daikakei")
			expect(Hikei.bashoAru(id, { rakusekiChiten = 0, daikakeiChiiki = 1 })).toBe(id ~= "Rakuseki")
		end
		-- 対象の取り方が同じ秘計は同じ答えになる（秘計 ID で分けていない）
		for _, basho in { BASHO_RYOHO, BASHO_RAKUSEKI, BASHO_NASHI } do
			local kotae: { [string]: boolean } = {}
			for id, definition in Hikei.definitions do
				local aru = Hikei.bashoAru(id, basho)
				if kotae[definition.target] ~= nil then
					expect(aru).toBe(kotae[definition.target])
				end
				kotae[definition.target] = aru
			end
		end
		-- 定義に無い秘計は使えない
		expect(Hikei.bashoAru("Nowhere", BASHO_RYOHO)).toBe(false)
	end
)

test(
	"持ち込みは使える場所のある秘計だけに絞り、持ち込みの順のまま詰める。元の一覧は変えない（#359）",
	function()
		local mochikomi = { "Fukuhei", "Rakuseki", "Daikakei" }
		expect(Hikei.tsukaeruOf(mochikomi, BASHO_RYOHO)).toEqual({ "Fukuhei", "Rakuseki", "Daikakei" })
		expect(Hikei.tsukaeruOf(mochikomi, BASHO_RAKUSEKI)).toEqual({ "Fukuhei", "Rakuseki" })
		expect(Hikei.tsukaeruOf(mochikomi, BASHO_NASHI)).toEqual({ "Fukuhei" })
		expect(mochikomi).toEqual({ "Fukuhei", "Rakuseki", "Daikakei" })
		-- 先頭や真ん中が外れても、残った秘計が 1 枚目から詰まる
		expect(Hikei.tsukaeruOf({ "Rakuseki", "Kishinka", "Daikakei" }, BASHO_NASHI)).toEqual({ "Kishinka" })
		expect(Hikei.tsukaeruOf({ "Daikakei", "Rakuseki", "Daikatsu" }, BASHO_RAKUSEKI)).toEqual({
			"Rakuseki",
			"Daikatsu",
		})
		expect(Hikei.tsukaeruOf({ "Hyoroko", "Rakuseki", "Bakuhawana" }, BASHO_NASHI)).toEqual({
			"Hyoroko",
			"Bakuhawana",
		})
		-- 全部外れたら 0 枚（枚の置き場ごと出ない）。持ち込みが空でも空
		expect(Hikei.tsukaeruOf({ "Rakuseki", "Daikakei" }, BASHO_NASHI)).toEqual({})
		expect(Hikei.tsukaeruOf({}, BASHO_NASHI)).toEqual({})
		-- 絞った後も持ち込みとして受け付けられる
		expect(Hikei.checkMochikomi(Hikei.tsukaeruOf(mochikomi, BASHO_NASHI), {})).toBe(nil)
	end
)

test(
	"絞った後の枚の番号と割り当ては詰まる。残った 1 枚目がキーの 1・十字キー左で切れ、外れた枚の番号は空きになる（#359）",
	function()
		local usage = Hikei.newUsage()
		-- 落石が外れると、大火計が 2 枚目（キーの 2・十字キー上）へ詰まる
		local futatsu = Hikei.tsukaeruOf(
			{ "Fukuhei", "Rakuseki", "Daikakei" },
			{ rakusekiChiten = 0, daikakeiChiiki = 2 }
		)
		expect(futatsu).toEqual({ "Fukuhei", "Daikakei" })
		expect(Hikei.checkUse(usage, "1", futatsu, 1)).toBe("Fukuhei")
		expect(Hikei.checkUse(usage, "1", futatsu, 2)).toBe("Daikakei")
		expect(InputMap.Hikei[2].labels).toEqual({ Keyboard = "2", Gamepad = "十字キー上" })
		local _, mittsume = Hikei.checkUse(usage, "1", futatsu, 3)
		expect(mittsume).toBe("NoSlot")

		-- 先頭の落石が外れると、鬼神化が 1 枚目（キーの 1・十字キー左）になる
		local hitotsu = Hikei.tsukaeruOf({ "Rakuseki", "Kishinka" }, BASHO_NASHI)
		expect(Hikei.checkUse(usage, "1", hitotsu, 1)).toBe("Kishinka")
		expect(InputMap.Hikei[1].labels).toEqual({ Keyboard = "1", Gamepad = "十字キー左" })
		local _, futatsume = Hikei.checkUse(usage, "1", hitotsu, 2)
		expect(futatsume).toBe("NoSlot")

		-- 使用済みの印（Attribute の HikeiUsed）も絞った後の持ち込みから作る
		Hikei.markUsed(usage, "1", "Kishinka")
		expect(Hikei.usedOf(usage, "1", hitotsu)).toEqual({ "Kishinka" })
		-- Attribute の文字列にしても並びは同じ。0 枚は空の文字列で、読んだ側の枚の数も 0
		expect(Hikei.decodeList(Hikei.encodeList(futatsu))).toEqual({ "Fukuhei", "Daikakei" })
		expect(#Hikei.decodeList(Hikei.encodeList(Hikei.tsukaeruOf({ "Rakuseki" }, BASHO_NASHI)))).toBe(0)
	end
)

local BATTLE: Hikei.ActivationCheck = { battle = true, alive = true }

test("発動は戦闘のフェーズ、生存、持ち込み、使用済みの順に確かめる", function()
	local usage = Hikei.newUsage()
	local mochikomi = { "Fukuhei", "Kishinka" }
	expect(Hikei.checkActivation(BATTLE, usage, "1", mochikomi, 2)).toBe("Kishinka")

	local _, outside = Hikei.checkActivation({ battle = false, alive = true }, usage, "1", mochikomi, 2)
	expect(outside).toBe("NotBattle")
	local _, down = Hikei.checkActivation({ battle = true, alive = false }, usage, "1", mochikomi, 2)
	expect(down).toBe("Down")
	-- 戦闘の外なら、倒れていても戦闘の外を理由にする
	local _, both = Hikei.checkActivation({ battle = false, alive = false }, usage, "1", mochikomi, 9)
	expect(both).toBe("NotBattle")

	local _, noSlot = Hikei.checkActivation(BATTLE, usage, "1", mochikomi, 3)
	expect(noSlot).toBe("NoSlot")
	local _, huge = Hikei.checkActivation(BATTLE, usage, "1", mochikomi, 1e9)
	expect(huge).toBe("NoSlot")

	Hikei.markUsed(usage, "1", "Kishinka")
	local _, used = Hikei.checkActivation(BATTLE, usage, "1", mochikomi, 2)
	expect(used).toBe("Used")
end)

test("使用済みの秘計を持ち込みの順に返す", function()
	local usage = Hikei.newUsage()
	local mochikomi = { "Fukuhei", "Kishinka", "Daikatsu" }
	expect(Hikei.usedOf(usage, "1", mochikomi)).toEqual({})
	Hikei.markUsed(usage, "1", "Daikatsu")
	Hikei.markUsed(usage, "1", "Fukuhei")
	Hikei.markUsed(usage, "2", "Kishinka")
	expect(Hikei.usedOf(usage, "1", mochikomi)).toEqual({ "Fukuhei", "Daikatsu" })
end)

test(
	"Attribute の文字列と秘計 ID の一覧を行き来でき、定義に無い ID と文字列でない値は捨てる",
	function()
		local ids = { "Fukuhei", "Kishinka", "Daikatsu" }
		expect(Hikei.encodeList(ids)).toBe("Fukuhei,Kishinka,Daikatsu")
		expect(Hikei.decodeList(Hikei.encodeList(ids))).toEqual(ids)
		expect(Hikei.encodeList({})).toBe("")
		expect(Hikei.decodeList("")).toEqual({})
		expect(Hikei.decodeList("Fukuhei,Musou,,Rakuseki")).toEqual({ "Fukuhei", "Rakuseki" })
		expect(Hikei.decodeList(nil)).toEqual({})
		expect(Hikei.decodeList(3)).toEqual({})
	end
)

test("失敗の理由の一覧は重ならない", function()
	local seen = {}
	for _, failure in Hikei.useFailures do
		expect(seen[failure]).toBe(nil)
		seen[failure] = true
	end
	expect(#Hikei.useFailures).toBe(10)
end)

local function request(hikei: string, target: string, now: number): Hikei.EffectRequest
	return { hikei = hikei, user = "1", gun = "Mikatagun", target = target, targetGun = nil, now = now }
end

test("効果は効果時間のあいだだけ有効で、期限切れは取り出せる", function()
	local effects = Hikei.newEffects()
	local duration = Config.Hikei.Duration.Kishinka
	local effect = Hikei.addEffect(effects, request("Kishinka", "Player1", 100))
	expect(effect ~= nil).toBe(true)
	expect((effect :: Hikei.Effect).expiresAt).toBe(100 + duration)

	expect(Hikei.isActive(effects, "Player1", "Kishinka", 100 + duration - 0.01)).toBe(true)
	expect(Hikei.takeExpired(effects, 100 + duration - 0.01)).toEqual({})
	expect(Hikei.isActive(effects, "Player1", "Kishinka", 100 + duration)).toBe(false)

	local expired = Hikei.takeExpired(effects, 100 + duration)
	expect(#expired).toBe(1)
	expect(expired[1].hikei).toBe("Kishinka")
	expect(#effects).toBe(0)
	-- 取り出した効果は2回目には出てこない
	expect(Hikei.takeExpired(effects, 100 + duration + 1)).toEqual({})
end)

test("効果時間を渡すと、Config.luau の効果時間の代わりに使う", function()
	local effects = Hikei.newEffects()
	local custom = request("Hyoroko", "Kyoten1", 10)
	custom.duration = 5
	local effect = Hikei.addEffect(effects, custom) :: Hikei.Effect
	expect(effect.expiresAt).toBe(15)
	expect(#Hikei.takeExpired(effects, 15)).toBe(1)
end)

test("効果時間の無い秘計の効果は期限なしで残る", function()
	local effects = Hikei.newEffects()
	local effect = Hikei.addEffect(effects, request("Hyoroko", "Kyoten1", 0)) :: Hikei.Effect
	expect(effect.expiresAt).toBe(math.huge)
	expect(Hikei.takeExpired(effects, 1e9)).toEqual({})
	expect(Hikei.isActive(effects, "Kyoten1", "Hyoroko", 1e9)).toBe(true)
end)

test("対象にかかっている効果を引ける", function()
	local effects = Hikei.newEffects()
	Hikei.addEffect(effects, request("Kishinka", "Player1", 0))
	Hikei.addEffect(effects, request("Hyoroko", "Kyoten1", 0))
	local active = Hikei.activeOn(effects, "Player1", 1)
	expect(#active).toBe(1)
	expect(active[1].hikei).toBe("Kishinka")
	expect(Hikei.activeOn(effects, "Player1", 1000)).toEqual({})
end)

test("発動者の軍への妨害と、相手の軍への強化は足さない", function()
	local effects = Hikei.newEffects()
	local onOwn = request("Daikatsu", "Player2", 0)
	onOwn.targetGun = "Mikatagun"
	expect(Hikei.addEffect(effects, onOwn)).toBe(nil)

	local onOpponent = request("Kishinka", "Jonin1", 0)
	onOpponent.targetGun = "Tekigun"
	expect(Hikei.addEffect(effects, onOpponent)).toBe(nil)

	local valid = request("Daikatsu", "Jonin1", 0)
	valid.targetGun = "Tekigun"
	expect(Hikei.addEffect(effects, valid) ~= nil).toBe(true)
	expect(#effects).toBe(1)
end)

test("大喝は相手の軍の強化の秘計だけを打ち消し、ほかの効果は残す", function()
	local effects = Hikei.newEffects()
	-- 敵の上忍が自分に鬼神化、味方のプレイヤーが自分に鬼神化、敵の上忍が味方のプレイヤーを動揺させた
	Hikei.addEffect(effects, {
		hikei = "Kishinka",
		user = "Jonin1",
		gun = "Tekigun",
		target = "Jonin1",
		targetGun = "Tekigun",
		now = 0,
	})
	Hikei.addEffect(effects, {
		hikei = "Kishinka",
		user = "1",
		gun = "Mikatagun",
		target = "Player1",
		targetGun = "Mikatagun",
		now = 0,
	})
	Hikei.addEffect(effects, {
		hikei = "Daikatsu",
		user = "Jonin1",
		gun = "Tekigun",
		target = "Player1",
		targetGun = "Mikatagun",
		now = 0,
	})

	local dispelled = Hikei.dispelKyoka(effects, "Mikatagun", 10)
	expect(#dispelled).toBe(1)
	expect(dispelled[1].target).toBe("Jonin1")
	expect(Hikei.isActive(effects, "Jonin1", "Kishinka", 10)).toBe(false)
	expect(Hikei.isActive(effects, "Player1", "Kishinka", 10)).toBe(true)
	expect(Hikei.isActive(effects, "Player1", "Daikatsu", 10)).toBe(true)
end)

test("打ち消す対象を絞ると、その対象の効果だけを打ち消す", function()
	local effects = Hikei.newEffects()
	for _, jonin in { "Jonin1", "Jonin2" } do
		Hikei.addEffect(effects, {
			hikei = "Kishinka",
			user = jonin,
			gun = "Tekigun",
			target = jonin,
			targetGun = "Tekigun",
			now = 0,
		})
	end
	local dispelled = Hikei.dispelKyoka(effects, "Mikatagun", 1, { "Jonin2" })
	expect(#dispelled).toBe(1)
	expect(dispelled[1].target).toBe("Jonin2")
	expect(Hikei.isActive(effects, "Jonin1", "Kishinka", 1)).toBe(true)
end)

test("効果の説明があり、{秒} は Config.luau の効果時間に置き換わる", function()
	for _, id in M1_HIKEI do
		local text = Hikei.describe(id)
		expect(#text > 0).toBe(true)
		expect(string.find(text, "{", 1, true)).toBe(nil)
	end
	expect(Hikei.describe("Kishinka")).toBe(
		`{Config.Hikei.Duration.Kishinka}秒、自分の攻撃と防御が上がり、のけぞらなくなる`
	)
	expect(Hikei.describe("Nowhere")).toBe("")
end)

test("{seconds} を使う説明の秘計には効果時間がある（日本語と英語の表）", function()
	for id in Hikei.definitions do
		for _, komoku in { "Description", "Tanbun" } do
			for _, gengo in { "ja", "en" } do
				-- 差込を渡さずに引くと、{seconds} がそのまま残る
				local text = Moji.hiku(gengo :: Moji.Gengo, `Hikei.{id}.{komoku}`)
				expect(text ~= `Hikei.{id}.{komoku}`).toBe(true)
				if string.find(text, "{seconds}", 1, true) then
					expect(Config.Hikei.Duration[id] ~= nil).toBe(true)
				end
			end
		end
	end
end)

test(
	"今の言語が en なら、説明・短い一文・割合・持ち込みが足りない時の文は英語で出る（#392）",
	function()
		Moji.setGengo("en")
		local ok, err = pcall(function()
			local duration = Config.Hikei.Duration
			for _, id in M1_HIKEI do
				for _, text in { Hikei.describe(id), Hikei.tanbunOf(id) } do
					expect(#text > 0).toBe(true)
					-- 英語の文は ASCII だけ（差込の残りも無い）
					expect(string.find(text, "[\128-\255{}]")).toBe(nil)
				end
			end
			expect(Hikei.tanbunOf("Kishinka")).toBe(
				`For {duration.Kishinka}s, Attack and Defense rise and you won't flinch`
			)
			expect(Hikei.describe("Chohatsu")).toBe(`Lure a nearby enemy Jonin to you for {duration.Chohatsu}s`)
			expect(Hikei.wariaiMojiOf(1 / 3)).toBe("1/3")
			expect(Hikei.wariaiMojiOf(0.4)).toBe("40%")
			expect(Hikei.tanbunOf("Bakuhawana")).toBe(
				`Explodes at {Hikei.wariaiMojiOf(Config.Bakuhawana.Rate)} durability and blasts away enemies inside`
			)
			expect(Hikei.fusokuTextOf("Oboe")).toBe("You have no learned stratagems, so you deploy without one")
			expect(Hikei.describe("Nowhere")).toBe("")
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
		expect(Hikei.fusokuTextOf("Oboe")).toBe("覚えた秘計がないので、秘計なしで出撃します")
		expect(Hikei.wariaiMojiOf(1 / 3)).toBe("3分の1")
	end
)

test(
	"墨帯の短い説明は8種とも選択画面の説明より短く、{秒} と {割合} は Config.luau の値に置き換わる（選択画面の説明は変えない）",
	function()
		for _, id in M1_HIKEI do
			local tanbun = Hikei.tanbunOf(id)
			expect(#tanbun > 0).toBe(true)
			expect(string.find(tanbun, "{", 1, true)).toBe(nil)
			expect((utf8.len(tanbun) :: number) < (utf8.len(Hikei.describe(id)) :: number)).toBe(true)
		end
		local duration = Config.Hikei.Duration
		-- 秒数は Config.luau の効果時間。伏兵は期限が無いので秒数を出さない（#113）。落石は一本道の例外を末尾に残す
		expect(Hikei.tanbunOf("Fukuhei")).toBe("足元に部隊を潜ませ、近づく敵を奇襲する")
		expect(Hikei.tanbunOf("Rakuseki")).toBe(
			`道を塞ぎ、敵の兵站を切る（一本道は{duration.Rakuseki}秒）`
		)
		expect(Hikei.tanbunOf("Chohatsu")).toBe(
			`近くの敵の上忍を、{duration.Chohatsu}秒自分へ誘い出す`
		)
		expect(Hikei.tanbunOf("Kishinka")).toBe(
			`{duration.Kishinka}秒、攻撃と防御が上がり、のけぞらない`
		)
		expect(Hikei.tanbunOf("Daikatsu")).toBe(
			`周りの敵の強化を打ち消し、{duration.Daikatsu}秒動揺させる`
		)
		-- 爆破罠の爆発する割合は Config.luau の Bakuhawana 節の Rate（1/3 は「3分の1」）
		expect(Hikei.tanbunOf("Bakuhawana")).toBe(
			`耐久が{Hikei.wariaiMojiOf(Config.Bakuhawana.Rate)}で爆発し、拠点内の敵を吹き飛ばす`
		)
		-- 兵糧庫は本陣が対象の外なことが分かる文（#136 の PM判断 2026-10-22 18:39）
		expect(Hikei.tanbunOf("Hyoroko")).toBe(
			"味方の通常拠点を、兵站が切れても孤立しない兵糧庫にする"
		)
		expect(Hikei.tanbunOf("Daikakei")).toBe("大火計地域の敵にまとめて大ダメージを与える")
		expect(Hikei.tanbunOf("Nowhere")).toBe("")
		-- 選択画面の説明はそのまま
		expect(Hikei.describe("Hyoroko")).toBe(
			"中にいる味方の拠点を改築する。兵站線が切れても孤立しない"
		)
		expect(Hikei.describe("Bakuhawana")).toBe(
			"中にいる味方の拠点に仕掛ける。耐久が3分の1まで減ると爆発し、拠点内の敵を吹き飛ばす"
		)
	end
)

test("割合の文は、1 を2以上の整数で割った割合なら「N分の1」、ほかは百分率", function()
	expect(Hikei.wariaiMojiOf(1 / 3)).toBe("3分の1")
	expect(Hikei.wariaiMojiOf(0.25)).toBe("4分の1")
	expect(Hikei.wariaiMojiOf(0.5)).toBe("2分の1")
	expect(Hikei.wariaiMojiOf(0.4)).toBe("40%")
	expect(Hikei.wariaiMojiOf(2 / 3)).toBe("67%")
	expect(Hikei.wariaiMojiOf(1)).toBe("100%")
end)

test("大火計地域までの距離は、範囲の中なら 0、外なら縁までの距離", function()
	expect(Hikei.distanceToArea(0, 0, 60, 80)).toBe(0)
	expect(Hikei.distanceToArea(30, -40, 60, 80)).toBe(0)
	expect(Hikei.distanceToArea(40, 0, 60, 80)).toBeNear(10)
	expect(Hikei.distanceToArea(0, -50, 60, 80)).toBeNear(10)
	expect(Hikei.distanceToArea(33, 44, 60, 80)).toBeNear(5)
end)

test("距離の上限以内で一番近い地点を返し、上限を超えたら nil を返す", function()
	local candidates = {
		{ id = "R2", distance = 40 },
		{ id = "R1", distance = 25 },
		{ id = "R3", distance = 80 },
	}
	expect(Hikei.nearest(candidates, 60)).toBe("R1")
	expect(Hikei.nearest(candidates, 20)).toBe(nil)
	expect(Hikei.nearest({}, 60)).toBe(nil)
	expect(Hikei.nearest({ { id = "R1", distance = 60 } }, 60)).toBe("R1")
end)

test("距離が同じ地点は ID の順に選ぶ", function()
	expect(Hikei.nearest({ { id = "D2", distance = 0 }, { id = "D1", distance = 0 } }, 60)).toBe("D1")
end)

test("落石と大火計には対象の地点までの距離の上限がある", function()
	expect(Hikei.targetRangeOf("Rakuseki")).toBe(Config.Hikei.TargetRange.Rakuseki)
	expect(Hikei.targetRangeOf("Daikakei")).toBe(Config.Hikei.TargetRange.Daikakei)
	expect(Hikei.targetRangeOf("Kishinka")).toBe(nil)
end)

test(
	"兵糧庫の対象は自分の軍の通常拠点だけで、本陣・相手の拠点・拠点の外・重ねがけは失敗",
	function()
		expect(Hikei.checkHyoroko({ gun = "Mikatagun", honjin = false, active = false }, "Mikatagun")).toBe(nil)
		expect(Hikei.checkHyoroko({ gun = "Mikatagun", honjin = true, active = false }, "Mikatagun")).toBe("NoTarget")
		expect(Hikei.checkHyoroko({ gun = "Tekigun", honjin = false, active = false }, "Mikatagun")).toBe("NoTarget")
		expect(Hikei.checkHyoroko(nil, "Mikatagun")).toBe("NoTarget")
		expect(Hikei.checkHyoroko({ gun = "Mikatagun", honjin = false, active = true }, "Mikatagun")).toBe(
			"AlreadyActive"
		)
		-- 敵軍の上忍と首領も、自分の軍（敵軍）の通常拠点に使える
		expect(Hikei.checkHyoroko({ gun = "Tekigun", honjin = false, active = false }, "Tekigun")).toBe(nil)
	end
)

test(
	"爆破罠は、自分の軍の拠点（本陣も含む）で、耐久が爆発する割合以上のときだけ使える",
	function()
		local function target(gun: "Mikatagun" | "Tekigun", taikyu: number, active: boolean): Hikei.BakuhawanaTarget
			return { gun = gun, taikyu = taikyu, threshold = 10, active = active }
		end
		expect(Hikei.checkBakuhawana(target("Mikatagun", 30, false), "Mikatagun")).toBe(nil)
		expect(Hikei.checkBakuhawana(target("Mikatagun", 10, false), "Mikatagun")).toBe(nil)
		expect(Hikei.checkBakuhawana(target("Mikatagun", 9.5, false), "Mikatagun")).toBe("LowTaikyu")
		expect(Hikei.checkBakuhawana(target("Tekigun", 30, false), "Mikatagun")).toBe("NoTarget")
		expect(Hikei.checkBakuhawana(nil, "Mikatagun")).toBe("NoTarget")
		expect(Hikei.checkBakuhawana(target("Mikatagun", 30, true), "Mikatagun")).toBe("AlreadyActive")
		-- 敵軍の上忍と首領も、自分の軍（敵軍）の拠点に使える
		expect(Hikei.checkBakuhawana(target("Tekigun", 30, false), "Tekigun")).toBe(nil)
	end
)

test(
	"今のまま 0 枚になる人だけ理由を返す。配りは出撃のときと同じで、重複も覚えていない秘計も混ざらない（#97）",
	function()
		local shoki = { "Fukuhei", "Rakuseki", "Kishinka" }
		-- 新規の 4 人は 4 人目だけ尽きる
		local empty: { { string } } = { {}, {}, {}, {} }
		local learned = { shoki, shoki, shoki, shoki }
		expect(Hikei.fusokuOf(empty, learned)).toEqual({ [4] = "Nokori" })
		-- 1 人が手で選んでも、残りの 3 種の尽き方は同じで、手で選んだ人は理由を持たない
		expect(Hikei.fusokuOf({ { "Fukuhei" }, {}, {}, {} }, learned)).toEqual({ [4] = "Nokori" })
		-- 手で 2 枚選んだ人がいれば、尽きる人が増える
		expect(Hikei.fusokuOf({ { "Fukuhei", "Rakuseki" }, {}, {}, {} }, learned)).toEqual({
			[3] = "Nokori",
			[4] = "Nokori",
		})
		-- 各人の覚えた秘計の差。4 人目だけが覚えた秘計があれば 0 枚にならない
		local tasu = { "Fukuhei", "Rakuseki", "Kishinka", "Daikatsu" }
		expect(next(Hikei.fusokuOf(empty, { shoki, shoki, shoki, tasu }))).toBe(nil)
		-- 覚えた秘計が無い人は理由が違う
		expect(Hikei.fusokuOf({ {} }, { {} })).toEqual({ [1] = "Oboe" })
		-- 1 人なら尽きない
		expect(next(Hikei.fusokuOf({ {} }, { shoki }))).toBe(nil)
		-- 文は理由ごとに違う
		expect(Hikei.fusokuTextOf("Nokori") ~= Hikei.fusokuTextOf("Oboe")).toBe(true)
	end
)

test(
	"敵軍の大火計だけ、発動から効果まで予兆の秒を挟む。味方軍と、予兆の無い秘計は 0（#269）",
	function()
		expect(Hikei.yochoByoOf("Daikakei", "Tekigun")).toBe(Config.Hikei.TekiYochoByo.Daikakei)
		expect(Hikei.yochoByoOf("Daikakei", "Tekigun") > 0).toBe(true)
		expect(Hikei.yochoByoOf("Daikakei", "Mikatagun")).toBe(0)
		expect(Hikei.yochoByoOf("Fukuhei", "Tekigun")).toBe(0)
		for id in Config.Hikei.TekiYochoByo do
			expect(Hikei.get(id) ~= nil).toBe(true)
		end
	end
)
