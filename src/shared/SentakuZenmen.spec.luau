--!strict
local Config = require("./Config")
local SentakuZenmen = require("./SentakuZenmen")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("全画面の配置は Studio で有効、本番は確認が済むまで無効", function()
	expect(SentakuZenmen.hata(true)).toBe(Config.SentakuZenmen.YukouStudio)
	expect(SentakuZenmen.hata(false)).toBe(Config.SentakuZenmen.Yukou)
	expect(Config.SentakuZenmen.YukouStudio).toBe(true)
	expect(Config.SentakuZenmen.Yukou).toBe(false)
end)

test(
	"1366×768 の窓（安全な範囲 1366×710）は 3 列を等倍、1920×1080 は同じ配置を拡大する",
	function()
		local a = SentakuZenmen.haichiOf(1366, 710, false)
		expect(a.kata).toBe("Pc")
		expect(a.scale).toBe(1)
		expect(a.width).toBe(1366)
		expect(a.height).toBe(710)
		local b = SentakuZenmen.haichiOf(1920, 1022, false)
		expect(b.kata).toBe("Pc")
		expect(math.abs(b.scale - 1920 / 1366) < 1e-9).toBe(true)
	end
)

test("3 列の配置は、基準の大きさに倍率をかけて画面に収まる", function()
	for _, size in { { 1366, 710 }, { 1920, 1022 }, { 2560, 1382 }, { 1600, 842 }, { 1280, 962 }, { 1179, 761 } } do
		local h = SentakuZenmen.haichiOf(size[1], size[2], false)
		expect(h.width * h.scale <= size[1] + 1e-6).toBe(true)
		expect(h.height * h.scale <= size[2] + 1e-6).toBe(true)
	end
end)

test(
	"キーボードの小さい窓は、文字が下限を割らない間だけ 3 列で、割るならタブの配置にする",
	function()
		-- 1179×819 の窓（安全な範囲 1179×761）は 0.863 倍で文字 12.08
		local a = SentakuZenmen.haichiOf(1179, 761, false)
		expect(a.kata).toBe("Pc")
		expect(a.scale * SentakuZenmen.KIJUN_MOJI >= Config.SentakuZenmen.SaishoMoji).toBe(true)
		-- 1100×600 は 0.805 倍で文字 11.3 になるので、タブの配置を拡大する
		local b = SentakuZenmen.haichiOf(1100, 600, false)
		expect(b.kata).toBe("Tab")
		expect(b.scale * SentakuZenmen.KIJUN_MOJI >= SentakuZenmen.KIJUN_MOJI).toBe(true)
		-- 境目
		local kagen = SentakuZenmen.pcKagen(false)
		expect(SentakuZenmen.haichiOf(1366 * kagen, 710 * kagen, false).kata).toBe("Pc")
		expect(SentakuZenmen.haichiOf(1366 * kagen - 2, 710 * kagen, false).kata).toBe("Tab")
	end
)

test(
	"タッチは、押せる部品が 44 を割らない画面だけ 3 列にする。スマホ横とタブレットはタブの配置",
	function()
		expect(SentakuZenmen.pcKagen(true)).toBe(1)
		expect(SentakuZenmen.haichiOf(1366, 710, true).kata).toBe("Pc")
		local sumaho = SentakuZenmen.haichiOf(740, 360, true)
		expect(sumaho.kata).toBe("Tab")
		expect(sumaho.scale).toBe(1)
		expect(sumaho.width).toBe(740)
		expect(sumaho.height).toBe(360)
		-- タブレット（1024×768 の安全な範囲 1024×710）は 3 列だと 0.75 倍になるので、タブの配置を拡大する
		local tablet = SentakuZenmen.haichiOf(1024, 710, true)
		expect(tablet.kata).toBe("Tab")
		expect(tablet.scale * SentakuZenmen.KIJUN_OSU >= Config.SentakuZenmen.SaishoOsu).toBe(true)
		-- 同じ大きさでもキーボードなら 3 列のまま縮めない（文字が下限を割る）のでタブ
		expect(SentakuZenmen.haichiOf(1024, 710, false).kata).toBe("Tab")
	end
)

test(
	"タブの配置は、基準の大きさに倍率をかけて画面に収まる。大きさが 0 でも倍率は正",
	function()
		for _, size in { { 740, 360 }, { 667, 317 }, { 844, 332 }, { 1024, 710 }, { 568, 262 } } do
			local h = SentakuZenmen.haichiOf(size[1], size[2], true)
			expect(h.kata).toBe("Tab")
			expect(h.width * h.scale <= size[1] + 1e-6).toBe(true)
			expect(h.height * h.scale <= size[2] + 1e-6).toBe(true)
		end
		expect(SentakuZenmen.haichiOf(0, 0, true).scale > 0).toBe(true)
	end
)

test(
	"ステージの札は、3 列の配置では 1〜2 本を大きく、3〜6 本を 2 列の格子に収め、7 本以上は縦に送る",
	function()
		local function of(kazu: number): string
			local n = SentakuZenmen.narabiOf(kazu, "Pc")
			return `{n.katachi} {n.cols}x{n.rows}`
		end
		expect(of(0)).toBe("Ichi 1x1")
		expect(of(1)).toBe("Ichi 1x1")
		expect(of(2)).toBe("Narabu 1x2")
		expect(of(3)).toBe("Narabu 2x2")
		expect(of(4)).toBe("Narabu 2x2")
		expect(of(5)).toBe("Narabu 2x3")
		expect(of(6)).toBe("Narabu 2x3")
		expect(of(7)).toBe("OkuriTate 2x4")
		expect(of(12)).toBe("OkuriTate 2x6")
	end
)

test("ステージの札は、タブの配置では 2 本まで並べ、3 本以上は横に送る", function()
	local function of(kazu: number): string
		local n = SentakuZenmen.narabiOf(kazu, "Tab")
		return `{n.katachi} {n.cols}x{n.rows}`
	end
	expect(of(1)).toBe("Ichi 1x1")
	expect(of(2)).toBe("Narabu 2x1")
	expect(of(3)).toBe("OkuriYoko 3x1")
	expect(of(8)).toBe("OkuriYoko 8x1")
end)
