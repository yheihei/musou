--!strict
-- 戦闘中に倒れた出撃メンバーの再出撃と、パーティーで共有する兵力を持つ。
-- 倒れて Config.luau の Stage 節の秒数がたつと（PlayerService.setRespawner）、兵站線につながった味方軍の安全な拠点のうち、
-- 倒れた位置に一番近い拠点から再出撃させ、兵力を1使う。行き先の選び方と再出撃の手順は ReplicatedStorage.Shared.Saishutsugeki にある。
--
-- - 交戦中の拠点と、近くに敵（下忍の個体・窓口の敵・上忍と首領の個体、敵軍の部隊と上忍・首領のデータ）がいる拠点は選ばない
--   （#117 の仮採用）。交戦中は、敵軍の部隊が範囲の中にいるか（KyotenService.kogekiOf）、範囲の中の味方軍の部隊が交戦している
-- - 立たせる場所は足場を確かめる（#117 の PM判断 10/18。probeMen が光線で面を調べ、Saishutsugeki.ashibaOf が選ぶ）。
--   真上から最初に当たる屋根・柵の上をそのまま使わず、傾き・頭上の空き・周りへ出られる向きを見る。立てない拠点は外す
-- - 安全な拠点が無ければ、味方軍の本陣の退避地点の目印（HaichiService.getTaihiChiten）のうち安全で立てる地点、
--   それも無ければ本陣の退避側（本陣の大きさで決まる）から出し、Config.luau の Stage 節の SaishutsugekiHogo 秒の保護を付ける
--   （DamageService.protect。攻撃・奥義・秘計をサーバーが受け付けると外れる）。安全な拠点が無いことだけでは負けにしない
-- - 所有・つながり・安全・足場は、出現し直す直前に選び直す（PlayerService.spawnAtSpot の resolve）
-- - 再出撃を絞る拠点（段の欄 saishutsugeki。#666）があれば、ほかの拠点は見ずに、その拠点の退避地点（無ければ退避側）から同じ保護を
--   付けて出す。敵が近くても、拠点が敵の物でも変えない。HashiService が setShiteiProvider で渡す
-- - 負けの決まり（兵力0、本陣の陥落と首領の撃破による戦闘のフェーズの終わり）を先に見る。退避は味方軍の本陣があるときだけ
-- - 再出撃のたびに、出した拠点・決め方・外した拠点と退避地点と理由を出力の [Saishutsugeki] の行に書き、窓口の DumpHeiryoku でも返す
--
-- - 出撃（StageService.started）で兵力を Config.luau の PartySize 節の Heiryoku の人数ごとの回数にし
--   （ReplicatedStorage.Shared.PartySize。人数は出撃したときの人数で、途中で抜けても変えない）、
--   workspace の Attribute の Heiryoku でクライアントへ複製する。ロビーのフェーズに戻ったら消す
-- - 兵力が0の状態で出撃メンバーが倒れたら、再出撃させずに heiryokuZero で知らせる。
--   負けにするのは勝敗の判定（ShohaiService）で、知らせた再開の終わりに決まる
-- - 拠点の中では、出撃した順に東西へ並べ、倒れた位置の方を向かせる。高さは足場の面に合わせる
-- - 再出撃する拠点が無いとき（配置の構成の無いステージなど）と、どこにも立てないときは、出撃地点から出す
-- - 兵力は帳簿（Saishutsugeki.Chobo）で予約し、選んだ行き先に立たせられて、戦闘のフェーズのうちに出られたときだけ1使う
--   （Saishutsugeki.fukki）。立たせられなければ予約を取り消して倒れた記録を残し、倒れたまま呼び直しを待つ。
--   予約している間の兵力は、ほかの人の再出撃に使えない。同じ人の再出撃は1つずつ（busy）
-- - 予約していない兵力が無くても、ほかの人の予約が残っている間は兵力0の負けにせず、倒れたまま予約が解けるのを待たせる
--   （YoyakuMachi。#179 の PM判断 10/28）。予約が使われるか取り消されたら、同じ試合の戦闘のフェーズのうちだけ、
--   待っていた人をすぐ判定し直す（Saishutsugeki.machiKaijo。使われて0なら兵力0、取り消されたら残りで出る）。
--   フェーズが替わったら、待っていた人を出撃地点かロビーへ出す。出撃し直したら前の試合の待ちは捨てる
-- - 読み込みの間に出撃し直して別の試合になったら、前の試合の予約で行き先へ出さず、兵力も使わない（Saishutsugeki.fukki の same）
-- - 戦闘のフェーズの外で出現し直す出撃メンバーは、兵力を使わずに出撃地点から出す。
--   兵力0で倒れた人も、負けが決まって戦闘のフェーズが終わったら、すぐに出撃地点から出す
-- - ロビーのフェーズの人と、出撃したメンバーでない人（待機中の人）はロビーに出す。仲間による蘇生は無い
-- - 倒れた位置とフェーズは、倒れたとき（Humanoid.Died）に覚える。位置が分からなければ出撃地点の位置で選ぶ
--
-- ソロの初回死亡敗北（#109 の PM判断 2026-10-20。判断は ReplicatedStorage.Shared.Shohai の isSoloShibo・taoreOf）
--
-- - 1人で出撃した戦いでは、戦闘のフェーズ中に倒れたら（Humanoid.Died）、その場で soloShibo で知らせる。
--   負けにするのは勝敗の判定（ShohaiService）で、知らせた再開の終わりに決まる（同じ時の勝ちより負けを先にする）。
--   倒れた知らせの受け手より先に勝ちが判定されても負けを先にするよう、勝敗の判定は soloShiboDown で倒れた体も見る
-- - 効く戦いでは兵力を持たず（Heiryoku の Attribute も置かない）、戦闘中の再出撃もしない（Saishutsugeki.fukki の SoloShibo）。
--   決着した後は、戦闘の外で倒れた人と同じく、待ち時間の後に出撃地点から出す
-- - 効くかは出撃したときの人数と切り替え（Config.luau の Stage 節の SoloShiboHaiboku。窓口の SetSoloShibo で次の出撃から上書き）
--   で決め、途中で抜けても変えない。2人以上で出撃したパーティーは今までどおり兵力と再出撃
-- - 戦闘のフェーズの外で倒れたとき、待機中の人、出現し直して入れ替わった古い体（今のキャラクターでない体）は数えない
-- - 効いている出撃の間は workspace の Attribute の SoloShibo を true にし、クライアントの戦況の表示は兵力を出さない
--   （代わりの文も出さない。#182 の PM判断 10/21）。ロビーのフェーズに戻ったら消す
-- - 次の出撃に使う切り替えは、起動したときと窓口の SetSoloShibo で workspace の Attribute の SoloShiboHaiboku に書き、
--   出撃前の画面の出撃の帯が、1人で出撃するときに「1人の出撃は、倒れたら敗北」を出すかに使う
--
-- 出撃したときの足場の診断（#117 の PM判断 10/18 11:24。計算は ReplicatedStorage.Shared.AshibaShindan）
--
-- - 出撃したら、両軍の拠点と退避地点の目印ごとに、出撃した順の人を立たせる点の候補（ずらした位置と中心）の足場を
--   probeMen で調べ、どの順の人も立てない場所と、一部の順の人が立てない場所を開発用の警告（[Saishutsugeki] 足場の診断）に出す。
--   拠点 ID・調べた位置・理由を書き、窓口の DumpAshibaShindan で最後の結果を返す
-- - 地形の不備だけを見る（敵の近さは見ない）。サーバーはマップをすべて持つので、クライアントの読み込みは関わらない。
--   配置の構成にあって目印を読み込めていない拠点は検査未完了とし、戦闘のフェーズが始まったときに調べ直す
-- - 同じ警告は、サーバーが動いている間は重ねて出さない（出撃し直しても、同じ結果なら出さない）
-- - 警告は知らせるだけで、出撃の拒否や負けの条件にはしない

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AshibaShindan = require(ReplicatedStorage.Shared.AshibaShindan)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local PartySize = require(ReplicatedStorage.Shared.PartySize)
local Saishutsugeki = require(ReplicatedStorage.Shared.Saishutsugeki)
local Shohai = require(ReplicatedStorage.Shared.Shohai)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local DamageService = require(script.Parent.DamageService)
local EnemyService = require(script.Parent.EnemyService)
local HaichiService = require(script.Parent.HaichiService)
local HeitansenService = require(script.Parent.HeitansenService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local PartyService = require(script.Parent.PartyService)
local PlayerService = require(script.Parent.PlayerService)
local StageService = require(script.Parent.StageService)

local SaishutsugekiService = {}

-- Humanoid を待つ秒数の上限
local HUMANOID_TIMEOUT = 10
-- 足場を調べる面の数の上限と、周りへ出られるかを見る向きの数
local MEN_MAX = 6
local EXIT_DIRECTIONS = 8
-- 面の上の空きを見る箱を、面から浮かせる高さ（スタッド。面の部品の厚みに当てない）
local HEADROOM_GAP = 0.3

-- 兵力の帳簿。出撃していないときは nil。出撃するたびに作り直す（前のステージの途中の再出撃は前の帳簿を書き換える）
local chobo: Saishutsugeki.Chobo? = nil
-- 出撃したときの兵力（人数で増やした数）。出撃していないときと、ソロの初回死亡敗北が効いている出撃では nil
local initialHeiryoku: number? = nil
-- このステージで兵力0で倒れたことを知らせたか
local zeroNotified = false

-- ソロの初回死亡敗北の切り替えの上書き（窓口の SetSoloShibo）。nil なら Config.luau の Stage 節の SoloShiboHaiboku
local soloShiboOverride: boolean? = nil
-- 今の出撃にソロの初回死亡敗北が効いているか（出撃したときに決め、ロビーのフェーズで戻す）
local soloShiboActive = false
-- このステージでソロの死亡を知らせたか
local shiboNotified = false

-- 倒れたときの記録。位置は倒れたときの HumanoidRootPart の位置（分からなければ nil）、フェーズは倒れたときのフェーズ
type Fall = {
	position: Vector3?,
	phase: StagePhase.Phase,
}

-- 倒れて、まだ出現し直していない人の記録。立たせられたら消す（立たせられなければ、呼び直しで使う）
local falls: { [Player]: Fall } = {}

-- 兵力0か、ソロの初回死亡敗北で倒れ、負けが決まるのを待っている人（再出撃の呼び出しが戦闘のフェーズの間に来た人）。
-- 戦闘のフェーズが終わったら出現し直させる
local haibokuWaiting: { [Player]: boolean } = {}

-- 再出撃の手順の最中の人（同じ人の再出撃を重ねない）
local busy: { [Player]: boolean } = {}

-- 予約していない兵力が無く、ほかの人の予約が解けるのを待っている人と、待ったときの帳簿（Saishutsugeki.machiKaijo）
local yoyakuMachi: { [Player]: Saishutsugeki.Chobo } = {}

-- 出撃した回数。再出撃の手順の最中に出撃し直したか（別の試合か）を見るのに使う
local shiaiNumber = 0

-- 窓口の SetKariYoyaku で置いた、ほかの人の再出撃の読み込み中の代わりの予約の数（1人のテストプレイで予約の競合を作る確認用）
local kariYoyaku = 0

-- 出撃したプレイヤーの軍と、相手の軍
local PLAYER_GUN: Gun.Gun = "Mikatagun"
local TEKI_GUN: Gun.Gun = Gun.opponentOf(PLAYER_GUN)

-- 直近の再出撃の記録（窓口の DumpHeiryoku で返す）
type Kiroku = {
	kind: Saishutsugeki.Kind,
	kyoten: string?,
	taihi: string?,
	-- 立つ場所が無く、出撃地点から出したか
	shutsugeki: boolean,
	excluded: { Saishutsugeki.Jogai },
	taihiExcluded: { Saishutsugeki.Jogai },
	hogo: boolean,
	at: number,
}
local kirokus: { [Player]: Kiroku } = {}

-- 外した理由の、出力に書く名前
local JOGAI_LABELS: { [string]: string } = {
	Kosen = "交戦",
	Kotai = "敵の個体",
	Butai = "敵の部隊",
	NoGround = "足場（地面なし）",
	Slope = "足場（傾き）",
	Headroom = "足場（頭上）",
	NoExit = "足場（出口なし）",
}

local heiryokuZeroEvent = Instance.new("BindableEvent")
-- 兵力が0の状態で出撃メンバーが倒れたときに、倒れた Player で発火する。1回のステージで1回だけ。
-- 勝敗の判定（ShohaiService）が受けて負けにする
SaishutsugekiService.heiryokuZero = heiryokuZeroEvent.Event

local soloShiboEvent = Instance.new("BindableEvent")
-- ソロの初回死亡敗北が効いている戦いで、戦闘のフェーズ中に出撃メンバーが倒れたときに、倒れた Player で発火する。
-- 勝敗の判定（ShohaiService）が受けて負けにする
SaishutsugekiService.soloShibo = soloShiboEvent.Event

-- 兵力。出撃していないときと、ソロの初回死亡敗北が効いている出撃では nil
function SaishutsugekiService.getHeiryoku(): number?
	return if chobo then chobo.heiryoku else nil
end

-- ソロの初回死亡敗北の切り替え。窓口の SetSoloShibo の上書きがあればそれ、無ければ Config.luau の Stage 節の SoloShiboHaiboku。
-- 出撃したときに読む（今の出撃には効かない）
function SaishutsugekiService.isSoloShiboEnabled(): boolean
	if soloShiboOverride ~= nil then
		return soloShiboOverride
	end
	return Config.Stage.SoloShiboHaiboku
end

-- 今の出撃にソロの初回死亡敗北が効いているか
function SaishutsugekiService.isSoloShibo(): boolean
	return soloShiboActive
end

-- ソロの初回死亡敗北が効いているかをクライアントへ複製する（効いている間だけ true、ほかは消す）
local function publishSoloShibo()
	workspace:SetAttribute(Saishutsugeki.SOLO_SHIBO_ATTRIBUTE, if soloShiboActive then true else nil)
end

-- 次の出撃に使うソロの初回死亡敗北の切り替えをクライアントへ複製する（出撃前の画面の説明に使う）
local function publishSoloShiboSwitch()
	workspace:SetAttribute(Saishutsugeki.SOLO_SHIBO_HAIBOKU_ATTRIBUTE, SaishutsugekiService.isSoloShiboEnabled())
end

-- 出撃したメンバーで、待機中でないか
local function isActiveMember(player: Player): boolean
	return table.find(StageService.getMembers(), player) ~= nil and not PartyService.isWaiting(player)
end

-- 体の Humanoid が倒れているか（体力が 0 か、Dead の状態か）
local function isDead(humanoid: Humanoid): boolean
	return humanoid.Health <= 0 or humanoid:GetState() == Enum.HumanoidStateType.Dead
end

-- ソロの初回死亡敗北が効いている戦いで、戦闘のフェーズで倒れて体が横たわっている出撃メンバー。いなければ nil。
-- 倒れた知らせ（Humanoid.Died）の受け手がまだ動いていなくても返す（勝敗の判定 ShohaiService が、同じ時に起きた勝ちより
-- 負けを先にするのに使う）。倒れた記録のフェーズが戦闘でなければ（開始のイベントシーンで倒れたなど）返さない
function SaishutsugekiService.soloShiboDown(): Player?
	if not soloShiboActive then
		return nil
	end
	local phase = StageService.getPhase()
	for _, player in StageService.getMembers() do
		local character = player.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if not humanoid or not isDead(humanoid) then
			continue
		end
		local fall = falls[player]
		local reason = Shohai.taoreOf({
			soloShibo = true,
			-- 記録が無ければ、受け手がまだ動いていない今の倒れ
			phase = if fall then fall.phase else phase,
			member = not PartyService.isWaiting(player),
			current = true,
		})
		if reason then
			return player
		end
	end
	return nil
end

-- 出力に書く兵力。兵力を持たない出撃（ソロの初回死亡敗北）と出撃していないときは「なし」
local function heiryokuLabel(): string
	local heiryoku = SaishutsugekiService.getHeiryoku()
	return if heiryoku then tostring(heiryoku) else "なし"
end

-- 兵力をクライアントへ複製する
local function publishHeiryoku()
	workspace:SetAttribute(Saishutsugeki.HEIRYOKU_ATTRIBUTE, if chobo then chobo.heiryoku else nil)
end

-- 兵力を書き換えてクライアントへ複製する。nil で消す（予約は残す）
function SaishutsugekiService.setHeiryoku(value: number?)
	if value == nil then
		chobo = nil
	elseif chobo then
		chobo.heiryoku = math.max(math.floor(value), 0)
	else
		chobo = Saishutsugeki.newChobo(value)
	end
	publishHeiryoku()
end

-- 拠点で交戦しているか。敵軍の部隊が範囲の中にいるか、範囲の中の拠点の軍の部隊が交戦している
local function isKosen(id: string): boolean
	if KyotenService.kogekiOf(id) > 0 then
		return true
	end
	for _, butaiId in KyotenService.shubiOf(id) do
		if ButaiService.aiteOf(butaiId) then
			return true
		end
	end
	return false
end

-- 再出撃する拠点の候補（今の所属・つながり・交戦・範囲・目印の下の面の高さ）
local function candidatesNow(): { Saishutsugeki.KyotenInput }
	local candidates: { Saishutsugeki.KyotenInput } = {}
	for _, kyoten in KyotenService.list() do
		local center = KyotenService.centerOf(kyoten.id)
		if center then
			local range = KyotenService.rangeOf(kyoten.id)
			table.insert(candidates, {
				id = kyoten.id,
				gun = kyoten.gun,
				connected = HeitansenService.isConnected(kyoten.gun, kyoten.id),
				x = center.x,
				z = center.z,
				honjin = kyoten.honjin,
				kosen = kyoten.gun == PLAYER_GUN and isKosen(kyoten.id),
				sizeX = if range then range.sizeX else nil,
				sizeZ = if range then range.sizeZ else nil,
				yaw = if range then range.yaw else nil,
				y = KyotenService.bottomOf(kyoten.id),
			})
		end
	end
	return candidates
end

-- 今の敵の位置。姿を現している体（下忍の個体・窓口の敵・上忍と首領の個体）と、データの部隊・上忍・首領。
-- 潜んでいる伏兵部隊も数える（近くに出すと奇襲で襲ってくる）
local function kikenNow(): { Saishutsugeki.Kiken }
	local list: { Saishutsugeki.Kiken } = {}
	for _, target in EnemyService.getTargets(TEKI_GUN) do
		table.insert(list, { x = target.position.X, z = target.position.Z, kind = "Kotai" })
	end
	for _, target in JoninKotaiService.getTargets(TEKI_GUN) do
		table.insert(list, { x = target.position.X, z = target.position.Z, kind = "Kotai" })
	end
	for _, butai in ButaiService.list() do
		if butai.gun == TEKI_GUN and butai.heisu > 0 then
			table.insert(list, { x = butai.position.x, z = butai.position.z, kind = "Butai" })
		end
	end
	for _, jonin in JoninService.list() do
		if jonin.gun == TEKI_GUN and jonin.health > 0 then
			table.insert(list, { x = jonin.position.x, z = jonin.position.z, kind = "Butai" })
		end
	end
	return list
end

-- 相手の軍の本陣の中心。無ければ nil
local function tekiHonjinOf(): { x: number, z: number }?
	for _, kyoten in KyotenService.list() do
		if kyoten.honjin and kyoten.gun == TEKI_GUN then
			return KyotenService.centerOf(kyoten.id)
		end
	end
	return nil
end

-- 出撃しているステージの退避地点
local function taihiChitenNow(): { Saishutsugeki.TaihiChitenInput }
	local list: { Saishutsugeki.TaihiChitenInput } = {}
	for _, taihi in HaichiService.getTaihiChiten() do
		table.insert(list, {
			id = taihi.id,
			kyoten = taihi.kyoten,
			x = taihi.position.X,
			z = taihi.position.Z,
			y = taihi.position.Y,
			facingX = taihi.facing.X,
			facingZ = taihi.facing.Z,
		})
	end
	return list
end

-- 高さ y の面から、周りへ歩いて出られる向きの数。向きごとに、段差より上に壁が無く、
-- その先 SaishutsugekiAshibaExitDistance に段差の内の地面があれば出られる
local function exitsAt(x: number, y: number, z: number, excluded: { Instance }): number
	local stage = Config.Stage
	local distance = stage.SaishutsugekiAshibaExitDistance
	local step = stage.SaishutsugekiAshibaStep
	local count = 0
	for index = 0, EXIT_DIRECTIONS - 1 do
		local angle = index * 2 * math.pi / EXIT_DIRECTIONS
		local dx, dz = math.cos(angle) * distance, math.sin(angle) * distance
		local wall = Ground.raycast(Vector3.new(x, y + step + 0.5, z), Vector3.new(dx, 0, dz), excluded, true)
		if wall then
			continue
		end
		local landing = Ground.raycast(
			Vector3.new(x + dx, y + step + 0.5, z + dz),
			Vector3.new(0, -(2 * step + 0.5), 0),
			excluded,
			true
		)
		if landing and math.abs(landing.Position.Y - y) <= step then
			count += 1
		end
	end
	return count
end

-- (x, z) の足場の面（真上から下へ順に）。面ごとに、傾き・面の上の体の大きさの空き・周りへ出られる向きを調べる
local function probeMen(x: number, z: number): { Saishutsugeki.Men }
	local stage = Config.Stage
	local excluded = Ground.excludedOf()
	local size =
		Vector3.new(stage.SaishutsugekiAshibaWidth, stage.SaishutsugekiAshibaHeight, stage.SaishutsugekiAshibaWidth)
	local list: { Saishutsugeki.Men } = {}
	for _, hit in Ground.surfacesAt(x, z, MEN_MAX) do
		local y = hit.Position.Y
		table.insert(list, {
			y = y,
			normalY = hit.Normal.Y,
			headroom = Ground.isClear(CFrame.new(x, y + HEADROOM_GAP + size.Y / 2, z), size, { hit.Instance }),
			exits = exitsAt(x, y, z, excluded),
		})
	end
	return list
end

-- (x, z) の足場の面（真上から下へ順に。再出撃の足場と同じ調べ方）。#134 の本陣の守備と首領を離す比較で、
-- 置く位置に立てるかを確かめる（HonjinBunriService）
function SaishutsugekiService.probeMen(x: number, z: number): { Saishutsugeki.Men }
	return probeMen(x, z)
end

-- 出撃したときの足場の診断の最後の結果。出撃していなければ nil
type Shindan = {
	stageId: string,
	kekka: { AshibaShindan.Kekka },
	-- 新しく出した警告の数と、出した警告と同じで省いた数
	fresh: number,
	skipped: number,
	at: number,
}
local shindan: Shindan? = nil
-- 出した足場の診断の警告の鍵（AshibaShindan.keyOf）。サーバーが動いている間は同じ警告を重ねて出さない
local shindanWarned: { [string]: boolean } = {}

-- 出撃しているステージの拠点と退避地点の足場を調べ、新しい警告を出す。
-- 拠点は決着したときに片づくので、調べるのは出撃してから決着するまで（開始のイベントシーンと戦闘のフェーズ）。ほかは nil
local function runShindan(): Shindan?
	local stageId = StageService.getStage()
	local phase = StageService.getPhase()
	if not stageId or (phase ~= "StartScene" and phase ~= "Battle") then
		return nil
	end
	local kekka: { AshibaShindan.Kekka } = {}
	-- 構成にあって目印を読み込めていない拠点は、調べずに検査未完了にする
	local loaded: { [string]: boolean } = {}
	for _, kyoten in candidatesNow() do
		loaded[kyoten.id] = true
		table.insert(kekka, AshibaShindan.kyoten(kyoten, probeMen))
	end
	local haichi = Haichi.get(stageId)
	for _, kyoten in if haichi then haichi.kyoten else {} do
		if not loaded[kyoten.id] then
			table.insert(
				kekka,
				AshibaShindan.mikanryo("Kyoten", kyoten.id, "拠点の目印を読み込めていない")
			)
		end
	end
	for _, chiten in taihiChitenNow() do
		table.insert(kekka, AshibaShindan.taihi(chiten, probeMen))
	end
	local fresh, skipped = 0, 0
	for _, item in kekka do
		local key = AshibaShindan.keyOf(stageId, item)
		local text = AshibaShindan.textOf(stageId, item)
		if not key or not text then
			continue
		end
		if shindanWarned[key] then
			skipped += 1
		else
			shindanWarned[key] = true
			fresh += 1
			warn(text)
		end
	end
	print(AshibaShindan.summaryOf(stageId, kekka, fresh, skipped))
	local result: Shindan = { stageId = stageId, kekka = kekka, fresh = fresh, skipped = skipped, at = os.clock() }
	shindan = result
	return result
end

-- 検査未完了の場所が残っているか
local function hasMikanryo(): boolean
	for _, item in if shindan then shindan.kekka else {} do
		if item.status == "Mikanryo" then
			return true
		end
	end
	return false
end

-- 今の再出撃を絞る拠点を返す関数（#666。無ければ絞らない）
local shiteiProvider: (() -> string?)? = nil

function SaishutsugekiService.setShiteiProvider(provider: () -> string?)
	shiteiProvider = provider
end

-- 今の戦場での再出撃の行き先。index は出撃した順、position は倒れた位置、shitei は絞る拠点（省くと shiteiProvider の物）
local function ikisakiNow(index: number, position: Vector3, shitei: string?): Saishutsugeki.Ikisaki
	return Saishutsugeki.ikisaki({
		kyoten = candidatesNow(),
		gun = PLAYER_GUN,
		x = position.X,
		z = position.Z,
		kiken = kikenNow(),
		index = index,
		teki = tekiHonjinOf(),
		taihiChiten = taihiChitenNow(),
		probe = probeMen,
		shitei = shitei or (if shiteiProvider then shiteiProvider() else nil),
	})
end

-- 行き先の立つ場所。立つ場所が無ければ出撃地点（足場は真上から探す）、それも無ければ nil
local function spotOf(ikisaki: Saishutsugeki.Ikisaki?, shutsugekiChiten: CFrame?): PlayerService.Spot?
	local spot = if ikisaki then ikisaki.spot else nil
	if spot then
		local at = Vector3.new(spot.x, spot.y, spot.z)
		return { cframe = CFrame.lookAt(at, at + Vector3.new(spot.facingX, 0, spot.facingZ)), onGround = true }
	end
	if shutsugekiChiten then
		return { cframe = shutsugekiChiten, onGround = false }
	end
	return nil
end

-- 拠点 kyotenId の退避地点（無ければ退避側）で、出撃した順 index の人が立つ場所（橋が落ちた時に、岸の人を移す先。#666）。
-- 選び方は、再出撃をその拠点に絞った時と同じ。立てる所が無ければ nil
function SaishutsugekiService.tatsuIchiOf(kyotenId: string, index: number): CFrame?
	local center = KyotenService.positionOf(kyotenId)
	if not center then
		return nil
	end
	local spot = spotOf(ikisakiNow(index, center, kyotenId), nil)
	return if spot then spot.cframe else nil
end

-- 外した拠点と理由を、出力に書く形にする
local function describeJogai(list: { Saishutsugeki.Jogai }): string
	if #list == 0 then
		return "なし"
	end
	local parts = {}
	for _, item in list do
		table.insert(parts, `{item.id}={JOGAI_LABELS[item.reason] or item.reason}`)
	end
	return table.concat(parts, "、")
end

-- 再出撃を記録し、出力に書く
local function report(player: Player, ikisaki: Saishutsugeki.Ikisaki, hogo: boolean)
	local shutsugeki = ikisaki.spot == nil
	kirokus[player] = {
		kind = ikisaki.kind,
		kyoten = ikisaki.kyoten,
		taihi = ikisaki.taihi,
		shutsugeki = shutsugeki,
		excluded = ikisaki.excluded,
		taihiExcluded = ikisaki.taihiExcluded,
		hogo = hogo,
		at = os.clock(),
	}
	local rest = `兵力 {heiryokuLabel()}。外した拠点 {describeJogai(ikisaki.excluded)}`
	if ikisaki.kind == "Taihi" then
		rest ..= `。外した退避地点 {describeJogai(ikisaki.taihiExcluded)}`
	end
	local seconds = if hogo then `保護 {Config.Stage.SaishutsugekiHogo} 秒` else "保護なし"
	if ikisaki.kind == "Kyoten" then
		print(`[Saishutsugeki] {player.Name} は {ikisaki.kyoten} から再出撃した（{rest}）`)
	elseif ikisaki.kind == "Taihi" and ikisaki.taihi then
		print(
			`[Saishutsugeki] {player.Name} は {ikisaki.kyoten} の退避地点 {ikisaki.taihi} から再出撃した（{seconds}、{rest}）`
		)
	elseif ikisaki.kind == "Taihi" and not shutsugeki then
		print(
			`[Saishutsugeki] {player.Name} は {ikisaki.kyoten} の退避側から再出撃した（{seconds}、{rest}）`
		)
	elseif ikisaki.kind == "Taihi" then
		warn(
			`[Saishutsugeki] {player.Name} は、{ikisaki.kyoten} の退避地点にも退避側にも立てないので、出撃地点から出した（{seconds}、{rest}）`
		)
	elseif ikisaki.kind == "Kiken" then
		warn(
			`[Saishutsugeki] {player.Name} は、安全な拠点も退避できる味方軍の本陣も無いので、危険な {ikisaki.kyoten or "（立てる拠点なし）"} から再出撃した（{rest}）`
		)
	else
		warn(
			`[Saishutsugeki] {player.Name} は、再出撃する拠点が無いので出撃地点から出した（{rest}）`
		)
	end
end

-- 兵力0で倒れたら知らせる（1回のステージで1回だけ）。負けにするのは勝敗の判定（ShohaiService）
local function onHeiryokuZero(player: Player)
	if zeroNotified then
		return
	end
	zeroNotified = true
	heiryokuZeroEvent:Fire(player)
end

-- ソロの初回死亡敗北で倒れたことを知らせる。負けにするのは勝敗の判定（ShohaiService）で、戦闘のフェーズの外では受けない。
-- 再出撃の呼び出しから重ねて知らせても、決着した後は判定が受け付けないので、負けは1回だけ決まる
local function onSoloShibo(player: Player, how: string)
	shiboNotified = true
	print(`[Saishutsugeki] {player.Name} が{how}（ソロの初回死亡敗北。再出撃しない）`)
	soloShiboEvent:Fire(player)
end

-- 倒れているか（体が無いか、体力が 0 か、Dead の状態）
local function isDown(player: Player): boolean
	local character = player.Character
	local humanoid = if character and character.Parent then character:FindFirstChildOfClass("Humanoid") else nil
	return humanoid == nil or isDead(humanoid)
end

local respawn: (player: Player) -> ()

-- 予約が解けたら、同じ試合の戦闘のフェーズのうちに、予約を待っていた人をすぐ判定し直す
local function saihantei()
	for _, player in Saishutsugeki.machiKaijo(yoyakuMachi, chobo, StageService.getPhase()) do
		if player.Parent and isDown(player) then
			task.spawn(respawn, player)
		end
	end
end

-- 倒れた人を出現し直させる（PlayerService.setRespawner で登録する）
function respawn(player: Player)
	-- 決着の演出の間は倒れたまま待つ（「戦死」の表示の裏で立ち上がらない。#126）。演出を抜けた後の見回りで判定し直す
	if busy[player] or StageService.getPhase() == "Ketchaku" then
		return
	end
	-- 予約を待っていた人も、この呼び出しで判定し直す
	yoyakuMachi[player] = nil
	local index = table.find(StageService.getMembers(), player)
	local shutsugekiChiten = StageService.shutsugekiCFrameOf(player)
	local fall = falls[player]
	local position = (if fall then fall.position else nil)
		or (if shutsugekiChiten then shutsugekiChiten.Position else nil)
		or Vector3.zero
	local current = chobo
	local shiai = shiaiNumber
	busy[player] = true
	local ok, kekka = pcall(
		Saishutsugeki.fukki,
		{
			phase = StageService.getPhase,
			member = index ~= nil and not PartyService.isWaiting(player),
			-- 出撃していない（帳簿の無い）ときは、兵力を使う再出撃にしない。
			-- ソロの初回死亡敗北が効いている出撃は帳簿を持たないので、記録だけ渡す（戦闘中は出現し直させない）
			fall = if fall and (current or soloShiboActive) then { phase = fall.phase } else nil,
			soloShibo = soloShiboActive,
			chobo = current or Saishutsugeki.newChobo(0),
			same = function(): boolean
				return shiaiNumber == shiai
			end,
			choose = function(): Saishutsugeki.Ikisaki
				return ikisakiNow(index or 1, position)
			end,
			spawn = function(ikisaki: Saishutsugeki.Ikisaki?, resolve: (() -> Saishutsugeki.Ikisaki?)?): boolean
				local spot = spotOf(ikisaki, shutsugekiChiten)
				if not spot then
					PlayerService.spawnInLobby(player)
					return false
				end
				local again: PlayerService.Resolve? = nil
				if resolve then
					again = function(): PlayerService.Spot?
						return spotOf(resolve(), shutsugekiChiten)
					end
				end
				return PlayerService.spawnAtSpot(player, spot, again)
			end,
			lobby = function()
				PlayerService.spawnInLobby(player)
			end,
		} :: Saishutsugeki.FukkiDeps
	)
	busy[player] = nil
	if not ok then
		warn(`[Saishutsugeki] {player.Name} の再出撃でエラー: {kekka}`)
		-- 予約していれば取り消した（Saishutsugeki.fukki）ので、待っていた人を判定し直す
		saihantei()
		return
	end
	local result = kekka :: Saishutsugeki.FukkiKekka
	if result.reserved then
		if result.consumed then
			publishHeiryoku()
		end
		saihantei()
	end
	if result.kind == "YoyakuMachi" then
		-- 予約が使われて兵力0になるか、取り消されて残りを使えるかが決まるまで、兵力0の負けにしない
		if current and StageService.getPhase() == "Battle" and shiaiNumber == shiai then
			yoyakuMachi[player] = current
		end
		local yoyaku = if current then current.yoyaku else 0
		print(
			`[Saishutsugeki] {player.Name} は、ほかの人の再出撃の予約が解けるのを待つ（兵力 {heiryokuLabel()}、予約 {yoyaku}）`
		)
		return
	end
	if result.kind == "Zero" then
		-- 負けは勝敗の判定がこの再開の終わりに決める。決まって戦闘のフェーズが終わったら、
		-- イベントシーンとリザルトに出られるよう、出撃地点から出す（onPhaseChanged）
		haibokuWaiting[player] = true
		onHeiryokuZero(player)
		return
	end
	if result.kind == "SoloShibo" then
		-- 倒れたときに知らせて負けが決まっているはずなので、ここに来るのは知らせが届かなかったとき。
		-- 戦闘中は出現し直させずに知らせ直し、決着して戦闘のフェーズが終わったら出撃地点から出す（onPhaseChanged）
		haibokuWaiting[player] = true
		onSoloShibo(player, "倒れたまま再出撃の時間になった")
		return
	end
	if not result.keepFall and falls[player] == fall then
		falls[player] = nil
	end
	if result.kind ~= "Saishutsugeki" then
		return
	end
	if not result.placed then
		warn(
			`[Saishutsugeki] {player.Name} を立たせられなかったので、兵力を使わずに呼び直しを待つ（兵力 {heiryokuLabel()}）`
		)
		return
	end
	local ikisaki = result.ikisaki
	if not result.battle or not ikisaki then
		return
	end
	local hogo = false
	if ikisaki.kind == "Taihi" then
		hogo = DamageService.protect(player, Config.Stage.SaishutsugekiHogo)
	end
	report(player, ikisaki, hogo)
end

-- 戦闘のフェーズが終わったら、兵力0で倒れて負けが決まるのを待っていた人を出現し直させる
-- （イベントシーンとリザルトなら出撃地点、ロビーならロビー）。ロビーのフェーズに戻ったら兵力を消す
local function onPhaseChanged(next: StagePhase.Phase)
	-- 決着の演出の間は倒れたまま待つ。次のフェーズで出現し直させる（#126）
	if next == "Ketchaku" then
		return
	end
	if next ~= "Battle" then
		for player in table.clone(haibokuWaiting) do
			haibokuWaiting[player] = nil
			task.spawn(respawn, player)
		end
		-- 予約が解けるのを待っていた人も、戦闘の外の人として出す（出撃地点かロビー）
		for player in table.clone(yoyakuMachi) do
			yoyakuMachi[player] = nil
			if player.Parent and isDown(player) then
				task.spawn(respawn, player)
			end
		end
	elseif hasMikanryo() then
		-- 出撃したときに目印を読み込めていなかった拠点を、戦闘が始まったときに調べ直す
		runShindan()
	end
	if next == "Lobby" then
		initialHeiryoku = nil
		SaishutsugekiService.setHeiryoku(nil)
		soloShiboActive = false
		publishSoloShibo()
		shindan = nil
	end
end

-- 倒れたときの位置とフェーズを覚える
local function watchCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", HUMANOID_TIMEOUT) :: Humanoid?
	if not humanoid then
		return
	end
	humanoid.Died:Once(function()
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local phase = StageService.getPhase()
		falls[player] = { position = if root then root.Position else nil, phase = phase }
		-- ソロの初回死亡敗北。戦闘の外で倒れたとき・待機中の人・出現し直して入れ替わった古い体は数えない
		local reason = Shohai.taoreOf({
			soloShibo = soloShiboActive,
			phase = phase,
			member = isActiveMember(player),
			current = player.Character == character and character.Parent ~= nil,
		})
		if reason then
			onSoloShibo(player, "戦闘のフェーズで倒れた")
		end
	end)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		watchCharacter(player, character)
	end)
	if player.Character then
		task.spawn(watchCharacter, player, player.Character)
	end
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

