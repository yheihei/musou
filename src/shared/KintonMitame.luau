--!strict
-- 金鬼の金遁の見た目（#107 #141 の PM判断 2026-11-02 17:53「今の周囲の棒状のものではなく、包丁と読める形・演出」）の計算。
-- 値は Config.luau の KintonMitame 節、描くのはクライアントの KintonController（サーバーは描かず複製しない）。判定は変えず
-- （Config.luau の Ougi 節の Kinton）、判定の時刻と半径から配置と動きを決める。Roblox の API は使わない。
--
-- - モーション（id125）は手を上げてから地面へ振り下ろし（約 0.56 秒）、屈んだまま、約 1.13 秒から腕を上げ切る（約 1.4 秒）。判定の輪は
--   振り下ろした手の先から広がり、締めの判定は腕を上げ切る所に来る。見た目もこの流れで、地面が焼け（溜め）→ 包丁が内から外へ
--   地面を割って抜け → 大きな牛刀が地面から出て1周払い → 回り切った所で全部が吹き飛ぶ
-- - 包丁と牛刀は Meshy のメッシュ（KataMesh の HOCHO・GYUTO。#583）。置く枠は柄尻を原点に -Z が切っ先、+Y が峰、-Y が刃
-- - 輪の包丁（haichiOf）は、切っ先の水平の距離が判定の輪の外の半径に届く所に根元を置く。根元は輪の内の半径より内へ入れない
-- - 刃の面はカメラへ見せる（jikuOf）。切っ先を上へ立て、面を輪の内側の向きからカメラの向きへ寄せる。刃の向きは全部同じ回りにそろえる
-- - 上下の動きだけで抜き沈めし（ageOf）、打ち上げも真上へ（tobiOf）にして、動く間も切っ先が判定の半径の外へ出ない
-- - 大きな牛刀（okinaOf）は払う傾きで切っ先の水平の距離が締めの判定の半径になる全長にする（okinaNagasaOf）。回り切るのは締めの判定の時刻
-- - 秒は攻撃の速さ 1 のときの値で、タイムラインと同じ倍率で伸び縮みさせる（yoteiOf の bai）。将の型（予備動作と後隙の長さが
--   操作の奥義と違う。#703）は、最初の輪から締めまでの間の長さから出した倍率（kataBaiOf）を渡す

local ActionState = require("./ActionState")
local Config = require("./Config")

local KintonMitame = {}

-- 奥義の ID（キャラクター定義の ougi）
KintonMitame.OUGI = "Kinton"

local DEF = Config.KintonMitame
local UP = vector.create(0, 1, 0)

-- 判定の輪1つの包丁
export type WaYotei = {
	bango: number,
	-- 行動の開始から抜け始めるまでの秒（判定の時刻）
	at: number,
	inner: number,
	outer: number,
	kazu: number,
	nagasa: number,
}

-- 大きな牛刀の時刻（行動の開始からの秒）と大きさ
export type OkinaYotei = {
	deru: number,
	harai: number,
	shime: number,
	yoin: number,
	kieru: number,
	owari: number,
	-- 締めの判定の半径と、牛刀の全長（スタッド）
	hankei: number,
	nagasa: number,
}

export type Yotei = {
	-- 秒に掛ける倍率（攻撃の速さで伸び縮みさせた分）
	bai: number,
	-- 足元の地面が焼け始めて、広がり切って、消えるまでの時刻（行動の開始からの秒）
	netsuKara: number,
	netsuMade: number,
	netsuKie: number,
	wa: { WaYotei },
	okina: OkinaYotei,
}

-- 輪の包丁1本の置き方
export type Haichi = {
	-- 根元の向き（ラジアン）。水平の (cos, sin) が (X, Z)
	kaku: number,
	-- 根元と切っ先の水平の距離（スタッド）
	moto: number,
	saki: number,
	nagasa: number,
	-- 切っ先を水平から上げた角度（ラジアン）
	mizuhei: number,
}

export type OkinaJotai = {
	kaku: number,
	mizuhei: number,
	-- 地面の下から上げる高さのずれ（スタッド。0 以下）
	age: number,
	toumei: number,
	-- 払いの帯を引く間か
	harau: boolean,
	-- 切っ先の水平の距離（スタッド）
	saki: number,
}

