--!strict
-- 援軍の門（#247 の PM判断 2026-12-03 20:15。伊賀3 の二の丸西・二の丸東）を戦場につなぐ。門の欄は配置の拠点の engunMon
-- （ReplicatedStorage.Shared.Haichi）、判断は Shared.EngunMon、数値は Config.luau の EngunMon 節。ステージ ID では分けない
-- （欄のあるステージだけ動く）。
--
-- - 出撃（StageService.started）で、配置（出撃した人数ぶんの加勢の上忍を足した配置）から門を引く。ロビーへ戻ったら手放す
-- - 戦闘のフェーズの間、Interval 秒ごとに門を 1 つずつ見る。門の拠点が開始時の軍のもので、欄の段の番か後で、送り先の拠点も
--   同じ軍のものなら、送り先の守備の部隊（拠点の補充を受ける部隊。KyotenService.hojuButaiOf）へ Heisu 人を足す。上限は
--   配置の兵数 × Jogen。帳簿は拠点の補充と同じ決まり（GundanService.kyotenHoju。拠点の兵は無償）
-- - 相手の軍が門の拠点を取ると（門を閉じると）その門は足さない。取り返されたら、また足す
-- - 欄に将 jonin（#406。伊賀4 のイチヤの伝令）のある門は、その将が戦場にいて倒れていない間だけ足す（JoninService で見る。
--   待つ部隊の将でまだ着いていない間・倒れた後は足さない）
-- - その将が持ち場を行き来する将（部隊の欄 ikiki。#452。IkikiService）なら、その門は Interval ごとには足さず、将が門の拠点に
--   着いた時（IkikiService.tsuita）に 1 回だけ TsukuHeisu 人を足す（上の決まりはそのまま。足さなかった時も記録に残す）
-- - 見せ方は足していない（ミニマップの拠点の印と札は今までどおり）
--
-- 窓口
-- - DumpEngunMon で、門ごとの今の持ち主・送り先・守備の部隊と兵数・上限・判断・足した合計・将が着いた時に足す門か・着いた回数と、
--   記録を JSON で返す

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local EngunMon = require(ReplicatedStorage.Shared.EngunMon)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local KaseiJonin = require(ReplicatedStorage.Shared.KaseiJonin)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local DankaiService = require(script.Parent.DankaiService)
local GundanService = require(script.Parent.GundanService)
local IkikiService = require(script.Parent.IkikiService)
local JoninService = require(script.Parent.JoninService)
local KyotenService = require(script.Parent.KyotenService)
local StageService = require(script.Parent.StageService)

local EngunMonService = {}

-- tsuku は将が着いた時の 1 回か（#452。そのときは足さなかった回も、判断 handan と一緒に残す）
type Kiroku = {
	at: number,
	mon: string,
	butai: string?,
	ryo: number,
	heisu: number?,
	tsuku: boolean?,
	handan: string?,
}

local stageId: string? = nil
local partySize: number? = nil
local monList: { EngunMon.Mon } = {}
local danIds: { string } = {}
-- 門の拠点 ID → 足した兵数の合計
local dashita: { [string]: number } = {}
-- 門の拠点 ID → 将が着いた回数（#452）
local tsukuKaisu: { [string]: number } = {}
local kiroku: { Kiroku } = {}
local battleAt: number? = nil

local function clear()
	stageId = nil
	partySize = nil
	table.clear(monList)
	table.clear(danIds)
	table.clear(dashita)
	table.clear(tsukuKaisu)
	table.clear(kiroku)
	battleAt = nil
end

-- 門 mon が、将が着いた時に足す門か（#452）
local function tsukuKa(mon: EngunMon.Mon): boolean
	return mon.jonin ~= nil and IkikiService.isIkiki(mon.jonin)
end

-- 門 mon の今の様子と、送り先の守備の部隊 ID
local function yosuOf(mon: EngunMon.Mon): (EngunMon.Yosu, string?)
	local monKyoten = KyotenService.get(mon.mon)
	local sakiKyoten = KyotenService.get(mon.saki)
	local butaiId = KyotenService.hojuButaiOf(mon.saki)
	local butai = if butaiId then ButaiService.get(butaiId) else nil
	local joninIru: boolean? = nil
	if mon.jonin then
		local jonin = JoninService.get(mon.jonin)
		joninIru = jonin ~= nil and not Jonin.isDefeated(jonin) and not JoninService.isTochakuMachi(mon.jonin)
	end
	return {
		hajimatta = EngunMon.hajimattaKa(danIds, DankaiService.imaOf(), mon.dan),
		joninIru = joninIru,
		monGun = if monKyoten then monKyoten.gun else nil,
		sakiGun = if sakiKyoten then sakiKyoten.gun else nil,
		heisu = if butai then butai.heisu else nil,
		moto = if butai and stageId then Haichi.heisuOf(stageId, butai.id, partySize) else nil,
	},
		if butai then butai.id else nil
