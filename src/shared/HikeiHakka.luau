--!strict
-- 遅れて効く秘計の実発火（#182 の PM判断 2026-10-22 18:47。本人の 18:45「爆破罠とか、伏兵とか、条件で後から発動する系のやつは、
-- その時も秘計カットインして！」）。伏兵の実際の奇襲（#113）と爆破罠の実際の爆発（#116）の瞬間に、設置した本人へ秘計の墨帯の
-- カットイン（Sumiobi・SumiobiHyoji）を出すための、知らせ（Remotes.NotifyHikeiHakka）の中身・帯に出す文・同じ仕掛けを1回にする
-- 決まり・設置の帯から実発火の帯へのつなぎの見え方を持つ。Roblox の API は使わない。
--
-- - 設置（秘計の発動）と実発火は別の出来事。実発火は使用回数を消費せず、効果・ダメージも出し直さない（サーバーの HikeiService.hakka は
--   知らせるだけ）。同じ仕掛け（効果）の実発火は1回だけ（ichidoDake）。期限切れ・不発・制圧での取り外し・ステージの終わりでは出さない
-- - 知らせは設置した本人（プレイヤー）にだけ送る。上忍と首領の仕掛けは送らない（敵の未発火の罠と潜伏場所を演出で知らせない）
-- - 帯は自分の秘計の帯と同じ形（顔・朱の「秘計」の印・大きい文字・札・説明）で、大きい文字に実発火の短文（「奇襲開始」「罠が炸裂」）、
--   札に秘計の名前、説明に何が起きたかを出す（mojiOf）
-- - 設置の帯を出している間に実発火が届いたら、2枚目の帯を重ねず、帯と顔はそのまま、名前の段と説明だけを実発火の文に替えて左から
--   出し直す（tsunagiJotaiOf）。出しておく秒数は替えた時から数え直す

local Config = require("./Config")
local Hikei = require("./Hikei")
local Moji = require("./Moji")
local Sumiobi = require("./Sumiobi")

-- 実発火の種類。伏兵の奇襲、爆破罠の爆発
export type Kind = "Kishu" | "Bakuhatsu"

-- 知らせ（Remotes.NotifyHikeiHakka）の中身
export type Hakka = {
	-- 秘計 ID
	hikei: string,
	kind: Kind,
	-- 爆破罠を仕掛けた拠点の ID（伏兵は nil）。表示名はクライアントが ReplicatedStorage.Kyoten の DisplayName から引く
	kyoten: string?,
}

-- 同じ仕掛けを1回にするための、知らせ済みの仕掛けの表（キーは仕掛けの効果。効果が捨てられたら一緒に消える）
export type Zumi = { [any]: boolean }

local HikeiHakka = {}

-- 実発火のある秘計と、その実発火の種類
HikeiHakka.KIND_OF = { Fukuhei = "Kishu", Bakuhawana = "Bakuhatsu" } :: { [string]: Kind }

-- 実発火の帯の大きい文字（実発火と分かる短文）
-- （文は文字の表にあり、読むたびに今の言語で引く。#392）
HikeiHakka.MEI =
	Moji.hyoOf({ Kishu = "HikeiHakka.Mei.Kishu", Bakuhatsu = "HikeiHakka.Mei.Bakuhatsu" }) :: { [Kind]: string }

-- 拠点の ID の長さの上限（RemoteSchema.MAX_ID_LENGTH と同じ）
local KYOTEN_MAX = 64

-- 秘計 hikeiId の実発火の種類。実発火の無い秘計は nil
function HikeiHakka.kindOf(hikeiId: string): Kind?
	return HikeiHakka.KIND_OF[hikeiId]
end

-- 届いた値を実発火の知らせとして受け付けるか。秘計と種類が合い、拠点は無いか長さの上限までの文字列
function HikeiHakka.isHakka(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local hakka = value :: { [string]: unknown }
	if type(hakka.hikei) ~= "string" or Hikei.get(hakka.hikei :: string) == nil then
		return false
	end
	local kind = HikeiHakka.kindOf(hakka.hikei :: string)
	if kind == nil or hakka.kind ~= kind then
		return false
	end
	local kyoten = hakka.kyoten
	return kyoten == nil or (type(kyoten) == "string" and #kyoten > 0 and #kyoten <= KYOTEN_MAX)
end

-- 実発火の帯に出す文。大きい文字は実発火の短文、札は秘計の名前、説明は何が起きたか（爆破罠は仕掛けた拠点の表示名 kyotenName を
-- 入れる。分からなければ入れない）。定義に無い秘計と実発火の無い秘計は nil
function HikeiHakka.mojiOf(hakka: Hakka, kyotenName: string?): Sumiobi.HikeiMoji?
	local definition = Hikei.get(hakka.hikei)
	local kind = HikeiHakka.kindOf(hakka.hikei)
	if not definition or kind == nil or kind ~= hakka.kind then
		return nil
	end
	local setsumei
	if kind == "Kishu" then
		setsumei = Moji.get("HikeiHakka.Setsumei.Kishu")
	elseif kyotenName and kyotenName ~= "" then
		setsumei = Moji.get("HikeiHakka.Setsumei.Bakuhatsu", { kyoten = kyotenName })
	else
		setsumei = Moji.get("HikeiHakka.Setsumei.BakuhatsuNoName")
	end
	return { mei = HikeiHakka.MEI[kind], fuda = Hikei.nameOf(definition.id), setsumei = setsumei }
end

-- 知らせ済みの仕掛けの表を作る
function HikeiHakka.newZumi(): Zumi
	return setmetatable({}, { __mode = "k" }) :: any
end

-- 仕掛け key の実発火を知らせてよいか。初めてなら覚えて true、もう知らせた仕掛けなら false
function HikeiHakka.ichidoDake(zumi: Zumi, key: any): boolean
	if zumi[key] then
		return false
	end
	zumi[key] = true
	return true
end

local function clamp01(value: number): number
	return math.clamp(value, 0, 1)
end

-- 設置の帯から実発火の帯へつないだ帯の、出し始めてから t 秒の見え方。tsunagi は文を替えた時刻（出し始めてからの秒）、hold は
-- 出しておく秒数（文を替えた時から数え直した、出し始めてからの秒）。帯・顔・薄れ方は出し始めからの見え方のまま、名前の段は
-- 替えた時から左から出し直し（新しい帯の名前の段と同じ速さ）、説明は名前の段との間合いを新しい帯と同じにして濃くする
function HikeiHakka.tsunagiJotaiOf(t: number, hold: number, tsunagi: number): Sumiobi.HikeiJotai
	local jotai = Sumiobi.hikeiJotaiOf(t, hold)
	if not jotai.mieru or t < tsunagi then
		return jotai
	end
	local h = Config.Sumiobi.Hikei
	local dt = t - tsunagi
	jotai.mei = Sumiobi.easeOut(dt / h.MeiIn)
	jotai.setsumei = clamp01((dt - (h.SetsumeiAt - h.MeiAt)) / h.SetsumeiFade)
	return jotai
end

-- 設置の帯を出し始めてから elapsed 秒に実発火が届いたとき、帯をつなぐか（出しておく秒数 hold の間で、薄れ始める前ならつなぐ。
-- 薄れ始めていたら、新しい帯として出し直す）
function HikeiHakka.tsunaguOf(elapsed: number, hold: number): boolean
	return elapsed >= 0 and elapsed <= hold
end

return HikeiHakka
