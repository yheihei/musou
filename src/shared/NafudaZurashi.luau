--!strict
-- 頭上の名札（上忍・首領の個体とプレイヤーのキャラクターの名前）が画面の上で重なるときの、名前の文字のずらし方と抑え方
-- （#119 の PM判断 10/21 21:18）。クライアントの NafudaZurashiController が自分の画面でだけ使う。
-- 動かすのは名札の名前の文字の行だけで、軍の色の体力バー・個体・名札の位置（BillboardGui）・AI や物理の位置は変えない。
-- 値は Config.luau の NafudaZurashi 節にある。Roblox の API は使わない。
--
-- 決め方（assign）
-- - 名札ごとに、ずらす前の名前の文字の枠（画面のピクセルの中心と幅・高さ）を受け取り、段を決める。
--   段 0 はずらさない。段 1 以上は Step ピクセルずつ上へずらす（下へずらすと自分の体力バーに文字が重なるので、上だけ）
-- - 2つの名前は、左右と上下の両方で、枠の間が Margin より狭いときに重なるとみなす
-- - 決める順は、見ている対象（ミニマップの詳細の上段と下段の対象の上忍。chumoku。両段の上忍どうしは近い順）、自分の
--   キャラクターからの近い順、自分の名札（jibun）。
--   前に文字を出していた名札は StickyDistance だけ近いとみなす（近さが少し入れ替わるたびに、抑える名前を替えない）
-- - 順に、前に出していた段のまま置けるならそのまま置く。置けなければ段 0 から MaxDan まで、置いた名前と重ならない
--   一番低い段に置く。そのとき、まだ置いていない名前が前に出していた段と重なる段は、ほかに空きが無いときだけ使う
--   （新しく来た名前が、出していた名前を押し上げない）。どの段も重なるなら、その名前の文字を抑える（返す表に入れない）
-- - 全部置いた後、ずらした名前を低い段から順に、ほかの名前と Margin + ReturnMargin 離れている一番低い段へ戻す
--   （重なりが解けたら元の位置へ。戻すときだけ広く空いていることを求め、境目で上下に行き来させない）
-- - 前のフレームの段を先に試すので、近さの順が入れ替わっても、重なった2人の上下は入れ替わらない

local Config = require("./Config")

local NafudaZurashi = {}

export type Params = typeof(Config.NafudaZurashi)

-- 名札1つ
export type Fuda = {
	-- 名札の ID（「Jonin/ShikenJonin1」「Player/12345」など）
	id: string,
	-- ずらす前の名前の文字の枠の中心（画面のピクセル。y は下向き）と、幅・高さ（ピクセル）
	x: number,
	y: number,
	width: number,
	height: number,
	-- 自分のキャラクター（いなければカメラ）からの距離（スタッド）
	distance: number,
	-- 見ている対象（一番先に置く）
	chumoku: boolean?,
	-- 自分のキャラクターの名札（一番後に置く）
	jibun: boolean?,
}

-- 名札 ID から段。文字を抑える名札は入れない
export type Wariate = { [string]: number }

-- 段 dan に置いた名前の文字の枠の中心の y
local function yOf(fuda: Fuda, dan: number, params: Params): number
	return fuda.y - dan * params.Step
end

-- a を段 danA、b を段 danB に置いたとき、枠の間が margin より狭いか
local function kasanaru(a: Fuda, danA: number, b: Fuda, danB: number, margin: number, params: Params): boolean
	local dx = math.abs(a.x - b.x)
	local dy = math.abs(yOf(a, danA, params) - yOf(b, danB, params))
	return dx < (a.width + b.width) / 2 + margin and dy < (a.height + b.height) / 2 + margin
end

-- fuda を段 dan に置けるか（置いた名前のどれとも重ならないか）。placed は置いた名札と段の組
local function okeru(
	fuda: Fuda,
	dan: number,
	placed: { { fuda: Fuda, dan: number } },
	margin: number,
	params: Params
): boolean
	for _, other in placed do
		if other.fuda ~= fuda and kasanaru(fuda, dan, other.fuda, other.dan, margin, params) then
			return false
		end
	end
	return true
end

