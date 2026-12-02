--!strict
local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local GekihaEnshutsu = require("./GekihaEnshutsu")
local HudKankaku = require("./HudKankaku")
local Kanki = require("./Kanki")
local SmallScreen = require("./SmallScreen")
local Sounds = require("./Sounds")
local Sumiobi = require("./Sumiobi")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local p = Config.GekihaEnshutsu

-- 撃破数 value を読んで止めずにおいた状態（戦闘のフェーズの出撃メンバー）
local function activeAt(value: number): GekihaEnshutsu.State
	local state = GekihaEnshutsu.new()
	GekihaEnshutsu.setActive(state, true, value)
	return state
end

-- 時刻 now に撃破数を value にして、窓を閉じた飾りを返す（1つの窓に1回だけ増やす）
local function addAt(state: GekihaEnshutsu.State, value: number, now: number): GekihaEnshutsu.Flush?
	GekihaEnshutsu.observe(state, value, now)
	return GekihaEnshutsu.flush(state)
end

test(
	"0→1 は1体の加算で、数字を Punch 倍に広げて LandingMin 秒で着地させる。節目は出さない",
	function()
		local state = activeAt(0)
		local closesAt = GekihaEnshutsu.observe(state, 1, 10)
		expect(closesAt).toBeNear(10 + p.Matome)
		local flush = GekihaEnshutsu.flush(state)
		if not flush then
			error("加算が出ない")
		end
		expect(flush.kasan).toEqual({ count = 1, value = 1, matome = false, punch = p.Punch, landing = p.LandingMin })
		expect(flush.renzoku).toEqual({ count = 1, dankai = 0, agatta = false })
		expect(flush.fushime).toBe(nil)
		-- 閉じた窓は二度出さない
		expect(GekihaEnshutsu.flush(state)).toBe(nil)
		expect(GekihaEnshutsu.countText(1)).toBe("1")
	end
)

