--!strict
-- 置く当たり（#413。久遠の猫の目と鬼火。型の欄 Oki）を出す。型は判定（Hits）を持たず、ここが相手の近くの地面に印を出してから
-- 欄の Atari を当てる。当てるのは出撃しているプレイヤーだけ（孫市の狙撃と同じ。味方の将・兵には当てない）。決まりは
-- KataOki.luau。
--
-- - JoninKotaiService が型を出し始めた時に hajimeru を呼ぶ（予備動作の秒は startRun が渡す、攻撃の速さで割った後の秒）
-- - Yomi（猫の目）: 出し始めた時に相手の位置と速さから置く所を読み、予備動作の間その地面に印（足元の範囲と同じ赤）を出し、
--   予備動作の終わりに当てる。予備動作の間に型をやめたら（yameru）印を消して当てない
-- - Oi（鬼火）: 予備動作の終わりに将の前から火の玉を放つ（それまでに型をやめたら放たない）。火の玉はサーバーの部品で、相手を
--   ゆっくり追い、止まったらその地面に印を出して Kotei 秒で落ち、当てる。放った後は将の型と関係なく飛ぶ。将が倒れた・
--   戦闘でなくなった時は消える（当てない）
-- - Ashimoto（続けて置く当たり。#693）: 置く時刻（startRun が渡す KataOki.okuTimesOf）ごとに、相手の今の足元へ印を出し、Kotei 秒で
--   落として当てる。印は幾つも同時に出ていてよい。型をやめたら（yameru）残りを置かず、出ている印も消す。型を終えた後に
--   残っている印は、そのまま落ちる。欄 Ochiru（#696）があれば、印の所へ落ちる物の目印も置く（描くのは client の OchiruMono）
-- - 当てる威力は Atari の Power × 将の攻撃。反応・吹き飛ばし・押し戻しは型の判定と同じ渡し方（DamageService.damage）
-- - 窓口の DumpKataOki で、出している当たり（将 → 種類・様子・当たるまでの秒）と最近の結果を読む

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local HitShape = require(ReplicatedStorage.Shared.HitShape)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Kata = require(ReplicatedStorage.Shared.Kata)
local KataOki = require(ReplicatedStorage.Shared.KataOki)
local Vfx = require(script.Parent.Parent.Combat.Vfx)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local DamageService = require(script.Parent.DamageService)
local JoninService = require(script.Parent.JoninService)
local StageService = require(script.Parent.StageService)

-- 印の色（上忍・首領の型の予備動作の足元の範囲と同じ。軍で分ける）
local IRO = {
	Tekigun = Color3.fromRGB(255, 60, 40),
	Mikatagun = Color3.fromRGB(60, 150, 255),
}
-- プレイヤーの体の水平の半径（型の判定と同じ）
local PLAYER_RADIUS = 1.5
-- 火の玉の浮く高さ（相手の腰からの上）と、上下に寄る速さ（スタッド/秒）
local TAMA_UKI = 1.5
local TAMA_JOGE = 6
-- 記録に残す数
local KIROKU_KAZU = 20

type Oki = {
	id: string,
	kataId: string,
	def: KataOki.Def,
	gun: string,
	aite: Instance?,
	-- 様子。Yobi（予備動作の間）・Oi（鬼火が追っている）・Shirushi（印を出して当たる前）・Oku（続けて置いている。#693）・
	-- Owari（片付けた。遅れて届いた処理は捨てる）
	jotai: string,
	-- 続けて置く当たりの、印を置く時刻（型を出し始めてからの秒。確認用）
	okuTimes: { number }?,
	-- 当たる時刻（os.clock。印を出した後）
	ateruAt: number?,
	areas: { BasePart },
	tama: BasePart?,
}

local KataOkiService = {}

local okiOf: { [string]: Oki } = {}
local kiroku: { { [string]: any } } = {}

local function nokosu(item: { [string]: any })
	item.t = math.round(workspace.DistributedGameTime * 10) / 10
	table.insert(kiroku, item)
	while #kiroku > KIROKU_KAZU do
		table.remove(kiroku, 1)
	end
end

local function playerRootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- 狙う相手（プレイヤーか体のモデル）の HumanoidRootPart
local function aiteRootOf(aite: Instance?): BasePart?
	if not aite then
		return nil
	end
	if aite:IsA("Player") then
		return playerRootOf(aite :: Player)
	end
	if aite:IsA("Model") and aite.Parent then
		local root = aite:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			return root
		end
	end
	return nil
end

local function ikiteiru(oki: Oki): boolean
	local jonin = JoninService.get(oki.id)
	return oki.jotai ~= "Owari"
		and StageService.getPhase() == "Battle"
		and jonin ~= nil
		and not Jonin.isDefeated(jonin)
		and not JoninService.isKieta(oki.id)
