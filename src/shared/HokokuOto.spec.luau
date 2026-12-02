--!strict
local Config = require("./Config")
local Gun = require("./Gun")
local GundanNotice = require("./GundanNotice")
local HokokuOto = require("./HokokuOto")
local Sounds = require("./Sounds")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local MINE: Gun.Gun = "Mikatagun"
local KANKAKU = Config.Sound.HokokuKankaku

-- 上忍の軍団の知らせの報告を、時刻 now に鳴らせる状態で判断して、鳴らす音と結果を返す
local function gundan(
	state: HokokuOto.State,
	kind: string,
	gun: string,
	name: string,
	now: number,
	kanou: boolean?
): (string?, HokokuOto.Kekka)
	return HokokuOto.handan(state, HokokuOto.gundanOf(kind, gun, name, MINE), now, kanou ~= false)
end

local function kyoten(state: HokokuOto.State, before: Gun.Gun, after: Gun.Gun, now: number): (string?, HokokuOto.Kekka)
	return HokokuOto.handan(state, HokokuOto.kyotenOf(before, after, MINE) :: HokokuOto.Hokoku, now, true)
end

test(
	"良報は拠点の制圧の法螺貝、悪報は拠点の陥落の太鼓を使い回し、新しい素材を足さない",
	function()
		expect(HokokuOto.OTO.Ryoho).toBe("Seiatsu")
		expect(HokokuOto.OTO.Akuho).toBe("Kanraku")
		expect((Sounds.get("Seiatsu") :: Sounds.Definition).id).toBe(9113890073)
		expect((Sounds.get("Kanraku") :: Sounds.Definition).id).toBe(9125514393)
	end
)

test("最短の間隔は Config.luau の Sound 節の HokokuKankaku で、PM判断の仮の 0.8 秒", function()
	expect(KANKAKU).toBe(0.8)
end)

test(
	"敵将の一時退避・再出撃不可・撤退は良報、味方将の一時退避・再出撃不可・撤退は悪報",
	function()
		for _, kind in { "Taihi", "Fuka", "Tettai" } do
			expect(HokokuOto.keiOfGundan(kind, "Tekigun", MINE)).toBe("Ryoho")
			expect(HokokuOto.keiOfGundan(kind, "Mikatagun", MINE)).toBe("Akuho")
		end
	end
)

test("味方の上忍の再出撃は良報、敵の上忍の再出撃は悪報", function()
	expect(HokokuOto.keiOfGundan("Saishutsugeki", "Mikatagun", MINE)).toBe("Ryoho")
	expect(HokokuOto.keiOfGundan("Saishutsugeki", "Tekigun", MINE)).toBe("Akuho")
end)

test("プレイヤーの軍が敵軍でも、その軍の側から見て決める", function()
	expect(HokokuOto.keiOfGundan("Taihi", "Mikatagun", "Tekigun")).toBe("Ryoho")
	expect(HokokuOto.keiOfGundan("Saishutsugeki", "Mikatagun", "Tekigun")).toBe("Akuho")
end)

test("表に無い種類と、軍の値でない軍の知らせは中立で、音を足さない", function()
	expect(HokokuOto.keiOfGundan("Shiranai", "Tekigun", MINE)).toBe(nil)
	expect(HokokuOto.keiOfGundan("Taihi", "Butai", MINE)).toBe(nil)
	local state = HokokuOto.new()
	local oto, kekka = gundan(state, "Shiranai", "Mikatagun", "上忍1", 0)
	expect(oto).toBe(nil)
	expect(kekka).toBe("Chuuritsu")
	-- 中立の報告は間隔を使わない（すぐ後の悪報を鳴らす）
	expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 0.1))).toBe("Kanraku")
end)

test(
	"上忍の軍団の知らせの種類は、どれも良し悪しの表にある（種類を足したら HokokuOto.GUNDAN_KEI に1行足す）",
	function()
		for _, kind in GundanNotice.kinds do
			expect(HokokuOto.GUNDAN_KEI[kind] ~= nil).toBe(true)
		end
	end
)

