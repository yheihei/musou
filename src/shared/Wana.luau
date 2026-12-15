--!strict
-- 敵の罠（#270 の PM判断 2026-12-04 13:20。伊賀3 の確定の「敵の罠」）。罠 = 地域 + 壊せる置物。Roblox の API は使わない。
-- 動かすのは WanaService、値は Config.luau の Wana 節。
--
-- - 地域は配置の大火計地域（Haichi.luau の daikakeiChiiki の id）。発動の効果は今ある秘計（hikei）を敵軍の側で、地域の中心で使う
--   （HikeiService.useAt。予兆・知らせは秘計の入口のまま。敵軍の大火計は 2 秒の予兆。#269）
-- - 置物は地域の外に置く（okimono は地域の中心からのずれ。地域の中に置くと、壊しに近づくだけで発動する。check で確かめる）。
--   攻める側（味方の本陣の側）から地域に入る前に寄れる道の脇に置く。道の障壁の足場の口（道とのつなぎ目）が地域の外になる
--   （#282。Okiba.spec.luau）
-- - 置物が残っている（kakatte）間に、味方軍の部隊か操作キャラが地域の外から入る = 発動してかかった（味方の士気 −ShikiKakaru）。
--   置物が戻った時に地域の中にいた者ではかからない（一度出て入り直せばかかる。#275）
-- - 地域で使う秘計は地域の形で効く（HikeiService.useAt に地域を渡す。#275）: 大火計は地域を焼く、落石は道を塞がずに地域へ石を
--   落とす（石のダメージだけ）、爆破罠は地域の中心で爆ぜる。どれも 2 秒の予兆（地域の枠の点滅）と知らせの後に当たる
-- - 置物は、攻撃が当たった時だけ削れる（#565。親 #559）。耐久が 0 = 外した（味方の士気 +ShikiHazusu）。近くに立つだけでは
--   減らない。当てるのは壊せる物の的（KowasemonoService。兵器・灯 #564 と同じ口。攻める軍が逆）: 操作キャラのふつうの攻撃の
--   当たり（威力 × 攻撃 × Config の Wana 節の KogekiBairitsu。撃破数・奥義のゲージは増えない）、壊しに行く味方の部隊の近くの
--   下忍の個体の斬り、遠くの押す力。WanaService が見回りまでに受けた量を damage で渡す
-- - 掛け直し: 罠の掛け手（kakete。おえん）が生きている間は、外した・発動した罠の置物が ModoruByo 秒で戻る。掛け手が倒れたら
--   戻らない（戻る時刻も捨てる）
-- - 出る段（dan。#278）: 行に段の ID を書いた罠は、その段に入るまで置物も地域の枠も出さない（地域は大火計の的にもならない）。
--   その段に入ってから置き、出した後は戻さない。省いた罠は開幕から出る
-- - 味方の軍は、一度かかった罠を覚える。覚えた罠の置物が立っている（kakatte）間、行き先への道筋がその地域に入る味方の部隊は、
--   先に置物を壊しに行く。壊したら（外したら）元の目標へ戻る（#289 の PM判断 2026-12-05 02:06。共通の決まり）。発動すると置物は
--   倒れて掛け直しを待つので、待つ間は目標にしない。置物への道筋が地域を横切る（もう地域の向こうにいる）部隊も行かない
--   （kowashiniIkuKa）。部隊ごとでなく軍で覚える（再編した部隊は ID が変わるので、部隊ごとでは同じ将の隊が何度もかかる）
-- - 発動の条件（行の欄 hatsudo。#407。伊賀4 の火薬樽「拠点を落とす間際に火を付ける」）: 欄を書いた罠は、地域へ入った時でなく、
--   拠点 kyoten の耐久が上限の wariai を上から下へ越えた時（その拠点が敵軍のものの間。爆破罠の秘計と同じ見方。hatsudoKoeta）に
--   発動する。置物が立っている間だけで、先に置物を壊せば発動しない。発動から先（予兆・知らせ・士気・掛け直し）は同じ。
--   欄の無い罠は今までどおり、外から地域へ入った時。置く時（出る段に入った時）に、拠点がもう敵軍のものでなければ置かず、
--   耐久がもう割合を下回っていれば置いた時から条件がそろっている（hatsudoHajimeOf）
-- - 呪い（行の欄 noroi。#407。伊賀4 の呪いの釘「踏むと足が鈍る」）: 秘計の代わりに、発動の予兆（地域の枠の点滅。秘計と同じ
--   YochoByo 秒）の後、その時に地域の中にいる味方の操作キャラと将の能力値へ、呪いの行（Config.luau の Wana 節の Noroi）の
--   倍率を Byo 秒だけ掛ける（かかり直すと秒を延ばす。重ねない）。行には秘計 hikei か呪い noroi のどちらか 1 つを書く
-- - 行ごとの掛け手（行の欄 kakete。#407）: 書いた罠は、ステージの掛け手の代わりにその将が掛け直す（その将が生きている間だけ
--   戻る）。省いた罠はステージの掛け手（今までどおり）
-- - 掛け手が倒れたら消える（行の欄 kaketeKieru。#407「瀬織を倒すと消える」）: 書いた罠は、掛け手が倒れた見回りで、立っている
--   置物ごと消える（出来事 Kieta。外したのとは違い士気は動かない。地域の枠も隠し、その後は何も起きない）。省くと今までどおり
--   （立っている置物は残り、掛け直しだけ止まる）
-- - 罠ごとの専用の処理は書かない。足すときはこの表の行だけ

