--!strict
-- 山のステージの遠景の部品の並びの計算（#592。伊賀4 の Iga4Enkei.luau（#401）から分けた）。new にステージの設定表（層の色・
-- 山並みの列・裾と、地形の設定表）を渡すと、その設定で部品を並べる関数の表を返す。区画のフォルダの下の Model 1 つ（MODEL）に
-- まとめ、Persistent で読み込む。Roblox に依存しない（組む時だけ、呼ぶ側が Roblox の型を渡す）。今使うのは伊賀4（Iga4Enkei.luau）
-- と甲賀1（Koga1Enkei.luau）。
--
-- 何を置くか: 山並みの身代わりと、地形の下の下地（地形の読み込みは操作キャラから 1024 までで、その先の山が欠けるため）
-- - 身代わり（NAMI の列）は、角を上へ回した塊（Part の箱を yaw・pitch・roll で回す）を重ねて、ぎざぎざの稜線を作る。なめらかな
--   丸い体や平らな板に見せない（#350・#401）
-- - 層（SO）は 3 つ。遠い層ほど霧の奥の色へ寄せて、明るく・彩度を低くする（空気遠近）
--   - Mae（手前）・Naka（中）は、稜線の真下の地形の中に埋める。地形が読み込まれていない遠くからも霞んだ稜線が見え、近づいて
--     地形が読み込まれると、塊は地形の中に隠れる（どこも地形の上面より UMERU 以上低い）。置く場所と高さは、地形の高さの
--     図から組む時に決めるので、地形の版が変わっても地形から出ない
--   - Oku（奥）は、地形の範囲の外に立つ、もう一段高い山並み。足もとは地形の底より下まで下ろす
--   - 裾（FUMOTO）: 角を上にした塊の下の角が浮いて見えないよう、峰の下を横たえた長い塊で埋める
-- - 下地（SHITAJI）: 区画の外の地形の範囲の下に敷く平らな板。地形が読み込まれていない所で、足もとが空に抜けない
--
-- 決まり: どの部品も区画の外。Mae・Naka・下地は地形の範囲の中、Oku は外。歩けない・当たりなし・影を落とさない（kumu が切る）

local Iga2ShinShiro = require("./Iga2ShinShiro")

local YamaEnkei = {}

-- 区画のフォルダの下に置く Model の名前
YamaEnkei.MODEL = "Enkei"
-- 埋める層の塊を、地形の上面からどれだけ下に埋めるか（地形は 4 のマスで描かれ、遠くでは粗い形になるので余裕を取る）
YamaEnkei.UMERU = 16
-- 塊の足もとの地形を読む間隔
YamaEnkei.KIZAMI = 8

export type So = "Mae" | "Naka" | "Oku"
-- 層。umeru は地形の中に埋めるか。katamuki は奥へ倒す角（模様の KATAMUKI）に掛ける倍率。mori・iwa は森と岩の色、zairyo は
-- その材質
export type SoDef = {
	umeru: boolean,
	katamuki: number,
	mori: { number },
	iwa: { number },
	zairyo: { mori: string, iwa: string },
}
-- 山並みの列。gawa は区画のどの側か（N・S・E・W）、kara〜made は縁に沿った位置の範囲（N・S は x、E・W は z。区画の
-- 中心から）で、kazu 個を並べる。haba・takasa・atsusa は塊の半分の大きさ（見る向きの横・縦・奥行き。模様の OOKISA を
-- 掛ける）。埋める層は sagasu（縁からの距離の範囲）で稜線を探して置き、奥の層は縁から kyori 先に、頂を itadaki の
-- 範囲の高さに置く
export type Nami = {
	so: So,
	gawa: string,
	kara: number,
	made: number,
	kazu: number,
	haba: number,
	takasa: number,
	atsusa: number,
	sagasu: { number }?,
	kyori: number?,
	itadaki: { number }?,
}

