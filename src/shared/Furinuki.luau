--!strict
-- 斬る・蹴る技の振り抜きの弧と手元の光（#49 の PM判断 2026-10-30 の本人の近接演出要望「手にオーラ」「攻撃に合わせてシュパーン」
-- 「短い手足に対して広い攻撃範囲を軌跡で」）。判定の見た目 Kiseki の技で、手足の先に短く小さい光（オーラ）を出し、判定の時刻に
-- 合わせて、判定の原点（体の中心）から判定の届く所まで広がる薄い弧を出す。描くのはクライアントの KisekiController で、
-- ここは弧の形と出す予定（行動の開始からの秒。サーバーの時間軸）を決める。判定と命中は変えない。Roblox の API は使わない
--
-- - 弧の決め方は Config.luau の Furinuki 節の Waza（武器種・行動・段ごと。技の Hits の何番目の判定に出すか、面、出し方、角度、
--   高さ）。面は水平（Yoko。前の軸の周りに Katamuki 度だけ傾けられる）か、前と上の縦（Tate）。出し方は、Kara から Made へ節を
--   順に出して払う Harai と、全体を内から外へ広げる突きの Tsuki
-- - 弧は、判定の届く距離（箱は奥行き、扇と球は半径）の HankeiWariai 倍の所に帯の外の縁が来る半径で描き、帯の太さ（真ん中が
--   Haba、両端は HabaSaisho 倍）の分まで含めて判定の形の中に収まる角度に縮める（koOf）。見た目が判定より外へ出て、届かない敵まで
--   当たりそうに見せないため。帯はクライアントでカメラへ向けるので、帯の中心の線から、線に直交するどの向きへ太さの半分ずらしても
--   判定の中に入るかで確かめる（箱・球・180 度までの扇は凸なので、節の両端が入れば節の間も入る）
-- - 座標は判定の原点から見た判定の向きの座標で、x が右、y が上、z が後ろ（前は -z。Roblox の CFrame の物の空間と同じ）。
--   クライアントは判定の向き（体の正面を判定の Yaw だけ右へ回した向き）の CFrame で世界の位置にする
-- - 時刻は、攻撃の速さで伸び縮みさせたタイムライン（KogekiYotei）の判定の時刻の Saki 秒前に出し始め、Hirogari 秒で広げ、
--   1つの節は満ちてから Nokori 秒で消す（どれも攻撃の速さ 1 のときの秒で、タイムラインと同じ倍率で伸び縮みさせる）。空振りでも出す
-- - 手元の光は、見た目 Kiseki の一番早い判定の Aura.Mae 秒前に出始めて判定の時刻に満ち、最後の判定の Aura.Ato 秒後に消える
-- - 派手な見た目（#49 の PM判断 2026-10-30 23:32。workspace の Attribute HADE_ATTRIBUTE が false でないとき。値は Furinuki 節の
--   Hade）は、弧を外の柔らかい太い光と明るく細い芯の2層にし、点ごとの濃さと太さを、判定の時刻の前は抑え（tsutsumiOf）、
--   判定の時刻に満ち、届いた後は速く薄く細くする（hadeTenOf）。払いは先に届いた点から薄れるので、振り抜く先が一番明るく、
--   通った後ろへ尾を引く。役目は連撃と締め（決め方の Shime が真の判定の最後の回）で、締めは太く明るく長く残す（yakuOf）。
--   外の光の太さまで含めて判定の形の中に収め、芯は外の光の帯の中に置く（shinTenOf）。節の Beam は両端の点の線の向きへ曲げて
--   円弧に沿わせ（obiOf）、つなぎ目に刻みを出さない。決め方の Hade で面を回す（Mawashi）・倒す（Taoshi）と、縦の面の弧も
--   後ろのカメラから潰れずに見える。false なら今までの見た目のまま
-- - ガードカウンター（行動 GuardCounter。表では段 GuardCounter.STEP。#56 の PM判断 2026-10-31 09:24）は、派手な見た目でだけ
--   役目を返し（決め方の Kaeshi。金の太い光と白い芯で速く広げ、判定の時刻に一番明るく、締めより短く消す）にし、返しの判定の
--   前に受けの集中光（Hade の Uke。体の前の受け止めた所で金の暈を縮めて白い芯を膨らませ、判定の時刻から速く消す）を出す
--   （ukeOf）。今までの見た目では、ほかの技と同じ1層の弧だけを出す
-- - ガードカウンターの演出の案が閃きの案（GuardCounterEnshutsu の Hirameki。#56 の PM判断 2026-11-10）なら、返しの弧の役目の値を
--   武器種ごとの値に替え（Ko の yaku。koYakuOf）、受けの集中光と手元の光（どちらも光る玉）を出さない（Yotei の uke が nil、
--   auraNashi が真）

local ActionState = require("./ActionState")
local Characters = require("./Characters")
local Config = require("./Config")
local GuardCounter = require("./GuardCounter")
local GuardCounterEnshutsu = require("./GuardCounterEnshutsu")
local GuardCounterJikan = require("./GuardCounterJikan")
local HitShape = require("./HitShape")
local KogekiYotei = require("./KogekiYotei")

