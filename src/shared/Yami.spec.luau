--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local Kata = require("./Kata")
local Stages = require("./Stages")
local Yami = require("./Yami")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local DEF = Config.Kata.YamiMitame

test(
	"闇にするのは伊賀3 の総大将の岩爺の乱舞だけで、伊賀2 の岩爺（別の ID）とほかの型は闇にならない（#299）",
	function()
		local aru: { string } = {}
		for id, stage in Stages.definitions do
			for characterId, kataId in stage.kataYami or {} do
				table.insert(aru, `{id}:{characterId}:{kataId}`)
				-- 型は実在し、見た目（Enshutsu）のある型（サーバーが型の Attribute を書く型）で、その人物の表にある
				local entry = Kata.get(kataId)
				expect(entry ~= nil).toBe(true)
				expect((entry :: Kata.Entry).def.Enshutsu ~= nil).toBe(true)
				expect(((Config.Kata.Kojin :: any)[characterId] or {})[kataId] ~= nil).toBe(true)
				-- 人物はそのステージに登場する
				local iru = stage.shuryo.tekigun == characterId or table.find(stage.npcs, characterId) ~= nil
				expect(iru).toBe(true)
			end
		end
		expect(aru).toEqual({ "Iga3:KariGanziJo:GanziShikkoku" })
		expect((Stages.kataYamiOf("KariGanziJo", "GanziShikkoku") :: Stages.Stage).id).toBe("Iga3")
		expect(Stages.kataYamiOf("KariGanzi", "GanziShikkoku")).toBe(nil)
		expect(Stages.kataYamiOf("KariGanziAto", "GanziShikkoku")).toBe(nil)
		expect(Stages.kataYamiOf("KariGanziGen1", "GanziShikkoku")).toBe(nil)
		expect(Stages.kataYamiOf("KariGanziJo", "GanziHarai")).toBe(nil)
		expect(Stages.kataYamiOf("KariGanziJo", "KariGanziJutsu")).toBe(nil)
	end
)

