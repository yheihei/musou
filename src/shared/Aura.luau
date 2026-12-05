--!strict
-- 全身のオーラの共通の決まり（#331 の本人の依頼 2026-12-05「めっちゃオーラ出して素早くして、いかにも強敵みたいにして」）。
-- 兵站切断の全身オーラ（#101。前は HeitanSetsudanController だけが持っていた）を共通の部品にして、種類を Config.luau の
-- Aura 節の表で持つ。Roblox の API は使わない。描くのはクライアントの AuraController。
--
-- - 種類（Shurui）ごとに、体に付けるタグ・色・流れる向き・帯と粒の形を表に書く。人物 ID・ステージ ID では分けない
-- - どの体にどの種類を出すかは、サーバーが体にタグ（tagOf）を付けて渡す。兵站切断は今までどおり HeitanSetsudan のタグ
--   （HeitanSetsudanService・JoninKotaiService・EnemyService）、強敵は将の見た目の欄（JoninService.mitameOf。強敵の表
--   Dankai.luau の kyoteki の行の aura）から JoninKotaiService が付ける
-- - 1 つの体に 2 種類が付いたら、Yusen の大きいほうだけを出す（erabu。強敵が兵站切断の区域にいても強敵のオーラ）
-- - 全身の縁取り（Highlight）の枠は種類をまたいで 1 つの予算（HeitanSetsudan 節の HikariMax・HikariMaxSumaho）。
--   Saki の種類は自分・将より先に枠を取る（juniOf。選び方は HeitanSetsudan.hikariSentaku のまま）
-- - 体に別の光（将の予兆・構え・鬼神化・当たり）が付いている間は、どの種類も縁取りを止めてそちらを見せる（帯と粒は残す）
-- - 粒は、低い画質の設定と重い端末で少ないほうの数にする（hikuiKa・tsubuRateOf）。エンジンも低い画質で粒を間引くので、
--   粒に頼らず、帯（Beam）と縁取りで「オーラが出ている」と読めるようにする（#273 の炎と同じ考え）
-- - 省ける欄（帯の幅と透明度・粒の形）は、省くと HeitanSetsudan 節の同じ名前の値（teigiOf が埋める）。体の高さの上限と
--   顔の割合は、どの種類も HeitanSetsudan 節の値
-- - 強いオーラの部品（#331 の PM判断 2026-12-05 13:20）は、種類の表の省ける欄で、主役（プレイヤーと将）にだけ足す:
--   重ねる帯（ObiKasane。同じ上端と足元の間に、太さ・模様・速さをずらした帯と白い芯）、足元の輪（Wa）、体のまわりの
--   明かり（Akari）。どれも粒でないので低い画質でも残る。欄を書かない種類（兵站切断）は今までの見た目のまま
-- - 足元の輪は、体に別の光が付いている間は縁取りと一緒に止める（waDasuKa。足元の予兆の範囲を読ませる）。帯・粒・明かりは残す
--
-- 現れの演出（Araware）: 将が登場した所（登場の印 Tojo。#336）に短く出す柱と輪と粒と音。サーバーは煙を出す時に、見えない
-- 目印の部品（ARAWARE_TAG のタグと、種類の Attribute）を置くだけで、描くのは AuraController

local Config = require("./Config")

export type Params = Config.AuraSection

