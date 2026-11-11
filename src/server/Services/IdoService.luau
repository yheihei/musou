--!strict
-- 出撃と帰還でサーバーを移る（#185 の案2、#187）。計算は ReplicatedStorage.Shared.ShutsugekiIdo、数値は Config の Ido 節。
--
-- - ロビーのサーバーは、経路の旗（Config.Ido.Yukou。窓口の SetYoyakuIdo で上書き）が有効なら、1人の出撃を同じ Place の
--   予約サーバーへ送る。選択（ステージ・キャラクター・秘計）は出撃の切符にして TeleportData に載せる
-- - 着いたサーバー（戦闘のサーバー）は切符を読み、記録の読み込みを待ちながら、今の選択の決まり（SelectionService）を通して
--   選び直し、同じサーバーの中で出撃する。期限までに通らなければ切符を捨て、今のロビーの画面に任せる
-- - 戦闘のサーバーでの「ロビーへ戻る」は、帰還の切符を持たせて公開サーバーへ送る。リトライは今までどおり同じサーバーの中
-- - 移動が失敗したら、出撃も帰還も同じサーバーの中の今までの動きへ落とす（呼び出しの例外、TeleportInitFailed のやり直しを
--   使い切ったとき、送ってから IdoKigen 秒たっても残っているとき）
-- - 戦闘のサーバーかどうかは、本番は予約サーバーの印で起動のときに決める。Studio のテストは PrivateServerId がいつも空なので、
--   最初に入った人が出撃の切符を持っているかで決める。本番の公開サーバーは切符を読まない（切符はクライアントが作り変えられる）
-- - 戦闘のサーバーかどうかは workspace の Attribute（ShutsugekiIdo.SENTO_ATTRIBUTE）にも置く。切符からの出撃の進みも
--   Attribute（TOCHAKU_ATTRIBUTE）に置き、クライアント（IdoClient）が覆いを外すのに使う
-- - 複数人の移動、保存と読み込みの重なり、複数の組は扱わない（#185 の分割案）

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage.Shared.Config)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local PartyService = require(script.Parent.PartyService)
local SelectionService = require(script.Parent.SelectionService)
local StageService = require(script.Parent.StageService)

local IdoService = {}

-- 送っている最中の1回分。メンバーの誰かが残っている間だけ持つ
type Okuri = {
	members: { Player },
	options: TeleportOptions,
	placeId: number,
	-- 同じサーバーの中の今までの動きへ落とす
	otosu: () -> (),
	-- TeleportInitFailed でやり直した回数
	kaisu: number,
	-- 終わったか（全員が出たか、落としたか）
	owari: boolean,
}

-- 着いたサーバーの、切符からの出撃の進み
type Tochaku = {
	kippu: ShutsugekiIdo.Kippu,
	-- 最初の人が着いた時刻（os.clock）
	hajime: number,
	-- Machi は選び直しの途中、Hajimeta は出撃した、Akirameta は期限切れ、Yameta は先にロビー以外のフェーズになっていた
	jotai: "Machi" | "Hajimeta" | "Akirameta" | "Yameta",
	-- 最後に断られた理由
	kyohi: string?,
}

-- 戦闘のサーバーか
local sento = false
-- Studio で、最初に入った人から戦闘のサーバーかを決めたか
local kimatta = false
-- 窓口で上書きした経路の旗。nil なら Config のまま
local yukouOverride: boolean? = nil
-- 窓口で上書きした出撃の送り先の PlaceId（失敗の確認用）。nil なら今の Place
local sakiOverride: number? = nil
-- 送っている最中の人（UserId から）
local idoChu: { [number]: Okuri } = {}
-- 同じサーバーの中の動きへ落とした回数と、最後の理由
local otoshita = 0
local otoshitaRiyu: string? = nil
-- 送った回数（出撃と帰還）
local okutta = 0
local tochaku: Tochaku? = nil
-- 入ったときに読んだ切符の種類（UserId から。確認用）
local kippuShurui: { [number]: string } = {}

