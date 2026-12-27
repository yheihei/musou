--!strict
local ActionState = require("./ActionState")
local Characters = require("./Characters")
local Config = require("./Config")
local Hirumi = require("./Hirumi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Config.luau の値を調整してもテストが揺れないよう、窓の値を固定する
local PARAMS: Hirumi.Params = { Byo = 0.3, Gendo = 1.2, Taisei = 2, Tsunagi = 1, Kaeshi = 0.3 }

-- interval 秒ごとに count 回、時刻 start からのけぞりの攻撃を当て、決め方の並びと最後の状態を返す
local function utsu(
	params: Hirumi.Params,
	jotai: Hirumi.Jotai,
	start: number,
	interval: number,
	count: number
): ({ Hirumi.Kekka }, Hirumi.Jotai)
	local list = {}
	local current = jotai
	for index = 1, count do
		local kekka = Hirumi.kimeru(params, current, start + (index - 1) * interval, false)
		table.insert(list, kekka)
		current = kekka.jotai
	end
	return list, current
end

test("初めてのけぞりの攻撃を受けたら Byo 秒のけぞり、合計にその秒数を足す", function()
	local kekka = Hirumi.kimeru(PARAMS, Hirumi.new(), 10, false)
	expect(kekka.kimekata).toBe("Hirumu")
	expect(kekka.akeru).toBeNear(10.3)
	expect(kekka.taiseiHajime).toBe(false)
	expect(kekka.jotai.tsumi).toBeNear(0.3)
	expect(kekka.jotai.kaisu).toBe(1)
end)

test(
	"のけぞりの最中に受けたら、受けた時刻から Byo 秒へ延ばし、合計には延びた分だけ足す",
	function()
		local first = Hirumi.kimeru(PARAMS, Hirumi.new(), 10, false)
		local second = Hirumi.kimeru(PARAMS, first.jotai, 10.2, false)
		expect(second.kimekata).toBe("Hirumu")
		expect(second.akeru).toBeNear(10.5)
		expect(second.jotai.tsumi).toBeNear(0.5)
		expect(second.jotai.kaisu).toBe(2)
	end
)

test("同じ時刻の多段の当たりは、のけぞりも合計も1回分", function()
	local first = Hirumi.kimeru(PARAMS, Hirumi.new(), 10, false)
	local same = Hirumi.kimeru(PARAMS, first.jotai, 10, false)
	expect(same.akeru).toBeNear(10.3)
	expect(same.jotai.tsumi).toBeNear(0.3)
end)

test(
	"殴り続けると、合計が Gendo に届いた当たりののけぞりは通し、明けてから Taisei 秒は踏ん張る（無期限に延ばさない）",
	function()
		-- 0.3 秒ごとに当てると、1回ごとに 0.3 秒延び、4回目で合計 1.2 秒に届く
		local list, jotai = utsu(PARAMS, Hirumi.new(), 10, 0.3, 8)
		for index = 1, 4 do
			expect(list[index].kimekata).toBe("Hirumu")
		end
		expect(list[4].taiseiHajime).toBe(true)
		expect(list[4].akeru).toBeNear(11.2)
		for index = 5, 8 do
			expect(list[index].kimekata).toBe("Taisei")
			expect(list[index].akeru).toBe(nil)
		end
		expect(jotai.taiseiMade).toBeNear(13.2)
		-- 動けない時間は Gendo（とその当たりの Byo）まで
		expect(Hirumi.taiseiChu(jotai, 11.1)).toBe(true)
		expect(Hirumi.taiseiChu(jotai, 13.25)).toBe(false)
	end
)

test("最後の反応が明けてから Tsunagi 秒より後に受けたら、合計を数え直す", function()
	local _, jotai = utsu(PARAMS, Hirumi.new(), 10, 0.3, 3)
	expect(jotai.tsumi).toBeNear(0.9)
	-- 明けるのは 10.9。Tsunagi の中なら続き、合計 1.2 秒に届いて踏ん張る間に入る（次の連なりは数え直す）
	local inside = Hirumi.kimeru(PARAMS, jotai, 11.85, false)
	expect(inside.taiseiHajime).toBe(true)
	expect(inside.jotai.tsumi).toBe(0)
	local outside = Hirumi.kimeru(PARAMS, jotai, 11.95, false)
	expect(outside.taiseiHajime).toBe(false)
	expect(outside.jotai.tsumi).toBeNear(0.3)
	expect(outside.jotai.kaisu).toBe(1)
end)

test(
	"踏ん張る間に倒れたら、倒れていた間は減らさず、起き上がりが明けてから残りを踏ん張る",
	function()
		-- 10・10.3・10.6・10.9 で合計 1.2 秒に届き、明ける 11.2 から 2 秒（13.2 まで）踏ん張る
		local _, jotai = utsu(PARAMS, Hirumi.new(), 10, 0.3, 4)
		expect(jotai.taiseiMade).toBeNear(13.2)
		-- 11.5 に吹き飛ばされ（残り 1.7 秒）、空中で飛ばし直されても倒れ始めは 11.5 のまま
		local taore = Hirumi.taoreta(Hirumi.taoreta(jotai, 11.5), 11.8)
		expect(taore.taoreHajime).toBe(11.5)
		-- 14 秒に起き上がりが明けたら、15.7 まで踏ん張る
		local aketa = Hirumi.aketa(taore, 14)
		expect(aketa.taoreHajime).toBe(nil)
		expect(aketa.taiseiMade).toBeNear(15.7)
		expect(Hirumi.kimeru(PARAMS, aketa, 15.5, false).kimekata).toBe("Taisei")
		expect(Hirumi.kimeru(PARAMS, aketa, 15.8, false).kimekata).toBe("Hirumu")
	end
)

test("明示的に耐える間は踏ん張り、合計も明ける時刻も変えない", function()
	local first = Hirumi.kimeru(PARAMS, Hirumi.new(), 10, false)
	local taeru = Hirumi.kimeru(PARAMS, first.jotai, 10.1, true)
	expect(taeru.kimekata).toBe("Taeru")
	expect(taeru.akeru).toBe(nil)
	expect(taeru.jotai.tsumi).toBeNear(0.3)
	expect(taeru.jotai.akeru).toBeNear(10.3)
end)

test(
	"のけぞりは下忍・上忍・首領で同じ標準値。首領の格は、踏ん張る間の長さと反撃の早さで付ける",
	function()
		local jonin, shuryo = Hirumi.madoOf(false), Hirumi.madoOf(true)
		expect(jonin.Byo).toBe(Config.EnemyReaction.Flinch)
		expect(shuryo.Byo).toBe(Config.EnemyReaction.Flinch)
		expect(shuryo.Gendo).toBe(jonin.Gendo)
		expect(shuryo.Taisei > jonin.Taisei).toBe(true)
		expect(shuryo.Kaeshi < jonin.Kaeshi).toBe(true)
	end
)

test(
	"どの操作キャラも、通常のどの段からもチャージが、相手が動き出す前に当たる",
	function()
		for id, noryoku in Config.Stats.Characters do
			local character = Characters.get(id)
			if not character then
				error(`{id} がキャラクターの定義に無い`)
			end
			local bukishu = Config.Bukishu[character.bukishu]
			for dan = 1, #bukishu.ChargeKogeki - 1 do
				local hajime, jotai, akeru = 0, Hirumi.new(), math.huge
				for i = 1, dan + 1 do
					local waza = if i <= dan then bukishu.Attack[i] else bukishu.ChargeKogeki[i]
					for _, hit in ActionState.hits(waza) do
						local at = hajime + hit.at / noryoku.AttackSpeed
						-- 入力の遅れとサーバーのコマのずれのぶん、4 コマの余裕を見る
						if at + 4 / 60 > akeru then
							error(`{id} の C{dan + 1} の前に {at + 4 / 60 - akeru} 秒足りない`)
						end
						-- 1 つの技で飛ばしたら、そこで連撃は通っている
						if hit.hit.Reaction ~= "Flinch" then
							break
						end
						local kekka = Hirumi.kimeru(Hirumi.madoOf(true), jotai, at, false)
						jotai, akeru = kekka.jotai, kekka.akeru or akeru
					end
					hajime += waza.CancelFrom / noryoku.AttackSpeed
				end
			end
		end
	end
)

test("踏ん張る間を貫く攻撃はのけぞらせ、耐える型は貫かない（#108）", function()
	local params = Config.Hirumi.Jonin
	local jotai = Hirumi.new()
	jotai.taiseiMade = 100
	expect(Hirumi.kimeru(params, jotai, 10, false).kimekata).toBe("Taisei")
	expect(Hirumi.kimeru(params, jotai, 10, false, true).kimekata).toBe("Hirumu")
	expect(Hirumi.kimeru(params, jotai, 10, true, true).kimekata).toBe("Taeru")
end)
