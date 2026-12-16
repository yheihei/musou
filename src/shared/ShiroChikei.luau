--!strict
-- 平らな床の城のステージ（伊賀2「伊賀の城 炎上」・伊賀3「甲賀の城 総攻め」）の、区画の中の地形の形（高さと材質）と、
-- 区画の中の林の置き方（本人 2026-12-15「伊賀1の作業と同じく、伊賀2,3 を 伊賀4ぐらいのクオリティのマップにしてほしい」）。
-- Roblox に依存しない計算と、道具が呼ぶ床の出し入れ（kakusu・modosu。Instance は引数で受け取る）を持つ。ゲームは使わない。
-- プレースへ描くのは道具（tools/place/iga3_keshiki.luau・iga2shin_keshiki.luau）で、描き方は共通の部品（Chikei.luau）。
--
-- 考え方（伊賀1 の 2026-12-15 の作りと同じ。tools/place/iga1_keshiki.luau）
-- - 区画の中も Terrain で描き、床の板（Floor）と城の地面の板（Shiro の Jimen・Michi）は見えなくする（当たりは床のまま）。
--   歩く面は今までどおり高さ 0 の平ら。城の部品・拠点・道・門・兵器の位置と高さは変えない
-- - 材質は、その場所にある物から決める: 道は踏み固めた土とぬかるみ、拠点の広場は土に砂の斑、曲輪は城の地面の板と同じ並び
--   （本丸は石畳、二の丸は砂利、三の丸は土）、堀の下と岸は泥、城の外の野は落ち葉の草。戦う面に高い草（Grass）は置かない
--   （技の予兆を隠さない。#535）
-- - 野（城の外。Settei の no の帯）だけは、通れる範囲と城の部品から離れた所を低い土手にする（道の障壁の岩壁を見えなく
--   して、土手と林で縁を見せる。Stages.luau の michiShohekiKakusuHani と同じ帯）。城の中は平らなまま（石垣と塀を見せる）
-- - 地形のマスは 4 なので、立ち上がりは縁から DOTE_SUSO 離す（縁の内へにじまない。伊賀1 で測った値）
--
-- 通れる範囲は、城の部品の表と同じ作り方（Iga2ShinShiro.dogu.kumiOf。MichiShohekiService が置く障壁と同じ四角）。
-- 城の部品の足元（hakoOf）は、区画を MASU ごとに区切った升に写し、升からの距離で土手と木を離す。

local Hayashi = require("./Hayashi")
local Iga2ShinShiro = require("./Iga2ShinShiro")

local D = Iga2ShinShiro.dogu
local nameraka = Hayashi.nameraka

local ShiroChikei = {}

-- 共通の描き方（Chikei.chunkOf）で描いた面は、渡した高さより 2 高く出る（伊賀1 で 2026-12-15 に測った）。ここの takasa は
-- 実際の面の高さを返し、描く側（各ステージの defOf）が引く
ShiroChikei.MEN_ZURE = 2
-- 土手の裾（通れる範囲と城の部品の足元からの距離）。ここまでは平ら
ShiroChikei.DOTE_SUSO = 5
-- 升の一辺（地形のマスと同じ）
ShiroChikei.MASU = 4
-- 城の部品の足元を広げる幅（升へ写すとき）
ShiroChikei.MONO_YOYU = 2
-- 城の部品の足元のまわりで、野の土手を寝かせる距離（ここまで平ら）と、そこから土手の高さへ戻るまでの幅。建物や松が穴の底に
-- 立たないよう、ゆるい窪みにする
ShiroChikei.MONO_SUSO = 3
ShiroChikei.MONO_HABA = 26
-- 升からの距離の上限（これより遠い所は同じに扱う）
ShiroChikei.KYORI_MAX = 120
-- 床と城の地面の板の、見えなくする前の Transparency を控える Attribute
ShiroChikei.MAE = "ShiroChikeiMae"
-- 見えなくする城の地面のまとまり（Iga2ShinShiro の oku の group）
ShiroChikei.ITA = { "Jimen", "Michi" }

