--!strict
-- プレイヤーの被ダメージの窓口。敵・秘計など、プレイヤーにダメージを与える処理はすべて damage を通す。
-- 無敵・ガード・防御の軽減・反応・奥義ゲージの増加は ReplicatedStorage.Shared.Damage が決める。
-- ここは体力を減らし、奥義ゲージを足し、のけぞり・ダウン・ガードの硬直を ActionService で始める。
-- ガードで防ぐのはガードを押している間（ActionService.isGuardHeld）だけ。ガードを離した後に残ったガードで受けた硬直の最中は、
-- 正面からもガードしていないときと同じに受ける（#56 の PM判断 2026-10-27 13:51 の2。判断は Damage.luau）。
-- 効果音は、体力が減ったときに被弾（Hurt）、ガードで受けたときに Guard、ダウンしたときに Down を、プレイヤーの位置で鳴らす。
-- 吹き飛びと打ち上げでは、被弾とダウンの音が一緒に鳴る。
-- ガードで受けた（正面のガードが成り立った）ときは、ガードで受けた硬直を始めた後に ActionService.guardSeiko で知らせる
-- （ガードカウンターの受付。#56 の PM判断 2026-10-24 13:34）。構えるだけ・背面と側面の被弾・ガードできない攻撃・無敵で
-- 受けなかった攻撃は知らせない
-- のけぞらない状態（秘計の鬼神化）かは、addNoFlinchProvider で登録した関数に聞く。のけぞらない状態でのけぞりの攻撃を
-- 受けたら（踏ん張ったら）、onFunbari で登録した関数を呼ぶ（鬼神化が「当たったが耐えた」の光を出す。#99 の PM判断 2026-10-23）。
-- 地上でのけぞりを始めた当たりでは、攻撃元から離れる向きへ Config.luau の Damage 節の OshimodoshiDistance を
-- OshimodoshiDuration 秒で押し戻す（攻撃の前進と同じ拘束。Combat/Push）。のけぞりは前進を止める（CombatService が
-- ActionService.started で Push.stop する）ので、押し戻しはその後に置く。窓口の SetOshimodoshi で距離と秒数を上書きできる
-- 吹き飛ばす当たり（Attack の futtobi）でダウンしたら、その場に倒れず体ごと飛ばす（#108 の PM判断 2026-11-04 21:04、本人「その場でダウンというよりは
-- ぶっ飛んで欲しい」）。拘束は Combat/Push.tobi で置き、クライアントの PushController が軌道どおりに動かして床で外す。押し戻しと同じく
-- 前進を止める処理より後に置く。ダウンの無敵のまま飛び、サーバーは足の下に床があるかで着地を見て（低く飛ぶ間は Humanoid が Running のままなので状態は見ない）、着地の前に
-- ダウンが明けないよう ActionService.nobasuHanno で延ばし、無敵も同じだけ延ばす（平地は今までどおりの時刻に起き上がる。MusouFuttobi.downOwariOf）。
-- 体力が尽きたら飛ばさない。奈落へ落ちたら今までどおり倒れて出現し直す（体が消えたら見張りをやめる）。値は Config.luau の MusouFuttobi 節と窓口の SetMusouFuttobi
-- ガードで受けた（Damage.resolve が result Guard と向きを返した）ときも、地上なら攻撃元から離れる向きへ押し戻す（#56 の PM判断
-- 2026-11-04 20:47）。距離・秒・重なりの上限・同じ命中の重複は GuardOshi（値は Config.luau の Guard 節の Oshi）が決め、壁と足元の床の端の
-- 手前で距離だけを打ち切る（FumikomiDosa.reach。落とさない）。順序は ActionService.interrupt(GuardHit) → 押し戻し → guardSeiko で、
-- 反撃や奥義に変わったら押し戻しをやめる（ActionService.started で Push.stopGuardOshi）。緊急回避は Push.move が置き換える。
-- 押し戻しの秒は硬直（GuardHit）より短いので、解除の後へは残らない。窓口 DumpGuardOshi で最後の押し戻しを読む
-- 再出撃の保護（protect）は、キャラクターに ForceField（見える泡）を付けて無敵にする（Damage.luau の forceField）。
-- 決めた秒数で切れ、攻撃・奥義・秘計を始めると決まったら、中身より先に外す（ActionService.onOffense）。
-- 出せなかった入力では外さない。秘計の発動に失敗したら、外した保護を残りの秒数で戻す。
-- 切れる時刻はキャラクターの Attribute の HogoUntil（Saishutsugeki.HOGO_ATTRIBUTE。ActionService.now の時計）に書く。
-- クライアントの HUD はこの Attribute で「再出撃保護中」と残りの秒数を出す

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Config = require(ReplicatedStorage.Shared.Config)
local Damage = require(ReplicatedStorage.Shared.Damage)
local MusouFuttobi = require(ReplicatedStorage.Shared.MusouFuttobi)
local GuardOshi = require(ReplicatedStorage.Shared.GuardOshi)
local Oshimodoshi = require(ReplicatedStorage.Shared.Oshimodoshi)
local Saishutsugeki = require(ReplicatedStorage.Shared.Saishutsugeki)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local UtaretaMuki = require(ReplicatedStorage.Shared.UtaretaMuki)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local ActionService = require(script.Parent.ActionService)
local PartyService = require(script.Parent.PartyService)
local PlayerService = require(script.Parent.PlayerService)
local Futtobi = require(script.Parent.Parent.Combat.Futtobi)
local FumikomiDosa = require(script.Parent.Parent.Combat.FumikomiDosa)
local Push = require(script.Parent.Parent.Combat.Push)
local Vfx = require(script.Parent.Parent.Combat.Vfx)

