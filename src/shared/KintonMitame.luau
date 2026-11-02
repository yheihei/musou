--!strict
-- 金鬼の金遁の見た目（#107 #141 の PM判断 2026-11-02 17:53「今の周囲の棒状のものではなく、包丁と読める形・演出」）の計算。
-- 値は Config.luau の KintonMitame 節、描くのはクライアントの KintonController（サーバーは描かず複製しない）。判定は変えず
-- （Config.luau の Ougi 節の Kinton）、判定の時刻と半径から配置と動きを決める。Roblox の API は使わない。
--
-- - モーション（id125）は手を上げてから地面へ振り下ろし（約 0.56 秒）、屈んだまま、約 1.13 秒から腕を上げ切る（約 1.4 秒）。判定の輪は
--   振り下ろした手の先から広がり、締めの判定は腕を上げ切る所に来る。見た目もこの流れで、地面が焼け（溜め）→ 包丁が内から外へ
--   地面を割って抜け → 大きな牛刀が地面から出て1周払い → 回り切った所で全部が吹き飛ぶ
-- - 包丁の形（katachiOf）は武器の牛刀（assets/weapons/Gyuto）と同じ向きで、柄尻を原点に -Z が切っ先、+Y が峰、-Y が刃。幅広の刃・
--   まっすぐな峰・刃の側から斜めに細る切っ先・刃より細く峰の側に寄った柄（柄と刃の段差）で、小さく見えても包丁と読ませる
-- - 輪の包丁（haichiOf）は、切っ先の水平の距離が判定の輪の外の半径に届く所に根元を置く。根元は輪の内の半径より内へ入れない
-- - 刃の面はカメラへ見せる（jikuOf）。切っ先を上へ立て、面を輪の内側の向きからカメラの向きへ寄せる。刃の向きは全部同じ回りにそろえる
-- - 上下の動きだけで抜き沈めし（ageOf）、打ち上げも真上へ（tobiOf）にして、動く間も切っ先が判定の半径の外へ出ない
-- - 大きな牛刀（okinaOf）は払う傾きで切っ先の水平の距離が締めの判定の半径になる全長にする（okinaNagasaOf）。回り切るのは締めの判定の時刻
-- - 秒は攻撃の速さ 1 のときの値で、タイムラインと同じ倍率で伸び縮みさせる（yoteiOf の bai）

local ActionState = require("./ActionState")
local Config = require("./Config")

local KintonMitame = {}

-- 奥義の ID（キャラクター定義の ougi）
KintonMitame.OUGI = "Kinton"

local DEF = Config.KintonMitame
local UP = vector.create(0, 1, 0)

-- 包丁の部品1つ。position は柄尻を原点にした部品の中心
export type Buhin = {
	name: string,
	kind: "Block" | "Wedge",
	size: vector,
	position: vector,
	-- 部品を前の軸の周りに 180 度回すか（Wedge の平らな面を峰へ、細い端を切っ先へ向ける）
	flip: boolean,
	-- 部品を横の軸の周りに回す角度（ラジアン）。切っ先の斜めの帯
	tilt: number,
	-- 色の名前（Config.luau の KintonMitame 節の Iro）
	iro: string,
	-- 抜けた瞬間に焼けた鉄の色にするか（鋼の刃の部品）
	hagane: boolean,
}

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
}

local function lerp(a: number, b: number, u: number): number
	return a + (b - a) * u
end

local function buhin(
	name: string,
	kind: "Block" | "Wedge",
	x: number,
	y: number,
	z: number,
	py: number,
	pz: number,
	iro: string,
	hagane: boolean
): Buhin
	return {
		name = name,
		kind = kind,
		size = vector.create(x, y, z),
		position = vector.create(0, py, pz),
		flip = false,
		tilt = 0,
		iro = iro,
		hagane = hagane,
	}
end