-- 塊ごとに変える模様（並びの通し番号で順に引く。乱数は使わない）。KAITEN は見る向きの面の中で回す角（度。角が上に
-- 来て、左右の斜面が KAITEN と 90 - KAITEN の傾きになる）、KATAMUKI は奥へ倒す角（度。面の向きが変わって陰が付く）、
-- YURE は向きのずれ（度）、OOKISA は大きさの倍率、ZURE は縁に沿った位置のずれ（列の間隔に掛ける）、TAKASA は奥の層の
-- 頂の高さ（itadaki の範囲の中の割合）、OKU_ZURE は奥の層の縁からの距離のずれ
YamaEnkei.MOYO = {
	KAITEN = { 38, 57, 44, 63, 33, 51, 41, 60, 35, 54, 47 },
	KATAMUKI = { 30, -26, 36, -22, 28, -34, 24, -30 },
	YURE = { 0, 9, -7, 13, -11, 5, -4 },
	OOKISA = { 1, 0.84, 1.12, 0.9, 1.16, 0.8, 1.06, 0.94 },
	ZURE = { 0, 0.28, -0.22, 0.12, -0.3, 0.2, -0.1 },
	TAKASA = { 0.55, 1, 0.3, 0.8, 0.45, 0.95, 0.15, 0.7, 0.4, 0.85 },
	OKU_ZURE = { 0, 70, -40, 110, 30, -20, 90 },
	-- 埋める裾の 1 本ごとに、見る向きの面の中で傾ける角（度。大きさだけを使い、向きは組む時に地形から決める）
	SUSO_KATAMUKI = { 5, 4, 6, 5 },
}
-- 埋める層の頂を探す時に、縁に沿って動かす幅（列の間隔に掛ける。両側へ）
YamaEnkei.SAGASU_YOKO = 0.2
-- 3 つに 1 つを岩の色にする
YamaEnkei.IWA_KANKAKU = 3

-- 裾（角を上にした塊は下の角も尖るので、低い所から見ると峰の間の下に空や下の角が抜ける。その下を、縁に沿って横たえた
-- 長い塊で埋める）。縁に沿った kara〜made を kazu 本で覆い、断面は正方形を 45 度回した菱形（半分の幅 futosa の辺）。
-- 奥の層の裾は、縁から kyori 先に、上の稜を高さ ue に置く。手前の層の裾（sagasu がある行）は、縁からの距離 sagasu の
-- 範囲で稜線（縁に沿った地形の高さの平均がいちばん高い所）を探し、手前の層の塊と同じく地形の中に埋める。手前の層の裾は
-- 1 本の長い稜だと上が平らな帯に見える（#401 の PM判断 2026-12-09 17:10）ので、短く分けて隣と SUSO_KASANE だけ重ね、
-- 長さ（模様の OOKISA）と小さな傾き（SUSO_KATAMUKI の大きさ。向きは地形の高い側の端を上げる）を 1 本ごとに変えて、
-- 地形に沿って段を付ける。峰の間の谷は、手前の層の小さな峰の列（NAMI）が角で崩す。部品の大きさの上限 2048 に収める
export type Fumoto = {
	gawa: string,
	kara: number,
	made: number,
	kazu: number,
	futosa: number,
	kyori: number?,
	ue: number?,
	sagasu: { number }?,
}
-- 埋める裾の 1 本の長さに足す、隣と重ねる長さ（縁に沿った間隔に掛ける。OOKISA のいちばん小さい倍率でも隙間が空かない）
YamaEnkei.SUSO_KASANE = 0.35
-- 側ごとの、見る向きの面の向き（yaw。塊のローカルの X が縁に沿う）
YamaEnkei.MUKI = { N = 0, S = 180, E = 90, W = -90 }

-- 下地（地形の範囲の下に敷く板）。地形の底（S.CHIKEI.HANI.soko）から上の面までの間と、厚み
YamaEnkei.SHITAJI = { shita = 1, atsusa = 4 }

export type Buhin = Iga2ShinShiro.Buhin

-- 地形の高さの図（<ステージ>Chikei.takasa と同じ形）
export type Takasa = (x: number, z: number) -> (number, number?)

-- ステージの設定。CHIKEI は地形の設定表（<ステージ>Chikei）、VERSION・MARK は Model に書く版と印の名前
export type Settei = {
	VERSION: string,
	MARK: string,
	SO: { [string]: SoDef },
	NAMI: { Nami },
	FUMOTO: { Fumoto },
	SHITAJI_IRO: { number },
	SHITAJI_ZAIRYO: string,
	CHIKEI: {
		HANI: { minX: number, maxX: number, minZ: number, maxZ: number, soko: number },
		KUKAKU: { sizeX: number, sizeZ: number },
		takasa: Takasa,
	},
}

local function round(value: number): number
	return math.floor(value * 1000 + 0.5) / 1000
end

