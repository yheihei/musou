--!strict
local BattleStatus = require("./BattleStatus")
local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Gun = require("./Gun")
local Gundan = require("./Gundan")
local GundanNotice = require("./GundanNotice")
local Haichi = require("./Haichi")
local Jonin = require("./Jonin")
local Stages = require("./Stages")
local TouchLayout = require("./TouchLayout")
local Moji = require("./Moji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function notice(kind: GundanNotice.Kind, name: string, yobihei: number, saki: string?): GundanNotice.Notice
	return { kind = kind, name = name, gun = "Mikatagun", yobihei = yobihei, saki = saki }
end

test(
	"上忍の軍団の状態から、知らせで見る様子を決める（再起待ちは予備兵の有無で分け、退場は撤退）",
	function()
		expect(GundanNotice.yosuOf("Saikimachi", nil)).toBe("Taihi")
		-- 再起先が無くて待つ間は、戻れるので一時退避のまま
		expect(GundanNotice.yosuOf("Saikimachi", "Kiken")).toBe("Taihi")
		expect(GundanNotice.yosuOf("Saikimachi", "NoCandidate")).toBe("Taihi")
		expect(GundanNotice.yosuOf("Saikimachi", "NoYobihei")).toBe("Fuka")
		expect(GundanNotice.yosuOf("Taijo", nil)).toBe("Tettai")
		-- 部隊を失って生きたまま帰還・再編する上忍は、戦場にいる（撃破の後の再起と混ぜない）
		for _, jotai in { "Kenzai", "Kikan", "KikanFuno", "Saihen", "Bobi", "SaihenChudan" } do
			expect(GundanNotice.yosuOf(jotai, "NoRoute")).toBe("Ikiteru")
			expect(GundanNotice.yosuOf(jotai, nil)).toBe("Ikiteru")
		end
	end
)

test(
	"知らせは様子が移ったときだけ、移りごとに1つ出す（同じ様子の重ねての知らせと、撤退の後は出さない）",
	function()
		local rows: { [string]: string } = {}
		for _, mae in GundanNotice.yosuList do
			for _, ima in GundanNotice.yosuList do
				rows[`{mae}>{ima}`] = GundanNotice.kindOf(mae, ima) or "-"
			end
		end
		expect(rows).toEqual({
			["Ikiteru>Ikiteru"] = "-",
			["Ikiteru>Taihi"] = "Taihi",
			["Ikiteru>Fuka"] = "Fuka",
			["Ikiteru>Tettai"] = "Tettai",
			["Taihi>Ikiteru"] = "Saishutsugeki",
			["Taihi>Taihi"] = "-",
			["Taihi>Fuka"] = "Fuka",
			["Taihi>Tettai"] = "Tettai",
			["Fuka>Ikiteru"] = "Saishutsugeki",
			-- 伏兵の返却で予備兵が戻って待ち直すときは知らせ直さない（戻ったときに再出撃を出す）
			["Fuka>Taihi"] = "-",
			["Fuka>Fuka"] = "-",
			["Fuka>Tettai"] = "Tettai",
			["Tettai>Ikiteru"] = "-",
			["Tettai>Taihi"] = "-",
			["Tettai>Fuka"] = "-",
			["Tettai>Tettai"] = "-",
		})
	end
)

test(
	"退場（再起できない最終の離脱）への移りは、相手の軍の上忍なら撃破、自分の軍の上忍なら撤退。ほかの移りは軍によらない（#138）",
	function()
		for _, mae in GundanNotice.yosuList do
			for _, ima in GundanNotice.yosuList do
				local kind = GundanNotice.kindOf(mae, ima)
				local teki = GundanNotice.kindFor(mae, ima, "Tekigun", "Mikatagun")
				local mikata = GundanNotice.kindFor(mae, ima, "Mikatagun", "Mikatagun")
				expect(mikata).toBe(kind)
				expect(teki).toBe(if kind == "Tettai" then "Uchitori" else kind)
			end
		end
		-- 撃破は退場へ移った1回だけ（予備兵なし・一時退避・戦場からの退場）。撤退の後の重ねての知らせは出さない
		expect(GundanNotice.kindFor("Ikiteru", "Tettai", "Tekigun", "Mikatagun")).toBe("Uchitori")
		expect(GundanNotice.kindFor("Taihi", "Tettai", "Tekigun", "Mikatagun")).toBe("Uchitori")
		expect(GundanNotice.kindFor("Fuka", "Tettai", "Tekigun", "Mikatagun")).toBe("Uchitori")
		expect(GundanNotice.kindFor("Tettai", "Tettai", "Tekigun", "Mikatagun")).toBe(nil)
		-- 予備兵なしと、安全な再起先が無く待つ一時退避は確定にしない
		expect(GundanNotice.kindFor("Ikiteru", "Fuka", "Tekigun", "Mikatagun")).toBe("Fuka")
		expect(
			GundanNotice.kindFor("Ikiteru", GundanNotice.yosuOf("Saikimachi", "NoCandidate"), "Tekigun", "Mikatagun")
		).toBe("Taihi")
	end
)

test(
	"撃破→一時退避→再出撃→撃破→再出撃不可→撤退の流れで、知らせは移りごとに1回ずつ",
	function()
		local yosu: GundanNotice.Yosu = "Ikiteru"
		local sent: { string } = {}
		-- 部隊を進める間隔ごとに見る状態（同じ状態が続く間と、撃破の知らせが重なった間を含む）
		for _, step in
			{
				{ "Kenzai", nil },
				{ "Kikan", nil },
				{ "Saikimachi", nil },
				{ "Saikimachi", nil },
				{ "Saikimachi", "Kiken" },
				{ "Saihen", nil },
				{ "Saihen", nil },
				{ "Kenzai", nil },
				{ "Saikimachi", "NoYobihei" },
				{ "Saikimachi", "NoYobihei" },
				{ "Taijo", nil },
				{ "Taijo", nil },
			} :: { { any } }
		do
			local ima = GundanNotice.yosuOf(step[1], step[2])
			local kind = GundanNotice.kindOf(yosu, ima)
			if kind then
				table.insert(sent, kind)
			end
			yosu = ima
		end
		expect(sent).toEqual({ "Taihi", "Saishutsugeki", "Fuka", "Tettai" })
	end
)

test(
	"見出しは上忍の表示名をそのまま使い、陣営の語を足さない。添える文は再出撃待ち・出た拠点・理由",
	function()
		expect(GundanNotice.titleOf(notice("Taihi", "上忍3", 60))).toBe("上忍3が一時退避")
		expect(GundanNotice.detailOf(notice("Taihi", "上忍3", 60))).toBe("再出撃待ち ・ 予備兵 60")
		expect(GundanNotice.titleOf(notice("Saishutsugeki", "上忍1", 50, "峠のふもと"))).toBe(
			"上忍1が再出撃"
		)
		expect(GundanNotice.detailOf(notice("Saishutsugeki", "上忍1", 50, "峠のふもと"))).toBe(
			"峠のふもとから ・ 予備兵 50"
		)
		expect(GundanNotice.detailOf(notice("Saishutsugeki", "上忍1", 0))).toBe("予備兵 0")
		-- 予備兵なしは、伏兵の返却で戻れば再起できるので一時退避と書く（再出撃不可と断定しない。#138 の PM判断 2026-10-23 20:10）
		expect(GundanNotice.titleOf(notice("Fuka", "上忍2", 0))).toBe("上忍2が一時退避")
		expect(GundanNotice.detailOf(notice("Fuka", "上忍2", 0))).toBe("予備兵なし")
		-- 敵将の最終の離脱（退場）は、添える文の無い「{名前}を撃破！」
		expect(GundanNotice.titleOf(notice("Uchitori", "上忍1", 0))).toBe("上忍1を撃破！")
		expect(GundanNotice.detailOf(notice("Uchitori", "上忍1", 0))).toBe("")
		expect(GundanNotice.titleOf(notice("Tettai", "ハヤテ", 0))).toBe("ハヤテが撤退")
		expect(GundanNotice.detailOf(notice("Tettai", "ハヤテ", 0))).toBe("再出撃不可（兵が尽きた）")
		-- 名前に陣営が無くても足さない（陣営は表示名が持つ。#119）
		expect(GundanNotice.titleOf(notice("Taihi", "試験の上忍1", 60))).toBe("試験の上忍1が一時退避")
		-- 予備兵の端数は切り捨て、0 未満は 0
		expect(GundanNotice.detailOf(notice("Taihi", "上忍1", 12.7))).toBe("再出撃待ち ・ 予備兵 12")
		expect(GundanNotice.detailOf(notice("Taihi", "上忍1", -3))).toBe("再出撃待ち ・ 予備兵 0")
		-- 補充の帰還は、一時退避・撃破と違う文で、帰る再編先を添える（予備兵の数は書かない。#181 の PM判断 2026-10-22 18:46）
		expect(GundanNotice.titleOf(notice("Kikan", "上忍3", 60, "門前"))).toBe("上忍3が補充に戻る")
		expect(GundanNotice.detailOf(notice("Kikan", "上忍3", 60, "門前"))).toBe("門前で部隊を立て直す")
		expect(GundanNotice.detailOf(notice("Kikan", "上忍1", 60))).toBe("部隊を立て直す")
		for _, kind in { "Taihi", "Saishutsugeki", "Fuka", "Tettai" } :: { GundanNotice.Kind } do
			expect(GundanNotice.titleOf(notice(kind, "上忍3", 60, "門前")) ~= "上忍3が補充に戻る").toBe(
				true
			)
			expect(GundanNotice.detailOf(notice(kind, "上忍3", 60, "門前")) ~= "門前で部隊を立て直す").toBe(
				true
			)
		end
	end
)

-- 上忍の軍団の状態の並び（部隊を進める間隔ごとに見る状態と再編先）を流し、補充の帰還の知らせを出した回数を数える
local function kikanCountOf(steps: { { any } }): number
	local kikanchu = false
	local count = 0
	for _, step in steps do
		local kaishi, next = GundanNotice.kikanKaishiOf(kikanchu, step[1], step[2])
		if kaishi then
			count += 1
		end
		kikanchu = next
	end
	return count
end

test(
	"補充の帰還の知らせは、再編先を選んで帰り始めたときに帰還ごとに1回。同じ帰還の判断のやり直しと選び直しでは重ねず、戻り終えた後の別の帰還でまた出す",
	function()
		-- 部隊を失った直後（再編先が決まる前）は出さず、再編先が決まったら1回。帰る間の判断ごとの状態では重ねない
		expect(kikanCountOf({
			{ "Kenzai", nil },
			{ "Kikan", nil },
			{ "Kikan", "Monzen" },
			{ "Kikan", "Monzen" },
			{ "Kikan", "Monzen" },
			-- 再編先を失って選び直し、待ち、別の再編先へ向かう（同じ帰還）
			{ "SaihenChudan", nil },
			{ "SaihenChudan", "Chikurin" },
			{ "Saihen", "Chikurin" },
			{ "Saihen", "Chikurin" },
			{ "Kenzai", nil },
		})).toBe(1)
		-- 戻り終えた（再編を終えて健在）後に、また部隊を失った帰還では、もう1回出す
		expect(kikanCountOf({
			{ "Kikan", "Monzen" },
			{ "Saihen", "Monzen" },
			{ "Kenzai", nil },
			{ "Kikan", nil },
			{ "Kikan", "Monzen" },
			{ "Kikan", "Monzen" },
		})).toBe(2)
		-- 部隊を失ったときにもう再編先の中にいて、帰らずに再編に入った（帰り始めていない）
		expect(kikanCountOf({ { "Kenzai", nil }, { "Kikan", nil }, { "Saihen", "Monzen" } })).toBe(0)
		-- 向かえる再編先が無く待つ間（帰還不能。帰れていない）は出さず、道が戻って再編先を選んだら出す
		expect(kikanCountOf({
			{ "Kikan", nil },
			{ "KikanFuno", nil },
			{ "KikanFuno", nil },
			{ "KikanFuno", nil },
		})).toBe(0)
		expect(kikanCountOf({
			{ "Kikan", nil },
			{ "KikanFuno", nil },
			{ "Kikan", "Monzen" },
			{ "Kikan", "Monzen" },
		})).toBe(1)
		-- 帰る途中で道が切れて待ち、また同じ帰還で再編先を選んでも重ねない
		expect(kikanCountOf({
			{ "Kikan", "Monzen" },
			{ "KikanFuno", nil },
			{ "Kikan", "Monzen" },
		})).toBe(1)
		-- 率いる兵も予備兵も無い突撃（補充へ戻らずに戦う）と、撃破の後の再起（一時退避・再出撃は別の知らせ）では出さない
		expect(kikanCountOf({
			{ "Kenzai", nil },
			{ "Totsugeki", nil },
			{ "Totsugeki", nil },
			{ "Saikimachi", nil },
			{ "Saihen", "Monzen" },
			{ "Kenzai", nil },
			{ "Saikimachi", "NoYobihei" },
			{ "Taijo", nil },
		})).toBe(0)
		-- 帰る途中で予備兵が尽きて突撃に移り、伏兵の返却で予備兵が戻って帰り直すのは、別の帰還として出す
		expect(kikanCountOf({
			{ "Kikan", "Monzen" },
			{ "Totsugeki", nil },
			{ "Kikan", nil },
			{ "Kikan", "Monzen" },
		})).toBe(2)
	end
)

-- 知らせの枠（HikeiNoticeController）の幅 320 から、左端の帯 6 と左右の余白 20 を引いた、見出しと添える文の幅
local MOJI_HABA = 320 - 6 - 20
-- 見出しの大きさ（秘計の知らせと同じ Ui.TextSize.Large）と、幅に入らないときに縮める下限・添える文の大きさ（Ui.TextSize.Small）
local MIDASHI = 24
local CHIISAI = 14

test(
	"見出しは今のステージの上忍の名前（#119 の「上忍1」「上忍3」）なら縮めずに入り、正式な名前でも縮める下限で入る。添える文はいつも入る",
	function()
		local mijikai: { string } = {}
		local subete: { string } = {}
		for id, character in Characters.definitions do
			for _, gun in Gun.list do
				-- 知らせを出すのは上忍だけ（首領は再起しない）。名前は上忍のデータの表示名と同じ規則（Jonin.new）
				local name = Characters.senjoNameOf(id, gun, false)
				table.insert(subete, name)
				if character.shiken then
					table.insert(mijikai, name)
				end
			end
		end
		expect(table.find(mijikai, "上忍1") ~= nil).toBe(true)
		expect(table.find(subete, "ハヤテ") ~= nil).toBe(true)
		local function check(name: string, size: number)
			for _, kind in GundanNotice.kinds do
				local item = notice(kind, name, 9999, "伊賀の本陣")
				local title = GundanNotice.titleOf(item)
				if BattleStatus.textWidth(title, size) > MOJI_HABA then
					error(`見出し「{title}」が {size}px で知らせの枠の幅に入らない`)
				end
				local detail = GundanNotice.detailOf(item)
				if BattleStatus.textWidth(detail, CHIISAI) > MOJI_HABA then
					error(`添える文「{detail}」が知らせの枠の幅に入らない`)
				end
			end
		end
		for _, name in mijikai do
			check(name, MIDASHI)
		end
		for _, name in subete do
			check(name, CHIISAI)
		end
	end
)

-- タッチの配置の知らせ1件の幅（TouchLayout.compute の hikeiNoticeWidth。左の秘計の枚に近づく画面で狭める）の一番狭いものと、
-- 調べた配置。横長の画面を 560x240 から 2600x1100 まで調べる（HikeiNotice.spec・GekihaEnshutsu.spec と同じ範囲。
-- 一番狭いのは 560x320 の約 235.7）。並びは読める下限で止めた倍率で縮めるので、設計の大きさで比べる
local function touchNoticesOf(): (number, { TouchLayout.Layout })
	local narrowest = math.huge
	local layouts: { TouchLayout.Layout } = {}
	for width = 560, 2600, 40 do
		for height = 240, 1100, 20 do
			if width >= height then
				local layout = TouchLayout.compute(width, height)
				table.insert(layouts, layout)
				narrowest = math.min(narrowest, layout.hikeiNoticeWidth)
			end
		end
	end
	return narrowest, layouts
end

-- ステージで知らせを出す上忍（首領は再起しないので除く）の表示名（Jonin.new と同じ規則）
local function joninNamesOf(stageId: string, haichi: Haichi.Haichi): { string }
	local names: { string } = {}
	for _, entry in Jonin.entriesOf(haichi, Stages.get(stageId) :: Stages.Stage) do
		if not entry.shuryo then
			table.insert(names, Jonin.new(entry, { x = 0, z = 0 }).displayName)
		end
	end
	return names
end

test(
	"添える文は、どのステージの知らせ（再出撃した拠点の名前と、予備兵の一番多い桁）でも、タッチの配置で一番狭い知らせの行に読める下限の文字で入る",
	function()
		local narrowest, layouts = touchNoticesOf()
		local rowWidth = narrowest - 6 - 20
		-- PC の欄より狭い画面がある（560x320 で約 209.7）
		expect(rowWidth < MOJI_HABA).toBe(true)
		-- 添える文（14px）は並びの倍率で縮めても、どの画面でも読める下限を下回らない
		for _, layout in layouts do
			if CHIISAI * layout.hikeiNoticeScale < Config.SmallScreen.MinTextSize - 1e-9 then
				error(
					`{layout.width * layout.scale}x{layout.height * layout.scale}: 添える文が読める下限より小さい`
				)
			end
		end
		local hairanai: { string } = {}
		local count = 0
		local function check(where: string, item: GundanNotice.Notice)
			count += 1
			local detail = GundanNotice.detailOf(item)
			local width = BattleStatus.textWidth(detail, CHIISAI)
			if width > rowWidth then
				table.insert(hairanai, `{where}「{detail}」{width}`)
			end
		end
		for stageId, haichi in Haichi.definitions do
			local state = Gundan.forStage(stageId)
			assert(state, stageId)
			-- 予備兵は軍団の開始時の残兵力を超えない（総数は増えない）ので、知らせを出す上忍の軍団の一番多い開始時の残兵力を
			-- 一番多い桁として数える
			local yobiheiMax = 0
			for _, gundan in Gundan.list(state) do
				if gundan.kind == "Jonin" then
					yobiheiMax = math.max(yobiheiMax, gundan.shoki)
				end
			end
			expect(yobiheiMax > 0).toBe(true)
			for _, name in joninNamesOf(stageId, haichi) do
				check(`{stageId} {name} 補充の帰還（再編先なし）`, notice("Kikan", name, yobiheiMax))
				check(`{stageId} {name} 一時退避`, notice("Taihi", name, yobiheiMax))
				check(`{stageId} {name} 再出撃不可`, notice("Fuka", name, 0))
				check(`{stageId} {name} 撤退`, notice("Tettai", name, 0))
				check(`{stageId} {name} 再出撃（拠点なし）`, notice("Saishutsugeki", name, yobiheiMax))
				-- 再起先は自分の軍の拠点だが、所属は制圧で替わるので、全部の拠点を見る。名前は GundanService と同じく、
				-- 無ければ拠点 ID
				for _, kyoten in haichi.kyoten do
					check(
						`{stageId} {name} 再出撃 {kyoten.id}`,
						notice("Saishutsugeki", name, yobiheiMax, kyoten.name or kyoten.id)
					)
					-- 補充に戻る再編先も、自分の軍の拠点だが所属は制圧で替わるので、全部の拠点を見る
					check(
						`{stageId} {name} 補充の帰還 {kyoten.id}`,
						notice("Kikan", name, yobiheiMax, kyoten.name or kyoten.id)
					)
				end
			end
		end
		expect(count > 100).toBe(true)
		expect(hairanai).toEqual({})
		-- 名前の無い拠点の ID を出していたときの文（試験用ステージ）は、見積もりでは一番狭い行に入らない（見積もりは実際より広い。
		-- 2026-10-22 の Studio で一番狭い知らせをまねると、画面の欄 179 に TextBounds 148 で入った。直したのは ID が出ることのほう）
		expect(BattleStatus.textWidth("MikataHonjinから ・ 予備兵 90", CHIISAI) > rowWidth).toBe(true)
		expect(GundanNotice.detailOf(notice("Saishutsugeki", "上忍3", 50, "味方本陣"))).toBe(
			"味方本陣から ・ 予備兵 50"
		)
	end
)

test(
	"見出しは、タッチの配置で一番狭い知らせでも、どの名前（上忍のデータが引けないときのキャラクター ID を含む）も縮める下限で入る",
	function()
		local narrowest = touchNoticesOf()
		local rowWidth = narrowest - 6 - 20
		local names: { [string]: boolean } = {}
		for stageId, haichi in Haichi.definitions do
			for _, name in joninNamesOf(stageId, haichi) do
				names[name] = true
			end
		end
		expect(names["上忍3"]).toBe(true)
		for id in Characters.definitions do
			-- GundanService は上忍のデータが引けなければキャラクター ID を名前にする
			names[id] = true
			for _, gun in Gun.list do
				names[Characters.senjoNameOf(id, gun, false)] = true
			end
		end
		local hairanai: { string } = {}
		-- 窮地の知らせは、クライアントが今の幅で入る候補を選ぶ（#372。titleOf の hairuKa）
		local function hairuKa(title: string): boolean
			return BattleStatus.textWidth(title, CHIISAI) <= rowWidth
		end
		for name in names do
			for _, kind in GundanNotice.kinds do
				local title = GundanNotice.titleOf(notice(kind, name, 0), hairuKa)
				local width = BattleStatus.textWidth(title, CHIISAI)
				if width > rowWidth then
					table.insert(hairanai, `「{title}」{width}`)
				end
			end
		end
		expect(hairanai).toEqual({})
	end
)

test("正しい形の知らせだけを受け付ける", function()
	expect(GundanNotice.isNotice(notice("Taihi", "上忍1", 60))).toBe(true)
	expect(GundanNotice.isNotice(notice("Saishutsugeki", "上忍1", 50, "門前"))).toBe(true)
	expect(GundanNotice.isNotice(nil)).toBe(false)
	expect(GundanNotice.isNotice("Taihi")).toBe(false)
	local wrongKind = notice("Taihi", "上忍1", 60) :: any
	wrongKind.kind = "Fukkatsu"
	expect(GundanNotice.isNotice(wrongKind)).toBe(false)
	local wrongGun = notice("Taihi", "上忍1", 60) :: any
	wrongGun.gun = "Igagun"
	expect(GundanNotice.isNotice(wrongGun)).toBe(false)
	local noName = notice("Taihi", "", 60) :: any
	expect(GundanNotice.isNotice(noName)).toBe(false)
	local noYobihei = notice("Taihi", "上忍1", 60) :: any
	noYobihei.yobihei = nil
	expect(GundanNotice.isNotice(noYobihei)).toBe(false)
	expect(GundanNotice.isNotice(notice("Kikan", "上忍1", 60, "峠のふもと"))).toBe(true)
	expect(GundanNotice.isNotice(notice("Uchitori", "上忍1", 0))).toBe(true)
	local wrongSaki = notice("Saishutsugeki", "上忍1", 60) :: any
	wrongSaki.saki = 3
	expect(GundanNotice.isNotice(wrongSaki)).toBe(false)
	-- 上忍の ID（#424）は省けて、あれば文字列
	local joninAri = notice("Taihi", "上忍1", 60)
	joninAri.jonin = "ShikenJonin1"
	expect(GundanNotice.isNotice(joninAri)).toBe(true)
	local wrongJonin = notice("Taihi", "上忍1", 60) :: any
	wrongJonin.jonin = 1
	expect(GundanNotice.isNotice(wrongJonin)).toBe(false)
end)

test(
	"同じ上忍の知らせかは、どちらにも ID があれば ID で、無い知らせが混ざれば名前で比べる（#424）",
	function()
		-- 言語を切り替える途中に届いた 2 つ（名前は受けた時の言語）でも、ID が同じなら同じ上忍
		expect(GundanNotice.onajiJonin("Aun", "アウン", "Aun", "Aum")).toBe(true)
		-- 同じ表示名の別の上忍は別
		expect(GundanNotice.onajiJonin("Iwajii1", "岩爺", "Iwajii2", "岩爺")).toBe(false)
		-- ID の無い知らせ（何人かをまとめた窮地の知らせなど）は、今までどおり名前
		expect(GundanNotice.onajiJonin("Aun", "アウン", nil, "アウン")).toBe(true)
		expect(GundanNotice.onajiJonin(nil, "アウン", nil, "アウン")).toBe(true)
		expect(GundanNotice.onajiJonin("Aun", "アウン", nil, "カルマ")).toBe(false)
	end
)

-- 一時退避の知らせ（サーバーの GundanService.sendNotice と同じ形。名前は上忍のデータの名前の符号、jonin は上忍の ID）を
-- 言語 gengo の画面が受けた形と、同じ上忍が話す台詞の話者の欄の名前（SerifuService が送る符号を同じ言語で解いた文）
local function taihiUketa(id: string, gun: Gun.Gun, shuryo: boolean, gengo: Moji.Gengo): (GundanNotice.Notice, string)
	Moji.setGengo(gengo)
	local ok, shirase, washa = pcall(function(): (GundanNotice.Notice, string)
		local okutta: GundanNotice.Notice = {
			kind = "Taihi",
			name = Characters.senjoFugoOf(id, gun, shuryo),
			gun = gun,
			yobihei = 30,
			id = "Teki1",
			jonin = id,
		}
		return GundanNotice.yomu(okutta), Moji.toku(Characters.washaFugoOf(id, gun, shuryo))
	end)
	-- ほかの spec は既定の ja で走る
	Moji.setGengo(Moji.KITEI)
	if not ok then
		error(shirase, 0)
	end
	return shirase, washa
end

test(
	"退避の知らせと台詞の話者は ID で照らすので、ja と en で同じ結果になる。名前は言語と首領の話者の欄で食い違う（#424）",
	function()
		for _, gengo in { "ja", "en" } :: { Moji.Gengo } do
			-- 上忍（アウン）: 話者（PlaySerifu の 1 つ目）も知らせの jonin も同じキャラクター ID
			local aun = taihiUketa("Aun", "Tekigun", false, gengo)
			expect(aun.jonin).toBe("Aun")
			expect(Dankai.taihiSetsumeiOf(true, "Aun", aun.jonin)).toBe(true)
			-- 別の上忍（カルマ）の退避の台詞は、アウンの退避を説明しない
			expect(Dankai.taihiSetsumeiOf(true, "Karma", aun.jonin)).toBe(false)
			-- 首領（アトザ）でも同じ（首領が一時退避の台詞を話すステージが出来ても、言語で結果が変わらない）
			local atoza = taihiUketa("Atoza", "Tekigun", true, gengo)
			expect(Dankai.taihiSetsumeiOf(true, "Atoza", atoza.jonin)).toBe(true)
		end
		-- 前の決まり（解いた表示名どうし）では食い違った所: 英語の首領は、知らせの名前が表記つき、話者の欄が名前だけ
		local jaShirase, jaWasha = taihiUketa("Atoza", "Tekigun", true, "ja")
		expect(jaShirase.name).toBe(jaWasha)
		local enShirase, enWasha = taihiUketa("Atoza", "Tekigun", true, "en")
		expect(enShirase.name).toBe("Enemy Commander Atoza")
		expect(enWasha).toBe("Atoza")
		-- 言語を切り替える途中（知らせは ja で受け、台詞は en で出す）も、名前は合わず、ID は合う
		local jaAun = taihiUketa("Aun", "Tekigun", false, "ja")
		local _, enAunWasha = taihiUketa("Aun", "Tekigun", false, "en")
		expect(jaAun.name == enAunWasha).toBe(false)
		expect(Dankai.taihiSetsumeiOf(true, "Aun", jaAun.jonin)).toBe(true)
	end
)

test(
	"ステージで黙らせる人物は、退避・撤退の札だけを出さず、敵将の撃破・再出撃・補充の帰還は出す（本人の依頼 2026-11-23）",
	function()
		for _, kind in GundanNotice.kinds do
			local damaru = kind == "Taihi" or kind == "Fuka" or kind == "Tettai"
			expect(GundanNotice.damaruOf(kind, true)).toBe(damaru)
			-- 黙らせていない人物は、どの種類も今までどおり
			expect(GundanNotice.damaruOf(kind, false)).toBe(false)
		end
		-- 伊賀2 の新しい配置の岩爺・咲耶・狐白（どの出会いも）。予備兵なしなので、倒されると「一時退避（予備兵なし）」→ 兵が
		-- 尽きて「撃破！」の順に移る。出すのは撃破だけ
		-- 札を出さない人物は人物で見る（Stages.tettaiFudaNashiKa。出会いごとの ID を表に書かない。#224）。十一の砦の罠の
		-- 岩爺 3 人も同じ
		expect(#((Stages.get("Iga2Shin") :: Stages.Stage).tettaiFudaNashi :: { string })).toBe(3)
		for _, id in
			{
				"KariSakuya",
				"KariKohaku",
				"KariGanzi",
				"KariSakuyaAto",
				"KariKohakuAto",
				"KariGanziAto",
				"KariGanziGen1",
				"KariGanziGen2",
				"KariGanziGen3",
			}
		do
			local mugon = Stages.tettaiFudaNashiKa("Iga2Shin", id)
			expect(mugon).toBe(true)
			local fuka = GundanNotice.kindFor("Ikiteru", "Fuka", "Tekigun", "Mikatagun") :: GundanNotice.Kind
			local uchitori = GundanNotice.kindFor("Fuka", "Tettai", "Tekigun", "Mikatagun") :: GundanNotice.Kind
			expect(fuka).toBe("Fuka")
			expect(uchitori).toBe("Uchitori")
			expect(GundanNotice.damaruOf(fuka, mugon)).toBe(true)
			expect(GundanNotice.damaruOf(uchitori, mugon)).toBe(false)
			-- 退避を経ずにすぐ退場したときも撃破は出す
			local sugu = GundanNotice.kindFor("Ikiteru", "Tettai", "Tekigun", "Mikatagun") :: GundanNotice.Kind
			expect(GundanNotice.damaruOf(sugu, mugon)).toBe(false)
		end
		-- 岩爺の護衛と追手、ほかのステージの将は今までどおり出る
		for _, id in { "KariGoei1", "KariGoei2", "KariOite1", "KariOite2", "KariOite3", "KariMugen1", "KariMugen2" } do
			expect(GundanNotice.damaruOf("Fuka", Stages.tettaiFudaNashiKa("Iga2Shin", id))).toBe(false)
			expect(GundanNotice.damaruOf("Taihi", Stages.tettaiFudaNashiKa("Iga2Shin", id))).toBe(false)
		end
		expect(GundanNotice.damaruOf("Taihi", Stages.tettaiFudaNashiKa("Iga1", "Aun"))).toBe(false)
		expect(GundanNotice.damaruOf("Taihi", Stages.tettaiFudaNashiKa("Test", "KariSakuya"))).toBe(false)
		expect(Stages.tettaiFudaNashiKa(nil, "KariSakuya")).toBe(false)
		for stageId, stage in Stages.definitions do
			expect(stage.tettaiFudaNashi == nil or stageId == "Iga2Shin").toBe(true)
		end
	end
)

test(
	"敵の将の撃破の合図は、相手の軍の将ならいつでも送る（黙らせる人物・ステージ・軍団の状態で分けない）。幻として消えた将と自分の軍の将は送らない",
	function()
		expect(GundanNotice.gekihaAizuKa("Tekigun", "Mikatagun", false)).toBe(true)
		expect(GundanNotice.gekihaAizuKa("Mikatagun", "Tekigun", false)).toBe(true)
		expect(GundanNotice.gekihaAizuKa("Mikatagun", "Mikatagun", false)).toBe(false)
		expect(GundanNotice.gekihaAizuKa("Tekigun", "Mikatagun", true)).toBe(false)
		expect(GundanNotice.gekihaAizuKa("Chuuritsu", "Mikatagun", false)).toBe(false)
		-- 合図は知らせの形ではない（札にしない）
		expect(GundanNotice.isGekihaAizu(GundanNotice.GEKIHA_AIZU)).toBe(true)
		expect(GundanNotice.isGekihaAizu(nil)).toBe(false)
		expect(GundanNotice.isGekihaAizu(notice("Uchitori", "上忍1", 0))).toBe(false)
		expect(GundanNotice.isNotice(GundanNotice.GEKIHA_AIZU)).toBe(false)
	end
)

test(
	"敵将の撃破の札は、予備兵が無くて再起できない敵将なら、兵が残っていても倒した瞬間に出す（#213）",
	function()
		-- 兵の残った再起しない将（伊賀2 の咲耶・狐白・岩爺・追手）: 帳簿は再起待ち・予備兵なし
		local fuka = GundanNotice.yosuOf("Saikimachi", "NoYobihei")
		expect(GundanNotice.sokuUchitoriOf(fuka, "Tekigun", "Mikatagun", false)).toBe(true)
		-- 黙らせる人物かでは分けない（引数に取らない）。出す札は撃破で、黙らせる札ではない
		expect(GundanNotice.damaruOf("Uchitori", true)).toBe(false)
		-- 予備兵があって再起する将（伊賀1）は「一時退避」のまま
		expect(GundanNotice.sokuUchitoriOf(GundanNotice.yosuOf("Saikimachi", nil), "Tekigun", "Mikatagun", false)).toBe(
			false
		)
		-- その場で退場した将は、退場の知らせが撃破を出すので重ねない
		expect(GundanNotice.sokuUchitoriOf(GundanNotice.yosuOf("Taijo", nil), "Tekigun", "Mikatagun", false)).toBe(
			false
		)
		expect(GundanNotice.kindFor("Ikiteru", "Tettai", "Tekigun", "Mikatagun")).toBe("Uchitori")
		-- 戦場にいる（撃破を数えなかった）・自分の軍の将・幻として消えた将・軍でない値は出さない
		expect(GundanNotice.sokuUchitoriOf("Ikiteru", "Tekigun", "Mikatagun", false)).toBe(false)
		expect(GundanNotice.sokuUchitoriOf(fuka, "Mikatagun", "Mikatagun", false)).toBe(false)
		expect(GundanNotice.sokuUchitoriOf(fuka, "Tekigun", "Mikatagun", true)).toBe(false)
		expect(GundanNotice.sokuUchitoriOf(fuka, "Chuuritsu", "Mikatagun", false)).toBe(false)
	end
)

test(
	"制圧の合図は、自分の軍の制圧ならいつでも送る。相手の軍の制圧は送らない（#225）",
	function()
		expect(GundanNotice.seiatsuAizuKa("Mikatagun", "Mikatagun")).toBe(true)
		expect(GundanNotice.seiatsuAizuKa("Tekigun", "Mikatagun")).toBe(false)
		expect(GundanNotice.seiatsuAizuKa("Chuuritsu", "Mikatagun")).toBe(false)
		expect(GundanNotice.isSeiatsuAizu(GundanNotice.SEIATSU_AIZU)).toBe(true)
		expect(GundanNotice.isSeiatsuAizu(GundanNotice.GEKIHA_AIZU)).toBe(false)
		expect(GundanNotice.isSeiatsuAizu(nil)).toBe(false)
		-- 2 つの合図は取り違えない。合図は知らせの形ではない（軍団の札にしない）
		expect(GundanNotice.isGekihaAizu(GundanNotice.SEIATSU_AIZU)).toBe(false)
		expect(GundanNotice.isNotice(GundanNotice.SEIATSU_AIZU)).toBe(false)
	end
)

test(
	"敵将の撃破の札は 1 枚にまとめる。別の将は数を増やし、同じ将の 2 回目は増やさず、名前は 1 回（#213 の PM判断 2026-12-01 17:30）",
	function()
		local function uchitori(name: string, id: string?): GundanNotice.Notice
			return { kind = "Uchitori", name = name, gun = "Tekigun", yobihei = 0, id = id }
		end
		-- 1 人なら、今までの見出しと同じ
		local matome = GundanNotice.uchitoriNew()
		expect(GundanNotice.uchitoriIreru(matome, uchitori("咲耶", "TekiSakuya"))).toBe(true)
		expect(GundanNotice.uchitoriTitleOf(matome)).toBe("咲耶を撃破！")
		expect(GundanNotice.uchitoriTitleOf(matome)).toBe(GundanNotice.titleOf(uchitori("咲耶", "TekiSakuya")))
		-- 同じ将の 2 回目（倒した時と、残った兵が尽きた時）は増やさない
		expect(GundanNotice.uchitoriIreru(matome, uchitori("咲耶", "TekiSakuya"))).toBe(false)
		expect(matome.kazu).toBe(1)
		expect(GundanNotice.uchitoriTitleOf(matome)).toBe("咲耶を撃破！")
		-- 別の将は、名前を並べて数を添える（制圧の「×2」と同じ形）
		expect(GundanNotice.uchitoriIreru(matome, uchitori("狐白", "TekiKohaku"))).toBe(true)
		expect(GundanNotice.uchitoriTitleOf(matome)).toBe("咲耶・狐白を撃破！ ×2")
		expect(GundanNotice.uchitoriIreru(matome, uchitori("狐白", "TekiKohaku"))).toBe(false)
		expect(GundanNotice.uchitoriTitleOf(matome)).toBe("咲耶・狐白を撃破！ ×2")
		-- 同じ表示名の別の将（十一の砦の岩爺 3 人）は、数だけ増やして名前は 1 回
		local ganzi = GundanNotice.uchitoriNew()
		for _, id in { "TekiWana1", "TekiWana2", "TekiWana3" } do
			expect(GundanNotice.uchitoriIreru(ganzi, uchitori("岩爺", id))).toBe(true)
		end
		expect(GundanNotice.uchitoriIreru(ganzi, uchitori("岩爺", "TekiWana2"))).toBe(false)
		expect(GundanNotice.uchitoriTitleOf(ganzi)).toBe("岩爺を撃破！ ×3")
		-- 名前を並べるのは 3 人まで。超えた分は数だけ
		local oi = GundanNotice.uchitoriNew()
		for i, name in { "岩爺", "護衛", "近習", "追手甲" } do
			GundanNotice.uchitoriIreru(oi, uchitori(name, `Teki{i}`))
		end
		expect(GundanNotice.uchitoriTitleOf(oi)).toBe("岩爺・護衛・近習を撃破！ ×4")
		-- 5 人目も名前は増やさず数だけ（「ほか N 人」のような新しい文は足さない。#213 の PM判断 2026-12-02 09:55）
		GundanNotice.uchitoriIreru(oi, uchitori("追手乙", "Teki5"))
		expect(GundanNotice.uchitoriTitleOf(oi)).toBe("岩爺・護衛・近習を撃破！ ×5")
		-- 軍団 ID の無い知らせは、表示名で見分ける
		local na = GundanNotice.uchitoriNew()
		expect(GundanNotice.uchitoriIreru(na, uchitori("上忍1"))).toBe(true)
		expect(GundanNotice.uchitoriIreru(na, uchitori("上忍1"))).toBe(false)
		expect(GundanNotice.uchitoriIreru(na, uchitori("上忍2"))).toBe(true)
		expect(GundanNotice.uchitoriTitleOf(na)).toBe("上忍1・上忍2を撃破！ ×2")
		-- 軍団 ID は文字列だけを受け付ける（無くてもよい）
		expect(GundanNotice.isNotice(uchitori("咲耶", "TekiSakuya"))).toBe(true)
		expect(GundanNotice.isNotice(uchitori("咲耶"))).toBe(true)
		local warui = uchitori("咲耶") :: any
		warui.id = 1
		expect(GundanNotice.isNotice(warui)).toBe(false)
	end
)

test(
	"撃破の札を出した将の「一時退避 / 予備兵なし」の札は出さない。撃破の札が出ない将の一時退避の札は今までどおり（#213 の PM判断 2026-12-02 09:55）",
	function()
		local MINE = "Mikatagun"
		-- 将を倒した時にサーバーが送る札の種類を、送る順に並べる（GundanService の onDefeated → notifyChanges と同じ順。
		-- mae は撃破の前の様子、ima は撃破を帳簿に通した後の様子）
		local function fudaOf(mae: GundanNotice.Yosu, ima: GundanNotice.Yosu, gun: string): { GundanNotice.Kind }
			local okuru: { GundanNotice.Kind } = {}
			local gekihaFuda = GundanNotice.sokuUchitoriOf(ima, gun, MINE, false)
			if gekihaFuda then
				table.insert(okuru, "Uchitori")
			end
			local kind = GundanNotice.kindFor(mae, ima, gun, MINE)
			if kind and not GundanNotice.gekihaZumiOf(kind, gekihaFuda) then
				table.insert(okuru, kind)
			end
			return okuru
		end
		local fuka = GundanNotice.yosuOf("Saikimachi", "NoYobihei")
		local taihi = GundanNotice.yosuOf("Saikimachi", nil)
		local tettai = GundanNotice.yosuOf("Taijo", nil)
		-- 予備兵が無くて再起できない敵将: 「〜を撃破！」の 1 枚だけ（前は「〜が一時退避」と「予備兵なし」の札も送った）
		expect(fudaOf("Ikiteru", fuka, "Tekigun")).toEqual({ "Uchitori" })
		-- 予備兵があって再起する敵将: 撃破の札は出ないので、「〜が一時退避」の札は今までどおり
		expect(fudaOf("Ikiteru", taihi, "Tekigun")).toEqual({ "Taihi" })
		-- その場で退場した敵将: 退場の知らせの「〜を撃破！」の 1 枚（今までどおり）
		expect(fudaOf("Ikiteru", tettai, "Tekigun")).toEqual({ "Uchitori" })
		-- 自分の軍の将は撃破の札が出ないので、「〜が一時退避」と「予備兵なし」も撤退も今までどおり
		expect(fudaOf("Ikiteru", fuka, MINE)).toEqual({ "Fuka" })
		expect(fudaOf("Ikiteru", taihi, MINE)).toEqual({ "Taihi" })
		expect(fudaOf("Ikiteru", tettai, MINE)).toEqual({ "Tettai" })
		-- 出さないのは退避の札（一時退避・予備兵なしの一時退避）だけ。撃破の札を出した将でも、再出撃・撤退・補充の帰還・
		-- 残った兵が尽きた時の 2 回目の「〜を撃破！」は止めない
		for _, kind in GundanNotice.kinds do
			expect(GundanNotice.gekihaZumiOf(kind, true)).toBe(kind == "Taihi" or kind == "Fuka")
			expect(GundanNotice.gekihaZumiOf(kind, false)).toBe(false)
		end
		-- 撃破の札を出した将が、待つ間に予備兵が戻って（一時退避へ。知らせなし）また尽きた時の「予備兵なし」も、同じ
		-- 撃破なので出さない。撃破の札を出していない将（予備兵があって倒れ、待つ間に尽きた）の「予備兵なし」は出す
		expect(GundanNotice.kindOf(fuka, taihi)).toBe(nil)
		local mata = GundanNotice.kindOf(taihi, fuka) :: GundanNotice.Kind
		expect(mata).toBe("Fuka")
		expect(GundanNotice.gekihaZumiOf(mata, true)).toBe(true)
		expect(GundanNotice.gekihaZumiOf(mata, false)).toBe(false)
		-- 出さない札の文（この 2 枚が「〜を撃破！」と食い違う）
		local n: GundanNotice.Notice = { kind = "Fuka", name = "上忍4", gun = "Tekigun", yobihei = 0 }
		expect(GundanNotice.titleOf(n)).toBe("上忍4が一時退避")
		expect(GundanNotice.detailOf(n)).toBe("予備兵なし")
	end
)

test(
	"窮地の知らせ（#339・#372）は、今ある上忍の軍団の知らせの種類。「{名前}が伏兵に囲まれた！」、何人かは全員の名前を 1 本にまとめて「令・紫苑が伏兵に囲まれた！」、弱体の罠は「カルマ・アトザ・アウンが糸脈で弱体化！」、倒されたら「{名前}が討たれた…」。添える文は無い",
	function()
		local function kyuchi(name: string, ninzu: number?, jakutai: string?): GundanNotice.Notice
			return {
				kind = "Kyuchi",
				name = name,
				gun = "Mikatagun",
				yobihei = 0,
				id = "KariRei",
				ninzu = ninzu,
				jakutai = jakutai,
			}
		end
		expect(table.find(GundanNotice.kinds, "Kyuchi") ~= nil).toBe(true)
		expect(table.find(GundanNotice.kinds, "Utareta") ~= nil).toBe(true)
		expect(GundanNotice.isNotice(kyuchi("令", 1))).toBe(true)
		expect(GundanNotice.isNotice(kyuchi("令"))).toBe(true)
		expect(GundanNotice.isNotice(kyuchi("令", 1, "Shimyaku"))).toBe(true)
		local wrong = kyuchi("令") :: any
		wrong.ninzu = "2"
		expect(GundanNotice.isNotice(wrong)).toBe(false)
		local wrongJakutai = kyuchi("令") :: any
		wrongJakutai.jakutai = 1
		expect(GundanNotice.isNotice(wrongJakutai)).toBe(false)
		expect(GundanNotice.titleOf(kyuchi("令", 1))).toBe("令が伏兵に囲まれた！")
		expect(GundanNotice.titleOf(kyuchi("令"))).toBe("令が伏兵に囲まれた！")
		expect(GundanNotice.detailOf(kyuchi("令"))).toBe("")
		-- 名前のまとめ方: 窮地の知らせは全員の名前を「・」でつなぐ（目標の文の matomeNameOf は長ければ最初の名前と人数）
		expect(GundanNotice.kyuchiNameOf({ "令" })).toBe("令")
		expect(GundanNotice.kyuchiNameOf({ "カルマ", "アトザ", "アウン" })).toBe(
			"カルマ・アトザ・アウン"
		)
		expect(GundanNotice.matomeNameOf({ "令" })).toBe("令")
		expect(GundanNotice.matomeNameOf({ "令", "紫苑" })).toBe("令・紫苑")
		expect(GundanNotice.matomeNameOf({ "令", "紫苑", "餡音" })).toBe("令・紫苑・餡音")
		expect(GundanNotice.matomeNameOf({ "カルマ", "アトザ", "アウン" })).toBe("カルマら3人")
		local sannin = GundanNotice.kyuchiNameOf({ "カルマ", "アトザ", "アウン" })
		-- 弱体の無い行も弱体の行も同じ形（#372 の PM判断 2026-12-06 13:45）。弱体の名前は定義の Na
		expect(GundanNotice.titleOf(kyuchi(GundanNotice.kyuchiNameOf({ "令", "紫苑" }), 2))).toBe(
			"令・紫苑が伏兵に囲まれた！"
		)
		expect(GundanNotice.titleOf(kyuchi(sannin, 3))).toBe(
			"カルマ・アトザ・アウンが伏兵に囲まれた！"
		)
		expect(GundanNotice.titleOf(kyuchi(sannin, 3, "Shimyaku"))).toBe(
			"カルマ・アトザ・アウンが糸脈で弱体化！"
		)
		expect(GundanNotice.titleOf(kyuchi("カルマ", 1, "Shimyaku"))).toBe("カルマが糸脈で弱体化！")
		-- 定義の無い弱体は「伏兵に囲まれた！」
		expect(GundanNotice.titleOf(kyuchi("令", 1, "Nai"))).toBe("令が伏兵に囲まれた！")
		-- 枠に入らなければ、最初の名前と人数 →（弱体の無い知らせだけ）「伏兵に」を省く、の順に縮める（クライアントが測る）
		local function habaMade(max: number): (string) -> boolean
			return function(title: string): boolean
				return (utf8.len(title) or #title) <= max
			end
		end
		expect(GundanNotice.titleOf(kyuchi(sannin, 3, "Shimyaku"), habaMade(20))).toBe(
			"カルマ・アトザ・アウンが糸脈で弱体化！"
		)
		expect(GundanNotice.titleOf(kyuchi(sannin, 3, "Shimyaku"), habaMade(18))).toBe(
			"カルマら3人が糸脈で弱体化！"
		)
		expect(GundanNotice.titleOf(kyuchi(sannin, 3), habaMade(16))).toBe(
			"カルマら3人が伏兵に囲まれた！"
		)
		expect(GundanNotice.titleOf(kyuchi(sannin, 3), habaMade(13))).toBe("カルマら3人が囲まれた！")
		-- 上忍のデータが引けなくてキャラクター ID が名前になった時は「伏兵に」を省く（一番狭い知らせの幅に入れる）
		expect(GundanNotice.titleOf(kyuchi("KariShion", 1), habaMade(14))).toBe("KariShionが囲まれた！")
		-- どれも入らなければ一番短い候補
		expect(GundanNotice.titleOf(kyuchi(sannin, 3, "Shimyaku"), habaMade(1))).toBe(
			"カルマら3人が糸脈で弱体化！"
		)
		local utareta: GundanNotice.Notice = { kind = "Utareta", name = "紫苑", gun = "Mikatagun", yobihei = 0 }
		expect(GundanNotice.isNotice(utareta)).toBe(true)
		expect(GundanNotice.titleOf(utareta)).toBe("紫苑が討たれた…")
		expect(GundanNotice.detailOf(utareta)).toBe("")
		-- 囲まれている間に倒された将の退避の札は出さない（代わりに「討たれた」。#213 の「同じ撃破で 2 枚出さない」と同じ決まり）。
		-- 窮地の 2 種類そのものは止めない
		expect(GundanNotice.gekihaZumiOf("Taihi", true)).toBe(true)
		expect(GundanNotice.gekihaZumiOf("Kyuchi", true)).toBe(false)
		expect(GundanNotice.gekihaZumiOf("Utareta", true)).toBe(false)
		expect(GundanNotice.damaruOf("Kyuchi", true)).toBe(false)
		expect(GundanNotice.damaruOf("Utareta", true)).toBe(false)
	end
)

test(
	"窮地の知らせは、どのステージの味方の将を 1〜3 人まとめても、タッチの配置で一番狭い知らせの行に縮める下限の文字で入る（同時に窮地の将は 3 人まで）",
	function()
		local narrowest = touchNoticesOf()
		local rowWidth = narrowest - 6 - 20
		local function hairuKa(title: string): boolean
			return BattleStatus.textWidth(title, CHIISAI) <= rowWidth
		end
		local hairanai: { string } = {}
		local kazu = 0
		for stageId, haichi in Haichi.definitions do
			local names: { string } = {}
			for _, entry in Jonin.entriesOf(haichi, Stages.get(stageId) :: Stages.Stage) do
				if not entry.shuryo and entry.gun == "Mikatagun" then
					table.insert(names, Jonin.new(entry, { x = 0, z = 0 }).displayName)
				end
			end
			local function check(list: { string })
				kazu += 1
				for _, kumi in { { "Kyuchi", nil }, { "Kyuchi", "Shimyaku" }, { "Utareta", nil } } :: { { any } } do
					local kind = kumi[1] :: GundanNotice.Kind
					-- 窮地の知らせは全員の名前（GundanService.kyuchiShirase）を、入る候補へ縮める（#372）
					local title = GundanNotice.titleOf({
						kind = kind,
						name = if kind == "Kyuchi"
							then GundanNotice.kyuchiNameOf(list)
							else GundanNotice.matomeNameOf(list),
						gun = "Mikatagun",
						yobihei = 0,
						ninzu = #list,
						jakutai = kumi[2],
					}, hairuKa)
					local width = BattleStatus.textWidth(title, CHIISAI)
					if width > rowWidth then
						table.insert(hairanai, `{stageId}「{title}」{width}`)
					end
				end
			end
			for a = 1, #names do
				check({ names[a] })
				for b = 1, #names do
					if b ~= a then
						check({ names[a], names[b] })
						for c = 1, #names do
							if c ~= a and c ~= b then
								check({ names[a], names[b], names[c] })
							end
						end
					end
				end
			end
		end
		-- PC の知らせの幅（HikeiNoticeController の WIDTH 320）では、伊賀3 の 3 人を縮めずに書ける（#372 の PM判断の文）
		local pc = 320 - 6 - 20 - 2
		expect(GundanNotice.titleOf({
			kind = "Kyuchi",
			name = GundanNotice.kyuchiNameOf({ "カルマ", "アトザ", "アウン" }),
			gun = "Mikatagun",
			yobihei = 0,
			ninzu = 3,
			jakutai = "Shimyaku",
		}, function(title: string): boolean
			return BattleStatus.textWidth(title, CHIISAI) <= pc
		end)).toBe("カルマ・アトザ・アウンが糸脈で弱体化！")
		expect(kazu > 100).toBe(true)
		expect(hairanai).toEqual({})
	end
)

test(
	"今の言語が en なら、上忍の軍団の知らせは英語で出る。名前が符号でも今の言語で解く（#392）",
	function()
		Moji.setGengo("en")
		local ok, err = pcall(function()
			expect(GundanNotice.titleOf(notice("Taihi", "A", 30))).toBe("A withdrew")
			expect(GundanNotice.detailOf(notice("Taihi", "A", 30))).toBe("Awaiting respawn / Reserves 30")
			expect(GundanNotice.detailOf(notice("Saishutsugeki", "A", 30, "Gate"))).toBe("From Gate / Reserves 30")
			expect(GundanNotice.detailOf(notice("Saishutsugeki", "A", 30))).toBe("Reserves 30")
			expect(GundanNotice.titleOf(notice("Uchitori", "A", 0))).toBe("Defeated A!")
			expect(GundanNotice.titleOf(notice("Kyoteki", "A", 0))).toBe("Strong foe A appears")
			expect(GundanNotice.titleOf(notice("Tettai", "A", 0))).toBe("A retreated")
			expect(GundanNotice.detailOf(notice("Tettai", "A", 0))).toBe("Can't respawn (out of troops)")
			local karma = Moji.namaeFugo("Character.Karma.Name", "カルマ")
			expect(GundanNotice.titleOf(notice("Taihi", karma, 30))).toBe("Karma withdrew")
			-- 並べた名前は今の言語のつなぎで並び、符号でも同じ並びになる
			expect(GundanNotice.narabiOf({ "A", "B", "C" })).toBe("A, B, C")
			expect(Moji.toku(GundanNotice.narabiFugoOf({ karma, "B" }))).toBe("Karma, B")
			expect(Moji.toku(GundanNotice.narabiFugoOf({ karma, "B" }), "ja")).toBe("カルマ・B")
			-- 窮地の知らせ: 何人かは最初の名前と人数へ縮める（サーバーが日本語でつないだ名前も、符号でつないだ名前も）
			local kyuchi = notice("Kyuchi", GundanNotice.narabiFugoOf({ karma, "B", "C" }), 0)
			kyuchi.ninzu = 3
			expect(GundanNotice.titleOf(kyuchi)).toBe("Karma, B, C are surrounded by an ambush!")
			expect(GundanNotice.titleOf(kyuchi, function(title: string): boolean
				return #title <= 22
			end)).toBe("Karma & co. (3) are surrounded!")
			kyuchi.name = "A・B・C"
			expect(GundanNotice.titleOf(kyuchi, function(title: string): boolean
				return #title <= 30
			end)).toBe("A & co. (3) are surrounded!")
			local matome = GundanNotice.uchitoriNew()
			GundanNotice.uchitoriIreru(matome, notice("Uchitori", "A", 0))
			GundanNotice.uchitoriIreru(matome, notice("Uchitori", karma, 0))
			expect(GundanNotice.uchitoriTitleOf(matome)).toBe("Defeated A, Karma! ×2")
		end)
		-- ほかの spec は既定の ja で走る
		Moji.setGengo(Moji.KITEI)
		if not ok then
			error(err, 0)
		end
	end
)

test(
	"名前の並びとまとめの符号は、日本語では今までの文と同じになる（サーバーが送る口。#392）",
	function()
		local names = { "カルマ", "アトザ", "アウン" }
		expect(GundanNotice.narabiOf(names)).toBe("カルマ・アトザ・アウン")
		expect(Moji.toku(GundanNotice.narabiFugoOf(names))).toBe("カルマ・アトザ・アウン")
		expect(Moji.toku(GundanNotice.kyuchiNameFugoOf(names))).toBe(GundanNotice.kyuchiNameOf(names))
		expect(Moji.toku(GundanNotice.matomeNameFugoOf(names))).toBe(GundanNotice.matomeNameOf(names))
		expect(GundanNotice.matomeNameOf(names)).toBe("カルマら3人")
		expect(Moji.toku(GundanNotice.matomeNameFugoOf({ "令", "紫苑" }))).toBe("令・紫苑")
		expect(GundanNotice.matomeNameFugoOf({ "令" })).toBe("令")
	end
)

test(
	"退避の知らせと台詞の話者を ID で照らす配線が、サーバーとクライアントに残っている（#424）",
	function()
		-- 知らせに上忍の ID を足すのはサーバー（足さないと、クライアントは黙って「説明していない」と決める）
		local kumi: { { string } } = {
			{ "src/server/Services/GundanService.luau", "jonin = joninId," },
			-- 台詞の側は、話者の名前でなくキャラクター ID を渡す
			{ "src/client/Controllers/SerifuController.luau", "SerifuIma.dasu(line.id, line.speaker, machiOf(machi))" },
			{ "src/client/Controllers/SerifuController.luau", "speaker = line.speaker, at = line.at" },
			-- 知らせの並びは、出している台詞・待っている台詞の話者の ID と、知らせの上忍の ID を比べる
			{ "src/client/Controllers/HikeiNoticeController.luau", "if ima then ima.speaker else nil, jonin)" },
			{
				"src/client/Controllers/HikeiNoticeController.luau",
				"Dankai.taihiSetsumeiOf(TaihiSerifu.isTaihi(each.id), each.speaker, jonin)",
			},
			{ "src/client/Controllers/HikeiNoticeController.luau", "jonin = notice.jonin" },
		}
		for _, each in kumi do
			local source = testkit.readFile(each[1]) :: string
			expect(source ~= nil).toBe(true)
			if not string.find(source, each[2], 1, true) then
				error(`{each[1]} に「{each[2]}」が無い`)
			end
		end
		-- 表示名で照らす形（SerifuIma の name）を残さない
		local ima = testkit.readFile("src/client/SerifuIma.luau") :: string
		if string.find(ima, "name: string", 1, true) then
			error("SerifuIma.luau に話者の表示名の欄が残る")
		end
	end
)
