--!strict
-- 記録の故障試験の、試験専用の境界の検査（#190 の PM判断 2026-11-14 21:59）。作り物の保存先だけで動かす。
-- 見ること: 専用のストアと鍵のほかは理由つきで断る／断るときと台本の失敗のとき、下の保存先を呼ばない／
-- 故障を掛けている間も、本物の PlayerStore が使う通常の保存先の呼び出しの数と値が、掛けないときと同じ／
-- サーバーのコードに故障の口が無い

local DataStoreWorld = require("../../.lune/lib/datastoreworld")
local KoshouKyokai = require("./KoshouKyokai")
local Tokugi = require("./Tokugi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local SPEC = { name = "Tokugi", new = Tokugi.new, normalize = Tokugi.normalize, apply = Tokugi.apply }
local PLAYER = { UserId = 1, Name = "A" }
local YONHON = { character = "Jin", makimono = 4 }
local SHIKEN = "KoshouShikenStudio"

-- 名前と鍵で中身を分け、名前・呼び出し・鍵ごとに数える作り物の保存先
local function newSekai()
	local sekai = {
		atai = {} :: { [string]: { [string]: any } },
		yobidashi = {} :: { [string]: number },
		gokei = 0,
	}
	local function kazoeru(name: string, yobi: string, key: string)
		local fuda = `{name}/{yobi}/{key}`
		sekai.yobidashi[fuda] = (sekai.yobidashi[fuda] or 0) + 1
		sekai.gokei += 1
	end
	function sekai.hiraku(name: string): KoshouKyokai.Hozonsaki
		sekai.atai[name] = sekai.atai[name] or {}
		local naka = sekai.atai[name]
		local hozonsaki = {}
		function hozonsaki.GetAsync(_: any, key: string): any
			kazoeru(name, "Get", key)
			return naka[key]
		end
		function hozonsaki.UpdateAsync(_: any, key: string, update: (old: any) -> any): any
			kazoeru(name, "Update", key)
			naka[key] = update(naka[key])
			return naka[key]
		end
		function hozonsaki.RemoveAsync(_: any, key: string): any
			kazoeru(name, "Remove", key)
			naka[key] = nil
			return nil
		end
		return hozonsaki
	end
	return sekai
end

local function tasu(old: any): any
	return (old or 0) + 1
end

local function oboeta(makimono: number): Tokugi.Data
	return { version = Tokugi.VERSION, characters = { Jin = { makimono = makimono, tokugi = { "Goriki1" } } } }
end

local function maki(data: any): number
	return Tokugi.recordOf(Tokugi.normalize(data) :: Tokugi.Data, "Jin").makimono
end

test(
	"ストアの名前: 試験専用の名前と丸ごと一致するものだけ通し、既存の 6 つとほかの名前は断る",
	function()
		expect(KoshouKyokai.storeHantei("KoshouShiken")).toBe("Ok")
		expect(KoshouKyokai.storeHantei("KoshouShikenStudio")).toBe("Ok")
		for _, kizon in KoshouKyokai.KIZON do
			expect(KoshouKyokai.storeHantei(kizon)).toBe("KizonStore")
			expect(KoshouKyokai.storeHantei(kizon .. "Studio")).toBe("KizonStore")
		end
		for _, name in
			{ "", "Koshou", "KoshouShiken2", "KoshouShikenStudioStudio", "XKoshouShiken", "koshoushiken", "ProgressX" }
		do
			expect(KoshouKyokai.storeHantei(name)).toBe("HokaStore")
		end
		expect(KoshouKyokai.storeHantei(nil)).toBe("HokaStore")
		expect(KoshouKyokai.storeHantei(1)).toBe("HokaStore")
		-- 試験専用の名前は、既存の名前と重ならない
		expect(table.find(KoshouKyokai.KIZON, KoshouKyokai.STORE)).toBe(nil)
	end
)

test("鍵: Shiken_<英数字>_<番号> だけ通し、本人の鍵と確認の読みの鍵は断る", function()
	expect(KoshouKyokai.kagiHantei("Shiken_a_1")).toBe("Ok")
	expect(KoshouKyokai.kagiHantei("Shiken_Shippai1_12")).toBe("Ok")
	expect(KoshouKyokai.kagiHantei("Player_1")).toBe("PlayerKagi")
	expect(KoshouKyokai.kagiHantei("Player_")).toBe("PlayerKagi")
	expect(KoshouKyokai.kagiHantei("Probe")).toBe("ProbeKagi")
	for _, key in { "", "Shiken_", "Shiken_a", "Shiken_a_", "Shiken_a_b", "Shiken__1", "shiken_a_1", "XShiken_a_1" } do
		expect(KoshouKyokai.kagiHantei(key)).toBe("HokaKagi")
	end
	-- 区切りを増やした形は通さない
	expect(KoshouKyokai.kagiHantei("Shiken_a_Player_1")).toBe("HokaKagi")
	expect(KoshouKyokai.kagiHantei(1)).toBe("HokaKagi")

	expect(KoshouKyokai.kagi("a", 1)).toBe("Shiken_a_1")
	expect(KoshouKyokai.kagiHantei(KoshouKyokai.kagi("Shippai1", 12))).toBe("Ok")
	expect(KoshouKyokai.kagi("a_b", 1)).toBe(nil)
	expect(KoshouKyokai.kagi("", 1)).toBe(nil)
	expect(KoshouKyokai.kagi("a", 0)).toBe(nil)
	expect(KoshouKyokai.kagi("a", 1.5)).toBe(nil)
end)

test(
	"予約語: 試行の名前 Player・Probe は大文字と小文字を問わず断り、含むだけの名前は通す",
	function()
		for _, shikou in { "Player", "player", "PLAYER", "pLaYeR", "Probe", "probe", "PROBE", "pRoBe" } do
			expect(KoshouKyokai.yoyaku(shikou)).toBe(true)
			expect(KoshouKyokai.kagiHantei(`Shiken_{shikou}_1`)).toBe("YoyakuKagi")
			expect(KoshouKyokai.hantei("KoshouShikenStudio", `Shiken_{shikou}_12`)).toBe("YoyakuKagi")
			-- 作る側も鍵を返さない
			expect(KoshouKyokai.kagi(shikou, 1)).toBe(nil)
		end
		-- 許す合成の鍵。予約語は丸ごと一致で見るので、含むだけの名前（Player1・Probe2・aPlayer）は通す
		for _, shikou in { "a", "Shippai1", "Tsujo", "Kaki2", "Player1", "Probe2", "aPlayer", "Players" } do
			expect(KoshouKyokai.yoyaku(shikou)).toBe(false)
			expect(KoshouKyokai.kagiHantei(`Shiken_{shikou}_1`)).toBe("Ok")
			expect(KoshouKyokai.kagi(shikou, 3)).toBe(`Shiken_{shikou}_3`)
		end
		-- 既存のストアでは、予約語の鍵でもストアの理由が先
		expect(KoshouKyokai.hantei("Progress", "Shiken_Player_1")).toBe("KizonStore")
		expect(KoshouKyokai.hantei("Hoka", "Shiken_Probe_1")).toBe("HokaStore")
	end
)

test("名前と鍵の両方: ストアを先に見て、既存のストアは試験の鍵でも断る", function()
	expect(KoshouKyokai.hantei("KoshouShikenStudio", "Shiken_a_1")).toBe("Ok")
	expect(KoshouKyokai.hantei("TokugiStudio", "Shiken_a_1")).toBe("KizonStore")
	expect(KoshouKyokai.hantei("Progress", "Player_1")).toBe("KizonStore")
	expect(KoshouKyokai.hantei("Hoka", "Shiken_a_1")).toBe("HokaStore")
	expect(KoshouKyokai.hantei("KoshouShikenStudio", "Player_1")).toBe("PlayerKagi")
	expect(KoshouKyokai.hantei("KoshouShiken", "Probe")).toBe("ProbeKagi")
	for _, riyu in { "Ok", "KizonStore", "HokaStore", "PlayerKagi", "ProbeKagi", "YoyakuKagi", "HokaKagi" } do
		expect(#KoshouKyokai.riyuBun(riyu :: KoshouKyokai.Riyu) > 0).toBe(true)
	end
end)

test(
	"専用ではないストアは包まない: 台本があっても理由を返すだけで、下の保存先を呼ばない",
	function()
		local sekai = newSekai()
		local daihon: KoshouKyokai.Daihon = { yomiMae = 9, kakiMae = 9, kakiAto = 9 }
		for name, riyu in
			{
				Progress = "KizonStore",
				ProgressStudio = "KizonStore",
				Tokugi = "KizonStore",
				TokugiStudio = "KizonStore",
				Jukurendo = "KizonStore",
				JukurendoStudio = "KizonStore",
				Hoka = "HokaStore",
			}
		do
			local tsutsumi, kekka, kazu = KoshouKyokai.tsutsumu(name, sekai.hiraku(name), daihon)
			expect(tsutsumi).toBe(nil)
			expect(kekka).toBe(riyu)
			expect(kazu).toBe(nil)
		end
		expect(sekai.gokei).toBe(0)
		expect(daihon).toEqual({ yomiMae = 9, kakiMae = 9, kakiAto = 9 })
	end
)

test(
	"専用ではない鍵は断る: 台本を使わず、下の保存先を呼ばず、理由をエラーで返す",
	function()
		local sekai = newSekai()
		local daihon: KoshouKyokai.Daihon = { yomiMae = 9, kakiMae = 9, kakiAto = 9 }
		local tsutsumi, _, kazu = KoshouKyokai.tsutsumu(SHIKEN, sekai.hiraku(SHIKEN), daihon)
		assert(tsutsumi and kazu, "試験専用の名前は包める")
		local kotowatta = 0
		for key, riyu in
			{
				Player_1 = "PlayerKagi",
				Probe = "ProbeKagi",
				Shiken_a = "HokaKagi",
				Hoka = "HokaKagi",
				Shiken_Player_1 = "YoyakuKagi",
				Shiken_player_2 = "YoyakuKagi",
				Shiken_Probe_1 = "YoyakuKagi",
				Shiken_PROBE_3 = "YoyakuKagi",
			} :: { [string]: string }
		do
			expect(function()
				tsutsumi:GetAsync(key)
			end).toThrow(`故障試験の境界: {KoshouKyokai.riyuBun(riyu :: KoshouKyokai.Riyu)}（{riyu}`)
			expect(function()
				tsutsumi:UpdateAsync(key, tasu)
			end).toThrow(riyu)
			expect(function()
				tsutsumi:RemoveAsync(key)
			end).toThrow(riyu)
			kotowatta += 3
		end
		expect(kazu).toEqual({ kotowatta = kotowatta, koshou = 0, okure = 0 })
		expect(sekai.gokei).toBe(0)
		expect(daihon).toEqual({ yomiMae = 9, kakiMae = 9, kakiAto = 9 })
	end
)

test(
	"台本: 読みと書く前の失敗は下を呼ばず、書いた後の失敗は値が入っている。回数が尽きると通る",
	function()
		local sekai = newSekai()
		local daihon = KoshouKyokai.daihon()
		local tsutsumi, _, kazu = KoshouKyokai.tsutsumu(SHIKEN, sekai.hiraku(SHIKEN), daihon)
		assert(tsutsumi and kazu, "試験専用の名前は包める")
		local key = KoshouKyokai.kagi("a", 1) :: string

		-- 台本が空なら、そのまま下へ通る
		expect(tsutsumi:UpdateAsync(key, tasu)).toBe(1)
		expect(tsutsumi:GetAsync(key)).toBe(1)

		daihon.yomiMae = 2
		for _ = 1, 2 do
			expect(function()
				tsutsumi:GetAsync(key)
			end).toThrow("故障試験の台本: 読みの失敗")
		end
		expect(sekai.yobidashi[`{SHIKEN}/Get/{key}`]).toBe(1)
		expect(tsutsumi:GetAsync(key)).toBe(1)

		daihon.kakiMae = 1
		expect(function()
			tsutsumi:UpdateAsync(key, tasu)
		end).toThrow("書く前の失敗")
		expect(sekai.atai[SHIKEN][key]).toBe(1)
		expect(sekai.yobidashi[`{SHIKEN}/Update/{key}`]).toBe(1)

		daihon.kakiAto = 1
		expect(function()
			tsutsumi:UpdateAsync(key, tasu)
		end).toThrow("書いた後の応答の失敗")
		expect(sekai.atai[SHIKEN][key]).toBe(2)
		expect(tsutsumi:UpdateAsync(key, tasu)).toBe(3)

		-- 削除には故障を掛けない
		daihon.yomiMae, daihon.kakiMae, daihon.kakiAto = 1, 1, 1
		tsutsumi:RemoveAsync(key)
		expect(sekai.atai[SHIKEN][key]).toBe(nil)
		expect(daihon).toEqual({ yomiMae = 1, kakiMae = 1, kakiAto = 1, yomiOkure = 0, kakiOkure = 0 })
		expect(kazu).toEqual({ kotowatta = 0, koshou = 4, okure = 0 })
	end
)

-- 本物の PlayerStore を作り物の通常の保存先で動かし、読み込み・保存 2 回・削除までの呼び出しの数と値を返す。
-- koshou が true なら、同じテストの中で試験専用の包みに故障を掛け続け、合間に読み書きする。
-- 包みの下は別の作り物の保存先（newSekai）で、PlayerStore の保存先（DataStoreWorld）と DataStoreService を共有しない。
-- ここで見張れるのは、境界のモジュールに共有の状態が無く、包みの故障が通常の経路の数と値を変えないことまで。
-- 包みを PlayerStore につないだ経路（縫い目）は未実装で、ここでは見ていない
local function tsujoWoUgokasu(koshou: boolean)
	local world = DataStoreWorld.newWorld(oboeta(5), { studio = true })
	local PlayerStore = world.loadPlayerStore()
	local store = PlayerStore.new(SPEC)
	local sekai = newSekai()
	local kazu: KoshouKyokai.Kazu? = nil
	local function shikenWoYobu()
		if not koshou then
			return
		end
		local daihon: KoshouKyokai.Daihon = { yomiMae = 1, kakiMae = 1, kakiAto = 1 }
		local tsutsumi, _, kazoeta = KoshouKyokai.tsutsumu(SHIKEN, sekai.hiraku(SHIKEN), daihon)
		assert(tsutsumi and kazoeta, "試験専用の名前は包める")
		local key = KoshouKyokai.kagi("Tsujo", 1) :: string
		expect(pcall(tsutsumi.GetAsync, tsutsumi, key)).toBe(false)
		expect(pcall(tsutsumi.UpdateAsync, tsutsumi, key, tasu)).toBe(false)
		expect(pcall(tsutsumi.UpdateAsync, tsutsumi, key, tasu)).toBe(false)
		-- 通常の名前と鍵で故障を頼んでも断られる
		expect((KoshouKyokai.tsutsumu("TokugiStudio", sekai.hiraku("Dame"), daihon))).toBe(nil)
		expect(pcall(tsutsumi.UpdateAsync, tsutsumi, `Player_{PLAYER.UserId}`, tasu)).toBe(false)
		kazu = {
			kotowatta = (if kazu then kazu.kotowatta else 0) + kazoeta.kotowatta,
			koshou = (if kazu then kazu.koshou else 0) + kazoeta.koshou,
		}
	end
	store.start()
	shikenWoYobu()
	world.added.fire(PLAYER)
	world.clock.advance(1)
	shikenWoYobu()
	store.change(PLAYER, YONHON)
	shikenWoYobu()
	world.clock.advance(1)
	local ichidome = { unsaved = store.isUnsaved(PLAYER), maki = maki(world.saved), yomi = PlayerStore.yomiBun(PLAYER) }
	store.change(PLAYER, YONHON)
	world.clock.advance(1)
	shikenWoYobu()
	local nidome =
		{ unsaved = store.isUnsaved(PLAYER), maki = maki(world.saved), pending = store.describe(PLAYER).pending }
	local keshita = false
	world.clock.spawn(function()
		keshita = store.reset(PLAYER)
	end)
	shikenWoYobu()
	world.clock.advance(1)
	return {
		tsujo = {
			namae = world.namae,
			kagi = world.kagi,
			reads = world.reads,
			attempts = world.attempts,
			writes = world.writes,
			probes = world.probes,
			warnings = #world.warnings,
			ichidome = ichidome,
			nidome = nidome,
			keshita = keshita,
		},
		shiken = sekai,
		kazu = kazu,
	}
end

test(
	"通常の経路: 試験専用の包みに故障を掛け続けても、本物の PlayerStore の保存は通り、通常の保存先の呼び出しの数は増えない",
	function()
		local kijun = tsujoWoUgokasu(false)
		local koshou = tsujoWoUgokasu(true)
		-- 基準: 読み込み 1・保存 2・削除 1 と確認の読み 1。保存は 2 回とも 1 度で書けている
		expect(kijun.tsujo.kagi).toEqual({ Player_1 = 4, Probe = 1 })
		expect(kijun.tsujo.attempts).toBe(2)
		expect(kijun.tsujo.writes).toBe(2)
		expect(kijun.tsujo.ichidome).toEqual({ unsaved = false, maki = 9, yomi = "TokugiStudio:Atta/1/0/0" })
		expect(kijun.tsujo.nidome).toEqual({ unsaved = false, maki = 13, pending = 0 })
		expect(kijun.tsujo.keshita).toBe(true)
		expect(kijun.tsujo.warnings).toBe(0)
		expect(kijun.shiken.gokei).toBe(0)
		-- 故障を掛けた側も、通常の保存先に渡った名前・鍵ごとの回数・読み書きの数・値・警告が基準と同じ
		expect(koshou.tsujo).toEqual(kijun.tsujo)
		for _, name in koshou.tsujo.namae do
			expect(name).toBe("TokugiStudio")
		end
		-- 故障は起きていて（5 回 × 読み 1・書く前 1・書いた後 1）、試験の保存先に届いたのは書いた後の失敗の 1 回ずつだけ
		expect(koshou.kazu).toEqual({ kotowatta = 5, koshou = 15 })
		expect(koshou.shiken.yobidashi).toEqual({ [`{SHIKEN}/Update/Shiken_Tsujo_1`] = 5 })
		expect(koshou.shiken.atai.Dame).toEqual({})
	end
)

-- 遅れの台本（#190 の PM判断 2026-11-15 09:45「接続・遅延シナリオはまず合成データの設計と検証のみ」）。
-- 作り物の保存先と合成の時計だけで動かす。待つ関数は時計を進め、待つ間に割り込む動きを 1 つ挟める
local function newTokei()
	local tokei = { ima = 0, matta = {} :: { number }, aida = nil :: (() -> ())? }
	function tokei.matsu(byou: number)
		table.insert(tokei.matta, byou)
		local aida = tokei.aida
		tokei.aida = nil
		if aida then
			aida()
		end
		tokei.ima += byou
	end
	return tokei
end

test(
	"遅れの台本（読み）: 下の結果を持ったまま待ち、待つ間の書き込みを知らない古い読みを返す。効くのは次の 1 回だけ",
	function()
		local sekai, tokei, daihon = newSekai(), newTokei(), KoshouKyokai.daihon()
		local tsutsumi, _, kazu = KoshouKyokai.tsutsumu(SHIKEN, sekai.hiraku(SHIKEN), daihon, tokei.matsu)
		assert(tsutsumi and kazu, "包めるはず")
		local kagi = KoshouKyokai.kagi("Okure", 1) :: string
		tsutsumi:UpdateAsync(kagi, tasu)
		daihon.yomiOkure = 3
		-- 待つ間に、同じ鍵へもう 1 回書く
		tokei.aida = function()
			tsutsumi:UpdateAsync(kagi, tasu)
		end
		expect(tsutsumi:GetAsync(kagi)).toBe(1)
		expect(sekai.atai[SHIKEN][kagi]).toBe(2)
		expect(tokei.ima).toBe(3)
		expect(daihon.yomiOkure).toBe(0)
		-- 次の読みは待たず、今の値を返す
		expect(tsutsumi:GetAsync(kagi)).toBe(2)
		expect(tokei.matta).toEqual({ 3 })
		expect(kazu).toEqual({ kotowatta = 0, koshou = 0, okure = 1 })
	end
)

test(
	"遅れの台本: 待つ関数を渡していない包みは、遅れを黙って飛ばさずに断る（下を呼ばず、台本も減らない）",
	function()
		local sekai, daihon = newSekai(), KoshouKyokai.daihon()
		local tsutsumi, _, kazu = KoshouKyokai.tsutsumu(SHIKEN, sekai.hiraku(SHIKEN), daihon)
		assert(tsutsumi and kazu, "包めるはず")
		local kagi = KoshouKyokai.kagi("Okure", 3) :: string
		daihon.yomiOkure = 1
		daihon.kakiOkure = 1
		expect(pcall(tsutsumi.GetAsync, tsutsumi, kagi)).toBe(false)
		expect(pcall(tsutsumi.UpdateAsync, tsutsumi, kagi, tasu)).toBe(false)
		expect(sekai.gokei).toBe(0)
		expect(daihon.yomiOkure).toBe(1)
		expect(daihon.kakiOkure).toBe(1)
		expect(kazu).toEqual({ kotowatta = 0, koshou = 0, okure = 0 })
	end
)
