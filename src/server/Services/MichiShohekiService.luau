--!strict
-- 道の障壁（#129 の PM判断 2026-10-21 20:08。伊賀1の仮版で、道の外を横切って近道できない形を試す、外せる仕組み）。
-- 出撃している間だけ、通れる範囲（拠点の広場・つながりの道・出撃と退避の足場）の外側に岩壁と柵を置き、
-- プレイヤーも両軍の NPC も道の外を横切れなくする。範囲と壁の計算は ReplicatedStorage.Shared.MichiShoheki、
-- 幅と高さは Config.luau の MichiShoheki 節にある。
-- マップ（地形・建物・目印）はプレースで管理する（AGENTS.md・ADR 0006）。これは正式な地形（#37）ができるまでの仮版の一時の
-- 仕組みで、プレースには何も保存しない。正式な地形ができたら、地形で通れなくしてこの仕組みを外す。
--
-- - 使うかは、ステージの定義の michiShoheki（Stages.luau。伊賀1系は入、試験用ステージは切）と、窓口の SetMichiShoheki の上書き（on・off・default。
--   出撃し直しても続き、テストプレイを止めれば消える）で決める
-- - 出撃（StageService.started）したら、同じ再開の終わりに（HaichiService が落石地点と退避地点を読み終えてから）、
--   出撃したステージの目印（拠点・つながりの経由点・出撃地点・退避地点・落石地点）から範囲を作り、Workspace.MichiShoheki に
--   壁を置く。決着（StageService.finished）とロビーのフェーズへの戻りで外す。出撃している間に窓口で切り替えると、すぐ置くか外す
-- - 壁は当たり判定のある見た目の部品（拠点の縁は柵、道と足場の縁と落石地点の狭めは岩）で、見えない壁は置かない。
--   プレースの区画が壁の線に土手・崖・石積みと拠点の柵を持つステージ（Stages.luau の michiShohekiKakusu）だけは、壁の板と
--   丸い頂を見えなくして当たりだけを残す（縁はプレースの物が見せる。フォルダーの Attribute の Kakusu）。
--   タグ MichiShoheki を付ける。地面の高さの計算（Ground）から外さないので、吹き飛んだ個体（Combat/Hanno）は壁に当たって止まる。
--   柵と岩壁の部品は、地面から Takasa（岩壁は部品ごとに少し高く）まで切り立った板の上に、同じ太さの円柱の丸い頂（名前の末尾が
--   Itadaki）を寝かせて載せ、上に平らな足場を残さない（#129 の PM判断 2026-10-22 11:45。上が平らな高さ 13 では、高さ 5 の台の
--   上から跳ぶと柵の上に立てた。面 15 の丸い頂では頂に乗り上げたので、面は 17）
-- - 倒れていない出撃メンバーが、戦闘のフェーズの間に範囲の外（縁から SotoYoyu より外。壁の上や壁の中も外）に FukkiMachi 秒
--   いたら、範囲の中の一番近い点（縁から FukkiFuchi 内側）へ戻す（閉じ込めを解く）。体力・兵力・再出撃・負けの決まりは変えない
--   （倒れた人は動かさず、倒れたことも取り消さない）。戻す点が秘計の落石の岩の並びの中なら、戻す前にいた側の岩の外へ寄せる
--   （#99。プレイヤーはどちらの軍の岩にも止まり、地面の高さの計算は岩を数えないので、そのままだと柱の中に立たせて地面の下へ
--   落とす。落石地点の狭めの道へ戻す点は岩の並びの中になりうる。寄せる関数は RakusekiService が setPlayerSotoProvider で渡す）
-- - 両軍の個体（下忍・上忍・首領）は、EnemyService・GeninKotaiService・JoninKotaiService が、出す位置（clamp）・歩く先
--   （nextPoint）・狙う相手（mitooshi。壁の向こうの相手は狙わない）を範囲に合わせ、範囲の外へ出た個体（isOutside）を範囲の中へ
--   戻して noteFukki で知らせる。部隊のデータの道筋は ButaiService が route で範囲の中だけを通るように直し、足す部隊の位置を
--   clamp で範囲の中に寄せる（伏兵部隊も）。使っていない間は、どの関数も今までの動きを変えない値を返す（上忍のデータの歩きが
--   落石の岩を見る aruku・tsujiru・iwaKakaru・iwaKoeru は除く。下の項）
-- - 個体として出ていない上忍のデータの位置は、JoninService が aruku で、個体と同じ次の点（nextPoint）をたどって歩かせる
--   （挑発で誘い出される間・部隊へ戻る間・部隊を失って拠点へ歩く間。#129 の PM判断 2026-10-21 22:20）。軍を止める落石の岩の
--   並び（RakusekiService が setFusagiProvider で渡す）は越えない
-- - 上忍の帰還の歩き（aruku と、軍を渡した nextPoint）は、軍を止める落石の岩の並びを道筋から除いた迂回路をたどる。迂回路は
--   方針の道のりと同じく自分の軍の拠点だけを通り抜ける（通り抜けない拠点は HoshinService が setTooranaiProvider で渡す）。
--   迂回路も無ければ、岩へ向かわずにその場にとどまる。tsujiru で行けるか、hashi で岩を越えずに向かえる拠点（方針の判断の
--   測り始め）を返す（#129 の PM判断 2026-10-22 09:45「永続落石を『消えるまで待つ』帰還にしない」）。岩が無ければ今までの歩き
-- - 障壁を置いていない間（試験用ステージなど）も、上忍のデータの歩き（aruku）・部隊へ行けるか（tsujiru）・位置を写してよいか
--   （iwaKakaru）・岩を越えた記録（iwaKoeru）は、軍を止める落石の岩の並びを見る（#114 の PM判断 2026-10-27 11:46 の4「道の障壁
--   なしでも実体化していない将が岩を抜ける件は、画面内外で岩の移動遮断を揃える」）。まっすぐ歩いて岩の手前で止まり、迂回路は
--   探さない（まっすぐ岩にかかれば部隊へ戻る道を切られた上忍になる）。nextPoint・hashi・mitooshi は今までどおり（個体は物の岩に
--   止まる。岩を越えずに向かえる拠点は、方針の判断が道に沿って岩の側から測る）
-- - 大火計地域のうち通れる範囲と重ならない（誰も入れない）地域は、HaichiService が大火計の地域に選ばない（setDaikakeiHairuProvider で
--   kasanaru を渡す）。その地域の ID は、置いたフォルダーの Attribute（MichiShoheki.HAIRENAI_ATTRIBUTE。カンマ区切り）にも書き、
--   名札（LabelSentakuController）が今使える地点にしない（#124 の PM判断 2026-10-27 の暫定 C）
-- - 窓口の DumpMichiShoheki で、使っているか・設定・四角と壁の数・狭め・作るときの問題・近道・出撃メンバーの位置と範囲の中か・
--   戻した数と最近の記録と、今の様子（データの位置が範囲の外の部隊、範囲の外にいる個体の数、部隊のデータの位置との間に壁を挟んで
--   離れた下忍の個体）を返す。個体と部隊 ID の一覧は EnemyService が setKotaiLister で渡す

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chika = require(ReplicatedStorage.Shared.Chika)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local MichiShoheki = require(ReplicatedStorage.Shared.MichiShoheki)
local Okiba = require(ReplicatedStorage.Shared.Okiba)
local Rakuseki = require(ReplicatedStorage.Shared.Rakuseki)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local Push = require(script.Parent.Parent.Combat.Push)
local HaichiService = require(script.Parent.HaichiService)
local KukakuService = require(script.Parent.KukakuService)
local StageService = require(script.Parent.StageService)