end

local function jimenOf(x: number, y: number, z: number): number
	return Ground.heightAt(x, z, y + 6) or (y - 3)
end

local function shapeOf(oki: Oki): HitShape.Shape
	return HitShape.fromDef(oki.def.Atari.Shape, Config.Hitbox.Height)
end

-- 地面（x, gy, z）に、lifetime 秒の印を出す
local function shirushi(oki: Oki, x: number, gy: number, z: number, lifetime: number)
	local origin = { position = Vector3.new(x, gy, z), look = Vector3.new(0, 0, -1) }
	local color = if oki.gun == "Mikatagun" then IRO.Mikatagun else IRO.Tekigun
	-- 敵軍の印は、群れの陰でも読めるよう手前にも描く（型の予備動作の足元の範囲と同じ）
	for _, part in Vfx.area(shapeOf(oki), origin, gy, color, lifetime, oki.gun ~= "Mikatagun") do
		table.insert(oki.areas, part)
	end
end

local function katazukeru(oki: Oki)
	oki.jotai = "Owari"
	for _, part in oki.areas do
		part:Destroy()
	end
	table.clear(oki.areas)
	local tama = oki.tama
	if tama then
		tama:Destroy()
		oki.tama = nil
	end
	if okiOf[oki.id] == oki then
		okiOf[oki.id] = nil
	end
end

-- 地面（x, gy, z）に当てる。当たったプレイヤーの名前と受け方を記録する。ban は続けて置く当たりの何個目か
local function ateru(oki: Oki, x: number, gy: number, z: number, ban: number?)
	local jonin = JoninService.get(oki.id)
	local shape = shapeOf(oki)
	local origin = { position = Vector3.new(x, gy, z), look = Vector3.new(0, 0, -1) }
	-- 見た目は型の判定の欄 Mitame（ほかの判定と同じ口）。無いか出せない形なら仮エフェクト
	-- 落ちる物の見た目（Oki.Ochiru。#696）がある型は、クライアントが落ちた所を描くので仮エフェクトを出さない
	local mitame = oki.def.Atari.Mitame
	if not oki.def.Ochiru and not (mitame and Vfx.mitame(mitame, shape, origin, nil, oki.def.Atari.MitameIro)) then
		Vfx.flame(shape, origin)
	end
	local ateta = {}
	if jonin and oki.gun ~= "Mikatagun" then
		local atari = oki.def.Atari
		local power = KataOki.iryokuOf(oki.def, jonin.stats.Attack)
		for _, player in StageService.getMembers() do
			local root = playerRootOf(player)
			if root and (HitShape.test(shape, origin, root.Position, PLAYER_RADIUS)) then
				local outcome = DamageService.damage(player, {
					origin = origin.position,
					power = power,
					reaction = atari.Reaction,
					tsuranuku = atari.Tsuranuku,
					oshi = atari.Oshi,
					moto = `Jonin:{oki.id}`,
					futtobi = if atari.Futtobi then atari.Knockback else nil,
				})
				table.insert(ateta, `{player.Name}:{if outcome then outcome.result else "Nashi"}`)
			end
		end
	end
	nokosu({
		sho = oki.id,
		kata = oki.kataId,
		kekka = if #ateta > 0 then "Atari" else "Hazure",
		ateta = ateta,
		ban = ban,
	})
end

-- 猫の目。出し始めた時に置く所を読み、予備動作の間そこへ印を出して、終わりに当てる
local function yomu(oki: Oki, yobiDosa: number)
	local jonin = JoninService.get(oki.id)
	local aite = aiteRootOf(oki.aite)
	if not jonin or not aite then
		nokosu({ sho = oki.id, kata = oki.kataId, kekka = "Nashi" })
		katazukeru(oki)
		return
	end
	local velocity = aite.AssemblyLinearVelocity
	local x, z = KataOki.yomiOf(
		oki.def,
		jonin.position.x,
		jonin.position.z,
		aite.Position.X,
		aite.Position.Z,
		velocity.X,
		velocity.Z,
		yobiDosa
	)
	local gy = jimenOf(x, aite.Position.Y, z)
	shirushi(oki, x, gy, z, yobiDosa)
	oki.jotai = "Shirushi"
	oki.ateruAt = os.clock() + yobiDosa
	task.delay(yobiDosa, function()
		if ikiteiru(oki) then
			ateru(oki, x, gy, z)
		end
		katazukeru(oki)
	end)
end

local function tamaWoTsukuru(oki: Oki, ichi: Vector3): BasePart
	local tamaDef = oki.def.Tama or { Ookisa = 2, Iro = { 140, 210, 255 } }
	return Vfx.onibi(ichi, tamaDef.Ookisa, Color3.fromRGB(table.unpack(tamaDef.Iro)))
end

