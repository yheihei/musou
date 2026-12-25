--!strict
-- 祝賀・良報の短い歓声の場面と、素材の中の鳴らす区間と末尾のフェードの計算（#138 の PM判断 2026-10-30。本人の「良いことが
-- 起きた時のチャキーンを短い歓声へ。長ければ切る」）。Roblox の API は使わない。鳴らすのはクライアントの KankiKanri、値は
-- Config.luau の Kanki 節にある。
--
-- - 場面は、敵将の最終撃破（Uchitori。前は Uchitori 節の Oto の金属音）・自分の軍の拠点の制圧（Seiatsu）・右上の上忍の軍団の
--   知らせの良報（Ryoho。どちらも前は法螺貝）と、撃破数の節目（Fushime。前は GekihaEnshutsu 節の Oto の Fushime。#182 の
--   PM判断 2026-10-31 09:24）。どの報告がどの場面かは HokokuOto.luau が、節目は GekihaEnshutsu.kankiOf が決める。悪報・
--   秘計の発動・節目でない撃破の音（加算のまとまり）・画面の決定と取り消し・被弾とガードは歓声にしない
-- - 素材は OtoLogic の「Cheer-Crowd02-3(Short)」（約 4.885 秒、CC BY 4.0）。2026-10-30 に Roblox に音として登録して Kanki 節の Id に
--   入れた。Id を nil に戻すと、どの場面も今までの音を鳴らし、区間とフェードは使わない
-- - 素材を毎回全部鳴らさず、場面ごとに鳴らし始めの位置（Hajime）から鳴らす長さ（Nagasa）だけ鳴らし、末尾の Fade 秒で音量を
--   直線で 0 へ下げる
-- - 出来事が大きいほど長く鳴らす（#638 の PM判断 2026-12-25。良報と 100 撃破 ＜ 拠点の制圧 ＜ 敵将の撃破と 500 撃破 ＜ 千人撃破
--   ＜ 勝利。前はどの場面も同じ 1.85 秒）
-- - 鳴らしている歓声がフェードに入る前に次の歓声が来たら、鳴らし直さずにまとめる（歓声を重ねず、戦闘の音を埋めない）。
--   場面が違っても（節目と良報が同時でも）同じ1つの歓声にまとめる。次のほうが大きな出来事（長い歓声）なら、小さい歓声に
--   埋もれないよう鳴らし直す
-- - 1つの場面の歓声だけを止める頼み（撃破数の節目の歓声を、戦闘の出撃メンバーの間から外れたときに止める）は、鳴らしている
--   歓声がその場面だけで鳴らした（まとめた）ものなら止め、ほかの場面もまとめていたら止めない（tomeruKa）
-- - 確認用に、登録の前でも登録済みの別の音を歓声の代わりに試せる（窓口の SetKankiShiken が、このモジュールの Attribute の
--   ShikenId に書く。Studio のテストプレイで区間とフェードを確かめる用）

local Config = require("./Config")

-- 歓声を鳴らす場面
export type Bamen = "Uchitori" | "Seiatsu" | "Ryoho" | "Fushime" | "FushimeOo" | "FushimeSen" | "Shouri"

-- 素材の中の鳴らす区間（秒）。hajime から owari まで鳴らし、終わりの fade 秒で音量を 0 へ下げる
export type Kukan = {
	hajime: number,
	owari: number,
	fade: number,
}

local Kanki = {}

Kanki.BAMEN = { "Uchitori", "Seiatsu", "Ryoho", "Fushime", "FushimeOo", "FushimeSen", "Shouri" } :: { Bamen }

-- 歓声の素材。出典と規約は README の「クレジット」にも書く
Kanki.SOZAI = {
	-- OtoLogic の公式ページの曲名
	name = "Cheer-Crowd02-3(Short)",
	-- 素材の長さ（秒）。読み込む前の目安で、鳴らすときは読み込んだ Sound の TimeLength を使う
	nagasa = 4.885,
	source = "OtoLogic",
	page = "https://otologic.jp/free/se/applause-cheer01.html",
	license = "CC BY 4.0",
	licensePage = "https://otologic.jp/free/license.html",
}