-- 種類の定義（省ける欄を埋めた後）
export type Teigi = {
	shurui: string,
	tag: string,
	yusen: number,
	saki: boolean,
	ue: boolean,
	ueNobi: number,
	hikariIro: { number },
	hikariTomei: number,
	fuchiIro: { number },
	fuchiTomei: number,
	obiIro: { number },
	obiMoyo: number,
	obiHayasa: number,
	obiHikari: number,
	obiMaeShuyaku: number,
	obiMaeGenin: number,
	obiHabaUe: number,
	obiHabaShita: number,
	obiTomeiShuyaku: { { number } },
	obiTomeiGenin: { { number } },
	tsubuTexture: string,
	tsubuIro: { number },
	tsubuIroSaki: { number },
	tsubuHikari: number,
	tsubuRate: number,
	tsubuRateHikui: number,
	tsubuTomei: { { number } },
	tsubuSize: number,
	tsubuSizeSaki: number,
	tsubuSpeedMin: number,
	tsubuSpeedMax: number,
	tsubuLifeMin: number,
	tsubuLifeMax: number,
	tsubuSpread: number,
	tsubuGravity: number,
	-- 主役に重ねる帯（無ければ空）・足元の輪・体のまわりの明かり（無ければ nil）
	obiKasane: { Config.AuraKasane },
	wa: Config.AuraWa?,
	akari: Config.AuraAkari?,
	-- 帯の分け方（Beam.Segments）と明るさ（Beam.Brightness）。欄が無ければ 1
	obiBunkatsu: number,
	obiAkarusa: number,
}

-- 足元の輪の形。y は HumanoidRootPart の中心からの高さ、soto・uchi は外側と内側の半径（スタッド）
export type WaKei = {
	y: number,
	soto: number,
	uchi: number,
}

-- 全身のオーラの形。高さは HumanoidRootPart の中心から（スタッド）。ueY・shitaY は帯の上端と下端、tsubuY は粒の出る点
export type Kei = {
	takasa: number,
	ueY: number,
	shitaY: number,
	tsubuY: number,
	habaUe: number,
	habaShita: number,
}

local Aura = {}

-- 流れる向き
Aura.MUKI = { Shita = "Shita", Ue = "Ue" }

-- 現れの演出の目印の部品に付けるタグと、種類を書く Attribute
Aura.ARAWARE_TAG = "AuraAraware"
Aura.ARAWARE_ATTRIBUTE = "Shurui"

-- 種類の ID の並び（名前の順）
function Aura.shuruiList(params: Params?): { string }
	local list = {}
	for shurui in (params or Config.Aura).Shurui do
		table.insert(list, shurui)
	end
	table.sort(list)
	return list
end

-- 種類 shurui の定義（省ける欄は HeitanSetsudan 節の値で埋める）。表に無い種類は nil
function Aura.teigiOf(shurui: string?, params: Params?, kihon: Config.HeitanSetsudanSection?): Teigi?
	local def = if shurui then (params or Config.Aura).Shurui[shurui] else nil
	if not shurui or not def then
		return nil
	end
	local k = kihon or Config.HeitanSetsudan
	return {
		shurui = shurui,
		tag = def.Tag,
		yusen = def.Yusen,
		saki = def.Saki,
		ue = def.Muki == Aura.MUKI.Ue,
		ueNobi = def.UeNobi,
		hikariIro = def.HikariIro,
		hikariTomei = def.HikariTomei,
		fuchiIro = def.FuchiIro,
		fuchiTomei = def.FuchiTomei,
		obiIro = def.ObiIro,
		obiMoyo = def.ObiMoyo,
		obiHayasa = def.ObiHayasa,
		obiHikari = def.ObiHikari,
		obiMaeShuyaku = def.ObiMaeShuyaku,
		obiMaeGenin = def.ObiMaeGenin,
		obiHabaUe = def.ObiHabaUe or k.ObiHabaUe,
		obiHabaShita = def.ObiHabaShita or k.ObiHabaShita,
		obiTomeiShuyaku = def.ObiTomeiShuyaku or k.ObiTomeiShuyaku,
		obiTomeiGenin = def.ObiTomeiGenin or k.ObiTomeiGenin,
		tsubuTexture = def.TsubuTexture,
		tsubuIro = def.TsubuIro,
		tsubuIroSaki = def.TsubuIroSaki or def.TsubuIro,
		tsubuHikari = def.TsubuHikari,
		tsubuRate = def.TsubuRate,
		tsubuRateHikui = def.TsubuRateHikui,
		tsubuTomei = def.TsubuTomei,
		tsubuSize = def.TsubuSize or k.TsubuSize,
		tsubuSizeSaki = def.TsubuSizeSaki,
		tsubuSpeedMin = def.TsubuSpeedMin or k.TsubuSpeedMin,
		tsubuSpeedMax = def.TsubuSpeedMax or k.TsubuSpeedMax,
		tsubuLifeMin = def.TsubuLifeMin or k.TsubuLifeMin,
		tsubuLifeMax = def.TsubuLifeMax or k.TsubuLifeMax,
		tsubuSpread = def.TsubuSpread or k.TsubuSpread,
		tsubuGravity = def.TsubuGravity or k.TsubuGravity,
		obiKasane = def.ObiKasane or {},
		wa = def.Wa,
		akari = def.Akari,
		obiBunkatsu = def.ObiBunkatsu or 1,
		obiAkarusa = def.ObiAkarusa or 1,
	}
