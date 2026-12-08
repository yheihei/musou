--!strict
-- 伊賀2「伊賀の城 炎上」（Iga2Shin）で通る画面の文字が、文の表（MojiHyo）にあるかを見張る（#418）。
-- 日本語の画面は今までどおり定義の文で出て、英語の画面は表の英語で出る（日本語の字が残らない）。
--
-- - 段の指示（目標の行・知らせの並びに残す今の段の目標）は、表のキーが `Serifu.` + 台詞 ID（Serifu.keyOf）。行は MojiHyoHud
-- - 名前（ステージ・拠点・上忍と首領・付いてくる人物・無限の追手・部隊）と、知らせ・決着の帯・リザルトの理由は、伊賀1 と
--   同じ口（符号で送り、受けた所で解く。#392）を通る。ここでは、伊賀2 の定義を回して英語に日本語の字が残らないことを見る
-- - 台詞の枠の文（開始・戦闘中・救出・一時退避・脱出の締め）は見ない（#419）
-- - 伊賀3・伊賀4 の段の指示は英訳がまだ無くてよい（#420）が、符号やキーをそのまま画面に出さない
local ButaiJotai = require("./ButaiJotai")
local Characters = require("./Characters")
local Dankai = require("./Dankai")
local GundanNotice = require("./GundanNotice")
local Haichi = require("./Haichi")
local Jonin = require("./Jonin")
local Ketchaku = require("./Ketchaku")
local KyotenKiki = require("./KyotenKiki")
local Moji = require("./Moji")
local MojiHyo = require("./MojiHyo")
local MojiHyoHud = require("./MojiHyoHud")
local OiteMugen = require("./OiteMugen")
local RaishuNotice = require("./RaishuNotice")
local RemoteSchema = require("./RemoteSchema")
local ResultMessage = require("./ResultMessage")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local STAGE = "Iga2Shin"
-- 段の指示の行のキーの頭（Serifu.keyOf の形）
local DAN_ATAMA = "Serifu.DankaiIga2Shin"

-- 今の言語を en にして fn を呼び、終わったら（失敗しても）既定へ戻す
local function eigoDe(fn: () -> ())
	Moji.setGengo("en")
	local ok, err = pcall(fn)
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(err, 0)
	end
end

-- warn を集めながら fn を呼び、終わったら（失敗しても）warn の口と覚えを元へ戻す。返すのは出た warn の並び
local function warnWoAtsumeru(fn: () -> ()): { string }
	local deta: { string } = {}
	Moji.setWarn(function(message: string)
		table.insert(deta, message)
	end)
	Moji.wasureru()
	local ok, err = pcall(fn)
	Moji.setWarn(nil)
	Moji.wasureru()
	if not ok then
		error(err, 0)
	end
	return deta
end

-- 英語の画面に出す文 bun に、日本語の字（かな・漢字・全角の記号）と、符号・キーが残っていない
local function eigoDake(nani: string, bun: string)
	if #bun == 0 then
		error(`{nani} の英語の文が空`, 0)
	end
	if string.find(bun, "@{", 1, true) then
		error(`{nani} の英語の文「{bun}」に符号が残っている`, 0)
	end
	for _, code in utf8.codes(bun) do
		local nihongo = (code >= 0x3000 and code <= 0x30FF)
			or (code >= 0x3400 and code <= 0x9FFF)
			or (code >= 0xFF00 and code <= 0xFFEF)
		if nihongo then
			error(`{nani} の英語の文「{bun}」に日本語の字がある`, 0)
		end
	end
end

-- 符号 fugo が、日本語で namae、英語で日本語の字の無い文になる
local function namaeWoMiru(nani: string, fugo: string, namae: string)
	if Moji.toku(fugo, "ja") ~= namae then
		error(`{nani} の日本語「{Moji.toku(fugo, "ja")}」が定義の「{namae}」と違う`, 0)
	end
	eigoDake(nani, Moji.toku(fugo, "en"))
end

local function stageOf(): Stages.Stage
	return Stages.get(STAGE) :: Stages.Stage
end

