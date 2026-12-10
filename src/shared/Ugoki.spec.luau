--!strict
-- 人物ごとの動き（#194）。動きの長さと当たる時刻が型と攻撃の秒にそろっていること（当たり・予兆を変えていないこと）と、
-- 表の形と読み方を確かめる

local ActionState = require("./ActionState")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Kata = require("./Kata")
local KogekiYotei = require("./KogekiYotei")
local Motions = require("./Motions")
local Tsuiju = require("./Tsuiju")
local Ugoki = require("./Ugoki")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local KARI = Config.Kata.Kari :: Config.KariKataSection

-- 伊賀3 の甲賀の敵将 5 人（#294〜#298）。キャラクター ID → 人物
local KOGA = { KariOto = "Oto", KariUka = "Uka", KariOen = "Oen", KariKogaBan2 = "Konga", KariKogaBan4 = "Izuna" }
local KOGA_HITO: { [string]: boolean } = {}
for _, hito in KOGA do
	KOGA_HITO[hito] = true
end

-- 伊賀4 の雑賀の敵将（#463。#408 の体が入った人物）。キャラクター ID → 人物（体の型紙の名前と同じ）
local IGA4 = {
	KariNagisa = "Nagisa",
	KariIchiya = "Ichiya",
	KariKuon = "Kuon",
	KariMagoichi = "Magoichi",
	KariBenten = "Benten",
	KariSeori = "Seori",
}

test("18 人とも、その人物だけの動きの表を持ち、構えを持つ", function()
	local hito: { string } = {}
	for name in Ugoki.HYO do
		table.insert(hito, name)
	end
	table.sort(hito)
	-- 伊賀2 の 7 人と、伊賀3 の甲賀の敵将 5 人（Izuna・Konga・Oen・Oto・Uka。#294〜#298）と、伊賀4 の雑賀の敵将（#463）
	expect(hito).toEqual({
		"Anne",
		"Benten",
		"Ganzi",
		"Ichiya",
		"Izuna",
		"Kohaku",
		"Konga",
		"Kuon",
		"Magoichi",
		"Nagisa",
		"Oen",
		"Oto",
		"Rei",
		"Sakuya",
		"Seori",
		"Shion",
		"Uka",
		"Yui",
	})
	-- 表は人物ごとに別（同じ表を 2 人で使い回さない）
	local seen: { [any]: string } = {}
	for name, hyo in Ugoki.HYO do
		expect(seen[hyo]).toBe(nil)
		seen[hyo] = name
		-- 甲賀の 5 人のうち、まだ動きを作っていない人物の表は空（上忍の共通の型を写している間だけ。下の甲賀の検査）
		if KOGA_HITO[name] and next(hyo) == nil then
			continue
		end
		local kamae = hyo[Ugoki.KAMAE]
		expect(kamae ~= nil).toBe(true)
		expect(kamae.loop).toBe(true)
		expect(kamae.utsu).toBe(nil)
	end
	-- 同じ名前の動きでも、人物ごとに中身が違う（最初のコマが 2 人で同じにならない）
	local saisho: { [string]: string } = {}
	for name, hyo in Ugoki.HYO do
		for mei, clip in hyo do
			local key = `{mei}:{clip.koma[math.ceil(#clip.koma / 2)]}`
			if saisho[key] then
				error(`{name} と {saisho[key]} の {mei} が同じ姿`)
			end
			saisho[key] = name
		end
	end
end)

test("キャラクター ID は人物へ引け、仮の役の前と後は同じ人物", function()
	for characterId, yaku in KARI.Yaku do
		expect(Ugoki.hitoOf(characterId)).toBe(yaku)
	end
	for _, teigi in (Dankai.get("Iga2Shin") :: Dankai.Teigi).tsuiju or {} do
		-- アトザ（2026-11-27）は人物ごとの動きをまだ持たない（TsuijuService が下忍の攻撃のモーションを流す）
		if teigi.id == "Atoza" then
			expect(Ugoki.hitoOf(teigi.id)).toBe(nil)
			continue
		end
		local hito = Ugoki.hitoOf(teigi.id)
		expect(hito ~= nil).toBe(true)
		expect(Ugoki.HYO[hito :: string] ~= nil).toBe(true)
	end
	expect(Ugoki.hitoOf("Jin")).toBe(nil)
	expect(Ugoki.clipOf("Jin", Ugoki.KAMAE)).toBe(nil)
	expect(Ugoki.clipOf("KariSakuya", "Nage")).toBe(Ugoki.clipOf("KariSakuyaAto", "Nage"))
	expect(Ugoki.clipOf("KariSakuya", "Nai")).toBe(nil)
end)

-- 伊賀2 の襲来側 3 人の型（人物 → 型 ID → 型）。Kari 節の 4 つと、Kojin の通常の 3 段・チャージ・乱舞（#194 の本人の試遊 2026-11-24）
local function sanninNoKata(): { [string]: { [string]: Config.KataDef } }
	local kojin = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
	local hyo: { [string]: { [string]: Config.KataDef } } = {}
	for characterId, yaku in KARI.Yaku do
		local list = hyo[yaku] or {}
		hyo[yaku] = list
		for kataId, def in KARI.Kata[yaku] do
			list[kataId] = def
		end
		for kataId, def in kojin[characterId] do
			list[kataId] = def
		end
	end
	return hyo