test(
	"自分の軍の制圧は良報、自分の軍の拠点の陥落は悪報で、前と同じ音を鳴らす",
	function()
		local seiatsu = HokokuOto.kyotenOf("Tekigun", "Mikatagun", MINE) :: HokokuOto.Hokoku
		local kanraku = HokokuOto.kyotenOf("Mikatagun", "Tekigun", MINE) :: HokokuOto.Hokoku
		expect(seiatsu.kei).toBe("Ryoho")
		expect(kanraku.kei).toBe("Akuho")
		expect(HokokuOto.OTO[seiatsu.kei :: HokokuOto.Kei]).toBe(Sounds.kyotenSceneFor("Tekigun", "Mikatagun", MINE))
		expect(HokokuOto.OTO[kanraku.kei :: HokokuOto.Kei]).toBe(Sounds.kyotenSceneFor("Mikatagun", "Tekigun", MINE))
	end
)

test(
	"拠点の軍が変わっていない・最初に軍が届いた・軍の値でないときは報告にしない",
	function()
		expect(HokokuOto.kyotenOf("Mikatagun", "Mikatagun", MINE)).toBe(nil)
		expect(HokokuOto.kyotenOf(nil, "Mikatagun", MINE)).toBe(nil)
		expect(HokokuOto.kyotenOf(nil, "Tekigun", MINE)).toBe(nil)
		expect(HokokuOto.kyotenOf("Tekigun", nil, MINE)).toBe(nil)
		expect(HokokuOto.kyotenOf("Tekigun", "Butai", MINE)).toBe(nil)
	end
)

test(
	"敵将の撃破（一時退避）で法螺貝、味方将の撃破と撤退で太鼓、味方の再出撃で法螺貝を鳴らす",
	function()
		local state = HokokuOto.new()
		local oto, kekka = gundan(state, "Taihi", "Tekigun", "上忍1", 0)
		expect(oto).toBe("Seiatsu")
		expect(kekka).toBe("Narasu")
		expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 2))).toBe("Kanraku")
		expect((gundan(state, "Tettai", "Mikatagun", "上忍2", 4))).toBe("Kanraku")
		expect((gundan(state, "Saishutsugeki", "Mikatagun", "上忍1", 6))).toBe("Seiatsu")
		expect((gundan(state, "Saishutsugeki", "Tekigun", "上忍1", 8))).toBe("Kanraku")
	end
)

test(
	"同じ上忍の撃破から続く一時退避・再出撃不可・撤退は、間が空いても最初の1回だけ鳴らす",
	function()
		local state = HokokuOto.new()
		expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 0))).toBe("Kanraku")
		-- 再起を待つ間に予備兵が尽きた（20 秒後）と、残兵力が尽きた（40 秒後）
		local oto, kekka = gundan(state, "Fuka", "Mikatagun", "上忍1", 20)
		expect(oto).toBe(nil)
		expect(kekka).toBe("Matome")
		expect((gundan(state, "Tettai", "Mikatagun", "上忍1", 40))).toBe(nil)
		-- 撃破の時から予備兵が無く、すぐ撤退へ移った敵将も1回
		expect((gundan(state, "Fuka", "Tekigun", "上忍2", 50))).toBe("Seiatsu")
		expect((gundan(state, "Tettai", "Tekigun", "上忍2", 51))).toBe(nil)
	end
)

test(
	"再出撃でまとめを解き、次の撃破はまた鳴らす。別の上忍の撃破はまとめない",
	function()
		local state = HokokuOto.new()
		expect((gundan(state, "Taihi", "Tekigun", "上忍1", 0))).toBe("Seiatsu")
		expect((gundan(state, "Taihi", "Tekigun", "上忍3", 5))).toBe("Seiatsu")
		expect((gundan(state, "Saishutsugeki", "Tekigun", "上忍1", 45))).toBe("Kanraku")
		expect((gundan(state, "Taihi", "Tekigun", "上忍1", 60))).toBe("Seiatsu")
		-- 同じ表示名でも軍が違えば別の上忍
		expect((gundan(state, "Taihi", "Mikatagun", "上忍3", 62))).toBe("Kanraku")
	end
)

