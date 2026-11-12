--!strict
-- 会話の枠に収まらない文の分割。Roblox の API は使わない。
-- #125・#126 の PM判断 2026-11-12 17:21（スマホの会話を右上へ小さく置く。「収まらない文は自然な区切りで分割し、全文・順序を保ち、
-- 各部分を読める時間にする」「クリップや省略記号で台本を落とさない」）。
--
-- - wakeru は、文を枠に収まる部分へ前から順に分ける。収まるかは呼ぶ側が測って答える（hairu。KaiwaMado は TextService で測る）。
--   部分の数は収まる限り詰めたときの数のままで（区切りで分けるためなら1つまで増やす）、分ける場所は、残りを等分する位置に
--   近い、文の終わり（。！？…）→ 読点・空白 → どこでも、の順に選ぶ。行頭に置けない文字（句読点・閉じ括弧・小さい仮名・長音）の前、開き括弧の後、英単語と数字の途中では
--   分けない（ほかに場所が無いときだけ、収まる限りの場所で分ける）。文字は足さず、削らない（分けた場所の空白だけを落とす）
-- - jikanOf は、文を出しておく秒数を、部分を読む秒数の目安（BubunJikan + 文字の数 × BubunPerChar）の比で分ける。yuka を渡すと、
--   目安より短くなる文は目安まで延ばす（合計が延びる）。渡さなければ合計は変えない
-- - banOf は、分け直した後に、前に出していた部分の先頭の文字がどの部分にあるかを返す（画面の大きさが変わったときに続きから出す）
-- - 値は Config.luau の KaiwaWaku 節

local Config = require("./Config")

local KaiwaBunkatsu = {}

-- 文の終わり（ここで分けるのを一番に選ぶ）
local OWARI = "。！？!?…‥"
-- 読点など（文の終わりが無ければここで分ける）
local TOTEN = "、，,；;：:"
-- 部分の先頭に置けない文字
local GYOTO_KINSHI =
	"。、，,.！？!?…‥」』）)］]】〉》〕｝}ー～〜・：；:;ぁぃぅぇぉっゃゅょゎァィゥェォッャュョヮ々ゝゞ"
-- 部分の末尾に置けない文字
local GYOMATSU_KINSHI = "「『（(［[【〈《〔｛{"
-- 閉じ括弧（文の終わりの後に続いていれば、まとめて文の終わりとみなす）
local TOJI = "」』）)］]】〉》〕｝}"

-- 文の途中で分けないために、1つの文で部分の数を増やしてよい回数
local FUYASU_MAX = 1

local function setOf(chars: string): { [number]: boolean }
	local set = {}
	for _, code in utf8.codes(chars) do
		set[code] = true
	end
	return set
end

local owari = setOf(OWARI)
local toten = setOf(TOTEN)
local gyotoKinshi = setOf(GYOTO_KINSHI)
local gyomatsuKinshi = setOf(GYOMATSU_KINSHI)
local toji = setOf(TOJI)

local function isKuhaku(code: number): boolean
	return code == 0x20 or code == 0x3000 or code == 0x0A
end

-- 前の文字に付く文字（結合文字・濁点・異体字セレクタ・ゼロ幅接合子）。前の文字と離さない
local function isTsuku(code: number): boolean
	return (code >= 0x300 and code <= 0x36F)
		or code == 0x3099
		or code == 0x309A
		or code == 0x200D
		or (code >= 0xFE00 and code <= 0xFE0F)
end

-- 英単語と数字を作る文字（途中で分けない）
local function isEiji(code: number): boolean
	return (code >= 0x30 and code <= 0x39)
		or (code >= 0x41 and code <= 0x5A)
		or (code >= 0x61 and code <= 0x7A)
		or code == 0x27
		or code == 0x2D
		or (code >= 0xC0 and code <= 0x24F)
end

