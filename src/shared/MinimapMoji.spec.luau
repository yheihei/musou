--!strict
local Config = require("./Config")
local MinimapMoji = require("./MinimapMoji")
local TouchLayout = require("./TouchLayout")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local MIN_TEXT = Config.SmallScreen.MinTextSize
-- 地図の一辺（Ui.Minimap.Size 200 から余白 6 を両側に引く）と、札を出す武将の印の半径と丸の大きさ
local MAP_SIZE = 188
local HANKEI = 13
local JONIN_DOT = 14
-- 文字を絞る画面の例（幅、高さ）
local SEMAI = { { 844, 390 }, { 667, 375 }, { 667, 317 }, { 560, 285 }, { 560, 240 } }

local function scaleOf(width: number, height: number): number
	return TouchLayout.scaleOf(width, height)
end

test("PC の配置は倍率によらず今のまま", function()
	expect(MinimapMoji.shiboruOf(false, 1)).toBe(false)
	expect(MinimapMoji.shiboruOf(false, 0.4)).toBe(false)
	for _, size in { 10, 11, 14 } do
		expect(MinimapMoji.mojiSizeOf(size, false, 1)).toBe(size)
	end
	expect(MinimapMoji.memberScaleOf(false, 1)).toBe(1)
	expect(MinimapMoji.senHabaOf(2, false, 1)).toBe(2)
	expect(MinimapMoji.kyotenFuchiOf(false, true, false)).toBe("Futsu")
end)

test("タッチの配置で拠点の字が下限を下回る倍率から文字を絞る", function()
	for _, size in SEMAI do
		expect(MinimapMoji.shiboruOf(true, scaleOf(size[1], size[2]))).toBe(true)
	end
	-- 下限ちょうど（14 × 倍率 = 12）までは絞らない
	expect(MinimapMoji.shiboruOf(true, MIN_TEXT / MinimapMoji.KYOTEN_MOJI)).toBe(false)
	expect(MinimapMoji.shiboruOf(true, MIN_TEXT / MinimapMoji.KYOTEN_MOJI - 0.01)).toBe(true)
	-- タブレットの大きさ（1024×768・1180×820）は絞らない
	expect(MinimapMoji.shiboruOf(true, scaleOf(1024, 768))).toBe(false)
	expect(MinimapMoji.shiboruOf(true, scaleOf(1180, 820))).toBe(false)
end)

test(
	"絞らないタッチの配置では、どの字も今の位置のまま下限まで上げ、丸に収まる",
	function()
		for _, size in { { 1024, 768 }, { 1180, 820 } } do
			local scale = scaleOf(size[1], size[2])
			for _, base in { 10, 11, MinimapMoji.KYOTEN_MOJI } do
				local moji = MinimapMoji.mojiSizeOf(base, true, scale)
				expect(moji >= base).toBe(true)
				expect(moji * scale >= MIN_TEXT).toBe(true)
				expect(moji <= JONIN_DOT).toBe(true)
			end
		end
	end
)

test(
	"札の字は 667×317 と 560×240 を含む絞る画面で下限以上で、札は地図の中に入る",
	function()
		for _, size in SEMAI do
			local scale = scaleOf(size[1], size[2])
			local moji, hako = MinimapMoji.fudaOf(scale)
			expect(moji * scale >= MIN_TEXT).toBe(true)
			expect(moji < hako).toBe(true)
			-- 札を上限まで横に並べても地図の一辺に入る
			expect(hako * Config.Minimap.MojiFudaMax <= MAP_SIZE).toBe(true)
		end
		local moji667 = MinimapMoji.fudaOf(scaleOf(667, 317))
		local moji560 = MinimapMoji.fudaOf(scaleOf(560, 240))
		expect(moji667 * scaleOf(667, 317)).toBeNear(12.38, 0.01)
		expect(moji560 * scaleOf(560, 240)).toBeNear(12, 0.001)
	end
)