local MichiShohekiService = {}

-- 壁を置く Workspace のフォルダの名前と、壁の部品に付けるタグ
MichiShohekiService.FOLDER = MichiShoheki.FOLDER
MichiShohekiService.TAG = "MichiShoheki"

-- 戻した個体とプレイヤーの種類
export type FukkiKind = "Player" | "Genin" | "Jonin"

-- 出ている下忍の個体の体と、属する部隊 ID（窓口の確かめ用。EnemyService が渡す）
export type KotaiItem = { model: Model, butai: string?, alive: boolean }

-- 壁の色。柵は濃い木、岩壁と狭めは落石の岩（RakusekiService）に近い灰色の何段か
-- 見た目（形と当たり判定は MichiShoheki.kabeBuhinOf と Config.luau の MichiShoheki 節で決まり、ここは色と材質だけ）。
-- 柵は古びた板塀、岩壁は草の縁が載った石垣にする（伊賀1の景色。2026-11-07 の Studio で土・岩・粘板岩と見比べ、
-- 夜明け前の光でも沈まず和の戦場に見えた石垣にした）
local SAKU_COLOR = Color3.fromRGB(84, 60, 40)
local SAKU_ITADAKI_COLOR = Color3.fromRGB(62, 45, 31)
local IWA_COLORS = {
	Color3.fromRGB(132, 124, 112),
	Color3.fromRGB(122, 116, 106),
	Color3.fromRGB(140, 130, 116),
}
local IWA_KUSA_COLORS = {
	Color3.fromRGB(78, 96, 54),
	Color3.fromRGB(68, 86, 48),
	Color3.fromRGB(86, 102, 60),
}
local SEBAME_COLOR = Color3.fromRGB(118, 110, 100)
-- 隣り合う部品のつなぎ目に隙間を見せないよう、長さに足す分（スタッド）
local TSUGIME = 0.1
-- 壁の部品の端が別の部品の面に突き当たる所（拠点の門の脇・角、出撃地点の足場の角など）は、端の面が相手の面とほぼ同じ面に
-- 重なってちらつく（2026-11-07 の本人の報告。川上の門の脇）。端の位置だけを見た目のために動かす（MichiShoheki.hashiChoseiOf）
local TSUKIDASHI = 0.4
local HIKIKOMI = 0.6
-- 壁を置く地面を探す光線の、床の上からの高さと長さ（スタッド）
local RAY_UE = 500
local RAY_NAGASA = 2000
-- 窓口で返す戻した記録の数と、壁を挟んで部隊から離れた個体の数
local KIROKU_MAX = 20
local KABEGOSHI_MAX = 10
-- 部隊のデータの位置との間に壁を挟んで、この距離（スタッド）より離れた下忍の個体を数える（曲がり角を回る途中は数えない）
local KABEGOSHI_KYORI = 30

type Current = {
	stageId: string,
	hani: MichiShoheki.TsukoHani,
	folder: Folder,
	buhin: { Saku: number, Iwakabe: number, Sebame: number },
	-- 壁の部品に載せた丸い頂の数
	itadaki: number,
	nagasa: { Saku: number, Iwakabe: number },
}

type Kiroku = {
	kind: FukkiKind,
	name: string,
	-- 出撃からの秒
	at: number,
	from: { number },
	to: { number },
}

local changedEvent = Instance.new("BindableEvent")
-- 障壁を置いたときと外したときに発火する（ButaiService が、今の部隊の道筋を直し直す）
MichiShohekiService.changed = changedEvent.Event

-- 今置いている障壁。置いていなければ nil
local current: Current? = nil
-- 窓口の SetMichiShoheki の上書き（nil は既定。ステージの定義の michiShoheki）
local uwagaki: boolean? = nil
-- 出撃しているステージ（出撃から決着かロビーへの戻りまで）
local stageId: string? = nil
local startedAt = os.clock()
-- 倒れていない出撃メンバーが範囲の外へ出た時刻（os.clock）
local sotoSince: { [Player]: number } = {}
-- この出撃で範囲の中へ戻した数と、最近の記録
local fukkiCount: { [FukkiKind]: number } = { Player = 0, Genin = 0, Jonin = 0 }
local kiroku: { Kiroku } = {}
-- 出ている下忍の個体の一覧を返す関数（EnemyService が渡す）
local kotaiLister: (() -> { KotaiItem })? = nil
-- 軍を受け、その軍の個体を止める落石の岩の並び（越えられない四角）を返す関数（RakusekiService が渡す）
local fusagiProvider: ((gun: Gun.Gun) -> { MichiShoheki.Shikaku })? = nil
-- 軍を受け、その軍の上忍が中を通り抜けない拠点（相手の軍と無所属の拠点）の ID を返す関数（HoshinService が渡す）
local tooranaiProvider: ((gun: Gun.Gun) -> { [string]: boolean })? = nil
-- プレイヤーを戻す位置 (x, z) と戻す前にいた位置を受け、落石の岩の並びの中なら、戻す前にいた側の岩の外へ寄せた位置を返す関数
-- （RakusekiService.sotoOfPlayer を RakusekiService が渡す。RakusekiService はこのモジュールを読むので、ここからは読めない）
local playerSotoProvider: Rakuseki.PlayerSoto? = nil
-- 個体が (fromX, fromZ) から次に歩く点 (toX, toZ) を受け、障害物の当たりを回り込む点を返す関数（ShogaiService が渡す。
-- ShogaiService はこのモジュールを読むので、ここからは読めない）。nextPoint・nextPointUkai の結果に掛ける
local yokeruProvider: ((fromX: number, fromZ: number, toX: number, toZ: number) -> (number, number))? = nil

-- 次に歩く点を、障害物の当たりを回り込む点にする（渡されていなければそのまま）
local function yokeru(fromX: number, fromZ: number, toX: number, toZ: number): (number, number)
	local provider = yokeruProvider
	if not provider then
		return toX, toZ
	end
	return provider(fromX, fromZ, toX, toZ)
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

-- ステージで障壁を使うか（窓口の上書きが無ければ、ステージの定義の michiShoheki）
local function usesOf(id: string): boolean
	if uwagaki ~= nil then
		return uwagaki
	end
	local stage = Stages.get(id)
	return stage ~= nil and stage.michiShoheki == true
