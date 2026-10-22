--!strict
local BattleStatus = require("./BattleStatus")
local ButaiJotai = require("./ButaiJotai")
local Characters = require("./Characters")
local Config = require("./Config")
local Haichi = require("./Haichi")
local HudKankaku = require("./HudKankaku")
local ShosaiWaku = require("./ShosaiWaku")
local SmallScreen = require("./SmallScreen")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Studio の TextService に近い見積もり。全角は文字の大きさの 0.72 倍（a4c216c の Studio の値で「連続撃破」は 14 ピクセルで 40）、
-- 半角は 0.55 倍、空白は 0.28 倍（10/20 の Studio で「味方軍 耐久 30/30 孤立」は 14 ピクセルで 114、この見積もりでは約 121）
local function chikai(text: string, size: number): number
	local em = 0
	for _, code in utf8.codes(text) do
		if code == 32 then
			em += 0.28
		elseif code < 128 then
			em += 0.55
		else
			em += 0.72
		end
	end
	return em * size
end

-- 全角を文字の大きさで数える、広めの見積もり（BattleStatus.textWidth）
local function hiroi(text: string, size: number): number
	return BattleStatus.textWidth(text, size)
end

local function rightOf(ran: ShosaiWaku.Ran): number
	return ran.x + ran.width
end

local function bottomOf(ran: ShosaiWaku.Ran): number
	return ran.y + ran.height
end

local function overlaps(a: ShosaiWaku.Ran, b: ShosaiWaku.Ran): boolean
	return a.x < rightOf(b) and b.x < rightOf(a) and a.y < bottomOf(b) and b.y < bottomOf(a)
end

-- 並べ方の欄の一覧（出すものだけ）
local function ransOf(kumi: ShosaiWaku.Kumi): { [string]: ShosaiWaku.Ran }
	local list: { [string]: ShosaiWaku.Ran } = { butai = kumi.butai, heiryoku = kumi.heiryoku, shiki = kumi.shiki }
	if kumi.fuda then
		list.fuda = kumi.fuda
	end
	if kumi.jotai then
		list.jotai = kumi.jotai
	end
	return list
end

-- 欄が枠の内側の余白の中にあり、互いに重ならないか。問題を文で返す（無ければ空）
local function problemsOf(kumi: ShosaiWaku.Kumi): { string }
	local problems = {}
	local rans = ransOf(kumi)
	for name, ran in rans do
		if
			ran.x < ShosaiWaku.YOKO
			or rightOf(ran) > ShosaiWaku.WIDTH - ShosaiWaku.YOKO
			or ran.y < ShosaiWaku.TATE
			or bottomOf(ran) > kumi.height - ShosaiWaku.TATE
		then
			table.insert(problems, `{name} が枠の内側からはみ出す`)
		end
		if ran.textSize > ran.height then
			table.insert(problems, `{name} の字 {ran.textSize} が行の高さ {ran.height} に入らない`)
		end
		if ran.textSize < ShosaiWaku.TEXT_MIN then
			table.insert(problems, `{name} の字 {ran.textSize} が下限より小さい`)
		end
		for other, ran2 in rans do
			if name < other and overlaps(ran, ran2) then
				table.insert(problems, `{name} と {other} が重なる`)
			end
		end
	end
	return problems
end

test(
	"詳細の枠は前と同じ 200×76 で、TouchLayout が置き場所を決める大きさと字の下限と同じ値",
	function()
		expect(ShosaiWaku.WIDTH).toBe(200)
		expect(ShosaiWaku.HEIGHT).toBe(76)
		expect(ShosaiWaku.HEIGHT_NO_JOTAI).toBe(ShosaiWaku.HEIGHT - ShosaiWaku.GYO.Jotai.height)
		expect(ShosaiWaku.YOKO).toBe(HudKankaku.SemaiWakuYoko)
		-- PC の窓の詳細の範囲は、この枠の大きさ（TouchLayout の SHOSAI_WIDTH・SHOSAI_HEIGHT）
		local pc = TouchLayout.pcButaiShosaiOf(1920, 1080, 0) :: TouchLayout.Rect
		expect(pc.width).toBe(ShosaiWaku.WIDTH)
		expect(pc.height).toBe(ShosaiWaku.HEIGHT)
		-- タッチの配置の倍率は、この字の下限が読める下限を下回らない倍率（TouchLayout の SHOSAI_TEXT_MIN）
		for _, scale in { 0.3, 0.5, 0.7, 0.9 } do
			expect(TouchLayout.butaiShosaiScaleOf(scale)).toBe(
				SmallScreen.withReadableFloor(scale, ShosaiWaku.TEXT_MIN)
			)
		end
		expect(ShosaiWaku.TEXT_MIN).toBe(14)
	end
)

