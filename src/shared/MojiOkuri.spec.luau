--!strict
-- サーバーが画面へ送る名前と文の符号（#392）が、どのステージでも読む側の言語で組めるかを見張る。
--
-- - 日本語で解くと、符号にする前にサーバーが組んでいた名前と同じ
-- - 解いた文に符号（`@{`）が残らない（伊賀2・伊賀3・伊賀4 の、表に行の無い名前は日本語のまま出る）
-- - 伊賀1 は、英語で解いた名前と知らせの文に日本語の字が残らない
local ButaiJotai = require("./ButaiJotai")
local Characters = require("./Characters")
local DaiEnshutsu = require("./DaiEnshutsu")
local GundanNotice = require("./GundanNotice")
local Haichi = require("./Haichi")
local Hikei = require("./Hikei")
local HikeiHakka = require("./HikeiHakka")
local HikeiNotice = require("./HikeiNotice")
local Jonin = require("./Jonin")
local KyotenKiki = require("./KyotenKiki")
local LabelSentaku = require("./LabelSentaku")
local Moji = require("./Moji")
local RaishuNotice = require("./RaishuNotice")
local ShikiNotice = require("./ShikiNotice")
local Stages = require("./Stages")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 今の言語を en にして fn を呼び、終わったら（失敗しても）既定へ戻す
local function eigoDe(fn: () -> ())
	Moji.setGengo("en")
	local ok, err = pcall(fn)
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(err, 0)
	end
end

-- 日本語の字（かな・漢字・全角の記号）があるか（Moji.spec の英語の表の検査と同じ範囲）
local function nihongoAri(bun: string): boolean
	for _, code in utf8.codes(bun) do
		if
			(code >= 0x3000 and code <= 0x30FF)
			or (code >= 0x3400 and code <= 0x9FFF)
			or (code >= 0xFF00 and code <= 0xFFEF)
		then
			return true
		end
	end
	return false
end

local function fugoNashi(nani: string, bun: string)
	if string.find(bun, "@{", 1, true) then
		error(`{nani} の文「{bun}」に符号が残っている`, 0)
	end
end

local function eigoDake(nani: string, bun: string)
	fugoNashi(nani, bun)
	if nihongoAri(bun) then
		error(`{nani} の英語の文「{bun}」に日本語の字がある`, 0)
	end
end

-- 英語で遊べるようにするステージ（#390。伊賀1 と、同じ配置の比較用の定義）
local EIGO_STAGE = { Iga1 = true, Iga1Gundan = true }

-- 部隊の表示名の符号（ButaiService が足すときと同じ組み立て）と、符号にする前の日本語の名前
local function butaiNameOf(haichi: Haichi.Haichi, butai: Haichi.Butai): (string, string)
	if butai.jonin then
		return ButaiJotai.nameFugoOf(butai.id, Characters.senjoFugoOf(butai.jonin, butai.gun, false), false, nil),
			Characters.senjoNameOf(butai.jonin, butai.gun, false)
	end
	for _, kyoten in haichi.kyoten do
		if kyoten.id == butai.kyoten then
			return ButaiJotai.nameFugoOf(butai.id, nil, false, Haichi.kyotenFugoOf(kyoten)),
				`{kyoten.name or kyoten.id}の守備`
		end
	end
	return butai.id, butai.id
end

test(
	"上忍・首領・拠点・部隊の名前の符号は、どのステージでも日本語で前と同じ名前に解け、符号が残らない",
	function()
		local kazu = 0
		for stageId, haichi in Haichi.definitions do
			local stage = Stages.get(stageId)
			if not stage then
				continue
			end
			for _, entry in Jonin.entriesOf(haichi, stage) do
				kazu += 1
				local jonin = Jonin.new(entry, { x = 0, z = 0 }, 1)
				expect(Moji.toku(jonin.displayFugo, "ja")).toBe(jonin.displayName)
				fugoNashi(`{stageId} の {entry.id}`, Moji.toku(jonin.displayFugo, "en"))
			end
			for _, kyoten in haichi.kyoten do
				local fugo = Haichi.kyotenFugoOf(kyoten)
				expect(Moji.toku(fugo, "ja")).toBe(kyoten.name or kyoten.id)
				fugoNashi(`{stageId} の {kyoten.id}`, Moji.toku(fugo, "en"))
				-- 名札の名前を読む口（Attribute の値 → 今の言語の名前。名前が無ければ拠点 ID）
				expect(LabelSentaku.kyotenNameOf(fugo, kyoten.id)).toBe(kyoten.name or kyoten.id)
			end
			for _, butai in haichi.butai do
				local fugo, namae = butaiNameOf(haichi, butai)
				expect(Moji.toku(fugo, "ja")).toBe(namae)
				fugoNashi(`{stageId} の {butai.id}`, Moji.toku(fugo, "en"))
			end
		end
		expect(kazu > 0).toBe(true)
		expect(LabelSentaku.kyotenNameOf(nil, "Monzen")).toBe("Monzen")
		expect(LabelSentaku.kyotenNameOf("", "Monzen")).toBe("Monzen")
		expect(LabelSentaku.kyotenNameOf("門前", "Monzen")).toBe("門前")
	end
)