end

-- 出撃したステージの目印から、範囲を作る入力を読む。配置の構成か拠点の目印が無ければ nil
local function nyuryokuOf(id: string): (MichiShoheki.Nyuryoku?, number)
	local stage = Stages.get(id)
	if not stage or not Haichi.get(id) then
		return nil, 0
	end
	local loaded = HaichiService.load(id)
	if not loaded or #loaded.kyoten == 0 then
		return nil, 0
	end
	local yuka = 0
	local kyoten: { MichiShoheki.NyuryokuKyoten } = {}
	for index, item in loaded.kyoten do
		local position = item.cframe.Position
		local right = item.cframe.XVector
		if index == 1 then
			yuka = position.Y - item.size.Y / 2
		end
		table.insert(kyoten, {
			id = item.id,
			x = position.X,
			z = position.Z,
			ux = right.X,
			uz = right.Z,
			sizeX = item.size.X,
			sizeZ = item.size.Z,
		})
	end
	local tsunagari: { MichiShoheki.NyuryokuTsunagari } = {}
	for _, item in loaded.tsunagari do
		local keiyuten = {}
		for _, point in item.keiyuten do
			table.insert(keiyuten, { x = point.X, z = point.Z })
		end
		table.insert(tsunagari, { kyotenA = item.kyotenA, kyotenB = item.kyotenB, keiyuten = keiyuten })
	end
	local shutsugeki: { MichiShoheki.NyuryokuChiten } = {}
	for _, chiten in KukakuService.shutsugekiChiten(stage.kukaku) do
		local position = chiten.cframe.Position
		table.insert(shutsugeki, { id = tostring(chiten.number), x = position.X, z = position.Z })
	end
	local taihi: { MichiShoheki.NyuryokuChiten } = {}
	for _, chiten in HaichiService.getTaihiChiten() do
		table.insert(taihi, { id = chiten.id, x = chiten.position.X, z = chiten.position.Z })
	end
	local rakuseki: { MichiShoheki.NyuryokuRakuseki } = {}
	local hikei = HaichiService.getHikeiMejirushi()
	if hikei and hikei.stageId == id then
		for _, chiten in hikei.rakuseki do
			table.insert(rakuseki, {
				id = chiten.id,
				kyotenA = chiten.kyotenA,
				kyotenB = chiten.kyotenB,
				x = chiten.position.X,
				z = chiten.position.Z,
			})
		end
	end
	-- サーバーが置き、誰かが近づく物（兵器・罠の置物・ずれて出る将。Okiba.luau。#282）。拠点と道の中に無ければ足場で範囲へ入れる
	local okimono: { MichiShoheki.NyuryokuChiten } = {}
	local hiroba: { MichiShoheki.NyuryokuHiroba } = {}
	local bounds = KukakuService.bounds(stage.kukaku)
	if bounds then
		-- 道の外へ広がる平地（配置の欄 hiroba。#710）
		for _, item in Haichi.hirobaOf(id) do
			table.insert(hiroba, {
				id = item.id,
				x = bounds.Position.X + item.x,
				z = bounds.Position.Z + item.z,
				sizeX = item.sizeX,
				sizeZ = item.sizeZ,
			})
		end
		local kyotenCenter: { [string]: Okiba.Point } = {}
		for _, item in kyoten do
			kyotenCenter[item.id] = { x = item.x, z = item.z }
		end
		local resolved, mondai = Okiba.resolve(
			Okiba.listOf(id),
			{ x = bounds.Position.X, z = bounds.Position.Z },
			function(ref: string): Okiba.Point?
				return kyotenCenter[ref]
			end,
			function(ref: string): Okiba.Point?
				local chiiki = HaichiService.daikakeiChiikiOf(ref)
				return if chiiki then { x = chiiki.cframe.Position.X, z = chiiki.cframe.Position.Z } else nil
			end
		)
		for _, message in mondai do
			warn(`MichiShohekiService: ステージ {id} の道の障壁: {message}`)
		end
		okimono = resolved
	end
	return {
		kyoten = kyoten,
		tsunagari = tsunagari,
		shutsugeki = shutsugeki,
		taihi = taihi,
		rakuseki = rakuseki,
		okimono = okimono,
		hiroba = hiroba,
	},
		yuka
end

