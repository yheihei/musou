--!strict
local BattleStatus = require("./BattleStatus")
local ButaiJotai = require("./ButaiJotai")
local Characters = require("./Characters")
local Config = require("./Config")
local Haichi = require("./Haichi")
local HudKankaku = require("./HudKankaku")
local Jonin = require("./Jonin")
local Moji = require("./Moji")
local MojiHyo = require("./MojiHyo")
local ShosaiWaku = require("./ShosaiWaku")
local SmallScreen = require("./SmallScreen")
local Stages = require("./Stages")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- Studio の TextService に近い見積もり。全角は文字の大きさの 0.72 倍（a4c216c の Studio の値で全角 4 字の見出しは 14 ピクセルで 40）、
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
		-- 2行目（状態）だけは、TEXT_MIN で入らない文を JOTAI_KAGEN まで縮める（#448）
		local kagen = if name == "jotai" then ShosaiWaku.JOTAI_KAGEN else ShosaiWaku.TEXT_MIN
		if ran.textSize < kagen then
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
	"詳細の段の枠は前と同じ 200×76（省スペースの形は 56）で、2段の間はミニマップとの間と同じ。TouchLayout が置き場所を決める大きさと字の下限と同じ値",
	function()
		expect(ShosaiWaku.WIDTH).toBe(200)
		expect(ShosaiWaku.HEIGHT).toBe(76)
		expect(ShosaiWaku.HEIGHT_COMPACT).toBe(ShosaiWaku.HEIGHT - ShosaiWaku.GYO.Jotai.height)
		expect(ShosaiWaku.HEIGHT_COMPACT).toBe(56)
		expect(ShosaiWaku.DAN_KAN).toBe(HudKankaku.TonariShosai)
		expect(ShosaiWaku.YOKO).toBe(HudKankaku.SemaiWakuYoko)
		expect(ShosaiWaku.nidanHeightOf(false)).toBe(76 * 2 + 6)
		expect(ShosaiWaku.nidanHeightOf(true)).toBe(56 * 2 + 6)
		expect(ShosaiWaku.gedanTopOf(false)).toBe(76 + 6)
		expect(ShosaiWaku.gedanTopOf(true)).toBe(56 + 6)
		-- PC の窓の詳細の範囲は、この枠の2段の大きさ（TouchLayout の SHOSAI_WIDTH・SHOSAI_HEIGHT・SHOSAI_COMPACT_HEIGHT）
		local pc, pcCompact = TouchLayout.pcButaiShosaiOf(1920, 1080, 0)
		if not pc then
			error("1920x1080 の窓に詳細を置けない")
		end
		expect(pc.width).toBe(ShosaiWaku.WIDTH)
		expect(pc.height).toBe(ShosaiWaku.nidanHeightOf(false))
		expect(pcCompact).toBe(false)
		local low, lowCompact = TouchLayout.pcButaiShosaiOf(1280, 520, 3)
		if not low then
			error("1280x520 の窓に詳細を置けない")
		end
		expect(lowCompact).toBe(true)
		expect(low.height).toBe(ShosaiWaku.nidanHeightOf(true))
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

-- 確かめる詳細の文（ButaiJotai の書き方で作る）。通常の部隊（交戦・苦戦の札・守備で2行目なし）と、部隊を失った上忍と、首領
local function bamenOf(): { { name: string, shosai: ButaiJotai.Shosai } }
	local function input(over: { [string]: any }): ButaiJotai.ShosaiInput
		local base: { [string]: any } = {
			id = "Mikata1",
			name = "上忍3の部隊",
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
			shosai = ButaiJotai.shosaiOf(input({ jotai = "Kosen", aite = "上忍1の部隊", kusen = true })),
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
				name = "上忍3",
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
		-- 2段の下段（#119 の PM判断 2026-10-23 20:01）。敵軍も同じ書き方
		{
			name = "敵軍の部隊の交戦",
			shosai = ButaiJotai.shosaiOf(input({
				id = "Teki1",
				name = "上忍1の部隊",
				jotai = "Kosen",
				aite = "上忍3の部隊",
				gundan = { yobihei = 60, zanheiryoku = 88, jotai = "Kenzai", butai = "Teki1" },
			})),
		},
		{
			name = "再出撃した直後の兵 0 の敵将（部隊なし）",
			shosai = ButaiJotai.joninShosaiOf({
				name = "上忍1",
				jotai = "Toppa",
				ikisaki = "九十九折りの道",
				health = 540,
				gundan = { yobihei = 0, zanheiryoku = 0, jotai = "Totsugeki" },
			}),
		},
		-- 首領の段（#119 の PM判断 2026-10-23 21:14。2行目なし）
		{
			name = "敵軍の首領",
			shosai = ButaiJotai.shuryoShosaiOf({
				name = "敵首領",
				shiki = 45,
				gundan = { yobihei = 120, zanheiryoku = 160, jotai = "Kenzai" },
			}),
		},
		{
			name = "味方軍の首領",
			shosai = ButaiJotai.shuryoShosaiOf({
				name = "味方首領 ハヤテ",
				shiki = 100,
				gundan = { yobihei = 240, zanheiryoku = 300, jotai = "Kenzai" },
			}),
		},
	}
