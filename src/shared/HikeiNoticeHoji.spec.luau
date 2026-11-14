--!strict
local Config = require("./Config")
local HikeiNoticeHoji = require("./HikeiNoticeHoji")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local MAX = Config.TouchControls.HikeiNoticeHojiMax

test("保持の上限は仮の 8 秒で、知らせを出しておく秒数（4 秒）より長い", function()
	expect(MAX).toBe(8)
	expect(MAX > Config.Hikei.NoticeTime).toBe(true)
end)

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
			"Hoji Shippai:213x48 t=2.5 riyu=Haba/Takasa,Kaiwa | ima=1 saicho=2.5 Shippai:213x48 deta=0 suteta=Kigen:0,Afure:0,Kecchaku:0"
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
			"Deta Shippai:213x60 t=3.0 riyu=Gyo/Takasa,Kaiwa | ima=0 saicho=3.0 Shippai:213x60 deta=1 suteta=Kigen:0,Afure:0,Kecchaku:0"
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
			"Deta Hatsudo:260x48 t=1.0 riyu=Midashi/Takasa,Kaiwa | ima=0 saicho=5.0 Shippai:213x60 deta=3 suteta=Kigen:0,Afure:0,Kecchaku:0"
		)
	end
)

test(
	"保持は上限の秒で打ち切り、捨てた知らせを理由ごとに数える（無期限に後回しにしない）。新しい知らせに押し出された知らせも数える",
	function()
		local j = HikeiNoticeHoji.new()
		HikeiNoticeHoji.hajimeru(j, 1, "Kigengire", 238, 48, "Haba/Takasa,Kaiwa", 0)
		HikeiNoticeHoji.hajimeru(j, 2, "Shippai", 238, 48, "Haba/Sumi", 3)
		expect(#HikeiNoticeHoji.kigenOf(j, MAX - 0.1, MAX)).toBe(0)
		-- 上限に達したのは 1 だけ
		local ids = HikeiNoticeHoji.kigenOf(j, MAX, MAX)
		expect(#ids).toBe(1)
		expect(ids[1]).toBe(1)
		expect(HikeiNoticeHoji.suteru(j, 1, "Kigen", MAX)).toBe(true)
		expect(HikeiNoticeHoji.kazuOf(j)).toBe(1)
		expect(HikeiNoticeHoji.kirokuOf(j, MAX)).toBe(
			"Suteta:Kigen Kigengire:238x48 t=8.0 riyu=Haba/Takasa,Kaiwa | ima=1 saicho=8.0 Kigengire:238x48 deta=0 suteta=Kigen:1,Afure:0,Kecchaku:0"
		)
		-- 捨てた知らせは、もう上限に数えない
		expect(#HikeiNoticeHoji.kigenOf(j, MAX + 1, MAX)).toBe(0)
		expect(HikeiNoticeHoji.suteru(j, 1, "Kigen", MAX + 1)).toBe(false)
		-- 並びの上限で新しい知らせに押し出された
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
			"Suteta:Kecchaku Shippai:238x48 t=3.0 riyu=Gyo/Takasa,Kaiwa | ima=0 saicho=4.0 Hatsudo:238x48 deta=1 suteta=Kigen:0,Afure:0,Kecchaku:2"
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
