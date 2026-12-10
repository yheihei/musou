--!strict
local ActionState = require("./ActionState")
local Characters = require("./Characters")
local Config = require("./Config")
local Fumikomi = require("./Fumikomi")
local Haichi = require("./Haichi")
local Hirumi = require("./Hirumi")
local HitShape = require("./HitShape")
local Jonin = require("./Jonin")
local Kata = require("./Kata")
local KataEnshutsu = require("./KataEnshutsu")
local KataHayasa = require("./KataHayasa")
local Nami = require("./Nami")
local ShurikenMitame = require("./ShurikenMitame")
local Stages = require("./Stages")
local Stats = require("./Stats")
local Ugoki = require("./Ugoki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 比べる時の許す差（秒・スタッド）。値の表は持たず、同じ実行の中で、組を付けない時の値と比べる
local SA = 1e-9

-- 全体に 1.2 倍速い組（#426）
local BINSOKU = "Binsoku"

-- 伊賀3 の名前のある敵将 7 人（#426 の対象。狐白でない者・名前の無い役は入らない）
local SHICHININ = { "KariGanziJo", "KariKogaBan2", "KariKogaBan4", "KariOen", "KariOto", "KariSakuyaJo", "KariUka" }
-- 伊賀4 の名前のある敵将 6 人と首領の孫市、9 段の裏切りの狐白（#483。既定の組で伊賀3 と同じ組）
local IGA4_NAMAE = {
	"KariBenten",
	"KariIchiya",
	"KariKohakuSai",
	"KariKohakuUra",
	"KariKuon",
	"KariMagoichi",
	"KariNagisa",
	"KariSeori",
}

-- 型の例（Config の値に寄らない）。通常の型と、同じ秒の大技（チャージ）と、続けて当たる大技（無双乱舞）
local function kataOf(ogata: string?, hits: { Config.HitDef }): Config.KataDef
	return {
		Tosoku = true,
		Maai = 8,
		Weight = 1,
		YobiDosa = 0.6,
		Active = 0.9,
		Recovery = 1.2,
		Fumikomi = 2,
		Tsuibi = 20,
		Charge = if ogata == "Charge" then true else nil,
		MusouHatsudo = if ogata == "Musou" then true else nil,
		Hits = hits,
	}
end
local HITOTSU: { Config.HitDef } = {
	{ Shape = { Kind = "Box", Range = 8, Width = 6 }, Power = 1, Reaction = "Flinch", Knockback = 5 },
}
local RENZOKU: { Config.HitDef } = {
	{
		Shape = { Kind = "Sector", Radius = 12, Angle = 360, Height = 10 },
		Delay = 0.15,
		Repeat = 3,
		Interval = 0.3,
		Power = 1,
		Reaction = "Flinch",
		Knockback = 5,
	},
}

-- ステージ stageId の将の顔ぶれ（キャラクター ID → Jonin.Entry）
local function kaoBureOf(stageId: string): { [string]: Jonin.Entry }
	local haichi = Haichi.get(stageId) :: Haichi.Haichi
	local hyo: { [string]: Jonin.Entry } = {}
	for _, entry in Jonin.entriesOf(haichi, Stages.definitions[stageId]) do
		hyo[entry.id] = entry
	end
	return hyo
end

-- 全ステージの、全体に速い組の将（既定の組。#483）。人物 ID ごとに 1 つ（同じ ID は同じ型の表）。ID の順
local function binsokuShoOf(): { Jonin.Entry }
	local hyo: { [string]: Jonin.Entry } = {}
	for stageId, stage in Stages.definitions do
		local haichi = Haichi.get(stageId)
		if not haichi then
			continue
		end
		for _, entry in Jonin.entriesOf(haichi, stage) do
			if entry.tsuyosa == BINSOKU then
				hyo[entry.id] = entry
			end
		end
	end
	local list: { Jonin.Entry } = {}
	for _, entry in hyo do
		table.insert(list, entry)
	end
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	return list
end

-- 将 entry が出す型（人物の型と、仮の役の試験用の型。伊賀3 は仮の役の型を出撃から入れている）
local function kataListOf(entry: Jonin.Entry): { Kata.Entry }
	return Kata.listOf(entry.shuryo, nil, entry.id, true)
end

test(
	"写しは、等倍の間はそのまま、その後は速さの分だけ表の時間が速く進む。実時間へ戻す関数と逆になり、写しが無ければそのまま",
	function()
		expect(KataHayasa.motoOf(nil, 0.7)).toBe(0.7)
		expect(KataHayasa.jitsuOf(nil, 0.7)).toBe(0.7)
		-- 通常の型（等倍の間が無い）。全体が 2 倍
		local zentai: KataHayasa.Utsushi = { tobai = 0, hayasa = 2 }
		expect(KataHayasa.motoOf(zentai, 0)).toBe(0)
		expect(KataHayasa.motoOf(zentai, 0.25)).toBeNear(0.5, SA)
		expect(KataHayasa.jitsuOf(zentai, 0.5)).toBeNear(0.25, SA)
		-- 大技（予備動作 1 秒が等倍）。1 秒までは同じで、その後だけ 2 倍
		local ogata: KataHayasa.Utsushi = { tobai = 1, hayasa = 2 }
		expect(KataHayasa.motoOf(ogata, 0.4)).toBe(0.4)
		expect(KataHayasa.motoOf(ogata, 1)).toBe(1)
		expect(KataHayasa.motoOf(ogata, 1.5)).toBeNear(2, SA)
		expect(KataHayasa.jitsuOf(ogata, 0.4)).toBe(0.4)
		expect(KataHayasa.jitsuOf(ogata, 2)).toBeNear(1.5, SA)
		-- 行って戻ると元の秒（折れ目の前後どちらでも）
		for _, utsushi in { zentai, ogata, { tobai = 0.6, hayasa = 1.2 } } do
			for step = 0, 40 do
				local t = step * 0.1
				expect(KataHayasa.jitsuOf(utsushi, KataHayasa.motoOf(utsushi, t))).toBeNear(t, SA)
				expect(KataHayasa.motoOf(utsushi, KataHayasa.jitsuOf(utsushi, t))).toBeNear(t, SA)
			end
		end
		-- 区間の速さの比（向き直りの速さに掛ける）。等倍の間は 1、その後は速さ、またぐ区間はその間
		expect(KataHayasa.hiOf(nil, 0, 1)).toBe(1)
		expect(KataHayasa.hiOf(zentai, 0, 0.5)).toBeNear(2, SA)
		expect(KataHayasa.hiOf(ogata, 0, 0.8)).toBeNear(1, SA)
		expect(KataHayasa.hiOf(ogata, 1, 2)).toBeNear(2, SA)
		expect(KataHayasa.hiOf(ogata, 0, 2)).toBeNear(2 / 1.5, SA)
		expect(KataHayasa.hiOf(ogata, 0.5, 0.5)).toBe(1)
	end
)

test(
	"写しを作るのは速さが 1 でない時だけ。大技（無双乱舞とチャージ）は予備動作の間が等倍で、通常の型は等倍の間が無い",
	function()
		expect(KataHayasa.utsushiOf(false, 0.6, nil)).toBe(nil)
		expect(KataHayasa.utsushiOf(true, 0.6, 1)).toBe(nil)
		expect(KataHayasa.utsushiOf(true, 0.6, 0)).toBe(nil)
		expect(KataHayasa.utsushiOf(false, 0.6, 1.2)).toEqual({ tobai = 0, hayasa = 1.2 })
		expect(KataHayasa.utsushiOf(true, 0.6, 1.2)).toEqual({ tobai = 0.6, hayasa = 1.2 })
		-- 大技かどうかは型の欄で見分ける（人物では分けない）
		expect(KataHayasa.ogataKa(kataOf(nil, HITOTSU))).toBe(false)
		expect(KataHayasa.ogataKa(kataOf("Charge", HITOTSU))).toBe(true)
		expect(KataHayasa.ogataKa(kataOf("Musou", RENZOKU))).toBe(true)
		-- Kata の口も同じ写しを返す。攻撃の速さで割る型は、割った後の予備動作が等倍の間
		expect(Kata.utsushiOf(kataOf(nil, HITOTSU), 1, 1.5)).toEqual({ tobai = 0, hayasa = 1.5 })
		expect(Kata.utsushiOf(kataOf("Charge", HITOTSU), 3, 1.5)).toEqual({ tobai = 0.6, hayasa = 1.5 })
		local waru = kataOf("Charge", HITOTSU)
		waru.Tosoku = nil
		expect((Kata.utsushiOf(waru, 3, 1.5) :: KataHayasa.Utsushi).tobai).toBeNear(0.2, SA)
		expect(Kata.utsushiOf(waru, 3, nil)).toBe(nil)
		expect(Kata.utsushiOf(waru, 3, 1)).toBe(nil)
	end
)

test(
	"型の速さを渡すと、割らない型（Tosoku）も速くなる。通常の型は全体が、大技は予備動作の後だけが速さで割った秒になる",
	function()
		local hayasa = 1.5
		-- 通常の型
		local futsu = kataOf(nil, RENZOKU)
		local moto = Kata.timelineOf(futsu, 3)
		local hayai = Kata.timelineOf(futsu, 3, hayasa)
		-- 攻撃の速さでは割れない（今までどおり）
		expect(moto.Startup).toBe(futsu.YobiDosa)
		expect(hayai.Startup).toBeNear(moto.Startup / hayasa, SA)
		expect(hayai.Active).toBeNear(moto.Active / hayasa, SA)
		expect(hayai.Recovery).toBeNear(moto.Recovery / hayasa, SA)
		expect(hayai.CancelFrom).toBeNear(moto.CancelFrom / hayasa, SA)
		expect(ActionState.duration(hayai)).toBeNear(ActionState.duration(moto) / hayasa, SA)
		local motoHits, hayaiHits = ActionState.hits(moto), ActionState.hits(hayai)
		expect(#hayaiHits).toBe(3)
		for index, hit in hayaiHits do
			expect(hit.at).toBeNear(motoHits[index].at / hayasa, SA)
		end
		-- 大技。予備動作は同じで、判定の時刻は予備動作の後の分だけが縮む
		for _, shurui in { "Charge", "Musou" } do
			local ogata = kataOf(shurui, RENZOKU)
			local m = Kata.timelineOf(ogata, 3)
			local h = Kata.timelineOf(ogata, 3, hayasa)
			expect(h.Startup).toBe(m.Startup)
			expect(h.Active).toBeNear(m.Active / hayasa, SA)
			expect(h.Recovery).toBeNear(m.Recovery / hayasa, SA)
			expect(h.CancelFrom).toBeNear(m.Startup + (m.Active + m.Recovery) / hayasa, SA)
			local mh, hh = ActionState.hits(m), ActionState.hits(h)
			for index, hit in hh do
				expect(hit.at).toBeNear(m.Startup + (mh[index].at - m.Startup) / hayasa, SA)
			end
		end
		-- 攻撃の速さで割る型は、割った後に型の速さを掛ける
		local waru = kataOf(nil, HITOTSU)
		waru.Tosoku = nil
		expect(Kata.timelineOf(waru, 3, hayasa).Startup).toBeNear(futsu.YobiDosa / 3 / hayasa, SA)
		-- 速さが 1・無い時は、今までの呼び方と同じタイムライン。型の表は書き換えない
		expect(Kata.timelineOf(futsu, 3, 1)).toEqual(moto)
		expect(Kata.timelineOf(futsu, 3, nil)).toEqual(moto)
		expect(futsu.YobiDosa).toBe(0.6)
		expect(RENZOKU[1].Delay).toBe(0.15)
		expect(RENZOKU[1].Interval).toBe(0.3)
		-- 判定の形・威力・反応は同じ表（速さで変えない）
		local hit = (hayai.Hits :: { Config.HitDef })[1]
		expect(hit.Shape).toBe(RENZOKU[1].Shape)
		expect(hit.Repeat).toBe(3)
		expect(hit.Power).toBe(1)
		expect(hit.Reaction).toBe("Flinch")
		expect(hit.Delay :: number).toBeNear(0.15 / hayasa, SA)
		expect(hit.Interval :: number).toBeNear(0.3 / hayasa, SA)
	end
)

test(
	"踏み込みは、秒が縮んでも進む距離が同じで、区間は表の時間の同じ所に重なる。向き直りは縮んだ分だけ速くなる",
	function()
		local params = Config.Kata
		local hayasa = 1.5
		for _, shurui in { "Futsu", "Charge", "Musou" } do
			local def = kataOf(if shurui == "Futsu" then nil else shurui, RENZOKU)
			local utsushi = Kata.utsushiOf(def, 1, hayasa)
			local moto = Kata.timelineOf(def, 1)
			local hayai = Kata.timelineOf(def, 1, hayasa)
			local motoPlan, motoLock, motoBai = Kata.fumikomiOf(def, moto, params)
			local plan, lockAt, bai = Kata.fumikomiOf(def, hayai, params, utsushi)
			expect(motoBai).toBe(1)
			expect(#plan).toBe(#motoPlan)
			expect(#plan).toBe(3)
			expect(Fumikomi.total(plan)).toBe(Fumikomi.total(motoPlan))
			for index, kukan in plan do
				expect(kukan.distance).toBe(motoPlan[index].distance)
				expect(kukan.start).toBeNear(KataHayasa.jitsuOf(utsushi, motoPlan[index].start), SA)
				expect(kukan.finish).toBeNear(KataHayasa.jitsuOf(utsushi, motoPlan[index].finish), SA)
			end
			-- 判定の時刻ごとの、踏み込んだ距離は同じ（判定は同じ位置から出る）
			local motoHits, hits = ActionState.hits(moto), ActionState.hits(hayai)
			for index, hit in hits do
				expect(Fumikomi.offsetAt(plan, hit.at)).toBeNear(Fumikomi.offsetAt(motoPlan, motoHits[index].at), SA)
			end
			-- 狙いを固定する時刻も写し、固定までに向き直れる角度（速さ × 秒）は同じ
			expect(lockAt).toBeNear(KataHayasa.jitsuOf(utsushi, motoLock), SA)
			expect(motoLock > 0).toBe(true)
			expect(lockAt * bai).toBeNear(motoLock, SA)
			if shurui == "Futsu" then
				expect(bai).toBeNear(hayasa, SA)
			else
				-- 大技は予備動作の間に狙いを固定するので、向き直りは今の速さのまま
				expect(motoLock <= moto.Startup).toBe(true)
				expect(bai).toBeNear(1, SA)
				expect(lockAt).toBeNear(motoLock, SA)
			end
		end
	end
)

test(
	"型の速さは強さの組の欄（KataHayasa）。全体に速い組は 移動 1.2・型の速さ 1.2・型の間隔 1/1.2 を 1 か所に持ち、ほかの組と組の無い将は 1",
	function()
		expect(KataHayasa.KOMOKU).toBe("KataHayasa")
		local kumi = Config.Stats.TsuyosaKumi[BINSOKU]
		expect(kumi).toEqual({ WalkSpeed = 1.2, KataHayasa = 1.2, KataKankaku = 1 / 1.2 })
		expect(Kata.hayasaOf(BINSOKU)).toBe(1.2)
		expect(Kata.kankakuBairitsuOf(BINSOKU) * Kata.hayasaOf(BINSOKU)).toBeNear(1, SA)
		-- 体力・攻撃・防御・攻撃の速さ（AttackSpeed）は組に書かない
		for _, name in { "MaxHealth", "Attack", "Defense", "AttackSpeed" } do
			expect(kumi[name]).toBe(nil)
		end
		-- ほかの組は型の速さを持たない（強敵は今までどおり、攻撃の速さと間隔だけ）
		expect(Kata.hayasaOf(nil)).toBe(1)
		expect(Kata.hayasaOf("Inai")).toBe(1)
		for name, hoka in Config.Stats.TsuyosaKumi do
			if name ~= BINSOKU then
				expect({ name, hoka[KataHayasa.KOMOKU] } :: { any }).toEqual({ name, nil } :: { any })
				expect(Kata.hayasaOf(name)).toBe(1)
			end
		end
		expect(Config.Stats.TsuyosaKumi.Kyoteki).toEqual({ WalkSpeed = 1.6, AttackSpeed = 1.4, KataKankaku = 0.7 })
		-- 表を渡せば、どの組にも書ける。正でない値は 1
		local hyo = { Hayai = { KataHayasa = 2 }, Futsu = { Attack = 2 }, Hen = { KataHayasa = 0 } }
		expect(Kata.hayasaOf("Hayai", hyo)).toBe(2)
		expect(Kata.hayasaOf("Futsu", hyo)).toBe(1)
		expect(Kata.hayasaOf("Hen", hyo)).toBe(1)
		-- 能力値ではない（組に書いても能力値は変わらない）
		expect(Stats.isName(KataHayasa.KOMOKU)).toBe(false)
	end
)

test(
	"全体に速い組（既定の組。#483）が付くのは、敵軍の名前のある将と首領だけ。伊賀3 の 7 人と伊賀4 の 8 人に付き、狐白でない者は強敵の組のまま、名前の無い役と味方の将には付かない",
	function()
		local tsuita: { string } = {}
		local tsuita4: { string } = {}
		for stageId, stage in Stages.definitions do
			local haichi = Haichi.get(stageId)
			if not haichi then
				continue
			end
			for _, entry in Jonin.entriesOf(haichi, stage) do
				if entry.tsuyosa == BINSOKU then
					expect({ entry.id, Characters.yakuKa(entry.id), entry.gun } :: { any }).toEqual(
						{ entry.id, false, "Tekigun" } :: { any }
					)
					if stageId == "Iga3" then
						table.insert(tsuita, entry.id)
					elseif stageId == "Iga4" then
						table.insert(tsuita4, entry.id)
					end
				end
			end
		end
		table.sort(tsuita)
		expect(tsuita).toEqual(SHICHININ)
		table.sort(tsuita4)
		expect(tsuita4).toEqual(IGA4_NAMAE)
		local iga3 = kaoBureOf("Iga3")
		expect(iga3.KariGanziJo.shuryo).toBe(true)
		expect(iga3.KariKohakuJo.tsuyosa).toBe("Kyoteki")
		for _, id in { "KariKogaBan1", "KariKogaBan3", "KariKakomi1", "KariKakomi2" } do
			expect({ id, iga3[id] ~= nil, iga3[id].tsuyosa } :: { any }).toEqual({ id, true, nil } :: { any })
		end
		-- 伊賀3 の味方の将には付かない
		for id, entry in iga3 do
			if entry.gun == "Mikatagun" then
				expect({ id, entry.tsuyosa } :: { any }).toEqual({ id, nil } :: { any })
			end
		end
	end
)

test(
	"全体に速い組の将（伊賀1〜4 の名前のある敵将と首領。#483）は、通常の型の秒が 1/1.2、大技は予備動作が同じで後が 1/1.2。判定の実時間を写しで戻すと表の時刻と骨の動きの打つ時刻になる",
	function()
		local hayasa = Kata.hayasaOf(BINSOKU)
		for _, entry in binsokuShoOf() do
			local id = entry.id
			local jonin = Jonin.new(entry, { x = 0, z = 0 })
			expect(jonin.tsuyosa).toBe(BINSOKU)
			local attackSpeed = jonin.stats.AttackSpeed
			local futsu, ogata = 0, 0
			for _, kata in kataListOf(entry) do
				local def = kata.def
				local label = `{id} {kata.id}`
				local moto = Kata.timelineOf(def, attackSpeed)
				local hayai = Kata.timelineOf(def, attackSpeed, Kata.hayasaOf(jonin.tsuyosa))
				local utsushi = Kata.utsushiOf(def, attackSpeed, Kata.hayasaOf(jonin.tsuyosa))
				-- 人物ごとの骨の動きの型（Tosoku）は割らない型なので、組を付けない時の秒は表の秒。公開したクリップの型（伊賀1 の
				-- アウン・カルマ・アトザ）は攻撃の速さで割った秒で、クリップは型の長さに合わせて流す（JoninKotaiService の playMotion）
				local mei = Ugoki.kataMeiOf(id, kata.id)
				expect({ label, def.Tosoku == true } :: { any }).toEqual({ label, mei ~= nil } :: { any })
				expect(moto.Startup).toBeNear(if def.Tosoku then def.YobiDosa else def.YobiDosa / attackSpeed, SA)
				local motoHits, hits = ActionState.hits(moto), ActionState.hits(hayai)
				expect({ label, #hits } :: { any }).toEqual({ label, #motoHits } :: { any })
				if KataHayasa.ogataKa(def) then
					ogata += 1
					-- 予兆（予備動作）は今の長さ。その後の判定と後隙だけが 1/1.2
					expect({ label, hayai.Startup } :: { any }).toEqual({ label, moto.Startup } :: { any })
					expect((utsushi :: KataHayasa.Utsushi).tobai).toBe(moto.Startup)
					for index, hit in hits do
						expect(hit.at).toBeNear(moto.Startup + (motoHits[index].at - moto.Startup) / hayasa, SA)
						expect(hit.at >= moto.Startup).toBe(true)
					end
					expect(ActionState.duration(hayai)).toBeNear(
						moto.Startup + (moto.Active + moto.Recovery) / hayasa,
						SA
					)
				else
					futsu += 1
					expect(hayai.Startup).toBeNear(moto.Startup / hayasa, SA)
					expect((utsushi :: KataHayasa.Utsushi).tobai).toBe(0)
					for index, hit in hits do
						expect(hit.at).toBeNear(motoHits[index].at / hayasa, SA)
					end
					expect(ActionState.duration(hayai)).toBeNear(ActionState.duration(moto) / hayasa, SA)
				end
				expect(hayai.Active).toBeNear(moto.Active / hayasa, SA)
				expect(hayai.Recovery).toBeNear(moto.Recovery / hayasa, SA)
				expect(ActionState.duration(hayai) < ActionState.duration(moto)).toBe(true)
				-- 判定の実時間を、骨の動きを引くのと同じ写し（KataHayasa.motoOf）で戻すと、表の判定の時刻
				for index, hit in hits do
					expect(KataHayasa.motoOf(utsushi, hit.at)).toBeNear(motoHits[index].at, SA)
					-- 同じ判定（形・威力・反応）が同じ順に出る
					expect(hit.hit.Shape).toBe(motoHits[index].hit.Shape)
					expect(hit.hit.Power).toBe(motoHits[index].hit.Power)
					expect(hit.hit.Reaction).toBe(motoHits[index].hit.Reaction)
				end
				expect(KataHayasa.motoOf(utsushi, ActionState.duration(hayai))).toBeNear(ActionState.duration(moto), SA)
				-- 骨の動き。当たりの瞬間に、速さ 1 の時と同じ打つ姿（動きの utsu・utsuRetsu の秒）が来て、型の終わりに動きも終わる
				if not mei then
					continue
				end
				local clip = Ugoki.clipOf(id, mei)
				if not clip then
					error(`{label} の骨の動きが無い`)
				end
				expect(KataHayasa.motoOf(utsushi, ActionState.duration(hayai))).toBeNear(clip.length, 1e-6)
				if clip.utsu and hits[1] then
					expect(KataHayasa.motoOf(utsushi, hits[1].at)).toBeNear(clip.utsu, 1e-6)
				end
				for index, utsu in clip.utsuRetsu or {} do
					expect(KataHayasa.motoOf(utsushi, hits[index].at)).toBeNear(utsu, 1e-6)
				end
			end
			-- どの人物も、通常の型と大技の両方を持つ
			expect({ id, futsu >= 3, ogata >= 1 } :: { any }).toEqual({ id, true, true } :: { any })
		end
	end
)

test(
	"全体に速い組の将（伊賀1〜4 の名前のある敵将と首領。#483）は、踏み込む距離と判定の位置が同じ、飛ぶ物の速さと長さが同じ、型の間隔が 1/1.2、歩きが 1.2 倍。体力・攻撃・防御は同じ",
	function()
		local hayasa = Kata.hayasaOf(BINSOKU)
		local fumikomu, tobu = 0, 0
		for _, entry in binsokuShoOf() do
			local id = entry.id
			local jonin = Jonin.new(entry, { x = 0, z = 0 })
			local nashi = Jonin.new({
				id = entry.id,
				gun = entry.gun,
				butai = entry.butai,
				shuryo = entry.shuryo,
				kyoten = entry.kyoten,
				tsuyosa = nil,
			}, { x = 0, z = 0 })
			-- 歩きだけが 1.2 倍。ほかの能力値は組を付けない時と同じ
			expect(jonin.stats.WalkSpeed).toBeNear(nashi.stats.WalkSpeed * 1.2, SA)
			for _, name in { "MaxHealth", "Attack", "Defense", "AttackSpeed" } do
				expect({ id, name, (jonin.stats :: any)[name] } :: { any }).toEqual(
					{ id, name, (nashi.stats :: any)[name] } :: { any }
				)
			end
			-- 型の間隔は 1/1.2（組を付けない時の間隔と同じ乱数で比べる）
			local bairitsu = Kata.kankakuBairitsuOf(jonin.tsuyosa)
			for _, roll in { 0, 0.5, 0.99 } do
				local futsu = Kata.nextTime(0, roll, nil, Kata.kankakuBairitsuOf(nashi.tsuyosa))
				expect(Kata.nextTime(0, roll, nil, bairitsu)).toBeNear(futsu / hayasa, SA)
			end
			local attackSpeed = jonin.stats.AttackSpeed
			for _, kata in kataListOf(entry) do
				local def = kata.def
				local utsushi = Kata.utsushiOf(def, attackSpeed, hayasa)
				local moto = Kata.timelineOf(def, attackSpeed)
				local hayai = Kata.timelineOf(def, attackSpeed, hayasa)
				-- 踏み込み。距離は同じで、判定ごとに踏み込んだ後の位置も同じ
				local motoPlan, motoLock = Kata.fumikomiOf(def, moto)
				local plan, lockAt, bai = Kata.fumikomiOf(def, hayai, nil, utsushi)
				expect(#plan).toBe(#motoPlan)
				expect(Fumikomi.total(plan)).toBe(Fumikomi.total(motoPlan))
				local motoHits, hits = ActionState.hits(moto), ActionState.hits(hayai)
				for index, hit in hits do
					expect(Fumikomi.offsetAt(plan, hit.at)).toBeNear(
						Fumikomi.offsetAt(motoPlan, motoHits[index].at),
						SA
					)
				end
				if #plan > 0 then
					fumikomu += 1
				end
				-- 向き直れる角度（速さ × 固定までの秒）は同じ
				expect(lockAt * bai).toBeNear(motoLock, SA)
				-- 飛ぶ物（判定の直線に沿って飛ぶ見た目）は、数・向き・長さ・速さ・見た目が同じで、投げる時刻だけが写る
				local motoNage, nage = ShurikenMitame.nageOf(moto), ShurikenMitame.nageOf(hayai)
				expect(#nage).toBe(#motoNage)
				for index, item in nage do
					tobu += 1
					expect(item.speed).toBe(motoNage[index].speed)
					expect(item.length).toBe(motoNage[index].length)
					expect(item.yaw).toBe(motoNage[index].yaw)
					expect(item.mitame).toBe(motoNage[index].mitame)
					expect(item.at).toBeNear(KataHayasa.jitsuOf(utsushi, motoNage[index].at), SA)
					-- 飛び終える秒（直線の端に届くまで）も同じ
					expect(ShurikenMitame.jikanOf(item.length, item.speed)).toBe(
						ShurikenMitame.jikanOf(motoNage[index].length, motoNage[index].speed)
					)
				end
				-- 判定の形（速さ Speed を含む）は表のまま
				for index, hit in hayai.Hits or {} do
					expect(hit.Shape).toBe(def.Hits[index].Shape)
				end
				-- 型ごとの待ち（Machi・HajimeMachi）は縮めない
				expect(Kata.machiByoOf(def, id)).toBe(if def.Machi then def.Machi * Kata.machiBairitsuOf(id) else nil)
			end
		end
		-- 7 人の中に、踏み込む型と飛ぶ物のある型がある（確かめる中身が空でない）
		expect(fumikomu > 0).toBe(true)
		expect(tobu > 0).toBe(true)
	end
)

test(
	"組の無い将と速さの欄の無い組の将（狐白でない者、追手、名前の無い役、味方の将）は、型の秒・踏み込み・間隔・歩きが今までの呼び方と同じ",
	function()
		local kazu, kyoteki, onajiHyo = 0, 0, 0
		for stageId, stage in Stages.definitions do
			local haichi = Haichi.get(stageId)
			if not haichi then
				continue
			end
			for _, entry in Jonin.entriesOf(haichi, stage) do
				if entry.tsuyosa == BINSOKU then
					continue
				end
				local label = `{stageId} {entry.id}`
				local jonin = Jonin.new(entry, { x = 0, z = 0 })
				local hayasa = Kata.hayasaOf(jonin.tsuyosa)
				expect({ label, hayasa } :: { any }).toEqual({ label, 1 } :: { any })
				-- 歩きと間隔は、組の表の値だけで決まる（型の速さの欄は掛からない）
				local kumi = if entry.tsuyosa then Config.Stats.TsuyosaKumi[entry.tsuyosa] else nil
				local base = Stats.npcBaseOf(entry.shuryo, entry.id)
				expect(Stats.npcBaseOf(entry.shuryo, entry.id, entry.tsuyosa).WalkSpeed).toBeNear(
					base.WalkSpeed * (if kumi then kumi.WalkSpeed or 1 else 1),
					SA
				)
				expect(Kata.kankakuBairitsuOf(jonin.tsuyosa)).toBe(if kumi then kumi.KataKankaku or 1 else 1)
				local attackSpeed = jonin.stats.AttackSpeed
				for _, kata in kataListOf(entry) do
					kazu += 1
					local def = kata.def
					-- 今までの呼び方（攻撃の速さだけ）と同じタイムラインで、写しは無い
					local moto = Kata.timelineOf(def, attackSpeed)
					expect(Kata.utsushiOf(def, attackSpeed, hayasa)).toBe(nil)
					expect(Kata.timelineOf(def, attackSpeed, hayasa)).toEqual(moto)
					local motoPlan, motoLock = Kata.fumikomiOf(def, moto)
					local plan, lockAt, bai = Kata.fumikomiOf(def, moto, nil, Kata.utsushiOf(def, attackSpeed, hayasa))
					expect(plan).toEqual(motoPlan)
					expect(lockAt).toBe(motoLock)
					expect(bai).toBe(1)
					if entry.tsuyosa == "Kyoteki" then
						kyoteki += 1
					end
				end
			end
		end
		expect(kazu > 0).toBe(true)
		-- 狐白でない者（強敵の組）の型も数えた
		expect(kyoteki > 0).toBe(true)
		-- 岩爺・咲耶の型の表は、伊賀2・伊賀4 の同じ人物と同じ表のまま（表を写していない。速さは組で掛ける）
		local kojin = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
		for _, kumi in
			{
				{ "KariGanziJo", "KariGanzi", "KariGanziAto", "KariGanziRen" },
				{ "KariSakuyaJo", "KariSakuya", "KariSakuyaAto", "KariSakuyaRen" },
				{ "KariKohakuJo", "KariKohaku", "KariKohakuAto", "KariKohakuSai" },
			}
		do
			for index = 2, #kumi do
				if kojin[kumi[index]] then
					onajiHyo += 1
					expect({ kumi[index], kojin[kumi[index]] == kojin[kumi[1]] } :: { any }).toEqual(
						{ kumi[index], true } :: { any }
					)
				end
			end
		end
		expect(onajiHyo >= 3).toBe(true)
		-- 同じ表の型でも、組の無い出方は表の秒のまま、既定の組の伊賀3 の岩爺は速い
		local iga3 = kaoBureOf("Iga3")
		for _, kata in kataListOf(iga3.KariGanziJo) do
			local osoi = Kata.timelineOf(kata.def, 1, Kata.hayasaOf(nil))
			local hayai = Kata.timelineOf(kata.def, 1, Kata.hayasaOf(iga3.KariGanziJo.tsuyosa))
			expect(osoi.Startup).toBe(kata.def.YobiDosa)
			expect(osoi.Active).toBe(kata.def.Active)
			expect(osoi.Recovery).toBe(kata.def.Recovery)
			expect(ActionState.duration(hayai) < ActionState.duration(osoi)).toBe(true)
		end
	end
)

test(
	"型の見た目が持つ秒（Nokori・GamenByo・ShimeMachi）は同じ速さで縮めた写しで描く。当たりから届く秒 Nobi・大きさ・数・色は同じで、型の表は書き換えない",
	function()
		local hayasa = Kata.hayasaOf(BINSOKU)
		local kazu, shime = 0, 0
		for _, entry in binsokuShoOf() do
			for _, kata in kataListOf(entry) do
				local def = kata.def.Enshutsu
				if not def then
					continue
				end
				kazu += 1
				local mae = table.clone(def)
				local utsushi = KataEnshutsu.hayasaDe(def, hayasa)
				expect(utsushi ~= def).toBe(true)
				-- 飛ぶ物・広がる飾りの速さは変えない（#426 の PM判断 2026-12-08 13:15）
				expect(utsushi.Nobi).toBe(def.Nobi)
				expect(utsushi.Nokori).toBeNear(def.Nokori / hayasa, SA)
				expect(utsushi.GamenByo).toBeNear(def.GamenByo / hayasa, SA)
				if def.ShimeMachi then
					shime += 1
					expect(utsushi.ShimeMachi :: number).toBeNear(def.ShimeMachi / hayasa, SA)
				else
					expect(utsushi.ShimeMachi).toBe(nil)
				end
				for _, name in { "Kind", "Iro", "Iro2", "Kazu", "Nobi", "Gamen", "Yure", "Shime" } do
					expect({ kata.id, name, (utsushi :: any)[name] } :: { any }).toEqual(
						{ kata.id, name, (def :: any)[name] } :: { any }
					)
				end
				-- 元の定義は書き換えない。同じ定義と速さには同じ写しを返す（毎フレーム作り直さない）
				expect(def).toEqual(mae)
				expect(KataEnshutsu.hayasaDe(def, hayasa) == utsushi).toBe(true)
				-- 速さが 1・無い時は元の定義そのもの
				expect(KataEnshutsu.hayasaDe(def, 1) == def).toBe(true)
				expect(KataEnshutsu.hayasaDe(def, nil) == def).toBe(true)
				-- 当たりの見た目が次の判定までに広がりきる型は、縮めた後も広がりきる（判定の間隔も同じだけ縮む）
				local moto = ActionState.hits(Kata.timelineOf(kata.def, 1))
				local hayai = ActionState.hits(Kata.timelineOf(kata.def, 1, hayasa))
				for index = 2, #moto do
					local aida = moto[index].at - moto[index - 1].at
					if aida > 0 and def.Nobi < aida then
						expect(utsushi.Nobi < hayai[index].at - hayai[index - 1].at).toBe(true)
					end
				end
			end
		end
		expect(kazu > 0).toBe(true)
		expect(shime > 0).toBe(true)
	end
)

-- 伊賀3 の将 id の型 kataId（Kata.Entry）
local function iga3KataOf(id: string, kataId: string): Kata.Entry
	for _, kata in kataListOf(kaoBureOf("Iga3")[id]) do
		if kata.id == kataId then
			return kata
		end
	end
	error(`{id} の型 {kataId} が無い`)
end

-- 直線の判定（飛ぶ物）が、先 nagasa の所の相手に届くまでの、判定の時刻からの秒（HitShape.query の delay）。直線でなければ 0
local function hanteiTodokuOf(shapeDef: Config.ShapeDef, nagasa: number): number
	local shape = HitShape.fromDef(shapeDef, 8)
	local origin = { position = vector.create(0, 0, 0), look = vector.create(0, 0, -1) }
	local hits = HitShape.query(shape, origin, { { ref = 1, position = vector.create(0, 0, -nagasa), radius = 0 } })
	return if hits[1] then hits[1].delay else 0
end

test(
	"全体に速い組の将（伊賀3 の 7 人ほか。#483）の当たりの飾り（宇迦の焔札・コンガのつぶて・咲耶の乱舞の手裏剣ほか）の先は、速さ 1.2 でも判定の先と同じずれで届く。飛ぶ物の判定は直線の Speed のまま",
	function()
		local hayasa = Kata.hayasaOf(BINSOKU) :: number
		expect(hayasa).toBe(1.2)
		local mita: { [string]: boolean } = {}
		for _, entry in binsokuShoOf() do
			for _, kata in kataListOf(entry) do
				local def = kata.def.Enshutsu
				if not def then
					continue
				end
				local utsushi = KataEnshutsu.hayasaDe(def, hayasa)
				local moto = ActionState.hits(Kata.timelineOf(kata.def, 1))
				local hayai = ActionState.hits(Kata.timelineOf(kata.def, 1, hayasa))
				expect(#hayai).toBe(#moto)
				local hankei = KataEnshutsu.hankeiOf(kata.def) or 0
				for index = 1, #moto do
					local hit = kata.def.Hits[math.min(index, #kata.def.Hits)]
					-- 判定の先が届く時刻（直線は先まで Speed で飛ぶ。ほかの形は判定の時刻に全体へ）と、飾りの先が届く時刻
					-- （当たりの見た目は Nobi 秒で広がりきる。KataEnshutsu.hirogariOf）
					local hanteiMoto = moto[index].at + hanteiTodokuOf(hit.Shape, hankei)
					local hanteiHayai = hayai[index].at + hanteiTodokuOf(hit.Shape, hankei)
					local kazariMoto = moto[index].at + def.Nobi
					local kazariHayai = hayai[index].at + utsushi.Nobi
					local zure = math.abs((kazariHayai - hanteiHayai) - (kazariMoto - hanteiMoto))
					expect({ kata.id, index, zure < 1e-9 } :: { any }).toEqual({ kata.id, index, true } :: { any })
					expect(KataEnshutsu.hirogariOf(utsushi, utsushi.Nobi) :: number).toBeNear(1, SA)
					expect((KataEnshutsu.hirogariOf(utsushi, utsushi.Nobi * 0.9) :: number) < 1).toBe(true)
				end
				mita[kata.id] = true
			end
		end
		-- 本文の 3 つ（宇迦の焔札・扇、コンガの叩き割りのつぶて、咲耶の乱舞の放射の手裏剣）を通った
		for _, kataId in { "UkaHomuraOgi", "KongaTatakiwari", "SakuyaRanbu" } do
			expect({ kataId, mita[kataId] } :: { any }).toEqual({ kataId, true } :: { any })
		end
		-- 宇迦の札打ちは、飾りの札と判定の先が同時に届く（Nobi = 長さ / Speed）。速さ 1.2 でも同じ
		local fuda = iga3KataOf("KariUka", "UkaFudaUchi")
		local fudaShape = fuda.def.Hits[1].Shape
		local fudaEnshutsu = fuda.def.Enshutsu :: Config.KataEnshutsuDef
		expect(KataEnshutsu.hayasaDe(fudaEnshutsu, hayasa).Nobi).toBeNear(
			hanteiTodokuOf(fudaShape, fudaShape.Length :: number),
			1e-6
		)
		expect(fudaEnshutsu.Nobi).toBeNear(hanteiTodokuOf(fudaShape, fudaShape.Length :: number), 1e-6)
		-- 速さ 1 の時の値は今と同じ（写しを作らない）
		for _, kataId in { "UkaHomuraOgi", "KongaTatakiwari", "SakuyaRanbu", "UkaFudaUchi" } do
			local id = if string.sub(kataId, 1, 3) == "Uka"
				then "KariUka"
				elseif string.sub(kataId, 1, 5) == "Konga" then "KariKogaBan2"
				else "KariSakuyaJo"
			local def = iga3KataOf(id, kataId).def.Enshutsu :: Config.KataEnshutsuDef
			expect(KataEnshutsu.hayasaDe(def, 1) == def).toBe(true)
		end
	end
)

-- 判定に同心円の衝撃波（Nami）を持つ型の全部（人物の型・仮の役の型・上忍と首領の共通の型）。型 ID の順
local function namiKataList(): { Kata.Entry }
	local list: { Kata.Entry } = {}
	local mita: { [string]: boolean } = {}
	local function miru(hyo: { [string]: Config.KataDef }?)
		for id, def in hyo or {} do
			for _, hit in def.Hits do
				if hit.Nami and not mita[id] then
					mita[id] = true
					table.insert(list, Kata.get(id) :: Kata.Entry)
				end
			end
		end
	end
	local p = Config.Kata
	miru(p.Jonin)
	miru(p.Shuryo)
	for _, hyo in { p.Kojin or {}, p.MikataKojin or {} } do
		for _, kojin in hyo do
			miru(kojin)
		end
	end
	for _, kojin in if p.Kari then p.Kari.Kata else {} do
		miru(kojin)
	end
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	return list
end

-- 描き手のファイル path の関数 name の本文
local function kansuOf(path: string, name: string): string
	local fs = require("@lune/fs")
	local text = fs.readFile(path)
	local hajime = string.find(text, `local function {name}(`, 1, true) :: number
	local owari = string.find(text, "\nend\n", hajime, true) :: number
	return string.sub(text, hajime, owari)
end

test(
	"衝撃の輪（Nami）は型の速さで速くしない（#451）。速さ 1.2 でも輪の判定が外周に届く秒（判定の時刻から）は速さ 1 と同じで、予備動作・判定の時刻・全体は 1.2 倍のまま",
	function()
		local hayasa = Kata.hayasaOf(BINSOKU)
		expect(hayasa).toBe(1.2)
		local list = namiKataList()
		local ids: { string } = {}
		for _, kata in list do
			table.insert(ids, kata.id)
		end
		-- アトザの逢魔刻・コンガの地響き・於兎の百兎走
		expect(ids).toEqual({ "AtozaOmagatoki", "KongaJihibiki", "OtoUsagi" })
		for _, kata in list do
			for _, attackSpeed in { 1, 1.25 } do
				local moto = Kata.timelineOf(kata.def, attackSpeed)
				local hayai = Kata.timelineOf(kata.def, attackSpeed, hayasa)
				local byo = Kata.namiByoOf(kata.def, attackSpeed)
				-- 速さ 1 の波の秒は今までと同じ（攻撃の速さで割った Active）
				expect({ kata.id, attackSpeed, byo } :: { any }).toEqual(
					{ kata.id, attackSpeed, moto.Active } :: { any }
				)
				-- 予備動作・判定の時刻・全体は型の速さで縮む（大技は予備動作を縮めない）
				local tobai = if KataHayasa.ogataKa(kata.def) then moto.Startup else 0
				expect(hayai.Startup).toBeNear(tobai + (moto.Startup - tobai) / hayasa, SA)
				expect(hayai.Active).toBeNear(moto.Active / hayasa, SA)
				expect(ActionState.duration(hayai)).toBeNear(tobai + (ActionState.duration(moto) - tobai) / hayasa, SA)
				-- 輪が外周に届く時刻の、判定の時刻からの秒は同じ
				local owariMoto = Kata.namiOwariOf(moto, byo) :: number
				local owariHayai = Kata.namiOwariOf(hayai, byo) :: number
				local deruMoto = Kata.hitTimesOf(moto)[1][1]
				local deruHayai = Kata.hitTimesOf(hayai)[1][1]
				expect(owariHayai - deruHayai).toBeNear(owariMoto - deruMoto, SA)
				expect(owariHayai - deruHayai).toBeNear(byo, SA)
				-- 輪の先は byo 秒で外周に届き、その前は届かない
				local radius = kata.def.Hits[1].Shape.Radius :: number
				expect(Nami.hankeiOf(radius, byo, byo)).toBe(radius)
				expect(Nami.hankeiOf(radius, byo, byo * 0.9) < radius).toBe(true)
				-- 波は型が終わる前に外周に着く（型をやめると波も止まる）
				expect({ kata.id, attackSpeed, owariHayai <= ActionState.duration(hayai) } :: { any }).toEqual(
					{ kata.id, attackSpeed, true } :: { any }
				)
			end
		end
		-- 衝撃波の無い型は nil
		local kesa = Kata.get("Kesagiri") :: Kata.Entry
		expect(Kata.namiOwariOf(Kata.timelineOf(kesa.def), 1)).toBe(nil)
	end
)

test(
	"コンガの地響きの線とつぶて・於兎の百兎走の兎は、判定の衝撃の輪と同じ秒（型の速さを掛ける前の Active）で外周へ届く。飾りの先と判定の先が同じ時刻（#451）",
	function()
		local hayasa = Kata.hayasaOf(BINSOKU)
		for _, pair in { { "KariKogaBan2", "KongaJihibiki" }, { "KariOto", "OtoUsagi" } } do
			local kata = iga3KataOf(pair[1], pair[2])
			local def = kata.def.Enshutsu :: Config.KataEnshutsuDef
			-- 型の表では、飾りの届く秒 Nobi と波の広がる秒 Active が同じ
			expect(def.Nobi).toBe(kata.def.Active)
			for _, sokudo in { 1, hayasa } do
				local timeline = Kata.timelineOf(kata.def, 1, sokudo)
				-- 描き手が受け取る秒（KataEnshutsuController が bamen.namiByo に入れる）は型の速さで変わらない
				local namiByo = Kata.namiByoOf(kata.def, 1)
				expect(namiByo).toBe(def.Nobi)
				local deru = Kata.hitTimesOf(timeline)[1][1]
				-- 飾りの先は判定の時刻から namiByo 秒で外周に、判定の輪も同じ時刻に外周に
				expect(deru + namiByo).toBeNear(Kata.namiOwariOf(timeline, namiByo) :: number, SA)
			end
		end
		-- 描き手は bamen.namiByo で走らせ、写した後の Active・Nobi を読まない
		local jihibiki = kansuOf("src/client/KataEgaku/Konga.luau", "jihibiki")
		expect(string.find(jihibiki, "local nami = math.max(bamen.namiByo, 0.01)", 1, true) ~= nil).toBe(true)
		expect(string.find(jihibiki, "timeline.Active", 1, true)).toBe(nil)
		expect(string.find(jihibiki, "def.Nobi", 1, true)).toBe(nil)
		local hyaku = kansuOf("src/client/KataEgaku/Oto.luau", "hyakuAtari")
		expect(string.find(hyaku, "local active = math.max(bamen.namiByo, 0.1)", 1, true) ~= nil).toBe(true)
		expect(string.find(hyaku, "timeline.Active", 1, true)).toBe(nil)
		local fs = require("@lune/fs")
		local seigyo = fs.readFile("src/client/Controllers/KataEnshutsuController.luau")
		expect(
			string.find(
				seigyo,
				'namiByo = Kata.namiByoOf(entry.def, if type(bai) == "number" then bai else 1),',
				1,
				true
			) ~= nil
		).toBe(true)
		-- サーバーの波も同じ秒で広げる
		local nami = kansuOf("src/server/Services/JoninKotaiService.luau", "namiWoHashiraseru")
		expect(string.find(nami, "local byo = run.namiByo or run.timeline.Active", 1, true) ~= nil).toBe(true)
		expect(string.find(nami, "Nami.hankeiOf(shape.outer, byo, ima - hajime)", 1, true) ~= nil).toBe(true)
		local server = fs.readFile("src/server/Services/JoninKotaiService.luau")
		expect(string.find(server, "namiByo = Kata.namiByoOf(entry.def, jonin.stats.AttackSpeed),", 1, true) ~= nil).toBe(
			true
		)
	end
)

test(
	"個体の Attribute に写しを書いて読むと同じ写しになる。等倍の型では消す（前の型の写しを残さない）",
	function()
		local atai: { [string]: any } = {}
		local model = {
			SetAttribute = function(_self: any, name: string, value: any)
				atai[name] = value
			end,
			GetAttribute = function(_self: any, name: string): any
				return atai[name]
			end,
		}
		expect(KataHayasa.yomu(model)).toBe(nil)
		expect(Kata.kotaiHayasaOf(model)).toBe(nil)
		-- 大技
		KataHayasa.kaku(model, { tobai = 2.2, hayasa = 1.2 })
		expect(atai).toEqual({ [KataHayasa.HAYASA] = 1.2, [KataHayasa.TOBAI] = 2.2 })
		expect(KataHayasa.yomu(model)).toEqual({ tobai = 2.2, hayasa = 1.2 })
		expect(Kata.kotaiHayasaOf(model)).toBe(1.2)
		-- 次の通常の型（等倍の間を残さない）
		KataHayasa.kaku(model, { tobai = 0, hayasa = 1.2 })
		expect(atai).toEqual({ [KataHayasa.HAYASA] = 1.2 })
		expect(KataHayasa.yomu(model)).toEqual({ tobai = 0, hayasa = 1.2 })
		-- 等倍の型
		KataHayasa.kaku(model, nil)
		expect(atai).toEqual({})
		expect(KataHayasa.yomu(model)).toBe(nil)
		-- 描く側は、個体の速さを Kata.timelineOf に渡せば、サーバーが使った写しと同じ秒になる
		local def = kataOf("Musou", RENZOKU)
		KataHayasa.kaku(model, Kata.utsushiOf(def, 1, 1.5))
		expect(Kata.timelineOf(def, 1, Kata.kotaiHayasaOf(model))).toEqual(Kata.timelineOf(def, 1, 1.5))
		expect(KataHayasa.yomu(model)).toEqual(Kata.utsushiOf(def, 1, 1.5))
	end
)

test(
	"骨の動き・型の見た目を描く側とサーバーは、同じ写しの口を通る（表の秒を直に読んで時刻を決めない）",
	function()
		local fs = require("@lune/fs")
		local function yomu(path: string): string
			return fs.readFile(path)
		end
		local function aru(text: string, sagasu: string): boolean
			return string.find(text, sagasu, 1, true) ~= nil
		end
		-- 骨の動きは、判定の秒を作るのと同じモジュールの写しで動きの秒を引く
		local ugoki = yomu("src/client/Controllers/UgokiController.luau")
		expect(aru(ugoki, "current.t = KataHayasa.motoOf(current.utsushi, serverNow - at)")).toBe(true)
		expect(aru(ugoki, "current.t = serverNow - at")).toBe(false)
		expect(aru(yomu("src/shared/Kata.luau"), "return KataHayasa.timelineOf(moto, KataHayasa.utsushiOf(")).toBe(true)
		-- 型の秒を個体の Attribute から引き直す描く側は、どれも個体の型の速さを渡す
		for _, name in { "KataEnshutsu", "Kusari", "Kyojin", "Omagatoki", "Yami" } do
			local text = yomu(`src/client/Controllers/{name}Controller.luau`)
			local yobu, watasu = 0, 0
			for _ in string.gmatch(text, "Kata%.timelineOf%(") do
				yobu += 1
			end
			for _ in string.gmatch(text, "Kata%.kotaiHayasaOf%(") do
				watasu += 1
			end
			expect({ name, yobu, watasu } :: { any }).toEqual({ name, 1, 1 } :: { any })
		end
		-- 型の見た目は、縮めた定義を描き手へ渡す
		expect(
			aru(yomu("src/client/Controllers/KataEnshutsuController.luau"), "def = KataEnshutsu.hayasaDe(def, hayasa)")
		).toBe(true)
		-- 人物ごとの描き手は、型の表の秒（YobiDosa・Active・Recovery・判定の Delay・Interval）を直に読まない
		-- （秒は bamen.timeline と bamen.def から読む。KataEgakuDogu.luau）
		local egakite = 0
		for _, name in fs.readDir("src/client/KataEgaku") do
			if not string.match(name, "%.luau$") then
				continue
			end
			egakite += 1
			local text = yomu(`src/client/KataEgaku/{name}`)
			for _, kagi in { "%.YobiDosa", "kata%.Active", "kata%.Recovery", "%.Delay", "%.Interval" } do
				expect({ name, kagi, string.find(text, kagi) } :: { any }).toEqual({ name, kagi, nil } :: { any })
			end
		end
		expect(egakite >= 5).toBe(true)
		-- サーバーは、将の個体の型を出す時に必ず写しを書く口（kataTimelineOf）を通る
		local kotai = yomu("src/server/Services/JoninKotaiService.luau")
		expect(aru(kotai, "local timeline, utsushi = JoninKotaiService.kataTimelineOf(kotai, jonin, entry)")).toBe(true)
		expect(aru(kotai, "local timeline = JoninKotaiService.kataTimelineOf(kotai, jonin, entry)")).toBe(true)
		expect(aru(kotai, "Kata.timelineOf(entry.def, jonin.stats.AttackSpeed)")).toBe(false)
		expect(
			aru(yomu("src/server/Services/TsuijuService.luau"), "Kata.timelineOf(entry.def, jonin.stats.AttackSpeed)")
		).toBe(false)
	end
)

-- 型の表の全部（人物の型・仮の役の型・上忍と首領の共通の型）。型 ID の順
local function subeteKataList(): { Kata.Entry }
	local list: { Kata.Entry } = {}
	local mita: { [string]: boolean } = {}
	local function miru(hyo: { [string]: Config.KataDef }?)
		for id in hyo or {} do
			if not mita[id] then
				mita[id] = true
				table.insert(list, Kata.get(id) :: Kata.Entry)
			end
		end
	end
	local p = Config.Kata
	miru(p.Jonin)
	miru(p.Shuryo)
	for _, hyo in { p.Kojin or {}, p.MikataKojin or {} } do
		for _, kojin in hyo do
			miru(kojin)
		end
	end
	for _, kojin in if p.Kari then p.Kari.Kata else {} do
		miru(kojin)
	end
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	return list
end

test(
	"輪のある型は、踏ん張り（taeruMade）と無双の無敵を輪が外周に着く時刻まで延ばす。型の速さ 1.2 でも 1 と同じで、輪の無い型は判定の終わりのまま（#451）",
	function()
		local hayasa = Kata.hayasaOf(BINSOKU)
		local nami: { [string]: boolean } = {}
		for _, kata in namiKataList() do
			nami[kata.id] = true
			for _, attackSpeed in { 1, 1.25 } do
				for _, sokudo in { 1, hayasa } do
					local timeline = Kata.timelineOf(kata.def, attackSpeed, sokudo)
					local owari = Kata.hanteiOwariOf(kata.def, timeline, attackSpeed)
					local gaishu = Kata.namiOwariOf(timeline, Kata.namiByoOf(kata.def, attackSpeed)) :: number
					local mei = { kata.id, attackSpeed, sokudo } :: { any }
					-- 外周に着く秒まで踏ん張り、型が終わる前に切れる
					expect({ mei, owari >= gaishu - SA } :: { any }).toEqual({ mei, true } :: { any })
					expect({ mei, owari >= timeline.Startup + timeline.Active - SA } :: { any }).toEqual(
						{ mei, true } :: { any }
					)
					expect({ mei, owari <= ActionState.duration(timeline) } :: { any }).toEqual(
						{ mei, true } :: { any }
					)
					-- 耐える型（Taeru）は、出した時から owari 秒まで踏ん張る（Hirumi.kataTaeruMade に渡す値）
					local made = Hirumi.kataTaeruMade(Hirumi.new(), 10, kata.def.Taeru == true, owari)
					if kata.def.Taeru then
						expect({ mei, (made :: number) - 10 >= gaishu - SA } :: { any }).toEqual(
							{ mei, true } :: { any }
						)
					end
				end
				-- 速さ 1.2 の踏ん張りの、判定の時刻から外周までの残りは、速さ 1 と同じ
				local moto = Kata.timelineOf(kata.def, attackSpeed)
				local hayai = Kata.timelineOf(kata.def, attackSpeed, hayasa)
				expect(Kata.hanteiOwariOf(kata.def, hayai, attackSpeed) - Kata.hitTimesOf(hayai)[1][1]).toBeNear(
					Kata.hanteiOwariOf(kata.def, moto, attackSpeed) - Kata.hitTimesOf(moto)[1][1],
					SA
				)
			end
		end
		-- 輪の無い型は今までどおり Startup + Active
		local kazu = 0
		for _, kata in subeteKataList() do
			if nami[kata.id] then
				continue
			end
			for _, attackSpeed in { 1, 1.25 } do
				for _, sokudo in { 1, hayasa } do
					local timeline = Kata.timelineOf(kata.def, attackSpeed, sokudo)
					expect(Kata.hanteiOwariOf(kata.def, timeline, attackSpeed)).toBe(timeline.Startup + timeline.Active)
				end
			end
			kazu += 1
		end
		expect(kazu > 10).toBe(true)
		-- サーバーの上忍の個体は、型を出す時（startRun）と反撃のチャージで、この秒を踏ん張りの終わりにする（無双の無敵と
		-- はめの飛ばされ直さない間は run.taeruMade を読む）
		local fs = require("@lune/fs")
		local server = fs.readFile("src/server/Services/JoninKotaiService.luau")
		expect(string.find(server, "Kata.hanteiOwariOf(entry.def, timeline, jonin.stats.AttackSpeed)", 1, true) ~= nil).toBe(
			true
		)
		expect(
			string.find(
				server,
				"run.taeruMade = run.startedAt + Kata.hanteiOwariOf(charge.def, run.timeline, jonin.stats.AttackSpeed)",
				1,
				true
			) ~= nil
		).toBe(true)
		expect(string.find(server, "run.startedAt + run.timeline.Startup + run.timeline.Active", 1, true)).toBe(nil)
		expect(string.find(server, 'JoninService.setMuteki(kotai.id, "Musou", run.taeruMade)', 1, true) ~= nil).toBe(
			true
		)
	end
)

test(
	"伊賀4 の孫市・弁天の型（#409・#410）は、伊賀4 の将の攻撃の速さ（孫市は首領の 1.44）でも予兆・判定・後隙が表の秒（Tosoku）",
	function()
		local iga4 = kaoBureOf("Iga4")
		local yobi: { [string]: number } = {}
		for _, id in { "KariMagoichi", "KariBenten" } do
			local entry = iga4[id]
			local jonin = Jonin.new(entry, { x = 0, z = 0 })
			-- 伊賀3 の名前のある敵将と同じ全体に速い組（#483）
			expect({ id, jonin.tsuyosa } :: { any }).toEqual({ id, BINSOKU } :: { any })
			local attackSpeed = jonin.stats.AttackSpeed
			local list = kataListOf(entry)
			expect(#list).toBe(6)
			for _, kata in list do
				local def = kata.def
				local label = `{id} {kata.id}`
				expect({ label, def.Tosoku } :: { any }).toEqual({ label, true } :: { any })
				-- 速い組の写しを掛ける前（表の秒のまま。攻撃の速さで割らない）
				local timeline = Kata.timelineOf(def, attackSpeed)
				expect({ label, timeline.Startup } :: { any }).toEqual({ label, def.YobiDosa } :: { any })
				expect({ label, timeline.Active } :: { any }).toEqual({ label, def.Active } :: { any })
				expect({ label, timeline.Recovery } :: { any }).toEqual({ label, def.Recovery } :: { any })
				yobi[kata.id] = timeline.Startup
				-- 速い組の後: 大技と狙撃（ogataKa）は予備動作が表の秒のまま、ほかは 1/1.2
				local hayai = Kata.timelineOf(def, attackSpeed, Kata.hayasaOf(jonin.tsuyosa))
				local kitai = if KataHayasa.ogataKa(def) then def.YobiDosa else def.YobiDosa / 1.2
				expect({ label, hayai.Startup } :: { any }).toEqual({ label, kitai } :: { any })
			end
		end
		expect(Jonin.new(iga4.KariMagoichi, { x = 0, z = 0 }).stats.AttackSpeed).toBeNear(1.44, SA)
		-- 予兆の秒（確認表の値）
		expect(yobi).toEqual({
			MagoichiJudai = 0.45,
			MagoichiNicho = 0.35,
			MagoichiRensha = 0.6,
			MagoichiKomeuchi = 1.2,
			MagoichiSogeki = 3,
			MagoichiRanbu = 2,
			BentenBachi = 0.4,
			BentenKaeshi = 0.35,
			BentenTsurune = 0.6,
			BentenGenha = 1.2,
			BentenNorito = 2,
			BentenRanbu = 2,
		})
	end
)