end

local function susumeru()
	if #monList == 0 or StageService.getPhase() ~= "Battle" then
		return
	end
	if not battleAt then
		battleAt = os.clock()
	end
	for _, mon in monList do
		if tsukuKa(mon) then
			continue
		end
		local yosu, butaiId = yosuOf(mon)
		local ryo = EngunMon.ryoOf(mon, yosu)
		if ryo > 0 and butaiId then
			local moved = GundanService.kyotenHoju(butaiId, ryo)
			if moved > 0 then
				local heisu = ButaiService.changeHeisu(butaiId, moved) or 0
				dashita[mon.mon] = (dashita[mon.mon] or 0) + moved
				table.insert(kiroku, {
					at = math.round((os.clock() - (battleAt :: number)) * 10) / 10,
					mon = mon.mon,
					butai = butaiId,
					ryo = moved,
					heisu = heisu,
				})
			end
		end
	end
end

-- 将 joninId が拠点 kyotenId に着いた（#452。IkikiService.tsuita。at は戦闘からの秒）。その拠点の、その将の門を 1 回足す
local function onTsuita(joninId: string, kyotenId: string, at: number)
	if #monList == 0 or StageService.getPhase() ~= "Battle" then
		return
	end
	for _, mon in EngunMon.tsukuMonOf(monList, kyotenId, joninId) do
		tsukuKaisu[mon.mon] = (tsukuKaisu[mon.mon] or 0) + 1
		local yosu, butaiId = yosuOf(mon)
		local ryo = EngunMon.ryoOf(mon, yosu, nil, true)
		local moved = if ryo > 0 and butaiId then GundanService.kyotenHoju(butaiId, ryo) else 0
		local heisu = yosu.heisu
		if moved > 0 and butaiId then
			heisu = ButaiService.changeHeisu(butaiId, moved) or 0
			dashita[mon.mon] = (dashita[mon.mon] or 0) + moved
		end
		table.insert(kiroku, {
			at = at,
			mon = mon.mon,
			butai = butaiId,
			ryo = moved,
			heisu = heisu,
			tsuku = true,
			handan = EngunMon.handanOf(mon, yosu),
		})
	end
end

local function onStarted(info: StageService.StartInfo)
	clear()
	local haichi = KaseiJonin.haichiOfStage(info.stageId, info.partySize, nil, info.kawari)
	local list = EngunMon.listOf(haichi)
	if #list == 0 then
		return
	end
	stageId = info.stageId
	partySize = info.partySize
	monList = list
	local teigi = Dankai.get(info.stageId)
	for _, dan in if teigi then teigi.dan else {} do
		table.insert(danIds, dan.id)
	end
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpEngunMon",
		"",
		"援軍の門（#247）ごとの、門の拠点 mon・今の持ち主 monGun・送り先 saki と持ち主 sakiGun・送り先の守備の部隊 butai と"
			.. "兵数 heisu・上限 jogen・補充を運ぶ将 jonin とその将が戦場にいて倒れていないか joninIru（#406）・"
			.. "判断 handan（Mae・Inai・Tojita・SakiNashi・Ippai・Dasu）・足した合計 dashita・将が着いた時に足す門か tsuku と"
			.. "着いた回数 tsukuKaisu（#452）と、記録 kiroku（足した回。着いた時の回 tsuku は足さなかった回も handan と残す）を JSON で返す",
		function()
			local list = {}
			for _, mon in monList do
				local yosu, butaiId = yosuOf(mon)
				table.insert(list, {
					mon = mon.mon,
					gun = mon.gun,
					dan = mon.dan,
					saki = mon.saki,
					jonin = mon.jonin,
					joninIru = yosu.joninIru,
					hajimatta = yosu.hajimatta,
					monGun = yosu.monGun,
					sakiGun = yosu.sakiGun,
					butai = butaiId,
					heisu = yosu.heisu,
					jogen = if yosu.moto then EngunMon.jogenOf(yosu.moto) else nil,
					handan = EngunMon.handanOf(mon, yosu),
					dashita = dashita[mon.mon] or 0,
					tsuku = tsukuKa(mon),
					tsukuKaisu = tsukuKaisu[mon.mon] or 0,
				})
			end
			return HttpService:JSONEncode({
				stage = stageId or StageService.getStage(),
				ima = DankaiService.imaOf(),
				mon = list,
				kiroku = kiroku,
			})
		end
	)
end

function EngunMonService.start()
	registerDebugCommands()
	StageService.started:Connect(onStarted)
	IkikiService.tsuita:Connect(onTsuita)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Config.EngunMon.Interval)
			-- 1 回の失敗で、門を見る繰り返しを止めない
			local ok, problem = pcall(susumeru)
			if not ok then
				warn(`[EngunMon] 援軍の門を進めるのに失敗した: {problem}`)
			end
		end
	end)
end

return EngunMonService