-- 野の帯（区画の中心からの z）
export type No = { minZ: number, maxZ: number }

-- 野を流れる沢（伊賀3 の東の沢。本人 2026-12-16「伊賀4クオリティでもう少しリアルにして」）。流れの折れ線 ten に沿って
-- 地形を窪ませ、底は砂・岸は石と泥にする。水面は小物の表が置く見た目だけの板（Terrain の Water は使わない）。
-- 通れる範囲の近く（asase）は窪ませない（道を渡る所は今までどおり歩ける浅瀬）。値は区画の中心からの x・z と高さ
export type Sawa = {
	-- 流れの点。haba は水面の幅（省くと kishi の 2 倍。点の間は直線でつなぐ）
	ten: { { x: number, z: number, haba: number? } },
	-- 水面の端（岸）までの半分の幅（点の haba を省いた時）と、岸から底の平らな所までの幅を決める値（kishi - soko）
	kishi: number,
	soko: number,
	-- 底の深さ（歩く面 0 から下へ）
	fukasa: number,
	-- 岸から元の地面（土手）へ戻るまでの幅
	hirogari: number,
	-- 岸の線を揺らす幅（同じ幅の水路に見せない）
	yure: number,
	-- 通れる範囲までの距離。kara より近く（道を渡る浅瀬）は深さ fukasa までにし、made で深さいっぱい。浅瀬の当たりは見えない
	-- 床（高さ 0）のままなので、歩く面は変わらず、足首まで水に入って渡る見た目になる
	asase: { kara: number, made: number, fukasa: number },
	-- 滝つぼ（真ん中・水面の半径・深さ）
	tsubo: { x: number, z: number, hankei: number, fukasa: number }?,
	-- 岸の盛り（通れる範囲の外だけ。水際から kara〜made で takasa まで上げ、modori で元へ戻す。通れる範囲から hanare で
	-- 盛りいっぱい）。水面を岸より低く見せる
	mori: { takasa: number, kara: number, made: number, modori: number, hanare: number }?,
}

export type Settei = {
	-- 野の帯（省くと野は無い。全部が平ら）
	no: { No }?,
	-- 野を流れる沢（省くと無い）
	sawa: Sawa?,
	-- 野の帯の端で土手を寝かせる幅
	noHashi: number?,
	-- 乱数の種（通れる範囲の作り方は種に依らない）
	tane: number?,
}

type Hako = { x0: number, x1: number, z0: number, z1: number }
type Obi = { name: string, z0: number, z1: number }

export type Ctx = {
	kumi: Iga2ShinShiro.Kumi,
	settei: Settei,
	hanX: number,
	hanZ: number,
	nx: number,
	nz: number,
	-- 升ごとの、城の部品の足元までの距離（[(i - 1) * nz + j]。足元なら 0）
	mono: { number },
	-- 升ごとの、通れる範囲までの距離（中なら 0）
	tsuro: { number },
	-- 曲輪の帯（城の地面の板 Jimen の名前と南北の端）
	obi: { Obi },
	-- 堀の水の板の箱
	mizu: { Hako },
	-- 拠点の四角
	kyoten: { any },
}

local function shikakuKyori(s: any, x: number, z: number): number
	local dx, dz = x - s.x, z - s.z
	local du = math.max(math.abs(dx * s.ux + dz * s.uz) - s.hu, 0)
	local dv = math.max(math.abs(-dx * s.uz + dz * s.ux) - s.hv, 0)
	return math.sqrt(du * du + dv * dv)
end

