--!strict
-- 部隊の飛び道具（#402。伊賀4 の鉄砲隊。弓や投石にも使える形）。配置の部隊の省ける欄 tobidogu（Haichi.luau）に種類の ID を
-- 書いた部隊は、狙う → 一斉に撃つ → 込め直す、をくり返す。ここは周期・帯の並べ方・帯の中か・遮りの計算と、クライアントへ
-- 知らせる文字列の形だけを持つ。数値は Config.luau の Tobidogu 節、動かすのはサーバーの TobidoguService、帯を描くのは
-- クライアントの ShasenController。Roblox の API は使わない。
--
-- - 周期: 待つ（Machi）→ 狙う（Nerai。行の Nerai 秒 × 予兆の倍率。地面に射線の帯）→ 撃つ → 込め直す（Komenaoshi。行の
--   Komenaoshi 秒 × 込め直しの倍率）→ 待つ。狙える相手がいて帯の枠が取れた時だけ狙い始める。狙う間に撃てなくなったら
--   （率いる将を倒されて乱れた・雨）、撃たずにやめる（susumu）
-- - 弾の物体は飛ばさない。狙い始めに帯の位置と向きを決め、撃つ瞬間に帯の中にいる相手へ当てる（狙い始めにいた相手でも、
--   帯から出ていれば当たらない）
-- - 帯は隊の位置から、狙う相手（近い順。プレイヤー → 将 → 部隊）へ 1 本ずつ。相手が帯の数より少なければ、残りは 1 人目の
--   左右へ Hirogari 度ずつ開いて並べる（obiNarabe）
-- - 遮る物（竹束・土塁の目印の箱）は、帯の中心の線が最初に当たる所で帯を切る（hakoMade）。当たりは、隊の位置から相手への
--   線分が箱を横切れば当てない（hakoSaegiru）。結の花吹雪は、扇か輪の領域を線分が横切れば当てない（enSaegiru）
-- - 帯は全部の隊を合わせて ObiMax 本まで（wakuOf）。誰も見ていない隊は帯を出さず、枠も使わない（TobidoguService）。見せる隊が
--   同時に狙う時は、残りの枠を狙い始める隊とすぐ後に狙える隊で分けて配る（haibunOf。1 隊に最低 1 本、構えた人数まで。#504）
-- - 出ていない兵への損害は、帯 1 本ごとに HeisuSongai。見せない隊のデータの斉射は、1 回の合計を DataSongai までにする
--   （heisuSongai の nokori。帯の本数で強さが変わらない。#504）
-- - 雨の間は撃たない。屋根の下の印（配置の tobidogu の yane）がある隊だけは雨でも撃てる（uteru）
-- - 倍率（込め直しの秒・予兆の秒）とミニマップに射線を出すかは、策の側が状態として書き、ここは読むだけ（Bairitsu）
-- - 狙撃（#405。伊賀4 の最後の祈りの、孫市の狙撃。行は段の表 Dankai.luau の欄 sogeki、種類は Tobidogu 節の Sogeki）: 行の段の
--   番の間、撃つ将が狙う将へ 1 発ずつ撃つ（sogekiByoOf）。帯は、狙う将から撃つ将の向きへ Nagasa 戻った所から、狙う将まで
--   （sogekiSenOf。撃つ将が遠くても、帯は狙う将の手前だけ）。撃つ瞬間に帯の中にいるプレイヤーのうち、帯の元にいちばん
--   近い 1 人が受ける（kabauOf。射線に割って入る）。誰もいなければ、狙う将が体力の上限の MatoWariai を失う
-- - 同じ将の狙撃の帯は同時に 1 本まで（#409）。段の表の行が狙っている間と、狙撃の型の狙う秒の内に行が狙い始める時は、
--   その将は狙撃の型を選ばない（sogekiKakaruKa）。段・人物では分けない

local Config = require("./Config")

export type Params = Config.TobidoguSection
export type Shurui = Config.TobidoguShurui
export type SogekiShurui = Config.TobidoguSogeki

export type Ten = { x: number, z: number }
export type Ichi = { x: number, y: number, z: number }

-- 射線の帯。(x1, z1) から (x2, z2) へ延びる幅 haba の長方形
export type Sen = { x1: number, z1: number, x2: number, z2: number, haba: number }

