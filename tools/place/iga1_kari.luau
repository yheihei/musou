--!strict
-- 伊賀第1ステージの仮版（#179）の目印と最小の装飾を、プレースの Workspace.Stages.Iga1 に置く道具。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune の検査（iga1_kari.spec.luau）からも読む。
--
-- 使い方
-- - 編集中のプレースに置くとき: Studio のコマンドバー（編集）に貼って実行する。Team Create のプレースでは、
--   置いた物はそのままクラウドの保存に乗る。版を残すときはファイル > Roblox に保存する
-- - 保存せずに試すとき: TAMESHI を true にし、テストプレイのサーバー表示のコマンドバーで流す（止めれば消える）
--
-- 置くもの（位置は配置図の座標のスタッド。X は東（区画の中心から）、Z は南が + でワールドの Z のまま。配置図は docs/map/iga-1.md の「仮版」）
-- - 目印（ADR 0006）: 拠点 11・つながり 16・退避地点 3・落石地点 5・大火計地域 3
-- - 装飾（KariSenjo の下）: 道・拠点の広場・低い柵・門・旗・木箱。基本の Part だけで、スクリプトは入れない
-- - 低い柵は、道が着く所（出入り口。柱を立てる）と、伊賀の本陣の退避地点への通路が横切る所（退避の口。柱は立てない）で切る
-- - 装飾は当たり判定・接触・空間クエリを切る（通れなくなる・挟まる・地面の高さや足場を読み違えるのを避ける）
-- - 旗の布はタグ KyotenIro と Attribute の Kyoten（拠点 ID）を付け、出撃している間はサーバーが今の所属の軍の色に塗る
--
-- 失敗しても前の状態を失わない進め方（#179 の PM判断 2026-10-18）
-- 1. 何も変えずに確かめる: プレース ID、編集中か（テストプレイ中は TAMESHI のときだけ）、区画・床・範囲・出撃地点、
--    構成（ReplicatedStorage.Shared.Haichi）との突き合わせ、範囲に収まるか、前に置いた物の印・版・置いたときの中身、
--    経路・拠点の中・出撃地点・退避地点の床（歩けるか）
-- 2. 新しい物を区画の外（親なし）で組み、数・部品の性質・構成との突き合わせを確かめる
-- 3. 前に置いた物を ServerStorage.Iga1KariHokan へ移し（消さない）、新しい物を区画へ置いて、置いた後をもう一度確かめる
-- 4. 3 の途中で失敗したら、新しい物を外して前の物を元の場所へ戻す（同じインスタンスなので手直しも残る）
-- - 床（Floor）・範囲（Bounds）・出撃地点（ShutsugekiChiten）・地形・ほかの区画とロビーには触れない。
--   3 の前後で中身を比べ、変わっていたら 4 で戻す
-- - 次のときは何も変えずに止まる: 前に置いた物の中身が置いたときと違う（手で直した）、この道具の印の無い同じ名前の物がある、
--   印の型・版が違う、一部だけある、決まった場所の外にこの道具の印の付いた物がある
-- - MODE を "check" にすると、1 と 2 だけをして何も変えない（置く前の確かめ）
-- - MODE を "remove" にすると、この道具が置いた物を ServerStorage.Iga1KariHokan へ移すだけにする（消さない）
-- - MODE を "encho" にすると、床（Floor）と範囲（Bounds）を北へ延ばすだけにする（#117 の PM判断 2026-11-04 09:02）。今の形が
--   延ばす前か延ばした後のどちらでもなければ何も変えずに止まる。置く前に 1 回流す（床を延ばすのはこの MODE だけ）
-- - MODE を "mon" にすると、前の版（2026-11-04.1 まで）で置いた KariSenjo の伊賀の本陣の南・東・西の柵 3 部品を、退避の口で
--   切った 4 部品にするだけにする（#129 の PM判断 2026-11-20 11:45 と、同じ日の本人の了承「プレースの本陣の柵に恒久の門を
--   切ってよい」。了承は本陣の柵の 3 部品だけ）。目印とほかの装飾は置き直さず、保管へも移さない
--   - 1 の確かめのうち、プレース ID・編集中か・区画・前に置いた物の印（手で直した跡があれば止まる）を通す。構成・床は見ない
--   - 3 部品が切る前の形のときだけ変える。もう切ってあれば何も変えない。どちらでもなければ何も変えずに止まる
--   - 南の 1 と東西は同じインスタンスの長さと位置を変え、南の 2 は南の 1 の写し（Clone）。途中で失敗したら元の形へ戻す
--   - 変えた後、KariSenjo の印（中身の印と子孫の数）を今の中身に合わせて付け直し、版をこの道具の版にする（置いた回は
--     変えない。目印の版は置いたときのまま）。印が今の中身に合うので、"check" と "place" は手で直した物として止まらない
--     （Lune の検査の区画では、切った後の KariSenjo は、この版で初めて置いた物と中身の印も同じ）。前の版の道具は、
--     切った KariSenjo を知らない版として止まる（口の無い柵へ置き戻さない）

-- 流す人が変える値
local MODE: "place" | "check" | "remove" | "encho" | "mon" = "place"
-- テストプレイのサーバーで保存せずに試すときだけ true にする（編集中に true のままだと止まる）
local TAMESHI = false
-- 検査用。置き換えの途中で失敗させる段（"build"・"backup"・"parent"・"verify"。MODE の mon は "mon"）。ふだんは nil
local SHIKEN_SHIPPAI: string? = nil

-- Lune の検査から読むときは game が無いので、Roblox の型と Instance を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local Instance = if roblox then roblox.Instance else Instance
local Vector3 = if roblox then roblox.Vector3 else Vector3
local CFrame = if roblox then roblox.CFrame else CFrame
local Color3 = if roblox then roblox.Color3 else Color3
local Enum = if roblox then roblox.Enum else Enum

local Iga1Kari = {}

-- 置いてよいプレース（クリプト忍者バトルロイヤル）と、この道具の版
Iga1Kari.PLACE_ID = 115094692564083
Iga1Kari.VERSION = "2026-11-20.1"

local KUKAKU = "Iga1"
local KAZARI = "KariSenjo"
-- この道具が置いたフォルダに付ける Attribute。版・置いたときの中身の印（hash）・子孫の数・置いた回
local MARK = "Iga1Kari"
local HASH = "Iga1KariHash"
local KAZU = "Iga1KariKazu"
local KAI = "Iga1KariKai"
-- 保管した物に付ける、元の場所（親のフルネーム）
local MOTO = "Iga1KariMoto"
-- 前に置いた物を移す ServerStorage のフォルダの名前と、そのフォルダに付ける印
local HOKAN = "Iga1KariHokan"
-- 置いたときの中身の印を持つ版。ほかの版の物は置き直さずに止まる（2026-10-18 の版は中身の印が無い）。
-- 2026-10-18.2 は大火計地域 D2 を門前の北に置いた前の版で、今の版で置き直せる（中身の印は置いた物そのものから取るので、
-- 道具の位置が変わっても手で直したかを確かめられる）。2026-11-04.1 は伊賀の本陣の柵に退避の口が無い前の版で、今の版で
-- 置き直すか、MODE の mon で柵だけを切れる
local HASHED_VERSIONS = {
	["2026-10-18.2"] = true,
	["2026-10-27.1"] = true,
	["2026-11-04.1"] = true,
	["2026-11-20.1"] = true,
}
-- 中身の印に数えない、フォルダに付けた印
local ROOT_ATTRIBUTES = { [MARK] = true, [HASH] = true, [KAZU] = true, [KAI] = true, [MOTO] = true }
-- 目印のタグと、旗を塗るタグ（Shared の Mejirushi.luau と同じ名前）
local MEJIRUSHI_TAG = "Mejirushi"
local IRO_TAG = "KyotenIro"
-- 出撃のときにサーバーが飾りの床を下げた量を書く Attribute（KyotenService の yukaSageru。#86）
local YUKA_SAGETA = "YukaSageta"
-- 目印のフォルダの下の、この道具が置くフォルダ
local OWNED = { "Kyoten", "Tsunagari", "TaihiChiten", "RakusekiChiten", "DaikakeiChiiki" }

-- 床と範囲の南北の形（Z の中心と長さ）。敵の後ろに拠点を足すので、南の縁（z 700）はそのままで北へ 220 延ばす（北の縁 z -700 → -920）。
-- 東西の形・高さは変えない
Iga1Kari.ENCHO = {
	mae = { centerZ = 0, sizeZ = 1400 },
	ato = { centerZ = -110, sizeZ = 1620 },
}

local GUN_COLOR = {
	Mikatagun = Color3.fromRGB(60, 130, 230),
	Tekigun = Color3.fromRGB(220, 60, 50),
}

type Kyoten = { id: string, gun: string, honjin: boolean, x: number, z: number, size: number }
type Point = { x: number, z: number }
type Tsunagari = { a: string, b: string, keiyuten: { Point } }
type Daikakei = { id: string, x: number, z: number, sizeX: number, sizeZ: number, yaw: number }

-- 拠点。size は柵の内側の広さ（拠点の目印の大きさ）
local KYOTEN: { Kyoten } = {
	{ id = "IgaHonjin", gun = "Mikatagun", honjin = true, x = 0, z = 520, size = 110 },
	{ id = "Monzen", gun = "Mikatagun", honjin = false, x = 0, z = 300, size = 80 },
	{ id = "Chikurin", gun = "Mikatagun", honjin = false, x = -300, z = 80, size = 80 },
	{ id = "Kawabe", gun = "Mikatagun", honjin = false, x = 300, z = 60, size = 80 },
	{ id = "Fumoto", gun = "Tekigun", honjin = false, x = 0, z = -200, size = 80 },
	{ id = "Gakeshita", gun = "Tekigun", honjin = false, x = -280, z = -330, size = 80 },
	{ id = "Kawakami", gun = "Tekigun", honjin = false, x = 280, z = -330, size = 80 },
	{ id = "Gakeue", gun = "Tekigun", honjin = false, x = -280, z = -550, size = 80 },
	{ id = "Chufuku", gun = "Tekigun", honjin = false, x = 0, z = -430, size = 80 },
	{ id = "Suigen", gun = "Tekigun", honjin = false, x = 280, z = -550, size = 80 },
	{ id = "FumaHonjin", gun = "Tekigun", honjin = true, x = 0, z = -760, size = 110 },
}

-- つながり。経由点は a から b へたどる順。竹林–峠のふもとを崖下の道（418）より少し長い 422 にしてあるのは、竹林から攻める味方の
-- 将が左の崖下へ向かうため（攻略は道のりが一番近い相手の拠点を目指す。Hoshin.luau）
local TSUNAGARI: { Tsunagari } = {
	{ a = "IgaHonjin", b = "Monzen", keiyuten = {} },
	{ a = "Monzen", b = "Chikurin", keiyuten = { { x = -170, z = 230 } } },
	{ a = "Monzen", b = "Kawabe", keiyuten = { { x = 170, z = 220 } } },
	{ a = "Chikurin", b = "Fumoto", keiyuten = { { x = -120, z = -20 } } },
	{ a = "Kawabe", b = "Fumoto", keiyuten = { { x = 150, z = -80 } } },
	{ a = "Chikurin", b = "Gakeshita", keiyuten = { { x = -330, z = -120 } } },
	{ a = "Kawabe", b = "Kawakami", keiyuten = { { x = 330, z = -130 } } },
	{ a = "Gakeshita", b = "Gakeue", keiyuten = {} },
	{ a = "Fumoto", b = "Chufuku", keiyuten = { { x = 40, z = -315 } } },
	{ a = "Kawakami", b = "Suigen", keiyuten = {} },
	{ a = "Gakeue", b = "FumaHonjin", keiyuten = { { x = -170, z = -670 } } },
	{ a = "Chufuku", b = "FumaHonjin", keiyuten = { { x = 40, z = -530 }, { x = -30, z = -630 } } },
	{ a = "Suigen", b = "FumaHonjin", keiyuten = { { x = 170, z = -670 } } },
}

