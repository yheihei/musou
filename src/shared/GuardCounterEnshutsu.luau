--!strict
-- ガードカウンターの演出の案（#56 の PM判断 2026-11-10。本人「カウンター発動時のエフェクト、ダサい」「C4の動きと効果を出したら
-- 丁度いい」「効果音もちょっと欲しい」）。現行（Genko）と C4 参考案（C4）を比べる。時間の案（GuardCounterJikan の Ichibyo・
-- Tanshuku）とは別の軸で、判定・威力・無敵・時間は変えず、動き・弧・効果・音だけを替える。Roblox の API は使わない。
-- 値は Config.luau の GuardCounter 節の C4。
--
-- - 案は workspace の Attribute の GuardCounterEnshutsu で選ぶ（窓口の SetGuardCounterEnshutsu）。サーバーは行動を始めるときに読み、
--   クライアントは動きと弧を組むときに読む（反撃の最中に替えると、その1回だけ動きと効果が食い違うことがある。比較用の切り替えなので
--   そのまま）
-- - 動きは Motions の BoneCounterRenzokuC4（各キャラクターの C4 のクリップを、打つコマが判定の時刻に来るように流す）、
--   弧は koDefsOf（Furinuki が描く）
-- - C4 は全周の判定だが、反撃は前の扇だけなので、サーバーが出す効果（煙玉の炸裂・地面の衝撃の輪）は扇に内接する円（naisetsuOf）の
--   中に出し、後ろと横にも当たるように見せない。円は体の前に離れるので、煙が自分の体を隠さない
-- - 返しの音は判定の時刻の少し前（furiOtoMachiOf）、命中の締めの音は最初に当てた1体でだけ鳴らす（meichuOtoOf。空振りでは鳴らさない）
-- - 閃きの案（Hirameki。#56 の PM判断 2026-11-10 の作り直し。本人「カウンター、変な丸い円の光が出るのだけどおかしい」「カウンター成功すると
--   シュイーンって音が鳴ってから反撃発動って感じ」。既定）は、動きと弧の形は C4 参考案のまま、反撃の間の丸い効果（受けの集中光と手元の
--   光の玉・煙玉と炸裂の芯・地面の輪・命中の芯と暈と波紋）を出さない（furinukiKaeOf・kokaOf・meichuOf）。
--   成功の確定に手元の斜めの閃きと少しの火花（hiramekiMadoOf・senOf・chiriOf）と成功音（seikoOtoOf。本人が選んだ音を登録するまでは
--   登録済みの音）、溜めは腕の細い残光（tameOf）、振り出しから命中は武器種ごとの弧（yakuOf）と、刃の正面の爪痕（tsumeatoOf。#428 の
--   PM判断 2026-12-08。本人「地味なので正面に爪痕みたいなエフェクトが武器を振った時にばんって出て」。前への鋭い炸裂 sakuretsuOf から
--   置き換えた）・金鬼の地面の短い破片（hahenOf）。前へ出す効果は判定の扇の中に置き、命中の光と音は当てたときだけ。値は Config の
--   GuardCounter 節の Hirameki
-- - 前へ出す効果の大きさは、その武器種の判定の扇（GuardCounterJikan.hanteiOf。#428）から決める。扇を変えたら効果も付いてくる

local Config = require("./Config")
local GuardCounterJikan = require("./GuardCounterJikan")

local GuardCounterEnshutsu = {}

export type Enshutsu = "Genko" | "C4" | "Hirameki"

-- 案を選ぶ workspace の Attribute の名前
GuardCounterEnshutsu.ATTRIBUTE = "GuardCounterEnshutsu"
-- 既定の案
GuardCounterEnshutsu.KIHON = "Hirameki" :: Enshutsu
-- 案の並び
GuardCounterEnshutsu.ENSHUTSUS = { "Genko", "C4", "Hirameki" } :: { Enshutsu }
-- 閃きの案がサーバーで前へ出す効果の名前（刃の爪痕と、金鬼の地面の破片。鋭い炸裂は今は使う武器種が無い）
GuardCounterEnshutsu.TSUMEATO = "Tsumeato"
GuardCounterEnshutsu.SAKURETSU = "Sakuretsu"
GuardCounterEnshutsu.HAHEN = "Hahen"

