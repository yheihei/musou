--!strict
-- 山のステージの、区画の中にも地形を描く高さの図の計算（#592。伊賀4 の Iga4Chikei.luau（#400）から分けた）。Roblox に依存
-- しない。new にステージの設定表（範囲・拠点の台・門・道・沢・山肌の数と、山の形・材質・木の種類を決める関数）を渡すと、その
-- 設定で計算する関数の表を返す。覚えておく高さ（キャッシュ）は設定ごとに別。今使うのは伊賀4（Iga4Chikei.luau）と甲賀1
-- （Koga1Chikei.luau）。描き方と林の組み立ては Chikei.luau・Hayashi.luau、プレースへ描くのは道具（tools/place/<ステージ>_keshiki.luau。
-- 中身は KeshikiDogu.luau）。ゲームは使わない。
--
-- 高さの決め方（x は東、z は南が +。区画の中心からのローカル座標。区画の床の上の面が 0）
-- - 歩く面: 拠点の台（範囲と、その外へ DAI_YOYU。平ら）・つながりの道（折れ線の左右 MICHI_HABA。横は平らで、縦は台と台の
--   間をまっすぐ登る。傾きは KATAMUKI_MAX まで）・門の線の帯（門の壁の下。壁は門ごとに 1 つの高さの板なので、線に沿って
--   平ら。obi を持つ門は、歩く帯を口のまわりだけにして、その外は高さの留めにする）・平らな所（HIRABA）。間の地面は、近い
--   歩く面の高さを距離の重みでならした面（narasu）
-- - 山肌: 歩く面から YAMA_KARA 離れると立ち上がる。高さの上限はステージの yamaHaba。高い山ほど裾を広く取る
-- - 区画の外: 縁の高さを平野の高さへ戻しながら、ステージの sotoOf の山並みを立ち上げる
-- - 門の壁と外周の壁は、地形が高い所では埋まるか下が空く。道具が同じ所に見えない壁を置いて塞ぐ（kabeOf・sotoKabeOf）

local Chika = require("./Chika")
local Hayashi = require("./Hayashi")
local Mon = require("./Mon")

local YamaChikei = {}

-- 拠点の台（位置と範囲は配置の構成の写し）。takasa は台の高さ
export type Dai = { id: string, x: number, z: number, sizeX: number, sizeZ: number, takasa: number }
-- 門（位置と幅・向き tate・壁の範囲 kabeHani は配置の構成の写し。Mon.Kuchi）。takasa は口の地面の高さ（門の壁の床）。obi は、門の
-- 線の帯のうち歩く面にする東西の範囲（区画の中心からの x。省くと区画の縁の手前 OBI_HASHI まで全部）。その外の帯は、壁の下が
-- 空かないよう高さを口に留めるだけで、山肌はその上にも立ち上がる。帯は壁の範囲（kabeHani）の中だけに敷く。
-- 東西に抜ける門（tate）は、x と z を入れ替えて読む（obi は区画の中心からの z）
export type MonDan = {
	id: string,
	x: number,
	z: number,
	haba: number,
	takasa: number,
	obi: { number }?,
	tate: boolean?,
	kabeHani: Mon.KabeHani?,
}
-- つながり（拠点の並びと経由点は配置の構成の写し）。mon はくぐる門。keiyu の takasa は経由点の高さ。tochu は道の途中の
-- 高さ（s は a の中心からの道のり）
export type Tsunagari = {
	a: string,
	b: string,
	mon: string?,
	keiyu: { { x: number, z: number, takasa: number } }?,
	tochu: { { s: number, takasa: number } }?,
}
-- 鉄砲の陰になる物の置き場所。yaw は長い辺の向き（北から東回りの度）。Dorui は地形の盛り土、Takezaba は道具が置く部品
export type Okimono = { kind: string, x: number, z: number, yaw: number, nagasa: number }
-- 沢。soko は底の半分の幅、kishi は岸までの半分の幅、fukasa は岸からの底の深さ、mizu は岸から水面までの深さ、haba は水面の
-- 部品の幅。hani の外は沢から遠いとみなす（読む数を減らす）。点の takasa は岸の高さ（どの点にも書くと、沢は坂に沿って
-- 流れ、水面の板も傾ける。省くと岸は平野の高さ HEIYA で、水面は 1 つの高さ）。soto を true にすると、区画の外の点も同じ形に
-- 掘り、岸に木を植えない（区画をまたいで流れる川。#659。省くと、掘った溝は区画の縁から先で平らに戻る）
export type Sawa = {
	ten: { { x: number, z: number, takasa: number? } },
	soko: number,
	kishi: number,
	fukasa: number,
	mizu: number,
	haba: number,
	atsumi: number,
	hani: { x0: number, x1: number, z0: number, z1: number },
	soto: boolean?,
}
-- 高さを留める線の点（takasa は、線のどの点にも書くと点ごとの高さ。省くと平野の高さ）
export type TomeTen = { x: number, z: number, takasa: number? }
export type Hani = { minX: number, maxX: number, minZ: number, maxZ: number, soko: number }

-- 門の壁の四角（U.kabeOf）。yuka は口の地面の高さ、tate は門の向き
export type Kabe = {
	mon: string,
	x: number,
	z: number,
	sizeX: number,
	sizeZ: number,
	yuka: number,
	tate: boolean?,
}
-- 見えない壁を足す四角（真ん中と大きさ。省ける表 TASU_KABE の 1 行。置くのは KeshikiDogu.buildKabe）。shita は壁の下の端の y
-- （省くと MIENAI_KABE の shita。門の扉の上だけを塞ぎ、口は空けておく時に書く。#677）
export type TasuKabe = { name: string, x: number, z: number, sizeX: number, sizeZ: number, shita: number? }

