--!strict
-- 影分身の術（#411。凪紗。型の欄 Kagebunshin）の写しを持つ。写しはサーバーに体を作らず、位置の決まり（Kagebunshin.luau）と
-- 個体の Attribute（Kagebunshin.KATA・KARA・MADE・MIGI・NOKORI）だけを持ち、描くのはクライアントの BunshinController。
--
-- - JoninKotaiService が影分身の型を出し始めた時に dasu を呼ぶ。予備動作の終わり（startRun が渡す予備動作の秒。攻撃の速さで
--   割った後）に、その時の体の右を並べる向きにして写しを出し、Nokoru 秒残す。同じ将の前の写しは消す。予備動作の間に型を
--   やめたら（yameru。のけぞり・倒れた）出さない。出した後は型をやめても、ほかの型を出しても残る
-- - プレイヤーの攻撃の判定ごとに CombatService が utsu を呼ぶ。判定が写しに届けばその写しを、本体に届けば全部を消す
--   （消えた所に煙）。写しは見た目だけなので、当てた数・撃破・ダメージには数えない
-- - 本体が倒れた・個体が消えた（体が workspace から外れた）・戦闘でなくなった・Nokoru 秒が過ぎた時も、全部消す
-- - 窓口の DumpKagebunshin で、出している写し（将 → 型・残りの秒・残っている写し）と最近の記録を読む

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HitShape = require(ReplicatedStorage.Shared.HitShape)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Kagebunshin = require(ReplicatedStorage.Shared.Kagebunshin)
local Kata = require(ReplicatedStorage.Shared.Kata)
local Vfx = require(script.Parent.Parent.Combat.Vfx)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local JoninService = require(script.Parent.JoninService)
local StageService = require(script.Parent.StageService)

-- 本体の水平の半径（判定が本体に届いたかを見る。上忍の体の胴の幅の半分ほど）
local HONTAI_HANKEI = 1.5
-- 写しの有無を見直す間隔（秒）
local MIRU_KANKAKU = 0.2
-- 記録に残す数
local KIROKU_KAZU = 20

type Kage = {
	model: Model,
	kataId: string,
	def: Kagebunshin.Def,
	kara: number,
	made: number,
	-- 写しを出した時に決める（出す前は nil）
	migi: Vector3?,
	nokori: { boolean },
}

local KagebunshinService = {}

local kageOf: { [string]: Kage } = {}
local kiroku: { { [string]: any } } = {}
local miteiru = false

local function nokosu(item: { [string]: any })
	item.t = math.round(workspace.DistributedGameTime * 10) / 10
	table.insert(kiroku, item)
	while #kiroku > KIROKU_KAZU do
		table.remove(kiroku, 1)
	end
end

local function rootOf(model: Model): BasePart?
	local root = model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function kaku(kage: Kage)
	local model = kage.model
	model:SetAttribute(Kagebunshin.KATA, kage.kataId)
	model:SetAttribute(Kagebunshin.KARA, kage.kara)
	model:SetAttribute(Kagebunshin.MADE, kage.made)
	model:SetAttribute(Kagebunshin.MIGI, kage.migi)
	model:SetAttribute(Kagebunshin.NOKORI, Kagebunshin.mojiOf(kage.nokori))
end

-- 写し index の今の位置（本体の高さ）。出す前は nil
local function ichiOf(kage: Kage, index: number): Vector3?
	local root = rootOf(kage.model)
	local migi = kage.migi
	if not root or not migi then
		return nil
	end
	local x, z = Kagebunshin.ichiOf(kage.def, index, root.Position.X, root.Position.Z, migi.X, migi.Z)
	return Vector3.new(x, root.Position.Y, z)
end

-- 将 id の写しを全部消す。riyu は記録の理由
local function kesu(id: string, riyu: string)
	local kage = kageOf[id]
	if not kage then
		return
	end
	kageOf[id] = nil
	if kage.migi and riyu ~= "Owari" then
		for index, aru in kage.nokori do
			local ichi = if aru then ichiOf(kage, index) else nil
			if ichi then
				Vfx.smoke(ichi)
			end
		end
	end
	local model = kage.model
	if model.Parent then
		for _, name in { Kagebunshin.KATA, Kagebunshin.KARA, Kagebunshin.MADE, Kagebunshin.MIGI, Kagebunshin.NOKORI } do
			model:SetAttribute(name, nil)
		end
	end
	nokosu({ sho = id, kekka = riyu, nokori = Kagebunshin.kazuOf(kage.nokori) })
end

