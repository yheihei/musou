--!strict
-- 瀬織（KariSeori。雑賀の呪い師、武器は木槌）の型の見た目の計算（#471。わいへい 2026-12-10「主要敵キャラの攻撃時の
-- エフェクトがまだなさそう」）。型の定義の Enshutsu（Config.luau の KataEnshutsuDef）と判定の形から、木槌の振りの弧・打った所の
-- 衝撃の輪・土煙の並び・飛ぶ釘・降る釘の位置を決める。描くのはクライアントの描き手（KataEgaku/Seori.luau）。判定には関わらない
-- （サーバーは読まない）。位置はどれも、足もとを原点に体の向きを前にした（前 mae・右 migi・高さ takasa）で返す。
--
-- - 振り下ろす型（木槌打ち・杭打ち・祓え打ち）: 頭上から前の地面へ縦に振る弧（furiOf）と、打った所の衝撃の輪（uchiOf）。
--   輪は判定の形の中（箱は打った所を中心に箱の内、輪は体を中心に判定の半径）。祓え打ちは衝撃が箱の先へ走る土煙（hashiruOf）
-- - 横薙ぎ（SeoriNagi）: 扇の内側を左から右へ薙ぐ弧（nagiOf。開きは扇の開きの内）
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

SeoriEnshutsu.UCHI = "SeoriUchi"
SeoriEnshutsu.NAGI = "SeoriNagi"
SeoriEnshutsu.KUIUCHI = "SeoriKuiuchi"
SeoriEnshutsu.HARAE = "SeoriHarae"
SeoriEnshutsu.KUGI = "SeoriKugi"
SeoriEnshutsu.RANBU = "SeoriRanbu"
SeoriEnshutsu.SHURUI = {
	SeoriEnshutsu.UCHI,
	SeoriEnshutsu.NAGI,
	SeoriEnshutsu.KUIUCHI,
	SeoriEnshutsu.HARAE,
	SeoriEnshutsu.KUGI,
	SeoriEnshutsu.RANBU,
}
-- 頭上から振り下ろす型
SeoriEnshutsu.FURU = {
	[SeoriEnshutsu.UCHI] = true,
	[SeoriEnshutsu.KUIUCHI] = true,
	[SeoriEnshutsu.HARAE] = true,
} :: { [string]: boolean }

-- 振りの弧の、始め（頭上）と終わり（前の下）の角度（前の水平から下へ。ラジアン）と、弧の半径（判定の届く長さに対する割合と上限）
SeoriEnshutsu.FURI_UE = math.rad(-90)
SeoriEnshutsu.FURI_SHITA = math.rad(55)
local FURI_WARIAI = 0.5
local FURI_JOGEN = 5
-- 振りの弧の下の端の、地面からの高さ
local FURI_UKI = 0.3
-- 箱の型の衝撃の輪の、箱の内に収まる半径に対する割合
local UCHI_WARIAI = 0.9
-- 祓え打ちの土煙の、前の位置（箱の前の長さに対する割合）
local HASHIRU = { 0.35, 0.6, 0.85 }
-- 横薙ぎの弧の半径（扇の半径に対する割合）・開き（扇の開きに対する割合）・高さ
local NAGI_HANKEI = 0.75
local NAGI_HIRAKI = 0.85
local NAGI_TAKASA = 4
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
-- 地面に広がる輪（dogu.hirogaruWa）の部品の数（KataEnshutsuController の WA_KAZU）
SeoriEnshutsu.WA_BUHIN = 24

local function shapeOf(kata: Config.KataDef): any
	local hit = kata.Hits[1]
	return if hit then hit.Shape :: any else nil
end

-- 判定の形の前へ届く長さ（箱は Range、輪と扇は Radius）。無ければ 0
local function todokuOf(shape: any): number
	if not shape then
		return 0
	end
	local nagasa = shape.Range or shape.Radius or shape.Length
	return if type(nagasa) == "number" then nagasa else 0
end

export type Furi = { hankei: number, takasa: number, ue: number, shita: number }

-- 振り下ろす弧。体の真ん中の上（高さ takasa）を中心に、体の前を通る縦の円の上を、角度 ue（頭上）から shita（前の下）まで。
-- 半径は判定の届く長さの FURI_WARIAI 倍（FURI_JOGEN まで）。下の端は地面の少し上
function SeoriEnshutsu.furiOf(kata: Config.KataDef): Furi?
	local todoku = todokuOf(shapeOf(kata))
	if todoku <= 0 then
		return nil
	end
	local hankei = math.min(todoku * FURI_WARIAI, FURI_JOGEN)
	return {
		hankei = hankei,
		takasa = hankei * math.sin(SeoriEnshutsu.FURI_SHITA) + FURI_UKI,
		ue = SeoriEnshutsu.FURI_UE,
		shita = SeoriEnshutsu.FURI_SHITA,
	}
end

-- 振りの弧の、角度 kakudo の点
function SeoriEnshutsu.furiTenOf(furi: Furi, kakudo: number): Ten
	return {
		mae = furi.hankei * math.cos(kakudo),
		migi = 0,
		takasa = furi.takasa - furi.hankei * math.sin(kakudo),
	}
end

export type Uchi = { chushin: Ten, hankei: number }

