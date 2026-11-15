--!strict
local Config = require("./Config")
local HikeiNoticeKoma = require("./HikeiNoticeKoma")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 480x410 の実測の範囲（#144 の DEV 2026-11-15 13:25。別々の場面の値）: 2 行の知らせ 204,35 173x60、固定札 197,94 171x42
-- （知らせの下端 95 と 1px 重なる）と、入場で 1 回記録された 197,36、会話の枠 10,91 360x119
local SHIRASE: HikeiNoticeKoma.Rect = { x = 204, y = 35, width = 173, height = 60 }
local FUDA: HikeiNoticeKoma.Rect = { x = 197, y = 94, width = 171, height = 42 }
local FUDA_UE: HikeiNoticeKoma.Rect = { x = 197, y = 36, width = 171, height = 42 }
local KAIWA: HikeiNoticeKoma.Rect = { x = 10, y = 91, width = 360, height = 119 }

local function ken(
	id: number,
	miseteiru: boolean,
	deteiru: boolean,
	gaso: boolean,
	utsushi: HikeiNoticeKoma.Rect?
): HikeiNoticeKoma.Ken
	return {
		id = id,
		shurui = "Shippai",
		miseteiru = miseteiru,
		deteiru = deteiru,
		gaso = gaso,
		hani = SHIRASE,
		utsushi = utsushi,
	}
end

test(
	"重なりは 0.5px 以上（辺が接するだけは数えない）。実測の知らせと固定札は 1px 重なる",
	function()
		-- 知らせの下端 95 と固定札の上端 94
		expect(HikeiNoticeKoma.kasanaruOf(SHIRASE, FUDA)).toBe(true)
		expect(HikeiNoticeKoma.kasanaruOf(SHIRASE, { x = 197, y = 95, width = 171, height = 42 })).toBe(false)
		expect(HikeiNoticeKoma.kasanaruOf(SHIRASE, { x = 197, y = 94.6, width = 171, height = 42 })).toBe(false)
		expect(HikeiNoticeKoma.kasanaruOf(SHIRASE, FUDA_UE)).toBe(true)
		expect(HikeiNoticeKoma.kasanaruOf(SHIRASE, KAIWA)).toBe(true)
	end
)

test(
	"透明で測っているだけのコマは hakari、見せていないのに画素が出ていたコマは saki。保持に入るときに直前のコマを残す",
	function()
		local j = HikeiNoticeKoma.new()
		expect(HikeiNoticeKoma.kirokuOf(j)).toBe("fuda=0 kaiwa=0 saki=0 hakari=0 nyujo=F0,K0 hoji=0/0")
		-- 画面に出ているが全部透明（置いて測っている）: 2 コマ
		expect(HikeiNoticeKoma.kazoeru(j, { ken(1, false, true, false) }, FUDA_UE, {})).toBe(true)
		HikeiNoticeKoma.kazoeru(j, { ken(1, false, true, false) }, FUDA_UE, {})
		expect(j.saigo).toBe("1:Shippai mieta=0 fuda=0 kaiwa=0 nyujo=F0,K0 saisho=? utsushi=0 saki=0 hakari=2")
		HikeiNoticeKoma.hojiNi(j, 1, "Shippai")
		expect(j.saigoHojiMae).toBe("1:Shippai mieta=0 saki=0 hakari=2")
		expect(HikeiNoticeKoma.kirokuOf(j)).toBe("fuda=0 kaiwa=0 saki=0 hakari=2 nyujo=F0,K0 hoji=0/1")
		-- 保持の間（画面に出ていない）は数えない
		expect(HikeiNoticeKoma.kazoeru(j, { ken(1, false, false, false) }, FUDA_UE, {})).toBe(false)
		-- 別の知らせ: 見せていないのに画素が 1 コマ出て（固定札に重なって）から保持
		HikeiNoticeKoma.kazoeru(j, { ken(2, false, true, true) }, FUDA_UE, {})
		expect(j.saigo).toBe("2:Shippai mieta=1 fuda=1 kaiwa=0 nyujo=F1,K0 saisho=F utsushi=0 saki=1 hakari=0")
		HikeiNoticeKoma.hojiNi(j, 2, "Shippai")
		expect(j.saigoHojiMae).toBe("2:Shippai mieta=1 saki=1 hakari=0")
		expect(HikeiNoticeKoma.kirokuOf(j)).toBe("fuda=1 kaiwa=0 saki=1 hakari=2 nyujo=F1,K0 hoji=1/2")
		-- 直前のコマは保持のたびに数え直す
		HikeiNoticeKoma.hojiNi(j, 2, "Shippai")
		expect(j.saigoHojiMae).toBe("2:Shippai mieta=0 saki=0 hakari=0")
		expect(HikeiNoticeKoma.kirokuOf(j)).toBe("fuda=1 kaiwa=0 saki=1 hakari=2 nyujo=F1,K0 hoji=1/3")
	end
)

