--!strict
-- 兵の組（#403。鉄砲の組）。下忍の共通のモーション（Motions.Genin。#88）の横に足す、部隊の下忍の個体のモーションの組。
-- 飛び道具の欄のある部隊（Haichi.luau の tobidogu。#402）の個体は、撃てる間、持ち場で構える・狙う・撃つ・込め直す、を
-- 隊の撃ち方の周期（Tobidogu.luau の Machi・Nerai・Komenaoshi）に合わせてくり返す。ここは、隊の合図の読み書きと、
-- 合図と時刻から今の姿を決める計算だけを持つ。Roblox の API は使わない。数値は Config.luau の Tobidogu 節の Kumi。
--
-- - どの組を使うかは部隊のデータで選ぶ: 部隊の飛び道具の種類の行（Config.luau の Tobidogu 節の Shurui）の Kumi。行に Kumi の
--   無い種類と、飛び道具の欄の無い部隊（伊賀1〜3 の下人）は、今までどおり下忍の共通のモーションだけで動く。ステージ ID では分けない
-- - 合図は 1 隊に 1 つ。サーバー（TobidoguService）が、個体を出している隊の分を ReplicatedStorage.Tobidogu の Attribute
--   （ATTRIBUTE）に 1 つの文字列で書く（組・様子・今の様子が始まった時刻・終わる時刻。時刻は workspace:GetServerTimeNow の秒。
--   新しい Remote は足さない）。体には「どの隊の個体として持ち場で構えているか」だけを書く（KOTAI_ATTRIBUTE。EnemyService）
-- - 姿（sugataOf）: 待つ・乱れは構え（Kamae）、狙うは狙う姿（Nerai。終わりの姿で止まる）、込め直しは始めの撃つ姿（Utsu）の
--   後に込め直し（Komenaoshi）。込め直しは、様子の残りの秒に合わせて伸び縮みさせる（込め直しの倍率が変わっても終わりがそろう）。
--   狙う様子の終わる時刻（= 撃つ時刻。射線の帯の utsuAt と同じ）を過ぎたら、次の合図を待たずに撃つ姿を始める（帯が光るのと同じ時）。
--   撃たずにやめた時（乱れ・雨）は、終わる時刻の前に合図が替わるので、撃つ姿は出ない
-- - 姿の中身は 2 通り。公開済みのアニメーション ID（Motions.luau の HeiKumi。0 でなければそのクリップを流す）か、公開なしの
--   骨の表（HeiKumi<組>.luau。kensho/meshy-rig/tools/ugoki/hito_clips.py の生成物。形と読み方は Ugoki.luau）。
--   今は全部 0 で骨の表（Meshy のクリップが取れたら Motions.HeiKumi に ID を書くだけで差し替わる）。流すのはクライアントの
--   HeiKumiController
-- - 持ち物（鉄砲）は BUKI の武器のモデル（assets/weapons。握りは Buki.luau の boneMigi）。組の姿の間だけクライアントが右手に
--   持たせ、下忍の刀は隠す。雨で撃てなくなると体の印が消え、刀に持ち替えて今までどおり斬りに来る
-- - 銃口の火（#425。Config.luau の Tobidogu 節の Kumi の Hi に行のある組だけ）: 隊の合図の撃つ時刻（utsuAtOf。狙う様子の終わる時刻 =
--   込め直しの始まり）に、1 隊の 1 回の斉射で 1 度だけ、印のある体のうちカメラに近い Max 体まで（hiErabu）の持ち物の銃口
--   （武器のモデルの Attachment。名前は JUKO）に、Byo 秒だけ光る部品を端末が出す（hiHantei・hiToumei。描くのは HeiKumiController）。
--   撃たずにやめた時（乱れ・雨）は撃つ時刻の前に合図が替わるので出ない。煙と音は今までどおりサーバーが 1 隊に 1 つ
-- - 並びの席をもらえずに後ろで待つ体（#425。体の Attribute の MACHI_ATTRIBUTE。EnemyService）は、持ち物を持ったまま
--   姿を書かず（kamaeruKa）、銃口の火にも選ばない
-- - 立つ場所の並べ方（#425。横 2 列）は HeiKumiNarabi.luau