-- クライアントへ知らせる射線の帯。y1・y2 は両端の地面の高さ、utsuAt は撃つ時刻（workspace:GetServerTimeNow の秒）。
-- juko は銃の帯か（#476。種類の行の Juko。省くと銃でない。画面は出どころに銃口のきらめき・火と弾の筋を出す）。moto は
-- 出どころの位置（銃口。種類の行の JukoIchi のある狙撃の型だけ）。省くと帯の始め (x1, z1) の地面の上
export type Obi = {
	x1: number,
	y1: number,
	z1: number,
	x2: number,
	y2: number,
	z2: number,
	haba: number,
	utsuAt: number,
	juko: boolean?,
	moto: Ichi?,
}

-- 遮る物の箱（竹束・土塁の目印）。中心 (x, z)、幅の向き（長さ 1）(ux, uz)、幅の半分 hx、奥行きの半分 hz
export type Hako = { x: number, z: number, ux: number, uz: number, hx: number, hz: number }

-- 遮る領域（結の花吹雪）。中心 (x, z) から半径 hankei。hirogari（度。中心の向き (mukiX, mukiZ) からの片側の開き）を
-- 書くと扇、省くと全周
export type En = {
	x: number,
	z: number,
	hankei: number,
	mukiX: number?,
	mukiZ: number?,
	hirogari: number?,
}

-- 策の側が書く状態。komenaoshi は込め直しの秒の倍率、nerai は予兆（狙う秒）の倍率、minimap は射線をミニマップに出すか
export type Bairitsu = { komenaoshi: number, nerai: number, minimap: boolean }

export type Jotai = "Machi" | "Nerai" | "Komenaoshi"
-- 隊の周期。made は今の状態が終わる時刻（Machi では使わない）
export type Tai = { jotai: Jotai, made: number }
-- 周期を進めた結果。Nerau は狙い始めた、Utsu は撃った、Yameru は狙うのをやめた
export type Susumi = "Nerau" | "Utsu" | "Yameru"

-- 狙う相手の候補。jun は先に狙う順（小さいほど先。プレイヤー 1・将 2・部隊 3）
export type Koho = { x: number, z: number, jun: number }

-- 2 点の間を見通せるか（道の障壁の壁と落石の岩。Kata.luau の Mitooshi と同じ形）
export type Mitooshi = (ax: number, az: number, bx: number, bz: number) -> boolean

local Tobidogu = {}

-- サーバーがクライアントへ知らせる置き場所（ReplicatedStorage の下の Folder の名前）と、その Attribute の名前。
-- SHASEN は今出している射線の帯（obiTextOf の文字列。全部の隊を合わせて ObiMax 本まで）、MINIMAP は射線をミニマップに
-- 出すか（真偽値。策の側が書く状態）
Tobidogu.FOLDER = "Tobidogu"
Tobidogu.SHASEN_ATTRIBUTE = "Shasen"
Tobidogu.MINIMAP_ATTRIBUTE = "Minimap"
-- 段の表の狙撃（#405）の行が狙い始めた時の知らせ（#478。行の欄 shirase の文のキー）。サーバーが 1 回の狙いにつき 1 回、
-- 連番と狙う将の軍と文のキーを sogekiShiraseTextOf の形で書く。画面は自分の軍の将が狙われた時だけ足元の帯の札に出す
Tobidogu.SOGEKI_SHIRASE_ATTRIBUTE = "SogekiShirase"

-- 狙撃の知らせの Attribute の値（kaisu は連番。値が前と同じだと画面が気づかないので、出撃をまたいでも戻さない）
function Tobidogu.sogekiShiraseTextOf(kaisu: number, gun: string, key: string): string
	return `{kaisu}:{gun}:{key}`
end

-- 狙撃の知らせの Attribute の値から、狙う将の軍と文のキーを読む。形が違えば nil
function Tobidogu.sogekiShiraseOf(text: unknown): { gun: string, key: string }?
	if type(text) ~= "string" then
		return nil
	end
	local gun, key = string.match(text, "^%d+:([^:]+):(.+)$")
	if not gun or not key then
		return nil
	end
	return { gun = gun, key = key }
end

local EPSILON = 1e-6

local function paramsOf(params: Params?): Params
	return params or Config.Tobidogu
end

-- 種類の ID の行。無ければ nil
function Tobidogu.shuruiOf(id: string, params: Params?): Shurui?
	return paramsOf(params).Shurui[id]
end

-- 倍率の初めの値（どれも掛けない。ミニマップには出さない）
function Tobidogu.newBairitsu(): Bairitsu
	return { komenaoshi = 1, nerai = 1, minimap = false }
end

-- 狙う秒と込め直しの秒（行の秒 × 倍率。倍率が負なら 0 として扱う）
function Tobidogu.neraiByoOf(shurui: Shurui, bairitsu: Bairitsu): number
	return shurui.Nerai * math.max(bairitsu.nerai, 0)
