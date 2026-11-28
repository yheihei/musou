--!strict
-- 体の重なりをよけるための、近くの体の一覧（#196）。体は互いにぶつからないので（CollisionGroups.luau。積み重なりと、囲まれて
-- 動けなくなるのを避けるため）、重ならないかどうかは歩く先の計算で決める（shared の EnemySpacing.luau）。下忍・上忍と首領・
-- 付いてくる人物・プレイヤーは別々のサービスが持つので、サービスどうしを require でつながずに、ここへ種類ごとの一覧を登録する。
--
-- - 下忍の個体は、下忍どうしに加えて、上忍と首領・付いてくる人物・プレイヤーの体をよける（EnemyService）
-- - 狙う相手のいない下忍（戻る位置へ歩く・立っている）は、上忍と首領・付いてくる人物の体の周りの穴（shoAna）を戻る位置に
--   せず、横を回る（重なった分だけずらすだけでは、同じ列を歩く将の体を通り抜けた。PM判断 2026-11-28 20:20）
-- - 上忍と首領は、ほかの上忍と首領・付いてくる人物・プレイヤーの体をよける。下忍はよけない（群れの中で将が押し流されない。
--   下忍の側がよける）
-- - 付いてくる人物は、上忍と首領・ほかの付いてくる人物・プレイヤーの体をよける（TsuijuService）
-- - プレイヤーは動かさない（操作を奪わない）。敵の体へ歩いて入るのは、クライアントの PushController が今までどおり手前で止める
-- - よけるのは歩く先だけ。攻撃の当たり（HitShape）・押し戻し・吹き飛びは変えない
-- - 一覧は Kioku 秒ごとに作り直す（判断の刻みより短い）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local EnemySpacing = require(ReplicatedStorage.Shared.EnemySpacing)
local DebugCommand = require(script.Parent.DebugCommand)

export type Shurui = "Jonin" | "Goei" | "Player"

-- 体。key は体のモデル（プレイヤーはキャラクター）
export type Karada = { key: Instance, x: number, z: number, radius: number }

local Kasanari = {}

-- よけるか（窓口の SetKasanari で切り替える。false の間は、今までどおり下忍どうしの囲みの立ち位置だけ）
local yuko = true
local providers: { [Shurui]: () -> { Karada } } = {}
local kioku: { [Shurui]: { at: number, list: { Karada } } } = {}

-- 出撃していて生きているプレイヤーの体（戦場のキャラクターだけ。ロビーの体は戦場の体から遠いので、近くの体には入らない）
providers.Player = function(): { Karada }
	local list = {}
	local radius = Config.Kasanari.PlayerHankei
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if character and root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
			local p = root.Position
			table.insert(list, { key = character, x = p.X, z = p.Z, radius = radius })
		end
	end
	return list
end

-- 種類 shurui の体の一覧を返す関数を登録する（nil で外す）
function Kasanari.register(shurui: Shurui, provider: (() -> { Karada })?)
	if shurui == "Player" then
		return
	end
	providers[shurui] = provider :: any
	kioku[shurui] = nil
end

local function listOf(shurui: Shurui, now: number): { Karada }
	local mae = kioku[shurui]
	if mae and now - mae.at < Config.Kasanari.Kioku then
		return mae.list
	end
	local provider = providers[shurui]
	local list = if provider then provider() else {}
	kioku[shurui] = { at = now, list = list }
	return list
end

-- 位置 (x, z)・半径 radius の体に重なりうる距離にいる、種類 shuruiList の体を into へ足して返す。except と except2 の体
-- （自分と、狙う相手）は入れない。yoyu は相手の半径へ足す余分な間（スタッド。体の縁どうしをこの分だけ離す）
function Kasanari.tasu(
	into: { EnemySpacing.Neighbor },
	shuruiList: { Shurui },
	x: number,
	z: number,
	radius: number,
	except: Instance?,
	except2: Instance?,
	yoyu: number?
): { EnemySpacing.Neighbor }
	if not yuko then
		return into
	end
	local now = os.clock()
	local ma = yoyu or 0
	for _, shurui in shuruiList do
		for _, karada in listOf(shurui, now) do
			if karada.key ~= except and karada.key ~= except2 then
				local reach = radius + karada.radius + ma
				if math.abs(karada.x - x) < reach and math.abs(karada.z - z) < reach then
					table.insert(into, { x = karada.x, z = karada.z, radius = karada.radius + ma })
				end
			end
		end
	end
	return into
end

-- 位置 (x, z)・半径 radius の体を置くと、種類 shuruiList の体のどれかに重なるか（出す位置を選ぶのに使う）
function Kasanari.kasanaru(shuruiList: { Shurui }, x: number, z: number, radius: number, except: Instance?): boolean
	if not yuko then
		return false
	end
	local now = os.clock()
	for _, shurui in shuruiList do
		for _, karada in listOf(shurui, now) do
			if karada.key ~= except then
				local dx, dz = karada.x - x, karada.z - z
				local reach = radius + karada.radius
				if dx * dx + dz * dz < reach * reach then
					return true
				end
			end
		end
	end
	return false
end

-- 将（上忍と首領・付いてくる人物）がよける体の種類
local SHO_SHURUI: { Shurui } = { "Jonin", "Goei", "Player" }