-- 決める順に並べた名札。見ている対象、近い順（前に出していた名札は StickyDistance だけ近いとみなす）、自分の名札、ID の順
function NafudaZurashi.orderOf(fudaList: { Fuda }, previous: Wariate, params: Params?): { Fuda }
	local p = params or Config.NafudaZurashi
	local function rank(fuda: Fuda): number
		if fuda.chumoku then
			return 0
		elseif fuda.jibun then
			return 2
		end
		return 1
	end
	local function kyori(fuda: Fuda): number
		return fuda.distance - (if previous[fuda.id] ~= nil then p.StickyDistance else 0)
	end
	local ordered = table.clone(fudaList)
	table.sort(ordered, function(a, b)
		local rankA, rankB = rank(a), rank(b)
		if rankA ~= rankB then
			return rankA < rankB
		end
		local kyoriA, kyoriB = kyori(a), kyori(b)
		if kyoriA ~= kyoriB then
			return kyoriA < kyoriB
		end
		return a.id < b.id
	end)
	return ordered
end

-- 名札ごとの段を決める。previous は前のフレームの割り当て（初めは空の表）
function NafudaZurashi.assign(fudaList: { Fuda }, previous: Wariate, params: Params?): Wariate
	local p = params or Config.NafudaZurashi
	local ordered = NafudaZurashi.orderOf(fudaList, previous, p)
	-- まだ置いていない名札のうち、前に文字を出していた名札とその段。新しく段を選ぶ名前は、まずこの段を避ける
	-- （新しく来た名前や押し出された名前が、出していた名前を次々に押し上げないように）
	local yoyaku: { { fuda: Fuda, dan: number } } = {}
	for _, fuda in ordered do
		local before = previous[fuda.id]
		if before ~= nil and before <= p.MaxDan then
			table.insert(yoyaku, { fuda = fuda, dan = before })
		end
	end
	local placed: { { fuda: Fuda, dan: number } } = {}
	for _, fuda in ordered do
		for index, item in yoyaku do
			if item.fuda == fuda then
				table.remove(yoyaku, index)
				break
			end
		end
		local before = previous[fuda.id]
		local chosen: number? = nil
		if before ~= nil and before <= p.MaxDan and okeru(fuda, before, placed, p.Margin, p) then
			chosen = before
		else
			for dan = 0, p.MaxDan do
				if okeru(fuda, dan, placed, p.Margin, p) and okeru(fuda, dan, yoyaku, p.Margin, p) then
					chosen = dan
					break
				end
			end
			if chosen == nil then
				for dan = 0, p.MaxDan do
					if okeru(fuda, dan, placed, p.Margin, p) then
						chosen = dan
						break
					end
				end
			end
		end
		if chosen ~= nil then
			table.insert(placed, { fuda = fuda, dan = chosen })
		end
	end
	-- ずらした名前を、広く空いている低い段へ戻す（低い段の名前から順に。上下の並びを入れ替えない）
	local shifted = {}
	for _, item in placed do
		if item.dan > 0 then
			table.insert(shifted, item)
		end
	end
	table.sort(shifted, function(a, b)
		return a.dan < b.dan
	end)
	for _, item in shifted do
		for dan = 0, item.dan - 1 do
			if okeru(item.fuda, dan, placed, p.Margin + p.ReturnMargin, p) then
				item.dan = dan
				break
			end
		end
	end
	local result: Wariate = {}
	for _, item in placed do
		result[item.fuda.id] = item.dan
	end
	return result
end

-- 名札 fuda を段 dan に置いたときの、名前の文字の枠の中心の y（確認用）
function NafudaZurashi.yOf(fuda: Fuda, dan: number, params: Params?): number
	return yOf(fuda, dan, params or Config.NafudaZurashi)
end

-- 割り当ての短い文（確認用）。名札 ID の順に「ID:段」、文字を抑えた名札は「ID:-」をカンマでつなぐ
function NafudaZurashi.describe(fudaList: { Fuda }, wariate: Wariate): string
	local ids = {}
	for _, fuda in fudaList do
		table.insert(ids, fuda.id)
	end
	table.sort(ids)
	local parts = {}
	for _, id in ids do
		local dan = wariate[id]
		table.insert(parts, `{id}:{if dan ~= nil then tostring(dan) else "-"}`)
	end
	return table.concat(parts, ",")
end

return NafudaZurashi
