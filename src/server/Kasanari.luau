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
-- - 同じ相手を狙う敵軍の上忍と首領が 2 人以上いるときは、相手の周りの角度をずらして止まる位置を分ける（shoSemeSaki。
--   PM判断 2026-11-29 17:15。重なった分だけずらすだけでは、相手から見て同じ線の上に並んだ 2 人が同じ点に止まった）。
--   同じ敵軍の将の個体へ向かう味方軍の上忍と首領どうしも、同じ決まりで囲む（#361。下忍の体を狙う間は今までどおり分けない）
--   重なった分のずらしも一緒に掛ける（PM判断 2026-11-29 20:11。歩いて寄る途中と、型と踏み込みで寄ったときの安全網）
-- - よけるのは歩く先だけ。攻撃の当たり（HitShape）・押し戻し・吹き飛びは変えない
-- - 一覧は Kioku 秒ごとに作り直す（判断の刻みより短い）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local EnemySpacing = require(ReplicatedStorage.Shared.EnemySpacing)
local DebugCommand = require(script.Parent.DebugCommand)

export type Shurui = "Jonin" | "Goei" | "Player"

-- 体。key は体のモデル（プレイヤーはキャラクター）。aite は、その体が狙っている相手の体（同じ相手を狙う将の止まる位置を
-- 分けるのに使う。敵軍の上忍と首領と、敵軍の将の個体を狙っている間の味方軍の上忍と首領だけが入れる。shoSemeSaki。#361）
export type Karada = { key: Instance, x: number, z: number, radius: number, aite: Instance? }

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
-- （自分と、狙う相手）は入れない。yoyu は相手の半径へ足す余分な間（スタッド。体の縁どうしをこの分だけ離す）。
-- nozokuAite を渡すと、その相手を狙っている体（Karada の aite）も入れない
function Kasanari.tasu(
	into: { EnemySpacing.Neighbor },
	shuruiList: { Shurui },
	x: number,
	z: number,
	radius: number,
	except: Instance?,
	except2: Instance?,
	yoyu: number?,
	nozokuAite: Instance?
): { EnemySpacing.Neighbor }
	if not yuko then
		return into
	end
	local now = os.clock()
	local ma = yoyu or 0
	for _, shurui in shuruiList do
		for _, karada in listOf(shurui, now) do
			if karada.key ~= except and karada.key ~= except2 and (nozokuAite == nil or karada.aite ~= nozokuAite) then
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

-- 同じ相手を狙う将の止まる向きの記録（体のモデル → 最後の判断。前の判断でずらした側を次の判断へ渡すのと、窓口の
-- DumpJoninKotai の semeNarabi に使う）。1 人だけで狙っている間は持たない
type SemeKiroku = {
	aite: Instance,
	ninzu: number,
	aida: number,
	kasane: boolean,
	gawa: number,
	moto: number,
	kaku: number,
	x: number,
	z: number,
	at: number,
}
local semeKiroku: { [Instance]: SemeKiroku } = setmetatable({}, { __mode = "k" }) :: any

-- 体 key が前の判断で、相手 aite の周りでずらした側（ずらしていないか、相手が替わっていれば nil）
local function semeMaeOf(key: Instance, aite: Instance): number?
	local mae = semeKiroku[key]
	return if mae and mae.aite == aite and mae.gawa ~= 0 then mae.gawa else nil
end

-- 相手 aite（中心 center）を狙う将の一覧（自分 model は今の位置 here で先頭に入れる）と、その中のいちばん大きい体の半径
-- （自分の半径は radius。どの将から数えても同じ値になるように、全員の中の最大を取る）。ほかに同じ相手を狙う将がいなければ nil
local function semeteOf(
	model: Instance,
	aite: Instance,
	here: EnemySpacing.Point,
	radius: number,
	center: EnemySpacing.Point,
	now: number
): ({ EnemySpacing.Semete }?, number)
	local list: { EnemySpacing.Semete }? = nil
	local okii = radius
	for _, karada in listOf("Jonin", now) do
		if karada.aite == aite and karada.key ~= model then
			if not list then
				list = {
					{ id = model.Name, kaku = EnemySpacing.kakuOf(center, here), mae = semeMaeOf(model, aite) },
				}
			end
			table.insert(list, {
				id = karada.key.Name,
				kaku = EnemySpacing.kakuOf(center, karada),
				mae = semeMaeOf(karada.key, aite),
			})
			okii = math.max(okii, karada.radius)
		end
	end
	return list, okii
end