local Config = require("./Config")
local HeiKumiTeppo = require("./HeiKumiTeppo")
local Motions = require("./Motions")
local Ugoki = require("./Ugoki")

export type Params = Config.TobidoguKumi
export type HiParams = Config.TobidoguKumiHi

-- 隊の合図。kumi は組の ID、jotai は隊の様子（Tobidogu.luau の Machi・Nerai・Komenaoshi と、TobidoguService の Midare）、
-- hajime は今の様子が始まった時刻、made は終わる時刻（どちらも workspace:GetServerTimeNow の秒。待つ・乱れの made は使わない）
export type Aizu = { kumi: string, jotai: string, hajime: number, made: number }

local HeiKumi = {}

-- 隊の合図を書く Attribute の名前（ReplicatedStorage の Tobidogu.FOLDER の Folder）と、持ち場で構えている体に書く
-- Attribute の名前（値は部隊 ID）
HeiKumi.ATTRIBUTE = "HeiKumi"
HeiKumi.KOTAI_ATTRIBUTE = "HeiKumiButai"
-- 印のある体のうち、並びの席をもらえずに後ろで待っている体に書く Attribute の名前（#425。値は true、待っていなければ無い）
HeiKumi.MACHI_ATTRIBUTE = "HeiKumiMachi"

-- 持ち物の武器のモデルの、銃口の Attachment の名前（#425。筒の先に置き、-Z が筒の向き。無いモデルには火を出さない）
HeiKumi.JUKO = "Juko"

-- 姿の名前（Motions.HeiKumi の項目・骨の表の動きの名前と同じ）
HeiKumi.KAMAE = "Kamae"
HeiKumi.NERAI = "Nerai"
HeiKumi.UTSU = "Utsu"
HeiKumi.KOMENAOSHI = "Komenaoshi"
HeiKumi.SUGATA = { HeiKumi.KAMAE, HeiKumi.NERAI, HeiKumi.UTSU, HeiKumi.KOMENAOSHI }

-- 組ごとの骨の表（公開なしの仮の動き）
HeiKumi.HYO = {
	Teppo = HeiKumiTeppo,
} :: { [string]: { [string]: Ugoki.Clip } }

-- 組ごとの持ち物（Buki.luau の武器のモデルの ID）。組の姿の間だけ右手に持たせる
HeiKumi.BUKI = {
	Teppo = "Teppo",
} :: { [string]: string }

-- 合図の文字列に書ける様子
local JOTAI: { [string]: boolean } = { Machi = true, Nerai = true, Komenaoshi = true, Midare = true }

local function paramsOf(params: Params?): Params
	return params or Config.Tobidogu.Kumi
end

-- 組 kumi があるか（Motions.HeiKumi に項目の表がある）
function HeiKumi.aruKa(kumi: unknown): boolean
	return type(kumi) == "string" and Motions.HeiKumi[kumi] ~= nil
end

-- 組 kumi の姿 sugata の公開済みのアニメーション ID。0 なら骨の表を流す（Motions.luau の HeiKumi の 1 か所で選ぶ）
function HeiKumi.idOf(kumi: string, sugata: string): number
	local hyo = Motions.HeiKumi[kumi]
	return if hyo then hyo[sugata] or 0 else 0
end

-- 組 kumi の姿 sugata の骨の表。無ければ nil
function HeiKumi.clipOf(kumi: string, sugata: string): Ugoki.Clip?
	local hyo = HeiKumi.HYO[kumi]
	return if hyo then hyo[sugata] else nil
end

-- 組 kumi の姿 sugata の骨の表の長さ（秒）。無ければ 0
function HeiKumi.nagasaOf(kumi: string, sugata: string): number
	local clip = HeiKumi.clipOf(kumi, sugata)
	return if clip then clip.length else 0
end

