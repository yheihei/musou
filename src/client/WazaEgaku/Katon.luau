--!strict
-- 刃の奥義「火遁」（Config.Ougi.Timelines.Katon。#579）の見た目。本人 2026-12-20「奥義の火をもっとリアルめのにして。うかのやつみたいに」。
-- 案は Codex（gpt-6.3-astra medium）と相談して決めた。宇迦の炎（地面から立ち上がる炎の絵。ArashiDogu.HONOO_AKA）と同じ絵柄で、
-- 刃は「手元から高い圧で横へ噴き出した炎が、先で巻いて燃え上がる」流れにする。前は光る玉に組み込みの Fire を付けただけ。
--
-- - 溜め（最初の当たりまで）: 突き出した両手の間に火種が灯って膨らむ
-- - 噴射: 白く飛んだ芯・主の炎（白熱 → 黄 → 橙 → 赤 → 暗い赤）・扇の中で巻き上がる炎（宇迦の炎の絵）を重ねる。主の炎は扇の開きの
--   中へ散らし、上へ持ち上げる。扇の中に薄い黒煙と火の粉。地面に立つ炎の札（低画質で粒が間引かれても炎を残す）
-- - 当たり 6 回のたびに噴射が強まる（芯が太り、炎の数が増え、明かりが脈打つ）。締めの前は噴射を細く絞り、手元が白熱する
-- - 締め（最後の当たり）: 扇の全体が一斉に燃え上がり、縁に炎の柱が 5 本立つ（真ん中が一番高い）。柱は白熱 → 橙 → 暗い赤と冷え、
--   火の粉、黒煙の順に遅れて出る。芯の爆発・地面の衝撃・残る煙は、共通の締めの層（WazaShime。#649）が足す
-- 炎は判定の扇（半径・開き）の中に描く。体の向きは毎フレーム読み直す。数・大きさ・秒はこのファイルの頭の定数

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local WazaEgakuDogu = require(script.Parent.Parent.WazaEgakuDogu)

type Bamen = WazaEgakuDogu.Bamen
type Kai = WazaEgakuDogu.Kai
type Fuda = ArashiDogu.Fuda

local narabi = WazaEgakuDogu.narabi
local iroNarabi = WazaEgakuDogu.iroNarabi
local utsu = WazaEgakuDogu.utsu
local katamukeru = WazaEgakuDogu.katamukeru
local UP = Vector3.new(0, 1, 0)

local OUGI = "Katon"
-- 粒を出す Attachment の数（1 フレームに出せる所の数。出しきれない分は次のフレーム）
local IKE = 14
-- 手元の位置（体の芯から前・上）
local TE_MAE = 1.9
local TE_UE = 0.55
-- 噴射の 1 秒の数（芯・主の炎・巻き上がる炎・煙・火の粉）
local SHIN_RATE = 30
local MAIN_RATE = 45
local MAKI_RATE = 64
local KEMURI_RATE = 7
local HINOKO_RATE = 50
-- 当たり 1 回の脈で足す数（主の炎は 5 方向 × MYAKU_MAIN、芯、巻き上がる炎）
local MYAKU_MAIN = 3
local MYAKU_SHIN = 4
local MYAKU_MAKI = 10
-- 主の炎を散らす開き（判定の扇の開きに掛ける）と、締めの前に絞る秒と割合
local HIRAKI = 0.85
local SHIBORU = 0.25
local SHIBORU_HIRAKI = 0.35
-- 地面に立つ炎の札の数・大きさ・出す間（最初の当たりから）
local CHI_FUDA = 4
local CHI_OKISA = { 2.5, 6 }
local CHI_OKURE = 0.08
-- 締めの炎の柱（扇の中の角度の割合と高さ）、柱の秒、扇の縁からの内側の割合
local HASHIRA_KAKU = { -0.4, -0.2, 0, 0.2, 0.4 }
local HASHIRA_TAKASA = { 9, 13, 17, 13, 9 }
local HASHIRA_BYO = 0.6
local HASHIRA_UCHI = 0.82
-- 柱の色（出てからの割合と、絵に掛ける色）と、根元の炎の大きさ（柱の高さの割合）
local HASHIRA_IRO = {
	{ 0.3, Color3.new(1, 1, 1) },
	{ 0.6, Color3.fromRGB(255, 160, 84) },
	{ 1, Color3.fromRGB(120, 40, 25) },
}
local HASHIRA_NE = 0.86
-- 締めで一斉に燃え上がる炎・主の炎・火の粉・煙の数
local SHIME_MAKI = 44
local SHIME_MAIN = 30
local SHIME_HINOKO = 60
local SHIME_KEMURI = 6
-- 締めの火の粉と煙を、燃え上がりから遅らせる秒
local SHIME_HINOKO_OKURE = 0.04
local SHIME_KEMURI_OKURE = 0.12
-- 明かり（ふだん・脈・締め、届く距離）と、締めの後に残る秒
local AKARI = 1.8
local AKARI_MYAKU = 1.2
local AKARI_SHIME = 6
local AKARI_HANI = 16
-- 締めの直前に噴射を弱める秒と残す割合（締めの燃え上がりとの落差）
local TAME_MAE = 0.15
local TAME_NOKOSU = 0.3
local NOKORI = 1.3
-- 炎の札のコマを替える間（秒）
local YURAGI = 0.07

