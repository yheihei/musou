--!strict
-- 伊賀4「雑賀の山の決戦」（Iga4）の区画（床・外周の壁・範囲の目印・建物と門の見た目）を、Workspace.Stages.Iga4 に置く道具
-- （#399 の PM判断 2026-12-08 03:10）。中身は甲賀1 の道具と共通の部品 src/shared/KukakuDogu.luau（#592 で分けた。置く物と
-- 置かない物の説明もそこ）で、建物の部品の並びは src/shared/Iga4Jin.luau（#423）、地面の高さは Iga4Chikei.luau から読む。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune から読むと、道具の関数の表を返す。
--
-- 使い方
-- - 編集中のプレース（Edit）で流す: Studio の execute_luau（Edit）かコマンドバーに、下の MODE を書き換えた中身をそのまま流す。
--   返り値（ASCII の数行）に、確かめた値・置いた物・控えの名前が出る
-- - MODE "check": 何も変えない。プレース ID、編集中か（テストプレイ中は TAMESHI のときだけ）、Workspace.Stages、配置の構成、
--   拠点・門の座標が地図（docs/map/iga-4.md）と合うか、区画の内に収まるか、ほかの区画・ロビーから離れているか、前に
--   置いた物の印、建物の部品の数（上限・明かり・炎）、地形の塗った印の版が建物の読んだ高さの版と同じかを確かめ、区画を
--   親なしで組んで部品の数（合計・拠点ごと・門ごと）と版を返す
-- - DAN: 歩く面の段の高さへ掛ける倍率（地形の道具の DAN と同じ値にする。nil は Iga4Chikei.DAN_BAIRITSU = 1）。地形の
--   塗った印の版と違えば置かずに止める（建物が浮くか埋まる）。地形がまだ無い（印が無い）ときは WARN を出して置く（地形の
--   道具は、区画が置いてあることを先に確かめるため）
-- - MODE "place": 確かめが通ったときだけ置く。前に置いた区画は ServerStorage.Iga4KukakuHokan.<時刻> へ移す（消さない）。
--   途中で失敗したら元へ戻す
-- - MODE "remove": 区画を ServerStorage.Iga4KukakuHokan.<時刻> へ移すだけにする（消さない）
-- - 保存せずに試すとき: TAMESHI を true にし、テストプレイのサーバーで、出撃の前（ロビーにいる間）に流す（止めれば戻る）。
--   テストプレイのサーバーには、サーバーが作った灰箱の区画（印は KariKukaku）と、HaichiService が中に作った目印がある。
--   TAMESHI の place は、その灰箱を控えへ移してこの道具の区画に置き換え、目印（範囲のほか）を新しい区画へ引き継ぐ。
--   引き継いだ後に、窓口の PlaceShikenMejirushi Iga4 で作り直してもよい。TAMESHI の remove は、控えの灰箱を戻す
-- - 編集中のプレースで TAMESHI なしに place すると、Team Create のプレースではそのままクラウドの保存に乗る（置いてよいと
--   決まってから流す）。印の無い Iga4（手で作った区画）は上書きしない
-- - src/shared の KukakuDogu・Haichi・Config・Mejirushi・Iga4Jin・Iga4Chikei・Iga2ShinShiroKumitate と、それらが
--   読むモジュールが Rojo で同期された後に流す（Shared の写しから読む）
-- - 返す文字と Attribute の値は ASCII だけ（execute_luau の返り値に日本語を入れると時間切れになることがある）

-- 流す人が変える値
local MODE: "place" | "check" | "remove" = "check"
-- テストプレイのサーバーで保存せずに試すときだけ true にする（編集中に true のままだと止まる）
local TAMESHI = false
-- 歩く面の段の高さへ掛ける倍率（地形の道具 iga4_keshiki.luau の DAN と同じ値。nil は既定の 1）
local DAN: number? = nil

