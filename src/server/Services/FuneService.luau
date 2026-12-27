--!strict
-- 渡し船と、将の離脱・復帰・乗船（#668。段の効果 JoninHanareru・FuneTsuku・FuneNoru）。計算は Shared.Fune、数値は Config.luau の
-- Fune 節。ステージの場所の数字は持たず、岸の点は効果の欄 ichi、着く所と来る向きは川の四角（Haichi の kawa）から決める。
--
-- - JoninHanareru: 将 jonin が ichi の方へ走り、着くか HashiriByo 秒たったら煙を残して戦場から外れる（JoninService.hazusu）。倒れたのでは
--   ないので、撃破の知らせ・士気・軍団の帳簿は動かず、率いる部隊は残って戦う。外れている間も台詞は出せる
-- - FuneTsuku: 船が川に出て、ichi の前の岸へ横付けする。離れていた将 jonin はその上に立つ（体力は離れた時のまま）。まだ離れて
--   いない将も、生きていれば船の上へ移す
-- - FuneNoru: 将 jonin が ichi（省くと船の着いた岸）へ走り、船が着いた後、岸に着くか NoruByo 秒たったら船の上へ移る。岸と船の間には
--   川の見えない壁があるので、歩いては乗らない。船が来なければ、NoruByo 秒を過ぎた所で元の将に戻す
-- - 走り出してからは JoninService.setRidatsu の印が付き、狙われず、倒れず、軍団は再起・再編・新しい増援を起こさない
-- - いない・倒れている将は飛ばす（待たない）。操作キャラに選ばれた将は、代わりの上忍に読み替える（KawariJonin）
-- - 効果の欄 okure があれば、その秒の後に始める
-- - 船は区画の下の Model Fune 1 つ。部品は PrimaryPart（アンカー）に溶接してあり、PrimaryPart の CFrame を動かせば全部付いてくる。
--   乗った将の体も同じ（JoninKotaiService.norimono）。決着の後も残し、次の出撃の始めと待機中へ戻った時に消す
--
-- 窓口
-- - DumpFune で、船・将ごとの様子・記録を JSON で返す
-- - FuneOkosu <効果> <拠点> <ずれ x> <ずれ z> <将の ID を , でつなぐ> で、段を待たずに効果を起こす

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Fune = require(ReplicatedStorage.Shared.Fune)
local Ground = require(ReplicatedStorage.Shared.Ground)
local KawariJonin = require(ReplicatedStorage.Shared.KawariJonin)
local KeshikiDogu = require(ReplicatedStorage.Shared.KeshikiDogu)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Vfx = require(script.Parent.Parent.Combat.Vfx)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local DankaiService = require(script.Parent.DankaiService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KukakuService = require(script.Parent.KukakuService)
local KyotenService = require(script.Parent.KyotenService)
local StageService = require(script.Parent.StageService)

local FuneService = {}

-- 船の Model の名前（区画の直下。勝った後のシーンも名前で探す）
FuneService.MODEL = "Fune"

-- 川に出ている船
type Watashi = {
	model: Model,
	root: BasePart,
	-- 横付けした岸の点
	ichi: Butai.Point,
	tsuku: Fune.Tsuku,
	-- 着いた時の CFrame と、来た距離
	made: CFrame,
	kyori: number,
	-- 動き出す時刻（os.clock）
	at: number,
	tsuita: boolean,
	-- 乗せた人数
	noseta: number,
}

-- 将 1 人の様子。Hashiru は離れるために走っている、Hanareta は戦場にいない、Kishihe は船に乗りに岸へ走っている、Notta は船の上
type Jotai = "Hashiru" | "Hanareta" | "Kishihe" | "Notta"
type Hito = {
	jotai: Jotai,
	-- 目指す点（省くと、船の着いた岸）。船に乗りに走る将（Kishihe）では先に通る点で、通ったら消えて船の着いた岸へ向かう
	ichi: Butai.Point?,
	-- 走るのをやめる時刻
	made: number,
}

local fune: Watashi? = nil
local hitoOf: { [string]: Hito } = {}
local kawari: KawariJonin.Hyo? = nil
-- 出撃の通し番号（遅れて始める効果が、次の出撃で起きないように見る）
local bangou = 0
local hajimeAt = 0
local kiroku: { string } = {}

local function nokosu(bun: string)
	table.insert(kiroku, `{math.round((os.clock() - hajimeAt) * 10) / 10}:{bun}`)
end

local function katazuke()
	bangou += 1
	hajimeAt = os.clock()
	if fune then
		fune.model:Destroy()
	end
	fune = nil
	table.clear(hitoOf)
	table.clear(kiroku)
	table.clear(JoninKotaiService.norimono)
end

-- 効果の欄 ichi の、世界の点（拠点が無ければ nil）
local function tenOf(ichi: Dankai.Ichi?): Butai.Point?
	local center = if ichi then KyotenService.centerOf(ichi.kyoten) else nil
	return if ichi and center then { x = center.x + ichi.zure.x, z = center.z + ichi.zure.z } else nil
end

-- 将 id が ten に着いたか
local function tsuitaKa(id: string, ten: Butai.Point): boolean
	local jonin = JoninService.get(id)
	return jonin ~= nil and Butai.distance(jonin.position, ten) <= Config.Fune.TsuitaKyori
end

-- 走る将が目指す点（走っていなければ nil。その場にとどまる）
local function mezasuOf(id: string): Butai.Point?
	local hito = hitoOf[id]
	if not hito or (hito.jotai ~= "Hashiru" and hito.jotai ~= "Kishihe") then
		return nil
	end
	return hito.ichi or (if fune then fune.ichi else nil)
end

-- 将 id を走らせ始める。いないか倒れていれば false
local function hashiraseru(id: string, jotai: Jotai, ichi: Butai.Point?, byo: number): boolean
	if not JoninService.setRidatsu(id, function()
		return mezasuOf(id)
	end) then
		return false
	end
	hitoOf[id] = { jotai = jotai, ichi = ichi, made = os.clock() + byo }
	nokosu(`{jotai}:{id}`)
	return true
end

-- 出ている体の所に煙を出す（消える・移るのが分かるように）
local function kemuri(id: string)
	local karada = JoninKotaiService.modelOf(id)
	local root = if karada then karada.PrimaryPart else nil
	if root then
		Vfx.smoke(root.Position)
	end
end

-- 川の水面の高さ。区画の沢の水の板（KeshikiDogu.buildSawa）の上の面、無ければ岸の地面から決まった深さだけ下
local function suimenOf(kukaku: Instance, x: number, z: number, kishi: number): number
	local sawa = kukaku:FindFirstChild(KeshikiDogu.SAWA, true)
	for _, ita in if sawa then sawa:GetChildren() else {} do
		if ita:IsA("BasePart") then
			local ue = ita.CFrame * CFrame.new(0, ita.Size.Y / 2, 0)
			local offset = ue:PointToObjectSpace(Vector3.new(x, ue.Position.Y, z))
			if math.abs(offset.X) <= ita.Size.X / 2 and math.abs(offset.Z) <= ita.Size.Z / 2 then
				return ue.Position.Y
			end
		end
	end
	return kishi - Config.Fune.MizuSagari
end

-- 船の Model を組む（部品は PrimaryPart に溶接する。体にも光線にも当たらない）
local function kumu(cframe: CFrame): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = FuneService.MODEL
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local function buhin(name: string, size: Vector3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		return part
	end
	local root = buhin("Jiku", Vector3.one)
	root.Transparency = 1
	root.CastShadow = false
	root.Anchored = true
	root.CFrame = cframe
	root.Parent = model
	model.PrimaryPart = root
	for _, item in Fune.buhinOf() do
		local part = buhin(item.name, Vector3.new(item.sx, item.sy, item.sz))
		part.Massless = true
		part.CastShadow = math.max(item.sx, item.sy, item.sz) >= 2.5
		part.Color = Color3.fromRGB(item.color[1], item.color[2], item.color[3])
		part.Material = (Enum.Material :: any)[item.material]
		local offset = CFrame.new(item.x, item.y, item.z) * CFrame.Angles(math.rad(item.pitch), 0, 0)
		part.CFrame = cframe * offset
		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = part
		weld.C0 = offset
		weld.Parent = part
		part.Parent = model
	end
	return model, root
end

-- 船を川に出す（もう出ていればそのまま）。区画か川が無ければ nil
local function dasu(ichi: Butai.Point): Watashi?
	if fune then
		return fune
	end
	local stageId = StageService.getStage()
	local stage = Stages.get(stageId)
	local kukaku = if stage then KukakuService.get(stage.kukaku) else nil
	-- 橋が落ちた後も、橋の所を空けた川で決める（つないだ川だと、橋の跡から来る）
	local tsuku = Fune.tsukuOf(ichi, KukakuService.kawaOf(stageId, false))
	local kishi = Ground.heightAt(ichi.x, ichi.z)
	if not kukaku or not tsuku or not kishi then
		return nil
	end
	local tsukuTen = Vector3.new(tsuku.x, suimenOf(kukaku, tsuku.x, tsuku.z, kishi), tsuku.z)
	local kuru = Vector3.new(tsuku.kuruX, 0, tsuku.kuruZ)
	-- 舳先は進む向き
	local made = CFrame.lookAt(tsukuTen, tsukuTen - kuru)
	local kyori = Fune.kuruKyoriOf(tsuku)
	local model, root = kumu(made + kuru * kyori)
	model.Parent = kukaku
	local atarashii: Watashi = {
		model = model,
		root = root,
		ichi = ichi,
		tsuku = tsuku,
		made = made,
		kyori = kyori,
		at = os.clock() + Config.Fune.MatsuByo,
		tsuita = false,
		noseta = 0,
	}
	fune = atarashii
	nokosu("FuneDeta")
	return atarashii
end

-- 将 id を船 f の上へ移す。いないか倒れていれば false
local function noseru(id: string, f: Watashi): boolean
	local hito = hitoOf[id]
	if hito and hito.jotai == "Notta" then
		return true
	end
	local za = Fune.zaOf(f.noseta + 1)
	local tatsu = Vector3.new(za.x, za.y, za.z)
	-- 岸の方を向いて立つ
	local kishi = f.root.CFrame:VectorToObjectSpace(Vector3.new(f.tsuku.kishiX, 0, f.tsuku.kishiZ))
	local ashimoto = CFrame.lookAt(tatsu, tatsu + kishi)
	local ima = (f.root.CFrame * ashimoto).Position
	if not JoninService.modosu(id, { x = ima.X, z = ima.Z }) then
		if not JoninService.setRidatsu(id, function()
			return mezasuOf(id)
		end) then
			return false
		end
		kemuri(id)
		if JoninKotaiService.modelOf(id) then
			Vfx.smoke(ima)
		end
	end
	f.noseta += 1
	hitoOf[id] = { jotai = "Notta", ichi = nil, made = 0 }
	JoninKotaiService.norimono[id] = { part = f.root, ashimoto = ashimoto }
	JoninService.setPosition(id, { x = ima.X, z = ima.Z })
	nokosu(`Notta:{id}`)
	return true
end

-- 効果 koka を今すぐ起こす。記録に残す文を返す
local function okosu(koka: Dankai.Koka): string
	local ids = KawariJonin.yomikae(koka.jonin or {}, kawari)
	local ichi = tenOf(koka.ichi)
	local tonda: { string } = {}
	local f: Watashi? = nil
	if koka.shurui == "FuneTsuku" then
		f = if ichi then dasu(ichi) else nil
		if not f then
			warn(`[Fune] 船を出せなかった（岸の点か、区画の川が無い）`)
			nokosu("FuneNashi")
			return "Shippai:FuneTsuku"
		end
	elseif koka.shurui == "JoninHanareru" and not ichi then
		warn(`[Fune] 離れる将の走る先の拠点が無い`)
		return "Shippai:JoninHanareru"
	end
	for _, id in ids do
		local hito = hitoOf[id]
		local ok: boolean
		if f then
			ok = noseru(id, f)
		elseif hito and (hito.jotai == "Hanareta" or hito.jotai == "Notta") then
			-- もう離れている・乗っている将は、そのまま
			ok = true
		elseif koka.shurui == "JoninHanareru" then
			ok = hashiraseru(id, "Hashiru", ichi, Config.Fune.HashiriByo)
		else
			ok = hashiraseru(id, "Kishihe", ichi, Config.Fune.NoruByo)
		end
		if not ok then
			table.insert(tonda, id)
			nokosu(`Tobasu:{id}`)
		end
	end
	return `{koka.shurui}:{table.concat(ids, ",")}{if #tonda > 0 then `:Tobasu={table.concat(tonda, ",")}` else ""}`
end

-- 段の効果を受ける。欄 okure があれば、その秒の後も同じ出撃の戦闘中なら起こす
local function ukeru(koka: Dankai.Koka): string
	local okure = koka.okure or 0
	if okure <= 0 then
		return okosu(koka)
	end
	local ima = bangou
	task.delay(okure, function()
		if bangou == ima and StageService.getPhase() == "Battle" then
			okosu(koka)
		end
	end)
	return `Okure:{koka.shurui}:{okure}`
end

-- 船を今の時刻の所へ動かす
local function funeSusumeru(f: Watashi, now: number)
	local nokori = Fune.nokoriOf(f.kyori, now - f.at)
	f.root.CFrame = f.made + Vector3.new(f.tsuku.kuruX, 0, f.tsuku.kuruZ) * nokori
	if nokori <= 0 then
		f.tsuita = true
		nokosu("FuneTsuita")
	end
end

-- 将 1 人の様子を進める
local function hitoSusumeru(id: string, hito: Hito, now: number)
	local f = fune
	if hito.jotai == "Notta" then
		-- 体が出ていない間も、データの位置を船に合わせる
		local norimono = JoninKotaiService.norimono[id]
		if f and norimono and not JoninService.isKotai(id) then
			local ima = (f.root.CFrame * norimono.ashimoto).Position
			JoninService.setPosition(id, { x = ima.X, z = ima.Z })
		end
		return
	end
	if hito.jotai == "Hanareta" then
		return
	end
	local mezasu = mezasuOf(id)
	if hito.jotai == "Kishihe" and hito.ichi and f and now < hito.made then
		-- 通る点に着いたか、もうその点より岸に近ければ、岸へ
		local jonin = JoninService.get(id)
		local kishi = f.ichi
		if
			tsuitaKa(id, hito.ichi)
			or (jonin and Butai.distance(jonin.position, kishi) <= Butai.distance(hito.ichi, kishi))
		then
			hito.ichi = nil
		end
		return
	end
	local owari = now >= hito.made or (mezasu ~= nil and tsuitaKa(id, mezasu))
	if not owari then
		return
	end
	if hito.jotai == "Hashiru" then
		kemuri(id)
		if JoninService.hazusu(id) then
			hito.jotai = "Hanareta"
			nokosu(`Hanareta:{id}`)
		else
			hitoOf[id] = nil
			JoninService.yameruRidatsu(id)
		end
	elseif f and f.tsuita then
		if not noseru(id, f) then
			hitoOf[id] = nil
		end
	elseif not f and now >= hito.made then
		-- 船が来ない。倒れない将を残さない
		warn(`[Fune] {id} の乗る船が出ていないので、乗せるのをやめた`)
		nokosu(`NoranaiFuneNashi:{id}`)
		hitoOf[id] = nil
		JoninService.yameruRidatsu(id)
	end
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpFune",
		"",
		"渡し船（#668）の、船の位置・着いたか・将ごとの様子（Hashiru・Hanareta・Kishihe・Notta）・記録を JSON で返す",
		function()
			local f = fune
			local hito = {}
			for id, item in hitoOf do
				local hanareta = JoninService.hanareta[id]
				local jonin = JoninService.get(id) or hanareta
				local karada = JoninKotaiService.modelOf(id)
				local root = if karada then karada.PrimaryPart else nil
				table.insert(hito, {
					id = id,
					jotai = item.jotai,
					senjo = JoninService.get(id) ~= nil,
					health = if jonin then math.round(jonin.health) else nil,
					butai = if jonin then jonin.butai else nil,
					x = if jonin then math.round(jonin.position.x) else nil,
					z = if jonin then math.round(jonin.position.z) else nil,
					karadaY = if root then math.round(root.Position.Y * 10) / 10 else nil,
					tometa = root ~= nil and root:FindFirstChild("Norimono") ~= nil,
					muteki = JoninService.isMuteki(id),
				})
			end
			table.sort(hito, function(a, b)
				return a.id < b.id
			end)
			return HttpService:JSONEncode({
				fune = if f
					then {
						x = math.round(f.root.Position.X * 10) / 10,
						y = math.round(f.root.Position.Y * 10) / 10,
						z = math.round(f.root.Position.Z * 10) / 10,
						tsuita = f.tsuita,
						noseta = f.noseta,
						kishi = { math.round(f.ichi.x), math.round(f.ichi.z) },
					}
					else nil,
				hito = hito,
				kiroku = kiroku,
			})
		end
	)
	DebugCommand.register(
		"FuneOkosu",
		"<JoninHanareru|FuneTsuku|FuneNoru> <拠点 ID> <ずれ x> <ずれ z> <将の ID を , でつなぐ>",
		"渡し船（#668）の段の効果を、段を待たずに今起こす。戦闘中だけ",
		function(shurui, kyoten, zureX, zureZ, ids)
			if shurui ~= "JoninHanareru" and shurui ~= "FuneTsuku" and shurui ~= "FuneNoru" then
				return "NG shurui"
			end
			if StageService.getPhase() ~= "Battle" then
				return "NG phase"
			end
			local jonin = {}
			for id in string.gmatch(tostring(ids or ""), "[^,]+") do
				table.insert(jonin, id)
			end
			return okosu({
				shurui = shurui,
				jonin = jonin,
				ichi = { kyoten = tostring(kyoten), zure = { x = tonumber(zureX) or 0, z = tonumber(zureZ) or 0 } },
			} :: Dankai.Koka)
		end
	)
end

function FuneService.start()
	registerDebugCommands()
	for _, shurui in { "JoninHanareru", "FuneTsuku", "FuneNoru" } do
		DankaiService.setKokaUke(shurui, ukeru)
	end
	StageService.started:Connect(function(info: StageService.StartInfo)
		katazuke()
		kawari = info.kawari
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			katazuke()
		end
	end)
	RunService.Heartbeat:Connect(function()
		local f = fune
		if f and not f.tsuita then
			funeSusumeru(f, os.clock())
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Config.Fune.Kankaku)
			if StageService.getPhase() ~= "Battle" then
				continue
			end
			-- 見せ場で戦場を止めている間（#680）は進めない
			if SentoTomari.chuKa() then
				continue
			end
			local now = os.clock()
			for id, hito in table.clone(hitoOf) do
				-- 1 人の失敗で、繰り返しを止めない
				local ok, problem = pcall(hitoSusumeru, id, hito, now)
				if not ok then
					warn(`[Fune] {id} を進められなかった: {problem}`)
				end
			end
		end
	end)
end

return FuneService
