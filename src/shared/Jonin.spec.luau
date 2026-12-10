--!strict
local ButaiJotai = require("./ButaiJotai")
local Characters = require("./Characters")
local Config = require("./Config")
local Haichi = require("./Haichi")
local Jonin = require("./Jonin")
local KaseiJonin = require("./KaseiJonin")
local Kishinka = require("./Kishinka")
local Shuryosen = require("./Shuryosen")
local Stages = require("./Stages")
local Stats = require("./Stats")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local TEST_HAICHI = Haichi.get("Test") :: Haichi.Haichi
local TEST_STAGE = Stages.get("Test") :: Stages.Stage

local function entry(id: string, shuryo: boolean): Jonin.Entry
	return { id = id, gun = "Tekigun", butai = if shuryo then nil else "Teki1", shuryo = shuryo, kyoten = "Chuo" }
end

test("試験用ステージでは、部隊を率いる上忍3人と両軍の首領が本陣に出る", function()
	local entries = Jonin.entriesOf(TEST_HAICHI, TEST_STAGE)
	expect(entries).toEqual({
		{ id = "ShikenJonin3", gun = "Mikatagun", butai = "Mikata1", shuryo = false, kyoten = "Nishi" },
		{ id = "ShikenJonin1", gun = "Tekigun", butai = "Teki1", shuryo = false, kyoten = "Chuo" },
		{ id = "ShikenJonin2", gun = "Tekigun", butai = "Teki2", shuryo = false, kyoten = "Higashi" },
		{ id = "Hayate", gun = "Mikatagun", butai = nil, shuryo = true, kyoten = "MikataHonjin" },
		{ id = "ShikenShuryo", gun = "Tekigun", butai = nil, shuryo = true, kyoten = "TekiHonjin" },
	})
end)

test(
	"伊賀1・敗北確認では敵軍の上忍4人と首領1人が重ならずに出て、伊賀第1ステージは上忍3人と首領1人",
	function()
		-- 敵軍の上忍と首領の ID を顔ぶれの順に返す。両軍を通して ID が重ならないことも確かめる
		local function tekigunOf(stageId: string): ({ string }, { string })
			local jonin, shuryo = {}, {}
			local seen: { [string]: boolean } = {}
			local haichi = Haichi.get(stageId) :: Haichi.Haichi
			for _, item in Jonin.entriesOf(haichi, Stages.get(stageId) :: Stages.Stage) do
				expect(seen[item.id]).toBe(nil)
				seen[item.id] = true
				if item.gun ~= "Tekigun" then
					continue
				end
				if item.shuryo then
					table.insert(shuryo, item.id)
				else
					table.insert(jonin, item.id)
				end
			end
			return jonin, shuryo
		end
		local jonin, shuryo = tekigunOf("Iga1Haiboku")
		expect(jonin).toEqual({ "ShikenJonin1", "ShikenJonin2", "ShikenJonin4", "ShikenJonin5" })
		expect(shuryo).toEqual({ "ShikenShuryo" })
		jonin, shuryo = tekigunOf("Iga1")
		expect(jonin).toEqual({ "Aun", "Karma", "ShikenJonin4" })
		expect(shuryo).toEqual({ "Atoza" })
	end
)

test("首領の決まっていない軍の首領は出さない", function()
	local stage = table.clone(TEST_STAGE)
	stage.shuryo = { mikatagun = "Hayate", tekigun = nil }
	local ids = {}
	for _, item in Jonin.entriesOf(TEST_HAICHI, stage) do
		if item.shuryo then
			table.insert(ids, item.id)
		end
	end
	expect(ids).toEqual({ "Hayate" })
end)

test("能力値は上忍と首領の役目で決まり、体力は最大から始まる", function()
	local jonin = Jonin.new(entry("ShikenJonin1", false), { x = 1, z = 2 })
	expect(jonin.stats.MaxHealth).toBe(Config.Stats.Jonin.MaxHealth)
	expect(jonin.health).toBe(Config.Stats.Jonin.MaxHealth)
	-- 試験の上忍の名前は番号つきの「上忍」で、軍の語を付けない（#119）
	expect(jonin.displayName).toBe("上忍1")
	expect(jonin.position).toEqual({ x = 1, z = 2 })

	local shuryo = Jonin.new(entry("ShikenShuryo", true), { x = 0, z = 0 })
	expect(shuryo.stats.MaxHealth).toBe(Config.Stats.Shuryo.MaxHealth)
	expect(shuryo.displayName).toBe("敵首領")
	expect(shuryo.butai).toBe(nil)
end)

