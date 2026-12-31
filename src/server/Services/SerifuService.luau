--!strict
-- 戦闘中の台詞を出す。話者のキャラクター ID・表情・台詞 ID・話者の名前・話者の軍を Remotes.PlaySerifu で送り、
-- クライアントが ReplicatedStorage.Shared.Serifu から文を引いて画面の端に出す。
-- 話者の名前は、話者が今の戦場の上忍か首領なら、話者の欄の名前（首領も名前だけの「ハヤテ」。#515。
-- Serifu.speakerNameOf。#119 の PM判断 10/21 21:18）にする。キャラクター ID はそのまま送る（顔グラフィックを引くため）。
-- プレイヤーが使うキャラクターは上忍と首領の顔ぶれに入らないので、表示名のまま。台詞の文は変えない。
-- 人ごとに言語が違うので、名前は文でなく名前の符号（Serifu.speakerFugoOf。Moji.fugo）で送り、クライアントが今の言語の
-- 名前に組む（#393。Remote の欄は今までと同じ 4 つ目の文字列）。台詞の文も、台詞 ID からクライアントが今の言語の表で引く
-- 戦況に合わせて台詞を出す処理（SenkyoSerifuService）は、出撃メンバーにだけ送る（ロビーで待っている人には出さない）。
-- 窓口の PlaySerifu は全員に送る。
-- 戦況の台詞と討ち取りの台詞（UchitoriService）は戦闘のフェーズの間だけ送る。クライアント（SerifuController）は、戦闘の
-- フェーズを離れたら出している台詞と順番待ちを捨てる（#125 の PM判断 2026-10-29 朝）。窓口の PlaySerifu はフェーズを
-- 問わず送り、戦闘中に出したものは戦闘を離れたときに一緒に捨てられ、戦闘の外で出したものはそのまま出る
-- 出撃メンバーへ送る台詞と目標の指示（players を渡した呼び出し）は、出撃の幕開け（#358。StageService.makuakeMatsu。出撃
-- メンバーの誰かの画面が戦場を映し始めたか、上限の秒）の前に頼まれたら、済むのを待って、頼まれた順のまま送る。開始の行を
-- 送り始める処理（SenkyoSerifuService）が先に待っているので、開始の行 → 待っていた行（最初の段の目標など）の順は、待たない
-- ときと変わらない。待っている間にフェーズが変わった行（決着・ロビー）は送らない。幕開けが済んだ後（戦闘中の再出撃・途中参加の
-- 後も）はその場で送る。窓口の PlaySerifu（全員へ）は待たない
-- 台詞 ID は Serifu.luau の表の ID のほか、イベントシーンの台本の行（「シーン ID.台本の ID」。開始の会話を戦闘の画面で流す
-- 出撃。#87）も送れる。文は ReplicatedStorage.Shared.KaishiKaiwa の textOf がどちらからも引く（クライアントも同じ）

-- 目標の指示（#184 の PM判断 2026-11-11。ReplicatedStorage.Shared.Mokuhyo の表の ID。文は Serifu.luau）も同じ Remote で送る
-- （MokuhyoService）。クライアントは届いた時に目標の音を鳴らし（#314。MokuhyoKanri.todoita）、文字は台詞の順番待ちの末尾に
-- 並べて、会話の枠には出さずに知らせの並び・ミニマップで出す
--
-- 台詞の並び（#369。ReplicatedStorage.Shared.SerifuNarabi。行ごとに話者・表情・ID と起点からの秒）を秒どおりに送るのは
-- okuruNarabi の 1 か所（倒せない強敵の現れ・去り・倒せるようになった時の KyotekiService と、決着の締めに続ける行の
-- KetchakuService）。話者が話せるか（戦場の将で撃破中か、まだ着いていないか）も、送る時にここで確かめる

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local KaishiKaiwa = require(ReplicatedStorage.Shared.KaishiKaiwa)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local Serifu = require(ReplicatedStorage.Shared.Serifu)
local SerifuNarabi = require(ReplicatedStorage.Shared.SerifuNarabi)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local JoninService = require(script.Parent.JoninService)
local StageService = require(script.Parent.StageService)

local SerifuService = {}

local remote: RemoteEvent

-- プレイヤーの軍（出撃中のキャラクターの台詞の話者の色に使う）
local PLAYER_GUN: Gun.Gun = "Mikatagun"

-- 話者の軍（クライアントが足元の帯の話者の名前の色に使う。#182 の PM判断 2026-11-28）。戦場の上忍と首領はその軍、
-- 付いてくる人物（上忍と首領でない将）も同じ入口から味方軍（#216 の PM判断 2026-12-01。JoninService.gunOf）、
-- プレイヤーが使っているキャラクターは味方軍、ほか（戦場にいない NPC）は分からないので nil。順は Jonin.gunJunOf
-- 話者の名前の符号（Remotes.PlaySerifu の 4 つ目）。今の戦場の上忍か首領は話者の欄の名前（Characters.washaFugoOf。
-- 日本語は戦場の名前、英語の首領は名前だけ。#393）、ほかはキャラクターの名前
local function nameFugoOf(characterId: string): string
	-- 戦場を離れている将（#668）も、離れる前と同じ名前で話す
	local jonin = JoninService.get(characterId) or JoninService.hanareta[characterId]
	return Serifu.speakerFugoOf(
		characterId,
		if jonin then Characters.washaFugoOf(jonin.id, jonin.gun, jonin.shuryo) else nil
	)
