--!strict
-- 味方軍の前線の拠点の危機の案内（#134 の PM判断 2026-11-15 11:45）。戦闘のフェーズの間、出撃したステージの対象の拠点
-- （Config.luau の KyotenKiki 節の Taisho。伊賀1は竹林と川辺）を間隔ごとに見て、危険が続いたら、陥落の前に1回だけ案内を出す。
-- 判断と文は ReplicatedStorage.Shared.KyotenKiki、数値は KyotenKiki 節にある。
--
-- - 危険の材料は KyotenService の今の値（拠点の軍・耐久と上限・範囲の中の攻める軍の数 kogekiOf。「救援が要る」と同じ数え方）
-- - 出すときは、拠点の Configuration（ReplicatedStorage.Kyoten の下）の Attribute（KyotenKiki.ATTRIBUTE）に案内の連番を書く。
--   クライアント（HikeiNoticeController）が拠点の制圧の知らせと同じく Attribute の変化を見て、右上の知らせの並びに出す
--   （新しい Remote は作らない）
-- - 味方軍の拠点への接近の台詞（伊賀1は門前の B41・B42。SenkyoSerifuService.mikataSekkinKara）を送ってから SerifuMachi 秒の
--   間は、出さずに保留する（危険が続いていれば明けてから出す）
-- - 案内を出すか（Dasu）の既定は出さない。出さない間も判断は続け、出すはずだった時刻を記録する（okutta が false。
--   既存の表示と比べる用）。窓口の SetKyotenKiki で切り替える（サーバーを止めるまで続く）
-- - まとめる比較案（Matomeru。既定は切。#134 の PM判断 2026-11-15 13:45）が入の間は、短い間隔で危険になった拠点を1件の案内に
--   まとめる（判断は KyotenKiki.susumeruMina）。連番は一緒に出す拠点のうち表で最初の拠点にだけ書き、ほかの拠点の ID を
--   その拠点の Attribute（KyotenKiki.ATTRIBUTE_ISSHO）に先に書く（単独の案内では空にする）。記録は一緒に出した拠点の全部に残す
-- - 記録の時刻は、この出撃で最初に戦闘のフェーズに入ってからの秒。対象の拠点が相手の軍に取られた時刻も同じ時計で記録する
--   （窓口の DumpKyotenKiki。決着の後も次の出撃まで残す）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Kyoten = require(ReplicatedStorage.Shared.Kyoten)
local KyotenKiki = require(ReplicatedStorage.Shared.KyotenKiki)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local KyotenService = require(script.Parent.KyotenService)
local SenkyoSerifuService = require(script.Parent.SenkyoSerifuService)
local StageService = require(script.Parent.StageService)

local KyotenKikiService = {}

local PLAYER_GUN: Gun.Gun = "Mikatagun"

-- 案内を出した（出すはずだった）ときの記録
type Annai = {
	-- 戦闘の経過秒
	at: number,
	-- クライアントへ出したか（Dasu が切なら false）
	okutta: boolean,
	-- 文
	title: string,
	-- そのときの耐久（画面と同じ切り上げ）と上限、攻める軍の数、危険が続いた秒、台詞と重なって保留した秒
	taikyu: number,
	maxTaikyu: number,
	kogeki: number,
	tsuzuki: number,
	horyu: number,
	-- ほかの拠点とまとめた案内か、集め待ちで待った秒、一緒に出したほかの拠点の ID（単独なら空）
	matome: boolean,
	machi: number,
	issho: { string },
	-- そのときの出撃メンバーの位置と、拠点の中心までの水平の距離
	members: { { name: string, x: number, z: number, kyori: number } },
}

type Kiroku = {
	jotai: KyotenKiki.Jotai,
	annai: Annai?,
	-- 相手の軍に取られた時刻（戦闘の経過秒。この出撃で最初の1回）
	kanraku: number?,
}

