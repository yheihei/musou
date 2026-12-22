--!strict
-- 戦場へ出るときの暗転（#352）。自分の体が戦場に現れるとき、組み上がる途中の戦場（とロビー）を黒で隠し、組み上がったら
-- フェードで明ける。決まりは ReplicatedStorage.Shared.Anten、数値は Config.luau の Anten 節。
-- ステージ ID と入り方では分けない。ステージや見た目を組む部品の名前も知らない（待ってほしい部品は matsu で言う）。
--
-- - 黒にする合図は kuraku の 1 つ。呼ぶのは、出撃の切符を持って着いた起動時（hayai。init.client が切符の種類を渡す）、
--   自分のフェーズ（出撃メンバーとしてのフェーズ。待機中とパーティーにいない間はロビー）がロビーからロビー以外に変わった
--   とき（同じサーバーの中の出撃・途中参加）、戦闘のフェーズ（サーバーの準備の合図が立っている間）に自分の体が出現し直した
--   とき（再出撃。CharacterAdded の中で同じフレームに黒を置く。決着の演出・リザルトの間の出現では黒にしない）
-- - 明ける条件は Anten.Joken。サーバーの準備の合図（workspace の Attribute の SentoJunbi）、体が区画の範囲
--   （MinimapCenter・MinimapSize。書かれていなければ範囲は見ない）の中で足元に地面、区画（Workspace.Stages の下の
--   ShutsugekiKukaku の名前。無ければ workspace 全体）へ届く部品の勢いと ContentProvider.RequestQueueSize が落ち着いた、
--   「待って」が無い、最低の秒。部品の勢いは、合図と体がそろってから数える（ロビーで待つ間の静かな窓を数えない）
-- - 上限の秒は 2 つの道で必ず効かせる。毎フレームの最初に、ほかの条件を読む前に見る（条件の計算は pcall の中）のと、
--   黒にしたときに掛ける別の時計（hoken。毎フレームの処理が止まっていても幕を外す）
-- - 幕は移動の覆い（IdoClient）と同じ形（KuroMaku）で、層は覆いのすぐ下（Ui.Layer.Anten）。黒い間は下の画面のボタンを
--   押させず、明け始めたらすぐ押せる。明けたら ScreenGui を止める
-- - 戦場に出ないまま着いた後の準備が終わったとき（出撃の中止・あきらめ・期限・もう戦いが始まっていた）は yameru で明ける
--   （init.client が IdoClient.changed からつなぐ。ここは移動の事情を知らない）
-- - 明け始めて戦場が見えるようになったとき（Anten.mietaOf。条件がそろうか上限の秒で明けたとき）は、mieta を発火する
--   （#358）。誰が聞いて何に使うかは知らない（init.client がつなぐ）。聞く側の失敗で、明ける処理を止めない
-- - 出撃（着いた・自分のフェーズが変わった）の幕は閉まった障子で、明けるときに左右へ開く（#605）。再出撃は黒のまま
-- - 自分のフェーズがロビーからロビー以外に変わったときは、黒にする前に shutsujin を呼ぶ（一枚絵の幕。init.client がつなぐ。
--   先に出して、閉まった障子が一瞬見えないようにする）。その間、文は出さない（Config.luau の Shutsujin 節の MojiMachi）
-- - 確認用に、LocalPlayer の Attribute の AntenGamen（明けるたびの 1 行。Anten.keisokuBun）と AntenJotai（今の段階と
--   足りない条件）を書き、明けるたびに出力へ [AntenKeisoku] を出す

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Anten = require(ReplicatedStorage.Shared.Anten)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local IdoHyoji = require(ReplicatedStorage.Shared.IdoHyoji)
local Keshiki = require(ReplicatedStorage.Shared.Keshiki)
local Mejirushi = require(ReplicatedStorage.Shared.Mejirushi)
local Minimap = require(ReplicatedStorage.Shared.Minimap)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local KuroMaku = require(script.Parent.KuroMaku)
local PartyClient = require(script.Parent.PartyClient)
local Ui = require(script.Parent.Ui)

local AntenClient = {}

local mietaEvent = Instance.new("BindableEvent")
-- 黒が明け始めて、戦場が見えるようになったときに発火する（#358。ロビーへ戻って明けた・戦場に出ないまま明けた、では出さない）
AntenClient.mieta = mietaEvent.Event

-- 自分のフェーズがロビーからロビー以外に変わった（黒にする前に呼ぶ。init.client が入れる）
AntenClient.shutsujin = nil :: (() -> ())?

-- 別の時計（hoken）が上限の秒に足して待つ秒（毎フレームの側が先に明ける）
local HOKEN_YOYU = 1
-- 明けるフェードの間に渡す条件（フェードの終わりは時刻だけで決まる）
local KARA: Anten.Joken = { sento = false, aizu = false, karada = false, yomikomi = false, matsu = false }