-- 足場の確認用の部品を置くフォルダの名前と、柱と屋根の大きさ・高さ（スタッド）
local ASHIBA_SHIKEN = "AshibaShiken"
local HASHIRA_SIZE = Vector3.new(1.5, 8, 1.5)
local YANE_SIZE = Vector3.new(30, 1, 30)
local YANE_HEIGHT = 12
local YANE_TILT = 25

-- 足場の確認用に部品を置く点（target の退避地点か拠点の、出撃した順 order でずらした位置と中心）。見つからなければ nil
local function ashibaShikenPoints(target: string, order: number): { Vector3 }?
	local offset = Saishutsugeki.offsetOf(order)
	local points: { Vector3 } = {}
	for _, taihi in HaichiService.getTaihiChiten() do
		if target == "All" or taihi.id == target then
			local right = Vector3.new(-taihi.facing.Z, 0, taihi.facing.X)
			table.insert(points, taihi.position + right * offset)
			table.insert(points, taihi.position)
		end
	end
	local center = KyotenService.centerOf(target)
	if center then
		local y = KyotenService.bottomOf(target) or 0
		table.insert(points, Vector3.new(center.x + offset, y, center.z))
		table.insert(points, Vector3.new(center.x, y, center.z))
	end
	return if #points > 0 then points else nil
