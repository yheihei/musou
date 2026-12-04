--!strict
-- サーバーが置く置物（攻城兵器 #303、櫓と罠の置物 #304）を、部品の模型で自分の画面に描く。形と節・飛ぶ物は
-- ReplicatedStorage.Shared.OkimonoMitame（見た目の種類 → 状態 → 部品の並び）、秒と振れ幅は Config.luau の OkimonoMitame 節。
-- サーバーは見えない錨の箱と今の状態（Attribute）だけを持ち、ここは見た目だけ（当たり・接触・空間クエリなしの止めた部品。
-- 判定は無い）。兵器 ID・ステージ ID の分岐は書かない（Model の Attribute の Mitame で形の表を引く）。
--
-- - workspace の、OkimonoMitame.FOLDERS のフォルダの子の Model を見張る。Model の Attribute の Mitame（見た目の種類）・
--   Jotai（状態）・Ichi（置く場所。Y は地面の高さ）・Muki（正面の向き。度）・Nerai1・Nerai2…（狙う先）を読む。Ichi が無い
--   Model は、錨の箱（PrimaryPart）の底から場所を取る
-- - 部品は、サーバーの Model の下ではなく、自分の画面の workspace.OkimonoEgaku の下の Model（名前はサーバーの Model と同じ）へ
--   組む。組み直すのは Jotai が変わった時だけ（耐久と残り秒の Attribute では組み直さない）
-- - 守っている間の小さな動き（節）と、働いた時の一度きりの動き（節・飛ぶ物・土煙）は、Heartbeat 1 本で、動かす部品の CFrame
--   だけを書く。動かす物が無い間（置物が無いステージ・働いた後・壊れている間）は Heartbeat をつながない
-- - 一度きりの動きは、Jotai の変わり目（OkimonoMitame.ichidoKa。守っている → 働いた）を見た時だけ出す。初めから働いた後の
--   置物（途中参加・描き手が後から起きた時）は、働き終えた静かな姿だけ
-- - 粒は組み込みの絵（煙）と Fire・PointLight だけ。画像・音は足さない
-- - 確かめる用に、workspace.OkimonoEgaku の Attribute に、足した部品の数（Buhin）・そのうち動かす部品の数（Ugoku）・一度きりの
--   動きを出した回数（Ichido）を書く。置物ごとの Model にも Mitame・Jotai・Buhin・Ugoku を書く

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local OkimonoMitame = require(ReplicatedStorage.Shared.OkimonoMitame)

local OkimonoEgakuController = {}

local KEMURI = "rbxasset://textures/particles/smoke_main.dds"
local KEMURI_IRO = Color3.fromRGB(150, 138, 120)

type Ugoku = { part: BasePart, fushi: OkimonoMitame.Fushi, moto: CFrame }
type Tobu = { part: BasePart, hajime: number, owari: number, kara: Vector3, saki: Vector3 }
type Ichido = {
	-- 始めた時刻（os.clock）と、全部の長さ（秒）
	at: number,
	nagasa: number,
	teigi: OkimonoMitame.Ichido,
	-- 出した飛ぶ物の数と、出した土煙の数
	tobuDashita: number,
	kemuriDashita: number,
	tobu: { Tobu },
}
type Okimono = {
	model: Model,
	-- 最後に見た状態（変わり目の判断）と、今描いている状態
	mita: string?,
	egaita: string?,
	e: Model?,
	base: CFrame,
	katachi: OkimonoMitame.Katachi?,
	ugoku: { Ugoku },
	buhinKazu: number,
	ichido: Ichido?,
	-- 見た目を替えるのを待っている状態と、替える時刻（Config の Okure）
	machi: string?,
	machiAt: number,
	conns: { RBXScriptConnection },
}

local okimonoOf: { [Model]: Okimono } = {}
local folder: Folder? = nil
local ichidoKaisu = 0
local heartbeat: RBXScriptConnection? = nil
local step: (dt: number) -> ()

local function folderOf(): Folder
	local found = folder
	if found and found.Parent then
		return found
	end
	local made = Instance.new("Folder")
	made.Name = OkimonoMitame.EGAKU_FOLDER
	made.Parent = workspace
	folder = made
	return made
end

local function iroOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

