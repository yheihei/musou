--!strict
local Bgm = require("./Bgm")
local Config = require("./Config")
local Gun = require("./Gun")
local Sounds = require("./Sounds")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

test(
	"攻撃の空振りと命中、チャージ攻撃、奥義、被弾、画面の決定と取り消しの効果音がある",
	function()
		for _, name in { "Swing", "Hit", "ChargeKogeki", "Ougi", "Hurt", "Confirm", "Cancel" } do
			expect(Sounds.get(name) ~= nil).toBe(true)
		end
	end
)

test(
	"ガード、緊急回避、ダウン、拠点の制圧と陥落、秘計の発動、カーソル移動の効果音がある",
	function()
		for _, name in { "Guard", "KinkyuKaihi", "Down", "Seiatsu", "Kanraku", "HikeiHatsudo", "Cursor" } do
			expect(Sounds.get(name) ~= nil).toBe(true)
		end
	end
)

test("登録表には、決めた場面の効果音だけがある", function()
	expect(Sounds.names()).toEqual({
		"Cancel",
		"ChargeKogeki",
		"Confirm",
		"Cursor",
		"DokuChargeKogeki",
		"DokuHit",
		"DokuSwing",
		"Down",
		"Guard",
		"GuardCounterSeiko",
		"GuardCounterSeikoNagai",
		"HikeiHatsudo",
		"Hit",
		"Hurt",
		"Kanraku",
		"KatanaChargeKogeki",
		"KatanaHit",
		"KatanaSwing",
		"KinkyuKaihi",
		"NiwaMizu",
		"NiwaShishiodoshi",
		"NiwaTori",
		"Ougi",
		"Seiatsu",
		"Swing",
		"TenkiAme",
		"TenkiKaminari",
		"ZanbatoChargeKogeki",
		"ZanbatoHit",
		"ZanbatoSwing",
	})
end)

