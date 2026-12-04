--!strict
-- 伊賀3「甲賀の城攻め」（Iga3）の、甲賀の城の見た目の部品の並び（#240 の PM判断 2026-12-03 14:20・17:10）。骨組みだけ。
-- Roblox に依存しない。伊賀2 の城の部品の表（Iga2ShinShiro.luau）と同じ仕組みで、登録簿（ShiroHyo.luau）からステージの
-- 定義の城の欄（Stages.luau の shiro = "Iga3Shiro"）で引く。組み立ては Iga2ShinShiroKumitate.luau（サーバーの
-- KukakuService.tsukuruShiro と、プレースへ置く道具 tools/place/iga3_kukaku.luau が同じ関数を呼ぶ）。
--
-- 部品の作り方と門の線の決まりは、共通の道具（Iga2ShinShiro.dogu）を使う。ここに持つのは、甲賀の城の置き方だけ
-- - 曲輪の地面: 門の線（同じ z に並ぶ門は 1 本）で仕切った帯ごとに、北から本丸（石畳）・二の丸（砂利）・三の丸（土）。
--   いちばん南の線より南（城の外）は、床の草のまま
-- - 道: つながりの線に沿う帯（門の口もくぐる）
-- - 城壁: 門のある壁の化粧。同じ線に並ぶ門（搦手門・大手門・水門）は、口の真ん中どうしの間で分けて 1 枚の壁に口が並ぶ
--   （Mon.hashiOf と同じ決まり。壁と扉は今までどおり MonService が置く）
-- - 櫓門: 門ごとに、口の両脇の袖と、扉の高さより上の櫓。口の中と扉の高さより下の口の上は空ける
-- - 隅櫓: 門の線が外周の壁に当たる東西の端（線 1 本に 2 つ）
-- - 外周の壁の化粧: 区画の縁の 4 辺
-- - 天守: 敵軍の本陣（本丸）の北西。拠点の範囲と道の外。遠くからも見せる（tooku）
--
-- 灰箱の寸法と道筋を変えない（伊賀2 の表と同じ決まり）
-- - 床は平らなまま。拠点・つながり・門の位置は配置の構成（Haichi.luau の Iga3 の shikenMejirushi）から読み、ここには持たない
-- - 全部品が見た目だけ（組む側が Anchored にし、CanCollide・CanTouch・CanQuery を切る）。当たりは、サーバーが置く床・外周の
--   壁・門の壁と扉が受け持つ
-- - 門の口と道の上には、扉の高さより下に物を置かない。拠点の範囲の中には、平たい物（地面・道）のほか何も置かない
-- - 郭の南北の壁・堀は置かない（サーバーに当たりの壁が無い所を、壁に見せない。docs/map/iga-3.md の「図から替えた所」）
-- - 炎・煙・明かりは無い（AKARI_MAX・HONOO_MAX は 0。攻められる前の城）。松・家・物見櫓・木戸・篝火も無い（骨組み。
--   伊賀3 には道の障壁が無く、区画の中はどこでも歩けるので、当たりの無い物を歩く所へ散らさない）

local Iga2ShinShiro = require("./Iga2ShinShiro")
local Mon = require("./Mon")

local D = Iga2ShinShiro.dogu
local IRO = D.IRO

local Iga3Shiro = {}

Iga3Shiro.VERSION = "2026-12-04.1"
Iga3Shiro.STAGE = "Iga3"
Iga3Shiro.FOLDER = "Shiro"
Iga3Shiro.MARK = "Iga3Shiro"
-- 部品の数の上限（今は 752。城壁 238・櫓門 260・隅櫓 162・天守 71・地面と道 21）
Iga3Shiro.BUHIN_MAX = 1000
-- 明かりと炎は置かない
Iga3Shiro.AKARI_MAX = 0
Iga3Shiro.HONOO_MAX = 0
-- 門の壁（Config.luau の Mon 節）と、平たい物の厚み（伊賀2 の表と同じ値）
Iga3Shiro.KABE_TAKASA = Iga2ShinShiro.KABE_TAKASA
Iga3Shiro.KABE_ATSUSA = Iga2ShinShiro.KABE_ATSUSA
Iga3Shiro.HIRATAI = Iga2ShinShiro.HIRATAI
-- 天守の台の一辺と、敵軍の本陣の範囲の角（北西）から天守の中心までの、西と北への距離
Iga3Shiro.TENSHU_HABA = 44
Iga3Shiro.TENSHU_NISHI = 65
Iga3Shiro.TENSHU_KITA = 10

