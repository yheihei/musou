--!strict
-- 画面の文字を、言語ごとの表からキーで引く入口（#391）。Roblox の API は使わない。
--
-- | 何を決めるか | 口 | 中身 |
-- |---|---|---|
-- | 言語 | gengoOf | 上書き（窓口の SetGengo が Player の Attribute の Gengo に書く "ja"・"en"）があればそれ。無ければ Roblox の言語が日本語なら ja、それ以外は en |
-- | 文 | hiku・get | キーで表を引き、`{name}` の形の差込を埋める。get は今の言語（setGengo）で引く |
-- | 表 | setHyo | 「言語とキー → 文」を返す口（Hyo）。既定は自前の表（MojiHyo）。LocalizationTable に替えるときは、この口だけを差し替える |
-- | 送る文 | fugo・toku | サーバーが「キーと差込の値」を 1 つの文字列（符号）にして、今ある Attribute・Remote の文字列の欄で送る。クライアントが toku で今の言語の文に組む（#392） |
--
-- - キーは docs/i18n の「ID（仮）」の形（`画面.部品` か `データ.ID.項目`。例 `Result.Headline.Victory`）
-- - 差込は名前で埋めるので、日本語と英語で語順が違ってよい（`第{order}ステージ` と `Stage {order}`）。渡されなかった名前は `{name}` のまま残す
-- - 表に無いキーは、英語の表 → 日本語の表 → キーそのもの の順で落とし、warn を 1 回だけ出す（画面を空にしない）
-- - 今の言語の既定は ja。決めるのはクライアントの GengoKanri だけで、サーバーと Lune のテストは ja のまま。
--   サーバーは人ごとに言語が違うので get で文を組まず、キーと差込の値を送る（docs/i18n/README.md の「文を引く入口」）
-- - 言語で分けるのはここだけ。ステージや画面ごとの分岐を書かない
-- - 符号は `@{キー|名前=値|名前=値}` の形（印字できる ASCII。窓口やログでそのまま読める）。値に符号を入れてよい（「{上忍}の増援」の上忍の名前）。
--   符号でない文字列（プレイヤーの名前・数・もう組んだ文）は toku がそのまま返すので、送る側が符号に替えた欄は、読む側で必ず toku を通す。
--   差込の値に渡した符号は hiku・get が同じ言語で解くので、文を組む側は toku を呼ばなくてよい
-- - 差込の `kawari` は、キーがどの表にも無いときに出す文（データの名前。表に行の無い人物や拠点を、キーでなく元の名前で出す）

local MojiHyo = require("./MojiHyo")

local Moji = {}

export type Gengo = "ja" | "en"
-- 差込の値。数は tostring で書く
export type Vars = { [string]: string | number }
-- 表を引く口。その言語の表にキーが無ければ nil を返す（落とし方は hiku が決める）
export type Hyo = {
	hiku: (gengo: Gengo, key: string) -> string?,
}
-- 自前の表の形（MojiHyo。言語 → キー → 文）
export type Data = { [string]: { [string]: string } }

-- 窓口の SetGengo が書く Player の Attribute（"ja"・"en"。無ければ Roblox の言語で決める）
Moji.ATTRIBUTE = "Gengo"

-- 今の言語の既定（決める前の言語。サーバーと Lune のテストはこのまま）
Moji.KITEI = "ja" :: Gengo

-- 表に無いキーを落とす順（その言語の表の後）
local OTOSHI: { Gengo } = { "en", "ja" }

-- 窓口の言語の指定を読む。ja・en・auto（大文字と小文字は問わない）。それ以外は nil
function Moji.parseUwagaki(value: unknown): (Gengo | "auto")?
	if type(value) ~= "string" then
		return nil
	end
	local lower = string.lower(value)
	if lower == "ja" or lower == "en" or lower == "auto" then
		return lower :: any
	end
	return nil
end

-- ロケール（"ja-jp"・"ja_JP"・"ja" など）が日本語か
local function nihongoKa(localeId: unknown): boolean
	if type(localeId) ~= "string" then
		return false
	end
	local lower = string.lower(localeId)
	return lower == "ja" or string.sub(lower, 1, 3) == "ja-" or string.sub(lower, 1, 3) == "ja_"
