--!strict
-- モーションのトラックを、取得元の区間（Motions.segmentOf）で流す。Roblox の API を使うので、Lune のテストからは読まない。
-- クライアントの MotionController（自分の行動）と、サーバーの JoninKotaiService（上忍と首領の型）・EnemyService（下忍）が使う。
--
-- - 区間の頭から、区間の長さを行動の長さに合わせた速さで流し、区間の終わりで止める。
--   hold なら終わりの姿のまま残し（トラックを止めるのは呼び出し側）、そうでなければ重ねて移りながら止める
-- - 判定の時刻（times）を渡し、取得元に打つコマ（utsu）があれば、区間を判定の時刻で区切った折れ線で流す（Motions.segmentOf の
--   knots。#49 の PM判断 2026-10-30 15:45）。最後の区切りに入るまで、毎フレームのアニメーションの前（RunService.PreAnimation）に
--   行動の開始からの経過で位置を置き直し、そのフレームの間に次のフレームの位置へ着く速さにする（Motions.segmentStep）。
--   節をまたぐフレームは平均の速さになり、前の区切りの速い速さのまま節を通り過ぎて戻ることが無い（節の時刻に task.delay で
--   置き直すと、予定が1フレーム遅れて通り過ぎた分だけ戻った。2026-10-30 の Studio）。経過（elapsed）が後の区切りに
--   入っていれば、その区切りの位置と速さから流す。最後の区切りに入ったら、その速さのまま区間の終わりの予定に渡す。
--   サーバーの個体の型（JoninKotaiService）は、毎フレーム位置を書くと複製が増えるので、節の時刻ごとに速さだけを変える（followSpeeds）
-- - 丸ごとの区間は頭から流す（今までと同じ）。hold なら終わりの姿で残し、くり返すトラックは Looped でくり返す
-- - 丸ごとでない区間をくり返すときは、区間の終わりに着くたびに頭へ戻す
-- - 行動を始めてからの経過（elapsed）があれば、その分だけ進めた位置から流す（くり返すトラックは進めない）
-- - 読み込みが済んでおらず長さが分からなければ、分かった時点で区間と速さを決め直す。長さはフレームごとに見る
--   （AnimationTrack.Length は読み込みで変わっても GetPropertyChangedSignal の知らせが来ない。2026-10-17 に Studio で確かめた）
-- - 同じトラックを流し直したら（同じクリップの別の区間など）、前の再生の終わりの予定は捨てる
-- - 当たりの止め（#633。Options の zure）の間は、遅れた経過の位置を毎フレーム置き、追い付いたら元の速さへ返す（okuraseru）。
--   区間の終わりの予定は遅れの無い位置から数えるので、止めても行動の終わりの時刻は変わらない
-- - 窓口の SetMotion で差し替えた行動のモーションは、Motions の ModuleScript の Attribute の Test に JSON で入る（tests で読む）。
--   サーバーで書くとクライアントにも複製されるので、自分の行動（クライアント）と上忍と首領の型（サーバー）のどちらにも効く

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Motions = require("./Motions")

local MotionPlayer = {}

export type Options = {
	-- 区間。nil はクリップを丸ごと流す
	source: Motions.MeshySource?,
	-- 行動の長さ（秒）。区間をこの長さで流す。nil か終わりの無い行動は等速
	duration: number?,
	-- 重ねて移る秒数
	fade: number,
	-- 区間の終わりで止めるときに重ねて移る秒数。nil は fade と同じ
	endFade: number?,
	-- くり返すか
	looped: boolean?,
	-- 区間の終わりで、終わりの姿のまま止めて残すか（くり返さないときだけ）。false なら止める
	hold: boolean?,
	-- 行動を始めてからの経過（秒）。その分だけ進めた位置から流す
	elapsed: number?,
	-- 判定の時刻（行動の開始からの秒。早い順。KogekiYotei.timesOf）。取得元の打つコマをこの時刻に合わせて流す。
	-- nil（キャラクターごとの型でない上忍と首領の型・下忍）とくり返すトラックは区間全体を等速で流す
	times: { number }?,
	-- 当たりの止め（#633。クライアントの MitameDokei）で、saki 秒後に元の動きから遅れている秒を返す関数。自分の行動だけが渡す
	-- （hold のトラックだけに効く）
	zure: ((saki: number) -> number)?,
}

