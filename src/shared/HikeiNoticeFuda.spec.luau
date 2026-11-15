--!strict
local Config = require("./Config")
local Hikei = require("./Hikei")
local HikeiNotice = require("./HikeiNotice")
local HikeiNoticeFuda = require("./HikeiNoticeFuda")
local HikeiNoticeOrikaeshi = require("./HikeiNoticeOrikaeshi")
local TouchLayout = require("./TouchLayout")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

type Rect = TouchLayout.Rect

-- 持ち込んでいない番号の失敗（見出し「秘計」。見積もりでは元の幅の 1 行に入らず 2 行になる）
local function shippai(haba: number, takasa: number, riyu: Hikei.UseFailure?): HikeiNoticeFuda.Input
	local reason: Hikei.UseFailure = riyu or "NoSlot"
	return {
		gamenHaba = haba,
		gamenTakasa = takasa,
		title = "秘計",
		detail = HikeiNotice.failureMessages[reason],
		detailKugiri = HikeiNotice.failureKugiri[reason],
		titleTakasa = HikeiNoticeFuda.MITSUMORI_TITLE,
		detailTakasa = HikeiNoticeFuda.MITSUMORI_DETAIL,
	}
end

local function chikai(a: number, b: number): boolean
	return math.abs(a - b) < 0.06
end

local function haniChikai(r: Rect?, x: number, y: number, width: number, height: number): boolean
	return r ~= nil and chikai(r.x, x) and chikai(r.y, y) and chikai(r.width, width) and chikai(r.height, height)
end

test("既定は試さない。窓口の値と Attribute の読み方", function()
	expect(Config.TouchControls.HikeiNoticeFudaKoho).toBe("Off")
	expect(HikeiNoticeFuda.kohoOf(nil, Config.TouchControls.HikeiNoticeFudaKoho)).toBe(nil)
	expect(HikeiNoticeFuda.kohoOf("Irekae", "Off")).toBe("Irekae")
	expect(HikeiNoticeFuda.kohoOf("Off", "FudaYoke")).toBe(nil)
	expect(HikeiNoticeFuda.kohoOf(nil, "FudaYoke")).toBe("FudaYoke")
	expect(HikeiNoticeFuda.kohoOf("E", "Off")).toBe(nil)
	expect(HikeiNoticeFuda.parse("yoke")).toBe("FudaYoke")
	expect(HikeiNoticeFuda.parse("FudaYoko")).toBe("FudaYoko")
	expect(HikeiNoticeFuda.parse("IREKAE")).toBe("Irekae")
	expect(HikeiNoticeFuda.parse("off")).toBe("Off")
	expect(HikeiNoticeFuda.parse("f")).toBe(nil)
	expect(HikeiNoticeFuda.parse(1)).toBe(nil)
end)

