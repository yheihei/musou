--!strict
-- 秘計の爆破罠の、爆発した瞬間の現地の演出（#116 の PM判断 2026-10-24「実際に爆発した瞬間は、爆発地点を中心に現地の閃光・煙・
-- 広がる輪などの短い演出を出し、どこで炸裂したか分かるようにする」「現地演出はカットインで代用しない。画面を覆う長いフラッシュ
-- ではなく、中心位置が追える短い演出にする」）。知らせ（Remotes.NotifyBakuhatsu）の中身と、出し始めてからの見え方を持つ。
-- 秒と大きさは Config.luau の Bakuhawana 節の Enshutsu にある（仮の値）。Roblox の API は使わない。
--
-- - サーバー（BakuhawanaService）が爆発した瞬間に1回だけ、出撃メンバー全員へ中心と輪の半径を送る。発火せずに罠を外したとき
--   （割合を越えずに制圧された・ステージの終わり）は送らない。クライアント（BakuhatsuController）が自分の画面の戦場の中にだけ描く
-- - 画面を覆う板やカットインは使わない（仕掛けた本人への墨帯のカットインは、実発火の知らせ HikeiHakka で別に1回出す）
-- - 中心の地面に、閃光の玉と細い縦の柱を一瞬出し、輪を地面に沿って拠点の範囲の端まで広げながら薄くし、墨の煙の玉を中心の周りで
--   低く膨らませながら消す。どれも Enshutsu の秒の内に消えきる（jikanOf）

local Config = require("./Config")
local RemoteSchema = require("./RemoteSchema")

export type Params = Config.BakuhawanaSection

-- 知らせ（Remotes.NotifyBakuhatsu）の中身
export type Bakuhatsu = {
	-- 爆発した拠点の ID
	kyoten: string,
	-- 爆発の中心（拠点の範囲の中心の、地面の高さ）
	x: number,
	y: number,
	z: number,
	-- 輪が広がりきる半径（スタッド）
	hankei: number,
}

-- 出し始めてからの見え方。大きさと高さはスタッド、ususa は透明度（1 で見えない）
export type Jotai = {
	-- どれかがまだ見えているか（見えなくなったら片付ける）
	mieru: boolean,
	-- 中心の閃光の玉の直径
	senko: { mieru: boolean, okisa: number, ususa: number },
	-- 中心の縦の柱の高さ（地面から）と太さ
	hashira: { mieru: boolean, takasa: number, futosa: number, ususa: number },
	-- 地面の輪の半径（輪の幅の真ん中まで）
	wa: { mieru: boolean, hankei: number, ususa: number },
	-- 墨の煙の玉の中心からの距離・上がった高さ・直径（玉の並びは kemuriIchiOf）
	kemuri: { mieru: boolean, kyori: number, agari: number, okisa: number, ususa: number },
}

local BakuhatsuEnshutsu = {}

-- 届いた輪の半径として受け付ける上限（スタッド。拠点の範囲より十分大きい）
local HANKEI_MAX = 1000

local function clamp01(value: number): number
	return math.clamp(value, 0, 1)
end

-- 始めに速く、終わりにゆっくり進む
local function easeOut(u: number): number
	local v = 1 - clamp01(u)
	return 1 - v * v
end

local function isFinite(value: unknown): boolean
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function enshutsuOf(params: Params?): Config.BakuhawanaEnshutsu
	return (params or Config.Bakuhawana).Enshutsu
end

-- 出し始めから消えきるまでの秒
function BakuhatsuEnshutsu.jikanOf(params: Params?): number
	local e = enshutsuOf(params)
	return math.max(e.SenkoTime, e.HashiraTime, e.WaTime, e.KemuriTime)
end

-- 輪が広がりきる半径。拠点の範囲の縦と横の大きい方の半分（範囲の端まで）。大きさが分からなければ WaHankei
function BakuhatsuEnshutsu.hankeiOf(sizeX: number?, sizeZ: number?, params: Params?): number
	local size = math.max(sizeX or 0, sizeZ or 0)
	if isFinite(size) and size > 0 then
		return size / 2
	end
	return enshutsuOf(params).WaHankei
end

-- 届いた値を爆発の知らせとして受け付けるか。拠点は ID の形、中心は有限の数、輪の半径は 0 より大きく上限まで
function BakuhatsuEnshutsu.isBakuhatsu(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local bakuhatsu = value :: { [string]: unknown }
	if not RemoteSchema.isId(bakuhatsu.kyoten) then
		return false
	end
	if not (isFinite(bakuhatsu.x) and isFinite(bakuhatsu.y) and isFinite(bakuhatsu.z)) then
		return false
	end
	local hankei = bakuhatsu.hankei
	return isFinite(hankei) and (hankei :: number) > 0 and (hankei :: number) <= HANKEI_MAX
end

-- 出し始めてから t 秒の見え方。hankei は輪が広がりきる半径
function BakuhatsuEnshutsu.jotaiOf(t: number, hankei: number, params: Params?): Jotai
	local e = enshutsuOf(params)
	local function mieruOf(time: number): boolean
		return t >= 0 and t < time
	end
	local senkoU = clamp01(t / e.SenkoTime)
	local hashiraU = clamp01(t / e.HashiraTime)
	local waU = clamp01(t / e.WaTime)
	local kemuriU = clamp01(t / e.KemuriTime)
	local senko = {
		mieru = mieruOf(e.SenkoTime),
		-- 一気に膨らみ、膨らみきる頃に消える（初めは濃く、終わりに速く薄れる）
		okisa = e.SenkoOkisa * easeOut(senkoU),
		ususa = senkoU * senkoU,
	}
	local hashira = {
		mieru = mieruOf(e.HashiraTime),
		takasa = e.HashiraTakasa * easeOut(hashiraU),
		futosa = e.HashiraFuto * (1 - hashiraU),
		ususa = hashiraU,
	}
	local wa = {
		mieru = mieruOf(e.WaTime),
		hankei = hankei * easeOut(waU),
		ususa = e.WaUsusa + (1 - e.WaUsusa) * waU,
	}
	local kemuri = {
		mieru = mieruOf(e.KemuriTime),
		-- 中心から KemuriKyori の半分の所（閃光の玉の外寄り）に出て、KemuriKyori まで離れる
		kyori = e.KemuriKyori * (1 + easeOut(kemuriU)) / 2,
		agari = e.KemuriAgari * easeOut(kemuriU),
		okisa = e.KemuriHajime + (e.KemuriOkisa - e.KemuriHajime) * easeOut(kemuriU),
		ususa = e.KemuriUsusa + (1 - e.KemuriUsusa) * kemuriU,
	}
	return {
		mieru = senko.mieru or hashira.mieru or wa.mieru or kemuri.mieru,
		senko = senko,
		hashira = hashira,
		wa = wa,
		kemuri = kemuri,
	}
end

-- index 番目（1 から KemuriKazu まで）の墨の煙の玉の中心の、爆発の中心の地面からのずれ（dx、dy、dz）。玉は中心の周りに
-- 等しい間で並び、下の面が地面から上がった高さに来る
function BakuhatsuEnshutsu.kemuriIchiOf(index: number, jotai: Jotai, params: Params?): (number, number, number)
	local e = enshutsuOf(params)
	local angle = (index - 1) / e.KemuriKazu * 2 * math.pi
	local kemuri = jotai.kemuri
	return math.cos(angle) * kemuri.kyori, kemuri.agari + kemuri.okisa / 2, math.sin(angle) * kemuri.kyori
end

return BakuhatsuEnshutsu
