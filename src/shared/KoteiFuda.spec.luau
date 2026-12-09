--!strict
local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local Gun = require("./Gun")
local Haichi = require("./Haichi")
local HudKankaku = require("./HudKankaku")
local KoteiFuda = require("./KoteiFuda")
local Kyoten = require("./Kyoten")
local LabelSentaku = require("./LabelSentaku")
local Moji = require("./Moji")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 文の幅の見積もり（全角を文字の大きさで数えるので、実際の幅より広く見積もる。10/20 の Studio で「味方軍 耐久 30/30 孤立」は
-- 14 ピクセルで 114 だったが、この見積もりでは 158）
local function measure(text: string, size: number): number
	return BattleStatus.textWidth(text, size)
end

local MIN_TEXT = Config.SmallScreen.MinTextSize

-- docs/i18n/README.md の「はみ出しの推定と対処案」の英字の見積もり（英字は 0.6 倍、空白と細い字は 0.3 倍、大文字は 0.7 倍、
-- 太字はさらに 1.075 倍。日本語は 1 倍）。固定札は太字（LabelSentakuController の Ui.Font.Bold）
local HOSOI = "iljtfrI.,/:;'()-!|"
local function eigoHaba(text: string, size: number): number
	local em = 0
	for _, code in utf8.codes(text) do
		if code == 32 or (code < 128 and string.find(HOSOI, string.char(code), 1, true)) then
			em += 0.3
		elseif code >= 65 and code <= 90 then
			em += 0.7
		elseif code < 128 then
			em += 0.6
		else
			em += 1
		end
	end
	return em * 1.075 * size
end

local function info(id: string, name: string?, gun: Gun.Gun, taikyu: number, maxTaikyu: number, koritsu: boolean)
	return { id = id, name = name, gun = gun, taikyu = taikyu, maxTaikyu = maxTaikyu, koritsu = koritsu }
end

-- 固定札に並べる中身（名前は拠点の名札の1行目と同じ文）
local function inputOf(kyoten: LabelSentaku.KyotenInfo, hyoroko: boolean, showId: boolean?): KoteiFuda.Input
	local title = LabelSentaku.kyotenText(kyoten, showId == true)
	return KoteiFuda.inputOf(title, LabelSentaku.kyotenDetailParts(kyoten), hyoroko)
end

local function rightOf(rect: KoteiFuda.Rect): number
	return rect.x + rect.width
end

local function bottomOf(rect: KoteiFuda.Rect): number
	return rect.y + rect.height
end