-- 差し替えを入れる Attribute の名前（Motions の ModuleScript に付ける）
MotionPlayer.TEST_ATTRIBUTE = "Test"

-- 終わりの姿で残すときに止める位置を、トラックの終わりからこの秒（クリップの時間）だけ手前にする
local HOLD_MARGIN = 1 / 30
-- 区間の終わりの予定を、この秒（実時間）だけ早める。予定が1フレーム遅れて呼ばれても、止める位置を通り過ぎないように
local EARLY = 1 / 30
-- 読み込みの前のトラックの長さが分かるまで待つ秒数。過ぎたら等速の丸ごとのまま
local LENGTH_WAIT = 5
-- 折れ線を流し始めるときの、次のフレームまでの秒の見積もり（2フレーム目からは PreAnimation の秒を使う）
local FIRST_FRAME = 1 / 60
-- 当たりの止めの遅れを置き直す間、1 コマで先へ進めてよい秒の上限
local SAKI_JOGEN = 1 / 60

-- トラックごとの再生の番号。流し直すたびに増やし、前の再生の予定を捨てる
local plays: { [AnimationTrack]: number } = setmetatable({}, { __mode = "k" }) :: any

-- 終わりの姿で止めた再生の番号（トラックごと）。当たりの止めの遅れを置き直すのをやめる印
local owatta: { [AnimationTrack]: number } = setmetatable({}, { __mode = "k" }) :: any