end

-- 言語を決める。上書き（"ja"・"en"）があればそれ。無ければ（nil・"auto"・読めない値）ロケールが日本語なら ja、それ以外は en
function Moji.gengoOf(localeId: unknown, uwagaki: unknown): Gengo
	local shitei = Moji.parseUwagaki(uwagaki)
	if shitei == "ja" or shitei == "en" then
		return shitei
	end
	return if nihongoKa(localeId) then "ja" else "en"
end

-- 自前の表（言語 → キー → 文）から、表を引く口を作る
function Moji.jimaeOf(data: Data): Hyo
	return {
		hiku = function(gengo: Gengo, key: string): string?
			local hyo = data[gengo]
			return if hyo then hyo[key] else nil
		end,
	}
end

local kiteiHyo: Hyo = Moji.jimaeOf(MojiHyo)
local hyoIma: Hyo = kiteiHyo
local gengoIma: Gengo = Moji.KITEI
local kiteiWarn: (string) -> () = warn
local warnIma: (string) -> () = kiteiWarn
-- warn を出したキー（同じキーで何度も出さない）
local dashita: { [string]: boolean } = {}

-- 解いた符号の覚え（言語 → 符号 → 文）。名札やミニマップは同じ名前の符号を描き直すたびに解くので、読み直さない。
-- 表を替えたら捨てる。数が OBOE_MAX を超えたら捨てて覚え直す
local OBOE_MAX = 512
local oboe: { [string]: { [string]: string } } = {}
local oboeKazu = 0

local function oboeSuteru()
	table.clear(oboe)
	oboeKazu = 0
end

-- 表を引く口を替える（nil で自前の表に戻す）
function Moji.setHyo(hyo: Hyo?)
	hyoIma = hyo or kiteiHyo
	oboeSuteru()
end

-- warn の口を替える（nil で標準の warn に戻す。テスト用）
function Moji.setWarn(fn: ((string) -> ())?)
	warnIma = fn or kiteiWarn
end

-- warn を出したキーの覚えを捨てる（テスト用）
function Moji.wasureru()
	table.clear(dashita)
	oboeSuteru()
end

local function ichidoWarn(key: string, message: string)
	if dashita[key] then
		return
	end
	dashita[key] = true
	warnIma(message)
end

-- 符号（サーバーが送る「キーと差込の値」）の頭と、区切りと、値の中の区切りを逃がす字
local FUGO_ATAMA = "@{"
local FUGO_OWARI = "}"
local FUGO_KUGIRI = "|"
local FUGO_NIGASHI = "\\"

-- 符号か（頭が `@{` の文字列）
function Moji.fugoKa(value: unknown): boolean
	return type(value) == "string" and string.sub(value, 1, #FUGO_ATAMA) == FUGO_ATAMA
end

-- 符号でない値の中の、区切りや符号の頭に読まれる字（\\ | } @）を逃がす
local function nigasu(value: string): string
	return (string.gsub(value, "[\\|}@]", function(ji: string): string
		return FUGO_NIGASHI .. ji
	end))
end

-- キーと差込の値を 1 つの文字列（符号）にする。サーバーが、今ある Attribute・Remote の文字列の欄で送る。
-- 差込は名前の順に並べる（同じ中身なら同じ符号になり、Attribute を書き直さない）。値が符号なら、そのまま入れる
function Moji.fugo(key: string, vars: Vars?): string
	local parts: { string } = { key }
	if vars then
		local names: { string } = {}
		for name in vars do
			table.insert(names, name)
		end
		table.sort(names)
		for _, name in names do
			local value = vars[name]
			local text = if type(value) == "string" and Moji.fugoKa(value) then value else nigasu(tostring(value))
			table.insert(parts, `{name}={text}`)
		end
	end
	return FUGO_ATAMA .. table.concat(parts, FUGO_KUGIRI) .. FUGO_OWARI
end

