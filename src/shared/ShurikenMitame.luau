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
-- - 飛ぶ物は判定の Mitame で選ぶ（#293）。Shuriken は武器の手裏剣のモデル、Kitsunebi は狐火の光る玉（部品だけで組む。値は
--   Config.luau の Kata 節の Kitsunebi）。位置と時刻の決め方は同じで、玉は回さない（tobuOf・mawaruOf）。Moji（#487）は
--   宙に書いた漢字一字（判定の Ji。形は MojiKaku）で、書いた所（mojiMotoOf）から水平に飛び、回さない。型の飛ぶ物の Mitame も
--   個体の Attribute（KATA_NAGE_MITAME）で届く
-- - Otonami は三味線の音の波（#488。弁天）。音符の絵と筆の弧で組み（#649）、回さない。大きさは判定の直線の幅で決める（okisaOf。値は
--   Kata 節の Otonami）。型の幅は個体の Attribute（KATA_NAGE_HABA）で届く。型は otonamiMotoOf から水平に飛ぶ
-- - 続けて投げる型（判定の Repeat。イズナの管狐の弾の 3 発。#293）は、型の始めに初発の時刻・数・間隔を書き（renshaOf）、
--   クライアントが全部の発の時刻を並べて待つ（kataHasshaOf）。サーバーが投げなかった発から後だけを取り消す（yametaOf・torikesuOf）

local ActionState = require("./ActionState")
local Config = require("./Config")
local HitShape = require("./HitShape")

local ShurikenMitame = {}

-- 上忍と首領の個体の Attribute（#108）。投げるサーバーの時刻（最後に書き、型をやめたら消す）・飛ぶ水平の向き・届く長さ・速さ
ShurikenMitame.KATA_NAGE_AT = "KataNageAt"
ShurikenMitame.KATA_NAGE_MUKI = "KataNageMuki"
ShurikenMitame.KATA_NAGE_NAGASA = "KataNageNagasa"
ShurikenMitame.KATA_NAGE_HAYASA = "KataNageHayasa"
-- サーバーが投げなかった手裏剣の、投げるはずだった時刻。描いていれば消す。続けて投げる型では、この時刻から後の発をすべて消す（#293）
ShurikenMitame.KATA_NAGE_YAMETA = "KataNageYameta"
-- 飛ぶ物の見た目（判定の Mitame）と、続けて投げる数と間隔（秒）。どれも KATA_NAGE_AT より前に書く（#293）
ShurikenMitame.KATA_NAGE_MITAME = "KataNageMitame"
ShurikenMitame.KATA_NAGE_KAZU = "KataNageKazu"
ShurikenMitame.KATA_NAGE_MA = "KataNageMa"
-- 飛ぶ物の判定の直線の幅（#488。音の波の大きさ）。KATA_NAGE_AT より前に書く
ShurikenMitame.KATA_NAGE_HABA = "KataNageHaba"
-- 飛ぶ字（見た目 Moji の判定の Ji。#487）。KATA_NAGE_AT より前に書く。字の無い型では消す
ShurikenMitame.KATA_NAGE_JI = "KataNageJi"

-- 判定の直線に沿って物を飛ばす見た目（Config.Mitame）と、飛ぶ物を縦の軸の周りに回すか（#293）。手裏剣は回し、狐火の玉は回さない
-- （尾の向きがねじれる）。音の波（#488）と宙に書いた字（Moji。#487。字が読めなくなる）も回さない
local TOBU: { [string]: boolean } = { Shuriken = true, Kitsunebi = false, Otonami = false, Moji = false }

-- 取り消す時刻と投げる時刻を比べるときの、同じ時刻とみなす幅（秒）。続けて投げる間隔よりずっと短い
local ONAJI_JIKOKU = 1e-3