-- 確認用の数を書き、動かす物がある間だけ Heartbeat をつなぐ
local function kazoeru()
	local buhin, ugoku = 0, 0
	local iru = false
	for _, okimono in okimonoOf do
		buhin += okimono.buhinKazu
		ugoku += #okimono.ugoku
		local katachi = okimono.katachi
		if okimono.ichido or okimono.machi or (katachi and katachi.ugoku and #okimono.ugoku > 0) then
			iru = true
		end
	end
	local oya = folderOf()
	oya:SetAttribute(OkimonoMitame.BUHIN_ATTRIBUTE, buhin)
	oya:SetAttribute(OkimonoMitame.UGOKU_ATTRIBUTE, ugoku)
	oya:SetAttribute(OkimonoMitame.ICHIDO_ATTRIBUTE, ichidoKaisu)
	local current = heartbeat
	if iru and not current then
		heartbeat = RunService.Heartbeat:Connect(function(dt: number)
			step(dt)
		end)
	elseif not iru and current then
		current:Disconnect()
		heartbeat = nil
	end
end

-- 当たり・接触・空間クエリなしの止めた部品
local function buhinWoTsukuru(shape: string?, size: Vector3, color: { number }, material: string): BasePart
	local part: BasePart
	if shape == "Wedge" then
		part = Instance.new("WedgePart")
	else
		local made = Instance.new("Part")
		if shape == "Cylinder" then
			made.Shape = Enum.PartType.Cylinder
		elseif shape == "Ball" then
			made.Shape = Enum.PartType.Ball
		end
		part = made
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.Color = iroOf(color)
	-- 素材の名前は、形の表の検査（OkimonoMitame.spec.luau）が Roblox にある名前だけに固定する
	part.Material = (Enum.Material :: any)[material]
	return part
end

local function hiWoTsukeru(part: BasePart, okisa: number)
	local hi = Instance.new("Fire")
	hi.Size = 3 * okisa
	hi.Heat = 6
	hi.Parent = part
	local akari = Instance.new("PointLight")
	akari.Color = Color3.fromRGB(255, 150, 70)
	akari.Range = 14 * okisa
	akari.Brightness = 1.2
	akari.Shadows = false
	akari.Parent = part
end

-- 部品の局所の CFrame（城の組み立てと同じ順。Iga2ShinShiroKumitate.luau）
local function kyokushoOf(buhin: OkimonoMitame.Buhin): CFrame
	return CFrame.new(buhin.x, buhin.y, buhin.z)
		* CFrame.Angles(0, math.rad(buhin.yaw), 0)
		* CFrame.Angles(math.rad(buhin.pitch or 0), 0, math.rad(buhin.roll or 0))
end

-- 節の値 atai を掛けた、部品の局所の CFrame
local function fushiOf(fushi: OkimonoMitame.Fushi, atai: number, moto: CFrame): CFrame
	if fushi.shurui == "SuberuZ" then
		return CFrame.new(0, 0, atai) * moto
	elseif fushi.shurui == "SuberuY" then
		return CFrame.new(0, atai, 0) * moto
	end
	local jiku = CFrame.new(fushi.x, fushi.y, fushi.z)
	local mawasu = if fushi.shurui == "MawasuX"
		then CFrame.Angles(math.rad(atai), 0, 0)
		else CFrame.Angles(0, math.rad(atai), 0)
	return jiku * mawasu * jiku:Inverse() * moto
end

-- 土煙を 1 回だけ散らす（部品を親に付けて 1 コマ待ってから Emit）
local function kemuriWoDasu(ichi: Vector3, kazu: number, okisa: number)
	local moto = Instance.new("Part")
	moto.Name = "Kemuri"
	moto.Anchored = true
	moto.CanCollide = false
	moto.CanTouch = false
	moto.CanQuery = false
	moto.Transparency = 1
	moto.Size = Vector3.new(1, 1, 1)
	moto.CFrame = CFrame.new(ichi)
	local tsubu = Instance.new("ParticleEmitter")
	tsubu.Texture = KEMURI
	tsubu.Enabled = false
	tsubu.Rate = 0
	tsubu.Lifetime = NumberRange.new(0.8, 1.6)
	tsubu.Speed = NumberRange.new(okisa, okisa * 3)
	tsubu.SpreadAngle = Vector2.new(180, 180)
	tsubu.Acceleration = Vector3.new(0, 2, 0)
	tsubu.Size =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, okisa), NumberSequenceKeypoint.new(1, okisa * 2.4) })
	tsubu.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	tsubu.Color = ColorSequence.new(KEMURI_IRO)
	tsubu.Rotation = NumberRange.new(0, 360)
	tsubu.Parent = moto
	moto.Parent = folderOf()
	task.delay(0.05, function()
		if tsubu.Parent then
			tsubu:Emit(kazu)
		end
	end)
	Debris:AddItem(moto, 3)