-- 無敵とのけぞらない間が切れる時刻
type Record = {
	invulnerableUntil: number,
	flinchImmuneUntil: number,
	kizetsuImmuneUntil: number,
}

local DamageService = {}

local records: { [Player]: Record } = {}
-- 見せ場でカメラを奪う間と、戦場が戻った直後に、当たりを通さない期限（ActionService.now の時計。#674）
local mamoruMade: { [Player]: number } = {}
-- 撃たれた向きの知らせ（#476。UtaretaMuki.ATTRIBUTE）を書いた回数。同じ出どころからの続けての当たりでも値を変える
local utaretaKaisu = 0
-- プレイヤーがのけぞらない状態かを返す関数（秘計の鬼神化が登録する）
local noFlinchProviders: { (Player) -> boolean } = {}
-- 踏ん張ったとき（のけぞらない状態でのけぞりの攻撃を受けたとき）に呼ぶ関数（秘計の鬼神化が登録する）
local funbariHandlers: { (Player) -> () } = {}
-- 窓口の SetOshimodoshi で上書きした押し戻しの距離（スタッド）と秒数。nil なら Config.luau の Damage 節
local oshimodoshiUwagaki: { distance: number, duration: number }? = nil

-- ガードの押し戻しの重なりの覚え（GuardOshi.luau）と、最後の押し戻しの記録（窓口の DumpGuardOshi）。kyori は GuardOshi が決めた距離、
-- ugoki は壁と足元の床の端で打ち切った後の距離、riyu は打ち切った理由（Kabe・Ashiba）、at は受けた時刻（ActionService.now）
type GuardOshiKiroku = {
	kyori: number,
	ugoki: number,
	byo: number,
	riyu: string?,
	kyoda: boolean,
	uchikiri: boolean,
	at: number,
}
local guardOshiJotai: { [Player]: GuardOshi.Jotai } = {}
local guardOshiKiroku: { [Player]: GuardOshiKiroku } = {}

-- 受けた当たりの、攻撃した側ごとの集計（確認用。窓口 DumpHidame。#159 の PM判断 2026-11-20 11:45「追手と守備の圧を比べる」）。
-- 上忍・首領の型は Jonin:<キャラクター ID>（#159 の PM判断 2026-11-27 17:10「被ダメージを出所別に」）。名札 moto の無い当たりは
-- Sonota（窓口の Damage など）。受け方は変えない
type HidameShukei = { kazu: number, ryo: number, guard: number, muteki: number }
type HidameKiroku = { hajime: number, moto: { [string]: HidameShukei }, saikin: { { any } } }
local HIDAME_SAIKIN = 40
local hidameKiroku: { [Player]: HidameKiroku } = {}

local function hidameWoKaku(player: Player, moto: string?, outcome: Damage.Outcome, t: number, nokori: number)
	local kiroku = hidameKiroku[player]
	if not kiroku then
		kiroku = { hajime = t, moto = {}, saikin = {} }
		hidameKiroku[player] = kiroku
	end
	local key = moto or "Sonota"
	local shukei = kiroku.moto[key]
	if not shukei then
		shukei = { kazu = 0, ryo = 0, guard = 0, muteki = 0 }
		kiroku.moto[key] = shukei
	end
	if outcome.result == "Guard" then
		shukei.guard += 1
	elseif outcome.result == "Invulnerable" then
		shukei.muteki += 1
	else
		shukei.kazu += 1
		shukei.ryo += outcome.amount
	end
	table.insert(kiroku.saikin, {
		math.round((t - kiroku.hajime) * 10) / 10,
		key,
		outcome.result,
		math.round(outcome.amount * 10) / 10,
		math.round(nokori),
	})
	if #kiroku.saikin > HIDAME_SAIKIN then
		table.remove(kiroku.saikin, 1)
	end
