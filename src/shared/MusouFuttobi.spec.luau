--!strict
local ActionState = require("./ActionState")
local Config = require("./Config")
local Kata = require("./Kata")
local MusouFuttobi = require("./MusouFuttobi")
local Trajectory = require("./Trajectory")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local v = vector.create

-- プレイヤーの C4 を受けた下忍（本人の基準。#108 の PM判断 2026-11-04 21:04）
local KIJUN = MusouFuttobi.kijun()

-- Config の値を調整してもテストが揺れないよう、値を固定する
local PARAMS: MusouFuttobi.Params = {
	Genin = 1,
	Jonin = 0.9,
	Shuryo = 0.8,
	Player = 1,
	Jotai = "Mama",
	Chikara = 20000,
	Saidai = 1.2,
	Okure = 0.4,
	ChakuchiDown = 0.4,
	HoldMax = 5,
}

-- 無双の型（Kojin の MusouHatsudo）を、型の名前から引く
local function musouKata(): { [string]: any }
	local list = {}
	for _, kojin in Config.Kata.Kojin do
		for id, def in kojin do
			if def.MusouHatsudo then
				list[id] = def
			end
		end
	end
	return list
end

-- 判定の予定のうち、最後の時刻の判定と、それより前の判定
local function saigoTo(hits: { ActionState.ScheduledHit }): ({ Config.HitDef }, { Config.HitDef })
	local last = 0
	for _, scheduled in hits do
		last = math.max(last, scheduled.at)
	end
	local saigo, mae = {}, {}
	for _, scheduled in hits do
		table.insert(if math.abs(scheduled.at - last) < 1e-6 then saigo else mae, scheduled.hit)
	end
	return saigo, mae
end

local function near(mitsumori: MusouFuttobi.Mitsumori, suihei: number, takasa: number, taiku: number)
	expect(mitsumori.suihei).toBeNear(suihei, 0.01)
	expect(mitsumori.takasa).toBeNear(takasa, 0.01)
	expect(mitsumori.taiku).toBeNear(taiku, 0.001)
end