end

function Tobidogu.komenaoshiByoOf(shurui: Shurui, bairitsu: Bairitsu): number
	return shurui.Komenaoshi * math.max(bairitsu.komenaoshi, 0)
end

-- 天気で撃てるか。ame は雨か、yane は屋根の下の印がある隊か。雨でなければ撃て、雨でも屋根の下なら撃てる
function Tobidogu.uteru(ame: boolean, yane: boolean): boolean
	return not ame or yane
end

-- 段の効果 TobidoguKarauchi（#405。斉射の音と煙だけを出す。Dankai.luau）の、戦場の部隊 1 つ。gundan は属する軍団の ID
-- （軍団の帳簿に無い部隊は nil）、setsu は飛び道具の欄があるか（配置の欄か、窓口の SetTobidogu）、yane は屋根の下の印
export type KarauchiKoho = { id: string, heisu: number, gundan: string?, setsu: boolean, yane: boolean }

-- 段の効果 TobidoguKarauchi で、斉射の音と煙だけを出す隊の ID（戦場の並び butai の順。同じ部隊は 1 回）。shitei は効果に
-- 書いた部隊 ID（配置の部隊の ID）、ame は雨か。出すのは、書いた ID の部隊か、その ID の軍団の部隊（再編・増援で作り直した
-- 部隊。配置の飛び道具の欄を軍団で引くのと同じ決まり。Haichi.tobidoguOf）のうち、兵が残り、飛び道具の欄があり、天気で
-- 撃てる隊（uteru）。飛び道具の欄のある部隊が無いステージ・書いた部隊が戦場にいない時は空（何も起きない）
function Tobidogu.karauchiOf(shitei: { string }, butai: { KarauchiKoho }, ame: boolean): { string }
	local result: { string } = {}
	for _, koho in butai do
		local ataru = table.find(shitei, koho.id) ~= nil
			or (koho.gundan ~= nil and table.find(shitei, koho.gundan) ~= nil)
		if
			ataru
			and koho.heisu > 0
			and koho.setsu
			and Tobidogu.uteru(ame, koho.yane)
			and not table.find(result, koho.id)
		then
			table.insert(result, koho.id)
		end
	end
	return result
end

-- 雨が降り出した時に一言を言う隊の候補（#404）。jonin は隊を率いる将（いなければ nil）、serifu は種類の行の AmeSerifu、
-- yane は屋根の下の印、heisu は兵数、hanaseru は将が戦場にいて倒れていないか、chikai は出撃メンバーが近くにいるか
export type AmeKoho = {
	jonin: string?,
	serifu: string?,
	yane: boolean,
	heisu: number,
	hanaseru: boolean,
	chikai: boolean,
}

-- 雨が降り出して撃てなくなった時に一言を言う将と台詞の ID（#404）。雨で撃てなくなる隊（屋根の下でなく、兵が残っている）の
-- うち、話せる将がいて、種類の行に台詞がある隊から 1 つ選ぶ。出撃メンバーが近くにいる隊を先に、同じなら並びの先。
-- 無ければ nil（何も言わない）
function Tobidogu.ameWashaOf(koho: { AmeKoho }): (string?, string?)
	local erabi: AmeKoho? = nil
	for _, item in koho do
		if item.jonin and item.serifu and item.hanaseru and item.heisu > 0 and not Tobidogu.uteru(true, item.yane) then
			if not erabi or (item.chikai and not erabi.chikai) then
				erabi = item
			end
		end
	end
	if not erabi then
		return nil, nil
	end
	return erabi.jonin, erabi.serifu
end

function Tobidogu.newTai(): Tai
	return { jotai = "Machi", made = 0 }
end

-- 隊の周期を時刻 now まで進める（tai を書き換える）。yurusu は今撃ってよいか（乱れていない・天気で撃てる）、nerauKa は
-- 狙える相手がいて帯の枠が取れたか（待っている時だけ見る）。狙い始めたら Nerau、撃つ時刻になったら Utsu、狙う間に撃てなく
-- なったら Yameru を返す。何も起きなければ nil
function Tobidogu.susumu(
	tai: Tai,
	now: number,
	yurusu: boolean,
	nerauKa: boolean,
	neraiByo: number,
	komenaoshiByo: number
): Susumi?
	if tai.jotai == "Nerai" then
		if not yurusu then
			tai.jotai = "Machi"
			tai.made = 0
			return "Yameru"
		end
		if now >= tai.made then
			tai.jotai = "Komenaoshi"
			tai.made = now + komenaoshiByo
			return "Utsu"
		end
		return nil
	end
	if tai.jotai == "Komenaoshi" then
		if now < tai.made then
			return nil
		end
		tai.jotai = "Machi"
		tai.made = 0
	end
	if yurusu and nerauKa then
		tai.jotai = "Nerai"
		tai.made = now + neraiByo
		return "Nerau"
	end
	return nil