-- 再出撃の退避地点。伊賀の本陣（南の縁は z 575）の南の外に、北を向けて置く。facing は北から時計回りの度
local TAIHI = {
	{ id = "T1", kyoten = "IgaHonjin", x = 0, z = 615, facing = 0 },
	{ id = "T2", kyoten = "IgaHonjin", x = -110, z = 580, facing = 0 },
	{ id = "T3", kyoten = "IgaHonjin", x = 110, z = 580, facing = 0 },
}

-- 退避の口。退避地点への通路が、伊賀の本陣の低い柵を横切る区間（#129 の PM判断 2026-11-20 11:45「One contiguous mouth at each
-- corner, not five gates」と、同じ日の本人の了承）。hen は柵の辺、from・to は辺に沿った位置（拠点の中心から。南の辺は X、東西の
-- 辺は Z）。口の端に柱・門・飾りは立てない。
-- 数値の出どころは、置物の当たり（src/shared/OkimonoAtari.luau の sakuKukan）が、口の無い柵で「当たりにしない区間」（nuke）と
-- 決めた区間。道の障壁の通れる範囲（MichiShoheki）の、退避地点の足場から本陣の四角へつなぐ通路（幅は Config.luau の
-- MichiShoheki.AshibaHaba の 24）が柵の線を横切る所で、T1 は本陣の南の縁へまっすぐ着くので退避地点の x ± 12、T2・T3 は本陣の
-- 南西・南東の角へ斜めに着き、柵の線を 0.5 で刻んで（OkimonoAtari.Saku.Kizami）内と外の両方が通れる所を拾うので、角から 11。
-- 退避地点の表（TAIHI）だけからは角の 11 が出ない（刻みと通路の傾きで決まる）ので、ここへ書き写し、当たりの決まりと同じ区間に
-- なっていることを tools/place/iga1_atari.spec.luau で確かめる。置いた後は口に柵が無いので、実行時に見える柵を切る処理
-- （OkimonoAtari.kittaSaku）は何も切らなくなる
type Kuchi = { kyoten: string, hen: string, from: number, to: number, taihi: string }
local TAIHI_KUCHI: { Kuchi } = {
	{ kyoten = "IgaHonjin", hen = "Minami", from = -12, to = 12, taihi = "T1" },
	{ kyoten = "IgaHonjin", hen = "Minami", from = -56, to = -45, taihi = "T2" },
	{ kyoten = "IgaHonjin", hen = "Nishi", from = 45, to = 56, taihi = "T2" },
	{ kyoten = "IgaHonjin", hen = "Minami", from = 45, to = 56, taihi = "T3" },
	{ kyoten = "IgaHonjin", hen = "Higashi", from = 45, to = 56, taihi = "T3" },
}

-- 落石地点（塞ぐ区間の両端と岩を落とす位置）
local RAKUSEKI = {
	{ id = "R1", a = "Monzen", b = "Chikurin", x = -170, z = 230 },
	{ id = "R2", a = "Monzen", b = "Kawabe", x = 170, z = 220 },
	{ id = "R3", a = "Chufuku", b = "FumaHonjin", x = -30, z = -630 },
	{ id = "R4", a = "Gakeue", b = "FumaHonjin", x = -170, z = -670 },
	{ id = "R5", a = "Suigen", b = "FumaHonjin", x = 170, z = -670 },
}

-- 大火計地域（中心と大きさと向き）。yaw は範囲の前の向き（北から時計回りの度）で、sizeZ の辺がこの向きに沿う。
-- D2 は門前–川辺の道の門前寄りに、道の向き（門前の中心から経由点 (170, 220) へ、64.8 度）にそろえ、道の障壁の通れる道幅
-- （Config.luau の MichiShoheki.MichiHaba の 40）いっぱいに置く。門前の拠点の四角と落石地点 R2 の岩にはかからない
-- （#124 の PM判断 2026-10-27。前は門前の北 (0, 215) の 110 × 50 で、通れる範囲の外だった）
local DAIKAKEI: { Daikakei } = {
	{ id = "D1", x = 30, z = -310, sizeX = 50, sizeZ = 80, yaw = 0 },
	{ id = "D2", x = 87, z = 259, sizeX = 40, sizeZ = 76, yaw = 64.8 },
	{ id = "D3", x = -330, z = -110, sizeX = 50, sizeZ = 110, yaw = 0 },
}

-- 目印の大きさ（試験用ステージの目印と同じ。スタッド）
local KYOTEN_HEIGHT = 30
local KEIYUTEN_SIZE = 2
local TAIHI_SIZE = Vector3.new(4, 1, 4)
local RAKUSEKI_SIZE = 4
local DAIKAKEI_THICKNESS = 2

-- 装飾の大きさ（スタッド）と色
local ROAD_WIDTH = 16
local ROAD_TOP = 0.1 -- 床から道の上の面まで（床と同じ高さにするとちらつく）
local HIROBA_TOP = 0.15
local FENCE_MARGIN = 1 -- 拠点の範囲の縁から柵まで
local FENCE_HEIGHT = 3
local FENCE_THICKNESS = 0.8
local GAP_WIDTH = 20 -- 道が着くところに開ける出入り口の幅
local ROAD_COLOR = Color3.fromRGB(150, 118, 80)
local HIROBA_COLOR = Color3.fromRGB(181, 156, 116)
local WOOD_COLOR = Color3.fromRGB(120, 85, 50)
local DARK_WOOD_COLOR = Color3.fromRGB(85, 58, 38)
local CRATE_COLOR = Color3.fromRGB(160, 120, 75)
local POLE_COLOR = Color3.fromRGB(70, 60, 50)

-- 歩けるかを確かめる間隔と体の大きさ（スタッド）
local ROUTE_STEP = 4
local AREA_STEP = 8
local STEP_LIMIT = 2 -- 隣の点との床の高さの差がこれより大きいと、段として止める
local BODY_SIZE = Vector3.new(4, 5, 4) -- 床から 1 上の、体が通る箱
-- 止める理由を種類ごとに並べる上限（残りは数だけ出す）
local PROBLEM_LIMIT = 6

export type Env = {
	placeId: number,
	isStudio: boolean,
	isEdit: boolean,
	isRunning: boolean,
	isServer: boolean,
	workspace: Instance,
	serverStorage: Instance,
	-- ReplicatedStorage.Shared.Haichi の中身。読めなければ nil（理由は haichiError）
	haichi: any?,
	haichiError: string?,
	-- (x, fromY, z) から真下へ、当たり判定のある物を探す。当たった面の高さと物を返し、無ければ nil
	raycastDown: (x: number, z: number, fromY: number) -> (number?, Instance?),
	-- 箱の中の当たり判定のある物（目印・キャラクター・敵の体は除く）
	obstacles: (cframe: CFrame, size: Vector3) -> { Instance },
	-- 地形のセルの数（置く前後で変わっていないかを比べる）
	terrainCells: () -> number,
	-- 取り消しの記録（編集中だけ）。begin が nil を返したら記録しない
	recording: { begin: () -> string?, finish: (id: string, commit: boolean) -> () }?,
	-- 置いた回の名前（日時）
	now: () -> string,
	print: (message: string) -> (),
	warn: (message: string) -> (),
}

export type Options = {
	mode: "place" | "check" | "remove" | "encho" | "mon",
	tameshi: boolean,
	failAt: string?,
	-- 検査用。置き換えの段の名前（"afterBackup"・"afterParent"。MODE の mon は、切って印を付け直した後の "afterMon"）で呼ぶ
	hooks: { [string]: () -> () }?,
}

export type Result = {
	ok: boolean,
	mode: string,
	-- 終わった段。"check"・"build" で止まったら何も変えていない。"swap" で止まったら置く前の状態へ戻した
	stage: string,
	problems: { string },
	notes: { string },
	rolledBack: boolean,
	-- 目印のフォルダごとの部品の数と、装飾の部品の数
	counts: { [string]: number },
	decor: number,
	-- 保管へ移した前の物の数と、保管したフォルダ
	replaced: number,
	backup: string?,
	-- 取り消しの記録（"commit"・"cancel"・"none"）
	recording: string,
	target: string,
}

type Problems = { list: { string }, perKind: { [string]: number } }

type Site = {
	stages: Instance,
	kukaku: Instance,
	mejirushi: Instance,
	chiten: Instance,
	-- 配置図の原点（X と高さは範囲の中心、Z はワールドの 0）。範囲の東西の半分の幅と南北の縁
	center: Vector3,
	halfX: number,
	minZ: number,
	maxZ: number,
}

type Owned = { name: string, folder: Instance, parent: Instance }

type Root = { name: string, parent: Instance, folder: Instance }

type Built = {
	roots: { Root },
	folders: { [string]: Instance },
	counts: { [string]: number },
	decor: number,
}

local function addProblem(problems: Problems, kind: string, message: string)
	local count = (problems.perKind[kind] or 0) + 1
	problems.perKind[kind] = count
	if count <= PROBLEM_LIMIT then
		table.insert(problems.list, message)
	end
end

local function problemList(problems: Problems): { string }
	local result = table.clone(problems.list)
	local kinds = {}
	for kind, count in problems.perKind do
		if count > PROBLEM_LIMIT then
			table.insert(kinds, kind)
		end
	end
	table.sort(kinds)
	for _, kind in kinds do
		table.insert(result, `（{kind} はほかに {problems.perKind[kind] - PROBLEM_LIMIT} 件）`)
	end
	return result
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

-- 中身の印。名前・種類・形・位置・色・材質・当たり判定・Attribute・タグを並べた文の djb2
local function number3(value: number): string
	local text = string.format("%.3f", value)
	return if text == "-0.000" then "0.000" else text
end

local function describe(instance: Instance, base: Instance): string
	local names = {}
	local node: Instance? = instance
	while node and node ~= base do
		table.insert(names, 1, node.Name)
		node = node.Parent
	end
	local line = `{table.concat(names, "/")}|{instance.ClassName}`
	if instance:IsA("BasePart") then
		local part = instance :: BasePart
		local numbers = {}
		-- 出撃している間にサーバーが下げた飾りの床は、下げる前の高さで数える
		local sageta = part:GetAttribute(YUKA_SAGETA)
		local frame = if typeof(sageta) == "number" then part.CFrame + Vector3.new(0, sageta, 0) else part.CFrame
		for _, value in { frame:GetComponents() } do
			table.insert(numbers, number3(value))
		end
		local size = part.Size
		line ..= `|{number3(size.X)},{number3(size.Y)},{number3(size.Z)}|{table.concat(numbers, ",")}`
		line ..= `|{part.Material.Name}|{part.Anchored}{part.CanCollide}{part.CanTouch}{part.CanQuery}{part.CastShadow}`
		-- 出撃している間にサーバーが変える値（目印の透明度と旗の色）は数えない
		if not part:HasTag(MEJIRUSHI_TAG) then
			line ..= `|t{number3(part.Transparency)}`
		end
		if not part:HasTag(IRO_TAG) then
			line ..= `|c{part.Color:ToHex()}`
		end
	end
	local attributes = {}
	for key, value in instance:GetAttributes() do
		if not (instance == base and ROOT_ATTRIBUTES[key]) and key ~= YUKA_SAGETA then
			table.insert(attributes, `{key}={typeof(value)}:{tostring(value)}`)
		end
	end
	table.sort(attributes)
	local tags = instance:GetTags()
	table.sort(tags)
	return `{line}|{table.concat(attributes, ";")}|{table.concat(tags, ";")}`
