--!strict
-- ロビー（Workspace.Lobby）を屋敷の庭園にする道具（#337）。季節は秋の紅葉。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune の検査（lobby_teien.spec.luau）からも読む。
--
-- 置く物（どれも出る場所 SpawnLocation の中心を (0, 0)、前を −Z、右を +X とした場所。地面の高さは SpawnLocation の下の面）
-- - Workspace.Lobby.Teien（Folder）: 地面・砂利・濡れ縁・飛び石・母屋と縁側・表門・築地塀・枯山水・池・太鼓橋・灯籠・鹿威し・
--   出陣の庭（幟と陣幕）・松と紅葉・刈り込み・庭石・遠くの山の影。1 つの物を 1 つの Model にまとめ、ModelStreamingMode は Atomic
-- - Workspace.Lobby.Boshu（Folder）: 募集エリアの目印 3 つ（Niwa1〜Niwa3。14 × 14 の石畳の薄い板）。BoshuService.yomuMejirushi が
--   直下の BasePart を全部エリアとして読むので、目印のほかは入れない
-- - スクリプト・火と煙の粒・画像とメッシュの ID は作らない。明かり（PointLight）は灯籠の 6 つ
--
-- 並び（見取り図。#422 で出陣の庭を正面へ、高札をその奥へ移した）
-- - 後ろ（+Z）: 母屋（壁 z 19〜44、x ±60）と縁側（z 9〜19）。当たりのある壁は出る場所の 19 後ろ（カメラの寄りを起こさない）
-- - 正面: 出陣の庭（募集エリア。BOSHU_AREA の 3 つを横一列。真ん中が真正面）。濡れ縁の先に石畳、庭ごとに入口（手前の縁の切れ目・
--   敷石・金の矢印・石柱と幟 2 本）。左右と奥の角は陣幕で囲み、手前と奥の真ん中は空ける
-- - その奥: 操作の高札（#277）と、チャージ攻撃と守りの高札（#335。#422 で絵 2 枚ずつの 2 枚に分けた）の 3 枚。場所は
--   lobby_kosatsu_oku.luau が決め、この道具はプレースの板（KOSATSU の名前のうち、ある物）を読むだけ。
--   板の手前 22 は読む場所で、当たりのある物を置かない（庭の奥の縁と板の間は、近くで読む砂利の広場）
-- - 左手: 枯山水（x −72〜−46、z −28〜0）。右手: 池（x 106〜146、z −16〜8）と朱の太鼓橋
-- - 奥: 表門（z −57。閉じた二階門）、築地塀（x −86〜162、z −58〜50）、塀の外に木と山の影
--
-- 触ってよい既存の物は床（Workspace.Lobby.Floor）だけ。消さずに ServerStorage の控えへ移す。SpawnLocation と高札（Kosatsu・
-- Kosatsu2・Kosatsu3）には触れない（場所を読むだけ）。高札を動かすのは lobby_kosatsu_oku.luau で、この道具より先に流す
--
-- 使い方
-- - MODE "check": 何も変えない。親なしで全部組んで、部品の数・明かりの数・包む箱・区画との間・読む場所と通り道・出陣の庭と
--   高札の重なり・高札の見通しの検査の結果と、物ごとの中心・大きさ・部品の数を返す
-- - MODE "place": 検査が通ったときだけ置く。前に置いた庭（Teien・Boshu）と床（Floor）は ServerStorage.LobbyTeienHokan.<時刻> へ
--   移す（消さない）。Teien の Attribute の Jotai が "sumi" になれば済み
-- - MODE "remove": 庭を ServerStorage.LobbyTeienHokan.<時刻> へ移し、控えの床（Floor）をロビーへ戻す
-- - 保存せずに試すとき: TAMESHI を true にし、テストプレイのサーバーで流す（止めれば戻る）。募集エリアを試すなら、置いた後で
--   窓口の SetBoshu を有効にする（BoshuService は募集が有効になって最初の回に目印を読む。先に有効なら一度切って入れ直す）
-- - 返り値の "WARN: Baseplate ..." は、Workspace.Baseplate の上の面が塀の外の地面・池の底より上にあるという知らせ（置くのは
--   止めない。IKE_FUKASA・SOTO_SAGARI を小さくするか、Baseplate を下げる）
-- - 返す文字と Attribute の値は ASCII だけ（execute_luau の返り値に日本語を入れると時間切れになることがある）

-- 流す人が変える値
local MODE: "check" | "place" | "remove" = "check"
-- テストプレイのサーバーで保存せずに試すときだけ true にする（編集中に true のままだと止まる）
local TAMESHI = false

-- Lune の検査から読むときは game が無いので、Roblox の型と Instance を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local Instance = if roblox then roblox.Instance else Instance
local Vector3 = if roblox then roblox.Vector3 else Vector3
local CFrame = if roblox then roblox.CFrame else CFrame
local Color3 = if roblox then roblox.Color3 else Color3
local Enum = if roblox then roblox.Enum else Enum

local LobbyTeien = {}

LobbyTeien.PLACE_ID = 115094692564083
LobbyTeien.VERSION = "2026-12-08.1"
LobbyTeien.NAME = "Teien"
LobbyTeien.BOSHU = "Boshu"
LobbyTeien.HOKAN = "LobbyTeienHokan"
LobbyTeien.MOTO = "tools/place/lobby_teien.luau (#337)"
-- 上限（#337 の受け入れ条件 4・6）
LobbyTeien.BUHIN_MAX = 1500
LobbyTeien.AKARI_MAX = 6
LobbyTeien.HANARE_MIN = 1024
-- 高札の板の手前の、読む場所の奥行き
LobbyTeien.YOMU = 22
-- 通り道の幅と、出る場所の周りの空き（前と左右。後ろは出る場所の縁まで）
LobbyTeien.MICHI_HABA = 8
LobbyTeien.SPAWN_MAWARI = 12
-- これより低い当たりは床として数える（地面からの高さ）
LobbyTeien.YUKA_TAKASA = 0.3
-- 募集エリア（出陣の庭）。出る場所からの x・z と一辺。#422 で出る場所の正面に横一列（真ん中が真正面）。場所を直すのはここ。
-- z は中心（手前の縁が 13、奥の縁が 27。出た体から真ん中の柱まで 20 = Config の Boshu 節の ChikaKyori + ChikaHaba で、
-- 柱が薄くならない）。x の間は 22（となりとの空き 8。柱の間に操作の高札が収まる広さ。カメラから手前の外の角まで
-- 49 度で、16:9 の画面の端 51 度の内。iPad の 45 度では手前の外の角だけ切れる）。
-- 変えたら lobby_kosatsu_oku.luau の NIWA も同じ値にする（検査が照らす）
LobbyTeien.BOSHU_HEN = 14
LobbyTeien.BOSHU_AREA = {
	{ id = "Niwa1", x = -22, z = -20 },
	{ id = "Niwa2", x = 0, z = -20 },
	{ id = "Niwa3", x = 22, z = -20 },
}
-- 出陣の庭の入口（手前の縁の切れ目）の幅、幟の高さ、陣幕の上の端の高さ、石畳の手前の端（濡れ縁の先）の z
LobbyTeien.IRIGUCHI = 6
LobbyTeien.NOBORI = 6.4
LobbyTeien.MAKU = 4.8
LobbyTeien.ISHIDATAMI = -9.5
-- 高札の見通しを確かめるカメラ（lobby_kosatsu_oku.luau と同じ。体の後ろ ushiro・地面から takasa。庭の手前は縁から TEMAE 手前）
LobbyTeien.CAMERA = { ushiro = 12.1, takasa = 8.7 }
LobbyTeien.TEMAE = 1
-- 高札の Model の名前（プレースから読む。無い名前は飛ばす。lobby_kosatsu_oku.luau の FUDA_HYO と同じ並びで、検査が照らす）
LobbyTeien.KOSATSU = { "KosatsuKb", "Kosatsu", "Kosatsu2", "Kosatsu3" }
-- 区画の目印の名前（src/shared/Mejirushi.luau と同じ。検査が照らす）と、伊賀1 の地形の範囲（iga1_keshiki.luau の CHIKEI）
LobbyTeien.STAGES = "Stages"
LobbyTeien.MEJIRUSHI = "Mejirushi"
LobbyTeien.BOUNDS = "Bounds"
LobbyTeien.IGA1_CHIKEI = { x0 = 1976, x1 = 4024, z0 = -1472, z1 = 1216 }
-- 池の穴と塀（出る場所からの x・z）
LobbyTeien.IKE = { x0 = 106, x1 = 146, z0 = -16, z1 = 8 }
LobbyTeien.HEI = { x0 = -86, x1 = 162, z0 = -58, z1 = 50 }
-- 表門を元の場所（中心 z −51）から奥へ下げる量（#422。高札を庭の奥へ置くので、腰の屋根の先 z −39 を板より奥へ）
LobbyTeien.MON_OKU = 6
-- 池の底と、塀の外の地面が、庭の地面より下がる量。今のロビーの地面は y 1 で、Baseplate の上の面が y 0 にあっても
-- 両方がその上に出る（同じ面で重ねない）
LobbyTeien.IKE_FUKASA = 0.75
LobbyTeien.SOTO_SAGARI = 0.8

local IRO = {
	Koke = { 88, 106, 64 },
	Soto = { 70, 86, 56 },
	Doro = { 70, 66, 54 },
	Jari = { 178, 172, 158 },
	Tsuchi = { 150, 132, 102 },
	Suna = { 228, 224, 212 },
	SunaKage = { 200, 196, 184 },
	Ishi = { 148, 146, 138 },
	IshiKoi = { 104, 104, 100 },
	Ki = { 66, 48, 34 },
	Kuro = { 40, 30, 26 },
	Ita = { 128, 92, 60 },
	Tobira = { 58, 40, 30 },
	Shoji = { 238, 232, 216 },
	Kabe = { 206, 194, 170 },
	Shiro = { 232, 228, 218 },
	Kawara = { 58, 56, 60 },
	Shu = { 196, 58, 36 },
	ShuKoi = { 164, 48, 32 },
	Kin = { 190, 150, 60 },
	Akari = { 255, 190, 120 },
	Mizu = { 64, 104, 112 },
	Kon = { 36, 40, 60 },
	Take = { 128, 150, 74 },
	Ha = { 62, 92, 56 },
	Matsu = { { 60, 90, 56 }, { 68, 98, 60 } },
	Momiji = { { 176, 52, 34 }, { 204, 96, 40 }, { 150, 38, 30 }, { 214, 140, 52 } },
	Sugi = { { 58, 86, 56 }, { 52, 78, 54 } },
	Yama = { { 84, 98, 104 }, { 118, 130, 138 } },
}