local Furinuki = {}

-- 派手な見た目で描くかを決める workspace の Attribute の名前（窓口の SetKisekiHade が書く）。false なら今までの見た目
Furinuki.HADE_ATTRIBUTE = "KisekiHade"

-- 弧を出す判定の見た目（Config.luau の判定の Mitame。Kiseki.MITAME と同じ）
local MITAME = "Kiseki" :: Config.Mitame
-- 弧を判定の中に収めるとき、角度を縮める刻み（度）と、帯の太さの半分をずらす向きの数
local KIZAMI = 1
local MUKI = 16
-- 消え終わる時刻ちょうどを消えたと見るための誤差（秒）
local GOSA = 1e-9
-- 判定の原点（判定の形を確かめるときの、原点から見た判定の向きの座標の原点。前は -z）
local GENTEN: HitShape.Origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }

export type Men = "Yoko" | "Tate"
export type Ugoki = "Harai" | "Tsuki"

-- 弧の形。hankei は帯の中心の線の半径、kara と made は角度（度。Yoko は右が正、Tate は上が正）、katamuki は Yoko の面を
-- 前の軸の周りに傾ける角度（度。右が上がる向きが正）、takasa は判定の原点からの高さ、haba は帯の真ん中の太さ（スタッド）。
-- 派手な見た目の弧だけ hade が真で、haba は外の光の太さ、shin は芯の帯の真ん中の太さ、yama は太さの山の位置（0〜1）、
-- saisho は両端の太さの倍率、zure は芯を外の縁の側へ寄せる割合、tsukiKara は突きの広げ始めの半径の倍率、mawashi と taoshi は
-- 面を弧の中心を通る上の軸の周りに回す角度と横の軸の周りに倒す角度（度。Config の FurinukiKoHadeDef）（今までの見た目は nil）
export type Katachi = {
	men: Men,
	ugoki: Ugoki,
	hankei: number,
	kara: number,
	made: number,
	katamuki: number,
	takasa: number,
	haba: number,
	hade: boolean?,
	shin: number?,
	yama: number?,
	saisho: number?,
	zure: number?,
	tsukiKara: number?,
	mawashi: number?,
	taoshi: number?,
}

-- 判定1回の弧の予定（行動の開始からの秒）。hit は技の Hits の何番目の判定か、yaw は判定の向き（度。右が正）、at は判定の時刻、
-- hajime は出し始める時刻、hirogari は広げる秒、nokori は1つの節が満ちてから消えるまでの秒。
-- 派手な見た目の弧だけ hade が真で、shime は締めの一閃か、kaeshi はガードカウンターの返しか、pika は芯の明るさが判定の時刻から
-- 戻るまでの秒（今までの見た目は nil）。yaku は役目の値の差し替え（ガードカウンターの閃きの案の武器種ごとの値。無ければ役目の値）
export type Ko = {
	katachi: Katachi,
	hit: number,
	yaw: number,
	at: number,
	hajime: number,
	hirogari: number,
	nokori: number,
	hade: boolean?,
	shime: boolean?,
	kaeshi: boolean?,
	pika: number?,
	yaku: Config.FurinukiHadeYakuSection?,
}

-- 手元の光を出す間（行動の開始からの秒）。from で出始め、mitsu で満ち、kieru から薄れて、to で消える
export type AuraMado = {
	from: number,
	mitsu: number,
	kieru: number,
	to: number,
}

-- 受けの集中光を出す間（行動の開始からの秒）。from で出し、at（返しの判定の時刻）に集め切り、to で消える
export type UkeMado = {
	from: number,
	at: number,
	to: number,
}

-- 今の行動の弧（判定の時刻の順）と手元の光。派手な見た目だけ hade が真で、yamaMa は手元の光を判定の時刻の前後に膨らませる秒、
-- uke は受けの集中光を出す間（返しの弧のある行動だけ）。auraNashi が真なら手元の光を出さない（ガードカウンターの閃きの案）
export type Yotei = {
	ko: { Ko },
	aura: AuraMado,
	hade: boolean?,
	yamaMa: number?,
	uke: UkeMado?,
	auraNashi: boolean?,
}

-- Attribute HADE_ATTRIBUTE の値 value から、派手な見た目で描くか（false だけが今までの見た目。nil は派手な見た目）
function Furinuki.hadeOf(value: unknown): boolean
	return value ~= false
end

-- 派手な見た目の役目の値。ガードカウンターの返しなら Kaeshi、締めなら Shime、それ以外は Ren
function Furinuki.yakuOf(shime: boolean?, kaeshi: boolean?): Config.FurinukiHadeYakuSection
	local yaku = Config.Furinuki.Hade.Yaku
	if kaeshi then
		return yaku.Kaeshi
	end
	return if shime then yaku.Shime else yaku.Ren
end

