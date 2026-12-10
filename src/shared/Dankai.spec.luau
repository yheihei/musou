--!strict
local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Haichi = require("./Haichi")
local Mokuhyo = require("./Mokuhyo")
local RemoteSchema = require("./RemoteSchema")
local Serifu = require("./Serifu")
local Shohai = require("./Shohai")
local Stages = require("./Stages")
local TaihiSerifu = require("./TaihiSerifu")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local function joninOf(stageId: string): { [string]: boolean }?
	local haichi = Haichi.get(stageId)
	if not haichi then
		return nil
	end
	local result = {}
	for _, butai in haichi.butai do
		if butai.jonin then
			result[butai.jonin] = true
		end
	end
	return result
end

-- 敵軍の首領（Stages.luau の shuryo.tekigun。首領のいないステージは nil）。上忍の撃破の条件の対象に書ける（#265）
local function shuryoOf(stageId: string): string?
	local stage = Stages.get(stageId)
	return if stage then stage.shuryo.tekigun else nil
end

local function kyotenOf(stageId: string): { [string]: boolean }?
	local haichi = Haichi.get(stageId)
	if not haichi then
		return nil
	end
	local result = {}
	for _, kyoten in haichi.kyoten do
		result[kyoten.id] = true
	end
	return result
end

local function monOf(stageId: string): { [string]: boolean }
	local haichi = Haichi.get(stageId)
	local result = {}
	for _, mon in if haichi and haichi.shikenMejirushi then haichi.shikenMejirushi.mon or {} else {} do
		result[mon.id] = true
	end
	return result
end

local function machiOf(stageId: string): { [string]: string }
	local haichi = Haichi.get(stageId)
	local result = {}
	for _, butai in if haichi then haichi.butai else {} do
		if butai.machi then
			result[butai.id] = butai.jonin or ""
		end
	end
	return result
end

-- 配置の持ち場で待つ部隊（Haichi.luau の mochiba。#367。効果 Ugokidasu で動き出させる）
local function mochibaOf(stageId: string): { [string]: boolean }
	local haichi = Haichi.get(stageId)
	local result = {}
	for _, butai in if haichi then haichi.butai else {} do
		if butai.mochiba then
			result[butai.id] = true
		end
	end
	return result
end

-- 配置の部隊（#405。効果 HeisuSongai の部隊を照らす）
local function butaiOf(stageId: string): { [string]: boolean }
	local haichi = Haichi.get(stageId)
	local result = {}
	for _, butai in if haichi then haichi.butai else {} do
		result[butai.id] = true
	end
	return result
end

-- 配置の飛び道具の欄のある部隊（#405。効果 TobidoguKarauchi の部隊を照らす）
local function tobidoguOf(stageId: string): { [string]: boolean }
	local haichi = Haichi.get(stageId)
	local result = {}
	for _, butai in if haichi then haichi.butai else {} do
		if butai.tobidogu then
			result[butai.id] = true
		end
	end
	return result
end

-- 見本の 3 段（上忍 1 人の撃破 → 上忍 1 人の撃破 → 到達）。段の進め方を確かめるための表で、どのステージにも無い
local MIHON_ID = "DankaiMihon"
local MIHON: Dankai.Teigi = {
	dan = {
		{ id = "Shurai", mokuhyo = "DankaiMihonShurai", joken = { shurui = "JoninGekiha", jonin = "KariKohaku" } },
		{
			id = "Kyushutsu",
			mokuhyo = "DankaiMihonKyushutsu",
			joken = { shurui = "JoninGekiha", jonin = "KariSakuya" },
		},
		{ id = "Dasshutsu", mokuhyo = "DankaiMihonDasshutsu", joken = { shurui = "Totatsu", kyoten = "Karamete" } },
	},
	shori = "Dasshutsu",
}

-- 見本の表を置いている間だけ fn を呼ぶ（ほかの検査とほかの spec に見本を残さない）
local function mihonDe(fn: (state: Dankai.State) -> ())
	Dankai.definitions[MIHON_ID] = MIHON
	local ok, err = pcall(fn, Dankai.new(MIHON_ID) :: Dankai.State)
	Dankai.definitions[MIHON_ID] = nil
	if not ok then
		error(err, 0)
	end
end

test(
	"表に誤りが無い（上忍・拠点は配置にあり、目標の文があり、勝ちの理由は勝ち）",
	function()
		expect(Dankai.check(
			joninOf,
			kyotenOf,
			function(id)
				return Serifu.textOf(id) ~= nil
			end,
			Shohai.isVictory,
			monOf,
			machiOf,
			function(id)
				return Characters.get(id) ~= nil
			end,
			shuryoOf,
			Haichi.mochikomiOf,
			mochibaOf,
			butaiOf,
			tobidoguOf
		)).toEqual({})
	end
)