-- 鬼火。予備動作の終わりに放ち、相手を追って止まり、印を出してから落ちる
local function hanatsu(oki: Oki)
	local jonin = JoninService.get(oki.id)
	if not jonin then
		katazukeru(oki)
		return
	end
	local kx, kz = jonin.position.x, jonin.position.z
	local aite = aiteRootOf(oki.aite)
	-- 相手がいなければ（倒れた・相手を渡さずに出した）放たない（猫の目と同じ）
	if not aite then
		nokosu({ sho = oki.id, kata = oki.kataId, kekka = "Nashi" })
		katazukeru(oki)
		return
	end
	local mae = aite.Position - Vector3.new(kx, aite.Position.Y, kz)
	mae = if mae.Magnitude > 1e-3 then mae.Unit else Vector3.new(0, 0, -1)
	local y0 = aite.Position.Y + TAMA_UKI
	local tama = tamaWoTsukuru(oki, Vector3.new(kx, y0, kz) + mae * 2)
	oki.tama = tama
	oki.jotai = "Oi"
	nokosu({ sho = oki.id, kata = oki.kataId, kekka = "Hanatta" })
	task.spawn(function()
		local hajime = os.clock()
		while true do
			local dt = RunService.Heartbeat:Wait()
			if not ikiteiru(oki) then
				nokosu({ sho = oki.id, kata = oki.kataId, kekka = "Kieta" })
				katazukeru(oki)
				return
			end
			local ima = tama.Position
			local root = aiteRootOf(oki.aite)
			local ax, az = if root then root.Position.X else ima.X, if root then root.Position.Z else ima.Z
			local x, z = KataOki.oiSusumu(oki.def, ima.X, ima.Z, ax, az, dt)
			local takasa = if root then root.Position.Y + TAMA_UKI else ima.Y
			local y = ima.Y + math.clamp(takasa - ima.Y, -TAMA_JOGE * dt, TAMA_JOGE * dt)
			tama.CFrame = CFrame.new(x, y, z)
			if not root or KataOki.oiTomaru(oki.def, x, z, ax, az, os.clock() - hajime, kx, kz) then
				break
			end
		end
		-- 止まった所の地面に印を出し、Kotei 秒で落とす
		local ichi = tama.Position
		local gy = jimenOf(ichi.X, ichi.Y, ichi.Z)
		local kotei = KataOki.koteiOf(oki.def)
		shirushi(oki, ichi.X, gy, ichi.Z, kotei)
		oki.jotai = "Shirushi"
		oki.ateruAt = os.clock() + kotei
		TweenService:Create(tama, TweenInfo.new(kotei, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			CFrame = CFrame.new(ichi.X, gy + 0.5, ichi.Z),
		}):Play()
		task.wait(kotei)
		if ikiteiru(oki) then
			ateru(oki, ichi.X, gy, ichi.Z)
		else
			nokosu({ sho = oki.id, kata = oki.kataId, kekka = "Kieta" })
		end
		katazukeru(oki)
	end)
end

-- 続けて置く当たりの ban 個目を、相手の今の足元に置く。最後の 1 つが落ちたら片付ける
local function ashimotoWoOku(oki: Oki, ban: number, saigo: boolean)
	local jonin = JoninService.get(oki.id)
	local aite = aiteRootOf(oki.aite)
	if not ikiteiru(oki) or not jonin then
		katazukeru(oki)
		return
	end
	local kotei = KataOki.koteiOf(oki.def)
	-- 相手がいなければ（倒れた・相手を渡さずに出した）、この 1 つは置かない。先に置いた印は、ほかの人の上でまだ落ちる前のことが
	-- あるので、最後の番でも落ち切る Kotei 秒後に片付ける
	if not aite then
		nokosu({ sho = oki.id, kata = oki.kataId, kekka = "Nashi", ban = ban })
		if saigo then
			task.delay(kotei, katazukeru, oki)
		end
		return
	end
	-- 猫の目の置く所を、速さと秒を 0 で引く（今の足元。将から Made まで）
	local kx, kz = jonin.position.x, jonin.position.z
	local x, z = KataOki.yomiOf(oki.def, kx, kz, aite.Position.X, aite.Position.Z, 0, 0, 0)
	local gy = jimenOf(x, aite.Position.Y, z)
	shirushi(oki, x, gy, z, kotei)
	-- 印の所へ落ちる物（#696）。目印は印と一緒に片付けるので、型をやめたら落ちない
	local ochiru = oki.def.Ochiru
	if ochiru then
		local shape = shapeOf(oki)
		local hankei = if shape.kind == "Ring" then shape.outer elseif shape.kind == "Sphere" then shape.radius else 3
		table.insert(oki.areas, Vfx.ochiru(oki.kataId, ochiru, Vector3.new(x, gy, z), hankei, kotei))
	end
	oki.ateruAt = os.clock() + kotei
	task.delay(kotei, function()
		if ikiteiru(oki) then
			ateru(oki, x, gy, z, ban)
		end
		if saigo then
			katazukeru(oki)
		end
	end)