local AKARI_IRO = Color3.fromRGB(255, 150, 60)

type Kit = {
	dai: Part,
	te: Attachment,
	light: PointLight,
	-- 粒の元の束（shin・main・maki・kemuri・hinoko・hinokoShime）
	ike: WazaEgakuDogu.Ike,
	teFuda: Fuda,
	chiFuda: { Fuda },
	hashira: { { hi: Fuda, ne: Fuda } },
	kai: number,
}

local kits: { [Model]: Kit } = {}
local kaisu = 0

local function kitWoTsukuru(): Kit
	local dogu = WazaEgakuDogu.dogu
	local dai = WazaEgakuDogu.dai("Katon")
	local te = Instance.new("Attachment")
	te.Parent = dai
	local light = Instance.new("PointLight")
	light.Color = AKARI_IRO
	light.Range = AKARI_HANI
	light.Brightness = 0
	light.Shadows = false
	light.Parent = te
	local ike = WazaEgakuDogu.ike(dai, IKE, {
		shin = {
			atai = {
				Color = iroNarabi({ { 0, { 255, 253, 224 } }, { 1, { 255, 232, 135 } } }),
				Size = narabi({ { 0, 0.6 }, { 0.3, 1.8 }, { 1, 0.2 } }),
				Transparency = narabi({ { 0, 0.3 }, { 0.2, 0.05 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.1, 0.16),
				Speed = NumberRange.new(65, 85),
				Drag = 0.5,
				Acceleration = Vector3.new(0, 3, 0),
				SpreadAngle = Vector2.new(3, 3),
				EmissionDirection = Enum.NormalId.Front,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				LightEmission = 0.85,
			},
			e = ArashiDogu.KATON,
		},
		main = {
			atai = {
				Color = iroNarabi({
					{ 0, { 255, 253, 224 } },
					{ 0.18, { 255, 232, 135 } },
					{ 0.45, { 255, 155, 39 } },
					{ 0.75, { 233, 67, 18 } },
					{ 1, { 114, 36, 20 } },
				}),
				Size = narabi({ { 0, 1 }, { 0.25, 3.6 }, { 0.7, 3.2 }, { 1, 1.2 } }),
				Transparency = narabi({ { 0, 0.25 }, { 0.15, 0.03 }, { 0.6, 0.2 }, { 0.85, 0.55 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.26, 0.36),
				Speed = NumberRange.new(45, 62),
				Drag = 1.5,
				Acceleration = Vector3.new(0, 18, 0),
				SpreadAngle = Vector2.new(4, 4),
				EmissionDirection = Enum.NormalId.Front,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Rotation = NumberRange.new(-20, 20),
				LightEmission = 0.35,
			},
			e = ArashiDogu.KATON,
		},
		maki = {
			atai = {
				Size = narabi({ { 0, 2.2 }, { 0.35, 4.6 }, { 1, 1.2 } }),
				Transparency = narabi({ { 0, 0.15 }, { 0.6, 0.25 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.3, 0.45),
				Speed = NumberRange.new(3, 8),
				Acceleration = Vector3.new(0, 5, 0),
				SpreadAngle = Vector2.new(22, 22),
				EmissionDirection = Enum.NormalId.Front,
				Rotation = NumberRange.new(-15, 15),
				LightEmission = 0.2,
			},
			e = ArashiDogu.HONOO_AKA,
		},
		kemuri = {
			atai = {
				Color = iroNarabi({ { 0, { 110, 92, 82 } }, { 1, { 70, 62, 60 } } }),
				Size = narabi({ { 0, 3 }, { 1, 7 } }),
				Transparency = narabi({ { 0, 1 }, { 0.15, 0.7 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.8, 1.2),
				Speed = NumberRange.new(4, 8),
				SpreadAngle = Vector2.new(20, 20),
				EmissionDirection = Enum.NormalId.Front,
				Rotation = NumberRange.new(-180, 180),
				RotSpeed = NumberRange.new(-30, 30),
			},
			e = ArashiDogu.BAKUEN,
		},
		hinoko = {
			atai = {
				Texture = dogu.KIRAMEKI,
				Color = iroNarabi({ { 0, { 255, 236, 160 } }, { 1, { 255, 110, 30 } } }),
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.16, 0.08),
					NumberSequenceKeypoint.new(1, 0),
				}),
				Lifetime = NumberRange.new(0.5, 1),
				Speed = NumberRange.new(10, 25),
				Drag = 1,
				Acceleration = Vector3.new(0, 8, 0),
				SpreadAngle = Vector2.new(35, 35),
				EmissionDirection = Enum.NormalId.Front,
				LightEmission = 1,
			},
		},
		hinokoShime = {
			atai = {
				Texture = dogu.KIRAMEKI,
				Color = iroNarabi({ { 0, { 255, 236, 160 } }, { 1, { 255, 110, 30 } } }),
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.5, 0.2),
					NumberSequenceKeypoint.new(1, 0),
				}),
				-- 飛ぶ向きへ伸ばす（VelocityParallel では負の値が縦に伸びる）
				Squash = NumberSequence.new(-1.2),
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Lifetime = NumberRange.new(0.5, 1),
				Speed = NumberRange.new(25, 45),
				Drag = 1,
				Acceleration = Vector3.new(0, 8, 0),
				SpreadAngle = Vector2.new(35, 35),
				EmissionDirection = Enum.NormalId.Front,
				LightEmission = 1,
			},
		},
	})
	local chiFuda: { Fuda } = {}
	for index = 1, CHI_FUDA do
		chiFuda[index] = ArashiDogu.fuda(dai, ArashiDogu.KATON, index, Color3.new(1, 1, 1))
	end
	local hashira: { { hi: Fuda, ne: Fuda } } = {}
	for index = 1, #HASHIRA_KAKU do
		hashira[index] = {
			hi = ArashiDogu.fuda(dai, ArashiDogu.KATON, index, Color3.new(1, 1, 1)),
			ne = ArashiDogu.fuda(dai, ArashiDogu.HONOO_AKA, 4, Color3.new(1, 1, 1)),
		}
	end
	return {
		dai = dai,
		te = te,
		light = light,
		ike = ike,
		teFuda = ArashiDogu.fuda(dai, ArashiDogu.BAKUHATSU, 2, Color3.new(1, 1, 1)),
		chiFuda = chiFuda,
		hashira = hashira,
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
	ArashiDogu.fudaWoKakusu(kit.teFuda)
	for _, fuda in kit.chiFuda do
		ArashiDogu.fudaWoKakusu(fuda)
	end
	for _, item in kit.hashira do
		ArashiDogu.fudaWoKakusu(item.hi)
		ArashiDogu.fudaWoKakusu(item.ne)
	end
	kit.light.Brightness = 0
end

-- 締めの柱の色（u は出てからの割合）
local function hashiraIroOf(u: number): Color3
	local mae = HASHIRA_IRO[1]
	for _, tsugi in HASHIRA_IRO do
		if u <= tsugi[1] then
			local haba = tsugi[1] - mae[1]
			return if haba > 0 then mae[2]:Lerp(tsugi[2], (u - mae[1]) / haba) else tsugi[2]
		end
		mae = tsugi
	end
	return mae[2]
end

-- 1 秒 rate の数を、この dt の間に出す数（端数は確率）
local function kazuOf(rate: number, dt: number): number
	local x = rate * dt
	local n = math.floor(x)
	return if math.random() < x - n then n + 1 else n
end

local function joken(bamen: Bamen): boolean
	return bamen.action == "Ougi" and bamen.definition.ougi == OUGI
end

local function hajime(bamen: Bamen): Kai
	local dogu = WazaEgakuDogu.dogu
	local kit = kitOf(bamen.character)
	kaisu += 1
	local kono = kaisu
	kit.kai = kono
	local hits = ActionState.hits(bamen.timeline)
	local first = hits[1]
	local last = hits[#hits]
	local ts = if first then first.at else 0.25
	local shime = if last then last.at else ts + 1
	local hankei = if first then first.hit.Shape.Radius or 16 else 16
	local kaku = math.rad(if first then first.hit.Shape.Angle or 90 else 90)
	local hankei2 = if last then last.hit.Shape.Radius or hankei else hankei
	local kaku2 = math.rad(if last then last.hit.Shape.Angle or 100 else 100)
	-- 脈を打つ当たりの時刻（締めを除く）
	local myaku: { number } = {}
	for index, scheduled in hits do
		if index < #hits then
			table.insert(myaku, scheduled.at)
		end
	end
	local tsugiMyaku = 1
	local myakuAt = -1
	local maeT = 0
	local yameta = false
	local shimeta, shimeHinoko, shimeKemuri = false, false, false
	local jimen = ArashiDogu.jimenOf(WazaEgakuDogu.ashimotoOf(bamen.character, bamen.root))
	-- 地面に立つ炎の札の場所（扇の中の角度の割合と距離の割合）と、締めの柱の地面の位置
	local chiTen: { { kaku: number, r: number, ban: number } } = {}
	for index = 1, CHI_FUDA do
		table.insert(chiTen, {
			kaku = ((index - 0.5) / CHI_FUDA - 0.5) * 0.8 + (math.random() - 0.5) * 0.08,
			r = 0.45 + 0.45 * ((index * 7) % CHI_FUDA) / CHI_FUDA,
			ban = math.random(1, 4),
		})
	end
	local hashiraTen: { Vector3 } = {}

	-- 扇の中の点（角度の割合 a は -0.5〜0.5、距離 r はスタッド）の地面
	local function ogiTen(root: BasePart, a: number, r: number, k: number): Vector3
		local mae = WazaEgakuDogu.mukiOf(root)
		local muki = katamukeru(mae, a * k, 0)
		local p = root.Position + muki * r
		return Vector3.new(p.X, jimen(p.X, p.Z), p.Z)
	end

	local function makiWoDasu(
		root: BasePart,
		kazu: number,
		r0: number,
		r1: number,
		k: number,
		hankeiNi: number,
		hitotsu: number?
	)
		for _ = 1, kazu do
			local a = math.random() - 0.5
			local r = hankeiNi * (r0 + (r1 - r0) * math.sqrt(math.random()))
			local ichi = ogiTen(root, a * 0.9, r, k) + UP * 0.6
			utsu(kit.ike, "maki", ichi, UP, (hitotsu or 1) * ArashiDogu.herasu(dogu, ichi, 3))
		end
	end

	local function koshin(t: number, root: BasePart): boolean
		local dt = math.clamp(t - maeT, 0, 0.1)
		maeT = t
		if kit.kai ~= kono or kit.dai.Parent == nil then
			return false
		end
		local mae = WazaEgakuDogu.mukiOf(root)
		local te = root.Position + mae * TE_MAE + UP * TE_UE
		kit.te.WorldPosition = te
		local fuku = not yameta and t >= ts - 0.08 and t < shime + 0.05
		-- 脈（当たりの時刻を過ぎたら 1 回）
		local myakuNow = false
		while myaku[tsugiMyaku] and t >= myaku[tsugiMyaku] do
			tsugiMyaku += 1
			myakuNow = not yameta and t - myaku[tsugiMyaku - 1] < 0.1
			myakuAt = t
		end
		-- 締めの前は噴射を細く絞る
		local shibori = 1 - (1 - SHIBORU_HIRAKI) * math.clamp((t - (shime - SHIBORU)) / SHIBORU, 0, 1)
		local nobi = math.clamp((t - ts + 0.15) / 0.3, 0.25, 1)
		if fuku then
			local yowa = if t >= shime - TAME_MAE then TAME_NOKOSU else 1
			-- 芯と主の炎
			for _ = 1, kazuOf(SHIN_RATE * (2 - shibori) * yowa, dt) do
				utsu(
					kit.ike,
					"shin",
					te,
					katamukeru(mae, math.rad((math.random() - 0.5) * 16), math.rad(-2 + math.random() * 6)),
					1
				)
			end
			for _ = 1, kazuOf(MAIN_RATE * (1.6 - 0.6 * shibori) * yowa, dt) do
				local a = (math.random() - 0.5) * kaku * HIRAKI * shibori
				utsu(kit.ike, "main", te, katamukeru(mae, a, math.rad(-3 + math.random() * 9)), 1)
			end
			makiWoDasu(root, kazuOf(MAKI_RATE * yowa, dt), 0.45 * nobi, nobi, kaku, hankei)
			for _ = 1, kazuOf(KEMURI_RATE, dt) do
				local ichi = ogiTen(root, (math.random() - 0.5) * 0.8, hankei * (0.6 + 0.4 * math.random()), kaku)
				utsu(kit.ike, "kemuri", ichi + UP * 3, UP, ArashiDogu.herasu(dogu, ichi, 4))
			end
			for _ = 1, kazuOf(HINOKO_RATE, dt) do
				local ichi = ogiTen(root, (math.random() - 0.5) * 0.9, hankei * (0.3 + 0.7 * math.random()), kaku)
				utsu(kit.ike, "hinoko", ichi + UP, UP, 1)
			end
		elseif not yameta and t < ts then
			-- 溜め: 手元へ火の粉
			for _ = 1, kazuOf(40, dt) do
				local soto = katamukeru(mae, math.random() * math.pi * 2, math.rad(math.random() * 70))
				utsu(kit.ike, "hinoko", te + soto * 2.5, -soto, 1)
			end
		end
		if myakuNow then
			for _, a in { -0.4, -0.2, 0, 0.2, 0.4 } do
				utsu(kit.ike, "main", te, katamukeru(mae, a * kaku * shibori, math.rad(math.random() * 6)), MYAKU_MAIN)
			end
			utsu(kit.ike, "shin", te, mae, MYAKU_SHIN)
			makiWoDasu(root, MYAKU_MAKI // 2, 0.5, 1, kaku, hankei, 2)
		end
		-- 締め: 扇の全体が一斉に燃え上がり、縁に柱が立つ
		if not shimeta and not yameta and t >= shime then
			shimeta = true
			-- 1 か所に数個ずつ出す（1 フレームに出せる所の数 IKE に収める）
			makiWoDasu(root, SHIME_MAKI // 3, 0.25, 1, kaku2, hankei2, 3)
			for index = 1, 6 do
				local a = ((index - 0.5) / 6 - 0.5) * kaku2 * 0.9
				utsu(kit.ike, "main", te, katamukeru(mae, a, math.rad(math.random() * 12)), SHIME_MAIN / 6)
			end
			for index, a in HASHIRA_KAKU do
				hashiraTen[index] = ogiTen(root, a, hankei2 * HASHIRA_UCHI, kaku2)
			end
		end
		if shimeta and not yameta and not shimeHinoko and t >= shime + SHIME_HINOKO_OKURE then
			shimeHinoko = true
			for _ = 1, 10 do
				local ichi = ogiTen(root, (math.random() - 0.5) * 0.9, hankei2 * (0.4 + 0.6 * math.random()), kaku2)
				utsu(kit.ike, "hinokoShime", ichi + UP, katamukeru(mae, 0, math.rad(70)), SHIME_HINOKO / 10)
			end
		end
		if shimeta and not yameta and not shimeKemuri and t >= shime + SHIME_KEMURI_OKURE then
			shimeKemuri = true
			for _ = 1, 6 do
				local ichi = ogiTen(root, (math.random() - 0.5) * 0.9, hankei2 * (0.5 + 0.5 * math.random()), kaku2)
				utsu(kit.ike, "kemuri", ichi + UP * 4, UP, SHIME_KEMURI / 6 * ArashiDogu.herasu(dogu, ichi, 4))
			end
		end
		-- 手元の火種
		local te2 = te - mae * 0.4
		if not yameta and t < shime + 0.12 then
			local u = math.clamp(t / math.max(ts, 0.05), 0, 1)
			local myakuU = math.clamp(1 - (t - myakuAt) / 0.08, 0, 1)
			local shiro = 1 - shibori
			local okisa = (0.8 + 1.8 * u) * (1 + 0.35 * myakuU + 0.6 * shiro) * (0.92 + 0.16 * math.random())
			ArashiDogu.fudaWoOku(dogu, kit.teFuda, te2, okisa, 0.1, math.random() * 360, true)
		else
			ArashiDogu.fudaWoKakusu(kit.teFuda)
		end
		-- 地面に立つ炎の札（最初の当たりから順に灯り、締めの後に消える）
		local koma = math.floor(t / YURAGI)
		for index, ten in chiTen do
			local fuda = kit.chiFuda[index]
			local deru = t - (ts + (index - 1) * CHI_OKURE)
			local kieru = t - (shime + 0.25)
			if yameta or deru <= 0 or kieru > 0.3 then
				ArashiDogu.fudaWoKakusu(fuda)
				continue
			end
			local u = math.clamp(deru / 0.12, 0, 1)
			local okisa = (CHI_OKISA[1] + (CHI_OKISA[2] - CHI_OKISA[1]) * ten.r)
				* u
				* (0.9 + 0.2 * math.sin(t * 17 + index * 2.3))
			local ichi = ogiTen(root, ten.kaku, hankei * ten.r, kaku)
			ArashiDogu.komaWoKaeru(fuda.label, ArashiDogu.KATON, ten.ban + koma + index)
			ArashiDogu.fudaWoOku(
				dogu,
				fuda,
				ichi + UP * okisa * 0.42,
				okisa,
				0.12 + 0.88 * math.clamp(kieru / 0.3, 0, 1),
				math.sin(t * 9 + index * 1.9) * 18
			)
		end
		-- 締めの柱
		local s = t - shime
		for index, item in kit.hashira do
			local ten = hashiraTen[index]
			local u = (s - math.abs(index - 3) * 0.03) / HASHIRA_BYO
			if not ten or u <= 0 or u >= 1 then
				ArashiDogu.fudaWoKakusu(item.hi)
				ArashiDogu.fudaWoKakusu(item.ne)
				continue
			end
			local takasa = HASHIRA_TAKASA[index] * (0.35 + 0.65 * (1 - (1 - math.min(u / 0.18, 1)) ^ 2))
			local toumei = if u < 0.55 then 0.05 else 0.05 + 0.95 * ((u - 0.55) / 0.45) ^ 1.2
			local yure = math.sin(t * 13 + index * 1.7) * 4
			ArashiDogu.komaWoKaeru(item.hi.label, ArashiDogu.KATON, koma + index)
			ArashiDogu.fudaWoOku(dogu, item.hi, ten + UP * takasa * 0.46, takasa, toumei, yure)
			ArashiDogu.fudaWoOku(dogu, item.ne, ten + UP * takasa * 0.3, takasa * HASHIRA_NE, toumei, -yure)
			local iro = hashiraIroOf(u)
			item.hi.label.ImageColor3 = iro
			item.ne.label.ImageColor3 = iro
		end
		-- 明かり
		local myakuU = math.clamp(1 - (t - myakuAt) / 0.1, 0, 1)
		local akari = 0
		if not yameta and t >= ts - 0.1 and t < shime then
			akari = AKARI * (0.85 + 0.3 * math.random()) + AKARI_MYAKU * myakuU
		elseif not yameta and s >= 0 then
			akari = AKARI_SHIME * math.clamp(1 - s / 0.6, 0, 1) ^ 2
		end
		kit.light.Brightness = akari
		if s >= NOKORI or (yameta and t >= shime) then
			kitWoKakusu(kit)
			return false
		end
		return true
	end

	return {
		koshin = function(t: number, root: BasePart): boolean
			local tsuzuku = koshin(t, root)
			WazaEgakuDogu.susumeru(kit.ike)
			return tsuzuku
		end,
		yameru = function()
			yameta = true
			if kit.kai == kono then
				kitWoKakusu(kit)
			end
		end,
		tsuzukuKara = shime,
	}
end

local function wasureru(character: Model)
	local kit = kits[character]
	if kit then
		kits[character] = nil
		kit.dai:Destroy()
	end
end

return { joken = joken, hajime = hajime, wasureru = wasureru } :: WazaEgakuDogu.Egakite