-- 打った所の衝撃の輪（地面）。箱の型は振りの弧の下の端を中心に箱の内に収まる半径、輪の型は体を中心に判定の半径
function SeoriEnshutsu.uchiOf(kata: Config.KataDef): Uchi?
	local shape = shapeOf(kata)
	local furi = SeoriEnshutsu.furiOf(kata)
	if not shape or not furi then
		return nil
	end
	if shape.Kind == "Ring" and type(shape.Radius) == "number" then
		return { chushin = { mae = 0, migi = 0, takasa = 0 }, hankei = shape.Radius }
	elseif shape.Kind == "Box" and type(shape.Range) == "number" and type(shape.Width) == "number" then
		local mae = furi.hankei * math.cos(furi.shita)
		local hankei = math.min(shape.Width / 2, mae, shape.Range - mae) * UCHI_WARIAI
		return { chushin = { mae = mae, migi = 0, takasa = 0 }, hankei = math.max(hankei, 0) }
	end
	return nil
end

-- 祓え打ちの、衝撃が箱の先へ走る土煙の位置（地面）。箱でない型は空
function SeoriEnshutsu.hashiruOf(kata: Config.KataDef): { Ten }
	local shape = shapeOf(kata)
	local result: { Ten } = {}
	if not shape or shape.Kind ~= "Box" or type(shape.Range) ~= "number" then
		return result
	end
	for _, wariai in HASHIRU do
		table.insert(result, { mae = shape.Range * wariai, migi = 0, takasa = 0 })
	end
	return result
end

-- 地割れ（#555）。打った所から走る割れ目（a が太い始め、b が細い先。haba0・haba1 は a・b の側の幅）。箱の型は前へ走り
-- （長い箱の祓え打ちは 5 本が箱いっぱいに、短い箱の木槌打ちは 3 本が短く）、輪の型（杭打ち）は足もとから周りへ 6 本
export type Hibi = { a: Ten, b: Ten, haba0: number, haba1: number }
local HIBI_NAGAI = 10
function SeoriEnshutsu.hibiOf(kata: Config.KataDef): { Hibi }
	local shape = shapeOf(kata)
	local uchi = SeoriEnshutsu.uchiOf(kata)
	local result: { Hibi } = {}
	if not shape or not uchi then
		return result
	end
	if shape.Kind == "Ring" then
		for index = 1, 6 do
			local kakudo = math.rad(60 * index + 20)
			local s, c = math.sin(kakudo), math.cos(kakudo)
			local saki = uchi.hankei * (if index % 2 == 0 then 0.9 else 0.72)
			table.insert(result, {
				a = { mae = c * 0.9, migi = s * 0.9, takasa = 0 },
				b = { mae = c * saki, migi = s * saki, takasa = 0 },
				haba0 = 3,
				haba1 = 1.6,
			})
		end
	elseif shape.Kind == "Box" and type(shape.Range) == "number" and type(shape.Width) == "number" then
		local mae = uchi.chushin.mae
		if shape.Range >= HIBI_NAGAI then
			for index = -2, 2 do
				table.insert(result, {
					a = { mae = mae, migi = index * 0.25, takasa = 0 },
					b = {
						mae = shape.Range * 0.98 - math.abs(index) * 0.7,
						migi = index * shape.Width * 0.2,
						takasa = 0,
					},
					haba0 = 4.4,
					haba1 = 2.4,
				})
			end
		else
			local nagasa = math.max(math.min(shape.Range - mae, 3.4), 1)
			for index = -1, 1 do
				local kakudo = math.rad(38 * index)
				table.insert(result, {
					a = { mae = mae, migi = 0, takasa = 0 },
					b = { mae = mae + math.cos(kakudo) * nagasa, migi = math.sin(kakudo) * nagasa, takasa = 0 },
					haba0 = 2.2,
					haba1 = 1.2,
				})
			end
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

-- 描き手が 1 つの型で作る部品（dogu.buhin）の数（型の始めから終わりまでの合計）。粒を散らす元は 1 つ、広がる輪は WA_BUHIN
-- （描き手 KataEgaku/Seori.luau を変えたら合わせる。Studio の実測は workspace.KataOmosa）。kazu は Enshutsu の Kazu（弧の節・
-- 釘の数）、atariKazu は判定の回数
function SeoriEnshutsu.buhinKazuOf(kind: string, kazu: number, atariKazu: number): number
	local n = math.max(math.floor(kazu), 3)
	if SeoriEnshutsu.FURU[kind] then
		-- 振りの弧・衝撃の輪・土煙の元（祓え打ちは走る土煙の元も）
		local hashiru = if kind == SeoriEnshutsu.HARAE then #HASHIRU else 0
		return n + SeoriEnshutsu.WA_BUHIN + 1 + hashiru
	elseif kind == SeoriEnshutsu.NAGI then
		-- 薙ぎの弧・土煙の元
		return n + 1
	elseif kind == SeoriEnshutsu.KUGI then
		-- 打つ火花の元 3 つ・飛ぶ釘
		return #SeoriEnshutsu.KUGI_UCHI + math.max(math.floor(kazu), 1)
	elseif kind == SeoriEnshutsu.RANBU then
		-- 大釘、土煙と火花の元、1 回おきの輪と締めの輪、締めの土煙の元
		local kugi = RANBU_KAZU[1] + RANBU_KAZU[2] * math.max(atariKazu - 2, 0) + RANBU_SHIME
		return kugi + SeoriEnshutsu.RANBU_KEMURI + SeoriEnshutsu.WA_BUHIN * (math.ceil((atariKazu - 1) / 2) + 1) + 1
	end
	return 0
end

return SeoriEnshutsu