local Config = require("./Config")
local Moji = require("./Moji")
local RemoteSchema = require("./RemoteSchema")
local Stats = require("./Stats")

export type Teigi = {
	id: string,
	-- 画面の名前（置物の札・知らせ）
	name: string,
	-- 発動する秘計の ID（Daikakei・Rakuseki・Bakuhawana。地域の形で効く。#275）。呪い noroi を書く罠は書かない
	hikei: string?,
	-- 発動する呪い（#407。Config.luau の Wana 節の Noroi の行の名前）。書くと、秘計の代わりに、予兆の後で地域の中の味方の
	-- 操作キャラと将の能力値へ、行の倍率を行の秒だけ掛ける。hikei とどちらか 1 つ
	noroi: string?,
	-- 地域（配置の大火計地域の id）
	chiiki: string,
	-- 置物の場所。地域の中心からのずれ（スタッド。x は東、z は南が +）
	okimono: { x: number, z: number },
	-- 出る段（段階の目標の段の ID。#278）。その段に入ってから置物と地域の枠を出す。省くと開幕から
	dan: string?,
	-- 置物の見た目の種類（#304。形の表 OkimonoMitame.luau の行。部品の模型を、クライアントの描き手が描く）
	mitame: string,
	-- 発動の条件（#407）。書くと、地域へ入った時でなく、拠点 kyoten（配置の拠点 ID）の耐久が、上限の wariai（0 より大きく
	-- 1 より小さい）を上から下へ越えた時に発動する（その拠点が敵軍のものの間）。省くと今までどおり、外から地域へ入った時
	hatsudo: { kyoten: string, wariai: number }?,
	-- この罠を掛け直す将のキャラクター ID（配置の部隊の上忍。#407）。省くとステージの掛け手（StageTeigi の kakete）
	kakete: string?,
	-- true なら、掛け手が倒れた時に、立っている置物ごと消える（#407）。掛け手（行かステージ）のある罠にだけ書ける。
	-- 省くと今までどおり（掛け直しだけ止まる）
	kaketeKieru: boolean?,
}

export type StageTeigi = {
	-- 掛け直す将のキャラクター ID（配置の部隊の上忍）。省くと掛け直さない
	kakete: string?,
	list: { Teigi },
}

export type Jotai = {
	-- 置物が残っている（罠が掛かっている）か
	kakatte: boolean,
	taikyu: number,
	-- 戻る時刻（掛け直しを待つ間だけ）
	modoruAt: number?,
	-- 前の見回りで地域の中にいた者（部隊 ID・操作キャラの ID。#275。外から入った時だけかける）
	naka: { [string]: boolean },
	-- 掛け手が倒れて消えたか（行の欄 kaketeKieru。#407。消えた罠は、その後は何も起きない）
	kieta: boolean?,
}

export type Dekigoto = "Hazureta" | "Kakatta" | "Modotta" | "Kieta"