-- 地図（docs/map/iga-4.md の「縮尺と区画」「拠点（19）」「門（7）」の表）の写し。区画の中心はワールド、拠点・門は区画の
-- 中心からのスタッド（x は東、z は南が +）。配置の構成（Haichi.luau の Iga4 の shikenMejirushi）と違えば、置かずに止める。
-- 動かしたら、地図・構成・この写しを一緒に直す
local ZU = {
	chushin = { x = 0, z = -11500 },
	sizeX = 1000,
	sizeZ = 1200,
	kyoten = {
		-- 連合の側
		RengoJin = { x = -110, z = 500, sizeX = 100, sizeZ = 100 },
		Saidan = { x = 130, z = 520, sizeX = 80, sizeZ = 80 },
		-- 平野
		SekiJin = { x = 0, z = 330, sizeX = 90, sizeZ = 90 },
		MonomiNishi = { x = -180, z = 190, sizeX = 90, sizeZ = 90 },
		NakaHayashi = { x = 0, z = 80, sizeX = 90, sizeZ = 90 },
		HigashiSawa = { x = 180, z = 190, sizeX = 90, sizeZ = 90 },
		SakuNishi = { x = -180, z = -100, sizeX = 90, sizeZ = 90 },
		SakuNaka = { x = 0, z = -100, sizeX = 90, sizeZ = 90 },
		SakuHigashi = { x = 180, z = -100, sizeX = 90, sizeZ = 90 },
		-- 西の尾根
		OneGuchi = { x = -400, z = 260, sizeX = 90, sizeZ = 90 },
		OneTeppo = { x = -400, z = 130, sizeX = 80, sizeZ = 80 },
		KuraNishi = { x = -400, z = 10, sizeX = 80, sizeZ = 80 },
		OneToride = { x = -400, z = -130, sizeX = 90, sizeZ = 90 },
		-- 東の山
		HigashiFumoto = { x = 400, z = 150, sizeX = 90, sizeZ = 90 },
		KuraHigashi = { x = 400, z = 20, sizeX = 80, sizeZ = 80 },
		KohakuJin = { x = 400, z = -140, sizeX = 90, sizeZ = 90 },
		-- 北の本山
		Yagura = { x = 0, z = -300, sizeX = 90, sizeZ = 90 },
		Emakigura = { x = 220, z = -500, sizeX = 80, sizeZ = 80 },
		SaikaHonjin = { x = 0, z = -500, sizeX = 100, sizeZ = 100 },
	} :: { [string]: { x: number, z: number, sizeX: number, sizeZ: number } },
	mon = {
		-- 柵の線（z -40）: 両翼の山の門 2 つと、平野の柵 3 つ
		OneMon = { x = -400, z = -40, haba = 40 },
		SakuMonNishi = { x = -180, z = -40, haba = 40 },
		SakuMonNaka = { x = 0, z = -40, haba = 40 },
		SakuMonHigashi = { x = 180, z = -40, haba = 40 },
		HigashiMon = { x = 400, z = -40, haba = 40 },
		-- 山の木戸 2 つ
		HonzanKido = { x = 0, z = -220, haba = 40 },
		HonjinKido = { x = 0, z = -410, haba = 40 },
	} :: { [string]: { x: number, z: number, haba: number } },
}

local SETTEI = { stage = "Iga4", version = "2026-12-11.3", chizu = "docs/map/iga-4.md", zu = ZU }

-- Lune から読むときは game が無いので、Roblox の型と Instance を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local API = {
	Instance = if roblox then roblox.Instance else Instance,
	Vector3 = if roblox then roblox.Vector3 else Vector3,
	Vector2 = if roblox then roblox.Vector2 else Vector2,
	CFrame = if roblox then roblox.CFrame else CFrame,
	Color3 = if roblox then roblox.Color3 else Color3,
	Enum = if roblox then roblox.Enum else Enum,
	NumberRange = if roblox then roblox.NumberRange else NumberRange,
	NumberSequence = if roblox then roblox.NumberSequence else NumberSequence,
	NumberSequenceKeypoint = if roblox then roblox.NumberSequenceKeypoint else NumberSequenceKeypoint,
	ColorSequence = if roblox then roblox.ColorSequence else ColorSequence,
	ColorSequenceKeypoint = if roblox then roblox.ColorSequenceKeypoint else ColorSequenceKeypoint,
}

if game == nil then
	return (require :: any)("../../src/shared/KukakuDogu").new(API, SETTEI)
end

-- Shared は写しを読む（親なしの写し。プレースには入れない）。編集中のプレースの require は、前に読んだモジュールの古い中身を
-- 覚えていることがある（2026-11-21 の伊賀2 の道具）
local moto = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
local shared = if moto then moto:Clone() else nil
local kyotsu = if shared then shared:FindFirstChild("KukakuDogu") else nil
if not kyotsu then
	return "STOP: Shared.KukakuDogu is not readable (sync src with Rojo first)"
end
local dogu = (require :: any)(kyotsu).new(API, SETTEI)
return dogu.run(dogu.studioEnv(game, shared), MODE, TAMESHI, DAN)