end

-- 飛んでいるプレイヤーの足の下を探す長さに足す余裕（スタッド）と、その光線の設定（使い回す）
local UKI_YOYU = 0.3
-- 飛びの記録の kabe を見る距離の余裕（体の半径の先）と、面を壁とみなす法線の上向きの上限（PushController の YUKA_NORMAL_Y と同じ）
local KABE_MIRU_YOYU = 1
local KABE_NORMAL_Y = 0.7
local ukiParams = RaycastParams.new()
ukiParams.FilterType = Enum.RaycastFilterType.Exclude
ukiParams.RespectCanCollide = true

-- 窓口の Damage で攻撃元を置く、プレイヤーからの距離（スタッド）
local DEBUG_ORIGIN_DISTANCE = 5

-- 再出撃の保護の ForceField の名前と、保護が切れる時刻を書くキャラクターの Attribute
local HOGO_NAME = "SaishutsugekiHogo"
local HOGO_ATTRIBUTE = Saishutsugeki.HOGO_ATTRIBUTE

-- 再出撃の保護を seconds 秒つける。持つ間は被ダメージも被弾の反応も受けない。
-- 攻撃・奥義・秘計を始めると外れる（onOffense）。キャラクターがいなければ false
function DamageService.protect(player: Player, seconds: number): boolean
	local character = player.Character
	if not character or seconds <= 0 then
		return false
	end
	DamageService.unprotect(player)
	local field = Instance.new("ForceField")
	field.Name = HOGO_NAME
	field.Visible = true
	field.Parent = character
	local untilAt = ActionService.now() + seconds
	character:SetAttribute(HOGO_ATTRIBUTE, untilAt)
	task.delay(seconds, function()
		if field.Parent then
			field:Destroy()
		end
		if character:GetAttribute(HOGO_ATTRIBUTE) == untilAt then
			character:SetAttribute(HOGO_ATTRIBUTE, nil)
		end
	end)
	return true
end

-- 再出撃の保護を外す。外したら true
function DamageService.unprotect(player: Player): boolean
	local character = player.Character
	if not character then
		return false
	end
	character:SetAttribute(HOGO_ATTRIBUTE, nil)
	local field = character:FindFirstChild(HOGO_NAME)
	if field then
		field:Destroy()
		return true
	end
	return false
end

-- 再出撃の保護の残りの秒数。保護が無ければ 0
function DamageService.hogoLeft(player: Player): number
	local character = player.Character
	if not character or not character:FindFirstChild(HOGO_NAME) then
		return 0
	end
	local untilAt = character:GetAttribute(HOGO_ATTRIBUTE)
	if type(untilAt) ~= "number" then
		return 0
	end
	return math.max(untilAt - ActionService.now(), 0)
end

-- プレイヤーがのけぞらない状態かを返す関数を登録する。どれかが true を返せば、のけぞりを起こさない
function DamageService.addNoFlinchProvider(provider: (Player) -> boolean)
	table.insert(noFlinchProviders, provider)
end

-- 踏ん張ったとき（のけぞらない状態でのけぞりの攻撃を受けたとき）に呼ぶ関数を登録する
function DamageService.onFunbari(handler: (Player) -> ())
	table.insert(funbariHandlers, handler)
end

-- 地上でのけぞったときに押し戻す距離（スタッド）と秒数
function DamageService.oshimodoshi(): (number, number)
	local uwagaki = oshimodoshiUwagaki
	if uwagaki then
		return uwagaki.distance, uwagaki.duration
	end
	return Config.Damage.OshimodoshiDistance, Config.Damage.OshimodoshiDuration
end

-- のけぞりを始めたプレイヤーを、水平の向き direction へ押し戻す。のけぞりで前進を止める処理（CombatService の
-- ActionService.started の Push.stop）より後にするため、今の再開の終わりに回す（シグナルが即時でも遅延でも、止める処理の後に
-- なる）。それまでにのけぞりが別の行動（奥義の割り込みなど）に変わっていたら押さない
-- 当たりの倍率 oshi が負なら、攻撃元 origin へ引き寄せる（#251。距離と向きは Oshimodoshi.oshiOf。将と兵の体と同じ決め方）
local function oshimodosu(player: Player, root: BasePart, away: Vector3, oshi: number?, origin: vector)
	local kihon, duration = DamageService.oshimodoshi()
	local aida = Vector3.new(root.Position.X - origin.x, 0, root.Position.Z - origin.z).Magnitude
	local fugo, distance = Oshimodoshi.oshiOf(kihon, oshi, aida)
	if distance <= 0 then
		return
	end
	local direction = away * fugo
	local _, flinchedAt = ActionService.current(player)
	task.defer(function()
		local action, startedAt = ActionService.current(player)
		if action ~= "Flinch" or startedAt ~= flinchedAt or not root.Parent then
			return
		end
		Push.move(root, direction, distance, duration)
	end)
