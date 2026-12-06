--!strict
-- 戦場に刺さった矢・刀・槍の小物（#374。本人 2026-12-06「ステージ全体に矢とか刀とか槍とか刺して、激戦の戦場感を出しといて」）。
-- Roblox に依存しない。どのステージの城の部品の表からも使える共通の道具と、散らす関数（chirasu）を持つ。濃さと部品の予算は、
-- 城の表の欄（Hyo）で渡す。ステージ ID では分けない。城の部品の表は、並べ終えた後に chirasu を呼んで、並びの後ろへ足す
--
-- 道具（枠 Waku の中で組む。どれも見た目だけで、炎・明かりなし）
-- - ya: 地面に刺さった矢の束（矢 1 本が柄 1。hane なら羽も 1）。伊賀3 の小物の DOGU.Ya（#347）もここを呼ぶ
-- - katana: 刺さった刀（刃・鍔・柄の 3）。yari: 刺さった槍（柄・穂の 2）。oreYari: 折れた槍（刺さった柄の根と、倒れた先の 2）。
--   hataSao: 折れた旗の竿（傾いた竿と、破れた布の 2）
-- - kabeYa: 壁に刺さった矢（矢 1 本が柄 1。羽は省く。根は壁の部品の中、先は外）
--
-- 散らし方（chirasu）。塊（まとまり Sasari<番号>。Model 1 つで、組む側が LevelOfDetail を StreamingMesh にする。行の欄 lod）
-- を、門の線の深さごとの濃さで置く。深さは、出撃地点の側から数えて越えた門の線の数（伊賀3 は城の外 0・三の丸と奥曲輪 1・
-- 二の丸 2・本丸 3）
-- - 門の壁の矢（kabe）: 門の櫓（Yaguramon<門 ID>）の、攻め手の側（出撃地点の側）の面。扉の高さより上
-- - 門の前（monMae）: 門の口の攻め手の側の、道の両脇
-- - 道の端（michi）: つながりの道筋に沿って、深さごとの間隔で、左右を替えながら
-- 予算に届いたら止める（上の順に置くので、足りない時は深い所の道の端から減る）。置き方の決まり（地面の物）: 通れる範囲の中で、
-- 道の中心線から NAKA 以上、拠点の範囲から KYOTEN_AKI・門の口から離し、小物を置かない四角（サーバーが置く物の周り・兵器の
-- 通り道。見通しの帯はその高さより低い物だけ）にかけない。ほかの城の部品と立体で重ねない（ShiroJama）
local Iga2ShinShiro = require("./Iga2ShinShiro")
local MichiShoheki = require("./MichiShoheki")
local Mon = require("./Mon")
local ShiroJama = require("./ShiroJama")

local D = Iga2ShinShiro.dogu

type Kumi = Iga2ShinShiro.Kumi
type Waku = Iga2ShinShiro.Waku

local Sasarimono = {}

-- 色（RGB）
local YA_E = { 200, 180, 140 } -- 矢
local HANE = { 232, 228, 216 } -- 矢羽
local HAGANE = { 176, 180, 188 } -- 刃・穂先
local TSUBA = { 52, 48, 46 } -- 鍔
local TSUKA = { 46, 38, 44 } -- 柄巻き
local YARI_E = { 74, 44, 34 } -- 槍の柄
local SAO = { 62, 42, 30 } -- 旗の竿
local HATA = { 188, 176, 150 } -- 破れた旗（色の抜けた布）

-- 置き方の寸法（スタッド）
Sasarimono.OKI = {
	-- 道の端: 道の中心線から塊の真ん中までの距離・中心線から空ける距離・塊どうしの間・通れる範囲の縁から空ける距離
	HANARE = 14,
	NAKA = 10.5,
	AIDA = 12,
	FUCHI = 0.4,
	-- 拠点の範囲から空ける距離、門の口（幅と、線から MON_AKI）から空ける横の余裕
	KYOTEN_AKI = 6,
	MON_AKI = 16,
	MON_YOKO = 4,
	-- 門の前の塊: 門の線からの距離と、門の中心からの横の距離の候補
	MAE = { 20, 27, 34 },
	MAE_YOKO = { 13.5, 16 },
	-- 門の壁の矢: 1 つの塊の矢の数、根の深さ、壁から出る長さ、横と縦の散らばり、高さの候補、門の中心からの横の位置の候補
	KABE_HON = 4,
	KABE_NE = 0.4,
	KABE_DERU = 1.9,
	KABE_YOKO = 2.4,
	KABE_TATE = 1.2,
	KABE_Y = { 29, 35.4, 31, 26 },
	KABE_X = { -24, 10, -8, 25, 3, -16, 17 },
	-- 扉の高さ（門の口の上）。壁の矢はこれより上
	TOBIRA = Iga2ShinShiro.KABE_TAKASA,
}