-- 全長 nagasa の包丁の部品。okina なら、大きな牛刀の細かい部品（鎚の跡と柄の鋲）も足す
function KintonMitame.katachiOf(nagasa: number, okina: boolean?): { Buhin }
	local k = DEF.Katachi
	local tsuka = k.Tsuka * nagasa
	local tsukaTakasa = k.TsukaTakasa * nagasa
	local tsukaAtsumi = k.TsukaAtsumi * nagasa
	local tsukaY = -tsukaTakasa / 2 - k.TsukaSage * nagasa
	local kuchi = k.Kuchigane * nagasa
	local haba = k.Haba * nagasa
	local atsumi = k.Atsumi * nagasa
	local ha = k.HaHaba * nagasa
	local mune = k.Mune * nagasa
	-- 刃の付け根までの距離と、刃の長さ（切っ先へ細らない部分と細る部分）
	local tsukene = tsuka + kuchi
	local mi = nagasa - tsukene
	local hosoru = mi * k.Saki
	local hira = mi - hosoru
	local hiraZ = -(tsukene + hira / 2)
	local hosoruZ = -(tsukene + hira + hosoru / 2)

	local list = {
		buhin("Tsuka", "Block", tsukaAtsumi, tsukaTakasa, tsuka, tsukaY, -tsuka / 2, "Tsuka", false),
		buhin(
			"Kuchigane",
			"Block",
			tsukaAtsumi * 1.25,
			tsukaTakasa * 1.25,
			kuchi,
			tsukaY,
			-(tsuka + kuchi / 2),
			"Kuchigane",
			false
		),
		buhin("Mi", "Block", atsumi, haba - ha, hira, -(haba - ha) / 2, hiraZ, "Mi", true),
		buhin("Ha", "Block", atsumi * 1.1, ha, hira, -(haba - ha / 2), hiraZ, "Ha", false),
		buhin("Mune", "Block", atsumi * 1.2, mune, mi * 0.97, -mune / 2, -(tsukene + mi * 0.97 / 2), "Mune", false),
	}

	-- 切っ先。Wedge の平らな面を峰へ、細い端を切っ先へ向ける
	local saki = buhin("Saki", "Wedge", atsumi, haba, hosoru, -haba / 2, hosoruZ, "Mi", true)
	saki.flip = true
	table.insert(list, saki)

	-- 切っ先の斜めの辺の白い帯。斜めの辺の内側に置き、切っ先の手前で止めて、切っ先の尖りを崩さない
	local shamen = math.atan2(haba, hosoru)
	local hen = math.sqrt(haba * haba + hosoru * hosoru)
	local tomeru = ha / math.tan(shamen)
	local haSaki = buhin(
		"HaSaki",
		"Block",
		atsumi * 1.1,
		ha,
		hen - tomeru,
		-haba / 2 + (ha / 2) * math.cos(shamen) - (tomeru / 2) * math.sin(shamen),
		hosoruZ + (ha / 2) * math.sin(shamen) + (tomeru / 2) * math.cos(shamen),
		"Ha",
		false
	)
	haSaki.tilt = shamen
	table.insert(list, haSaki)

	if okina then
		for index, wariai in { 0.12, 0.3, 0.48 } do
			local takasa = 0.06 + 0.025 * (index % 2)
			table.insert(
				list,
				buhin(
					`Tsuchi{index}`,
					"Block",
					atsumi * 1.15,
					0.04 * nagasa,
					0.06 * nagasa,
					-takasa * nagasa,
					-(tsukene + mi * wariai),
					"Tsuchi",
					false
				)
			)
		end
		for index, wariai in { 0.3, 0.7 } do
			table.insert(
				list,
				buhin(
					`Byo{index}`,
					"Block",
					tsukaAtsumi * 1.15,
					0.024 * nagasa,
					0.024 * nagasa,
					tsukaY,
					-tsuka * wariai,
					"Byo",
					false
				)
			)
		end
	end
	return list
end

-- 大きな牛刀の全長。払う傾きで、切っ先の水平の距離が半径 radius になる長さ
function KintonMitame.okinaNagasaOf(radius: number): number
	local def = DEF.Okina
	return (radius - def.Hankei) / math.cos(math.rad(def.Katamuki))
end

-- タイムライン timeline（攻撃の速さで伸び縮みさせたもの）の見た目の予定。判定の輪が順に並び、一番遅い判定が締めの輪。
-- 輪の形でなければ nil
function KintonMitame.yoteiOf(timeline: ActionState.Timeline): Yotei?
	local hits = ActionState.hits(timeline)
	local last = hits[#hits]
	if not last or last.hit.Shape.Kind ~= "Ring" then
		return nil
	end
	local base = ActionState.duration(Config.Ougi.Timelines[KintonMitame.OUGI])
	local bai = if base > 0 then ActionState.duration(timeline) / base else 1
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

-- 1人の奥義で出す部品の数（包丁の部品と地面の割れ目、大きな牛刀、足元の焼ける円）
function KintonMitame.buhinKazuOf(yotei: Yotei): number
	local kazu = 1 + #KintonMitame.katachiOf(yotei.okina.nagasa, true)
	for _, wa in yotei.wa do
		kazu += wa.kazu * (#KintonMitame.katachiOf(wa.nagasa) + 1)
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
		table.insert(list, { at = wa.at, name = DEF.Oto.Wa })
	end
	table.insert(list, { at = yotei.okina.harai, name = DEF.Oto.Harai })
	table.insert(list, { at = yotei.okina.shime, name = DEF.Oto.Shime })
	return list
end

return KintonMitame