end

local function ichidoWoKesu(okimono: Okimono)
	local ichido = okimono.ichido
	okimono.ichido = nil
	if ichido then
		for _, tobu in ichido.tobu do
			tobu.part:Destroy()
		end
	end
end

local function kesu(okimono: Okimono)
	ichidoWoKesu(okimono)
	local e = okimono.e
	okimono.e = nil
	if e then
		e:Destroy()
	end
	okimono.katachi = nil
	okimono.egaita = nil
	table.clear(okimono.ugoku)
	okimono.buhinKazu = 0
end

-- 置物の場所と向き。サーバーの Attribute（Ichi・Muki）から。Ichi が無ければ錨の箱の底から
local function baseOf(model: Model): CFrame?
	local ichi = model:GetAttribute("Ichi")
	if typeof(ichi) ~= "Vector3" then
		local hako = model.PrimaryPart
		if not hako then
			return nil
		end
		ichi = hako.Position - Vector3.new(0, hako.Size.Y / 2, 0)
	end
	local muki = model:GetAttribute("Muki")
	return CFrame.new(ichi :: Vector3) * CFrame.Angles(0, math.rad(if type(muki) == "number" then muki else 0), 0)
end

-- 節を今の値へ動かす。wariai は一度きりの動きの秒の割合（出していなければ nil）
local function ugokasu(okimono: Okimono, t: number, wariai: number?)
	local katachi = okimono.katachi
	if not katachi then
		return
	end
	local ugoki = OkimonoMitame.ugokiOf(okimono.model:GetAttribute("Mitame") :: string)
	for _, item in okimono.ugoku do
		local atai = OkimonoMitame.fushiAtai(item.fushi, ugoki, katachi.ugoku, t, wariai)
		item.part.CFrame = okimono.base * fushiOf(item.fushi, atai, item.moto)
	end
end

