--!strict
-- 総攻撃（本人の依頼 2026-12-19「形勢が完全に悪くなったら向こうが総攻撃してくるようにしたい」「狙いは負けの後押し」）。
-- 相手の軍の形勢が悪いままの時間が続いたら、対象の軍の首領を除く将の部隊を、相手の本陣へ拠点を落としながら攻め上がらせる。
-- 一度始まったら、その出撃の間は終わらない。判定は ReplicatedStorage.Shared.Sokogeki、数値は Config.luau の Sokogeki 節。
--
-- - 対象のステージと軍は Config の Sokogeki 節の Taisho から引く（表に無いステージは何もしない）
-- - 戦闘のフェーズの間、CheckInterval ごとに相手の軍の総兵力（画面上部の帯と同じ数。GundanService の Attribute）と軍全体の
--   士気（ShikiService）を読んで判定する
-- - 始めると決まったら、先に首領の一言を出す（maebure の合図。行は SenkyoSerifu.luau の Sokogeki のきっかけ）。その
--   SerifuMachi 秒後に始める（本人 2026-12-19「総攻撃する前に、各ステージの首領から一言欲しい」）
-- - 始まったら HoshinService.setSokogeki で方針の入力を読み替えさせ、workspace の Attribute（Sokogeki.ATTRIBUTE）に総攻撃を
--   かけている軍を書く（クライアントが足元の帯の札を出す）。部隊を直接は動かさない。本陣の耐久は、着いた部隊がふだんの
--   決まりで減らす（秒で減らす式は足さない）
--
-- 窓口
-- - StartSokogeki で、条件を待たずに始める
-- - SetSokogeki on|off|stop で、判定をする・しないを切り替える。stop は始まった総攻撃を止めて数え直す（確認用）
-- - DumpSokogeki で、対象の軍・始まったか・相手の軍の総兵力と割合・士気・続いた秒を JSON で返す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Sokogeki = require(ReplicatedStorage.Shared.Sokogeki)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local GundanService = require(script.Parent.GundanService)
local HoshinService = require(script.Parent.HoshinService)
local ShikiService = require(script.Parent.ShikiService)
local StageService = require(script.Parent.StageService)

local SokogekiService = {}

-- 総攻撃を始めると決まった（gun は総攻撃をかける軍。攻め上がりと知らせの札は SerifuMachi 秒後）。SenkyoSerifuService が
-- 首領の一言を出す
local maebureEvent = Instance.new("BindableEvent")
SokogekiService.maebure = maebureEvent.Event :: RBXScriptSignal

-- 判定をするか（窓口の SetSokogeki で切り替える。サーバーを止めるまで続く）
local dasu = Config.Sokogeki.Dasu
-- この出撃で総攻撃をかける軍（対象のステージでなければ nil）
local taisho: Gun.Gun? = nil
local state = Sokogeki.shoki()
-- 始まった理由（確認用。Joken か Madoguchi）
local riyu: string? = nil
local maeAt = os.clock()
-- 首領の一言を出してから始めるまでの間か
local maebureChu = false
-- 出撃・止めるたびに進む番号（一言の後の待ちが、前の出撃や止めた後に始めないように）
local kai = 0

-- 相手の軍（総攻撃を受ける側）の今の様子
local function inputOf(gun: Gun.Gun): Sokogeki.Input
	local aite = Gun.opponentOf(gun)
	local heiryoku = workspace:GetAttribute(GundanService.SOHEIRYOKU_ATTRIBUTES[aite])
	return {
		heiryoku = if type(heiryoku) == "number" then heiryoku else 0,
		shiki = ShikiService.ofGun(aite),
	}
end

local function hajimeru(gun: Gun.Gun, naze: string)
	state.hatsudo = true
	maebureChu = false
	riyu = naze
	HoshinService.setSokogeki(gun, true)
	workspace:SetAttribute(Sokogeki.ATTRIBUTE, gun)
	local input = inputOf(gun)
	print(
		`[Sokogeki] hajimaru gun={gun} riyu={naze} heiryoku={input.heiryoku}/{state.saidai} shiki={input.shiki} tsuzuki={math.floor(
			state.tsuzuki
		)}`
	)
end

