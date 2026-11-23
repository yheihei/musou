--!strict
local ActionState = require("./ActionState")
local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Kata = require("./Kata")
local GuardCounterJikan = require("./GuardCounterJikan")
local KogekiYotei = require("./KogekiYotei")
local Motions = require("./Motions")
local Stats = require("./Stats")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("待機と移動は Ninja パックの7種で、どれにも中のアニメーションがある", function()
	local count = 0
	for name, id in Motions.Locomotion :: any do
		count += 1
		expect(id > 0).toBe(true)
		expect(#Motions.LocomotionAnimations[name] > 0).toBe(true)
	end
	expect(count).toBe(7)
end)

test("武器種ごとの行動の項目は、Config の武器種と段の数に合っている", function()
	for bukishu, set in Config.Bukishu :: any do
		local motions = Motions.Bukishu[bukishu]
		expect(motions ~= nil).toBe(true)
		expect(#motions.Attack).toBe(#set.Attack)
		expect(#motions.ChargeKogeki).toBe(#set.ChargeKogeki)
	end
end)

test("奥義の項目は、操作キャラクターの奥義の ID と同じ", function()
	local expected: { [string]: boolean } = {}
	for _, character in Characters.definitions do
		if character.playable and character.ougi then
			expected[character.ougi] = true
		end
	end
	local actual: { [string]: boolean } = {}
	for id in Motions.Ougi do
		actual[id] = true
	end
	expect(actual).toEqual(expected)
end)

test("行動のモーションは武器種と行動と段で引き、無い項目は 0", function()
	expect(Motions.actionOf("Shuriken", "Attack", 3)).toBe(Motions.Bukishu.Shuriken.Attack[3])
	expect(Motions.actionOf("Katana", "Guard")).toBe(Motions.Bukishu.Katana.Guard)
	expect(Motions.actionOf("Katana", "Attack", 7)).toBe(0)
	expect(Motions.actionOf("Bow", "Attack", 1)).toBe(0)
	expect(Motions.actionOf("Shuriken", "Jump")).toBe(0)
end)

-- 一覧の set[key] を value に差し替えて fn を実行し、終わったら戻す
local function withMotion(set: { [any]: number }, key: any, value: number, fn: () -> ())
	local saved = set[key]
	set[key] = value
	local ok, err = pcall(fn :: () -> any)
	set[key] = saved
	if not ok then
		error(err, 0)
	end
end

-- 刃の骨の体の ID（BoneBukishu.Shuriken と BoneOugi.Katon。2026-10-30 に公開した）を 0 にした間だけ fn を流す。
-- ID が 0 のときの選び方（もう一方の体の ID に代えない・差し替えを使う）を確かめる用
local function withBoneCleared(fn: () -> ())
	local savedShuriken = Motions.BoneBukishu.Shuriken
	local savedKaton = Motions.BoneOugi.Katon
	local zero: any = {}
	for action, value in savedShuriken :: any do
		if type(value) == "table" then
			local list = {}
			for index in value do
				list[index] = 0
			end
			zero[action] = list
		else
			zero[action] = 0
		end
	end
	Motions.BoneBukishu.Shuriken = zero
	Motions.BoneOugi.Katon = 0
	local ok, err = pcall(fn :: () -> any)
	Motions.BoneBukishu.Shuriken = savedShuriken
	Motions.BoneOugi.Katon = savedKaton
	if not ok then
		error(err, 0)
	end
end

test("キャラクターの行動のモーションは武器種の項目から段で引く", function()
	withMotion(Motions.Bukishu.Katana.ChargeKogeki, 3, 111, function()
		expect(Motions.forAction("KanaOni", "ChargeKogeki", 3)).toBe(0)
		expect(Motions.forAction("Sekishusai", "ChargeKogeki", 3)).toBe(111)
		expect(Motions.forAction("Jin", "ChargeKogeki", 3)).toBe(Motions.Bukishu.Shuriken.ChargeKogeki[3])
	end)
	withMotion(Motions.Bukishu.Shuriken, "Guard", 222, function()
		expect(Motions.forAction("Jin", "Guard")).toBe(222)
	end)
	-- 酉花は毒の武器種の項目から引く（#141）
	withMotion(Motions.Bukishu.Doku, "Guard", 333, function()
		expect(Motions.forAction("Torika", "Guard")).toBe(333)
	end)
end)

test(
	"ガードカウンターは、どの武器種も専用の項目を流す（刀セットは通常攻撃の1段目を流用しない）",
	function()
		-- #56 の PM判断 2026-11-09「通常1段目の倍速流用を完成扱いしない」
		local katanaId = "Sekishusai"
		local katana = Motions.MeshySources.Bukishu.Katana.GuardCounter
		expect(katana.clip ~= (Motions.sourceForAction(katanaId, "Attack", 1) :: Motions.MeshySource).clip).toBe(true)
		expect(Motions.sourceForAction(katanaId, "GuardCounter")).toBe(katana)
		expect(Motions.actionLabelOf(katanaId, "GuardCounter")).toBe("Katana GuardCounter")
		expect(Motions.forAction(katanaId, "GuardCounter", nil, "Bone")).toBe(Motions.BoneClips[katana.clip])
		expect(Motions.forAction(katanaId, "GuardCounter", nil, "R15")).toBe(0)
		-- 金鬼は専用の 1224（同じクリップなので同じ ID）
		local zanbato = Motions.MeshySources.Bukishu.Zanbato.GuardCounter :: Motions.MeshySource
		expect(Motions.sourceForAction("KanaOni", "GuardCounter")).toBe(zanbato)
		expect(Motions.actionLabelOf("KanaOni", "GuardCounter")).toBe("Zanbato GuardCounter")
		expect(zanbato.clip).toBe(1224)
		expect(Motions.forAction("KanaOni", "GuardCounter", nil, "Bone")).toBe(Motions.BoneClips[zanbato.clip])
		expect(Motions.forAction("KanaOni", "GuardCounter", nil, "R15")).toBe(0)
		withMotion(Motions.Bukishu.Katana.Attack, 1, 101, function()
			expect(Motions.forAction("Sekishusai", "GuardCounter")).toBe(0)
		end)
		-- 手裏剣セット（刃）と毒の武器種（酉花）は専用の項目（#56 の PM判断 2026-10-31 09:24）
		for id, bukishu in { Jin = "Shuriken", Torika = "Doku" } do
			local senyo = Motions.MeshySources.Bukishu[bukishu].GuardCounter :: Motions.MeshySource
			expect(Motions.sourceForAction(id, "GuardCounter")).toBe(senyo)
			expect(Motions.actionLabelOf(id, "GuardCounter")).toBe(`{bukishu} GuardCounter`)
			for _, body in Motions.BODIES do
				expect(Motions.forAction(id, "GuardCounter", nil, body)).toBe(
					Motions.actionOf(bukishu, "GuardCounter", nil, body)
				)
			end
		end
		-- 骨の体は公開した写しの ID（刃は C6 と同じクリップなので同じ ID）。R15 の体はまだ 0 で、1段目の ID に代えない
		expect(Motions.forAction("Jin", "GuardCounter", nil, "Bone")).toBe(Motions.BoneBukishu.Shuriken.GuardCounter)
		expect(Motions.BoneBukishu.Shuriken.GuardCounter).toBe(Motions.BoneBukishu.Shuriken.ChargeKogeki[6])
		expect(Motions.Bukishu.Shuriken.GuardCounter).toBe(0)
		withMotion(Motions.Bukishu.Shuriken.Attack, 1, 101, function()
			expect(Motions.forAction("Torika", "GuardCounter", nil, "R15")).toBe(0)
		end)
		-- 段を添えても同じ項目。被弾の反応の優先度にはせず、くり返さない
		expect(Motions.forAction("Jin", "GuardCounter", 4, "Bone")).toBe(Motions.BoneBukishu.Shuriken.GuardCounter)
		expect(Motions.forAction("Sekishusai", "GuardCounter", 4, "Bone")).toBe(Motions.BoneClips[katana.clip])
		expect(Motions.priorityOf("GuardCounter")).toBe("Action")
		expect(Motions.isLooped("GuardCounter")).toBe(false)
	end
)

test(
	"手裏剣セットのガードカウンターは骨の体で専用の項目を流し、窓口の差し替えは専用の項目の鍵で効く",
	function()
		local senyo = Motions.MeshySources.Bukishu.Shuriken.GuardCounter
		local content, source = Motions.chooseAction(nil, "Jin", "GuardCounter", nil, "Bone")
		expect(content).toBe(`rbxassetid://{Motions.BoneBukishu.Shuriken.GuardCounter}`)
		expect(source).toBe(senyo)
		-- R15 の体（酉花）はまだ流さない
		expect((Motions.chooseAction(nil, "Torika", "GuardCounter", nil, "R15"))).toBe(nil)
		-- 窓口の SetMotion の項目は "Shuriken GuardCounter" と "Katana GuardCounter"。1段目の差し替えは反撃に効かない
		expect(Motions.isTestLabel("Shuriken GuardCounter")).toBe(true)
		expect(Motions.isTestLabel("Katana GuardCounter")).toBe(true)
		local tests: { [string]: Motions.MotionTest } = {
			["Shuriken GuardCounter@Bone"] = { id = 5, from = 1.2, to = 1.95 },
			["Shuriken Attack 1@Bone"] = { id = 6 },
			["Katana Attack 1@Bone"] = { id = 7 },
		}
		local replaced, range = Motions.chooseAction(tests, "Jin", "GuardCounter", nil, "Bone")
		expect(replaced).toBe("rbxassetid://5")
		expect(range).toEqual({ clip = 0, from = 1.2, to = 1.95, strip = "xz" })
		expect((Motions.chooseAction(tests, "Sekishusai", "GuardCounter", nil, "Bone"))).toBe(
			`rbxassetid://{Motions.BoneBukishu.Katana.GuardCounter}`
		)
		-- 専用の項目のクリップは公開する一覧に入り、骨の体の ID も読み込みの先回りに入る（C6 と同じ ID なので1つだけ）
		expect(table.find(Motions.meshyClipIds(), 200) ~= nil).toBe(true)
		local ids = Motions.idsOf("Jin", "Bone")
		local count = 0
		for _, id in ids do
			if id == Motions.BoneBukishu.Shuriken.GuardCounter then
				count += 1
			end
		end
		expect(count).toBe(1)
	end
)

test("奥義のモーションはキャラクターの奥義の項目から引く", function()
	withMotion(Motions.Ougi, "Kinton", 333, function()
		expect(Motions.forAction("KanaOni", "Ougi")).toBe(333)
		expect(Motions.forAction("Sekishusai", "Ougi")).toBe(Motions.Ougi.MutoDori)
	end)
end)

test(
	"項目の無い行動と、武器種の無いキャラクターと、定義に無いキャラクターは 0",
	function()
		expect(Motions.forAction("Jin", "Jump")).toBe(0)
		expect(Motions.forAction("Hayate", "Attack", 1)).toBe(0)
		expect(Motions.forAction("Hayate", "Ougi")).toBe(0)
		expect(Motions.forAction("Nobody", "Attack", 1)).toBe(0)
	end
)

test(
	"型のモーションの項目は、Config の上忍と首領の型の ID と同じで、武器種の行動の項目を指す",
	function()
		local expected: { [string]: boolean } = {}
		for id in Config.Kata.Jonin do
			expected[id] = true
		end
		for id in Config.Kata.Shuryo do
			expected[id] = true
		end
		local actual: { [string]: boolean } = {}
		for id, entry in Motions.Kata do
			actual[id] = true
			local value = (Motions.Bukishu[Motions.KATA_BUKISHU] :: any)[entry.action]
			if type(value) == "table" then
				expect(entry.step ~= nil and value[entry.step] ~= nil).toBe(true)
			else
				expect(type(value)).toBe("number")
			end
		end
		expect(actual).toEqual(expected)
	end
)

test(
	"型のモーションは、武器種の決まっていない NPC は刀セットから、武器種のあるキャラクターはその武器種から引く",
	function()
		withMotion(Motions.Bukishu.Katana.ChargeKogeki, 6, 444, function()
			withMotion(Motions.Bukishu.Shuriken.ChargeKogeki, 6, 555, function()
				expect(Motions.forKata("ShikenShuryo", "Daichiwari")).toBe(444)
				expect(Motions.forKata("Nobody", "Daichiwari")).toBe(444)
				expect(Motions.forKata("Jin", "Daichiwari")).toBe(555)
			end)
		end)
		expect(Motions.forKata("ShikenShuryo", "Nai")).toBe(0)
	end
)

test("キャラクターのモーションの ID を重なりなく並べ、0 は含めない", function()
	withMotion(Motions.Bukishu.Katana.Attack, 1, 20, function()
		withMotion(Motions.Bukishu.Katana.Attack, 2, 20, function()
			withMotion(Motions.Bukishu.Katana, "Down", 10, function()
				withMotion(Motions.Ougi, "MutoDori", 30, function()
					expect(Motions.idsOf("Sekishusai")).toEqual({ 10, 20, 30 })
					expect(Motions.idsOf("KanaOni")).toEqual({})
					expect(Motions.idsOf("Jin")).toEqual({})
				end)
			end)
		end)
	end)
end)

test(
	"骨の体は、どの武器種も防御・被弾・回避・起き上がりの ID を持ち、奥義も 4 本とも持つ（#121）",
	function()
		local bukishu = Motions.BoneBukishu :: { [string]: { [string]: any } }
		for _, set in { "Shuriken", "Doku", "Katana", "Zanbato" } do
			for _, action in { "Guard", "GuardHit", "GuardCounter", "KinkyuKaihi", "Flinch", "Down", "GetUp" } do
				expect(bukishu[set][action] > 0).toBe(true)
			end
		end
		for _, ougi in { "Katon", "PoisonShuriken", "MutoDori", "Kinton" } do
			expect(Motions.BoneOugi[ougi] > 0).toBe(true)
		end
		-- 刀と斬馬刀は、防御と受けが別の本（石舟斎 1122・1123、金鬼 1222・1223）で、回避とひるみは同じ本を使う
		expect(bukishu.Katana.Guard ~= bukishu.Zanbato.Guard).toBe(true)
		expect(bukishu.Katana.GuardHit ~= bukishu.Zanbato.GuardHit).toBe(true)
		expect(bukishu.Katana.KinkyuKaihi).toBe(bukishu.Zanbato.KinkyuKaihi)
		expect(bukishu.Katana.Flinch).toBe(bukishu.Zanbato.Flinch)
	end
)

test("被弾の反応は攻撃より上の優先度で重ね、ガードだけをくり返す", function()
	for _, action in { "Flinch", "Down", "GetUp", "GuardHit" } do
		expect(Motions.priorityOf(action)).toBe("Action2")
	end
	for _, action in { "Attack", "ChargeKogeki", "Guard", "KinkyuKaihi", "Ougi" } do
		expect(Motions.priorityOf(action)).toBe("Action")
		expect(Motions.isLooped(action)).toBe(action == "Guard")
	end
end)

test(
	"行動のトラックは、前の行動のトラックでない1本目を選び、無ければ nil（もう1本読み込む）",
	function()
		local a, b, c = {}, {}, {}
		expect(Motions.reusableTrackOf({}, nil)).toBe(nil)
		expect(Motions.reusableTrackOf({ a }, nil)).toBe(a)
		expect(Motions.reusableTrackOf({ a }, a)).toBe(nil)
		expect(Motions.reusableTrackOf({ a, b }, a)).toBe(b)
		expect(Motions.reusableTrackOf({ a, b }, b)).toBe(a)
		expect(Motions.reusableTrackOf({ a, b }, c)).toBe(a)
	end
)

test(
	"消えかけのトラック（止めたが重みが残る）は使い回さず、手裏剣セットの C6 → ガード → 反撃は C6 と別のトラックで流す（#56）",
	function()
		local a, b, guard = {}, {}, {}
		local kiekake: { [any]: boolean } = { [a] = true }
		local function nokotteiru(track: any): boolean
			return kiekake[track] == true
		end
		expect(Motions.reusableTrackOf({ a }, guard, nokotteiru)).toBe(nil)
		expect(Motions.reusableTrackOf({ a, b }, guard, nokotteiru)).toBe(b)
		expect(Motions.reusableTrackOf({ a, b }, b, nokotteiru)).toBe(nil)
		-- 消えきったら使い回す
		kiekake[a] = nil
		expect(Motions.reusableTrackOf({ a, b }, guard, nokotteiru)).toBe(a)
		-- C6 と反撃は同じクリップ（id200）で、間のガードは別のクリップ
		local c6 = Motions.sourceForAction("Jin", "ChargeKogeki", 6) :: Motions.MeshySource
		local counter = Motions.sourceForAction("Jin", "GuardCounter") :: Motions.MeshySource
		local guardSource = Motions.sourceForAction("Jin", "Guard") :: Motions.MeshySource
		expect(counter.clip).toBe(c6.clip)
		expect(guardSource.clip ~= c6.clip).toBe(true)
	end
)

test(
	"同じクリップの項目の行動が続くとき（刀セットのガードカウンターの後の1段目、ガードで受け直した硬直）は、前の行動と別のトラックで流し、1つの ID に2本まで読み込む",
	function()
		-- 公開すると同じクリップの項目には同じ ID が入るので、クリップの番号を ID の代わりにして、MotionController の選び方をまねる
		local function nagasu(characterId: string, actions: { { any } }): ({ any }, { [number]: { any } })
			local loaded: { [number]: { any } } = {}
			local played = {}
			local previous: any = nil
			for _, entry in actions do
				local source = Motions.sourceForAction(characterId, entry[1], entry[2]) :: Motions.MeshySource
				local list = loaded[source.clip] or {}
				loaded[source.clip] = list
				local track = Motions.reusableTrackOf(list, previous)
				if not track then
					track = { clip = source.clip }
					table.insert(list, track)
				end
				expect(track ~= previous).toBe(true)
				table.insert(played, track)
				previous = track
			end
			return played, loaded
		end
		-- 反撃の後に先行入力の1段目が続いても別のトラックで流す。
		-- 手裏剣セットの反撃は専用の項目（1段目と別のクリップ）。反撃の後にガードへ戻っても、構えのトラックを流し直す
		for _, characterId in { "Jin", "Sekishusai", "KanaOni" } do
			local counter = nagasu(characterId, { { "Guard" }, { "GuardCounter" }, { "Attack", 1 } })
			expect(counter[2] ~= counter[3]).toBe(true)
			local modori = nagasu(characterId, { { "Guard" }, { "GuardCounter" }, { "Guard" } })
			expect(modori[3]).toBe(modori[1])
			expect(modori[2] ~= modori[3]).toBe(true)
			-- ガードを押したまま正面で受け直すと、ガードで受けた硬直が続けて始まる（#56）。受け直しも前の硬直から重ねて移る
			local ukenaoshi = nagasu(characterId, { { "Guard" }, { "GuardHit" }, { "GuardHit" }, { "GuardHit" } })
			expect(ukenaoshi[2] ~= ukenaoshi[3]).toBe(true)
			expect(ukenaoshi[4]).toBe(ukenaoshi[2])
		end
	end
)

test("再生の速さはモーションの長さを行動の長さで割ったもの", function()
	expect(Motions.playbackSpeed(1.2, 0.3)).toBeNear(4)
	expect(Motions.playbackSpeed(0.5, 1)).toBeNear(0.5)
end)

test("長さの分からないモーションと終わりの無い行動は等速", function()
	expect(Motions.playbackSpeed(0, 0.3)).toBe(1)
	expect(Motions.playbackSpeed(1.2, nil)).toBe(1)
	expect(Motions.playbackSpeed(1.2, math.huge)).toBe(1)
	expect(Motions.playbackSpeed(1.2, 0)).toBe(1)
end)

test(
	"金鬼の1段目は石舟斎の1段目より長くかかる（攻撃の速さ 0.8 と、少し長い発生）",
	function()
		local function durationOf(bukishu: string, characterId: string): number
			local attackSpeed = (Stats.baseOf(characterId) :: Stats.Values).AttackSpeed
			local step = ((Config.Bukishu :: any)[bukishu] :: Config.BukishuDef).Attack[1]
			return ActionState.duration(ActionState.scale(step, attackSpeed))
		end
		expect(durationOf("Zanbato", "KanaOni") > durationOf("Katana", "Sekishusai")).toBe(true)
	end
)

test(
	"下忍のモーションの項目の並びは、Motions.Genin の項目と同じで、ID は 0 以上の整数",
	function()
		local expected: { [string]: boolean } = {}
		for item, id in Motions.Genin :: any do
			expected[item] = true
			expect(id >= 0 and id == math.floor(id)).toBe(true)
		end
		local actual: { [string]: boolean } = {}
		for _, item in Motions.GENIN_ITEMS do
			actual[item] = true
		end
		expect(actual).toEqual(expected)
		expect(#Motions.GENIN_ITEMS).toBe(8)
	end
)

test("下忍の待機と移動は、Ninja パックのアニメーション", function()
	local ninja: { [number]: boolean } = {}
	for _, ids in Motions.LocomotionAnimations do
		for _, id in ids do
			ninja[id] = true
		end
	end
	expect(ninja[Motions.Genin.Idle]).toBe(true)
	expect(ninja[Motions.Genin.Run]).toBe(true)
end)

test("下忍のモーションの ID は項目で引き、項目でなければ 0", function()
	expect(Motions.geninIdOf("Run")).toBe(Motions.Genin.Run)
	withMotion(Motions.Genin :: any, "Launch", 666, function()
		expect(Motions.geninIdOf("Launch")).toBe(666)
	end)
	expect(Motions.geninIdOf("Jump")).toBe(0)
	expect(Motions.isGeninItem("Knockback")).toBe(true)
	expect(Motions.isGeninItem("knockback")).toBe(false)
	expect(Motions.isGeninItem(3)).toBe(false)
end)

test(
	"下忍のモーションの ID は項目ごとに差し替えられ、項目でなければ差し替えない",
	function()
		withMotion(Motions.Genin :: any, "Attack", Motions.Genin.Attack, function()
			expect(Motions.setGeninId("Attack", 507770239)).toBe(true)
			expect(Motions.Genin.Attack).toBe(507770239)
			expect(Motions.geninIdOf("Attack")).toBe(507770239)
		end)
		Motions.GeninTests.Attack = nil
		expect(Motions.setGeninId("Jump", 1)).toBe(false)
		expect((Motions.Genin :: any).Jump).toBe(nil)
		expect(Motions.GeninTests.Jump).toBe(nil)
	end
)

test(
	"下忍のモーションは一時 ID にも差し替えられ、ID の差し替えで一時 ID は外れる",
	function()
		local temp = "f25413323a93d8928c155abc5c7b6abd"
		expect(Motions.isTempContent(temp)).toBe(true)
		expect(Motions.isTempContent("rbxtemp://12")).toBe(true)
		expect(Motions.isTempContent("f25413323a93d8928c155abc5c7b6ab")).toBe(false)
		expect(Motions.isTempContent("rbxassetid://12")).toBe(false)
		expect(Motions.isTempContent("rbxtemp://")).toBe(false)
		expect(Motions.isTempContent(12)).toBe(false)
		withMotion(Motions.Genin :: any, "Knockback", Motions.Genin.Knockback, function()
			expect(Motions.geninContentOf("Knockback")).toBe(nil)
			expect(Motions.setGeninContent("Knockback", temp, { clip = 0, from = 0.95, to = 1.25 })).toBe(true)
			expect(Motions.geninContentOf("Knockback")).toBe(temp)
			expect(Motions.geninSourceOf("Knockback")).toEqual({ clip = 0, from = 0.95, to = 1.25 })
			expect(Motions.geninIdOf("Knockback")).toBe(0)
			expect(Motions.setGeninId("Knockback", 507770677)).toBe(true)
			expect(Motions.geninContentOf("Knockback")).toBe("rbxassetid://507770677")
			expect(Motions.GeninTestContents.Knockback).toBe(nil)
		end)
		Motions.GeninTests.Knockback = nil
		expect(Motions.setGeninContent("Knockback", "rbxassetid://1")).toBe(false)
		expect(Motions.setGeninContent("Jump", temp)).toBe(false)
		expect(Motions.geninContentOf("Idle")).toBe(`rbxassetid://{Motions.Genin.Idle}`)
		expect(Motions.geninContentOf("Jump")).toBe(nil)
	end
)

test(
	"骨の体の下忍は、攻撃と被弾の反応に公開済みの刃の骨の体の写しを流し、待機と移動は R15 の体と同じ",
	function()
		local shuriken = Motions.BoneBukishu.Shuriken
		expect(Motions.geninIdOf("Attack", "Bone")).toBe(shuriken.Attack[1])
		expect(Motions.geninIdOf("Flinch", "Bone")).toBe(shuriken.Flinch)
		-- 吹き飛び・打ち上げ・倒れている間の写しは無いので、のけぞりで代える
		for _, item in { "Knockback", "Launch", "Down" } do
			expect(Motions.geninIdOf(item, "Bone")).toBe(shuriken.Flinch)
		end
		expect(Motions.geninIdOf("GetUp", "Bone")).toBe(shuriken.GetUp)
		expect(Motions.geninIdOf("Idle", "Bone")).toBe(Motions.Genin.Idle)
		expect(Motions.geninContentOf("Run", "Bone")).toBe(`rbxassetid://{Motions.Genin.Run}`)
		expect(Motions.geninIdOf("Jump", "Bone")).toBe(0)
		-- R15 の体は今までどおり
		expect(Motions.geninIdOf("Attack", "R15")).toBe(Motions.Genin.Attack)
		expect(Motions.geninSourceOf("GetUp", "R15")).toBe(Motions.MeshySources.Genin.GetUp)
		-- 区間は骨の体の区間。倒れている間はのけぞりの終わりの姿
		expect(Motions.geninSourceOf("Attack", "Bone")).toEqual({ clip = 219, from = 0.25, to = 0.8, strip = "xz" })
		-- 斬る瞬間に、id219 の右手が前を払う 0.5〜0.6 秒が来る
		local kiruKoma = (Motions.geninSourceOf("Attack", "Bone") :: any).from + Config.Genin.KiruMa
		expect(kiruKoma >= 0.5 and kiruKoma <= 0.6).toBe(true)
		expect(Motions.geninSourceOf("Attack", "R15")).toBe(Motions.MeshySources.Genin.Attack)
		expect(Motions.geninSourceOf("Down", "Bone")).toEqual({ clip = 179, from = 0.5, to = 0.6, strip = "xz" })
		expect(Motions.geninSourceOf("Idle", "Bone")).toBe(nil)
	end
)

test(
	"骨の体の下忍の ID は、同じクリップを同じ抜き方で公開した刃の骨の体の写し",
	function()
		local boneSlots: { [number]: Motions.MeshySlot } = {}
		for _, slot in Motions.meshySlots("Shuriken") do
			if slot.boneId and slot.boneId > 0 then
				boneSlots[slot.boneId] = slot
			end
		end
		for _, item in Motions.GENIN_ITEMS do
			if Motions.isGeninLocomotion(item) then
				continue
			end
			local id = Motions.geninIdOf(item, "Bone")
			local source = Motions.geninSourceOf(item, "Bone") :: Motions.MeshySource
			local slot = boneSlots[id]
			expect(slot ~= nil).toBe(true)
			expect(source.clip).toBe(slot.source.clip)
			expect(source.strip).toBe(slot.source.strip)
			local length = Motions.MeshyClips[source.clip].length
			expect(source.from >= 0 and source.to <= length and source.from < source.to).toBe(true)
		end
	end
)

test("窓口で差し替えた下忍の項目は、骨の体にも差し替えた ID と区間で流す", function()
	local temp = "f25413323a93d8928c155abc5c7b6abd"
	withMotion(Motions.Genin :: any, "Flinch", Motions.Genin.Flinch, function()
		expect(Motions.setGeninId("Flinch", 0)).toBe(true)
		expect(Motions.geninIdOf("Flinch", "Bone")).toBe(0)
		expect(Motions.geninContentOf("Flinch", "Bone")).toBe(nil)
		expect(Motions.geninSourceOf("Flinch", "Bone")).toBe(nil)
		expect(Motions.setGeninContent("Flinch", temp, { clip = 0, from = 0, to = 0.4, strip = "xz" })).toBe(true)
		expect(Motions.geninContentOf("Flinch", "Bone")).toBe(temp)
		expect(Motions.geninSourceOf("Flinch", "Bone")).toEqual({ clip = 0, from = 0, to = 0.4, strip = "xz" })
	end)
	Motions.GeninTests.Flinch = nil
	Motions.GeninTestContents.Flinch = nil
	expect(Motions.geninIdOf("Flinch", "Bone")).toBe(Motions.BoneBukishu.Shuriken.Flinch)
end)

test(
	"下忍のモーションは、待機・移動・攻撃・被弾の反応の順に上の優先度で重ね、待機と移動だけをくり返す",
	function()
		expect(Motions.geninPriorityOf("Idle")).toBe("Idle")
		expect(Motions.geninPriorityOf("Run")).toBe("Movement")
		expect(Motions.geninPriorityOf("Attack")).toBe("Action")
		for _, item in { "Flinch", "Knockback", "Launch", "Down", "GetUp" } do
			expect(Motions.geninPriorityOf(item)).toBe("Action2")
		end
		for _, item in Motions.GENIN_ITEMS do
			expect(Motions.isGeninLocomotion(item)).toBe(item == "Idle" or item == "Run")
		end
	end
)

test("下忍は速さが閾値を超えたら移動、閾値以下なら待機のモーションにする", function()
	expect(Motions.geninLocomotionOf(nil, 12, 0, 1, 0.3)).toBe("Run")
	expect(Motions.geninLocomotionOf("Idle", 1.5, 0, 1, 0.3)).toBe("Run")
	expect(Motions.geninLocomotionOf(nil, 0, 0, 1, 0.3)).toBe("Idle")
	expect(Motions.geninLocomotionOf("Idle", 1, 5, 1, 0.3)).toBe("Idle")
end)

test("移動のモーションの下忍は、止まってから決めた秒数たつまで移動のまま", function()
	expect(Motions.geninLocomotionOf("Run", 0, 0, 1, 0.3)).toBe("Run")
	expect(Motions.geninLocomotionOf("Run", 0.5, 0.29, 1, 0.3)).toBe("Run")
	expect(Motions.geninLocomotionOf("Run", 0, 0.3, 1, 0.3)).toBe("Idle")
	-- 待機の下忍は、止まっている秒数によらず待機のまま
	expect(Motions.geninLocomotionOf("Idle", 0, 0, 1, 0.3)).toBe("Idle")
end)

test(
	"移動のモーションは、歩く速さと等速の速さの比で流し、速さが無ければ等速",
	function()
		expect(Motions.geninRunPlaybackOf(12, 16)).toBeNear(0.75)
		expect(Motions.geninRunPlaybackOf(24, 16)).toBeNear(1.5)
		expect(Motions.geninRunPlaybackOf(0, 16)).toBe(1)
		expect(Motions.geninRunPlaybackOf(12, 0)).toBe(1)
	end
)

test(
	"被弾の反応のモーションは反応の状態から引き、打ち上げで飛んでいれば打ち上げ、ほかの飛び方は吹き飛び",
	function()
		expect(Motions.geninReactionOf("Flinch", nil)).toBe("Flinch")
		expect(Motions.geninReactionOf("Air", "Knockback")).toBe("Knockback")
		expect(Motions.geninReactionOf("Air", "Launch")).toBe("Launch")
		expect(Motions.geninReactionOf("Air", nil)).toBe("Knockback")
		expect(Motions.geninReactionOf("Down", "Launch")).toBe("Down")
		for _, item in { "Taore", "TaoreChakuchi" } do
			expect(Motions.geninReactionOf("Down", nil, item)).toBe(item)
			expect(Motions.geninContentOf(item, "Bone")).toBe(`rbxassetid://{Motions.BoneClips[189]}`)
			expect(Motions.geninContentOf(item, "R15")).toBe(nil)
			expect(Motions.geninPriorityOf(item)).toBe("Action2")
			expect((Motions.geninSourceOf(item, "Bone") :: Motions.MeshySource).clip).toBe(189)
			expect((Config.EnemyReaction.TaoreByo[item] or 0) > 0).toBe(true)
		end
		expect(Motions.geninReactionOf("GetUp", nil)).toBe("GetUp")
		expect(Motions.geninReactionOf(nil, nil)).toBe(nil)
	end
)

test(
	"のけぞりと飛ぶ反応は状態が変わるたびに流し直し、ダウンと起き上がりと反応の終わりは種類が変わったときだけ",
	function()
		expect(Motions.geninReactionRestarts(nil, "Flinch")).toBe(true)
		expect(Motions.geninReactionRestarts("Flinch", "Flinch")).toBe(true)
		expect(Motions.geninReactionRestarts("Air", "Air")).toBe(true)
		expect(Motions.geninReactionRestarts("Down", "Air")).toBe(true)
		expect(Motions.geninReactionRestarts("Air", "Down")).toBe(true)
		expect(Motions.geninReactionRestarts("Down", "Down")).toBe(false)
		expect(Motions.geninReactionRestarts("Down", "GetUp")).toBe(true)
		expect(Motions.geninReactionRestarts("GetUp", "Down")).toBe(true)
		expect(Motions.geninReactionRestarts("GetUp", nil)).toBe(true)
		expect(Motions.geninReactionRestarts(nil, nil)).toBe(false)
	end
)

test(
	"被弾の反応を重ねる秒数は、吹き飛び・打ち上げからダウンへ移るときだけ着地の秒数",
	function()
		expect(Motions.geninReactionFadeOf("Knockback", "Down", 0.1, 0)).toBe(0)
		expect(Motions.geninReactionFadeOf("Launch", "Down", 0.1, 0)).toBe(0)
		-- ほかの移り方は今までどおり
		expect(Motions.geninReactionFadeOf(nil, "Down", 0.1, 0)).toBe(0.1)
		expect(Motions.geninReactionFadeOf("Flinch", "Down", 0.1, 0)).toBe(0.1)
		expect(Motions.geninReactionFadeOf("Down", "GetUp", 0.1, 0)).toBe(0.1)
		expect(Motions.geninReactionFadeOf("Down", "Knockback", 0.1, 0)).toBe(0.1)
		expect(Motions.geninReactionFadeOf("Knockback", "Knockback", 0.1, 0)).toBe(0.1)
		expect(Motions.geninReactionFadeOf("Knockback", "Launch", 0.1, 0)).toBe(0.1)
		expect(Motions.geninReactionFadeOf("GetUp", nil, 0.1, 0)).toBe(0.1)
		expect(Motions.geninReactionFadeOf("Knockback", nil, 0.1, 0)).toBe(0.1)
		expect(Motions.geninReactionFadeOf(nil, nil, 0.1, 0)).toBe(0.1)
	end
)

test(
	"待機と移動は、反応の最中でなければ速さで選び、のけぞりと起き上がりの間は待機、飛んでいる間と倒れている間は流さない",
	function()
		expect(Motions.geninLocomotionMode(nil)).toBe("Speed")
		expect(Motions.geninLocomotionMode("Flinch")).toBe("Idle")
		expect(Motions.geninLocomotionMode("GetUp")).toBe("Idle")
		expect(Motions.geninLocomotionMode("Air")).toBe("None")
		expect(Motions.geninLocomotionMode("Down")).toBe("None")
	end
)

test(
	"取得元は、武器種の行動の項目と段・奥義・下忍の攻撃と被弾の反応をすべて持つ",
	function()
		for bukishu, motions in Motions.Bukishu :: any do
			local sources = Motions.MeshySources.Bukishu[bukishu]
			expect(sources ~= nil).toBe(true)
			for item, value in motions do
				local source = (sources :: any)[item]
				if type(value) == "table" then
					expect(#source).toBe(#value)
				else
					expect(type(source)).toBe("table")
					expect(type(source.clip)).toBe("number")
				end
			end
		end
		local ougi: { [string]: boolean } = {}
		for id in Motions.Ougi do
			ougi[id] = true
		end
		local ougiSources: { [string]: boolean } = {}
		for id in Motions.MeshySources.Ougi do
			ougiSources[id] = true
		end
		expect(ougiSources).toEqual(ougi)
		local genin: { [string]: boolean } = {}
		for _, item in Motions.GENIN_ITEMS do
			if not Motions.isGeninLocomotion(item) then
				genin[item] = true
			end
		end
		local geninSources: { [string]: boolean } = {}
		for item in Motions.MeshySources.Genin do
			geninSources[item] = true
		end
		expect(geninSources).toEqual(genin)
	end
)

test("取得元の項目は、武器種の項目と段・奥義・下忍の数だけ並ぶ", function()
	local expected = 0
	for _, motions in Motions.Bukishu :: any do
		for _, value in motions do
			expected += if type(value) == "table" then #value else 1
		end
	end
	for _ in Motions.Ougi do
		expected += 1
	end
	expected += #Motions.GENIN_ITEMS - 2
	expect(#Motions.meshySlots()).toBe(expected)
	-- どの武器種にもガードカウンターの専用の項目がある（#56・#141）
	expect(#Motions.meshySlots("Shuriken")).toBe(19)
	expect(#Motions.meshySlots("Katana")).toBe(19)
	expect(#Motions.meshySlots("Zanbato")).toBe(19)
	expect(#Motions.meshySlots("Ougi")).toBe(4)
	expect(#Motions.meshySlots("Genin")).toBe(6)
	expect(#Motions.meshySlots("Bow")).toBe(0)
end)

test("取得元のクリップは一覧にあり、区間はクリップの長さの中に収まる", function()
	for _, slot in Motions.meshySlots() do
		local source = slot.source
		local clip = Motions.MeshyClips[source.clip]
		expect(clip ~= nil).toBe(true)
		-- ライブラリのクリップは 696 番まで、手で作ったクリップは 1100 番台と 1200 番台（#141）
		expect(
			(source.clip >= 0 and source.clip <= 696 or source.clip > 1100) and source.clip == math.floor(source.clip)
		).toBe(true)
		expect(source.from >= 0).toBe(true)
		expect(source.from < source.to).toBe(true)
		expect(source.to <= (clip :: Motions.MeshyClip).length).toBe(true)
	end
end)

test("一覧のクリップは、どれも取得元の項目で使う", function()
	local listed = {}
	for id in Motions.MeshyClips do
		table.insert(listed, id)
	end
	table.sort(listed)
	expect(Motions.meshyClipIds()).toEqual(listed)
end)

test(
	"同じクリップを使う項目には、同じ ID を入れる（0 はまだ公開していない）",
	function()
		local byClip: { [number]: number } = {}
		for _, slot in Motions.meshySlots() do
			if slot.id > 0 then
				local seen = byClip[slot.source.clip]
				if seen then
					expect(slot.id).toBe(seen)
				end
				byClip[slot.source.clip] = slot.id
			end
		end
	end
)

test("取得元の項目は、今入っている ID と名前を持つ", function()
	withMotion(Motions.Bukishu.Katana.Attack, 2, 777, function()
		withMotion(Motions.Genin :: any, "Down", 888, function()
			local katana = Motions.meshySlots("Katana")
			expect(Motions.meshySlotLabel(katana[1])).toBe("Katana Attack 1")
			expect(katana[2].id).toBe(777)
			expect(katana[2].source.clip).toBe(1102)
			expect(Motions.meshySlotLabel(katana[13])).toBe("Katana Guard")
			local genin = Motions.meshySlots("Genin")
			expect(Motions.meshySlotLabel(genin[5])).toBe("Genin Down")
			expect(genin[5].id).toBe(888)
		end)
	end)
	local ougi = Motions.meshySlots("Ougi")
	expect(Motions.meshySlotLabel(ougi[1])).toBe("Ougi Katon")
	expect(ougi[1].id).toBe(Motions.Ougi.Katon)
end)

-- 区間 segment の値を、小数のずれを許して比べる
local function expectSegment(segment: Motions.Segment, start: number, stop: number, speed: number, whole: boolean)
	expect(math.abs(segment.start - start) < 1e-9).toBe(true)
	expect(math.abs(segment.stop - stop) < 1e-9).toBe(true)
	expect(math.abs(segment.speed - speed) < 1e-9).toBe(true)
	expect(segment.whole).toBe(whole)
end

local function meshy(from: number, to: number): Motions.MeshySource
	return { clip = 0, from = from, to = to }
end

test(
	"区間は取得元の頭から終わりまでで、区間の長さを行動の長さで割った速さで流す",
	function()
		expectSegment(Motions.segmentOf(meshy(0.3, 1.4), 3.2, 0.55), 0.3, 1.4, 2, false)
		expectSegment(Motions.segmentOf(meshy(1.9, 2.8), 3.2, 0.45), 1.9, 2.8, 2, false)
		-- 行動の長さが分からないときと、終わりの無い行動は等速
		expectSegment(Motions.segmentOf(meshy(1.4, 2), 2.7, nil), 1.4, 2, 1, false)
		expectSegment(Motions.segmentOf(meshy(1.4, 2), 2.7, math.huge), 1.4, 2, 1, false)
	end
)

test("取得元の無い項目と、クリップの頭から終わりまでの区間は丸ごと流す", function()
	expectSegment(Motions.segmentOf(nil, 2, 0.5), 0, 2, 4, true)
	expectSegment(Motions.segmentOf(meshy(0, 1.867), 1.867, 0.5), 0, 1.867, 1.867 / 0.5, true)
	-- 取得元の長さ（GLB）と公開したトラックの長さが少しずれていても、端は端にそろえる
	expectSegment(Motions.segmentOf(meshy(0.03, 1.867), 1.9, nil), 0, 1.9, 1, true)
	expectSegment(Motions.segmentOf(meshy(1.4, 2.233), 2.2667, nil), 1.4, 2.2667, 1, false)
end)

test("区間はトラックの長さに収め、長さが 0 になる区間は丸ごとにする", function()
	expectSegment(Motions.segmentOf(meshy(0.5, 4), 2, nil), 0.5, 2, 1, false)
	expectSegment(Motions.segmentOf(meshy(3, 4), 2, 1), 0, 2, 2, true)
	expectSegment(Motions.segmentOf(meshy(1, 1), 2, nil), 0, 2, 1, true)
end)

test("長さの分からないトラックは、丸ごとの等速にしておく", function()
	expectSegment(Motions.segmentOf(meshy(0.3, 1.4), 0, 0.5), 0, 0, 1, true)
end)

test(
	"流し始めてからの位置は、区間の頭から速さの分だけ進み、区間の終わりで止まる",
	function()
		local segment = Motions.segmentOf(meshy(0.3, 1.4), 3.2, 0.55)
		expect(Motions.segmentPosition(segment, 0)).toBe(0.3)
		expect(math.abs(Motions.segmentPosition(segment, 0.25) - 0.8) < 1e-9).toBe(true)
		expect(Motions.segmentPosition(segment, 1)).toBe(1.4)
		expect(Motions.segmentPosition(segment, -0.2)).toBe(0.3)
	end
)

test(
	"行動の取得元は、行動のモーションと同じ項目（武器種の項目と段、奥義）を引く",
	function()
		local shuriken = Motions.MeshySources.Bukishu.Shuriken
		local katana = Motions.MeshySources.Bukishu.Katana
		expect(Motions.sourceForAction("Jin", "Attack", 3)).toBe(shuriken.Attack[3])
		expect(Motions.sourceForAction("Torika", "ChargeKogeki", 6)).toBe(
			Motions.MeshySources.Bukishu.Doku.ChargeKogeki[6]
		)
		expect(Motions.sourceForAction("Sekishusai", "Guard")).toBe(katana.Guard)
		expect(Motions.sourceForAction("KanaOni", "Guard")).toBe(Motions.MeshySources.Bukishu.Zanbato.Guard)
		expect(Motions.sourceForAction("Sekishusai", "Attack")).toBe(katana.Attack[1])
		expect(Motions.sourceForAction("Jin", "Ougi")).toBe(Motions.MeshySources.Ougi.Katon)
		expect(Motions.sourceForAction("KanaOni", "Ougi")).toBe(Motions.MeshySources.Ougi.Kinton)
	end
)

test(
	"取得元の無い行動・段と、武器種の無いキャラクターと、定義に無いキャラクターの取得元は nil",
	function()
		expect(Motions.sourceForAction("Jin", "Jump")).toBe(nil)
		expect(Motions.sourceForAction("Jin", "Attack", 7)).toBe(nil)
		expect(Motions.sourceForAction("Hayate", "Attack", 1)).toBe(nil)
		expect(Motions.sourceForAction("Hayate", "Ougi")).toBe(nil)
		expect(Motions.sourceForAction("Nobody", "Attack", 1)).toBe(nil)
		expect(Motions.sourceOf("Bow", "Attack", 1)).toBe(nil)
	end
)

test(
	"型の取得元は、型が流用する武器種の行動の項目（武器種の無い NPC は刀セット）を引く",
	function()
		local katana = Motions.MeshySources.Bukishu.Katana
		expect(Motions.sourceForKata("ShikenShuryo", "Daichiwari")).toBe(katana.ChargeKogeki[6])
		expect(Motions.sourceForKata("Hayate", "Kesagiri")).toBe(katana.Attack[1])
		expect(Motions.sourceForKata("Jin", "Shurikenuchi")).toBe(Motions.MeshySources.Bukishu.Shuriken.Attack[3])
		expect(Motions.sourceForKata("ShikenJonin1", "Nai")).toBe(nil)
	end
)

test("行動と型の項目の名前は、取得元の項目の名前と同じ形", function()
	expect(Motions.actionLabelOf("Jin", "Attack", 1)).toBe("Shuriken Attack 1")
	expect(Motions.actionLabelOf("Sekishusai", "ChargeKogeki", 5)).toBe("Katana ChargeKogeki 5")
	expect(Motions.actionLabelOf("Sekishusai", "Guard")).toBe("Katana Guard")
	expect(Motions.actionLabelOf("KanaOni", "Guard")).toBe("Zanbato Guard")
	expect(Motions.actionLabelOf("Torika", "Ougi")).toBe("Ougi PoisonShuriken")
	expect(Motions.actionLabelOf("Jin", "Attack")).toBe("Shuriken Attack 1")
	expect(Motions.actionLabelOf("Jin", "Attack", 7)).toBe(nil)
	expect(Motions.actionLabelOf("Jin", "Jump")).toBe(nil)
	expect(Motions.actionLabelOf("Hayate", "Attack", 1)).toBe(nil)
	expect(Motions.actionLabelOf("Nobody", "Ougi")).toBe(nil)
	expect(Motions.kataLabelOf("ShikenJonin2", "Senpu")).toBe("Katana ChargeKogeki 4")
	expect(Motions.kataLabelOf("Torika", "Kesagiri")).toBe("Doku Attack 1")
	expect(Motions.kataLabelOf("ShikenJonin2", "Nai")).toBe(nil)
end)

test(
	"操作キャラクターの行動の項目の名前は、どれも取得元の項目にあり、窓口で差し替えられる",
	function()
		local labels: { [string]: boolean } = {}
		for _, slot in Motions.meshySlots() do
			labels[Motions.meshySlotLabel(slot)] = true
		end
		for _, character in Characters.definitions do
			if not character.playable then
				continue
			end
			for action, value in Motions.Bukishu[character.bukishu :: string] :: any do
				local steps = if type(value) == "table" then #value else 1
				for step = 1, steps do
					local label = Motions.actionLabelOf(character.id, action, step)
					expect(label ~= nil and labels[label :: string] == true).toBe(true)
					expect(Motions.isTestLabel(label)).toBe(true)
				end
			end
			local ougi = Motions.actionLabelOf(character.id, "Ougi")
			expect(ougi ~= nil and labels[ougi :: string] == true).toBe(true)
		end
		expect(Motions.isTestLabel("Genin Down")).toBe(false)
		expect(Motions.isTestLabel("Shuriken Attack 7")).toBe(false)
		expect(Motions.isTestLabel(3)).toBe(false)
	end
)

test(
	"窓口の差し替えは、差し替えた項目だけ ID と区間（区間が無ければ丸ごと）を置き換える",
	function()
		local source = Motions.MeshySources.Bukishu.Shuriken.Attack[1]
		local tests: { [string]: Motions.MotionTest } = {
			["Shuriken Attack 1"] = { id = 507770239, from = 0.5, to = 1.2 },
			["Ougi Katon"] = { id = 507770453 },
		}
		local id, replaced = Motions.withTest(tests, "Shuriken Attack 1", 0, source)
		expect(id).toBe(507770239)
		expect(replaced).toEqual({ clip = 0, from = 0.5, to = 1.2, strip = source.strip })
		local ougiId, ougiSource = Motions.withTest(tests, "Ougi Katon", 0, Motions.MeshySources.Ougi.Katon)
		expect(ougiId).toBe(507770453)
		expect(ougiSource).toBe(nil)
		local keptId, kept = Motions.withTest(tests, "Shuriken Attack 2", 12, source)
		expect(keptId).toBe(12)
		expect(kept).toBe(source)
		local noneId, none = Motions.withTest(nil, "Shuriken Attack 1", 34, source)
		expect(noneId).toBe(34)
		expect(none).toBe(source)
		local unlabeledId = Motions.withTest(tests, nil, 56, nil)
		expect(unlabeledId).toBe(56)
	end
)

-- 刃の骨の体へ 2026-10-30 に公開した写し（Jin_Bone_idNNN_…）の ID。MeshySources のクリップの番号ごと
local JIN_BONE_IDS = {
	[219] = 90499071884960,
	[240] = 129623564187308,
	[393] = 78255828474738,
	[216] = 102184450908120,
	[133] = 81932335635513,
	[397] = 87894644651004,
	[206] = 77113267913567,
	[218] = 101161871524901,
	[422] = 72988271987070,
	[127] = 97281595401092,
	[238] = 119621813074345,
	[200] = 121482684551763,
	[138] = 83282513615268,
	[140] = 78867051143299,
	[384] = 131749452150575,
	[179] = 85903419247934,
	[190] = 113638869551575,
	[3] = 107799197551386,
	[132] = 95026332545386,
	-- 2026-11-01 に公開した刀セットと奥義の 17 本（#141）
	[4] = 110459143936476,
	[91] = 99317155113461,
	[97] = 128056119888542,
	[99] = 138845170170243,
	[102] = 105851122617297,
	[105] = 121561380941731,
	[125] = 79297112154727,
	[128] = 99038457614314,
	[148] = 96295102912754,
	[149] = 98553658907080,
	[157] = 98116576823376,
	[178] = 70508506815853,
	[189] = 104677605943963,
	[202] = 87109319566535,
	[221] = 80293612350358,
	[241] = 97783311569653,
	[242] = 97672653537279,
	-- 2026-11-01 に公開した、手で作ったクリップ（#141）。石舟斎の 17 本は本人の感想で公開し直した ID
	[1101] = 139036239939845,
	[1102] = 111451948360880,
	[1103] = 105532858601156,
	[1104] = 72267428554899,
	[1105] = 78196942583681,
	[1106] = 76563147869783,
	[1111] = 91360557619509,
	[1112] = 105301040746563,
	[1113] = 135154310185237,
	[1114] = 104320347676785,
	[1115] = 134314220315585,
	[1116] = 78010687152437,
	[1122] = 135809123009038,
	[1123] = 120529021891888,
	[1124] = 73151336963666,
	[1126] = 90142510056369,
	[1201] = 137597136292728,
	[1202] = 106889529065254,
	[1203] = 99089046047369,
	[1204] = 83820729917310,
	[1205] = 95919043417513,
	[1206] = 138611379998123,
	[1211] = 139695003487858,
	[1212] = 80202491440386,
	[1213] = 93697681142501,
	[1214] = 109677459986773,
	[1215] = 137227846439654,
	[1216] = 89821211087403,
	[1222] = 70764623911751,
	[1223] = 81824066225329,
	[1224] = 101516295147975,
	[1225] = 127725607548384,
	[1227] = 89029046536007,
	[1228] = 116270039547729,
}

test(
	"骨の体の一覧は R15 の体の一覧と同じ項目を持ち、公開したクリップの項目はそのクリップの ID、ほかは 0",
	function()
		-- #16 の PM判断（2026-10-29 17:45）。元クリップの写しの ID は公開の後に入れる（刃は 2026-10-30）
		for bukishu, motions in Motions.Bukishu do
			local bone = Motions.BoneBukishu[bukishu]
			expect(bone ~= nil).toBe(true)
			for action, value in motions :: any do
				local boneValue = (bone :: any)[action]
				if type(value) == "table" then
					expect(#boneValue).toBe(#value)
				end
			end
		end
		local ougi, boneOugi = {}, {}
		for id in Motions.Ougi do
			table.insert(ougi, id)
		end
		for id in Motions.BoneOugi do
			table.insert(boneOugi, id)
		end
		table.sort(ougi)
		table.sort(boneOugi)
		expect(boneOugi).toEqual(ougi)
		expect(Motions.BODIES).toEqual({ "R15", "Bone" })
		-- 公開したクリップの一覧は、公開した 20 本と同じ
		expect(Motions.BoneClips).toEqual(JIN_BONE_IDS)
		-- 項目ごとの骨の体の ID は、項目のクリップを公開した ID（同じクリップの項目は同じ ID）。公開していないクリップの項目は 0
		local count = 0
		for _, slot in Motions.meshySlots() do
			if slot.group ~= "Genin" then
				local id = JIN_BONE_IDS[slot.source.clip]
				if id then
					count += 1
				end
				expect(slot.boneId).toBe(id or 0)
			end
		end
		-- 公開していないクリップの項目は、まだ毒手裏剣だけ
		local expected = 0
		for _, slot in Motions.meshySlots() do
			if slot.group ~= "Genin" then
				expected += 1
			end
		end
		expect(count).toBe(expected)
		expect(Motions.BoneOugi.PoisonShuriken).toBe(Motions.BoneClips[Motions.MeshySources.Ougi.PoisonShuriken.clip])
		expect(Motions.BoneOugi.MutoDori).toBe(Motions.BoneClips[Motions.MeshySources.Ougi.MutoDori.clip])
		expect(Motions.BoneOugi.Kinton).toBe(Motions.BoneClips[Motions.MeshySources.Ougi.Kinton.clip])
		-- 公開した ID はどれも別々
		local seen = {}
		for _, id in JIN_BONE_IDS do
			expect(seen[id]).toBe(nil)
			seen[id] = true
		end
		-- R15 の体の一覧は、まだどれも 0（R15 の写しは公開していない）
		expect(Motions.idsOf("Jin")).toEqual({})
	end
)

test(
	"行動と型と奥義のモーションは体ごとの一覧から引き、その体の ID が 0 ならもう一方の体の ID に代えない",
	function()
		withBoneCleared(function()
			withMotion(Motions.Bukishu.Shuriken.Attack, 1, 101, function()
				-- R15 の体（省いたときも）は Bukishu、骨の体は BoneBukishu（0）
				expect(Motions.actionOf("Shuriken", "Attack", 1)).toBe(101)
				expect(Motions.actionOf("Shuriken", "Attack", 1, "R15")).toBe(101)
				expect(Motions.actionOf("Shuriken", "Attack", 1, "Bone")).toBe(0)
				expect(Motions.forAction("Jin", "Attack", 1, "Bone")).toBe(0)
				expect(Motions.forAction("Jin", "GuardCounter", nil, "Bone")).toBe(0)
				withMotion(Motions.BoneBukishu.Shuriken.Attack, 1, 202, function()
					expect(Motions.forAction("Jin", "Attack", 1)).toBe(101)
					expect(Motions.forAction("Jin", "Attack", 1, "Bone")).toBe(202)
					-- 手裏剣セットのガードカウンターは専用の項目（0 にしてある）で、1段目の ID に代えない
					expect(Motions.forAction("Jin", "GuardCounter", nil, "Bone")).toBe(0)
					expect(Motions.forKata("Jin", "Kesagiri", "Bone")).toBe(202)
					expect(Motions.forKata("Jin", "Kesagiri", "R15")).toBe(101)
					expect(Motions.idsOf("Jin", "Bone")).toEqual({ 202 })
					expect(Motions.idsOf("Jin")).toEqual({ 101 })
				end)
				-- 骨の体だけに入っていても、R15 の体は流さない
				withMotion(Motions.Bukishu.Shuriken.Attack, 1, 0, function()
					withMotion(Motions.BoneBukishu.Shuriken.Attack, 1, 202, function()
						expect(Motions.forAction("Jin", "Attack", 1, "R15")).toBe(0)
					end)
				end)
			end)
			withMotion(Motions.BoneOugi, "Katon", 303, function()
				expect(Motions.forAction("Jin", "Ougi", nil, "Bone")).toBe(303)
				expect(Motions.forAction("Jin", "Ougi", nil, "R15")).toBe(Motions.Ougi.Katon)
			end)
		end)
	end
)

test(
	"窓口の差し替えは体ごとの鍵で引き、骨の体の差し替えは R15 の体で使わず、一時 ID を ID より先に流す",
	function()
		local source = Motions.MeshySources.Bukishu.Shuriken.Attack[1]
		local temp = "f25413323a93d8928c155abc5c7b6abd"
		expect(Motions.testKeyOf("Shuriken Attack 1")).toBe("Shuriken Attack 1")
		expect(Motions.testKeyOf("Shuriken Attack 1", "R15")).toBe("Shuriken Attack 1")
		expect(Motions.testKeyOf("Shuriken Attack 1", "Bone")).toBe("Shuriken Attack 1@Bone")
		local tests: { [string]: Motions.MotionTest } = {
			["Shuriken Attack 1@Bone"] = { id = 0, content = temp, from = 0.3, to = 1.7 },
			["Shuriken Flinch"] = { id = 507770239 },
		}
		local id, replaced, content = Motions.withTest(tests, "Shuriken Attack 1", 0, source, "Bone")
		expect(id).toBe(0)
		expect(replaced).toEqual({ clip = 0, from = 0.3, to = 1.7, strip = source.strip })
		expect(content).toBe(temp)
		-- R15 の体には骨の体の差し替えが無い
		local r15Id, kept, r15Content = Motions.withTest(tests, "Shuriken Attack 1", 12, source, "R15")
		expect(r15Id).toBe(12)
		expect(kept).toBe(source)
		expect(r15Content).toBe(nil)
		-- 体を省いた差し替え（R15）は骨の体で使わない
		local boneId = Motions.withTest(tests, "Shuriken Flinch", 0, nil, "Bone")
		expect(boneId).toBe(0)
		expect(Motions.withTest(tests, "Shuriken Flinch", 0, nil)).toBe(507770239)
		-- 一時 ID の形でない content は使わない
		local _, _, bad =
			Motions.withTest({ ["Ougi Katon"] = { id = 5, content = "rbxassetid://5" } }, "Ougi Katon", 0, nil)
		expect(bad).toBe(nil)
	end
)

test(
	"Animation.AnimationId に入れる文字列は、一時 ID があればそれ、無ければ ID、0 なら流さない",
	function()
		expect(Motions.contentOf(507770239)).toBe("rbxassetid://507770239")
		expect(Motions.contentOf(0)).toBe(nil)
		expect(Motions.contentOf(0, "f25413323a93d8928c155abc5c7b6abd")).toBe("f25413323a93d8928c155abc5c7b6abd")
		expect(Motions.contentOf(12, "rbxtemp://3")).toBe("rbxtemp://3")
	end
)

test(
	"役者の待機と歩きは、Animate の ID があればそれ、無ければ（骨の体）Ninja パックの中のアニメーション（#139）",
	function()
		-- R15 の体の役者は、今までどおり Animate の ID
		expect(Motions.locomotionContentOf("Idle", "rbxassetid://123")).toBe("rbxassetid://123")
		expect(Motions.locomotionContentOf("Walk", "rbxassetid://456")).toBe("rbxassetid://456")
		-- 骨の体の役者（Animate が無い）は Ninja パックの待機と歩き。カタログの ID（Locomotion）は流せないので使わない
		expect(Motions.locomotionContentOf("Idle", nil)).toBe("rbxassetid://10921155160")
		expect(Motions.locomotionContentOf("Walk", nil)).toBe("rbxassetid://10921162768")
		expect(Motions.locomotionContentOf("Walk", "")).toBe("rbxassetid://10921162768")
		expect(Motions.locomotionContentOf("Idle", nil)).toBe(Motions.contentOf(Motions.Genin.Idle))
		expect(Motions.locomotionContentOf("Idle", nil) ~= Motions.contentOf(Motions.Locomotion.Idle)).toBe(true)
		-- 項目に無い種類は流さない
		expect(Motions.locomotionContentOf("Dance", nil)).toBe(nil)
	end
)

test(
	"行動と型のモーションの選択は、体ごとの ID と差し替えを当て、ID が 0 で差し替えも無ければ流さない",
	function()
		local temp = "f25413323a93d8928c155abc5c7b6abd"
		local tests: { [string]: Motions.MotionTest } = {
			["Shuriken Attack 1@Bone"] = { id = 0, content = temp, from = 0.3, to = 1.7 },
		}
		-- 公開した ID があれば骨の体はその ID を流す（差し替えの無い項目）
		expect((Motions.chooseAction(nil, "Jin", "Flinch", nil, "Bone"))).toBe("rbxassetid://85903419247934")
		withBoneCleared(function()
			-- 骨の体は一時 ID の差し替えを流し、R15 の体は ID 0 のまま流さない（今の Bukishu は全部 0）
			local content, source = Motions.chooseAction(tests, "Jin", "Attack", 1, "Bone")
			expect(content).toBe(temp)
			expect(source and source.from).toBe(0.3)
			expect((Motions.chooseAction(tests, "Jin", "Attack", 1, "R15"))).toBe(nil)
			-- 差し替えていない項目は、どちらの体も ID 0 なので流さない
			expect((Motions.chooseAction(tests, "Jin", "Attack", 2, "Bone"))).toBe(nil)
			expect((Motions.chooseAction(nil, "Jin", "Flinch", nil, "Bone"))).toBe(nil)
			withMotion(Motions.Bukishu.Shuriken.Attack, 2, 101, function()
				local r15, r15Source = Motions.chooseAction(nil, "Jin", "Attack", 2, "R15")
				expect(r15).toBe("rbxassetid://101")
				expect(r15Source).toBe(Motions.MeshySources.Bukishu.Shuriken.Attack[2])
				expect((Motions.chooseAction(nil, "Jin", "Attack", 2, "Bone"))).toBe(nil)
			end)
			-- 型は流用する項目の差し替えを使う（上忍・首領の型で刃の武器種を引くとき）
			expect((Motions.chooseKata(tests, "Jin", "Kesagiri", "Bone"))).toBe(temp)
			expect((Motions.chooseKata(tests, "ShikenShuryo", "Kesagiri", "R15"))).toBe(nil)
		end)
	end
)

test(
	"取得元の項目は R15 の体と骨の体の ID を持ち、下忍の項目は骨の体の ID を持たない",
	function()
		withBoneCleared(function()
			withMotion(Motions.BoneBukishu.Katana.Attack, 2, 404, function()
				withMotion(Motions.BoneOugi, "Kinton", 505, function()
					for _, slot in Motions.meshySlots() do
						local label = Motions.meshySlotLabel(slot)
						if slot.group == "Genin" then
							expect(slot.boneId).toBe(nil)
						elseif label == "Katana Attack 2" then
							expect(slot.boneId).toBe(404)
						elseif label == "Ougi Kinton" then
							expect(slot.boneId).toBe(505)
						elseif slot.group == "Shuriken" or label == "Ougi Katon" then
							expect(slot.boneId).toBe(0)
						end
					end
				end)
			end)
		end)
	end
)

test(
	"下忍の取得元は項目の区間で、窓口で差し替えた項目は差し替えの区間（無ければ丸ごと）",
	function()
		expect(Motions.geninSourceOf("Down")).toBe(Motions.MeshySources.Genin.Down)
		expect(Motions.geninSourceOf("Idle")).toBe(nil)
		expect(Motions.geninSourceOf("Run")).toBe(nil)
		expect(Motions.geninSourceOf("Jump")).toBe(nil)
		withMotion(Motions.Genin :: any, "Flinch", Motions.Genin.Flinch, function()
			withMotion(Motions.Genin :: any, "Down", Motions.Genin.Down, function()
				expect(Motions.setGeninId("Flinch", 507770453)).toBe(true)
				expect(Motions.geninSourceOf("Flinch")).toBe(nil)
				expect(Motions.setGeninId("Down", 507770239, meshy(0.5, 1))).toBe(true)
				expect(Motions.geninSourceOf("Down")).toEqual(meshy(0.5, 1))
				expect(Motions.geninSourceOf("Knockback")).toBe(Motions.MeshySources.Genin.Knockback)
			end)
		end)
		Motions.GeninTests.Flinch = nil
		Motions.GeninTests.Down = nil
		expect(Motions.geninSourceOf("Flinch")).toBe(Motions.MeshySources.Genin.Flinch)
	end
)

test("取得元の項目はどれも、公開するときの腰の移動の抜き方を持つ", function()
	for _, slot in Motions.meshySlots() do
		expect(table.find(Motions.STRIPS, slot.source.strip) ~= nil).toBe(true)
	end
end)

test("操作キャラクターの項目は水平だけを抜く（PM判断 2026-10-17。#67）", function()
	for bukishu, sources in Motions.MeshySources.Bukishu do
		for item, value in sources :: any do
			local list = if value.clip then { value } else value
			for _, source in list do
				if source.strip ~= "xz" then
					error(`{bukishu} {item} の抜き方が {source.strip}（xz のはず）`)
				end
			end
		end
	end
	for _, source in Motions.MeshySources.Ougi do
		expect(source.strip).toBe("xz")
	end
end)

test(
	"下忍は吹き飛び・打ち上げ・起き上がりを全軸、ダウンを移動と回転で抜く（PM判断 2026-10-17。#88）",
	function()
		local genin = Motions.MeshySources.Genin
		expect(genin.Attack.strip).toBe("xz")
		expect(genin.Flinch.strip).toBe("xz")
		expect(genin.Knockback.strip).toBe("all")
		expect(genin.Launch.strip).toBe("all")
		expect(genin.Down.strip).toBe("pose")
		expect(genin.GetUp.strip).toBe("all")
	end
)

-- 打つコマを書いた技の、区切りごとの流す速さ（クリップの秒 ÷ 行動の秒）の目安（#49 の PM判断 2026-10-30 15:45）。
-- - 準備（区間の頭から最初の打つコマまで）と打つコマの間は 5 以下。通常攻撃の Startup（0.05〜0.08 秒）に振りかぶりや踏み込みを
--   残すと速くなるが、今までの等速で一番速い 3（2段目）の倍に満たない所で止め、それより前の振りかぶりは切る
-- - 打つコマの間と戻り（最後の打つコマから区間の終わりまで）は、0.5（打つコマの間）・0.6（戻り）より遅くしない（ゆっくり
--   流すと止まって見える）。戻りは 3 以下（今までの等速の一番速い所と同じ）。戻りに手足を振る別の動きがあれば区間の終わりを手前にする
local PREP_MAX = 5
local BETWEEN_MIN = 0.5
local AFTER_MIN, AFTER_MAX = 0.6, 3
-- 小数のずれ
local EPSILON = 1e-6

-- 速さ speed を、区切り label の目安 min〜max と比べる
local function expectSpeed(label: string, speed: number, min: number, max: number)
	if speed < min - EPSILON or speed > max + EPSILON then
		error(`{label} の速さが {speed}（目安 {min}〜{max}）`)
	end
end

local function meshyUtsu(from: number, to: number, utsu: { number }): Motions.MeshySource
	return { clip = 0, from = from, to = to, strip = "xz", utsu = utsu }
end

test(
	"打つコマのある区間は、判定の時刻で区切った折れ線で流し、打つコマが判定の時刻に来る（#49）",
	function()
		-- 区間 0.4〜0.8、打つコマ 0.57 を、長さ 0.3 秒の行動の 0.05 秒に合わせる（1段目）
		local segment = Motions.segmentOf(meshyUtsu(0.4, 0.8, { 0.57 }), 1.533, 0.3, { 0.05 })
		expect(segment.whole).toBe(false)
		expect(segment.knots ~= nil).toBe(true)
		local knots = segment.knots :: { Motions.Knot }
		expect(#knots).toBe(3)
		expect(Motions.segmentPosition(segment, 0)).toBe(0.4)
		expect(Motions.segmentPosition(segment, 0.05)).toBeNear(0.57, 1e-9)
		expect(Motions.segmentPosition(segment, 0.025)).toBeNear(0.485, 1e-9)
		expect(Motions.segmentPosition(segment, 0.175)).toBeNear(0.685, 1e-9)
		expect(Motions.segmentPosition(segment, 0.3)).toBe(0.8)
		expect(Motions.segmentPosition(segment, 1)).toBe(0.8)
		expect(Motions.segmentPosition(segment, -0.1)).toBe(0.4)
		-- 準備は 0.17 ÷ 0.05、戻りは 0.23 ÷ 0.25。平均の速さは今までどおり区間の長さ ÷ 行動の長さ
		local speed, nextAt = Motions.segmentPiece(segment, 0)
		expect(speed).toBeNear(3.4, 1e-9)
		expect(nextAt).toBe(0.05)
		speed, nextAt = Motions.segmentPiece(segment, 0.05)
		expect(speed).toBeNear(0.92, 1e-9)
		expect(nextAt).toBe(nil)
		expect(segment.speed).toBeNear(0.4 / 0.3, 1e-9)
	end
)

test(
	"打つコマが判定より少なければ、残りの判定は最後の打つコマから区間の終わりまでの速さのまま流れる",
	function()
		-- 判定 4 回（C3 と同じ時刻）に打つコマ 2 つ。3・4 回目の判定は、2つ目の打つコマから区間の終わりまでの間に来る
		local segment = Motions.segmentOf(meshyUtsu(0, 1, { 0.3, 0.5 }), 1.5, 1.04, { 0.14, 0.26, 0.38, 0.5 })
		local knots = segment.knots :: { Motions.Knot }
		expect(#knots).toBe(4)
		expect(Motions.segmentPosition(segment, 0.14)).toBeNear(0.3, 1e-9)
		expect(Motions.segmentPosition(segment, 0.26)).toBeNear(0.5, 1e-9)
		local after = (1 - 0.5) / (1.04 - 0.26)
		expect(Motions.segmentPosition(segment, 0.38)).toBeNear(0.5 + after * 0.12, 1e-9)
		local speed, nextAt = Motions.segmentPiece(segment, 0.2)
		expect(speed).toBeNear(0.2 / 0.12, 1e-9)
		expect(nextAt).toBe(0.26)
		speed, nextAt = Motions.segmentPiece(segment, 0.4)
		expect(speed).toBeNear(after, 1e-9)
		expect(nextAt).toBe(nil)
	end
)

test(
	"行動を遅れて知っても、経過の入った区切りの位置と速さから流す（後の区切りへの追いつき）",
	function()
		local segment = Motions.segmentOf(meshyUtsu(0.2, 1.6, { 0.77, 0.9, 1.03 }), 2.533, 0.97, { 0.12, 0.27, 0.42 })
		-- 最初の判定の後に知った（経過 0.2 秒）。2つ目の区切り（0.77〜0.9 を 0.12〜0.27 秒）の中
		expect(Motions.segmentPosition(segment, 0.2)).toBeNear(0.77 + 0.13 * 0.08 / 0.15, 1e-9)
		local speed, nextAt = Motions.segmentPiece(segment, 0.2)
		expect(speed).toBeNear(0.13 / 0.15, 1e-9)
		expect(nextAt).toBe(0.27)
		-- 最後の判定の後（経過 0.5 秒）は戻りの区切りで、次の節は無い
		expect(Motions.segmentPosition(segment, 0.5)).toBeNear(1.03 + 0.57 * 0.08 / 0.55, 1e-9)
		speed, nextAt = Motions.segmentPiece(segment, 0.5)
		expect(speed).toBeNear(0.57 / 0.55, 1e-9)
		expect(nextAt).toBe(nil)
		-- 行動の終わりを過ぎたら区間の終わりで止まる
		expect(Motions.segmentPosition(segment, 2)).toBe(1.6)
	end
)

test(
	"毎フレームの置き直しは、次のフレームの位置へ着く速さにし、節をまたぐフレームでも節を通り過ぎて戻らない",
	function()
		-- C5 と同じ折れ線（準備 4.75、1回目の判定 0.12 秒の後は 0.87）
		local segment = Motions.segmentOf(meshyUtsu(0.2, 1.6, { 0.77, 0.9, 1.03 }), 2.533, 0.97, { 0.12, 0.27, 0.42 })
		local dt = 1 / 60
		-- 区切りの中のフレームは、その区切りの速さ
		local position, speed, last = Motions.segmentStep(segment, 0.05, dt)
		expect(position).toBeNear(0.2 + 0.57 * 0.05 / 0.12, 1e-9)
		expect(speed).toBeNear(0.57 / 0.12, 1e-9)
		expect(last).toBe(false)
		-- 節（0.12 秒）をまたぐフレームは、またいだ先の位置までの平均の速さで、1フレーム後に節の先の正しい位置へ着く
		local at = 0.11
		position, speed, last = Motions.segmentStep(segment, at, dt)
		expect(last).toBe(false)
		expect(position + speed * dt).toBeNear(Motions.segmentPosition(segment, at + dt), 1e-9)
		expect(speed < 0.57 / 0.12).toBe(true)
		expect(speed > 0.13 / 0.15).toBe(true)
		-- 0.11 秒から 1 フレームずつ進めて、置き直す位置が前のフレームの着く位置より手前に戻らない
		local reached = -math.huge
		for frame = 0, 30 do
			local t = 0.1 + frame * dt
			local p, v, done = Motions.segmentStep(segment, t, dt)
			if p < reached - 1e-9 then
				error(`{t} 秒で {p} へ戻った（前のフレームは {reached} まで進んだ）`)
			end
			if done then
				break
			end
			reached = p + v * dt
		end
		-- 最後の区切り（0.42 秒の後）に入ったら、その区切りの速さで流してよい
		position, speed, last = Motions.segmentStep(segment, 0.5, dt)
		expect(last).toBe(true)
		expect(speed).toBeNear(0.57 / 0.55, 1e-9)
		expect(position).toBeNear(Motions.segmentPosition(segment, 0.5), 1e-9)
		-- 等速の区間は1フレーム目から最後の区切りと同じ扱い
		local linear = Motions.segmentOf(meshy(0.3, 1.4), 3.2, 0.55)
		position, speed, last = Motions.segmentStep(linear, 0.25, dt)
		expect(last).toBe(true)
		expect(speed).toBeNear(2, 1e-9)
		expect(position).toBeNear(0.8, 1e-9)
	end
)

test(
	"判定の時刻を渡さない・打つコマが無い・行動の長さが無い区間は、今までどおり等速で流す",
	function()
		local source = meshyUtsu(0.3, 1.4, { 0.5 })
		for _, segment in
			{
				Motions.segmentOf(source, 3.2, 0.55),
				Motions.segmentOf(source, 3.2, 0.55, {}),
				Motions.segmentOf(meshy(0.3, 1.4), 3.2, 0.55, { 0.1 }),
			}
		do
			expect(segment.knots).toBe(nil)
			expectSegment(segment, 0.3, 1.4, 2, false)
			expect(Motions.segmentPosition(segment, 0.25)).toBeNear(0.8, 1e-9)
			local speed, nextAt = Motions.segmentPiece(segment, 0.25)
			expect(speed).toBeNear(2, 1e-9)
			expect(nextAt).toBe(nil)
		end
		expect(Motions.segmentOf(source, 3.2, nil, { 0.1 }).knots).toBe(nil)
		expect(Motions.segmentOf(source, 3.2, math.huge, { 0.1 }).knots).toBe(nil)
		-- 長さの分からないトラックも今までどおり丸ごとの等速
		expectSegment(Motions.segmentOf(source, 0, 0.55, { 0.1 }), 0, 0, 1, true)
		-- 丸ごとの区間でも、打つコマがあれば折れ線にする（丸ごとの等速の扱いにしない）
		local whole = Motions.segmentOf(meshyUtsu(0, 2, { 1 }), 2, 1, { 0.2 })
		expect(whole.whole).toBe(false)
		expect(Motions.segmentPosition(whole, 0.2)).toBeNear(1, 1e-9)
	end
)

test(
	"区間の外・判定の後先が逆・行動の終わりより後の打つコマは飛ばし、次の打つコマは次の判定に合わせる",
	function()
		-- 2つ目の打つコマ（1.6）は区間の終わり（1.4）より後なので飛ばし、3つ目（1.2）を3つ目の判定（0.4）に合わせる
		local segment = Motions.segmentOf(meshyUtsu(0.3, 1.4, { 0.5, 1.6, 1.2 }), 3.2, 0.55, { 0.1, 0.2, 0.4 })
		local knots = segment.knots :: { Motions.Knot }
		expect(#knots).toBe(4)
		expect(knots[2].at).toBe(0.1)
		expect(knots[3].at).toBe(0.4)
		expect(knots[3].clip).toBe(1.2)
		-- 前の打つコマより手前の打つコマと、行動の終わり以後の判定も使わない
		expect(#(Motions.segmentOf(meshyUtsu(0.3, 1.4, { 0.8, 0.6 }), 3.2, 0.55, { 0.1, 0.2 }).knots :: any)).toBe(3)
		expect(Motions.segmentOf(meshyUtsu(0.3, 1.4, { 0.8 }), 3.2, 0.55, { 0.55 }).knots).toBe(nil)
		expect(Motions.segmentOf(meshyUtsu(0.3, 1.4, { 0.2 }), 3.2, 0.55, { 0.1 }).knots).toBe(nil)
	end
)

test(
	"打つコマのある技は、最初の判定の時刻までの残りで重ねて移り（下限 2コマ、上限は今までの秒数）、ほかは今までの秒数",
	function()
		local source = meshyUtsu(0.4, 0.8, { 0.57 })
		-- 頭から知れば、最初の判定の時刻（0.05）までに移り終える
		expect(Motions.fadeOf(source, { 0.05 }, 0, 0.1)).toBeNear(0.05, 1e-9)
		-- Studio の複製の遅れ（約 0.035 秒）で知ったときは残りの 0.045 秒（3段目）
		expect(Motions.fadeOf(source, { 0.08 }, 0.035, 0.1)).toBeNear(0.045, 1e-9)
		-- 残りが下限より短いか、判定の後に知ったときは下限
		expect(Motions.fadeOf(source, { 0.05 }, 0.035, 0.1)).toBe(Motions.STRIKE_FADE_MIN)
		expect(Motions.fadeOf(source, { 0.05 }, 0.2, 0.1)).toBe(Motions.STRIKE_FADE_MIN)
		-- 最初の判定が遅い技（C4 の 0.2 秒）は今までの秒数のまま
		expect(Motions.fadeOf(source, { 0.2 }, 0.035, 0.1)).toBe(0.1)
		expect(Motions.fadeOf(source, { 0.2 }, nil, 0.1)).toBe(0.1)
		-- 打つコマの無い項目・判定の無い行動
		expect(Motions.fadeOf(meshy(0.4, 0.8), { 0.05 }, 0, 0.1)).toBe(0.1)
		expect(Motions.fadeOf(source, nil, 0, 0.1)).toBe(0.1)
		expect(Motions.fadeOf(source, {}, 0, 0.1)).toBe(0.1)
		expect(Motions.fadeOf(nil, { 0.05 }, 0, 0.1)).toBe(0.1)
	end
)

test(
	"手裏剣セットの 12 項目は、どれも打つコマが判定の時刻に来て、区切りの速さが目安に収まる（#49）",
	function()
		local shuriken = Motions.MeshySources.Bukishu.Shuriken
		local count = 0
		for _, kind in { "Attack", "ChargeKogeki" } do
			for step, source in (shuriken :: any)[kind] :: { Motions.MeshySource } do
				count += 1
				local label = `Shuriken {kind} {step}`
				local utsu = source.utsu
				if not utsu or #utsu == 0 then
					error(`{label} に打つコマが無い`)
				end
				local clip = Motions.MeshyClips[source.clip] :: Motions.MeshyClip
				expect(source.to <= clip.length).toBe(true)
				local base = KogekiYotei.timelineOf("Jin", kind, step) :: ActionState.Timeline
				-- 攻撃の速さ 1 と、速さの倍率で伸び縮みさせた行動の長さ（KogekiYotei と同じ）で確かめる
				for _, rate in { 1, 1.25, 0.8 } do
					local duration = ActionState.duration(base) / rate
					local timeline = KogekiYotei.of("Jin", kind, step, duration) :: ActionState.Timeline
					local times = KogekiYotei.timesOf(timeline)
					expect(#utsu <= #times).toBe(true)
					local segment = Motions.segmentOf(source, clip.length, duration, times)
					local knots = segment.knots
					if not knots or #knots ~= #utsu + 2 then
						error(
							`{label} の折れ線の節が打つコマの数と合わない（攻撃の速さ {rate}）`
						)
					end
					for index, frame in utsu do
						local at = Motions.segmentPosition(segment, times[index])
						if math.abs(at - frame) > 0.02 then
							error(
								`{label} の {index} 回目の判定の時刻のコマが {at}（打つコマ {frame}、攻撃の速さ {rate}）`
							)
						end
					end
					if rate == 1 then
						for index = 2, #knots do
							local before, after = knots[index - 1], knots[index]
							local speed = (after.clip - before.clip) / (after.at - before.at)
							if index == 2 then
								expectSpeed(`{label} の準備`, speed, BETWEEN_MIN, PREP_MAX)
							elseif index == #knots then
								expectSpeed(`{label} の戻り`, speed, AFTER_MIN, AFTER_MAX)
							else
								expectSpeed(`{label} の打つコマの間`, speed, BETWEEN_MIN, PREP_MAX)
							end
						end
					end
				end
			end
		end
		expect(count).toBe(12)
		-- C5 は八方への3回を1回の払いの中の3つのコマに、C6 は3回の手裏剣と締めを4回の突きに合わせる。
		-- C3 は最初の判定（蹴り）だけ合わせ、追い打ちの3回は伸ばした足を宙で保つ間に出す
		expect(#(shuriken.ChargeKogeki[5].utsu :: { number })).toBe(3)
		expect(#(shuriken.ChargeKogeki[6].utsu :: { number })).toBe(4)
		expect(#(shuriken.ChargeKogeki[3].utsu :: { number })).toBe(1)
		local c3 = shuriken.ChargeKogeki[3]
		local c3Times = KogekiYotei.timesOf(KogekiYotei.of("Jin", "ChargeKogeki", 3) :: ActionState.Timeline)
		local c3Segment = Motions.segmentOf(c3, Motions.MeshyClips[c3.clip].length, 1.04, c3Times)
		for index = 2, 4 do
			local at = Motions.segmentPosition(c3Segment, c3Times[index])
			expect(at > 0.37 and at < 0.62).toBe(true)
		end
		-- 1・3・5段目の打つコマは Studio の止めた姿で確かめたコマのまま
		expect(shuriken.Attack[1].utsu).toEqual({ 0.57 })
		expect(shuriken.Attack[3].utsu).toEqual({ 1.62 })
		expect(shuriken.Attack[5].utsu).toEqual({ 0.64 })
	end
)

test(
	"試験の上忍と首領の刀の型は、見える打つ回数が判定の回数と同じで、判定の時刻に打って等速で振る（#108）",
	function()
		local own = Motions.BoneKataKatana
		local actual: { [string]: boolean } = {}
		for kataId, entry in own do
			actual[kataId] = true
			local label = `BoneKataKatana {kataId}`
			local source = entry.source
			local utsu = source.utsu :: { number }
			local clip = Motions.MeshyClips[source.clip] :: Motions.MeshyClip
			expect(source.to <= clip.length).toBe(true)
			-- ID は公開済みのクリップ（手で作ったクリップか、ハヤテと同じ投げるクリップ）
			expect(entry.id > 0).toBe(true)
			local def = Config.Kata.Jonin[kataId] or Config.Kata.Shuryo[kataId]
			for _, rate in { 1, 1.25, 0.8 } do
				local timeline = Kata.timelineOf(def, rate)
				local duration = ActionState.duration(timeline)
				local times = KogekiYotei.timesOf(timeline)
				expect(#utsu).toBe(#times)
				local segment = Motions.segmentOf(source, clip.length, duration, times)
				for index, frame in utsu do
					expect(Motions.segmentPosition(segment, times[index])).toBeNear(frame, 0.02)
				end
				if rate == 1 then
					local knots = segment.knots :: { Motions.Knot }
					for index = 2, #knots do
						local before, after = knots[index - 1], knots[index]
						local speed = (after.clip - before.clip) / (after.at - before.at)
						if index == 2 then
							-- 予備動作は振りかぶりを伸ばす（ゆっくり構える）
							expectSpeed(`{label} の準備`, speed, 0.15, PREP_MAX)
						elseif index == #knots then
							expectSpeed(`{label} の戻り`, speed, 0.25, AFTER_MAX)
						else
							-- 振る・打つコマの間・振り抜きは等速に近い
							expectSpeed(`{label} の振り`, speed, 0.8, 1.2)
						end
					end
				end
			end
		end
		local expected: { [string]: boolean } = {}
		for kataId in Motions.Kata do
			expected[kataId] = true
		end
		expect(actual).toEqual(expected)
	end
)

test(
	"kamae と zan があると、打つコマの前後を等速で流し、準備と戻りを伸ばす（#108）",
	function()
		local source: Motions.MeshySource =
			{ clip = 1, from = 0, to = 1, strip = "xz", utsu = { 0.4 }, kamae = 0.3, zan = 0.6 }
		local knots = Motions.segmentOf(source, 1, 2, { 1 }).knots :: { Motions.Knot }
		expect(#knots).toBe(5)
		expect(knots[2].at).toBeNear(0.9, 1e-6)
		expect(knots[2].clip).toBeNear(0.3, 1e-6)
		expect(knots[3].at).toBeNear(1, 1e-6)
		expect(knots[4].at).toBeNear(1.2, 1e-6)
		expect(knots[4].clip).toBeNear(0.6, 1e-6)
		expect(knots[5].at).toBeNear(2, 1e-6)
		expect(knots[5].clip).toBeNear(1, 1e-6)
		-- 振る時間より短い予備動作では、振りかぶりの節を置かない
		local short = Motions.segmentOf(source, 1, 2, { 0.05 }).knots :: { Motions.Knot }
		expect(short[2].clip).toBeNear(0.4, 1e-6)
		-- 振り抜く時間が足りなければ、振り抜きの節を置かない
		local late = Motions.segmentOf(source, 1, 1.1, { 1 }).knots :: { Motions.Knot }
		expect(late[#late - 1].clip).toBeNear(0.4, 1e-6)
		-- kamae と zan が無い項目の節は今までどおり
		local plain: Motions.MeshySource = { clip = 1, from = 0, to = 1, strip = "xz", utsu = { 0.4 } }
		expect(#(Motions.segmentOf(plain, 1, 2, { 1 }).knots :: { Motions.Knot })).toBe(3)
	end
)

test(
	"kataIds は、上忍と首領の骨の体の型の ID を重なりなく小さい順に返す（#108）",
	function()
		local ids = Motions.kataIds()
		expect(#ids > 0).toBe(true)
		for index = 2, #ids do
			expect(ids[index - 1] < ids[index]).toBe(true)
		end
		local has: { [number]: boolean } = {}
		for _, id in ids do
			has[id] = true
		end
		for _, entry in Motions.BoneKataKatana do
			expect(has[entry.id]).toBe(true)
		end
		for _, entry in Motions.BoneKata.Hayate do
			expect(has[entry.id]).toBe(true)
		end
	end
)

test(
	"骨の体のハヤテの6つの型は、公開済みの写しの区間で、打つコマが判定の時刻に来て、区切りの速さが目安に収まる（#143）",
	function()
		local own = Motions.BoneKata.Hayate
		local actual: { [string]: boolean } = {}
		for kataId, entry in own do
			actual[kataId] = true
			local label = `Hayate {kataId}`
			local source = entry.source
			local utsu = source.utsu
			if not utsu or #utsu == 0 then
				error(`{label} に打つコマが無い`)
			end
			local clip = Motions.MeshyClips[source.clip] :: Motions.MeshyClip
			expect(source.to <= clip.length).toBe(true)
			-- ID は同じクリップの公開済みの写し（取得元の項目の骨の体の ID）
			local published = false
			for _, slot in Motions.meshySlots() do
				if slot.source.clip == source.clip and slot.boneId == entry.id and entry.id > 0 then
					published = true
				end
			end
			if not published then
				error(`{label} の ID {entry.id} は id{source.clip} の公開済みの写しでない`)
			end
			local def = Config.Kata.Jonin[kataId] or Config.Kata.Shuryo[kataId]
			-- 型の時間は攻撃の速さで割る（Kata.timelineOf）
			for _, rate in { 1, 1.25, 0.8 } do
				local timeline = Kata.timelineOf(def, rate)
				local duration = ActionState.duration(timeline)
				local times = KogekiYotei.timesOf(timeline)
				expect(#utsu).toBe(#times)
				local segment = Motions.segmentOf(source, clip.length, duration, times)
				local knots = segment.knots
				if not knots or #knots ~= #utsu + 2 then
					error(`{label} の折れ線の節が打つコマの数と合わない（攻撃の速さ {rate}）`)
				end
				for index, frame in utsu do
					expect(Motions.segmentPosition(segment, times[index])).toBeNear(frame, 0.02)
				end
				if rate == 1 then
					for index = 2, #knots do
						local before, after = knots[index - 1], knots[index]
						local speed = (after.clip - before.clip) / (after.at - before.at)
						if index == #knots then
							expectSpeed(`{label} の戻り`, speed, AFTER_MIN, AFTER_MAX)
						else
							expectSpeed(`{label} の準備と打つコマの間`, speed, BETWEEN_MIN, PREP_MAX)
						end
					end
				end
			end
		end
		local expected: { [string]: boolean } = {}
		for kataId in Motions.Kata do
			expected[kataId] = true
		end
		expect(actual).toEqual(expected)
	end
)

test(
	"キャラクターごとの型は骨の体のハヤテだけに効き、R15 の体とほかのキャラクターは武器種の項目のまま（#143）",
	function()
		local own = Motions.BoneKata.Hayate.Kesagiri
		local katana = Motions.MeshySources.Bukishu.Katana
		-- 骨の体のハヤテはキャラクターごとの項目
		expect(Motions.ownKataOf("Hayate", "Kesagiri", "Bone")).toBe(own)
		expect(Motions.forKata("Hayate", "Kesagiri", "Bone")).toBe(own.id)
		expect(Motions.sourceForKata("Hayate", "Kesagiri", "Bone")).toBe(own.source)
		local content, source = Motions.chooseKata(nil, "Hayate", "Kesagiri", "Bone")
		expect(content).toBe(`rbxassetid://{own.id}`)
		expect(source).toBe(own.source)
		-- R15 の体は今までどおり刀セットの項目
		expect(Motions.ownKataOf("Hayate", "Kesagiri", "R15")).toBe(nil)
		expect(Motions.ownKataOf("Hayate", "Kesagiri")).toBe(nil)
		expect(Motions.forKata("Hayate", "Kesagiri", "R15")).toBe(Motions.Bukishu.Katana.Attack[1])
		expect(Motions.sourceForKata("Hayate", "Kesagiri", "R15")).toBe(katana.Attack[1])
		-- 武器種の決まっていない上忍と首領の骨の体は刀の型（#108）。武器種のあるキャラクターは今までどおり
		for _, id in { "ShikenShuryo", "ShikenJonin1" } do
			expect(Motions.ownKataOf(id, "Kesagiri", "Bone")).toBe(Motions.BoneKataKatana.Kesagiri)
			expect(Motions.forKata(id, "Kesagiri", "Bone")).toBe(Motions.BoneBukishu.Katana.Attack[2])
			expect(Motions.sourceForKata(id, "Kesagiri", "Bone")).toBe(Motions.BoneKataKatana.Kesagiri.source)
			expect(Motions.ownKataOf(id, "Kesagiri", "R15")).toBe(nil)
		end
		for _, id in { "Jin", "Torika", "Sekishusai", "KanaOni" } do
			expect(Motions.ownKataOf(id, "Kesagiri", "Bone")).toBe(nil)
		end
		expect(Motions.forKata("Jin", "Kesagiri", "Bone")).toBe(Motions.BoneBukishu.Shuriken.Attack[1])
		expect(Motions.sourceForKata("Torika", "Kesagiri", "Bone")).toBe(Motions.MeshySources.Bukishu.Doku.Attack[1])
		-- 知らない型は引かない
		expect(Motions.ownKataOf("Hayate", "Nai", "Bone")).toBe(nil)
		expect(Motions.forKata("Hayate", "Nai", "Bone")).toBe(0)
		expect(Motions.sourceForKata("Hayate", "Nai", "Bone")).toBe(nil)
		-- 窓口の SetMotion の差し替えは、キャラクターごとの型にも流用元の項目の名前で当たる
		local tests = { ["Katana Attack 1@Bone"] = { id = 7, from = 0, to = 1 } }
		local tested, testedSource = Motions.chooseKata(tests, "Hayate", "Kesagiri", "Bone")
		expect(tested).toBe("rbxassetid://7")
		expect((testedSource :: Motions.MeshySource).from).toBe(0)
	end
)

test(
	"手裏剣セットのガードカウンターは、構えから右の突きの区間を流し、判定の時刻に伸び切るコマが来て、区切りの速さが目安に収まる（#56）",
	function()
		local source = Motions.sourceForAction("Jin", "GuardCounter") :: Motions.MeshySource
		-- Punch_Combo_1 の4発目の右の突き。頭は右手を顎の右へ引き切った所、打つコマは右手が前へ伸び切る所
		expect(source).toEqual({ clip = 200, from = 1.2, to = 1.9, strip = "xz", utsu = { 1.37 } })
		local clip = Motions.MeshyClips[source.clip] :: Motions.MeshyClip
		expect(source.to <= clip.length).toBe(true)
		-- 判定の時刻と行動の長さは Config のまま（攻撃の速さで伸び縮みさせない）
		local timeline = KogekiYotei.of("Jin", "GuardCounter", nil, nil) :: ActionState.Timeline
		expect(timeline).toBe(Config.GuardCounter.Timeline)
		local times = KogekiYotei.timesOf(timeline)
		expect(times).toEqual({ Config.GuardCounter.Timeline.Startup })
		local duration = ActionState.duration(timeline)
		expect(duration).toBeNear(1.35, 1e-9)
		-- 区間の列の最後の区間（返しと復帰）。打つコマが判定の時刻に来る
		local list = Motions.renzokuOf(nil, "Jin", "GuardCounter", "Bone", duration) :: { Motions.RenzokuKoma }
		local kaeshi = list[#list]
		expect(kaeshi.source).toBe(source)
		local keika = times[1] - kaeshi.hajime
		local segment = Motions.segmentOf(source, clip.length, kaeshi.owari - kaeshi.hajime, { keika })
		expect(Motions.segmentPosition(segment, 0)).toBe(1.2)
		expect(Motions.segmentPosition(segment, keika)).toBeNear(1.37, 1e-9)
		expect(Motions.segmentPosition(segment, kaeshi.owari - kaeshi.hajime)).toBe(1.9)
		expectSpeed("ガードカウンターの振り", Motions.segmentPiece(segment, 0), BETWEEN_MIN, PREP_MAX)
		expectSpeed("ガードカウンターの戻り", Motions.segmentPiece(segment, keika), AFTER_MIN, AFTER_MAX)
		-- 打つ姿の重みは判定の時刻に満ちる（重ねて移る秒を判定までの残りに縮める。1本で流す窓口の差し替えの経路）
		expect(Motions.fadeOf(source, times, times[1] - 0.03, 0.1)).toBeNear(1 / 30, 1e-9)
	end
)

-- 刀を振る武器種の 12 項目を、キャラクターの攻撃の速さで流したときに、打つコマが判定の時刻に来て、区切りの速さが目安に収まるか
local function expectBukiUtsu(characterId: string, bukishu: string, attackSpeed: number)
	local sources = Motions.MeshySources.Bukishu[bukishu]
	for _, kind in { "Attack", "ChargeKogeki" } do
		for step, source in (sources :: any)[kind] :: { Motions.MeshySource } do
			local label = `{bukishu} {kind} {step}`
			local utsu = source.utsu
			if not utsu or #utsu == 0 then
				error(`{label} に打つコマが無い`)
			end
			local clip = Motions.MeshyClips[source.clip] :: Motions.MeshyClip
			local base = KogekiYotei.timelineOf(characterId, kind, step) :: ActionState.Timeline
			-- 公開したクリップの項目だけを流す（ID が 0 の項目は流れない）
			expect(Motions.actionOf(bukishu, kind, step, "Bone")).toBe(Motions.BoneClips[source.clip])
			for _, rate in { attackSpeed, attackSpeed * 1.25, attackSpeed * 0.8 } do
				local duration = ActionState.duration(base) / rate
				local timeline = KogekiYotei.of(characterId, kind, step, duration) :: ActionState.Timeline
				local times = KogekiYotei.timesOf(timeline)
				expect(#utsu <= #times).toBe(true)
				local segment = Motions.segmentOf(source, clip.length, duration, times)
				local knots = segment.knots
				if not knots or #knots ~= #utsu + 2 then
					error(`{label} の折れ線の節が打つコマの数と合わない（攻撃の速さ {rate}）`)
				end
				for index, frame in utsu do
					local at = Motions.segmentPosition(segment, times[index])
					if math.abs(at - frame) > 0.02 then
						error(`{label} の {index} 回目の判定の時刻のコマが {at}（打つコマ {frame}）`)
					end
				end
				if rate == attackSpeed then
					for index = 2, #knots do
						local before, after = knots[index - 1], knots[index]
						local speed = (after.clip - before.clip) / (after.at - before.at)
						if index == #knots then
							-- 金鬼の叩きつけはクリップの終わりが近いので、叩いたまま重く止まる
							local omoku = bukishu == "Zanbato" and step == 6
							expectSpeed(`{label} の戻り`, speed, if omoku then 0.25 else AFTER_MIN, AFTER_MAX)
						else
							expectSpeed(`{label} の準備か打つコマの間`, speed, BETWEEN_MIN, PREP_MAX)
						end
					end
				end
			end
		end
	end
end

test(
	"刀セットの 12 項目は、公開したクリップの区間で、打つコマが判定の時刻に来て、区切りの速さが目安に収まる（#141）",
	function()
		expectBukiUtsu("Sekishusai", "Katana", 1)
	end
)

test(
	"斬馬刀セットの 12 項目は、金鬼の攻撃の速さで、打つコマが判定の時刻に来て、区切りの速さが目安に収まる（#141）",
	function()
		expectBukiUtsu("KanaOni", "Zanbato", (Stats.baseOf("KanaOni") :: Stats.Values).AttackSpeed)
	end
)

test(
	"斬馬刀セットは刀セットのクリップを遅くしただけにせず、手裏剣セットの並びとも違う（#141）",
	function()
		local katana = Motions.MeshySources.Bukishu.Katana
		local zanbato = Motions.MeshySources.Bukishu.Zanbato
		local shuriken = Motions.MeshySources.Bukishu.Shuriken
		local sameKatana, sameShuriken = 0, 0
		for _, kind in { "Attack", "ChargeKogeki" } do
			for step, source in (zanbato :: any)[kind] :: { Motions.MeshySource } do
				local clip = source.clip
				if ((katana :: any)[kind] :: { Motions.MeshySource })[step].clip == clip then
					sameKatana += 1
				end
				if ((shuriken :: any)[kind] :: { Motions.MeshySource })[step].clip == clip then
					sameShuriken += 1
				end
			end
		end
		-- どちらも手で作った別のクリップ（#141）
		expect(sameKatana).toBe(0)
		expect(sameShuriken).toBe(0)
	end
)

test(
	"刀セットのモーションは石舟斎の剣術に読める右手の振りを主にし、蹴りと投げのクリップを使わない（#141）",
	function()
		local katana = Motions.MeshySources.Bukishu.Katana
		-- 蹴り（Spartan_Kick・Step_in_High_Kick）と投げ（baseball_pitching）
		local kinshi = { [206] = true, [218] = true, [393] = true }
		for _, kind in { "Attack", "ChargeKogeki" } do
			for _, source in (katana :: any)[kind] :: { Motions.MeshySource } do
				expect(kinshi[source.clip]).toBe(nil)
			end
		end
		-- 手で作った面・袈裟・胴・突きを 1〜4段目に、回転斬りと唐竹割りを 5・6段目に置く
		local clips = {}
		for step, source in katana.Attack do
			clips[step] = source.clip
		end
		expect(clips).toEqual({ 1101, 1102, 1103, 1104, 1105, 1106 })
	end
)

test(
	"石舟斎と金鬼は公開した構えを持ち、構えの無いキャラクターは nil、差し替えの一時 ID を先に使う（#141）",
	function()
		expect(Motions.kamaeContentOf(nil, "Sekishusai", "Tachi")).toBe(`rbxassetid://{Motions.BoneClips[1124]}`)
		expect(Motions.kamaeContentOf(nil, "Sekishusai", "Hashiri")).toBe(`rbxassetid://{Motions.BoneClips[1126]}`)
		expect(Motions.kamaeContentOf(nil, "KanaOni", "Tachi")).toBe(`rbxassetid://{Motions.BoneClips[1225]}`)
		expect(Motions.kamaeContentOf(nil, "KanaOni", "Hashiri")).toBe(`rbxassetid://{Motions.BoneClips[1227]}`)
		expect(Motions.kamaeContentOf(nil, "Jin", "Tachi")).toBe(nil)
		expect(Motions.kamaeContentOf(nil, "Torika", "Hashiri")).toBe(nil)
		local content = "0123456789abcdef0123456789abcdef"
		local tests = { ["Katana KamaeTachi@Bone"] = { id = 0, content = content } }
		expect(Motions.kamaeContentOf(tests, "Sekishusai", "Tachi")).toBe(content)
		expect(Motions.kamaeContentOf(tests, "Sekishusai", "Hashiri")).toBe(`rbxassetid://{Motions.BoneClips[1126]}`)
	end
)

test("中継の姿は金鬼だけが持ち、一時 ID は先に使う（#141）", function()
	expect(Motions.KamaeClips.Zanbato.Naka).toBe(1228)
	expect(Motions.KamaeClips.Katana.Naka).toBe(nil)
	expect(Motions.kamaeContentOf(nil, "Sekishusai", "Naka")).toBe(nil)
	expect(Motions.kamaeContentOf(nil, "KanaOni", "Naka")).toBe(`rbxassetid://{Motions.BoneClips[1228]}`)
	local content = "0123456789abcdef0123456789abcdef"
	local tests = { ["Zanbato KamaeNaka@Bone"] = { id = 0, content = content } }
	expect(Motions.kamaeContentOf(tests, "KanaOni", "Naka")).toBe(content)
end)

test(
	"空中の腕は刃と酉花が両腕、石舟斎が左腕だけで、金鬼と武器種の無い人は標準のまま",
	function()
		expect(Motions.kuchuUdeOf("Jin")).toEqual({ "Left", "Right" })
		expect(Motions.kuchuUdeOf("Torika")).toEqual({ "Left", "Right" })
		expect(Motions.kuchuUdeOf("Sekishusai")).toEqual({ "Left" })
		expect(Motions.kuchuUdeOf("KanaOni")).toBe(nil)
		expect(Motions.kuchuUdeOf("ShikenJonin1")).toBe(nil)
		expect(Motions.kuchuUdeOf("Inai")).toBe(nil)
	end
)

test(
	"空中の腕はジャンプと落下の間だけ効き、行動のモーションの間は効かない",
	function()
		expect(Motions.isKuchuAnimation("10921160088")).toBe(true)
		expect(Motions.isKuchuAnimation("10921159222")).toBe(true)
		expect(Motions.isKuchuAnimation("10921155160")).toBe(false)
		expect(Motions.kuchuUdeOmomiOf(0, 0, 2)).toBe(0)
		expect(Motions.kuchuUdeOmomiOf(0.25, 0, 2)).toBe(0.5)
		expect(Motions.kuchuUdeOmomiOf(1, 0, 2)).toBe(1)
		expect(Motions.kuchuUdeOmomiOf(1, 1, 2)).toBe(0)
		expect(Motions.kuchuUdeOmomiOf(1, 0.5, 2)).toBe(0.5)
	end
)

test("打つコマはどれも早い順に区間の中にある", function()
	for _, slot in Motions.meshySlots() do
		local source = slot.source
		local utsu = source.utsu
		if utsu then
			local last = source.from
			for _, frame in utsu do
				expect(frame > last).toBe(true)
				last = frame
			end
			expect(last < source.to).toBe(true)
		end
	end
end)

test(
	"アウンの棍棒の型は金鬼の公開済みのクリップで、判定の時刻に打ち、準備と戻りが目安に収まる（#108）",
	function()
		local own = Motions.BoneKata.Aun
		local defs = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).Aun
		local z = Motions.BoneBukishu.Zanbato
		local ids: { [number]: boolean } = {}
		for _, id in z.Attack do
			ids[id] = true
		end
		for _, id in z.ChargeKogeki do
			ids[id] = true
		end
		local count = 0
		for kataId, entry in own do
			count += 1
			local label = `Aun {kataId}`
			local source = entry.source
			local utsu = source.utsu :: { number }
			local clip = Motions.MeshyClips[source.clip] :: Motions.MeshyClip
			expect(source.to <= clip.length).toBe(true)
			expect(ids[entry.id]).toBe(true)
			expect(entry.id > 0).toBe(true)
			local timeline = Kata.timelineOf(defs[kataId], 1)
			local duration = ActionState.duration(timeline)
			local times = KogekiYotei.timesOf(timeline)
			expect(#utsu).toBe(#times)
			local segment = Motions.segmentOf(source, clip.length, duration, times)
			local knots = segment.knots :: { Motions.Knot }
			expect(Motions.segmentPosition(segment, times[1])).toBeNear(utsu[1], 0.02)
			for index = 2, #knots do
				local before, after = knots[index - 1], knots[index]
				local speed = (after.clip - before.clip) / (after.at - before.at)
				if index == 2 then
					expectSpeed(`{label} の準備`, speed, 0.15, PREP_MAX)
				elseif index == #knots then
					expectSpeed(`{label} の戻り`, speed, 0.25, AFTER_MAX)
				else
					expectSpeed(`{label} の振り`, speed, 0.8, 1.2)
				end
			end
			expect(Motions.forKata("Aun", kataId, "Bone")).toBe(entry.id)
		end
		expect(count).toBe(5)
	end
)

test(
	"アトザの棍棒の型は金鬼の公開済みのクリップで、最初の判定の時刻に打ち、準備と戻りが目安に収まる（#108）",
	function()
		local own = Motions.BoneKata.Atoza
		local defs = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).Atoza
		local z = Motions.BoneBukishu.Zanbato
		local ids: { [number]: boolean } = {}
		for _, id in z.Attack do
			ids[id] = true
		end
		for _, id in z.ChargeKogeki do
			ids[id] = true
		end
		local count = 0
		for kataId, entry in own do
			count += 1
			local label = `Atoza {kataId}`
			local source = entry.source
			local utsu = source.utsu :: { number }
			local clip = Motions.MeshyClips[source.clip] :: Motions.MeshyClip
			expect(source.to <= clip.length).toBe(true)
			expect(ids[entry.id]).toBe(true)
			expect(entry.id > 0).toBe(true)
			local timeline = Kata.timelineOf(defs[kataId], Config.Stats.Shuryo.AttackSpeed)
			local duration = ActionState.duration(timeline)
			local times = KogekiYotei.timesOf(timeline)
			expect(#utsu).toBe(#times)
			local segment = Motions.segmentOf(source, clip.length, duration, times)
			local knots = segment.knots :: { Motions.Knot }
			expect(Motions.segmentPosition(segment, times[1])).toBeNear(utsu[1], 0.02)
			for index = 2, #knots do
				local before, after = knots[index - 1], knots[index]
				local speed = (after.clip - before.clip) / (after.at - before.at)
				if index == 2 then
					expectSpeed(`{label} の準備`, speed, 0.15, PREP_MAX)
				elseif index == #knots then
					expectSpeed(`{label} の戻り`, speed, 0.25, AFTER_MAX)
				else
					expectSpeed(`{label} の振り`, speed, 0.8, 1.2)
				end
			end
			expect(Motions.forKata("Atoza", kataId, "Bone")).toBe(entry.id)
		end
		expect(count).toBe(6)
	end
)

test(
	"カルマの 鎌・蹴りは公開済みの写しの区間で、打つコマが判定の時刻に来て、速さが目安に収まる（#108）",
	function()
		local own = Motions.BoneKata.Karma
		local defs = (Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }).Karma
		local count = 0
		for kataId, entry in own do
			count += 1
			local label = `Karma {kataId}`
			local source = entry.source
			local utsu = source.utsu :: { number }
			local clip = Motions.MeshyClips[source.clip] :: Motions.MeshyClip
			expect(source.to <= clip.length).toBe(true)
			local published = false
			for _, slot in Motions.meshySlots() do
				if slot.source.clip == source.clip and slot.boneId == entry.id and entry.id > 0 then
					published = true
				end
			end
			if not published then
				error(`{label} の ID {entry.id} は id{source.clip} の公開済みの写しでない`)
			end
			local timeline = Kata.timelineOf(defs[kataId], 1)
			local duration = ActionState.duration(timeline)
			local times = KogekiYotei.timesOf(timeline)
			expect(#utsu).toBe(#times)
			local segment = Motions.segmentOf(source, clip.length, duration, times)
			local knots = segment.knots :: { { at: number, clip: number } }
			expect(#knots).toBe(#utsu + 2)
			expect(Motions.segmentPosition(segment, times[1])).toBeNear(utsu[1], 0.02)
			for index = 2, #knots do
				local before, after = knots[index - 1], knots[index]
				local speed = (after.clip - before.clip) / (after.at - before.at)
				if index == #knots then
					expectSpeed(`{label} の戻り`, speed, AFTER_MIN, AFTER_MAX)
				else
					expectSpeed(`{label} の準備と打つコマの間`, speed, BETWEEN_MIN, PREP_MAX)
				end
			end
			expect(Motions.forKata("Karma", kataId, "Bone")).toBe(entry.id)
			expect(Motions.sourceForKata("Karma", kataId, "Bone")).toBe(source)
		end
		expect(count).toBe(2)
		-- 薙ぎと回しと瞳術と無双は項目が無く、待機のまま腕と胸と頭の骨を書く（KusariController）
		for _, kataId in { "KarmaNage", "KarmaMawashi", "KarmaHitomi", "KarmaMusou" } do
			expect(Motions.forKata("Karma", kataId, "Bone")).toBe(0)
		end
	end
)

test(
	"無刀取りは骨の体だけ区間の列で流し、窓口の差し替えがあれば列を使わない",
	function()
		local list = Motions.renzokuOf(nil, "Sekishusai", "Ougi", "Bone")
		expect(list).toBe(Motions.BoneOugiRenzoku.MutoDori)
		expect(Motions.renzokuOf(nil, "Sekishusai", "Ougi", "R15")).toBe(nil)
		expect(Motions.renzokuOf(nil, "Sekishusai", "Attack", "Bone")).toBe(nil)
		expect(Motions.renzokuOf(nil, "Jin", "Ougi", "Bone")).toBe(nil)
		local label = Motions.actionLabelOf("Sekishusai", "Ougi", nil) :: string
		local tests = { [Motions.testKeyOf(label, "Bone")] = { id = 5 } }
		expect(Motions.renzokuOf(tests :: any, "Sekishusai", "Ougi", "Bone")).toBe(nil)
		-- 差し替えは R15 の項目には当たらない
		local r15 = { [Motions.testKeyOf(label, "R15")] = { id = 5 } }
		expect(Motions.renzokuOf(r15 :: any, "Sekishusai", "Ougi", "Bone")).toBe(list)
	end
)

test(
	"無刀取りの区間の列は行動の頭から終わりまで隙間なく続き、公開済みの石舟斎のクリップの中で流す",
	function()
		local list = Motions.BoneOugiRenzoku.MutoDori
		local timeline = Config.Ougi.Timelines.MutoDori
		local ids = Motions.idsOf("Sekishusai", "Bone")
		expect(list[1].hajime).toBe(0)
		expect(list[#list].owari).toBeNear(ActionState.duration(timeline))
		for index, koma in list do
			if index > 1 then
				expect(koma.hajime).toBeNear(list[index - 1].owari)
			end
			expect(koma.owari > koma.hajime).toBe(true)
			local clip = Motions.MeshyClips[koma.source.clip]
			expect(clip ~= nil).toBe(true)
			expect(koma.source.from >= 0).toBe(true)
			expect(koma.source.to <= clip.length).toBe(true)
			expect(koma.source.to > koma.source.from).toBe(true)
			-- 武器種の項目と同じ本なので、読み込みの先回りに入っている（公開していないクリップを使わない）
			expect(table.find(ids, Motions.BoneClips[koma.source.clip]) ~= nil).toBe(true)
			-- 流す速さは目安（準備と打つコマの間が 5 以下）の中
			local speed = (koma.source.to - koma.source.from) / (koma.owari - koma.hajime)
			expect(speed > 0.4 and speed <= 5).toBe(true)
		end
	end
)

test(
	"ガードカウンターの区間の列は、案の時間割をつなぎ目なく埋め、打つコマが判定の時刻に来て、骨の体の公開済みのクリップだけを使う（#56）",
	function()
		for characterId, bukishu in { Jin = "Shuriken", Torika = "Doku", Sekishusai = "Katana", KanaOni = "Zanbato" } do
			for _, an in GuardCounterJikan.ANS do
				local timeline = GuardCounterJikan.timelineOf(an)
				local duration = ActionState.duration(timeline)
				local list =
					Motions.renzokuOf(nil, characterId, "GuardCounter", "Bone", duration) :: { Motions.RenzokuKoma }
				expect(list[1].hajime).toBeNear(0)
				expect(list[#list].owari).toBeNear(duration)
				local utsuSu = 0
				local ids = Motions.idsOf(characterId, "Bone")
				for index, koma in list do
					if index > 1 then
						expect(koma.hajime).toBeNear(list[index - 1].owari)
					end
					expect(koma.owari > koma.hajime).toBe(true)
					local clip = Motions.MeshyClips[koma.source.clip] :: Motions.MeshyClip
					expect(koma.source.from >= 0 and koma.source.to <= clip.length).toBe(true)
					-- 骨の体の公開済みの ID（R15 の ID と混ぜない）で、読み込みの先回りの一覧に入っている
					local id = Motions.BoneClips[koma.source.clip]
					expect(id ~= nil and id > 0).toBe(true)
					expect(table.find(ids, id) ~= nil).toBe(true)
					local utsuAt = koma.utsuAt
					local jikan = koma.owari - koma.hajime
					if utsuAt then
						utsuSu += 1
						expect(utsuAt[1]).toBeNear(timeline.Startup)
						local keika = utsuAt[1] - koma.hajime
						local segment = Motions.segmentOf(koma.source, clip.length, jikan, { keika })
						expect(segment.knots ~= nil).toBe(true)
						expect(Motions.segmentPosition(segment, keika)).toBeNear(
							(koma.source.utsu :: { number })[1],
							1e-9
						)
						-- 振りは 5 倍まで、戻りは目安の中（遅い溜めは等速より遅い）
						local furi, tsugi = Motions.segmentPiece(segment, keika - 1e-3)
						expect(furi > 0 and furi <= 5).toBe(true)
						expect(tsugi).toBeNear(keika)
						local modori = Motions.segmentPiece(segment, keika + 1e-3)
						expect(modori >= 0.6 and modori <= 3).toBe(true)
					else
						local speed = (koma.source.to - koma.source.from) / jikan
						expect(speed > 0 and speed <= 5).toBe(true)
					end
				end
				expect(utsuSu).toBe(1)
			end
			-- R15 の体は列で流さない
			expect(Motions.renzokuOf(nil, characterId, "GuardCounter", "R15", 1.35)).toBe(nil)
			-- 窓口で差し替えた項目は1本で流す
			local tests: any = { [`{bukishu} GuardCounter@Bone`] = { id = 5 } }
			expect(Motions.renzokuOf(tests, characterId, "GuardCounter", "Bone", 1.35)).toBe(nil)
		end
	end
)

test(
	"ガードカウンターの区間の列は、キャラクターごとに違う動きになる（受け→溜め→返し。#56）",
	function()
		local function clipsOf(characterId: string): string
			local list = Motions.renzokuOf(nil, characterId, "GuardCounter", "Bone") :: { Motions.RenzokuKoma }
			local clips = {}
			for _, koma in list do
				table.insert(clips, tostring(koma.source.clip))
			end
			return table.concat(clips, ",")
		end
		local seen: { [string]: boolean } = {}
		for _, characterId in { "Jin", "Torika", "Sekishusai", "KanaOni" } do
			local clips = clipsOf(characterId)
			expect(seen[clips]).toBe(nil)
			seen[clips] = true
		end
		-- 刃は id200、酉花は横に払う id133、石舟斎は通常の1段目（1101）を使わず一閃の 1111、金鬼は振りかぶりの 1203 の後に専用の 1224
		expect(clipsOf("Jin")).toBe("140,127,200")
		expect(clipsOf("Torika")).toBe("140,133")
		expect(clipsOf("Sekishusai")).toBe("1123,1111")
		expect(clipsOf("KanaOni")).toBe("1223,1203,1224")
		-- 金鬼の振りかぶりは担ぎ上げ切るコマ（0.4）まで流し、飛ばさない
		local zanbato = Motions.renzokuOf(nil, "KanaOni", "GuardCounter", "Bone") :: { Motions.RenzokuKoma }
		expect(zanbato[2].source.to >= 0.4).toBe(true)
		-- 叩き落としは判定の時刻に刃が床へ届く
		expect((zanbato[3].source.utsu :: { number })[1]).toBe(0.12)
	end
)

test(
	"ガードカウンターの C4 参考案の区間の列は、各キャラクターの C4 のクリップの打つコマが判定の時刻に来て、時間割をつなぎ目なく埋める（#56）",
	function()
		local c4Clip = { Jin = 127, Torika = 393, Sekishusai = 1114, KanaOni = 1214 }
		local seen: { [string]: boolean } = {}
		for characterId, bukishu in { Jin = "Shuriken", Torika = "Doku", Sekishusai = "Katana", KanaOni = "Zanbato" } do
			-- C4 のクリップと打つコマは、その武器種の C4 の項目と同じ
			local c4 = Motions.MeshySources.Bukishu[bukishu].ChargeKogeki[4]
			expect(c4.clip).toBe(c4Clip[characterId])
			for _, an in GuardCounterJikan.ANS do
				local timeline = GuardCounterJikan.timelineOf(an)
				local duration = ActionState.duration(timeline)
				local list =
					Motions.renzokuOf(nil, characterId, "GuardCounter", "Bone", duration, "C4") :: { Motions.RenzokuKoma }
				expect(list[1].hajime).toBeNear(0)
				expect(list[#list].owari).toBeNear(duration)
				local ids = Motions.idsOf(characterId, "Bone")
				local utsuSu = 0
				for index, koma in list do
					if index > 1 then
						expect(koma.hajime).toBeNear(list[index - 1].owari)
					end
					expect(koma.owari > koma.hajime).toBe(true)
					local clip = Motions.MeshyClips[koma.source.clip] :: Motions.MeshyClip
					expect(koma.source.from >= 0 and koma.source.to <= clip.length).toBe(true)
					local id = Motions.BoneClips[koma.source.clip]
					expect(id ~= nil and id > 0).toBe(true)
					expect(table.find(ids, id) ~= nil).toBe(true)
					local utsuAt = koma.utsuAt
					local jikan = koma.owari - koma.hajime
					if utsuAt then
						utsuSu += 1
						-- 返しの区間は C4 のクリップで、C4 の打つコマが反撃の判定の時刻に来る
						expect(koma.source.clip).toBe(c4.clip)
						expect((koma.source.utsu :: { number })[1]).toBe((c4.utsu :: { number })[1])
						expect(utsuAt[1]).toBeNear(timeline.Startup)
						local keika = utsuAt[1] - koma.hajime
						local segment = Motions.segmentOf(koma.source, clip.length, jikan, { keika })
						expect(Motions.segmentPosition(segment, keika)).toBeNear((c4.utsu :: { number })[1], 1e-9)
						local furi = Motions.segmentPiece(segment, keika - 1e-3)
						expect(furi > 0 and furi <= 5).toBe(true)
						local modori = Motions.segmentPiece(segment, keika + 1e-3)
						expect(modori >= 0.6 and modori <= 3).toBe(true)
					else
						local speed = (koma.source.to - koma.source.from) / jikan
						expect(speed > 0 and speed <= 5).toBe(true)
					end
				end
				expect(utsuSu).toBe(1)
				-- 現行（省いても同じ）の列は変わらない
				local genko = Motions.renzokuOf(nil, characterId, "GuardCounter", "Bone", duration, "Genko")
				expect(genko).toEqual(Motions.renzokuOf(nil, characterId, "GuardCounter", "Bone", duration))
				expect(genko ~= nil and (genko :: { Motions.RenzokuKoma })[#genko :: any].source.clip ~= c4.clip).toBe(
					true
				)
			end
			local clips = {}
			for _, koma in
				Motions.renzokuOf(nil, characterId, "GuardCounter", "Bone", nil, "C4") :: { Motions.RenzokuKoma }
			do
				table.insert(clips, tostring(koma.source.clip))
			end
			local kagi = table.concat(clips, ",")
			expect(seen[kagi]).toBe(nil)
			seen[kagi] = true
			-- 閃きの案（#56。既定）の動きは C4 参考案と同じ列
			expect(Motions.renzokuOf(nil, characterId, "GuardCounter", "Bone", nil, "Hirameki")).toEqual(
				Motions.renzokuOf(nil, characterId, "GuardCounter", "Bone", nil, "C4")
			)
			-- R15 の体と、窓口で差し替えた項目は列で流さない
			expect(Motions.renzokuOf(nil, characterId, "GuardCounter", "R15", 1.35, "C4")).toBe(nil)
			local tests: any = { [`{bukishu} GuardCounter@Bone`] = { id = 5 } }
			expect(Motions.renzokuOf(tests, characterId, "GuardCounter", "Bone", 1.35, "C4")).toBe(nil)
		end
		expect(seen["140,127,127"]).toBe(true)
		expect(seen["140,393,393"]).toBe(true)
		expect(seen["1123,1114"]).toBe(true)
		expect(seen["1223,1214,1214,1214"]).toBe(true)
	end
)

-- #56 の PM判断 2026-11-10 22:42（本人「振りかぶりモーションはあれでいい。反撃の攻撃が出るときは C4 で」）
test(
	"ガードカウンターの攻撃の所（打つ直前と、打ってから 0.2 秒）は、通常の C4 と同じ速さで流す（#56）",
	function()
		for characterId, bukishu in { Jin = "Shuriken", Torika = "Doku", Sekishusai = "Katana", KanaOni = "Zanbato" } do
			-- 通常の C4 の、打つ直前と直後の速さ（クリップの秒 / 行動の秒）
			local timeline = KogekiYotei.of(characterId, "ChargeKogeki", 4, nil) :: ActionState.Timeline
			local c4 = Motions.sourceOf(bukishu, "ChargeKogeki", 4) :: Motions.MeshySource
			local times = KogekiYotei.timesOf(timeline)
			local tsujo = Motions.segmentOf(c4, 100, ActionState.duration(timeline), times)
			local mae = Motions.segmentPiece(tsujo, times[1] - 1e-3)
			local ato = Motions.segmentPiece(tsujo, times[1] + 1e-3)
			local list =
				Motions.renzokuOf(nil, characterId, "GuardCounter", "Bone", 1.35, "Hirameki") :: { Motions.RenzokuKoma }
			local mita = false
			for _, koma in list do
				local utsuAt = koma.utsuAt
				if utsuAt then
					mita = true
					expect(utsuAt[1]).toBeNear(Config.GuardCounter.Timeline.Startup)
					local keika = utsuAt[1] - koma.hajime
					local segment = Motions.segmentOf(koma.source, 100, koma.owari - koma.hajime, { keika })
					expect(Motions.segmentPiece(segment, keika - 1e-3)).toBeNear(mae, 0.03)
					expect(Motions.segmentPiece(segment, keika + 1e-3)).toBeNear(ato, 0.03)
					expect(Motions.segmentPiece(segment, keika + 0.19)).toBeNear(ato, 0.03)
				end
			end
			expect(mita).toBe(true)
			-- 行動の長さは変えない
			expect(list[#list].owari).toBeNear(1.35)
		end
	end
)

test(
	"区間の列の予定は、遅れて知った分の過ぎた区間を飛ばし、途中の区間は待たずに流す（#56）",
	function()
		local list = Motions.renzokuOf(nil, "Jin", "GuardCounter", "Bone") :: { Motions.RenzokuKoma }
		local zenbu = Motions.renzokuYoteiOf(list, 1, 0)
		expect(#zenbu).toBe(3)
		expect(zenbu[1].machi).toBeNear(0)
		expect(zenbu[2].machi).toBeNear(list[2].hajime)
		-- 最初の区間の途中で知ったら、最初の区間から流すが待たない
		local totyu = Motions.renzokuYoteiOf(list, 1, 0.1)
		expect(#totyu).toBe(3)
		expect(totyu[1].machi < 0).toBe(true)
		-- 2つ目の区間に入ってから知ったら、最初の区間は飛ばす（溜めを頭から流し直さない）
		local okure = Motions.renzokuYoteiOf(list, 1, list[1].owari + 0.05)
		expect(#okure).toBe(2)
		expect(okure[1].item).toBe(list[2])
		expect(okure[1].machi < 0).toBe(true)
		expect(okure[2].machi > 0).toBe(true)
		-- 終わった後に知ったら何も流さない
		expect(#Motions.renzokuYoteiOf(list, 1, list[#list].owari + 0.01)).toBe(0)
	end
)

test("無刀取りの区間の列は、斬るコマが判定の時刻に来る", function()
	local list = Motions.BoneOugiRenzoku.MutoDori
	local hits = ActionState.hits(Config.Ougi.Timelines.MutoDori)
	-- 行動の秒 at のときに流している区間とクリップの秒
	local function clipAt(at: number): (number, number)
		for _, koma in list do
			if at >= koma.hajime and at < koma.owari then
				local segment = Motions.segmentOf(
					koma.source,
					10,
					koma.owari - koma.hajime,
					if koma.utsuAt then { koma.utsuAt[1] - koma.hajime } else nil
				)
				return koma.source.clip, Motions.segmentPosition(segment, at - koma.hajime)
			end
		end
		error("区間が無い")
	end
	-- 打ち上げは C4 の一周の途中（打つコマ 0.32）
	local clip1, position1 = clipAt(hits[1].at)
	expect(clip1).toBe(1114)
	expect(math.abs(position1 - 0.32) < 0.02).toBe(true)
	-- 連斬の1〜5回目は C5 の片手の5回の斬り（0.2・0.33・0.46・0.59・0.72）
	for index, koma in { 0.2, 0.33, 0.46, 0.59, 0.72 } do
		local clip, position = clipAt(hits[index + 1].at)
		expect(clip).toBe(1115)
		expect(math.abs(position - koma) < 0.02).toBe(true)
	end
	-- 連斬の6回目は回転斬りの斬り（0.18）
	local clip7, position7 = clipAt(hits[7].at)
	expect(clip7).toBe(1105)
	expect(math.abs(position7 - 0.18) < 0.02).toBe(true)
	-- 最後の一撃は C5 の両手の払い（0.95）
	local clipLast, positionLast = clipAt(hits[#hits].at)
	expect(clipLast).toBe(1115)
	expect(positionLast).toBeNear(0.95)
end)

test(
	"敵のガードの構えは、骨の体なら武器種のガードのクリップを流し、ID が 0 の R15 の体は流さない（#108）",
	function()
		for _, id in { "Karma", "Aun", "Atoza", "ShikenJonin1" } do
			local content, source = Motions.kamaeOf(id, "Bone")
			expect(content ~= nil).toBe(true)
			expect(source ~= nil).toBe(true)
		end
		-- 武器種の決まっていない NPC は刀のガード
		expect((Motions.kamaeOf("Karma", "Bone"))).toBe(
			Motions.contentOf(Motions.actionOf("Katana", "Guard", nil, "Bone"))
		)
		expect((Motions.kamaeOf("Karma", "R15"))).toBe(
			Motions.contentOf(Motions.actionOf("Katana", "Guard", nil, "R15"))
		)
	end
)

test("区間の列は行動の長さに合わせて伸び縮みさせる", function()
	local list = Motions.BoneOugiRenzoku.MutoDori
	local base = list[#list].owari
	expect(Motions.renzokuScaleOf(list, base)).toBeNear(1)
	expect(Motions.renzokuScaleOf(list, base * 2)).toBeNear(2)
	expect(Motions.renzokuScaleOf(list, nil)).toBe(1)
	expect(Motions.renzokuScaleOf(list, 0)).toBe(1)
	expect(Motions.renzokuScaleOf(list, math.huge)).toBe(1)
end)

-- 仮の役の試験用の型（#194 の PM判断 2026-11-20 11:45）
local KARI = Config.Kata.Kari :: Config.KariKataSection

test(
	"試験用の型のクリップは公開済みの写しで、区間を等速で流し、打つコマが判定の時刻に来る（#194）",
	function()
		local own = Motions.BoneKariKata
		local actual: { [string]: boolean } = {}
		for kataId in own do
			actual[kataId] = true
		end
		local expected: { [string]: boolean } = {}
		for _, list in KARI.Kata do
			for kataId, def in list do
				expected[kataId] = true
				local label = `BoneKariKata {kataId}`
				local entry = own[kataId]
				local source = entry.source
				local clip = Motions.MeshyClips[source.clip] :: Motions.MeshyClip
				-- ID はそのクリップの公開済みの骨の体の写し。予備の id132（火遁と同じ写し）は割り当てない
				expect(entry.id).toBe(Motions.BoneClips[source.clip])
				expect(entry.id > 0).toBe(true)
				expect(source.clip ~= 132).toBe(true)
				expect(entry.id ~= Motions.BoneClips[132]).toBe(true)
				expect(source.from >= 0 and source.to <= clip.length and source.from < source.to).toBe(true)
				local utsu = source.utsu or {}
				-- 攻撃の速さが違っても（首領 1.44・兵站切断 0.8）同じ長さで、どの区切りも速さ 1
				for _, rate in { 1, 1.44, 0.8 } do
					local timeline = Kata.timelineOf(def, rate)
					local duration = ActionState.duration(timeline)
					expect(duration).toBeNear(source.to - source.from, 1e-6)
					local times = KogekiYotei.timesOf(timeline)
					expect(#utsu).toBe(#times)
					local segment = Motions.segmentOf(source, clip.length, duration, times)
					expect(segment.start).toBeNear(source.from, 1e-6)
					expect(segment.stop).toBeNear(source.to, 1e-6)
					local knots = segment.knots
					if #utsu == 0 then
						-- 打つコマの無い型（狐白の変わり身の候補）は折れ線にせず丸ごと等速
						expect(knots).toBe(nil)
						expect(segment.speed).toBeNear(1, 1e-6)
					else
						if not knots or #knots ~= #utsu + 2 then
							error(
								`{label} の折れ線の節が打つコマの数と合わない（攻撃の速さ {rate}）`
							)
						end
						for index, frame in utsu do
							expect(times[index]).toBeNear(frame - source.from, 1e-6)
							expect(Motions.segmentPosition(segment, times[index])).toBeNear(frame, 1e-6)
						end
						for index = 2, #knots do
							local before, after = knots[index - 1], knots[index]
							expect((after.clip - before.clip) / (after.at - before.at)).toBeNear(1, 1e-6)
						end
					end
					-- 途中の位置も、区間の頭から経った秒だけ進んだ所
					for _, at in { 0, duration * 0.25, duration * 0.5, duration * 0.9, duration } do
						expect(Motions.segmentPosition(segment, at)).toBeNear(source.from + at, 1e-6)
					end
				end
			end
		end
		expect(actual).toEqual(expected)
		-- PM判断の区間とアセット ID
		expect(own.KariSakuyaNage.id).toBe(78255828474738)
		expect(own.KariSakuyaNage.source.from).toBe(1)
		expect(own.KariSakuyaNage.source.to).toBe(3.1)
		expect(own.KariSakuyaKuchiyose.id).toBe(97281595401092)
		-- 口寄せは、手を上げた溜めの途中から、手が地面に着くコマ（1.83）を経て、立ち上がる途中まで（PM判断 2026-11-20 13:45）
		expect(own.KariSakuyaKuchiyose.source.from).toBe(0.93)
		expect(own.KariSakuyaKuchiyose.source.to).toBe(2.8)
		expect(own.KariSakuyaKuchiyose.source.utsu).toEqual({ 1.83 })
		-- 手裏剣の C4 の区間（同じクリップ）は変えていない
		local c4 = Motions.MeshySources.Bukishu.Shuriken.ChargeKogeki[4]
		expect(c4.clip).toBe(127)
		expect(c4.from).toBe(1.4)
		expect(c4.to).toBe(3.033)
		expect(own.KariGanziJutsu.id).toBe(79297112154727)
		expect(own.KariGanziJutsu.source.from).toBe(0)
		expect(own.KariGanziJutsu.source.to).toBe(2.7)
		expect(own.KariKohakuKawarimi.id).toBe(131749452150575)
		expect(own.KariKohakuKawarimi.source.from).toBe(0)
		expect(own.KariKohakuKawarimi.source.to).toBe(1.2)
	end
)

test(
	"試験用の型を足しても、仮の役の今の型のクリップと先に読み込む ID は今までと同じ（#194）",
	function()
		local ima: { string } = {}
		for kataId in Config.Kata.Jonin do
			table.insert(ima, kataId)
		end
		for kataId in Config.Kata.Shuryo do
			table.insert(ima, kataId)
		end
		for characterId in KARI.Yaku do
			-- 仮の役は武器種の決まっていない NPC で、キャラクターごとの項目を持たない（今の型は刀の型のクリップ）
			expect(Motions.BoneKata[characterId]).toBe(nil)
			for _, kataId in ima do
				local katana = Motions.BoneKataKatana[kataId]
				expect(katana ~= nil).toBe(true)
				expect(Motions.ownKataOf(characterId, kataId, "Bone")).toBe(katana)
				expect(Motions.forKata(characterId, kataId, "Bone")).toBe(katana.id)
				expect(Motions.sourceForKata(characterId, kataId, "Bone")).toBe(katana.source)
				local content, source = Motions.chooseKata(nil, characterId, kataId, "Bone")
				expect(content).toBe(`rbxassetid://{katana.id}`)
				expect(source).toBe(katana.source)
				-- 今の型と試験の上忍の引き方が同じ
				expect(Motions.forKata(characterId, kataId, "R15")).toBe(Motions.forKata("ShikenJonin1", kataId, "R15"))
			end
			-- 試験用の型は骨の体だけで、R15 の体には流すものが無い
			for kataId, entry in Motions.BoneKariKata do
				expect(Motions.ownKataOf(characterId, kataId, "Bone")).toBe(entry)
				expect(Motions.forKata(characterId, kataId, "Bone")).toBe(entry.id)
				expect(Motions.sourceForKata(characterId, kataId, "Bone")).toBe(entry.source)
				expect(Motions.ownKataOf(characterId, kataId, "R15")).toBe(nil)
				expect(Motions.forKata(characterId, kataId, "R15")).toBe(0)
				expect((Motions.chooseKata(nil, characterId, kataId, "R15"))).toBe(nil)
				-- 窓口の SetMotion の差し替えの項目は無い（刀セットの項目を差し替えても、この型には効かない）
				expect(Motions.kataLabelOf(characterId, kataId)).toBe(nil)
			end
		end
		-- 型 ID は今の型・キャラクターごとの型のどれとも重ならない（今の引き方に割り込まない）
		for kataId in Motions.BoneKariKata do
			expect(Motions.Kata[kataId]).toBe(nil)
			expect(Motions.BoneKataKatana[kataId]).toBe(nil)
			for _, list in Motions.BoneKata do
				expect(list[kataId]).toBe(nil)
			end
		end
		-- クライアントが先に読み込む ID は、今の型の表だけから作る
		local found: { [number]: boolean } = {}
		for _, list in Motions.BoneKata do
			for _, entry in list do
				found[entry.id] = true
			end
		end
		for _, entry in Motions.BoneKataKatana do
			found[entry.id] = true
		end
		local ids: { number } = {}
		for id in found do
			if id > 0 then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		expect(Motions.kataIds()).toEqual(ids)
	end
)

-- 付いてくる人物の人物ごとの攻撃（#194 の PM追記 2026-11-23）
test(
	"付いてくる 4 人の攻撃は人物ごとに違う公開済みの区間で、打つコマが当たりの時（KiruMa 秒後）に来る",
	function()
		local kiruMa = Config.Tsuiju.Kogeki.KiruMa
		local seen: { [string]: string } = {}
		local kazu = 0
		for id, source in Motions.BoneTsuijuKogeki do
			kazu += 1
			local character = Characters.get(id) :: Characters.Character
			expect(character.kari).toBe(true)
			-- 公開済みの写しだけ（新しく公開するものは無い）
			local clipId = Motions.BoneClips[source.clip]
			expect(clipId ~= nil and clipId > 0).toBe(true)
			local content, got = Motions.tsuijuKogekiOf(id)
			expect(content).toBe(`rbxassetid://{clipId}`)
			expect(got).toBe(source)
			-- 人物ごとに違う区間（下忍の攻撃とも違う）
			local key = `{source.clip}:{source.from}`
			if seen[key] then
				error(`{id} と {seen[key]} の攻撃が同じ区間`)
			end
			seen[key] = id
			local genin = Motions.BoneGeninSources.Attack
			expect(source.clip == genin.clip and source.from == genin.from).toBe(false)
			-- 打つコマは 1 つで、区間の頭から KiruMa 秒後（当たりは変えずに、動きを当たりへ合わせる）
			local utsu = source.utsu :: { number }
			expect(#utsu).toBe(1)
			expect(math.abs(utsu[1] - source.from - kiruMa) < 0.011).toBe(true)
			expect(source.to > utsu[1]).toBe(true)
			-- 次の攻撃（Kankaku 秒後）までに終わる
			expect(source.to - source.from < Config.Tsuiju.Kogeki.Kankaku).toBe(true)
		end
		expect(kazu).toBe(4)
		-- 段の表の付いてくる人物は全員持つ
		for _, teigi in (Dankai.get("Iga2Shin") :: Dankai.Teigi).tsuiju or {} do
			expect(Motions.BoneTsuijuKogeki[teigi.id] ~= nil).toBe(true)
		end
		expect(Motions.tsuijuKogekiOf("Jin")).toBe(nil)
	end
)