export type Nyuryoku = {
	now: number,
	-- 前の見回りからこの見回りまでに、置物に当たった量（#565。KowasemonoService）
	damage: number,
	-- 地域の中にいる味方軍の部隊と操作キャラ（ID の集まり。#275）
	naka: { [string]: boolean },
	-- 掛け手が生きているか
	kaketeIkiteru: boolean,
	-- 発動の条件（行の欄 hatsudo。#407）のある罠の、条件がこの見回りまでにそろったか。条件の無い罠は nil（地域へ入った時に
	-- かかる）。false の間は、地域へ入ってもかからない
	hatsudo: boolean?,
	-- 掛け手が倒れたら消える罠（行の欄 kaketeKieru。#407）か。省くと消えない
	kaketeKieru: boolean?,
}

local Wana = {}

-- 置物を置くフォルダ（workspace の下）の名前。置物の Model の Attribute の Jotai は、掛かっている間 KAKATTE、外れている・
-- 発動した後は HAZURE（#304。クライアントの描き手 OkimonoEgakuController が読む）
Wana.FOLDER = "Wana"
Wana.KAKATTE = "Kakatte"
Wana.HAZURE = "Hazure"

-- 伊賀3 の火の堀 HiNoHori・油の沢 AburaNoSawa・落石 Rakuseki・爆破罠 Bakuha と、おえんの掛け直し（kakete）は外した（#342 の
-- 本人の依頼 2026-12-05「大火計とか落石はちょっとよくわからない」「罠を全面的に考え直して」。伊賀3 の罠は窮地 #339 に
-- 置き換えた。Dankai.luau の kyuchi と Kyuchi.luau）。仕組み（この表の読み方・WanaService・地域で使う秘計）は共通の部品で、
-- 足すときは、ステージ ID の行に list（と掛け直す将 kakete）を書く
local definitions: { [string]: StageTeigi } = {
	-- 伊賀4 の罠（#407）のうち、罠の地域の行。地域は配置の罠だけの地域（Haichi.luau の Iga4 の daikakeiChiiki の wanaDake。秘計の
	-- 大火計の的にならない）
	Iga4 = {
		list = {
			-- 火薬樽の爆発（4 段。東の火薬蔵を落とす間際に雑賀が火を付ける）。東の火薬蔵の耐久が上限の 4 割を下回った時に
			-- 発動し、2 秒の予兆（地域の枠の点滅と知らせ）の後、蔵の中心の 50 × 50 で爆ぜる（爆破罠の地域の形。掛け直さない）。
			-- 置物は火薬樽の山で、蔵の南（攻める側の東の麓から来る道の東の脇。地域の外）。先に壊せば爆発しない
			{
				id = "KayakuTaru",
				name = "火薬樽",
				hikei = "Bakuhawana",
				chiiki = "KayakuHigashi",
				okimono = { x = 16, z = 33 },
				dan = "Kayaku",
				mitame = "KayakuTaru",
				hatsudo = { kyoten = "KuraHigashi", wariai = 0.4 },
			},
			-- 呪いの釘（4 段。瀬織が西の火薬蔵の周りに打つ）。蔵の中心の 90 × 90（拠点の範囲より少し広い。#522）へ外から入ると、2 秒の予兆（地域の枠の点滅）の
			-- 後、その時に中にいる味方の操作キャラと将の足が鈍る（呪いの行 Kugi）。掛け手は瀬織で、生きている間は打ち直し
			-- （ModoruByo 秒）、倒すと消える。置物は藁人形を打ち付けた杭で、蔵の南の入口の外（攻める側の尾根の鉄砲陣から来る道の西の脇。
			-- 地域の外）。先に壊せば、打ち直すまでかからない
			{
				id = "NoroiKugi",
				name = "呪いの釘",
				noroi = "Kugi",
				chiiki = "KugiNishi",
				okimono = { x = -16, z = 52 },
				dan = "Kayaku",
				mitame = "NoroiKugi",
				kakete = "KariSeori",
				kaketeKieru = true,
			},
			-- 尾根の落石（7 段の山攻め。#406）。尾根の砦の南の半分（尾根の門から登って来た攻め手が砦へ入る所）へ外から入ると、
			-- 予兆（地域の枠の点滅）の後、地域に岩が落ちて当たる（秘計の落石の地域の形。道は塞がない）。置物は岩の山で、
			-- 砦の北の高い側（地域の外、砦の台の上）。先に壊せば落ちない。掛け手はいないので、1 度落ちたら戻らない
			{
				id = "Rakuseki",
				name = "落石",
				hikei = "Rakuseki",
				chiiki = "RakusekiOne",
				okimono = { x = 20, z = -35 },
				dan = "Yamazeme",
				mitame = "Rakuseki",
			},
		},
	},
}

