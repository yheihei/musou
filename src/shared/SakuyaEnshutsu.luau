--!strict
-- 咲耶の通常 3 段（SakuyaUchi・SakuyaKaeshi・SakuyaTobi）の見た目の計算（#430。本人の依頼 2026-12-08「エフェクトない場合は
-- なんらか術っぽいエフェクトが出るようにしといて」を、岩爺と同じ作りの咲耶へ広げた PM判断）。型の定義の Enshutsu
-- （Config.luau の KataEnshutsuDef）と判定の直線（長さ・幅・速さ）から、印の閃き・残光の帯・花びらの輪・桜の粒の大きさと
-- 位置を決める。描くのはクライアントの描き手（KataEgaku/Sakuya.luau）。判定には関わらない（サーバーは読まない）。
--
-- - 飛ぶ手裏剣そのものは判定の見た目（Mitame の Shuriken。NageShurikenController）が今までどおり描く。ここは、その手裏剣の
--   飛ぶ道（投げた手元から判定の直線の端へ。ShurikenMitame.kataMichiOf）の上に足す見た目だけを決める。道の上の位置は、
--   手元からの道のり（スタッド）で表す
-- - どの見た目も、判定の直線の中に収める。横は幅の半分（habaOf）まで、前は手裏剣の届く所（todokuOf。壁で打ち切られた
--   長さ。型の Length を超えない）まで
-- - 型の秒（予備動作）に合わせる見た目は、秒でなく割合で決める（inOf。型の秒が速くなっても同じ姿）。飛ぶ間の位置は、
--   手裏剣と同じ速さ（判定の Speed）から決める。見た目の残る長さは Enshutsu の Nobi・Nokori

local Config = require("./Config")
local KataEnshutsu = require("./KataEnshutsu")
local ShurikenMitame = require("./ShurikenMitame")

local SakuyaEnshutsu = {}

export type Def = Config.KataEnshutsuDef

-- 型ごとの形（種類 = 型の Enshutsu の Kind → 形）。katamuki は閃きの十字の傾き（ラジアン。0 は縦に長い）、wa は手裏剣の
-- 届いた所に花びらの輪を出すか。1 段目は縦に長い十字（上から打ち下ろす）、2 段目は横に長い十字（水平に払う）、3 段目は
-- 斜めの十字と花びらの輪
export type Katachi = { katamuki: number, wa: boolean }
SakuyaEnshutsu.KATACHI = {
	SakuyaUchi = { katamuki = 0, wa = false },
	SakuyaKaeshi = { katamuki = math.pi / 2, wa = false },
	SakuyaTobi = { katamuki = math.pi / 4, wa = true },
} :: { [string]: Katachi }

-- 判定の直線の幅が引けない時の、幅の半分
local HABA_NASHI = 1
-- 印の閃きが灯り始める、予備動作に対する割合
local IN_HAJIME = 0.35
-- 印の閃きの刃の半分の長さ（判定の幅の半分に対する割合。灯り始めと、灯りきった時）
local IN_CHIISAI = 0.16
local IN_OKISA = 0.4
-- 印の閃きが、灯りきるまでに回る角度
local IN_MAWARI = math.rad(135)
-- 投げた時の閃きの、長い刃の半分の長さ（判定の幅の半分に対する割合。広がりきった時）と、短い刃の長い刃に対する割合
local SENKO_OKISA = 0.9
SakuyaEnshutsu.SENKO_MIJIKAI = 0.5
-- 残光の帯の、手裏剣の側の太さ（判定の幅に対する割合）
local OBI_FUTOSA = 0.45
-- 花びらの輪の半径（判定の幅の半分に対する割合）、花びらの長さ（輪の半径に対する割合）と幅（長さに対する割合）、
-- 広がりきるまでに回る角度
local HANA_HANKEI = 0.95
local HANA_NAGASA = 0.55
local HANA_HABA = 0.6
local HANA_MAWARI = math.rad(40)
-- 桜の粒の散る距離の上限（判定の幅の半分に対する割合）と、粒の残る秒の上限（描き手の道具 dogu.chirasu の粒は 0.6 秒まで）
local TSUBU_HIROGARI = 0.9
SakuyaEnshutsu.TSUBU_JUMYO = 0.6

