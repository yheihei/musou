--!strict
-- ミニマップの文字の出し方の計算（#178・#183 の PM判断 2026-11-05 17:45）。描くのはクライアントの MinimapController。
-- Roblox の API は使わない。大きさと位置は、ミニマップを縮める前の大きさ（設計の大きさ）のピクセルで、実際の画面では倍率を掛ける。
-- 読める文字の下限は Config.luau の SmallScreen 節の MinTextSize、札と印の値は Minimap 節にある。
--
-- - PC の配置は今のまま。ここの計算は何も変えない
-- - タッチの配置で、地図の一番大きい字（拠点の字。KYOTEN_MOJI）が下限を下回る倍率では、文字を絞る（shiboruOf）。地図の中の字
--   （「本」「糧」「孤」・頭文字・「◆」・「!」・「北」）を隠し、注目の対象の字だけを札（fudaOf・haichiOf）で下限以上に出す。
--   点や形だけの印は文字の下限の対象にせず、形と軍の色と縁で位置と種類を保つ（本陣は白い縁、兵糧庫は金の縁、孤立は薄い塗り。
--   kyotenFuchiOf）。全部の印を大きくして戦場図を埋めることはしない
-- - 札の順は注目の武将、反対側の段の武将（junOf）、注目の拠点。MojiFudaMax まで。字の無い拠点は札を使わない
-- - 札は地図の中に収めて切らせず、札どうしを重ねない。自分と仲間の印と、札を出す武将の丸も、空きがある限り隠さない。
--   前に置いた向きが空いていれば動かさない（混雑で札を揺らさない）
-- - 文字を絞る画面では、自分と仲間の印を MemberMinScale より小さくせず（memberScaleOf）、つながりの線を SenMinHaba より
--   細くしない（senHabaOf）。混雑しても自分と仲間とつながりを見失わないように
-- - 文字を絞る画面では、仲間の印だけ菱形にする（memberKatachiOf。#183 の PM判断 2026-11-14 09:01）。白い塗りと暗い縁は
--   そのままで、丸と同じ面積（memberHenOf）。本陣の中心に立つ仲間が本陣の白い縁の印と同化しないように。位置はずらさない
-- - 絞らないタッチの配置（縮めないか少しだけ縮める大きい画面）は、どの字も今の位置のまま下限まで上げる（mojiSizeOf）

local ChumokuNidan = require("./ChumokuNidan")
local Config = require("./Config")
local Moji = require("./Moji")

-- 札の候補。x・y は地図の上の位置、hankei はその位置の印の半径（札を印の外に置く。0 なら印の真ん中にも置ける）
export type Koho = {
	id: string,
	moji: string,
	x: number,
	y: number,
	hankei: number,
}

-- 札で隠したくない印。x・y を中心にした一辺 size の四角
export type Yoke = {
	x: number,
	y: number,
	size: number,
}

-- 置いた札。x・y は札の中心、muki は置いた向きの番号（次に渡すと、空いている間は同じ向きに置く）
export type Fuda = {
	id: string,
	moji: string,
	x: number,
	y: number,
	muki: number,
}

-- 拠点の縁の種類
export type KyotenFuchi = "Honjin" | "Hyoroko" | "Futsu"

local MinimapMoji = {}

-- 拠点の字と「北」と首領の頭文字の大きさ（Ui.TextSize.Small）。地図の中で一番大きい字
MinimapMoji.KYOTEN_MOJI = 14

-- 札を置く向き（上・下・右・左・斜め）。札の高さの段を2つ試す
local HOGAKU = {
	{ 0, -1 },
	{ 0, 1 },
	{ 1, 0 },
	{ -1, 0 },
	{ 1, -1 },
	{ -1, -1 },
	{ 1, 1 },
	{ -1, 1 },
}
local MUKI_MAX = #HOGAKU * 2

-- 計算の誤差で下限ちょうどを下回るとみなさない
local GOSA = 1e-6

local function minText(): number
	return Config.SmallScreen.MinTextSize
end

-- 文字を絞るか。touch はタッチの配置か、scale は戦闘の画面の倍率
function MinimapMoji.shiboruOf(touch: boolean, scale: number): boolean
	return touch and MinimapMoji.KYOTEN_MOJI * scale < minText() - GOSA