end

-- 種類 shurui の体に付けるタグ。表に無い種類は nil
function Aura.tagOf(shurui: string?, params: Params?): string?
	local def = if shurui then (params or Config.Aura).Shurui[shurui] else nil
	return if def then def.Tag else nil
end

-- 体に付いている種類の並び tsuiteiru から、出す種類を 1 つ選ぶ（Yusen の大きいほう。同じなら名前の順で先）。
-- 表に無い種類は数えない。1 つも無ければ nil
function Aura.erabu(tsuiteiru: { string }, params: Params?): string?
	local hyo = (params or Config.Aura).Shurui
	local best: string? = nil
	for _, shurui in tsuiteiru do
		local def = hyo[shurui]
		if def then
			local ima = if best then hyo[best] else nil
			if not best or not ima or def.Yusen > ima.Yusen or (def.Yusen == ima.Yusen and shurui < best) then
				best = shurui
			end
		end
	end
	return best
end

-- 全身の縁取りの枠を渡す順（HeitanSetsudan.hikariSentaku の juni。小さいほうが先）。先に取る種類（Saki）は、体の順 juni
-- （HeitanSetsudan.JUNI。自分 1・ほかのプレイヤー 2・将 3・下忍 4）より前の 0
function Aura.juniOf(teigi: Teigi, juni: number): number
	return if teigi.saki then 0 else juni
end

-- 全身のオーラの形。atama は足の裏から頭頂までの高さ（武器を含めない）、ashi は HumanoidRootPart の中心から足の裏までの
-- 深さ。落ちる種類は、帯が足の裏から頭頂まで（上へ余白を足さない）、粒は顔の下から出す（HeitanSetsudan.auraKeiOf と同じ）。
-- 立ちのぼる種類は、帯の上端を頭頂より UeNobi 上へ伸ばし、粒は足元から出す
function Aura.keiOf(teigi: Teigi, atama: number, ashi: number, kihon: Config.HeitanSetsudanSection?): Kei
	local k = kihon or Config.HeitanSetsudan
	local takasa = math.clamp(atama, 1, k.AuraTakasaMax)
	local atamaY = takasa - ashi
	local ueY = atamaY + teigi.ueNobi
	return {
		takasa = takasa,
		ueY = ueY,
		shitaY = -ashi,
		tsubuY = if teigi.ue then -ashi + teigi.tsubuSize / 2 else atamaY - takasa * k.KaoWariai,
		habaUe = takasa * teigi.obiHabaUe,
		habaShita = takasa * teigi.obiHabaShita,
	}
end

-- 帯の模様を流す速さ（Beam.TextureSpeed。帯は頭の側から足元の側へ張るので、正で落ち、負で立ちのぼる）
function Aura.obiHayasaOf(teigi: Teigi): number
	return if teigi.ue then -teigi.obiHayasa else teigi.obiHayasa
end

-- 重ねる帯などの模様を速さ hayasa で流す時の Beam.TextureSpeed（向きは種類の Muki。落ちる種類は正、立ちのぼる種類は負）
function Aura.nagareOf(teigi: Teigi, hayasa: number): number
	return if teigi.ue then -hayasa else hayasa
end