end

local function gunOf(characterId: string): Gun.Gun?
	local playerGun: Gun.Gun? = nil
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("CharacterId") == characterId then
			playerGun = PLAYER_GUN
			break
		end
	end
	return JoninService.gunOf(characterId, playerGun)
end

-- 台詞を出す。players を渡すとその人たちにだけ、省くと全員に送る。表情か台詞 ID が正しくなければ警告を出して false。
-- players を渡した呼び出しは、出撃の幕開け（#358）の前なら、済むのを待って頼まれた順に送る（受け付けたら true）。
-- byo は、戦闘の画面でこの台詞を出しておく秒（#365。省くと今までどおり文の長さと待ちの数で決まる。Serifu.battleTime。
-- 続けて送る台詞の間隔に合わせて次へ送らせたい時に渡す）。0 以下か数でなければ警告を出して false
function SerifuService.play(
	characterId: string,
	hyojo: RemoteSchema.Hyojo,
	serifuId: string,
	players: { Player }?,
	byo: number?,
	fuzaiGun: Gun.Gun?
): boolean
	if not RemoteSchema.isId(characterId) then
		warn(`SerifuService: 話者のキャラクター ID が正しくない（{tostring(characterId)}）`)
		return false
	end
	if not table.find(RemoteSchema.hyojo, hyojo) then
		warn(`SerifuService: 表情 {tostring(hyojo)} は無い`)
		return false
	end
	if not KaishiKaiwa.textOf(serifuId) then
		warn(
			`SerifuService: 台詞 {tostring(serifuId)} は Serifu.luau の表にもイベントシーンの台本にも無い`
		)
		return false
	end
	if byo ~= nil and not Serifu.isDashiByo(byo) then
		warn(`SerifuService: 出しておく秒 {tostring(byo)} が正しくない`)
		return false
	end
	local name = nameFugoOf(characterId)
	local gun = gunOf(characterId) or fuzaiGun
	if players then
		local phase = StageService.getPhase()
		StageService.makuakeMatsu(function()
			-- 待っている間にフェーズが変わった行は送らない（その場で送るときは、いつも同じフェーズ）
			if StageService.getPhase() ~= phase then
				return
			end
			for _, player in players do
				if player.Parent then
					remote:FireClient(player, characterId, hyojo, serifuId, name, gun, byo)
				end
			end
		end)
	else
		remote:FireAllClients(characterId, hyojo, serifuId, name, gun, byo)
	end
	return true
end

-- 話者 speaker の今の様子（SerifuNarabi.Yosu）。戦場の上忍・首領でなく、まだ着いていない将でもなければ nil（話せる）。
-- 撃破中は、一時退避の間も最終離脱の後も体力 0 のまま（再起で戻る）
local function yosuOf(speaker: string): SerifuNarabi.Yosu?
	local jonin = JoninService.get(speaker)
	local machi = JoninService.isTochakuMachi(speaker)
	if not jonin and not machi then
		return nil
	end
	return { gekiha = jonin ~= nil and Jonin.isDefeated(jonin), tochakuMachi = machi }
end

-- 並びの行ごとの結果。Okutta は送った、Tobashita は話者が話せず飛ばした（理由つき）、Shippai は送れなかった（警告を見る）、
-- Yameta は起点のフェーズ・出撃でなくなったので送らなかった
export type NarabiKekka = "Okutta" | "Tobashita" | "Shippai" | "Yameta"
-- tsuzukuKa は、呼ぶ側の確かめ（同じ出撃・同じ決着のままか。省くとフェーズだけ見る）。kekka は行ごとの結果を知らせる（記録用）。
-- taoretemo は撃破中の話者にも話させる（決着の締め。倒れた首領が正気に戻って話す。到着待ちは飛ばす）
export type NarabiOptions = {
	tsuzukuKa: (() -> boolean)?,
	kekka: ((gyo: SerifuNarabi.Gyo, kekka: NarabiKekka, riyu: SerifuNarabi.Riyu?) -> ())?,
	taoretemo: boolean?,
}