-- 型 kata の判定の直線の幅の半分（スタッド）
function SakuyaEnshutsu.habaOf(kata: Config.KataDef): number
	local hit = kata.Hits[1]
	local width = if hit then hit.Shape.Width else nil
	return if width and width > 0 then width / 2 else HABA_NASHI
end

-- 型 kata の手裏剣の届く長さ（スタッド）。todoita は壁で打ち切られた長さ（個体の Attribute の KataNageNagasa。届いて
-- いなければ nil）。型の判定の直線の長さを超えない
function SakuyaEnshutsu.todokuOf(kata: Config.KataDef, todoita: number?): number
	local nagasa = KataEnshutsu.hankeiOf(kata) or 0
	if todoita then
		return math.clamp(todoita, 0, nagasa)
	end
	return nagasa
end

-- 型 kata の手裏剣の飛ぶ速さ（スタッド/秒）。todoita は個体の Attribute の KataNageHayasa（届いていなければ nil）。
-- 無ければ判定の Speed。どちらも無ければ 0（飛ばない）
function SakuyaEnshutsu.hayasaOf(kata: Config.KataDef, todoita: number?): number
	if todoita and todoita > 0 then
		return todoita
	end
	local hit = kata.Hits[1]
	local speed = if hit then hit.Shape.Speed else nil
	return if speed and speed > 0 then speed else 0
end

-- 予備動作 yobi 秒の型の、出し始めてから t 秒の、打つ手の先の印の閃きの灯り具合（0〜1）。灯る前（予備動作の IN_HAJIME の
-- 割合まで）と、投げた後は nil
function SakuyaEnshutsu.inOf(yobi: number, t: number): number?
	local hajime = yobi * IN_HAJIME
	if yobi <= 0 or t < hajime or t >= yobi then
		return nil
	end
	return math.clamp((t - hajime) / (yobi - hajime), 0, 1)
end

-- 灯り具合 a（0〜1）の印の閃きの、刃の半分の長さ（スタッド。haba は判定の幅の半分）と、回った角度（ラジアン）
function SakuyaEnshutsu.inKatachiOf(haba: number, a: number): (number, number)
	local c = math.clamp(a, 0, 1)
	return haba * (IN_CHIISAI + (IN_OKISA - IN_CHIISAI) * c), IN_MAWARI * c
end

-- 投げてから t 秒の、手元の閃きの長い刃の半分の長さ（スタッド。haba は判定の幅の半分）と濃さ（0〜1）。Nobi 秒で広がり
-- きり、Nokori 秒で消える。消えた後は nil
function SakuyaEnshutsu.senkoOf(def: Def, haba: number, t: number): (number?, number?)
	local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
	if not hirogari or not kosa then
		return nil, nil
	end
	return haba * SENKO_OKISA * hirogari, kosa
end

-- 残光の帯の、手裏剣の側の太さ（スタッド。haba は判定の幅の半分）
function SakuyaEnshutsu.obiFutosaOf(haba: number): number
	return haba * 2 * OBI_FUTOSA
end

-- 投げてから keika 秒の、残光の帯の先（手裏剣の今の所）と後ろの端の、手元からの道のり（スタッド）。kyori は飛ぶ道の長さ、
-- hayasa は飛ぶ速さ。後ろの端は Nokori 秒前に手裏剣のいた所（届いた後は、後ろの端が先へ追いついて帯が消える）
function SakuyaEnshutsu.obiOf(def: Def, kyori: number, hayasa: number, keika: number): (number, number)
	local saki = ShurikenMitame.kyoriOf(kyori, hayasa, keika)
	local ato = ShurikenMitame.kyoriOf(kyori, hayasa, keika - def.Nokori)
	return saki, math.min(ato, saki)