export type Env = {
	placeId: number,
	isRunning: boolean,
	workspace: Instance,
	serverStorage: Instance,
	-- 控えのフォルダ名に使う時刻（YYYYMMDD-HHMMSS）
	now: () -> string,
	-- まとまりを親に付ける合間に 1 コマ休む（Studio を固めない）
	yasumu: () -> (),
}
export type Kumi = { teien: { any }, boshu: { any } }
export type Zone = { name: string, x0: number, x1: number, z0: number, z1: number }
export type Michi = { name: string, ax: number, az: number, bx: number, bz: number }
export type Kekka = {
	model: number,
	buhin: number,
	akari: number,
	hako: { x0: number, x1: number, z0: number, z1: number },
	tonari: string?,
	aida: number,
	mondai: { string },
}

-- 組んでいる間の基準（出る場所の真下の地面）と、組んだ Model の並び
local kijun: any = CFrame.new()
local narabi: { any } = {}

local function randOf(seed: number): () -> number
	local s = seed % 2147483647
	return function(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

local function mono(name: string): any
	local model = Instance.new("Model")
	model.Name = name;
	(model :: any).ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	table.insert(narabi, model)
	return model
end

-- 部品 1 つ。cf は基準からの CFrame。atari が true のときだけ当たりを持つ
local function buhin(
	m: any,
	name: string,
	size: any,
	cf: any,
	iro: { number },
	zai: any,
	atari: boolean?,
	kata: any?
): any
	local part = Instance.new("Part")
	part.Name = name
	if kata then
		part.Shape = kata
	end
	part.Anchored = true
	part.CanCollide = atari == true
	part.CanQuery = atari == true
	part.CanTouch = false
	part.Size = size
	part.CFrame = kijun * cf
	part.Color = Color3.fromRGB(iro[1], iro[2], iro[3])
	part.Material = zai
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = m
	return part
end

-- 箱。x・z は中心、y は下の面の高さ
local function hako(
	m: any,
	name: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	iro: { number },
	zai: any,
	atari: boolean?
): any
	return buhin(m, name, Vector3.new(sx, sy, sz), CFrame.new(x, y + sy / 2, z), iro, zai, atari)
end

-- 縦の円柱。y は下の面、d は直径、h は高さ
local function tate(
	m: any,
	name: string,
	x: number,
	y: number,
	z: number,
	d: number,
	h: number,
	iro: { number },
	zai: any,
	atari: boolean?
): any
	local cf = CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, 0, math.pi / 2)
	return buhin(m, name, Vector3.new(h, d, d), cf, iro, zai, atari, Enum.PartType.Cylinder)
end

-- 玉。x・y・z は中心
local function tama(m: any, name: string, x: number, y: number, z: number, d: number, iro: { number }, zai: any): any
	return buhin(m, name, Vector3.new(d, d, d), CFrame.new(x, y, z), iro, zai, false, Enum.PartType.Ball)
end

-- 勾配の屋根の板。z の向きに (z0, y0) から (z1, y1) へ上がる線の上に、厚み t を外へ載せる。x は中心、w は幅
local function yaneZ(
	m: any,
	name: string,
	x: number,
	w: number,
	z0: number,
	y0: number,
	z1: number,
	y1: number,
	t: number
): any
	local dz, dy = z1 - z0, y1 - y0
	local nagasa = math.sqrt(dz * dz + dy * dy)
	local cf = CFrame.new(x, (y0 + y1) / 2, (z0 + z1) / 2)
		* CFrame.Angles(math.atan2(-dy, dz), 0, 0)
		* CFrame.new(0, if dz >= 0 then t / 2 else -t / 2, 0)
	local part = buhin(m, name, Vector3.new(w, t, nagasa), cf, IRO.Kawara, Enum.Material.Slate, false)
	return part
end

-- 同じく x の向きに上がる板。z は中心、w は奥行き
local function yaneX(
	m: any,
	name: string,
	z: number,
	w: number,
	x0: number,
	y0: number,
	x1: number,
	y1: number,
	t: number
): any
	local dx, dy = x1 - x0, y1 - y0
	local nagasa = math.sqrt(dx * dx + dy * dy)
	local cf = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, z)
		* CFrame.Angles(0, 0, math.atan2(dy, dx))
		* CFrame.new(0, if dx >= 0 then t / 2 else -t / 2, 0)
	return buhin(m, name, Vector3.new(nagasa, t, w), cf, IRO.Kawara, Enum.Material.Slate, false)
end

-- 妻（切妻の三角）。正方形の板を 45 度に立て、下の半分を壁の中に隠す。han は三角の底の半分
local function tsuma(m: any, name: string, x: number, y: number, z: number, han: number)
	local hen = han * math.sqrt(2)
	local cf = CFrame.new(x, y, z) * CFrame.Angles(math.pi / 4, 0, 0)
	buhin(m, name, Vector3.new(0.4, hen, hen), cf, IRO.Shiro, Enum.Material.Plaster, false)
end

local M = Enum.Material

-- 地面。池の所だけ穴を空け、底を下げる。塀の外は一段低い広い地面（プレースの Baseplate の上の面 y 0 より少し上に出す）
local function jimen()
	local m = mono("Jimen")
	local ike = LobbyTeien.IKE
	-- 塀の外の木が立つ所まで
	local x0, x1, z0, z1 = -112, 188, -82, 70
	local function ita(name: string, ax: number, bx: number, az: number, bz: number)
		hako(m, name, (ax + bx) / 2, -2, (az + bz) / 2, bx - ax, 2, bz - az, IRO.Koke, M.Grass, true)
	end
	ita("Nishi", x0, ike.x0, z0, z1)
	ita("Higashi", ike.x1, x1, z0, z1)
	ita("Kita", ike.x0, ike.x1, z0, ike.z0)
	ita("Minami", ike.x0, ike.x1, ike.z1, z1)
	local cx, cz = (ike.x0 + ike.x1) / 2, (ike.z0 + ike.z1) / 2
	hako(
		m,
		"IkeSoko",
		cx,
		-2,
		cz,
		ike.x1 - ike.x0,
		2 - LobbyTeien.IKE_FUKASA,
		ike.z1 - ike.z0,
		IRO.Doro,
		M.Ground,
		true
	)
	hako(m, "Soto", 38, -LobbyTeien.SOTO_SAGARI - 1, 0, 900, 1, 900, IRO.Soto, M.Grass, true).CastShadow = false
end

