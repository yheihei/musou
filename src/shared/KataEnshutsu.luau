--!strict
-- 人物の型の見た目の計算（#194 の本人の依頼 2026-11-24「岩爺・咲耶・狐白の無双に各人らしい明瞭な軌跡・飛翔体。岩爺チャージは
-- 幻術だと分かる派手な表現。通常カメラで攻撃予兆・当たりを見失わないこと、判定・ダメージは維持、既存素材優先」）。
-- 型の定義の Enshutsu（Config.luau の KataEnshutsuDef）から、当たりごとの弧・手裏剣・柱の並びと、広がり方、術の陣の大きさを
-- 決める。描くのはクライアントの KataEnshutsuController。判定には関わらない（サーバーは読まない）。
--
-- - 大きさの基準は、型の最初の判定の形の半径（hankeiOf）。どの見た目もこの半径の中に収め、判定の外へ描かない
--   （見た目が届く所と当たる所をそろえる。予兆の円の縁と、広がりきった輪の縁が重なる）
-- - 当たりの見た目は、判定の時刻に出し、次の判定までに広がりきる（Nobi は判定の間隔より短い。KataEnshutsu.spec.luau）
-- - 術の陣は、予備動作の JIN_TODOKU の割合までに判定の半径へ届き、当たりまでその大きさで回り続ける
--   （溜めの後半は、当たる範囲がそのまま見えている）
-- - 型の速さ（#426。将の強さの組で型を速く出す。KataHayasa.luau）が 1 でない個体の型は、見た目が持つ秒のうち Nokori・
--   GamenByo・ShimeMachi を同じ速さで縮めた写しで描く（hayasaDe）。当たりの後に届く秒 Nobi は縮めない（飛ぶ物の速さは
--   変えない。#426 の PM判断 2026-12-08 13:15。飾りの先は、速さ 1 と同じく当たりから Nobi 秒で届く）。型の表（Config）は書き換えない

local Config = require("./Config")

local KataEnshutsu = {}

-- 型の見た目を描く体の入れ物（workspace の子の名前）。上忍・首領の個体（JoninKotai）と、付いてくる人物（Tsuiju。Tsuiju.FOLDER。#575）。
-- どちらの体も、型を出す間は Kusari.KATA・BAI・AT を書き、描き手は入れ物で分けずに同じ口で描く
KataEnshutsu.KOTAI_FOLDERS = { "JoninKotai", "Tsuiju" }

export type Def = Config.KataEnshutsuDef

-- 弧と手裏剣の向きを、当たりごとにずらす角度（黄金角。同じ向きがくり返さない）
local OUGON = math.rad(137.5)
-- 斬撃の弧の傾き（当たりごとに左右へ振る。締めは水平）
local KO_KATAMUKI = math.rad(14)
-- 斬撃の弧の高さ（足もとから。当たりごとに 3 段をくり返す）。周りを囲む下忍の頭（全高 5 ほど）に隠れない高さにする
-- （2026-11-24 の Studio で、胴の高さの弧は味方拠点の人混みの中に埋もれて見えなかった）
local KO_TAKASA = { 4.4, 5.6, 3.6 }
-- 当たりの見た目が広がり始める、半径に対する割合
local HAJIME_WARIAI = 0.3
-- 柱の立つ範囲（半径に対する割合）
local HASHIRA_UCHI = 0.3
local HASHIRA_SOTO = 0.88
-- 術の陣が判定の半径へ届く、予備動作に対する割合と、陣の回る速さ（ラジアン/秒）、鬼火の巡る速さ（始めと終わり）
local JIN_TODOKU = 0.6
local JIN_MAWARI = math.rad(50)
local ONIBI_HAJIME = math.rad(120)
local ONIBI_OWARI = math.rad(420)
-- 鬼火の巡る半径（判定の半径に対する割合。始めと終わり）
local ONIBI_UCHI = 0.22
local ONIBI_SOTO = 0.5

-- 速さごとに縮めた見た目の定義（元の定義 → 速さ → 写し。元の定義が捨てられたら一緒に捨てる）
local hayasaNoUtsushi: { [Def]: { [number]: Def } } = setmetatable({}, { __mode = "k" }) :: any

