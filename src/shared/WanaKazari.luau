--!strict
-- 罠の地域にかかる拠点の飾り（#373。本人 2026-12-06「おえんが罠を張った拠点は蜘蛛の巣とか糸とかでベタベタにしといて
-- 欲しい」）。Roblox に依存しない。
--
-- 窮地の行（Dankai.luau の kyuchi）の見た目の種類 mitame → 飾りの種類、の表 HYO で引き、行の罠の地域（chiiki）にかかる拠点に
-- 飾りを並べる（kyotenOf → narabe）。拠点 ID・ステージ ID・人物では分けない。伏兵・狐火の飾りは今は無い（HYO に行と並べ方を
-- 足せば、同じ口で効く）。城の部品の表は、並べ終えた後に narabe を呼んで、並びの後ろへ足す（前の行の順と値は変えない）。
-- 出撃の時から置いてあり、罠が済んでも（おえんを倒しても）残る。どれも見た目だけで、炎・明かりを足さない
--
-- 蜘蛛の巣（Kumonosu。糸の罠）。部品の数は呼ぶ側の予算の内（拠点ごとに等分）
-- - 床の巣: 拠点の範囲と柵の内の帯・柵の外のすぐの地面を覆う、大きな透明な板 1 枚。上の面に乱れた巣と円網の画像を
--   くり返して重ねる（Texture。平たい物なので戦う広さを削らない）
-- - 角の巣: 柵の角に斜めに張った透明な板 1 枚。表と裏に乱れた巣の画像
-- - 面の巣: 柵の内の面に沿う透明な板 1 枚（陣幕の上の端より上、柵の切り立った面の上の端より下）。表と裏に円網の画像。
--   陣幕の両端の上（陣幕の上の隅）を先に、残りは柵に沿って間隔を空けて
-- - 渡し糸: 柵の角を斜めに渡る糸（たわませた 2 本の棒）
-- - 垂れ糸: 柵の上の端から垂れる糸 2 本の束
-- 画像は Config の ShiroHari 節（Kumonosu・KumonosuMidare。ID が 0 の間は板だけで何も見えない）。糸の色と光り方は、おえんの
-- 糸（Config の Kata 節の KariOen の OenIto の Enshutsu.Iro。白銀の Neon）とそろえる（検査が照らす）
--
-- 置き方の決まり（陣の飾り #351 と同じ帯）: 平たくない物は柵の内の面から KADO 以内（拠点の範囲の縁から内へ 2 まで）の通れる
-- 範囲の中で、道の帯・足場・通路・門の口・小物を置かない四角（サーバーが置く物の周り。見通しの帯は、その高さより低い物だけ
-- 置ける）にかけない。ほかの城の部品と立体で重ねない（ShiroJama）

local Iga2ShinShiro = require("./Iga2ShinShiro")
local MichiShoheki = require("./MichiShoheki")
local Mon = require("./Mon")
local ShiroJama = require("./ShiroJama")

local D = Iga2ShinShiro.dogu

type Kumi = Iga2ShinShiro.Kumi
type Waku = Iga2ShinShiro.Waku

local WanaKazari = {}

-- 床の巣を張らない、兵の体の型紙（Haichi の部隊の heiKarada）。この兵の部隊の持ち場（部隊の kyoten）の拠点は、床の巣の板を
-- 置かない（本人 2026-12-07「いずなが出てくる拠点、蜘蛛の糸の床なくしとくか」「管狐が見にくいからさ」。白い管狐が白い巣に
-- 紛れる。角・面の巣と糸は残す）
WanaKazari.YUKA_NUKI_KARADA = {
	Kudagitsune = true,
} :: { [string]: boolean }

-- 窮地の行の見た目の種類 → 飾りの種類
WanaKazari.HYO = {
	Ito = "Kumonosu",
} :: { [string]: string }

-- 糸の色（おえんの糸の Iro と同じ値）・素材・透明度・太さ
WanaKazari.ITO_IRO = { 236, 242, 255 }
WanaKazari.ITO_SOZAI = "Neon"
WanaKazari.ITO_TOMEI = 0.2
WanaKazari.ITO_FUTOSA = 0.1