-- 濃さと予算（城の表の欄）。michi・monMae・kabe は深さ（0 から）+ 1 番目の値: michi は道の端の塊の間隔（スタッド。0 は置かない）、
-- monMae は門の前の塊の数、kabe は門の壁の矢の塊の数（足りない深さは 0）
export type Hyo = {
	yosan: number,
	michi: { number },
	monMae: { number },
	kabe: { number },
}
-- 場所（Michi<深さ>・MonMae<深さ>・Kabe<深さ>）→ 塊の数・部品の数
export type Uchiwake = { [string]: { katamari: number, buhin: number } }

--------------------------------------------------------------------------------------------------------------------------
-- 道具
--------------------------------------------------------------------------------------------------------------------------

-- 枠の中の (u, v) から、地面の下 y0 で刺さり、上の端の高さ takasa まで、(du, dv) へ傾いた軸の上の点（割合 t）
local function jiku(u: number, v: number, du: number, dv: number, y0: number, takasa: number, t: number)
	return u + du * t, y0 + (takasa - y0) * t, v + dv * t
end

-- 矢の束。ya の行は { u, v, du, dv }（足もと (u, v) から、上の端の高さ takasa で (u + du, v + dv)）。hane なら羽も付ける
function Sasarimono.ya(w: Waku, list: { { number } }, hane: boolean, y0: number, takasa: number)
	for _, ya in list do
		local u, v, du, dv = ya[1], ya[2], ya[3], ya[4]
		D.bo(w, "YaE", u, y0, v, u + du, takasa, v + dv, 0.12, YA_E, "Wood")
		if hane then
			local hu, hy, hv = jiku(u, v, du, dv, y0, takasa, 0.8)
			D.bo(w, "YaHane", hu, hy, hv, u + du, takasa, v + dv, 0.3, HANE, "Fabric")
		end
	end
end

-- 刀（足もと (u, v)、(du, dv) へ傾く。刃・鍔・柄）
function Sasarimono.katana(w: Waku, u: number, v: number, du: number, dv: number)
	local takasa = 4.4
	local function p(t: number)
		return jiku(u, v, du, dv, -0.3, takasa, t)
	end
	local a1, a2, a3 = p(0)
	local b1, b2, b3 = p(0.72)
	local c1, c2, c3 = p(0.75)
	D.bo(w, "KatanaHa", a1, a2, a3, b1, b2, b3, 0.22, HAGANE, "Metal")
	D.bo(w, "KatanaTsuba", b1, b2, b3, c1, c2, c3, 0.85, TSUBA, "Metal")
	D.bo(w, "KatanaTsuka", c1, c2, c3, u + du, takasa, v + dv, 0.3, TSUKA, "Fabric")
end

-- 槍（足もと (u, v)、(du, dv) へ傾く。柄・穂）
function Sasarimono.yari(w: Waku, u: number, v: number, du: number, dv: number)
	local takasa = 7.4
	local m1, m2, m3 = jiku(u, v, du, dv, -0.3, takasa, 0.84)
	D.bo(w, "YariE", u, -0.3, v, m1, m2, m3, 0.28, YARI_E, "Wood")
	D.bo(w, "YariHo", m1, m2, m3, u + du, takasa, v + dv, 0.3, HAGANE, "Metal")
end

-- 折れた槍（刺さった柄の根と、穂の付いた先が地面へ倒れたもの）
function Sasarimono.oreYari(w: Waku, u: number, v: number, du: number, dv: number)
	D.bo(w, "OreYariNe", u, -0.3, v, u + du, 2.8, v + dv, 0.28, YARI_E, "Wood")
	D.bo(w, "OreYariSaki", u + 0.5, 0.15, v + 0.4, u + 3.4, 0.95, v + 1.6, 0.28, YARI_E, "Wood")
end

