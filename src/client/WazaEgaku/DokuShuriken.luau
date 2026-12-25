--!strict
-- 酉花の奥義「毒手裏剣」（Config.Ougi.Timelines.PoisonShuriken。12 方向へ 3 回撒く。#580）の見た目。
-- 案は Codex（gpt-6.3-astra medium）と相談して決めた。主になる動きは「毒を引いて 12 方向へ放射状に走り、3 回目に全周へ毒霧が残る」。
-- 手裏剣のメッシュと飛ぶ向きの残光は NageShurikenController が描く（そのまま）。ここは手裏剣に重ねる毒だけを描く。
--
-- - 撒くたび: 体から 12 方向へ毒液の飛沫が弾け、緑の明かりが灯る
-- - 飛ぶ間: 手裏剣の位置に、飛ぶ向きへ引き伸ばされた粘液の筋（毒の尾）と、こぼれて落ちる滴。通った地面に毒液の飛沫が点々と残る
-- - 端に着いた所: 大きな飛沫と毒の泡
-- - 3 回目（吹き飛ばしの段）: 尾を太くし、通った所に紫の毒霧の粒を置き、端の近くに毒霧の札が膨らんで残る。地面に緑の輪が広がる
-- - 体のそばとカメラの側（手前）は ArashiDogu.herasu と WazaEgakuDogu.kameraGawaOf で減らし、自分の体を隠さない
-- 位置と時刻は ShurikenMitame.nageOf（サーバーと同じ判定の時刻・向き・長さ・速さ）。数・大きさ・秒はこのファイルの頭の定数。
-- 判定・威力・秒には触らない

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ShurikenMitame = require(ReplicatedStorage.Shared.ShurikenMitame)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)
local WazaEgakuDogu = require(script.Parent.Parent.WazaEgakuDogu)

type Bamen = WazaEgakuDogu.Bamen
type Kai = WazaEgakuDogu.Kai
type Fuda = ArashiDogu.Fuda

local narabi = WazaEgakuDogu.narabi
local iroNarabi = WazaEgakuDogu.iroNarabi
local utsu = WazaEgakuDogu.utsu
local UP = Vector3.new(0, 1, 0)

local OUGI = "PoisonShuriken"

-- 粒を出す所の数（12 方向の尾を 1 フレームに出しきる）
local IKE = 18
-- 1 フレームに 1 方向から出す尾の粒（3 回目はこの倍）
local O_KAZU = 1
local O_SAIGO = 3
-- 尾から滴がこぼれる割合（1 フレーム・1 方向あたり）
local SHIZUKU = 0.5
-- 通った地面に飛沫を残す間（スタッド）と、1 か所の粒
local ATO_MA = 7
local ATO_KAZU = 1
-- 端に着いた所の飛沫と泡
local HASHI_SHIBUKI = 2
local HASHI_AWA = 2
-- 撒く瞬間に体から弾ける飛沫（1 方向あたり）
local HANATSU = 2
-- 3 回目に通った所へ置く毒霧の粒（ATO_MA ごと）
local KIRI_TSUBU = 1
-- 3 回目の毒霧の札（方向ごとに 1 枚）。端からの割合、大きさ、膨らむ秒と残る秒
local KIRI_ICHI = { 0.55, 0.9 }
local KIRI_OKISA = { 5, 10 }
local KIRI_HIROGARU = 0.2
local KIRI_BYO = 1.4
-- 撒く瞬間の芯の札（体の後ろ）
local SHIN_OKISA = { 2.5, 6.5 }
local SHIN_BYO = 0.28
-- 最後の撒きの芯（いちばん強い一撃なので、途中の 2 回より大きく長い）
local SHIN_SAIGO_OKISA = { 4, 11 }
local SHIN_SAIGO_BYO = 0.36
local SHIN_USHIRO = 1.4
-- 3 回目の地面の輪
local WA_HABA = 3
local WA_HIROGARU = 0.3
local WA_KIERU = 0.6
-- 明かり
local AKARI = 1.8
local AKARI_HANI = 16
local AKARI_BYO = 0.25
local AKARI_SAIGO = 4
local AKARI_SAIGO_BYO = 0.35
-- カメラの側の割合（自分の技・ほかの人の技）
local KAMERA_GAWA = { 0.05, 0.5 }
-- 最後の撒きが端に着いてから片付けるまで
local OWARI = KIRI_BYO + 0.4

