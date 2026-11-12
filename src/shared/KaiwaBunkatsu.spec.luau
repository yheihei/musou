--!strict
local Config = require("./Config")
local EventScenes = require("./EventScenes")
local KaiwaBunkatsu = require("./KaiwaBunkatsu")
local Serifu = require("./Serifu")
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
		table.insert(list, text)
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
