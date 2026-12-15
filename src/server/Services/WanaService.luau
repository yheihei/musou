--!strict
-- 敵の罠（#270）。表と判定は ReplicatedStorage.Shared.Wana、値は Config.luau の Wana 節にある。
--
-- - 出撃したステージに罠の表があれば、罠ごとに置物（見えない錨の箱と札。部品の模型は、クライアントの描き手
--   OkimonoEgakuController が Model の Attribute の Mitame・Ichi・Jotai から描く。#304）を地域の外に置く。地域は配置の
--   大火計地域（HaichiService）
-- - Config の Wana 節の間隔（Interval が無いので 0.5 秒）ごとに、置物に当たった量と、地域の中にいる味方軍の部隊と操作キャラ
--   （ID の集まり。外から入った時だけかかる。#275）を Wana.susumeru に渡す
-- - 置物は、攻撃が当たった時だけ削れる（#565。近くに立つだけでは減らない）。置物が立っている間、壊せる物の的
--   （KowasemonoService。ID は Wana:<罠 id>。持ち主は敵軍）に登録する: 操作キャラのふつうの攻撃の当たり（CombatService。
--   倍率は Config の Wana 節の KogekiBairitsu）、壊しに行くと決めた味方の部隊（#289 の kowashini）の近くの下忍の個体の斬りと
--   遠くの押す力（見回りごとに KowasemonoService.tooku）。掛け直したら代 sedai を進め、届く前の飛び道具を当てない
-- - かかった: 敵軍の側で秘計を地域の中心で使う（HikeiService.useAt。大火計は 2 秒の予兆と知らせ。#269）。味方の士気 −ShikiKakaru
-- - 外した: 味方の士気 +ShikiHazusu
-- - 掛け手（おえん）が生きている間は ModoruByo 秒で置物が戻る（倒れたら戻らない）
-- - 出る段（表の dan。#278）のある罠は、その段に入るまで置物を置かず、地域も隠す（HaichiService.setDaikakeiKakushi。地面の枠を
--   出さず、大火計の的にもならない）。段に入った見回りで置物を置き、地域を戻す
-- - 味方の軍は一度かかった罠を覚え、置物が立っている間、行き先への道筋がその地域に入る部隊が先に壊しに行く（#289。
--   HoshinService.setWanaProvider に場所を渡す。Wana.luau の kowashiniIkuKa）
-- - 発動の条件のある罠（行の欄 hatsudo。#407）: 条件の拠点の耐久が割合を上から下へ越えた時（KyotenService.addTaikyuListener。
--   その拠点が敵軍のものの間で、置物が立っている間）に印を付け、次の見回りで Wana.susumeru へ渡す（そこから先は同じ）
--   置く時に、拠点がもう敵軍のものでなければ置かず（記録 Okanai）、耐久がもう割合を下回っていれば置いた時から印を付ける
--   （記録 HatsudoSumi。Wana.hatsudoHajimeOf）
-- - 行ごとの掛け手（行の欄 kakete。#407）: 掛け直すかは、罠ごとに、その罠の掛け手（無ければステージの掛け手）が生きているかで
--   決める。掛け手が倒れたら消える罠（行の欄 kaketeKieru）は、倒れた見回りで置物を片付け、地域の枠も隠す（出来事 Kieta）
-- - 呪い（行の欄 noroi。#407）: かかったら、秘計の罠と同じ予兆（地域の枠の点滅。YochoByo 秒）を出し、掛け手が生きていれば
--   一言（呪いの行の Serifu）を言い、予兆の後、その時に地域の中にいる味方の操作キャラと将へ、呪いの行の倍率を Byo 秒掛ける
--   （操作キャラは能力値の補正 PlayerService.addModifierProvider と歩く速さの当て直し、将はキー付きの補正
--   JoninService.setHosei。掛かった体は Byo 秒光る）。解けるのは見回りで（Wana.noroiTokeru）、ロビーへ戻る時は全部外す
-- - 型の当たりの呪い（#414。上忍・首領の型の判定の欄 Noroi。瀬織の呪いの釘）: JoninKotaiService がまともに当たったプレイヤーを
--   kataNoroi に、味方の将を kataNoroiSho に渡し（#511）、罠の呪いと同じ行・同じ掛け方で掛ける（罠の無いステージでも、呪いは
--   見回りで解く）
-- - 将に掛かった時（罠でも型でも。#511）は、個体の体を光らせ、一言の表（Wana.NOROI_HITOKOTO）にある将は 1 出撃に 1 回だけ言う
-- - 窓口: DumpWana（罠ごとの状態と記録、知っている罠 shitteru、壊しに向かっている部隊 kowashini）、KowasuWana <罠 id>（置物を外す）、HairuWana <罠 id>（かかったことにする）

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Kyoten = require(ReplicatedStorage.Shared.Kyoten)
local MojiFuda = require(ReplicatedStorage.Shared.MojiFuda)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stats = require(ReplicatedStorage.Shared.Stats)
local Wana = require(ReplicatedStorage.Shared.Wana)
local Vfx = require(script.Parent.Parent.Combat.Vfx)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ActionService = require(script.Parent.ActionService)
local ButaiService = require(script.Parent.ButaiService)
local DankaiService = require(script.Parent.DankaiService)
local HaichiService = require(script.Parent.HaichiService)
local HikeiService = require(script.Parent.HikeiService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local PlayerService = require(script.Parent.PlayerService)
local SerifuService = require(script.Parent.SerifuService)
local ShikiService = require(script.Parent.ShikiService)
local HoshinService = require(script.Parent.HoshinService)
local KowasemonoService = require(script.Parent.KowasemonoService)
local StageService = require(script.Parent.StageService)

local WanaService = {}

local INTERVAL = 0.5
local MIKATA = "Mikatagun"
local TEKI = "Tekigun"
local FOLDER = Wana.FOLDER
local HAKO_SIZE = Vector3.new(6, 4, 6)
local KIROKU_MAX = 60

type Okimono = {
	teigi: Wana.Teigi,
	-- 名前の符号（Wana.nameFugoOf。#420）
	mei: string,
	jotai: Wana.Jotai,
	chiiki: HaichiService.LoadedDaikakei,
	ichi: Vector3,
	model: Model,
	hako: Part,
	fuda: TextLabel,
	-- 発動の条件（行の欄 hatsudo。#407）がそろったか。条件の無い罠は nil
	hatsudo: boolean?,
	-- この罠を掛け直す将（行の欄 kakete。無ければステージの掛け手。#407）
	kakete: string?,
	-- 前の見回りから当たった量（#565。KowasemonoService の受け口が足し、見回りで渡して 0 に戻す）と、掛け直しの代
	tashi: number,
	sedai: number,
}

local stageId: string? = nil
local kakete: string? = nil
local list: { Okimono } = {}
-- まだ置いていない罠（大火計地域の目印は出撃の後に読み込まれるので、見回りのたびに置き直しを試す）
local machi: { Wana.Teigi } = {}
-- ステージの段の ID の並び（出る段と比べる。#278）
local danJun: { string } = {}
-- 隠している地域の ID（まだ出ていない罠の地域。#278）
local kakushi: { [string]: boolean } = {}
local kiroku: { { at: number, dekigoto: string, id: string } } = {}
-- 今、罠の置物を壊しに向かっている部隊 ID → 罠 ID（窓口の DumpWana に出す。判断のたびに書き直す）
local kowashini: { [string]: string } = {}
-- 味方の軍が知っている罠の ID（#289。一度かかった罠。置物が立っている間、道筋がその地域に入る部隊が壊しに行く）
local shitteru: { [string]: boolean } = {}
local startAt = os.clock()
-- 呪い（行の欄 noroi。#407）: 呪いの名前 → 掛かっている者（操作キャラは "Player:<UserId>"、将は "Jonin:<キャラクター ID>"）→
-- 解ける時刻（os.clock）
local noroiKakari: { [string]: { [string]: number } } = {}
-- 呪いに掛かって一言を言った将（#511。1 出撃に将ごと 1 回。出撃のたびとロビーへ戻る時に空にする）
local noroiItta: { [string]: boolean } = {}

local function folderOf(): Folder
	local folder = workspace:FindFirstChild(FOLDER)
	if folder and folder:IsA("Folder") then
		return folder
	end
	local made = Instance.new("Folder")
	made.Name = FOLDER
	made.Parent = workspace
	return made
end

local function nokosu(dekigoto: string, id: string)
	table.insert(kiroku, { at = math.round((os.clock() - startAt) * 10) / 10, dekigoto = dekigoto, id = id })
	while #kiroku > KIROKU_MAX do
		table.remove(kiroku, 1)
	end
end

local function playerKeyOf(player: Player): string
	return `Player:{player.UserId}`
end

-- (x, z) から、いちばん近い出撃メンバーの操作キャラまでの平面の距離（体が無ければ math.huge）
local function sousaKyoriOf(x: number, z: number): number
	local saitan = math.huge
	for _, player in StageService.getMembers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local dx, dz = root.Position.X - x, root.Position.Z - z
			saitan = math.min(saitan, math.sqrt(dx * dx + dz * dz))
		end
	end
	return saitan
end

-- 呪い name の掛かり・解けを、者 id の能力値へ当てる。操作キャラは歩く速さを今の補正で当て直し（補正そのものは
-- noroiModifiersOf が毎回返す）、将はキー付きの補正を足すか外す
local function noroiAteru(name: string, id: string, kakeru: boolean)
	local userId = string.match(id, "^Player:(%-?%d+)$")
	if userId then
		local player = Players:GetPlayerByUserId(tonumber(userId) :: number)
		if player then
			ActionService.refreshWalkSpeed(player)
		end
		return
	end
	local joninId = string.match(id, "^Jonin:(.+)$")
	local noroi = Wana.noroiOf(name)
	if joninId then
		JoninService.setHosei(
			joninId,
			Wana.noroiKeyOf(name),
			if kakeru and noroi then Wana.noroiHoseiOf(noroi) else nil
		)
	end
end

-- 操作キャラに掛かっている呪いの補正（PlayerService.addModifierProvider に登録する。掛かっていなければ空）
local function noroiModifiersOf(player: Player): { Stats.Modifier }
	local hosei: { Stats.Modifier } = {}
	if next(noroiKakari) == nil then
		return hosei
	end
	local key = playerKeyOf(player)
	local now = os.clock()
	for name, kakari in noroiKakari do
		local made = kakari[key]
		local noroi = if made and now < made then Wana.noroiOf(name) else nil
		if noroi then
			for _, modifier in Wana.noroiHoseiOf(noroi) do
				table.insert(hosei, modifier)
			end
		end
	end
	return hosei
end

-- 呪い name（行 noroi）を者 key へ掛ける（掛かりの表へ足して能力値へ当て、体 karada があれば Byo 秒光らせる）。罠の呪いと、
-- 型の当たりの呪い（#414。WanaService.kataNoroi）が通る同じ口
local function noroiWoKakeru(name: string, noroi: Config.WanaNoroi, key: string, karada: Model?)
	local kakari = noroiKakari[name]
	if not kakari then
		kakari = {}
		noroiKakari[name] = kakari
	end
	Wana.noroiKakeru(kakari, key, os.clock(), noroi.Byo)
	noroiAteru(name, key, true)
	if karada then
		Vfx.glow(karada, Color3.fromRGB(noroi.Iro[1], noroi.Iro[2], noroi.Iro[3]), noroi.Byo)
	end
end

-- 呪い name（行 noroi）を味方の将 joninId へ掛ける（#511。罠の呪いと型の当たりの呪いの将の側の口）。個体の体があれば
-- 操作キャラと同じく光らせ（体が出ていなければ能力値だけ）、一言の表（Wana.NOROI_HITOKOTO）にある将は 1 出撃に 1 回だけ言う。
-- iu が false の将は光って遅くなるだけ（1 回の罠で一言は 1 人まで。Wana.noroiIuShoOf）
local function shoNiKakeru(name: string, noroi: Config.WanaNoroi, joninId: string, iu: boolean)
	noroiWoKakeru(name, noroi, `Jonin:{joninId}`, JoninKotaiService.modelOf(joninId))
	local hitokoto = Wana.noroiHitokotoOf(name, joninId)
	if iu and hitokoto and not noroiItta[joninId] then
		if SerifuService.play(joninId, hitokoto.hyojo, hitokoto.id, StageService.getMembers()) then
			noroiItta[joninId] = true
			nokosu("NoroiHitokoto", `{joninId}:{hitokoto.id}`)
		end
	end
end

-- 掛かっている呪いを全部外す（ロビーへ戻る時と出撃し直す時）
local function noroiZenbuTokeru()
	local mae = noroiKakari
	noroiKakari = {}
	table.clear(noroiItta)
	for name, kakari in mae do
		for id in kakari do
			noroiAteru(name, id, false)
		end
	end
end

local function clear()
	stageId = nil
	kakete = nil
	noroiZenbuTokeru()
	for _, okimono in list do
		KowasemonoService.unregister(`Wana:{okimono.teigi.id}`)
	end
	table.clear(list)
	table.clear(machi)
	table.clear(danJun)
	for id in kakushi do
		HaichiService.setDaikakeiKakushi(id, false)
	end
	table.clear(kakushi)
	table.clear(shitteru)
	table.clear(kowashini)
	local folder = workspace:FindFirstChild(FOLDER)
	if folder then
		folder:ClearAllChildren()
	end
end

local function miseru(okimono: Okimono)
	local kakatte = okimono.jotai.kakatte
	okimono.model:SetAttribute("Jotai", if kakatte then Wana.KAKATTE else Wana.HAZURE)
	okimono.hako.Size = if kakatte then HAKO_SIZE else Vector3.new(HAKO_SIZE.X, 1, HAKO_SIZE.Z)
	local y = okimono.ichi.Y
	okimono.hako.CFrame = CFrame.new(okimono.ichi.X, y + okimono.hako.Size.Y / 2, okimono.ichi.Z)
	-- 札の文は符号で書き、見る画面が今の言語の文にする（#392・#420）
	MojiFuda.kaku(okimono.fuda, Wana.fudaFugoOf(okimono.mei, okimono.jotai))
	okimono.fuda.TextTransparency = if kakatte then 0 else 0.5
end

local function oku(teigi: Wana.Teigi): Okimono?
	local chiiki = HaichiService.daikakeiChiikiOf(teigi.chiiki)
	local stage = stageId
	if not chiiki or not stage then
		return nil
	end
	local center = chiiki.cframe.Position
	local x, z = center.X + teigi.okimono.x, center.Z + teigi.okimono.z
	local ichi = Vector3.new(x, Ground.heightAt(x, z) or center.Y, z)
	local model = Instance.new("Model")
	model.Name = teigi.id
	-- 見た目の Attribute は、クライアントが Model を受け取った時に読めるよう、親に付ける前に書く（#304）
	model:SetAttribute("Mitame", teigi.mitame)
	model:SetAttribute("Ichi", ichi)
	model:SetAttribute("Jotai", Wana.KAKATTE)
	local hako = Instance.new("Part")
	hako.Name = "Hako"
	hako.Anchored = true
	hako.CanCollide = false
	hako.CanTouch = false
	hako.CanQuery = false
	-- 見えない錨（札の Adornee と PrimaryPart）
	hako.Transparency = 1
	hako.Parent = model
	model.PrimaryPart = hako
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Fuda"
	billboard.Size = UDim2.fromOffset(120, 24)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	billboard.MaxDistance = 200
	billboard.Adornee = hako
	local fuda = Instance.new("TextLabel")
	fuda.Name = "Namae"
	fuda.Size = UDim2.fromScale(1, 1)
	fuda.BackgroundTransparency = 1
	fuda.Font = Enum.Font.GothamBold
	fuda.TextScaled = true
	fuda.TextColor3 = Color3.fromRGB(255, 170, 120)
	fuda.TextStrokeTransparency = 0.3
	fuda.Parent = billboard
	billboard.Parent = model
	model.Parent = folderOf()
	local okimono: Okimono = {
		teigi = teigi,
		mei = Wana.nameFugoOf(stage, teigi),
		jotai = Wana.shoki(),
		chiiki = chiiki,
		ichi = ichi,
		model = model,
		hako = hako,
		fuda = fuda,
		hatsudo = if teigi.hatsudo then false else nil,
		kakete = teigi.kakete or kakete,
		tashi = 0,
		sedai = 0,
	}
	miseru(okimono)
	-- 壊せる物の的に登録する（#565。置物が立っている間だけ狙える。攻めるのは味方の軍）
	KowasemonoService.register({
		id = `Wana:{teigi.id}`,
		gun = TEKI,
		partOf = function(): BasePart?
			return if okimono.model.Parent then okimono.hako else nil
		end,
		hankei = HAKO_SIZE.X / 2,
		neraeru = function(): boolean
			return okimono.jotai.kakatte and not okimono.jotai.kieta
		end,
		-- 壊しに行くと決めた味方の部隊だけ（#289。通りがかりの兵は斬らない）
		semeteKa = function(butaiId: string): boolean
			return kowashini[butaiId] == teigi.id
		end,
		ukeru = function(ryo: number)
			if okimono.jotai.kakatte then
				okimono.tashi += ryo
			end
		end,
		taikyuOf = function(): number
			return okimono.jotai.taikyu
		end,
		kogekiBairitsu = Config.Wana.KogekiBairitsu,
		sedaiOf = function(): number
			return okimono.sedai
		end,
	})
	return okimono
end

local function onStarted(info: StageService.StartInfo)
	clear()
	local teigi = Wana.get(info.stageId)
	if not teigi then
		return
	end
	stageId = info.stageId
	kakete = teigi.kakete
	startAt = os.clock()
	table.clear(kiroku)
	local dankai = Dankai.get(info.stageId)
	for _, dan in if dankai then dankai.dan else {} do
		table.insert(danJun, dan.id)
	end
	-- 出撃の時の今の段は最初の段（DankaiService の受け手が後に走っても、最初の段として見る）
	local ima = DankaiService.imaOf() or danJun[1]
	for _, item in teigi.list do
		table.insert(machi, item)
		-- 出る段の前の罠の地域は、出撃の時から隠す（開幕に地面の枠を見せない。#278）
		if not Wana.deteiruOf(item, danJun, ima) then
			kakushi[item.chiiki] = true
			HaichiService.setDaikakeiKakushi(item.chiiki, true)
		end
	end
end

-- 発動の条件のある罠（行の欄 hatsudo。#407）を置く時の始め方（Wana.hatsudoHajimeOf）。条件の無い罠と、拠点をまだ読めない時は nil
local function hatsudoHajimeOf(teigi: Wana.Teigi): ("Okanai" | "Sumi" | "Machi")?
	local joken = teigi.hatsudo
	local kyoten = if joken then KyotenService.get(joken.kyoten) else nil
	if not joken or not kyoten then
		return nil
	end
	return Wana.hatsudoHajimeOf(joken, kyoten.gun == TEKI, kyoten.taikyu, Kyoten.maxTaikyu(kyoten))
end

-- まだ置いていない罠を、出る段に入っていて（#278）地域が読み込まれていれば置く
local function okiNaosu()
	local ima = DankaiService.imaOf()
	for index = #machi, 1, -1 do
		local teigi = machi[index]
		if not Wana.deteiruOf(teigi, danJun, ima) then
			continue
		end
		-- 発動の条件の拠点がもう敵軍のものでなければ、置かない（地域も隠したまま。#407）
		local hajime = hatsudoHajimeOf(teigi)
		if hajime == "Okanai" then
			table.remove(machi, index)
			if not kakushi[teigi.chiiki] then
				kakushi[teigi.chiiki] = true
				HaichiService.setDaikakeiKakushi(teigi.chiiki, true)
			end
			nokosu("Okanai", teigi.id)
			continue
		end
		local okimono = oku(teigi)
		if okimono and hajime == "Sumi" then
			-- 耐久がもう割合を下回っている。置いた時から条件がそろっている（この見回りで発動する）
			okimono.hatsudo = true
			nokosu("HatsudoSumi", teigi.id)
		end
		if okimono then
			if kakushi[teigi.chiiki] then
				kakushi[teigi.chiiki] = nil
				HaichiService.setDaikakeiKakushi(teigi.chiiki, false)
			end
			table.insert(list, okimono)
			table.remove(machi, index)
			nokosu("Oita", okimono.teigi.id)
		end
	end
end

-- 掛け手 shitei（罠の掛け手。省くとステージの掛け手）が生きているか。掛け手が無ければ false
local function kaketeIkiteru(shitei: string?): boolean
	local id = shitei or kakete
	if not id then
		return false
	end
	local jonin = JoninService.get(id)
	return jonin ~= nil and not Jonin.isDefeated(jonin)
end

local function chiikiNaka(chiiki: HaichiService.LoadedDaikakei, x: number, z: number): boolean
	local offset = chiiki.cframe:PointToObjectSpace(Vector3.new(x, chiiki.cframe.Position.Y, z))
	return math.abs(offset.X) <= chiiki.size.X / 2 and math.abs(offset.Z) <= chiiki.size.Z / 2
end

-- 呪いの罠（行の欄 noroi。#407）がかかった: 予兆（地域の枠の点滅）と掛け手の一言を出し、予兆の後、その時に地域の中にいる
-- 味方の操作キャラと将へ呪いを掛ける
local function noroiHatsudo(okimono: Okimono, name: string)
	local id = okimono.teigi.id
	local noroi = Wana.noroiOf(name)
	if not noroi then
		nokosu("NoroiNashi", `{id}:{name}`)
		return
	end
	local chiiki = okimono.chiiki
	local yochoByo = Config.Wana.YochoByo
	-- 予兆は秘計の罠と同じ Attribute（HikeiService の地域の予兆。クライアントの HikeiMejirushiController が枠を点滅させる）
	HikeiService.folderOf("Daikakei"):SetAttribute(`Yocho_{chiiki.id}`, workspace:GetServerTimeNow() + yochoByo)
	local kaketeId = okimono.kakete
	if noroi.Serifu and kaketeId and kaketeIkiteru(kaketeId) then
		local okutta = SerifuService.play(kaketeId, "Tsujo", noroi.Serifu, StageService.getMembers())
		nokosu(if okutta then "Serifu" else "SerifuShippai", noroi.Serifu)
	end
	local kai = startAt
	task.delay(yochoByo, function()
		-- 予兆の間にステージが終わっていれば（出撃し直していれば）掛けない
		if StageService.getPhase() ~= "Battle" or startAt ~= kai then
			return
		end
		local iro = Color3.fromRGB(noroi.Iro[1], noroi.Iro[2], noroi.Iro[3])
		local center = chiiki.cframe.Position
		local jimen = Ground.heightAt(center.X, center.Z) or center.Y
		Vfx.ring(Vector3.new(center.X, jimen, center.Z), math.max(chiiki.size.X, chiiki.size.Z) / 2, iro)
		local dare: { string } = {}
		for _, player in StageService.getMembers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if character and root and humanoid and humanoid.Health > 0 then
				if chiikiNaka(chiiki, root.Position.X, root.Position.Z) then
					noroiWoKakeru(name, noroi, playerKeyOf(player), character)
					table.insert(dare, player.Name)
				end
			end
		end
		local shoKouho: { { id: string, kyori: number } } = {}
		for _, jonin in JoninService.list() do
			if
				jonin.gun == MIKATA
				and not Jonin.isDefeated(jonin)
				and chiikiNaka(chiiki, jonin.position.x, jonin.position.z)
			then
				table.insert(shoKouho, { id = jonin.id, kyori = sousaKyoriOf(jonin.position.x, jonin.position.z) })
			end
		end
		local iuSho = Wana.noroiIuShoOf(name, shoKouho, noroiItta)
		for _, k in shoKouho do
			shoNiKakeru(name, noroi, k.id, k.id == iuSho)
			table.insert(dare, k.id)
		end
		nokosu("Noroi", `{id}:{name}:{table.concat(dare, ",")}`)
		print(`[Wana] 罠 {id} の呪い {name} が {#dare} 人に掛かった`)
	end)
end

-- 解ける時刻を過ぎた呪いを外す（見回りごと）
local function noroiSusumeru(now: number)
	for name, kakari in noroiKakari do
		for _, id in Wana.noroiTokeru(kakari, now) do
			noroiAteru(name, id, false)
			nokosu("NoroiToketa", `{name}:{id}`)
		end
	end
end

local function okosu(okimono: Okimono, dekigoto: Wana.Dekigoto, haitta: { string }?)
	local id = okimono.teigi.id
	nokosu(dekigoto, id)
	if dekigoto == "Kieta" then
		-- 掛け手が倒れて消えた（行の欄 kaketeKieru。#407）。置物を片付け、地域の枠も隠す。士気は動かさない
		kakushi[okimono.teigi.chiiki] = true
		HaichiService.setDaikakeiKakushi(okimono.teigi.chiiki, true)
		okimono.model.Parent = nil
		print(`[Wana] 罠 {id} が消えた（掛け手が倒れた）`)
		return
	end
	if dekigoto == "Kakatta" then
		-- 味方の軍がこの罠を覚える（#289。次からは、道筋がこの地域に入る部隊が先に置物を壊しに行く）
		shitteru[id] = true
		nokosu("KakattaDare", `{id}:{table.concat(haitta or {}, ",")}`)
		local center = okimono.chiiki.cframe.Position
		local hikeiId, noroi = okimono.teigi.hikei, okimono.teigi.noroi
		if hikeiId then
			-- 地域を渡すので、どの秘計も地域の形で効く（予兆は地域の枠の点滅。#275）
			local ok, failure = HikeiService.useAt(`Wana:{id}`, okimono.mei, TEKI, hikeiId, center, okimono.chiiki.id)
			if not ok then
				nokosu("HatsudoShippai", `{id}:{tostring(failure)}`)
			end
		elseif noroi then
			-- 呪いの罠（#407）は、秘計の代わりに呪いを掛ける
			noroiHatsudo(okimono, noroi)
		end
		local mae, ato =
			ShikiService.sageru(MIKATA, Config.Wana.ShikiKakaru, "WanaKakatta", { x = center.X, z = center.Z })
		nokosu("ShikiSageru", `{MIKATA}:{tostring(mae)}>{tostring(ato)}`)
		print(`[Wana] 罠 {id} にかかった`)
	elseif dekigoto == "Hazureta" then
		local hazure = okimono.chiiki.cframe.Position
		local kekka =
			ShikiService.ageru(MIKATA, Config.Wana.ShikiHazusu, "WanaHazushita", { x = hazure.X, z = hazure.Z })
		nokosu("ShikiAgeru", `{MIKATA}:{if kekka then `{kekka.mae}>{kekka.ato}` else "-"}`)
		print(`[Wana] 罠 {id} を外した`)
	elseif dekigoto == "Modotta" then
		-- 掛け直した置物に、前の攻撃（届く前の飛び道具）を当てない（#565）
		okimono.sedai += 1
		okimono.tashi = 0
		-- 発動の条件のある罠（#407）は、掛け直されたら条件を数え直す
		if okimono.teigi.hatsudo then
			okimono.hatsudo = false
		end
		print(`[Wana] 罠 {id} が掛け直された`)
	end
	miseru(okimono)
end

local function susumeru(dt: number)
	local now = os.clock()
	-- 呪いは、罠の無いステージでも型の当たり（#414）で掛かるので、罠の表を見る前に解く
	noroiSusumeru(now)
	if not stageId or StageService.getPhase() ~= "Battle" then
		return
	end
	if #machi > 0 then
		okiNaosu()
	end
	local players: { { id: string, position: Vector3 } } = {}
	for _, player in StageService.getMembers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			table.insert(players, { id = `Player:{player.UserId}`, position = root.Position })
		end
	end
	local butaiList = ButaiService.list()
	for _, okimono in list do
		local naka: { [string]: boolean } = {}
		for _, butai in butaiList do
			if butai.gun ~= MIKATA or butai.heisu <= 0 then
				continue
			end
			local x, z = butai.position.x, butai.position.z
			-- 増援の小隊は罠を起こさない・かからない（#301。Wana.kakaruKa）
			if chiikiNaka(okimono.chiiki, x, z) and Wana.kakaruKa(ButaiService.zoenOf(butai.id)) then
				naka[butai.id] = true
			end
		end
		for _, item in players do
			local position = item.position
			if chiikiNaka(okimono.chiiki, position.X, position.Z) then
				naka[item.id] = true
			end
		end
		-- 近くの斬りと操作キャラの攻撃は当たった時に tashi へ足してある。遠くの押す力はここで足す（#565）
		if okimono.jotai.kakatte then
			KowasemonoService.tooku(`Wana:{okimono.teigi.id}`, dt)
		end
		local damage = okimono.tashi
		okimono.tashi = 0
		local mae = okimono.jotai.taikyu
		local dekigoto, haitta = Wana.susumeru(okimono.jotai, {
			now = now,
			damage = damage,
			naka = naka,
			kaketeIkiteru = kaketeIkiteru(okimono.kakete),
			hatsudo = okimono.hatsudo,
			kaketeKieru = okimono.teigi.kaketeKieru,
		})
		if dekigoto then
			okosu(okimono, dekigoto, haitta)
		elseif math.ceil(mae) ~= math.ceil(okimono.jotai.taikyu) then
			miseru(okimono)
		end
	end
end

-- 発動の条件のある罠（行の欄 hatsudo。#407）: 条件の拠点の耐久が、書き換えで割合を上から下へ越えるなら印を付ける（その拠点が
-- 敵軍のものの間で、置物が立っている間だけ。次の見回りがかかったことにする）
local function onTaikyuChanging(kyotenId: string, before: number, after: number)
	for _, okimono in list do
		local joken = okimono.teigi.hatsudo
		if not joken or joken.kyoten ~= kyotenId or okimono.hatsudo or not okimono.jotai.kakatte then
			continue
		end
		local kyoten = KyotenService.get(kyotenId)
		if kyoten and kyoten.gun == TEKI and Wana.hatsudoKoeta(joken, before, after, Kyoten.maxTaikyu(kyoten)) then
			okimono.hatsudo = true
			nokosu("Hatsudo", `{okimono.teigi.id}:{kyotenId}:{math.round(before)}>{math.round(after)}`)
		end
	end
end

local function find(id: unknown): Okimono
	for _, okimono in list do
		if okimono.teigi.id == id then
			return okimono
		end
	end
	error(`罠 {tostring(id)} は出撃したステージに無い`, 0)
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpWana",
		"",
		"出撃したステージの敵の罠（#270）: 罠ごとの掛かっているか kakatte・耐久 taikyu・戻るまでの秒 modoru・地域 chiiki・置物の位置・"
			.. "発動の条件がそろったか hatsudo（条件のある罠だけ。#407）・罠の掛け手 kakete と生きているか kaketeIkiteru・"
			.. "掛け手が倒れて消えたか kieta、掛かっている呪い noroi（呪いの名前 → 者 → 残りの秒）、"
			.. "まだ出ていない罠 mada（出る段 dan の前。#278）と今の段 ima、"
			.. "掛け手 kakete と生きているか ikiteru、記録 kiroku（Kakatta・Hazureta・Modotta・士気、型の当たりの呪い KataNoroi"
			.. "「将:呪い:プレイヤーか味方の将」。#414・#511、将の呪いの一言 NoroiHitokoto「将:台詞 ID」。#511）を JSON で返す",
		function()
			local HttpService = game:GetService("HttpService")
			local now = os.clock()
			local wana = {}
			for _, okimono in list do
				local modoruAt = okimono.jotai.modoruAt
				table.insert(wana, {
					id = okimono.teigi.id,
					kakatte = okimono.jotai.kakatte,
					taikyu = math.round(okimono.jotai.taikyu * 10) / 10,
					modoru = if modoruAt then math.round((modoruAt - now) * 10) / 10 else nil,
					chiiki = okimono.teigi.chiiki,
					x = math.round(okimono.ichi.X),
					z = math.round(okimono.ichi.Z),
					hatsudo = okimono.hatsudo,
					kakete = okimono.kakete,
					kaketeIkiteru = kaketeIkiteru(okimono.kakete),
					kieta = okimono.jotai.kieta,
					-- 壊せる物の的の様子（#565。最後に減った理由 Kogeki・Kiri・Oshi と攻め手、理由ごとの合計。DumpKowasemono と同じ）
					kowasemono = KowasemonoService.yosu(`Wana:{okimono.teigi.id}`),
				})
			end
			-- まだ出ていない罠（出る段の前。#278）
			local mada = {}
			for _, teigi in machi do
				table.insert(mada, { id = teigi.id, dan = teigi.dan, chiiki = teigi.chiiki })
			end
			-- 味方の軍が知っている罠（#289）と、今その置物を壊しに向かっている部隊（部隊 ID → 罠 ID）
			local shitteruList = {}
			for wanaId in shitteru do
				table.insert(shitteruList, wanaId)
			end
			table.sort(shitteruList)
			-- 掛かっている呪い（#407。呪いの名前 → 者 → 残りの秒）
			local noroi = {}
			for name, kakari in noroiKakari do
				local nokori = {}
				for id, made in kakari do
					nokori[id] = math.round((made - now) * 10) / 10
				end
				noroi[name] = nokori
			end
			return HttpService:JSONEncode({
				noroi = noroi,
				kakete = kakete,
				ikiteru = kaketeIkiteru(),
				shitteru = shitteruList,
				kowashini = kowashini,
				ima = DankaiService.imaOf(),
				wana = wana,
				mada = mada,
				kiroku = kiroku,
			})
		end
	)
	DebugCommand.register(
		"KowasuWana",
		"<罠 id>",
		"罠の置物を外す（壊したことにする。確認用）",
		function(id)
			local okimono = find(id)
			if not okimono.jotai.kakatte then
				return `罠 {okimono.teigi.id} はもう外れている`
			end
			okimono.jotai.taikyu = 0.001
			local dekigoto = Wana.susumeru(okimono.jotai, {
				now = os.clock(),
				damage = 1,
				naka = okimono.jotai.naka,
				kaketeIkiteru = kaketeIkiteru(okimono.kakete),
			})
			if dekigoto then
				okosu(okimono, dekigoto)
			end
			return `罠 {okimono.teigi.id}: {tostring(dekigoto)}`
		end
	)
	DebugCommand.register(
		"HairuWana",
		"<罠 id> [部隊 ID]",
		"罠にかかったことにする（確認用）。部隊 ID を渡すと、その部隊が地域へ外から入ったことにする（見回りと同じ判断を通す。"
			.. "増援の小隊は罠を起こさないので Kakaranai を返す。#301）",
		function(id, butaiId)
			local okimono = find(id)
			local naka: { [string]: boolean } = { Madoguchi = true }
			if butaiId ~= nil then
				local butai = if type(butaiId) == "string" then ButaiService.get(butaiId) else nil
				if not butai then
					return "NoButai"
				end
				if not Wana.kakaruKa(ButaiService.zoenOf(butai.id)) then
					return `罠 {okimono.teigi.id}: Kakaranai（増援の小隊 {butai.id}）`
				end
				naka = { [butai.id] = true }
			end
			local dekigoto = Wana.susumeru(okimono.jotai, {
				now = os.clock(),
				damage = 0,
				naka = naka,
				kaketeIkiteru = kaketeIkiteru(okimono.kakete),
			})
			if dekigoto then
				okosu(okimono, dekigoto)
			end
			return `罠 {okimono.teigi.id}: {tostring(dekigoto)}`
		end
	)