end

-- 地図の中の字の大きさ。PC は size のまま、タッチの配置では縮めた後も下限を下回らない大きさ
function MinimapMoji.mojiSizeOf(size: number, touch: boolean, scale: number): number
	if not touch then
		return size
	end
	return math.max(size, math.ceil(minText() / scale))
end

-- 札の字の大きさと、札の一辺（字に内側の余白を足す）
function MinimapMoji.fudaOf(scale: number): (number, number)
	local moji = math.ceil(minText() / scale)
	return moji, moji + 2 * Config.Minimap.MojiFudaYohaku
end

-- 自分と仲間の印に掛ける倍率。文字を絞る画面で、縮めた後の大きさが MemberMinScale を下回らないように
function MinimapMoji.memberScaleOf(shibori: boolean, scale: number): number
	if not shibori then
		return 1
	end
	return math.max(1, Config.Minimap.MemberMinScale / scale)
end

-- 自分と仲間の印の形。文字を絞る画面の仲間だけ菱形（Hishi）にする（#183 の PM判断 2026-11-14 09:01。拠点の四角・部隊と
-- 武将の丸と形で見分ける）。自分はどの画面でも丸のまま
export type MemberKatachi = "Maru" | "Hishi"

function MinimapMoji.memberKatachiOf(isSelf: boolean, shibori: boolean): MemberKatachi
	return if not isSelf and shibori and Config.Minimap.MemberHishi then "Hishi" else "Maru"
end

-- 印の一辺。丸は直径のまま、菱形は丸と同じ面積になる一辺（45 度回した四角の一辺）
function MinimapMoji.memberHenOf(katachi: MemberKatachi, dot: number): number
	return if katachi == "Hishi" then dot * Config.Minimap.MemberHishiHen else dot
end

-- 印の中心から一番遠い端までの長さ。丸は半径、菱形は対角線の半分（地図の縁で切らせない・札で隠さない範囲に使う）
function MinimapMoji.memberHankeiOf(katachi: MemberKatachi, dot: number): number
	local hen = MinimapMoji.memberHenOf(katachi, dot)
	return if katachi == "Hishi" then hen * math.sqrt(2) / 2 else hen / 2
end

-- つながりの線の太さ。文字を絞る画面で、縮めた後の太さが SenMinHaba を下回らないように
function MinimapMoji.senHabaOf(size: number, shibori: boolean, scale: number): number
	if not shibori then
		return size
	end
	return math.max(size, math.ceil(Config.Minimap.SenMinHaba / scale))
end

-- 拠点の字
function MinimapMoji.kyotenMojiOf(honjin: boolean, hyoroko: boolean, koritsu: boolean): string
	-- 字は文字の表から今の言語で引く（#392。英語は頭文字）
	return if honjin
		then Moji.get("Minimap.Honjin")
		elseif hyoroko then Moji.get("Minimap.Hyoroko")
		elseif koritsu then Moji.get("Minimap.Koritsu")
		else ""
end

-- 拠点の縁の種類。兵糧庫の金の縁は、字を隠す画面でだけ（本陣の白い縁と孤立の薄い塗りはどの画面でも同じ）
function MinimapMoji.kyotenFuchiOf(honjin: boolean, hyoroko: boolean, shibori: boolean): KyotenFuchi
	return if honjin then "Honjin" elseif hyoroko and shibori then "Hyoroko" else "Futsu"
end

-- 札を出す武将の順。注目の武将が先で、あとは段の順
function MinimapMoji.junOf(chumoku: string?, dan: ChumokuNidan.Dan): { string }
	local list: { string } = {}
	for _, gun in ChumokuNidan.DAN_JUN do
		if dan[gun] ~= nil and dan[gun] == chumoku then
			table.insert(list, dan[gun])
		end
	end
	for _, gun in ChumokuNidan.DAN_JUN do
		if dan[gun] ~= nil and dan[gun] ~= chumoku then
			table.insert(list, dan[gun])
		end
	end
	return list
end

