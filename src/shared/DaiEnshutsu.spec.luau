--!strict
local Config = require("./Config")
local DaiEnshutsu = require("./DaiEnshutsu")
local Dankai = require("./Dankai")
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

test(
	"撃破の札の空きの判定は、保持している知らせ・先頭を譲っている枠・残して出している目標の枠を数えない（残す枠は上限の側で引いてある）",
	function()
		expect(DaiEnshutsu.gekihaKazoeruOf(false, false, false)).toBe(true)
		expect(DaiEnshutsu.gekihaKazoeruOf(true, false, false)).toBe(false)
		expect(DaiEnshutsu.gekihaKazoeruOf(false, true, false)).toBe(false)
		expect(DaiEnshutsu.gekihaKazoeruOf(false, false, true)).toBe(false)

		-- 伊賀2のタッチの配置（上限 1 件）。残す目標の枠だけが出ている間は札を出す。#159 で残す枠を足したときは、残す枠も
		-- 数えていたので、戦闘の間ずっと出なかった
		local touchMax = Dankai.shiraseJogenOf(Config.TouchControls.HikeiNoticeMax, true)
		expect(touchMax).toBe(1)
		local function shuruiOf(
			waku: { { hoji: boolean, yuzuri: boolean, nokoshi: boolean } }
		): { DaiEnshutsu.ShiraseShurui }
			local shurui: { DaiEnshutsu.ShiraseShurui } = {}
			for _, w in waku do
				if DaiEnshutsu.gekihaKazoeruOf(w.hoji, w.yuzuri, w.nokoshi) then
					table.insert(shurui, "Tsujo")
				end
			end
			return shurui
		end
		local nokoshi = { hoji = false, yuzuri = false, nokoshi = true }
		local shirase = { hoji = false, yuzuri = false, nokoshi = false }
		expect(DaiEnshutsu.gekihaWakuOf(shuruiOf({ nokoshi }), touchMax)).toBe(true)
		-- ほかの知らせが来たら隠す（知らせを消さない）のは今までどおり
		expect(DaiEnshutsu.gekihaWakuOf(shuruiOf({ nokoshi, shirase }), touchMax)).toBe(false)
		-- PC の並び（上限 4 → 残す枠で 3）。残す枠のほかに 2 件までは出し、3 件で埋まる
		local pcMax = Dankai.shiraseJogenOf(4, true)
		expect(DaiEnshutsu.gekihaWakuOf(shuruiOf({ nokoshi, shirase, shirase }), pcMax)).toBe(true)
		expect(DaiEnshutsu.gekihaWakuOf(shuruiOf({ nokoshi, shirase, shirase, shirase }), pcMax)).toBe(false)
	end
)

test(
	"実発火の帯は、味方部隊の苦戦の間でも出す。孤立・上忍の退避と撤退・体力・残り時間の危機の間は今までどおり出さない",
	function()
		local untilOf = function(at: number): number
			return at + p.KikiTime + p.Kieru
		end
		-- 苦戦の間は、設置の帯とほかの大演出は端、実発火の帯だけは大見出し
		local kusen = DaiEnshutsu.new()
		DaiEnshutsu.kikiDekigoto(kusen, 10, "Kusen")
		expect(DaiEnshutsu.isKiki(kusen, 10, nil, nil)).toBe(true)
		expect(DaiEnshutsu.isKiki(kusen, 10, nil, nil, true)).toBe(false)
		expect(DaiEnshutsu.isKiki(kusen, 10, nil, nil, false)).toBe(true)
		for _, shurui in { "Fushime", "Hikei", "Seiatsu" } :: { DaiEnshutsu.Shurui } do
			expect(DaiEnshutsu.katachiOf(kusen, shurui, 11, DaiEnshutsu.isKiki(kusen, 11, nil, nil))).toBe("Hashi")
		end
		expect(DaiEnshutsu.katachiOf(kusen, "Hikei", 11, DaiEnshutsu.isKiki(kusen, 11, nil, nil, true))).toBe("Midashi")
		-- 苦戦の危機の長さは今までどおり（KikiTime + Kieru 秒。続けて起きれば延ばす）
		expect(DaiEnshutsu.isKiki(kusen, untilOf(10) - 0.01, nil, nil)).toBe(true)
		expect(DaiEnshutsu.isKiki(kusen, untilOf(10), nil, nil)).toBe(false)
		DaiEnshutsu.kikiDekigoto(kusen, 11, "Kusen")
		expect(DaiEnshutsu.isKiki(kusen, untilOf(10) + 0.5, nil, nil)).toBe(true)

		-- 苦戦の間でも、孤立・上忍の退避と撤退は実発火の帯の危機にする
		for _, dekigoto in { "Koritsu", "Gundan" } :: { DaiEnshutsu.KikiDekigoto } do
			local state = DaiEnshutsu.new()
			DaiEnshutsu.kikiDekigoto(state, 10, "Kusen")
			DaiEnshutsu.kikiDekigoto(state, 10.5, dekigoto)
			expect(DaiEnshutsu.isKiki(state, 11, nil, nil, true)).toBe(true)
			expect(DaiEnshutsu.katachiOf(state, "Hikei", 11, DaiEnshutsu.isKiki(state, 11, nil, nil, true))).toBe(
				"Hashi"
			)
			expect(DaiEnshutsu.isKiki(state, untilOf(10.5), nil, nil, true)).toBe(false)
		end
		-- 出来事を省いたときは、苦戦のほかの出来事として扱う（実発火の帯も出さない）
		local hoka = DaiEnshutsu.new()
		DaiEnshutsu.kikiDekigoto(hoka, 10)
		expect(DaiEnshutsu.isKiki(hoka, 10, nil, nil, true)).toBe(true)

		-- 体力の危機と残り時間の危険の赤は、実発火の帯も出さない。倒れている間（体力 0）と戦闘の外は危機にしない
		local tsuzuku = DaiEnshutsu.new()
		expect(DaiEnshutsu.isKiki(tsuzuku, 0, 2000, 0.3, true)).toBe(true)
		expect(DaiEnshutsu.isKiki(tsuzuku, 0, 2000, 0.31, true)).toBe(false)
		expect(DaiEnshutsu.isKiki(tsuzuku, 0, 2000, 0, true)).toBe(false)
		expect(DaiEnshutsu.isKiki(tsuzuku, 0, Config.BattleStatus.TimeDanger, 1, true)).toBe(true)
		expect(DaiEnshutsu.isKiki(tsuzuku, 0, nil, nil, true)).toBe(false)
	end
)