-- 並べ方が枠と行の中に収まり、部品どうしが重ならないことを確かめる。where は失敗したときの説明、hakari は文の幅の測り方（省くと measure）
local function checkKumi(kumi: KoteiFuda.Kumi, input: KoteiFuda.Input, where: string, hakari: KoteiFuda.Measure?)
	local hakaru: KoteiFuda.Measure = hakari or measure
	local k = if kumi.compact then KoteiFuda.COMPACT else KoteiFuda.TSUJO
	local left, right = k.paddingX, k.width - k.paddingX
	local rowTop, rowBottom = k.paddingY, k.paddingY + k.titleHeight
	local fuchi = KoteiFuda.FUCHI
	local function fail(message: string)
		error(`{where}: {message}`)
	end
	expect(kumi.width).toBe(k.width)
	expect(kumi.height).toBe(k.height)

	-- 1行目の名前は左の余白から始まり、1行目の中。文字は KAGEN 以上で、MOJI より小さいのは MOJI で入らない名前だけ（#448）
	if kumi.title.x < left or kumi.title.y < rowTop or bottomOf(kumi.title) > rowBottom then
		fail("名前が1行目の外にある")
	end
	if kumi.titleSize < KoteiFuda.KAGEN or kumi.titleSize > k.titleMax then
		fail(`名前の文字 {kumi.titleSize} が {KoteiFuda.KAGEN}〜{k.titleMax} の外`)
	end
	if kumi.titleSize < KoteiFuda.MOJI and hakaru(input.title, KoteiFuda.MOJI) <= kumi.title.width then
		fail(`名前が {KoteiFuda.MOJI} で入るのに {kumi.titleSize} に縮めた`)
	end
	if kumi.titleFits and hakaru(input.title, kumi.titleSize) > kumi.title.width then
		fail("名前が欄に入ると言うのに入らない")
	end

	-- 状態の札は縁まで1行目と内側の余白の中で、左から順に Dan 以上離れ、名前の欄と nameGap 以上離れる
	local previousRight = rightOf(kumi.title) + k.nameGap
	for _, item in kumi.fuda do
		local r = item.rect
		if r.x - fuchi < previousRight - 1e-9 then
			fail(`状態の札「{item.moji}」が左の部品に近すぎる`)
		end
		if
			rightOf(r) + fuchi > right + 1e-9
			or r.y - fuchi < rowTop - 1e-9
			or bottomOf(r) + fuchi > rowBottom + 1e-9
		then
			fail(`状態の札「{item.moji}」の縁が1行目の外に出る`)
		end
		if hakaru(item.moji, KoteiFuda.MOJI) + k.fudaPaddingX * 2 > r.width or r.height < KoteiFuda.MOJI then
			fail(`状態の札「{item.moji}」の文字が札に入らない`)
		end
		previousRight = rightOf(r) + fuchi + HudKankaku.Dan
	end

	-- 2行目は1行目より下で、枠の下の余白の中
	local detailTop = kumi.detail.y
	local detailBottom = bottomOf(kumi.detail)
	if detailTop < rowBottom or detailBottom > k.height - k.paddingY then
		fail("2行目が1行目と重なるか、下の余白に入る")
	end
	if kumi.detail.x < left or rightOf(kumi.detail) > right then
		fail("2行目の文が内側の余白の外に出る")
	end
	-- 2行目は読める下限以上。省スペース版だけ、下限で入らない文を KAGEN まで縮める（#424）
	local detailKagen = if kumi.compact then KoteiFuda.KAGEN else MIN_TEXT
	if kumi.detailSize < detailKagen then
		fail(`2行目の文字 {kumi.detailSize} が下限 {detailKagen} より小さい`)
	end
	if
		kumi.compact
		and kumi.detailSize < MIN_TEXT
		and hakaru(KoteiFuda.compactDetailOf(input), MIN_TEXT) <= kumi.detail.width
	then
		fail(`2行目が {MIN_TEXT} で入るのに {kumi.detailSize} に縮めた`)
	end
	if kumi.compact then
		expect(kumi.detailFull).toBe(true)
		expect(kumi.gauge).toBe(nil)
		expect(kumi.suuji).toBe(nil)
		if kumi.detailFits and hakaru(KoteiFuda.compactDetailOf(input), kumi.detailSize) > kumi.detail.width then
			fail("省スペース版の2行目が欄に入らない")
		end
		return
	end
	expect(kumi.detailFull).toBe(false)
	local suuji = kumi.suuji
	if not suuji then
		fail("通常の固定札に数の欄が無い")
		return
	end
	if rightOf(suuji) > right + 1e-9 or suuji.y ~= detailTop or bottomOf(suuji) ~= detailBottom then
		fail("数の欄が2行目の外にある")
	end
	if hakaru(input.midashi, kumi.detailSize) > kumi.detail.width then
		fail(`「{input.midashi}」が欄に入らない`)
	end
	if hakaru(input.suuji, kumi.detailSize) > suuji.width or hakaru(input.suujiHaba, kumi.detailSize) > suuji.width then
		fail(`数「{input.suuji}」が欄に入らない`)
	end
	local gauge = kumi.gauge
	if gauge then
		if
			gauge.x - rightOf(kumi.detail) < HudKankaku.Kumi - 1e-9
			or suuji.x - rightOf(gauge) < HudKankaku.Kumi - 1e-9
		then
			fail("ゲージが文と数に近すぎる")
		end
		if gauge.y < detailTop or bottomOf(gauge) > detailBottom then
			fail("ゲージが2行目の外にある")
		end
		expect(gauge.height).toBe(KoteiFuda.GAUGE_HEIGHT)
		if gauge.width < KoteiFuda.GAUGE_MIN then
			fail("ゲージが下限より短い")
		end
	elseif suuji.x - rightOf(kumi.detail) < HudKankaku.Kumi - 1e-9 then
		fail("数の欄が文に近すぎる")
	end