test(
	"同じ系統の音は間隔の中で1回にし、抑えた音は後から鳴らさない（間隔は最後に鳴らした時刻から数える）",
	function()
		local state = HokokuOto.new()
		expect((kyoten(state, "Tekigun", "Mikatagun", 10))).toBe("Seiatsu")
		-- 制圧と同時の敵将の撃破は、法螺貝を重ねない
		local oto, kekka = gundan(state, "Taihi", "Tekigun", "上忍1", 10)
		expect(oto).toBe(nil)
		expect(kekka).toBe("Kankaku")
		expect((gundan(state, "Taihi", "Tekigun", "上忍2", 10 + KANKAKU / 2))).toBe(nil)
		-- 抑えた報告は覚えていないので、間隔の後の報告で鳴らすのは新しい1回だけ
		expect((gundan(state, "Taihi", "Tekigun", "上忍3", 10 + KANKAKU))).toBe("Seiatsu")
		expect((gundan(state, "Taihi", "Tekigun", "上忍4", 10 + KANKAKU + 0.01))).toBe(nil)
		-- 抑えた撃破の続きもまとめる
		expect((gundan(state, "Fuka", "Tekigun", "上忍1", 30))).toBe(nil)
	end
)

test(
	"良報を抑えている間でも新しい悪報は鳴らし、悪報の後の間隔の中は良報も鳴らさない",
	function()
		local state = HokokuOto.new()
		expect((gundan(state, "Taihi", "Tekigun", "上忍1", 0))).toBe("Seiatsu")
		expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 0.2))).toBe("Kanraku")
		expect((gundan(state, "Taihi", "Mikatagun", "上忍2", 0.4))).toBe(nil)
		local oto, kekka = kyoten(state, "Tekigun", "Mikatagun", 0.2 + KANKAKU - 0.01)
		expect(oto).toBe(nil)
		expect(kekka).toBe("Kankaku")
		expect((kyoten(state, "Tekigun", "Mikatagun", 0.2 + KANKAKU))).toBe("Seiatsu")
	end
)

test("拠点の陥落と味方将の撃破が同時なら、太鼓は1回", function()
	local state = HokokuOto.new()
	expect((kyoten(state, "Mikatagun", "Tekigun", 3))).toBe("Kanraku")
	expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 3))).toBe(nil)
end)

test("秘計の発動の音の後の間隔の中は、良報も悪報も重ねない", function()
	local state = HokokuOto.new()
	HokokuOto.hikeiHatsudo(state, 0)
	local oto, kekka = gundan(state, "Taihi", "Tekigun", "上忍1", 0.1)
	expect(oto).toBe(nil)
	expect(kekka).toBe("Hikei")
	expect((gundan(state, "Taihi", "Mikatagun", "上忍1", KANKAKU - 0.01))).toBe(nil)
	expect((gundan(state, "Taihi", "Mikatagun", "上忍2", KANKAKU))).toBe("Kanraku")
	-- 秘計の発動の音の後に抑えた撃破も、続きはまとめる
	expect((gundan(state, "Fuka", "Tekigun", "上忍1", 30))).toBe(nil)
end)

