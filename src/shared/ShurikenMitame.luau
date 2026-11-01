--!strict
-- 投げた手裏剣の見た目（#49 の PM判断 2026-10-30「手裏剣が飛んだと分かる見た目」）。判定に見た目 Shuriken（Config.luau の
-- 判定の Mitame。手裏剣セットの3段目・5段目・C5・C6 の直線）がある直線（HitShape の Line）に沿って飛ぶ1枚の、大きさと、
-- 投げてからの秒ごとの位置と回転と、行動のタイムラインから投げる手裏剣の予定を持つ。
-- 描くのはクライアントの NageShurikenController（武器の手裏剣のモデルを写す）。サーバーは描かない（PM判断 2026-10-30 15:45 の3。
-- サーバーで写すと、クライアントには複製の遅れの分だけ後に、体から離れた所から見え始めたため）。Roblox の API は使わない。
--
-- - 判定と同じ原点から同じ向きへ、判定の速さで直線の端まで飛び、端に着いたら消える。直線の当たりは前への距離を速さで割った
--   秒だけ遅れて届く（HitShape.query の delay）ので、手裏剣がその敵の位置を通る時刻に当たる。判定の時刻・長さ・速さは変えない
-- - 当たっても止まらない（直線の判定は貫いて、直線に入った敵すべてに当たる）。壁でも止まらない（プレイヤーの攻撃の判定は
--   壁と落石の岩を見ないので、見た目も判定と同じ長さを飛ぶ。壁で止まるのは上忍と首領の遠くへ届く型だけ。#91）
-- - 刃を水平に寝かせ、縦の軸の周りに回す
-- - 投げる時刻は、サーバーの時間軸（行動を始めた時刻 ActionStartedAt + 判定の時刻）。判定の時刻は、サーバーと同じく攻撃の速さで
--   伸び縮みさせたタイムライン（KogekiYotei.of）から引く（nageOf・yoteiOf）
-- - 投げる前に知った手裏剣は投げる時刻を待つ。投げた後に知った手裏剣は、手元から飛ばし直さず、投げてからの秒の位置から出す。
--   知ったときに飛び終えていた手裏剣は出さない（jotaiOf）
-- - サーバーは判定の時刻までに行動が変わっていたら判定を出さない（CombatService.perform）。行動が変わった時刻（次の
--   ActionStartedAt）が投げる時刻より後なら、サーバーは投げている（nagetaOf）
-- - 上忍と首領の型の手裏剣（#108）は、投げた手元から判定の直線の端へ飛ぶ（kataMichiOf）。投げる時刻・向き・届く長さ・速さは
--   個体の Attribute（KATA_NAGE_*。JoninKotaiService が型の始めに書く）で届く。行動の Attribute は個体に無い

local ActionState = require("./ActionState")
local Config = require("./Config")
local HitShape = require("./HitShape")

local ShurikenMitame = {}

-- 上忍と首領の個体の Attribute（#108）。投げるサーバーの時刻（最後に書き、型をやめたら消す）・飛ぶ水平の向き・届く長さ・速さ
ShurikenMitame.KATA_NAGE_AT = "KataNageAt"
ShurikenMitame.KATA_NAGE_MUKI = "KataNageMuki"
ShurikenMitame.KATA_NAGE_NAGASA = "KataNageNagasa"
ShurikenMitame.KATA_NAGE_HAYASA = "KataNageHayasa"
-- サーバーが投げなかった手裏剣の、投げるはずだった時刻。描いていれば消す
ShurikenMitame.KATA_NAGE_YAMETA = "KataNageYameta"

-- 投げる手裏剣1枚（判定1つ）
export type Nage = {
	-- 行動の開始から投げるまでの秒（判定の出る時刻）
	at: number,
	-- 判定の向きを体の正面から右へ回す角度（度）
	yaw: number,
	-- 直線の長さ（スタッド）と飛ぶ速さ（スタッド/秒）
	length: number,
	speed: number,
}

-- 時刻 now の手裏剣の様子。Mada は投げる前、Tobu は飛んでいる間、Owari は飛び終えた後
export type Jotai = "Mada" | "Tobu" | "Owari"

-- 行動1回の中で投げる手裏剣1枚の予定
export type Yotei = {
	nage: Nage,
	-- 投げるサーバーの時刻（行動を始めた時刻 + at）
	hassha: number,
	-- 予定を作った時刻 now の様子
	jotai: Jotai,
	-- 時刻 now に投げてから経った秒（投げる前は負）
	keika: number,
}

