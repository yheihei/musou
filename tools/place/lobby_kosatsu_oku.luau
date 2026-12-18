--!strict
-- ロビーの高札（#277・#335）を、出陣の庭（募集エリア）の奥に 3 枚並べる道具（#422）。
-- ゲームには入らない（Rojo の同期の外）。中身をそのまま流して使う。Lune の検査（lobby_kosatsu_oku.spec.luau）からも読む。
--
-- 並び（出る位置 SpawnLocation の中心を (0, 0)、前を −Z、右を +X。地面の高さは SpawnLocation の下の面）
-- - 出陣の庭は出る位置の正面に横一列（lobby_teien.luau の BOSHU_AREA。列の z と間隔は下の NIWA と同じ値で、検査が照らす）
-- - 高札はその奥の z = OKU.z に、庭と平行に、絵の面を出る位置（+Z）へ向けて並べる。どれも絵 2 枚（幅 = 高さ × 2）:
--   Kosatsu（操作。Hidari・Migi）、Kosatsu2（チャージ攻撃の C1・C4 と C2・C5。E1・E2）、Kosatsu3（C3・C6 と守り。E3・E4）。
--   2026-12-08 09:10 の PM判断で、絵 4 枚の 2 枚目（幅 64）を絵 2 枚ずつに分けた。絵（ImageLabel と日本語の絵の ID）は
--   プレースにある物をそのまま分けて載せる（この道具は絵の ID を持たない）。英語の絵はクライアントが絵の名前で替える
--   （#394。src/shared/KosatsuE.luau は高札の名前と枚数を持たない）
-- - 庭の真ん中には金色の光の柱（太さ 4・高さ 40）と札「出陣」が立つ（#368）。柱はカメラへ向く帯（Beam の FaceCamera。
--   src/client/HikariHashira.luau）なので、見る位置から柱の軸までの水平の距離を d として、軸の左右に atan(2 / d) ずつの幅に
--   見える。板の面では、正面の柱より斜めの柱のほうが広い（出た直後で、真ん中は左右に 3.40、左右の柱は内へ 3.98・外へ 4.28。
--   docs/shots/422/2026-12-08-fuda-ipad-en.jpg の柱の幅が真ん中 68 px・左右 80〜85 px で、この式と合う。前の版は軸に垂直な
--   幅 4 の箱として計算していて、左右の柱を内へ 0.6 狭く見積もっていた）
-- - 出た直後のカメラ（CAMERA）から見て、Kosatsu は左の柱と真ん中の柱の間、Kosatsu2 は真ん中の柱と右の柱の間、Kosatsu3 は
--   右の柱の外に置く。柱と柱の間は板の面で 30.0（= 0.550 ×（カメラから板の面まで））しか無いので、間に置く板は、絵の
--   「字と絵の範囲」（下の表の naka）を柱の縁と縁の真ん中に合わせる。外に置く板は、札の枠（waku）を柱の縁から OKU.soto 離す
-- - 絵の中身の端（1024 px の絵の左右の端からの px。2026-12-08 に assets/kosatsu の道具で作った絵を背景と比べて測った。ja・en で同じ）:
--   Kosatsu は行の帯まで 80・79（字は 92。kosatsu.py の SOTO と OBI_HAMIDASHI）。Kosatsu2 の左は札の枠まで 98、右（切った側）は
--   札の枠まで 25・字まで 100（式「C(n+1)」の右の端が 1947。kosatsu2.py の FUDA_X の 2 列目の右が 2020）。Kosatsu3 の左（切った側）は
--   札の枠まで 26・字まで 31、右は 103。切った側は余白が 0.4 スタッドしか無く、札の枠まで入れた幅 30.08 は柱の間 30.04 に
--   入らない。Kosatsu2 は字を両側とも柱の縁から 0.56 離し、右の柱の光が C2・C5 の札の右の縁（字の無い所と枠線）に 0.61 掛かる
-- - 板の面を奥へ下げると柱の間が広がるが、表門の二階の屋根の先（lobby_teien.luau の YaneMae。箱の手前の端 z −44.15）に笠木
--   （奥行き 3）が当たるので、z −42.6 まで（lobby_teien の検査 overlap）。札の枠まで柱から 0.5 離すには z −44.4 が要り、
--   表門と北の塀をもう 2 奥へ下げる（lobby_teien.luau の MON_OKU 6 → 8 と HEI.z0。庭を置き直す）か、切った側に余白のある絵を
--   作り直す。どちらも PM が決める
-- - となりの板との間は 4.86 と 7.35。笠木（板より左右に KASAGI_DERU）と屋根（YANE_DERU）は、となりと当たらない長さにした
--   （前は 3 と 2）
-- - ここまでの計算は、体が出る位置の真ん中（x 0）に立ち、カメラが真後ろにある時のもの。体が左右に d ずれると、板の面の
--   柱の線は逆へ 0.70 × d 動くので、字に掛からないのは左右 0.35 まで（MODE check の「sideways」の行）。#422 の画 3 枚
--   （docs/shots/422/2026-12-08-fuda-*.jpg）では、真ん中の柱が画面の真ん中から PC で +56 px・iPad で −41 px・スマホ横で −28 px
--   ずれていて、体は出る位置（12 × 12）の真ん中から左へ 2.9・右へ 2.7・右へ 4.4 に立っていた（左右の柱は真ん中の柱に対して
--   対称なので、向きでなく位置のずれ）。出るたびに立つ所が変わるなら、板の置き方だけでは「出た直後に柱が字に掛からない」を
--   毎回は満たせない（出る位置を小さくする・出た体を真ん中へ置く、は PM が決める）
-- - 庭の手前に立つと自分の庭の柱は消える（Config の Boshu 節の ChikaKyori）
-- - 板は地面から OKU.shita 持ち上げる（庭の幟・陣幕・立っている人の頭・札「出陣」ごしに見える高さ）。柱は地面まで延ばす
-- - 庭の奥の縁と板の間（z −27〜OKU.z）は、近くで読む場所。右の外の Kosatsu3 は、出た直後の画面には一部しか入らない
--   （MODE check の「screen」の行。iPad で板の幅の 30%、16:9 で 68%、スマホ横で 85%）
--
-- 動かし方
-- - 高札の Model の部品（Ita・HashiraHidari・HashiraMigi・Kasagi・Yane・Nuki）の CFrame と Size を書く。板の SurfaceGui「E」の
--   ImageLabel の Image（絵の ID）には触れない。分ける時だけ、Kosatsu2 の写しを Kosatsu3 にして、絵を 2 枚ずつに分け、
--   ImageLabel の Size・Position を板の半分ずつにする（Kosatsu の ImageLabel には触れない）
-- - 高札の Model には Attribute の OkuHan（この道具の版）を書く。KosatsuController（画面の側）と lobby_teien.luau は、この
--   Attribute で「置いた高札」を見分ける
--
-- 使い方（出る位置が回っていれば、先に lobby_deru_muki.luau の MODE "modosu"。庭を置き直すなら、この道具の後に lobby_teien.luau）
-- - MODE "pad": 操作の高札（Kosatsu の Hidari・Migi）を図解（Pad1・Pad2）とキーボードの板（KosatsuKb）に分け（Kosatsu の写しを
--   ServerStorage.LobbyKosatsuHokan.<時刻> へ控える）、続けて place と同じく 4 枚を置く。1 回だけ（KosatsuKb があれば止まる）
-- - MODE "check": 何も変えない。板の中心と幅、柱の縁から字までの余り、札の枠への掛かり、画面に入る幅を返す
-- - MODE "place": 分ける前（Kosatsu と絵 4 枚の Kosatsu2）なら、2 枚の写しを ServerStorage.LobbyKosatsuHokan.<時刻> へ控えてから
--   （消さない）分けて置く。分けた後（3 枚）なら、3 枚を控えてから分けた切り口に木枠を足し、OKU の場所に置く
-- - MODE "remove": 今の 3 枚を ServerStorage.LobbyKosatsuHokan.<時刻> へ移し（消さない）、分ける前の控え（いちばん新しい回）の
--   写しをロビーへ戻す。出陣の庭の奥へ下げる前（#422 の前）の高札は ServerStorage.LobbyNiwaHokan に残っている
-- - 保存せずに試すとき: TAMESHI を true にし、テストプレイのサーバーで流す（止めれば戻る）
-- - 絵 4 枚の 2 枚目を立て直す lobby_kosatsu2.luau は、分けた後は止まる（先にこの道具の MODE "remove"）
-- - 返す文字と Attribute の値は ASCII だけ（execute_luau の返り値に日本語を入れると時間切れになることがある）

