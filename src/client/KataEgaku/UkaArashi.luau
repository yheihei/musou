--!strict
-- 宇迦の九尾の焔（UkaKyubi。前の扇。#553）に重ねる見た目。背の尾と扇の火柱は前のまま、扇の中を狐火の海で埋める。
-- 主になる向きは「扇を横に薙ぐ」: 当たりのたびに扇の全体で炎が上がり、次の当たりまでの間は尾が薙ぐように炎の列が
-- 扇の端から端へ走る（1 回目は右から左、2 回目は左から右）。締めは扇の全体が一斉に燃え、将の背に九本の炎の尾が開き、
-- 将の背に巨大な炎の狐の頭が浮かぶ（締めは扇の手前、操作キャラとカメラの間に置くと透けて見えないので、将の背に出す）。溜めの間は扇の中に狐火が灯って浮く（予告と絵の先読み）。
-- 攻撃に見える炎は扇の外（横と後ろ。避ける所）に出さない。締めの尾と頭は将の背に付く飾りで、当たる範囲を示さない。カルマ（水平に回る）・久遠（斜めに降る）とは、扇の中を横に払う動きで分ける

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arashi = require(ReplicatedStorage.Shared.Arashi)
local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local baratsuki = ArashiBuhin.baratsuki

-- 体の前を空ける半径、扇の縁の内側の余白、操作キャラの周りで炎を上げない半径
local UCHI = 2.5
local YOHAKU = 1.2
local AKERU = 4
-- 炎の上がる点の、当たり 1 回ぶんの数・当たりちょうどの割合・締めに一斉に上がる数
local HI = { 30, 30 }
local CHOUDO = 0.45
local SHIME = 40
-- 薙ぐ炎の列の札の数と大きさ（内・外）
local NAGI = 6
local NAGI_OKISA = { 4, 8 }
-- 溜めの狐火の数・大きさ・浮く高さ
local KITSUNEBI = 7
local KITSUNEBI_OKISA = 2.8
local KITSUNEBI_TAKASA = 2.2
-- 締めの尾の数・大きさ・開く半径（体の真ん中から）・秒、狐の頭の大きさ・秒
local O = 9
local O_OKISA = { 4, 9 }
local O_HANKEI = { 1.5, 5.5 }
local O_BYO = 1
local ATAMA_OKISA = { 6, 15 }
local ATAMA_BYO = 1.1
-- 操作キャラの奥義（def.ShimeBetsu。#649）: 締めに上がる炎の数と、手前から縁まで順に上がる秒、火の粉の光り方、狐の頭を置く所（扇の
-- 半径の割合）と大きさ・秒（周りの炎と一緒に消す）。後ろのカメラから見るので、尾は開かず、狐の頭を体の前に出す
local BETSU_SHIME = 24
local BETSU_JUN = 0.15
local BETSU_HIKARI = 0.3
local BETSU_ATAMA = 0.62
local BETSU_ATAMA_OKISA = { 6, 12.5 }
local BETSU_ATAMA_BYO = 0.75

-- 体の向き（水平の前と右）
local function mukiOf(root: BasePart): (Vector3, Vector3)
	local look = root.CFrame.LookVector
	local mae = Vector3.new(look.X, 0, look.Z)
	mae = if mae.Magnitude > 1e-3 then mae.Unit else Vector3.new(0, 0, -1)
	return mae, mae:Cross(Vector3.new(0, 1, 0))
end

-- 判定の扇の開き（ラジアン。無ければ 100 度）
local function kakuOf(bamen: Bamen): number
	local hit = bamen.kata.Hits[1]
	local angle = if hit then hit.Shape.Angle else nil
	return math.rad(if angle and angle > 0 then angle else 100)