-- 投げる手裏剣1枚（判定1つ）
export type Nage = {
	-- 行動の開始から投げるまでの秒（判定の出る時刻）
	at: number,
	-- 判定の向きを体の正面から右へ回す角度（度）
	yaw: number,
	-- 直線の長さ（スタッド）と飛ぶ速さ（スタッド/秒）
	length: number,
	speed: number,
	-- 飛ぶ物の見た目（判定の Mitame。Shuriken・Kitsunebi・Otonami・Moji。#293 #488 #487）
	mitame: Config.Mitame,
	-- 直線の幅（スタッド。音の波の大きさ。#488）
	haba: number,
	-- 飛ぶ字（見た目 Moji の判定の Ji。#487）
	ji: string?,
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

-- 見た目 mitame が、判定の直線に沿って物を飛ばす見た目か（Shuriken・Kitsunebi・Otonami。#293 #488）
function ShurikenMitame.tobuOf(mitame: string?): boolean
	return mitame ~= nil and TOBU[mitame] ~= nil
end

-- 見た目 mitame の飛ぶ物を、縦の軸の周りに回すか（手裏剣だけ。#293）
function ShurikenMitame.mawaruOf(mitame: string?): boolean
	return mitame ~= nil and TOBU[mitame] == true
end

-- 見た目 mitame の飛ぶ物の大きさの倍率（#488）。音の波は判定の直線の幅 haba を Kata 節の Otonami の Kijun で割った倍率
-- （幅の広い直線ほど大きな波）。ほかの飛ぶ物と、幅の分からないときは 1
function ShurikenMitame.okisaOf(mitame: string?, haba: number?): number
	if mitame ~= "Otonami" or haba == nil or haba <= 0 then
		return 1
	end
	return haba / Config.Kata.Otonami.Kijun
end

-- タイムライン timeline（攻撃の速さで伸び縮みさせたもの）の中の、物を飛ばす見た目（tobuOf）の直線の判定を、投げる順に並べる。
-- 繰り返す判定は回数だけ並べる（ActionState.hits）。同じ時刻の判定の並びは決めない。見た目の無い判定と直線でない判定は入れない
function ShurikenMitame.nageOf(timeline: Config.ActionTimeline): { Nage }
	local list: { Nage } = {}
	for _, scheduled in ActionState.hits(timeline) do
		local hit = scheduled.hit
		local mitame = hit.Mitame
		if mitame and ShurikenMitame.tobuOf(mitame) then
			local shape = HitShape.fromDef(hit.Shape, Config.Hitbox.Height)
			if shape.kind == "Line" then
				table.insert(list, {
					at = scheduled.at,
					yaw = hit.Yaw or 0,
					length = shape.length,
					speed = shape.speed,
					mitame = mitame,
					haba = shape.width,
					ji = hit.Ji,
				})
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

-- 宙に書いた字（見た目 Moji。#487）の飛び始める所。体の真ん中 moto から、水平の向き muki へ Mae、上へ Ue（Kata 節の Moji）。
-- 型の見た目（KataEgaku/Ichiya.luau）が字を書く所と同じ。字は判定の直線の端の同じ高さ（mojiHashiOf）へ水平に飛ぶ
function ShurikenMitame.mojiMotoOf(moto: vector, muki: vector): vector
	local def = Config.Kata.Moji
	return moto + muki * def.Mae + vector.create(0, def.Ue, 0)
end

-- 宙に書いた字の飛ぶ先の基準（kataMichiOf の moto）。体の真ん中から上へ Ue（字の高さのまま飛ぶ）
function ShurikenMitame.mojiHashiOf(moto: vector): vector
	return moto + vector.create(0, Config.Kata.Moji.Ue, 0)
end

-- 音の波（見た目 Otonami。#649）の飛び始める所。手元 te の前への離れのまま、判定の直線の真ん中の、体の真ん中 moto の高さに寄せる
-- （撥を振り抜いた手は低く横へ外れていて、手から出すと音符が後ろのカメラで操作キャラの頭に隠れる）。muki は水平の向き
function ShurikenMitame.otonamiMotoOf(te: vector, moto: vector, muki: vector): vector
	return moto + muki * math.max(vector.dot(te - moto, muki), 0)
end

-- 上忍と首領の型が続けて投げる数と間隔（秒。#293）。投げる順の並び list（nageOf）の先頭から、初発と同じ向き・長さ・速さ・見た目で、
-- 同じ間隔で続く発を数える（判定の Repeat と Interval）。1 発だけなら間隔は 0。並びが空なら 0
function ShurikenMitame.renshaOf(list: { Nage }): (number, number)
	local first = list[1]
	if not first then
		return 0, 0
	end
	local kazu, ma = 1, 0
	for index = 2, #list do
		local nage = list[index]
		local aida = nage.at - list[index - 1].at
		if
			nage.yaw ~= first.yaw
			or nage.length ~= first.length
			or nage.speed ~= first.speed
			or nage.mitame ~= first.mitame
			or nage.haba ~= first.haba
			or aida <= 0
			or (index > 2 and math.abs(aida - ma) > ONAJI_JIKOKU)
		then
			break
		end
		kazu, ma = index, if index == 2 then aida else ma
	end
	return kazu, ma
end

-- 初発を投げるサーバーの時刻 at から、間隔 ma 秒で kazu 発を投げる型の、発ごとの投げる時刻（#293）。数が 1 より小さければ 1 発
function ShurikenMitame.kataHasshaOf(at: number, kazu: number, ma: number): { number }
	local list: { number } = {}
	for index = 0, math.max(math.floor(kazu), 1) - 1 do
		table.insert(list, at + index * math.max(ma, 0))
	end
	return list
end

-- 続けて投げる型の発のうち、時刻 now までに投げる時刻の来た数（#293。判定を出さない見た目だけの型で、投げた発を数える）
function ShurikenMitame.sugitaOf(at: number, kazu: number, ma: number, now: number): number
	local sugita = 0
	for _, hassha in ShurikenMitame.kataHasshaOf(at, kazu, ma) do
		if hassha <= now then
			sugita += 1
		end
	end
	return sugita
end

-- 型をやめたときに、サーバーが投げなかった最初の発の投げるはずだった時刻（KATA_NAGE_YAMETA に書く。#293）。nageta は投げた数。
-- 全部投げていれば nil（取り消す発は無い）
function ShurikenMitame.yametaOf(at: number, kazu: number, ma: number, nageta: number): number?
	if nageta >= math.max(math.floor(kazu), 1) then
		return nil
	end
	return at + math.max(nageta, 0) * math.max(ma, 0)
end

-- 初発の時刻が shohatsu の型の、投げる時刻 hassha の発を、取り消しの知らせ（KATA_NAGE_YAMETA の時刻 yameta）で消すか（#293）。
-- 知らせの時刻から後の発を消し、先に投げた発は残す。知らせより後に初発を投げる型（やめた型の次に出した型。知らせは初発より前には
-- ならない）の発は消さない
function ShurikenMitame.torikesuOf(shohatsu: number, hassha: number, yameta: number): boolean
	return shohatsu <= yameta + ONAJI_JIKOKU and hassha >= yameta - ONAJI_JIKOKU
end

return ShurikenMitame