-- 確認用に、登録の前に歓声の代わりに試す音のアセット ID を書く、このモジュールの Attribute
Kanki.SHIKEN_ATTRIBUTE = "ShikenId"

-- value が Roblox のアセット ID として使える数（1 以上の整数）か
function Kanki.isAssetId(value: unknown): boolean
	return type(value) == "number" and value >= 1 and value == math.floor(value)
end

-- 歓声に鳴らす音のアセット ID。確認用に試す音（shikenId）があればそれを、無ければ登録した素材（configId。Config.luau の
-- Kanki 節の Id）を返す。どちらも無ければ nil（今までの音を鳴らす）
function Kanki.idOf(configId: unknown, shikenId: unknown): number?
	if Kanki.isAssetId(shikenId) then
		return shikenId :: number
	elseif Kanki.isAssetId(configId) then
		return configId :: number
	end
	return nil
end

-- 歓声の素材を登録したか（Config.luau の Kanki 節の Id があるか）
function Kanki.isToroku(): boolean
	return Kanki.isAssetId(Config.Kanki.Id)
end

-- 場面の値（Config.luau の Kanki 節の Bamen）
function Kanki.paramsOf(bamen: Bamen): Config.KankiBamen
	return Config.Kanki.Bamen[bamen]
end

-- 場面の値 params の区間を、長さ sozaiNagasa 秒の素材の中に収める。鳴らし始めの位置と鳴らす長さは 0 より小さくせず、素材の
-- 終わりで切る。フェードは鳴らす長さの内に収める。sozaiNagasa が分からない（0 以下か nil）ときは素材の終わりで切らない
function Kanki.kukanOf(params: Config.KankiBamen, sozaiNagasa: number?): Kukan
	local hajime = math.max(params.Hajime, 0)
	local owari = hajime + math.max(params.Nagasa, 0)
	if sozaiNagasa and sozaiNagasa > 0 then
		hajime = math.min(hajime, sozaiNagasa)
		owari = math.min(owari, sozaiNagasa)
	end
	local fade = math.clamp(params.Fade, 0, owari - hajime)
	return { hajime = hajime, owari = owari, fade = fade }
end

-- 区間を鳴らす秒数
function Kanki.nagasaOf(kukan: Kukan): number
	return kukan.owari - kukan.hajime
end

-- 鳴らし始めから t 秒の音量。フェードの前（t が負のときも）は volume、フェードの間は直線で 0 へ下げ、鳴らし終えたら 0
function Kanki.volumeAt(kukan: Kukan, volume: number, t: number): number
	local nagasa = Kanki.nagasaOf(kukan)
	if t >= nagasa then
		return 0
	end
	local fadeHajime = nagasa - kukan.fade
	if t <= fadeHajime then
		return volume
	end
	return volume * (nagasa - t) / kukan.fade
end

-- 鳴らし始めから t 秒で、区間を鳴らし終えたか（止める時刻か）
function Kanki.owatta(kukan: Kukan, t: number): boolean
	return t >= Kanki.nagasaOf(kukan)
end

-- 鳴らし始めから t 秒の歓声 kukan に、次の歓声 tsugi をまとめるか。フェードに入る前で、次のほうが長くなければまとめる（鳴らし
-- 直さない）。フェードの間・鳴らし終えた後・次のほうが長い（大きな出来事の）時は鳴らし直す
function Kanki.matomeru(kukan: Kukan, t: number, tsugi: Kukan): boolean
	return t >= 0 and t < Kanki.nagasaOf(kukan) - kukan.fade and Kanki.nagasaOf(tsugi) <= Kanki.nagasaOf(kukan)
end

-- 鳴らしている歓声（鳴らし始めた場面とまとめた場面の並び narashita）を、場面 bamen の歓声だけを止める頼みで止めるか。
-- 並びがすべて bamen なら止める。ほかの場面もまとめていたら（節目と敵将の最終撃破が同時など）止めない（ほかの祝賀を
-- 途中で切らない）。並びが空なら止めるものが無いので false
function Kanki.tomeruKa(narashita: { Bamen }, bamen: Bamen): boolean
	if #narashita == 0 then
		return false
	end
	for _, naratta in narashita do
		if naratta ~= bamen then
			return false
		end
	end
	return true
end

return Kanki