-- 武器の手裏剣のモデル（assets/weapons/Shuriken.model.json。先端から先端まで 2 スタッド、厚み 0.14）に掛ける大きさの倍率。
-- 3 スタッドにして、手裏剣セットの手裏剣を投げる判定の太さ（どれも Width 3）とそろえる（厚みは 0.21 で、横からは細い線になる）
ShurikenMitame.OKISA = 1.5

-- 縦の軸の周りに回す速さ（度/秒）。4枚刃は 90 度ごとに同じ形なので、1コマに 45 度以上回ると止まって見えたり逆に回って
-- 見えたりする。60 fps で1コマ 18 度、30 fps でも 36 度にとどめる
ShurikenMitame.KAITEN = 1080

-- 直線の端まで飛び終える秒（長さ ÷ 速さ）。直線の端にいる敵に当たりが届く秒と同じ。速さが 0 以下なら 0
function ShurikenMitame.jikanOf(length: number, speed: number): number
	if speed <= 0 then
		return 0
	end
	return math.max(length, 0) / speed
end

-- 投げてから t 秒に、原点から前へ進んだ距離（スタッド）。0 から直線の長さまで
function ShurikenMitame.kyoriOf(length: number, speed: number, t: number): number
	return math.clamp(speed * t, 0, math.max(length, 0))
end

-- 投げてから t 秒に、縦の軸の周りに回った角度（ラジアン）
function ShurikenMitame.kaitenOf(t: number): number
	return math.rad(ShurikenMitame.KAITEN) * math.max(t, 0)
end

-- タイムライン timeline（攻撃の速さで伸び縮みさせたもの）の中の、見た目 Shuriken の直線の判定を、投げる順に並べる。
-- 繰り返す判定は回数だけ並べる（ActionState.hits）。同じ時刻の判定の並びは決めない。見た目の無い判定と直線でない判定は入れない
function ShurikenMitame.nageOf(timeline: Config.ActionTimeline): { Nage }
	local list: { Nage } = {}
	for _, scheduled in ActionState.hits(timeline) do
		local hit = scheduled.hit
		if hit.Mitame == "Shuriken" then
			local shape = HitShape.fromDef(hit.Shape, Config.Hitbox.Height)
			if shape.kind == "Line" then
				table.insert(
					list,
					{ at = scheduled.at, yaw = hit.Yaw or 0, length = shape.length, speed = shape.speed }
				)
			end
		end
	end
	return list
end

-- 投げるサーバーの時刻 hassha の手裏剣の、時刻 now の様子と、投げてから経った秒（投げる前は負）。
-- 直線の端まで飛び終える秒（jikanOf）が過ぎていれば Owari
function ShurikenMitame.jotaiOf(hassha: number, now: number, length: number, speed: number): (Jotai, number)
	local keika = now - hassha
	if keika < 0 then
		return "Mada", keika
	end
	if keika >= ShurikenMitame.jikanOf(length, speed) then
		return "Owari", keika
	end
	return "Tobu", keika
end

-- サーバーの時刻 hajime に始めた行動（タイムライン timeline）で投げる手裏剣の、時刻 now の予定を投げる順に並べる
function ShurikenMitame.yoteiOf(timeline: Config.ActionTimeline, hajime: number, now: number): { Yotei }
	local list: { Yotei } = {}
	for _, nage in ShurikenMitame.nageOf(timeline) do
		local hassha = hajime + nage.at
		local jotai, keika = ShurikenMitame.jotaiOf(hassha, now, nage.length, nage.speed)
		table.insert(list, { nage = nage, hassha = hassha, jotai = jotai, keika = keika })
	end
	return list
end

-- 投げるサーバーの時刻 hassha の手裏剣を、サーバーが投げたか。kawatta は行動が変わった時刻（次の ActionStartedAt）で、
-- 変わっていなければ nil。サーバーは判定の時刻に行動が変わっていなければ判定を出すので、変わったのが投げる時刻より後なら投げている
function ShurikenMitame.nagetaOf(hassha: number, kawatta: number?): boolean
	return kawatta == nil or kawatta > hassha
end

-- 上忍と首領の型の手裏剣の飛ぶ道（#108）。手元 te から、判定の直線の端（体の位置 moto から水平の向き muki へ長さ nagasa）へ
-- まっすぐ飛ぶ向きと距離。手元が端に重なっていれば向き muki、距離 0
function ShurikenMitame.kataMichiOf(te: vector, moto: vector, muki: vector, nagasa: number): (vector, number)
	local along = moto + muki * nagasa - te
	local kyori = vector.magnitude(along)
	if kyori < 1e-6 then
		return muki, 0
	end
	return along / kyori, kyori
end

return ShurikenMitame