end

-- 手裏剣が飛ぶ道の端へ届くまでの秒（投げてから。手裏剣の見た目と同じ ShurikenMitame.jikanOf）
function SakuyaEnshutsu.tobuByoOf(kyori: number, hayasa: number): number
	return ShurikenMitame.jikanOf(kyori, hayasa)
end

-- 投げてから、飛ぶ間の見た目が全部消えるまでの秒。帯は届いてから Nokori 秒、花びらの輪（wa が true の型）は届いてから
-- Nobi + Nokori 秒
function SakuyaEnshutsu.owariOf(def: Def, kyori: number, hayasa: number, wa: boolean): number
	local nokoru = if wa then KataEnshutsu.nagasaOf(def) else def.Nokori
	return SakuyaEnshutsu.tobuByoOf(kyori, hayasa) + nokoru
end

-- 花びらの輪の半径（スタッド。haba は判定の幅の半分、kyori は飛ぶ道の長さ）。飛ぶ道が短い時（壁のすぐ前）は、道の半分まで
function SakuyaEnshutsu.hanaHankeiOf(haba: number, kyori: number): number
	return math.max(math.min(haba * HANA_HANKEI, kyori / 2), 0)
end

-- 花びらの輪の中心の、手元からの道のり（スタッド）。手裏剣の届く端から輪の半径だけ手前（輪の縁が端を越えない）
function SakuyaEnshutsu.hanaChushinOf(haba: number, kyori: number): number
	return math.max(kyori - SakuyaEnshutsu.hanaHankeiOf(haba, kyori), 0)
end

-- 花びら 1 枚の置き方。oku は輪の中心から花びらの真ん中までの距離、nagasa は花びらの長さ（外へ向く）、haba は幅、
-- kosa は濃さ（0〜1）、mawari は輪の回った角度（ラジアン）
export type Hana = { oku: number, nagasa: number, haba: number, kosa: number, mawari: number }

-- 手裏剣が届いてから u 秒の、半径 hankei の花びらの輪の花びらの置き方。花びらの外の角が、Nobi 秒で輪の半径まで広がり、
-- Nokori 秒で消える（外の角は輪の半径を越えない）。届く前と消えた後は nil
function SakuyaEnshutsu.hanaOf(def: Def, hankei: number, u: number): Hana?
	local hirogari, kosa = KataEnshutsu.hirogariOf(def, u)
	if not hirogari or not kosa or hankei <= 0 then
		return nil
	end
	local soto = hankei * hirogari
	local nagasa = math.min(hankei * HANA_NAGASA, soto)
	local haba = nagasa * HANA_HABA
	-- 外の角（花びらの先の両端）が、中心から soto の所に来る
	local saki = math.sqrt(math.max(soto * soto - haba * haba / 4, 0))
	return {
		oku = math.max(saki - nagasa / 2, 0),
		nagasa = nagasa,
		haba = haba,
		kosa = kosa,
		mawari = HANA_MAWARI * hirogari,
	}
end

-- 花びら hana の、輪の中心からいちばん遠い角までの距離（スタッド）
function SakuyaEnshutsu.hanaSotoOf(hana: Hana): number
	local saki = hana.oku + hana.nagasa / 2
	return math.sqrt(saki * saki + hana.haba * hana.haba / 4)
end

-- 桜の粒の散る速さ（スタッド/秒。haba は判定の幅の半分）。粒が残る間（TSUBU_JUMYO 秒まで）に、判定の幅の中に散る
function SakuyaEnshutsu.tsubuHayasaOf(haba: number): number
	return haba * TSUBU_HIROGARI / SakuyaEnshutsu.TSUBU_JUMYO
end

return SakuyaEnshutsu
