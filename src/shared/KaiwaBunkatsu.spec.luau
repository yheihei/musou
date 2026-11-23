--!strict
local Config = require("./Config")
local EventScenes = require("./EventScenes")
local KaiwaBunkatsu = require("./KaiwaBunkatsu")
local KaiwaWaku = require("./KaiwaWaku")
local Serifu = require("./Serifu")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local P = Config.KaiwaWaku
-- 台本の文の数の下限（集め方が壊れて、何も検査しないまま通るのを防ぐ）
local KAZU_MIN = 50

-- 文字の大きさ 20 で、幅 haba の欄に gyo 行で収まるかの仮の測り方。全角は 20、半角は 11 の幅で、行の端で折り返す
-- （半角の単語は途中で折り返さない）
local function hairuOf(haba: number, gyo: number): (string) -> boolean
	return function(text: string): boolean
		local lines = 1
		local x = 0
		local word = 0
		for _, code in utf8.codes(text) do
			local w = if code < 0x80 then 11 else 20
			-- 続いている半角の単語の幅
			word = if code < 0x80 and code ~= 0x20 then word + w else 0
			if x + w > haba then
				lines += 1
				-- 半角の単語は、単語の先頭から次の行へ送る
				x = if code < 0x80 and code ~= 0x20 and word > w and word <= haba then word - w else 0
			end
			x += w
		end
		return lines <= gyo
	end
end

local function kuhakuNuki(text: string): string
	return (string.gsub(string.gsub(text, " ", ""), "　", ""))
end

local function tsunagu(bubun: { string }): string
	local nuki = {}
	for _, bun in bubun do
		table.insert(nuki, kuhakuNuki(bun))
	end
	return table.concat(nuki)
end

-- 台本の文をすべて集める（戦闘中の台詞と、イベントシーンの台詞）
local function zenbun(): { string }
	local list = {}
	for _, text in Serifu.definitions :: { [string]: string } do
		-- 台本の「間」（Serifu.maOf。文が空で、枠に出さない）は入れない
		if text ~= "" then
			table.insert(list, text)
		end
	end
	for _, scene in EventScenes.definitions do
		for _, step in (scene :: any).steps or {} do
			if step.kind == "Serifu" and type(step.text) == "string" then
				table.insert(list, step.text)
			end
			for _, sashikomi in step.sashikomi or {} do
				if type(sashikomi) == "table" and type(sashikomi.text) == "string" then
					table.insert(list, sashikomi.text)
				end
			end
		end
	end
	return list
end

test("KaiwaBunkatsu.wakeru: 収まる文は分けない", function()
	expect(KaiwaBunkatsu.wakeru("敵が来たぞ！", hairuOf(200, 2))).toEqual({ "敵が来たぞ！" })
	expect(KaiwaBunkatsu.wakeru("", hairuOf(200, 2))).toEqual({ "" })
end)