end

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local def = bamen.def
	local iro, iro2 = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local kaku = kakuOf(bamen)
	local soto = ba.hankei - YOHAKU
	-- 炎の上がる点（扇の中の前・右と、上がる時刻）。当たりちょうどの物は扇の全体に、間の物は薙ぐ向きに並べる
	local betsu = def.ShimeBetsu == true
	local ochi = Arashi.ochiOf(ba.jikoku, HI, CHOUDO, if betsu then BETSU_SHIME else SHIME)
	local tenList: { { at: number, mae: number, migi: number } } = {}
	for index, item in ochi do
		local mae, migi = Arashi.ogiTenOf(index, soto, UCHI, kaku * 0.92)
		local hajimari = ba.jikoku[item.ban]
		local tsugi = ba.jikoku[item.ban + 1]
		if item.at > hajimari and tsugi then
			-- 薙ぐ炎: 上がる時刻の順に、扇の端から端へ（回ごとに向きを替える）
			local u = (item.at - hajimari) / ((tsugi - hajimari) * 0.85)
			local muki = if item.ban % 2 == 1 then 1 else -1
			local kakudo = muki * (0.5 - u) * kaku * 0.92
			local r = math.sqrt(mae * mae + migi * migi)
			mae, migi = r * math.cos(kakudo), r * math.sin(kakudo)
		end
		local at = item.at
		if betsu and at >= ba.saigo then
			at += BETSU_JUN * math.sqrt(mae * mae + migi * migi) / soto
		end
		table.insert(tenList, { at = at, mae = mae, migi = migi })
	end
	table.sort(tenList, function(a, b)
		return a.at < b.at
	end)
	local funki = ArashiBuhin.funki(ba, 26, {
		{
			e = ArashiDogu.HONOO_AKA,
			kazu = 2,
			atai = {
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 2),
					NumberSequenceKeypoint.new(0.35, 3.3),
					NumberSequenceKeypoint.new(1, 1.2),
				}),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.1),
					NumberSequenceKeypoint.new(0.6, 0.2),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Lifetime = NumberRange.new(0.4, 0.7),
				Speed = NumberRange.new(4, 9),
				Rotation = NumberRange.new(-15, 15),
				SpreadAngle = Vector2.new(14, 14),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
		{
			kazu = if betsu then 1 else 3,
			atai = {
				Texture = dogu.KIRAMEKI,
				Color = ColorSequence.new(iro2, iro),
				LightEmission = if betsu then BETSU_HIKARI else 1,
				Size = NumberSequence.new(0.6, 0),
				Lifetime = NumberRange.new(0.5, 0.9),
				Speed = NumberRange.new(9, 17),
				SpreadAngle = Vector2.new(40, 40),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
	})
	local nagi = ArashiBuhin.fudaList(ba, ArashiDogu.HONOO_AKA, NAGI, function(index: number): number
		return ({ 1, 3, 4 })[index % 3 + 1]
	end)
	local kitsunebi = ArashiBuhin.fudaList(ba, ArashiDogu.KITSUNE_AKA, KITSUNEBI, function(): number
		return 3
	end)
	local o = ArashiBuhin.fudaList(ba, ArashiDogu.HONOO_AKA, if betsu then 0 else O, function(index: number): number
		return ({ 1, 4 })[index % 2 + 1]
	end)
	local atama = ArashiBuhin.fudaList(ba, ArashiDogu.KITSUNE_AKA, 1, function(): number
		return 1
	end)
	local utsu = ba.jikoku[1]
	local tsugi = 1
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		local mae, migi = mukiOf(bamen.root)
		local function ichiOf(m: number, y: number, s: number): Vector3
			return naka + mae * m + migi * s + Vector3.new(0, y, 0)
		end
		-- 溜めの狐火: 扇の中に灯って浮き、1 回目の当たりで消える
		for index, item in kitsunebi do
			local deru = math.clamp((t - utsu * (0.25 + 0.06 * index)) / 0.3, 0, 1)
			if deru <= 0 or t >= utsu then
				ArashiDogu.fudaWoKakusu(item)
				continue
			end
			local m, s = Arashi.ogiTenOf(index + 40, soto * 0.9, UCHI + 2, kaku * 0.8)
			local y = KITSUNEBI_TAKASA + 0.5 * math.sin(t * 3 + index * 1.9)
			ArashiDogu.fudaWoOku(dogu, item, ichiOf(m, y, s), KITSUNEBI_OKISA, 1 - 0.85 * deru, 0)
		end
		-- 炎の上がる点（操作キャラのすぐ周りは空ける）
		local character = Players.LocalPlayer.Character
		local chara = if character then character:GetPivot().Position else nil
		while tenList[tsugi] and t >= tenList[tsugi].at do
			local item = tenList[tsugi]
			tsugi += 1
			local ichi = ichiOf(item.mae, 0, item.migi)
			local soba = chara and Vector3.new(ichi.X - chara.X, 0, ichi.Z - chara.Z).Magnitude < AKERU
			if t < item.at + 0.25 and not soba then
				funki.deru(ichi, 1, true)
			end
		end
		funki.susumeru()
		-- 薙ぐ炎の列: 当たりから次の当たりまで、扇の端から端へ動く
		local ban = 0
		for index = #ba.jikoku - 1, 1, -1 do
			if t >= ba.jikoku[index] then
				ban = index
				break
			end
		end
		local nagiU = if ban > 0 and t < ba.saigo
			then (t - ba.jikoku[ban]) / ((ba.jikoku[ban + 1] - ba.jikoku[ban]) * 0.85)
			else 2
		for index, item in nagi do
			if nagiU > 1.1 then
				ArashiDogu.fudaWoKakusu(item)
				continue
			end
			local muki = if ban % 2 == 1 then 1 else -1
			local kakudo = muki * (0.5 - math.min(nagiU, 1)) * kaku * 0.92
			local w = (index - 0.5) / NAGI
			local r = UCHI + (soto - UCHI) * w
			local okisa = (NAGI_OKISA[1] + (NAGI_OKISA[2] - NAGI_OKISA[1]) * w) * (0.85 + 0.3 * baratsuki(index, 1))
			ArashiDogu.fudaWoOku(
				dogu,
				item,
				ichiOf(r * math.cos(kakudo), okisa * 0.42, r * math.sin(kakudo)),
				okisa,
				math.clamp((nagiU - 0.85) / 0.25, 0, 1),
				muki * 12
			)
		end
		-- 締め: 将の背に、九本の炎の尾が扇のように開く（真ん中が上、端が横）
		local shime = t - ba.saigo
		local ue = Vector3.new(0, 1, 0)
		for index, item in o do
			local u = (shime - 0.03 * math.abs(index - (O + 1) / 2)) / O_BYO
			if u <= 0 or u >= 1 then
				ArashiDogu.fudaWoKakusu(item)
				continue
			end
			local hiraki = ((index - 1) / math.max(O - 1, 1) - 0.5) * math.rad(150)
			local soto2 = migi * math.sin(hiraki) + ue * math.cos(hiraki)
			local nobi = 1 - (1 - math.min(u / 0.3, 1)) ^ 2
			local okisa = (O_OKISA[1] + (O_OKISA[2] - O_OKISA[1]) * nobi) * (0.9 + 0.2 * baratsuki(index, 2))
			local r = O_HANKEI[1] + (O_HANKEI[2] - O_HANKEI[1]) * nobi
			ArashiDogu.fudaWoOku(
				dogu,
				item,
				naka - mae * 1.5 + Vector3.new(0, 2.5, 0) + soto2 * r,
				okisa,
				ArashiBuhin.toumeiOf(u, 0.12, 0.45),
				ArashiDogu.gamenKakudoOf(soto2)
			)
		end
		-- 締め: 将の背の上に、炎の狐の頭が浮かぶ
		local u = shime / (if betsu then BETSU_ATAMA_BYO else ATAMA_BYO)
		local item = atama[1]
		if item then
			if u <= 0 or u >= 1 then
				ArashiDogu.fudaWoKakusu(item)
			else
				local haba = if betsu then BETSU_ATAMA_OKISA else ATAMA_OKISA
				local okisa = haba[1] + (haba[2] - haba[1]) * (1 - (1 - math.min(u / 0.35, 1)) ^ 3)
				ArashiDogu.fudaWoOku(
					dogu,
					item,
					if betsu then ichiOf(soto * BETSU_ATAMA, okisa * 0.45, 0) else ichiOf(-3, okisa * 0.5 + 4, 0),
					okisa,
					ArashiBuhin.toumeiOf(u, 0.1, 0.4),
					0
				)
			end
		end
	end)
end

return { UkaArashi = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
