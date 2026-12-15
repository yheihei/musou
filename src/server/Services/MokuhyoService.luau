--!strict
-- 目標の指示（#184 の PM判断 2026-11-11。「アウンを撃破せよ！」「アトザを撃破せよ！」）を出撃メンバーへ送る。
-- 表と、送るかの判断（この出撃で1回だけ・対象がこの戦場にいる・対象が最終離脱していない・戦闘のフェーズの間）は
-- ReplicatedStorage.Shared.Mokuhyo。文字の表示・効果音・ミニマップの丸い強調はクライアント（SerifuController が順番待ちから
-- 取り出して MokuhyoKanri へ渡す）。
--
-- - 段階が済んだことを知らせるのは SenkyoSerifuService。開始の会話と出撃しているキャラクターの行を送り終えた後（Kaishi）に
--   sunda を呼び、途中で着く将が着いたら、その時に選んだ到着の台詞を tochaku へ渡す。目標ごとの先に済ませる段階（Mokuhyo の表の saki。アウンは
--   Kaishi、アトザは Kaishi と Tochaku）がそろった目標だけを送り、そろっていない目標は待たせて、次に段階が済んだときに
--   評価し直す（#184 の PM判断 2026-11-12。開始の会話の途中でアトザが着いても、開始の行を送り終えるまで目標を送らない）。
--   印は台詞を出せたかによらず付ける（台詞を止めている・合う行が無い・開始のイベントシーンをスキップした）
-- - 到着の台詞（分岐の行とハヤテの共通の行）も、開始の段階が済むまで待たせる（#184 の PM判断 2026-11-12 の続き。開始の会話の
--   途中へ割り込ませない）。tochaku で受けた行（到着の時に確定した分岐）を記録に保存し、開始の段階が済んだら着いた順に
--   1度だけ送って（選び直さない）、送った後に Tochaku の段階の印を付けて着いた将への目標を送る。開始の段階が済んだ後に
--   着いたら、その場で送る。将の出現と士気（TochakuService）は遅らせない。待っている間に着いた将が最終離脱したか決着したら、
--   保存した行を破棄する。同じ将の2回目の知らせは受け付けない
-- - 上忍の最終離脱の台詞（倒れた本人の言葉と、それを受ける行。ridatsu で受ける）も、到着の台詞と同じ並びで開始の段階が
--   済むまで待たせ、起きた順のまま送る（#184 の PM判断 2026-11-12 17:48。開始の会話の途中でアウンが最終離脱しても、B12 と
--   ハヤテの B28 は開始の行の後。拠点の条件で先にアトザが着いていれば到着の行と目標の後、最終離脱で着いたなら到着の行の前）。
--   最終離脱の判定・退場・到着は遅らせない。決着したら待っている行を破棄する
-- - 開始の会話の途中に発火した人物紹介・交戦会話（発火の表の kaishiGo の印。伊賀1の B25・B26。mawasu で受ける）も、同じ
--   並びで開始の段階が済むまで待たせ、起きた順のまま送る（#184 の PM判断 2026-11-13 09:42）。待っている間に前提の将が
--   最終離脱した行は破棄する（taijo。判断は SerifuMujun.riyuOf）。開始の段階が済んだ後は SenkyoSerifuService がその場で送る
-- - 待っている間に対象が最終離脱したら破棄し（taijo）、決着で戦闘のフェーズを離れたら残りを破棄する（kecchaku。
--   SenkyoSerifuService の stop が呼ぶ）。破棄した目標は、後で段階がそろっても送らない
-- - 台詞と同じ Remotes.PlaySerifu で目標の ID を送るので、クライアントでは文字の知らせが先に
--   送った台詞の後ろに並び、台詞を読み終えてから出る（新しい Remote は足さない）。目標の音は順番待ちを通さず、届いた時に
--   鳴る（#314 の PM判断 2026-12-06 13:45。MokuhyoKanri.todoita）
-- - 戦況の台詞を窓口で止めている間も送る（目標の指示を台詞の行に結び付けない）
-- - 最終離脱した将は、workspace の Attribute（Mokuhyo.OWARI_ATTRIBUTE）に書く（taijo。SenkyoSerifuService が最終離脱の
--   確定で呼ぶ）。クライアントは、順番待ちで待っている古い指示を出さず、その将の戦場の光とミニマップの丸い強調を消す
-- - 出撃のたびに（StageService.started）、送った記録と Attribute を空にする
--
-- 窓口
-- - DumpMokuhyo で、出撃したステージの目標の表と送ったか・待っているか・破棄した理由、済んだ段階、到着の台詞の様子
--   （待ち・送った・破棄と理由、保存した分岐と行）、最終離脱の Attribute、送る・待たせる・破棄するを決めた記録を JSON で返す
-- - PlayMokuhyo で、1回だけの記録によらずに目標を出撃メンバーへ送り直す（表示・音・丸い強調の確認用）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Mokuhyo = require(ReplicatedStorage.Shared.Mokuhyo)
local Serifu = require(ReplicatedStorage.Shared.Serifu)
local SerifuMujun = require(ReplicatedStorage.Shared.SerifuMujun)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local JoninService = require(script.Parent.JoninService)
local SerifuService = require(script.Parent.SerifuService)
local StageService = require(script.Parent.StageService)
local TochakuService = require(script.Parent.TochakuService)