test("札を出す武将は注目が先で、あとは段の順", function()
	expect(MinimapMoji.junOf("B", { Mikatagun = "A", Tekigun = "B" })).toEqual({ "B", "A" })
	expect(MinimapMoji.junOf("A", { Mikatagun = "A", Tekigun = "B" })).toEqual({ "A", "B" })
	expect(MinimapMoji.junOf(nil, { Mikatagun = "A", Tekigun = "B" })).toEqual({ "A", "B" })
	expect(MinimapMoji.junOf("B", { Tekigun = "B" })).toEqual({ "B" })
	expect(MinimapMoji.junOf(nil, {})).toEqual({})
end)

test("拠点の字を隠しても、本陣・兵糧庫・孤立は形か縁で見分けられる", function()
	expect(MinimapMoji.kyotenMojiOf(true, true, false)).toBe("本")
	expect(MinimapMoji.kyotenMojiOf(false, true, false)).toBe("糧")
	expect(MinimapMoji.kyotenMojiOf(false, false, true)).toBe("孤")
	expect(MinimapMoji.kyotenMojiOf(false, false, false)).toBe("")
	expect(MinimapMoji.kyotenFuchiOf(true, false, true)).toBe("Honjin")
	expect(MinimapMoji.kyotenFuchiOf(true, true, true)).toBe("Honjin")
	expect(MinimapMoji.kyotenFuchiOf(false, true, true)).toBe("Hyoroko")
	expect(MinimapMoji.kyotenFuchiOf(false, false, true)).toBe("Futsu")
end)

test("仲間の印は、文字を絞る画面でだけ菱形にする（自分は丸のまま）", function()
	expect(MinimapMoji.memberKatachiOf(false, true)).toBe("Hishi")
	expect(MinimapMoji.memberKatachiOf(true, true)).toBe("Maru")
	expect(MinimapMoji.memberKatachiOf(false, false)).toBe("Maru")
	expect(MinimapMoji.memberKatachiOf(true, false)).toBe("Maru")
	-- 旗を下ろすと丸に戻る（拠点や兵站が読めなくなったときの戻し方）
	local mae = Config.Minimap.MemberHishi
	Config.Minimap.MemberHishi = false
	expect(MinimapMoji.memberKatachiOf(false, true)).toBe("Maru")
	Config.Minimap.MemberHishi = mae
end)

test("菱形は丸と同じ面積で、印を大きくしない", function()
	local dot = 8
	expect(MinimapMoji.memberHenOf("Maru", dot)).toBe(dot)
	local hen = MinimapMoji.memberHenOf("Hishi", dot)
	expect(hen < dot).toBe(true)
	-- 面積の差は 1% 未満
	expect(math.abs(hen * hen - math.pi * dot * dot / 4) / (math.pi * dot * dot / 4) < 0.01).toBe(true)
	-- 端までの長さは丸の半径、菱形は対角線の半分（丸の 1.3 倍未満）
	expect(MinimapMoji.memberHankeiOf("Maru", dot)).toBe(dot / 2)
	expect(MinimapMoji.memberHankeiOf("Hishi", dot)).toBeNear(hen * math.sqrt(2) / 2)
	expect(MinimapMoji.memberHankeiOf("Hishi", dot) < dot / 2 * 1.3).toBe(true)
end)

test("自分と仲間の印とつながりの線は、絞る画面で下限より小さくしない", function()
	for _, size in SEMAI do
		local scale = scaleOf(size[1], size[2])
		local bairitsu = MinimapMoji.memberScaleOf(true, scale)
		expect(bairitsu >= 1).toBe(true)
		expect(bairitsu * scale).toBeNear(Config.Minimap.MemberMinScale)
		expect(MinimapMoji.senHabaOf(2, true, scale) * scale >= Config.Minimap.SenMinHaba).toBe(true)
	end
	-- 下限より大きく出る倍率では大きくしない
	expect(MinimapMoji.memberScaleOf(true, 0.85)).toBe(1)
	expect(MinimapMoji.senHabaOf(2, true, 0.85)).toBe(2)
end)