-- 蜘蛛の巣の寸法（スタッド）。柵の切り立った面の上の端は 17（Config の MichiShoheki 節の Takasa）、陣幕の上の端は 10.5
WanaKazari.KUMONOSU = {
	-- 床の巣（本人 2026-12-06「床につけるイメージでもっとべたべたにしよか」）。板が拠点の範囲からはみ出す長さ（柵の内の面は 2、
	-- 柵の外の面は 6）と、板の上の面の高さ（道の帯のいちばん上 0.18・曲輪の地面 0.05 より 0.12 上。足は 0 に立つので、巣は
	-- 足首の下に見える）
	YUKA_HAMIDASHI = 10,
	YUKA_UE = 0.3,
	-- 床の巣に重ねる画像（下から順）。tile は 1 枚の一辺（スタッド）、zure はずらす長さ（U, V）。乱れた巣を大きさとずれを替えて
	-- 2 枚重ね、円網を所々に
	YUKA_KASANE = {
		{ gazo = "KumonosuMidare", tile = 20, zure = { 0, 0 } },
		{ gazo = "KumonosuMidare", tile = 31, zure = { 7, 13 } },
		{ gazo = "Kumonosu", tile = 46, zure = { 13, 29 } },
	},
	-- 角の巣・渡し糸が角から柵に沿って届く長さ（KADO 以内が柵の内の面からの帯）。角の巣の下の端の高さと高さ
	KADO = 3.8,
	KADO_SHITA = 9.6,
	KADO_TAKASA = 7,
	-- 面の巣の一辺・下の端の高さ・柵の内の面からの距離・置く間隔と、拠点ごとの数の上限
	MEN = 6,
	MEN_SHITA = 10.8,
	MEN_OKU = 0.12,
	MEN_KANKAKU = 10,
	MEN_MAX = 14,
	-- 渡し糸の高さ（両端）とたわみ、拠点ごとの数の上限
	WATASHI_Y = 16.9,
	WATASHI_TARUMI = 1.4,
	WATASHI_MAX = 4,
	-- 垂れ糸の上の端の高さ・柵の内の面からの距離・束の 2 本の間と長さ・置く間隔
	TARE_UE = 17.1,
	TARE_OKU = 0.3,
	TARE_AIDA = 0.7,
	TARE_NAGASA = { 5.5, 3.6, 7.2, 4.4 },
	TARE_KANKAKU = 9,
	-- 門の線（門の壁の真ん中）からこの距離より近い、線に沿う柵には置かない（陣の飾りと同じ）
	MON_AKI = 11.5,
}

-- 平たくない飾りの板の厚み
local ITA_ATSUSA = 0.1
local ITA_IRO = { 255, 255, 255 }
local MEN_RYOMEN = { "Front", "Back" }
local MEN_UE = { "Top" }

export type Kyoten = { x: number, z: number, sizeX: number, sizeZ: number }
-- 飾る拠点と飾りの種類
export type Mato = { kyoten: string, shu: string }
-- 拠点 ID → 飾りの名前 → 部品の数
export type Uchiwake = { [string]: { [string]: number } }