local MokuhyoService = {}

-- この出撃の記録
local state = Mokuhyo.new()
-- 送る・送らないを決めた記録（窓口用。出撃ごとに空にする。新しいものを残す）
local kiroku: { { at: number, id: string, kikkake: string, kekka: string, riyu: string?, machi: { string }?, mae: string? } } =
	{}
local KIROKU_MAX = 20
local started = false
-- この出撃のステージ（全員が抜けてロビーへ戻るときは StageService.getStage が先に空になるので、出撃のときに覚える）
local shutsugekiStage: string? = nil

-- この出撃のステージの目標の表
local function hyo(): { Mokuhyo.Entry }
	return Mokuhyo.entriesOf(StageService.getStage() or shutsugekiStage)
end

local function nokosu(id: string, kikkake: string, kekka: string, riyu: string?, machi: { string }?, mae: string?)
	table.insert(
		kiroku,
		{ at = os.clock(), id = id, kikkake = kikkake, kekka = kekka, riyu = riyu, machi = machi, mae = mae }
	)
	while #kiroku > KIROKU_MAX do
		table.remove(kiroku, 1)
	end
end

-- 今の目標の文と対象を、段階の目標と同じ Attribute に書く（#227 の PM判断 2026-12-01。段階の目標の無いステージだけ。
-- 段階の目標のあるステージは DankaiService が書く）。クライアントは段階の目標と同じ入口で、知らせの並びに文を残し、
-- 戦場の光とミニマップの丸い強調を出す
local function kakuIma()
	local stageId = StageService.getStage() or shutsugekiStage
	if not stageId or Dankai.get(stageId) then
		return
	end
	local bun, taisho = Mokuhyo.imaOf(state, hyo(), TochakuService.taijoOf())
	workspace:SetAttribute(Dankai.MOKUHYO_ATTRIBUTE, bun or "")
	workspace:SetAttribute(Dankai.TAISHO_ATTRIBUTE, Dankai.taishoText(taisho))
end

-- 目標 entry を出撃メンバーへ送る
local function okuru(entry: Mokuhyo.Entry): boolean
	return SerifuService.play(entry.jonin, Mokuhyo.HYOJO :: any, entry.id, StageService.getMembers())
end

-- 段階 kikkake が済んだ（Tochaku は着いた将 jonin）印を付けて目標の表を評価し直し、先に済ませる段階がそろった目標を
-- 送る。送った数を返す。そろっていない目標は待たせ、待っている間に対象が最終離脱していた目標は破棄する。
-- この出撃でもう送った目標・破棄した目標は送らず、対象がこの戦場にいない目標と戦闘のフェーズの外では見送る
local function hyokaSuru(kikkake: Mokuhyo.Kikkake, jonin: string?): number
	Mokuhyo.sumasu(state, kikkake, jonin)
	local dankai = Mokuhyo.dankaiOf(kikkake, jonin)
	local battle = StageService.getPhase() == "Battle"
	local taijo = TochakuService.taijoOf()
	local kekka = Mokuhyo.hyoka(state, hyo(), function(entry: Mokuhyo.Entry)
		return { battle = battle, iru = JoninService.get(entry.jonin) ~= nil, taijo = taijo }
	end)
	local okutta = 0
	for _, line in kekka do
		local entry = line.entry
		if line.kekka ~= "Okuru" then
			nokosu(entry.id, dankai, line.kekka, line.riyu, line.machi)
		elseif okuru(entry) then
			okutta += 1
			nokosu(entry.id, dankai, "Okutta")
			kakuIma()
		else
			nokosu(entry.id, dankai, "OkurenaiKeikoku")
		end
	end
	return okutta