test(
	"闇は溜めの間に付き切り、締めの当たりまで保ち、その後に晴れて、型の終わりより前に消える",
	function()
		local def = (Config.Kata.Kojin :: any).KariGanzi.GanziShikkoku :: Config.KataDef
		local timeline = Kata.timelineOf(def)
		local hits = ActionState.hits(timeline)
		local shime = hits[#hits].at
		-- 溜め（予備動作）の間に付き切る（当たる前に暗くなり切って、予兆の円を暗い中で見せる）
		expect(DEF.Nobi < timeline.Startup).toBe(true)
		expect(Yami.omoOf(DEF, 0, shime)).toBe(0)
		expect(Yami.omoOf(DEF, -1, shime)).toBe(0)
		local mae = 0
		for step = 1, 20 do
			local omo = Yami.omoOf(DEF, DEF.Nobi * step / 20, shime)
			expect(omo >= mae and omo <= 1).toBe(true)
			mae = omo
		end
		expect(Yami.omoOf(DEF, DEF.Nobi, shime)).toBeNear(1, 1e-9)
		-- 当たりの間はいちばん濃いまま
		for _, hit in hits do
			expect(Yami.omoOf(DEF, hit.at, shime)).toBeNear(1, 1e-9)
		end
		-- 締めの後に晴れる
		expect(Yami.omoOf(DEF, shime + DEF.Modori / 2, shime)).toBeNear(0.5, 1e-9)
		expect(Yami.omoOf(DEF, shime + DEF.Modori, shime)).toBe(0)
		-- 晴れ切るのは型の終わり（後隙の終わり）より前
		expect(shime + DEF.Modori < ActionState.duration(timeline)).toBe(true)
	end
)

test("闇の濃さは、やめた・離れた時も急に変えない", function()
	local ima = 1
	local keika = 0
	while ima > 0 and keika < 5 do
		local tsugi = Yami.susumu(DEF, ima, 0, 1 / 60)
		expect(ima - tsugi <= 1 / 60 / DEF.YameModori + 1e-9).toBe(true)
		ima = math.max(tsugi, 0)
		keika += 1 / 60
	end
	expect(keika).toBeNear(DEF.YameModori, 0.05)
	expect(Yami.susumu(DEF, 0.2, 0.25, 1)).toBeNear(0.25, 1e-9)
end)

test(
	"いちばん暗い時も画面を真っ暗にせず（予兆と自分の周りが読める）、動きを減らす設定では弱める。天守は闇と一緒に光る",
	function()
		local w, akarusa, kontorasuto, azayaka = Yami.gamenOf(DEF, 1, false)
		expect(w).toBe(1)
		expect(akarusa).toBe(DEF.Akarusa)
		-- 暗くするが、ColorCorrectionEffect の Brightness は -0.4 より下げない（仮の下限。光る予兆が沈まない）
		expect(akarusa < 0 and akarusa >= -0.4).toBe(true)
		expect(kontorasuto >= 0 and kontorasuto <= 0.3).toBe(true)
		expect(azayaka <= 0 and azayaka >= -1).toBe(true)
		local hw, hakarusa = Yami.gamenOf(DEF, 1, true)
		expect(hw).toBe(DEF.HerasuBai)
		expect(hakarusa).toBeNear(DEF.Akarusa * DEF.HerasuBai, 1e-9)
		expect(DEF.HerasuBai > 0 and DEF.HerasuBai < 1).toBe(true)
		expect((Yami.gamenOf(DEF, 0, false))).toBe(0)
		local nuri0, hikari0 = Yami.tenshuOf(DEF, 0)
		expect(nuri0).toBe(1)
		expect(hikari0).toBe(0)
		local nuri1, hikari1 = Yami.tenshuOf(DEF, 1)
		expect(nuri1).toBeNear(DEF.Tenshu.Nuri, 1e-9)
		expect(hikari1).toBe(DEF.Tenshu.Hikari)
		for _, iro in { DEF.Iro, DEF.Jibun.Iro, DEF.Tenshu.Iro } do
			expect(#iro).toBe(3)
			for _, value in iro do
				expect(value >= 0 and value <= 255).toBe(true)
			end
		end
		-- 自分の周りの明かりは、乱舞の判定の半径（20）より遠くまで届く
		expect(DEF.Jibun.Todoku >= 20 and DEF.Jibun.Hikari > 0).toBe(true)
	end
)

test(
	"天守の光の柱と将へ注ぐ帯（#305）: 闇が無い時は見えず、いちばん濃い時に表の透明度。柱は空へ高く、帯は将の頭上へ",
	function()
		local hashira0, obi0 = Yami.hashiraOf(DEF, 0)
		expect(hashira0).toBe(1)
		expect(obi0).toBe(1)
		local hashira1, obi1 = Yami.hashiraOf(DEF, 1)
		expect(math.abs(hashira1 - DEF.Tenshu.Hashira.Tomei) < 1e-9).toBe(true)
		expect(math.abs(obi1 - DEF.Tenshu.Obi.Tomei) < 1e-9).toBe(true)
		local hashiraHan = Yami.hashiraOf(DEF, 0.5)
		expect(hashiraHan > hashira1 and hashiraHan < 1).toBe(true)
		-- 濃さは 0〜1 に丸める
		expect(math.abs((Yami.hashiraOf(DEF, 2)) - DEF.Tenshu.Hashira.Tomei) < 1e-9).toBe(true)
		-- 柱は本丸のどこからでも空に見える高さ（闇の届く距離より高い）。帯の先は将の頭のすぐ上（通常のカメラに入る高さ）で、将の側が細い
		expect(DEF.Tenshu.Hashira.Takasa > DEF.Todoku).toBe(true)
		expect(DEF.Tenshu.Obi.Takasa > 6 and DEF.Tenshu.Obi.Takasa < 16).toBe(true)
		expect(DEF.Tenshu.Obi.SakiHaba < DEF.Tenshu.Obi.MotoHaba).toBe(true)
	end
)
