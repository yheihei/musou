--!strict
local Config = require("./Config")
local DaiEnshutsu = require("./DaiEnshutsu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local p = Config.DaiEnshutsu

test(
	"節目と秘計の大演出の秒数は、資料の A の比較値（節目 0.9・1.05・1.6 秒、秘計 1.5 秒）に消す 0.3 秒を足す",
	function()
		expect(Config.GekihaEnshutsu.FushimeTime).toEqual({ 0.9, 1.05, 1.6 })
		expect(p.Kieru).toBe(0.3)
		expect(p.HikeiTime).toBe(1.5)
		expect(p.KikiTime).toBe(1.6)
		expect(DaiEnshutsu.jikanOf("Fushime", 1)).toBeNear(1.2)
		expect(DaiEnshutsu.jikanOf("Fushime", 2)).toBeNear(1.35)
		expect(DaiEnshutsu.jikanOf("Fushime", 3)).toBeNear(1.9)
		expect(DaiEnshutsu.jikanOf("Hikei")).toBeNear(1.8)
	end
)

test(
	"危機の間は、節目の大見出しも秘計と拠点の制圧の払いも端に縮め、危機が終われば元に戻す",
	function()
		local state = DaiEnshutsu.new()
		expect(DaiEnshutsu.katachiOf(state, "Fushime", 0, false)).toBe("Midashi")
		-- 孤立などの出来事から KikiTime + Kieru 秒は危機
		DaiEnshutsu.kikiDekigoto(state, 10)
		local untilAt = 10 + p.KikiTime + p.Kieru
		expect(DaiEnshutsu.isKiki(state, 10, nil, nil)).toBe(true)
		expect(DaiEnshutsu.isKiki(state, untilAt - 0.01, nil, nil)).toBe(true)
		expect(DaiEnshutsu.isKiki(state, untilAt, nil, nil)).toBe(false)
		for _, shurui in { "Fushime", "Hikei", "Seiatsu" } :: { DaiEnshutsu.Shurui } do
			expect(DaiEnshutsu.katachiOf(state, shurui, 11, DaiEnshutsu.isKiki(state, 11, nil, nil))).toBe("Hashi")
			expect(DaiEnshutsu.katachiOf(state, shurui, untilAt, DaiEnshutsu.isKiki(state, untilAt, nil, nil))).toBe(
				"Midashi"
			)
		end
		-- 続いている間に起きた出来事は危機を延ばす（短くしない）
		DaiEnshutsu.kikiDekigoto(state, 11)
		expect(DaiEnshutsu.isKiki(state, untilAt + 0.5, nil, nil)).toBe(true)
	end
)

test(
	"自分の体力が 30% 以下か、残り時間が危険の赤の間は危機。倒れている間（体力 0）は危機にしない",
	function()
		local state = DaiEnshutsu.new()
		expect(DaiEnshutsu.KIKEN_TAIRYOKU).toBe(0.3)
		expect(DaiEnshutsu.isKiki(state, 0, 2000, 1)).toBe(false)
		expect(DaiEnshutsu.isKiki(state, 0, 2000, 0.31)).toBe(false)
		expect(DaiEnshutsu.isKiki(state, 0, 2000, 0.3)).toBe(true)
		expect(DaiEnshutsu.isKiki(state, 0, 2000, 0.05)).toBe(true)
		expect(DaiEnshutsu.isKiki(state, 0, 2000, 0)).toBe(false)
		expect(DaiEnshutsu.isKiki(state, 0, Config.BattleStatus.TimeDanger, 1)).toBe(true)
		expect(DaiEnshutsu.isKiki(state, 0, Config.BattleStatus.TimeDanger + 1, 1)).toBe(false)
		-- 戦闘の外（残り時間なし・キャラクターなし）は危機にしない
		expect(DaiEnshutsu.isKiki(state, 0, nil, nil)).toBe(false)
	end
)

test(
	"HUD の体力のゲージと体力の数を赤くする割合は、危機の割合と同じ値を読む",
	function()
		local hud = testkit.readFile("src/client/Controllers/HUDController.luau") :: string
		expect(hud ~= nil).toBe(true)
		if not string.find(hud, "DaiEnshutsu.kikenTairyokuOf(humanoid.Health, humanoid.MaxHealth)", 1, true) then
			error("HUDController.luau の体力の色が DaiEnshutsu.kikenTairyokuOf を読まない")
		end
		-- 体力 30% 以下（と倒れている間・上限 0）は危険。資料の A の 25% には変えない
		expect(DaiEnshutsu.kikenTairyokuOf(312, 312)).toBe(false)
		expect(DaiEnshutsu.kikenTairyokuOf(94, 312)).toBe(false)
		expect(DaiEnshutsu.kikenTairyokuOf(93.6, 312)).toBe(true)
		expect(DaiEnshutsu.kikenTairyokuOf(60, 312)).toBe(true)
		expect(DaiEnshutsu.kikenTairyokuOf(0, 312)).toBe(true)
		expect(DaiEnshutsu.kikenTairyokuOf(0, 0)).toBe(true)
		expect(DaiEnshutsu.kikenTairyokuOf(90, 360)).toBe(true)
		expect(DaiEnshutsu.kikenTairyokuOf(109, 360)).toBe(false)
	end
)

test(
	"危機の出来事にするのは、味方の上忍の一時退避・再出撃不可・撤退だけ（再出撃と敵の上忍は危機にしない）",
	function()
		expect(DaiEnshutsu.isKikiGundan("Taihi", "Mikatagun", "Mikatagun")).toBe(true)
		expect(DaiEnshutsu.isKikiGundan("Fuka", "Mikatagun", "Mikatagun")).toBe(true)
		expect(DaiEnshutsu.isKikiGundan("Tettai", "Mikatagun", "Mikatagun")).toBe(true)
		expect(DaiEnshutsu.isKikiGundan("Saishutsugeki", "Mikatagun", "Mikatagun")).toBe(false)
		expect(DaiEnshutsu.isKikiGundan("Tettai", "Tekigun", "Mikatagun")).toBe(false)
	end
)

test(
	"大演出は同時に1件。秘計の払いの間の節目は端に縮め、節目の間に秘計を使えば節目を打ち切る",
	function()
		local state = DaiEnshutsu.new()
		-- 秘計の払いを出している間の節目は端
		expect(DaiEnshutsu.hajimeru(state, "Hikei", 0, DaiEnshutsu.jikanOf("Hikei"))).toEqual({})
		expect(DaiEnshutsu.katachiOf(state, "Fushime", 1, false)).toBe("Hashi")
		-- 払いが消えきったら大見出しに戻る
		expect(DaiEnshutsu.katachiOf(state, "Fushime", DaiEnshutsu.jikanOf("Hikei"), false)).toBe("Midashi")

		-- 節目の大見出しの間に秘計を使うと、節目を打ち切り（呼ぶ側が薄く消す）、秘計の払いは大見出しの形で出す
		local other = DaiEnshutsu.new()
		expect(DaiEnshutsu.katachiOf(other, "Fushime", 5, false)).toBe("Midashi")
		DaiEnshutsu.hajimeru(other, "Fushime", 5, DaiEnshutsu.jikanOf("Fushime", 3))
		expect(DaiEnshutsu.katachiOf(other, "Hikei", 5.5, false)).toBe("Midashi")
		expect(DaiEnshutsu.hajimeru(other, "Hikei", 5.5, DaiEnshutsu.jikanOf("Hikei"))).toEqual({ "Fushime" })
		-- 同じ種類の出し直しは大見出しのまま（新しいほうに替える）
		expect(DaiEnshutsu.katachiOf(other, "Hikei", 6, false)).toBe("Midashi")
		expect(DaiEnshutsu.hajimeru(other, "Hikei", 6, DaiEnshutsu.jikanOf("Hikei"))).toEqual({})
	end
)

test(
	"危機が祝賀より先。危機になったら、出している大演出を待たせずに打ち切る",
	function()
		local state = DaiEnshutsu.new()
		DaiEnshutsu.hajimeru(state, "Fushime", 0, DaiEnshutsu.jikanOf("Fushime", 3))
		expect(DaiEnshutsu.kikiUchikiri(state, 0.5)).toEqual({ "Fushime" })
		-- 打ち切った大演出は出していない扱い（後から出し直さない）
		expect(DaiEnshutsu.kikiUchikiri(state, 0.6)).toEqual({})
		-- 消えきった大演出は打ち切らない
		DaiEnshutsu.hajimeru(state, "Hikei", 1, DaiEnshutsu.jikanOf("Hikei"))
		expect(DaiEnshutsu.kikiUchikiri(state, 1 + DaiEnshutsu.jikanOf("Hikei"))).toEqual({})
		-- 止めた大演出は出していない扱い
		DaiEnshutsu.hajimeru(state, "Hikei", 10, DaiEnshutsu.jikanOf("Hikei"))
		DaiEnshutsu.owaru(state, "Hikei")
		expect(DaiEnshutsu.katachiOf(state, "Fushime", 10.5, false)).toBe("Midashi")
	end
)

test(
	"秘計の使用済みの一覧が増えた分だけを新しく使った秘計にし、初めて読んだときと減ったときは出さない",
	function()
		-- 初めて読んだ値（出撃の初期化・途中参加）
		expect(DaiEnshutsu.shinkiShiyoOf(nil, { "Kishinka" })).toEqual({})
		expect(DaiEnshutsu.shinkiShiyoOf({}, { "Kishinka" })).toEqual({ "Kishinka" })
		expect(DaiEnshutsu.shinkiShiyoOf({ "Kishinka" }, { "Kishinka", "Daikatsu" })).toEqual({ "Daikatsu" })
		-- 出撃し直しと使用記録を空にしたとき（減った）
		expect(DaiEnshutsu.shinkiShiyoOf({ "Kishinka", "Daikatsu" }, {})).toEqual({})
		-- 同じ一覧が届き直しても出さない
		expect(DaiEnshutsu.shinkiShiyoOf({ "Kishinka" }, { "Kishinka" })).toEqual({})
	end
)

test(
	"拠点の制圧の大演出は資料の A の比較値 1.4 秒に消す 0.3 秒を足し、自分の秘計より下、節目より上に並べる",
	function()
		expect(p.SeiatsuTime).toBe(1.4)
		expect(DaiEnshutsu.jikanOf("Seiatsu")).toBeNear(1.7)
		expect(DaiEnshutsu.YUSEN.Hikei > DaiEnshutsu.YUSEN.Seiatsu).toBe(true)
		expect(DaiEnshutsu.YUSEN.Seiatsu > DaiEnshutsu.YUSEN.Fushime).toBe(true)

		-- 制圧の払いの間の節目は端に縮め、節目の大見出しの間の制圧は節目を打ち切って払いを出す
		local state = DaiEnshutsu.new()
		DaiEnshutsu.hajimeru(state, "Seiatsu", 0, DaiEnshutsu.jikanOf("Seiatsu"))
		expect(DaiEnshutsu.katachiOf(state, "Fushime", 1, false)).toBe("Hashi")
		expect(DaiEnshutsu.katachiOf(state, "Fushime", DaiEnshutsu.jikanOf("Seiatsu"), false)).toBe("Midashi")
		DaiEnshutsu.hajimeru(state, "Fushime", 5, DaiEnshutsu.jikanOf("Fushime", 3))
		expect(DaiEnshutsu.katachiOf(state, "Seiatsu", 5.5, false)).toBe("Midashi")
		expect(DaiEnshutsu.hajimeru(state, "Seiatsu", 5.5, DaiEnshutsu.jikanOf("Seiatsu"))).toEqual({ "Fushime" })

		-- 自分の秘計の払いの間の制圧は知らせだけ（端）。制圧の払いの間に秘計を使えば、制圧の払いを打ち切る
		local hikei = DaiEnshutsu.new()
		DaiEnshutsu.hajimeru(hikei, "Hikei", 0, DaiEnshutsu.jikanOf("Hikei"))
		expect(DaiEnshutsu.katachiOf(hikei, "Seiatsu", 1, false)).toBe("Hashi")
		local seiatsu = DaiEnshutsu.new()
		DaiEnshutsu.hajimeru(seiatsu, "Seiatsu", 0, DaiEnshutsu.jikanOf("Seiatsu"))
		expect(DaiEnshutsu.katachiOf(seiatsu, "Hikei", 0.5, false)).toBe("Midashi")
		expect(DaiEnshutsu.hajimeru(seiatsu, "Hikei", 0.5, DaiEnshutsu.jikanOf("Hikei"))).toEqual({ "Seiatsu" })

		-- 危機の間は端に縮め、危機になったら出している制圧の払いを打ち切る
		local kiki = DaiEnshutsu.new()
		DaiEnshutsu.hajimeru(kiki, "Seiatsu", 0, DaiEnshutsu.jikanOf("Seiatsu"))
		expect(DaiEnshutsu.katachiOf(kiki, "Seiatsu", 0.2, true)).toBe("Hashi")
		expect(DaiEnshutsu.kikiUchikiri(kiki, 0.5)).toEqual({ "Seiatsu" })
	end
)

test(
	"拠点の制圧の知らせは、まとめた数を見出しに添え、添える文は2か所まで名前を並べて残りを数で書く",
	function()
		expect({ DaiEnshutsu.seiatsuTextOf({ "峠のふもと" }) }).toEqual({
			"拠点制圧",
			"峠のふもとを制圧した",
		})
		expect({ DaiEnshutsu.seiatsuTextOf({ "峠のふもと", "門前" }) }).toEqual({
			"拠点制圧 ×2",
			"峠のふもと・門前を制圧した",
		})
		expect({ DaiEnshutsu.seiatsuTextOf({ "峠のふもと", "門前", "Chuo", "Nishi" }) }).toEqual({
			"拠点制圧 ×4",
			"峠のふもと・門前ほか2か所を制圧した",
		})
	end
)

test(
	"撃破の札は、危機の知らせが出ている間と、ほかの知らせで並びが埋まっている間は知らせの並びの先頭の枠に出さない",
	function()
		-- 自分の軍の上忍の一時退避・再出撃不可・撤退は危機の知らせ。再出撃と敵軍の上忍の知らせは危機にしない
		expect(DaiEnshutsu.shiraseShuruiOfGundan("Taihi", "Mikatagun", "Mikatagun")).toBe("Kiki")
		expect(DaiEnshutsu.shiraseShuruiOfGundan("Fuka", "Mikatagun", "Mikatagun")).toBe("Kiki")
		expect(DaiEnshutsu.shiraseShuruiOfGundan("Tettai", "Mikatagun", "Mikatagun")).toBe("Kiki")
		expect(DaiEnshutsu.shiraseShuruiOfGundan("Saishutsugeki", "Mikatagun", "Mikatagun")).toBe("Tsujo")
		expect(DaiEnshutsu.shiraseShuruiOfGundan("Taihi", "Tekigun", "Mikatagun")).toBe("Tsujo")

		-- スマホの並び（1件）。空いていれば出し、ほかの知らせ（秘計・制圧）が来たら隠す（知らせを消さない）
		local touchMax = Config.TouchControls.HikeiNoticeMax
		expect(touchMax).toBe(1)
		expect(DaiEnshutsu.gekihaWakuOf({}, touchMax)).toBe(true)
		expect(DaiEnshutsu.gekihaWakuOf({ "Tsujo" }, touchMax)).toBe(false)
		expect(DaiEnshutsu.gekihaWakuOf({ "Kiki" }, touchMax)).toBe(false)
		-- 積める数に空きがあっても、危機の知らせが出ている間は出さない（危機を押し流さず、先頭を譲らない）
		expect(DaiEnshutsu.gekihaWakuOf({ "Tsujo" }, 4)).toBe(true)
		expect(DaiEnshutsu.gekihaWakuOf({ "Tsujo", "Kiki" }, 4)).toBe(false)
		expect(DaiEnshutsu.gekihaWakuOf({ "Tsujo", "Tsujo", "Tsujo", "Tsujo" }, 4)).toBe(false)
	end
)
