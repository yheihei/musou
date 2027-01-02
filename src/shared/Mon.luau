--!strict
-- 門（#159 の PM判断 2026-11-20。伊賀2 の新しい配置）の計算。区画を仕切る壁（ふつうは東西に端から端まで）と、口を塞ぐ扉の位置と大きさ、
-- 人が門のどちらの側にいるか、門の外に残った人を移す先を求める。位置は Haichi.luau の mon、数値は Config.luau の Mon 節、
-- 壁と扉を置いて開け閉めするのは MonService。
--
-- - 座標は区画の中心からのスタッド（X は東、Z は南が +）。Haichi.luau の mon・kyoten と同じ
-- - 門のある壁は、z の位置で区画を東西に端から端まで（kukakuSizeX）仕切り、x を中心に幅 haba の口を開ける
-- - 同じ z に門を並べると、1 枚の壁に口が並ぶ（#159 の伊賀3。搦手門・大手門・水門）。門ごとの壁は、隣の門との間を 2 つの口の
--   真ん中で分けて持つ（hashiOf）。合わせると区画を端から端まで仕切る 1 枚で、口ごとに扉が付く。門が 1 つの線は今までどおり
-- - 門の側は、壁を挟んで kyotenA の拠点がある側（A）と kyotenB の拠点がある側（B）。向き（mukiOf）は、門の線から見た
--   kyotenA の側の Z の向き（+1 は南、-1 は北）
-- - 門の線から B の側へ、扉の厚みの半分と余裕（GawaYoyu）より先にいなければ A の側とみなす（扉に埋まった人も A の側）
-- - 移す先は、口の中心から B の側へ UtsusuKyori。出撃の順番ごとに東西へ UtsusuKankaku ずつずらし（中心、東、西、東…）、
--   口の端から UtsusuFuchi より内側に収める
--
-- 東西に抜ける門（欄 tate。#676 の甲賀2 の関門）と、壁の範囲（欄 kabeHani）
-- - tate = true の門は、壁と扉が南北に延び、人は東西に抜ける。上の説明の x と z を入れ替えて読む（西は北、東は南、向き +1 は東）
-- - 向きは、門の局所の座標（沿う, 抜ける）で吸収する。沿うは壁に沿う向き、抜けるは口を抜ける向きで、ふつうの門は (x, z)、
--   tate の門は (z, x)。kyokuOf が区画の (x, z) を局所へ、kukakuOf が局所を区画へ替える。大きさ (sizeX, sizeZ) も同じ関数で
--   替える。ここの計算も読む側も局所で書き、tate を見て分けない
-- - 部品を枠（中心と yaw）で組む所は、yawOf と wakuIchiOf を使う
-- - kabeHani を書くと、壁は沿う向きの hajime から owari まで（tate の門は z、ふつうの門は x。区画の中心から）。省くと区画の端から端まで。
--   閉じた門が 2 点を隔てるか（hedateru）も、この範囲の中で壁の線を横切る時だけ

local Config = require("./Config")

local Mon = {}

-- 壁と扉を置くフォルダー（Workspace の下。MonService が置く）の名前と、門 id の扉の部品の名前。クライアントの描き手
-- （OkimonoEgakuController。衝車が打つたびに扉を揺らす。#312）も同じ名前で扉を探す
Mon.FOLDER = "Mon"

function Mon.tobiraNameOf(id: string): string
	return `{id}Tobira`
end

-- 壁の範囲（沿う向きの座標。先頭のコメント）
export type KabeHani = { hajime: number, owari: number }
-- 壁の線（口の中心・向き・範囲）。座標は、区画の中心からでもワールドでもよい（範囲も同じ座標。sekaiOf がワールドへ替える）
export type Kabe = { x: number, z: number, tate: boolean?, kabeHani: KabeHani? }
-- 口（地形の設定表の門 YamaChikei.MonDan も、この欄を持つ）
export type Kuchi = { id: string, x: number, z: number, haba: number, tate: boolean?, kabeHani: KabeHani? }
-- 門の位置（Haichi.MonIchi と同じ形のうち、計算に使う分）
-- mitame は見た目の種類（Mon.MITAME。省くと Config の Mon 節の Monpi の Kitei。#371）
export type Ichi = {
	id: string,
	x: number,
	z: number,
	haba: number,
	kyotenA: string,
	kyotenB: string,
	tate: boolean?, -- 東西に抜ける門か（先頭のコメント）。省くと南北に抜ける
	kabeHani: KabeHani?, -- 壁の範囲。省くと区画の端から端まで
	mitame: string?,
	zai: string?, -- 門扉の縦材。省くと従来の扉板（Config.Mon.Monpi.Zai）
	akuKyoten: string?, -- この拠点が味方軍の物になったら開く（#691。akuKyotenKa）。省くと段の効果と窓口だけ
}
-- 区画の大きさ（配置の shikenMejirushi と、城・陣の道具の構成がこの欄を持つ）
export type Kukaku = { kukakuSizeX: number, kukakuSizeZ: number }
-- 水平の四角（中心と、東西・南北の大きさ）
export type Shikaku = { x: number, z: number, sizeX: number, sizeZ: number }
export type Gawa = "A" | "B"

