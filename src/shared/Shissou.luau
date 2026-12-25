--!strict
-- 疾走（#639 の PM判断 2026-12-25。桜井政博「遅さは罪」「速さは、遅くなる条件があるから効く」）に、入る・続く・解けるの計算。
-- 走り続けると歩く速さが上がり、攻める・守る・当てられる・止まるで解ける。ボタンは無い。
-- 判定はサーバーの ShissouService だけがして、見回りごとに測った値（Hakari）をここへ渡す。見た目（画角・上体の前傾・足もとの筆の煙）は
-- クライアントの ShissouController。値は Config.luau の Shissou 節
--
-- - 入る: 今の歩く速さの Hairu.Wariai 倍以上の水平の速さで、足を地面に付けて Hairu.Byo 秒続けて走ったら。遅くなったら数え直す。
--   空中は数えない（落下や吹き飛びの速さで入らない）。走りながら跳んだ間は、それまでの秒を残す。
--   戦いのそば（tatakaiKa。相手の軍の拠点の中か、相手の体が近い）では数え直し、最後に戦ってから Tatakai.Byo 秒は、秒は数えるが
--   入るのを待つ（#643。本人 2026-12-25「拠点内の通常戦闘時にも発動しちゃう」）。入った後は見ないので、敵の群れへ走り込んでも続く
-- - 解ける: 出せない間（kanou が false。行動の最中・倒れた・戦闘でない・待機中）、今の歩く速さの Toku.Wariai 倍より遅いのが
--   Toku.Byo 秒続いた時、歩く速さそのものが疾走の間の一番速い値の Toku.Ashidome 倍より下がった時（罠の足止め）
-- - 歩く速さは、兵站切断・罠の呪い・特技の補正を掛けた後の値（Humanoid の WalkSpeed）で受け取る。足が遅くなっている間は、
--   その遅い速さを基準に入り、倍率は掛け合わせになる

local Shissou = {}

-- 疾走している体に付ける Attribute（true。解けたら消す）
Shissou.ATTRIBUTE = "Shissou"

-- Config.luau の Shissou 節のうち、ここで使う欄
export type Params = {
	Hairu: { Wariai: number, Byo: number },
	Tatakai: { Kyori: number, Byo: number },
	Toku: { Wariai: number, Byo: number, Ashidome: number },
}

export type Jotai = {
	shissou: boolean, -- 疾走しているか
	hashiri: number, -- 疾走に入る前の、続けて走った秒
	osoi: number, -- 疾走の間の、続けて遅かった秒
	saikou: number, -- 疾走の間に見た、一番速い歩く速さ
}

export type Hakari = {
	kanou: boolean, -- 疾走を出せる間か
	hayasa: number, -- 体の水平の速さ（スタッド/秒）
	sokudo: number, -- 今の歩く速さ（スタッド/秒）
	kuchu: boolean, -- 空中か
	-- 入る前だけに使う、戦いの様子
	jinchi: boolean?, -- 相手の軍の拠点の中か
	tekiKyori: number?, -- 一番近い相手の軍の体までの水平の距離（スタッド。いなければ nil）
	saigo: number?, -- 最後に攻撃・被弾（ガードで受けた時も）してからの秒（まだなら nil）
}

-- 解けた理由。Jama は出せない間になった、Osoi は止まったか大きく遅くなった、Ashidome は歩く速さを落とされた
export type Riyu = "Jama" | "Osoi" | "Ashidome"

-- 見回りの間隔（0.1 秒）を足していくと 1 秒にわずかに届かない分
local GOSA = 1e-6

function Shissou.new(): Jotai
	return { shissou = false, hashiri = 0, osoi = 0, saikou = 0 }
end

-- 走った秒を数え直す、戦いのそばか。相手の軍の拠点の中か、相手の体が Tatakai.Kyori より近ければ true
function Shissou.tatakaiKa(hakari: Hakari, params: Params): boolean
	local kyori = hakari.tekiKyori
	return hakari.jinchi == true or (kyori ~= nil and kyori < params.Tatakai.Kyori)
end

-- dt 秒進めた状態。疾走が解けた時だけ、2 つ目に理由を返す
function Shissou.susumeru(jotai: Jotai, hakari: Hakari, dt: number, params: Params): (Jotai, Riyu?)
	if jotai.shissou then
		if not hakari.kanou then
			return Shissou.new(), "Jama"
		end
		local saikou = math.max(jotai.saikou, hakari.sokudo)
		if hakari.sokudo < saikou * params.Toku.Ashidome then
			return Shissou.new(), "Ashidome"
		end
		local osoi = if hakari.hayasa < hakari.sokudo * params.Toku.Wariai then jotai.osoi + dt else 0
		if osoi + GOSA >= params.Toku.Byo then
			return Shissou.new(), "Osoi"
		end
		return { shissou = true, hashiri = 0, osoi = osoi, saikou = saikou }, nil
	end
	local hashiru = hakari.sokudo > 0 and hakari.hayasa >= hakari.sokudo * params.Hairu.Wariai
	if not hakari.kanou or not hashiru or Shissou.tatakaiKa(hakari, params) then
		return Shissou.new(), nil
	end
	local hashiri = jotai.hashiri + (if hakari.kuchu then 0 else dt)
	local matsu = hakari.kuchu or (hakari.saigo ~= nil and hakari.saigo < params.Tatakai.Byo)
	if hashiri + GOSA >= params.Hairu.Byo and not matsu then
		return { shissou = true, hashiri = 0, osoi = 0, saikou = hakari.sokudo }, nil
	end
	return { shissou = false, hashiri = hashiri, osoi = 0, saikou = 0 }, nil
end

return Shissou
