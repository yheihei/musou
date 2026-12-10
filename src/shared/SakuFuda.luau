--!strict
-- 策の成否の札（#472。わいへい 2026-12-10「何をすれば何が起こるのかちょっとわかりにくかった」）。策の段が済んだ時に、知らせの
-- 並びへ「{策の名} 成功／失敗」と、それで変わったことを 1 行の札を出す。Roblox の API は使わない。
--
-- 決まり
-- - 札を出すのは、段の表の欄 sakuFuda（Dankai.luau）のある段だけ。欄の無い段・表の無いステージは出さない（段 ID・ステージ ID
--   で分けない。伊賀1〜3 は欄が無いので変わらない）
-- - 成否は段の済み方（Dankai.shippaiKa。時間切れと、耐える段の将が倒れたのが失敗）。失敗しない段（四方の灯）はいつも成功
-- - 文は画面の文字の表（MojiHyoHud）のキーで、欄の na・seiko・shippai に持つ。見出しは Dankai.Saku.Seiko・Shippai に策の名を
--   差し込む。変わったことは見返りの 1 行（欄 mikaeri）と同じ中身
--
-- 流れ
-- - サーバー（DankaiService）は、段を進めるたびに textOf の値を workspace の Attribute（ATTRIBUTE）に書く。済んだ札の段を
--   全部並べた値なので、1 回の評価で 2 つ以上の段が済んでも（番の前に条件が済んでいた段・窓口の SusumeDankai）落とさない
-- - クライアント（HikeiNoticeController）は、前に見た値と今の値を atarashiOf で比べ、増えた段ごとに fudaOf の札を出す。最初に
--   見た値（途中から入った画面）は覚えるだけ

local Dankai = require("./Dankai")
local Moji = require("./Moji")

local SakuFuda = {}

-- サーバーが書く workspace の Attribute（「ステージ ID|段 ID:Seiko,段 ID:Shippai」。札の段が 1 つも済んでいなければ空）
SakuFuda.ATTRIBUTE = "DankaiSakuFuda"

-- 済んだ策の段 1 つ
export type Sunda = { stageId: string, dan: string, kekka: Dankai.SakuKekka }

-- 画面に出す札 1 枚
export type Fuda = {
	-- 見出し（「物見 成功」）
	midashi: string,
	-- 変わったことの 1 行
	bun: string,
	-- 成功か（成功は味方の色、失敗は失敗の色）
	seiko: boolean,
}

-- 段の表の札の欄（無い段・無いステージは nil）
local function keysOf(stageId: string, danId: string): Dankai.SakuFudaKeys?
	local dan = Dankai.danOf(stageId, danId)
	return if dan then dan.sakuFuda else nil
end

-- 状態 state の、済んだ札の段を段の順に並べた Attribute の値。札の段が 1 つも済んでいなければ空
function SakuFuda.textOf(state: Dankai.State): string
	local teigi = Dankai.get(state.stageId)
	local kumi: { string } = {}
	for bango, dan in if teigi then teigi.dan else {} do
		if dan.sakuFuda and bango < state.ima then
			table.insert(kumi, `{dan.id}:{if Dankai.shippaiKa(state, dan.id) then "Shippai" else "Seiko"}`)
		end
	end
	if #kumi == 0 then
		return ""
	end
	return `{state.stageId}|{table.concat(kumi, ",")}`
end

-- textOf の値を、段の順の一覧にする。形の違う値は空
local function yomu(value: unknown): { Sunda }
	local result: { Sunda } = {}
	if type(value) ~= "string" then
		return result
	end
	local stageId, list = string.match(value, "^([^|]+)|(.+)$")
	if not stageId or not list then
		return result
	end
	for dan, kekka in string.gmatch(list, "([^,:]+):([^,:]+)") do
		if kekka == "Seiko" or kekka == "Shippai" then
			table.insert(result, { stageId = stageId, dan = dan, kekka = kekka })
		end
	end
	return result
end

-- 前に見た値 mae から今の値 ima へ変わった時に、新しく済んだ段（段の順）。同じステージの前の値にある段は除く。ステージが
-- 替わった・前の値が空なら、今の値の段は全部新しい
function SakuFuda.atarashiOf(mae: unknown, ima: unknown): { Sunda }
	local maeList = yomu(mae)
	local mita: { [string]: boolean } = {}
	for _, each in maeList do
		mita[`{each.stageId}|{each.dan}`] = true
	end
	local result: { Sunda } = {}
	for _, each in yomu(ima) do
		if not mita[`{each.stageId}|{each.dan}`] then
			table.insert(result, each)
		end
	end
	return result
end

-- ステージ stageId の段 danId が kekka で済んだ時の札を、言語 gengo（省くと今の言語）の文で組む。札の欄の無い段・失敗の行の
-- 無い段の失敗は nil
function SakuFuda.fudaOf(stageId: string, danId: string, kekka: Dankai.SakuKekka, gengo: Moji.Gengo?): Fuda?
	local keys = keysOf(stageId, danId)
	if not keys then
		return nil
	end
	local seiko = kekka == "Seiko"
	local bunKey = if seiko then keys.seiko else keys.shippai
	if not bunKey then
		return nil
	end
	local kotoba = gengo or Moji.gengo()
	local na = Moji.hiku(kotoba, keys.na)
	return {
		midashi = Moji.hiku(kotoba, if seiko then "Dankai.Saku.Seiko" else "Dankai.Saku.Shippai", { saku = na }),
		bun = Moji.hiku(kotoba, bunKey),
		seiko = seiko,
	}
end

return SakuFuda