test(
	"鳴らせない間（ロビー・待機中・イベントシーン）は鳴らさず、間隔も使わないが、撃破はまとめに数える",
	function()
		local state = HokokuOto.new()
		local oto, kekka = gundan(state, "Taihi", "Mikatagun", "上忍1", 0, false)
		expect(oto).toBe(nil)
		expect(kekka).toBe("Mienai")
		local seiatsu, seiatsuKekka =
			HokokuOto.handan(state, HokokuOto.kyotenOf("Tekigun", "Mikatagun", MINE) :: HokokuOto.Hokoku, 0, false)
		expect(seiatsu).toBe(nil)
		expect(seiatsuKekka).toBe("Mienai")
		-- 鳴らせるようになってすぐの報告は鳴らす（鳴らせない間の報告で間隔を使っていない）
		expect((gundan(state, "Taihi", "Mikatagun", "上忍2", 0.1))).toBe("Kanraku")
		-- 鳴らせない間に撃破された上忍の再出撃不可は、同じ出来事の続き
		local _, fukaKekka = gundan(state, "Fuka", "Mikatagun", "上忍1", 10)
		expect(fukaKekka).toBe("Matome")
	end
)

test("新しい状態は、まとめも間隔も持たない（次の出撃に持ち越さない）", function()
	local state = HokokuOto.new()
	expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 0))).toBe("Kanraku")
	local next = HokokuOto.new()
	expect((gundan(next, "Taihi", "Mikatagun", "上忍1", 0.1))).toBe("Kanraku")
end)

test("鳴らす音は、どれも登録表にある", function()
	for _, name in HokokuOto.OTO do
		expect(Sounds.get(name) ~= nil).toBe(true)
	end
end)

-- 敵の将の撃破（敵の将が倒された合図と「{名前}を撃破！」の知らせ。いかなるときも鳴らす。本人の指示 2026-11-30。
-- 専用の音は #138 の PM判断 2026-10-23 20:10）

local UCHITORI = HokokuOto.UCHITORI_OTO

test(
	"最終撃破の専用の音は、登録済みの短い金属音（Guard）を Guard の登録のまま使い、新しい素材を足さない",
	function()
		expect(UCHITORI).toBe("Guard")
		expect(Config.Uchitori.Oto.Sound).toBe(UCHITORI)
		local guard = Sounds.get(UCHITORI) :: Sounds.Definition
		expect(guard.id).toBe(9119072660)
		expect(guard.duration < 1).toBe(true)
		expect(Config.Sound.Volume.Guard).toBe(0.6)
		expect(Config.Uchitori.Oto.Volume > 0 and Config.Uchitori.Oto.Volume <= 1).toBe(true)
		expect(Config.Uchitori.Oto.Speed > 0).toBe(true)
	end
)

test(
	"一時退避の法螺貝を鳴らした後でも、同じ敵将の撃破の知らせで専用の音を鳴らす（撃破の続きのまとめと良報の間隔で消さない）。同じ名前の 2 回目も鳴らす",
	function()
		local state = HokokuOto.new()
		expect((gundan(state, "Taihi", "Tekigun", "上忍1", 0))).toBe("Seiatsu")
		-- 予備兵なしの一時退避は、撃破の続きとしてまとめる
		local fuka, fukaKekka = gundan(state, "Fuka", "Tekigun", "上忍1", 0.2)
		expect(fuka).toBe(nil)
		expect(fukaKekka).toBe("Matome")
		-- 法螺貝から 0.3 秒でも、最終撃破の専用の音は鳴らす
		local oto, kekka = gundan(state, "Uchitori", "Tekigun", "上忍1", 0.3)
		expect(oto).toBe(UCHITORI)
		expect(kekka).toBe("Narasu")
		-- 同じ名前の 2 回目（出し直した追手・同じ名前の別の出会い）も鳴らす
		local again, againKekka = gundan(state, "Uchitori", "Tekigun", "上忍1", 5)
		expect(again).toBe(UCHITORI)
		expect(againKekka).toBe("Narasu")
		expect((gundan(state, "Uchitori", "Tekigun", "上忍1", 5.1))).toBe(UCHITORI)
	end
)