end

-- 今出している帯が dashiteiru 本の時に、あと何本出せるか
function Tobidogu.wakuOf(dashiteiru: number, params: Params?): number
	return math.max(paramsOf(params).ObiMax - dashiteiru, 0)
end

-- 残りの枠 waku 本を、狙う隊の欲しい本数 kibo（構えた人数まで）の並びへ配る（#504）。前から 1 本ずつ順に配るので、枠が
-- 隊の数より多ければどの隊も 1 本以上もらい、欲しい本数を超えず、合計は waku を超えない。余りは前の隊から
function Tobidogu.haibunOf(waku: number, kibo: { number }): { number }
	local result: { number } = {}
	for index = 1, #kibo do
		result[index] = 0
	end
	local nokori = math.max(math.floor(waku), 0)
	local fueta = true
	while nokori > 0 and fueta do
		fueta = false
		for index, hoshii in kibo do
			if nokori <= 0 then
				break
			end
			if result[index] < math.floor(hoshii) then
				result[index] += 1
				nokori -= 1
				fueta = true
			end
		end
	end
	return result
end

-- 隊の位置 (ox, oz) から距離 shatei の内の候補を、先に狙う順（jun の小さい順、同じなら近い順）に hon 個まで選ぶ
function Tobidogu.matoErabu(ox: number, oz: number, koho: { Koho }, shatei: number, hon: number): { Ten }
	local narabi: { { x: number, z: number, jun: number, kyori: number } } = {}
	for _, item in koho do
		local kyori = math.sqrt((item.x - ox) ^ 2 + (item.z - oz) ^ 2)
		if kyori <= shatei then
			table.insert(narabi, { x = item.x, z = item.z, jun = item.jun, kyori = kyori })
		end
	end
	table.sort(narabi, function(a, b): boolean
		if a.jun ~= b.jun then
			return a.jun < b.jun
		end
		if a.kyori ~= b.kyori then
			return a.kyori < b.kyori
		end
		if a.x ~= b.x then
			return a.x < b.x
		end
		return a.z < b.z
	end)
	local result: { Ten } = {}
	for index = 1, math.min(#narabi, math.max(hon, 0)) do
		result[index] = { x = narabi[index].x, z = narabi[index].z }
	end
	return result
end

-- 向き (dx, dz) を度 do だけ回した向き
local function mawasu(dx: number, dz: number, kakudo: number): (number, number)
	local rad = math.rad(kakudo)
	local c, s = math.cos(rad), math.sin(rad)
	return dx * c - dz * s, dx * s + dz * c
end

-- 隊の位置 (ox, oz) から、狙う相手 mato（先に狙う順）へ帯を hon 本まで並べる（行の Hon が上限）。相手 1 人に 1 本。相手が
-- 帯の数より少なければ、残りは 1 人目への向きの左右へ Hirogari 度ずつ開いて並べる（右・左・右の 2 倍…）。相手がいなければ空
function Tobidogu.obiNarabe(ox: number, oz: number, mato: { Ten }, shurui: Shurui, hon: number): { Sen }
	local kazu = math.min(math.floor(hon), shurui.Hon)
	local result: { Sen } = {}
	if kazu <= 0 or #mato == 0 then
		return result
	end
	local function mukiOf(ten: Ten): (number, number)
		local dx, dz = ten.x - ox, ten.z - oz
		local nagasa = math.sqrt(dx * dx + dz * dz)
		if nagasa < EPSILON then
			-- 隊の位置に重なった相手は、北（z の -）へ向けて撃つ
			return 0, -1
		end
		return dx / nagasa, dz / nagasa
	end
	local function tasu(dx: number, dz: number)
		table.insert(result, {
			x1 = ox,
			z1 = oz,
			x2 = ox + dx * shurui.Nagasa,
			z2 = oz + dz * shurui.Nagasa,
			haba = shurui.Haba,
		})
	end
	for index = 1, math.min(#mato, kazu) do
		tasu(mukiOf(mato[index]))
	end
	local hx, hz = mukiOf(mato[1])
	local nokori = kazu - #result
	for index = 1, nokori do
		local dan = math.ceil(index / 2)
		local muki = if index % 2 == 1 then 1 else -1
		tasu(mawasu(hx, hz, shurui.Hirogari * dan * muki))
	end
	return result
end

-- 帯 sen（obiNarabe の並び。k 本目は相手 mato[k] へ、相手の足りない分は開いた向き）の元を、撃ち手の点 moto へ移す（#503。
-- 何もない所から撃たない）。帯は撃ち手の数まで（1 人に 1 本）。k 本目は、まだ使っていない撃ち手のうち、相手のいる帯は相手に、
-- 開いた帯は元の帯の元にいちばん近い撃ち手から出し、相手のいる帯は撃ち手から相手へ、開いた帯は元と同じ向きへ、長さ nagasa で
-- 引き直す。撃ち手がいなければ空
-- 2 つ目の返り値は、帯と同じ並びの、元に使った点の番号（moto の添字。撃ち手の体を引く）
function Tobidogu.obiNoMoto(sen: { Sen }, mato: { Ten }, moto: { Ten }, nagasa: number): ({ Sen }, { number })
	local result: { Sen } = {}
	local bango: { number } = {}
	local tsukatta: { [number]: boolean } = {}
	for index, item in sen do
		if #result >= #moto then
			break
		end
		local aite = mato[index]
		local kx, kz = if aite then aite.x else item.x1, if aite then aite.z else item.z1
		local erabi: number? = nil
		local erabiKyori = math.huge
		for ban, ten in moto do
			local kyori = (ten.x - kx) ^ 2 + (ten.z - kz) ^ 2
			if not tsukatta[ban] and kyori < erabiKyori then
				erabi, erabiKyori = ban, kyori
			end
		end
		if not erabi then
			break
		end
		tsukatta[erabi] = true
		table.insert(bango, erabi)
		local ox, oz = moto[erabi].x, moto[erabi].z
		local dx, dz = item.x2 - item.x1, item.z2 - item.z1
		if aite then
			dx, dz = aite.x - ox, aite.z - oz
		end
		local nagasaIma = math.sqrt(dx * dx + dz * dz)
		if nagasaIma < EPSILON then
			dx, dz, nagasaIma =
				item.x2 - item.x1, item.z2 - item.z1, math.sqrt((item.x2 - item.x1) ^ 2 + (item.z2 - item.z1) ^ 2)
		end
		if nagasaIma < EPSILON then
			dx, dz, nagasaIma = 0, -1, 1
		end
		table.insert(result, {
			x1 = ox,
			z1 = oz,
			x2 = ox + dx / nagasaIma * nagasa,
			z2 = oz + dz / nagasaIma * nagasa,
			haba = item.haba,
		})
	end
	return result, bango
end

-- 帯 sen の中に、位置 (px, pz) の半径 hankei の相手がいるか。帯の長さの向きは両端まで、幅の向きは半径の分だけ広げて測る
function Tobidogu.obiNoNaka(sen: Sen, px: number, pz: number, hankei: number): boolean
	local dx, dz = sen.x2 - sen.x1, sen.z2 - sen.z1
	local nagasa = math.sqrt(dx * dx + dz * dz)
	if nagasa < EPSILON then
		return false
	end
	dx, dz = dx / nagasa, dz / nagasa
	local rx, rz = px - sen.x1, pz - sen.z1
	local mae = rx * dx + rz * dz
	if mae < 0 or mae > nagasa then
		return false
	end
	local yoko = math.abs(rx * dz - rz * dx)
	return yoko <= sen.haba / 2 + hankei
end

-- 位置 (ox, oz) から向き (dx, dz)（長さ 1）へ nagasa 進む線が、箱 hako に最初に入るまでの距離。入らなければ nil
local function hakoHairu(hako: Hako, ox: number, oz: number, dx: number, dz: number, nagasa: number): number?
	-- 箱の向きに合わせた座標（u は幅の向き、v は奥行きの向き）
	local rx, rz = ox - hako.x, oz - hako.z
	local pu = rx * hako.ux + rz * hako.uz
	local pv = -rx * hako.uz + rz * hako.ux
	local du = dx * hako.ux + dz * hako.uz
	local dv = -dx * hako.uz + dz * hako.ux
	local hairu, deru = 0, nagasa
	for _, jiku in { { pu, du, hako.hx }, { pv, dv, hako.hz } } do
		local p, d, h = jiku[1], jiku[2], jiku[3]
		if math.abs(d) < EPSILON then
			if math.abs(p) > h then
				return nil
			end
		else
			local a, b = (-h - p) / d, (h - p) / d
			if a > b then
				a, b = b, a
			end
			hairu = math.max(hairu, a)
			deru = math.min(deru, b)
			if hairu > deru then
				return nil
			end
		end
	end
	return hairu
end

-- 位置 (ox, oz) から向き (dx, dz)（長さ 1）へ延びる長さ nagasa の線が、遮る物の箱に最初に当たるまでの距離。
-- どれにも当たらなければ nagasa（帯をこの長さで切る）
function Tobidogu.hakoMade(hako: { Hako }, ox: number, oz: number, dx: number, dz: number, nagasa: number): number
	local made = nagasa
	for _, item in hako do
		local hairu = hakoHairu(item, ox, oz, dx, dz, made)
		if hairu then
			made = math.min(made, hairu)
		end
	end
	return made
end

-- 位置 (ox, oz) から向き (dx, dz)（長さ 1）へ延びる長さ nagasa の線が、見通せなくなる（壁か岩に当たる）手前までの距離。
-- kizami（スタッド。省くと 2）ごとに先を見て、見通せなくなった 1 つ手前の距離を返す。端まで見通せれば nagasa
function Tobidogu.mitooshiMade(
	mitooshi: Mitooshi?,
	ox: number,
	oz: number,
	dx: number,
	dz: number,
	nagasa: number,
	kizami: number?
): number
	if not mitooshi or nagasa <= 0 then
		return math.max(nagasa, 0)
	end
	local haba = math.max(kizami or 2, 0.1)
	local mae = 0
	local saki = math.min(haba, nagasa)
	while true do
		if not mitooshi(ox, oz, ox + dx * saki, oz + dz * saki) then
			return mae
		end
		if saki >= nagasa then
			return nagasa
		end
		mae = saki
		saki = math.min(saki + haba, nagasa)
	end
end

-- 2 点 (ax, az)・(bx, bz) の間の線分が、遮る物の箱のどれかを横切るか（どちらかの点が箱の中でも true）
function Tobidogu.hakoSaegiru(hako: { Hako }, ax: number, az: number, bx: number, bz: number): boolean
	local dx, dz = bx - ax, bz - az
	local nagasa = math.sqrt(dx * dx + dz * dz)
	if nagasa < EPSILON then
		for _, item in hako do
			if hakoHairu(item, ax, az, 1, 0, 0) then
				return true
			end
		end
		return false
	end
	dx, dz = dx / nagasa, dz / nagasa
	for _, item in hako do
		if hakoHairu(item, ax, az, dx, dz, nagasa) then
			return true
		end
	end
	return false
end

-- 位置 (px, pz) が領域 en の中か（半径の内で、扇なら開きの内）
local function enNoNaka(en: En, px: number, pz: number): boolean
	local rx, rz = px - en.x, pz - en.z
	local kyori = math.sqrt(rx * rx + rz * rz)
	if kyori > en.hankei + EPSILON then
		return false
	end
	local hirogari, mx, mz = en.hirogari, en.mukiX, en.mukiZ
	if not hirogari or not mx or not mz or hirogari >= 180 or kyori < EPSILON then
		return true
	end
	local nagasa = math.sqrt(mx * mx + mz * mz)
	if nagasa < EPSILON then
		return true
	end
	local cos = (rx * mx + rz * mz) / (kyori * nagasa)
	return cos >= math.cos(math.rad(hirogari)) - EPSILON
end

-- 2 点 (ax, az)・(bx, bz) の間の線分が、領域 en（結の花吹雪の扇か輪）を横切るか。線分のうち円の内にある部分を kizami
-- （スタッド。省くと 1）ごとに見て、どこかが領域の中なら true
function Tobidogu.enSaegiru(en: En, ax: number, az: number, bx: number, bz: number, kizami: number?): boolean
	local dx, dz = bx - ax, bz - az
	local nagasa = math.sqrt(dx * dx + dz * dz)
	if nagasa < EPSILON then
		return enNoNaka(en, ax, az)
	end
	dx, dz = dx / nagasa, dz / nagasa
	-- 円の中心にいちばん近い点までの距離と、そこから円の縁までの半分の弦
	local chikai = (en.x - ax) * dx + (en.z - az) * dz
	local yoko = math.abs((en.x - ax) * dz - (en.z - az) * dx)
	if yoko > en.hankei then
		return false
	end
	local gen = math.sqrt(en.hankei * en.hankei - yoko * yoko)
	local hajime, owari = math.max(chikai - gen, 0), math.min(chikai + gen, nagasa)
	if hajime > owari then
		return false
	end
	local haba = math.max(kizami or 1, 0.1)
	local kazu = math.max(math.ceil((owari - hajime) / haba), 1)
	for index = 0, kazu do
		local t = hajime + (owari - hajime) * index / kazu
		if enNoNaka(en, ax + dx * t, az + dz * t) then
			return true
		end
	end
	return false
end

-- 帯 1 本が、相手の部隊の個体として出ていない兵 deteinai に与える損害（兵数）。nokori はこの斉射でまだ与えられる損害
-- （見せない隊のデータの斉射は DataSongai から当てた分を引いていく。見せる隊は math.huge。#504）
function Tobidogu.heisuSongai(shurui: Shurui, deteinai: number, nokori: number): number
	if deteinai <= 0 or nokori <= 0 then
		return 0
	end
	return math.min(shurui.HeisuSongai, math.floor(deteinai), math.floor(nokori))
end

-- 狙撃の種類の ID の行（#405）。無ければ nil
function Tobidogu.sogekiShuruiOf(id: string, params: Params?): SogekiShurui?
	local hyo = paramsOf(params).Sogeki
	return if hyo then hyo[id] else nil
end

-- 狙撃の n 発目（1 から）を、段の番が来てから何秒で狙い始め、何秒で撃つか
function Tobidogu.sogekiByoOf(shurui: SogekiShurui, n: number): (number, number)
	local nerau = shurui.Hajime + (n - 1) * shurui.Kankaku
	return nerau, nerau + shurui.Nerai
end

-- 段の表の狙撃の行（種類 shurui）が、番が来てから keika 秒の時に、sunda 発を狙い始めた後の次の発を今から狙い始めるか（#405）
function Tobidogu.sogekiHajimeruKa(shurui: SogekiShurui, keika: number, sunda: number): boolean
	return sunda < shurui.Kaisu and keika >= (Tobidogu.sogekiByoOf(shurui, sunda + 1))
end

-- 同じ将の狙撃の帯は同時に 1 本まで（#409 の PM判断 2026-12-10 08:45）。撃つ将の段の表の狙撃の行（種類 shurui）が、番が来て
-- から keika 秒の時（番の外は nil）に、sunda 発を狙い始めていて、今狙っているか neratteiru。今から byo 秒の間（狙撃の型の
-- 狙う間）に行の狙う間が掛かるなら true（その将はいま狙撃の型を選ばない）。今の発を狙っている間と、byo 秒の内に次の発を
-- 狙い始める時が掛かる
function Tobidogu.sogekiKakaruKa(
	shurui: SogekiShurui,
	keika: number?,
	sunda: number,
	neratteiru: boolean,
	byo: number
): boolean
	if neratteiru then
		return true
	end
	if keika == nil then
		return false
	end
	for n = sunda + 1, shurui.Kaisu do
		local nerau, utsu = Tobidogu.sogekiByoOf(shurui, n)
		-- 狙い始める時を過ぎてまだ狙っていない発（この周期に狙い始める）も掛かる
		if (nerau < keika + byo or nerau <= keika) and utsu > keika then
			return true
		end
	end
	return false
end

-- 狙撃の帯。狙う将 (mx, mz) から、撃つ将 (kx, kz) の向きへ Nagasa（2 人がそれより近ければその距離）戻った所から、狙う将まで。
-- 2 人が同じ所にいれば nil
function Tobidogu.sogekiSenOf(shurui: SogekiShurui, kx: number, kz: number, mx: number, mz: number): Sen?
	local dx, dz = kx - mx, kz - mz
	local kyori = math.sqrt(dx * dx + dz * dz)
	if kyori < EPSILON then
		return nil
	end
	local nagasa = math.min(shurui.Nagasa, kyori)
	return {
		x1 = mx + dx / kyori * nagasa,
		z1 = mz + dz / kyori * nagasa,
		x2 = mx,
		z2 = mz,
		haba = shurui.Haba,
	}
end

-- 狙う姿の銃口の位置（#476）。体の真ん中 karada から、体の水平の向き (mukiX, mukiZ) の前・右・上へ、種類の行の JukoIchi だけ
-- ずらす。行に JukoIchi が無いか、向きの長さが無ければ nil（帯の始めから出す）
function Tobidogu.jukoIchiOf(shurui: SogekiShurui, karada: Ichi, mukiX: number, mukiZ: number): Ichi?
	local ichi = shurui.JukoIchi
	local nagasa = math.sqrt(mukiX * mukiX + mukiZ * mukiZ)
	if not ichi or nagasa < EPSILON then
		return nil
	end
	local fx, fz = mukiX / nagasa, mukiZ / nagasa
	return {
		x = karada.x + fx * ichi.Mae - fz * ichi.Migi,
		y = karada.y + ichi.Ue,
		z = karada.z + fz * ichi.Mae + fx * ichi.Migi,
	}
end

-- 射線に割って入った人（#405）。帯 sen の中にいる人 hito（半径 hankei）のうち、帯の元にいちばん近い人（弾が最初に当たる人）の
-- 番号。帯の中に誰もいなければ nil。帯の先（狙う将）より奥にいる人と、帯の横に外れた人は数えない
function Tobidogu.kabauOf(sen: Sen, hito: { Ten }, hankei: number): number?
	local dx, dz = sen.x2 - sen.x1, sen.z2 - sen.z1
	local erabi: number? = nil
	local erabiMae = math.huge
	for index, ten in hito do
		if Tobidogu.obiNoNaka(sen, ten.x, ten.z, hankei) then
			local mae = (ten.x - sen.x1) * dx + (ten.z - sen.z1) * dz
			if mae < erabiMae then
				erabi, erabiMae = index, mae
			end
		end
	end
	return erabi
end

-- 誰も割って入らなかった狙撃が、位置 (px, pz) の狙う将（半径 hankei）に当たるか（#405）。帯の先（帯を引いた時に将がいた所）
-- から帯の幅の半分 + 半径の内にいれば当たる（帯の先の少し奥へ動いていても当たる）。帯の中へ寄っていても当たる。それより
-- 遠くへ動いていれば外れる（サーバーは狙う間、帯を将の今の位置へ合わせ直すので、ふつうは外れない）
function Tobidogu.sogekiAtaruKa(sen: Sen, px: number, pz: number, hankei: number): boolean
	local dx, dz = px - sen.x2, pz - sen.z2
	local todoku = sen.haba / 2 + hankei
	return dx * dx + dz * dz <= todoku * todoku or Tobidogu.obiNoNaka(sen, px, pz, hankei)
end

-- 誰も割って入らなかった狙撃で、狙われた将が失う体力（体力の上限 maxHealth に対する割合）
function Tobidogu.sogekiDamageOf(shurui: SogekiShurui, maxHealth: number): number
	return math.max(maxHealth, 0) * math.max(shurui.MatoWariai, 0)
end

-- クライアントへ知らせる文字列。ban は書き換えるたびに増やす番号（同じ中身でも値を変える）。帯は ObiMax 本まで。
-- 1 本は 8 つの値で、銃の帯（juko）だけ 9 つ目に 1 を足し、出どころ（moto）があればその x・y・z を続けて足す（#476。銃でない
-- 帯は前と同じ文字列）
function Tobidogu.obiTextOf(ban: number, obi: { Obi }, params: Params?): string
	local kumi: { string } = {}
	for index = 1, math.min(#obi, paramsOf(params).ObiMax) do
		local item = obi[index]
		local moto = item.moto
		local juko = if item.juko then ",1" else ""
		if item.juko and moto then
			juko ..= string.format(",%.1f,%.1f,%.1f", moto.x, moto.y, moto.z)
		end
		kumi[index] = string.format(
			"%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.2f",
			item.x1,
			item.y1,
			item.z1,
			item.x2,
			item.y2,
			item.z2,
			item.haba,
			item.utsuAt
		) .. juko
	end
	return string.format("%d|%s", ban, table.concat(kumi, ";"))
end

-- obiTextOf の文字列から帯を読む（8 つ・9 つ・12 の値の組。9 つ目が 1 なら銃の帯、後ろの 3 つは出どころ）。読めない組は
-- 飛ばし、ObiMax 本で止める。文字列でなければ空
function Tobidogu.obiOf(text: unknown, params: Params?): { Obi }
	local result: { Obi } = {}
	if type(text) ~= "string" then
		return result
	end
	local nakami = string.match(text, "^%d+|(.*)$")
	if not nakami then
		return result
	end
	local max = paramsOf(params).ObiMax
	for kumi in string.gmatch(nakami, "[^;]+") do
		if #result >= max then
			break
		end
		local atai: { number } = {}
		for moji in string.gmatch(kumi, "[^,]+") do
			local n = tonumber(moji)
			if n == nil or n ~= n then
				atai = {}
				break
			end
			table.insert(atai, n)
		end
		if #atai == 8 or #atai == 9 or #atai == 12 then
			table.insert(result, {
				x1 = atai[1],
				y1 = atai[2],
				z1 = atai[3],
				x2 = atai[4],
				y2 = atai[5],
				z2 = atai[6],
				haba = atai[7],
				utsuAt = atai[8],
				juko = if atai[9] == 1 then true else nil,
				moto = if #atai == 12 then { x = atai[10], y = atai[11], z = atai[12] } else nil,
			})
		end
	end
	return result
end

return Tobidogu