-- 状態 jotai の姿を組む（前の姿は消す）。形の無い状態・場所の分からない置物は何も組まない
local function egaku(okimono: Okimono, jotai: string?)
	kesu(okimono)
	local model = okimono.model
	local katachi = OkimonoMitame.katachiOf(model:GetAttribute("Mitame"), jotai)
	local base = baseOf(model)
	if not katachi or not base then
		return
	end
	local e = Instance.new("Model")
	e.Name = model.Name
	for _, buhin in katachi.buhin do
		local part = buhinWoTsukuru(buhin.shape, Vector3.new(buhin.sx, buhin.sy, buhin.sz), buhin.color, buhin.material)
		part.Name = buhin.name
		local moto = kyokushoOf(buhin)
		part.CFrame = base * moto
		if buhin.transparency then
			part.Transparency = buhin.transparency
		end
		if buhin.honoo then
			hiWoTsukeru(part, buhin.honoo.okisa)
		elseif buhin.akari then
			local akari = Instance.new("PointLight")
			akari.Color = iroOf(buhin.akari.color)
			akari.Range = buhin.akari.range
			akari.Brightness = buhin.akari.brightness
			akari.Shadows = false
			akari.Parent = part
		end
		local fushi = katachi.fushi[buhin.group]
		if fushi then
			table.insert(okimono.ugoku, { part = part, fushi = fushi, moto = moto })
		end
		part.Parent = e
	end
	okimono.e = e
	okimono.base = base
	okimono.katachi = katachi
	okimono.egaita = jotai
	okimono.buhinKazu = #katachi.buhin
	e:SetAttribute("Mitame", model:GetAttribute("Mitame"))
	e:SetAttribute("Jotai", jotai)
	e:SetAttribute(OkimonoMitame.BUHIN_ATTRIBUTE, #katachi.buhin)
	e:SetAttribute(OkimonoMitame.UGOKU_ATTRIBUTE, #okimono.ugoku)
	-- 止まった姿（働いた後・壊れた後）の節の値を 1 度だけ書く
	ugokasu(okimono, os.clock(), nil)
	e.Parent = folderOf()
end

-- 一度きりの動きを始める（姿は ato の状態に替えてある）
local function ichidoWoHajimeru(okimono: Okimono, teigi: OkimonoMitame.Teigi)
	local ichido = teigi.ichido
	if not ichido then
		return
	end
	local ugoki = OkimonoMitame.ugokiOf(teigi.shurui)
	okimono.ichido = {
		at = os.clock(),
		nagasa = OkimonoMitame.ichidoByoOf(teigi, ugoki),
		teigi = ichido,
		tobuDashita = 0,
		kemuriDashita = 0,
		tobu = {},
	}
end

-- サーバーの Jotai が変わった（初めて見た時も）
local function kawatta(okimono: Okimono)
	local model = okimono.model
	local teigi = OkimonoMitame.get(model:GetAttribute("Mitame"))
	local raw = model:GetAttribute("Jotai")
	local ato: string? = if type(raw) == "string" then raw else nil
	local mae = okimono.mita
	okimono.mita = ato
	okimono.machi = nil
	if teigi and OkimonoMitame.ichidoKa(teigi, mae, ato) then
		ichidoKaisu += 1
		local okure = OkimonoMitame.ugokiOf(teigi.shurui).Okure
		if okure > 0 then
			-- 前の姿のまま待ってから替える（飛んでくる物が着く時に合わせる）
			okimono.machi = ato
			okimono.machiAt = os.clock() + okure
		else
			egaku(okimono, ato)
			ichidoWoHajimeru(okimono, teigi)
			-- 次の Heartbeat を待たずに、一度きりの動きの始めの値（構えの姿）を書く（働いた後の姿が 1 コマ見えないように）
			ugokasu(okimono, os.clock(), 0)
		end
	elseif ato ~= okimono.egaita or not okimono.e then
		egaku(okimono, ato)
	end
	kazoeru()
end

-- 狙う先（サーバーの Attribute の Nerai1・Nerai2…）
local function neraiOf(model: Model): { Vector3 }
	local result: { Vector3 } = {}
	while true do
		local ten = model:GetAttribute(`Nerai{#result + 1}`)
		if typeof(ten) ~= "Vector3" then
			break
		end
		table.insert(result, ten)
	end
	return result
end

-- 一度きりの動きを進める。終わったら false
local function ichidoWoSusumeru(okimono: Okimono, ichido: Ichido, now: number): boolean
	local t = now - ichido.at
	local shurui = okimono.model:GetAttribute("Mitame") :: string
	local ugoki = OkimonoMitame.ugokiOf(shurui)
	local wariai = if ugoki.IchidoByo > 0 then math.clamp(t / ugoki.IchidoByo, 0, 1) else 1
	ugokasu(okimono, now, wariai)
	-- 土煙
	local kemuri = ichido.teigi.kemuri
	while ichido.kemuriDashita < #kemuri and wariai >= kemuri[ichido.kemuriDashita + 1].toki do
		ichido.kemuriDashita += 1
		local item = kemuri[ichido.kemuriDashita]
		kemuriWoDasu((okimono.base * CFrame.new(item.x, item.y, item.z)).Position, item.kazu, item.okisa)
	end
	-- 飛ぶ物を出す
	local teigi = ichido.teigi.tobu
	if teigi then
		local nerai = neraiOf(okimono.model)
		while ichido.tobuDashita < teigi.kazu do
			local bango = ichido.tobuDashita + 1
			local hajime, owari = OkimonoMitame.tobuByoOf(ugoki, bango)
			if t < hajime then
				break
			end
			ichido.tobuDashita = bango
			if #nerai == 0 then
				continue
			end
			local kx, ky, kz, zx, zz = OkimonoMitame.tobuKaraOf(teigi, bango)
			local saki = nerai[(bango - 1) % #nerai + 1] + Vector3.new(zx, teigi.sakiTakasa, zz)
			local part = buhinWoTsukuru(
				teigi.shape,
				Vector3.new(teigi.size[1], teigi.size[2], teigi.size[3]),
				teigi.color,
				teigi.material
			)
			part.Name = "Tobu"
			if teigi.hi then
				hiWoTsukeru(part, 0.6)
			end
			local kara = (okimono.base * CFrame.new(kx, ky, kz)).Position
			part.CFrame = CFrame.new(kara)
			part.Parent = okimono.e or folderOf()
			table.insert(ichido.tobu, { part = part, hajime = hajime, owari = owari, kara = kara, saki = saki })
		end
		-- 飛ぶ物を動かす（進む向きへ向ける）。着いたら消す
		for index = #ichido.tobu, 1, -1 do
			local tobu = ichido.tobu[index]
			local nagasa = tobu.owari - tobu.hajime
			local p = if nagasa > 0 then (t - tobu.hajime) / nagasa else 1
			if p >= 1 then
				if teigi.chakudan then
					kemuriWoDasu(tobu.saki, 24, 6)
				end
				tobu.part:Destroy()
				table.remove(ichido.tobu, index)
				continue
			end
			local kara, saki = tobu.kara, tobu.saki
			local x, y, z =
				OkimonoMitame.tobuIchiOf(p, ugoki.TobuTakasa, kara.X, kara.Y, kara.Z, saki.X, saki.Y, saki.Z)
			local sx, sy, sz =
				OkimonoMitame.tobuIchiOf(p + 0.02, ugoki.TobuTakasa, kara.X, kara.Y, kara.Z, saki.X, saki.Y, saki.Z)
			local ichi, tsugi = Vector3.new(x, y, z), Vector3.new(sx, sy, sz)
			tobu.part.CFrame = if (tsugi - ichi).Magnitude > 0.001 then CFrame.lookAt(ichi, tsugi) else CFrame.new(ichi)
		end
	end
	return t < ichido.nagasa or #ichido.tobu > 0
end

step = function(_dt: number)
	local now = os.clock()
	local owatta = false
	for _, okimono in okimonoOf do
		local machi = okimono.machi
		if machi and now >= okimono.machiAt then
			okimono.machi = nil
			local teigi = OkimonoMitame.get(okimono.model:GetAttribute("Mitame"))
			egaku(okimono, machi)
			if teigi then
				ichidoWoHajimeru(okimono, teigi)
			end
			owatta = true
		end
		local ichido = okimono.ichido
		if ichido then
			if not ichidoWoSusumeru(okimono, ichido, now) then
				ichidoWoKesu(okimono)
				-- 働き終えた静かな姿の値へ戻す
				ugokasu(okimono, now, nil)
				owatta = true
			end
		else
			local katachi = okimono.katachi
			if katachi and katachi.ugoku and #okimono.ugoku > 0 then
				ugokasu(okimono, now, nil)
			end
		end
	end
	if owatta then
		kazoeru()
	end
end

local function hazusu(model: Model)
	local okimono = okimonoOf[model]
	if not okimono then
		return
	end
	okimonoOf[model] = nil
	for _, conn in okimono.conns do
		conn:Disconnect()
	end
	kesu(okimono)
	kazoeru()
end

local function tsukeru(child: Instance)
	if not child:IsA("Model") or okimonoOf[child] then
		return
	end
	local okimono: Okimono = {
		model = child,
		mita = nil,
		egaita = nil,
		e = nil,
		base = CFrame.new(),
		katachi = nil,
		ugoku = {},
		buhinKazu = 0,
		ichido = nil,
		machi = nil,
		machiAt = 0,
		conns = {},
	}
	okimonoOf[child] = okimono
	table.insert(
		okimono.conns,
		child:GetAttributeChangedSignal("Jotai"):Connect(function()
			kawatta(okimono)
		end)
	)
	-- 見た目の種類・場所が後から届いた時は、今の状態を描き直す（変わり目とは数えない）
	for _, name in { "Mitame", "Ichi" } do
		table.insert(
			okimono.conns,
			child:GetAttributeChangedSignal(name):Connect(function()
				egaku(okimono, okimono.mita)
				kazoeru()
			end)
		)
	end
	kawatta(okimono)
end

local function miharu(oya: Instance)
	if not oya:IsA("Folder") or not table.find(OkimonoMitame.FOLDERS, oya.Name) then
		return
	end
	oya.ChildAdded:Connect(tsukeru)
	oya.ChildRemoved:Connect(function(child: Instance)
		if child:IsA("Model") then
			hazusu(child)
		end
	end)
	for _, child in oya:GetChildren() do
		tsukeru(child)
	end
end

function OkimonoEgakuController.start()
	-- Config の節を読めることを先に確かめる（無い種類は OkimonoMitame.ugokiOf が 0 を返す）
	assert(Config.OkimonoMitame, "Config.OkimonoMitame が無い")
	workspace.ChildAdded:Connect(miharu)
	for _, child in workspace:GetChildren() do
		miharu(child)
	end
end

return OkimonoEgakuController