local function haichiOf(): Haichi.Haichi
	return Haichi.get(STAGE) :: Haichi.Haichi
end

local function teigiOf(): Dankai.Teigi
	return Dankai.get(STAGE) :: Dankai.Teigi
end

test(
	"伊賀2 の段の指示は、表の日本語が台詞の定義と 1 文字も違わず、英語の行がある",
	function()
		local dan = teigiOf().dan
		expect(#dan).toBe(10)
		local aru: { [string]: boolean } = {}
		for _, each in dan do
			local key = Serifu.keyOf(each.mokuhyo)
			local text = Serifu.textOf(each.mokuhyo)
			if text == nil then
				error(`段 {each.id} の指示 {each.mokuhyo} が台詞の定義に無い`, 0)
			end
			if MojiHyo.ja[key] ~= text then
				error(
					`{key} の日本語「{tostring(MojiHyo.ja[key])}」が台詞の定義の「{text}」と違う`,
					0
				)
			end
			local eigo = MojiHyo.en[key]
			if eigo == nil then
				error(`{key} が en の表に無い`, 0)
			end
			eigoDake(key, eigo)
			-- 印字できる ASCII だけで、余った空白が無い
			if string.match(eigo, "^[\32-\126]+$") == nil then
				error(`{key} の英語「{eigo}」に ASCII でない字がある`, 0)
			end
			if string.match(eigo, "^%s") or string.match(eigo, "%s$") or string.find(eigo, "  ", 1, true) then
				error(`{key} の英語「{eigo}」の空白が余っている`, 0)
			end
			-- サーバーが目標の文の Attribute に書く値（Serifu.fugoOf）を、受けた画面が解く
			local fugo = Serifu.fugoOf(each.mokuhyo) :: string
			expect(Moji.fugoKa(fugo)).toBe(true)
			expect(Moji.toku(fugo, "ja")).toBe(text)
			expect(Moji.toku(fugo, "en")).toBe(eigo)
			expect(Dankai.hyojiBunOf(fugo)).toBe(text)
			aru[key] = true
		end
		-- 表の伊賀2 の段の指示の行は、どれも今の段の表にある（消えた段の行を残さない）
		local kazu = 0
		for _, gyo in MojiHyoHud do
			if string.sub(gyo[1], 1, #DAN_ATAMA) == DAN_ATAMA then
				kazu += 1
				if not aru[gyo[1]] then
					error(`{gyo[1]} は伊賀2 の段の表の指示でない`, 0)
				end
			end
		end
		expect(kazu).toBe(#dan)
	end
)

test("英語の画面では、伊賀2 の目標の行と知らせの並びの目標が英語で出る", function()
	eigoDe(function()
		local function hyoji(id: string): string
			return Dankai.hyojiBunOf(Serifu.fugoOf(id) :: string)
		end
		expect(hyoji("DankaiIga2ShinShurai")).toBe("Allied Base: defeat Sakuya and Kohaku!")
		expect(hyoji("DankaiIga2ShinYonban")).toBe("Capture Fort 4!")
		expect(hyoji("DankaiIga2ShinGoban")).toBe("Advance through Gate 2 to Fort 5!")
		expect(hyoji("DankaiIga2ShinGobanGekiha")).toBe("Defeat Ganzi and 2 Jonin. Save Yui!")
		expect(hyoji("DankaiIga2ShinNanaban")).toBe("Advance through Gate 3 to Fort 7!")
		expect(hyoji("DankaiIga2ShinNanabanGekiha")).toBe("Defeat Ganzi, Sakuya, and Kohaku!")
		expect(hyoji("DankaiIga2ShinKyushutsu")).toBe("Capture Forts 9 & 10. Save Shion & Anne!")
		expect(hyoji("DankaiIga2ShinWana")).toBe("Escape through the last gate!")
		expect(hyoji("DankaiIga2ShinWanaGekiha")).toBe("Defeat all 3 Ganzi!")
		expect(hyoji("DankaiIga2ShinDasshutsu")).toBe("Hurry to the Escape Point via Gate 6!")
	end)
	-- 既定の言語（日本語）へ戻ると、今までどおりの文
	expect(Dankai.hyojiBunOf(Serifu.fugoOf("DankaiIga2ShinShurai") :: string)).toBe(
		"味方拠点の咲耶と狐白を撃破せよ！"
	)
end)

test(
	"伊賀2 の段の指示の英語は、スマホの知らせの並びの見出し 1 行の目安（42 字）より長くしない",
	function()
		-- 知らせの並びの見出しは幅 294・字の下限 14 の 1 行（HikeiNoticeController の showPanel。749×388 でも同じ設計の幅）。
		-- 太字の英語は 14 の大きさで 1 字あたり約 7 なので、42 字までを目安にする（docs/i18n/hud.md の「段階の目標（伊賀2）」。
		-- 実際の幅は Studio の TextFits で見る。ここは、訳を足す時に長い文を入れないための目安）
		for _, gyo in MojiHyoHud do
			if string.sub(gyo[1], 1, #DAN_ATAMA) == DAN_ATAMA and #gyo[3] > 42 then
				error(`{gyo[1]} の英語「{gyo[3]}」が {#gyo[3]} 字ある`, 0)
			end
		end
	end
)

test(
	"ほかのステージの段の指示は、英訳が無くても、英語の画面に符号やキーをそのまま出さない",
	function()
		local nai = 0
		local deta = warnWoAtsumeru(function()
			for stageId, teigi in Dankai.definitions do
				for _, dan in teigi.dan do
					local nani = `{stageId} の段 {dan.id}`
					local fugo = Serifu.fugoOf(dan.mokuhyo)
					if fugo == nil then
						error(`{nani} の指示 {dan.mokuhyo} が台詞の定義に無い`, 0)
					end
					local text = Serifu.textOf(dan.mokuhyo) :: string
					local key = Serifu.keyOf(dan.mokuhyo)
					local bun = Moji.toku(fugo :: string, "en")
					if string.find(bun, "@{", 1, true) or bun == key or string.find(bun, key, 1, true) then
						error(`{nani} の英語の画面の文「{bun}」に符号かキーが出ている`, 0)
					end
					if MojiHyo.en[key] == nil then
						-- 表に行の無い指示は、定義の日本語のまま（差込の kawari）
						nai += 1
						expect(bun).toBe(text)
					else
						expect(bun).toBe(MojiHyo.en[key])
					end
					-- 日本語の画面は、行があっても無くても定義の文
					expect(Moji.toku(fugo :: string, "ja")).toBe(text)
				end
			end
			-- 差し替えた目標の文の合図（画面に出さない ID）も、符号のまま出ない
			local kae = Serifu.fugoOf(Dankai.KAE_MOKUHYO) :: string
			expect(Moji.toku(kae, "en")).toBe(Serifu.textOf(Dankai.KAE_MOKUHYO))
			nai += 1
		end)
		-- 英訳の無い行は、行ごとに 1 回だけ知らせる（日本語の画面では知らせない）
		expect(#deta).toBe(nai)
	end
)

test(
	"伊賀2 のステージ・拠点・上忍と首領・付いてくる人物・追手・部隊の名前は、日本語で定義のまま、英語に日本語の字が無い",
	function()
		local stage, haichi, teigi = stageOf(), haichiOf(), teigiOf()
		namaeWoMiru("ステージの名前", Moji.namaeFugo(`Stage.{STAGE}.Name`, stage.displayName), stage.displayName)
		expect(Moji.hiku("en", `Stage.{STAGE}.Name`)).toBe("Iga Castle Ablaze")
		-- 拠点の名前と、拠点の守備の部隊の名前
		expect(#haichi.kyoten).toBe(14)
		for _, kyoten in haichi.kyoten do
			local fugo = Haichi.kyotenFugoOf(kyoten)
			namaeWoMiru(`拠点 {kyoten.id}`, fugo, kyoten.name or kyoten.id)
			local shubi = ButaiJotai.nameFugoOf(`Shubi{kyoten.id}`, nil, false, fugo)
			expect(Moji.toku(shubi, "ja")).toBe(`{kyoten.name}の守備`)
			eigoDake(`拠点 {kyoten.id} の守備の部隊`, Moji.toku(shubi, "en"))
		end
		-- 配置の部隊を率いる上忍と首領（戦場の名前。頭上の名札・ミニマップの詳細・知らせの差込）と、その増援の部隊
		local kazu = 0
		for _, entry in Jonin.entriesOf(haichi, stage) do
			kazu += 1
			local jonin = Jonin.new(entry, { x = 0, z = 0 })
			namaeWoMiru(`上忍 {entry.id}`, jonin.displayFugo, jonin.displayName)
			eigoDake(`上忍 {entry.id} の増援`, Moji.toku(ButaiJotai.zoenNameFugoOf(jonin.displayFugo), "en"))
			-- ミニマップの丸の頭文字（Characters.initialOf。行の無い人物は英語の名前の 1 文字目）
			local initial = MojiHyo.en[`Character.{entry.id}.Initial`]
			if initial ~= nil then
				eigoDake(`上忍 {entry.id} の頭文字`, initial)
			end
		end
		expect(kazu > 0).toBe(true)
		-- ステージの定義の NPC（段で出る将・追手）
		for _, id in stage.npcs or {} do
			local character = Characters.get(id) :: Characters.Character
			namaeWoMiru(`NPC {id}`, Characters.nameFugoOf(id), character.displayName)
		end
		-- 付いてくる人物（名札・瀕死の知らせ・決着の帯）と、その部隊（「令の隊」）
		expect(#(teigi.tsuiju or {})).toBe(5)
		for _, hito in teigi.tsuiju or {} do
			local character = Characters.get(hito.id) :: Characters.Character
			local fugo = Characters.nameFugoOf(hito.id)
			namaeWoMiru(`付いてくる人物 {hito.id}`, fugo, character.displayName)
			local tai = ButaiJotai.goeiNameFugoOf(fugo)
			expect(Moji.toku(tai, "ja")).toBe(`{character.displayName}の隊`)
			eigoDake(`付いてくる人物 {hito.id} の隊`, Moji.toku(tai, "en"))
		end
		-- 無限の追手の枠の将
		local waku = OiteMugen.wakuOf(STAGE) :: OiteMugen.WakuHyo
		local oite = 0
		for _, narabi in { waku.mumei, waku.namae } do
			for _, each in narabi do
				oite += 1
				local character = Characters.get(each.jonin) :: Characters.Character
				namaeWoMiru(
					`追手 {each.jonin}`,
					Characters.senjoFugoOf(each.jonin, each.gun, false),
					character.displayName
				)
			end
		end
		expect(oite).toBe(4)
	end
)

test("伊賀2 で出る知らせは、英語の画面で日本語の字が残らない", function()
	local stage, haichi, teigi = stageOf(), haichiOf(), teigiOf()
	eigoDe(function()
		-- 上忍の軍団の知らせ（撃破・一時退避・再出撃・撤退・強敵）。名前と拠点は符号で届き、受けた所で解く
		local saki = Haichi.kyotenFugoOf(haichi.kyoten[1])
		for _, entry in Jonin.entriesOf(haichi, stage) do
			local jonin = Jonin.new(entry, { x = 0, z = 0 })
			for _, kind in GundanNotice.kinds do
				local notice = GundanNotice.yomu({
					kind = kind,
					name = jonin.displayFugo,
					gun = entry.gun,
					yobihei = 12,
					saki = saki,
				})
				eigoDake(`{entry.id} の知らせ {kind}`, GundanNotice.titleOf(notice))
				local detail = GundanNotice.detailOf(notice)
				if detail ~= "" then
					eigoDake(`{entry.id} の知らせ {kind} の添える文`, detail)
				end
			end
		end
		-- 無限の追手の来襲（出撃する拠点の名前）
		local oite = teigi.oiteMugen :: Dankai.OiteMugen
		local raishu = RaishuNotice.of(STAGE, oite.kyoten, "Tekigun")
		expect(raishu ~= nil).toBe(true)
		expect(RaishuNotice.titleOf(RaishuNotice.yomu(raishu :: RaishuNotice.Notice))).toBe(
			"Reinforcements incoming from Fort 8!"
		)
		-- 守る人物（付いてくる人物）の瀕死と、拠点の危機（「<名前>が危ない！ 救援を」）
		for _, hito in teigi.tsuiju or {} do
			eigoDake(`{hito.id} の瀕死の知らせ`, KyotenKiki.titleOf(Characters.nameOf(hito.id)))
		end
		for _, kyoten in haichi.kyoten do
			eigoDake(`{kyoten.id} の危機の知らせ`, KyotenKiki.titleOf(Haichi.kyotenNameOf(kyoten)))
		end
		expect(KyotenKiki.titleOf(Characters.nameOf("KariRei"))).toBe("Rei is in danger! Send help")
	end)
	expect(Moji.gengo()).toBe(Moji.KITEI)
end)

test(
	"伊賀2 の決着の帯とリザルトの理由は、日本語で今までどおり、英語に日本語の字が無い",
	function()
		local stage, teigi = stageOf(), teigiOf()
		-- 勝ち（脱出）
		expect(teigi.shori).toBe("Dasshutsu")
		local kachi = Ketchaku.planOf(stage, true, "Dasshutsu", nil)
		expect(Moji.toku(kachi.title :: string, "ja")).toBe("伊賀軍勝利")
		expect(Moji.toku(kachi.title :: string, "en")).toBe("Iga Victory")
		expect(kachi.sub).toBe(nil)
		expect(MojiHyo.ja["Result.Reason.Dasshutsu"]).toBe("城を脱出した")
		expect(MojiHyo.en["Result.Reason.Dasshutsu"]).toBe("Escaped the castle")
		-- 負け。守る人物が倒れた（GoeiShibo）は人物ごと、ソロで倒れた（SoloShibo）は操作キャラクター
		local make: { { riyu: RemoteSchema.ResultReason, hito: { string } } } = {
			{ riyu = "MikatagunShuryoGekiha", hito = { "" } },
			{ riyu = "MikatagunHonjinKanraku", hito = { "" } },
			{ riyu = "HeiryokuZero", hito = { "" } },
			{ riyu = "TimeUp", hito = { "" } },
			{ riyu = "SoloShibo", hito = { "", "Jin", "Torika", "Sekishusai", "KanaOni" } },
			{ riyu = "GoeiShibo", hito = { "", "KariRei", "KariYui", "KariAnne", "KariShion", "Atoza" } },
		}
		for _, each in make do
			for _, hito in each.hito do
				local plan = Ketchaku.planOf(stage, false, each.riyu, if hito == "" then nil else hito)
				local nani = `負け {each.riyu} {hito}`
				eigoDake(nani, Moji.toku(plan.title :: string, "en"))
				expect(Moji.toku(plan.sub :: string, "ja")).toBe("風魔軍勝利")
				expect(Moji.toku(plan.sub :: string, "en")).toBe("Fuma Victory")
			end
			local key = `Result.Reason.{each.riyu}`
			if MojiHyo.ja[key] == nil or MojiHyo.en[key] == nil then
				error(`{key} が表に無い`, 0)
			end
			eigoDake(key, MojiHyo.en[key])
		end
		expect(Moji.toku(Ketchaku.planOf(stage, false, "MikatagunShuryoGekiha", nil).title :: string, "ja")).toBe(
			"ハヤテ敗走！"
		)
		expect(Moji.toku(Ketchaku.planOf(stage, false, "GoeiShibo", "KariRei").title :: string, "en")).toBe(
			"Rei Went Down!"
		)
		-- リザルトの理由の文を引く口（表に無い理由はそのまま返す）
		expect(ResultMessage.reasonOf("Dasshutsu")).toBe("城を脱出した")
		eigoDe(function()
			expect(ResultMessage.reasonOf("Dasshutsu")).toBe("Escaped the castle")
			expect(ResultMessage.reasonOf("GoeiShibo")).toBe("The ally you were guarding went down")
		end)
	end
)
