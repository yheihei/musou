--!strict
-- イズナの飯綱の法・管狐乱舞（IzunaKudagitsune。前の直線。#553）に重ねる見た目。頭上の管狐・手元の閃き・飛ぶ狐火の玉
-- （Mitame の Kitsunebi）は前のまま、直線の中を青白い管狐の群れで埋める。主になる向きは「螺旋を描いて貫く」: 発射のたびに、
-- 狐火の玉と同じ速さで管狐の頭の群れが螺旋に巻きながら直線を走り、通った跡に青い炎が噴き、先で弾ける。
-- 締めは巨大な管狐の頭が直線を駆け抜け、直線の全体が一斉に燃える。溜めの間は、直線の上に狐火が灯って並ぶ（予告と絵の先読み）。
-- 直線の外（横。避ける所）には描かない。判定は壁で止まるので（Saegirareru）、見た目も、サーバーが投げる玉のために書く向きと
-- 届く長さ（ShurikenMitame の KATA_NAGE_MUKI・KATA_NAGE_NAGASA。壁で止めた長さ）までにする。
-- 宇迦（扇を横に払う橙の火）とは、細い一筋を前へ貫く螺旋と、青白い色で分ける

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arashi = require(ReplicatedStorage.Shared.Arashi)
local ShurikenMitame = require(ReplicatedStorage.Shared.ShurikenMitame)
local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local baratsuki = ArashiBuhin.baratsuki

-- 飛ぶ高さ（足もとから）と、手元から前へずらす距離、操作キャラの周りで炎を噴かず筋を薄くする半径と、薄くする割合
local TAKASA = 3
local MAE0 = 1.6
local AKERU = 3.5
local AKERU_RATE = 0.2
-- 1 発に付く管狐の頭の数・螺旋の半径・回る速さ（ラジアン/秒）・頭の間の遅れ（秒）・大きさ
local ATAMA = 4
local RASEN = 1.3
local MAWARU = math.rad(900)
local ATAMA_OKURE = 0.035
local ATAMA_OKISA = 3
-- 螺旋の炎の筋の数（1 発あたり）と毎秒の数
local SUJI = 2
local SUJI_RATE = 110
-- 通った跡に噴く炎の点の数（1 発あたり）と、締めに一斉に噴く数、先で弾ける数
local ATO = 16
local SHIME = 24
local SAKI = 6
-- 溜めの狐火の数・大きさ
local KITSUNEBI = 7
local KITSUNEBI_OKISA = 2.4
-- 締めの大きな頭の大きさ
local OKII = { 5, 11 }

type Hatsu = { at: number, moto: Vector3, muki: Vector3, migi: Vector3, nagasa: number }

-- 体の向き（水平の前と右）
local function mukiOf(root: BasePart): (Vector3, Vector3)
	local look = root.CFrame.LookVector
	local mae = Vector3.new(look.X, 0, look.Z)
	mae = if mae.Magnitude > 1e-3 then mae.Unit else Vector3.new(0, 0, -1)
	return mae, mae:Cross(Vector3.new(0, 1, 0))
end

-- 判定の直線の幅と速さ（無ければ 4 と 70）
local function senOf(bamen: Bamen): (number, number)
	local hit = bamen.kata.Hits[1]
	local width = if hit then hit.Shape.Width else nil
	local speed = if hit then hit.Shape.Speed else nil
	return if width and width > 0 then width else 4, if speed and speed > 0 then speed else 70