end

-- フォルダの中身の印（16進 8 桁）と子孫の数
function Iga1Kari.fingerprint(root: Instance): (string, number)
	local descendants = root:GetDescendants()
	local lines = { describe(root, root) }
	for _, descendant in descendants do
		table.insert(lines, describe(descendant, root))
	end
	table.sort(lines)
	local text = table.concat(lines, "\n")
	local hash = 5381
	for index = 1, #text do
		hash = (hash * 33 + string.byte(text, index)) % 4294967296
	end
	return string.format("%08x", hash), #descendants
end

local byId: { [string]: Kyoten } = {}
for _, kyoten in KYOTEN do
	byId[kyoten.id] = kyoten
end

-- 置く目印の位置（区画の中心からのスタッド）。Lune の検査が、道の障壁（#129。src/shared/MichiShoheki.luau）の通れる範囲を
-- 同じ位置で作り、大火計地域がその範囲と重なるかを確かめるのに読む。置き方には使わない。taihiKuchi は柵の退避の口（上の表）で、
-- 置物の当たり（#129。src/shared/OkimonoAtari.luau）が当たりにしない区間と同じかを確かめるのに読む
Iga1Kari.HAICHI = {
	kyoten = KYOTEN,
	tsunagari = TSUNAGARI,
	taihi = TAIHI,
	taihiKuchi = TAIHI_KUCHI,
	rakuseki = RAKUSEKI,
	daikakei = DAIKAKEI,
}

-- つながりの道筋（拠点の中心から経由点を通って相手の拠点の中心まで）
local function routeOf(tsunagari: Tsunagari): { Point }
	local a, b = byId[tsunagari.a], byId[tsunagari.b]
	local points: { Point } = { { x = a.x, z = a.z } }
	for _, point in tsunagari.keiyuten do
		table.insert(points, point)
	end
	table.insert(points, { x = b.x, z = b.z })
	return points
end

-- 1. 何も変えずに確かめる

local function checkEnv(env: Env, options: Options, problems: Problems)
	if env.placeId ~= Iga1Kari.PLACE_ID then
		addProblem(
			problems,
			"basho",
			`プレース ID が {env.placeId}。置いてよいのは {Iga1Kari.PLACE_ID}（クリプト忍者バトルロイヤル）だけ`
		)
	end
	if not env.isStudio then
		addProblem(problems, "basho", "Studio の外で流している")
	end
	if env.isRunning then
		if not options.tameshi then
			addProblem(
				problems,
				"basho",
				"テストプレイ中（止めると消え、保存されない）。編集中のプレースで流すか、保存せずに試すだけなら TAMESHI を true にする"
			)
		elseif not env.isServer then
			addProblem(
				problems,
				"basho",
				"テストプレイのクライアント表示で流している。サーバー表示に切り替えて流す"
			)
		end
	elseif options.tameshi then
		addProblem(
			problems,
			"basho",
			"TAMESHI が true のまま編集中のプレースで流している（置くと保存される）。置くなら false にする"
		)
	elseif not env.isEdit then
		addProblem(problems, "basho", "編集中のプレースではない")
	end
end

local function findSite(env: Env, problems: Problems): Site?
	local stages = env.workspace:FindFirstChild("Stages")
	local kukaku = stages and stages:FindFirstChild(KUKAKU)
	local mejirushi = kukaku and kukaku:FindFirstChild("Mejirushi")
	if not (stages and kukaku and mejirushi) then
		addProblem(problems, "kukaku", `Workspace.Stages.{KUKAKU}.Mejirushi が無い`)
		return nil
	end
	local bounds = mejirushi:FindFirstChild("Bounds")
	if not (bounds and bounds:IsA("BasePart")) then
		addProblem(problems, "kukaku", `Workspace.Stages.{KUKAKU}.Mejirushi.Bounds が無い`)
		return nil
	end
	local floor = kukaku:FindFirstChild("Floor")
	if not (floor and floor:IsA("BasePart")) then
		addProblem(
			problems,
			"kukaku",
			`Workspace.Stages.{KUKAKU}.Floor が無い（この道具は床を作らない）`
		)
	elseif not (floor :: BasePart).CanCollide then
		addProblem(problems, "kukaku", `Workspace.Stages.{KUKAKU}.Floor の CanCollide が false（立てない）`)
	end
	local chiten = mejirushi:FindFirstChild("ShutsugekiChiten")
	local count = 0
	for _, child in if chiten then chiten:GetChildren() else {} do
		if child:IsA("BasePart") then
			count += 1
		end
	end
	if not chiten or count == 0 then
		addProblem(problems, "kukaku", `Workspace.Stages.{KUKAKU}.Mejirushi.ShutsugekiChiten に出撃地点が無い`)
		return nil
	end
	local part = bounds :: BasePart
	local position = part.CFrame.Position
	return {
		stages = stages,
		kukaku = kukaku,
		mejirushi = mejirushi,
		chiten = chiten,
		center = Vector3.new(position.X, position.Y, 0),
		halfX = part.Size.X / 2,
		minZ = position.Z - part.Size.Z / 2,
		maxZ = position.Z + part.Size.Z / 2,
	}
end

-- 構成（Shared.Haichi）と、この道具の拠点 ID・軍・本陣か、つながりを突き合わせる
local function checkHaichi(env: Env, problems: Problems): any?
	local Haichi = env.haichi
	if Haichi == nil then
		addProblem(
			problems,
			"kosei",
			`ReplicatedStorage.Shared.Haichi を読めない（{env.haichiError or "Rojo の同期を確かめる"}）。構成と突き合わせられないので止めた`
		)
		return nil
	end
	local haichi = Haichi.get(KUKAKU)
	if haichi == nil then
		addProblem(
			problems,
			"kosei",
			"Shared.Haichi に Iga1 の構成が無い（構成のコードが同期されていない）"
		)
		return nil
	end
	local defined: { [string]: boolean } = {}
	for _, kyoten in haichi.kyoten do
		defined[kyoten.id] = true
		local placed = byId[kyoten.id]
		if not placed then
			addProblem(problems, "kosei", `構成の拠点 {kyoten.id} がこの道具に無い`)
		elseif placed.gun ~= kyoten.gun or placed.honjin ~= kyoten.honjin then
			addProblem(problems, "kosei", `拠点 {kyoten.id} の軍か本陣かが構成と違う`)
		end
	end
	for _, kyoten in KYOTEN do
		if not defined[kyoten.id] then
			addProblem(problems, "kosei", `この道具の拠点 {kyoten.id} は構成に無い`)
		end
	end
	local remaining: { [string]: boolean } = {}
	for _, tsunagari in haichi.tsunagari do
		remaining[Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)] = true
	end
	for _, tsunagari in TSUNAGARI do
		local key = Haichi.pairKey(tsunagari.a, tsunagari.b)
		if not remaining[key] then
			addProblem(problems, "kosei", `この道具のつながり {key} は構成に無い`)
		end
		remaining[key] = nil
	end
	local missing = {}
	for key in remaining do
		table.insert(missing, key)
	end
	table.sort(missing)
	for _, key in missing do
		addProblem(problems, "kosei", `構成のつながり {key} がこの道具に無い`)
	end
	return haichi
end

local function checkInside(site: Site, problems: Problems)
	local function check(label: string, x: number, z: number, sizeX: number, sizeZ: number)
		if math.abs(x) + sizeX / 2 > site.halfX or z - sizeZ / 2 < site.minZ or z + sizeZ / 2 > site.maxZ then
			addProblem(problems, "hanni", `{label} ({x}, {z}) が区画の範囲からはみ出す`)
		end
	end
	for _, kyoten in KYOTEN do
		local size = kyoten.size + 2 * FENCE_MARGIN
		check(`拠点 {kyoten.id}`, kyoten.x, kyoten.z, size, size)
	end
	for _, tsunagari in TSUNAGARI do
		for index, point in tsunagari.keiyuten do
			check(`つながり {tsunagari.a}-{tsunagari.b} の経由点 {index}`, point.x, point.z, 0, 0)
		end
	end
	for _, item in TAIHI do
		check(`退避地点 {item.id}`, item.x, item.z, TAIHI_SIZE.X, TAIHI_SIZE.Z)
	end
	for _, item in RAKUSEKI do
		check(`落石地点 {item.id}`, item.x, item.z, RAKUSEKI_SIZE, RAKUSEKI_SIZE)
	end
	for _, item in DAIKAKEI do
		-- 向きのある地域は、回した四隅を囲む東西と南北の幅で見る
		local angle = math.rad(item.yaw)
		local c, s = math.abs(math.cos(angle)), math.abs(math.sin(angle))
		check(
			`大火計地域 {item.id}`,
			item.x,
			item.z,
			item.sizeX * c + item.sizeZ * s,
			item.sizeX * s + item.sizeZ * c
		)
	end
end