-- 派手な見た目の弧 ko の役目の値。差し替え（ko.yaku）があればそれ、無ければ締め・返し・連撃の値
function Furinuki.koYakuOf(ko: Ko): Config.FurinukiHadeYakuSection
	return ko.yaku or Furinuki.yakuOf(ko.shime, ko.kaeshi)
end

-- 判定の形の届く距離（箱は奥行き、扇と球と半球は半径、輪は外側の半径）。直線（飛び道具）は弧を出さないので nil
function Furinuki.todokuOf(shape: HitShape.Shape): number?
	if shape.kind == "Box" then
		return shape.range
	elseif shape.kind == "Sector" or shape.kind == "Sphere" or shape.kind == "Hemisphere" then
		return shape.radius
	elseif shape.kind == "Ring" then
		return shape.outer
	end
	return nil
end

-- 弧の中の位置 u（0 が Kara の端、1 が Made の端）の角度（度）
local function kakudoOf(katachi: Katachi, u: number): number
	return katachi.kara + (katachi.made - katachi.kara) * u
end

-- 弧の中心から見た向き v を、面を横の軸の周りに taoshi 度（前の縁が上がる向きが正）倒してから、上の軸の周りに mawashi 度
-- （右が正）回した向き。どちらも無ければ v のまま
local function mawasu(katachi: Katachi, v: vector): vector
	local taoshi = katachi.taoshi or 0
	local mawashi = katachi.mawashi or 0
	local result = v
	if taoshi ~= 0 then
		local t = math.rad(taoshi)
		result = vector.create(
			result.x,
			result.y * math.cos(t) - result.z * math.sin(t),
			result.y * math.sin(t) + result.z * math.cos(t)
		)
	end
	if mawashi ~= 0 then
		local m = math.rad(mawashi)
		result = vector.create(
			result.x * math.cos(m) - result.z * math.sin(m),
			result.y,
			result.x * math.sin(m) + result.z * math.cos(m)
		)
	end
	return result
end

-- 角度 kakudo（度）、半径 r の、帯の中心の線の点
local function tenAt(katachi: Katachi, kakudo: number, r: number): vector
	local angle = math.rad(kakudo)
	local offset: vector
	if katachi.men == "Tate" then
		offset = vector.create(0, r * math.sin(angle), -r * math.cos(angle))
	else
		local x = r * math.sin(angle)
		local tilt = math.rad(katachi.katamuki)
		offset = vector.create(x * math.cos(tilt), x * math.sin(tilt), -r * math.cos(angle))
	end
	if katachi.taoshi or katachi.mawashi then
		offset = mawasu(katachi, offset)
	end
	return vector.create(offset.x, katachi.takasa + offset.y, offset.z)
end

-- 角度 kakudo（度）の点の、円の線の向き（角度が増える向き）
local function sessenAt(katachi: Katachi, kakudo: number): vector
	local angle = math.rad(kakudo)
	if katachi.men == "Tate" then
		return mawasu(katachi, vector.create(0, math.cos(angle), math.sin(angle)))
	end
	local tilt = math.rad(katachi.katamuki)
	return mawasu(
		katachi,
		vector.create(math.cos(angle) * math.cos(tilt), math.cos(angle) * math.sin(tilt), math.sin(angle))
	)
end

-- 弧の面の法線（Tate は右、Yoko は上を Katamuki だけ傾けた向きを、面を倒して回した向き）
function Furinuki.hosenOf(katachi: Katachi): vector
	if katachi.men == "Tate" then
		return mawasu(katachi, vector.create(1, 0, 0))
	end
	local tilt = math.rad(katachi.katamuki)
	return mawasu(katachi, vector.create(-math.sin(tilt), math.cos(tilt), 0))
end

-- 弧の中の位置 u の、帯の中心の線の点。scale は半径の倍率（突きの広がり。省くと 1）
function Furinuki.tenOf(katachi: Katachi, u: number, scale: number?): vector
	return tenAt(katachi, kakudoOf(katachi, u), katachi.hankei * (scale or 1))
end

-- 弧の中の位置 u を、太さの山が yama に来るようにずらした位置（yama が無いか 0.5 なら u のまま）
local function yamaOf(katachi: Katachi, u: number): number
	local x = math.clamp(u, 0, 1)
	local yama = katachi.yama
	if not yama or yama == 0.5 or x <= 0 then
		return x
	end
	return x ^ (math.log(0.5) / math.log(yama))
end

-- 弧の中の位置 u の帯の太さ。山（今までの見た目は真ん中）が haba、両端が HabaSaisho 倍（派手な見た目は saisho 倍）の三日月の形
function Furinuki.habaOf(katachi: Katachi, u: number): number
	local saisho = katachi.saisho or Config.Furinuki.HabaSaisho
	return katachi.haba * (saisho + (1 - saisho) * math.sin(math.pi * yamaOf(katachi, u)))
end

-- 派手な見た目の弧の、位置 u の芯の帯の太さ（外の光と同じ三日月で、山が shin）。今までの見た目は 0
function Furinuki.shinHabaOf(katachi: Katachi, u: number): number
	return Furinuki.habaOf(katachi, u) * (katachi.shin or 0) / katachi.haba