-- 流す人が変える値
local MODE: "check" | "place" | "remove" | "pad" = "check"
-- テストプレイのサーバーで保存せずに試すときだけ true にする（編集中に true のままだと止まる）
local TAMESHI = false

-- Lune の検査から読むときは game が無いので、Roblox の型と Instance を @lune/roblox から借りる
local roblox = if game == nil then (require :: any)("@lune/roblox") else nil
local Instance = if roblox then roblox.Instance else Instance
local Vector3 = if roblox then roblox.Vector3 else Vector3
local CFrame = if roblox then roblox.CFrame else CFrame
local UDim2 = if roblox then roblox.UDim2 else UDim2

local LobbyKosatsuOku = {}

-- 高札の場所（流す人が直してよい値。出る位置から）
LobbyKosatsuOku.OKU = {
	z = -42.5, -- 板の面の z（前が −。奥ほど柱の間が広がる。表門の二階の屋根の先に笠木が当たらないのは −42.6 まで）
	shita = 7, -- 板の下の端の、地面からの高さ
	takasa = 0, -- 板の高さ。0 なら今のまま（16）。幅はその 2 倍
	soto = 0.5, -- 柱の外に置く板の、札の枠から柱の縁までの間
}
-- 出陣の庭の列: 中心の z と、となりの庭との中心の間（lobby_teien.luau の BOSHU_AREA と同じ値にする）
LobbyKosatsuOku.NIWA = { z = -20, aida = 22 }
-- 出た直後のカメラ（Roblox 標準。体から 12.5、miorosu 度見下ろす）: 体の後ろへの水平の離れと、地面からの高さ。
-- 縦の画角は gakaku 度なので、水平から上は ue 度まで写る（docs/shots/368/2026-12-06-deta-pc.jpg と合う）
LobbyKosatsuOku.CAMERA = { ushiro = 12.1, takasa = 8.7, ue = 20, miorosu = 15, gakaku = 70 }
-- 画面の大きさ（端末の模擬の表示域の px。#422 の確認で使った 3 つ）
LobbyKosatsuOku.GAMEN = { { "ipad", 1179, 819 }, { "pc", 1365, 768 }, { "iphone_14", 749, 388 } }
-- 庭の手前（庭の手前の縁から TEMAE 手前）に立った時も見る
LobbyKosatsuOku.TEMAE = 1
-- 光の柱の太さと、体がこの距離より近いと柱が消える距離（Config の Boshu 節の Hikari の Futosa・ChikaKyori）。
-- 札（BillboardGui。8 × 3、目印の 7 上。BoshuService）の幅と、地面からの下の端・上の端
LobbyKosatsuOku.HASHIRA_FUTOSA = 4
LobbyKosatsuOku.CHIKA = 10
LobbyKosatsuOku.FUDA = { haba = 8, shita = 5.6, ue = 8.6 }
LobbyKosatsuOku.BOSHU_HEN = 14

