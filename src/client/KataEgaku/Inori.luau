--!strict
-- 祈りと代償の見た目（#697。種類 Inori）。祈って大技を呼び、終わりに自分の命を払う型で、出す人の体のまわりだけを描く。当たりは
-- 描かない（人物によらず、ほかの種類に Kasane で重ねて使う）。
--
-- - 溜めの間: 字の書かれた巻物の帯が 2 本、傾きを違えて体のまわりに開いて回り、足もとに筆の輪が広がる。体から命の粒が昇る
-- - 技を呼んでいる間: 帯は回り続け、当たりの時刻と、続けて置く当たりの影が出る時刻ごとに、帯がふくらんで粒が増える。足もとの輪は、
--   近くの当たりの予兆を覆わないように、溜めの終わりで消す
-- - 判定の終わり（Active の終わり。代償 Daisho を払う時刻）: 帯がほどけて地へ落ち、命の粒が一度に散って止まる
-- - 色は型の Enshutsu の Iro（昇る粒の白）と Iro2（足もとの輪と命の紅）。絵は登録済みの物だけ

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 巻物の帯: 傾き（度。1 本ずつ）、回る速さ（ラジアン/秒）、傾きの向きが巡る速さ、幅、絵 1 枚の長さ、真ん中の高さ、開いた半径
local MAKI = { { katamuki = 24, mawaru = 2.6 }, { katamuki = -24, mawaru = -2.1 } }
local MAKI_MEGURU = 0.5
local MAKI_HABA = 1.1
local MAKI_E_NAGASA = 4.4
local MAKI_TAKASA = 3.5
local MAKI_HANKEI = 4.2
-- 帯が開き始める所と開き終わる所（溜めの秒に対する割合）と、開いている間の透明度
local HIRAKU = { 0.2, 0.6 }
local MAKI_TOUMEI = 0.08
-- 技を呼ぶたびにふくらむ幅（スタッド）と、収まる秒
local FUKURAMU = 0.7
local OSAMARU = 0.35
-- 操作キャラの手前に重なる時に透かす割合と、重なりを見る幅
local TEMAE = 0.75
-- 終わりに帯がほどけて落ちる秒と、広がる幅
local HODOKERU = 0.5
local HODOKE_HIROGARI = 2.6
-- 足もとの輪: 広がりきった半径、幅、透明度、溜めの終わりの前に消え始める秒
local WA_HANKEI = 5
local WA_HABA = 1.8
local WA_TOUMEI = 0.15
local WA_KIERU = 0.5
-- 命の粒: 1 秒の数（溜めの始め・溜めの終わり・技を呼ぶ間・呼んだ直後）と、終わりに散る数
local TSUBU = { hajime = 6, tame = 26, aida = 9, yobu = 26 }
local CHIRU = 24

-- 技を呼ぶ時刻（判定と、続けて置く当たりの影。型を出し始めてからの秒）の並び
local function yobuOf(bamen: Bamen): { number }
	local list: { number } = {}
	for _, hit in ActionState.hits(bamen.timeline) do
		if list[#list] ~= hit.at then
			table.insert(list, hit.at)
		end
	end
	local oki = bamen.kata.Oki
	if oki then
		-- Oki の秒は表の秒なので、型の速さで縮んだ分を Active の比で合わせる（bamen.kata の注意）
		local chijimi = bamen.timeline.Active / math.max(bamen.kata.Active, 0.01)
		for ban = 1, oki.Repeat or 1 do
			table.insert(list, bamen.timeline.Startup + ((oki.Delay or 0) + (ban - 1) * (oki.Interval or 0)) * chijimi)
		end
	end
	table.sort(list)
	return list
end

-- 命の粒の元。chiru は終わりに一度に散らす分（墨の切れ端の絵）
local function tsubuOf(dogu: Dogu, dai: BasePart, color: Color3, chiru: boolean): ParticleEmitter
	local tsubu = ArashiDogu.tsubu(dai, {
		Color = ColorSequence.new(color),
		LightEmission = 0.35,
		Size = if chiru then NumberSequence.new(1.5, 0.3) else NumberSequence.new(0.95, 0.2),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.6, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = if chiru then NumberRange.new(0.6, 1.1) else NumberRange.new(0.7, 1.1),
		Speed = if chiru then NumberRange.new(12, 24) else NumberRange.new(5, 9),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = if chiru then Vector2.new(70, 70) else Vector2.new(8, 8),
		Acceleration = if chiru then Vector3.new(0, -26, 0) else Vector3.new(0, 3, 0),
		Drag = if chiru then 1 else 0,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-120, 120),
		Rate = 0,
	}, if chiru then { image = KataKazari.E.CHIGIRE, koma = 2, layout = Enum.ParticleFlipbookLayout.Grid2x2 } else nil)
	if not chiru then
		tsubu.Texture = dogu.KIRAMEKI
	end
	return tsubu