end

-- 記録に残す、到着の台詞の名前（将ごと）
local function tochakuNoNa(jonin: string): string
	return Mokuhyo.dankaiOf("Tochaku", jonin)
end

-- 先に済ませる段階がそろった到着の台詞と最終離脱の台詞を、起きた順に出撃メンバーへ送る（その時に保存した行をそのまま。
-- 選び直さない）。到着の記録は、送った後に Tochaku の段階の印を付けて、着いた将への目標を送る。戦闘のフェーズの外では
-- 行を送らずに印だけ付ける
local function tochakuWoNagasu(kikkake: string)
	for _, record in Mokuhyo.nagasu(state) do
		local okutta = 0
		if StageService.getPhase() == "Battle" then
			local members = StageService.getMembers()
			for _, line in record.gyo do
				if SerifuService.play(line.speaker, line.hyojo :: any, line.id, members) then
					okutta += 1
				end
			end
		end
		nokosu(Mokuhyo.teijiNoNa(record), kikkake, "Okutta", `{okutta}/{#record.gyo}`)
		if record.shurui == "Tochaku" then
			hyokaSuru("Tochaku", record.jonin)
		end
	end
end

-- 段階 kikkake が済んだ（開始の会話と出撃しているキャラクターの行を送り終えた Kaishi。SenkyoSerifuService が呼ぶ）。
-- 目標を評価し直して送り、続けて、この段階を待っていた到着の台詞と、着いた将への目標を送る。送った目標の数を返す
function MokuhyoService.sunda(kikkake: Mokuhyo.Kikkake, jonin: string?): number
	local okutta = hyokaSuru(kikkake, jonin)
	tochakuWoNagasu(Mokuhyo.dankaiOf(kikkake, jonin))
	return okutta
end

-- 将 jonin が戦場に着いた（SenkyoSerifuService が TochakuService.tochaku で呼ぶ）。gyo は到着の時に選んだ台詞（分岐の行と
-- ハヤテの共通の行。台詞を止めている・合う行が無いときは空）。保存して、開始の段階が済んでいればその場で送り、まだなら
-- 待たせる（開始の会話の途中へ割り込ませない）。同じ出撃で同じ将の2回目は何もしない
function MokuhyoService.tochaku(jonin: string, gyo: { Mokuhyo.TochakuGyo })
	local na = tochakuNoNa(jonin)
	if not Mokuhyo.tsuita(state, jonin, gyo, TochakuService.taijoOf()) then
		nokosu(na, "Tochaku", "Sumi")
		return
	end
	local machi = Mokuhyo.tochakuTarinai(state)
	if #machi > 0 then
		nokosu(na, "Tochaku", "Machi", nil, machi)
	end
	tochakuWoNagasu("Tochaku")
end

-- 上忍 jonin の最終離脱の台詞 gyo（倒れた本人の言葉と、それを受ける行。その時に選んだ送る順。SenkyoSerifuService が
-- 最終離脱の確定で呼ぶ）。保存して、開始の段階が済んでいればその場で送り、まだなら待たせる（開始の会話の途中へ割り込ませず、
-- 先に待っている到着の台詞の後ろに並べる）。行が無ければ何もしない
function MokuhyoService.ridatsu(jonin: string, gyo: { Mokuhyo.TochakuGyo })
	local record = Mokuhyo.hanareta(state, jonin, gyo)
	if not record then
		return
	end
	local machi = Mokuhyo.tochakuTarinai(state)
	if #machi > 0 then
		nokosu(Mokuhyo.teijiNoNa(record), "Ridatsu", "Machi", nil, machi)
	end
	tochakuWoNagasu("Ridatsu")
end

-- 開始の段階（開始の会話と出撃しているキャラクターの行を送り終えた）が済んだか（SenkyoSerifuService が、後へ回す印の
-- ある行を待たせるかを決めるのに使う）
function MokuhyoService.kaishiSunda(): boolean
	return Mokuhyo.kaishiSunda(state)
end

