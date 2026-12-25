--!strict
-- 敵将の戦闘の補充兵を兵站の側から出す（#181 の PM判断 2026-11-01 17:04。本人の「敵の兵站側から補充されてほしい」。可逆の試験）。
-- Roblox の API は使わない。値は Config.luau の HeitanHoju 節、出す処理と窓口は GeninKotaiService。
--
-- 切り分け（GeninKotaiService の pickSpot・findSpot は、どの部隊でも部隊の位置の周りの全周から選ぶ）
-- - Sho: 敵将が率いる部隊の個体で、メンバーが SentoKyori の内にいる（戦闘中）。兵数より少なく出ていれば、撃破で空いた枠や増援の
--   合流で増えた兵がここから出る。将を見ていると部隊の周りは視界の中なので、視界の外の輪、つまりカメラの横と後ろに出ていた。
--   全周に見える主な経路で、ここを直す
-- - Zoen: 敵将へ走る増援の部隊の個体（既存の便）。部隊の位置は既に将の後方の道の上だが、輪と煙玉は部隊の周りの全周から選ぶので、
--   将の側やプレイヤーの目の前にも出ていた。来た側へ寄せる。便の数・間隔・速さ・合流は変えない
-- - 変えないもの: Tsujo（敵将の部隊でメンバーが離れている。通常の個体化）、Hoka（将を失った部隊など）、
--   Mikata（味方軍。拠点の守備だけは下の Shubi と同じ。#644）と、空待ちの煙玉（部隊が kemuriOf の Karamachi のとき。呼ぶ側が今までの全周のまま出す）
-- - Shubi（拠点の守備）は、部隊が拠点の範囲の中にいる間は、両軍とも拠点の中央と四隅から出す（#482 #631 #644。決まりは ShubiChuo.luau。候補 Chuo）。
--   範囲の外にいる間は今までの全周のまま
--
-- 候補を試す順（junOf）
-- - Ougi: 兵站の側の扇（OugiKakudo）の中の、部隊の周り（Near）と輪（Wide）
-- - Yoko: 扇の外側（OugiKakudo〜YokoKakudo）の輪。カメラが兵站の側を向くと扇は視界に入るので、歩いて近い画面の外から入る
-- - Michi: 兵站の道の上の、メンバー全員から PopDistance より遠い点（michiKoho）。視界の中でも遠ければ出してよい今の決まりで出す
-- - Kemuri: 増援の部隊だけ。今までの煙玉を扇の中から選ぶ
-- - Kawari: 代わり。全周の円の、視界の外で（遠ければ視界の中でも）メンバー全員から KawariMinKyori より離れた位置だけ。目の前に
--   出さず、数を記録に残す
-- どの候補も、視界（popSafe）と区画・地面・岩・道の障壁の確かめは今までと同じ。無ければ次の判断まで見送り、記録に数える
-- 兵数・枠・帳簿・個体の目標は変えない。増えるのは出す位置の選び方だけ
--
-- 向き
-- - 敵将の部隊は、増援を出すのと同じ将から本陣へ戻る道筋（Hoshin.zoenMichi。既存の兵站の道）の、MukiKyori 進んだ点への向き（mukiOf）。
--   将の後ろから来るプレイヤーでも、向きは道で決まる（プレイヤーの位置で向きを変えない）。道筋が無ければ（孤立など）向きは無く、Kawari だけ
-- - 増援の部隊は、次に向かう点の反対（来た側。ushiroOf）。止まっていて次の点が無ければ、将の反対

local Config = require("./Config")
local Gun = require("./Gun")

export type Params = Config.HeitanHojuSection

export type Point = { x: number, z: number }

-- 兵站の道（Hoshin.ZoenMichi と同じ形）。kyoten は道筋の終わりの拠点、points は将の位置から始まる点の並び
export type Michi = { kyoten: string, points: { Point } }

-- 個体の出どころの分類（冒頭の切り分け）
export type Bunrui = "Sho" | "Zoen" | "Tsujo" | "Shubi" | "Hoka" | "Mikata"

-- 出した位置を選んだ候補。Zenshu は今までの全周の決まりのまま、Chuo は拠点の中央と四隅（#482 #631。ShubiChuo）
export type Koho = "Ougi" | "Yoko" | "Michi" | "Kemuri" | "Kawari" | "Zenshu" | "Chuo"

-- 候補を試す1段。OugiNear は扇の中の部隊の周り、OugiWide は扇の中の輪
export type Dan = "OugiNear" | "OugiWide" | "Yoko" | "Michi" | "Kemuri" | "Kawari"

-- 将から見た出た位置の側。Heitan は兵站の側（扇の中）、Yoko は横、Hantai は反対
export type Gawa = "Heitan" | "Yoko" | "Hantai"