-- codes の i 文字目の後で分ける場所の格。3 は文の終わり、2 は読点か空白、1 はどこでも、0 は分けない
local function kakuOf(codes: { number }, i: number): number
	local ima = codes[i]
	local tsugi = codes[i + 1]
	if tsugi == nil then
		return 3
	end
	if gyotoKinshi[tsugi] or isTsuku(tsugi) or tsugi == 0x200D or ima == 0x200D or gyomatsuKinshi[ima] then
		return 0
	end
	if isEiji(ima) and isEiji(tsugi) then
		return 0
	end
	-- 閉じ括弧は、その前の文字の格を引き継ぐ（「…！」の後は文の終わり）
	local moto = i
	while moto > 1 and toji[codes[moto]] do
		moto -= 1
	end
	local motoCode = codes[moto]
	if owari[motoCode] then
		return 3
	end
	-- 英語のピリオドは、後ろが空白のときと、続けて打った三点リーダー（...）のときだけ文の終わり
	if motoCode == 0x2E and (isKuhaku(tsugi) or (moto > 1 and codes[moto - 1] == 0x2E)) then
		return 3
	end
	if toten[motoCode] or isKuhaku(ima) or isKuhaku(tsugi) then
		return 2
	end
	return 1
end

local function codesOf(text: string): { number }
	local codes = {}
	for _, code in utf8.codes(text) do
		table.insert(codes, code)
	end
	return codes
end

local function stringOf(codes: { number }, from: number, to: number): string
	local parts = table.create(math.max(to - from + 1, 0))
	for i = from, to do
		table.insert(parts, utf8.char(codes[i]))
	end
	return table.concat(parts)
end

-- 文 text を、hairu が true を返す部分へ前から順に分ける。全部が収まれば1つ。hairu は、文の先頭からの部分が長くなるほど
-- 収まりにくくなる判断（枠の行数に収まるか）を渡す。1文字も収まらない枠でも、1文字ずつは進める。
-- 部分の数は、収まる限り詰めたときの数のままにし、その中で、残りを等分する位置に近い場所を、文の終わり → 読点・空白の順に
-- 選ぶ（短い切れ端を作らない）。区切りが無ければ、1つの文につき FUYASU_MAX 回まで部分の数を1つ増やして区切りを探し、
-- それでも無ければ等分に近いどこかで分ける
function KaiwaBunkatsu.wakeru(text: string, hairu: (string) -> boolean): { string }
	if text == "" or hairu(text) then
		return { text }
	end
	local codes = codesOf(text)
	local total = #codes

	-- from 文字目から始めて収まる一番後ろの文字（二分探索。1文字も収まらなくても from）
	local saidaiCache: { [number]: number } = {}
	local function saidaiOf(from: number): number
		local cached = saidaiCache[from]
		if cached then
			return cached
		end
		local saidai = from
		if hairu(stringOf(codes, from, total)) then
			saidai = total
		else
			local lo, hi = from + 1, total - 1
			while lo <= hi do
				local mid = (lo + hi) // 2
				if hairu(stringOf(codes, from, mid)) then
					saidai = mid
					lo = mid + 1
				else
					hi = mid - 1
				end
			end
		end
		saidaiCache[from] = saidai
		return saidai
	end

	-- 部分の先頭の空白を飛ばした位置
	local function sentoOf(from: number): number
		while from <= total and isKuhaku(codes[from]) do
			from += 1
		end
		return from
	end

	-- from 文字目からを、収まる限り詰めて分けたときの部分の数
	local kazuCache: { [number]: number } = {}
	local function kazuOf(from: number): number
		local hajime = sentoOf(from)
		if hajime > total then
			return 0
		end
		local cached = kazuCache[hajime]
		if cached then
			return cached
		end
		local kazu = 1 + kazuOf(saidaiOf(hajime) + 1)
		kazuCache[hajime] = kazu
		return kazu
	end

	local result = {}
	local from = sentoOf(1)
	-- 文の終わりか読点で分けるために、部分の数を増やしてよい残りの数
	local yutori = FUYASU_MAX
	while from <= total do
		local saidai = saidaiOf(from)
		local basho = saidai
		if saidai < total then
			local nokoriKazu = kazuOf(from)
			-- 残りを等分する位置
			local mato = math.min(from + math.ceil((total - from + 1) / nokoriKazu) - 1, saidai)
			-- 格 kaku（1 はどこでも）の場所のうち、残りの部分の数が fuyasu だけ増えるまでで、等分の位置に一番近い場所
			local function erabu(kaku: number, fuyasu: number): number?
				local erabi: number? = nil
				local chikai = math.huge
				for i = saidai, from, -1 do
					local hanare = math.abs(i - mato)
					if
						hanare < chikai
						and (if kaku == 1 then kakuOf(codes, i) >= 1 else kakuOf(codes, i) == kaku)
						and 1 + kazuOf(i + 1) <= nokoriKazu + fuyasu
					then
						chikai = hanare
						erabi = i
					end
				end
				return erabi
			end
			local erabi = erabu(3, 0) or erabu(2, 0)
			if not erabi and yutori > 0 then
				erabi = erabu(3, 1) or erabu(2, 1)
				if erabi then
					yutori -= 1
				end
			end
			basho = erabi or erabu(1, 0) or saidai
		end
		-- 部分の末尾の空白は落とす
		local matsu = basho
		while matsu > from and isKuhaku(codes[matsu]) do
			matsu -= 1
		end
		table.insert(result, stringOf(codes, from, matsu))
		from = sentoOf(basho + 1)
	end
	if #result == 0 then
		return { text }
	end
	return result