-- 折れた旗の竿（傾いた竿と、上の方に残った破れた布）
function Sasarimono.hataSao(w: Waku, u: number, v: number, du: number, dv: number)
	local takasa = 6.2
	D.bo(w, "HataSao", u, -0.3, v, u + du, takasa, v + dv, 0.3, SAO, "Wood")
	local h1, h2, h3 = jiku(u, v, du, dv, -0.3, takasa, 0.78)
	D.hako(w, "HataNuno", h1 + 0.9, h2 - 1.3, h3, 1.6, 1.7, 0.1, HATA, "Fabric", { roll = 8 })
end

-- 壁に刺さった矢 1 本（根 (u, y, v) から、先 (u + du, y + dy, v + dv) へ。羽は省く）
function Sasarimono.kabeYa(w: Waku, u: number, y: number, v: number, du: number, dy: number, dv: number)
	D.bo(w, "KabeYa", u, y, v, u + du, y + dy, v + dv, 0.12, YA_E, "Wood")
end

-- 地面の塊の型（枠の原点が塊の真ん中、v の + が道の中心の側）。どれも差し渡し 5 以内、部品 4〜6
local KATAMARI: { (w: Waku) -> () } = {
	-- 矢 3（羽なし）と刀
	function(w: Waku)
		Sasarimono.ya(
			w,
			{ { -1.6, -0.6, 0.3, 0.5 }, { -0.7, 0.5, -0.2, 0.6 }, { 1.7, 0.9, 0.4, 0.3 } },
			false,
			-0.3,
			2.1
		)
		Sasarimono.katana(w, 0.6, -0.8, 0.5, 0.9)
	end,
	-- 槍と矢 2
	function(w: Waku)
		Sasarimono.yari(w, -0.8, -0.4, -0.9, 1.6)
		Sasarimono.ya(w, { { 1.2, 0.3, 0.3, 0.6 }, { 1.9, -0.9, -0.2, 0.5 } }, false, -0.3, 2.1)
	end,
	-- 折れた槍と刀
	function(w: Waku)
		Sasarimono.oreYari(w, -1.8, -1.2, 0.3, 0.6)
		Sasarimono.katana(w, 1.4, 0.2, -0.6, 0.8)
	end,
	-- 折れた旗の竿と矢 3
	function(w: Waku)
		Sasarimono.hataSao(w, -1.2, -0.6, 1.4, 2.4)
		Sasarimono.ya(w, { { 1.4, -1.2, 0.2, 0.6 }, { 2, 0.2, -0.3, 0.5 }, { 0.6, 1.4, 0.4, 0.4 } }, false, -0.3, 2.1)
	end,
	-- 槍 2
	function(w: Waku)
		Sasarimono.yari(w, -1.1, -0.3, -1.4, 1.2)
		Sasarimono.yari(w, 1.2, 0.4, 1.1, 1.5)
	end,
}
Sasarimono.KATAMARI_KAZU = #KATAMARI

--------------------------------------------------------------------------------------------------------------------------
-- 散らす
--------------------------------------------------------------------------------------------------------------------------