test(
	"入場: 初めて見えたコマの重なり（saisho）と、そのコマから続けて重なっていたコマ（nyujo）。重なりが切れた後の重なりは nyujo に入れない",
	function()
		local j = HikeiNoticeKoma.new()
		-- 初めて見えたコマから 2 コマ固定札に重なり、3 コマ目に固定札が下がる
		expect(HikeiNoticeKoma.kazoeru(j, { ken(1, true, true, true) }, FUDA_UE, {})).toBe(true)
		expect(HikeiNoticeKoma.kazoeru(j, { ken(1, true, true, true) }, FUDA_UE, {})).toBe(true)
		-- 重ならずに見えているだけのコマでは、記録は変わらない
		expect(HikeiNoticeKoma.kazoeru(j, { ken(1, true, true, true) }, nil, {})).toBe(false)
		-- 後から会話の枠が入ってきて 1 コマ重なる
		expect(HikeiNoticeKoma.kazoeru(j, { ken(1, true, true, true) }, nil, { KAIWA })).toBe(true)
		-- また固定札に 1 コマ重なる（入場の続きではない）
		HikeiNoticeKoma.kazoeru(j, { ken(1, true, true, true) }, FUDA_UE, {})
		expect(j.saigo).toBe("1:Shippai mieta=5 fuda=3 kaiwa=1 nyujo=F2,K0 saisho=F utsushi=0 saki=0 hakari=0")
		expect(HikeiNoticeKoma.kirokuOf(j)).toBe("fuda=3 kaiwa=1 saki=0 hakari=0 nyujo=F1,K0 hoji=0/0")
		-- 重ならずに初めて見えた知らせ
		HikeiNoticeKoma.kazoeru(j, { ken(2, true, true, true) }, nil, {})
		expect(j.saigo).toBe("2:Shippai mieta=1 fuda=0 kaiwa=0 nyujo=F0,K0 saisho=- utsushi=0 saki=0 hakari=0")
		-- 固定札と会話の枠の両方に重なって初めて見えた知らせ
		HikeiNoticeKoma.kazoeru(j, { ken(3, true, true, true) }, FUDA_UE, { KAIWA })
		expect(j.saigo).toBe("3:Shippai mieta=1 fuda=1 kaiwa=1 nyujo=F1,K1 saisho=FK utsushi=0 saki=0 hakari=0")
		expect(HikeiNoticeKoma.kirokuOf(j)).toBe("fuda=4 kaiwa=2 saki=0 hakari=0 nyujo=F2,K1 hoji=0/0")
	end
)