-- 構成 kosei（城の部品の表の koseiOf）と部品の並び buhin（同じ表の buhinOf）から、区画の中の地形を決める元を作る
function ShiroChikei.ctxOf(kosei: Iga2ShinShiro.Kosei, buhin: { Iga2ShinShiro.Buhin }, settei: Settei): Ctx
	local kumi = D.kumiOf(kosei, settei.tane or 1)
	local masu = ShiroChikei.MASU
	local hanX, hanZ = kosei.kukakuSizeX / 2, kosei.kukakuSizeZ / 2
	local nx, nz = kosei.kukakuSizeX // masu, kosei.kukakuSizeZ // masu
	local big = ShiroChikei.KYORI_MAX
	local mono: { number } = table.create(nx * nz, big)
	local tsuro: { number } = table.create(nx * nz, big)
	-- 通れる範囲までの距離（四角ごとに、届く升だけ見る）
	for _, s in kumi.hani.shikaku do
		local ex = math.abs(s.ux) * s.hu + math.abs(s.uz) * s.hv + big
		local ez = math.abs(s.uz) * s.hu + math.abs(s.ux) * s.hv + big
		local i0 = math.max(1, math.floor((s.x - ex + hanX) / masu) + 1)
		local i1 = math.min(nx, math.floor((s.x + ex + hanX) / masu) + 1)
		local j0 = math.max(1, math.floor((s.z - ez + hanZ) / masu) + 1)
		local j1 = math.min(nz, math.floor((s.z + ez + hanZ) / masu) + 1)
		for i = i0, i1 do
			local x = -hanX + (i - 0.5) * masu
			for j = j0, j1 do
				local z = -hanZ + (j - 0.5) * masu
				local index = (i - 1) * nz + j
				local d = shikakuKyori(s, x, z)
				if d < tsuro[index] then
					tsuro[index] = d
				end
			end
		end
	end
	-- 城の部品の足元（平たい地面の板のほか全部）を升へ写す
	local obi: { Obi } = {}
	local mizu: { Hako } = {}
	local ita: { [string]: boolean } = {}
	for _, name in ShiroChikei.ITA do
		ita[name] = true
	end
	local yoyu = ShiroChikei.MONO_YOYU
	for _, item in buhin do
		local x0, x1, z0, z1 = Iga2ShinShiro.hakoOf(item)
		if item.group == "Jimen" then
			table.insert(obi, { name = item.name, z0 = z0, z1 = z1 })
		elseif not ita[item.group] then
			if item.name == "Mizu" then
				table.insert(mizu, { x0 = x0, x1 = x1, z0 = z0, z1 = z1 })
			end
			local i0 = math.max(1, math.floor((x0 - yoyu + hanX) / masu) + 1)
			local i1 = math.min(nx, math.floor((x1 + yoyu + hanX) / masu) + 1)
			local j0 = math.max(1, math.floor((z0 - yoyu + hanZ) / masu) + 1)
			local j1 = math.min(nz, math.floor((z1 + yoyu + hanZ) / masu) + 1)
			for i = i0, i1 do
				for j = j0, j1 do
					mono[(i - 1) * nz + j] = 0
				end
			end
		end
	end
	-- 升からの距離（縦横 1・斜め 1.414 の 2 回の走査。升の一辺を掛けて距離にする）
	local naname = masu * 1.41421356
	local function miru(index: number, i: number, j: number, di: number, dj: number, w: number)
		local a, b = i + di, j + dj
		if a >= 1 and a <= nx and b >= 1 and b <= nz then
			local v = mono[(a - 1) * nz + b] + w
			if v < mono[index] then
				mono[index] = v
			end
		end
	end
	for i = 1, nx do
		for j = 1, nz do
			local index = (i - 1) * nz + j
			miru(index, i, j, -1, 0, masu)
			miru(index, i, j, 0, -1, masu)
			miru(index, i, j, -1, -1, naname)
			miru(index, i, j, -1, 1, naname)
		end
	end
	for i = nx, 1, -1 do
		for j = nz, 1, -1 do
			local index = (i - 1) * nz + j
			miru(index, i, j, 1, 0, masu)
			miru(index, i, j, 0, 1, masu)
			miru(index, i, j, 1, 1, naname)
			miru(index, i, j, 1, -1, naname)
		end
	end
	local kyoten = {}
	for _, s in kumi.hani.shikaku do
		if s.kind == "Kyoten" then
			table.insert(kyoten, s)
		end
	end
	return {
		kumi = kumi,
		settei = settei,
		hanX = hanX,
		hanZ = hanZ,
		nx = nx,
		nz = nz,
		mono = mono,
		tsuro = tsuro,
		obi = obi,
		mizu = mizu,
		kyoten = kyoten,
	}