-- 城の見た目の並び k（ほかの物を全部並べた後）の後ろへ、刺さった物の塊を足す。sakeru は小物を置かない四角（5 つ目に高さを
-- 持つ箱は見通しの帯）、hyo は濃さと予算。場所ごとの内訳を返す
function Sasarimono.chirasu(k: Kumi, sakeru: { { number } }, hyo: Hyo): Uchiwake
	local O = Sasarimono.OKI
	local uchiwake: Uchiwake = {}
	local jama = ShiroJama.new(k.list)
	-- 堀の水（平たい）の上にも置かない
	for _, buhin in k.list do
		if Iga2ShinShiro.shuruiOf(buhin.group) == "Hori" then
			local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(buhin)
			ShiroJama.tasu(jama, x0, x1, z0, z1, -1, 3)
		end
	end
	local tsukatta = 0
	local bango = 0
	local kata = 0
	local nakaList: { { number } } = {}
	local sen = Mon.senOf(k.monList :: any)
	local shutsugeki = (k.kosei.shutsugeki or {})[1]
	-- 点 (x, z) の深さ（出撃地点の側から越えた門の線の数）
	local function fukasaOf(z: number): number
		if not shutsugeki then
			return 0
		end
		local n = 0
		for _, item in sen do
			if (z - item.z) * (shutsugeki.z - item.z) < 0 then
				n += 1
			end
		end
		return n
	end
	local function atai(list: { number }, fukasa: number): number
		return list[fukasa + 1] or 0
	end
	local function sakeruKakaru(x0: number, x1: number, z0: number, z1: number, ue: number): boolean
		for _, s in sakeru do
			local mitoshi = s[5]
			if mitoshi and ue <= mitoshi then
				continue
			end
			if x0 < s[2] and x1 > s[1] and z0 < s[4] and z1 > s[3] then
				return true
			end
		end
		return false
	end
	local function shikakuNaka(x: number, z: number): boolean
		for _, shikaku in k.hani.shikaku do
			if shikaku.kind == "Ashiba" or shikaku.kind == "Tsuro" then
				local px, pz = x - shikaku.x, z - shikaku.z
				local u, v = px * shikaku.ux + pz * shikaku.uz, -px * shikaku.uz + pz * shikaku.ux
				if math.abs(u) < shikaku.hu + 0.3 and math.abs(v) < shikaku.hv + 0.3 then
					return true
				end
			end
		end
		return false
	end
	-- 地面の塊の行 from〜の置き方の決まり（頭の「置き方の決まり」）
	local function jimenYoi(from: number): boolean
		if tsukatta + (#k.list - from + 1) > hyo.yosan then
			return false
		end
		for index = from, #k.list do
			local x0, x1, z0, z1, y0, y1 = ShiroJama.hakoOf(k.list[index])
			if ShiroJama.aru(jama, x0, x1, z0, z1, y0, y1) or sakeruKakaru(x0, x1, z0, z1, y1) then
				return false
			end
			for _, mon in k.monList do
				local han = mon.haba / 2 + O.MON_YOKO
				if x0 < mon.x + han and x1 > mon.x - han and z0 < mon.z + O.MON_AKI and z1 > mon.z - O.MON_AKI then
					return false
				end
			end
			for _, id in k.ids do
				local item = k.kosei.kyoten[id]
				local hx, hz = item.sizeX / 2 + O.KYOTEN_AKI, item.sizeZ / 2 + O.KYOTEN_AKI
				if x0 < item.x + hx and x1 > item.x - hx and z0 < item.z + hz and z1 > item.z - hz then
					return false
				end
			end
			local nx, nz = math.max(1, math.ceil((x1 - x0) / 2)), math.max(1, math.ceil((z1 - z0) / 2))
			for ix = 0, nx do
				for iz = 0, nz do
					local x, z = x0 + (x1 - x0) * ix / nx, z0 + (z1 - z0) * iz / nz
					if
						D.senKyori(k, x, z) < O.NAKA
						or shikakuNaka(x, z)
						or not MichiShoheki.contains(k.hani, x, z, O.FUCHI)
					then
						return false
					end
				end
			end
		end
		return true
	end
	local function kazoeru(basho: string, from: number)
		local n = #k.list - from + 1
		tsukatta += n
		local item = uchiwake[basho] or { katamari = 0, buhin = 0 }
		uchiwake[basho] = item
		item.katamari += 1
		item.buhin += n
		-- 遠くでは粗い形で見せる（組む側が Model の LevelOfDetail を StreamingMesh にする）
		for index = from, #k.list do
			k.list[index].lod = true
		end
	end
	-- 地面の塊を (x, z) に、手前（道の中心の側）を (vx, vz) へ向けて置く
	local function jimenOku(basho: string, x: number, z: number, vx: number, vz: number): boolean
		for _, naka in nakaList do
			local dx, dz = naka[1] - x, naka[2] - z
			if dx * dx + dz * dz < O.AIDA * O.AIDA then
				return false
			end
		end
		local group = `Sasari{bango + 1}`
		local from = #k.list + 1
		local tsukuru = KATAMARI[kata % #KATAMARI + 1]
		local ok = ShiroJama.tameshi(jama, k, group, function()
			tsukuru(D.wakuOf(k, group, x, z, math.deg(math.atan2(vx, vz))))
		end, jimenYoi)
		if ok then
			bango += 1
			kata += 1
			table.insert(nakaList, { x, z })
			kazoeru(basho, from)
		end
		return ok
	end

	-- 門の壁の矢（門の櫓の、攻め手の側の面）
	local function kabeOku(mon: Iga2ShinShiro.Mon, muki: number, basho: string, x: number, y: number): boolean
		local buhinList: { Iga2ShinShiro.Buhin } = {}
		for _, buhin in k.list do
			if buhin.group == `Yaguramon{mon.id}` then
				table.insert(buhinList, buhin)
			end
		end
		-- 点 (px, py) の、攻め手の側の面（いちばん攻め手の側へ出た部品の面）
		local function menOf(px: number, py: number): number?
			local men: number? = nil
			for _, buhin in buhinList do
				local x0, x1, z0, z1, y0, y1 = ShiroJama.hakoOf(buhin)
				if px > x0 + 0.2 and px < x1 - 0.2 and py > y0 + 0.2 and py < y1 - 0.2 then
					local z = if muki > 0 then z1 else z0
					if not men or (z - men) * muki > 0 then
						men = z
					end
				end
			end
			return men
		end
		local group = `Sasari{bango + 1}`
		local from = #k.list + 1
		local ok = ShiroJama.tameshi(jama, k, group, function()
			local w = D.wakuOf(k, group, 0, 0, 0)
			for index = 1, O.KABE_HON do
				local u = x + ((index * 0.618) % 1 - 0.5) * 2 * O.KABE_YOKO
				local y1 = y + ((index * 0.382) % 1 - 0.5) * 2 * O.KABE_TATE
				local men = menOf(u, y1)
				if men then
					local saki = O.KABE_DERU
					Sasarimono.kabeYa(
						w,
						u,
						y1,
						men - muki * O.KABE_NE,
						(index % 3 - 1) * 0.4,
						-0.5 - 0.2 * (index % 2),
						muki * (O.KABE_NE + saki)
					)
				end
			end
		end, function(from2: number): boolean
			local n = #k.list - from2 + 1
			if n < 2 or tsukatta + n > hyo.yosan then
				return false
			end
			for index = from2, #k.list do
				local _, _, _, _, y0 = ShiroJama.hakoOf(k.list[index])
				if y0 < O.TOBIRA then
					return false
				end
			end
			return true
		end)
		if ok then
			bango += 1
			kazoeru(basho, from)
		end
		return ok
	end

	-- 門ごと（門の壁の矢 → 門の前）
	for _, mon in k.monList do
		if not shutsugeki then
			break
		end
		local muki = if shutsugeki.z > mon.z then 1 else -1
		local fukasa = fukasaOf(mon.z + muki * O.MAE[1])
		local nokori = atai(hyo.kabe, fukasa)
		for index, dx in O.KABE_X do
			if nokori <= 0 then
				break
			end
			local y = O.KABE_Y[(index - 1) % #O.KABE_Y + 1]
			if kabeOku(mon, muki, `Kabe{fukasa}`, mon.x + dx, y) then
				nokori -= 1
			end
		end
		nokori = atai(hyo.monMae, fukasa)
		for _, mae in O.MAE do
			for _, yoko in O.MAE_YOKO do
				for _, gawa in { -1, 1 } do
					if nokori > 0 and jimenOku(`MonMae{fukasa}`, mon.x + gawa * yoko, mon.z + muki * mae, 0, -muki) then
						nokori -= 1
					end
				end
			end
		end
	end

	-- 道の端（道筋に沿って、深さごとの間隔で左右を替えながら。置けなければ 3 ずつ先へ 4 回まで）
	local gawaBango = 0
	for _, suji in k.suji do
		local ayumi = D.ayumu(suji.ten, 1)
		local index = 1
		while index <= #ayumi do
			local s = ayumi[index]
			local fukasa = fukasaOf(s.z)
			local kankaku = atai(hyo.michi, fukasa)
			if kankaku <= 0 then
				index += 1
				continue
			end
			local oita = false
			for zure = 0, 4 do
				local t = ayumi[index + zure * 3]
				if not t then
					break
				end
				gawaBango += 1
				for _, gawa in if gawaBango % 2 == 0 then { 1, -1 } else { -1, 1 } do
					local nx, nz = -t.dz * gawa, t.dx * gawa
					if jimenOku(`Michi{fukasaOf(t.z)}`, t.x + nx * O.HANARE, t.z + nz * O.HANARE, -nx, -nz) then
						oita = true
						index += zure * 3
						break
					end
				end
				if oita then
					break
				end
			end
			index += if oita then kankaku else math.max(1, math.floor(kankaku / 4))
		end
	end
	return uchiwake
end

return Sasarimono