-- 成功音。name は登録表（Sounds）の名前、id は本人が選んだ音を登録したアセット ID（あればこちらを volume・hajime・nagasa で鳴らす）
export type SeikoOto = {
	name: string,
	id: number?,
	volume: number?,
	hajime: number?,
	nagasa: number?,
}

-- 演出の案で替える、弧と手元の光と受けの集中光（Furinuki.yoteiOf が使う）。yaku は返しの弧の役目の値、ukeNashi と auraNashi は
-- 受けの集中光と手元の光（どちらも光る玉）を出さないか
export type FurinukiKae = {
	yaku: Config.FurinukiHadeYakuSection?,
	ukeNashi: boolean,
	auraNashi: boolean,
}

-- 出す間（行動の開始からの秒）
export type Mado = {
	from: number,
	to: number,
}

-- 前への鋭い炸裂の筋1本。yaw は体の正面からの向き（度。右が正）、moto は根元（叩きつけた所）の体からの前の距離、kara と made は
-- 根元からの出始めと先の水平の距離
export type Toge = {
	yaw: number,
	moto: number,
	kara: number,
	made: number,
}

-- 爪痕の裂け目1本の両端（体の向きの座標の水平の位置。スタッド）。moto は体に近い低い端、saki は遠い高い端で、Migi は体の右へ、
-- Mae は体の前への距離
export type Kizu = {
	motoMigi: number,
	motoMae: number,
	sakiMigi: number,
	sakiMae: number,
}

-- 地面の破片1つ。yaw は体の正面からの向き（度。右が正）、kyori は体からの水平の距離、okisa は大きさ
export type Kakera = {
	yaw: number,
	kyori: number,
	okisa: number,
}

-- 案の名前か
function GuardCounterEnshutsu.isEnshutsu(value: unknown): boolean
	return type(value) == "string" and table.find(GuardCounterEnshutsu.ENSHUTSUS, value :: Enshutsu) ~= nil
end

-- 値 value（Attribute の中身）の案。案の名前でなければ既定
function GuardCounterEnshutsu.of(value: unknown): Enshutsu
	return if GuardCounterEnshutsu.isEnshutsu(value) then value :: Enshutsu else GuardCounterEnshutsu.KIHON
end

-- 半径 hankei・開き kakudo 度の扇（原点が頂点）に内接する円の、原点から中心までの距離と半径。180 度以上の開きは半円として扱う
-- （円を原点の後ろへ出さない）。開きか半径が 0 以下なら 0, 0
function GuardCounterEnshutsu.naisetsuOf(hankei: number, kakudo: number): (number, number)
	if hankei <= 0 or kakudo <= 0 then
		return 0, 0
	end
	local s = math.sin(math.rad(math.min(kakudo, 180) / 2))
	return hankei / (1 + s), hankei * s / (1 + s)
end

-- 案 enshutsu の動き（Motions の区間の列）と弧の形。閃きの案は C4 参考案と同じ。省くと現行
function GuardCounterEnshutsu.ugokiOf(enshutsu: Enshutsu?): "Genko" | "C4"
	return if enshutsu == "C4" or enshutsu == "Hirameki" then "C4" else "Genko"
end

-- 武器種 bukishu・案 enshutsu でサーバーが判定の時刻に出す効果。C4 参考案は判定の見た目の名前（Kemuri・Shogeki）、閃きの案は
-- TSUMEATO か SAKURETSU か HAHEN。出さなければ nil
function GuardCounterEnshutsu.kokaOf(bukishu: string, enshutsu: Enshutsu): string?
	if enshutsu == "C4" then
		return Config.GuardCounter.C4.Koka[bukishu]
	elseif enshutsu == "Hirameki" then
		return Config.GuardCounter.Hirameki.Koka[bukishu]
	end
	return nil
end

-- 効果を出す円（判定の扇 hankei・kakudo に内接する円の Wariai 倍）の、原点から中心までの距離と半径。周り一周（360 度）の判定は、
-- 原点を中心に判定と同じ半径
function GuardCounterEnshutsu.kokaEnOf(hankei: number, kakudo: number): (number, number)
	if hankei > 0 and kakudo >= 360 then
		return 0, hankei
	end
	local oku, en = GuardCounterEnshutsu.naisetsuOf(hankei, kakudo)
	return oku, en * Config.GuardCounter.C4.Wariai
