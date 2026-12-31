--!strict
-- 続けて置く当たりの、印の所へ上から落ちる物（#696。型の欄 Oki.Ochiru。決まりは ReplicatedStorage.Shared.OchiruMitame）。人物に
-- よらず、サーバーの目印（Combat/Vfx.ochiru）を見張って描く。
--
-- - DangoGushi: 三色団子の大串。印が出たら地面に串の影が落ち（近づくほど濃く締まる）、最後の Byo 秒で頭の上から串が落ちて
--   刺さり、少し残って消える
-- - 目印が届く前に消えたら（型をやめた・将が倒れた）、影も串もすぐ消す。届いた後の余韻は、目印が消えても最後まで描く
-- - 重さ（#317）は、目印に書いた型 ID の記録（workspace.KataOmosa）に数える
-- - kushi は串 1 本の部品（ほかの描き手も使う）。描くだけで、判定・ダメージ・予兆の印には触らない

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local OchiruMitame = require(ReplicatedStorage.Shared.OchiruMitame)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local KataEgakuDogu = require(script.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
-- egaku を、型 kata の見た目として動かす（重さをその型に数える。KataEnshutsuController）
type KataDe = (kata: string, egaku: () -> ()) -> ()

local OchiruMono = {}

-- 団子の色（上から桃・白・緑）と、串の竹の色
local DANGO = { Color3.fromRGB(255, 150, 178), Color3.fromRGB(252, 250, 240), Color3.fromRGB(150, 206, 112) }
local TAKE = Color3.fromRGB(226, 190, 126)
local KAGE = Color3.fromRGB(26, 14, 30)
local TSUCHI = Color3.fromRGB(196, 176, 148)
-- 串の長さに対する、団子の幅・串の太さと、串の真ん中から見た団子の高さ
local DANGO_HABA = 0.25
local TAKE_HABA = 0.035
local DANGO_TAKASA = { 0.34, 0.12, -0.1 }
-- 落ち始める高さ（地面から串の先まで）と、刺さる深さ（串の長さに対する）
local KARA = 30
local FUKASA = 0.12
-- 影: 地面からの浮き、いちばん濃い時と薄い時の透明度、始めの大きさ（届く時を 1）
local KAGE_UKI = 0.14
local KAGE_KOI = 0.3
local KAGE_USUI = 0.7
local KAGE_HAJIME = 1.5
-- 刺さってから、止まっている秒と消えるまでの秒。刺さった時の揺れの度と、揺れの速さ
local NOKORU = 0.35
local KIERU = 0.22
local YURE = 7
local YURE_HAYASA = 46

export type Kushi = {
	-- cf は串の真ん中（上が団子の側、下が尖った先）。toumei は透明度
	oku: (cf: CFrame, toumei: number) -> (),
	kesu: () -> (),
}

-- 三色団子の串を 1 本作る（まだ透明）。nagasa は串の長さ
function OchiruMono.kushi(dogu: Dogu, nagasa: number): Kushi
	local take = dogu.buhin(Vector3.new(nagasa, nagasa * TAKE_HABA, nagasa * TAKE_HABA), TAKE, 1)
	take.Shape = Enum.PartType.Cylinder
	take.Material = Enum.Material.SmoothPlastic
	local dango: { Part } = {}
	for index, iro in DANGO do
		local part = dogu.buhin(Vector3.one * nagasa * DANGO_HABA, iro, 1)
		part.Shape = Enum.PartType.Ball
		part.Material = Enum.Material.SmoothPlastic
		dango[index] = part
	end
	return {
		oku = function(cf: CFrame, toumei: number)
			take.CFrame = cf * CFrame.Angles(0, 0, math.pi / 2)
			take.Transparency = toumei
			for index, part in dango do
				part.CFrame = cf * CFrame.new(0, nagasa * DANGO_TAKASA[index], 0)
				part.Transparency = toumei
			end
		end,
		kesu = function()
			take:Destroy()
			for _, part in dango do
				part:Destroy()
			end
		end,
	}
end

-- 地面の串の影（棒と、丸 3 つ）。yoko は影の寝る向き
local function kageWo(dogu: Dogu, nagasa: number): Kushi
	local parts: { Part } = { dogu.buhin(Vector3.one * 0.1, KAGE, 1) }
	for _ = 1, #DANGO do
		local part = dogu.buhin(Vector3.one * 0.1, KAGE, 1)
		part.Shape = Enum.PartType.Cylinder
		table.insert(parts, part)
	end
	for _, part in parts do
		part.Material = Enum.Material.SmoothPlastic
	end
	return {
		oku = function(cf: CFrame, toumei: number)
			for index, part in parts do
				part.Transparency = toumei
				if index == 1 then
					part.CFrame = cf
				else
					part.CFrame = cf
						* CFrame.new(0, 0, -nagasa * DANGO_TAKASA[index - 1])
						* CFrame.Angles(0, 0, math.pi / 2)
				end
			end
		end,
		kesu = function()
			for _, part in parts do
				part:Destroy()
			end
		end,
	},
		parts
end

local function dangoGushi(
	dogu: Dogu,
	shirushi: BasePart,
	hankei: number,
	ookisa: number,
	byo: number,
	deta: number,
	todoku: number
)
	local moto = shirushi.Position
	-- 影の串の長さ。判定の円にちょうど収める
	local kageNagasa = hankei * 2
	local kage, kageParts = kageWo(dogu, kageNagasa)
	local kushi: Kushi? = nil
	-- 影の寝る向きは、カメラから見て少し傾ける（一本の串に読める向き）
	local camera = workspace.CurrentCamera
	local look = if camera then camera.CFrame.LookVector else Vector3.zAxis
	local muki = math.atan2(-look.X, -look.Z) + math.rad(35)
	local base = CFrame.new(moto + Vector3.new(0, KAGE_UKI, 0)) * CFrame.Angles(0, muki, 0)
	local sasatta = false
	local kieta = false
	local kesareta = false
	local ima = workspace:GetServerTimeNow()
	local kotei = math.max(todoku - deta, 0.05)
	local function kageKesu()
		if not kieta then
			kieta = true
			kage.kesu()
		end
	end
	dogu.tasu({
		hajime = os.clock(),
		nagasa = math.max(todoku - ima, 0) + NOKORU + KIERU,
		koshin = function()
			if kesareta then
				return
			end
			local nokori = todoku - workspace:GetServerTimeNow()
			if not sasatta and nokori > 0.1 and not shirushi:IsDescendantOf(workspace) then
				kesareta = true
				kageKesu()
				if kushi then
					kushi.kesu()
					kushi = nil
				end
				return
			end
			if nokori > 0 then
				-- 影は、近づくほど小さく濃くなる
				local a = 1 - math.clamp(nokori / kotei, 0, 1)
				local bai = KAGE_HAJIME + (1 - KAGE_HAJIME) * a
				for index, part in kageParts do
					part.Size = if index == 1
						then Vector3.new(kageNagasa * TAKE_HABA * 2 * bai, 0.04, kageNagasa * bai)
						else Vector3.new(0.05, kageNagasa * DANGO_HABA * bai, kageNagasa * DANGO_HABA * bai)
				end
				kage.oku(base, KAGE_USUI + (KAGE_KOI - KAGE_USUI) * a)
			end
			local takasa = OchiruMitame.takasaOf(nokori, byo, KARA)
			if not takasa then
				return
			end
			local item = kushi or OchiruMono.kushi(dogu, ookisa)
			kushi = item
			local naka = moto + Vector3.new(0, takasa + ookisa * (0.5 - FUKASA), 0)
			if nokori > 0 then
				item.oku(CFrame.new(naka), 0)
				return
			end
			if not sasatta then
				sasatta = true
				kageKesu()
				dogu.chirasu(moto + Vector3.new(0, 0.6, 0), dogu.KEMURI, TSUCHI, 10, hankei * 0.7, hankei * 4.5)
				local oto = shirushi:GetAttribute(OchiruMitame.OTO)
				local onryo = shirushi:GetAttribute(OchiruMitame.ONRYO)
				if type(oto) == "string" then
					SoundPlayer.playAt(oto, moto, if type(onryo) == "number" then onryo else nil)
				end
			end
			-- 刺さった勢いで、先を軸に揺れて止まる
			local u = -nokori
			local kaku = math.rad(YURE) * math.exp(-u * 9) * math.sin(u * YURE_HAYASA)
			local ne = CFrame.new(moto) * CFrame.Angles(0, muki, 0) * CFrame.Angles(0, 0, kaku)
			local temae = dogu.temaeOf(moto, ookisa * DANGO_HABA / 2 + 1) * 0.6
			local usui = math.clamp((u - NOKORU) / KIERU, 0, 1)
			item.oku(ne * CFrame.new(0, ookisa * (0.5 - FUKASA), 0), 1 - (1 - temae) * (1 - usui))
		end,
		kesu = function()
			kageKesu()
			if kushi then
				kushi.kesu()
			end
		end,
	})
end

local function egaku(dogu: Dogu, kataDe: KataDe, shirushi: Instance)
	local kata = shirushi:GetAttribute(OchiruMitame.KATA)
	local kind = shirushi:GetAttribute(OchiruMitame.KIND)
	local hankei = shirushi:GetAttribute(OchiruMitame.HANKEI)
	local ookisa = shirushi:GetAttribute(OchiruMitame.OOKISA)
	local byo = shirushi:GetAttribute(OchiruMitame.BYO)
	local deta = shirushi:GetAttribute(OchiruMitame.DETA)
	local todoku = shirushi:GetAttribute(OchiruMitame.TODOKU)
	if
		not shirushi:IsA("BasePart")
		or type(kata) ~= "string"
		or type(hankei) ~= "number"
		or type(ookisa) ~= "number"
		or type(byo) ~= "number"
		or type(deta) ~= "number"
		or type(todoku) ~= "number"
	then
		return
	end
	if kind == "DangoGushi" then
		kataDe(kata, function()
			dangoGushi(dogu, shirushi, hankei, ookisa, byo, deta, todoku)
		end)
	end
end

-- サーバーの目印を見張る
function OchiruMono.start(dogu: Dogu, kataDe: KataDe)
	CollectionService:GetInstanceAddedSignal(OchiruMitame.TAG):Connect(function(instance: Instance)
		egaku(dogu, kataDe, instance)
	end)
end

return OchiruMono