-- 組 kumi の持ち物の武器の ID。無ければ nil
function HeiKumi.bukiOf(kumi: string): string?
	return HeiKumi.BUKI[kumi]
end

-- 合図 aizu と今の時刻 now（サーバーの時刻）から、今の姿の名前と、姿の中の秒。utsuNagasa・komeNagasa は撃つ姿と込め直しの
-- 姿の長さ（秒。骨の表かクリップの長さ）。構えはくり返すので、秒は時刻そのまま（長さで折り返して使う）
function HeiKumi.sugataOf(aizu: Aizu, now: number, utsuNagasa: number, komeNagasa: number): (string, number)
	local utsu = math.max(utsuNagasa, 0)
	if aizu.jotai == "Nerai" then
		if now < aizu.made then
			return HeiKumi.NERAI, math.max(now - aizu.hajime, 0)
		end
		-- 撃つ時刻を過ぎた: 次の合図（込め直し）を待たずに撃つ姿を始める。撃つ姿が終わっても合図が来なければ構えへ
		local sugita = now - aizu.made
		if sugita < utsu then
			return HeiKumi.UTSU, sugita
		end
		return HeiKumi.KAMAE, now
	end
	if aizu.jotai == "Komenaoshi" then
		local t = math.max(now - aizu.hajime, 0)
		if t < utsu then
			return HeiKumi.UTSU, t
		end
		-- 撃つ姿の後の残りを、込め直しの姿の長さに合わせて伸び縮みさせる。残りが無ければ構え
		local nokori = aizu.made - aizu.hajime - utsu
		if nokori <= 0 or komeNagasa <= 0 then
			return HeiKumi.KAMAE, now
		end
		return HeiKumi.KOMENAOSHI, math.clamp((t - utsu) / nokori, 0, 1) * komeNagasa
	end
	return HeiKumi.KAMAE, now
end

-- 姿 sugata へ、前の姿から重ねて移る秒。撃つ姿は跳ねを薄めないよう短い
function HeiKumi.utsuriOf(sugata: string, params: Params?): number
	local p = paramsOf(params)
	return if sugata == HeiKumi.UTSU then p.UtsuUtsuri else p.Utsuri
end

-- 前の姿から移り始めて keika 秒の、新しい姿の重み（0〜1）。移る秒が 0 以下ならすぐ 1
function HeiKumi.utsuriOmomi(keika: number, byo: number): number
	if byo <= 0 then
		return 1
	end
	return math.clamp(keika / byo, 0, 1)
end

-- 体に組の姿（構え・狙う・撃つ・込め直し）を書くか（#425 の PM判断 2026-12-09 13:09）。体の印 butai（部隊 ID）があり、
-- 並びの席をもらえずに後ろで待つ体（machi。HeiKumi.MACHI_ATTRIBUTE）でない時だけ。待つ体は持ち物を持ったまま下忍の待機と
-- 走りのままで、銃口の火の候補にも入らない（火は席の体から）
function HeiKumi.kamaeruKa(butai: unknown, machi: unknown): boolean
	return type(butai) == "string" and machi ~= true
end

-- 組 kumi の銃口の火の行（#425）。組が無い・行が無ければ nil（出さない）。params は Tobidogu 節の Kumi（省くと Config.luau の値）
function HeiKumi.hiOf(kumi: unknown, params: Params?): HiParams?
	if type(kumi) ~= "string" then
		return nil
	end
	local hyo = paramsOf(params).Hi
	return if hyo then hyo[kumi] else nil
end

-- 合図 aizu の撃つ時刻（サーバーの時刻）。狙う様子は終わる時刻、込め直しは始まった時刻（同じ斉射は同じ時刻）。待つ・乱れは nil
function HeiKumi.utsuAtOf(aizu: Aizu): number?
	if aizu.jotai == "Nerai" then
		return aizu.made
	elseif aizu.jotai == "Komenaoshi" then
		return aizu.hajime
	end
	return nil
end