-- 区画の (x, z) を、門の局所の（沿う, 抜ける）へ
function Mon.kyokuOf(mon: { tate: boolean? }, x: number, z: number): (number, number)
	if mon.tate then
		return z, x
	end
	return x, z
end

-- 門の局所の（沿う, 抜ける）を、区画の (x, z) へ
function Mon.kukakuOf(mon: { tate: boolean? }, sou: number, nuke: number): (number, number)
	if mon.tate then
		return nuke, sou
	end
	return sou, nuke
end

-- 拠点 kyotenId を軍 gun が取った時に、門 mon を開けるか（欄 akuKyoten。#691）。欄の無い門は、いつも false
function Mon.akuKyotenKa(mon: { akuKyoten: string? }, kyotenId: string, gun: string): boolean
	return mon.akuKyoten ~= nil and mon.akuKyoten == kyotenId and gun == "Mikatagun"
end

-- 門の欄 akuKyoten の誤りを日本語の文で返す（無ければ nil）。kyoten は配置の拠点の並び。書けるのは、開始時に味方軍の物でない
-- 拠点だけ（始めから味方軍の物だと、取る時が来ないので門が開かない）
function Mon.akuKyotenProblem(mon: { id: string, akuKyoten: string? }, kyoten: { { id: string, gun: string } }): string?
	local id = mon.akuKyoten
	if id == nil then
		return nil
	end
	for _, item in kyoten do
		if item.id == id then
			return if item.gun == "Mikatagun"
				then `門 {mon.id} を開ける拠点 {id} が、開始時から味方軍の物`
				else nil
		end
	end
	return `門 {mon.id} を開ける拠点 {tostring(id)} が構成に無い`
end

-- プレイヤーだけが通れる門（欄 playerDake。#694）の誤りを日本語の文で返す（無ければ空）。kyoten は配置の拠点の並び、
-- tsunagariKa は 2 つの拠点が構成のつながりで結ばれているか。両軍の隊と兵站線はつながりをたどるので、この門の両端は結ばない
-- （結ぶと、体は板で止まるのに隊と兵站線だけが抜ける）。両端の拠点は、壁の表と裏を決めるためだけに使う
function Mon.playerDakeProblems(
	mon: {
		id: string,
		kyotenA: string,
		kyotenB: string,
		akuKyoten: string?,
		tojiTomeru: { any }?,
	},
	kyoten: { { id: string } },
	tsunagariKa: (kyotenA: string, kyotenB: string) -> boolean
): { string }
	local problems: { string } = {}
	for _, id in { mon.kyotenA, mon.kyotenB } do
		local aru = false
		for _, item in kyoten do
			aru = aru or item.id == id
		end
		if not aru then
			table.insert(
				problems,
				`プレイヤーだけが通れる門 {mon.id} の端の拠点 {id} が構成に無い`
			)
		end
	end
	if tsunagariKa(mon.kyotenA, mon.kyotenB) then
		table.insert(
			problems,
			`プレイヤーだけが通れる門 {mon.id} の両端 {mon.kyotenA}・{mon.kyotenB} が、つながりで結ばれている`
		)
	end
	if mon.tojiTomeru or mon.akuKyoten then
		table.insert(
			problems,
			`プレイヤーだけが通れる門 {mon.id} に、閉じている間に止める軍（tojiTomeru）か落とすと開く拠点（akuKyoten）は書けない`
		)
	end
	return problems
end

-- 部品を組む枠の yaw（度）。枠の局所の u（+x）は壁に沿い、v（+z）は口を抜ける向き（tate の門は東）
function Mon.yawOf(mon: { tate: boolean? }): number
	return if mon.tate then 90 else 0
end