local function setSento(value: boolean)
	sento = value
	workspace:SetAttribute(ShutsugekiIdo.SENTO_ATTRIBUTE, value)
end

-- 戦闘のサーバーか
function IdoService.isSento(): boolean
	return sento
end

local function yukou(): boolean
	return if yukouOverride ~= nil then yukouOverride else Config.Ido.Yukou
end

-- 送るのをやめて、同じサーバーの中の今までの動きへ落とす
local function otosu(okuri: Okuri, riyu: string)
	if okuri.owari then
		return
	end
	okuri.owari = true
	for _, member in okuri.members do
		if idoChu[member.UserId] == okuri then
			idoChu[member.UserId] = nil
		end
	end
	otoshita += 1
	otoshitaRiyu = riyu
	warn(`IdoService: 移動できなかったので、同じサーバーの中で続ける（{riyu}）`)
	okuri.otosu()
end

local function teleport(okuri: Okuri, players: { Player })
	local ok, message = pcall(function()
		TeleportService:TeleportAsync(okuri.placeId, players, okuri.options)
	end)
	if not ok then
		otosu(okuri, `TeleportAsync: {tostring(message)}`)
	end
end

-- members を options の先へ送る。失敗したら otosuFn を呼ぶ
local function okuru(members: { Player }, placeId: number, options: TeleportOptions, otosuFn: () -> ())
	local okuri: Okuri = {
		members = members,
		options = options,
		placeId = placeId,
		otosu = otosuFn,
		kaisu = 0,
		owari = false,
	}
	for _, member in members do
		idoChu[member.UserId] = okuri
	end
	okutta += 1
	task.spawn(function()
		teleport(okuri, members)
		-- 呼び出しが成功しても、知らせなしに残ることがある。期限が来ても残っていたら落とす
		task.wait(Config.Ido.IdoKigen)
		otosu(okuri, "IdoKigen")
	end)
end

local function isIdoChu(members: { Player }): boolean
	for _, member in members do
		if idoChu[member.UserId] then
			return true
		end
	end
	return false
end