test(
	"カルマだけ基本の能力値 5 項目が上忍の 1.2 倍で、ほかの上忍と首領は変わらない（#108）",
	function()
		local kihon = Config.Stats.Jonin
		local karma = Jonin.new(entry("Karma", false), { x = 0, z = 0 })
		for _, name in Stats.names do
			expect((karma.stats :: any)[name]).toBeNear((kihon :: any)[name] * 1.2)
		end
		expect(karma.stats.MaxHealth).toBeNear(720)
		expect(karma.stats.Attack).toBeNear(16.8)
		expect(karma.stats.Defense).toBeNear(14.4)
		expect(karma.stats.WalkSpeed).toBeNear(16.8)
		expect(karma.stats.AttackSpeed).toBeNear(1.2)
		expect(karma.health).toBeNear(720)
		for _, id in { "Aun", "ShikenJonin1" } do
			expect(Jonin.new(entry(id, false), { x = 0, z = 0 }).stats).toEqual(kihon)
		end
		expect(Jonin.new(entry("Atoza", true), { x = 0, z = 0 }).stats).toEqual(Config.Stats.Shuryo)
	end
)

test(
	"カルマの倍率は求め直しても重ならず、人数・支配エリア・秘計の補正はその上に掛かる（#108）",
	function()
		local karma = Jonin.new(entry("Karma", false), { x = 0, z = 0 })
		Jonin.setShihaiArea(karma, true)
		expect(karma.stats.Attack).toBeNear(16.8 * Config.ShihaiArea.Attack)
		expect(karma.stats.AttackSpeed).toBeNear(1.2)
		Jonin.setHikeiHosei(karma, "Kishinka", { { stat = "Attack", multiply = 2 } })
		expect(karma.stats.Attack).toBeNear(16.8 * Config.ShihaiArea.Attack * 2)
		Jonin.setHikeiHosei(karma, "Kishinka", nil)
		Jonin.setShihaiArea(karma, false)
		expect(karma.stats.Attack).toBeNear(16.8)
		expect(karma.stats.MaxHealth).toBeNear(720)
		expect(Config.Stats.Jonin.Attack).toBe(14)
		local yonin = Jonin.new(entry("Karma", false), { x = 0, z = 0 }, 4)
		expect(yonin.stats.MaxHealth).toBeNear(720 * Config.PartySize.JoninHealth[4])
		expect(yonin.stats.Attack).toBeNear(16.8)
	end
)

test("体力は 0 から最大までに収め、0 になったときだけ倒れたと返す", function()
	local jonin = Jonin.new(entry("ShikenJonin1", false), { x = 0, z = 0 })
	expect(Jonin.setHealth(jonin, 99999)).toBe(false)
	expect(jonin.health).toBe(jonin.stats.MaxHealth)
	expect(Jonin.setHealth(jonin, 10)).toBe(false)
	expect(Jonin.isDefeated(jonin)).toBe(false)
	expect(Jonin.setHealth(jonin, -5)).toBe(true)
	expect(jonin.health).toBe(0)
	expect(Jonin.isDefeated(jonin)).toBe(true)
	expect(Jonin.setHealth(jonin, 0)).toBe(false)
end)

test(
	"与えたダメージは、威力を防御で軽減した値を今の体力で切る（止めの一撃の超過分は数えない）",
	function()
		local shuryo = Jonin.new(entry("ShikenShuryo", true), { x = 0, z = 0 })
		local keigen = Stats.damage(1, 100, shuryo.stats.Defense)
		expect(keigen < shuryo.health).toBe(true)
		expect(Jonin.damageOf(shuryo, 100)).toBe(keigen)
		Jonin.setHealth(shuryo, 5)
		expect(Jonin.damageOf(shuryo, 99999)).toBe(5)
		expect(Jonin.damageOf(shuryo, 0)).toBe(0)
		expect(Jonin.damageOf(shuryo, -10)).toBe(0)
		Jonin.setHealth(shuryo, 0)
		expect(Jonin.damageOf(shuryo, 100)).toBe(0)
	end
)

test("止めの一撃まで当てた首領戦の記録の damage は、首領の最大の体力と同じ", function()
	local shuryo = Jonin.new(entry("ShikenShuryo", true), { x = 0, z = 0 })
	local max = shuryo.stats.MaxHealth
	local kiroku = Shuryosen.new(0)
	-- 1撃 500 の威力（防御で軽減しても体力を割り切れない）で倒れるまで当てる。最後の一撃は残りの体力より大きい
	local power = 500
	expect(max % Stats.damage(1, power, shuryo.stats.Defense) ~= 0).toBe(true)
	local count = 0
	while not Jonin.isDefeated(shuryo) and count < 100 do
		local amount = Jonin.damageOf(shuryo, power)
		Jonin.setHealth(shuryo, shuryo.health - amount)
		Shuryosen.hit(kiroku, 1, amount, true)
		count += 1
	end
	expect(Jonin.isDefeated(shuryo)).toBe(true)
	expect(kiroku.hits).toBe(count)
	expect(kiroku.damage).toBeNear(max)
end)

