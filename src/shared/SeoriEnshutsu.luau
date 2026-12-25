--!strict
-- 瀬織（KariSeori。雑賀の呪い師、武器は木槌）の型の見た目の計算（#471。わいへい 2026-12-10「主要敵キャラの攻撃時の
-- エフェクトがまだなさそう」）。型の定義の Enshutsu（Config.luau の KataEnshutsuDef）と判定の形から、打った所・札の突き立つ所・
-- 横薙ぎの弧・飛ぶ釘・降る釘の位置を決める。描くのはクライアントの描き手（KataEgaku/Seori.luau）。判定には関わらない
-- （サーバーは読まない）。位置はどれも、足もとを原点に体の向きを前にした（前 mae・右 migi・高さ takasa）で返す。
--
-- - 振り下ろす型（木槌打ち・杭打ち・祓え打ち）: 打った所（uchiOf）と、札の突き立つ所（ochiOf。#649）。箱の型は箱の左右の縁の
--   内側に手前から先まで、輪の型は円の内の斜めの向き
-- - 横薙ぎ（SeoriNagi）: 扇の縁の内側を左から右へ薙ぐ弧（nagiOf。開きは扇の開きの内）
-- - 呪いの釘（SeoriKugi）: 予備動作の間、胸の前で釘を打つ火花を 3 度（kugiUchiOf）、当たりで釘が判定の輪の内へ飛ぶ（kugiTobuOf）。
--   呪いの紫（足を鈍らせる見た目）は WanaService のまま
-- - 乱舞（SeoriRanbu。#549）: 判定の輪の内いっぱいに、上から大釘が次々と打ち込まれる（ranbuOf が並びと時刻、uchikugiOf が
--   その時の高さ）。刺さった釘は当たりのたびに沈み、締めは特大の釘と一緒に頭まで叩き込まれる

local Arashi = require("./Arashi")
local Config = require("./Config")

local SeoriEnshutsu = {}

export type Def = Config.KataEnshutsuDef

-- 足もとを原点に、体の向きを前にした位置
export type Ten = { mae: number, migi: number, takasa: number }

-- 箱の型で木槌が地面を打つ所: 振りの半径（判定の届く長さに対する割合と上限）と、振り終わりの角度（前の水平から下へ）
local FURI_WARIAI = 0.5
local FURI_JOGEN = 5
local FURI_SHITA = math.rad(55)
-- 箱の型の札が突き立つ所: いちばん手前の、足もとからの距離、箱の先から内へ空ける幅、内側へ寄せる札の割合（左右の列をそろえない）
local OCHI_MAE = 2.6
local OCHI_FUCHI = 0.8
local OCHI_YORU = 0.82
-- 輪の型の札が突き立つ所: 判定の半径に対する割合と、前を 0 とした向き（度。真正面と真後ろは、体と相手に重なるので空ける）
local OCHI_HANKEI = 0.68
local OCHI_MUKI = { 56, -56, 142, -142 }
-- 横薙ぎの弧の半径（扇の半径に対する割合）・開き（扇の開きに対する割合）・高さ
local NAGI_HANKEI = 0.84
local NAGI_HIRAKI = 0.9
local NAGI_TAKASA = 3
-- 呪いの釘を打つ所（胸の前）と、打つ時刻（予備動作に対する割合）、飛んだ釘の届く所（判定の半径に対する割合）と高さ
SeoriEnshutsu.MUNE = { mae = 1, migi = 0, takasa = 3.6 } :: Ten
SeoriEnshutsu.KUGI_UCHI = { 0.3, 0.6, 0.9 }
local KUGI_SOTO = 0.85
local KUGI_TAKASA = 0.6
-- 乱舞の大釘（#549）。当たり 1 回ぶんの数（1 回目で円いっぱいに出し、後は隙間を埋める）、当たりの時刻ちょうどに打つ割合、締めの
-- 特大の釘の数、長さ（短い方・長い方・特大）、体の周りを空ける半径、円の縁からの控え、傾き
local RANBU_KAZU = { 22, 13 }
local RANBU_CHOUDO = 0.45
local RANBU_SHIME = 5
local RANBU_NAGASA_MIN = 4.6
local RANBU_NAGASA_MAX = 7.6
local RANBU_NAGASA_SHIME = 15
local RANBU_UCHI = 3.2
local RANBU_HIKAE = 1
local RANBU_KATAMUKI = math.rad(9)
-- 1 回目の釘を頭上に並べ始める、当たりの前の秒。2 回目からの釘が頭上に出る、打つ前の秒。落ちる秒
SeoriEnshutsu.RANBU_NARABU = 0.75
local RANBU_DERU = 0.24
local RANBU_OCHIRU = 0.11
-- 頭上の、釘の先の高さ
local RANBU_TAKASA = 7.5
-- 打ち込んだ時に刺さる深さ（釘の長さに対する割合）、当たりのたびに沈む深さ、沈む秒、締めの後の深さ（頭だけ残る）
local RANBU_FUKASA = 0.22
local RANBU_SHIZUMU = 0.09
local RANBU_SHIZUMU_BYO = 0.06
local RANBU_FUKASA_SHIME = 0.8
-- 締めの後に残る秒と、消える秒
local RANBU_NOKORU = 0.8
local RANBU_KIERU = 0.45
-- 土煙と火花の元の数
SeoriEnshutsu.RANBU_KEMURI = 12
local function shapeOf(kata: Config.KataDef): any
	local hit = kata.Hits[1]
	return if hit then hit.Shape :: any else nil
