--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local GuardOshi = require("./GuardOshi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local PARAMS = Config.Guard.Oshi
local MOTO = vector.create(0, 0, -5)
local BETSU = vector.create(5, 0, 0)

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

test(
	"通常は 0.6 スタッド 0.12 秒、吹き飛びと打ち上げは強打で 1.2 スタッド 0.16 秒（#56 の PM判断 2026-11-04 20:47）",
	function()
		for _, reaction in { "None", "Flinch", "Kizetsu" } :: { Config.Reaction } do
			local _, kekka = GuardOshi.kimeru(PARAMS, GuardOshi.new(), 10, MOTO, reaction)
			expect(kekka.kyori).toBe(0.6)
			expect(kekka.byo).toBe(0.12)
			expect(kekka.kyoda).toBe(false)
		end
		for _, reaction in { "Knockback", "Launch" } :: { Config.Reaction } do
			local _, kekka = GuardOshi.kimeru(PARAMS, GuardOshi.new(), 10, MOTO, reaction)
			expect(kekka.kyori).toBe(1.2)
			expect(kekka.byo).toBe(0.16)
			expect(kekka.kyoda).toBe(true)
		end
	end
)

test(
	"同じ攻撃元の同じ瞬間の当たりは1回に数え、離れた時刻や別の攻撃元は別に数える（#56）",
	function()
		local jotai, first = GuardOshi.kimeru(PARAMS, GuardOshi.new(), 10, MOTO, "Flinch")
		expect(first.choufuku).toBe(false)
		local dup, second = GuardOshi.kimeru(PARAMS, jotai, 10 + PARAMS.Doji, MOTO, "Flinch")
		expect(second.choufuku).toBe(true)
		expect(second.kyori).toBe(0)
		expect(GuardOshi.gokei(PARAMS, dup, 10)).toBe(0.6)
		local _, later = GuardOshi.kimeru(PARAMS, jotai, 10.1, MOTO, "Flinch")
		expect(later.choufuku).toBe(false)
		expect(later.kyori).toBe(0.6)
		local _, other = GuardOshi.kimeru(PARAMS, jotai, 10, BETSU, "Flinch")
		expect(other.choufuku).toBe(false)
		expect(other.kyori).toBe(0.6)
	end
)

test(
	"窓の中の距離の合計は上限で打ち切り、速さを変えず、窓が過ぎたら戻す（#56）",
	function()
		local jotai = GuardOshi.new()
		local total = 0
		-- 0.1 秒ごとに強打を受け続ける
		local kekkaList: { GuardOshi.Kekka } = {}
		for index = 1, 4 do
			local kekka
			jotai, kekka = GuardOshi.kimeru(PARAMS, jotai, 10 + index * 0.1, MOTO, "Knockback")
			total += kekka.kyori
			table.insert(kekkaList, kekka)
		end
		expect(near(total, PARAMS.Joshi)).toBe(true)
		-- 2回目で残りの 0.6 に打ち切る
		expect(kekkaList[1].kyori).toBe(1.2)
		expect(kekkaList[2].uchikiri).toBe(true)
		expect(near(kekkaList[2].kyori, 0.6)).toBe(true)
		expect(near(kekkaList[2].byo / kekkaList[2].kyori, kekkaList[1].byo / kekkaList[1].kyori)).toBe(true)
		-- 使い切ったら動かさない
		expect(kekkaList[3].kyori).toBe(0)
		expect(kekkaList[3].byo).toBe(0)
		-- 窓が過ぎたら戻る
		local _, again = GuardOshi.kimeru(PARAMS, jotai, 10.4 + PARAMS.Mado, MOTO, "Knockback")
		expect(again.kyori).toBe(1.2)
		expect(again.uchikiri).toBe(false)
	end
)

test("引数の状態を書き換えない（#56）", function()
	local jotai = GuardOshi.new()
	GuardOshi.kimeru(PARAMS, jotai, 10, MOTO, "Flinch")
	expect(#jotai.rireki).toBe(0)
	expect(jotai.saigoAt).toBe(nil)
end)

test(
	"押し戻しは硬直より短く、上限は強打の距離以上（#56。解除と回避の入力を止めない）",
	function()
		local koochoku = ActionState.duration(Config.Action.GuardHit)
		expect(PARAMS.Tsujo.Byo < koochoku).toBe(true)
		expect(PARAMS.Kyoda.Byo < koochoku).toBe(true)
		expect(PARAMS.Joshi >= PARAMS.Kyoda.Kyori).toBe(true)
		expect(PARAMS.Doji < PARAMS.Mado).toBe(true)
		-- 滑りの分を引いても動く
		expect(PARAMS.Suberi < PARAMS.Tsujo.Kyori).toBe(true)
	end
)
