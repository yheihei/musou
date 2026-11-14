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