-- ステージの設定。値の意味は Iga4Chikei.luau の同じ名前の欄
export type Settei = {
	VERSION: string,
	MARK: string,
	CENTER: { x: number, z: number },
	KUKAKU: { sizeX: number, sizeZ: number },
	HANI: Hani,
	HEIYA: number,
	DAN_BAIRITSU: number,
	DAI_YOYU: number,
	MICHI_HABA: number,
	MON_OKU: number,
	NARASU: number,
	YAMA_KARA: number,
	YAMA_MADE: number,
	YAMA_KATAMUKI: number,
	YAMA_HANARE: { { x0: number, x1: number, z0: number, z1: number, hashi: number, kara: number, katamuki: number } },
	KABE: { atsusa: number, takasa: number, shizumi: number },
	TASU_KABE: { TasuKabe }?,
	KYOTEN: { Dai },
	MON: { MonDan },
	OBI_NOBASU: number,
	OBI_HANASU: number,
	OBI_HASHI: number,
	TSUNAGARI: { Tsunagari },
	HIRABA: { { name: string, x0: number, x1: number, z0: number, z1: number, takasa: number } },
	FUCHI: { { TomeTen } },
	FUCHI_HANASU: number,
	SAWA: Sawa,
	DORUI: { takasa: number, kata: number, suso: number },
	OKIMONO: { Okimono },
	IWA: { zenbu: number, majiru: number, sukoshi: number },
	KI_KAZU: { [string]: number },
	KI_NAKA: { [string]: number },
	KI_TAKASA_MAX: number,
	MORI_YOYU: number,
	-- 道の坂を、道の幅ぜんぶが台を出た所から始めるか（省くと、道の真ん中が台を出た所から。台を斜めに出る道で、台の縁に
	-- 段ができない）
	MICHI_ZENHABA: boolean?,
	-- 描く時に高さから引く値（共通の描き方 Chikei.chunkOf の面は、渡した高さより 2 高く出る。省くと引かない）
	MEN_ZURE: number?,
	-- 区画の中の山肌の高さの上限（歩く面から十分に離れた所で、ならした面からこれだけ立ち上がる）
	yamaHaba: (x: number, z: number) -> number,
	-- 区画の外の山並みの高さ
	sotoOf: (x: number, z: number) -> number,
	-- 地形の上面の材質（Chikei.IRO の表の名前）
	zairyo: (x: number, z: number, h: number, katamuki: number, mizu: number?) -> string,
	-- 木の種類（Hayashi.MoriDef の erabu）
	erabu: (x: number, z: number, d: number, roll: number) -> string?,
	-- 道と広場の縁の土手の高さ（ならした面から。#710）。e は歩く面からの距離。山肌と高い方を取る。省くと土手は無い
	dote: ((x: number, z: number, e: number) -> number)?,
	-- 地下の通り道（Haichi の欄 chika。地形を掘る時だけ使い、高さの図には入れない。#710）。省くと無し
	CHIKA: { Chika.Ichi }?,
}

local nameraka = Hayashi.nameraka

-- 釣り鐘の形の峰（真ん中 c、裾までの半分の幅 w）
local function mine(d: number, c: number, w: number): number
	local t = (d - c) / w
	if math.abs(t) >= 1 then
		return 0
	end
	local u = 1 - t * t
	return u * u
end

-- 丸い丘（真ん中 cx・cz、裾までの半径 r）
local function maru(x: number, z: number, cx: number, cz: number, r: number): number
	return mine(math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2), 0, r)
end

----------------------------------------------------------------------------------------------------------------------
-- 折れ線

type Ten = { x: number, z: number, s: number }

-- 折れ線の点に、始めからの道のり s を付ける
local function senOf(ten: { { x: number, z: number } }): { Ten }
	local list: { Ten } = {}
	local s = 0
	for index, p in ten do
		if index > 1 then
			local q = ten[index - 1]
			s += math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2)
		end
		table.insert(list, { x = p.x, z = p.z, s = s })
	end
	return list
end

-- 点から折れ線までの距離と、いちばん近い所の道のり
local function senKyori(sen: { Ten }, x: number, z: number): (number, number)
	local best, bestS = math.huge, 0
	for index = 1, #sen - 1 do
		local a, b = sen[index], sen[index + 1]
		local ax, az = b.x - a.x, b.z - a.z
		local nagasa = b.s - a.s
		local t = if nagasa > 0 then math.clamp(((x - a.x) * ax + (z - a.z) * az) / (nagasa * nagasa), 0, 1) else 0
		local dx, dz = x - (a.x + ax * t), z - (a.z + az * t)
		local d = dx * dx + dz * dz
		if d < best then
			best, bestS = d, a.s + nagasa * t
		end
	end
	return math.sqrt(best), bestS
end

-- 折れ線の道のり s の点
local function senTen(sen: { Ten }, s: number): (number, number)
	for index = 1, #sen - 1 do
		local a, b = sen[index], sen[index + 1]
		if s <= b.s or index == #sen - 1 then
			local t = if b.s > a.s then math.clamp((s - a.s) / (b.s - a.s), 0, 1) else 0
			return a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t
		end
	end
	return sen[1].x, sen[1].z
end

----------------------------------------------------------------------------------------------------------------------
-- 歩く面（台・道・門の線の帯・持ち場・平野の縁）

-- 歩く面 1 つ。箱（x0〜z1。t は高さ）か、折れ線（sen。左右 haba の中が面で、高さは道のりごとの dan をまっすぐ結ぶ）
export type Tokoro = {
	shurui: string,
	name: string,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	t: number,
	haba: number,
	sen: { Ten }?,
	dan: { { s: number, t: number } }?,
}