end

-- 反応 action の終わりを時刻 made まで延ばす。ダウンなら無敵も同じだけ延ばす（起き上がりと、その後の GetUpInvulnerable 秒）
local function hannoWoNobasu(player: Player, action: string, hajime: number, made: number)
	local owari = ActionService.nobasuHanno(player, action, hajime, made)
	local record = records[player]
	if owari and record and action == "Down" then
		record.invulnerableUntil = math.max(
			record.invulnerableUntil,
			owari + ActionState.duration(Config.Action.GetUp) + Config.Damage.GetUpInvulnerable
		)
	end
end

-- 足の下に床が無いか。Humanoid の状態と FloorMaterial は低く飛ぶ間（2026-11-04 の Studio で足の高さの 1.79 上）も地上のままなので、光線で見る。
-- 落石の岩の上にも立てるので、Ground.raycast（岩を地面に数えない）でなく体の衝突のグループで当てる
local function ukiteiru(character: Model, root: BasePart, humanoid: Humanoid): boolean
	ukiParams.FilterDescendantsInstances = { character }
	ukiParams.CollisionGroup = root.CollisionGroup
	local depth = humanoid.HipHeight + root.Size.Y / 2 + UKI_YOYU
	return workspace:Raycast(root.Position, Vector3.new(0, -depth, 0), ukiParams) == nil
end

-- 飛んでいるプレイヤーを見張る。時刻 hajime に始めた反応 hanno（ダウン）の間、着地の前は明けないよう延ばし、着地したら着地から ChakuchiDown 秒まで延ばす。
-- 反応が終わるか体が消えたらやめる
local function futtobiWoMiru(
	player: Player,
	character: Model,
	root: BasePart,
	hanno: string,
	hajime: number,
	taiku: number,
	kiroku: Futtobi.Kiroku,
	muki: vector
)
	local nagasa = ActionState.duration((Config.Action :: any)[hanno])
	local sora = false
	local mukiVector = Vector3.new(muki.x, 0, muki.z)
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		local action, startedAt = ActionService.current(player)
		local alive = player.Character == character and root.Parent ~= nil and ActionService.isAlive(player)
		local t = ActionService.now()
		if not alive or action ~= hanno or startedAt ~= hajime then
			connection:Disconnect()
			Futtobi.owaru(kiroku, t, root.Position, if alive then "Akeru" else "Kieta")
			return
		end
		local params = Futtobi.params()
		local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
		local airborne = ukiteiru(character, root, humanoid)
		sora = sora or airborne
		if MusouFuttobi.chakuchiShitaka(airborne, sora, t - hajime, taiku, params) then
			connection:Disconnect()
			Futtobi.owaru(kiroku, t, root.Position, "Chakuchi")
			-- 空中を見ないままなら（低い天井など）、平地の滞空の時刻に着いたとみなす
			local chakuchiAt = if sora then t else hajime + taiku
			hannoWoNobasu(player, hanno, hajime, MusouFuttobi.downOwariOf(hajime, nagasa, t, chakuchiAt, params))
			return
		end
		Futtobi.susumu(kiroku, root.Position)
		if not kiroku.kabe then
			-- 記録だけ。飛ぶ向きの先に面があれば、壁で止まった飛びとして基準に足りない飛びと分ける
			ukiParams.FilterDescendantsInstances = { character }
			ukiParams.CollisionGroup = root.CollisionGroup
			local reach = math.max(root.Size.X, root.Size.Z) / 2 + KABE_MIRU_YOYU
			local mae = workspace:Raycast(root.Position, mukiVector * reach, ukiParams)
			kiroku.kabe = mae ~= nil and mae.Normal.Y < KABE_NORMAL_Y
		end
		hannoWoNobasu(player, hanno, hajime, MusouFuttobi.downOwariOf(hajime, nagasa, t, nil, params))
	end)
end