-- 台詞の並び narabi（#369）を、行ごとの秒（呼んだ時からの at）に出撃メンバーへ送る。
-- - 行を送る時に話者の様子を引き（yosuOf）、話せなければその行だけ飛ばす。ほかの行の秒は変えない（SerifuNarabi.handanOf）
-- - 呼んだ時とフェーズが変わったか、tsuzukuKa が false を返したら、残りの行は送らない（決着・ロビー・次の出撃）
-- - 秒 0 以下の行は、この呼び出しの中で送る（呼ぶ側が続けて将を幻として消しても、その前に話者の様子を見て送る）。ほかの行は
--   秒の順に 1 つのスレッドで、呼んだ時からの秒に送る
function SerifuService.okuruNarabi(narabi: SerifuNarabi.Narabi, options: NarabiOptions?)
	local opts: NarabiOptions = options or {}
	local phase = StageService.getPhase()
	local hajime = os.clock()
	local jun = SerifuNarabi.junOf(narabi)
	local function shiraseru(gyo: SerifuNarabi.Gyo, kekka: NarabiKekka, riyu: SerifuNarabi.Riyu?)
		local kekkaOf = opts.kekka
		if kekkaOf then
			kekkaOf(gyo, kekka, riyu)
		end
	end
	-- i 行目を送る。残りを送らないことになったら false
	local function okuru(i: number): boolean
		local gyo = jun[i]
		local tsuzukuKa = opts.tsuzukuKa
		local tsuzuku = StageService.getPhase() == phase and (tsuzukuKa == nil or tsuzukuKa())
		local handan, riyu = SerifuNarabi.handanOf(yosuOf(gyo.speaker), tsuzuku, opts.taoretemo)
		if handan == "Yameru" then
			for j = i, #jun do
				shiraseru(jun[j], "Yameta", nil)
			end
			return false
		end
		if handan == "Tobasu" then
			shiraseru(gyo, "Tobashita", riyu)
		else
			local okutta = SerifuService.play(gyo.speaker, gyo.hyojo, gyo.id, StageService.getMembers(), nil, gyo.gun)
			shiraseru(gyo, if okutta then "Okutta" else "Shippai", nil)
		end
		return true
	end
	local i = 1
	while i <= #jun and SerifuNarabi.atOf(jun[i]) <= 0 do
		if not okuru(i) then
			return
		end
		i += 1
	end
	if i > #jun then
		return
	end
	task.spawn(function()
		for j = i, #jun do
			local machi = hajime + SerifuNarabi.atOf(jun[j]) - os.clock()
			if machi > 0 then
				task.wait(machi)
			end
			if not okuru(j) then
				return
			end
		end
	end)
end

local function registerDebugCommands()
	DebugCommand.register(
		"PlaySerifu",
		`<キャラクター ID> <{table.concat(RemoteSchema.hyojo, "|")}> <台詞 ID> [出しておく秒]`,
		"戦闘中の台詞を全員の画面の端に出す（台詞 ID は Serifu.luau の表の ID。ShikenTsujo・ShikenTanshuku・ShikenNagai など）。"
			.. "出しておく秒（#365）を渡すと、文の長さと待ちの数によらずその秒で次へ送る",
		function(characterId, hyojo, serifuId, dashiByo)
			-- 窓口の引数は文字列で届くので、出しておく秒は数にして渡す
			if
				not SerifuService.play(characterId, hyojo, serifuId, nil, if dashiByo then tonumber(dashiByo) else nil)
			then
				return "台詞を出せなかった（警告を見る）"
			end
			local jonin = JoninService.get(characterId)
			local name = Serifu.speakerNameOf(characterId, if jonin then jonin.displayName else nil)
			local byo = Serifu.battleTime(
				KaishiKaiwa.textOf(serifuId) :: string,
				nil,
				nil,
				if dashiByo then tonumber(dashiByo) else nil
			)
			return `{characterId}（{name}）の台詞 {serifuId} を全員に出した（待ちが無ければ {byo} 秒）`
		end
	)
	-- 会話窓と戦闘中の台詞を見せておく時間を、今の値と延ばす前の値で切り替えて読み比べる（#184 の PM判断（1）。workspace の
	-- Attribute。クライアントは SerifuController が読む。値は Config.luau の Serifu 節と、その Mae）
	DebugCommand.register(
		"SetSerifuJikan",
		`[{table.concat(Serifu.jikanNames, "|")}]`,
		"会話窓と戦闘中の台詞を見せておく時間を、今の値（Ima）か延ばす前の値（Mae）にする。省くと今の値を返す",
		function(name)
			if name ~= nil then
				if not table.find(Serifu.jikanNames, name) then
					error(`Ima か Mae で指定する（{tostring(name)}）`, 0)
				end
				workspace:SetAttribute(Serifu.JIKAN_ATTRIBUTE, if name == "Mae" then "Mae" else nil)
			end
			local ima = Serifu.kirikae(workspace:GetAttribute(Serifu.JIKAN_ATTRIBUTE))
			local j = Serifu.jikanOf()
			return `{Serifu.JIKAN_ATTRIBUTE} は {ima}（会話窓は全文の後 {j.HoldTime} 秒 + 1字 {j.HoldPerChar} 秒。戦闘中は {j.BattleTime} 秒、`
				.. `{j.BattleKijunMoji} 字を超えた1字 {j.BattlePerChar} 秒、上限 {j.BattleTimeMax} 秒、待ち {j.BattleIsogiMachi} 本以上は `
				.. `{j.BattleIsogiTime} 秒。次の台詞と次のシーンから）`
		end
	)
end

function SerifuService.start()
	remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PlaySerifu") :: RemoteEvent
	registerDebugCommands()
end

return SerifuService