-- 口の中心に置いた枠（yawOf の向き）の (u, v) の点の、区画の位置と yaw。tate の門の u は北が +（枠を回すだけで、裏返さない）
function Mon.wakuIchiOf(mon: Kabe, u: number, v: number): (number, number, number)
	local yaw = Mon.yawOf(mon)
	if mon.tate then
		return mon.x + v, mon.z - u, yaw
	end
	return mon.x + u, mon.z + v, yaw
end

-- 位置 (x, z) の、門の線からの抜ける向きの離れ（ふつうの門は南が +、tate の門は東が +）
function Mon.senKaraOf(mon: Kabe, x: number, z: number): number
	local _, nuke = Mon.kyokuOf(mon, x, z)
	local _, sen = Mon.kyokuOf(mon, mon.x, mon.z)
	return nuke - sen
end

-- 沿う向きの座標が、壁の範囲（kabeHani）の中か
local function haniKa(mon: { kabeHani: KabeHani? }, sou: number): boolean
	local hani = mon.kabeHani
	return hani == nil or (sou >= hani.hajime and sou <= hani.owari)
end

-- 2 点の間を門の壁の線（口も含む）が隔てるか。線の上は隔てない。kabeHani のある門は、2 点を結ぶ線が範囲の中で壁を横切る時だけ
function Mon.hedateru(mon: Kabe, ax: number, az: number, bx: number, bz: number): boolean
	local a, b = Mon.senKaraOf(mon, ax, az), Mon.senKaraOf(mon, bx, bz)
	if a * b >= 0 then
		return false
	end
	local souA, souB = Mon.kyokuOf(mon, ax, az), Mon.kyokuOf(mon, bx, bz)
	return haniKa(mon, souA + (souB - souA) * a / (a - b))
end

-- 位置 (x, z) から門の壁の線までの近さ（kabeHani の外では、範囲の端まで）
function Mon.kabeKyoriOf(mon: Kabe, x: number, z: number): number
	local hanare = math.abs(Mon.senKaraOf(mon, x, z))
	local hani = mon.kabeHani
	if not hani then
		return hanare
	end
	local sou = Mon.kyokuOf(mon, x, z)
	local soto = math.max(hani.hajime - sou, sou - hani.owari, 0)
	return math.sqrt(hanare * hanare + soto * soto)
end

-- 壁の線と平行な線分 (ax, az)-(bx, bz) が、線から hanare より近くにあるか（拠点の柵のうち、壁に重なる区間を外すのに使う）。
-- kabeHani のある門は、沿う向きに重なる時だけ
function Mon.chikaiHeikoKa(mon: Kabe, ax: number, az: number, bx: number, bz: number, hanare: number): boolean
	local a, b = Mon.senKaraOf(mon, ax, az), Mon.senKaraOf(mon, bx, bz)
	if math.abs(b - a) >= 0.01 or math.abs(a) >= hanare then
		return false
	end
	local hani = mon.kabeHani
	if not hani then
		return true
	end
	local souA, souB = Mon.kyokuOf(mon, ax, az), Mon.kyokuOf(mon, bx, bz)
	return math.max(souA, souB) > hani.hajime and math.min(souA, souB) < hani.owari
end

-- 口の前の、壁の線から kyori の位置。位置 (x, z) のある側へ出る（kyori が負なら反対の側）
function Mon.temaeOf(mon: Kabe, x: number, z: number, kyori: number): (number, number)
	local sou, sen = Mon.kyokuOf(mon, mon.x, mon.z)
	return Mon.kukakuOf(mon, sou, sen + (if Mon.senKaraOf(mon, x, z) > 0 then kyori else -kyori))
end