end

test(
	"型の動きは型の長さと同じで、打つ姿が判定の時刻に来る（攻撃の速さが違っても同じ。乱舞は当たる回数だけ打つ）",
	function()
		local kazu = 0
		for yaku, list in sanninNoKata() do
			for kataId, def in list do
				kazu += 1
				local mei = Ugoki.KATA[kataId]
				if not mei then
					error(`型 {kataId} の動きの名前が無い`)
				end
				local clip = Ugoki.HYO[yaku][mei]
				if not clip then
					error(`{yaku} の型 {kataId} の動き {mei} が無い`)
				end
				expect(clip.loop).toBe(false)
				for characterId, hito in KARI.Yaku do
					expect(Ugoki.kataMeiOf(characterId, kataId)).toBe(if hito == yaku then mei else nil)
				end
				-- 割らない型（Tosoku）なので、動きの秒がそのまま型の秒
				expect(def.Tosoku).toBe(true)
				for _, rate in { 1, 1.2, 1.44, 0.8 } do
					local timeline = Kata.timelineOf(def, rate)
					if math.abs(clip.length - ActionState.duration(timeline)) > 1e-6 then
						error(
							`{kataId} の動きの長さ {clip.length} が型の長さ {ActionState.duration(timeline)} と違う`
						)
					end
					local times = KogekiYotei.timesOf(timeline)
					if clip.utsu then
						expect(clip.utsu).toBeNear(times[1], 1e-6)
						expect(clip.utsu).toBeNear(def.YobiDosa + (def.Hits[1].Delay or 0), 1e-6)
						-- 続けて当たる動き（乱舞）は、当たる時刻の全部に打つ姿がある
						local retsu = clip.utsuRetsu or { clip.utsu }
						expect({ kataId, #retsu } :: { any }).toEqual({ kataId, #times } :: { any })
						for index, at in times do
							expect(retsu[index]).toBeNear(at, 1e-6)
						end
						-- 最後の当たりの後に、戻る間（後隙）が残る
						expect(retsu[#retsu] < clip.length).toBe(true)
					else
						expect(#times).toBe(0)
					end
				end
				-- 横へかわす型は、体をずらす間（Kawashi）が動きの中に収まる
				local kawashi = def.Kawashi
				if kawashi then
					expect(kawashi.Hajime + kawashi.Jikan < clip.length).toBe(true)
				end
			end
		end
		-- Kari 節の 4 つと、咲耶 4・狐白 5・岩爺 4
		expect(kazu).toBe(17)
		-- 表に無い型（共通の刀の型）と、ほかの人物の型には動きが無い
		expect(Ugoki.kataMeiOf("KariSakuya", "Kesagiri")).toBe(nil)
		expect(Ugoki.kataMeiOf("Jin", "KariSakuyaNage")).toBe(nil)
		expect(Ugoki.kataMeiOf("KariSakuya", "KohakuRanbu")).toBe(nil)
		expect(Ugoki.kataMeiOf("KariGanzi", "SakuyaKaeshi")).toBe(nil)
		expect(Ugoki.kataMeiOf("Karma", "KohakuKesa")).toBe(nil)
	end
)

test(
	"伊賀2 の襲来側 3 人は、出す型のどれにも人物の動きがあり、公開済みのクリップを流す型が 1 つも無い（#194 の本人の試遊 2026-11-24）",
	function()
		for characterId in KARI.Yaku do
			for _, shuryo in { false, true } do
				for _, kari in { false, true } do
					local entries = Kata.listOf(shuryo, nil, characterId, kari)
					expect(#entries >= 4).toBe(true)
					for _, entry in entries do
						local label = `{characterId} {entry.id}`
						-- 人物の動きがある
						expect({ label, Ugoki.kataMeiOf(characterId, entry.id) ~= nil } :: { any }).toEqual(
							{ label, true } :: { any }
						)
						-- 公開済みのクリップ（既製の型のモーション）は引けない。骨の体でも R15 の体でも
						for _, body in { "Bone", "R15" } do
							expect({ label, Motions.forKata(characterId, entry.id, body :: any) } :: { any }).toEqual(
								{ label, 0 } :: { any }
							)
							expect(Motions.ownKataOf(characterId, entry.id, body :: any)).toBe(nil)
							expect((Motions.chooseKata(nil, characterId, entry.id, body :: any))).toBe(nil)
						end
					end
				end
			end
		end
		-- 比べる相手: 護衛の上忍（共通の型）は公開済みのクリップを流す
		expect(Motions.forKata("KariGoei1", "Kesagiri", "Bone") ~= 0).toBe(true)
	end
)

test(
	"伊賀3 の甲賀の敵将 5 人は、通常の 3 段・チャージ・乱舞を人物の型と人物の動きで出し、動きの長さと打つ姿が型の秒に合う（#294〜#298）",
	function()
		local kojin = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
		local jonin = Config.Kata.Jonin :: { [string]: Config.KataDef }
		for characterId, hito in KOGA do
			expect(Ugoki.hitoOf(characterId)).toBe(hito)
			local hyo = Ugoki.HYO[hito]
			-- 5 人とも作り終えた（2026-12-05）。上忍の共通の型（袈裟斬り・連斬・旋風・手裏剣打ち）は 1 つも持たない
			local utsushi = false
			for kataId in kojin[characterId] do
				if jonin[kataId] then
					utsushi = true
				end
			end
			expect({ characterId, utsushi } :: { any }).toEqual({ characterId, false } :: { any })
			local tsujo, charge, ranbu = 0, 0, 0
			for kataId, def in kojin[characterId] do
				if jonin[kataId] then
					continue
				end
				local label = `{characterId} {kataId}`
				-- 人物の型の ID は人物の名前で始まり、動きの名前は型 ID と同じ
				expect({ label, string.sub(kataId, 1, #hito) } :: { any }).toEqual({ label, hito } :: { any })
				expect({ label, Ugoki.KATA[kataId] } :: { any }).toEqual({ label, kataId } :: { any })
				local clip = hyo[kataId]
				if not clip then
					if not utsushi then
						error(`{label} の動きが無い`)
					end
					continue
				end
				if def.MusouHatsudo then
					ranbu += 1
				elseif def.Charge then
					charge += 1
				else
					tsujo += 1
				end
				expect(clip.loop).toBe(false)
				-- ほかの人物の ID では引けない
				for hokaId, hokaHito in Ugoki.HITO do
					expect({ label, hokaId, Ugoki.kataMeiOf(hokaId, kataId) } :: { any }).toEqual(
						{ label, hokaId, if hokaHito == hito then kataId else nil } :: { any }
					)
				end
				-- 割らない型（Tosoku）なので、動きの秒がそのまま型の秒
				expect({ label, def.Tosoku } :: { any }).toEqual({ label, true } :: { any })
				for _, rate in { 1, 1.2, 0.8 } do
					local timeline = Kata.timelineOf(def, rate)
					if math.abs(clip.length - ActionState.duration(timeline)) > 1e-6 then
						error(
							`{label} の動きの長さ {clip.length} が型の長さ {ActionState.duration(timeline)} と違う`
						)
					end
					local times = KogekiYotei.timesOf(timeline)
					if clip.utsu == nil then
						error(`{label} の動きに当たる時刻（utsu）が無い`)
					end
					local retsu = clip.utsuRetsu or { clip.utsu :: number }
					expect({ label, #retsu } :: { any }).toEqual({ label, #times } :: { any })
					for index, at in times do
						if math.abs(retsu[index] - at) > 1e-6 then
							error(
								`{label} の {index} 回目の打つ姿 {retsu[index]} が判定の時刻 {at} と違う`
							)
						end
					end
					-- 最後の当たりの後に、戻る間（後隙）が残る
					expect(retsu[#retsu] < clip.length).toBe(true)
				end
			end
			if utsushi then
				continue
			end
			-- 作り終えた人物: 通常の 3 段（1 段目から続く）・チャージ・乱舞と構え。出す型のどれにも人物の動きがあり、
			-- 公開済みのクリップを流す型が 1 つも無い
			expect({ characterId, tsujo, charge >= 1, ranbu } :: { any }).toEqual(
				{ characterId, 3, true, 1 } :: { any }
			)
			local kamae = hyo[Ugoki.KAMAE]
			expect(kamae ~= nil and kamae.loop).toBe(true)
			local hajime: string? = nil
			for kataId, def in kojin[characterId] do
				if not def.MusouHatsudo and not def.Charge and def.Weight > 0 and def.Tsugi then
					hajime = kataId
				end
			end
			if not hajime then
				error(`{characterId} の通常の 1 段目（重みがあって続く型）が無い`)
			end
			local nidan = kojin[characterId][hajime :: string].Tsugi :: string
			local sandan = kojin[characterId][nidan].Tsugi :: string
			expect(kojin[characterId][nidan].Weight).toBe(0)
			expect(kojin[characterId][sandan] ~= nil).toBe(true)
			expect(kojin[characterId][sandan].Tsugi).toBe(nil)
			for _, shuryo in { false, true } do
				for _, entry in Kata.listOf(shuryo, nil, characterId, false) do
					local label = `{characterId} {entry.id}`
					expect({ label, Ugoki.kataMeiOf(characterId, entry.id) } :: { any }).toEqual(
						{ label, entry.id } :: { any }
					)
					for _, body in { "Bone", "R15" } do
						expect({ label, Motions.forKata(characterId, entry.id, body :: any) } :: { any }).toEqual(
							{ label, 0 } :: { any }
						)
					end
				end
			end
		end
	end
)

test(
	"伊賀4 の雑賀の敵将は、出す型の全部に人物の動きがあり、長さと打つ姿が型の秒に合い、表の形と型紙の骨が合う（#463）",
	function()
		local kojin = Config.Kata.Kojin :: { [string]: { [string]: Config.KataDef } }
		for characterId, hito in IGA4 do
			expect(Ugoki.hitoOf(characterId)).toBe(hito)
			local hyo = Ugoki.HYO[hito]
			expect(hyo ~= nil).toBe(true)
			-- 型紙の骨（assets/karada/<人物>.rbxmx）に、動きが書く 22 本の骨が全部ある
			local katagami = testkit.readFile(`assets/karada/{hito}.rbxmx`)
			if not katagami then
				error(`{hito} の型紙が無い`)
			end
			local hone: { [string]: boolean } = {}
			for name in
				string.gmatch(
					katagami :: string,
					'<Item class="Bone"[^>]*>%s*<Properties>%s*<string name="Name">([^<]+)</string>'
				)
			do
				hone[name] = true
			end
			for _, name in Ugoki.BONES do
				expect({ hito, name, hone[name] == true } :: { any }).toEqual({ hito, name, true } :: { any })
			end
			local kazu = 0
			for kataId, def in kojin[characterId] do
				kazu += 1
				local label = `{characterId} {kataId}`
				-- 人物の型の ID は人物の名前で始まり、動きの名前は型 ID と同じ。ほかの人物の ID では引けない
				expect({ label, string.sub(kataId, 1, #hito) } :: { any }).toEqual({ label, hito } :: { any })
				expect({ label, Ugoki.KATA[kataId] } :: { any }).toEqual({ label, kataId } :: { any })
				for hokaId, hokaHito in Ugoki.HITO do
					expect({ label, hokaId, Ugoki.kataMeiOf(hokaId, kataId) } :: { any }).toEqual(
						{ label, hokaId, if hokaHito == hito then kataId else nil } :: { any }
					)
				end
				local clip = hyo[kataId]
				if not clip then
					error(`{label} の動きが無い`)
				end
				expect(clip.loop).toBe(false)
				-- 割らない型（Tosoku）なので、動きの秒がそのまま型の秒
				expect({ label, def.Tosoku } :: { any }).toEqual({ label, true } :: { any })
				-- 表の形: コマの数は長さ × fps + 1、1 コマの文字は回転の値 × 2、腰の位置はコマごとに 3 つ
				local komaKazu = math.round(clip.length * clip.fps) + 1
				expect({ label, #clip.koma } :: { any }).toEqual({ label, komaKazu } :: { any })
				expect({ label, #clip.koshi } :: { any }).toEqual({ label, komaKazu * 3 } :: { any })
				for _, text in clip.koma do
					expect(#text).toBe(Ugoki.KAITEN * 2)
				end
				for _, rate in { 1, 1.2, 0.8 } do
					local timeline = Kata.timelineOf(def, rate)
					if math.abs(clip.length - ActionState.duration(timeline)) > 1e-6 then
						error(
							`{label} の動きの長さ {clip.length} が型の長さ {ActionState.duration(timeline)} と違う`
						)
					end
					local times = KogekiYotei.timesOf(timeline)
					-- 判定の無い型（影分身・忍びいろは・猫の目・鬼火・狙撃・祝詞）の動きは打つ時刻を持たない
					if #times == 0 then
						expect({ label, clip.utsu } :: { any }).toEqual({ label, nil } :: { any })
						continue
					end
					if clip.utsu == nil then
						error(`{label} の動きに当たる時刻（utsu）が無い`)
					end
					local retsu = clip.utsuRetsu or { clip.utsu :: number }
					expect({ label, #retsu } :: { any }).toEqual({ label, #times } :: { any })
					for index, at in times do
						if math.abs(retsu[index] - at) > 1e-6 then
							error(
								`{label} の {index} 回目の打つ姿 {retsu[index]} が判定の時刻 {at} と違う`
							)
						end
					end
					-- 最後の当たりの後に、戻る間（後隙）が残る
					expect(retsu[#retsu] < clip.length).toBe(true)
				end
			end
			expect(kazu >= 5).toBe(true)
			-- 構えがあり、出す型のどれにも人物の動きがあって、公開済みのクリップを流す型が 1 つも無い
			local kamae = hyo[Ugoki.KAMAE]
			expect(kamae ~= nil and kamae.loop).toBe(true)
			for _, shuryo in { false, true } do
				for _, entry in Kata.listOf(shuryo, nil, characterId, false) do
					local label = `{characterId} {entry.id}`
					expect({ label, Ugoki.kataMeiOf(characterId, entry.id) } :: { any }).toEqual(
						{ label, entry.id } :: { any }
					)
					for _, body in { "Bone", "R15" } do
						expect({ label, Motions.forKata(characterId, entry.id, body :: any) } :: { any }).toEqual(
							{ label, 0 } :: { any }
						)
					end
				end
			end
		end
	end
)

-- 付いてくる 4 人（令・結・餡音・紫苑）の型（キャラクター ID → 型 ID → 型）。Kata 節の MikataKojin（#207・#208。伊賀3 の部隊の将と
-- しても同じ表を読む。#332）
local YONIN = Config.Kata.MikataKojin :: { [string]: { [string]: Config.KataDef } }

test(
	"付いてくる 4 人の型の動きは型の長さと同じで、打つ姿が判定の時刻に来る。動きの名前は型 ID と同じ（#207・#208）",
	function()
		local ids: { string } = {}
		for characterId in YONIN do
			table.insert(ids, characterId)
		end
		table.sort(ids)
		expect(ids).toEqual({ "KariAnne", "KariRei", "KariShion", "KariYui" })
		local kazu = 0
		for characterId, list in YONIN do
			local hito = Ugoki.hitoOf(characterId) :: string
			for kataId, def in list do
				kazu += 1
				local mei = Ugoki.KATA[kataId]
				expect({ kataId, mei } :: { any }).toEqual({ kataId, kataId } :: { any })
				local clip = Ugoki.HYO[hito][mei]
				if not clip then
					error(`{hito} の型 {kataId} の動きが無い`)
				end
				expect(clip.loop).toBe(false)
				expect(clip.utsuRetsu).toBe(nil)
				-- ほかの人物（付いてくる 4 人と、襲来側の 3 人）は、この型 ID で動きを引かない
				for hokaId, hokaHito in Ugoki.HITO do
					expect({ hokaId, kataId, Ugoki.kataMeiOf(hokaId, kataId) } :: { any }).toEqual(
						{ hokaId, kataId, if hokaHito == hito then mei else nil } :: { any }
					)
				end
				-- 割らない型（Tosoku）で、付いてくる人物の攻撃の速さは 1 なので、動きの秒がそのまま型の秒
				expect(def.Tosoku).toBe(true)
				expect(Tsuiju.kataHayasaOf(characterId)).toBe(1)
				local timeline = Kata.timelineOf(def, Tsuiju.kataHayasaOf(characterId))
				if math.abs(clip.length - ActionState.duration(timeline)) > 1e-6 then
					error(
						`{kataId} の動きの長さ {clip.length} が型の長さ {ActionState.duration(timeline)} と違う`
					)
				end
				local times = KogekiYotei.timesOf(timeline)
				expect({ kataId, #times } :: { any }).toEqual({ kataId, 1 } :: { any })
				expect(clip.utsu :: number).toBeNear(times[1], 1e-6)
				expect(clip.utsu :: number).toBeNear(def.YobiDosa + (def.Hits[1].Delay or 0), 1e-6)
				-- 当たる時刻は重み 1（打つ姿がそのまま見える）で、その後に戻る間（後隙）が残る
				expect(Ugoki.omomiOf(clip, clip.utsu :: number)).toBe(1)
				expect((clip.utsu :: number) < clip.length).toBe(true)
			end
		end
		-- 4 人に 3 つずつ（通常の 2 段とチャージ）
		expect(kazu).toBe(12)
		-- 襲来側の 3 人の型では、付いてくる 4 人の動きを引かない
		expect(Ugoki.kataMeiOf("KariRei", "KohakuNagi")).toBe(nil)
		expect(Ugoki.kataMeiOf("KariYui", "SakuyaKaeshi")).toBe(nil)
		expect(Ugoki.kataMeiOf("Atoza", "ReiNagi")).toBe(nil)
	end
)

test(
	"付いてくる 4 人は、出す型のどれにも人物の動きがあり、単発の攻撃の動きで代える型が 1 つも無い（#207 の本人の試遊 2026-11-29）",
	function()
		local kaita: { [string]: any } = {}
		local model = {
			SetAttribute = function(_self: any, name: string, value: any)
				kaita[name] = value
			end,
		}
		local kazu = 0
		for characterId in YONIN do
			local entries = Tsuiju.kataListOf(characterId)
			expect(#entries).toBe(3)
			for _, entry in entries do
				kazu += 1
				local label = `{characterId} {entry.id}`
				expect({ label, Ugoki.kataMeiOf(characterId, entry.id) } :: { any }).toEqual(
					{ label, entry.id } :: { any }
				)
				-- サーバーが型の始めに書くのは、型の動きの名前（単発の攻撃の Kogeki ではない）
				expect(Ugoki.kataWo(model, characterId, entry.id, 30 + kazu)).toBe(true)
				expect(kaita).toEqual({ [Ugoki.MEI] = entry.id, [Ugoki.AT] = 30 + kazu })
				expect(entry.id ~= Ugoki.KOGEKI and entry.id ~= Ugoki.KAMAE).toBe(true)
				-- 公開済みのクリップ（既製の型のモーション）は引けない
				expect({ label, Motions.forKata(characterId, entry.id, "Bone") } :: { any }).toEqual(
					{ label, 0 } :: { any }
				)
			end
			-- 型を出さない設定のときに使う単発の攻撃と、構えは残っている
			expect(Ugoki.clipOf(characterId, Ugoki.KOGEKI) ~= nil).toBe(true)
			expect(Ugoki.clipOf(characterId, Ugoki.KAMAE) ~= nil).toBe(true)
		end
		expect(kazu).toBe(12)
	end
)

test(
	"付いてくる 4 人の攻撃の動きは、当たる時刻が KiruMa 秒後で、次の攻撃までに終わる",
	function()
		local kogeki = Config.Tsuiju.Kogeki
		local kazu = 0
		for _, teigi in (Dankai.get("Iga2Shin") :: Dankai.Teigi).tsuiju or {} do
			-- アトザ（2026-11-27）は人物ごとの攻撃の動きをまだ持たない
			if teigi.id == "Atoza" then
				expect(Ugoki.clipOf(teigi.id, Ugoki.KOGEKI)).toBe(nil)
				continue
			end
			kazu += 1
			local clip = Ugoki.clipOf(teigi.id, Ugoki.KOGEKI)
			if not clip then
				error(`{teigi.id} の攻撃の動きが無い`)
			end
			expect(clip.loop).toBe(false)
			expect(clip.utsu :: number).toBeNear(kogeki.KiruMa, 1e-6)
			expect(clip.length > kogeki.KiruMa).toBe(true)
			expect(clip.length < kogeki.Kankaku).toBe(true)
		end
		expect(kazu).toBe(4)
		-- 上忍の仮の役は攻撃の動きを持たない（型の動きだけ）
		for characterId in KARI.Yaku do
			expect(Ugoki.clipOf(characterId, Ugoki.KOGEKI)).toBe(nil)
		end
	end
)

test(
	"どの動きも、コマの数が長さとコマ数/秒に合い、回転は長さ 1、くり返す動きは頭と終わりが同じ姿",
	function()
		for name, hyo in Ugoki.HYO do
			for mei, clip in hyo do
				local label = `{name} {mei}`
				local kazu = Ugoki.komaKazuOf(clip)
				expect({ label, kazu }).toEqual({ label, math.floor(clip.length * clip.fps + 0.5) + 1 })
				expect({ label, #clip.koshi }).toEqual({ label, kazu * 3 })
				for index = 1, kazu do
					expect({ label, #clip.koma[index] }).toEqual({ label, Ugoki.KAITEN * 2 })
					local koma = Ugoki.komaOf(clip, index)
					expect(#koma).toBe(Ugoki.ATAI)
					for hone = 0, #Ugoki.BONES - 1 do
						local i = hone * 4
						local nagasa = math.sqrt(koma[i + 1] ^ 2 + koma[i + 2] ^ 2 + koma[i + 3] ^ 2 + koma[i + 4] ^ 2)
						if math.abs(nagasa - 1) > 0.005 then
							error(
								`{label} のコマ {index} の骨 {Ugoki.BONES[hone + 1]} の回転の長さが {nagasa}`
							)
						end
					end
				end
				if clip.loop then
					expect(clip.koma[1]).toBe(clip.koma[kazu])
				end
			end
		end
	end
)

test(
	"秒からコマの番号と混ぜる割合を出す。くり返さない動きは端で止まり、くり返す動きは折り返す",
	function()
		local clip = Ugoki.clipOf("KariRei", Ugoki.KOGEKI) :: Ugoki.Clip
		local kazu = Ugoki.komaKazuOf(clip)
		local mae, ato, wari = Ugoki.ichiOf(clip, 0)
		expect({ mae, ato, wari }).toEqual({ 1, 2, 0 })
		mae, ato, wari = Ugoki.ichiOf(clip, -1)
		expect({ mae, ato, wari }).toEqual({ 1, 2, 0 })
		mae, ato, wari = Ugoki.ichiOf(clip, 1.5 / clip.fps)
		expect({ mae, ato }).toEqual({ 2, 3 })
		expect(wari).toBeNear(0.5, 1e-6)
		mae, ato, wari = Ugoki.ichiOf(clip, clip.length)
		expect({ mae, ato, wari }).toEqual({ kazu, kazu, 0 })
		mae, ato, wari = Ugoki.ichiOf(clip, clip.length + 5)
		expect({ mae, ato, wari }).toEqual({ kazu, kazu, 0 })
		local kamae = Ugoki.clipOf("KariRei", Ugoki.KAMAE) :: Ugoki.Clip
		local a1, b1, w1 = Ugoki.ichiOf(kamae, 0.25)
		local a2, b2, w2 = Ugoki.ichiOf(kamae, 0.25 + kamae.length * 3)
		expect({ a1, b1 }).toEqual({ a2, b2 })
		expect(w1).toBeNear(w2, 1e-6)
	end
)

test("秒の姿は前後のコマの間で、コマの上ではそのコマと同じ。回転は長さ 1", function()
	local clip = Ugoki.clipOf("KariSakuya", "Nage") :: Ugoki.Clip
	local out: { number } = {}
	Ugoki.yomu(clip, 3 / clip.fps, out)
	local koma = Ugoki.komaOf(clip, 4)
	expect(#out).toBe(Ugoki.ATAI)
	for i = 1, Ugoki.ATAI do
		expect(out[i]).toBeNear(koma[i], 2e-3)
	end
	Ugoki.yomu(clip, 3.5 / clip.fps, out)
	local tsugi = Ugoki.komaOf(clip, 5)
	for i = Ugoki.KAITEN + 1, Ugoki.ATAI do
		expect(out[i]).toBeNear((koma[i] + tsugi[i]) / 2, 1e-6)
	end
	for hone = 0, #Ugoki.BONES - 1 do
		local i = hone * 4
		expect(math.sqrt(out[i + 1] ^ 2 + out[i + 2] ^ 2 + out[i + 3] ^ 2 + out[i + 4] ^ 2)).toBeNear(1, 1e-6)
	end
end)

test("動きの重みは IRI 秒で入り、終わりの DE 秒で抜け、範囲の外は 0", function()
	local clip = Ugoki.clipOf("KariGanzi", "Jutsu") :: Ugoki.Clip
	expect(Ugoki.omomiOf(clip, -0.01)).toBe(0)
	expect(Ugoki.omomiOf(clip, 0)).toBe(0)
	expect(Ugoki.omomiOf(clip, Ugoki.IRI / 2)).toBeNear(0.5, 1e-6)
	expect(Ugoki.omomiOf(clip, Ugoki.IRI)).toBe(1)
	-- 当たる時刻は重み 1（動きの打つ姿がそのまま見える）
	expect(Ugoki.omomiOf(clip, clip.utsu :: number)).toBe(1)
	expect(Ugoki.omomiOf(clip, clip.length - Ugoki.DE / 2)).toBeNear(0.5, 1e-6)
	expect(Ugoki.omomiOf(clip, clip.length)).toBe(0)
	expect(Ugoki.omomiOf(clip, clip.length + 0.01)).toBe(0)
	-- 攻撃の当たる時刻（0.3 秒）も重み 1
	local kogeki = Ugoki.clipOf("KariShion", Ugoki.KOGEKI) :: Ugoki.Clip
	expect(Ugoki.omomiOf(kogeki, kogeki.utsu :: number)).toBe(1)
end)

test("サーバーは動きのある型と攻撃だけ、名前と始めた時刻を個体に書く", function()
	local kaita: { [string]: any } = {}
	local model = {
		SetAttribute = function(_self: any, name: string, value: any)
			kaita[name] = value
		end,
	}
	expect(Ugoki.kataWo(model, "KariSakuya", "Kesagiri", 10)).toBe(false)
	expect(Ugoki.kataWo(model, "KariGanzi", "KariSakuyaNage", 10)).toBe(false)
	expect(Ugoki.kataWo(model, "ShikenJonin1", "KariSakuyaNage", 10)).toBe(false)
	expect(kaita).toEqual({})
	expect(Ugoki.kataWo(model, "KariSakuyaAto", "KariSakuyaKuchiyose", 12.5)).toBe(true)
	expect(kaita).toEqual({ [Ugoki.MEI] = "Kuchiyose", [Ugoki.AT] = 12.5 })
	Ugoki.kesu(model)
	expect(kaita[Ugoki.AT]).toBe(nil)
	expect(Ugoki.kogekiWo(model, "KariSakuya", 20)).toBe(false)
	expect(Ugoki.kogekiWo(model, "Jin", 20)).toBe(false)
	expect(kaita[Ugoki.AT]).toBe(nil)
	expect(Ugoki.kogekiWo(model, "KariAnne", 21)).toBe(true)
	expect(kaita).toEqual({ [Ugoki.MEI] = Ugoki.KOGEKI, [Ugoki.AT] = 21 })
end)

test(
	"令の型と攻撃は、当たる時刻を含む間だけ刃の軌跡を引く。構えと、武器に軌跡の無い人物の動きは引かない（#210）",
	function()
		for _, mei in { "ReiNagi", "ReiKaeshi", "ReiMawari", "Kogeki" } do
			local clip = Ugoki.clipOf("KariRei", mei) :: Ugoki.Clip
			local furi = clip.furi :: { number }
			expect(furi ~= nil).toBe(true)
			expect(furi[1] >= 0 and furi[2] <= clip.length and furi[1] < furi[2]).toBe(true)
			local utsu = clip.utsu :: number
			expect(Ugoki.furiChuka(clip, utsu)).toBe(true)
			expect(Ugoki.furiChuka(clip, furi[1] - 0.01)).toBe(false)
			expect(Ugoki.furiChuka(clip, furi[2] + 0.01)).toBe(false)
		end
		local kamae = Ugoki.clipOf("KariRei", Ugoki.KAMAE) :: Ugoki.Clip
		expect(kamae.furi).toBe(nil)
		expect(Ugoki.furiChuka(kamae, 0.1)).toBe(false)
		local aogi = Ugoki.clipOf("KariYui", "YuiAogi") :: Ugoki.Clip
		expect(aogi.furi).toBe(nil)
		expect(Ugoki.KISEKI.JUMYO > 0).toBe(true)
	end
)

test("紫苑の型は、当たる時刻を含む間だけ爪の軌跡を引く（#209）", function()
	for _, mei in { "ShionKaki", "ShionKaeshi", "ShionAzami", "Kogeki" } do
		local clip = Ugoki.clipOf("KariShion", mei) :: Ugoki.Clip
		local furi = clip.furi :: { number }
		expect(furi ~= nil).toBe(true)
		expect(furi[1] >= 0 and furi[2] <= clip.length and furi[1] < furi[2]).toBe(true)
		expect(Ugoki.furiChuka(clip, clip.utsu :: number)).toBe(true)
	end
	expect((Ugoki.clipOf("KariShion", Ugoki.KAMAE) :: Ugoki.Clip).furi).toBe(nil)
end)

test(
	"餡音の突きと払いは、当たる時刻を含む間だけ串の軌跡を引く。影縫い・構え・単発の攻撃は引かない（#207）",
	function()
		for _, mei in { "AnneTsuki", "AnneHarai" } do
			local clip = Ugoki.clipOf("KariAnne", mei) :: Ugoki.Clip
			local furi = clip.furi :: { number }
			expect(furi ~= nil).toBe(true)
			expect(furi[1] >= 0 and furi[2] <= clip.length and furi[1] < furi[2]).toBe(true)
			expect(Ugoki.furiChuka(clip, clip.utsu :: number)).toBe(true)
			expect(Ugoki.furiChuka(clip, furi[1] - 0.01)).toBe(false)
			expect(Ugoki.furiChuka(clip, furi[2] + 0.01)).toBe(false)
		end
		for _, mei in { "AnneKagenui", Ugoki.KOGEKI, Ugoki.KAMAE } do
			expect((Ugoki.clipOf("KariAnne", mei) :: Ugoki.Clip).furi).toBe(nil)
		end
	end
)

test(
	"串を担ぐ腕の骨は餡音の右腕だけ。ほかの人物は動いている間に構えの腕を書かない（#207）",
	function()
		local hone = Ugoki.katsuguOf("KariAnne") :: { [string]: boolean }
		local narabi: { string } = {}
		for name in hone do
			expect(table.find(Ugoki.BONES, name) ~= nil).toBe(true)
			table.insert(narabi, name)
		end
		table.sort(narabi)
		expect(narabi).toEqual({ "RightArm", "RightForeArm", "RightHand", "RightShoulder" })
		expect(Ugoki.clipOf("KariAnne", Ugoki.KAMAE) ~= nil).toBe(true)
		for _, id in { "KariRei", "KariYui", "KariShion", "KariSakuya", "KariKohaku", "KariGanzi", "Jin" } do
			expect(Ugoki.katsuguOf(id)).toBe(nil)
		end
	end
)

test(
	"影縫いの影の輪は、餡音のチャージの当たる時刻から短い間だけ出し、判定の半径まで広がって消える（#207）",
	function()
		local def = Ugoki.KAGE_WA
		local kagenui = Ugoki.clipOf("KariAnne", "AnneKagenui") :: Ugoki.Clip
		local utsu = kagenui.utsu :: number
		expect(Ugoki.kageWaNoToki("AnneKagenui", kagenui, utsu - 0.01)).toBe(false)
		expect(Ugoki.kageWaNoToki("AnneKagenui", kagenui, utsu)).toBe(true)
		expect(Ugoki.kageWaNoToki("AnneKagenui", kagenui, utsu + def.OSOSUGI)).toBe(true)
		expect(Ugoki.kageWaNoToki("AnneKagenui", kagenui, utsu + def.OSOSUGI + 0.01)).toBe(false)
		-- 輪を出す動きは影縫いだけ（突き・払い・ほかの人物のチャージでは出さない）
		for mei in def.DOSA do
			expect(mei).toBe("AnneKagenui")
		end
		local tsuki = Ugoki.clipOf("KariAnne", "AnneTsuki") :: Ugoki.Clip
		expect(Ugoki.kageWaNoToki("AnneTsuki", tsuki, tsuki.utsu :: number)).toBe(false)
		local mawari = Ugoki.clipOf("KariRei", "ReiMawari") :: Ugoki.Clip
		expect(Ugoki.kageWaNoToki("ReiMawari", mawari, mawari.utsu :: number)).toBe(false)
		-- 広がる先は型の判定の半径
		local shape = YONIN.KariAnne.AnneKagenui.Hits[1].Shape :: any
		expect(shape.Kind).toBe("Ring")
		expect(def.HANKEI).toBe(shape.Radius)
		-- 始めは足もとの小さい輪、外側は広がり続け、透明度は上がり続けて、JUMYO 秒で消える
		local soto0, uchi0, toumei0 = Ugoki.kageWaOf(0)
		expect(soto0).toBe(def.HANKEI0)
		expect(uchi0).toBe(math.max(def.HANKEI0 - def.HABA, 0))
		expect(toumei0).toBe(def.TOUMEI)
		local maeSoto, maeToumei = soto0 :: number, toumei0 :: number
		for i = 1, 11 do
			local soto, uchi, toumei = Ugoki.kageWaOf(def.JUMYO * i / 12)
			local s, u, t = soto :: number, uchi :: number, toumei :: number
			expect(s > maeSoto and s <= def.HANKEI).toBe(true)
			expect(t > maeToumei and t < 1).toBe(true)
			expect(u >= 0 and u < s).toBe(true)
			maeSoto, maeToumei = s, t
		end
		expect(maeSoto > def.HANKEI * 0.95).toBe(true)
		expect((Ugoki.kageWaOf(def.JUMYO))).toBe(nil)
		expect((Ugoki.kageWaOf(-0.01))).toBe(nil)
		expect(def.FUCHI >= 0 and def.FUCHI < def.HABA).toBe(true)
	end
)