-- 今の設定（Config.luau の KyotenKiki 節の写し。窓口で Dasu・Tsuzuku・TaikyuRate・Matomeru・MatomeMachi を上書きする）
local settei: KyotenKiki.Params = table.clone(Config.KyotenKiki)
-- この出撃のステージと、対象の拠点 ID（配置の順でなく表の順）
local stageId: string? = nil
local taisho: { string } = {}
-- 拠点 ID から引く記録（次の出撃まで残す）
local kiroku: { [string]: Kiroku } = {}
-- まとめる比較案の集め待ちの状態（この出撃）
local matome: KyotenKiki.Matome = KyotenKiki.newMatome()
-- この出撃で最初に戦闘のフェーズに入った時刻（os.clock）
local battleAt: number? = nil
-- 案内の連番（サーバーを止めるまで増やす）
local renban = 0

local function round(value: number): number
	return math.round(value * 10) / 10
end

local function keika(): number?
	local at = battleAt
	return if at then round(os.clock() - at) else nil
end

local function kirokuOf(id: string): Kiroku
	local found = kiroku[id]
	if found then
		return found
	end
	local created: Kiroku = { jotai = KyotenKiki.new() }
	kiroku[id] = created
	return created
end

local function nameOf(id: string): string
	local folder = ReplicatedStorage:FindFirstChild(KyotenService.FOLDER)
	local config = folder and folder:FindFirstChild(id)
	local name = config and config:GetAttribute("DisplayName")
	return if type(name) == "string" and name ~= "" then name else id
end

-- 出撃メンバーの位置と、拠点の中心までの水平の距離
local function membersOf(id: string): { { name: string, x: number, z: number, kyori: number } }
	local center = KyotenService.centerOf(id)
	local result = {}
	for _, member in StageService.getMembers() do
		local character = member.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and center then
			local x, z = root.Position.X, root.Position.Z
			table.insert(result, {
				name = member.Name,
				x = round(x),
				z = round(z),
				kyori = round(math.sqrt((x - center.x) ^ 2 + (z - center.z) ^ 2)),
			})
		end
	end
	return result
end

local function hyohonOf(kyoten: Kyoten.Kyoten): (KyotenKiki.Hyohon, number)
	local kogeki = KyotenService.kogekiOf(kyoten.id)
	return {
		gun = kyoten.gun,
		taikyuRate = kyoten.taikyu / Kyoten.maxTaikyu(kyoten),
		kogeki = kogeki > 0,
	},
		kogeki
end

local function tick(dt: number)
	if StageService.getPhase() ~= "Battle" or #taisho == 0 then
		return
	end
	if battleAt == nil then
		battleAt = os.clock()
	end
	local kasanaru = KyotenKiki.kasanaruKa(SenkyoSerifuService.mikataSekkinKara(), settei)
	local jotaiOf: { [string]: KyotenKiki.Jotai } = {}
	local hyohonMap: { [string]: KyotenKiki.Hyohon } = {}
	local kogekiOf: { [string]: number } = {}
	for _, id in taisho do
		local kyoten = KyotenService.get(id)
		if kyoten then
			jotaiOf[id] = kirokuOf(id).jotai
			hyohonMap[id], kogekiOf[id] = hyohonOf(kyoten)
		end
	end
	local folder = ReplicatedStorage:FindFirstChild(KyotenService.FOLDER)
	for _, annai in KyotenKiki.susumeruMina(matome, taisho, jotaiOf, hyohonMap, dt, kasanaru, PLAYER_GUN, settei) do
		local names = {}
		for _, id in annai.ids do
			table.insert(names, nameOf(id))
		end
		local title = KyotenKiki.matomeTitleOf(names)
		for _, id in annai.ids do
			local kyoten = KyotenService.get(id)
			if not kyoten then
				continue
			end
			local record = kirokuOf(id)
			local issho = {}
			for _, other in annai.ids do
				if other ~= id then
					table.insert(issho, other)
				end
			end
			record.annai = {
				at = keika() or 0,
				okutta = settei.Dasu,
				title = title,
				taikyu = Kyoten.displayTaikyu(kyoten.taikyu),
				maxTaikyu = Kyoten.maxTaikyu(kyoten),
				kogeki = kogekiOf[id] or 0,
				tsuzuki = round(record.jotai.tsuzuki),
				horyu = round(record.jotai.horyu),
				matome = #annai.ids > 1,
				machi = round(annai.machi),
				issho = issho,
				members = membersOf(id),
			}
		end
		if settei.Dasu then
			-- 連番は最初の拠点にだけ書く（クライアントは連番の変化 1 回で 1 件を出す）。一緒に出す拠点は先に書く
			local config = folder and folder:FindFirstChild(annai.ids[1])
			if config then
				local issho = table.clone(annai.ids)
				table.remove(issho, 1)
				config:SetAttribute(KyotenKiki.ATTRIBUTE_ISSHO, KyotenKiki.isshoToText(issho))
				renban += 1
				config:SetAttribute(KyotenKiki.ATTRIBUTE, renban)
			end
		end
	end