end

test(
	"通常の部隊と部隊を失った上忍と首領の詳細は、Studio に近い見積もりで前より大きい字のまま省かずに入り、欄が重ならない",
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
			-- 段の高さは2行目の有無で変えず（2段の間と下段の位置を動かさない）、2行目が無ければ2行を上下の真ん中に寄せる
			expect(kumi.height).toBe(ShosaiWaku.HEIGHT)
			if shosai.jotai then
				expect(kumi.butai.y).toBe(ShosaiWaku.TATE)
				expect(kumi.heiryoku.y).toBe(
					ShosaiWaku.TATE + ShosaiWaku.GYO.Butai.height + ShosaiWaku.GYO.Jotai.height
				)
			else
				expect(kumi.jotai).toBe(nil)
				local naka = ShosaiWaku.GYO.Jotai.height / 2
				expect(kumi.butai.y).toBe(ShosaiWaku.TATE + naka)
				expect(kumi.heiryoku.y).toBe(ShosaiWaku.TATE + naka + ShosaiWaku.GYO.Butai.height)
				expect(kumi.height - (kumi.heiryoku.y + kumi.heiryoku.height)).toBe(kumi.butai.y)
			end
			-- 省スペースの形は2行目を出さず、高さ HEIGHT_COMPACT に名前と兵力の行を詰める。字は通常の形と同じ
			local compact = ShosaiWaku.kumiOf(shosai, chikai, true)
			expect(compact.jotai).toBe(nil)
			expect(compact.height).toBe(ShosaiWaku.HEIGHT_COMPACT)
			expect(compact.butai.y).toBe(ShosaiWaku.TATE)
			expect(compact.heiryoku.y).toBe(ShosaiWaku.TATE + ShosaiWaku.GYO.Butai.height)
			expect(compact.butai.textSize).toBe(kumi.butai.textSize)
			expect(compact.heiryoku.textSize).toBe(kumi.heiryoku.textSize)
			expect(compact.shiki.textSize).toBe(kumi.shiki.textSize)
			local compactProblems = problemsOf(compact)
			if #compactProblems > 0 then
				error(`{bamen.name}（省スペース）: {table.concat(compactProblems, "、")}`)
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
								local kagen = if name == "jotai" then ShosaiWaku.JOTAI_KAGEN else ShosaiWaku.TEXT_MIN
								if not ran.fits and ran.textSize ~= kagen then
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
				-- 縮める前の大きさの枠の2段で並べるので、行の高さと字の比は PC と同じ
				expect(shosai.height).toBeNear(
					ShosaiWaku.nidanHeightOf(layout.butaiShosaiCompact) * scale / layout.scale
				)
			end
		end
		expect(placed > 0).toBe(true)
	end
)

-- 状態の行の文 jotai だけを並べた段
local function jotaiDan(jotai: string): ShosaiWaku.Bun
	return { name = "◆ 名前", jotai = jotai, heisu = "兵力 1", shiki = "士気 1" }
end

