--!strict
-- 兵站線と孤立を戦場に反映する。拠点の所属（KyotenService）とつながりから、軍ごとに兵站線につながった拠点と
-- 孤立した拠点を求め直す。計算は ReplicatedStorage.Shared.Heitansen にある。
--
-- - 出撃したステージの拠点ができたとき（KyotenService.loaded）に配置のつながりを読んで求める。
--   決着とロビーのフェーズへの戻りで片付ける
-- - 拠点が制圧されたとき（KyotenService.seiatsu）、つながりを通れなくしたときと戻したとき、
--   孤立しない拠点を指定したときと外したときに求め直す
-- - つながりは軍ごとに通れなくできる（落石は、使った軍の相手の軍の兵站線だけを切る。#114 の PM判断 2026-10-24 から岩は両軍の
--   移動を止めるが、兵站線と孤立と士気は相手の軍だけ）
-- - 孤立しない拠点（兵糧庫）は、兵站線が切れても孤立しない。そこから先へは兵站線を延ばさない。
--   本陣から切れた兵糧庫どうしのつながりは兵站線に入れない（線は灰色で、末端に数えない。Heitansen.gunOf）。
--   指定は拠点が制圧されると外れる
-- - 孤立は KyotenService.setKoritsuProvider で渡し、拠点の Attribute の Koritsu・NeverIsolated で複製する。守備の補充は、両軍とも
--   孤立で変わらない（本人 2026-11-29「孤立のデメリットは弱体化のみ」「味方拠点も同じにして」）
-- - 弱体を掛けない軍（menjo。#202 の段の効果 SetsudanMenjo）は、兵站線が切れていても孤立していない時と同じに扱う。決まりは
--   ReplicatedStorage.Shared.HeitanSetsudan の「弱体の免除」で、表はここが持つ。KyotenService へ渡す孤立
--   （「孤立」の札・Attribute の Koritsu）は免除を入れた扱い（koritsuAtsukai）、支配エリアと切断の倍率は ShihaiAreaService が同じ表で
--   決める。兵站線そのもの（kekka・isKoritsu・isConnected・線の色・末端）は変えないので、台詞の「孤立した」は重ねて出ない
-- - 孤立として扱わないステージ（Stages.luau の koritsuNashi。#212、本人 2026-11-29「伊賀2は拠点の孤立オフ」「敵拠点も孤立なし」）は、
--   拠点ができた時から両軍を常時の免除（jojiMenjo。HeitanSetsudan.luau の「常時の免除」）に入れる。最初に兵站線を求める前に
--   入れるので、開始時から孤立している拠点（伊賀2 の味方拠点・脱出地点）も 1 度も孤立として複製されない。段の効果や窓口で
--   「また掛ける」にしても外れない。「孤立した」の台詞（koritsuShirase）と方針の判断（HoshinService が jojiMenjoKa を読む）も
--   孤立として扱わない。再出撃する拠点の候補（SaishutsugekiService）と秘計の判断は兵站線のまま
-- - 拠点が自分の軍の兵站線の末端か（Heitansen.isMattan）を isMattan で引ける（秘計の判断の兵糧庫が使う）
-- - つながりごとに ReplicatedStorage.Tsunagari の下へ Haichi.pairKey の名前（拠点A-拠点B）で Configuration を置き、
--   Attribute で両端（KyotenA・KyotenB）・入っている兵站線の軍（Heitansen。どちらにも入っていなければ無し）・
--   通れない軍（BlockedMikatagun・BlockedTekigun）・KyotenA から KyotenB へたどる経由点（KeiyutenCount と
--   Keiyuten1、Keiyuten2…。Vector2 の X と Y にワールドの X と Z）を複製する
-- - 兵站だけのつながり（配置の heitanTsunagari。#159）は、兵站線と孤立の計算と複製には入れ、Attribute の HeitanDake を
--   true にする。道ではないので、道筋の一覧（michiList。兵站切断の分類の図の幾何）には入れない
-- - 求め直したら changed で知らせる
-- - つながりが入っている兵站線の軍は gunOf で引ける（秘計の判断の落石）
-- - 窓口の ShowHeitansen で、つながりの道筋を、入っている兵站線の軍の色の線で出す（確認用）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local HeitanSetsudan = require(ReplicatedStorage.Shared.HeitanSetsudan)
local Heitansen = require(ReplicatedStorage.Shared.Heitansen)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local KyotenService = require(script.Parent.KyotenService)
local StageService = require(script.Parent.StageService)