end

-- 区画の中か
function ShiroChikei.naka(ctx: Ctx, x: number, z: number): boolean
	return math.abs(x) <= ctx.hanX and math.abs(z) <= ctx.hanZ
end

local function indexOf(ctx: Ctx, x: number, z: number): number
	local i = math.clamp(math.floor((x + ctx.hanX) / ShiroChikei.MASU) + 1, 1, ctx.nx)
	local j = math.clamp(math.floor((z + ctx.hanZ) / ShiroChikei.MASU) + 1, 1, ctx.nz)
	return (i - 1) * ctx.nz + j
end

-- 通れる範囲か城の部品の足元までの距離（中なら 0。升の真ん中で測った値）
function ShiroChikei.kyoriOf(ctx: Ctx, x: number, z: number): number
	local index = indexOf(ctx, x, z)
	return math.min(ctx.tsuro[index], ctx.mono[index])
end

-- 城の部品の足元までの距離
function ShiroChikei.monoOf(ctx: Ctx, x: number, z: number): number
	return ctx.mono[indexOf(ctx, x, z)]
end

-- 通れる範囲までの距離
function ShiroChikei.tsuroOf(ctx: Ctx, x: number, z: number): number
	return ctx.tsuro[indexOf(ctx, x, z)]
end

-- 野の帯の中か。帯の端からの内への距離も返す（外なら 0）
function ShiroChikei.noOf(ctx: Ctx, z: number): (boolean, number)
	for _, no in ctx.settei.no or {} do
		if z >= no.minZ and z <= no.maxZ then
			return true, math.min(z - no.minZ, no.maxZ - z)
		end
	end
	return false, 0
end

-- 野の土手の形（高さの上限と傾き）。低い土の土手（3〜6.5）。城を隠さない高さにとどめる
function ShiroChikei.doteOf(x: number, z: number): (number, number)
	local takasa = 7.5 + math.noise(x / 37, z / 37, 43.1) * 2 + math.noise(x / 90, z / 90, 47.7) * 1.2
	return takasa, 1.5 + 0.6 * nameraka(-0.2, 0.3, math.noise(x / 70, z / 70, 41.7))
end

-- 点 (x, z) から沢の水面の端までの距離（水の上は負）と、その深さ（底の深さ。滝つぼなら滝つぼの深さ）。沢が無ければ nil
function ShiroChikei.sawaOf(ctx: Ctx, x: number, z: number): (number?, number)
	local sawa = ctx.settei.sawa
	if not sawa then
		return nil, 0
	end
	-- 区間ごとの、点から水面の端までの距離（幅は点の haba を直線でつなぐ）のいちばん小さい値
	local best = math.huge
	local ten = sawa.ten
	for index = 1, #ten - 1 do
		local a, b = ten[index], ten[index + 1]
		local dx, dz = b.x - a.x, b.z - a.z
		local nagasa2 = dx * dx + dz * dz
		local t = if nagasa2 > 0 then math.clamp(((x - a.x) * dx + (z - a.z) * dz) / nagasa2, 0, 1) else 0
		local px, pz = a.x + dx * t - x, a.z + dz * t - z
		local ha = (a.haba or sawa.kishi * 2) / 2
		local hb = (b.haba or sawa.kishi * 2) / 2
		best = math.min(best, math.sqrt(px * px + pz * pz) - (ha + (hb - ha) * t))
	end
	local e = best + math.noise(x / 17, z / 17, 61.3) * sawa.yure
	local fukasa = sawa.fukasa
	local tsubo = sawa.tsubo
	if tsubo then
		local dx, dz = x - tsubo.x, z - tsubo.z
		local et = math.sqrt(dx * dx + dz * dz) - tsubo.hankei + math.noise(x / 9, z / 9, 63.7) * sawa.yure
		if et < e then
			e, fukasa = et, tsubo.fukasa
		end
	end
	return e, fukasa
end