end

local function hajime(dogu: Dogu, bamen: Bamen)
	local ba = ArashiBuhin.ba(dogu, bamen)
	local shiro, beni = dogu.iroOf(bamen.def.Iro), dogu.iroOf(bamen.def.Iro2)
	local yobi = bamen.timeline.Startup
	local owari = yobi + bamen.timeline.Active
	local yobu = yobuOf(bamen)
	local maki: { KataKazari.Wa } = {}
	local wa: KataKazari.Wa? = nil
	local dai: Part? = nil
	local noboru: { ParticleEmitter } = {}
	local chiru: { ParticleEmitter } = {}
	-- 数が少なく、溜めの始めから見せるので、初めのフレームに 1 度に作る
	table.insert(ba.shigoto, function()
		for index in MAKI do
			local obi = KataKazari.wa(dogu, MAKI_HABA, KataKazari.E.KAMI, Color3.new(1, 1, 1), 0)
			for _, beam in obi.beams do
				beam.TextureMode = Enum.TextureMode.Static
				beam.TextureLength = MAKI_E_NAGASA
				beam.LightInfluence = 0.25
			end
			maki[index] = obi
			table.insert(ba.kesuList, obi.dai)
		end
		local made = KataKazari.wa(dogu, WA_HABA, KataKazari.E.OMOI, beni, 0.2, true)
		wa = made
		table.insert(ba.kesuList, made.dai)
		local ashi = ArashiBuhin.oki(ba, Vector3.new(3.6, 0.4, 3.6))
		dai = ashi
		for index, color in { shiro, beni } do
			noboru[index] = tsubuOf(dogu, ashi, color, false)
			chiru[index] = tsubuOf(dogu, ashi, color, true)
		end
	end)
	local chitta = false
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		-- 最後に技を呼んでからの勢い（1 から 0 へ）と、終わりのほどけ（0〜1）
		local ikioi = 0
		for _, at in yobu do
			if t >= at then
				ikioi = 1 - math.clamp((t - at) / OSAMARU, 0, 1)
			end
		end
		local hodoke = math.clamp((t - owari) / HODOKERU, 0, 1)
		local hiraki = math.clamp((t / yobi - HIRAKU[1]) / (HIRAKU[2] - HIRAKU[1]), 0, 1)
		hiraki = 1 - (1 - hiraki) ^ 2
		local toumei = 1
		if hiraki > 0 and hodoke < 1 then
			toumei = 1 - (1 - MAKI_TOUMEI) * math.min(hiraki * 3, 1) * (1 - hodoke)
			toumei = math.max(toumei, TEMAE * dogu.temaeOf(naka, MAKI_HANKEI))
		end
		for index, item in maki do
			local def = MAKI[index]
			-- ほどけた帯は、傾きを失いながら地へ落ちて広がる
			local takasa = MAKI_TAKASA + (0.3 - MAKI_TAKASA) * hodoke ^ 2
			KataKazari.waWoOku(
				item,
				CFrame.new(naka + Vector3.new(0, takasa, 0))
					* CFrame.Angles(0, t * MAKI_MEGURU, 0)
					* CFrame.Angles(0, 0, math.rad(def.katamuki) * (1 - hodoke))
					* CFrame.Angles(0, t * def.mawaru, 0),
				0.8 + (MAKI_HANKEI - 0.8) * hiraki + FUKURAMU * ikioi + HODOKE_HIROGARI * hodoke
			)
			KataKazari.waWoMiseru(item, toumei)
		end
		if wa then
			local usui = math.clamp((yobi - t) / WA_KIERU, 0, 1) * math.clamp(t / 0.3, 0, 1)
			KataKazari.waWoOku(
				wa,
				CFrame.new(naka + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, -t * 1.4, 0),
				1 + (WA_HANKEI - 1) * hiraki
			)
			KataKazari.waWoMiseru(wa, 1 - (1 - WA_TOUMEI) * usui)
		end
		if dai then
			dai.Position = naka + Vector3.new(0, 0.6, 0)
		end
		local kazu = if t >= owari
			then 0
			elseif t < yobi then TSUBU.hajime + (TSUBU.tame - TSUBU.hajime) * t / yobi
			else TSUBU.aida + (TSUBU.yobu - TSUBU.aida) * ikioi
		for _, tsubu in noboru do
			tsubu.Enabled = kazu > 0
			tsubu.Rate = kazu / 2
		end
		if not chitta and t >= owari then
			chitta = true
			for _, tsubu in chiru do
				tsubu:Emit(CHIRU / 2)
			end
		end
	end)
end

return { Inori = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