local HeitansenService = {}

-- つながりの Attribute を置くフォルダ（ReplicatedStorage の下）の名前
HeitansenService.FOLDER = "Tsunagari"

-- 確認用の線の太さと、地面から浮かせる高さ（スタッド）
local LINE_WIDTH = 1
local LINE_LIFT = 1
-- どちらの兵站線にも入っていないつながりの線の色
local LINE_COLOR = Color3.fromRGB(160, 160, 160)

-- 出撃したステージのつながり（通れない軍を持つ）
local tsunagariList: { Heitansen.Tsunagari } = {}
-- つながりのキー（Haichi.pairKey）から引く、kyotenA から kyotenB へたどる道筋の経由点
local keiyutenOf: { [string]: { Vector3 } } = {}
-- 兵站だけのつながりのキー（歩けない。#159）
local heitanDake: { [string]: boolean } = {}
-- つながりのキーと軍から引く、通れなくしている障害の位置（落石の岩の中心。障害の id から引く）。窓口の BlockTsunagari は位置を持たない
local shogaiOf: { [string]: { [Gun.Gun]: { [string]: { x: number, z: number } } } } = {}
-- 孤立しない拠点
local neverIsolated: { [string]: boolean } = {}
-- 弱体を掛けない軍（#202。HeitanSetsudan.luau の「弱体の免除」）。常時の免除の軍も入る。出撃が終わると空に戻す
local menjo: HeitanSetsudan.Menjo = {}
-- 常時の免除の軍（#212。孤立として扱わないステージの両軍。HeitanSetsudan.luau の「常時の免除」）。出撃が終わると空に戻す
local jojiMenjo: HeitanSetsudan.Menjo = {}
-- 最後に求めた兵站線。出撃していなければ nil
local result: Heitansen.Result? = nil
local folder: Folder
local lineFolder: Folder? = nil
local showLines = false

local changedEvent = Instance.new("BindableEvent")
-- 兵站線を求め直したときに発火する
HeitansenService.changed = changedEvent.Event

local function findTsunagari(kyotenA: string, kyotenB: string): Heitansen.Tsunagari?
	local key = Haichi.pairKey(kyotenA, kyotenB)
	for _, tsunagari in tsunagariList do
		if Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB) == key then
			return tsunagari
		end
	end
	return nil
end

-- 拠点が gun の軍の兵站線につながっているか。所属が gun でない拠点と、出撃していないときは false
function HeitansenService.isConnected(gun: Gun.Gun, kyotenId: string): boolean
	local current = result
	return current ~= nil and Heitansen.isConnected(current, gun, kyotenId)
end

-- 拠点が自分の軍の兵站線から孤立しているか。拠点が無いときと、出撃していないときは false
function HeitansenService.isKoritsu(kyotenId: string): boolean
	local current = result
	local kyoten = KyotenService.get(kyotenId)
	return current ~= nil and kyoten ~= nil and current[kyoten.gun].isolated[kyotenId] == true
end

-- 弱体を掛けない軍の表（読むだけ。ShihaiAreaService が切断の倍率と支配エリアに使う）
function HeitansenService.menjo(): HeitanSetsudan.Menjo
	return menjo
end

-- 拠点を孤立した拠点として扱うか（「孤立」の札。KyotenService.isKoritsu）。兵站線から孤立していても、
-- 弱体を掛けない軍の拠点は false
function HeitansenService.koritsuAtsukai(kyotenId: string): boolean
	local kyoten = KyotenService.get(kyotenId)
	return HeitanSetsudan.koritsuKa(HeitansenService.isKoritsu(kyotenId), if kyoten then kyoten.gun else nil, menjo)