local state = Anten.new()
local gamen: KuroMaku.Maku? = nil
-- 幕の地（黒か障子）を合わせた暗転の番号
local sugataBan = 0
local ugoki: RBXScriptConnection? = nil
-- 自分が戦場にいたか（前に PartyState が届いたとき）
local sentoMae = false
-- 出ている「待って」（番号 → 名前と出した時刻）
local machi: { [number]: Anten.Machi } = {}
local machiBan = 0
-- 部品の勢いを数える先と、今の窓に届いた部品の数・窓の始まり・続いた落ち着いた窓の数
local mato: Instance? = nil
local matoConn: RBXScriptConnection? = nil
local kosu = 0
local madoAt = 0
local renzoku = 0
-- 計測（条件ごとの最後に満たした時刻、最後に読んだ条件、最後に書いた今の状態の文）
local jikoku: Anten.Jikoku = {}
local saigoJoken: Anten.Joken? = nil
local jotaiMae: string? = nil
-- 条件の計算の失敗を知らせたか（毎フレーム出さない）
local keikoku = false

local function sentoNaka(): boolean
	local party = PartyClient.get()
	local me = PartyClient.me()
	return Anten.sentoOf(if party then party.phase else nil, me ~= nil, me ~= nil and me.waiting)
end

-- まだ効いているかもしれない「待って」の一覧。上限の秒を過ぎた分は捨てる（外し忘れをためない）
local function machiList(now: number): { Anten.Machi }
	local list: { Anten.Machi } = {}
	for ban, item in machi do
		if now - item.at >= Config.Anten.MatsuJogen then
			machi[ban] = nil
		else
			table.insert(list, item)
		end
	end
	return list
end

local function onTodoita(instance: Instance)
	if instance:IsA("BasePart") then
		kosu += 1
	end
end

local function kazoeOwari()
	if matoConn then
		matoConn:Disconnect()
		matoConn = nil
	end
	mato = nil
end

-- 部品の勢いを数える先。出撃した区画（Workspace.Stages の下）が見つかればそこ、無ければ workspace 全体
local function matoOf(): Instance
	local namae = workspace:GetAttribute(Keshiki.KUKAKU_ATTRIBUTE)
	local stages = workspace:FindFirstChild(Mejirushi.STAGES)
	local kukaku = if type(namae) == "string" and stages then stages:FindFirstChild(namae) else nil
	return kukaku or workspace
end

-- 読み込みが落ち着いたか。kazoeru が false の間（合図か体がそろう前）は数え直す
local function yomikomiOf(now: number, kazoeru: boolean): boolean
	local target = matoOf()
	if target ~= mato then
		-- 数える先が替わった（区画の名前が書かれた・区画が届いた）。つなぎ直して数え直す
		kazoeOwari()
		mato = target
		matoConn = target.DescendantAdded:Connect(onTodoita)
		renzoku = 0
		kosu = 0
		madoAt = now
	end
	if not kazoeru then
		renzoku = 0
		kosu = 0
		madoAt = now
	elseif now - madoAt >= Config.Anten.MadoByo then
		renzoku = Anten.shizuka(renzoku, kosu, ContentProvider.RequestQueueSize)
		kosu = 0
		madoAt = now
	end
	return Anten.ochitsuita(renzoku)
end

-- 自分の体が区画の範囲の中にいて、足元に地面があるか。範囲が書かれていなければ、範囲は見ない
local function karadaOf(): boolean
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return false
	end
	local position = root.Position
	local center = workspace:GetAttribute(Minimap.CENTER_ATTRIBUTE)
	local size = workspace:GetAttribute(Minimap.SIZE_ATTRIBUTE)
	if
		typeof(center) == "Vector2"
		and typeof(size) == "Vector2"
		and not Anten.hannai(position.X, position.Z, center.X, center.Y, size.X, size.Y)
	then
		return false
	end
	-- 自分とほかのキャラクターを除いて、当たり判定のある物に当てる（目印は光線に当たらない置き方）
	local ashimoto = Vector3.new(0, -Config.Anten.AshimotoFukasa, 0)
	return Ground.raycast(position, ashimoto, { character :: Instance }, true) ~= nil
end

local function jokenOf(now: number): Anten.Joken
	local sento = sentoNaka()
	local aizu = workspace:GetAttribute(Anten.JUNBI_ATTRIBUTE) == true
	local karada = karadaOf()
	return {
		sento = sento,
		aizu = aizu,
		karada = karada,
		yomikomi = yomikomiOf(now, sento and aizu and karada),
		matsu = #Anten.machiNamae(machiList(now), now) == 0,
	}
end

