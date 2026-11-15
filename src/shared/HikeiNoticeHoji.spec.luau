--!strict
local Config = require("./Config")
local HikeiNotice = require("./HikeiNotice")
local HikeiNoticeHoji = require("./HikeiNoticeHoji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local MAX = Config.TouchControls.HikeiNoticeHojiMax

local YORYO = Config.TouchControls.HikeiNoticeHoryuMax

test(
	"保持の秒の目安は仮の 8 秒で、知らせを出しておく秒数（4 秒）より長い。保持の容量は仮の 4 件で、見えている知らせの上限（タッチは 1 件）とは別に数える",
	function()
		expect(MAX).toBe(8)
		expect(MAX > Config.Hikei.NoticeTime).toBe(true)
		expect(YORYO).toBe(4)
		expect(YORYO > Config.TouchControls.HikeiNoticeMax).toBe(true)
	end
)

test(
	"保持を始めた知らせは、安全な置き場所ができたら出す。保持した秒を足していき、いちばん長い保持の秒・知らせの種類・要る幅と高さを記録に残す",
	function()
		local j = HikeiNoticeHoji.new()
		expect(HikeiNoticeHoji.kirokuOf(j, 0)).toBe("")
		expect(HikeiNoticeHoji.kazuOf(j)).toBe(0)
		HikeiNoticeHoji.hajimeru(j, 1, "Shippai", 212.8, 48, "Haba/Takasa,Kaiwa", 10)
		expect(HikeiNoticeHoji.hojiChu(j, 1)).toBe(true)
		expect(HikeiNoticeHoji.kazuOf(j)).toBe(1)
		expect(HikeiNoticeHoji.jikanOf(j, 1, 12.5)).toBe(2.5)
		expect(HikeiNoticeHoji.nokoriOf(j, 1, 12.5, MAX)).toBe(5.5)
		-- 保持している間の記録。いちばん長い保持は、今の保持も入れる
		expect(HikeiNoticeHoji.kirokuOf(j, 12.5)).toBe(
			"Hoji Shippai:213x48 t=2.5 riyu=Haba/Takasa,Kaiwa | ima=1 saicho=2.5 Shippai:213x48 deta=0 suteta=Kigen:0,Afure:0,Kecchaku:0 yoryo=0 mikaiketsu=Jikan:0,Yoryo:0 mi=0 matome=0"
		)
		-- もう保持している知らせは、始めた時刻を変えずに理由と大きさだけ書き換える
		HikeiNoticeHoji.hajimeru(j, 1, "Shippai", 212.8, 60, "Gyo/Takasa,Kaiwa", 11)
		expect(HikeiNoticeHoji.jikanOf(j, 1, 12.5)).toBe(2.5)
		-- 出す。保持した秒を返す
		expect(HikeiNoticeHoji.dasu(j, 1, 13)).toBe(3)
		expect(HikeiNoticeHoji.hojiChu(j, 1)).toBe(false)
		expect(HikeiNoticeHoji.kazuOf(j)).toBe(0)
		expect(HikeiNoticeHoji.nokoriOf(j, 1, 13, MAX)).toBe(nil)
		expect(HikeiNoticeHoji.dasu(j, 1, 14)).toBe(nil)
		expect(HikeiNoticeHoji.kirokuOf(j, 20)).toBe(
			"Deta Shippai:213x60 t=3.0 riyu=Gyo/Takasa,Kaiwa | ima=0 saicho=3.0 Shippai:213x60 deta=1 suteta=Kigen:0,Afure:0,Kecchaku:0 yoryo=0 mikaiketsu=Jikan:0,Yoryo:0 mi=0 matome=0"
		)
		-- 出した後にまた保持したら、秒は足していく（上限までの残りも減る）
		HikeiNoticeHoji.hajimeru(j, 1, "Shippai", 212.8, 60, "Gyo/Takasa,Kaiwa", 20)
		expect(HikeiNoticeHoji.jikanOf(j, 1, 22)).toBe(5)
		expect(HikeiNoticeHoji.nokoriOf(j, 1, 22, MAX)).toBe(3)
		-- 出した後に消えた知らせ（読ませ終わった）は、捨てた数に入れない
		expect(HikeiNoticeHoji.dasu(j, 1, 22)).toBe(5)
		expect(HikeiNoticeHoji.suteru(j, 1, "Afure", 30)).toBe(false)
		expect(j.suteta.Afure).toBe(nil)
		-- 短い保持は、いちばん長い保持を書き換えない
		HikeiNoticeHoji.hajimeru(j, 2, "Hatsudo", 259.7, 48, "Midashi/Takasa,Kaiwa", 40)
		expect(HikeiNoticeHoji.dasu(j, 2, 41)).toBe(1)
		expect(HikeiNoticeHoji.kirokuOf(j, 50)).toBe(
			"Deta Hatsudo:260x48 t=1.0 riyu=Midashi/Takasa,Kaiwa | ima=0 saicho=5.0 Shippai:213x60 deta=3 suteta=Kigen:0,Afure:0,Kecchaku:0 yoryo=0 mikaiketsu=Jikan:0,Yoryo:0 mi=0 matome=0"
		)
	end
)

test(
	"緊急性の低い知らせ（発動）の保持は上限の秒で打ち切り、捨てた知らせを理由ごとに数える。ほかの理由で消えた保持も数える",
	function()
		local j = HikeiNoticeHoji.new()
		HikeiNoticeHoji.hajimeru(j, 1, "Hatsudo", 238, 48, "Haba/Takasa,Kaiwa", 0)
		HikeiNoticeHoji.hajimeru(j, 2, "Shippai", 238, 48, "Haba/Sumi", 3)
		expect(#HikeiNoticeHoji.kigenOf(j, MAX - 0.1, MAX)).toBe(0)
		-- 上限に達したのは 1 だけ
		local ids = HikeiNoticeHoji.kigenOf(j, MAX, MAX)
		expect(#ids).toBe(1)
		expect(ids[1]).toBe(1)
		expect(HikeiNoticeHoji.suteru(j, 1, "Kigen", MAX)).toBe(true)
		expect(HikeiNoticeHoji.kazuOf(j)).toBe(1)
		expect(HikeiNoticeHoji.kirokuOf(j, MAX)).toBe(
			"Suteta:Kigen Hatsudo:238x48 t=8.0 riyu=Haba/Takasa,Kaiwa | ima=1 saicho=8.0 Hatsudo:238x48 deta=0 suteta=Kigen:1,Afure:0,Kecchaku:0 yoryo=0 mikaiketsu=Jikan:0,Yoryo:0 mi=0 matome=0"
		)
		-- 捨てた知らせは、もう上限に数えない
		expect(#HikeiNoticeHoji.kigenOf(j, MAX + 1, MAX)).toBe(0)
		expect(HikeiNoticeHoji.suteru(j, 1, "Kigen", MAX + 1)).toBe(false)
		-- 重要な知らせ（失敗）は、目安の秒を過ぎても捨てる側に入らない
		expect(#HikeiNoticeHoji.kigenOf(j, 100, MAX)).toBe(0)
		-- 保持したまま消えた（理由を省いたときの Afure）
		expect(HikeiNoticeHoji.suteru(j, 2, "Afure", 5)).toBe(true)
		expect(j.suteta.Afure).toBe(1)
		expect(HikeiNoticeHoji.kazuOf(j)).toBe(0)
		-- 出たり保持したりを繰り返した知らせは、足した秒で上限に達する（3 秒 + 5 秒）
		HikeiNoticeHoji.hajimeru(j, 3, "Hatsudo", 238, 48, "Haba/Takasa,Kaiwa", 20)
		HikeiNoticeHoji.dasu(j, 3, 23)
		HikeiNoticeHoji.hajimeru(j, 3, "Hatsudo", 238, 48, "Haba/Takasa,Kaiwa", 30)
		expect(#HikeiNoticeHoji.kigenOf(j, 34.9, MAX)).toBe(0)
		expect(HikeiNoticeHoji.kigenOf(j, 35, MAX)[1]).toBe(3)
	end
)

test(
	"決着・イベントシーン・帰還では、保持している知らせをぜんぶ捨てる（次の場面へ持ち越さない）。出した後の知らせは数えない",
	function()
		local j = HikeiNoticeHoji.new()
		HikeiNoticeHoji.hajimeru(j, 1, "Hatsudo", 238, 48, "Haba/Takasa,Kaiwa", 0)
		HikeiNoticeHoji.hajimeru(j, 2, "Shippai", 238, 48, "Gyo/Takasa,Kaiwa", 1)
		HikeiNoticeHoji.hajimeru(j, 3, "Uchikeshi", 238, 48, "Haba/Takasa,Kaiwa", 2)
		HikeiNoticeHoji.dasu(j, 3, 2.5)
		local ids = HikeiNoticeHoji.kecchaku(j, 4)
		expect(#ids).toBe(2)
		expect(ids[1]).toBe(1)
		expect(ids[2]).toBe(2)
		expect(HikeiNoticeHoji.kazuOf(j)).toBe(0)
		expect(HikeiNoticeHoji.hojiChu(j, 1)).toBe(false)
		expect(j.suteta.Kecchaku).toBe(2)
		expect(HikeiNoticeHoji.kirokuOf(j, 4)).toBe(
			"Suteta:Kecchaku Shippai:238x48 t=3.0 riyu=Gyo/Takasa,Kaiwa | ima=0 saicho=4.0 Hatsudo:238x48 deta=1 suteta=Kigen:0,Afure:0,Kecchaku:2 yoryo=0 mikaiketsu=Jikan:0,Yoryo:0 mi=0 matome=0"
		)
		-- 保持が無ければ何もしない
		expect(#HikeiNoticeHoji.kecchaku(j, 5)).toBe(0)
		expect(j.suteta.Kecchaku).toBe(2)
		-- 捨てた知らせは、後から上限にも数えない
		expect(#HikeiNoticeHoji.kigenOf(j, 100, MAX)).toBe(0)
	end
)

test(
	"読ませる時間は見せていた間だけ減る。保持や測定で隠していた間は減らない",
	function()
		local yomu = Config.Hikei.NoticeTime
		-- 見せ始めてから 1.5 秒で隠す: 残り 2.5 秒
		local nokori = HikeiNoticeHoji.yomuNokoriOf(yomu, 10, 11.5)
		expect(nokori).toBe(2.5)
		-- 6 秒保持してから見せ直す（見せ始めた時刻 17.5）。保持の間は減らず、1 秒見せて残り 1.5 秒
		expect(HikeiNoticeHoji.yomuNokoriOf(nokori, 17.5, 18.5)).toBe(1.5)
		-- 一度も見せていない知らせは、保持の後でもまるごと残る
		expect(HikeiNoticeHoji.yomuNokoriOf(yomu, 30, 30)).toBe(yomu)
		-- 残りは 0 より減らない
		expect(HikeiNoticeHoji.yomuNokoriOf(nokori, 0, 100)).toBe(0)
	end
)

test(
	"種類別の表: 失敗・打ち消し・期限切れは重要（保持の秒で捨てない）、発動は緊急性が低い（保持の秒で捨てる）。優先順は 失敗 → 打ち消し → 期限切れ → 発動",
	function()
		-- 種類、重要か、優先順の番号
		local cases: { { any } } = {
			{ "Shippai", true, 1 },
			{ "Uchikeshi", true, 2 },
			{ "Kigengire", true, 3 },
			{ "Hatsudo", false, 4 },
		}
		for _, c in cases do
			expect(HikeiNoticeHoji.juyoOf(c[1])).toBe(c[2])
			expect(HikeiNoticeHoji.yusenOf(c[1])).toBe(c[3])
		end
		-- 知らせの種類（HikeiNotice.kinds）はぜんぶ表にある
		for _, kind in HikeiNotice.kinds do
			expect(HikeiNoticeHoji.SHURUI[kind] ~= nil).toBe(true)
			expect(table.find(HikeiNoticeHoji.YUSEN, kind) ~= nil).toBe(true)
		end
		expect(#HikeiNoticeHoji.YUSEN).toBe(#HikeiNotice.kinds)
		-- 表に無い種類は、落とさない側（重要）として扱う
		expect(HikeiNoticeHoji.juyoOf("Shiranai")).toBe(true)
		expect(HikeiNoticeHoji.yusenOf("Shiranai")).toBe(0)
	end
)

test(
	"重要な知らせは保持の秒で捨てない。目安の 8 秒を超えた保持を未解決（Jikan）に 1 回だけ数えて、保持を続ける。出せたら出し、数えた未解決は記録に残る",
	function()
		local j = HikeiNoticeHoji.new()
		HikeiNoticeHoji.hajimeru(j, 1, "Shippai", 213, 48, "Haba/Takasa,Kaiwa", 0)
		HikeiNoticeHoji.hajimeru(j, 2, "Hatsudo", 213, 48, "Haba/Takasa,Kaiwa", 1)
		expect(#HikeiNoticeHoji.mikaiketsuOf(j, MAX - 0.1, MAX)).toBe(0)
		-- 8 秒: 失敗は未解決の候補、捨てる側には入らない
		expect(#HikeiNoticeHoji.kigenOf(j, MAX, MAX)).toBe(0)
		local ids = HikeiNoticeHoji.mikaiketsuOf(j, MAX, MAX)
		expect(#ids).toBe(1)
		expect(ids[1]).toBe(1)
		expect(HikeiNoticeHoji.mikaiketsuNi(j, 1, MAX)).toBe(true)
		expect(HikeiNoticeHoji.mikaiketsuChu(j, 1)).toBe(true)
		expect(HikeiNoticeHoji.hojiChu(j, 1)).toBe(true)
		expect(HikeiNoticeHoji.mikaiketsuKazuOf(j)).toBe(1)
		-- 1 件につき 1 回だけ
		expect(#HikeiNoticeHoji.mikaiketsuOf(j, MAX + 5, MAX)).toBe(0)
		expect(HikeiNoticeHoji.mikaiketsuNi(j, 1, MAX + 5)).toBe(false)
		expect(j.mikaiketsu.Jikan).toBe(1)
		-- 9 秒: 発動は捨てる側、未解決には数えない
		expect(HikeiNoticeHoji.kigenOf(j, MAX + 1, MAX)[1]).toBe(2)
		expect(#HikeiNoticeHoji.mikaiketsuOf(j, MAX + 1, MAX)).toBe(0)
		HikeiNoticeHoji.suteru(j, 2, "Kigen", MAX + 1)
		expect(HikeiNoticeHoji.kirokuOf(j, 12)).toBe(
			"Suteta:Kigen Hatsudo:213x48 t=8.0 riyu=Haba/Takasa,Kaiwa | ima=1 saicho=12.0 Shippai:213x48 deta=0 suteta=Kigen:1,Afure:0,Kecchaku:0 yoryo=0 mikaiketsu=Jikan:1,Yoryo:0 mi=1 matome=0"
		)
		-- 14.5 秒で置き場所ができた: 出す。未解決に数えた 1 は残り、今の未解決は 0
		expect(HikeiNoticeHoji.dasu(j, 1, 14.5)).toBe(14.5)
		expect(HikeiNoticeHoji.mikaiketsuKazuOf(j)).toBe(0)
		expect(HikeiNoticeHoji.kirokuOf(j, 15)).toBe(
			"Deta Shippai:213x48 t=14.5 riyu=Haba/Takasa,Kaiwa | ima=0 saicho=14.5 Shippai:213x48 deta=1 suteta=Kigen:1,Afure:0,Kecchaku:0 yoryo=0 mikaiketsu=Jikan:1,Yoryo:0 mi=0 matome=0"
		)
	end
)

test(
	"590x465 で会話が 16 秒続く間（知らせは会話が始まって 1.5 秒後）の失敗の知らせ: 保持のまま 8 秒で未解決に数え、捨てない。会話が消えたら出す。同じ場面の発動の知らせは 8 秒で捨てる",
	function()
		local j = HikeiNoticeHoji.new()
		local shippai =
			HikeiNoticeHoji.kagiOf({ kind = "Shippai", userName = "Player1", gun = "Mikata", reason = "NoSlot" })
		HikeiNoticeHoji.hajimeru(j, 1, "Shippai", 213, 48, "Haba/Takasa,Kaiwa", 1.5, shippai)
		-- 会話の 2 本目に切り替わっても（8 秒）置き場所は無い。失敗は残る
		for _, now in { 2, 5, 8, 9.4 } do
			expect(#HikeiNoticeHoji.kigenOf(j, now, MAX)).toBe(0)
			expect(#HikeiNoticeHoji.mikaiketsuOf(j, now, MAX)).toBe(0)
		end
		expect(HikeiNoticeHoji.mikaiketsuOf(j, 9.5, MAX)[1]).toBe(1)
		HikeiNoticeHoji.mikaiketsuNi(j, 1, 9.5)
		expect(HikeiNoticeHoji.kirokuOf(j, 9.5)).toBe(
			"Mikaiketsu:Jikan Shippai:213x48 t=8.0 riyu=Haba/Takasa,Kaiwa | ima=1 saicho=8.0 Shippai:213x48 deta=0 suteta=Kigen:0,Afure:0,Kecchaku:0 yoryo=0 mikaiketsu=Jikan:1,Yoryo:0 mi=1 matome=0"
		)
		-- 会話が消えるまで（16 秒）保持は続き、表示枠が空いていれば次に出す知らせになる
		expect(HikeiNoticeHoji.hojiChu(j, 1)).toBe(true)
		expect(HikeiNoticeHoji.tsugiOf(j, 1)[1]).toBe(1)
		expect(#HikeiNoticeHoji.tsugiOf(j, 0)).toBe(0)
		expect(HikeiNoticeHoji.dasu(j, 1, 16)).toBe(14.5)
		expect(j.suteta.Kigen).toBe(nil)
		expect(j.mikaiketsu.Jikan).toBe(1)
		-- 同じ場面の発動（緊急性が低い）は、今までどおり 8 秒で捨てる
		HikeiNoticeHoji.hajimeru(j, 2, "Hatsudo", 213, 48, "Haba/Takasa,Kaiwa", 21.5)
		expect(HikeiNoticeHoji.kigenOf(j, 29.5, MAX)[1]).toBe(2)
		expect(#HikeiNoticeHoji.mikaiketsuOf(j, 29.5, MAX)).toBe(0)
	end
)

test(
	"同じ操作・同じ結果の重複だけを、保持している知らせへまとめる。種類・秘計・発動者・軍・失敗の理由のどれかが違えば別の知らせ。見えている知らせ（保持していない）へはまとめない",
	function()
		local function kagi(kind: string, hikei: string?, userName: string, gun: string, reason: string?): string
			return HikeiNoticeHoji.kagiOf({
				kind = kind,
				hikei = hikei,
				userName = userName,
				gun = gun,
				reason = reason,
			})
		end
		local moto = kagi("Shippai", "Hyoroko", "Player1", "Mikata", "Used")
		expect(kagi("Shippai", "Hyoroko", "Player1", "Mikata", "Used")).toBe(moto)
		-- 違う結果・違う操作は取り違えない
		expect(kagi("Shippai", "Hyoroko", "Player1", "Mikata", "NotReady") ~= moto).toBe(true)
		expect(kagi("Shippai", "Bakuhawana", "Player1", "Mikata", "Used") ~= moto).toBe(true)
		expect(kagi("Shippai", nil, "Player1", "Mikata", "NoSlot") ~= moto).toBe(true)
		expect(kagi("Hatsudo", "Hyoroko", "Player1", "Mikata", nil) ~= moto).toBe(true)
		expect(
			kagi("Kigengire", "Hyoroko", "Player1", "Mikata", nil)
				~= kagi("Uchikeshi", "Hyoroko", "Player1", "Mikata", nil)
		).toBe(true)
		expect(
			kagi("Hatsudo", "Hyoroko", "Player1", "Mikata", nil) ~= kagi("Hatsudo", "Hyoroko", "Player2", "Mikata", nil)
		).toBe(true)
		expect(kagi("Hatsudo", "Hyoroko", "Karma", "Mikata", nil) ~= kagi("Hatsudo", "Hyoroko", "Karma", "Teki", nil)).toBe(
			true
		)

		local j = HikeiNoticeHoji.new()
		expect(HikeiNoticeHoji.matomeOf(j, moto)).toBe(nil)
		HikeiNoticeHoji.hajimeru(j, 1, "Shippai", 213, 48, "Haba/Takasa,Kaiwa", 0, moto)
		HikeiNoticeHoji.hajimeru(
			j,
			2,
			"Shippai",
			213,
			48,
			"Haba/Takasa,Kaiwa",
			1,
			kagi("Shippai", "Hyoroko", "Player1", "Mikata", "NotReady")
		)
		-- 同じ鍵の 2 回目・3 回目は 1 へまとめ、保持は増えない。待った秒は最初の 1 件から数える
		expect(HikeiNoticeHoji.matomeOf(j, moto)).toBe(1)
		expect(HikeiNoticeHoji.matomeru(j, 1, 2)).toBe(true)
		expect(HikeiNoticeHoji.matomeru(j, 1, 3)).toBe(true)
		expect(HikeiNoticeHoji.kasaneOf(j, 1)).toBe(2)
		expect(HikeiNoticeHoji.kasaneOf(j, 2)).toBe(0)
		expect(HikeiNoticeHoji.kazuOf(j)).toBe(2)
		expect(HikeiNoticeHoji.jikanOf(j, 1, 3)).toBe(3)
		expect(HikeiNoticeHoji.kirokuOf(j, 3)).toBe(
			"Matome Shippai:213x48 t=3.0 riyu=Haba/Takasa,Kaiwa | ima=2 saicho=3.0 Shippai:213x48 deta=0 suteta=Kigen:0,Afure:0,Kecchaku:0 yoryo=0 mikaiketsu=Jikan:0,Yoryo:0 mi=0 matome=2"
		)
		-- 出した後（見えている知らせ）へはまとめない
		HikeiNoticeHoji.dasu(j, 1, 4)
		expect(HikeiNoticeHoji.matomeOf(j, moto)).toBe(nil)
		expect(HikeiNoticeHoji.matomeru(j, 1, 5)).toBe(false)
		-- 鍵の無い保持へはまとめない
		HikeiNoticeHoji.hajimeru(j, 3, "Shippai", 213, 48, "Haba/Takasa,Kaiwa", 5)
		expect(HikeiNoticeHoji.matomeOf(j, "")).toBe(nil)
	end
)

test(
	"保持の容量を超えたら 1 件を落とす。低い知らせ（発動）が先で、重要な知らせどうしは種類の優先順の後ろ（期限切れ → 打ち消し → 失敗）から、同じ種類なら古い順。重要な知らせを落としたら未解決（Yoryo）に数える",
	function()
		local j = HikeiNoticeHoji.new()
		HikeiNoticeHoji.hajimeru(j, 1, "Shippai", 213, 48, "Haba/Takasa,Kaiwa", 0)
		HikeiNoticeHoji.hajimeru(j, 2, "Hatsudo", 213, 48, "Haba/Takasa,Kaiwa", 1)
		HikeiNoticeHoji.hajimeru(j, 3, "Kigengire", 213, 48, "Haba/Takasa,Kaiwa", 2)
		HikeiNoticeHoji.hajimeru(j, 4, "Uchikeshi", 213, 48, "Haba/Takasa,Kaiwa", 3)
		-- 容量まで（4 件）は落とさない
		expect(HikeiNoticeHoji.afureOf(j, YORYO)).toBe(nil)
		-- 5 件目（失敗）: いちばん古い失敗（1）でなく、低い発動（2）を落とす。未解決には数えない
		HikeiNoticeHoji.hajimeru(j, 5, "Shippai", 213, 48, "Haba/Takasa,Kaiwa", 4)
		expect(HikeiNoticeHoji.afureOf(j, YORYO)).toBe(2)
		expect(HikeiNoticeHoji.suteru(j, 2, "Yoryo", 4)).toBe(true)
		expect(j.mikaiketsu.Yoryo).toBe(nil)
		expect(HikeiNoticeHoji.afureOf(j, YORYO)).toBe(nil)
		-- 6 件目（発動）: 重要な 4 件は残し、今来た発動（6）を落とす
		HikeiNoticeHoji.hajimeru(j, 6, "Hatsudo", 213, 48, "Haba/Takasa,Kaiwa", 5)
		expect(HikeiNoticeHoji.afureOf(j, YORYO)).toBe(6)
		HikeiNoticeHoji.suteru(j, 6, "Yoryo", 5)
		-- 7 件目（失敗）: 重要な知らせしか無い。期限切れ（3）を落とし、未解決に数える（古い失敗 1 は残る）
		HikeiNoticeHoji.hajimeru(j, 7, "Shippai", 213, 48, "Haba/Takasa,Kaiwa", 6)
		expect(HikeiNoticeHoji.afureOf(j, YORYO)).toBe(3)
		HikeiNoticeHoji.suteru(j, 3, "Yoryo", 6)
		expect(j.mikaiketsu.Yoryo).toBe(1)
		-- 8 件目（失敗）: 打ち消し（4）
		HikeiNoticeHoji.hajimeru(j, 8, "Shippai", 213, 48, "Haba/Takasa,Kaiwa", 7)
		expect(HikeiNoticeHoji.afureOf(j, YORYO)).toBe(4)
		HikeiNoticeHoji.suteru(j, 4, "Yoryo", 7)
		-- 9 件目（失敗）: 失敗どうしは古い順（1）
		HikeiNoticeHoji.hajimeru(j, 9, "Shippai", 213, 48, "Haba/Takasa,Kaiwa", 8)
		expect(HikeiNoticeHoji.afureOf(j, YORYO)).toBe(1)
		HikeiNoticeHoji.suteru(j, 1, "Yoryo", 8)
		expect(HikeiNoticeHoji.kazuOf(j)).toBe(YORYO)
		expect(j.mikaiketsu.Yoryo).toBe(3)
		expect(HikeiNoticeHoji.kirokuOf(j, 8)).toBe(
			"Suteta:Yoryo Shippai:213x48 t=8.0 riyu=Haba/Takasa,Kaiwa | ima=4 saicho=8.0 Shippai:213x48 deta=0 suteta=Kigen:0,Afure:0,Kecchaku:0 yoryo=5 mikaiketsu=Jikan:0,Yoryo:3 mi=0 matome=0"
		)
		-- 容量は超えた分だけ 1 件ずつ落とす（3 件に縮めるなら、いちばん古い失敗 5）
		expect(HikeiNoticeHoji.afureOf(j, 3)).toBe(5)
	end
)

test(
	"表示枠が空いたときに保持から出す順は、種類の優先順（失敗 → 打ち消し → 期限切れ → 発動）、同じ種類なら古い順。空いた件数まで",
	function()
		local j = HikeiNoticeHoji.new()
		HikeiNoticeHoji.hajimeru(j, 1, "Hatsudo", 213, 48, "Haba/Takasa,Kaiwa", 0)
		HikeiNoticeHoji.hajimeru(j, 2, "Kigengire", 213, 48, "Haba/Takasa,Kaiwa", 1)
		HikeiNoticeHoji.hajimeru(j, 3, "Shippai", 213, 48, "Haba/Takasa,Kaiwa", 2)
		HikeiNoticeHoji.hajimeru(j, 4, "Shippai", 213, 48, "Haba/Takasa,Kaiwa", 3)
		HikeiNoticeHoji.hajimeru(j, 5, "Uchikeshi", 213, 48, "Haba/Takasa,Kaiwa", 4)
		expect(table.concat(HikeiNoticeHoji.tsugiOf(j, 1), ",")).toBe("3")
		expect(table.concat(HikeiNoticeHoji.tsugiOf(j, 3), ",")).toBe("3,4,5")
		expect(table.concat(HikeiNoticeHoji.tsugiOf(j, 9), ",")).toBe("3,4,5,2,1")
		expect(#HikeiNoticeHoji.tsugiOf(j, 0)).toBe(0)
		expect(#HikeiNoticeHoji.tsugiOf(j, -1)).toBe(0)
		-- 出した知らせは候補から外れる
		HikeiNoticeHoji.dasu(j, 3, 5)
		expect(table.concat(HikeiNoticeHoji.tsugiOf(j, 2), ",")).toBe("4,5")
	end
)

test(
	"知らせ 1 件の記録: 受け取ってから見えるまでの秒・見えていた秒・置き場所・終わり方・未解決の理由・まとめた数・まだ有効か。新しい順に決まった件数だけ残す",
	function()
		expect(HikeiNoticeHoji.shiraseOf({
			id = 12,
			shurui = "Shippai",
			basho = "Moto",
			machi = 14.523,
			mikaiketsu = "Jikan",
			kasane = 2,
			yuko = true,
		})).toBe("12:Shippai basho=Moto machi=14.52 mk=Jikan matome=2 yuko=1")
		expect(HikeiNoticeHoji.shiraseOf({
			id = 12,
			shurui = "Shippai",
			basho = "Moto",
			machi = 14.523,
			yomi = 4.004,
			owari = "Kieta",
			mikaiketsu = "Jikan",
			kasane = 2,
			yuko = true,
		})).toBe("12:Shippai basho=Moto machi=14.52 yomi=4.00 owari=Kieta mk=Jikan matome=2 yuko=1")
		-- 1 回も見せずに捨てた知らせ
		local suteta = HikeiNoticeHoji.shiraseOf({
			id = 13,
			shurui = "Hatsudo",
			basho = "-",
			machi = 8.05,
			yomi = 0,
			owari = "Suteta:Kigen",
			mikaiketsu = "",
			kasane = 0,
			yuko = false,
		})
		expect(suteta).toBe("13:Hatsudo basho=- machi=8.05 yomi=0.00 owari=Suteta:Kigen mk=- matome=0 yuko=0")
		local kiroku: { string } = {}
		expect(HikeiNoticeHoji.shiraseTasu(kiroku, "a", 3)).toBe("a")
		expect(HikeiNoticeHoji.shiraseTasu(kiroku, "b", 3)).toBe("b | a")
		HikeiNoticeHoji.shiraseTasu(kiroku, "c", 3)
		expect(HikeiNoticeHoji.shiraseTasu(kiroku, "d", 3)).toBe("d | c | b")
		expect(#kiroku).toBe(3)
	end
)

test(
	"分類（仮）: 種類だけなら今までの決まりと同じ。本人の操作の結果と即時の危険は、発動でも重要で、種類の表より先",
	function()
		for _, shurui in HikeiNoticeHoji.YUSEN do
			local b = HikeiNoticeHoji.bunruiOf({ shurui = shurui })
			expect(b.juyo).toBe(HikeiNoticeHoji.juyoOf(shurui))
			expect(b.yusen).toBe(HikeiNoticeHoji.yusenOf(shurui))
			expect(b.riyu).toBe("Shurui")
		end
		-- 敵・味方の他人の発動は、今までどおり低い
		expect(HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki" }).juyo).toBe(false)
		expect(HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Mikata" }).juyo).toBe(false)
		-- 本人の操作の結果の発動は重要
		local sousa = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Honnin", sousaKekka = true })
		expect(sousa.juyo).toBe(true)
		expect(sousa.riyu).toBe("Sousa")
		-- 敵の発動でも即時の危険なら重要で、本人の操作の結果より先
		local kiken = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", kiken = true })
		expect(kiken.juyo).toBe(true)
		expect(kiken.riyu).toBe("Kiken")
		expect(kiken.yusen < sousa.yusen).toBe(true)
		-- どちらも、種類の表のいちばん先（失敗）より先。同じ理由の中は種類の順
		local shippai = HikeiNoticeHoji.bunruiOf({ shurui = "Shippai" })
		expect(sousa.yusen < shippai.yusen).toBe(true)
		local sousaShippai = HikeiNoticeHoji.bunruiOf({ shurui = "Shippai", dare = "Honnin" })
		expect(sousaShippai.riyu).toBe("Sousa")
		expect(sousaShippai.yusen < sousa.yusen).toBe(true)
		-- 本人の操作の結果でないと分かっている失敗は、種類の表のまま
		expect(HikeiNoticeHoji.bunruiOf({ shurui = "Shippai", dare = "Honnin", sousaKekka = false }).riyu).toBe(
			"Shurui"
		)
	end
)

-- #144 の PM判断 2026-11-15 11:45 の待ち列の決まり。分類の入力はここで手で作る（知らせの中身から作る実際の入口
-- HikeiNoticeBunrui.bunruiOf を通した検査は HikeiNoticeBunrui.spec.luau）
local function machiretsu(): (HikeiNoticeHoji.Jotai, { [string]: number })
	local j = HikeiNoticeHoji.new()
	local bunrui: { [string]: HikeiNoticeHoji.BunruiInput } = {
		-- 敵の発動（種類の表のまま。低い）
		Hikui = { shurui = "Hatsudo", dare = "Teki", sousaKekka = false, kiken = false },
		-- 本人が受けてもう終わった結果（大火計）
		Sumi = { shurui = "Hatsudo", dare = "Teki", uketa = "Owari" },
		-- 元データが無くて未確定
		Mikakutei = { shurui = "Hatsudo", dare = "Teki", mikakutei = true },
		-- 本人が受けて今も続いている結果（大喝の動揺）
		Ima = { shurui = "Hatsudo", dare = "Teki", uketa = "Tsuzuku" },
		-- 本人の操作の結果（発動・失敗）
		Sousa = { shurui = "Hatsudo", dare = "Honnin", sousaKekka = true },
		Shippai = { shurui = "Shippai", dare = "Honnin", sousaKekka = true },
	}
	local idOf: { [string]: number } = {}
	-- 受け取った順（id の小さい順）は、決まりの順と逆にしておく
	for id, name in { "Sousa", "Shippai", "Ima", "Mikakutei", "Sumi", "Hikui" } do
		idOf[name] = id
		local b = HikeiNoticeHoji.bunruiOf(bunrui[name])
		HikeiNoticeHoji.hajimeru(j, id, bunrui[name].shurui, 200, 48, "Waku", 0, nil, b)
	end
	return j, idOf
end

local function namaeOf(idOf: { [string]: number }, ids: { number }): string
	local namae: { string } = {}
	for _, id in ids do
		for name, each in idOf do
			if each == id then
				table.insert(namae, name)
			end
		end
	end
	return table.concat(namae, ">")
end

test(
	"待ち列の出す順: 対応が要る継続中の効果 → 本人の操作の結果 → 未確定 → 済んだ結果 → 低い知らせ（#144 の PM判断 2026-11-15 11:45）",
	function()
		local j, idOf = machiretsu()
		expect(namaeOf(idOf, HikeiNoticeHoji.tsugiOf(j, math.huge))).toBe("Ima>Shippai>Sousa>Mikakutei>Sumi>Hikui")
		-- 表示枠はタッチでは 1 件: 空いた 1 件へ出すのは継続中の効果
		expect(namaeOf(idOf, HikeiNoticeHoji.tsugiOf(j, Config.TouchControls.HikeiNoticeMax))).toBe("Ima")
	end
)

test(
	"容量を超えたら、低い知らせ → 済んだ結果 → 未確定 → 継続中の効果の順に落とし、本人の操作の結果は最後まで残す。継続中の効果は本人の操作の結果より先に落とす",
	function()
		local j, idOf = machiretsu()
		-- 6 件を容量（4 件）まで落とす: 低い知らせと済んだ結果
		local ochita: { number } = {}
		for _ = 1, 8 do
			local id = HikeiNoticeHoji.afureOf(j, YORYO)
			if not id then
				break
			end
			table.insert(ochita, id)
			HikeiNoticeHoji.suteru(j, id, "Yoryo", 1)
		end
		expect(namaeOf(idOf, ochita)).toBe("Hikui>Sumi")
		expect(HikeiNoticeHoji.kazuOf(j)).toBe(YORYO)
		-- それでも入らない（容量がもっと小さい）ときの続き: 未確定 → 継続中の効果 → 本人の操作の結果（発動 → 失敗）
		ochita = {}
		for _ = 1, 8 do
			local id = HikeiNoticeHoji.afureOf(j, 0)
			if not id then
				break
			end
			table.insert(ochita, id)
			HikeiNoticeHoji.suteru(j, id, "Yoryo", 1)
		end
		expect(namaeOf(idOf, ochita)).toBe("Mikakutei>Ima>Sousa>Shippai")
		-- 低い知らせ（重要でない）は未解決に数えず、重要な 5 件は数える（黙って捨てない）
		expect(j.mikaiketsu.Yoryo).toBe(5)
	end
)

test(
	"容量いっぱいの待ち列に本人の操作の結果が来ても、落ちるのは継続中の効果まで。本人の操作の結果だけで容量を超えたときは、古い発動から落とす",
	function()
		local j = HikeiNoticeHoji.new()
		local sousa = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Honnin", sousaKekka = true })
		local ima = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", uketa = "Tsuzuku" })
		HikeiNoticeHoji.hajimeru(j, 1, "Hatsudo", 200, 48, "Waku", 0, nil, ima)
		for id = 2, YORYO do
			HikeiNoticeHoji.hajimeru(j, id, "Hatsudo", 200, 48, "Waku", 0, nil, sousa)
		end
		expect(HikeiNoticeHoji.afureOf(j, YORYO)).toBe(nil)
		HikeiNoticeHoji.hajimeru(j, YORYO + 1, "Hatsudo", 200, 48, "Waku", 0, nil, sousa)
		expect(HikeiNoticeHoji.afureOf(j, YORYO)).toBe(1)
		HikeiNoticeHoji.suteru(j, 1, "Yoryo", 1)
		HikeiNoticeHoji.hajimeru(j, YORYO + 2, "Hatsudo", 200, 48, "Waku", 0, nil, sousa)
		expect(HikeiNoticeHoji.afureOf(j, YORYO)).toBe(2)
	end
)

test(
	"保持している間に効果が終わった知らせは、優先を下げる: 出す順は本人の操作の結果・未確定の後ろ、落とす順は低い知らせの次。重要のまま",
	function()
		local j, idOf = machiretsu()
		local mae = HikeiNoticeHoji.bunruiRiyuOf(j, idOf.Ima)
		expect(mae).toBe("UketaIma")
		local ato = HikeiNoticeHoji.sageru(j, idOf.Ima)
		expect(ato ~= nil).toBe(true)
		if ato then
			expect(ato.riyu).toBe("UketaSumi")
			expect(ato.juyo).toBe(true)
			-- 最初から済んだ結果だった知らせと同じ値
			local sumi = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", uketa = "Owari" })
			expect(ato.yusen).toBe(sumi.yusen)
			expect(ato.otosu).toBe(sumi.otosu)
		end
		expect(HikeiNoticeHoji.bunruiRiyuOf(j, idOf.Ima)).toBe("UketaSumi")
		expect(HikeiNoticeHoji.sageKazuOf(j)).toBe(1)
		-- 同じ優先どうしは古い順（Ima は id 3、Sumi は id 5）
		expect(namaeOf(idOf, HikeiNoticeHoji.tsugiOf(j, math.huge))).toBe("Shippai>Sousa>Mikakutei>Ima>Sumi>Hikui")
		local ochita: { number } = {}
		for _ = 1, 8 do
			local id = HikeiNoticeHoji.afureOf(j, 0)
			if not id then
				break
			end
			table.insert(ochita, id)
			HikeiNoticeHoji.suteru(j, id, "Yoryo", 1)
		end
		expect(namaeOf(idOf, ochita)).toBe("Hikui>Ima>Sumi>Mikakutei>Sousa>Shippai")
		-- 分類を付けて保持した数の記録（最初に付けた分類）は書き換えない
		expect(HikeiNoticeHoji.bunruiKirokuOf(j)).toBe("Kiken:0,UketaIma:1,Sousa:2,UketaSumi:1,Mikakutei:1,Shurui:1")
	end
)

test(
	"優先を下げるのは、保持している UketaIma だけ。もう下げた・ほかの分類・分類なし・出した後・無い知らせは何もしない",
	function()
		local j, idOf = machiretsu()
		expect(HikeiNoticeHoji.sageru(j, idOf.Sousa)).toBe(nil)
		expect(HikeiNoticeHoji.sageru(j, idOf.Sumi)).toBe(nil)
		expect(HikeiNoticeHoji.sageru(j, 99)).toBe(nil)
		HikeiNoticeHoji.hajimeru(j, 7, "Hatsudo", 200, 48, "Waku", 0)
		expect(HikeiNoticeHoji.sageru(j, 7)).toBe(nil)
		expect(HikeiNoticeHoji.sageru(j, idOf.Ima) ~= nil).toBe(true)
		expect(HikeiNoticeHoji.sageru(j, idOf.Ima)).toBe(nil)
		expect(HikeiNoticeHoji.sageKazuOf(j)).toBe(1)
		-- 保持から出した後は下げない（見えている知らせの分類は変えない）
		local k = HikeiNoticeHoji.new()
		local ima = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", uketa = "Tsuzuku" })
		HikeiNoticeHoji.hajimeru(k, 1, "Hatsudo", 200, 48, "Waku", 0, nil, ima)
		HikeiNoticeHoji.dasu(k, 1, 2)
		expect(HikeiNoticeHoji.sageru(k, 1)).toBe(nil)
		expect(HikeiNoticeHoji.bunruiRiyuOf(k, 1)).toBe("UketaIma")
		expect(HikeiNoticeHoji.sageKazuOf(k)).toBe(0)
	end
)

test(
	"効果が終わったと決めるのは、続いているのを 1 回でも確かめた後で、続いていないと確かめたときだけ。分からない間は決めない",
	function()
		-- 届いたばかりで、まだ続いている事実が見えていない（false）・分からない（nil）: 終わったことにしない
		local mita, owatta = HikeiNoticeHoji.owariOf(false, false)
		expect(mita).toBe(false)
		expect(owatta).toBe(false)
		mita, owatta = HikeiNoticeHoji.owariOf(false, nil)
		expect(mita).toBe(false)
		expect(owatta).toBe(false)
		-- 続いているのを確かめた
		mita, owatta = HikeiNoticeHoji.owariOf(false, true)
		expect(mita).toBe(true)
		expect(owatta).toBe(false)
		-- 確かめた後で分からなくなった（体が無い間）: 決めない。続いていないと確かめたら終わった
		mita, owatta = HikeiNoticeHoji.owariOf(true, nil)
		expect(mita).toBe(true)
		expect(owatta).toBe(false)
		mita, owatta = HikeiNoticeHoji.owariOf(true, false)
		expect(mita).toBe(true)
		expect(owatta).toBe(true)
	end
)

test("優先を下げる切り替えは既定 off（分類と同じく比較用）", function()
	expect(Config.TouchControls.HikeiNoticeKeizokuSage).toBe(false)
	expect(Config.TouchControls.HikeiNoticeBunrui).toBe(false)
	expect(HikeiNotice.shikenOf(nil, Config.TouchControls.HikeiNoticeKeizokuSage)).toBe(false)
	expect(HikeiNotice.SHIKEN_ATTRIBUTE.sage).toBe("HikeiNoticeKeizokuSage")
end)

-- #144 の PM判断 2026-11-15 13:45: 表示中の本人の操作の結果を低い知らせが押し出さない・新着も保持と同じ優先順で選ぶ
local function bunruiTachi(): { [string]: HikeiNoticeHoji.Bunrui }
	return {
		Kiken = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", kiken = true }),
		Ima = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", uketa = "Tsuzuku" }),
		Shippai = HikeiNoticeHoji.bunruiOf({ shurui = "Shippai", dare = "Honnin" }),
		Sousa = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Honnin", sousaKekka = true }),
		Mikakutei = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", mikakutei = true }),
		Sumi = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", uketa = "Owari" }),
		Kigengire = HikeiNoticeHoji.bunruiOf({ shurui = "Kigengire", dare = "Teki" }),
		Hikui = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki" }),
	}
end

test(
	"切り替え mamoru: 見えている本人の操作の結果は、後から届いた低い知らせ（期限切れ・敵の発動・未確定）にゆずらない。即時の危険と本人の新しい操作の結果にはゆずる",
	function()
		local b = bunruiTachi()
		for _, furui in { b.Shippai, b.Sousa } do
			-- 低い知らせは押し出さずに待つ
			expect(HikeiNoticeHoji.yuzuruOf(b.Kigengire, furui, true)).toBe(false)
			expect(HikeiNoticeHoji.yuzuruOf(b.Hikui, furui, true)).toBe(false)
			expect(HikeiNoticeHoji.yuzuruOf(b.Mikakutei, furui, true)).toBe(false)
			-- 受けた結果は今までどおりゆずらせない
			expect(HikeiNoticeHoji.yuzuruOf(b.Ima, furui, true)).toBe(false)
			expect(HikeiNoticeHoji.yuzuruOf(b.Sumi, furui, true)).toBe(false)
			-- 即時の危険と、本人の新しい操作の結果（古い失敗の後の発動も）は入れ替わる
			expect(HikeiNoticeHoji.yuzuruOf(b.Kiken, furui, true)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(b.Sousa, furui, true)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(b.Shippai, furui, true)).toBe(true)
		end
		-- 見えているのが本人の操作の結果でなければ、切り替えでも今までどおりゆずる
		for _, furui in { b.Kiken, b.Ima, b.Mikakutei, b.Sumi, b.Kigengire, b.Hikui } do
			for _, shin in b do
				expect(HikeiNoticeHoji.yuzuruOf(shin, furui, true)).toBe(true)
			end
		end
		-- 分類が付いていない（分類の切り替えが off）なら効かない
		expect(HikeiNoticeHoji.yuzuruOf(nil, b.Sousa, true)).toBe(true)
		expect(HikeiNoticeHoji.yuzuruOf(b.Hikui, nil, true)).toBe(true)
	end
)

test(
	"切り替え mamoru が off（省く・false）なら今までと同じ: 低い知らせは見えている本人の操作の結果を押し出す",
	function()
		local b = bunruiTachi()
		for _, furui in { b.Shippai, b.Sousa } do
			-- false を渡す
			expect(HikeiNoticeHoji.yuzuruOf(b.Kigengire, furui, false)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(b.Hikui, furui, false)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(b.Mikakutei, furui, false)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(b.Kiken, furui, false)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(b.Sousa, furui, false)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(b.Ima, furui, false)).toBe(false)
			expect(HikeiNoticeHoji.yuzuruOf(b.Sumi, furui, false)).toBe(false)
			-- 省く（今までの呼び方）
			expect(HikeiNoticeHoji.yuzuruOf(b.Kigengire, furui)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(b.Hikui, furui)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(b.Mikakutei, furui)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(b.Kiken, furui)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(b.Sousa, furui)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(b.Ima, furui)).toBe(false)
			expect(HikeiNoticeHoji.yuzuruOf(b.Sumi, furui)).toBe(false)
		end
		expect(Config.TouchControls.HikeiNoticeSousaMamoru).toBe(false)
		expect(Config.TouchControls.HikeiNoticeYusenJun).toBe(false)
		expect(HikeiNotice.SHIKEN_ATTRIBUTE.mamoru).toBe("HikeiNoticeSousaMamoru")
		expect(HikeiNotice.SHIKEN_ATTRIBUTE.jun).toBe("HikeiNoticeYusenJun")
	end
)

test(
	"切り替え jun: 保持している継続中の結果（UketaIma）は、後から届いた低い知らせより先に選ぶ。同じ優先は古い順",
	function()
		local b = bunruiTachi()
		local j = HikeiNoticeHoji.new()
		HikeiNoticeHoji.hajimeru(j, 3, "Hatsudo", 200, 48, "Waku", 0, nil, b.Ima)
		local hikui: HikeiNoticeHoji.Shin = { id = 4, shurui = "Kigengire", bunrui = b.Kigengire }
		expect(HikeiNoticeHoji.junOf(j, { hikui }, 1)[1]).toBe(3)
		expect(table.concat(HikeiNoticeHoji.junOf(j, { hikui }, math.huge), ">")).toBe("3>4")
		expect(HikeiNoticeHoji.sakiAriOf(j, hikui)).toBe(true)
		-- 新しく届いた知らせのほうが優先が高ければ、新しい知らせが先（保持が後ろ）
		local sousa: HikeiNoticeHoji.Shin = { id = 5, shurui = "Shippai", bunrui = b.Shippai }
		local k = HikeiNoticeHoji.new()
		HikeiNoticeHoji.hajimeru(k, 2, "Hatsudo", 200, 48, "Waku", 0, nil, b.Hikui)
		expect(table.concat(HikeiNoticeHoji.junOf(k, { sousa }, math.huge), ">")).toBe("5>2")
		expect(HikeiNoticeHoji.sakiAriOf(k, sousa)).toBe(false)
		-- 同じ優先は古い順（保持している 2 が、後から届いた 6 より先）
		local onaji: HikeiNoticeHoji.Shin = { id = 6, shurui = "Hatsudo", bunrui = b.Hikui }
		expect(table.concat(HikeiNoticeHoji.junOf(k, { onaji }, math.huge), ">")).toBe("2>6")
		expect(HikeiNoticeHoji.sakiAriOf(k, onaji)).toBe(true)
		-- 新しく届いた知らせどうしも同じ順
		expect(table.concat(HikeiNoticeHoji.junOf(k, { onaji, sousa }, math.huge), ">")).toBe("5>2>6")
		-- 保持が無ければ、待つ相手はいない
		expect(HikeiNoticeHoji.sakiAriOf(HikeiNoticeHoji.new(), hikui)).toBe(false)
		expect(table.concat(HikeiNoticeHoji.junOf(HikeiNoticeHoji.new(), { hikui }, 1), ">")).toBe("4")
	end
)

test(
	"切り替え jun: 置けなかった先頭の知らせはとばして、次の知らせを選ぶ（置けない知らせが枠を占有しない）",
	function()
		local b = bunruiTachi()
		local j = HikeiNoticeHoji.new()
		HikeiNoticeHoji.hajimeru(j, 1, "Hatsudo", 200, 48, "Fuda", 0, nil, b.Ima)
		HikeiNoticeHoji.hajimeru(j, 2, "Shippai", 200, 48, "Fuda", 0, nil, b.Shippai)
		local hikui: HikeiNoticeHoji.Shin = { id = 3, shurui = "Hatsudo", bunrui = b.Hikui }
		-- 空いた枠 1 件を、置けるまで順に試す
		local tameshita: { [number]: boolean } = {}
		local jun: { number } = {}
		for _ = 1, 4 do
			local id = HikeiNoticeHoji.junOf(j, { hikui }, 1, tameshita)[1]
			if not id then
				break
			end
			table.insert(jun, id)
			tameshita[id] = true
		end
		expect(table.concat(jun, ">")).toBe("1>2>3")
		-- 先頭 2 件が置けなければ、新しく届いた低い知らせが枠を使う
		expect(HikeiNoticeHoji.junOf(j, { hikui }, 1, { [1] = true, [2] = true })[1]).toBe(3)
		-- とばした知らせは保持のまま残る（捨てない）
		expect(HikeiNoticeHoji.hojiChu(j, 1)).toBe(true)
		expect(HikeiNoticeHoji.kazuOf(j)).toBe(2)
	end
)

test(
	"切り替え jun: 継続中の効果が終わって下げた知らせ（UketaSumi）は、下げた後の順で選ぶ（本人の操作の結果の後ろ、低い知らせの前）",
	function()
		local b = bunruiTachi()
		local j = HikeiNoticeHoji.new()
		HikeiNoticeHoji.hajimeru(j, 1, "Hatsudo", 200, 48, "Waku", 0, nil, b.Ima)
		local sousa: HikeiNoticeHoji.Shin = { id = 2, shurui = "Hatsudo", bunrui = b.Sousa }
		local hikui: HikeiNoticeHoji.Shin = { id = 3, shurui = "Kigengire", bunrui = b.Kigengire }
		-- 続いている間は先頭
		expect(table.concat(HikeiNoticeHoji.junOf(j, { sousa, hikui }, math.huge), ">")).toBe("1>2>3")
		expect(HikeiNoticeHoji.sakiAriOf(j, sousa)).toBe(true)
		-- 終わって下げた後は、本人の操作の結果が先、低い知らせよりは先のまま
		expect(HikeiNoticeHoji.sageru(j, 1) ~= nil).toBe(true)
		expect(table.concat(HikeiNoticeHoji.junOf(j, { sousa, hikui }, math.huge), ">")).toBe("2>1>3")
		expect(HikeiNoticeHoji.sakiAriOf(j, sousa)).toBe(false)
		expect(HikeiNoticeHoji.sakiAriOf(j, hikui)).toBe(true)
	end
)

test(
	"切り替え jun: 新しく届いた知らせが無ければ tsugiOf と同じ。分類が無い知らせは種類の表の順で比べる",
	function()
		local j = machiretsu()
		local moto = HikeiNoticeHoji.tsugiOf(j, math.huge)
		expect(table.concat(HikeiNoticeHoji.junOf(j, {}, math.huge), ">")).toBe(table.concat(moto, ">"))
		expect(table.concat(HikeiNoticeHoji.junOf(j, {}, 2), ">")).toBe(
			table.concat(HikeiNoticeHoji.tsugiOf(j, 2), ">")
		)
		-- 分類なし（分類の切り替えが off）: 失敗 → 打ち消し → 期限切れ → 発動、同じ種類は古い順
		local k = HikeiNoticeHoji.new()
		HikeiNoticeHoji.hajimeru(k, 1, "Hatsudo", 200, 48, "Waku", 0)
		HikeiNoticeHoji.hajimeru(k, 2, "Kigengire", 200, 48, "Waku", 0)
		local shin: { HikeiNoticeHoji.Shin } = { { id = 3, shurui = "Shippai" }, { id = 4, shurui = "Hatsudo" } }
		expect(table.concat(HikeiNoticeHoji.junOf(k, shin, math.huge), ">")).toBe("3>2>1>4")
		expect(HikeiNoticeHoji.sakiAriOf(k, shin[1])).toBe(false)
		expect(HikeiNoticeHoji.sakiAriOf(k, shin[2])).toBe(true)
	end
)

test(
	"切り替え keizoku: 見えている続いている結果（UketaIma）は、効果が続いている間だけ、低い知らせにゆずらない。ゆずるのは即時の危険・新しく受けた続いている結果・本人の操作の結果",
	function()
		local ima = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", uketa = "Tsuzuku" })
		local sumi = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", uketa = "Owari" })
		local kiken = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", kiken = true })
		local sousa = HikeiNoticeHoji.bunruiOf({ shurui = "Shippai", dare = "Honnin", sousaKekka = true })
		local mikakutei = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", mikakutei = true })
		local kigen =
			HikeiNoticeHoji.bunruiOf({ shurui = "Kigengire", dare = "Teki", sousaKekka = false, kiken = false })
		local hikui = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", sousaKekka = false, kiken = false })
		expect(ima.riyu).toBe("UketaIma")
		expect(kigen.riyu).toBe("Shurui")
		for _, mamoru in { false, true } do
			-- 続いている間: 低い知らせ（期限切れ・敵の発動・未確定・受けて終わった結果）は待つ
			expect(HikeiNoticeHoji.yuzuruOf(kigen, ima, mamoru, true)).toBe(false)
			expect(HikeiNoticeHoji.yuzuruOf(hikui, ima, mamoru, true)).toBe(false)
			expect(HikeiNoticeHoji.yuzuruOf(mikakutei, ima, mamoru, true)).toBe(false)
			expect(HikeiNoticeHoji.yuzuruOf(sumi, ima, mamoru, true)).toBe(false)
			-- 即時の危険・新しく受けた続いている結果・本人の操作の結果にはゆずる（本人の操作の結果を待たせない）
			expect(HikeiNoticeHoji.yuzuruOf(kiken, ima, mamoru, true)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(ima, ima, mamoru, true)).toBe(true)
			expect(HikeiNoticeHoji.yuzuruOf(sousa, ima, mamoru, true)).toBe(true)
			-- 効果が終わった・分からない・切り替えが off（tsuzuku が false・nil）なら、今までどおりゆずる（予約枠を作らない）
			for _, shin in { kigen, hikui, mikakutei, sumi, kiken, ima, sousa } do
				expect(HikeiNoticeHoji.yuzuruOf(shin, ima, mamoru, false)).toBe(true)
				expect(HikeiNoticeHoji.yuzuruOf(shin, ima, mamoru)).toBe(true)
			end
			-- 見えているのが続いている結果でなければ、tsuzuku を渡しても今までと同じ（本人の操作の結果は mamoru の決まり）
			for _, furui in { sumi, sousa, kigen, mikakutei, kiken } do
				for _, shin in { kigen, hikui, mikakutei, sumi, kiken, ima, sousa } do
					expect(HikeiNoticeHoji.yuzuruOf(shin, furui, mamoru, true)).toBe(
						HikeiNoticeHoji.yuzuruOf(shin, furui, mamoru)
					)
				end
			end
		end
		-- 分類が無い（分類の切り替えが off）なら、いつもゆずる
		expect(HikeiNoticeHoji.yuzuruOf(nil, ima, false, true)).toBe(true)
		expect(HikeiNoticeHoji.yuzuruOf(kigen, nil, false, true)).toBe(true)
	end
)

test(
	"切り替え keizoku: 守るのは、切り替えが入っていて、効果が今も続いていると確かめられた間だけ（分からない・終わった・off は守らない）",
	function()
		expect(Config.TouchControls.HikeiNoticeKeizokuMamoru).toBe(false)
		expect(HikeiNoticeHoji.tsuzukuOf(true, true)).toBe(true)
		expect(HikeiNoticeHoji.tsuzukuOf(true, false)).toBe(false)
		expect(HikeiNoticeHoji.tsuzukuOf(true, nil)).toBe(false)
		expect(HikeiNoticeHoji.tsuzukuOf(false, true)).toBe(false)
		-- 効果が終わった後の待っている知らせは、既決どおり優先を下げる（sageru。守る決まりと別）
		local j = HikeiNoticeHoji.new()
		local ima = HikeiNoticeHoji.bunruiOf({ shurui = "Hatsudo", dare = "Teki", uketa = "Tsuzuku" })
		HikeiNoticeHoji.hajimeru(j, 1, "Hatsudo", 200, 48, "Waku", 0, nil, ima)
		local ato = HikeiNoticeHoji.sageru(j, 1)
		expect(ato ~= nil and ato.riyu == "UketaSumi").toBe(true)
		-- 下げた後の分類は、tsuzuku を渡しても守らない
		local kigen =
			HikeiNoticeHoji.bunruiOf({ shurui = "Kigengire", dare = "Teki", sousaKekka = false, kiken = false })
		expect(HikeiNoticeHoji.yuzuruOf(kigen, ato, false, true)).toBe(true)
	end
)

test(
	"切り替え tanbun: 短い文を試すのは、固定札に掛かって全文が保持になる本人の失敗だけ。表示枠の空き待ち・ほかの理由・見えている知らせ・もう試した知らせには使わない",
	function()
		expect(Config.TouchControls.HikeiNoticeShippaiTanbun).toBe(false)
		local function input(kae: { [string]: any }?): HikeiNoticeHoji.TanbunInput
			local i: HikeiNoticeHoji.TanbunInput = {
				on = true,
				shurui = "Shippai",
				riyu = "KoteiFuda/KaiwaNashi",
				ari = true,
				chu = false,
				ng = false,
				mieru = false,
			}
			for k, v in kae or {} do
				(i :: any)[k] = v
			end
			return i
		end
		expect(HikeiNoticeHoji.tanbunNiOf(input())).toBe(true)
		expect(HikeiNoticeHoji.tanbunNiOf(input({ riyu = "Haba,KoteiFuda/Takasa" }))).toBe(true)
		-- 切り替えが off・失敗でない・短い文が無い
		expect(HikeiNoticeHoji.tanbunNiOf(input({ on = false }))).toBe(false)
		expect(HikeiNoticeHoji.tanbunNiOf(input({ shurui = "Kigengire" }))).toBe(false)
		expect(HikeiNoticeHoji.tanbunNiOf(input({ shurui = "Hatsudo" }))).toBe(false)
		expect(HikeiNoticeHoji.tanbunNiOf(input({ ari = false }))).toBe(false)
		-- もう短い文にしている・短い文でも置けなかった・見えている（見えている知らせの文は替えない）
		expect(HikeiNoticeHoji.tanbunNiOf(input({ chu = true }))).toBe(false)
		expect(HikeiNoticeHoji.tanbunNiOf(input({ ng = true }))).toBe(false)
		expect(HikeiNoticeHoji.tanbunNiOf(input({ mieru = true }))).toBe(false)
		-- 表示枠の空き待ち・固定札でない理由の保持
		expect(HikeiNoticeHoji.tanbunNiOf(input({ riyu = "Waku" }))).toBe(false)
		expect(HikeiNoticeHoji.tanbunNiOf(input({ riyu = "Jun" }))).toBe(false)
		expect(HikeiNoticeHoji.tanbunNiOf(input({ riyu = "Haba/Takasa,Kaiwa" }))).toBe(false)
	end
)

test(
	"知らせの記録: 短い文で見せた知らせだけ、末尾に tb=短い文で見えていた秒 が付く。付かない知らせの文字は今までと同じ",
	function()
		local moto: HikeiNoticeHoji.Shirase = {
			id = 7,
			shurui = "Shippai",
			basho = "Moto",
			machi = 0.02,
			yomi = 4.3,
			owari = "Kieta",
			mikaiketsu = "",
			kasane = 0,
			yuko = true,
			sousa = 3,
			bunrui = "Sousa",
		}
		local nashi = HikeiNoticeHoji.shiraseOf(moto)
		expect(nashi).toBe("7:Shippai basho=Moto machi=0.02 yomi=4.30 owari=Kieta mk=- matome=0 yuko=1 op=3 bn=Sousa")
		local ari = table.clone(moto)
		ari.tanbun = 4.3
		expect(HikeiNoticeHoji.shiraseOf(ari)).toBe(nashi .. " tb=4.30")
	end
)