-- 当たりの止めの遅れを置き直している最中のトラック
local okureteiru: { [AnimationTrack]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- 差し替えの Attribute の、前に読んだ文字列と中身
local testRaw: string? = nil
local testValue: { [string]: Motions.MotionTest }? = nil

local function motionsModule(): Instance?
	local parent = script.Parent
	return if parent then parent:FindFirstChild("Motions") else nil
end

-- 窓口の SetMotion で差し替えた行動のモーション（項目の名前ごと）。差し替えが無ければ nil
function MotionPlayer.tests(): { [string]: Motions.MotionTest }?
	local module = motionsModule()
	local raw = if module then module:GetAttribute(MotionPlayer.TEST_ATTRIBUTE) else nil
	if type(raw) ~= "string" or raw == "" then
		return nil
	end
	if raw ~= testRaw then
		testRaw = raw
		local ok, decoded = pcall(function(): any
			return HttpService:JSONDecode(raw)
		end)
		testValue = if ok and type(decoded) == "table" then decoded else nil
	end
	return testValue
end

-- 差し替えた行動のモーションを書く（サーバーの窓口から）。空なら Attribute を消す
function MotionPlayer.setTests(tests: { [string]: Motions.MotionTest })
	local module = motionsModule()
	if not module then
		return
	end
	if next(tests) == nil then
		module:SetAttribute(MotionPlayer.TEST_ATTRIBUTE, nil)
	else
		module:SetAttribute(MotionPlayer.TEST_ATTRIBUTE, HttpService:JSONEncode(tests))
	end
end

-- 終わりの姿で残すときに止める位置。トラックの終わりちょうどへ置くと、くり返しにしてあるので頭へ回ってしまう
local function holdPosition(track: AnimationTrack, segment: Motions.Segment): number
	return math.max(math.min(segment.stop, track.Length - HOLD_MARGIN), segment.start)
end

-- 区間の終わりの予定を入れる。位置 kara（クリップの頭からの秒。省くと今の位置）から区間の終わりまでを速さ speed で流す。
-- くり返すなら頭へ戻して次の予定を入れ、hold なら終わりの姿で止め、ほかは止める。hold の終わりに当たりの止めの遅れが残っていれば、
-- 終わりの姿まで流すのを okuraseru に任せる
local function scheduleEnd(
	track: AnimationTrack,
	token: number,
	segment: Motions.Segment,
	options: Options,
	speed: number,
	kara: number?
)
	local looped = options.looped == true
	local hold = options.hold == true and not looped
	local target = if hold then holdPosition(track, segment) else segment.stop
	local wait = (target - (kara or track.TimePosition)) / speed - EARLY
	task.delay(math.max(wait, 0), function()
		if plays[track] ~= token or not track.IsPlaying then
			return
		end
		if looped then
			track.TimePosition = segment.start
			scheduleEnd(track, token, segment, options, speed)
		elseif hold then
			local zure = options.zure
			if zure and zure(0) > 0 then
				return
			end
			owatta[track] = token
			track:AdjustSpeed(0)
			track.TimePosition = target
		else
			track:AdjustSpeed(0)
			track:Stop(options.endFade or options.fade)
		end
	end)
end

-- 当たりの止めの遅れがある間の、経過 elapsed のフレームに置く位置と、dt 秒後の位置へちょうど着く速さ。どちらも target を
-- 越えない（くり返しにしてあるトラックが頭へ回らないように）。遅れが無ければ nil
local function okureOf(
	segment: Motions.Segment,
	options: Options,
	elapsed: number,
	dt: number,
	target: number
): (number?, number)
	local zure = options.zure
	if not zure then
		return nil, 0
	end
	-- dt は前のコマの長さ。重いコマの後にその分だけ先の姿へ進めると、次のコマで後ろへ戻るので、先を見るのは SAKI_JOGEN 秒まで
	local hodo = math.min(dt, SAKI_JOGEN)
	local ima, saki = zure(0), zure(hodo)
	if ima <= 0 and saki <= 0 then
		return nil, 0
	end
	local position = math.min(Motions.segmentPosition(segment, elapsed - ima), target)
	local tsugi = math.min(Motions.segmentPosition(segment, elapsed + hodo - saki), target)
	return position, if dt > 0 then math.max(tsugi - position, 0) / dt else 0
end

-- 最後の区切り（か等速の区間）を速さ speed で流している間に、当たりの止めの遅れがあれば、毎フレームのアニメーションの前に遅れた
-- 位置を置く。追い付いたら元の速さへ返す。追い付いた時に残りが短ければ、終わりの予定（scheduleEnd）は遅れを見て引いた後なので、
-- ここで終わりの姿で止める。遅れが無い間は何も書かない。okurete は流し始めにもう遅れているか
local function okuraseru(
	track: AnimationTrack,
	token: number,
	segment: Motions.Segment,
	options: Options,
	clock: () -> number,
	speed: number,
	okurete: boolean
)
	if not options.zure or options.hold ~= true then
		return
	end
	local target = holdPosition(track, segment)
	local kaiteiru = okurete
	local connection: RBXScriptConnection
	connection = RunService.PreAnimation:Connect(function(dt: number)
		if plays[track] ~= token or owatta[track] == token or not track.IsPlaying then
			okureteiru[track] = nil
			connection:Disconnect()
			return
		end
		local elapsed = clock()
		local position, hayasa = okureOf(segment, options, elapsed, dt, target)
		okureteiru[track] = if position then true else nil
		if position then
			kaiteiru = true
			track.TimePosition = position
			track:AdjustSpeed(hayasa)
		elseif kaiteiru then
			kaiteiru = false
			local moto = math.min(Motions.segmentPosition(segment, elapsed), target)
			if target - moto <= speed * (EARLY + dt) then
				owatta[track] = token
				track:AdjustSpeed(0)
				track.TimePosition = target
			else
				-- 追い付いたコマも dt ぶん先へ進むので、重いコマなら、進みすぎる分だけ手前に置く
				track.TimePosition = math.max(moto - speed * math.max(dt - SAKI_JOGEN, 0), segment.start)
				track:AdjustSpeed(speed)
			end
		end
	end)
end

-- 折れ線の区間（segment.knots）を、行動の開始からの経過 clock() で流す。最後の区切りに入るまで、毎フレームの
-- アニメーションの前に位置を置き直し、次のフレームの位置へ着く速さにする（Motions.segmentStep）。
-- 最後の区切りに入ったら、その区切りの速さのまま区間の終わりの予定を入れる。流し直しか止めたら、毎フレームの置き直しをやめる
local function follow(
	track: AnimationTrack,
	token: number,
	segment: Motions.Segment,
	options: Options,
	clock: () -> number
)
	local done = false
	local connection: RBXScriptConnection? = nil
	local function step(dt: number)
		if done then
			return
		end
		if plays[track] ~= token or not track.IsPlaying then
			done = true
		else
			local elapsed = clock()
			local position, speed, last = Motions.segmentStep(segment, elapsed, dt)
			local okure, okureHayasa = okureOf(segment, options, elapsed, dt, holdPosition(track, segment))
			track.TimePosition = okure or position
			track:AdjustSpeed(if okure then okureHayasa else speed)
			okureteiru[track] = if okure then true else nil
			if last then
				done = true
				scheduleEnd(track, token, segment, options, speed, position)
				okuraseru(track, token, segment, options, clock, speed, okure ~= nil)
			end
		end
		if done and connection then
			connection:Disconnect()
		end
	end
	step(FIRST_FRAME)
	if not done then
		connection = RunService.PreAnimation:Connect(step)
	end
end

-- 折れ線の区間（segment.knots）を、節の時刻ごとに速さを変えて流す（サーバーの個体の型。#143）。位置は流し始めに1回だけ置き、
-- 節の時刻で置き直さない（予定が1フレーム遅れても戻らない。遅れはそのフレームの分だけ残る）。最後の区切りに入ったら、
-- その速さのまま区間の終わりの予定を入れる。流し直しか止めたら、次の予定はやめる
local function followSpeeds(
	track: AnimationTrack,
	token: number,
	segment: Motions.Segment,
	options: Options,
	clock: () -> number
)
	track.TimePosition = Motions.segmentPosition(segment, clock())
	local function piece()
		if plays[track] ~= token or not track.IsPlaying then
			return
		end
		local elapsed = clock()
		local speed, nextAt = Motions.segmentPiece(segment, elapsed)
		track:AdjustSpeed(speed)
		if nextAt then
			task.delay(nextAt - elapsed, piece)
		else
			scheduleEnd(track, token, segment, options, speed)
		end
	end
	piece()
end

-- 今のトラックの長さで区間と速さを決め、流す位置と終わりの予定を入れる。長さが分からなければ等速のまま待つ
local function apply(track: AnimationTrack, token: number, options: Options, playedAt: number)
	if plays[track] ~= token or not track.IsPlaying then
		return
	end
	local looped = options.looped == true
	local segment =
		Motions.segmentOf(options.source, track.Length, options.duration, if looped then nil else options.times)
	track:AdjustSpeed(segment.speed)
	if track.Length <= 0 then
		return
	end
	local function clock(): number
		return if looped then 0 else (options.elapsed or 0) + (os.clock() - playedAt)
	end
	if segment.knots then
		if RunService:IsServer() then
			followSpeeds(track, token, segment, options, clock)
		else
			follow(track, token, segment, options, clock)
		end
		return
	end
	local elapsed = clock()
	local hold = options.hold == true and not looped
	if not segment.whole or elapsed > 0 then
		local position = Motions.segmentPosition(segment, elapsed)
		-- 終わりを過ぎた経過を渡されたら、止める位置から始める
		track.TimePosition = if hold then math.min(position, holdPosition(track, segment)) else position
	end
	if not segment.whole or hold then
		scheduleEnd(track, token, segment, options, segment.speed)
	end
	if hold then
		okuraseru(track, token, segment, options, clock, segment.speed, false)
	end
end

-- 行動が替わったトラックを fade 秒で消す。当たりの止めの遅れを追い付かせている最中は、速めた動きのまま消すと終わりを過ぎて頭の姿まで
-- 進むので、今の姿で止めてから消す
function MotionPlayer.tomeru(track: AnimationTrack, fade: number)
	if okureteiru[track] then
		okureteiru[track] = nil
		track:AdjustSpeed(0)
	end
	track:Stop(fade)
end

-- トラック track を、区間と行動の長さに合わせて流す（options）。トラックの Priority は呼び出し側で決めておく
function MotionPlayer.play(track: AnimationTrack, options: Options)
	okureteiru[track] = nil
	local token = (plays[track] or 0) + 1
	plays[track] = token
	-- 終わりの姿で残すトラックは、止める位置の前に終わりに着いても止まって姿が戻らないよう、くり返しにしておく
	-- （止める位置で速さを 0 にするので、くり返しはしない）
	track.Looped = options.looped == true or options.hold == true
	track:Play(options.fade)
	local playedAt = os.clock()
	apply(track, token, options, playedAt)
	if track.Length <= 0 then
		task.spawn(function()
			local waited = 0
			while track.Length <= 0 and waited < LENGTH_WAIT and plays[track] == token do
				waited += task.wait()
			end
			if track.Length > 0 then
				apply(track, token, options, playedAt)
			end
		end)
	end
end

return MotionPlayer
