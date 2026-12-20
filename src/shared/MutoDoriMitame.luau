--!strict
-- 石舟斎の奥義の見た目の形と予定（#141 #106 の PM判断 2026-11-02 17:53「見た目だけ半球にして命中範囲と食い違わせない」。識別子の MutoDori は
-- 前の名前の無刀取りのまま。画面の名前は Characters.ougiNames）。
-- 判定（Config.luau の Ougi 節の Timelines.MutoDori。見た目 Hankyu の足もとの半球）から、輪郭（地際の輪と奥側の薄い弧）と、判定ごとに
-- 走る斬撃の弧を決める。描くのはクライアントの MutoDoriController で、判定と命中はサーバーだけが決める。位置は足もとからの vector で
-- 返し、Roblox の API は使わない。値は Config.luau の MutoDoriMitame 節
--
-- - 半球の半径は判定の半球の半径そのもので、別に持たない（hankeiOf）。半球の面そのものは描かず、輪郭は地際の輪（rinkakuOf）と、
--   カメラから見て奥側の面に載るごく薄い弧（okuKoOf）だけ（#582。前は水色の半透明の面と足もとの板と、均一な線の骨組みで、部品に見えた）
-- - 判定の時刻にそのまま弧を走らせる（yoteiOf）。Repeat を変えれば弧の拍も一緒に変わる
-- - 弧は外の光の太さの半分まで含めて判定の半径の中に、線の中心は足もとより上に収め、見た目で判定の外まで届くように見せない
--   （koOf）。打ち上げの弧は打ち上げの半径に収める（打ち上げるのは内側だけ。Timelines.MutoDori のコメント）
-- - 同時に走る弧の数は、1回の奥義で先に作る部品の数（Config の KoMax）を超えない。超えた弧は出さない
-- - 最後の一撃は、半球の中心を通る角度の違う大きな斬撃（Shime.Kiri）が一斉に走り、その交わる所（kosaOf）が一瞬白く光る
-- - 連斬の間は刀を半球状に振り回す（kenOf。本人の 2026-11-03「剣を半球状に振り回すやつ」）。体を回しながら刀の仰角を上げ下げし、切っ先の光は
--   判定の半球の面まで届いて（kenSakiOf）面をなぞる

local ActionState = require("./ActionState")
local Config = require("./Config")

local MutoDoriMitame = {}

-- 判定の見た目の名前（Config.luau の判定の Mitame）
MutoDoriMitame.MITAME = "Hankyu" :: Config.Mitame

export type UchiKind = "Uchiage" | "Ren" | "Shime"

-- 判定1つの予定。at は行動の開始からの秒、hankei はその判定の半径、bangou は1から数えた判定の番号
export type Uchi = {
	at: number,
	kind: UchiKind,
	hankei: number,
	bangou: number,
}

-- 円の一部。足もとからの中心 chushin、面の2つの軸（単位ベクトル）、半径、角度の始めと終わり（ラジアン。始めから終わりへ進む）
export type En = {
	chushin: vector,
	jiku1: vector,
	jiku2: vector,
	hankei: number,
	kara: number,
	made: number,
}

-- 走る弧1本。太さの Haba は芯、KasaHaba は外の光（スタッド）。nokori は走り出してから消えるまでの秒
export type Ko = En & {
	haba: number,
	kasaHaba: number,
	nokori: number,
}

-- 刀を振り回す間の区間（行動の開始からの秒）
export type KenKukan = {
	hajime: number,
	owari: number,
}

-- 刀の様子。karada は体の水平の回転（体の正面から右回り。ラジアン）、kakudo は刀の水平の向き（体の正面の向きを 0 に右回り）、gyokaku は
-- 刀の仰角（ラジアン）、omomi は腕を書く重み（0〜1）
export type KenJotai = {
	karada: number,
	kakudo: number,
	gyokaku: number,
	omomi: number,
}

local UP = vector.create(0, 1, 0)
local ZERO = vector.create(0, 0, 0)

local function suihei(kakudo: number): vector
	return vector.create(math.cos(kakudo), 0, math.sin(kakudo))
end