-- 撃つ時刻 utsuAt の斉射に、今 now（サーバーの時刻）銃口の火を出すか。sumi はその隊で最後に済ませた斉射の撃つ時刻（まだ無ければ
-- nil）、okure は遅れを許す秒。返すのは「この斉射を済ませたと覚えるか」と「火を出すか」。
-- 撃つ時刻の前と、済ませた斉射（撃つ時刻が sumi から okure の内。狙う → 込め直しで合図が替わっても同じ斉射）は、どちらも false。
-- 撃つ時刻を okure より過ぎてから知った斉射（途中参加・読み込みの遅れ）は、覚えるだけで出さない
function HeiKumi.hiHantei(utsuAt: number?, now: number, sumi: number?, okure: number): (boolean, boolean)
	if not utsuAt or utsuAt ~= utsuAt or now < utsuAt then
		return false, false
	end
	local yurumi = math.max(okure, 0)
	if sumi and math.abs(utsuAt - sumi) <= yurumi then
		return false, false
	end
	return true, now - utsuAt <= yurumi
end

-- 1 回の斉射で銃口の火を出す体。kyori は候補の体ごとのカメラからの距離、max は上限。近い順に max 体までの、候補の番号
-- （kyori の添字。近い順。同じ距離は番号の小さい順）。数でない距離の候補は選ばない
function HeiKumi.hiErabu(kyori: { number }, max: number): { number }
	local jun: { number } = {}
	for index, value in kyori do
		if value == value then
			table.insert(jun, index)
		end
	end
	table.sort(jun, function(a: number, b: number): boolean
		if kyori[a] ~= kyori[b] then
			return kyori[a] < kyori[b]
		end
		return a < b
	end)
	local kazu = math.max(math.floor(max), 0)
	for index = #jun, kazu + 1, -1 do
		jun[index] = nil
	end
	return jun
end

-- 銃口の火が出てから keika 秒の透明度。出た瞬間の toumei から byo 秒で 1（見えない）へ。byo を過ぎたら 1
function HeiKumi.hiToumei(keika: number, byo: number, toumei: number): number
	if byo <= 0 or keika >= byo then
		return 1
	end
	local wari = math.clamp(keika / byo, 0, 1)
	return math.clamp(toumei + (1 - toumei) * wari, 0, 1)
end

-- クライアントへ知らせる文字列。ban は書き換えるたびに増やす番号、aizu は部隊 ID → 合図。部隊 ID の順に並べる
-- （同じ中身なら同じ文字列）。部隊 ID・組に区切りの文字（, ; |）を含むものは書かない
function HeiKumi.aizuTextOf(ban: number, aizu: { [string]: Aizu }): string
	local ids: { string } = {}
	for id, item in aizu do
		if
			not string.find(id, "[,;|]")
			and not string.find(item.kumi, "[,;|]")
			and JOTAI[item.jotai]
			and item.hajime == item.hajime
			and item.made == item.made
		then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	local kumi: { string } = {}
	for index, id in ids do
		local item = aizu[id]
		kumi[index] = string.format("%s,%s,%s,%.2f,%.2f", id, item.kumi, item.jotai, item.hajime, item.made)
	end
	return string.format("%d|%s", ban, table.concat(kumi, ";"))
end

-- aizuTextOf の文字列から、部隊 ID → 合図を読む。読めない組は飛ばす。文字列でなければ空
function HeiKumi.aizuOf(text: unknown): { [string]: Aizu }
	local result: { [string]: Aizu } = {}
	if type(text) ~= "string" then
		return result
	end
	local nakami = string.match(text, "^%d+|(.*)$")
	if not nakami then
		return result
	end
	for kumi in string.gmatch(nakami, "[^;]+") do
		local id, mei, jotai, hajime, made = string.match(kumi, "^([^,]+),([^,]+),([^,]+),([^,]+),([^,]+)$")
		local h, m = tonumber(hajime), tonumber(made)
		if id and mei and jotai and JOTAI[jotai] and h and m and h == h and m == m then
			result[id] = { kumi = mei, jotai = jotai, hajime = h, made = m }
		end
	end
	return result
end

return HeiKumi