end

export type Uchi = { ten: Ten, haba: number }

-- 木槌が打つ所（地面）と、判定の横の大きさ（箱は幅、輪は半径）。箱の型は体の前、輪の型は足もと。どちらでもない型は nil
function SeoriEnshutsu.uchiOf(kata: Config.KataDef): Uchi?
	local shape = shapeOf(kata)
	if not shape then
		return nil
	end
	if shape.Kind == "Ring" and type(shape.Radius) == "number" then
		return { ten = { mae = 0, migi = 0, takasa = 0 }, haba = shape.Radius }
	elseif shape.Kind == "Box" and type(shape.Range) == "number" and type(shape.Width) == "number" then
		local mae = math.min(shape.Range * FURI_WARIAI, FURI_JOGEN) * math.cos(FURI_SHITA)
		return { ten = { mae = mae, migi = 0, takasa = 0 }, haba = shape.Width }
	end
	return nil
end

-- kazu 枚の札が突き立つ所（地面。近い順）。hankei は札の幅の半分で、札の端まで判定の内に収める。箱でも輪でもない型は空
function SeoriEnshutsu.ochiOf(kata: Config.KataDef, kazu: number, hankei: number): { Ten }
	local shape = shapeOf(kata)
	local result: { Ten } = {}
	if not shape then
		return result
	end
	local maisu = math.max(math.floor(kazu), 1)
	if shape.Kind == "Ring" and type(shape.Radius) == "number" then
		for index = 1, math.min(maisu, #OCHI_MUKI) do
			local kakudo = math.rad(OCHI_MUKI[index])
			local r = shape.Radius * OCHI_HANKEI
			table.insert(result, { mae = math.cos(kakudo) * r, migi = math.sin(kakudo) * r, takasa = 0 })
		end
	elseif shape.Kind == "Box" and type(shape.Range) == "number" and type(shape.Width) == "number" then
		local soto = math.max(shape.Width / 2 - hankei, 0)
		local saki = math.max(shape.Range - OCHI_FUCHI, OCHI_MAE)
		for index = 1, maisu do
			local wari = if maisu > 1 then (index - 1) / (maisu - 1) else 1
			-- 右左交互。左右の列とも、縁・内・縁の順に少しずらす
			local yoko = soto * (if index % 4 < 2 then 1 else OCHI_YORU)
			table.insert(result, {
				mae = OCHI_MAE + (saki - OCHI_MAE) * wari,
				migi = if index % 2 == 1 then yoko else -yoko,
				takasa = 0,
			})
		end
	end
	return result
end

export type Nagi = { hankei: number, hiraki: number, takasa: number }

-- 横薙ぎの弧（体の真ん中を中心に、前を真ん中にした水平の弧）。扇（Radius・Angle）の中。扇でない型は nil
function SeoriEnshutsu.nagiOf(kata: Config.KataDef): Nagi?
	local shape = shapeOf(kata)
	if not shape or shape.Kind ~= "Sector" or type(shape.Radius) ~= "number" or type(shape.Angle) ~= "number" then
		return nil
	end
	return {
		hankei = shape.Radius * NAGI_HANKEI,
		hiraki = math.rad(math.min(shape.Angle, 360)) * NAGI_HIRAKI,
		takasa = NAGI_TAKASA,
	}
end

-- 呪いの釘を打つ時刻（予備動作 yobi 秒に対する、型を出し始めてからの秒）
function SeoriEnshutsu.kugiUchiOf(yobi: number): { number }
	local result: { number } = {}
	for index, wariai in SeoriEnshutsu.KUGI_UCHI do
		result[index] = yobi * wariai
	end
	return result
end

-- 呪いの釘の当たりで飛ぶ kazu 本の釘の届く所（地面の近く。判定の輪の半径の KUGI_SOTO 倍の円の上に等しく並べる）。輪でない型は空
function SeoriEnshutsu.kugiTobuOf(kata: Config.KataDef, kazu: number): { Ten }
	local shape = shapeOf(kata)
	local result: { Ten } = {}
	if not shape or type(shape.Radius) ~= "number" then
		return result
	end
	local hon = math.max(math.floor(kazu), 1)
	local r = shape.Radius * KUGI_SOTO
	for index = 1, hon do
		local kakudo = (index - 1) * math.pi * 2 / hon
		table.insert(result, { mae = r * math.cos(kakudo), migi = r * math.sin(kakudo), takasa = KUGI_TAKASA })
	end
	return result
end

-- 乱舞の大釘 1 本。x・z は体の真ん中から（体の向きによらない）、at は打ち込まれる時刻（型を出し始めてからの秒）、ban は何回目の
-- 当たりの組か、narabu は頭上に出る時刻
export type Uchikugi = {
	x: number,
	z: number,
	nagasa: number,
	katamukiX: number,
	katamukiZ: number,
	mawari: number,
	ban: number,
	at: number,
	narabu: number,
}

-- 乱舞で打ち込む大釘の並び。jikoku は判定の時刻。輪でない型は空
function SeoriEnshutsu.ranbuOf(kata: Config.KataDef, jikoku: { number }): { Uchikugi }
	local shape = shapeOf(kata)
	local result: { Uchikugi } = {}
	if not shape or type(shape.Radius) ~= "number" or #jikoku < 2 then
		return result
	end
	local hankei = shape.Radius - RANBU_HIKAE
	for index, ochi in Arashi.ochiOf(jikoku, RANBU_KAZU, RANBU_CHOUDO, RANBU_SHIME) do
		-- 0〜1 のばらつき（毎回同じ）
		local a, b, c = (index * 0.618) % 1, (index * 0.414) % 1, (index * 0.732) % 1
		local tokudai = ochi.ban == #jikoku
		local x, z = Arashi.tenOf(index, hankei, RANBU_UCHI)
		if tokudai then
			-- 特大の釘は、体を囲んで等しく並べる
			local kakudo = index * math.pi * 2 / RANBU_SHIME
			x, z = hankei * 0.6 * math.cos(kakudo), hankei * 0.6 * math.sin(kakudo)
		end
		table.insert(result, {
			x = x,
			z = z,
			nagasa = if tokudai
				then RANBU_NAGASA_SHIME
				else RANBU_NAGASA_MIN + (RANBU_NAGASA_MAX - RANBU_NAGASA_MIN) * a,
			katamukiX = RANBU_KATAMUKI * (b * 2 - 1),
			katamukiZ = RANBU_KATAMUKI * (c * 2 - 1),
			mawari = a * math.pi * 2,
			ban = ochi.ban,
			at = ochi.at,
			narabu = if ochi.ban == 1
				then jikoku[1] - SeoriEnshutsu.RANBU_NARABU * (1 - 0.5 * b)
				else ochi.at - RANBU_DERU * (if tokudai then 2 else 1),
		})
	end
	return result
end

-- 型を出し始めてから t 秒の、大釘の様子。saki は先の高さ（地面から。負は地面の中）、utta は打たれた回数、uttaAt は最後に打たれた
-- 時刻、ugoku は動いているか。出る前と消えた後は nil
export type UchikugiJotai = { saki: number, toumei: number, utta: number, uttaAt: number, ugoku: boolean }
function SeoriEnshutsu.uchikugiOf(kugi: Uchikugi, jikoku: { number }, t: number): UchikugiJotai?
	local shime = jikoku[#jikoku]
	if t < kugi.narabu or t >= shime + RANBU_NOKORU + RANBU_KIERU then
		return nil
	end
	local tokudai = kugi.ban == #jikoku
	if t < kugi.at then
		-- 頭上で少し振りかぶり（上がり）、最後の RANBU_OCHIRU 秒で一気に落ちる
		local toumei = 1 - math.clamp((t - kugi.narabu) / 0.1, 0, 1)
		local u = math.clamp((t - (kugi.at - RANBU_OCHIRU)) / RANBU_OCHIRU, 0, 1)
		local takame = math.clamp((t - kugi.narabu) / math.max(kugi.at - RANBU_OCHIRU - kugi.narabu, 0.01), 0, 1)
		local saki = (RANBU_TAKASA + 2 * takame) * (1 - u * u) - kugi.nagasa * RANBU_FUKASA * u * u
		return { saki = saki, toumei = toumei, utta = 0, uttaAt = 0, ugoku = true }
	end
	-- 刺さった後。当たりのたびにもう一段沈む
	local fukasa = RANBU_FUKASA
	local utta, uttaAt = 1, kugi.at
	for ban = kugi.ban + 1, #jikoku do
		local at = jikoku[ban]
		if t < at then
			break
		end
		local mokuteki = if ban == #jikoku
			then RANBU_FUKASA_SHIME
			else math.min(RANBU_FUKASA + RANBU_SHIZUMU * (ban - kugi.ban), RANBU_FUKASA_SHIME)
		fukasa += (mokuteki - fukasa) * math.clamp((t - at) / RANBU_SHIZUMU_BYO, 0, 1)
		utta += 1
		uttaAt = at
	end
	if tokudai then
		fukasa = RANBU_FUKASA
	end
	local kie = math.clamp((t - shime - RANBU_NOKORU) / RANBU_KIERU, 0, 1)
	return {
		saki = -kugi.nagasa * fukasa - kugi.nagasa * 0.3 * kie * kie,
		toumei = kie,
		utta = utta,
		uttaAt = uttaAt,
		ugoku = kie > 0 or t - uttaAt < 0.2,
	}
end

return SeoriEnshutsu
