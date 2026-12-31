--!strict
-- 花の渦（#696。種類 HanaUzu）。自分のまわりを回る、中の空いた輪の当たりの見た目。人物によらず、型の判定のうち「中の空いた輪
-- （Ring の Inner が 0 より大きい）」だけを描く。中の空いていない輪は受け持たないので、ほかの種類（TogeBana など）と 1 つの型に
-- 重ねられる（Kind と Kasane。令の #697）。
--
-- - 渦は判定の Inner から Radius までの間だけで回る。渦の目（Inner の内側）には花も帯も出さず、縁に白金の細い輪を地面に寝かせて、
--   ここが花の無い地面だと見せる。輪は、当たらない所（体の半径 1.5 を引いた所）の縁に置く
-- - 予兆の間（判定の YochoMae）は薄くゆっくり回り、当たりの時刻ごとに帯が光って、目の縁から外へ花の輪が走る
-- - 花は山吹・白・紅（咲耶の桃色の桜と見分ける）。色はこの描き手の値で、型の Enshutsu の Iro は読まない
-- - 回る向きは、上から見て反時計回り（結の舞う向き。Ugoki の YuiRanbu）
-- - 粒は、輪の上を回る台（目の外）から後ろへたなびかせる。円いっぱいに湧く筒（ArashiBuhin.uzu）は、目の中にも出るので使わない

local ArashiBuhin = require(script.Parent.Parent.ArashiBuhin)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

local baratsuki = ArashiBuhin.baratsuki

local YAMABUKI = Color3.fromRGB(255, 196, 62)
local SHIRO = Color3.fromRGB(255, 250, 238)
local BENI = Color3.fromRGB(226, 62, 78)
local HAKKIN = Color3.fromRGB(255, 240, 196)
local IRO = { YAMABUKI, SHIRO, BENI }
-- 帯: 目の縁から外の縁までの割合、足もとからの高さ、帯の高さ、回る速さ（度/秒）、色
local OBI = {
	{ wari = 0.12, takasa = 2.6, haba = 1.7, hayasa = 330, iro = SHIRO },
	{ wari = 0.42, takasa = 3.6, haba = 2.4, hayasa = 250, iro = YAMABUKI },
	{ wari = 0.8, takasa = 3, haba = 2.8, hayasa = 185, iro = BENI },
}
-- 帯の透明度: 予兆の始め・予兆の終わり・当たりの間・当たった瞬間
local OBI_TOUMEI = { hajime = 0.95, tame = 0.62, mawaru = 0.42, hikaru = 0.05 }
-- 花びらの台: 目の縁から外の縁までの割合、数、1 台の毎秒の数、花びらの大きさ
local DAI = {
	{ wari = 0.16, kazu = 3, rate = 16, okisa = 0.9 },
	{ wari = 0.5, kazu = 3, rate = 20, okisa = 1.15 },
	{ wari = 0.86, kazu = 3, rate = 22, okisa = 1.35 },
}
-- 予兆の間の花びらの数の割合
local TAME_RATE = 0.4
-- 大きな花の札の数と大きさ、浮く高さ
local HANA = 9
local HANA_OKISA = 2.6
local HANA_TAKASA = { 2.6, 5.4 }
-- 当たりの光の抜ける秒と、外へ走る輪の届く秒・抜ける秒
local HIKARU = 0.3
local HASHIRU = 0.16
local NUKERU = 0.2
-- 体の半径（目の縁の輪を、当たらない所の縁に置く）
local KARADA = 1.5
-- 型の終わりに渦がほどける秒
local HODOKERU = 0.35
-- 目の縁の輪が出始める、予兆の前の秒。ほかの当たりの後に続く型（令の #697）では、ここまで何も出さない（渦の前の当たりは目の中にも
-- 届くので、早く出すと、そこを当たらない所と見せてしまう）
local MAE_BURE = 0.6

-- 受け持つ判定（中の空いた輪）の、内と外の半径と、当たる時刻の並び、予兆の出る時刻。無ければ nil
local function waOf(bamen: Bamen): { uchi: number, soto: number, jikoku: { number }, deru: number }?
	local uchi, soto = math.huge, 0
	local deru = math.huge
	local jikoku: { number } = {}
	for _, hit in bamen.timeline.Hits or {} do
		local shape = hit.Shape
		local inner = shape.Inner or 0
		if shape.Kind ~= "Ring" or inner <= 0 then
			continue
		end
		uchi = math.min(uchi, inner)
		soto = math.max(soto, shape.Radius or 0)
		local at = bamen.timeline.Startup + (hit.Delay or 0)
		deru = math.min(deru, math.max(at - (hit.YochoMae or bamen.timeline.Startup), 0))
		for kai = 1, hit.Repeat or 1 do
			table.insert(jikoku, at + (kai - 1) * (hit.Interval or 0))
		end
	end
	if #jikoku == 0 or soto <= uchi then
		return nil
	end
	table.sort(jikoku)
	return { uchi = uchi, soto = soto, jikoku = jikoku, deru = deru }