end

-- 派手な見た目の弧の、位置 u の芯の帯の中心の点。外の光の帯の中心から、外の縁の側へ、2つの太さの差の半分の zure 倍だけ
-- 寄せる（zure が 1 以下なら、芯の帯はどの向きにも外の光の帯の中に入る）。scale は半径の倍率（突きの広がり。省くと 1）
function Furinuki.shinTenOf(katachi: Katachi, u: number, scale: number?): vector
	local zure = (katachi.zure or 0) * (Furinuki.habaOf(katachi, u) - Furinuki.shinHabaOf(katachi, u)) / 2
	return tenAt(katachi, kakudoOf(katachi, u), katachi.hankei * (scale or 1) + zure)
end

-- 突きの広げ始めの半径の倍率
local function tsukiKaraOf(katachi: Katachi): number
	return katachi.tsukiKara or Config.Furinuki.TsukiKara
end

-- 弧を作る節の数（帯を区切る数。SetsuKakudo 度（派手な見た目は Hade の SetsuKakudo 度）ごとに1つ、2つ以上）
function Furinuki.setsuOf(katachi: Katachi): number
	local section = Config.Furinuki
	local kakudo = if katachi.hade then section.Hade.SetsuKakudo else section.SetsuKakudo
	return math.max(math.ceil(math.abs(katachi.made - katachi.kara) / kakudo), 2)
end

-- 派手な見た目の弧の帯の線（外の光の Kasa か芯の Shin）を n 個の節に分けた点（n + 1 個。判定の原点から見た判定の向きの
-- 座標）と、点ごとの線の向き（u が増える向きの単位ベクトル）と、節ごとの曲がりの長さ。節の Beam は、両端の Attachment の
-- 向き（WorldAxis）を線の向きにし、CurveSize0 と CurveSize1 をこの長さにすると、制御点が始めの点から線の向きへ、終わりの点
-- から線の逆の向きへこの長さの3次のベジェ曲線になり、円弧に沿う（長さは弦 × 2/3 × tan(節の角度 / 4) / sin(節の角度 / 2)）。
-- 隣の節と同じ点で同じ向きに曲がるので、つなぎ目で帯の縁がそろう。scale は半径の倍率（突きの広がり。省くと 1）
export type Sou = "Kasa" | "Shin"
export type Obi = {
	ten: { vector },
	sessen: { vector },
	kyoku: { number },
}

function Furinuki.obiOf(katachi: Katachi, sou: Sou, n: number, scale: number?): Obi
	local function tenOf(u: number): vector
		return if sou == "Shin" then Furinuki.shinTenOf(katachi, u, scale) else Furinuki.tenOf(katachi, u, scale)
	end
	local fugo = if katachi.made >= katachi.kara then 1 else -1
	local ten: { vector } = {}
	local sessen: { vector } = {}
	local du = 1e-3
	for v = 0, n do
		local u = v / n
		local point = tenOf(u)
		table.insert(ten, point)
		-- 芯は半径が位置で変わるので、前後の点の差から向きを求める（弧が点に縮んだときは円の向き）
		local sa = tenOf(math.min(u + du, 1)) - tenOf(math.max(u - du, 0))
		if vector.magnitude(sa) > 1e-9 then
			table.insert(sessen, vector.normalize(sa))
		else
			table.insert(sessen, sessenAt(katachi, kakudoOf(katachi, u)) * fugo)
		end
	end
	local kakudo = math.rad(math.abs(katachi.made - katachi.kara) / n)
	local wariai = if kakudo > 1e-6 then 2 / 3 * math.tan(kakudo / 4) / math.sin(kakudo / 2) else 1 / 3
	local kyoku: { number } = {}
	for i = 1, n do
		table.insert(kyoku, vector.magnitude(ten[i + 1] - ten[i]) * wariai)
	end
	return { ten = ten, sessen = sessen, kyoku = kyoku }
end

-- 角度 kakudo、半径 r の点の、帯の中心の線に直交する2つの向き（面の中の外向きと、面の法線）
local function chokkoOf(katachi: Katachi, kakudo: number): (vector, vector)
	local angle = math.rad(kakudo)
	if katachi.men == "Tate" then
		return mawasu(katachi, vector.create(0, math.sin(angle), -math.cos(angle))), Furinuki.hosenOf(katachi)
	end
	local tilt = math.rad(katachi.katamuki)
	local sotomuki = vector.create(math.sin(angle) * math.cos(tilt), math.sin(angle) * math.sin(tilt), -math.cos(angle))
	return mawasu(katachi, sotomuki), Furinuki.hosenOf(katachi)
end