-- 吹き飛ばす当たりで反応 hanno（ダウン）を始めたプレイヤーを、水平の向き muki へ飛ばす。force は技の Knockback。のけぞりで前進を止める処理
-- （CombatService の ActionService.started の Push.stop）より後にするため、押し戻しと同じく今の再開の終わりに回す
local function futtobasu(player: Player, character: Model, root: BasePart, hanno: string, muki: vector, force: number)
	local params = Futtobi.params()
	local velocity = MusouFuttobi.shosokuOf(muki, force, "Player", params)
	if not velocity then
		return
	end
	local _, hajime = ActionService.current(player)
	task.defer(function()
		local action, startedAt = ActionService.current(player)
		if action ~= hanno or startedAt ~= hajime or not root.Parent then
			return
		end
		Push.tobi(root, Vector3.new(velocity.x, velocity.y, velocity.z), {
			gravity = Config.EnemyReaction.Gravity,
			saidai = params.Saidai,
			jotai = params.Jotai,
			chikara = params.Chikara,
		})
		local kiroku = Futtobi.hajime(
			player.Name,
			"Player",
			"Knockback",
			true,
			force,
			MusouFuttobi.bairitsuOf("Player", params),
			velocity,
			root.Position,
			ActionService.now()
		)
		futtobiWoMiru(player, character, root, hanno, hajime, MusouFuttobi.mitsumoriOf(velocity).taiku, kiroku, muki)
	end)
end

-- ガードで防いだ当たりを受けたプレイヤーを、水平の向き muki へ押し戻す（#56）。ガードで受けた硬直を始めた後に呼ぶ。
-- 壁と足元の床の端の手前で距離だけを打ち切る。硬直で前進を止める処理（CombatService の ActionService.started の Push.stop）より
-- 後にするため、今の再開の終わりに回し（oshimodosu と同じ）、それまでに反撃か別の行動に変わっていたら押さない
local function guardOshimodosu(
	player: Player,
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	muki: vector,
	attack: Damage.Attack,
	t: number
)
	local jotai, kekka = GuardOshi.kimeru(
		Config.Guard.Oshi,
		guardOshiJotai[player] or GuardOshi.new(),
		t,
		attack.origin,
		attack.reaction
	)
	guardOshiJotai[player] = jotai
	-- 同じ命中の重複は押し戻さず、前の押し戻しの記録も残す
	if kekka.choufuku then
		return
	end
	local direction = Vector3.new(muki.x, 0, muki.z)
	local radius = math.max(root.Size.X, root.Size.Z) / 2
	local standHeight = humanoid.HipHeight + root.Size.Y / 2
	-- 足元の床の端に Hashi を残す。拘束を外した後の滑り（Suberi）の分だけ短く動かし、動く距離を決めた距離にそろえる
	-- （2026-11-04 の Studio で 0.6 が 0.75、1.2 が 1.36 動いた。60fps）
	local params = Config.Guard.Oshi
	local todoku, riyu = 0, nil
	if kekka.kyori > 0 then
		todoku, riyu = FumikomiDosa.reach(
			root,
			direction,
			kekka.kyori + params.Hashi,
			radius,
			standHeight,
			root.CollisionGroup,
			nil,
			{ character }
		)
	end
	local ugoki = math.clamp(todoku - params.Hashi, 0, kekka.kyori)
	local byo = if kekka.kyori > 0 then kekka.byo * ugoki / kekka.kyori else 0
	guardOshiKiroku[player] = {
		kyori = kekka.kyori,
		ugoki = ugoki,
		byo = byo,
		riyu = riyu,
		kyoda = kekka.kyoda,
		uchikiri = kekka.uchikiri,
		at = t,
	}
	if ugoki <= 0 then
		return
	end
	task.defer(function()
		-- 硬直の始めの時刻は見ない（同じ瞬間の重複で硬直を始め直しても、押し戻しを落とさない）
		if ActionService.current(player) ~= "GuardHit" or not root.Parent then
			return
		end
		Push.guardOshi(root, direction, math.max(ugoki - params.Suberi, 0), byo)
	end)
end

local function isNoFlinch(player: Player): boolean
	for _, provider in noFlinchProviders do
		if provider(player) then
			return true
		end
	end
	return false
end

-- 見せ場でカメラを奪う間（#674。HashiService）と、止めていた戦場が戻った直後（#680）、プレイヤーへの当たりを byo 秒だけ通さない。再出撃の保護（泡・HUD の「再出撃保護中」・
-- 攻撃すると外れる）とは別で、画面には何も出さず、攻撃しても外れない。出現し直したら消える
function DamageService.mamoru(player: Player, byo: number)
	mamoruMade[player] = ActionService.now() + byo
end

-- 見せ場で守られている残りの秒。守られていなければ 0（窓口用）
function DamageService.mamoruNokori(player: Player): number
	return math.max((mamoruMade[player] or 0) - ActionService.now(), 0)
end