-- 窮地の行の並び kyuchi（Dankai.Kyuchi）から、飾る拠点と種類を引く。罠の地域（拠点 chiiki.kyoten の中心から zure、大きさ
-- size）が範囲にかかる拠点を、ids の順に並べる（同じ拠点と種類は 1 つ）。HYO に無い見た目の行は飾らない
function WanaKazari.kyotenOf(kyuchi: { any }, kyoten: { [string]: Kyoten }, ids: { string }): { Mato }
	local kakaru: { [string]: { string } } = {}
	for _, gyo in kyuchi do
		local shu = WanaKazari.HYO[gyo.mitame]
		local moto = kyoten[gyo.chiiki.kyoten]
		if not shu or not moto then
			continue
		end
		local cx, cz = moto.x + gyo.chiiki.zure.x, moto.z + gyo.chiiki.zure.z
		local hx, hz = gyo.chiiki.size.x / 2, gyo.chiiki.size.z / 2
		for _, id in ids do
			local item = kyoten[id]
			local ix, iz = item.sizeX / 2, item.sizeZ / 2
			if item.x - ix < cx + hx and item.x + ix > cx - hx and item.z - iz < cz + hz and item.z + iz > cz - hz then
				local list = kakaru[id]
				if not list then
					list = {}
					kakaru[id] = list
				end
				if not table.find(list, shu) then
					table.insert(list, shu)
				end
			end
		end
	end
	local result: { Mato } = {}
	for _, id in ids do
		for _, shu in kakaru[id] or {} do
			table.insert(result, { kyoten = id, shu = shu })
		end
	end
	return result
end

type Saku = {
	ax: number,
	az: number,
	dx: number,
	dz: number,
	nx: number,
	nz: number,
	nagasa: number,
	kadoA: boolean,
}

-- 柵の区間の上の、始まりから t・内へ oku の点
local function tenOf(saku: Saku, t: number, oku: number): (number, number)
	return saku.ax + saku.dx * t - saku.nx * oku, saku.az + saku.dz * t - saku.nz * oku
end

-- 枠。原点は柵の区間の上の t、u は区間の向き、v は拠点の内
local function sakuWakuOf(k: Kumi, group: string, saku: Saku, t: number): Waku
	local x, z = tenOf(saku, t, 0)
	return D.wakuOf(k, group, x, z, math.deg(math.atan2(-saku.dz, saku.dx)))
end

-- 拠点 id の柵の区間（門の線に沿う区間を除く）
local function sakuListOf(k: Kumi, id: string): { Saku }
	local sen = Mon.senOf(k.monList :: any)
	local result: { Saku } = {}
	for _, kabe in k.hani.kabe do
		if kabe.kind ~= "Saku" or kabe.shikaku ~= `Kyoten:{id}` then
			continue
		end
		local dx, dz = kabe.bx - kabe.ax, kabe.bz - kabe.az
		local nagasa = math.sqrt(dx * dx + dz * dz)
		local monChikai = false
		for _, item in sen do
			if math.abs(dz) < 0.01 and math.abs(kabe.az - item.z) < WanaKazari.KUMONOSU.MON_AKI then
				monChikai = true
			end
		end
		if nagasa < 0.5 or monChikai then
			continue
		end
		table.insert(result, {
			ax = kabe.ax,
			az = kabe.az,
			dx = dx / nagasa,
			dz = dz / nagasa,
			nx = kabe.nx,
			nz = kabe.nz,
			nagasa = nagasa,
			kadoA = kabe.nobashiA > 0,
		})
	end
	return result
end