test(
	"退避を経ずにすぐ退場した敵将は、専用の音だけを鳴らし、法螺貝を重ねない",
	function()
		local state = HokokuOto.new()
		expect((gundan(state, "Uchitori", "Tekigun", "上忍2", 0))).toBe(UCHITORI)
		-- 同じ最終撃破の後の撃破の続き（届くことは無いが）も、法螺貝を足さない
		expect((gundan(state, "Tettai", "Tekigun", "上忍2", 3))).toBe(nil)
		-- 専用の音の後の間隔の中は、ほかの良報の法螺貝も重ねない。悪報は今までどおり鳴らす
		local seiatsu, seiatsuKekka = kyoten(state, "Tekigun", "Mikatagun", 0.1)
		expect(seiatsu).toBe(nil)
		expect(seiatsuKekka).toBe("Kankaku")
		expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 0.2))).toBe("Kanraku")
	end
)

test(
	"同時の撃破も、間隔の中の別の撃破も、どれも鳴らす（撃破の音どうしを間隔で消さない）",
	function()
		local state = HokokuOto.new()
		expect((gundan(state, "Uchitori", "Tekigun", "上忍1", 10))).toBe(UCHITORI)
		local oto, kekka = gundan(state, "Uchitori", "Tekigun", "上忍2", 10)
		expect(oto).toBe(UCHITORI)
		expect(kekka).toBe("Narasu")
		expect((gundan(state, "Uchitori", "Tekigun", "上忍4", 10 + KANKAKU / 2))).toBe(UCHITORI)
		expect((gundan(state, "Uchitori", "Tekigun", "上忍5", 10 + KANKAKU))).toBe(UCHITORI)
	end
)

test("秘計の発動の音の後と、良報・悪報の直後でも、撃破の専用の音は鳴らす", function()
	local state = HokokuOto.new()
	HokokuOto.hikeiHatsudo(state, 0)
	expect((gundan(state, "Uchitori", "Tekigun", "上忍1", 0.1))).toBe(UCHITORI)
	local other = HokokuOto.new()
	expect((kyoten(other, "Mikatagun", "Tekigun", 0))).toBe("Kanraku")
	expect((gundan(other, "Uchitori", "Tekigun", "上忍2", 0.1))).toBe(UCHITORI)
end)

test("鳴らせない間（イベントシーンの間など）の撃破の知らせも鳴らす", function()
	local state = HokokuOto.new()
	local oto, kekka = gundan(state, "Uchitori", "Tekigun", "上忍1", 0, false)
	expect(oto).toBe(UCHITORI)
	expect(kekka).toBe("Narasu")
	expect((gundan(state, "Uchitori", "Tekigun", "上忍1", 1, false))).toBe(UCHITORI)
	expect((gundan(state, "Uchitori", "Tekigun", "上忍2", 1.1))).toBe(UCHITORI)
end)

test(
	"敵の将が倒された合図は、いかなるときも鳴らす（札が無くても・同じ将の 2 回目・同時・良報と悪報と秘計の発動の音の直後）",
	function()
		local state = HokokuOto.new()
		HokokuOto.hikeiHatsudo(state, 0)
		expect((kyoten(state, "Mikatagun", "Tekigun", 0))).toBe(nil)
		for _, now in { 0, 0, 0.1, KANKAKU / 2, KANKAKU, 30 } do
			local oto, kekka = HokokuOto.gekiha(state, now)
			expect(oto).toBe(UCHITORI)
			expect(kekka).toBe("Narasu")
		end
		-- 合図のすぐ後に届く同じ撃破の札（一時退避の良報・撃破の知らせ）は、法螺貝を重ねない。撃破の知らせは撃破の音のまま
		local next = HokokuOto.new()
		HokokuOto.gekiha(next, 10)
		local taihi, taihiKekka = gundan(next, "Taihi", "Tekigun", "上忍1", 10)
		expect(taihi).toBe(nil)
		expect(taihiKekka).toBe("Kankaku")
		expect((gundan(next, "Uchitori", "Tekigun", "上忍2", 10))).toBe(UCHITORI)
		-- 撃破の音の後の間隔の中は、ほかの良報の法螺貝を重ねない。悪報は今までどおり鳴らす
		expect((kyoten(next, "Tekigun", "Mikatagun", 10.1))).toBe(nil)
		expect((gundan(next, "Taihi", "Mikatagun", "上忍3", 10.2))).toBe("Kanraku")
		expect((kyoten(next, "Tekigun", "Mikatagun", 10.2 + KANKAKU))).toBe("Seiatsu")
	end
)