-- 攻撃をプレイヤーに当てて、その結果を返す。倒れているか、キャラクターが無いか、見せ場で守られている（mamoru）か、見せ場で戦場を
-- 止めている間なら nil
function DamageService.damage(player: Player, attack: Damage.Attack): Damage.Outcome?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local record = records[player]
	if not character or not humanoid or humanoid.Health <= 0 or not record then
		return nil
	end
	-- 決着の演出の間は、飛んでいた攻撃が当たっても受けない（#126 の「決着後被弾なし」）。見せ場で戦場を止めている間（#680）は、
	-- カメラを奪われていない人も受けない
	if PartyService.getPhase() == "Ketchaku" or SentoTomari.chuKa() then
		return nil
	end

	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end

	local t = ActionService.now()
	local made = mamoruMade[player]
	if made and t < made then
		return nil
	end
	local action, startedAt = ActionService.current(player)
	local outcome = Damage.resolve({
		action = action,
		startedAt = startedAt,
		timeline = ActionService.timelineOf(player),
		defense = PlayerService.getStats(player).Defense,
		forceField = character:FindFirstChildOfClass("ForceField") ~= nil,
		invulnerableUntil = record.invulnerableUntil,
		flinchImmuneUntil = record.flinchImmuneUntil,
		kizetsuImmuneUntil = record.kizetsuImmuneUntil,
		noFlinch = isNoFlinch(player),
		guardHeld = ActionService.isGuardHeld(player),
		position = root.Position,
		facing = root.CFrame.LookVector,
		airborne = ActionService.isAirborne(player),
	}, attack, t)
	record.invulnerableUntil = outcome.invulnerableUntil
	record.flinchImmuneUntil = outcome.flinchImmuneUntil
	record.kizetsuImmuneUntil = outcome.kizetsuImmuneUntil

	if outcome.amount > 0 then
		local mae = humanoid.Health
		humanoid.Health = math.max(mae - outcome.amount, 0)
		-- 出撃の評価の「傷」（#636）。体力を超えた分は数えない
		PlayerService.addHidan(player, mae - humanoid.Health)
		SoundPlayer.playAt("Hurt", root)
		-- 遠くからの当たり（#476）で体力が減ったら、受けた人へ出どころを知らせる（画面の端の撃たれた向きの印）
		if attack.tooku then
			utaretaKaisu += 1
			player:SetAttribute(
				UtaretaMuki.ATTRIBUTE,
				UtaretaMuki.textOf(utaretaKaisu, workspace:GetServerTimeNow(), attack.origin.x, attack.origin.z)
			)
		end
	elseif outcome.result == "Guard" or outcome.result == "GuardWare" then
		SoundPlayer.playAt("Guard", root)
	end
	if outcome.gauge > 0 then
		PlayerService.addOugiGauge(player, outcome.gauge)
	end
	hidameWoKaku(player, attack.moto, outcome, t, humanoid.Health)
	-- 体力が尽きて倒れたときは、反応を始めず、ダウンの音も鳴らさず、押し戻さない
	if outcome.action and humanoid.Health > 0 then
		ActionService.interrupt(player, outcome.action)
		if outcome.action == "Down" then
			SoundPlayer.playAt("Down", root)
		elseif outcome.action == "Kizetsu" then
			Vfx.kizetsu(character, root, function(): boolean
				return ActionService.current(player) == "Kizetsu"
			end)
		end
		local muki = outcome.oshimodoshi
		if muki and outcome.action == "Flinch" then
			oshimodosu(player, root, Vector3.new(muki.x, 0, muki.z), attack.oshi, attack.origin)
		end
		local tobiMuki = outcome.futtobi
		if tobiMuki and attack.futtobi and outcome.action == "Down" then
			futtobasu(player, character, root, outcome.action, tobiMuki, attack.futtobi)
		end
		if outcome.result == "Guard" then
			-- 防いだ当たりは、向きを変えずに攻撃元から離れる（#56）。次の当たりの正面は移動した先で測り直す
			if muki then
				guardOshimodosu(player, character, humanoid, root, muki, attack, t)
			end
			-- 先行のガードカウンターの試行が待っていれば、ガードで受けた硬直を捨てて反撃を始める
			ActionService.guardSeiko(player)
		end
	end
	if outcome.funbari and humanoid.Health > 0 then
		for _, handler in funbariHandlers do
			handler(player)
		end
	end
	return outcome
end

local function track(player: Player)
	records[player] = { invulnerableUntil = 0, flinchImmuneUntil = 0, kizetsuImmuneUntil = 0 }
	-- 出現し直したら、無敵とのけぞらない間を消す
	player.CharacterAdded:Connect(function()
		mamoruMade[player] = nil
		records[player] = { invulnerableUntil = 0, flinchImmuneUntil = 0, kizetsuImmuneUntil = 0 }
		guardOshiJotai[player] = nil
	end)
