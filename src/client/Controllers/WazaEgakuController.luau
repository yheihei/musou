--!strict
-- プレイヤーの技の見た目（src/client/WazaEgaku の描き手。刃の C4 の爆煙と火遁 #579、酉花の毒の C4 #581 と毒手裏剣 #580、
-- 武器種と奥義ごとの層 KataWaza #596、チャージの溜めの合図 Tame）を、行動の Attribute（Action・ActionStep・
-- ActionDuration・ActionStartedAt）とサーバーの時間軸（GetServerTimeNow）から、自分とほかのプレイヤーの分を自分の画面で描く。
-- 判定と命中はサーバーだけが決め、ここは見た目だけ。描き手は条件（joken）で選ぶ（人物 ID の分岐は書かない）。
--
-- - 行動を始めたら（ActionStartedAt が変わったら）、KogekiYotei で攻撃の速さに合わせたタイムラインを引き、条件に合う描き手を始める
-- - 描き手の続ける秒（tsuzukuKara）より前に次の行動が始まったら、描き手の yameru を呼ぶ（キャンセル・被弾）
-- - 体が消えたか倒れたら yameru を呼んで終える。消えた体の台は描き手の wasureru で消す
-- - 確かめる用に、workspace の Folder の WazaEgaku の Attribute に、始めた数（Kaisu）と、1 フレームに掛かった秒の最大（SaidaiMs）を書く

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Characters = require(ReplicatedStorage.Shared.Characters)
local KogekiYotei = require(ReplicatedStorage.Shared.KogekiYotei)
local KataEnshutsuController = require(script.Parent.KataEnshutsuController)
local WazaEgakuDogu = require(script.Parent.Parent.WazaEgakuDogu)

type Egakite = WazaEgakuDogu.Egakite

local WazaEgakuController = {}

local EGAKITE: { Egakite } = {
	require(script.Parent.Parent.WazaEgaku.Bakuen) :: Egakite,
	require(script.Parent.Parent.WazaEgaku.Katon) :: Egakite,
	require(script.Parent.Parent.WazaEgaku.DokuShuriken) :: Egakite,
	require(script.Parent.Parent.WazaEgaku.KataWaza) :: Egakite,
	require(script.Parent.Parent.WazaEgaku.Tame) :: Egakite,
}

type Ima = {
	character: Model,
	hajime: number,
	kai: WazaEgakuDogu.Kai,
	yameta: boolean,
}

local imaList: { Ima } = {}
local lastHajime: { [Model]: number } = {}
local saidai = 0

-- キャラクターの ID。見た目を当てた後はキャラクターの Attribute に、その前は Player の Attribute にある
local function characterIdOf(character: Model, player: Player): string
	for _, source in { character, player } :: { Instance } do
		local id = source:GetAttribute("CharacterId")
		if type(id) == "string" and Characters.get(id) then
			return id
		end
	end
	return Characters.DEFAULT_ID
end

local function rootOf(character: Model): BasePart?
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if character.Parent == nil or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return root
end

local function shiru(character: Model, player: Player, hajime: number, now: number)
	local action = character:GetAttribute("Action")
	local root = rootOf(character)
	if type(action) ~= "string" or not root then
		return
	end
	local id = characterIdOf(character, player)
	local definition = Characters.get(id)
	if not definition then
		return
	end
	local step = character:GetAttribute("ActionStep")
	local duration = character:GetAttribute("ActionDuration")
	local dan = if type(step) == "number" then step else nil
	local timeline = KogekiYotei.of(id, action, dan, if type(duration) == "number" then duration else nil)
	if not timeline then
		return
	end
	local bamen: WazaEgakuDogu.Bamen = {
		character = character,
		root = root,
		characterId = id,
		definition = definition,
		action = action,
		step = dan,
		timeline = timeline,
	}
	for _, egakite in EGAKITE do
		if egakite.joken(bamen) then
			local kai = egakite.hajime(bamen)
			-- 終わった後に知った技（読み込みの遅れ・入り直し）は出さない
			if now - hajime > kai.tsuzukuKara + 0.25 then
				kai.yameru(now - hajime)
				continue
			end
			table.insert(imaList, { character = character, hajime = hajime, kai = kai, yameta = false })
			local folder = WazaEgakuDogu.folderOf()
			folder:SetAttribute("Kaisu", (folder:GetAttribute("Kaisu") or 0) :: number + 1)
			-- 遅れて知った技は、今の秒まで進めておく
			kai.koshin(math.max(now - hajime, 0), root)
		end
	end
end

local function mimawaru(now: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local hajime = character and character:GetAttribute("ActionStartedAt")
		if character and character.Parent and type(hajime) == "number" and lastHajime[character] ~= hajime then
			lastHajime[character] = hajime
			for _, ima in imaList do
				if ima.character == character and not ima.yameta and hajime - ima.hajime < ima.kai.tsuzukuKara then
					ima.yameta = true
					ima.kai.yameru(now - ima.hajime)
				end
			end
			shiru(character, player, hajime, now)
		end
	end
	for character in lastHajime do
		if character.Parent == nil then
			lastHajime[character] = nil
			for _, egakite in EGAKITE do
				egakite.wasureru(character)
			end
		end
	end
end

local function update()
	local hajime = os.clock()
	local now = workspace:GetServerTimeNow()
	mimawaru(now)
	if #imaList > 0 then
		local nokori: { Ima } = {}
		for _, ima in imaList do
			local root = rootOf(ima.character)
			local tsuzuku = false
			if root then
				tsuzuku = ima.kai.koshin(now - ima.hajime, root)
			elseif not ima.yameta then
				ima.yameta = true
				ima.kai.yameru(now - ima.hajime)
			end
			if tsuzuku then
				table.insert(nokori, ima)
			end
		end
		imaList = nokori
		local ms = (os.clock() - hajime) * 1000
		if ms > saidai then
			saidai = ms
			WazaEgakuDogu.folderOf():SetAttribute("SaidaiMs", math.floor(ms * 100) / 100)
		end
	end
end

function WazaEgakuController.start()
	WazaEgakuDogu.dogu = KataEnshutsuController.DOGU
	WazaEgakuDogu.kataNoEgakite = KataEnshutsuController.egakiteWo
	WazaEgakuDogu.folderOf()
	RunService.Heartbeat:Connect(update)
end

return WazaEgakuController