test(
	"基準はプレイヤーの C4 の下忍で、水平 約 20・最高点 約 2・滞空 約 0.37 秒（C4 の Knockback と JoninScale は変えない）",
	function()
		for _, name in { "Shuriken", "Doku", "Katana", "Zanbato" } do
			local c4 = (Config.Bukishu :: any)[name].ChargeKogeki[4]
			local hits = c4.Hits :: { Config.HitDef }
			expect(hits[#hits].Reaction).toBe("Knockback")
			expect(hits[#hits].Knockback).toBe(55)
			expect(hits[#hits].Futtobi).toBe(nil)
		end
		near(KIJUN, 20.17, 2.02, 0.367)
		expect(Config.EnemyReaction.JoninScale).toBe(0.5)
	end
)

-- 敵キャラの型の対応表（#108 の PM判断 2026-11-04 22:45）。Tsujo は通常（吹き飛ばさない）、Dan3 は 3 段目、Charge はチャージ、Musou は無双
local TAIOU: { [string]: { [string]: string } } = {
	Jonin = { Kesagiri = "Tsujo", Renzan = "Dan3", Senpu = "Charge", Shurikenuchi = "Tsujo" },
	Shuryo = { Daichiwari = "Charge", Shogekiha = "Charge" },
	Karma = {
		KarmaKama = "Tsujo",
		KarmaKeri = "Tsujo",
		KarmaNage = "Dan3",
		KarmaMawashi = "Charge",
		KarmaHitomi = "Charge",
		KarmaMusou = "Musou",
	},
	Aun = {
		AunHarai = "Tsujo",
		AunKaeshi = "Tsujo",
		AunTataki = "Dan3",
		AunSenpu = "Charge",
		AunKyojin = "Musou",
	},
	Atoza = {
		AtozaHarai = "Tsujo",
		AtozaKachiage = "Tsujo",
		AtozaTataki = "Dan3",
		AtozaJiwari = "Charge",
		AtozaShogeki = "Charge",
		AtozaOmagatoki = "Musou",
	},
}
-- 伊賀2 の襲来側 3 人（#194 の本人の試遊 2026-11-24）。2 度目の出会い（…Ato）は同じ表。咲耶と岩爺のチャージは Kari 節の口寄せと術
do
	local sannin = {
		KariSakuya = { SakuyaUchi = "Tsujo", SakuyaKaeshi = "Tsujo", SakuyaTobi = "Dan3", SakuyaRanbu = "Musou" },
		KariKohaku = {
			KohakuKesa = "Tsujo",
			KohakuNagi = "Tsujo",
			KohakuOroshi = "Dan3",
			KohakuIai = "Charge",
			KohakuRanbu = "Musou",
		},
		KariGanzi = { GanziHarai = "Tsujo", GanziKaeshi = "Tsujo", GanziKatsu = "Dan3", GanziShikkoku = "Musou" },
	}
	for id, list in sannin do
		TAIOU[id] = list
		TAIOU[id .. "Ato"] = list
	end
	-- 十一の砦の罠の岩爺 3 人（幻術。2026-11-27）も岩爺の同じ表
	for index = 1, 3 do
		TAIOU[`KariGanziGen{index}`] = sannin.KariGanzi
	end
	-- 伊賀3 の甲賀の城の岩爺と咲耶（#159）も同じ表
	TAIOU.KariGanziJo = sannin.KariGanzi
	TAIOU.KariSakuyaJo = sannin.KariSakuya
	-- 伊賀3 の 4 段の倒せない強敵（狐白の体。#249）も狐白の同じ表
	TAIOU.KariKohakuJo = sannin.KariKohaku
	-- 伊賀4 の連合軍の岩爺と咲耶（#362）も同じ表
	TAIOU.KariGanziRen = sannin.KariGanzi
	TAIOU.KariSakuyaRen = sannin.KariSakuya
	-- 伊賀4 の雑賀の副将の狐白（#399）も狐白の同じ表
	TAIOU.KariKohakuSai = sannin.KariKohaku
	-- 伊賀4 の 9 段の裏切りで絵巻蔵に現れる狐白（#415）も同じ表
	TAIOU.KariKohakuUra = sannin.KariKohaku
	-- 伊賀3 の甲賀の敵将 5 人（#294〜#298）は、通常の 3 段（3 段目で吹き飛ばす）・チャージ・無双を人物の型で持つ。
	-- 人物の通常の型をまだ持たない人物は、上忍の共通の型に人物の大技（無双）を 1 つ足した表（#251）
	local koga: { [string]: { [string]: string } } = {
		KariOto = {
			OtoHarai = "Tsujo",
			OtoKaeshi = "Tsujo",
			OtoKorogashi = "Dan3",
			OtoHaneUsagi = "Charge",
			OtoUsagi = "Musou",
		},
		KariUka = {
			UkaFudaUchi = "Tsujo",
			UkaNimai = "Tsujo",
			UkaKitsunebi = "Dan3",
			UkaHomuraOgi = "Charge",
			UkaKyubi = "Musou",
		},
		KariOen = {
			OenItomuchi = "Tsujo",
			OenKaeshi = "Tsujo",
			OenKarame = "Dan3",
			OenItowana = "Charge",
			OenIto = "Musou",
		},
		KariKogaBan2 = {
			KongaGoken = "Tsujo",
			KongaKaeshi = "Tsujo",
			KongaTatakiwari = "Dan3",
			KongaJihibiki = "Charge",
			KongaTosshin = "Musou",
		},
		KariKogaBan4 = {
			IzunaKami = "Tsujo",
			IzunaNihiki = "Tsujo",
			IzunaKitsunebi = "Dan3",
			IzunaMadoibi = "Charge",
			IzunaKudagitsune = "Musou",
		},
		-- 伊賀4 のイチヤ（#412）。忍びいろはは判定を持たない（TobidoguService が撃つ）ので通常に数える
		KariIchiya = {
			IchiyaHarai = "Tsujo",
			IchiyaHane = "Tsujo",
			IchiyaHitofude = "Dan3",
			IchiyaOmoji = "Charge",
			IchiyaIroha = "Tsujo",
			IchiyaRanbu = "Musou",
		},
		-- 伊賀4 の瀬織（#414）
		KariSeori = {
			SeoriUchi = "Tsujo",
			SeoriNagi = "Tsujo",
			SeoriKuiuchi = "Dan3",
			SeoriHarae = "Charge",
			SeoriKugi = "Tsujo",
			SeoriRanbu = "Musou",
		},
		-- 伊賀4 の孫市（#409）。狙撃は判定を持たない（TobidoguService が撃つ）ので通常に数える
		KariMagoichi = {
			MagoichiJudai = "Tsujo",
			MagoichiNicho = "Tsujo",
			MagoichiRensha = "Dan3",
			MagoichiKomeuchi = "Charge",
			MagoichiSogeki = "Tsujo",
			MagoichiRanbu = "Musou",
		},
		-- 伊賀4 の弁天（#410）。祝詞は判定を持たない（段の表の行が出す）ので通常に数える
		KariBenten = {
			BentenBachi = "Tsujo",
			BentenKaeshi = "Tsujo",
			BentenTsurune = "Dan3",
			BentenGenha = "Charge",
			BentenNorito = "Tsujo",
			BentenRanbu = "Musou",
		},
		-- 伊賀4 の凪紗（#411）。影分身は判定を持たない（KagebunshinService が写しを出す）ので通常に数える
		KariNagisa = {
			NagisaUchi = "Tsujo",
			NagisaHarai = "Tsujo",
			NagisaMakiuchi = "Dan3",
			NagisaKagenui = "Charge",
			NagisaKagebunshin = "Tsujo",
			NagisaRanbu = "Musou",
		},
		-- 伊賀4 の久遠（#413）。猫の目と鬼火は型に判定を持たない（KataOkiService が当てる）ので通常に数える
		KariKuon = {
			KuonTsume = "Tsujo",
			KuonHarai = "Tsujo",
			KuonHaze = "Dan3",
			KuonOnibiWa = "Charge",
			KuonNekonome = "Tsujo",
			KuonOnibi = "Tsujo",
			KuonRanbu = "Musou",
		},
	}
	for id, jibun in koga do
		local kojin = (Config.Kata.Kojin :: any)[id]
		if kojin.Kesagiri then
			local list = table.clone(TAIOU.Jonin)
			for kataId, kind in jibun do
				if kind == "Musou" then
					list[kataId] = kind
				end
			end
			TAIOU[id] = list
		else
			TAIOU[id] = jibun
		end
	end
end

-- 型の入れ物の名前と型を順に呼ぶ
local function subeteNoKata(fn: (ireMono: string, id: string, def: any) -> ())
	for id, def in Config.Kata.Jonin :: any do
		fn("Jonin", id, def)
	end
	for id, def in Config.Kata.Shuryo :: any do
		fn("Shuryo", id, def)
	end
	for name, kojin in Config.Kata.Kojin :: any do
		for id, def in kojin do
			fn(name, id, def)
		end
	end
end

test("プレイヤーの通常攻撃とチャージ攻撃は吹き飛ばさない（#108）", function()
	for _, bukishu in Config.Bukishu :: any do
		for _, group in { bukishu.Attack, bukishu.ChargeKogeki } do
			for _, timeline in group do
				for _, hit in timeline.Hits or {} do
					expect(hit.Futtobi).toBe(nil)
				end
			end
		end
	end
end)

test(
	"敵キャラの型は全部、対応表に載っている（漏らさない。#108 の PM判断 2026-11-04 22:45）",
	function()
		local kazu = 0
		subeteNoKata(function(ireMono: string, id: string, def: any)
			local kind = TAIOU[ireMono] and TAIOU[ireMono][id]
			if not kind then
				error(`対応表に無い型 {ireMono}.{id}`)
			end
			kazu += 1
			-- チャージ扱いの欄は表と同じ。無双の発動音は無双だけ
			expect(def.Charge == true).toBe(kind == "Charge")
			expect(def.MusouHatsudo == true).toBe(kind == "Musou")
			-- 敵のガードの反撃が選ぶチャージの型の表（TekiGuard）とそろえる
			expect((Config.TekiGuard.Charge :: any)[id] == true).toBe(kind == "Charge")
		end)
		local hyo = 0
		for _, list in TAIOU do
			for _ in list do
				hyo += 1
			end
		end
		expect(kazu).toBe(hyo)
	end
)

test(
	"敵キャラの通常は吹き飛ばさず、3 段目とチャージと無双は締めの判定だけ無双と同じ強さで吹き飛ばす。瞳術だけは飛ばさない（#108 の PM判断 2026-11-04 22:45・2026-11-05 18:38）",
	function()
		subeteNoKata(function(ireMono: string, id: string, def: any)
			local kind = TAIOU[ireMono][id]
			local saigo, mae = saigoTo(ActionState.hits(Kata.timelineOf(def)))
			for _, hit in mae do
				expect(hit.Futtobi == true).toBe(false)
			end
			for _, hit in saigo do
				if id == "KarmaHitomi" then
					-- チャージ扱いのまま（敵のガードの反撃が選ぶ）で、その場で気絶させる
					expect(hit.Futtobi).toBe(nil)
					expect(hit.Reaction).toBe("Kizetsu")
					expect(hit.Knockback).toBe(0)
				else
					expect(hit.Futtobi == true).toBe(kind ~= "Tsujo")
					if kind ~= "Tsujo" then
						expect(hit.Reaction).toBe("Knockback")
						expect(hit.Knockback).toBe(55)
					end
				end
			end
			-- 多段は途中で飛ばさない（締めまで射程に残す）
			if kind ~= "Tsujo" then
				for _, hit in mae do
					expect(hit.Reaction).toBe("Flinch")
				end
			end
		end)
	end
)

test(
	"カルマの回しは締めで飛ばし、プレイヤーの被害の合計は今までの 1 回分のまま（#108）",
	function()
		local def = (Config.Kata.Kojin.Karma :: any).KarmaMawashi
		local hits = ActionState.hits(Kata.timelineOf(def))
		expect(#hits).toBe(4)
		local goukei = 0
		for _, scheduled in hits do
			goukei += scheduled.hit.Power
		end
		expect(goukei).toBeNear(0.6, 1e-9)
		expect(hits[1].hit.Tsuranuku).toBe(true)
		expect(hits[4].hit.Tsuranuku).toBe(nil)
	end
)

test(
	"プレイヤーの奥義は最後の時刻の判定だけ Futtobi で、各 tick は吹き飛ばさない",
	function()
		for _, timeline in Config.Ougi.Timelines do
			local saigo, mae = saigoTo(ActionState.hits(timeline))
			expect(#saigo >= 1).toBe(true)
			for _, hit in saigo do
				expect(hit.Futtobi).toBe(true)
				expect(hit.Reaction).toBe("Knockback")
				expect(hit.Saigo).toBe(nil)
			end
			for _, hit in mae do
				expect(hit.Futtobi == true).toBe(false)
			end
			-- 最後の判定は、下忍にも上忍にも首領にも基準以上に飛ぶ（毒手裏剣は 45 では基準に届かなかった）。基準の 2 倍までに収める
			for _, taisho in { "Genin", "Jonin", "Shuryo" } :: { MusouFuttobi.Taisho } do
				local velocity = MusouFuttobi.shosokuOf(v(1, 0, 0), saigo[1].Knockback, taisho) :: vector
				local mitsumori = MusouFuttobi.mitsumoriOf(velocity)
				expect(mitsumori.suihei >= KIJUN.suihei).toBe(true)
				expect(mitsumori.taiku >= KIJUN.taiku).toBe(true)
				expect(mitsumori.suihei < KIJUN.suihei * 2).toBe(true)
			end
		end
	end
)

test("カルマの無双は最後の 1 回だけ吹き飛ばし、前の tick はのけぞりのまま", function()
	local timeline = Kata.timelineOf(musouKata().KarmaMusou)
	local saigo, mae = saigoTo(ActionState.hits(timeline))
	expect(#saigo).toBe(1)
	expect(saigo[1].Futtobi).toBe(true)
	expect(saigo[1].Reaction).toBe("Knockback")
	expect(saigo[1].Tsuranuku).toBe(nil)
	expect(#mae).toBe(8)
	for _, hit in mae do
		expect(hit.Futtobi).toBe(nil)
		expect(hit.Reaction).toBe("Flinch")
		expect(hit.Tsuranuku).toBe(true)
	end
end)

test(
	"アウンの一撃とアトザの逢魔刻は、どちらも 1 回で吹き飛ぶ（#108 の PM判断 2026-11-04 22:45・2026-11-05 18:40）",
	function()
		local musou = musouKata()
		for _, id in { "AunKyojin", "AtozaOmagatoki" } do
			expect(#musou[id].Hits).toBe(1)
			expect(musou[id].Hits[1].Repeat).toBe(nil)
			expect(musou[id].Hits[1].Futtobi).toBe(true)
		end
	end
)

test("敵の無双は下忍もプレイヤーも基準と同じ飛び方にする", function()
	for _, def in musouKata() do
		for _, scheduled in ActionState.hits(Kata.timelineOf(def)) do
			local hit = scheduled.hit
			if hit.Futtobi then
				expect(hit.Knockback).toBe(55)
				for _, taisho in { "Genin", "Player" } :: { MusouFuttobi.Taisho } do
					local velocity = MusouFuttobi.shosokuOf(v(0, 0, -1), hit.Knockback, taisho) :: vector
					near(MusouFuttobi.mitsumoriOf(velocity), KIJUN.suihei, KIJUN.takasa, KIJUN.taiku)
				end
			end
		end
	end
end)

test("倍率は受ける側ごとで、初速は吹き飛びの軌道に倍率を掛けたもの", function()
	expect(MusouFuttobi.bairitsuOf("Jonin", PARAMS)).toBe(0.9)
	expect(MusouFuttobi.bairitsuOf("Shuryo", PARAMS)).toBe(0.8)
	local velocity = MusouFuttobi.shosokuOf(v(3, 7, 4), 50, "Jonin", PARAMS) :: vector
	local expected = Trajectory.initialVelocity("Knockback", v(3, 7, 4), 50, false, 0.9) :: vector
	expect(vector.magnitude(velocity - expected) < 1e-6).toBe(true)
	expect(MusouFuttobi.shosokuOf(v(1, 0, 0), 0, "Player", PARAMS)).toBe(nil)
end)

test("見積もりは軌道の着地の秒と同じ", function()
	local velocity = MusouFuttobi.shosokuOf(v(1, 0, 0), 55, "Player") :: vector
	local mitsumori = MusouFuttobi.mitsumoriOf(velocity)
	local trajectory = Trajectory.new(v(0, 0, 0), velocity)
	expect(Trajectory.landingTime(trajectory, 0) :: number).toBeNear(mitsumori.taiku, 1e-9)
	local at = Trajectory.positionAt(trajectory, mitsumori.taiku)
	expect(at.x).toBeNear(mitsumori.suihei, 1e-4)
	local top = Trajectory.positionAt(trajectory, mitsumori.taiku / 2)
	expect(top.y).toBeNear(mitsumori.takasa, 1e-4)
	-- 上へ飛ばない初速は飛ばない
	expect(MusouFuttobi.mitsumoriOf(v(10, -1, 0)).taiku).toBe(0)
	expect(MusouFuttobi.mitsumoriOf(v(10, 0, 0)).suihei).toBe(0)
end)

test("拘束の速さは水平がそのままで、上下は軌道と同じに減る", function()
	local velocity = v(50, 20, 10)
	local trajectory = Trajectory.new(v(0, 0, 0), velocity)
	local at = MusouFuttobi.sokudoAt(velocity, trajectory.gravity, 0.25)
	expect(vector.magnitude(at - Trajectory.velocityAt(trajectory, 0.25)) < 1e-6).toBe(true)
	expect(MusouFuttobi.sokudoAt(velocity, 120, -1).y).toBe(20)
end)

test("壁へ向かう水平の速さだけを消す", function()
	-- +X へ飛んで、-X を向いた面に当たる
	local kabe = MusouFuttobi.kabeSokudo(v(50, 10, 20), v(-1, 0, 0))
	expect(kabe.x).toBeNear(0, 1e-6)
	expect(kabe.y).toBe(10)
	expect(kabe.z).toBeNear(20, 1e-6)
	-- 離れる向きの面と、上を向いた面では変えない
	expect(MusouFuttobi.kabeSokudo(v(50, 10, 20), v(1, 0, 0)).x).toBe(50)
	expect(MusouFuttobi.kabeSokudo(v(50, 10, 20), v(0, 1, 0)).x).toBe(50)
end)

test(
	"サーバーは空中を見た後に地上へ戻ったら着地で、見ていなければ平地の滞空の後まで待つ",
	function()
		local taiku = 0.37
		expect(MusouFuttobi.chakuchiShitaka(true, true, 0.5, taiku, PARAMS)).toBe(false)
		expect(MusouFuttobi.chakuchiShitaka(false, true, 0.2, taiku, PARAMS)).toBe(true)
		-- 飛び始めは複製が遅れて地上に見える
		expect(MusouFuttobi.chakuchiShitaka(false, false, 0.2, taiku, PARAMS)).toBe(false)
		expect(MusouFuttobi.chakuchiShitaka(false, false, taiku + 0.4, taiku, PARAMS)).toBe(true)
	end
)

test("平地の滞空はダウンの秒の中に収まり、起き上がりの時刻は今までと同じ", function()
	local nagasa = ActionState.duration(Config.Action.Down)
	local taiku = KIJUN.taiku
	expect(taiku + Config.MusouFuttobi.ChakuchiDown <= nagasa).toBe(true)
	-- 空中を見ずに着地とする時刻も、ダウンの秒の中
	expect(taiku + Config.MusouFuttobi.Okure <= nagasa).toBe(true)
	expect(MusouFuttobi.downOwariOf(10, nagasa, 10 + taiku, 10 + taiku)).toBeNear(10 + nagasa, 1e-9)
	expect(MusouFuttobi.downOwariOf(10, nagasa, 10.1, nil)).toBeNear(10 + nagasa, 1e-9)
end)

test(
	"長く飛んだら着地までダウンが明けず、着地から ChakuchiDown 秒は寝ていて、HoldMax で打ち切る",
	function()
		local nagasa = 0.8
		-- 着地の前は今より少し先へ延ばし続ける
		expect(MusouFuttobi.downOwariOf(10, nagasa, 11.5, nil, PARAMS) > 11.5).toBe(true)
		-- 着地の後は着地から ChakuchiDown 秒
		expect(MusouFuttobi.downOwariOf(10, nagasa, 11.5, 11.5, PARAMS)).toBeNear(11.9, 1e-9)
		-- 復帰できなくならない
		expect(MusouFuttobi.downOwariOf(10, nagasa, 30, nil, PARAMS)).toBeNear(15, 1e-9)
		expect(MusouFuttobi.downOwariOf(10, nagasa, 30, 30, PARAMS)).toBeNear(15, 1e-9)
		-- HoldMax がダウンより短くても、ダウンの秒は短くしない
		local mijikai = table.clone(PARAMS)
		mijikai.HoldMax = 0.1
		expect(MusouFuttobi.downOwariOf(10, nagasa, 10.5, nil, mijikai)).toBeNear(10.8, 1e-9)
	end
)

test("窓口の Jotai の候補に Config の値がある", function()
	expect(table.find(MusouFuttobi.JOTAI, Config.MusouFuttobi.Jotai) ~= nil).toBe(true)
	for _, taisho in MusouFuttobi.TAISHO do
		expect(Config.MusouFuttobi[taisho] > 0).toBe(true)
	end
end)