export type Oto = {
	at: number,
	name: string,
	-- 登録表の音量の代わりに使う音量。無ければ登録表のまま
	volume: number?,
}

local function lerp(a: number, b: number, u: number): number
	return a + (b - a) * u
end

-- 大きな牛刀の全長。払う傾きで、切っ先の水平の距離が半径 radius になる長さ
function KintonMitame.okinaNagasaOf(radius: number): number
	local def = DEF.Okina
	return (radius - def.Hankei) / math.cos(math.rad(def.Katamuki))
end

-- 最初の判定から最後の判定までの秒
local function aidaOf(timeline: ActionState.Timeline): number
	local hits = ActionState.hits(timeline)
	return if #hits > 0 then hits[#hits].at - hits[1].at else 0
end

-- 将の型のタイムライン timeline の、見た目の秒に掛ける倍率。操作の奥義の、最初の輪から締めまでの秒との比（予備動作と後隙の長さは
-- 見ない）
function KintonMitame.kataBaiOf(timeline: ActionState.Timeline): number
	local base = aidaOf(Config.Ougi.Timelines[KintonMitame.OUGI])
	local aida = aidaOf(timeline)
	return if base > 0 and aida > 0 then aida / base else 1
end

-- タイムライン timeline（攻撃の速さで伸び縮みさせたもの）の見た目の予定。判定の輪が順に並び、一番遅い判定が締めの輪。
-- 輪の形でなければ nil。kimari は秒に掛ける倍率（省くと、操作の奥義の全体の長さとの比）
function KintonMitame.yoteiOf(timeline: ActionState.Timeline, kimari: number?): Yotei?
	local hits = ActionState.hits(timeline)
	local last = hits[#hits]
	if not last or last.hit.Shape.Kind ~= "Ring" then
		return nil
	end
	local base = ActionState.duration(Config.Ougi.Timelines[KintonMitame.OUGI])
	local bai = kimari or if base > 0 then ActionState.duration(timeline) / base else 1
	local wa: { WaYotei } = {}
	for index = 1, #hits - 1 do
		local scheduled = hits[index]
		local shape = scheduled.hit.Shape
		local def = DEF.Wa[index]
		if shape.Kind ~= "Ring" or not def then
			return nil
		end
		table.insert(wa, {
			bango = index,
			at = scheduled.at,
			inner = shape.Inner or 0,
			outer = shape.Radius :: number,
			kazu = def.Kazu,
			nagasa = def.Nagasa,
		})
	end
	local okinaDef = DEF.Okina
	local hankei = last.hit.Shape.Radius :: number
	local shime = last.at
	local kieru = shime + okinaDef.Kieru * bai
	return {
		bai = bai,
		netsuKara = math.min(DEF.Netsu.Kara * bai, timeline.Startup),
		netsuMade = timeline.Startup,
		netsuKie = timeline.Startup + DEF.Netsu.Kie * bai,
		wa = wa,
		okina = {
			deru = shime - okinaDef.DeruMae * bai,
			harai = shime - okinaDef.HaraiMae * bai,
			shime = shime,
			yoin = shime + okinaDef.YoinByo * bai,
			kieru = kieru,
			owari = kieru + okinaDef.KieruByo * bai,
			hankei = hankei,
			nagasa = KintonMitame.okinaNagasaOf(hankei),
		},
	}
end

-- 輪の包丁の、切っ先を水平から上げた角度（ラジアン）
function KintonMitame.mizuheiOf(): number
	return math.rad(90 - DEF.Katamuki)
end

-- 輪 wa の包丁の置き方。切っ先の水平の距離が輪の外の半径に届き、偶数番は輪の幅の Retsu 倍だけ内へ下げる
function KintonMitame.haichiOf(wa: WaYotei): { Haichi }
	local list: { Haichi } = {}
	local mizuhei = KintonMitame.mizuheiOf()
	local deru = wa.nagasa * math.cos(mizuhei)
	for index = 1, wa.kazu do
		local saki = wa.outer
		if index % 2 == 0 then
			saki -= (wa.outer - wa.inner) * DEF.Retsu
		end
		local moto = math.max(saki - deru, DEF.Saisho)
		table.insert(list, {
			kaku = (index - 1) * 2 * math.pi / wa.kazu + math.rad(DEF.Zure) * (wa.bango - 1),
			moto = moto,
			saki = moto + deru,
			nagasa = wa.nagasa,
			mizuhei = mizuhei,
		})
	end
	return list
end

-- 角度 kaku の外への水平の向き
function KintonMitame.sotoOf(kaku: number): vector
	return vector.create(math.cos(kaku), 0, math.sin(kaku))
end

-- 角度が増える回りの後ろの水平の向き（峰を向ける向き。刃が回る向きの前に来る）
function KintonMitame.ushiroOf(kaku: number): vector
	return vector.create(math.sin(kaku), 0, -math.cos(kaku))
end

-- 角度 kaku の刃の面の向き。輪の内側か外側の向き（カメラに近いほう）を、水平のカメラの向き toCamera へ Men の割合で寄せる
function KintonMitame.menOf(kaku: number, toCamera: vector): vector
	local soto = KintonMitame.sotoOf(kaku)
	local flat = vector.create(toCamera.x, 0, toCamera.z)
	if vector.magnitude(flat) < 1e-6 then
		return soto
	end
	local camera = vector.normalize(flat)
	local men = if vector.dot(soto, camera) >= 0 then soto else -soto
	local mixed = men * (1 - DEF.Men) + camera * DEF.Men
	if vector.magnitude(mixed) < 1e-6 then
		return men
	end
	return vector.normalize(mixed)
end

-- 角度 kaku で切っ先を水平から mizuhei（ラジアン）上げた包丁の軸（CFrame の右・上・後ろ）。上は峰、前（後ろの逆）は切っ先。
-- toCamera を渡すと刃の面をカメラへ寄せる（menOf）。峰はどれも回る向きの後ろの側に向ける
function KintonMitame.jikuOf(kaku: number, mizuhei: number, toCamera: vector?): (vector, vector, vector)
	local saki = KintonMitame.sotoOf(kaku) * math.cos(mizuhei) + UP * math.sin(mizuhei)
	local ushiro = KintonMitame.ushiroOf(kaku)
	local mune = ushiro
	if toCamera then
		local cross = vector.cross(saki, KintonMitame.menOf(kaku, toCamera))
		if vector.magnitude(cross) > 1e-6 then
			mune = vector.normalize(cross)
			if vector.dot(mune, ushiro) < 0 then
				mune = -mune
			end
		end
	end
	local back = -saki
	return vector.cross(mune, back), mune, back
end

-- 視線の近くの包丁の透かす濃さ。カメラのすぐ前は誰の奥義でも 1 で隠し、カメラと見ている人の体の間は透かす。fukasa と shin は包丁と
-- 見ている人の体のカメラからの奥行き、yoko は包丁の視線からの横のずれ
function KintonMitame.temaeOf(fukasa: number, shin: number, yoko: number): number
	if math.abs(yoko) > DEF.Temae.Haba then
		return 0
	end
	if fukasa < DEF.Temae.Kin then
		return 1
	end
	return if fukasa < shin then DEF.Temae.Toumei else 0
end

-- 抜け始めてから t 秒の、落ち着いた高さからの上下のずれ（スタッド）と、沈み切ったか。takasa は沈めている深さ。
-- nokori は沈み始める秒（省くと Nokori。途中で技が止まったときに早める）。bai は秒に掛ける倍率
function KintonMitame.ageOf(t: number, takasa: number, bai: number, nokori: number?): (number, boolean)
	local agari = DEF.Agari * bai
	local shizumiAt = nokori or DEF.Nokori * bai
	if t >= shizumiAt then
		local u = (t - shizumiAt) / (DEF.Shizumi * bai)
		return -takasa * math.min(u, 1) ^ 2, u >= 1
	elseif t >= agari then
		return 0, false
	end
	-- 地面の下から抜け、少し行き過ぎて戻る（Back）
	local u = math.max(t, 0) / agari - 1
	local hane = DEF.Hane
	return takasa * ((hane + 1) * u ^ 3 + hane * u ^ 2), false
end

-- 抜け始めてから t 秒の熱さ（1 で焼けた鉄、0 で冷めた鋼）
function KintonMitame.atsusaOf(t: number, bai: number): number
	return 1 - math.clamp(t / (DEF.Same * bai), 0, 1)
end

-- 打ち上げてから t 秒の、上へのずれ（スタッド）・回した角度（ラジアン）・透明度と、終わったか
function KintonMitame.tobiOf(t: number, bai: number): (number, number, number, boolean)
	local def = DEF.Tobi
	local u = math.clamp(t / (def.Byo * bai), 0, 1)
	local age = def.Takasa * (1 - (1 - u) ^ 2)
	return age, math.rad(def.Kaiten) * def.Byo * bai * u, u ^ 2, u >= 1
end

-- 大きな牛刀の、行動の開始から t 秒の様子。kamae は構える角度（ラジアン）。出る前と消えた後は nil
function KintonMitame.okinaOf(okina: OkinaYotei, t: number, kamae: number): OkinaJotai?
	if t < okina.deru or t >= okina.owari then
		return nil
	end
	local def = DEF.Okina
	local kamaeKaku = math.rad(def.Kamae)
	local haraiKaku = math.rad(def.Katamuki)
	local kaku, mizuhei, age = kamae, kamaeKaku, 0
	if t < okina.harai then
		local u = (t - okina.deru) / (okina.harai - okina.deru)
		-- 切っ先が地面の下にある深さから出す
		age = -(okina.nagasa * math.sin(kamaeKaku) + DEF.JimenSage) * (1 - u) ^ 3
	elseif t < okina.shime then
		local u = (t - okina.harai) / (okina.shime - okina.harai)
		kaku = kamae + 2 * math.pi * u ^ def.Kire
		mizuhei = lerp(kamaeKaku, haraiKaku, math.min(u / def.Taoshi, 1))
	else
		local v = math.clamp((t - okina.shime) / (okina.yoin - okina.shime), 0, 1)
		kaku = kamae + 2 * math.pi + math.rad(def.Yoin) * (1 - (1 - v) ^ 2)
		mizuhei = lerp(haraiKaku, math.rad(def.YoinKatamuki), v * v * (3 - 2 * v))
	end
	return {
		kaku = kaku,
		mizuhei = mizuhei,
		age = age,
		toumei = math.clamp((t - okina.kieru) / (okina.owari - okina.kieru), 0, 1),
		harau = t >= okina.harai and t < okina.yoin,
		saki = def.Hankei + okina.nagasa * math.cos(mizuhei),
	}
end

-- 包丁 1 本・大きな牛刀・足元の焼ける円の部品の数（メッシュ・焼けた色の重ね・地割れの板）
KintonMitame.HOCHO_BUHIN = 3
KintonMitame.OKINA_BUHIN = 2
KintonMitame.NETSU_BUHIN = 1

-- 1人の奥義で出す部品の数（包丁と地割れ、大きな牛刀、足元の焼ける円）
function KintonMitame.buhinKazuOf(yotei: Yotei): number
	local kazu = KintonMitame.NETSU_BUHIN + KintonMitame.OKINA_BUHIN
	for _, wa in yotei.wa do
		kazu += wa.kazu * KintonMitame.HOCHO_BUHIN
	end
	return kazu
end

-- 鳴らす音（Config.luau の KintonMitame 節の Oto）。輪ごと・払い始め・締めの時刻（行動の開始からの秒）
function KintonMitame.otoOf(timeline: ActionState.Timeline): { Oto }
	local yotei = KintonMitame.yoteiOf(timeline)
	if not yotei then
		return {}
	end
	local list: { Oto } = {}
	for _, wa in yotei.wa do
		table.insert(list, { at = wa.at, name = DEF.Oto.Wa, volume = DEF.Oto.KinzokuVolume })
	end
	table.insert(list, { at = yotei.okina.harai, name = DEF.Oto.Harai })
	table.insert(list, { at = yotei.okina.shime, name = DEF.Oto.Shime, volume = DEF.Oto.KinzokuVolume })
	return list
end

return KintonMitame