end

-- 武器種 bukishu・案 enshutsu の返しの弧の決め方。現行と、決めていない武器種は nil（Furinuki 節の Waza の決め方を使う）
function GuardCounterEnshutsu.koDefsOf(bukishu: string?, enshutsu: Enshutsu?): { Config.FurinukiKoDef }?
	if GuardCounterEnshutsu.ugokiOf(enshutsu) ~= "C4" or not bukishu then
		return nil
	end
	return Config.GuardCounter.C4.Ko[bukishu]
end

-- 返しの音を、行動の始めから何秒待って鳴らすか。判定の時刻 hanteiAt の mae 秒前（mae を省くと案の節の OtoMae）。現行は nil（鳴らさない）
function GuardCounterEnshutsu.furiOtoMachiOf(enshutsu: Enshutsu, hanteiAt: number, mae: number?): number?
	local otoMae: number
	if enshutsu == "C4" then
		otoMae = Config.GuardCounter.C4.OtoMae
	elseif enshutsu == "Hirameki" then
		otoMae = Config.GuardCounter.Hirameki.OtoMae
	else
		return nil
	end
	return math.max(hanteiAt - (mae or otoMae), 0)
end

-- 案 enshutsu の返しの音（振りの音）の、武器種ごとに読み替える前の名前（Sounds.bukishuOtoOf に渡す）。現行は nil（鳴らさない）
function GuardCounterEnshutsu.furiOtoOf(enshutsu: Enshutsu): string?
	if enshutsu == "C4" then
		return "ChargeKogeki"
	elseif enshutsu == "Hirameki" then
		return Config.GuardCounter.Hirameki.FuriOto
	end
	return nil
end

-- 武器種 bukishu・案 enshutsu で、この反撃の ateta 体目（1 から）に当てたときに鳴らす締めの音の名前。最初の1体だけで、ほかは nil
function GuardCounterEnshutsu.meichuOtoOf(bukishu: string, enshutsu: Enshutsu, ateta: number): string?
	if ateta ~= 1 then
		return nil
	end
	if enshutsu == "C4" then
		return Config.GuardCounter.C4.MeichuOto[bukishu]
	elseif enshutsu == "Hirameki" then
		return Config.GuardCounter.Hirameki.MeichuOto[bukishu]
	end
	return nil
end

-- 案 enshutsu の命中の締めの音の音量
function GuardCounterEnshutsu.meichuOnryoOf(enshutsu: Enshutsu): number
	return if enshutsu == "Hirameki"
		then Config.GuardCounter.Hirameki.MeichuOnryo
		else Config.GuardCounter.C4.MeichuOnryo
end

-- アセット ID として使える値か（正の整数）
local function isAssetId(value: unknown): boolean
	return type(value) == "number" and value > 0 and value % 1 == 0
end

-- 案 enshutsu・時間の案 an の成功音（成功を確定した瞬間に1回）。閃きの案は、時間の案ごとの Id（本人が選んだ音を登録したアセット ID）が
-- あればその音、無ければ Daiyaku の登録済みの音。ほかの案は今までの音。hyo は確かめる用の差し替え（省くと Config の値）
function GuardCounterEnshutsu.seikoOtoOf(
	enshutsu: Enshutsu,
	an: string,
	hyo: { [string]: Config.GuardCounterSeikoOtoDef }?
): SeikoOto
	if enshutsu ~= "Hirameki" then
		return { name = "GuardCounterSeiko" }
	end
	local section = Config.GuardCounter.Hirameki.SeikoOto
	local def = (hyo or section.An)[an]
	if def and isAssetId(def.Id) then
		return {
			name = section.Daiyaku,
			id = def.Id,
			volume = def.Volume,
			hajime = math.max(def.Hajime, 0),
			nagasa = def.Nagasa,
		}
	end
	return { name = section.Daiyaku }
end