Wana.definitions = definitions

function Wana.get(stageId: string?): StageTeigi?
	return if stageId then definitions[stageId] else nil
end

-- 罠 teigi（ステージ stageId の行）の名前の符号（文字の表 MojiHyoHud の Wana.<ステージ>.<罠 ID>.Name。#420）。サーバーが置物の札と
-- 秘計の知らせの発動者の名前で送り、読む画面が今の言語の名前にする。行の name は日本語の名前
function Wana.nameFugoOf(stageId: string, teigi: Teigi): string
	return Moji.namaeFugo(`Wana.{stageId}.{teigi.id}.Name`, teigi.name)
end

-- 置物の札の文の符号。name は罠の名前の符号（nameFugoOf）。掛かっている間は名前と耐久（切り上げ）、外れている間は名前だけ
function Wana.fudaFugoOf(name: string, jotai: Jotai): string
	return if jotai.kakatte
		then Moji.fugo("Wana.Fuda.Taikyu", { name = name, taikyu = math.ceil(jotai.taikyu) })
		else name
end

-- 罠 teigi が出ているか（#278）。danJun はステージの段の ID の並び（段階の目標の表の順）、ima は今の段の ID（全部の段が済んだ後と
-- 段階の目標の無いステージは nil）。出る段を書いていない罠と、段の並びに無い段を書いた罠は開幕から出る。今の段が出る段より前の
-- 間だけ false
function Wana.deteiruOf(teigi: Teigi, danJun: { string }, ima: string?): boolean
	local dan = teigi.dan
	if not dan then
		return true
	end
	local deru = table.find(danJun, dan)
	if not deru then
		return true
	end
	local imaIndex = if ima then table.find(danJun, ima) else nil
	if not imaIndex then
		-- 全部の段が済んだ後
		return true
	end
	return imaIndex >= deru
end

function Wana.shoki(): Jotai
	return { kakatte = true, taikyu = Config.Wana.Taikyu, modoruAt = nil, naka = {} }
end

-- 部隊が罠にかかる（罠を起こす）対象か（#301）。zoen は増援の部隊が合流する上忍の ID（ButaiService.zoenOf。増援の部隊で
-- なければ nil）。増援の小隊は罠を起こさず、かからない（方針で動かず、覚えた罠の置物を先に壊す決まりの外なので、掛け直しの
-- 直後の罠に兵 5 ほどの小隊がかかって軍の士気が下がっていた）。罠の対象は、方針で動く部隊と操作キャラ。地域の中にいる者の
-- 集まり（Nyuryoku の naka）に入れる前にこれで見る
function Wana.kakaruKa(zoen: string?): boolean
	return zoen == nil
end

-- 1 回の見回りで罠を進める。起きたことを返す（無ければ nil）。jotai を書き換える
-- 2 つ目の値は、かかった（Kakatta）時の、外から地域に入った者の ID の並び（#289。かかった部隊が置物を壊しに行く）。ほかは nil
function Wana.susumeru(jotai: Jotai, nyuryoku: Nyuryoku, params: Config.WanaSection?): (Dekigoto?, { string }?)
	local p = params or Config.Wana
	-- 掛け手が倒れたら消える罠（#407）: 倒れた見回りで 1 回だけ Kieta を返し、その後は何も起きない
	if jotai.kieta then
		return nil
	end
	if nyuryoku.kaketeKieru and not nyuryoku.kaketeIkiteru then
		jotai.kieta = true
		jotai.kakatte = false
		jotai.taikyu = 0
		jotai.modoruAt = nil
		jotai.naka = table.clone(nyuryoku.naka)
		return "Kieta"
	end
	-- 外から地域に入った者がいるか（前の見回りで中にいなかった者が今は中にいる）。置物が戻った時に中にいた者は数えない
	local mae = jotai.naka
	jotai.naka = table.clone(nyuryoku.naka)
	local haittaIds: { string } = {}
	for id in nyuryoku.naka do
		if not mae[id] then
			table.insert(haittaIds, id)
		end
	end
	table.sort(haittaIds)
	local haitta = #haittaIds > 0
	-- 発動の条件のある罠（#407）は、地域へ入ったかでなく条件で発動する。かかった者は、その時に地域の中にいる者
	if nyuryoku.hatsudo ~= nil then
		haitta = nyuryoku.hatsudo
		table.clear(haittaIds)
		for id in nyuryoku.naka do
			table.insert(haittaIds, id)
		end
		table.sort(haittaIds)
	end
	if not nyuryoku.kaketeIkiteru then
		jotai.modoruAt = nil
	end
	if not jotai.kakatte then
		local modoruAt = jotai.modoruAt
		if modoruAt and nyuryoku.now >= modoruAt then
			jotai.kakatte = true
			jotai.taikyu = p.Taikyu
			jotai.modoruAt = nil
			return "Modotta"
		end
		return nil
	end
	local function hazusu()
		jotai.kakatte = false
		jotai.taikyu = 0
		jotai.modoruAt = if nyuryoku.kaketeIkiteru then nyuryoku.now + p.ModoruByo else nil
	end
	if haitta then
		hazusu()
		return "Kakatta", haittaIds
	end
	local damage = nyuryoku.damage
	if damage > 0 then
		jotai.taikyu = math.max(0, jotai.taikyu - damage)
		if jotai.taikyu <= 0 then
			hazusu()
			return "Hazureta"
		end
	end
	return nil
