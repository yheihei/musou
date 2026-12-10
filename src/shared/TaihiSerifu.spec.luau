--!strict
local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local KaseiJonin = require("./KaseiJonin")
local ObiJun = require("./ObiJun")
local Serifu = require("./Serifu")
local Stages = require("./Stages")
local TaihiSerifu = require("./TaihiSerifu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- いつも候補の先頭を選ぶ
local function first(_n: number): number
	return 1
end

-- いつも候補の末尾を選ぶ
local function last(n: number): number
	return n
end

local function idOf(line: TaihiSerifu.Line?): string?
	return if line then line.id else nil
end

local function textsOf(lines: { TaihiSerifu.Line }): { [string]: boolean }
	local result = {}
	for _, line in lines do
		result[line.id] = true
	end
	return result
end

test("組に誤りが無い（文・表情・本数）", function()
	expect(TaihiSerifu.check()).toEqual({})
end)

-- 戦場に出る上忍（配置の表の上忍と、出撃の時に足す加勢の上忍。首領は除く）のうち、組の表 kumiOf から組を引けないか
-- （人物で引く。TaihiSerifu.kumiNameOf）、クランの組
-- （Iga・Fuma）が本人のクランと違う上忍の ID（重なりなし、ID の順）と、見た上忍の数（ステージごとに数える）、見た加勢の上忍の
-- ID。加勢の上忍は配置の表に書かないので（Haichi.KASEI_BUTAI_PREFIX）、足す人数が一番多い人数で出撃した配置
-- （KaseiJonin.haichiOf）を見る（#219。前は配置の表だけを見て、加勢の上忍の書き漏れに気付かなかった）
-- 組を持たないまま部隊の将として出る上忍（ステージ ID → キャラクター ID）。伊賀3 の骨組み（#159）のアトザだけ。アトザは
-- 伊賀1 では首領で、組が無いので最終離脱の行を出さない（下の「組の無いキャラクターは台詞を出さない」と Mokuhyo.spec）。組は
-- 人物で引くので、伊賀3 のために足すと伊賀1 も変わる。伊賀3 のアトザは、台詞を決めるまで退避の台詞を出さない
-- 伊賀4（#399）のアトザも同じ（伊賀3・伊賀4 のアトザは、どちらもステージの組で引く。#252・#484）。伊賀4 の雑賀の敵将 4 人
-- （久遠のほか。久遠は #484 で人物の組 Kuon）と鉄砲頭 8 人は、組がまだ無い（退避の台詞を出さない）
local KUMI_MADA: { [string]: { [string]: boolean } } = {
	Iga3 = { Atoza = true },
	Iga4 = {
		Atoza = true,
		KariBenten = true,
		KariNagisa = true,
		KariIchiya = true,
		KariSeori = true,
		KariTeppo1 = true,
		KariTeppo2 = true,
		KariTeppo3 = true,
		KariTeppo4 = true,
		KariTeppo5 = true,
		KariTeppo6 = true,
		KariTeppo7 = true,
		KariTeppo8 = true,
		-- 祭壇の灯を壊しに来る隊の将（#405。名の無い雑賀の上忍）
		KariFuse = true,
		KariBetsu = true,
		KariYobi = true,
		KariKage1 = true,
		KariKage2 = true,
		-- 罠の窮地の伏兵の頭（#407。名の無い雑賀の上忍）
		KariFuseKusa = true,
		KariFuseSawa = true,
		KariKuonFuse1 = true,
		KariKuonFuse2 = true,
		KariKuonFuse3 = true,
	},
}

local function moreOf(kumiOf: { [string]: string }): ({ string }, number, { [string]: boolean })
	local more: { [string]: boolean } = {}
	local kasei: { [string]: boolean } = {}
	local count = 0
	for stageId, haichi in Haichi.definitions do
		local stage = Stages.get(stageId)
		if not stage then
			continue
		end
		for _, butai in KaseiJonin.haichiOf(haichi, #Config.KaseiJonin.Ninzu, nil, stage).butai do
			local jonin = butai.jonin
			if not jonin or jonin == stage.shuryo.mikatagun or jonin == stage.shuryo.tekigun then
				continue
			end
			if KUMI_MADA[stageId] and KUMI_MADA[stageId][jonin] then
				-- 組が付いたら、この表から外す
				expect(TaihiSerifu.kumiNameOf(jonin, kumiOf)).toBe(nil)
				continue
			end
			count += 1
			if KaseiJonin.isJonin(jonin) then
				kasei[jonin] = true
			end
			local name = TaihiSerifu.kumiNameOf(jonin, kumiOf)
			local character = Characters.get(jonin)
			local clanChigai = character ~= nil and (name == "Iga" or name == "Fuma") and character.clan ~= name
			if name == nil or character == nil or clanChigai then
				more[jonin] = true
			end
		end
	end
	local list = {}
	for id in more do
		table.insert(list, id)
	end
	table.sort(list)
	return list, count, kasei
end

test(
	"戦場に出る敵味方の上忍は全員、自分のクランの組を持つ（配置の上忍と加勢の上忍。#219）",
	function()
		local more, count, kasei = moreOf(TaihiSerifu.kumiOfJonin)
		expect(more).toEqual({})
		expect(count > 0).toBe(true)
		-- 加勢の上忍も全員見ている（見ていなければ、この検査は書き漏れに気付けない）
		for _, id in KaseiJonin.joninIds do
			expect(kasei[id]).toBe(true)
			-- 名の無い敵の上忍と同じ組（#219 の PM判断 2026-12-01。試験の上忍と同じ扱い）
			expect(TaihiSerifu.kumiOfJonin[id]).toBe("Fuma")
			local state = TaihiSerifu.new()
			expect(TaihiSerifu.isTaihi(idOf(TaihiSerifu.erabu(state, id, "Ikiteru", "Taihi", first)) :: string)).toBe(
				true
			)
			expect(TaihiSerifu.isSaigo(idOf(TaihiSerifu.erabu(state, id, "Taihi", "Tettai", first)) :: string)).toBe(
				true
			)
		end
	end
)

test("加勢の上忍を組の表から外すと、漏れの検査に掛かる（#219）", function()
	for _, id in KaseiJonin.joninIds do
		local kumiOf = table.clone(TaihiSerifu.kumiOfJonin)
		kumiOf[id] = nil
		expect((moreOf(kumiOf))).toEqual({ id })
	end
	local kumiOf = table.clone(TaihiSerifu.kumiOfJonin)
	for _, id in KaseiJonin.joninIds do
		kumiOf[id] = nil
	end
	expect((moreOf(kumiOf))).toEqual(KaseiJonin.joninIds)
	-- クランと違う組を指しても掛かる
	kumiOf = table.clone(TaihiSerifu.kumiOfJonin)
	kumiOf.KaseiJonin1 = "Iga"
	expect((moreOf(kumiOf))).toEqual({ "KaseiJonin1" })
end)

-- 伊賀2 の新しい配置の岩爺と咲耶の、どの出会いの ID も（#229。無限の追手は最初の出会いと同じ ID）
-- 伊賀3 の甲賀の城の岩爺・咲耶（KariGanziJo・KariSakuyaJo。#159）も同じ人物の別の出会い
-- 伊賀4 の連合軍の岩爺・咲耶（KariGanziRen・KariSakuyaRen。#362）も同じ
local GANZI =
	{ "KariGanzi", "KariGanziAto", "KariGanziGen1", "KariGanziGen2", "KariGanziGen3", "KariGanziJo", "KariGanziRen" }
local SAKUYA = { "KariSakuya", "KariSakuyaAto", "KariSakuyaJo", "KariSakuyaRen" }
-- 狐白の、どの出会いの ID も（#230。無限の追手は最初の出会いと同じ ID）
local KOHAKU = { "KariKohaku", "KariKohakuAto" }

test(
	"組は人物で引く。別の出会いの ID は表に書かなくても、最初の出会いと同じ組（#229 の PM判断 2026-12-01）",
	function()
		for _, id in GANZI do
			expect(Characters.honninOf(id)).toBe("KariGanzi")
			expect(TaihiSerifu.kumiNameOf(id)).toBe("Ganzi")
		end
		for _, id in SAKUYA do
			expect(Characters.honninOf(id)).toBe("KariSakuya")
			expect(TaihiSerifu.kumiNameOf(id)).toBe("Sakuya")
		end
		-- 狐白の 2 度目の出会いも、最初の出会いと同じ組（#230）
		for _, id in KOHAKU do
			expect(Characters.honninOf(id)).toBe("KariKohaku")
			expect(TaihiSerifu.kumiNameOf(id)).toBe("Kohaku")
		end
		-- 表には人物の ID だけを書く（出会いを足しても書き足さない）
		for id in TaihiSerifu.kumiOfJonin do
			expect(Characters.honninOf(id)).toBe(id)
		end
		-- 別の出会いと書いていない ID は、今までどおりその ID で引く。組の無い ID・定義に無い ID は nil
		expect(TaihiSerifu.kumiNameOf("Aun")).toBe("Aun")
		expect(TaihiSerifu.kumiNameOf("ShikenJonin3")).toBe("Iga")
		expect(TaihiSerifu.kumiNameOf("KariGoei1")).toBe("Fuma")
		expect(TaihiSerifu.kumiNameOf("Hayate")).toBe(nil)
		expect(TaihiSerifu.kumiNameOf("Inai")).toBe(nil)
		-- 渡した表で引ける（人物の行を外すと、どの出会いも引けず、漏れの検査に掛かる）
		local kumiOf = table.clone(TaihiSerifu.kumiOfJonin)
		kumiOf.KariGanzi = nil
		for _, id in GANZI do
			expect(TaihiSerifu.kumiNameOf(id, kumiOf)).toBe(nil)
		end
		-- 漏れの検査は配置の部隊の上忍を見る。伊賀3 の岩爺（KariGanziJo）は敵軍の首領で部隊の将でないので（#265）、出ない
		local butaiNoGanzi = table.clone(GANZI)
		table.remove(butaiNoGanzi, table.find(butaiNoGanzi, "KariGanziJo") :: number)
		expect((moreOf(kumiOf))).toEqual(butaiNoGanzi)
		-- 別の出会いの ID を表に書くと、誤りに出る（書いても使われない）
		local kumiOfJonin = TaihiSerifu.kumiOfJonin
		kumiOfJonin.KariGanziAto = "Fuma"
		local problems = TaihiSerifu.check()
		local kumiName = TaihiSerifu.kumiNameOf("KariGanziAto")
		kumiOfJonin.KariGanziAto = nil
		expect(#problems).toBe(1)
		expect(string.find(problems[1], "KariGanziAto は KariGanzi の別の出会い", 1, true) ~= nil).toBe(true)
		expect(kumiName).toBe("Ganzi")
		expect(TaihiSerifu.check()).toEqual({})
	end
)

test(
	"岩爺と咲耶は、どの出会いでも、一時退避でも最終離脱でも、元気なく「一時撤退する...」と言う（#229。本人の依頼 2026-12-01）",
	function()
		local BUN = "一時撤退する..."
		for kumiName, ids in { Ganzi = GANZI, Sakuya = SAKUYA } do
			local kumi = TaihiSerifu.kumi[kumiName]
			-- 文は 1 本ずつ。戻るとは約束しない文で、表情は元気の無い顔。一時退避と最終離脱は、同じ文でも別の ID
			expect(kumi.shibori).toBe(true)
			expect(#kumi.taihi).toBe(1)
			expect(#kumi.saigo).toBe(1)
			expect(kumi.taihi[1].modoru).toBe(nil)
			expect(kumi.taihi[1].id ~= kumi.saigo[1].id).toBe(true)
			expect(TaihiSerifu.isTaihi(kumi.taihi[1].id) and not TaihiSerifu.isSaigo(kumi.taihi[1].id)).toBe(true)
			expect(TaihiSerifu.isSaigo(kumi.saigo[1].id) and not TaihiSerifu.isTaihi(kumi.saigo[1].id)).toBe(true)
			for _, line in { kumi.taihi[1], kumi.saigo[1] } do
				expect(Serifu.textOf(line.id)).toBe(BUN)
				expect(line.hyojo).toBe("Kumon")
				-- 無言の字幕（「...」だけの文）ではない
				expect(Serifu.isMugonJimaku(line.id)).toBe(false)
			end
			-- 同じ出撃の中で、全部の出会いが続けて倒れても、どの移りでも同じ文（1 本なので、直前と同じ文を避けない）
			local state = TaihiSerifu.new()
			for _, id in ids do
				for _, rand in { first, last } do
					for _, ima in { "Taihi", "Fuka" } do
						local line = TaihiSerifu.erabu(state, id, "Ikiteru", ima :: any, rand) :: TaihiSerifu.Line
						expect(line.id).toBe(kumi.taihi[1].id)
						expect(line.hyojo).toBe("Kumon")
						expect(TaihiSerifu.erabu(state, id, ima :: any, "Ikiteru", rand)).toBe(nil)
					end
				end
				-- 伊賀2 の敵の将は予備兵なし（Stages.luau の tekiHojuNashi）なので、倒すと Fuka、兵が尽きると Tettai
				expect(idOf(TaihiSerifu.erabu(state, id, "Ikiteru", "Fuka", first))).toBe(kumi.taihi[1].id)
				local saigo = TaihiSerifu.erabu(state, id, "Fuka", "Tettai", first) :: TaihiSerifu.Line
				expect(saigo.id).toBe(kumi.saigo[1].id)
				expect(saigo.hyojo).toBe("Kumon")
				expect(TaihiSerifu.erabu(state, id, "Fuka", "Tettai", first)).toBe(nil)
			end
			-- 直接の退場（Ikiteru → Tettai）でも言う
			local direct = TaihiSerifu.new()
			expect(idOf(TaihiSerifu.erabu(direct, ids[1], "Ikiteru", "Tettai", last))).toBe(kumi.saigo[1].id)
		end
		-- 伊賀2 の新しい配置は、3 人とも黙らせていない
		for _, id in { "KariGanzi", "KariSakuya", "KariKohaku", "KariGanziAto", "KariSakuyaAto", "KariKohakuAto" } do
			expect(Stages.mugonKa("Iga2Shin", id)).toBe(false)
		end
		-- 名の無い風魔の上忍の組は変えていない（岩爺の護衛・追手・無限の追手の名の無い上忍）
		for _, id in { "KariGoei1", "KariGoei2", "KariOite1", "KariOite2", "KariOite3", "KariMugen1", "KariMugen2" } do
			expect(TaihiSerifu.kumiNameOf(id)).toBe("Fuma")
		end
		expect(TaihiSerifu.kumi.Fuma.shibori).toBe(nil)
		expect(#TaihiSerifu.kumi.Fuma.taihi).toBe(3)
	end
)

test(
	"狐白は、どの出会いでも、倒された時に狐白の台詞を言う（#230 の PM判断 2026-12-01。開発の仮の文）",
	function()
		local kumi = TaihiSerifu.kumi.Kohaku
		-- 文と表情は #230 の PM判断のとおり（本人が直すときは #230 に書く）
		local function gyoOf(lines: { TaihiSerifu.Line }): { { any } }
			local result = {}
			for _, line in lines do
				table.insert(result, { Serifu.textOf(line.id) :: any, line.hyojo, line.modoru == true })
			end
			return result
		end
		expect(gyoOf(kumi.taihi)).toEqual({
			{ "…それは変わり身。残念。", "Tsujo", false },
			-- 戻ると約束する印は付けない（#230 の PM判断 2026-12-01 20:15。予備兵なしでも七の砦・追手でまた出る）
			{ "…退く。次は本物が行く。", "Tsujo", false },
		})
		expect(kumi.taihi[2].id).toBe("TaihiKohaku2")
		expect(kumi.taihi[2].modoru).toBe(nil)
		expect(gyoOf(kumi.saigo)).toEqual({
			{ "…変わり身も尽きた。ここは引く。", "Kumon", false },
			{ "…巻物は、必ずもらう。", "Kumon", false },
		})
		expect(kumi.shibori).toBe(true)
		for _, id in KOHAKU do
			-- 伊賀2 の敵の将は予備兵なし（Stages.luau の tekiHojuNashi）。倒すと Fuka で、そこでも 2 本とも選べて、
			-- 続けて倒すと交互に言う（直前の文を避ける）
			for _, jun in
				{
					{ rand = first, ids = { "TaihiKohaku1", "TaihiKohaku2", "TaihiKohaku1" } },
					{ rand = last, ids = { "TaihiKohaku2", "TaihiKohaku1", "TaihiKohaku2" } },
				}
			do
				local state = TaihiSerifu.new()
				for _, bun in jun.ids do
					expect(idOf(TaihiSerifu.erabu(state, id, "Ikiteru", "Fuka", jun.rand))).toBe(bun)
					TaihiSerifu.erabu(state, id, "Fuka", "Ikiteru", jun.rand)
				end
			end
			-- 予備兵のある一時退避（Taihi）でも 2 本を交互に言う
			local state = TaihiSerifu.new()
			expect(idOf(TaihiSerifu.erabu(state, id, "Ikiteru", "Taihi", first))).toBe("TaihiKohaku1")
			TaihiSerifu.erabu(state, id, "Taihi", "Ikiteru", first)
			expect(idOf(TaihiSerifu.erabu(state, id, "Ikiteru", "Taihi", first))).toBe("TaihiKohaku2")
			TaihiSerifu.erabu(state, id, "Taihi", "Ikiteru", first)
			expect(idOf(TaihiSerifu.erabu(state, id, "Ikiteru", "Taihi", first))).toBe("TaihiKohaku1")
			-- 最終離脱は 2 本のどちらか
			expect(idOf(TaihiSerifu.erabu(state, id, "Taihi", "Tettai", first))).toBe("SaigoKohaku1")
			expect(TaihiSerifu.erabu(state, id, "Taihi", "Tettai", first)).toBe(nil)
		end
		-- 最初の出会い → 七の砦の 2 度目 → 出し直された追手、と続けて最終離脱すると、組で最後に出た文を避けて交互に言う
		local state = TaihiSerifu.new()
		expect(idOf(TaihiSerifu.erabu(state, "KariKohaku", "Fuka", "Tettai", first))).toBe("SaigoKohaku1")
		expect(idOf(TaihiSerifu.erabu(state, "KariKohakuAto", "Fuka", "Tettai", first))).toBe("SaigoKohaku2")
		TaihiSerifu.wasureruSaigo(state, "KariKohaku")
		expect(idOf(TaihiSerifu.erabu(state, "KariKohaku", "Ikiteru", "Tettai", first))).toBe("SaigoKohaku1")
		-- 名の無い風魔の上忍の文は言わない
		for _, list in { kumi.taihi, kumi.saigo } do
			for _, line in list do
				expect(string.find(line.id, "Fuma", 1, true)).toBe(nil)
			end
		end
	end
)

test(
	"人物の組の上忍は、退場した後に出し直されたら、次に倒れた時にまた最終離脱の台詞を言う（無限の追手。#212・#229）",
	function()
		-- 無限の追手の咲耶は、最初の出会いと同じ ID で出し直す（OiteMugenService → GundanService.dashinaosu）。出した枠は、
		-- 倒すとその場で退場する（Ikiteru → Tettai）
		local state = TaihiSerifu.new()
		expect(idOf(TaihiSerifu.erabu(state, "KariSakuya", "Ikiteru", "Fuka", first))).toBe("TaihiSakuya1")
		expect(idOf(TaihiSerifu.erabu(state, "KariSakuya", "Fuka", "Tettai", first))).toBe("SaigoSakuya1")
		-- 出し直さなければ、最終離脱は 1 回だけ
		expect(TaihiSerifu.erabu(state, "KariSakuya", "Ikiteru", "Tettai", first)).toBe(nil)
		for _ = 1, 3 do
			TaihiSerifu.wasureruSaigo(state, "KariSakuya")
			expect(idOf(TaihiSerifu.erabu(state, "KariSakuya", "Ikiteru", "Tettai", first))).toBe("SaigoSakuya1")
			expect(TaihiSerifu.erabu(state, "KariSakuya", "Ikiteru", "Tettai", first)).toBe(nil)
		end
		-- 同じ人物の別の出会いの記憶は消さない（記憶は出会いの ID ごと）
		local futari = TaihiSerifu.new()
		expect(idOf(TaihiSerifu.erabu(futari, "KariSakuya", "Ikiteru", "Tettai", first))).toBe("SaigoSakuya1")
		expect(idOf(TaihiSerifu.erabu(futari, "KariSakuyaAto", "Ikiteru", "Tettai", first))).toBe("SaigoSakuya1")
		TaihiSerifu.wasureruSaigo(futari, "KariSakuya")
		expect(TaihiSerifu.erabu(futari, "KariSakuyaAto", "Ikiteru", "Tettai", first)).toBe(nil)
		expect(idOf(TaihiSerifu.erabu(futari, "KariSakuya", "Ikiteru", "Tettai", first))).toBe("SaigoSakuya1")
		-- 文が何本もある人物の組は、出し直しの後、組で最後に出た文と別の文を選ぶ
		local kohaku = TaihiSerifu.new()
		expect(idOf(TaihiSerifu.erabu(kohaku, "KariKohaku", "Ikiteru", "Tettai", first))).toBe("SaigoKohaku1")
		TaihiSerifu.wasureruSaigo(kohaku, "KariKohaku")
		expect(idOf(TaihiSerifu.erabu(kohaku, "KariKohaku", "Ikiteru", "Tettai", first))).toBe("SaigoKohaku2")
		-- 出していない上忍・組の無い ID に呼んでも何も起きない
		local kara = TaihiSerifu.new()
		for _, id in { "KariSakuya", "Aun", "Hayate", "Inai" } do
			TaihiSerifu.wasureruSaigo(kara, id)
		end
		expect(kara).toEqual(TaihiSerifu.new())
	end
)

test(
	"出し直しで言い直すのは人物の組だけ。名の無い組の上忍は、出し直されても最終離脱は 1 回だけ（#229 の PM判断 2026-12-01 20:15）",
	function()
		-- 欄を立てているのは人物の組だけ（岩爺・咲耶・狐白と、伊賀3 の兵器の出し直しでまた出るコンガ・イズナ。#324）
		local tateta = {}
		for name, kumi in TaihiSerifu.kumi do
			if kumi.iinaosu then
				table.insert(tateta, name)
			end
		end
		table.sort(tateta)
		expect(tateta).toEqual({ "Ganzi", "Izuna", "Kohaku", "Konga", "Sakuya" })
		-- 無限の追手の名の無い上忍（風魔の組）は、同じ ID で何度出し直されて倒れても、最終離脱は最初の 1 回だけ
		local state = TaihiSerifu.new()
		local a = idOf(TaihiSerifu.erabu(state, "KariMugen1", "Ikiteru", "Tettai", first))
		expect(TaihiSerifu.isSaigo(a :: string)).toBe(true)
		for _ = 1, 3 do
			TaihiSerifu.wasureruSaigo(state, "KariMugen1")
			expect(state.saigo.KariMugen1).toBe(true)
			expect(TaihiSerifu.erabu(state, "KariMugen1", "Ikiteru", "Tettai", first)).toBe(nil)
		end
		-- 欄を立てていないほかの組（アウン・カルマ・名の無い伊賀の上忍）も同じ
		for _, id in { "Aun", "Karma", "ShikenJonin3" } do
			local hoka = TaihiSerifu.new()
			expect(idOf(TaihiSerifu.erabu(hoka, id, "Ikiteru", "Tettai", first)) ~= nil).toBe(true)
			TaihiSerifu.wasureruSaigo(hoka, id)
			expect(TaihiSerifu.erabu(hoka, id, "Ikiteru", "Tettai", first)).toBe(nil)
		end
		-- 決めるのは組の欄だけ（人物や ID では分けていない）。欄を外した人物の組は言い直さず、欄を立てた名の無い組は言い直す
		local kumi = TaihiSerifu.kumi
		local function nikaime(name: string, iinaosu: boolean?, id: string): string?
			local moto = kumi[name]
			local kari = table.clone(moto)
			kari.iinaosu = iinaosu
			kumi[name] = kari
			local s = TaihiSerifu.new()
			TaihiSerifu.erabu(s, id, "Ikiteru", "Tettai", first)
			TaihiSerifu.wasureruSaigo(s, id)
			local line = TaihiSerifu.erabu(s, id, "Ikiteru", "Tettai", first)
			kumi[name] = moto
			return idOf(line)
		end
		expect(nikaime("Sakuya", nil, "KariSakuya")).toBe(nil)
		expect(nikaime("Sakuya", true, "KariSakuya")).toBe("SaigoSakuya1")
		expect(nikaime("Fuma", nil, "KariMugen1")).toBe(nil)
		-- 風魔の組は最終離脱が 2 本なので、言い直す時は組で最後に出た文と別の文
		expect(nikaime("Fuma", true, "KariMugen1")).toBe("SaigoFuma2")
		expect(TaihiSerifu.check()).toEqual({})
	end
)

test(
	"文を絞った組（shibori）は 1 本でよく、絞っていない組は本数の下限を見る（#229）",
	function()
		local kumi = TaihiSerifu.kumi
		local function tameshi(name: string, kae: (TaihiSerifu.Kumi) -> ()): { string }
			local moto = kumi[name]
			local kari = table.clone(moto)
			kae(kari)
			kumi[name] = kari
			local problems = TaihiSerifu.check()
			kumi[name] = moto
			return problems
		end
		-- 絞っていない組を 1 本にすると誤り（一時退避の本数と、予備兵なしで選べる文の本数）
		expect(tameshi("Fuma", function(k)
			k.taihi = { k.taihi[1] }
		end)).toEqual({
			"組 Fuma の一時退避が3本より少ない",
			"組 Fuma の予備兵なしで選べる文が2本より少ない",
		})
		-- 絞った印を外すと、1 本の組は誤り
		expect(#tameshi("Ganzi", function(k)
			k.shibori = nil
		end)).toBe(2)
		-- 絞った組でも、1 本も無い・予備兵なしで選べる文が無い（選べない）・最終離脱が無い、は誤り
		expect(tameshi("Ganzi", function(k)
			k.taihi = {}
		end)).toEqual({
			"組 Ganzi の一時退避が1本より少ない",
			"組 Ganzi の予備兵なしで選べる文が1本より少ない",
		})
		expect(tameshi("Ganzi", function(k)
			k.taihi = { { id = "TaihiGanzi1", hyojo = "Kumon", modoru = true } }
		end)).toEqual({ "組 Ganzi の予備兵なしで選べる文が1本より少ない" })
		expect(tameshi("Sakuya", function(k)
			k.saigo = {}
		end)).toEqual({ "組 Sakuya の最終離脱が無い" })
		expect(TaihiSerifu.check()).toEqual({})
	end
)

test(
	"ステージで黙らせる人物は、一時退避も最終離脱も選ばず、記憶も残さない（仕組み。#159 の PM判断 2026-11-20）",
	function()
		-- 今は黙らせる人物を置いたステージが無い（伊賀2 の新しい配置の最初の出会いの咲耶・狐白は、#229 の PM判断 2026-12-01 で
		-- 外した）。仕組みは残してあるので、置けば効くことを確かめる
		for stageId, stage in Stages.definitions do
			expect(stage.mugon).toBe(nil)
			expect(Stages.mugonKa(stageId, "KariSakuya")).toBe(false)
		end
		expect(Stages.mugonKa("Nowhere", "KariSakuya")).toBe(false)
		expect(Stages.mugonKa(nil, "KariSakuya")).toBe(false)
		-- 置いている間だけ黙らせる。出会いごとの ID で見る（同じ人物の別の出会いは黙らせない。#224）
		local stage = Stages.get("Iga2Shin") :: Stages.Stage
		stage.mugon = { "KariSakuya", "KariKohaku" }
		local oita = {
			Stages.mugonKa("Iga2Shin", "KariSakuya"),
			Stages.mugonKa("Iga2Shin", "KariKohaku"),
			Stages.mugonKa("Iga2Shin", "KariSakuyaAto"),
			Stages.mugonKa("Iga2Shin", "KariGanzi"),
			Stages.mugonKa("Test", "KariSakuya"),
		}
		stage.mugon = nil
		expect(oita).toEqual({ true, true, false, false, false })
		expect(Stages.mugonKa("Iga2Shin", "KariSakuya")).toBe(false)
		-- 黙らせる人物は組を持つ（黙らせなければ喋る）。黙らせると、どの移りでも選ばない
		local state = TaihiSerifu.new()
		for _, id in { "KariSakuya", "KariKohaku" } do
			expect(TaihiSerifu.kumiNameOf(id) ~= nil).toBe(true)
			expect(TaihiSerifu.erabu(state, id, "Ikiteru", "Taihi", first, true)).toBe(nil)
			expect(TaihiSerifu.erabu(state, id, "Ikiteru", "Fuka", first, true)).toBe(nil)
			expect(TaihiSerifu.erabu(state, id, "Taihi", "Tettai", first, true)).toBe(nil)
			expect(TaihiSerifu.erabu(state, id, "Ikiteru", "Tettai", first, true)).toBe(nil)
		end
		expect(state).toEqual(TaihiSerifu.new())
		-- 同じ組のほかの上忍は今までどおり喋り、選び方は、黙らせた人物がいなかったときと同じ
		local hikaku = TaihiSerifu.new()
		expect(idOf(TaihiSerifu.erabu(state, "KariOite1", "Ikiteru", "Taihi", first, false))).toBe(
			idOf(TaihiSerifu.erabu(hikaku, "KariOite1", "Ikiteru", "Taihi", first))
		)
		-- 黙らせなければ喋る
		local hoka = TaihiSerifu.new()
		expect(
			TaihiSerifu.isTaihi(idOf(TaihiSerifu.erabu(hoka, "KariSakuya", "Ikiteru", "Taihi", first, false)) :: string)
		).toBe(true)
		expect(
			TaihiSerifu.isSaigo(idOf(TaihiSerifu.erabu(hoka, "KariSakuya", "Taihi", "Tettai", first, false)) :: string)
		).toBe(true)
	end
)

test(
	"黙らせた上忍の退避の知らせは、会話にはゆずらない（台詞が出ても待ってもいないので。#159）",
	function()
		-- クライアント（HikeiNoticeController）は、その上忍の一時退避の台詞が会話の枠に出ているか（setsumei）、順番を待っている
		-- か（machiSerifu）のときだけ知らせをゆずる。黙らせた上忍は台詞が届かないので、どちらも false
		for _, touch in { true, false } do
			for _, sumaho in { true, false } do
				for _, niDan in { true, false } do
					expect(Dankai.taihiYuzuruOf(touch, sumaho, niDan, true, 0, false)).toBe(false)
					expect(Dankai.taihiMotsuOf(touch, sumaho, niDan, true, 0, false)).toBe(false)
					expect(Dankai.taihiSuguOf(sumaho, niDan, false)).toBe(false)
				end
			end
		end
		expect(Dankai.taihiMotsuOwariOf(false, false, true, true)).toBe("Dasu")
		-- 同じ時に喋っているほかの人（令の台詞）は、黙らせた上忍の退避を説明しない
		expect(Dankai.taihiSetsumeiOf(false, "令", "咲耶")).toBe(false)
		expect(Dankai.taihiSetsumeiOf(true, "狐白", "咲耶")).toBe(false)
	end
)

test("B12・B13 の文はそのまま最終離脱にあり、一時退避に混ざらない", function()
	expect(Serifu.textOf("Iga1B12")).toBe("兄者、すまねえ…！")
	expect(Serifu.textOf("Iga1B13")).toBe("この目から逃れるとは…。アウン様、どうかご無事で")
	expect(TaihiSerifu.kumi.Aun.saigo[1].id).toBe("Iga1B12")
	expect(TaihiSerifu.kumi.Karma.saigo[1].id).toBe("Iga1B13")
	expect(TaihiSerifu.isSaigo("Iga1B12")).toBe(true)
	expect(TaihiSerifu.isTaihi("Iga1B12")).toBe(false)
	for _, kumi in TaihiSerifu.kumi do
		local taihi = textsOf(kumi.taihi)
		for _, line in kumi.saigo do
			expect(taihi[line.id]).toBe(nil)
		end
	end
end)

test("一時退避と最終離脱の文は枠に短く収まる", function()
	for _, kumi in TaihiSerifu.kumi do
		for _, list in { kumi.taihi, kumi.saigo } do
			for _, line in list do
				expect(Serifu.length(Serifu.textOf(line.id) :: string) <= 24).toBe(true)
			end
		end
	end
end)

test("様子の移りから台詞の種類を決める", function()
	local cases: { { any } } = {
		{ "Ikiteru", "Taihi", "Taihi" },
		{ "Ikiteru", "Fuka", "Taihi" },
		{ "Ikiteru", "Tettai", "Saigo" },
		{ "Taihi", "Tettai", "Saigo" },
		{ "Fuka", "Tettai", "Saigo" },
		-- 同じ退避の中の移り・再起・重なった知らせ・退場の後は出さない
		{ "Taihi", "Fuka", nil },
		{ "Fuka", "Taihi", nil },
		{ "Taihi", "Ikiteru", nil },
		{ "Fuka", "Ikiteru", nil },
		{ "Taihi", "Taihi", nil },
		{ "Ikiteru", "Ikiteru", nil },
		{ "Tettai", "Tettai", nil },
		{ "Tettai", "Ikiteru", nil },
		{ "Tettai", "Taihi", nil },
	}
	for _, case in cases do
		expect(TaihiSerifu.kikkakeOf(case[1], case[2])).toBe(case[3])
	end
end)

test("HP0 の重なった知らせ・Fuka の行き来では、次の1本を出さない", function()
	local state = TaihiSerifu.new()
	expect(TaihiSerifu.erabu(state, "Aun", "Ikiteru", "Taihi", first) ~= nil).toBe(true)
	expect(TaihiSerifu.erabu(state, "Aun", "Taihi", "Taihi", first)).toBe(nil)
	expect(TaihiSerifu.erabu(state, "Aun", "Taihi", "Fuka", first)).toBe(nil)
	expect(TaihiSerifu.erabu(state, "Aun", "Fuka", "Taihi", first)).toBe(nil)
	expect(TaihiSerifu.erabu(state, "Aun", "Taihi", "Ikiteru", first)).toBe(nil)
end)

test("再起の後の次の退避では、直前と別の候補を出す", function()
	local state = TaihiSerifu.new()
	-- 決まった順に数を返す（Lune には Random が無い）
	local seed = 125
	local function rand(n: number): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return (seed // 65536) % n + 1
	end
	local before = idOf(TaihiSerifu.erabu(state, "Karma", "Ikiteru", "Taihi", rand))
	expect(TaihiSerifu.isTaihi(before :: string)).toBe(true)
	local seen = { [before :: string] = true }
	for _ = 1, 60 do
		TaihiSerifu.erabu(state, "Karma", "Taihi", "Ikiteru", rand)
		local after = idOf(TaihiSerifu.erabu(state, "Karma", "Ikiteru", "Taihi", rand))
		expect(after ~= nil and after ~= before).toBe(true)
		seen[after :: string] = true
		before = after
	end
	-- 3本とも出る
	local count = 0
	for _ in seen do
		count += 1
	end
	expect(count).toBe(3)
end)

test("同じ組の上忍が続いても同じ文が続かない", function()
	local state = TaihiSerifu.new()
	local a = idOf(TaihiSerifu.erabu(state, "ShikenJonin1", "Ikiteru", "Taihi", first))
	local b = idOf(TaihiSerifu.erabu(state, "ShikenJonin2", "Ikiteru", "Taihi", first))
	local c = idOf(TaihiSerifu.erabu(state, "ShikenJonin4", "Ikiteru", "Taihi", first))
	expect(a ~= b and b ~= c).toBe(true)
	local e = idOf(TaihiSerifu.erabu(state, "ShikenJonin1", "Taihi", "Tettai", first))
	local f = idOf(TaihiSerifu.erabu(state, "ShikenJonin2", "Taihi", "Tettai", first))
	expect(e ~= nil and f ~= nil and e ~= f).toBe(true)
end)

test("予備兵なしの一時退避では、戻ると約束する文を選ばない", function()
	for name, kumi in TaihiSerifu.kumi do
		local modoru = {}
		for _, line in kumi.taihi do
			if line.modoru then
				modoru[line.id] = true
			end
		end
		local jonin = nil
		local stageId: string? = nil
		for characterId, kumiName in TaihiSerifu.kumiOfJonin do
			if kumiName == name then
				jonin = characterId
				break
			end
		end
		-- ステージの組（#252）は、そのステージの人物で引く
		for id, hyo in TaihiSerifu.stageKumiOf do
			for characterId, kumiName in hyo do
				if not jonin and kumiName == name then
					jonin = characterId
					stageId = id
				end
			end
		end
		for _, rand in { first, last } do
			for mae = 0, 1 do
				local state = TaihiSerifu.new()
				if mae == 1 then
					TaihiSerifu.erabu(state, jonin :: string, "Ikiteru", "Fuka", rand, nil, stageId)
					TaihiSerifu.erabu(state, jonin :: string, "Fuka", "Ikiteru", rand, nil, stageId)
				end
				local id = idOf(TaihiSerifu.erabu(state, jonin :: string, "Ikiteru", "Fuka", rand, nil, stageId))
				expect(id ~= nil and not modoru[id :: string]).toBe(true)
			end
		end
	end
end)

test("最終離脱は直接の退場も遅れた退場も1回だけで、その後は何も出さない", function()
	local direct = TaihiSerifu.new()
	expect(idOf(TaihiSerifu.erabu(direct, "Aun", "Ikiteru", "Tettai", first))).toBe("Iga1B12")
	expect(TaihiSerifu.erabu(direct, "Aun", "Ikiteru", "Tettai", first)).toBe(nil)
	expect(TaihiSerifu.erabu(direct, "Aun", "Tettai", "Tettai", first)).toBe(nil)
	expect(TaihiSerifu.erabu(direct, "Aun", "Ikiteru", "Taihi", first)).toBe(nil)
	local delayed = TaihiSerifu.new()
	expect(TaihiSerifu.isTaihi(idOf(TaihiSerifu.erabu(delayed, "Karma", "Ikiteru", "Taihi", first)) :: string)).toBe(
		true
	)
	expect(idOf(TaihiSerifu.erabu(delayed, "Karma", "Taihi", "Tettai", first))).toBe("Iga1B13")
	expect(TaihiSerifu.erabu(delayed, "Karma", "Taihi", "Tettai", first)).toBe(nil)
end)

test("組の無いキャラクターは台詞を出さない（首領は決着の台詞で別に扱う）", function()
	local state = TaihiSerifu.new()
	expect(TaihiSerifu.erabu(state, "Atoza", "Ikiteru", "Taihi", first)).toBe(nil)
	expect(TaihiSerifu.erabu(state, "Hayate", "Ikiteru", "Tettai", first)).toBe(nil)
end)

local function gyo(speaker: string, id: string): { speaker: string, id: string }
	return { speaker = speaker, id = id }
end

local function idsOf(items: { { speaker: string, id: string } }): { string }
	local result = {}
	for _, item in items do
		table.insert(result, item.id)
	end
	return result
end

test(
	"最終離脱が届くと、待っている同じ話者の一時退避を外し、一般の台詞より前に入る（ほかは届いた順のまま）",
	function()
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<{ speaker: string, id: string }>
		Serifu.push(queue, gyo("Karma", "TaihiKarma1"))
		Serifu.push(queue, gyo("Aun", "TaihiAun1"))
		Serifu.push(queue, gyo("Hayate", "Iga1B15"))
		local _, removed = TaihiSerifu.ireru(queue, gyo("Aun", "Iga1B12"))
		expect(removed).toBe(1)
		expect(idsOf(queue.items)).toEqual({ "Iga1B12", "TaihiKarma1", "Iga1B15" })
	end
)

test(
	"門前→アウン最終離脱→討ち取り→アトザ到着の 8 本は 1 本も落ちず、最終離脱は先に待っている台本の行を追い越さない（#184）。討ち取りは待っている台本の行と本人の最終離脱より前（#213）",
	function()
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<{ speaker: string, id: string }>
		local generation = (TaihiSerifu.ireru(queue, gyo("Hayate", "Iga1B41"))) :: number
		-- 1 本目は届いてすぐ出し始めるので、順番待ちには残らない
		local deteiru = Serifu.nextOf(queue, generation) :: { speaker: string, id: string }
		expect(deteiru.id).toBe("Iga1B41")
		local todoku = {
			{ "Aun", "Iga1B42" },
			{ "Aun", "Iga1B12" },
			{ "Jin", "Uchitori" },
			{ "Hayate", "Iga1B28" },
			{ "Atoza", "Iga1B33" },
			{ "Atoza", "Iga1B34" },
			{ "Hayate", "Iga1B35" },
		}
		for _, line in todoku do
			expect(Serifu.textOf(line[2]) ~= nil).toBe(true)
			local _, removed = TaihiSerifu.ireru(queue, gyo(line[1], line[2]))
			expect(removed).toBe(0)
		end
		-- アウンの門前の言葉（B42）の後に、アウンの最終離脱（B12）が出る（前は B12 と討ち取りが B42 を追い越し、離脱を
		-- 告げた後にアウンが話していた。#184 の PM判断 2026-11-12 17:48）。討ち取りは、待っている台本の行（B42）も本人の
		-- 最終離脱（B12）も追い越して先頭（#213 の PM判断 2026-12-01 17:30「札 → 討ち取りの台詞 → 本人の台詞」と
		-- 2026-12-02 09:55「討ち取りは札の直後で、待っている目標の指示・台本の行より先」。前は B42 の後ろ）
		expect(idsOf(queue.items)).toEqual({
			"Uchitori",
			"Iga1B42",
			"Iga1B12",
			"Iga1B28",
			"Iga1B33",
			"Iga1B34",
			"Iga1B35",
		})
		expect(Serifu.discard(queue)).toBe(7)
		expect(#queue.items).toBe(0)
	end
)

test(
	"最終離脱と討ち取りは一般の台詞の前に並ぶ。最終離脱は先に待っている最終離脱と討ち取りの後ろ、討ち取りは待っている最終離脱の前（#125 の PM判断 11/05 22:59、#213 の PM判断 12/01 17:30）",
	function()
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<{ speaker: string, id: string }>
		expect((TaihiSerifu.ireru(queue, gyo("Hayate", "Iga1B20"), 3))).toBe(0)
		expect((TaihiSerifu.ireru(queue, gyo("Hayate", "Iga1B22"), 3))).toBe(nil)
		TaihiSerifu.ireru(queue, gyo("Aun", "Iga1B12"), 3)
		expect(idsOf(queue.items)).toEqual({ "Iga1B12", "Iga1B20", "Iga1B22" })
		-- いっぱいなら一番古い一般の台詞を外してから、待っている本人の最終離脱の前へ入れる（前は最終離脱の後ろ）
		local _, removed = TaihiSerifu.ireru(queue, gyo("Jin", "Uchitori"), 3)
		expect(removed).toBe(1)
		expect(idsOf(queue.items)).toEqual({ "Uchitori", "Iga1B12", "Iga1B22" })
		-- 一般の台詞と一時退避は末尾へ
		TaihiSerifu.ireru(queue, gyo("Karma", "TaihiKarma1"), 3)
		expect(idsOf(queue.items)).toEqual({ "Uchitori", "Iga1B12", "TaihiKarma1" })
		-- 次の討ち取りは、先に待っている討ち取りの後ろ・最終離脱の前
		expect(TaihiSerifu.ichi(queue.items, gyo("Jin", "Uchitori"))).toBe(2)
		expect(TaihiSerifu.ichi(queue.items, gyo("Hayate", "Iga1B15"))).toBe(nil)
		expect(TaihiSerifu.ichi(queue.items, gyo("Karma", "Iga1B13"))).toBe(3)
		expect(TaihiSerifu.ichi({ gyo("Aun", "Iga1B12") }, gyo("Karma", "Iga1B13"))).toBe(nil)
	end
)

test(
	"待ちが全部 最終離脱と討ち取りでいっぱいなら、一般の台詞は入れず、最終離脱と討ち取りは上限を超えて入れる（最終離脱は末尾、討ち取りは先に待っている討ち取りの次）",
	function()
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<{ speaker: string, id: string }>
		TaihiSerifu.ireru(queue, gyo("Aun", "Iga1B12"), 3)
		TaihiSerifu.ireru(queue, gyo("Karma", "Iga1B13"), 3)
		TaihiSerifu.ireru(queue, gyo("Jin", "Uchitori"), 3)
		expect(#queue.items).toBe(3)
		-- 一般の台詞と一時退避は入れず、外した数に数える。待っている最終離脱を押し出さない
		local started, removed = TaihiSerifu.ireru(queue, gyo("Hayate", "Iga1B15"), 3)
		expect(started).toBe(nil)
		expect(removed).toBe(1)
		local _, taihi = TaihiSerifu.ireru(queue, gyo("Aun", "TaihiAun1"), 3)
		expect(taihi).toBe(1)
		expect(idsOf(queue.items)).toEqual({ "Uchitori", "Iga1B12", "Iga1B13" })
		-- 最終離脱と討ち取りは捨てずに入れる（最終離脱は末尾、討ち取りは先に待っている討ち取りの後ろ）
		local _, saigo = TaihiSerifu.ireru(queue, gyo("ShikenJonin4", "SaigoFuma1"))
		expect(saigo).toBe(0)
		TaihiSerifu.ireru(queue, gyo("Jin", "Uchitori"))
		expect(idsOf(queue.items)).toEqual({ "Uchitori", "Uchitori", "Iga1B12", "Iga1B13", "SaigoFuma1" })
		-- いっぱい（上限 5）のまま届いても同じ位置: 最終離脱は末尾、討ち取りは先に待っている討ち取りの次（末尾ではない）
		TaihiSerifu.ireru(queue, gyo("ShikenJonin3", "SaigoIga1"), 5)
		TaihiSerifu.ireru(queue, gyo("Jin", "Uchitori"), 5)
		expect(idsOf(queue.items)).toEqual({
			"Uchitori",
			"Uchitori",
			"Uchitori",
			"Iga1B12",
			"Iga1B13",
			"SaigoFuma1",
			"SaigoIga1",
		})
		-- 上限より減れば、一般の台詞はまたふだんどおり入る
		local generation = 0
		for _ = 1, 3 do
			Serifu.nextOf(queue, generation)
		end
		TaihiSerifu.ireru(queue, gyo("Hayate", "Iga1B15"))
		expect(idsOf(queue.items)).toEqual({ "Iga1B12", "Iga1B13", "SaigoFuma1", "SaigoIga1", "Iga1B15" })
	end
)

test("次の台詞は期限の過ぎた一時退避を飛ばして取り出し、外した数を返す", function()
	local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<{ speaker: string, id: string, at: number }>
	local generation = Serifu.push(queue, { speaker = "Aun", id = "TaihiAun1", at = 0 }) :: number
	Serifu.push(queue, { speaker = "Karma", id = "TaihiKarma1", at = 0 })
	Serifu.push(queue, { speaker = "Hayate", id = "Iga1B15", at = 0 })
	local machi = Config.TaihiSerifu.MachiMax
	local line, kireta = TaihiSerifu.tsugi(queue, generation, machi + 1)
	expect(line and line.id).toBe("Iga1B15")
	expect(kireta).toBe(2)
	local done, nokori = TaihiSerifu.tsugi(queue, generation, machi + 1)
	expect(done).toBe(nil)
	expect(nokori).toBe(0)
	expect(queue.running).toBe(false)
	-- 捨てた後の古い処理には渡さない
	Serifu.push(queue, { speaker = "Aun", id = "Iga1B12", at = 20 })
	Serifu.discard(queue)
	expect((TaihiSerifu.tsugi(queue, generation, 20))).toBe(nil)
end)

test("次の退避が届くと、待っている同じ話者の前の退避を外す", function()
	local items = { gyo("Aun", "TaihiAun1"), gyo("Karma", "TaihiKarma1") }
	expect(TaihiSerifu.seiri(items, gyo("Aun", "TaihiAun2"))).toBe(1)
	expect(idsOf(items)).toEqual({ "TaihiKarma1" })
end)

test("順番待ちがいっぱいでも、最終離脱と討ち取りの台詞を押し出さない", function()
	local items = { gyo("Aun", "Iga1B12"), gyo("Jin", "Uchitori"), gyo("Hayate", "Iga1B15") }
	expect(TaihiSerifu.seiri(items, gyo("Hayate", "Iga1B20"), 3)).toBe(1)
	expect(idsOf(items)).toEqual({ "Iga1B12", "Uchitori" })
	-- 全部守る台詞なら、整理では外さない（Serifu.enqueue が古いものから捨てる）
	local full = { gyo("Aun", "Iga1B12"), gyo("Karma", "Iga1B13"), gyo("Jin", "Uchitori") }
	expect(TaihiSerifu.seiri(full, gyo("Hayate", "Iga1B20"), 3)).toBe(0)
	expect(#full).toBe(3)
end)

test("上限に届かなければ、ほかの話者の台詞を外さない", function()
	local items = { gyo("Hayate", "Iga1B15") }
	expect(TaihiSerifu.seiri(items, gyo("Aun", "TaihiAun1"), 3)).toBe(0)
	expect(#items).toBe(1)
end)

test(
	"一時退避だけ待ちの期限があり、同時に何人も倒れても短い順番待ちで終わる",
	function()
		local machi = Config.TaihiSerifu.MachiMax
		expect(TaihiSerifu.kigenGire("TaihiAun1", 10, 10 + machi)).toBe(false)
		expect(TaihiSerifu.kigenGire("TaihiAun1", 10, 10 + machi + 0.1)).toBe(true)
		expect(TaihiSerifu.kigenGire("Iga1B12", 10, 10 + machi + 100)).toBe(false)
		expect(TaihiSerifu.kigenGire("Iga1B15", 10, 10 + machi + 100)).toBe(false)
		-- 同時の4本の一時退避は、1本を BattleTime 秒ずつ出す間に、4本目が期限を過ぎる（短い順番待ちの決まり。
		-- #213 の PM判断 2026-12-02 09:55 で MachiMax を 8.5 → 16 にする前は、3本目が期限を過ぎた）
		expect(TaihiSerifu.kigenGire("TaihiIga1", 0, Config.Serifu.BattleTime)).toBe(false)
		expect(TaihiSerifu.kigenGire("TaihiFuma1", 0, Config.Serifu.BattleTime * 2)).toBe(false)
		expect(TaihiSerifu.kigenGire("TaihiFuma2", 0, Config.Serifu.BattleTime * 3)).toBe(true)
	end
)

test(
	"最終離脱は、待っている物語の行と目標の指示を追い越さず、その後ろの一般の台詞より前へ入る（#184 の PM判断 2026-11-12 17:48）。討ち取りだけは追い越す（#213 の PM判断 2026-12-02 09:55）",
	function()
		type Gyo = { speaker: string, id: string }
		-- アトザの到着の行と目標が待っている所へ、アウンの最終離脱が届く
		local items: { Gyo } = {
			gyo("Atoza", "Iga1B31"),
			gyo("Atoza", "Iga1B32"),
			gyo("Hayate", "Iga1B35"),
			gyo("Atoza", "MokuhyoAtoza"),
		}
		expect(TaihiSerifu.ichi(items, gyo("Aun", "Iga1B12"))).toBe(nil)
		-- 討ち取りは、待っている物語の行と目標の指示を追い越して先頭（札の直後に出す）
		expect(TaihiSerifu.ichi(items, gyo("Jin", "Uchitori"))).toBe(1)
		-- 後ろに一般の台詞（一時退避・試験用の行）が待っていれば、最終離脱はその前へ入る
		table.insert(items, gyo("Karma", "TaihiKarma1"))
		table.insert(items, gyo("Hayate", "ShikenTsujo"))
		expect(TaihiSerifu.ichi(items, gyo("Aun", "Iga1B12"))).toBe(5)
		expect(TaihiSerifu.ichi(items, gyo("Jin", "Uchitori"))).toBe(1)
		-- 開始の会話のシーンの行も追い越さない
		local kaishi: { Gyo } = { gyo("Hayate", "Iga1Start.S11"), gyo("Aun", "MokuhyoAun") }
		expect(TaihiSerifu.ichi(kaishi, gyo("Karma", "Iga1B13"))).toBe(nil)
		-- 一般の台詞だけが待っているときは、今までどおり先頭へ
		local ippan: { Gyo } = { gyo("Hayate", "ShikenTsujo"), gyo("Karma", "TaihiKarma1") }
		expect(TaihiSerifu.ichi(ippan, gyo("Aun", "Iga1B12"))).toBe(1)
		-- 一般の台詞の後ろに物語の行が待っていれば、その物語の行の後ろ
		table.insert(ippan, gyo("Hayate", "Iga1B41"))
		expect(TaihiSerifu.ichi(ippan, gyo("Aun", "Iga1B12"))).toBe(nil)
		-- 最終離脱と討ち取りでない台詞は末尾のまま
		expect(TaihiSerifu.ichi(items, gyo("Hayate", "Iga1B28"))).toBe(nil)
		-- 討ち取りは、最終離脱を受ける行（ハヤテの B28）を今までどおり追い越す。B12 を出している間に B28 が待っていれば
		-- 先頭へ入り、B12 → 討ち取り → B28
		expect(TaihiSerifu.ichi({ gyo("Hayate", "Iga1B28") }, gyo("Jin", "Uchitori"))).toBe(1)
		-- B12 も、先に待っている物語の行と目標の指示も追い越して先頭（討ち取り → 物語の行 → 目標 → 本人の最終離脱 B12 →
		-- 受ける行 B28。#213 の PM判断 2026-12-02 09:55。前は物語の行と目標の後ろ・B12 の前）
		local ukeru: { Gyo } = {
			gyo("Atoza", "Iga1B31"),
			gyo("Atoza", "MokuhyoAtoza"),
			gyo("Aun", "Iga1B12"),
			gyo("Hayate", "Iga1B28"),
		}
		expect(TaihiSerifu.ichi(ukeru, gyo("Jin", "Uchitori"))).toBe(1)
		-- 本人の一時退避（一般の台詞）も、今までどおり追い越す
		expect(TaihiSerifu.ichi({ gyo("Karma", "TaihiKarma1") }, gyo("Jin", "Uchitori"))).toBe(1)
		-- 先に待っている討ち取りは追い越さない（届いた順）。その後ろで、待っている目標の指示・物語の行・本人の台詞より前
		local futari: { Gyo } = { gyo("Jin", "Uchitori"), gyo("Atoza", "MokuhyoAtoza"), gyo("Aun", "Iga1B12") }
		expect(TaihiSerifu.ichi(futari, gyo("Jin", "Uchitori"))).toBe(2)
		expect(TaihiSerifu.ichi({ gyo("Jin", "Uchitori") }, gyo("Jin", "Uchitori"))).toBe(nil)
		-- 別の上忍の最終離脱は、受ける行も追い越さない（まとめて届いても起きた順のまま）
		expect(TaihiSerifu.ichi(ukeru, gyo("Karma", "Iga1B13"))).toBe(nil)
	end
)

test(
	"順番待ちがいっぱいでも物語の行を押し出さず、いっぱいのときに届いた物語の行も入れる（#184 の PM判断 2026-11-12 17:48）",
	function()
		type Gyo = { speaker: string, id: string }
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Gyo>
		-- 一般の台詞 1 本と物語の行 2 本で上限 3
		TaihiSerifu.ireru(queue, gyo("Hayate", "ShikenTsujo"), 3)
		TaihiSerifu.ireru(queue, gyo("Hayate", "Iga1Start.S11"), 3)
		TaihiSerifu.ireru(queue, gyo("Aun", "Iga1B25"), 3)
		-- 物語の行が届くと、一般の台詞を外して入れる
		local _, removed = TaihiSerifu.ireru(queue, gyo("Atoza", "Iga1B31"), 3)
		expect(removed).toBe(1)
		expect(idsOf(queue.items)).toEqual({ "Iga1Start.S11", "Iga1B25", "Iga1B31" })
		-- 全部が物語の行なら、物語の行と目標は上限を超えて末尾へ入れ、一般の台詞は入れない
		local _, koeta = TaihiSerifu.ireru(queue, gyo("Atoza", "Iga1B32"), 3)
		expect(koeta).toBe(0)
		TaihiSerifu.ireru(queue, gyo("Atoza", "MokuhyoAtoza"), 3)
		local started, ippan = TaihiSerifu.ireru(queue, gyo("Hayate", "ShikenTsujo"), 3)
		expect(started).toBe(nil)
		expect(ippan).toBe(1)
		expect(idsOf(queue.items)).toEqual({ "Iga1Start.S11", "Iga1B25", "Iga1B31", "Iga1B32", "MokuhyoAtoza" })
		-- 整理（seiri）だけを呼んでも、物語の行は外さない
		local full: { Gyo } = { gyo("Hayate", "Iga1B41"), gyo("Aun", "Iga1B42"), gyo("Hayate", "Iga1B28") }
		expect(TaihiSerifu.seiri(full, gyo("Hayate", "ShikenTsujo"), 3)).toBe(0)
		expect(#full).toBe(3)
	end
)

test(
	"最終離脱と討ち取りの台詞だけが、待っている知らせより先に出す台詞（sakiOf）",
	function()
		expect(TaihiSerifu.sakiOf("Iga1B12")).toBe(true)
		expect(TaihiSerifu.sakiOf("Uchitori")).toBe(true)
		expect(TaihiSerifu.sakiOf(TaihiSerifu.kumi.Aun.taihi[1].id)).toBe(false)
		expect(TaihiSerifu.sakiOf("ShikenTsujo")).toBe(false)
	end
)

test(
	"一時退避・最終離脱・討ち取りの台詞の前には、待っている知らせを割り込ませない（#182 の do 4）",
	function()
		expect(TaihiSerifu.warikomasenai(TaihiSerifu.kumi.Aun.taihi[1].id)).toBe(true)
		expect(TaihiSerifu.warikomasenai("Iga1B12")).toBe(true)
		expect(TaihiSerifu.warikomasenai("Uchitori")).toBe(true)
		expect(TaihiSerifu.warikomasenai("ShikenTsujo")).toBe(false)
		-- 順番待ちの前へ入れる台詞（sakiOf）は、最終離脱と討ち取りだけのまま
		expect(TaihiSerifu.sakiOf(TaihiSerifu.kumi.Aun.taihi[1].id)).toBe(false)
	end
)

test(
	"段を進めた撃破は 討ち取り → 本人 → 目標 → 台本の行。討ち取りだけが待っている目標と台本の行を追い越し、本人の台詞は追い越さない（#213 の PM判断 2026-12-02 09:55）",
	function()
		type Gyo = { speaker: string, id: string }
		-- 台詞を 1 本出している間に将を倒した。サーバーが送る順は 本人の台詞 → 次の目標の指示 → 台本の行 → 0.6 秒後に討ち取り
		local function nagasu(honnin: Gyo): { string }
			local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Gyo>
			local generation = (TaihiSerifu.ireru(queue, gyo("Hayate", "ShikenTsujo"))) :: number
			expect((Serifu.nextOf(queue, generation) :: Gyo).id).toBe("ShikenTsujo")
			for _, line in { honnin, gyo("Atoza", "MokuhyoAtoza"), gyo("Atoza", "Iga1B31"), gyo("Jin", "Uchitori") } do
				local _, removed = TaihiSerifu.ireru(queue, line)
				expect(removed).toBe(0)
			end
			return idsOf(queue.items)
		end
		-- 本人が最終離脱でも一時退避でも同じ順
		expect(nagasu(gyo("Aun", "Iga1B12"))).toEqual({ "Uchitori", "Iga1B12", "MokuhyoAtoza", "Iga1B31" })
		expect(nagasu(gyo("Aun", "TaihiAun1"))).toEqual({ "Uchitori", "TaihiAun1", "MokuhyoAtoza", "Iga1B31" })
		-- 本人の台詞と目標・台本の行の間の順は今までどおり: 目標と台本の行が先に待っていれば、後から届いた最終離脱は
		-- その後ろ（追い越さない）、一時退避は末尾。討ち取りだけが先頭へ入る
		local saki: { Gyo } = { gyo("Atoza", "MokuhyoAtoza"), gyo("Atoza", "Iga1B31"), gyo("Hayate", "ShikenTsujo") }
		expect(TaihiSerifu.ichi(saki, gyo("Aun", "Iga1B12"))).toBe(3)
		expect(TaihiSerifu.ichi(saki, gyo("Aun", "TaihiAun1"))).toBe(nil)
		expect(TaihiSerifu.ichi(saki, gyo("Jin", "Uchitori"))).toBe(1)
		-- 待ちが台本の行と目標の指示でいっぱい（上限 3）でも、討ち取りは末尾でなく先頭へ入る。最終離脱は末尾のまま
		local ippai = Serifu.newBattleQueue() :: Serifu.BattleQueue<Gyo>
		for _, line in { gyo("Atoza", "Iga1B31"), gyo("Atoza", "Iga1B32"), gyo("Atoza", "MokuhyoAtoza") } do
			TaihiSerifu.ireru(ippai, line, 3)
		end
		local _, hazushita = TaihiSerifu.ireru(ippai, gyo("Aun", "Iga1B12"), 3)
		expect(hazushita).toBe(0)
		TaihiSerifu.ireru(ippai, gyo("Jin", "Uchitori"), 3)
		expect(idsOf(ippai.items)).toEqual({ "Uchitori", "Iga1B31", "Iga1B32", "MokuhyoAtoza", "Iga1B12" })
		-- 追い越すのは討ち取りだけ（ほかの台詞を見分ける印は討ち取りにだけ立つ）
		expect(TaihiSerifu.isUchitori("Uchitori")).toBe(true)
		for _, id in { "Iga1B12", "TaihiAun1", "MokuhyoAtoza", "Iga1B31", "ShikenTsujo" } do
			expect(TaihiSerifu.isUchitori(id)).toBe(false)
		end
	end
)

test(
	"札 → 討ち取り → 本人 の順でも、本人の一時退避は期限（MachiMax）までに出る（帯が空・台詞 1 本が出ている時。#213 の PM判断 2026-12-02 09:55）",
	function()
		type Gyo = { speaker: string, id: string, at: number }
		local p = Config.Serifu
		-- 札「〜を撃破！」が帯にいる秒（読ませる NoticeTime 秒と、消える間 0.3 秒。HikeiNoticeController の FADE_TIME）
		local FUDA = Config.Hikei.NoticeTime + 0.3
		-- 討ち取りの台詞を出しておく秒（後ろで本人の台詞が 1 本待っている）
		local uchitori = Serifu.battleTime(Serifu.textOf("Uchitori") :: string, 1)
		expect(uchitori).toBe(p.BattleTime)
		-- 撃破の時に出ていた台詞の残り nokori 秒から、本人の一時退避（撃破の時に届く）が出る時刻を出す
		local function honninAt(nokori: number): number?
			local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Gyo>
			local generation = (TaihiSerifu.ireru(queue, { speaker = "Aun", id = "TaihiAun1", at = 0 })) :: number
			TaihiSerifu.ireru(queue, { speaker = "Jin", id = "Uchitori", at = 0.6 })
			-- 出ている 1 本の後に札、その後に討ち取り
			local at = nokori + FUDA
			local saki = TaihiSerifu.tsugi(queue, generation, at)
			expect((saki :: Gyo).id).toBe("Uchitori")
			at += uchitori
			local honnin = TaihiSerifu.tsugi(queue, generation, at)
			return if honnin then at else nil
		end
		-- 帯が空: 札 0.0 → 討ち取り 4.3 → 本人 9.8（前の MachiMax 8.5 では出なかった）
		expect(honninAt(0)).toBeNear(FUDA + p.BattleTime, 1e-6)
		expect(FUDA + p.BattleTime > 8.5).toBe(true)
		-- 台詞 1 本（BattleTime 秒）が出始めた時に倒した: 残り 5.5 + 札 4.3 + 討ち取り 5.5 = 15.3 秒後に出る
		expect(honninAt(p.BattleTime)).toBeNear(p.BattleTime * 2 + FUDA, 1e-6)
		expect(p.BattleTime * 2 + FUDA <= Config.TaihiSerifu.MachiMax).toBe(true)
		-- 期限は残したまま（MachiMax を超えて待った一時退避は出さない）
		expect(honninAt(Config.TaihiSerifu.MachiMax)).toBe(nil)
	end
)

-- 「先に出す」台詞（#365。窮地の不覚の台詞）の 1 本
local FUKAKU = "KyuchiFukakuFukuheiRei"

test(
	"「先に出す」台詞（#365）は、待っている一般の台詞・一時退避・物語の行・目標の指示を追い越して前へ入る。先に待っている討ち取り・最終離脱・「先に出す」台詞は追い越さない",
	function()
		type Gyo = { speaker: string, id: string }
		local fukaku = gyo("KariRei", FUKAKU)
		expect(Serifu.isSakidashi(FUKAKU)).toBe(true)
		-- 待っているのが一般の台詞・一時退避・台本の行（シーンの行と表の物語の行）・目標の指示なら、先頭へ
		local ippan: { Gyo } = {
			gyo("Hayate", "ShikenTsujo"),
			gyo("Karma", "TaihiKarma1"),
			gyo("Hayate", "Iga1Start.S11"),
			gyo("Atoza", "Iga1B31"),
			gyo("Atoza", "MokuhyoAtoza"),
		}
		expect(Serifu.isMonogatari("Iga1B31")).toBe(true)
		expect(TaihiSerifu.ichi(ippan, fukaku)).toBe(1)
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Gyo>
		for _, line in ippan do
			TaihiSerifu.ireru(queue, line)
		end
		local _, removed = TaihiSerifu.ireru(queue, fukaku)
		expect(removed).toBe(0)
		expect(idsOf(queue.items)).toEqual({
			FUKAKU,
			"ShikenTsujo",
			"TaihiKarma1",
			"Iga1Start.S11",
			"Iga1B31",
			"MokuhyoAtoza",
		})
		-- 次の「先に出す」台詞は、先に待っている「先に出す」台詞の次（届いた順）
		TaihiSerifu.ireru(queue, gyo("Aun", "KyuchiFukakuItoAun"))
		expect(idsOf(queue.items)[2]).toBe("KyuchiFukakuItoAun")
		-- 先に待っている討ち取り・最終離脱は追い越さず、その後ろで一般の台詞より前
		local saki: { Gyo } = { gyo("Jin", "Uchitori"), gyo("Aun", "Iga1B12"), gyo("Hayate", "ShikenTsujo") }
		expect(TaihiSerifu.ichi(saki, fukaku)).toBe(3)
		expect(TaihiSerifu.ichi({ gyo("ShikenJonin4", "SaigoFuma1"), gyo("Hayate", "ShikenTsujo") }, fukaku)).toBe(2)
		-- 後ろに追い越す台詞が無ければ末尾（待ちが空・討ち取りだけ）
		expect(TaihiSerifu.ichi({}, fukaku)).toBe(nil)
		expect(TaihiSerifu.ichi({ gyo("Jin", "Uchitori") }, fukaku)).toBe(nil)
		-- 後から届く台詞の位置: 最終離脱は待っている「先に出す」台詞の後ろ、討ち取りは今までどおり先頭、一般と一時退避は末尾
		local machi: { Gyo } = { fukaku, gyo("Hayate", "ShikenTsujo") }
		expect(TaihiSerifu.ichi(machi, gyo("Aun", "Iga1B12"))).toBe(2)
		expect(TaihiSerifu.ichi(machi, gyo("Jin", "Uchitori"))).toBe(1)
		expect(TaihiSerifu.ichi(machi, gyo("Hayate", "Iga1B15"))).toBe(nil)
		expect(TaihiSerifu.ichi(machi, gyo("Karma", "TaihiKarma1"))).toBe(nil)
		-- 「先に出す」台詞の無い順番待ちでは、今までの位置のまま（最終離脱は先頭、討ち取りは先頭）
		expect(TaihiSerifu.ichi({ gyo("Hayate", "ShikenTsujo") }, gyo("Aun", "Iga1B12"))).toBe(1)
	end
)

test(
	"「先に出す」台詞（#365）は順番待ちがいっぱいでも押し出されず、いっぱいの時に届いても入る",
	function()
		type Gyo = { speaker: string, id: string }
		local fukaku = gyo("KariRei", FUKAKU)
		-- 上限 3 でいっぱい: 一番古い一般の台詞を外して先頭へ入る
		local queue = Serifu.newBattleQueue() :: Serifu.BattleQueue<Gyo>
		for _, id in { "Iga1B20", "Iga1B22", "ShikenTsujo" } do
			TaihiSerifu.ireru(queue, gyo("Hayate", id), 3)
		end
		local _, removed = TaihiSerifu.ireru(queue, fukaku, 3)
		expect(removed).toBe(1)
		expect(idsOf(queue.items)).toEqual({ FUKAKU, "Iga1B22", "ShikenTsujo" })
		-- 次に一般の台詞が届いても、先頭の「先に出す」台詞でなく、その次の一般の台詞が外れる
		_, removed = TaihiSerifu.ireru(queue, gyo("Hayate", "Iga1B15"), 3)
		expect(removed).toBe(1)
		expect(idsOf(queue.items)).toEqual({ FUKAKU, "ShikenTsujo", "Iga1B15" })
		-- 待ちが全部 押し出さない台詞でいっぱいでも、上限を超えて入る（討ち取り・最終離脱の後ろ）
		local ippai = Serifu.newBattleQueue() :: Serifu.BattleQueue<Gyo>
		for _, line in { gyo("Jin", "Uchitori"), gyo("Aun", "Iga1B12"), gyo("Karma", "Iga1B13") } do
			TaihiSerifu.ireru(ippai, line, 3)
		end
		local started, hazushita = TaihiSerifu.ireru(ippai, fukaku, 3)
		expect({ started, hazushita } :: { any }).toEqual({ nil, 0 } :: { any })
		expect(idsOf(ippai.items)).toEqual({ "Uchitori", "Iga1B12", "Iga1B13", FUKAKU })
		-- 「先に出す」台詞でいっぱいの時、一般の台詞は入れない（待っている行を押し出さない）
		local sakiDake = Serifu.newBattleQueue() :: Serifu.BattleQueue<Gyo>
		for _, id in { FUKAKU, "KyuchiFukakuItoAun", "KyuchiFukakuItoKarma" } do
			TaihiSerifu.ireru(sakiDake, gyo("KariRei", id), 3)
		end
		_, hazushita = TaihiSerifu.ireru(sakiDake, gyo("Hayate", "ShikenTsujo"), 3)
		expect(hazushita).toBe(1)
		expect(idsOf(sakiDake.items)).toEqual({ FUKAKU, "KyuchiFukakuItoAun", "KyuchiFukakuItoKarma" })
	end
)

test(
	"切り上げ（#365）: 順番待ちの先頭が「先に出す」台詞で、出しているのが一般の戦闘の台詞（一時退避も）なら、出してから SakiKiriageByo 秒で切ってよい。物語の行・最終離脱・討ち取り・「先に出す」台詞は何秒たっても切らない",
	function()
		local byo = Config.Serifu.SakiKiriageByo
		expect(byo).toBe(1.0)
		-- 最短の表示秒は、台詞 1 本の秒（待ちが重なった時の早送りも）より短い
		expect(byo < Config.Serifu.BattleIsogiTime and byo < Config.Serifu.BattleTime).toBe(true)
		-- 一般の戦闘の台詞: 最短の表示秒の前は切らず、過ぎたら切る
		expect(TaihiSerifu.kiriageOf("ShikenTsujo", 0, FUKAKU)).toBe(false)
		expect(TaihiSerifu.kiriageOf("ShikenTsujo", byo - 0.01, FUKAKU)).toBe(false)
		expect(TaihiSerifu.kiriageOf("ShikenTsujo", byo, FUKAKU)).toBe(true)
		expect(TaihiSerifu.kiriageOf("ShikenTsujo", 5, FUKAKU)).toBe(true)
		-- 秒は引数で替えられる
		expect(TaihiSerifu.kiriageOf("ShikenTsujo", 1.5, FUKAKU, 2)).toBe(false)
		expect(TaihiSerifu.kiriageOf("ShikenTsujo", 2, FUKAKU, 2)).toBe(true)
		-- 一時退避と、物語の行でない台本の行（何度も出る行）も一般の台詞として切る
		expect(TaihiSerifu.kiriageOf("TaihiKarma1", byo, FUKAKU)).toBe(true)
		expect(TaihiSerifu.kiriageOf("Iga1B15", byo, FUKAKU)).toBe(true)
		-- 出しているのが物語の行（表の行・シーンの行）・最終離脱・討ち取り・「先に出す」台詞なら、切らずに終わるのを待つ
		for _, id in { "Iga1B31", "Iga1Start.S11", "Iga1B12", "SaigoFuma1", "Uchitori", FUKAKU, "KyuchiFukakuItoAun" } do
			expect({ id, TaihiSerifu.kiriageOf(id, 100, FUKAKU) } :: { any }).toEqual({ id, false } :: { any })
		end
		-- 枠に出さない目標の指示も切らない
		expect(TaihiSerifu.kiriageOf("MokuhyoAtoza", 100, FUKAKU)).toBe(false)
		-- 先頭が「先に出す」台詞でなければ切らない（待ちが空・一般・一時退避・最終離脱・討ち取り・目標の指示・物語の行）
		expect(TaihiSerifu.kiriageOf("ShikenTsujo", 100, nil)).toBe(false)
		for _, id in { "Iga1B15", "TaihiKarma1", "Iga1B12", "Uchitori", "MokuhyoAtoza", "Iga1B31" } do
			expect({ id, TaihiSerifu.kiriageOf("ShikenTsujo", 100, id) } :: { any }).toEqual({ id, false } :: { any })
		end
	end
)

test(
	"「先に出す」台詞（#365）の前に帯へ出してよい知らせは、撃破の札だけ（討ち取りと同じ。待っている目標の指示・危機・長く待った知らせを割り込ませない）",
	function()
		expect(TaihiSerifu.fudaDake(FUKAKU)).toBe(true)
		expect(TaihiSerifu.fudaDake("Uchitori")).toBe(true)
		for _, id in { "Iga1B12", "TaihiAun1", "MokuhyoAtoza", "Iga1B31", "ShikenTsujo" } do
			expect({ id, TaihiSerifu.fudaDake(id) } :: { any }).toEqual({ id, false } :: { any })
		end
		expect(TaihiSerifu.warikomasenai(FUKAKU)).toBe(true)
		-- 順番待ちの前へ入れる今までの印（sakiOf・isUchitori）は変えない
		expect(TaihiSerifu.sakiOf(FUKAKU)).toBe(false)
		expect(TaihiSerifu.isUchitori(FUKAKU)).toBe(false)
		-- 帯の順番（ObiJun.warikomuOf）: 目標の指示と危機の知らせが待っていても、次が「先に出す」台詞なら割り込ませない。
		-- 次が一般の台詞なら今までどおり割り込ませる
		local function warikomu(tsugi: string, shurui: { ObiJun.Shurui }): boolean
			local jotai = ObiJun.new()
			for _, s in shurui do
				ObiJun.ireru(jotai, s, nil, 10)
			end
			return ObiJun.warikomuOf(
				jotai,
				10.5,
				TaihiSerifu.warikomasenai(tsugi),
				nil,
				false,
				TaihiSerifu.fudaDake(tsugi)
			)
		end
		expect(warikomu(FUKAKU, { "Mokuhyo", "Kiki" })).toBe(false)
		expect(warikomu("ShikenTsujo", { "Mokuhyo", "Kiki" })).toBe(true)
		expect(warikomu("ShikenTsujo", { "Kiki" })).toBe(true)
		expect(warikomu(FUKAKU, { "Kiki" })).toBe(false)
		-- 撃破の札は、次が「先に出す」台詞でも先に出す（今までどおり、札は次の台詞が何でも先）
		expect(warikomu(FUKAKU, { "Uchitori" })).toBe(true)
	end
)

test(
	"伊賀4 の味方の将 8 人と久遠は伊賀4 の文の組を引き、伊賀2・3 の岩爺・咲耶・令たちの組は変わらない（#484）",
	function()
		local iga4: { [string]: string } = {
			KariGanziRen = "GanziIga4",
			KariSakuyaRen = "SakuyaIga4",
			Atoza = "AtozaIga4",
			Karma = "KarmaIga4",
			KariRei = "ReiIga4",
			KariYui = "YuiIga3",
			KariAnne = "AnneIga3",
			KariShion = "ShionIga3",
			Aun = "Aun",
			KariKuon = "Kuon",
		}
		for id, kumi in iga4 do
			expect(`{id} {TaihiSerifu.kumiNameOf(id, nil, "Iga4")}`).toBe(`{id} {kumi}`)
		end
		-- 伊賀2・3 の岩爺・咲耶は「一時撤退する...」のまま。伊賀3 の令たちは伊賀3 の組
		for _, stageId in { "Iga2Shin", "Iga3" } do
			for _, id in GANZI do
				expect(TaihiSerifu.kumiNameOf(id, nil, stageId)).toBe("Ganzi")
			end
			for _, id in SAKUYA do
				expect(TaihiSerifu.kumiNameOf(id, nil, stageId)).toBe("Sakuya")
			end
		end
		expect(TaihiSerifu.kumiNameOf("KariRei", nil, "Iga3")).toBe("ReiIga3")
		expect(TaihiSerifu.kumiNameOf("Atoza", nil, "Iga3")).toBe("AtozaIga3")
		expect(TaihiSerifu.kumiNameOf("Karma", nil, "Iga3")).toBe("KarmaIga3")
		-- 伊賀4 の岩爺の一時退避と最終離脱は正気に戻った文
		local state = TaihiSerifu.new()
		expect(idOf(TaihiSerifu.erabu(state, "KariGanziRen", "Ikiteru", "Taihi", first, nil, "Iga4"))).toBe(
			"TaihiIga4Ganzi1"
		)
		expect(idOf(TaihiSerifu.erabu(state, "KariGanziRen", "Taihi", "Tettai", first, nil, "Iga4"))).toBe(
			"SaigoGanziIga4"
		)
		-- 久遠は 2 本の一時退避（予備兵なしでも選べる）と 1 本の最終離脱
		local kuon = TaihiSerifu.new()
		expect(idOf(TaihiSerifu.erabu(kuon, "KariKuon", "Ikiteru", "Fuka", last, nil, "Iga4"))).toBe("TaihiKuon2")
		expect(idOf(TaihiSerifu.erabu(kuon, "KariKuon", "Fuka", "Tettai", first, nil, "Iga4"))).toBe("SaigoKuon1")
	end
)