-- 武器種 bukishu・案 enshutsu の、弧と手元の光と受けの集中光の替え方。閃きの案だけで、ほかは nil（今までどおり）
function GuardCounterEnshutsu.furinukiKaeOf(bukishu: string?, enshutsu: Enshutsu?): FurinukiKae?
	if enshutsu ~= "Hirameki" then
		return nil
	end
	return {
		yaku = GuardCounterEnshutsu.yakuOf(bukishu, enshutsu),
		ukeNashi = true,
		auraNashi = true,
	}
end

-- 武器種 bukishu・案 enshutsu の返しの弧と軌跡の役目の値。閃きの案の、決めてある武器種だけ（ほかは nil で、Furinuki 節の Kaeshi）
function GuardCounterEnshutsu.yakuOf(bukishu: string?, enshutsu: Enshutsu?): Config.FurinukiHadeYakuSection?
	if enshutsu ~= "Hirameki" or not bukishu then
		return nil
	end
	return Config.GuardCounter.Hirameki.Yaku[bukishu]
end

-- 武器種 bukishu・案 enshutsu の命中の光（当てた体を光らせる色と秒）。閃きの案だけで、ほかは nil（今までの命中の火花）
function GuardCounterEnshutsu.meichuOf(bukishu: string, enshutsu: Enshutsu): Config.GuardCounterMeichuDef?
	if enshutsu ~= "Hirameki" then
		return nil
	end
	return Config.GuardCounter.Hirameki.Meichu[bukishu]
end

-- 案 enshutsu の成功の合図の閃きと火花を出し始められる間（行動の開始からの秒。成功を確定した時刻から、知るのが遅れた画面のための
-- Okure 秒後まで）。閃きの案だけで、ほかは nil。出した画面では、出した時から hiramekiNagasaOf 秒で消す（遅れて知った画面でも
-- 合図を始めから見せる。成功の確定から Okure 秒より後には始めない）
function GuardCounterEnshutsu.hiramekiMadoOf(enshutsu: Enshutsu?): Mado?
	if enshutsu ~= "Hirameki" then
		return nil
	end
	return { from = 0, to = Config.GuardCounter.Hirameki.Sen.Okure }
end

-- 成功の合図の閃きと火花を、出してから消すまでの秒（線と火花の長いほう）
function GuardCounterEnshutsu.hiramekiNagasaOf(): number
	local section = Config.GuardCounter.Hirameki
	return math.max(section.Sen.Nokori, section.Chiri.Nokori)
end

-- 閃きの線の、出してから t 秒の長さ（スタッド）と濃さ（0〜1。0 は出さない）。出始めの Hajime の割合の長さから Nobi 秒で伸び切り、
-- 伸び切ってから Nokori 秒までに（1 − 経過の割合）の2乗で消える
function GuardCounterEnshutsu.senOf(t: number): (number, number)
	local sen = Config.GuardCounter.Hirameki.Sen
	if t < 0 or t >= sen.Nokori then
		return 0, 0
	end
	local nobi = if sen.Nobi > 0 then math.min(t / sen.Nobi, 1) else 1
	local nagasa = sen.Nagasa * (sen.Hajime + (1 - sen.Hajime) * nobi)
	if t <= sen.Nobi or sen.Nokori <= sen.Nobi then
		return nagasa, 1
	end
	local nokoru = 1 - (t - sen.Nobi) / (sen.Nokori - sen.Nobi)
	return nagasa, nokoru * nokoru
end

-- 閃きの線の端の向き（閃きを出した所から見た体の向きの座標。x が右、y が上、z が後ろ）。水平から Katamuki 度だけ起こした向き
function GuardCounterEnshutsu.senMukiOf(): vector
	local kaku = math.rad(Config.GuardCounter.Hirameki.Sen.Katamuki)
	return vector.create(math.cos(kaku), math.sin(kaku), 0)
end

