--!strict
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

test("踏ん張る間が切れたら、新しい連なりとしてまたのけぞる", function()
	local _, jotai = utsu(PARAMS, Hirumi.new(), 10, 0.3, 4)
	local after = Hirumi.kimeru(PARAMS, jotai, 13.3, false)
	expect(after.kimekata).toBe("Hirumu")
	expect(after.jotai.tsumi).toBeNear(0.3)
	expect(after.jotai.kaisu).toBe(1)
end)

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

test("起き上がりが明けた時刻からも、Tsunagi 秒の中なら連なりを続ける", function()
	local _, jotai = utsu(PARAMS, Hirumi.new(), 10, 0.3, 2)
	-- 吹き飛んで倒れ、13 秒に起き上がりが明けた
	local aketa = Hirumi.aketa(jotai, 13)
	expect(Hirumi.tsuzuku(PARAMS, aketa, 13.5)).toBe(true)
	local kekka = Hirumi.kimeru(PARAMS, aketa, 13.5, false)
	expect(kekka.jotai.tsumi).toBeNear(0.9)
	-- 明ける時刻は戻さない
	expect(Hirumi.aketa(jotai, 9).akeru).toBeNear(jotai.akeru)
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

test("踏ん張る間の外で倒れたら、起き上がっても踏ん張る間を足さない", function()
	local _, jotai = utsu(PARAMS, Hirumi.new(), 10, 0.3, 2)
	local aketa = Hirumi.aketa(Hirumi.taoreta(jotai, 11), 13)
	expect(aketa.taiseiMade).toBe(-math.huge)
	expect(aketa.taoreHajime).toBe(nil)
	expect(Hirumi.kimeru(PARAMS, aketa, 13.2, false).kimekata).toBe("Hirumu")
end)

test("明示的に耐える間は踏ん張り、合計も明ける時刻も変えない", function()
	local first = Hirumi.kimeru(PARAMS, Hirumi.new(), 10, false)
	local taeru = Hirumi.kimeru(PARAMS, first.jotai, 10.1, true)
	expect(taeru.kimekata).toBe("Taeru")
	expect(taeru.akeru).toBe(nil)
	expect(taeru.jotai.tsumi).toBeNear(0.3)
	expect(taeru.jotai.akeru).toBeNear(10.3)
end)

test("決めても、渡した状態は書き換えない", function()
	local jotai = Hirumi.new()
	Hirumi.kimeru(PARAMS, jotai, 10, false)
	expect(jotai.tsumi).toBe(0)
	expect(jotai.kaisu).toBe(0)
end)

test(
	"踏ん張る間に入ったら、のけぞりが明けてから Kaeshi 秒より遅くには型を選ばない（反撃の機会）",
	function()
		local _, jotai = utsu(PARAMS, Hirumi.new(), 10, 0.3, 3)
		local hajime = Hirumi.kimeru(PARAMS, jotai, 10.9, false)
		expect(hajime.taiseiHajime).toBe(true)
		expect(Hirumi.tsugiKata(PARAMS, 20, hajime)).toBeNear(11.5)
		-- もっと早く選べるなら、そのまま
		expect(Hirumi.tsugiKata(PARAMS, 11, hajime)).toBe(11)
		-- 踏ん張る間に入らない当たりでは変えない
		local first = Hirumi.kimeru(PARAMS, Hirumi.new(), 10, false)
		expect(Hirumi.tsugiKata(PARAMS, 20, first)).toBe(20)
	end
)

test(
	"耐える型と、踏ん張る間に出し始めた型は、判定の終わりまで踏ん張る。ほかの型は踏ん張らない",
	function()
		local fresh = Hirumi.new()
		expect(Hirumi.kataTaeruMade(fresh, 10, true, 1.3)).toBeNear(11.3)
		expect(Hirumi.kataTaeruMade(fresh, 10, false, 1.3)).toBe(nil)
		local _, jotai = utsu(PARAMS, Hirumi.new(), 10, 0.3, 4)
		-- 踏ん張る間（〜13.2）の終わり際に出し始めても、判定の終わりまで踏ん張る
		expect(Hirumi.kataTaeruMade(jotai, 13, false, 0.6)).toBeNear(13.6)
		expect(Hirumi.kataTaeruMade(jotai, 13.25, false, 0.6)).toBe(nil)
	end
)

test(
	"首領は通常の上忍より、のけぞりが短く、合計の上限が早く、踏ん張る間が長い",
	function()
		local jonin, shuryo = Config.Hirumi.Jonin, Config.Hirumi.Shuryo
		expect(shuryo.Byo < jonin.Byo).toBe(true)
		expect(shuryo.Gendo < jonin.Gendo).toBe(true)
		expect(shuryo.Taisei > jonin.Taisei).toBe(true)
		expect(shuryo.Kaeshi <= jonin.Kaeshi).toBe(true)
	end
)

test(
	"上忍と首領は、のけぞりの合計の上限の後に必ず踏ん張る間があり、のけぞりは下忍より長くない",
	function()
		for _, params in { Config.Hirumi.Jonin, Config.Hirumi.Shuryo } do
			expect(params.Byo > 0).toBe(true)
			expect(params.Byo <= Config.EnemyReaction.Flinch).toBe(true)
			expect(params.Gendo >= params.Byo).toBe(true)
			expect(params.Taisei > 0).toBe(true)
			expect(params.Tsunagi >= 0).toBe(true)
		end
	end
)

test("首領の強い型（大地割り・衝撃波）だけが明示的に耐える型", function()
	expect(Config.Kata.Shuryo.Daichiwari.Taeru).toBe(true)
	expect(Config.Kata.Shuryo.Shogekiha.Taeru).toBe(true)
	for _, def in Config.Kata.Jonin do
		expect(def.Taeru).toBe(nil)
	end
end)

test("のけぞりの窓は、首領の格なら Shuryo、上忍の格なら Jonin（madoOf。#215）", function()
	expect(Hirumi.madoOf(true)).toBe(Config.Hirumi.Shuryo)
	expect(Hirumi.madoOf(false)).toBe(Config.Hirumi.Jonin)
	-- 2 つの窓は別の値（そろえない。首領はのけぞりが短く、合計の上限が早く、踏ん張る間が長い）
	expect(Config.Hirumi.Shuryo.Byo < Config.Hirumi.Jonin.Byo).toBe(true)
	expect(Config.Hirumi.Shuryo.Gendo < Config.Hirumi.Jonin.Gendo).toBe(true)
	expect(Config.Hirumi.Shuryo.Taisei > Config.Hirumi.Jonin.Taisei).toBe(true)
end)

test("踏ん張る間を貫く攻撃はのけぞらせ、耐える型は貫かない（#108）", function()
	local params = Config.Hirumi.Jonin
	local jotai = Hirumi.new()
	jotai.taiseiMade = 100
	expect(Hirumi.kimeru(params, jotai, 10, false).kimekata).toBe("Taisei")
	expect(Hirumi.kimeru(params, jotai, 10, false, true).kimekata).toBe("Hirumu")
	expect(Hirumi.kimeru(params, jotai, 10, true, true).kimekata).toBe("Taeru")
end)