-- 型の見た目の定義 def の、見た目が持つ秒（消える秒 Nokori・画面の色の秒 GamenByo・網が締まり始めるまでの秒 ShimeMachi）を
-- 型の速さ hayasa で割った写し（#426）。当たりの見た目の届く秒 Nobi と、大きさ・数・色・強さは同じ（飛ぶ物・広がる飾りの
-- 速さを変えない）。速さが 1・無い・正でないなら def をそのまま返す。同じ定義と速さには同じ写しを返す（毎フレーム呼んでも作り直さない）
function KataEnshutsu.hayasaDe(def: Def, hayasa: number?): Def
	if not hayasa or hayasa == 1 or hayasa <= 0 then
		return def
	end
	local hyo = hayasaNoUtsushi[def]
	if not hyo then
		hyo = {}
		hayasaNoUtsushi[def] = hyo
	end
	local utsushi = hyo[hayasa]
	if not utsushi then
		utsushi = table.clone(def)
		utsushi.Nokori = def.Nokori / hayasa
		utsushi.GamenByo = def.GamenByo / hayasa
		utsushi.ShimeMachi = if def.ShimeMachi then def.ShimeMachi / hayasa else nil
		hyo[hayasa] = utsushi
	end
	return utsushi
end

-- 型の定義の、見た目の大きさの基準にする半径（最初の判定の形の Radius）。半径の無い形は、前へ届く長さ（箱の Range、
-- 直線の Length。#294〜#298 の甲賀の敵将の帯と直線の型）。判定の無い型は、置く当たり（Oki。#696）の形から読む。どれも無い形なら nil
function KataEnshutsu.hankeiOf(def: Config.KataDef): number?
	local hit = def.Hits[1] or (if def.Oki then def.Oki.Atari else nil)
	local shape = if hit then hit.Shape :: any else nil
	local radius = if shape then shape.Radius or shape.Range or shape.Length else nil
	return if type(radius) == "number" and radius > 0 then radius else nil
end

-- 当たりの時刻の並び times（昇順。型を出し始めてからの秒）のうち、mae より後で ima 以下のものの番号（1 から）。
-- 遅れて見え始めた型（ima が当たりより okure 秒より後）の古い当たりは返さない
function KataEnshutsu.kitaAtari(times: { number }, mae: number, ima: number, okure: number): { number }
	local result: { number } = {}
	for ban, at in times do
		if at > mae and at <= ima and ima - at <= okure then
			table.insert(result, ban)
		end
	end
	return result
end

-- 当たりから t 秒の、広がりの割合（HAJIME_WARIAI から 1 へ。Nobi 秒で届く。始めが速い）と濃さ（Nobi までは 1、
-- その後 Nokori 秒で 0 へ）。消えた後は nil
function KataEnshutsu.hirogariOf(def: Def, t: number): (number?, number?)
	if t < 0 or t > def.Nobi + def.Nokori then
		return nil, nil
	end
	local a = math.clamp(t / def.Nobi, 0, 1)
	local susumi = 1 - (1 - a) ^ 2
	local kosa = if t <= def.Nobi then 1 else 1 - (t - def.Nobi) / def.Nokori
	return HAJIME_WARIAI + (1 - HAJIME_WARIAI) * susumi, math.clamp(kosa, 0, 1)
end

-- 当たりの見た目が残る長さ（秒）
function KataEnshutsu.nagasaOf(def: Def): number
	return def.Nobi + def.Nokori
end

export type Ko = { hajime: number, hiraki: number, katamuki: number, takasa: number }

