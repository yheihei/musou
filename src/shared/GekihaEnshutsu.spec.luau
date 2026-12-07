--!strict
local Config = require("./Config")
local GekihaEnshutsu = require("./GekihaEnshutsu")
local HudKankaku = require("./HudKankaku")
local Kanki = require("./Kanki")
local Sounds = require("./Sounds")
local TouchLayout = require("./TouchLayout")
local Moji = require("./Moji")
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
		expect(flush.kasan).toEqual({
			count = 1,
			value = 1,
			matome = false,
			punch = p.Punch,
			landing = p.LandingMin,
			zansen = 1,
			zanzo = false,
		})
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
		-- 1 回の加算が MatomeFull 体以上なので、斬線は 3 本で数字の残像を添える
		expect(flush.kasan.zansen).toBe(3)
		expect(flush.kasan.zanzo).toBe(true)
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

test("止めたら、まとめている途中の加算を捨てる", function()
	local state = activeAt(95)
	GekihaEnshutsu.observe(state, 120, 1)
	-- 窓を閉じる前に決着してリザルトへ移った
	GekihaEnshutsu.setActive(state, false, 120)
	expect(GekihaEnshutsu.flush(state)).toBe(nil)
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
	"斬線の本数と数字の残像は 1 回の加算の体数だけで決め、1〜2 体は 1 本、OtoMatome 体から 2 本、MatomeFull 体から 3 本と残像（#354）",
	function()
		local function zansenOf(count: number): { any }
			return { GekihaEnshutsu.zansenOf(count) }
		end
		expect(zansenOf(1)).toEqual({ 1, false })
		expect(zansenOf(2)).toEqual({ 1, false })
		expect(zansenOf(p.OtoMatome - 1)).toEqual({ 1, false })
		expect(zansenOf(p.OtoMatome)).toEqual({ 2, false })
		expect(zansenOf(p.MatomeFull - 1)).toEqual({ 2, false })
		expect(zansenOf(p.MatomeFull)).toEqual({ 3, true })
		expect(zansenOf(p.MatomeFull * 10)).toEqual({ 3, true })
		-- 今の仮の値では 3 体と 10 体が境
		expect(zansenOf(3)).toEqual({ 2, false })
		expect(zansenOf(9)).toEqual({ 2, false })
		expect(zansenOf(10)).toEqual({ 3, true })
		-- 渡した値で決まる（境の値は Config.luau の GekihaEnshutsu 節）
		local kari = table.clone(p)
		kari.OtoMatome = 5
		kari.MatomeFull = 6
		expect({ GekihaEnshutsu.zansenOf(4, kari) }).toEqual({ 1, false })
		expect({ GekihaEnshutsu.zansenOf(5, kari) }).toEqual({ 2, false })
		expect({ GekihaEnshutsu.zansenOf(6, kari) }).toEqual({ 3, true })
		-- 加算に同じ値が入る
		local kasan = GekihaEnshutsu.kasanOf(p.MatomeFull, 100)
		expect(kasan.zansen).toBe(3)
		expect(kasan.zanzo).toBe(true)
	end
)

test(
	"斬線の本数は続けて倒した数を持ち越さない。1 体ずつ何十体倒しても 1 本のままで、まとめて倒した窓だけ増える（#354）",
	function()
		local state = activeAt(0)
		local value = 0
		-- 1 体ずつ、窓を分けて 30 体（前の作りなら 3・10・20 体で段階が上がった）
		for index = 1, 30 do
			value += 1
			local flush = addAt(state, value, index * 0.5)
			if not flush then
				error("加算が出ない")
			end
			expect(flush.kasan.count).toBe(1)
			expect(flush.kasan.zansen).toBe(1)
			expect(flush.kasan.zanzo).toBe(false)
			-- 窓の飾りは加算と節目だけ
			expect((flush :: any).renzoku).toBe(nil)
		end
		-- 続けて 1 つの窓で 12 体
		GekihaEnshutsu.observe(state, value + 5, 20)
		GekihaEnshutsu.observe(state, value + 12, 20.01)
		local matomete = GekihaEnshutsu.flush(state)
		expect(matomete and matomete.kasan.zansen).toBe(3)
		expect(matomete and matomete.kasan.zanzo).toBe(true)
		-- 次の 1 体は 1 本へ戻る
		local tsugi = addAt(state, value + 13, 20.5)
		expect(tsugi and tsugi.kasan.zansen).toBe(1)
		expect(tsugi and tsugi.kasan.zanzo).toBe(false)
		-- 状態に、続けて倒した数を数える欄は無い
		expect((state :: any).renzoku).toBe(nil)
		-- 読んだ結果は窓を閉じる時刻だけ（途切れたかは返さない）
		expect({ GekihaEnshutsu.observe(state, value + 14, 30) }).toEqual({ 30 + p.Matome })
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
	"撃破の音は、節目・OtoMatome 体以上のまとまりの順に1つの場面を選び、続けて倒した数の段階の音は無い（#354）",
	function()
		local function flushOf(count: number, kaku: number?): GekihaEnshutsu.Flush
			return {
				kasan = GekihaEnshutsu.kasanOf(count, 100),
				fushime = if kaku then { value = 100, kaku = kaku, text = "", duration = 1 } else nil,
			}
		end
		local list, fushime = GekihaEnshutsu.otoOf(flushOf(1, nil))
		expect(#list).toBe(0)
		expect(fushime).toBe(false)
		list = GekihaEnshutsu.otoOf(flushOf(p.OtoMatome - 1, nil))
		expect(#list).toBe(0)
		list = GekihaEnshutsu.otoOf(flushOf(p.OtoMatome, nil))
		expect(list).toEqual({ p.Oto.Matome })
		-- 何体まとめても、まとまりの音 1 つ（段階の音は Config に無い）
		list = GekihaEnshutsu.otoOf(flushOf(p.MatomeFull * 3, nil))
		expect(list).toEqual({ p.Oto.Matome })
		expect((p.Oto :: any).Dankai).toBe(nil)
		for kaku = 1, 3 do
			list, fushime = GekihaEnshutsu.otoOf(flushOf(5, kaku))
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
		-- 越えた後の節目でない窓（加算のまとまり）には添えない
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
		-- 斬線の本数の境（1 本 → 2 本 → 3 本と残像）は、まとまりの音の体数と、まとまりが上限になる体数。順に大きい
		expect(p.OtoMatome >= 2 and p.MatomeFull > p.OtoMatome).toBe(true)
		-- 短命の飾りの作り置きは、加算の斬線 3 本と残像、節目の金の斬線 2 本と残像 2 つが同時に出ても足りる
		expect(p.SoshokuMax >= 3 + 1 + 2 + 2).toBe(true)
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

test(
	"今の言語が en なら、節目の文は数字で出る（最大の格も漢数字にしない。#392）",
	function()
		Moji.setGengo("en")
		local ok, err = pcall(function()
			expect(GekihaEnshutsu.fushimeText(100, 1)).toBe("100 KOs")
			expect(GekihaEnshutsu.fushimeText(1000, 3)).toBe("1000 KOs")
			expect(GekihaEnshutsu.fushimeText(12000, 3)).toBe("12000 KOs")
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)