end

-- 将 id が置く当たりの型 kataId を、相手 aite へ出し始めた。予備動作 yobiDosa 秒（攻撃の速さで割った後）。okuTimes は続けて置く
-- 当たり（Ashimoto。#693）の、印を置く時刻の並び（KataOki.okuTimesOf。ほかの種類は読まない）
function KataOkiService.hajimeru(id: string, kataId: string, aite: Instance?, yobiDosa: number, okuTimes: { number }?)
	local entry = Kata.get(kataId)
	local def = if entry then entry.def.Oki else nil
	local jonin = JoninService.get(id)
	local mae = okiOf[id]
	-- 前の回の、まだ放つ前・印の前の当たりはやめる（放った鬼火・置いた印はそのまま当たる）
	if mae and mae.jotai == "Yobi" then
		katazukeru(mae)
	end
	if not def or not jonin or StageService.getPhase() ~= "Battle" then
		return
	end
	local oki: Oki = {
		id = id,
		kataId = kataId,
		def = def,
		gun = jonin.gun,
		aite = aite,
		jotai = "Yobi",
		ateruAt = nil,
		areas = {},
		tama = nil,
	}
	-- 前の回の当たりがまだ飛んでいれば、窓口の表は新しい回で上書きする（前の回も最後まで動く）
	okiOf[id] = oki
	if def.Kind == KataOki.YOMI then
		yomu(oki, yobiDosa)
		return
	end
	if def.Kind == KataOki.ASHIMOTO then
		local times = okuTimes or { yobiDosa }
		oki.jotai = "Oku"
		oki.okuTimes = times
		for ban, at in times do
			task.delay(at, ashimotoWoOku, oki, ban, ban == #times)
		end
		return
	end
	task.delay(yobiDosa, function()
		if oki.jotai ~= "Yobi" then
			return
		elseif ikiteiru(oki) then
			hanatsu(oki)
		else
			katazukeru(oki)
		end
	end)
end

-- 将 id が置く当たりの型をやめた（のけぞり・倒れた）。放つ前・当てる前の当たりをやめる（放った鬼火はそのまま。続けて置く当たりは、
-- 残りを置かず、出ている印も消す）
function KataOkiService.yameru(id: string)
	local oki = okiOf[id]
	if not oki then
		return
	end
	local def = oki.def
	if oki.jotai == "Yobi" or oki.jotai == "Oku" or (def.Kind == KataOki.YOMI and oki.jotai == "Shirushi") then
		nokosu({ sho = id, kata = oki.kataId, kekka = "Yameta" })
		katazukeru(oki)
	end
end

function KataOkiService.start()
	DebugCommand.register(
		"DumpKataOki",
		"",
		"置く当たり（#413。型の欄 Oki。久遠の猫の目 Yomi・鬼火 Oi、続けて置く当たり Ashimoto（#693））を JSON で返す。"
			.. "oki は将ごとの、型 kata・種類 kind・"
			.. "様子 jotai（Yobi 予備動作の間・Oi 鬼火が追っている・Shirushi 印を出して当たる前・Oku 続けて置いている）・"
			.. "当たるまでの秒 nokori（続けて置く当たりは、最後に置いた印）・続けて置く時刻 oku（型を出し始めてからの秒）と、"
			.. "置いてから落ちるまでの秒 kotei・"
			.. "鬼火の位置 tama。kiroku は最近の結果（出撃からの秒 t・将 sho・型 kata・kekka は Hanatta（鬼火を放った）・"
			.. "Atari（当たった。ateta にプレイヤー名と受け方）・Hazure（印の中に誰もいなかった）・Yameta（置く前に型をやめた）・"
			.. "Kieta（将が倒れたか戦闘の外で消えた）・Nashi（相手がいなかった）。続けて置く当たりは何個目か ban も）",
		function()
			local now = os.clock()
			local oki = {}
			for id, item in okiOf do
				local tama = item.tama
				oki[id] = {
					kata = item.kataId,
					kind = item.def.Kind,
					jotai = item.jotai,
					nokori = if item.ateruAt then math.round(math.max(item.ateruAt - now, 0) * 10) / 10 else nil,
					oku = item.okuTimes,
					kotei = if item.okuTimes then KataOki.koteiOf(item.def) else nil,
					tama = if tama
						then { math.round(tama.Position.X), math.round(tama.Position.Y), math.round(tama.Position.Z) }
						else nil,
				}
			end
			return HttpService:JSONEncode({ oki = oki, kiroku = kiroku })
		end
	)
end

return KataOkiService