-- 中心が (ax, ay) で半分の幅が ah の四角と、(bx, by) で bh の四角の重なりの面積
local function kasanariOf(ax: number, ay: number, ah: number, bx: number, by: number, bh: number): number
	local haba = math.min(ax + ah, bx + bh) - math.max(ax - ah, bx - bh)
	local takasa = math.min(ay + ah, by + bh) - math.max(ay - ah, by - bh)
	if haba <= 0 or takasa <= 0 then
		return 0
	end
	return haba * takasa
end

-- 位置 (x, y)・印の半径 hankei の候補の、向きの番号 muki の札の中心。0 は印の真ん中で、1 から MUKI_MAX は印の外（札の高さの段ごとに
-- HOGAKU の順）
local function tenOf(x: number, y: number, hankei: number, muki: number, hako: number): (number, number)
	if muki == 0 then
		return x, y
	end
	local hogaku = HOGAKU[(muki - 1) % #HOGAKU + 1]
	local dan = math.ceil(muki / #HOGAKU)
	local kyori = hankei + hako / 2 + (dan - 1) * hako
	return x + hogaku[1] * kyori, y + hogaku[2] * kyori
end

-- 札を置く。kohoList は出したい順の候補、yokeList は札で隠したくない印、mapSize は地図の一辺、scale は戦闘の画面の倍率、
-- mae は前に置いた向き（候補の ID から引く Fuda.muki）。札は MojiFudaMax まで、字の無い候補は置かない。
-- 引数の表は書き換えない
function MinimapMoji.haichiOf(
	kohoList: { Koho },
	yokeList: { Yoke },
	mapSize: number,
	scale: number,
	mae: { [string]: number }?
): { Fuda }
	local _, hako = MinimapMoji.fudaOf(scale)
	local han = hako / 2
	local placed: { Fuda } = {}
	-- その向きの札の中心と、置いた札との重なり、隠したくない印との重なり
	local function hyokaOf(koho: Koho, muki: number): (number, number, number, number)
		-- 範囲の外の対象は地図の縁から測る（地図の外から測ると、どの向きも同じ所へ寄ってしまう）
		local x, y = tenOf(math.clamp(koho.x, 0, mapSize), math.clamp(koho.y, 0, mapSize), koho.hankei, muki, hako)
		x = math.clamp(x, han, math.max(han, mapSize - han))
		y = math.clamp(y, han, math.max(han, mapSize - han))
		local kasane = 0
		for _, fuda in placed do
			kasane += kasanariOf(x, y, han, fuda.x, fuda.y, han)
		end
		local kakusu = 0
		for _, yoke in yokeList do
			kakusu += kasanariOf(x, y, han, yoke.x, yoke.y, yoke.size / 2)
		end
		return x, y, kasane, kakusu
	end
	for _, koho in kohoList do
		if #placed >= Config.Minimap.MojiFudaMax then
			break
		end
		if koho.moji == "" then
			continue
		end
		local bestX, bestY, bestKasane, bestKakusu, bestMuki = 0, 0, math.huge, math.huge, 0
		local maeMuki = if mae then mae[koho.id] else nil
		-- 前の向きが空いていれば動かさない
		if maeMuki and (maeMuki > 0 or koho.hankei == 0) and maeMuki <= MUKI_MAX then
			local x, y, kasane, kakusu = hyokaOf(koho, maeMuki)
			if kasane == 0 and kakusu == 0 then
				bestX, bestY, bestKasane, bestKakusu, bestMuki = x, y, kasane, kakusu, maeMuki
			end
		end
		if bestKasane ~= 0 or bestKakusu ~= 0 then
			for muki = if koho.hankei == 0 then 0 else 1, MUKI_MAX do
				local x, y, kasane, kakusu = hyokaOf(koho, muki)
				if kasane < bestKasane or (kasane == bestKasane and kakusu < bestKakusu) then
					bestX, bestY, bestKasane, bestKakusu, bestMuki = x, y, kasane, kakusu, muki
				end
				if kasane == 0 and kakusu == 0 then
					break
				end
			end
		end
		table.insert(placed, { id = koho.id, moji = koho.moji, x = bestX, y = bestY, muki = bestMuki })
	end
	return placed
end

return MinimapMoji
