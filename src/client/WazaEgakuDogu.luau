--!strict
-- プレイヤーの技の見た目の描き手（src/client/WazaEgaku/<技>.luau。#579 の刃の C4 の爆煙と火遁）の形と、描き手が使う道具。
-- 敵将の型の描き手（KataEgaku）と同じく、描くだけで、判定・ダメージには触らない。行動の Attribute とサーバーの時間軸は
-- WazaEgakuController が読み、条件（joken）に合う描き手の hajime を呼ぶ。描き手は技ごとの「回」を返し、コントローラーが
-- 毎フレーム koshin を呼ぶ（false を返したら片付ける）。
--
-- - 部品は台（dai）1 つに Attachment を付け、粒の元（ParticleEmitter）と札（ArashiDogu.fuda）を載せる。台は体ごとに作って使い回す
--   （C4 は乱戦で何度も出す）。体が消えたら wasureru で消す
-- - 粒は Emit で出す。出す前に Attachment を出す所と向きへ置く（utsu）。粒の向きは Attachment の前（-Z。EmissionDirection Front）
-- - 札・輪・火柱には、型の描き手と同じ道具（KataEnshutsuController.DOGU）を使う

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Characters = require(ReplicatedStorage.Shared.Characters)
local ArashiDogu = require(script.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.KataEgakuDogu)

export type Dogu = KataEgakuDogu.Dogu

-- 技 1 回の見た目。koshin の t は行動を始めてからの秒（サーバーの時間軸）。false を返したら終わり。yameru は当たりの前に
-- 行動が替わった時（キャンセル・被弾）に 1 回呼ぶ（出ている物は自然に消えるまで残してよい）
export type Kai = {
	koshin: (t: number, root: BasePart) -> boolean,
	yameru: (t: number) -> (),
	-- 行動が替わっても続ける秒（これより後に替わったら yameru を呼ばない。爆発の後の煙など）
	tsuzukuKara: number,
}

export type Bamen = {
	character: Model,
	root: BasePart,
	characterId: string,
	definition: Characters.Character,
	action: string,
	-- 段の番号（段の無い行動は nil）
	step: number?,
	timeline: ActionState.Timeline,
}

export type Egakite = {
	joken: (bamen: Bamen) -> boolean,
	hajime: (bamen: Bamen) -> Kai,
	-- 体が消えた時に、その体の台を消す
	wasureru: (character: Model) -> (),
}

local WazaEgakuDogu = {}

local FOLDER_NAME = "WazaEgaku"
local UP = Vector3.new(0, 1, 0)

local function folderOf(): Folder
	local folder = workspace:FindFirstChild(FOLDER_NAME)
	if folder and folder:IsA("Folder") then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = workspace
	return created
end
WazaEgakuDogu.folderOf = folderOf