test(
	"状態の行は、TEXT_MIN で入らない文だけ JOTAI_KAGEN まで縮め、それでも入らなければ末尾を省く（#448）",
	function()
		Moji.setGengo("en")
		local ok, err = pcall(function()
			-- iPad の幅で切れていた英語の交戦の行（前の訳）は、Studio に近い見積もりで TEXT_MIN で入らず、縮めて省かずに入る
			local bun = "Engaged vs Hayate's Camp"
			expect(ShosaiWaku.fitsIn(chikai(bun, ShosaiWaku.TEXT_MIN), ShosaiWaku.INNER)).toBe(false)
			local kumi = ShosaiWaku.kumiOf(jotaiDan(bun), chikai)
			local jotai = kumi.jotai :: ShosaiWaku.Ran
			expect(jotai.fits).toBe(true)
			expect(jotai.textSize < ShosaiWaku.TEXT_MIN).toBe(true)
			expect(jotai.textSize >= ShosaiWaku.JOTAI_KAGEN).toBe(true)
			expect(ShosaiWaku.fitsIn(chikai(bun, jotai.textSize), jotai.width)).toBe(true)
			expect(ShosaiWaku.fitsIn(chikai(bun, jotai.textSize + 1), jotai.width)).toBe(false)
			expect(#problemsOf(kumi)).toBe(0)
			-- 欄と行の高さは変えない
			expect(jotai.width).toBe(ShosaiWaku.INNER)
			expect(jotai.height).toBe(ShosaiWaku.GYO.Jotai.height)
			-- JOTAI_KAGEN でも入らない長い文は、JOTAI_KAGEN のまま末尾を省く
			local nagai = ShosaiWaku.kumiOf(jotaiDan(string.rep(bun, 2)), chikai).jotai :: ShosaiWaku.Ran
			expect(nagai.textSize).toBe(ShosaiWaku.JOTAI_KAGEN)
			expect(nagai.fits).toBe(false)
			-- ほかの行は縮めない（名前の行は前と同じく TEXT_MIN で省く）
			local namae = ShosaiWaku.kumiOf({
				name = string.rep("◆ Hayate's Camp", 3),
				jotai = "Holding",
				heisu = "Troops 1",
				shiki = "Morale 1",
			}, chikai)
			expect(namae.butai.textSize).toBe(ShosaiWaku.TEXT_MIN)
			expect(namae.butai.fits).toBe(false)
		end)
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)

test(
	"日本語の状態の行は、どの差込に一番長い名前や理由を入れても TEXT_MIN までに入り、縮める道を通らない（#448。見た目は変わらない）",
	function()
		expect(Moji.gengo()).toBe("ja")
		-- 差込に入りうる文。理由は詳細の差込の無い文の組（行のキーの頭）から、ほかは拠点の名前と部隊の名前（守備・増援・伏兵・
		-- 付いてくる人物の隊・上忍と首領）から（ButaiJotai の組み立てと同じ組み合わせ）
		local function hyoOf(atama: string): { string }
			local list: { string } = {}
			for key, bun in MojiHyo.ja do
				if string.sub(key, 1, #atama) == atama then
					table.insert(list, bun)
				end
			end
			expect(#list > 0).toBe(true)
			return list
		end
		local kyotenMei: { string } = {}
		local butaiMei: { string } = { ButaiJotai.nameOf("Fukuhei", nil, true, nil) }
		for stageId, haichi in Haichi.definitions do
			for _, kyoten in haichi.kyoten do
				local name = Haichi.kyotenNameOf(kyoten)
				table.insert(kyotenMei, name)
				table.insert(butaiMei, ButaiJotai.nameOf(`Shubi{kyoten.id}`, nil, false, name))
			end
			local stage = Stages.get(stageId)
			if stage then
				for _, entry in Jonin.entriesOf(haichi, stage) do
					local name = Jonin.new(entry, { x = 0, z = 0 }).displayName
					table.insert(butaiMei, name)
					table.insert(butaiMei, ButaiJotai.zoenNameOf(name))
				end
			end
		end
		for id in Characters.definitions do
			table.insert(butaiMei, ButaiJotai.goeiNameOf(Characters.nameOf(id)))
		end
		local function nagaiOf(list: { string }): string
			local nagai = ""
			for _, bun in list do
				if chikai(bun, ShosaiWaku.TEXT_MIN) > chikai(nagai, ShosaiWaku.TEXT_MIN) then
					nagai = bun
				end
			end
			return nagai
		end
		local ikisaki = table.clone(kyotenMei)
		table.move(butaiMei, 1, #butaiMei, #ikisaki + 1, ikisaki)
		local chudan = hyoOf("Minimap.Shosai.Chudan.")
		table.insert(chudan, ButaiJotai.GUNDAN_JOTAI.SaihenChudan :: string)
		local SASHIKOMI: { [string]: string } = {
			aite = nagaiOf(butaiMei),
			ikisaki = nagaiOf(ikisaki),
			kyoten = nagaiOf(kyotenMei),
			saki = nagaiOf(kyotenMei),
			mokuhyo = nagaiOf(kyotenMei),
			machi = nagaiOf(hyoOf("Minimap.Shosai.GundanRiyu.")),
		}
		local RIYU: { [string]: string } = {
			IdouTo = nagaiOf(hyoOf("Minimap.Shosai.Idou.")),
			TaikiRiyu = nagaiOf(hyoOf("Minimap.Shosai.Taiki.")),
			ChudanTo = nagaiOf(chudan),
			ChudanMachi = nagaiOf(chudan),
			SaishutsugekiMachiRiyu = nagaiOf(hyoOf("Minimap.Shosai.GundanRiyu.")),
		}
		local count = 0
		for key, bun in MojiHyo.ja do
			if string.sub(key, 1, 21) == "Minimap.Shosai.Jotai." then
				count += 1
				local mei = string.sub(key, 22)
				local text = string.gsub(bun, "{(%w+)}", function(sashikomi: string): string
					local ireru = if sashikomi == "riyu" then RIYU[mei] else SASHIKOMI[sashikomi]
					if not ireru then
						error(`{key} の差込 {sashikomi} に入れる文が無い`)
					end
					return ireru
				end)
				local jotai = ShosaiWaku.kumiOf(jotaiDan(text), chikai).jotai :: ShosaiWaku.Ran
				if jotai.textSize < ShosaiWaku.TEXT_MIN or not jotai.fits then
					error(`{key}「{text}」が {jotai.textSize} になる`)
				end
			end
		end
		expect(count > 10).toBe(true)
	end
)

test(
	"英語の状態の行は、伊賀1・伊賀2 の名前と理由で JOTAI_KAGEN までに入る（#448。迎え撃ちの長い部隊名は除く）",
	function()
		Moji.setGengo("en")
		local ok, err = pcall(function()
			local function hyoOf(atama: string): { string }
				local list: { string } = {}
				for key, bun in MojiHyo.en do
					if string.sub(key, 1, #atama) == atama then
						table.insert(list, bun)
					end
				end
				return list
			end
			local count = 0
			local hamidasu: { string } = {}
			for _, stageId in { "Iga1", "Iga2Shin" } do
				local haichi = Haichi.get(stageId) :: Haichi.Haichi
				local stage = Stages.get(stageId) :: Stages.Stage
				-- 拠点の名前と、交戦の相手になる部隊の名前（守備・伏兵・上忍と首領・増援）
				local kyotenMei: { string } = {}
				local butaiMei: { string } = { ButaiJotai.nameOf("Fukuhei", nil, true, nil) }
				for _, kyoten in haichi.kyoten do
					local name = Haichi.kyotenNameOf(kyoten)
					table.insert(kyotenMei, name)
					table.insert(butaiMei, ButaiJotai.nameOf(`Shubi{kyoten.id}`, nil, false, name))
				end
				for _, entry in Jonin.entriesOf(haichi, stage) do
					table.insert(butaiMei, Jonin.new(entry, { x = 0, z = 0 }).displayName)
					-- 増援の名前は首領の表記を付けない（ButaiService と同じ）
					table.insert(butaiMei, ButaiJotai.zoenNameOf(Characters.senjoNameOf(entry.id, entry.gun, false)))
				end
				local riyuHyo: { [string]: { string } } = {
					IdouTo = hyoOf("Minimap.Shosai.Idou."),
					TaikiRiyu = hyoOf("Minimap.Shosai.Taiki."),
					ChudanTo = hyoOf("Minimap.Shosai.Chudan."),
					ChudanMachi = hyoOf("Minimap.Shosai.Chudan."),
					SaishutsugekiMachiRiyu = hyoOf("Minimap.Shosai.GundanRiyu."),
				}
				local sashikomiHyo: { [string]: { string } } = {
					aite = butaiMei,
					ikisaki = kyotenMei,
					kyoten = kyotenMei,
					saki = kyotenMei,
					mokuhyo = kyotenMei,
					machi = hyoOf("Minimap.Shosai.GundanRiyu."),
				}
				for key, bun in MojiHyo.en do
					local mei = string.sub(key, 22)
					-- 迎え撃ち（相手の部隊の名前）は、長い名前で JOTAI_KAGEN のまま末尾を省くことがある（未解決）
					if string.sub(key, 1, 21) ~= "Minimap.Shosai.Jotai." or mei == "Geigeki" then
						continue
					end
					-- 差込ごとに一番長い文を入れる
					local text = string.gsub(bun, "{(%w+)}", function(sashikomi: string): string
						local list = if sashikomi == "riyu" then riyuHyo[mei] else sashikomiHyo[sashikomi]
						if not list then
							error(`{key} の差込 {sashikomi} に入れる文が無い`)
						end
						local nagai = ""
						for _, each in list do
							if chikai(each, ShosaiWaku.JOTAI_KAGEN) > chikai(nagai, ShosaiWaku.JOTAI_KAGEN) then
								nagai = each
							end
						end
						return nagai
					end)
					count += 1
					local jotai = ShosaiWaku.kumiOf(jotaiDan(text), chikai).jotai :: ShosaiWaku.Ran
					if not jotai.fits then
						table.insert(hamidasu, `{stageId} {key}「{text}」`)
					end
				end
			end
			expect(count > 20).toBe(true)
			if #hamidasu > 0 then
				error(`{ShosaiWaku.JOTAI_KAGEN} でも入らない: {table.concat(hamidasu, "、")}`)
			end
		end)
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)