-- index 番目（1 から Chiri.Kazu まで）の火花の、出してから t 秒の位置（閃きを出した所から見た体の向きの座標。x が右、y が上、
-- z が後ろ）と進む向き（単位ベクトル）と濃さ（0〜1）。出していない間は nil。体の正面に直交する面の Kara〜Made 度へ均等に散らし、
-- 少し前へ飛ばして、重さで落とす。偶数番目は遅い
function GuardCounterEnshutsu.chiriOf(index: number, t: number): (vector?, vector?, number)
	local chiri = Config.GuardCounter.Hirameki.Chiri
	if index < 1 or index > chiri.Kazu or t < 0 or t >= chiri.Nokori then
		return nil, nil, 0
	end
	local kaku = math.rad(chiri.Kara + (chiri.Made - chiri.Kara) * (index - 0.5) / chiri.Kazu)
	local muki = vector.normalize(vector.create(math.cos(kaku), math.sin(kaku), -chiri.Mae))
	local hayasa = chiri.Hayasa * (if index % 2 == 0 then 0.72 else 1)
	local ochi = vector.create(0, -chiri.Juryoku, 0)
	local ichi = muki * (hayasa * t) + ochi * (t * t / 2)
	local sokudo = muki * hayasa + ochi * t
	return ichi, vector.normalize(sokudo), 1 - t / chiri.Nokori
end

-- 案 enshutsu・行動の長さ duration（時間の案を決める）の、溜めの間の腕の細い残光を出す間（行動の開始からの秒）。Tame.Kara から
-- 振り出しの時刻まで。閃きの案だけで、ほかは nil（軌跡は今までどおり判定の前後だけ）
function GuardCounterEnshutsu.tameOf(enshutsu: Enshutsu?, duration: number?): Mado?
	if enshutsu ~= "Hirameki" then
		return nil
	end
	local furi = GuardCounterJikan.kugiriOf(GuardCounterJikan.anOfDuration(duration)).Furi
	return { from = math.min(Config.GuardCounter.Hirameki.Tame.Kara, furi), to = furi }
end

-- 半径 hankei・開き kakudo 度の判定の扇の中に出す、前への鋭い炸裂の筋（刃）。体の前 Moto の所（叩きつけた所）を根元に、扇の半分の
-- 開きの Hirogari 倍までへ均等に広げ、先は扇の半径の Wariai 倍の円まで届く長さの Made（真ん中）〜MadeHashi（端）倍。
-- 根元が扇の中で、向きが扇の開きの中なので、筋は扇の外へ出ない。扇が無ければ空
function GuardCounterEnshutsu.sakuretsuOf(hankei: number, kakudo: number): { Toge }
	local section = Config.GuardCounter.Hirameki
	local def = section.Sakuretsu
	local soto = hankei * section.Wariai
	local toge: { Toge } = {}
	if hankei <= 0 or kakudo <= 0 or def.Kazu < 1 or soto <= def.Moto then
		return toge
	end
	local hiraki = math.min(kakudo, 180) / 2 * def.Hirogari
	for index = 1, def.Kazu do
		local wari = if def.Kazu > 1 then (index - 1) / (def.Kazu - 1) * 2 - 1 else 0
		local yaw = hiraki * wari
		-- 根元から yaw の向きへ、半径 soto の円に届くまでの距離
		local mae = def.Moto * math.cos(math.rad(yaw))
		local todoku = -mae + math.sqrt(mae * mae - def.Moto * def.Moto + soto * soto)
		local made = todoku * (def.Made + (def.MadeHashi - def.Made) * math.abs(wari))
		if made > def.Kara then
			table.insert(toge, { yaw = yaw, moto = def.Moto, kara = def.Kara, made = made })
		end
	end
	return toge
end