-- 見えない台を作る（当たり・接触・空間クエリ・影から外し、固定する）
function WazaEgakuDogu.dai(name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = folderOf()
	return part
end

-- 体の水平の前と右
function WazaEgakuDogu.mukiOf(root: BasePart): (Vector3, Vector3)
	local look = root.CFrame.LookVector
	local mae = Vector3.new(look.X, 0, look.Z)
	mae = if mae.Magnitude > 1e-3 then mae.Unit else Vector3.new(0, 0, -1)
	return mae, mae:Cross(UP)
end

-- 体の足もとの高さ
function WazaEgakuDogu.ashimotoOf(character: Model, root: BasePart): number
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local hip = if humanoid then humanoid.HipHeight else 2
	return root.Position.Y - root.Size.Y / 2 - hip
end

-- 水平の向き muki を、右回りに kaku（ラジアン）回し、上へ ue（ラジアン）起こした向き
function WazaEgakuDogu.katamukeru(muki: Vector3, kaku: number, ue: number): Vector3
	local yoko = CFrame.fromAxisAngle(UP, -kaku):VectorToWorldSpace(muki)
	return (yoko * math.cos(ue) + UP * math.sin(ue)).Unit
end

-- 粒を出す所の束（ike）。同じフレームに 1 つの Attachment を置き直して Emit すると、そのフレームの粒は最後に置いた所と向きから
-- しか出ない（宇迦の ArashiBuhin.funki も台を分けている）。そこで、粒の元の組（katachi の名前ごとに 1 つ）を載せた Attachment を
-- kazu 個作り、1 フレームに 1 つの Attachment は 1 か所にだけ置く。出しきれない分は次のフレームへ回す（古すぎる分は捨てる）
export type Katachi = { atai: { [string]: any }, e: any? }
type Ana = { basho: Attachment, tsubu: { [string]: ParticleEmitter } }
type Machi = { name: string, ichi: Vector3, muki: Vector3, kazu: number, at: number }
export type Ike = { ana: { Ana }, machi: { Machi }, ban: number }
-- 待たせた粒を捨てるまでの秒
local MACHI_BYO = 0.12

function WazaEgakuDogu.ike(dai: BasePart, kazu: number, katachi: { [string]: Katachi }): Ike
	local ana: { Ana } = {}
	for _ = 1, kazu do
		local basho = Instance.new("Attachment")
		basho.Parent = dai
		local tsubu: { [string]: ParticleEmitter } = {}
		for name, item in katachi do
			tsubu[name] = ArashiDogu.tsubu(basho, item.atai, item.e)
		end
		table.insert(ana, { basho = basho, tsubu = tsubu })
	end
	return { ana = ana, machi = {}, ban = 0 }
end

-- 粒の元 name を、位置 ichi から向き muki へ kazu 個出す（このフレームか次のフレーム）。kazu の端数は確率で出す
function WazaEgakuDogu.utsu(ike: Ike, name: string, ichi: Vector3, muki: Vector3, kazu: number)
	local n = math.floor(kazu)
	if math.random() < kazu - n then
		n += 1
	end
	if n > 0 then
		table.insert(ike.machi, { name = name, ichi = ichi, muki = muki, kazu = n, at = os.clock() })
	end
end

-- 待っている粒を、1 つの Attachment に 1 か所ずつ出す。毎フレームの終わりに呼ぶ
function WazaEgakuDogu.susumeru(ike: Ike)
	local ima = os.clock()
	local deta = 0
	local nokori: { Machi } = {}
	for _, item in ike.machi do
		if ima - item.at > MACHI_BYO then
			continue
		end
		if deta >= #ike.ana then
			table.insert(nokori, item)
			continue
		end
		deta += 1
		ike.ban = ike.ban % #ike.ana + 1
		local ana = ike.ana[ike.ban]
		local muki = item.muki
		ana.basho.WorldCFrame =
			CFrame.lookAt(item.ichi, item.ichi + muki, if math.abs(muki.Y) > 0.99 then Vector3.xAxis else UP)
		local emitter = ana.tsubu[item.name]
		if emitter then
			emitter:Emit(item.kazu)
		end
	end
	ike.machi = nokori
end

-- 束の粒の元 name の値を書き換える（締めだけ速くする火の粉など。全部の Attachment の分）
function WazaEgakuDogu.kakikae(ike: Ike, name: string, key: string, value: any)
	for _, ana in ike.ana do
		local emitter = ana.tsubu[name]
		if emitter then
			(emitter :: any)[key] = value
		end
	end
end

-- 0〜1 の値の並び（数の組 {時, 値} の表）から NumberSequence
function WazaEgakuDogu.narabi(list: { { number } }): NumberSequence
	local keys = {}
	for _, item in list do
		table.insert(keys, NumberSequenceKeypoint.new(item[1], item[2]))
	end
	return NumberSequence.new(keys)
end

-- 色の並び（{時, {r, g, b}} の表）から ColorSequence
function WazaEgakuDogu.iroNarabi(list: { { any } }): ColorSequence
	local keys = {}
	for _, item in list do
		local rgb = item[2] :: { number }
		table.insert(keys, ColorSequenceKeypoint.new(item[1] :: number, Color3.fromRGB(rgb[1], rgb[2], rgb[3])))
	end
	return ColorSequence.new(keys)
end

-- 自分のキャラクターの位置（無ければ nil）
function WazaEgakuDogu.jibunOf(): Vector3?
	local character = Players.LocalPlayer.Character
	return if character then character:GetPivot().Position else nil
end

-- 中心 naka から点 ichi への水平の向きがカメラの側を向くほど小さくなる割合（1 が減らさない。カメラの側は bai まで減らす）。
-- 技の中心は操作キャラなので、カメラの側の煙と炎はカメラのすぐ前で大きく写り、画面を塞ぐ
function WazaEgakuDogu.kameraGawaOf(naka: Vector3, ichi: Vector3, bai: number): number
	local camera = workspace.CurrentCamera
	if not camera then
		return 1
	end
	local he = camera.CFrame.Position - naka
	local muki = ichi - naka
	he = Vector3.new(he.X, 0, he.Z)
	muki = Vector3.new(muki.X, 0, muki.Z)
	if he.Magnitude < 1e-3 or muki.Magnitude < 1e-3 then
		return 1
	end
	local d = he.Unit:Dot(muki.Unit)
	return 1 - (1 - bai) * math.clamp((d - 0.1) / 0.6, 0, 1)
end

-- 型の描き手と同じ道具（札・輪・火柱）。コントローラーが読み込みの後に入れる
WazaEgakuDogu.dogu = (nil :: any) :: Dogu

-- 敵将の型の描き手（KataEgaku）を種類で引く。コントローラーが入れる（#596。WazaEgaku/KataWaza が使う）
WazaEgakuDogu.kataNoEgakite = (nil :: any) :: (kind: string) -> KataEgakuDogu.Egakite?

return WazaEgakuDogu
