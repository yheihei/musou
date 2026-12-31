--!strict
-- サーバーが置く置物（攻城兵器 #303、櫓と罠の置物 #304）の見た目の形の表。見た目の種類（置物の表の欄 mitame。Heiki.luau）
-- と状態から、部品の並びと動かし方を返す。Roblox の API は使わない。秒と振れ幅は Config.luau の OkimonoMitame 節。
-- 描くのはクライアントの描き手（OkimonoEgakuController）で、サーバーは今の状態（Attribute）だけを書く。
--
-- 決まり
-- - 部品は城の部品の表（Iga2ShinShiro.luau の Buhin）と同じ形。位置は模型の足もとの真ん中から（x は右、y は地面からの高さ、
--   z は後ろが +。模型の正面は −z）。向きは yaw・pitch・roll（度。Ry(yaw) · Rx(pitch) · Rz(roll)）。描き手は、置物の場所と
--   向き（サーバーの Attribute の Ichi・Muki）の CFrame に、この局所の CFrame を掛ける
-- - 部品のまとまり（Buhin.group）は、動かす節（Fushi）の名前。Karada は動かさない部品
-- - 節は、守っている間（Katachi.ugoku が true の状態）だけ kamae の小さな動きを続け、ほかの状態では ato の値で止まる。
--   一度きりの動き（Ichido）の間は、秒の割合（0〜1）で引く値の並び ichido をたどる（fushiAtai）
-- - 一度きりの動きは、状態が mae から ato へ変わった瞬間を描き手が見た時だけ出す（ichidoKa）。初めから ato の置物
--   （途中参加・描き手が後から起きた時）は、働き終えた静かな姿だけ
-- - 飛ぶ物（Tobu。石・火矢・矢）は、狙う先（サーバーの Attribute の Nerai1・Nerai2…）へ弧を描いて飛ぶ（tobuIchiOf）。
--   狙う先は、表の欄 nerai の働き（Mon = 門を開ける働きの門、Yagura = 櫓を崩す働きの櫓）の場所（neraiOf。門や櫓の
--   Instance は探さない）
-- - 門の前まで進んで打つ種類（#312。種類の行の欄 susumu。今は衝車）は、一度きりの動きの前に、模型ごと狙う先（門）の手前
--   まで進み（車輪の節が転がる・足もとに土煙）、止まってから節の一度きりの動き（丸太が 3 回打つ）をして、終わったら門の脇へ
--   寄せて止まる。働いた後の止まった姿も寄せた所に描く（atoIchiOf）。秒は susumuJikokuOf が、置物から門までの距離と Config の
--   SusumuHayasa・IchidoByo・YoseByo から決める。門が開くのは最後の一打の時（monAkeruMachiOf。サーバーの HeikiService が
--   この秒だけ待ってから働きを起こす。兵器 ID では分けない）
-- - 守っている間に撃ち続ける種類（#345。種類の行の欄 utsu。投石機と火矢台）は、兵器の表の行の欄 utsu（Heiki.luau。撃つ
--   間隔と着弾の場所）の秒ごとに、節の撃つ動き（Fushi.utsu。腕を振る）をして飛ぶ物を放す。n 発目を放す秒と着く秒は
--   utsuByoOf、着弾のずれは utsuZureOf（サーバーの HeikiService が着弾の当たりを出すのと同じ計算。兵器が出た時刻は、
--   サーバーが Attribute の UtsuAt に workspace:GetServerTimeNow() で書く）。守っている間は撃ち続ける先を向き、働いた時に
--   Config の MukiByo 秒で狙う先へ向きを変えてから一度きりの動きを始める
--   - 着く所の中心は、撃つたびにサーバーが放す時に決める（敵の下忍の個体が固まっている所へ寄せる。Heiki.yoseOf。#345 の
--     PM判断 2026-12-06）。サーバーは、発の番号と場所を 1 つの値（utsuMatoTextOf）で Attribute の UtsuMato に書き、描き手は
--     その発の番号の値（utsuMatoOf）が届いてから弧を描く。着弾のずれ utsuZureOf は、この中心に足す
-- - 部品の数は、飛ぶ物を含めて 1 種 BUHIN_MAX まで（検査 OkimonoMitame.spec.luau が固定する）
-- - 兵器 ID・ステージ ID の分岐は書かない。足すときは、種類の行（TEIGI）と形（KUMU）だけ

local Config = require("./Config")
local Iga2ShinShiro = require("./Iga2ShinShiro")

local D = Iga2ShinShiro.dogu

export type Buhin = Iga2ShinShiro.Buhin

-- 節（動かす部品のまとまり）。shurui は動かし方: MawasuX・MawasuY は軸の位置 (x, y, z) を通る局所の X・Y 軸まわりに回す
-- （値は度）、SuberuZ・SuberuY は局所の Z・Y へ滑らせる（値はスタッド）
export type Fushi = {
	shurui: "MawasuX" | "MawasuY" | "SuberuZ" | "SuberuY",
	x: number,
	y: number,
	z: number,
	-- 守っている間の小さな動き。値 = naka + haba × Config の KamaeHaba（倍率）× sin(2π × 秒 ÷ (Config の KamaeShuki × shuki))
	naka: number,
	haba: number,
	shuki: number,
	-- 働いた後・壊れた後の止まった値
	ato: number,
	-- 一度きりの動きの値の並び（{ 秒の割合 0〜1, 値 }。間は線でつなぐ）。省くと、一度きりの動きの間も ato
	ichido: { { number } }?,
	-- 車輪の半径（#312）。書くと、どの状態でも、模型が前へ転がった距離（スタッド）÷ この半径だけ回す（kamae・ato・ichido は
	-- 見ない。進まない間は 0 度）
	korogaru: number?,
	-- 守っている間に撃ち続ける種類の、1 発ごとの撃つ動きの値の並び（#345。{ 撃つ動きの始めからの秒, 値 }。間は線でつなぐ）。
	-- 並びの秒の外は、守っている間の小さな動き。始めと終わりの値は naka にそろえる
	utsu: { { number } }?,
}

export type Katachi = {
	buhin: { Buhin },
	fushi: { [string]: Fushi },
	-- この状態の間、節を kamae の小さな動きで動かし続けるか
	ugoku: boolean,
	-- 動かす部品（Karada のほかのまとまりの部品）の数
	ugokuKazu: number,
}

-- 飛ぶ物。kara は出る所（模型の局所）、karaHaba は出る所を左右に並べる幅、sakiTakasa は狙う先の地面からの高さ、chirashi は
-- 狙う先での散らばり（スタッド）。秒と弧の高さは Config（TobuHajime・TobuKankaku・TobuByo・TobuTakasa）
export type Tobu = {
	kazu: number,
	kara: { number },
	karaHaba: number,
	sakiTakasa: number,
	chirashi: number,
	shape: string,
	size: { number },
	color: { number },
	material: string,
	-- 火を付けるか（火矢）と、着いた所に土煙を出すか
	hi: boolean,
	chakudan: boolean,
	-- 後ろに引く尾（Trail）の色（#345。尾の長さは Config の TobuO。省くと部品の色）
	o: { number }?,
}

-- 守っている間に撃ち続ける動き（#345。撃つ間隔と着弾の場所は、兵器の表 Heiki.luau の行の欄 utsu）
export type Utsu = {
	-- 1 発で飛ばす物（kazu 個を karaHaba に並べて放し、着弾の周りの chirashi の四角へ散らす）
	tobu: Tobu,
	-- 放してから構え直すまで隠す部品の名前と、隠す秒（投石機の腕の石）
	kakusu: string?,
	kakusuByo: number,
	-- 着弾の土煙の粒の数と大きさ（1 発に 1 回。0 は出さない）
	kemuriKazu: number,
	kemuriOkisa: number,
	-- 着いた所に残す小さな火の秒（飛ぶ物 1 つごと。0 は残さない）
	hiByo: number,
	-- 放す時と着いた時の音（Sounds.luau の登録表の名前。1 発に 1 回）
	hanatsuOto: string?,
	chakudanOto: string?,
}

-- 土煙。toki は一度きりの動きの秒の割合（0〜1）、(x, y, z) は模型の局所、kazu は粒の数、okisa は粒の大きさ
export type Kemuri = { toki: number, x: number, y: number, z: number, kazu: number, okisa: number }

-- 一度きりの動き。utsu は、狙う先（門）を打つ時（節の一度きりの動きの秒の割合。#312）。打つたびに門の扉が揺れて音が鳴り
-- （oto は Sounds.luau の登録表の名前）、最後の一打で門が開く
export type Ichido = {
	mae: string,
	ato: string,
	tobu: Tobu?,
	kemuri: { Kemuri },
	utsu: { number }?,
	oto: string?,
}

-- 門の前まで進んで打つ動き（#312）
export type Susumu = {
	-- 止まる所。狙う先（門の口の真ん中）から手前へこの距離（模型の足もとの真ん中まで）
	temae: number,
	-- 打ち終えた後に寄せる所。狙う先から手前へ yoseTemae、模型の右（+x）へ yoseYoko
	yoseTemae: number,
	yoseYoko: number,
	-- 寄せる間に鼻を振る角度（度。下がりながら向きを変え、終わりは門を向く）
	furu: number,
	-- 進む間の足もとの土煙（kankaku スタッド進むごとに 1 回。kazu は粒の数、okisa は粒の大きさ）
	kemuriKankaku: number,
	kemuriKazu: number,
	kemuriOkisa: number,
	-- 打つたびに門の扉が揺れる幅（スタッド）と秒
	yureHaba: number,
	yureByo: number,
}

-- 進む動きの秒（一度きりの動きを始めた時から）。tomaru は門の前に止まる（打ち始める）、utsu は打つ、akeru は門が開く
-- （最後の一打）、yoseru は寄せ始める、owari は寄せ終わる
export type SusumuJikoku = { tomaru: number, utsu: { number }, akeru: number, yoseru: number, owari: number }

export type Teigi = {
	shurui: string,
	-- 見た目のある状態（サーバーの Attribute の Jotai の値）→ 姿
	sugata: { [string]: string },
	-- 狙う先を出す働き（省くと狙う先なし。向きは 0）
	nerai: ("Mon" | "Yagura")?,
	ichido: Ichido?,
	-- 一度きりの動きの前に、狙う先（門）の前まで進む（#312）
	susumu: Susumu?,
	-- 守っている間に撃ち続ける（#345）
	utsu: Utsu?,
}

local OkimonoMitame = {}

-- 描き手が見張るフォルダ（workspace の下）の名前。置物の Model の Attribute の Mitame が種類
OkimonoMitame.FOLDERS = { "Heiki", "Wana", "HiTsuke" }
-- 描き手が部品を組むフォルダ（workspace の下。クライアントだけ）と、確認用の Attribute（足した部品の数・動かす部品の数・
-- 一度きりの動きを出した回数）
OkimonoMitame.EGAKU_FOLDER = "OkimonoEgaku"
OkimonoMitame.BUHIN_ATTRIBUTE = "Buhin"
OkimonoMitame.UGOKU_ATTRIBUTE = "Ugoku"
OkimonoMitame.ICHIDO_ATTRIBUTE = "Ichido"
-- 守っている間に撃ち続ける動き（#345）の確認用の Attribute（描き手のフォルダ。この画面で放した発の数と、着いた発の数）
OkimonoMitame.UTSU_ATTRIBUTE = "Utsu"
OkimonoMitame.CHAKUDAN_ATTRIBUTE = "Chakudan"
-- 撃ち続ける兵器の、いちばん新しく放した発の着く所（サーバーの錨の箱の Model の Attribute。「発の番号:x:y:z」。
-- utsuMatoTextOf・utsuMatoOf。#345 の PM判断 2026-12-06）
OkimonoMitame.UTSU_MATO_ATTRIBUTE = "UtsuMato"
-- 兵器の頭上の帯（サーバーの錨の箱に付く BillboardGui。HeikiService）の名前。描き手が、模型が錨の箱から離れた時（門の前へ
-- 進んだ衝車。#312）に、自分の画面でだけ模型の上へずらす
OkimonoMitame.OBI = "Obi"
-- 低い画質の設定と重い端末で、土煙の粒の数に掛ける割合（tsubuKazuOf）
OkimonoMitame.HIKUI_TSUBU = 0.5
-- 1 種の部品の数の上限（飛ぶ物を含む）と、残骸に残す部品の数の上限
OkimonoMitame.BUHIN_MAX = 80
OkimonoMitame.ZANGAI_MAX = 30
-- 残骸の上の端の高さの上限（低い残骸）
OkimonoMitame.ZANGAI_TAKASA = 5

