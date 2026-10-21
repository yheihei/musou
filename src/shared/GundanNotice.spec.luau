--!strict
local BattleStatus = require("./BattleStatus")
local Characters = require("./Characters")
local Gun = require("./Gun")
local GundanNotice = require("./GundanNotice")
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
		expect(GundanNotice.titleOf(notice("Taihi", "味方将3", 60))).toBe("味方将3が一時退避")
		expect(GundanNotice.detailOf(notice("Taihi", "味方将3", 60))).toBe("再出撃待ち ・ 予備兵 60")
		expect(GundanNotice.titleOf(notice("Saishutsugeki", "敵将1", 50, "峠のふもと"))).toBe(
			"敵将1が再出撃"
		)
		expect(GundanNotice.detailOf(notice("Saishutsugeki", "敵将1", 50, "峠のふもと"))).toBe(
			"峠のふもとから ・ 予備兵 50"
		)
		expect(GundanNotice.detailOf(notice("Saishutsugeki", "敵将1", 0))).toBe("予備兵 0")
		expect(GundanNotice.titleOf(notice("Fuka", "敵将2", 0))).toBe("敵将2は再出撃不可")
		expect(GundanNotice.detailOf(notice("Fuka", "敵将2", 0))).toBe("予備兵なし")
		expect(GundanNotice.titleOf(notice("Tettai", "味方将 ハヤテ", 0))).toBe("味方将 ハヤテが撤退")
		expect(GundanNotice.detailOf(notice("Tettai", "味方将 ハヤテ", 0))).toBe(
			"再出撃不可（兵が尽きた）"
		)
		-- 名前に陣営が無くても足さない（陣営は表示名が持つ。#119）
		expect(GundanNotice.titleOf(notice("Taihi", "試験の上忍1", 60))).toBe("試験の上忍1が一時退避")
		-- 予備兵の端数は切り捨て、0 未満は 0
		expect(GundanNotice.detailOf(notice("Taihi", "敵将1", 12.7))).toBe("再出撃待ち ・ 予備兵 12")
		expect(GundanNotice.detailOf(notice("Taihi", "敵将1", -3))).toBe("再出撃待ち ・ 予備兵 0")
	end
)

-- 知らせの枠（HikeiNoticeController）の幅 320 から、左端の帯 6 と左右の余白 20 を引いた、見出しと添える文の幅
local MOJI_HABA = 320 - 6 - 20
-- 見出しの大きさ（秘計の知らせと同じ Ui.TextSize.Large）と、幅に入らないときに縮める下限・添える文の大きさ（Ui.TextSize.Small）
local MIDASHI = 24
local CHIISAI = 14

test(
	"見出しは今のステージの上忍の名前（#119 の「敵将1」「味方将3」）なら縮めずに入り、正式な名前に陣営を付けた名前でも縮める下限で入る。添える文はいつも入る",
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
		expect(table.find(mijikai, "敵将1") ~= nil).toBe(true)
		expect(table.find(subete, "味方将 ハヤテ") ~= nil).toBe(true)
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

test("正しい形の知らせだけを受け付ける", function()
	expect(GundanNotice.isNotice(notice("Taihi", "敵将1", 60))).toBe(true)
	expect(GundanNotice.isNotice(notice("Saishutsugeki", "敵将1", 50, "門前"))).toBe(true)
	expect(GundanNotice.isNotice(nil)).toBe(false)
	expect(GundanNotice.isNotice("Taihi")).toBe(false)
	local wrongKind = notice("Taihi", "敵将1", 60) :: any
	wrongKind.kind = "Fukkatsu"
	expect(GundanNotice.isNotice(wrongKind)).toBe(false)
	local wrongGun = notice("Taihi", "敵将1", 60) :: any
	wrongGun.gun = "Igagun"
	expect(GundanNotice.isNotice(wrongGun)).toBe(false)
	local noName = notice("Taihi", "", 60) :: any
	expect(GundanNotice.isNotice(noName)).toBe(false)
	local noYobihei = notice("Taihi", "敵将1", 60) :: any
	noYobihei.yobihei = nil
	expect(GundanNotice.isNotice(noYobihei)).toBe(false)
	local wrongSaki = notice("Saishutsugeki", "敵将1", 60) :: any
	wrongSaki.saki = 3
	expect(GundanNotice.isNotice(wrongSaki)).toBe(false)
end)