-- 沢で窪ませた後の高さ。h は窪ませる前の面の高さ（0 以上）
local function sawaDeKezuru(ctx: Ctx, x: number, z: number, h: number): number
	local sawa = ctx.settei.sawa
	local e, fukasa = ShiroChikei.sawaOf(ctx, x, z)
	if not sawa or not e or e >= sawa.hirogari then
		return h
	end
	-- 岸から外は、元の地面へなだらかに戻す（土手を割る谷）。通れる範囲の外の岸は少し盛る
	if e >= 0 then
		local mori = sawa.mori
		local moru = 0
		if mori then
			moru = mori.takasa
				* (1 + 0.3 * math.noise(x / 21, z / 21, 65.9))
				* nameraka(mori.kara, mori.made, e)
				* (1 - nameraka(mori.made + 1, mori.modori, e))
				* nameraka(0, mori.hanare, ShiroChikei.tsuroOf(ctx, x, z))
		end
		return math.max(h * nameraka(0, sawa.hirogari, e), moru)
	end
	-- 水の下は、岸の 0 から底の深さへ。通れる範囲の近く（浅瀬）は浅い
	local asase = sawa.asase
	local w = nameraka(asase.kara, asase.made, ShiroChikei.tsuroOf(ctx, x, z))
	local soko = math.min(asase.fukasa, fukasa) + (fukasa - math.min(asase.fukasa, fukasa)) * w
	return -soko * nameraka(0, sawa.kishi - sawa.soko, -e)
end

-- 区画の中の地形の実際の面の高さ。野の土手と沢のほかは 0
function ShiroChikei.takasa(ctx: Ctx, x: number, z: number): number
	local no, hashi = ShiroChikei.noOf(ctx, z)
	if not no then
		return sawaDeKezuru(ctx, x, z, 0)
	end
	local d = ShiroChikei.tsuroOf(ctx, x, z)
	-- 土手の立ち上がりの線は、通れる範囲の縁から DOTE_SUSO〜DOTE_SUSO + 4 の間でゆらす（縁とまっすぐ平行な土手にしない）
	local s = d - ShiroChikei.DOTE_SUSO - 4 * nameraka(-0.3, 0.45, math.noise(x / 29, z / 29, 45.5))
	if s <= 0 then
		return sawaDeKezuru(ctx, x, z, 0)
	end
	local takasa, katamuki = ShiroChikei.doteOf(x, z)
	local h = math.min(s * katamuki, takasa)
	-- 肩から先は、ゆるいうねり
	local saki = math.max(s - takasa / katamuki, 0)
	h += math.min(saki * 0.06, 2.5) + math.noise(x / 55, z / 55, 49.3) * 1.2 * nameraka(0, 12, saki)
	-- 帯の端（堀と門の側）は寝かせる
	h *= nameraka(0, ctx.settei.noHashi or 24, hashi)
	-- 城の部品の足元のまわりは、ゆるい窪み
	h *= nameraka(ShiroChikei.MONO_SUSO, ShiroChikei.MONO_SUSO + ShiroChikei.MONO_HABA, ShiroChikei.monoOf(ctx, x, z))
	return sawaDeKezuru(ctx, x, z, math.max(h, 0))
end

