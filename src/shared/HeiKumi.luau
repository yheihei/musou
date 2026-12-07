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

local Config = require("./Config")
local HeiKumiTeppo = require("./HeiKumiTeppo")
local Motions = require("./Motions")
local Ugoki = require("./Ugoki")

export type Params = Config.TobidoguKumi

-- 隊の合図。kumi は組の ID、jotai は隊の様子（Tobidogu.luau の Machi・Nerai・Komenaoshi と、TobidoguService の Midare）、
-- hajime は今の様子が始まった時刻、made は終わる時刻（どちらも workspace:GetServerTimeNow の秒。待つ・乱れの made は使わない）
export type Aizu = { kumi: string, jotai: string, hajime: number, made: number }

local HeiKumi = {}

-- 隊の合図を書く Attribute の名前（ReplicatedStorage の Tobidogu.FOLDER の Folder）と、持ち場で構えている体に書く
-- Attribute の名前（値は部隊 ID）
HeiKumi.ATTRIBUTE = "HeiKumi"
HeiKumi.KOTAI_ATTRIBUTE = "HeiKumiButai"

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