-- 道のり s の高さ（dan をまっすぐ結ぶ）
local function danOf(dan: { { s: number, t: number } }, s: number): number
	if s <= dan[1].s then
		return dan[1].t
	end
	for index = 2, #dan do
		local p, q = dan[index - 1], dan[index]
		if s <= q.s then
			return if q.s > p.s then p.t + (q.t - p.t) * (s - p.s) / (q.s - p.s) else q.t
		end
	end
	return dan[#dan].t
end

-- 点から歩く面 tokoro までの距離（面の中は 0）と、その面のいちばん近い所の高さ。箱で届かない（距離が todoku 以上）なら nil
local function tokoroKyori(tokoro: Tokoro, x: number, z: number, todoku: number): (number?, number)
	local bx = math.max(tokoro.x0 - x, x - tokoro.x1, 0)
	local bz = math.max(tokoro.z0 - z, z - tokoro.z1, 0)
	if bx >= todoku or bz >= todoku then
		return nil, 0
	end
	local sen = tokoro.sen
	if sen then
		local d, s = senKyori(sen, x, z)
		return math.max(d - tokoro.haba, 0), danOf(tokoro.dan :: { { s: number, t: number } }, s)
	end
	return math.sqrt(bx * bx + bz * bz), tokoro.t
end

-- 高さを留めるだけで、歩く面に数えない面か（平野の縁の留めと、門の線の帯の外の留め）
local function tomeKa(shurui: string): boolean
	return shurui == "Fuchi" or shurui == "ObiTome"
end

-- 置き物 okimono の長い辺に沿った位置 u と、横の位置 v
local function okimonoZahyo(okimono: Okimono, x: number, z: number): (number, number)
	local rad = math.rad(okimono.yaw)
	-- 長い辺の向き（北から東回り。北は -Z）
	local fx, fz = math.sin(rad), -math.cos(rad)
	local dx, dz = x - okimono.x, z - okimono.z
	return dx * fx + dz * fz, dx * fz - dz * fx
end

export type Mihari = {
	-- 拠点の範囲・持ち場の中の、台の高さからのずれの最大
	daiZure: number,
	-- つながりの道の真ん中の、縦の傾きの最大（2 刻み）と、その道の名前
	michiKatamuki: number,
	michiNamae: string,
	-- 道の真ん中と、左右 MICHI_HABA - 2 の所の高さの差の最大
	michiYoko: number,
	-- 門の口（幅と、線の前後 MON_OKU - 2）の中の、口の高さからのずれの最大
	monZure: number,
	-- 門の壁の四角の下（壁の真ん中の線。2 刻み）の、地形が壁の下の端（口の高さ - shizumi）より低い深さの最大
	kabeSukima: number,
	-- 竹束・土塁・沢が歩く面（台・道・門の線の帯・持ち場）から離れている距離の最小
	okimonoHanare: number,
	sawaHanare: number,
	-- 区画の中のいちばん高い所
	ue: number,
	-- 歩く面どうしが重なる所（4 刻み）の、面の高さの食い違いの最大
	kasanari: number,
	-- 平野の縁の留め（4 刻みの点）のうち、平野の高さでない歩く面にいちばん近い点の、その面までの距離
	fuchiHanare: number,
}

-- 沢の水面の部品 1 枚。x・z は真ん中、y は真ん中の上の面、yaw は長い辺の向き（北から東回りの度）、pitch は長い辺の先が
-- 上がる角（度。平らな沢は 0）
export type MizuIta = { x: number, z: number, y: number, yaw: number, pitch: number, nagasa: number, haba: number }

-- 坂に沿う沢の水面の板 1 枚の長さの上限
YamaChikei.SAWA_ITA = 24

YamaChikei.mine = mine
YamaChikei.maru = maru

----------------------------------------------------------------------------------------------------------------------
-- 設定 S で計算する関数の表。S の関数の欄（yamaHaba・sotoOf・zairyo・erabu）は、呼ばれる時に読む（作った後に入れてよい）

function YamaChikei.new(S: Settei)
	local U = {}

	local function hanOf(): (number, number)
		return S.KUKAKU.sizeX / 2, S.KUKAKU.sizeZ / 2
	end

	-- 区画の中か
	function U.naka(x: number, z: number): boolean
		local hanX, hanZ = hanOf()
		return math.abs(x) <= hanX and math.abs(z) <= hanZ
	end

	-- 区画の縁からの距離（中なら 0）
	function U.kyori(x: number, z: number): number
		local hanX, hanZ = hanOf()
		local dx = math.max(math.abs(x) - hanX, 0)
		local dz = math.max(math.abs(z) - hanZ, 0)
		return math.sqrt(dx * dx + dz * dz)
	end

	local function kyotenOf(id: string): Dai
		for _, dai in S.KYOTEN do
			if dai.id == id then
				return dai
			end
		end
		error(`拠点 {id} は無い`)
	end

	local function monOf(id: string): MonDan
		for _, mon in S.MON do
			if mon.id == id then
				return mon
			end
		end
		error(`門 {id} は無い`)
	end

	-- 拠点の台の箱（範囲の外へ DAI_YOYU）
	local function daiHakoOf(dai: Dai): (number, number, number, number)
		local yoyu = S.DAI_YOYU
		return dai.x - dai.sizeX / 2 - yoyu,
			dai.x + dai.sizeX / 2 + yoyu,
			dai.z - dai.sizeZ / 2 - yoyu,
			dai.z + dai.sizeZ / 2 + yoyu
	end

	-- 門の計算（Mon.luau）へ渡す区画の大きさ
	local kukaku: Mon.Kukaku = { kukakuSizeX = S.KUKAKU.sizeX, kukakuSizeZ = S.KUKAKU.sizeZ }

	-- 同じ線で門 mon の西・東（tate の門は北・南）に隣り合う門（無ければ nil）
	local function tonariOf(mon: MonDan): (MonDan?, MonDan?)
		local sou = Mon.kyokuOf(mon, mon.x, mon.z)
		local nishi: MonDan?, nishiSou = nil, -math.huge
		local higashi: MonDan?, higashiSou = nil, math.huge
		for _, tonari in S.MON do
			if Mon.onajiSen(mon, tonari) then
				local tonariSou = Mon.kyokuOf(tonari, tonari.x, tonari.z)
				if tonariSou < sou and tonariSou > nishiSou then
					nishi, nishiSou = tonari, tonariSou
				elseif tonariSou > sou and tonariSou < higashiSou then
					higashi, higashiSou = tonari, tonariSou
				end
			end
		end
		return nishi, higashi
	end

	-- 段の高さ t を倍率 k で縮めた高さ
	local function danTakasa(t: number, k: number): number
		return S.HEIYA + (t - S.HEIYA) * k
	end

	-- つながり 1 本の折れ線と、道のりごとの高さ（台を出る所・経由点・門の線の前後・台へ入る所）
	local function michiOf(tsunagari: Tsunagari, k: number): ({ Ten }, { { s: number, t: number } })
		local a, b = kyotenOf(tsunagari.a), kyotenOf(tsunagari.b)
		local ten: { { x: number, z: number } } = { { x = a.x, z = a.z } }
		for _, p in tsunagari.keiyu or {} do
			table.insert(ten, { x = p.x, z = p.z })
		end
		table.insert(ten, { x = b.x, z = b.z })
		local sen = senOf(ten)
		local zenbu = sen[#sen].s
		local dan: { { s: number, t: number } } = {}
		-- 台を出る所・入る所（0.5 刻みでたどる）
		local function fuchi(dai: Dai, kara: number, muki: number): number
			local x0, x1, z0, z1 = daiHakoOf(dai)
			local s = kara
			while s >= 0 and s <= zenbu do
				local x, z = senTen(sen, s)
				local deta = x < x0 or x > x1 or z < z0 or z > z1
				if deta and S.MICHI_ZENHABA then
					-- 道の左右の端も台を出ているか（進む向きに直角の幅。台のほかの辺に沿ってはみ出す側は、出ているとみなす）
					local ax, az = senTen(sen, math.max(s - 0.5, 0))
					local bx, bz = senTen(sen, math.min(s + 0.5, zenbu))
					local nagasa = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
					local yx, yz = -(bz - az) / nagasa * S.MICHI_HABA, (bx - ax) / nagasa * S.MICHI_HABA
					for _, gawa in { -1, 1 } do
						local ex, ez = x + yx * gawa, z + yz * gawa
						deta = deta and (ex < x0 or ex > x1 or ez < z0 or ez > z1)
					end
				end
				if deta then
					-- 台の中の最後の点（坂は台の縁の内から始まる）
					return s - muki * 0.5
				end
				s += muki * 0.5
			end
			return math.clamp(s, 0, zenbu)
		end
		table.insert(dan, { s = fuchi(a, 0, 1), t = danTakasa(a.takasa, k) })
		-- 経由点（折れる所）は、前後 MICHI_HABA + 2 を同じ高さにする（曲がり角の内と外で高さが違わない）
		for index, p in tsunagari.keiyu or {} do
			local s = sen[index + 1].s
			local t = danTakasa(p.takasa, k)
			table.insert(dan, { s = s - S.MICHI_HABA - 2, t = t })
			table.insert(dan, { s = s + S.MICHI_HABA + 2, t = t })
		end
		for _, p in tsunagari.tochu or {} do
			table.insert(dan, { s = p.s, t = danTakasa(p.takasa, k) })
		end
		if tsunagari.mon then
			local mon = monOf(tsunagari.mon)
			local _, monSen = Mon.kyokuOf(mon, mon.x, mon.z)
			-- 門の線をまたぐ所の道のり
			for index = 1, #sen - 1 do
				local p, q = sen[index], sen[index + 1]
				if Mon.hedateru(mon, p.x, p.z, q.x, q.z) then
					local _, pn = Mon.kyokuOf(mon, p.x, p.z)
					local _, qn = Mon.kyokuOf(mon, q.x, q.z)
					local s = p.s + (q.s - p.s) * (monSen - pn) / (qn - pn)
					local t = danTakasa(mon.takasa, k)
					table.insert(dan, { s = s - S.MON_OKU, t = t })
					table.insert(dan, { s = s + S.MON_OKU, t = t })
				end
			end
		end
		table.insert(dan, { s = fuchi(b, zenbu, -1), t = danTakasa(b.takasa, k) })
		table.sort(dan, function(p, q)
			return p.s < q.s
		end)
		return sen, dan
	end

	-- 沢の岸の高さ（道のりごと。段の倍率 k）。沢の点に高さが無ければ nil（岸は平野の高さ）
	function U.sawaKishiOf(k: number): { { s: number, t: number } }?
		local dan: { { s: number, t: number } } = {}
		for index, p in senOf(S.SAWA.ten) do
			local takasa = S.SAWA.ten[index].takasa
			if takasa then
				table.insert(dan, { s = p.s, t = danTakasa(takasa, k) })
			end
		end
		return if #dan > 0 then dan else nil
	end

	local tokoroCache: { [number]: { Tokoro } } = {}

	-- 歩く面の並び（段の倍率 k ごとに 1 回だけ組む）
	function U.tokoroOf(k: number): { Tokoro }
		local cached = tokoroCache[k]
		if cached then
			return cached
		end
		local list: { Tokoro } = {}
		for _, dai in S.KYOTEN do
			local x0, x1, z0, z1 = daiHakoOf(dai)
			table.insert(list, {
				shurui = "Dai",
				name = dai.id,
				x0 = x0,
				x1 = x1,
				z0 = z0,
				z1 = z1,
				t = danTakasa(dai.takasa, k),
				haba = 0,
			})
		end
		for _, hira in S.HIRABA do
			table.insert(list, {
				shurui = "Hira",
				name = hira.name,
				x0 = hira.x0,
				x1 = hira.x1,
				z0 = hira.z0,
				z1 = hira.z1,
				t = danTakasa(hira.takasa, k),
				haba = 0,
			})
		end
		-- 門の線の帯。高さの違う隣の門との分け目では、高い帯を低い側へ延ばし、低い帯を分け目から離す
		for _, mon in S.MON do
			local nishi, higashi = Mon.hashiOf(mon, kukaku, S.MON)
			local tn, th = tonariOf(mon)
			local t = danTakasa(mon.takasa, k)
			if tn then
				local tt = danTakasa(tn.takasa, k)
				nishi += if t > tt then -S.OBI_NOBASU elseif t < tt then S.OBI_HANASU else 0
			end
			if th then
				local tt = danTakasa(th.takasa, k)
				higashi += if t > tt then S.OBI_NOBASU elseif t < tt then -S.OBI_HANASU else 0
			end
			local han = Mon.kyokuOf(mon, hanOf())
			local _, monSen = Mon.kyokuOf(mon, mon.x, mon.z)
			local s0 = math.max(nishi, -han + S.OBI_HASHI)
			local s1 = math.min(higashi, han - S.OBI_HASHI)
			-- 沿う向きの a から b までの帯
			local function obi(shurui: string, name: string, a: number, b: number)
				if b > a then
					local x0, z0 = Mon.kukakuOf(mon, a, monSen - S.MON_OKU)
					local x1, z1 = Mon.kukakuOf(mon, b, monSen + S.MON_OKU)
					table.insert(
						list,
						{ shurui = shurui, name = name, x0 = x0, x1 = x1, z0 = z0, z1 = z1, t = t, haba = 0 }
					)
				end
			end
			local hani = mon.obi
			if hani then
				-- 歩く面は口のまわりだけ。その外は高さの留め（山肌が上に立ち上がる）
				local a, b = math.max(s0, hani[1]), math.min(s1, hani[2])
				obi("Obi", mon.id, a, b)
				obi("ObiTome", `{mon.id}Nishi`, s0, a)
				obi("ObiTome", `{mon.id}Higashi`, b, s1)
			else
				obi("Obi", mon.id, s0, s1)
			end
		end
		for _, tsunagari in S.TSUNAGARI do
			local sen, dan = michiOf(tsunagari, k)
			local haba = S.MICHI_HABA
			local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
			for _, p in sen do
				x0, x1 = math.min(x0, p.x - haba), math.max(x1, p.x + haba)
				z0, z1 = math.min(z0, p.z - haba), math.max(z1, p.z + haba)
			end
			table.insert(list, {
				shurui = "Michi",
				name = `{tsunagari.a}-{tsunagari.b}`,
				x0 = x0,
				x1 = x1,
				z0 = z0,
				z1 = z1,
				t = 0,
				haba = haba,
				sen = sen,
				dan = dan,
			})
		end
		-- 平野の縁の留め。沢の折れ線は、歩く面（台・道・門の線の帯）から FUCHI_HANASU 離れた所だけを、4 刻みの点でつないで足す
		-- takasa のある線は、点ごとの高さをまっすぐ結ぶ（無ければ平野の高さ）
		local fuchiList: { { TomeTen } } = {}
		for _, fuchi in S.FUCHI do
			local ten: { TomeTen } = {}
			for _, p in fuchi do
				local takasa = p.takasa
				table.insert(ten, { x = p.x, z = p.z, takasa = if takasa then danTakasa(takasa, k) else nil })
			end
			table.insert(fuchiList, ten)
		end
		do
			local aruku = table.clone(list)
			local sawa = senOf(S.SAWA.ten)
			local kishi = U.sawaKishiOf(k)
			local ima: { TomeTen } = {}
			local s = 0
			while s <= sawa[#sawa].s do
				local x, z = senTen(sawa, s)
				local hanare = math.huge
				for _, tokoro in aruku do
					local e = tokoroKyori(tokoro, x, z, S.FUCHI_HANASU)
					if e then
						hanare = math.min(hanare, e)
					end
				end
				if hanare >= S.FUCHI_HANASU then
					table.insert(ima, { x = x, z = z, takasa = if kishi then danOf(kishi, s) else nil })
				else
					if #ima >= 2 then
						table.insert(fuchiList, ima)
					end
					ima = {}
				end
				s += 4
			end
			if #ima >= 2 then
				table.insert(fuchiList, ima)
			end
		end
		for index, fuchi in fuchiList do
			local sen = senOf(fuchi)
			local dan: { { s: number, t: number } } = {}
			for ban, p in fuchi do
				if p.takasa then
					table.insert(dan, { s = sen[ban].s, t = p.takasa })
				end
			end
			if #dan == 0 then
				table.insert(dan, { s = 0, t = S.HEIYA })
			end
			local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
			for _, p in sen do
				x0, x1 = math.min(x0, p.x), math.max(x1, p.x)
				z0, z1 = math.min(z0, p.z), math.max(z1, p.z)
			end
			table.insert(list, {
				shurui = "Fuchi",
				name = `Fuchi{index}`,
				x0 = x0,
				x1 = x1,
				z0 = z0,
				z1 = z1,
				t = S.HEIYA,
				haba = 0,
				sen = sen,
				dan = dan,
			})
		end
		tokoroCache[k] = list
		return list
	end

	-- 区画の中の点の、ならした歩く面の高さと、いちばん近い歩く面（留めは数えない）までの距離（面の中は 0）。高さは、
	-- 届く距離 NARASU の内の面と留めの高さを、距離の 2 乗の逆数の重みで混ぜる（面の中は、その面の高さそのもの）
	function U.narasu(k: number, x: number, z: number): (number, number)
		local todoku = S.NARASU
		local chikai = math.huge
		local omomi, wa = 0, 0
		local nakaKazu, nakaWa = 0, 0
		for _, tokoro in U.tokoroOf(k) do
			local e, t = tokoroKyori(tokoro, x, z, todoku)
			if e == nil then
				continue
			end
			if e < chikai and not tomeKa(tokoro.shurui) then
				chikai = e
			end
			if e < 1e-6 then
				nakaKazu += 1
				nakaWa += t
			elseif e < todoku then
				local w = 1 - e / todoku
				local u = w * w / (e * e)
				omomi += u
				wa += u * t
			end
		end
		if nakaKazu > 0 then
			return nakaWa / nakaKazu, chikai
		end
		if omomi <= 0 then
			return S.HEIYA, chikai
		end
		return wa / omomi, chikai
	end

	-- 点から、いちばん近いつながりの道の真ん中までの距離
	function U.michiKyori(x: number, z: number): number
		local best = math.huge
		for _, tokoro in U.tokoroOf(1) do
			if tokoro.shurui == "Michi" then
				local haba = tokoro.haba
				if
					x > tokoro.x0 - 40 + haba
					and x < tokoro.x1 + 40 - haba
					and z > tokoro.z0 - 40 + haba
					and z < tokoro.z1 + 40 - haba
				then
					local d = senKyori(tokoro.sen :: { Ten }, x, z)
					best = math.min(best, d)
				end
			end
		end
		return best
	end

	-- 点のある拠点の範囲（台の外へ延ばした分は含まない）。無ければ nil
	function U.kyotenNoNaka(x: number, z: number): string?
		for _, dai in S.KYOTEN do
			if math.abs(x - dai.x) <= dai.sizeX / 2 and math.abs(z - dai.z) <= dai.sizeZ / 2 then
				return dai.id
			end
		end
		return nil
	end

	------------------------------------------------------------------------------------------------------------------
	-- 沢・土塁・山肌

	local sawaSen = senOf(S.SAWA.ten)

	-- 点から沢の真ん中までの距離（遠ければ大きな値）
	function U.sawaKyori(x: number, z: number): number
		local hani = S.SAWA.hani
		if x < hani.x0 or x > hani.x1 or z < hani.z0 or z > hani.z1 then
			return 1000
		end
		return (senKyori(sawaSen, x, z))
	end

	-- 土塁の盛り土の高さ
	function U.doruiOf(x: number, z: number): number
		local dorui = S.DORUI
		local h = 0
		for _, okimono in S.OKIMONO do
			if
				okimono.kind == "Dorui"
				and math.abs(x - okimono.x) < okimono.nagasa
				and math.abs(z - okimono.z) < okimono.nagasa
			then
				local u, v = okimonoZahyo(okimono, x, z)
				local han = okimono.nagasa / 2
				local yoko = 1 - nameraka(dorui.kata, dorui.suso, math.abs(v))
				local tate = 1 - nameraka(han - 5, han, math.abs(u))
				h = math.max(h, dorui.takasa * yoko * tate)
			end
		end
		return h
	end

	-- 点から、いちばん近い竹束・土塁までの距離（長い辺と横の幅 3 の箱から）
	function U.okimonoKyori(x: number, z: number): number
		local best = math.huge
		for _, okimono in S.OKIMONO do
			if math.abs(x - okimono.x) < 80 and math.abs(z - okimono.z) < 80 then
				local u, v = okimonoZahyo(okimono, x, z)
				local du = math.max(math.abs(u) - okimono.nagasa / 2, 0)
				local dv = math.max(math.abs(v) - 3, 0)
				best = math.min(best, math.sqrt(du * du + dv * dv))
			end
		end
		return best
	end

	-- 区画の中の山肌の高さの上限（歩く面から十分に離れた所で、ならした面からこれだけ立ち上がる）。平野は 0。高さの大きい所は
	-- 裾を広く取る（マスクの幅 ÷ 高さを 1.5 前後までにして、歩く面から遠い所も崖にしない）
	-- 山肌が立ち上がり始める歩く面からの距離と、山肌の傾き（YAMA_HANARE の枠の中は離して寝かせる）
	function U.yamaKaraOf(x: number, z: number): (number, number)
		local kara, katamuki = S.YAMA_KARA, S.YAMA_KATAMUKI
		for _, w in S.YAMA_HANARE do
			local dx = math.max(w.x0 - x, x - w.x1, 0)
			local dz = math.max(w.z0 - z, z - w.z1, 0)
			local omomi = 1 - nameraka(0, w.hashi, math.max(dx, dz))
			if omomi > 0 then
				kara = math.max(kara, S.YAMA_KARA + (w.kara - S.YAMA_KARA) * omomi)
				katamuki = math.min(katamuki, S.YAMA_KATAMUKI + (w.katamuki - S.YAMA_KATAMUKI) * omomi)
			end
		end
		return kara, katamuki
	end

	------------------------------------------------------------------------------------------------------------------
	-- 高さの図

	-- 沢の底の、岸からの深さ（岸より外は 0）
	local function sawaFukasa(x: number, z: number): number
		local sawa = S.SAWA
		local ds = U.sawaKyori(x, z)
		return if ds < sawa.kishi then sawa.fukasa * (1 - nameraka(sawa.soko, sawa.kishi, ds)) else 0
	end

	-- 区画の中の高さ（sawaNashi は沢を掘らない高さ）
	local function nakaTakasa(k: number, x: number, z: number, sawaNashi: boolean?): number
		local s, e = U.narasu(k, x, z)
		local h = s
		local a = S.yamaHaba(x, z)
		local kara, katamuki = U.yamaKaraOf(x, z)
		if a > 0 and e > kara then
			local made = math.max(S.YAMA_MADE + (kara - S.YAMA_KARA), kara + a / katamuki)
			local g = nameraka(kara, made, e)
			-- 山肌のうねりは大きな波だけ（細かい凹凸を足さない。面を粗くして描く三角を増やさない）
			h += a * g + math.noise(x / 110, z / 110, 9.1) * (1.2 + 0.03 * a) * g
		end
		if S.dote and e > 0 then
			h = math.max(h, s + S.dote(x, z, e))
		end
		if e > 2 then
			local hanareru = nameraka(2, 10, e)
			local dorui = U.doruiOf(x, z)
			if dorui > 0 then
				h += dorui * hanareru
			end
			if not sawaNashi then
				h -= sawaFukasa(x, z) * hanareru
			end
		end
		return h
	end

	local takasaCache: { [number]: { [number]: number } } = {}

	-- 段の倍率 k の、地形の上面の高さ（Terrain の水は無い）。整数の点は覚えておく（描く・数える・検査で同じ点を何度も読む）
	function U.takasaOf(k: number): (x: number, z: number) -> (number, number?)
		local cache = takasaCache[k]
		if not cache then
			cache = {}
			takasaCache[k] = cache
		end
		local hanX, hanZ = hanOf()
		local function keisan(x: number, z: number): number
			local d = U.kyori(x, z)
			if d <= 0 then
				return nakaTakasa(k, x, z)
			end
			-- 区画の外: 縁の高さを 260 までに平野の高さへ戻し、山並みを縁から 110 までに立ち上げる
			local base = S.HEIYA
			local soto = S.SAWA.soto == true
			if d < 260 then
				local fuchi = nakaTakasa(k, math.clamp(x, -hanX, hanX), math.clamp(z, -hanZ, hanZ), soto)
				base += (fuchi - S.HEIYA) * (1 - nameraka(40, 260, d))
			end
			local h = math.max(base, S.sotoOf(x, z) * nameraka(0, 110, d))
			h += math.noise(x / 110, z / 110, 9.1) * (1.5 + 0.03 * h) * nameraka(0, 30, d)
			if soto then
				h -= sawaFukasa(x, z)
			end
			return math.max(h, 1.5)
		end
		return function(x: number, z: number): (number, number?)
			if x % 1 ~= 0 or z % 1 ~= 0 then
				return keisan(x, z), nil
			end
			local key = (x + 4096) * 8192 + (z + 4096)
			local h = cache[key]
			if h == nil then
				h = keisan(x, z)
				cache[key] = h
			end
			return h, nil
		end
	end

	-- 既定の倍率の高さ
	function U.takasa(x: number, z: number): (number, number?)
		return U.takasaOf(S.DAN_BAIRITSU)(x, z)
	end

	-- 足元の傾き（4 離れた高さの差。地形を描くときと同じ）
	function U.katamukiOf(k: number): (x: number, z: number) -> number
		local takasa = U.takasaOf(k)
		return function(x: number, z: number): number
			local ax = takasa(x + 4, z) - takasa(x - 4, z)
			local az = takasa(x, z + 4) - takasa(x, z - 4)
			return math.sqrt(ax * ax + az * az) / 8
		end
	end

	------------------------------------------------------------------------------------------------------------------
	-- 材質（ステージの zairyo が呼ぶ、急な斜面と区画の外）

	-- 急な斜面の材質（岩か、草のままなら nil）。岩の混じり方は大きなまだら
	function U.iwaOf(x: number, z: number, katamuki: number): string?
		local iwa = S.IWA
		if katamuki > iwa.zenbu then
			return if math.noise(x / 40, z / 40, 31.3) > 0 then "Rock" else "Slate"
		end
		local madara = math.noise(x / 46, z / 46, 35.7)
		if katamuki > iwa.majiru and madara > 0 then
			return if math.noise(x / 40, z / 40, 31.3) > -0.2 then "Rock" else "Slate"
		end
		if katamuki > iwa.sukoshi and madara > 0.25 then
			return "Rock"
		end
		return nil
	end

	-- 区画の外の材質（高い峰の頂は岩、急な斜面は岩が混じる）
	function U.sotoZairyo(x: number, z: number, h: number, katamuki: number): string
		if katamuki <= S.IWA.zenbu and h > 330 then
			return if math.noise(x / 60, z / 60, 33.1) > 0.15 then "Grass" else "Rock"
		end
		local iwa = U.iwaOf(x, z, katamuki)
		if iwa then
			return iwa
		end
		if math.noise(x / 45, z / 45, 37.9) < -0.2 then
			return "LeafyGrass"
		end
		return "Grass"
	end

	------------------------------------------------------------------------------------------------------------------
	-- 門の壁・外周の壁（見えない壁の置き場所）

	-- 門の壁の四角（口の左右。Mon.kabeOf）と、その門の向き・口の地面の高さ（段の倍率 k）
	function U.kabeOf(k: number): { Kabe }
		local list: { Kabe } = {}
		for _, mon in S.MON do
			for _, shikaku in Mon.kabeOf(mon, kukaku, S.MON) do
				table.insert(list, {
					mon = mon.id,
					x = shikaku.x,
					z = shikaku.z,
					sizeX = shikaku.sizeX,
					sizeZ = shikaku.sizeZ,
					yuka = danTakasa(mon.takasa, k),
					tate = mon.tate,
				})
			end
		end
		return list
	end

	-- 外周の壁の四角（区画の道具 iga4_kukaku.luau の SotoKabe と同じ所。検査が照らす）
	function U.sotoKabeOf(): { { name: string, x: number, z: number, sizeX: number, sizeZ: number } }
		local sizeX, sizeZ = S.KUKAKU.sizeX, S.KUKAKU.sizeZ
		local atsusa = S.KABE.atsusa
		local hanX, hanZ = sizeX / 2 - atsusa / 2, sizeZ / 2 - atsusa / 2
		return {
			{ name = "Kita", x = 0, z = -hanZ, sizeX = sizeX, sizeZ = atsusa },
			{ name = "Minami", x = 0, z = hanZ, sizeX = sizeX, sizeZ = atsusa },
			{ name = "Higashi", x = hanX, z = 0, sizeX = atsusa, sizeZ = sizeZ },
			{ name = "Nishi", x = -hanX, z = 0, sizeX = atsusa, sizeZ = sizeZ },
		}
	end

	------------------------------------------------------------------------------------------------------------------
	-- 見張り（歩く面の決まりを数える。検査と道具の check が読む）

	function U.mihari(k: number): Mihari
		local takasa = U.takasaOf(k)
		local result: Mihari = {
			daiZure = 0,
			michiKatamuki = 0,
			michiNamae = "",
			michiYoko = 0,
			monZure = 0,
			kabeSukima = 0,
			okimonoHanare = math.huge,
			sawaHanare = math.huge,
			ue = 0,
			kasanari = 0,
			fuchiHanare = math.huge,
		}
		for _, dai in S.KYOTEN do
			local t = danTakasa(dai.takasa, k)
			for x = dai.x - dai.sizeX / 2, dai.x + dai.sizeX / 2, 2 do
				for z = dai.z - dai.sizeZ / 2, dai.z + dai.sizeZ / 2, 2 do
					result.daiZure = math.max(result.daiZure, math.abs(takasa(x, z) - t))
				end
			end
		end
		for _, hira in S.HIRABA do
			local t = danTakasa(hira.takasa, k)
			for x = hira.x0, hira.x1, 2 do
				for z = hira.z0, hira.z1, 2 do
					result.daiZure = math.max(result.daiZure, math.abs(takasa(x, z) - t))
				end
			end
		end
		for _, tokoro in U.tokoroOf(k) do
			local sen = tokoro.sen
			if tokoro.shurui ~= "Michi" or not sen then
				continue
			end
			local zenbu = sen[#sen].s
			local yoko = tokoro.haba - 2
			local s = 0
			while s + 2 <= zenbu do
				local x0, z0 = senTen(sen, s)
				local x1, z1 = senTen(sen, s + 2)
				local h0, h1 = takasa(x0, z0), takasa(x1, z1)
				local katamuki = math.abs(h1 - h0) / 2
				if katamuki > result.michiKatamuki then
					result.michiKatamuki, result.michiNamae = katamuki, tokoro.name
				end
				-- 進む向きに直角の左右
				local fx, fz = (x1 - x0) / 2, (z1 - z0) / 2
				for _, gawa in { -1, 1 } do
					local hy = takasa(x0 - fz * yoko * gawa, z0 + fx * yoko * gawa)
					result.michiYoko = math.max(result.michiYoko, math.abs(hy - h0))
				end
				s += 2
			end
		end
		for _, mon in S.MON do
			local t = danTakasa(mon.takasa, k)
			local oku = S.MON_OKU - 2
			local kuchi, sen = Mon.kyokuOf(mon, mon.x, mon.z)
			for sou = kuchi - mon.haba / 2, kuchi + mon.haba / 2, 2 do
				for nuke = sen - oku, sen + oku, 2 do
					local h = takasa(Mon.kukakuOf(mon, sou, nuke))
					result.monZure = math.max(result.monZure, math.abs(h - t))
				end
			end
		end
		for _, kabe in U.kabeOf(k) do
			local shita = kabe.yuka - S.KABE.shizumi
			local naka, sen = Mon.kyokuOf(kabe, kabe.x, kabe.z)
			local han = Mon.kyokuOf(kabe, kabe.sizeX, kabe.sizeZ) / 2
			for sou = naka - han + 1, naka + han - 1, 2 do
				local h = takasa(Mon.kukakuOf(kabe, sou, sen))
				result.kabeSukima = math.max(result.kabeSukima, shita - h)
			end
		end
		for _, okimono in S.OKIMONO do
			local han = okimono.nagasa / 2
			local rad = math.rad(okimono.yaw)
			local fx, fz = math.sin(rad), -math.cos(rad)
			for u = -han, han, 2 do
				local _, e = U.narasu(k, okimono.x + fx * u, okimono.z + fz * u)
				result.okimonoHanare = math.min(result.okimonoHanare, e)
			end
		end
		local sawa = S.SAWA
		local zenbu = sawaSen[#sawaSen].s
		local s = 0
		while s <= zenbu do
			local x, z = senTen(sawaSen, s)
			-- 道と交わる所（土の橋）は数えない。台・門の線の帯・持ち場からの距離だけ
			for _, tokoro in U.tokoroOf(k) do
				if tokoro.shurui == "Dai" or tokoro.shurui == "Obi" or tokoro.shurui == "Hira" then
					local e = tokoroKyori(tokoro, x, z, 200)
					if e then
						result.sawaHanare = math.min(result.sawaHanare, e - sawa.kishi)
					end
				end
			end
			s += 2
		end
		local hanX, hanZ = hanOf()
		local list = U.tokoroOf(k)
		for _, fuchi in list do
			local sen = fuchi.sen
			if fuchi.shurui ~= "Fuchi" or not sen then
				continue
			end
			local fs = 0
			while fs <= sen[#sen].s do
				local x, z = senTen(sen, fs)
				for _, tokoro in list do
					if not tomeKa(tokoro.shurui) then
						local e, t = tokoroKyori(tokoro, x, z, 60)
						if e and math.abs(t - danOf(fuchi.dan :: { { s: number, t: number } }, fs)) > 0.01 then
							result.fuchiHanare = math.min(result.fuchiHanare, e)
						end
					end
				end
				fs += 4
			end
		end
		for x = -hanX + 2, hanX, 4 do
			for z = -hanZ + 2, hanZ, 4 do
				result.ue = math.max(result.ue, (takasa(x, z)))
				local hikui, takai = math.huge, -math.huge
				for _, tokoro in list do
					local e, t = tokoroKyori(tokoro, x, z, 1)
					if e and e < 1e-6 then
						hikui, takai = math.min(hikui, t), math.max(takai, t)
					end
				end
				if takai > hikui then
					result.kasanari = math.max(result.kasanari, takai - hikui)
				end
			end
		end
		return result
	end

	-- 沢の水面の部品の並び（道具が置く。折れ線の 1 区間に 1 枚。道と台に掛かる区間は、掛からない所まで縮める）。坂に沿う沢
	-- （点に高さがある）は、SAWA_ITA ごとに切り、両端の高さ（地形の底 + 水の深さ）に合わせて傾ける
	function U.sawaMizuOf(k: number): { MizuIta }
		local sawa = S.SAWA
		local saka = U.sawaKishiOf(k) ~= nil
		local takasa = U.takasaOf(k)
		local list: { MizuIta } = {}
		local function ita(t0: number, t1: number)
			local x0, z0 = senTen(sawaSen, t0)
			local x1, z1 = senTen(sawaSen, t1)
			local y, pitch = S.HEIYA - sawa.mizu, 0
			if saka then
				local fukasa = sawa.fukasa - sawa.mizu
				local y0, y1 = takasa(x0, z0) + fukasa, takasa(x1, z1) + fukasa
				y, pitch = (y0 + y1) / 2, math.deg(math.atan2(y1 - y0, t1 - t0))
			end
			table.insert(list, {
				x = (x0 + x1) / 2,
				z = (z0 + z1) / 2,
				y = y,
				yaw = math.deg(math.atan2(x1 - x0, -(z1 - z0))),
				pitch = pitch,
				nagasa = t1 - t0 + 3,
				haba = sawa.haba,
			})
		end
		-- 歩く面から 8 以上離れた道のりの区間（2 刻み）をつなぐ
		local zenbu = sawaSen[#sawaSen].s
		local kara: number? = nil
		local function oku(s0: number, s1: number)
			-- 折れ線の点ごとに切る
			for index = 1, #sawaSen - 1 do
				local a, b = sawaSen[index], sawaSen[index + 1]
				local t0, t1 = math.max(s0, a.s), math.min(s1, b.s)
				if t1 - t0 >= 4 then
					local kazu = if saka then math.ceil((t1 - t0) / YamaChikei.SAWA_ITA) else 1
					local haba = (t1 - t0) / kazu
					for ban = 1, kazu do
						ita(if ban == 1 then t0 else t0 + haba * (ban - 1), if ban == kazu then t1 else t0 + haba * ban)
					end
				end
			end
		end
		local s = 0
		while s <= zenbu do
			local x, z = senTen(sawaSen, s)
			local _, e = U.narasu(k, x, z)
			if e >= 8 and U.naka(x, z) then
				kara = kara or s
			elseif kara then
				oku(kara, s - 2)
				kara = nil
			end
			s += 2
		end
		if kara then
			oku(kara, zenbu)
		end
		return list
	end

	------------------------------------------------------------------------------------------------------------------
	-- 共通の部品へ渡す形

	-- 共通の部品（Chikei）へ渡す形。区画の中も床の下から詰める（yuka は常に false）
	function U.defOf(k: number?): any
		local takasa = U.takasaOf(k or S.DAN_BAIRITSU)
		local zure = S.MEN_ZURE
		return {
			mark = S.MARK,
			center = S.CENTER,
			hani = S.HANI,
			takasa = if zure
				then function(x: number, z: number): (number, number?)
					local h, mizu = takasa(x, z)
					return h - zure, mizu
				end
				else takasa,
			zairyo = S.zairyo,
			yuka = function(_x: number, _z: number): boolean
				return false
			end,
			chika = S.CHIKA,
			chikaZure = zure,
		}
	end

	-- 塗った印に書く版（段の倍率が既定でなければ後ろに付ける）
	function U.versionOf(k: number?): string
		local dan = k or S.DAN_BAIRITSU
		return if dan == 1 then S.VERSION else `{S.VERSION}-dan{dan}`
	end

	-- 共通の部品（Hayashi.moriOf）へ渡す形。kyori は、区画の中では歩く面・沢・竹束と土塁からの距離、区画の外では縁からの距離
	-- （外周の壁から 20 離す）
	function U.moriDefOf(k: number?): any
		local dan = k or S.DAN_BAIRITSU
		local takasa = U.takasaOf(dan)
		local sawa = S.SAWA
		return {
			hani = S.HANI,
			kazu = S.KI_KAZU,
			kyori = function(x: number, z: number): number
				if not U.naka(x, z) then
					local soto = U.kyori(x, z) - 10
					return if sawa.soto then math.min(soto, U.sawaKyori(x, z) - sawa.kishi + S.MORI_YOYU - 3) else soto
				end
				local _, e = U.narasu(dan, x, z)
				local hanX, hanZ = hanOf()
				local fuchi = math.min(hanX - math.abs(x), hanZ - math.abs(z)) + S.MORI_YOYU - 6
				-- 門の壁の線（kabeHani が無ければ区画の幅いっぱい。歩く帯の外では山肌が壁を埋める）から 8 離す
				local kabe = math.huge
				for _, mon in S.MON do
					kabe = math.min(kabe, Mon.kabeKyoriOf(mon, x, z) + S.MORI_YOYU - 8)
				end
				return math.min(
					e,
					fuchi,
					kabe,
					U.sawaKyori(x, z) - sawa.kishi + S.MORI_YOYU - 3,
					U.okimonoKyori(x, z) + S.MORI_YOYU - 6
				)
			end,
			yoyu = S.MORI_YOYU,
			takasa = takasa,
			takasaMax = S.KI_TAKASA_MAX,
			jimen = function(x: number, z: number): number
				return (takasa(x, z))
			end,
			katamuki = U.katamukiOf(dan),
			katamukiMax = 1.25,
			erabu = S.erabu,
			-- 上限まで取る順: 区画の中（歩く所から見える木）は乱数の順で、種類ごとに候補の KI_NAKA の割合までを先に取る（上限で
			-- 削るときに片寄らない）。その後に区画の外を、縁に近い順に乱数で 250 までの幅を足した順で取る
			jun = function(m: any, _d: number): number
				if U.naka(m.x, m.z) then
					return m.seed / 1e6
				end
				return (S.KI_NAKA[m.kind] or 1) + (U.kyori(m.x, m.z) + 250 * m.seed / 1e6) / 1e5
			end,
		}
	end

	return U
end

return YamaChikei