end

-- 味方の部隊 butai が、行き先 saki へ向かう前に壊しに行く罠の置物の場所（#289。HoshinService へ渡す）。味方の軍が知っている
-- 罠のうち、置物が立っていて、行き先への道筋がその地域に入り、置物への道筋が地域を横切らないもの（Wana.kowashiniIkuKa）。
-- 無ければ nil。道筋は道の障壁の範囲の中を通る道筋（MichiShohekiService.route。障壁が無ければまっすぐ）
function WanaService.kowasuIchiOf(butai: Butai.Butai, saki: Butai.Point): Butai.Point?
	kowashini[butai.id] = nil
	if butai.gun ~= MIKATA or butai.heisu <= 0 or next(shitteru) == nil then
		return nil
	end
	local x, z = butai.position.x, butai.position.z
	local sakiRoute: { Butai.Point }? = nil
	for _, okimono in list do
		local id = okimono.teigi.id
		if not shitteru[id] or not okimono.jotai.kakatte then
			continue
		end
		-- 地域の向きで測る（地域の中心が原点）
		local cframe = okimono.chiiki.cframe
		local function michisujiOf(route: { Butai.Point }): { { x: number, z: number } }
			local michisuji = {}
			for _, point in { { x = x, z = z }, table.unpack(route) } do
				local offset = cframe:PointToObjectSpace(Vector3.new(point.x, cframe.Position.Y, point.z))
				table.insert(michisuji, { x = offset.X, z = offset.Z })
			end
			return michisuji
		end
		local route = sakiRoute or MichiShohekiService.route(x, z, { { x = saki.x, z = saki.z } })
		sakiRoute = route
		local okimonoRoute = MichiShohekiService.route(x, z, { { x = okimono.ichi.X, z = okimono.ichi.Z } })
		local size = okimono.chiiki.size
		local chiiki = { x = 0, z = 0, sizeX = size.X, sizeZ = size.Z }
		if Wana.kowashiniIkuKa(true, true, michisujiOf(route), michisujiOf(okimonoRoute), chiiki) then
			kowashini[butai.id] = id
			return { x = okimono.ichi.X, z = okimono.ichi.Z }
		end
	end
	return nil