local MIDORI = Color3.fromRGB(175, 245, 80)
local EKI_IRO = iroNarabi({ { 0, { 225, 255, 150 } }, { 0.4, { 175, 245, 80 } }, { 1, { 90, 160, 45 } } })
local SHIBUKI_IRO = iroNarabi({ { 0, { 210, 255, 120 } }, { 1, { 110, 180, 50 } } })
local KIRI_IRO = iroNarabi({ { 0, { 150, 215, 95 } }, { 0.3, { 140, 95, 180 } }, { 1, { 75, 50, 95 } } })
local AWA_IRO = iroNarabi({ { 0, { 185, 250, 90 } }, { 1, { 150, 100, 200 } } })
local KIRI_FUDA_IRO = Color3.fromRGB(150, 115, 185)
local SHIN_IRO = Color3.fromRGB(180, 245, 95)
local AKARI_IRO = Color3.fromRGB(150, 255, 110)

type Kit = {
	dai: Part,
	light: PointLight,
	ike: WazaEgakuDogu.Ike,
	shin: Fuda,
	kiri: { Fuda },
	wa: KataKazari.Wa,
	kai: number,
}

local kits: { [Model]: Kit } = {}
local kaisu = 0

local function kitWoTsukuru(): Kit
	local dogu = WazaEgakuDogu.dogu
	local dai = WazaEgakuDogu.dai("DokuShuriken")
	local light = Instance.new("PointLight")
	light.Color = AKARI_IRO
	light.Range = AKARI_HANI
	light.Brightness = 0
	light.Shadows = false
	light.Parent = dai
	local ike = WazaEgakuDogu.ike(dai, IKE, {
		-- 飛ぶ向きへ引き伸ばされた粘液の筋（絵は右が進む向き）
		o = {
			atai = {
				Color = EKI_IRO,
				Size = narabi({ { 0, 1.4 }, { 0.3, 2.4 }, { 1, 1 } }),
				Transparency = narabi({ { 0, 0.05 }, { 0.5, 0.3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.2, 0.3),
				Speed = NumberRange.new(10, 16),
				Drag = 4,
				SpreadAngle = Vector2.new(4, 4),
				EmissionDirection = Enum.NormalId.Front,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Rotation = NumberRange.new(-90),
				LightEmission = 0.1,
			},
			e = ArashiDogu.DOKU_EKI,
		},
		-- こぼれて落ちる滴
		shizuku = {
			atai = {
				Color = SHIBUKI_IRO,
				Size = narabi({ { 0, 0.55 }, { 1, 0.3 } }),
				Transparency = narabi({ { 0, 0.05 }, { 0.8, 0.2 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.35, 0.55),
				Speed = NumberRange.new(3, 8),
				Acceleration = Vector3.new(0, -60, 0),
				SpreadAngle = Vector2.new(70, 70),
				EmissionDirection = Enum.NormalId.Front,
				Rotation = NumberRange.new(-180, 180),
			},
			e = ArashiDogu.DOKU_SHIBUKI,
		},
		-- 地面の飛沫
		shibuki = {
			atai = {
				Color = SHIBUKI_IRO,
				Size = narabi({ { 0, 1 }, { 0.25, 3 }, { 1, 3.4 } }),
				Transparency = narabi({ { 0, 0.1 }, { 0.5, 0.3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.45, 0.7),
				Speed = NumberRange.new(0.5, 2),
				SpreadAngle = Vector2.new(30, 30),
				EmissionDirection = Enum.NormalId.Front,
				Rotation = NumberRange.new(-180, 180),
			},
			e = ArashiDogu.DOKU_SHIBUKI,
		},
		-- 撒く瞬間に体から弾ける飛沫
		hanatsu = {
			atai = {
				Color = SHIBUKI_IRO,
				Size = narabi({ { 0, 0.8 }, { 0.3, 2.2 }, { 1, 1.4 } }),
				Transparency = narabi({ { 0, 0.05 }, { 0.6, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.22, 0.32),
				Speed = NumberRange.new(28, 40),
				Drag = 7,
				SpreadAngle = Vector2.new(12, 8),
				EmissionDirection = Enum.NormalId.Front,
				Rotation = NumberRange.new(-180, 180),
			},
			e = ArashiDogu.DOKU_SHIBUKI,
		},
		-- 毒の泡
		awa = {
			atai = {
				Color = AWA_IRO,
				Size = narabi({ { 0, 0.6 }, { 0.4, 1.4 }, { 1, 1.6 } }),
				Transparency = narabi({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.95),
				Speed = NumberRange.new(1, 3),
				Acceleration = Vector3.new(0, 2.5, 0),
				SpreadAngle = Vector2.new(40, 40),
				EmissionDirection = Enum.NormalId.Front,
				Rotation = NumberRange.new(-20, 20),
			},
			e = ArashiDogu.DOKU_AWA,
		},
		-- 3 回目に通った所へ残る紫の毒霧
		kiri = {
			atai = {
				Color = KIRI_IRO,
				Size = narabi({ { 0, 2.5 }, { 0.25, 5.5 }, { 1, 7 } }),
				Transparency = narabi({ { 0, 0.6 }, { 0.12, 0.3 }, { 0.6, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1.3, 1.8),
				Speed = NumberRange.new(1, 3),
				Drag = 1,
				Acceleration = Vector3.new(0, 0.8, 0),
				SpreadAngle = Vector2.new(40, 40),
				EmissionDirection = Enum.NormalId.Front,
				Rotation = NumberRange.new(-180, 180),
				RotSpeed = NumberRange.new(-25, 25),
			},
			e = ArashiDogu.BAKUEN,
		},
	})
	local kiri: { Fuda } = {}
	for index = 1, 12 do
		kiri[index] = ArashiDogu.fuda(dai, ArashiDogu.BAKUEN, index, KIRI_FUDA_IRO)
	end
	return {
		dai = dai,
		light = light,
		ike = ike,
		shin = ArashiDogu.fuda(dai, ArashiDogu.DOKU_SHIBUKI, 1, SHIN_IRO),
		kiri = kiri,
		wa = KataKazari.wa(dogu, WA_HABA, KataKazari.E.OMOI, MIDORI, 0.6),
		kai = 0,
	}
end

local function kitOf(character: Model): Kit
	local kit = kits[character]
	if not kit or kit.dai.Parent == nil then
		kit = kitWoTsukuru()
		kits[character] = kit
	end
	return kit
end

local function kitWoKakusu(kit: Kit)
	ArashiDogu.fudaWoKakusu(kit.shin)
	for _, fuda in kit.kiri do
		ArashiDogu.fudaWoKakusu(fuda)
	end
	KataKazari.waWoMiseru(kit.wa, 1)
	kit.light.Brightness = 0
end

local function joken(bamen: Bamen): boolean
	return bamen.action == "Ougi" and bamen.definition.ougi == OUGI
end

-- 1 回の撒き（同じ時刻の手裏剣）
type Nami = {
	at: number,
	saigo: boolean,
	list: { ShurikenMitame.Nage },
	deta: boolean,
	-- 撒いた時の原点と、方向ごとの水平の向き・通った地面の印の数・端に着いたか
	moto: Vector3,
	muki: { Vector3 },
	ato: { number },
	hashi: { boolean },
	-- 3 回目の毒霧の札の点（方向ごと）
	kiriTen: { Vector3 },
	kiriAt: { number },
}

local function hajime(bamen: Bamen): Kai
	local dogu = WazaEgakuDogu.dogu
	local kit = kitOf(bamen.character)
	kaisu += 1
	local kono = kaisu
	kit.kai = kono
	local tasha = if bamen.character == Players.LocalPlayer.Character then 1 else 2
	-- 同じ時刻の手裏剣をまとめる（最後の撒きが吹き飛ばしの段）
	local namiList: { Nami } = {}
	for _, nage in ShurikenMitame.nageOf(bamen.timeline) do
		local nami = namiList[#namiList]
		if not nami or math.abs(nami.at - nage.at) > 1e-3 then
			nami = {
				at = nage.at,
				saigo = false,
				list = {},
				deta = false,
				moto = Vector3.zero,
				muki = {},
				ato = {},
				hashi = {},
				kiriTen = {},
				kiriAt = {},
			}
			table.insert(namiList, nami)
		end
		table.insert(nami.list, nage)
	end
	if #namiList > 0 then
		namiList[#namiList].saigo = true
	end
	local saigoAt = if #namiList > 0 then namiList[#namiList].at else 0
	local tobuByo = 0
	for _, nami in namiList do
		for _, nage in nami.list do
			tobuByo = math.max(tobuByo, ShurikenMitame.jikanOf(nage.length, nage.speed))
		end
	end
	-- 行動が替わった秒（これより後の撒きは出さない。サーバーも投げない）
	local yametaT = math.huge
	local jimen: ((x: number, z: number) -> number)? = nil
	local ashimoto = 0

	local function maku(nami: Nami, root: BasePart)
		nami.deta = true
		ashimoto = WazaEgakuDogu.ashimotoOf(bamen.character, root)
		jimen = ArashiDogu.jimenOf(ashimoto)
		nami.moto = root.Position
		local mae = WazaEgakuDogu.mukiOf(root)
		local camera = workspace.CurrentCamera
		local kara = if camera then nami.moto - camera.CFrame.Position else -mae
		kara = Vector3.new(kara.X, 0, kara.Z)
		local ushiro = if kara.Magnitude > 1e-3 then kara.Unit else Vector3.zero
		kit.dai.Position = nami.moto + ushiro * SHIN_USHIRO
		for index, nage in nami.list do
			local muki = WazaEgakuDogu.katamukeru(mae, math.rad(nage.yaw), 0)
			nami.muki[index] = muki
			nami.ato[index] = 0
			nami.hashi[index] = false
			local saki = nami.moto + muki * 4
			local bai = ArashiDogu.herasu(dogu, saki, 2)
				* WazaEgakuDogu.kameraGawaOf(nami.moto, saki, KAMERA_GAWA[tasha])
			utsu(kit.ike, "hanatsu", nami.moto + muki * 1.2, muki, HANATSU * bai)
			if nami.saigo then
				local u = KIRI_ICHI[1] + (KIRI_ICHI[2] - KIRI_ICHI[1]) * math.random()
				nami.kiriTen[index] = nami.moto + muki * nage.length * u
				nami.kiriAt[index] = nami.at + ShurikenMitame.jikanOf(nage.length * u, nage.speed)
			end
		end
	end

	local function koshin(t: number, root: BasePart): boolean
		if kit.kai ~= kono or kit.dai.Parent == nil then
			return false
		end
		local hikari = 0
		for _, nami in namiList do
			if not nami.deta then
				if t >= nami.at and nami.at < yametaT and t - nami.at < tobuByo then
					maku(nami, root)
				else
					continue
				end
			end
			local s = t - nami.at
			local akari = if nami.saigo then AKARI_SAIGO else AKARI
			hikari = math.max(
				hikari,
				akari * math.clamp(1 - s / (if nami.saigo then AKARI_SAIGO_BYO else AKARI_BYO), 0, 1) ^ 2
			)
			-- 芯の札（体の後ろで弾ける飛沫）
			local shinByo = if nami.saigo then SHIN_SAIGO_BYO else SHIN_BYO
			if s < shinByo then
				local u = s / shinByo
				local haba = if nami.saigo then SHIN_SAIGO_OKISA else SHIN_OKISA
				local okisa = haba[1] + (haba[2] - haba[1]) * (1 - (1 - u) ^ 2)
				ArashiDogu.fudaWoOku(dogu, kit.shin, kit.dai.Position + UP * 0.4, okisa, u ^ 1.5, s * 50 + nami.at * 97)
			end
			local hiku = jimen
			for index, nage in nami.list do
				local muki = nami.muki[index]
				if not muki then
					continue
				end
				local nagasa = nage.length
				local kyori = ShurikenMitame.kyoriOf(nagasa, nage.speed, s)
				local saki = nami.moto + muki * kyori
				local bai = ArashiDogu.herasu(dogu, saki, 2)
					* WazaEgakuDogu.kameraGawaOf(nami.moto, saki, KAMERA_GAWA[tasha])
				if kyori < nagasa then
					-- 尾と滴
					utsu(kit.ike, "o", saki, muki, (if nami.saigo then O_SAIGO else O_KAZU) * bai)
					utsu(kit.ike, "shizuku", saki, (muki + UP * 0.6).Unit, SHIZUKU * bai)
				end
				-- 通った地面の飛沫（3 回目は毒霧も）
				while nami.ato[index] < math.floor(kyori / ATO_MA) do
					nami.ato[index] += 1
					local p = nami.moto + muki * (nami.ato[index] * ATO_MA)
					local y = if hiku then hiku(p.X, p.Z) else ashimoto
					local ichi = Vector3.new(p.X, y + 0.4, p.Z)
					utsu(kit.ike, "shibuki", ichi, UP, ATO_KAZU * bai)
					if nami.saigo then
						utsu(kit.ike, "kiri", ichi + UP * 0.6, UP, KIRI_TSUBU * bai)
					end
				end
				-- 端に着いた所
				if kyori >= nagasa and not nami.hashi[index] then
					nami.hashi[index] = true
					local y = if hiku then hiku(saki.X, saki.Z) else ashimoto
					local ichi = Vector3.new(saki.X, y + 0.5, saki.Z)
					utsu(kit.ike, "shibuki", ichi, UP, HASHI_SHIBUKI * bai)
					utsu(kit.ike, "awa", ichi, UP, HASHI_AWA * bai)
				end
			end
			-- 3 回目の毒霧の札と地面の輪
			if nami.saigo then
				for index, fuda in kit.kiri do
					local ten = nami.kiriTen[index]
					local at = nami.kiriAt[index]
					if not ten or not at then
						ArashiDogu.fudaWoKakusu(fuda)
						continue
					end
					local u = (t - at) / KIRI_BYO
					if u <= 0 or u >= 1 then
						ArashiDogu.fudaWoKakusu(fuda)
						continue
					end
					local hiro = 1 - (1 - math.clamp((t - at) / KIRI_HIROGARU, 0, 1)) ^ 2
					local okisa = KIRI_OKISA[1] + (KIRI_OKISA[2] - KIRI_OKISA[1]) * hiro
					local y = if hiku then hiku(ten.X, ten.Z) else ashimoto
					local ichi = Vector3.new(ten.X, y + okisa * 0.3, ten.Z)
					local gawa = WazaEgakuDogu.kameraGawaOf(nami.moto, ichi, KAMERA_GAWA[tasha])
					local kie = math.clamp((u - 0.45) / 0.55, 0, 1)
					local toumei = 1 - (1 - (0.2 + 0.8 * kie ^ 1.3)) * gawa
					if u < 0.06 then
						toumei = math.max(toumei, 1 - u / 0.06)
					end
					ArashiDogu.fudaWoOku(dogu, fuda, ichi, okisa, toumei, (index * 47) % 360 - 180 + u * 25)
				end
				local w = math.clamp(s / WA_HIROGARU, 0, 1)
				local nagasa = if nami.list[1] then nami.list[1].length else 30
				local y = if hiku then hiku(nami.moto.X, nami.moto.Z) else ashimoto
				KataKazari.waWoOku(
					kit.wa,
					CFrame.new(Vector3.new(nami.moto.X, y + 0.35, nami.moto.Z)),
					1.5 + (nagasa - 1.5) * (1 - (1 - w) ^ 2)
				)
				KataKazari.waWoMiseru(kit.wa, math.clamp(0.1 + s / WA_KIERU, 0, 1))
			end
		end
		kit.light.Brightness = hikari
		if t >= saigoAt + tobuByo + OWARI or (t >= yametaT and t >= saigoAt + tobuByo) then
			kitWoKakusu(kit)
			return false
		end
		-- 行動が替わって、もう撒く物も飛ぶ物も残っていない
		if yametaT < math.huge then
			local nokoru = false
			for _, nami in namiList do
				if nami.deta and (t - nami.at < tobuByo or (nami.saigo and t - nami.at < tobuByo + OWARI)) then
					nokoru = true
				end
			end
			if not nokoru then
				kitWoKakusu(kit)
				return false
			end
		end
		return true
	end

	return {
		koshin = function(t: number, root: BasePart): boolean
			local tsuzuku = koshin(t, root)
			WazaEgakuDogu.susumeru(kit.ike)
			return tsuzuku
		end,
		yameru = function(t: number)
			if kit.kai == kono then
				yametaT = t
			end
		end,
		tsuzukuKara = saigoAt,
	}
end

local function wasureru(character: Model)
	local kit = kits[character]
	if not kit then
		return
	end
	kits[character] = nil
	kit.wa.dai:Destroy()
	kit.dai:Destroy()
end

return { joken = joken, hajime = hajime, wasureru = wasureru } :: WazaEgakuDogu.Egakite