end

-- 軍 gun が常時の免除の軍か（孤立として扱わないステージの軍。#212。HoshinService が方針の判断の拠点に付け、
-- HeitanSetsudanService がプレイヤーの切断と窓口の DumpSetsudanMenjo に使う）
function HeitansenService.jojiMenjoKa(gun: Gun.Gun?): boolean
	return HeitanSetsudan.menjoKa(jojiMenjo, gun)
end

-- 拠点が孤立したと知らせてよいか（戦況の台詞のきっかけ Koritsu。SenkyoSerifuService）。兵站線から孤立していても、常時の免除の
-- 軍の拠点は false（#212）。段の一時の免除（#202）は入れない（掛け外しで「孤立した」を重ねて出さない）
function HeitansenService.koritsuShirase(kyotenId: string): boolean
	local kyoten = KyotenService.get(kyotenId)
	return HeitanSetsudan.koritsuKa(HeitansenService.isKoritsu(kyotenId), if kyoten then kyoten.gun else nil, jojiMenjo)
end

-- 最後に求めた兵站線。出撃していなければ nil（兵站切断の分類の図。ShihaiAreaService）
function HeitansenService.kekka(): Heitansen.Result?
	return result
end

-- 出撃したステージのつながりの道筋と通れない軍（配置の順。兵站切断の分類の図。ShihaiAreaService）
function HeitansenService.michiList(): {
	{
		kyotenA: string,
		kyotenB: string,
		keiyuten: { { x: number, z: number } },
		blocked: { [Gun.Gun]: boolean }?,
		shogai: { [Gun.Gun]: { { x: number, z: number } } }?,
	}
}
	local list = {}
	for _, tsunagari in tsunagariList do
		-- 兵站だけのつながりは道ではない
		if heitanDake[Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)] then
			continue
		end
		local keiyuten = {}
		for _, point in keiyutenOf[Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)] or {} do
			table.insert(keiyuten, { x = point.X, z = point.Z })
		end
		local shogai = {} :: { [Gun.Gun]: { { x: number, z: number } } }
		for gun, ichi in shogaiOf[Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)] or {} do
			local points = {}
			for _, point in ichi do
				table.insert(points, point)
			end
			shogai[gun] = points
		end
		table.insert(list, {
			kyotenA = tsunagari.kyotenA,
			kyotenB = tsunagari.kyotenB,
			keiyuten = keiyuten,
			blocked = tsunagari.blocked,
			shogai = shogai,
		})
	end
	return list
end

-- 拠点が自分の軍の兵站線の末端か（Heitansen.isMattan）。拠点が無いときと、出撃していないときは false
function HeitansenService.isMattan(kyotenId: string): boolean
	local current = result
	local kyoten = KyotenService.get(kyotenId)
	if not current or not kyoten then
		return false
	end
	return Heitansen.isMattan(current, tsunagariList, { id = kyoten.id, gun = kyoten.gun, honjin = kyoten.honjin })
end

-- つながりを兵站線で通れない軍（落石で兵站線を切った軍。岩が止める移動は両軍で、方針の道のりは RakusekiService.tsukoFukaOf）。
-- 出撃したステージにそのつながりが無いか、どの軍も通れるなら空
function HeitansenService.blockedOf(kyotenA: string, kyotenB: string): { [Gun.Gun]: boolean }
	local tsunagari = findTsunagari(kyotenA, kyotenB)
	local blocked = tsunagari and tsunagari.blocked
	return if blocked then table.clone(blocked) else {}
end

-- gun の軍の兵站線につながった拠点の ID を、配置の順に返す
function HeitansenService.connectedOf(gun: Gun.Gun): { string }
	local ids = {}
	for _, kyoten in KyotenService.list() do
		if kyoten.gun == gun and HeitansenService.isConnected(gun, kyoten.id) then
			table.insert(ids, kyoten.id)
		end
	end
	return ids
end