end

-- 味方の部隊が、罠の置物を壊しに行くか（#289）。道筋は点の並びで、最初が部隊の今の位置（道の障壁があれば範囲の中を通る
-- 道筋、無ければまっすぐの 2 点）。saki は部隊の今の行き先までの道筋、okimono は置物までの道筋。地域は中心 x, z・大きさ
-- sizeX × sizeZ（向きは回さない）。行くのは次が全部そろう時だけ:
-- - 置物が立っている（kakatte）
-- - 味方の軍がその罠を知っている（shitteru。一度かかった罠）
-- - 行き先への道筋が地域に外から入る（このまま進むとかかる。地域の中にいる部隊は、もう入っているのでかからない）
-- - 置物への道筋が地域を横切らない（壊しに行く途中でかからない）
function Wana.kowashiniIkuKa(
	kakatte: boolean,
	shitteru: boolean,
	saki: { { x: number, z: number } },
	okimono: { { x: number, z: number } },
	chiiki: { x: number, z: number, sizeX: number, sizeZ: number }
): boolean
	if not kakatte or not shitteru or #saki < 2 or #okimono < 2 then
		return false
	end
	local hx, hz = chiiki.sizeX / 2, chiiki.sizeZ / 2
	local hajime = saki[1]
	if math.abs(hajime.x - chiiki.x) <= hx and math.abs(hajime.z - chiiki.z) <= hz then
		return false
	end
	-- 線分と軸に沿った四角の交わり（スラブ法）
	local function kakaru(a: { x: number, z: number }, b: { x: number, z: number }): boolean
		local t0, t1 = 0, 1
		for _, axis in { { a.x - chiiki.x, b.x - a.x, hx }, { a.z - chiiki.z, b.z - a.z, hz } } do
			local p0, d, h = axis[1], axis[2], axis[3]
			if math.abs(d) < 1e-9 then
				if math.abs(p0) > h then
					return false
				end
			else
				local near, far = (-h - p0) / d, (h - p0) / d
				if near > far then
					near, far = far, near
				end
				t0, t1 = math.max(t0, near), math.min(t1, far)
				if t0 > t1 then
					return false
				end
			end
		end
		return true
	end
	local function yokogiru(michisuji: { { x: number, z: number } }): boolean
		for index = 1, #michisuji - 1 do
			if kakaru(michisuji[index], michisuji[index + 1]) then
				return true
			end
		end
		return false
	end
	return yokogiru(saki) and not yokogiru(okimono)
end

-- 罠の秘計 hikeiId の、効果が始まってから当たるまでの秒（Config の AtariOkure。無い秘計は 0。#292）
function Wana.atariOkureOf(hikeiId: string, params: Config.WanaSection?): number
	return (params or Config.Wana).AtariOkure[hikeiId] or 0
end