-- 符号を読む。start は頭の `@{` の位置。返すのは キー・差込の値・符号の次の位置。形が違えば nil
local function yomuFugo(text: string, start: number): (string?, Vars?, number?)
	local i = start + #FUGO_ATAMA
	local nagasa = #text
	-- 区切り（| か }）までを読む。値の中の符号は、対の } までをそのまま写す
	local function yomuAtai(): string?
		local buf: { string } = {}
		while i <= nagasa do
			local ji = string.sub(text, i, i)
			if ji == FUGO_NIGASHI then
				table.insert(buf, string.sub(text, i + 1, i + 1))
				i += 2
			elseif ji == FUGO_KUGIRI or ji == FUGO_OWARI then
				return table.concat(buf)
			elseif string.sub(text, i, i + #FUGO_ATAMA - 1) == FUGO_ATAMA then
				local _, _, tsugi = yomuFugo(text, i)
				if not tsugi then
					return nil
				end
				table.insert(buf, string.sub(text, i, tsugi - 1))
				i = tsugi
			else
				table.insert(buf, ji)
				i += 1
			end
		end
		return nil
	end
	local key = yomuAtai()
	if not key then
		return nil, nil, nil
	end
	local vars: Vars = {}
	while string.sub(text, i, i) == FUGO_KUGIRI do
		i += 1
		local wake = string.find(text, "=", i, true)
		if not wake then
			return nil, nil, nil
		end
		local name = string.sub(text, i, wake - 1)
		i = wake + 1
		local value = yomuAtai()
		if not value then
			return nil, nil, nil
		end
		vars[name] = value
	end
	if string.sub(text, i, i) ~= FUGO_OWARI then
		return nil, nil, nil
	end
	return key, vars, i + 1
end

-- 文の `{name}` を vars の値で埋める。渡されなかった名前は `{name}` のまま残す。値が符号なら gengo（無ければ今の言語）で解く
function Moji.sashikomu(bun: string, vars: Vars?, gengo: Gengo?): string
	if not vars then
		return bun
	end
	-- 置き換えは関数で返す（値の中の % を gsub の記号として読ませない）。nil を返した所は元のまま残る
	return (
		string.gsub(bun, "{([%w_]+)}", function(name: string): string?
			local value = vars[name]
			if value == nil then
				return nil
			end
			return if Moji.fugoKa(value) then Moji.toku(value :: string, gengo) else tostring(value)
		end)
	)
end

-- キーが自前の表か差し替えた口のどれかの言語にあるか
function Moji.aru(key: string): boolean
	return hyoIma.hiku("ja", key) ~= nil or hyoIma.hiku("en", key) ~= nil
end

-- その言語でキーの文を引き、差込を埋める。表に無いキーは 英語の表 → 日本語の表 → 差込の kawari → キーそのもの の順で落とす
function Moji.hiku(gengo: Gengo, key: string, vars: Vars?): string
	local bun = hyoIma.hiku(gengo, key)
	if bun == nil then
		for _, kawari in OTOSHI do
			if kawari ~= gengo then
				bun = hyoIma.hiku(kawari, key)
				if bun ~= nil then
					ichidoWarn(key, `Moji: {key} が {gengo} の表に無いので、{kawari} の文を出す`)
					break
				end
			end
		end
	end
	if bun == nil then
		local kawari = if vars then vars.kawari else nil
		if kawari ~= nil then
			-- データの名前（表に行の無い人物や拠点）。日本語の画面は今までどおりなので、ほかの言語の時だけ知らせる
			if gengo ~= Moji.KITEI then
				ichidoWarn(key, `Moji: {key} がどの表にも無いので、元の名前を出す`)
			end
			return if Moji.fugoKa(kawari) then Moji.toku(kawari :: string, gengo) else tostring(kawari)
		end
		ichidoWarn(key, `Moji: {key} がどの表にも無いので、キーをそのまま出す`)
		bun = key
	end
	return Moji.sashikomu(bun :: string, vars, gengo)
end

-- 符号を、その言語（無ければ今の言語）の文に組む。符号でない文字列はそのまま返す（プレイヤーの名前・数・もう組んだ文）。
-- 形の壊れた符号も、そのまま返す（画面を空にしない）
function Moji.toku(value: string, gengo: Gengo?): string
	if not Moji.fugoKa(value) then
		return value
	end
	local kotoba = gengo or gengoIma
	local hyo = oboe[kotoba]
	local oboeta = if hyo then hyo[value] else nil
	if oboeta ~= nil then
		return oboeta
	end
	local key, vars, tsugi = yomuFugo(value, 1)
	if not key or tsugi ~= #value + 1 then
		ichidoWarn(value, `Moji: 符号 {value} の形が違うので、そのまま出す`)
		return value
	end
	local bun = Moji.hiku(kotoba, key, vars)
	if oboeKazu >= OBOE_MAX then
		oboeSuteru()
	end
	local saki = oboe[kotoba]
	if not saki then
		saki = {}
		oboe[kotoba] = saki
	end
	saki[value] = bun
	oboeKazu += 1
	return bun
end

-- 符号かもしれない値（Attribute・Remote の欄）を文に組む。文字列でなければ nil
function Moji.tokuMoshi(value: unknown, gengo: Gengo?): string?
	return if type(value) == "string" then Moji.toku(value, gengo) else nil
end

-- データの名前を引く。キーが表にあればその言語の文、無ければ kawari（データに書いた名前）
function Moji.namae(key: string, kawari: string): string
	return Moji.hiku(gengoIma, key, { kawari = kawari })
end

-- データの名前の符号（サーバーが送る）。読む側の表にキーが無ければ kawari を出す
function Moji.namaeFugo(key: string, kawari: string): string
	return Moji.fugo(key, { kawari = kawari })
end

-- 「名前 → キー」の表から、読むたびに今の言語で引く表を作る。日本語の文を並べていた表（理由 → 文 など）を、形を変えずに
-- キーへ替える用。引き方は今までと同じ（`hyo[name]`・`hyo.Name`・`for name, bun in hyo do`。表に無い名前は nil）。
-- `pairs`・`next` では回せない（`for … in hyo do` で回す）。並び（1, 2, 3…）を渡すと、その順に回り、`#hyo` で数が読める
function Moji.hyoOf<K>(keys: { [K]: string }): { [K]: string }
	local kazu = #(keys :: any)
	local hyo = setmetatable({}, {
		__index = function(_, name: any): string?
			local key = (keys :: any)[name]
			return if key ~= nil then Moji.get(key) else nil
		end,
		__len = function(): number
			return kazu
		end,
		__iter = function()
			if kazu > 0 then
				local i = 0
				return function(): (number?, string?)
					i += 1
					if i > kazu then
						return nil, nil
					end
					return i, Moji.get((keys :: any)[i])
				end
			end
			local name: any = nil
			return function(): (any, string?)
				local key: string?
				name, key = next(keys :: any, name)
				if name == nil then
					return nil, nil
				end
				return name, Moji.get(key :: string)
			end
		end,
	})
	return hyo :: any
end

-- サーバーが作って全員に見せる札（BillboardGui の TextLabel）の文。サーバーは Text に日本語を書いたうえで、
-- この Attribute に符号（か、そのまま出す文字列）を書いて FUDA_TAG を付ける。クライアントの GengoKanri が今の言語で Text を書く
Moji.FUDA_TAG = "MojiFuda"
Moji.FUDA_ATTRIBUTE = "Moji"

-- 今の言語
function Moji.gengo(): Gengo
	return gengoIma
end

-- 今の言語を決める。変わったら true を返す（決めるのはクライアントの GengoKanri）
function Moji.setGengo(gengo: Gengo): boolean
	if gengo == gengoIma then
		return false
	end
	gengoIma = gengo
	return true
end

-- 今の言語でキーの文を引く。画面に出す時に呼ぶ（モジュールの定数に入れておくと、言語が決まる前の文が残る）
function Moji.get(key: string, vars: Vars?): string
	return Moji.hiku(gengoIma, key, vars)
end

return Moji