end

-- 全部のステージの拠点（所属は制圧で替わるので両軍、耐久は今の所属の上限と1桁と 0）と状態の組
type Case = {
	where: string,
	kyoten: LabelSentaku.KyotenInfo,
	hyoroko: boolean,
	-- 実際に起こる組か。本陣は兵站線の始まりで孤立せず、兵糧庫にもできない。孤立と兵糧庫は同時にならない
	real: boolean,
	named: boolean,
	honjin: boolean,
}

local function allCases(): { Case }
	local cases: { Case } = {}
	for _, haichi in Haichi.definitions do
		for _, entry in haichi.kyoten do
			for _, gun in Gun.list do
				local maxTaikyu = Kyoten.new(entry.id, entry.honjin, gun, nil, haichi.stageId).taikyu
				for _, taikyu in { maxTaikyu, 7, 0 } do
					for _, jotai in { { false, false }, { true, false }, { false, true }, { true, true } } do
						local koritsu, hyoroko = jotai[1], jotai[2]
						table.insert(cases, {
							where = `{haichi.stageId} {entry.id} {gun} {taikyu}/{maxTaikyu} 孤立 {koritsu} 兵糧庫 {hyoroko}`,
							kyoten = info(entry.id, entry.name, gun, taikyu, maxTaikyu, koritsu),
							hyoroko = hyoroko,
							real = not (koritsu and hyoroko) and (not entry.honjin or not (koritsu or hyoroko)),
							named = entry.name ~= nil,
							honjin = entry.honjin,
						})
					end
				end
			end
		end
	end
	return cases
end

test(
	"拠点の状態の札は孤立 → 兵糧庫の順で、文は名札の「孤立」と秘計の兵糧庫の名前",
	function()
		local function kinds(koritsu: boolean, hyoroko: boolean): { string }
			local list = {}
			for _, jotai in
				KoteiFuda.jotaiOf(
					LabelSentaku.kyotenDetailParts(info("Monzen", "門前", "Mikatagun", 11, 30, koritsu)),
					hyoroko
				)
			do
				table.insert(list, `{jotai.kind}:{jotai.moji}`)
			end
			return list
		end
		expect(kinds(false, false)).toEqual({})
		expect(kinds(true, false)).toEqual({ "Koritsu:孤立" })
		expect(kinds(false, true)).toEqual({ "Hyoroko:兵糧庫" })
		expect(kinds(true, true)).toEqual({ "Koritsu:孤立", "Hyoroko:兵糧庫" })

		-- 2行目は名札の2行目から「孤立」を除いた部分。数の欄は上限の桁の幅を取る
		local input = inputOf(info("Fumoto", "峠のふもと", "Tekigun", 6.2, 80, true), false)
		expect(input.title).toBe("峠のふもと")
		expect(input.midashi).toBe("敵軍 耐久")
		expect(input.suuji).toBe("7/80")
		expect(input.suujiHaba).toBe("80/80")
		expect(KoteiFuda.compactDetailOf(input)).toBe("敵軍 耐久 7/80")
		local _, detail = LabelSentaku.kyotenText(info("Fumoto", "峠のふもと", "Tekigun", 6.2, 80, true), false)
		expect(detail).toBe("敵軍 耐久 7/80 孤立")
	end
)

