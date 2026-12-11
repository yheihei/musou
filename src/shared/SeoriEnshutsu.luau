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
-- - 乱舞（SeoriRanbu）: 当たりごとに判定の輪の内の点へ上から釘が打ち込まれ（ameOf）、締めは体を中心に判定の半径まで衝撃の輪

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
local NAGI_TAKASA = 3.2
-- 呪いの釘を打つ所（胸の前）と、打つ時刻（予備動作に対する割合）、飛んだ釘の届く所（判定の半径に対する割合）と高さ
SeoriEnshutsu.MUNE = { mae = 1, migi = 0, takasa = 3.6 } :: Ten
SeoriEnshutsu.KUGI_UCHI = { 0.3, 0.6, 0.9 }
local KUGI_SOTO = 0.85
local KUGI_TAKASA = 0.6
-- 降る釘の 1 回の数、落ち始める高さ（足もとから）、落ちる点の外の割合（判定の半径に対する）
SeoriEnshutsu.AME_KAZU = 3
SeoriEnshutsu.AME_TAKASA = 10
local AME_SOTO = 0.85
-- 当たりごとにずらす角度（黄金角）
local OUGON = math.rad(137.5)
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

-- 乱舞の ban 回目の当たりで釘の打ち込まれる点（地面。判定の輪の半径の AME_SOTO 倍の内に、AME_KAZU 個を黄金角で散らす）。
-- 輪でない型は空
function SeoriEnshutsu.ameOf(kata: Config.KataDef, ban: number): { Ten }
	local shape = shapeOf(kata)
	local result: { Ten } = {}
	if not shape or type(shape.Radius) ~= "number" then
		return result
	end
	local hankei = shape.Radius * AME_SOTO
	local kazu = SeoriEnshutsu.AME_KAZU
	for index = 1, kazu do
		local ichi = (ban - 1) * kazu + index
		local r = hankei * math.sqrt(((ichi * 0.618) % 1) * 0.85 + 0.15)
		local kakudo = ichi * OUGON
		table.insert(result, { mae = r * math.cos(kakudo), migi = r * math.sin(kakudo), takasa = 0 })
	end
	return result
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
		-- 締めの前の当たりごとの降る釘、締めの輪と土煙の元
		return SeoriEnshutsu.AME_KAZU * math.max(atariKazu - 1, 0) + SeoriEnshutsu.WA_BUHIN + 1
	end
	return 0
end

return SeoriEnshutsu