local KARADA = "Karada"
OkimonoMitame.KARADA = KARADA
-- 姿（種類の行の欄 sugata の値）。KAMAE は節を小さく動かし続ける姿、ATO は働いた後の止まった姿、ZANGAI は KAMAE の姿の
-- 部品を崩した残骸（zangaiOf。形を組む関数には ZANGAI を渡す）。ほかの値は、形を組む関数がそのまま受け取る
local KAMAE, ATO, ZANGAI = "Kamae", "Ato", "Zangai"

local KI = { 120, 90, 60 }
local KI_KOI = { 78, 56, 38 }
local TETSU = { 58, 60, 66 }
local NAWA = { 176, 150, 100 }
local ISHI = { 124, 124, 130 }
local KAWA = { 104, 66, 46 }
local AO = { 60, 84, 140 }
local HADA = { 222, 184, 150 }
local HI = { 255, 150, 60 }
local AKA = { 170, 50, 40 }
-- 油の沢の甕（素焼きの赤茶。首と縁は濃い色）と油（琥珀色。#313。前の黒に近い色は遠目で地面と区別できなかった）
local TSUBO = { 156, 92, 56 }
local TSUBO_KOI = { 70, 52, 40 }
local ABURA = { 214, 150, 36 }
local SHIKKUI = { 150, 152, 162 }
-- 飛ぶ物の尾の色（石は土の色、火矢は火の色）
local O_TSUCHI = { 214, 200, 170 }
local O_HI = { 255, 170, 80 }

type Kumi = Iga2ShinShiro.Kumi
type Opt = {
	yaw: number?,
	pitch: number?,
	roll: number?,
	shape: string?,
	transparency: number?,
	akari: Iga2ShinShiro.Akari?,
	honoo: Iga2ShinShiro.Honoo?,
	tooku: boolean?,
}

local function kumiOf(): Kumi
	return D.kumiOf({
		kukakuSizeX = 0,
		kukakuSizeZ = 0,
		kyoten = {},
		tsunagari = {},
		mon = {},
		heitanTsunagari = {},
		gun = {},
		honjin = {},
	}, 1)
end

-- 箱。(x, z) を中心に、下の端 y0 から高さ sy
local function hako(
	k: Kumi,
	group: string,
	name: string,
	x: number,
	y0: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: { number },
	material: string,
	opt: Opt?
)
	D.oku(k, group, name, x, y0 + sy / 2, z, sx, sy, sz, color, material, opt)
end

-- 円柱（中心 (x, y, z)、長さ nagasa、直径 d）。jiku は軸の向き: X は左右、Y は縦、Z は前後
local function maru(
	k: Kumi,
	group: string,
	name: string,
	x: number,
	y: number,
	z: number,
	nagasa: number,
	d: number,
	jiku: "X" | "Y" | "Z",
	color: { number },
	material: string
)
	D.oku(k, group, name, x, y, z, nagasa, d, d, color, material, {
		shape = "Cylinder",
		yaw = if jiku == "Z" then 90 else nil,
		roll = if jiku == "Y" then 90 else nil,
	})
end

-- 球（中心 (x, y, z)、直径 d）
local function tama(
	k: Kumi,
	group: string,
	name: string,
	x: number,
	y: number,
	z: number,
	d: number,
	color: { number },
	material: string,
	opt: Opt?
)
	D.oku(k, group, name, x, y, z, d, d, d, color, material, { shape = "Ball", honoo = if opt then opt.honoo else nil })
end