-- 足元の輪の形（種類に輪が無ければ nil）。kei は keiOf の形。輪は足の裏から Uki だけ浮かせる
function Aura.waKeiOf(teigi: Teigi, kei: Kei): WaKei?
	local wa = teigi.wa
	if not wa then
		return nil
	end
	return { y = kei.shitaY + wa.Uki, soto = wa.Hankei, uchi = math.max(wa.Hankei - wa.Futosa, 0) }
end

-- 足元の輪を出すか。dasu はその体のオーラを出しているか（帯と同じ。倒れた体・戦闘の画面の外では出さない）、hokaNoHikari は
-- 体に別の光（将の予兆・構え・鬼神化・当たり）が付いているか。別の光の間は縁取りと同じく止めて、足元の予兆の範囲を読ませる
function Aura.waDasuKa(dasu: boolean, hokaNoHikari: boolean): boolean
	return dasu and not hokaNoHikari
end

-- 粒の加速の縦の向き（スタッド毎秒毎秒。落ちる種類は下へ、立ちのぼる種類は上へ）
function Aura.tsubuKasokuOf(teigi: Teigi): number
	return if teigi.ue then teigi.tsubuGravity else -teigi.tsubuGravity
end

-- 粒を少ないほうの数にするか。omoi は重い端末か（Tanmatsu.omoiOf）、gashitsu は画質の設定（1〜10。0 は自動で、分からない）
function Aura.hikuiKa(omoi: boolean, gashitsu: number, params: Params?): boolean
	local p = params or Config.Aura
	return omoi or (gashitsu >= 1 and gashitsu <= p.HikuiGashitsu)
end

-- 粒の 1 秒の数
function Aura.tsubuRateOf(teigi: Teigi, hikui: boolean): number
	return if hikui then teigi.tsubuRateHikui else teigi.tsubuRate
end

-- 全身の縁取りを出すか。waku は枠を渡されているか、hokaNoHikari は体に別の光（将の予兆・構え・鬼神化・当たり）が
-- 付いているか。別の光の間は止めてそちらを見せる
function Aura.fuchiDasuKa(waku: boolean, hokaNoHikari: boolean): boolean
	return waku and not hokaNoHikari
end

-- 現れの演出の種類 shurui の定義。表に無い種類は nil
function Aura.arawareOf(shurui: string?, params: Params?): Config.AuraAraware?
	return if shurui then (params or Config.Aura).Araware[shurui] else nil
end

-- 現れの演出の粒の数
function Aura.arawareTsubuOf(araware: Config.AuraAraware, hikui: boolean): number
	return if hikui then araware.TsubuKazuHikui else araware.TsubuKazu
end

local function iroKa(iro: unknown): boolean
	if type(iro) ~= "table" then
		return false
	end
	local list = iro :: { unknown }
	if #list ~= 3 then
		return false
	end
	for _, value in list do
		if type(value) ~= "number" or value < 0 or value > 255 then
			return false
		end
	end
	return true
end

local function oresenKa(oresen: { { number } }): boolean
	if #oresen < 2 or oresen[1][1] ~= 0 or oresen[#oresen][1] ~= 1 then
		return false
	end
	for index, ten in oresen do
		if #ten ~= 2 or ten[2] < 0 or ten[2] > 1 or (index > 1 and ten[1] <= oresen[index - 1][1]) then
			return false
		end
	end
	return true
end