-- 開始の会話の途中に発火した、後へ回す行 gyo（jonin はきっかけの将か話者。SenkyoSerifuService が発火の時に呼ぶ）。
-- 保存して、開始の段階が済むまで待たせる（済んでいればその場で送る）。行が無ければ何もしない
function MokuhyoService.mawasu(jonin: string, gyo: { Mokuhyo.TochakuGyo })
	local record = Mokuhyo.mawashita(state, jonin, gyo)
	if not record then
		return
	end
	local machi = Mokuhyo.tochakuTarinai(state)
	if #machi > 0 then
		nokosu(Mokuhyo.teijiNoNa(record), "Atomawashi", "Machi", nil, machi)
	end
	tochakuWoNagasu("Atomawashi")
end

-- 将の最終離脱が確定した（TochakuService.taijo の後に呼ぶ）。最終離脱した将を Attribute に書き、その将を対象にした
-- まだ送っていない目標を破棄する（待っていた目標を、後で段階がそろっても送らない）
function MokuhyoService.taijo()
	local taijo = TochakuService.taijoOf()
	workspace:SetAttribute(Mokuhyo.OWARI_ATTRIBUTE, Mokuhyo.owariText(taijo))
	kakuIma()
	for _, suteta in Mokuhyo.suteru(state, hyo(), "Taijo", taijo) do
		nokosu(suteta.entry.id, "Taijo", "Haki", "Taijo", nil, suteta.mae)
	end
	-- 着いた将が、到着の台詞を待たせている間に最終離脱した（古い到着の行を後で送らない）
	for _, record in Mokuhyo.tochakuSuteru(state, "Taijo", taijo) do
		nokosu(tochakuNoNa(record.jonin), "Taijo", "Haki", "Taijo", nil, "Machi")
	end
	-- 後へ回して待たせている行の前提の将が最終離脱した（離脱済みの人物の行を後で送らない）
	local jotai: SerifuMujun.Jotai = { taijo = taijo, toketa = {}, taoreta = {} }
	local suteta = Mokuhyo.atomawashiSuteru(state, function(line: Mokuhyo.TochakuGyo): boolean
		return SerifuMujun.riyuOf(line.id, line.speaker, jotai) ~= nil
	end)
	for _, record in suteta do
		nokosu(Mokuhyo.teijiNoNa(record), "Taijo", "Haki", "Taijo", nil, "Machi")
	end
end

-- 決着などで戦闘のフェーズを離れた（SenkyoSerifuService の stop が呼ぶ）。まだ送っていない目標と、待っている到着の台詞・
-- 最終離脱の台詞を破棄する
function MokuhyoService.kecchaku()
	for _, suteta in Mokuhyo.suteru(state, hyo(), "Kecchaku") do
		nokosu(suteta.entry.id, "Kecchaku", "Haki", "Kecchaku", nil, suteta.mae)
	end
	for _, record in Mokuhyo.tochakuSuteru(state, "Kecchaku") do
		nokosu(Mokuhyo.teijiNoNa(record), "Kecchaku", "Haki", "Kecchaku", nil, "Machi")
	end
end