test(
	"行の字は前の 14 より大きい段階から試し（名前・状態・士気は 18、兵力は 20、札は 16）、どの段階も下限 14 で終わり、行の高さに入る",
	function()
		local function check(name: string, sizes: { number }, top: number, height: number)
			expect(sizes[1]).toBe(top)
			expect(sizes[#sizes]).toBe(ShosaiWaku.TEXT_MIN)
			for index = 2, #sizes do
				if sizes[index] >= sizes[index - 1] then
					error(`{name} の段階が大きい順でない`)
				end
			end
			if sizes[1] > height then
				error(`{name} の字 {sizes[1]} が行の高さ {height} に入らない`)
			end
		end
		local gyo = ShosaiWaku.GYO
		check("名前", gyo.Butai.sizes, 18, gyo.Butai.height)
		check("状態", gyo.Jotai.sizes, 18, gyo.Jotai.height)
		check("兵力", gyo.Heiryoku.sizes, 20, gyo.Heiryoku.height)
		check("士気", ShosaiWaku.SHIKI_SIZES, 18, gyo.Heiryoku.height)
		check("札", ShosaiWaku.FUDA.sizes, 16, ShosaiWaku.FUDA.height)
		expect(ShosaiWaku.FUDA.height <= gyo.Butai.height).toBe(true)
	end
)

test(
	"字の大きさは、余裕を見込んで欄に入る一番大きい段階。どれも入らなければ下限で末尾を省く",
	function()
		local sizes = { 18, 16, 14 }
		local function measure(text: string, size: number): number
			return (utf8.len(text) :: number) * size
		end
		-- 4字は 18 で 72、余裕を見込んで 77.6
		expect({ ShosaiWaku.fitSize("あいうえ", 78, sizes, "Body", measure) }).toEqual({ 18, true })
		expect({ ShosaiWaku.fitSize("あいうえ", 77, sizes, "Body", measure) }).toEqual({ 16, true })
		expect({ ShosaiWaku.fitSize("あいうえ", 61, sizes, "Body", measure) }).toEqual({ 14, true })
		expect({ ShosaiWaku.fitSize("あいうえ", 60, sizes, "Body", measure) }).toEqual({ 14, false })
		expect(ShosaiWaku.fitsIn(100, 107)).toBe(true)
		expect(ShosaiWaku.fitsIn(100, 106.9)).toBe(false)
		expect(ShosaiWaku.boxOf(100)).toBe(107)
		-- 測る関数には太さを渡す
		local futosa = {}
		ShosaiWaku.kumiOf(
			{ name = "◆ 名前", fuda = "苦戦", jotai = "待機", heisu = "兵力 1", shiki = "士気 1" },
			function(text: string, size: number, kind: ShosaiWaku.Futosa): number
				futosa[text] = kind
				return size
			end
		)
		expect(futosa).toEqual({
			["◆ 名前"] = "Bold",
			["苦戦"] = "Bold",
			["待機"] = "Body",
			["兵力 1"] = "Bold",
			["士気 1"] = "Body",
		})
	end
)

-- input の上書きで値を外す印
local NASHI = {}

-- 確かめる詳細の文（ButaiJotai の書き方で作る）。通常の部隊（交戦・苦戦の札・守備で2行目なし）と、部隊を失った上忍
local function bamenOf(): { { name: string, shosai: ButaiJotai.Shosai } }
	local function input(over: { [string]: any }): ButaiJotai.ShosaiInput
		local base: { [string]: any } = {
			id = "Mikata1",
			name = "味方将3の部隊",
			jotai = "Taiki",
			junban = false,
			fukuhei = false,
			geigeki = false,
			heisu = 25,
			kusen = false,
			owari = false,
			shiki = 96,
			joninHealth = 30,
			gundan = { yobihei = 30, zanheiryoku = 55, jotai = "Kenzai", butai = "Mikata1" },
		}
		for key, value in over do
			base[key] = if value == NASHI then nil else value
		end
		return base :: any
	end
	return {
		{
			-- 本人添付の 15:47 の場面（「兵25→25・予備30」「上忍30/540低下」を出していた詳細）
			name = "通常の部隊の交戦",
			shosai = ButaiJotai.shosaiOf(input({ jotai = "Kosen", aite = "風魔の本陣の守備" })),
		},
		{
			name = "通常の部隊の苦戦の札",
			shosai = ButaiJotai.shosaiOf(input({ jotai = "Kosen", aite = "敵将1の部隊", kusen = true })),
		},
		{
			name = "拠点の守備の部隊（2行目なし）",
			shosai = ButaiJotai.shosaiOf(input({
				id = "Mikata2",
				name = "伊賀の本陣の守備",
				riyu = "Shubi",
				joninHealth = NASHI,
				shiki = 100,
				gundan = { yobihei = 240, zanheiryoku = 300, jotai = "Kenzai" },
			})),
		},
		{
			name = "部隊を失った上忍（帰還）",
			shosai = ButaiJotai.joninShosaiOf({
				name = "味方将3",
				jotai = "Gouryu",
				ikisaki = "伊賀の本陣",
				health = 30,
				gundan = { yobihei = 30, zanheiryoku = 30, jotai = "Kikan" },
			}),
		},
		{
			name = "上忍の撃破の後に残った部隊（再出撃不可）",
			shosai = ButaiJotai.shosaiOf(input({
				joninHealth = NASHI,
				gundan = { yobihei = 0, zanheiryoku = 25, jotai = "Saikimachi", riyu = "NoYobihei" },
			})),
		},
	}
end

test(
	"通常の部隊と部隊を失った上忍の詳細は、Studio に近い見積もりで前より大きい字のまま省かずに入り、欄が重ならない",
	function()
		for _, bamen in bamenOf() do
			local shosai = bamen.shosai
			local kumi = ShosaiWaku.kumiOf(shosai, chikai)
			local problems = problemsOf(kumi)
			if #problems > 0 then
				error(`{bamen.name}: {table.concat(problems, "、")}`)
			end
			for name, ran in ransOf(kumi) do
				if not ran.fits then
					error(`{bamen.name}: {name} が省かれる`)
				end
				if name ~= "fuda" and ran.textSize <= 14 then
					error(`{bamen.name}: {name} の字が {ran.textSize}（前の 14 より大きくない）`)
				end
			end
			-- 兵力は 20、士気（部隊なし）は 18 のまま並ぶ
			expect(kumi.heiryoku.textSize).toBe(20)
			expect(kumi.shiki.textSize).toBe(18)
			if rightOf(kumi.heiryoku) + HudKankaku.Retsu > kumi.shiki.x then
				error(`{bamen.name}: 兵力と士気の間が Retsu より狭い`)
			end
			-- 札が無ければ名前は 18
			if not kumi.fuda then
				expect(kumi.butai.textSize).toBe(18)
			end
			-- 2行目が無ければ枠を低くし、兵力の行を詰める
			if shosai.jotai then
				expect(kumi.height).toBe(ShosaiWaku.HEIGHT)
				expect(kumi.heiryoku.y).toBe(
					ShosaiWaku.TATE + ShosaiWaku.GYO.Butai.height + ShosaiWaku.GYO.Jotai.height
				)
			else
				expect(kumi.jotai).toBe(nil)
				expect(kumi.height).toBe(ShosaiWaku.HEIGHT_NO_JOTAI)
				expect(kumi.heiryoku.y).toBe(ShosaiWaku.TATE + ShosaiWaku.GYO.Butai.height)
			end
		end
	end
)

test(
	"広めの見積もりでも、どの欄も重ならず下限より小さくならない。札を並べた名前の欄と状態の欄は、見積もりで入らなければ下限で省く",
	function()
		local count = 0
		for _, haichi in Haichi.definitions do
			for _, butai in haichi.butai do
				local jonin = butai.jonin
				if jonin and butai.gun == "Mikatagun" then
					count += 1
					local joninName = Characters.senjoNameOf(jonin, butai.gun, false)
					for _, shosai in
						{
							ButaiJotai.shosaiOf({
								id = butai.id,
								name = ButaiJotai.nameOf(butai.id, joninName, false, nil),
								jotai = "Kosen",
								junban = false,
								fukuhei = false,
								geigeki = false,
								aite = "敵首領の部隊",
								heisu = 10,
								kusen = true,
								owari = false,
								shiki = 100,
							}),
							ButaiJotai.joninShosaiOf({
								name = joninName,
								health = 1,
								gundan = {
									yobihei = 9999,
									zanheiryoku = 9999,
									jotai = "SaihenChudan",
									chudan = "Soshitsu",
								},
							}),
						}
					do
						for _, measure in { hiroi, chikai } do
							local kumi = ShosaiWaku.kumiOf(shosai, measure)
							local problems = problemsOf(kumi)
							if #problems > 0 then
								error(`{shosai.name}: {table.concat(problems, "、")}`)
							end
							-- 省くのは、字を下限まで下げても入らないときだけ
							for name, ran in ransOf(kumi) do
								if not ran.fits and ran.textSize ~= ShosaiWaku.TEXT_MIN then
									error(`{shosai.name}: {name} を {ran.textSize} で省いた`)
								end
							end
							-- 兵力と士気はどの見積もりでも省かない
							expect(kumi.heiryoku.fits).toBe(true)
							expect(kumi.shiki.fits).toBe(true)
						end
					end
				end
			end
		end
		expect(count > 0).toBe(true)
	end
)

test(
	"タッチの配置で詳細を置く画面では、詳細の一番大きい字（兵力）も縮めた倍率で行の高さに入り、下限の字は読める大きさ",
	function()
		local minText = Config.SmallScreen.MinTextSize
		local placed = 0
		for _, size in { { 667, 317 }, { 640, 302 }, { 750, 311 }, { 814, 351 }, { 800, 302 }, { 1024, 710 } } do
			local layout = TouchLayout.compute(size[1], size[2])
			local shosai = layout.butaiShosai
			if shosai then
				placed += 1
				local scale = layout.butaiShosaiScale
				if ShosaiWaku.TEXT_MIN * scale < minText - 1e-9 then
					error(`{size[1]}x{size[2]}: 詳細の下限の字が {ShosaiWaku.TEXT_MIN * scale}`)
				end
				-- 縮める前の大きさの枠で並べるので、行の高さと字の比は PC と同じ
				expect(shosai.height).toBeNear(ShosaiWaku.HEIGHT * scale / layout.scale)
			end
		end
		expect(placed > 0).toBe(true)
	end
)
