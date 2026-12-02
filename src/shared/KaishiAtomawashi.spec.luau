--!strict
-- 開始の会話の途中に発火した人物紹介・交戦会話（発火の表の kaishiGo の印。伊賀1の B25・B26）を、開始の行の後へ回す
-- （#184 の PM判断 2026-11-13 09:42）。サーバーの判断（SenkyoSerifu.atoHeMawasu・Mokuhyo の mawashita・atomawashiSuteru・
-- nagasu）と、クライアントの順番待ち（TaihiSerifu の harau・ireru・tsugi、SerifuMujun.riyuOf）を、サーバーとクライアントと
-- 同じ順で呼んで、画面に出る順と時刻を確かめる。Roblox のサービス（SenkyoSerifuService・MokuhyoService・SerifuController）は
-- 通していない（呼ぶ順をここで写している）

local KaishiKaiwa = require("./KaishiKaiwa")
local Mokuhyo = require("./Mokuhyo")
local SenkyoSerifu = require("./SenkyoSerifu")
local Serifu = require("./Serifu")
local SerifuMujun = require("./SerifuMujun")
local TaihiSerifu = require("./TaihiSerifu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local SCENE = "Iga1Start"
local STAGE = "Iga1"

-- 戦闘のフェーズの開始からの秒 at に起きる出来事。Shutsugen は将 jonin が個体として現れた、Saigo は上忍 jonin の最終離脱、
-- Sekkin は門前への接近、Uchitori は討ち取りの台詞
type Dekigoto = { at: number, shurui: "Shutsugen" | "Saigo" | "Sekkin" | "Uchitori", jonin: string? }

-- サーバーが送った1本（戦闘のフェーズの開始からの秒 at）
type Okutta = { at: number, id: string, speaker: string }

type Item = { id: string, speaker: string, at: number }

-- 画面に出た1本（出し始めた秒 at）
type Deta = { at: number, id: string }

type Settei = {
	-- 開始の会話を戦闘の画面で流すか（false は開始のイベントシーンを見終えたかスキップした後と、開始の行の無いステージ。
	-- 戦闘のフェーズの始まりで開始の段階が済む）
	sento: boolean,
	-- 発火の表を引くステージ（省くと伊賀第1ステージ）
	stage: string?,
	-- false なら後へ回さない（前の挙動。比べる用）
	mawasu: boolean?,
}

-- サーバー（SenkyoSerifuService・MokuhyoService）と同じ順で、出来事 dekigoto（時刻の順）を進め、送った台詞を送った順に
-- 返す。最終離脱した時刻も返す（クライアントが Attribute で読む）
local function server(
	settei: Settei,
	dekigoto: { Dekigoto }
): ({ Okutta }, { { at: number, jonin: string } }, Mokuhyo.State)
	local stage = settei.stage or STAGE
	local entries = SenkyoSerifu.nagareruOf(stage)
	local state = Mokuhyo.new()
	local played: { [string]: boolean } = {}
	local taijo: { [string]: boolean } = {}
	local taijoJikoku: { { at: number, jonin: string } } = {}
	local okutta: { Okutta } = {}

	local function okuru(at: number, id: string, speaker: string)
		table.insert(okutta, { at = at, id = id, speaker = speaker })
	end
	-- MokuhyoService の hyokaSuru
	local function hyokaSuru(at: number)
		local kekka = Mokuhyo.hyoka(state, Mokuhyo.entriesOf(stage), function()
			return { battle = true, iru = true, taijo = taijo }
		end)
		for _, line in kekka do
			if line.kekka == "Okuru" then
				okuru(at, line.entry.id, line.entry.jonin)
			end
		end
	end
	-- MokuhyoService の tochakuWoNagasu
	local function nagasu(at: number)
		for _, record in Mokuhyo.nagasu(state) do
			for _, line in record.gyo do
				okuru(at, line.id, line.speaker)
			end
			if record.shurui == "Tochaku" then
				Mokuhyo.sumasu(state, "Tochaku", record.jonin)
				hyokaSuru(at)
			end
		end
	end
	-- MokuhyoService.sunda("Kaishi")
	local function kaishiSunda(at: number)
		Mokuhyo.sumasu(state, "Kaishi")
		hyokaSuru(at)
		nagasu(at)
	end
	-- SenkyoSerifuService の handle
	local function handle(at: number, henka: SenkyoSerifu.Henka)
		henka.taijo = taijo
		local picked = SenkyoSerifu.pick(entries, henka, played, {})
		for _, entry in SenkyoSerifu.dasu(picked, played) do
			local sunda = settei.mawasu == false or Mokuhyo.kaishiSunda(state)
			if SenkyoSerifu.atoHeMawasu(entry, sunda) then
				Mokuhyo.mawashita(
					state,
					entry.jonin or entry.speaker,
					{ { id = entry.id, speaker = entry.speaker, hyojo = entry.hyojo } }
				)
				nagasu(at)
			else
				okuru(at, entry.id, entry.speaker)
			end
		end
	end
	local function okosu(event: Dekigoto)
		local jonin = event.jonin
		if event.shurui == "Shutsugen" then
			handle(event.at, { kikkake = "Shutsugen", jonin = jonin })
		elseif event.shurui == "Sekkin" then
			handle(event.at, { kikkake = "Sekkin", gun = "Mikatagun", kyoten = "Monzen" })
		elseif event.shurui == "Uchitori" then
			okuru(event.at, "Uchitori", "Yaiba")
		elseif event.shurui == "Saigo" and jonin then
			-- SenkyoSerifuService.yosuChanged（TochakuService.taijo → MokuhyoService.taijo → 行を選んで ridatsu）
			taijo[jonin] = true
			table.insert(taijoJikoku, { at = event.at, jonin = jonin })
			Mokuhyo.suteru(state, Mokuhyo.entriesOf(stage), "Taijo", taijo)
			Mokuhyo.tochakuSuteru(state, "Taijo", taijo)
			local jotai: SerifuMujun.Jotai = { taijo = taijo, toketa = {} }
			Mokuhyo.atomawashiSuteru(state, function(line: Mokuhyo.TochakuGyo): boolean
				return SerifuMujun.riyuOf(line.id, line.speaker, jotai) ~= nil
			end)
			local gyo: { Mokuhyo.TochakuGyo } = {}
			local line = TaihiSerifu.erabu(TaihiSerifu.new(), jonin, "Ikiteru", "Tettai", function()
				return 1
			end)
			if line then
				table.insert(gyo, { id = line.id, speaker = jonin, hyojo = line.hyojo })
			end
			local henka: SenkyoSerifu.Henka = { kikkake = "Saigo", jonin = jonin, taijo = taijo }
			for _, entry in SenkyoSerifu.dasu(SenkyoSerifu.pick(entries, henka, played, {}), played) do
				table.insert(gyo, { id = entry.id, speaker = entry.speaker, hyojo = entry.hyojo })
			end
			Mokuhyo.hanareta(state, jonin, gyo)
			nagasu(event.at)
		end
	end

	local plan = if settei.sento then KaishiKaiwa.planOf(SCENE, stage, {}) else {}
	local tsugi = 1
	-- at より前の出来事を起こす（同じ時刻は、開始の行を送るのが先）
	local function susumeru(at: number)
		while dekigoto[tsugi] and dekigoto[tsugi].at < at do
			okosu(dekigoto[tsugi])
			tsugi += 1
		end
	end
	if #plan == 0 then
		-- SenkyoSerifuService.begin の、開始の会話を戦闘の画面で流さない出撃
		kaishiSunda(0)
	else
		local saigo = 0
		for _, line in plan do
			saigo = KaishiKaiwa.okuruOf(line.at, line.machi)
			susumeru(saigo)
			okuru(saigo, line.id, line.speaker)
		end
		kaishiSunda(saigo)
	end
	susumeru(math.huge)
	return okutta, taijoJikoku, state
end

-- クライアント（SerifuController）と同じ進み方で、届いた台詞 okutta（時刻の順）を出し、出した順に返す。
-- 最終離脱（taijoJikoku）は、その時刻から Attribute で見える
local function gamen(okutta: { Okutta }, taijoJikoku: { { at: number, jonin: string } }): { Deta }
	local queue: Serifu.BattleQueue<Item> = Serifu.newBattleQueue()
	local deta: { Deta } = {}
	-- 出している1本を出しきる時刻（処理が動いていなければ nil）
	local aku: number? = nil
	local generation = 0

	local function jotaiAt(now: number): SerifuMujun.Jotai
		local jotai: SerifuMujun.Jotai = { taijo = {}, toketa = {} }
		for _, record in taijoJikoku do
			if record.at <= now then
				jotai.taijo[record.jonin] = true
			end
		end
		return jotai
	end
	local function mujunAt(now: number): (Item) -> boolean
		local jotai = jotaiAt(now)
		return function(item: Item): boolean
			return SerifuMujun.riyuOf(item.id, item.speaker, jotai) ~= nil
		end
	end
	-- showAll の1周（時刻 now に次の1本を取り出して出す）
	local function dasu(now: number)
		while true do
			TaihiSerifu.harau(queue, mujunAt(now))
			local item = TaihiSerifu.tsugi(queue, generation, now)
			if not item then
				aku = nil
				return
			end
			local taisho = Mokuhyo.taishoOf(item.id)
			if taisho then
				-- 目標の指示は会話の枠に出さず、待たずに次へ進む
				if Mokuhyo.dasuKa(taisho, jotaiAt(now).taijo) then
					table.insert(deta, { at = now, id = item.id })
				end
				continue
			end
			table.insert(deta, { at = now, id = item.id })
			local text = KaishiKaiwa.textOf(item.id) :: string
			aku = now + Serifu.battleTime(text, #queue.items, Serifu.isMonogatari(item.id))
			return
		end
	end
	local function susumeru(made: number)
		while aku and aku <= made do
			dasu(aku)
		end
	end
	for _, line in okutta do
		susumeru(line.at)
		local item: Item = { id = line.id, speaker = line.speaker, at = line.at }
		local mujun = mujunAt(line.at)
		if mujun(item) then
			continue
		end
		TaihiSerifu.harau(queue, mujun)
		local hajimeru = TaihiSerifu.ireru(queue, item)
		if hajimeru then
			generation = hajimeru
			dasu(line.at)
		end
	end
	susumeru(math.huge)
	return deta
end

local function idsOf(deta: { Deta }): { string }
	local ids = {}
	for _, line in deta do
		table.insert(ids, line.id)
	end
	return ids
end

local function atOf(deta: { Deta }, id: string): number?
	for _, line in deta do
		if line.id == id then
			return line.at
		end
	end
	return nil
end

local function nagasu(settei: Settei, dekigoto: { Dekigoto }): { Deta }
	local okutta, taijoJikoku = server(settei, dekigoto)
	return gamen(okutta, taijoJikoku)
end

-- 開始の行の台詞 ID（台本の順）
local function kaishiIds(): { string }
	local ids = {}
	for _, line in KaishiKaiwa.planOf(SCENE, STAGE, {}) do
		table.insert(ids, line.id)
	end
	return ids
end

local function tsunagu(...: { string }): { string }
	local result = {}
	for _, list in { ... } do
		for _, id in list do
			table.insert(result, id)
		end
	end
	return result
end

local SENTO: Settei = { sento = true }

test("後へ回す印は、伊賀第1ステージの B25 と B26 だけに付いている", function()
	local shirushi = {}
	for stageId, entries in SenkyoSerifu.definitions do
		for _, entry in entries do
			if entry.kaishiGo then
				table.insert(shirushi, `{stageId}:{entry.id}`)
			end
		end
	end
	table.sort(shirushi)
	expect(shirushi).toEqual({ "Iga1:Iga1B25", "Iga1:Iga1B26" })
end)

test(
	"印のある行は開始の段階が済む前だけ後へ回し、済んだ後と印の無い行はその場で送る",
	function()
		local byId: { [string]: SenkyoSerifu.Entry } = {}
		for _, entry in SenkyoSerifu.definitions.Iga1 do
			byId[entry.id] = entry
		end
		expect(SenkyoSerifu.atoHeMawasu(byId.Iga1B25, false)).toBe(true)
		expect(SenkyoSerifu.atoHeMawasu(byId.Iga1B26, false)).toBe(true)
		expect(SenkyoSerifu.atoHeMawasu(byId.Iga1B25, true)).toBe(false)
		expect(SenkyoSerifu.atoHeMawasu(byId.Iga1B26, true)).toBe(false)
		-- 瞳術の警告・門前の危機・到着の行は、開始の途中でも待たせない
		for _, id in { "Iga1B27", "Iga1B41", "Iga1B42", "Iga1B31", "Iga1B28" } do
			expect(SenkyoSerifu.atoHeMawasu(byId[id], false)).toBe(false)
		end
		-- 開始の段階は、Kaishi の印が付いたら済む
		local state = Mokuhyo.new()
		expect(Mokuhyo.kaishiSunda(state)).toBe(false)
		Mokuhyo.sumasu(state, "Kaishi")
		expect(Mokuhyo.kaishiSunda(state)).toBe(true)
	end
)

test(
	"開始の行は 6 本で、最後の行の後にアウンの目標が出る（出来事が無いとき）",
	function()
		local ids = kaishiIds()
		expect(#ids).toBe(6)
		expect(idsOf(nagasu(SENTO, {}))).toEqual(tsunagu(ids, { "MokuhyoAun" }))
	end
)

test(
	"開始の途中に B25 が届いても、開始の行が全部先で、B25 は最後の行と目標の後に出る",
	function()
		local ids = kaishiIds()
		-- S05 を出している間（S06 の前）にアウンが現れる
		local plan = KaishiKaiwa.planOf(SCENE, STAGE, {})
		local at = plan[4].at + 1
		local deta = nagasu(SENTO, { { at = at, shurui = "Shutsugen", jonin = "Aun" } })
		expect(idsOf(deta)).toEqual(tsunagu(ids, { "MokuhyoAun", "Iga1B25" }))
		-- 開始の行の時刻は計画のまま（S04 の後の 2 秒の待ちも残る）
		for _, line in plan do
			expect(atOf(deta, line.id)).toBeNear(line.at, 1e-6)
		end
		expect(plan[4].machi).toBe(2)
		-- B25 は、最後の行を出しきった時刻に出る
		expect(atOf(deta, "Iga1B25")).toBeNear(KaishiKaiwa.nagasaOf(plan), 1e-6)
		-- 前は、届いた時に出している行のすぐ後（S05 と S06 の間）へ入り、後ろの開始の行が遅れた
		local mae = nagasu({ sento = true, mawasu = false }, { { at = at, shurui = "Shutsugen", jonin = "Aun" } })
		expect(idsOf(mae)).toEqual(
			tsunagu({ ids[1], ids[2], ids[3], ids[4], "Iga1B25", ids[5], ids[6] }, { "MokuhyoAun" })
		)
	end
)

test("開始の待ち（S04 の後の 2 秒）の間に B25 が届いても、待ちを埋めない", function()
	local plan = KaishiKaiwa.planOf(SCENE, STAGE, {})
	-- S04 を出しきってから S05 までの間
	local at = plan[4].at - 1
	expect(at > plan[3].at + Serifu.battleTime(plan[3].text)).toBe(true)
	local deta = nagasu(SENTO, { { at = at, shurui = "Shutsugen", jonin = "Aun" } })
	expect(idsOf(deta)).toEqual(tsunagu(kaishiIds(), { "MokuhyoAun", "Iga1B25" }))
	expect(atOf(deta, plan[4].id)).toBeNear(plan[4].at, 1e-6)
	-- 前は、空いている枠にすぐ出て待ちが消えた
	local mae = nagasu({ sento = true, mawasu = false }, { { at = at, shurui = "Shutsugen", jonin = "Aun" } })
	expect(atOf(mae, "Iga1B25")).toBeNear(at, 1e-6)
end)

test(
	"開始の途中に B25 と B26 の両方が届いたら、どちらも開始の後に、届いた順で出る（B27 は今までどおりその場）",
	function()
		local ids = kaishiIds()
		local plan = KaishiKaiwa.planOf(SCENE, STAGE, {})
		local deta = nagasu(SENTO, {
			{ at = plan[2].at + 1, shurui = "Shutsugen", jonin = "Karma" },
			{ at = plan[5].at + 1, shurui = "Shutsugen", jonin = "Aun" },
		})
		-- カルマの出現の B27（ハヤテの瞳術の警告）は対象外なので、届いた時に出している S02 のすぐ後に出る
		expect(idsOf(deta)).toEqual(
			tsunagu(
				{ ids[1], ids[2], "Iga1B27", ids[3], ids[4], ids[5], ids[6] },
				{ "MokuhyoAun", "Iga1B26", "Iga1B25" }
			)
		)
		-- 逆の順に現れたら、逆の順
		local gyaku = nagasu(SENTO, {
			{ at = plan[2].at + 1, shurui = "Shutsugen", jonin = "Aun" },
			{ at = plan[5].at + 1, shurui = "Shutsugen", jonin = "Karma" },
		})
		expect(idsOf(gyaku)).toEqual(
			tsunagu(
				{ ids[1], ids[2], ids[3], ids[4], ids[5], "Iga1B27", ids[6] },
				{ "MokuhyoAun", "Iga1B25", "Iga1B26" }
			)
		)
	end
)

test(
	"開始の途中にアウンが最終離脱したら、回した B25 は出ず、B26 は出る（アウンの離脱だけで削らない）",
	function()
		local ids = kaishiIds()
		local plan = KaishiKaiwa.planOf(SCENE, STAGE, {})
		local dekigoto: { Dekigoto } = {
			{ at = plan[2].at + 1, shurui = "Shutsugen", jonin = "Aun" },
			{ at = plan[2].at + 2, shurui = "Shutsugen", jonin = "Karma" },
			{ at = plan[5].at + 1, shurui = "Saigo", jonin = "Aun" },
		}
		local okutta, taijoJikoku, state = server(SENTO, dekigoto)
		-- サーバーは B25 を破棄して送らない（記録は Haki・Taijo）。B26 は待たせたまま送る
		local okuttaIds = {}
		for _, line in okutta do
			table.insert(okuttaIds, line.id)
		end
		expect(table.find(okuttaIds, "Iga1B25")).toBe(nil)
		expect(Mokuhyo.teijiNoNa(state.teiji[1])).toBe("Atomawashi:Aun")
		expect(state.teiji[1].jotai).toBe("Haki")
		expect(state.teiji[1].riyu).toBe("Taijo")
		expect(Mokuhyo.teijiNoNa(state.teiji[2])).toBe("Atomawashi:Karma")
		expect(state.teiji[2].jotai).toBe("Okutta")
		-- 画面は、開始の行 → 起きた順（カルマの B26 → アウンの最終離脱の B12 とハヤテの B28）。アウンの目標は出ない
		expect(idsOf(gamen(okutta, taijoJikoku))).toEqual(
			tsunagu({ ids[1], ids[2], "Iga1B27", ids[3], ids[4], ids[5], ids[6] }, { "Iga1B26", "Iga1B12", "Iga1B28" })
		)
		-- カルマが最終離脱したら B26 が出ず、B25 は出る
		local karma = nagasu(SENTO, {
			{ at = plan[2].at + 1, shurui = "Shutsugen", jonin = "Aun" },
			{ at = plan[2].at + 2, shurui = "Shutsugen", jonin = "Karma" },
			{ at = plan[5].at + 1, shurui = "Saigo", jonin = "Karma" },
		})
		expect(idsOf(karma)).toEqual(
			tsunagu(
				{ ids[1], ids[2], "Iga1B27", ids[3], ids[4], ids[5], ids[6] },
				{ "MokuhyoAun", "Iga1B25", "Iga1B13" }
			)
		)
	end
)

test(
	"待っている後へ回した行は、前提が消えた行だけを外し、決着で残りを破棄する",
	function()
		local function gyoOf(id: string, speaker: string): { Mokuhyo.TochakuGyo }
			return { { id = id, speaker = speaker, hyojo = "Tsujo" } }
		end
		local function suteru(state: Mokuhyo.State, taijo: { [string]: boolean }): { Mokuhyo.TochakuKiroku }
			local jotai: SerifuMujun.Jotai = { taijo = taijo, toketa = {} }
			return Mokuhyo.atomawashiSuteru(state, function(line: Mokuhyo.TochakuGyo): boolean
				return SerifuMujun.riyuOf(line.id, line.speaker, jotai) ~= nil
			end)
		end
		local state = Mokuhyo.new()
		-- 行が無ければ記録を作らない
		expect(Mokuhyo.mawashita(state, "Aun", {})).toBe(nil)
		expect(state.teiji).toEqual({})
		Mokuhyo.mawashita(state, "Aun", gyoOf("Iga1B25", "Aun"))
		Mokuhyo.mawashita(state, "Karma", gyoOf("Iga1B26", "Karma"))
		expect(state.teiji[1].shurui).toBe("Atomawashi")
		-- 開始の段階が済むまで送らない
		expect(Mokuhyo.nagasu(state)).toEqual({})
		-- 誰も最終離脱していなければ外さない
		expect(suteru(state, {})).toEqual({})
		-- 着いた将の最終離脱で到着の行を破棄する道（tochakuSuteru の Taijo）は、後へ回した行を破棄しない
		expect(Mokuhyo.tochakuSuteru(state, "Taijo", { Aun = true })).toEqual({})
		-- アウンの最終離脱で B25 だけを破棄する
		local suteta = suteru(state, { Aun = true })
		expect(#suteta).toBe(1)
		expect(Mokuhyo.teijiNoNa(suteta[1])).toBe("Atomawashi:Aun")
		expect(state.teiji[2].jotai).toBe("Machi")
		-- 破棄した記録は、開始の段階が済んでも送らない。残った B26 は送る
		Mokuhyo.sumasu(state, "Kaishi")
		local okuru = Mokuhyo.nagasu(state)
		expect(#okuru).toBe(1)
		expect(okuru[1].gyo[1].id).toBe("Iga1B26")
		-- 送った記録は、後の最終離脱で変えない
		expect(suteru(state, { Aun = true, Karma = true })).toEqual({})
		expect(state.teiji[2].jotai).toBe("Okutta")
		-- 決着で、待っている後へ回した行を破棄する
		local kecchaku = Mokuhyo.new()
		Mokuhyo.mawashita(kecchaku, "Aun", gyoOf("Iga1B25", "Aun"))
		expect(#Mokuhyo.tochakuSuteru(kecchaku, "Kecchaku")).toBe(1)
		Mokuhyo.sumasu(kecchaku, "Kaishi")
		expect(Mokuhyo.nagasu(kecchaku)).toEqual({})
	end
)

test(
	"開始のイベントシーンを見終えたかスキップした後（戦闘の始まりで開始の段階が済む）は、B25・B26 をその場で出す",
	function()
		local deta = nagasu({ sento = false }, {
			{ at = 3, shurui = "Shutsugen", jonin = "Aun" },
			{ at = 20, shurui = "Shutsugen", jonin = "Karma" },
		})
		expect(idsOf(deta)).toEqual({ "MokuhyoAun", "Iga1B25", "Iga1B26", "Iga1B27" })
		expect(atOf(deta, "Iga1B25")).toBe(3)
		expect(atOf(deta, "Iga1B26")).toBe(20)
	end
)

test("開始の行を送り終えた後に現れたら、今までどおりその場で出す", function()
	local plan = KaishiKaiwa.planOf(SCENE, STAGE, {})
	local at = KaishiKaiwa.nagasaOf(plan) + 5
	for _, mawasu in { true, false } do
		local deta = nagasu({ sento = true, mawasu = mawasu }, { { at = at, shurui = "Shutsugen", jonin = "Aun" } })
		expect(idsOf(deta)).toEqual(tsunagu(kaishiIds(), { "MokuhyoAun", "Iga1B25" }))
		expect(atOf(deta, "Iga1B25")).toBeNear(at, 1e-6)
	end
end)

test(
	"開始の途中の門前の危機（B41・B42）と討ち取りは、後へ回さず今までの位置のまま",
	function()
		local plan = KaishiKaiwa.planOf(SCENE, STAGE, {})
		local dekigoto: { Dekigoto } = {
			{ at = plan[2].at + 1, shurui = "Sekkin" },
			{ at = plan[5].at + 1, shurui = "Uchitori" },
		}
		local ima = nagasu(SENTO, dekigoto)
		local mae = nagasu({ sento = true, mawasu = false }, dekigoto)
		expect(ima).toEqual(mae)
		local ids = kaishiIds()
		-- 討ち取りは、待っている開始の行（物語の行）を追い越して、出している 1 本の次に出る（#213 の PM判断 2026-12-02
		-- 09:55「討ち取りは札の直後で、待っている目標の指示・台本の行より先」。前は待っている開始の行の後ろ）
		expect(idsOf(ima)).toEqual(
			tsunagu(
				{ ids[1], ids[2], "Iga1B41", "Iga1B42", ids[3], "Uchitori", ids[4], ids[5], ids[6] },
				{ "MokuhyoAun" }
			)
		)
		-- B25 を回しても、危機と討ち取りの位置は変わらない
		local awase = nagasu(SENTO, {
			dekigoto[1],
			{ at = plan[2].at + 2, shurui = "Shutsugen", jonin = "Aun" },
			dekigoto[2],
		})
		expect(idsOf(awase)).toEqual(
			tsunagu(
				{ ids[1], ids[2], "Iga1B41", "Iga1B42", ids[3], "Uchitori", ids[4], ids[5], ids[6] },
				{ "MokuhyoAun", "Iga1B25" }
			)
		)
	end
)

test(
	"開始の行の無いステージ（試験用ステージ）は、印のある行が無く、今までどおり",
	function()
		for _, entry in SenkyoSerifu.nagareruOf("Test") do
			expect(entry.kaishiGo).toBe(nil)
			expect(SenkyoSerifu.atoHeMawasu(entry, false)).toBe(false)
		end
		-- 開始の行が無ければ、戦闘の始まりで開始の段階が済むので、印があっても待たせない
		local okutta, _, state = server({ sento = false, stage = "Test" }, {})
		expect(Mokuhyo.kaishiSunda(state)).toBe(true)
		expect(okutta).toEqual({})
		expect(state.teiji).toEqual({})
	end
)