end

-- 足場の確認用の部品を1つ置く
local function ashibaShikenPart(name: string, size: Vector3, cframe: CFrame, parent: Instance)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = true
	part.Size = size
	part.CFrame = cframe
	part.Color = Color3.fromRGB(150, 90, 60)
	part.Material = Enum.Material.Wood
	part.Parent = parent
end

-- 今の出撃の決まりの文（窓口の SetSoloShibo の返す文に添える）。切り替えは今の出撃を変えないので「のまま」と書く
-- （前の「今の出撃: 効いている」は、切り替えが効いたと読めた。#179 の PM判断 2026-11-01）
local function soloShiboStatusText(): string
	if not StageService.getStage() then
		return "今は出撃していない"
	end
	return if soloShiboActive
		then "今の出撃は倒れたら敗北のまま"
		else "今の出撃は兵力と再出撃のまま"
end

-- 予約が解けるのを待っている人の名前（名前の順）
local function machiNames(): { string }
	local names = {}
	for player in yoyakuMachi do
		table.insert(names, player.Name)
	end
	table.sort(names)
	return names
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetSoloShibo",
		"<true|false|default>",
		"ソロの初回死亡敗北（1人で出撃した戦いで、戦闘のフェーズ中に倒れたらその場で敗北。兵力と戦闘中の再出撃なし）を、"
			.. "次の出撃から入れる（true）か切る（false。1人でも今までの兵力と再出撃に戻す）。"
			.. "default で Config.luau の Stage 節の SoloShiboHaiboku に戻す。今の出撃は変えない（確認用）",
		function(value)
			if value == true or value == "true" then
				soloShiboOverride = true
			elseif value == false or value == "false" then
				soloShiboOverride = false
			elseif value == "default" then
				soloShiboOverride = nil
			else
				error(`true・false・default のどれかで指定する（{tostring(value)}）`, 0)
			end
			publishSoloShiboSwitch()
			local enabled = SaishutsugekiService.isSoloShiboEnabled()
			local action = if soloShiboOverride == nil
				then ` Config.luau の SoloShiboHaiboku（{tostring(Config.Stage.SoloShiboHaiboku)}）に戻した`
				elseif enabled then "入れた"
				else "切った"
			local nextRule = if enabled
				then "次の出撃から、1人で出撃したら倒れたときに敗北"
				else "次の出撃から、1人でも兵力と再出撃"
			return `ソロの初回死亡敗北を{action}（{nextRule}。{soloShiboStatusText()}）`
		end
	)
	DebugCommand.register(
		"SetHeiryoku",
		"<兵力>",
		"出撃中の兵力を書き換える（確認用）",
		function(value)
			if soloShiboActive then
				return "ソロの初回死亡敗北が効いている出撃なので、兵力は無い（書き換えなかった。"
					.. "SetSoloShibo false の後に出撃し直すと兵力を使う）"
			end
			if chobo == nil then
				return `出撃していないので書き換えなかった（フェーズ {StageService.getPhase()}）`
			end
			SaishutsugekiService.setHeiryoku(DebugCommand.toNumber(value, "兵力"))
			return `兵力を {SaishutsugekiService.getHeiryoku()} にした`
		end
	)
	DebugCommand.register(
		"SetKariYoyaku",
		"<on|use|cancel>",
		"ほかの人の再出撃が周りを読み込んでいる間の代わりに、兵力の予約を1つ置く（on）。置いた予約を使う（use。兵力が1減る）か"
			.. "取り消す（cancel）と、予約が解けるのを待っていた人をすぐ判定し直す。1人のテストプレイで予約の競合を作る確認用。"
			.. "出撃し直すと消える",
		function(action)
			if chobo == nil then
				return `兵力の無い出撃か出撃していないので、予約を置かなかった（フェーズ {StageService.getPhase()}）`
			end
			local current = chobo :: Saishutsugeki.Chobo
			if action == "on" then
				if not Saishutsugeki.yoyaku(current) then
					return `予約していない兵力が無いので、予約を置かなかった（兵力 {current.heiryoku}、予約 {current.yoyaku}）`
				end
				kariYoyaku += 1
				return `代わりの予約を1つ置いた（兵力 {current.heiryoku}、予約 {current.yoyaku}）`
			elseif action == "use" or action == "cancel" then
				if kariYoyaku <= 0 then
					return "置いた代わりの予約が無い（SetKariYoyaku on で置く）"
				end
				kariYoyaku -= 1
				if action == "use" then
					Saishutsugeki.kakutei(current)
					publishHeiryoku()
				else
					Saishutsugeki.torikeshi(current)
				end
				-- 判定し直すと待っていた人がすぐ予約しうるので、返す数は判定し直す前に読む
				local done = if action == "use" then "使った" else "取り消した"
				local machi = machiNames()
				local who = if #machi > 0 then table.concat(machi, "・") else "なし"
				local text =
					`代わりの予約を{done}（兵力 {current.heiryoku}、予約 {current.yoyaku}。待っていた人 {who}）`
				saihantei()
				return text
			end
			error(`on・use・cancel のどれかで指定する（{tostring(action)}）`, 0)
		end
	)
	DebugCommand.register(
		"PlaceAshibaShiken",
		"<退避地点 ID か拠点 ID か All> <Hashira|Yane|Nashi> [出撃した順]",
		"足場の確認用に、退避地点（All はすべて）か拠点の立つ場所（出撃した順でずらした位置と中心。順の既定は 1）へ、"
			.. "柱（上は周りへ下りられず、下は頭上が塞がる）か、高さ 12 の斜めの屋根を置く。Nashi で片づける"
			.. "（workspace.AshibaShiken。テストプレイ中だけで保存しない）",
		function(target, kind, order)
			local folder = workspace:FindFirstChild(ASHIBA_SHIKEN)
			if kind == "Nashi" then
				if folder then
					folder:Destroy()
				end
				return "足場の確認用の部品を片づけた"
			end
			if kind ~= "Hashira" and kind ~= "Yane" then
				error("置くものは Hashira・Yane・Nashi のどれか", 0)
			end
			local points = ashibaShikenPoints(
				tostring(target),
				if order ~= nil then DebugCommand.toNumber(order, "出撃した順") else 1
			)
			if not points then
				return `{tostring(target)} は出撃しているステージの退避地点にも拠点にも無い`
			end
			if not folder then
				local created = Instance.new("Folder")
				created.Name = ASHIBA_SHIKEN
				created.Parent = workspace
				folder = created
			end
			local parent = folder :: Instance
			local placed = 0
			for index, point in points do
				local y = Ground.heightAt(point.X, point.Z) or point.Y
				if kind == "Hashira" then
					ashibaShikenPart(
						"Hashira",
						HASHIRA_SIZE,
						CFrame.new(point.X, y + HASHIRA_SIZE.Y / 2, point.Z),
						parent
					)
					placed += 1
				elseif index % 2 == 0 then
					-- 屋根は中心に1枚（ずらした位置も覆う）。南北に傾ける
					ashibaShikenPart(
						"Yane",
						YANE_SIZE,
						CFrame.new(point.X, y + YANE_HEIGHT, point.Z) * CFrame.Angles(math.rad(YANE_TILT), 0, 0),
						parent
					)
					placed += 1
				end
			end
			return `足場の確認用に {kind} を {placed} 個置いた（{tostring(target)}）`
		end
	)
	DebugCommand.register(
		"DumpAshibaShindan",
		"[true]",
		"出撃したときの足場の診断の最後の結果を JSON で返す。true を渡すと今の地形で調べ直す（新しい警告だけ出す。決着の前だけ）。"
			.. "kekka は拠点（Kyoten）と退避地点（TaihiChiten）ごとの status（Ok・Ichibu は一部の順の人が立てない・"
			.. "Nashi はどの順の人も立てない・Mikanryo は目印を読み込めず検査未完了）、tatenai（立てない順）、"
			.. "ten（調べた点。order 0 は中心か目印の位置、y は立てる面の高さ、reason は足場の理由）。敵の近さは見ない",
		function(again)
			local result = shindan
			if again == true or again == "true" then
				result = runShindan()
				if not result then
					return `調べ直さなかった（調べるのは出撃してから決着するまで。フェーズ {StageService.getPhase()}）。`
						.. "前の結果は true を付けずに返す"
				end
			end
			if not result then
				return `足場の診断の結果が無い（出撃していない。フェーズ {StageService.getPhase()}）`
			end
			local list = {}
			for _, item in result.kekka do
				local ten = {}
				for _, point in item.ten do
					table.insert(ten, {
						order = point.order,
						x = round(point.x),
						z = round(point.z),
						y = if point.y then round(point.y) else nil,
						reason = point.reason,
					})
				end
				table.insert(list, {
					kind = item.kind,
					id = item.id,
					status = item.status,
					tatenai = item.tatenai,
					ten = ten,
					mikanryo = item.mikanryo,
				})
			end
			return HttpService:JSONEncode({
				stageId = result.stageId,
				kekka = list,
				fresh = result.fresh,
				skipped = result.skipped,
				ago = math.round((os.clock() - result.at) * 10) / 10,
			})
		end
	)
	DebugCommand.register(
		"DumpHeiryoku",
		"[プレイヤー名]",
		"兵力を JSON で返す（yoyaku は再出撃を始めてまだ立たせていない人の予約、machi はほかの人の予約が解けるのを"
			.. "待っている人）。"
			.. "ソロの初回死亡敗北が今の出撃に効いているか（soloShibo。効いていれば heiryoku・initial は無い）、次の出撃に使う切り替え"
			.. "（soloShiboSwitch。窓口の上書きは soloShiboOverride）、このステージでソロの死亡を知らせたか（shibo）も添える。"
			.. "プレイヤーを渡すと、今の位置で倒れたときの"
			.. "再出撃の行き先（kyoten・kind。kind は Kyoten・Taihi・Kiken・None。taihi は使う退避地点、spot は立つ場所で、"
			.. "無ければ出撃地点。ソロの初回死亡敗北が効いている出撃では再出撃しないので返さない）と、"
			.. "外す拠点と退避地点と理由（excluded・taihiExcluded。Kosen は交戦、Kotai は近くの敵の体、"
			.. "Butai は近くの敵の部隊、NoGround・Slope・Headroom・NoExit は足場）、"
			.. "再出撃の保護の残りの秒数（hogo）、直近の再出撃（last。ago は再出撃してからの秒数）も添える",
		function(name)
			local result: { [string]: any } = {
				heiryoku = SaishutsugekiService.getHeiryoku(),
				yoyaku = if chobo then chobo.yoyaku else nil,
				machi = machiNames(),
				initial = initialHeiryoku,
				zero = zeroNotified,
				soloShibo = soloShiboActive,
				soloShiboSwitch = SaishutsugekiService.isSoloShiboEnabled(),
				soloShiboOverride = soloShiboOverride,
				shibo = shiboNotified,
			}
			if name ~= nil then
				local player = DebugCommand.findPlayer(name)
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local index = table.find(StageService.getMembers(), player)
				if root and index and not soloShiboActive then
					local ikisaki = ikisakiNow(index, root.Position)
					local spot = ikisaki.spot
					result.kyoten = ikisaki.kyoten
					result.kind = ikisaki.kind
					result.taihi = ikisaki.taihi
					result.spot = if spot then { round(spot.x), round(spot.y), round(spot.z) } else nil
					result.excluded = ikisaki.excluded
					result.taihiExcluded = ikisaki.taihiExcluded
				end
				result.hogo = math.round(DamageService.hogoLeft(player) * 100) / 100
				result.busy = busy[player] == true
				local kiroku = kirokus[player]
				if kiroku then
					result.last = {
						kind = kiroku.kind,
						kyoten = kiroku.kyoten,
						taihi = kiroku.taihi,
						shutsugeki = kiroku.shutsugeki,
						excluded = kiroku.excluded,
						taihiExcluded = kiroku.taihiExcluded,
						hogo = kiroku.hogo,
						ago = math.round((os.clock() - kiroku.at) * 10) / 10,
					}
				end
			end
			return HttpService:JSONEncode(result)
		end
	)