-- つながりが入っている兵站線の軍（つながりの Attribute の Heitansen と同じ。秘計の判断の落石が見る）。
-- どちらの兵站線にも入っていないか、出撃したステージにそのつながりが無ければ nil
function HeitansenService.gunOf(kyotenA: string, kyotenB: string): Gun.Gun?
	local current = result
	local tsunagari = findTsunagari(kyotenA, kyotenB)
	if not current or not tsunagari then
		return nil
	end
	return Heitansen.gunOf(current, tsunagari)
end

-- 地面から少し浮かせた位置
local function lifted(x: number, z: number): Vector3
	return Vector3.new(x, (Ground.heightAt(x, z) or 0) + LINE_LIFT, z)
end

-- つながりの道筋の点（両端の拠点の中心と経由点）。拠点が無ければ空
local function routeOf(tsunagari: Heitansen.Tsunagari): { Vector3 }
	local from = KyotenService.centerOf(tsunagari.kyotenA)
	local to = KyotenService.centerOf(tsunagari.kyotenB)
	if not from or not to then
		return {}
	end
	local points = { lifted(from.x, from.z) }
	for _, point in keiyutenOf[Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)] or {} do
		table.insert(points, lifted(point.X, point.Z))
	end
	table.insert(points, lifted(to.x, to.z))
	return points
end

-- つながりの確認用の線を引き直す
local function drawLine(tsunagari: Heitansen.Tsunagari, gun: Gun.Gun?)
	local container = lineFolder
	if not container then
		return
	end
	local key = Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
	local old = container:FindFirstChild(key)
	if old then
		old:Destroy()
	end
	local line = Instance.new("Folder")
	line.Name = key
	local blocked = tsunagari.blocked
	local anyBlocked = blocked ~= nil and next(blocked) ~= nil
	local points = routeOf(tsunagari)
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local length = (b - a).Magnitude
		if length < 1e-3 then
			continue
		end
		local part = Instance.new("Part")
		part.Name = tostring(index)
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = if gun then Colors.Gun[gun] else LINE_COLOR
		-- 通れない軍のあるつながりは薄く出す
		part.Transparency = if anyBlocked then 0.75 else 0.2
		part.Size = Vector3.new(LINE_WIDTH, LINE_WIDTH, length)
		part.CFrame = CFrame.lookAt((a + b) / 2, b)
		part.Parent = line
	end
	line.Parent = container
end

