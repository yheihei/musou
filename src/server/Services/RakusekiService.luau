--!strict
-- 秘計の落石。発動者から Config.luau の距離（Hikei 節の TargetRange.Rakuseki）以内で一番近い落石地点に岩を落とし、
-- その落石地点が塞ぐ区間（つながり）を、発動者の相手の軍の兵站線から外す（HeitansenService.block）。
-- 発動者の軍の兵站線は変えない。発動の入口・使用記録・効果の時間管理は HikeiService にある。
--
-- - 見えている岩は、プレイヤーと両軍の移動を止める（#114 の PM判断 2026-10-24「落石は味方軍も通り抜けない」。本人の実2人プレイで
--   味方軍が岩を通り抜けた）。兵站線を切る軍（相手の軍）と移動を止める軍（両軍）は Rakuseki.koukaOf で分けて持ち、
--   兵站線と士気は今までどおり相手の軍だけを変える。移動を止めるのは、当たり判定（どちらの軍の個体もプレイヤーも止める1つの
--   衝突のグループ）、部隊のデータの一歩（ButaiService）、方針の道のり（HoshinService が tsukoFukaOf で、岩のある区間を両軍とも
--   通れないつながりにする）、個体を出す・置き直す位置と戻る位置（sotoOf・modoriOf・yokogiru）、上忍のデータの歩き
--   （MichiShohekiService）、交戦を始める相手（ButaiService。岩越しに交戦を始めない）。どの軍を止める岩を引く関数も、
--   今はすべての岩を返す。岩を落としたら、間に岩が来た交戦の組をすぐに解く（ButaiService.hanasu。#114 の PM判断
--   2026-10-24 15:45。記録の hanare に、岩が隔てて解いた組の数）。
--   部隊の孤立・撤退は兵站線で決め、自軍の落石だけが理由なら起こさない（#114 の PM判断 2026-10-24 15:45「道を通れない」と
--   「兵站が切れた」を分ける。iwaListOf の岩に兵站線を切る軍 heitansen を添え、Hoshin の兵站の見方で見る）
--
-- - 近くに落石地点が無ければ発動できず（NoTarget）、枚は未使用のまま残る。罠だけの地点（目印の WanaDake。#665）は選ばず、窮地が
--   名指し（Context の meizashi）で使う
-- - 一番近い落石地点に岩があれば、重ねて使えない（AlreadyActive）
-- - 効果時間は Config.luau の Hikei 節の Duration.Rakuseki。過ぎるかステージが終わったら、岩を消して区間を戻す。
--   同じ区間でほかの岩が同じ軍の兵站線を切っていれば、その軍の兵站線は切ったままにする
-- - 岩を試合の終わり（決着・出撃し直し・ロビーへの戻り）まで残す設定（#114 の PM判断 2026-10-21 20:03 の比べる設定を、
--   22:25 の PM判断で既定の入にした）。使う間は、どの区画のどの地点の岩も、期限なしの効果にする（Config.luau の Rakuseki 節の
--   Eizoku.Hazusu に区画ごとに書いた地点の岩だけは残さない。#223 の PM判断 2026-12-01）。残すかは岩を落とした順に
--   決め（Rakuseki.kimeru）、塞ぐと区間の両端がほかのつながりでつながらない地点（一本道）と、残している岩（岩はどちらの軍の
--   移動も止めるので、どちらの軍が落とした岩も）と合わせて両端が切れる岩（分断）は残さずに今までの秒で消す。
--   既定は Rakuseki 節の Eizoku.Enabled（入）。
--   窓口の SetRakusekiEizoku で切り替え、テストプレイを止めれば既定に戻る。戦闘の間に切り替えたら今の岩も決め直す
--   （切にすると、残していた岩は落とした時から Duration.Rakuseki の秒で消え、もう過ぎていれば次の確かめで消える）。
--   残した岩も、試合の終わりには今までどおり岩を消して区間を戻す
-- - 両軍の部隊は、岩のある区間を経路に使わない（HoshinService の道のりは、その軍が通れないつながりを通らない。tsukoFukaOf）
-- - 岩は区間の向きに直角に並べ、地面の高さに合わせて置く。岩は切り立った縦の柱の上に丸い頂を載せた形で、柱の面に足場が
--   無いので、プレイヤーは跳んでも乗れない（#114 の PM判断 2026-10-22 朝。高さは Config.luau の Rakuseki 節の Iwa）。
--   置くときに並びの中にいた体（プレイヤーと両軍の個体）は岩の外へ移す（oshidasu。部隊の下忍の個体は、部隊のデータの
--   位置の側へ。#99）。
--   岩がある間に、個体を出す・置き直す位置（下忍と増援の個体を部隊の周りに出す・上忍と首領の個体をデータの位置に出す・道の障壁の
--   外から戻す・窓口で敵を出す）が、その個体の軍を止める岩の並びの中なら、同じ決まり（Rakuseki.sotoOf）で岩の外へ寄せる
--   （sotoOf。#99。地面の高さの計算は岩を数えないので、そのままだと柱の中に出て地面の下へ落ちる）。EnemyService は、このモジュールが
--   KyotenService を通して読んでいて、向こうからは読めないので、setIwaSotoProvider で渡す。見えている所の個体が岩の向こうの相手を
--   選ばず、岩越しに攻撃を当てないのに使う岩の並びも、同じ理由で setIwaProvider で渡す（#114 の PM判断 2026-10-24 15:45・17:45）。
--   下忍と増援の個体を出す位置の候補は、部隊の位置から見て岩の向こう（yokogiru）なら選ばず、寄せた先がほかの体に重なるときも
--   選ばない（GeninKotaiService。選ばなかった数は noteMiokuri で窓口に数える）。
--   岩を落としたら、岩が移動を止める軍（両軍）ごとに otoshita を発火する。HoshinService が、その軍の方針で動く部隊の行き先を
--   次の判断を待たずに決め直し、
--   部隊のデータを岩を越えずに今いる側から動かす（#99 の PM判断 2026-10-23 15:45。方針の判断には iwaListOf で岩を落とした区間と
--   並びを渡し、ButaiService には setIwaProvider で並びを渡して、データが進む一歩が岩を横切るなら止める）。
--   部隊のデータの位置は岩の並びの手前まで来たり、岩を落とした所にいたりして、並びの中や縁に来ることがある。そのとき下忍と増援の
--   個体が戦う相手のいないときに戻る
--   位置（部隊の周りの GeninKotai 節の Spread の円）が岩の中にならないよう、戻る位置の中心を、円が並びにかからない所まで
--   部隊の側へ寄せる（modoriOf。Rakuseki.modoriOf。#99。GeninKotaiService が EnemyService.setHomeProvider に渡す）。
--   プレイヤーはどちらの軍の岩にも止まるので、道の障壁の範囲の外から戻す位置（MichiShohekiService）と窓口の WarpToHikeiChiten で
--   移す位置（HaichiService）は、すべての岩の並びの外の、戻す・移す前にいた側へ寄せる（sotoOfPlayer。どちらもこのモジュールから
--   読まれているので、setPlayerSotoProvider で渡す）。出撃・再出撃の位置は変えない（出撃地点と退避地点は落石地点から離れている）。
--   当たり判定は、プレイヤーと両軍の個体を止める衝突のグループにする（CollisionGroups.RAKUSEKI）。
--   当たり判定があると CanQuery が効かないので、タグ Ground.IGNORE_TAG を付けて地面の高さの計算に当てない
--   （岩の上に下忍を出したり、草むらを浮かせたりしない）
-- - 個体として出ていない上忍のデータの歩きも岩を越えないよう、その軍の移動を止める岩の並びを MichiShohekiService.setFusagiProvider で
--   渡す（道の障壁（#129）を置いている間も置いていない間も。#114 の PM判断 2026-10-27 11:46 の4）
-- - 窓口の DumpRakuseki で、設定・地点ごとの岩と遮断・岩を落とした・決め直した・消えた記録と、下忍の個体が戻る位置の中心を
--   岩の外へ寄せている部隊（modori）を読む

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local MichiShoheki = require(ReplicatedStorage.Shared.MichiShoheki)
local Rakuseki = require(ReplicatedStorage.Shared.Rakuseki)
local Stages = require(ReplicatedStorage.Shared.Stages)
local CollisionGroups = require(script.Parent.Parent.CollisionGroups)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local EnemyService = require(script.Parent.EnemyService)
local HaichiService = require(script.Parent.HaichiService)
local HeitansenService = require(script.Parent.HeitansenService)
local HikeiService = require(script.Parent.HikeiService)
local KyotenService = require(script.Parent.KyotenService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local StageService = require(script.Parent.StageService)

local RakusekiService = {}

local HIKEI_ID = "Rakuseki"

-- 岩の直径と、真ん中の岩から左右の岩までの間隔（スタッド）。左右の岩は少し小さくする
local ROCK_DIAMETER = 14
local SIDE_DIAMETER = 10
local SIDE_OFFSET = 11
-- 岩を置くときに岩の並びの中にいた体を、岩の外のこの距離（スタッド）まで移す。個体を出す位置も、岩の外のこの距離まで寄せる
local OSHIDASU_YOYU = 2
-- 岩の並びの3つの岩の、上から見た円（窓口の DumpRakuseki で、体の中心が柱に埋まっているかを見る）
local MARU: { Rakuseki.Maru } = {
	{ u = 0, r = ROCK_DIAMETER / 2 },
	{ u = -SIDE_OFFSET, r = SIDE_DIAMETER / 2 },
	{ u = SIDE_OFFSET, r = SIDE_DIAMETER / 2 },
}
local ROCK_COLOR = Color3.fromRGB(112, 104, 94)
-- 窓口の DumpRakuseki に残す記録の数の上限（古いものから捨てる）
local KIROKU_MAX = 40
-- 窓口の DumpRakuseki に残す、出す・置き直す位置を岩の外へ寄せた記録と、出す位置の候補を選ばなかった記録の数の上限
-- （古いものから捨てる）
local YOSE_MAX = 20

-- 岩を落とした落石地点
type Active = {
	effect: Hikei.Effect,
	kyotenA: string,
	kyotenB: string,
	-- 兵站線を切った軍（発動者の相手の軍。HeitansenService.block）と、岩が移動を止める軍（両軍）。Rakuseki.koukaOf
	heitansenGun: Gun.Gun,
	tomeru: { Gun.Gun },
	-- 発動者の画面に出す名前
	userName: string,
	-- 落とした順の番号。試合の終わりまで残すかは、落とした順に決める
	jun: number,
	-- 試合の終わりまで残すか（期限なしの効果にしたか）と、残さない理由（Rakuseki.kimeru）
	nokosu: boolean,
	riyu: Rakuseki.Riyu?,
	-- 名指しで落とした岩か（窮地。#665。呼んだ側が崩すまで残し、残すかを決め直さない）
	meizashi: boolean?,
}

-- 落石地点 ID から引く、岩を落とした落石地点
local active: { [string]: Active } = {}

local otoshitaEvent = Instance.new("BindableEvent")
-- 岩を落として区間を塞いだときに、岩が移動を止める軍（Gun.Gun。両軍）ごとに発火する（HoshinService が、その軍の方針で動く部隊の
-- 行き先を、次の判断を待たずに決め直す。#99 の PM判断 2026-10-23 15:45、#114 の PM判断 2026-10-24）
RakusekiService.otoshita = otoshitaEvent.Event
-- 最後に落とした岩の番号
local lastJun = 0
-- 窓口で切り替えた、岩を試合の終わりまで残すか。nil なら Config.luau の Rakuseki 節の Eizoku.Enabled
local eizokuOverride: boolean? = nil
-- 出撃の回数と、最後に出撃した時刻（os.clock）。記録の見分けに使う
local kai = 0
local shutsugekiAt = os.clock()
-- 岩を落とした（Otoshita）・決め直した（Kimenaoshi）・消えた（Kieta）記録。出撃をまたいで残す
local kiroku: { { [string]: any } } = {}
-- この出撃で、個体を出す・置き直す位置を岩の外へ寄せた数（種類ごと）と、最近の記録
local yoseKazu: { [Rakuseki.Yose]: number } = {}
local yoseSaikin: { { [string]: any } } = {}
-- この出撃で、下忍の個体を出す位置の候補を落石の岩のために選ばなかった数（理由ごと）と、最近の記録
local miokuriKazu: { [Rakuseki.Miokuri]: number } = {}
local miokuriSaikin: { { [string]: any } } = {}

-- 残さない理由の文（窓口の返り値）
local RIYU_TEXT: { [Rakuseki.Riyu]: string } = {
	Settei = "比べる設定が切",
	Taishogai = "区画の残さない地点（Eizoku.Hazusu）に書いてある",
	Ipponmichi = "一本道。塞ぐと区間の両端がつながらない",
	Bundan = "残している岩（どちらの軍が落とした岩も）と合わせると、区間の両端がつながらない",
}

local function round(value: number): number
	return math.round(value * 10) / 10
end

-- 落石地点に岩を落としてあるか（どちらの軍の岩でも。岩のある地点には重ねて使えない。秘計の判断が見る）
function RakusekiService.isActive(chitenId: string): boolean
	return active[chitenId] ~= nil
end

-- 落石地点の岩を試合の終わりまで残すか（岩が無ければ false。増援の待ちの記録の条件。#114 の PM判断 2026-10-27 13:51 の3）
function RakusekiService.nokosuOf(chitenId: string): boolean
	local entry = active[chitenId]
	return entry ~= nil and entry.nokosu
end

-- 岩を試合の終わりまで残す比べる設定が入っているか
local function isEizoku(): boolean
	if eizokuOverride ~= nil then
		return eizokuOverride
	end
	return Config.Rakuseki.Eizoku.Enabled
end

-- 出撃しているステージの区画と、その区画の残さない地点（Config の Eizoku.Hazusu。空なら、どの地点も残してよい）。
-- 出撃していなければ区画は nil で、地点は空
local function hazusuNow(): ({ string }, string?)
	local stageId = StageService.getStage()
	local stage = if stageId then Stages.get(stageId) else nil
	if not stage then
		return {}, nil
	end
	return Rakuseki.hazusuOf(stage.kukaku), stage.kukaku
end

-- 出撃しているステージの落石地点のうち、残してよい地点（残さない地点 hazusu に無い地点）の ID。ID の順
local function taishoOf(hazusu: { string }): { string }
	local hikei = HaichiService.getHikeiMejirushi()
	local list: { string } = {}
	for _, chiten in (if hikei then hikei.rakuseki else nil) or {} do
		if Rakuseki.taishoKa(hazusu, chiten.id) then
			table.insert(list, chiten.id)
		end
	end
	table.sort(list)
	return list
end

-- 出撃したステージのつながり（迂回できるかを決める形）
local function tsunagariNow(): { Rakuseki.Kukan }
	local loaded = KyotenService.getHaichi()
	local list = {}
	if loaded then
		for _, tsunagari in loaded.tsunagari do
			table.insert(list, { kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB })
		end
	end
	return list
end

type Item = { id: string, entry: Active }

-- 岩を落とした順に並べる
local function sortedActive(): { Item }
	local list: { Item } = {}
	for id, entry in active do
		table.insert(list, { id = id, entry = entry })
	end
	table.sort(list, function(a, b)
		return a.entry.jun < b.entry.jun
	end)
	return list
end

local function iwaOf(id: string, kyotenA: string, kyotenB: string, kouka: Rakuseki.Kouka): Rakuseki.Iwa
	return {
		chiten = id,
		kukan = { kyotenA = kyotenA, kyotenB = kyotenB },
		gun = kouka.heitansen,
		tomeru = kouka.tomeru,
	}
end

local function koukaOfEntry(entry: Active): Rakuseki.Kouka
	return { heitansen = entry.heitansenGun, tomeru = entry.tomeru }
end

-- 効果の残りの秒。残す岩は "期限なし"
local function nokoriOf(effect: Hikei.Effect, now: number): any
	if effect.expiresAt == math.huge then
		return "期限なし"
	end
	return round(math.max(effect.expiresAt - now, 0))
end

local function addKiroku(item: { [string]: any })
	item.kai = kai
	item.jikoku = round(os.clock() - shutsugekiAt)
	table.insert(kiroku, item)
	while #kiroku > KIROKU_MAX do
		table.remove(kiroku, 1)
	end
end

-- 区間の向きに直角な水平の向き（単位ベクトル）。両端の拠点が無ければ東西
local function acrossOf(kyotenA: string, kyotenB: string): Vector3
	local a = KyotenService.centerOf(kyotenA)
	local b = KyotenService.centerOf(kyotenB)
	if not a or not b then
		return Vector3.new(1, 0, 0)
	end
	local along = Vector3.new(b.x - a.x, 0, b.z - a.z)
	if along.Magnitude < 1e-3 then
		return Vector3.new(1, 0, 0)
	end
	local unit = along.Unit
	return Vector3.new(-unit.Z, 0, unit.X)
end

local function rockPart(
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	cframe: CFrame,
	group: string,
	parent: Instance
)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Anchored = true
	part.CanCollide = true
	part.CanTouch = false
	part.CanQuery = false
	part.Material = Enum.Material.Slate
	part.Color = ROCK_COLOR
	part.Size = size
	part.CFrame = cframe
	part.CollisionGroup = group
	CollectionService:AddTag(part, Ground.IGNORE_TAG)
	part.Parent = parent
end

-- 岩を1つ置く。切り立った縦の柱（円柱）の上に、同じ太さの球を頂として載せる。柱は Rakuseki 節の Iwa.Shizumi だけ
-- 地面の下へ沈め、地面から Iwa.Takasa の高さまで立てる。柱の面は鉛直で足場が無いので、跳んでも岩に乗れない
-- （前の、球を 25% 沈めただけの岩は上の端が約 10.5 で、斜面に乗って 1〜2 回跳べば越えられた。#114 の 10/22 の Studio）
local function rock(name: string, diameter: number, position: Vector3, group: string, parent: Instance)
	local iwa = Config.Rakuseki.Iwa
	local y = Ground.heightAt(position.X, position.Z) or position.Y
	local length = iwa.Takasa + iwa.Shizumi
	-- 円柱の軸は部品の X の向きなので、Z のまわりに 90 度回して縦にする
	local hashira = CFrame.new(position.X, y - iwa.Shizumi + length / 2, position.Z) * CFrame.Angles(0, 0, math.rad(90))
	rockPart(`{name}Hashira`, Enum.PartType.Cylinder, Vector3.new(length, diameter, diameter), hashira, group, parent)
	rockPart(
		name,
		Enum.PartType.Ball,
		Vector3.one * diameter,
		CFrame.new(position.X, y + iwa.Takasa, position.Z),
		group,
		parent
	)
end

-- 落石地点の岩の並び（左右の岩の外の端までと、真ん中の岩の太さの四角。上から見た形）
local function narabiOf(chiten: HaichiService.LoadedRakuseki): Rakuseki.Narabi
	local across = acrossOf(chiten.kyotenA, chiten.kyotenB)
	return {
		x = chiten.position.X,
		z = chiten.position.Z,
		ux = across.X,
		uz = across.Z,
		hu = SIDE_OFFSET + SIDE_DIAMETER / 2,
		hv = ROCK_DIAMETER / 2,
	}
end

type Karada = { model: Model, root: BasePart }

-- 岩の並び narabi の中（縁から外へ OSHIDASU_YOYU まで）にいる人（プレイヤーと NPC の体）のうち、岩の衝突のグループに
-- 止められる体（今はプレイヤーと両軍の個体のすべて）。y は落石地点の地面の高さ
local function karadaInNarabi(narabi: Rakuseki.Narabi, y: number): { Karada }
	local hu = narabi.hu + OSHIDASU_YOYU
	local hv = narabi.hv + OSHIDASU_YOYU
	local box =
		CFrame.fromMatrix(Vector3.new(narabi.x, y + 5, narabi.z), Vector3.new(narabi.ux, 0, narabi.uz), Vector3.yAxis)
	local seen: { [Model]: boolean } = {}
	local result: { Karada } = {}
	for _, part in workspace:GetPartBoundsInBox(box, Vector3.new(hu * 2, 40, hv * 2)) do
		local model = part:FindFirstAncestorWhichIsA("Model")
		while model and not model:FindFirstChildOfClass("Humanoid") do
			model = model:FindFirstAncestorWhichIsA("Model")
		end
		local root = if model then model:FindFirstChild("HumanoidRootPart") else nil
		if model and not seen[model] and root and root:IsA("BasePart") then
			seen[model] = true
			if
				Rakuseki.narabiNoNaka(narabi, root.Position.X, root.Position.Z, OSHIDASU_YOYU)
				and PhysicsService:CollisionGroupsAreCollidable(root.CollisionGroup, CollisionGroups.RAKUSEKI)
			then
				table.insert(result, { model = model, root = root })
			end
		end
	end
	return result
end

-- 岩の並びの中にいる人（プレイヤーと NPC の体）のうち、岩に止められる体（プレイヤーと両軍の個体）を、今いる側の岩の外へ移す
-- （Rakuseki.oshidasu）。柱は地面の下まであるので、重なったままだと地面の下へ押し出されて奈落へ落ちる（#114 の 10/22 の Studio。
-- 落石地点に立ったまま使うと落ちた）。並びのちょうど真ん中の線の上にいれば、発動者のいる側へ移す。
-- 岩が移動を止める軍 tomeru（両軍）の部隊の下忍の個体（増援の個体を含む）は、部隊のデータの位置の側へ移す（#99 の PM判断
-- 2026-10-23 15:45。部隊のデータは岩を越えずに今いる側から動くので、データと反対の側に移すと、岩の面で止まって部隊から
-- 切り離される。データの位置が真ん中の線の上なら今いる側。#114 の PM判断 2026-10-24 から、発動した軍の個体も同じ）
local function oshidasu(chiten: HaichiService.LoadedRakuseki, userPosition: Vector3, tomeru: { Gun.Gun })
	local narabi = narabiOf(chiten)
	local y = Ground.heightAt(narabi.x, narabi.z) or chiten.position.Y
	for _, karada in karadaInNarabi(narabi, y) do
		local x, z = karada.root.Position.X, karada.root.Position.Z
		local gawa = Rakuseki.gawaOf(narabi, x, z)
		local butaiId = EnemyService.butaiOf(karada.model)
		local butai = if butaiId then ButaiService.get(butaiId) else nil
		if butai and Rakuseki.tomeruKa(tomeru, butai.gun) then
			local butaiGawa = Rakuseki.gawaOf(narabi, butai.position.x, butai.position.z)
			if butaiGawa ~= 0 then
				gawa = butaiGawa
			end
		end
		if gawa == 0 then
			gawa = Rakuseki.gawaOf(narabi, userPosition.X, userPosition.Z)
		end
		local nx, nz, moved = Rakuseki.oshidasu(narabi, x, z, OSHIDASU_YOYU, gawa)
		if moved then
			karada.model:PivotTo(karada.model:GetPivot() + Vector3.new(nx - x, 0, nz - z))
		end
	end
end

-- 落石地点に岩を3つ並べて置く。モデルの Attribute の HeitansenGun に兵站線を切った軍を書く
local function buildRocks(chiten: HaichiService.LoadedRakuseki, kouka: Rakuseki.Kouka, userPosition: Vector3)
	local folder = HikeiService.folderOf(HIKEI_ID)
	local old = folder:FindFirstChild(chiten.id)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = chiten.id
	model:SetAttribute("HeitansenGun", kouka.heitansen)
	local group = CollisionGroups.RAKUSEKI
	local across = acrossOf(chiten.kyotenA, chiten.kyotenB)
	oshidasu(chiten, userPosition, kouka.tomeru)
	rock("Center", ROCK_DIAMETER, chiten.position, group, model)
	rock("Left", SIDE_DIAMETER, chiten.position - across * SIDE_OFFSET, group, model)
	rock("Right", SIDE_DIAMETER, chiten.position + across * SIDE_OFFSET, group, model)
	model.Parent = folder
end

type FusagiChiten = { chiten: HaichiService.LoadedRakuseki, narabi: Rakuseki.Narabi }

-- 橋が落ちた後の川（#666。HashiService が渡す）。落石の岩と同じ形で両軍の移動を止めるが、兵站線は切らない。
-- narabi は川の四角、kukan は川を渡るつながり
type Hashi = { narabi: { Rakuseki.Narabi }, kukan: { Rakuseki.Kukan } }
local hashiOchi: Hashi? = nil
-- 岩の一覧に入れる時の ID（落石地点の ID と重ならない）
local HASHI_ID = "HashiOchi"

-- 橋が落ちた後の川を渡す（nil で外す）。渡したら、方針で動く部隊の行き先をすぐ決め直させる（岩を落とした時と同じ）
function RakusekiService.setHashiOchi(narabi: { Rakuseki.Narabi }?, kukan: { Rakuseki.Kukan }?)
	if not narabi or #narabi == 0 then
		hashiOchi = nil
		return
	end
	hashiOchi = { narabi = narabi, kukan = kukan or {} }
	-- 間に川が来た交戦の組を解く
	ButaiService.hanasu()
	for _, gun in Gun.list do
		otoshitaEvent:Fire(gun)
	end
end

-- 軍 gun の移動を止める岩を落とした落石地点と、その岩の並び。gun を省くと、すべての岩（プレイヤーはどの岩にも止まる）。
-- 岩はどちらの軍の移動も止める（#114 の PM判断 2026-10-24）ので、今はどの軍でもすべての岩
local function fusagiChitenOf(gun: Gun.Gun?): { FusagiChiten }
	local result: { FusagiChiten } = {}
	local hikei = HaichiService.getHikeiMejirushi()
	if not hikei or next(active) == nil then
		return result
	end
	for _, chiten in hikei.rakuseki do
		local entry = active[chiten.id]
		if entry and Rakuseki.tomeruKa(entry.tomeru, gun) then
			table.insert(result, { chiten = chiten, narabi = narabiOf(chiten) })
		end
	end
	return result
end

-- 軍 gun の個体を止める岩の並びの一覧（gun を省くとすべての岩の並び）
local function narabiListOf(gun: Gun.Gun?): { Rakuseki.Narabi }
	local list: { Rakuseki.Narabi } = {}
	for _, item in fusagiChitenOf(gun) do
		table.insert(list, item.narabi)
	end
	if hashiOchi then
		table.move(hashiOchi.narabi, 1, #hashiOchi.narabi, #list + 1, list)
	end
	return list
end

-- 軍 gun の移動を止める岩を落とした落石地点（地点 ID・塞いだ区間・岩の並び・岩が兵站線を切る軍）。方針の判断（HoshinService が
-- Hoshin の部隊の iwa に渡す）が、部隊のデータを岩を越えずに動かすのに使う（#99 の PM判断 2026-10-23 15:45。#114 の PM判断
-- 2026-10-24 から両軍の部隊）。孤立・撤退の判断は、兵站線を切る軍（heitansen）が部隊の軍の岩だけを見る（#114 の PM判断
-- 2026-10-24 15:45）。橋が落ちた後の川（#666）も、兵站線を切らない岩（tsunagaru）として入れる。hashiNashi が true なら入れない
-- （増援の道筋。橋の手前で切って使う）。無ければ空
function RakusekiService.iwaListOf(gun: Gun.Gun, hashiNashi: boolean?): { Rakuseki.Fusagi }
	local list: { Rakuseki.Fusagi } = {}
	for _, item in fusagiChitenOf(gun) do
		local entry = active[item.chiten.id]
		table.insert(list, {
			chiten = item.chiten.id,
			kyotenA = item.chiten.kyotenA,
			kyotenB = item.chiten.kyotenB,
			narabi = item.narabi,
			heitansen = if entry then entry.heitansenGun else nil,
		})
	end
	if hashiOchi and not hashiNashi then
		for _, kukan in hashiOchi.kukan do
			for _, narabi in hashiOchi.narabi do
				table.insert(list, {
					chiten = HASHI_ID,
					kyotenA = kukan.kyotenA,
					kyotenB = kukan.kyotenB,
					narabi = narabi,
					tsunagaru = true,
				})
			end
		end
	end
	return list
end

-- 軍 gun の個体を止める岩を落とした落石地点の、岩の並び（左右の岩の外の端までと、真ん中の岩の太さの四角）。
-- 個体として出ていない上忍の歩き（MichiShohekiService.aruku）が岩を越えないのに使う（#129。道の障壁を置いていない間も。#114）
local function fusagiOf(gun: Gun.Gun): { MichiShoheki.Shikaku }
	local result: { MichiShoheki.Shikaku } = {}
	local function tasu(id: string, narabi: Rakuseki.Narabi)
		table.insert(result, {
			id = `Fusagi:{id}`,
			kind = "Fusagi",
			x = narabi.x,
			z = narabi.z,
			ux = narabi.ux,
			uz = narabi.uz,
			hu = narabi.hu,
			hv = narabi.hv,
			ref = id,
		})
	end
	for _, item in fusagiChitenOf(gun) do
		tasu(item.chiten.id, item.narabi)
	end
	for index, narabi in if hashiOchi then hashiOchi.narabi else {} do
		tasu(`{HASHI_ID}{index}`, narabi)
	end
	return result
end

-- 方針の判断の道のりで、つながり kyotenA-kyotenB を通れない軍（Rakuseki.tsukoFukaOf。HoshinService が Hoshin のつながりの
-- blocked に渡す）。兵站線で通れない軍（HeitansenService.blockedOf。落石なら相手の軍だけ）に、区間に岩があれば岩が移動を止める軍
-- （両軍）を足す（#114 の PM判断 2026-10-24。見えている岩を横切る道を、どちらの軍の部隊の経路にも選ばない）。橋が落ちた後の川を
-- 渡るつながりにも両軍を足す（#666。hashiNashi が true なら足さない）
function RakusekiService.tsukoFukaOf(kyotenA: string, kyotenB: string, hashiNashi: boolean?): { [Gun.Gun]: boolean }
	local iwa: { Rakuseki.Iwa } = {}
	for id, entry in active do
		table.insert(iwa, iwaOf(id, entry.kyotenA, entry.kyotenB, koukaOfEntry(entry)))
	end
	local blocked = Rakuseki.tsukoFukaOf(
		{ kyotenA = kyotenA, kyotenB = kyotenB },
		HeitansenService.blockedOf(kyotenA, kyotenB),
		iwa
	)
	for _, kukan in if hashiOchi and not hashiNashi then hashiOchi.kukan else {} do
		if
			(kukan.kyotenA == kyotenA and kukan.kyotenB == kyotenB)
			or (kukan.kyotenA == kyotenB and kukan.kyotenB == kyotenA)
		then
			for _, gun in Gun.list do
				blocked[gun] = true
			end
		end
	end
	return blocked
end

-- 窓口の DumpRakuseki の記録に足し、新しい YOSE_MAX 件だけを残す
local function addSaikin(list: { { [string]: any } }, item: { [string]: any })
	item.jikoku = round(os.clock() - shutsugekiAt)
	table.insert(list, item)
	while #list > YOSE_MAX do
		table.remove(list, 1)
	end
end

-- 岩の並びの一覧 list の中の位置 (x, z) を、岩の外（縁から OSHIDASU_YOYU）へ寄せる（Rakuseki.sotoOf）。寄せたら、窓口の
-- DumpRakuseki の yose に dare で数える。gun は記録に添える軍（プレイヤーは nil）
local function yoseru(
	list: { Rakuseki.Narabi },
	gun: Gun.Gun?,
	x: number,
	z: number,
	refX: number?,
	refZ: number?,
	dare: Rakuseki.Yose?
): (number, number)
	if #list == 0 then
		return x, z
	end
	local nx, nz, moved = Rakuseki.sotoOf(list, x, z, OSHIDASU_YOYU, refX, refZ)
	if moved and dare then
		yoseKazu[dare] = (yoseKazu[dare] or 0) + 1
		addSaikin(yoseSaikin, { dare = dare, gun = gun, mae = { round(x), round(z) }, ato = { round(nx), round(nz) } })
	end
	return nx, nz
end

-- 個体を出す・置き直す位置 (x, z) が、軍 gun の個体を止める落石の岩（今はすべての岩）の並びの中（縁から外へ OSHIDASU_YOYU まで）なら、
-- 岩を置くときに並びの中の体を移すのと同じ決まり（Rakuseki.sotoOf）で、岩の外（縁から OSHIDASU_YOYU）へ寄せた位置を返す
-- （#99。地面の高さの計算は岩を数えないので、そのまま出すと柱の中に出て地面の下へ落ちる）。(refX, refZ) を渡すとその点の側へ、
-- 渡さなければ今いる側へ寄せる。その軍を止める岩が無いか、並びの中でなければそのまま。
-- dare を渡すと、寄せたことを窓口の DumpRakuseki の yose に数える
function RakusekiService.sotoOf(
	gun: Gun.Gun,
	x: number,
	z: number,
	refX: number?,
	refZ: number?,
	dare: Rakuseki.Yose?
): (number, number)
	return yoseru(narabiListOf(gun), gun, x, z, refX, refZ, dare)
end

-- プレイヤーを戻す・移す位置 (x, z) が、落石の岩の並び（どちらの軍の岩もプレイヤーを止める）の中なら、sotoOf と同じ決まりで
-- 岩の外へ寄せた位置を返す（#99。道の障壁の範囲の外から戻す位置と、窓口の WarpToHikeiChiten で移す位置）。(refX, refZ) には
-- 戻す・移す前にいた位置を渡し、その側へ寄せる。寄せたら窓口の DumpRakuseki の yose に Player で数える
function RakusekiService.sotoOfPlayer(x: number, z: number, refX: number?, refZ: number?): (number, number)
	return yoseru(narabiListOf(nil), nil, x, z, refX, refZ, "Player")
end

-- 軍 gun の部隊の位置 (x, z) から、その部隊の下忍の個体（増援の個体を含む）が戦う相手のいないときに戻る位置の中心
-- （EnemyService が個体ごとの自分の位置のずれを足す）。自分の位置の円（部隊の周りの GeninKotai 節の Spread）が、その軍を止める
-- 落石の岩の並び（縁から外へ OSHIDASU_YOYU まで）にかかるなら、かからない所まで部隊の側へ寄せる（Rakuseki.modoriOf。#99。
-- 部隊のデータの位置が並びの中や縁に来ると、自分の位置が岩の中の個体が岩の面へ寄り集まる）。
-- その軍を止める岩が無いか、円がかからなければ部隊の位置のまま
function RakusekiService.modoriOf(gun: Gun.Gun, x: number, z: number): (number, number)
	local list = narabiListOf(gun)
	if #list == 0 then
		return x, z
	end
	local mx, mz = Rakuseki.modoriOf(list, x, z, OSHIDASU_YOYU, Config.GeninKotai.Spread)
	return mx, mz
end

-- 部隊のうち、下忍の個体が戻る位置の中心を岩の外へ寄せている部隊（窓口の DumpRakuseki の modori）。
-- 部隊 ID の順
local function modoriNow(): { { [string]: any } }
	local list = {}
	for _, butai in ButaiService.list() do
		local narabi = narabiListOf(butai.gun)
		if #narabi > 0 then
			local x, z = butai.position.x, butai.position.z
			local mx, mz, moved = Rakuseki.modoriOf(narabi, x, z, OSHIDASU_YOYU, Config.GeninKotai.Spread)
			if moved then
				table.insert(list, {
					butai = butai.id,
					gun = butai.gun,
					ichi = { round(x), round(z) },
					modori = { round(mx), round(mz) },
				})
			end
		end
	end
	table.sort(list, function(a, b)
		return a.butai < b.butai
	end)
	return list
end

-- 軍 gun の部隊の位置 (ax, az) から見て、下忍の個体を出す位置の候補 (bx, bz) が、その軍を止める落石の岩の並び（縁から外へ
-- OSHIDASU_YOYU まで）の向こうか（Rakuseki.yokogiru。#99。出すと岩に止められて部隊へ戻れない）。岩が無ければ false
function RakusekiService.yokogiru(gun: Gun.Gun, ax: number, az: number, bx: number, bz: number): boolean
	local list = narabiListOf(gun)
	return #list > 0 and Rakuseki.yokogiru(list, ax, az, bx, bz, OSHIDASU_YOYU)
end

-- 軍 gun の部隊の位置 (ax, az) の周りに下忍の個体を出す位置の候補 (bx, bz) を、落石の岩のために選ばなかったことを、窓口の
-- DumpRakuseki の miokuri に riyu で数える
function RakusekiService.noteMiokuri(
	riyu: Rakuseki.Miokuri,
	gun: Gun.Gun,
	ax: number,
	az: number,
	bx: number,
	bz: number
)
	miokuriKazu[riyu] = (miokuriKazu[riyu] or 0) + 1
	addSaikin(
		miokuriSaikin,
		{ riyu = riyu, gun = gun, butai = { round(ax), round(az) }, kouho = { round(bx), round(bz) } }
	)
end

local function removeRocks(chitenId: string)
	local folder = HikeiService.folderOf(HIKEI_ID)
	local model = folder:FindFirstChild(chitenId)
	if model then
		model:Destroy()
	end
end

local function activate(context: HikeiService.Context): (boolean, Hikei.UseFailure?)
	-- 名指しの地点（窮地。#665）は、距離を見ずにそこへ落とす
	local meizashi = context.meizashi
	local chiten = if meizashi
		then HaichiService.rakusekiChitenOf(meizashi)
		else HaichiService.nearestRakusekiChiten(context.position)
	if not chiten then
		return false, "NoTarget"
	end
	if active[chiten.id] then
		return false, "AlreadyActive"
	end
	-- 兵站線を切るのは相手の軍だけ、移動を止めるのは両軍（#114 の PM判断 2026-10-24）
	local kouka = Rakuseki.koukaOf(context.gun)
	-- 試合の終わりまで残すかは、今ある岩の後に落としたものとして決める（先に残した岩は変わらない）
	local iwa: { Rakuseki.Iwa } = {}
	for _, item in sortedActive() do
		table.insert(iwa, iwaOf(item.id, item.entry.kyotenA, item.entry.kyotenB, koukaOfEntry(item.entry)))
	end
	table.insert(iwa, iwaOf(chiten.id, chiten.kyotenA, chiten.kyotenB, kouka))
	local hazusu = hazusuNow()
	local kekka = Rakuseki.kimeru(iwa, isEizoku(), hazusu, tsunagariNow())[#iwa]
	local nokosu = kekka.nokosu or meizashi ~= nil
	local effect = HikeiService.addEffect({
		hikei = HIKEI_ID,
		user = context.user,
		gun = context.gun,
		target = chiten.id,
		targetGun = nil,
		now = context.now,
		-- 残す岩は期限なし。残さない岩は Hikei 節の Duration.Rakuseki
		-- （名指しの地点の岩は、呼んだ側（窮地。#665）が崩すまで残す）
		duration = if nokosu then math.huge else nil,
	})
	if not effect then
		return false, "NoTarget"
	end
	lastJun += 1
	active[chiten.id] = {
		effect = effect,
		kyotenA = chiten.kyotenA,
		kyotenB = chiten.kyotenB,
		heitansenGun = kouka.heitansen,
		tomeru = kouka.tomeru,
		userName = context.userName,
		jun = lastJun,
		nokosu = nokosu,
		riyu = if nokosu then nil else kekka.riyu,
		meizashi = if meizashi then true else nil,
	}
	HeitansenService.block(
		chiten.kyotenA,
		chiten.kyotenB,
		kouka.heitansen,
		{ id = chiten.id, x = chiten.position.X, z = chiten.position.Z }
	)
	buildRocks(chiten, kouka, context.position)
	-- 間に岩が来た交戦の組を、次の間隔を待たずに解く（#114 の PM判断 2026-10-24 15:45。岩越しに損害を与え合い続けない）。
	-- 記録には岩が隔てて解いた組の数（1つ目の値）だけを書く
	local hanare = ButaiService.hanasu()
	for _, gun in kouka.tomeru do
		otoshitaEvent:Fire(gun)
	end
	addKiroku({
		kind = "Otoshita",
		chiten = chiten.id,
		kukan = `{chiten.kyotenA}-{chiten.kyotenB}`,
		heitansen = kouka.heitansen,
		user = context.userName,
		nokosu = nokosu,
		riyu = if nokosu then nil else kekka.riyu,
		hanare = if hanare > 0 then hanare else nil,
	})
	return true, nil
end

local function finish(effect: Hikei.Effect, reason: HikeiService.FinishReason)
	local chitenId = effect.target
	local entry = active[chitenId]
	removeRocks(chitenId)
	if not entry or entry.effect ~= effect then
		return
	end
	active[chitenId] = nil
	addKiroku({
		kind = "Kieta",
		chiten = chitenId,
		heitansen = entry.heitansenGun,
		reason = reason,
		nokosu = entry.nokosu,
		keika = round(HikeiService.now() - effect.startedAt),
	})
	-- 同じ区間でほかの岩が同じ軍の兵站線を切っていれば、切ったままにする
	for _, other in active do
		local same = (other.kyotenA == entry.kyotenA and other.kyotenB == entry.kyotenB)
			or (other.kyotenA == entry.kyotenB and other.kyotenB == entry.kyotenA)
		if same and other.heitansenGun == entry.heitansenGun then
			HeitansenService.removeShogai(entry.kyotenA, entry.kyotenB, entry.heitansenGun, chitenId)
			return
		end
	end
	HeitansenService.unblock(entry.kyotenA, entry.kyotenB, entry.heitansenGun)
end

-- 岩の今の扱いの文（窓口の返り値）
local function iwaText(id: string, entry: Active, now: number): string
	local head = `{id}（{entry.heitansenGun} の兵站線を切る）`
	if entry.nokosu then
		return `{head}を試合の終わりまで残す`
	end
	local riyu = if entry.riyu then RIYU_TEXT[entry.riyu] else "?"
	return `{head}は残さない（{riyu}。残り {nokoriOf(entry.effect, now)} 秒）`
end

-- 今の岩を、試合の終わりまで残すか落とした順に決め直し、効果の期限を書き換える。岩ごとの今の扱いの文を返す
local function kimenaosu(): { string }
	local list = sortedActive()
	local iwa: { Rakuseki.Iwa } = {}
	for _, item in list do
		table.insert(iwa, iwaOf(item.id, item.entry.kyotenA, item.entry.kyotenB, koukaOfEntry(item.entry)))
	end
	local hazusu = hazusuNow()
	local kekka = Rakuseki.kimeru(iwa, isEizoku(), hazusu, tsunagariNow())
	local duration = Hikei.durationOf(HIKEI_ID)
	local now = HikeiService.now()
	local lines = {}
	for index, item in list do
		local entry = item.entry
		local result = kekka[index]
		if entry.meizashi then
			-- 窮地の岩（#665）は、呼んだ側が崩すまで残す
			table.insert(lines, iwaText(item.id, entry, now))
			continue
		end
		entry.nokosu = result.nokosu
		entry.riyu = result.riyu
		local effect = entry.effect
		effect.expiresAt = Rakuseki.kigenOf(effect.expiresAt, effect.startedAt, result.nokosu, duration)
		addKiroku({
			kind = "Kimenaoshi",
			chiten = item.id,
			heitansen = entry.heitansenGun,
			nokosu = result.nokosu,
			riyu = result.riyu,
			nokori = nokoriOf(effect, now),
		})
		table.insert(lines, iwaText(item.id, entry, now))
	end
	return lines
end

local function switchOf(value: any): boolean?
	if value == "default" then
		return nil
	elseif value == "on" or value == true or value == "true" then
		return true
	elseif value == "off" or value == false or value == "false" then
		return false
	end
	error(`on・off・default のどれかで指定する（{tostring(value)}）`, 0)
end

-- ワールドに置いた岩のモデルの数（試合の終わりに残っていないかを見る）
local function rockCount(): number
	local root = workspace:FindFirstChild("Hikei")
	local folder = root and root:FindFirstChild(HIKEI_ID)
	return if folder then #folder:GetChildren() else 0
end

-- 落石地点の岩に止められる体（プレイヤーと両軍の個体）のうち、体の中心（HumanoidRootPart）が岩の柱（上から見た円）に埋まっている
-- 体の名前
local function umattaOf(chiten: HaichiService.LoadedRakuseki): { string }
	local narabi = narabiOf(chiten)
	local y = Ground.heightAt(narabi.x, narabi.z) or chiten.position.Y
	local names = {}
	for _, karada in karadaInNarabi(narabi, y) do
		if Rakuseki.iwaNiUmaru(narabi, MARU, karada.root.Position.X, karada.root.Position.Z) then
			table.insert(names, karada.model.Name)
		end
	end
	table.sort(names)
	return names
end

local function describe(): { [string]: any }
	local now = HikeiService.now()
	local hazusu, kukaku = hazusuNow()
	local tsunagari = tsunagariNow()
	local hikei = HaichiService.getHikeiMejirushi()
	local chitenList = {}
	for _, chiten in (if hikei then hikei.rakuseki else nil) or {} do
		local entry = active[chiten.id]
		local blocked = {}
		local blockedOf = HeitansenService.blockedOf(chiten.kyotenA, chiten.kyotenB)
		local tsukoFuka = {}
		local tsukoFukaOf = RakusekiService.tsukoFukaOf(chiten.kyotenA, chiten.kyotenB)
		for _, gun in Gun.list do
			if blockedOf[gun] then
				table.insert(blocked, gun)
			end
			if tsukoFukaOf[gun] then
				table.insert(tsukoFuka, gun)
			end
		end
		table.insert(chitenList, {
			id = chiten.id,
			kukan = `{chiten.kyotenA}-{chiten.kyotenB}`,
			taisho = Rakuseki.taishoKa(hazusu, chiten.id),
			ukai = Rakuseki.ukaiDekiru(tsunagari, { kyotenA = chiten.kyotenA, kyotenB = chiten.kyotenB }),
			blocked = blocked,
			tsukoFuka = tsukoFuka,
			iwa = if entry
				then {
					heitansen = entry.heitansenGun,
					tomeru = entry.tomeru,
					user = entry.userName,
					nokosu = entry.nokosu,
					riyu = entry.riyu,
					keika = round(now - entry.effect.startedAt),
					nokori = nokoriOf(entry.effect, now),
					umatta = umattaOf(chiten),
				}
				else nil,
		})
	end
	return {
		settei = {
			eizoku = isEizoku(),
			kitei = Config.Rakuseki.Eizoku.Enabled,
			kirikae = if eizokuOverride == nil then nil elseif eizokuOverride then "on" else "off",
		},
		duration = Hikei.durationOf(HIKEI_ID),
		stage = StageService.getStage(),
		kukaku = kukaku,
		taisho = taishoOf(hazusu),
		hazusu = hazusu,
		chiten = chitenList,
		iwaKazu = rockCount(),
		yose = { kazu = yoseKazu, saikin = yoseSaikin },
		miokuri = { kazu = miokuriKazu, saikin = miokuriSaikin },
		modori = modoriNow(),
		kai = kai,
		kiroku = kiroku,
	}
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetRakusekiEizoku",
		"<on|off|default>",
		"落石の岩を試合の終わり（決着・出撃し直し・ロビーへの戻り）まで残すか（#114。既定は入）。残すのは、どの区画のどの地点の岩でも"
			.. "（Config.luau の Rakuseki 節の Eizoku.Hazusu に区画ごとに書いた地点のほか全部）、塞いでも区間の両端がほかのつながりでつながり、残している岩"
			.. "（どちらの軍が落とした岩も）と合わせても切れないときだけ。ほかの岩は Hikei 節の Duration.Rakuseki の秒で消える。戦闘の間に打つと"
			.. "今の岩も決め直す（off にすると、残していた岩は落とした時からその秒で消える）。default で既定（Rakuseki 節の"
			.. " Eizoku.Enabled。入）に戻す。テストプレイを止めれば既定に戻る",
		function(value)
			eizokuOverride = switchOf(value)
			local setting = if isEizoku()
				then "試合の終わりまで残す"
				else `今までどおり {Hikei.durationOf(HIKEI_ID)} 秒で消す`
			if StageService.getPhase() ~= "Battle" then
				return `次の出撃から、落石の岩を{setting}（今は戦闘のフェーズでない）`
			end
			local hazusu, kukaku = hazusuNow()
			local taisho = taishoOf(hazusu)
			local where = if #taisho > 0
				then `区画 {kukaku} の残してよい地点は {table.concat(taisho, "・")}`
				else `区画 {tostring(kukaku)} に残してよい地点は無い`
			local lines = kimenaosu()
			local ima = if #lines > 0 then table.concat(lines, "、") else "今の岩は無い"
			return `今の出撃と次の出撃から、落石の岩を{setting}（{where}）。{ima}`
		end
	)
	DebugCommand.register(
		"DumpRakuseki",
		"",
		"落石の比べる設定と岩を JSON で返す。設定 settei（今の eizoku・既定 kitei・窓口の切り替え kirikae）、効果時間 duration、"
			.. "出撃しているステージ stage と区画 kukaku、区画の落石地点のうち残してよい地点 taisho（残さない地点 hazusu に無い地点。"
			.. "hazusu は Config.luau の Eizoku.Hazusu の、その区画の地点）、落石地点ごとの chiten（地点 id・塞ぐ区間 kukan・"
			.. "残してよい地点か taisho・塞いでも迂回できるか ukai・兵站線で区間を通れない軍 blocked・方針の道のりで区間を通れない軍"
			.. " tsukoFuka・岩 iwa（兵站線を切った軍 heitansen・移動を止める軍 tomeru・落とした人 user・"
			.. "試合の終わりまで残すか nokosu・残さない理由 riyu・落としてからの秒 keika・残りの秒 nokori・岩に止められる体のうち体の中心が"
			.. "岩の柱に埋まっている体の名前 umatta））、ワールドの岩の数 iwaKazu、この出撃で個体を出す・置き直す位置を岩の外へ寄せた"
			.. "記録 yose（種類ごとの数 kazu。下忍と増援の個体の出す位置の候補 Genin・体を出す位置 Karada・上忍と首領の個体を出す位置"
			.. " Jonin・道の障壁の外から戻す位置 Fukki・プレイヤーを道の障壁の外から戻す位置と WarpToHikeiChiten で移す位置 Player。"
			.. "新しい 20 件 saikin の寄せる前 mae と後 ato と出撃からの秒 jikoku）、この出撃で下忍と増援の個体を出す位置の候補を"
			.. "落石の岩のために選ばなかった記録 miokuri（理由ごとの数 kazu。部隊の位置から見て岩の向こう Mukou・岩の外へ寄せた先が"
			.. "ほかの体に重なる Kasanari。新しい 20 件 saikin の部隊の位置 butai と候補 kouho と jikoku）、"
			.. "部隊のうち、下忍の個体が戦う相手のいないときに戻る位置の中心を、部隊の周りの自分の位置（Spread の円）が"
			.. "岩の並びにかからない所まで寄せている部隊 modori（部隊 ID butai・軍 gun・部隊の位置 ichi・戻る位置の中心 modori）、"
			.. "出撃の回数 kai、記録 kiroku（落とした Otoshita・決め直した Kimenaoshi・消えた Kieta。兵站線を切った軍 heitansen、"
			.. "落としたときに間に岩が来たので解いた交戦の組の数 hanare（#114。無ければ無し）、消えた理由 reason、落としてから"
			.. "消えるまでの秒 keika、出撃からの秒 jikoku。出撃をまたいで新しい 40 件を残す）",
		function()
			return HttpService:JSONEncode(describe())
		end
	)
end

function RakusekiService.start()
	HikeiService.register(HIKEI_ID, { activate = activate, finish = finish })
	MichiShohekiService.setFusagiProvider(fusagiOf)
	MichiShohekiService.setPlayerSotoProvider(RakusekiService.sotoOfPlayer)
	HaichiService.setPlayerSotoProvider(RakusekiService.sotoOfPlayer)
	EnemyService.setIwaSotoProvider(RakusekiService.sotoOf)
	-- 見えている所の下忍の個体が、岩の向こうの相手を選ばず、岩越しに攻撃を当てないのに、EnemyService が見る（#114 の PM判断
	-- 2026-10-24 15:45・17:45）
	EnemyService.setIwaProvider(narabiListOf)
	-- 部隊のデータが進む一歩がその軍を止める岩を横切らないかを、ButaiService が見る（#99 の PM判断 2026-10-23 15:45）
	ButaiService.setIwaProvider(narabiListOf)
	StageService.started:Connect(function()
		kai += 1
		shutsugekiAt = os.clock()
		yoseKazu = {}
		yoseSaikin = {}
		miokuriKazu = {}
		miokuriSaikin = {}
	end)
	registerDebugCommands()
end

return RakusekiService