-- 角度 kakudo・半径 r の点から、帯の中心の線に直交するどの向き（MUKI 個の向き）へ haba / 2 ずらしても判定の形の中か
function Furinuki.hairu(shape: HitShape.Shape, katachi: Katachi, kakudo: number, r: number, haba: number): boolean
	local center = tenAt(katachi, kakudo, r)
	local sotomuki, hosen = chokkoOf(katachi, kakudo)
	for index = 0, MUKI - 1 do
		local angle = index / MUKI * math.pi * 2
		local offset = (sotomuki * math.cos(angle) + hosen * math.sin(angle)) * (haba / 2)
		if not HitShape.test(shape, GENTEN, center + offset, 0) then
			return false
		end
	end
	return true
end

-- 判定の形 shape と弧の決め方 def から、弧の形を決める。帯の外の縁が届く距離の HankeiWariai 倍に来る半径にし、帯の真ん中の太さで
-- 判定の中に収まる角度まで、Kara と Made の真ん中から両側へ広げる（突きは広げ始めの TsukiKara 倍の半径でも確かめる。その間の
-- 半径の点は両方の点を結ぶ線の上にあるので、凸の形なら中に入る）。真ん中でも収まらないか、届く距離の無い形（直線）なら nil。
-- hade が真なら派手な見た目の弧で、太さは役目（kaeshi が真なら返し、shime が真なら締め）の外の光の太さで確かめる
-- （芯は外の光の帯の中に入る）。決め方の Futosa は外の光と芯の太さに掛ける。kaeYaku は役目の値の差し替え（派手な見た目でだけ見る）
function Furinuki.koOf(
	shape: HitShape.Shape,
	def: Config.FurinukiKoDef,
	hade: boolean?,
	shime: boolean?,
	kaeshi: boolean?,
	kaeYaku: Config.FurinukiHadeYakuSection?
): Katachi?
	local todoku = Furinuki.todokuOf(shape)
	if not todoku then
		return nil
	end
	local section = Config.Furinuki
	local yaku = if hade then kaeYaku or Furinuki.yakuOf(shime, kaeshi) else nil
	local futosa = def.Futosa or 1
	local haba = (if yaku then yaku.Haba else section.Haba) * futosa
	local hankei = todoku * section.HankeiWariai - haba / 2
	if hankei <= haba / 2 then
		return nil
	end
	-- 派手な見た目でだけ替える値（省いた値は今までの決め方のまま）
	local kae: Config.FurinukiKoHadeDef = (if hade then def.Hade else nil) or {}
	local ugoki = kae.Ugoki or def.Ugoki
	local kara = kae.Kara or def.Kara
	local made = kae.Made or def.Made
	local katachi: Katachi = {
		men = kae.Men or def.Men,
		ugoki = ugoki,
		hankei = hankei,
		kara = kara,
		made = made,
		katamuki = kae.Katamuki or def.Katamuki or 0,
		takasa = kae.Takasa or def.Takasa or 0,
		haba = haba,
	}
	if yaku then
		local hadeSection = section.Hade
		katachi.hade = true
		katachi.shin = yaku.Shin * futosa
		katachi.yama = if ugoki == "Harai" then hadeSection.Yama else 0.5
		katachi.saisho = hadeSection.HabaSaisho
		katachi.zure = hadeSection.Zure
		katachi.tsukiKara = hadeSection.TsukiKara
		katachi.mawashi = kae.Mawashi
		katachi.taoshi = kae.Taoshi
	end
	local hankeis = if ugoki == "Tsuki" then { hankei, hankei * tsukiKaraOf(katachi) } else { hankei }
	-- 角度 kakudo の点が、どの半径でも判定の中か
	local function ireru(kakudo: number): boolean
		for _, r in hankeis do
			if not Furinuki.hairu(shape, katachi, kakudo, r, haba) then
				return false
			end
		end
		return true
	end
	local mannaka = (kara + made) / 2
	if not ireru(mannaka) then
		return nil
	end
	-- 真ん中から端 hashi の向きへ、収まる所まで広げた角度
	local function hirogeru(hashi: number): number
		local sign = if hashi >= mannaka then 1 else -1
		local kakudo = mannaka
		while (hashi - kakudo) * sign > 0 do
			local tsugi = kakudo + sign * math.min(KIZAMI, math.abs(hashi - kakudo))
			if not ireru(tsugi) then
				break
			end
			kakudo = tsugi
		end
		return kakudo
	end
	katachi.kara = hirogeru(kara)
	katachi.made = hirogeru(made)
	return katachi
end

