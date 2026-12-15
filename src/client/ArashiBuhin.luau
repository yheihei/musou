--!strict
-- 円で広がる乱舞に重ねる見た目（#552）の、組み立ての共通部品。ArashiDogu（粒・札・片付けの道具）の上で、人物ごとの描き手
-- （KataEgaku/<人物>Arashi.luau）が使う。判定・予兆・体の動きには触らない。
--
-- - ba: 型 1 回ぶんの場。判定の時刻・半径・作る仕事・片付ける物をまとめる。hajimeru を呼ぶと、部品を溜めの間に少しずつ作り、
--   終わりに少しずつ消す
-- - ten: 円の中へむらなく散る、地面の高さを測った点（測るのも溜めの間）
-- - funki: 地面の点で噴く粒の元の使い回し。同じ時刻に重なっても 1 フレームに HITOKOMA 個まで出し、残りは次のフレームへ回す
-- - uzu: 体を中心に回る筒の中へ粒を湧かせ、筒ごと回す

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Arashi = require(ReplicatedStorage.Shared.Arashi)
local ArashiDogu = require(script.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local ArashiBuhin = {}

-- 地面で噴く粒を 1 フレームに出す点の数の上限
local HITOKOMA = 5
-- 部品を作り終える、溜めの秒に対する割合
local KUMU_WARIAI = 0.75

export type Ba = {
	dogu: Dogu,
	bamen: Bamen,
	-- 判定の時刻（型を出し始めてからの秒）と、最後の時刻、溜めの秒、判定の半径
	jikoku: { number },
	saigo: number,
	yobi: number,
	hankei: number,
	-- 溜めの間に進める仕事と、終わりに消す物
	shigoto: { () -> () },
	kesuList: { Instance },
	-- 札と取り付け点を載せる台（動かさない）
	dai: Part,
	-- 型を出し始めた時の足もとの中心（点の高さを測る基準）
	moto: Vector3,
	jimen: (x: number, z: number) -> number,
}

function ArashiBuhin.ba(dogu: Dogu, bamen: Bamen): Ba
	local jikoku: { number } = {}
	for index, hit in ActionState.hits(bamen.timeline) do
		jikoku[index] = hit.at
	end
	local root = bamen.root.Position
	local dai = dogu.buhin(Vector3.one * 0.2, Color3.new(1, 1, 1), 1)
	dai.Position = root
	return {
		dogu = dogu,
		bamen = bamen,
		jikoku = jikoku,
		saigo = jikoku[#jikoku] or bamen.timeline.Startup,
		yobi = bamen.timeline.Startup,
		hankei = bamen.hankei,
		shigoto = {},
		kesuList = {},
		dai = dai,
		moto = Vector3.new(root.X, bamen.ashimoto, root.Z),
		jimen = ArashiDogu.jimenOf(bamen.ashimoto),
	}
end

-- 毎フレーム呼ぶ関数を登録する。naka は今の足もとの中心。作り終える前から呼ばれる
function ArashiBuhin.hajimeru(ba: Ba, koshin: (t: number, naka: Vector3) -> ())
	local kumu = ArashiDogu.kumu(ba.shigoto, ba.yobi * KUMU_WARIAI)
	ba.bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		kumu(t)
		koshin(t, Vector3.new(root.Position.X, ashimoto, root.Position.Z))
	end
	table.insert(ba.bamen.jotai.kesu, function()
		for _, instance in ba.kesuList do
			if instance:IsA("ParticleEmitter") or instance:IsA("BillboardGui") or instance:IsA("Beam") then
				(instance :: any).Enabled = false
			end
		end
		table.insert(ba.kesuList, ba.dai)
		ArashiDogu.katazukeru(ba.dogu, ba.kesuList)
	end)
end

-- 見えない台を 1 つ作る（仕事の中で呼ぶ）
function ArashiBuhin.oki(ba: Ba, size: Vector3): Part
	local part = ba.dogu.buhin(size, Color3.new(1, 1, 1), 1)
	part.Position = ba.moto
	table.insert(ba.kesuList, part)
	return part
end

-- 絵 e の札を kazu 枚、仕事に積む。komaOf は何番目の札にどのコマを使うか
function ArashiBuhin.fudaList(
	ba: Ba,
	e: ArashiDogu.E,
	kazu: number,
	komaOf: (index: number) -> number,
	iroOf: ((index: number) -> Color3)?
): { ArashiDogu.Fuda }
	local list: { ArashiDogu.Fuda } = {}
	for index = 1, kazu do
		table.insert(ba.shigoto, function()
			local iro = if iroOf then iroOf(index) else Color3.new(1, 1, 1)
			local fuda = ArashiDogu.fuda(ba.dai, e, komaOf(index), iro)
			list[index] = fuda
			table.insert(ba.kesuList, fuda.gui)
			table.insert(ba.kesuList, fuda.basho)
		end)
	end
	return list
end

-- 円の中へ散る点 kazu 個の、型を出し始めた時の中心からの地面の位置（uchi〜soto）。ずらす番号 zure で並びを変える
function ArashiBuhin.ten(ba: Ba, kazu: number, uchi: number, soto: number, zure: number): { Vector3 }
	local list: { Vector3 } = {}
	for index = 1, kazu do
		local x, z = Arashi.tenOf(index + zure, soto, uchi)
		list[index] = Vector3.new(x, 0, z)
		table.insert(ba.shigoto, function()
			list[index] = Vector3.new(x, ba.jimen(ba.moto.X + x, ba.moto.Z + z) - ba.moto.Y, z)
		end)
	end
	return list
end

-- 地面で噴く粒。katachi は粒の元の値の並び（絵と、1 回に出す数）。出した所は deru で並べ、susumeru を毎フレーム呼ぶ
export type Katachi = { atai: { [string]: any }, e: ArashiDogu.E?, kazu: number }
-- deru の sokuchi が true なら、ichi の高さを出す時に地面で測り直す（測る数も 1 フレームに HITOKOMA まで。#553）
export type Funki = {
	deru: (ichi: Vector3, bai: number?, sokuchi: boolean?) -> (),
	susumeru: () -> (),
}
function ArashiBuhin.funki(ba: Ba, daiKazu: number, katachi: { Katachi }): Funki
	local daiList: { { dai: Part, tsubu: { ParticleEmitter } } } = {}
	for _ = 1, daiKazu do
		table.insert(ba.shigoto, function()
			local dai = ArashiBuhin.oki(ba, Vector3.new(0.6, 0.4, 0.6))
			local tsubu: { ParticleEmitter } = {}
			for index, item in katachi do
				tsubu[index] = ArashiDogu.tsubu(dai, item.atai, item.e)
			end
			table.insert(daiList, { dai = dai, tsubu = tsubu })
		end)
	end
	local machi: { { ichi: Vector3, bai: number, sokuchi: boolean } } = {}
	local ban = 0
	return {
		deru = function(ichi: Vector3, bai: number?, sokuchi: boolean?)
			table.insert(machi, { ichi = ichi, bai = bai or 1, sokuchi = sokuchi == true })
		end,
		susumeru = function()
			for _ = 1, math.min(#machi, HITOKOMA, #daiList) do
				local tsugi = table.remove(machi, 1) :: { ichi: Vector3, bai: number, sokuchi: boolean }
				if tsugi.sokuchi then
					local x, z = tsugi.ichi.X, tsugi.ichi.Z
					tsugi.ichi = Vector3.new(x, ba.jimen(x, z), z)
				end
				ban = ban % #daiList + 1
				local item = daiList[ban]
				item.dai.CFrame = CFrame.new(tsugi.ichi + Vector3.new(0, 0.3, 0))
				local bai = tsugi.bai * ArashiDogu.herasu(ba.dogu, tsugi.ichi, 2.5)
				for index, tsubu in item.tsubu do
					tsubu:Emit(math.floor(katachi[index].kazu * bai + 0.5))
				end
			end
		end,
	}
end

-- 回る筒 1 つ。hankei は判定の半径に対する割合、takasa は筒の高さ、shita は筒の下の端の高さ、hayasa は回る速さ（ラジアン/秒）、
-- rate は毎秒の数、tame は溜めの間の数の割合、atai は粒の元の値
export type Sou = {
	hankei: number,
	takasa: number,
	shita: number,
	hayasa: number,
	rate: number,
	tame: number,
	e: ArashiDogu.E,
	atai: { [string]: any },
}
-- 筒を作り、毎フレームの関数を返す。hajime から owari の間は rate で、その前の溜めの間は tame の割合で湧く
function ArashiBuhin.uzu(ba: Ba, sou: { Sou }, hajime: number, owari: number): (t: number, naka: Vector3) -> ()
	local list: { { dai: Part, tsubu: ParticleEmitter, sou: Sou } } = {}
	for _, item in sou do
		table.insert(ba.shigoto, function()
			local haba = ba.hankei * item.hankei * 2
			local dai = ArashiBuhin.oki(ba, Vector3.new(haba, item.takasa, haba))
			local tsubu = ArashiDogu.tsubu(dai, item.atai, item.e)
			tsubu.Shape = Enum.ParticleEmitterShape.Cylinder
			tsubu.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			tsubu.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
			tsubu.EmissionDirection = Enum.NormalId.Top
			tsubu.LockedToPart = true
			table.insert(list, { dai = dai, tsubu = tsubu, sou = item })
		end)
	end
	return function(t: number, naka: Vector3)
		for _, item in list do
			item.dai.CFrame = CFrame.new(naka + Vector3.new(0, item.sou.shita + item.sou.takasa / 2, 0))
				* CFrame.Angles(0, t * item.sou.hayasa, 0)
			local wariai = if t >= owari or t < 0.3 then 0 elseif t >= hajime then 1 else item.sou.tame
			item.tsubu.Enabled = wariai > 0
			item.tsubu.Rate = item.sou.rate * wariai
		end
	end
end

-- 現れてから消えるまでの薄さ（始めの deru の割合で現れ、終わりの kieru の割合で消える。u は 0〜1）
function ArashiBuhin.toumeiOf(u: number, deru: number, kieru: number): number
	if u <= 0 or u >= 1 then
		return 1
	end
	return math.clamp(math.max(1 - u / math.max(deru, 0.01), (u - 1 + kieru) / math.max(kieru, 0.01)), 0, 1)
end

-- 毎回同じばらつき（0〜1）。shurui で別の並びになる
function ArashiBuhin.baratsuki(index: number, shurui: number): number
	return (index * (0.6180339 + shurui * 0.1313)) % 1
end

return ArashiBuhin