local function hakoKyori(h: Hako, x: number, z: number): number
	local dx = math.max(h.x0 - x, x - h.x1, 0)
	local dz = math.max(h.z0 - z, z - h.z1, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- 曲輪の名前（城の地面の板の名前。城の外なら nil）
function ShiroChikei.obiOf(ctx: Ctx, z: number): string?
	for _, obi in ctx.obi do
		if z >= obi.z0 and z <= obi.z1 then
			return obi.name
		end
	end
	return nil
end

-- 区画の中の地形の上面の材質（Chikei.IRO の表の名前）。h は実際の面の高さ、katamuki は傾き
function ShiroChikei.zairyo(ctx: Ctx, x: number, z: number, h: number, katamuki: number): string
	local n = math.noise(x / 23, z / 23, 51.3)
	local m = math.noise(x / 9, z / 9, 53.9)
	-- 沢の底は砂、岸は石と泥（岸の外の際は、通れる範囲の近くなら道の材質のまま）
	local sawa = ctx.settei.sawa
	local e = ShiroChikei.sawaOf(ctx, x, z)
	if sawa and e and (e < 0 or (e < 3 and ShiroChikei.tsuroOf(ctx, x, z) >= sawa.asase.kara)) then
		if e < -(sawa.kishi - sawa.soko) * 0.6 then
			return if m > 0.45 then "Ground" else "Sand"
		end
		return if m > 0 then "Rock" else "Mud"
	end
	-- 沢の盛った岸は、通れる範囲の近くでは背の高い草（Grass の飾り）を出さない（戦う面の際。#535）
	if sawa and sawa.mori and e and e < sawa.mori.modori and h > 0.6 and ShiroChikei.tsuroOf(ctx, x, z) < 10 then
		return if katamuki > 0.95 and m > 0.25 then "Rock" else "LeafyGrass"
	end
	-- 堀の下と岸
	for _, hako in ctx.mizu do
		local d = hakoKyori(hako, x, z)
		if d <= 0 then
			return "Mud"
		elseif d < 7 + n * 3 then
			return if m > 0.1 then "Mud" else "Ground"
		end
	end
	-- 野の土手
	if h > 0.6 then
		if katamuki > 0.95 then
			return if m > 0.25 then "Rock" else "Ground"
		end
		return if n > 0.3 then "LeafyGrass" else "Grass"
	end
	local tsuro = ShiroChikei.tsuroOf(ctx, x, z)
	local r = D.senKyori(ctx.kumi, x, z)
	local obi = ShiroChikei.obiOf(ctx, z)
	local michi = r < Iga2ShinShiro.MICHI_HABA / 2 - 1.5 + n * 3
	local michiWaki = r < Iga2ShinShiro.MICHI_HABA / 2 + 5 + n * 4
	-- 通れない所（石垣と塀の裏）は、通れる範囲から離れるほど苔と草が混じる
	local koke = tsuro > 8 and n < -0.2 - 0.2 * (1 - nameraka(8, 36, tsuro))
	if obi == "Honmaru" then
		-- 石畳。道は敷石
		if koke then
			return "LeafyGrass"
		end
		return if michi then "Slate" else "Cobblestone"
	elseif obi == "Ninomaru" then
		-- 砂利。道は踏み固めた土
		if michi then
			return "Ground"
		end
		if koke then
			return "LeafyGrass"
		end
		return if m > 0.4 then "Ground" else "Sand"
	elseif obi ~= nil then
		-- 三の丸ほか。乾いた土と砂の斑。道は踏み固めた土で、真ん中にぬかるみの筋
		if r < 2.2 + n * 1.5 then
			return "Mud"
		end
		if michi then
			return "Ground"
		end
		if koke then
			return "LeafyGrass"
		end
		return if math.noise(x / 41, z / 41, 57.1) + m * 0.35 > -0.02 then "Sand" else "Ground"
	end
	-- 城の外。拠点の広場は踏み固めた土に砂の斑、道は真ん中が土とぬかるみ、脇は落ち葉の草
	if tsuro <= 0 then
		for _, s in ctx.kyoten do
			if shikakuKyori(s, x, z) <= 0 then
				if n > 0.24 then
					return "Sand"
				end
				return if n < -0.3 and m > 0.05 then "Mud" else "Ground"
			end
		end
	end
	if michi then
		return if m > 0.3 then "Mud" else "Ground"
	end
	if michiWaki then
		return if m > 0 then "Ground" else "LeafyGrass"
	end
	-- 通れる範囲の縁から土手の裾までは、踏み荒らした土と砂が不規則に混じる
	if tsuro < 9 then
		local k = math.noise(x / 14, z / 14, 59.7) + m * 0.4
		if k > 0.18 then
			return "Ground"
		elseif k < -0.34 then
			return "Sand"
		end
	end
	return if n > 0.34 then "Ground" else "LeafyGrass"
end

-- 傾き（4 離れた高さの差。地形を描くときと同じ）
function ShiroChikei.katamuki(ctx: Ctx, x: number, z: number): number
	local ax = ShiroChikei.takasa(ctx, x + 4, z) - ShiroChikei.takasa(ctx, x - 4, z)
	local az = ShiroChikei.takasa(ctx, x, z + 4) - ShiroChikei.takasa(ctx, x, z - 4)
	return math.sqrt(ax * ax + az * az) / 8
end

-- 区画の中の林の置き方（Hayashi.moriOf へ渡す形）。野の帯の、通れる範囲と城の部品の足元から yoyu より離れた所にだけ置く
-- （幹が道の障壁の内へ入らない。当たりは足さない）。erabu は木の種類の決め方、okenai はそのほかの置けない所
function ShiroChikei.moriDefOf(
	ctx: Ctx,
	kazu: { [string]: number },
	erabu: (x: number, z: number, d: number, roll: number) -> string?,
	okenai: ((x: number, z: number) -> boolean)?,
	yoyu: number?
): any
	return {
		hani = { minX = -ctx.hanX, maxX = ctx.hanX, minZ = -ctx.hanZ, maxZ = ctx.hanZ },
		kazu = kazu,
		kyori = function(x: number, z: number): number
			return ShiroChikei.kyoriOf(ctx, x, z)
		end,
		yoyu = yoyu or 9,
		takasa = function(x: number, z: number): (number, number?)
			return ShiroChikei.takasa(ctx, x, z), nil
		end,
		takasaMax = 60,
		jimen = function(x: number, z: number): number
			return ShiroChikei.takasa(ctx, x, z)
		end,
		katamuki = function(x: number, z: number): number
			return ShiroChikei.katamuki(ctx, x, z)
		end,
		katamukiMax = 2.2,
		okenai = function(x: number, z: number): boolean
			if not ShiroChikei.naka(ctx, x, z) or not ShiroChikei.noOf(ctx, z) then
				return true
			end
			-- 沢の水の上と岸の際には置かない
			local e = ShiroChikei.sawaOf(ctx, x, z)
			if e and e < 2 then
				return true
			end
			return okenai ~= nil and okenai(x, z)
		end,
		erabu = erabu,
		cell = 11,
		seed = 61,
		-- 上限まで取る順は乱数（道の脇だけに寄せず、野に散らす）
		jun = function(m: any, _d: number): number
			return m.seed
		end,
	}
end

----------------------------------------------------------------------------------------------------------------------
-- 床と城の地面の板の出し入れ（道具が呼ぶ。kukaku は区画のフォルダ、shiro は城のフォルダの名前）

local function itaOf(kukaku: any, shiro: string): { any }
	local list = {}
	local floor = kukaku:FindFirstChild("Floor")
	if floor and floor:IsA("BasePart") then
		table.insert(list, floor)
	end
	local folder = kukaku:FindFirstChild(shiro)
	for _, name in ShiroChikei.ITA do
		local group = if folder then folder:FindFirstChild(name) else nil
		for _, d in if group then group:GetDescendants() else {} do
			if d:IsA("BasePart") then
				table.insert(list, d)
			end
		end
	end
	return list
end

-- 床と城の地面の板を見えなくする（当たりはそのまま）。前の Transparency は Attribute に控える。見えなくした数を返す
function ShiroChikei.kakusu(kukaku: any, shiro: string): number
	local kazu = 0
	for _, part in itaOf(kukaku, shiro) do
		if part:GetAttribute(ShiroChikei.MAE) == nil then
			part:SetAttribute(ShiroChikei.MAE, part.Transparency)
		end
		part.Transparency = 1
		kazu += 1
	end
	return kazu
end

-- 見えなくした板を戻す。戻した数を返す
function ShiroChikei.modosu(kukaku: any, shiro: string): number
	local kazu = 0
	for _, part in itaOf(kukaku, shiro) do
		local mae = part:GetAttribute(ShiroChikei.MAE)
		if typeof(mae) == "number" then
			part.Transparency = mae
			part:SetAttribute(ShiroChikei.MAE, nil)
			kazu += 1
		end
	end
	return kazu
end

return ShiroChikei