test("どの効果音もアセット ID・素材の名前・長さ・配布元・使用条件を持つ", function()
	for _, name in Sounds.names() do
		local definition = Sounds.get(name) :: Sounds.Definition
		expect(definition.id > 0 and definition.id == math.floor(definition.id)).toBe(true)
		expect(#definition.name > 0).toBe(true)
		expect(definition.duration > 0).toBe(true)
		expect(#definition.source > 0).toBe(true)
		expect(#definition.license > 0).toBe(true)
	end
end)

test("アセット ID は効果音ごとに違う", function()
	local seen: { [number]: string } = {}
	for _, name in Sounds.names() do
		local id = (Sounds.get(name) :: Sounds.Definition).id
		expect(seen[id]).toBe(nil)
		seen[id] = name
	end
end)

test("音量は登録表の効果音ごとに Config に置き、0 より大きく 1 以下", function()
	local volumes: { string } = {}
	for name, volume in Config.Sound.Volume do
		table.insert(volumes, name)
		expect(volume > 0 and volume <= 1).toBe(true)
	end
	table.sort(volumes)
	expect(volumes).toEqual(Sounds.names())
end)

test(
	"鳴らし始めの位置は登録表の効果音ごとに Config に置き、0 より大きく素材の長さより短い",
	function()
		for name, hajime in Config.Sound.Hajime do
			local definition = Sounds.get(name)
			expect(definition ~= nil).toBe(true)
			expect(hajime > 0 and hajime < (definition :: Sounds.Definition).duration).toBe(true)
		end
	end
)

test(
	"鳴らし始めの位置が無い効果音は先頭から鳴らし、ある効果音は素材の長さまでに収める",
	function()
		local hyo = { Down = 0.78, Hurt = 5, Swing = -1, Nai = 0.5 }
		expect(Sounds.hajimeOf("Down", hyo)).toBe(0.78)
		-- 素材（0.48 秒）より後ろの位置は素材の終わりにする
		expect(Sounds.hajimeOf("Hurt", hyo)).toBe(0.48)
		expect(Sounds.hajimeOf("Swing", hyo)).toBe(0)
		expect(Sounds.hajimeOf("Hit", hyo)).toBe(0)
		-- 登録表に無い名前は 0
		expect(Sounds.hajimeOf("Nai", hyo)).toBe(0)
		-- 表を渡さなければ Config の Sound 節の Hajime を使う
		for _, name in Sounds.names() do
			expect(Sounds.hajimeOf(name)).toBe(Sounds.hajimeOf(name, Config.Sound.Hajime))
		end
	end
)

test(
	"聞こえる距離は、小さくなり始める距離より聞こえなくなる距離の方が遠い",
	function()
		expect(Config.Sound.RollOffMinDistance > 0).toBe(true)
		expect(Config.Sound.RollOffMaxDistance > Config.Sound.RollOffMinDistance).toBe(true)
	end
)

test("自分の軍が拠点を制圧したら Seiatsu、自分の軍の拠点が陥落したら Kanraku", function()
	expect(Sounds.kyotenSceneFor("Tekigun", "Mikatagun", "Mikatagun")).toBe("Seiatsu")
	expect(Sounds.kyotenSceneFor("Mikatagun", "Tekigun", "Mikatagun")).toBe("Kanraku")
	-- 自分の軍が敵軍でも、自分の側から見て決める
	expect(Sounds.kyotenSceneFor("Mikatagun", "Tekigun", "Tekigun")).toBe("Seiatsu")
	expect(Sounds.kyotenSceneFor("Tekigun", "Mikatagun", "Tekigun")).toBe("Kanraku")
end)

test("拠点の軍が変わっていなければ鳴らさない", function()
	expect(Sounds.kyotenSceneFor("Mikatagun", "Mikatagun", "Mikatagun")).toBe(nil)
	expect(Sounds.kyotenSceneFor("Tekigun", "Tekigun", "Mikatagun")).toBe(nil)
end)

test("前か後の軍が届いていないか、軍の値でなければ鳴らさない", function()
	-- 出撃で拠点を作って、最初に軍が届いたとき
	expect(Sounds.kyotenSceneFor(nil, "Mikatagun", "Mikatagun")).toBe(nil)
	expect(Sounds.kyotenSceneFor(nil, "Tekigun", "Mikatagun")).toBe(nil)
	expect(Sounds.kyotenSceneFor("Tekigun", nil, "Mikatagun")).toBe(nil)
	expect(Sounds.kyotenSceneFor("Tekigun", "Butai", "Mikatagun")).toBe(nil)
	expect(Sounds.kyotenSceneFor(1, "Mikatagun", "Mikatagun")).toBe(nil)
end)

test("攻撃の音は武器種ごとに別の素材を引く", function()
	for _, bukishu in { "Katana", "Zanbato", "Doku" } do
		for _, oto in { "Swing", "ChargeKogeki", "Hit" } do
			local name = Sounds.bukishuOtoOf(bukishu, oto)
			expect(name).toBe(`{bukishu}{oto}`)
			expect((Sounds.get(name) :: Sounds.Definition).id == (Sounds.get(oto) :: Sounds.Definition).id).toBe(false)
		end
	end
end)

test("刃の手裏剣と表に無い武器種は今までの音のまま", function()
	for _, bukishu in { "Shuriken", "Nai" } do
		expect(Sounds.bukishuOtoOf(bukishu, "Swing")).toBe("Swing")
		expect(Sounds.bukishuOtoOf(bukishu, "ChargeKogeki")).toBe("ChargeKogeki")
		expect(Sounds.bukishuOtoOf(bukishu, "Hit")).toBe("Hit")
		expect(Sounds.hitIntervalOf(bukishu)).toBe(Config.Sound.HitInterval)
	end
	expect((Sounds.get("Swing") :: Sounds.Definition).id).toBe(9126013776)
	expect((Sounds.get("ChargeKogeki") :: Sounds.Definition).id).toBe(9120728815)
	expect((Sounds.get("Hit") :: Sounds.Definition).id).toBe(9113520887)
	expect(Config.Sound.HitInterval).toBe(0.06)
end)

test("攻撃の音でない奥義は、武器種によらず同じ音", function()
	for _, bukishu in { "Shuriken", "Katana", "Zanbato", "Doku" } do
		expect(Sounds.bukishuOtoOf(bukishu, "Ougi")).toBe("Ougi")
	end
end)

test("武器種ごとの攻撃の音は、刃の同じ音より大きくしない", function()
	for _, hyo in Sounds.bukishuOto do
		for oto, name in hyo do
			expect(Config.Sound.Volume[name] <= Config.Sound.Volume[oto]).toBe(true)
		end
	end
end)

test("武器種ごとの命中の音は、同時に重なる数を刃の命中の音より増やさない", function()
	local function kasanari(name: string, interval: number): number
		return (Sounds.get(name) :: Sounds.Definition).duration / interval
	end
	local kijun = kasanari("Hit", Config.Sound.HitInterval)
	for bukishu, hyo in Sounds.bukishuOto do
		expect(Sounds.hitIntervalOf(bukishu) >= Config.Sound.HitInterval).toBe(true)
		expect(kasanari(hyo.Hit, Sounds.hitIntervalOf(bukishu)) <= kijun).toBe(true)
	end
end)

test("拠点の制圧で決めた効果音は、どれも登録表にある", function()
	for _, mine in Gun.list do
		for _, before in Gun.list do
			for _, after in Gun.list do
				local scene = Sounds.kyotenSceneFor(before, after, mine)
				if scene then
					expect(Sounds.get(scene) ~= nil).toBe(true)
				end
			end
		end
	end
end)

test("頭の無音を飛ばす効果音は、音が立ち上がる前の位置から鳴らす（#138）", function()
	-- 2026-11-02 の Studio で測った、音が立ち上がる位置（秒）
	local tachiagari =
		{ KatanaHit = 0.2, Hurt = 0.19, ZanbatoChargeKogeki = 0.53, DokuChargeKogeki = 0.7, HikeiHatsudo = 0.65 }
	for name, at in tachiagari do
		local hajime = Sounds.hajimeOf(name)
		expect(hajime > 0).toBe(true)
		expect(hajime < at).toBe(true)
		expect(at - hajime <= 0.1).toBe(true)
	end
end)

test(
	"振り音は、FuriMae のある武器種だけ最初の判定の手前まで待って鳴らす（#141）",
	function()
		for bukishu, mae in Config.Sound.FuriMae do
			expect(Sounds.furiOtoMachiOf(bukishu, "Swing", 0.5)).toBeNear(0.5 - mae, 1e-6)
			expect(Sounds.furiOtoMachiOf(bukishu, "ChargeKogeki", 0.5)).toBeNear(0.5 - mae, 1e-6)
			-- 発生の方が短ければ行動の始めに鳴らす
			expect(Sounds.furiOtoMachiOf(bukishu, "Swing", mae / 2)).toBe(0)
			-- 振り音でない音と、判定の無い行動は待たない
			expect(Sounds.furiOtoMachiOf(bukishu, "Ougi", 0.5)).toBe(0)
			expect(Sounds.furiOtoMachiOf(bukishu, "Swing", nil)).toBe(0)
		end
		-- 刃と酉花の音は行動の始めのまま
		expect(Sounds.furiOtoMachiOf("Shuriken", "Swing", 0.5)).toBe(0)
		expect(Sounds.furiOtoMachiOf("Doku", "ChargeKogeki", 0.5)).toBe(0)
	end
)

test(
	"環境音はロビーの場面だけ。池の水と鳥の声が鳴り続け、鹿威しが時々鳴る。ほかの場面（出撃した後）には無い（#338）",
	function()
		local lobby = Sounds.kankyoOf("Lobby")
		expect(lobby).toEqual({
			{ name = "NiwaMizu", loop = true },
			{ name = "NiwaTori", loop = true },
			{ name = "NiwaShishiodoshi", loop = false },
		})
		-- BGM の場面のうち、環境音があるのはロビーだけ（イベントシーン・戦闘・勝利・敗北・決着の演出では止まる）
		for _, scene in Bgm.scenes do
			if scene ~= "Lobby" then
				expect(Sounds.kankyoOf(scene)).toEqual({})
			end
		end
		expect(Sounds.kankyoOf("Ketchaku")).toEqual({})
		expect(Sounds.kankyoOf(nil)).toEqual({})
		expect(Sounds.kankyoOf(1)).toEqual({})
		-- 表の場面は BGM の場面の名前で、環境音は登録表にある
		local scenes: { [string]: boolean } = {}
		for _, scene in Bgm.scenes do
			scenes[scene] = true
		end
		for scene, list in Sounds.kankyo do
			expect(scenes[scene]).toBe(true)
			for _, item in list do
				expect(Sounds.get(item.name) ~= nil).toBe(true)
			end
		end
	end
)

test(
	"環境音は BGM の邪魔をしない音量。鳴り続ける音は長い素材、時々鳴る音は短い素材で、間隔は素材より長い（#338）",
	function()
		local kankaku = Config.Sound.Kankyo.Kankaku
		local tokidoki: { [string]: boolean } = {}
		for scene, list in Sounds.kankyo do
			local bgm = Config.Bgm.Volume[scene]
			expect(type(bgm)).toBe("number")
			for _, item in list do
				local definition = Sounds.get(item.name) :: Sounds.Definition
				local volume = Config.Sound.Volume[item.name]
				-- その場面の曲より小さい
				expect(volume < bgm).toBe(true)
				if item.loop then
					-- 鳴り続ける音は、曲の半分より小さく、繰り返しの継ぎ目が目立たない長さ
					expect(volume <= bgm / 2).toBe(true)
					expect(definition.duration >= 20).toBe(true)
					expect(kankaku[item.name]).toBe(nil)
				else
					tokidoki[item.name] = true
					local haba = kankaku[item.name]
					expect(#haba).toBe(2)
					expect(haba[1] <= haba[2]).toBe(true)
					expect(definition.duration <= 3).toBe(true)
					expect(haba[1] > definition.duration).toBe(true)
					-- 次に鳴らすまでの秒は、下限と上限の間
					expect(Sounds.kankyoKankakuOf(item.name, 0)).toBe(haba[1])
					expect(Sounds.kankyoKankakuOf(item.name, 1)).toBe(haba[2])
					expect(Sounds.kankyoKankakuOf(item.name, 0.5)).toBeNear((haba[1] + haba[2]) / 2, 1e-9)
					expect(Sounds.kankyoKankakuOf(item.name, 7)).toBe(haba[2])
				end
			end
		end
		-- 間隔の表にあるのは、時々鳴らす環境音だけ
		for name in kankaku do
			expect(tokidoki[name]).toBe(true)
		end
		expect(Sounds.kankyoKankakuOf("Swing", 0.5)).toBe(nil)
		expect(Sounds.kankyoKankakuOf("X", 0.5, { X = { 8, 4 } })).toBe(6)
		expect(Config.Sound.Kankyo.Fade > 0).toBe(true)
	end
)

test(
	"鳴らせる素材があるのは、登録表にあってアセット ID が 0 より大きい効果音（#338）",
	function()
		for _, name in Sounds.names() do
			expect(Sounds.aruKa(name)).toBe(true)
		end
		expect(Sounds.aruKa("Nai")).toBe(false)
	end
)

test(
	"天気の環境音は雨だけ。鳴らし続ける長い素材で、戦闘の曲より小さい。場面の環境音の表には足さない（#404）",
	function()
		expect(Sounds.tenkiKankyoOf("Ame")).toEqual({ { name = "TenkiAme", loop = true } })
		for _, tenki in { "Hare", "Kumori", "Yuki" } do
			expect(Sounds.tenkiKankyoOf(tenki)).toEqual({})
		end
		expect(Sounds.tenkiKankyoOf(nil)).toEqual({})
		expect(Sounds.tenkiKankyoOf(1)).toEqual({})
		for _, list in Sounds.tenkiKankyo do
			for _, item in list do
				local definition = Sounds.get(item.name)
				expect(definition ~= nil).toBe(true)
				expect(item.loop).toBe(true)
				if definition then
					expect(definition.duration >= 20).toBe(true)
				end
				expect(Config.Sound.Volume[item.name] < Config.Bgm.Volume.Battle).toBe(true)
			end
		end
		-- 場面の環境音（#338）は変えていない
		for _, list in Sounds.kankyo do
			for _, item in list do
				expect(string.sub(item.name, 1, 5) ~= "Tenki").toBe(true)
			end
		end
		-- 雨へ切り替わる時の雷の音は登録表にあり、鳴らせる
		expect(Sounds.aruKa(Config.Tenki.Kaminari.Oto)).toBe(true)
	end
)