local function publishTsunagari(tsunagari: Heitansen.Tsunagari, gun: Gun.Gun?)
	local key = Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
	local instance = folder:FindFirstChild(key)
	if not instance then
		local created = Instance.new("Configuration")
		created.Name = key
		created.Parent = folder
		instance = created
	end
	local config = instance :: Instance
	local blocked = tsunagari.blocked or {}
	config:SetAttribute("KyotenA", tsunagari.kyotenA)
	config:SetAttribute("KyotenB", tsunagari.kyotenB)
	config:SetAttribute("Heitansen", gun)
	config:SetAttribute("BlockedMikatagun", blocked.Mikatagun == true)
	config:SetAttribute("BlockedTekigun", blocked.Tekigun == true)
	config:SetAttribute("HeitanDake", heitanDake[key] == true)
	local keiyuten = keiyutenOf[key] or {}
	config:SetAttribute("KeiyutenCount", #keiyuten)
	for index, point in keiyuten do
		config:SetAttribute(`Keiyuten{index}`, Vector2.new(point.X, point.Z))
	end
	if showLines then
		drawLine(tsunagari, gun)
	end
end

-- 兵站線と孤立を求め直し、つながりと拠点を複製し直して知らせる
local function recompute()
	local kyotenList: { Heitansen.Kyoten } = {}
	for _, kyoten in KyotenService.list() do
		table.insert(kyotenList, {
			id = kyoten.id,
			gun = kyoten.gun,
			honjin = kyoten.honjin,
			neverIsolated = neverIsolated[kyoten.id],
		})
	end
	local current = Heitansen.compute(kyotenList, tsunagariList)
	result = current
	for _, tsunagari in tsunagariList do
		publishTsunagari(tsunagari, Heitansen.gunOf(current, tsunagari))
	end
	KyotenService.republish()
	changedEvent:Fire()
end

-- つながりを gun の軍にとって通れなくする（落石）。shogai は塞いでいる障害の id と位置（兵站切断の境目。#101）。
-- 出撃したステージにそのつながりが無ければ false
function HeitansenService.block(
	kyotenA: string,
	kyotenB: string,
	gun: Gun.Gun,
	shogai: { id: string, x: number, z: number }?
): boolean
	local tsunagari = findTsunagari(kyotenA, kyotenB)
	if not tsunagari then
		return false
	end
	local blocked = tsunagari.blocked or {}
	blocked[gun] = true
	tsunagari.blocked = blocked
	if shogai then
		local key = Haichi.pairKey(kyotenA, kyotenB)
		local byGun = shogaiOf[key] or {}
		shogaiOf[key] = byGun
		local ichi = byGun[gun] or {}
		byGun[gun] = ichi
		ichi[shogai.id] = { x = shogai.x, z = shogai.z }
	end
	recompute()
	return true
end

-- つながりを通れないままにして、障害を1つ外す（同じつながりに gun の軍を止める障害が残るとき。残った障害で境目を決め直す）
function HeitansenService.removeShogai(kyotenA: string, kyotenB: string, gun: Gun.Gun, id: string)
	local byGun = shogaiOf[Haichi.pairKey(kyotenA, kyotenB)]
	local ichi = byGun and byGun[gun]
	if ichi then
		ichi[id] = nil
		recompute()
	end
end

-- 通れなくしたつながりを戻す。gun を省くと両軍とも通れるようにする。出撃したステージにそのつながりが無ければ false
function HeitansenService.unblock(kyotenA: string, kyotenB: string, gun: Gun.Gun?): boolean
	local tsunagari = findTsunagari(kyotenA, kyotenB)
	if not tsunagari then
		return false
	end
	local blocked = tsunagari.blocked
	local key = Haichi.pairKey(kyotenA, kyotenB)
	if blocked and gun then
		blocked[gun] = nil
		if shogaiOf[key] then
			shogaiOf[key][gun] = nil
		end
	else
		tsunagari.blocked = nil
		shogaiOf[key] = nil
	end
	recompute()
	return true
end

-- 拠点を孤立しない拠点（兵糧庫）にするか、戻す。出撃したステージにその拠点が無ければ false
function HeitansenService.setNeverIsolated(kyotenId: string, value: boolean): boolean
	if not KyotenService.get(kyotenId) then
		return false
	end
	neverIsolated[kyotenId] = if value then true else nil
	recompute()
	return true
end

-- 軍 gun に兵站切断と孤立の弱体を掛けない（on が true）・また掛ける（false）（#202。段の効果 SetsudanMenjo と窓口）。
-- 兵站線は求め直さず、拠点を複製し直して（Attribute の Koritsu）、changed で知らせる（ShihaiAreaService が支配エリアを求め直す）。
-- 変えたら true。出撃していないときと、同じ値のときは何もせず false。常時の免除の軍（#212）は、on が false でも外れない
function HeitansenService.setMenjo(gun: Gun.Gun, on: boolean): boolean
	local atai = HeitanSetsudan.menjoAtai(on, gun, jojiMenjo)
	if result == nil or (menjo[gun] == true) == atai then
		return false
	end
	menjo[gun] = if atai then true else nil
	KyotenService.republish()
	changedEvent:Fire()
	return true
end

-- 片付ける
local function clear()
	table.clear(tsunagariList)
	table.clear(keiyutenOf)
	table.clear(heitanDake)
	table.clear(shogaiOf)
	table.clear(neverIsolated)
	table.clear(menjo)
	table.clear(jojiMenjo)
	result = nil
	folder:ClearAllChildren()
	local container = lineFolder
	if container then
		container:ClearAllChildren()
	end
end

-- 出撃したステージの拠点ができたら、配置のつながりを読んで求める。孤立として扱わないステージ（#212）は、求める前に両軍を
-- 常時の免除に入れる
local function onLoaded(stageId: string)
	clear()
	local loaded = KyotenService.getHaichi()
	if not loaded then
		return
	end
	local stage = Stages.definitions[stageId]
	jojiMenjo = HeitanSetsudan.jojiMenjoOf(stage ~= nil and stage.koritsuNashi == true)
	for gun in jojiMenjo do
		menjo[gun] = true
	end
	for _, tsunagari in loaded.tsunagari do
		table.insert(tsunagariList, { kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB, blocked = nil })
		keiyutenOf[Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)] = table.clone(tsunagari.keiyuten)
	end
	for _, tsunagari in loaded.heitanTsunagari do
		local key = Haichi.pairKey(tsunagari.kyotenA, tsunagari.kyotenB)
		table.insert(tsunagariList, { kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB, blocked = nil })
		keiyutenOf[key] = table.clone(tsunagari.keiyuten)
		heitanDake[key] = true
	end
	recompute()