-- 表の検査。問題の文の並びを返す（無ければ空）。タグの重なり・向きの名前・色・透明度の折れ線・粒の数
function Aura.kensa(params: Params?, kihon: Config.HeitanSetsudanSection?): { string }
	local p = params or Config.Aura
	local mondai = {}
	local tagMoto: { [string]: string } = {}
	for _, shurui in Aura.shuruiList(p) do
		local def = p.Shurui[shurui]
		local teigi = Aura.teigiOf(shurui, p, kihon) :: Teigi
		if def.Tag == "" or def.Tag == Aura.ARAWARE_TAG then
			table.insert(mondai, `種類 {shurui} のタグ {def.Tag} が使えない`)
		elseif tagMoto[def.Tag] then
			table.insert(mondai, `種類 {shurui} のタグ {def.Tag} が {tagMoto[def.Tag]} と重なる`)
		end
		tagMoto[def.Tag] = shurui
		if def.Muki ~= Aura.MUKI.Shita and def.Muki ~= Aura.MUKI.Ue then
			table.insert(mondai, `種類 {shurui} の向き {def.Muki} が Shita でも Ue でもない`)
		end
		for name, iro in
			{
				HikariIro = teigi.hikariIro,
				FuchiIro = teigi.fuchiIro,
				ObiIro = teigi.obiIro,
				TsubuIro = teigi.tsubuIro,
				TsubuIroSaki = teigi.tsubuIroSaki,
			} :: { [string]: { number } }
		do
			if not iroKa(iro) then
				table.insert(mondai, `種類 {shurui} の色 {name} が赤・緑・青（0〜255）の 3 つでない`)
			end
		end
		for name, oresen in
			{
				ObiTomeiShuyaku = teigi.obiTomeiShuyaku,
				ObiTomeiGenin = teigi.obiTomeiGenin,
				TsubuTomei = teigi.tsubuTomei,
			} :: { [string]: { { number } } }
		do
			if not oresenKa(oresen) then
				table.insert(
					mondai,
					`種類 {shurui} の折れ線 {name} が 0 から 1 まで順に並んでいない`
				)
			end
		end
		if teigi.tsubuRateHikui <= 0 or teigi.tsubuRateHikui > teigi.tsubuRate then
			table.insert(
				mondai,
				`種類 {shurui} の少ないほうの粒の数が 0 以下か、ふつうの数より多い`
			)
		end
		if teigi.ueNobi < 0 or (not teigi.ue and teigi.ueNobi ~= 0) then
			table.insert(mondai, `種類 {shurui} の UeNobi が負か、落ちる種類なのに 0 でない`)
		end
		for index, kasane in teigi.obiKasane do
			if
				not iroKa(kasane.Iro)
				or not oresenKa(kasane.Tomei)
				or kasane.HabaUe <= 0
				or kasane.HabaShita <= 0
				or kasane.Moyo <= 0
				or kasane.Hayasa <= 0
				or kasane.Hikari < 0
				or kasane.Hikari > 1
			then
				table.insert(
					mondai,
					`種類 {shurui} の重ねる帯 {index} の色・折れ線・幅・模様・速さ・光のどれかが範囲の外`
				)
			end
		end
		local wa = teigi.wa
		if
			wa
			and (
				not iroKa(wa.Iro)
				or wa.Tomei < 0
				or wa.Tomei >= 1
				or wa.Futosa <= 0
				or wa.Hankei <= wa.Futosa
				or wa.Uki < 0
			)
		then
			table.insert(
				mondai,
				`種類 {shurui} の足元の輪の色・透明度・半径・幅・高さのどれかが範囲の外`
			)
		end
		local akari = teigi.akari
		if akari and (not iroKa(akari.Iro) or akari.Akarusa <= 0 or akari.Todoku <= 0 or akari.Todoku > 60) then
			table.insert(
				mondai,
				`種類 {shurui} の明かりの色・明るさ・届く距離のどれかが範囲の外`
			)
		end
	end
	for shurui, araware in p.Araware do
		if not iroKa(araware.ShinIro) or not iroKa(araware.SotoIro) then
			table.insert(mondai, `現れの演出 {shurui} の色が赤・緑・青（0〜255）の 3 つでない`)
		end
		if araware.TsubuKazuHikui <= 0 or araware.TsubuKazuHikui > araware.TsubuKazu then
			table.insert(
				mondai,
				`現れの演出 {shurui} の少ないほうの粒の数が 0 以下か、ふつうの数より多い`
			)
		end
		if araware.Byo <= 0 or araware.Byo >= p.ArawareNokoru then
			table.insert(mondai, `現れの演出 {shurui} の秒が、目印を残す秒より長い`)
		end
	end
	return mondai
end

return Aura