test(
	"実発火の帯を出している間に苦戦が始まっても打ち切らず、孤立・上忍の退避と撤退では打ち切る。設置の帯とほかの大演出は苦戦でも打ち切る",
	function()
		local jikan = DaiEnshutsu.jikanOf("Hikei")
		-- 実発火の帯は苦戦では残し、出している間は大演出1件のまま（節目は端）
		local state = DaiEnshutsu.new()
		expect(DaiEnshutsu.hajimeru(state, "Hikei", 0, jikan, true)).toEqual({})
		expect(DaiEnshutsu.hakkaDashiteOf(state, 0.5)).toBe(true)
		DaiEnshutsu.kikiDekigoto(state, 0.5, "Kusen")
		expect(DaiEnshutsu.kikiUchikiri(state, 0.5, "Kusen")).toEqual({})
		expect(DaiEnshutsu.hakkaDashiteOf(state, 0.6)).toBe(true)
		expect(DaiEnshutsu.katachiOf(state, "Fushime", 0.6, false)).toBe("Hashi")
		-- 続けて苦戦が起きても残し、消えきるまで出す（約 1.8 秒）
		DaiEnshutsu.kikiDekigoto(state, 1.2, "Kusen")
		expect(DaiEnshutsu.kikiUchikiri(state, 1.2, "Kusen")).toEqual({})
		expect(DaiEnshutsu.hakkaDashiteOf(state, jikan - 0.01)).toBe(true)
		expect(DaiEnshutsu.hakkaDashiteOf(state, jikan)).toBe(false)
		-- 苦戦のほかの出来事では打ち切る（後から出し直さない）
		for _, dekigoto in { "Koritsu", "Gundan" } :: { DaiEnshutsu.KikiDekigoto } do
			local other = DaiEnshutsu.new()
			DaiEnshutsu.hajimeru(other, "Hikei", 0, jikan, true)
			DaiEnshutsu.kikiDekigoto(other, 0.5, "Kusen")
			expect(DaiEnshutsu.kikiUchikiri(other, 0.5, "Kusen")).toEqual({})
			DaiEnshutsu.kikiDekigoto(other, 0.8, dekigoto)
			expect(DaiEnshutsu.kikiUchikiri(other, 0.8, dekigoto)).toEqual({ "Hikei" })
			expect(DaiEnshutsu.hakkaDashiteOf(other, 0.9)).toBe(false)
			expect(DaiEnshutsu.kikiUchikiri(other, 0.9, "Kusen")).toEqual({})
		end

		-- 設置の帯（実発火でない自分の秘計）と節目・制圧は、苦戦で今までどおり打ち切る
		local setchi = DaiEnshutsu.new()
		DaiEnshutsu.hajimeru(setchi, "Hikei", 0, jikan)
		expect(DaiEnshutsu.hakkaDashiteOf(setchi, 0.5)).toBe(false)
		expect(DaiEnshutsu.kikiUchikiri(setchi, 0.5, "Kusen")).toEqual({ "Hikei" })
		for _, shurui in { "Fushime", "Seiatsu" } :: { DaiEnshutsu.Shurui } do
			local other = DaiEnshutsu.new()
			DaiEnshutsu.hajimeru(other, shurui, 0, DaiEnshutsu.jikanOf(shurui, 3))
			expect(DaiEnshutsu.kikiUchikiri(other, 0.5, "Kusen")).toEqual({ shurui })
		end

		-- 設置の帯から実発火の帯へつないだら、苦戦では打ち切らない
		local tsunagi = DaiEnshutsu.new()
		DaiEnshutsu.hajimeru(tsunagi, "Hikei", 0, jikan)
		DaiEnshutsu.hajimeru(tsunagi, "Hikei", 0.2, jikan, true)
		expect(DaiEnshutsu.kikiUchikiri(tsunagi, 1.4, "Kusen")).toEqual({})
		expect(DaiEnshutsu.hakkaDashiteOf(tsunagi, 0.2 + jikan - 0.01)).toBe(true)
		-- 実発火の帯の間に自分の秘計を新しく使ったら、設置の帯として苦戦で打ち切る
		local tsugi = DaiEnshutsu.new()
		DaiEnshutsu.hajimeru(tsugi, "Hikei", 0, jikan, true)
		DaiEnshutsu.hajimeru(tsugi, "Hikei", 0.5, jikan)
		expect(DaiEnshutsu.kikiUchikiri(tsugi, 0.7, "Kusen")).toEqual({ "Hikei" })
		-- 止めた実発火の帯は出していない扱い
		local tometa = DaiEnshutsu.new()
		DaiEnshutsu.hajimeru(tometa, "Hikei", 0, jikan, true)
		DaiEnshutsu.owaru(tometa, "Hikei")
		expect(DaiEnshutsu.hakkaDashiteOf(tometa, 0.5)).toBe(false)
	end
)