-- 札どうしが重なっていないか、どれも地図の中か
local function expectHaichi(fudaList: { MinimapMoji.Fuda }, scale: number)
	local _, hako = MinimapMoji.fudaOf(scale)
	for index, fuda in fudaList do
		expect(fuda.x - hako / 2 >= -1e-6).toBe(true)
		expect(fuda.y - hako / 2 >= -1e-6).toBe(true)
		expect(fuda.x + hako / 2 <= MAP_SIZE + 1e-6).toBe(true)
		expect(fuda.y + hako / 2 <= MAP_SIZE + 1e-6).toBe(true)
		for other = index + 1, #fudaList do
			local dx = math.abs(fuda.x - fudaList[other].x)
			local dy = math.abs(fuda.y - fudaList[other].y)
			expect(dx >= hako - 1e-6 or dy >= hako - 1e-6).toBe(true)
		end
	end
end

-- 札が四角 (x, y, size) を隠していないか
local function kakusanai(fuda: MinimapMoji.Fuda, scale: number, x: number, y: number, size: number): boolean
	local _, hako = MinimapMoji.fudaOf(scale)
	local reach = (hako + size) / 2
	return math.abs(fuda.x - x) >= reach - 1e-6 or math.abs(fuda.y - y) >= reach - 1e-6
end