-- 罠の秘計 hikeiId の、かかってから当たるまでの秒（予兆 YochoByo + atariOkureOf。#292）。知らせの帯を守る秒に使う。罠ごとの
-- 分岐は書かない（表の値だけ）
function Wana.atariByoOf(hikeiId: string, params: Config.WanaSection?): number
	return (params or Config.Wana).YochoByo + Wana.atariOkureOf(hikeiId, params)
end

-- 発動の条件 joken（行の欄 hatsudo。#407）の拠点の耐久が、before から after に変わった時に、上限 maxTaikyu の wariai を上から下へ
-- 越えたか（爆破罠の秘計 Bakuhawana.crossed と同じ見方。ちょうどの値はまだ越えていない）
function Wana.hatsudoKoeta(
	joken: { kyoten: string, wariai: number },
	before: number,
	after: number,
	maxTaikyu: number
): boolean
	local shikii = maxTaikyu * joken.wariai
	return before >= shikii and after < shikii
end

-- 罠 wana を掛け直す将（行の欄 kakete。無ければステージの掛け手。どちらも無ければ nil = 掛け直さない。#407）
function Wana.kaketeOf(teigi: StageTeigi, wana: Teigi): string?
	return wana.kakete or teigi.kakete
end

-- 呪いの行（Config の Wana 節の Noroi。#407）。無ければ nil
function Wana.noroiOf(name: string?, params: Config.WanaSection?): Config.WanaNoroi?
	local hyo = (params or Config.Wana).Noroi
	return if name and hyo then hyo[name] else nil
end

-- 呪いに掛かった将の一言（#511。本人 2026-12-11「風魔の人が食らったらおもしろい」）: 呪いの名前 → 将のキャラクター ID → 表情と
-- 台詞 ID（Serifu.luau）。罠の呪いでも型の当たりの呪い（瀬織の呪いの釘）でも、将に掛かった時に 1 出撃に将ごと 1 回だけ言う
-- （WanaService）。表に無い将は黙る。操作キャラは言わない
Wana.NOROI_HITOKOTO = {
	-- 伊賀4 の呪いの釘。味方の風魔の将
	Kugi = {
		Atoza = { hyojo = "Kumon", id = "Iga4NoroiAtoza" },
		Aun = { hyojo = "Ikari", id = "Iga4NoroiAun" },
		Karma = { hyojo = "Kumon", id = "Iga4NoroiKarma" },
	},
} :: { [string]: { [string]: { hyojo: RemoteSchema.Hyojo, id: string } } }

-- 呪い name に掛かった将 joninId の一言。表に無ければ nil
function Wana.noroiHitokotoOf(name: string, joninId: string): { hyojo: RemoteSchema.Hyojo, id: string }?
	local row = Wana.NOROI_HITOKOTO[name]
	return if row then row[joninId] else nil
end

-- 呪い name の、能力値の補正のキー（将のキー付きの補正 Jonin.setHosei。秘計 ID・弱体のキーと重ならない）
function Wana.noroiKeyOf(name: string): string
	return `WanaNoroi:{name}`
end

-- 1 回の罠で呪いに掛かった将 kouho（id と操作キャラまでの距離）のうち、一言を言う 1 人（#511 PM 2026-12-12 05:10「1 回の罠で
-- 一言は 1 人まで」）: 表に行があり、この出撃でまだ言っていない（itta に無い）将のうち、操作キャラにいちばん近い将。いなければ nil
function Wana.noroiIuShoOf(name: string, kouho: { { id: string, kyori: number } }, itta: { [string]: boolean }): string?
	local iu: string? = nil
	local chikai = math.huge
	for _, k in kouho do
		if Wana.noroiHitokotoOf(name, k.id) and not itta[k.id] and k.kyori < chikai then
			iu = k.id
			chikai = k.kyori
		end
	end
	return iu
end

-- 呪いの行の補正（能力値の名前の順。体力の最大は変えない = 行に書かない。Wana.kensa）
function Wana.noroiHoseiOf(noroi: Config.WanaNoroi): { Stats.Modifier }
	local list: { Stats.Modifier } = {}
	for _, stat in Stats.names do
		local bai = noroi.Hosei[stat]
		if bai ~= nil then
			table.insert(list, { stat = stat, multiply = bai })
		end
	end
	return list
end