end

local function registerDebugCommands()
	Futtobi.registerDebugCommands()
	DebugCommand.register(
		"Damage",
		`<プレイヤー名> <威力> [{table.concat(Damage.reactions, "|")}] [Front|Back|Left|Right|攻撃元の位置の Vector3] [無双の最終段の強さ] [Tooku]`,
		`被ダメージの窓口で攻撃を当てる。反応の既定は Flinch、攻撃元はプレイヤーの向きから見た方向へ {DEBUG_ORIGIN_DISTANCE} スタッド（既定は Front）か、渡した位置（斜めや動かない攻撃元の確認用。#56）。`
			.. "無双の最終段の強さ（技の Knockback）を渡すと、Knockback か Launch のダウンで体ごと飛ぶ（#108。DumpMusouFuttobi で読む）。"
			.. "Tooku を 5 つ目（無双の最終段の強さの代わり）か 6 つ目に渡すと、遠くからの当たりにする（#476。体力が減れば画面の端に撃たれた向きの印）",
		function(name, power, reaction, side, futtobi, tooku)
			local player = DebugCommand.findPlayer(name)
			local amount = DebugCommand.toNumber(power, "威力")
			local kind = reaction or "Flinch"
			if not table.find(Damage.reactions, kind) then
				error(`反応は {table.concat(Damage.reactions, "、")} のどれか（{tostring(kind)}）`, 0)
			end
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not root or not humanoid then
				return `{player.Name} のキャラクターがいない`
			end
			local frame = root.CFrame
			local directions: { [string]: Vector3 } = {
				Front = frame.LookVector,
				Back = -frame.LookVector,
				Right = frame.RightVector,
				Left = -frame.RightVector,
			}
			local origin: Vector3 = if typeof(side) == "Vector3" then side else Vector3.zero
			if typeof(side) ~= "Vector3" then
				local direction = directions[side or "Front"]
				if not direction then
					error(`向きは Front、Back、Left、Right のどれか（{tostring(side)}）`, 0)
				end
				origin = root.Position + direction * DEBUG_ORIGIN_DISTANCE
			end

			local before = humanoid.Health
			local outcome = DamageService.damage(player, {
				origin = origin,
				power = amount,
				reaction = kind :: Damage.Reaction,
				futtobi = if futtobi ~= nil and futtobi ~= "Tooku"
					then DebugCommand.toNumber(futtobi, "無双の最終段の強さ")
					else nil,
				tooku = tooku == "Tooku" or futtobi == "Tooku",
			})
			if not outcome then
				return `{player.Name} は倒れている`
			end
			local distance, duration = DamageService.oshimodoshi()
			local oshimodoshi = if outcome.oshimodoshi
					and humanoid.Health > 0
					and distance > 0
				then string.format("%.2f スタッド %.2f 秒", distance, duration)
				else "なし"
			-- ガードで受けたら、ガードの押し戻し（#56）
			local kiroku = guardOshiKiroku[player]
			if outcome.result == "Guard" then
				oshimodoshi = if kiroku and kiroku.ugoki > 0
					then string.format("%.2f スタッド %.2f 秒", kiroku.ugoki, kiroku.byo)
					else "なし"
			end
			return string.format(
				"%s: %s（ダメージ %.2f、反応 %s、押し戻し %s%s、体力 %.1f → %.1f、行動 %s）",
				player.Name,
				outcome.result,
				outcome.amount,
				outcome.action or "なし",
				oshimodoshi,
				if outcome.funbari then "、踏ん張り" else "",
				before,
				humanoid.Health,
				tostring(ActionService.current(player))
			)
		end
	)
	DebugCommand.register(
		"DumpHidame",
		"<プレイヤー名> [reset]",
		"受けた当たりを、攻撃した側ごとに集計して JSON で返す（確認用。#159）。moto は名札ごとの kazu（当たった回数）・ryo（減った体力の"
			.. "合計）・guard（ガードで防いだ回数）・muteki（無敵で受けなかった回数）。名札は下忍が「Genin:<部隊 ID>」（拠点の守備は "
			.. "Genin:Shubi<拠点 ID>、部隊の無い個体は Genin:-）、上忍・首領の型が「Jonin:<キャラクター ID>」、名札の無い当たり（窓口の "
			.. "Damage など）は Sonota。"
			.. "saikin は直近 40 件の [秒, 名札, 結果, 量, 残りの体力]、byo は記録を始めてからの秒。reset を付けると、返した後に消す",
		function(name, mode)
			local player = DebugCommand.findPlayer(name)
			local kiroku = hidameKiroku[player]
			if mode == "reset" then
				hidameKiroku[player] = nil
			end
			if not kiroku then
				return HttpService:JSONEncode({ byo = 0, moto = {}, saikin = {} })
			end
			local moto = {}
			for key, shukei in kiroku.moto do
				moto[key] = {
					kazu = shukei.kazu,
					ryo = math.round(shukei.ryo * 10) / 10,
					guard = shukei.guard,
					muteki = shukei.muteki,
				}
			end
			return HttpService:JSONEncode({
				byo = math.round((ActionService.now() - kiroku.hajime) * 10) / 10,
				moto = moto,
				saikin = kiroku.saikin,
			})
		end
	)
	DebugCommand.register(
		"DumpGuardOshi",
		"<プレイヤー名>",
		"最後にガードで防いだ当たりの押し戻し（#56）を JSON で返す。kyori は決めた距離、ugoki は壁と足元の床の端で打ち切った後の距離、"
			.. "byo は秒、riyu は打ち切った理由（Kabe・Ashiba）、kyoda は強打か、uchikiri は窓の上限で"
			.. "打ち切ったか、mae は受けてからの秒、kaso は窓の中の距離の合計",
		function(name)
			local player = DebugCommand.findPlayer(name)
			local kiroku = guardOshiKiroku[player]
			if not kiroku then
				return `{player.Name} はまだガードで防いでいない`
			end
			local now = ActionService.now()
			return HttpService:JSONEncode({
				kyori = kiroku.kyori,
				ugoki = math.round(kiroku.ugoki * 100) / 100,
				byo = math.round(kiroku.byo * 100) / 100,
				riyu = kiroku.riyu,
				kyoda = kiroku.kyoda,
				uchikiri = kiroku.uchikiri,
				mae = math.round((now - kiroku.at) * 100) / 100,
				kaso = GuardOshi.gokei(Config.Guard.Oshi, guardOshiJotai[player] or GuardOshi.new(), now),
			})
		end
	)
	DebugCommand.register(
		"SetOshimodoshi",
		"<距離|default> [秒数]",
		"地上でのけぞったときに押し戻す距離（スタッド）と秒数を上書きする。0 なら押し戻さない。default で Config.luau の Damage 節に戻す（テストプレイを止めれば消える）",
		function(value, seconds)
			if value == "default" then
				oshimodoshiUwagaki = nil
			else
				local distance = DebugCommand.toNumber(value, "距離")
				local duration = if seconds ~= nil
					then DebugCommand.toNumber(seconds, "秒数")
					else Config.Damage.OshimodoshiDuration
				if distance < 0 or duration <= 0 then
					error("距離は 0 以上、秒数は 0 より大きい数", 0)
				end
				oshimodoshiUwagaki = { distance = distance, duration = duration }
			end
			local distance, duration = DamageService.oshimodoshi()
			return string.format(
				"押し戻しを %.2f スタッド %.2f 秒にした（%s）",
				distance,
				duration,
				if oshimodoshiUwagaki then "上書き" else "Config"
			)
		end
	)