-- 弧 ko の i 番目（1 から節の数 n まで）の節の、行動の開始から keika 秒の様子。見えなければ nil、見えれば透明度と半径の倍率。
-- 払いは i 番目の節を始めから hirogari × (i − 1) / n 秒に出し、突きは全部の節を始めに内側（TsukiKara 倍の半径）に出して
-- hirogari 秒で外へ広げる。どちらも満ちてから nokori 秒で透明にする（満ちた後はしばらく濃く、終わりに速く薄れる）
function Furinuki.setsuJotaiOf(ko: Ko, i: number, n: number, keika: number): (number?, number)
	local section = Config.Furinuki
	local t = keika - ko.hajime
	if t < 0 then
		return nil, 1
	end
	local scale = 1
	local mitsuru: number
	if ko.katachi.ugoki == "Tsuki" then
		-- 広げている間も満ちた濃さで出す
		local susumi = if ko.hirogari > 0 then math.min(t / ko.hirogari, 1) else 1
		local kara = tsukiKaraOf(ko.katachi)
		scale = kara + (1 - kara) * susumi
		mitsuru = ko.hirogari
	else
		mitsuru = ko.hirogari * (i - 1) / n
		if t < mitsuru then
			return nil, scale
		end
	end
	local age = t - mitsuru
	if age <= 0 then
		return section.Toumei, scale
	end
	if age >= ko.nokori - GOSA then
		return nil, scale
	end
	local wariai = age / ko.nokori
	return section.Toumei + (1 - section.Toumei) * wariai * wariai, scale
end

-- 弧 ko が消え終わる時刻（行動の開始からの秒）
function Furinuki.owariOf(ko: Ko): number
	return ko.hajime + ko.hirogari + ko.nokori
end

-- 弧 ko の、行動の開始から keika 秒の半径の倍率。突きは TsukiKara 倍（派手な見た目は Hade の TsukiKara 倍）から hirogari 秒で
-- 1 倍まで広げ、払いは 1
function Furinuki.scaleOf(ko: Ko, keika: number): number
	if ko.katachi.ugoki ~= "Tsuki" then
		return 1
	end
	local t = keika - ko.hajime
	local susumi = if ko.hirogari > 0 then math.clamp(t / ko.hirogari, 0, 1) else 1
	local kara = tsukiKaraOf(ko.katachi)
	return kara + (1 - kara) * susumi
end

-- 派手な見た目の弧 ko の、行動の開始から keika 秒の包み（濃さと太さの倍率）。出し始めは MaeKoi と MaeHaba で、判定の時刻へ
-- 満ちていき、判定の時刻から 1。振り抜く先（届いたばかりの点）の濃さと太さでもある
function Furinuki.tsutsumiOf(ko: Ko, keika: number): (number, number)
	local hade = Config.Furinuki.Hade
	local mae = ko.at - ko.hajime
	local susumi = if mae > 0 then math.clamp((keika - ko.hajime) / mae, 0, 1) else 1
	return hade.MaeKoi + (1 - hade.MaeKoi) * susumi, hade.MaeHaba + (1 - hade.MaeHaba) * susumi
end

-- 派手な見た目の弧 ko の v 番目（0 が Kara の端、n が Made の端）の点の、行動の開始から keika 秒の様子。点がまだ届いていなければ
-- nil、届いていれば濃さ（0〜1。消えたら 0）と太さの倍率（1 以下）。払いは v 番目の点が始めから hirogari × v / n 秒に届き、
-- 突きは全部の点が始めに届いて hirogari 秒で広がる。届いて（突きは広がり終わって）から nokori 秒で、濃さは（1 − 経過の割合）の
-- Kiekata 乗、太さは Hosoru 倍まで細る。判定の時刻の前は包み（tsutsumiOf）を掛けて抑える
function Furinuki.hadeTenOf(ko: Ko, v: number, n: number, keika: number): (number?, number)
	local hade = Config.Furinuki.Hade
	local t = keika - ko.hajime
	if t < 0 then
		return nil, 0
	end
	local age: number
	if ko.katachi.ugoki == "Tsuki" then
		age = math.max(t - ko.hirogari, 0)
	else
		local todoku = ko.hirogari * v / n
		if t < todoku then
			return nil, 0
		end
		age = t - todoku
	end
	if age >= ko.nokori - GOSA then
		return 0, hade.Hosoru
	end
	local nokoru = 1 - age / ko.nokori
	local koi, futosa = Furinuki.tsutsumiOf(ko, keika)
	return koi * nokoru ^ hade.Kiekata, futosa * (hade.Hosoru + (1 - hade.Hosoru) * nokoru)
end

-- 派手な見た目の弧 ko の芯の明るさ（Beam の Brightness）。出し始めの 1 から判定の時刻に役目の Akarusa まで上がり、判定の時刻から
-- pika 秒で 1 に戻る
function Furinuki.akarusaOf(ko: Ko, keika: number): number
	local akarusa = Furinuki.koYakuOf(ko).Akarusa
	local pika: number
	if keika < ko.at then
		local mae = ko.at - ko.hajime
		pika = if mae > 0 then math.clamp((keika - ko.hajime) / mae, 0, 1) else 1
	else
		local modori = ko.pika or 0
		pika = if modori > 0 then math.clamp(1 - (keika - ko.at) / modori, 0, 1) else 0
	end
	return 1 + (akarusa - 1) * pika
end

-- 手元の光の濃さ（0 は出さない、1 は満ちている）。行動の開始から keika 秒
function Furinuki.auraOf(mado: AuraMado, keika: number): number
	if keika < mado.from or keika > mado.to then
		return 0
	end
	if keika < mado.mitsu then
		return (keika - mado.from) / (mado.mitsu - mado.from)
	end
	if keika <= mado.kieru then
		return 1
	end
	if mado.to <= mado.kieru then
		return 1
	end
	return 1 - (keika - mado.kieru) / (mado.to - mado.kieru)