-- 写しを出す時刻が来たか、消す時かを見る
local function miru()
	local now = workspace:GetServerTimeNow()
	local battle = StageService.getPhase() == "Battle"
	for id, kage in kageOf do
		local jonin = JoninService.get(id)
		if not battle or not kage.model:IsDescendantOf(workspace) or not jonin or Jonin.isDefeated(jonin) then
			kesu(id, "Hontai")
		elseif now >= kage.made then
			kesu(id, "Owari")
		elseif not kage.migi and now >= kage.kara then
			local root = rootOf(kage.model)
			if not root then
				kesu(id, "Hontai")
			else
				local migi = root.CFrame.RightVector
				local suihei = Vector3.new(migi.X, 0, migi.Z)
				kage.migi = if suihei.Magnitude > 1e-6 then suihei.Unit else Vector3.xAxis
				kaku(kage)
				nokosu({ sho = id, kekka = "Deta", kazu = Kagebunshin.kazuOf(kage.nokori) })
			end
		end
	end
end

local function miHajimeru()
	if miteiru then
		return
	end
	miteiru = true
	task.spawn(function()
		while next(kageOf) ~= nil do
			miru()
			task.wait(MIRU_KANKAKU)
		end
		miteiru = false
	end)
end

-- 将 id の個体 model が影分身の型 kataId を出し始めた。予備動作 yobiDosa 秒（攻撃の速さで割った後）の終わりに写しを出す
function KagebunshinService.dasu(id: string, model: Model, kataId: string, yobiDosa: number)
	local entry = Kata.get(kataId)
	local def = if entry then entry.def.Kagebunshin else nil
	kesu(id, "Kakinaoshi")
	if not def then
		return
	end
	local kara, made = Kagebunshin.aidaOf(def, workspace:GetServerTimeNow(), yobiDosa)
	local kage: Kage = {
		model = model,
		kataId = kataId,
		def = def,
		kara = kara,
		made = made,
		migi = nil,
		nokori = Kagebunshin.zenbuOf(def),
	}
	kageOf[id] = kage
	kaku(kage)
	miHajimeru()
end

-- 将 id が影分身の型をやめた（のけぞり・倒れた）。写しを出す前なら出さない。出した後なら残す
function KagebunshinService.yameru(id: string)
	local kage = kageOf[id]
	if kage and not kage.migi then
		kesu(id, "Yameta")
	end
end

-- プレイヤーの攻撃の判定（形 shape・原点 origin）が出た。写しに届けばその写しを、本体に届けば全部を消す
function KagebunshinService.utsu(shape: HitShape.Shape, origin: HitShape.Origin)
	if next(kageOf) == nil then
		return
	end
	for id, kage in kageOf do
		local root = rootOf(kage.model)
		local migi = kage.migi
		if not root or not migi then
			continue
		end
		local position = root.Position
		local hontai, kieta = Kagebunshin.atariOf(
			kage.def,
			shape,
			origin,
			position.X,
			position.Y,
			position.Z,
			HONTAI_HANKEI,
			migi.X,
			migi.Z,
			kage.nokori
		)
		if hontai then
			kesu(id, "Mikiri")
		elseif #kieta > 0 then
			for _, index in kieta do
				local ichi = ichiOf(kage, index)
				if ichi then
					Vfx.smoke(ichi)
				end
				kage.nokori[index] = false
			end
			nokosu({ sho = id, kekka = "Kieta", kieta = kieta, nokori = Kagebunshin.kazuOf(kage.nokori) })
			if Kagebunshin.kazuOf(kage.nokori) == 0 then
				kesu(id, "Zenbu")
			else
				kage.model:SetAttribute(Kagebunshin.NOKORI, Kagebunshin.mojiOf(kage.nokori))
			end
		end
	end
end

-- 将 id の写しの今の数（出す前・出していなければ 0）
function KagebunshinService.kazuOf(id: string): number
	local kage = kageOf[id]
	return if kage and kage.migi then Kagebunshin.kazuOf(kage.nokori) else 0
end

function KagebunshinService.start()
	DebugCommand.register(
		"DumpKagebunshin",
		"",
		"影分身の術（#411。型の欄 Kagebunshin）の写しを JSON で返す。kage は将ごとの、型 kata・出すまでの秒 deru（出した後は無い）・"
			.. "消えるまでの秒 nokoriByo・残っている写し nokori（1 が残る、0 が消えた）。kiroku は最近の記録（出撃からの秒 t・将 sho・"
			.. "kekka は Deta（出した）・Kieta（攻撃が届いた写し kieta）・Mikiri（本体に届いて全部消えた）・Zenbu（写しが全部消えた）・"
			.. "Owari（秒が過ぎた）・Hontai（本体が倒れた・個体が消えた・戦闘の外）・Yameta（出す前に型をやめた）・Kakinaoshi（出し直した））",
		function()
			local now = workspace:GetServerTimeNow()
			local kage = {}
			for id, item in kageOf do
				kage[id] = {
					kata = item.kataId,
					deru = if item.migi then nil else math.round(math.max(item.kara - now, 0) * 10) / 10,
					nokoriByo = math.round(math.max(item.made - now, 0) * 10) / 10,
					nokori = Kagebunshin.mojiOf(item.nokori),
				}
			end
			return HttpService:JSONEncode({ kage = kage, kiroku = kiroku })
		end
	)
end

return KagebunshinService