-- 斬撃の弧（Zangeki）。kazu 回のうち ban 回目の、弧の真ん中の向き（型の向きからのラジアン）、開き、傾き、足もとからの高さ。
-- 開きは Kazu 度。締め（最後）は水平のひと回り
function KataEnshutsu.koOf(def: Def, ban: number, kazu: number): Ko
	if ban >= kazu then
		return { hajime = 0, hiraki = math.pi * 2, katamuki = 0, takasa = KO_TAKASA[1] }
	end
	return {
		hajime = ((ban - 1) * OUGON) % (math.pi * 2),
		hiraki = math.rad(def.Kazu),
		katamuki = if ban % 2 == 1 then KO_KATAMUKI else -KO_KATAMUKI,
		takasa = KO_TAKASA[(ban - 1) % #KO_TAKASA + 1],
	}
end

-- 放射に飛ぶ手裏剣（Shuriken）。kazu 回のうち ban 回目に飛ぶ向き（型の向きからのラジアン）の並び。1 回に Kazu 枚で、
-- 回ごとに半刻みずらす（前の回の間を埋める）。締めは倍の枚数
function KataEnshutsu.shurikenMukiOf(def: Def, ban: number, kazu: number): { number }
	local mai = math.max(math.floor(def.Kazu), 1)
	if ban >= kazu then
		mai *= 2
	end
	local kizami = math.pi * 2 / mai
	local zure = if ban % 2 == 0 then kizami / 2 else 0
	local result: { number } = {}
	for index = 1, mai do
		result[index] = (index - 1) * kizami + zure
	end
	return result
end

-- 闇の柱（Shikkoku）。ban 回目に立つ柱の、中心からの位置（半径 hankei の中。Kazu 本。締めは倍）
function KataEnshutsu.hashiraOf(def: Def, ban: number, kazu: number, hankei: number): { { x: number, z: number } }
	local hon = math.max(math.floor(def.Kazu), 1)
	if ban >= kazu then
		hon *= 2
	end
	local result: { { x: number, z: number } } = {}
	for index = 1, hon do
		local kakudo = (ban * 2.3 + index) * OUGON
		local wariai = HASHIRA_UCHI + (HASHIRA_SOTO - HASHIRA_UCHI) * math.sqrt((index - 0.5) / hon)
		result[index] = { x = math.cos(kakudo) * hankei * wariai, z = math.sin(kakudo) * hankei * wariai }
	end
	return result
end

export type Jin = { wa: number, kakudo: number, onibi: number, onibiKakudo: number }

-- 術の陣（Genjutsu）。予備動作 yobi 秒の型の、出し始めてから t 秒の、陣の半径の割合（0 から。予備動作の JIN_TODOKU までに 1 へ
-- 届き、当たりまで 1 のまま）、陣を回した角度、鬼火の巡る半径の割合と角度（だんだん速く、外へ）
function KataEnshutsu.jinOf(yobi: number, t: number): Jin
	local a = if yobi > 0 then math.clamp(t / yobi, 0, 1) else 1
	local todoku = math.clamp(a / JIN_TODOKU, 0, 1)
	local wa = 1 - (1 - todoku) ^ 2
	-- 巡る角度は、速さを始めから終わりへ一定の割合で上げた積分
	local sokudo = ONIBI_HAJIME + (ONIBI_OWARI - ONIBI_HAJIME) * a / 2
	local keika = math.max(t, 0)
	return {
		wa = wa,
		kakudo = keika * JIN_MAWARI,
		onibi = ONIBI_UCHI + (ONIBI_SOTO - ONIBI_UCHI) * a,
		onibiKakudo = math.min(keika, yobi) * sokudo,
	}
end

-- 締めの当たりから t 秒の、画面の色の重み（0〜Gamen）。当たりの中心から kyori 離れたプレイヤーの画面。半径 hankei の
-- 1.3 倍より外では 0。すぐ最大になり、GamenByo 秒で 0 へ戻る
function KataEnshutsu.gamenOf(def: Def, t: number, kyori: number, hankei: number): number
	if def.Gamen <= 0 or def.GamenByo <= 0 or t < 0 or t >= def.GamenByo or kyori > hankei * 1.3 then
		return 0
	end
	return def.Gamen * (1 - t / def.GamenByo) ^ 2
end

-- カメラから見て、地面の位置 (x, z) に立つ見た目が、操作キャラの手前に重なる度合い（0〜1。#307）。水平の位置だけで見る。
-- カメラ (cameraX, cameraZ) から操作キャラ (charaX, charaZ) へ引いた線分からの距離が haba 以下なら 1、haba の 2 倍以上なら 0、
-- 間は直線でつなぐ。カメラの後ろと、操作キャラより TEMAE_OKU を超えて奥に立つ見た目は 0（操作キャラの向こうに見えるだけで、
-- 体を隠さない）。描き手は、これが大きい見た目の部品を透かして、操作キャラの体と足元の予兆を隠さない
local TEMAE_OKU = 0.5
function KataEnshutsu.temaeOf(
	cameraX: number,
	cameraZ: number,
	charaX: number,
	charaZ: number,
	x: number,
	z: number,
	haba: number
): number
	local dx, dz = charaX - cameraX, charaZ - cameraZ
	local nagasa = math.sqrt(dx * dx + dz * dz)
	if nagasa < 0.01 or haba <= 0 then
		return 0
	end
	local px, pz = x - cameraX, z - cameraZ
	local susumi = (px * dx + pz * dz) / nagasa
	if susumi < 0 or susumi > nagasa + TEMAE_OKU then
		return 0
	end
	local hanare = math.abs(px * dz - pz * dx) / nagasa
	return math.clamp((haba * 2 - hanare) / haba, 0, 1)
end

return KataEnshutsu