-- 2 点を結ぶ角材（太さ futosa）。部品のローカルの X を 2 点の向きに合わせる: Ry(yaw) · Rz(roll) でローカルの X は
-- (cos roll · cos yaw, sin roll, −cos roll · sin yaw) を向く
local function bo(
	k: Kumi,
	group: string,
	name: string,
	x1: number,
	y1: number,
	z1: number,
	x2: number,
	y2: number,
	z2: number,
	futosa: number,
	color: { number },
	material: string
)
	local dx, dy, dz = x2 - x1, y2 - y1, z2 - z1
	local nagasa = math.sqrt(dx * dx + dy * dy + dz * dz)
	D.oku(k, group, name, (x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2, nagasa, futosa, futosa, color, material, {
		yaw = math.deg(math.atan2(-dz, dx)),
		roll = math.deg(math.asin(dy / nagasa)),
	})
end

-- 味方の旗（竿と布。布は節 Hata で揺らす）。(x, z) に、下の端 y0 から高さ takasa の竿
local function hata(k: Kumi, x: number, y0: number, z: number, takasa: number)
	hako(k, KARADA, "Sao", x, y0, z, 0.3, takasa, 0.3, KI_KOI, "Wood")
	hako(k, "Hata", "Nuno", x, y0 + takasa - 2.4, z + 1.3, 0.12, 2.2, 2.6, AO, "Fabric")
end

local function hataFushi(x: number, y: number, z: number): Fushi
	return { shurui = "MawasuY", x = x, y = y, z = z, naka = 0, haba = 12, shuki = 0.7, ato = 0 }
end

--------------------------------------------------------------------------------------------------------------------
-- 形（種類ごと。sugata は姿。KAMAE は守っている間の姿、ATO は働いた後の姿）
--------------------------------------------------------------------------------------------------------------------

-- 衝車。屋根つきの車に、丸太（節 Maruta。前後に滑る）を綱で吊る。車輪（節 SharinMae・SharinUshiro。門の前へ進む間に転がる。
-- #312）は、転がるのが見えるよう、外の面に鉄の桟を十字に付ける
local SHARIN_HANKEI = 1.6
local SHARIN_Z = 4
local function shosha(k: Kumi, sugata: string): { [string]: Fushi }
	for _, muki in { -1, 1 } do
		hako(k, KARADA, "Dai", muki * 3.2, 1.6, 0, 0.8, 0.8, 13, KI, "Wood")
		hako(k, KARADA, "Hari", muki * 3.2, 8.4, 0, 0.7, 0.7, 11, KI, "Wood")
		-- 屋根（外の端を下げる）
		D.oku(k, KARADA, "Yane", muki * 2, 9.9, 0, 4.8, 0.4, 12.4, KAWA, "Fabric", { roll = -muki * 30 })
		for _, mae in { -1, 1 } do
			local group = if mae < 0 then "SharinMae" else "SharinUshiro"
			local d = SHARIN_HANKEI * 2
			maru(k, group, "Sharin", muki * 4.1, SHARIN_HANKEI, mae * SHARIN_Z, 0.8, d, "X", KI_KOI, "Wood")
			hako(k, KARADA, "Hashira", muki * 3.2, 2.4, mae * 4.5, 0.7, 6, 0.7, KI, "Wood")
		end
	end
	for _, z in { -5, 0, 5 } do
		hako(k, KARADA, "Yoko", 0, 1.6, z, 7.2, 0.7, 0.8, KI, "Wood")
	end
	hako(k, KARADA, "Mune", 0, 10.8, 0, 0.6, 0.6, 12.6, KI_KOI, "Wood")
	for _, z in { -3, 3 } do
		hako(k, KARADA, "Tsuri", 0, 5.4, z, 0.2, 5.4, 0.2, NAWA, "Fabric")
	end
	hata(k, 3.2, 9.1, 5.2, 5.4)
	maru(k, "Maruta", "Maruta", 0, 4.6, -1, 14, 1.8, "Z", KI_KOI, "Wood")
	maru(k, "Maruta", "Atama", 0, 4.6, -8.6, 1.6, 2.3, "Z", TETSU, "Metal")
	for _, z in { -4.5, 3 } do
		maru(k, "Maruta", "Taga", 0, 4.6, z, 0.5, 2, "Z", TETSU, "Metal")
	end
	-- 車輪の桟（縦と横の十字。車輪の外の面から少し出す）。残骸の元の並びには入れない（残骸の形と広がりを前のまま保つ。
	-- 広がり hankeiOf は、城の見た目の表が置物の周りを空ける幅に使う）
	for _, muki in if sugata == ZANGAI then {} else { -1, 1 } do
		for _, mae in { -1, 1 } do
			local group = if mae < 0 then "SharinMae" else "SharinUshiro"
			local x, z = muki * 4.5, mae * SHARIN_Z
			local nagasa = SHARIN_HANKEI * 2 - 0.3
			D.oku(k, group, "San", x, SHARIN_HANKEI, z, 0.16, nagasa, 0.4, TETSU, "Metal")
			D.oku(k, group, "San", x, SHARIN_HANKEI, z, 0.16, 0.4, nagasa, TETSU, "Metal")
		end
	end
	local function sharin(mae: number): Fushi
		return {
			shurui = "MawasuX",
			x = 0,
			y = SHARIN_HANKEI,
			z = mae * SHARIN_Z,
			naka = 0,
			haba = 0,
			shuki = 1,
			ato = 0,
			korogaru = SHARIN_HANKEI,
		}
	end
	return {
		SharinMae = sharin(-1),
		SharinUshiro = sharin(1),
		-- 守っている間は、門へ向けて丸太を引いて構える（#345。引いた 3 の前後に小さく揺れる）。働いたら、引いたまま門の前へ
		-- 進み（#312）、引いて（+）打つ（−）を 3 回
		Maruta = {
			shurui = "SuberuZ",
			x = 0,
			y = 0,
			z = 0,
			naka = 3,
			haba = 0.4,
			shuki = 1,
			ato = 0,
			ichido = {
				{ 0, 3 },
				{ 0.2, 3.6 },
				{ 0.27, -5 },
				{ 0.45, 3.6 },
				{ 0.52, -5 },
				{ 0.7, 3.6 },
				{ 0.77, -5 },
				{ 1, 0 },
			},
		},
		Hata = hataFushi(3.2, 0, 5.2),
	}
end

-- 投石機。台と 2 組の合掌の上の軸に、腕（節 Ude。軸まわりに回る）。腕の前の端に錘、後ろの端に綱と石。働いた後は石が無く、
-- 腕が立つ
local UDE_JIKU = 9
local function tosekiki(k: Kumi, sugata: string): { [string]: Fushi }
	for _, muki in { -1, 1 } do
		hako(k, KARADA, "Dai", muki * 3, 0.4, 0, 0.9, 0.9, 14, KI, "Wood")
		bo(k, KARADA, "Gassho", muki * 3, 1.3, -4, muki * 3, UDE_JIKU, 0, 0.7, KI, "Wood")
		bo(k, KARADA, "Gassho", muki * 3, 1.3, 4, muki * 3, UDE_JIKU, 0, 0.7, KI, "Wood")
		for _, mae in { -1, 1 } do
			maru(k, KARADA, "Sharin", muki * 3.9, 1, mae * 5.4, 0.7, 2, "X", KI_KOI, "Wood")
		end
	end
	for _, z in { -6, 0, 6 } do
		hako(k, KARADA, "Yoko", 0, 0.4, z, 7, 0.8, 0.9, KI, "Wood")
	end
	maru(k, KARADA, "Jiku", 0, UDE_JIKU, 0, 7.4, 0.7, "X", TETSU, "Metal")
	maru(k, KARADA, "Makiage", 0, 1.9, 6.4, 5, 1.4, "X", KI_KOI, "Wood")
	-- 次の石
	tama(k, KARADA, "IshiYama", 4.9, 0.9, 4.6, 1.8, ISHI, "Slate")
	tama(k, KARADA, "IshiYama", 5.4, 0.8, 6.3, 1.6, ISHI, "Slate")
	tama(k, KARADA, "IshiYama", 4.4, 0.8, 6.6, 1.6, ISHI, "Slate")
	hata(k, -3, 0.4, 6.6, 9)
	-- 腕は、値 0 で水平（短い端が前）。構えは長い端を後ろへ下げた 40 度、働いた後は長い端を上へ立てた −90 度
	hako(k, "Ude", "Ude", 0, UDE_JIKU - 0.4, 3.25, 0.8, 0.8, 13.5, KI_KOI, "Wood")
	hako(k, "Ude", "Omori", 0, UDE_JIKU - 3.4, -3.4, 3, 3, 3, TETSU, "Metal")
	hako(k, "Ude", "Tsuna", 0, UDE_JIKU - 0.1, 11, 0.2, 0.2, 2.4, NAWA, "Fabric")
	if sugata ~= ATO then
		tama(k, "Ude", "Ishi", 0, UDE_JIKU - 0.5, 11.6, 2.2, ISHI, "Slate")
	end
	return {
		Ude = {
			shurui = "MawasuX",
			x = 0,
			y = UDE_JIKU,
			z = 0,
			naka = 40,
			haba = 1.5,
			shuki = 1,
			ato = -90,
			ichido = {
				{ 0, 40 },
				{ 0.1, -70 },
				{ 0.17, -118 },
				{ 0.32, -76 },
				{ 0.5, -100 },
				{ 0.72, -86 },
				{ 1, -90 },
			},
			-- 守っている間の 1 発（#345）: 0.3 秒で振り切って放し、揺れが収まったら 2 秒かけて腕を巻き下ろす（4.4 秒。
			-- 撃つ間隔 6 秒の内）
			utsu = {
				{ 0, 40 },
				{ 0.3, -70 },
				{ 0.5, -118 },
				{ 0.95, -76 },
				{ 1.45, -100 },
				{ 2, -88 },
				{ 2.4, -90 },
				{ 4.4, 40 },
			},
		},
		Hata = hataFushi(-3, 0, 6.6),
	}
end

-- 火矢台。台の上の斜めの棚に矢を並べ、脇に火種の篝（炎の玉は節 Hi で揺れる）と油壺。働いた後は棚の矢が無い
local YA_KAZU = 10
local function hiyadai(k: Kumi, sugata: string): { [string]: Fushi }
	hako(k, KARADA, "Dai", 0, 1.2, 0, 8, 0.6, 6, KI, "WoodPlanks")
	for _, muki in { -1, 1 } do
		for _, mae in { -1, 1 } do
			hako(k, KARADA, "Ashi", muki * 3.4, 0, mae * 2.4, 0.7, 1.2, 0.7, KI_KOI, "Wood")
		end
		hako(k, KARADA, "Sasae", muki * 3, 1.8, -2, 0.5, 3.4, 0.5, KI_KOI, "Wood")
		-- 前の楯
		D.oku(k, KARADA, "Tate", muki * 2.3, 1.5, -4.3, 3.8, 3, 0.4, KI_KOI, "WoodPlanks", { pitch = -10 })
	end
	-- 棚（前を上げる）と矢と穂先の火
	local pitch = 35
	local c, s = math.cos(math.rad(pitch)), math.sin(math.rad(pitch))
	D.oku(k, KARADA, "Tana", 0, 4, -0.5, 7.4, 0.4, 5, KI, "WoodPlanks", { pitch = pitch })
	if sugata ~= ATO then
		for i = 1, YA_KAZU do
			local x = -3.15 + 0.7 * (i - 1)
			D.oku(k, KARADA, "Ya", x, 4.55, -0.75, 0.22, 0.22, 4.6, NAWA, "Wood", { pitch = pitch })
			D.oku(k, KARADA, "Hosaki", x, 4.55 + 2.3 * s, -0.75 - 2.3 * c, 0.4, 0.4, 0.7, HI, "Neon", { pitch = pitch })
		end
	end
	-- 火種の篝（3 本の脚・籠・炎）
	for i = 0, 2 do
		local kaku = math.rad(i * 120 + 30)
		bo(
			k,
			KARADA,
			"KagariAshi",
			5.3 + 1.1 * math.cos(kaku),
			0,
			1.6 + 1.1 * math.sin(kaku),
			5.3,
			2.8,
			1.6,
			0.3,
			TETSU,
			"Metal"
		)
	end
	maru(k, KARADA, "Kago", 5.3, 3, 1.6, 0.9, 1.7, "Y", TETSU, "Metal")
	tama(k, "Hi", "Hi", 5.3, 3.7, 1.6, 1.1, HI, "Neon", { honoo = { okisa = 1, kemuri = false } })
	maru(k, KARADA, "Tsubo", -5.2, 0.9, 1.6, 1.8, 1.5, "Y", KI_KOI, "Slate")
	tama(k, KARADA, "TsuboKuchi", -5.2, 1.9, 1.6, 1, KI_KOI, "Slate")
	hata(k, -3.6, 1.8, 2.6, 7)
	return {
		Hi = { shurui = "SuberuY", x = 0, y = 0, z = 0, naka = 0, haba = 0.08, shuki = 0.2, ato = 0 },
		Hata = hataFushi(-3.6, 0, 2.6),
	}
end

-- 井楼。4 本の柱を貫と筋交いで組んだ高い塔。上の台に欄干と屋根、兵 2 人（節 Hei1・Hei2。上下に動く）。後ろに梯子
local SEIRO_TAKASA = 20
local function seiroHaba(y: number): number
	return 3.5 - 0.9 * y / SEIRO_TAKASA
end
local function seiro(k: Kumi, _sugata: string): { [string]: Fushi }
	local ue = seiroHaba(SEIRO_TAKASA)
	for _, muki in { -1, 1 } do
		for _, mae in { -1, 1 } do
			bo(k, KARADA, "Hashira", muki * 3.5, 0, mae * 3.5, muki * ue, SEIRO_TAKASA, mae * ue, 0.7, KI, "Wood")
			maru(k, KARADA, "Sharin", muki * 4.1, 1, mae * 3.5, 0.6, 2, "X", KI_KOI, "Wood")
			hako(k, KARADA, "YaneHashira", muki * 3.4, SEIRO_TAKASA + 0.5, mae * 3.4, 0.4, 3.6, 0.4, KI_KOI, "Wood")
		end
	end
	-- 貫（3 段 × 4 面）と筋交い（下の 2 段 × 4 面）
	for dan = 1, 3 do
		local y = dan * 5
		local h = seiroHaba(y)
		for _, muki in { -1, 1 } do
			hako(k, KARADA, "Nuki", 0, y - 0.25, muki * h, h * 2 + 0.6, 0.5, 0.5, KI_KOI, "Wood")
			hako(k, KARADA, "Nuki", muki * h, y - 0.25, 0, 0.5, 0.5, h * 2 + 0.6, KI_KOI, "Wood")
		end
		if dan <= 2 then
			local shita = seiroHaba(y - 5)
			for _, muki in { -1, 1 } do
				bo(k, KARADA, "Sujikai", -shita, y - 4.6, muki * shita, h, y - 0.4, muki * h, 0.35, KI, "Wood")
				bo(k, KARADA, "Sujikai", muki * shita, y - 4.6, -shita, muki * h, y - 0.4, h, 0.35, KI, "Wood")
			end
		end
	end
	hako(k, KARADA, "Yuka", 0, SEIRO_TAKASA, 0, 7.6, 0.5, 7.6, KI, "WoodPlanks")
	for _, muki in { -1, 1 } do
		hako(k, KARADA, "Rankan", 0, SEIRO_TAKASA + 0.5, muki * 3.65, 7.6, 1.7, 0.3, KI_KOI, "WoodPlanks")
		hako(k, KARADA, "Rankan", muki * 3.65, SEIRO_TAKASA + 0.5, 0, 0.3, 1.7, 7, KI_KOI, "WoodPlanks")
	end
	-- 屋根（くさびは +Z の側が高い端。棟を真ん中に寄せる）
	D.oku(k, KARADA, "Yane", 0, SEIRO_TAKASA + 5.1, -2.2, 8.8, 2, 4.4, KAWA, "Fabric", { shape = "Wedge" })
	D.oku(k, KARADA, "Yane", 0, SEIRO_TAKASA + 5.1, 2.2, 8.8, 2, 4.4, KAWA, "Fabric", { shape = "Wedge", yaw = 180 })
	-- 梯子（後ろ）
	for _, muki in { -1, 1 } do
		bo(k, KARADA, "Hashigo", muki * 0.9, 0, 5.6, muki * 0.9, SEIRO_TAKASA, 3.2, 0.3, KI_KOI, "Wood")
	end
	for dan = 1, 6 do
		local y = dan * 3
		hako(k, KARADA, "Dan", 0, y, 5.6 - 2.4 * y / SEIRO_TAKASA, 2, 0.25, 0.25, KI_KOI, "Wood")
	end
	hata(k, 3.4, SEIRO_TAKASA + 4.1, 3.4, 6)
	-- 兵（胴・頭・弓）
	local fushi: { [string]: Fushi } = { Hata = hataFushi(3.4, 0, 3.4) }
	for i, x in { -1.7, 1.7 } do
		local group = `Hei{i}`
		hako(k, group, "Do", x, SEIRO_TAKASA + 0.5, -2.4, 1.1, 1.9, 0.7, AO, "Fabric")
		tama(k, group, "Atama", x, SEIRO_TAKASA + 2.9, -2.4, 1, HADA, "SmoothPlastic")
		hako(k, group, "Yumi", x + 0.75, SEIRO_TAKASA + 0.9, -2.9, 0.15, 2.4, 0.15, KI_KOI, "Wood")
		-- 射るたびに沈んで立つ
		fushi[group] = {
			shurui = "SuberuY",
			x = 0,
			y = 0,
			z = 0,
			naka = 0,
			haba = 0.12,
			shuki = if i == 1 then 1 else 1.3,
			ato = 0,
			ichido = {
				{ 0, 0 },
				{ 0.1, -0.4 },
				{ 0.2, 0 },
				{ 0.35, -0.4 },
				{ 0.5, 0 },
				{ 0.65, -0.4 },
				{ 0.8, 0 },
				{ 1, 0 },
			},
		}
	end
	return fushi
end

--------------------------------------------------------------------------------------------------------------------
-- 残骸
--------------------------------------------------------------------------------------------------------------------

-- 決め打ちの乱数（0 以上 1 未満。Iga2ShinShiro と同じ線形合同法）
local function ransu(tane: number): () -> number
	local s = tane % 2147483647
	if s <= 0 then
		s += 2147483646
	end
	return function(): number
		s = (s * 48271) % 2147483647
		return (s - 1) / 2147483646
	end
end

local function kuraku(color: { number }): { number }
	return { math.floor(color[1] * 0.5), math.floor(color[2] * 0.5), math.floor(color[3] * 0.5) }
end

-- 立っている姿の部品の並び moto から、崩れた残骸の並びを作る（全部 Karada。節は無い）。部品を寝かせて足もとへ低く積み、
-- 色を暗くする。光る部品・炎は残さない。ZANGAI_MAX を超える分は、並びから均等に間引く
function OkimonoMitame.zangaiOf(moto: { Buhin }): { Buhin }
	local nokosu: { Buhin } = {}
	for _, buhin in moto do
		if buhin.material ~= "Neon" and not buhin.honoo and not buhin.akari then
			table.insert(nokosu, buhin)
		end
	end
	local rand = ransu(#moto + 7)
	local kazu = math.min(#nokosu, OkimonoMitame.ZANGAI_MAX)
	local result: { Buhin } = {}
	for i = 1, kazu do
		local buhin = nokosu[math.floor((i - 1) * #nokosu / kazu) + 1]
		-- 長い向きを水平に寝かせる（縦に長い部品は roll 90）。寝かせた時の厚みの半分が、中心の高さ
		local nagai = math.max(buhin.sx, buhin.sy, buhin.sz)
		local tate = buhin.sy == nagai and buhin.sy > buhin.sx
		local atsusa = if tate then buhin.sx else buhin.sy
		local kaku = rand() * math.pi * 2
		-- 高い所にあった部品ほど、外へ落ちる
		local soto = 0.6 + buhin.y * 0.12
		table.insert(result, {
			group = KARADA,
			name = `Zangai{i}`,
			x = math.floor((buhin.x * 0.9 + math.cos(kaku) * soto) * 100 + 0.5) / 100,
			y = math.floor((atsusa / 2 + rand() * 1.1) * 100 + 0.5) / 100,
			z = math.floor((buhin.z * 0.9 + math.sin(kaku) * soto) * 100 + 0.5) / 100,
			sx = buhin.sx,
			sy = buhin.sy,
			sz = buhin.sz,
			yaw = math.floor(buhin.yaw + rand() * 80 - 40),
			roll = (if tate then 90 else 0) + math.floor(rand() * 16 - 8),
			color = kuraku(buhin.color),
			material = buhin.material,
			shape = buhin.shape,
		})
	end
	return result
end

-- 向きの行列（行の順に 9 つ。R = Ry(yaw) · Rx(pitch) · Rz(roll)。度。Iga2ShinShiro の部品の向きと同じ）
local function gyoretsuOf(yaw: number, pitch: number, roll: number): { number }
	local a, b, c = math.rad(yaw), math.rad(pitch), math.rad(roll)
	local ca, sa = math.cos(a), math.sin(a)
	local cb, sb = math.cos(b), math.sin(b)
	local cc, sc = math.cos(c), math.sin(c)
	return {
		ca * cc + sa * sb * sc,
		-ca * sc + sa * sb * cc,
		sa * cb,
		cb * sc,
		cb * cc,
		-sb,
		-sa * cc + ca * sb * sc,
		sa * sc + ca * sb * cc,
		ca * cb,
	}
end

local function marume(value: number): number
	return math.floor(value * 1000 + 0.5) / 1000
end

-- 並び moto を、ひとかたまりのまま原点の周りに回して（yaw・pitch・roll。度）から (dx, dy, dz) だけ動かした並び（全部 Karada）。
-- 部品の向きは、回した行列から yaw・pitch・roll へ直す（pitch = asin(−r23)、yaw = atan2(r13, r33)、roll = atan2(r21, r22)）
function OkimonoMitame.mawasu(
	moto: { Buhin },
	yaw: number,
	pitch: number,
	roll: number,
	dx: number,
	dy: number,
	dz: number
): { Buhin }
	local r = gyoretsuOf(yaw, pitch, roll)
	local result: { Buhin } = {}
	for _, buhin in moto do
		local m = gyoretsuOf(buhin.yaw, buhin.pitch or 0, buhin.roll or 0)
		local n: { number } = {}
		for gyo = 0, 2 do
			for retsu = 1, 3 do
				n[gyo * 3 + retsu] = r[gyo * 3 + 1] * m[retsu]
					+ r[gyo * 3 + 2] * m[3 + retsu]
					+ r[gyo * 3 + 3] * m[6 + retsu]
			end
		end
		local kawari = table.clone(buhin)
		kawari.group = KARADA
		kawari.x = marume(r[1] * buhin.x + r[2] * buhin.y + r[3] * buhin.z + dx)
		kawari.y = marume(r[4] * buhin.x + r[5] * buhin.y + r[6] * buhin.z + dy)
		kawari.z = marume(r[7] * buhin.x + r[8] * buhin.y + r[9] * buhin.z + dz)
		kawari.pitch = marume(math.deg(math.asin(math.clamp(-n[6], -1, 1))))
		kawari.yaw = marume(math.deg(math.atan2(n[3], n[9])))
		kawari.roll = marume(math.deg(math.atan2(n[4], n[5])))
		table.insert(result, kawari)
	end
	return result
end

--------------------------------------------------------------------------------------------------------------------
-- 櫓と罠の置物（#304）
--------------------------------------------------------------------------------------------------------------------

-- 櫓。城の隅櫓（Iga2ShinShiro の sumiyagura。伊賀3 の城 Iga3Shiro.luau の隅櫓と同じ組み立て）を縮めて使う。隅櫓の部品は yaw だけ
-- （90 度刻み）なので、水平と縦を別の倍率で縮めても形が崩れない（検査が確かめる）。形は 2 つ
-- - Sumiyagura: 地面に立つ。水平だけ 0.65 倍（足もと 15.6 × 15.6・高さ約 45.5）にして、二段の高い石垣の台（一辺 17・高さ
--   YAGURA_DAI 26。上の端は約 71）に載せる（#311 の 1 回目。外の門の線の内側に置き、壁の上に屋根と上の階を出した。通常のカメラ
--   では画の上の端と右上の HUD の下になったので、伊賀3 の櫓の表は Kabeyagura に替えた。形は残す）
-- - Kabeyagura: 台なしで、門の線の壁の上に載る（#311 の PM判断 2026-12-05 17:15「門のすぐ脇の壁の上、台なし。屋根が門の屋根より
--   低い」）。水平 0.42 倍（足もと 10.1 × 10.1。壁の化粧の屋根の幅 10.4 に収まる）・縦 0.44 倍（高さ約 20）にして、壁の漆喰の
--   上の端（KABEYAGURA_NORI 22.6。壁の瓦の屋根はここから 26.6 まで）から積む。石垣の根（高さ 5.3）が壁の屋根を包み、上の端は
--   約 42.6（櫓門の屋根の棟 44.7 より低い）。櫓の表の場所は壁の線の上（Heiki.luau）
OkimonoMitame.YAGURA_YOKO = 0.65
OkimonoMitame.YAGURA_TATE = 1
OkimonoMitame.YAGURA_DAI = 26
OkimonoMitame.YAGURA_DAI_HABA = 17
OkimonoMitame.KABEYAGURA_YOKO = 0.42
OkimonoMitame.KABEYAGURA_TATE = 0.44
OkimonoMitame.KABEYAGURA_NORI = 22.6
-- 壁の上の櫓の、投石機の石が当たる高さ（二階の真ん中あたり。崩れる土煙の 1 つ目も同じ高さ）
OkimonoMitame.KABEYAGURA_MATO = OkimonoMitame.KABEYAGURA_NORI + 11
-- yoko・tate は水平と縦の倍率、dai・haba は地面に積む石垣の台の高さと一辺（dai が 0 なら台なし）、nori は足もとを載せる高さ
-- （壁の上。0 なら地面）
local function yagura(
	k: Kumi,
	sugata: string,
	yoko: number,
	tate: number,
	dai: number,
	haba: number,
	nori: number
): { [string]: Fushi }
	local moto = kumiOf()
	D.sumiyagura(D.wakuOf(moto, KARADA, 0, 0, 0), false, false, 0)
	local ashi = dai + nori
	for _, buhin in moto.list do
		buhin.x, buhin.z, buhin.y = marume(buhin.x * yoko), marume(buhin.z * yoko), marume(buhin.y * tate + ashi)
		buhin.sx, buhin.sz, buhin.sy = marume(buhin.sx * yoko), marume(buhin.sz * yoko), marume(buhin.sy * tate)
	end
	-- 台（高い石垣）。下の段は一辺 haba、上の段は少し絞る。色と材質は櫓の石垣の根（並びの 1 つ目と 2 つ目）と同じ。
	-- 崩れた後も残る
	local ne = moto.list[1]
	local ne2 = moto.list[2]
	if dai > 0 then
		D.oku(k, KARADA, "Dai", 0, nori + dai * 0.3, 0, haba, dai * 0.6, haba, ne.color, ne.material)
		D.oku(k, KARADA, "Dai2", 0, nori + dai * 0.8, 0, haba - 0.8, dai * 0.4, haba - 0.8, ne2.color, ne2.material)
	end
	if sugata ~= "Kuzureta" then
		table.move(moto.list, 1, #moto.list, #k.list + 1, k.list)
		return {}
	end
	-- 崩れた後: 台と石垣の根だけが残り、その上と台の周りの地面に瓦礫、傾いた屋根が根の上に載る（前の灰箱の「低い残骸と
	-- 傾いた屋根」と同じ決まり）。壁の上の櫓（nori > 0）は、瓦礫を全部根の上に載せる（壁の体の中へ落とさない）。瓦礫と屋根の
	-- ずれは、水平の倍率に合わせて縮める
	table.insert(k.list, ne)
	local neUe = ashi + ne.sy
	local okisa = math.min(1, yoko / OkimonoMitame.YAGURA_YOKO)
	local soto = if dai > 0 then haba / 2 else ne.sx / 2
	local rand = ransu(31)
	for i = 1, 8 do
		local kaku = (i + rand()) / 8 * math.pi * 2
		-- 奇数は石垣の上、偶数は台の外の地面
		local ue = i % 2 == 1 or nori > 0
		local r = if ue then (1 + rand() * 3) * okisa else soto + 0.4 + rand() * 0.8
		local sy = (1 + rand() * 1.4) * okisa
		local shikkui = i % 4 < 2
		D.oku(
			k,
			KARADA,
			"Gareki",
			math.cos(kaku) * r,
			(if ue then neUe else 0) + sy / 2,
			math.sin(kaku) * r,
			(2 + rand() * 1.6) * okisa,
			sy,
			(1.5 + rand() * 1.5) * okisa,
			if shikkui then kuraku(SHIKKUI) else KI_KOI,
			if shikkui then "Plaster" else "Wood",
			{ yaw = math.floor(rand() * 90), roll = math.floor(rand() * 20 - 10) }
		)
	end
	local yane: { Buhin } = {}
	local shita = math.huge
	for _, buhin in moto.list do
		if string.sub(buhin.name, 1, 4) == "Yane" then
			table.insert(yane, buhin)
			shita = math.min(shita, (Iga2ShinShiro.takasaOf(buhin)))
		end
	end
	for _, buhin in yane do
		buhin.y -= shita
	end
	for _, buhin in OkimonoMitame.mawasu(yane, 0, 24, -18, 1.5 * okisa, neUe + okisa, okisa) do
		table.insert(k.list, buhin)
	end
	return {}
end

local function sumiyagura(k: Kumi, sugata: string): { [string]: Fushi }
	return yagura(
		k,
		sugata,
		OkimonoMitame.YAGURA_YOKO,
		OkimonoMitame.YAGURA_TATE,
		OkimonoMitame.YAGURA_DAI,
		OkimonoMitame.YAGURA_DAI_HABA,
		0
	)
end

local function kabeyagura(k: Kumi, sugata: string): { [string]: Fushi }
	return yagura(
		k,
		sugata,
		OkimonoMitame.KABEYAGURA_YOKO,
		OkimonoMitame.KABEYAGURA_TATE,
		0,
		0,
		OkimonoMitame.KABEYAGURA_NORI
	)
end

-- 罠の置物 4 つ（#304。#313 で、通常のカメラの距離（操作キャラから 30 ほど）でも形で種類が読める大きさにした）。
-- - 立った形の上の端は、操作キャラの背（全高 5）の 1.5〜2 倍（WANA_TAKASA_MIN〜WANA_TAKASA_MAX。検査が確かめる）。
--   当たりは無いので、大きさは見た目だけ（置く場所・耐久・札はサーバーの WanaService のまま）
-- - 横は上へ伸ばす形にして、足もとの広がりを抑える（残骸を含む広がり hankeiOf が、道の障壁の足場の半分の幅
--   Config.MichiShoheki.AshibaYoyu の内。城の表は、この広がりだけ置物の周りを空ける。Iga3Shiro.sakeruOf）
-- - 見せる物（こぼれた油・導火線の火花・赤い札）は +z の側。罠の置物には向きが無い（Attribute の Muki を書かない）ので、
--   北向きの通常のカメラで攻める側から見える面
-- - 動かす節は無い（Heartbeat を回さない）
OkimonoMitame.WANA_TAKASA_MIN = 7.5
OkimonoMitame.WANA_TAKASA_MAX = 10

-- 落石。4 本柱の高い木組み（筋交いと貫）の上の棚に、縄で縛った大きな岩を載せ、棚の後ろから後ろ（+z）の杭へ縄を張る。
-- 上の端 9.8
local function rakuseki(k: Kumi, _sugata: string): { [string]: Fushi }
	for _, x in { -2.2, 2.2 } do
		for _, z in { -1.8, 1.8 } do
			hako(k, KARADA, "Hashira", x, 0, z, 0.55, 6.2, 0.55, KI, "Wood")
		end
		bo(k, KARADA, "Sujikai", x, 0.5, -1.8, x, 5.6, 1.8, 0.35, KI_KOI, "Wood")
	end
	for _, z in { -1.8, 1.8 } do
		maru(k, KARADA, "Nuki", 0, 5.9, z, 5.2, 0.45, "X", KI_KOI, "Wood")
	end
	D.oku(k, KARADA, "Tana", 0, 6.4, 0, 5.4, 0.4, 4.4, KI, "WoodPlanks", { pitch = -6 })
	tama(k, KARADA, "Iwa", -0.4, 8, 0.1, 3.6, ISHI, "Slate")
	tama(k, KARADA, "Iwa", 1.7, 7.5, -0.9, 1.9, ISHI, "Slate")
	-- 大きな岩を縛った縄（岩より少し太い輪）と、棚の後ろから杭へ張る縄
	maru(k, KARADA, "Shibari", -0.4, 8, 0.1, 0.35, 3.75, "Z", NAWA, "Fabric")
	for _, x in { -1, 1 } do
		bo(k, KARADA, "Tsuna", x * 0.9, 6.6, 1.8, x * 1.6, 0.9, 3.4, 0.2, NAWA, "Fabric")
		hako(k, KARADA, "Kui", x * 1.6, 0, 3.4, 0.45, 1.3, 0.45, KI_KOI, "Wood")
	end
	return {}
end

-- 油の沢。台の上に、縄を巻いた大きな甕（素焼きの赤茶）と小さな壺。大きな甕の前（+z）の面に油が垂れ、手前の地面で
-- 倒れた壺から琥珀色の油がこぼれて溜まる。上の端 約 8.6
local function aburaTsubo(k: Kumi, _sugata: string): { [string]: Fushi }
	hako(k, KARADA, "Dai", 0, 0, -0.4, 7, 1, 4.8, KI, "WoodPlanks")
	-- 大きな甕（胴・肩・縄・首・縁・蓋）
	maru(k, KARADA, "Do", -1, 3.3, -0.4, 4.6, 3.6, "Y", TSUBO, "Slate")
	tama(k, KARADA, "Kata", -1, 5.6, -0.4, 3.6, TSUBO, "Slate")
	maru(k, KARADA, "Nawa", -1, 5.1, -0.4, 0.35, 3.75, "Y", NAWA, "Fabric")
	maru(k, KARADA, "Kubi", -1, 7.75, -0.4, 0.8, 2, "Y", TSUBO_KOI, "Slate")
	maru(k, KARADA, "Fuchi", -1, 8.25, -0.4, 0.3, 2.5, "Y", TSUBO_KOI, "Slate")
	maru(k, KARADA, "Futa", -1, 8.5, -0.4, 0.25, 2.2, "Y", KI, "Wood")
	-- 大きな甕の前の面に垂れた油
	hako(k, KARADA, "Tare", -1, 2, 1.42, 1, 4, 0.12, ABURA, "SmoothPlastic")
	-- 小さな壺（台の右）
	maru(k, KARADA, "Do", 2.3, 2.2, -0.6, 2.4, 2, "Y", TSUBO, "Slate")
	tama(k, KARADA, "Kata", 2.3, 3.3, -0.6, 2, TSUBO, "Slate")
	maru(k, KARADA, "Futa", 2.3, 4.35, -0.6, 0.25, 1.1, "Y", KI, "Wood")
	-- 手前の地面に倒れた壺（口は +x）と、こぼれて溜まった油
	maru(k, KARADA, "Do", -1.6, 0.95, 3.2, 2.4, 1.9, "X", TSUBO, "Slate")
	maru(k, KARADA, "Kuchi", -0.2, 0.95, 3.2, 0.5, 1.1, "X", TSUBO_KOI, "Slate")
	maru(k, KARADA, "Abura", 1, 0.06, 3.5, 0.12, 3.6, "Y", ABURA, "SmoothPlastic")
	return {}
end

-- 火の堀。3 本脚の高い篝（鉄の籠に薪と炎）と、足もとの薪の山。上の端 約 9
local function kagari(k: Kumi, _sugata: string): { [string]: Fushi }
	for i = 0, 2 do
		local kaku = math.rad(i * 120 + 90)
		local c, s = math.cos(kaku), math.sin(kaku)
		bo(k, KARADA, "Ashi", 2.9 * c, 0, 2.9 * s, -0.85 * c, 5.6, -0.85 * s, 0.45, TETSU, "Metal")
		maru(k, KARADA, "Maki", 0.7 * c, 7.15, 0.7 * s, 2.7, 0.7, if i == 1 then "X" else "Z", KI_KOI, "Wood")
		local tsumi = if i == 2 then 0.65 else 0
		maru(k, KARADA, "Takigi", 3.4, 0.38 + tsumi, -0.4 + (i % 2) * 0.8, 2.8, 0.75, "X", KI, "Wood")
	end
	maru(k, KARADA, "Kago", 0, 5.95, 0, 1.7, 3.6, "Y", TETSU, "Metal")
	maru(k, KARADA, "Wa", 0, 6.9, 0, 0.25, 3.9, "Y", TETSU, "Metal")
	tama(k, KARADA, "Hi", 0, 8, 0, 2, HI, "Neon", { honoo = { okisa = 2, kemuri = false } })
	return {}
end

-- 爆破罠。鉄の箍の火薬樽を 3・2・1 と積んだ山（上の樽の前に赤い札）と、山の足もとから手前（+z）の地面を這う
-- 導火線（先に火花）。上の端 8.7
local TARU_HABA, TARU_TAKASA = 2.4, 2.9
local function kayakuTaru(k: Kumi, _sugata: string): { [string]: Fushi }
	for dan, narabi in { { -2.5, 0, 2.5 }, { -1.25, 1.25 }, { 0 } } do
		local y0 = (dan - 1) * TARU_TAKASA
		for _, x in narabi do
			maru(k, KARADA, "Taru", x, y0 + TARU_TAKASA / 2, 0, TARU_TAKASA, TARU_HABA, "Y", KI, "WoodPlanks")
			maru(k, KARADA, "Taga", x, y0 + 0.5, 0, 0.22, TARU_HABA + 0.1, "Y", TETSU, "Metal")
			maru(k, KARADA, "Taga", x, y0 + TARU_TAKASA - 0.5, 0, 0.22, TARU_HABA + 0.1, "Y", TETSU, "Metal")
		end
	end
	hako(k, KARADA, "Fuda", 0, TARU_TAKASA * 2 + 0.7, TARU_HABA / 2 + 0.05, 1.5, 1.5, 0.1, AKA, "Fabric")
	bo(k, KARADA, "Dokasen", 0.4, 0.15, 1.2, 1.5, 0.15, 3, 0.3, NAWA, "Fabric")
	bo(k, KARADA, "Dokasen", 1.5, 0.15, 3, 3.2, 0.15, 3.5, 0.3, NAWA, "Fabric")
	tama(k, KARADA, "Hibana", 3.3, 0.35, 3.5, 0.8, HI, "Neon", { honoo = { okisa = 0.5, kemuri = false } })
	return {}
end

-- 呪いの釘（#407。伊賀4 の瀬織の罠。罠の地域の見た目替え）。注連縄を巻いた太い杭に、杭より大きい藁人形を五寸釘で打ち付け、
-- 藁人形の胸に呪いの札、足もとに紫の鬼火を 3 つ灯す（#613。前の細い藁人形は、30 離れると草と丸太の柵にまぎれた）。足もとの
-- 地面に、太い釘が輪になって斜めに刺さる。上の端 11.2。動かす節は無い。鬼火の色は効果の色（Config の Noroi.Kugi.Iro）
local WARA = { 222, 188, 104 }
local WARA_KOI = { 150, 112, 56 }
local NOROI_FUDA = { 110, 70, 160 }
local function noroiKugi(k: Kumi, _sugata: string): { [string]: Fushi }
	maru(k, KARADA, "Kui", 0, 5.4, 0, 10.8, 1.6, "Y", KI_KOI, "Wood")
	for _, y in { 1.6, 10 } do
		maru(k, KARADA, "Shimenawa", 0, y, 0, 0.6, 2.4, "Y", NAWA, "Fabric")
	end
	-- 藁人形（胴・腰の縄・頭・両腕・両脚）。杭の前（+z）の面
	maru(k, KARADA, "WaraDo", 0, 6.1, 1.5, 3.6, 1.7, "Y", WARA, "Fabric")
	maru(k, KARADA, "WaraObi", 0, 5.2, 1.5, 0.5, 1.9, "Y", WARA_KOI, "Fabric")
	tama(k, KARADA, "WaraAtama", 0, 8.7, 1.5, 1.9, WARA, "Fabric")
	maru(k, KARADA, "WaraKubi", 0, 7.8, 1.5, 0.4, 1.4, "Y", WARA_KOI, "Fabric")
	maru(k, KARADA, "WaraUde", 0, 7.1, 1.5, 5.2, 0.9, "X", WARA, "Fabric")
	for _, muki in { -1, 1 } do
		maru(k, KARADA, "WaraTe", muki * 2.1, 7.1, 1.5, 0.35, 1.1, "X", WARA_KOI, "Fabric")
		bo(k, KARADA, "WaraAshi", muki * 0.5, 4.6, 1.5, muki * 1.4, 2.3, 1.5, 0.85, WARA, "Fabric")
	end
	-- 胸に打った五寸釘（前へ突き出す）と、釘で留めた呪いの札
	hako(k, KARADA, "Fuda", 0, 5.4, 2.42, 1.2, 1.9, 0.08, NOROI_FUDA, "Fabric")
	maru(k, KARADA, "Gosunkugi", 0, 6.9, 3, 1.9, 0.36, "Z", TETSU, "Metal")
	-- 足もとの釘（6 本。頭を外へ倒して刺さる）
	for i = 0, 5 do
		local kaku = math.rad(i * 60 + 30)
		local c, s = math.cos(kaku), math.sin(kaku)
		bo(k, KARADA, "Kugi", 2.2 * c, 0, 2.2 * s, 2.9 * c, 2.3, 2.9 * s, 0.32, TETSU, "Metal")
		tama(k, KARADA, "KugiAtama", 2.95 * c, 2.4, 2.95 * s, 0.7, TETSU, "Metal")
	end
	-- 紫の鬼火（光る玉と、上へ細る尾）。草より高く、藁人形の左右と前に浮かべる。前の 1 つだけ周りを照らす
	local onibi = Config.Wana.Noroi.Kugi.Iro
	for i, ichi in { { -3.4, 4.2, 1.2 }, { 3.4, 5.4, 1.2 }, { 0.9, 3.6, 3.6 } } do
		local x, y, z = ichi[1], ichi[2], ichi[3]
		D.oku(k, KARADA, "Onibi", x, y, z, 1.1, 1.1, 1.1, onibi, "Neon", {
			shape = "Ball",
			akari = if i == 3 then { range = 14, brightness = 1.6, color = onibi } else nil,
		})
		tama(k, KARADA, "OnibiO", x + 0.1, y + 0.7, z, 0.7, onibi, "Neon")
		tama(k, KARADA, "OnibiO", x - 0.05, y + 1.2, z, 0.4, onibi, "Neon")
	end
	return {}
end

-- 藁と油を足した篝火（#695。城の建物に火をつける所。HiTsuke の行の欄 mitame に書く）。形は kagari に、奥（-z。建物の側）へ
-- 積んだ藁束、篝から藁束へ敷いた藁、脇で倒れた油壺とこぼれた油を足す。倒せば燃え移ると見て分かるように、篝と藁束の間を空けない
local function kagariWara(k: Kumi, sugata: string): { [string]: Fushi }
	local fushi = kagari(k, sugata)
	for dan, narabi in { { -2.3, 0, 2.3 }, { -1.15, 1.15 } } do
		local y = 0.95 + (dan - 1) * 1.65
		for _, x in narabi do
			maru(k, KARADA, "Wara", x, y, -5.4, 3.4, 1.9, "Z", WARA, "Fabric")
			maru(k, KARADA, "WaraObi", x, y, -5.4, 0.4, 2.05, "Z", WARA_KOI, "Fabric")
		end
	end
	hako(k, KARADA, "WaraShiki", 0, 0, -2.2, 3.2, 0.3, 3.4, WARA, "Fabric")
	maru(k, KARADA, "Tsubo", -3.6, 1.05, -2.6, 2.6, 2.1, "X", TSUBO, "Slate")
	maru(k, KARADA, "TsuboKuchi", -2.1, 1.05, -2.6, 0.5, 1.2, "X", TSUBO_KOI, "Slate")
	maru(k, KARADA, "Abura", -1.2, 0.2, -3, 0.24, 3.2, "Y", ABURA, "SmoothPlastic")
	return fushi
end

-- 要石（#362。伊賀4 の 3 段。攻城兵器の仕組みの見た目替え）。石の台の上に、注連縄を巻いた 3 段の石を積み、頭の上に封印の
-- 光の玉（節 Tama。守っている間は上下に揺れ、働いた時に 1 度高く上がる）。働いた後は、玉の下に光の柱が立つ。残骸は石と縄
-- だけ（光る部品は残らない）。上の端は、頭上の帯（地面から 16）より低い
local KANAME_KAMI = { 236, 232, 220 }
local KANAME_HIKARI = { 150, 220, 255 }
local function kanameishi(k: Kumi, sugata: string): { [string]: Fushi }
	hako(k, KARADA, "Dai", 0, 0, 0, 6.4, 0.8, 6.4, ISHI, "Slate")
	D.oku(k, KARADA, "IshiShita", 0, 2, 0, 3.6, 2.4, 3.2, ISHI, "Slate", { yaw = 8 })
	D.oku(k, KARADA, "IshiNaka", 0.1, 4.3, 0, 3.1, 2.2, 2.8, ISHI, "Slate", { yaw = -14 })
	D.oku(k, KARADA, "IshiUe", -0.1, 6.3, 0.1, 2.4, 1.8, 2.2, ISHI, "Slate", { yaw = 21 })
	-- 注連縄（中の石を巻く輪）と紙垂 4 枚
	maru(k, KARADA, "Shimenawa", 0, 4.5, 0, 0.45, 4.6, "Y", NAWA, "Fabric")
	for i = 0, 3 do
		local kaku = math.rad(i * 90 + 45)
		hako(
			k,
			KARADA,
			"Shide",
			2.2 * math.cos(kaku),
			3.1,
			2.2 * math.sin(kaku),
			0.5,
			1.2,
			0.1,
			KANAME_KAMI,
			"Fabric",
			{
				yaw = -(i * 90 + 45) + 90,
			}
		)
	end
	-- 台の四隅の小さな石
	for _, x in { -2.7, 2.7 } do
		for _, z in { -2.7, 2.7 } do
			hako(k, KARADA, "Sumi", x, 0.8, z, 0.7, 0.9, 0.7, ISHI, "Slate")
		end
	end
	tama(k, "Tama", "Tama", 0, 9, 0, if sugata == ATO then 1.8 else 1.2, KANAME_HIKARI, "Neon")
	if sugata == ATO then
		maru(k, KARADA, "Hashira", 0, 11.4, 0, 3, 0.7, "Y", KANAME_HIKARI, "Neon")
	end
	return {
		Tama = {
			shurui = "SuberuY",
			x = 0,
			y = 9,
			z = 0,
			naka = 0,
			haba = 0.35,
			shuki = 1,
			ato = 0,
			ichido = { { 0, 0 }, { 0.4, 2.2 }, { 1, 0 } },
		},
	}
end

--------------------------------------------------------------------------------------------------------------------
-- 種類の表
--------------------------------------------------------------------------------------------------------------------

local YA: Tobu = {
	kazu = 8,
	kara = { 0, SEIRO_TAKASA + 2.2, -3.8 },
	karaHaba = 5,
	sakiTakasa = 10,
	chirashi = 10,
	shape = "Block",
	size = { 0.25, 0.25, 4 },
	color = NAWA,
	material = "Wood",
	hi = false,
	chakudan = false,
}

-- 形を組む関数（種類 → 関数）。姿を受け取って部品を足し、節の表を返す
local KUMU: { [string]: (k: Kumi, sugata: string) -> { [string]: Fushi } } = {
	Shosha = shosha,
	Tosekiki = tosekiki,
	Hiyadai = hiyadai,
	Seiro = seiro,
	Sumiyagura = sumiyagura,
	Kabeyagura = kabeyagura,
	Rakuseki = rakuseki,
	AburaTsubo = aburaTsubo,
	Kagari = kagari,
	KagariWara = kagariWara,
	KayakuTaru = kayakuTaru,
	NoroiKugi = noroiKugi,
	Kanameishi = kanameishi,
}

local HEIKI_SUGATA = { Mamoru = KAMAE, Hataraita = ATO, Kowasareta = ZANGAI }
-- 罠の置物（#304）: 掛かっている間は立った形、外れている・発動した後は倒れて崩れた形（残骸）。倒れる変わり目に小さな土煙
local WANA_SUGATA = { Kakatte = ATO, Hazure = ZANGAI }
local WANA_ICHIDO: Ichido =
	{ mae = "Kakatte", ato = "Hazure", kemuri = { { toki = 0, x = 0, y = 1.5, z = 0, kazu = 8, okisa = 2 } } }

local TEIGI: { [string]: Teigi } = {
	-- 衝車: 門の前まで進み、丸太が門を打つ（打つたびに前へ土煙・門の扉が揺れる・低い打撃の音）。最後の一打で門が開く（#312）
	-- - 止まる所は門の線から 16。扉の手前の面（門の線から厚み 4 の半分の 2）へ、打った丸太の頭の先（足もとの真ん中から
	--   前へ 9.4 + 打つ 5 = 14.4）が届く
	-- - 寄せる所は、門の線から 32・右へ 15（道の幅 40 の東の端。門の両脇の篝火は門の線から 15・左右 14 なので、その後ろ。
	--   伊賀3 の大手門では堀の土橋（東西 ±26・門の線から 13〜39）の上。城の部品に当たらないことは Iga3Shiro.spec.luau）
	Shosha = {
		shurui = "Shosha",
		sugata = HEIKI_SUGATA,
		nerai = "Mon",
		ichido = {
			mae = "Mamoru",
			ato = "Hataraita",
			kemuri = {
				{ toki = 0.27, x = 0, y = 3, z = -10.5, kazu = 10, okisa = 3 },
				{ toki = 0.52, x = 0, y = 3, z = -10.5, kazu = 10, okisa = 3 },
				{ toki = 0.77, x = 0, y = 3, z = -10.5, kazu = 14, okisa = 4 },
			},
			utsu = { 0.27, 0.52, 0.77 },
			oto = "ZanbatoHit",
		},
		susumu = {
			temae = 16,
			yoseTemae = 32,
			yoseYoko = 15,
			furu = 24,
			kemuriKankaku = 5,
			kemuriKazu = 4,
			kemuriOkisa = 1.6,
			yureHaba = 0.7,
			yureByo = 0.4,
		},
	},
	-- 投石機: 石が弧を描いて櫓へ飛ぶ（櫓 1 つに 1 つ）
	Tosekiki = {
		shurui = "Tosekiki",
		sugata = HEIKI_SUGATA,
		nerai = "Yagura",
		ichido = {
			mae = "Mamoru",
			ato = "Hataraita",
			tobu = {
				kazu = 2,
				kara = { 0, UDE_JIKU + 9, 3 },
				karaHaba = 0,
				-- 壁の上の櫓の二階あたり（#311。伊賀3 の櫓の表は Kabeyagura。前は台の上の櫓の YAGURA_DAI + 24）
				sakiTakasa = OkimonoMitame.KABEYAGURA_MATO,
				chirashi = 0,
				shape = "Ball",
				size = { 2.4, 2.4, 2.4 },
				color = ISHI,
				material = "Slate",
				hi = false,
				chakudan = true,
				o = O_TSUCHI,
			},
			kemuri = {},
		},
		-- 守っている間（#345）: 石を 1 つずつ投げる。着弾で土煙と低い打撃の音。放した石は、腕を巻き下ろすまで腕に無い
		utsu = {
			tobu = {
				kazu = 1,
				kara = { 0, UDE_JIKU + 9, 3 },
				karaHaba = 0,
				sakiTakasa = 1,
				chirashi = 0,
				shape = "Ball",
				size = { 2.4, 2.4, 2.4 },
				color = ISHI,
				material = "Slate",
				hi = false,
				chakudan = true,
				o = O_TSUCHI,
			},
			kakusu = "Ishi",
			kakusuByo = 4.1,
			kemuriKazu = 20,
			kemuriOkisa = 5,
			hiByo = 0,
			hanatsuOto = "TousekiHanatsu",
			chakudanOto = "ZanbatoHit",
		},
	},
	-- 火矢台: 火矢の束が門のほうへ飛ぶ
	Hiyadai = {
		shurui = "Hiyadai",
		sugata = HEIKI_SUGATA,
		nerai = "Mon",
		ichido = {
			mae = "Mamoru",
			ato = "Hataraita",
			tobu = {
				kazu = YA_KAZU,
				kara = { 0, 5.8, -2.7 },
				karaHaba = 6.3,
				sakiTakasa = 12,
				chirashi = 16,
				shape = "Block",
				size = { 0.25, 0.25, 4.6 },
				color = HI,
				material = "Neon",
				hi = true,
				chakudan = false,
				o = O_HI,
			},
			kemuri = {},
		},
		-- 守っている間（#345）: 火矢の束（6 本）を放つ。着いた所に小さな火が 3 秒残る
		utsu = {
			tobu = {
				kazu = 6,
				kara = { 0, 5.8, -2.7 },
				karaHaba = 6.3,
				sakiTakasa = 0.5,
				chirashi = 9,
				shape = "Block",
				size = { 0.25, 0.25, 4.6 },
				color = HI,
				material = "Neon",
				hi = true,
				chakudan = false,
				o = O_HI,
			},
			kakusuByo = 0,
			kemuriKazu = 0,
			kemuriOkisa = 0,
			hiByo = 3,
			hanatsuOto = "KinkyuKaihi",
		},
	},
	-- 井楼: 上の兵が門のほうへ矢を射る
	Seiro = {
		shurui = "Seiro",
		sugata = HEIKI_SUGATA,
		nerai = "Mon",
		ichido = { mae = "Mamoru", ato = "Hataraita", tobu = YA, kemuri = {} },
	},
	-- 櫓（#304）: 立っている姿と、崩れた後の姿。崩れる変わり目（投石機の石が着く時。Config の Okure だけ待つ）に土煙
	-- （台の上の櫓の中ほど → 台の上 → 台の足もと。#311 で台の高さだけ上げた）
	Sumiyagura = {
		shurui = "Sumiyagura",
		sugata = { Tatsu = "Tatsu", Kuzureta = "Kuzureta" },
		ichido = {
			mae = "Tatsu",
			ato = "Kuzureta",
			kemuri = {
				{ toki = 0, x = 0, y = OkimonoMitame.YAGURA_DAI + 24, z = 0, kazu = 30, okisa = 9 },
				{ toki = 0.3, x = 0, y = OkimonoMitame.YAGURA_DAI + 8, z = 0, kazu = 30, okisa = 10 },
				{ toki = 0.7, x = 0, y = 2, z = 0, kazu = 20, okisa = 8 },
			},
		},
	},
	-- 壁の上の櫓（#311）: 土煙は、二階のあたり → 石垣の根の上 → 壁の足もと
	Kabeyagura = {
		shurui = "Kabeyagura",
		sugata = { Tatsu = "Tatsu", Kuzureta = "Kuzureta" },
		ichido = {
			mae = "Tatsu",
			ato = "Kuzureta",
			kemuri = {
				{ toki = 0, x = 0, y = OkimonoMitame.KABEYAGURA_MATO, z = 0, kazu = 24, okisa = 6 },
				{ toki = 0.3, x = 0, y = OkimonoMitame.KABEYAGURA_NORI + 4, z = 0, kazu = 24, okisa = 7 },
				{ toki = 0.7, x = 0, y = 2, z = 0, kazu = 16, okisa = 6 },
			},
		},
	},
	Rakuseki = { shurui = "Rakuseki", sugata = WANA_SUGATA, ichido = WANA_ICHIDO },
	AburaTsubo = { shurui = "AburaTsubo", sugata = WANA_SUGATA, ichido = WANA_ICHIDO },
	Kagari = { shurui = "Kagari", sugata = WANA_SUGATA, ichido = WANA_ICHIDO },
	-- 藁と油を足した篝火（#695。火をつける所の欄 mitame）
	KagariWara = { shurui = "KagariWara", sugata = WANA_SUGATA, ichido = WANA_ICHIDO },
	KayakuTaru = { shurui = "KayakuTaru", sugata = WANA_SUGATA, ichido = WANA_ICHIDO },
	NoroiKugi = { shurui = "NoroiKugi", sugata = WANA_SUGATA, ichido = WANA_ICHIDO },
	-- 要石（#362）: 狙う先・飛ぶ物・進む動きは無い。働いた変わり目に、玉が上がって足もとに土煙
	Kanameishi = {
		shurui = "Kanameishi",
		sugata = HEIKI_SUGATA,
		ichido = {
			mae = "Mamoru",
			ato = "Hataraita",
			kemuri = { { toki = 0.4, x = 0, y = 1, z = 0, kazu = 10, okisa = 3 } },
		},
	},
}

OkimonoMitame.definitions = TEIGI

function OkimonoMitame.get(shurui: unknown): Teigi?
	return if type(shurui) == "string" then TEIGI[shurui] else nil
end

-- 種類 shurui の、状態 jotai の形。表に無い種類・見た目の無い状態は nil。同じ引数には同じ表を返す（書き換えない）
local katachiCache: { [string]: Katachi } = {}
function OkimonoMitame.katachiOf(shurui: unknown, jotai: unknown): Katachi?
	local teigi = OkimonoMitame.get(shurui)
	local sugata = if teigi and type(jotai) == "string" then teigi.sugata[jotai] else nil
	if not teigi or not sugata then
		return nil
	end
	local key = `{teigi.shurui}/{sugata}`
	local cached = katachiCache[key]
	if cached then
		return cached
	end
	local kumu = KUMU[teigi.shurui]
	local k = kumiOf()
	local katachi: Katachi
	if sugata == ZANGAI then
		-- 残骸の元の並び（守っている間の姿と同じ部品。形を組む関数は、ZANGAI を KAMAE と同じに扱い、残骸に入れない
		-- 部品だけを省く）
		kumu(k, ZANGAI)
		katachi = { buhin = OkimonoMitame.zangaiOf(k.list), fushi = {}, ugoku = false, ugokuKazu = 0 }
	else
		local fushi = kumu(k, sugata)
		local ugokuKazu = 0
		for _, buhin in k.list do
			if fushi[buhin.group] then
				ugokuKazu += 1
			end
		end
		katachi = { buhin = k.list, fushi = fushi, ugoku = sugata == KAMAE, ugokuKazu = ugokuKazu }
	end
	katachiCache[key] = katachi
	return katachi
end

-- 種類 shurui の模型の、足もとの真ん中からの水平の広がり（どの状態でも・どの向きでも収まる半径。部品の水平の箱の角までの
-- 距離のいちばん遠いもの。残骸の広がりを含む。飛ぶ物は含まない）。城の見た目の表（Iga3Shiro.luau）が、置物の周りを空ける幅に
-- 使う（#311。前は決め打ちの 8〜10 で、井楼の残骸 約 16・投石機の腕 約 13 がはみ出した）。表に無い種類は 0
local hankeiCache: { [string]: number } = {}
function OkimonoMitame.hankeiOf(shurui: unknown): number
	local teigi = OkimonoMitame.get(shurui)
	if not teigi then
		return 0
	end
	local cached = hankeiCache[teigi.shurui]
	if cached then
		return cached
	end
	local hankei = 0
	for jotai in teigi.sugata do
		local katachi = OkimonoMitame.katachiOf(teigi.shurui, jotai)
		for _, buhin in if katachi then katachi.buhin else {} do
			local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
			local x, z = math.max(math.abs(x0), math.abs(x1)), math.max(math.abs(z0), math.abs(z1))
			hankei = math.max(hankei, math.sqrt(x * x + z * z))
		end
	end
	hankeiCache[teigi.shurui] = hankei
	return hankei
end

-- 種類 shurui の秒と振れ幅（Config の OkimonoMitame 節。無い種類は全部 0）
local NASHI: Config.OkimonoMitameUgoki = {
	KamaeHaba = 0,
	KamaeShuki = 1,
	IchidoByo = 0,
	TobuHajime = 0,
	TobuKankaku = 0,
	TobuByo = 0,
	TobuTakasa = 0,
	Okure = 0,
	SusumuHayasa = 0,
	YoseByo = 0,
	TobuOkisa = 1,
	TobuO = 0,
	UtsuMae = 0,
	UtsuTobuByo = 0,
	UtsuTakasa = 0,
	MukiByo = 0,
}
function OkimonoMitame.ugokiOf(shurui: string, params: Config.OkimonoMitameSection?): Config.OkimonoMitameUgoki
	return (params or Config.OkimonoMitame)[shurui] or NASHI
end

-- 土煙の粒の数。hikui（低い画質の設定か重い端末。描き手が Aura.hikuiKa で見る）なら HIKUI_TSUBU を掛けて切り上げる（1 つは出す）
function OkimonoMitame.tsubuKazuOf(kazu: number, hikui: boolean): number
	if not hikui then
		return kazu
	end
	return math.max(math.ceil(kazu * OkimonoMitame.HIKUI_TSUBU), 1)
end

-- 描き手が見た状態の変わり目（mae → ato。初めて見た時の mae は nil）で、一度きりの動きを出すか
function OkimonoMitame.ichidoKa(teigi: Teigi, mae: unknown, ato: unknown): boolean
	local ichido = teigi.ichido
	return ichido ~= nil and mae == ichido.mae and ato == ichido.ato
end

-- 値の並び narabi（{ 位置, 値 }。位置は昇る順）を、位置 ichi で引く（間は線でつなぐ。外は端の値）
local function narabiAtai(narabi: { { number } }, ichi: number): number
	local mae = narabi[1]
	if ichi <= mae[1] then
		return mae[2]
	end
	for i = 2, #narabi do
		local tsugi = narabi[i]
		if ichi <= tsugi[1] then
			local haba = tsugi[1] - mae[1]
			local p = if haba > 0 then (ichi - mae[1]) / haba else 1
			return mae[2] + (tsugi[2] - mae[2]) * p
		end
		mae = tsugi
	end
	return mae[2]
end

-- 節の今の値。ugoku は守っている間の小さな動きを続けるか（Katachi.ugoku）、t は秒（描き手の時計）、wariai は一度きりの
-- 動きの秒の割合（0〜1。出していなければ nil）、korogari は模型が前へ転がった距離（スタッド。車輪の節だけが見る。省くと 0）、
-- utsuByo は守っている間の撃つ動きの秒（いちばん新しい撃つ動きの始めから。utsuUgokiByoOf。撃たない間は nil）
function OkimonoMitame.fushiAtai(
	fushi: Fushi,
	ugoki: Config.OkimonoMitameUgoki,
	ugoku: boolean,
	t: number,
	wariai: number?,
	korogari: number?,
	utsuByo: number?
): number
	local hankei = fushi.korogaru
	if hankei then
		-- 前（−z）へ転がると、上の端が前へ動く向き（X 軸まわりに負）
		return if hankei > 0 then -math.deg((korogari or 0) / hankei) else 0
	end
	if wariai then
		local narabi = fushi.ichido
		if not narabi or #narabi == 0 then
			return fushi.ato
		end
		return narabiAtai(narabi, wariai)
	end
	if not ugoku then
		return fushi.ato
	end
	-- 守っている間の撃つ動き（並びの秒の内だけ。外は下の小さな動き）
	local utsu = fushi.utsu
	if utsu and utsuByo and #utsu > 0 and utsuByo >= utsu[1][1] and utsuByo <= utsu[#utsu][1] then
		return narabiAtai(utsu, utsuByo)
	end
	local shuki = ugoki.KamaeShuki * fushi.shuki
	if shuki <= 0 then
		return fushi.naka
	end
	return fushi.naka + fushi.haba * ugoki.KamaeHaba * math.sin(2 * math.pi * t / shuki)
end

-- 飛ぶ物の bango 番目（1 から）が出る秒（一度きりの動きの始めから）と、着く秒
function OkimonoMitame.tobuByoOf(ugoki: Config.OkimonoMitameUgoki, bango: number): (number, number)
	local hajime = ugoki.TobuHajime + (bango - 1) * ugoki.TobuKankaku
	return hajime, hajime + ugoki.TobuByo
end

--------------------------------------------------------------------------------------------------------------------
-- 門の前まで進んで打つ動き（#312）
--------------------------------------------------------------------------------------------------------------------

-- 置物から狙う先まで kyori スタッドの時に、進む距離（止まる所まで。もう近ければ 0）
local function susumuKyoriOf(susumu: Susumu, kyori: number): number
	return math.max(kyori - susumu.temae, 0)
end

-- なめらかな出だしと止まり（0〜1 → 0〜1）
local function nameraka(p: number): number
	local q = math.clamp(p, 0, 1)
	return q * q * (3 - 2 * q)
end

-- 進む動きの秒（一度きりの動きを始めた時から。見た目を替えるまでの待ち Okure は含めない）。kyori は置物から狙う先（門の口の
-- 真ん中）までの水平の距離。進む秒 = 止まる所までの距離 ÷ SusumuHayasa、打つ秒 = 止まった時 + 欄 utsu × IchidoByo、門が開く秒 =
-- 最後の一打、寄せ始め = 止まった時 + IchidoByo、寄せ終わり = 寄せ始め + YoseByo。進む動きの無い種類は nil
function OkimonoMitame.susumuJikokuOf(teigi: Teigi, ugoki: Config.OkimonoMitameUgoki, kyori: number): SusumuJikoku?
	local susumu = teigi.susumu
	if not susumu then
		return nil
	end
	local tomaru = if ugoki.SusumuHayasa > 0 then susumuKyoriOf(susumu, kyori) / ugoki.SusumuHayasa else 0
	local utsu: { number } = {}
	for _, toki in if teigi.ichido then teigi.ichido.utsu or {} else {} do
		table.insert(utsu, tomaru + toki * ugoki.IchidoByo)
	end
	local yoseru = tomaru + ugoki.IchidoByo
	return {
		tomaru = tomaru,
		utsu = utsu,
		-- 打つ時の無い行は、打つ動きの終わり
		akeru = utsu[#utsu] or yoseru,
		yoseru = yoseru,
		owari = yoseru + ugoki.YoseByo,
	}
end

-- 見た目の種類 shurui の兵器が働いてから、門を開けるまでサーバーが待つ秒（状態の変わり目から。見た目を替えるまでの待ち
-- Okure + 最後の一打まで。#312）。進む動きの無い種類・表に無い種類は 0（今までどおり、働いた時に開ける）
function OkimonoMitame.monAkeruMachiOf(shurui: unknown, kyori: number, params: Config.OkimonoMitameSection?): number
	local teigi = OkimonoMitame.get(shurui)
	if not teigi then
		return 0
	end
	local ugoki = OkimonoMitame.ugokiOf(teigi.shurui, params)
	local jikoku = OkimonoMitame.susumuJikokuOf(teigi, ugoki, kyori)
	return if jikoku then ugoki.Okure + jikoku.akeru else 0
end

-- 進む動きの t 秒目（一度きりの動きを始めた時から）の模型の場所。初めの場所・向きの局所で、前（狙う先の方）へ mae、右へ
-- yoko スタッド、向きのずれ muki（度。左へ回るのが +）と、車輪が前へ転がった距離 korogari（下がると減る）。進む動きの無い
-- 種類は全部 0
function OkimonoMitame.susumuIchiOf(
	teigi: Teigi,
	ugoki: Config.OkimonoMitameUgoki,
	kyori: number,
	t: number
): (number, number, number, number)
	local susumu = teigi.susumu
	local jikoku = OkimonoMitame.susumuJikokuOf(teigi, ugoki, kyori)
	if not susumu or not jikoku then
		return 0, 0, 0, 0
	end
	local susumuKyori = susumuKyoriOf(susumu, kyori)
	if t < jikoku.tomaru then
		local mae = susumuKyori * nameraka(if jikoku.tomaru > 0 then t / jikoku.tomaru else 1)
		return mae, 0, 0, mae
	elseif t < jikoku.yoseru then
		return susumuKyori, 0, 0, susumuKyori
	end
	-- 寄せる: 止まった所から、寄せる所（門の線から yoseTemae・右へ yoseYoko）へ、下がりながら鼻を振って戻す
	local nagasa = jikoku.owari - jikoku.yoseru
	local p = if nagasa > 0 then math.clamp((t - jikoku.yoseru) / nagasa, 0, 1) else 1
	local q = nameraka(p)
	local sagaru = kyori - susumu.yoseTemae - susumuKyori
	local michi = math.sqrt(sagaru * sagaru + susumu.yoseYoko * susumu.yoseYoko)
	local furu = susumu.furu * math.sin(math.pi * p) * (if susumu.yoseYoko >= 0 then 1 else -1)
	return susumuKyori + sagaru * q, susumu.yoseYoko * q, furu, susumuKyori - michi * q
end

-- 状態 jotai の止まった姿を描く所（初めの場所・向きの局所で、前へ mae、右へ yoko）。進む種類の働いた後（一度きりの動きの
-- 後の状態）は寄せた所、ほかは置いた所（0, 0）。途中参加の画面と、動きの終わりが同じ所になる
function OkimonoMitame.atoIchiOf(shurui: unknown, jotai: unknown, kyori: number): (number, number)
	local teigi = OkimonoMitame.get(shurui)
	local susumu = if teigi then teigi.susumu else nil
	local ichido = if teigi then teigi.ichido else nil
	if not susumu or not ichido or jotai ~= ichido.ato then
		return 0, 0
	end
	return kyori - susumu.yoseTemae, susumu.yoseYoko
end

-- 一度きりの動きの全部の長さ（秒。節の動きと、最後の飛ぶ物が着くまでの長いほう）。門の前まで進む種類（欄 susumu）は、
-- 進む・打つ・寄せるの全部（kyori は置物から狙う先までの水平の距離。susumuJikokuOf）
function OkimonoMitame.ichidoByoOf(teigi: Teigi, ugoki: Config.OkimonoMitameUgoki, kyori: number?): number
	local jikoku = OkimonoMitame.susumuJikokuOf(teigi, ugoki, kyori or 0)
	if jikoku then
		return jikoku.owari
	end
	-- 向きを変える秒（#345。MukiByo）は、節の動きと飛ぶ物の前に足す
	local ichido = teigi.ichido
	local tobu = if ichido then ichido.tobu else nil
	if not tobu then
		return ugoki.MukiByo + ugoki.IchidoByo
	end
	local _, tsuku = OkimonoMitame.tobuByoOf(ugoki, tobu.kazu)
	return ugoki.MukiByo + math.max(ugoki.IchidoByo, tsuku)
end

--------------------------------------------------------------------------------------------------------------------
-- 守っている間に撃ち続ける動き（#345）
--------------------------------------------------------------------------------------------------------------------

-- n 発目（1 から）を放す秒と、着く秒（兵器が出た時から）。hajime・kankaku は兵器の表の行の欄 utsu（1 発目を放す秒と間隔）、
-- 飛ぶ秒は Config の UtsuTobuByo。サーバーの着弾の当たりと、描き手の弧と着弾の絵が同じ秒になる
function OkimonoMitame.utsuByoOf(
	ugoki: Config.OkimonoMitameUgoki,
	hajime: number,
	kankaku: number,
	n: number
): (number, number)
	local hanatsu = hajime + (n - 1) * kankaku
	return hanatsu, hanatsu + ugoki.UtsuTobuByo
end

-- 兵器が出てから keika 秒までに放した数（0 以上）。守っている間（Mamoru）が keika 秒で終わったら、放した発はここまで
-- （放した発は状態が変わった後も着き、まだ放していない発は出ない。サーバーと描き手が同じ決まりを使う）
function OkimonoMitame.utsuKazuOf(hajime: number, kankaku: number, keika: number): number
	if kankaku <= 0 or keika < hajime then
		return 0
	end
	return math.floor((keika - hajime) / kankaku) + 1
end

-- n 発目の着弾の中心の、行の場所からのずれ（x, z。chirashi の四角の中。発の番号から決め打ちなので、サーバーと描き手で同じ）
function OkimonoMitame.utsuZureOf(n: number, chirashi: number): (number, number)
	local rand = ransu(n * 104729 + 13)
	return (rand() - 0.5) * chirashi, (rand() - 0.5) * chirashi
end

-- n 発目の着く所の中心（ワールド。発ごとのずれを足す前）を、サーバーが放す時に Attribute（UTSU_MATO_ATTRIBUTE）へ書く形
-- （#345 の PM判断 2026-12-06。着く所は撃つたびにサーバーが敵へ寄せるので、発の番号と一緒に 1 つの値で渡す）。
-- 場所は 0.01 に丸めた値を utsuMatoMarumeOf で先に作り、サーバーの当たりも描き手の弧も同じ値を使う
function OkimonoMitame.utsuMatoMarumeOf(atai: number): number
	return math.round(atai * 100) / 100
end

function OkimonoMitame.utsuMatoTextOf(n: number, x: number, y: number, z: number): string
	return string.format("%d:%.2f:%.2f:%.2f", n, x, y, z)
end

-- Attribute の値 text が n 発目の着く所なら、その中心 (x, y, z)。まだ届いていない（前の発のまま・値が無い・形が違う）なら nil
function OkimonoMitame.utsuMatoOf(text: unknown, n: number): (number?, number?, number?)
	if type(text) ~= "string" then
		return nil, nil, nil
	end
	local bango, x, y, z = string.match(text, "^(%d+):(-?[%d%.]+):(-?[%d%.]+):(-?[%d%.]+)$")
	if tonumber(bango) ~= n then
		return nil, nil, nil
	end
	local nx, ny, nz = tonumber(x), tonumber(y), tonumber(z)
	if not nx or not ny or not nz then
		return nil, nil, nil
	end
	return nx, ny, nz
end

-- 兵器が出てから keika 秒目の、節の撃つ動きの秒（いちばん新しく始めた撃つ動きの始めから。n 発目の動きは、放す UtsuMae 秒前に
-- 始める）。まだ 1 発目の動きを始めていなければ nil
function OkimonoMitame.utsuUgokiByoOf(
	ugoki: Config.OkimonoMitameUgoki,
	hajime: number,
	kankaku: number,
	keika: number
): number?
	local n = OkimonoMitame.utsuKazuOf(hajime, kankaku, keika + ugoki.UtsuMae)
	if n <= 0 then
		return nil
	end
	return keika + ugoki.UtsuMae - (hajime + (n - 1) * kankaku)
end

-- 向き kara から saki（度）へ、近い回りで割合 p（0〜1。なめらかな出だしと止まり）だけ回した向き（働いた時に、撃ち続ける先から
-- 狙う先へ向きを変える）
function OkimonoMitame.mukiHokanOf(kara: number, saki: number, p: number): number
	local sa = (saki - kara + 180) % 360 - 180
	return kara + sa * nameraka(p)
end

-- 働いた時に向きを変え始める、狙う先（置物の向き muki。度）からのずれ（度。-180 以上 180 未満）。utsuMuki は守っている間の
-- 模型の向き（いちばん新しい発の着く所か、撃ち続ける先。#345）。無ければ 0（向きは変えず、同じ秒だけ待つ）
function OkimonoMitame.mawasuKaraOf(utsuMuki: number?, muki: number): number
	if utsuMuki == nil then
		return 0
	end
	return (utsuMuki - muki + 180) % 360 - 180
end

-- 働いた時に向きを変える動きの zentai 秒目（一度きりの動きを始めてから）の、狙う先からの向きのずれ（度）と、節の一度きりの
-- 動き・飛ぶ物を数える秒（向きを変え終えた時から。変え終える前は負）。始めの向きのずれ kara がいくつでも、byo 秒で狙う先を
-- 向き終える（#345 の PM判断 2026-12-06。最後の発の向きから始めても、櫓が崩れる時刻 Okure = byo + 石が出て着くまで、と
-- 合う）。byo が 0 以下なら向きを変えない
function OkimonoMitame.mawasuOf(kara: number, byo: number, zentai: number): (number, number)
	if byo <= 0 then
		return 0, zentai
	end
	return OkimonoMitame.mukiHokanOf(kara, 0, zentai / byo), zentai - byo
end

-- 飛ぶ物の bango 番目の、出る所（模型の局所）と、狙う先からのずれ（水平。x, z）。出る所は左右に均等に並べ、ずれは
-- 決め打ちの乱数で chirashi の四角の中に散らす
function OkimonoMitame.tobuKaraOf(tobu: Tobu, bango: number): (number, number, number, number, number)
	local yoko = if tobu.kazu > 1 then ((bango - 1) / (tobu.kazu - 1) - 0.5) * tobu.karaHaba else 0
	local rand = ransu(bango * 7919)
	local zx, zz = (rand() - 0.5) * tobu.chirashi, (rand() - 0.5) * tobu.chirashi
	return tobu.kara[1] + yoko, tobu.kara[2], tobu.kara[3], zx, zz
end

-- 飛ぶ物の位置。p は飛んでいる割合（0〜1）、(kx, ky, kz) は出る所、(sx, sy, sz) は着く所、takasa は弧の高さ（2 点を結ぶ
-- 線から上へ。真ん中でいちばん高い）
function OkimonoMitame.tobuIchiOf(
	p: number,
	takasa: number,
	kx: number,
	ky: number,
	kz: number,
	sx: number,
	sy: number,
	sz: number
): (number, number, number)
	local q = math.clamp(p, 0, 1)
	return kx + (sx - kx) * q, ky + (sy - ky) * q + 4 * takasa * q * (1 - q), kz + (sz - kz) * q
end

-- 模型の正面（局所の −z）を、水平の向き (dx, dz) へ向ける yaw（度。CFrame.Angles(0, yaw, 0)）。向きが無ければ 0
function OkimonoMitame.mukiOf(dx: number, dz: number): number
	if dx == 0 and dz == 0 then
		return 0
	end
	return math.deg(math.atan2(-dx, -dz))
end

-- 働きの並び hataraki（兵器の表の欄。Heiki.Hataraki と同じ形のうち使う分）から、種類 shurui の狙う先（表の欄 nerai の働きの
-- 門・櫓の場所。monOf・yaguraOf は ID から場所を引く。置物と同じ座標系）を並べて返す。狙う先の無い種類・引けない ID は並べない
export type Hataraki = { shurui: string, mon: string?, yagura: { string }? }
-- 狙う先。mon は門を狙う時の門 ID（描き手が、打つたびにその門の扉を揺らす。#312）
export type Ten = { x: number, z: number, mon: string? }
function OkimonoMitame.neraiOf(
	shurui: unknown,
	hataraki: { Hataraki },
	monOf: (id: string) -> Ten?,
	yaguraOf: (id: string) -> Ten?
): { Ten }
	local teigi = OkimonoMitame.get(shurui)
	local result: { Ten } = {}
	if not teigi or not teigi.nerai then
		return result
	end
	for _, item in hataraki do
		if teigi.nerai == "Mon" and item.shurui == "MonAkeru" and item.mon then
			local ten = monOf(item.mon)
			if ten then
				table.insert(result, { x = ten.x, z = ten.z, mon = item.mon })
			end
		elseif teigi.nerai == "Yagura" and item.shurui == "YaguraKuzusu" then
			for _, id in item.yagura or {} do
				local ten = yaguraOf(id)
				if ten then
					table.insert(result, { x = ten.x, z = ten.z })
				end
			end
		end
	end
	return result
end

-- 置物の場所 (x, z) から、狙う先の並びの真ん中へ向く yaw（度）。狙う先が無ければ 0
function OkimonoMitame.neraiMukiOf(x: number, z: number, nerai: { Ten }): number
	if #nerai == 0 then
		return 0
	end
	local sx, sz = 0, 0
	for _, ten in nerai do
		sx += ten.x
		sz += ten.z
	end
	return OkimonoMitame.mukiOf(sx / #nerai - x, sz / #nerai - z)
end

return OkimonoMitame
