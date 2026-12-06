--!strict
-- 見た目を作る重さの記録（#317）。型の見た目（KataEnshutsuController）と置物の描き手（OkimonoEgakuController）が、
-- 1 フレームぶんの処理の秒（os.clock の差。ms）と作った部品の数を足し（tasu）、フレームの終わりに閉じる（shimeru）。
-- 閉じた値から、最大と合計を記録し、上限（Config.luau の Omosa 節）を超えたかを返す。記録は数の比較と代入だけ
--
-- - 1 フレームに作った部品（Part）の数の最大（buhin）、作った部品の数の合計（buhinGokei）
-- - 部品を作ったフレームの ms の最大（msTsukuru）と、作らなかったフレームの ms の最大（msUgoku。続く見た目を動かすだけの
--   フレーム）。上限と比べるのは、どちらか大きいほう（msOf）
-- - 記録したフレームの数（frame）と ms の合計（msGokei）
-- - クライアントは、記録を Instance の Attribute（attributesOf の名前。execute_luau から読む）に書く。型ごとの記録は
--   workspace の FOLDER の子（名前は型 ID）。FOLDER の Attribute の KESU を true にすると、型ごとの記録を消す
-- - 測る型を出す順（dasuJunOf）: 見た目のある型のうち、ほかの型の続き（Tsugi）でない型。続きは先頭の型と一緒に出る

local Config = require("./Config")

local Omosa = {}

-- 型ごとの記録を置くクライアントの workspace のフォルダと、記録を消す Attribute
Omosa.FOLDER = "KataOmosa"
Omosa.KESU = "OmosaKesu"

export type Kiroku = {
	-- 今のフレームに足している分（shimeru で記録へ移す）
	ima: boolean,
	imaMs: number,
	imaBuhin: number,
	-- 記録
	buhin: number,
	buhinGokei: number,
	msTsukuru: number,
	msUgoku: number,
	frame: number,
	msGokei: number,
}

export type Jogen = Config.OmosaSection

-- 測る型の候補（Kata.Entry の形の一部）
export type Kouho = { id: string, def: Config.KataDef }

function Omosa.atarashii(): Kiroku
	return {
		ima = false,
		imaMs = 0,
		imaBuhin = 0,
		buhin = 0,
		buhinGokei = 0,
		msTsukuru = 0,
		msUgoku = 0,
		frame = 0,
		msGokei = 0,
	}
end

-- 記録を消す（作り直さずに、同じ表を 0 へ戻す）
function Omosa.kesu(kiroku: Kiroku)
	kiroku.ima = false
	kiroku.imaMs = 0
	kiroku.imaBuhin = 0
	kiroku.buhin = 0
	kiroku.buhinGokei = 0
	kiroku.msTsukuru = 0
	kiroku.msUgoku = 0
	kiroku.frame = 0
	kiroku.msGokei = 0
end

-- 今のフレームに、処理の ms と作った部品の数 buhin を足す
function Omosa.tasu(kiroku: Kiroku, ms: number, buhin: number)
	kiroku.ima = true
	kiroku.imaMs += ms
	kiroku.imaBuhin += buhin
end

-- 今のフレームを閉じて記録へ移す。返り値は、閉じたか（このフレームに足した分があったか）と、最大が変わったか
function Omosa.shimeru(kiroku: Kiroku): (boolean, boolean)
	if not kiroku.ima then
		return false, false
	end
	local ms = kiroku.imaMs
	local buhin = kiroku.imaBuhin
	kiroku.ima = false
	kiroku.imaMs = 0
	kiroku.imaBuhin = 0
	kiroku.frame += 1
	kiroku.msGokei += ms
	kiroku.buhinGokei += buhin
	local kawatta = false
	if buhin > kiroku.buhin then
		kiroku.buhin = buhin
		kawatta = true
	end
	if buhin > 0 then
		if ms > kiroku.msTsukuru then
			kiroku.msTsukuru = ms
			kawatta = true
		end
	elseif ms > kiroku.msUgoku then
		kiroku.msUgoku = ms
		kawatta = true
	end
	return true, kawatta
end

-- 1 フレームの処理の ms の最大（部品を作ったフレームと作らなかったフレームの大きいほう）
function Omosa.msOf(kiroku: Kiroku): number
	return math.max(kiroku.msTsukuru, kiroku.msUgoku)
end

-- 1 フレームの処理の ms の平均。記録が無ければ 0
function Omosa.heikinOf(kiroku: Kiroku): number
	if kiroku.frame <= 0 then
		return 0
	end
	return kiroku.msGokei / kiroku.frame
end

-- 上限を超えたもの。超えていなければ ""、部品の数なら "Buhin"、ms なら "Ms"、両方なら "Buhin,Ms"
function Omosa.koetaOf(kiroku: Kiroku, jogen: Jogen?): string
	local j = jogen or Config.Omosa
	local koeta: { string } = {}
	if kiroku.buhin > j.Buhin then
		table.insert(koeta, "Buhin")
	end
	if Omosa.msOf(kiroku) > j.Ms then
		table.insert(koeta, "Ms")
	end
	return table.concat(koeta, ",")
end

-- クライアントの Instance に書く Attribute（名前 → 値）。名前は mae（省けば ""）の後ろに Buhin・BuhinGokei・Ms・MsTsukuru・
-- MsUgoku・MsGokei・Frame・Koeta を付ける（ASCII だけ）
function Omosa.attributesOf(kiroku: Kiroku, mae: string?, jogen: Jogen?): { [string]: number | string }
	local m = mae or ""
	return {
		[m .. "Buhin"] = kiroku.buhin,
		[m .. "BuhinGokei"] = kiroku.buhinGokei,
		[m .. "Ms"] = Omosa.msOf(kiroku),
		[m .. "MsTsukuru"] = kiroku.msTsukuru,
		[m .. "MsUgoku"] = kiroku.msUgoku,
		[m .. "MsGokei"] = kiroku.msGokei,
		[m .. "Frame"] = kiroku.frame,
		[m .. "Koeta"] = Omosa.koetaOf(kiroku, jogen),
	}
end

-- 測る時に出す型の ID（ID の順）。見た目（Enshutsu）のある型のうち、候補の中のほかの型の続き（Tsugi）でない型。
-- 続きの型は、先頭の型を出すと続いて出る（UseKata）
function Omosa.dasuJunOf(kouho: { Kouho }): { string }
	local tsuzuki: { [string]: boolean } = {}
	for _, entry in kouho do
		local tsugi = entry.def.Tsugi
		if tsugi then
			tsuzuki[tsugi] = true
		end
	end
	local ids: { string } = {}
	for _, entry in kouho do
		if entry.def.Enshutsu and not tsuzuki[entry.id] then
			table.insert(ids, entry.id)
		end
	end
	table.sort(ids)
	return ids
end

-- 型 id を出すと続いて出る型の ID（id から Tsugi をたどった順。id を含む。同じ型へ戻る続きは 1 回で止める）
function Omosa.tsuzukiOf(kouho: { Kouho }, id: string): { string }
	local defOf: { [string]: Config.KataDef } = {}
	for _, entry in kouho do
		defOf[entry.id] = entry.def
	end
	local ids: { string } = {}
	local mita: { [string]: boolean } = {}
	local ima: string? = id
	while ima and defOf[ima] and not mita[ima] do
		local current: string = ima
		mita[current] = true
		table.insert(ids, current)
		ima = defOf[current].Tsugi
	end
	return ids
end

return Omosa