-- 条件を読んで、次の状態を返す（失敗しうるので、呼ぶ側が pcall で包む）
local function susumu(now: number): Anten.State
	if state.dan ~= "Kuro" then
		return Anten.toki(state, now, KARA)
	end
	local joken = jokenOf(now)
	saigoJoken = joken
	jikoku = Anten.jikokuTsugi(jikoku, joken, now)
	return Anten.toki(state, now, joken)
end

-- 幕を障子にするか。出撃だけで、戦闘中の再出撃は黒のまま
local function shojiKa(): boolean
	return state.kikkake ~= "Shutsugen"
end

-- 幕を今の状態に合わせる。黒にした最初の 1 回だけ作り、後は出し入れする
local function egaku(now: number)
	local current = gamen
	if state.dan == "Nashi" then
		if current then
			current.screen.Enabled = false
		end
		return
	end
	if not current then
		-- 待たない（毎フレーム呼ぶので、待つと幕を重ねて作ってしまう）。PlayerGui がまだ無ければ、次のフレームで作る
		local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not playerGui then
			return
		end
		current = KuroMaku.build(
			playerGui,
			"Anten",
			Ui.Layer.Anten,
			IdoHyoji.midashi("Shutsugeki"),
			IdoHyoji.jotai("Junbi", "Shutsugeki", 0),
			true
		)
		gamen = current
	end
	local kurosa = Anten.kurosa(state, now)
	local shoji = shojiKa()
	current.screen.Enabled = true
	-- 下の画面のボタンは、黒い間だけ押させない（明け始めたら、戦闘の操作ボタンをすぐ押せる）
	current.maku.Active = state.dan == "Kuro"
	if sugataBan ~= state.ban then
		sugataBan = state.ban
		KuroMaku.sugata(current, shoji)
	end
	if not shoji then
		current.maku.BackgroundTransparency = 1 - kurosa
		KuroMaku.mojiKosa(current, kurosa, now)
		return
	end
	current.shoji.oku(1 - KuroMaku.hirakiOf(1 - kurosa))
	-- 文は、一枚絵の幕の後も待つときだけ出し、開き始めたらすぐ消す
	local deru = if state.kikkake == "Phase"
		then math.clamp((now - state.kuroAt - Config.Shutsujin.MojiMachi) / 0.2, 0, 1)
		else 1
	KuroMaku.mojiKosa(current, deru * math.clamp(1 - (1 - kurosa) * 6, 0, 1), now)
end

-- 幕を描けなかったときの備え。出していない段階なのに幕が残らないよう、止めるだけを試す
local function tomeru()
	local current = gamen
	if current then
		pcall(function()
			current.screen.Enabled = false
		end)
	end
end

local function jotaiKaku(now: number)
	local text = Anten.jotaiBun(state, saigoJoken, Anten.machiNamae(machiList(now), now))
	if text ~= jotaiMae then
		jotaiMae = text
		Players.LocalPlayer:SetAttribute(Anten.JOTAI_ATTRIBUTE, text)
	end
end

local function kiroku(now: number)
	local text = Anten.keisokuBun(state, jikoku, Anten.machiNamae(machiList(now), now))
	Players.LocalPlayer:SetAttribute(Anten.GAMEN_ATTRIBUTE, text)
	print(`[AntenKeisoku] {text}`)
end

-- 黒が明け始めた。部品を数えるのをやめ、計測を残す。戦場が見えるようになった明け方なら、外へ知らせる
local function aketa(now: number)
	kazoeOwari()
	pcall(kiroku, now)
	if Anten.mietaOf(state) then
		-- 戦場が見えない明け方（着いた後の待ちが上限を過ぎて、移動の覆いの下で明けたなど）では鳴らさない
		if shojiKa() then
			pcall(SoundPlayer.playUi, "ShojiHiraku")
		end
		pcall(function()
			mietaEvent:Fire()
		end)
	end
end

local function onFrame()
	local now = os.clock()
	local mae = state
	if Anten.jogenKita(mae, now) then
		-- 上限は、ほかの条件を読む前に見る（条件の計算が失敗しても、黒のまま残さない）
		state = Anten.akeru(mae, now, "Jogen")
	else
		local ok, next = pcall(susumu, now)
		if ok then
			state = next
		elseif not keikoku then
			keikoku = true
			warn(`AntenClient: 明ける条件を読めなかった（上限の秒で明ける。{tostring(next)}）`)
		end
	end
	if mae.dan == "Kuro" and state.dan ~= "Kuro" then
		aketa(now)
	end
	local egaketa = pcall(egaku, now)
	if state.dan == "Nashi" then
		if not egaketa then
			tomeru()
		end
		if ugoki then
			ugoki:Disconnect()
			ugoki = nil
		end
	end
	pcall(jotaiKaku, now)
end