-- 首領の一言を先に出し、SerifuMachi 秒後に始める。待つ間に戦闘が終わったら始めない
local function maebure(gun: Gun.Gun, naze: string)
	state.hatsudo = true
	maebureChu = true
	kai += 1
	local ban = kai
	maebureEvent:Fire(gun)
	task.delay(Config.Sokogeki.SerifuMachi, function()
		if ban ~= kai or not maebureChu then
			return
		end
		maebureChu = false
		if StageService.getPhase() == "Battle" then
			hajimeru(gun, naze)
		end
	end)
end

local function tomeru()
	kai += 1
	maebureChu = false
	local gun = taisho
	if gun then
		HoshinService.setSokogeki(gun, false)
	end
	workspace:SetAttribute(Sokogeki.ATTRIBUTE, nil)
	local saidai = state.saidai
	state = Sokogeki.shoki()
	state.saidai = saidai
	riyu = nil
end

local function miru()
	local now = os.clock()
	local dt = now - maeAt
	maeAt = now
	local gun = taisho
	if not gun or not dasu or StageService.getPhase() ~= "Battle" then
		return
	end
	if Sokogeki.susumeru(state, inputOf(gun), dt) then
		maebure(gun, "Joken")
	end
end

local function onStarted(info: StageService.StartInfo)
	taisho = Sokogeki.taishoOf(info.stageId)
	state = Sokogeki.shoki()
	riyu = nil
	kai += 1
	maebureChu = false
	maeAt = os.clock()
	workspace:SetAttribute(Sokogeki.ATTRIBUTE, nil)
end

function SokogekiService.start()
	StageService.started:Connect(onStarted)
	task.spawn(function()
		while true do
			task.wait(Config.Sokogeki.CheckInterval)
			miru()
		end
	end)
	DebugCommand.register(
		"StartSokogeki",
		"",
		"総攻撃（Sokogeki）を、条件を待たずに始める（首領の一言の後、Config の Sokogeki 節の SerifuMachi 秒で攻め上がる）。"
			.. "対象のステージ（Sokogeki 節の Taisho）の戦闘の間だけ",
		function()
			local gun = taisho
			if not gun or StageService.getPhase() ~= "Battle" then
				return "対象のステージの戦闘の間ではない"
			end
			if state.hatsudo then
				return "もう始まっている"
			end
			maebure(gun, "Madoguchi")
			return `{gun} の総攻撃を始めた`
		end
	)
	DebugCommand.register(
		"SetSokogeki",
		"<on|off|stop>",
		"総攻撃の判定をする・しないを切り替える（off の間は条件を数えない。サーバーを止めるまで続く）。stop は始まった総攻撃を"
			.. "止めて、続いた秒を 0 から数え直す（確認用。ふだんは終わらない）",
		function(value)
			if value == "stop" then
				tomeru()
				return "総攻撃を止めた"
			end
			dasu = value == true or value == "on" or value == "true"
			return `総攻撃の判定: {if dasu then "する" else "しない"}`
		end
	)
	DebugCommand.register(
		"DumpSokogeki",
		"",
		"総攻撃の様子を JSON で返す。dasu は判定をするか、gun は総攻撃をかける軍（対象のステージでなければ無し）、hatsudo は"
			.. "始めると決まったか、mae は首領の一言から攻め上がりまでの待ちの間か、riyu は始まった理由（Joken・Madoguchi）、heiryoku・saidai・rate は相手の軍の総兵力と見たいちばん多い値と"
			.. "その割合、shiki は相手の軍の士気、warui は今の形勢が悪いか、tsuzuki は悪いままの秒",
		function()
			local gun = taisho
			local input = if gun then inputOf(gun) else nil
			return HttpService:JSONEncode({
				dasu = dasu,
				gun = gun,
				hatsudo = state.hatsudo,
				mae = maebureChu,
				riyu = riyu,
				heiryoku = if input then input.heiryoku else nil,
				saidai = state.saidai,
				rate = if input then math.round(Sokogeki.rateOf(state, input.heiryoku) * 1000) / 1000 else nil,
				shiki = if input then input.shiki else nil,
				warui = if input then Sokogeki.warui(state, input) else nil,
				tsuzuki = math.round(state.tsuzuki * 10) / 10,
				heiryokuRate = Config.Sokogeki.HeiryokuRate,
				shikiSakai = Config.Sokogeki.Shiki,
				tsuzuku = Config.Sokogeki.Tsuzuku,
			})
		end
	)
end

return SokogekiService