export type Buhin = Iga2ShinShiro.Buhin
export type Kosei = Iga2ShinShiro.Kosei

-- 部品の水平の箱・高さ・数（伊賀2 の表と同じ数え方）
Iga3Shiro.hakoOf = Iga2ShinShiro.hakoOf
Iga3Shiro.takasaOf = Iga2ShinShiro.takasaOf
Iga3Shiro.kazuOf = Iga2ShinShiro.kazuOf
Iga3Shiro.shuruiOf = Iga2ShinShiro.shuruiOf

-- 曲輪の地面。北の外周の壁からいちばん北の門の線までが本丸、その南の帯が二の丸、その南が三の丸
local OBI = {
	{ name = "Honmaru", color = IRO.ISHIDATAMI, material = "Cobblestone" },
	{ name = "Ninomaru", color = IRO.JARI, material = "Pebble" },
	{ name = "Sannomaru", color = IRO.TSUCHI, material = "Ground" },
}

local function jimen(k: Iga2ShinShiro.Kumi)
	local kosei = k.kosei
	local atsusa = Iga3Shiro.KABE_ATSUSA
	local sen = Mon.senOf(k.monList :: any)
	-- 帯の北の端（壁の内の面）。初めは北の外周の壁、次からは 1 つ北の門の線の壁
	local kita = -kosei.kukakuSizeZ / 2 + atsusa
	for index, item in OBI do
		local minami = sen[index]
		if not minami then
			break
		end
		local hashi = minami.z - atsusa / 2
		if hashi - kita > 1 then
			D.oku(
				k,
				"Jimen",
				item.name,
				0,
				D.JIMEN_UE - 0.1,
				(kita + hashi) / 2,
				kosei.kukakuSizeX - 2 * atsusa,
				0.2,
				hashi - kita,
				item.color,
				item.material
			)
		end
		kita = minami.z + atsusa / 2
	end
end

-- 城壁（門の壁の化粧・櫓門・隅櫓）と外周の壁の化粧。壁の受け持ちと隅櫓の端は、共通の門の線の決まり（D.monKabe・D.sumiMukiOf）
local function jouheki(k: Iga2ShinShiro.Kumi)
	local hanX = k.kosei.kukakuSizeX / 2
	local sumiBango = 0
	-- 北の線から、線の中は西の門から順（同じ線の門の順を、並べ替えの都合に任せない）
	for _, sen in Mon.senOf(k.monList :: any) do
		for _, mon in sen.mon do
			D.monKabe(k, mon, {})
			-- 櫓門。口の両脇の袖と、扉の高さより上の櫓
			local w = D.wakuOf(k, `Yaguramon{mon.id}`, mon.x, mon.z, 0)
			D.monSode(w, mon.haba / 2)
			D.monYagura(w, mon.haba, Iga3Shiro.KABE_TAKASA, false)
			for _, muki in D.sumiMukiOf(k, mon) do
				sumiBango += 1
				local group = `Sumiyagura{mon.id}{if muki < 0 then "Nishi" else "Higashi"}`
				local mune = if sumiBango % 2 == 0 then 0 else 90
				D.sumiyagura(D.wakuOf(k, group, muki * (hanX - D.SUMI_OKU), mon.z, 0), false, false, mune)
			end
		end
	end
	D.sotoKabeMeguri(k)
end

-- 天守（石垣の台と四重。各重に腰板・窓・裳階の屋根、一番上に反りのある屋根と鯱。高さ 73）。遠くからも見せる（tooku）
local TENSHU_KAI = {
	{ haba = 34, takasa = 11 },
	{ haba = 26, takasa = 10 },
	{ haba = 19, takasa = 9 },
	{ haba = 13, takasa = 8 },
}