test(
	"撃破の専用の音は、プレイヤーにとっての良報（敵将）だけ。自分の軍の上忍の退場は今までどおり悪報の太鼓で、撃破の続きにまとめる",
	function()
		local state = HokokuOto.new()
		local mikata = HokokuOto.gundanOf("Uchitori", "Mikatagun", "上忍1", MINE)
		expect(mikata.uchitori).toBe(nil)
		expect(mikata.kei).toBe("Akuho")
		expect((gundan(state, "Taihi", "Mikatagun", "上忍1", 0))).toBe("Kanraku")
		expect((gundan(state, "Uchitori", "Mikatagun", "上忍1", 2))).toBe(nil)
		local teki = HokokuOto.gundanOf("Uchitori", "Tekigun", "上忍1", MINE)
		expect(teki.uchitori).toBe("Tekigun/上忍1")
		expect(teki.kei).toBe("Ryoho")
		-- 一時退避・予備兵なし・撤退・再出撃は、専用の音の候補にしない
		for _, kind in { "Taihi", "Fuka", "Tettai", "Saishutsugeki", "Kikan" } do
			expect(HokokuOto.gundanOf(kind, "Tekigun", "上忍1", MINE).uchitori).toBe(nil)
		end
	end
)

test("新しい状態でも、敵将の撃破の知らせは鳴らす", function()
	local state = HokokuOto.new()
	expect((gundan(state, "Uchitori", "Tekigun", "上忍1", 0))).toBe(UCHITORI)
	local next = HokokuOto.new()
	expect((gundan(next, "Uchitori", "Tekigun", "上忍1", 0.1))).toBe(UCHITORI)
end)

test(
	"プレイヤーにとっての良報だけに歓声の場面を添え、最終撃破は Uchitori、拠点の制圧は Seiatsu、ほかの良報は Ryoho",
	function()
		local seiatsu = HokokuOto.kyotenOf("Tekigun", "Mikatagun", MINE) :: HokokuOto.Hokoku
		local kanraku = HokokuOto.kyotenOf("Mikatagun", "Tekigun", MINE) :: HokokuOto.Hokoku
		expect(seiatsu.kanki).toBe("Seiatsu")
		expect(kanraku.kanki).toBe(nil)
		expect(HokokuOto.gundanOf("Uchitori", "Tekigun", "上忍1", MINE).kanki).toBe("Uchitori")
		-- 味方将の退場は悪報で、歓声にしない
		expect(HokokuOto.gundanOf("Uchitori", "Mikatagun", "上忍1", MINE).kanki).toBe(nil)
		for kind in HokokuOto.GUNDAN_KEI do
			for _, gun in Gun.list do
				local hokoku = HokokuOto.gundanOf(kind, gun, "上忍1", MINE)
				if hokoku.kei ~= "Ryoho" then
					expect(hokoku.kanki).toBe(nil)
				elseif hokoku.uchitori then
					expect(hokoku.kanki).toBe("Uchitori")
				else
					expect(hokoku.kanki).toBe("Ryoho")
				end
			end
		end
		-- 表に無い種類（中立）は歓声にしない
		expect(HokokuOto.gundanOf("Shiranai", "Tekigun", "上忍1", MINE).kanki).toBe(nil)
	end
)