-- 点の並び points（最初が今いる所）を、門の並び mon の壁の線を初めて横切る所の手前 yohaku で切った並び。横切らなければそのままの写し
-- （閉じた門の手前に増援を出す道筋。#694）
function Mon.michiTemae(
	mon: { Kabe },
	points: { { x: number, z: number } },
	yohaku: number
): { { x: number, z: number } }
	local result: { { x: number, z: number } } = {}
	for _, point in points do
		local mae = result[#result]
		local nagasa = if mae then math.sqrt((point.x - mae.x) ^ 2 + (point.z - mae.z) ^ 2) else 0
		local kiri: number? = nil
		for _, kabe in if mae then mon else {} do
			if Mon.hedateru(kabe, mae.x, mae.z, point.x, point.z) then
				local a, b = Mon.senKaraOf(kabe, mae.x, mae.z), Mon.senKaraOf(kabe, point.x, point.z)
				local t = math.max(a / (a - b) - yohaku / nagasa, 0)
				kiri = if kiri then math.min(kiri, t) else t
			end
		end
		if kiri then
			if kiri > 0 then
				table.insert(result, { x = mae.x + (point.x - mae.x) * kiri, z = mae.z + (point.z - mae.z) * kiri })
			end
			return result
		end
		table.insert(result, { x = point.x, z = point.z })
	end
	return result
end

-- 区画の中心 (chushinX, chushinZ) を足した、ワールドの壁の線
function Mon.sekaiOf(mon: Kabe, chushinX: number, chushinZ: number): Kabe
	local hani = mon.kabeHani
	local zure = Mon.kyokuOf(mon, chushinX, chushinZ)
	return {
		x = chushinX + mon.x,
		z = chushinZ + mon.z,
		tate = mon.tate,
		kabeHani = if hani then { hajime = hani.hajime + zure, owari = hani.owari + zure } else nil,
	}
end

-- 門の線から見た kyotenA の側の、抜ける向き（+1 は南、-1 は北。tate の門は +1 が東、-1 が西）。kyotenA の拠点の位置で決め、
-- 門の線の上か無ければ kyotenB の拠点の反対の側、それも決まらなければ +1
function Mon.mukiOf(mon: Ichi, kyoten: { [string]: { x: number, z: number } }): number
	local a = kyoten[mon.kyotenA]
	local hanareA = if a then Mon.senKaraOf(mon, a.x, a.z) else 0
	if hanareA ~= 0 then
		return if hanareA > 0 then 1 else -1
	end
	local b = kyoten[mon.kyotenB]
	local hanareB = if b then Mon.senKaraOf(mon, b.x, b.z) else 0
	if hanareB ~= 0 then
		return if hanareB > 0 then -1 else 1
	end
	return 1
end

-- 口 a と口 b の位置・幅・向き・壁の範囲が同じか（道具が、配置の構成と地形の設定表の写しを照らす）
function Mon.onajiKuchi(a: Kuchi, b: Kuchi): boolean
	local ha, hb = a.kabeHani, b.kabeHani
	local onajiHani = if ha and hb then ha.hajime == hb.hajime and ha.owari == hb.owari else ha == hb
	return a.x == b.x and a.z == b.z and a.haba == b.haba and (a.tate == true) == (b.tate == true) and onajiHani
end

-- 門 a と門 b が同じ線に並ぶか（向きが同じで、抜ける向きの座標が同じ。ふつうの門は同じ z、tate の門は同じ x）
function Mon.onajiSen(a: Kuchi, b: Kuchi): boolean
	return a.id ~= b.id and (a.tate == true) == (b.tate == true) and Mon.senKaraOf(a, b.x, b.z) == 0
end

-- 門 mon の壁が受け持つ、沿う向きの範囲（始まりと終わり。ふつうの門は西の端と東の端の x、tate の門は北の端と南の端の z）。
-- ふつうは区画の端から端まで、kabeHani があればその範囲。narabi（同じ配置の門の並び）に同じ線の門があれば、その門との間は、
-- 2 つの口の向かい合う端の真ん中まで（同じ線の門の壁が重ならず、すき間も空かない）
function Mon.hashiOf(mon: Kuchi, kukaku: Kukaku, narabi: { Kuchi }?): (number, number)
	local han = Mon.kyokuOf(mon, kukaku.kukakuSizeX, kukaku.kukakuSizeZ) / 2
	local hani = mon.kabeHani
	local hajime = if hani then hani.hajime else -han
	local owari = if hani then hani.owari else han
	local sou = Mon.kyokuOf(mon, mon.x, mon.z)
	for _, tonari in narabi or {} do
		if Mon.onajiSen(mon, tonari) then
			local tonariSou = Mon.kyokuOf(tonari, tonari.x, tonari.z)
			if tonariSou < sou then
				hajime = math.max(hajime, (tonariSou + tonari.haba / 2 + sou - mon.haba / 2) / 2)
			else
				owari = math.min(owari, (sou + mon.haba / 2 + tonariSou - tonari.haba / 2) / 2)
			end
		end
	end
	return hajime, owari
end

-- 門 mon の壁が、区画の西の端・東の端（tate の門は北の端・南の端）まで届くか（hashiOf の端が区画の端か）。同じ線に並ぶ門の
-- うち、いちばん西の門だけが西の端に、いちばん東の門だけが東の端に届く。門が 1 つの線は両方 true
function Mon.hashiKa(mon: Kuchi, kukaku: Kukaku, narabi: { Kuchi }?): (boolean, boolean)
	local han = Mon.kyokuOf(mon, kukaku.kukakuSizeX, kukaku.kukakuSizeZ) / 2
	local hajime, owari = Mon.hashiOf(mon, kukaku, narabi)
	return hajime <= -han, owari >= han
end

-- 門の線（同じ z に並ぶ門のまとまり。壁 1 枚）。mon は西（x が小さい方）から順
export type Sen = { z: number, mon: { Ichi } }

-- 門の並び narabi を、線（同じ z）ごとにまとめる。線は北（z が小さい方）から順。城の見た目（Iga2ShinShiro.luau・
-- Iga3Shiro.luau）が、壁の線の数で決まる物（外周の壁の切れ目・曲輪の地面の帯）を、門の数でなく線の数で数えるのに使う。
-- 東西に延びる壁の線だけを返す（tate の門は入らない。全部の門を順に読む所は junOf）
function Mon.senOf(narabi: { Ichi }): { Sen }
	local sorted: { Ichi } = {}
	for _, mon in narabi do
		if not mon.tate then
			table.insert(sorted, mon)
		end
	end
	table.sort(sorted, function(a, b)
		if a.z ~= b.z then
			return a.z < b.z
		end
		if a.x ~= b.x then
			return a.x < b.x
		end
		return a.id < b.id
	end)
	local result: { Sen } = {}
	for _, mon in sorted do
		local saigo = result[#result]
		if saigo and saigo.z == mon.z then
			table.insert(saigo.mon, mon)
		else
			table.insert(result, { z = mon.z, mon = { mon } })
		end
	end
	return result
end

-- 門の並び narabi の全部を、決まった順に並べる。ふつうの門を北の線から・西から順（senOf と同じ）、その後に tate の門を西の線
-- から・北から順
function Mon.junOf(narabi: { Ichi }): { Ichi }
	local result: { Ichi } = {}
	for _, sen in Mon.senOf(narabi) do
		table.move(sen.mon, 1, #sen.mon, #result + 1, result)
	end
	local tate: { Ichi } = {}
	for _, mon in narabi do
		if mon.tate then
			table.insert(tate, mon)
		end
	end
	table.sort(tate, function(a, b)
		if a.x ~= b.x then
			return a.x < b.x
		end
		if a.z ~= b.z then
			return a.z < b.z
		end
		return a.id < b.id
	end)
	table.move(tate, 1, #tate, #result + 1, result)
	return result
end

-- 局所の四角（中心と、沿う長さ・厚み）を、区画の四角にする
local function shikakuOf(mon: Kabe, sou: number, nagasa: number): Shikaku
	local _, sen = Mon.kyokuOf(mon, mon.x, mon.z)
	local x, z = Mon.kukakuOf(mon, sou, sen)
	local sizeX, sizeZ = Mon.kukakuOf(mon, nagasa, Config.Mon.Atsusa)
	return { x = x, z = z, sizeX = sizeX, sizeZ = sizeZ }
end

-- 口の左右（西・東。tate の門は北・南）の壁。壁が受け持つ範囲の端（hashiOf。ふつうは区画の端）から口の端まで。口が端に届いて
-- 幅が残らない側は返さない。narabi は同じ配置の門の並び（省くと、同じ線のほかの門を見ない）
function Mon.kabeOf(mon: Kuchi, kukaku: Kukaku, narabi: { Kuchi }?): { Shikaku }
	local hajime, owari = Mon.hashiOf(mon, kukaku, narabi)
	local sou = Mon.kyokuOf(mon, mon.x, mon.z)
	local kuchiA, kuchiB = sou - mon.haba / 2, sou + mon.haba / 2
	local result = {}
	if kuchiA > hajime then
		table.insert(result, shikakuOf(mon, (hajime + kuchiA) / 2, kuchiA - hajime))
	end
	if kuchiB < owari then
		table.insert(result, shikakuOf(mon, (kuchiB + owari) / 2, owari - kuchiB))
	end
	return result
end

-- 壁の四角 shikaku（kabeOf の 1 枚）の部品の名前。口のどちらにあるかで分ける
function Mon.kabeNameOf(mon: Kuchi, shikaku: Shikaku): string
	if mon.tate then
		return `{mon.id}{if shikaku.z < mon.z then "Kita" else "Minami"}`
	end
	return `{mon.id}{if shikaku.x < mon.x then "Nishi" else "Higashi"}`
end

-- 口を塞ぐ扉
function Mon.tobiraOf(mon: Kuchi): Shikaku
	return shikakuOf(mon, (Mon.kyokuOf(mon, mon.x, mon.z)), mon.haba)
end

-- 門の見た目の種類（#371）。Monpi は両開きの門扉（Mon.monpiOf）、Ita は今までの板 1 枚（閉じて赤、開いて緑の透かし）、Iwa は穴を
-- ふさぐ崩れた岩（#704 #710。iwaOf。開くと消えて、口の全部が見える。地下の通り道に使う）
Mon.MITAME = { Monpi = true, Ita = true, Iwa = true }

-- 穴をふさぐ、崩れて積もった岩 1 つ。x・z は区画の中心から、y は床からの中心の高さ、kakudo は回す角度（度。yaw・pitch・roll）、
-- koi は色の濃さ（1 でそのまま）
export type IwaBuhin = {
	x: number,
	y: number,
	z: number,
	sizeX: number,
	sizeY: number,
	sizeZ: number,
	kakudo: { number },
	koi: number,
}

-- 口の幅 haba・高さ takasa を、向きと大きさをばらした岩で埋める並び（当たりは扉の板が持つので、見た目だけ）。下の段ほど大きく、
-- 壁の線の前後へはみ出す
function Mon.iwaOf(mon: Kuchi, takasa: number): { IwaBuhin }
	local result: { IwaBuhin } = {}
	local kuchi, sen = Mon.kyokuOf(mon, mon.x, mon.z)
	local dan = math.max(math.floor(takasa / 5 + 0.5), 1)
	local retsu = math.max(math.floor(mon.haba / 5.5 + 0.5), 1)
	local function mura(a: number, b: number, c: number): number
		return math.noise(a * 1.37 + 0.31, b * 1.73 + 0.17, c * 7.3 + 0.41)
	end
	for d = 1, dan do
		for r = 1, retsu do
			local futosa = (1.5 - 0.3 * d / dan) * (1 + 0.5 * mura(d, r, 1))
			local sou = kuchi - mon.haba / 2 + mon.haba * (r - 0.5 + 0.5 * (d % 2 - 0.5)) / retsu
			local x, z = Mon.kukakuOf(mon, sou, sen + 2.4 * mura(d, r, 2))
			table.insert(result, {
				x = x,
				y = takasa * (d - 0.5) / dan + 1.6 * mura(d, r, 3),
				z = z,
				sizeX = mon.haba / retsu * futosa,
				sizeY = takasa / dan * futosa,
				sizeZ = 7 * futosa,
				kakudo = { 90 * mura(d, r, 4), 50 * mura(d, r, 5), 60 * mura(d, r, 6) },
				koi = 1 + 0.5 * mura(d, r, 7),
			})
		end
	end
	return result
end

-- 門扉の部品をまとめる Model の名前（MonService が Workspace.Mon の下に置く。クライアントの MonEgakuController も同じ名前で探す）
function Mon.monpiNameOf(id: string): string
	return `{id}Monpi`
end

-- 門 mon の見た目の種類。配置の欄 mitame を省いた門は、Config.luau の Mon 節の Monpi の Kitei
function Mon.mitameOf(mon: Ichi): string
	return mon.mitame or Config.Mon.Monpi.Kitei
end

-- 門 mon を門扉で組むか
function Mon.monpiKa(mon: Ichi): boolean
	return Mon.mitameOf(mon) == "Monpi"
end

-- 門扉の部品 1 つ。閉じた姿の四角い箱で、x・z は区画の中心からの位置、y は地面からの中心の高さ。ha は付く扉（1 は西の扉、
-- 2 は東の扉。tate の門は 1 が北、2 が南。0 はどちらにも付かない閂）。shurui は Ita（扉板。閉じている間は隠し、当たりの扉が
-- 板に見える）・Tetsu（鉄の帯）・Obi（赤い帯）・Byo（乳鋲。扉を貫く円柱で、軸は抜ける向き。ふつうの門は sizeZ が長さ）・
-- Awase（合わせ目）・Kannuki（閂）
export type MonpiBuhin = {
	shurui: string,
	ha: number,
	x: number,
	y: number,
	z: number,
	sizeX: number,
	sizeY: number,
	sizeZ: number,
}
-- 扉 1 枚の蝶番。jikuX・jikuZ は区画の中心からの位置、kakudo は開いた時に Y 軸まわりに回す角度（度。Roblox の
-- CFrame.Angles(0, θ, 0) と同じ向き）
export type MonpiHa = { jikuX: number, jikuZ: number, kakudo: number }
export type Monpi = { ha: { MonpiHa }, buhin: { MonpiBuhin } }

-- 門 mon の門扉（#371）。muki は mukiOf の値。扉の幅は口の半分で、閉じた扉板は当たりの扉（tobiraOf）と同じ箱。
-- 開くと B の側へ回り、口の端の内側に沿う（蝶番は下の ha）
function Mon.monpiOf(mon: Ichi, muki: number): Monpi
	local settei = Config.Mon
	local monpi = settei.Monpi
	local han = mon.haba / 2
	local atsusa = settei.Atsusa
	local deru = math.max(monpi.ByoDeppari, monpi.Deppari)
	local kuchi, sen = Mon.kyokuOf(mon, mon.x, mon.z)
	local jiku = sen + muki * (atsusa / 2 + deru)
	local buhin: { MonpiBuhin } = {}
	-- 門の局所（沿う, 抜ける）の箱を、区画の中心からの箱にする
	local function tasu(
		shurui: string,
		ha: number,
		sou: number,
		nuke: number,
		y: number,
		sizeSou: number,
		sizeY: number,
		sizeNuke: number
	)
		local x, z = Mon.kukakuOf(mon, sou, nuke)
		local sizeX, sizeZ = Mon.kukakuOf(mon, sizeSou, sizeNuke)
		table.insert(
			buhin,
			{ shurui = shurui, ha = ha, x = x, y = y, z = z, sizeX = sizeX, sizeY = sizeY, sizeZ = sizeZ }
		)
	end
	-- 扉の局所（u は蝶番から口の真ん中へ、v は蝶番から B の側へ）の箱
	local function oku(
		shurui: string,
		ha: number,
		u0: number,
		u1: number,
		v0: number,
		v1: number,
		y: number,
		sizeY: number
	)
		local muke = if ha == 2 then -1 else 1
		local hashi = if ha == 2 then kuchi + han else kuchi - han
		tasu(shurui, ha, hashi + muke * (u0 + u1) / 2, jiku - muki * (v0 + v1) / 2, y, u1 - u0, sizeY, v1 - v0)
	end
	local takasa = settei.Takasa + settei.Shizumi
	local omote, ura = deru, deru + atsusa
	local zai = if mon.zai then monpi.Zai[mon.zai] else nil
	local byoKazu = if zai then zai.ByoKazu else monpi.ByoKazu
	for ha = 1, 2 do
		oku("Ita", ha, 0, han, omote, ura, settei.Takasa - takasa / 2, takasa)
		if zai and mon.zai then
			local pitch = han / zai.Kazu
			local haba = if mon.zai == "Maruta" then atsusa + 2 * zai.Deppari else pitch - zai.Suki
			for i = 1, zai.Kazu do
				local u = (i - 0.5) * pitch
				oku(
					mon.zai,
					ha,
					u - haba / 2,
					u + haba / 2,
					omote - zai.Deppari,
					ura + zai.Deppari,
					settei.Takasa - takasa / 2,
					takasa
				)
			end
		end
		for _, y in monpi.TetsuTakasa do
			oku("Tetsu", ha, 0, han, omote - monpi.Deppari, ura + monpi.Deppari, y, monpi.TetsuHaba)
		end
		oku("Obi", ha, 0, han, omote - monpi.Deppari, ura + monpi.Deppari, monpi.ObiTakasa, monpi.ObiHaba)
		for _, y in monpi.TetsuTakasa do
			for bango = 1, byoKazu do
				local u = han * (bango - 0.5) / byoKazu
				oku(
					"Byo",
					ha,
					u - monpi.ByoOkisa / 2,
					u + monpi.ByoOkisa / 2,
					omote - monpi.ByoDeppari,
					ura + monpi.ByoDeppari,
					y,
					monpi.ByoOkisa
				)
			end
		end
	end
	oku(
		"Awase",
		1,
		han - monpi.AwaseHaba,
		han,
		omote - monpi.Deppari,
		ura + monpi.Deppari,
		settei.Takasa / 2,
		settei.Takasa
	)
	-- 閂は B の側の面に、口の真ん中を挟んで渡す（扉に付かない。開いたら外れて消える）
	local nagasa = mon.haba * monpi.KannukiNagasa
	tasu(
		"Kannuki",
		0,
		kuchi,
		jiku - muki * (ura + monpi.KannukiAtsusa / 2),
		monpi.KannukiTakasa,
		nagasa,
		monpi.KannukiHaba,
		monpi.KannukiAtsusa
	)
	-- 蝶番は口の端の B の側の面（いちばん出た乳鋲の面）。開くと扉は口の端の内側に沿って B の側へ伸びる（城の櫓門は口の
	-- 外が袖の石垣で、外へ回すと石垣に埋まって見えない。#371 の Studio の画）。通り道は両側で扉の厚みの分だけ狭まる
	local jikuB = jiku - muki * ura
	-- 局所と区画の入れ替えは裏返しなので、tate の門は回る向きも逆になる
	local mawari = if mon.tate then -1 else 1
	local function haOf(sou: number, kakudo: number): MonpiHa
		local jikuX, jikuZ = Mon.kukakuOf(mon, sou, jikuB)
		return { jikuX = jikuX, jikuZ = jikuZ, kakudo = kakudo * mawari }
	end
	return {
		ha = { haOf(kuchi - han, monpi.AkuKakudo * muki), haOf(kuchi + han, -monpi.AkuKakudo * muki) },
		buhin = buhin,
	}
end

-- 位置 (x, z) を、蝶番 ha のまわりに、開いた角度の wariai（0 は閉じた姿、1 は開いた姿）だけ回した位置
function Mon.mawasu(ha: MonpiHa, x: number, z: number, wariai: number): (number, number)
	local kakudo = math.rad(ha.kakudo * wariai)
	local c, s = math.cos(kakudo), math.sin(kakudo)
	local dx, dz = x - ha.jikuX, z - ha.jikuZ
	return ha.jikuX + dx * c + dz * s, ha.jikuZ - dx * s + dz * c
end

-- 部品 buhin を、付く扉の蝶番のまわりに wariai だけ回した時の、水平の囲み（西の端・東の端・北の端・南の端）。扉に付かない
-- 部品は閉じた姿のまま
function Mon.monpiKakomiOf(monpi: Monpi, buhin: MonpiBuhin, wariai: number): (number, number, number, number)
	local ha = monpi.ha[buhin.ha]
	local nishi, higashi, kita, minami = math.huge, -math.huge, math.huge, -math.huge
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = buhin.x + sx * buhin.sizeX / 2, buhin.z + sz * buhin.sizeZ / 2
			if ha then
				x, z = Mon.mawasu(ha, x, z, wariai)
			end
			nishi, higashi = math.min(nishi, x), math.max(higashi, x)
			kita, minami = math.min(kita, z), math.max(minami, z)
		end
	end
	return nishi, higashi, kita, minami
end

-- 位置 (x, z) の人が門のどちらの側にいるか（muki は mukiOf の値）。kabeHani のある門も、壁の線を延ばして分ける
function Mon.gawaOf(mon: Ichi, muki: number, x: number, z: number): Gawa
	local settei = Config.Mon
	return if Mon.senKaraOf(mon, x, z) * muki > -(settei.Atsusa / 2 + settei.GawaYoyu) then "A" else "B"
end

-- 位置 (x, z) の人が、閉じた門の外（A の側）に残っているか。kabeHani のある門は、壁の前にいる人だけ（壁の範囲から沿う向きに
-- 外れた人は、別の道にいるので移さない）
function Mon.nokoruKa(mon: Ichi, muki: number, x: number, z: number): boolean
	return Mon.gawaOf(mon, muki, x, z) == "A" and haniKa(mon, (Mon.kyokuOf(mon, x, z)))
end

-- 門の外（A の側）に残った人を移す先。bango は出撃の順番（1 から）
function Mon.utsusuSakiOf(mon: Ichi, muki: number, bango: number): (number, number)
	local settei = Config.Mon
	local dan = math.floor(math.max(bango, 1) / 2)
	local zure = dan * settei.UtsusuKankaku * (if bango % 2 == 0 then 1 else -1)
	local haba = math.max(mon.haba / 2 - settei.UtsusuFuchi, 0)
	local sou, sen = Mon.kyokuOf(mon, mon.x, mon.z)
	return Mon.kukakuOf(mon, sou + math.clamp(zure, -haba, haba), sen - muki * settei.UtsusuKyori)
end

return Mon
