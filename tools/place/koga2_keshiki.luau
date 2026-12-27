--!strict
-- 甲賀2「岩爺の追撃」（Koga2）の地形（Terrain）と林・川の水面・見えない壁・遠景を、プレースに置く道具（#659・#670）。中身は伊賀4 の
-- 道具と共通の部品 src/shared/KeshikiDogu.luau（置く物の説明もそこ）で、甲賀2 の違い（範囲・高さの図・材質・木の種類の
-- 決め方・川・印の名前）は src/shared/Koga2Chikei.luau、遠景は Koga2Enkei.luau から読む。竹束は無い（数は 0）。関門（#677）の壁と扉はサーバーが出撃の時に置く。橋は区画の道具（koga2_kukaku.luau）が置く。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune から読むと、道具の関数の表を返す。
--
-- 使い方（編集中のプレース。Team Create では置いた物がそのままクラウドの保存に乗る）
-- - 先に区画（koga2_kukaku.luau の place）が置いてあること。src/shared の KeshikiDogu・YamaChikei・Chikei・Hayashi・
--   Koga2Chikei・Koga2Enkei・Haichi・Mejirushi が Rojo で同期された後に流す（Shared の写しから読む）
-- - MODE "check": 何も変えない。描く範囲と消す範囲・塊とマスの数・木と部品の数・ほかの区画・ロビー・ほかの区画の地形との
--   離れ・歩く面の見張り（拠点の台のずれ・道の傾き）・見え方（低い画質の描く距離 450 の内と、読み込みの
--   距離 1000 の内）を返す
-- - MODE "place": 確かめが通ったときだけ置く。Keshiki はすぐ置き換え（前の物は ServerStorage.Koga2KeshikiHokan.<時刻> へ
--   移す。消さない）、地形は少しずつ描く。Terrain の Attribute の Koga2KeshikiJotai が "done" になれば済み（途中は
--   "clear i/N"・"chikei i/N"、失敗は "fail: ..."）
-- - MODE "chikei": 地形だけを描き直す。"buhin": Keshiki だけを置き直す
-- - MODE "enkei": 遠景（区画の外の山並みの身代わりと下地。Koga2Enkei.luau）だけを置く。区画の Enkei が今の版なら何も
--   しない。違う版なら前の物を ServerStorage.Koga2KeshikiHokan.<時刻> へ移す（消さない）。place も同じく遠景を置く
-- - MODE "remove": Keshiki を控えへ移し、この道具の描いた範囲の地形を消して印を外す（区画は平らな床へ戻る）
-- - DAN: 歩く面の段の高さへ掛ける倍率（nil は Koga2Chikei.DAN_BAIRITSU = 1）。0 にすると、拠点と道は全部岸の
--   高さになり、山だけが立ち上がる（坂の上で体や見た目が乱れた時の戻り道。DAN を変えたら place で地形と Keshiki の
--   両方を置き直し、区画の道具も同じ DAN で流し直す）
-- - 消す範囲: 今の範囲と、前に描いた範囲（Terrain の印）を包む箱を、塊の倍数へ広げた範囲（下の kesuHirogeru）。前の版
--   （2026-12-26.1）は南の端が今の範囲より 8 広いので、広げないと、その帯が消え残る
-- - 控え: 控えへ移すのは Keshiki と Enkei だけ。地形は Terrain なので控えへ移せない（place と chikei は前の地形を消して
--   描き直す）。前の地形へ戻すには、その版の src/shared と道具を流し直す（塗った印の版を見る）
-- - ほかの区画とロビーの物・ほかの区画の地形（印の範囲）には触れない。返す文字と Attribute の値は ASCII だけ

-- 流す人が変える値
local MODE: "check" | "place" | "remove" | "chikei" | "buhin" | "enkei" = "check"
local DAN: number? = nil

local SETTEI = { stage = "Koga2", version = "2026-12-27.4" }

-- Lune から読むときは game が無いので、Roblox の型と Instance を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local API = {
	Instance = if roblox then roblox.Instance else Instance,
	Vector3 = if roblox then roblox.Vector3 else Vector3,
	CFrame = if roblox then roblox.CFrame else CFrame,
	Color3 = if roblox then roblox.Color3 else Color3,
	Enum = if roblox then roblox.Enum else Enum,
	Region3 = if roblox then roblox.Region3 else Region3,
}

-- 消す範囲を、塊（Chikei.CHUNK）の倍数へ広げる。消すのは塊ごとなので、包んだ箱の幅が倍数でないと、端の塊に満たない帯が残る。
-- 南は甲賀1 の地形が近いので動かさず、北へ広げる（東西の幅は、どの版も倍数）
local function kesuHirogeru(dogu: any): any
	local moto = dogu.kesuDefOf
	function dogu.kesuDefOf(env: any, def: any, haniList: any): any
		local kesu = moto(env, def, haniList)
		local hani, chunk = kesu.hani, env.chikei.CHUNK
		hani.minZ = hani.maxZ - math.ceil((hani.maxZ - hani.minZ) / chunk) * chunk
		return kesu
	end
	return dogu
end

if game == nil then
	return kesuHirogeru((require :: any)("../../src/shared/KeshikiDogu").new(API, SETTEI))
end

-- Shared は写しを読む（親なしの写し。プレースには入れない）。編集中のプレースの require は、前に読んだモジュールの古い中身を
-- 覚えていることがある
local moto = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
local shared = if moto then moto:Clone() else nil
local kyotsu = if shared then shared:FindFirstChild("KeshikiDogu") else nil
if not kyotsu then
	return "STOP: Shared.KeshikiDogu is not readable (sync src with Rojo first)"
end
local dogu = kesuHirogeru((require :: any)(kyotsu).new(API, SETTEI))

-- メッシュの部品と素材を読む（流した中身から呼ぶ。読めなければ nil で、四角の部品で代える）
local function meshYomu(mesh: string): any?
	local AssetService = game:GetService("AssetService") :: any
	local ok, part = pcall(function()
		return AssetService:CreateMeshPartAsync((Content :: any).fromUri(mesh))
	end)
	if not ok then
		ok, part = pcall(function()
			return AssetService:CreateMeshPartAsync(mesh)
		end)
	end
	return if ok then part else nil
end
local function assetYomu(assetId: number): any?
	local ok, loaded = pcall(function()
		return game:GetService("InsertService"):LoadAsset(assetId)
	end)
	return if ok then loaded else nil
end

return dogu.run(dogu.studioEnv(game, shared, meshYomu, assetYomu), MODE, DAN)