-- タイムライン timeline の見た目 Hankyu の判定の予定を、早い順に返す。打ち上げは Uchiage、吹き飛びは Shime、ほかは Ren
function MutoDoriMitame.yoteiOf(timeline: ActionState.Timeline): { Uchi }
	local list: { Uchi } = {}
	for _, scheduled in ActionState.hits(timeline) do
		local hit = scheduled.hit
		if hit.Mitame == MutoDoriMitame.MITAME then
			local kind: UchiKind = if hit.Reaction == "Launch"
				then "Uchiage"
				elseif hit.Reaction == "Knockback" then "Shime"
				else "Ren"
			table.insert(list, {
				at = scheduled.at,
				kind = kind,
				hankei = hit.Shape.Radius :: number,
				bangou = #list + 1,
			})
		end
	end
	return list
end

-- 半球の半径（見た目 Hankyu の判定の半径の一番大きいもの）。そういう判定が無ければ nil
function MutoDoriMitame.hankeiOf(timeline: ActionState.Timeline): number?
	local hankei: number? = nil
	for _, uchi in MutoDoriMitame.yoteiOf(timeline) do
		if hankei == nil or uchi.hankei > hankei then
			hankei = uchi.hankei
		end
	end
	return hankei
end

-- 連斬の振りの音を鳴らす時刻（行動の開始からの秒）。連斬の判定の OtoKankaku 回に1回、最初の連斬から
function MutoDoriMitame.otoOf(timeline: ActionState.Timeline): { number }
	local kankaku = Config.MutoDoriMitame.OtoKankaku
	local list: { number } = {}
	local count = 0
	for _, uchi in MutoDoriMitame.yoteiOf(timeline) do
		if uchi.kind == "Ren" then
			if count % kankaku == 0 then
				table.insert(list, uchi.at)
			end
			count += 1
		end
	end
	return list
end

-- 判定の予定 yotei から、刀を振り回す区間を返す。連斬が無ければ nil
function MutoDoriMitame.kenKukanOf(yotei: { Uchi }): KenKukan?
	local def = Config.MutoDoriMitame.Ken
	local saigo: number? = nil
	for _, uchi in yotei do
		if uchi.kind == "Ren" then
			saigo = uchi.at
		end
	end
	if not saigo or not yotei[1] then
		return nil
	end
	return { hajime = yotei[1].at - def.Mae, owari = saigo + def.Ato }
end

-- 区間 kukan の間の秒 keika の刀の様子。区間の外では nil（体は回り切っているので書かなくてよい）
function MutoDoriMitame.kenOf(kukan: KenKukan, keika: number): KenJotai?
	if keika < kukan.hajime or keika >= kukan.owari then
		return nil
	end
	local def = Config.MutoDoriMitame.Ken
	local p = (keika - kukan.hajime) / (kukan.owari - kukan.hajime)
	-- 回し始めと回し終わりをなめらかにし、終わりで体の向きがちょうど元へ戻る
	local karada = 2 * math.pi * def.Kaiten * p * p * (3 - 2 * p)
	local nami = (1 - math.cos(2 * math.pi * def.Nami * p)) / 2
	local gyokaku = math.rad(def.Hiku + (def.Taka - def.Hiku) * nami)
	local ire = def.Ire / (kukan.owari - kukan.hajime)
	return {
		karada = karada,
		kakudo = karada + math.rad(def.UdeKakudo),
		gyokaku = gyokaku,
		omomi = math.clamp(math.min(p, 1 - p) / ire, 0, 1),
	}
end

-- 刀の向きの単位ベクトル（x は体の右、y は上、z は体の後ろ。足もとからの位置と同じ向き）
function MutoDoriMitame.kenMukiOf(jotai: KenJotai): vector
	local cosG = math.cos(jotai.gyokaku)
	return vector.create(math.sin(jotai.kakudo) * cosG, math.sin(jotai.gyokaku), -math.cos(jotai.kakudo) * cosG)
end

-- 手の位置 te（足もとから）から向き muki へ伸ばした光の刃の先が、半径 hankei の半球の面に届く位置（足もとから）。手が面の外なら手の位置
function MutoDoriMitame.kenSakiOf(te: vector, muki: vector, hankei: number): vector
	local b = vector.dot(te, muki)
	local c = vector.dot(te, te) - hankei * hankei
	if c >= 0 then
		return te
	end
	return te + muki * (-b + math.sqrt(b * b - c))