-- 将の体 model（今の位置 here、半径 radius）が、狙う相手の中心 center へ近づいて止まる位置（中心から standOff 手前）を、
-- 近くの将・人物・プレイヤーの体と重ならないようにずらした点。重なっていなければ nil（今までの止まる位置のまま）。
-- aite は狙う相手の体（よける相手に入れない）
function Kasanari.shoSemeSaki(
	model: Instance,
	aite: Instance?,
	here: EnemySpacing.Point,
	radius: number,
	center: EnemySpacing.Point,
	standOff: number
): EnemySpacing.Point?
	local neighbors = Kasanari.tasu({}, SHO_SHURUI, here.x, here.z, radius, model, aite, Config.Kasanari.ShoYoyu)
	if #neighbors == 0 then
		return nil
	end
	local goal = EnemySpacing.goal(here, radius, center, standOff, neighbors, EnemySpacing.spinOfId(model.Name))
	return goal.point
end

-- 将の体 model が、戻る位置 home（半径 homeRadius の中なら着いている）へ戻るときの歩く先と、歩くか（EnemySpacing.modoriSaki）。
-- michi は道を回り込む次の点。重なっていなければ、今までどおり michi へ歩き、着いていれば歩かない
function Kasanari.shoModoriSaki(
	model: Instance,
	here: EnemySpacing.Point,
	radius: number,
	home: EnemySpacing.Point,
	homeRadius: number,
	michi: EnemySpacing.Point?
): (EnemySpacing.Point, boolean)
	local p = Config.Kasanari
	local neighbors = Kasanari.tasu({}, SHO_SHURUI, here.x, here.z, radius, model, nil, p.ShoYoyu)
	return EnemySpacing.modoriSaki(
		here,
		radius,
		home,
		homeRadius,
		neighbors,
		EnemySpacing.spinOfId(model.Name),
		p.MinZure,
		p.MaxZure,
		michi,
		p.Mae
	)
end

-- 下忍がよける穴を持つ体の種類（上忍と首領・付いてくる人物。プレイヤーの体には穴をあけない）
local ANA_SHURUI: { Shurui } = { "Jonin", "Goei" }
local anaNashi: { EnemySpacing.Neighbor } = {}
local anaKioku: { at: number, radius: number, list: { EnemySpacing.Neighbor } }? = nil

-- 半径 radius の下忍（狙う相手がいなくて、戻る位置へ歩く・立っている）がよける、将の体の周りの穴の一覧（#196。
-- EnemySpacing.anaSoto・anaYoke へ渡す。穴の半径は 将の体の半径 + radius + Config の Kasanari 節の ShoAna）。
-- 切っている間と ShoAna が 0 以下なら、いつも空（前と同じ動き）。一覧は Kioku 秒ごとに作り直す（返した表は書き換えない）
function Kasanari.shoAna(radius: number): { EnemySpacing.Neighbor }
	local hirosa = Config.Kasanari.ShoAna
	if not yuko or hirosa <= 0 then
		return anaNashi
	end
	local now = os.clock()
	local mae = anaKioku
	if mae and mae.radius == radius and now - mae.at < Config.Kasanari.Kioku then
		return mae.list
	end
	local list: { EnemySpacing.Neighbor } = {}
	for _, shurui in ANA_SHURUI do
		for _, karada in listOf(shurui, now) do
			table.insert(list, { x = karada.x, z = karada.z, radius = karada.radius + radius + hirosa })
		end
	end
	anaKioku = { at = now, radius = radius, list = list }
	return list
end

-- 種類 shurui の体の一覧を作り直させる（同じ刻みの中で体を出した直後に、次の体の出す位置を確かめる前に呼ぶ）
function Kasanari.wasureru(shurui: Shurui)
	kioku[shurui] = nil
end

-- 将の体（名前 id、半径 radius）を (x, z) に出すときの、ほかの将・付いてくる人物・プレイヤーの体に重ならない位置
-- （EnemySpacing.akiOf。同じ位置にいる 2 人のデータから、体を同じ点に出さない）。空いていれば (x, z) のまま
function Kasanari.shoDasuIchi(x: number, z: number, radius: number, id: string): (number, number)
	local aki = EnemySpacing.akiOf(
		{ x = x, z = z },
		radius,
		Config.Kasanari.ShoYoyu,
		EnemySpacing.spinOfId(id),
		function(px: number, pz: number): boolean
			return Kasanari.kasanaru(SHO_SHURUI, px, pz, radius)
		end
	)
	return aki.x, aki.z
end

-- よけているか（下忍の戻る位置への歩きは、切っている間は今までどおりまっすぐ戻る。EnemyService が見る）
function Kasanari.isYuko(): boolean
	return yuko
end

function Kasanari.start()
	DebugCommand.register(
		"SetKasanari",
		"<on|off>",
		"体の重なりをよける計算（#196）を切り替える。off の間は、上忍と首領・付いてくる人物・プレイヤーの体をよけず、"
			.. "下忍の戻る位置への歩きも今までどおりまっすぐ戻り、将の体の周りの穴（ShoAna）と、同じ位置の部隊を率いる将の"
			.. "体の戻る位置のずらし（DoshinZure）も使わない（前後を同じ場面で比べる。既定は on。出撃をまたいで残る）",
		function(value)
			if value ~= "on" and value ~= "off" then
				error("on か off で指定する", 0)
			end
			yuko = value == "on"
			return `体の重なりをよける計算: {value}`
		end
	)
end

return Kasanari
