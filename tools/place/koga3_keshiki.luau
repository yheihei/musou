--!strict
-- 甲賀3「望まぬ進軍」（Koga3）の地形（Terrain）と林・小川の水面・見えない壁・遠景を、プレースに置く道具（#695）。中身は伊賀4 の
-- 道具と共通の部品 src/shared/KeshikiDogu.luau（置く物の説明もそこ）で、甲賀3 の違い（範囲・高さの図・材質・木の種類の決め方・
-- 小川・見えない壁・印の名前）は src/shared/Koga3Chikei.luau、遠景は Koga3Enkei.luau から読む。竹束は無い（数は 0）。門の壁と扉は
-- サーバーが出撃の時に置く。城の建物と、地下道の木枠・行灯は区画の道具（koga3_kukaku.luau）が置く。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune から読むと、道具の関数の表を返す。
--
-- 使い方（編集中のプレース。Team Create では置いた物がそのままクラウドの保存に乗る）
-- - 先に区画（koga3_kukaku.luau の place）が置いてあること。src/shared の KeshikiDogu・YamaChikei・Chikei・Hayashi・
--   Koga3Chikei・Koga3Enkei・Haichi・Mejirushi が Rojo で同期された後に流す（Shared の写しから読む）
-- - MODE "check": 何も変えない。描く範囲と消す範囲・塊とマスの数・木と部品の数・ほかの区画・ロビー・ほかの区画の地形との
--   離れ・歩く面の見張り（拠点の台のずれ・道の傾き）・見え方（低い画質の描く距離 450 の内と、読み込みの
--   距離 1000 の内）を返す
-- - MODE "place": 確かめが通ったときだけ置く。Keshiki はすぐ置き換え（前の物は ServerStorage.Koga3KeshikiHokan.<時刻> へ
--   移す。消さない）、地形は少しずつ描く。Terrain の Attribute の Koga3KeshikiJotai が "done" になれば済み（途中は
--   "clear i/N"・"chikei i/N"、失敗は "fail: ..."）
-- - MODE "chikei": 地形だけを描き直す。"buhin": Keshiki だけを置き直す
-- - MODE "enkei": 遠景（区画の外の山並みの身代わりと下地。Koga3Enkei.luau）だけを置く。区画の Enkei が今の版なら何も
--   しない。違う版なら前の物を ServerStorage.Koga3KeshikiHokan.<時刻> へ移す（消さない）。place も同じく遠景を置く
-- - MODE "remove": Keshiki を控えへ移し、この道具の描いた範囲の地形を消して印を外す。
--   区画は平らな床へ戻るが、地下道の箱の所（x -204〜-32・z 384〜540）は床が無く、落ちる。place か chikei で描き直すまで、
--   甲賀3 に出撃しない。区画の道具を流し直しても埋まらない
-- - DAN: 歩く面の段の高さへ掛ける倍率（nil は Koga3Chikei.DAN_BAIRITSU = 1）。甲賀3 は歩く面が全部同じ高さなので、変える
--   用は無い
-- - 保存せずに試すとき: TAMESHI を true にし、テストプレイのサーバーで、区画の道具の TAMESHI の place の後に流す（止めれば戻る）
-- - 南の端（ワールド z -20264）は、甲賀2 の地形の北の端（z -18980）から 1284 離れる
-- - 控え: 控えへ移すのは Keshiki と Enkei だけ。地形は Terrain なので控えへ移せない（place と chikei は前の地形を消して
--   描き直す）。前の地形へ戻すには、その版の src/shared と道具を流し直す（塗った印の版を見る）
-- - ほかの区画とロビーの物・ほかの区画の地形（印の範囲）には触れない。返す文字と Attribute の値は ASCII だけ

-- 流す人が変える値
local MODE: "check" | "place" | "remove" | "chikei" | "buhin" | "enkei" = "check"
local DAN: number? = nil
-- テストプレイのサーバーで保存せずに試すときだけ true にする（編集中に true のままだと止まる）
local TAMESHI = false

local SETTEI = { stage = "Koga3", version = "2027-01-02.1" }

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

if game == nil then
	return (require :: any)("../../src/shared/KeshikiDogu").new(API, SETTEI)
end

-- Shared は写しを読む（親なしの写し。プレースには入れない）。編集中のプレースの require は、前に読んだモジュールの古い中身を
-- 覚えていることがある
local moto = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
local shared = if moto then moto:Clone() else nil
local kyotsu = if shared then shared:FindFirstChild("KeshikiDogu") else nil
if not kyotsu then
	return "STOP: Shared.KeshikiDogu is not readable (sync src with Rojo first)"
end
local dogu = (require :: any)(kyotsu).new(API, SETTEI)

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

local env = dogu.studioEnv(game, shared, meshYomu, assetYomu)
if TAMESHI then
	local RunService = game:GetService("RunService")
	if not (RunService:IsRunning() and RunService:IsServer()) then
		return "STOP: TAMESHI must run on the playtest server (placing in Edit is saved)"
	end
	-- テストプレイのサーバーで描いた地形と置いた物は、止めれば消える
	env.isRunning = false
end
return dogu.run(env, MODE, DAN)