end

-- 円 en の割合 u（0 が始め、1 が終わり）の点（足もとから）
function MutoDoriMitame.tenOf(en: En, u: number): vector
	local kakudo = en.kara + (en.made - en.kara) * u
	return en.chushin + (en.jiku1 * math.cos(kakudo) + en.jiku2 * math.sin(kakudo)) * en.hankei
end

-- 円 en の割合 u の進む向き（単位ベクトル）
function MutoDoriMitame.sessenOf(en: En, u: number): vector
	local kakudo = en.kara + (en.made - en.kara) * u
	local fugo = if en.made >= en.kara then 1 else -1
	return (en.jiku1 * -math.sin(kakudo) + en.jiku2 * math.cos(kakudo)) * fugo
end

-- 円 en の面の向き（単位ベクトル）
function MutoDoriMitame.menOf(en: En): vector
	return vector.cross(en.jiku1, en.jiku2)
end

-- 円 en の割合 u0 から u1 までを Beam の曲がりで描くときの、両端の曲がりの長さ（円弧に沿う3次のベジェの制御点の距離）
function MutoDoriMitame.kyokuOf(en: En, u0: number, u1: number): number
	local kakudo = math.abs(en.made - en.kara) * math.abs(u1 - u0)
	return 4 / 3 * math.tan(kakudo / 4) * en.hankei
end

-- 輪郭の地際の輪。地面の少し上（WaAge）を回る、半径 hankei の輪を Rinkaku.Bun 本に分けた円の一部。帯の幅 haba の半分を引いて
-- 判定の半径に収める
function MutoDoriMitame.rinkakuOf(hankei: number, haba: number): { En }
	local all = Config.MutoDoriMitame
	local bun = all.Rinkaku.Bun
	local age = all.WaAge
	local soto = hankei - haba / 2
	local list: { En } = {}
	for index = 1, bun do
		table.insert(list, {
			chushin = UP * age,
			jiku1 = suihei(0),
			jiku2 = suihei(math.pi / 2),
			hankei = math.sqrt(math.max(soto * soto - age * age, 0)),
			kara = 2 * math.pi * (index - 1) / bun,
			made = 2 * math.pi * index / bun,
		})
	end
	return list
end

-- 輪郭の奥側の弧。カメラから半球の中心への水平の向き mukou（単位ベクトル）に対して、左右の地際から頂の近くを越える、半径 hankei の
-- 半球の面に載る大きな円の上半分を、奥へ keisha 度倒して2つに分けた円の一部（カメラの側の面には描かない）
function MutoDoriMitame.okuKoOf(hankei: number, mukou: vector, keisha: number): { En }
	local k = math.rad(keisha)
	local yoko = vector.normalize(vector.cross(UP, mukou))
	local ue = UP * math.cos(k) + mukou * math.sin(k)
	local list: { En } = {}
	for index = 1, 2 do
		table.insert(list, {
			chushin = ZERO,
			jiku1 = yoko,
			jiku2 = ue,
			hankei = hankei,
			kara = math.pi / 2 * (index - 1),
			made = math.pi / 2 * index,
		})
	end
	return list
end

-- 円 en を、真ん中を残して長さの割合 nokosu まで縮めた円の一部（輪郭が切れて消える時に、隣との間を開ける）
function MutoDoriMitame.kiruOf(en: En, nokosu: number): En
	local naka = (en.kara + en.made) / 2
	local han = (en.made - en.kara) / 2 * math.clamp(nokosu, 0, 1)
	return {
		chushin = en.chushin,
		jiku1 = en.jiku1,
		jiku2 = en.jiku2,
		hankei = en.hankei,
		kara = naka - han,
		made = naka + han,
	}
end