-- 砂利・土・石畳（当たりなしの薄い板。上の面の高さを変えて重ねる）。前庭（高札の奥まで）、出陣の庭、濡れ縁の先の石畳
local function jari()
	local m = mono("Jari")
	local a = LobbyTeien.BOSHU_AREA
	local soto = LobbyTeien.BOSHU_HEN / 2 + 2.2
	local x0, x1 = a[1].x - soto, a[#a].x + soto
	local z0, z1 = a[1].z - soto - 0.2, a[1].z + LobbyTeien.BOSHU_HEN / 2 + 0.6
	hako(m, "Mae", 26.5, 0, -17.5, 143, 0.06, 53, IRO.Jari, M.Pebble).CastShadow = false
	hako(m, "Jin", (x0 + x1) / 2, 0, (z0 + z1) / 2, x1 - x0, 0.09, z1 - z0, IRO.Tsuchi, M.Ground).CastShadow = false
	local saki = LobbyTeien.ISHIDATAMI
	hako(m, "Ishidatami", (x0 + x1) / 2, 0, (z1 + saki) / 2, x1 - x0, 0.11, saki - z1, IRO.Ishi, M.Cobblestone).CastShadow =
		false
end

-- 出る場所の周りの濡れ縁（当たりなしの板）と、池への飛び石
local function nureEn()
	local m = mono("NureEn")
	hako(m, "Ita", 0, 0, 0, 24, 0.12, 18, IRO.Ita, M.WoodPlanks).CastShadow = false
	for _, x in { -12.2, 12.2 } do
		hako(m, "Fuchi", x, 0, 0, 0.6, 0.16, 18, IRO.Ki, M.Wood).CastShadow = false
	end
	hako(m, "FuchiMae", 0, 0, -9.2, 25, 0.16, 0.6, IRO.Ki, M.Wood).CastShadow = false
	-- 出る場所（SpawnLocation。12 × 1 × 12）は触れないので、上と四方を薄い板で包んで濡れ縁の台に見せる（当たりなし）
	hako(m, "DaiUe", 0, 1, 0, 12.3, 0.06, 12.3, IRO.Ita, M.WoodPlanks).CastShadow = false
	for _, x in { -6.1, 6.1 } do
		hako(m, "DaiYoko", x, 0, 0, 0.14, 1.04, 12.3, IRO.Ki, M.Wood).CastShadow = false
	end
	for _, z in { -6.1, 6.1 } do
		hako(m, "DaiYoko", 0, 0, z, 12.3, 1.04, 0.14, IRO.Ki, M.Wood).CastShadow = false
	end
end

local function tobiishi()
	local m = mono("Tobiishi")
	local rand = randOf(337)
	local list = {}
	for i = 0, 15 do
		table.insert(list, { 16 + i * 5.4, -3 + (if i % 2 == 0 then 0.9 else -0.9) })
	end
	for _, p in { { 102, 1 }, { 105, 6.5 }, { 110, 10.5 }, { 115.5, 12.6 }, { 121, 12.8 }, { 125.5, 11.8 } } do
		table.insert(list, p)
	end
	for _, p in list do
		local d = 2.6 + rand() * 0.9
		tate(m, "Ishi", p[1], 0, p[2], d, 0.2, IRO.IshiKoi, M.Slate).CastShadow = false
	end
end

-- 母屋の正面と縁側。当たりは土台・縁側・壁だけ（屋根・縁の柱は当たりなし。カメラの寄りを起こさない）
local function omoya()
	local m = mono("Omoya")
	hako(m, "Kidan", 0, 0, 31.5, 122, 1.5, 26.5, IRO.Ishi, M.Slate, true)
	hako(m, "Engawa", 0, 0, 14, 124, 1.5, 10, IRO.Ita, M.WoodPlanks, true)
	hako(m, "Kutsunugi", 0, 0, 7.75, 8, 0.75, 2.3, IRO.IshiKoi, M.Slate, true)
	for i = 0, 12 do
		hako(m, "Hashira", -60 + i * 10, 1.5, 19, 1.2, 15.7, 1.2, IRO.Kuro, M.Wood, true)
	end
	for i = 1, 12 do
		local x = -65 + i * 10
		if i <= 2 or i >= 11 then
			hako(m, "Kabe", x, 1.5, 19.15, 8.8, 8, 0.5, IRO.Kabe, M.Plaster, true)
		else
			hako(m, "Shoji", x, 3.5, 19.15, 8.8, 6, 0.3, IRO.Shoji, M.SmoothPlastic, true)
			hako(m, "Koshi", x, 1.5, 19.1, 8.8, 2, 0.4, IRO.Ita, M.Wood, true)
			hako(m, "SanYoko", x, 6.4, 18.95, 8.8, 0.2, 0.12, IRO.Ki, M.Wood)
			hako(m, "SanTate", x, 3.5, 18.95, 0.2, 6, 0.12, IRO.Ki, M.Wood)
		end
	end
	hako(m, "Kamoi", 0, 9.5, 19, 121.2, 0.9, 1, IRO.Kuro, M.Wood)
	hako(m, "Ranma", 0, 10.4, 19.1, 120, 1.6, 0.4, IRO.Ki, M.Wood)
	hako(m, "Kokabe", 0, 12, 19.15, 120, 5.2, 0.5, IRO.Shiro, M.Plaster, true)
	for _, x in { -60, 60 } do
		hako(m, "Waki", x, 1.5, 31.5, 0.6, 15.7, 25, IRO.Kabe, M.Plaster, true)
		tsuma(m, "Tsuma", x, 17.2, 31.5, 12.5)
		hako(m, "Oni", x * 1.1, 30, 31.5, 1.4, 3, 2.6, IRO.Kawara, M.Slate)
	end
	hako(m, "Ura", 0, 1.5, 44, 120, 15.7, 0.6, IRO.Kabe, M.Plaster, true)
	-- 大屋根（45 度の切妻。棟は x の向き）と、縁側の上の庇
	yaneZ(m, "YaneMae", 0, 130, 15, 13.2, 31.9, 30.1, 1.2)
	yaneZ(m, "YaneUshiro", 0, 130, 48, 13.2, 31.1, 30.1, 1.2)
	hako(m, "Mune", 0, 30.3, 31.5, 132, 1.6, 2.4, IRO.Kawara, M.Slate)
	yaneZ(m, "Hisashi", 0, 126, 9.3, 12, 18.6, 13.9, 0.5)
	-- 縁の柱。出る場所の真後ろ（カメラの前）には立てない
	for _, x in { -60, -40, -20, 20, 40, 60 } do
		hako(m, "EnBashira", x, 1.5, 9.9, 0.8, 10.6, 0.8, IRO.Ki, M.Wood)
	end
	hako(m, "Keta", 0, 11.6, 9.9, 124, 0.6, 0.9, IRO.Kuro, M.Wood)
end

-- 表門（閉じた二階門）。棟の上が、出る場所から高札の屋根の上に見える高さ。奥へ MON_OKU 下げて置く
local function omotemon()
	local m = mono("Omotemon")
	local zc = -51
	-- 下の z は元の場所のまま。基準ごと奥へ下げる
	local moto = kijun
	kijun = kijun * CFrame.new(0, 0, -LobbyTeien.MON_OKU)
	for _, x in { -17, -8, 8, 17 } do
		for _, z in { -45.9, -56.1 } do
			hako(m, "Hashira", x, 0, z, 2.2, 17, 2.2, IRO.Kuro, M.Wood, true)
		end
	end
	for _, s in { -1, 1 } do
		hako(m, "Tobira", s * 4, 0, -47, 8, 14, 0.7, IRO.Tobira, M.WoodPlanks, true)
		hako(m, "Obi", s * 4, 3.5, -46.6, 7.6, 0.45, 0.15, IRO.Kuro, M.Metal)
		hako(m, "Obi", s * 4, 10, -46.6, 7.6, 0.45, 0.15, IRO.Kuro, M.Metal)
		hako(m, "Sode", s * 12.5, 0, -47, 6.8, 17, 0.8, IRO.Kabe, M.Plaster, true)
		hako(m, "Koshi", s * 12.5, 0, -46.5, 6.8, 5, 0.2, IRO.Ki, M.WoodPlanks)
		hako(m, "Waki", s * 17.6, 0, zc, 0.8, 17, 10.2, IRO.Kabe, M.Plaster, true)
		-- 腰の屋根（左右）と、二階の妻・鯱
		yaneX(m, "KoshiYoko", zc, 24, s * 24, 15.5, s * 17.4, 19, 0.7)
		tsuma(m, "Tsuma", s * 16.75, 30, zc, 7)
		hako(m, "Shachi", s * 21.5, 39.4, zc, 1.2, 3.2, 2.4, IRO.Kin, M.Metal)
	end
	hako(m, "Kamoi", 0, 14, -47, 16, 3, 1.2, IRO.Kuro, M.Wood, true)
	yaneZ(m, "KoshiMae", 0, 48, -39, 15.5, -44.6, 19, 0.7)
	yaneZ(m, "KoshiUshiro", 0, 48, -63, 15.5, -57.4, 19, 0.7)
	hako(m, "Nikai", 0, 18.5, zc, 34, 11.5, 14, IRO.Shiro, M.Plaster)
	hako(m, "NageshiShita", 0, 18.5, -43.9, 34.6, 0.8, 0.3, IRO.Kuro, M.Wood)
	hako(m, "NageshiUe", 0, 28.6, -43.9, 34.6, 0.8, 0.3, IRO.Kuro, M.Wood)
	hako(m, "Koran", 0, 20.2, -43.6, 35, 0.35, 0.35, IRO.Shu, M.Wood)
	for _, x in { -10, 0, 10 } do
		hako(m, "Mado", x, 22, -43.9, 5.5, 3.2, 0.3, IRO.Kuro, M.Wood)
	end
	yaneZ(m, "YaneMae", 0, 44, -39, 25, -51.4, 37.4, 1.2)
	yaneZ(m, "YaneUshiro", 0, 44, -63, 25, -50.6, 37.4, 1.2)
	hako(m, "Mune", 0, 37.6, zc, 46, 1.8, 2.6, IRO.Kawara, M.Slate)
	kijun = moto
end

-- 築地塀（石の土台・壁・瓦の笠木）。(x0, z0) から (x1, z1) へ、軸に沿った 1 本
local function hei(name: string, x0: number, z0: number, x1: number, z1: number)
	local m = mono(name)
	local yoko = z0 == z1
	local nagasa = if yoko then x1 - x0 else z1 - z0
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local function dan(
		bui: string,
		y: number,
		takasa: number,
		atsumi: number,
		iro: { number },
		zai: any,
		atari: boolean
	)
		local sx, sz = if yoko then nagasa else atsumi, if yoko then atsumi else nagasa
		hako(m, bui, cx, y, cz, sx, takasa, sz, iro, zai, atari)
	end
	dan("Dodai", 0, 1.5, 2.8, IRO.Ishi, M.Slate, true)
	dan("Kabe", 1.5, 7, 2.2, IRO.Kabe, M.Plaster, true)
	dan("Kasa", 8.5, 0.8, 4.4, IRO.Kawara, M.Slate, false)
	dan("Mune", 9.3, 0.7, 1.4, IRO.Kawara, M.Slate, false)
end

-- 枯山水（白砂・筋・石 3 組と波紋）。左手（前の出陣の庭の所）
local function karesansui()
	local m = mono("Karesansui")
	local cx, cz, w, d = -59, -14, 26, 28
	hako(m, "Suna", cx, 0, cz, w, 0.1, d, IRO.Suna, M.Sand).CastShadow = false
	for _, s in { -1, 1 } do
		hako(m, "Fuchi", cx, 0, cz + s * (d / 2 + 0.25), w + 1, 0.25, 0.5, IRO.IshiKoi, M.Slate)
		hako(m, "Fuchi", cx + s * (w / 2 + 0.25), 0, cz, 0.5, 0.25, d, IRO.IshiKoi, M.Slate)
	end
	for i = 0, 12 do
		hako(m, "Suji", cx, 0.1, cz - 12 + i * 2, w - 1, 0.04, 0.35, IRO.SunaKage, M.Sand).CastShadow = false
	end
	local rand = randOf(7)
	for _, p in { { -59, -22 }, { -63.5, -13 }, { -55, -5 } } do
		for i, wa in { { 9, IRO.SunaKage }, { 7.2, IRO.Suna }, { 5.4, IRO.SunaKage } } do
			tate(m, "Hamon", p[1], 0.12 + i * 0.03, p[2], wa[1] :: number, 0.03, wa[2] :: { number }, M.Sand).CastShadow =
				false
		end
		tate(m, "Koke", p[1], 0.24, p[2], 4, 0.08, IRO.Koke, M.Grass)
		local cf = CFrame.new(p[1], 1.8, p[2]) * CFrame.Angles(rand() * 0.3, rand() * 3, rand() * 0.3)
		buhin(m, "Ishi", Vector3.new(2.6, 4.2 + rand(), 2.2), cf, IRO.IshiKoi, M.Slate, true)
		local cf2 = CFrame.new(p[1] + 1.8, 0.7, p[2] + 0.9) * CFrame.Angles(0, rand() * 3, 0.2)
		buhin(m, "KoIshi", Vector3.new(2, 1.4, 1.5), cf2, IRO.Ishi, M.Slate, false)
	end
end

-- 池（水は 1 枚の板。穴の縁に石、水の下に鯉）。底は地面から IKE_FUKASA 下で、歩いて入れる
local function ike()
	local m = mono("Ike")
	local a = LobbyTeien.IKE
	local cx, cz = (a.x0 + a.x1) / 2, (a.z0 + a.z1) / 2
	local mizu = hako(m, "Mizu", cx, -0.5, cz, a.x1 - a.x0, 0.3, a.z1 - a.z0, IRO.Mizu, M.SmoothPlastic)
	mizu.Transparency = 0.35
	mizu.Reflectance = 0.12
	mizu.CastShadow = false
	local rand = randOf(11)
	local function fuchi(x: number, z: number)
		local cf = CFrame.new(x + rand() - 0.5, 0.1, z + rand() - 0.5)
			* CFrame.Angles(0, rand() * 3, (rand() - 0.5) * 0.3)
		local size = Vector3.new(2.6 + rand() * 2, 1.6 + rand() * 1.2, 2.4 + rand() * 1.6)
		buhin(m, "Fuchi", size, cf, if rand() < 0.5 then IRO.Ishi else IRO.IshiKoi, M.Slate, true)
	end
	for x = a.x0, a.x1, 4.4 do
		-- 橋のたもと（x 126 の前後）は空ける
		if math.abs(x - cx) > 5.5 then
			fuchi(x, a.z0)
			fuchi(x, a.z1)
		end
	end
	for z = a.z0 + 4, a.z1 - 4, 4 do
		-- 西の縁の真ん中は石を置かず、歩いて出入りできる浜にする
		if math.abs(z - cz) > 4 then
			fuchi(a.x0, z)
		end
		fuchi(a.x1, z)
	end
	for i, p in { { -13, 4, 0.4 }, { -8, -5, 2.2 }, { 7, 6, 1 }, { 12, -3, 2.8 }, { 15, -8, 0.2 } } do
		local cf = CFrame.new(cx + p[1], -0.55, cz + p[2]) * CFrame.Angles(0, p[3], 0)
		buhin(m, "Koi", Vector3.new(1.7, 0.2, 0.5), cf, if i % 2 == 0 then IRO.Shiro else IRO.Shu, M.SmoothPlastic)
	end
	for _, p in { { -16, -7 }, { -13.5, -9 }, { 14, 8 }, { 16, 5 } } do
		tate(m, "Hasu", cx + p[1], -0.21, cz + p[2], 2.2, 0.05, IRO.Ha, M.Grass).CastShadow = false
	end
end

-- 朱の太鼓橋。池をまたぐ弧（z 10 から −18、高さ 5）。板は歩ける
local function taikobashi()
	local m = mono("Taikobashi")
	local x, zMid, han, takasa, haba, dan = 126, -4, 14, 5, 6, 9
	local r = (han * han + takasa * takasa) / (2 * takasa)
	local kaku = math.asin(han / r)
	local kizami = 2 * kaku / dan
	local nagasa = r * kizami * 1.08
	for i = 1, dan do
		local phi = -kaku + (i - 0.5) * kizami
		local cf = CFrame.new(x, takasa - r + r * math.cos(phi), zMid + r * math.sin(phi)) * CFrame.Angles(phi, 0, 0)
		buhin(m, "Ita", Vector3.new(haba, 0.5, nagasa), cf * CFrame.new(0, -0.25, 0), IRO.ShuKoi, M.WoodPlanks, true)
		for _, s in { -1, 1 } do
			buhin(m, "Tesuri", Vector3.new(0.35, 0.35, nagasa), cf * CFrame.new(s * 2.8, 2, 0), IRO.Shu, M.Wood, true)
		end
	end
	for _, j in { 0, 3, 6, 9 } do
		local phi = -kaku + j * kizami
		local cf = CFrame.new(x, takasa - r + r * math.cos(phi), zMid + r * math.sin(phi)) * CFrame.Angles(phi, 0, 0)
		for _, s in { -1, 1 } do
			buhin(m, "Hashira", Vector3.new(0.55, 2.8, 0.55), cf * CFrame.new(s * 2.8, 1.1, 0), IRO.Shu, M.Wood, true)
			if j == 0 or j == 9 then
				local p = (cf * CFrame.new(s * 2.8, 2.8, 0)).Position
				tama(m, "Giboshi", p.X, p.Y, p.Z, 0.9, IRO.Kuro, M.Metal)
			end
		end
	end
end

-- 灯籠の灯（PointLight）。全部で AKARI_MAX まで
local function akari(part: any)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(IRO.Akari[1], IRO.Akari[2], IRO.Akari[3])
	light.Brightness = 0.9
	light.Range = 18
	light.Shadows = false
	light.Parent = part
end

-- 雪見灯籠（低い 4 本脚と広い笠）
local function yukimi(name: string, x: number, z: number)
	local m = mono(name)
	for _, p in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		hako(m, "Ashi", x + p[1] * 1.1, 0, z + p[2] * 1.1, 0.55, 1.8, 0.55, IRO.Ishi, M.Slate, true)
		hako(m, "Hashira", x + p[1] * 0.7, 2.2, z + p[2] * 0.7, 0.3, 1.4, 0.3, IRO.Ishi, M.Slate)
	end
	tate(m, "Dai", x, 1.8, z, 3.6, 0.4, IRO.Ishi, M.Slate)
	akari(hako(m, "Hi", x, 2.25, z, 1.3, 1.3, 1.3, IRO.Akari, M.Neon))
	tate(m, "Kasa", x, 3.6, z, 5.8, 0.5, IRO.Ishi, M.Slate)
	tate(m, "KasaUe", x, 4.1, z, 3.6, 0.45, IRO.Ishi, M.Slate)
	tama(m, "Hoju", x, 4.9, z, 0.9, IRO.Ishi, M.Slate)
end

-- 立ち灯籠
local function toro(name: string, x: number, z: number)
	local m = mono(name)
	hako(m, "Dai", x, 0, z, 2.8, 1.2, 2.8, IRO.Ishi, M.Slate, true)
	tate(m, "Sao", x, 1.2, z, 1.3, 3.2, IRO.Ishi, M.Slate, true)
	hako(m, "Chudai", x, 4.4, z, 3, 0.7, 3, IRO.Ishi, M.Slate)
	akari(hako(m, "Hi", x, 5.1, z, 1.8, 1.6, 1.8, IRO.Akari, M.Neon))
	hako(m, "Kasa", x, 6.7, z, 4.2, 0.6, 4.2, IRO.Ishi, M.Slate)
	hako(m, "KasaUe", x, 7.3, z, 2.6, 0.6, 2.6, IRO.Ishi, M.Slate)
	tama(m, "Hoju", x, 8.3, z, 1, IRO.Ishi, M.Slate)
end

-- 鹿威し（つくばい・竹の筒・かけひ）
local function shishiodoshi(x: number, z: number)
	local m = mono("Shishiodoshi")
	tate(m, "Tsukubai", x, 0, z, 3.4, 1.6, IRO.IshiKoi, M.Slate, true)
	tate(m, "Mizu", x, 1.6, z, 2.3, 0.05, IRO.Mizu, M.SmoothPlastic)
	for _, s in { -1, 1 } do
		tate(m, "Shichu", x + 3, 0, z + s * 0.6, 0.35, 3, IRO.Take, M.Wood)
	end
	hako(m, "Jiku", x + 3, 2.5, z, 0.25, 0.25, 1.6, IRO.Ki, M.Wood)
	local tsutsu = CFrame.new(x + 2.4, 2.4, z) * CFrame.Angles(0, 0, math.rad(-22))
	buhin(m, "Tsutsu", Vector3.new(4.6, 0.6, 0.6), tsutsu, IRO.Take, M.Wood, false, Enum.PartType.Cylinder)
	tate(m, "Kakehi", x - 2.6, 0, z, 0.4, 4.2, IRO.Take, M.Wood)
	hako(m, "Toi", x - 1.4, 3.7, z, 3, 0.35, 0.35, IRO.Take, M.Wood)
	hako(m, "Ishi", x + 1.6, 0, z + 2.4, 1.8, 0.9, 1.4, IRO.Ishi, M.Slate)
	hako(m, "Ishi", x - 1.8, 0, z - 2.2, 1.4, 0.7, 1.6, IRO.IshiKoi, M.Slate)
end

-- 出陣の庭の 1 エリア。縁の石は手前の真ん中を IRIGUCHI だけ空けて入口にし、敷石と金の矢印（山形 2 つ。先は庭の中）を敷く。
-- 入口の両わきに石柱と幟（布の面は出る場所へ。高札の板を隠さない高さ）。目印は別に Workspace.Lobby.Boshu へ置く
local function jin(index: number, x: number, z: number, iro: { number })
	local m = mono(`Jin{index}`)
	local han = LobbyTeien.BOSHU_HEN / 2
	local guchi = LobbyTeien.IRIGUCHI / 2
	local mae = z + han + 0.3
	local function fuchi(cx: number, cz: number, sx: number, sz: number)
		hako(m, "Fuchi", cx, 0, cz, sx, 0.26, sz, IRO.IshiKoi, M.Slate).CastShadow = false
	end
	fuchi(x, z - han - 0.3, han * 2 + 1.2, 0.6)
	local nobori = LobbyTeien.NOBORI
	for _, s in { -1, 1 } do
		fuchi(x + s * (han + 0.3), z, 0.6, han * 2)
		local w = han + 0.6 - guchi
		fuchi(x + s * (guchi + w / 2), mae, w, 0.6)
		local px = x + s * (guchi + 0.6)
		hako(m, "Ishibashira", px, 0, mae, 1.2, 1.4, 1.2, IRO.Ishi, M.Slate)
		tate(m, "Sao", px, 1.4, mae, 0.3, nobori - 1.4, IRO.Kuro, M.Wood)
		hako(m, "Yokogi", px + s * 1.1, nobori - 0.4, mae, 2.6, 0.2, 0.2, IRO.Kuro, M.Wood)
		hako(m, "Nuno", px + s * 1.3, nobori - 4.6, mae, 2.1, 4.2, 0.1, iro, M.Fabric)
		hako(m, "Obi", px + s * 1.3, nobori - 1.5, mae, 2.14, 0.7, 0.14, IRO.Shiro, M.Fabric)
	end
	local saki = LobbyTeien.ISHIDATAMI
	local oku = mae - 0.3
	hako(m, "Shikiishi", x, 0, (oku + saki) / 2, guchi * 2, 0.14, saki - oku, IRO.IshiKoi, M.Slate).CastShadow = false
	for k = 0, 1 do
		local tz = oku + 0.5 + k * 1.1
		for _, s in { -1, 1 } do
			local kaku = math.rad(40)
			local cf = CFrame.new(x + s * math.cos(kaku) * 0.9, 0.16, tz + math.sin(kaku) * 0.9)
				* CFrame.Angles(0, -s * kaku, 0)
			buhin(m, "Yajirushi", Vector3.new(1.9, 0.05, 0.4), cf, IRO.Kin, M.Neon).CastShadow = false
		end
	end
end

-- 出陣の庭の左右と奥の角を囲む陣幕（手前と奥の真ん中は空ける）と陣太鼓。幕の上の端（MAKU）は高札の板を隠さない高さ
local function jinmaku()
	local m = mono("Jinmaku")
	local a = LobbyTeien.BOSHU_AREA
	local han = LobbyTeien.BOSHU_HEN / 2
	local ue = LobbyTeien.MAKU
	local z0, z1 = a[1].z - han - 2.4, a[1].z + han + 0.6
	local cz, nagasa = (z0 + z1) / 2, z1 - z0
	for _, s in { -1, 1 } do
		local x = (if s < 0 then a[1].x else a[#a].x) + s * (han + 2.2)
		for i = 0, 4 do
			tate(m, "Sao", x, 0, z0 + nagasa * i / 4, 0.35, ue + 0.4, IRO.Kuro, M.Wood)
		end
		hako(m, "Maku", x, 0.8, cz, 0.15, ue - 1.4, nagasa, IRO.Shiro, M.Fabric)
		hako(m, "Obi", x, ue - 0.6, cz, 0.19, 0.6, nagasa, IRO.Kon, M.Fabric)
		-- 奥の角の折り返し
		tate(m, "Sao", x - s * 8.4, 0, z0, 0.35, ue + 0.4, IRO.Kuro, M.Wood)
		hako(m, "Maku", x - s * 4.2, 0.8, z0, 8.4, ue - 1.4, 0.15, IRO.Shiro, M.Fabric)
		hako(m, "Obi", x - s * 4.2, ue - 0.6, z0, 8.4, 0.6, 0.19, IRO.Kon, M.Fabric)
	end
	local t = mono("Jindaiko")
	local tx, tz = a[1].x - han - 6.5, z1 - 7
	for _, s in { -1, 1 } do
		hako(t, "Ashi", tx, 0, tz + s * 1.2, 3, 2.2, 0.4, IRO.Ki, M.Wood)
	end
	buhin(t, "Do", Vector3.new(3.2, 4, 4), CFrame.new(tx, 4, tz), IRO.Ki, M.Wood, false, Enum.PartType.Cylinder)
	buhin(
		t,
		"Kawa",
		Vector3.new(3.3, 3.6, 3.6),
		CFrame.new(tx, 4, tz),
		IRO.Shiro,
		M.Fabric,
		false,
		Enum.PartType.Cylinder
	)
end

-- 松（傾いた幹と葉の円盤 4 枚）、紅葉（幹と玉 3 つ）、杉（幹と段 3 つ）。伊賀の景色（iga1_keshiki.luau）と同じ色。当たりなし
local function matsu(i: number, x: number, z: number, h: number)
	local m = mono(`Matsu{i}`)
	local rand = randOf(500 + i * 13)
	local yaw, lean = rand() * math.pi * 2, 0.06 + rand() * 0.14
	local dx, dz = math.cos(yaw) * lean, math.sin(yaw) * lean
	local moto = Vector3.new(x, 0, z)
	local ue = moto + Vector3.new(dx * h * 0.55, h * 0.62, dz * h * 0.55)
	-- 幹の円柱は X 軸が長さの向き（Lune の CFrame.lookAt は斜め上で合わないので、軸から組む）
	local muki = (ue - moto).Unit
	local cf = CFrame.fromMatrix((moto + ue) / 2, muki, muki:Cross(Vector3.new(0, 0, 1)).Unit)
	local futosa = math.max(1.5, h * 0.05)
	buhin(
		m,
		"Miki",
		Vector3.new((ue - moto).Magnitude + 1, futosa, futosa),
		cf,
		{ 78, 58, 42 },
		M.Wood,
		false,
		Enum.PartType.Cylinder
	)
	local midori = IRO.Matsu[1 + math.floor(rand() * #IRO.Matsu)]
	for k, pad in
		{ { 0.62, 0.62, 0, 0 }, { 0.8, 0.46, 0.18, 0.1 }, { 0.95, 0.32, -0.12, -0.08 }, { 0.5, 0.4, -0.25, 0.2 } }
	do
		local p = moto + Vector3.new(dx * h * pad[1] + pad[3] * h, h * pad[1], dz * h * pad[1] + pad[4] * h)
		local ha = CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2)
		local iro = { midori[1] + k * 2, midori[2] + k * 3, midori[3] }
		buhin(
			m,
			"Ha",
			Vector3.new(h * 0.13, h * pad[2], h * pad[2]),
			ha,
			iro,
			M.LeafyGrass,
			false,
			Enum.PartType.Cylinder
		)
	end
end

local function momiji(i: number, x: number, z: number, h: number)
	local m = mono(`Momiji{i}`)
	local rand = randOf(900 + i * 17)
	tate(m, "Miki", x, 0, z, 1.3, h * 0.55, { 70, 50, 40 }, M.Wood)
	for _, ball in { { 0, 0.72, 0, 0.6 }, { 0.2, 0.62, 0.1, 0.42 }, { -0.18, 0.64, -0.12, 0.44 } } do
		local iro = IRO.Momiji[1 + math.floor(rand() * #IRO.Momiji)]
		tama(m, "Ha", x + ball[1] * h, ball[2] * h, z + ball[3] * h, h * ball[4], iro, M.LeafyGrass)
	end
end

local function sugi(i: number, x: number, z: number, h: number)
	local m = mono(`Sugi{i}`)
	local midori = IRO.Sugi[1 + i % 2]
	tate(m, "Miki", x, 0, z, math.max(1.6, h * 0.06), h * 0.4, IRO.Ki, M.Wood)
	for k, dan in { { 0.2, 0.34, 0.4 }, { 0.5, 0.28, 0.29 }, { 0.74, 0.26, 0.17 } } do
		local iro = { midori[1] + k * 3, midori[2] + k * 4, midori[3] + k * 2 }
		tate(m, "Ha", x, h * dan[1], z, h * dan[3], h * dan[2], iro, M.Grass)
	end
end

-- 刈り込み（丸い低木 3 つ）
local function karikomi(i: number, x: number, z: number)
	local m = mono(`Karikomi{i}`)
	local rand = randOf(1300 + i * 7)
	for k = 1, 3 do
		local d = 3 + rand() * 1.6
		local iro = if k == 2 then IRO.Momiji[1 + i % 4] else { IRO.Ha[1] + k * 4, IRO.Ha[2] + k * 5, IRO.Ha[3] }
		tama(m, "Tama", x + (k - 2) * 2.6 + rand() - 0.5, d * 0.36, z + rand() * 1.6 - 0.8, d, iro, M.LeafyGrass)
	end
end

-- 庭石（大小 2 つ）
local function niwaishi(i: number, x: number, z: number)
	local m = mono(`Niwaishi{i}`)
	local rand = randOf(1700 + i * 11)
	local cf = CFrame.new(x, 1.3, z) * CFrame.Angles(rand() * 0.3, rand() * 3, rand() * 0.3)
	buhin(m, "Ishi", Vector3.new(4 + rand() * 2, 3 + rand(), 3 + rand() * 1.5), cf, IRO.IshiKoi, M.Slate, true)
	local cf2 = CFrame.new(x + 3, 0.6, z + 1.5) * CFrame.Angles(0, rand() * 3, 0.15)
	buhin(m, "KoIshi", Vector3.new(2.4, 1.4, 1.8), cf2, IRO.Ishi, M.Slate, true)
end

-- 遠くの山の影。正方形の板を 45 度に立てて下を地面の下へ沈める（見える高さは辺の約 0.36 倍）。板の面は庭の方へ向ける。当たり・影なし
local function tooyama()
	local m = mono("Tooyama")
	local list = {
		{ -330, -400, 300, 1 },
		{ -110, -470, 380, 2 },
		{ 150, -440, 330, 1 },
		{ 400, -380, 300, 2 },
		{ 20, -540, 300, 2 },
		{ -430, -130, 320, 1 },
		{ -400, 160, 260, 2 },
		{ 500, -110, 320, 1 },
		{ 470, 190, 260, 2 },
	}
	for _, y in list do
		local yaw = math.atan2(y[1] - 38, y[2])
		local cf = CFrame.new(y[1], -0.35 * y[3], y[2]) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, math.pi / 4)
		buhin(m, "Yama", Vector3.new(y[3], y[3], 60), cf, IRO.Yama[y[4]], M.SmoothPlastic).CastShadow = false
	end
end

-- 庭を親なしで全部組む。genten は出る場所の真下の地面（ワールド）
function LobbyTeien.kumu(genten: any): Kumi
	kijun = CFrame.new(genten)
	narabi = {}
	local h = LobbyTeien.HEI
	jimen()
	jari()
	nureEn()
	tobiishi()
	omoya()
	omotemon()
	hei("HeiKitaNishi", h.x0, h.z0, -18, h.z0)
	hei("HeiKitaHigashi", 18, h.z0, h.x1, h.z0)
	hei("HeiNishi", h.x0, h.z0, h.x0, h.z1)
	hei("HeiHigashi", h.x1, h.z0, h.x1, h.z1)
	hei("HeiMinami", h.x0, h.z1, h.x1, h.z1)
	karesansui()
	ike()
	taikobashi()
	yukimi("Yukimi1", 100.5, -12)
	yukimi("Yukimi2", 150.5, -9)
	toro("Toro1", -21, 7.6)
	toro("Toro2", -61, 3)
	-- 石畳の両の端の手前（庭の手前から高札を見る線の外）
	toro("Toro3", -36.5, -7)
	toro("Toro4", 36.5, -7)
	shishiodoshi(154, 14)
	for i, iro in { IRO.Kon, IRO.ShuKoi, { 70, 96, 60 } } do
		local a = LobbyTeien.BOSHU_AREA[i]
		jin(i, a.x, a.z, iro)
	end
	jinmaku()
	-- 塀の内の松と紅葉。表門の両わきの松は塀の外（低い枝が高札の屋根に掛からない所）
	for i, p in
		{
			{ -40, -64, 40 },
			{ 40, -64, 40 },
			{ -78, -42, 32 },
			{ 112, -47, 34 },
			{ -78, 30, 30 },
			{ -76, -20, 26 },
			{ 154, -44, 34 },
			{ 156, 40, 30 },
			{ 100, 34, 28 },
			{ 154, -25, 20 },
			{ 74, 15, 24 },
		}
	do
		matsu(i, p[1], p[2], p[3])
	end
	for i, p in
		{
			{ -66, -45, 22 },
			{ -77, -34, 26 },
			{ -78, -4, 24 },
			{ -73, 12, 22 },
			{ -74, 43, 20 },
			{ -56, -45, 20 },
			{ 84, -13, 28 },
			{ 90, -40, 30 },
			{ 92, -26, 26 },
			{ 100, -41, 24 },
			{ 116, -36, 26 },
			{ 140, -40, 24 },
			{ 156, -36, 22 },
			{ 150, 26, 24 },
			{ 132, 22, 26 },
			{ 110, 17, 22 },
			{ 88, 25, 24 },
			{ 120, 40, 26 },
			{ 144, 42, 22 },
			{ 128, -44, 24 },
			{ 108, -25, 20 },
		}
	do
		momiji(i, p[1], p[2], p[3])
	end
	-- 塀の外の木（北・西・東・母屋の後ろ）
	local soto = {}
	for i = 0, 11 do
		table.insert(soto, { -92 + i * 23.5, -66 - LobbyTeien.MON_OKU - (i % 3) * 4 })
	end
	for i = 0, 3 do
		table.insert(soto, { -100 - (i % 2) * 5, -36 + i * 27 })
		table.insert(soto, { 176 + (i % 2) * 5, -34 + i * 27 })
	end
	for i = 0, 4 do
		table.insert(soto, { -70 + i * 50, 64 })
	end
	for i, p in soto do
		local shu = i % 3
		if shu == 0 then
			momiji(100 + i, p[1], p[2], 30 + (i % 4) * 2)
		elseif shu == 1 then
			sugi(i, p[1], p[2], 44 + (i % 5) * 3)
		else
			matsu(100 + i, p[1], p[2], 36 + (i % 4) * 3)
		end
	end
	for i, p in
		{
			{ -34, 7.6 },
			{ -52, 7.4 },
			{ -81, -47 },
			{ 56, -46.5 },
			{ 98, -47 },
			{ 100, 12 },
			{ 143, 14 },
			{ 157, -32 },
			{ -81, 46 },
			{ 157, 45 },
		}
	do
		karikomi(i, p[1], p[2])
	end
	for i, p in { { 112, -32 }, { 138, -28 }, { 84, -24 }, { -78, -12 }, { 92, 14 } } do
		niwaishi(i, p[1], p[2])
	end
	tooyama()
	local boshu = {}
	for _, a in LobbyTeien.BOSHU_AREA do
		local hen = LobbyTeien.BOSHU_HEN
		local part = buhin(nil, a.id, Vector3.new(hen, 0.2, hen), CFrame.new(a.x, 0.12, a.z), IRO.Ishi, M.Cobblestone)
		part.CastShadow = false
		table.insert(boshu, part)
	end
	local kumi = { teien = narabi, boshu = boshu }
	narabi = {}
	return kumi
end

-- 部品を包む箱の半分（ワールドの x・y・z。回した部品も入る）
function LobbyTeien.hanOf(part: any): (number, number, number)
	local cf, s = part.CFrame, part.Size
	local r, u, b = cf.XVector, cf.YVector, cf.ZVector
	return (math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(b.X) * s.Z) / 2,
		(math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(b.Y) * s.Z) / 2,
		(math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(b.Z) * s.Z) / 2
end

local function partsOf(root: any, into: { any }?): { any }
	local list = into or {}
	if root:IsA("BasePart") then
		table.insert(list, root)
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d)
		end
	end
	return list
end

-- 読む場所（高札の板の手前 YOMU）・出る場所の周り・募集エリアと、出る場所からそこへの通り道。高札と出る場所は今のプレースから読む
function LobbyTeien.zonesOf(lobby: any, spawn: any, boshu: { any }): ({ Zone }, { Michi })
	local zones: { Zone } = {}
	local michi: { Michi } = {}
	local sp, ss = spawn.CFrame.Position, spawn.Size
	local mawari = LobbyTeien.SPAWN_MAWARI
	table.insert(zones, {
		name = "spawn",
		x0 = sp.X - mawari,
		x1 = sp.X + mawari,
		z0 = sp.Z - mawari,
		z1 = sp.Z + ss.Z / 2 + 0.2,
	})
	for _, name in LobbyTeien.KOSATSU do
		local model = lobby:FindFirstChild(name)
		local ita = if model then model:FindFirstChild("Ita") else nil
		if ita and ita:IsA("BasePart") then
			-- 板の絵の面は +Z（Face = Back）。柱（太さ 1.4）の外まで
			local cf, han = ita.CFrame, ita.Size.X / 2 + 1.5
			local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
			for _, p in { { -han, 0 }, { han, 0 }, { -han, LobbyTeien.YOMU }, { han, LobbyTeien.YOMU } } do
				local q = (cf * CFrame.new(p[1], 0, ita.Size.Z / 2 + p[2])).Position
				x0, x1, z0, z1 = math.min(x0, q.X), math.max(x1, q.X), math.min(z0, q.Z), math.max(z1, q.Z)
			end
			table.insert(zones, { name = `yomu:{name}`, x0 = x0, x1 = x1, z0 = z0, z1 = z1 })
			local tatsu = (cf * CFrame.new(0, 0, 10)).Position
			table.insert(michi, { name = `michi:{name}`, ax = sp.X, az = sp.Z, bx = tatsu.X, bz = tatsu.Z })
		end
	end
	for _, part in boshu do
		local p, s = part.CFrame.Position, part.Size
		table.insert(zones, {
			name = `boshu:{part.Name}`,
			x0 = p.X - s.X / 2 - 1,
			x1 = p.X + s.X / 2 + 1,
			z0 = p.Z - s.Z / 2 - 1,
			z1 = p.Z + s.Z / 2 + 1,
		})
		table.insert(michi, { name = `michi:{part.Name}`, ax = sp.X, az = sp.Z, bx = p.X, bz = p.Z })
	end
	return zones, michi
end

-- 当たりのある部品（床より高いもの）が、空ける場所と通り道に掛かっていないか。掛かった物の「場所: Model.部品」を返す
function LobbyTeien.fusagu(parts: { any }, jimenY: number, zones: { Zone }, michi: { Michi }): { string }
	local out: { string } = {}
	local haba = LobbyTeien.MICHI_HABA / 2
	for _, part in parts do
		local p = part.CFrame.Position
		local hx, hy, hz = LobbyTeien.hanOf(part)
		if part.CanCollide and p.Y + hy > jimenY + LobbyTeien.YUKA_TAKASA then
			local namae = `{if part.Parent then part.Parent.Name else "?"}.{part.Name}`
			for _, zone in zones do
				if p.X + hx > zone.x0 and p.X - hx < zone.x1 and p.Z + hz > zone.z0 and p.Z - hz < zone.z1 then
					table.insert(out, `{zone.name}: {namae}`)
				end
			end
			for _, m in michi do
				local dx, dz = m.bx - m.ax, m.bz - m.az
				local kizami = math.max(1, math.ceil(math.sqrt(dx * dx + dz * dz)))
				for i = 0, kizami do
					local qx, qz = m.ax + dx * i / kizami, m.az + dz * i / kizami
					local ex = math.max(math.abs(qx - p.X) - hx, 0)
					local ez = math.max(math.abs(qz - p.Z) - hz, 0)
					if ex * ex + ez * ez < haba * haba then
						table.insert(out, `{m.name}: {namae}`)
						break
					end
				end
			end
		end
	end
	return out
end

-- 部品 niwa（出陣の庭・高札）の箱が、部品 hoka の箱と重ならないか。高さは 0.3 まで近ければ重なりに数える（同じ面の薄い板も
-- 拾う）。重なった物の「Model.部品 x Model.部品」を、Model の組ごとに 1 つ返す
function LobbyTeien.kasanari(niwa: { any }, hoka: { any }): { string }
	local out: { string } = {}
	local mita: { [string]: boolean } = {}
	local bako: { { number } } = {}
	for i, b in hoka do
		local q = b.CFrame.Position
		local hx, hy, hz = LobbyTeien.hanOf(b)
		bako[i] = { q.X, q.Y, q.Z, hx, hy, hz }
	end
	for _, a in niwa do
		local p = a.CFrame.Position
		local ax, ay, az = LobbyTeien.hanOf(a)
		for i, b in hoka do
			local h = bako[i]
			if
				math.abs(p.X - h[1]) < ax + h[4] - 0.01
				and math.abs(p.Z - h[3]) < az + h[6] - 0.01
				and math.abs(p.Y - h[2]) < ay + h[5] + 0.3
			then
				-- 親なしは、組んだだけの目印
				local ao = if a.Parent then a.Parent.Name else LobbyTeien.BOSHU
				local bo = if b.Parent then b.Parent.Name else LobbyTeien.BOSHU
				if not mita[`{ao} x {bo}`] then
					mita[`{ao} x {bo}`] = true
					table.insert(out, `{ao}.{a.Name} x {bo}.{b.Name}`)
				end
			end
		end
	end
	return out
end

-- 高札を見る位置（ワールド。名前と場所）: 出た直後のカメラと、庭ごとの手前に立った時のカメラ
function LobbyTeien.miruOf(spawn: any, boshu: { any }): { { any } }
	local sp = spawn.CFrame.Position
	local c = LobbyTeien.CAMERA
	local y = sp.Y - spawn.Size.Y / 2 + c.takasa
	local out: { { any } } = { { "spawn", Vector3.new(sp.X, y, sp.Z + c.ushiro) } }
	for _, part in boshu do
		local p = part.CFrame.Position
		table.insert(out, { part.Name, Vector3.new(p.X, y, p.Z + part.Size.Z / 2 + LobbyTeien.TEMAE + c.ushiro) })
	end
	return out
end

-- 見る位置 me から板 ita の絵の面（+Z の面。よこ 2 スタッドごと・たて 5 段の点）を見る線を遮る部品の名前（無ければ nil）
function LobbyTeien.saegiru(parts: { any }, jimenY: number, me: any, ita: any): string?
	local s = ita.Size
	local men = ita.CFrame * CFrame.new(0, 0, s.Z / 2 + 0.05)
	local bako: { { any } } = {}
	for _, part in parts do
		local q = part.CFrame.Position
		local hx, hy, hz = LobbyTeien.hanOf(part)
		if q.Y + hy > jimenY + 0.5 and q.Z + hz > men.Position.Z - 3 and q.Z - hz < me.Z then
			table.insert(bako, { q.X, q.Y, q.Z, hx, hy, hz, part })
		end
	end
	-- 線分 o + d * t（t 0〜1）が、中心 c・半分 h の区間に入る t の範囲を狭める。外れたら nil
	local function semai(o: number, d: number, c: number, h: number, t0: number, t1: number): (number?, number)
		if math.abs(d) < 1e-9 then
			return if math.abs(o - c) > h then nil else t0, t1
		end
		local a, b = (c - h - o) / d, (c + h - o) / d
		t0, t1 = math.max(t0, math.min(a, b)), math.min(t1, math.max(a, b))
		return if t0 > t1 then nil else t0, t1
	end
	local yoko = math.max(2, math.floor(s.X / 2))
	for i = 0, yoko do
		for j = 0, 4 do
			local q = (men * CFrame.new(s.X * (i / yoko - 0.5), s.Y * (j / 4 - 0.5), 0)).Position
			local dx, dy, dz = q.X - me.X, q.Y - me.Y, q.Z - me.Z
			for _, h in bako do
				local t0: number?, t1 = semai(me.X, dx, h[1], h[4], 0, 1)
				if t0 then
					t0, t1 = semai(me.Y, dy, h[2], h[5], t0, t1)
				end
				if t0 then
					t0 = semai(me.Z, dz, h[3], h[6], t0, t1)
				end
				if t0 then
					return `{h[7].Parent.Name}.{h[7].Name}`
				end
			end
		end
	end
	return nil
end

-- ロビーの部品を包む箱（x・z）。区画の道具（iga3_kukaku.luau の tonariOf）と同じ「いちばん長い辺の半分」と、回した箱の広い方で取る
function LobbyTeien.hakoOf(parts: { any }): { x0: number, x1: number, z0: number, z1: number }
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, part in parts do
		local p, s = part.CFrame.Position, part.Size
		local hx, _, hz = LobbyTeien.hanOf(part)
		local nagai = math.max(s.X, s.Y, s.Z) / 2
		hx, hz = math.max(hx, nagai), math.max(hz, nagai)
		x0, x1, z0, z1 = math.min(x0, p.X - hx), math.max(x1, p.X + hx), math.min(z0, p.Z - hz), math.max(z1, p.Z + hz)
	end
	return { x0 = x0, x1 = x1, z0 = z0, z1 = z1 }
end

-- 箱にいちばん近い区画（Workspace.Stages.<区画>.Mejirushi.Bounds と伊賀1 の地形）の名前と、縁どうしの間（東西か南北の離れている方）
function LobbyTeien.tonariOf(env: Env, waku: { x0: number, x1: number, z0: number, z1: number }): (string?, number)
	local c = LobbyTeien.IGA1_CHIKEI
	local list: { { any } } = { { "Iga1Chikei", c.x0, c.x1, c.z0, c.z1 } }
	local stages = env.workspace:FindFirstChild(LobbyTeien.STAGES)
	for _, child in if stages then stages:GetChildren() else {} do
		local folder = child:FindFirstChild(LobbyTeien.MEJIRUSHI)
		local bounds: any = if folder then folder:FindFirstChild(LobbyTeien.BOUNDS) else nil
		if bounds and bounds:IsA("BasePart") then
			local p, s = bounds.CFrame.Position, bounds.Size
			table.insert(list, { child.Name, p.X - s.X / 2, p.X + s.X / 2, p.Z - s.Z / 2, p.Z + s.Z / 2 })
		end
	end
	local chikai: string? = nil
	local aida = math.huge
	for _, item in list do
		local dx = math.max(item[2] - waku.x1, waku.x0 - item[3])
		local dz = math.max(item[4] - waku.z1, waku.z0 - item[5])
		local d = math.max(dx, dz)
		if d < aida then
			chikai, aida = item[1], d
		end
	end
	return chikai, aida
end

-- 組んだ庭の検査。nokoru は置いた後もロビーに残る今の部品（床と前の庭を除く）
function LobbyTeien.kensa(env: Env, lobby: any, spawn: any, kumi: Kumi, nokoru: { any }): Kekka
	local mondai: { string } = {}
	local parts: { any } = {}
	local akariKazu = 0
	for _, model in kumi.teien do
		if not model:IsA("Model") or (model :: any).ModelStreamingMode ~= Enum.ModelStreamingMode.Atomic then
			table.insert(mondai, `not an Atomic Model: {model.Name}`)
		end
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
				if not d.Anchored then
					table.insert(mondai, `not Anchored: {model.Name}.{d.Name}`)
				end
			elseif d:IsA("PointLight") then
				akariKazu += 1
			else
				table.insert(mondai, `unexpected {d.ClassName}: {model.Name}.{d.Name}`)
			end
		end
	end
	local teienKazu = #parts
	for _, part in kumi.boshu do
		table.insert(parts, part)
	end
	if #parts > LobbyTeien.BUHIN_MAX then
		table.insert(mondai, `parts {#parts} > {LobbyTeien.BUHIN_MAX}`)
	end
	if akariKazu > LobbyTeien.AKARI_MAX then
		table.insert(mondai, `lights {akariKazu} > {LobbyTeien.AKARI_MAX}`)
	end
	local jimenY = spawn.CFrame.Position.Y - spawn.Size.Y / 2
	local zones, michi = LobbyTeien.zonesOf(lobby, spawn, kumi.boshu)
	for _, line in LobbyTeien.fusagu(parts, jimenY, zones, michi) do
		table.insert(mondai, `atari in {line}`)
	end
	-- 出陣の庭・高札は、庭園のほかの物（地面と砂利のほか）と重ならない。板は、出た直後と庭の手前から遮られずに見える
	local niwa, hoka, ita = table.clone(kumi.boshu), {}, {}
	for i = 1, teienKazu do
		local oya = parts[i].Parent.Name
		if string.sub(oya, 1, 3) == "Jin" then
			table.insert(niwa, parts[i])
		elseif oya ~= "Jimen" and oya ~= "Jari" then
			table.insert(hoka, parts[i])
		end
	end
	local fuda: { any } = {}
	for _, name in LobbyTeien.KOSATSU do
		local model = lobby:FindFirstChild(name)
		for _, part in if model then partsOf(model) else {} do
			table.insert(fuda, part)
			if part.Name == "Ita" then
				table.insert(ita, part)
			end
		end
	end
	for _, g in { { niwa, hoka }, { fuda, hoka }, { fuda, niwa } } do
		for _, line in LobbyTeien.kasanari(g[1], g[2]) do
			table.insert(mondai, `overlap {line}`)
		end
	end
	local teien = table.move(parts, 1, teienKazu, 1, {})
	for _, miru in LobbyTeien.miruOf(spawn, kumi.boshu) do
		for _, part in ita do
			local jama = LobbyTeien.saegiru(teien, jimenY, miru[2], part)
			if jama then
				table.insert(mondai, `{part.Parent.Name} is hidden by {jama} from {miru[1]}`)
			end
		end
	end
	-- 池（水と縁の石）は読む場所の外
	for i = 1, teienKazu do
		local part = parts[i]
		if part.Parent.Name == "Ike" or part.Name == "IkeSoko" then
			local p = part.CFrame.Position
			local hx, _, hz = LobbyTeien.hanOf(part)
			for _, zone in zones do
				local kakaru = p.X + hx > zone.x0 and p.X - hx < zone.x1 and p.Z + hz > zone.z0 and p.Z - hz < zone.z1
				if kakaru and string.sub(zone.name, 1, 5) == "yomu:" then
					table.insert(mondai, `pond in {zone.name}: {part.Name}`)
				end
			end
		end
	end
	local zenbu = table.clone(parts)
	for _, part in nokoru do
		table.insert(zenbu, part)
	end
	local waku = LobbyTeien.hakoOf(zenbu)
	local tonari, aida = LobbyTeien.tonariOf(env, waku)
	if aida < LobbyTeien.HANARE_MIN then
		table.insert(mondai, `{tostring(tonari)} is {math.floor(aida)} away (min {LobbyTeien.HANARE_MIN})`)
	end
	return {
		model = #kumi.teien,
		buhin = #parts,
		akari = akariKazu,
		hako = waku,
		tonari = tonari,
		aida = aida,
		mondai = mondai,
	}
end

-- 物ごとの「名前 中心 大きさ 部品の数」（check の返り値。報告の一覧に写す）
local function ichiran(lines: { string }, kumi: Kumi)
	local function gyo(name: string, parts: { any })
		local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
		for _, part in parts do
			local p = part.CFrame.Position
			local hx, hy, hz = LobbyTeien.hanOf(part)
			for i, v in { { p.X, hx }, { p.Y, hy }, { p.Z, hz } } do
				lo[i], hi[i] = math.min(lo[i], v[1] - v[2]), math.max(hi[i], v[1] + v[2])
			end
		end
		table.insert(
			lines,
			string.format(
				"%s (%.1f, %.1f, %.1f) %.1f x %.1f x %.1f n=%d",
				name,
				(lo[1] + hi[1]) / 2,
				(lo[2] + hi[2]) / 2,
				(lo[3] + hi[3]) / 2,
				hi[1] - lo[1],
				hi[2] - lo[2],
				hi[3] - lo[3],
				#parts
			)
		)
	end
	for _, model in kumi.teien do
		gyo(model.Name, partsOf(model))
	end
	for _, part in kumi.boshu do
		gyo(`Boshu.{part.Name}`, { part })
	end
end

function LobbyTeien.run(env: Env, mode: string, tameshi: boolean): string
	local lines = { `[LobbyTeien] version {LobbyTeien.VERSION} MODE {mode}{if tameshi then " TAMESHI" else ""}` }
	local function stop(message: string): string
		table.insert(lines, `STOP: {message}`)
		return table.concat(lines, "\n")
	end
	if mode ~= "place" and mode ~= "check" and mode ~= "remove" then
		return stop(`MODE is {mode} (place / check / remove)`)
	end
	if env.placeId ~= LobbyTeien.PLACE_ID and not tameshi then
		return stop(`place id is {env.placeId} (expected {LobbyTeien.PLACE_ID})`)
	end
	if env.isRunning and not tameshi then
		return stop("playtest is running. run in Edit, or set TAMESHI = true to try without saving")
	end
	if not env.isRunning and tameshi then
		return stop("TAMESHI is true but this is Edit. set TAMESHI = false")
	end
	local lobby: any = env.workspace:FindFirstChild("Lobby")
	if lobby == nil then
		return stop("Workspace.Lobby not found")
	end
	local maeTeien = lobby:FindFirstChild(LobbyTeien.NAME)
	local maeBoshu = lobby:FindFirstChild(LobbyTeien.BOSHU)
	local maeYuka = lobby:FindFirstChild("Floor")
	local hokanFolder = env.serverStorage:FindFirstChild(LobbyTeien.HOKAN)

	local kai: any = nil
	local function hokan(target: any)
		if kai == nil then
			if hokanFolder == nil then
				hokanFolder = Instance.new("Folder");
				(hokanFolder :: any).Name = LobbyTeien.HOKAN;
				(hokanFolder :: any).Parent = env.serverStorage
			end
			kai = Instance.new("Folder")
			kai.Name = env.now()
			kai.Parent = hokanFolder
		end
		target.Parent = kai
		table.insert(lines, `moved {target.Name} to ServerStorage.{LobbyTeien.HOKAN}.{kai.Name}`)
	end

	if mode == "remove" then
		if maeTeien == nil then
			table.insert(lines, `no {LobbyTeien.NAME}. nothing changed`)
			return table.concat(lines, "\n")
		end
		-- 控えの床（いちばん新しい回のもの）を戻してから、庭を控えへ移す
		if maeYuka == nil then
			local yuka: any, itsu = nil, ""
			for _, folder in if hokanFolder then hokanFolder:GetChildren() else {} do
				local found = folder:FindFirstChild("Floor")
				if found and folder.Name >= itsu then
					yuka, itsu = found, folder.Name
				end
			end
			if yuka == nil then
				return stop(`no Floor in ServerStorage.{LobbyTeien.HOKAN}. nothing changed`)
			end
			yuka.Parent = lobby
			table.insert(lines, `restored Floor from ServerStorage.{LobbyTeien.HOKAN}.{itsu}`)
		end
		hokan(maeTeien)
		if maeBoshu and maeBoshu:GetAttribute("Moto") == LobbyTeien.MOTO then
			hokan(maeBoshu)
		end
		return table.concat(lines, "\n")
	end

	local spawn: any = lobby:FindFirstChild("SpawnLocation")
	if spawn == nil or not spawn:IsA("BasePart") then
		return stop("Workspace.Lobby.SpawnLocation not found")
	end
	if spawn.CFrame.LookVector.Z > -0.99 then
		return stop("SpawnLocation does not face -Z. run lobby_deru_muki.luau MODE modosu first")
	end
	local kosatsu = lobby:FindFirstChild("Kosatsu")
	if kosatsu == nil or kosatsu:FindFirstChild("Ita") == nil then
		return stop("Workspace.Lobby.Kosatsu.Ita not found (the board of #277)")
	end
	if kosatsu:GetAttribute("OkuHan") == nil then
		return stop("Kosatsu is not moved behind the areas. run lobby_kosatsu_oku.luau MODE place first")
	end
	local sp = spawn.CFrame.Position
	local jimenY = sp.Y - spawn.Size.Y / 2
	local kumi = LobbyTeien.kumu(Vector3.new(sp.X, jimenY, sp.Z))
	local nokoru: { any } = {}
	for _, child in lobby:GetChildren() do
		if child ~= maeTeien and child ~= maeBoshu and child ~= maeYuka then
			partsOf(child, nokoru)
		end
	end
	local k = LobbyTeien.kensa(env, lobby, spawn, kumi, nokoru)
	table.insert(lines, string.format("spawn (%.1f, %.1f, %.1f) ground y %.2f", sp.X, sp.Y, sp.Z, jimenY))
	table.insert(
		lines,
		`models {k.model}, parts {k.buhin} (max {LobbyTeien.BUHIN_MAX}), lights {k.akari} (max {LobbyTeien.AKARI_MAX})`
	)
	table.insert(
		lines,
		string.format("lobby box x %.0f..%.0f z %.0f..%.0f", k.hako.x0, k.hako.x1, k.hako.z0, k.hako.z1)
	)
	table.insert(lines, `nearest stage {tostring(k.tonari)} {math.floor(k.aida)} (min {LobbyTeien.HANARE_MIN})`)
	-- Baseplate が外の地面・池の底より上にあると、隠れるか同じ面でちらつく（置くのは止めない）
	local baseplate: any = env.workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		local ue = baseplate.CFrame.Position.Y + baseplate.Size.Y / 2
		local soto = jimenY - LobbyTeien.SOTO_SAGARI
		table.insert(
			lines,
			string.format(
				"%sBaseplate top y %.2f (outer ground y %.2f, pond bottom y %.2f), size %.0f x %.0f",
				if ue > soto - 0.1 then "WARN: " else "",
				ue,
				soto,
				jimenY - LobbyTeien.IKE_FUKASA,
				baseplate.Size.X,
				baseplate.Size.Z
			)
		)
	else
		table.insert(lines, "no Workspace.Baseplate")
	end
	local mae: { any } = {}
	for _, name in { "Floor", LobbyTeien.NAME, LobbyTeien.BOSHU } do
		local found = lobby:FindFirstChild(name)
		if found then
			table.insert(mae, found)
			table.insert(
				lines,
				`{name} exists (Han {tostring(found:GetAttribute("Han"))}). place moves it to ServerStorage`
			)
		end
	end
	if #k.mondai > 0 then
		for _, m in k.mondai do
			table.insert(lines, `NG: {m}`)
		end
		return stop(`{#k.mondai} problem(s). nothing changed`)
	end
	table.insert(lines, "kensa ok (zones, paths, overlap, board sight, pond, parts, lights, stage distance)")

	if mode == "check" then
		ichiran(lines, kumi)
		table.insert(lines, "check: nothing changed")
		return table.concat(lines, "\n")
	end

	-- 新しい地面を付けてから、前の床と庭を控えへ移す（TAMESHI で立っている人を落とさない）
	local root = Instance.new("Folder")
	root.Name = LobbyTeien.NAME
	root:SetAttribute("Han", LobbyTeien.VERSION)
	root:SetAttribute("Moto", LobbyTeien.MOTO)
	root:SetAttribute("Jotai", "kumitate")
	kumi.teien[1].Parent = root
	root.Parent = lobby
	for _, target in mae do
		hokan(target)
	end
	for i = 2, #kumi.teien do
		kumi.teien[i].Parent = root
		if i % 4 == 0 then
			root:SetAttribute("Jotai", `oku {i}/{#kumi.teien}`)
			env.yasumu()
		end
	end
	local boshu = Instance.new("Folder")
	boshu.Name = LobbyTeien.BOSHU
	boshu:SetAttribute("Han", LobbyTeien.VERSION)
	boshu:SetAttribute("Moto", LobbyTeien.MOTO)
	for _, part in kumi.boshu do
		part.Parent = boshu
	end
	boshu.Parent = lobby
	root:SetAttribute("Jotai", "sumi")
	table.insert(
		lines,
		`placed Workspace.Lobby.{LobbyTeien.NAME} ({k.model} models, {k.buhin - #kumi.boshu} parts) and Workspace.Lobby.{LobbyTeien.BOSHU} ({#kumi.boshu} areas)`
	)
	return table.concat(lines, "\n")
end

function LobbyTeien.studioEnv(): Env
	return {
		placeId = game.PlaceId,
		isRunning = game:GetService("RunService"):IsRunning(),
		workspace = workspace,
		serverStorage = game:GetService("ServerStorage"),
		now = function(): string
			local t = os.date("*t") :: any
			return string.format("%04d%02d%02d-%02d%02d%02d", t.year, t.month, t.day, t.hour, t.min, t.sec)
		end,
		yasumu = function()
			task.wait()
		end,
	}
end

if game == nil then
	-- Lune の検査から読んだとき
	return LobbyTeien
end

return LobbyTeien.run(LobbyTeien.studioEnv(), MODE, TAMESHI)
