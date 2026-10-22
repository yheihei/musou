--!strict
-- 戦場の部隊をデータで持つ（ADR 0003）。出撃したステージの配置（HaichiService）から部隊を作り、
-- 戦闘のフェーズの間、目的地へ向けて経由点をたどって位置だけを進める。下忍の個体は GeninKotaiService が部隊から出す。
-- 移動の計算は ReplicatedStorage.Shared.Butai、速さ・間隔・士気の初期値は Config.luau の Butai 節にある。
--
-- - 出撃（StageService.started）で、配置の部隊を開始時の拠点の中心に作る。配置の構成が無いステージでは作らない。
--   目的地は HoshinService が配置の方針に沿って決める
-- - 決着（StageService.finished）とロビーのフェーズへの戻りで片付ける
-- - 部隊ごとに ReplicatedStorage.Butai の下へ部隊 ID の名前で Configuration を置き、Attribute で
--   位置（Position。Vector2 の X と Y にワールドの X と Z）・軍（Gun）・兵数（Heisu）・士気（Shiki）・
--   率いる上忍（Jonin）をクライアントへ複製する
-- - 士気は ShikiService が setShikiProvider で渡す関数で、部隊を進める間隔ごとに交戦の計算の前で求め直す。
--   関数が無ければ、Config.luau の Shiki 節の開始時の値のまま（率いる上忍を失うと下がる）
-- - 窓口の ShowButai で、部隊の位置に軍の色の柱と、部隊 ID と兵数を出す（確認用）
-- - 敵味方の部隊が Config.luau の Kosen 節の StartDistance まで近づくと交戦を始め、両部隊はその場で止まる。
--   相手は1部隊ずつで、交戦中の敵の部隊に近づいた部隊はその手前で待つ（組み方は ReplicatedStorage.Shared.Kosen の match）。
--   交戦中は部隊を進める間隔ごとに Kosen.step で押し合わせて兵数を減らし、兵数 0 の部隊は消す。
--   決着したら残った部隊は目的地へ向けて動き出す。交戦の相手は Attribute の Kosen（相手の部隊 ID）で複製する
-- - 交戦中の部隊の出ている下忍の個体のうち、相手の部隊の個体と斬り合っている個体（個体戦の相手を持つ個体。#89 の PM判断
--   2026-10-21。数は setKotaiProvider で登録した関数で引く）は、Kosen.step に入れず、ほかの兵（計算の担当）どうしだけを
--   押し合わせる（Kotaisen.step）。斬り合っている個体の兵数は、個体どうしの攻撃で倒れたときだけ減る（GeninKotaiService が
--   changeHeisu で減らし、noteKotaisen で交戦の損害に数える）。計算の損害は出ていない兵から先に受け、受けきれない分だけ
--   相手を持たない出ている個体を倒れさせる。受け持ちの分け方と二重に減らさない決まりは ReplicatedStorage.Shared.Kotaisen にある
-- - 兵数が減ったら（交戦と changeHeisu）、heisuLost で部隊 ID・軍・減った兵数・その時の部隊の位置を知らせる。
--   下忍の個体が倒れて減ったとき（changeHeisu に倒れた位置を渡したとき）は、倒れた位置も添える。
--   拠点の耐久（KyotenService）はこれを受けて、倒れた位置か部隊の位置で減る（#134）
-- - 交戦の計算で減った兵数のうち、出ていない兵で受けきれずに出ている個体が受ける分は、個体の撃破・秘計・changeHeisu の
--   減少と分けて、addKosenLostListener で登録した関数を兵数を減らした同じ処理の中で呼んで知らせる（GeninKotaiService が
--   出ている個体をその数だけ倒れさせる）。交戦ごとに、交戦を始めてからの交戦の損害（交戦の計算の損害と、個体戦で倒れた個体の数）
--   の合計を持つ（kosenLoss。窓口の DumpKosen の songai）
-- - 潜んでいる伏兵部隊（Butai.fukuhei）は、交戦の相手を決める対象にしない。姿を現したら（reveal）対象にする。
--   潜んでいる間は Attribute の Fukuhei を true にする
-- - 大喝で動揺している部隊は、動揺の間だけ士気を下げる（setDoyo。Butai.doyo）。動揺の間は Attribute の Doyo を true にする
-- - 交戦の押す力には、部隊のいる地点の支配エリアの倍率を掛ける。倍率は ShihaiAreaService が
--   setShihaiAreaProvider で渡す関数で引き、関数が無ければ 1
-- - ミニマップに出す部隊の状態（#119。判断は ReplicatedStorage.Shared.ButaiJotai）も Attribute で複製する。
--   表示名（DisplayName）・状態（Jotai。Shingun・Kosen・Taiki）・交戦中の敵の手前で待っているか（Junban）・
--   進軍の向き（Muki。北から時計回りの度）・行き先の名前（Ikisaki）と、それが迎え撃つ相手の部隊か（Geigeki）・
--   苦戦の基準（KosenHeisu。交戦を始めたときの兵数）・苦戦か（Kusen）・最後の交戦が終わった時刻（KosenOwari。
--   workspace:GetServerTimeNow()）。苦戦の基準は兵数を書くたびに決め直し、相手が替わったら取り直す
-- - 表示名は足したときに決める（ButaiJotai.nameOf）。拠点の守備の部隊（AddSpec の shubi。配置で方針が防衛の
--   上忍のいない部隊と、KyotenService の補充の部隊）は、拠点の名前（Haichi.luau の name。無ければ拠点 ID）を使う。
--   上忍が率いる部隊は、上忍のデータと同じ戦場の名前（Characters.senjoNameOf。部隊の軍で決める）で「敵将1の部隊」にする（#119）
-- - 待つか動く理由（#102・#119。コードは Hoshin.luau の Riyu）を Attribute の Riyu で複製する。交戦中の敵の手前で待っていれば
--   Junban、潜んでいる伏兵部隊は Senpuku、ほかは方針の判断（HoshinService が setRiyu で渡す）。判断で動かさない守備の部隊が
--   目的地を持たなければ Shubi。どれでもなければ無し。交戦中も判断の理由（攻略・突破など）を残す。
--   判断が目指す拠点の名前を Attribute の Mokuhyo で複製する（再接続・撤退・突破の行き先など。次に向かう拠点の Ikisaki と別）
-- - 撤退する部隊は、ridatsu で交戦と順番待ちから離れる（#102）。離れた相手とは RidatsuTime の間、交戦を始めず、
--   手前で待つ理由にもしない（Kosen.match の apart）。ほかの相手（帰り道を塞ぐ相手）とはふだんどおり交戦する。
--   撤退か突破で動く間は、HoshinService が keepRidatsu で離れたままの間を判断ごとに延ばす（今の交戦はやめさせない）
-- - 部隊を外す前に、setRemoveHook で登録した関数を、外す前の部隊と外し方（伏兵の期限は Henkyaku、ほかは Haiso）で呼ぶ
--   （軍団の帳簿を使うステージ（今は全ステージ）の間だけ GundanService が登録する。#181。登録していなければ帳簿の外のまま）
-- - 拠点の守備の部隊がとどまる位置を、拠点の中心から差し替えられる（setShubiIchi。#134 の本陣の守備と首領を離す比較で
--   HonjinBunriService が使う）。差し替えている拠点へ守備の部隊を向かわせるとき（moveToKyoten）はその位置を目指し、
--   補充で作る守備の部隊もその位置に作る（KyotenService が shubiIchiOf で引く）。決着とロビーへの戻りで外す
-- - 道の障壁（#129 の可逆の試験。MichiShohekiService）を置いている間は、目的地と経由点（setMokutekichi・moveToKyoten）を
--   通れる範囲の中だけを通る道筋に直し（範囲の外の点は中へ寄せ、まっすぐ行けない区間は壁を回り込む）、足す部隊の位置
--   （add。伏兵部隊も）を範囲の中へ寄せる。部隊のデータが壁を越えて、近くの個体と壁を挟んで食い違わないようにする。
--   障壁を置いたとき（MichiShohekiService.changed）は、今の道筋を直し直し、範囲の外で止まっている部隊を範囲の中へ向かわせる

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local ButaiJotai = require(ReplicatedStorage.Shared.ButaiJotai)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Kosen = require(ReplicatedStorage.Shared.Kosen)
local Kotaisen = require(ReplicatedStorage.Shared.Kotaisen)
local Minimap = require(ReplicatedStorage.Shared.Minimap)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local HaichiService = require(script.Parent.HaichiService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local StageService = require(script.Parent.StageService)

-- 部隊を足すときの中身
export type AddSpec = {
	-- 部隊 ID。省くと Tsuika1、Tsuika2… を振る
	id: string?,
	gun: Gun.Gun,
	heisu: number,
	position: Butai.Point,
	jonin: string?,
	-- 今いる拠点
	kyoten: string?,
	-- 潜んでいる伏兵部隊として足すか
	fukuhei: boolean?,
	-- 拠点 kyoten の守備の部隊か（表示名を「{拠点の名前}の守備」にする。率いる上忍がいれば上忍の名前が先）
	shubi: boolean?,
}

-- 交戦中の組。端数は Kosen.step が次の計算へ持ち越す損害
type KosenState = {
	a: string,
	b: string,
	fractionA: number,
	fractionB: number,
	-- 交戦を始めてからの交戦の計算で減った兵数の合計
	lossA: number,
	lossB: number,
	-- 交戦を始めてから、個体戦で相手の個体に倒された個体の数（GeninKotaiService が noteKotaisen で知らせる）
	kotaiLossA: number,
	kotaiLossB: number,
	-- 交戦を始めたときの兵数（窓口の確認用）
	kaishiA: number,
	kaishiB: number,
	-- 最後の計算の、出ている個体の数と、そのうち個体戦の相手を持つ数（窓口の確認用）
	kotaiA: Kotaisen.Kotai,
	kotaiB: Kotaisen.Kotai,
	-- 交戦を始めた時刻（os.clock）
	startedAt: number,
}

-- 部隊の交戦の様子（窓口の DumpKosenKotai の確認用。kosenDetail）
export type KosenDetail = {
	-- 交戦を始めたときの兵数
	kaishi: number,
	-- 交戦を始めてからの、交戦の計算で減った兵数と、個体戦で相手の個体に倒された個体の数
	shukei: number,
	kotaisen: number,
	-- 最後の計算の、出ている個体の数と、そのうち個体戦の相手を持つ数
	kotai: number,
	kirikomi: number,
}

-- 交戦の計算の損害のうち、出ている個体が受ける分を受ける関数。部隊 ID・軍・個体が受ける数・交戦の相手の部隊 ID を受け取る
export type KosenLostListener = (id: string, gun: Gun.Gun, loss: number, aite: string) -> ()

-- 部隊を外すときの残りの扱い。敗走（Haiso。兵数 0・陥落・窓口）か、返却（Henkyaku。潜んだまま期限が切れた伏兵部隊）
export type RemoveMode = "Haiso" | "Henkyaku"

-- 部隊を外す前に呼ぶ関数。外す前の部隊と外し方を受け取る
export type RemoveHook = (butai: Butai.Butai, mode: RemoveMode) -> ()

local ButaiService = {}

-- 部隊の Attribute を置くフォルダ（ReplicatedStorage の下）の名前
ButaiService.FOLDER = "Butai"

-- 確認用の柱の大きさ（スタッド）
local MARKER_HEIGHT = 14
local MARKER_WIDTH = 6
-- 士気をこれ未満しか変えないときは複製し直さない
local SHIKI_EPSILON = 0.01

-- 足した順の部隊
local butaiList: { Butai.Butai } = {}
-- 出撃したステージの配置。拠点の中心とつながりの経由点を引く
local haichi: HaichiService.Loaded? = nil
local folder: Folder
local markerFolder: Folder? = nil
local showMarkers = false
-- 窓口で足す部隊に振る番号
local nextTsuika = 1
-- 交戦中の組と、部隊 ID から引く交戦の相手
local kosenList: { KosenState } = {}
local aiteOf: { [string]: string } = {}
-- 交戦中の敵の部隊の手前で待っている部隊
local waiting: { [string]: boolean } = {}
-- 部隊の今の士気を返す関数（ShikiService が渡す）
local shikiProvider: ((Butai.Butai) -> number)? = nil
-- 部隊の交戦の押す力に掛ける支配エリアの倍率を返す関数（ShihaiAreaService が渡す）
local shihaiAreaProvider: ((Butai.Butai) -> number)? = nil
-- 交戦の計算の損害を出ている個体が受けるときに呼ぶ関数（GeninKotaiService が登録する）
local kosenLostListeners: { KosenLostListener } = {}
-- 部隊 ID から、出ている下忍の個体の数と、そのうち個体戦の相手を持つ数を引く関数（GeninKotaiService が登録する）。無ければ 0
local kotaiProvider: ((butaiId: string) -> Kotaisen.Kotai)? = nil
-- 部隊を外す前に呼ぶ関数（軍団の帳簿を使う間だけ GundanService が登録する）
local removeHook: RemoveHook? = nil
-- 部隊 ID から引く表示名。部隊を外しても残し（迎え撃ちの行き先がしばらく名前で引く）、片付けで消す
local displayNames: { [string]: string } = {}
-- 出撃したステージの拠点 ID から引く、拠点の名前（Haichi.luau の name。無ければ拠点 ID）
local kyotenNames: { [string]: string } = {}
-- 部隊 ID から引く、苦戦の基準（今の交戦の相手と、その相手との交戦を始めたときの兵数）
local kijunOf: { [string]: ButaiJotai.Kijun } = {}
-- 部隊 ID から引く、最後の交戦が終わった時刻（workspace:GetServerTimeNow()）
local owariAt: { [string]: number } = {}
-- 部隊 ID から引く、迎え撃ちに向かっている相手の部隊 ID（方針の判断が setMokutekichi で渡す）
local geigekiOf: { [string]: string } = {}
-- 部隊 ID から引く、方針の判断の待つか動く理由と、判断が目指す拠点 ID（HoshinService が setRiyu で渡す。#102）
local riyuOf: { [string]: string } = {}
local mokuhyoOf: { [string]: string } = {}
-- 拠点の守備の部隊として足した部隊（AddSpec の shubi）。判断の理由が無くて目的地も無ければ、理由を Shubi にする
local shubiOf: { [string]: boolean } = {}
-- 守備の部隊として足した部隊 ID から引く、守る拠点 ID（AddSpec の kyoten）
local shubiKyotenOf: { [string]: string } = {}
-- 拠点 ID から引く、守備の部隊がとどまる位置の差し替え（setShubiIchi。無ければ拠点の中心）
local shubiIchi: { [string]: Butai.Point } = {}
-- 部隊 ID から引く、撤退で交戦と順番待ちから離れている間の終わりの時刻（os.clock）と、離れた相手の部隊 ID（#102）
type Ridatsu = {
	untilTime: number,
	aite: { [string]: boolean },
}
local ridatsuOf: { [string]: Ridatsu } = {}

local kosenStartedEvent = Instance.new("BindableEvent")
-- 交戦を始めたときに、2つの部隊 ID で発火する
ButaiService.kosenStarted = kosenStartedEvent.Event
local kosenSettledEvent = Instance.new("BindableEvent")
-- 交戦が決着したときに、2つの部隊 ID と勝者（Kosen.Winner の A・B・Draw）で発火する。
-- 兵数 0 の部隊は同じ間隔のうちに消すので、受け取った時点で ButaiService.get が nil を返すことがある
ButaiService.kosenSettled = kosenSettledEvent.Event
local heisuLostEvent = Instance.new("BindableEvent")
-- 部隊の兵数が減ったときに、部隊 ID・軍・減った兵数・減ったときの部隊の位置（Butai.Point）と、下忍の個体が倒れて
-- 減ったときは倒れた位置（Butai.Point。それ以外は nil）で発火する。
-- 兵数 0 になった部隊は同じ間隔のうちに消すので、受け取った時点で ButaiService.get が nil を返すことがある
ButaiService.heisuLost = heisuLostEvent.Event

local function find(id: string): (Butai.Butai?, number?)
	for index, butai in butaiList do
		if butai.id == id then
			return butai, index
		end
	end
	return nil, nil
end

local function pointOf(position: Vector3): Butai.Point
	return { x = position.X, z = position.Z }
end

-- 拠点の中心。出撃したステージの配置に無ければ nil
function ButaiService.kyotenPosition(kyotenId: string): Butai.Point?
	local loaded = haichi
	if not loaded then
		return nil
	end
	for _, kyoten in loaded.kyoten do
		if kyoten.id == kyotenId then
			return pointOf(kyoten.cframe.Position)
		end
	end
	return nil
end

-- 出撃したステージのつながりを、経由点を Butai.Point にして返す
local function tsunagariList(): { Butai.Tsunagari }
	local result = {}
	local loaded = haichi
	if loaded then
		for _, tsunagari in loaded.tsunagari do
			local keiyuten = {}
			for _, point in tsunagari.keiyuten do
				table.insert(keiyuten, pointOf(point))
			end
			table.insert(result, { kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB, keiyuten = keiyuten })
		end
	end
	return result
end

local function updateMarker(butai: Butai.Butai)
	local container = markerFolder
	if not container then
		return
	end
	local marker = container:FindFirstChild(butai.id) :: Part?
	if not marker then
		local created = Instance.new("Part")
		created.Name = butai.id
		created.Anchored = true
		created.CanCollide = false
		created.CanTouch = false
		created.CanQuery = false
		created.CastShadow = false
		created.Material = Enum.Material.Neon
		created.Transparency = 0.3
		created.Size = Vector3.new(MARKER_WIDTH, MARKER_HEIGHT, MARKER_WIDTH)
		created.Color = Colors.Gun[butai.gun]
		local billboard = Instance.new("BillboardGui")
		billboard.Name = "Label"
		billboard.Size = UDim2.fromOffset(160, 40)
		billboard.StudsOffsetWorldSpace = Vector3.new(0, MARKER_HEIGHT / 2 + 3, 0)
		billboard.AlwaysOnTop = true
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.3
		label.Parent = billboard
		billboard.Parent = created
		created.Parent = container
		marker = created
	end
	local part = marker :: Part
	local y = Ground.heightAt(butai.position.x, butai.position.z) or 0
	-- 回さずに立てる（BillboardGui の StudsOffsetWorldSpace をパーツの向きに左右されないようにする）
	part.CFrame = CFrame.new(butai.position.x, y + MARKER_HEIGHT / 2, butai.position.z)
	local label = part:FindFirstChild("Label")
	local text = label and label:FindFirstChild("Text")
	if text and text:IsA("TextLabel") then
		text.Text = `{butai.id} {butai.heisu}`
	end
end

-- 部隊の今の状態（進軍・交戦・待機）と、交戦中の敵の手前で待っているか
local function jotaiOf(butai: Butai.Butai): (ButaiJotai.Jotai, boolean)
	local junban = waiting[butai.id] == true
	return ButaiJotai.jotaiOf(aiteOf[butai.id] ~= nil, junban, butai.mokutekichi ~= nil), junban
end

-- 部隊の行き先の名前と、それが迎え撃つ相手の部隊か。目的地が無いか、名前の無い位置へ向かっていれば nil
local function ikisakiOf(butai: Butai.Butai): (string?, boolean)
	if not butai.mokutekichi then
		return nil, false
	end
	local kyoten = butai.mokutekiKyoten
	if kyoten then
		return kyotenNames[kyoten] or kyoten, false
	end
	local target = geigekiOf[butai.id]
	if target then
		return displayNames[target] or target, true
	end
	return nil, false
end

-- 部隊の待つか動く理由（Hoshin.luau の Riyu のコード）。順番待ち・潜伏・方針の判断の理由・守備の順に見る。無ければ nil
local function riyuOfButai(butai: Butai.Butai, junban: boolean): string?
	if junban then
		return "Junban"
	elseif butai.fukuhei then
		return "Senpuku"
	end
	local riyu = riyuOf[butai.id]
	if riyu then
		return riyu
	end
	if shubiOf[butai.id] and not butai.mokutekichi then
		return "Shubi"
	end
	return nil
end

-- 苦戦の基準を今の交戦の相手と兵数で決め直す。交戦が終わったら、終わった時刻を残す
local function refreshKijun(butai: Butai.Butai): ButaiJotai.Kijun?
	local before = kijunOf[butai.id]
	local kijun = ButaiJotai.updateKijun(before, aiteOf[butai.id], butai.heisu)
	kijunOf[butai.id] = kijun
	if kijun then
		owariAt[butai.id] = nil
	elseif before then
		owariAt[butai.id] = workspace:GetServerTimeNow()
	end
	return kijun
end

-- 部隊の今の状態を Attribute に書いてクライアントへ複製する。確認用の柱を出していれば動かす
local function publish(butai: Butai.Butai)
	local state = folder:FindFirstChild(butai.id)
	if not state then
		local created = Instance.new("Configuration")
		created.Name = butai.id
		created.Parent = folder
		state = created
	end
	local instance = state :: Instance
	instance:SetAttribute("Gun", butai.gun)
	instance:SetAttribute("Position", Vector2.new(butai.position.x, butai.position.z))
	instance:SetAttribute("Heisu", butai.heisu)
	instance:SetAttribute("Shiki", butai.shiki)
	instance:SetAttribute("Jonin", butai.jonin)
	instance:SetAttribute("Kosen", aiteOf[butai.id])
	instance:SetAttribute("Fukuhei", if butai.fukuhei then true else nil)
	instance:SetAttribute("Doyo", if butai.doyo then true else nil)
	-- ミニマップに出す部隊の状態
	local kijun = refreshKijun(butai)
	local jotai, junban = jotaiOf(butai)
	local ikisaki, geigeki = ikisakiOf(butai)
	-- 進軍の向きは、次にたどる経由点（無ければ目的地）への向き
	local nextPoint = butai.keiyuten[1] or butai.mokutekichi
	local muki = if jotai == "Shingun" and nextPoint
		then math.round(Minimap.facingOf(nextPoint.x - butai.position.x, nextPoint.z - butai.position.z))
		else nil
	instance:SetAttribute("DisplayName", displayNames[butai.id] or butai.id)
	instance:SetAttribute("Jotai", jotai)
	instance:SetAttribute("Junban", if junban then true else nil)
	instance:SetAttribute("Muki", muki)
	instance:SetAttribute("Ikisaki", ikisaki)
	instance:SetAttribute("Geigeki", if geigeki then true else nil)
	instance:SetAttribute("KosenHeisu", if kijun then kijun.heisu else nil)
	instance:SetAttribute(
		"Kusen",
		if ButaiJotai.isKusen(jotai, butai.heisu, if kijun then kijun.heisu else nil) then true else nil
	)
	instance:SetAttribute("KosenOwari", owariAt[butai.id])
	instance:SetAttribute("Riyu", riyuOfButai(butai, junban))
	local mokuhyo = mokuhyoOf[butai.id]
	instance:SetAttribute("Mokuhyo", if mokuhyo then kyotenNames[mokuhyo] or mokuhyo else nil)
	if showMarkers then
		updateMarker(butai)
	end
end

local function unpublish(id: string)
	local state = folder:FindFirstChild(id)
	if state then
		state:Destroy()
	end
	local container = markerFolder
	local marker = container and container:FindFirstChild(id)
	if marker then
		marker:Destroy()
	end
end

-- 部隊を足す。同じ ID の部隊がいれば足さずに nil を返す
function ButaiService.add(spec: AddSpec): Butai.Butai?
	local id = spec.id
	if not id then
		while find(`Tsuika{nextTsuika}`) do
			nextTsuika += 1
		end
		id = `Tsuika{nextTsuika}`
		nextTsuika += 1
	end
	local butaiId = id :: string
	if find(butaiId) then
		warn(`ButaiService: 部隊 {butaiId} はすでにいる`)
		return nil
	end
	-- 道の障壁を置いている間は、範囲の中へ寄せる（伏兵部隊や守備の部隊を壁の外に作らない）
	local x, z = spec.position.x, spec.position.z
	if MichiShohekiService.isActive() then
		x, z = MichiShohekiService.clamp(x, z, 0)
	end
	local butai: Butai.Butai = {
		id = butaiId,
		gun = spec.gun,
		position = { x = x, z = z },
		heisu = math.max(math.floor(spec.heisu), 0),
		shiki = Config.Shiki.Initial,
		shikiHosei = 0,
		jonin = spec.jonin,
		mokutekichi = nil,
		keiyuten = {},
		kyoten = spec.kyoten,
		mokutekiKyoten = nil,
		fukuhei = if spec.fukuhei then true else nil,
	}
	local provider = shikiProvider
	if provider then
		butai.shiki = provider(butai)
	end
	-- 率いる上忍の名前は、上忍のデータと同じ戦場の名前（軍と役目の表記つき。首領は部隊を率いない）
	local joninName = if spec.jonin then Characters.senjoNameOf(spec.jonin, spec.gun, false) else nil
	local shubiKyoten = if spec.shubi and spec.kyoten then kyotenNames[spec.kyoten] or spec.kyoten else nil
	displayNames[butaiId] = ButaiJotai.nameOf(butaiId, joninName, spec.fukuhei == true, shubiKyoten)
	shubiOf[butaiId] = if spec.shubi then true else nil
	shubiKyotenOf[butaiId] = if spec.shubi then spec.kyoten else nil
	table.insert(butaiList, butai)
	publish(butai)
	return butai
end

-- 部隊の今の士気を返す関数を登録する。部隊を進める間隔ごとに、交戦の計算の前で全部隊の士気を求め直す
function ButaiService.setShikiProvider(provider: (Butai.Butai) -> number)
	shikiProvider = provider
end

-- 部隊の交戦の押す力に掛ける支配エリアの倍率を返す関数を登録する
function ButaiService.setShihaiAreaProvider(provider: (Butai.Butai) -> number)
	shihaiAreaProvider = provider
end

-- 部隊の交戦の押す力に掛ける支配エリアの倍率。関数が無ければ 1
function ButaiService.shihaiAreaOf(butai: Butai.Butai): number
	local provider = shihaiAreaProvider
	return if provider then provider(butai) else 1
end

-- 部隊 ID の交戦をやめさせる。相手の部隊は交戦していない状態に戻す
local function stopKosen(id: string)
	for index = #kosenList, 1, -1 do
		local state = kosenList[index]
		if state.a == id or state.b == id then
			table.remove(kosenList, index)
			aiteOf[state.a] = nil
			aiteOf[state.b] = nil
			local other = find(if state.a == id then state.b else state.a)
			if other then
				publish(other)
			end
		end
	end
	waiting[id] = nil
end

-- 部隊を外す前に呼ぶ関数を登録する（nil で外す）
function ButaiService.setRemoveHook(hook: RemoveHook?)
	removeHook = hook
end

-- 部隊を外す。交戦中なら相手の部隊を交戦していない状態に戻す。mode は外し方（省くと敗走）。いなければ false
function ButaiService.remove(id: string, mode: RemoveMode?): boolean
	local butai, index = find(id)
	if not butai or not index then
		return false
	end
	local hook = removeHook
	if hook then
		-- 帳簿の失敗で、部隊を外す処理を止めない
		local ok, err = pcall(hook, butai, mode or "Haiso")
		if not ok then
			warn(`ButaiService: 部隊 {id} を外す前の関数が失敗した: {err}`)
		end
	end
	table.remove(butaiList, index)
	stopKosen(id)
	unpublish(id)
	kijunOf[id] = nil
	owariAt[id] = nil
	geigekiOf[id] = nil
	riyuOf[id] = nil
	mokuhyoOf[id] = nil
	shubiOf[id] = nil
	shubiKyotenOf[id] = nil
	ridatsuOf[id] = nil
	return true
end

-- 交戦の相手の部隊 ID。交戦していなければ nil
function ButaiService.aiteOf(id: string): string?
	return aiteOf[id]
end

-- 部隊の表示名（ButaiJotai.nameOf）。足したことの無い部隊 ID なら nil
function ButaiService.displayNameOf(id: string): string?
	return displayNames[id]
end

-- 部隊の今の交戦の組と、部隊が組の a の側か
local function kosenStateOf(id: string): (KosenState?, boolean)
	for _, state in kosenList do
		if state.a == id then
			return state, true
		elseif state.b == id then
			return state, false
		end
	end
	return nil, false
end

-- 部隊の今の交戦で、交戦を始めてからの交戦の損害（交戦の計算で減った兵数と、個体戦で相手の個体に倒された個体の数）の合計。
-- 交戦していなければ nil
function ButaiService.kosenLoss(id: string): number?
	local state, isA = kosenStateOf(id)
	if not state then
		return nil
	end
	return if isA then state.lossA + state.kotaiLossA else state.lossB + state.kotaiLossB
end

-- 部隊の今の交戦の様子（窓口の確認用）。交戦していなければ nil
function ButaiService.kosenDetail(id: string): KosenDetail?
	local state, isA = kosenStateOf(id)
	if not state then
		return nil
	end
	return {
		kaishi = if isA then state.kaishiA else state.kaishiB,
		shukei = if isA then state.lossA else state.lossB,
		kotaisen = if isA then state.kotaiLossA else state.kotaiLossB,
		kotai = if isA then state.kotaiA.deteiru else state.kotaiB.deteiru,
		kirikomi = if isA then state.kotaiA.kirikomi else state.kotaiB.kirikomi,
	}
end

-- 交戦中の部隊の個体が、個体戦で相手の個体に倒されたことを、交戦の損害に数える（兵数は changeHeisu で減らし済み。
-- GeninKotaiService が呼ぶ）。交戦していなければ false
function ButaiService.noteKotaisen(id: string): boolean
	local state, isA = kosenStateOf(id)
	if not state then
		return false
	end
	if isA then
		state.kotaiLossA += 1
	else
		state.kotaiLossB += 1
	end
	return true
end

-- 交戦中の部隊へ戻した個体が受けていたダメージの割合（0〜1）を、交戦の計算の端数に足す（出ていない兵へ体力の減りを
-- 引き継ぐ。GeninKotaiService が個体を部隊へ戻すときに呼ぶ）。交戦していなければ false
function ButaiService.addKosenFraction(id: string, amount: number): boolean
	local state, isA = kosenStateOf(id)
	if not state or amount <= 0 then
		return false
	end
	if isA then
		state.fractionA += amount
	else
		state.fractionB += amount
	end
	return true
end

-- 部隊 ID から、出ている下忍の個体の数と、そのうち個体戦の相手を持つ数を引く関数を登録する。交戦の計算は、個体戦の相手を
-- 持つ個体を入れない
function ButaiService.setKotaiProvider(provider: (butaiId: string) -> Kotaisen.Kotai)
	kotaiProvider = provider
end

-- 交戦の計算の損害を、出ていない兵で受けきれずに出ている個体が受けるときに呼ぶ関数を登録する。部隊 ID・軍・個体が受ける数・
-- 交戦の相手の部隊 ID を受け取る。個体の撃破・秘計・changeHeisu の減少では呼ばない。決着した交戦の最後の損害でも呼ぶ
-- （そのとき aiteOf は nil で、兵数 0 の部隊もまだ消していない）。
-- BindableEvent ではなく兵数を減らした同じ処理の中で呼ぶ。知らせが後の再開に回ると、その間に個体の出し入れが、減った兵数と
-- まだ倒れていない個体の数を比べて、多い分の個体を部隊へ戻してしまうため
function ButaiService.addKosenLostListener(listener: KosenLostListener)
	table.insert(kosenLostListeners, listener)
end

function ButaiService.get(id: string): Butai.Butai?
	return (find(id))
end

-- 足した順の部隊の一覧（表は写し。部隊の表はそのもの）
function ButaiService.list(): { Butai.Butai }
	return table.clone(butaiList)
end

-- 兵数が減ったことを知らせる。shibo は下忍の個体が倒れた位置（個体の撃破で減ったときだけ）
local function notifyLost(butai: Butai.Butai, loss: number, shibo: Butai.Point?)
	if loss > 0 then
		heisuLostEvent:Fire(butai.id, butai.gun, loss, { x = butai.position.x, z = butai.position.z }, shibo)
	end
end

-- 交戦の損害で兵数が減ったことを、登録した関数に知らせる。1つの関数の失敗で、ほかの関数と交戦の処理を止めない
local function notifyKosenLost(butai: Butai.Butai, loss: number, aite: string)
	if loss <= 0 then
		return
	end
	for _, listener in kosenLostListeners do
		local ok, err = pcall(listener, butai.id, butai.gun, loss, aite)
		if not ok then
			warn(`ButaiService: 部隊 {butai.id} の交戦の損害を知らせられなかった: {err}`)
		end
	end
end

-- 兵数を delta だけ増減する。増減した後の兵数を返す。部隊がいなければ nil。減ったら heisuLost で知らせる。
-- silent なら heisuLost で知らせない（拠点の耐久に数えない。爆破罠の爆発）。
-- shibo は下忍の個体が倒れて減ったときの倒れた位置（GeninKotaiService が渡す）。heisuLost に添え、拠点の耐久を倒れた位置で
-- 数えさせる（#134）。渡さなければ部隊の位置だけ（個体の出ていない分を減らす秘計など）
function ButaiService.changeHeisu(id: string, delta: number, silent: boolean?, shibo: Butai.Point?): number?
	local butai = find(id)
	if not butai then
		return nil
	end
	local before = butai.heisu
	local heisu = Butai.changeHeisu(butai, delta)
	publish(butai)
	if not silent then
		notifyLost(butai, before - heisu, shibo)
	end
	return heisu
end

-- 率いる上忍を失わせる。部隊は残し、士気だけを Config.luau の Butai 節の JoninGekihaShiki 下げる。部隊がいなければ false
function ButaiService.loseJonin(id: string): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	Butai.loseJonin(butai, Config.Butai.JoninGekihaShiki)
	publish(butai)
	return true
end

-- 士気を amount だけずっと下げる（奇襲されたときなど）。部隊がいなければ false
function ButaiService.lowerShiki(id: string, amount: number): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	Butai.lowerShiki(butai, amount)
	publish(butai)
	return true
end

-- 大喝で動揺させる（amount だけ士気を下げる）か、動揺を解く（nil を渡す）。士気はすぐ求め直す。部隊がいなければ false
function ButaiService.setDoyo(id: string, amount: number?): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	butai.doyo = amount
	local provider = shikiProvider
	if provider then
		butai.shiki = provider(butai)
	end
	publish(butai)
	return true
end

-- 潜んでいる伏兵部隊を姿を現した部隊にし、交戦の相手を決める対象に戻す。部隊がいないか、潜んでいなければ false
function ButaiService.reveal(id: string): boolean
	local butai = find(id)
	if not butai or not butai.fukuhei then
		return false
	end
	butai.fukuhei = nil
	publish(butai)
	return true
end

-- 道の障壁を置いている間、部隊の目的地と経由点を、今の位置から通れる範囲の中だけを通る道筋に直す（MichiShohekiService.route）。
-- 置いていなければそのまま返す
local function michiOf(
	butai: Butai.Butai,
	mokutekichi: Butai.Point?,
	keiyuten: { Butai.Point }?
): (Butai.Point?, { Butai.Point }?)
	if not mokutekichi or not MichiShohekiService.isActive() then
		return mokutekichi, keiyuten
	end
	local points = table.clone(keiyuten or {})
	table.insert(points, mokutekichi)
	local route = MichiShohekiService.route(butai.position.x, butai.position.z, points)
	local last = table.remove(route)
	if not last then
		return mokutekichi, keiyuten
	end
	return last, route
end

-- 目的地を差し替える。mokutekichi を nil にすると、その場で止まる。aite は迎え撃ちに向かう相手の部隊 ID
-- （ミニマップの行き先に出す）。部隊がいなければ false
function ButaiService.setMokutekichi(
	id: string,
	mokutekichi: Butai.Point?,
	keiyuten: { Butai.Point }?,
	kyoten: string?,
	aite: string?
): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	local michiMokutekichi, michiKeiyuten = michiOf(butai, mokutekichi, keiyuten)
	Butai.setMokutekichi(butai, michiMokutekichi, michiKeiyuten, kyoten)
	geigekiOf[id] = if mokutekichi then aite else nil
	publish(butai)
	return true
end

-- 拠点へ向かわせる。今いる拠点とつながりで結ばれていれば道の経由点をたどり、結ばれていなければまっすぐ向かう。
-- 部隊がいないか、拠点が出撃したステージの配置に無ければ false
function ButaiService.moveToKyoten(id: string, kyotenId: string): boolean
	local butai = find(id)
	local target = ButaiService.kyotenPosition(kyotenId)
	if not butai or not target then
		return false
	end
	-- 守る拠点の守備の部隊は、とどまる位置を差し替えていればその位置へ向かう（#134）
	local ichi = if shubiKyotenOf[id] == kyotenId then shubiIchi[kyotenId] else nil
	if ichi then
		target = { x = ichi.x, z = ichi.z }
	end
	local keiyuten = if butai.kyoten then Butai.keiyutenBetween(tsunagariList(), butai.kyoten, kyotenId) else nil
	local michiTarget, michiKeiyuten = michiOf(butai, target, keiyuten or {})
	Butai.setMokutekichi(butai, michiTarget, michiKeiyuten or {}, kyotenId)
	geigekiOf[id] = nil
	publish(butai)
	return true
end

-- 方針の判断の待つか動く理由（Hoshin.luau の Riyu のコード）と、判断が目指す拠点 ID（無ければ nil）を書いて複製する。
-- nil で外す。部隊がいなければ false
function ButaiService.setRiyu(id: string, riyu: string?, mokuhyo: string?): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	if riyuOf[id] ~= riyu or mokuhyoOf[id] ~= mokuhyo then
		riyuOf[id] = riyu
		mokuhyoOf[id] = mokuhyo
		publish(butai)
	end
	return true
end

-- 交戦中の敵の手前で待っているか（交戦の順番待ち）
function ButaiService.isWaiting(id: string): boolean
	return waiting[id] == true
end

-- 部隊 id が aite の部隊と seconds 秒、交戦を始めず手前で待つ理由にもしないようにする（前の離れた相手は aite に置き換える）
local function setRidatsu(id: string, seconds: number, aite: { string })
	local set: { [string]: boolean } = {}
	for _, aiteId in aite do
		set[aiteId] = true
	end
	ridatsuOf[id] = { untilTime = os.clock() + seconds, aite = set }
end

-- 撤退する部隊を、交戦と順番待ちから離す（#102）。今の交戦をやめさせ（相手は交戦していない状態に戻す）、aite の部隊とは
-- seconds 秒、交戦を始めず手前で待つ理由にもしない（その間は目的地へ進む）。ほかの相手とはふだんどおり交戦する。
-- 兵数・体力は変えない。部隊がいなければ false
function ButaiService.ridatsu(id: string, seconds: number, aite: { string }): boolean
	local butai = find(id)
	if not butai then
		return false
	end
	stopKosen(id)
	setRidatsu(id, seconds, aite)
	publish(butai)
	return true
end

-- 撤退か突破で動く間、離れた相手 aite とは、今から seconds 秒は交戦を始めず手前で待つ理由にもしないままにする（#102 の
-- PM判断 2026-10-21 19:51。HoshinService が判断ごとに延ばし、元の交戦の相手に捕まり直さない）。ridatsu と違い、今の交戦は
-- やめさせない（帰り道を塞ぐ前の相手との交戦は続ける）。兵数・体力は変えない。部隊がいなければ false
function ButaiService.keepRidatsu(id: string, seconds: number, aite: { string }): boolean
	if not find(id) then
		return false
	end
	setRidatsu(id, seconds, aite)
	return true
end

-- 交戦と順番待ちから離れている残りの秒数。離れていなければ nil
function ButaiService.ridatsuRemaining(id: string): number?
	local ridatsu = ridatsuOf[id]
	if not ridatsu then
		return nil
	end
	local remaining = ridatsu.untilTime - os.clock()
	return if remaining > 0 then remaining else nil
end

-- 部隊を拠点の中心へ移し、その拠点に着いたことにする（目的地を外し、交戦と順番待ちをやめさせる。確認用の窓口が使う）。
-- 部隊がいないか、拠点が出撃したステージの配置に無ければ false
function ButaiService.placeAt(id: string, kyotenId: string): boolean
	local butai = find(id)
	local center = ButaiService.kyotenPosition(kyotenId)
	if not butai or not center then
		return false
	end
	stopKosen(id)
	ridatsuOf[id] = nil
	butai.position = { x = center.x, z = center.z }
	butai.kyoten = kyotenId
	Butai.setMokutekichi(butai, nil)
	geigekiOf[id] = nil
	publish(butai)
	return true
end

-- 拠点 kyotenId の守備の部隊がとどまる位置を point に差し替える（nil で外し、拠点の中心に戻す。#134 の比較）。
-- その拠点に着いてとどまっている守備の部隊（交戦・順番待ち・目的地の無いもの）は、データの位置をすぐ移す
-- （出ている下忍の個体は、部隊の位置の周りの自分の位置へ歩いて移る）。移した部隊 ID を返す。拠点が配置に無ければ空
function ButaiService.setShubiIchi(kyotenId: string, point: Butai.Point?): { string }
	local center = ButaiService.kyotenPosition(kyotenId)
	if not center then
		return {}
	end
	shubiIchi[kyotenId] = if point then { x = point.x, z = point.z } else nil
	local target = point or center
	local moved: { string } = {}
	for _, butai in butaiList do
		local staying = butai.kyoten == kyotenId
			and not butai.mokutekichi
			and not aiteOf[butai.id]
			and not waiting[butai.id]
			and not butai.fukuhei
		if shubiKyotenOf[butai.id] == kyotenId and staying then
			butai.position = { x = target.x, z = target.z }
			publish(butai)
			table.insert(moved, butai.id)
		end
	end
	return moved
end

-- 拠点の守備の部隊として足した部隊（AddSpec の shubi）が守る拠点 ID。守備の部隊でなければ nil
function ButaiService.shubiKyotenOf(id: string): string?
	return shubiKyotenOf[id]
end

-- 拠点 kyotenId の守備の部隊がとどまる位置の差し替え。差し替えていなければ nil
function ButaiService.shubiIchiOf(kyotenId: string): Butai.Point?
	local ichi = shubiIchi[kyotenId]
	return if ichi then { x = ichi.x, z = ichi.z } else nil
end

-- 部隊をすべて片付ける
local function clear()
	table.clear(butaiList)
	table.clear(kosenList)
	table.clear(aiteOf)
	table.clear(waiting)
	table.clear(displayNames)
	table.clear(kyotenNames)
	table.clear(kijunOf)
	table.clear(owariAt)
	table.clear(geigekiOf)
	table.clear(riyuOf)
	table.clear(mokuhyoOf)
	table.clear(shubiOf)
	table.clear(shubiKyotenOf)
	table.clear(shubiIchi)
	table.clear(ridatsuOf)
	folder:ClearAllChildren()
	local container = markerFolder
	if container then
		container:ClearAllChildren()
	end
	haichi = nil
	nextTsuika = 1
end

-- 出撃したステージの配置から部隊を作る。配置の構成が無いステージでは作らない
local function onStarted(info: StageService.StartInfo)
	clear()
	local definition = Haichi.get(info.stageId)
	if not definition then
		return
	end
	local loaded = HaichiService.load(info.stageId)
	if not loaded then
		return
	end
	haichi = loaded
	for _, kyoten in definition.kyoten do
		kyotenNames[kyoten.id] = kyoten.name or kyoten.id
	end
	for _, entry in loaded.butai do
		local position = ButaiService.kyotenPosition(entry.kyoten)
		if not position then
			warn(
				`ButaiService: 部隊 {entry.id} の開始時の拠点 {entry.kyoten} の目印が無いので出さない`
			)
			continue
		end
		local heisu = Haichi.heisuOf(info.stageId, entry.id)
		if not heisu or heisu <= 0 then
			warn(`ButaiService: 部隊 {entry.id} の兵数が Config.Butai.Heisu に無いので出さない`)
			continue
		end
		ButaiService.add({
			id = entry.id,
			gun = entry.gun,
			heisu = heisu,
			position = position,
			jonin = entry.jonin,
			kyoten = entry.kyoten,
			-- 方針が防衛の部隊は、始まる拠点の守備の部隊として名付ける
			shubi = entry.hoshin == "Boei",
		})
	end
end

-- 交戦の計算に渡す部隊の片側の様子。軍の強さは交戦の計算の倍率（Kosen 節の GunStrength。味方軍 0.9）で、近くで斬り合う
-- 個体どうしの1撃の倍率（Zensen 節の GunStrength。GeninKotaiService）とは別
local function sideOf(butai: Butai.Butai, fraction: number): Kosen.Side
	return {
		heisu = butai.heisu,
		fraction = fraction,
		shiki = butai.shiki,
		strength = Config.Kosen.GunStrength[butai.gun],
		shihaiArea = ButaiService.shihaiAreaOf(butai),
	}
end

-- 部隊の出ている下忍の個体の数と、そのうち個体戦の相手を持つ数（関数が無ければ 0）
local function kotaiOf(id: string): Kotaisen.Kotai
	local provider = kotaiProvider
	if provider then
		local ok, result = pcall(provider, id)
		if ok then
			return result
		end
	end
	return { deteiru = 0, kirikomi = 0 }
end

-- 交戦中の組を dt 秒押し合わせ、兵数に反映する。個体戦の相手を持つ個体は交戦の計算に入れない（Kotaisen.step。
-- その個体は個体どうしの攻撃で倒れた分だけ兵数を減らすので、二重に減らさない）。決着した組は交戦をやめさせ、
-- 兵数の減少（heisuLost と、出ている個体が受ける交戦の損害）と決着は一覧を回し終えてから知らせる
local function fightAll(dt: number)
	local settled: { { a: string, b: string, winner: Kosen.Winner? } } = {}
	local losses: { { butai: Butai.Butai, loss: number, kotai: number, aite: string } } = {}
	for _, state in table.clone(kosenList) do
		local a, b = find(state.a), find(state.b)
		if not a or not b then
			continue
		end
		local kotaiA, kotaiB = kotaiOf(a.id), kotaiOf(b.id)
		local result = Kotaisen.step(sideOf(a, state.fractionA), sideOf(b, state.fractionB), kotaiA, kotaiB, dt)
		a.heisu = result.a.heisu
		b.heisu = result.b.heisu
		table.insert(losses, { butai = a, loss = result.a.loss, kotai = result.a.kotai, aite = b.id })
		table.insert(losses, { butai = b, loss = result.b.loss, kotai = result.b.kotai, aite = a.id })
		state.kotaiA = kotaiA
		state.kotaiB = kotaiB
		state.fractionA = result.a.fraction
		state.fractionB = result.b.fraction
		state.lossA += result.a.loss
		state.lossB += result.b.loss
		if result.settled then
			local index = table.find(kosenList, state)
			if index then
				table.remove(kosenList, index)
			end
			aiteOf[a.id] = nil
			aiteOf[b.id] = nil
			table.insert(settled, { a = a.id, b = b.id, winner = result.winner })
		end
		publish(a)
		publish(b)
	end
	for _, item in losses do
		notifyLost(item.butai, item.loss)
		notifyKosenLost(item.butai, item.kotai, item.aite)
	end
	for _, item in settled do
		kosenSettledEvent:Fire(item.a, item.b, item.winner)
	end
end

-- 兵数 0 の部隊を消す
local function removeDefeated()
	local defeated = {}
	for _, butai in butaiList do
		if butai.heisu <= 0 then
			table.insert(defeated, butai.id)
		end
	end
	for _, id in defeated do
		ButaiService.remove(id)
	end
end

-- 全部隊の士気を求め直し、変わった部隊を複製する
local function refreshShiki()
	local provider = shikiProvider
	if not provider then
		return
	end
	for _, butai in butaiList do
		local shiki = provider(butai)
		if math.abs(shiki - butai.shiki) >= SHIKI_EPSILON then
			butai.shiki = shiki
			publish(butai)
		end
	end
end

-- 2つの部隊に交戦を始めさせる
local function beginKosen(a: Butai.Butai, b: Butai.Butai)
	aiteOf[a.id] = b.id
	aiteOf[b.id] = a.id
	waiting[a.id] = nil
	waiting[b.id] = nil
	table.insert(kosenList, {
		a = a.id,
		b = b.id,
		fractionA = 0,
		fractionB = 0,
		lossA = 0,
		lossB = 0,
		kotaiLossA = 0,
		kotaiLossB = 0,
		kaishiA = a.heisu,
		kaishiB = b.heisu,
		kotaiA = { deteiru = 0, kirikomi = 0 },
		kotaiB = { deteiru = 0, kirikomi = 0 },
		startedAt = os.clock(),
	})
	publish(a)
	publish(b)
	kosenStartedEvent:Fire(a.id, b.id)
end

-- 距離に関係なく、2つの部隊にすぐ交戦を始めさせる（伏兵の奇襲）。敵味方でないか、どちらかが交戦中か潜んでいるか、
-- 部隊がいなければ false
function ButaiService.startKosen(idA: string, idB: string): boolean
	local a, b = find(idA), find(idB)
	if not a or not b or a.gun == b.gun or aiteOf[a.id] or aiteOf[b.id] or a.fukuhei or b.fukuhei then
		return false
	end
	beginKosen(a, b)
	return true
end

-- 交戦していない部隊どうしで、近づいた敵味方に交戦を始めさせ、交戦中の敵の手前の部隊を待たせる。
-- 潜んでいる伏兵部隊は数えない
local function matchAll()
	local units: { Kosen.Unit } = {}
	local engaged: { [string]: boolean } = {}
	-- 撤退で交戦と順番待ちから離れている部隊と、離れた相手の組（過ぎたものは外す）
	local now = os.clock()
	local apart: { [string]: { [string]: boolean } } = {}
	for id, ridatsu in ridatsuOf do
		if now < ridatsu.untilTime then
			apart[id] = ridatsu.aite
		else
			ridatsuOf[id] = nil
		end
	end
	for _, butai in butaiList do
		if butai.fukuhei then
			continue
		end
		table.insert(units, { id = butai.id, gun = butai.gun, position = butai.position })
		if aiteOf[butai.id] then
			engaged[butai.id] = true
		end
	end
	local match = Kosen.match(units, engaged, Config.Kosen.StartDistance, apart)
	local before = waiting
	waiting = match.waiting
	-- 待ち始めた部隊と待ち終えた部隊の状態（交戦の順番待ち）を複製し直す
	for _, butai in butaiList do
		if (before[butai.id] == true) ~= (waiting[butai.id] == true) then
			publish(butai)
		end
	end
	for _, pair in match.pairs do
		local a, b = find(pair.a), find(pair.b)
		if a and b then
			beginKosen(a, b)
		end
	end
end

-- 戦闘のフェーズの間、交戦を進め、交戦していない部隊を目的地へ進める
local function tick(dt: number)
	if StageService.getPhase() ~= "Battle" then
		return
	end
	refreshShiki()
	fightAll(dt)
	removeDefeated()
	matchAll()
	for _, butai in butaiList do
		if not aiteOf[butai.id] and not waiting[butai.id] and Butai.step(butai, Config.Butai.Speed, dt) then
			publish(butai)
		end
	end
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function describe(butai: Butai.Butai): { [string]: any }
	local mokutekichi = butai.mokutekichi
	local shihaiArea = ButaiService.shihaiAreaOf(butai)
	local kijun = kijunOf[butai.id]
	local jotai = jotaiOf(butai)
	local ridatsu = ButaiService.ridatsuRemaining(butai.id)
	local ridatsuAite: { string }? = nil
	local entry = ridatsuOf[butai.id]
	if ridatsu and entry then
		local list = {}
		for aiteId in entry.aite do
			table.insert(list, aiteId)
		end
		table.sort(list)
		ridatsuAite = list
	end
	return {
		id = butai.id,
		name = displayNames[butai.id],
		gun = butai.gun,
		-- ミニマップに出す状態と、苦戦の基準（交戦を始めたときの兵数）と苦戦か
		jotai = jotai,
		kijun = if kijun then kijun.heisu else nil,
		kusen = if ButaiJotai.isKusen(jotai, butai.heisu, if kijun then kijun.heisu else nil) then true else nil,
		heisu = butai.heisu,
		shiki = round(butai.shiki),
		shikiHosei = butai.shikiHosei,
		jonin = butai.jonin,
		position = { round(butai.position.x), round(butai.position.z) },
		kyoten = butai.kyoten,
		mokutekiKyoten = butai.mokutekiKyoten,
		mokutekichi = if mokutekichi then { round(mokutekichi.x), round(mokutekichi.z) } else nil,
		keiyuten = #butai.keiyuten,
		kosen = aiteOf[butai.id],
		taiki = if waiting[butai.id] then true else nil,
		-- 交戦の押す力に掛ける支配エリアの倍率。1 のときは出さない
		shihaiArea = if shihaiArea ~= 1 then round(shihaiArea) else nil,
		fukuhei = butai.fukuhei,
		doyo = butai.doyo,
		-- 待つか動く理由（Attribute の Riyu）と判断が目指す拠点、撤退で交戦と順番待ちから離れている残りの秒数と離れた相手
		riyu = riyuOfButai(butai, waiting[butai.id] == true),
		mokuhyo = mokuhyoOf[butai.id],
		ridatsu = if ridatsu then round(ridatsu) else nil,
		ridatsuAite = ridatsuAite,
	}
end

local function registerDebugCommands()
	DebugCommand.register(
		"AddButai",
		"<Mikatagun|Tekigun> <兵数> <拠点 ID> [目的地の拠点 ID]",
		"出撃したステージの拠点の中心に部隊を足す。目的地を渡すと、その拠点へ向かわせる（確認用）",
		function(gun, heisu, kyotenId, mokutekiKyoten)
			if not Gun.isGun(gun) then
				error("軍は Mikatagun か Tekigun で指定する", 0)
			end
			local count = DebugCommand.toNumber(heisu, "兵数")
			local position = if type(kyotenId) == "string" then ButaiService.kyotenPosition(kyotenId) else nil
			if not position then
				return `拠点 {tostring(kyotenId)} が出撃したステージの配置に無い（出撃してから足す）`
			end
			local butai = ButaiService.add({ gun = gun, heisu = count, position = position, kyoten = kyotenId })
			if not butai then
				return "部隊を足せなかった（警告を見る）"
			end
			if mokutekiKyoten ~= nil then
				if type(mokutekiKyoten) ~= "string" or not ButaiService.moveToKyoten(butai.id, mokutekiKyoten) then
					return `部隊 {butai.id} を足したが、目的地の拠点 {tostring(mokutekiKyoten)} が配置に無い`
				end
				return `部隊 {butai.id} を {kyotenId} に足し、{mokutekiKyoten} へ向かわせた`
			end
			return `部隊 {butai.id} を {kyotenId} に足した`
		end
	)
	DebugCommand.register(
		"SetButaiPosition",
		"<部隊 ID> <x> <z>",
		"部隊をワールドの (x, z) へ移し、目的地を外してその場で止める。率いる上忍も次の間隔で付いてくる（秘計の確認用。方針で動く部隊は SetHoshinAI false で判断を止めてから使う）",
		function(id, x, z)
			local butai = if type(id) == "string" then find(id) else nil
			if not butai then
				return `部隊 {tostring(id)} がいない`
			end
			butai.position = { x = DebugCommand.toNumber(x, "x"), z = DebugCommand.toNumber(z, "z") }
			Butai.setMokutekichi(butai, nil)
			geigekiOf[butai.id] = nil
			publish(butai)
			return `部隊 {butai.id} を ({round(butai.position.x)}, {round(butai.position.z)}) へ移した`
		end
	)
	DebugCommand.register(
		"MoveButai",
		"<部隊 ID> <目的地の拠点 ID>",
		"部隊を拠点へ向かわせる。今いる拠点とつながっていれば道の経由点をたどる（確認用）",
		function(id, kyotenId)
			if type(id) ~= "string" or not ButaiService.get(id) then
				return `部隊 {tostring(id)} がいない`
			end
			if type(kyotenId) ~= "string" or not ButaiService.moveToKyoten(id, kyotenId) then
				return `拠点 {tostring(kyotenId)} が出撃したステージの配置に無い`
			end
			return `部隊 {id} を {kyotenId} へ向かわせた`
		end
	)
	DebugCommand.register(
		"DumpKosen",
		"",
		"交戦中の組（両部隊の兵数と端数、交戦を始めてからの交戦の損害の合計 songai と、その内訳の交戦の計算の損害 shukei・"
			.. "個体戦で倒された個体の数 kotaisen、交戦を始めたときの兵数 kaishi、最後の計算の出ている個体の数 kotai とそのうち"
			.. "個体戦の相手を持つ数 kirikomi、計算の担当の押す力 push、支配エリアの倍率、経過秒数）と、手前で待っている部隊を "
			.. "JSON で返す",
		function()
			local now = os.clock()
			local list = {}
			for _, state in kosenList do
				local a, b = find(state.a), find(state.b)
				local push, shihaiArea = nil, nil
				if a and b then
					local sideA, sideB = sideOf(a, state.fractionA), sideOf(b, state.fractionB)
					-- 個体戦の相手を持つ個体は、押す力に入れない
					sideA.heisu = Kotaisen.tantoOf(a.heisu, state.kotaiA)
					sideB.heisu = Kotaisen.tantoOf(b.heisu, state.kotaiB)
					push = { round(Kosen.push(sideA, sideB)), round(Kosen.push(sideB, sideA)) }
					shihaiArea = { round(sideA.shihaiArea or 1), round(sideB.shihaiArea or 1) }
				end
				table.insert(list, {
					a = state.a,
					b = state.b,
					heisu = { if a then a.heisu else 0, if b then b.heisu else 0 },
					fraction = { round(state.fractionA), round(state.fractionB) },
					songai = { state.lossA + state.kotaiLossA, state.lossB + state.kotaiLossB },
					shukei = { state.lossA, state.lossB },
					kotaisen = { state.kotaiLossA, state.kotaiLossB },
					kaishi = { state.kaishiA, state.kaishiB },
					kotai = { state.kotaiA.deteiru, state.kotaiB.deteiru },
					kirikomi = { state.kotaiA.kirikomi, state.kotaiB.kirikomi },
					push = push,
					shihaiArea = shihaiArea,
					elapsed = round(now - state.startedAt),
				})
			end
			local taiki = {}
			for id in waiting do
				table.insert(taiki, id)
			end
			table.sort(taiki)
			return HttpService:JSONEncode({ kosen = list, taiki = taiki })
		end
	)
	DebugCommand.register(
		"RemoveButai",
		"<部隊 ID>",
		"部隊を外す。兵数の減少には数えないので、拠点の耐久は変わらない（確認用）",
		function(id)
			if type(id) ~= "string" or not ButaiService.remove(id) then
				return `部隊 {tostring(id)} がいない`
			end
			return `部隊 {id} を外した`
		end
	)
	DebugCommand.register("DumpButai", "", "部隊の一覧を JSON で返す", function()
		local result = {}
		for _, butai in butaiList do
			table.insert(result, describe(butai))
		end
		return HttpService:JSONEncode(result)
	end)
	DebugCommand.register(
		"ShowButai",
		"<true|false>",
		"部隊の位置に軍の色の柱と、部隊 ID と兵数を出すか、消すかを切り替える",
		function(value)
			showMarkers = value == true or value == "true"
			if showMarkers then
				if not markerFolder then
					local created = Instance.new("Folder")
					created.Name = "ButaiMarkers"
					created.Parent = workspace
					markerFolder = created
				end
				for _, butai in butaiList do
					updateMarker(butai)
				end
				return `部隊 {#butaiList} 個の柱を出した`
			end
			local container = markerFolder
			if container then
				container:Destroy()
				markerFolder = nil
			end
			return "部隊の柱を消した"
		end
	)
end

function ButaiService.start()
	local created = Instance.new("Folder")
	created.Name = ButaiService.FOLDER
	created.Parent = ReplicatedStorage
	folder = created

	StageService.started:Connect(onStarted)
	StageService.finished:Connect(clear)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	-- 道の障壁を置いたら、今の部隊の道筋を範囲の中だけを通るように直し、範囲の外で止まっている部隊は範囲の中へ向かわせる
	MichiShohekiService.changed:Connect(function()
		if not MichiShohekiService.isActive() then
			return
		end
		for _, butai in butaiList do
			local mokutekichi = butai.mokutekichi
			if mokutekichi then
				local michiMokutekichi, michiKeiyuten = michiOf(butai, mokutekichi, butai.keiyuten)
				Butai.setMokutekichi(butai, michiMokutekichi, michiKeiyuten, butai.mokutekiKyoten)
				publish(butai)
			elseif not MichiShohekiService.contains(butai.position.x, butai.position.z, 0) then
				local x, z = MichiShohekiService.clamp(butai.position.x, butai.position.z, 0)
				Butai.setMokutekichi(butai, { x = x, z = z }, {}, nil)
				publish(butai)
			end
		end
	end)
	registerDebugCommands()

	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(Config.Butai.MoveInterval)
			local now = os.clock()
			-- 1回の失敗で部隊が止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(tick, now - last)
			if not ok then
				warn(`ButaiService: 部隊を進められなかった: {err}`)
			end
			last = now
		end
	end)
end

return ButaiService