LobbyKosatsuOku.PLACE_ID = 115094692564083
LobbyKosatsuOku.VERSION = "2026-12-18.1"
LobbyKosatsuOku.HOKAN = "LobbyKosatsuHokan"
LobbyKosatsuOku.HAN = "OkuHan"
LobbyKosatsuOku.MOTO = "tools/place/lobby_kosatsu_oku.luau (#422)"
-- 高札の表。name は Model の名前、e は載せる絵（ImageLabel の名前。左から）、ma は置く所（1 = 左の柱と真ん中の柱の間、
-- 2 = 真ん中の柱と右の柱の間、3 = 右の柱の外）、naka は字と絵まで・waku は札の枠や行の帯までの、絵の左右の端からの px
-- （左・右。頭の説明）。moto は、分ける時に写す元の Model（絵 4 枚の 2 枚目）。ma 0 は左の柱の外（3 の鏡）
-- 2026-12-18: 操作の高札をコントローラーの図解（Kosatsu。Pad1・Pad2。assets/kosatsu/kosatsu_pad.py）と、キーボード・マウスの
-- 表の絵 1 枚の板（KosatsuKb。Kb。kosatsu_kb.py）に分けた（MODE "pad"）。図解は出た直後の画面に全部入る ma 1、キーボードは
-- 幅 16 で PC とスマホ横の画面に全部入る ma 0
LobbyKosatsuOku.FUDA_HYO = {
	{ name = "KosatsuKb", e = { "Kb" }, ma = 0, naka = { 70, 70 }, waku = { 64, 63 } },
	{ name = "Kosatsu", e = { "Pad1", "Pad2" }, ma = 1, naka = { 94, 92 }, waku = { 94, 92 } },
	{ name = "Kosatsu2", e = { "E1", "E2" }, ma = 2, kirikuchi = 1, naka = { 98, 100 }, waku = { 98, 25 } },
	{
		name = "Kosatsu3",
		e = { "E3", "E4" },
		ma = 3,
		kirikuchi = -1,
		naka = { 31, 103 },
		waku = { 26, 103 },
		moto = "Kosatsu2",
	},
} :: { any }
LobbyKosatsuOku.E_PX = 1024
-- 高札の作りの寸法（柱は lobby_kosatsu2.luau と同じ）。笠木と屋根が板より左右に出る長さ（前は 3 と 2）
LobbyKosatsuOku.HASHIRA = 1.4
LobbyKosatsuOku.HASHIRA_UE = 1.5
LobbyKosatsuOku.KASAGI_DERU = 2.2
LobbyKosatsuOku.YANE_DERU = 1.4
-- となりの笠木との間の下限
LobbyKosatsuOku.KASAGI_AKI = 0.2
-- 柱が地面の下へ入る長さ
LobbyKosatsuOku.UMARU = 1

export type Oku = { z: number, shita: number, takasa: number, soto: number }
export type Niwa = { z: number, aida: number }
export type Buhin = { name: string, size: any, cframe: any }
-- 見る位置からの柱 1 本の見え方（板の面での x。出る位置から）: 軸の線 x、光の帯の左右の端 x0・x1（体が近くて柱が消えて
-- いれば x と同じ）、札の左右の端 fuda0・fuda1 と高さ（地面から）fudaShita・fudaUe
export type Hashira = {
	x: number,
	x0: number,
	x1: number,
	fuda0: number,
	fuda1: number,
	fudaShita: number,
	fudaUe: number,
}
-- 板 1 枚の置き場所（出る位置からの x）: 板の左右の端 x0・x1、字と絵の範囲 naka0・naka1、札の枠の範囲 waku0・waku1
export type Oki = { x0: number, x1: number, naka0: number, naka1: number, waku0: number, waku1: number }
export type Env = {
	placeId: number,
	isRunning: boolean,
	workspace: any,
	serverStorage: any,
	-- 控えのフォルダ名に使う時刻（YYYYMMDD-HHMMSS）
	now: () -> string,
}

-- カメラ（x・z は出る位置から。体はその ushiro 前）から見た、庭の柱 3 本（左から）の、板の面での見え方
function LobbyKosatsuOku.hashiraOf(oku: Oku, niwa: Niwa, mx: number, mz: number): { Hashira }
	local my = LobbyKosatsuOku.CAMERA.takasa
	local fuda = LobbyKosatsuOku.FUDA
	local karadaZ = mz - LobbyKosatsuOku.CAMERA.ushiro
	local oku_ = mz - oku.z
	local out: { Hashira } = {}
	for i = -1, 1 do
		local nx = i * niwa.aida
		local dx, dz = nx - mx, mz - niwa.z
		local bai = oku_ / dz
		local chikai = math.sqrt((nx - mx) ^ 2 + (niwa.z - karadaZ) ^ 2) < LobbyKosatsuOku.CHIKA
		-- カメラへ向く帯: 軸の左右に atan(太さの半分 / 軸までの水平の距離)
		local muki = math.atan2(dx, dz)
		local haba = if chikai then 0 else math.atan2(LobbyKosatsuOku.HASHIRA_FUTOSA / 2, math.sqrt(dx * dx + dz * dz))
		table.insert(out, {
			x = mx + dx * bai,
			x0 = mx + oku_ * math.tan(muki - haba),
			x1 = mx + oku_ * math.tan(muki + haba),
			fuda0 = mx + (dx - fuda.haba / 2) * bai,
			fuda1 = mx + (dx + fuda.haba / 2) * bai,
			fudaShita = my + (fuda.shita - my) * bai,
			fudaUe = my + (fuda.ue - my) * bai,
		})
	end
	return out
end

