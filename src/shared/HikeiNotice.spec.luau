--!strict
local Hikei = require("./Hikei")
local HikeiNotice = require("./HikeiNotice")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function notice(kind: HikeiNotice.Kind, hikei: string?, reason: Hikei.UseFailure?): HikeiNotice.Notice
	return { kind = kind, hikei = hikei, userName = "刃", gun = "Mikatagun", reason = reason }
end

test("失敗の理由のすべてに画面に出す文がある", function()
	for _, failure in Hikei.useFailures do
		expect(#(HikeiNotice.failureMessages[failure] or "") > 0).toBe(true)
	end
end)

test("見出しは秘計の名前で、秘計の無い失敗は「秘計」", function()
	expect(HikeiNotice.titleOf(notice("Hatsudo", "Kishinka"))).toBe("鬼神化")
	expect(HikeiNotice.titleOf(notice("Shippai", nil, "NoSlot"))).toBe("秘計")
end)

test("発動・打ち消し・期限切れは発動者の名前を、失敗は理由を添える", function()
	expect(HikeiNotice.detailOf(notice("Hatsudo", "Kishinka"))).toBe("刃が発動")
	expect(HikeiNotice.detailOf(notice("Uchikeshi", "Kishinka"))).toBe("刃の効果が打ち消された")
	expect(HikeiNotice.detailOf(notice("Kigengire", "Kishinka"))).toBe("刃の効果が切れた")
	expect(HikeiNotice.detailOf(notice("Shippai", "Kishinka", "NotBattle"))).toBe("戦闘中だけ使えます")
end)

test(
	"敵が近すぎて伏兵を置けなかったときは、見出しの「伏兵」に理由だけを添える（#113）",
	function()
		local nearTeki = notice("Shippai", "Fukuhei", "NearTeki")
		expect(HikeiNotice.isNotice(nearTeki)).toBe(true)
		expect(HikeiNotice.titleOf(nearTeki)).toBe("伏兵")
		expect(HikeiNotice.detailOf(nearTeki)).toBe("敵が近すぎて設置できません")
	end
)

test("正しい形の知らせだけを受け付ける", function()
	expect(HikeiNotice.isNotice(notice("Hatsudo", "Kishinka"))).toBe(true)
	expect(HikeiNotice.isNotice(notice("Shippai", nil, "NoSlot"))).toBe(true)
	expect(HikeiNotice.isNotice(nil)).toBe(false)
	expect(HikeiNotice.isNotice("Hatsudo")).toBe(false)
	expect(HikeiNotice.isNotice(notice("Hatsudo", nil))).toBe(false)
	expect(HikeiNotice.isNotice(notice("Hatsudo", "Musou"))).toBe(false)
	expect(HikeiNotice.isNotice(notice("Shippai", "Kishinka"))).toBe(false)
	local wrongGun = notice("Hatsudo", "Kishinka") :: any
	wrongGun.gun = "Igagun"
	expect(HikeiNotice.isNotice(wrongGun)).toBe(false)
	local noName = notice("Hatsudo", "Kishinka") :: any
	noName.userName = nil
	expect(HikeiNotice.isNotice(noName)).toBe(false)
end)

-- 秘計の知らせの枠の意匠（#182 の HUD 監査の 17）。枠を作るクライアントの部品の書き方を読んで確かめる
test(
	"秘計の知らせの枠は HUD の一時の知らせの意匠（墨の地・薄い金属の縁）で作り、古い意匠（灰色の地・角の丸み 8）を使わず、消すときは縁も薄くする",
	function()
		local source = testkit.readFile("src/client/Controllers/HikeiNoticeController.luau") :: string
		expect(source ~= nil).toBe(true)
		for _, line in { "local panel = HudIsho.shirase({", 'elseif child:IsA("UIStroke") then' } do
			if not string.find(source, line, 1, true) then
				error(`HikeiNoticeController.luau に「{line}」が無い`)
			end
		end
		for _, old in { "Ui.Color.Panel", "UDim.new(0, 8)" } do
			if string.find(source, old, 1, true) then
				error(`HikeiNoticeController.luau に古い意匠の「{old}」が残る`)
			end
		end
	end
)

test(
	"上忍と首領の秘計の知らせは、使い手を軍と役目の表記つきの名前で書き、どのステージの持ち込みでも一番狭い知らせの行に入る",
	function()
		local BattleStatus = require("./BattleStatus")
		local Characters = require("./Characters")
		local Gun = require("./Gun")
		local Haichi = require("./Haichi")
		local Jonin = require("./Jonin")
		local Stages = require("./Stages")
		local TouchLayout = require("./TouchLayout")
		-- 知らせの2行目（HikeiNoticeController の Detail）の幅は、知らせ1件の幅から左の帯と余白（6 + 20）を除いた幅。
		-- 一番狭いのは、タッチの配置で左の秘計の枚に近づく画面（文字は読める下限で止めた倍率で縮めるので、設計の大きさで比べる）
		local narrowest = 320
		for width = 560, 2600, 40 do
			for height = 240, 1100, 20 do
				if width >= height then
					narrowest = math.min(narrowest, TouchLayout.compute(width, height).hikeiNoticeWidth)
				end
			end
		end
		local rowWidth = narrowest - 26
		local function check(text: string)
			local estimate = BattleStatus.textWidth(text, 14)
			if estimate > rowWidth then
				error(
					`「{text}」（{estimate} ピクセル）が一番狭い知らせの行 {rowWidth} に入らない`
				)
			end
		end
		local users = {}
		for stageId, haichi in Haichi.definitions do
			local mochikomi = haichi.mochikomi or {}
			for _, item in Jonin.entriesOf(haichi, Stages.get(stageId) :: Stages.Stage) do
				if mochikomi[item.id] then
					local name = Jonin.new(item, { x = 0, z = 0 }).displayName
					users[name] = true
					for _, kind in { "Hatsudo", "Uchikeshi", "Kigengire" } :: { HikeiNotice.Kind } do
						local text = HikeiNotice.detailOf({
							kind = kind,
							hikei = "Kishinka",
							userName = name,
							gun = item.gun,
							reason = nil,
						})
						-- 名前は文の頭に出す（行の終わりから省くので、表記は切れない）
						expect(string.sub(text, 1, #name)).toBe(name)
						check(text)
					end
				end
			end
		end
		-- 秘計を持ち込む敵軍の上忍と首領（伊賀1・敗北確認と試験用ステージ。伊賀3 の於兎の伏兵と宇迦の大火計は、窮地に
		-- 置き換えて外した。#339・#342）
		expect(users).toEqual({
			["上忍1"] = true,
			["上忍2"] = true,
			["敵首領"] = true,
		})
		expect(HikeiNotice.detailOf(notice("Hatsudo", "Kishinka"))).toBe("刃が発動")
		-- どのキャラクターの名前も、表記つきの名前の部分は一番狭い行に入る
		for id in Characters.definitions do
			for _, gun in Gun.list do
				for _, shuryo in { false, true } do
					check(Characters.senjoNameOf(id, gun, shuryo))
				end
			end
		end
	end
)

test(
	"添える文の区切りは、つなぐと添える文になる（発動者の名前と助詞の後・文節の間で折り返す。#144）",
	function()
		for _, kind in HikeiNotice.kinds do
			if kind == "Shippai" then
				continue
			end
			local each: HikeiNotice.Notice =
				{ kind = kind, hikei = "Kishinka", userName = "Player1", gun = "Mikatagun" }
			expect(table.concat(HikeiNotice.detailKugiriOf(each))).toBe(HikeiNotice.detailOf(each))
		end
		for _, failure in Hikei.useFailures do
			local each: HikeiNotice.Notice =
				{ kind = "Shippai", hikei = "Kishinka", userName = "Player1", gun = "Mikatagun", reason = failure }
			local kugiri = HikeiNotice.detailKugiriOf(each)
			expect(table.concat(kugiri)).toBe(HikeiNotice.detailOf(each))
			expect(#kugiri >= 2).toBe(true)
		end
		local uchikeshi: HikeiNotice.Notice =
			{ kind = "Uchikeshi", hikei = "Kishinka", userName = "Player1", gun = "Mikatagun" }
		local kugiri = HikeiNotice.detailKugiriOf(uchikeshi)
		expect(kugiri[1]).toBe("Player1の")
		expect(kugiri[2]).toBe("効果が")
		expect(kugiri[3]).toBe("打ち消された")
		-- 理由の無い失敗は 1 つのまま
		local nashi: HikeiNotice.Notice = { kind = "Shippai", userName = "Player1", gun = "Mikatagun" }
		expect(table.concat(HikeiNotice.detailKugiriOf(nashi))).toBe("使えません")
	end
)

test("比較用の候補 E を試すかは、本人の Attribute の値が先で、無ければ既定", function()
	expect(HikeiNotice.eKohoOf("E", false)).toBe(true)
	expect(HikeiNotice.eKohoOf("Off", true)).toBe(false)
	expect(HikeiNotice.eKohoOf(nil, false)).toBe(false)
	expect(HikeiNotice.eKohoOf(nil, true)).toBe(true)
	expect(HikeiNotice.parseKoho("e")).toBe("E")
	expect(HikeiNotice.parseKoho("E")).toBe("E")
	expect(HikeiNotice.parseKoho("OFF")).toBe("Off")
	expect(HikeiNotice.parseKoho("x")).toBe(nil)
	expect(HikeiNotice.parseKoho(nil)).toBe(nil)
end)

test(
	"比較用の候補は E・F・EF（両方）・off。F だけなら E は試さず、E だけなら F は試さない",
	function()
		expect(HikeiNotice.parseKoho("f")).toBe("F")
		expect(HikeiNotice.parseKoho("EF")).toBe("EF")
		expect(HikeiNotice.parseKoho("e+f")).toBe("EF")
		expect(HikeiNotice.eKohoOf("EF", false)).toBe(true)
		expect(HikeiNotice.eKohoOf("F", true)).toBe(false)
		expect(HikeiNotice.fKohoOf("F", false)).toBe(true)
		expect(HikeiNotice.fKohoOf("EF", false)).toBe(true)
		expect(HikeiNotice.fKohoOf("E", true)).toBe(false)
		expect(HikeiNotice.fKohoOf("Off", true)).toBe(false)
		expect(HikeiNotice.fKohoOf(nil, false)).toBe(false)
		expect(HikeiNotice.fKohoOf(nil, true)).toBe(true)
	end
)

test(
	"比較用の切り替え（分類・操作との対応づけ・ジャンプ）は、本人の Attribute の値が先で、無ければ既定",
	function()
		local name, value = HikeiNotice.parseShiken("bunrui", "ON")
		expect(name).toBe("HikeiNoticeBunrui")
		expect(value).toBe("On")
		name, value = HikeiNotice.parseShiken("Sousa", "off")
		expect(name).toBe("HikeiNoticeSousa")
		expect(value).toBe("Off")
		name, value = HikeiNotice.parseShiken("jump", "hoshu")
		expect(name).toBe("HikeiNoticeJump")
		expect(value).toBe("On")
		name, value = HikeiNotice.parseShiken("jump", "auto")
		expect(name).toBe("HikeiNoticeJump")
		expect(value).toBe(nil)
		name, value = HikeiNotice.parseShiken("sage", "on")
		expect(name).toBe("HikeiNoticeKeizokuSage")
		expect(value).toBe("On")
		name, value = HikeiNotice.parseShiken("mamoru", "on")
		expect(name).toBe("HikeiNoticeSousaMamoru")
		expect(value).toBe("On")
		name, value = HikeiNotice.parseShiken("jun", "off")
		expect(name).toBe("HikeiNoticeYusenJun")
		expect(value).toBe("Off")
		name, value = HikeiNotice.parseShiken("koma", "auto")
		expect(name).toBe("HikeiNoticeKomaShindan")
		expect(value).toBe(nil)
		-- 窓口が説明に書く項目は、Attribute の表とそろっている
		local kazu = 0
		for _ in HikeiNotice.SHIKEN_ATTRIBUTE do
			kazu += 1
		end
		expect(#HikeiNotice.SHIKEN_KOMOKU).toBe(kazu)
		for _, komoku in HikeiNotice.SHIKEN_KOMOKU do
			expect(HikeiNotice.SHIKEN_ATTRIBUTE[komoku] ~= nil).toBe(true)
		end
		-- hoshu はジャンプだけ。知らない項目・値は受け付けない
		expect((HikeiNotice.parseShiken("bunrui", "hoshu"))).toBe(nil)
		expect((HikeiNotice.parseShiken("nani", "on"))).toBe(nil)
		expect((HikeiNotice.parseShiken("jump", 1))).toBe(nil)
		expect(HikeiNotice.shikenOf("On", false)).toBe(true)
		expect(HikeiNotice.shikenOf("Off", true)).toBe(false)
		expect(HikeiNotice.shikenOf(nil, false)).toBe(false)
		expect(HikeiNotice.shikenOf(nil, true)).toBe(true)
	end
)

test("知らせの dare・sousa・eikyo は無くても受け付け、あれば型を確かめる", function()
	local n = { kind = "Hatsudo", hikei = "Kishinka", userName = "Player1", gun = "Mikatagun" }
	expect(HikeiNotice.isNotice(n)).toBe(true)
	local ari = table.clone(n) :: any
	ari.dare, ari.sousa, ari.eikyo = "Honnin", 3, "Nashi"
	expect(HikeiNotice.isNotice(ari)).toBe(true)
	for _, each in { { "dare", "Dareka" }, { "sousa", "3" }, { "eikyo", true }, { "sousa", 0 / 0 } } do
		local ng = table.clone(n) :: any
		ng[each[1]] = each[2]
		expect(HikeiNotice.isNotice(ng)).toBe(false)
	end
end)

test(
	"本人が効果を直接受けた発動（eikyo が Jibun）だけ、受けた結果の文がある。区切りをつなぐと文になる。ほかの知らせは nil（今までの文）",
	function()
		local uketa: HikeiNotice.Notice = {
			kind = "Hatsudo",
			hikei = "Daikatsu",
			userName = "敵首領",
			gun = "Tekigun",
			dare = "Teki",
			eikyo = "Jibun",
		}
		expect(HikeiNotice.uketaDetailOf(uketa)).toBe("敵首領から受けた")
		expect(table.concat(HikeiNotice.uketaKugiriOf(uketa) :: { string })).toBe("敵首領から受けた")
		-- 今までの文は変えない
		expect(HikeiNotice.detailOf(uketa)).toBe("敵首領が発動")
		local nashi = table.clone(uketa)
		nashi.eikyo = "Nashi"
		expect(HikeiNotice.uketaDetailOf(nashi)).toBe(nil)
		expect(HikeiNotice.uketaKugiriOf(nashi)).toBe(nil)
		local fumei = table.clone(uketa)
		fumei.eikyo = nil
		expect(HikeiNotice.uketaDetailOf(fumei)).toBe(nil)
		local kigen = table.clone(uketa)
		kigen.kind = "Kigengire"
		expect(HikeiNotice.uketaDetailOf(kigen)).toBe(nil)
		expect(HikeiNotice.uketaKugiriOf(kigen)).toBe(nil)
	end
)

test(
	"比較中か: 比較用の切り替えのどれかが既定と違う値で効いているときだけ。既定と同じ向きの決め打ちは数えない",
	function()
		local kitei = { bunrui = false, sage = false, jun = false }
		expect(HikeiNotice.hikakuChuOf({}, kitei)).toBe(false)
		expect(HikeiNotice.hikakuChuOf({ bunrui = "Off", sage = "Off" }, kitei)).toBe(false)
		expect(HikeiNotice.hikakuChuOf({ jun = "On" }, kitei)).toBe(true)
		expect(HikeiNotice.hikakuChuOf({ bunrui = "Off", sage = "On" }, kitei)).toBe(true)
		-- 既定が on の項目は、off にしたときが比較中
		expect(HikeiNotice.hikakuChuOf({ bunrui = "On" }, { bunrui = true })).toBe(false)
		expect(HikeiNotice.hikakuChuOf({ bunrui = "Off" }, { bunrui = true })).toBe(true)
		-- 見る項目（kitei）に無い切り替え（koma そのもの）は数えない
		expect(HikeiNotice.hikakuChuOf({ koma = "On" }, kitei)).toBe(false)
	end
)

test(
	"失敗の短い文: 理由のすべてにあり、全文より短く、理由ごとに違い、区切りをつなぐと短い文になる。元の幅の 1 行に入る全角 7 字まで",
	function()
		local mita: { [string]: string } = {}
		for _, failure in Hikei.useFailures do
			local tanbun, kugiri = HikeiNotice.tanbunOf(notice("Shippai", nil, failure))
			assert(tanbun and kugiri, failure)
			expect(tanbun).toBe(HikeiNotice.failureTanbun[failure])
			expect(table.concat(kugiri)).toBe(tanbun)
			local nagasa = utf8.len(tanbun) :: number
			expect(nagasa > 0 and nagasa <= 7).toBe(true)
			expect(nagasa < (utf8.len(HikeiNotice.failureMessages[failure]) :: number)).toBe(true)
			-- 別の理由と同じ文にしない（理由を取り違えない）
			expect(mita[tanbun]).toBe(nil)
			mita[tanbun] = failure
		end
		-- 理由の決め手の語を残す（番号・近く・戦闘中・倒れ・拠点の耐久・予備兵・敵が近い）
		expect(HikeiNotice.failureTanbun.NoSlot).toBe("その番号は空き")
		expect(HikeiNotice.failureTanbun.NoTarget).toBe("近くに対象なし")
		expect(HikeiNotice.failureTanbun.NotBattle).toBe("戦闘中のみ")
		expect(HikeiNotice.failureTanbun.Down).toBe("倒れていて不可")
		expect(HikeiNotice.failureTanbun.LowTaikyu).toBe("拠点の耐久不足")
		expect(HikeiNotice.failureTanbun.NoYobihei).toBe("予備兵なし")
		expect(HikeiNotice.failureTanbun.NearTeki).toBe("敵が近すぎる")
		-- 失敗でない知らせ・理由の無い失敗には無い
		expect((HikeiNotice.tanbunOf(notice("Hatsudo", "Kishinka")))).toBe(nil)
		expect((HikeiNotice.tanbunOf(notice("Kigengire", "Kishinka")))).toBe(nil)
		expect((HikeiNotice.tanbunOf(notice("Shippai", nil, nil)))).toBe(nil)
	end
)

test("比較用の切り替え keizoku・tanbun: 窓口の項目から Attribute の名前と値", function()
	local name, value = HikeiNotice.parseShiken("keizoku", "on")
	expect(name).toBe("HikeiNoticeKeizokuMamoru")
	expect(value).toBe("On")
	name, value = HikeiNotice.parseShiken("TANBUN", "off")
	expect(name).toBe("HikeiNoticeShippaiTanbun")
	expect(value).toBe("Off")
	name, value = HikeiNotice.parseShiken("tanbun", "auto")
	expect(name).toBe("HikeiNoticeShippaiTanbun")
	expect(value).toBe(nil)
	expect(table.find(HikeiNotice.SHIKEN_KOMOKU, "keizoku") ~= nil).toBe(true)
	expect(table.find(HikeiNotice.SHIKEN_KOMOKU, "tanbun") ~= nil).toBe(true)
end)

test(
	"今の言語が en なら、秘計の知らせの文と区切りは英語で出て、区切りをつなぐと全文になる（#392）",
	function()
		Moji.setGengo("en")
		local ok, err = pcall(function()
			local hatsudo = notice("Hatsudo", "Kishinka")
			hatsudo.userName = "Player1"
			expect(HikeiNotice.detailOf(hatsudo)).toBe("Player1 activated it")
			expect(HikeiNotice.detailKugiriOf(hatsudo)).toEqual({ "Player1 ", "activated it" })
			expect(HikeiNotice.titleOf(notice("Shippai", nil, "NoSlot"))).toBe("Stratagem")
			expect(HikeiNotice.detailOf(notice("Shippai", nil, "NoSlot"))).toBe("No stratagem in that slot")
			expect(HikeiNotice.failureKugiri.NoSlot).toEqual({ "No stratagem ", "in that slot" })
			for _, failure in Hikei.useFailures do
				local shippai = notice("Shippai", nil, failure)
				expect(table.concat(HikeiNotice.detailKugiriOf(shippai))).toBe(HikeiNotice.detailOf(shippai))
				-- 短い文は、どの理由も全文より短い（短い文へ替えられる）
				local tanbun, kugiri = HikeiNotice.tanbunOf(shippai)
				assert(tanbun and kugiri, failure)
				expect(table.concat(kugiri)).toBe(tanbun)
			end
			-- 発動者の名前が符号（サーバーが送る名前）でも、今の言語で解く。名前の中の区切りの字では切らない
			hatsudo.userName = Moji.namaeFugo("Character.Karma.Name", "カルマ")
			expect(HikeiNotice.detailOf(hatsudo)).toBe("Karma activated it")
			hatsudo.userName = "a|b"
			expect(HikeiNotice.detailKugiriOf(hatsudo)).toEqual({ "a|b ", "activated it" })
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)