-- 呪いが掛かっている者（操作キャラ・将の ID → 解ける時刻）へ、id を now から byo 秒掛ける。もう掛かっていれば、遅いほうの
-- 時刻まで延ばす（重ねない）。新しく掛かったら true
function Wana.noroiKakeru(kakari: { [string]: number }, id: string, now: number, byo: number): boolean
	local mae = kakari[id]
	kakari[id] = math.max(mae or 0, now + byo)
	return mae == nil
end

-- 解ける時刻を過ぎた者を外して、その ID を返す（ID の順）
function Wana.noroiTokeru(kakari: { [string]: number }, now: number): { string }
	local toketa: { string } = {}
	for id, made in kakari do
		if now >= made then
			table.insert(toketa, id)
		end
	end
	table.sort(toketa)
	for _, id in toketa do
		kakari[id] = nil
	end
	return toketa
end

-- 発動の条件のある罠（行の欄 hatsudo。#407）を置く時の、条件の拠点の様子からの始め方。tekiNoMono は拠点が敵軍のものか、
-- taikyu・maxTaikyu は今の耐久と上限
-- - Okanai: 拠点がもう敵軍のものでない（落ちた後）。罠は置かない（火を付ける者がいない）
-- - Sumi: 敵軍のものだが、耐久がもう割合を下回っている（出る段の前に攻められていた）。越える書き換えはもう来ないので、
--   置いた時から条件がそろっている（次の見回りで発動する）
-- - Machi: 耐久が割合より上。越えるのを待つ
function Wana.hatsudoHajimeOf(
	joken: { kyoten: string, wariai: number },
	tekiNoMono: boolean,
	taikyu: number,
	maxTaikyu: number
): "Okanai" | "Sumi" | "Machi"
	if not tekiNoMono then
		return "Okanai"
	end
	return if taikyu < maxTaikyu * joken.wariai then "Sumi" else "Machi"
end

-- ステージの罠の表 teigi の行の検査（#407 で足した欄）。問題の文の並びを返す（無ければ空）。kyotenOf は配置の拠点か、
-- shoOf は配置の部隊の将か
function Wana.kensa(
	teigi: StageTeigi,
	kyotenOf: (id: string) -> boolean,
	shoOf: (id: string) -> boolean,
	params: Config.WanaSection?
): { string }
	local mondai: { string } = {}
	local ids: { [string]: boolean } = {}
	for _, wana in teigi.list do
		if ids[wana.id] then
			table.insert(mondai, `罠 {wana.id} が重なっている`)
		end
		ids[wana.id] = true
		-- 効果は、秘計か呪いのどちらか 1 つ
		if (wana.hikei == nil) == (wana.noroi == nil) then
			table.insert(mondai, `罠 {wana.id} は hikei か noroi のどちらか 1 つを書く`)
		end
		local noroi = wana.noroi
		if noroi ~= nil then
			local row = Wana.noroiOf(noroi, params)
			if not row then
				table.insert(mondai, `罠 {wana.id} の呪い {noroi} は Wana 節の Noroi に無い`)
			elseif row.Hosei.MaxHealth ~= nil then
				table.insert(mondai, `罠 {wana.id} の呪い {noroi} は体力の最大を変えない`)
			end
		end
		if wana.kakete ~= nil and not shoOf(wana.kakete) then
			table.insert(mondai, `罠 {wana.id} の掛け手 {wana.kakete} が配置の部隊の将に無い`)
		end
		if wana.kaketeKieru and Wana.kaketeOf(teigi, wana) == nil then
			table.insert(mondai, `罠 {wana.id} の kaketeKieru は、掛け手のある罠にだけ書ける`)
		end
		local hatsudo = wana.hatsudo
		if hatsudo then
			if not kyotenOf(hatsudo.kyoten) then
				table.insert(mondai, `罠 {wana.id} の発動の条件の拠点 {hatsudo.kyoten} が配置に無い`)
			end
			if not (hatsudo.wariai > 0 and hatsudo.wariai < 1) then
				table.insert(mondai, `罠 {wana.id} の発動の条件の割合は 0 より大きく 1 より小さい`)
			end
		end
	end
	return mondai
end

-- 置物が地域の外か（地域の中心からのずれ okimono が、大きさ sizeX × sizeZ の地域の縁より外。向きは回さない）
function Wana.sotoKa(teigi: Teigi, sizeX: number, sizeZ: number): boolean
	return math.abs(teigi.okimono.x) > sizeX / 2 or math.abs(teigi.okimono.z) > sizeZ / 2
end

return Wana