-- 板（高さ h）の置き場所。出た直後のカメラから見た柱の縁から決める（表の ma）
function LobbyKosatsuOku.okiOf(oku: Oku, niwa: Niwa, h: number): { Oki }
	local hashira = LobbyKosatsuOku.hashiraOf(oku, niwa, 0, LobbyKosatsuOku.CAMERA.ushiro)
	local px = h / LobbyKosatsuOku.E_PX
	local out: { Oki } = {}
	for _, f in LobbyKosatsuOku.FUDA_HYO do
		local w = h * #f.e
		local x0: number
		if f.ma == 0 then
			-- 左の柱の外: 札の枠を、左の柱の左の縁から soto 離す（ma 3 の鏡）
			x0 = hashira[1].x0 - oku.soto + f.waku[2] * px - w
		elseif f.ma >= #hashira then
			-- 柱の外: 札の枠を、右の柱の右の縁から soto 離す
			x0 = hashira[#hashira].x1 + oku.soto - f.waku[1] * px
		else
			-- 柱と柱の間: 字と絵の範囲の真ん中を、縁と縁の真ん中に合わせる
			local naka = (hashira[f.ma].x1 + hashira[f.ma + 1].x0) / 2
			x0 = naka - (w + (f.naka[1] - f.naka[2]) * px) / 2
		end
		table.insert(out, {
			x0 = x0,
			x1 = x0 + w,
			naka0 = x0 + f.naka[1] * px,
			naka1 = x0 + w - f.naka[2] * px,
			waku0 = x0 + f.waku[1] * px,
			waku1 = x0 + w - f.waku[2] * px,
		})
	end
	return out
end

-- 範囲 a0〜a1 と、柱の光の帯（どれか）の重なりの幅（いちばん広い 1 本）と、帯の縁までの余り（いちばん近い 1 本。重なれば負）
function LobbyKosatsuOku.kakaruOf(hashira: { Hashira }, a0: number, a1: number): (number, number)
	local kakaru, amari = 0, math.huge
	for _, k in hashira do
		if k.x1 > k.x0 then
			kakaru = math.max(kakaru, math.min(k.x1, a1) - math.max(k.x0, a0))
			amari = math.min(amari, math.max(k.x0 - a1, a0 - k.x1))
		end
	end
	return math.max(kakaru, 0), amari
end

-- 出た体が出る位置の真ん中から左右にずれても、どの柱も板の字と絵に掛からない幅（片側。KIZAMI 刻みで、SAGASU まで探す）
LobbyKosatsuOku.ZURE = { kizami = 0.05, sagasu = 6 }
function LobbyKosatsuOku.zureOf(oku: Oku, niwa: Niwa, h: number): number
	local oki = LobbyKosatsuOku.okiOf(oku, niwa, h)
	local z = LobbyKosatsuOku.ZURE
	local daijobu = 0
	for n = 0, math.floor(z.sagasu / z.kizami + 0.5) do
		local d = n * z.kizami
		for _, muki in { -1, 1 } do
			local hashira = LobbyKosatsuOku.hashiraOf(oku, niwa, muki * d, LobbyKosatsuOku.CAMERA.ushiro)
			for _, o in oki do
				if LobbyKosatsuOku.kakaruOf(hashira, o.naka0, o.naka1) > 0 then
					return daijobu
				end
			end
		end
		daijobu = d
	end
	return daijobu
end

-- 板（CFrame・高さ h・絵の枚数 mai）の高札の部品の表。柱は shitaY（ワールドの高さ）まで延ばす
function LobbyKosatsuOku.buhinOf(ita: any, h: number, mai: number, atsusa: number, shitaY: number): { Buhin }
	local hashira = LobbyKosatsuOku.HASHIRA
	local w = h * mai
	local ue = h / 2 + LobbyKosatsuOku.HASHIRA_UE
	local shita = ita.Position.Y - h / 2 - shitaY
	local hashiraTakasa = h + LobbyKosatsuOku.HASHIRA_UE + shita
	local hashiraY = (LobbyKosatsuOku.HASHIRA_UE - shita) / 2
	local function buhin(name: string, size: any, offset: any): Buhin
		return { name = name, size = size, cframe = ita * CFrame.new(offset) }
	end
	return {
		buhin("Ita", Vector3.new(w, h, atsusa), Vector3.new(0, 0, 0)),
		buhin(
			"HashiraHidari",
			Vector3.new(hashira, hashiraTakasa, hashira),
			Vector3.new(-(w / 2 + hashira / 2), hashiraY, 0)
		),
		buhin(
			"HashiraMigi",
			Vector3.new(hashira, hashiraTakasa, hashira),
			Vector3.new(w / 2 + hashira / 2, hashiraY, 0)
		),
		buhin("Kasagi", Vector3.new(w + LobbyKosatsuOku.KASAGI_DERU * 2, 1, 3), Vector3.new(0, ue + 0.5, 0)),
		buhin("Yane", Vector3.new(w + LobbyKosatsuOku.YANE_DERU * 2, 0.6, 2), Vector3.new(0, ue + 1.3, 0)),
		buhin("Nuki", Vector3.new(w, 0.8, 0.9), Vector3.new(0, -h / 2 - 0.4, 0)),
	}
end

-- 出る位置（中心 sp・地面の高さ jimenY）から決めた、高札の板の CFrame（表の順）と高さ。h0 は今の板の高さ
function LobbyKosatsuOku.itaOf(sp: any, jimenY: number, oku: Oku, niwa: Niwa, h0: number): ({ any }, number)
	local h = if oku.takasa > 0 then oku.takasa else h0
	local y = jimenY + oku.shita + h / 2
	local out: { any } = {}
	for i, o in LobbyKosatsuOku.okiOf(oku, niwa, h) do
		out[i] = CFrame.new(sp.X + (o.x0 + o.x1) / 2, y, sp.Z + oku.z)
	end
	return out, h
end

-- 出た直後のカメラから、板の面の点（x は出る位置から、y は地面から）が写る画面の場所（左上が 0, 0。px）。
-- 見下ろす角度のぶん、高い所ほど奥行きが縮んで左右の端が近い
function LobbyKosatsuOku.gamenOf(oku: Oku, x: number, y: number, yoko: number, tate: number): (number, number)
	local cam = LobbyKosatsuOku.CAMERA
	local p = math.rad(cam.miorosu)
	local d, ue = cam.ushiro - oku.z, y - cam.takasa
	local okuyuki = d * math.cos(p) - ue * math.sin(p)
	local t = math.tan(math.rad(cam.gakaku / 2))
	local sx = 0.5 + 0.5 * x / (okuyuki * t * yoko / tate)
	local sy = 0.5 - 0.5 * (ue * math.cos(p) + d * math.sin(p)) / (okuyuki * t)
	return sx * yoko, sy * tate
end

local function partOf(parent: any, name: string): any
	local found = if parent then parent:FindFirstChild(name) else nil
	return if found and found:IsA("BasePart") then found else nil
end

-- 板の絵の入れ物（SurfaceGui）と、絵（ImageLabel）の名前の並び（名前の順）
local function eOf(ita: any): (any, { string })
	local gui = ita:FindFirstChild("E")
	local namae: { string } = {}
	for _, child in if gui then gui:GetChildren() else {} do
		if child:IsA("ImageLabel") then
			table.insert(namae, child.Name)
		end
	end
	table.sort(namae)
	return gui, namae
end

local function onaji(a: { string }, b: { string }): boolean
	if #a ~= #b then
		return false
	end
	local narabi = table.clone(b)
	table.sort(narabi)
	for i, v in a do
		if narabi[i] ~= v then
			return false
		end
	end
	return true
end

-- 高札の Model の直下の部品に、表の CFrame と Size を書く（表に無い部品が無いことは、呼ぶ前に確かめる）
local function kaku(model: any, list: { Buhin }, h: number)
	local byName: { [string]: Buhin } = {}
	for _, b in list do
		byName[b.name] = b
		if b.name == "Kirikuchi" and not model:FindFirstChild(b.name) then
			local waku = model.Nuki:Clone()
			waku.Name = b.name
			waku.CanCollide = false
			waku.CanTouch = false
			waku.CanQuery = false
			waku.Parent = model
		end
	end
	for _, child in model:GetChildren() do
		local b = if child:IsA("BasePart") then byName[child.Name] else nil
		if b then
			child.Size = b.size
			child.CFrame = b.cframe
		end
	end
	local gui = model.Ita:FindFirstChild("E")
	if gui and gui:IsA("SurfaceGui") then
		local px = LobbyKosatsuOku.E_PX / h
		if math.abs(gui.PixelsPerStud - px) > 1e-6 then
			gui.PixelsPerStud = px
		end
	end
end

-- 板の絵を表の並び e だけにし（ほかの ImageLabel は消す。呼ぶ前に写しを控える）、左から同じ幅に並べる
local function wakeru(model: any, e: { string })
	local gui = model.Ita:FindFirstChild("E")
	for _, child in gui:GetChildren() do
		if child:IsA("ImageLabel") and table.find(e, child.Name) == nil then
			child:Destroy()
		end
	end
	for i, name in e do
		local label = gui:FindFirstChild(name)
		label.Size = UDim2.fromScale(1 / #e, 1)
		label.Position = UDim2.fromScale((i - 1) / #e, 0)
	end
end

-- 控えの回（新しい順の名前）のうち、Attribute の Nani が nani のもの
local function hokanOf(env: Env, nani: string): { any }
	local folder = env.serverStorage:FindFirstChild(LobbyKosatsuOku.HOKAN)
	local list = {}
	for _, kai in if folder then folder:GetChildren() else {} do
		if kai:GetAttribute("Nani") == nani then
			table.insert(list, kai)
		end
	end
	table.sort(list, function(a, b)
		return a.Name > b.Name
	end)
	return list
end

local function hokanTsukuru(env: Env, nani: string): any
	local folder = env.serverStorage:FindFirstChild(LobbyKosatsuOku.HOKAN)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = LobbyKosatsuOku.HOKAN
		folder.Parent = env.serverStorage
	end
	local kai = Instance.new("Folder")
	kai.Name = env.now()
	kai:SetAttribute("Moto", LobbyKosatsuOku.MOTO)
	kai:SetAttribute("Nani", nani)
	kai.Parent = folder
	return kai
end

-- 操作の高札（Kosatsu の Hidari・Migi）を、コントローラーの図解（Kosatsu の Pad1・Pad2）とキーボードの板（KosatsuKb の Kb）に
-- 分ける（MODE "pad"。1 回だけ）。Kosatsu の写しを控えてから、写しの片方を KosatsuKb にする。置き場所は続く place が決める。
-- 日本語の絵の ID（2026-12-18 に assets/kosatsu/out の kosatsu_pad_hidari.png・kosatsu_pad_migi.png・kosatsu_kb.png を上げた）。
-- 英語の絵は src/shared/KosatsuE.luau
LobbyKosatsuOku.PAD_E = {
	Pad1 = "rbxassetid://139915600462804",
	Pad2 = "rbxassetid://101647890075455",
	Kb = "rbxassetid://126164370491328",
}
function LobbyKosatsuOku.padNiWakeru(env: Env, lobby: any): string
	local moto = lobby:FindFirstChild("Kosatsu")
	if lobby:FindFirstChild("KosatsuKb") then
		return "STOP: Workspace.Lobby.KosatsuKb already exists (already split). run MODE place"
	end
	local ita = partOf(moto, "Ita")
	local gui, e = nil, {}
	if ita then
		gui, e = eOf(ita)
	end
	if gui == nil or not onaji(e, { "Hidari", "Migi" }) then
		return "STOP: Workspace.Lobby.Kosatsu.Ita.E does not have Hidari, Migi. nothing changed"
	end
	local kai = hokanTsukuru(env, "pad")
	moto:Clone().Parent = kai
	local kb = moto:Clone()
	kb.Name = "KosatsuKb"
	local kbGui = kb.Ita.E
	kbGui.Migi:Destroy()
	local label = kbGui.Hidari
	label.Name = "Kb"
	label.Image = LobbyKosatsuOku.PAD_E.Kb
	label.Size = UDim2.fromScale(1, 1)
	label.Position = UDim2.fromScale(0, 0)
	kb.Ita.Size = Vector3.new(kb.Ita.Size.Y, kb.Ita.Size.Y, kb.Ita.Size.Z)
	kb.Parent = lobby
	gui.Hidari.Image = LobbyKosatsuOku.PAD_E.Pad1
	gui.Hidari.Name = "Pad1"
	gui.Migi.Image = LobbyKosatsuOku.PAD_E.Pad2
	gui.Migi.Name = "Pad2"
	return `copied Kosatsu to ServerStorage.{LobbyKosatsuOku.HOKAN}.{kai.Name}. made KosatsuKb (Kb), Kosatsu now Pad1, Pad2`
end

function LobbyKosatsuOku.run(env: Env, mode: string, tameshi: boolean, oku: Oku, niwa: Niwa): string
	local lines =
		{ `[LobbyKosatsuOku] version {LobbyKosatsuOku.VERSION} MODE {mode}{if tameshi then " TAMESHI" else ""}` }
	local function stop(message: string): string
		table.insert(lines, `STOP: {message}`)
		return table.concat(lines, "\n")
	end
	if mode ~= "place" and mode ~= "check" and mode ~= "remove" and mode ~= "pad" then
		return stop(`MODE is {mode} (place / check / remove / pad)`)
	end
	if env.placeId ~= LobbyKosatsuOku.PLACE_ID and not tameshi then
		return stop(`place id is {env.placeId} (expected {LobbyKosatsuOku.PLACE_ID})`)
	end
	if env.isRunning and not tameshi then
		return stop("playtest is running. run in Edit, or set TAMESHI = true to try without saving")
	end
	if not env.isRunning and tameshi then
		return stop("TAMESHI is true but this is Edit. set TAMESHI = false")
	end
	local lobby = env.workspace:FindFirstChild("Lobby")
	if lobby == nil then
		return stop("Workspace.Lobby not found")
	end
	local hyo = LobbyKosatsuOku.FUDA_HYO
	if mode == "pad" then
		local kekka = LobbyKosatsuOku.padNiWakeru(env, lobby)
		table.insert(lines, kekka)
		if string.sub(kekka, 1, 5) == "STOP:" then
			return table.concat(lines, "\n")
		end
		mode = "place"
	end

	-- 今ある高札を読む。分ける前（写す元の板に、分けた先の絵まで載っている）か、分けた後（表のとおり）か
	local wakeMae = false
	local fuda: { any } = {}
	for i, f in hyo do
		local model = lobby:FindFirstChild(f.name)
		if model == nil and f.moto then
			wakeMae = true
		else
			local ita = partOf(model, "Ita")
			if ita == nil or partOf(model, "HashiraHidari") == nil or partOf(model, "HashiraMigi") == nil then
				return stop(`Workspace.Lobby.{f.name} (Ita, HashiraHidari, HashiraMigi) not found`)
			end
			-- この道具は回していない板（絵の面が +Z）として置く。回した板は書き換えない
			if ita.CFrame.LookVector.Z > -0.999 or ita.CFrame.UpVector.Y < 0.999 then
				return stop(
					`{f.name}.Ita is rotated (this tool places boards with the picture facing +Z). nothing changed`
				)
			end
			local gui, e = eOf(ita)
			if gui == nil or not gui:IsA("SurfaceGui") then
				return stop(`{f.name}.Ita.E (SurfaceGui) not found`)
			end
			fuda[i] = { name = f.name, model = model, ita = ita, e = e }
		end
	end
	for i, f in hyo do
		local ima = fuda[i]
		if ima then
			-- 分ける前の写す元には、分けた先の絵も載っている
			local nozomi = table.clone(f.e)
			for _, g in hyo do
				if wakeMae and g.moto == f.name then
					table.move(g.e, 1, #g.e, #nozomi + 1, nozomi)
				end
			end
			if not onaji(ima.e, nozomi) then
				return stop(
					`{f.name}.Ita.E has pictures {table.concat(ima.e, ",")} (expected {table.concat(nozomi, ",")}). nothing changed`
				)
			end
			if math.abs(ima.ita.Size.X - ima.ita.Size.Y * #nozomi) > 0.01 then
				return stop(`{f.name}.Ita is {ima.ita.Size.X} x {ima.ita.Size.Y} (expected width = height x {#nozomi})`)
			end
		end
	end
	table.insert(
		lines,
		if wakeMae
			then `boards now: not split (Kosatsu2 has 4 pictures). place copies them to ServerStorage.{LobbyKosatsuOku.HOKAN}.<time> first, then splits`
			else `boards now: split into {#hyo} (OkuHan {tostring(fuda[1].model:GetAttribute(LobbyKosatsuOku.HAN))}). place moves them without a new copy`
	)

	if mode == "remove" then
		if wakeMae then
			return stop("the boards are not split. nothing changed")
		end
		local moto = hokanOf(env, "place")[1]
		if moto == nil then
			return stop(
				`no copy of the boards before the split in ServerStorage.{LobbyKosatsuOku.HOKAN}. nothing changed`
			)
		end
		local kai = hokanTsukuru(env, "remove")
		for _, f in fuda do
			f.model.Parent = kai
		end
		table.insert(lines, `moved {#fuda} boards to ServerStorage.{LobbyKosatsuOku.HOKAN}.{kai.Name}`)
		for _, child in moto:GetChildren() do
			local modoru = child:Clone()
			modoru.Parent = lobby
			local ita = partOf(modoru, "Ita")
			local p = if ita then ita.CFrame.Position else Vector3.new(0, 0, 0)
			table.insert(
				lines,
				string.format(
					"restored %s from ServerStorage.%s.%s: Ita (%.2f, %.2f, %.2f)",
					child.Name,
					LobbyKosatsuOku.HOKAN,
					moto.Name,
					p.X,
					p.Y,
					p.Z
				)
			)
		end
		return table.concat(lines, "\n")
	end

	local spawn = partOf(lobby, "SpawnLocation")
	if spawn == nil then
		return stop("Workspace.Lobby.SpawnLocation not found")
	end
	if spawn.CFrame.LookVector.Z > -0.99 then
		return stop("SpawnLocation does not face -Z. run lobby_deru_muki.luau MODE modosu first")
	end
	if oku.takasa < 0 or oku.shita < 0 or oku.soto < 0 or oku.z >= niwa.z - LobbyKosatsuOku.BOSHU_HEN / 2 then
		return stop("OKU: takasa >= 0, shita >= 0, soto >= 0, z behind the far edge of the areas (NIWA.z - 7)")
	end
	local sp = spawn.CFrame.Position
	local jimenY = sp.Y - spawn.Size.Y / 2
	local h0 = fuda[1].ita.Size.Y
	local ita, h = LobbyKosatsuOku.itaOf(sp, jimenY, oku, niwa, h0)
	local oki = LobbyKosatsuOku.okiOf(oku, niwa, h)
	local cam = LobbyKosatsuOku.CAMERA
	local deta = LobbyKosatsuOku.hashiraOf(oku, niwa, 0, cam.ushiro)
	table.insert(lines, string.format("spawn (%.1f, %.1f, %.1f) ground y %.2f", sp.X, sp.Y, sp.Z, jimenY))
	table.insert(lines, string.format("areas: row z %.1f, spacing %.1f. board plane z %.2f", niwa.z, niwa.aida, oku.z))
	local hashiraGyo: { string } = {}
	for _, k in deta do
		table.insert(hashiraGyo, string.format("%.2f (%.2f..%.2f)", k.x, k.x0, k.x1))
	end
	table.insert(
		lines,
		`pillars on the board plane from the spawn camera, x from spawn: {table.concat(hashiraGyo, " / ")}`
	)
	-- 板ごとの置き場所と、出た直後のカメラから見た柱の縁までの余り
	local amariMin = math.huge
	for i, f in hyo do
		local o = oki[i]
		local mae = if fuda[i] then fuda[i].ita else nil
		local maeGyo = if mae
			then string.format(
				"now (%.2f, %.2f, %.2f) %.1f x %.1f",
				mae.CFrame.Position.X,
				mae.CFrame.Position.Y,
				mae.CFrame.Position.Z,
				mae.Size.X,
				mae.Size.Y
			)
			else `now none (split from {f.moto})`
		table.insert(
			lines,
			string.format(
				"%s.Ita: %s -> center (%.2f, %.2f, %.2f) %.1f x %.1f, x %.2f..%.2f from spawn, pictures %s",
				f.name,
				maeGyo,
				ita[i].Position.X,
				ita[i].Position.Y,
				ita[i].Position.Z,
				o.x1 - o.x0,
				h,
				o.x0,
				o.x1,
				table.concat(f.e, ",")
			)
		)
		local _, amari = LobbyKosatsuOku.kakaruOf(deta, o.naka0, o.naka1)
		local wakuKakaru, wakuAmari = LobbyKosatsuOku.kakaruOf(deta, o.waku0, o.waku1)
		amariMin = math.min(amariMin, amari)
		table.insert(
			lines,
			string.format(
				"  from the spawn camera: text is %.2f clear of the pillars. card frames: %s",
				amari,
				if wakuKakaru > 0
					then string.format("a pillar covers %.2f of the card edge (no text there)", wakuKakaru)
					else string.format("%.2f clear", wakuAmari)
			)
		)
	end
	if amariMin < 0 then
		return stop("a pillar covers the text of a board from the spawn camera. move OKU.z back")
	end
	table.insert(
		lines,
		string.format(
			"sideways: no pillar covers text while the body stands within %.2f of the spawn center line (the pillar lines move %.2f per stud; the SpawnLocation is %.0f wide)",
			LobbyKosatsuOku.zureOf(oku, niwa, h),
			(cam.ushiro - oku.z) / (cam.ushiro - niwa.z) - 1,
			spawn.Size.X
		)
	)
	-- となりの板との間。笠木が当たらないこと
	for i = 2, #oki do
		local aki = oki[i].x0 - oki[i - 1].x1
		table.insert(
			lines,
			string.format(
				"gap %s - %s: %.2f (top beams %.1f longer on each side, posts %.1f)",
				hyo[i - 1].name,
				hyo[i].name,
				aki,
				LobbyKosatsuOku.KASAGI_DERU,
				LobbyKosatsuOku.HASHIRA
			)
		)
		if aki < LobbyKosatsuOku.KASAGI_DERU * 2 + LobbyKosatsuOku.KASAGI_AKI then
			return stop("the top beams of two boards overlap. change OKU.z or OKU.soto")
		end
	end

	-- 庭ごとの手前に立った時に、柱が字に掛かる板
	local temae = niwa.z + LobbyKosatsuOku.BOSHU_HEN / 2 + LobbyKosatsuOku.TEMAE
	for n = -1, 1 do
		local miru = LobbyKosatsuOku.hashiraOf(oku, niwa, n * niwa.aida, temae + cam.ushiro)
		local kakaru: { string } = {}
		for i, f in hyo do
			local haba = LobbyKosatsuOku.kakaruOf(miru, oki[i].naka0, oki[i].naka1)
			if haba > 0 then
				table.insert(kakaru, string.format("%s %.1f wide", f.name, haba))
			end
		end
		table.insert(
			lines,
			string.format(
				"from front of area %d (own pillar hidden): pillars cover text of %s",
				n + 2,
				if #kakaru > 0 then table.concat(kakaru, ", ") else "no board"
			)
		)
	end
	-- 札「出陣」が板に掛かる高さ（板の下の端から）
	table.insert(
		lines,
		string.format(
			"signs from the spawn camera reach %.2f above the board bottom (frame and bottom margin)",
			math.max(0, deta[2].fudaUe - oku.shita)
		)
	)
	-- 出た直後の画面に入る幅と、板の上の端の高さ
	local ue = math.deg(math.atan2(oku.shita + h - cam.takasa, cam.ushiro - oku.z))
	table.insert(lines, string.format("board top %.0f deg up from the spawn camera (screen top about %d)", ue, cam.ue))
	for _, g in LobbyKosatsuOku.GAMEN do
		local yoko, tate = g[2] :: number, g[3] :: number
		local hairu: { string } = {}
		for i, f in hyo do
			local a = LobbyKosatsuOku.gamenOf(oku, oki[i].x0, oku.shita + h / 2, yoko, tate)
			local b = LobbyKosatsuOku.gamenOf(oku, oki[i].x1, oku.shita + h / 2, yoko, tate)
			local wariai = (math.clamp(b, 0, yoko) - math.clamp(a, 0, yoko)) / (b - a)
			table.insert(hairu, string.format("%s %d%%", f.name, math.floor(wariai * 100 + 0.5)))
		end
		local kx, ky = LobbyKosatsuOku.gamenOf(oku, oki[1].x0, oku.shita + h, yoko, tate)
		table.insert(
			lines,
			string.format(
				"screen %s %dx%d: width inside %s. top-left of %s at (%d, %d) px",
				g[1] :: string,
				yoko,
				tate,
				table.concat(hairu, ", "),
				hyo[1].name,
				math.floor(kx + 0.5),
				math.floor(ky + 0.5)
			)
		)
	end
	local maeKyori = cam.ushiro + (sp.Z - fuda[1].ita.CFrame.Position.Z)
	table.insert(
		lines,
		string.format(
			"size on screen from the spawn camera: %.3f x the size now (now %.1f high at %.1f, after %.1f at %.1f)",
			(h / (cam.ushiro - oku.z)) / (h0 / maeKyori),
			h0,
			maeKyori,
			h,
			cam.ushiro - oku.z
		)
	)

	if mode == "check" then
		table.insert(lines, "check: nothing changed")
		return table.concat(lines, "\n")
	end

	-- 表に無い部品が無いことを確かめてから、控えて分けて動かす
	local atsusa = fuda[1].ita.Size.Z
	local buhin: { { Buhin } } = {}
	for i, f in hyo do
		buhin[i] = LobbyKosatsuOku.buhinOf(ita[i], h, #f.e, atsusa, jimenY - LobbyKosatsuOku.UMARU)
		if f.kirikuchi then
			-- 元の絵を分けた側だけ。余白は最小 25px。木枠はその中の 20px に収める。
			local haba = h * 20 / LobbyKosatsuOku.E_PX
			table.insert(buhin[i], {
				name = "Kirikuchi",
				size = Vector3.new(haba, h, haba),
				cframe = ita[i] * CFrame.new(f.kirikuchi * (h * #f.e - haba) / 2, 0, atsusa / 2),
			})
		end
		local shitteru: { [string]: boolean } = {}
		for _, b in buhin[i] do
			shitteru[b.name] = true
		end
		for _, child in if fuda[i] then fuda[i].model:GetChildren() else {} do
			if child:IsA("BasePart") and not shitteru[child.Name] then
				return stop(`{f.name}.{child.Name} is not a part this tool knows. nothing changed`)
			end
		end
	end
	do
		local kai = hokanTsukuru(env, if wakeMae then "place" else "waku")
		local kazu = 0
		for _, f in fuda do
			f.model:Clone().Parent = kai
			kazu += 1
		end
		table.insert(lines, `copied {kazu} boards to ServerStorage.{LobbyKosatsuOku.HOKAN}.{kai.Name}`)
	end
	if wakeMae then
		-- 写す元の写しを分けた先の高札にし、絵を分ける
		for i, f in hyo do
			if f.moto then
				local motoFuda: any = nil
				for j, g in hyo do
					if g.name == f.moto then
						motoFuda = fuda[j]
					end
				end
				local model = motoFuda.model:Clone()
				model.Name = f.name
				wakeru(model, f.e)
				model.Parent = lobby
				fuda[i] = { name = f.name, model = model, ita = model.Ita, e = f.e }
				table.insert(lines, `split {f.name} ({table.concat(f.e, ",")}) from {f.moto}`)
			end
		end
		for i, f in hyo do
			if f.moto == nil and #fuda[i].e ~= #f.e then
				wakeru(fuda[i].model, f.e)
			end
		end
	end
	for i, f in hyo do
		kaku(fuda[i].model, buhin[i], h)
		fuda[i].model:SetAttribute(LobbyKosatsuOku.HAN, LobbyKosatsuOku.VERSION)
		table.insert(lines, `placed {f.name}`)
	end
	return table.concat(lines, "\n")
end

function LobbyKosatsuOku.studioEnv(): Env
	return {
		placeId = game.PlaceId,
		isRunning = game:GetService("RunService"):IsRunning(),
		workspace = workspace,
		serverStorage = game:GetService("ServerStorage"),
		now = function(): string
			local t = os.date("*t") :: any
			return string.format("%04d%02d%02d-%02d%02d%02d", t.year, t.month, t.day, t.hour, t.min, t.sec)
		end,
	}
end

if game == nil then
	-- Lune の検査から読んだとき
	return LobbyKosatsuOku
end

return LobbyKosatsuOku.run(LobbyKosatsuOku.studioEnv(), MODE, TAMESHI, LobbyKosatsuOku.OKU, LobbyKosatsuOku.NIWA)