end

-- 拠点が制圧されたら、兵糧庫の指定を外して求め直す
local function onSeiatsu(kyotenId: string)
	if not result then
		return
	end
	neverIsolated[kyotenId] = nil
	recompute()
end

local function sortedKeys(set: { [string]: boolean }): { string }
	local keys = {}
	for key in set do
		table.insert(keys, key)
	end
	table.sort(keys)
	return keys
end

-- gun の軍の兵站線の末端の拠点の ID を、名前の順に返す
local function mattanOf(current: Heitansen.Result, gun: Gun.Gun): { string }
	local ids = {}
	for _, kyoten in KyotenService.list() do
		local item = { id = kyoten.id, gun = kyoten.gun, honjin = kyoten.honjin }
		if kyoten.gun == gun and Heitansen.isMattan(current, tsunagariList, item) then
			table.insert(ids, kyoten.id)
		end
	end
	table.sort(ids)
	return ids
end

local function describe(): { [string]: any }
	local current = result
	local guns = {}
	for _, gun in Gun.list do
		guns[gun] = if current
			then {
				connected = sortedKeys(current[gun].connected),
				honjinConnected = sortedKeys(current[gun].honjinConnected),
				isolated = sortedKeys(current[gun].isolated),
				mattan = mattanOf(current, gun),
			}
			else nil
	end
	local tsunagari = {}
	for _, item in tsunagariList do
		local blocked = {}
		for _, gun in Gun.list do
			if item.blocked and item.blocked[gun] then
				table.insert(blocked, gun)
			end
		end
		table.insert(tsunagari, {
			pair = Haichi.pairKey(item.kyotenA, item.kyotenB),
			heitansen = if current then Heitansen.gunOf(current, item) else nil,
			blocked = blocked,
			heitanDake = heitanDake[Haichi.pairKey(item.kyotenA, item.kyotenB)] == true,
		})
	end
	return {
		Mikatagun = guns.Mikatagun,
		Tekigun = guns.Tekigun,
		tsunagari = tsunagari,
		neverIsolated = sortedKeys(neverIsolated),
	}
end