end

function DamageService.start()
	-- 攻撃・奥義・秘計を始めると決まったら、中身より先に再出撃の保護を外す（守られたまま攻撃させない）。
	-- 秘計の発動に失敗したときのために、残りの秒数で戻す関数を返す
	ActionService.onOffense(function(player: Player, action: string): (() -> ())?
		local left = DamageService.hogoLeft(player)
		if not DamageService.unprotect(player) then
			return nil
		end
		print(
			string.format(
				"[Saishutsugeki] %s の保護を、%s を始めたので外した（残り %.1f 秒）",
				player.Name,
				action,
				left
			)
		)
		return function()
			if left > 0 and DamageService.protect(player, left) then
				print(
					string.format(
						"[Saishutsugeki] %s の %s は出せなかったので、保護を戻した（残り %.1f 秒）",
						player.Name,
						action,
						left
					)
				)
			end
		end
	end)
	Players.PlayerAdded:Connect(track)
	for _, player in Players:GetPlayers() do
		track(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		records[player] = nil
		mamoruMade[player] = nil
		guardOshiJotai[player] = nil
		guardOshiKiroku[player] = nil
		hidameKiroku[player] = nil
	end)
	-- ガードで防いだ押し戻しの途中で反撃や奥義に変わったら、押し戻しをやめる（#56。のけぞりは CombatService が全部止める。緊急回避は
	-- 自分の拘束に置き換わっているので、ここでは外れない）
	ActionService.started:Connect(function(player: Player, action: string)
		if action == "Guard" or action == "GuardHit" then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			Push.stopGuardOshi(root)
		end
	end)
	registerDebugCommands()
end

return DamageService
