--!strict
-- 記録の故障試験の、試験専用の境界の検査（#190 の PM判断 2026-11-14 21:59）。作り物の保存先だけで動かす。
-- 見ること: 専用のストアと鍵のほかは理由つきで断る／断るときと台本の失敗のとき、下の保存先を呼ばない／
-- 故障を掛けている間も、本物の PlayerStore が使う通常の保存先の呼び出しの数と値が、掛けないときと同じ／
-- サーバーのコードに故障の口が無い

local fs = require("@lune/fs")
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

-- src/server の .luau を全部読む（パスと中身）
local function serverNoSource(): { [string]: string }
	local found: { [string]: string } = {}
	local function miru(dir: string)
		for _, name in fs.readDir(dir) do
			local path = `{dir}/{name}`
			if fs.isDir(path) then
				miru(path)
			elseif string.match(name, "%.luau$") then
				found[path] = fs.readFile(path)
			end
		end
	end
	miru("src/server")
	return found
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

test(
	"台本は包みごと: 片方の包みの故障は、もう片方の包みと、包んでいない同じ世界の保存先に効かない",
	function()
		local sekai = newSekai()
		local koshouAri: KoshouKyokai.Daihon = { yomiMae = 9, kakiMae = 9, kakiAto = 9 }
		local a = KoshouKyokai.tsutsumu(SHIKEN, sekai.hiraku(SHIKEN), koshouAri)
		local b = KoshouKyokai.tsutsumu("KoshouShiken", sekai.hiraku("KoshouShiken"), KoshouKyokai.daihon())
		assert(a and b, "試験専用の名前は包める")
		local tsujo = sekai.hiraku("TokugiStudio")
		local key = KoshouKyokai.kagi("a", 1) :: string
		expect(function()
			a:UpdateAsync(key, tasu)
		end).toThrow("書く前の失敗")
		expect(b:UpdateAsync(key, tasu)).toBe(1)
		expect(tsujo:UpdateAsync("Player_1", tasu)).toBe(1)
		expect(tsujo:GetAsync("Player_1")).toBe(1)
		-- 試験のストアの値は、通常のストアの値と分かれている
		expect(sekai.atai[SHIKEN][key]).toBe(nil)
		expect(sekai.atai.TokugiStudio).toEqual({ Player_1 = 1 })
		expect(sekai.yobidashi).toEqual({
			[`KoshouShiken/Update/{key}`] = 1,
			["TokugiStudio/Update/Player_1"] = 1,
			["TokugiStudio/Get/Player_1"] = 1,
		})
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

test(
	"サーバーのコード: 故障の口と境界の包みをつないでおらず、PlayerStore に渡す名前は KIZON の 3 つだけ",
	function()
		local sources = serverNoSource()
		expect(sources["src/server/PlayerStore.luau"] ~= nil).toBe(true)
		local namae: { string } = {}
		for path, source in sources do
			if string.find(source, "KoshouKyokai", 1, true) then
				-- 名前を出してよいのは PlayerStore の注釈だけ。require はどこにも無い
				expect(path).toBe("src/server/PlayerStore.luau")
			end
			expect(string.find(source, "require%([^\n]*KoshouKyokai")).toBe(nil)
			expect(string.find(source, "setKoshou%s*%(")).toBe(nil)
			expect(string.find(source, "koshou%s*==")).toBe(nil)
			for name in string.gmatch(source, 'PlayerStore%.new%(%{%s*name = "(%w+)"') do
				table.insert(namae, name)
			end
		end
		table.sort(namae)
		local kizon = table.clone(KoshouKyokai.KIZON)
		table.sort(kizon)
		expect(namae).toEqual(kizon)
		-- 読み込んだ本物の PlayerStore にも、障害を作る関数が無い
		local PlayerStore = DataStoreWorld.newWorld(nil, { studio = true }).loadPlayerStore()
		expect(PlayerStore.setKoshou).toBe(nil)
		-- DataStore を開くのは PlayerStore だけ
		for path, source in sources do
			if path ~= "src/server/PlayerStore.luau" then
				expect(string.find(source, ":GetDataStore(", 1, true)).toBe(nil)
			end
		end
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
	"遅れの台本（書き）: 下を呼ぶ前に待ち、待つ間の読みには前の値が返る。待った後に値が入る",
	function()
		local sekai, tokei, daihon = newSekai(), newTokei(), KoshouKyokai.daihon()
		local tsutsumi, _, kazu = KoshouKyokai.tsutsumu(SHIKEN, sekai.hiraku(SHIKEN), daihon, tokei.matsu)
		assert(tsutsumi and kazu, "包めるはず")
		local kagi = KoshouKyokai.kagi("Okure", 2) :: string
		tsutsumi:UpdateAsync(kagi, tasu)
		daihon.kakiOkure = 2
		local aidaNoYomi: any = nil
		local aidaNoKaki = -1
		tokei.aida = function()
			aidaNoYomi = tsutsumi:GetAsync(kagi)
			aidaNoKaki = sekai.yobidashi[`{SHIKEN}/Update/{kagi}`]
		end
		expect(tsutsumi:UpdateAsync(kagi, tasu)).toBe(2)
		expect(aidaNoYomi).toBe(1)
		-- 待つ間は、下の書き込みを呼んでいない（最初の 1 回のまま）
		expect(aidaNoKaki).toBe(1)
		expect(sekai.atai[SHIKEN][kagi]).toBe(2)
		expect(tokei.ima).toBe(2)
		expect(daihon.kakiOkure).toBe(0)
		expect(kazu).toEqual({ kotowatta = 0, koshou = 0, okure = 1 })
	end
)

test(
	"遅れの台本: 帰還の待ち（HozonMachi）より長い読みの遅れを、合成の時計で作れる",
	function()
		local Config = require("./Config")
		local sekai, tokei, daihon = newSekai(), newTokei(), KoshouKyokai.daihon()
		local tsutsumi = KoshouKyokai.tsutsumu(SHIKEN, sekai.hiraku(SHIKEN), daihon, tokei.matsu)
		assert(tsutsumi, "包めるはず")
		local kagi = KoshouKyokai.kagi("Kigen", 1) :: string
		tsutsumi:UpdateAsync(kagi, tasu)
		daihon.yomiOkure = Config.Ido.HozonMachi + 1
		-- 待ちの途中（期限の時刻）では、読みはまだ返っていない
		local kaetta = false
		local kigenDeKaetta: boolean? = nil
		tokei.aida = function()
			kigenDeKaetta = kaetta
		end
		local yonda = tsutsumi:GetAsync(kagi)
		kaetta = true
		expect(kigenDeKaetta).toBe(false)
		expect(yonda).toBe(1)
		expect(tokei.ima > Config.Ido.HozonMachi).toBe(true)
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

test(
	"遅れの台本: 専用でない鍵は待つ前に断り、遅れは別の包みと包んでいない保存先に効かない",
	function()
		local sekai, tokei, daihon = newSekai(), newTokei(), KoshouKyokai.daihon()
		local shita = sekai.hiraku(SHIKEN)
		local tsutsumi, _, kazu = KoshouKyokai.tsutsumu(SHIKEN, shita, daihon, tokei.matsu)
		local betsuTokei = newTokei()
		local betsu = KoshouKyokai.tsutsumu(SHIKEN, shita, KoshouKyokai.daihon(), betsuTokei.matsu)
		assert(tsutsumi and kazu and betsu, "包めるはず")
		local kagi = KoshouKyokai.kagi("Okure", 4) :: string
		daihon.yomiOkure = 5
		daihon.kakiOkure = 5
		for _, warui in { "Player_1", "Probe", "Shiken_Player_1", "Hoka" } do
			expect(pcall(tsutsumi.GetAsync, tsutsumi, warui)).toBe(false)
			expect(pcall(tsutsumi.UpdateAsync, tsutsumi, warui, tasu)).toBe(false)
		end
		expect(sekai.gokei).toBe(0)
		expect(tokei.matta).toEqual({})
		expect(daihon.yomiOkure).toBe(5)
		-- 別の包みと、包んでいない保存先は待たない
		betsu:UpdateAsync(kagi, tasu)
		expect(betsu:GetAsync(kagi)).toBe(1)
		expect(shita:GetAsync(kagi)).toBe(1)
		expect(betsuTokei.matta).toEqual({})
		expect(tokei.matta).toEqual({})
		expect(kazu.kotowatta).toBe(8)
		expect(kazu.okure).toBe(0)
	end
)

-- 接続の合成の比較（#190 の PM判断 2026-11-15 11:45）。PlayerStore の縫い目は足さず、1 つの作り物の世界を、
-- 包みを通る試験の側と、包まない通常の側（TokugiStudio の Player_1 と Probe）の両方から使う。
-- 通常の側は、試験の側の呼び出しの合間と、遅れの台本で待っている最中に読み書きする。
-- 名前ごとに中身が分かれるのは作り物の作りで、本物の DataStore の根拠にはしない
local TSUJO = "TokugiStudio"
local TSUJO_KAGI = "Player_1"

-- 名前が name の呼び出しの札だけを取り出す
local function fudaNo(sekai: any, name: string): { [string]: number }
	local fuda: { [string]: number } = {}
	for ichi, kazu in sekai.yobidashi do
		if string.sub(ichi, 1, #name + 1) == `{name}/` then
			fuda[ichi] = kazu
		end
	end
	return fuda
end

-- daihonAri: 試験の側に失敗 3 つと遅れ 2 つの台本を掛ける。tsujoAri: 通常の側を動かす。
-- 試験の側の呼び出しは 7 回、通常の側は 5 回（確認の読み・読み・書きを 1 回ずつ）で、どちらも台本と相手の有無で数を変えない
local function narabete(daihonAri: boolean, tsujoAri: boolean)
	local sekai, tokei, daihon = newSekai(), newTokei(), KoshouKyokai.daihon()
	local tsujo = sekai.hiraku(TSUJO)
	local tsutsumi, _, kazu = KoshouKyokai.tsutsumu(SHIKEN, sekai.hiraku(SHIKEN), daihon, tokei.matsu)
	assert(tsutsumi and kazu, "包めるはず")
	local kagi = KoshouKyokai.kagi("Narabe", 1) :: string
	local tsujoKekka: { any } = {}
	local shikenKekka: { any } = {}
	local machiNoAida = 0
	local function tsujoWoYobu()
		if not tsujoAri then
			return
		end
		table.insert(tsujoKekka, tsujo:GetAsync("Probe") == nil)
		table.insert(tsujoKekka, tsujo:GetAsync(TSUJO_KAGI) or 0)
		table.insert(tsujoKekka, tsujo:UpdateAsync(TSUJO_KAGI, tasu))
	end
	-- 失敗は "x" で残す
	local function shikenWoYomu()
		local ok, yonda = pcall(tsutsumi.GetAsync, tsutsumi, kagi)
		table.insert(shikenKekka, if ok then yonda else "x")
	end
	local function shikenWoKaku()
		local ok, kaita = pcall(tsutsumi.UpdateAsync, tsutsumi, kagi, tasu)
		table.insert(shikenKekka, if ok then kaita else "x")
	end
	-- 通常の側を、試験の側が待っている最中に動かす。待たなかったとき（台本なし）は、返った直後に動かす
	local function machiNiHasamu(shiken: () -> ())
		local hasanda = false
		tokei.aida = function()
			hasanda = true
			machiNoAida += 1
			tsujoWoYobu()
		end
		shiken()
		tokei.aida = nil
		if not hasanda then
			tsujoWoYobu()
		end
	end

	tsujoWoYobu()
	shikenWoKaku()
	if daihonAri then
		daihon.yomiMae, daihon.kakiMae, daihon.kakiAto = 1, 1, 1
	end
	shikenWoYomu()
	tsujoWoYobu()
	shikenWoKaku()
	tsujoWoYobu()
	shikenWoKaku()
	if daihonAri then
		daihon.yomiOkure = 3
	end
	machiNiHasamu(shikenWoYomu)
	if daihonAri then
		daihon.kakiOkure = 2
	end
	machiNiHasamu(shikenWoKaku)
	shikenWoYomu()
	return {
		tsujo = { kekka = tsujoKekka, fuda = fudaNo(sekai, TSUJO), atai = sekai.atai[TSUJO] },
		shiken = {
			kekka = shikenKekka,
			fuda = fudaNo(sekai, SHIKEN),
			atai = sekai.atai[SHIKEN],
			kazu = kazu,
			daihon = daihon,
			matta = tokei.matta,
		},
		kagi = kagi,
		machiNoAida = machiNoAida,
		sekai = sekai,
		tsutsumi = tsutsumi,
	}
end

test(
	"並べる（通常の側）: 試験の側の失敗と遅れの台本で、包まない通常の保存先の呼び出しの数・返った値・中身が変わらない",
	function()
		local kijun = narabete(false, true)
		local daihonAri = narabete(true, true)
		-- 基準: 確認の読み・読み・書きを 5 回ずつ。読みは前の値、書きは 1 ずつ増える
		expect(kijun.tsujo.kekka).toEqual({ true, 0, 1, true, 1, 2, true, 2, 3, true, 3, 4, true, 4, 5 })
		expect(kijun.tsujo.fuda).toEqual({
			[`{TSUJO}/Get/Probe`] = 5,
			[`{TSUJO}/Get/{TSUJO_KAGI}`] = 5,
			[`{TSUJO}/Update/{TSUJO_KAGI}`] = 5,
		})
		expect(kijun.tsujo.atai).toEqual({ [TSUJO_KAGI] = 5 })
		expect(kijun.shiken.kazu).toEqual({ kotowatta = 0, koshou = 0, okure = 0 })
		expect(kijun.machiNoAida).toBe(0)
		-- 台本ありでも、通常の側は基準と同じ
		expect(daihonAri.tsujo).toEqual(kijun.tsujo)
		-- 台本は起きている（失敗 3・遅れ 2）。通常の側の 2 回は、試験の側が待っている最中に動いた
		expect(daihonAri.shiken.kazu).toEqual({ kotowatta = 0, koshou = 3, okure = 2 })
		expect(daihonAri.shiken.matta).toEqual({ 3, 2 })
		expect(daihonAri.machiNoAida).toBe(2)
		-- 通常の側は待つ関数を 1 回も呼ばない（待ちは試験の側の 2 回だけ）
		expect(kijun.shiken.matta).toEqual({})
	end
)

test(
	"並べる（試験の側）: 通常の側の読み書きの有無で、包みを通る呼び出しの数・返った値・中身・台本の残りが変わらない",
	function()
		for _, daihonAri in { true, false } do
			local hitori = narabete(daihonAri, false)
			local narabi = narabete(daihonAri, true)
			expect(narabi.shiken).toEqual(hitori.shiken)
			expect(hitori.tsujo).toEqual({ kekka = {}, fuda = {}, atai = {} })
			expect(narabi.tsujo.atai).toEqual({ [TSUJO_KAGI] = 5 })
		end
		-- 台本あり: 書き 1／読みの失敗／書く前の失敗（入らない）／書いた後の失敗（入る）／遅れた読み 2／遅れた書き 3／読み 3
		local ari = narabete(true, true).shiken
		expect(ari.kekka).toEqual({ 1, "x", "x", "x", 2, 3, 3 })
		expect(ari.fuda).toEqual({
			[`{SHIKEN}/Update/Shiken_Narabe_1`] = 3,
			[`{SHIKEN}/Get/Shiken_Narabe_1`] = 2,
		})
		expect(ari.atai).toEqual({ Shiken_Narabe_1 = 3 })
		expect(ari.daihon).toEqual({ yomiMae = 0, kakiMae = 0, kakiAto = 0, yomiOkure = 0, kakiOkure = 0 })
		-- 台本なし: 7 回とも通る
		local nashi = narabete(false, true).shiken
		expect(nashi.kekka).toEqual({ 1, 1, 2, 3, 3, 4, 4 })
		expect(nashi.atai).toEqual({ Shiken_Narabe_1 = 4 })
	end
)

test(
	"並べる（混同）: 試験の名前には試験の鍵だけ、通常の名前には本人の鍵と確認の読みだけが届き、試行の名前と鍵は入れ替えられない",
	function()
		local narabi = narabete(true, true)
		local sekai, tsutsumi = narabi.sekai, narabi.tsutsumi
		-- 届いた呼び出しを全部見る
		local mita = 0
		for fuda in sekai.yobidashi do
			local name, key = string.match(fuda, "^(%w+)/%a+/(.+)$")
			assert(name and key, fuda)
			local riyu = KoshouKyokai.kagiHantei(key)
			if name == SHIKEN then
				expect(riyu).toBe("Ok")
			else
				expect(name).toBe(TSUJO)
				expect(riyu == "PlayerKagi" or riyu == "ProbeKagi").toBe(true)
			end
			mita += 1
		end
		expect(mita).toBe(5)
		expect(narabi.shiken.kazu.kotowatta).toBe(0)
		expect(sekai.atai[SHIKEN][TSUJO_KAGI]).toBe(nil)
		expect(sekai.atai[TSUJO][narabi.kagi]).toBe(nil)

		local mae = sekai.gokei
		-- 試行の名前をそのまま鍵にしても、鍵を試行の名前にしても通らない
		expect(KoshouKyokai.kagiHantei("Narabe")).toBe("HokaKagi")
		expect(pcall(tsutsumi.GetAsync, tsutsumi, "Narabe")).toBe(false)
		expect(pcall(tsutsumi.UpdateAsync, tsutsumi, "Narabe", tasu)).toBe(false)
		expect(KoshouKyokai.kagi(narabi.kagi, 1)).toBe(nil)
		expect(KoshouKyokai.kagi(TSUJO_KAGI, 1)).toBe(nil)
		-- 鍵と試行の名前は、ストアの名前の代わりにもならない（包まない）。ストアの名前は鍵にならない
		expect((KoshouKyokai.tsutsumu(narabi.kagi, sekai.hiraku(SHIKEN), KoshouKyokai.daihon()))).toBe(nil)
		expect((KoshouKyokai.tsutsumu("Narabe", sekai.hiraku(SHIKEN), KoshouKyokai.daihon()))).toBe(nil)
		expect(KoshouKyokai.kagiHantei(SHIKEN)).toBe("HokaKagi")
		expect(pcall(tsutsumi.GetAsync, tsutsumi, SHIKEN)).toBe(false)
		expect(sekai.gokei).toBe(mae)
		expect(narabi.shiken.kazu.kotowatta).toBe(3)

		-- 試行の名前か番号が違えば別の鍵で、値は別。Player・Probe を含むだけの試行の名前も、通常の鍵と交わらない
		local betsu = {
			KoshouKyokai.kagi("Narabe", 2) :: string,
			KoshouKyokai.kagi("Narabe2", 1) :: string,
			KoshouKyokai.kagi("Player1", 1) :: string,
			KoshouKyokai.kagi("Probe2", 1) :: string,
		}
		expect(betsu).toEqual({ "Shiken_Narabe_2", "Shiken_Narabe2_1", "Shiken_Player1_1", "Shiken_Probe2_1" })
		for ban, kagi in betsu do
			for _ = 1, ban do
				tsutsumi:UpdateAsync(kagi, tasu)
			end
		end
		expect(sekai.atai[SHIKEN]).toEqual({
			Shiken_Narabe_1 = 3,
			Shiken_Narabe_2 = 1,
			Shiken_Narabe2_1 = 2,
			Shiken_Player1_1 = 3,
			Shiken_Probe2_1 = 4,
		})
		expect(sekai.atai[TSUJO]).toEqual({ [TSUJO_KAGI] = 5 })
		expect(fudaNo(sekai, TSUJO)).toEqual(narabi.tsujo.fuda)
	end
)

-- 本物の PlayerStore（通常の Tokugi）を動かしながら、試験の側の包みを遅れの台本で待たせる。待つ関数は作り物の世界の時計を
-- 進めるので、試験の側が待つ間に通常の読み込みと保存が進む。okure が false のときは、包みを呼ばずに同じ秒だけ時計を進める。
-- 包みの下は別の作り物の保存先で、PlayerStore にはつないでいない（縫い目は未実装）
local function tsujoToOkure(okure: boolean)
	local Config = require("./Config")
	local world = DataStoreWorld.newWorld(oboeta(5), { studio = true })
	local PlayerStore = world.loadPlayerStore()
	local store = PlayerStore.new(SPEC)
	local sekai, daihon = newSekai(), KoshouKyokai.daihon()
	local matta: { number } = {}
	local tsutsumi, _, kazu = KoshouKyokai.tsutsumu(SHIKEN, sekai.hiraku(SHIKEN), daihon, function(byou: number)
		table.insert(matta, byou)
		world.clock.advance(byou)
	end)
	assert(tsutsumi and kazu, "包めるはず")
	local key = KoshouKyokai.kagi("Okure", 9) :: string
	local shikenKekka: { any } = {}
	local function matsu(yomi: boolean, byou: number)
		if not okure then
			world.clock.advance(byou)
		elseif yomi then
			daihon.yomiOkure = byou
			table.insert(shikenKekka, tsutsumi:GetAsync(key) or 0)
		else
			daihon.kakiOkure = byou
			table.insert(shikenKekka, tsutsumi:UpdateAsync(key, tasu))
		end
	end
	store.start()
	world.added.fire(PLAYER)
	-- 通常の読み込みは、試験の側の読みが待っている間に済む
	matsu(true, 1)
	local yomi = PlayerStore.yomiBun(PLAYER)
	store.change(PLAYER, YONHON)
	-- 通常の保存は、試験の側の書きが待っている間に済む
	matsu(false, 1)
	local ichidome = { unsaved = store.isUnsaved(PLAYER), maki = maki(world.saved), yomi = yomi }
	store.change(PLAYER, YONHON)
	-- 帰還の待ちより長い遅れの間も同じ
	matsu(true, Config.Ido.HozonMachi + 1)
	local nidome =
		{ unsaved = store.isUnsaved(PLAYER), maki = maki(world.saved), pending = store.describe(PLAYER).pending }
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
		},
		shiken = { kekka = shikenKekka, fuda = sekai.yobidashi, kazu = kazu, matta = matta },
		nagai = Config.Ido.HozonMachi + 1,
	}
end

test(
	"通常の経路（遅れ）: 試験の側が合成の時計で待つ間に本物の PlayerStore の読み込みと保存が進み、数と値は包みを呼ばないときと同じ",
	function()
		local kijun = tsujoToOkure(false)
		local okure = tsujoToOkure(true)
		-- 基準: 読み込み 1・保存 2 と確認の読み 1
		expect(kijun.tsujo.kagi).toEqual({ Player_1 = 3, Probe = 1 })
		expect(kijun.tsujo.reads).toBe(1)
		expect(kijun.tsujo.writes).toBe(2)
		expect(kijun.tsujo.ichidome).toEqual({ unsaved = false, maki = 9, yomi = "TokugiStudio:Atta/1/0/0" })
		expect(kijun.tsujo.nidome).toEqual({ unsaved = false, maki = 13, pending = 0 })
		expect(kijun.tsujo.warnings).toBe(0)
		expect(kijun.shiken.fuda).toEqual({})
		expect(okure.tsujo).toEqual(kijun.tsujo)
		for _, name in okure.tsujo.namae do
			expect(name).toBe("TokugiStudio")
		end
		-- 試験の側は 3 回待ち、古い読み（書く前の 0、書いた後の 1）と書き 1 が返っている
		expect(okure.shiken.kazu).toEqual({ kotowatta = 0, koshou = 0, okure = 3 })
		expect(okure.shiken.matta).toEqual({ 1, 1, okure.nagai })
		expect(okure.shiken.kekka).toEqual({ 0, 1, 1 })
		expect(okure.shiken.fuda).toEqual({
			[`{SHIKEN}/Get/Shiken_Okure_9`] = 2,
			[`{SHIKEN}/Update/Shiken_Okure_9`] = 1,
		})
	end
)