-- 将の体 model（今の位置 here、半径 radius）が、狙う相手の中心 center へ近づいて止まる位置（中心から standOff 手前）を、
-- 近くの将・人物・プレイヤーの体と重ならないようにずらした点。重なっていなければ nil（今までの止まる位置のまま）。
-- aite は狙う相手の体（よける相手に入れない）。
-- 同じ相手を狙う敵軍の将がほかにいるとき（#196 の PM判断 2026-11-29 17:15。Config の Kasanari 節の SemeAida が 0 より大きく、
-- 切っていない間）は、相手の周りの角度をずらして止まる位置を分ける（EnemySpacing.semeNarabi。相手からの距離は standOff の
-- まま）。相手の周りの輪に空きが残る人数（Maai 5・体の間 5 なら 5 人まで）では、止まる位置どうしを体の間（いちばん大きい体の
-- 半径 × 2 + ShoYoyu。SemeAida のほうが広ければ SemeAida）あけ、同じ相手を狙う将どうしにも重なった分のずらしを一緒に掛ける
-- （PM判断 2026-11-29 20:11。止まる位置どうしが体の間以上あくので、止まった 2 人は押し合わない）。それより多い人数では、
-- 前と同じに SemeAida の角度だけをずらし、将どうしを重なった分でずらさない（EnemySpacing.semeAidaOf）。
-- ほかの体（付いてくる人物・狙っていないプレイヤー・別の相手を狙う将）は今までどおり重なった分だけよける。1 人だけで狙って
-- いる間は、今までの式のまま
function Kasanari.shoSemeSaki(
	model: Instance,
	aite: Instance?,
	here: EnemySpacing.Point,
	radius: number,
	center: EnemySpacing.Point,
	standOff: number
): EnemySpacing.Point?
	local p = Config.Kasanari
	local now = os.clock()
	local semete: { EnemySpacing.Semete }?, okii: number = nil, radius
	if yuko and aite and p.SemeAida > 0 then
		semete, okii = semeteOf(model, aite, here, radius, center, now)
	end
	if not semete or not aite then
		semeKiroku[model] = nil
		local neighbors = Kasanari.tasu({}, SHO_SHURUI, here.x, here.z, radius, model, aite, p.ShoYoyu)
		if #neighbors == 0 then
			return nil
		end
		local goal = EnemySpacing.goal(here, radius, center, standOff, neighbors, EnemySpacing.spinOfId(model.Name))
		return goal.point
	end
	local karadaAida = okii * 2 + p.ShoYoyu
	local aida, kasane = EnemySpacing.semeAidaOf(p.SemeAida, karadaAida, standOff, #semete)
	local haba = EnemySpacing.semeHabaOf(aida, standOff, #semete)
	local narabi = EnemySpacing.semeNarabi(semete, haba, p.SemeNebari)[model.Name]
	local moto = semete[1].kaku
	local gawa = if narabi then narabi.gawa else 0
	local kaku: number? = if narabi and gawa ~= 0 then narabi.kaku else nil
	local neighbors =
		Kasanari.tasu({}, SHO_SHURUI, here.x, here.z, radius, model, aite, p.ShoYoyu, if kasane then nil else aite)
	local point: EnemySpacing.Point? = nil
	if kaku or #neighbors > 0 then
		local spin = EnemySpacing.spinOfId(model.Name)
		point = EnemySpacing.goal(here, radius, center, standOff, neighbors, spin, kaku).point
	end
	semeKiroku[model] = {
		aite = aite,
		ninzu = #semete,
		aida = aida,
		kasane = kasane,
		gawa = gawa,
		moto = moto,
		kaku = kaku or moto,
		x = if point then point.x else center.x + math.cos(moto) * standOff,
		z = if point then point.z else center.z + math.sin(moto) * standOff,
		at = now,
	}
	return point
end

-- 将の体 model の、同じ相手を狙う将どうしで止まる位置を分けた最後の判断（窓口の DumpJoninKotai の semeNarabi。#196）。
-- 同じ相手を狙う将の数 ninzu（自分を含む）・ずらした側 gawa（1 は角度の増える側、-1 は減る側、0 はずらしていない）・
-- 相手から見た今の向き moto とずらした後の向き kaku とその差 zure（度。東が 0、+z の側が正）・相手の周りの止まる位置 saki
-- （x, z。追いかける範囲と道の障壁へ寄せる前）・判断からの秒数 mae・止まる位置どうしをあける間 aida（スタッド）・将どうしにも
-- 重なった分のずらしを掛けているか kasane（PM判断 2026-11-29 20:11）。1 人だけで狙っている間と切っている間は nil
function Kasanari.shoSemeYosuOf(model: Instance): { [string]: any }?
	local k = semeKiroku[model]
	if not k then
		return nil
	end
	return {
		ninzu = k.ninzu,
		aida = math.round(k.aida * 100) / 100,
		kasane = k.kasane,
		gawa = k.gawa,
		moto = math.round(math.deg(k.moto)),
		kaku = math.round(math.deg(k.kaku)),
		zure = math.round(math.deg(k.kaku - k.moto)),
		saki = { math.round(k.x * 10) / 10, math.round(k.z * 10) / 10 },
		mae = math.round((os.clock() - k.at) * 100) / 100,
	}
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
			.. "体の戻る位置のずらし（DoshinZure）と、同じ相手を狙う敵軍の将どうしの止まる位置の角度のずらし（SemeAida。"
			.. "DumpJoninKotai の semeNarabi・semeSaki）も使わない（前後を同じ場面で比べる。既定は on。出撃をまたいで残る）",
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