test(
	"伊賀1 の上忍・首領・拠点・部隊の名前は、英語で解くと日本語の字が残らない",
	function()
		for stageId in EIGO_STAGE do
			local haichi = Haichi.get(stageId) :: Haichi.Haichi
			local stage = Stages.get(stageId) :: Stages.Stage
			for _, entry in Jonin.entriesOf(haichi, stage) do
				local jonin = Jonin.new(entry, { x = 0, z = 0 }, 1)
				eigoDake(`{stageId} の {entry.id}`, Moji.toku(jonin.displayFugo, "en"))
			end
			for _, kyoten in haichi.kyoten do
				eigoDake(`{stageId} の {kyoten.id}`, Moji.toku(Haichi.kyotenFugoOf(kyoten), "en"))
			end
			for _, butai in haichi.butai do
				local fugo = butaiNameOf(haichi, butai)
				eigoDake(`{stageId} の {butai.id}`, Moji.toku(fugo, "en"))
			end
			-- 増援・付いてくる人物の隊・伏兵部隊の名前
			local karma = Characters.senjoFugoOf("Karma", "Tekigun", false)
			eigoDake("増援", Moji.toku(ButaiJotai.zoenNameFugoOf(karma), "en"))
			eigoDake("隊", Moji.toku(ButaiJotai.goeiNameFugoOf(Characters.nameFugoOf("Jin")), "en"))
			eigoDake("伏兵部隊", Moji.toku(ButaiJotai.nameFugoOf("F1", nil, true, nil), "en"))
		end
	end
)