local function readGun(value: unknown): Gun.Gun
	if not Gun.isGun(value) then
		error("軍は Mikatagun か Tekigun で指定する", 0)
	end
	return value :: Gun.Gun
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpHeitansen",
		"",
		"軍ごとの兵站線につながった拠点（connected。孤立しない拠点を含む）・本陣からたどり着いた拠点（honjinConnected）・"
			.. "孤立した拠点（isolated）・兵站線の末端（mattan）、つながりの状態（heitansen は入っている兵站線の軍）、"
			.. "孤立しない拠点を JSON で返す",
		function()
			return HttpService:JSONEncode(describe())
		end
	)
	DebugCommand.register(
		"BlockTsunagari",
		"<拠点 A> <拠点 B> <通れなくする軍>",
		"つながりをその軍にとって通れなくし、兵站線を求め直す（落石の確認用）",
		function(kyotenA, kyotenB, gun)
			local target = readGun(gun)
			if type(kyotenA) ~= "string" or type(kyotenB) ~= "string" then
				error("つながりの両端の拠点 ID を指定する", 0)
			end
			if not HeitansenService.block(kyotenA, kyotenB, target) then
				return `つながり {kyotenA}-{kyotenB} が出撃したステージに無い`
			end
			return `つながり {Haichi.pairKey(kyotenA, kyotenB)} を {target} にとって通れなくした`
		end
	)
	DebugCommand.register(
		"UnblockTsunagari",
		"<拠点 A> <拠点 B> [軍]",
		"通れなくしたつながりを戻し、兵站線を求め直す。軍を省くと両軍とも通れるようにする（確認用）",
		function(kyotenA, kyotenB, gun)
			local target = if gun ~= nil then readGun(gun) else nil
			if type(kyotenA) ~= "string" or type(kyotenB) ~= "string" then
				error("つながりの両端の拠点 ID を指定する", 0)
			end
			if not HeitansenService.unblock(kyotenA, kyotenB, target) then
				return `つながり {kyotenA}-{kyotenB} が出撃したステージに無い`
			end
			return `つながり {Haichi.pairKey(kyotenA, kyotenB)} を戻した`
		end
	)
	DebugCommand.register(
		"SetNeverIsolated",
		"<拠点 ID> <true|false>",
		"拠点を孤立しない拠点（兵糧庫）にするか戻し、兵站線を求め直す（確認用）",
		function(kyotenId, value)
			local enabled = value == true or value == "true"
			if type(kyotenId) ~= "string" or not HeitansenService.setNeverIsolated(kyotenId, enabled) then
				return `拠点 {tostring(kyotenId)} が出撃したステージに無い`
			end
			return `{kyotenId} を{if enabled
				then "孤立しない拠点にした"
				else "孤立する拠点に戻した"}`
		end
	)
	DebugCommand.register(
		"SetSetsudanMenjo",
		"<軍> <true|false>",
		"軍に兵站切断と孤立の弱体を掛けない（true）・また掛ける（false）（#202 の段の効果 SetsudanMenjo と同じ表。計測用）。"
			.. "値は DumpSetsudanMenjo で読む。上忍と首領の能力値は次の部隊を進める間隔、下忍の個体は次の兵站切断の見回りで変わる。"
			.. "常時の免除の軍（joji。孤立として扱わないステージ。#212）は false にしても外れない",
		function(gun, value)
			local target = readGun(gun)
			local on = value == true or value == "true"
			local changed = HeitansenService.setMenjo(target, on)
			return HttpService:JSONEncode({
				gun = target,
				on = on,
				changed = changed,
				shutsugeki = result ~= nil,
				menjo = sortedKeys(menjo :: any),
				joji = sortedKeys(jojiMenjo :: any),
			})
		end
	)
	DebugCommand.register(
		"ShowHeitansen",
		"<true|false>",
		"つながりの道筋を、入っている兵站線の軍の色の線で出すか、消すかを切り替える（灰色はどちらにも入っていない）",
		function(value)
			showLines = value == true or value == "true"
			if showLines then
				if not lineFolder then
					local created = Instance.new("Folder")
					created.Name = "HeitansenLines"
					created.Parent = workspace
					lineFolder = created
				end
				local current = result
				for _, tsunagari in tsunagariList do
					drawLine(tsunagari, if current then Heitansen.gunOf(current, tsunagari) else nil)
				end
				return `つながり {#tsunagariList} 本の線を出した`
			end
			local container = lineFolder
			if container then
				container:Destroy()
				lineFolder = nil
			end
			return "つながりの線を消した"
		end
	)
end

function HeitansenService.start()
	local created = Instance.new("Folder")
	created.Name = HeitansenService.FOLDER
	created.Parent = ReplicatedStorage
	folder = created

	KyotenService.setKoritsuProvider(function(kyotenId: string): (boolean, boolean)
		return HeitansenService.koritsuAtsukai(kyotenId), neverIsolated[kyotenId] == true
	end)
	KyotenService.loaded:Connect(onLoaded)
	KyotenService.seiatsu:Connect(onSeiatsu)
	StageService.finished:Connect(clear)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	registerDebugCommands()
end

return HeitansenService