test("KaiwaBunkatsu.wakeru: 文の終わりで分け、文字を足さず削らず、順序を保つ", function()
	local text =
		"峠を越えてきた風魔の先陣は、すでに門前の近くまで迫っている。持ちこたえろ。"
	local bubun = KaiwaBunkatsu.wakeru(text, hairuOf(200, 2))
	expect(#bubun > 1).toBe(true)
	expect(table.concat(bubun)).toBe(text)
	-- 20 文字に収まる最後の読点で分ける（文の終わりは後ろ半分に無い）
	expect(bubun[1]).toBe("峠を越えてきた風魔の先陣は、")
	for _, bun in bubun do
		expect(hairuOf(200, 2)(bun)).toBe(true)
	end
end)

test("KaiwaBunkatsu.wakeru: 文の終わりがあれば、読点より先に選ぶ", function()
	local bubun = KaiwaBunkatsu.wakeru(
		"門が破られた！急げ、本陣へ戻って守りを固めるのだ",
		hairuOf(200, 1)
	)
	expect(bubun[1]).toBe("門が破られた！")
	expect(table.concat(bubun)).toBe("門が破られた！急げ、本陣へ戻って守りを固めるのだ")
end)

test(
	"KaiwaBunkatsu.wakeru: 閉じ括弧は文の終わりに付け、句読点・小さい仮名・長音を部分の先頭に置かない",
	function()
		local bubun = KaiwaBunkatsu.wakeru(
			"「ここは通さぬ！」と叫んで、門の前に立ちはだかった",
			hairuOf(180, 1)
		)
		expect(bubun[1]).toBe("「ここは通さぬ！」")
		-- 区切りの無い文は等分に近い場所で分けるが、行頭に置けない文字（小さい仮名・長音）の前では分けない
		local nashi = KaiwaBunkatsu.wakeru("あいうえおかきこっさしすせそたち", hairuOf(200, 1))
		expect(nashi).toEqual({ "あいうえおかきこっ", "さしすせそたち" })
		local choon = KaiwaBunkatsu.wakeru("あいうえおかきサーさしすせそたち", hairuOf(200, 1))
		expect(choon).toEqual({ "あいうえおかきサー", "さしすせそたち" })
	end
)

test(
	"KaiwaBunkatsu.wakeru: 部分の数を増やさずに等分に近い場所で分け、短い切れ端を作らない",
	function()
		-- 10 文字ずつ収まる欄に 11 文字。10 + 1 でなく、真ん中で分ける
		local bubun = KaiwaBunkatsu.wakeru("あいうえおかきくけこさ", hairuOf(200, 1))
		expect(bubun).toEqual({ "あいうえおか", "きくけこさ" })
		-- 文の終わりが前のほうにあっても、残りが1つに収まるならそこで分ける
		expect(KaiwaBunkatsu.wakeru("みな、追うな。これ以上の戦は無用！", hairuOf(163, 2))).toEqual({
			"みな、追うな。",
			"これ以上の戦は無用！",
		})
		-- 区切りで分けるためなら、部分の数を1つまで増やす
		local fuyasu = KaiwaBunkatsu.wakeru(
			"ああ。いうえおかきくけこさしすせそたちつてとなに",
			hairuOf(200, 2)
		)
		expect(#fuyasu).toBe(3)
		expect(fuyasu[1]).toBe("ああ。")
		expect(table.concat(fuyasu)).toBe("ああ。いうえおかきくけこさしすせそたちつてとなに")
		-- 続けて打った三点リーダー（...）は文の終わりとして分ける
		expect(
			KaiwaBunkatsu.wakeru(
				"なにを血迷ったことを...言いがかりだ！ そんなものは知らん！",
				hairuOf(207, 2)
			)
		).toEqual({
			"なにを血迷ったことを...",
			"言いがかりだ！ そんなものは知らん！",
		})
	end
)

test(
	"KaiwaBunkatsu.wakeru: 英語は単語の途中で分けず、分けた場所の空白だけを落とす",
	function()
		local text = "The Fuma vanguard has crossed the pass. Hold the gate until the commander arrives!"
		local bubun = KaiwaBunkatsu.wakeru(text, hairuOf(200, 2))
		expect(#bubun > 1).toBe(true)
		expect(table.concat(bubun, " ")).toBe(text)
		for _, bun in bubun do
			expect(string.sub(bun, 1, 1) ~= " " and string.sub(bun, -1) ~= " ").toBe(true)
		end
	end
)

test("KaiwaBunkatsu.wakeru: 1文字も収まらない欄でも、1文字ずつ進んで終わる", function()
	local bubun = KaiwaBunkatsu.wakeru("あいう", function(text: string): boolean
		return text == ""
	end)
	expect(bubun).toEqual({ "あ", "い", "う" })
end)

test(
	"KaiwaBunkatsu.wakeru: 台本のすべての文を、狭い欄（8文字×2行）でも広い欄でも、全文と順序を保って分ける",
	function()
		local failures = {}
		local saidai = 0
		for _, haba in { 163, 207, 244, 269 } do
			local hairu = hairuOf(haba, P.SumahoGyo)
			for _, text in zenbun() do
				local bubun = KaiwaBunkatsu.wakeru(text, hairu)
				saidai = math.max(saidai, #bubun)
				if tsunagu(bubun) ~= kuhakuNuki(text) then
					table.insert(failures, `{haba} {text}: 文が変わる`)
				end
				for _, bun in bubun do
					if bun == "" or not hairu(bun) then
						table.insert(failures, `{haba} {text}: 収まらない部分「{bun}」`)
					end
				end
			end
		end
		expect(failures).toEqual({})
		expect(#zenbun() >= KAZU_MIN).toBe(true)
		expect(saidai > 1).toBe(true)
	end
)

test(
	"KaiwaBunkatsu.jikanOf: 合計を変えずに読む秒数の目安の比で分け、yuka では目安まで延ばす",
	function()
		expect(KaiwaBunkatsu.jikanOf(6, { "あいうえお" })).toEqual({ 6 })
		expect(KaiwaBunkatsu.jikanOf(1, { "あいうえお" }, true)).toEqual({ 1 })
		local bubun = { "あいうえおかきくけこ", "さしすせそ" }
		local nagai = P.BubunJikan + 10 * P.BubunPerChar
		local mijikai = P.BubunJikan + 5 * P.BubunPerChar
		local jikan = KaiwaBunkatsu.jikanOf(6, bubun)
		expect(jikan[1] + jikan[2]).toBeNear(6, 1e-9)
		expect(jikan[1] / jikan[2]).toBeNear(nagai / mijikai, 1e-9)
		-- 短い部分にも目を移す間を取る（文字の数の比より長い）
		expect(jikan[2] > 6 * 5 / 15).toBe(true)
		-- 足りなければ目安まで延ばす。yuka を渡さなければ合計のまま
		local nobashi = KaiwaBunkatsu.jikanOf(3, bubun, true)
		expect(nobashi[1]).toBeNear(nagai, 1e-9)
		expect(nobashi[2]).toBeNear(mijikai, 1e-9)
		local sonomama = KaiwaBunkatsu.jikanOf(3, bubun)
		expect(sonomama[1] + sonomama[2]).toBeNear(3, 1e-9)
		-- 足りている文は延ばさない
		local tariru = KaiwaBunkatsu.jikanOf(12, bubun, true)
		expect(tariru[1] + tariru[2]).toBeNear(12, 1e-9)
	end
)

test(
	"KaiwaBunkatsu.banOf・sentoOf: 分け直しても、出していた部分の先頭の文字がある部分から続ける",
	function()
		local text =
			"峠を越えてきた風魔の先陣は、すでに門前の近くまで迫っている。持ちこたえろ。"
		local semai = KaiwaBunkatsu.wakeru(text, hairuOf(163, 2))
		local hiroi = KaiwaBunkatsu.wakeru(text, hairuOf(269, 2))
		expect(#semai > #hiroi).toBe(true)
		expect(KaiwaBunkatsu.sentoOf(semai, 1)).toBe(0)
		expect(KaiwaBunkatsu.banOf(hiroi, 0)).toBe(1)
		for ban = 1, #semai do
			local sento = KaiwaBunkatsu.sentoOf(semai, ban)
			local tsugi = KaiwaBunkatsu.banOf(hiroi, sento)
			-- 続きの部分は、出していた部分の先頭の文字を含む
			expect(sento >= KaiwaBunkatsu.sentoOf(hiroi, tsugi)).toBe(true)
			expect(sento < KaiwaBunkatsu.sentoOf(hiroi, tsugi) + KaiwaBunkatsu.mojiKazuOf(hiroi[tsugi])).toBe(true)
			-- 同じ分け方なら同じ番号
			expect(KaiwaBunkatsu.banOf(semai, sento)).toBe(ban)
		end
		-- 文の終わりを過ぎた位置は最後の部分
		expect(KaiwaBunkatsu.banOf(hiroi, 999)).toBe(#hiroi)
		expect(KaiwaBunkatsu.banOf({}, 0)).toBe(1)
	end
)

-- スマホの小さい画面のタッチの配置（安全な範囲 realWidth x realHeight。トップバー 58、左上に撃破数と秘計の枚 3 枚）の会話の枠
local function sumahoWakuOf(realWidth: number, realHeight: number): KaiwaWaku.Waku
	local layout = TouchLayout.compute(realWidth, realHeight, nil, true, false)
	local s = layout.scale
	local screens = TouchLayout.screensOf(layout.width, layout.height, nil, s)
	local function real(r: TouchLayout.Rect): KaiwaWaku.Rect
		return { x = r.x * s, y = r.y * s, width = r.width * s, height = r.height * s }
	end
	local saigo = layout.hikei[#layout.hikei]
	local hidari = screens.Gekihasu
	local fuda = layout.koteiFuda
	return KaiwaWaku.kihonOf({
		width = realWidth,
		height = realHeight,
		jokyo = real(screens.BattleStatus),
		minimap = real(screens.Minimap),
		hidariue = real({
			x = hidari.x,
			y = hidari.y,
			width = math.max(hidari.x + hidari.width, saigo.x + saigo.width) - hidari.x,
			height = saigo.y + saigo.height - hidari.y,
		}),
		hashi = 24 * s,
		sumaho = true,
		topbar = { height = 58, left = 0, right = realWidth },
		yokeru = if fuda then { real(fuda) } else nil,
	})
end

test(
	"スマホの幅 667（安全な範囲 667×317）の右上の枠は、顔なし・名前は独立した行・本文 20 のまま、通常の台詞がどれも 3 部分以内（戦闘の最長 31 字の Iga1B35 と、開始の最長 35 字は 3 部分。#125 の PM判断 2026-11-12）",
	function()
		local waku = sumahoWakuOf(667, 317)
		expect(waku.basho).toBe("Ue")
		-- 顔なし。本文と名前は 20 のまま、本文は枠の左から
		expect(waku.kaoNashi).toBe(true)
		expect(waku.moji).toBe(P.MojiMin)
		expect(waku.namae).toBe(P.MojiMin)
		expect(P.MojiMin).toBe(20)
		expect(KaiwaWaku.honbunHidariOf(waku, true)).toBe(waku.yohaku)
		-- 名前は本文と別の行（枠の中は、名前の行・間・本文 2 行）。名前を本文へ混ぜず、本文を 3 行にしない
		expect(waku.gyoMax).toBe(2)
		expect(waku.namaeTakasa >= waku.namae).toBe(true)
		local honbun = KaiwaWaku.honbunTakasaOf(waku, waku.moji) :: number
		expect(KaiwaWaku.takasaOf(waku, 0, waku.moji, true)).toBe(
			math.ceil(waku.namaeTakasa + P.NamaeAida + honbun + waku.yohaku + waku.yohakuShita)
		)
		-- 本文の欄は 1 行に全角 8 字（20 の文字で 160 以上 180 未満）
		local haba = KaiwaWaku.honbunHabaOf(waku, true)
		expect(haba >= 160 and haba < 180).toBe(true)
		local hairu = hairuOf(haba, waku.gyoMax :: number)
		-- 通常の台詞（戦闘中の台詞の Shiken で始まる試験用の文のほか）と、イベントシーンの台詞
		local saidai = { sento = 0, sentoMoji = 0, kaishi = 0, kaishiMoji = 0 }
		local kazu = 0
		local failures = {}
		local function miru(text: string): number
			local bubun = KaiwaBunkatsu.wakeru(text, hairu)
			kazu += 1
			if #bubun > 3 then
				table.insert(failures, `{#bubun} 部分: {text}`)
			end
			-- 文字と順序を保ち、どの部分も枠に収まる
			if tsunagu(bubun) ~= kuhakuNuki(text) then
				table.insert(failures, `文が変わる: {text}`)
			end
			-- 読む秒数の合計は変えず、戦闘中の台詞の部分はどれも読める目安以上
			local zentai = Serifu.lineTime(text)
			local goukei = 0
			for _, byo in KaiwaBunkatsu.jikanOf(zentai, bubun) do
				goukei += byo
			end
			if math.abs(goukei - zentai) > 1e-6 then
				table.insert(failures, `秒数が変わる: {text}`)
			end
			if #bubun > 1 then
				for index, byo in KaiwaBunkatsu.jikanOf(zentai, bubun, true) do
					local meyasu = P.BubunJikan + KaiwaBunkatsu.mojiKazuOf(bubun[index]) * P.BubunPerChar
					if byo < meyasu - 1e-6 then
						table.insert(failures, `読む秒数が足りない: {bubun[index]}`)
					end
				end
			end
			return #bubun
		end
		for key, text in Serifu.definitions :: { [string]: string } do
			if string.sub(key, 1, 6) ~= "Shiken" then
				local moji = Serifu.length(text)
				saidai.sento = math.max(saidai.sento, miru(text))
				saidai.sentoMoji = math.max(saidai.sentoMoji, moji)
			end
		end
		for _, scene in EventScenes.definitions do
			for _, step in (scene :: any).steps or {} do
				if step.kind == "Serifu" and type(step.text) == "string" then
					saidai.kaishi = math.max(saidai.kaishi, miru(step.text))
					saidai.kaishiMoji = math.max(saidai.kaishiMoji, Serifu.length(step.text))
				end
				for _, sashikomi in step.sashikomi or {} do
					if type(sashikomi) == "table" and type(sashikomi.text) == "string" then
						miru(sashikomi.text)
					end
				end
			end
		end
		expect(failures).toEqual({})
		expect(kazu >= KAZU_MIN).toBe(true)
		-- 戦闘の最長（Iga1B35 の 31 字）と開始の最長（35 字）は 3 部分
		local b35 = (Serifu.definitions :: { [string]: string }).Iga1B35
		expect(Serifu.length(b35) >= 31).toBe(true)
		expect(#KaiwaBunkatsu.wakeru(b35, hairu)).toBe(3)
		expect(saidai.sento).toBe(3)
		expect(saidai.kaishi).toBe(3)
		expect(saidai.kaishiMoji >= 35).toBe(true)
		-- 試験用の長い文（ShikenNagai の 67 字）は 3 部分を超える（通常の台詞には数えない）
		expect(#KaiwaBunkatsu.wakeru((Serifu.definitions :: { [string]: string }).ShikenNagai, hairu) > 3).toBe(true)
	end
)