end

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local def = bamen.def
	local shiro, ao = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local haba, hayasa = senOf(bamen)
	local hankei = math.min(RASEN, haba / 2 - 0.4)
	local kai = #ba.jikoku
	local hatsu: { Hatsu? } = {}
	local atama: { { ArashiDogu.Fuda } } = {}
	for ban = 1, kai do
		atama[ban] = ArashiBuhin.fudaList(ba, ArashiDogu.KITSUNE_AO, ATAMA, function(): number
			return 1
		end)
	end
	local okii = ArashiBuhin.fudaList(ba, ArashiDogu.KITSUNE_AO, 1, function(): number
		return 1
	end)
	local kitsunebi = ArashiBuhin.fudaList(ba, ArashiDogu.KITSUNE_AO, KITSUNEBI, function(): number
		return 3
	end)
	-- 螺旋の炎の筋（発ごとに SUJI 本。台を螺旋に動かし、粒は世界に残す）
	local suji: { { dai: Part, tsubu: ParticleEmitter } } = {}
	for index = 1, kai * SUJI do
		table.insert(ba.shigoto, function()
			local dai = ArashiBuhin.oki(ba, Vector3.one * 0.3)
			suji[index] = {
				dai = dai,
				tsubu = ArashiDogu.tsubu(dai, {
					Size = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1.8),
						NumberSequenceKeypoint.new(1, 0.4),
					}),
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.1),
						NumberSequenceKeypoint.new(0.6, 0.3),
						NumberSequenceKeypoint.new(1, 1),
					}),
					Lifetime = NumberRange.new(0.25, 0.45),
					Speed = NumberRange.new(0.5, 2),
					SpreadAngle = Vector2.new(180, 180),
					Rotation = NumberRange.new(0, 360),
					Rate = SUJI_RATE,
				}, ArashiDogu.HONOO),
			}
		end)
	end
	local funki = ArashiBuhin.funki(ba, 22, {
		{
			e = ArashiDogu.HONOO,
			kazu = 2,
			atai = {
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1.8),
					NumberSequenceKeypoint.new(0.3, 3),
					NumberSequenceKeypoint.new(1, 0.8),
				}),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.1),
					NumberSequenceKeypoint.new(0.6, 0.25),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Lifetime = NumberRange.new(0.4, 0.75),
				Speed = NumberRange.new(5, 11),
				SpreadAngle = Vector2.new(12, 12),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
		{
			kazu = 3,
			atai = {
				Texture = dogu.KIRAMEKI,
				Color = ColorSequence.new(shiro, ao),
				LightEmission = 1,
				Size = NumberSequence.new(0.5, 0),
				Lifetime = NumberRange.new(0.4, 0.8),
				Speed = NumberRange.new(6, 14),
				SpreadAngle = Vector2.new(50, 50),
				EmissionDirection = Enum.NormalId.Top,
			},
		},
	})
	-- 噴く点（発ごとに、手元からの距離の順。届く時刻は距離 ÷ 速さ）
	type Ten = { ban: number, kyori: number, yoko: number, saki: boolean }
	local tenList: { { Ten } } = {}
	for ban = 1, kai do
		local list: { Ten } = {}
		local kazu = if ban == kai then SHIME else ATO
		for index = 1, kazu do
			local kyori, yoko = Arashi.obiTenOf(index + ban * 31, MAE0 + 1, ba.hankei - 0.5, haba - 1)
			table.insert(list, { ban = ban, kyori = kyori, yoko = yoko, saki = false })
		end
		for index = 1, SAKI do
			table.insert(list, { ban = ban, kyori = math.huge, yoko = (index / SAKI - 0.5) * (haba - 1), saki = true })
		end
		table.sort(list, function(a, b)
			return a.kyori < b.kyori
		end)
		tenList[ban] = list
	end
	local tsugi: { number } = table.create(kai, 1)
	local deteiru: { boolean } = table.create(kai * SUJI, false)
	local rateList: { number } = table.create(kai * SUJI, SUJI_RATE)
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		local mae, migi = mukiOf(bamen.root)
		local character = Players.LocalPlayer.Character
		local chara = if character then character:GetPivot().Position else nil
		local function sobaOf(ichi: Vector3): boolean
			return chara ~= nil and Vector3.new(ichi.X - chara.X, 0, ichi.Z - chara.Z).Magnitude < AKERU
		end
		-- 発射の時に、向きと壁までの長さを決める
		for ban = 1, kai do
			if hatsu[ban] == nil and t >= ba.jikoku[ban] then
				local muki = bamen.model:GetAttribute(ShurikenMitame.KATA_NAGE_MUKI)
				local todoku = bamen.model:GetAttribute(ShurikenMitame.KATA_NAGE_NAGASA)
				local m = if typeof(muki) == "Vector3" and muki.Magnitude > 1e-3 then muki.Unit else mae
				local moto = naka + m * MAE0 + Vector3.new(0, TAKASA, 0)
				local nagasa = math.max((if type(todoku) == "number" then todoku else ba.hankei) - MAE0, 1)
				hatsu[ban] = {
					at = ba.jikoku[ban],
					moto = moto,
					muki = m,
					migi = m:Cross(Vector3.new(0, 1, 0)),
					nagasa = nagasa,
				}
			end
		end
		-- 溜めの狐火: 直線の上に手前から順に灯り、1 発目で消える
		local utsu = ba.jikoku[1]
		for index, item in kitsunebi do
			local deru = math.clamp((t - utsu * (0.3 + 0.07 * index)) / 0.25, 0, 1)
			if deru <= 0 or t >= utsu then
				ArashiDogu.fudaWoKakusu(item)
				continue
			end
			local kyori = MAE0 + 2 + (ba.hankei - MAE0 - 4) * (index - 0.5) / KITSUNEBI
			local ichi = naka
				+ mae * kyori
				+ migi * ((baratsuki(index, 1) - 0.5) * (haba - 1.5))
				+ Vector3.new(0, TAKASA - 0.6 + 0.4 * math.sin(t * 4 + index * 2.1), 0)
			ArashiDogu.fudaWoOku(dogu, item, ichi, KITSUNEBI_OKISA, 1 - 0.8 * deru, 0)
		end
		local dasu: { boolean } = table.create(kai * SUJI, false)
		for ban = 1, kai do
			local h = hatsu[ban]
			if not h then
				for _, item in atama[ban] do
					ArashiDogu.fudaWoKakusu(item)
				end
				continue
			end
			local keika = t - h.at
			local saki = keika * hayasa
			local kakudo = ArashiDogu.gamenKakudoOf(h.muki)
			-- 螺旋の上の位置（手元から kyori、回る位相 isou）
			local function rasenOf(kyori: number, isou: number): Vector3
				local r = hankei * math.min(kyori / 4, 1)
				return h.moto + h.muki * kyori + h.migi * (math.cos(isou) * r) + Vector3.new(0, math.sin(isou) * r, 0)
			end
			-- 管狐の頭: 前の頭ほど大きく、後ろは遅れて付いてくる
			for index, item in atama[ban] do
				local kyori = (keika - (index - 1) * ATAMA_OKURE) * hayasa
				if kyori <= 0 or kyori > h.nagasa + 1 then
					ArashiDogu.fudaWoKakusu(item)
					continue
				end
				local okisa = ATAMA_OKISA * (1 - 0.15 * (index - 1))
				local isou = keika * MAWARU + index * 2.1 + ban
				ArashiDogu.fudaWoOku(
					dogu,
					item,
					rasenOf(math.min(kyori, h.nagasa), isou),
					okisa,
					math.clamp((kyori - h.nagasa + 2) / 3, 0, 1),
					kakudo + 180
				)
			end
			-- 螺旋の炎の筋
			if saki < h.nagasa then
				for jun = 1, SUJI do
					local item = suji[(ban - 1) * SUJI + jun]
					if item then
						item.dai.Position = rasenOf(math.max(saki, 0.1), keika * MAWARU + jun * math.pi)
						dasu[(ban - 1) * SUJI + jun] = true
					end
				end
			end
			-- 通った跡と先に噴く炎
			local list = tenList[ban]
			while list[tsugi[ban]] do
				local item = list[tsugi[ban]]
				local kyori = math.min(item.kyori, h.nagasa)
				if saki < kyori then
					break
				end
				tsugi[ban] += 1
				local ichi = h.moto + h.muki * kyori + h.migi * item.yoko
				if saki < kyori + 0.25 * hayasa and not sobaOf(ichi) then
					funki.deru(ichi, if item.saki then 1.5 else 1, true)
				end
			end
		end
		-- 螺旋の筋の粒は、出す・止めるが変わった時だけ書く
		for index, item in suji do
			if dasu[index] ~= deteiru[index] then
				deteiru[index] = dasu[index]
				item.tsubu.Enabled = dasu[index]
			end
			-- 操作キャラのそばを通る間は、筋を薄くする（体を隠さない）
			local rate = if dasu[index] and sobaOf(item.dai.Position) then SUJI_RATE * AKERU_RATE else SUJI_RATE
			if rate ~= rateList[index] then
				rateList[index] = rate
				item.tsubu.Rate = rate
			end
		end
		funki.susumeru()
		-- 締め: 巨大な管狐の頭が最後の発と一緒に駆け抜ける
		local h = hatsu[kai]
		local item = okii[1]
		if item then
			local kyori = if h then (t - h.at) * hayasa * 0.9 else -1
			if not h or kyori <= 0 or kyori > h.nagasa + 3 then
				ArashiDogu.fudaWoKakusu(item)
			else
				local u = math.clamp(kyori / h.nagasa, 0, 1)
				local okisa = OKII[1] + (OKII[2] - OKII[1]) * math.min(u * 3, 1)
				ArashiDogu.fudaWoOku(
					dogu,
					item,
					h.moto + h.muki * math.min(kyori, h.nagasa) + Vector3.new(0, okisa * 0.2, 0),
					okisa,
					math.clamp((kyori - h.nagasa + 1) / 4, 0, 1),
					0
				)
			end
		end
	end)
end

return { IzunaArashi = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