-- 上限の秒の別の時計。毎フレームの処理（Heartbeat）が止まっていても、幕を外す。ban は掛けたときの暗転の番号
local function hoken(ban: number)
	if state.ban ~= ban or state.dan ~= "Kuro" then
		return
	end
	local now = os.clock()
	local nokori = Anten.jogenNokori(state, now)
	if nokori > 0 then
		-- 戦場にいるのを見て数え直した後。残りを待ち直す（数え直しは 1 回だけなので、くり返さない）
		task.delay(nokori + HOKEN_YOYU, hoken, ban)
		return
	end
	warn(
		"AntenClient: 毎フレームの処理が上限の秒で明けていなかったので、別の時計で幕を外した"
	)
	state = Anten.akeru(state, now, "Jogen")
	aketa(now)
	-- フェードを待たずに終える
	state = Anten.toki(state, now + Config.Anten.Fade, KARA)
	if not pcall(egaku, now) then
		tomeru()
	end
	if ugoki then
		ugoki:Disconnect()
		ugoki = nil
	end
	pcall(jotaiKaku, now)
end

-- 黒にする（自分がこれから戦場に現れる合図）。もう黒い間は何も変えない（上限の時計を延ばさない）。
-- 呼んだフレームのうちに幕を黒で出す
function AntenClient.kuraku(kikkake: Anten.Kikkake)
	local now = os.clock()
	local next = Anten.kuraku(state, now, sentoNaka(), kikkake)
	if next == state then
		return
	end
	state = next
	jikoku = {}
	saigoJoken = nil
	renzoku = 0
	kosu = 0
	madoAt = now
	-- 上限の別の時計は、幕を描く前に掛ける（描くのに失敗しても効く）
	task.delay(Config.Anten.Jogen + HOKEN_YOYU, hoken, next.ban)
	if not ugoki then
		ugoki = RunService.Heartbeat:Connect(onFrame)
	end
	local ok, message = pcall(egaku, now)
	if not ok then
		warn(`AntenClient: 暗転の幕を出せなかった（{tostring(message)}）`)
	end
	pcall(jotaiKaku, now)
end

-- 見た目を組む部品が、組んでいる間だけ「待って」を出す。返した関数で外す（何度呼んでもよい）。
-- 外し忘れても、Config.luau の Anten 節の MatsuJogen 秒で数えなくなり、暗転は上限の秒で必ず明ける
function AntenClient.matsu(namae: string): () -> ()
	machiBan += 1
	local ban = machiBan
	machi[ban] = { namae = namae, at = os.clock() }
	return function()
		machi[ban] = nil
	end
end

-- 戦場に出ないまま、着いた後の準備が終わった。まだロビーにいる間の黒を明ける（戦場にいるなら何もしない）
function AntenClient.yameru()
	if sentoNaka() then
		return
	end
	local now = os.clock()
	local next = Anten.yameru(state, now)
	if next == state then
		return
	end
	state = next
	aketa(now)
	if not pcall(egaku, now) then
		tomeru()
	end
	pcall(jotaiKaku, now)
end

-- 幕を出している間か（黒と、明けるフェードの間）
function AntenClient.dashiteiru(): boolean
	return state.dan ~= "Nashi"
end

-- 幕が閉まっている間か（明け始めたら false）
function AntenClient.kuroKa(): boolean
	return state.dan == "Kuro"
end

-- 出撃の切符を持って着いた人は、起動したときから黒を置く（移動の覆いの下。覆いが外れても継ぎ目なくつながる）。
-- ほかの読み込みより先に呼ぶので、ここの失敗でクライアントの開始を止めない
function AntenClient.hayai(shutsugekiKippu: boolean)
	if not shutsugekiKippu then
		return
	end
	local ok, message = pcall(AntenClient.kuraku, "Tochaku" :: Anten.Kikkake)
	if not ok then
		warn(`AntenClient: 着いたときの暗転を出せなかった（{tostring(message)}）`)
	end
end

function AntenClient.start()
	sentoMae = sentoNaka()
	PartyClient.changed:Connect(function()
		local ima = sentoNaka()
		local mae = sentoMae
		sentoMae = ima
		if ima and not mae then
			local shutsujin = AntenClient.shutsujin
			if shutsujin then
				pcall(shutsujin)
			end
			AntenClient.kuraku("Phase")
		end
	end)
	Players.LocalPlayer.CharacterAdded:Connect(function()
		-- 戦闘のフェーズで、準備の合図が立っている間だけ（決着の後の出現ではリザルトを隠さない。ロビーへ戻すときは、
		-- 出現し直す前にサーバーが合図を下ろす）
		local party = PartyClient.get()
		local me = PartyClient.me()
		local aizu = workspace:GetAttribute(Anten.JUNBI_ATTRIBUTE) == true
		if Anten.shutsugenOf(if party then party.phase else nil, me ~= nil, me ~= nil and me.waiting, aizu) then
			AntenClient.kuraku("Shutsugen")
		end
	end)
end

return AntenClient