test(
	"自分の軍の拠点の制圧（制圧の合図）は、秘計の発動の音・撃破の音・良報と悪報の直後でも鳴らす（#225）",
	function()
		local state = HokokuOto.new()
		-- 秘計の発動の音の直後
		HokokuOto.hikeiHatsudo(state, 10)
		local oto, kekka = HokokuOto.seiatsu(state, 10.1)
		expect(oto).toBe(HokokuOto.OTO.Ryoho)
		expect(kekka).toBe("Narasu")
		-- 敵の将の撃破の音の直後
		HokokuOto.gekiha(state, 20)
		expect(select(2, HokokuOto.seiatsu(state, 20.1))).toBe("Narasu")
		-- 悪報（自分の軍の拠点の陥落）の直後
		local kanraku = HokokuOto.kyotenOf("Mikatagun", "Tekigun", MINE) :: HokokuOto.Hokoku
		expect(select(2, HokokuOto.handan(state, kanraku, 30, true))).toBe("Narasu")
		expect(select(2, HokokuOto.seiatsu(state, 30.1))).toBe("Narasu")
		-- 続けての制圧も、そのたびに鳴らす
		expect(select(2, HokokuOto.seiatsu(state, 30.2))).toBe("Narasu")
		-- 制圧の音の後の間隔の中は、ほかの良報の法螺貝を重ねない。悪報は鳴る
		local ryoho = HokokuOto.gundanOf("Saishutsugeki", "Mikatagun", "上忍3", MINE)
		expect(select(2, HokokuOto.handan(state, ryoho, 30.3, true))).toBe("Kankaku")
		expect(select(2, HokokuOto.handan(state, kanraku, 40, true))).toBe("Narasu")
	end
)

test(
	"危機の札の音は、秘計の発動の音・撃破の音・良報と悪報の直後でも鳴らし、続けて出た札もそのたびに鳴らす（#236）",
	function()
		local state = HokokuOto.new()
		-- 秘計の発動の音の直後
		HokokuOto.hikeiHatsudo(state, 10)
		local oto, kekka = HokokuOto.kiki(state, 10.1)
		expect(oto).toBe(HokokuOto.OTO.Akuho)
		expect(oto).toBe("Kanraku")
		expect(kekka).toBe("Narasu")
		-- 敵の将の撃破の音・制圧の音の直後
		HokokuOto.gekiha(state, 20)
		expect(select(2, HokokuOto.kiki(state, 20.1))).toBe("Narasu")
		HokokuOto.seiatsu(state, 25)
		expect(select(2, HokokuOto.kiki(state, 25.1))).toBe("Narasu")
		-- 悪報（自分の軍の拠点の陥落）の直後
		local kanraku = HokokuOto.kyotenOf("Mikatagun", "Tekigun", MINE) :: HokokuOto.Hokoku
		expect(select(2, HokokuOto.handan(state, kanraku, 30, true))).toBe("Narasu")
		expect(select(2, HokokuOto.kiki(state, 30.1))).toBe("Narasu")
		-- 続けて出た札も、そのたびに鳴らす
		expect(select(2, HokokuOto.kiki(state, 30.2))).toBe("Narasu")
	end
)

test(
	"危機の札の音の後の間隔の中は、今までの決まりどおり、ほかの悪報と良報の音を重ねない（#236）",
	function()
		local state = HokokuOto.new()
		HokokuOto.kiki(state, 40)
		local kanraku = HokokuOto.kyotenOf("Mikatagun", "Tekigun", MINE) :: HokokuOto.Hokoku
		expect(select(2, HokokuOto.handan(state, kanraku, 40.1, true))).toBe("Kankaku")
		local ryoho = HokokuOto.gundanOf("Saishutsugeki", "Mikatagun", "上忍3", MINE)
		expect(select(2, HokokuOto.handan(state, ryoho, 40.2, true))).toBe("Kankaku")
		-- 間隔が過ぎたら、今までどおり鳴る
		local ato = 40 + Config.Sound.HokokuKankaku + 0.1
		expect(select(2, HokokuOto.handan(state, kanraku, ato, true))).toBe("Narasu")
	end
)