-- 前に置いた物を探す。置き直してよい物だけを返す（手で置いた・直した物があれば problems に足す）
local function findOwned(site: Site, env: Env, problems: Problems): { Owned }
	local found: { Owned } = {}
	local present: { string } = {}
	local missing: { string } = {}
	local function look(parent: Instance, name: string)
		local matches = {}
		for _, child in parent:GetChildren() do
			if child.Name == name then
				table.insert(matches, child)
			end
		end
		-- この道具の印のある物だけを「前に置いた物」に数える（一部だけあるかを見るため）
		local marked = false
		for _, match in matches do
			if match:GetAttribute(MARK) ~= nil then
				marked = true
			end
		end
		table.insert(if marked then present else missing, name)
		if #matches == 0 then
			return
		end
		if #matches > 1 then
			addProblem(
				problems,
				"kizon",
				`{parent:GetFullName()} に {name} が {#matches} 個ある（どれを置き直すか決められない）`
			)
			return
		end
		local folder = matches[1]
		local where = folder:GetFullName()
		local version = folder:GetAttribute(MARK)
		if version == nil then
			addProblem(
				problems,
				"kizon",
				`{where} にこの道具の印（Attribute の {MARK}）が無い。手で置いた物を消さないよう止めた（名前を変えるか、ほかの場所へ移してから流す）`
			)
		elseif typeof(version) ~= "string" then
			addProblem(
				problems,
				"kizon",
				`{where} の Attribute の {MARK} が文字列でない（{typeof(version)}）`
			)
		elseif not HASHED_VERSIONS[version] then
			addProblem(
				problems,
				"kizon",
				`{where} の版 {version} は、置いたときの中身の印が無いか知らない版で、手で直したかを確かめられない。中身を確かめてから手で移す`
			)
		elseif not folder:IsA("Folder") then
			addProblem(problems, "kizon", `{where} が Folder でない（{folder.ClassName}）`)
		else
			local hash, count = Iga1Kari.fingerprint(folder)
			local savedHash, savedCount = folder:GetAttribute(HASH), folder:GetAttribute(KAZU)
			if typeof(savedHash) ~= "string" or typeof(savedCount) ~= "number" then
				addProblem(problems, "kizon", `{where} に置いたときの中身の印（{HASH}・{KAZU}）が無い`)
			elseif savedHash ~= hash or savedCount ~= count then
				addProblem(
					problems,
					"kizon",
					`{where} の中身が置いたときと違う（子孫 {savedCount} → {count}、中身の印 {savedHash} → {hash}）。手で直した物を消さないよう止めた`
				)
			else
				table.insert(found, { name = name, folder = folder, parent = parent })
			end
		end
	end
	for _, name in OWNED do
		look(site.mejirushi, name)
	end
	look(site.kukaku, KAZARI)
	if #present > 0 and #missing > 0 then
		addProblem(
			problems,
			"kizon",
			`前に置いた物が一部だけある（{table.concat(missing, "、")} が無い）。手で消したか移した跡なので止めた`
		)
	end
	local kai = {}
	for _, item in found do
		kai[tostring(item.folder:GetAttribute(KAI))] = true
	end
	if #found > 0 and next(kai, next(kai)) ~= nil then
		addProblem(
			problems,
			"kizon",
			"前に置いた物の置いた回（Attribute の Iga1KariKai）が混ざっている"
		)
	end
	-- 決まった場所の外に、この道具の印の付いた物があれば止める
	local expected: { [Instance]: boolean } = {}
	for _, item in found do
		expected[item.folder] = true
	end
	for _, descendant in site.stages:GetDescendants() do
		if descendant:GetAttribute(MARK) ~= nil and not expected[descendant] then
			local name = descendant.Name
			local parent = descendant.Parent
			local inPlace = (parent == site.mejirushi and table.find(OWNED, name) ~= nil)
				or (parent == site.kukaku and name == KAZARI)
			if not inPlace then
				addProblem(
					problems,
					"shozai",
					`{descendant:GetFullName()} にこの道具の印が付いている（決まった場所の外）。手で移した物を消さないよう止めた`
				)
			end
		end
	end
	local hokan = {}
	for _, child in env.serverStorage:GetChildren() do
		if child.Name == HOKAN then
			table.insert(hokan, child)
		end
	end
	if #hokan > 1 then
		addProblem(problems, "hokan", `ServerStorage に {HOKAN} が {#hokan} 個ある`)
	elseif #hokan == 1 and hokan[1]:GetAttribute(HOKAN) ~= true then
		addProblem(
			problems,
			"hokan",
			`ServerStorage.{HOKAN} にこの道具の印が無い（手で作ったフォルダ）。保管に使えないので止めた`
		)
	end
	return found
end

-- 経路・拠点の中・出撃地点・退避地点の床を調べる（この道具は床を作らないので、置く前に歩けることを確かめる）
local function checkWalkable(site: Site, env: Env, problems: Problems, notes: { string })
	local center = site.center
	local fromY = center.Y + 500
	local hits: { [Instance]: number } = {}
	local samples = 0
	local function probe(label: string, x: number, z: number, previousY: number?, body: boolean): number?
		samples += 1
		local y, hit = env.raycastDown(center.X + x, center.Z + z, fromY)
		if y == nil then
			addProblem(problems, "yuka", `{label} の ({round(x)}, {round(z)}) の下に歩ける床が無い`)
			return nil
		end
		if hit then
			hits[hit] = (hits[hit] or 0) + 1
		end
		if previousY and math.abs(y - previousY) > STEP_LIMIT then
			addProblem(
				problems,
				"dan",
				`{label} の ({round(x)}, {round(z)}) に高さ {round(math.abs(y - previousY))} の段がある`
			)
		end
		if body then
			local blockers = env.obstacles(CFrame.new(center.X + x, y + 1 + BODY_SIZE.Y / 2, center.Z + z), BODY_SIZE)
			if #blockers > 0 then
				addProblem(
					problems,
					"jama",
					`{label} の ({round(x)}, {round(z)}) に通れない物 {blockers[1]:GetFullName()} がある`
				)
			end
		end
		return y
	end
	for _, tsunagari in TSUNAGARI do
		local points = routeOf(tsunagari)
		local label = `経路 {tsunagari.a}-{tsunagari.b}`
		local previousY: number? = nil
		for index = 1, #points - 1 do
			local from, to = points[index], points[index + 1]
			local dx, dz = to.x - from.x, to.z - from.z
			local steps = math.max(1, math.ceil(math.sqrt(dx * dx + dz * dz) / ROUTE_STEP))
			local first = if index == 1 then 0 else 1
			for step = first, steps do
				local t = step / steps
				previousY = probe(label, from.x + dx * t, from.z + dz * t, previousY, true) or previousY
			end
		end
	end
	local routeSamples = samples
	for _, kyoten in KYOTEN do
		local half = kyoten.size / 2
		local x = -half + AREA_STEP / 2
		while x < half do
			local z = -half + AREA_STEP / 2
			while z < half do
				probe(`拠点 {kyoten.id} の中`, kyoten.x + x, kyoten.z + z, nil, false)
				z += AREA_STEP
			end
			x += AREA_STEP
		end
	end
	for _, child in site.chiten:GetChildren() do
		if child:IsA("BasePart") then
			local position = (child :: BasePart).CFrame.Position
			probe(`出撃地点 {child.Name}`, position.X - center.X, position.Z - center.Z, nil, true)
		end
	end
	for _, item in TAIHI do
		probe(`退避地点 {item.id}`, item.x, item.z, nil, true)
	end
	local names = {}
	for instance, count in hits do
		table.insert(names, `{instance:GetFullName()} {count} 点`)
	end
	table.sort(names)
	local floors = if #names > 0 then table.concat(names, "、") else "無し"
	table.insert(
		notes,
		`床の検査: 経路 {#TSUNAGARI} 本を {ROUTE_STEP} スタッドごとに {routeSamples} 点（体の通る箱も）、拠点 {#KYOTEN} か所の中・出撃地点・退避地点と合わせて {samples} 点。当たった床は {floors}`
	)
end

-- 守る物（床・範囲・出撃地点・ほかの目印・ほかの区画・ロビー・地形）の中身をまとめた文。置く前後で比べる
local function protectedState(site: Site, env: Env): string
	local owned: { [string]: boolean } = {}
	for _, name in OWNED do
		owned[name] = true
	end
	local lines = {}
	local function add(instance: Instance)
		local hash, count = Iga1Kari.fingerprint(instance)
		table.insert(lines, `{instance:GetFullName()}={hash}/{count}`)
	end
	for _, child in site.kukaku:GetChildren() do
		if child ~= site.mejirushi and child.Name ~= KAZARI then
			add(child)
		end
	end
	for _, child in site.mejirushi:GetChildren() do
		if not owned[child.Name] then
			add(child)
		end
	end
	for _, zone in site.stages:GetChildren() do
		if zone ~= site.kukaku then
			add(zone)
		end
	end
	local lobby = env.workspace:FindFirstChild("Lobby")
	if lobby then
		add(lobby)
	end
	table.insert(lines, `Terrain={env.terrainCells()}`)
	table.sort(lines)
	return table.concat(lines, "\n")
end

-- 2. 新しい物を区画の外（親なし）で組む

local function newFolder(name: string, parent: Instance?): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	if parent then
		folder.Parent = parent
	end
	return folder
end