-- 連斬の弧。判定ごとに向きと傾きと半径を順に変え、進む向きを交互にして切り返しに見せる。半径 hankei の半球の内に収める
local function renOf(uchi: Uchi): { Ko }
	local all = Config.MutoDoriMitame
	local def = all.Ren
	local list: { Ko } = {}
	-- 弧の面の上半分（足もとより上）の真ん中に開く
	local kaikaku = math.rad(def.Kaikaku)
	local kara = (math.pi - kaikaku) / 2
	for index = 1, def.Kazu do
		local k = (uchi.bangou - 1) * def.Kazu + index
		local muki = math.rad(k * def.Kaiten)
		local keisha = math.rad(def.Keisha[(k - 1) % #def.Keisha + 1])
		local wariai = def.Hankei[(k - 1) % #def.Hankei + 1]
		local jiku1 = suihei(muki)
		local yoko = vector.create(-math.sin(muki), 0, math.cos(muki))
		local jiku2 = yoko * math.cos(keisha) + UP * math.sin(keisha)
		local gyaku = k % 2 == 0
		table.insert(list, {
			chushin = UP * all.Mune,
			jiku1 = jiku1,
			jiku2 = jiku2,
			hankei = math.min(uchi.hankei * wariai, uchi.hankei - all.Mune - def.KasaHaba / 2),
			kara = if gyaku then kara + kaikaku else kara,
			made = if gyaku then kara else kara + kaikaku,
			haba = def.Haba,
			kasaHaba = def.KasaHaba,
			nokori = def.Nokori,
		})
	end
	return list
end

-- 地面の少し上（WaAge）を回る輪を count 本に分けた弧。足もとからの距離に外の光の太さの半分を足して、判定の半径 hankei に収める
local function waOf(hankei: number, count: number, haba: number, kasaHaba: number, nokori: number): { Ko }
	local list: { Ko } = {}
	local age = Config.MutoDoriMitame.WaAge
	local soto = hankei - kasaHaba / 2
	for index = 1, count do
		table.insert(list, {
			chushin = UP * age,
			jiku1 = suihei(0),
			jiku2 = suihei(math.pi / 2),
			hankei = math.sqrt(soto * soto - age * age),
			kara = 2 * math.pi * (index - 1) / count,
			made = 2 * math.pi * index / count,
			haba = haba,
			kasaHaba = kasaHaba,
			nokori = nokori,
		})
	end
	return list
end

-- 打ち上げの弧。打ち上げの半径の縁の地面を回る輪と、地面から斬り上げる弧
local function uchiageOf(uchi: Uchi): { Ko }
	local def = Config.MutoDoriMitame.Uchiage
	local list = waOf(uchi.hankei, def.WaKazu, def.Haba, def.KasaHaba, def.Nokori)
	local age = Config.MutoDoriMitame.WaAge
	for index = 1, def.NoboriKazu do
		table.insert(list, {
			chushin = UP * age,
			jiku1 = suihei(2 * math.pi * (index - 0.5) / def.NoboriKazu),
			jiku2 = UP,
			hankei = uchi.hankei - def.KasaHaba / 2 - age,
			kara = 0,
			made = math.rad(def.NoboriKakudo),
			haba = def.Haba,
			kasaHaba = def.KasaHaba,
			nokori = def.Nokori,
		})
	end
	return list
end

-- 最後の一撃の弧。半球の中心を通る大きな円の上半分を、Kiri の向き（度）と傾き（度。0 が縦）ごとに、地際から地際へ一斉に走らせる。
-- 外の光の太さの半分まで半径に収める。進む向きは交互
local function shimeOf(uchi: Uchi): { Ko }
	local def = Config.MutoDoriMitame.Shime
	local hankei = uchi.hankei - def.KasaHaba / 2
	local list: { Ko } = {}
	for index, kiri in def.Kiri do
		local muki = math.rad(kiri.Muki)
		local keisha = math.rad(kiri.Keisha)
		local jiku1 = suihei(muki)
		local yoko = vector.create(-math.sin(muki), 0, math.cos(muki))
		local gyaku = index % 2 == 0
		table.insert(list, {
			chushin = ZERO,
			jiku1 = jiku1,
			jiku2 = UP * math.cos(keisha) + yoko * math.sin(keisha),
			hankei = hankei,
			kara = if gyaku then math.pi else 0,
			made = if gyaku then 0 else math.pi,
			haba = def.Haba,
			kasaHaba = def.KasaHaba,
			nokori = def.Nokori,
		})
	end
	return list
end

-- 中心を通る大きな円の弧（chushin が足もと）どうしの、足もとから saitei より高い交わる所（足もとから）。近い所（kankaku より近い）は
-- 1つにまとめ、kazu 個まで。最後の一撃の交わりを光らせる所
function MutoDoriMitame.kosaOf(kos: { Ko }, saitei: number, kankaku: number, kazu: number): { vector }
	local list: { vector } = {}
	for i = 1, #kos do
		for j = i + 1, #kos do
			local a, b = kos[i], kos[j]
			if vector.magnitude(a.chushin) > 1e-6 or vector.magnitude(b.chushin) > 1e-6 then
				continue
			end
			local jiku = vector.cross(MutoDoriMitame.menOf(a), MutoDoriMitame.menOf(b))
			if vector.magnitude(jiku) < 1e-3 then
				continue
			end
			local ten = vector.normalize(jiku) * math.min(a.hankei, b.hankei)
			if ten.y < 0 then
				ten = -ten
			end
			if ten.y < saitei then
				continue
			end
			local chikai = false
			for _, mae in list do
				if vector.magnitude(mae - ten) < kankaku then
					chikai = true
					break
				end
			end
			if not chikai then
				table.insert(list, ten)
				if #list >= kazu then
					return list
				end
			end
		end
	end
	return list
end

-- 判定 uchi で走らせる弧
function MutoDoriMitame.koOf(uchi: Uchi): { Ko }
	if uchi.kind == "Uchiage" then
		return uchiageOf(uchi)
	elseif uchi.kind == "Shime" then
		return shimeOf(uchi)
	end
	return renOf(uchi)
end

-- 走り出してから keika 秒の弧 ko の様子。ato は尾、saki は先の位置（弧の割合）、futosa は太さの倍率。消えた後は nil。
-- 先は Hashiri 秒で減速しながら端へ着き、尾は Okure 秒遅れて同じように追い、太さは消えるまでに 0 へ細る
function MutoDoriMitame.koJotaiOf(ko: Ko, keika: number): (number?, number?, number?)
	if keika < 0 or keika >= ko.nokori then
		return nil, nil, nil
	end
	local def = Config.MutoDoriMitame
	local function kyori(t: number): number
		local x = math.clamp(t / def.Hashiri, 0, 1)
		return 1 - (1 - x) * (1 - x)
	end
	local ato = kyori((keika - def.Okure) * def.Hashiri / math.max(ko.nokori - def.Okure, 1e-6))
	local x = keika / ko.nokori
	return ato, kyori(keika), 1 - x * x
end

-- 輪郭の大きさの倍率（行動の開始からの秒 keika）。発生 startup の間に Hajime の割合から減速しながら 1 へ広げ、最初の判定からは 1
function MutoDoriMitame.domeOkisaOf(keika: number, startup: number): number
	local hajime = Config.MutoDoriMitame.Rinkaku.Hajime
	if startup <= 0 then
		return 1
	end
	local x = math.clamp(keika / startup, 0, 1)
	return hajime + (1 - hajime) * (1 - (1 - x) * (1 - x))
end

-- 輪郭の濃さの倍率（1 が見えている、0 が消えた）。最後の判定の時刻 shimeAt から Kie 秒で消える
function MutoDoriMitame.domeKoiOf(keika: number, shimeAt: number): number
	return 1 - math.clamp((keika - shimeAt) / Config.MutoDoriMitame.Rinkaku.Kie, 0, 1)
end

-- 輪郭の明るさ。判定から sinceUchi 秒で Akarusa から 1 へ戻る。まだ判定が無ければ（nil）1
function MutoDoriMitame.domeAkarusaOf(sinceUchi: number?): number
	if sinceUchi == nil or sinceUchi < 0 then
		return 1
	end
	local def = Config.MutoDoriMitame.Rinkaku
	return 1 + (def.Akarusa - 1) * (1 - math.clamp(sinceUchi / def.AkarusaByo, 0, 1))
end

-- カメラからの距離 kyori の点の太さの倍率。Chikai より近いほど細く、ChikaiHaba まで
function MutoDoriMitame.chikaiHabaOf(kyori: number): number
	local def = Config.MutoDoriMitame
	return math.clamp(kyori / def.Chikai, def.ChikaiHaba, 1)
end

return MutoDoriMitame