-- 角度の範囲。muki は中心の向き（ラジアン。x が cos、z が sin）。中心から naka〜soto ラジアン左右へ離れた範囲
export type Ougi = { muki: number, naka: number, soto: number }

export type BunruiInput = {
	gun: Gun.Gun,
	-- 率いる上忍。無ければ nil
	jonin: string?,
	-- 増援の部隊なら合流する上忍。増援でなければ nil
	zoen: string?,
	-- 拠点の守備の部隊か
	shubi: boolean,
	-- 部隊の位置から一番近いメンバーまでの距離。メンバーがいなければ nil
	kyori: number?,
}

-- 道の上の候補。michinori は将からの道のり
export type MichiKoho = { x: number, z: number, michinori: number }

-- 個体1体の記録（窓口の DumpHojuShutsugen）
export type Item = {
	-- 記録を始めてからの秒
	byo: number,
	butai: string,
	-- 敵将の ID。将がいなければ nil
	sho: string?,
	bunrui: Bunrui,
	-- 出した位置の種類（GeninKotaiService の SpotKind）
	kind: string,
	koho: Koho,
	-- 兵站の道の終わりの拠点。道が無ければ nil
	michi: string?,
	-- 道の上の候補の道のり（Michi のとき）
	michinori: number?,
	-- 将から見た出た位置の方位（北から時計回りの度）
	hoi: number?,
	-- 将から見た出た位置と、将の兵站の側の向きの差（0 が兵站の側、180 が反対。度）
	sa: number?,
	gawa: Gawa?,
	-- 部隊の位置からの距離
	kyori: number,
	-- 拠点の守備を出す場所から出した個体（候補 Chuo。#482 #631）の拠点 ID と、場所の番号（1 が中央、2〜5 が四隅）と、拠点の中央
	-- （目印の中心）からの距離
	kyoten: string?,
	basho: number?,
	chuoKyori: number?,
	-- 一番近いメンバーからの距離と、そのメンバーのカメラの向きとの差（0 が画面の中央、180 が真後ろ。度）
	playerKyori: number?,
	kamera: number?,
	-- 出したときに誰かの視界にかかっていたか
	mie: boolean,
	-- 体の参照（窓口で今の位置を読むのに使う。JSON には出さない）
	karada: any?,
}

export type Kiroku = {
	-- 分類ごとの、出した位置の種類・候補・側ごとの数
	kind: { [string]: { [string]: number } },
	koho: { [string]: { [string]: number } },
	gawa: { [string]: { [string]: number } },
	-- 分類ごとの、出す位置が無くて見送った数（判断ごとに足す）
	miokuri: { [string]: number },
	list: { Item },
}

local HeitanHoju = {}

local function paramsOf(params: Params?): Params
	return params or Config.HeitanHoju
end