-- 出撃を予約サーバーへ送る。送ったら（送っている最中も）true、同じサーバーで始めるなら false
local function okuruShutsugeki(_player: Player, members: { Player }, stageId: string, koko: () -> ()): boolean
	if isIdoChu(members) then
		return true
	end
	if not ShutsugekiIdo.okuruBeki(yukou(), sento, #members) then
		return false
	end
	local list: { ShutsugekiIdo.Member } = {}
	for _, member in members do
		table.insert(list, {
			id = member.UserId,
			chara = SelectionService.getCharacter(member),
			hikei = SelectionService.getHikei(member),
		})
	end
	local options = Instance.new("TeleportOptions")
	-- 予約サーバーの ID はサーバーで作る。新しい ID の最初の移動でサーバーができる
	options.ReservedServerId = HttpService:GenerateGUID(false)
	options:SetTeleportData(ShutsugekiIdo.shutsugekiKippu(stageId, list) :: any)
	okuru(members, sakiOverride or game.PlaceId, options, koko)
	return true
end

-- 戦闘のサーバーから公開サーバーへ帰す。送ったら（送っている最中も）true、同じサーバーのロビーへ戻すなら false
local function okuruKikan(_player: Player, members: { Player }, koko: () -> ()): boolean
	if isIdoChu(members) then
		return true
	end
	if not sento or #members == 0 then
		return false
	end
	local options = Instance.new("TeleportOptions")
	options:SetTeleportData(ShutsugekiIdo.kikanKippu() :: any)
	okuru(members, game.PlaceId, options, koko)
	return true
end

local function onTeleportInitFailed(player: Player, result: Enum.TeleportResult, message: string)
	local okuri = idoChu[player.UserId]
	if not okuri or okuri.owari then
		return
	end
	if not ShutsugekiIdo.yarinaosu(okuri.kaisu) then
		otosu(okuri, `TeleportInitFailed: {result.Name} {message}`)
		return
	end
	okuri.kaisu += 1
	task.wait(Config.Ido.YarinaoshiMachi)
	if okuri.owari or player.Parent == nil then
		return
	end
	teleport(okuri, { player })
end

-- 切符のメンバーのうち、着いていて、待機中でない人（切符の順）
local function tsuitaMembers(kippu: ShutsugekiIdo.Kippu): { Player }
	local result = {}
	for _, member in kippu.members or {} do
		local player = Players:GetPlayerByUserId(member.id)
		if player and PartyService.isMember(member.id) and not PartyService.isWaiting(player) then
			table.insert(result, player)
		end
	end
	return result
end

-- 切符のとおりに選び直して出撃する。通ったら nil、断られたら理由を返す。選択の決まりは飛ばさない
local function erabu(kippu: ShutsugekiIdo.Kippu, tsuita: { Player }): SelectionRules.Reject?
	local leader = PartyService.getLeader()
	if not leader then
		return "NotLeader"
	end
	if SelectionService.getStage() ~= kippu.stage then
		local reject = SelectionService.selectStage(leader, kippu.stage :: string)
		if reject then
			return reject
		end
	end
	for _, player in tsuita do
		local member = ShutsugekiIdo.memberOf(kippu, player.UserId) :: ShutsugekiIdo.Member
		if member.chara and SelectionService.getCharacter(player) ~= member.chara then
			local reject = SelectionService.selectCharacter(player, member.chara)
			if reject then
				return reject
			end
		end
		local mine = SelectionService.getHikei(player)
		for _, id in member.hikei do
			if not table.find(mine, id) then
				local reject = SelectionService.selectHikei(player, id, true)
				if reject then
					return reject
				end
			end
		end
	end
	return StageService.shutsugeki(leader, nil, nil, true)
end

local function setJotai(current: Tochaku, jotai: "Machi" | "Hajimeta" | "Akirameta" | "Yameta")
	current.jotai = jotai
	workspace:SetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE, jotai)
end