end

-- 文字の数（日本語の1文字を1と数える）
local function nagasaOf(text: string): number
	return utf8.len(text) or #text
end

-- 文を出しておく秒数 zentai を、部分 bubun へ分けた秒数の並び。部分1つを読む秒数の目安（BubunJikan + 文字の数 × BubunPerChar。
-- 短い部分にも目を移す間を取る）の比で分けるので、合計は zentai のまま。yuka が true なら、目安より短くなる文は目安まで延ばす
-- （合計が延びる）。1つだけの文は zentai のまま
function KaiwaBunkatsu.jikanOf(
	zentai: number,
	bubun: { string },
	yuka: boolean?,
	params: Config.KaiwaWakuSection?
): { number }
	local p = params or Config.KaiwaWaku
	if #bubun <= 1 then
		return { zentai }
	end
	local meyasu = table.create(#bubun)
	local goukei = 0
	for _, bun in bubun do
		local byo = p.BubunJikan + nagasaOf(bun) * p.BubunPerChar
		table.insert(meyasu, byo)
		goukei += byo
	end
	if (yuka and zentai < goukei) or goukei <= 0 then
		return meyasu
	end
	local result = table.create(#bubun)
	for _, byo in meyasu do
		table.insert(result, zentai * byo / goukei)
	end
	return result
end

-- 文の先頭から数えて moji 文字目（0 から。空白は数えない）がある部分の番号。分け直した後に続きから出すのに使う
function KaiwaBunkatsu.banOf(bubun: { string }, moji: number): number
	local saki = 0
	for ban, bun in bubun do
		saki += KaiwaBunkatsu.mojiKazuOf(bun)
		if moji < saki then
			return ban
		end
	end
	return math.max(#bubun, 1)
end

-- 空白を除いた文字の数（分けた場所で落とした空白を数えないので、分け方が変わっても同じ文字を指せる）
function KaiwaBunkatsu.mojiKazuOf(text: string): number
	local kazu = 0
	for _, code in utf8.codes(text) do
		if not isKuhaku(code) then
			kazu += 1
		end
	end
	return kazu
end

-- 部分 ban の先頭の文字が、文の先頭から数えて何文字目か（0 から。空白は数えない）
function KaiwaBunkatsu.sentoOf(bubun: { string }, ban: number): number
	local saki = 0
	for i = 1, math.min(ban - 1, #bubun) do
		saki += KaiwaBunkatsu.mojiKazuOf(bubun[i])
	end
	return saki
end

return KaiwaBunkatsu