-- 半径 hankei・開き kakudo 度の判定の扇の中に出す、正面の爪痕の裂け目（刃。#428）。体の正面から Naname 度の向きの平行な線を、
-- 体からの距離（線までの距離）が半径の Kara 倍から効果を収める円（半径の Wariai 倍）の Made 倍までに均等に Kazu 本並べ、それぞれを
-- 扇の中に収まる所で切る（扇の幅いっぱいの斜めの裂け目）。真ん中の線は、裂け目の太さの半分だけ内側の円と辺の中に収めるので、
-- 太さを入れても扇の外へ出ない。体に近い端（前への距離が小さい端）が moto。切った長さが Mijikai より短い線は出さない。扇が無ければ空
function GuardCounterEnshutsu.tsumeatoOf(hankei: number, kakudo: number): { Kizu }
	local section = Config.GuardCounter.Hirameki
	local def = section.Tsumeato
	local kizu: { Kizu } = {}
	local yohaku = def.Haba / 2
	local soto = math.min(hankei * section.Wariai, hankei - yohaku)
	local chikai = hankei * def.Kara
	local tooi = soto * def.Made
	if hankei <= 0 or kakudo <= 0 or def.Kazu < 1 or tooi <= chikai then
		return kizu
	end
	-- 裂け目の向き（右、前）と、線を並べる向き（裂け目に直交する、前の側）
	local naname = math.rad(def.Naname)
	local mukiMigi, mukiMae = math.sin(naname), math.cos(naname)
	local narabi = if mukiMigi >= 0 then 1 else -1
	local narabiMigi, narabiMae = -mukiMae * narabi, mukiMigi * narabi
	-- 扇の左右の辺の内向きの法線（右、前）は (±cos, sin)
	local hiraki = math.rad(math.min(kakudo, 180) / 2)
	local henMigi, henMae = math.cos(hiraki), math.sin(hiraki)
	for index = 1, def.Kazu do
		local wari = if def.Kazu > 1 then (index - 1) / (def.Kazu - 1) else 0.5
		local kyori = chikai + (tooi - chikai) * wari
		-- 線の、体に一番近い点
		local motoMigi, motoMae = narabiMigi * kyori, narabiMae * kyori
		-- 線の上の位置 t（一番近い点から裂け目の向きへの距離）の、円の中の範囲
		local han = math.sqrt(soto * soto - kyori * kyori)
		local kara, made = -han, han
		-- 左右の辺から yohaku だけ内側の範囲へ狭める
		for _, migi in { henMigi, -henMigi } do
			local susumi = mukiMigi * migi + mukiMae * henMae
			local tarinai = yohaku - (motoMigi * migi + motoMae * henMae)
			if susumi > 1e-9 then
				kara = math.max(kara, tarinai / susumi)
			elseif susumi < -1e-9 then
				made = math.min(made, tarinai / susumi)
			elseif tarinai > 0 then
				made = kara - 1
			end
		end
		if made - kara >= def.Mijikai and made > kara then
			-- 前への距離が小さい端を moto（低い端）にする
			local a, b = kara, made
			if mukiMae < 0 then
				a, b = made, kara
			end
			table.insert(kizu, {
				motoMigi = motoMigi + mukiMigi * a,
				motoMae = motoMae + mukiMae * a,
				sakiMigi = motoMigi + mukiMigi * b,
				sakiMae = motoMae + mukiMae * b,
			})
		end
	end
	return kizu
end

-- 半径 hankei・開き kakudo 度の判定の扇の中に出す、地面の短い破片（金鬼）。扇の半分の開きの Hirogari 倍までへ均等に並べ、体からの
-- 距離は半径の Kara〜Made 倍を番号で散らし、近いほど大きくする。外へ Tobi 動いても扇の半径の Wariai 倍を越えない。扇が無ければ空
function GuardCounterEnshutsu.hahenOf(hankei: number, kakudo: number): { Kakera }
	local section = Config.GuardCounter.Hirameki
	local def = section.Hahen
	local kakera: { Kakera } = {}
	if hankei <= 0 or kakudo <= 0 or def.Kazu < 1 then
		return kakera
	end
	local hiraki = math.min(kakudo, 180) / 2 * def.Hirogari
	local soto = hankei * section.Wariai - def.Tobi - def.Okisa / 2
	for index = 1, def.Kazu do
		local wari = if def.Kazu > 1 then (index - 1) / (def.Kazu - 1) * 2 - 1 else 0
		-- 番号で 1・0.5・0 を繰り返す（遠い・中ほど・近い）
		local toosa = (index * 2 % 3) / 2
		local kyori = math.min(hankei * (def.Kara + (def.Made - def.Kara) * toosa), soto)
		if kyori > 0 then
			table.insert(kakera, {
				yaw = hiraki * wari,
				kyori = kyori,
				okisa = def.OkisaSaisho + (def.Okisa - def.OkisaSaisho) * (1 - toosa),
			})
		end
	end
	return kakera
end

return GuardCounterEnshutsu