local function part(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local created = Instance.new("Part")
	created.Name = name
	created.Anchored = true
	created.CanCollide = false
	created.CanTouch = false
	created.CanQuery = false
	created.Size = size
	created.CFrame = cframe
	created.Color = color
	created.TopSurface = Enum.SurfaceType.Smooth
	created.BottomSurface = Enum.SurfaceType.Smooth
	created.Parent = parent
	return created
end

local function marker(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local created = part(name, size, cframe, color, parent)
	created.Material = Enum.Material.SmoothPlastic
	created.CastShadow = false
	created.Transparency = 0.5
	created:AddTag(MEJIRUSHI_TAG)
	return created
end

local function facing(degrees: number): Vector3
	local angle = math.rad(degrees)
	return Vector3.new(math.sin(angle), 0, -math.cos(angle))
end

-- 柵の辺。中心からの向き（normal）と、辺に沿った向き（along）
type Hen = { name: string, normal: Point, along: Point }
local SIDES: { Hen } = {
	{ name = "Kita", normal = { x = 0, z = -1 }, along = { x = 1, z = 0 } },
	{ name = "Minami", normal = { x = 0, z = 1 }, along = { x = 1, z = 0 } },
	{ name = "Higashi", normal = { x = 1, z = 0 }, along = { x = 0, z = 1 } },
	{ name = "Nishi", normal = { x = -1, z = 0 }, along = { x = 0, z = 1 } },
}

-- 拠点から道が出ていく向き（中心から、道の次の点への向き）
local function exitsOf(kyoten: Kyoten): { Point }
	local result = {}
	for _, tsunagari in TSUNAGARI do
		local points = routeOf(tsunagari)
		local nextPoint: Point? = nil
		if tsunagari.a == kyoten.id then
			nextPoint = points[2]
		elseif tsunagari.b == kyoten.id then
			nextPoint = points[#points - 1]
		end
		if nextPoint then
			local dx, dz = nextPoint.x - kyoten.x, nextPoint.z - kyoten.z
			local length = math.sqrt(dx * dx + dz * dz)
			table.insert(result, { x = dx / length, z = dz / length })
		end
	end
	return result
end

-- 柵の辺に沿った区間（拠点の中心からの位置）と、柵の部品 1 つ（x・z は区画の中心からの位置、along は長さの向き）
type Kukan = { from: number, to: number }
type SakuBuhin = { name: string, hen: string, x: number, z: number, length: number, along: Point }

-- 拠点の柵の、辺ごとの出入り口（道が柵を横切る区間。from の小さい順）。両脇に柱を立てる
local function deiriguchiOf(kyoten: Kyoten): { [string]: { Kukan } }
	local half = kyoten.size / 2 + FENCE_MARGIN
	-- 道が柵を横切る位置（辺ごとの、辺に沿った位置）
	local gaps: { [string]: { number } } = { Kita = {}, Minami = {}, Higashi = {}, Nishi = {} }
	for _, exit in exitsOf(kyoten) do
		-- 中心から exit の向きに進んで、最初に当たる辺
		local tX = if math.abs(exit.x) > 1e-6 then half / math.abs(exit.x) else math.huge
		local tZ = if math.abs(exit.z) > 1e-6 then half / math.abs(exit.z) else math.huge
		if tX < tZ then
			table.insert(gaps[if exit.x > 0 then "Higashi" else "Nishi"], exit.z * tX)
		else
			table.insert(gaps[if exit.z > 0 then "Minami" else "Kita"], exit.x * tZ)
		end
	end
	local result: { [string]: { Kukan } } = {}
	for name, offsets in gaps do
		local cuts: { Kukan } = {}
		for _, offset in offsets do
			local from = math.clamp(offset - GAP_WIDTH / 2, -half, half)
			local to = math.clamp(offset + GAP_WIDTH / 2, -half, half)
			table.insert(cuts, { from = from, to = to })
		end
		table.sort(cuts, function(p, q)
			return p.from < q.from
		end)
		result[name] = cuts
	end
	return result
end

-- 拠点の柵の 1 辺の部品。辺の上の [-half, half] から、出入り口（deiriguchi）と、kuchi が true なら退避の口（TAIHI_KUCHI）を
-- 抜いた区間ごとに 1 つ。kuchi が false なら、退避の口を切る前の形（版 2026-11-04.1 までの形。MODE の mon が切る前かを確かめる）
local function sakuOf(kyoten: Kyoten, side: Hen, deiriguchi: { Kukan }, kuchi: boolean): { SakuBuhin }
	local half = kyoten.size / 2 + FENCE_MARGIN
	local cuts = table.clone(deiriguchi)
	if kuchi then
		local tashita = false
		for _, item in TAIHI_KUCHI do
			if item.kyoten == kyoten.id and item.hen == side.name then
				table.insert(cuts, { from = math.clamp(item.from, -half, half), to = math.clamp(item.to, -half, half) })
				tashita = true
			end
		end
		if tashita then
			table.sort(cuts, function(p, q)
				return p.from < q.from
			end)
		end
	end
	local segments: { Kukan } = {}
	local cursor = -half
	for _, cut in cuts do
		if cut.from > cursor then
			table.insert(segments, { from = cursor, to = cut.from })
		end
		cursor = math.max(cursor, cut.to)
	end
	if cursor < half then
		table.insert(segments, { from = cursor, to = half })
	end
	local baseX = kyoten.x + side.normal.x * half
	local baseZ = kyoten.z + side.normal.z * half
	local list: { SakuBuhin } = {}
	for index, segment in segments do
		local length = segment.to - segment.from
		if length < 1 then
			continue
		end
		local mid = (segment.from + segment.to) / 2
		table.insert(list, {
			name = `{kyoten.id}-{side.name}-{index}`,
			hen = side.name,
			x = baseX + side.along.x * mid,
			z = baseZ + side.along.z * mid,
			length = length,
			along = side.along,
		})
	end
	return list
end

local function build(site: Site, env: Env, kai: string, failAt: string?): Built
	local center = site.center
	local function groundY(x: number, z: number): number
		local y = env.raycastDown(center.X + x, center.Z + z, center.Y + 500)
		if y == nil then
			error(`({round(x)}, {round(z)}) の下に地面が無い`, 0)
		end
		return y
	end
	local function world(x: number, y: number, z: number): Vector3
		return Vector3.new(center.X + x, y, center.Z + z)
	end

	-- 目印
	local kyotenFolder = newFolder("Kyoten")
	for _, kyoten in KYOTEN do
		local y = groundY(kyoten.x, kyoten.z)
		marker(
			kyoten.id,
			Vector3.new(kyoten.size, KYOTEN_HEIGHT, kyoten.size),
			CFrame.new(world(kyoten.x, y + KYOTEN_HEIGHT / 2, kyoten.z)),
			GUN_COLOR[kyoten.gun],
			kyotenFolder
		)
	end

	local tsunagariFolder = newFolder("Tsunagari")
	for _, tsunagari in TSUNAGARI do
		local route = newFolder(`{tsunagari.a}-{tsunagari.b}`, tsunagariFolder)
		route:SetAttribute("KyotenA", tsunagari.a)
		route:SetAttribute("KyotenB", tsunagari.b)
		for index, point in tsunagari.keiyuten do
			local y = groundY(point.x, point.z)
			marker(
				tostring(index),
				Vector3.one * KEIYUTEN_SIZE,
				CFrame.new(world(point.x, y + KEIYUTEN_SIZE / 2, point.z)),
				Color3.new(1, 1, 1),
				route
			)
		end
	end

	local taihiFolder = newFolder("TaihiChiten")
	for _, chiten in TAIHI do
		local standing = world(chiten.x, groundY(chiten.x, chiten.z) + TAIHI_SIZE.Y / 2, chiten.z)
		local created = marker(
			chiten.id,
			TAIHI_SIZE,
			CFrame.lookAt(standing, standing + facing(chiten.facing)),
			Color3.fromRGB(120, 200, 255),
			taihiFolder
		)
		created:SetAttribute("Kyoten", chiten.kyoten)
	end

	local rakusekiFolder = newFolder("RakusekiChiten")
	for _, chiten in RAKUSEKI do
		local y = groundY(chiten.x, chiten.z)
		local created = marker(
			chiten.id,
			Vector3.one * RAKUSEKI_SIZE,
			CFrame.new(world(chiten.x, y + RAKUSEKI_SIZE / 2, chiten.z)),
			Color3.fromRGB(150, 110, 70),
			rakusekiFolder
		)
		created:SetAttribute("KyotenA", chiten.a)
		created:SetAttribute("KyotenB", chiten.b)
	end

	local daikakeiFolder = newFolder("DaikakeiChiiki")
	for _, chiiki in DAIKAKEI do
		local y = groundY(chiiki.x, chiiki.z)
		-- 前の向き（LookVector）が yaw になるよう、縦の軸のまわりに -yaw だけ回す
		marker(
			chiiki.id,
			Vector3.new(chiiki.sizeX, DAIKAKEI_THICKNESS, chiiki.sizeZ),
			CFrame.new(world(chiiki.x, y + DAIKAKEI_THICKNESS / 2, chiiki.z))
				* CFrame.Angles(0, -math.rad(chiiki.yaw), 0),
			Color3.fromRGB(230, 90, 30),
			daikakeiFolder
		)
	end

	if failAt == "build" then
		error("検査用の途中失敗（組む途中）", 0)
	end

	-- 装飾
	local kazari = newFolder(KAZARI)
	local michiFolder = newFolder("Michi", kazari)
	local hirobaFolder = newFolder("Hiroba", kazari)
	local sakuFolder = newFolder("Saku", kazari)
	local monFolder = newFolder("Mon", kazari)
	local hataFolder = newFolder("Hata", kazari)
	local hakoFolder = newFolder("Hako", kazari)

	-- 道。拠点の中心から経由点を通って相手の拠点の中心まで、区間ごとに1枚（つなぎ目が切れないよう道幅だけ延ばす）
	for _, tsunagari in TSUNAGARI do
		local points = routeOf(tsunagari)
		for index = 1, #points - 1 do
			local from, to = points[index], points[index + 1]
			local dx, dz = to.x - from.x, to.z - from.z
			local length = math.sqrt(dx * dx + dz * dz)
			local midX, midZ = (from.x + to.x) / 2, (from.z + to.z) / 2
			local y = groundY(midX, midZ) + ROAD_TOP - 0.1
			local middle = world(midX, y, midZ)
			local road = part(
				`{tsunagari.a}-{tsunagari.b}-{index}`,
				Vector3.new(ROAD_WIDTH, 0.2, length + ROAD_WIDTH),
				CFrame.lookAt(middle, middle + Vector3.new(dx, 0, dz)),
				ROAD_COLOR,
				michiFolder
			)
			road.Material = Enum.Material.Ground
			road.CastShadow = false
		end
	end

	local function crate(name: string, x: number, z: number, size: number, parent: Instance)
		local y = groundY(x, z)
		local created = part(
			name,
			Vector3.one * size,
			CFrame.new(world(x, y + size / 2, z)) * CFrame.Angles(0, math.rad((x * 7 + z * 3) % 40 - 20), 0),
			CRATE_COLOR,
			parent
		)
		created.Material = Enum.Material.WoodPlanks
	end

	for _, kyoten in KYOTEN do
		local y = groundY(kyoten.x, kyoten.z)
		local half = kyoten.size / 2 + FENCE_MARGIN

		-- 広場
		local hiroba = part(
			kyoten.id,
			Vector3.new(kyoten.size, 0.2, kyoten.size),
			CFrame.new(world(kyoten.x, y + HIROBA_TOP - 0.1, kyoten.z)),
			HIROBA_COLOR,
			hirobaFolder
		)
		hiroba.Material = Enum.Material.Ground
		hiroba.CastShadow = false

		local deiriguchi = deiriguchiOf(kyoten)
		for _, side in SIDES do
			-- 低い柵。出入り口と退避の口を抜いた区間
			local cuts = deiriguchi[side.name]
			for _, buhin in sakuOf(kyoten, side, cuts, true) do
				local middle = world(buhin.x, y + FENCE_HEIGHT / 2, buhin.z)
				local fence = part(
					buhin.name,
					Vector3.new(FENCE_THICKNESS, FENCE_HEIGHT, buhin.length),
					CFrame.lookAt(middle, middle + Vector3.new(side.along.x, 0, side.along.z)),
					WOOD_COLOR,
					sakuFolder
				)
				fence.Material = Enum.Material.WoodPlanks
			end
			local baseX = kyoten.x + side.normal.x * half
			local baseZ = kyoten.z + side.normal.z * half
			-- 出入り口の両脇の柱。本陣は高い門（柱2本と笠木）。退避の口には立てない
			for index, cut in cuts do
				local postHeight = if kyoten.honjin then 14 else 6
				local postSize = if kyoten.honjin then 2 else 1.5
				for _, offset in { cut.from, cut.to } do
					local x, z = baseX + side.along.x * offset, baseZ + side.along.z * offset
					local post = part(
						`{kyoten.id}-{side.name}-{index}-Hashira`,
						Vector3.new(postSize, postHeight, postSize),
						CFrame.new(world(x, y + postHeight / 2, z)),
						DARK_WOOD_COLOR,
						monFolder
					)
					post.Material = Enum.Material.Wood
				end
				if kyoten.honjin then
					local mid = (cut.from + cut.to) / 2
					local x, z = baseX + side.along.x * mid, baseZ + side.along.z * mid
					local middle = world(x, y + 14.5, z)
					local beam = part(
						`{kyoten.id}-{side.name}-{index}-Kasagi`,
						Vector3.new(1.5, 1.5, cut.to - cut.from + 6),
						CFrame.lookAt(middle, middle + Vector3.new(side.along.x, 0, side.along.z)),
						DARK_WOOD_COLOR,
						monFolder
					)
					beam.Material = Enum.Material.Wood
				end
			end
		end

		-- 旗（四隅の内側）。布は所属の軍の色で、出撃している間はサーバーが塗り直す
		local inset = kyoten.size / 2 - 4
		local poleHeight = if kyoten.honjin then 20 else 16
		for index, corner in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			local x, z = kyoten.x + corner[1] * inset, kyoten.z + corner[2] * inset
			local base = groundY(x, z)
			local pole = part(
				`{kyoten.id}-{index}-Sao`,
				Vector3.new(0.6, poleHeight, 0.6),
				CFrame.new(world(x, base + poleHeight / 2, z)),
				POLE_COLOR,
				hataFolder
			)
			pole.Material = Enum.Material.Wood
			local cloth = part(
				`{kyoten.id}-{index}-Nuno`,
				Vector3.new(0.2, 6, 4),
				CFrame.new(world(x, base + poleHeight - 3.5, z + 2.3)),
				GUN_COLOR[kyoten.gun],
				hataFolder
			)
			cloth.Material = Enum.Material.Fabric
			cloth:AddTag(IRO_TAG)
			cloth:SetAttribute("Kyoten", kyoten.id)
		end

		-- 木箱（中の2隅）
		local boxInset = kyoten.size / 2 - 10
		crate(`{kyoten.id}-1`, kyoten.x - boxInset, kyoten.z - boxInset + 4, 4, hakoFolder)
		crate(`{kyoten.id}-2`, kyoten.x - boxInset + 5, kyoten.z - boxInset, 3, hakoFolder)
		crate(`{kyoten.id}-3`, kyoten.x + boxInset, kyoten.z + boxInset - 4, 4, hakoFolder)
	end

	local roots: { Root } = {
		{ name = "Kyoten", parent = site.mejirushi, folder = kyotenFolder },
		{ name = "Tsunagari", parent = site.mejirushi, folder = tsunagariFolder },
		{ name = "TaihiChiten", parent = site.mejirushi, folder = taihiFolder },
		{ name = "RakusekiChiten", parent = site.mejirushi, folder = rakusekiFolder },
		{ name = "DaikakeiChiiki", parent = site.mejirushi, folder = daikakeiFolder },
		{ name = KAZARI, parent = site.kukaku, folder = kazari },
	}
	local folders: { [string]: Instance } = {}
	local counts: { [string]: number } = {}
	local decor = 0
	for _, root in roots do
		root.folder:SetAttribute(MARK, Iga1Kari.VERSION)
		root.folder:SetAttribute(KAI, kai)
		local hash, count = Iga1Kari.fingerprint(root.folder)
		root.folder:SetAttribute(HASH, hash)
		root.folder:SetAttribute(KAZU, count)
		folders[root.name] = root.folder
		local parts = 0
		for _, descendant in root.folder:GetDescendants() do
			if descendant:IsA("BasePart") then
				parts += 1
			end
		end
		if root.name == KAZARI then
			decor = parts
		else
			counts[root.name] = parts
		end
	end
	return { roots = roots, folders = folders, counts = counts, decor = decor }
end

-- 組んだ物を、ゲームが目印を読むときと同じ検証と、部品の性質で確かめる
local function verifyBuilt(built: Built, Haichi: any, haichi: any, site: Site): { string }
	local problems = {}
	local folders = built.folders
	local kyotenNames = {}
	for _, child in folders.Kyoten:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(kyotenNames, child.Name)
		end
	end
	local routes = {}
	for _, route in folders.Tsunagari:GetChildren() do
		table.insert(routes, { kyotenA = route:GetAttribute("KyotenA"), kyotenB = route:GetAttribute("KyotenB") })
	end
	for _, warning in Haichi.compareMejirushi(haichi, kyotenNames, routes) do
		table.insert(problems, `組んだ目印: {warning}`)
	end
	local rakuseki = {}
	for _, child in folders.RakusekiChiten:GetChildren() do
		table.insert(
			rakuseki,
			{ id = child.Name, kyotenA = child:GetAttribute("KyotenA"), kyotenB = child:GetAttribute("KyotenB") }
		)
	end
	local _, rakusekiProblems = Haichi.checkRakusekiChiten(haichi, rakuseki)
	local taihi = {}
	for _, child in folders.TaihiChiten:GetChildren() do
		table.insert(taihi, { id = child.Name, kyoten = child:GetAttribute("Kyoten") })
	end
	local _, taihiProblems = Haichi.checkTaihiChiten(haichi, taihi)
	local daikakei = {}
	for _, child in folders.DaikakeiChiiki:GetChildren() do
		table.insert(daikakei, child.Name)
	end
	local _, daikakeiProblems = Haichi.checkDaikakeiChiiki(daikakei)
	for _, list in { rakusekiProblems, taihiProblems, daikakeiProblems } do
		for _, problem in list do
			table.insert(problems, `組んだ目印: {problem}`)
		end
	end
	for _, check in
		{
			{ "拠点", #kyotenNames, #KYOTEN },
			{ "つながり", #routes, #TSUNAGARI },
			{ "落石地点", #rakuseki, #RAKUSEKI },
			{ "退避地点", #taihi, #TAIHI },
			{ "大火計地域", #daikakei, #DAIKAKEI },
		} :: { { any } }
	do
		if check[2] ~= check[3] then
			table.insert(problems, `組んだ{check[1]}が {check[2]} 個（{check[3]} 個のはず）`)
		end
	end
	for _, root in built.roots do
		local isMarker = root.name ~= KAZARI
		for _, descendant in root.folder:GetDescendants() do
			if descendant:IsA("BasePart") then
				local piece = descendant :: BasePart
				local label = `{root.name} の {piece:GetFullName()}`
				if not piece.Anchored or piece.CanCollide or piece.CanTouch or piece.CanQuery then
					table.insert(problems, `{label} の固定・当たり判定・接触・空間クエリが違う`)
				end
				if piece:HasTag(MEJIRUSHI_TAG) ~= isMarker then
					table.insert(problems, `{label} のタグ {MEJIRUSHI_TAG} が違う`)
				end
				if piece:HasTag(IRO_TAG) and not byId[piece:GetAttribute("Kyoten") :: any] then
					table.insert(problems, `{label} の Attribute の Kyoten が拠点 ID でない`)
				end
				local position = piece.CFrame.Position
				if
					math.abs(position.X - site.center.X) > site.halfX
					or position.Z < site.minZ
					or position.Z > site.maxZ
				then
					table.insert(problems, `{label} が区画の範囲からはみ出す`)
				end
			elseif not descendant:IsA("Folder") then
				table.insert(
					problems,
					`{root.name} に Folder と Part のほかの物（{descendant.ClassName}）がある`
				)
			end
		end
	end
	return problems
end

-- 3. 置き換える（失敗したら 4. で戻す）

local function swap(
	site: Site,
	env: Env,
	options: Options,
	owned: { Owned },
	built: Built?,
	before: string,
	kai: string,
	result: Result
): boolean
	local undo: { () -> () } = {}
	local createdHokan: Instance? = nil
	local backupFolder: Instance? = nil
	local recordingId: string? = if env.recording then env.recording.begin() else nil
	local function step(name: string)
		if options.failAt == name then
			error(`検査用の途中失敗（{name}）`, 0)
		end
	end
	local function hook(name: string)
		local fn = options.hooks and options.hooks[name]
		if fn then
			fn()
		end
	end

	local ok, err = pcall(function()
		if #owned > 0 then
			local hokan = env.serverStorage:FindFirstChild(HOKAN)
			if not hokan then
				local created = newFolder(HOKAN)
				created:SetAttribute(HOKAN, true)
				created.Parent = env.serverStorage
				table.insert(undo, function()
					created.Parent = nil
				end)
				createdHokan = created
				hokan = created
			end
			local folder = newFolder(kai)
			folder:SetAttribute(HOKAN, true)
			folder.Parent = hokan
			table.insert(undo, function()
				folder.Parent = nil
			end)
			backupFolder = folder
			for _, item in owned do
				local previous = item.folder:GetAttribute(MOTO)
				item.folder:SetAttribute(MOTO, item.parent:GetFullName())
				item.folder.Parent = folder
				table.insert(undo, function()
					item.folder.Parent = item.parent
					item.folder:SetAttribute(MOTO, previous)
				end)
			end
		end
		step("backup")
		hook("afterBackup")
		if built then
			for _, root in built.roots do
				root.folder.Parent = root.parent
				table.insert(undo, function()
					root.folder.Parent = nil
				end)
			end
		end
		step("parent")
		hook("afterParent")
		step("verify")
		local problems = {}
		if built then
			for _, root in built.roots do
				local same = 0
				for _, child in root.parent:GetChildren() do
					if child.Name == root.name then
						same += 1
					end
				end
				if root.folder.Parent ~= root.parent or same ~= 1 then
					table.insert(
						problems,
						`{root.parent:GetFullName()}.{root.name} が置いた物だけになっていない（同じ名前 {same} 個）`
					)
				end
				local hash, count = Iga1Kari.fingerprint(root.folder)
				if hash ~= root.folder:GetAttribute(HASH) or count ~= root.folder:GetAttribute(KAZU) then
					table.insert(problems, `{root.name} の中身が組んだときと違う`)
				end
			end
			-- ゲームが出撃を受け付けるかを決める数え方（KukakuService.kyotenMejirushiCount）で拠点の目印を数える
			local kyoten = site.mejirushi:FindFirstChild("Kyoten")
			local count = 0
			for _, child in if kyoten then kyoten:GetChildren() else {} do
				if child:IsA("BasePart") then
					count += 1
				end
			end
			if count ~= #KYOTEN then
				table.insert(problems, `拠点の目印が {count} 個（{#KYOTEN} 個のはず）`)
			end
		end
		for _, item in owned do
			if item.folder.Parent ~= backupFolder or item.parent:FindFirstChild(item.name) == item.folder then
				table.insert(problems, `前に置いた {item.name} を保管へ移せていない`)
			end
		end
		if protectedState(site, env) ~= before then
			table.insert(
				problems,
				"床・範囲・出撃地点・ほかの目印・ほかの区画・ロビー・地形のどれかが、置く前と変わった"
			)
		end
		if #problems > 0 then
			error(`置いた後の確認で食い違った: {table.concat(problems, "／")}`, 0)
		end
	end)

	if ok then
		if recordingId and env.recording then
			env.recording.finish(recordingId, true)
			result.recording = "commit"
		end
		result.replaced = #owned
		result.backup = if backupFolder then backupFolder:GetFullName() else nil
		return true
	end

	-- 4. 戻す（後に行った順から）
	local undoErrors = {}
	for index = #undo, 1, -1 do
		local undone, undoErr = pcall(undo[index])
		if not undone then
			table.insert(undoErrors, tostring(undoErr))
		end
	end
	if recordingId and env.recording then
		env.recording.finish(recordingId, false)
		result.recording = "cancel"
	end
	result.rolledBack = true
	table.insert(result.problems, `置き換えの途中で失敗したので、置く前の状態へ戻した: {err}`)
	-- 戻せたかを確かめる
	local restored = #undoErrors == 0
	for _, item in owned do
		local hash, count = Iga1Kari.fingerprint(item.folder)
		if
			item.folder.Parent ~= item.parent
			or hash ~= item.folder:GetAttribute(HASH)
			or count ~= item.folder:GetAttribute(KAZU)
		then
			restored = false
		end
	end
	if built then
		for _, root in built.roots do
			if root.folder.Parent ~= nil then
				restored = false
			end
		end
	end
	if createdHokan and createdHokan.Parent ~= nil then
		restored = false
	end
	if protectedState(site, env) ~= before then
		table.insert(
			result.problems,
			"床・範囲・出撃地点・ほかの目印・ほかの区画・ロビー・地形のどれかが、置く前と違う（この道具は触れていない。ほかの変更を確かめる）"
		)
	end
	if not restored then
		table.insert(
			result.problems,
			`戻しきれなかった（{table.concat(undoErrors, "／")}）。ServerStorage.{HOKAN} と区画の中を確かめ、Studio の元に戻すか、本人が確保した保存版から戻す`
		)
	end
	return false
end

-- 床と範囲を北へ延ばす（MODE の encho）。両方が延ばす前の形のときだけ変え、すでに延ばしてあれば何もしない
local function runEncho(env: Env, result: Result, problems: Problems)
	local kukaku = (env.workspace:FindFirstChild("Stages") :: Instance):FindFirstChild(KUKAKU) :: Instance
	local floor = kukaku:FindFirstChild("Floor") :: BasePart
	local bounds = (kukaku:FindFirstChild("Mejirushi") :: Instance):FindFirstChild("Bounds") :: BasePart
	local function isShape(item: BasePart, shape: { centerZ: number, sizeZ: number }): boolean
		return math.abs(item.CFrame.Position.Z - shape.centerZ) < 0.01 and math.abs(item.Size.Z - shape.sizeZ) < 0.01
	end
	local function setShape(item: BasePart, shape: { centerZ: number, sizeZ: number })
		local position = item.CFrame.Position
		item.Size = Vector3.new(item.Size.X, item.Size.Y, shape.sizeZ)
		item.CFrame = item.CFrame + Vector3.new(0, 0, shape.centerZ - position.Z)
	end
	local mae, ato = Iga1Kari.ENCHO.mae, Iga1Kari.ENCHO.ato
	if isShape(floor, ato) and isShape(bounds, ato) then
		table.insert(result.notes, "床と範囲はもう延ばしてある（何も変えていない）")
		result.ok = true
		result.stage = "done"
		return
	end
	if not (isShape(floor, mae) and isShape(bounds, mae)) then
		addProblem(
			problems,
			"encho",
			`床（Z の中心 {round(floor.CFrame.Position.Z)}、長さ {round(floor.Size.Z)}）か範囲（Z の中心 {round(
				bounds.CFrame.Position.Z
			)}、長さ {round(bounds.Size.Z)}）が、延ばす前の形でも延ばした後の形でもない。手で直した物を変えないよう止めた`
		)
		return
	end
	result.stage = "swap"
	local recording = env.recording
	local id = if recording then recording.begin() else nil
	local done, err = pcall(function()
		setShape(floor, ato)
		setShape(bounds, ato)
		if not (isShape(floor, ato) and isShape(bounds, ato)) then
			error("延ばした後の形になっていない")
		end
	end)
	if not done then
		setShape(floor, mae)
		setShape(bounds, mae)
		result.rolledBack = true
		if recording and id then
			recording.finish(id, false)
			result.recording = "cancel"
		end
		addProblem(problems, "encho", `床と範囲を延ばせなかった（元の形へ戻した）: {err}`)
		return
	end
	if recording and id then
		recording.finish(id, true)
		result.recording = "commit"
	end
	table.insert(
		result.notes,
		`床と範囲を北へ延ばした（Z の中心 {mae.centerZ} → {ato.centerZ}、長さ {mae.sizeZ} → {ato.sizeZ}）`
	)
	result.ok = true
	result.stage = "done"
end

-- 伊賀の本陣の柵に退避の口を切る（MODE の mon。#129 の PM判断 2026-11-20 11:45 と、同じ日の本人の了承）。
-- 前に置いた KariSenjo（owned。中身が置いたときのままと確かめた物）の Saku の下で、退避の口のある辺の柵だけを、切る前の形
-- （sakuOf の kuchi が false）から切った後の形（true）にする。切る前の形のときだけ変え、もう切ってあれば何もしない。
-- 目印・保管・ほかの装飾には触れない
local function runMon(site: Site, env: Env, options: Options, owned: { Owned }, result: Result, problems: Problems)
	local placed: Instance? = nil
	for _, item in owned do
		if item.name == KAZARI then
			placed = item.folder
		end
	end
	if not placed then
		addProblem(
			problems,
			"mon",
			`{site.kukaku:GetFullName()}.{KAZARI} にこの道具が置いた装飾が無い（切る柵が無い）`
		)
		return
	end
	local kazari: Instance = placed
	local sakuChild = kazari:FindFirstChild("Saku")
	if not (sakuChild and sakuChild:IsA("Folder")) then
		addProblem(problems, "mon", `{kazari:GetFullName()}.Saku が無い`)
		return
	end
	local sakuFolder: Instance = sakuChild

	-- 退避の口のある辺の、切る前の部品と切った後の部品
	local mae: { SakuBuhin } = {}
	local ato: { SakuBuhin } = {}
	for _, kyoten in KYOTEN do
		local deiriguchi = deiriguchiOf(kyoten)
		for _, side in SIDES do
			local aru = false
			for _, item in TAIHI_KUCHI do
				aru = aru or (item.kyoten == kyoten.id and item.hen == side.name)
			end
			if aru then
				for _, buhin in sakuOf(kyoten, side, deiriguchi[side.name], false) do
					table.insert(mae, buhin)
				end
				for _, buhin in sakuOf(kyoten, side, deiriguchi[side.name], true) do
					table.insert(ato, buhin)
				end
			end
		end
	end
	local maeOf: { [string]: SakuBuhin } = {}
	for _, buhin in mae do
		maeOf[buhin.name] = buhin
	end
	local atoOf: { [string]: SakuBuhin } = {}
	for _, buhin in ato do
		atoOf[buhin.name] = buhin
	end

	local function find(name: string): (BasePart?, number)
		local found: BasePart? = nil
		local count = 0
		for _, child in sakuFolder:GetChildren() do
			if child.Name == name then
				count += 1
				if child:IsA("BasePart") then
					found = child
				end
			end
		end
		return found, count
	end
	-- 部品が buhin の形か（厚み・高さ・長さ、東西と南北の位置、長さの向き。高さの位置は置いたときのままにする）
	local function isBuhin(item: BasePart, buhin: SakuBuhin): boolean
		local position, look = item.CFrame.Position, item.CFrame.LookVector
		return math.abs(item.Size.X - FENCE_THICKNESS) < 0.01
			and math.abs(item.Size.Y - FENCE_HEIGHT) < 0.01
			and math.abs(item.Size.Z - buhin.length) < 0.01
			and math.abs(position.X - (site.center.X + buhin.x)) < 0.01
			and math.abs(position.Z - (site.center.Z + buhin.z)) < 0.01
			and math.abs(look.X * buhin.along.x + look.Z * buhin.along.z) > 0.999
	end
	-- list の部品がどれも 1 つずつその形であり、nai の名前の部品が無いか
	local function isShape(list: { SakuBuhin }, nai: { [string]: SakuBuhin }): boolean
		for _, buhin in list do
			local item, count = find(buhin.name)
			if not item or count ~= 1 or not isBuhin(item, buhin) then
				return false
			end
		end
		for name in nai do
			local _, count = find(name)
			if count > 0 then
				return false
			end
		end
		return true
	end
	local function label(buhin: SakuBuhin): string
		return `{buhin.name} 長さ {round(buhin.length)}・位置 ({round(site.center.X + buhin.x)}, {round(
			site.center.Z + buhin.z
		)})`
	end

	if isShape(ato, {}) then
		table.insert(
			result.notes,
			`伊賀の本陣の柵はもう退避の口で切ってある（{#ato} 部品。何も変えていない）`
		)
		result.ok = true
		result.stage = "done"
		return
	end
	-- 切った後にだけある部品（足す部品）と、切る前にだけある部品（この道具は部品を消さないので、あれば止める）
	local tasu: { [string]: SakuBuhin } = {}
	for _, buhin in ato do
		if not maeOf[buhin.name] then
			tasu[buhin.name] = buhin
		end
	end
	for _, buhin in mae do
		if not atoOf[buhin.name] then
			addProblem(
				problems,
				"mon",
				`{buhin.name} が切った後の形に無い（道具の退避の口の表を確かめる）`
			)
			return
		end
	end
	if not isShape(mae, tasu) then
		local ima = {}
		for _, child in sakuFolder:GetChildren() do
			if (maeOf[child.Name] or atoOf[child.Name]) and child:IsA("BasePart") then
				local position = child.CFrame.Position
				table.insert(
					ima,
					`{child.Name} 長さ {round(child.Size.Z)}・位置 ({round(position.X)}, {round(position.Z)})`
				)
			end
		end
		table.sort(ima)
		local maeLabels, atoLabels = {}, {}
		for _, buhin in mae do
			table.insert(maeLabels, label(buhin))
		end
		for _, buhin in ato do
			table.insert(atoLabels, label(buhin))
		end
		addProblem(
			problems,
			"mon",
			`伊賀の本陣の柵が、切る前の形（{table.concat(maeLabels, "、")}）でも切った後の形（{table.concat(
				atoLabels,
				"、"
			)}）でもない。今は {if #ima > 0 then table.concat(ima, "、") else "部品が無い"}。手で直した物を変えないよう止めた`
		)
		return
	end

	-- 変える部品のほかの中身（KariSenjo の中の、変える部品を除いた並び）。切る前後で比べる
	local function hoka(nozoku: { [Instance]: boolean }): string
		local lines = { describe(kazari, kazari) }
		for _, descendant in kazari:GetDescendants() do
			if not nozoku[descendant] then
				table.insert(lines, describe(descendant, kazari))
			end
		end
		table.sort(lines)
		return table.concat(lines, "\n")
	end
	local kaeru: { [Instance]: boolean } = {}
	local moto: { { item: BasePart, size: Vector3, cframe: CFrame } } = {}
	local motoOfHen: { [string]: BasePart } = {}
	for _, buhin in mae do
		local item = find(buhin.name) :: BasePart
		kaeru[item] = true
		table.insert(moto, { item = item, size = item.Size, cframe = item.CFrame })
		motoOfHen[buhin.hen] = motoOfHen[buhin.hen] or item
	end
	local hokaMae = hoka(kaeru)
	local before = protectedState(site, env)
	local versionMae, hashMae, kazuMae = kazari:GetAttribute(MARK), kazari:GetAttribute(HASH), kazari:GetAttribute(KAZU)
	local function setBuhin(item: BasePart, buhin: SakuBuhin)
		local position = item.CFrame.Position
		item.Size = Vector3.new(item.Size.X, item.Size.Y, buhin.length)
		item.CFrame = item.CFrame
			+ Vector3.new(site.center.X + buhin.x - position.X, 0, site.center.Z + buhin.z - position.Z)
	end

	result.stage = "swap"
	local recording = env.recording
	local id = if recording then recording.begin() else nil
	local tashita: { Instance } = {}
	local hashAto, kazuAto = "", 0
	local done, err = pcall(function()
		for _, buhin in ato do
			if maeOf[buhin.name] then
				setBuhin(find(buhin.name) :: BasePart, buhin)
			end
		end
		-- 足す部品は、同じ辺の切る前の部品の写し（材質・色・当たり判定・高さ・向きをそのまま受け継ぐ）
		for _, buhin in ato do
			if tasu[buhin.name] then
				local utsushi = motoOfHen[buhin.hen]:Clone()
				utsushi.Name = buhin.name
				setBuhin(utsushi, buhin)
				table.insert(tashita, utsushi)
				kaeru[utsushi] = true
				utsushi.Parent = sakuFolder
			end
		end
		hashAto, kazuAto = Iga1Kari.fingerprint(kazari)
		kazari:SetAttribute(MARK, Iga1Kari.VERSION)
		kazari:SetAttribute(HASH, hashAto)
		kazari:SetAttribute(KAZU, kazuAto)
		if options.failAt == "mon" then
			error("検査用の途中失敗（mon）", 0)
		end
		local hook = options.hooks and options.hooks.afterMon
		if hook then
			hook()
		end
		local mondai = {}
		if not isShape(ato, {}) then
			table.insert(mondai, "柵が切った後の形になっていない")
		end
		if kazuAto ~= (kazuMae :: number) + #tashita then
			table.insert(mondai, `{KAZARI} の子孫が {kazuMae} → {kazuAto}（足した部品は {#tashita}）`)
		end
		if hoka(kaeru) ~= hokaMae then
			table.insert(mondai, `{KAZARI} の、本陣の柵のほかの中身が変わった`)
		end
		for _, item in owned do
			if item.folder ~= kazari then
				local hash, count = Iga1Kari.fingerprint(item.folder)
				if
					item.folder.Parent ~= item.parent
					or hash ~= item.folder:GetAttribute(HASH)
					or count ~= item.folder:GetAttribute(KAZU)
				then
					table.insert(mondai, `目印の {item.name} が変わった`)
				end
			end
		end
		if protectedState(site, env) ~= before then
			table.insert(
				mondai,
				"床・範囲・出撃地点・ほかの目印・ほかの区画・ロビー・地形のどれかが、切る前と変わった"
			)
		end
		if #mondai > 0 then
			error(`切った後の確認で食い違った: {table.concat(mondai, "／")}`, 0)
		end
	end)
	if not done then
		-- 元の形へ戻す（足した部品を外し、長さと位置と印を戻す）
		local modoshita = pcall(function()
			for _, utsushi in tashita do
				utsushi.Parent = nil
			end
			for _, item in moto do
				item.item.Size = item.size
				item.item.CFrame = item.cframe
			end
			kazari:SetAttribute(MARK, versionMae)
			kazari:SetAttribute(HASH, hashMae)
			kazari:SetAttribute(KAZU, kazuMae)
		end)
		if recording and id then
			recording.finish(id, false)
			result.recording = "cancel"
		end
		result.rolledBack = true
		addProblem(problems, "mon", `柵を切る途中で失敗したので、切る前の形へ戻した: {err}`)
		local hash, count = Iga1Kari.fingerprint(kazari)
		if not modoshita or hash ~= hashMae or count ~= kazuMae then
			addProblem(
				problems,
				"mon",
				`戻しきれなかった。{sakuFolder:GetFullName()} の本陣の柵を確かめ、Studio の元に戻すか、本人が確保した保存版から戻す`
			)
		end
		return
	end
	if recording and id then
		recording.finish(id, true)
		result.recording = "commit"
	end
	local kaeta = {}
	for _, buhin in ato do
		table.insert(
			kaeta,
			if tasu[buhin.name]
				then `{buhin.name} を足した（長さ {round(buhin.length)}）`
				else `{buhin.name} 長さ {round(maeOf[buhin.name].length)} → {round(buhin.length)}`
		)
	end
	table.insert(
		result.notes,
		`伊賀の本陣の柵に退避の口を切った（{#mae} 部品 → {#ato} 部品。{table.concat(
			kaeta,
			"、"
		)}）`
	)
	table.insert(
		result.notes,
		`{KAZARI} の印を付け直した（版 {versionMae} → {Iga1Kari.VERSION}、子孫 {kazuMae} → {kazuAto}、中身の印 {hashMae} → {hashAto}）。目印とほかの装飾は変えていない`
	)
	result.ok = true
	result.stage = "done"
end

function Iga1Kari.run(env: Env, options: Options): Result
	local where = if not env.isRunning
		then "編集中"
		elseif env.isServer then "テストプレイのサーバー"
		else "テストプレイのクライアント"
	local result: Result = {
		ok = false,
		mode = options.mode,
		stage = "check",
		problems = {},
		notes = {},
		rolledBack = false,
		counts = {},
		decor = 0,
		replaced = 0,
		backup = nil,
		recording = "none",
		target = `PlaceId {env.placeId}、{where}`,
	}
	local problems: Problems = { list = {}, perKind = {} }
	local ok, err = pcall(function()
		checkEnv(env, options, problems)
		local site = findSite(env, problems)
		if options.mode == "encho" then
			if site and #problems.list == 0 then
				runEncho(env, result, problems)
			end
			return
		end
		if options.mode == "mon" then
			-- 構成・範囲・床は見ない（置き直さないので。床は置いた後に景色と蔵が載っていて、置いたときと同じには読めない）
			if not site or #problems.list > 0 then
				return
			end
			local placed = findOwned(site, env, problems)
			if #problems.list == 0 then
				runMon(site, env, options, placed, result, problems)
			end
			return
		end
		local haichi = checkHaichi(env, problems)
		if not site or not haichi or #problems.list > 0 then
			return
		end
		checkInside(site, problems)
		local owned = findOwned(site, env, problems)
		local building = options.mode == "place" or options.mode == "check"
		if building then
			checkWalkable(site, env, problems, result.notes)
		end
		if #problems.list > 0 then
			return
		end
		local before = protectedState(site, env)
		local kai = env.now()
		local built: Built? = nil
		if building then
			result.stage = "build"
			local made = build(site, env, kai, options.failAt)
			for _, problem in verifyBuilt(made, env.haichi, haichi, site) do
				addProblem(problems, "kumitate", problem)
			end
			if #problems.list > 0 then
				return
			end
			built = made
			if options.mode == "check" then
				-- 組んだ物は区画の外（親なし）のまま捨てる
				result.counts = made.counts
				result.decor = made.decor
				result.replaced = #owned
				result.ok = true
				result.stage = "done"
				return
			end
		elseif #owned == 0 then
			table.insert(result.notes, "この道具が置いた物は無かった（何も変えていない）")
			result.ok = true
			result.stage = "done"
			return
		end
		result.stage = "swap"
		if swap(site, env, options, owned, built, before, kai, result) then
			if built then
				result.counts = built.counts
				result.decor = built.decor
			end
			result.ok = true
			result.stage = "done"
		end
	end)
	if not ok then
		-- swap の外（確かめる段と組む段）では、区画とプレースの中身を変えていない
		addProblem(problems, "error", `{result.stage} の段で失敗した（何も変えていない）: {err}`)
	end
	for _, problem in problemList(problems) do
		table.insert(result.problems, problem)
	end
	return result
end

-- 結果を出力に出し、同じ文を返す
function Iga1Kari.report(result: Result, env: Env): string
	local lines = { `[Iga1Kari] 対象: {result.target}（版 {Iga1Kari.VERSION}、MODE {result.mode}）` }
	local counts = {}
	for _, name in OWNED do
		table.insert(counts, `{name} {result.counts[name] or 0}`)
	end
	if result.ok and result.mode == "check" then
		table.insert(
			lines,
			`[Iga1Kari] 確かめた（何も変えていない）。置けば 目印: {table.concat(counts, "、")}。装飾 {result.decor} 個（{KAZARI}）。前に置いた物 {result.replaced} 個は保管へ移る`
		)
	elseif result.ok then
		if result.mode == "place" then
			table.insert(
				lines,
				`[Iga1Kari] 置いた。目印: {table.concat(counts, "、")}。装飾 {result.decor} 個（{KAZARI}）`
			)
		end
		if result.backup then
			table.insert(
				lines,
				`[Iga1Kari] 前に置いた物 {result.replaced} 個を {result.backup} へ移した（消していない。元の場所は Attribute の {MOTO}）`
			)
		elseif result.mode == "place" then
			table.insert(lines, "[Iga1Kari] 前に置いた物は無かった（初めて置いた）")
		end
	elseif result.rolledBack and result.mode == "mon" then
		table.insert(lines, "[Iga1Kari] 柵を切る途中で失敗したので、切る前の形へ戻した")
	elseif result.rolledBack then
		table.insert(lines, "[Iga1Kari] 置き換えの途中で失敗したので、置く前の状態へ戻した")
	else
		table.insert(lines, `[Iga1Kari] 止めた（何も変えていない。止めた段: {result.stage}）`)
	end
	for _, problem in result.problems do
		table.insert(lines, `[Iga1Kari]   - {problem}`)
	end
	for _, note in result.notes do
		table.insert(lines, `[Iga1Kari] {note}`)
	end
	if result.recording == "commit" then
		table.insert(
			lines,
			if result.mode == "mon"
				then "[Iga1Kari] 取り消し: 編集 > 元に戻す（Iga1Kari）で切る前に戻る"
				else "[Iga1Kari] 取り消し: 編集 > 元に戻す（Iga1Kari）で置く前に戻る"
		)
	end
	local text = table.concat(lines, "\n")
	if result.ok then
		env.print(text)
	else
		env.warn(text)
	end
	return text
end

-- Studio のコマンドバーで流すときの、プレースとサービスの読み方
function Iga1Kari.studioEnv(): Env
	local CollectionService = game:GetService("CollectionService")
	local ChangeHistoryService = game:GetService("ChangeHistoryService")
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local RunService = game:GetService("RunService")
	local ServerStorage = game:GetService("ServerStorage")

	local haichi: any? = nil
	local haichiError: string? = nil
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local module = shared and shared:FindFirstChild("Haichi")
	if module and module:IsA("ModuleScript") then
		local loaded, value = pcall(require, module)
		if loaded then
			haichi = value
		else
			haichiError = `読み込みで失敗した: {value}`
		end
	else
		haichiError = "モジュールが無い"
	end

	-- 目印・キャラクター・敵の体（Humanoid のあるモデル）は、床にも通れない物にも数えない
	local function isBody(instance: Instance): boolean
		local model = instance:FindFirstAncestorWhichIsA("Model")
		while model do
			if model:FindFirstChildWhichIsA("Humanoid") then
				return true
			end
			model = model:FindFirstAncestorWhichIsA("Model")
		end
		return false
	end
	local excluded: { Instance }? = nil
	local function excludedList(): { Instance }
		if not excluded then
			local list = CollectionService:GetTagged(MEJIRUSHI_TAG)
			local enemies = workspace:FindFirstChild("Enemies")
			if enemies then
				table.insert(list, enemies)
			end
			for _, player in Players:GetPlayers() do
				if player.Character then
					table.insert(list, player.Character)
				end
			end
			excluded = list
		end
		return excluded :: { Instance }
	end
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.RespectCanCollide = true
	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.RespectCanCollide = true

	local recording = nil
	if RunService:IsEdit() and not RunService:IsRunning() then
		recording = {
			begin = function(): string?
				local began, id = pcall(function()
					return ChangeHistoryService:TryBeginRecording("Iga1Kari", "伊賀1の仮版を置く（#179）")
				end)
				return if began then id else nil
			end,
			finish = function(id: string, commit: boolean)
				pcall(function()
					ChangeHistoryService:FinishRecording(
						id,
						if commit then Enum.FinishRecordingOperation.Commit else Enum.FinishRecordingOperation.Cancel
					)
				end)
			end,
		}
	end

	return {
		placeId = game.PlaceId,
		isStudio = RunService:IsStudio(),
		isEdit = RunService:IsEdit(),
		isRunning = RunService:IsRunning(),
		isServer = RunService:IsServer(),
		workspace = workspace,
		serverStorage = ServerStorage,
		haichi = haichi,
		haichiError = haichiError,
		raycastDown = function(x: number, z: number, fromY: number): (number?, Instance?)
			rayParams.FilterDescendantsInstances = excludedList()
			local origin = Vector3.new(x, fromY, z)
			for _ = 1, 8 do
				local hit = workspace:Raycast(origin, Vector3.new(0, -1500, 0), rayParams)
				if not hit then
					return nil, nil
				end
				if not isBody(hit.Instance) then
					return hit.Position.Y, hit.Instance
				end
				-- 体に当たったら、その少し下から探し直す
				origin = hit.Position - Vector3.new(0, 0.05, 0)
			end
			return nil, nil
		end,
		obstacles = function(cframe: CFrame, size: Vector3): { Instance }
			overlapParams.FilterDescendantsInstances = excludedList()
			local found = {}
			for _, piece in workspace:GetPartBoundsInBox(cframe, size, overlapParams) do
				if not isBody(piece) then
					table.insert(found, piece)
				end
			end
			return found
		end,
		terrainCells = function(): number
			return workspace.Terrain:CountCells()
		end,
		recording = recording,
		now = function(): string
			local t = os.date("*t") :: any
			return string.format("%04d%02d%02d-%02d%02d%02d", t.year, t.month, t.day, t.hour, t.min, t.sec)
		end,
		print = print,
		warn = warn,
	}
end

if game == nil then
	-- Lune の検査から読んだとき
	return Iga1Kari
end

local studioEnv = Iga1Kari.studioEnv()
local result = Iga1Kari.run(studioEnv, { mode = MODE, tameshi = TAMESHI, failAt = SHIKEN_SHIPPAI })
return Iga1Kari.report(result, studioEnv)