end

function SaishutsugekiService.start()
	PlayerService.setRespawner(respawn)
	publishSoloShiboSwitch()
	StageService.started:Connect(function(info: StageService.StartInfo)
		zeroNotified = false
		shiboNotified = false
		shiaiNumber += 1
		kariYoyaku = 0
		table.clear(falls)
		table.clear(haibokuWaiting)
		table.clear(yoyakuMachi)
		table.clear(kirokus)
		-- ソロの初回死亡敗北は、出撃したメンバーの数（窓口の SetPartySize の上書きでなく実際の人数）で決める
		soloShiboActive = Shohai.isSoloShibo(SaishutsugekiService.isSoloShiboEnabled(), info.count)
		if soloShiboActive then
			-- 兵力を持たない（戦闘中の再出撃をしない）
			initialHeiryoku = nil
			chobo = nil
		else
			initialHeiryoku = PartySize.heiryokuOf(info.partySize)
			-- 前のステージの途中の再出撃は前の帳簿を書き換えるだけにし、今のステージの兵力と予約に混ぜない
			chobo = Saishutsugeki.newChobo(initialHeiryoku)
		end
		publishHeiryoku()
		publishSoloShibo()
		local rule = if soloShiboActive
			then "ソロの初回死亡敗北。倒れたら敗北で、兵力なし"
			else `兵力 {initialHeiryoku}`
		print(`[Saishutsugeki] {info.stageId} に {info.count} 人で出撃した（{rule}）`)
		-- 拠点と退避地点の目印を読み込むほかのサービスの受け手の後に、足場を調べる
		shindan = nil
		task.defer(runShindan)
	end)
	StageService.phaseChanged:Connect(onPhaseChanged)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		falls[player] = nil
		haibokuWaiting[player] = nil
		yoyakuMachi[player] = nil
		kirokus[player] = nil
		busy[player] = nil
	end)
	registerDebugCommands()
end

return SaishutsugekiService