-- 着いたサーバーで、切符のメンバーを待ち、選び直して出撃する
local function runTochaku(current: Tochaku)
	while true do
		if PartyService.getPhase() ~= "Lobby" then
			setJotai(current, "Yameta")
			return
		end
		local keika = os.clock() - current.hajime
		local tsuita = tsuitaMembers(current.kippu)
		local handan = ShutsugekiIdo.tochaku(#(current.kippu.members or {}), #tsuita, keika)
		if handan == "Akirameru" then
			setJotai(current, "Akirameta")
			return
		end
		if handan == "Hajimeru" then
			local reject = erabu(current.kippu, tsuita)
			if not reject then
				setJotai(current, "Hajimeta")
				return
			end
			current.kyohi = reject
			if not ShutsugekiIdo.erabinaosu(keika) then
				setJotai(current, "Akirameta")
				warn(
					`IdoService: 切符のとおりに出撃できなかった（{reject}）。ロビーの画面に任せる`
				)
				return
			end
		end
		task.wait(Config.Ido.ErabiMachi)
	end
end

-- 入った人の切符。同じ体験から来たときだけ読む
local function kippuOf(player: Player): ShutsugekiIdo.Kippu?
	local data = player:GetJoinData()
	if data.SourceGameId ~= game.GameId then
		return nil
	end
	return ShutsugekiIdo.yomu(data.TeleportData)
end

local function onPlayerAdded(player: Player)
	local isStudio = RunService:IsStudio()
	if not isStudio and not sento then
		-- 本番の公開サーバーは切符を読まない
		return
	end
	local kippu = kippuOf(player)
	kippuShurui[player.UserId] = if kippu then kippu.shurui else "Nashi"
	if isStudio and not kimatta then
		kimatta = true
		setSento(ShutsugekiIdo.isSentoServer("", 0, true, kippu))
	end
	if sento and not tochaku and kippu and kippu.shurui == "Shutsugeki" then
		local current: Tochaku = { kippu = kippu, hajime = os.clock(), jotai = "Machi", kyohi = nil }
		tochaku = current
		setJotai(current, "Machi")
		task.spawn(runTochaku, current)
	end
end

local function onPlayerRemoving(player: Player)
	kippuShurui[player.UserId] = nil
	local okuri = idoChu[player.UserId]
	if not okuri then
		return
	end
	idoChu[player.UserId] = nil
	for _, member in okuri.members do
		if idoChu[member.UserId] == okuri then
			return
		end
	end
	-- 全員が出た
	okuri.owari = true
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetYoyakuIdo",
		"<on|off|kitei>",
		"出撃を予約サーバーへ送る経路の旗を上書きする（kitei で Config.Ido.Yukou に戻す）。上書きはこのサーバーの間だけ。Studio では移動のたびにサーバーが替わるので、帰還した後は打ち直す",
		function(value)
			if value == "on" then
				yukouOverride = true
			elseif value == "off" then
				yukouOverride = false
			elseif value == "kitei" then
				yukouOverride = nil
			else
				error(`on・off・kitei のどれかで指定する（{tostring(value)}）`, 0)
			end
			return `予約サーバーへ送る経路は {if yukou() then "有効" else "無効"}`
		end
	)
	DebugCommand.register(
		"SetIdoSaki",
		"<PlaceId|kitei>",
		"出撃の送り先の PlaceId を上書きする（存在しない PlaceId で、移動の失敗から同じサーバーの中の出撃へ落ちるのを確かめる。kitei で今の Place に戻す）",
		function(value)
			if value == "kitei" then
				sakiOverride = nil
				return "出撃の送り先は今の Place"
			end
			sakiOverride = DebugCommand.toNumber(value, "PlaceId")
			return `出撃の送り先は PlaceId {sakiOverride}`
		end
	)
	DebugCommand.register(
		"DumpIdo",
		"",
		"サーバーを移る経路の状態を返す。sento は戦闘のサーバーか、yukou は経路の旗、keika はサーバーの経過秒、okutta は送った回数、otoshita は同じサーバーの中の動きへ落とした回数（riyu は最後の理由）、idoChu は送っている最中の人数、kippu は入ったときの切符の種類、tochaku は切符からの出撃の進み",
		function()
			local chu = 0
			for _ in idoChu do
				chu += 1
			end
			local kippu = {}
			for _, player in Players:GetPlayers() do
				table.insert(kippu, `{player.Name}:{kippuShurui[player.UserId] or "-"}`)
			end
			local current = tochaku
			return string.format(
				"sento=%s yukou=%s keika=%.1f okutta=%d otoshita=%d riyu=%s idoChu=%d kippu=%s tochaku=%s phase=%s",
				tostring(sento),
				tostring(yukou()),
				workspace.DistributedGameTime,
				okutta,
				otoshita,
				otoshitaRiyu or "-",
				chu,
				table.concat(kippu, ","),
				if current
					then `{current.jotai}({current.kippu.stage},{string.format("%.1f", os.clock() - current.hajime)}s,kyohi={current.kyohi or "-"})`
					else "-",
				PartyService.getPhase()
			)
		end
	)
end

function IdoService.start()
	registerDebugCommands()
	if not RunService:IsStudio() then
		setSento(ShutsugekiIdo.isSentoServer(game.PrivateServerId, game.PrivateServerOwnerId, false, nil))
	else
		setSento(false)
	end
	StageService.setShutsugekiOkuri(okuruShutsugeki)
	StageService.setKikanOkuri(okuruKikan)
	TeleportService.TeleportInitFailed:Connect(onTeleportInitFailed)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return IdoService