test("札は上限まで、字の無い候補を飛ばして順に置く", function()
	local scale = scaleOf(667, 317)
	local fudaList = MinimapMoji.haichiOf({
		{ id = "Nashi", moji = "", x = 20, y = 20, hankei = 0 },
		{ id = "A", moji = "一", x = 60, y = 60, hankei = HANKEI },
		{ id = "B", moji = "二", x = 120, y = 60, hankei = HANKEI },
		{ id = "C", moji = "本", x = 60, y = 130, hankei = 0 },
		{ id = "D", moji = "糧", x = 130, y = 130, hankei = 0 },
	}, {}, MAP_SIZE, scale)
	expect(#fudaList).toBe(Config.Minimap.MojiFudaMax)
	expect(fudaList[1].id).toBe("A")
	expect(fudaList[2].id).toBe("B")
	expect(fudaList[3].id).toBe("C")
	expect(fudaList[1].moji).toBe("一")
	expectHaichi(fudaList, scale)
end)

test("札は武将の丸の外に置き、拠点は空いていれば真ん中に置く", function()
	local scale = scaleOf(667, 317)
	local _, hako = MinimapMoji.fudaOf(scale)
	local fudaList = MinimapMoji.haichiOf({
		{ id = "A", moji = "一", x = 90, y = 90, hankei = HANKEI },
		{ id = "Kyoten", moji = "本", x = 40, y = 150, hankei = 0 },
	}, { { x = 90, y = 90, size = JONIN_DOT } }, MAP_SIZE, scale)
	expect(fudaList[1].x).toBe(90)
	expect(fudaList[1].y).toBe(90 - HANKEI - hako / 2)
	expect(fudaList[2].x).toBe(40)
	expect(fudaList[2].y).toBe(150)
	expect(fudaList[2].muki).toBe(0)
end)

test(
	"混雑していても、地図のどこでも札は切れず、札どうしも自分も丸も隠さない",
	function()
		for _, size in SEMAI do
			local scale = scaleOf(size[1], size[2])
			for _, at in
				{
					{ 94, 94 },
					{ 0, 0 },
					{ MAP_SIZE, 0 },
					{ 0, MAP_SIZE },
					{ MAP_SIZE, MAP_SIZE },
					{ 94, 0 },
					{ 0, 94 },
					{ MAP_SIZE, 94 },
					{ -30, 220 },
				}
			do
				local x, y = at[1], at[2]
				-- 交戦中の両軍の武将がほぼ同じ所にいて、その中の拠点に自分と仲間もいる
				local jibunX, jibunY = math.clamp(x + 3, 0, MAP_SIZE), math.clamp(y + 2, 0, MAP_SIZE)
				local nakamaX, nakamaY = math.clamp(x - 4, 0, MAP_SIZE), math.clamp(y + 5, 0, MAP_SIZE)
				local yokeList = {
					{ x = x, y = y, size = JONIN_DOT },
					{ x = x + 2, y = y - 2, size = JONIN_DOT },
					{ x = jibunX, y = jibunY, size = 18 },
					{ x = nakamaX, y = nakamaY, size = 14 },
				}
				local fudaList = MinimapMoji.haichiOf({
					{ id = "Teki", moji = "一", x = x, y = y, hankei = HANKEI },
					{ id = "Mikata", moji = "二", x = x + 2, y = y - 2, hankei = HANKEI },
					{ id = "Kyoten", moji = "糧", x = x, y = y, hankei = 0 },
				}, yokeList, MAP_SIZE, scale)
				expect(#fudaList).toBe(3)
				expectHaichi(fudaList, scale)
				for _, fuda in fudaList do
					expect(kakusanai(fuda, scale, jibunX, jibunY, 18)).toBe(true)
					expect(kakusanai(fuda, scale, nakamaX, nakamaY, 14)).toBe(true)
				end
			end
		end
	end
)

test("前の向きが空いている間は動かさず、塞がったら置き直す", function()
	local scale = scaleOf(667, 317)
	local koho = { id = "A", moji = "一", x = 90, y = 90, hankei = HANKEI }
	-- 上を塞ぐと、まず下に置く
	local _, hako = MinimapMoji.fudaOf(scale)
	local ue = { x = 90, y = 90 - HANKEI - hako / 2, size = 6 }
	local first = MinimapMoji.haichiOf({ koho }, { ue }, MAP_SIZE, scale)[1]
	expect(first.y > 90).toBe(true)
	-- 上が空いても、前の向きの下のまま
	local keep = MinimapMoji.haichiOf({ koho }, {}, MAP_SIZE, scale, { A = first.muki })[1]
	expect(keep.muki).toBe(first.muki)
	expect(keep.y).toBe(first.y)
	-- 前の向きの下が塞がったら置き直す
	local shita = { x = 90, y = first.y, size = 6 }
	local moved = MinimapMoji.haichiOf({ koho }, { shita }, MAP_SIZE, scale, { A = first.muki })[1]
	expect(moved.muki == first.muki).toBe(false)
	-- 札を出す丸の外の候補には、真ん中の向きを引き継がない
	local center = MinimapMoji.haichiOf({ koho }, {}, MAP_SIZE, scale, { A = 0 })[1]
	expect(center.muki).toBe(1)
	-- 引数の表は書き換えない
	local mae = { A = first.muki }
	MinimapMoji.haichiOf({ koho }, {}, MAP_SIZE, scale, mae)
	expect(mae.A).toBe(first.muki)
end)

test("拠点の字の大きさは Ui.TextSize.Small と同じ", function()
	local ui = testkit.readFile("src/client/Ui.luau") :: string
	expect(string.find(ui, `Small = {MinimapMoji.KYOTEN_MOJI},`, 1, true) ~= nil).toBe(true)
end)

test("今の言語が en なら、拠点の字は英語の頭文字で出る（#392）", function()
	Moji.setGengo("en")
	local ok, err = pcall(function()
		expect(MinimapMoji.kyotenMojiOf(true, true, false)).toBe("M")
		expect(MinimapMoji.kyotenMojiOf(false, true, false)).toBe("G")
		expect(MinimapMoji.kyotenMojiOf(false, false, true)).toBe("I")
		expect(MinimapMoji.kyotenMojiOf(false, false, false)).toBe("")
	end)
	-- ほかの spec は既定の ja で走る
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(err, 0)
	end
end)