test(
	"伊賀3 の 2 段の奇襲（#248）: 於兎の伏兵は窮地に置き換えて段の効果と持ち込みから外し（#339）、宇迦の大火計と沢の大火計地域も外した（#342）。返り討ちで味方の士気 +8",
	function()
		local kaisen = Dankai.danOf("Iga3", "Kaisen") :: Dankai.Dan
		-- 開戦の段の効果は無い（#367。於兎と宇迦は開始時から竹林・沢にいる。前は、この段が 2 人を出した）。於兎の伏兵は窮地
		-- （Kyuchi.luau の表）が 2 段の番に起こすので、秘計を使う効果は
		-- どの段にも無く、於兎は伏兵の秘計を持たない（持たせたままだと、敵軍の秘計の判断が竹林の中心で使って二重に出る）
		expect(kaisen.koka).toBe(nil)
		local tsukau = 0
		for _, dan in (Dankai.get("Iga3") :: Dankai.Teigi).dan do
			for _, k in dan.koka or {} do
				if k.shurui == "HikeiTsukau" then
					tsukau += 1
				end
			end
		end
		expect(tsukau).toBe(0)
		-- 宇迦の大火計の持ち込みも外した（#342。2 人の罠は窮地の伏兵だけ）
		expect(Haichi.mochikomiOf("Iga3")).toEqual({})
		-- 返り討ち（奇襲の段が済む）で味方軍の士気を上げる。量は Config
		local kishu = Dankai.danOf("Iga3", "Kishu") :: Dankai.Dan
		expect((kishu.koka :: { Dankai.Koka })[1]).toEqual({ shurui = "ShikiAgeru", gun = "Mikatagun" })
		expect(Dankai.shikiAgeOf("Iga3", "Kishu")).toBe(8)
		-- 於兎・宇迦の出る場所（守る拠点の中心。ずれは無い。#320）。大火計地域は無い（#342。前は沢の D1 と、敵の罠の
		-- 火の堀 D2・油の沢 D3・落石 D4・爆破罠 D5）
		local haichi = Haichi.get("Iga3") :: Haichi.Haichi
		local mejirushi = haichi.shikenMejirushi :: Haichi.ShikenMejirushi
		expect(#mejirushi.daikakeiChiiki).toBe(0)
		for _, butai in haichi.butai do
			if butai.id == "TekiOto" or butai.id == "TekiUka" then
				expect(butai.deruZure).toBe(nil)
				expect(butai.hoshin).toBe("Boei")
				-- 開始時からいる（待つ部隊でも、持ち場で待って動き出す部隊でもない。#367）
				expect(butai.machi).toBe(nil)
				expect(butai.mochiba).toBe(nil)
			end
		end
	end
)

test(
	"効果 Ugokidasu（#367）: 動き出させるのは配置の持ち場で待つ部隊で、部隊ごとに 1 回。持ち場で待つ部隊は、どれかの段で動き出させる。伊賀3 のほかに使うステージは無い",
	function()
		local saved = Dankai.definitions.Iga3
		-- 伊賀3 の 2 段（門の前の将 3 人を動き出させる段）の効果を kaeru で書き換えて検査する
		local function kensa(kaeru: (koka: { Dankai.Koka }) -> { Dankai.Koka }): { string }
			local teigi = table.clone(saved)
			local dan = table.clone(teigi.dan)
			dan[2] = table.clone(dan[2])
			expect(dan[2].id).toBe("Kishu")
			dan[2].koka = kaeru(table.clone(dan[2].koka :: { Dankai.Koka }))
			teigi.dan = dan
			Dankai.definitions.Iga3 = teigi
			local ok, kekka = pcall(function()
				return Dankai.check(
					joninOf,
					kyotenOf,
					function(id)
						return Serifu.textOf(id) ~= nil
					end,
					Shohai.isVictory,
					monOf,
					machiOf,
					function(id)
						return Characters.get(id) ~= nil
					end,
					shuryoOf,
					Haichi.mochikomiOf,
					mochibaOf
				)
			end)
			Dankai.definitions.Iga3 = saved
			assert(ok, kekka)
			return kekka
		end
		expect(kensa(function(koka)
			return koka
		end)).toEqual({})
		-- 持ち場で待つ部隊でない部隊（開始時からいる防衛の部隊・待つ部隊）は動き出させられない
		expect(kensa(function(koka)
			table.insert(koka, { shurui = "Ugokidasu", butai = { "TekiOto", "TekiNise" } })
			return koka
		end)).toEqual({
			"Iga3 の段 Kishu の動き出させる部隊 TekiOto は配置の持ち場で待つ部隊に無い",
			"Iga3 の段 Kishu の動き出させる部隊 TekiNise は配置の持ち場で待つ部隊に無い",
		})
		-- 同じ部隊を 2 回・空の並び
		expect(kensa(function(koka)
			table.insert(koka, { shurui = "Ugokidasu", butai = { "TekiBan4" } })
			table.insert(koka, { shurui = "Ugokidasu", butai = {} })
			return koka
		end)).toEqual({
			"Iga3 の段 Kishu の動き出させる部隊が無い",
			"Iga3 の部隊 TekiBan4 を段 Kishu と Okukuruwa で動き出させる",
		})
		-- 動き出させる段の無い持ち場で待つ部隊
		expect(kensa(function(koka)
			return { koka[1], { shurui = "Ugokidasu", butai = { "TekiBan1", "TekiBan3" } } }
		end)).toEqual({ "Iga3 の持ち場で待つ部隊 TekiBan2 を動き出させる段が無い" })
		-- 持ち場で待つ部隊を、待つ部隊の効果 Shutsugen では出せない
		expect(kensa(function(koka)
			table.insert(koka, { shurui = "Shutsugen", butai = { "TekiBan1" } })
			return koka
		end)).toEqual({ "Iga3 の段 Kishu の出す部隊 TekiBan1 は配置の待つ部隊に無い" })
		-- 効果 Ugokidasu を書いているのは伊賀3 と、伊賀4 の 2 段（西の陽動の風魔の 3 隊。#399）
		local kaita = {}
		for stageId, teigi in Dankai.definitions do
			for _, dan in teigi.dan do
				for _, koka in dan.koka or {} do
					if koka.shurui == "Ugokidasu" then
						table.insert(kaita, `{stageId}:{dan.id}`)
					end
				end
			end
		end
		table.sort(kaita)
		expect(kaita).toEqual({ "Iga3:Kishu", "Iga3:Okukuruwa", "Iga4:Monomi" })
	end
)

test(
	"効果 HikeiTsukau の誤り（上忍が配置に無い・秘計が無い・持ち込みに無い）を弾く（#248）",
	function()
		local saved = Dankai.definitions.Iga3
		-- 見本の持ち込み（伊賀3 の宇迦の大火計は #342 で外したので、検査の入力として渡す）
		local function mochikomiOf(_stageId: string): { [string]: { string } }
			return { KariUka = { "Daikakei" } }
		end
		local function kensa(k: Dankai.Koka): { string }
			local teigi = table.clone(saved)
			local dan = table.clone(teigi.dan)
			dan[1] = table.clone(dan[1])
			-- 開戦の段（効果は無い。#367）に、確かめる効果を足す
			local koka = table.clone(dan[1].koka or {})
			table.insert(koka, k)
			dan[1].koka = koka
			teigi.dan = dan
			Dankai.definitions.Iga3 = teigi
			local ok, kekka = pcall(function()
				return Dankai.check(
					joninOf,
					kyotenOf,
					function(id)
						return Serifu.textOf(id) ~= nil
					end,
					Shohai.isVictory,
					monOf,
					machiOf,
					function(id)
						return Characters.get(id) ~= nil
					end,
					shuryoOf,
					mochikomiOf
				)
			end)
			Dankai.definitions.Iga3 = saved
			assert(ok, kekka)
			return kekka
		end
		expect(kensa({ shurui = "HikeiTsukau", jonin = { "KariUka" }, hikei = "Daikakei" })).toEqual({})
		-- 使う場所の拠点は配置の拠点（#320）
		expect(kensa({
			shurui = "HikeiTsukau",
			jonin = { "KariUka" },
			hikei = "Daikakei",
			ichi = { kyoten = "NishiTake", zure = { x = 0, z = 110 } },
		})).toEqual({})
		expect(kensa({
			shurui = "HikeiTsukau",
			jonin = { "KariUka" },
			hikei = "Daikakei",
			ichi = { kyoten = "Nai", zure = { x = 0, z = 0 } },
		})).toEqual({ "Iga3 の段 Kaisen の秘計を使う場所の拠点 Nai が配置に無い" })
		expect(kensa({ shurui = "HikeiTsukau", jonin = { "KariUka" }, hikei = "Fukuhei" })).toEqual({
			"Iga3 の段 Kaisen の秘計 Fukuhei が KariUka の持ち込みに無い",
		})
		expect(kensa({ shurui = "HikeiTsukau", jonin = { "KariUka" }, hikei = "Nai" })).toEqual({
			"Iga3 の段 Kaisen の秘計 Nai は無い",
			"Iga3 の段 Kaisen の秘計 Nai が KariUka の持ち込みに無い",
		})
		expect(kensa({ shurui = "HikeiTsukau", jonin = { "Daremo" }, hikei = "Daikakei" })).toEqual({
			"Iga3 の段 Kaisen の秘計を使う上忍 Daremo が配置の部隊の上忍に無い",
		})
	end
)

test(
	"上忍の撃破の条件の対象は、配置の部隊の上忍か敵軍の首領。味方軍の首領と、効果の消す上忍・撃破を知らせる上忍には首領を書けない（#265）",
	function()
		-- 見本のステージの上忍・拠点・門・待つ部隊は伊賀2 の配置を借り、敵軍の首領だけを渡した関数で決める
		local function kensa(teigi: Dankai.Teigi, shuryo: ((stageId: string) -> string?)?): { string }
			local function kari<T>(fn: (stageId: string) -> T): (stageId: string) -> T
				return function(stageId)
					return fn(if stageId == MIHON_ID then "Iga2Shin" else stageId)
				end
			end
			local problems: { string } = {}
			Dankai.definitions[MIHON_ID] = teigi
			local ok, err = pcall(function()
				problems = Dankai.check(
					kari(joninOf),
					kari(kyotenOf),
					function()
						return true
					end,
					Shohai.isVictory,
					kari(monOf),
					kari(machiOf),
					function(id)
						return Characters.get(id) ~= nil
					end,
					shuryo
				)
			end)
			Dankai.definitions[MIHON_ID] = nil
			if not ok then
				error(err, 0)
			end
			-- 見本の段の将についての誤りだけを返す（借りた伊賀2 の配置の待つ部隊を出す段が無い、などは見ない）
			local mihon = {}
			for _, problem in problems do
				if string.find(problem, `{MIHON_ID} の段 Saigo`, 1, true) then
					table.insert(mihon, problem)
				end
			end
			return mihon
		end
		local function shuryoWa(id: string?): (stageId: string) -> string?
			return function(stageId)
				return if stageId == MIHON_ID then id else shuryoOf(stageId)
			end
		end
		local function teigiOf(joken: Dankai.Joken, koka: { Dankai.Koka }?): Dankai.Teigi
			return {
				dan = { { id = "Saigo", mokuhyo = "DankaiMihonShurai", joken = joken, koka = koka } },
				shori = "TekigunShuryoGekiha",
			}
		end
		local nai =
			`{MIHON_ID} の段 Saigo の上忍 ShikenShuryo が配置の部隊の上忍にも敵軍の首領にも無い`
		for _, joken in
			{
				{ shurui = "JoninGekiha", jonin = "ShikenShuryo" },
				{ shurui = "JoninZenin", joninList = { "KariSakuya", "ShikenShuryo" } },
				{ shurui = "JoninDareka", joninList = { "ShikenShuryo" } },
			} :: { Dankai.Joken }
		do
			-- 敵軍の首領なら書ける
			expect(kensa(teigiOf(joken), shuryoWa("ShikenShuryo"))).toEqual({})
			-- 首領のいないステージ・別の人が首領のステージ・首領を渡さない検査では、今までどおり見つかる
			expect(kensa(teigiOf(joken), shuryoWa(nil))).toEqual({ nai })
			expect(kensa(teigiOf(joken), shuryoWa("Atoza"))).toEqual({ nai })
			expect(kensa(teigiOf(joken), nil)).toEqual({ nai })
		end
		-- 配置の部隊の上忍は、首領のいるステージでも今までどおり書ける
		expect(kensa(teigiOf({ shurui = "JoninGekiha", jonin = "KariSakuya" }), shuryoWa("ShikenShuryo"))).toEqual({})
		-- 効果の対象（消す上忍・撃破を知らせる上忍）は配置の部隊の上忍だけで、敵軍の首領は書けない
		for _, shurui in { "JoninKieru", "GekihaShirase" } :: { "JoninKieru" | "GekihaShirase" } do
			local problems = kensa(
				teigiOf(
					{ shurui = "JoninGekiha", jonin = "KariSakuya" },
					{ { shurui = shurui, jonin = { "ShikenShuryo" } } }
				),
				shuryoWa("ShikenShuryo")
			)
			expect(#problems).toBe(1)
			expect(string.find(problems[1], "ShikenShuryo が配置の部隊の上忍に無い", 1, true) ~= nil).toBe(
				true
			)
		end
		-- 定義表の中で、敵軍の首領を対象にする段は伊賀3 と伊賀4（#415。孫市との決着）の最後の段だけ
		local aru = {}
		for stageId, teigi in Dankai.definitions do
			local shuryo = shuryoOf(stageId)
			for _, dan in teigi.dan do
				local joken = dan.joken
				if shuryo and (joken.jonin == shuryo or table.find(joken.joninList or {}, shuryo) ~= nil) then
					table.insert(aru, `{stageId}:{dan.id}:{shuryo}`)
				end
			end
		end
		table.sort(aru)
		expect(aru).toEqual({ "Iga3:Honmaru:KariGanziJo", "Iga4:Kessen:KariMagoichi" })
	end
)

test(
	"表のあるステージは定義表にあり、ふだんの勝ちを止める。無いステージは止めない",
	function()
		local count = 0
		for stageId in Dankai.definitions do
			count += 1
			expect(Stages.get(stageId) ~= nil).toBe(true)
			expect(Dankai.kachiTomeru(stageId)).toBe(true)
		end
		-- 伊賀2 の新しい配置と、伊賀3 の骨組み（#159）と、伊賀4 の骨組み（#362）
		expect(count).toBe(3)
		for stageId in Stages.definitions do
			if not Dankai.definitions[stageId] then
				expect(Dankai.kachiTomeru(stageId)).toBe(false)
				expect(Dankai.new(stageId)).toBe(nil)
			end
		end
		expect(Dankai.kachiTomeru(nil)).toBe(false)
		expect(Dankai.kachiTomeru("Nobody")).toBe(false)
	end
)

test("最初の評価で1段目の目標を1回だけ出し、何も起きなければ進まない", function()
	mihonDe(function(state)
		local kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({})
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Shurai")
		expect(kekka.owari).toBe(false)
		local nido = Dankai.susumu(state, false)
		expect(nido.sunda).toEqual({})
		expect(nido.tsugi).toBe(nil)
		expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Shurai")
	end)
end)

test("順に済ませると、段ごとに次の目標が出て、脱出の到達で全部済む", function()
	mihonDe(function(state)
		Dankai.susumu(state, false)
		Dankai.okiru(state, "KariKohaku")
		local ichi = Dankai.susumu(state, false)
		expect(ichi.sunda).toEqual({ "Shurai" })
		expect((ichi.tsugi :: Dankai.Dan).id).toBe("Kyushutsu")
		expect(ichi.owari).toBe(false)
		expect(Dankai.totatsuOf(state)).toBe(nil)
		Dankai.okiru(state, "KariSakuya")
		local ni = Dankai.susumu(state, false)
		expect(ni.sunda).toEqual({ "Kyushutsu" })
		expect((ni.tsugi :: Dankai.Dan).id).toBe("Dasshutsu")
		expect(Dankai.totatsuOf(state)).toBe("Karamete")
		expect(Dankai.owatta(state)).toBe(false)
		local san = Dankai.susumu(state, true)
		expect(san.sunda).toEqual({ "Dasshutsu" })
		expect(san.tsugi).toBe(nil)
		expect(san.owari).toBe(true)
		expect(Dankai.owatta(state)).toBe(true)
		expect(Dankai.imaOf(state)).toBe(nil)
		-- 済んだ後は何度呼んでも変わらない
		local ato = Dankai.susumu(state, true)
		expect(ato.sunda).toEqual({})
		expect(ato.owari).toBe(true)
	end)
end)

test("脱出の段の前に搦手門にいても済まない（段を飛ばせない）", function()
	mihonDe(function(state)
		local hajime = Dankai.susumu(state, true)
		expect(hajime.sunda).toEqual({})
		expect(hajime.owari).toBe(false)
		Dankai.okiru(state, "KariKohaku")
		local ichi = Dankai.susumu(state, true)
		expect(ichi.sunda).toEqual({ "Shurai" })
		expect(ichi.owari).toBe(false)
		expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Kyushutsu")
	end)
end)

test(
	"撃破で救出の段が済んだ同じ評価では、その前の位置のまま脱出の段を済ませない（次の評価で到達を調べ直す）",
	function()
		mihonDe(function(state)
			Dankai.okiru(state, "KariKohaku")
			Dankai.okiru(state, "KariSakuya")
			-- 呼ぶ側は、呼んだときの番（襲来）が到達の段でないので false を渡すが、true が来ても使わない
			local kekka = Dankai.susumu(state, true)
			expect(kekka.sunda).toEqual({ "Shurai", "Kyushutsu" })
			expect((kekka.tsugi :: Dankai.Dan).id).toBe("Dasshutsu")
			expect(kekka.owari).toBe(false)
			local tsugi = Dankai.susumu(state, true)
			expect(tsugi.sunda).toEqual({ "Dasshutsu" })
			expect(tsugi.owari).toBe(true)
		end)
	end
)

test(
	"先に奥御殿の将を倒しても覚えていて、大手門の将を倒したときに救出の段も済む",
	function()
		mihonDe(function(state)
			Dankai.susumu(state, false)
			Dankai.okiru(state, "KariSakuya")
			local mada = Dankai.susumu(state, false)
			expect(mada.sunda).toEqual({})
			expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Shurai")
			Dankai.okiru(state, "KariKohaku")
			local kekka = Dankai.susumu(state, false)
			expect(kekka.sunda).toEqual({ "Shurai", "Kyushutsu" })
			-- 飛ばした救出の段の目標は出さず、番の来た脱出の段の目標だけを出す
			expect((kekka.tsugi :: Dankai.Dan).id).toBe("Dasshutsu")
		end)
	end
)

test("首領やほかの上忍の撃破では進まない", function()
	mihonDe(function(state)
		Dankai.susumu(state, false)
		for _, id in { "KariGanzi", "Hayate", "ShikenJonin1", "KaseiJonin1" } do
			Dankai.okiru(state, id)
		end
		expect(Dankai.susumu(state, false).sunda).toEqual({})
	end)
end)

test("到達は中心から TotatsuHankei 以内（縁を含む）で、拠点の内寸に収まる", function()
	local hankei = Config.Dankai.TotatsuHankei
	expect(Dankai.totatsuNai(100, 200, 100, 200)).toBe(true)
	expect(Dankai.totatsuNai(100 + hankei, 200, 100, 200)).toBe(true)
	expect(Dankai.totatsuNai(100 + hankei + 0.1, 200, 100, 200)).toBe(false)
	expect(Dankai.totatsuNai(100, 200 - hankei - 0.1, 100, 200)).toBe(false)
	local ichi = ((Haichi.get("Iga2Shin") :: Haichi.Haichi).shikenMejirushi :: Haichi.ShikenMejirushi).kyoten.DasshutsuChi
	expect(hankei * 2 <= math.min(ichi.sizeX, ichi.sizeZ)).toBe(true)
	expect(Config.Dankai.Interval > 0 and Config.Dankai.Interval <= 1).toBe(true)
end)

test(
	"段階の目標のあるステージでは、首領の撃破と本陣の制圧を外すと勝ちにならず、負けと脱出はそのまま通る",
	function()
		local teigi = Dankai.get("Iga2Shin") :: Dankai.Teigi
		local function hantei(conditions: { RemoteSchema.ResultReason }): Shohai.Shohai?
			return Shohai.judge(Shohai.kachiNozoku(conditions, teigi.shori))
		end
		expect(hantei({ "TekigunShuryoGekiha" })).toBe(nil)
		expect(hantei({ "TekigunHonjinSeiatsu" })).toBe(nil)
		expect(hantei({ "TekigunHonjinSeiatsu", "TekigunShuryoGekiha" })).toBe(nil)
		expect(hantei({ "Dasshutsu" })).toEqual({ victory = true, reason = "Dasshutsu" })
		expect(hantei({ "TekigunShuryoGekiha", "Dasshutsu" })).toEqual({ victory = true, reason = "Dasshutsu" })
		expect(hantei({ "TekigunShuryoGekiha", "MikatagunHonjinKanraku" })).toEqual({
			victory = false,
			reason = "MikatagunHonjinKanraku",
		})
		-- 脱出と同じ時に負けが起きたら、負けが先
		expect(hantei({ "Dasshutsu", "SoloShibo" })).toEqual({ victory = false, reason = "SoloShibo" })
		-- 外した表は写しで、元の並びは変えない
		local moto: { RemoteSchema.ResultReason } = { "TekigunShuryoGekiha", "TimeUp" }
		expect(Shohai.kachiNozoku(moto, nil)).toEqual({ "TimeUp" })
		expect(moto).toEqual({ "TekigunShuryoGekiha", "TimeUp" })
	end
)

test("目標の指示の ID は Mokuhyo の目標として扱われ、対象は上忍か拠点", function()
	expect(Mokuhyo.isMokuhyo("DankaiIga2ShinShurai")).toBe(true)
	expect(Mokuhyo.taishoOf("DankaiIga2ShinShurai")).toBe("KariSakuya")
	expect(Mokuhyo.taishoOf("DankaiIga2ShinYonban")).toBe("Toride4")
	expect(Mokuhyo.taishoOf("DankaiIga2ShinKyushutsu")).toBe("Toride9")
	expect(Mokuhyo.taishoOf("DankaiIga2ShinDasshutsu")).toBe("DasshutsuChi")
	expect(Dankai.hyojiBunOf(Mokuhyo.textOf("DankaiIga2ShinDasshutsu") :: string)).toBe(
		"六の門を抜けて脱出地点へ急げ！"
	)
	-- 伊賀1の目標は今までどおり
	expect(Mokuhyo.taishoOf("MokuhyoAun")).toBe("Aun")
	-- 伊賀1の目標の表（きっかけと先に済ませる段階）には入れない
	expect(#Mokuhyo.entriesOf("Iga2Shin")).toBe(0)
end)

test("今の段の目標は、戦闘の出撃メンバーの間だけ残して出す", function()
	expect(Dankai.nokosuBunOf("大手門の狐白を撃破せよ！", true)).toBe(
		"大手門の狐白を撃破せよ！"
	)
	-- 決着・イベントシーン・リザルト・待機中は残さない
	expect(Dankai.nokosuBunOf("大手門の狐白を撃破せよ！", false)).toBe(nil)
	-- 段階の目標の無いステージ（伊賀1など）と、全部済んだ後は Attribute が空
	expect(Dankai.nokosuBunOf("", true)).toBe(nil)
	expect(Dankai.nokosuBunOf(nil, true)).toBe(nil)
	expect(Dankai.nokosuBunOf(1, true)).toBe(nil)
end)

test(
	"届いた目標の指示は、残している文と同じなら音だけ、前の段なら出さず、段階の目標でなければ今までどおり",
	function()
		local ima = "奥御殿の咲耶を撃破し、令たちを救出せよ！"
		expect(Dankai.todokiOf(true, ima, ima)).toBe("Oto")
		-- 遅れて届いた前の段
		expect(Dankai.todokiOf(true, "大手門の狐白を撃破せよ！", ima)).toBe("Suteru")
		-- 残していない間（戦闘の出撃メンバーでない・全部済んだ後）に届いた段階の目標
		expect(Dankai.todokiOf(true, ima, nil)).toBe("Suteru")
		-- 伊賀1の目標は、残している文があっても無くても今までどおり
		expect(Dankai.todokiOf(false, "アウンを撃破せよ！", nil)).toBe("Ichiji")
		expect(Dankai.todokiOf(false, "アウンを撃破せよ！", ima)).toBe("Ichiji")
		-- 段階の目標でなくても、残している枠と同じ文なら音だけ（伊賀1 の目標も同じ入口。#227）
		expect(Dankai.todokiOf(false, "アウンを撃破せよ！", "アウンを撃破せよ！")).toBe("Oto")
		-- 段階の目標の文は、どれも Serifu にあって空でない（残して出す文になる）
		for id in Dankai.taishoOfMokuhyo() do
			local text = Serifu.textOf(id)
			expect(type(text) == "string" and text ~= "").toBe(true)
		end
	end
)

test(
	"目標を残して出している間は、知らせの件数の上限を1つ減らす（1 より下げない）",
	function()
		expect(Dankai.shiraseJogenOf(4, false)).toBe(4)
		expect(Dankai.shiraseJogenOf(4, true)).toBe(3)
		expect(Dankai.shiraseJogenOf(1, true)).toBe(1)
	end
)

test("残して出している目標の枠は、PC ではいつも見せる", function()
	expect(Dankai.nokoshiMieruOf(false, false, true, 0)).toBe(true)
	expect(Dankai.nokoshiMieruOf(false, false, true, 3)).toBe(true)
	expect(Dankai.nokoshiMieruOf(false, false, false, 3)).toBe(true)
end)

test(
	"残して出している目標の枠は、スマホの小さい画面ではほかの知らせが見えている間だけ隠す（並びを 1 段で使う。2 段が入る場面でも変えない）",
	function()
		for _, niDan in { true, false } do
			expect(Dankai.nokoshiMieruOf(true, true, niDan, 0)).toBe(true)
			expect(Dankai.nokoshiMieruOf(true, true, niDan, 1)).toBe(false)
			expect(Dankai.nokoshiMieruOf(true, true, niDan, 2)).toBe(false)
		end
	end
)

test(
	"残して出している目標の枠は、タブレットのタッチの配置では 2 段が入れば見せたままにし、入らない間はほかの知らせが見えている間だけ隠す",
	function()
		-- 2 段が入る（1179×819 など）。知らせと 2 段で並ぶ
		expect(Dankai.nokoshiMieruOf(true, false, true, 0)).toBe(true)
		expect(Dankai.nokoshiMieruOf(true, false, true, 1)).toBe(true)
		-- 2 段が入らない（狭い画面で会話の枠の下へ寄った間）。知らせの間だけ隠す
		expect(Dankai.nokoshiMieruOf(true, false, false, 0)).toBe(true)
		expect(Dankai.nokoshiMieruOf(true, false, false, 1)).toBe(false)
	end
)

test(
	"見えているほかの知らせには、保持している知らせ・表示枠をゆずって隠している枠・残して出している目標の枠そのものを数えない",
	function()
		expect(Dankai.nokoshiKazoeruOf(false, false, false)).toBe(true)
		expect(Dankai.nokoshiKazoeruOf(true, false, false)).toBe(false)
		expect(Dankai.nokoshiKazoeruOf(false, true, false)).toBe(false)
		expect(Dankai.nokoshiKazoeruOf(false, false, true)).toBe(false)
		-- 残す目標の枠だけが出ている間は、ほかの知らせ 0 件として見せる。見えている知らせが 1 件来たら、スマホでは隠す
		local function kazu(waku: { { hoji: boolean, yuzuri: boolean, nokoshi: boolean } }): number
			local n = 0
			for _, w in waku do
				if Dankai.nokoshiKazoeruOf(w.hoji, w.yuzuri, w.nokoshi) then
					n += 1
				end
			end
			return n
		end
		local nokoshi = { hoji = false, yuzuri = false, nokoshi = true }
		local shirase = { hoji = false, yuzuri = false, nokoshi = false }
		local hoji = { hoji = true, yuzuri = false, nokoshi = false }
		expect(Dankai.nokoshiMieruOf(true, true, false, kazu({ nokoshi }))).toBe(true)
		expect(Dankai.nokoshiMieruOf(true, true, false, kazu({ nokoshi, hoji }))).toBe(true)
		expect(Dankai.nokoshiMieruOf(true, true, false, kazu({ nokoshi, shirase }))).toBe(false)
	end
)

-- 目標の文を見せておく秒（#201 の本人の依頼 2026-11-27「出っ放しで見づらい」）

test(
	"残した目標の枠は、見えていた秒の合計が BunByo 秒に達したら残りが 0 になり、隠れている間は減らない",
	function()
		local byo = Config.Mokuhyo.BunByo
		-- 見せ始めてからの秒だけ減る
		expect(Dankai.bunNokoriOf(byo, 100, 100)).toBe(byo)
		expect(Dankai.bunNokoriOf(byo, 100, 102)).toBe(byo - 2)
		expect(Dankai.bunNokoriOf(byo, 100, 100 + byo)).toBe(0)
		expect(Dankai.bunNokoriOf(byo, 100, 100 + byo + 30)).toBe(0)
		-- 隠れている間（見せ始めた時刻が無い）は、どれだけ経っても減らない
		expect(Dankai.bunNokoriOf(byo, nil, 500)).toBe(byo)
		expect(Dankai.bunNokoriOf(1.5, nil, 500)).toBe(1.5)
		-- 2 秒見えて隠れ、また見えたら、残りの 3 秒から数える（出撃の始めに開始の台詞で隠れていた間は数えない）
		local nokori = Dankai.bunNokoriOf(byo, 10, 12)
		expect(nokori).toBe(byo - 2)
		expect(Dankai.bunNokoriOf(nokori, 40, 40 + (byo - 2) - 0.5) > 0).toBe(true)
		expect(Dankai.bunNokoriOf(nokori, 40, 40 + (byo - 2))).toBe(0)
		-- 時計が戻っても増やさず、負にもしない
		expect(Dankai.bunNokoriOf(byo, 100, 99)).toBe(byo)
		expect(Dankai.bunNokoriOf(-1, nil, 0)).toBe(0)
	end
)

test(
	"残した目標の枠は、段が替わった時と今の段の指示が届いた時だけ、初めから見せ直す",
	function()
		-- 段が替わって文が替わった
		expect(Dankai.bunMisenaosuOf(true, nil)).toBe(true)
		-- 今の段の指示が届いた（出撃の始めの指示と、制圧の段で残りの砦を示し直す指示）
		expect(Dankai.bunMisenaosuOf(false, "Oto")).toBe(true)
		expect(Dankai.bunMisenaosuOf(true, "Oto")).toBe(true)
		-- 文が同じで指示も届いていない（並びの決め直し・退避の台詞の確かめ）なら、見せ直さない（出しっぱなしに戻さない）
		expect(Dankai.bunMisenaosuOf(false, nil)).toBe(false)
		-- 遅れて届いた前の段の指示と、段階の目標でない指示では見せ直さない
		expect(Dankai.bunMisenaosuOf(false, "Suteru")).toBe(false)
		expect(Dankai.bunMisenaosuOf(false, "Ichiji")).toBe(false)
		-- 制圧の段で拠点を 1 つ落として残りがあれば、同じ文の指示がもう 1 回届く（todokiOf は Oto のまま）
		local ima = "三の砦と四の砦を制圧せよ！"
		expect(Dankai.bunMisenaosuOf(false, Dankai.todokiOf(true, ima, ima))).toBe(true)
	end
)

test(
	"時間で消した目標の枠は並びの 1 枠を使わず、今の段の文は覚えたままにする",
	function()
		expect(Dankai.nokoshiWakuOf(true, false)).toBe(true)
		expect(Dankai.nokoshiWakuOf(true, true)).toBe(false)
		expect(Dankai.nokoshiWakuOf(false, false)).toBe(false)
		expect(Dankai.nokoshiWakuOf(false, true)).toBe(false)
		-- 消えている間は、段階の目標の無いステージと同じに、件数を減らさず、退避の知らせをゆずらせない
		local kieta = Dankai.nokoshiWakuOf(true, true)
		expect(Dankai.shiraseJogenOf(4, kieta)).toBe(4)
		expect(Dankai.shiraseJogenOf(Config.TouchControls.HikeiNoticeMax, kieta)).toBe(
			Config.TouchControls.HikeiNoticeMax
		)
		expect(Dankai.taihiYuzuruOf(true, true, false, kieta, 1, true)).toBe(false)
		expect(Dankai.taihiMotsuOf(true, true, false, kieta, 1, true)).toBe(false)
		-- 見えている間は今までどおり
		local deteiru = Dankai.nokoshiWakuOf(true, false)
		expect(Dankai.shiraseJogenOf(4, deteiru)).toBe(3)
		expect(Dankai.taihiYuzuruOf(true, true, false, deteiru, 1, true)).toBe(true)
		-- 消えていても、今の段の文を覚えていれば、届いた今の段の指示は捨てない（音と丸い強調を出し、枠を見せ直す）
		local ima = "奥御殿の咲耶を撃破し、令たちを救出せよ！"
		expect(Dankai.todokiOf(true, ima, ima)).toBe("Oto")
		-- 退避の知らせを待つかは、消えていても今の段の文があれば待つ（段の進みが後から届くと枠が出し直される）
		expect(Dankai.taihiMatsuOf(true, true)).toBe(true)
	end
)

test(
	"ゆずれる退避の知らせは、相手の軍の上忍の予備兵のある一時退避だけ。予備兵なし・危機の知らせ・ほかの種類はゆずらない",
	function()
		expect(Dankai.taihiShiraseOf("Taihi", false)).toBe(true)
		-- 予備兵なしの一時退避は、会話が予備兵の無いことを伝えないので隠さない（#159 の PM判断 2026-11-19 11:45）
		expect(Dankai.taihiShiraseOf("Fuka", false)).toBe(false)
		-- 自分の軍の上忍の一時退避は危機の知らせ（DaiEnshutsu.isKikiGundan）
		expect(Dankai.taihiShiraseOf("Taihi", true)).toBe(false)
		expect(Dankai.taihiShiraseOf("Fuka", true)).toBe(false)
		for _, kind in { "Saishutsugeki", "Tettai", "Kikan", "Uchitori" } do
			expect(Dankai.taihiShiraseOf(kind, false)).toBe(false)
		end
	end
)

test(
	"予備兵なしの一時退避の台詞の候補は、予備兵が無いとは言わない（知らせを隠すと伝わらない）",
	function()
		for _, kumi in TaihiSerifu.kumi do
			for _, line in kumi.taihi do
				local text = Serifu.textOf(line.id)
				expect(text ~= nil).toBe(true)
				expect(string.find(text :: string, "予備兵", 1, true)).toBe(nil)
			end
		end
	end
)

test(
	"退避の知らせは、その上忍の退避の台詞が順番を待っている間、ゆずる場面と同じ条件で出さずに持つ（2 人を同時に倒したときの 2 人目）",
	function()
		local byo = Config.Dankai.TaihiYuzuriByo
		-- スマホの小さい画面と、2 段が入らないタブレットのタッチの配置
		expect(Dankai.taihiMotsuOf(true, true, false, true, 0.2, true)).toBe(true)
		expect(Dankai.taihiMotsuOf(true, false, false, true, 0.2, true)).toBe(true)
		-- 台詞が順番を待っていなければ持たない（今までどおり出す）
		expect(Dankai.taihiMotsuOf(true, true, false, true, 0.2, false)).toBe(false)
		-- 2 段が入る・PC・目標を残して出していない・段が進んでいない・進んでから時間がたった
		expect(Dankai.taihiMotsuOf(true, false, true, true, 0.2, true)).toBe(false)
		expect(Dankai.taihiMotsuOf(false, false, false, true, 0.2, true)).toBe(false)
		expect(Dankai.taihiMotsuOf(true, true, false, false, 0.2, true)).toBe(false)
		expect(Dankai.taihiMotsuOf(true, true, false, true, nil, true)).toBe(false)
		expect(Dankai.taihiMotsuOf(true, true, false, true, byo + 0.01, true)).toBe(false)
	end
)

test(
	"持っている退避の知らせは、台詞の番が来たらゆずり、待っている間は持ち、台詞が出ないまま外れたら出す。戦闘の外では出さない",
	function()
		expect(Dankai.taihiMotsuOwariOf(true, false, true, true)).toBe("Yuzuru")
		expect(Dankai.taihiMotsuOwariOf(false, true, true, true)).toBe("Motsu")
		-- 期限切れ・押し出し・矛盾の整理で、出ないまま順番待ちから外れた（会話が説明しない。黙って隠さない）
		expect(Dankai.taihiMotsuOwariOf(false, false, true, true)).toBe("Dasu")
		-- 同じ上忍の次の退避の台詞が待っていても、今出ている台詞が説明していればゆずる
		expect(Dankai.taihiMotsuOwariOf(true, true, true, true)).toBe("Yuzuru")
		-- 決着・リザルトへ進んだ後は、どの場合も出さない
		for _, setsumei in { true, false } do
			for _, machiSerifu in { true, false } do
				for _, waku in { true, false } do
					expect(Dankai.taihiMotsuOwariOf(setsumei, machiSerifu, false, waku)).toBe("Suteru")
				end
			end
		end
	end
)

test(
	"持っている退避の知らせは、目標の枠が時間で消えたら、台詞の番を待たずに出す（文が消えたら、ゆずりも終える。#201）",
	function()
		-- 枠が時間で消えた（今の段の文は覚えている）
		local waku = Dankai.nokoshiWakuOf(true, true)
		expect(waku).toBe(false)
		for _, setsumei in { true, false } do
			for _, machiSerifu in { true, false } do
				expect(Dankai.taihiMotsuOwariOf(setsumei, machiSerifu, true, waku)).toBe("Dasu")
			end
		end
		-- 指示が届いて枠を見せ直したら、今までどおり（台詞の番が来たらゆずり、待っている間は持つ）
		local misenaoshi = Dankai.nokoshiWakuOf(true, false)
		expect(Dankai.taihiMotsuOwariOf(true, false, true, misenaoshi)).toBe("Yuzuru")
		expect(Dankai.taihiMotsuOwariOf(false, true, true, misenaoshi)).toBe("Motsu")
		-- 枠が消えた後に届いた退避の知らせは、ゆずる秒の内でも、ゆずらず、持ち始めもしない
		local keika = Config.Dankai.TaihiYuzuriByo - 0.5
		expect(Dankai.taihiYuzuruOf(true, false, false, true, keika, true)).toBe(true)
		expect(Dankai.taihiYuzuruOf(true, false, false, waku, keika, true)).toBe(false)
		expect(Dankai.taihiMotsuOf(true, false, false, waku, keika, true)).toBe(false)
	end
)

test(
	"会話の枠が退避を説明しているのは、知らせと同じ ID の上忍が一時退避の台詞を話している間だけ（#424）",
	function()
		expect(Dankai.taihiSetsumeiOf(true, "Kohaku", "Kohaku")).toBe(true)
		-- 別の上忍の一時退避の台詞
		expect(Dankai.taihiSetsumeiOf(true, "Sakuya", "Kohaku")).toBe(false)
		-- 同じ上忍の、一時退避でない台詞
		expect(Dankai.taihiSetsumeiOf(false, "Kohaku", "Kohaku")).toBe(false)
		-- 台詞を出していない
		expect(Dankai.taihiSetsumeiOf(false, nil, "Kohaku")).toBe(false)
		expect(Dankai.taihiSetsumeiOf(true, nil, "Kohaku")).toBe(false)
		-- 上忍の ID が分からない知らせは、説明していない扱い（今までどおり出す）
		expect(Dankai.taihiSetsumeiOf(true, "Kohaku", nil)).toBe(false)
		expect(Dankai.taihiSetsumeiOf(true, nil, nil)).toBe(false)
	end
)

test(
	"退避の知らせは、1 段しか入らないタッチの配置で段が進んだ直後、会話の枠が説明している間だけ新しい目標へゆずる",
	function()
		local byo = Config.Dankai.TaihiYuzuriByo
		-- スマホの小さい画面（いつも 1 段。2 段が入る値でも変えない）
		expect(Dankai.taihiYuzuruOf(true, true, false, true, 0, true)).toBe(true)
		expect(Dankai.taihiYuzuruOf(true, true, true, true, 0.3, true)).toBe(true)
		-- タブレットのタッチの配置は、2 段が入らない間だけ
		expect(Dankai.taihiYuzuruOf(true, false, false, true, 0, true)).toBe(true)
		expect(Dankai.taihiYuzuruOf(true, false, true, true, 0, true)).toBe(false)
		-- PC は今までどおり並べる
		expect(Dankai.taihiYuzuruOf(false, false, true, true, 0, true)).toBe(false)
		expect(Dankai.taihiYuzuruOf(false, false, false, true, 0, true)).toBe(false)
		-- 目標を残して出していないステージ（伊賀1・試験用ステージ）
		expect(Dankai.taihiYuzuruOf(true, true, false, false, 0, true)).toBe(false)
		-- 会話の枠が説明していない退避は、今までどおり出す
		expect(Dankai.taihiYuzuruOf(true, true, false, true, 0, false)).toBe(false)
		expect(Dankai.taihiYuzuruOf(true, false, false, true, 0, false)).toBe(false)
		-- 段が進んでいない・進んでから時間がたった（同じ上忍の再起の後の退避など）
		expect(Dankai.taihiYuzuruOf(true, true, false, true, nil, true)).toBe(false)
		expect(Dankai.taihiYuzuruOf(true, true, false, true, byo, true)).toBe(true)
		expect(Dankai.taihiYuzuruOf(true, true, false, true, byo + 0.01, true)).toBe(false)
		expect(Dankai.taihiYuzuruOf(true, false, false, true, byo + 0.01, true)).toBe(false)
		expect(Dankai.taihiYuzuruOf(true, true, false, true, -0.01, true)).toBe(false)
	end
)

test(
	"退避の知らせを出す前に待つのは、目標を残して出しているタッチの配置の間だけ（待つ秒は読むのを妨げない短さ）",
	function()
		expect(Dankai.taihiMatsuOf(true, true)).toBe(true)
		expect(Dankai.taihiMatsuOf(true, false)).toBe(false)
		expect(Dankai.taihiMatsuOf(false, true)).toBe(false)
		expect(Dankai.taihiMatsuOf(false, false)).toBe(false)
		expect(Config.Dankai.TaihiMachiByo > 0).toBe(true)
		expect(Config.Dankai.TaihiMachiByo <= 0.5).toBe(true)
	end
)

test(
	"待っている退避の知らせは、会話の枠が説明していて 2 段が入るタブレットのタッチの配置ならすぐ出す（ゆずる場面ではすぐ出さない）",
	function()
		expect(Dankai.taihiSuguOf(false, true, true)).toBe(true)
		-- 退避の台詞の枠がまだ無い（2 段が入るかが決まっていない）
		expect(Dankai.taihiSuguOf(false, true, false)).toBe(false)
		-- 1 段しか入らない間は、段の進みが届くのを待つ
		expect(Dankai.taihiSuguOf(false, false, true)).toBe(false)
		expect(Dankai.taihiSuguOf(true, true, true)).toBe(false)
		expect(Dankai.taihiSuguOf(true, false, true)).toBe(false)
		-- すぐ出す場面は、ゆずる場面と重ならない
		for _, sumaho in { true, false } do
			for _, niDan in { true, false } do
				if Dankai.taihiSuguOf(sumaho, niDan, true) then
					expect(Dankai.taihiYuzuruOf(true, sumaho, niDan, true, 0, true)).toBe(false)
				end
			end
		end
	end
)

test(
	"待っていた退避の知らせは、待つ間に後から出た知らせで並びが埋まっていたら出さない（後から届いた知らせを押し出さない）",
	function()
		-- タッチの配置で目標を残して出している間は 1 件（Config の TouchControls.HikeiNoticeMax から残す枠の分を引いて 1 より下げない）
		local jogen = Dankai.shiraseJogenOf(Config.TouchControls.HikeiNoticeMax, true)
		expect(Dankai.taihiOsareOf(0, jogen)).toBe(false)
		expect(Dankai.taihiOsareOf(jogen, jogen)).toBe(true)
		expect(Dankai.taihiOsareOf(jogen + 1, jogen)).toBe(true)
		-- 上限が 2 件なら、後の 1 件だけでは押し出されない
		expect(Dankai.taihiOsareOf(1, 2)).toBe(false)
		expect(Dankai.taihiOsareOf(2, 2)).toBe(true)
	end
)

test("ゆずる秒は、知らせを出しておく秒より長い", function()
	expect(Config.Dankai.TaihiYuzuriByo > Config.Hikei.NoticeTime).toBe(true)
end)

-- 伊賀2 の新しい配置（#159 の PM判断 2026-11-20）
local function shin(): Dankai.State
	local state = Dankai.new("Iga2Shin") :: Dankai.State
	Dankai.susumu(state, false)
	return state
end

-- 伊賀2 の新しい配置の段を、今の番が段 danId になるまで窓口と同じ飛ばし方で進める（撃破と制圧の記録は変えない）
local function susumeru(state: Dankai.State, danId: string)
	while (Dankai.imaOf(state) :: Dankai.Dan).id ~= danId do
		Dankai.tobasu(state)
	end
end

-- 伊賀2 の新しい配置の段を、今の番が段 danId になるまで窓口と同じ飛ばし方で進めた記録
local function shinMade(danId: string): Dankai.State
	local state = shin()
	susumeru(state, danId)
	return state
end

test("新しい配置は 10 段で、最後は脱出地点への到達で勝つ", function()
	local teigi = Dankai.get("Iga2Shin") :: Dankai.Teigi
	local ids = {}
	for _, dan in teigi.dan do
		table.insert(ids, dan.id)
	end
	expect(ids).toEqual({
		"Shurai",
		"Yonban",
		"Goban",
		"GobanGekiha",
		"Nanaban",
		"NanabanGekiha",
		"Kyushutsu",
		"Wana",
		"WanaGekiha",
		"Dasshutsu",
	})
	expect(teigi.shori).toBe("Dasshutsu")
	-- 4 人を別々の拠点に散らした後（#199 の本人の依頼 2026-11-27）: 四の砦だけを落とす段と、九の砦と十の砦を落とす救出の段
	expect(teigi.dan[2].joken).toEqual({ shurui = "Seiatsu", kyotenList = { "Toride4" } })
	expect(teigi.dan[7].joken).toEqual({ shurui = "Seiatsu", kyotenList = { "Toride9", "Toride10" } })
	-- 終盤の延長（本人の指示 2026-11-27）: 十一の砦へ入ると罠。岩爺 3 人を全員倒す（#202 の本人の指示 2026-11-28
	-- 「3体倒さないと終わらないようにしたい」。前は誰か 1 人）
	expect(teigi.dan[8].joken).toEqual({ shurui = "Totatsu", kyoten = "Toride11" })
	expect(teigi.dan[9].joken).toEqual({
		shurui = "JoninZenin",
		joninList = { "KariGanziGen1", "KariGanziGen2", "KariGanziGen3" },
	})
	expect(teigi.dan[10].joken).toEqual({ shurui = "Totatsu", kyoten = "DasshutsuChi" })
	-- 罠の番の目標の文は罠を明かさない（岩爺に触れない）。倒すまでは撃破、倒した後は脱出の文（#202）
	local wana = Serifu.textOf(teigi.dan[8].mokuhyo) :: string
	local gekiha = Serifu.textOf(teigi.dan[9].mokuhyo) :: string
	local dasshutsu = Serifu.textOf(teigi.dan[10].mokuhyo) :: string
	expect(string.find(wana, "岩爺", 1, true)).toBe(nil)
	expect(string.find(gekiha, "岩爺", 1, true) ~= nil).toBe(true)
	expect(string.find(gekiha, "撃破", 1, true) ~= nil).toBe(true)
	expect(string.find(dasshutsu, "脱出", 1, true) ~= nil).toBe(true)
	expect(string.find(dasshutsu, "撃破", 1, true)).toBe(nil)
	-- 3 つの文は別（段が替わるたびに新しい指示として出る）
	expect(wana == gekiha or gekiha == dasshutsu or wana == dasshutsu).toBe(false)
end)

test(
	"罠の岩爺は 3 人を全員倒すまで済まない。倒した 1 人ごとに撃破の知らせをその場で出し、倒す前に脱出地点へ着いても勝たない（#202 の本人の指示 2026-11-28）",
	function()
		local zenin = { "KariGanziGen1", "KariGanziGen2", "KariGanziGen3" }
		-- どの順で倒しても、3 人目で済む
		for _, jun in { { 1, 2, 3 }, { 3, 1, 2 }, { 2, 3, 1 } } do
			local state = shinMade("WanaGekiha")
			expect(Dankai.susumu(state, false).sunda).toEqual({})
			expect(Dankai.nokoriOf(state)).toEqual(zenin)
			expect(Dankai.taishoListOf(state)).toEqual(zenin)
			-- 前の出会いの岩爺の撃破では済まず、撃破の知らせも前倒ししない
			expect(Dankai.gekihaSuguOf(state, "KariGanzi")).toBe(false)
			Dankai.okiru(state, "KariGanzi")
			Dankai.okiru(state, "KariGanziAto")
			expect(Dankai.susumu(state, false).sunda).toEqual({})
			for bango, index in jun do
				local id = zenin[index]
				-- 倒した 1 人ごとに、部隊の全滅を待たずに撃破の知らせを出す（撃破を覚える前に決める。2 度は出さない）
				expect(Dankai.gekihaSuguOf(state, id)).toBe(true)
				Dankai.okiru(state, id)
				expect(Dankai.gekihaSuguOf(state, id)).toBe(false)
				-- 倒す前に脱出地点へ着いていても（到達 true）、3 人目までは済まず、勝ちにならない
				local kekka = Dankai.susumu(state, true)
				if bango < 3 then
					expect(kekka.sunda).toEqual({})
					expect(kekka.owari).toBe(false)
					expect(#Dankai.taishoListOf(state)).toBe(3 - bango)
					expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("WanaGekiha")
				else
					-- 3 人目で罠の段が済む。同じ評価の到達は次の段に使わない（脱出は次の評価で）
					expect(kekka.sunda).toEqual({ "WanaGekiha" })
					expect(kekka.owari).toBe(false)
					expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Dasshutsu")
				end
			end
			-- 3 人を倒した後に脱出地点へ着くと勝ち
			expect(Dankai.susumu(state, false).owari).toBe(false)
			local kachi = Dankai.susumu(state, true)
			expect(kachi.sunda).toEqual({ "Dasshutsu" })
			expect(kachi.owari).toBe(true)
		end
		-- ほかの段（五の砦の 3 人など）は、撃破の知らせを前倒ししない
		expect(Dankai.gekihaSuguOf(shinMade("GobanGekiha"), "KariGanzi")).toBe(false)
		local teigi = Dankai.get("Iga2Shin") :: Dankai.Teigi
		expect(teigi.dan[9].gekihaSugu).toBe(true)
		-- 罠の段が済むと、3 人を出し、敵軍の士気を上げ、敵軍に兵站切断の弱体を掛けず、外のアトザが六の門を開ける。
		-- 五の門は閉じない（4 人とハヤテも入って一緒に戦う）
		expect(teigi.dan[8].koka).toEqual({
			{ shurui = "Shutsugen", butai = { "TekiWana1", "TekiWana2", "TekiWana3" } },
			{ shurui = "ShikiAgeru", gun = "Tekigun" },
			{ shurui = "SetsudanMenjo", gun = "Tekigun", on = true },
			{ shurui = "MonAkeru", mon = "Mon6" },
		})
		expect((Dankai.shikiAgeOf("Iga2Shin", "Wana") :: number) > 0).toBe(true)
		-- 3 人を倒したら、敵軍の弱体の免除を戻す。幻として消す効果は使わない
		expect(teigi.dan[9].koka).toEqual({ { shurui = "SetsudanMenjo", gun = "Tekigun", on = false } })
	end
)

test(
	"士気の量の表はステージ ID が先で、別のステージの同じ段 ID に別の量を置ける。ほかのステージに書いた量は引かない（#159）",
	function()
		-- 仮のステージ ID と仮の表（本物の表にステージを足さない）
		local hyo = { Iga2Shin = { Wana = 30 }, DankaiKariStage = { Wana = 5, Hoka = 12 } }
		expect(Dankai.shikiAgeOf("Iga2Shin", "Wana", hyo)).toBe(30)
		expect(Dankai.shikiAgeOf("DankaiKariStage", "Wana", hyo)).toBe(5)
		expect(Dankai.shikiAgeOf("DankaiKariStage", "Hoka", hyo)).toBe(12)
		expect(Dankai.shikiAgeOf("Iga2Shin", "Hoka", hyo)).toBe(nil)
		expect(Dankai.shikiAgeOf("Nowhere", "Wana", hyo)).toBe(nil)
		expect(Dankai.shikiAgeOf("Iga2Shin", "Wana", {})).toBe(nil)
		-- 今の表（Config.luau の Dankai 節の ShikiAge）をたどる。どのステージも段の表を持ち、どの量も、効果 ShikiAgeru を持つ
		-- 段の正の量
		local kazu = 0
		for stageId, stage in Config.Dankai.ShikiAge :: { [string]: { [string]: number } } do
			for danId, ryo in stage do
				kazu += 1
				local dan = Dankai.danOf(stageId, danId) :: Dankai.Dan
				local ageru = false
				for _, koka in dan.koka or {} do
					ageru = ageru or koka.shurui == "ShikiAgeru"
				end
				expect(ageru).toBe(true)
				expect(ryo > 0).toBe(true)
				expect(Dankai.shikiAgeOf(stageId, danId)).toBe(ryo)
			end
		end
		expect(kazu >= 1).toBe(true)
		-- 検査: 伊賀2 と同じ段 ID（Wana）で士気を上げる段を持つ仮のステージは、自分のステージ ID の量が無いので見つかる
		-- （伊賀2 の量は借りない）。仮のステージの上忍・拠点・門・待つ部隊は、伊賀2 の配置を借りる
		local function kensa(): { string }
			local function kari<T>(fn: (stageId: string) -> T): (stageId: string) -> T
				return function(stageId)
					return fn(if stageId == MIHON_ID then "Iga2Shin" else stageId)
				end
			end
			return Dankai.check(
				kari(joninOf),
				kari(kyotenOf),
				function()
					return true
				end,
				Shohai.isVictory,
				kari(monOf),
				kari(machiOf),
				function(id)
					return Characters.get(id) ~= nil
				end
			)
		end
		local nai = `{MIHON_ID} の段 Wana の士気の量が Config.Dankai.ShikiAge の {MIHON_ID} に無い`
		expect(table.find(kensa(), nai)).toBe(nil)
		local mihon: Dankai.Teigi = {
			dan = {
				{
					id = "Wana",
					mokuhyo = "DankaiMihonShurai",
					joken = { shurui = "JoninGekiha", jonin = "KariKohaku" },
					koka = { { shurui = "ShikiAgeru", gun = "Tekigun" } },
				},
			},
			shori = "Dasshutsu",
		}
		Dankai.definitions[MIHON_ID] = mihon
		local ok, problems = pcall(kensa)
		Dankai.definitions[MIHON_ID] = nil
		if not ok then
			error(problems, 0)
		end
		expect(table.find(problems :: { string }, nai) ~= nil).toBe(true)
		expect(Dankai.shikiAgeOf(MIHON_ID, "Wana")).toBe(nil)
	end
)

test(
	"誰か 1 人の撃破の段（JoninDareka）は、どの 1 人を倒しても済み、済むまでは全員が対象（仕組みは残す。今の表では使わない）",
	function()
		local moto = Dankai.definitions.Iga2Shin
		local dan = table.clone(moto.dan)
		local kae = table.clone(dan[9])
		kae.joken = { shurui = "JoninDareka", joninList = { "KariGanziGen1", "KariGanziGen2", "KariGanziGen3" } }
		dan[9] = kae
		local kari = table.clone(moto)
		kari.dan = dan
		Dankai.definitions.Iga2Shin = kari
		local ok, problem = pcall(function()
			for _, taoshita in { "KariGanziGen1", "KariGanziGen2", "KariGanziGen3" } do
				local state = shinMade("WanaGekiha")
				expect(Dankai.nokoriOf(state)).toEqual({ "KariGanziGen1", "KariGanziGen2", "KariGanziGen3" })
				Dankai.okiru(state, taoshita)
				local kekka = Dankai.susumu(state, false)
				expect(kekka.sunda).toEqual({ "WanaGekiha" })
				expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Dasshutsu")
			end
		end)
		Dankai.definitions.Iga2Shin = moto
		if not ok then
			error(problem, 0)
		end
	end
)

test("全員撃破の段は、全員が倒れるまで済まず、順は問わない", function()
	local state = shin()
	Dankai.okiru(state, "KariKohaku")
	expect(Dankai.susumu(state, false).sunda).toEqual({})
	expect(Dankai.nokoriOf(state)).toEqual({ "KariSakuya" })
	Dankai.okiru(state, "KariSakuya")
	local kekka = Dankai.susumu(state, false)
	expect(kekka.sunda).toEqual({ "Shurai" })
	expect((kekka.tsugi :: Dankai.Dan).id).toBe("Yonban")
end)

test(
	"制圧の段は、どちらの順でも両方を落とすと済み、先に落としても覚えている",
	function()
		for _, jun in { { "Toride9", "Toride10" }, { "Toride10", "Toride9" } } do
			local state = shin()
			-- 救出の段の番の前（襲来の段の間）に落とした砦も覚える
			Dankai.seiatsu(state, jun[1])
			susumeru(state, "NanabanGekiha")
			for _, id in { "KariGanziAto", "KariSakuyaAto", "KariKohakuAto" } do
				Dankai.okiru(state, id)
			end
			expect(Dankai.susumu(state, false).sunda).toEqual({ "NanabanGekiha" })
			expect(Dankai.nokoriOf(state)).toEqual({ jun[2] })
			Dankai.seiatsu(state, jun[2])
			expect(Dankai.susumu(state, false).sunda).toEqual({ "Kyushutsu" })
			expect(Dankai.totatsuOf(state)).toBe("Toride11")
		end
	end
)

test(
	"1 つだけの制圧の段（四の砦）は、その砦を落とすと済み、三の砦を落としても済まない（#199）",
	function()
		local state = shinMade("Yonban")
		expect(Dankai.nokoriOf(state)).toEqual({ "Toride4" })
		-- 三の砦は段の拠点でない: 落としても済まず、対象も変わらず、示し直さない
		local san = Dankai.seiatsu(state, "Toride3")
		expect(san).toBe(true)
		expect(Dankai.shimeshiNaosuOf(state, "Toride3", san)).toBe(false)
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		expect(Dankai.nokoriOf(state)).toEqual({ "Toride4" })
		expect(Dankai.taishoListOf(state)).toEqual({ "Toride4" })
		-- 四の砦で段が済む: 残りが無いので示し直さない（次の段の指示が 1 回出るだけ）
		local yon = Dankai.seiatsu(state, "Toride4")
		expect(Dankai.shimeshiNaosuOf(state, "Toride4", yon)).toBe(false)
		local kekka = Dankai.susumu(state, false)
		expect(kekka.sunda).toEqual({ "Yonban" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Goban")
		expect(Dankai.totatsuOf(state)).toBe("Toride5")
		-- 襲来の段の番の間に三の砦だけを落としていても、四の砦の段は済まない
		local mae = shin()
		Dankai.seiatsu(mae, "Toride3")
		Dankai.okiru(mae, "KariSakuya")
		Dankai.okiru(mae, "KariKohaku")
		expect(Dankai.susumu(mae, false).sunda).toEqual({ "Shurai" })
		expect((Dankai.imaOf(mae) :: Dankai.Dan).id).toBe("Yonban")
		-- 四の砦を先に落としていれば、襲来の段が済むとすぐ済む
		local saki = shin()
		Dankai.seiatsu(saki, "Toride4")
		Dankai.okiru(saki, "KariSakuya")
		Dankai.okiru(saki, "KariKohaku")
		expect(Dankai.susumu(saki, false).sunda).toEqual({ "Shurai", "Yonban" })
	end
)

-- 数の欄のある制圧の段の見本（#246。将 1 人の撃破 → 3 拠点のうち kazu 個の制圧 → 到達）。どのステージにも無い。
-- 上忍と拠点の ID は伊賀2 の新しい配置のものを借りる
local KAZU_KYOTEN = { "Toride9", "Toride10", "Toride11" }
local function kazuMihon(kazu: number?): Dankai.Teigi
	return {
		dan = {
			{ id = "Mae", mokuhyo = "DankaiMihonKazuMae", joken = { shurui = "JoninGekiha", jonin = "KariKohaku" } },
			{
				id = "Kazu",
				mokuhyo = "DankaiMihonKazu",
				joken = { shurui = "Seiatsu", kyotenList = table.clone(KAZU_KYOTEN), kazu = kazu },
			},
			{
				id = "Ato",
				mokuhyo = "DankaiMihonKazuAto",
				joken = { shurui = "Totatsu", kyoten = "DasshutsuChi" },
			},
		},
		shori = "Dasshutsu",
	}
end

-- 見本の表 teigi を置いている間だけ fn を呼ぶ（ほかの検査とほかの spec に見本を残さない）
local function teigiDe(teigi: Dankai.Teigi, fn: () -> ())
	Dankai.definitions[MIHON_ID] = teigi
	local ok, err = pcall(fn)
	Dankai.definitions[MIHON_ID] = nil
	if not ok then
		error(err, 0)
	end
end

-- 見本の記録を、今の番が数の欄の段（Kazu）になるまで進める（先の将を倒す）
local function kazuNoBan(): Dankai.State
	local state = Dankai.new(MIHON_ID) :: Dankai.State
	Dankai.susumu(state, false)
	Dankai.okiru(state, "KariKohaku")
	expect(Dankai.susumu(state, false).sunda).toEqual({ "Mae" })
	return state
end

-- 並び list から、id を除いた並び（順はそのまま）
local function nozoku(list: { string }, nozokuList: { string }): { string }
	local result = {}
	for _, id in list do
		if not table.find(nozokuList, id) then
			table.insert(result, id)
		end
	end
	return result
end

test(
	"数の欄のある制圧の段（3 拠点のうち 2 つ）は、0・1 個では済まず、どの 2 つをどの順で落としても 2 個目で済む（#246）",
	function()
		teigiDe(kazuMihon(2), function()
			-- 0 個: 済まない。3 つとも対象で、あと 2 つ
			local zero = kazuNoBan()
			expect(Dankai.susumu(zero, false).sunda).toEqual({})
			expect(Dankai.nokoriOf(zero)).toEqual(KAZU_KYOTEN)
			expect(Dankai.taishoListOf(zero)).toEqual(KAZU_KYOTEN)
			expect(Dankai.seiatsuAtoOf(zero)).toBe(2)
			for _, saki in KAZU_KYOTEN do
				for _, ato in nozoku(KAZU_KYOTEN, { saki }) do
					local state = kazuNoBan()
					-- 1 個: 済まない。残りの 2 つが対象（どちらを落としてもよい）で、残りを示し直す。あと 1 つ
					local hajimete = Dankai.seiatsu(state, saki)
					expect(hajimete).toBe(true)
					expect(Dankai.shimeshiNaosuOf(state, saki, hajimete)).toBe(true)
					expect(Dankai.susumu(state, false).sunda).toEqual({})
					expect(Dankai.nokoriOf(state)).toEqual(nozoku(KAZU_KYOTEN, { saki }))
					expect(Dankai.taishoListOf(state)).toEqual(nozoku(KAZU_KYOTEN, { saki }))
					expect(Dankai.seiatsuAtoOf(state)).toBe(1)
					-- 2 個: 済む。段が進む前でも、落とさなかった 1 つは対象に残らず、示し直さない（次の段の指示が 1 回出るだけ）
					local futatsume = Dankai.seiatsu(state, ato)
					expect(Dankai.shimeshiNaosuOf(state, ato, futatsume)).toBe(false)
					expect(Dankai.nokoriOf(state)).toEqual({})
					expect(Dankai.taishoListOf(state)).toEqual({})
					expect(Dankai.seiatsuAtoOf(state)).toBe(0)
					local kekka = Dankai.susumu(state, false)
					expect(kekka.sunda).toEqual({ "Kazu" })
					expect((kekka.tsugi :: Dankai.Dan).id).toBe("Ato")
					expect(Dankai.taishoListOf(state)).toEqual({ "DasshutsuChi" })
					expect(Dankai.seiatsuAtoOf(state)).toBe(nil)
					-- 段が済んだ後に 3 個目を落としても、何も起きない（示し直さず、段も戻らない）
					local nokotta = nozoku(KAZU_KYOTEN, { saki, ato })[1]
					expect(Dankai.shimeshiNaosuOf(state, nokotta, Dankai.seiatsu(state, nokotta))).toBe(false)
					expect(Dankai.susumu(state, false).sunda).toEqual({})
					expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Ato")
				end
			end
			-- 段の拠点でない砦は数えない
			local hoka = kazuNoBan()
			Dankai.seiatsu(hoka, "Toride9")
			expect(Dankai.shimeshiNaosuOf(hoka, "Toride1", Dankai.seiatsu(hoka, "Toride1"))).toBe(false)
			expect(Dankai.susumu(hoka, false).sunda).toEqual({})
			expect(Dankai.seiatsuAtoOf(hoka)).toBe(1)
		end)
	end
)

test(
	"数の欄のある制圧の段は、1 度でも落とした拠点を数える。取り返された拠点を落とし直しても 2 個に数えず、取り返されても数は減らない（全部の段と同じ決まり。#246）",
	function()
		teigiDe(kazuMihon(2), function()
			-- 九の砦を落とす → 取り返される（記録は消さない。Dankai に取り返しの知らせは無い）→ 落とし直す: 1 個のまま
			local state = kazuNoBan()
			expect(Dankai.seiatsu(state, "Toride9")).toBe(true)
			local mata = Dankai.seiatsu(state, "Toride9")
			expect(mata).toBe(false)
			expect(Dankai.shimeshiNaosuOf(state, "Toride9", mata)).toBe(false)
			expect(Dankai.susumu(state, false).sunda).toEqual({})
			expect(Dankai.seiatsuAtoOf(state)).toBe(1)
			expect(Dankai.nokoriOf(state)).toEqual({ "Toride10", "Toride11" })
			-- 九の砦を取り返されたままでも、別の 1 つを落とせば 2 個で済む（取り返されても済んだまま）
			Dankai.seiatsu(state, "Toride11")
			expect(Dankai.susumu(state, false).sunda).toEqual({ "Kazu" })
		end)
	end
)

test(
	"数の欄のある制圧の段は、番の前に落とした拠点も数える（2 つ落としていれば番が来た時にすぐ済み、1 つなら残りの 2 つが対象。3 つでも同じ。#246）",
	function()
		teigiDe(kazuMihon(2), function()
			for kosu = 1, 3 do
				local state = Dankai.new(MIHON_ID) :: Dankai.State
				Dankai.susumu(state, false)
				for i = 1, kosu do
					-- 番の前は示し直さない
					local hajimete = Dankai.seiatsu(state, KAZU_KYOTEN[i])
					expect(Dankai.shimeshiNaosuOf(state, KAZU_KYOTEN[i], hajimete)).toBe(false)
				end
				expect(Dankai.susumu(state, false).sunda).toEqual({})
				expect(Dankai.seiatsuAtoOf(state)).toBe(nil)
				Dankai.okiru(state, "KariKohaku")
				local kekka = Dankai.susumu(state, false)
				if kosu == 1 then
					expect(kekka.sunda).toEqual({ "Mae" })
					expect((kekka.tsugi :: Dankai.Dan).id).toBe("Kazu")
					expect(Dankai.taishoListOf(state)).toEqual({ "Toride10", "Toride11" })
					expect(Dankai.seiatsuAtoOf(state)).toBe(1)
				else
					expect(kekka.sunda).toEqual({ "Mae", "Kazu" })
					expect((kekka.tsugi :: Dankai.Dan).id).toBe("Ato")
					expect(Dankai.taishoListOf(state)).toEqual({ "DasshutsuChi" })
				end
			end
		end)
	end
)

test(
	"数の欄を省いた制圧の段は今までどおり全部で、拠点の数と同じ数を書いた時と同じ結果になる。1 を書けば 1 個目で済む（#246）",
	function()
		expect(Dankai.seiatsuKazuOf(kazuMihon(nil).dan[2].joken)).toBe(3)
		expect(Dankai.seiatsuKazuOf(kazuMihon(3).dan[2].joken)).toBe(3)
		expect(Dankai.seiatsuKazuOf(kazuMihon(2).dan[2].joken)).toBe(2)
		expect(Dankai.seiatsuKazuOf(kazuMihon(1).dan[2].joken)).toBe(1)
		-- 表の誤り（Dankai.check が弾く値）は、全部として扱う（段が勝手に済まない）
		for _, ayamari in { 0, -1, 1.5, 4 } do
			expect(Dankai.seiatsuKazuOf(kazuMihon(ayamari).dan[2].joken)).toBe(3)
		end
		for _, kazu in { false :: any, 3 } do
			teigiDe(kazuMihon(if kazu then kazu else nil), function()
				local state = kazuNoBan()
				expect(Dankai.seiatsuAtoOf(state)).toBe(3)
				local ichi = Dankai.seiatsu(state, "Toride10")
				expect(Dankai.shimeshiNaosuOf(state, "Toride10", ichi)).toBe(true)
				expect(Dankai.susumu(state, false).sunda).toEqual({})
				local ni = Dankai.seiatsu(state, "Toride9")
				expect(Dankai.shimeshiNaosuOf(state, "Toride9", ni)).toBe(true)
				expect(Dankai.susumu(state, false).sunda).toEqual({})
				expect(Dankai.nokoriOf(state)).toEqual({ "Toride11" })
				expect(Dankai.seiatsuAtoOf(state)).toBe(1)
				local san = Dankai.seiatsu(state, "Toride11")
				expect(Dankai.shimeshiNaosuOf(state, "Toride11", san)).toBe(false)
				expect(Dankai.susumu(state, false).sunda).toEqual({ "Kazu" })
			end)
		end
		teigiDe(kazuMihon(1), function()
			for _, id in KAZU_KYOTEN do
				local state = kazuNoBan()
				expect(Dankai.nokoriOf(state)).toEqual(KAZU_KYOTEN)
				local hajimete = Dankai.seiatsu(state, id)
				expect(Dankai.shimeshiNaosuOf(state, id, hajimete)).toBe(false)
				expect(Dankai.nokoriOf(state)).toEqual({})
				expect(Dankai.susumu(state, false).sunda).toEqual({ "Kazu" })
			end
		end)
		-- 今の表: 数の欄は伊賀3 の二の丸の段だけ。伊賀2 の制圧の段は省いたまま（全部）
		local aru = {}
		for stageId, teigi in Dankai.definitions do
			for _, dan in teigi.dan do
				if dan.joken.kazu ~= nil then
					table.insert(aru, `{stageId}:{dan.id}:{dan.joken.kazu}/{#(dan.joken.kyotenList :: { string })}`)
				end
			end
		end
		expect(aru).toEqual({ "Iga3:Ninomaru:2/3" })
	end
)

test(
	"表の検査は、制圧の数が拠点の数より多い・1 より小さい・整数でない段と、制圧でない条件に数の欄を書いた段を見つける（#246）",
	function()
		local function kensa(teigi: Dankai.Teigi): { string }
			local function kari<T>(fn: (stageId: string) -> T): (stageId: string) -> T
				return function(stageId)
					return fn(if stageId == MIHON_ID then "Iga2Shin" else stageId)
				end
			end
			local problems: { string } = {}
			teigiDe(teigi, function()
				problems = Dankai.check(
					kari(joninOf),
					kari(kyotenOf),
					function()
						return true
					end,
					Shohai.isVictory,
					kari(monOf),
					kari(machiOf),
					function(id)
						return Characters.get(id) ~= nil
					end
				)
			end)
			return problems
		end
		local function bun(kazu: number): string
			return `{MIHON_ID} の段 Kazu の制圧の数 {kazu} は、1 以上で拠点の数 3 以下の整数でない`
		end
		for _, kazu in { 4, 5, 0, -1, 1.5, 2.5 } do
			expect(table.find(kensa(kazuMihon(kazu)), bun(kazu)) ~= nil).toBe(true)
		end
		for _, kazu in { 1, 2, 3 } do
			expect(table.find(kensa(kazuMihon(kazu)), bun(kazu))).toBe(nil)
		end
		-- 省いた段は、数の誤りを 1 つも出さない
		for _, problem in kensa(kazuMihon(nil)) do
			expect(string.find(problem, "制圧の数", 1, true)).toBe(nil)
			expect(string.find(problem, "数の欄", 1, true)).toBe(nil)
		end
		-- 制圧でない条件（将の撃破）に数の欄を書いた段
		local hoka = kazuMihon(2)
		hoka.dan[1].joken.kazu = 1
		expect(table.find(kensa(hoka), `{MIHON_ID} の段 Mae の数の欄は、制圧の条件にだけ書く`) ~= nil).toBe(
			true
		)
	end
)

test(
	"攻城兵器の段（HeikiZenin。#244）は、挙げた兵器が全部働いたら済む。将の撃破や拠点の制圧では済まず、順は問わない",
	function()
		local teigi: Dankai.Teigi = {
			dan = {
				{
					id = "Kojo",
					mokuhyo = "DankaiMihonShurai",
					joken = { shurui = "HeikiZenin", heikiList = { "Tosekiki", "Shosha" } },
				},
				{
					id = "Ato",
					mokuhyo = "DankaiMihonKyushutsu",
					joken = { shurui = "JoninGekiha", jonin = "KariSakuya" },
				},
			},
			shori = "Dasshutsu",
		}
		teigiDe(teigi, function()
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			expect(state.heiki).toEqual({})
			expect(Dankai.susumu(state, true).sunda).toEqual({})
			expect(Dankai.nokoriOf(state)).toEqual({ "Tosekiki", "Shosha" })
			Dankai.okiru(state, "KariSakuya")
			Dankai.seiatsu(state, "Toride4")
			expect(Dankai.susumu(state, true).sunda).toEqual({})
			Dankai.hataraita(state, "Shosha")
			expect(Dankai.susumu(state, false).sunda).toEqual({})
			expect(Dankai.nokoriOf(state)).toEqual({ "Tosekiki" })
			-- 同じ兵器が 2 度働いても数は増えない
			Dankai.hataraita(state, "Shosha")
			expect(Dankai.susumu(state, false).sunda).toEqual({})
			Dankai.hataraita(state, "Tosekiki")
			-- 続く段（番の前に倒した将）もそのまま済む
			expect(Dankai.susumu(state, false).sunda).toEqual({ "Kojo", "Ato" })
			expect(Dankai.nokoriOf(state)).toEqual({})
			expect(Dankai.taishoListOf(state)).toEqual({})
		end)
		-- 窓口で飛ばす（tobasu）と、働いた記録を書かずに 1 つ進む
		teigiDe(teigi, function()
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			expect(Dankai.tobasu(state).sunda).toEqual({ "Kojo" })
			expect(state.heiki).toEqual({})
		end)
	end
)

test(
	"表の検査は、攻城兵器の段の、兵器の表に無い兵器・出る段の違う兵器・空の並び・2 つある兵器と、ほかの条件に書いた兵器の欄を見つける（#244）",
	function()
		local function kensa(stageId: string, teigi: Dankai.Teigi): { string }
			local function kari<T>(fn: (stageId: string) -> T): (stageId: string) -> T
				return function(id)
					return fn(if id == stageId then "Iga2Shin" else id)
				end
			end
			local problems: { string } = {}
			local moto = Dankai.definitions[stageId]
			Dankai.definitions[stageId] = teigi
			local ok, err = pcall(function()
				problems = Dankai.check(
					kari(joninOf),
					kari(kyotenOf),
					function()
						return true
					end,
					Shohai.isVictory,
					kari(monOf),
					kari(machiOf),
					function(id)
						return Characters.get(id) ~= nil
					end
				)
			end)
			Dankai.definitions[stageId] = moto
			if not ok then
				error(err, 0)
			end
			return problems
		end
		local function mihon(heikiList: { string }?, shurui: any): Dankai.Teigi
			return {
				dan = {
					{
						id = "Heiki",
						mokuhyo = "DankaiMihonShurai",
						joken = { shurui = shurui, heikiList = heikiList, jonin = "KariSakuya" },
					},
				},
				shori = "Dasshutsu",
			}
		end
		-- 兵器の表の無いステージ ID では、どの兵器も表に無い
		expect(
			table.find(
				kensa(MIHON_ID, mihon({ "Shosha" }, "HeikiZenin")),
				`{MIHON_ID} の段 Heiki の兵器 Shosha が兵器の表に無い`
			) ~= nil
		).toBe(true)
		expect(
			table.find(kensa(MIHON_ID, mihon({}, "HeikiZenin")), `{MIHON_ID} の段 Heiki の兵器が無い`) ~= nil
		).toBe(true)
		expect(
			table.find(kensa(MIHON_ID, mihon(nil, "HeikiZenin")), `{MIHON_ID} の段 Heiki の兵器が無い`) ~= nil
		).toBe(true)
		expect(
			table.find(
				kensa(MIHON_ID, mihon({ "Shosha" }, "JoninGekiha")),
				`{MIHON_ID} の段 Heiki の兵器の欄は、攻城兵器の条件にだけ書く`
			) ~= nil
		).toBe(true)
		-- 伊賀3 の表の兵器でも、出る段（Kojo）と違う段に書けば誤り。同じ兵器を 2 つ書いても誤り
		local chigau = kensa("Iga3", mihon({ "Shosha", "Shosha" }, "HeikiZenin"))
		expect(Dankai.get("Iga3") ~= nil and #(Dankai.get("Iga3") :: Dankai.Teigi).dan == 7).toBe(true)
		expect(
			table.find(chigau, "Iga3 の段 Heiki の兵器 Shosha の出る段 Kojo が、この段でない") ~= nil
		).toBe(true)
		expect(table.find(chigau, "Iga3 の段 Heiki の兵器 Shosha が2つある") ~= nil).toBe(true)
	end
)

test(
	"前の出会いの撃破では、後の出会いの段は済まない（同じ人物でも ID が別）",
	function()
		local state = shin()
		for _, id in { "KariSakuya", "KariKohaku" } do
			Dankai.okiru(state, id)
		end
		Dankai.seiatsu(state, "Toride4")
		expect(Dankai.susumu(state, false).sunda).toEqual({ "Shurai", "Yonban" })
		-- 五の砦に入るまで、岩爺の撃破の段は番が来ない
		expect(Dankai.susumu(state, true).sunda).toEqual({ "Goban" })
		for _, id in { "KariGanzi", "KariGoei1", "KariGoei2" } do
			Dankai.okiru(state, id)
		end
		expect(Dankai.susumu(state, false).sunda).toEqual({ "GobanGekiha" })
		-- 七の砦へ入っても、前の出会いの 3 人の撃破では済まない
		expect(Dankai.susumu(state, true).sunda).toEqual({ "Nanaban" })
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		expect(Dankai.nokoriOf(state)).toEqual({ "KariGanziAto", "KariSakuyaAto", "KariKohakuAto" })
		for _, id in { "KariGanziAto", "KariSakuyaAto", "KariKohakuAto" } do
			Dankai.okiru(state, id)
		end
		expect(Dankai.susumu(state, false).sunda).toEqual({ "NanabanGekiha" })
		-- 九の砦と十の砦を落として救出の段を済ませる（同じ評価では、十一の砦への到達を使わない）
		Dankai.seiatsu(state, "Toride9")
		Dankai.seiatsu(state, "Toride10")
		expect(Dankai.susumu(state, true).sunda).toEqual({ "Kyushutsu" })
		-- 十一の砦へ入っても、前の出会いの岩爺の撃破では済まない。罠の 3 人を全員倒して済む（#202）
		expect(Dankai.susumu(state, true).sunda).toEqual({ "Wana" })
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		Dankai.okiru(state, "KariGanziGen2")
		expect(Dankai.susumu(state, false).sunda).toEqual({})
		Dankai.okiru(state, "KariGanziGen1")
		Dankai.okiru(state, "KariGanziGen3")
		expect(Dankai.susumu(state, false).sunda).toEqual({ "WanaGekiha" })
		-- 脱出は、最後の段の番の間に着いたときだけ
		local kekka = Dankai.susumu(state, true)
		expect(kekka.sunda).toEqual({ "Dasshutsu" })
		expect(kekka.owari).toBe(true)
	end
)

test(
	"到達の段は、続けて番が来ても同じ位置では済まない（五の砦に入った位置で撃破の段を飛ばさない）",
	function()
		local state = shin()
		for _, id in { "KariSakuya", "KariKohaku" } do
			Dankai.okiru(state, id)
		end
		Dankai.seiatsu(state, "Toride4")
		-- 2 段が続けて済み、到達の段の番が来た呼び出しでは、到達を使わない
		expect(Dankai.susumu(state, true).sunda).toEqual({ "Shurai", "Yonban" })
		expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Goban")
	end
)

test(
	"段の効果は、門の開け閉め・待つ部隊の出現・士気の上昇・兵站切断の弱体の免除で、門と部隊は配置にある",
	function()
		local teigi = Dankai.get("Iga2Shin") :: Dankai.Teigi
		local mon = monOf("Iga2Shin")
		local machi = machiOf("Iga2Shin")
		local akeru, shimeru, dasu = {}, {}, 0
		local shiki: { string } = {}
		local menjo: { string } = {}
		for _, dan in teigi.dan do
			for _, koka in dan.koka or {} do
				if koka.shurui == "MonAkeru" then
					table.insert(akeru, koka.mon :: string)
					expect(mon[koka.mon :: string]).toBe(true)
				elseif koka.shurui == "MonShimeru" then
					table.insert(shimeru, koka.mon :: string)
				elseif koka.shurui == "ShikiAgeru" then
					table.insert(shiki, `{dan.id}:{koka.gun :: string}`)
				elseif koka.shurui == "SetsudanMenjo" then
					table.insert(menjo, `{dan.id}:{koka.gun :: string}:{tostring(koka.on)}`)
				else
					-- 幻として消す効果と、段の終わりの撃破の知らせは、今の表では使わない（#202。3 人とも倒す）
					expect(koka.shurui).toBe("Shutsugen")
					for _, id in koka.butai :: { string } do
						expect(machi[id] ~= nil).toBe(true)
						dasu += 1
					end
				end
			end
		end
		-- 六の門は、岩爺 3 人が出た時（罠の段が済んだ時）に外のアトザが開ける。五の門は開けたら閉じない（#202）
		-- 抜け道の門（#334）は、三の門と同じ段の効果で一緒に開く
		expect(akeru).toEqual({ "Mon2", "Mon3", "NukeMon", "Mon4", "Mon5", "Mon6" })
		expect(shimeru).toEqual({ "Mon1" })
		expect(dasu).toBe(12)
		-- 敵軍の士気を上げるのは岩爺 3 人が出た時だけ。敵軍の弱体の免除は、3 人が出た時から 3 人を倒すまで
		expect(shiki).toEqual({ "Wana:Tekigun" })
		expect(menjo).toEqual({ "Wana:Tekigun:true", "WanaGekiha:Tekigun:false" })
		-- 開始時に開いているのは一の門だけ（五の門も閉じている。#199）
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		for _, item in (haichi.shikenMejirushi :: Haichi.ShikenMejirushi).mon :: { Haichi.MonIchi } do
			expect(item.aki).toBe(item.id == "Mon1")
		end
	end
)

test(
	"五の門は開始時は閉じていて、救出の段が済むと開き、その後は閉じない（#199。罠で閉じるのは #202 でやめた）",
	function()
		local teigi = Dankai.get("Iga2Shin") :: Dankai.Teigi
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		for _, item in (haichi.shikenMejirushi :: Haichi.ShikenMejirushi).mon :: { Haichi.MonIchi } do
			if item.id == "Mon5" then
				expect(item.aki).toBe(false)
			end
		end
		-- 五の門の開け閉めを、段の順に並べる
		local narabi = {}
		for _, dan in teigi.dan do
			for _, koka in dan.koka or {} do
				if koka.mon == "Mon5" then
					table.insert(narabi, { dan = dan.id, shurui = koka.shurui })
				end
			end
		end
		expect(narabi).toEqual({
			{ dan = "Kyushutsu", shurui = "MonAkeru" },
		})
		-- 救出の段の効果は五の門を開けるだけ
		expect((Dankai.danOf("Iga2Shin", "Kyushutsu") :: Dankai.Dan).koka).toEqual({
			{ shurui = "MonAkeru", mon = "Mon5" },
		})
		-- 四の砦の段は二の門を開ける
		expect((Dankai.danOf("Iga2Shin", "Yonban") :: Dankai.Dan).koka).toEqual({
			{ shurui = "MonAkeru", mon = "Mon2" },
		})
	end
)

test(
	"付いてくる 4 人は別々の拠点で囲まれていて、令は襲来の段、結は五の砦の 3 人を倒した段、紫苑と餡音はそれぞれの砦の制圧で付く。アトザは囲まれず、罠の将を 1 人倒した段で付く（#199）",
	function()
		local teigi = Dankai.get("Iga2Shin") :: Dankai.Teigi
		expect(teigi.tsuiju).toEqual({
			{ id = "KariRei", kyoten = "MikataKyoten", dan = "Shurai", kakomare = true },
			{ id = "KariYui", kyoten = "Toride5", dan = "GobanGekiha", kakomare = true },
			{ id = "KariAnne", kyoten = "Toride10", seiatsu = "Toride10", kakomare = true },
			{ id = "KariShion", kyoten = "Toride9", seiatsu = "Toride9", kakomare = true },
			-- アトザは、岩爺 3 人が出た時（罠の段が済んだ時）に付く（#202。前は罠の将を 1 人倒した段）
			{ id = "Atoza", kyoten = "DasshutsuChi", dan = "Wana" },
		})
		local kyoten = kyotenOf("Iga2Shin") :: { [string]: boolean }
		local kyushutsu = (Dankai.danOf("Iga2Shin", "Kyushutsu") :: Dankai.Dan).joken.kyotenList :: { string }
		local basho: { [string]: string } = {}
		local kakomare = 0
		for _, item in teigi.tsuiju :: { Dankai.Tsuiju } do
			-- 立つ拠点は配置にあり、人物ごとに別
			expect(kyoten[item.kyoten]).toBe(true)
			expect(basho[item.kyoten]).toBe(nil)
			basho[item.kyoten] = item.id
			-- きっかけは、段か制圧のどちらか 1 つ
			expect((item.dan ~= nil) ~= (item.seiatsu ~= nil)).toBe(true)
			if item.dan then
				expect(Dankai.danOf("Iga2Shin", item.dan) ~= nil).toBe(true)
			end
			-- 制圧で付く人物は、自分の立つ砦が落ちたときに付き、その砦は救出の段の拠点
			if item.seiatsu then
				expect(item.seiatsu).toBe(item.kyoten)
				expect(table.find(kyushutsu, item.seiatsu) ~= nil).toBe(true)
			end
			-- 囲まれているのは助ける 4 人だけ。アトザには kakomare を書かない
			if item.id == "Atoza" then
				expect(item.kakomare).toBe(nil)
			else
				expect(item.kakomare).toBe(true)
				kakomare += 1
			end
		end
		expect(kakomare).toBe(4)
	end
)

test(
	"目標の指示で示す対象は、今の段のまだ済んでいない全部（将は倒していない全員、制圧は落としていない拠点、到達はその拠点。本人の依頼 2026-11-23）",
	function()
		-- 開始: 味方拠点の咲耶と狐白の 2 人。片方を倒すと残る 1 人
		local state = shinMade("Shurai")
		expect(Dankai.taishoListOf(state)).toEqual({ "KariSakuya", "KariKohaku" })
		Dankai.okiru(state, "KariSakuya")
		expect(Dankai.taishoListOf(state)).toEqual({ "KariKohaku" })
		-- 四の砦: 四の砦だけ（三の砦は示さない）
		Dankai.okiru(state, "KariKohaku")
		expect(Dankai.susumu(state, false).sunda).toEqual({ "Shurai" })
		expect(Dankai.taishoListOf(state)).toEqual({ "Toride4" })
		-- 五の砦へ・五の砦の 3 人・七の砦へ・七の砦の 3 人・救出（九の砦と十の砦の両方）・十一の砦へ・罠の 3 人・脱出地点
		expect(Dankai.taishoListOf(shinMade("Goban"))).toEqual({ "Toride5" })
		expect(Dankai.taishoListOf(shinMade("GobanGekiha"))).toEqual({ "KariGanzi", "KariGoei1", "KariGoei2" })
		expect(Dankai.taishoListOf(shinMade("Nanaban"))).toEqual({ "Toride7" })
		expect(Dankai.taishoListOf(shinMade("NanabanGekiha"))).toEqual({
			"KariGanziAto",
			"KariSakuyaAto",
			"KariKohakuAto",
		})
		expect(Dankai.taishoListOf(shinMade("Kyushutsu"))).toEqual({ "Toride9", "Toride10" })
		expect(Dankai.taishoListOf(shinMade("Wana"))).toEqual({ "Toride11" })
		expect(Dankai.taishoListOf(shinMade("WanaGekiha"))).toEqual({
			"KariGanziGen1",
			"KariGanziGen2",
			"KariGanziGen3",
		})
		local dasshutsu = shinMade("Dasshutsu")
		expect(Dankai.taishoListOf(dasshutsu)).toEqual({ "DasshutsuChi" })
		-- 全部済んだ後は無い
		Dankai.tobasu(dasshutsu)
		expect(Dankai.owatta(dasshutsu)).toBe(true)
		expect(Dankai.taishoListOf(dasshutsu)).toEqual({})
		-- 上忍 1 人の段（見本の表）も同じ決まり
		mihonDe(function(mihon)
			expect(Dankai.taishoListOf(mihon)).toEqual({ "KariKohaku" })
		end)
		-- 対象は、どれも配置の上忍か拠点
		local jonin = joninOf("Iga2Shin") :: { [string]: boolean }
		local kyoten = kyotenOf("Iga2Shin") :: { [string]: boolean }
		for _, dan in (Dankai.get("Iga2Shin") :: Dankai.Teigi).dan do
			for _, id in Dankai.taishoListOf(shinMade(dan.id)) do
				expect(jonin[id] == true or kyoten[id] == true).toBe(true)
			end
		end
	end
)

test(
	"救出の段は、先に落としていた砦を対象から外し、番の間に 1 つ落としたら残る片方を示し直す（どちらの順でも。段が済むとき・落とし直し・番の前は示し直さない）",
	function()
		for _, jun in { { "Toride9", "Toride10" }, { "Toride10", "Toride9" } } do
			local saki, ato = jun[1], jun[2]
			-- 番の間に 1 つ目を落とす: 残る片方を示し直す
			local state = shinMade("Kyushutsu")
			local hajimete = Dankai.seiatsu(state, saki)
			expect(hajimete).toBe(true)
			expect(Dankai.shimeshiNaosuOf(state, saki, hajimete)).toBe(true)
			expect(Dankai.taishoListOf(state)).toEqual({ ato })
			expect(Dankai.susumu(state, false).sunda).toEqual({})
			-- 取り返された砦を落とし直しても、もう示し直さない（対象も変わらない）
			local mata = Dankai.seiatsu(state, saki)
			expect(mata).toBe(false)
			expect(Dankai.shimeshiNaosuOf(state, saki, mata)).toBe(false)
			expect(Dankai.taishoListOf(state)).toEqual({ ato })
			-- 2 つ目で段が済む: 示し直さない（次の段の指示が 1 回出るだけ）
			local saigo = Dankai.seiatsu(state, ato)
			expect(Dankai.shimeshiNaosuOf(state, ato, saigo)).toBe(false)
			local kekka = Dankai.susumu(state, false)
			expect(kekka.sunda).toEqual({ "Kyushutsu" })
			expect((kekka.tsugi :: Dankai.Dan).id).toBe("Wana")
			expect(Dankai.taishoListOf(state)).toEqual({ "Toride11" })
			-- 七の砦の 3 人を倒す段の番の間（救出の段の番の前）に落とした: 示し直さず、番が来たときの対象は残る片方だけ
			local mae = shinMade("NanabanGekiha")
			local maeHajimete = Dankai.seiatsu(mae, saki)
			expect(Dankai.shimeshiNaosuOf(mae, saki, maeHajimete)).toBe(false)
			expect(Dankai.taishoListOf(mae)).toEqual({ "KariGanziAto", "KariSakuyaAto", "KariKohakuAto" })
			for _, id in { "KariGanziAto", "KariSakuyaAto", "KariKohakuAto" } do
				Dankai.okiru(mae, id)
			end
			expect((Dankai.susumu(mae, false).tsugi :: Dankai.Dan).id).toBe("Kyushutsu")
			expect(Dankai.taishoListOf(mae)).toEqual({ ato })
		end
		-- 段の拠点でない砦（一の砦）と、制圧の段でない番では示し直さない
		local state = shinMade("Kyushutsu")
		expect(Dankai.shimeshiNaosuOf(state, "Toride1", Dankai.seiatsu(state, "Toride1"))).toBe(false)
		local goban = shinMade("Goban")
		expect(Dankai.shimeshiNaosuOf(goban, "Toride9", Dankai.seiatsu(goban, "Toride9"))).toBe(false)
		-- 両方とも先に落としていれば、七の砦の 3 人を倒す段が済むとすぐ救出の段も済む（指示は十一の砦へ）
		local ryoho = shinMade("NanabanGekiha")
		Dankai.seiatsu(ryoho, "Toride9")
		Dankai.seiatsu(ryoho, "Toride10")
		for _, id in { "KariGanziAto", "KariSakuyaAto", "KariKohakuAto" } do
			Dankai.okiru(ryoho, id)
		end
		local kekka = Dankai.susumu(ryoho, false)
		expect(kekka.sunda).toEqual({ "NanabanGekiha", "Kyushutsu" })
		expect((kekka.tsugi :: Dankai.Dan).id).toBe("Wana")
	end
)

test("対象の並びは Attribute の文字列で行き来し、将と拠点の ID は重ならない", function()
	expect(Dankai.TAISHO_ATTRIBUTE).toBe("DankaiTaisho")
	expect(Dankai.taishoText({ "KariSakuya", "KariKohaku" })).toBe("KariSakuya,KariKohaku")
	expect(Dankai.taishoText({})).toBe("")
	expect(Dankai.taishoOfText("KariSakuya,KariKohaku")).toEqual({ KariSakuya = true, KariKohaku = true })
	expect(Dankai.taishoOfText("Toride5")).toEqual({ Toride5 = true })
	expect(Dankai.taishoOfText("")).toEqual({})
	expect(Dankai.taishoOfText(nil)).toEqual({})
	expect(Dankai.taishoOfText(3)).toEqual({})
	-- 対象の ID は、将と拠点で重ならない（1 つの集合で引ける）
	local jonin = joninOf("Iga2Shin") :: { [string]: boolean }
	for id in kyotenOf("Iga2Shin") :: { [string]: boolean } do
		expect(jonin[id]).toBe(nil)
	end
end)

test(
	"独立した軍団の段ごとの目標（gunMokuhyo）は伊賀2 の新しい配置だけにあり、全部の段を覆い、拠点と人物が表にある（#197 の本人の依頼 2026-11-24）",
	function()
		local aru = {}
		for stageId, teigi in Dankai.definitions do
			if teigi.gunMokuhyo then
				table.insert(aru, stageId)
			end
		end
		expect(aru).toEqual({ "Iga2Shin" })
		local teigi = Dankai.get("Iga2Shin") :: Dankai.Teigi
		local hyo = teigi.gunMokuhyo :: { [string]: Dankai.GunMokuhyo }
		local haichi = Haichi.get("Iga2Shin") :: Haichi.Haichi
		local kyoten: { [string]: boolean } = {}
		for _, item in haichi.kyoten do
			kyoten[item.id] = true
		end
		local hito: { [string]: boolean } = {}
		for _, item in teigi.tsuiju :: { Dankai.Tsuiju } do
			hito[item.id] = true
		end
		local danKazu, hyoKazu = 0, 0
		for _, dan in teigi.dan do
			danKazu += 1
			local mokuhyo = hyo[dan.id]
			expect(mokuhyo ~= nil).toBe(true)
			expect(#mokuhyo.kyoten >= 1).toBe(true)
			for _, kyotenId in mokuhyo.kyoten do
				expect(kyoten[kyotenId]).toBe(true)
			end
			for hitoId, narabi in mokuhyo.hito or {} do
				expect(hito[hitoId]).toBe(true)
				expect(#narabi >= 1).toBe(true)
				for _, kyotenId in narabi do
					expect(kyoten[kyotenId]).toBe(true)
				end
			end
			for _, kyotenId in mokuhyo.shuryo or {} do
				expect(kyoten[kyotenId]).toBe(true)
			end
			-- 制圧の段の並びは、その段で落とす拠点を、段の条件と同じ順で先頭に置く（先に落ちた砦は飛ばして、残った砦へ）
			if dan.joken.shurui == "Seiatsu" then
				for i, kyotenId in dan.joken.kyotenList :: { string } do
					expect(mokuhyo.kyoten[i]).toBe(kyotenId)
				end
			end
			-- 到達の段の並びは、その段で到達する拠点を含み、脱出地点で終わる（本人の依頼 2026-11-24「脱出につながる敵拠点を
			-- 順に狙う」。先の拠点まで並べて、閉じた門の手前で待てるようにする）
			if dan.joken.shurui == "Totatsu" then
				expect(table.find(mokuhyo.kyoten, dan.joken.kyoten :: string) ~= nil).toBe(true)
				expect(mokuhyo.kyoten[#mokuhyo.kyoten]).toBe("DasshutsuChi")
			end
		end
		for _ in hyo do
			hyoKazu += 1
		end
		expect(hyoKazu).toBe(danKazu)
		-- 五の砦から先は、五の砦・六の砦・七の砦・九の砦・十の砦・十一の砦・脱出地点の順。到達の段が済むたびに、手前の
		-- 拠点を並びから外す（落とさずに先へ進んだプレイヤーに置いていかれない）
		expect(hyo.Goban.kyoten).toEqual({
			"Toride5",
			"Toride6",
			"Toride7",
			"Toride9",
			"Toride10",
			"Toride11",
			"DasshutsuChi",
		})
		expect(hyo.GobanGekiha.kyoten).toEqual(hyo.Goban.kyoten)
		expect(hyo.Nanaban.kyoten).toEqual({ "Toride6", "Toride7", "Toride9", "Toride10", "Toride11", "DasshutsuChi" })
		expect(hyo.NanabanGekiha.kyoten).toEqual({ "Toride7", "Toride9", "Toride10", "Toride11", "DasshutsuChi" })
		expect(hyo.Kyushutsu.kyoten).toEqual({ "Toride9", "Toride10", "Toride11", "DasshutsuChi" })
		expect(hyo.Wana.kyoten).toEqual(hyo.Kyushutsu.kyoten)
		expect(hyo.WanaGekiha.kyoten).toEqual({ "Toride11", "DasshutsuChi" })
		expect(hyo.Dasshutsu.kyoten).toEqual({ "DasshutsuChi" })
		-- 四の砦の段は、四の砦だけを目指す（三の砦は並べない。#199）
		expect(hyo.Yonban).toEqual({ kyoten = { "Toride4" } })
		-- アトザは、動き出した後の罠の将を倒す段と脱出の段で、脱出地点から十一の砦へ入って共闘する（#202。ほかの段には
		-- 人物ごとの並びを書かない。助けた 4 人は、どの段でも同じ並びを目指す。#199）
		expect(hyo.WanaGekiha.hito).toEqual({ Atoza = { "Toride11" } })
		expect(hyo.Dasshutsu.hito).toEqual({ Atoza = { "Toride11" } })
		for danId, mokuhyo in hyo do
			if danId ~= "Dasshutsu" and danId ~= "WanaGekiha" then
				expect(mokuhyo.hito).toBe(nil)
			end
		end
		-- ハヤテ（同行する首領）は、襲来の段だけ自分の並び（陣から一の砦・二の砦を順に攻めて味方拠点へ）。ほかの段は 4 人と同じ
		expect(hyo.Shurai.shuryo).toEqual({ "Toride1", "Toride2", "MikataKyoten" })
		for danId, mokuhyo in hyo do
			if danId ~= "Shurai" then
				expect(mokuhyo.shuryo).toBe(nil)
			end
		end
		-- 救出の段は、助ける 2 つの砦（段の条件の拠点）を九の砦・十の砦の順に目指し、紫苑と餡音のいる砦はどちらも並びにある
		local kyushutsu = Dankai.danOf("Iga2Shin", "Kyushutsu") :: Dankai.Dan
		expect({ hyo.Kyushutsu.kyoten[1], hyo.Kyushutsu.kyoten[2] }).toEqual(kyushutsu.joken.kyotenList)
		for _, item in teigi.tsuiju :: { Dankai.Tsuiju } do
			if item.seiatsu then
				expect(table.find(hyo.Kyushutsu.kyoten, item.seiatsu) ~= nil).toBe(true)
			end
		end
	end
)

test("撃破の段の残りの将だけを引く（制圧の段は空。#274）", function()
	local state = shin()
	Dankai.okiru(state, "KariKohaku")
	expect(Dankai.nokoriJoninOf(state)).toEqual({ "KariSakuya" })
	local yonban = shinMade("Yonban")
	expect(Dankai.nokoriOf(yonban)).toEqual({ "Toride4" })
	expect(Dankai.nokoriJoninOf(yonban)).toEqual({})
	-- 伊賀3 の 2 段（奇襲）は於兎と宇迦
	local iga3 = Dankai.new("Iga3") :: Dankai.State
	Dankai.seiatsu(iga3, "ZensenJin")
	Dankai.susumu(iga3, false)
	expect(Dankai.nokoriJoninOf(iga3)).toEqual({ "KariOto", "KariUka" })
	Dankai.okiru(iga3, "KariOto")
	expect(Dankai.nokoriJoninOf(iga3)).toEqual({ "KariUka" })
end)

-- 済む時に窮地を起こす段（段の欄 kyuchiOkosu。#343）

test(
	"済む時に窮地を起こす段（#343）: 欄を書いた段は、条件を満たした呼び出しで待たずに済み、起こす段として 1 度だけ返る。番の前に条件が済んでいた段も、番が来たのと同じ呼び出しで済んで返る。欄の無い段は返らない。窓口の tobasu は返さない",
	function()
		local saved = Dankai.definitions[MIHON_ID]
		local teigi = table.clone(MIHON)
		teigi.dan = table.clone(MIHON.dan)
		teigi.dan[2] = table.clone(MIHON.dan[2])
		teigi.dan[2].kyuchiOkosu = true
		Dankai.definitions[MIHON_ID] = teigi
		local ok, err = pcall(function()
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			-- 2 段の条件を、番の前に済ませておく（先に倒した）。1 段が済むまでは何も返らない
			Dankai.okiru(state, "KariSakuya")
			local kekka = Dankai.susumu(state, false)
			expect(kekka.sunda).toEqual({})
			expect(kekka.kyuchiOkosu).toEqual({})
			-- 1 段が済むと、2 段も同じ呼び出しで済む（待たない）。起こす段として返るのは、欄を書いた 2 段だけ
			Dankai.okiru(state, "KariKohaku")
			kekka = Dankai.susumu(state, false)
			expect(kekka.sunda).toEqual({ "Shurai", "Kyushutsu" })
			expect(kekka.kyuchiOkosu).toEqual({ "Kyushutsu" })
			expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Dasshutsu")
			-- 済んだ段は、もう 1 度は返らない
			kekka = Dankai.susumu(state, false)
			expect(kekka.sunda).toEqual({})
			expect(kekka.kyuchiOkosu).toEqual({})
			-- 番の間に条件を満たした時も、その呼び出しで済んで返る。条件が済んでいない間は返らない
			local mada = Dankai.new(MIHON_ID) :: Dankai.State
			Dankai.okiru(mada, "KariKohaku")
			kekka = Dankai.susumu(mada, false)
			expect(kekka.sunda).toEqual({ "Shurai" })
			expect(kekka.kyuchiOkosu).toEqual({})
			expect((Dankai.imaOf(mada) :: Dankai.Dan).id).toBe("Kyushutsu")
			Dankai.okiru(mada, "KariSakuya")
			kekka = Dankai.susumu(mada, false)
			expect(kekka.sunda).toEqual({ "Kyushutsu" })
			expect(kekka.kyuchiOkosu).toEqual({ "Kyushutsu" })
			-- 窓口の tobasu は、起こす段を飛ばしても窮地を起こさない
			local mado = Dankai.new(MIHON_ID) :: Dankai.State
			expect(Dankai.tobasu(mado).kyuchiOkosu).toEqual({})
			kekka = Dankai.tobasu(mado)
			expect(kekka.sunda).toEqual({ "Kyushutsu" })
			expect(kekka.kyuchiOkosu).toEqual({})
		end)
		Dankai.definitions[MIHON_ID] = saved
		assert(ok, err)
	end
)

test(
	"済む時に窮地を起こす段の欄と、罠の主の部隊の誤りを弾く（#343）。伊賀3 の罠の主（おえんの部隊）は、段の効果で出さない待つ部隊として通る",
	function()
		local saved = Dankai.definitions.Iga3
		local function kensa(kaeru: (teigi: Dankai.Teigi) -> ()): { string }
			local teigi = table.clone(saved)
			teigi.dan = table.clone(saved.dan)
			for index, dan in teigi.dan do
				teigi.dan[index] = table.clone(dan)
			end
			teigi.kyuchi = table.clone(saved.kyuchi :: { Dankai.Kyuchi })
			kaeru(teigi)
			Dankai.definitions.Iga3 = teigi
			local ok, kekka = pcall(function()
				return Dankai.check(
					joninOf,
					kyotenOf,
					function(id)
						return Serifu.textOf(id) ~= nil
					end,
					Shohai.isVictory,
					monOf,
					machiOf,
					function(id)
						return Characters.get(id) ~= nil
					end,
					shuryoOf,
					Haichi.mochikomiOf
				)
			end)
			Dankai.definitions.Iga3 = saved
			assert(ok, kekka)
			return kekka
		end
		local function danOf(teigi: Dankai.Teigi, id: string): Dankai.Dan
			for _, dan in teigi.dan do
				if dan.id == id then
					return dan
				end
			end
			error(`段 {id} が無い`)
		end
		expect(kensa(function() end)).toEqual({})
		-- 済む時に窮地を起こす欄は、窮地の行のある段（2 段にも 2 行ある）には書ける。外しても通る
		expect(kensa(function(teigi)
			danOf(teigi, "Kishu").kyuchiOkosu = true
		end)).toEqual({})
		expect(kensa(function(teigi)
			danOf(teigi, "Okukuruwa").kyuchiOkosu = nil
		end)).toEqual({})
		-- 窮地の行の無い段には書けない
		expect(kensa(function(teigi)
			danOf(teigi, "Sannomaru").kyuchiOkosu = true
		end)).toEqual({ "Iga3 の段 Sannomaru の kyuchiOkosu は、その段の窮地の行が 1 つ以上要る" })
		-- 罠の主の部隊を段の効果でも出すと弾く
		expect(kensa(function(teigi)
			local dan = danOf(teigi, "Sannomaru")
			dan.koka = { { shurui = "Shutsugen", butai = { "TekiOen" } } }
		end)).toEqual({ "Iga3 の窮地 OenNishi の罠の主 TekiOen を段 Sannomaru でも出す" })
		-- 罠の主を外すと、おえんの部隊を出す段が無くなる（待つ部隊は、どこかで必ず出す）
		expect(kensa(function(teigi)
			local rows = teigi.kyuchi :: { Dankai.Kyuchi }
			for index, row in rows do
				rows[index] = table.clone(row)
				rows[index].nushi = nil
			end
		end)).toEqual({ "Iga3 の待つ部隊 TekiOen を出す段が無い" })
	end
)

-- 差し替えた目標（#314）。兵器が手前の拠点を待つ間の文は Heiki.torikaeseTextOf と同じ形
local function kaeOf(shurui: Dankai.KaeShurui, bun: string, taisho: { string }): Dankai.Kae
	return { bun = bun, shurui = shurui, taisho = taisho }
end

test(
	"目標の音は「取り返せ！」へ替わった時だけ鳴らし、同じ文の見直し・名が減るだけ・「落とせ！」・「救え！」では鳴らさない（#314）",
	function()
		local ote = kaeOf("Torikaese", "大手曲輪を取り返せ！", { "OteKuruwa" })
		local futatsu = kaeOf("Torikaese", "西の竹林・東の沢を取り返せ！", { "NishiTake", "HigashiSawa" })
		local higashi = kaeOf("Torikaese", "東の沢を取り返せ！", { "HigashiSawa" })
		local otose = kaeOf("Otose", "西の竹林・東の沢を落とせ！", { "NishiTake", "HigashiSawa" })
		local otoseHigashi = kaeOf("Otose", "東の沢を落とせ！", { "HigashiSawa" })
		local kyuchi = kaeOf("Kyuchi", "令を救え！", { "FukuheiKashira" })
		-- 段の文から「取り返せ！」へ
		expect(Dankai.kaeOtoOf(nil, ote)).toBe(true)
		-- 同じ文のままの見直し（段を調べる間隔ごと）
		expect(Dankai.kaeOtoOf(ote, ote)).toBe(false)
		expect(Dankai.kaeOtoOf(ote, kaeOf("Torikaese", ote.bun, { "OteKuruwa" }))).toBe(false)
		-- 「取り返せ！」のまま、1 つ取り返して名が減るだけ
		expect(Dankai.kaeOtoOf(futatsu, higashi)).toBe(false)
		-- 「取り返せ！」のまま、もう 1 つ取られて名が増えた・別の拠点に替わった
		expect(Dankai.kaeOtoOf(higashi, futatsu)).toBe(true)
		expect(Dankai.kaeOtoOf(higashi, ote)).toBe(true)
		-- 3 つを超えて「拠点を取り返せ！」のまま増えても、文が同じなら鳴らさない
		local matome = "拠点を取り返せ！"
		expect(
			Dankai.kaeOtoOf(
				kaeOf("Torikaese", matome, { "A", "B", "C" }),
				kaeOf("Torikaese", matome, { "A", "B", "C", "D" })
			)
		).toBe(false)
		-- 「落とせ！」は、替わった時も、名が減るだけの時も鳴らさない
		expect(Dankai.kaeOtoOf(nil, otose)).toBe(false)
		expect(Dankai.kaeOtoOf(otose, otoseHigashi)).toBe(false)
		expect(Dankai.kaeOtoOf(ote, otose)).toBe(false)
		-- 「落とせ！」「救え！」から「取り返せ！」へ
		expect(Dankai.kaeOtoOf(otose, higashi)).toBe(true)
		expect(Dankai.kaeOtoOf(kyuchi, ote)).toBe(true)
		-- 窮地の「救え！」はこの合図で鳴らさない
		expect(Dankai.kaeOtoOf(nil, kyuchi)).toBe(false)
		expect(Dankai.kaeOtoOf(ote, kyuchi)).toBe(false)
	end
)

test(
	"合図は替わった時に 1 回だけ立ち、送るまで同じ文の見直しで消えず、元の目標へ戻ると消える（#314）",
	function()
		local ote = kaeOf("Torikaese", "大手曲輪を取り返せ！", { "OteKuruwa" })
		-- サーバーの見直しをまねる。mae は前の見直しで差し替えていた目標、machi は送るのを待っている合図の文
		local mae: Dankai.Kae? = nil
		local machi: string? = nil
		local okutta: { string } = {}
		local function minaosu(ima: Dankai.Kae?, okuru: boolean)
			machi = Dankai.kaeMachiOf(machi, mae, ima)
			mae = ima
			if okuru and machi then
				table.insert(okutta, machi)
				machi = nil
			end
		end
		-- 段の文のまま
		minaosu(nil, true)
		expect(#okutta).toBe(0)
		-- 段が進んだ時に替わった（Attribute を書くだけで、まだ送らない）。次の見直しで 1 回送る
		minaosu(ote, false)
		expect(machi).toBe(ote.bun)
		expect(#okutta).toBe(0)
		minaosu(ote, true)
		expect(okutta).toEqual({ ote.bun })
		-- 同じ文のままの見直しを続けても、もう送らない
		for _ = 1, 20 do
			minaosu(kaeOf("Torikaese", ote.bun, { "OteKuruwa" }), true)
		end
		expect(#okutta).toBe(1)
		-- 取り返して元の目標へ戻り、また取られたら、もう 1 回
		minaosu(nil, true)
		expect(#okutta).toBe(1)
		minaosu(ote, true)
		expect(#okutta).toBe(2)
		-- 送る前に元の目標へ戻ったら、送らない
		minaosu(nil, true)
		minaosu(ote, false)
		minaosu(nil, true)
		expect(machi).toBe(nil)
		expect(#okutta).toBe(2)
		-- 送る前に、鳴らさない文（名が減るだけ・「落とせ！」）へ替わったら、送らない
		local futatsu = kaeOf("Torikaese", "西の竹林・東の沢を取り返せ！", { "NishiTake", "HigashiSawa" })
		minaosu(futatsu, false)
		minaosu(kaeOf("Torikaese", "東の沢を取り返せ！", { "HigashiSawa" }), true)
		expect(#okutta).toBe(2)
		minaosu(nil, true)
		minaosu(futatsu, false)
		minaosu(
			kaeOf(
				"Otose",
				"西の竹林・東の沢・前線の陣を落とせ！",
				{ "NishiTake", "HigashiSawa", "ZensenJin" }
			),
			true
		)
		expect(#okutta).toBe(2)
		-- 3 段の流れ。「落とせ！」の名が減っていく間は 1 回も送らない
		minaosu(nil, true)
		minaosu(kaeOf("Otose", "西の竹林・東の沢を落とせ！", { "NishiTake", "HigashiSawa" }), true)
		minaosu(kaeOf("Otose", "東の沢を落とせ！", { "HigashiSawa" }), true)
		minaosu(nil, true)
		expect(#okutta).toBe(2)
	end
)

test(
	"戦闘のフェーズの外で差し替えを止めていた間は、戻った時に同じ文なら合図を立て直さない（#314）",
	function()
		local ote = kaeOf("Torikaese", "大手曲輪を取り返せ！", { "OteKuruwa" })
		local mae: Dankai.Kae? = nil
		local machi: string? = nil
		local kazu = 0
		local function minaosu(ima: Dankai.Kae?, sento: boolean)
			machi = Dankai.kaeMachiOf(machi, mae, ima)
			mae = Dankai.kaeMaeOf(mae, ima, sento)
			if sento and machi then
				kazu += 1
				machi = nil
			end
		end
		minaosu(ote, true)
		expect(kazu).toBe(1)
		-- 途中のイベントシーンの間は差し替えない（文は段の文へ戻る）。戻って同じ文なら、もう鳴らさない
		minaosu(nil, false)
		minaosu(nil, false)
		expect(mae).toBe(ote)
		minaosu(kaeOf("Torikaese", ote.bun, { "OteKuruwa" }), true)
		expect(kazu).toBe(1)
		-- イベントシーンの間に、別の拠点が取られていたら鳴らす
		minaosu(nil, false)
		minaosu(kaeOf("Torikaese", "大手曲輪・西曲輪を取り返せ！", { "OteKuruwa", "NishiKuruwa" }), true)
		expect(kazu).toBe(2)
		-- 戦闘のフェーズの間に取り返して元の目標へ戻ったら忘れる（また取られたら鳴らす）
		minaosu(nil, true)
		expect(mae).toBe(nil)
		minaosu(ote, true)
		expect(kazu).toBe(3)
		-- 差し替えている間は、いつも今の目標を覚える
		expect(Dankai.kaeMaeOf(nil, ote, true)).toBe(ote)
		expect(Dankai.kaeMaeOf(nil, nil, false)).toBe(nil)
	end
)

test(
	"順番の来た合図は、合図の文が今の目標の文と同じ時だけ、その文で出す（#314）",
	function()
		local bun = "大手曲輪を取り返せ！"
		expect(Dankai.kaeTodokiOf(bun, bun)).toBe(bun)
		-- 待っている間に元の目標へ戻った（サーバーが合図の Attribute を空にする）・別の文へ替わった
		expect(Dankai.kaeTodokiOf("", "衝車を守り、二の丸の拠点を 2 つ落とせ！")).toBe(nil)
		expect(Dankai.kaeTodokiOf(bun, "衝車を守り、二の丸の拠点を 2 つ落とせ！")).toBe(nil)
		expect(Dankai.kaeTodokiOf(bun, "")).toBe(nil)
		expect(Dankai.kaeTodokiOf(nil, bun)).toBe(nil)
		expect(Dankai.kaeTodokiOf("", "")).toBe(nil)
		expect(Dankai.kaeTodokiOf(1, 1)).toBe(nil)
		-- 合図の ID は目標の指示として順番待ちを通り、段階の目標の指示として知らせの並びへ届く（段の指示と同じ道）
		expect(Mokuhyo.isMokuhyo(Dankai.KAE_MOKUHYO)).toBe(true)
		expect(Dankai.taishoOfMokuhyo()[Dankai.KAE_MOKUHYO] ~= nil).toBe(true)
		expect(type(Serifu.textOf(Dankai.KAE_MOKUHYO))).toBe("string")
		-- どの段の指示の ID とも重ならない
		for _, teigi in Dankai.definitions do
			for _, dan in teigi.dan do
				expect(dan.mokuhyo == Dankai.KAE_MOKUHYO).toBe(false)
			end
		end
		-- 知らせの並びは、残している枠と同じ文なので音だけを足す。差し替えている間に届いた段の指示は今までどおり出さない
		expect(Dankai.todokiOf(true, bun, bun)).toBe("Oto")
		expect(Dankai.todokiOf(true, "衝車を守り、二の丸の拠点を 2 つ落とせ！", bun)).toBe("Suteru")
		-- 合図が知らせの並びへ届くまでに文が替わっていたら出さない（一時の枠を作らない）
		expect(Dankai.todokiOf(true, bun, "衝車を守り、二の丸の拠点を 2 つ落とせ！")).toBe("Suteru")
	end
)

test(
	"目標の音は、合図が届いたその時に、今の目標の文と同じなら鳴らす（#314 の PM判断 2026-12-06。順番待ちを通さない）",
	function()
		local kae = "中の櫓台を取り返せ！"
		local dan = "衝車を守り、二の丸の拠点を 2 つ落とせ！"
		-- 「取り返せ！」の合図: 合図の文が今の目標の文と同じ時だけ
		expect(Dankai.otoNaruOf("Kae", Serifu.textOf(Dankai.KAE_MOKUHYO) or "", kae, kae, true, true)).toBe(true)
		expect(Dankai.otoNaruOf("Kae", "", dan, "", true, true)).toBe(false)
		expect(Dankai.otoNaruOf("Kae", "", dan, kae, true, true)).toBe(false)
		-- 段の指示: 届いた時の今の目標の文と同じなら鳴らす。差し替えている間に届いた段の指示・前の段の指示は鳴らさない
		expect(Dankai.otoNaruOf("Dankai", dan, dan, "", true, true)).toBe(true)
		expect(Dankai.otoNaruOf("Dankai", dan, kae, kae, true, true)).toBe(false)
		expect(Dankai.otoNaruOf("Dankai", dan, "", "", true, true)).toBe(false)
		expect(Dankai.otoNaruOf("Dankai", dan, nil, nil, true, true)).toBe(false)
		-- 段階の目標でない指示（伊賀1）: 文は照らさず、対象が最終離脱していなければ
		expect(Dankai.otoNaruOf("Hoka", "アウンを撃破せよ！", "", nil, true, true)).toBe(true)
		expect(Dankai.otoNaruOf("Hoka", "アウンを撃破せよ！", "", nil, true, false)).toBe(false)
		-- 戦闘の出撃メンバーの間の外では、段の指示と「取り返せ！」の合図は鳴らさない（伊賀1 の指示は今までどおり見ない）
		expect(Dankai.otoNaruOf("Kae", "", kae, kae, false, true)).toBe(false)
		expect(Dankai.otoNaruOf("Dankai", dan, dan, "", false, true)).toBe(false)
		expect(Dankai.otoNaruOf("Hoka", "アウンを撃破せよ！", "", nil, false, true)).toBe(true)
		-- 今の段の指示は、段の頭で目標の文が「落とせ！」・救え！へ差し替わっていても鳴らす（段の頭が無音にならない）
		expect(Dankai.otoNaruOf("Dankai", dan, kae, kae, true, true, true)).toBe(true)
		expect(Dankai.otoNaruOf("Dankai", dan, kae, kae, true, true, false)).toBe(false)
		expect(Dankai.otoNaruOf("Dankai", dan, kae, kae, false, true, true)).toBe(false)
		-- 前に鳴らしてから OtoKasaneByo 秒の内は、段の指示も「取り返せ！」の合図も鳴らさずに済ませる。伊賀1 の指示は見ない
		local kasane = Config.Mokuhyo.OtoKasaneByo
		expect(kasane > 0 and kasane < 5).toBe(true)
		expect(Dankai.otoKasaneOf("Kae", kasane / 2)).toBe(true)
		expect(Dankai.otoKasaneOf("Dankai", 0)).toBe(true)
		expect(Dankai.otoKasaneOf("Kae", kasane + 0.1)).toBe(false)
		expect(Dankai.otoKasaneOf("Kae", nil)).toBe(false)
		expect(Dankai.otoKasaneOf("Hoka", 0)).toBe(false)
		-- 段の指示の ID から段の ID を引ける（全ステージの段）
		local danOf = Dankai.danOfMokuhyo()
		expect(danOf.DankaiIga3Ninomaru).toBe("Ninomaru")
		expect(danOf[Dankai.KAE_MOKUHYO]).toBe(nil)
	end
)

test(
	"元の目標へ戻った後の送り直しは、戻った後に同じ指示をもう送っていれば送らない（#314。#300 の side 2）",
	function()
		local bun = "衝車を守り、二の丸の拠点を 2 つ落とせ！"
		-- 普段の戻り（戻った後は、まだ何も送っていない）
		expect(Dankai.modoshiOkuruOf(nil, bun)).toBe(true)
		-- 差し替えている間に段が進み、戻ると同時に次の段の指示を送った
		expect(Dankai.modoshiOkuruOf(bun, bun)).toBe(false)
		-- 戻った後に送ったのが別の文なら送る
		expect(Dankai.modoshiOkuruOf("奥曲輪を落とせ！", bun)).toBe(true)
	end
)

-- 制限時間の見本（#399）: 180 秒の制圧の段 → 制限時間の無い撃破の段 → 60 秒の制圧の段（済む時に窮地を起こす欄つき）
local function seigenMihon(): Dankai.Teigi
	return {
		dan = {
			{
				id = "Monomi",
				mokuhyo = "DankaiMihonShurai",
				joken = { shurui = "Seiatsu", kyotenList = { "Toride3", "Toride4" } },
				seigenByo = 180,
			},
			{ id = "Sho", mokuhyo = "DankaiMihonKyushutsu", joken = { shurui = "JoninGekiha", jonin = "KariSakuya" } },
			{
				id = "Yodo",
				mokuhyo = "DankaiMihonDasshutsu",
				joken = { shurui = "Seiatsu", kyotenList = { "Toride5" } },
				seigenByo = 60,
				kyuchiOkosu = true,
			},
		},
		shori = "Dasshutsu",
	}
end

test(
	"制限時間のある段は、番が来てから seigenByo 秒のうちに条件を満たせなければ、時間切れで次の段へ進む（済んだ段に数え、時間切れの記録を残す。#399）",
	function()
		teigiDe(seigenMihon(), function()
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			expect(state.shippai).toEqual({})
			expect(Dankai.nokoriByoOf(state, 0)).toBe(nil)
			-- 最初の評価で番の時刻を覚える
			local kekka = Dankai.susumu(state, false, 100)
			expect(kekka.sunda).toEqual({})
			expect(kekka.shippai).toEqual({})
			expect((kekka.tsugi :: Dankai.Dan).id).toBe("Monomi")
			expect(Dankai.nokoriByoOf(state, 100)).toBe(180)
			expect(Dankai.nokoriByoOf(state, 130)).toBe(150)
			-- 1 つ落としただけでは済まず、秒の手前でも進まない
			Dankai.seiatsu(state, "Toride3")
			expect(Dankai.susumu(state, false, 279.5).sunda).toEqual({})
			expect(Dankai.shippaiKa(state, "Monomi")).toBe(false)
			-- 180 秒で時間切れ。済んだ段にも時間切れにも並び、次の段の指示が出る
			kekka = Dankai.susumu(state, false, 280)
			expect(kekka.sunda).toEqual({ "Monomi" })
			expect(kekka.shippai).toEqual({ "Monomi" })
			expect((kekka.tsugi :: Dankai.Dan).id).toBe("Sho")
			expect(kekka.owari).toBe(false)
			expect(Dankai.shippaiKa(state, "Monomi")).toBe(true)
			-- 制限時間の無い段は、いくら待っても進まない（残りの秒も無い）
			expect(Dankai.nokoriByoOf(state, 280)).toBe(nil)
			expect(Dankai.susumu(state, false, 99999).sunda).toEqual({})
			-- 次の制限時間の段の秒は、その段の番が来た時から数える
			Dankai.okiru(state, "KariSakuya")
			kekka = Dankai.susumu(state, false, 100000)
			expect(kekka.sunda).toEqual({ "Sho" })
			expect(kekka.shippai).toEqual({})
			expect(Dankai.nokoriByoOf(state, 100010)).toBe(50)
			expect(Dankai.nokoriByoOf(state, 100100)).toBe(0)
			expect(Dankai.susumu(state, false, 100059).sunda).toEqual({})
			-- 時間切れで進んだ段は、済む時の窮地を起こさない
			kekka = Dankai.susumu(state, false, 100060)
			expect(kekka.sunda).toEqual({ "Yodo" })
			expect(kekka.shippai).toEqual({ "Yodo" })
			expect(kekka.kyuchiOkosu).toEqual({})
			expect(kekka.owari).toBe(true)
			expect(Dankai.nokoriByoOf(state, 100060)).toBe(nil)
		end)
	end
)

test(
	"制限時間のある段も、条件を満たせば時間切れにならない。番の前に済んでいた段はすぐ済み、時刻を渡さない評価と窓口の飛ばしは時間を見ない（#399）",
	function()
		teigiDe(seigenMihon(), function()
			-- 秒の内に条件を満たす（時間切れの記録は無い）
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			Dankai.susumu(state, false, 0)
			Dankai.seiatsu(state, "Toride3")
			Dankai.seiatsu(state, "Toride4")
			local kekka = Dankai.susumu(state, false, 179)
			expect(kekka.sunda).toEqual({ "Monomi" })
			expect(kekka.shippai).toEqual({})
			expect(Dankai.shippaiKa(state, "Monomi")).toBe(false)
			-- 番の前に落としていた拠点の段は、秒を過ぎた後の評価でも条件で済む（時間切れより先に条件を見る）。窮地も起こす
			Dankai.seiatsu(state, "Toride5")
			Dankai.okiru(state, "KariSakuya")
			kekka = Dankai.susumu(state, false, 100000)
			expect(kekka.sunda).toEqual({ "Sho", "Yodo" })
			expect(kekka.shippai).toEqual({})
			expect(kekka.kyuchiOkosu).toEqual({ "Yodo" })
			expect(kekka.owari).toBe(true)
		end)
		teigiDe(seigenMihon(), function()
			-- 時刻を渡さない評価は、番の時刻を覚えず、時間切れにしない
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			expect(Dankai.susumu(state, false).shippai).toEqual({})
			expect(state.banAt).toBe(nil)
			expect(Dankai.susumu(state, false).sunda).toEqual({})
			-- 時刻を渡した最初の評価から数える（前の評価が古くても、その時から seigenByo 秒）
			Dankai.susumu(state, false, 5000)
			expect(Dankai.susumu(state, false, 5179).sunda).toEqual({})
			-- 窓口で飛ばした段は時間切れに数えず、次の段の秒は次の評価から数え直す
			local tobashi = Dankai.tobasu(state)
			expect(tobashi.sunda).toEqual({ "Monomi" })
			expect(tobashi.shippai).toEqual({})
			expect(Dankai.shippaiKa(state, "Monomi")).toBe(false)
			expect(state.banAt).toBe(nil)
			expect(Dankai.tobasu(state).sunda).toEqual({ "Sho" })
			Dankai.susumu(state, false, 9000)
			expect(Dankai.nokoriByoOf(state, 9000)).toBe(60)
			expect(Dankai.susumu(state, false, 9059).sunda).toEqual({})
			expect(Dankai.susumu(state, false, 9060).shippai).toEqual({ "Yodo" })
		end)
	end
)

-- 策の見本（#405）: 180 秒の制圧の段（成功の報い・失敗の報い・いつも起こす効果）→ 制限時間の無い撃破の段（前の段の済み方を
-- 読む効果）→ 耐える段（咲耶が 30 秒倒れなければ済む）
local function sakuMihon(): Dankai.Teigi
	return {
		dan = {
			{
				id = "Monomi",
				mokuhyo = "DankaiMihonShurai",
				joken = { shurui = "Seiatsu", kyotenList = { "Toride3" } },
				seigenByo = 180,
				koka = {
					{ shurui = "MonAkeru", mon = "Mon1" },
					{ shurui = "MonAkeru", mon = "Mon2", moshi = { dan = "Monomi", shippai = false } },
					{ shurui = "MonAkeru", mon = "Mon3", moshi = { dan = "Monomi", shippai = true } },
				},
			},
			{
				id = "Sho",
				mokuhyo = "DankaiMihonKyushutsu",
				joken = { shurui = "JoninGekiha", jonin = "KariKohaku" },
				koka = {
					{ shurui = "MonAkeru", mon = "Mon4", moshi = { dan = "Monomi", shippai = true } },
					{ shurui = "MonAkeru", mon = "Mon5", moshi = { dan = "Monomi", shippai = false } },
				},
			},
			{
				id = "Inori",
				mokuhyo = "DankaiMihonDasshutsu",
				joken = { shurui = "Taeru", jonin = "KariSakuya", byo = 30, kyoten = "Toride5" },
				koka = {
					{ shurui = "MonShimeru", mon = "Mon1", moshi = { dan = "Inori", shippai = false } },
					{ shurui = "MonShimeru", mon = "Mon2", moshi = { dan = "Inori", shippai = true } },
				},
			},
		},
		shori = "Dasshutsu",
	}
end

-- 段 danId の効果のうち、今の記録で起こす効果の門
local function okoruMon(teigi: Dankai.Teigi, state: Dankai.State, danId: string): { string }
	local result: { string } = {}
	for _, dan in teigi.dan do
		if dan.id == danId then
			for _, koka in dan.koka or {} do
				if Dankai.kokaOkoruKa(state, koka) then
					table.insert(result, koka.mon :: string)
				end
			end
		end
	end
	return result
end

test(
	"条件つきの効果（moshi。#405）: 欄の無い効果は成功でも失敗でも起こし、欄のある効果は指した段の済み方が合う時だけ起こす。前の段の済み方を後の段の効果で読める。済み方は kekkaOf と文字列（sakuTextOf）で引ける",
	function()
		local teigi = sakuMihon()
		teigiDe(teigi, function()
			-- 成功: 秒の内に条件を満たす
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			Dankai.susumu(state, false, 0)
			-- まだ済んでいない段を指した効果は起こさない（済み方も無い）
			expect(okoruMon(teigi, state, "Monomi")).toEqual({ "Mon1" })
			expect(Dankai.kekkaOf(state, "Monomi")).toBe(nil)
			expect(Dankai.sakuTextOf(state)).toBe("")
			Dankai.seiatsu(state, "Toride3")
			expect(Dankai.susumu(state, false, 100).shippai).toEqual({})
			expect(okoruMon(teigi, state, "Monomi")).toEqual({ "Mon1", "Mon2" })
			expect(Dankai.kekkaOf(state, "Monomi")).toBe("Seiko")
			-- 失敗しない段（撃破の段）に済み方は無い
			Dankai.okiru(state, "KariKohaku")
			Dankai.susumu(state, false, 200)
			expect(Dankai.kekkaOf(state, "Sho")).toBe(nil)
			expect(okoruMon(teigi, state, "Sho")).toEqual({ "Mon5" })
			expect(Dankai.sakuTextOf(state)).toBe("Monomi:Seiko")
			expect(Dankai.kekkaOf(state, "Nai")).toBe(nil)
		end)
		teigiDe(teigi, function()
			-- 失敗: 時間切れ。成功の報いは起きず、失敗の報いと、欄の無い効果が起きる。後の段でも読める
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			Dankai.susumu(state, false, 0)
			expect(Dankai.susumu(state, false, 180).shippai).toEqual({ "Monomi" })
			expect(okoruMon(teigi, state, "Monomi")).toEqual({ "Mon1", "Mon3" })
			expect(Dankai.kekkaOf(state, "Monomi")).toBe("Shippai")
			Dankai.okiru(state, "KariKohaku")
			Dankai.susumu(state, false, 200)
			expect(okoruMon(teigi, state, "Sho")).toEqual({ "Mon4" })
			expect(Dankai.sakuTextOf(state)).toBe("Monomi:Shippai")
			expect(Dankai.sakuOfText(Dankai.sakuTextOf(state))).toEqual({ Monomi = "Shippai" })
		end)
		expect(Dankai.sakuOfText("Monomi:Seiko,Yodo:Shippai,Hen:Nani")).toEqual({ Monomi = "Seiko", Yodo = "Shippai" })
		expect(Dankai.sakuOfText(nil)).toEqual({})
		expect(Dankai.sakuOfText("")).toEqual({})
	end
)

test(
	"耐える段（Taeru。#405）: 番が来てから byo 秒、将が倒れなければ済む。番の間に倒れたら、その時に失敗で進む。番の前に 1 度倒れても、番の時に立っていれば数えない。示すのは条件の拠点。残りの秒は制限時間と同じ口で読め、窓口で替えられる",
	function()
		local teigi = sakuMihon()
		local function inoriMade(state: Dankai.State)
			Dankai.susumu(state, false, 0)
			Dankai.seiatsu(state, "Toride3")
			Dankai.okiru(state, "KariKohaku")
			Dankai.susumu(state, false, 100)
		end
		teigiDe(teigi, function()
			-- 番の前に 1 度倒れた将は数えない（今倒れているかを渡さない呼び出し。渡す呼び出しは下のテスト）
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			Dankai.susumu(state, false, 0)
			Dankai.okiru(state, "KariSakuya")
			expect(state.taoreta).toEqual({})
			inoriMade(state)
			expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Inori")
			expect(Dankai.taishoListOf(state)).toEqual({ "Toride5" })
			expect(Dankai.nokoriOf(state)).toEqual({})
			expect(Dankai.nokoriJoninOf(state)).toEqual({})
			expect(Dankai.nokoriByoOf(state, 110)).toBe(20)
			-- 30 秒の手前では済まず、30 秒で済む（成功）
			expect(Dankai.susumu(state, false, 129.9).sunda).toEqual({})
			local kekka = Dankai.susumu(state, false, 130)
			expect(kekka.sunda).toEqual({ "Inori" })
			expect(kekka.shippai).toEqual({})
			expect(kekka.owari).toBe(true)
			expect(Dankai.kekkaOf(state, "Inori")).toBe("Seiko")
			expect(okoruMon(teigi, state, "Inori")).toEqual({ "Mon1" })
		end)
		teigiDe(teigi, function()
			-- 番の間に倒れたら、秒を待たずに失敗で進む。ほかの将が倒れても進まない
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			inoriMade(state)
			Dankai.okiru(state, "KariGanzi")
			expect(Dankai.susumu(state, false, 105).sunda).toEqual({})
			Dankai.okiru(state, "KariSakuya")
			local kekka = Dankai.susumu(state, false, 106)
			expect(kekka.sunda).toEqual({ "Inori" })
			expect(kekka.shippai).toEqual({ "Inori" })
			expect(kekka.kyuchiOkosu).toEqual({})
			expect(Dankai.kekkaOf(state, "Inori")).toBe("Shippai")
			expect(okoruMon(teigi, state, "Inori")).toEqual({ "Mon2" })
			expect(Dankai.sakuTextOf(state)).toBe("Monomi:Seiko,Inori:Shippai")
		end)
		teigiDe(teigi, function()
			-- 時刻を渡さない評価は秒を見ない（倒れた時だけ進む）
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			inoriMade(state)
			expect(Dankai.susumu(state, false).sunda).toEqual({})
			Dankai.okiru(state, "KariSakuya")
			expect(Dankai.susumu(state, false).shippai).toEqual({ "Inori" })
		end)
		teigiDe(teigi, function()
			-- 窓口: 残りの秒を替える（制限時間のある段も、耐える段も）。時間で進まない段は替えられない
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			Dankai.susumu(state, false, 0)
			expect(Dankai.setNokoriByo(state, 10, 3)).toBe(true)
			expect(Dankai.nokoriByoOf(state, 10)).toBe(3)
			expect(Dankai.susumu(state, false, 12.9).sunda).toEqual({})
			expect(Dankai.susumu(state, false, 13).shippai).toEqual({ "Monomi" })
			expect(Dankai.setNokoriByo(state, 13, 3)).toBe(false)
			Dankai.okiru(state, "KariKohaku")
			Dankai.susumu(state, false, 20)
			expect(Dankai.setNokoriByo(state, 21, 2)).toBe(true)
			expect(Dankai.susumu(state, false, 22.9).sunda).toEqual({})
			local kekka = Dankai.susumu(state, false, 23)
			expect(kekka.sunda).toEqual({ "Inori" })
			expect(kekka.shippai).toEqual({})
			expect(Dankai.setNokoriByo(state, 30, 1)).toBe(false)
		end)
		teigiDe(teigi, function()
			-- 窓口で飛ばす: shippai を渡すと、失敗しうる段（制限時間・耐える）を失敗として進める。失敗しない段は変わらない
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			Dankai.susumu(state, false, 0)
			expect(Dankai.tobasu(state, true).shippai).toEqual({ "Monomi" })
			expect(Dankai.tobasu(state, true).shippai).toEqual({})
			expect(Dankai.kekkaOf(state, "Sho")).toBe(nil)
			local kekka = Dankai.tobasu(state, false)
			expect(kekka.sunda).toEqual({ "Inori" })
			expect(kekka.shippai).toEqual({})
			expect(Dankai.sakuTextOf(state)).toBe("Monomi:Shippai,Inori:Seiko")
		end)
		expect(Dankai.shippaiSuruKa(teigi.dan[1])).toBe(true)
		expect(Dankai.shippaiSuruKa(teigi.dan[2])).toBe(false)
		expect(Dankai.shippaiSuruKa(teigi.dan[3])).toBe(true)
	end
)

test(
	"番の間だけ守る将を留める（#447）: 欄 tomeru のある耐える段の番の間だけ、tomeruOf が将・持ち場の拠点・半径を返す。番の前・済んだ後・倒れて失敗した後と、欄の無い行は nil（今と同じ動き）。伊賀4 の最後の祈りは岩爺を祭壇から 8",
	function()
		local function inoriMade(state: Dankai.State)
			Dankai.susumu(state, false, 0)
			Dankai.seiatsu(state, "Toride3")
			Dankai.okiru(state, "KariKohaku")
			Dankai.susumu(state, false, 100)
		end
		-- 欄の無い行: 番の間も留めない
		teigiDe(sakuMihon(), function()
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			inoriMade(state)
			expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Inori")
			expect(Dankai.tomeruOf(state)).toBe(nil)
		end)
		local teigi = sakuMihon()
		local inori = teigi.dan[3]
		expect(inori.id).toBe("Inori")
		inori.joken.tomeru = { hankei = 8 }
		teigiDe(teigi, function()
			-- 番の前は留めない。番の間だけ留め、済んだら放す
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			Dankai.susumu(state, false, 0)
			expect(Dankai.tomeruOf(state)).toBe(nil)
			inoriMade(state)
			expect(Dankai.tomeruOf(state)).toEqual({ jonin = "KariSakuya", kyoten = "Toride5", hankei = 8 })
			expect(Dankai.susumu(state, false, 129.9).sunda).toEqual({})
			expect(Dankai.tomeruOf(state)).toEqual({ jonin = "KariSakuya", kyoten = "Toride5", hankei = 8 })
			expect(Dankai.susumu(state, false, 130).sunda).toEqual({ "Inori" })
			expect(Dankai.tomeruOf(state)).toBe(nil)
		end)
		teigiDe(teigi, function()
			-- 番の間に倒れて失敗したら放す
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			inoriMade(state)
			Dankai.okiru(state, "KariSakuya")
			expect(Dankai.susumu(state, false, 105).shippai).toEqual({ "Inori" })
			expect(Dankai.tomeruOf(state)).toBe(nil)
		end)
		-- 伊賀4 の最後の祈りの行
		local iga4Inori: Dankai.Dan? = nil
		for _, dan in (Dankai.get("Iga4") :: Dankai.Teigi).dan do
			if dan.id == "Inori" then
				iga4Inori = dan
			end
		end
		local joken = (iga4Inori :: Dankai.Dan).joken
		expect(joken.jonin).toBe("KariGanziRen")
		expect(joken.kyoten).toBe("Saidan")
		expect(joken.tomeru).toEqual({ hankei = 8 })
		-- 伊賀4 のほかの段には留める欄が無い
		for _, dan in (Dankai.get("Iga4") :: Dankai.Teigi).dan do
			if dan.id ~= "Inori" then
				expect(dan.joken.tomeru).toBe(nil)
			end
		end
	end
)

test(
	"耐える段の番が来た時に、守る将がもう倒れていたら、その時に失敗で進む（#405 の PM判断 2026-12-08 09:10。秒を進めない）。再起して立っている将は数えず、ほかの将が倒れていても進まない。耐える段の無い表は、渡しても何も変わらない",
	function()
		local teigi = sakuMihon()
		-- 今倒れている将の集合から、susumu に渡す関数を作る。聞かれた将を kiita に残す
		local function taoreteiruOf(taoreta: { [string]: boolean }, kiita: { string }?): (jonin: string) -> boolean
			return function(jonin: string): boolean
				if kiita then
					table.insert(kiita, jonin)
				end
				return taoreta[jonin] == true
			end
		end
		teigiDe(teigi, function()
			-- 番の前に倒れ、倒れたまま番が来た: 前の段が済んだのと同じ呼び出しで、失敗として進む（秒は 0 のまま）
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			local taoreta = { KariSakuya = true }
			Dankai.susumu(state, false, 0, taoreteiruOf(taoreta))
			Dankai.okiru(state, "KariSakuya")
			expect(state.taoreta).toEqual({})
			Dankai.seiatsu(state, "Toride3")
			Dankai.okiru(state, "KariKohaku")
			local kekka = Dankai.susumu(state, false, 100, taoreteiruOf(taoreta))
			expect(kekka.sunda).toEqual({ "Monomi", "Sho", "Inori" })
			expect(kekka.shippai).toEqual({ "Inori" })
			expect(kekka.owari).toBe(true)
			expect(kekka.tsugi).toBe(nil)
			expect(kekka.kyuchiOkosu).toEqual({})
			expect(Dankai.kekkaOf(state, "Inori")).toBe("Shippai")
			-- 失敗の報いだけが起きる
			expect(okoruMon(teigi, state, "Inori")).toEqual({ "Mon2" })
			expect(Dankai.sakuTextOf(state)).toBe("Monomi:Seiko,Inori:Shippai")
		end)
		teigiDe(teigi, function()
			-- 番の前に倒れたが、再起して番の時に立っている: 数えない。番の間は 30 秒で済む
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			local taoreta: { [string]: boolean } = { KariSakuya = true }
			Dankai.susumu(state, false, 0, taoreteiruOf(taoreta))
			Dankai.okiru(state, "KariSakuya")
			Dankai.seiatsu(state, "Toride3")
			taoreta.KariSakuya = nil
			-- ほかの将（倒す相手の狐白）が倒れていても、耐える段は進まない
			taoreta.KariKohaku = true
			Dankai.okiru(state, "KariKohaku")
			local kiita: { string } = {}
			local kekka = Dankai.susumu(state, false, 100, taoreteiruOf(taoreta, kiita))
			expect(kekka.sunda).toEqual({ "Monomi", "Sho" })
			expect((kekka.tsugi :: Dankai.Dan).id).toBe("Inori")
			-- 聞くのは、耐える段の守る将だけ
			expect(kiita).toEqual({ "KariSakuya" })
			expect(Dankai.nokoriByoOf(state, 110)).toBe(20)
			expect(Dankai.susumu(state, false, 129.9, taoreteiruOf(taoreta)).sunda).toEqual({})
			local owari = Dankai.susumu(state, false, 130, taoreteiruOf(taoreta))
			expect(owari.sunda).toEqual({ "Inori" })
			expect(owari.shippai).toEqual({})
			expect(Dankai.kekkaOf(state, "Inori")).toBe("Seiko")
		end)
		teigiDe(teigi, function()
			-- 窓口で前の段を飛ばして番が来た時も、次の評価で失敗として進む（時刻を渡さない評価でも）
			local state = Dankai.new(MIHON_ID) :: Dankai.State
			Dankai.susumu(state, false, 0)
			Dankai.tobasu(state)
			Dankai.tobasu(state)
			expect((Dankai.imaOf(state) :: Dankai.Dan).id).toBe("Inori")
			local kekka = Dankai.susumu(state, false, nil, taoreteiruOf({ KariSakuya = true }))
			expect(kekka.sunda).toEqual({ "Inori" })
			expect(kekka.shippai).toEqual({ "Inori" })
		end)
		-- 耐える段の無い表（伊賀2・伊賀3）は、関数を渡しても聞かれず、進み方は渡さない時と同じ
		for _, stageId in { "Iga2Shin", "Iga3" } do
			local kiita: { string } = {}
			local subete = taoreteiruOf({}, kiita)
			local function zenbuTaoreta(jonin: string): boolean
				subete(jonin)
				return true
			end
			local ari = Dankai.new(stageId) :: Dankai.State
			local nashi = Dankai.new(stageId) :: Dankai.State
			local kazu = #(Dankai.get(stageId) :: Dankai.Teigi).dan
			for kai = 1, kazu do
				local a = Dankai.susumu(ari, false, kai, zenbuTaoreta)
				local b = Dankai.susumu(nashi, false, kai)
				expect(a.sunda).toEqual(b.sunda)
				expect(a.shippai).toEqual(b.shippai)
				Dankai.tobasu(ari)
				Dankai.tobasu(nashi)
			end
			expect(ari.ima).toBe(nashi.ima)
			expect(ari.shippai).toEqual(nashi.shippai)
			expect(kiita).toEqual({})
		end
	end
)

test(
	"策の効果の表の誤り（#405）は検査に出る: 条件の段が後の段・失敗しない段、耐える段の秒と将、量の名前、兵数を減らす部隊、台詞、天気、替える欄の無い飛び道具の効果、兵器の値の組、斉射の音と煙を出す部隊",
	function()
		-- 伊賀4 の表の効果を kaeru で差し替えて検査する（差し替えた後は元へ戻す）
		local function kensa(kaeru: (dan: { Dankai.Dan }) -> ()): { string }
			local saved = Dankai.definitions.Iga4
			local teigi = table.clone(saved)
			local dan = table.clone(saved.dan)
			for index, item in dan do
				local utsushi = table.clone(item)
				utsushi.koka = table.clone(item.koka or {})
				utsushi.joken = table.clone(item.joken)
				dan[index] = utsushi
			end
			kaeru(dan)
			teigi.dan = dan
			Dankai.definitions.Iga4 = teigi
			local ok, kekka = pcall(function()
				return Dankai.check(
					joninOf,
					kyotenOf,
					function(id)
						return Serifu.textOf(id) ~= nil
					end,
					Shohai.isVictory,
					monOf,
					machiOf,
					function(id)
						return Characters.get(id) ~= nil
					end,
					shuryoOf,
					Haichi.mochikomiOf,
					mochibaOf,
					butaiOf,
					tobidoguOf
				)
			end)
			Dankai.definitions.Iga4 = saved
			assert(ok, kekka)
			return kekka
		end
		expect(kensa(function() end)).toEqual({})
		-- 条件の段は、同じ段か前の段の、失敗しうる段だけ
		expect(kensa(function(dan)
			table.insert(
				dan[2].koka :: { Dankai.Koka },
				{ shurui = "Tenki", tenki = "Kumori", moshi = { dan = "Yodo", shippai = true } }
			)
			table.insert(
				dan[3].koka :: { Dankai.Koka },
				{ shurui = "Tenki", tenki = "Kumori", moshi = { dan = "Chakujin", shippai = false } }
			)
		end)).toEqual({
			"Iga4 の段 Monomi の効果 Tenki の条件の段 Yodo は、同じ段か前の段の、失敗しうる段（制限時間・耐える）でない",
			"Iga4 の段 Yodo の効果 Tenki の条件の段 Chakujin は、同じ段か前の段の、失敗しうる段（制限時間・耐える）でない",
		})
		-- 耐える段: 将は配置の部隊の上忍、秒は 0 より大きい数、制限時間とは両方書かない。秒の欄はほかの条件に書かない
		expect(kensa(function(dan)
			dan[6].joken = { shurui = "Taeru", jonin = "Inai", byo = 0, kyoten = "Nai" }
			dan[6].seigenByo = 10
			dan[1].joken.byo = 5
		end)).toEqual({
			"Iga4 の段 Chakujin の秒の欄（byo）は、耐える条件にだけ書く",
			"Iga4 の段 Inori の耐える将 Inai が配置の部隊の上忍に無い",
			"Iga4 の段 Inori の耐える秒（byo）は 0 より大きい数にする",
			"Iga4 の段 Inori の拠点 Nai が配置に無い",
			"Iga4 の段 Inori の制限時間（seigenByo）は、耐える段には書かない",
		})
		-- 将が生きている間に士気を上げる行（#406）: 将は配置の部隊の上忍、軍は軍、量・間隔・上限は Ryo の 0 より大きい数
		local motoIga4 = Dankai.definitions.Iga4
		local kariIga4 = table.clone(motoIga4)
		kariIga4.shikiJonin = {
			{ jonin = "Inai", gun = "Nai", ryo = "NoritoShiki", kankaku = "Nai", jogen = "IsseiSongai" },
		}
		Dankai.definitions.Iga4 = kariIga4
		local shikiKekka = kensa(function() end)
		Dankai.definitions.Iga4 = motoIga4
		expect(shikiKekka).toEqual({
			"Iga4 の士気を上げる将 Inai が配置の部隊の上忍に無い",
			"Iga4 の士気を上げる将 Inai の軍 Nai は無い",
			"Iga4 の士気を上げる将 Inai の量 Nai が Config.Dankai.Ryo に無いか、0 より大きい数でない",
		})
		-- 1 回に上げる量: 上限までの残りより多くは上げない
		local hyo = { Mihon = { Age = 2, Jogen = 80 } }
		local gyo: Dankai.ShikiJonin = { jonin = "X", gun = "Tekigun", ryo = "Age", kankaku = "Age", jogen = "Jogen" }
		expect(Dankai.shikiJoninRyoOf("Mihon", gyo, 60, hyo)).toBe(2)
		expect(Dankai.shikiJoninRyoOf("Mihon", gyo, 79, hyo)).toBe(1)
		expect(Dankai.shikiJoninRyoOf("Mihon", gyo, 80, hyo)).toBe(0)
		expect(Dankai.shikiJoninRyoOf("Mihon", gyo, 100, hyo)).toBe(0)
		expect(Dankai.shikiJoninRyoOf("Nai", gyo, 60, hyo)).toBe(0)
		expect(Dankai.shikiJoninOf(nil)).toEqual({})
		expect(Dankai.shikiJoninOf("Iga3")).toEqual({})
		-- 飛び道具の倍率を掛ける欄（#406）は、倍率の欄と一緒に書く
		expect(kensa(function(dan)
			dan[1].koka = { { shurui = "TobidoguKae", minimap = true, kakeru = true } }
		end)).toEqual({
			"Iga4 の段 Chakujin の効果 TobidoguKae の kakeru は、倍率の欄（komenaoshi・nerai）と書く",
		})
		-- 番の間だけ留める欄（#447）: 半径は 0 より大きい数、拠点と一緒に、耐える条件にだけ書く
		expect(kensa(function(dan)
			dan[6].joken = { shurui = "Taeru", jonin = "KariGanziRen", byo = 30, tomeru = { hankei = 0 } }
			dan[1].joken.tomeru = { hankei = 8 }
		end)).toEqual({
			"Iga4 の段 Chakujin の留める欄（tomeru）は、耐える条件にだけ書く",
			"Iga4 の段 Inori の留める半径（tomeru.hankei）は 0 より大きい数にする",
			"Iga4 の段 Inori の留める欄（tomeru）は、持ち場の拠点（kyoten）と一緒に書く",
		})
		-- 効果の欄
		expect(kensa(function(dan)
			dan[1].koka = {
				{ shurui = "ShikiAgeru", gun = "Tekigun", ryo = "Nai" },
				{ shurui = "ShikiSageru", gun = "Tekigun" },
				{ shurui = "HeisuSongai", butai = { "Inai" }, ryo = "MonomiShippaiShiki" },
				{ shurui = "HeisuSongai", butai = {}, ryo = "IsseiSongai" },
				{ shurui = "Serifu", narabi = { { speaker = "Inai", hyojo = "Tsujo", id = "NaiSerifu" } } },
				{ shurui = "Serifu", narabi = {} },
				{ shurui = "Tenki", tenki = "Yuki" },
				{ shurui = "TobidoguKae" },
				{ shurui = "TobidoguKae", komenaoshi = "Nai", minimap = true },
				{ shurui = "HeikiKae", heiki = { "Inai" }, kumi = "Nai" },
				{ shurui = "HeikiKae", heiki = {}, kumi = "Tomoshibi" },
				{ shurui = "TobidoguKarauchi", butai = { "TekiTeppo1", "MikataRei", "Inai" } },
				{ shurui = "TobidoguKarauchi", butai = {} },
				{ shurui = "TobidoguKarauchi" },
			}
		end)).toEqual({
			"Iga4 の段 Chakujin の士気の量 Nai が Config.Dankai.Ryo の Iga4 に無い",
			"Iga4 の段 Chakujin の士気の量の名前が無い",
			"Iga4 の段 Chakujin の兵数を減らす部隊 Inai が配置に無い",
			"Iga4 の段 Chakujin の兵数の損害の量 MonomiShippaiShiki は割合（1 以下）にする",
			"Iga4 の段 Chakujin の兵数を減らす部隊が無い",
			"Iga4 の段 Chakujin の台詞の話者 Inai はキャラクターの定義表に無い",
			"Iga4 の段 Chakujin の台詞 NaiSerifu の文が無い",
			"Iga4 の段 Chakujin の台詞の並びが無い",
			"Iga4 の段 Chakujin の天気 Yuki は無い",
			"Iga4 の段 Chakujin の効果 TobidoguKae に替える欄が無い",
			"Iga4 の段 Chakujin の込め直しの倍率の量 Nai が Config.Dankai.Ryo の Iga4 に無い",
			"Iga4 の段 Chakujin の値の組を替える兵器 Inai が兵器の表に無い",
			"Iga4 の段 Chakujin の兵器の値の組 Nai が Config.Heiki.Kumi に無い",
			"Iga4 の段 Chakujin の値の組を替える兵器が無い",
			-- 斉射の音と煙だけを出す部隊は、配置の飛び道具の欄のある部隊（鉄砲頭の隊）だけ
			"Iga4 の段 Chakujin の斉射の音と煙を出す部隊 MikataRei は配置の飛び道具の部隊に無い",
			"Iga4 の段 Chakujin の斉射の音と煙を出す部隊 Inai は配置の飛び道具の部隊に無い",
			"Iga4 の段 Chakujin の斉射の音と煙を出す部隊が無い",
			"Iga4 の段 Chakujin の斉射の音と煙を出す部隊が無い",
		})
		-- この効果を持つのは伊賀4 の 1 段だけ（伊賀2・伊賀3 の表には無い）
		local karauchi = {}
		for stageId, teigi in Dankai.definitions do
			for _, dan in teigi.dan do
				for _, koka in dan.koka or {} do
					if koka.shurui == "TobidoguKarauchi" then
						table.insert(karauchi, `{stageId}:{dan.id}:{table.concat(koka.butai or {}, ",")}`)
					end
				end
			end
		end
		expect(karauchi).toEqual({ "Iga4:Chakujin:TekiTeppo1,TekiTeppo2,TekiTeppo3" })
		-- 量の名前は、ステージごとの表から引く（ほかのステージの名前は引けない）。渡した表からも引ける
		expect(Dankai.ryoOf("Iga4", "MonomiShippaiShiki")).toBe(10)
		expect(Dankai.ryoOf("Iga3", "MonomiShippaiShiki")).toBe(nil)
		expect(Dankai.ryoOf("A", "X", { A = { X = 3 } })).toBe(3)
		expect(Dankai.ryoOf("A", "Y", { A = { X = 3 } })).toBe(nil)
	end
)

test(
	"狙撃の行の誤り（#405）は検査に出る: 段・撃つ将・狙う将・種類・知らせの文（#478）。狙撃の行があるのは伊賀4 だけ",
	function()
		local aru = {}
		for stageId, teigi in Dankai.definitions do
			if teigi.sogeki then
				table.insert(aru, stageId)
			end
		end
		expect(aru).toEqual({ "Iga4" })
		local saved = Dankai.definitions.Iga4
		local teigi = table.clone(saved)
		teigi.sogeki = {
			{ id = "A", dan = "Nai", ite = "Inai", mato = "KariMagoichi", shurui = "Nai", shirase = "Tobidogu.Nai" },
			{ id = "A", dan = "Inori", ite = "KariMagoichi", mato = "KariGanziRen", shurui = "Ippatsu" },
		}
		Dankai.definitions.Iga4 = teigi
		local ok, kekka = pcall(function()
			return Dankai.check(
				joninOf,
				kyotenOf,
				function(id)
					return Serifu.textOf(id) ~= nil
				end,
				Shohai.isVictory,
				monOf,
				machiOf,
				function(id)
					return Characters.get(id) ~= nil
				end,
				shuryoOf,
				Haichi.mochikomiOf,
				mochibaOf,
				butaiOf
			)
		end)
		Dankai.definitions.Iga4 = saved
		assert(ok, kekka)
		-- 敵軍の首領は撃つ将にはなれるが、狙う将（配置の部隊の上忍）にはなれない
		expect(kekka).toEqual({
			"Iga4 の狙撃 A の段 Nai が無い",
			"Iga4 の狙撃 A の撃つ将 Inai が配置の部隊の上忍にも敵軍の首領にも無い",
			"Iga4 の狙撃 A の狙う将 KariMagoichi が配置の部隊の上忍に無い",
			"Iga4 の狙撃 A の知らせ Tobidogu.Nai が文の表に無い",
			"Iga4 の狙撃 A の種類 Nai が Config.Tobidogu.Sogeki に無い",
			"Iga4 の狙撃 A が2つある",
		})
	end
)