local function tenshu(k: Iga2ShinShiro.Kumi, tx: number, tz: number)
	local w = D.wakuOf(k, "Tenshu", tx, tz, 0, true)
	local dai = Iga3Shiro.TENSHU_HABA
	D.hako(w, "Ishigaki", 0, 0, 0, dai, 12, dai, IRO.ISHI_KOI, "Cobblestone")
	D.hako(w, "IshigakiUe", 0, 12, 0, dai - 4, 10, dai - 4, IRO.ISHI, "Slate")
	local y = 22
	for kai, item in TENSHU_KAI do
		local hb, tk = item.haba, item.takasa
		D.hako(w, `Kai{kai}`, 0, y, 0, hb, tk, hb, IRO.SHIKKUI, "Plaster")
		D.hako(w, `Kai{kai}Koshi`, 0, y, 0, hb + 0.5, tk * 0.4, hb + 0.5, IRO.KI_KOI, "WoodPlanks")
		D.mado(w, `Kai{kai}Mado`, hb / 2, y + tk * 0.55, hb * 0.5, 2.4, IRO.MADO, "SmoothPlastic")
		y += tk
		local soto = hb + 8
		D.hako(w, `Kai{kai}Noki`, 0, y, 0, soto, 0.7, soto, IRO.KAWARA, "Slate")
		D.sumiSori(w, `Kai{kai}Sori`, 0, y, 0, soto, soto, IRO.KAWARA, "Slate")
		local tsugi = TENSHU_KAI[kai + 1]
		if tsugi then
			D.koshiyane(w, `Kai{kai}Yane`, 0, y + 0.7, 0, soto, soto, tsugi.haba, tsugi.haba, 4, IRO.KAWARA, "Slate")
			y += 0.7
		else
			D.yane(w, "Yane", 0, y + 0.7, 0, soto + 1, soto, 8, 0, IRO.KAWARA, "Slate", {
				sori = true,
				oni = true,
				tsuma = IRO.SHIKKUI,
			})
			for _, muki in { -1, 1 } do
				D.hako(w, "Shachi", muki * (soto / 2 - 1), y + 8.6, 0, 1.2, 2.6, 1.8, IRO.KIN, "Metal", {
					roll = -muki * 16,
				})
			end
		end
	end
end

-- 敵軍の本陣（一番北の本陣）。無ければ nil
local function tekiHonjinOf(k: Iga2ShinShiro.Kumi): Iga2ShinShiro.Kyoten?
	local best: Iga2ShinShiro.Kyoten? = nil
	for _, id in k.ids do
		local item = k.kosei.kyoten[id]
		if k.kosei.honjin[id] and k.kosei.gun[id] == "Tekigun" and (not best or item.z < best.z) then
			best = item
		end
	end
	return best
end

-- 天守を、敵軍の本陣の範囲の北西の角から、西へ TENSHU_NISHI・北へ TENSHU_KITA の所に置く（範囲と、本陣へ入る道の外）
local function tenshuOku(k: Iga2ShinShiro.Kumi)
	local honjin = tekiHonjinOf(k)
	if honjin then
		tenshu(
			k,
			honjin.x - honjin.sizeX / 2 - Iga3Shiro.TENSHU_NISHI,
			honjin.z - honjin.sizeZ / 2 - Iga3Shiro.TENSHU_KITA
		)
	end
end

-- 部品の並びを組む（Roblox に依存しない。同じ構成からは同じ並びを返す。乱数は使わない）
function Iga3Shiro.buhinOf(kosei: Kosei): { Buhin }
	local k = D.kumiOf(kosei, 240)
	-- 炎と明かりは割り当てない
	k.honoo, k.akari = {}, {}
	jimen(k)
	for _, suji in k.suji do
		D.michiOku(k, suji)
	end
	jouheki(k)
	tenshuOku(k)
	return k.list
end

-- 配置の構成（Haichi.luau の定義）から、読む形を作る
function Iga3Shiro.koseiOf(haichi: any): Kosei?
	return D.koseiOf(haichi)
end

return Iga3Shiro
