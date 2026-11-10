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

local Config = require("./Config")

local GuardCounterEnshutsu = {}

export type Enshutsu = "Genko" | "C4"

-- 案を選ぶ workspace の Attribute の名前
GuardCounterEnshutsu.ATTRIBUTE = "GuardCounterEnshutsu"
-- 既定の案
GuardCounterEnshutsu.KIHON = "C4" :: Enshutsu
-- 案の並び
GuardCounterEnshutsu.ENSHUTSUS = { "Genko", "C4" } :: { Enshutsu }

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

-- 武器種 bukishu・案 enshutsu でサーバーが判定の時刻に出す効果（判定の見た目の名前）。出さなければ nil
function GuardCounterEnshutsu.kokaOf(bukishu: string, enshutsu: Enshutsu): Config.Mitame?
	if enshutsu ~= "C4" then
		return nil
	end
	return Config.GuardCounter.C4.Koka[bukishu]
end

-- 効果を出す円（判定の扇 hankei・kakudo に内接する円の Wariai 倍）の、原点から中心までの距離と半径
function GuardCounterEnshutsu.kokaEnOf(hankei: number, kakudo: number): (number, number)
	local oku, en = GuardCounterEnshutsu.naisetsuOf(hankei, kakudo)
	return oku, en * Config.GuardCounter.C4.Wariai
end

-- 武器種 bukishu・案 enshutsu の返しの弧の決め方。現行と、決めていない武器種は nil（Furinuki 節の Waza の決め方を使う）
function GuardCounterEnshutsu.koDefsOf(bukishu: string?, enshutsu: Enshutsu?): { Config.FurinukiKoDef }?
	if enshutsu ~= "C4" or not bukishu then
		return nil
	end
	return Config.GuardCounter.C4.Ko[bukishu]
end

-- 返しの音を、行動の始めから何秒待って鳴らすか。判定の時刻 hanteiAt の mae 秒前（mae を省くと C4 節の OtoMae）。現行は nil（鳴らさない）
function GuardCounterEnshutsu.furiOtoMachiOf(enshutsu: Enshutsu, hanteiAt: number, mae: number?): number?
	if enshutsu ~= "C4" then
		return nil
	end
	return math.max(hanteiAt - (mae or Config.GuardCounter.C4.OtoMae), 0)
end

-- 武器種 bukishu・案 enshutsu で、この反撃の ateta 体目（1 から）に当てたときに鳴らす締めの音の名前。最初の1体だけで、ほかは nil
function GuardCounterEnshutsu.meichuOtoOf(bukishu: string, enshutsu: Enshutsu, ateta: number): string?
	if enshutsu ~= "C4" or ateta ~= 1 then
		return nil
	end
	return Config.GuardCounter.C4.MeichuOto[bukishu]
end

return GuardCounterEnshutsu