local function newPart(name: string, size: Vector3, cframe: CFrame, parent: Instance, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = name
	if shape then
		part.Shape = shape
	end
	part.Anchored = true
	part.CanCollide = true
	part.CanTouch = false
	part.Size = size
	part.CFrame = cframe
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	CollectionService:AddTag(part, MichiShohekiService.TAG)
	part.Parent = parent
	return part
end

-- 範囲の壁と狭めの岩を、folder に置く。yuka は地面が見つからないときの床の高さ。kakusu が true なら、壁の板と丸い頂を
-- 見えなくする（当たりは同じ。ステージの定義の michiShohekiKakusu。プレースの土手と柵が縁を見せる区画。狭めの岩は見せる）。
-- kakusuZ は、岩壁だけを見えなくする帯（ワールドの z。ステージの定義の michiShohekiKakusuHani）。部品の両端が帯に入る岩壁を
-- 見えなくし、木の柵と帯の外の岩壁は見せる。
-- hikui は、壁を見た目だけ低くする四角（ステージの定義の michiShohekiHikui）。当たりの板と頂は見えなくし、同じ所に、当たりも光線も
-- 受けない低い板と頂を置く。
-- 壁の部品（MichiShoheki.kabeBuhinOf）は、切り立った板の上に、同じ太さの円柱の丸い頂を寝かせて載せる（上に平らな足場を残さない。
-- #129 の PM判断 2026-10-22 11:45）。板は Shizumi だけ地面の下へ沈め、地面から面の高さまで立てる
local function placeKabe(
	hani: MichiShoheki.TsukoHani,
	folder: Folder,
	yuka: number,
	kakusu: boolean,
	kakusuZ: { { minZ: number, maxZ: number } },
	hikui: { takasa: number, shikaku: { string } }?
): Current
	local settei = Config.MichiShoheki
	-- 地面を読む光線から、門の壁と扉（MonService が出撃のたびに Workspace.Mon へ置く。#159）を外す。門の壁の線に乗った
	-- 壁の部品が、門の壁の上面（高さ 24）を地面と読んで浮かないように（#154）
	local nozoku: { Instance } = { folder }
	local mon = workspace:FindFirstChild("Mon")
	if mon then
		table.insert(nozoku, mon)
	end
	local excluded = Ground.excludedOf(nozoku)
	local function groundAt(x: number, z: number): number
		local result = Ground.raycast(Vector3.new(x, yuka + RAY_UE, z), Vector3.new(0, -RAY_NAGASA, 0), excluded, true)
		return if result then result.Position.Y else yuka
	end
	local buhin = { Saku = 0, Iwakabe = 0, Sebame = 0 }
	local itadaki = 0
	local nagasa = { Saku = 0, Iwakabe = 0 }
	for _, kabe in hani.kabe do
		local length = math.sqrt((kabe.bx - kabe.ax) ^ 2 + (kabe.bz - kabe.az) ^ 2)
		if length >= 0.05 then
			nagasa[kabe.kind] += length
		end
	end
	local list = MichiShoheki.kabeBuhinOf(hani)
	local chosei = MichiShoheki.hashiChoseiOf(list, TSUKIDASHI, HIKIKOMI, TSUGIME)
	for index, item in list do
		local y = groundAt(item.x, item.z)
		local along = Vector3.new(item.ux, 0, item.uz)
		local hajime, owari = chosei[index][1], chosei[index][2]
		local length = item.nagasa + TSUGIME + hajime + owari
		local shift = (owari - hajime) / 2
		local x, z = item.x + item.ux * shift, item.z + item.uz * shift
		-- 切り立った板と、その上の丸い頂を置く。men は板の面の高さ
		local function oku(name: string, men: number): (Part, Part)
			local center = Vector3.new(x, y - settei.Shizumi + (men + settei.Shizumi) / 2, z)
			local part = newPart(
				name,
				Vector3.new(item.atsusa, men + settei.Shizumi, length),
				CFrame.lookAt(center, center + along),
				folder
			)
			-- 丸い頂。円柱の軸は部品の X の向きなので、X を壁の長さの向きに合わせ、軸を面の上の端の高さに置く
			local cap = newPart(
				`{name}Itadaki`,
				Vector3.new(length, item.itadaki, item.itadaki),
				CFrame.fromMatrix(Vector3.new(x, y + men, z), along, Vector3.yAxis),
				folder,
				Enum.PartType.Cylinder
			)
			if item.kind == "Saku" then
				part.Material = Enum.Material.WoodPlanks
				part.Color = SAKU_COLOR
				cap.Material = Enum.Material.Wood
				cap.Color = SAKU_ITADAKI_COLOR
			else
				part.Material = Enum.Material.Cobblestone
				part.Color = IWA_COLORS[item.bango % #IWA_COLORS + 1]
				cap.Material = Enum.Material.LeafyGrass
				cap.Color = IWA_KUSA_COLORS[(item.bango * 7) % #IWA_KUSA_COLORS + 1]
			end
			return part, cap
		end
		local name = `{item.kind}{item.bango}`
		local part, cap = oku(name, item.men)
		local kakusuBuhin = kakusu
		if not kakusuBuhin and item.kind ~= "Saku" then
			local za, zb = z - item.uz * length / 2, z + item.uz * length / 2
			for _, obi in kakusuZ do
				if math.min(za, zb) >= obi.minZ and math.max(za, zb) <= obi.maxZ then
					kakusuBuhin = true
					break
				end
			end
		end
		if not kakusuBuhin and hikui and table.find(hikui.shikaku, item.shikaku) then
			kakusuBuhin = true
			local hikuiPart, hikuiCap = oku(`{name}Hikui`, hikui.takasa - item.itadaki / 2)
			for _, mitame in { hikuiPart, hikuiCap } do
				mitame.CanCollide = false
				mitame.CanQuery = false
			end
		end
		if kakusuBuhin then
			part.Transparency = 1
			part.CastShadow = false
			cap.Transparency = 1
			cap.CastShadow = false
		end
		part:SetAttribute("Shikaku", item.shikaku)
		cap:SetAttribute("Shikaku", item.shikaku)
		buhin[item.kind] += 1
		itadaki += 1
	end
	for _, sebame in hani.sebame do
		local y = groundAt(sebame.x, sebame.z)
		local takasa = MichiShoheki.sebameTakasaOf()
		local center = Vector3.new(sebame.x, y - settei.Shizumi + (takasa + settei.Shizumi) / 2, sebame.z)
		local part = newPart(
			sebame.id,
			Vector3.new(sebame.hv * 2, takasa + settei.Shizumi, sebame.hu * 2),
			CFrame.lookAt(center, center + Vector3.new(sebame.ux, 0, sebame.uz)),
			folder
		)
		part.Material = Enum.Material.Cobblestone
		part.Color = SEBAME_COLOR
		part:SetAttribute("Rakuseki", sebame.ref)
		buhin.Sebame += 1
	end
	return {
		stageId = "",
		hani = hani,
		folder = folder,
		buhin = buhin,
		itadaki = itadaki,
		nagasa = nagasa,
	}
end

-- 置いている障壁を外す
local function remove()
	local placed = current
	current = nil
	table.clear(sotoSince)
	if placed then
		placed.folder:Destroy()
	end
	local stray = workspace:FindFirstChild(MichiShohekiService.FOLDER)
	if stray then
		stray:Destroy()
	end
	if placed then
		changedEvent:Fire()
	end
end

-- 大火計地域の目印の中心と向き cframe・大きさ size を、MichiShoheki.kasanaru に渡す形にする（長さの向きは目印の右の向きを
-- 水平にしたもので、大きさの X がその向き、Z が直角な向き）
local function chiikiOf(id: string, cframe: CFrame, size: Vector3): MichiShoheki.DaikakeiChiiki
	local right = cframe.RightVector
	local nagasa = math.sqrt(right.X * right.X + right.Z * right.Z)
	local ux, uz = 1, 0
	if nagasa > 1e-6 then
		ux, uz = right.X / nagasa, right.Z / nagasa
	end
	local center = cframe.Position
	return { id = id, x = center.X, z = center.Z, ux = ux, uz = uz, hu = size.X / 2, hv = size.Z / 2 }
end

-- ステージ id の大火計地域のうち、範囲 hani と重ならない（誰も入れない）地域の ID（大火計の発動と敵軍の秘計の判断が
-- 選ばない地域と同じ判定。#124 の PM判断 2026-10-27 の暫定 C）。読み込んだ秘計の目印が別のステージのものなら空
local function hairenaiOf(hani: MichiShoheki.TsukoHani, id: string): { string }
	local hikei = HaichiService.getHikeiMejirushi()
	if not hikei or hikei.stageId ~= id then
		return {}
	end
	local list = {}
	for _, chiiki in hikei.daikakei do
		table.insert(list, chiikiOf(chiiki.id, chiiki.cframe, chiiki.size))
	end
	return MichiShoheki.hairenaiOf(hani, list)
end

-- 出撃しているステージの障壁を置き直す。置けなかったら理由を返す。フォルダーの Attribute（HAIRENAI_ATTRIBUTE）に、誰も入れない
-- 大火計地域の ID を書く（名札が今使える地点にしないのに読む。障壁を外せばフォルダーごと消え、どの地域も入れる）
local function build(id: string): string?
	remove()
	local nyuryoku, yuka = nyuryokuOf(id)
	if not nyuryoku then
		return `ステージ {id} は配置の構成か拠点の目印が無いので、障壁を置かない`
	end
	local hani = MichiShoheki.build(nyuryoku)
	for _, message in hani.mondai do
		warn(`MichiShohekiService: ステージ {id} の道の障壁: {message}`)
	end
	local folder = Instance.new("Folder")
	folder.Name = MichiShohekiService.FOLDER
	folder:SetAttribute("Stage", id)
	folder:SetAttribute(MichiShoheki.HAIRENAI_ATTRIBUTE, MichiShoheki.encodeHairenai(hairenaiOf(hani, id)))
	local stage = Stages.get(id)
	local kakusu = stage ~= nil and stage.michiShohekiKakusu == true
	folder:SetAttribute("Kakusu", kakusu)
	local kakusuZ: { { minZ: number, maxZ: number } } = {}
	local bounds = if stage then KukakuService.bounds(stage.kukaku) else nil
	if stage and stage.michiShohekiKakusuHani and bounds then
		for _, obi in stage.michiShohekiKakusuHani do
			table.insert(kakusuZ, { minZ = bounds.Position.Z + obi.minZ, maxZ = bounds.Position.Z + obi.maxZ })
		end
	end
	local placed = placeKabe(hani, folder, yuka, kakusu, kakusuZ, if stage then stage.michiShohekiHikui else nil)
	placed.stageId = id
	folder.Parent = workspace
	current = placed
	changedEvent:Fire()
	return nil
end

-- 出撃しているステージに、今の設定を当てる（使うなら置き、使わないなら外す）。何をしたかの文を返す
local function apply(): string
	local id = stageId
	if not id then
		remove()
		return "出撃していないので、次の出撃から効く"
	end
	if not usesOf(id) then
		local had = current ~= nil
		remove()
		return if had
			then `ステージ {id} の障壁を外した`
			else `ステージ {id} には障壁を置いていない`
	end
	local failed = build(id)
	if failed then
		return failed
	end
	local placed = current :: Current
	local buhin = placed.buhin
	return `ステージ {id} に障壁を置いた（部品は柵 {buhin.Saku}・岩壁 {buhin.Iwakabe}・狭め {buhin.Sebame} 個、`
		.. `通れる範囲の四角 {#placed.hani.shikaku} 個）`
end

-- 障壁を置いているか（置いている間だけ、個体と部隊の動きを範囲に合わせる）
function MichiShohekiService.isActive(): boolean
	return current ~= nil
end

-- 点が通れる範囲の中か（縁から fuchi 内側。省くと 0）。障壁を置いていなければ true
function MichiShohekiService.contains(x: number, z: number, fuchi: number?): boolean
	local placed = current
	if not placed then
		return true
	end
	return MichiShoheki.contains(placed.hani, x, z, fuchi or 0)
end

-- 向きのある水平の範囲（中心と向き cframe、大きさ size の X と Z）が通れる範囲と重なるか（誰かが入れるか）。
-- 障壁を置いていなければ true。大火計地域の選び方に使う（#124 の PM判断 2026-10-27 の暫定 C）
function MichiShohekiService.kasanaru(cframe: CFrame, size: Vector3): boolean
	local placed = current
	if not placed then
		return true
	end
	local c = chiikiOf("", cframe, size)
	return MichiShoheki.kasanaru(placed.hani, c.x, c.z, c.ux, c.uz, c.hu, c.hv)
end

-- 個体か人が範囲の外にいるか（縁から SotoYoyu より外）。障壁を置いていなければ false
function MichiShohekiService.isOutside(x: number, z: number): boolean
	local placed = current
	if not placed then
		return false
	end
	return not MichiShoheki.contains(placed.hani, x, z, -Config.MichiShoheki.SotoYoyu)
end

-- 範囲の外の点を、縁から fuchi（省くと KotaiFuchi）内側の一番近い点へ寄せる。中か、障壁を置いていなければそのまま
function MichiShohekiService.clamp(x: number, z: number, fuchi: number?): (number, number)
	local placed = current
	if not placed then
		return x, z
	end
	return MichiShoheki.clamp(placed.hani, x, z, fuchi or Config.MichiShoheki.KotaiFuchi)
end

-- 軍 gun の上忍の帰還の歩きの決まり（自分の軍を止める落石の岩の並びと、中を通り抜けない拠点。#129 の PM判断
-- 2026-10-22 09:45）。軍を渡さないか、その軍を止める岩が無ければ nil（今までの歩き）
local function kiseiOf(gun: Gun.Gun?): MichiShoheki.Kisei?
	local provider = fusagiProvider
	if not gun or not provider then
		return nil
	end
	local ok, fusagi = pcall(provider, gun)
	if not ok then
		warn(`MichiShohekiService: 落石の岩の並びを読めなかった: {fusagi}`)
		return nil
	end
	if #fusagi == 0 then
		return nil
	end
	local tooranai: { [string]: boolean }? = nil
	local lister = tooranaiProvider
	if lister then
		local listed, result = pcall(lister, gun)
		if listed then
			tooranai = result
		else
			warn(`MichiShohekiService: 通り抜けない拠点を読めなかった: {result}`)
		end
	end
	return { fusagi = fusagi, tooranai = tooranai }
end

-- 個体が (fromX, fromZ) から (toX, toZ) へ向かうときに次に歩く点（縁から KotaiFuchi 内側で、壁を回り込む）。
-- 軍 gun を渡すと、上忍の帰還の歩きの決まり（自分の軍を止める落石の岩の並びを除いた迂回路。迂回路が無ければ今の位置）にする。
-- 障壁を置いていなければ行き先そのまま。どちらも、障害物の当たり（ShogaiService）があれば回り込む点にする
function MichiShohekiService.nextPoint(
	fromX: number,
	fromZ: number,
	toX: number,
	toZ: number,
	gun: Gun.Gun?
): (number, number)
	local placed = current
	if not placed then
		return yokeru(fromX, fromZ, toX, toZ)
	end
	local x, z =
		MichiShoheki.nextPoint(placed.hani, fromX, fromZ, toX, toZ, Config.MichiShoheki.KotaiFuchi, kiseiOf(gun))
	return yokeru(fromX, fromZ, x, z)
end

-- 岩を迂回する歩きの次の点（#334。付いてくる人物と同行する首領。MichiShoheki.nextPointUkai）。今までの次の点
-- （軍を渡さない nextPoint）と同じ値を返し、今の位置から行き先までの今までの道筋が、軍 gun を止める落石の岩の並びにかかって
-- 迂回路があるときだけ、岩の並びを除いた迂回路の次の点に替える。渡すのは岩の並びだけで、通り抜けない拠点（上忍の歩きの
-- tooranai）は見ない（route の ukaiGun と同じ。見ると、相手の軍の拠点を挟む回り道が無くなる）。障壁を置いていなければ
-- 行き先そのまま
function MichiShohekiService.nextPointUkai(
	fromX: number,
	fromZ: number,
	toX: number,
	toZ: number,
	gun: Gun.Gun
): (number, number)
	local placed = current
	if not placed then
		return yokeru(fromX, fromZ, toX, toZ)
	end
	local kisei = kiseiOf(gun)
	local x, z = MichiShoheki.nextPointUkai(
		placed.hani,
		fromX,
		fromZ,
		toX,
		toZ,
		Config.MichiShoheki.KotaiFuchi,
		if kisei then { fusagi = kisei.fusagi } else nil
	)
	return yokeru(fromX, fromZ, x, z)
end

-- 軍 gun を止める落石の岩の並びの鍵（MichiShoheki.fusagiKagiOf。岩が無ければ空）。岩が落ちた・消えたを、前の鍵と比べて
-- 知るのに使う（#334。岩を迂回する道筋を渡した側が、引き直すきっかけにする）
function MichiShohekiService.iwaKagi(gun: Gun.Gun): string
	local kisei = kiseiOf(gun)
	return if kisei then MichiShoheki.fusagiKagiOf(kisei.fusagi) else ""
end

-- 軍 gun の上忍が (fromX, fromZ) から (toX, toZ) へ、帰還の歩き（nextPoint・aruku と同じ決まり）で行けるか。
-- 自分の軍を止める落石の岩が無ければ true。障壁を置いていなければ、まっすぐの線分が岩の並びにかからなければ true
-- （#114 の PM判断 2026-10-27 11:46 の4）
function MichiShohekiService.tsujiru(fromX: number, fromZ: number, toX: number, toZ: number, gun: Gun.Gun): boolean
	local placed = current
	if not placed then
		return MichiShoheki.tsujiru(nil, fromX, fromZ, toX, toZ, nil, kiseiOf(gun))
	end
	return MichiShoheki.tsujiru(placed.hani, fromX, fromZ, toX, toZ, Config.MichiShoheki.KotaiFuchi, kiseiOf(gun))
end

-- 軍 gun の上忍が (x, z) から、自分の軍を止める落石の岩を越えず、ほかの拠点を通らずに向かえる拠点と道のり（方針の判断の
-- 測り始め。Hoshin の上忍の hashi）。障壁を置いていないか、岩が無いか、拠点の中なら nil
function MichiShohekiService.hashi(x: number, z: number, gun: Gun.Gun): { [string]: number }?
	local placed = current
	if not placed then
		return nil
	end
	return MichiShoheki.hashiOf(placed.hani, x, z, Config.MichiShoheki.KotaiFuchi, kiseiOf(gun))
end

-- 2点を結ぶ線が、軍 gun の個体を止める落石の岩の並びにかかるか。岩が無ければ false。障壁を置いていなくても岩は見る
-- （#114 の PM判断 2026-10-27 11:46 の4）
function MichiShohekiService.iwaKakaru(ax: number, az: number, bx: number, bz: number, gun: Gun.Gun): boolean
	local placed = current
	return MichiShoheki.iwaKakaru(if placed then placed.hani else nil, ax, az, bx, bz, kiseiOf(gun))
end

-- 2点を結ぶ線が、軍 gun の個体を止める落石の岩の並ぶ線を越えるか（岩をすり抜けたかの記録）。岩が無ければ false。
-- 障壁を置いていなくても岩は見る（#114 の PM判断 2026-10-27 11:46 の4）
function MichiShohekiService.iwaKoeru(ax: number, az: number, bx: number, bz: number, gun: Gun.Gun): boolean
	local placed = current
	return MichiShoheki.iwaKoeru(if placed then placed.hani else nil, ax, az, bx, bz, kiseiOf(gun))
end

-- 2点の間に壁が無いか（線分が範囲の中だけを通り、狭めの岩にかからないか）。個体が壁の向こうの相手を狙わないのに使う。
-- 範囲の縁から SotoYoyu までの外にいる点（壁に体が触れている人と個体）は、範囲の中へ寄せてから見る。
-- それより外の点は見通せないとする。障壁を置いていなければ true
function MichiShohekiService.mitooshi(ax: number, az: number, bx: number, bz: number): boolean
	local placed = current
	if not placed then
		return true
	end
	local hani = placed.hani
	local yoyu = -Config.MichiShoheki.SotoYoyu
	local points = { { ax, az }, { bx, bz } }
	for _, point in points do
		if not MichiShoheki.contains(hani, point[1], point[2], 0) then
			if not MichiShoheki.contains(hani, point[1], point[2], yoyu) then
				return false
			end
			point[1], point[2] = MichiShoheki.clamp(hani, point[1], point[2], 0)
		end
	end
	return MichiShoheki.segmentClear(hani, points[1][1], points[1][2], points[2][1], points[2][2], 0)
end

-- 部隊のデータの道筋（points の順にたどる）を、範囲の中だけを通る道筋に直す（from を含まない）。
-- 障壁を置いていなければ points の写し。ukaiGun を渡すと、その軍を止める落石の岩の並びにかかる区間を、岩の並びを除いた
-- 迂回路に替える（#334。目的地を差し替えた部隊が、落とされた岩の手前で止まり続けないように。迂回路が無ければ今までの
-- 道筋のまま）。渡すのは岩の並びだけで、通り抜けない拠点（上忍の歩きの tooranai）は見ない（部隊のデータは今までも
-- 相手の軍の拠点の中を通る。見ると、相手の軍の拠点を挟む回り道が無くなる）。省くか、その軍を止める岩が無ければ今までどおり
function MichiShohekiService.route(
	fromX: number,
	fromZ: number,
	points: { MichiShoheki.Point },
	ukaiGun: Gun.Gun?
): { MichiShoheki.Point }
	local placed = current
	if not placed then
		local copy = {}
		for _, point in points do
			table.insert(copy, { x = point.x, z = point.z })
		end
		return copy
	end
	local kisei = if ukaiGun then kiseiOf(ukaiGun) else nil
	return MichiShoheki.route(placed.hani, fromX, fromZ, points, 0, if kisei then { fusagi = kisei.fusagi } else nil)
end

-- 個体として出ていない上忍のデータの位置を、(fromX, fromZ) から (toX, toZ) へ kyori だけ歩かせる（MichiShoheki.aruku）。
-- 障壁を置いている間は、個体と同じ次の点（縁から KotaiFuchi 内側）をたどって壁を回り込み、範囲の外を横切らず、
-- 軍 gun の個体を止める落石の岩の並びを除いた迂回路をたどる（迂回路が無ければその場にとどまり、岩の並びの手前で止まる）。
-- 置いていなければまっすぐ歩き、軍 gun の個体を止める落石の岩の並びの手前で止まる（迂回路は探さない。#114 の PM判断
-- 2026-10-27 11:46 の4）。行き先から tomari の距離で着いたとする。歩いた後の位置・着いたか・余った距離を返す
function MichiShohekiService.aruku(
	fromX: number,
	fromZ: number,
	toX: number,
	toZ: number,
	kyori: number,
	tomari: number,
	gun: Gun.Gun?
): (number, number, boolean, number)
	local placed = current
	if not placed then
		return MichiShoheki.aruku(nil, fromX, fromZ, toX, toZ, kyori, tomari, nil, kiseiOf(gun))
	end
	return MichiShoheki.aruku(
		placed.hani,
		fromX,
		fromZ,
		toX,
		toZ,
		kyori,
		tomari,
		Config.MichiShoheki.KotaiFuchi,
		kiseiOf(gun)
	)
end

-- 出ている下忍の個体と属する部隊 ID の一覧を返す関数を登録する（窓口の DumpMichiShoheki の確かめ用）
function MichiShohekiService.setKotaiLister(lister: (() -> { KotaiItem })?)
	kotaiLister = lister
end

-- 軍を受け、その軍の個体を止める落石の岩の並び（越えられない四角）を返す関数を登録する（RakusekiService が渡す）。
-- 個体として出ていない上忍の歩き（aruku）が、岩を越えないのに使う（障壁を置いていない間も）
function MichiShohekiService.setYokeruProvider(provider: ((
	fromX: number,
	fromZ: number,
	toX: number,
	toZ: number
) -> (number, number))?)
	yokeruProvider = provider
end

function MichiShohekiService.setFusagiProvider(provider: ((gun: Gun.Gun) -> { MichiShoheki.Shikaku })?)
	fusagiProvider = provider
end

-- 軍を受け、その軍の上忍が中を通り抜けない拠点（相手の軍と無所属の拠点）の ID を返す関数を登録する（HoshinService が渡す）。
-- 岩の並びを除いた迂回路が、方針の道のりと同じく相手の拠点を通り抜けないのに使う
function MichiShohekiService.setTooranaiProvider(provider: ((gun: Gun.Gun) -> { [string]: boolean })?)
	tooranaiProvider = provider
end

-- プレイヤーを戻す位置 (x, z) と戻す前にいた位置を受け、落石の岩の並びの中なら岩の外へ寄せた位置を返す関数を登録する
-- （RakusekiService が sotoOfPlayer を渡す。nil で外す）
function MichiShohekiService.setPlayerSotoProvider(provider: Rakuseki.PlayerSoto?)
	playerSotoProvider = provider
end

-- プレイヤーを戻す位置 (x, z) が落石の岩の並びの中なら、戻す前にいた位置 (refX, refZ) の側の岩の外へ寄せた位置。
-- 寄せる関数が登録されていないか、失敗したらそのまま
local function playerSoto(x: number, z: number, refX: number, refZ: number): (number, number)
	local provider = playerSotoProvider
	if not provider then
		return x, z
	end
	local ok, nx, nz = pcall(provider, x, z, refX, refZ)
	if not ok then
		warn(`MichiShohekiService: 落石の岩の外へ寄せられなかった: {nx}`)
		return x, z
	end
	return nx, nz
end

-- 範囲の外から中へ戻した個体と人を数え、出力に出す
function MichiShohekiService.noteFukki(
	kind: FukkiKind,
	name: string,
	fromX: number,
	fromZ: number,
	toX: number,
	toZ: number
)
	fukkiCount[kind] += 1
	table.insert(kiroku, {
		kind = kind,
		name = name,
		at = round(os.clock() - startedAt),
		from = { round(fromX), round(fromZ) },
		to = { round(toX), round(toZ) },
	})
	while #kiroku > KIROKU_MAX do
		table.remove(kiroku, 1)
	end
	print(
		`[MichiShoheki] {kind} {name} を範囲の外 ({round(fromX)}, {round(fromZ)}) から ({round(toX)}, {round(toZ)}) へ戻した`
	)
end

-- ワールドの点が、出撃したステージの地下の通り道の中か（#710。範囲は地上の四角なので、地下にいる人は範囲の外に見える）
local function chikaKa(position: Vector3): boolean
	local id = StageService.getStage()
	local stage = if id then Stages.get(id) else nil
	local list = Haichi.chikaOf(id)
	local bounds = if stage and #list > 0 then KukakuService.bounds(stage.kukaku) else nil
	return bounds ~= nil
		and Chika.nakaKa(list, position.X - bounds.Position.X, position.Y, position.Z - bounds.Position.Z)
end

-- 倒れていない出撃メンバーが範囲の外に FukkiMachi 秒いたら、範囲の中の一番近い点へ戻す（地下の通り道の中にいる人は除く）
local function fukkiMembers()
	local placed = current
	if not placed or StageService.getPhase() ~= "Battle" then
		table.clear(sotoSince)
		return
	end
	local settei = Config.MichiShoheki
	local now = os.clock()
	local members = StageService.getMembers()
	for player in sotoSince do
		if not table.find(members, player) then
			sotoSince[player] = nil
		end
	end
	for _, member in members do
		local character = member.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not character or not humanoid or not root or humanoid.Health <= 0 then
			sotoSince[member] = nil
			continue
		end
		local position = root.Position
		if MichiShoheki.contains(placed.hani, position.X, position.Z, -settei.SotoYoyu) or chikaKa(position) then
			sotoSince[member] = nil
			continue
		end
		local since = sotoSince[member]
		if not since then
			sotoSince[member] = now
			continue
		end
		if now - since < settei.FukkiMachi then
			continue
		end
		sotoSince[member] = nil
		local x, z = MichiShoheki.clamp(placed.hani, position.X, position.Z, settei.FukkiFuchi)
		-- 落石の岩の並びの中なら、戻す前にいた側の岩の外へ寄せる（柱の中に立たせない）
		x, z = playerSoto(x, z, position.X, position.Z)
		Push.stop(root)
		if Ground.placeCharacter(character, x, z) then
			root.AssemblyLinearVelocity = Vector3.zero
			MichiShohekiService.noteFukki("Player", member.Name, position.X, position.Z, x, z)
		end
	end
end

-- 今の部隊と個体の様子。データの位置が範囲の外の部隊、範囲の外にいる生きている個体（下忍と上忍・首領）の数、
-- 部隊のデータの位置との間に壁を挟んで KABEGOSHI_KYORI より離れた下忍の個体
local function imaOf(hani: MichiShoheki.TsukoHani): { [string]: any }
	local yoyu = -Config.MichiShoheki.SotoYoyu
	local butaiIchi: { [string]: Vector2 } = {}
	local butaiSoto = {}
	local butaiFolder = ReplicatedStorage:FindFirstChild("Butai")
	for _, config in if butaiFolder then butaiFolder:GetChildren() else {} do
		local position = config:GetAttribute("Position")
		if typeof(position) == "Vector2" then
			butaiIchi[config.Name] = position
			if not MichiShoheki.contains(hani, position.X, position.Y, yoyu) then
				table.insert(butaiSoto, { id = config.Name, x = round(position.X), z = round(position.Y) })
			end
		end
	end
	local geninKazu, geninSoto = 0, 0
	local kabegoshi = {}
	local kabegoshiKazu = 0
	for _, item in if kotaiLister then kotaiLister() else {} do
		local root = item.model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if item.alive and root then
			geninKazu += 1
			local position = root.Position
			if not MichiShoheki.contains(hani, position.X, position.Z, yoyu) then
				geninSoto += 1
			end
			local ichi = if item.butai then butaiIchi[item.butai] else nil
			if ichi then
				local dx, dz = ichi.X - position.X, ichi.Y - position.Z
				if
					dx * dx + dz * dz > KABEGOSHI_KYORI * KABEGOSHI_KYORI
					and not MichiShohekiService.mitooshi(position.X, position.Z, ichi.X, ichi.Y)
				then
					kabegoshiKazu += 1
					if #kabegoshi < KABEGOSHI_MAX then
						table.insert(kabegoshi, {
							name = item.model.Name,
							butai = item.butai,
							kotai = { round(position.X), round(position.Z) },
							data = { round(ichi.X), round(ichi.Y) },
						})
					end
				end
			end
		end
	end
	local joninKazu, joninSoto = 0, 0
	local joninFolder = workspace:FindFirstChild("JoninKotai")
	for _, model in if joninFolder then joninFolder:GetChildren() else {} do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if humanoid and root and humanoid.Health > 0 then
			joninKazu += 1
			if not MichiShoheki.contains(hani, root.Position.X, root.Position.Z, yoyu) then
				joninSoto += 1
			end
		end
	end
	return {
		butaiSoto = butaiSoto,
		genin = { kazu = geninKazu, soto = geninSoto, kabegoshi = kabegoshiKazu, kabegoshiRei = kabegoshi },
		jonin = { kazu = joninKazu, soto = joninSoto },
	}
end

local function describe(): { [string]: any }
	local placed = current
	local id = stageId
	local stage = if id then Stages.get(id) else nil
	local result: { [string]: any } = {
		tsukau = placed ~= nil,
		settei = if uwagaki == true then "on" elseif uwagaki == false then "off" else "default",
		stage = id,
		kitei = if stage then stage.michiShoheki == true else nil,
		kakusu = if placed then placed.folder:GetAttribute("Kakusu") == true else nil,
		haba = {
			michi = Config.MichiShoheki.MichiHaba,
			ashiba = Config.MichiShoheki.AshibaHaba,
			sebame = Config.MichiShoheki.SebameHaba,
			takasa = Config.MichiShoheki.Takasa,
			-- 壁の丸い頂の上の端（柵と、岩壁の一番低い部品）と、落石地点の狭めの岩の高さ
			itadaki = Config.MichiShoheki.Takasa + Config.MichiShoheki.Atsusa / 2,
			sebameTakasa = MichiShoheki.sebameTakasaOf(),
		},
		fukki = table.clone(fukkiCount),
		saikin = kiroku,
	}
	if placed then
		local hani = placed.hani
		local shikaku: { [string]: number } = {}
		for _, item in hani.shikaku do
			shikaku[item.kind] = (shikaku[item.kind] or 0) + 1
		end
		result.shikaku = shikaku
		result.kabe = {
			kukan = #hani.kabe,
			buhin = placed.buhin,
			itadaki = placed.itadaki,
			nagasa = { Saku = round(placed.nagasa.Saku), Iwakabe = round(placed.nagasa.Iwakabe) },
		}
		local sebame: { [string]: number } = {}
		for _, item in hani.sebame do
			sebame[item.ref] = (sebame[item.ref] or 0) + 1
		end
		result.sebame = sebame
		result.mondai = hani.mondai
		result.chikamichi = MichiShoheki.chikamichiOf(hani)
		local members = {}
		for _, member in StageService.getMembers() do
			local character = member.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local position = root.Position
				members[member.Name] = {
					x = round(position.X),
					z = round(position.Z),
					naka = MichiShoheki.contains(hani, position.X, position.Z, -Config.MichiShoheki.SotoYoyu),
				}
			end
		end
		result.members = members
		result.ima = imaOf(hani)
	end
	return result
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetMichiShoheki",
		"<on|off|default>",
		"道の障壁（#129 の試験。通れる範囲の外側の岩壁と柵）を使うかを上書きする。default でステージの定義（Stages.luau の "
			.. "michiShoheki）に戻す。出撃している間に打つとすぐ置くか外し、出撃し直しても続く。テストプレイを止めれば消える",
		function(value)
			local text = string.lower(tostring(value or ""))
			if text == "on" or text == "true" then
				uwagaki = true
			elseif text == "off" or text == "false" then
				uwagaki = false
			elseif text == "default" then
				uwagaki = nil
			else
				error(`on・off・default のどれかで指定する（{tostring(value)}）`, 0)
			end
			local setting = if uwagaki == true
				then "使う設定にした（出撃し直しても続き、default で既定に戻す）"
				elseif
					uwagaki == false
				then "使わない設定にした（出撃し直しても続き、default で既定に戻す）"
				else "既定（ステージの定義の michiShoheki）に戻した"
			return `道の障壁を{setting}。{apply()}`
		end
	)
	DebugCommand.register(
		"DumpMichiShoheki",
		"",
		"道の障壁を置いているか・設定・通れる範囲の四角と壁の数・落石地点の狭め・作るときの問題・近道・出撃メンバーの位置と"
			.. "範囲の中か・範囲の中へ戻した数と最近の記録（出撃からの秒）と、今の様子（ima。データの位置が範囲の外の部隊・"
			.. "範囲の外にいる個体の数・部隊のデータの位置との間に壁を挟んで離れた下忍の個体）を返す",
		function()
			return HttpService:JSONEncode(describe())
		end
	)
end

function MichiShohekiService.start()
	registerDebugCommands()
	-- 誰も入れない大火計地域は、発動でも敵軍の秘計の判断でも選ばない
	HaichiService.setDaikakeiHairuProvider(function(chiiki: HaichiService.LoadedDaikakei): boolean
		return MichiShohekiService.kasanaru(chiiki.cframe, chiiki.size)
	end)
	StageService.started:Connect(function(info: StageService.StartInfo)
		stageId = info.stageId
		startedAt = os.clock()
		table.clear(kiroku)
		for kind in fukkiCount do
			fukkiCount[kind] = 0
		end
		remove()
		-- HaichiService が落石地点と退避地点を読み終えてから置く
		task.defer(function()
			if stageId == info.stageId and usesOf(info.stageId) then
				local failed = build(info.stageId)
				if failed then
					warn(`MichiShohekiService: {failed}`)
				end
			end
		end)
	end)
	StageService.finished:Connect(function()
		stageId = nil
		remove()
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			stageId = nil
			remove()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Config.MichiShoheki.Kankaku)
			local ok, err = pcall(fukkiMembers)
			if not ok then
				warn(`MichiShohekiService: 範囲の外の出撃メンバーを戻せなかった: {err}`)
			end
		end
	end)
end

return MichiShohekiService