-- 拠点 id に蜘蛛の巣を並べる（部品 yosan まで）。置いた部品の数を種類ごとに返す
local function kumonosu(
	k: Kumi,
	jama: ShiroJama.Jama,
	sakeru: { { number } },
	id: string,
	yosan: number,
	yukaNashi: boolean
): { [string]: number }
	local K = WanaKazari.KUMONOSU
	local group = `Kumonosu{id}`
	local kyoten = k.kosei.kyoten[id]
	local kazu: { [string]: number } = {}
	local tsukatta = 0
	local ito = { transparency = WanaKazari.ITO_TOMEI }
	-- 小物を置かない四角にかかるか（ue は物の上の端の高さ。見通しの帯は、その高さより低い物を置ける）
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
	-- 点が、道の帯・足場・通路の中（縁から 0.3 外まで）か
	local function michiNaka(x: number, z: number): boolean
		for _, shikaku in k.hani.shikaku do
			if shikaku.kind == "Michi" or shikaku.kind == "Ashiba" or shikaku.kind == "Tsuro" then
				local px, pz = x - shikaku.x, z - shikaku.z
				local u, v = px * shikaku.ux + pz * shikaku.uz, -px * shikaku.uz + pz * shikaku.ux
				if math.abs(u) < shikaku.hu + 0.3 and math.abs(v) < shikaku.hv + 0.3 then
					return true
				end
			end
		end
		return false
	end
	-- 足した行 from〜の置き方の決まり（頭の「置き方の決まり」）
	local function yoi(from: number): boolean
		if tsukatta + (#k.list - from + 1) > yosan then
			return false
		end
		for index = from, #k.list do
			local buhin = k.list[index]
			local x0, x1, z0, z1, y0, y1 = ShiroJama.hakoOf(buhin)
			if y1 <= Iga2ShinShiro.HIRATAI then
				-- 床の巣は、拠点の範囲から YUKA_HAMIDASHI まで
				local hx, hz = kyoten.sizeX / 2 + K.YUKA_HAMIDASHI, kyoten.sizeZ / 2 + K.YUKA_HAMIDASHI
				if x0 < kyoten.x - hx or x1 > kyoten.x + hx or z0 < kyoten.z - hz or z1 > kyoten.z + hz then
					return false
				end
				continue
			end
			if y0 < 0 or ShiroJama.aru(jama, x0, x1, z0, z1, y0, y1) or sakeruKakaru(x0, x1, z0, z1, y1) then
				return false
			end
			-- 範囲の縁から内へ 2 より先へ出ない
			local hx, hz = kyoten.sizeX / 2 - 2, kyoten.sizeZ / 2 - 2
			if x0 < kyoten.x + hx and x1 > kyoten.x - hx and z0 < kyoten.z + hz and z1 > kyoten.z - hz then
				return false
			end
			for _, mon in k.monList do
				local han = mon.haba / 2
				if x0 < mon.x + han and x1 > mon.x - han and z0 < mon.z + 12 and z1 > mon.z - 12 then
					return false
				end
			end
			local nx, nz = math.max(1, math.ceil((x1 - x0) / 2)), math.max(1, math.ceil((z1 - z0) / 2))
			for ix = 0, nx do
				for iz = 0, nz do
					local x, z = x0 + (x1 - x0) * ix / nx, z0 + (z1 - z0) * iz / nz
					if not MichiShoheki.contains(k.hani, x, z, 0) or michiNaka(x, z) then
						return false
					end
				end
			end
		end
		return true
	end
	-- tsukuru で足してみて、決まりに合えば残して数える（合わなければ足した行を外す）
	local function oku(shu: string, tsukuru: () -> ()): boolean
		local from = #k.list + 1
		if not ShiroJama.tameshi(jama, k, group, tsukuru, yoi) then
			return false
		end
		local n = #k.list - from + 1
		tsukatta += n
		kazu[shu] = (kazu[shu] or 0) + n
		return true
	end
	local function hari(gazo: string, men: { string }): { Iga2ShinShiro.Hari }
		return { { men = men, gazo = gazo, iro = WanaKazari.ITO_IRO } }
	end

	-- 床の巣（拠点の範囲と柵の内の帯・柵の下と外のすぐの地面を、大きな透明な板 1 枚で覆う。上の面に巣の画像をくり返して
	-- 重ねる。Texture は部品に数えない）
	local yukaHaba = kyoten.sizeX + 2 * K.YUKA_HAMIDASHI
	local yukaOku = kyoten.sizeZ + 2 * K.YUKA_HAMIDASHI
	-- 床の巣を張らない拠点（yukaNashi。WanaKazari.YUKA_NUKI_KARADA）は板を置かない
	local yukaTsukuru = function()
		local kasane: { Iga2ShinShiro.Hari } = {}
		for _, item in K.YUKA_KASANE do
			table.insert(kasane, {
				men = MEN_UE,
				gazo = item.gazo,
				iro = WanaKazari.ITO_IRO,
				tile = { item.tile, item.tile, item.zure[1], item.zure[2] },
			})
		end
		local w = D.wakuOf(k, group, kyoten.x, kyoten.z, 0)
		D.hako(w, "SuYuka", 0, K.YUKA_UE - ITA_ATSUSA, 0, yukaHaba, ITA_ATSUSA, yukaOku, ITA_IRO, "SmoothPlastic", {
			transparency = 1,
			hari = kasane,
		})
	end
	if not yukaNashi then
		oku("Yuka", yukaTsukuru)
	end

	local sakuList = sakuListOf(k, id)
	-- 角の巣と渡し糸（出っ張った角。区間の始まりの側）
	local watashi = 0
	for _, saku in sakuList do
		if not saku.kadoA then
			continue
		end
		local kado = K.KADO
		oku("Kado", function()
			local w = sakuWakuOf(k, group, saku, 0)
			D.hako(
				w,
				"SuKado",
				kado / 2,
				K.KADO_SHITA,
				kado / 2,
				kado * math.sqrt(2) - 0.2,
				K.KADO_TAKASA,
				ITA_ATSUSA,
				ITA_IRO,
				"SmoothPlastic",
				{
					yaw = 45,
					transparency = 1,
					hari = hari("KumonosuMidare", MEN_RYOMEN),
				}
			)
		end)
		if watashi < K.WATASHI_MAX then
			local naka = K.WATASHI_Y - K.WATASHI_TARUMI
			local m = kado * 0.45
			if
				oku("Watashi", function()
					local w = sakuWakuOf(k, group, saku, 0)
					D.bo(
						w,
						"Watashi",
						kado,
						K.WATASHI_Y,
						0.15,
						m,
						naka,
						m,
						WanaKazari.ITO_FUTOSA,
						WanaKazari.ITO_IRO,
						WanaKazari.ITO_SOZAI
					)
					D.bo(
						w,
						"Watashi",
						m,
						naka,
						m,
						0.15,
						K.WATASHI_Y,
						kado,
						WanaKazari.ITO_FUTOSA,
						WanaKazari.ITO_IRO,
						WanaKazari.ITO_SOZAI
					)
				end)
			then
				watashi += 1
			end
		end
	end
	-- 渡し糸は、組んだ後に透明度を付ける（D.bo は透明度を持たないので、足した行に入れる）
	local function itoTomei()
		for index = #k.list, 1, -1 do
			local buhin = k.list[index]
			if buhin.group ~= group then
				break
			end
			if buhin.material == WanaKazari.ITO_SOZAI then
				buhin.transparency = ito.transparency
			end
		end
	end
	itoTomei()

	-- 面の巣。陣幕（陣の飾りの Maku）の両端の上を先に、残りは柵に沿って間隔を空けて
	local menT: { [Saku]: { number } } = {}
	local function menOku(saku: Saku, t: number): boolean
		local han = K.MEN / 2
		if t < han + 0.5 or t > saku.nagasa - han - 0.5 then
			return false
		end
		for _, mae in menT[saku] or {} do
			if math.abs(mae - t) < K.MEN + 1 then
				return false
			end
		end
		local ok = oku("Men", function()
			local w = sakuWakuOf(k, group, saku, t)
			D.hako(w, "SuMen", 0, K.MEN_SHITA, K.MEN_OKU, K.MEN, K.MEN, ITA_ATSUSA, ITA_IRO, "SmoothPlastic", {
				transparency = 1,
				hari = hari("Kumonosu", MEN_RYOMEN),
			})
		end)
		if ok then
			local list = menT[saku] or {}
			menT[saku] = list
			table.insert(list, t)
		end
		return ok
	end
	local menKazu = 0
	local jinGroup = `Jin{id}`
	for _, saku in sakuList do
		for _, buhin in k.list do
			if menKazu >= K.MEN_MAX then
				break
			end
			if
				buhin.group ~= jinGroup
				or string.sub(buhin.name, 1, 4) ~= "Maku"
				or string.sub(buhin.name, 1, 7) == "MakuMon"
			then
				continue
			end
			local px, pz = buhin.x - saku.ax, buhin.z - saku.az
			local t = px * saku.dx + pz * saku.dz
			local okuyuki = -(px * saku.nx + pz * saku.nz)
			if okuyuki < 0 or okuyuki > 1.5 or t < 0 or t > saku.nagasa then
				continue
			end
			for _, muki in { -1, 1 } do
				if menKazu < K.MEN_MAX and menOku(saku, t + muki * (buhin.sx / 2 - K.MEN / 2)) then
					menKazu += 1
				end
			end
		end
	end
	for _, saku in sakuList do
		local t = K.MEN / 2 + 1
		while t <= saku.nagasa - K.MEN / 2 - 0.5 and menKazu < K.MEN_MAX do
			if menOku(saku, t) then
				menKazu += 1
				t += K.MEN_KANKAKU
			else
				t += 2
			end
		end
	end

	-- 垂れ糸（2 本の束。予算の残りまで）。柵の区間を順に回り、区間ごとに始まりから TARE_KANKAKU ずつ進める
	local bango = 0
	local tList: { number } = {}
	for index in sakuList do
		tList[index] = K.TARE_KANKAKU / 2
	end
	local nokori = true
	while nokori and yosan - tsukatta >= 2 do
		nokori = false
		for index, saku in sakuList do
			local t = tList[index]
			if t > saku.nagasa - 1.2 or yosan - tsukatta < 2 then
				continue
			end
			nokori = true
			tList[index] = t + K.TARE_KANKAKU
			bango += 1
			local a = K.TARE_NAGASA[(bango - 1) % #K.TARE_NAGASA + 1]
			local b = K.TARE_NAGASA[bango % #K.TARE_NAGASA + 1]
			oku("Tare", function()
				local w = sakuWakuOf(k, group, saku, t)
				local f = WanaKazari.ITO_FUTOSA
				D.hako(w, "Tare", 0, K.TARE_UE - a, K.TARE_OKU, f, a, f, WanaKazari.ITO_IRO, WanaKazari.ITO_SOZAI, ito)
				D.hako(
					w,
					"Tare",
					K.TARE_AIDA,
					K.TARE_UE - b,
					K.TARE_OKU,
					f,
					b,
					f,
					WanaKazari.ITO_IRO,
					WanaKazari.ITO_SOZAI,
					ito
				)
			end)
		end
	end
	return kazu
end

-- 城の見た目の並び k（ほかの物を全部並べた後）の後ろへ、飾る拠点 mato の飾りを足す。sakeru は小物を置かない四角（5 つ目に
-- 高さを持つ箱は見通しの帯）、yosan は部品の数の上限（拠点ごとに等分）。拠点ごとの内訳を返す
-- 床の巣を張らない拠点（YUKA_NUKI_KARADA の兵の部隊の持ち場）。butai はそのステージの部隊の並び（Haichi の butai）
function WanaKazari.yukaNukiOf(butai: { { kyoten: string?, heiKarada: string? } }): { [string]: boolean }
	local nuki: { [string]: boolean } = {}
	for _, b in butai do
		if b.kyoten and b.heiKarada and WanaKazari.YUKA_NUKI_KARADA[b.heiKarada] then
			nuki[b.kyoten] = true
		end
	end
	return nuki
end

-- yukaNuki は床の巣を張らない拠点（yukaNukiOf。省くと全部に張る）
function WanaKazari.narabe(
	k: Kumi,
	sakeru: { { number } },
	mato: { Mato },
	yosan: number,
	yukaNuki: { [string]: boolean }?
): Uchiwake
	local uchiwake: Uchiwake = {}
	if #mato == 0 then
		return uchiwake
	end
	local jama = ShiroJama.new(k.list)
	local hitotsu = math.floor(yosan / #mato)
	for _, item in mato do
		if item.shu == "Kumonosu" then
			uchiwake[item.kyoten] =
				kumonosu(k, jama, sakeru, item.kyoten, hitotsu, (yukaNuki or {})[item.kyoten] == true)
		end
	end
	return uchiwake
end

return WanaKazari
