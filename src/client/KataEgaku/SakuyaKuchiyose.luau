--!strict
-- 咲耶の口寄せ（チャージ。KariSakuyaKuchiyose）の見た目の描き手（#557。本人の依頼 2026-12-15「チャージとか通常こうげきの
-- エフェクトもブラッシュアップしてほしい」「1〜3 にも広げる」）。前は見た目が無く、サーバーの仮の板だけだった。
-- 種類（型の Enshutsu の Kind）→ 描き手の表を返す（呼ぶのは KataEnshutsuController）。
--
-- - 溜めの間: 足もとの円から桜の花びらが少しずつ舞い上がる（当たる所の予告。数は少なく、体を隠さない）
-- - 掌が地面に着く当たり: 足もとから筆の輪が判定の半径まで広がり、花びらが輪に沿って一斉に舞い上がる
--
-- 花びらの絵は乱舞（SakuyaArashi）と同じ ArashiDogu.HANABIRA。手元に十字の閃きは出さない（本人の指示 2026-12-14）。
-- 判定・予兆の範囲・秒には触らない

local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 溜めの花びらの、1 秒に出す数・出す円の半径（判定の半径に対する割合）
local TAME_RATE = 10
local TAME_HANKEI = 0.55
-- 当たりの花びらの数と、出す円の半径（判定の半径に対する割合）
local ATARI_KAZU = 44
local ATARI_HANKEI = 0.9
-- 当たりの筆の輪の幅・広がって消えるまでの秒・光の足し込み・地面から浮かす高さ
local WA_HABA = 2.6
local WA_BYO = 0.5
local WA_HIKARI = 0.5
local WA_UKI = 0.25
-- 花びらの粒が消えるまで台を残す秒
local NOKOSU = 1.6

-- 花びらの粒の元（台 dai の上の面から、上へ舞い上がる）
local function hanabira(dai: Part, color: Color3, hayai: boolean): ParticleEmitter
	return ArashiDogu.tsubu(dai, {
		Color = ColorSequence.new(color),
		Size = NumberSequence.new(if hayai then 0.8 else 0.55, if hayai then 1.4 else 0.9),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.7, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = if hayai then NumberRange.new(0.7, 1.2) else NumberRange.new(0.8, 1.3),
		Speed = if hayai then NumberRange.new(9, 18) else NumberRange.new(2, 4),
		Drag = if hayai then 2.2 else 0,
		Acceleration = Vector3.new(0, if hayai then -3 else 1, 0),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = if hayai then Vector2.new(35, 35) else Vector2.new(15, 15),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-260, 260),
		Rate = 0,
		Enabled = true,
	}, ArashiDogu.HANABIRA)
end

-- 足もとに寝かせた円い台（上の面から粒が出る）
local function enDai(dogu: Dogu, color: Color3, hankei: number): Part
	local dai = dogu.buhin(Vector3.new(0.2, hankei * 2, hankei * 2), color, 1)
	dai.Shape = Enum.PartType.Cylinder
	return dai
end

-- 円い台を、足もとの位置 ichi へ置く（円の面を上へ向ける）
local function enWoOku(dai: Part, ichi: Vector3)
	dai.CFrame = CFrame.new(ichi) * CFrame.Angles(0, 0, math.rad(90))
end

local function hajime(dogu: Dogu, bamen: Bamen)
	local color = dogu.iroOf(bamen.def.Iro)
	local dai = enDai(dogu, color, bamen.hankei * TAME_HANKEI)
	local tsubu = hanabira(dai, color, false)
	-- 円柱の粒は、寝かせた面（X 軸の向き）から出す
	tsubu.EmissionDirection = Enum.NormalId.Right
	local yobi = bamen.timeline.Startup
	local deteru = false
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		local here = root.Position
		enWoOku(dai, Vector3.new(here.X, ashimoto + WA_UKI, here.Z))
		local dasu = t < yobi
		if dasu ~= deteru then
			deteru = dasu
			tsubu.Rate = if dasu then TAME_RATE else 0
		end
	end
	table.insert(bamen.jotai.kesu, function()
		dai:Destroy()
	end)
end

local function atari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local color = dogu.iroOf(bamen.def.Iro)
	local color2 = dogu.iroOf(bamen.def.Iro2)
	local here = bamen.root.Position
	local ashi = Vector3.new(here.X, bamen.ashimoto + WA_UKI, here.Z)
	local base = CFrame.new(ashi)
	local hankei = bamen.hankei
	local wa = KataKazari.wa(dogu, WA_HABA, KataKazari.E.KASURE, color, WA_HIKARI)
	local dai = enDai(dogu, color, hankei * ATARI_HANKEI)
	enWoOku(dai, ashi)
	local tsubu = hanabira(dai, color2, true)
	tsubu.EmissionDirection = Enum.NormalId.Right
	tsubu:Emit(ATARI_KAZU)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = NOKOSU,
		koshin = function(t: number)
			local a = math.clamp(t / WA_BYO, 0, 1)
			if a >= 1 then
				KataKazari.waWoMiseru(wa, 1)
				return
			end
			KataKazari.waWoOku(wa, base, hankei * (0.15 + 0.85 * (1 - (1 - a) ^ 3)))
			KataKazari.waWoMiseru(wa, dogu.toumeiOf(0.05, 1 - a))
		end,
		kesu = function()
			wa.dai:Destroy()
			dai:Destroy()
		end,
	})
end

local hyo: { [string]: KataEgakuDogu.Egakite } = {
	SakuyaKuchiyose = { hajime = hajime, atari = atari },
}

return hyo