local function distance(a: Point, b: Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	return math.sqrt(dx * dx + dz * dz)
end

-- 個体の出どころの分類（冒頭の切り分け）
function HeitanHoju.bunruiOf(input: BunruiInput, params: Params?): Bunrui
	if input.gun ~= "Tekigun" then
		return "Mikata"
	elseif input.zoen ~= nil then
		return "Zoen"
	elseif input.jonin ~= nil then
		local kyori = input.kyori
		return if kyori ~= nil and kyori <= paramsOf(params).SentoKyori then "Sho" else "Tsujo"
	elseif input.shubi then
		return "Shubi"
	end
	return "Hoka"
end

-- 候補を試す順（冒頭）。今までの全周のままの分類と、向きの無い増援の部隊は nil。向きの無い敵将の部隊は Kawari だけ
function HeitanHoju.junOf(bunrui: Bunrui, muki: number?): { Dan }?
	if bunrui == "Sho" then
		return if muki ~= nil then { "OugiNear", "OugiWide", "Yoko", "Michi", "Kawari" } else { "Kawari" }
	elseif bunrui == "Zoen" and muki ~= nil then
		return { "OugiNear", "OugiWide", "Kemuri", "Kawari" }
	end
	return nil
end

-- 点の並び points を kyori 進んだ点。並びより長ければ nil
function HeitanHoju.tenOf(points: { Point }, kyori: number): Point?
	local remaining = math.max(kyori, 0)
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local length = distance(a, b)
		if length >= remaining then
			local t = if length > 0 then remaining / length else 0
			return { x = a.x + (b.x - a.x) * t, z = a.z + (b.z - a.z) * t }
		end
		remaining -= length
	end
	return nil
end

-- 点 a から点 b への向き（ラジアン。x が cos、z が sin）。同じ点（1 スタッドの内）なら nil
local function mukiBetween(a: Point, b: Point): number?
	if distance(a, b) < 1 then
		return nil
	end
	return math.atan2(b.z - a.z, b.x - a.x)
end

-- 兵站の道 points（最初が将の位置）の、MukiKyori 進んだ点への向き。道が短ければ道の終わりへの向き。道が無ければ nil
function HeitanHoju.mukiOf(points: { Point }, params: Params?): number?
	if #points < 2 then
		return nil
	end
	return mukiBetween(points[1], HeitanHoju.tenOf(points, paramsOf(params).MukiKyori) or points[#points])
end

-- 増援の部隊の来た側の向き。次に向かう点 mae の反対、mae が無ければ（近ければ）将 sho の反対。どちらも無ければ nil
function HeitanHoju.ushiroOf(position: Point, mae: Point?, sho: Point?): number?
	local muki = if mae then mukiBetween(mae, position) else nil
	if muki == nil and sho then
		muki = mukiBetween(sho, position)
	end
	return muki
end

-- 中心の向き muki（ラジアン）から左右へ naka〜soto 度の範囲
function HeitanHoju.ougiOf(muki: number, naka: number, soto: number): Ougi
	return { muki = muki, naka = math.rad(naka), soto = math.rad(soto) }
end

-- 範囲 ougi の中の向き（ラジアン）。u は中心からの離れ方、v は左右を決める 0〜1 の数
function HeitanHoju.kakudoOf(ougi: Ougi, u: number, v: number): number
	local hanare = ougi.naka + (ougi.soto - ougi.naka) * math.clamp(u, 0, 1)
	return ougi.muki + (if v < 0.5 then hanare else -hanare)
end

-- 2つの向き（ラジアン）の差（度。0〜180）
function HeitanHoju.saOf(a: number, b: number): number
	local sa = math.abs(a - b) % (2 * math.pi)
	if sa > math.pi then
		sa = 2 * math.pi - sa
	end
	return math.deg(sa)
end

-- 将から見た出た位置の側（差 sa は saOf の度）
function HeitanHoju.gawaOf(sa: number, params: Params?): Gawa
	local p = paramsOf(params)
	if sa <= p.OugiKakudo then
		return "Heitan"
	elseif sa <= p.YokoKakudo then
		return "Yoko"
	end
	return "Hantai"
end

-- 方位（北から時計回りの度。z は南が +）
function HeitanHoju.hoiOf(from: Point, to: Point): number
	return math.deg(math.atan2(to.x - from.x, from.z - to.z)) % 360
end

-- 兵站の道の上の候補（MichiMin から MichiMax まで MichiKizami ごと。近い順）。道のりがまっすぐの距離の MichiMagari 倍より長い点は
-- 含めない（個体は部隊へまっすぐ歩くので、曲がった道の先に出すと崖や壁で詰まる）
function HeitanHoju.michiKoho(points: { Point }, params: Params?): { MichiKoho }
	local p = paramsOf(params)
	local result: { MichiKoho } = {}
	if #points < 2 or p.MichiKizami <= 0 then
		return result
	end
	local michinori = p.MichiMin
	while michinori <= p.MichiMax do
		local ten = HeitanHoju.tenOf(points, michinori)
		if not ten then
			break
		end
		if michinori <= distance(points[1], ten) * p.MichiMagari then
			table.insert(result, { x = ten.x, z = ten.z, michinori = michinori })
		end
		michinori += p.MichiKizami
	end
	return result
end

function HeitanHoju.newKiroku(): Kiroku
	return { kind = {}, koho = {}, gawa = {}, miokuri = {}, list = {} }
end

local function kazoeru(table_: { [string]: { [string]: number } }, bunrui: string, key: string)
	local row = table_[bunrui]
	if not row then
		row = {}
		table_[bunrui] = row
	end
	row[key] = (row[key] or 0) + 1
end

-- 個体1体を数える（list は KirokuMax 件まで。古いものから消す。数は消さない）。味方軍は数えるだけで list に入れない
function HeitanHoju.tsuika(kiroku: Kiroku, item: Item, params: Params?)
	kazoeru(kiroku.kind, item.bunrui, item.kind)
	kazoeru(kiroku.koho, item.bunrui, item.koho)
	local gawa = item.gawa
	if gawa then
		kazoeru(kiroku.gawa, item.bunrui, gawa)
	end
	if item.bunrui == "Mikata" then
		return
	end
	table.insert(kiroku.list, item)
	if #kiroku.list > paramsOf(params).KirokuMax then
		table.remove(kiroku.list, 1)
	end
end

-- 出す位置が無くて見送った数を足す
function HeitanHoju.miokuru(kiroku: Kiroku, bunrui: Bunrui, amount: number)
	if amount > 0 then
		kiroku.miokuri[bunrui] = (kiroku.miokuri[bunrui] or 0) + amount
	end
end

return HeitanHoju