end

-- 型の当たりの呪い（#414。判定の欄 Noroi。瀬織の呪いの釘）: 当たった操作キャラ player へ、罠と同じ呪いの行 name を掛ける
-- （掛け方・解け方・窓口 DumpWana の noroi・ロビーへ戻る時に外すのは罠の呪いと同じ。予兆の点滅と一言は型の側にあるので
-- 出さない）。sho は型を出した将（記録 KataNoroi に残す）。行が無いかキャラクターが無ければ掛けずに false
function WanaService.kataNoroi(name: string, player: Player, sho: string?): boolean
	local noroi = Wana.noroiOf(name)
	local character = player.Character
	if not noroi or not character then
		nokosu("KataNoroiNashi", `{sho or "-"}:{name}:{player.Name}`)
		return false
	end
	noroiWoKakeru(name, noroi, playerKeyOf(player), character)
	nokosu("KataNoroi", `{sho or "-"}:{name}:{player.Name}`)
	return true
end

-- 型の当たりの呪い（#511）の将の側: まともに当たった味方の将 joninId へ、罠と同じ呪いの行 name を掛ける（操作キャラの
-- kataNoroi と同じ行・同じ掛け方。光と一言は罠の呪いの将と同じ shoNiKakeru）。行が無ければ掛けずに false
function WanaService.kataNoroiSho(name: string, joninId: string, sho: string?): boolean
	local noroi = Wana.noroiOf(name)
	if not noroi then
		nokosu("KataNoroiNashi", `{sho or "-"}:{name}:{joninId}`)
		return false
	end
	shoNiKakeru(name, noroi, joninId, true)
	nokosu("KataNoroi", `{sho or "-"}:{name}:{joninId}`)
	return true
end

function WanaService.start()
	registerDebugCommands()
	HoshinService.setWanaProvider(WanaService.kowasuIchiOf)
	KyotenService.addTaikyuListener(onTaikyuChanging)
	PlayerService.addModifierProvider(noroiModifiersOf)
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	task.spawn(function()
		local mae = os.clock()
		while true do
			task.wait(INTERVAL)
			local now = os.clock()
			local dt = now - mae
			mae = now
			local ok, problem = pcall(susumeru, dt)
			if not ok then
				warn(`[Wana] 罠を進めるのに失敗した: {problem}`)
			end
		end
	end)
end

return WanaService