local function hiku(list: { number }, n: number): number
	return list[(n - 1) % #list + 1]
end

-- 身代わりの塊（区画の中心からの x・z、中心の高さ y、大きさ sx・sy・sz、向き yaw・pitch・roll（度）、層と色の種類）
export type Karada = {
	so: So,
	gawa: string,
	iro: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	yaw: number,
	pitch: number,
	roll: number,
	-- 裾の塊か
	fumoto: boolean?,
}

-- 向きの行列（3 × 3。列がローカルの X・Y・Z の向き）。CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll) と同じ
local function kaitenOf(k: Karada): { number }
	local a, b, c = math.rad(k.yaw), math.rad(k.pitch), math.rad(k.roll)
	local ca, sa = math.cos(a), math.sin(a)
	local cb, sb = math.cos(b), math.sin(b)
	local cc, sc = math.cos(c), math.sin(c)
	return {
		ca * cc + sa * sb * sc,
		-ca * sc + sa * sb * cc,
		sa * cb,
		cb * sc,
		cb * cc,
		-sb,
		-sa * cc + ca * sb * sc,
		sa * sc + ca * sb * cc,
		ca * cb,
	}
end

-- Roblox の型（呼ぶ側が渡す）
export type Api = { Instance: any, Vector3: any, CFrame: any, Color3: any, Enum: any }