local function onStarted(info: StageService.StartInfo)
	state = Mokuhyo.new()
	shutsugekiStage = info.stageId
	table.clear(kiroku)
	workspace:SetAttribute(Mokuhyo.OWARI_ATTRIBUTE, nil)
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpMokuhyo",
		"",
		"目標の指示（#184。「アウンを撃破せよ！」など）の様子を JSON で返す。stage は出撃したステージ、entries は目標の表"
			.. "（id・対象 jonin・きっかけ kikkake・先に済ませる段階 saki・文 text・この出撃で送ったか okutta・様子 jotai（Mada は"
			.. "きっかけがまだ、Machi は段階を待っている、Sorotta は段階がそろった、Okutta は送った、Haki は破棄した）・"
			.. "足りない段階 machi・破棄した理由 haki（Taijo は対象の最終離脱、Kecchaku は決着））、sunda は済んだ段階、"
			.. "tochaku は着いた将ごとの到着の台詞（将 jonin・様子 jotai（Machi は開始の段階を待っている、Okutta は送った、Haki は"
			.. "破棄した）・足りない段階 machi・破棄した理由 riyu・到着の時に確定した分岐 bunki（上忍ごとに Zaisen か Taijo）・"
			.. "到着の時に最終離脱していた将 taijo・保存した行の台詞 ID gyo。着いた順）、"
			.. "teiji は開始の段階を待たせる台詞（到着 Tochaku と最終離脱 Ridatsu と、開始の会話の途中に発火して後へ回した行 Atomawashi）を起きた順に並べたもの（種類 shurui・将 jonin・"
			.. "様子 jotai・破棄した理由 riyu・保存した行の台詞 ID gyo。送るのはこの順）、"
			.. "owari は最終離脱した将の Attribute、kiroku は決めた記録（今から何秒前 byo・id・その時に済んだ段階か出来事 kikkake・"
			.. "結果 kekka・理由 riyu・足りない段階 machi・破棄する前の様子 mae。Okutta は送った、Machi は待たせた、Haki は破棄した、"
			.. "Miokuri は見送った（riyu の SentoGai は戦闘の外、Inai は対象がいない）。id が「Tochaku:将」の行は到着の台詞、"
			.. "「Ridatsu:上忍」の行は最終離脱の台詞、「Atomawashi:将」の行は後へ回した行で、"
			.. "Machi は待たせた、Okutta は送った（riyu は「送れた本数/保存した本数」）、Haki は破棄した、Sumi は同じ将の2回目の"
			.. "知らせを受け付けなかった。出撃ごとに空にする）",
		function()
			local stageId = StageService.getStage()
			local entries = {}
			for _, entry in Mokuhyo.entriesOf(stageId) do
				table.insert(entries, {
					id = entry.id,
					jonin = entry.jonin,
					kikkake = entry.kikkake,
					text = Serifu.textOf(entry.id),
					saki = entry.saki,
					okutta = state.okutta[entry.id] == true,
					jotai = Mokuhyo.jotaiOf(state, entry),
					machi = Mokuhyo.tarinai(state, entry),
					haki = state.haki[entry.id],
				})
			end
			local now = os.clock()
			local list = {}
			for _, record in kiroku do
				table.insert(list, {
					byo = math.round((now - record.at) * 10) / 10,
					id = record.id,
					kikkake = record.kikkake,
					kekka = record.kekka,
					riyu = record.riyu,
					machi = record.machi,
					mae = record.mae,
				})
			end
			local sunda = {}
			for dankai in state.sunda do
				table.insert(sunda, dankai)
			end
			table.sort(sunda)
			local tochaku = {}
			for _, jonin in state.tochakuJun do
				local record = state.tochaku[jonin]
				local gyo = {}
				for _, line in record.gyo do
					table.insert(gyo, line.id)
				end
				table.insert(tochaku, {
					jonin = record.jonin,
					jotai = record.jotai,
					machi = if record.jotai == "Machi" then Mokuhyo.tochakuTarinai(state) else {},
					riyu = record.riyu,
					bunki = record.bunki,
					taijo = record.taijo,
					gyo = gyo,
				})
			end
			local teiji = {}
			for _, record in state.teiji do
				local gyo = {}
				for _, line in record.gyo do
					table.insert(gyo, line.id)
				end
				table.insert(teiji, {
					shurui = record.shurui,
					jonin = record.jonin,
					jotai = record.jotai,
					riyu = record.riyu,
					gyo = gyo,
				})
			end
			return HttpService:JSONEncode({
				stage = stageId,
				phase = StageService.getPhase(),
				entries = entries,
				sunda = sunda,
				tochaku = tochaku,
				teiji = teiji,
				owari = workspace:GetAttribute(Mokuhyo.OWARI_ATTRIBUTE),
				kiroku = list,
			})
		end
	)
	DebugCommand.register(
		"PlayMokuhyo",
		"<目標 ID>",
		"目標の指示（MokuhyoAun・MokuhyoAtoza）を、1回だけの記録によらずに出撃メンバーへ送り直す（文字・音・ミニマップの"
			.. "丸い強調の確認用。台詞の順番待ちの後ろに並ぶ。対象が最終離脱していればクライアントは出さない）",
		function(id)
			for _, entry in Mokuhyo.entriesOf(StageService.getStage()) do
				if entry.id == id then
					if not okuru(entry) then
						return "目標を送れなかった（警告を見る）"
					end
					nokosu(entry.id, "Madoguchi", "Okutta")
					return `目標 {entry.id}（{Serifu.textOf(entry.id)}）を出撃メンバーへ送った`
				end
			end
			error(`出撃したステージの目標の表に {tostring(id)} は無い`, 0)
		end
	)
end

-- SenkyoSerifuService.start が呼ぶ
function MokuhyoService.start()
	if started then
		return
	end
	started = true
	StageService.started:Connect(onStarted)
	registerDebugCommands()
end

return MokuhyoService
