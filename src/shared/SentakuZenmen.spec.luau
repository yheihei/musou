--!strict
local Config = require("./Config")
local RejectMessage = require("./RejectMessage")
local SentakuZenmen = require("./SentakuZenmen")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test("出撃前の画面は全画面の 1 つだけで、Studio と本番で分けない（#242）", function()
	-- 旗が無い
	local config = Config.SentakuZenmen :: any
	expect(config.Yukou).toBe(nil)
	expect(config.YukouStudio).toBe(nil)
	expect((SentakuZenmen :: any).hata).toBe(nil)
	-- 入口は全画面の画面を直接始め、画面と欄は Studio かどうかを見ない
	local iriguchi = testkit.readFile("src/client/init.client.luau") :: string
	expect(string.find(iriguchi, "SelectionZenmenController.start()", 1, true) ~= nil).toBe(true)
	for _, path in
		{
			"src/client/Controllers/SelectionZenmenController.luau",
			"src/client/Selection/ZenmenMado.luau",
			"src/client/Selection/ZenmenNinzu.luau",
			"src/client/Selection/ZenmenStage.luau",
			"src/client/Selection/ZenmenCharacter.luau",
			"src/client/Selection/ZenmenHikei.luau",
			"src/client/Selection/ZenmenObi.luau",
			"src/client/Selection/ZenmenKit.luau",
			"src/client/Selection/KikanSection.luau",
			"src/client/Selection/SectionKit.luau",
			"src/shared/SentakuZenmen.luau",
		}
	do
		local source = testkit.readFile(path) :: string
		expect(string.find(source, "IsStudio", 1, true)).toBe(nil)
	end
end)

test(
	"1366×768 の窓（安全な範囲 1366×710）は 3 列を等倍、1920×1080 は同じ配置を拡大する",
	function()
		local a = SentakuZenmen.haichiOf(1366, 710, false)
		expect(a.kata).toBe("Pc")
		expect(a.scale).toBe(1)
		expect(a.width).toBe(1366)
		expect(a.height).toBe(710)
		local b = SentakuZenmen.haichiOf(1920, 1022, false)
		expect(b.kata).toBe("Pc")
		expect(math.abs(b.scale - 1920 / 1366) < 1e-9).toBe(true)
	end
)

test("3 列の配置は、基準の大きさに倍率をかけて画面に収まる", function()
	for _, size in { { 1366, 710 }, { 1920, 1022 }, { 2560, 1382 }, { 1600, 842 }, { 1280, 962 }, { 1179, 761 } } do
		local h = SentakuZenmen.haichiOf(size[1], size[2], false)
		expect(h.width * h.scale <= size[1] + 1e-6).toBe(true)
		expect(h.height * h.scale <= size[2] + 1e-6).toBe(true)
	end
end)

test(
	"キーボードの小さい窓は、文字が下限を割らない間だけ 3 列で、割るならタブの配置にする",
	function()
		-- 1179×819 の窓（安全な範囲 1179×761）は 0.863 倍で文字 12.08
		local a = SentakuZenmen.haichiOf(1179, 761, false)
		expect(a.kata).toBe("Pc")
		expect(a.scale * SentakuZenmen.KIJUN_MOJI >= Config.SentakuZenmen.SaishoMoji).toBe(true)
		-- 1100×600 は 0.805 倍で文字 11.3 になるので、タブの配置を拡大する
		local b = SentakuZenmen.haichiOf(1100, 600, false)
		expect(b.kata).toBe("Tab")
		expect(b.scale * SentakuZenmen.KIJUN_MOJI >= SentakuZenmen.KIJUN_MOJI).toBe(true)
		-- 境目
		local kagen = SentakuZenmen.pcKagen(false)
		expect(SentakuZenmen.haichiOf(1366 * kagen, 710 * kagen, false).kata).toBe("Pc")
		expect(SentakuZenmen.haichiOf(1366 * kagen - 2, 710 * kagen, false).kata).toBe("Tab")
	end
)