test(
	"窓の中の増加は1つのまとまりにし、短い時間の +20 は「+20」の1件で、上限の倍率と着地の秒数にする",
	function()
		local state = activeAt(0)
		local opened = 0
		for index = 1, 20 do
			if GekihaEnshutsu.observe(state, index, 5 + index * 0.003) then
				opened += 1
			end
		end
		-- 窓は最初の増加で1回だけ開ける
		expect(opened).toBe(1)
		local flush = GekihaEnshutsu.flush(state)
		if not flush then
			error("加算が出ない")
		end
		expect(flush.kasan.count).toBe(20)
		expect(flush.kasan.value).toBe(20)
		expect(flush.kasan.matome).toBe(true)
		expect(flush.kasan.punch).toBeNear(p.MatomePunch)
		expect(flush.kasan.landing).toBeNear(p.LandingMax)
		expect(GekihaEnshutsu.kasanText(flush.kasan.count)).toBe("+20")
		-- 20体の連続撃破は一番上の段階まで上がる
		expect(flush.renzoku).toEqual({ count = 20, dankai = #p.RenzokuDankai, agatta = true })
		expect(flush.fushime).toBe(nil)
	end
)

test(
	"まとまりの倍率と着地の秒数は、2体から MatomeFull 体まで伸び、範囲を出ない",
	function()
		local previous = GekihaEnshutsu.kasanOf(1, 1)
		for count = 2, p.MatomeFull + 5 do
			local kasan = GekihaEnshutsu.kasanOf(count, count)
			expect(kasan.matome).toBe(true)
			expect(kasan.punch >= previous.punch).toBe(true)
			expect(kasan.landing >= previous.landing).toBe(true)
			expect(kasan.punch <= p.MatomePunch + 1e-9).toBe(true)
			expect(kasan.landing >= p.LandingMin and kasan.landing <= p.LandingMax + 1e-9).toBe(true)
			previous = kasan
		end
		expect(GekihaEnshutsu.kasanOf(p.MatomeFull, 0).punch).toBeNear(p.MatomePunch)
	end
)

test(
	"99→101 で 100 の節目、499→501 で 500（強め）、999→1001 で 1000（最大の千人撃破）を出す",
	function()
		local cases = {
			{ from = 99, to = 101, value = 100, kaku = 1, text = "100撃破" },
			{ from = 499, to = 501, value = 500, kaku = 2, text = "500撃破" },
			{ from = 999, to = 1001, value = 1000, kaku = 3, text = "千人撃破" },
		}
		for _, case in cases do
			local state = activeAt(case.from)
			local flush = addAt(state, case.to, 1)
			if not flush then
				error(`{case.from}→{case.to}: 加算が出ない`)
			end
			-- 数字は実数のまま、加算は増えた分
			expect(flush.kasan.value).toBe(case.to)
			expect(flush.kasan.count).toBe(case.to - case.from)
			expect(flush.fushime).toEqual({
				value = case.value,
				kaku = case.kaku,
				text = case.text,
				duration = p.FushimeTime[case.kaku],
			})
		end
	end
)

test(
	"一度にいくつも節目を越えたら、格の高い順（同じ格なら大きい順）に一番上の1件だけを出す",
	function()
		local cases = {
			{ from = 950, to = 1150, value = 1000 },
			{ from = 1450, to = 1550, value = 1500 },
			{ from = 480, to = 620, value = 500 },
			{ from = 99, to = 301, value = 300 },
			{ from = 0, to = 2600, value = 2000 },
		}
		for _, case in cases do
			local flush = addAt(activeAt(case.from), case.to, 1)
			local fushime = flush and flush.fushime
			if not fushime then
				error(`{case.from}→{case.to}: 節目が出ない`)
			end
			expect(fushime.value).toBe(case.value)
		end
	end
)

test("同じ回の中で同じ節目を二度出さず、越えない増加では節目を出さない", function()
	local state = activeAt(98)
	local first = addAt(state, 100, 1)
	expect(first and first.fushime and first.fushime.value).toBe(100)
	local now = 2
	for _, value in { 101, 150, 199 } do
		local flush = addAt(state, value, now)
		expect(flush ~= nil).toBe(true)
		expect(flush and flush.fushime).toBe(nil)
		now += 1
	end
	-- 同じ値を読み直しても何も出さない
	expect(GekihaEnshutsu.observe(state, 199, now)).toBe(nil)
	expect(GekihaEnshutsu.flush(state)).toBe(nil)
	local next = addAt(state, 200, now + 1)
	expect(next and next.fushime and next.fushime.value).toBe(200)
end)

test(
	"4桁から5桁（9999→10001）でも数字は実数のままで、10000 の節目を「一万人撃破」で1回だけ出す",
	function()
		local state = activeAt(9999)
		local flush = addAt(state, 10001, 1)
		if not flush or not flush.fushime then
			error("節目が出ない")
		end
		expect(flush.kasan.value).toBe(10001)
		expect(GekihaEnshutsu.countText(flush.kasan.value)).toBe("10001")
		expect(flush.fushime.value).toBe(10000)
		expect(flush.fushime.kaku).toBe(3)
		expect(flush.fushime.text).toBe("一万人撃破")
		local again = addAt(state, 10050, 2)
		expect(again and again.fushime).toBe(nil)
	end
)

test(
	"窓の中で1体ずつ節目を越えても（98→101・9998→10001・480→1001）、窓1つに一番上の節目を1回だけ出し、加算は増えた分をすべて数えて数字は実数のまま。次の窓で同じ節目を出さない",
	function()
		local cases = {
			{ steps = { 98, 99, 100, 101 }, value = 100, text = "100撃破" },
			{ steps = { 9998, 9999, 10000, 10001 }, value = 10000, text = "一万人撃破" },
			{ steps = { 480, 499, 501, 999, 1000, 1001 }, value = 1000, text = "千人撃破" },
		}
		for _, case in cases do
			local steps = case.steps
			local first, last = steps[1], steps[#steps]
			local state = activeAt(first)
			local opened = 0
			for index = 2, #steps do
				if GekihaEnshutsu.observe(state, steps[index], 1 + index * 0.01) then
					opened += 1
				end
			end
			expect(opened).toBe(1)
			local flush = GekihaEnshutsu.flush(state)
			if not flush or not flush.fushime then
				error(`{first}→{last}: 節目が出ない`)
			end
			expect(flush.kasan.count).toBe(last - first)
			expect(flush.kasan.value).toBe(last)
			expect(GekihaEnshutsu.countText(flush.kasan.value)).toBe(tostring(last))
			expect(flush.fushime.value).toBe(case.value)
			expect(flush.fushime.text).toBe(case.text)
			expect(GekihaEnshutsu.flush(state)).toBe(nil)
			local next = addAt(state, last + 1, 2)
			expect(next and next.kasan.count).toBe(1)
			expect(next and next.fushime).toBe(nil)
		end
	end
)

test(
	"初めて読んだ値（途中の同期）は加算も節目も出さずに基準にし、その後の増加から出す",
	function()
		local state = GekihaEnshutsu.new()
		GekihaEnshutsu.setActive(state, true, nil)
		-- 撃破数がまだ届いていない間に出撃した。初めて届いた 157 は同期として読む
		expect(GekihaEnshutsu.observe(state, 157, 1)).toBe(nil)
		expect(GekihaEnshutsu.flush(state)).toBe(nil)
		local flush = addAt(state, 158, 2)
		expect(flush and flush.kasan.count).toBe(1)
		-- 157 より下の節目（100）は越えたことにしてあるので出さない
		expect(flush and flush.fushime).toBe(nil)
		-- 数でない値は基準を外し、次に届いた値を同期として読む
		GekihaEnshutsu.observe(state, "x", 3)
		expect(GekihaEnshutsu.observe(state, 300, 4)).toBe(nil)
		expect(GekihaEnshutsu.flush(state)).toBe(nil)
	end
)

test(
	"止めている間（戦闘の外・イベントシーン・リザルト・出撃していない人）の増加は、戻ってからも出さない",
	function()
		local state = GekihaEnshutsu.new()
		GekihaEnshutsu.observe(state, 0, 0)
		-- 待機中の人（途中参加）や、イベントシーンの再生中に増えた
		for value = 1, 150 do
			expect(GekihaEnshutsu.observe(state, value, value * 0.01)).toBe(nil)
		end
		expect(GekihaEnshutsu.flush(state)).toBe(nil)
		-- 戻ったときに、止めている間に越えた 100 の節目と増えた分を出さない
		GekihaEnshutsu.setActive(state, true, 150)
		expect(GekihaEnshutsu.flush(state)).toBe(nil)
		local flush = addAt(state, 151, 5)
		expect(flush and flush.kasan.count).toBe(1)
		expect(flush and flush.fushime).toBe(nil)
	end
)

test("止めたら、まとめている途中の加算と連続撃破を捨てる", function()
	local state = activeAt(95)
	GekihaEnshutsu.observe(state, 120, 1)
	-- 窓を閉じる前に決着してリザルトへ移った
	GekihaEnshutsu.setActive(state, false, 120)
	expect(GekihaEnshutsu.flush(state)).toBe(nil)
	expect(GekihaEnshutsu.renzokuDeadline(state)).toBe(nil)
	GekihaEnshutsu.setActive(state, true, 120)
	expect(GekihaEnshutsu.flush(state)).toBe(nil)
end)

test(
	"リトライとステージの変更（撃破数が 0 に戻る）と、値の減少では加算も節目も出さない",
	function()
		local state = activeAt(230)
		-- リザルトへ（止める）→ 出撃の初期化で 0 → 戦闘のフェーズで戻る
		GekihaEnshutsu.setActive(state, false, 230)
		GekihaEnshutsu.observe(state, 0, 10)
		GekihaEnshutsu.setActive(state, true, 0)
		expect(GekihaEnshutsu.flush(state)).toBe(nil)
		local flush = addAt(state, 1, 11)
		expect(flush and flush.kasan.count).toBe(1)
		expect(flush and flush.fushime).toBe(nil)
		-- 戦闘の間に減った値（窓口で書き換えた）は基準にするだけ
		expect(GekihaEnshutsu.observe(state, 0, 12)).toBe(nil)
		expect(GekihaEnshutsu.flush(state)).toBe(nil)
		-- 減った後に、前の回と同じ節目を越えたら、新しい回の節目として出す
		GekihaEnshutsu.sync(state, 99)
		local again = addAt(state, 101, 13)
		expect(again and again.fushime and again.fushime.value).toBe(100)
	end
)

test("同期（窓口の SetGekihasu）は、窓の途中の加算を捨てて今の値を基準にする", function()
	local state = activeAt(0)
	-- 撃破数（999）が先に届き、同期の印（999）が後から届いた
	GekihaEnshutsu.observe(state, 999, 1, 0)
	GekihaEnshutsu.sync(state, 999)
	expect(GekihaEnshutsu.flush(state)).toBe(nil)
	local flush = addAt(state, 1001, 2)
	expect(flush and flush.kasan.count).toBe(2)
	expect(flush and flush.fushime and flush.fushime.text).toBe("千人撃破")
end)

test(
	"同期の印が先に届いても、撃破数が印と同じ値になったら加算も節目も出さない",
	function()
		local state = activeAt(0)
		-- 同期の印（999）が先に届いた。そのときの撃破数（0）を基準にする
		GekihaEnshutsu.sync(state, 0)
		-- 後から届いた撃破数は印と同じ 999 なので、増えた分として飾らない
		expect(GekihaEnshutsu.observe(state, 999, 1, 999)).toBe(nil)
		expect(GekihaEnshutsu.flush(state)).toBe(nil)
		-- その後の撃破は、印（999）と違う値なので飾る
		GekihaEnshutsu.observe(state, 1001, 2, 999)
		local flush = GekihaEnshutsu.flush(state)
		expect(flush and flush.kasan.count).toBe(2)
		expect(flush and flush.fushime and flush.fushime.value).toBe(1000)
		-- 出撃の初期化の印（0）のままなら、撃破で増えた値はいつも印と違う
		local fresh = activeAt(0)
		GekihaEnshutsu.observe(fresh, 1, 3, 0)
		expect(GekihaEnshutsu.flush(fresh) ~= nil).toBe(true)
	end
)

test(
	"節目を越えた窓の途中に同期か止めるが来たら、その窓の節目は後からも出さず、その後に越えた次の節目は1回だけ出す",
	function()
		-- 99→100 の窓の途中に、窓口の SetGekihasu 1500（同期の印も 1500）が届いた
		local doki = activeAt(99)
		GekihaEnshutsu.observe(doki, 100, 1, 0)
		GekihaEnshutsu.observe(doki, 1500, 1.01, 1500)
		expect(GekihaEnshutsu.flush(doki)).toBe(nil)
		local after = addAt(doki, 1501, 2)
		expect(after and after.kasan.count).toBe(1)
		expect(after and after.fushime).toBe(nil)
		local next = addAt(doki, 1600, 3)
		expect(next and next.fushime and next.fushime.value).toBe(1600)
		expect(GekihaEnshutsu.flush(doki)).toBe(nil)
		-- 499→501 の窓の途中にイベントシーンで止め、同じ回へ戻った
		local tometa = activeAt(499)
		GekihaEnshutsu.observe(tometa, 501, 1)
		GekihaEnshutsu.setActive(tometa, false, 501)
		GekihaEnshutsu.setActive(tometa, true, 501)
		expect(GekihaEnshutsu.flush(tometa)).toBe(nil)
		local modotta = addAt(tometa, 502, 2)
		expect(modotta and modotta.kasan.count).toBe(1)
		expect(modotta and modotta.fushime).toBe(nil)
		local tsugi = addAt(tometa, 600, 3)
		expect(tsugi and tsugi.fushime and tsugi.fushime.value).toBe(600)
	end
)

test(
	"連続撃破は最後の撃破から RenzokuWindow 秒の内なら続けて数え、区切りを越えたときだけ段階が上がる",
	function()
		local state = activeAt(0)
		local value = 0
		local function kill(count: number, now: number): GekihaEnshutsu.Renzoku
			value += count
			local flush = addAt(state, value, now)
			if not flush then
				error("加算が出ない")
			end
			return flush.renzoku
		end
		expect(kill(1, 0)).toEqual({ count = 1, dankai = 0, agatta = false })
		expect(kill(1, 1)).toEqual({ count = 2, dankai = 0, agatta = false })
		expect(kill(1, 1 + p.RenzokuWindow)).toEqual({ count = 3, dankai = 1, agatta = true })
		expect(kill(1, 5)).toEqual({ count = 4, dankai = 1, agatta = false })
		expect(kill(6, 6)).toEqual({ count = 10, dankai = 2, agatta = true })
		expect(GekihaEnshutsu.renzokuDeadline(state)).toBeNear(6 + p.RenzokuWindow)
		-- 窓を過ぎてから倒すと数え直す
		expect(kill(1, 6 + p.RenzokuWindow + 0.01)).toEqual({ count = 1, dankai = 0, agatta = false })
	end
)

test(
	"連続撃破は窓を過ぎたら途切れたとして片付け、続いている間と途切れた後は片付けない",
	function()
		local state = activeAt(0)
		addAt(state, 5, 10)
		expect(GekihaEnshutsu.expire(state, 10 + p.RenzokuWindow)).toBe(false)
		expect(GekihaEnshutsu.expire(state, 10 + p.RenzokuWindow + 0.01)).toBe(true)
		expect(GekihaEnshutsu.renzokuDeadline(state)).toBe(nil)
		expect(GekihaEnshutsu.expire(state, 20)).toBe(false)
	end
)

test(
	"連続撃破の途中で撃破数が減り、同期の印が変わらない（出撃の印 0 のままの窓口の SetGekihasu 0）ときも、続いていた連続撃破が途切れたと返す",
	function()
		local state = activeAt(0)
		-- 出撃の初期化の印は 0。15 体の連続撃破（札を出している）
		for value = 1, 15 do
			GekihaEnshutsu.observe(state, value, 1 + value * 0.1, 0)
			GekihaEnshutsu.flush(state)
		end
		expect(GekihaEnshutsu.renzokuDeadline(state) ~= nil).toBe(true)
		-- 撃破数だけが 0 に戻って届く（印は 0 のままで変わらない）。加算は出さず、札を消すよう途切れたと返す
		local closesAt, kireta = GekihaEnshutsu.observe(state, 0, 3, 0)
		expect(closesAt).toBe(nil)
		expect(kireta).toBe(true)
		expect(GekihaEnshutsu.flush(state)).toBe(nil)
		expect(GekihaEnshutsu.renzokuDeadline(state)).toBe(nil)
		-- 途切れた後の確かめ（片付け）は、もう片付いているので何もしない
		expect(GekihaEnshutsu.expire(state, 3 + p.RenzokuWindow + 1)).toBe(false)
		-- 次の撃破は新しい連続撃破の1体目で、途切れたとは返さない
		local again, kiretaAgain = GekihaEnshutsu.observe(state, 1, 3.5, 0)
		expect(again ~= nil).toBe(true)
		expect(kiretaAgain).toBe(false)
		-- 連続撃破が無いときの同期（初めて読んだ値・止めている間・減った値）は、途切れたと返さない
		local fresh = GekihaEnshutsu.new()
		local _, kiretaFirst = GekihaEnshutsu.observe(fresh, 40, 1)
		expect(kiretaFirst).toBe(false)
		local _, kiretaDown = GekihaEnshutsu.observe(fresh, 10, 2)
		expect(kiretaDown).toBe(false)
	end
)

test(
	"窓を過ぎてから届いた撃破は、途切れたかの確かめ（expire）より先でも、前の連続撃破が途切れたと返し、窓の内の撃破は返さない",
	function()
		local state = activeAt(0)
		for value = 1, 12 do
			GekihaEnshutsu.observe(state, value, 10 + value * 0.05, 0)
			GekihaEnshutsu.flush(state)
		end
		local deadline = GekihaEnshutsu.renzokuDeadline(state) :: number
		-- 窓の内の撃破は続きで、途切れたとは返さない
		local _, kiretaUchi = GekihaEnshutsu.observe(state, 13, deadline - 0.5, 0)
		expect(kiretaUchi).toBe(false)
		expect((GekihaEnshutsu.flush(state) :: GekihaEnshutsu.Flush).renzoku.count).toBe(13)
		deadline = GekihaEnshutsu.renzokuDeadline(state) :: number
		-- 途切れる時刻の後、確かめ（GekihaHyoji は時刻の少し後に expire を呼ぶ）より先に次の撃破が届いた
		local closesAt, kireta = GekihaEnshutsu.observe(state, 14, deadline + 0.01, 0)
		expect(closesAt ~= nil).toBe(true)
		expect(kireta).toBe(true)
		-- 後から来た確かめは新しい連続撃破を途切れたとしない（前の連続撃破の札は、この返り値で消す）
		expect(GekihaEnshutsu.expire(state, deadline + 0.02)).toBe(false)
		local flush = GekihaEnshutsu.flush(state)
		expect(flush and flush.renzoku).toEqual({ count = 1, dankai = 0, agatta = false })
	end
)

test("連続撃破の段階は区切りの数で、区切りの手前は 0", function()
	expect(GekihaEnshutsu.dankaiOf(0)).toBe(0)
	expect(GekihaEnshutsu.dankaiOf(2)).toBe(0)
	expect(GekihaEnshutsu.dankaiOf(3)).toBe(1)
	expect(GekihaEnshutsu.dankaiOf(9)).toBe(1)
	expect(GekihaEnshutsu.dankaiOf(10)).toBe(2)
	expect(GekihaEnshutsu.dankaiOf(20)).toBe(3)
	expect(GekihaEnshutsu.dankaiOf(500)).toBe(3)
	expect(GekihaEnshutsu.renzokuText(12)).toBe("連続撃破 12")
end)

test(
	"連続撃破の札は 3/10/20 体で白→薄い金→金になり、墨の払い→短い朱の斬線→金の飛沫と段階を足す",
	function()
		local function mieOf(count: number): GekihaEnshutsu.RenzokuMie
			return GekihaEnshutsu.renzokuMieOf(GekihaEnshutsu.dankaiOf(count))
		end
		-- 区切りの手前は札を出さない（見た目は白のまま、飾りなし）
		expect(mieOf(2)).toEqual({ iro = "Shiro", harai = false, shuZan = false, kinShibuki = false })
		expect(mieOf(3)).toEqual({ iro = "Shiro", harai = true, shuZan = false, kinShibuki = false })
		expect(mieOf(9)).toEqual({ iro = "Shiro", harai = true, shuZan = false, kinShibuki = false })
		expect(mieOf(10)).toEqual({ iro = "UsuKin", harai = true, shuZan = true, kinShibuki = false })
		expect(mieOf(19)).toEqual({ iro = "UsuKin", harai = true, shuZan = true, kinShibuki = false })
		expect(mieOf(20)).toEqual({ iro = "Kin", harai = true, shuZan = true, kinShibuki = true })
		-- 50 の段階は今回足さない（20 の段階のまま）
		expect(mieOf(50)).toEqual(mieOf(20))
		expect(p.RenzokuDankai).toEqual({ 3, 10, 20 })
	end
)

-- 文の幅の見積もり（太字の数字は 1 字を文字の大きさの 0.6 倍とする）
local function measureDigits(text: string, size: number): number
	return #text * size * 0.6
end

test(
	"撃破の合計は、数字の右に縦書きの「撃破」を HUD の間隔の決まりの Kumi だけあけて寄せ、桁が増えても数字の右端と見出しを動かさない",
	function()
		local waku = GekihaEnshutsu.wakuOf()
		expect(waku.labelSize).toBe(GekihaEnshutsu.PC_LABEL_SIZE)
		expect(waku.countMinSize).toBe(GekihaEnshutsu.COUNT_MIN_SIZE)
		-- 見出しは枠の右端に置き、数字の縦の中心にそろえる
		expect(waku.label.x + waku.label.width).toBe(GekihaEnshutsu.PC_WAKU_WIDTH)
		expect(waku.label.y + waku.label.height / 2).toBe(GekihaEnshutsu.PC_COUNT_Y)
		-- 縦書きの2字が箱に入る
		expect(waku.label.height >= waku.labelSize * 2).toBe(true)
		expect(waku.label.width >= waku.labelSize).toBe(true)
		expect(waku.label.x - waku.countRight).toBe(HudKankaku.Kumi)
		-- 琥珀の短い斜線は数字の右端から伸ばし、見出しに掛からない
		expect(waku.kirikomiX + waku.kirikomiLength / 2).toBe(waku.countRight)
		expect(waku.kirikomiLength < waku.countRight).toBe(true)
		local right: number? = nil
		for _, text in { "0", "1", "99", "101", "999", "1001", "9999", "10001", "100001", "1000001" } do
			local suuji = GekihaEnshutsu.suujiOf(text, waku, measureDigits)
			right = right or suuji.right
			if suuji.right ~= right then
				error(`{text} で数字の右端が {suuji.right}（ほかは {right}）`)
			end
			expect(suuji.left >= waku.countLeft).toBe(true)
			expect(suuji.size >= GekihaEnshutsu.COUNT_MIN_SIZE and suuji.size <= waku.countSize).toBe(true)
			expect(measureDigits(text, suuji.size) <= waku.countRight - waku.countLeft + 1e-9).toBe(true)
		end
		-- 4 桁までは平常の 64px のまま（縮めない）
		expect(GekihaEnshutsu.suujiOf("1001", waku, measureDigits).size).toBe(GekihaEnshutsu.PC_COUNT_SIZE)
	end
)

-- 撃破の表示の枠を実際の画面で縮める倍率（タッチの配置。戦闘の画面の倍率 × 左上の範囲に収める倍率）
local function touchWakuBairitsuOf(width: number, height: number): number
	return TouchLayout.scaleOf(width, height) * TouchLayout.touchGekihasuOf().scale
end

test(
	"撃破の枠の中の並びは、PC もタッチの配置も同じ形（#221）。枠の倍率で変わるのは字の大きさの下限だけ",
	function()
		local pc = GekihaEnshutsu.wakuOf(1)
		-- PC の枠の倍率（0.65〜1 と、右下の 0.75）では何も変わらない
		for _, bairitsu in { 1, 0.75, 0.65 } do
			expect(GekihaEnshutsu.wakuOf(bairitsu)).toEqual(pc)
		end
		for _, size in
			{ { 844, 390 }, { 667, 375 }, { 1024, 768 }, { 750, 311 }, { 667, 317 }, { 640, 302 }, { 300, 240 } }
		do
			local waku = GekihaEnshutsu.wakuOf(touchWakuBairitsuOf(size[1], size[2]))
			-- 字の大きさの下限のほかは、PC の並びと同じ値
			local onaji = table.clone(waku)
			onaji.labelSize, onaji.countMinSize = pc.labelSize, pc.countMinSize
			expect(onaji).toEqual(pc)
		end
	end
)

test(
	"タッチの配置の「撃破」と桁の多い数字は、縮めた画面でも読める下限（12px）を下回らず、「撃破」は朱の印の箱に入る（#221）",
	function()
		local floor = Config.SmallScreen.MinTextSize
		-- 844×390・667×375・タブレットと、端末の安全な範囲（トップバーを除く。一番低い 640×302 まで）
		local sizes = {
			{ 844, 390 },
			{ 667, 375 },
			{ 1024, 768 },
			{ 750, 311 },
			{ 814, 351 },
			{ 667, 317 },
			{ 800, 302 },
			{ 640, 302 },
		}
		for _, size in sizes do
			local bairitsu = touchWakuBairitsuOf(size[1], size[2])
			local waku = GekihaEnshutsu.wakuOf(bairitsu)
			if waku.labelSize * bairitsu < floor - 1e-9 then
				error(`{size[1]}x{size[2]} の「撃破」が {waku.labelSize * bairitsu}px`)
			end
			expect(waku.label.height >= waku.labelSize * 2).toBe(true)
			expect(waku.label.width >= waku.labelSize).toBe(true)
			for _, text in { "0", "101", "1001", "10001", "100001", "1000000000001" } do
				local suuji = GekihaEnshutsu.suujiOf(text, waku, measureDigits)
				expect(suuji.right).toBe(waku.countRight)
				expect(suuji.left >= waku.countLeft - 1e-9).toBe(true)
				expect(suuji.size * bairitsu >= floor - 1e-9).toBe(true)
			end
		end
		-- 大きい画面では PC と同じ字の大きさのまま
		expect(GekihaEnshutsu.wakuOf(touchWakuBairitsuOf(844, 390)).labelSize).toBe(GekihaEnshutsu.PC_LABEL_SIZE)
		expect(GekihaEnshutsu.wakuOf(touchWakuBairitsuOf(1024, 768)).labelSize).toBe(GekihaEnshutsu.PC_LABEL_SIZE)
		-- 安全な範囲の高さが 284 に満たない画面（倍率 0.444 未満）では、字を箱に入る大きさ（36）で止める。枠と箱は広げない
		-- （下の秘計の枚に掛けない）ので、「撃破」は 12px を下回る
		local chiisai = GekihaEnshutsu.wakuOf(touchWakuBairitsuOf(600, 240))
		expect(chiisai.labelSize).toBe(36)
		expect(chiisai.label).toEqual(GekihaEnshutsu.wakuOf(1).label)
		expect(chiisai.height).toBe(GekihaEnshutsu.PC_WAKU_HEIGHT)
		-- 倍率が 0 以下や省いたときは 1 として並べる
		expect(GekihaEnshutsu.wakuOf(0)).toEqual(GekihaEnshutsu.wakuOf(1))
		expect(GekihaEnshutsu.wakuOf()).toEqual(GekihaEnshutsu.wakuOf(1))
	end
)

test(
	"「+N」は数字の左端の上から KasanIdo だけ動かし、画面の左へはみ出す桁数では画面の中まで右へ寄せる（#221）",
	function()
		-- PC（枠の左に画面が広い）は、数字の左端の左右へ半分ずつ
		local from, to = GekihaEnshutsu.kasanXOf(180, 16, 40, 900)
		expect(from).toBe(172)
		expect(to).toBe(188)
		-- 数字が枠の左端まで伸びていても、PC は寄せない
		from, to = GekihaEnshutsu.kasanXOf(0, 16, 40, 900)
		expect(from).toBe(-8)
		expect(to).toBe(8)
		-- タッチの配置の左上（枠の左に 20 しかない）は、文（幅 40）の左端が画面の中に入るところまで寄せ、動く幅は変えない
		from, to = GekihaEnshutsu.kasanXOf(0, 16, 40, 20)
		expect(from).toBe(20)
		expect(to).toBe(36)
		expect(from - 40 >= -20).toBe(true)
		-- 桁が少なく左に空きがあれば、タッチの配置でも PC と同じ位置
		from, to = GekihaEnshutsu.kasanXOf(180, 16, 40, 20)
		expect(from).toBe(172)
		expect(to).toBe(188)
	end
)

test(
	"節目の文は、1000ごとを漢数字の「〜人撃破」、ほかを数字の「〜撃破」で書く",
	function()
		local cases = {
			{ 100, "100撃破" },
			{ 300, "300撃破" },
			{ 500, "500撃破" },
			{ 1500, "1500撃破" },
			{ 1000, "千人撃破" },
			{ 2000, "二千人撃破" },
			{ 9000, "九千人撃破" },
			{ 10000, "一万人撃破" },
			{ 11000, "一万一千人撃破" },
			{ 12000, "一万二千人撃破" },
			{ 20000, "二万人撃破" },
			{ 100000, "十万人撃破" },
			{ 123000, "十二万三千人撃破" },
		}
		for _, case in cases do
			local value = case[1] :: number
			expect(GekihaEnshutsu.fushimeText(value, GekihaEnshutsu.kakuOf(value))).toBe(case[2])
		end
	end
)

test(
	"演出の軽減は On・Off で決め、Auto（無いとき）は Roblox の設定のモーションの軽減に従う",
	function()
		expect(GekihaEnshutsu.parseKeigenMode("on")).toBe("On")
		expect(GekihaEnshutsu.parseKeigenMode("OFF")).toBe("Off")
		expect(GekihaEnshutsu.parseKeigenMode("Auto")).toBe("Auto")
		expect(GekihaEnshutsu.parseKeigenMode("yes")).toBe(nil)
		expect(GekihaEnshutsu.parseKeigenMode(1)).toBe(nil)
		expect(GekihaEnshutsu.isKeigen("On", false)).toBe(true)
		expect(GekihaEnshutsu.isKeigen("Off", true)).toBe(false)
		expect(GekihaEnshutsu.isKeigen(nil, true)).toBe(true)
		expect(GekihaEnshutsu.isKeigen(nil, false)).toBe(false)
		expect(GekihaEnshutsu.isKeigen("Auto", true)).toBe(true)
	end
)

test(
	"警告は残り時間を危険の赤で出している間で、その間と置き場所の無い画面では大見出しを端に縮める",
	function()
		local danger = Config.BattleStatus.TimeDanger
		expect(GekihaEnshutsu.isKeikoku(danger)).toBe(true)
		expect(GekihaEnshutsu.isKeikoku(danger + 1)).toBe(false)
		expect(GekihaEnshutsu.isKeikoku(nil)).toBe(false)
		expect(GekihaEnshutsu.katachiOf(false, true)).toBe("Midashi")
		expect(GekihaEnshutsu.katachiOf(true, true)).toBe("Hashi")
		expect(GekihaEnshutsu.katachiOf(false, false)).toBe("Hashi")
	end
)

test(
	"撃破の音は、節目・段階が上がったとき・OtoMatome 体以上のまとまりの順に1つの場面を選ぶ",
	function()
		local function flushOf(count: number, dankai: number, agatta: boolean, kaku: number?): GekihaEnshutsu.Flush
			return {
				kasan = GekihaEnshutsu.kasanOf(count, 100),
				renzoku = { count = count, dankai = dankai, agatta = agatta },
				fushime = if kaku then { value = 100, kaku = kaku, text = "", duration = 1 } else nil,
			}
		end
		local list, fushime = GekihaEnshutsu.otoOf(flushOf(1, 0, false, nil))
		expect(#list).toBe(0)
		expect(fushime).toBe(false)
		list = GekihaEnshutsu.otoOf(flushOf(p.OtoMatome, 0, false, nil))
		expect(list).toEqual({ p.Oto.Matome })
		list = GekihaEnshutsu.otoOf(flushOf(p.OtoMatome, 2, true, nil))
		expect(list).toEqual({ p.Oto.Dankai[2] })
		for kaku = 1, 3 do
			list, fushime = GekihaEnshutsu.otoOf(flushOf(5, 3, true, kaku))
			expect(fushime).toBe(true)
			expect(list).toEqual(p.Oto.Fushime[kaku])
			expect(#list <= p.OtoMax).toBe(true)
		end
	end
)

test(
	"節目を越えた窓だけに祝賀・良報の短い歓声の場面 Fushime を添え、一度にいくつ越えても窓1つに1回で、節目でない窓には添えない",
	function()
		-- 99→101・499→501・999→1001 は、どの格も同じ場面（Kanki 節の Fushime）
		for _, case in { { 99, 101 }, { 499, 501 }, { 999, 1001 } } do
			local flush = addAt(activeAt(case[1]), case[2], 1) :: GekihaEnshutsu.Flush
			expect(GekihaEnshutsu.kankiOf(flush)).toBe("Fushime")
			-- 歓声を鳴らせないときの今までの節目の音は残す
			local list, fushime = GekihaEnshutsu.otoOf(flush)
			expect(fushime).toBe(true)
			expect(#list >= 1).toBe(true)
		end
		expect(GekihaEnshutsu.KANKI_BAMEN).toBe("Fushime")
		expect(Config.Kanki.Bamen[GekihaEnshutsu.KANKI_BAMEN] ~= nil).toBe(true)
		-- 0→2600 で 100〜2600 の節目をまとめて越えても、窓1つ（二千人撃破）に歓声1回
		local state = activeAt(0)
		local flush = addAt(state, 2600, 1) :: GekihaEnshutsu.Flush
		expect((flush.fushime :: GekihaEnshutsu.Fushime).value).toBe(2000)
		expect(GekihaEnshutsu.kankiOf(flush)).toBe("Fushime")
		-- 越えた後の節目でない窓（加算のまとまり・連続撃破の段階）には添えない
		local after = addAt(state, 2650, 2) :: GekihaEnshutsu.Flush
		expect(after.fushime).toBe(nil)
		expect(GekihaEnshutsu.kankiOf(after)).toBe(nil)
		expect(GekihaEnshutsu.kankiOf(addAt(activeAt(5), 6, 1) :: GekihaEnshutsu.Flush)).toBe(nil)
		-- 止めている間（リザルト・イベントシーン）と同期で越えた節目は窓を出さないので、戻ってからも古い節目の歓声は無い
		local tometa = activeAt(95)
		GekihaEnshutsu.observe(tometa, 120, 3)
		GekihaEnshutsu.setActive(tometa, false, 120)
		expect(GekihaEnshutsu.flush(tometa)).toBe(nil)
		GekihaEnshutsu.setActive(tometa, true, 120)
		expect(GekihaEnshutsu.flush(tometa)).toBe(nil)
		local doki = activeAt(0)
		GekihaEnshutsu.observe(doki, 999, 4, 999)
		expect(GekihaEnshutsu.flush(doki)).toBe(nil)
	end
)

test(
	"同じ撃破で届く敵将の最終撃破・良報の歓声と節目の歓声は、節目の窓の遅れ（Matome 秒）の差なら、どちらが先でも1つの歓声にまとめる",
	function()
		-- どの場面が先に鳴らし始めても、Matome 秒後に来た次の歓声はフェードの前なので鳴らし直さない（歓声を積み重ねない）
		for _, bamen in Kanki.BAMEN do
			local kukan = Kanki.kukanOf(Kanki.paramsOf(bamen), Kanki.SOZAI.nagasa)
			if not Kanki.matomeru(kukan, p.Matome) then
				error(`{bamen} の歓声の {p.Matome} 秒後の節目の歓声をまとめない`)
			end
		end
	end
)

test(
	"撃破の音は OtoInterval 秒あけ、空きが無ければ鳴らさない。節目の音はいつも鳴らす",
	function()
		expect(GekihaEnshutsu.otoKyoka(nil, 0, 2, false)).toBe(true)
		expect(GekihaEnshutsu.otoKyoka(1, 1 + p.OtoInterval - 0.01, 2, false)).toBe(false)
		expect(GekihaEnshutsu.otoKyoka(1, 1 + p.OtoInterval, 2, false)).toBe(true)
		expect(GekihaEnshutsu.otoKyoka(nil, 0, 0, false)).toBe(false)
		expect(GekihaEnshutsu.otoKyoka(1, 1, 0, true)).toBe(true)
	end
)

test(
	"仮の値は範囲の中で、撃破の音は登録表の名前だけを使い、作り置きの数は1以上",
	function()
		expect(p.Matome > 0 and p.Matome <= 0.2).toBe(true)
		expect(p.Punch > 1 and p.MatomePunch >= p.Punch).toBe(true)
		expect(p.MatomeFull >= 2).toBe(true)
		expect(p.LandingMin >= 0.25 and p.LandingMin <= p.LandingMax and p.LandingMax <= 0.45).toBe(true)
		expect(p.RenzokuWindow > 0).toBe(true)
		for index = 2, #p.RenzokuDankai do
			expect(p.RenzokuDankai[index] > p.RenzokuDankai[index - 1]).toBe(true)
		end
		-- 節目の格の数は、1000ごとが 500ごとの、500ごとが 100ごとの倍数
		expect(p.FushimeMax % p.FushimeStrong).toBe(0)
		expect(p.FushimeStrong % p.FushimeInterval).toBe(0)
		expect(#p.FushimeTime).toBe(3)
		expect(#p.FushimePunch).toBe(3)
		for kaku = 1, 3 do
			expect(p.FushimeTime[kaku] >= 0.9 and p.FushimeTime[kaku] <= 1.6).toBe(true)
			expect(p.FushimePunch[kaku] > 1).toBe(true)
		end
		-- 1000ごとだけ最大級に長く、格の順に長くなる
		expect(p.FushimeTime[1] < p.FushimeTime[2] and p.FushimeTime[2] < p.FushimeTime[3]).toBe(true)
		-- 「+N」は約 16px だけ動き、約 0.5 秒で消える
		expect(p.KasanIdo > 0 and p.KasanIdo <= 24).toBe(true)
		expect(p.KasanSaidai > 0 and p.KasanSaidai <= 0.5).toBe(true)
		expect(p.DaiEnshutsuMax >= 1 and p.KasanMax >= 1 and p.SoshokuMax >= 1 and p.OtoMax >= 1).toBe(true)
		local otos = { p.Oto.Matome }
		for _, oto in p.Oto.Dankai do
			table.insert(otos, oto)
		end
		expect(#p.Oto.Dankai).toBe(#p.RenzokuDankai)
		expect(#p.Oto.Fushime).toBe(3)
		for _, list in p.Oto.Fushime do
			expect(#list >= 1 and #list <= p.OtoMax).toBe(true)
			for _, oto in list do
				table.insert(otos, oto)
			end
		end
		for _, oto in otos do
			if not Sounds.get(oto.Sound) then
				error(`{oto.Sound} は Sounds.luau の登録表に無い`)
			end
			expect(oto.Speed > 0 and oto.Volume > 0 and oto.Volume <= 1).toBe(true)
		end
	end
)

type Named = { name: string, rect: TouchLayout.Rect }

-- 置き場所 r の、画面からのはみ出しと、避ける部品との重なりを文にして集める（無ければ空）
local function problemsOf(
	label: string,
	r: TouchLayout.Rect,
	width: number,
	height: number,
	avoided: { Named },
	gap: number
): { string }
	local problems = {}
	if r.x < 0 or r.y < 0 or r.x + r.width > width or r.y + r.height > height then
		table.insert(problems, `{label} が画面からはみ出す`)
	end
	for _, other in avoided do
		if TouchLayout.overlaps(r, other.rect, gap - 1e-6) then
			table.insert(problems, `{label} が {other.name} と重なる`)
		end
	end
	return problems
end

local function shifted(r: TouchLayout.Rect, dy: number): TouchLayout.Rect
	return { x = r.x, y = r.y + dy, width = r.width, height = r.height }
end

-- 再出撃の保護の表示（左下の枠の上に 6 あけて出す 300x46）
local function hogoOf(status: TouchLayout.Rect): TouchLayout.Rect
	return { x = status.x, y = status.y - 6 - 46, width = 300, height = 46 }
end

-- PC の窓で避ける部品（PC の部品、見ている味方部隊の詳細、固定札、保護の間は保護の表示と上へ寄せた台詞）
local function pcAvoidedOf(width: number, height: number, count: number, lift: number): { Named }
	local screens = TouchLayout.pcScreensOf(width, height, count)
	local list: { Named } = {}
	for name, r in screens do
		table.insert(list, { name = name, rect = r })
	end
	if lift > 0 then
		table.insert(list, { name = "Hogo", rect = hogoOf(screens.Status) })
		table.insert(list, { name = "LiftedSerifu", rect = shifted(screens.Serifu, -lift) })
	end
	local shosai = TouchLayout.pcButaiShosaiOf(width, height, count)
	if shosai then
		table.insert(list, { name = "ButaiShosai", rect = shosai })
	end
	local kotei = TouchLayout.pcKoteiFudaOf(width, height, count)
	if kotei then
		table.insert(list, { name = "KoteiFuda", rect = kotei })
	end
	return list
end

-- タッチの配置で避ける部品（ボタン・秘計の枚・ジャンプボタン・ほかの部品・台詞・詳細・固定札・サムスティックの範囲、
-- 保護の間は保護の表示と上へ寄せた台詞）
local function touchAvoidedOf(layout: TouchLayout.Layout, lift: number): { Named }
	local list: { Named } = {
		{ name = "Attack", rect = layout.attack },
		{ name = "ChargeKogeki", rect = layout.chargeKogeki },
		{ name = "Guard", rect = layout.guard },
		{ name = "Ougi", rect = layout.ougi },
		{ name = "Serifu", rect = layout.serifu },
		{ name = "Jump", rect = layout.jump },
		{ name = "Thumbstick", rect = TouchLayout.thumbstickOf(layout.width, layout.height) },
	}
	for slot, r in layout.hikei do
		table.insert(list, { name = `Hikei{slot}`, rect = r })
	end
	local screens = TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale)
	for name, r in screens do
		table.insert(list, { name = name, rect = r })
	end
	if layout.butaiShosai then
		table.insert(list, { name = "ButaiShosai", rect = layout.butaiShosai })
	end
	if layout.koteiFuda then
		table.insert(list, { name = "KoteiFuda", rect = layout.koteiFuda })
	end
	if lift > 0 then
		table.insert(list, { name = "LiftedSerifu", rect = shifted(layout.serifu, -lift) })
		table.insert(list, { name = "Hogo", rect = hogoOf(screens.Status) })
	end
	return list
end

test(
	"PC の窓では、右下に秘計の枚→連続撃破の帯→撃破の合計を 4 ずつあけて積み、大見出しをその上に右端をそろえて置く",
	function()
		-- 1920x1080・1366x768・1280x720。秘計の枚 3 枚、再出撃の保護なし（本人の画面に近い 996x672 は下の検査）
		for _, size in { { 1920, 1080 }, { 1366, 768 }, { 1280, 720 } } do
			local width, height = size[1], size[2]
			local screens = TouchLayout.pcScreensOf(width, height, 3)
			local gekihasu, obi, hikei = screens.Gekihasu, screens.Renzoku, screens.Hikei
			if not hikei then
				error(`{width}x{height}: 秘計の枚の並びが無い`)
			end
			-- 撃破は右上（トップバーの空きの中）、連続撃破の帯（高さ 28）はその直下 4、秘計の枚は画面の下の余白にそろえる。
			-- 右端はどれも窓の右の余白 24 にそろえる
			expect(gekihasu.y < 0).toBe(true)
			expect(obi.y - (gekihasu.y + gekihasu.height)).toBe(HudKankaku.TonariRenzoku)
			expect(hikei.y + hikei.height).toBe(height - 24)
			expect(obi.height).toBe(GekihaEnshutsu.RENZOKU_HEIGHT)
			for _, r in { gekihasu, obi, hikei } do
				expect(r.x + r.width).toBe(width - 24)
			end
			local basho = GekihaEnshutsu.pcBashoOf(width, height, 3)
			local fushime, renzoku = basho.fushime, basho.renzoku
			if not fushime or not renzoku then
				error(`{width}x{height}: 置けない`)
			end
			-- 右下の秘計の枚の上端は、窓の下から 24（余白）+ 58（枚）= 82。その上に 8 あける。
			-- 1280x720 は、ミニマップの下の詳細の通常の2段（下端 290 + 158。#182 の PM判断 2026-10-28 09:45 から、画面に使わない
			-- 大見出しの定位置を空けて省スペースの2段にしない）と 8 あけられないので、画面に使わない大見出しは縮める（札は変わらない）
			if height >= 290 + 158 + 8 + 80 + 8 + 82 then
				expect(basho.fushimeScale).toBe(1)
				expect({ fushime.x, fushime.y, fushime.width, fushime.height }).toEqual({
					width - 24 - 320,
					height - 82 - 8 - 80,
					320,
					80,
				})
			else
				expect(basho.fushimeScale < 1).toBe(true)
			end
			-- 札は帯の中に、右端を撃破の右端にそろえて置く（撃破の直下）
			expect(basho.renzokuScale).toBe(1)
			expect({ renzoku.x, renzoku.y, renzoku.width, renzoku.height }).toEqual({
				width - 24 - 168,
				gekihasu.y + gekihasu.height + 4,
				168,
				28,
			})
		end
	end
)

test(
	"PC のどの大きさの窓でも、大見出しと札は置けたら画面に収まり、PC の部品・詳細・固定札・互いと重ならず、0.7 倍より縮めない",
	function()
		local failures = {}
		local placedFushime = 0
		local placedRenzoku = 0
		for count = 0, 3 do
			for width = 640, 2600, 40 do
				for height = 360, 1200, 20 do
					for _, lift in { 0, 52 } do
						local basho = GekihaEnshutsu.pcBashoOf(width, height, count, lift)
						local obstacles = pcAvoidedOf(width, height, count, lift)
						local problems = {}
						local fushime, renzoku = basho.fushime, basho.renzoku
						if fushime then
							placedFushime += 1
							expect(basho.fushimeScale >= 0.7).toBe(true)
							for _, problem in problemsOf("大見出し", fushime, width, height, obstacles, 8) do
								table.insert(problems, problem)
							end
						end
						if renzoku then
							placedRenzoku += 1
							-- 札は右下の一群（撃破の表示・秘計の枚と同じくいつも空けておく）の中の連続撃破の帯に収まる
							local obi = TouchLayout.pcScreensOf(width, height, count).Renzoku
							if
								renzoku.x < obi.x
								or renzoku.y < obi.y
								or renzoku.x + renzoku.width > obi.x + obi.width
								or renzoku.y + renzoku.height > obi.y + obi.height
							then
								table.insert(problems, "札が連続撃破の帯からはみ出す")
							end
						end
						if fushime and renzoku and TouchLayout.overlaps(fushime, renzoku, 8 - 1e-6) then
							table.insert(problems, "大見出しと札が重なる")
						end
						if #problems > 0 then
							table.insert(
								failures,
								`{width}x{height} 枚{count} 寄せ{lift}: {table.concat(problems, "、")}`
							)
						end
					end
				end
			end
		end
		expect(failures).toEqual({})
		expect(placedFushime > 0).toBe(true)
		expect(placedRenzoku > 0).toBe(true)
	end
)

test(
	"PC の避ける部品には、再出撃の保護の間だけ保護の表示と上へ寄せた台詞を入れる",
	function()
		local normal = GekihaEnshutsu.pcObstaclesOf(1280, 720, 3, 0)
		local lifted = GekihaEnshutsu.pcObstaclesOf(1280, 720, 3, 52)
		expect(#lifted - #normal).toBe(2)
		-- 保護の表示（左下の枠の上 6）と、52 上へ寄せた台詞（窓の下から 108 + 52 が下端）
		local status = TouchLayout.pcScreensOf(1280, 720, 3).Status
		local found = { hogo = false, serifu = false }
		for _, r in lifted do
			if r.x == 24 and r.y == status.y - 6 - 46 and r.width == 300 and r.height == 46 then
				found.hogo = true
			end
			if r.x == 24 and r.y == 720 - 108 - 96 - 52 and r.width == 440 and r.height == 96 then
				found.serifu = true
			end
		end
		expect(found).toEqual({ hogo = true, serifu = true })
		-- 本人の画面に近い 996x672 では、保護の間も連続撃破の札を撃破の直上の帯に置き、保護の有無で置き場所を変えない
		-- （#182 の PM判断 2026-10-22 18:46 で左下の枠の上の操作の案内を消したので、寄せた案内の上へずらさない）
		for count = 0, 3 do
			local nashi = GekihaEnshutsu.pcBashoOf(996, 672, count, 0).renzoku
			local ari = GekihaEnshutsu.pcBashoOf(996, 672, count, 52).renzoku
			if not nashi or not ari then
				error(`枚{count}: 置けない`)
			end
			expect({ ari.x, ari.y, ari.width }).toEqual({ nashi.x, nashi.y, nashi.width })
			expect(ari.x + ari.width).toBe(996 - 24)
		end
		-- 秘計を持ち込んでいなければ、画面に使わない大見出しも、詳細の通常の2段の下に保護の有無で変えずに縮めずに置ける
		local noHikei = GekihaEnshutsu.pcBashoOf(996, 672, 0, 0)
		local noHikeiLifted = GekihaEnshutsu.pcBashoOf(996, 672, 0, 52)
		expect(noHikeiLifted.fushimeScale).toBe(1)
		local nashi, ari = noHikei.fushime, noHikeiLifted.fushime
		expect(ari and { ari.x, ari.y, ari.width }).toEqual(nashi and { nashi.x, nashi.y, nashi.width })
		-- 秘計の枚を出していても、詳細は通常の2段（#182 の PM判断 2026-10-28 09:45。前は画面に使わない大見出しの定位置を
		-- 空けて省スペースの2段にした）
		local _, compact = TouchLayout.pcButaiShosaiOf(996, 672, 3)
		expect(compact).toBe(false)
	end
)

test(
	"タッチの配置のどの横画面でも、札は置けたら収まり、読める大きさで、ボタン・部品・サムスティックの範囲と重ならない（前の節目の大見出しの置き場所は求めない）",
	function()
		local gap = Config.TouchControls.Gap
		local minText = Config.SmallScreen.MinTextSize
		local failures = {}
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width < height then
					continue
				end
				local layout = TouchLayout.compute(width, height)
				for _, lift in { 0, 52 } do
					local basho = GekihaEnshutsu.touchBashoOf(layout, lift)
					local problems = {}
					-- 節目は墨帯に出すので、画面に使わない大見出しの置き場所は求めない（#182 の PM判断 2026-10-28 朝）
					if basho.fushime then
						table.insert(problems, "大見出しの置き場所を求めた")
					end
					local renzoku = basho.renzoku
					if renzoku then
						for _, problem in
							problemsOf("札", renzoku, layout.width, layout.height, touchAvoidedOf(layout, lift), gap)
						do
							table.insert(problems, problem)
						end
						if GekihaEnshutsu.RENZOKU_MIDASHI_SIZE * basho.renzokuScale * layout.scale < minText - 1e-9 then
							table.insert(problems, "札の文字が読める下限より小さい")
						end
					end
					if #problems > 0 then
						table.insert(failures, `{width}x{height} 寄せ{lift}: {table.concat(problems, "、")}`)
					end
				end
			end
		end
		expect(failures).toEqual({})
	end
)

-- タッチの配置で、撃破の右（下端をそろえる）の札の候補が空いていれば、置く場所と倍率（読める下限を下回らない倍率の大きい順で
-- 最初に空いている候補）。空いているは、画面の端の余白（TouchControls 節の Margin）の内に収まり、今ある部品（touchAvoidedOf と
-- ジャンプボタンから右下の角まで）のどれとも Gap 以上あくこと。どの倍率でも空いていなければ nil と、一番大きい候補に掛かる部品の
-- 名前
local function touchAkiOf(layout: TouchLayout.Layout, lift: number): (TouchLayout.Rect?, number, { string })
	local c = Config.TouchControls
	local gekihasu = TouchLayout.screensOf(layout.width, layout.height, nil, layout.scale).Gekihasu
	local avoided = touchAvoidedOf(layout, lift)
	local jump = layout.jump
	table.insert(avoided, {
		name = "JumpKado",
		rect = { x = jump.x, y = jump.y, width = layout.width - jump.x, height = layout.height - jump.y },
	})
	local floor = Config.SmallScreen.MinTextSize / (GekihaEnshutsu.RENZOKU_MIDASHI_SIZE * layout.scale)
	local first: { string }? = nil
	for _, k in { math.max(1, floor), math.max(0.85, floor) } do
		local w, h = GekihaEnshutsu.RENZOKU_WIDTH * k, GekihaEnshutsu.RENZOKU_HEIGHT * k
		local r =
			{ x = gekihasu.x + gekihasu.width + c.Gap, y = gekihasu.y + gekihasu.height - h, width = w, height = h }
		local kakaru: { string } = {}
		if r.x < c.Margin or r.y < 0 or r.x + w > layout.width - c.Margin or r.y + h > layout.height - c.Margin then
			table.insert(kakaru, "画面の端")
		end
		for _, other in avoided do
			if TouchLayout.overlaps(r, other.rect, c.Gap - 1e-6) then
				table.insert(kakaru, other.name)
			end
		end
		if #kakaru == 0 then
			return r, k, {}
		end
		first = first or kakaru
	end
	return nil, 1, first or {}
end

test(
	"タッチの配置では、撃破の右が今ある部品と Gap 以上あけて空いていれば、狭い画面でも横長の画面でも必ず札をそこに置き、知らせの並びの枠へ回さない（使っていない前の節目の大見出しの場所を避けない。#182 の PM判断 2026-10-28 朝）",
	function()
		local failures = {}
		local placed = 0
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width < height then
					continue
				end
				for _, sumaho in { false, true } do
					local layout = TouchLayout.compute(width, height, nil, sumaho)
					for _, lift in { 0, 52 } do
						local basho = GekihaEnshutsu.touchBashoOf(layout, lift)
						local aki, k = touchAkiOf(layout, lift)
						local renzoku = basho.renzoku
						local name = `{width}x{height} スマホ{sumaho} 寄せ{lift}`
						if aki and not renzoku then
							table.insert(failures, `{name}: 撃破の右が空いているのに置かない`)
						elseif renzoku and not aki then
							table.insert(failures, `{name}: 撃破の右が空いていないのに置く`)
						elseif renzoku and aki then
							if
								math.abs(renzoku.x - aki.x) > 1e-6
								or math.abs(renzoku.y - aki.y) > 1e-6
								or math.abs(basho.renzokuScale - k) > 1e-9
							then
								table.insert(failures, `{name}: 空いている一番大きい候補と違う`)
							end
						end
						if not sumaho and lift == 0 and renzoku then
							placed += 1
						end
					end
					-- 再出撃の保護の前と後で、札の置き場所（撃破の表示の札か知らせの並びの枠か）を変えない
					local before = GekihaEnshutsu.touchBashoOf(layout, 0).renzoku
					local after = GekihaEnshutsu.touchBashoOf(layout, 52).renzoku
					if (before == nil) ~= (after == nil) then
						table.insert(
							failures,
							`{width}x{height} スマホ{sumaho}: 保護の前と後で置き場所が変わる`
						)
					end
				end
			end
		end
		expect(failures).toEqual({})
		-- 560x240〜2600x1100 の横長の 2092 通りのうち、撃破の右に札を置ける画面（前は大見出しを避けて 117 通り）
		expect(placed).toBe(1502)

		-- 大きいタッチの画面と、幅に比べて背の低い横長の画面。前は撃破の右に置いた大見出し（276, 8 の 320x80）を避けて、空いて
		-- いても知らせの並びの枠に出した。札は撃破（24, 8 の 240x72）の右に Gap 12 あけ、下端をそろえて置く
		local cases = {
			{ 1920, 1080, 276, 52, 1 },
			{ 1920, 1022, 276, 52, 1 },
			-- 背の低い横長の画面は、読める下限まで札を大きくする（倍率 0.5625 の画面で 12 / (14 x 0.5625)）
			{ 960, 360, 276, 80 - 28 * 12 / (14 * 0.5625), 12 / (14 * 0.5625) },
		}
		for _, case in cases do
			local layout = TouchLayout.compute(case[1], case[2])
			local basho = GekihaEnshutsu.touchBashoOf(layout, 0)
			local renzoku = basho.renzoku
			if not renzoku then
				error(`{case[1]}x{case[2]}: 札を置けない`)
			end
			expect(renzoku.x).toBeNear(case[3], 1e-6)
			expect(renzoku.y).toBeNear(case[4], 1e-6)
			expect(basho.renzokuScale).toBeNear(case[5], 1e-9)
			expect(GekihaEnshutsu.fudaOkibaOf(basho)).toBe("Fuda")
		end

		-- 主なスマホとタブレットは、撃破の右の札が上部の真ん中の戦況の帯に掛かるので、今までどおり知らせの並びの枠に出す
		-- （今ある部品との重なりは避けたまま）
		for _, size in { { 667, 375 }, { 844, 390 }, { 932, 430 }, { 1024, 768 }, { 1180, 820 }, { 1366, 1024 } } do
			for _, sumaho in { false, true } do
				local layout = TouchLayout.compute(size[1], size[2], nil, sumaho)
				local basho = GekihaEnshutsu.touchBashoOf(layout, 0)
				expect(basho.renzoku).toBe(nil)
				expect(GekihaEnshutsu.fudaOkibaOf(basho)).toBe("Shirase")
				local _, _, kakaru = touchAkiOf(layout, 0)
				expect(table.find(kakaru, "BattleStatus") ~= nil).toBe(true)
			end
		end
	end
)

test(
	"タッチの配置で撃破の右に置いた札は、節目と秘計の墨帯（前の大見出しの代わりに今出す節目の表示）の箱と重ならない",
	function()
		local failures = {}
		local checked = 0
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width < height then
					continue
				end
				local layout = TouchLayout.compute(width, height)
				local renzoku = GekihaEnshutsu.touchBashoOf(layout, 0).renzoku
				if not renzoku then
					continue
				end
				checked += 1
				-- 墨帯の置き場所は画面のピクセルなので、配置の倍率で割って設計の大きさにする
				local hakos: { Named } = {}
				for kaku = 1, 3 do
					local okiba = Sumiobi.touchOkibaOf("Fushime", layout, kaku)
					if okiba then
						table.insert(hakos, { name = `Fushime{kaku}`, rect = Sumiobi.hakoOf("Fushime", okiba) })
					end
				end
				local hikei = Sumiobi.touchOkibaOf("Hikei", layout)
				if hikei then
					table.insert(hakos, { name = "Hikei", rect = Sumiobi.hakoOf("Hikei", hikei) })
				end
				for _, hako in hakos do
					local r = hako.rect
					local s = layout.scale
					local design = { x = r.x / s, y = r.y / s, width = r.width / s, height = r.height / s }
					if TouchLayout.overlaps(renzoku, design) then
						table.insert(failures, `{width}x{height}: 札が {hako.name} の墨帯と重なる`)
					end
				end
			end
		end
		expect(failures).toEqual({})
		expect(checked).toBe(1502)
	end
)

test(
	"PC の低い窓では、大見出しを右下の一群の上に置き、画面の真ん中より上には置かない",
	function()
		-- 秘計を持ち込んでいない 996x672 では、連続撃破の帯（窓の下から 128 が上端）の上に 8 あけて置く（#182 の PM判断
		-- 2026-10-22 18:46 で左下の枠の上の操作の案内を消したので、前のように案内の上へずらさない）
		local basho = GekihaEnshutsu.pcBashoOf(996, 672, 0)
		local fushime = basho.fushime
		if not fushime then
			error("置けない")
		end
		expect({ fushime.x, fushime.y }).toEqual({ 996 - 24 - 320, 672 - 96 - 8 - 80 })
		for count = 0, 3 do
			for width = 640, 2600, 40 do
				for height = 360, 1200, 20 do
					local placed = GekihaEnshutsu.pcBashoOf(width, height, count).fushime
					if placed then
						expect(placed.y >= height * 0.4 - 1e-6).toBe(true)
					end
				end
			end
		end
	end
)

test(
	"連続撃破の札は、PC ではいつも撃破の表示の札に、札を置けないスマホでは知らせの並びの先頭の枠に出す",
	function()
		-- PC は札の帯をいつも空けているので、どの窓でも撃破の表示の札（PC の配置は変えない）
		for count = 0, 3 do
			for width = 640, 2600, 80 do
				for height = 360, 1200, 40 do
					expect(GekihaEnshutsu.fudaOkibaOf(GekihaEnshutsu.pcBashoOf(width, height, count))).toBe("Fuda")
				end
			end
		end
		-- PM判断 10/22 09:45 の狭い画面（スマホの横画面）。札の置き場所が無く（戦況の帯と秘計の知らせに掛かる）、知らせの並びの
		-- 先頭の枠に出す。
		-- 並び（1件）は画面に置けて、文字は読める大きさ
		for _, size in { { 667, 317 }, { 560, 285 }, { 560, 240 } } do
			local layout = TouchLayout.compute(size[1], size[2])
			local basho = GekihaEnshutsu.touchBashoOf(layout)
			expect(basho.renzoku).toBe(nil)
			expect(basho.fushime).toBe(nil)
			expect(GekihaEnshutsu.fudaOkibaOf(basho)).toBe("Shirase")
			local notice = layout.hikeiNotice
			expect(notice.x >= 0 and notice.x + notice.width <= layout.width).toBe(true)
			expect(Config.TouchControls.HikeiNoticeMax >= 1).toBe(true)
			expect(14 * layout.hikeiNoticeScale >= Config.SmallScreen.MinTextSize - 1e-9).toBe(true)
		end
		-- 札を置けるタッチの画面では撃破の右の札のまま
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width >= height then
					local basho = GekihaEnshutsu.touchBashoOf(TouchLayout.compute(width, height))
					expect(GekihaEnshutsu.fudaOkibaOf(basho)).toBe(if basho.renzoku then "Fuda" else "Shirase")
				end
			end
		end
	end
)

test(
	"札の中身は、連続撃破なら「連続撃破 N」を段階の色で、端に縮めた節目なら節目の文を金で出す",
	function()
		expect(GekihaEnshutsu.fudaTextOf({ renzoku = 3, dankai = 1 })).toBe("連続撃破 3")
		expect(GekihaEnshutsu.fudaIroOf({ renzoku = 3, dankai = 1 })).toBe("Shiro")
		expect(GekihaEnshutsu.fudaIroOf({ renzoku = 12, dankai = 2 })).toBe("UsuKin")
		expect(GekihaEnshutsu.fudaIroOf({ renzoku = 25, dankai = 3 })).toBe("Kin")
		-- 節目の文は連続撃破の段階によらず金（連続撃破が途切れていても出す）
		expect(GekihaEnshutsu.fudaTextOf({ fushime = "千人撃破", dankai = 0 })).toBe("千人撃破")
		expect(GekihaEnshutsu.fudaIroOf({ fushime = "千人撃破", dankai = 0 })).toBe("Kin")
		expect(GekihaEnshutsu.fudaIroOf({ fushime = "200撃破", renzoku = 5, dankai = 1 })).toBe("Kin")
	end
)

test(
	"連続撃破の札は資料の A の大量撃破にそろえ、小さい見出しの右に段階ごとに大きくする数を出し、節目の文は見出しなしの金",
	function()
		local function mojiOf(count: number): GekihaEnshutsu.FudaMoji
			return GekihaEnshutsu.fudaMojiOf({ renzoku = count, dankai = GekihaEnshutsu.dankaiOf(count) })
		end
		expect(GekihaEnshutsu.RENZOKU_MIDASHI_SIZE).toBe(14)
		expect(GekihaEnshutsu.RENZOKU_MIDASHI_SIZE >= Config.SmallScreen.MinTextSize).toBe(true)
		expect(mojiOf(3)).toEqual({ midashi = "連続撃破", suuji = "3", suujiSize = 20, iro = "Shiro" })
		expect(mojiOf(12)).toEqual({ midashi = "連続撃破", suuji = "12", suujiSize = 24, iro = "UsuKin" })
		expect(mojiOf(47)).toEqual({ midashi = "連続撃破", suuji = "47", suujiSize = 28, iro = "Kin" })
		-- 数はどの段階でも見出しより大きい
		for _, size in GekihaEnshutsu.RENZOKU_SUUJI_SIZES do
			expect(size > GekihaEnshutsu.RENZOKU_MIDASHI_SIZE).toBe(true)
		end
		expect(GekihaEnshutsu.fudaMojiOf({ fushime = "千人撃破", renzoku = 5, dankai = 1 })).toEqual({
			midashi = nil,
			suuji = "千人撃破",
			suujiSize = 20,
			iro = "Kin",
		})
		-- 段階が上がったときは数だけを 1.5 倍から 0.25 秒で戻す
		expect(GekihaEnshutsu.RENZOKU_SUUJI_POP).toBe(1.5)
		expect(GekihaEnshutsu.RENZOKU_SUUJI_POP_TIME).toBe(0.25)
	end
)

test(
	"連続撃破の札の数は右の余白の内に右寄せし、見出しはその左に Kumi あけ、どれも札の幅と高さに収まる",
	function()
		local w, h = GekihaEnshutsu.RENZOKU_WIDTH, GekihaEnshutsu.RENZOKU_HEIGHT
		-- 「連続撃破」14px の太字は約 56、数は 1 桁 20px から 3 桁 28px まで（太字の数字は 1 字を大きさの 0.6 倍とみる）
		for _, case in { { "3", 20 }, { "47", 28 }, { "120", 28 } } do
			local suujiWidth = measureDigits(case[1], case[2])
			local narabi = GekihaEnshutsu.fudaNarabiOf(suujiWidth, 56)
			local midashi = narabi.midashi
			if not midashi then
				error("見出しが無い")
			end
			expect(narabi.suuji.x + narabi.suuji.width).toBe(w - 10)
			expect(narabi.suuji.x - (midashi.x + midashi.width)).toBe(HudKankaku.Kumi)
			expect(midashi.x >= 0).toBe(true)
			-- 見出しと数は下端をそろえ、窓の残りの細線の上に置く
			expect(midashi.y + midashi.height).toBe(narabi.suuji.y + narabi.suuji.height)
			expect(narabi.suuji.y + narabi.suuji.height <= narabi.nokori.y).toBe(true)
			expect(narabi.nokori.y + narabi.nokori.height).toBe(h)
			expect(narabi.nokori.x + narabi.nokori.width).toBe(w - 10)
			expect(narabi.nokori.x >= 0).toBe(true)
		end
		-- 節目の文は見出しなし
		expect(GekihaEnshutsu.fudaNarabiOf(100, nil).midashi).toBe(nil)
	end
)

test(
	"窓の残りの細線は、最後の撃破の直後に満ち、連続撃破が途切れる時刻に 0 になる",
	function()
		expect(GekihaEnshutsu.nokoriOf(10 + p.RenzokuWindow, 10)).toBe(1)
		expect(GekihaEnshutsu.nokoriOf(10 + p.RenzokuWindow, 10 + p.RenzokuWindow / 2)).toBeNear(0.5)
		expect(GekihaEnshutsu.nokoriOf(10 + p.RenzokuWindow, 10 + p.RenzokuWindow)).toBe(0)
		expect(GekihaEnshutsu.nokoriOf(10 + p.RenzokuWindow, 20)).toBe(0)
		expect(GekihaEnshutsu.nokoriOf(nil, 10)).toBe(0)
		-- 撃破が続けば時刻が延びて満ち直す（GekihaEnshutsu.renzokuDeadline）
		local state = activeAt(0)
		addAt(state, 3, 10)
		expect(GekihaEnshutsu.nokoriOf(GekihaEnshutsu.renzokuDeadline(state), 10)).toBe(1)
		addAt(state, 5, 12)
		expect(GekihaEnshutsu.nokoriOf(GekihaEnshutsu.renzokuDeadline(state), 12)).toBe(1)
	end
)

-- 知らせの並びの先頭の枠の大きさ（HikeiNoticeController の HEIGHT と STRIPE。並びの倍率で縮める前）と、枠を使うタッチの画面
-- （撃破の右に札を置けない画面）の配置。横長の画面を 560x240 から 2600x1100 まで調べる
local SHIRASE_HEIGHT = 56
local SHIRASE_OBI = 6
local function shiraseLayouts(): { TouchLayout.Layout }
	local list: { TouchLayout.Layout } = {}
	for width = 560, 2600, 40 do
		for height = 240, 1100, 20 do
			if width >= height then
				local layout = TouchLayout.compute(width, height)
				if GekihaEnshutsu.fudaOkibaOf(GekihaEnshutsu.touchBashoOf(layout)) == "Shirase" then
					table.insert(list, layout)
				end
			end
		end
	end
	return list
end

-- 枠に出す中身（連続撃破の数と、端に縮めた節目の文）。幅は太字の見積もり（BattleStatus.textWidth）で数える
local SHIRASE_FUDA: { GekihaEnshutsu.Fuda } = {
	{ renzoku = 3, dankai = 1 },
	{ renzoku = 12, dankai = 2 },
	{ renzoku = 47, dankai = 3 },
	{ renzoku = 120, dankai = 3 },
	{ renzoku = 9999, dankai = 3 },
	{ fushime = "100撃破", dankai = 0 },
	{ fushime = "千人撃破", dankai = 1 },
	{ fushime = "九万九千人撃破", dankai = 3 },
}

local function shiraseNarabiOf(
	waku: GekihaEnshutsu.ShiraseWaku,
	fuda: GekihaEnshutsu.Fuda
): GekihaEnshutsu.ShiraseNarabi
	local moji = GekihaEnshutsu.fudaMojiOf(fuda)
	local midashi = moji.midashi
	return GekihaEnshutsu.shiraseNarabiOf(
		waku,
		fuda,
		BattleStatus.textWidth(moji.suuji, moji.suujiSize),
		if midashi then BattleStatus.textWidth(midashi, GekihaEnshutsu.RENZOKU_MIDASHI_SIZE) else nil
	)
end

test(
	"札を出し直すとき、連続撃破は数だけを 1.5 倍、端に縮めた節目の文は 1.18 倍から戻す",
	function()
		expect(GekihaEnshutsu.fudaPopOf({ renzoku = 3, dankai = 1 })).toBe(1.5)
		expect(GekihaEnshutsu.fudaPopOf({ renzoku = 25, dankai = 3 })).toBe(1.5)
		expect(GekihaEnshutsu.fudaPopOf({ fushime = "300撃破", renzoku = 5, dankai = 1 })).toBe(1.18)
		expect(GekihaEnshutsu.RENZOKU_FUSHIME_POP < GekihaEnshutsu.RENZOKU_SUUJI_POP).toBe(true)
	end
)

test(
	"狭い画面の知らせの並びの枠は、撃破の表示の札と同じく見出しと数を分け、数の左端を動かさず、どの画面でも枠に収める",
	function()
		local layouts = shiraseLayouts()
		-- PM判断 10/22 09:45 の3つの狭い画面を含む
		expect(#layouts > 100).toBe(true)
		local minText = Config.SmallScreen.MinTextSize
		local narrowest = math.huge
		for _, layout in layouts do
			local waku = { width = layout.hikeiNoticeWidth, height = SHIRASE_HEIGHT, obi = SHIRASE_OBI }
			narrowest = math.min(narrowest, waku.width)
			local where = `{layout.width * layout.scale}x{layout.height * layout.scale}`
			-- 一番小さい文字（見出しの 14px）も、並びの倍率で縮めて読める下限を下回らない
			if GekihaEnshutsu.RENZOKU_MIDASHI_SIZE * layout.hikeiNoticeScale < minText - 1e-9 then
				error(`{where}: 見出しが読める下限より小さい`)
			end
			local suujiLeft: number? = nil
			for _, fuda in SHIRASE_FUDA do
				local narabi = shiraseNarabiOf(waku, fuda)
				local suuji = narabi.suuji
				local moji = GekihaEnshutsu.fudaMojiOf(fuda)
				expect(suuji.height).toBe(moji.suujiSize)
				if moji.suujiSize * layout.hikeiNoticeScale < minText - 1e-9 then
					error(`{where}: 数が読める下限より小さい`)
				end
				-- 数（か節目の文）は左の帯の右の余白から枠の右の余白までに入り、窓の残りの細線の上に置く
				if suuji.x < SHIRASE_OBI + 10 or suuji.x + suuji.width > waku.width - 10 or suuji.y < 0 then
					error(`{where}: {moji.suuji} が枠からはみ出す`)
				end
				expect(suuji.y + suuji.height <= narabi.nokori.y).toBe(true)
				expect(narabi.nokori.x).toBe(SHIRASE_OBI + 10)
				expect(narabi.nokori.x + narabi.nokori.width).toBe(waku.width - 10)
				expect(narabi.nokori.y + narabi.nokori.height <= SHIRASE_HEIGHT).toBe(true)
				local midashi = narabi.midashi
				if fuda.fushime then
					expect(midashi).toBe(nil)
					expect(suuji.x).toBe(SHIRASE_OBI + 10)
				else
					if not midashi then
						error("見出しが無い")
					end
					-- 見出しは左の帯の右に、数はその右に Kumi あけ、下端をそろえる。数の左端は桁によらず同じ。見出しの箱は
					-- 測った幅より SHIRASE_MIDASHI_YOYU 広く、数との間の中に取る
					local yoyu = GekihaEnshutsu.SHIRASE_MIDASHI_YOYU
					expect(midashi.x).toBe(SHIRASE_OBI + 10)
					expect(suuji.x - (midashi.x + midashi.width - yoyu)).toBe(HudKankaku.Kumi)
					expect(suuji.x - (midashi.x + midashi.width) > 0).toBe(true)
					expect(midashi.y + midashi.height).toBe(suuji.y + suuji.height)
					suujiLeft = suujiLeft or suuji.x
					expect(suuji.x).toBe(suujiLeft)
				end
				-- 広げる倍率は fudaPopOf を上限にし、下の真ん中を要に広げた数が左の帯の右から枠の右端・上端までに収まる
				local k = narabi.pop
				expect(k >= 1 and k <= GekihaEnshutsu.fudaPopOf(fuda)).toBe(true)
				local cx, bottom = suuji.x + suuji.width / 2, suuji.y + suuji.height
				local w, h = suuji.width * k, suuji.height * k
				if cx - w / 2 < SHIRASE_OBI - 1e-9 or cx + w / 2 > waku.width + 1e-9 or bottom - h < -1e-9 then
					error(`{where}: {moji.suuji} を {k} 倍に広げると枠からはみ出す`)
				end
				-- 3 桁までの連続撃破は、どの画面でも資料の A の 1.5 倍のまま広げる
				if fuda.renzoku and fuda.renzoku < 1000 then
					expect(k).toBe(1.5)
				end
			end
		end
		-- 一番狭い枠（560x240 などで左の秘計の枚に近づかない幅まで狭めた枠）でも上を満たした
		expect(narrowest < 320).toBe(true)
	end
)

-- 縮めて描く字の幅の見込み。全角1字の送りを文字の大きさの a 倍とし、1字ごとに整数のピクセルへ丸める（10/22 の Studio の
-- 「連続撃破」は 14px で測って 40、並びの倍率 0.857 で描いて 36。a が 0.708〜0.75 なら両方に合う）
local function marume(x: number): number
	return math.floor(x + 0.5)
end

local function jiHabaOf(mojisu: number, a: number, size: number): number
	return mojisu * marume(a * size)
end

test(
	"狭い画面の知らせの並びの枠の見出しの箱は、測った幅に余白を足し、並びの倍率で縮めて描いた字の幅が丸めで広がっても字が収まる（数の左端は変えない）",
	function()
		local yoyu = GekihaEnshutsu.SHIRASE_MIDASHI_YOYU
		-- 余白は数との間（Kumi）の中に取る
		expect(yoyu > 0 and yoyu < HudKankaku.Kumi).toBe(true)
		local size = GekihaEnshutsu.RENZOKU_MIDASHI_SIZE
		local mojisu = utf8.len(GekihaEnshutsu.RENZOKU_MIDASHI) :: number
		expect(mojisu).toBe(4)
		-- 並びの倍率。読める下限（12/14 = 0.857）から 1 までを細かく刻んだものと、枠を使うタッチの画面の倍率
		local shita = TouchLayout.hikeiNoticeScaleOf(0.1)
		expect(math.abs(shita - 12 / 14) < 1e-9).toBe(true)
		local scales: { number } = {}
		for i = 0, 1000 do
			table.insert(scales, shita + (1 - shita) * i / 1000)
		end
		for _, layout in shiraseLayouts() do
			table.insert(scales, layout.hikeiNoticeScale)
		end
		-- 実際の画面で箱が字より狭いか。字は縮めた大きさのまま（小数）と整数に丸めた大きさの広い方、箱は画面のピクセルへの
		-- 丸めで 0.5 狭くなる見込みで比べる
		local function jiOf(s: number, a: number): number
			return math.max(jiHabaOf(mojisu, a, size * s), jiHabaOf(mojisu, a, marume(size * s)))
		end
		local function hamidasu(hako: number, s: number, a: number): boolean
			return hako * s - 0.5 < jiOf(s, a)
		end
		local waku = { width = 320, height = SHIRASE_HEIGHT, obi = SHIRASE_OBI }
		local fuda = { renzoku = 20, dankai = 3 }
		-- 10/22 の Studio の値（14px で測って 40、0.857 で描いて 36）。足す前の箱（約 34）は字が 2 はみ出し、足した後の箱は収まる
		local a = 0.72
		expect(jiHabaOf(mojisu, a, size)).toBe(40)
		expect(jiHabaOf(mojisu, a, size * shita)).toBe(36)
		expect(hamidasu(40, shita, a)).toBe(true)
		local narabi = GekihaEnshutsu.shiraseNarabiOf(waku, fuda, 30, 40)
		local midashi = narabi.midashi :: GekihaEnshutsu.Rect
		expect(midashi.width).toBe(40 + yoyu)
		expect(hamidasu(midashi.width, shita, a)).toBe(false)
		-- 1字の送りが文字の大きさの 0.6〜0.85 倍のどの字でも、どの倍率でも収まり、数の左端は足す前と同じ（測った幅 + Kumi）
		for step = 0, 100 do
			local okuri = 0.6 + 0.25 * step / 100
			local hakatta = jiHabaOf(mojisu, okuri, size)
			local n = GekihaEnshutsu.shiraseNarabiOf(waku, fuda, 30, hakatta)
			local m = n.midashi :: GekihaEnshutsu.Rect
			expect(m.width).toBe(hakatta + yoyu)
			expect(n.suuji.x).toBe(m.x + hakatta + HudKankaku.Kumi)
			for _, s in scales do
				if hamidasu(m.width, s, okuri) then
					local ji = jiOf(s, okuri)
					error(`送り {okuri}・倍率 {s} で見出しの箱 {m.width * s} が字 {ji} より狭い`)
				end
			end
		end
	end
)

-- 縮めて描く数の字の幅の見込み（上の jiHabaOf と同じく、1字の送りを文字の大きさの a 倍として1字ごとに整数のピクセルへ丸め、
-- a は字ごとに変える）。10/22 の Studio の値（28px で測って「20」は 30・「100」は 42、知らせの並びの倍率 0.857 で描いて 26・37。
-- 「10」は 24px で、0.857 で描いても箱に収まった）に合う送りを数字ごとに置く
local SUUJI_OKURI: { [string]: number } = { ["0"] = 15 / 28, ["1"] = 0.44, ["2"] = 15 / 28 }

local function suujiHabaOf(text: string, size: number): number
	local width = 0
	for _, code in utf8.codes(text) do
		width += marume(SUUJI_OKURI[utf8.char(code)] * size)
	end
	return width
end

-- 箱 hako（設計の大きさ）を倍率 s で縮めると、字 ji より狭いか（箱は画面のピクセルへの丸めで 0.5 狭くなる見込みで比べる）
local function hakoGaSemai(hako: number, s: number, ji: number): boolean
	return hako * s - 0.5 < ji
end

test(
	"連続撃破の数の部品の箱は、字数に合わせて測った幅より広げ、真ん中・上端・高さは並びの数の箱と同じにする",
	function()
		expect(GekihaEnshutsu.SUUJI_YOYU_JI).toBe(1.5)
		expect(GekihaEnshutsu.SUUJI_YOYU).toBe(1)
		-- 足す幅は 1.5 × 字数 + 1 を、箱の幅が整数になるよう切り上げる（部品の Size の Offset は整数で、端数は落ちる）
		local suuji = { x = 64, y = 10, width = 30, height = 28 }
		for _, case in { { "3", 3 }, { "20", 4 }, { "100", 6 }, { "9999", 7 }, { "300撃破", 9 } } do
			local hako = GekihaEnshutsu.suujiHakoOf(suuji, case[1])
			expect(hako.width - suuji.width).toBe(case[2])
			expect(hako.x + hako.width / 2).toBe(suuji.x + suuji.width / 2)
			expect(hako.y).toBe(suuji.y)
			expect(hako.height).toBe(suuji.height)
		end
		-- 測った幅に端数があっても、箱の幅は整数で、1.5 × 字数 + 1 より狭くならない
		for _, width in { 30.2, 30.5, 30.9 } do
			local hako = GekihaEnshutsu.suujiHakoOf({ x = 64, y = 10, width = width, height = 28 }, "20")
			expect(hako.width).toBe(math.floor(hako.width))
			expect(hako.width - width >= 4).toBe(true)
			expect(hako.x + hako.width / 2).toBe(64 + width / 2)
		end
		-- 並びの数の箱（飾りと広げる倍率を決める）は測った幅のまま
		local waku = { width = 320, height = SHIRASE_HEIGHT, obi = SHIRASE_OBI }
		expect(GekihaEnshutsu.shiraseNarabiOf(waku, { renzoku = 20, dankai = 3 }, 30, 40).suuji.width).toBe(30)
		expect(GekihaEnshutsu.fudaNarabiOf(30, 40).suuji.width).toBe(30)
		-- 知らせの並びの枠と撃破の表示の札の数の部品は、どちらもこの箱の幅で出す
		for _, path in { "src/client/Controllers/HikeiNoticeController.luau", "src/client/GekihaHyoji.luau" } do
			local source = testkit.readFile(path) :: string
			if not string.find(source, "GekihaEnshutsu.suujiHakoOf(", 1, true) then
				error(`{path} が数の箱を GekihaEnshutsu.suujiHakoOf で広げない`)
			end
		end
	end
)

test(
	"撃破の表示の札の数の箱は、文字の大きさを渡すと、字を小さくせず下端を変えずに文字の高さまで上へ広げる（28px の数）",
	function()
		local sizes = GekihaEnshutsu.RENZOKU_SUUJI_SIZES
		for _, case in { { 3, "3" }, { 10, "10" }, { 20, "20" }, { 100, "100" } } do
			local fuda = { renzoku = case[1], dankai = GekihaEnshutsu.dankaiOf(case[1]) }
			local moji = GekihaEnshutsu.fudaMojiOf(fuda)
			local narabi = GekihaEnshutsu.fudaNarabiOf(30, 40)
			local suuji = narabi.suuji
			local hako = GekihaEnshutsu.suujiHakoOf(suuji, case[2], moji.suujiSize)
			-- 並びの数の箱は札の高さ 28 から細線の上の 4 を除いた 24
			expect(suuji.height).toBe(GekihaEnshutsu.RENZOKU_HEIGHT - 4)
			-- 箱は文字より低くならず、広げるのは文字の高さまで（24px 以下の数の箱は 24 のまま）
			expect(hako.height).toBe(math.max(suuji.height, moji.suujiSize))
			-- 下端と真ん中（字の位置）と幅は変えない
			expect(hako.y + hako.height).toBe(suuji.y + suuji.height)
			expect(hako.x + hako.width / 2).toBe(suuji.x + suuji.width / 2)
			expect(hako.width).toBe(GekihaEnshutsu.suujiHakoOf(suuji, case[2]).width)
		end
		-- 3段階（20体から）の 28px の数だけが 24 から 28 になる（字の大きさは変えない）
		expect(sizes).toEqual({ 20, 24, 28 })
		local hako = GekihaEnshutsu.suujiHakoOf(GekihaEnshutsu.fudaNarabiOf(42, 40).suuji, "100", 28)
		expect(hako.height).toBe(28)
		expect(hako.y).toBe(-4)
		-- 端に縮めた節目の文（20px）と、文字の大きさを渡さない知らせの並びの枠の箱はそのまま
		expect(GekihaEnshutsu.suujiHakoOf({ x = 0, y = 0, width = 80, height = 24 }, "千人撃破", 20).height).toBe(
			24
		)
		expect(GekihaEnshutsu.suujiHakoOf({ x = 0, y = 4, width = 42, height = 28 }, "100").height).toBe(28)
		-- 撃破の表示の札は文字の大きさを渡す
		local source = testkit.readFile("src/client/GekihaHyoji.luau") :: string
		if not string.find(source, "GekihaEnshutsu.suujiHakoOf(fudaSuuji, moji.suuji, moji.suujiSize)", 1, true) then
			error("撃破の表示の札の数の箱に文字の大きさを渡していない")
		end
	end
)

test(
	"知らせの並びの倍率 0.857 で「20」「100」の数が箱から左右にはみ出していたのを、広げた箱では収める（Studio の値の見込み）",
	function()
		local shita = TouchLayout.hikeiNoticeScaleOf(0.1)
		local waku = { width = 320, height = SHIRASE_HEIGHT, obi = SHIRASE_OBI }
		-- 見込みが 10/22 の Studio の値に合う
		expect(suujiHabaOf("20", 28)).toBe(30)
		expect(suujiHabaOf("20", 28 * shita)).toBe(26)
		expect(suujiHabaOf("100", 28)).toBe(42)
		expect(suujiHabaOf("100", 28 * shita)).toBe(37)
		expect(suujiHabaOf("10", 24)).toBe(24)
		expect(suujiHabaOf("10", 24 * shita)).toBe(20)
		expect(hakoGaSemai(24, shita, 20)).toBe(false)
		-- 639fcea の足す幅（1.5 × 字数 + 1）は端数が Size で落ち、10/22 の Studio で「3」は 11 + 2.5 が 13、「100」は 42 + 5.5 が 47
		-- だった。今の箱は 14・48
		expect(GekihaEnshutsu.suujiHakoOf({ x = 64, y = 0, width = 11, height = 20 }, "3").width).toBe(14)
		expect(GekihaEnshutsu.suujiHakoOf({ x = 64, y = 0, width = 42, height = 28 }, "100").width).toBe(48)
		for _, case in { { 20, "20", 28 }, { 100, "100", 28 } } do
			local renzoku, text, size = case[1], case[2], case[3]
			local fuda = { renzoku = renzoku, dankai = GekihaEnshutsu.dankaiOf(renzoku) }
			expect(GekihaEnshutsu.fudaMojiOf(fuda)).toEqual({
				midashi = "連続撃破",
				suuji = text,
				suujiSize = size,
				iro = "Kin",
			})
			local narabi = GekihaEnshutsu.shiraseNarabiOf(waku, fuda, suujiHabaOf(text, size), 40)
			local ji = suujiHabaOf(text, size * shita)
			-- 前は測った幅の箱（「20」は 25.7 に 26、「100」は 36 に 37）で字が箱より広い
			expect(narabi.suuji.width * shita < ji).toBe(true)
			-- 広げた箱は、箱の丸めを見込んでも字より広い。幅は整数で、Size に入れても端数は落ちない
			local hako = GekihaEnshutsu.suujiHakoOf(narabi.suuji, text)
			expect(hakoGaSemai(hako.width, shita, ji)).toBe(false)
			expect(hako.width).toBe(math.floor(hako.width))
			-- 数の真ん中（字の位置）は変えない
			expect(hako.x + hako.width / 2).toBe(narabi.suuji.x + narabi.suuji.width / 2)
		end
	end
)

-- 1字の送りが lo〜hi 倍（文字の大きさに対して）のどれかの字を、大きさ size で測り、倍率 s で縮めて描いたときに、測った幅を
-- 縮めた幅より広がる分の一番大きい値（画面のピクセル）。seisu なら縮めた大きさを整数に丸めて描く。広がる分は送りについて
-- 段々に変わるので、段の変わり目の間の真ん中と両端で調べれば一番大きい値が出る
local function hirogariOf(lo: number, hi: number, size: number, s: number, seisu: boolean): number
	local kaku = if seisu then marume(size * s) else size * s
	local ten = { lo, hi }
	for _, ookisa in { size, kaku } do
		for k = math.floor(lo * ookisa), math.ceil(hi * ookisa) do
			local a = (k + 0.5) / ookisa
			if a > lo and a < hi then
				table.insert(ten, a)
			end
		end
	end
	table.sort(ten)
	local function hirogari(a: number): number
		return marume(a * kaku) - s * marume(a * size)
	end
	local best = math.max(hirogari(lo), hirogari(hi))
	for i = 1, #ten - 1 do
		best = math.max(best, hirogari((ten[i] + ten[i + 1]) / 2))
	end
	return best
end

test(
	"連続撃破の数の箱は、1〜4桁と段階ごとの大きさと端に縮めた節目の文で、並びと札の倍率で縮めて描いた字が丸めで広がっても収まる",
	function()
		local shita = TouchLayout.hikeiNoticeScaleOf(0.1)
		expect(math.abs(shita - 12 / 14) < 1e-9).toBe(true)
		-- 倍率。読める下限から 1 までを細かく刻んだものと、知らせの並びの枠を使う画面の並びの倍率と、撃破の右に札を置く
		-- タッチの画面の札の倍率（どれも読める下限から 1 まで）。PC の札は縮めない（倍率 1）
		local scales: { number } = {}
		for i = 0, 1000 do
			table.insert(scales, shita + (1 - shita) * i / 1000)
		end
		for _, layout in shiraseLayouts() do
			table.insert(scales, layout.hikeiNoticeScale)
		end
		local fudaCount = 0
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width >= height then
					local layout = TouchLayout.compute(width, height)
					local basho = GekihaEnshutsu.touchBashoOf(layout)
					if basho.renzoku then
						fudaCount += 1
						table.insert(scales, basho.renzokuScale * layout.scale)
					end
				end
			end
		end
		expect(fudaCount > 0).toBe(true)
		for _, s in scales do
			expect(s > shita - 1e-9 and s < 1 + 1e-9).toBe(true)
		end
		expect(GekihaEnshutsu.pcBashoOf(1920, 1080, 3, 0).renzokuScale).toBe(1)
		-- 出す文。連続撃破の数は 1〜4 桁をどの段階の大きさでも、端に縮めた節目の文は 100〜99900 の節目の文の字の組み合わせ
		-- （数字の数と、ほかの字の数）。数字の送りは 0.4〜0.7 倍（Studio の「0」「2」は約 0.54、「1」は約 0.44）、ほかの字
		-- （「撃破」「千」など）は 0.6〜0.85 倍とみる
		type Mon = { suuji: number, hoka: number, size: number, text: string }
		local mons: { Mon } = {}
		for _, size in GekihaEnshutsu.RENZOKU_SUUJI_SIZES do
			for keta = 1, 4 do
				table.insert(mons, { suuji = keta, hoka = 0, size = size, text = string.rep("8", keta) })
			end
		end
		local mita: { [string]: boolean } = {}
		for value = 100, 99900, 100 do
			local text = GekihaEnshutsu.fushimeText(value, GekihaEnshutsu.kakuOf(value))
			local suuji, hoka = 0, 0
			for _, code in utf8.codes(text) do
				if code >= 48 and code <= 57 then
					suuji += 1
				else
					hoka += 1
				end
			end
			local key = `{suuji},{hoka}`
			if not mita[key] then
				mita[key] = true
				table.insert(
					mons,
					{ suuji = suuji, hoka = hoka, size = GekihaEnshutsu.RENZOKU_FUSHIME_SIZE, text = text }
				)
			end
		end
		expect(mita["3,2"] and mita["0,4"] and mita["0,7"]).toBe(true)
		-- 大きさと倍率ごとの、数字1字とほかの字1字の広がる分の一番大きい値
		local memo: { [string]: { number } } = {}
		local function hirogariMemo(size: number, index: number, seisu: boolean): { number }
			local key = `{size}:{index}:{seisu}`
			local found = memo[key]
			if not found then
				local s = scales[index]
				found = { hirogariOf(0.4, 0.7, size, s, seisu), hirogariOf(0.6, 0.85, size, s, seisu) }
				memo[key] = found
			end
			return found
		end
		-- 足す幅を yoyuOf（文 → 足す幅）にしたとき、どの文と倍率でも残る、箱を縮めた幅と字の幅の差の一番小さい値（負なら箱が
		-- 字より狭い）と、その文と倍率。測った幅（TextService の幅）は整数で、部品の Size の Offset も整数なので、足す幅の端数は落ちる
		local function amariOf(yoyuOf: (string) -> number): (number, string)
			local amari, doko = math.huge, ""
			for _, mon in mons do
				local yoyu = math.floor(yoyuOf(mon.text))
				for index, s in scales do
					for _, seisu in { false, true } do
						local h = hirogariMemo(mon.size, index, seisu)
						-- 箱（測った幅 + 足す幅）を縮めた幅と字の幅の差は、測った幅によらず、足す幅を縮めた幅と字ごとの広がりの差
						local a = yoyu * s - 0.5 - (mon.suuji * h[1] + mon.hoka * h[2])
						if a < amari then
							amari = a
							doko = `{mon.text}（{mon.size}px）・倍率 {s}・{if seisu
								then "整数の大きさ"
								else "縮めた大きさ"}`
						end
					end
				end
			end
			return amari, doko
		end
		local hako = { x = 0, y = 0, width = 0, height = 20 }
		local amari, doko = amariOf(function(text)
			return GekihaEnshutsu.suujiHakoOf(hako, text).width
		end)
		if amari < 0.3 then
			error(`数の箱の余りが小さい（{amari}）: {doko}`)
		end
		-- 639fcea の足す幅（1.5 × 字数 + 1 の端数を落とす）は、1字で見込みの一番悪い場合とほぼ同じ幅で余りが無い
		local mae = amariOf(function(text)
			return 1.5 * (utf8.len(text) :: number) + 1
		end)
		expect(mae >= 0 and mae < 0.05).toBe(true)
		-- 1字ごとの幅を減らすか、箱の端の丸めの分を省くと狭くなる（どれも 0.857〜0.875 付近）
		for _, hikui in { { 1.25, 1 }, { 1.5, 0 } } do
			local yoyuOf = function(text: string): number
				return math.ceil(hikui[1] * (utf8.len(text) :: number) + hikui[2])
			end
			expect((amariOf(yoyuOf)) < 0).toBe(true)
		end
	end
)

test(
	"狭い画面の知らせの並びの枠の、段階が上がったときの払い・朱の斬線・金の飛沫は、枠の中に収める",
	function()
		local dot = GekihaEnshutsu.SHIRASE_SHIBUKI_SIZE * math.sqrt(2) / 2
		for _, layout in shiraseLayouts() do
			local waku = { width = layout.hikeiNoticeWidth, height = SHIRASE_HEIGHT, obi = SHIRASE_OBI }
			for _, count in { 3, 12, 47, 120, 9999 } do
				local fuda = { renzoku = count, dankai = GekihaEnshutsu.dankaiOf(count) }
				local kazari = GekihaEnshutsu.shiraseKazariOf(waku, shiraseNarabiOf(waku, fuda))
				-- 払いは左の帯の右から枠の右端まで、上下を少しあける
				local harai = kazari.harai
				expect(harai.x).toBe(SHIRASE_OBI)
				expect(harai.x + harai.width).toBe(waku.width)
				expect(harai.y > 0 and harai.y + harai.height < SHIRASE_HEIGHT).toBe(true)
				-- 狭い画面のどの枠でも、斬線と飛沫は枠に収まって出せる
				local shu = kazari.shu
				local origin = kazari.shibuki
				if not (shu and origin) then
					error(`{waku.width} 幅の枠で {count} の斬線か飛沫が出せない`)
				end
				expect(#kazari.shibukiSaki).toBe(#GekihaEnshutsu.SHIRASE_SHIBUKI_MUKI)
				for _, ten in { origin, table.unpack(kazari.shibukiSaki) } do
					expect(ten.x - dot >= SHIRASE_OBI and ten.x + dot <= waku.width).toBe(true)
					expect(ten.y - dot >= 0 and ten.y + dot <= SHIRASE_HEIGHT).toBe(true)
				end
			end
		end
		-- 斬線と飛沫が収まらない枠（狭すぎる枠）では出さない。払いは出す
		local waku = { width = 90, height = SHIRASE_HEIGHT, obi = SHIRASE_OBI }
		local kazari = GekihaEnshutsu.shiraseKazariOf(waku, shiraseNarabiOf(waku, { renzoku = 9999, dankai = 3 }))
		expect(kazari.shibuki).toBe(nil)
		expect(#kazari.shibukiSaki).toBe(0)
		expect(kazari.harai.width).toBe(90 - SHIRASE_OBI)
		-- 札の飾りと同じ長さ・太さ・傾き・秒数
		expect({
			GekihaEnshutsu.RENZOKU_SHU_LENGTH,
			GekihaEnshutsu.RENZOKU_SHU_THICKNESS,
			GekihaEnshutsu.RENZOKU_SHU_ANGLE,
			GekihaEnshutsu.RENZOKU_HARAI_TIME,
			GekihaEnshutsu.RENZOKU_SHU_TIME,
		}).toEqual({ 56, 3, -18, 0.12, 0.3 })
	end
)

test(
	"知らせの並びの枠は HikeiNoticeController の枠の大きさで並べ、見出しと数を分けた部品で出す",
	function()
		local source = testkit.readFile("src/client/Controllers/HikeiNoticeController.luau") :: string
		expect(source ~= nil).toBe(true)
		for _, line in
			{
				`\nlocal HEIGHT = {SHIRASE_HEIGHT}\n`,
				`\nlocal STRIPE = {SHIRASE_OBI}\n`,
				"\nlocal SEN_BOTTOM = 5\n",
				"GekihaEnshutsu.shiraseNarabiOf(",
				"GekihaEnshutsu.shiraseKazariOf(",
				'Name = "Midashi"',
				'Name = "Suuji"',
			}
		do
			if not string.find(source, line, 1, true) then
				error(`HikeiNoticeController.luau に「{line}」が無い`)
			end
		end
		-- 前の、文全体を 1.18 倍にする RichText の1行は残さない
		for _, word in { "GEKIHA_POP", "gekihaRichOf" } do
			if string.find(source, word, 1, true) then
				error(`HikeiNoticeController.luau に「{word}」が残る`)
			end
		end
	end
)

test(
	"スマホの小さい画面では、出さない詳細の2段を大見出し（PC）と札（タッチの配置）の避ける部品に入れない（#119 の PM判断 2026-10-24 13:41）",
	function()
		-- PC の配置（スマホにゲームパッドをつないだとき）。詳細の範囲だけが抜ける
		local shosai = TouchLayout.pcButaiShosaiOf(1280, 720, 3)
		if not shosai then
			error("1280x720 で詳細を置けない")
		end
		local function hasShosai(list: { GekihaEnshutsu.Rect }): boolean
			for _, r in list do
				if r.x == shosai.x and r.y == shosai.y and r.width == shosai.width and r.height == shosai.height then
					return true
				end
			end
			return false
		end
		local normal = GekihaEnshutsu.pcObstaclesOf(1280, 720, 3, 0)
		local sumaho = GekihaEnshutsu.pcObstaclesOf(1280, 720, 3, 0, true)
		expect(hasShosai(normal)).toBe(true)
		expect(hasShosai(sumaho)).toBe(false)
		expect(#normal - #sumaho).toBe(1)
		-- 窓口の SetSumaho の on でスマホの小さい画面とみなした 1280x720（短い辺で決める #119 の PM判断 2026-10-24 15:45 の
		-- 基準では、この大きさの端末はスマホにしない）で秘計を持ち込んでいると、詳細の通常の2段を避けて 0.7 倍に縮めていた
		-- 大見出し（画面に使わない前の置き場所）を、縮めずに右下の一群の上に置ける。連続撃破の札はどちらも撃破の直上の帯
		for _, count in { 1, 3 } do
			local beforeBasho = GekihaEnshutsu.pcBashoOf(1280, 620, count, 0)
			local before = beforeBasho.fushime
			local after = GekihaEnshutsu.pcBashoOf(1280, 620, count, 0, true)
			if not before or not after.fushime then
				error(`枚{count}: 置けない`)
			end
			expect(before.width < GekihaEnshutsu.FUSHIME_WIDTH).toBe(true)
			expect(after.fushimeScale).toBe(1)
			expect(after.fushime.x + after.fushime.width).toBe(1280 - 24)
			local r1, r2 = beforeBasho.renzoku, after.renzoku
			expect(r2 and { r2.x, r2.y, r2.width, r2.height }).toEqual(r1 and { r1.x, r1.y, r1.width, r1.height })
		end
		-- タッチの配置。760x420 は、詳細の2段を出す画面では札の避ける部品に詳細が入り、出さない画面では
		-- 入らない（札はどちらも戦況の帯に掛かるので知らせの並びの枠。前の大見出しの置き場所は #182 の PM判断 2026-10-28 朝から
		-- 求めない）。前は iPhone 15 Pro Max（814x351）で確かめた。通常攻撃の上のガードが詳細の場所を使うので、スマホの判断を
		-- 渡さなくても 814x351 は詳細を置かない（#144 の PM判断 2026-11-12）
		local normalLayout = TouchLayout.compute(760, 420)
		local sumahoLayout = TouchLayout.compute(760, 420, nil, true)
		local touchShosai = normalLayout.butaiShosai
		if not touchShosai then
			error("760x420 で詳細を置けない")
		end
		expect(sumahoLayout.butaiShosai).toBe(nil)
		local function hasTouchShosai(list: { GekihaEnshutsu.Rect }): boolean
			for _, r in list do
				if
					r.x == touchShosai.x
					and r.y == touchShosai.y
					and r.width == touchShosai.width
					and r.height == touchShosai.height
				then
					return true
				end
			end
			return false
		end
		expect(hasTouchShosai(GekihaEnshutsu.touchObstaclesOf(normalLayout, 0))).toBe(true)
		expect(hasTouchShosai(GekihaEnshutsu.touchObstaclesOf(sumahoLayout, 0))).toBe(false)
		for _, layout in { normalLayout, sumahoLayout } do
			local basho = GekihaEnshutsu.touchBashoOf(layout, 0)
			expect(basho.fushime).toBe(nil)
			expect(basho.renzoku).toBe(nil)
		end
	end
)

test(
	"スマホの小さい画面では連続撃破の札を出さない（札にも知らせの並びの枠にも）。節目の文とタブレット・PC は今までどおり",
	function()
		local renzoku: { GekihaEnshutsu.Fuda } = {}
		for _, count in { 3, 9, 10, 20, 57 } do
			table.insert(renzoku, { renzoku = count, dankai = GekihaEnshutsu.dankaiOf(count), made = 12 })
		end
		local fushime: GekihaEnshutsu.Fuda = { fushime = GekihaEnshutsu.fushimeText(100, 1), dankai = 3 }

		-- スマホの横画面（タッチの端末で短い辺が SumahoShortSide 未満）。置き場所が札でも知らせの並びの枠でも出さない
		for _, size in { { 667, 375 }, { 844, 390 }, { 932, 430 }, { 560, 240 } } do
			local sumaho = SmallScreen.isSumaho(size[1], size[2], true)
			expect(sumaho).toBe(true)
			local touch = GekihaEnshutsu.touchBashoOf(TouchLayout.compute(size[1], size[2], nil, sumaho), 0)
			-- スマホにゲームパッドをつないだとき（タッチの配置でなく PC の配置。札の場所がある）
			local pad = GekihaEnshutsu.pcBashoOf(size[1], size[2], 0, 0, sumaho)
			expect(GekihaEnshutsu.fudaOkibaOf(pad)).toBe("Fuda")
			for _, basho in { touch, pad } do
				local okiba = GekihaEnshutsu.fudaOkibaOf(basho)
				expect(okiba == "Fuda" or okiba == "Shirase").toBe(true)
				for _, fuda in renzoku do
					expect(GekihaEnshutsu.fudaDasuOf(fuda, sumaho)).toBe(false)
				end
				-- 端に縮めた節目の文は、同じ札・同じ枠に今までどおり出す
				expect(GekihaEnshutsu.fudaDasuOf(fushime, sumaho)).toBe(true)
			end
		end
		-- 窓口の SetSumaho On（PC の窓でも）は出さず、Off（スマホの大きさでも）は出す
		expect(GekihaEnshutsu.fudaDasuOf(renzoku[1], SmallScreen.isSumaho(1920, 1080, false, "On"))).toBe(false)
		expect(GekihaEnshutsu.fudaDasuOf(renzoku[1], SmallScreen.isSumaho(844, 390, true, "Off"))).toBe(true)

		-- タブレット（タッチの端末で短い辺が SumahoShortSide 以上）と PC（タッチの端末でない。狭い窓も）は今までどおり
		local hoka = {
			{ 1024, 768, true },
			{ 1180, 820, true },
			{ 1366, 1024, true },
			{ 1920, 1080, false },
			{ 1280, 720, false },
			{ 800, 400, false },
		}
		for _, case in hoka do
			local sumaho = SmallScreen.isSumaho(case[1], case[2], case[3])
			expect(sumaho).toBe(false)
			for _, fuda in renzoku do
				expect(GekihaEnshutsu.fudaDasuOf(fuda, sumaho)).toBe(true)
			end
			expect(GekihaEnshutsu.fudaDasuOf(fushime, sumaho)).toBe(true)
		end

		-- 出さないのは札だけ。連続撃破の数え方・段階・節目は、スマホかを読まずに同じ結果になる
		local state = activeAt(98)
		local flush = addAt(state, 101, 1)
		assert(flush, "窓を閉じた飾り")
		expect(flush.renzoku.count).toBe(3)
		expect(flush.renzoku.dankai).toBe(1)
		expect(flush.renzoku.agatta).toBe(true)
		local fushimeFlush = flush.fushime
		assert(fushimeFlush, "100 の節目")
		expect(fushimeFlush.value).toBe(100)
		expect(GekihaEnshutsu.fudaDasuOf({ fushime = fushimeFlush.text, dankai = flush.renzoku.dankai }, true)).toBe(
			true
		)
	end
)