test("味方軍の上忍と首領は、体力・攻撃・防御に味方軍の倍率を掛ける", function()
	local scale = Config.Stats.MikatagunScale
	local mikata = Jonin.new(
		{ id = "ShikenJonin3", gun = "Mikatagun", butai = "Mikata1", shuryo = false, kyoten = "Nishi" },
		{ x = 0, z = 0 }
	)
	expect(mikata.stats.MaxHealth).toBeNear(Config.Stats.Jonin.MaxHealth * scale)
	expect(mikata.health).toBe(mikata.stats.MaxHealth)
	expect(mikata.stats.Attack).toBeNear(Config.Stats.Jonin.Attack * scale)
	expect(mikata.stats.Defense).toBeNear(Config.Stats.Jonin.Defense * scale)
	expect(mikata.stats.WalkSpeed).toBe(Config.Stats.Jonin.WalkSpeed)

	local hayate = Jonin.new(
		{ id = "Hayate", gun = "Mikatagun", butai = nil, shuryo = true, kyoten = "MikataHonjin" },
		{ x = 0, z = 0 }
	)
	expect(hayate.stats.MaxHealth).toBeNear(Config.Stats.Shuryo.MaxHealth * scale)
	expect(#Jonin.modifiersOf("Tekigun")).toBe(0)
end)

test(
	"支配エリアの中では攻撃と防御が上がり、外へ出ると戻る。体力はそのまま",
	function()
		local area = Config.ShihaiArea
		local jonin = Jonin.new(entry("ShikenJonin1", false), { x = 0, z = 0 })
		Jonin.setHealth(jonin, 300)
		expect(jonin.shihaiArea).toBe(false)
		expect(Jonin.setShihaiArea(jonin, true)).toBe(true)
		expect(jonin.stats.Attack).toBeNear(Config.Stats.Jonin.Attack * area.Attack)
		expect(jonin.stats.Defense).toBeNear(Config.Stats.Jonin.Defense * area.Defense)
		expect(jonin.stats.MaxHealth).toBe(Config.Stats.Jonin.MaxHealth)
		expect(jonin.health).toBe(300)
		expect(Jonin.setShihaiArea(jonin, true)).toBe(false)
		expect(Jonin.setShihaiArea(jonin, false)).toBe(true)
		expect(jonin.stats.Attack).toBe(Config.Stats.Jonin.Attack)
		expect(jonin.stats.Defense).toBe(Config.Stats.Jonin.Defense)
	end
)

test("味方軍の上忍は、味方軍の倍率に支配エリアの倍率を重ねる", function()
	local mikata = Jonin.new(
		{ id = "ShikenJonin3", gun = "Mikatagun", butai = "Mikata1", shuryo = false, kyoten = "Nishi" },
		{ x = 0, z = 0 }
	)
	Jonin.setShihaiArea(mikata, true)
	local scale = Config.Stats.MikatagunScale
	expect(mikata.stats.Attack).toBeNear(Config.Stats.Jonin.Attack * scale * Config.ShihaiArea.Attack)
	expect(mikata.stats.MaxHealth).toBeNear(Config.Stats.Jonin.MaxHealth * scale)
end)

test(
	"敵軍の上忍と首領は、出撃したときの人数で体力の最大が上がり、体力は最大から始まる",
	function()
		local scale = Config.PartySize.JoninHealth[4]
		local jonin = Jonin.new(entry("ShikenJonin1", false), { x = 0, z = 0 }, 4)
		expect(jonin.stats.MaxHealth).toBeNear(Config.Stats.Jonin.MaxHealth * scale)
		expect(jonin.health).toBe(jonin.stats.MaxHealth)
		expect(jonin.stats.Attack).toBe(Config.Stats.Jonin.Attack)
		local shuryo = Jonin.new(entry("ShikenShuryo", true), { x = 0, z = 0 }, 4)
		expect(shuryo.stats.MaxHealth).toBeNear(Config.Stats.Shuryo.MaxHealth * scale)
		-- 支配エリアで能力値を求め直しても、人数による体力は残る
		Jonin.setShihaiArea(jonin, true)
		expect(jonin.stats.MaxHealth).toBeNear(Config.Stats.Jonin.MaxHealth * scale)
	end
)

test(
	"首領の強さの組はステージから引く。伊賀2 の同行するハヤテの体力の上限は 756（令たち 600 の 1.26 倍）で、ほかのステージのハヤテは変わらない（#228）。敵軍の名前のある首領は既定の組（#483）",
	function()
		local scale = Config.Stats.MikatagunScale
		local shuryoMax = Config.Stats.Shuryo.MaxHealth
		for stageId, stage in Stages.definitions do
			local haichi = Haichi.get(stageId)
			if not haichi then
				continue
			end
			-- ステージに書いた組は Config の表にある
			for _, kumi in (stage.shuryoTsuyosa or {}) :: { [string]: string } do
				expect(Config.Stats.TsuyosaKumi[kumi] ~= nil).toBe(true)
			end
			for _, e in Jonin.entriesOf(haichi, stage) do
				if not e.shuryo then
					continue
				end
				local shuryo = Jonin.new(e, { x = 0, z = 0 })
				if stageId == "Iga2Shin" and e.gun == "Mikatagun" then
					expect(e.id).toBe("Hayate")
					expect(e.tsuyosa).toBe("Doko")
					expect(shuryo.stats.MaxHealth).toBeNear(756, 1e-9)
					expect(shuryo.health).toBe(shuryo.stats.MaxHealth)
					-- 付いてくる人物より少し強い（本人 2026-12-02）。攻撃と防御は首領のまま
					local hito = Config.Tsuiju.Tairyoku.Max
					expect(shuryo.stats.MaxHealth > hito and shuryo.stats.MaxHealth < hito * 1.5).toBe(true)
					expect(shuryo.stats.Attack).toBeNear(Config.Stats.Shuryo.Attack * scale, 1e-9)
					expect(shuryo.stats.Defense).toBeNear(Config.Stats.Shuryo.Defense * scale, 1e-9)
					-- 組は配置の組として残り、求め直しても戻らない（setTsuyosa の nil）
					Jonin.setTsuyosa(shuryo, nil)
					expect(shuryo.stats.MaxHealth).toBeNear(756, 1e-9)
				elseif e.gun == "Tekigun" and not Characters.yakuKa(e.id) then
					-- 敵軍の名前のある首領（伊賀1 のアトザ・伊賀3 の岩爺・伊賀4 の孫市）は、ステージに書かなくても既定の組
					-- （Stats 節の TsuyosaKihon。#483）で全体に 1.2 倍速い（#426）。体力・攻撃・防御・攻撃の速さは首領のままで、
					-- 移動だけが 1.2 倍（型の速さと間隔は能力値でない。KataHayasa.spec.luau）
					expect({ stageId, e.id, e.tsuyosa } :: { any }).toEqual({ stageId, e.id, "Binsoku" } :: { any })
					expect(shuryo.stats.MaxHealth).toBeNear(shuryoMax, 1e-9)
					expect(shuryo.stats.Attack).toBeNear(Config.Stats.Shuryo.Attack, 1e-9)
					expect(shuryo.stats.Defense).toBeNear(Config.Stats.Shuryo.Defense, 1e-9)
					expect(shuryo.stats.AttackSpeed).toBeNear(Config.Stats.Shuryo.AttackSpeed, 1e-9)
					expect(shuryo.stats.WalkSpeed).toBeNear(Config.Stats.Shuryo.WalkSpeed * 1.2, 1e-9)
				else
					expect(e.tsuyosa).toBe(nil)
					expect(shuryo.stats.MaxHealth).toBeNear(
						shuryoMax * (if e.gun == "Mikatagun" then scale else 1),
						1e-9
					)
				end
			end
		end
	end
)

test("味方軍の上忍と首領は人数で体力が変わらない", function()
	local mikata = Jonin.new(
		{ id = "Hayate", gun = "Mikatagun", butai = nil, shuryo = true, kyoten = "MikataHonjin" },
		{ x = 0, z = 0 },
		4
	)
	expect(mikata.stats.MaxHealth).toBeNear(Config.Stats.Shuryo.MaxHealth * Config.Stats.MikatagunScale)
end)

test(
	"秘計の効果の補正は足すと能力値に掛かり、外すと戻る。支配エリアの補正とも重なる",
	function()
		local jonin = Jonin.new(entry("ShikenJonin1", false), { x = 0, z = 0 })
		Jonin.setHealth(jonin, 300)
		Jonin.setHikeiHosei(jonin, "Kishinka", Kishinka.modifiers())
		expect(jonin.stats.Attack).toBeNear(Config.Stats.Jonin.Attack * Config.Kishinka.Attack)
		expect(jonin.stats.Defense).toBeNear(Config.Stats.Jonin.Defense * Config.Kishinka.Defense)
		expect(jonin.stats.MaxHealth).toBe(Config.Stats.Jonin.MaxHealth)
		expect(jonin.health).toBe(300)

		Jonin.setShihaiArea(jonin, true)
		expect(jonin.stats.Attack).toBeNear(
			Config.Stats.Jonin.Attack * Config.ShihaiArea.Attack * Config.Kishinka.Attack
		)
		Jonin.setShihaiArea(jonin, false)
		expect(jonin.stats.Attack).toBeNear(Config.Stats.Jonin.Attack * Config.Kishinka.Attack)

		Jonin.setHikeiHosei(jonin, "Kishinka", nil)
		expect(jonin.stats.Attack).toBe(Config.Stats.Jonin.Attack)
		expect(jonin.stats.Defense).toBe(Config.Stats.Jonin.Defense)
		expect(jonin.hikeiHosei.Kishinka).toBe(nil)
	end
)

test(
	"目的地へまっすぐ歩いた位置を返し、目的地の手前で止まるまでは着いていない",
	function()
		local position, arrived = Jonin.approach({ x = 0, z = 0 }, { x = 30, z = 40 }, 7, 6)
		expect(position.x).toBeNear(4.2)
		expect(position.z).toBeNear(5.6)
		expect(arrived).toBe(false)
	end
)

test("目的地から止まる距離のところで止まり、着いたと返す", function()
	local position, arrived = Jonin.approach({ x = -3010, z = 0 }, { x = -3000, z = 0 }, 7, 6)
	expect(position.x).toBeNear(-3006)
	expect(position.z).toBeNear(0)
	expect(arrived).toBe(true)
	-- ちょうど届く距離でも着いたと返す
	local exact, exactArrived = Jonin.approach({ x = 0, z = 0 }, { x = 13, z = 0 }, 7, 6)
	expect(exact.x).toBeNear(7)
	expect(exactArrived).toBe(true)
end)

test(
	"もう止まる距離の内にいれば動かずに着いたと返し、引数の表は書き換えない",
	function()
		local start = { x = 1, z = 2 }
		local target = { x = 4, z = 6 }
		local position, arrived = Jonin.approach(start, target, 7, 6)
		expect(position).toEqual({ x = 1, z = 2 })
		expect(arrived).toBe(true)
		expect(start).toEqual({ x = 1, z = 2 })
		expect(target).toEqual({ x = 4, z = 6 })
		local same, sameArrived = Jonin.approach({ x = 0, z = 0 }, { x = 0, z = 0 }, 7, 0)
		expect(same).toEqual({ x = 0, z = 0 })
		expect(sameArrived).toBe(true)
	end
)

test("歩く距離が 0 以下なら動かない", function()
	local position, arrived = Jonin.approach({ x = 0, z = 0 }, { x = 100, z = 0 }, 0, 6)
	expect(position).toEqual({ x = 0, z = 0 })
	expect(arrived).toBe(false)
	local back = Jonin.approach({ x = 0, z = 0 }, { x = 100, z = 0 }, -5, 6)
	expect(back).toEqual({ x = 0, z = 0 })
end)

-- 戦場の上忍と首領の名前（#119 の PM判断 10/21 19:42）
test(
	"どのステージでも、上忍と首領の名前は重ならず、首領と上忍を取り違えず、率いる部隊の名前と同じ上忍を指す",
	function()
		local namesOf: { [string]: { string } } = {}
		local stageIds = {}
		for stageId in Haichi.definitions do
			table.insert(stageIds, stageId)
		end
		table.sort(stageIds)
		for _, stageId in stageIds do
			local haichi = Haichi.get(stageId) :: Haichi.Haichi
			local stage = Stages.get(stageId) :: Stages.Stage
			local butaiOf: { [string]: Haichi.Butai } = {}
			for _, butai in haichi.butai do
				butaiOf[butai.id] = butai
			end
			local names = {}
			local seen: { [string]: string } = {}
			for _, item in Jonin.entriesOf(haichi, stage) do
				local jonin = Jonin.new(item, { x = 0, z = 0 })
				local name = jonin.displayName
				expect(name).toBe(Characters.senjoNameOf(item.id, item.gun, item.shuryo))
				-- 同じ名前でよいのは、同じ人物の別の出会いだけ（#195。七の砦の岩爺は五の砦の岩爺と同じ人物）
				if seen[name] and Characters.honninOf(seen[name]) ~= Characters.honninOf(item.id) then
					error(`{stageId}: {item.id} と {seen[name]} の名前がどちらも「{name}」`)
				end
				seen[name] = item.id
				table.insert(names, name)
				-- 首領の名前だけに「首領」がある（上忍の名前は「カルマ」「上忍3」）
				local hasShuryo = string.find(name, "首領", 1, true) ~= nil
				if hasShuryo ~= item.shuryo then
					error(`{stageId}: {item.id} の「{name}」で首領と上忍を取り違える`)
				end
				-- 部隊の表示名は、ButaiService と同じく部隊の軍で決めた名前そのもの（上忍と同じ名前。#119 の PM判断 2026-10-29 で「の部隊」を付けない）
				local butai = if item.butai then butaiOf[item.butai] else nil
				if butai then
					local butaiName = ButaiJotai.nameOf(
						butai.id,
						Characters.senjoNameOf(butai.jonin :: string, butai.gun, false),
						false,
						nil
					)
					expect(butaiName).toBe(name)
				end
			end
			namesOf[stageId] = names
		end
		local iga1 = {
			"上忍3",
			"上忍6",
			"アウン",
			"カルマ",
			"上忍4",
			"味方首領 ハヤテ",
			"敵首領 アトザ",
		}
		expect(namesOf.Iga1).toEqual(iga1)
		expect(namesOf.Iga1Gundan).toEqual(iga1)
		expect(namesOf.Test).toEqual({ "上忍3", "上忍1", "上忍2", "味方首領 ハヤテ", "敵首領" })
		expect(namesOf.Iga1Haiboku).toEqual({
			"上忍3",
			"上忍1",
			"上忍2",
			"上忍4",
			"上忍5",
			"味方首領 ハヤテ",
			"敵首領",
		})
	end
)

-- 名前を出す Roblox 側の処理（Lune で動かせない部分）が、上忍のデータの名前をそのまま使い、表記を重ねて足さないか。
-- サービスの書き方を読んで確かめる
test(
	"名札・部隊名・ミニマップの上忍・秘計の知らせは上忍のデータの名前をそのまま出し、プレイヤーの名前と名札には表記を付けない",
	function()
		local function sourceOf(path: string): string
			local source = testkit.readFile(path)
			if not source then
				error(`{path} が読めない`)
			end
			return source :: string
		end
		local wants = {
			-- 画面へ送る名前は、上忍のデータの名前の符号（displayFugo。読む画面が今の言語の名前にする。#392）。
			-- ワールドの名札（#91）は、個体を出すたびに上忍のデータの名前を書く
			["src/server/Services/JoninKotaiService.luau"] = { "Appearance.setNameTagText(model, jonin.displayFugo)" },
			-- 部隊名（交戦の相手と迎え撃つ相手の名前にもなる）は、部隊の軍で同じ規則から決める
			["src/server/Services/ButaiService.luau"] = { "Characters.senjoFugoOf(spec.jonin, spec.gun, false)" },
			-- ミニマップの部隊を失った上忍の詳細が読む名前（将の Attribute を書く 1 つの入口 kakuSho へ、上忍のデータの名前を渡す。#216）
			["src/server/Services/JoninService.luau"] = {
				"\t\tjonin.id,\n\t\tjonin.displayFugo,\n",
				'instance:SetAttribute("DisplayName", displayName)',
			},
			-- 秘計の知らせの使い手の名前。プレイヤーは表示名のまま。上忍と首領は、送る時に上忍のデータの名前の符号へ替える
			["src/server/Services/HikeiService.luau"] = {
				"return if jonin then jonin.displayName else user",
				"name = jonin.displayName,",
				"name = player.DisplayName,",
				"notice.userName = jonin.displayFugo",
			},
		}
		for path, lines in wants do
			local source = sourceOf(path)
			for _, line in lines do
				if not string.find(source, line, 1, true) then
					error(`{path} に「{line}」が無い`)
				end
			end
		end
		-- 規則を呼ぶのは上忍のデータと部隊名の2か所だけ（出来上がった名前に重ねて足さない）
		for _, path in
			{
				"src/server/Services/JoninKotaiService.luau",
				"src/server/Services/JoninService.luau",
				"src/server/Services/HikeiService.luau",
				"src/shared/Appearance.luau",
				"src/shared/ButaiJotai.luau",
				"src/shared/HikeiNotice.luau",
				"src/client/Controllers/MinimapController.luau",
				"src/client/Controllers/HikeiNoticeController.luau",
			}
		do
			local source = sourceOf(path)
			if string.find(source, "senjoNameOf(", 1, true) or string.find(source, "senjoFugoOf(", 1, true) then
				error(
					`{path} が戦場の名前の規則を呼んでいる（名前は上忍のデータか部隊の表示名から読む）`
				)
			end
		end
		-- 操作キャラクターの見た目（applyToCharacter）は名札の文を替えない（プレイヤーの名札はキャラクターの表示名）
		local appearance = sourceOf("src/shared/Appearance.luau")
		local applyStart = string.find(appearance, "function Appearance.applyToCharacter", 1, true)
		expect(applyStart ~= nil).toBe(true)
		if string.find(string.sub(appearance, applyStart :: number), "setNameTagText", 1, true) then
			error("Appearance.applyToCharacter が名札の文を替えている")
		end
		-- ロビーの体だけプレイヤーの名前にする（戦場へ出した体はキャラクターの表示名のまま。#77）
		local playerService = sourceOf("src/server/Services/PlayerService.luau")
		local lobbyName =
			string.find(playerService, "Appearance.setNameTagText(character, player.DisplayName)", 1, true)
		expect(lobbyName ~= nil).toBe(true)
		expect(string.find(playerService, "if not onField[player] then", 1, true) ~= nil).toBe(true)
		expect(string.find(playerService, "onField[player] = true", 1, true) ~= nil).toBe(true)
	end
)

test(
	"強さの組は配置の部隊から引く。伊賀2 の追手の 5 隊の将は追手の組で、最初の出会いと七の砦の咲耶・狐白は既定の組（#232 #483）",
	function()
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local stage = Stages.get("Iga2Shin") :: Stages.Stage
		local kumiOf: { [string]: string } = {}
		local iru: { [string]: boolean } = {}
		for _, e in Jonin.entriesOf(haichi, stage) do
			iru[e.id] = true
			if e.tsuyosa then
				kumiOf[e.id] = e.tsuyosa
			end
		end
		-- 部隊に組を書かない名前のある敵将は既定の組（Stats 節の TsuyosaKihon。#483）。護衛・近習は名前の無い役で組が無い
		local kihon = Config.Stats.TsuyosaKihon
		expect(kumiOf).toEqual({
			KariOite1 = "Oite",
			KariOite2 = "Oite",
			KariOite3 = "Oite",
			KariMugen1 = "Oite",
			KariMugen2 = "Oite",
			KariSakuya = kihon,
			KariKohaku = kihon,
			KariGanzi = kihon,
			KariGanziAto = kihon,
			KariSakuyaAto = kihon,
			KariKohakuAto = kihon,
			KariGanziGen1 = kihon,
			KariGanziGen2 = kihon,
			KariGanziGen3 = kihon,
			-- 同行する首領の組（ステージの shuryoTsuyosa。#228）
			Hayate = "Doko",
		})
		for _, id in
			{ "KariSakuya", "KariKohaku", "KariSakuyaAto", "KariKohakuAto", "KariGanzi", "KariGoei1", "KariGoei2" }
		do
			expect(iru[id]).toBe(true)
		end
		-- サーバーは、加勢の上忍を足した配置から顔ぶれを作る（JoninService。KaseiJonin.haichiOf）。1 人でも 2 人以上でも、
		-- 追手の組はそのまま届き、加勢の上忍には組が無い
		for ninzu = 1, Config.Party.MaxMembers do
			local kasei: { [string]: string } = {}
			for _, e in Jonin.entriesOf(KaseiJonin.haichiOf(haichi, ninzu, nil, stage), stage) do
				if e.tsuyosa then
					kasei[e.id] = e.tsuyosa
				end
			end
			expect(kasei).toEqual(kumiOf)
		end
		-- 組の無い部隊の将は 1 倍、追手の組の将は攻撃と体力が 1.5 倍（防御・移動・攻撃の速さは同じ）
		local futsu = Jonin.new(
			{ id = "KariSakuya", gun = "Tekigun", butai = "TekiSakuya", shuryo = false, kyoten = "Toride2" },
			{ x = 0, z = 0 }
		)
		local oite = Jonin.new({
			id = "KariOite1",
			gun = "Tekigun",
			butai = "TekiOite1",
			shuryo = false,
			kyoten = "Toride1",
			tsuyosa = "Oite",
		}, { x = 0, z = 0 })
		expect(futsu.tsuyosa).toBe(nil)
		expect(futsu.stats).toEqual(Config.Stats.Jonin)
		expect(oite.tsuyosa).toBe("Oite")
		expect(oite.stats.MaxHealth).toBeNear(futsu.stats.MaxHealth * 1.5, 1e-9)
		expect(oite.health).toBe(oite.stats.MaxHealth)
		expect(oite.stats.Attack).toBeNear(futsu.stats.Attack * 1.5, 1e-9)
		expect(oite.stats.Defense).toBe(futsu.stats.Defense)
		expect(oite.stats.WalkSpeed).toBe(futsu.stats.WalkSpeed)
		-- 人数による体力の調整とは掛け合わせる（3 人で 2 倍 × 1.5）
		local sannin = Jonin.new({
			id = "KariOite1",
			gun = "Tekigun",
			butai = "TekiOite1",
			shuryo = false,
			kyoten = "Toride1",
			tsuyosa = "Oite",
		}, { x = 0, z = 0 }, 3)
		expect(sannin.stats.MaxHealth).toBeNear(futsu.stats.MaxHealth * 1.5 * Config.PartySize.JoninHealth[3], 1e-9)
		-- 支配エリア・秘計で能力値を求め直しても、組の倍率は 1 回だけ（重ならない）
		Jonin.setShihaiArea(oite, true)
		Jonin.setShihaiArea(oite, false)
		Jonin.setHikeiHosei(oite, "Kishinka", Kishinka.modifiers())
		Jonin.setHikeiHosei(oite, "Kishinka", nil)
		expect(oite.stats.MaxHealth).toBeNear(futsu.stats.MaxHealth * 1.5, 1e-9)
		expect(oite.stats.Attack).toBeNear(futsu.stats.Attack * 1.5, 1e-9)
		expect(Jonin.kihonOf(oite)).toEqual(oite.stats)
	end
)

test(
	"出し直すたびに強さの組を置き換える。追手として何度出し直しても 1.5 倍は重ならず、組を渡さずに出せば配置の組へ戻る（#232）",
	function()
		-- 最初の出会いの咲耶（配置の部隊に組が無い）
		local sakuya = Jonin.new(
			{ id = "KariSakuya", gun = "Tekigun", butai = "TekiSakuya", shuryo = false, kyoten = "Toride2" },
			{ x = 0, z = 0 }
		)
		local moto = table.clone(sakuya.stats)
		-- 追手として出し直す: 倒れた後に組を渡し、求め直した最大から体力を戻す（JoninService.saiki と同じ順）
		for _ = 1, 3 do
			Jonin.setHealth(sakuya, 0)
			Jonin.setTsuyosa(sakuya, "Oite")
			Jonin.setHealth(sakuya, sakuya.stats.MaxHealth)
			expect(sakuya.tsuyosa).toBe("Oite")
			expect(sakuya.stats.MaxHealth).toBeNear(moto.MaxHealth * 1.5, 1e-9)
			expect(sakuya.stats.Attack).toBeNear(moto.Attack * 1.5, 1e-9)
			expect(sakuya.health).toBeNear(moto.MaxHealth * 1.5, 1e-9)
		end
		-- 次に追手でない形で出れば（組を渡さない再起）、配置の組（無い）へ戻る。体力は新しい最大までに収まる
		Jonin.setTsuyosa(sakuya, nil)
		expect(sakuya.tsuyosa).toBe(nil)
		expect(sakuya.stats).toEqual(moto)
		expect(sakuya.health).toBe(moto.MaxHealth)
		-- 配置の部隊に追手の組のある将は、組を渡さない再起でも追手の組のまま（一の砦の追手の再起）
		local oite = Jonin.new({
			id = "KariOite1",
			gun = "Tekigun",
			butai = "TekiOite1",
			shuryo = false,
			kyoten = "Toride1",
			tsuyosa = "Oite",
		}, { x = 0, z = 0 })
		Jonin.setHealth(oite, 0)
		Jonin.setTsuyosa(oite, nil)
		expect(oite.tsuyosa).toBe("Oite")
		expect(oite.stats.MaxHealth).toBeNear(moto.MaxHealth * 1.5, 1e-9)
		-- 表に無い組は 1 倍（配置と段の表の誤りは Haichi.validate と OiteMugen.check が見つける）
		Jonin.setTsuyosa(sakuya, "Inai")
		expect(sakuya.stats).toEqual(moto)
	end
)

test(
	"将の軍は、上忍・首領 → 付いてくる人物の登録 → プレイヤーのキャラクター → nil の順に引く（台詞の名前の色。#216）",
	function()
		-- 付いてくる人物は登録した軍（味方軍）。上忍・首領と同じ入口から引く
		expect(Jonin.gunJunOf(nil, "Mikatagun", nil)).toBe("Mikatagun")
		-- 同じ ID の首領がいる出撃（伊賀1 の敵首領のアトザ）は、首領の軍が先
		expect(Jonin.gunJunOf("Tekigun", "Mikatagun", "Mikatagun")).toBe("Tekigun")
		-- プレイヤーが使っているキャラクターは、将でも人物でもないときだけ。どれでもなければ nil（戦場にいない NPC）
		expect(Jonin.gunJunOf(nil, nil, "Mikatagun")).toBe("Mikatagun")
		expect(Jonin.gunJunOf(nil, nil, nil)).toBe(nil)
	end
)

test(
	"首領の格（体の反応の窓と吹き飛びの種類）は、役目が首領か、人物が首領の格か。伊賀1・伊賀2 の上忍と首領の格は前と同じで、変わるのは伊賀3 の部隊の将のアトザだけ（#243）",
	function()
		-- 役目が首領なら、どの人物でも首領の格。役目が上忍なら、人物の欄（キャラクターの定義表の shuryoKaku）で決まる
		expect(Jonin.shuryoKakuKa(entry("ShikenJonin1", true))).toBe(true)
		expect(Jonin.shuryoKakuKa(entry("ShikenJonin1", false))).toBe(false)
		expect(Jonin.shuryoKakuKa(entry("Atoza", false))).toBe(true)
		expect(Jonin.shuryoKakuKa(entry("Atoza", true))).toBe(true)
		expect(Jonin.shuryoKakuKa(entry("Nai", false))).toBe(false)
		-- 人物の欄があるのはアトザだけ（岩爺・咲耶の役には無い）
		local aru: { string } = {}
		for id, character in Characters.definitions do
			if character.shuryoKaku then
				table.insert(aru, id)
			end
			expect(Characters.shuryoKakuKa(id)).toBe(character.shuryoKaku == true)
		end
		-- 伊賀4（#362 #399）の連合軍の岩爺も首領の格（docs/map/iga-4.md。伊賀2・3 の岩爺の ID には無いまま）
		table.sort(aru)
		expect(aru).toEqual({ "Atoza", "KariGanziRen" })
		-- どのステージでも、格が役目（前の決まり）と違うのは、伊賀3 の味方の部隊の将のアトザだけ
		local chigau: { string } = {}
		for stageId, haichi in Haichi.definitions do
			local stage = Stages.get(stageId)
			if not stage then
				continue
			end
			for _, item in Jonin.entriesOf(haichi, stage) do
				if Jonin.shuryoKakuKa(item) ~= item.shuryo then
					table.insert(chigau, `{stageId}.{item.id}`)
				end
			end
		end
		-- 伊賀4（#362 #399）でも、部隊の将のアトザと岩爺は首領の格
		table.sort(chigau)
		expect(chigau).toEqual({ "Iga3.Atoza", "Iga4.Atoza", "Iga4.KariGanziRen" })
		-- 伊賀1 のアトザは敵軍の首領（役目で首領の格。前と同じ）
		local iga1 = Jonin.entriesOf(Haichi.get("Iga1") :: Haichi.Haichi, Stages.get("Iga1") :: Stages.Stage)
		local mita = false
		for _, item in iga1 do
			if item.id == "Atoza" then
				mita = true
				expect(item.shuryo).toBe(true)
				expect(Jonin.shuryoKakuKa(item)).toBe(true)
			end
		end
		expect(mita).toBe(true)
	end
)