test(
	"伊賀1 の知らせ（上忍の軍団・秘計・士気・拠点制圧・拠点の危機・実発火・来襲）は、符号の名前を受けて英語の文に組める",
	function()
		local haichi = Haichi.get("Iga1") :: Haichi.Haichi
		local stage = Stages.get("Iga1") :: Stages.Stage
		local kyoten: { string } = {}
		for _, each in haichi.kyoten do
			table.insert(kyoten, Haichi.kyotenFugoOf(each))
		end
		local sho: { Jonin.Jonin } = {}
		for _, entry in Jonin.entriesOf(haichi, stage) do
			table.insert(sho, Jonin.new(entry, { x = 0, z = 0 }, 1))
		end
		expect(#sho > 0 and #kyoten >= 3).toBe(true)
		eigoDe(function()
			for _, jonin in sho do
				-- 上忍の軍団の知らせ（窮地の Kyuchi・Utareta は伊賀3 の知らせで、弱体の名前は #420）
				for _, kind in { "Taihi", "Saishutsugeki", "Fuka", "Tettai", "Kikan", "Uchitori", "Kyoteki" } do
					for _, saki in { kyoten[2], nil :: any } do
						local okutta: GundanNotice.Notice = {
							kind = kind :: any,
							name = jonin.displayFugo,
							gun = jonin.gun,
							yobihei = 12,
							saki = saki,
							id = jonin.id,
						}
						expect(GundanNotice.isNotice(okutta)).toBe(true)
						local notice = GundanNotice.yomu(okutta)
						eigoDake(`{kind} の名前`, notice.name)
						eigoDake(`{kind} の見出し`, GundanNotice.titleOf(notice))
						eigoDake(`{kind} の添える文`, GundanNotice.detailOf(notice))
						-- 受けた所で解かなくても、文に組めば符号は残らない
						eigoDake(`{kind} の見出し（符号のまま）`, GundanNotice.titleOf(okutta))
					end
				end
				eigoDake(
					"撃破のまとめ",
					GundanNotice.uchitoriTitleOf({ names = { Moji.toku(jonin.displayFugo), "Karma" }, kazu = 2 } :: any)
				)
				-- 秘計の知らせ（発動・打ち消し・時間切れ・受けた）
				for id in Hikei.definitions do
					for _, kind in { "Hatsudo", "Uchikeshi", "Kigengire" } do
						local okutta: HikeiNotice.Notice = {
							kind = kind :: any,
							hikei = id,
							userName = jonin.displayFugo,
							gun = jonin.gun,
							reason = nil,
						}
						expect(HikeiNotice.isNotice(okutta)).toBe(true)
						local notice = HikeiNotice.yomu(okutta)
						eigoDake(`{id} {kind} の見出し`, HikeiNotice.titleOf(notice))
						eigoDake(`{id} {kind} の添える文`, HikeiNotice.detailOf(notice))
						eigoDake(`{id} {kind} の区切り`, table.concat(HikeiNotice.detailKugiriOf(notice)))
					end
				end
			end
			-- 秘計の失敗の理由
			for _, reason in Hikei.useFailures do
				local notice: HikeiNotice.Notice =
					{ kind = "Shippai", hikei = nil, userName = "Player1", gun = "Mikatagun", reason = reason }
				eigoDake(`失敗 {reason} の見出し`, HikeiNotice.titleOf(notice))
				eigoDake(`失敗 {reason}`, HikeiNotice.detailOf(notice))
				eigoDake(`失敗 {reason} の短い文`, HikeiNotice.failureTanbun[reason])
			end
			-- プレイヤーの名前はそのまま出る
			local honnin = HikeiNotice.yomu({
				kind = "Hatsudo",
				hikei = "Fukuhei",
				userName = "Player1",
				gun = "Mikatagun",
				reason = nil,
			})
			expect(HikeiNotice.detailOf(honnin)).toBe("Player1 activated it")
			-- 士気
			for _, kind in { "Josho", "Saikocho", "Kawarazu" } do
				for _, gun in { "Mikatagun", "Tekigun" } do
					eigoDake(`士気 {kind}`, ShikiNotice.titleOf({ kind = kind, gun = gun } :: any, "Mikatagun"))
				end
			end
			-- 拠点制圧・拠点の危機・実発火の帯（名前は Attribute の符号を読む口を通す）
			local names: { string } = {}
			for index, fugo in kyoten do
				names[index] = LabelSentaku.kyotenNameOf(fugo, "X")
				eigoDake("拠点の名前", names[index])
			end
			for kazu = 1, 3 do
				local narabi = table.move(names, 1, kazu, 1, {})
				local title, detail = DaiEnshutsu.seiatsuTextOf(narabi)
				eigoDake("拠点制圧の見出し", title)
				eigoDake("拠点制圧の添える文", detail)
				eigoDake("拠点の危機", KyotenKiki.matomeTitleOf(narabi))
				-- 符号のまま渡しても、文に組めば残らない
				eigoDake(
					"拠点の危機（符号のまま）",
					KyotenKiki.matomeTitleOf(table.move(kyoten, 1, kazu, 1, {}))
				)
			end
			for kind in HikeiHakka.MEI do
				local id = if kind == "Kishu" then "Fukuhei" else "Bakuhawana"
				for _, mei in { kyoten[1], nil :: any } do
					local moji = HikeiHakka.mojiOf(
						{ kind = kind, hikei = id, kyoten = if mei then "Monzen" else nil } :: any,
						mei
					)
					if moji then
						eigoDake(`実発火 {kind}`, `{moji.mei} {moji.fuda or ""} {moji.setsumei or ""}`)
					end
				end
			end
			-- 来襲（伊賀1 では出ないが、同じ仕組み）
			local raishu = RaishuNotice.of("Iga1", "Fumoto", "Tekigun", nil) :: RaishuNotice.Notice
			eigoDake("来襲", RaishuNotice.titleOf(RaishuNotice.yomu(raishu)))
		end)
	end
)

test(
	"日本語では、符号の名前を受けた知らせの文が、名前をそのまま受けた時と同じ",
	function()
		local karma = Characters.senjoFugoOf("Karma", "Tekigun", false)
		local hayate = Characters.senjoFugoOf("Hayate", "Mikatagun", true)
		local monzen = Haichi.kyotenFugoOf((Haichi.get("Iga1") :: Haichi.Haichi).kyoten[2])
		expect(Moji.toku(monzen)).toBe("門前")
		local taihi = GundanNotice.yomu({
			kind = "Saishutsugeki",
			name = karma,
			gun = "Tekigun",
			yobihei = 30,
			saki = monzen,
			id = "G1",
		})
		expect(taihi.name).toBe("カルマ")
		expect(taihi.saki).toBe("門前")
		expect(GundanNotice.titleOf(taihi)).toBe("カルマが再出撃")
		expect(GundanNotice.detailOf(taihi)).toBe("門前から ・ 予備兵 30")
		local hatsudo = HikeiNotice.yomu({
			kind = "Hatsudo",
			hikei = "Fukuhei",
			userName = hayate,
			gun = "Mikatagun",
			reason = nil,
		})
		expect(hatsudo.userName).toBe("味方首領 ハヤテ")
		expect(HikeiNotice.detailOf(hatsudo)).toBe("味方首領 ハヤテが発動")
		-- まとめた名前（窮地の知らせ）は、符号を並べた符号で送る
		local rei = Characters.senjoFugoOf("KariRei", "Mikatagun", false)
		local shion = Characters.senjoFugoOf("KariShion", "Mikatagun", false)
		expect(Moji.toku(GundanNotice.kyuchiNameFugoOf({ rei, shion }))).toBe(
			GundanNotice.kyuchiNameOf({ "令", "紫苑" })
		)
		expect(Moji.toku(GundanNotice.matomeNameFugoOf({ karma, rei, shion }))).toBe(
			GundanNotice.matomeNameOf({ "カルマ", "令", "紫苑" })
		)
	end
)