test(
	"通常の固定札は名前を左、状態の札を1行目の右端に置き、2行目を軍の名前と「耐久」・ゲージ・数の1行にして、枠と行の中に重ならずに並べる",
	function()
		local kumi =
			KoteiFuda.kumiOf(inputOf(info("Monzen", "門前", "Mikatagun", 11, 30, true), false), false, measure)
		checkKumi(kumi, inputOf(info("Monzen", "門前", "Mikatagun", 11, 30, true), false), "門前")
		-- 名前は 18 ピクセルで左の余白から、孤立の札（14 ピクセルの2字と左右 4 の余白）は縁を右の余白にそろえる
		expect(kumi.title.x).toBe(8)
		expect(kumi.titleSize).toBe(18)
		expect(kumi.titleFits).toBe(true)
		expect(#kumi.fuda).toBe(1)
		local fuda = kumi.fuda[1]
		expect(fuda.kind).toBe("Koritsu")
		expect(fuda.rect).toEqual({ x = 155, y = 5, width = 36, height = 18 })
		expect(rightOf(fuda.rect) + KoteiFuda.FUCHI).toBe(200 - 8)
		-- 2行目は上の余白 4・1行目 20・行の間 4 の下の 18 で、下の余白も 4
		-- 「味方軍 耐久」は見積もりで 75、数の欄は「30/30」の 47
		expect(kumi.detail).toEqual({ x = 8, y = 28, width = 75, height = 18 })
		expect(kumi.detailSize).toBe(14)
		local suuji = kumi.suuji :: KoteiFuda.Rect
		expect(suuji).toEqual({ x = 192 - 47, y = 28, width = 47, height = 18 })
		-- ゲージは文と数の欄の間を Kumi ずつあけた残りで、2行目の高さの真ん中
		expect(kumi.gauge).toEqual({ x = 91, y = 34, width = 145 - 8 - 91, height = 5 })
		expect(kumi.height - bottomOf(kumi.detail)).toBe(4)

		-- 状態の札が無ければ、名前の欄は内側の幅いっぱい
		local plain =
			KoteiFuda.kumiOf(inputOf(info("Monzen", "門前", "Mikatagun", 30, 30, false), false), false, measure)
		expect(#plain.fuda).toBe(0)
		expect(plain.title.width).toBe(184)
		-- 兵糧庫の札も右端にそろえる
		local hyoroko =
			KoteiFuda.kumiOf(inputOf(info("Monzen", "門前", "Mikatagun", 30, 30, false), true), false, measure)
		expect(#hyoroko.fuda).toBe(1)
		expect(hyoroko.fuda[1].kind).toBe("Hyoroko")
		expect(hyoroko.fuda[1].moji).toBe("兵糧庫")
		expect(rightOf(hyoroko.fuda[1].rect) + KoteiFuda.FUCHI).toBe(192)
	end
)

test(
	"全部のステージの拠点の名前・両軍・耐久の桁・孤立と兵糧庫で、通常の固定札は名前を縮めても 14 ピクセルで入れ、耐久のゲージを残す（見積もりの味方軍の本陣を除く）",
	function()
		local count = 0
		local mikataHonjin = 0
		for _, case in allCases() do
			for _, showId in { false, true } do
				local input = inputOf(case.kyoten, case.hyoroko, showId)
				local kumi = KoteiFuda.kumiOf(input, false, measure)
				checkKumi(kumi, input, `通常の固定札 {case.where} 拠点 ID {showId}`)
				if case.real then
					count += 1
					-- 状態の札は省かず、名前は省かずに 14 ピクセル以上で入る（拠点 ID を添える確認用の長い名前は、
					-- 兵糧庫の札と並ぶと末尾を省くことがある）
					expect(#kumi.fuda).toBe(#input.jotai)
					if not kumi.titleFits and not showId then
						error(`{case.where}: 名前「{input.title}」が入らない`)
					end
					-- 日本語の名前は前と同じ MOJI 以上のまま（#448 の KAGEN まで縮める道を通らない）
					if not showId and kumi.titleSize < KoteiFuda.MOJI then
						error(`{case.where}: 名前「{input.title}」が {kumi.titleSize} に縮んだ`)
					end
					-- 2行目は縮めずに 14 ピクセルで、ゲージを GAUGE_MIN 以上の長さで出す
					expect(kumi.detailSize).toBe(KoteiFuda.MOJI)
					expect(kumi.detailFits).toBe(true)
					-- 味方軍の本陣（#134 の PM判断 10/22 15:36 から 120/120。前は 50/50）だけは、この見積もりでは「味方軍 耐久」75 と
					-- 数の欄「120/120」65 で間が 28 になり、GAUGE_MIN 40 に足りずゲージを出さない並べ方になる（文と数は重ならずに
					-- 14 ピクセルで入る。checkKumi）。Studio の字の幅（10/20 の「味方軍 耐久 30/30 孤立」が 14 ピクセルで 114、
					-- a4c216c の漢字1字 10）では間が約 60 残る見込み（推定）で、ゲージが出るかは Studio で確かめる
					if case.honjin and case.kyoten.gun == "Mikatagun" then
						mikataHonjin += 1
					elseif not kumi.gauge then
						error(`{case.where}: 耐久のゲージを置けない`)
					end
				end
			end
		end
		expect(count > 100).toBe(true)
		expect(mikataHonjin > 0).toBe(true)
	end
)

test(
	"省スペース版は名前と状態の札を同じ並べ方で1行目に入れ、2行目は軍の名前・耐久・数の1行の文（ゲージなし）にする",
	function()
		local count = 0
		for _, case in allCases() do
			for _, showId in { false, true } do
				local input = inputOf(case.kyoten, case.hyoroko, showId)
				local kumi = KoteiFuda.kumiOf(input, true, measure)
				checkKumi(kumi, input, `省スペース版 {case.where} 拠点 ID {showId}`)
				if case.real and not showId then
					count += 1
					expect(#kumi.fuda).toBe(#input.jotai)
					-- どの拠点の名前も、状態の札と並べて 14 ピクセル以上で入る（#448 の KAGEN まで縮める道を通らない）
					if not kumi.titleFits or kumi.titleSize < KoteiFuda.MOJI then
						error(`{case.where}: 名前「{input.title}」が 14 ピクセルで入らない`)
					end
					-- 2行目は見積もりでは 14 ピクセルで入らない文がある（「味方軍 耐久 30/30」で 126）ので、下限の 12 までに入る
					-- ことだけを確かめる（実際の幅は狭い。10/20 の Studio で、孤立まで入れた長い文が 14 ピクセルで 114）
					expect(kumi.detailFits).toBe(true)
				end
			end
		end
		expect(count > 50).toBe(true)

		-- 門前の孤立。名前は 16 ピクセル、札（内側の左右の余白 2）は縁を右の余白（4）にそろえ、名前の欄と Dan あける
		local kumi =
			KoteiFuda.kumiOf(inputOf(info("Monzen", "門前", "Mikatagun", 11, 30, true), false), true, measure)
		expect(kumi.titleSize).toBe(16)
		expect(kumi.fuda[1].rect).toEqual({ x = 132 - 4 - 1 - 32, y = 3, width = 32, height = 16 })
		expect(kumi.title.width).toBe(95 - 1 - 4 - 4)
		expect(kumi.detail).toEqual({ x = 4, y = 20, width = 124, height = 16 })
		-- 一番長い名前の峠のふもとと兵糧庫の札も、14 ピクセルで並ぶ
		local fumoto = KoteiFuda.kumiOf(
			inputOf(info("Fumoto", "峠のふもと", "Mikatagun", 15, 30, false), true),
			true,
			measure
		)
		expect(fumoto.titleSize).toBe(KoteiFuda.MOJI)
		expect(fumoto.titleFits).toBe(true)
		expect(fumoto.fuda[1].moji).toBe("兵糧庫")
	end
)

test(
	"名前の欄が2字分より狭くなるなら、後ろの状態の札から省き、名前の欄を残す",
	function()
		-- 文字の幅を広く見積もる測り方（1 字を文字の大きさの 2 倍）で、孤立と兵糧庫の両方の札を置くと名前の欄が足りない
		local function wide(text: string, size: number): number
			return measure(text, size) * 2
		end
		local input = inputOf(info("Fumoto", "峠のふもと", "Mikatagun", 11, 30, true), true)
		local kumi = KoteiFuda.kumiOf(input, true, wide)
		expect(#kumi.fuda).toBe(1)
		expect(kumi.fuda[1].kind).toBe("Koritsu")
		expect(kumi.title.width >= KoteiFuda.NAME_MIN).toBe(true)
		-- 名前は入らなければ KAGEN まで縮め、それでも入らなければ末尾を省く（titleFits false。#448）
		expect(kumi.titleSize).toBe(KoteiFuda.KAGEN)
		expect(kumi.titleFits).toBe(false)
		-- 2行目も入らなければ、通常の固定札はゲージを省き、読める下限まで縮める
		local tsujo = KoteiFuda.kumiOf(input, false, wide)
		expect(tsujo.gauge).toBe(nil)
		expect(tsujo.detailSize >= MIN_TEXT).toBe(true)
	end
)

-- TouchLayout.luau の「local 名前 = 数」の値
local function constantOf(path: string, name: string): number
	local source = testkit.readFile(path)
	if not source then
		error(`{path} を読めない`)
	end
	local value = tonumber(string.match(source, `\nlocal {name} = (%d+)`))
	if not value then
		error(`{path} に数の {name} が無い`)
	end
	return value
end

test(
	"固定札の大きさは置き場所の計算（TouchLayout）と同じで、文字の下限は置き場所の倍率の基準と同じ",
	function()
		local path = "src/shared/TouchLayout.luau"
		expect(KoteiFuda.TSUJO.width).toBe(constantOf(path, "KOTEI_FUDA_WIDTH"))
		expect(KoteiFuda.TSUJO.height).toBe(constantOf(path, "KOTEI_FUDA_HEIGHT"))
		expect(KoteiFuda.COMPACT.width).toBe(constantOf(path, "KOTEI_COMPACT_WIDTH"))
		expect(KoteiFuda.COMPACT.height).toBe(constantOf(path, "KOTEI_COMPACT_HEIGHT"))
		expect(KoteiFuda.MOJI).toBe(constantOf(path, "KOTEI_FUDA_TEXT_MIN"))
		-- 行は上下の余白の中に収まる
		for _, k in { KoteiFuda.TSUJO, KoteiFuda.COMPACT } do
			expect(k.paddingY + k.titleHeight + k.dan + k.detailHeight + k.paddingY <= k.height).toBe(true)
			expect(k.titleHeight - KoteiFuda.FUCHI * 2 >= KoteiFuda.MOJI).toBe(true)
			expect(k.titleMax >= KoteiFuda.MOJI).toBe(true)
		end
	end
)

test(
	"PC と 667x317・667x375・560x240 の画面の固定札は、名前・状態の札・2行目の文字が画面で 12 ピクセル以上で、560x285 は今までどおり置かない",
	function()
		-- 置き場所と形と倍率（PC は縮めない）
		type Screen = { where: string, compact: boolean, scale: number }
		local screens: { Screen } = {}
		for _, size in { { 1280, 720 }, { 780, 500 }, { 1179, 761 } } do
			local rect, _, compact = TouchLayout.pcKoteiFudaOf(size[1], size[2], 3)
			if not rect then
				error(`PC {size[1]}x{size[2]}: 固定札を置けない`)
			end
			table.insert(screens, { where = `PC {size[1]}x{size[2]}`, compact = compact, scale = 1 })
		end
		-- 667x317 と 560x240 はスマホの小さい画面（省スペース版だけを置く。#119 の PM判断 2026-10-24 15:45）。通常の固定札は、
		-- スマホの判断を渡さない 667x375 で確かめる（判断を渡さない 667x317 は、通常攻撃の上のガードが詳細の2段の場所を使って
		-- 詳細を置かないので、通常の固定札になる。#144 の PM判断 2026-11-12）
		for _, size in { { 667, 317, true }, { 667, 375, false }, { 560, 240, true } } do
			local layout = TouchLayout.compute(size[1], size[2], nil, size[3])
			if not layout.koteiFuda then
				error(`{size[1]}x{size[2]}: 固定札を置けない`)
			end
			expect(layout.koteiFudaCompact).toBe(size[3])
			table.insert(
				screens,
				{ where = `{size[1]}x{size[2]}`, compact = layout.koteiFudaCompact, scale = layout.koteiFudaScale }
			)
		end
		expect(TouchLayout.compute(560, 285).koteiFuda).toBe(nil)

		for _, screen in screens do
			for _, case in allCases() do
				if not case.real then
					continue
				end
				local input = inputOf(case.kyoten, case.hyoroko, false)
				local kumi = KoteiFuda.kumiOf(input, screen.compact, measure)
				checkKumi(kumi, input, `{screen.where} {case.where}`)
				local smallest = math.min(kumi.titleSize, KoteiFuda.MOJI)
				if not screen.compact then
					-- 通常の固定札の2行目は 14 ピクセル（タッチの配置の倍率で 12）
					smallest = math.min(smallest, kumi.detailSize)
				end
				if smallest * screen.scale < MIN_TEXT - 1e-9 then
					error(`{screen.where} {case.where}: 文字が画面で {smallest * screen.scale} ピクセル`)
				end
			end
		end
	end
)

test("今の言語が en なら、固定札の文は英語で出る（#392）", function()
	Moji.setGengo("en")
	local ok, err = pcall(function()
		local input = inputOf(info("Fumoto", "Gate", "Tekigun", 6.2, 80, true), true)
		expect(input.midashi).toBe("Enemy Durability")
		expect(input.suuji).toBe("7/80")
		-- 省スペース版の2行目は「耐久」の見出しを省く（#448）
		expect(input.gun).toBe("Enemy")
		expect(KoteiFuda.compactDetailOf(input)).toBe("Enemy 7/80")
		expect(input.jotai[1].moji).toBe("Isolated")
		expect(input.jotai[2].moji).toBe("Granary")
	end)
	-- ほかの spec は既定の ja で走る
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(err, 0)
	end
end)

-- 省スペース版の2行目の、前の決まりの大きさ（MOJI から読める下限の MinTextSize まで、1 ずつ下げて入る一番大きい文字。
-- 入らなければ MinTextSize。#424 の前の KoteiFuda.kumiOf と同じ決め方を、ここに写して比べる）
local function maeNoDetailSize(input: KoteiFuda.Input): number
	local inner = KoteiFuda.COMPACT.width - KoteiFuda.COMPACT.paddingX * 2
	for size = KoteiFuda.MOJI, MIN_TEXT, -1 do
		if math.ceil(measure(KoteiFuda.compactDetailOf(input), size)) <= inner then
			return size
		end
	end
	return MIN_TEXT
end

test(
	"省スペース版の2行目は、入る文は今までの大きさのまま。日本語は全部のステージの拠点で 1 つも変わらない（#424）",
	function()
		expect(KoteiFuda.KAGEN < MIN_TEXT).toBe(true)
		local count = 0
		for _, case in allCases() do
			if not case.real then
				continue
			end
			local input = inputOf(case.kyoten, case.hyoroko, false)
			local kumi = KoteiFuda.kumiOf(input, true, measure)
			count += 1
			if kumi.detailSize ~= maeNoDetailSize(input) or kumi.detailSize < MIN_TEXT or not kumi.detailFits then
				error(
					`{case.where}: 2行目「{KoteiFuda.compactDetailOf(input)}」の文字が {kumi.detailSize} に変わった`
				)
			end
			-- 通常の固定札は、この口を通しても同じ（名前は titleMax から MOJI まで、2行目は MOJI から MinTextSize まで）
			local tsujo = KoteiFuda.kumiOf(input, false, measure)
			if tsujo.detailSize < MIN_TEXT or tsujo.titleSize < KoteiFuda.MOJI then
				error(`{case.where}: 通常の固定札の文字が下限を下回る`)
			end
		end
		expect(count > 50).toBe(true)
	end
)

test(
	"省スペース版の2行目は、読める下限でも入らない長い文だけ KAGEN まで縮める。欄は変えない（#424・#448）",
	function()
		Moji.setGengo("en")
		local ok, err = pcall(function()
			local input = inputOf(info("IgaHonjin", "Iga Main Camp", "Mikatagun", 120, 120, false), false)
			-- 英語は「耐久」の見出しを省いた短い訳（#448）で、今までの大きさのまま入る
			expect(KoteiFuda.compactDetailOf(input)).toBe("Allied 120/120")
			local kumi = KoteiFuda.kumiOf(input, true, eigoHaba)
			expect(kumi.detail).toEqual({ x = 4, y = 20, width = 124, height = 16 })
			expect(kumi.detailSize).toBe(KoteiFuda.MOJI)
			expect(kumi.detailFits).toBe(true)
			-- 文の幅を 1.43 倍に広く測ると（長い訳の代わり）、読める下限の 12 でも入らず、KAGEN の 11 で止まる
			local function hiroku(text: string, size: number): number
				return eigoHaba(text, size) * 1.43
			end
			expect(maeNoDetailSize(input) >= MIN_TEXT).toBe(true)
			local nagai = KoteiFuda.kumiOf(input, true, hiroku)
			expect(nagai.detail).toEqual({ x = 4, y = 20, width = 124, height = 16 })
			expect(math.ceil(hiroku(KoteiFuda.compactDetailOf(input), MIN_TEXT)) > 124).toBe(true)
			expect(nagai.detailSize).toBe(KoteiFuda.KAGEN)
			expect(nagai.detailFits).toBe(true)
			-- それより広い文は KAGEN のままはみ出す（fits false）
			local hamidasu = KoteiFuda.kumiOf(input, true, function(text: string, size: number): number
				return eigoHaba(text, size) * 2
			end)
			expect(hamidasu.detailSize).toBe(KoteiFuda.KAGEN)
			expect(hamidasu.detailFits).toBe(false)
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)

test(
	"英語の拠点の名前と省スペース版の2行目は、どのステージでも下限 KAGEN までに入る（#448。入らない訳は短くする）",
	function()
		local inner = KoteiFuda.COMPACT.width - KoteiFuda.COMPACT.paddingX * 2
		Moji.setGengo("en")
		local ok, err = pcall(function()
			local count = 0
			for _, haichi in Haichi.definitions do
				for _, entry in haichi.kyoten do
					local name = Haichi.kyotenNameOf(entry)
					for _, gun in Gun.list do
						local maxTaikyu = Kyoten.new(entry.id, entry.honjin, gun, nil, haichi.stageId).taikyu
						local input = inputOf(info(entry.id, name, gun, maxTaikyu, maxTaikyu, false), false)
						expect(input.title).toBe(name)
						count += 1
						-- 状態の札の無い省スペース版の名前の欄（124）に、KAGEN までで入る
						local kumi = KoteiFuda.kumiOf(input, true, eigoHaba)
						checkKumi(kumi, input, `英語 省スペース版 {haichi.stageId} {entry.id} {gun}`, eigoHaba)
						if not kumi.titleFits then
							error(
								`{haichi.stageId} {entry.id}: 名前「{name}」が {KoteiFuda.KAGEN} でも入らない`
							)
						end
						if not kumi.detailFits then
							error(
								`{haichi.stageId} {entry.id}: 2行目「{KoteiFuda.compactDetailOf(input)}」が入らない`
							)
						end
						-- 通常の固定札の名前は縮めずに入る
						local tsujo = KoteiFuda.kumiOf(input, false, eigoHaba)
						checkKumi(tsujo, input, `英語 通常 {haichi.stageId} {entry.id} {gun}`, eigoHaba)
						expect(tsujo.titleFits).toBe(true)
						expect(tsujo.titleSize >= KoteiFuda.MOJI).toBe(true)
					end
				end
			end
			expect(count > 50).toBe(true)
			-- スマホ幅で切れていた連合の本陣は、MOJI では入らず、末尾を省かずに縮めて入る
			local rengo = inputOf(info("RengoJin", "Alliance Main Camp", "Mikatagun", 120, 120, false), false)
			local kumi = KoteiFuda.kumiOf(rengo, true, eigoHaba)
			expect(eigoHaba("Alliance Main Camp", KoteiFuda.MOJI) > inner).toBe(true)
			expect(kumi.titleFits).toBe(true)
			expect(kumi.titleSize < KoteiFuda.MOJI).toBe(true)
			expect(kumi.titleSize >= KoteiFuda.KAGEN).toBe(true)
			expect(kumi.detailSize >= KoteiFuda.KAGEN).toBe(true)
		end)
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)