end

-- 派手な見た目の手元の光の、行動の開始から keika 秒の様子。濃さ（auraOf と同じ窓）と、一番近い判定の時刻への膨らみ
-- （0〜1。判定の時刻の前後 yamaMa 秒の三角）と、その判定が締めか、返しか
function Furinuki.hadeAuraOf(yotei: Yotei, keika: number): (number, number, boolean, boolean)
	local koi = Furinuki.auraOf(yotei.aura, keika)
	local ma = yotei.yamaMa or 0
	local chikai: Ko? = nil
	for _, ko in yotei.ko do
		if not chikai or math.abs(keika - ko.at) < math.abs(keika - chikai.at) then
			chikai = ko
		end
	end
	if not chikai then
		return koi, 0, false, false
	end
	local yama = if ma > 0 then math.clamp(1 - math.abs(keika - chikai.at) / ma, 0, 1) else 0
	return koi, yama, chikai.shime == true, chikai.kaeshi == true
end

-- 受けの集中光の、行動の開始から keika 秒の様子。暈の直径と濃さ（0〜1。0 は出さない）と、芯の直径と濃さ。
-- 出し始めから返しの判定の時刻へ、暈を Kasa から ShinMitsu まで縮めて濃くし（集める）、芯を ShinHajime から ShinMitsu まで
-- 膨らませて濃くする。判定の時刻から to までは暈を消し、芯を ShinOwari まで広げながら（1 − 経過の割合）の2乗で薄くする
function Furinuki.ukeOf(mado: UkeMado, keika: number): (number, number, number, number)
	local uke = Config.Furinuki.Hade.Uke
	if keika < mado.from or keika >= mado.to then
		return 0, 0, 0, 0
	end
	if keika < mado.at then
		local susumi = if mado.at > mado.from then (keika - mado.from) / (mado.at - mado.from) else 1
		local kasa = uke.Kasa + (uke.ShinMitsu - uke.Kasa) * susumi
		local shin = uke.ShinHajime + (uke.ShinMitsu - uke.ShinHajime) * susumi
		return kasa, 0.5 + 0.5 * susumi, shin, 0.6 + 0.4 * susumi
	end
	local susumi = if mado.to > mado.at then (keika - mado.at) / (mado.to - mado.at) else 1
	local nokoru = 1 - susumi
	return 0, 0, uke.ShinMitsu + (uke.ShinOwari - uke.ShinMitsu) * susumi, nokoru * nokoru
end

-- 武器種 bukishu の行動 action（段 step）の弧の決め方。決めていない技なら nil
-- （ガードカウンターは段 GuardCounter.STEP で引く。演出の案 enshutsu が C4 参考案なら、その案の返しの弧。省くと現行）
function Furinuki.defsOf(
	bukishu: string?,
	action: string,
	step: number?,
	enshutsu: GuardCounterEnshutsu.Enshutsu?
): { Config.FurinukiKoDef }?
	if action == GuardCounter.ACTION then
		local kae = GuardCounterEnshutsu.koDefsOf(bukishu or "Shuriken", enshutsu)
		if kae then
			return kae
		end
	end
	local set = Config.Furinuki.Waza[bukishu or "Shuriken"]
	local list = set and set[action]
	local dan = GuardCounter.stepOf(action, step)
	if not list or type(dan) ~= "number" then
		return nil
	end
	return list[dan]
end