function YamaEnkei.new(S: Settei)
	local U = {}

	-- 塊を包む軸に平行な箱の、半分の大きさ（x・y・z）
	function U.hanbunOf(k: Karada): (number, number, number)
		local r = kaitenOf(k)
		local ex, ey, ez = k.sx / 2, k.sy / 2, k.sz / 2
		return math.abs(r[1]) * ex + math.abs(r[2]) * ey + math.abs(r[3]) * ez,
			math.abs(r[4]) * ex + math.abs(r[5]) * ey + math.abs(r[6]) * ez,
			math.abs(r[7]) * ex + math.abs(r[8]) * ey + math.abs(r[9]) * ez
	end

	-- 塊 k の、水平の点 (x, z) での上の面の高さ（真上から下ろした線が塊に入る所）。塊の外は nil
	function U.ueOf(k: Karada, x: number, z: number): number?
		local r = kaitenOf(k)
		local dx, dz = x - k.x, z - k.z
		-- ローカルの座標での線の始まり（高さは塊の中心）と向き（真上）
		local o = { r[1] * dx + r[7] * dz, r[2] * dx + r[8] * dz, r[3] * dx + r[9] * dz }
		local d = { r[4], r[5], r[6] }
		local e = { k.sx / 2, k.sy / 2, k.sz / 2 }
		local tmin, tmax = -math.huge, math.huge
		for i = 1, 3 do
			if math.abs(d[i]) < 1e-9 then
				if math.abs(o[i]) > e[i] then
					return nil
				end
			else
				local t1, t2 = (-e[i] - o[i]) / d[i], (e[i] - o[i]) / d[i]
				tmin = math.max(tmin, math.min(t1, t2))
				tmax = math.min(tmax, math.max(t1, t2))
			end
		end
		if tmin > tmax then
			return nil
		end
		return k.y + tmax
	end

	-- 塊の上の面を読む水平の点。足もとの箱を KIZAMI の間隔の格子で読み、上の面の折れ目（角と辺）は KIZAMI の半分の間隔で
	-- 読む（尖った頂と稜が、格子の間で地形から出ない）
	function U.tenOf(k: Karada): { { number } }
		local hx, _, hz = U.hanbunOf(k)
		local kizami = YamaEnkei.KIZAMI
		local list: { { number } } = {}
		local x = k.x - hx
		while x <= k.x + hx do
			local z = k.z - hz
			while z <= k.z + hz do
				table.insert(list, { x, z })
				z += kizami
			end
			x += kizami
		end
		-- 辺（12 本。ローカルの軸 i に沿い、ほかの 2 軸は ±）
		local r = kaitenOf(k)
		local e = { k.sx / 2, k.sy / 2, k.sz / 2 }
		for i = 1, 3 do
			local j, l = i % 3 + 1, (i + 1) % 3 + 1
			local kazu = math.ceil(e[i] * 2 / (kizami / 2))
			for _, sj in { -1, 1 } do
				for _, sl in { -1, 1 } do
					for step = 0, kazu do
						local p = { 0, 0, 0 }
						p[i] = -e[i] + e[i] * 2 * step / kazu
						p[j] = sj * e[j]
						p[l] = sl * e[l]
						table.insert(list, {
							k.x + r[1] * p[1] + r[2] * p[2] + r[3] * p[3],
							k.z + r[7] * p[1] + r[8] * p[2] + r[9] * p[3],
						})
					end
				end
			end
		end
		return list
	end

	-- 山並みの身代わりの塊の並び（列の順）。takasa は地形の高さの図（<ステージ>Chikei.takasa と同じ形の関数。検査が別の図を渡せる）。
	-- 埋める層は、縁に沿った位置で稜線（いちばん高い所）を探して塊の真ん中を置き、塊の足もとの地形を KIZAMI の間隔で読んで、
	-- どこも地形の上面より UMERU 低くなる高さまで沈める。奥の層は、縁から kyori 先に頂の高さを決めて置く
	function U.karadaOf(takasa: ((x: number, z: number) -> (number, number?))?): { Karada }
		local h = takasa or S.CHIKEI.takasa
		local hani = S.CHIKEI.HANI
		local hanX, hanZ = S.CHIKEI.KUKAKU.sizeX / 2, S.CHIKEI.KUKAKU.sizeZ / 2
		local kizami = YamaEnkei.KIZAMI
		local M = YamaEnkei.MOYO
		local list: { Karada } = {}
		-- 足もとの地形から、埋める塊の中心の高さを決める（中心の高さ 0 の時の上の面と、地形の上面の差のいちばん小さい所）
		local function umeruY(k: Karada): number
			k.y = 0
			local y = math.huge
			for _, ten in U.tenOf(k) do
				local ue = U.ueOf(k, ten[1], ten[2])
				if ue then
					y = math.min(y, h(ten[1], ten[2]) - YamaEnkei.UMERU - ue)
				end
			end
			return round(y)
		end
		local n = 0
		for _, nami in S.NAMI do
			local aida = if nami.kazu > 1 then (nami.made - nami.kara) / (nami.kazu - 1) else 0
			local tate = nami.gawa == "N" or nami.gawa == "S"
			for i = 1, nami.kazu do
				n += 1
				local f = hiku(M.OOKISA, n)
				local k: Karada = {
					so = nami.so,
					gawa = nami.gawa,
					iro = if n % YamaEnkei.IWA_KANKAKU == 0 then "iwa" else "mori",
					x = 0,
					y = 0,
					z = 0,
					sx = round(nami.haba * 2 * f),
					sy = round(nami.takasa * 2 * f),
					sz = round(nami.atsusa * 2 * f),
					yaw = YamaEnkei.MUKI[nami.gawa] + hiku(M.YURE, n),
					pitch = round(hiku(M.KATAMUKI, n) * S.SO[nami.so].katamuki),
					roll = hiku(M.KAITEN, n),
				}
				local ichi = nami.kara + (i - 1 + hiku(M.ZURE, n)) * aida
				local hx, hy, hz = U.hanbunOf(k)
				-- 縁からの距離 d の点（縁に沿った位置は ichi + yoko）
				local function tenOf(d: number, yoko: number?): (number, number)
					local e = ichi + (yoko or 0)
					if nami.gawa == "N" then
						return e, -hanZ - d
					elseif nami.gawa == "S" then
						return e, hanZ + d
					elseif nami.gawa == "W" then
						return -hanX - d, e
					end
					return hanX + d, e
				end
				if S.SO[nami.so].umeru then
					-- 稜線の上の頂を探す（塊が区画にかからない所から。縁に沿っても、列の間隔の SAGASU_YOKO の割合まで動かす）。
					-- 塊の頂を地形の頂に合わせると、斜面が鞍部へ下りて、塊が深く沈まない
					local sagasu = nami.sagasu :: { number }
					local d0 = math.max(sagasu[1], (if tate then hz else hx) + 4)
					local haba = math.floor(aida * YamaEnkei.SAGASU_YOKO / 8) * 8
					local cx, cz = tenOf(d0)
					local itadaki = -math.huge
					for yoko = -haba, haba, 8 do
						local d = d0
						while d <= sagasu[2] do
							local x, z = tenOf(d, yoko)
							local t = h(x, z)
							if t > itadaki then
								itadaki, cx, cz = t, x, z
							end
							d += 8
						end
					end
					-- 塊を地形の範囲の中に収める
					cx = math.clamp(cx, hani.minX + hx + kizami, hani.maxX - hx - kizami)
					cz = math.clamp(cz, hani.minZ + hz + kizami, hani.maxZ - hz - kizami)
					k.x, k.z = round(cx), round(cz)
					k.y = umeruY(k)
				else
					local itadaki = nami.itadaki :: { number }
					local cx, cz = tenOf((nami.kyori :: number) + hiku(M.OKU_ZURE, n))
					k.x, k.z = round(cx), round(cz)
					k.y = round(itadaki[1] + (itadaki[2] - itadaki[1]) * hiku(M.TAKASA, n) - hy)
				end
				table.insert(list, k)
			end
		end
		-- 裾
		local suso = 0
		for _, fumoto in S.FUMOTO do
			local nagasa = (fumoto.made - fumoto.kara) / fumoto.kazu
			local tate = fumoto.gawa == "N" or fumoto.gawa == "S"
			local fugo = if fumoto.gawa == "N" or fumoto.gawa == "W" then -1 else 1
			-- 縁から d、縁に沿った位置 ichi の点
			local function tenOf(d: number, ichi: number): (number, number)
				if tate then
					return ichi, fugo * (hanZ + d)
				end
				return fugo * (hanX + d), ichi
			end
			local umeruKa = fumoto.sagasu ~= nil
			for i = 1, fumoto.kazu do
				local ichi = fumoto.kara + (i - 0.5) * nagasa
				local d = fumoto.kyori or 0
				if fumoto.sagasu then
					-- 縁に沿った地形の高さの平均がいちばん高い距離
					local best = -math.huge
					local dd = fumoto.sagasu[1]
					while dd <= fumoto.sagasu[2] do
						local wa, kazu = 0, 0
						local yoko = fumoto.kara + (i - 1) * nagasa
						while yoko <= fumoto.kara + i * nagasa do
							local x, z = tenOf(dd, yoko)
							wa += h(x, z)
							kazu += 1
							yoko += 32
						end
						if wa / kazu > best then
							best, d = wa / kazu, dd
						end
						dd += 8
					end
				end
				local x, z = tenOf(d, ichi)
				-- 埋める裾は、長さと傾きを 1 本ごとに変える
				local sx, roll = nagasa, 0
				if umeruKa then
					suso += 1
					sx = nagasa * (1 + YamaEnkei.SUSO_KASANE) * hiku(M.OOKISA, suso)
					roll = hiku(M.SUSO_KATAMUKI, suso)
				end
				local k: Karada = {
					so = if umeruKa then "Mae" else "Oku",
					gawa = fumoto.gawa,
					iro = "mori",
					x = round(x),
					y = 0,
					z = round(z),
					sx = round(sx),
					sy = fumoto.futosa * 2,
					sz = fumoto.futosa * 2,
					yaw = YamaEnkei.MUKI[fumoto.gawa],
					pitch = 45,
					roll = roll,
					fumoto = true,
				}
				if umeruKa then
					-- 傾けた塊を地形の範囲の中に収める。傾ける向きは、沈みが浅いほう（地形の高い側の端を上げる）
					local hx, _, hz = U.hanbunOf(k)
					k.x = round(math.clamp(k.x, hani.minX + hx + kizami, hani.maxX - hx - kizami))
					k.z = round(math.clamp(k.z, hani.minZ + hz + kizami, hani.maxZ - hz - kizami))
					local ue = umeruY(k)
					k.roll = -roll
					local gyaku = umeruY(k)
					if gyaku > ue then
						k.y = gyaku
					else
						k.roll, k.y = roll, ue
					end
				else
					k.y = round((fumoto.ue :: number) - fumoto.futosa * math.sqrt(2))
				end
				table.insert(list, k)
			end
		end
		return list
	end

	-- 部品の並びを組む（Roblox に依存しない。位置は区画の中心からの x・z と、床の上の面からの高さ y）。takasa は地形の高さの図
	-- （省くと <ステージ>Chikei.takasa。地形を段の倍率を変えて描く時は、道具がその図を渡す）
	function U.buhinOf(takasa: ((x: number, z: number) -> (number, number?))?): { Buhin }
		local list: { Buhin } = {}
		local kazu: { [string]: number } = {}
		local function oku(name: string, buhin: Buhin)
			local n = (kazu[name] or 0) + 1
			kazu[name] = n
			buhin.name = if n > 1 then `{name}{n}` else name
			table.insert(list, buhin)
		end

		-- 山並みの身代わり（名前は Yama + 層 + 側）
		for _, k in U.karadaOf(takasa) do
			local so = S.SO[k.so]
			oku(if k.fumoto then `Fumoto{k.gawa}` else `Yama{k.so}{k.gawa}`, {
				group = YamaEnkei.MODEL,
				name = "",
				x = k.x,
				y = k.y,
				z = k.z,
				sx = k.sx,
				sy = k.sy,
				sz = k.sz,
				yaw = k.yaw,
				pitch = k.pitch,
				roll = k.roll,
				color = so[k.iro],
				material = so.zairyo[k.iro],
			})
		end

		-- 下地。区画のまわりの地形の範囲を、北・南（東西に 2 枚ずつ。部品の大きさの上限 2048 に収める）と東・西の帯で覆う
		local hani = S.CHIKEI.HANI
		local hanX, hanZ = S.CHIKEI.KUKAKU.sizeX / 2, S.CHIKEI.KUKAKU.sizeZ / 2
		local s = YamaEnkei.SHITAJI
		local y = hani.soko - s.shita - s.atsusa / 2
		local function ita(name: string, x0: number, x1: number, z0: number, z1: number)
			oku(name, {
				group = YamaEnkei.MODEL,
				name = "",
				x = round((x0 + x1) / 2),
				y = round(y),
				z = round((z0 + z1) / 2),
				sx = round(x1 - x0),
				sy = s.atsusa,
				sz = round(z1 - z0),
				yaw = 0,
				color = S.SHITAJI_IRO,
				material = S.SHITAJI_ZAIRYO,
			})
		end
		ita("ShitajiN", hani.minX, 0, hani.minZ, -hanZ)
		ita("ShitajiN", 0, hani.maxX, hani.minZ, -hanZ)
		ita("ShitajiS", hani.minX, 0, hanZ, hani.maxZ)
		ita("ShitajiS", 0, hani.maxX, hanZ, hani.maxZ)
		ita("ShitajiW", hani.minX, -hanX, -hanZ, hanZ)
		ita("ShitajiE", hanX, hani.maxX, -hanZ, hanZ)
		return list
	end

	-- 遠景を親なしの Model で組む（口は Iga3Enkei.kumu と同じ）。chushin は区画の中心（ワールド）、streaming は読み込み方
	-- （"Persistent"・"LevelOfDetail"・"Atomic"。山並みの身代わりは読み込みの外から見せる物なので、Persistent で置く）。
	-- 部品の数も返す。どの部品も見た目だけで、影を落とさない。向きは Iga2ShinShiroKumitate と同じ
	-- CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll)。takasa は地形の高さの図（省くと <ステージ>Chikei.takasa）
	function U.kumu(
		api: Api,
		chushin: { x: number, z: number },
		streaming: string,
		takasa: ((x: number, z: number) -> (number, number?))?
	): (any, number)
		local Enum = api.Enum
		local model = api.Instance.new("Model")
		model.Name = YamaEnkei.MODEL
		model:SetAttribute(S.MARK, S.VERSION)
		model:SetAttribute("Streaming", streaming)
		model.ModelStreamingMode = if streaming == "Persistent"
			then Enum.ModelStreamingMode.Persistent
			else Enum.ModelStreamingMode.Atomic
		if streaming == "LevelOfDetail" then
			model.LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh
		end
		local kazu = 0
		for _, buhin in U.buhinOf(takasa) do
			local part = api.Instance.new("Part")
			part.Name = buhin.name
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
			part.Size = api.Vector3.new(buhin.sx, buhin.sy, buhin.sz)
			part.CFrame = api.CFrame.new(chushin.x + buhin.x, buhin.y, chushin.z + buhin.z)
				* api.CFrame.Angles(0, math.rad(buhin.yaw), 0)
				* api.CFrame.Angles(math.rad(buhin.pitch or 0), 0, math.rad(buhin.roll or 0))
			part.Color = api.Color3.fromRGB(buhin.color[1], buhin.color[2], buhin.color[3])
			part.Material = (Enum.Material :: any)[buhin.material]
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
			part.Parent = model
			kazu += 1
		end
		model:SetAttribute("Kazu", kazu)
		return model, kazu
	end

	return U
end

return YamaEnkei
