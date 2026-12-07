--!strict
-- 画面の文字を、言語ごとの表からキーで引く入口（#391）。Roblox の API は使わない。
--
-- | 何を決めるか | 口 | 中身 |
-- |---|---|---|
-- | 言語 | gengoOf | 上書き（窓口の SetGengo が Player の Attribute の Gengo に書く "ja"・"en"）があればそれ。無ければ Roblox の言語が日本語なら ja、それ以外は en |
-- | 文 | hiku・get | キーで表を引き、`{name}` の形の差込を埋める。get は今の言語（setGengo）で引く |
-- | 表 | setHyo | 「言語とキー → 文」を返す口（Hyo）。既定は自前の表（MojiHyo）。LocalizationTable に替えるときは、この口だけを差し替える |
--
-- - キーは docs/i18n の「ID（仮）」の形（`画面.部品` か `データ.ID.項目`。例 `Result.Headline.Victory`）
-- - 差込は名前で埋めるので、日本語と英語で語順が違ってよい（`第{order}ステージ` と `Stage {order}`）。渡されなかった名前は `{name}` のまま残す
-- - 表に無いキーは、英語の表 → 日本語の表 → キーそのもの の順で落とし、warn を 1 回だけ出す（画面を空にしない）
-- - 今の言語の既定は ja。決めるのはクライアントの GengoKanri だけで、サーバーと Lune のテストは ja のまま。
--   サーバーは人ごとに言語が違うので get で文を組まず、キーと差込の値を送る（docs/i18n/README.md の「文を引く入口」）
-- - 言語で分けるのはここだけ。ステージや画面ごとの分岐を書かない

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

-- 表を引く口を替える（nil で自前の表に戻す）
function Moji.setHyo(hyo: Hyo?)
	hyoIma = hyo or kiteiHyo
end

-- warn の口を替える（nil で標準の warn に戻す。テスト用）
function Moji.setWarn(fn: ((string) -> ())?)
	warnIma = fn or kiteiWarn
end

-- warn を出したキーの覚えを捨てる（テスト用）
function Moji.wasureru()
	table.clear(dashita)
end

local function ichidoWarn(key: string, message: string)
	if dashita[key] then
		return
	end
	dashita[key] = true
	warnIma(message)
end

-- 文の `{name}` を vars の値で埋める。渡されなかった名前は `{name}` のまま残す
function Moji.sashikomu(bun: string, vars: Vars?): string
	if not vars then
		return bun
	end
	-- 置き換えは関数で返す（値の中の % を gsub の記号として読ませない）。nil を返した所は元のまま残る
	return (
		string.gsub(bun, "{([%w_]+)}", function(name: string): string?
			local value = vars[name]
			return if value ~= nil then tostring(value) else nil
		end)
	)
end

-- その言語でキーの文を引き、差込を埋める。表に無いキーは 英語の表 → 日本語の表 → キーそのもの の順で落とす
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
		ichidoWarn(key, `Moji: {key} がどの表にも無いので、キーをそのまま出す`)
		bun = key
	end
	return Moji.sashikomu(bun :: string, vars)
end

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