end

local function onStarted(info: StageService.StartInfo)
	stageId = info.stageId
	taisho = KyotenKiki.taishoOf(info.stageId, settei)
	table.clear(kiroku)
	matome = KyotenKiki.newMatome()
	battleAt = nil
end

local function onPhaseChanged(phase: StagePhase.Phase)
	if phase == "Battle" and battleAt == nil then
		battleAt = os.clock()
	end
end

local function onSeiatsu(id: string, gun: Gun.Gun)
	if gun == PLAYER_GUN or not table.find(taisho, id) then
		return
	end
	local record = kirokuOf(id)
	if record.kanraku == nil then
		record.kanraku = keika()
	end
end

local function describe(id: string): { [string]: any }
	local record = kirokuOf(id)
	local kyoten = KyotenService.get(id)
	local annai = record.annai
	local kanraku = record.kanraku
	local result: { [string]: any } = {
		id = id,
		-- 今の危険の続き具合（まだ出していない拠点の、危険が続いた秒と保留した秒）
		sunda = record.jotai.sunda,
		kiken = record.jotai.kiken,
		tsuzuki = round(record.jotai.tsuzuki),
		horyu = round(record.jotai.horyu),
		annai = annai,
		kanraku = kanraku,
		-- 案内から陥落までの秒（案内の後に取られたときだけ）
		yuyo = if annai and kanraku and kanraku >= annai.at then round(kanraku - annai.at) else nil,
	}
	if kyoten then
		result.gun = kyoten.gun
		result.taikyu = Kyoten.displayTaikyu(kyoten.taikyu)
		result.maxTaikyu = Kyoten.maxTaikyu(kyoten)
		result.kogeki = KyotenService.kogekiOf(id)
	end
	return result
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetKyotenKiki",
		"<on|off|default|reset> [続く秒] [耐久の割合] | matome <on|off|default> [集め待ちの秒]",
		"味方軍の前線の拠点の危機の案内（#134。伊賀1の竹林・川辺）を出すかを切り替える。on・off は続く秒（Tsuzuku）と"
			.. "耐久の割合（TaikyuRate）も上書きできる。default は Config.luau の KyotenKiki 節の値に戻す。reset はこの出撃の"
			.. "判断と記録を空にする（同じ出撃でもう一度確かめる用）。matome は、短い間隔で危険になった拠点を1件の案内に"
			.. "まとめるか（Matomeru。#134 の PM判断 2026-11-15 13:45 の比較案）だけを切り替え、集め待ちの秒（MatomeMachi）も"
			.. "上書きできる（出すか・続く秒・耐久の割合は変えない。matome default はこの 2 つだけ Config の値に戻す）。"
			.. "すぐ効き、サーバーを止めるまで続く（比べる確認用）",
		function(value, tsuzuku, rate)
			if value == "matome" then
				if tsuzuku == "default" then
					settei.Matomeru = Config.KyotenKiki.Matomeru
					settei.MatomeMachi = Config.KyotenKiki.MatomeMachi
				else
					settei.Matomeru = tsuzuku == true or tsuzuku == "on" or tsuzuku == "true"
					if rate ~= nil then
						settei.MatomeMachi = DebugCommand.toNumber(rate, "集め待ちの秒")
					end
				end
				matome = KyotenKiki.newMatome()
			elseif value == "reset" then
				table.clear(kiroku)
				matome = KyotenKiki.newMatome()
			elseif value == "default" then
				settei = table.clone(Config.KyotenKiki)
			else
				settei.Dasu = value == true or value == "on" or value == "true"
				if tsuzuku ~= nil then
					settei.Tsuzuku = DebugCommand.toNumber(tsuzuku, "続く秒")
				end
				if rate ~= nil then
					settei.TaikyuRate = DebugCommand.toNumber(rate, "耐久の割合")
				end
			end
			return `拠点の危機の案内を{if settei.Dasu then "出す" else "出さない"}`
				.. `（危険が {settei.Tsuzuku} 秒続き、耐久が上限の {settei.TaikyuRate} 以下）`
				.. (
					if settei.Matomeru
						then `、短い間隔はまとめる（集め待ち {settei.MatomeMachi} 秒まで）`
						else "、まとめない"
				)
		end
	)
	DebugCommand.register(
		"DumpKyotenKiki",
		"",
		"拠点の危機の案内の設定と、この出撃（決着の後は最後の出撃）の対象の拠点ごとの記録を JSON で返す。elapsed は戦闘の"
			.. "経過秒、serifuKara は味方軍の拠点への接近の台詞を送ってからの秒。kyoten の sunda は出したか、kiken・tsuzuki・horyu は"
			.. "今の危険と続いた秒と台詞で保留した秒、annai は出した（Dasu が切なら出すはずだった。okutta）時刻 at・文・耐久・"
			.. "攻める軍の数・続いた秒・出撃メンバーの位置と拠点までの距離、kanraku は相手の軍に取られた時刻、yuyo は案内から"
			.. "陥落までの秒。matomeru・matomeMachi はまとめる比較案の旗と集め待ちの上限、machi は今の集め待ちの秒（待って"
			.. "いなければ無し）、annai の matome はほかの拠点とまとめた案内か、machi は集め待ちで待った秒、issho は一緒に出した"
			.. "ほかの拠点の ID（#134 の比べる確認用）",
		function()
			local list = {}
			for _, id in taisho do
				table.insert(list, describe(id))
			end
			local serifuKara = SenkyoSerifuService.mikataSekkinKara()
			return HttpService:JSONEncode({
				dasu = settei.Dasu,
				tsuzuku = settei.Tsuzuku,
				taikyuRate = settei.TaikyuRate,
				serifuMachi = settei.SerifuMachi,
				matomeru = settei.Matomeru,
				matomeMachi = settei.MatomeMachi,
				machi = if matome.machi then round(matome.machi) else nil,
				stage = stageId,
				elapsed = keika(),
				serifuKara = if serifuKara then round(serifuKara) else nil,
				kyoten = list,
			})
		end
	)
end

function KyotenKikiService.start()
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(onPhaseChanged)
	KyotenService.seiatsu:Connect(onSeiatsu)
	registerDebugCommands()

	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(settei.CheckInterval)
			local now = os.clock()
			-- 1回の失敗で見回りが止まらないよう、失敗は警告にして次の間隔で続ける
			local ok, err = pcall(tick, now - last)
			if not ok then
				warn(`KyotenKikiService: 拠点の危機を見回れなかった: {err}`)
			end
			last = now
		end
	end)
end

return KyotenKikiService