test(
	"見えている知らせの上に固定札が出た入場: 本物を透明にして測る間の写しも、見えているコマと重なりに数える（控えの mieru では漏れる）",
	function()
		local j = HikeiNoticeKoma.new()
		-- 見えている 3 コマ（重なりなし）
		for _ = 1, 3 do
			HikeiNoticeKoma.kazoeru(j, { ken(1, true, true, true) }, nil, {})
		end
		-- 固定札が出て、本物は透明で測り直し（mieru は false）、写しが元の場所に 2 コマ出ている
		HikeiNoticeKoma.kazoeru(j, { ken(1, false, true, false, SHIRASE) }, FUDA_UE, {})
		HikeiNoticeKoma.kazoeru(j, { ken(1, false, true, false, SHIRASE) }, FUDA_UE, {})
		expect(j.saigo).toBe("1:Shippai mieta=5 fuda=2 kaiwa=0 nyujo=F0,K0 saisho=- utsushi=2 saki=0 hakari=2")
		HikeiNoticeKoma.hojiNi(j, 1, "Shippai")
		-- 見せてから保持へ回った知らせは mieta が付く（saki は 0。先出しではない）
		expect(j.saigoHojiMae).toBe("1:Shippai mieta=5 saki=0 hakari=2")
		expect(HikeiNoticeKoma.kirokuOf(j)).toBe("fuda=2 kaiwa=0 saki=0 hakari=2 nyujo=F0,K0 hoji=0/1")
		-- 表示枠をゆずって隠した知らせ（本物は画面に出ていない）も、写しが出ている間は見えている
		HikeiNoticeKoma.kazoeru(j, { ken(4, false, false, false, SHIRASE) }, nil, { KAIWA })
		expect(j.saigo).toBe("4:Shippai mieta=1 fuda=0 kaiwa=1 nyujo=F0,K1 saisho=K utsushi=1 saki=0 hakari=0")
	end
)

test("消えた知らせは最後の記録を残して忘れる。同時の 2 件は別々に数える", function()
	local j = HikeiNoticeKoma.new()
	HikeiNoticeKoma.kazoeru(j, { ken(1, true, true, true), ken(2, false, true, false) }, FUDA_UE, {})
	expect(HikeiNoticeKoma.kirokuOf(j)).toBe("fuda=1 kaiwa=0 saki=0 hakari=1 nyujo=F1,K0 hoji=0/0")
	HikeiNoticeKoma.kazoeru(j, { ken(1, true, true, true), ken(2, false, false, false) }, nil, {})
	HikeiNoticeKoma.owaru(j, 1)
	expect(j.saigo).toBe("1:Shippai mieta=2 fuda=1 kaiwa=0 nyujo=F1,K0 saisho=F utsushi=0 saki=0 hakari=0")
	expect(j.ken[1]).toBe(nil)
	expect(j.ken[2] ~= nil).toBe(true)
	HikeiNoticeKoma.owaru(j, 9)
	expect(HikeiNoticeKoma.kazoeru(j, {}, FUDA_UE, { KAIWA })).toBe(false)
end)

test(
	"コマ単位の見張りを動かすのは比較・診断の間だけ: 決め打ちの on・off が先、自動は既定か比較中。既定は off",
	function()
		expect(Config.TouchControls.HikeiNoticeKomaShindan).toBe(false)
		local kitei = Config.TouchControls.HikeiNoticeKomaShindan
		-- 全部既定: 動かさない
		expect(HikeiNoticeKoma.shindanOf(nil, kitei, false)).toBe(false)
		-- 比較用の切り替えのどれかが既定と違う間は動かす
		expect(HikeiNoticeKoma.shindanOf(nil, kitei, true)).toBe(true)
		-- 診断の決め打ち: on は比較していなくても動かす、off は比較中でも動かさない
		expect(HikeiNoticeKoma.shindanOf("On", kitei, false)).toBe(true)
		expect(HikeiNoticeKoma.shindanOf("Off", kitei, true)).toBe(false)
		expect(HikeiNoticeKoma.shindanOf("Off", true, true)).toBe(false)
		-- 既定を on にすれば、自動でいつも動かす
		expect(HikeiNoticeKoma.shindanOf(nil, true, false)).toBe(true)
		expect(HikeiNoticeKoma.shindanOf("nani", false, false)).toBe(false)
	end
)