test(
	"タッチは、押せる部品が 44 を割らない画面だけ 3 列にする。スマホ横とタブレットはタブの配置",
	function()
		expect(SentakuZenmen.pcKagen(true)).toBe(1)
		expect(SentakuZenmen.haichiOf(1366, 710, true).kata).toBe("Pc")
		local sumaho = SentakuZenmen.haichiOf(740, 360, true)
		expect(sumaho.kata).toBe("Tab")
		expect(sumaho.scale).toBe(1)
		expect(sumaho.width).toBe(740)
		expect(sumaho.height).toBe(360)
		-- タブレット（1024×768 の安全な範囲 1024×710）は 3 列だと 0.75 倍になるので、タブの配置を拡大する
		local tablet = SentakuZenmen.haichiOf(1024, 710, true)
		expect(tablet.kata).toBe("Tab")
		expect(tablet.scale * SentakuZenmen.KIJUN_OSU >= Config.SentakuZenmen.SaishoOsu).toBe(true)
		-- 同じ大きさでもキーボードなら 3 列のまま縮めない（文字が下限を割る）のでタブ
		expect(SentakuZenmen.haichiOf(1024, 710, false).kata).toBe("Tab")
	end
)

test(
	"タブの配置は、基準の大きさに倍率をかけて画面に収まる。大きさが 0 でも倍率は正",
	function()
		for _, size in { { 740, 360 }, { 667, 317 }, { 844, 332 }, { 1024, 710 }, { 568, 262 } } do
			local h = SentakuZenmen.haichiOf(size[1], size[2], true)
			expect(h.kata).toBe("Tab")
			expect(h.width * h.scale <= size[1] + 1e-6).toBe(true)
			expect(h.height * h.scale <= size[2] + 1e-6).toBe(true)
		end
		expect(SentakuZenmen.haichiOf(0, 0, true).scale > 0).toBe(true)
	end
)

test(
	"ステージの札は、3 列の配置では 1〜2 本を大きく、3〜6 本を 2 列の格子に収め、7 本以上は縦に送る",
	function()
		local function of(kazu: number): string
			local n = SentakuZenmen.narabiOf(kazu, "Pc")
			return `{n.katachi} {n.cols}x{n.rows}`
		end
		expect(of(0)).toBe("Ichi 1x1")
		expect(of(1)).toBe("Ichi 1x1")
		expect(of(2)).toBe("Narabu 1x2")
		expect(of(3)).toBe("Narabu 2x2")
		expect(of(4)).toBe("Narabu 2x2")
		expect(of(5)).toBe("Narabu 2x3")
		expect(of(6)).toBe("Narabu 2x3")
		expect(of(7)).toBe("OkuriTate 2x4")
		expect(of(12)).toBe("OkuriTate 2x6")
	end
)

test("ステージの札は、タブの配置では 2 本まで並べ、3 本以上は横に送る", function()
	local function of(kazu: number): string
		local n = SentakuZenmen.narabiOf(kazu, "Tab")
		return `{n.katachi} {n.cols}x{n.rows}`
	end
	expect(of(1)).toBe("Ichi 1x1")
	expect(of(2)).toBe("Narabu 2x1")
	expect(of(3)).toBe("OkuriYoko 3x1")
	expect(of(8)).toBe("OkuriYoko 8x1")
end)

-- a と b が重なるか
local function kasanaru(a: SentakuZenmen.Rect, b: SentakuZenmen.Rect): boolean
	return a.x < b.x + b.width - 1e-6
		and b.x < a.x + a.width - 1e-6
		and a.y < b.y + b.height - 1e-6
		and b.y < a.y + a.height - 1e-6
end

-- uchi が width × height の中に収まるか
local function osamaru(uchi: SentakuZenmen.Rect, width: number, height: number): boolean
	return uchi.x >= -1e-6
		and uchi.y >= -1e-6
		and uchi.x + uchi.width <= width + 1e-6
		and uchi.y + uchi.height <= height + 1e-6
end