end

type Dai = { dai: Part, tsubu: { ParticleEmitter }, hankei: number, kaku: number, hayasa: number, rate: number }

local function hajime(dogu: Dogu, bamen: Bamen)
	local wa = waOf(bamen)
	if not wa then
		return
	end
	local ba = ArashiBuhin.ba(dogu, bamen)
	local haba = wa.soto - wa.uchi
	local hajimari = wa.jikoku[1]
	local owari = wa.jikoku[#wa.jikoku]
	-- 目の縁の輪（地面に寝かせる）と、回る帯、当たりの輪
	local me: KataKazari.Wa? = nil
	local hashiri: KataKazari.Wa? = nil
	local obi: { KataKazari.Wa } = {}
	table.insert(ba.shigoto, function()
		local item = KataKazari.wa(dogu, 0.7, KataKazari.E.KASURE, HAKKIN, 0.7, true)
		me = item
		table.insert(ba.kesuList, item.dai)
	end)
	for index, item in OBI do
		table.insert(ba.shigoto, function()
			local made = KataKazari.wa(dogu, item.haba, KataKazari.E.HITO_OMOI, item.iro, 0.35)
			obi[index] = made
			table.insert(ba.kesuList, made.dai)
		end)
	end
	table.insert(ba.shigoto, function()
		local item = KataKazari.wa(dogu, 3.2, KataKazari.E.HITO, SHIRO, 0.6)
		hashiri = item
		table.insert(ba.kesuList, item.dai)
	end)
	-- 輪の上を回る、花びらの台
	local daiList: { Dai } = {}
	for index, item in DAI do
		for ban = 1, item.kazu do
			table.insert(ba.shigoto, function()
				local part = ArashiBuhin.oki(ba, Vector3.new(haba * 0.24, 3.4, 2))
				local tsubu: { ParticleEmitter } = {}
				for shu, iro in { IRO[(index + ban) % #IRO + 1], IRO[(index + ban + 1) % #IRO + 1] } do
					tsubu[shu] = ArashiDogu.tsubu(part, {
						Color = ColorSequence.new(iro),
						Size = NumberSequence.new({
							NumberSequenceKeypoint.new(0, item.okisa * 0.4),
							NumberSequenceKeypoint.new(0.2, item.okisa),
							NumberSequenceKeypoint.new(1, item.okisa * 0.7),
						}),
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 0.1),
							NumberSequenceKeypoint.new(0.7, 0.05),
							NumberSequenceKeypoint.new(1, 1),
						}),
						Lifetime = NumberRange.new(0.5, 0.85),
						Speed = NumberRange.new(9, 17),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(14, 14),
						Rotation = NumberRange.new(0, 360),
						RotSpeed = NumberRange.new(-240, 240),
						Rate = 0,
					}, ArashiDogu.HANABIRA)
				end
				table.insert(daiList, {
					dai = part,
					tsubu = tsubu,
					hankei = wa.uchi + haba * item.wari,
					kaku = (ban + index * 0.31) / item.kazu * math.pi * 2,
					hayasa = math.rad(OBI[index].hayasa) * 0.7,
					rate = item.rate / 2,
				})
			end)
		end
	end
	local hana = ArashiBuhin.fudaList(ba, ArashiDogu.HANABIRA, HANA, function(): number
		return 4
	end, function(index: number): Color3
		return IRO[index % #IRO + 1]
	end)
	local shimeta = false
	-- 渦の見た目の始まり。回る角度と濃さは、ここからの秒で決める（型の始めの方で予兆が出る型では 0 で、t のまま）
	local deHajime = math.max(wa.deru - MAE_BURE, 0)
	ArashiBuhin.hajimeru(ba, function(t: number, naka: Vector3)
		if t < deHajime then
			return
		end
		-- 予兆の進み（0〜1）と、終わりのほどけ（0〜1）、最後に当たってからの秒
		local tame = math.clamp((t - wa.deru) / math.max(hajimari - wa.deru, 0.05), 0, 1)
		local hodoke = math.clamp((t - owari - 0.1) / HODOKERU, 0, 1)
		local mieru = t >= wa.deru and hodoke < 1
		local mae: number? = nil
		for _, at in wa.jikoku do
			if t >= at then
				mae = t - at
			end
		end
		local hikari = if mae then 1 - math.clamp(mae / HIKARU, 0, 1) else 0
		if me then
			-- 花の無い地面の印。予兆の前からはっきり見せ、ゆっくり息をする
			local koi = if t < wa.deru then (t - deHajime) / math.max(wa.deru - deHajime, 0.05) else 1
			KataKazari.waWoOku(
				me,
				CFrame.new(naka + Vector3.new(0, 0.22, 0)) * CFrame.Angles(0, t * 0.6, 0),
				wa.uchi - KARADA
			)
			KataKazari.waWoMiseru(me, 1 - (0.85 + 0.15 * math.sin(t * 9)) * koi * (1 - hodoke))
		end
		for index, item in obi do
			local def = OBI[index]
			local usui = OBI_TOUMEI.hajime + (OBI_TOUMEI.tame - OBI_TOUMEI.hajime) * tame
			if mae then
				usui = OBI_TOUMEI.mawaru + (OBI_TOUMEI.hikaru - OBI_TOUMEI.mawaru) * hikari
			end
			usui = if mieru then 1 - (1 - usui) * (1 - hodoke) else 1
			-- 予兆の間は、外から巻き込むように締まりながら速くなる
			local kaku = math.rad(def.hayasa) * ((t - deHajime) * (0.35 + 0.65 * tame))
			local hankei = wa.uchi + haba * def.wari * (1 + 0.12 * (1 - tame)) + haba * 0.1 * hodoke
			local nami = 0.35 * math.sin(t * 5 + index * 2)
			KataKazari.waWoOku(
				item,
				CFrame.new(naka + Vector3.new(0, def.takasa + nami, 0)) * CFrame.Angles(0, kaku, 0),
				hankei
			)
			KataKazari.waWoMiseru(item, usui)
		end
		if hashiri then
			-- 当たりのたびに、目の縁から外の縁へ走る花の輪（目の中は通らない）
			local usui = 1
			if mae and mae < HASHIRU + NUKERU then
				local susumi = 1 - (1 - math.clamp(mae / HASHIRU, 0, 1)) ^ 2
				KataKazari.waWoOku(
					hashiri,
					CFrame.new(naka + Vector3.new(0, 1.8, 0)) * CFrame.Angles(0, t * 7, 0),
					wa.uchi + haba * (0.06 + 0.92 * susumi)
				)
				usui = 0.1 + 0.9 * math.clamp((mae - HASHIRU) / NUKERU, 0, 1)
			end
			KataKazari.waWoMiseru(hashiri, usui)
		end
		for _, item in daiList do
			local kaku = item.kaku + item.hayasa * t
			local muki = CFrame.new(naka) * CFrame.Angles(0, kaku, 0)
			-- 台の前（-Z）を、回る向きの先へ向ける（花びらは台より遅いので、後ろへ尾を引きながら同じ向きに流れる）
			item.dai.CFrame = muki * CFrame.new(0, 3, -item.hankei) * CFrame.Angles(0, math.pi / 2, 0)
			local rate = if not mieru or hodoke > 0 then 0 elseif mae then item.rate else item.rate * TAME_RATE * tame
			for _, tsubu in item.tsubu do
				tsubu.Enabled = rate > 0.1
				tsubu.Rate = rate
			end
		end
		for index, item in hana do
			if not mieru or tame < 0.3 then
				ArashiDogu.fudaWoKakusu(item)
				continue
			end
			local wari = 0.12 + 0.82 * baratsuki(index, 1)
			local r = wa.uchi + haba * math.min(wari + 0.08 * hodoke, 0.95)
			local kaku = index / HANA * math.pi * 2 + math.rad(250 - 90 * wari) * t
			local takasa = HANA_TAKASA[1] + (HANA_TAKASA[2] - HANA_TAKASA[1]) * baratsuki(index, 2)
			local ichi = naka
				+ Vector3.new(math.sin(kaku) * r, takasa + 0.5 * math.sin(t * 4 + index), math.cos(kaku) * r)
			local usui = 1 - math.clamp((tame - 0.3) / 0.5, 0, 1) * (1 - hodoke)
			ArashiDogu.fudaWoOku(dogu, item, ichi, HANA_OKISA * (1 + 0.35 * hikari), usui, t * 210 + index * 40)
		end
		if not shimeta and t >= owari then
			shimeta = true
			dogu.shime(bamen.def, naka, wa.soto)
		end
	end)
end

return { HanaUzu = { hajime = hajime } } :: { [string]: KataEgakuDogu.Egakite }