test(
	"体力の危機が始まったら、苦戦の間に出している実発火の帯も打ち切る。体力の危機が続く間と、危機でない体力の変化では打ち切らない",
	function()
		local jikan = DaiEnshutsu.jikanOf("Hikei")
		-- 苦戦の間に出した実発火の帯は、体力が 30% 以下になったら打ち切る
		local state = DaiEnshutsu.new()
		DaiEnshutsu.kikiDekigoto(state, 0, "Kusen")
		DaiEnshutsu.hajimeru(state, "Hikei", 0.1, jikan, true)
		expect(DaiEnshutsu.tairyokuUchikiri(state, 0.3, 2000, 1, 0.5)).toEqual({})
		expect(DaiEnshutsu.hakkaDashiteOf(state, 0.3)).toBe(true)
		expect(DaiEnshutsu.tairyokuUchikiri(state, 0.5, 2000, 0.5, 0.2)).toEqual({ "Hikei" })
		expect(DaiEnshutsu.hakkaDashiteOf(state, 0.5)).toBe(false)

		-- 苦戦の無いときは今までどおり（危機が始まったら全部を打ち切り、続く間は打ち切らない）
		local fushime = DaiEnshutsu.new()
		DaiEnshutsu.hajimeru(fushime, "Fushime", 0, DaiEnshutsu.jikanOf("Fushime", 3))
		expect(DaiEnshutsu.tairyokuUchikiri(fushime, 0.1, 2000, 0.25, 0.2)).toEqual({})
		expect(DaiEnshutsu.tairyokuUchikiri(fushime, 0.2, 2000, 0.5, 0.2)).toEqual({ "Fushime" })
		local setchi = DaiEnshutsu.new()
		DaiEnshutsu.hajimeru(setchi, "Hikei", 0, jikan)
		expect(DaiEnshutsu.tairyokuUchikiri(setchi, 0.2, 2000, 0.6, 0.29)).toEqual({ "Hikei" })
		-- 倒れたとき（体力 0）・キャラクターがいないとき・残り時間の危険の赤の間は、体力では打ち切らない
		local hakka = DaiEnshutsu.new()
		DaiEnshutsu.hajimeru(hakka, "Hikei", 0, jikan, true)
		expect(DaiEnshutsu.tairyokuUchikiri(hakka, 0.2, 2000, 0.5, 0)).toEqual({})
		expect(DaiEnshutsu.tairyokuUchikiri(hakka, 0.2, 2000, 0.5, nil)).toEqual({})
		expect(DaiEnshutsu.tairyokuUchikiri(hakka, 0.2, Config.BattleStatus.TimeDanger, 0.5, 0.2)).toEqual({})
		expect(DaiEnshutsu.hakkaDashiteOf(hakka, 0.2)).toBe(true)
	end
)