-- 伸び縮みさせたタイムライン timeline で、弧の決め方 defs の弧と手元の光を出す予定。base は伸び縮みさせる前のタイムライン
-- （Saki などの秒を同じ倍率で伸び縮みさせる）。見た目 Kiseki の判定が無ければ nil。hade が真なら派手な見た目の予定で、
-- 決め方の Shime が真の判定の最後の回を締めに、Kaeshi が真の判定を返しにし、秒は役目の値（Hade の Yaku）、手元の光の窓は
-- Hade の Aura で決める。返しの弧があれば、行動の開始から最初の返しの判定の時刻の Uke.Nokori 秒後まで受けの集中光を出す。
-- kae はガードカウンターの演出の案で替える分（GuardCounterEnshutsu.furinukiKaeOf）で、返しの弧の役目の値を差し替え、受けの集中光と
-- 手元の光を出さない
function Furinuki.yoteiOf(
	timeline: ActionState.Timeline,
	base: ActionState.Timeline,
	defs: { Config.FurinukiKoDef },
	hade: boolean?,
	kae: GuardCounterEnshutsu.FurinukiKae?
): Yotei?
	local section = Config.Furinuki
	local duration = ActionState.duration(timeline)
	local baseDuration = ActionState.duration(base)
	local ratio = if baseDuration > 0 then duration / baseDuration else 1
	-- 判定の定義から、技の Hits の何番目か（ActionState.hits は timeline.Hits の表をそのまま返す）
	local bangoOf: { [Config.HitDef]: number } = {}
	for index, hit in timeline.Hits or {} do
		bangoOf[hit] = index
	end
	local scheduledHits = ActionState.hits(timeline)
	-- 判定ごとの回数と、今までに数えた回数（締めは最後の回）
	local kaisuOf: { [number]: number } = {}
	for _, scheduled in scheduledHits do
		local bango = bangoOf[scheduled.hit]
		kaisuOf[bango] = (kaisuOf[bango] or 0) + 1
	end
	local kaimeOf: { [number]: number } = {}
	local ko: { Ko } = {}
	local first: number?, last: number? = nil, nil
	-- 最初の返しの判定の時刻（受けの集中光を集め切る時刻）
	local kaeshiAt: number? = nil
	for _, scheduled in scheduledHits do
		local hit = scheduled.hit
		local bango = bangoOf[hit]
		kaimeOf[bango] = (kaimeOf[bango] or 0) + 1
		if hit.Mitame ~= MITAME then
			continue
		end
		first = first or scheduled.at
		last = scheduled.at
		local saigo = kaimeOf[bango] == kaisuOf[bango]
		for _, def in defs do
			if def.Hit ~= bango then
				continue
			end
			local kaeshi = hade == true and def.Kaeshi == true
			local shime = hade == true and def.Shime == true and saigo and not kaeshi
			local kaeYaku = if kaeshi and kae then kae.yaku else nil
			local katachi =
				Furinuki.koOf(HitShape.fromDef(hit.Shape, Config.Hitbox.Height), def, hade, shime, kaeshi, kaeYaku)
			if katachi then
				local yaku = if hade then kaeYaku or Furinuki.yakuOf(shime, kaeshi) else nil
				if kaeshi then
					kaeshiAt = kaeshiAt or scheduled.at
				end
				local saki = if yaku then yaku.Saki else section.Saki
				table.insert(ko, {
					katachi = katachi,
					hit = bango,
					yaw = hit.Yaw or 0,
					at = scheduled.at,
					hajime = math.max(scheduled.at - saki * ratio, 0),
					hirogari = (if yaku then yaku.Hirogari else section.Hirogari) * ratio,
					nokori = (if yaku then yaku.Nokori else section.Nokori) * ratio,
					hade = if yaku then true else nil,
					shime = if yaku then shime else nil,
					kaeshi = if yaku then kaeshi else nil,
					pika = if yaku then section.Hade.PikaNokori * ratio else nil,
					yaku = kaeYaku,
				})
			end
		end
	end
	if not first or not last then
		return nil
	end
	local aura = if hade then section.Hade.Aura else section.Aura
	return {
		ko = ko,
		aura = {
			from = math.max(first - aura.Mae * ratio, 0),
			mitsu = first,
			kieru = last,
			to = math.min(last + aura.Ato * ratio, duration),
		},
		hade = if hade then true else nil,
		yamaMa = if hade then section.Hade.Aura.YamaMa * ratio else nil,
		uke = if kaeshiAt and not (kae and kae.ukeNashi)
			then { from = 0, at = kaeshiAt, to = math.min(kaeshiAt + section.Hade.Uke.Nokori * ratio, duration) }
			else nil,
		auraNashi = if kae and kae.auraNashi then true else nil,
	}
end

-- キャラクター characterId の今の行動（Attribute の Action・ActionStep・ActionDuration）の弧と手元の光。出さない技なら nil。
-- hade が真なら派手な見た目の予定。enshutsu はガードカウンターの演出の案（省くと現行）。
-- ガードカウンターの返しの弧は、武器種で共通の扇から決める（#428。武器種ごとに広げた扇では決めない）。弧は体の近くの武器の振りで、
-- 決めてある弧の大きさを変えない（広げた扇の半径で決めると、刃の縦の弧は判定の高さに収まらずに消える）。武器種の扇は共通の扇を
-- 含む（GuardCounterJikan.spec.luau で確かめる）ので、弧は判定の中のまま。届く広さは、前へ出す効果（GuardCounterEnshutsu）が見せる
function Furinuki.of(
	characterId: string,
	action: string,
	step: number?,
	duration: number?,
	hade: boolean?,
	enshutsu: GuardCounterEnshutsu.Enshutsu?
): Yotei?
	local character = Characters.get(characterId)
	if not character then
		return nil
	end
	local defs = Furinuki.defsOf(character.bukishu, action, step, enshutsu)
	local base = if action == GuardCounter.ACTION
		then GuardCounterJikan.timelineOf(GuardCounterJikan.anOfDuration(duration))
		else KogekiYotei.timelineOf(characterId, action, step, duration)
	if not defs or not base then
		return nil
	end
	local kae = if action == GuardCounter.ACTION
		then GuardCounterEnshutsu.furinukiKaeOf(character.bukishu, enshutsu)
		else nil
	return Furinuki.yoteiOf(KogekiYotei.scaledOf(base, duration), base, defs, hade, kae)
end

return Furinuki