test(
	"3 列の置き場所は基準の大きさに収まり、欄・×・特技の入口・下の帯が重ならない",
	function()
		local w = SentakuZenmen.wakuOf("Pc")
		local base = SentakuZenmen.PC
		expect(w.pageScale).toBe(1)
		expect(#w.tabs).toBe(0)
		local all = { w.ninzu, w.stage, w.character, w.hikei, w.obi }
		for i, a in all do
			expect(osamaru(a, base.width, base.height)).toBe(true)
			for j, b in all do
				if i ~= j then
					expect(kasanaru(a, b)).toBe(false)
				end
			end
		end
		-- × と特技の入口はキャラクターの見出しの行（見出しの字は左、右は空き）にあり、ほかの欄と下の帯には掛からない
		for _, button in { w.tojiru, w.tokugi } do
			expect(osamaru(button, base.width, base.height)).toBe(true)
			expect(button.height >= SentakuZenmen.KIJUN_OSU and button.width >= SentakuZenmen.KIJUN_OSU).toBe(true)
			expect(button.y + button.height <= w.character.y + SentakuZenmen.MIDASHI.Pc).toBe(true)
			for _, other in { w.ninzu, w.stage, w.hikei, w.obi } do
				expect(kasanaru(button, other)).toBe(false)
			end
		end
		expect(kasanaru(w.tojiru, w.tokugi)).toBe(false)
		-- 見出し「キャラクター」（24 の字 6 つ）に入口が掛からない
		expect(w.tokugi.x >= w.character.x + 24 * 6 + 16).toBe(true)
		-- 列は見本どおり 280・400・606、下の帯 88
		expect(w.ninzu.width).toBe(280)
		expect(w.stage.width).toBe(400)
		expect(w.character.width).toBe(606)
		expect(w.ninzu.height).toBe(606)
		expect(w.hikei.y + w.hikei.height).toBe(w.ninzu.y + w.ninzu.height)
		expect(w.obi.height).toBe(88)
	end
)

test(
	"3 列で「公開ロビーへ戻る」を出している間は、人数の欄をその分だけ低くして、同じ列の下に置く",
	function()
		local w = SentakuZenmen.wakuOf("Pc", 120)
		expect(w.ninzu.height).toBe(606 - 120 - 8)
		expect(w.kikan.x).toBe(w.ninzu.x)
		expect(w.kikan.width).toBe(w.ninzu.width)
		-- 中身（高さ 120）は置き場の下に寄せるので、人数の欄と重ならない
		local nakami: SentakuZenmen.Rect =
			{ x = w.kikan.x, y = w.kikan.y + w.kikan.height - 120, width = w.kikan.width, height = 120 }
		expect(kasanaru(nakami, w.ninzu)).toBe(false)
		expect(kasanaru(nakami, w.obi)).toBe(false)
		-- とても高くても負にしない
		expect(SentakuZenmen.wakuOf("Pc", 900).ninzu.height).toBe(0)
	end
)

test(
	"タブの置き場所は基準の大きさに収まり、タブ・×・特技の入口・欄・下の帯が重ならない",
	function()
		local w = SentakuZenmen.wakuOf("Tab")
		local base = SentakuZenmen.TAB
		expect(#w.tabs).toBe(3)
		expect(w.pageScale).toBe(1)
		local ue: { SentakuZenmen.Rect } = { w.tojiru, w.tokugi }
		for _, tab in w.tabs do
			table.insert(ue, tab)
		end
		for i, a in ue do
			expect(osamaru(a, base.width, base.height)).toBe(true)
			expect(a.height >= SentakuZenmen.KIJUN_OSU and a.width >= SentakuZenmen.KIJUN_OSU).toBe(true)
			expect(a.y + a.height <= w.pages.y).toBe(true)
			for j, b in ue do
				if i ~= j then
					expect(kasanaru(a, b)).toBe(false)
				end
			end
		end
		expect(osamaru(w.pages, base.width, base.height)).toBe(true)
		expect(w.pages.y + w.pages.height <= w.obi.y).toBe(true)
		-- 欄は枠の中。人数とステージは同じタブに並ぶので重ならない
		for _, page in { w.ninzu, w.stage, w.character, w.hikei } do
			expect(osamaru(page, w.pages.width, w.pages.height)).toBe(true)
		end
		expect(kasanaru(w.ninzu, w.stage)).toBe(false)
		expect(w.pages.height).toBe(232)
		expect(w.obi.height).toBe(60)
	end
)

test(
	"タブで「公開ロビーへ戻る」を出している間は、欄を縮めずに、1 つ目のタブの人数の欄を低くして同じ列の下に置く",
	function()
		-- もう一度挑むで戻ったロビーでも出るので、文字と押せる部品を下限より小さくしない
		local w = SentakuZenmen.wakuOf("Tab", 70)
		local moto = SentakuZenmen.wakuOf("Tab")
		expect(w.pageScale).toBe(1)
		expect(w.kikanJosetsu).toBe(false)
		expect(w.pages.x).toBe(moto.pages.x)
		expect(w.pages.y).toBe(moto.pages.y)
		expect(w.ninzu.height).toBe(232 - 70 - 8)
		expect(w.stage.height).toBe(232)
		-- 置き場は人数の欄と同じ列。中身（高さ 70）を下に寄せると、人数の欄・下の帯と重ならない
		expect(w.kikan.x).toBe(w.pages.x + w.ninzu.x)
		expect(w.kikan.width).toBe(w.ninzu.width)
		local nakami: SentakuZenmen.Rect =
			{ x = w.kikan.x, y = w.kikan.y + w.kikan.height - 70, width = w.kikan.width, height = 70 }
		local ninzu: SentakuZenmen.Rect =
			{ x = w.pages.x + w.ninzu.x, y = w.pages.y + w.ninzu.y, width = w.ninzu.width, height = w.ninzu.height }
		expect(kasanaru(nakami, ninzu)).toBe(false)
		expect(kasanaru(nakami, w.obi)).toBe(false)
		-- 中止の後でなければ kotei を false で渡しても同じ
		expect(SentakuZenmen.wakuOf("Tab", 70, false).pageScale).toBe(1)
		expect(SentakuZenmen.wakuOf("Tab", 900).ninzu.height).toBe(0)
	end
)

test(
	"タブで出撃を中止した後だけは、「公開ロビーへ戻る」を左に常設し、欄の枠を右へ縮めて重ねない",
	function()
		local w = SentakuZenmen.wakuOf("Tab", 80, true)
		local base = SentakuZenmen.TAB
		expect(w.kikanJosetsu).toBe(true)
		expect(w.pageScale < 1).toBe(true)
		local mieru: SentakuZenmen.Rect = {
			x = w.pages.x,
			y = w.pages.y,
			width = w.pages.width * w.pageScale,
			height = w.pages.height * w.pageScale,
		}
		expect(osamaru(mieru, base.width, base.height)).toBe(true)
		expect(kasanaru(mieru, w.kikan)).toBe(false)
		expect(kasanaru(mieru, w.obi)).toBe(false)
		expect(kasanaru(w.kikan, w.obi)).toBe(false)
		expect(mieru.y >= 60).toBe(true)
		for _, tab in w.tabs do
			expect(kasanaru(w.kikan, tab)).toBe(false)
		end
		-- 出していなければ、中止の後でも常設しない。3 列は中止の後でも列の下
		expect(SentakuZenmen.wakuOf("Tab", 0, true).kikanJosetsu).toBe(false)
		expect(SentakuZenmen.wakuOf("Tab", 0, true).pageScale).toBe(1)
		expect(SentakuZenmen.wakuOf("Pc", 80, true).kikanJosetsu).toBe(false)
		expect(SentakuZenmen.wakuOf("Pc", 80, true).pageScale).toBe(1)
	end
)

test(
	"ステージの欄の中は、1 行と開発確認用の行を出しても重ならず、札の範囲が残る",
	function()
		for _, kata in { "Pc", "Tab" } :: { SentakuZenmen.Kata } do
			local stage = SentakuZenmen.wakuOf(kata).stage
			for _, note in { false, true } do
				for _, shiken in { false, true } do
					local u = SentakuZenmen.stageUchiOf(kata, stage.width, stage.height, note, shiken)
					local list = { u.stories, u.fuda }
					if note then
						table.insert(list, u.note)
						expect(u.note.height >= SentakuZenmen.KIJUN_MOJI).toBe(true)
					else
						expect(u.note.height).toBe(0)
					end
					if shiken then
						table.insert(list, u.shiken)
						expect(u.shiken.height >= SentakuZenmen.KIJUN_OSU).toBe(true)
					else
						expect(u.shiken.height).toBe(0)
					end
					for i, a in list do
						expect(osamaru(a, stage.width, stage.height)).toBe(true)
						expect(a.y >= SentakuZenmen.MIDASHI[kata]).toBe(true)
						for j, b in list do
							if i ~= j then
								expect(kasanaru(a, b)).toBe(false)
							end
						end
					end
					expect(u.stories.height >= SentakuZenmen.KIJUN_OSU).toBe(true)
					expect(u.fuda.height >= SentakuZenmen.KIJUN_OSU + 8).toBe(true)
				end
			end
		end
	end
)

test(
	"ステージの札は 1〜10 本のどれでも、重ならず、押せる大きさで、送らない並べ方は範囲に収まる",
	function()
		for _, kata in { "Pc", "Tab" } :: { SentakuZenmen.Kata } do
			local stage = SentakuZenmen.wakuOf(kata).stage
			for _, joken in { { false, false }, { true, true } } do
				local u = SentakuZenmen.stageUchiOf(kata, stage.width, stage.height, joken[1], joken[2])
				for kazu = 1, 10 do
					local f = SentakuZenmen.fudaOf(kazu, kata, u.fuda.width, u.fuda.height)
					expect(#f.rects).toBe(kazu)
					local okuri = f.narabi.katachi == "OkuriTate" or f.narabi.katachi == "OkuriYoko"
					local cw = if f.canvasWidth > 0 then f.canvasWidth else u.fuda.width
					local ch = if f.canvasHeight > 0 then f.canvasHeight else u.fuda.height
					expect(okuri).toBe(f.canvasWidth > 0 or f.canvasHeight > 0)
					for i, a in f.rects do
						expect(osamaru(a, cw, ch)).toBe(true)
						expect(a.width >= SentakuZenmen.KIJUN_OSU).toBe(true)
						expect(a.height >= SentakuZenmen.KIJUN_OSU).toBe(true)
						for j, b in f.rects do
							if i ~= j then
								expect(kasanaru(a, b)).toBe(false)
							end
						end
					end
					if f.narabi.katachi == "OkuriTate" then
						expect(f.canvasHeight > u.fuda.height).toBe(true)
					elseif f.narabi.katachi == "OkuriYoko" then
						expect(f.canvasWidth > u.fuda.width).toBe(true)
					end
				end
			end
		end
		-- 1 本は範囲いっぱい
		local one = SentakuZenmen.fudaOf(1, "Pc", 400, 498)
		expect(one.rects[1].width).toBe(400)
		expect(one.rects[1].height).toBe(498)
		expect(#SentakuZenmen.fudaOf(0, "Pc", 400, 498).rects).toBe(0)
	end
)

test(
	"下の帯は、キャンセル・非公式の表記・待ちの文・出撃が重ならず、帯に収まる",
	function()
		local pc = SentakuZenmen.obiOf("Pc")
		local pcObi = SentakuZenmen.wakuOf("Pc").obi
		local cancel = pc.cancel :: SentakuZenmen.Rect
		local list = { cancel, pc.notice, pc.machi, pc.go }
		for i, a in list do
			expect(osamaru(a, pcObi.width, pcObi.height)).toBe(true)
			for j, b in list do
				if i ~= j then
					expect(kasanaru(a, b)).toBe(false)
				end
			end
		end
		expect(cancel.height >= SentakuZenmen.KIJUN_OSU).toBe(true)
		expect(pc.go.height >= SentakuZenmen.KIJUN_OSU).toBe(true)
		-- 待ちの文のいちばん長い文（20 の字で 20 字）が入る
		expect(pc.machi.width >= 20 * 20).toBe(true)

		local tab = SentakuZenmen.obiOf("Tab")
		local tabObi = SentakuZenmen.wakuOf("Tab").obi
		expect(tab.cancel).toBe(nil)
		-- 待ちの文を出している間は、選んだ内容を上へ上げて 2 段にする
		local nidan: SentakuZenmen.Rect =
			{ x = tab.sum.x, y = tab.sumNidan, width = tab.sum.width, height = tab.sum.height }
		expect(kasanaru(nidan, tab.machi)).toBe(false)
		for _, a in { tab.sum, nidan, tab.machi, tab.notice, tab.go } do
			expect(osamaru(a, tabObi.width, tabObi.height)).toBe(true)
		end
		for _, a in { tab.sum, nidan, tab.machi } do
			expect(kasanaru(a, tab.notice)).toBe(false)
			expect(kasanaru(a, tab.go)).toBe(false)
		end
		expect(kasanaru(tab.notice, tab.go)).toBe(false)
		expect(tab.go.height >= SentakuZenmen.KIJUN_OSU).toBe(true)
		-- 待ちの文（14 の字で 20 字）と、非公式の表記の見出し（14 の字で 9 字）が入る
		expect(tab.machi.width >= 14 * 20).toBe(true)
		expect(tab.notice.width >= 14 * 9).toBe(true)
	end
)

test(
	"断りの知らせは、下の帯の待ちの文の場所に収まり、押せる部品と非公式の表記に掛からない",
	function()
		for _, kata in { "Pc" :: SentakuZenmen.Kata, "Tab" :: SentakuZenmen.Kata } do
			local s = SentakuZenmen.shiraseOf(kata)
			local o = SentakuZenmen.obiOf(kata)
			-- 帰還の入口を出している配置・左に常設している配置でも同じ
			for _, w in
				{ SentakuZenmen.wakuOf(kata), SentakuZenmen.wakuOf(kata, 80), SentakuZenmen.wakuOf(kata, 80, true) }
			do
				local function gamen(r: SentakuZenmen.Rect): SentakuZenmen.Rect
					return { x = w.obi.x + r.x, y = w.obi.y + r.y, width = r.width, height = r.height }
				end
				-- 帯の中
				expect(s.x >= w.obi.x and s.x + s.width <= w.obi.x + w.obi.width).toBe(true)
				expect(s.y >= w.obi.y and s.y + s.height <= w.obi.y + w.obi.height).toBe(true)
				local osu = { gamen(o.go), gamen(o.notice), w.tojiru, w.tokugi }
				if o.cancel then
					table.insert(osu, gamen(o.cancel))
				end
				for _, t in w.tabs do
					table.insert(osu, t)
				end
				-- 欄（人数・ステージ・キャラクター・秘計）と帰還の入口の枠
				local p = w.pages
				for _, r in { w.ninzu, w.stage, w.character, w.hikei } do
					table.insert(osu, {
						x = p.x + r.x * w.pageScale,
						y = p.y + r.y * w.pageScale,
						width = r.width * w.pageScale,
						height = r.height * w.pageScale,
					})
				end
				table.insert(osu, w.kikan)
				for _, b in osu do
					expect(kasanaru(s, b)).toBe(false)
				end
				-- 待ちの文を覆う（出している間は知らせだけが読める）
				local m = gamen(o.machi)
				expect(s.x <= m.x and s.x + s.width >= m.x + m.width).toBe(true)
			end
			-- いちばん長い断りの文が 2 行で入る（3 列は 18 の字、タブは 14 の字。左右の余白 12 ずつ）
			local ji = if kata == "Pc" then 18 else 14
			local nagai = 0
			for _, bun in RejectMessage.messages do
				nagai = math.max(nagai, utf8.len(bun) :: number)
			end
			expect(math.floor((s.width - 24) / ji) * 2 >= nagai).toBe(true)
			expect(s.height >= ji * 2 + 8).toBe(true)
		end
	end
)

test(
	"下の帯の待ちの文は、自分では変えられない待ちだけ。次に選ぶものの案内は出さない",
	function()
		local function of(tome: string?, leader: boolean, fusoku: number, hoka: boolean): string?
			return SentakuZenmen.machiOf({ tome = tome, leader = leader, fusoku = fusoku, hokaMisentaku = hoka })
		end
		-- 何も待っていないリーダー（未選択でも）には出さない
		expect(of(nil, true, 0, false)).toBe(nil)
		expect(of(nil, false, 0, false)).toBe("リーダーの出撃を待つ")
		expect(of(nil, false, 2, true)).toBe("リーダーの出撃を待つ")
		expect(of(nil, true, 1, false)).toBe("あと1人を待っています")
		expect(of(nil, true, 2, true)).toBe("あと2人を待っています")
		expect(of(nil, true, 0, true)).toBe("キャラクターを選んでいないメンバーがいます")
		-- 着いたサーバーが出撃を断っている間。中止の後は理由を常設しているので出さない
		expect(of("TochakuMachi", true, 0, false)).toBe("メンバーの到着を待っています")
		expect(of("TochakuChushi", true, 1, true)).toBe(nil)
	end
)

test(
	"送って見せる札は、絵を 16:9 のまま範囲に収め、前へ・次へを押せる大きさで絵の端に置く",
	function()
		local function naka(soto: SentakuZenmen.Rect, uchi: SentakuZenmen.Rect): boolean
			return uchi.x >= soto.x
				and uchi.y >= soto.y
				and uchi.x + uchi.width <= soto.x + soto.width + 1e-6
				and uchi.y + uchi.height <= soto.y + soto.height + 1e-6
		end
		-- 3 列の配置（1 行を出していない間と、出している間）、タブの配置（同じ）
		for _, joken in { { "Pc", false }, { "Pc", true }, { "Tab", false }, { "Tab", true } } :: { { any } } do
			local kata: SentakuZenmen.Kata = joken[1]
			local stage = SentakuZenmen.wakuOf(kata).stage
			local u = SentakuZenmen.stageUchiOf(kata, stage.width, stage.height, joken[2], false)
			local m = SentakuZenmen.meguriOf(kata, u.fuda.width, u.fuda.height)
			local han = { x = 0, y = 0, width = u.fuda.width, height = u.fuda.height }
			expect(math.abs(m.gazo.width / m.gazo.height - 16 / 9) < 1e-6).toBe(true)
			expect(naka(han, m.fuda)).toBe(true)
			expect(naka(han, m.ten)).toBe(true)
			expect(naka(m.fuda, m.gazo)).toBe(true)
			expect(naka(m.fuda, m.cap)).toBe(true)
			for _, osu in { m.mae, m.tsugi } do
				expect(osu.width >= SentakuZenmen.KIJUN_OSU).toBe(true)
				expect(osu.height >= SentakuZenmen.KIJUN_OSU).toBe(true)
				expect(naka(m.gazo, osu)).toBe(true)
			end
			expect(m.mae.x + m.mae.width < m.tsugi.x).toBe(true)
			expect(m.yoko).toBe(kata == "Tab")
		end
		-- 3 列の配置は幅いっぱいの絵の下に名前の帯、タブの配置は絵の右に名前の帯
		local pc = SentakuZenmen.meguriOf("Pc", 400, 498)
		expect(pc.gazo.width).toBe(394)
		expect(pc.cap.y).toBe(pc.gazo.y + pc.gazo.height)
		expect(pc.ten.y > pc.fuda.height).toBe(true)
		local tab = SentakuZenmen.meguriOf("Tab", 456, 154)
		expect(tab.gazo.height).toBe(148)
		expect(tab.cap.x >= tab.gazo.x + tab.gazo.width).toBe(true)
		expect(tab.cap.width >= 160).toBe(true)
	end
)

test(
	"送る先は並びの隣で、端では止まる。並びに無いステージからは端から入る",
	function()
		local ids = { "Iga1", "Iga2Shin", "Test" }
		expect(SentakuZenmen.meguriSakiOf(ids, "Iga1", 1)).toBe("Iga2Shin")
		expect(SentakuZenmen.meguriSakiOf(ids, "Iga2Shin", -1)).toBe("Iga1")
		expect(SentakuZenmen.meguriSakiOf(ids, "Iga2Shin", 1)).toBe("Test")
		expect(SentakuZenmen.meguriSakiOf(ids, "Iga1", -1)).toBe(nil)
		expect(SentakuZenmen.meguriSakiOf(ids, "Test", 1)).toBe(nil)
		expect(SentakuZenmen.meguriSakiOf(ids, "Iga1Haiboku", 1)).toBe("Iga1")
		expect(SentakuZenmen.meguriSakiOf(ids, nil, -1)).toBe("Test")
		-- 1 枚だけ（本番の伊賀）と、ステージの無いストーリー
		expect(SentakuZenmen.meguriSakiOf({ "Iga1" }, "Iga1", 1)).toBe(nil)
		expect(SentakuZenmen.meguriSakiOf({ "Iga1" }, "Iga1", -1)).toBe(nil)
		expect(SentakuZenmen.meguriSakiOf({}, nil, 1)).toBe(nil)
	end
)

test(
	"札が 1 枚のストーリーで試験用ステージを選んだら、札の名前を選んだステージに替える",
	function()
		local iga1 = { id = "Iga1", clan = "Iga" }
		local iga2 = { id = "Iga2Shin", clan = "Iga", shiken = true }
		-- ストーリーのステージを選んでいる間と、何も選んでいない間は札のステージのまま
		expect(SentakuZenmen.fudaHyojiOf("Iga1", "Iga", 1, iga1)).toBe("Iga1")
		expect(SentakuZenmen.fudaHyojiOf("Iga1", "Iga", 1, nil)).toBe("Iga1")
		-- 同じストーリーの試験用ステージ
		expect(SentakuZenmen.fudaHyojiOf("Iga1", "Iga", 1, iga2)).toBe("Iga2Shin")
		-- 札が 2 枚以上なら替えない（どの札の名前を替えるか決まらない）
		expect(SentakuZenmen.fudaHyojiOf("Iga1", "Iga", 2, iga2)).toBe("Iga1")
		-- ほかのストーリーの札は替えない
		expect(SentakuZenmen.fudaHyojiOf("Koga1", "Koga", 1, iga2)).toBe("Koga1")
	end
)