test(
	"TouchLayout.compute の koteiHikaku: 省いても空でも今までと同じ配置。避ける範囲を足すと、変わるのは固定札（と、固定札で形が決まる詳細の 2 段）だけ",
	function()
		local kazu, ugoita = 0, 0
		for width = 400, 1400, 50 do
			for height = 300, 900, 25 do
				for _, mode in { "pc", "sumaho", "tablet" } do
					local sumaho = if mode == "sumaho" then true else nil
					local tablet = if mode == "tablet" then true else nil
					local moto = TouchLayout.compute(width, height, nil, sumaho, tablet)
					local kara = TouchLayout.compute(width, height, nil, sumaho, tablet, {})
					expect(TouchLayout.sameHaichi(moto, kara)).toBe(true)
					expect(kara.koteiFudaBasho).toBe(moto.koteiFudaBasho)
					local n = moto.hikeiNotice
					local ato = TouchLayout.compute(width, height, nil, sumaho, tablet, {
						sakeru = { { x = n.x, y = n.y, width = n.width, height = n.height * 1.5 } },
					})
					kazu += 1
					if not TouchLayout.sameHaichi(moto, ato) then
						ugoita += 1
					end
					-- 操作ボタン・秘計の枚・台詞・知らせの並びは変わらない
					for _, name in { "attack", "chargeKogeki", "guard", "ougi", "jump", "serifu", "hikeiNotice" } do
						local a, b = (moto :: any)[name] :: Rect, (ato :: any)[name] :: Rect
						expect(a.x == b.x and a.y == b.y and a.width == b.width and a.height == b.height).toBe(true)
					end
					expect(ato.scale).toBe(moto.scale)
					expect(#ato.hikei).toBe(#moto.hikei)
					-- 置き直した固定札は、足した範囲と Gap あく
					local fuda = ato.koteiFuda
					if fuda then
						local gap = Config.TouchControls.Gap
						local sakeru = { x = n.x, y = n.y, width = n.width, height = n.height * 1.5 }
						expect(TouchLayout.overlaps(fuda, sakeru, gap - 1e-6)).toBe(false)
					end
				end
			end
		end
		expect(kazu).toBe(1575)
		expect(ugoita > 0).toBe(true)
	end
)

test(
	"480x410・会話なし・通常の形の固定札（スマホの小さい画面でない配置）: 元の決まりでは保持（KoteiFuda）。前後の占める範囲と不足が出る",
	function()
		local subete = HikeiNoticeFuda.subeteOf(shippai(480, 410))
		expect(#subete).toBe(3)
		for i, k in subete do
			expect(k.namae).toBe(HikeiNoticeFuda.KOHO[i])
			expect(k.fuyo).toBe(false)
			expect(k.maeBasho).toBe("Hoji")
			expect(k.maeRiyu).toBe("KoteiFuda/KaiwaNashi")
			-- 前: 知らせは出ていない。固定札は 197.1,94.3 に 171.4x42.9。要る範囲は並びの元の場所に 173.1x60（2 行）
			expect(k.mae.shirase).toBe(nil)
			expect(haniChikai(k.mae.fuda, 197.1, 94.3, 171.4, 42.9)).toBe(true)
			expect(haniChikai(k.iru, 205.7, 36, 173.1, 60)).toBe(true)
			-- 戦闘の視界の障害物が取れていないので、どれも成立にしない
			expect(k.hairu).toBe(false)
			expect(k.fudaCompact).toBe(false)
		end
		-- 要る範囲の下端 96 は、固定札の上端 94.3 を 1.7px 越える
		local iru = subete[1].iru
		expect(chikai(iru.y + iru.height - 94.29, 1.71)).toBe(true)
	end
)

test(
	"FudaYoke（固定札が知らせを避ける）: 480x410 では通常の形のまま置き直せない。上へ寄せた台詞との間に、高さが 5.5px 足りない",
	function()
		local input = shippai(480, 410)
		input.shikai = {}
		local k = HikeiNoticeFuda.hikakuOf(input, "FudaYoke")
		expect(k.hairu).toBe(false)
		expect(k.guiHairu).toBe(false)
		-- 同じ決まりで置き直すと省スペース版（10.3,88.7 113.1x32.6）に変わるので、成立にしない（内容と形を保つ）
		expect(table.concat(k.kakaru, ",")).toBe("Katachi")
		expect(haniChikai(k.ato.fuda, 10.3, 88.7, 113.1, 32.6)).toBe(true)
		expect(k.ato.shirase).toBe(nil)
		expect(k.atoBasho).toBe("Hoji")
		-- 知らせの下端から Gap 下に通常の形（171.4x42.9）を置くと、空きの高さは 37.3
		expect(k.fusokuNani).toBe("Fuda")
		expect(chikai(k.iruHaba, 171.4) and chikai(k.iruTakasa, 42.9)).toBe(true)
		expect(chikai(k.akiTakasa, 37.3)).toBe(true)
		expect(chikai(k.fusokuTakasa, 5.5)).toBe(true)
		expect(k.fusokuHaba).toBe(0)
		expect(k.ooiHairu).toBe(false)
	end
)

test(
	"Irekae（固定札を知らせの段へ上げ、知らせをその下へ）: 480x410 は GUI では成立する。戦闘の視界が取れていない・重なるなら成立にしない",
	function()
		local input = shippai(480, 410)
		local fumei = HikeiNoticeFuda.hikakuOf(input, "Irekae")
		expect(fumei.hairu).toBe(false)
		expect(fumei.guiHairu).toBe(true)
		expect(fumei.shikai).toBe("Fumei")
		input.shikai = {}
		local k = HikeiNoticeFuda.hikakuOf(input, "Irekae")
		expect(k.hairu).toBe(true)
		expect(k.guiHairu).toBe(true)
		expect(k.shikai).toBe("Nashi")
		expect(k.atoBasho).toBe("F")
		expect(#k.kakaru).toBe(0)
		-- 後: 固定札は戦況の帯の下（205.7,37.7）へ同じ大きさのまま上がり、知らせはその下の 200,92 に 173.1x60
		expect(haniChikai(k.ato.fuda, 205.7, 37.7, 171.4, 42.9)).toBe(true)
		expect(haniChikai(k.ato.shirase, 200, 92, 173.1, 60)).toBe(true)
		expect(k.fudaBashoMae).toBe("FreeSpace")
		expect(k.fudaBashoAto).toBe("FreeSpace")
		-- 知らせは、操作ボタン・ほかの HUD・移動スティックを出す範囲・置き直した固定札の全部と 8px 以上あき、画面の中
		local layout = TouchLayout.compute(480, 410)
		local fuda, shirase = k.ato.fuda :: Rect, k.ato.shirase :: Rect
		for _, b in HikeiNoticeFuda.hokaOf(HikeiNoticeOrikaeshi.eSakeruOf(layout, nil, nil), fuda) do
			expect(TouchLayout.overlaps(shirase, b.rect, 8 - 1e-6)).toBe(false)
		end
		expect(shirase.y + shirase.height <= 410 - 8).toBe(true)
		-- 置き直した固定札は、操作ボタン・ほかの HUD・移動スティックを出す範囲に掛からない
		for _, b in HikeiNoticeFuda.hokaOf(HikeiNoticeOrikaeshi.eSakeruOf(layout, nil, nil), nil) do
			expect(TouchLayout.overlaps(fuda, b.rect, 0)).toBe(false)
		end
		-- 知らせの下端（152）は、候補 F（146 から 60。下端 206）より 54px 上
		expect(shirase.y + shirase.height).toBe(152)
		-- 1 行多くても成立する
		expect(k.ooiHairu).toBe(true)
		-- 知らせの範囲に敵が映っていれば成立にしない（GUI の結果は残る）
		input.shikai = { { name = "Teki", rect = { x = 230, y = 120, width = 30, height = 40 } } }
		local teki = HikeiNoticeFuda.hikakuOf(input, "Irekae")
		expect(teki.hairu).toBe(false)
		expect(teki.guiHairu).toBe(true)
		expect(teki.shikai).toBe("Teki")
		-- 上げた固定札の範囲（新しく占める範囲）に自分のキャラクターが映っていても成立にしない
		input.shikai = { { name = "Jibun", rect = { x = 300, y = 40, width = 20, height = 30 } } }
		local jibun = HikeiNoticeFuda.hikakuOf(input, "Irekae")
		expect(jibun.hairu).toBe(false)
		expect(jibun.guiHairu).toBe(true)
		expect(jibun.shikai).toBe("Jibun")
		expect(table.concat(jibun.kakaru, ",")).toBe("Shikai:Jibun")
		-- 画面の下の障害物は重ならない
		input.shikai = { { name = "Jibun", rect = { x = 215, y = 165, width = 50, height = 110 } } }
		expect(HikeiNoticeFuda.hikakuOf(input, "Irekae").hairu).toBe(true)
	end
)

test(
	"並びにほかの枠（撃破の札の枠など）が出ていて知らせが 1 段下がると、元の決まりは保持にせず固定札へ重ねて出す。置けている扱いにしない（MotoKasanari）",
	function()
		local input = shippai(480, 410)
		input.shikai = {}
		input.ue = { 56 }
		for _, koho in HikeiNoticeFuda.KOHO do
			local k = HikeiNoticeFuda.hikakuOf(input, koho)
			-- 知らせ（205.7,89.1 から 173.1x60）は、固定札（197.1,94.3 から 171.4x42.9）に重なって出る
			expect(k.maeBasho).toBe("Shiboru")
			expect(haniChikai(k.mae.shirase, 205.7, 89.1, 173.1, 60)).toBe(true)
			expect(TouchLayout.overlaps(k.mae.shirase :: Rect, k.mae.fuda :: Rect, 0)).toBe(true)
			expect(k.fuyo).toBe(false)
			expect(k.hairu).toBe(false)
			expect(table.concat(k.kakaru, ",")).toBe("MotoKasanari")
			expect(table.concat(k.kasanariShirase, ",")).toBe("KoteiFuda")
			expect(k.fusokuNani).toBe("Shirase")
			-- 重なっている高さ（固定札の 94.3〜137.1 がぜんぶ知らせの中）と幅（205.7〜368.6）
			expect(chikai(k.fusokuTakasa, 42.9)).toBe(true)
			expect(chikai(k.fusokuHaba, 162.9)).toBe(true)
			-- 固定札は動かさない
			expect(k.mae.fuda == k.ato.fuda).toBe(true)
		end
		-- 1 行に入る文（近くに対象がありません）でも、1 段下がれば重なる
		local mijikai = shippai(480, 410, "NoTarget")
		mijikai.ue = { 56 }
		expect(table.concat(HikeiNoticeFuda.hikakuOf(mijikai, "FudaYoke").kakaru, ",")).toBe("MotoKasanari")
		-- 上に枠が無ければ重ならない
		expect(HikeiNoticeFuda.hikakuOf(shippai(480, 410, "NoTarget"), "FudaYoke").fuyo).toBe(true)
	end
)

test(
	"FudaYoko（知らせを固定札の横へ）: 480x410 では置けない。左は移動スティックを出す範囲と秘計の枚の間で、高さが 22.9px 足りない",
	function()
		local input = shippai(480, 410)
		input.shikai = {}
		local k = HikeiNoticeFuda.hikakuOf(input, "FudaYoko")
		expect(k.hairu).toBe(false)
		expect(k.guiHairu).toBe(false)
		expect(table.concat(k.kakaru, ",")).toBe("Shirase:Stick")
		-- 固定札は動かさない
		expect(k.ato.fuda == k.mae.fuda).toBe(true)
		expect(k.ato.shirase).toBe(nil)
		expect(k.fusokuNani).toBe("Shirase")
		expect(chikai(k.iruHaba, 173.1) and chikai(k.iruTakasa, 60)).toBe(true)
		expect(chikai(k.akiTakasa, 37.1)).toBe(true)
		expect(chikai(k.fusokuTakasa, 22.9)).toBe(true)
		expect(k.fusokuHaba).toBe(0)
	end
)

test(
	"スマホの小さい画面の配置（固定札は省スペース版で左へ回る）の 480x410 は、どの失敗の文も元の決まりで置ける（比べる必要が無い）",
	function()
		for _, riyu in Hikei.useFailures do
			local input = shippai(480, 410, riyu)
			input.sumaho = true
			for _, k in HikeiNoticeFuda.subeteOf(input) do
				expect(k.fuyo).toBe(true)
				expect(k.hairu).toBe(true)
				expect(k.fudaCompact).toBe(true)
				expect(k.mae.fuda == k.ato.fuda).toBe(true)
			end
		end
		-- 通常の形の配置で保持になるのは、2 行になる「持ち込んでいません」だけ
		local hoji: { string } = {}
		for _, riyu in Hikei.useFailures do
			if not HikeiNoticeFuda.hikakuOf(shippai(480, 410, riyu), "FudaYoke").fuyo then
				table.insert(hoji, riyu)
			end
		end
		expect(table.concat(hoji, ",")).toBe("NoSlot")
	end
)

test(
	"総当たり（幅 400〜900・高さ 300〜520・会話なし・戦闘の視界に何も無い・持ち込んでいない番号の失敗）: 固定札が理由で保持になる画面と、候補ごとの成立",
	function()
		-- giji は通常の形を先に試す配置（スマホの小さい画面でもタブレットでもない。Studio の仮の画面）、jitsu は端末の決まり
		-- （短い辺が 480 未満ならスマホの小さい画面、ほかはタブレット）
		local kazu: { [string]: { [string]: number } } = { giji = {}, jitsu = {} }
		for width = 400, 900, 10 do
			for height = 300, 520, 5 do
				for _, mode in { "giji", "jitsu" } do
					local input = shippai(width, height)
					input.shikai = {}
					if mode == "jitsu" then
						local sumaho = math.min(width, height) < Config.SmallScreen.SumahoShortSide
						input.sumaho = if sumaho then true else nil
						input.tablet = if sumaho then nil else true
					end
					local subete = HikeiNoticeFuda.subeteOf(input)
					local k = kazu[mode]
					if subete[1].fuyo then
						continue
					end
					if not string.find(subete[1].maeRiyu, "KoteiFuda", 1, true) then
						k.Hoka = (k.Hoka or 0) + 1
						for _, each in subete do
							expect(each.hairu).toBe(false)
							expect(table.concat(each.kakaru, ",")).toBe("FudaMukankei")
						end
						continue
					end
					k.Fuda = (k.Fuda or 0) + 1
					local dore = false
					for _, each in subete do
						if each.hairu then
							k[each.namae] = (k[each.namae] or 0) + 1
							dore = true
							-- 成立した候補は、固定札の形を変えず、動かした後の固定札と知らせが重ならない
							local fuda, shirase = each.ato.fuda :: Rect, each.ato.shirase :: Rect
							expect(TouchLayout.overlaps(fuda, shirase, 0)).toBe(false)
							expect(#each.kasanariFuda).toBe(0)
							expect(#each.kasanariShirase).toBe(0)
						else
							expect(each.fusokuNani ~= "-" or #each.kakaru > 0).toBe(true)
						end
					end
					if not dore then
						k.Nashi = (k.Nashi or 0) + 1
					end
				end
			end
		end
		expect(kazu.giji.Fuda).toBe(24)
		expect(kazu.giji.FudaYoke).toBe(16)
		expect(kazu.giji.Irekae).toBe(23)
		expect(kazu.giji.FudaYoko).toBe(nil)
		expect(kazu.giji.Nashi).toBe(nil)
		expect(kazu.jitsu.Fuda).toBe(4)
		expect(kazu.jitsu.FudaYoke).toBe(4)
		expect(kazu.jitsu.Irekae).toBe(3)
		expect(kazu.jitsu.Nashi).toBe(nil)
	end
)

test(
	"実描画で測った値: 固定札の範囲・知らせの大きさを渡すと、その値で前後と不足を出す。出どころが残る",
	function()
		local input = shippai(480, 410)
		input.shikai = {}
		local keisan = HikeiNoticeFuda.hikakuOf(input, "Irekae")
		expect(keisan.moto).toBe("fuda=Keisan shirase=Keisan jump=Keisan anzen=Keisan shikai=Ari haichi=-")
		-- 固定札が計算より 4px 高く描かれている
		input.fudaJitsu = { x = 197, y = 94, width = 172, height = 47 }
		input.shiraseJitsu = { haba = 174, takasa = 61 }
		input.jump = { x = 400, y = 330, width = 70, height = 70 }
		input.anzen = { x = 0, y = 0, width = 480, height = 410 }
		local k = HikeiNoticeFuda.hikakuOf(input, "Irekae")
		expect(k.moto).toBe("fuda=Jitsu shirase=Jitsu jump=Jitsu anzen=Jitsu shikai=Ari haichi=-")
		expect(haniChikai(k.mae.fuda, 197, 94, 172, 47)).toBe(true)
		expect(haniChikai(k.iru, 205.7, 36, 174, 61)).toBe(true)
		-- 置き直した固定札は、測った大きさのまま
		local fuda = k.ato.fuda :: Rect
		expect(fuda.width).toBe(172)
		expect(fuda.height).toBe(47)
		-- 知らせは、測った固定札の下端から 8px 以上あける
		local shirase = k.ato.shirase :: Rect
		expect(shirase.y >= fuda.y + fuda.height + 8 - 1e-6 or shirase.x >= fuda.x + fuda.width + 8 - 1e-6).toBe(true)
		-- 固定札が 2px 下（上端 96）に描かれていれば、要る範囲の下端（96）に掛からず、元の決まりで置ける（余裕は 1.7px しかない）
		input.fudaJitsu = { x = 197, y = 96, width = 172, height = 43 }
		input.shiraseJitsu = nil
		expect(HikeiNoticeFuda.hikakuOf(input, "Irekae").fuyo).toBe(true)
		-- 実描画で 1 行多かった（detailTashi）ぶん、要る高さが増える
		local tashi = shippai(480, 410)
		tashi.detailTashi = 1
		expect(haniChikai(HikeiNoticeFuda.hikakuOf(tashi, "FudaYoke").iru, 205.7, 36, 173.1, 72)).toBe(true)
	end
)

test(
	"akiOf: 横の範囲のまま上下の空き、上下の空きに収まる縦の範囲で左右の空き",
	function()
		local sakeru = {
			{ name = "Ue", rect = { x = 0, y = 0, width = 100, height = 20 } },
			{ name = "Shita", rect = { x = 0, y = 70, width = 100, height = 30 } },
			{ name = "Migi", rect = { x = 90, y = 30, width = 10, height = 30 } },
		}
		local haba, takasa = HikeiNoticeFuda.akiOf({ x = 10, y = 30, width = 60, height = 50 }, sakeru, 4, 200, 200)
		-- 上は 20 + 4、下は 70 - 4 で 42。左は画面の端 4、右は 90 - 4 で 82（下の部品は左右に数えない）
		expect(takasa).toBe(42)
		expect(haba).toBe(82)
	end
)

test("hokaOf: 固定札だけを替える（nil なら除く）。ほかの部品はそのまま", function()
	local buhin = {
		{ name = "Minimap", rect = { x = 1, y = 2, width = 3, height = 4 } },
		{ name = "KoteiFuda", rect = { x = 5, y = 6, width = 7, height = 8 } },
	}
	local kawari = HikeiNoticeFuda.hokaOf(buhin, { x = 9, y = 9, width = 7, height = 8 })
	expect(#kawari).toBe(2)
	expect(kawari[1]).toBe(buhin[1])
	expect(kawari[2].rect.x).toBe(9)
	expect(buhin[2].rect.x).toBe(5)
	expect(#HikeiNoticeFuda.hokaOf(buhin, nil)).toBe(1)
	expect(HikeiNoticeFuda.yoyuOf({ x = 0, y = 94, width = 1, height = 1 }, { x = 0, y = 38, width = 1, height = 1 })).toBe(
		56
	)
	expect(HikeiNoticeFuda.yoyuOf({ x = 0, y = 30, width = 1, height = 1 }, { x = 0, y = 38, width = 1, height = 1 })).toBe(
		0
	)
end)

test("kirokuOf: 前後の占める範囲・不足・値の出どころを 1 行に書く", function()
	local input = shippai(480, 410)
	input.shikai = {}
	expect(HikeiNoticeFuda.kirokuOf(HikeiNoticeFuda.hikakuOf(input, "Irekae"))).toBe(
		"Irekae Oku gui=Oku shikai=Nashi basho=Hoji>F riyu=KoteiFuda/KaiwaNashi fuda=FreeSpace>FreeSpace "
			.. "mae=-|197.1,94.3 171.4x42.9 ato=200.0,92.0 173.1x60.0|205.7,37.7 171.4x42.9 iru=205.7,36.0 173.1x60.0 "
			.. "fusoku=-:0.0x0.0(173.1x60.0/0.0x0.0) +1=Oku kakaru= "
			.. "moto=fuda=Keisan shirase=Keisan jump=Keisan anzen=Keisan shikai=Ari haichi=-"
	)
	expect(HikeiNoticeFuda.kirokuOf(HikeiNoticeFuda.hikakuOf(input, "FudaYoke"))).toBe(
		"FudaYoke Michi gui=Michi shikai=- basho=Hoji>Hoji riyu=KoteiFuda/KaiwaNashi fuda=FreeSpace>FreeSpace "
			.. "mae=-|197.1,94.3 171.4x42.9 ato=-|10.3,88.7 113.1x32.6 iru=205.7,36.0 173.1x60.0 "
			.. "fusoku=Fuda:0.0x5.5(171.4x42.9/181.7x37.3) +1=Michi kakaru=Katachi "
			.. "moto=fuda=Keisan shirase=Keisan jump=Keisan anzen=Keisan shikai=Ari haichi=-"
	)
end)

test("parseDump: 窓口の引数を読む。読めない引数はその引数を返す", function()
	local settei = HikeiNoticeFuda.parseDump({
		"sumaho",
		"riyu=Used",
		"tashi=1",
		"ue=56,56",
		"fuda=197,96,172,47",
		"shirase=174,61",
		"jump=400,330,70,70",
		"anzen=0,0,480,410",
		"kaiwa=10,40,300,80",
		"shikai=Jibun:215,165,50,110;Teki:230,120,30,40",
	}) :: HikeiNoticeFuda.DumpSettei
	expect(settei.sumaho).toBe(true)
	expect(settei.tablet).toBe(nil)
	expect(settei.riyu).toBe("Used")
	expect(settei.tashi).toBe(1)
	expect(#(settei.ue :: { number })).toBe(2)
	expect((settei.fuda :: Rect).height).toBe(47)
	expect((settei.shirase :: any).takasa).toBe(61)
	expect((settei.jump :: Rect).x).toBe(400)
	expect((settei.anzen :: Rect).width).toBe(480)
	expect((settei.kaiwa :: Rect).y).toBe(40)
	expect(#(settei.shikai :: { any })).toBe(2)
	expect((settei.shikai :: { any })[2].name).toBe("Teki")
	local nashi = HikeiNoticeFuda.parseDump({ "shikai=nashi", "tablet" }) :: HikeiNoticeFuda.DumpSettei
	expect(#(nashi.shikai :: { any })).toBe(0)
	expect(nashi.tablet).toBe(true)
	expect((HikeiNoticeFuda.parseDump({}) :: HikeiNoticeFuda.DumpSettei).shikai).toBe(nil)
	local ng, doko = HikeiNoticeFuda.parseDump({ "fuda=1,2,3" })
	expect(ng).toBe(nil)
	expect(doko).toBe("fuda=1,2,3")
	local _, kazu = HikeiNoticeFuda.parseDump({ 480 })
	expect(kazu).toBe("480")
	local _, shikai = HikeiNoticeFuda.parseDump({ "shikai=Jibun" })
	expect(shikai).toBe("shikai=Jibun")
end)

test(
	"dumpOf: 窓口の返り値。全部の候補の前後の占める範囲と不足。理由が違えば nil",
	function()
		local dump = HikeiNoticeFuda.dumpOf(480, 410, { shikai = {} }) :: { [string]: any }
		expect(dump.riyu).toBe("NoSlot")
		expect(dump.hakari).toBe("Mitsumori")
		expect(dump.sumaho).toBe(false)
		expect(#dump.koho).toBe(3)
		expect(#dump.kiroku).toBe(3)
		local yoke, irekae, yoko = dump.koho[1], dump.koho[2], dump.koho[3]
		expect(yoke.namae).toBe("FudaYoke")
		expect(yoke.kekka).toBe("Michi")
		expect(yoke.fusoku.nani).toBe("Fuda")
		expect(yoke.fusoku.takasa).toBe(5.5)
		expect(yoke.mae.shirase).toBe(nil)
		expect(table.concat(yoke.mae.fuda, ",")).toBe("197.1,94.3,171.4,42.9")
		expect(irekae.kekka).toBe("Oku")
		expect(table.concat(irekae.ato.shirase, ",")).toBe("200,92,173.1,60")
		expect(table.concat(irekae.ato.fuda, ",")).toBe("205.7,37.7,171.4,42.9")
		expect(table.concat(irekae.basho, ">")).toBe("Hoji>F")
		expect(yoko.kekka).toBe("Michi")
		expect(yoko.fusoku.takasa).toBe(22.9)
		-- 戦闘の視界を渡さなければ、GUI で成立しても Michi（ShikaiFumei）
		local fumei = HikeiNoticeFuda.dumpOf(480, 410, {}) :: { [string]: any }
		expect(fumei.koho[2].kekka).toBe("Michi")
		expect(fumei.koho[2].gui).toBe(true)
		expect(fumei.koho[2].shikai).toBe("Fumei")
		-- スマホの小さい画面の配置は Fuyo
		local sumaho = HikeiNoticeFuda.dumpOf(480, 410, { sumaho = true }) :: { [string]: any }
		expect(sumaho.sumaho).toBe(true)
		expect(sumaho.koho[1].kekka).toBe("Fuyo")
		expect(HikeiNoticeFuda.dumpOf(480, 410, { riyu = "Nai" })).toBe(nil)
	end
)

-- 折り返さない測り方（実描画で 1 行に入ると測れる文。TextService の代わり）
local function ichigyo(moji: number): HikeiNoticeOrikaeshi.Hakaru
	return function(_: string, _: number): number
		return moji
	end
end

local function jitsuInput(haba: number, takasa: number): HikeiNoticeFuda.Input
	local input = shippai(haba, takasa)
	input.titleTakasa = ichigyo(24)
	input.detailTakasa = ichigyo(14)
	input.shikai = {}
	return input
end

test(
	"実際の置き場所の決定と同じ実描画の結果（motoNg）を渡すと、1 行と測れる文でも同じ保持（KoteiFuda）になり、要る範囲は 2 行の 60。Fuyo にならず候補を確かめる",
	function()
		-- 渡さなければ、1 行と測れる文は元の場所に置ける（Studio で SaigoFudaKoho が Fuyo になった食い違い）
		local nashi = HikeiNoticeFuda.hikakuOf(jitsuInput(480, 410), "Irekae")
		expect(nashi.fuyo).toBe(true)
		expect(haniChikai(nashi.iru, 205.7, 36, 173.1, 48)).toBe(true)
		local input = jitsuInput(480, 410)
		input.jitsuKen = { hikei = true, motoNg = true, shiboriTashi = 0, fTashi = 0 }
		input.haichiRiyu = "KoteiFuda/KaiwaNashi"
		for _, koho in HikeiNoticeFuda.KOHO do
			local k = HikeiNoticeFuda.hikakuOf(input, koho)
			expect(k.fuyo).toBe(false)
			expect(k.maeBasho).toBe("Hoji")
			expect(k.maeRiyu).toBe("KoteiFuda/KaiwaNashi")
			expect(k.mae.shirase).toBe(nil)
			expect(haniChikai(k.iru, 205.7, 36, 173.1, 60)).toBe(true)
			expect(k.moto).toBe("fuda=Keisan shirase=Haichi jump=Keisan anzen=Keisan shikai=Ari haichi=Onaji")
		end
		local irekae = HikeiNoticeFuda.hikakuOf(input, "Irekae")
		expect(irekae.hairu).toBe(true)
		expect(irekae.atoBasho).toBe("F")
		expect(haniChikai(irekae.ato.fuda, 205.7, 37.7, 171.4, 42.9)).toBe(true)
		-- 知らせは候補 F の決まりで、測り方どおりの 1 行（48）。実描画で入らなければ HikeiNoticeController が 1 行足して決め直す
		expect(haniChikai(irekae.ato.shirase, 200, 92, 173.1, 48)).toBe(true)
		expect(HikeiNoticeFuda.hikakuOf(input, "FudaYoke").hairu).toBe(false)
	end
)

test(
	"実際の決定が固定札の理由の保持なら、ここの計算が食い違っても Fuyo にしない（moto の haichi が Chigau）。保持でない決定は今までどおり",
	function()
		local input = jitsuInput(480, 410)
		input.haichiRiyu = "KoteiFuda/KaiwaNashi"
		for _, koho in HikeiNoticeFuda.KOHO do
			local k = HikeiNoticeFuda.hikakuOf(input, koho)
			expect(k.fuyo).toBe(false)
			expect(k.maeBasho).toBe("Hoji")
			expect(k.maeRiyu).toBe("KoteiFuda/KaiwaNashi")
			expect(k.mae.shirase).toBe(nil)
			expect(string.find(k.moto, "haichi=Chigau", 1, true) ~= nil).toBe(true)
		end
		expect(HikeiNoticeFuda.hikakuOf(input, "Irekae").hairu).toBe(true)
		-- 固定札が理由でない保持・保持でない決定（空）は、計算のまま
		input.haichiRiyu = ""
		local moto = HikeiNoticeFuda.hikakuOf(input, "Irekae")
		expect(moto.fuyo).toBe(true)
		expect(string.find(moto.moto, "haichi=Onaji", 1, true) ~= nil).toBe(true)
		input.haichiRiyu = "Haba/KaiwaNashi"
		expect(HikeiNoticeFuda.hikakuOf(input, "Irekae").fuyo).toBe(true)
	end
)

test(
	"総当たり: HikeiNoticeOrikaeshi.haichiOf が固定札の理由で保持にした知らせ（実描画で入らなかった 1 行の文）は、同じ入力の hikakuOf でも必ず保持（Fuyo にならず haichi=Onaji）",
	function()
		local hoji = 0
		for width = 400, 900, 20 do
			for height = 300, 520, 10 do
				local layout = TouchLayout.compute(width, height)
				local botan, hoka = HikeiNoticeOrikaeshi.buhinOf(layout, nil)
				local s = layout.scale
				local ken: HikeiNoticeOrikaeshi.HaichiKen = {
					hikei = true,
					title = "秘計",
					detail = HikeiNotice.failureMessages.NoSlot,
					detailKugiri = HikeiNotice.failureKugiri.NoSlot,
					motoNg = true,
				}
				local jitsu = HikeiNoticeOrikaeshi.haichiOf({
					x = layout.hikeiNotice.x * s,
					y = layout.hikeiNotice.y * s,
					haba = layout.hikeiNoticeWidth,
					scale = layout.hikeiNoticeScale,
					narabiAida = 6,
					senkyo = HikeiNoticeOrikaeshi.senkyoOf(layout),
					gamenHaba = width,
					gamenTakasa = height,
					botan = botan,
					hoka = hoka,
					ueHoka = { HikeiNoticeOrikaeshi.stickOf(layout) },
					gap = HikeiNoticeOrikaeshi.gapOf(layout),
					aida = Config.KaiwaWaku.Aida,
					gyoMax = Config.TouchControls.HikeiNoticeShiboriGyoMax,
					titleTakasa = ichigyo(24),
					detailTakasa = ichigyo(14),
					ken = { ken },
				}).ken[1]
				if jitsu.basho ~= "Hoji" or not string.find(jitsu.riyu, "KoteiFuda", 1, true) then
					continue
				end
				hoji += 1
				local input = jitsuInput(width, height)
				input.jitsuKen = ken
				input.haichiRiyu = jitsu.riyu
				for _, k in HikeiNoticeFuda.subeteOf(input) do
					expect(k.fuyo).toBe(false)
					expect(k.maeBasho).toBe("Hoji")
					expect(k.maeRiyu).toBe(jitsu.riyu)
					expect(string.find(k.moto, "haichi=Onaji", 1, true) ~= nil).toBe(true)
				end
			end
		end
		expect(hoji > 0).toBe(true)
	end
)

test(
	"測った知らせの大きさ（shirase）を渡すと、行数もその高さに合わせる: 1 行（48）なら元の場所に置けて Fuyo、見積もりより 1 行多い 72 なら後の知らせも 72",
	function()
		local ichi = HikeiNoticeFuda.dumpOf(480, 410, { shikai = {}, shirase = { haba = 173.1, takasa = 48 } }) :: any
		for _, k in ichi.koho do
			expect(k.kekka).toBe("Fuyo")
			expect(table.concat(k.mae.shirase, ",")).toBe("205.7,36,173.1,48")
			expect(string.find(k.moto, "shirase=Jitsu ", 1, true) ~= nil).toBe(true)
		end
		local ni = HikeiNoticeFuda.dumpOf(480, 410, { shikai = {}, shirase = { haba = 173.1, takasa = 60 } }) :: any
		expect(ni.koho[2].kekka).toBe("Oku")
		expect(table.concat(ni.koho[2].ato.shirase, ",")).toBe("200,92,173.1,60")
		local san = HikeiNoticeFuda.dumpOf(480, 410, { shikai = {}, shirase = { haba = 173.1, takasa = 72 } }) :: any
		expect(san.koho[2].kekka).toBe("Oku")
		expect(table.concat(san.koho[2].iru, ",")).toBe("205.7,36,173.1,72")
		expect(table.concat(san.koho[2].ato.shirase, ",")).toBe("200,92,173.1,72")
		-- motong（1 行で出したら入らなかった）は、見積もりの 2 行のまま保持（見積もりが 1 行のときだけ 1 行足す）
		local settei = HikeiNoticeFuda.parseDump({ "motong", "shikai=nashi" }) :: HikeiNoticeFuda.DumpSettei
		expect(settei.motoNg).toBe(true)
		local motoNg = HikeiNoticeFuda.dumpOf(480, 410, settei) :: any
		expect(motoNg.koho[2].kekka).toBe("Oku")
		expect(table.concat(motoNg.koho[2].iru, ",")).toBe("205.7,36,173.1,60")
		expect(string.find(motoNg.koho[2].moto, "shirase=Haichi", 1, true) ~= nil).toBe(true)
	end
)

test(
	"Irekae: 1 行で出したら実描画で入らなかった知らせ（motoNg と fTashi = 1。見積もりは 1 行）は、1 行足した 60 で固定札の下に置ける。実描画で断られた知らせ（fNg）は F:Jitsu のまま",
	function()
		local input = jitsuInput(480, 410)
		input.jitsuKen = { hikei = true, motoNg = true, shiboriTashi = 0, fTashi = 1 }
		input.haichiRiyu = "KoteiFuda/KaiwaNashi"
		local k = HikeiNoticeFuda.hikakuOf(input, "Irekae")
		expect(k.hairu).toBe(true)
		expect(k.atoBasho).toBe("F")
		expect(haniChikai(k.ato.fuda, 205.7, 37.7, 171.4, 42.9)).toBe(true)
		expect(haniChikai(k.ato.shirase, 200, 92, 173.1, 60)).toBe(true)
		-- 置いた知らせは、元の位置の固定札（197.1,94.3）の跡に重なる。実描画の確かめは、動かした先の固定札と比べる
		-- （hokaOf で替えた表。元の位置と比べると、いつも掛かる）
		local shirase = k.ato.shirase :: Rect
		expect(TouchLayout.overlaps(shirase, k.mae.fuda :: Rect, 0)).toBe(true)
		local layout = TouchLayout.compute(480, 410)
		local moto = HikeiNoticeOrikaeshi.eSakeruOf(layout, nil, nil)
		local kakaru = 0
		for _, b in moto do
			if TouchLayout.overlaps(shirase, b.rect, 8 - 1e-6) then
				kakaru += 1
				expect(b.name).toBe("KoteiFuda")
			end
		end
		expect(kakaru).toBe(1)
		for _, b in HikeiNoticeFuda.hokaOf(moto, k.ato.fuda) do
			expect(TouchLayout.overlaps(shirase, b.rect, 8 - 1e-6)).toBe(false)
		end
		-- 実描画で断られた（fNg）知らせは置かない。理由は F:Jitsu
		input.jitsuKen = { hikei = true, motoNg = true, shiboriTashi = 0, fTashi = 1, fNg = true }
		local ng = HikeiNoticeFuda.hikakuOf(input, "Irekae")
		expect(ng.hairu).toBe(false)
		expect(table.concat(ng.kakaru, ",")).toBe("Shirase:Haba/KaiwaNashi/F:Jitsu")
	end
)

test(
	"固定札を出していない間は空きを予約しない: 既定は off でいつも避け、切り替えのときは出している間だけ避ける",
	function()
		expect(Config.TouchControls.HikeiNoticeFudaMieruDake).toBe(false)
		expect(HikeiNoticeFuda.sakeruOf(false, false)).toBe(true)
		expect(HikeiNoticeFuda.sakeruOf(false, true)).toBe(true)
		expect(HikeiNoticeFuda.sakeruOf(true, true)).toBe(true)
		expect(HikeiNoticeFuda.sakeruOf(true, false)).toBe(false)
		local name, value = HikeiNotice.parseShiken("fuda", "on")
		expect(name).toBe("HikeiNoticeFudaMieruDake")
		expect(value).toBe("On")

		-- buhinOf: 省くと今までどおり固定札が入る。fudaNashi なら固定札だけが抜け、ほかの部品は同じ
		local layout = TouchLayout.compute(480, 410)
		local botan, hoka = HikeiNoticeOrikaeshi.buhinOf(layout, nil)
		local botanNashi, hokaNashi = HikeiNoticeOrikaeshi.buhinOf(layout, nil, true)
		local _, hokaAri = HikeiNoticeOrikaeshi.buhinOf(layout, nil, false)
		expect(#hokaAri).toBe(#hoka)
		expect(#botanNashi).toBe(#botan)
		expect(#hokaNashi).toBe(#hoka - 1)
		local function ari(buhin: { HikeiNoticeFuda.Buhin }): boolean
			for _, b in buhin do
				if b.name == "KoteiFuda" then
					return true
				end
			end
			return false
		end
		expect(ari(hoka)).toBe(true)
		expect(ari(hokaNashi)).toBe(false)
		expect(ari(HikeiNoticeOrikaeshi.eSakeruOf(layout, nil, nil))).toBe(true)
		expect(ari(HikeiNoticeOrikaeshi.eSakeruOf(layout, nil, nil, true))).toBe(false)
	end
)

test(
	"480x410: 固定札を出していない間（拠点の外）は、保持にならず元の場所に全文が出る。通常の形の固定札・スマホの省スペース版とは別の計測",
	function()
		-- 通常の形の固定札: 固定札が理由で保持。拠点の外は置ける
		local tsujo = HikeiNoticeFuda.hikakuOf(shippai(480, 410), "Irekae")
		expect(tsujo.fuyo).toBe(false)
		expect(tsujo.maeBasho).toBe("Hoji")
		expect(string.find(tsujo.maeRiyu, "KoteiFuda", 1, true) ~= nil).toBe(true)
		expect(tsujo.fudaCompact).toBe(false)
		expect(tsujo.soto.basho ~= "Hoji").toBe(true)
		expect(tsujo.soto.riyu).toBe("")
		local soto = tsujo.soto.shirase :: Rect
		-- 並びの元の場所に 2 行（実 173.1x60）。通常の形の固定札の範囲に掛かる高さ（だから中にいる間は保持になる）
		expect(chikai(soto.width, 173.1) and chikai(soto.height, 60)).toBe(true)
		local fuda = tsujo.mae.fuda :: Rect
		expect(TouchLayout.overlaps(soto, fuda, 0)).toBe(true)
		expect(HikeiNoticeFuda.kasanariOf(fuda, { soto })).toBe(1)
		-- スマホの省スペース版: 中にいても置ける。拠点の外も同じ場所
		local input = shippai(480, 410)
		input.sumaho = true
		local sumaho = HikeiNoticeFuda.hikakuOf(input, "Irekae")
		expect(sumaho.fuyo).toBe(true)
		expect(sumaho.fudaCompact).toBe(true)
		expect(sumaho.soto.basho).toBe(sumaho.maeBasho)
		-- 窓口の返り値にも、別の計測として出る
		local dump = HikeiNoticeFuda.dumpOf(480, 410, { shikai = {} }) :: any
		expect(dump.soto.basho).toBe(tsujo.soto.basho)
		expect(dump.soto.riyu).toBe("")
		expect(#dump.soto.shirase).toBe(4)
	end
)

test(
	"重なりを決め直すきっかけ: 固定札の再表示・消えた・会話の開始・端末の区分の変更。出している拠点が替わっただけ・会話が終わっただけでは決め直さない",
	function()
		local function joken(fuda: string, kaiwa: boolean, kubun: string): HikeiNoticeFuda.Joken
			return { fuda = fuda, kaiwa = kaiwa, kubun = kubun }
		end
		local function riyu(mae: HikeiNoticeFuda.Joken?, ato: HikeiNoticeFuda.Joken): string
			return table.concat(HikeiNoticeFuda.saihanteiOf(mae, ato), ",")
		end
		expect(HikeiNoticeFuda.kubunOf(false, true, true)).toBe("PC")
		expect(HikeiNoticeFuda.kubunOf(true, false, false)).toBe("Touch")
		expect(HikeiNoticeFuda.kubunOf(true, true, false)).toBe("Sumaho")
		expect(HikeiNoticeFuda.kubunOf(true, false, true)).toBe("Tablet")
		expect(riyu(nil, joken("Nishi", true, "Touch"))).toBe("")
		expect(riyu(joken("", false, "Touch"), joken("", false, "Touch"))).toBe("")
		expect(riyu(joken("", false, "Touch"), joken("Nishi", false, "Touch"))).toBe("Fuda")
		expect(riyu(joken("Nishi", false, "Touch"), joken("", false, "Touch"))).toBe("FudaKie")
		expect(riyu(joken("Nishi", false, "Touch"), joken("Higashi", false, "Touch"))).toBe("")
		expect(riyu(joken("Nishi", false, "Touch"), joken("Nishi", true, "Touch"))).toBe("Kaiwa")
		expect(riyu(joken("Nishi", true, "Touch"), joken("Nishi", false, "Touch"))).toBe("")
		expect(riyu(joken("Nishi", false, "Touch"), joken("Nishi", false, "Sumaho"))).toBe("Kubun")
		expect(riyu(joken("", false, "PC"), joken("Nishi", true, "Touch"))).toBe("Fuda,Kaiwa,Kubun")
	end
)

test(
	"固定札に重なっている知らせの数: 接するだけ・固定札が出ていなければ数えない",
	function()
		local fuda: Rect = { x = 200, y = 94, width = 170, height = 43 }
		expect(HikeiNoticeFuda.kasanariOf(nil, { fuda })).toBe(0)
		expect(HikeiNoticeFuda.kasanariOf(fuda, {})).toBe(0)
		-- 下端が固定札の上端に接する・1.7px 越える
		expect(HikeiNoticeFuda.kasanariOf(fuda, { { x = 200, y = 34, width = 173, height = 60 } })).toBe(0)
		expect(HikeiNoticeFuda.kasanariOf(fuda, { { x = 200, y = 35.7, width = 173, height = 60 } })).toBe(1)
		-- 横にずれて掛からない知らせと、掛かる知らせ
		expect(HikeiNoticeFuda.kasanariOf(fuda, {
			{ x = 0, y = 90, width = 190, height = 60 },
			{ x = 360, y = 100, width = 100, height = 10 },
			{ x = 370, y = 100, width = 100, height = 10 },
		})).toBe(1)
	end
)

test(
	"失敗の短い文（HikeiNotice.failureTanbun）: 480x410・会話なし・通常の形の固定札で、全文が固定札に掛かって保持になる失敗（持ち込んでいない番号。実描画で 1 行に入らなかった文も）は、短い文なら元の場所の 1 行（高さ 48。固定札の上）に置ける",
	function()
		-- 全文: 見積もりで 2 行になる「持ち込んでいません」は保持（KoteiFuda）
		local zen = HikeiNoticeFuda.hikakuOf(shippai(480, 410, "NoSlot"), "FudaYoke")
		expect(zen.fuyo).toBe(false)
		expect(zen.maeBasho).toBe("Hoji")
		expect(string.find(zen.maeRiyu, "KoteiFuda", 1, true) ~= nil).toBe(true)
		for _, riyu in Hikei.useFailures do
			local input = shippai(480, 410, riyu)
			input.detail = HikeiNotice.failureTanbun[riyu]
			input.detailKugiri = HikeiNotice.failureTanbunKugiri[riyu]
			local k = HikeiNoticeFuda.hikakuOf(input, "FudaYoke")
			-- 元の決まりで置ける（比べる候補は要らない）。固定札は動かない
			expect(k.fuyo).toBe(true)
			expect(k.maeBasho).toBe("Moto")
			expect(haniChikai(k.mae.shirase, 205.7, 36, 173.1, 48)).toBe(true)
			expect(haniChikai(k.mae.fuda, 197.1, 94.3, 171.4, 42.9)).toBe(true)
			local shirase = k.mae.shirase :: Rect
			local fuda = k.mae.fuda :: Rect
			expect(shirase.y + shirase.height <= fuda.y).toBe(true)
		end
		-- 全文は 1 行と見積もれても実描画で入らなかった（motoNg）失敗: 全文は保持、短い文（測っていない状態から）は置ける
		local jitsu = shippai(480, 410, "NoTarget")
		jitsu.jitsuKen = { hikei = true, motoNg = true, shiboriTashi = 0, fTashi = 0 }
		jitsu.haichiRiyu = "KoteiFuda/KaiwaNashi"
		expect(HikeiNoticeFuda.hikakuOf(jitsu, "FudaYoke").maeBasho).toBe("Hoji")
		local tan = shippai(480, 410, "NoTarget")
		tan.detail = HikeiNotice.failureTanbun.NoTarget
		tan.detailKugiri = HikeiNotice.failureTanbunKugiri.NoTarget
		expect(HikeiNoticeFuda.hikakuOf(tan, "FudaYoke").maeBasho).toBe("Moto")
	end
)
