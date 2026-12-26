--!strict
-- 窮地（#339 の本人の依頼 2026-12-05「罠が発動 -> 味方将を救え -> 救えないと士気が下がる、を一連の流れにしたい」）。
-- Roblox の API は使わない。罠の表は Dankai.luau の段の表の kyuchi、値は Config.luau の Kyuchi 節、動かすのは KyuchiService。
--
-- 流れはどの罠も同じ（行ごとの専用の処理は書かない）:
-- - 仕掛かる: 行の段（dan）の番の間だけ。番が来る前は何も起きず、味方の将が来ないまま段が進んだら消える（Kieta）。
--   消えるのは待ちの行だけで、予兆・囲みの行は段が進んでも続く
-- - 発動: 仕掛かっている間に、行の相手（aite）の将の率いる部隊が地域の中にいる。外から入った時だけでなく、番が来た時に
--   もう中にいても発動する（#320 の確認で、秘計の伏兵は近くに味方の部隊がいると断られ、開戦の段が済んだ時に西の手は
--   もう竹林に着いていた）。近くにほかの味方の部隊がいても断らない。操作キャラ・首領・増援の部隊・部隊を失った将では
--   発動しない（入力の sho に、率いる部隊を持つ将だけが相手として並ぶ）
-- - 予兆（Yocho）: 発動から YochoByo 秒、将の周りに土煙と音（見た目の種類で変わる）。将の部隊はその場に止める
-- - 囲む（Kakomi）: 伏兵の頭の部隊が将のそばに出て、将はその場から動けない。将の体力は、伏兵の頭との通常の将どうしの
--   戦い（JoninService の fightJonin）で減る（#562。本人 2026-12-15「伏兵の固定式での体力減少はまじでやめたい」。固定の秒の
--   式は持たない）。救う順の差は伏兵の頭の攻撃の倍率（Tsuyosa の組の KogekiBai）で付ける。交戦は「救え」を出してよくなって
--   から始める（KyuchiService）。制限時間は無く（本人 2026-12-05 12:03「あと45秒で救えはやめよう。将が倒されなければ良い」）
-- - 救えた（Tasuketa）: 伏兵の頭が倒れるか、囲む兵が尽きる。将が自由になる
-- - 救えなかった（Utareta）: 囲まれた将が倒される（何に倒されても。今ある一時退避の流れへ）
-- - 同時に窮地にできる将は DojiJogen 人まで（予兆の間の将も数える）。超える罠は仕掛かったまま待つ
-- - 重ねない（行の欄 kasanenai。#339 の PM判断 2026-12-05 17:15）: 欄を書いた罠は、同じ段のほかの窮地が予兆・囲みの間と、
--   済んで（救えた・倒された）から KasanenaiByo 秒の間は、仕掛かったまま待つ。同じ見回りで何行も発動できる時は、囲む相手が
--   地域に入ったのが早い行から発動する（同じ時刻なら表の順）。欄の無い行は今までどおり重ねる
-- - 囲む相手の決め方 Saisho: 仕掛かっている間に最初に地域に入った将。同じ見回りで入った将どうしは、行の kouho の順、
--   その次にキャラクター ID の順
-- - 罠の主（行の欄 nushi。#343 の本人の依頼 2026-12-05「そこで伏兵とか発動して皆が窮地に陥ってほしい」の、奥曲輪の大伏兵）:
--   伏兵を操る敵の将の率いる待つ部隊。この主を持つ行のどれかが最初に発動した時（予兆）に、主が戦場に出る（動かす側）。主の
--   上忍が倒されると、この主を持つ行で囲まれている将は全員自由になる（救えた。理由 Nushi。士気と台詞は、ほかの救えたと同じで
--   1 人ごと）。予兆の間の行は囲まずに消え、まだ発動していない行も消える（理由 NushiNashi。主のいない伏兵は出ない）。
--   欄の無い行は今までどおり。行の欄 nushiDanOwari（#500）を書いた行は、発動しないまま段が過ぎて消える時（DanOwari）に、
--   主がまだ出ていなければ動かす側が主を出す（ここでは出来事 Kieta を返すだけ）
-- - 済む時に窮地を起こす段（段の欄 kyuchiOkosu。Dankai.luau。#343 の PM判断 2026-12-06）: その段が条件を満たして済む時に、
--   まだ発動していない行を、地域を見ずにその場で発動させる（danOwariOkosu。相手は、行の相手になれて、生きて兵のいる部隊を
--   率いていて、ほかの罠の相手でない将。行の kouho の順、その次にキャラクター ID の順。場所は将の今の位置）。重ねない欄は
--   見ない（待つ次が無い）。同時の上限は守る。相手のいない行と上限を超えた行は待ちのまま残り、次の見回りで消える
--   （Kieta・DanOwari。今までどおり）。段は待たない。発動した行（予兆・囲み）は、段が進んでも消えず、流れは同じ
-- - 囲んでいる間の見え方（#356）: 囲む部隊に、部隊の省ける欄を 2 つ付けるだけ（個体の並び方 = 囲まれた将を中心にした輪
--   narabiOf、枠の優先 = 輪の数までは先に出す wakuSakiOf）。個体を出すのは GeninKotaiService で、窮地の分岐は持たない。
--   救えた・倒された・消えたで外す
-- - 不覚の台詞（#365 の本人の依頼 2026-12-06「「XXを救え」を出す前にそのキャラに状況説明させて」）: 予兆に入った時に、
--   囲まれる将が一言いう（表 FUKAKU。見た目の種類 → 将。fukakuOf）。台詞の出だし serifuAt を行の記録に持ち、見回りが
--   その時刻を過ぎた時に出来事 Serifu を返す（別の時計は持たない。発動した呼び出しの中でも返すので、1 人目は予兆と同時）。
--   ふつうは予兆の時刻。同じ呼び出し（1 回の見回り・段が済む時・窓口の 1 回）で何人も予兆に入った時は、台詞を持つ将を
--   行の表の順に並べ、1 人ずつ SukueMaByo 秒ずらす（本人 2026-12-06 06:42「3人とも話させて」。0・2.5・5 秒）。何人も
--   並べた組の台詞は、出しておく秒（serifuByoOf）を付けて返す（今の 1 本 5.5 秒のままだと、前の台詞の上に次が詰まる）。
--   台詞を持たない将は順に数えない
-- - 「救え」（目標「{名前}を救え！」）は 1 人ずつ、その行の serifuAt + SukueMaByo を過ぎてから（sukueDeruKa。囲んでいる
--   行だけ。台詞を持たない行は囲んだらすぐ）。目標の文は「カルマを救え！」→「カルマ・アトザを救え！」→「カルマら3人を
--   救え！」と伸びる。囲み・体力の減り・交戦は今までどおり予兆の YochoByo 秒後で、見せ方だけ遅らせる。片付いた行（救えた・
--   主が倒された・将が倒れた・消えた）は、まだ言っていなければ台詞も、「救え」も知らせも出ない
-- - 知らせ（「{名前}が伏兵に囲まれた！」か、弱体の行は「{名前}が{弱体の名前}で弱体化！」。#372）は、同じ呼び出しで予兆に
--   入った組の全員が「救え」を出してよくなった見回りで 1 本にまとめる（shiraseToru・shiraseMatomeOf。「カルマ・アトザ・
--   アウンが糸脈で弱体化！」。組の最後の台詞の後）。片付いた行は待たない
-- - 弱体（#372）: 見た目の種類の欄 Jakutai（jakutaiOf）を持つ行に囲まれた将に掛ける。掛け外しは Jakutai.luau
-- - 行の省ける欄（#665。省いた行は今までどおり。動かす側は KyuchiService）
--   - fukuhei2: 2 隊で囲む。頭は将をはさんで反対側に出し（kashiraIchiOf）、輪の席は 1 つおきに分ける（narabiOf）。両方の頭を
--     倒すまで救えない（fukuheiMatome。兵は 2 隊の合計）。書かなくても kashiraDake と同じ決まりになる（kashiraDakeKa）
--   - kashiraDake: 囲む兵が尽きても救えたにしない（頭を倒した時だけ）。どちらの隊が尽きても、頭と将の斬り合いは続く
--     （JoninService の kakomiKumi）
--   - kaifuku: 救えた時に、将の体力を最大のこの割合まで戻す（kaifukuOf。段の効果 JoninKaifuku も同じ計算）
--   - oreiNashi: お礼を言わない。hikei と kemuri は、予兆に起こす秘計と、囲みの間の煙の柱
-- - 体力の下限（段の表の欄 shita。#665）: 書いた段の番の間、書いた将の体力を下限より減らさない。囲まれている間は外す（shitaOf）

local Config = require("./Config")
local Dankai = require("./Dankai")
local GundanNotice = require("./GundanNotice")
local KotaiNarabi = require("./KotaiNarabi")
local Moji = require("./Moji")
local RemoteSchema = require("./RemoteSchema")

export type Params = Config.KyuchiSection
export type Point = { x: number, z: number }

-- 罠の様子。待ち（仕掛かる前と仕掛かっている間）・予兆・囲んでいる・救えた・救えなかった・消えた
export type Jotai = "Machi" | "Yocho" | "Kakomi" | "Tasuketa" | "Utareta" | "Kieta"

-- 終わった理由。伏兵の頭が倒れた・囲む兵が尽きた・将が倒された・来ないまま段が進んだ・伏兵を出せなかった・
-- 罠の主が倒されて自由になった（#343）・発動する前（予兆の間も）に罠の主が倒された
export type Riyu = "Kashira" | "Zenmetsu" | "Utareta" | "DanOwari" | "FukuheiNashi" | "Nushi" | "NushiNashi"

export type Wana = {
	teigi: Dankai.Kyuchi,
	jotai: Jotai,
	-- 仕掛かっている間に地域の中にいる相手の将（キャラクター ID → 最初に中で見た時刻。出たら忘れる）
	haitta: { [string]: number },
	-- 囲む相手の将と、その時に率いていた部隊、囲む場所（発動した時の将の位置）
	sho: string?,
	butai: string?,
	ichi: Point?,
	yochoAt: number?,
	kakomiAt: number?,
	owariAt: number?,
	riyu: Riyu?,
	-- 不覚の台詞（#365）の出だしの時刻（台詞を持つ将だけ。無ければ台詞を言わず、「救え」は囲んだらすぐ）と、台詞を出来事
	-- Serifu で返した時刻（1 回だけ言う印）、台詞を出しておく秒（何人も並べた組の行だけ。無ければ台詞の仕組みの今の秒）
	serifuAt: number?,
	hanashitaAt: number?,
	serifuByo: number?,
	-- 知らせ「囲まれた！」を出した時刻（1 回だけ出す印）
	shiraseAt: number?,
	-- 囲んだ時の将の体力（記録用）と、出た時の伏兵の兵数（伏兵が見えたかの印）
	hajimeHealth: number?,
	hajimeHeisu: number?,
}

export type State = {
	stageId: string,
	-- 段の ID → 表の順
	danJun: { [string]: number },
	list: { Wana },
	-- 今の番の段の ID と、その番を最初に見た時刻（行の欄 matsuByo を数える）
	banDan: string?,
	banAt: number?,
}

-- 味方の部隊を率いる将（生きている将だけを並べる。butai は率いる部隊で、部隊を失っていれば nil。heisu はその部隊の兵数）
export type Sho = {
	id: string,
	butai: string?,
	x: number,
	z: number,
	health: number,
	heisu: number,
}

-- 出ている伏兵の今（頭が生きているかと、部隊の兵数。部隊が無くなっていれば兵数 0）
export type Fukuhei = { kashira: boolean, heisu: number }

export type Nyuryoku = {
	now: number,
	dt: number,
	-- 今の段の ID。段が全部済んだら zenbuSunda を true にして nil
	dan: string?,
	zenbuSunda: boolean?,
	sho: { Sho },
	-- 罠の ID → 地域の中心（ワールドの x・z）。拠点の目印がまだ読めない罠は入れない（その間は発動しない）
	chushin: { [string]: Point },
	-- 罠の ID → 出ている伏兵。出していない罠は入れない
	fukuhei: { [string]: Fukuhei },
	-- 罠の主の部隊 ID → 主の上忍が倒されたか（#343。戦場に出た後に倒された主だけを入れる。省くと誰も倒されていない）
	nushiTaoreta: { [string]: boolean }?,
}

export type Shurui = "Yocho" | "Modosu" | "Kakomu" | "Tasuketa" | "Utareta" | "Kieta" | "Serifu"

-- 見回りで起きたこと。動かす側（KyuchiService）がこの順に起こす
-- - Yocho: 予兆を出し、将の部隊を止める（sho・butai・ichi）
-- - Modosu: 予兆の間に将が倒れた。止めた部隊を放す（罠は待ちへ戻る）
-- - Kakomu: 伏兵を出して囲む（sho・butai・ichi）
-- - Tasuketa・Utareta・Kieta: 終わり（riyu）
-- - Serifu: 将 sho が不覚の台詞 serifu（表情と Serifu.luau の ID）を言う（#365。byo は出しておく秒。無ければ今の秒）。
--   その見回りの状態の移りの後ろに並ぶ（同じ見回りで片付いた行は言わない）
export type Dekigoto = {
	shurui: Shurui,
	wana: string,
	sho: string?,
	butai: string?,
	ichi: Point?,
	riyu: Riyu?,
	serifu: { hyojo: RemoteSchema.Hyojo, id: string }?,
	byo: number?,
}

-- 囲む相手の決め方（段の表の窮地の行の aite）
export type Aite = { kimekata: "Saisho", kouho: { string }? }

local Kyuchi = {}

-- 目標の文のキー（文字の表 MojiHyoHud。#462）
local MOKUHYO_KEY = "Mokuhyo.Kyuchi"

-- 救われた将のお礼の台詞（キャラクター ID → 表情と Serifu.luau の ID。開発の仮の文）。表に無い将は台詞を出さない。
-- 行の kouho に書いた将は必ずここに持つ（kensa）
Kyuchi.OREI = {
	KariRei = { hyojo = "Yorokobi", id = "KyuchiOreiRei" },
	KariShion = { hyojo = "Yorokobi", id = "KyuchiOreiShion" },
	-- 奥曲輪の大伏兵（#343）で囲まれる、3 つの戦線の残りの将
	Karma = { hyojo = "Tsujo", id = "KyuchiOreiKarma" },
	KariYui = { hyojo = "Yorokobi", id = "KyuchiOreiYui" },
	Atoza = { hyojo = "Tsujo", id = "KyuchiOreiAtoza" },
	Aun = { hyojo = "Yorokobi", id = "KyuchiOreiAun" },
	KariAnne = { hyojo = "Yorokobi", id = "KyuchiOreiAnne" },
	-- 伊賀4 の伏せ鉄砲（#407）で囲まれる咲耶（連合の出会いの ID）
	KariSakuyaRen = { hyojo = "Tsujo", id = "KyuchiOreiSakuya" },
	-- 甲賀2 の退く途中の伏兵（#660）で囲まれる 2 人
	KariOtoKo = { hyojo = "Yorokobi", id = "KyuchiOreiOto" },
	KariUkaKo = { hyojo = "Tsujo", id = "KyuchiOreiUka" },
	-- 甲賀2 の狐白の分身（#665）で囲まれるコンガ
	KariKongaKo = { hyojo = "Yorokobi", id = "KyuchiOreiKonga" },
} :: { [string]: { hyojo: RemoteSchema.Hyojo, id: string } }

function Kyuchi.oreiOf(joninId: string): { hyojo: RemoteSchema.Hyojo, id: string }?
	return Kyuchi.OREI[joninId]
end

-- 罠にかかった将の不覚の台詞（#365。見た目の種類 = 行の mitame → キャラクター ID → 表情と Serifu.luau の ID。開発の仮の文）。
-- 予兆に入った時に、「救え」の前に本人が状況を一言いう。同じ将でも罠の見た目で中身が変わるので、見た目の種類ごとに持つ。
-- 表に無い組み合わせは台詞を出さず、「救え」は囲んだらすぐ出る。行の kouho に書いた将は、その行の mitame のぶんを必ず
-- ここに持つ（kensa）
Kyuchi.FUKAKU = {
	Fukuhei = {
		KariRei = { hyojo = "Odoroki", id = "KyuchiFukakuFukuheiRei" },
		-- 伊賀4 の 3 段の久遠の伏兵（#407）
		Atoza = { hyojo = "Kumon", id = "KyuchiFukakuFukuheiAtoza" },
		Aun = { hyojo = "Ikari", id = "KyuchiFukakuFukuheiAun" },
		Karma = { hyojo = "Kumon", id = "KyuchiFukakuFukuheiKarma" },
		-- 甲賀2 の退く途中の伏兵（#660）
		KariOtoKo = { hyojo = "Odoroki", id = "KyuchiFukakuFukuheiOto" },
		KariUkaKo = { hyojo = "Kumon", id = "KyuchiFukakuFukuheiUka" },
		KariKongaKo = { hyojo = "Odoroki", id = "KyuchiFukakuFukuheiKonga" },
	},
	-- 甲賀2 の 3 本の谷の災難（#665）: 落石・大火計・狐白の分身
	Rakuseki = {
		KariUkaKo = { hyojo = "Odoroki", id = "KyuchiFukakuRakusekiUka" },
	},
	Hinote = {
		KariOtoKo = { hyojo = "Kumon", id = "KyuchiFukakuHinoteOto" },
	},
	Bunshin = {
		KariKongaKo = { hyojo = "Odoroki", id = "KyuchiFukakuBunshinKonga" },
	},
	-- 伊賀4 の 2 段の伏せ鉄砲（#407）
	FuseTeppo = {
		KariAnne = { hyojo = "Odoroki", id = "KyuchiFukakuFuseTeppoAnne" },
		KariSakuyaRen = { hyojo = "Kumon", id = "KyuchiFukakuFuseTeppoSakuya" },
		KariShion = { hyojo = "Odoroki", id = "KyuchiFukakuFuseTeppoShion" },
	},
	Kitsunebi = {
		KariShion = { hyojo = "Odoroki", id = "KyuchiFukakuKitsunebiShion" },
	},
	-- 奥曲輪の大伏兵（#343）のおえんの糸
	Ito = {
		KariRei = { hyojo = "Kumon", id = "KyuchiFukakuItoRei" },
		KariShion = { hyojo = "Odoroki", id = "KyuchiFukakuItoShion" },
		Karma = { hyojo = "Kumon", id = "KyuchiFukakuItoKarma" },
		KariYui = { hyojo = "Odoroki", id = "KyuchiFukakuItoYui" },
		Atoza = { hyojo = "Kumon", id = "KyuchiFukakuItoAtoza" },
		Aun = { hyojo = "Ikari", id = "KyuchiFukakuItoAun" },
		KariAnne = { hyojo = "Odoroki", id = "KyuchiFukakuItoAnne" },
	},
} :: { [string]: { [string]: { hyojo: RemoteSchema.Hyojo, id: string } } }

-- 将 joninId が、見た目の種類 mitame の罠にかかった時の不覚の台詞。表に無ければ nil
function Kyuchi.fukakuOf(joninId: string, mitame: string): { hyojo: RemoteSchema.Hyojo, id: string }?
	local row = Kyuchi.FUKAKU[mitame]
	return if row then row[joninId] else nil
end

-- 囲む相手 aite の候補を、将 → 代わりの上忍の表 kawari のとおりに読み替える（#657。同じ人物を操作キャラクターに選んだ時は、
-- 代わりの上忍の隊に窮地を起こす。並びの順は変えない）。渡した表は書き換えない
function Kyuchi.kawattaAiteOf(aite: Aite, kawari: { [string]: string }?): Aite
	local kouho = aite.kouho
	if not kawari or not kouho then
		return aite
	end
	local atarashii: { string } = {}
	for _, id in kouho do
		table.insert(atarashii, kawari[id] or id)
	end
	return { kimekata = aite.kimekata, kouho = atarashii }
end

-- ステージ stageId の出撃の記録を作る。窮地の罠の無いステージは nil。kawari は、この出撃で代わりの上忍に代えた将の表
-- （KawariJonin.hyoOf。将の ID → 代わりの上忍の ID。#657）
function Kyuchi.new(stageId: string, kawari: { [string]: string }?): State?
	local teigi = Dankai.get(stageId)
	local rows = Dankai.kyuchiOf(stageId)
	if not teigi or #rows == 0 then
		return nil
	end
	local danJun: { [string]: number } = {}
	for index, dan in teigi.dan do
		danJun[dan.id] = index
	end
	local list: { Wana } = {}
	for _, row in rows do
		local gyo = table.clone(row)
		gyo.aite = Kyuchi.kawattaAiteOf(row.aite, kawari)
		table.insert(list, {
			teigi = gyo,
			jotai = "Machi" :: Jotai,
			haitta = {},
			tame = 0,
			heriGokei = 0,
		})
	end
	return { stageId = stageId, danJun = danJun, list = list }
end

-- 罠 id の記録。無ければ nil
function Kyuchi.find(state: State, id: string): Wana?
	for _, wana in state.list do
		if wana.teigi.id == id then
			return wana
		end
	end
	return nil
end

-- 点 (x, z) が、中心 chushin・大きさ size（東西 x・南北 z）の地域の中か（縁を含む）
function Kyuchi.chiikiNaka(chushin: Point, size: Point, x: number, z: number): boolean
	return math.abs(x - chushin.x) <= size.x / 2 and math.abs(z - chushin.z) <= size.z / 2
end

-- 将 id が行 teigi の相手になれるか（kouho を書いた行はその将だけ）と、同時に入った時の順（小さいほど先）
function Kyuchi.kouhoJunOf(teigi: Dankai.Kyuchi, id: string): number?
	local kouho = teigi.aite.kouho
	if not kouho then
		return 0
	end
	return table.find(kouho, id)
end

-- 今、窮地の将の数（予兆と囲んでいる間）
function Kyuchi.dojiOf(state: State): number
	local kazu = 0
	for _, wana in state.list do
		if wana.jotai == "Yocho" or wana.jotai == "Kakomi" then
			kazu += 1
		end
	end
	return kazu
end

-- 罠 wana が、ほかの窮地と重ねない決まり（行の欄 kasanenai）で今は発動できないか。同じ段のほかの罠が予兆・囲みの間と、
-- 救えた・倒されたで済んでから KasanenaiByo 秒の間は true。欄の無い行はいつも false（消えた罠は数えない）
function Kyuchi.kasanenaiMachiKa(state: State, wana: Wana, now: number, params: Params?): boolean
	if not wana.teigi.kasanenai then
		return false
	end
	local p = params or Config.Kyuchi
	for _, other in state.list do
		if other == wana or other.teigi.dan ~= wana.teigi.dan then
			continue
		end
		if other.jotai == "Yocho" or other.jotai == "Kakomi" then
			return true
		end
		local owariAt = other.owariAt
		if (other.jotai == "Tasuketa" or other.jotai == "Utareta") and owariAt and now - owariAt < p.KasanenaiByo then
			return true
		end
	end
	return false
end

-- 将 id が、今どれかの罠の相手（予兆か囲まれている）か
function Kyuchi.aiteChuKa(state: State, id: string): boolean
	for _, wana in state.list do
		if (wana.jotai == "Yocho" or wana.jotai == "Kakomi") and wana.sho == id then
			return true
		end
	end
	return false
end

-- 罠 wana の主（行の欄 nushi）が倒されているか。欄の無い行は false
local function nushiTaoretaKa(wana: Wana, input: { nushiTaoreta: { [string]: boolean }? }): boolean
	local nushi = wana.teigi.nushi
	local taoreta = input.nushiTaoreta
	return nushi ~= nil and taoreta ~= nil and taoreta[nushi] == true
end

local function shoOf(list: { Sho }, id: string?): Sho?
	for _, sho in list do
		if sho.id == id then
			return sho
		end
	end
	return nil
end

local function owaru(wana: Wana, jotai: Jotai, riyu: Riyu, now: number): Dekigoto
	wana.jotai = jotai
	wana.riyu = riyu
	wana.owariAt = now
	return {
		shurui = jotai :: any,
		wana = wana.teigi.id,
		sho = wana.sho,
		butai = wana.butai,
		ichi = wana.ichi,
		riyu = riyu,
	}
end

-- 待っている罠 wana を、将 sho を相手に発動させる（予兆に入る。場所は将の今の位置）。見回り・段が済む時・窓口で同じ
local function hatsudo(wana: Wana, sho: Sho, now: number): Dekigoto
	wana.jotai = "Yocho"
	wana.sho = sho.id
	wana.butai = sho.butai
	wana.ichi = { x = sho.x, z = sho.z }
	wana.yochoAt = now
	wana.serifuAt, wana.hanashitaAt, wana.serifuByo, wana.shiraseAt = nil, nil, nil, nil
	return { shurui = "Yocho", wana = wana.teigi.id, sho = sho.id, butai = sho.butai, ichi = wana.ichi }
end

-- 何人も並べた組の不覚の台詞（#365）を出しておく秒。次の将の台詞までの間（SukueMaByo）に、次の台詞を送る見回りの遅れ
-- （最大で見回りの間隔 Interval。段が済む時・窓口の発動は見回りと位相がずれる）を足す。ちょうど SukueMaByo にすると、
-- 次の台詞が届く前に前の台詞が終わって帯が空き、待っている知らせが先に出て、次の台詞が自分の「救え」より後になりうる
function Kyuchi.serifuByoOf(params: Params?): number
	local p = params or Config.Kyuchi
	return p.SukueMaByo + p.Interval
end

-- この呼び出しの出来事 dekigoto で予兆に入った行に、不覚の台詞の出だし（serifuAt）を割り当てる（#365）。台詞（fukakuOf）を
-- 持つ将を行の表の順（出来事の順ではない）に並べ、1 人目は今、次から SukueMaByo 秒ずつ後。台詞を持たない将は数えない
-- （serifuAt を持たず、「救え」は囲んだらすぐ）。何人も並べた時は、全員の台詞に出しておく秒を付ける
local function serifuNaraberu(state: State, dekigoto: { Dekigoto }, now: number, p: Params)
	local kumi: { [string]: boolean } = {}
	for _, d in dekigoto do
		if d.shurui == "Yocho" then
			kumi[d.wana] = true
		end
	end
	local narabi: { Wana } = {}
	for _, wana in state.list do
		local sho = wana.sho
		if kumi[wana.teigi.id] and wana.jotai == "Yocho" and sho and Kyuchi.fukakuOf(sho, wana.teigi.mitame) then
			table.insert(narabi, wana)
		end
	end
	for index, wana in narabi do
		wana.serifuAt = now + (index - 1) * p.SukueMaByo
		wana.serifuByo = if #narabi >= 2 then Kyuchi.serifuByoOf(p) else nil
	end
end

-- 台詞の出だし（serifuAt）を過ぎた、まだ言っていない行の出来事 Serifu を、行の表の順に dekigoto へ足す（#365）。言うのは
-- 予兆か囲みの間の行だけ（片付いた行・待ちへ戻った行は言わない）。状態の移りを済ませた後に呼ぶ
local function serifuTasu(state: State, dekigoto: { Dekigoto }, now: number)
	for _, wana in state.list do
		local sho, serifuAt = wana.sho, wana.serifuAt
		if
			(wana.jotai ~= "Yocho" and wana.jotai ~= "Kakomi")
			or not sho
			or not serifuAt
			or wana.hanashitaAt ~= nil
			or now < serifuAt
		then
			continue
		end
		local fukaku = Kyuchi.fukakuOf(sho, wana.teigi.mitame)
		if fukaku then
			wana.hanashitaAt = now
			table.insert(dekigoto, {
				shurui = "Serifu",
				wana = wana.teigi.id,
				sho = sho,
				serifu = fukaku,
				byo = wana.serifuByo,
			})
		end
	end
end

-- 将 sho が、行 teigi の相手になれるか（行の相手で、生きて、兵のいる部隊を率いている）
local function aiteDekiru(teigi: Dankai.Kyuchi, sho: Sho): boolean
	return sho.butai ~= nil and sho.heisu > 0 and sho.health > 0 and Kyuchi.kouhoJunOf(teigi, sho.id) ~= nil
end

-- 仕掛かっている罠 wana の地域の中にいる相手の将を覚え直し、囲む相手を選ぶ（いなければ nil）
local function erabu(state: State, wana: Wana, input: Nyuryoku, chushin: Point): Sho?
	local teigi = wana.teigi
	local naka: { [string]: boolean } = {}
	for _, sho in input.sho do
		if aiteDekiru(teigi, sho) and Kyuchi.chiikiNaka(chushin, teigi.chiiki.size, sho.x, sho.z) then
			naka[sho.id] = true
			if wana.haitta[sho.id] == nil then
				wana.haitta[sho.id] = input.now
			end
		end
	end
	for id in wana.haitta do
		if not naka[id] then
			wana.haitta[id] = nil
		end
	end
	local erabi: Sho? = nil
	for _, sho in input.sho do
		local at = wana.haitta[sho.id]
		if at == nil or Kyuchi.aiteChuKa(state, sho.id) then
			continue
		end
		local ima = erabi
		if not ima then
			erabi = sho
			continue
		end
		local imaAt = wana.haitta[ima.id] :: number
		local jun = Kyuchi.kouhoJunOf(teigi, sho.id) :: number
		local imaJun = Kyuchi.kouhoJunOf(teigi, ima.id) :: number
		if at < imaAt or (at == imaAt and (jun < imaJun or (jun == imaJun and sho.id < ima.id))) then
			erabi = sho
		end
	end
	return erabi
end

-- 行 teigi が、囲む兵が尽きても頭を倒すまで救えない行か（欄 kashiraDake。2 隊で囲む行 fukuhei2 は、書かなくてもこの決まり。#665）
function Kyuchi.kashiraDakeKa(teigi: Dankai.Kyuchi): boolean
	return teigi.kashiraDake == true or teigi.fukuhei2 ~= nil
end

-- 見回りを 1 回進める。state を書き換え、起きたことを順に返す
function Kyuchi.susumeru(state: State, input: Nyuryoku, params: Params?): { Dekigoto }
	local p = params or Config.Kyuchi
	local dekigoto: { Dekigoto } = {}
	local now = input.now
	-- 進んでいる罠を先に見る（終わった罠の分だけ、同じ見回りで次の罠が発動できる）
	for _, wana in state.list do
		local id = wana.teigi.id
		if wana.jotai == "Yocho" then
			local sho = shoOf(input.sho, wana.sho)
			if not sho then
				-- 予兆の間に将が倒れた。囲まずに待ちへ戻す
				table.insert(dekigoto, { shurui = "Modosu", wana = id, sho = wana.sho, butai = wana.butai })
				wana.jotai = "Machi"
				wana.sho, wana.butai, wana.ichi, wana.yochoAt = nil, nil, nil, nil
				wana.serifuAt, wana.hanashitaAt, wana.serifuByo, wana.shiraseAt = nil, nil, nil, nil
				table.clear(wana.haitta)
			elseif nushiTaoretaKa(wana, input) then
				-- 予兆の間に罠の主が倒された。囲まずに消える（止めた部隊は放す）
				table.insert(dekigoto, { shurui = "Modosu", wana = id, sho = wana.sho, butai = wana.butai })
				table.insert(dekigoto, owaru(wana, "Kieta", "NushiNashi", now))
			elseif now - (wana.yochoAt :: number) >= p.YochoByo then
				wana.jotai = "Kakomi"
				wana.kakomiAt = now
				wana.hajimeHealth = sho.health
				wana.hajimeHeisu = nil
				table.insert(
					dekigoto,
					{ shurui = "Kakomu", wana = id, sho = wana.sho, butai = wana.butai, ichi = wana.ichi }
				)
			end
		elseif wana.jotai == "Kakomi" then
			local sho = shoOf(input.sho, wana.sho)
			local fukuhei = input.fukuhei[id]
			if not sho then
				table.insert(dekigoto, owaru(wana, "Utareta", "Utareta", now))
			elseif nushiTaoretaKa(wana, input) then
				-- 罠の主が倒された。囲まれている将は自由になる（#343）
				table.insert(dekigoto, owaru(wana, "Tasuketa", "Nushi", now))
			elseif not fukuhei then
				-- 出した伏兵が 1 度も見えないまま無い = 出せなかった。見えた後に無い = 尽きた
				if wana.hajimeHeisu == nil then
					table.insert(dekigoto, owaru(wana, "Kieta", "FukuheiNashi", now))
				else
					table.insert(dekigoto, owaru(wana, "Tasuketa", "Zenmetsu", now))
				end
			elseif not fukuhei.kashira then
				table.insert(dekigoto, owaru(wana, "Tasuketa", "Kashira", now))
			elseif fukuhei.heisu <= 0 and not Kyuchi.kashiraDakeKa(wana.teigi) then
				table.insert(dekigoto, owaru(wana, "Tasuketa", "Zenmetsu", now))
			else
				wana.hajimeHeisu = math.max(wana.hajimeHeisu or 0, fukuhei.heisu)
			end
		end
	end
	local imaJun = if input.dan then state.danJun[input.dan] else nil
	if input.dan ~= state.banDan then
		state.banDan, state.banAt = input.dan, now
	end
	-- 発動できる罠（囲む相手が地域にいる）を、相手が入ったのが早い順に並べる（同じ時刻は表の順）
	local koho: { { wana: Wana, chushin: Point, at: number, jun: number } } = {}
	for index, wana in state.list do
		if wana.jotai ~= "Machi" then
			continue
		end
		local jun = state.danJun[wana.teigi.dan]
		if nushiTaoretaKa(wana, input) then
			-- 発動する前に罠の主が倒された（主のいない伏兵は出ない）
			table.insert(dekigoto, owaru(wana, "Kieta", "NushiNashi", now))
			continue
		end
		if input.zenbuSunda or (imaJun ~= nil and jun ~= nil and imaJun > jun) then
			-- 味方の将が来ないまま段が進んだ
			table.insert(dekigoto, owaru(wana, "Kieta", "DanOwari", now))
			continue
		end
		local chushin = input.chushin[wana.teigi.id]
		if imaJun == nil or imaJun ~= jun or not chushin then
			continue
		end
		-- 段の番が来てから待つ秒（行の欄 matsuByo。#660）の間は、まだ仕掛からない
		if now - (state.banAt or now) < (wana.teigi.matsuByo or 0) then
			continue
		end
		local sho = erabu(state, wana, input, chushin)
		if sho then
			table.insert(koho, { wana = wana, chushin = chushin, at = wana.haitta[sho.id] or now, jun = index })
		end
	end
	table.sort(koho, function(a, b)
		if a.at ~= b.at then
			return a.at < b.at
		end
		return a.jun < b.jun
	end)
	for _, item in koho do
		local wana = item.wana
		-- 先に発動した罠が同じ将を取っていれば、残りの将から選び直す
		local sho = erabu(state, wana, input, item.chushin)
		if not sho or Kyuchi.dojiOf(state) >= p.DojiJogen or Kyuchi.kasanenaiMachiKa(state, wana, now, p) then
			continue
		end
		table.insert(dekigoto, hatsudo(wana, sho, now))
	end
	-- 不覚の台詞（#365）: この見回りで予兆に入った行に出だしを割り当て、出だしを過ぎた行の台詞を返す
	serifuNaraberu(state, dekigoto, now, p)
	serifuTasu(state, dekigoto, now)
	return dekigoto
end

-- 済む時に窮地を起こす段（Dankai.luau の段の欄 kyuchiOkosu。#343）danId が、条件を満たして済んだ。その段の待っている罠を、
-- 地域を見ずにその場で発動させて（予兆に入る）、起きたことを表の順に返す（動かす側が見回りの出来事と同じに起こす）。
-- 相手は、行の相手になれて（生きて兵のいる部隊を率いている。shoList は見回りの入力と同じ並び）、ほかの罠の相手でない将の
-- うち、行の kouho の順、その次にキャラクター ID の順で最初の 1 人。重ねない欄は見ない。同時の上限（DojiJogen）は守る。
-- 主が倒された行・相手のいない行・上限を超えた行は待ちのまま残す（次の見回りが、今までどおり消す）。もう発動している行
-- （予兆・囲み）と済んだ行には触らない。欄の無い段では呼ばない（呼ぶ側は Dankai.susumu の返す kyuchiOkosu の段だけを渡す）
function Kyuchi.danOwariOkosu(
	state: State,
	danId: string,
	shoList: { Sho },
	now: number,
	nushiTaoreta: { [string]: boolean }?,
	params: Params?
): { Dekigoto }
	local p = params or Config.Kyuchi
	local dekigoto: { Dekigoto } = {}
	for _, wana in state.list do
		local teigi = wana.teigi
		if
			teigi.dan ~= danId
			or wana.jotai ~= "Machi"
			or nushiTaoretaKa(wana, { nushiTaoreta = nushiTaoreta })
			or Kyuchi.dojiOf(state) >= p.DojiJogen
		then
			continue
		end
		local erabi: Sho? = nil
		for _, sho in shoList do
			if not aiteDekiru(teigi, sho) or Kyuchi.aiteChuKa(state, sho.id) then
				continue
			end
			local ima = erabi
			if not ima then
				erabi = sho
				continue
			end
			local jun = Kyuchi.kouhoJunOf(teigi, sho.id) :: number
			local imaJun = Kyuchi.kouhoJunOf(teigi, ima.id) :: number
			if jun < imaJun or (jun == imaJun and sho.id < ima.id) then
				erabi = sho
			end
		end
		if erabi then
			table.insert(dekigoto, hatsudo(wana, erabi, now))
		end
	end
	-- 不覚の台詞（#365）は見回りの発動と同じ（1 人目はこの場で返し、次からは見回りが出だしを過ぎた時に返す）
	serifuNaraberu(state, dekigoto, now, p)
	serifuTasu(state, dekigoto, now)
	return dekigoto
end

-- ステージの罠の主の部隊 ID（行の欄 nushi。表の順。同じ主は 1 回）
function Kyuchi.nushiListOf(state: State): { string }
	local list: { string } = {}
	for _, wana in state.list do
		local nushi = wana.teigi.nushi
		if nushi and not table.find(list, nushi) then
			table.insert(list, nushi)
		end
	end
	return list
end

-- 待っている罠 id を、段と地域を見ずに将 sho で発動させる（窓口の OkosuKyuchi。確認用）。予兆から先は見回りと同じ。
-- 発動したら出来事の並び（予兆と、台詞を持つ将なら不覚の台詞。#365）、できなければ理由の文字列（罠が無い・待っていない・
-- 将がもう相手・部隊を率いていない・同時の上限）
function Kyuchi.okosu(state: State, id: string, sho: Sho, now: number, params: Params?): ({ Dekigoto }?, string?)
	local p = params or Config.Kyuchi
	local wana = Kyuchi.find(state, id)
	if not wana then
		return nil, "NoWana"
	elseif wana.jotai ~= "Machi" then
		return nil, `Jotai{wana.jotai}`
	elseif Kyuchi.aiteChuKa(state, sho.id) then
		return nil, "AiteChu"
	elseif sho.butai == nil or sho.heisu <= 0 or sho.health <= 0 then
		return nil, "NoButai"
	elseif Kyuchi.dojiOf(state) >= p.DojiJogen then
		return nil, "DojiJogen"
	end
	local dekigoto = { hatsudo(wana, sho, now) }
	serifuNaraberu(state, dekigoto, now, p)
	serifuTasu(state, dekigoto, now)
	return dekigoto, nil
end

-- 予兆を出す点（将の位置 ichi の周りに、YochoKazu 個を等しい角度で、YochoHankei 離して並べる）
function Kyuchi.yochoTenOf(ichi: Point, params: Params?): { Point }
	local p = params or Config.Kyuchi
	local ten: { Point } = {}
	for index = 1, p.YochoKazu do
		local kaku = (index - 1) / p.YochoKazu * math.pi * 2
		table.insert(ten, {
			x = ichi.x + math.cos(kaku) * p.YochoHankei,
			z = ichi.z + math.sin(kaku) * p.YochoHankei,
		})
	end
	return ten
end

-- 将の位置 ichi から、地域の中心 chushin の側へ zure 離れた点。将が中心にいれば北（z の -）
local function chushinGawaOf(ichi: Point, chushin: Point, zure: number): Point
	local dx, dz = chushin.x - ichi.x, chushin.z - ichi.z
	local nagasa = math.sqrt(dx * dx + dz * dz)
	if nagasa < 1 then
		dx, dz, nagasa = 0, -1, 1
	end
	return { x = ichi.x + dx / nagasa * zure, z = ichi.z + dz / nagasa * zure }
end

-- 伏兵の頭の部隊を出す場所。将の位置 ichi から、地域の中心 chushin の側へ KashiraZure。2 隊目（ban = 2。#665）は、将をはさんで
-- 反対側
function Kyuchi.kashiraIchiOf(ichi: Point, chushin: Point, params: Params?, ban: number?): Point
	local p = params or Config.Kyuchi
	return chushinGawaOf(ichi, chushin, if ban == 2 then -p.KashiraZure else p.KashiraZure)
end

-- 囲みの間の煙の柱（行の欄 kemuri。#665）を立てる場所。伏兵の頭と将の並びから真横へ Kemuri.Zure（斬り合う 2 人の間を隠さない）
function Kyuchi.kemuriIchiOf(ichi: Point, chushin: Point, params: Params?): Point
	local p = params or Config.Kyuchi
	local mae = chushinGawaOf(ichi, chushin, p.Kemuri.Zure)
	return { x = ichi.x - (mae.z - ichi.z), z = ichi.z + (mae.x - ichi.x) }
end

-- 行 teigi で囲む伏兵の部隊 ID（1 隊目、あれば 2 隊目 fukuhei2。#665）
function Kyuchi.fukuheiListOf(teigi: Dankai.Kyuchi): { string }
	local list = { teigi.fukuhei }
	if teigi.fukuhei2 then
		table.insert(list, teigi.fukuhei2)
	end
	return list
end

-- 囲む伏兵の隊ごとの今 list を、1 行の今にまとめる（#665。頭はどれか 1 人でも生きているか、兵数は合計。1 隊ならそのまま）
function Kyuchi.fukuheiMatome(list: { Fukuhei }): Fukuhei
	local matome: Fukuhei = { kashira = false, heisu = 0 }
	for _, tai in list do
		matome.kashira = matome.kashira or tai.kashira
		matome.heisu += tai.heisu
	end
	return matome
end

-- 将の体力 health を、最大 max の割合 wariai まで戻した値（#665。今がそれより多ければ、そのまま）
function Kyuchi.kaifukuOf(health: number, max: number, wariai: number): number
	return math.max(health, max * math.clamp(wariai, 0, 1))
end

-- 段の表の欄 shita（体力の下限。#665）で、段 dan の番の今、将 id に付ける下限の割合。段の外・書いていない将・囲まれている間
-- （kakomare）は nil（下限なし）
function Kyuchi.shitaOf(
	shita: { dan: { string }, jonin: { string }, wariai: number }?,
	dan: string?,
	id: string,
	kakomare: boolean
): number?
	if not shita or not dan or kakomare then
		return nil
	end
	return if table.find(shita.dan, dan) and table.find(shita.jonin, id) then shita.wariai else nil
end

-- 伏兵の場所に出る罠の主（行の欄 nushiSoba。#500）の部隊を出す場所。最初に囲まれる将の位置 ichi から、地域の中心 chushin の
-- 側へ NushiZure（伏兵の頭と同じ向きで、頭より先）
function Kyuchi.nushiIchiOf(ichi: Point, chushin: Point, params: Params?): Point
	local p = params or Config.Kyuchi
	return chushinGawaOf(ichi, chushin, p.NushiZure)
end

-- 囲んでいる間、囲む部隊に付ける個体の並び方（#356。部隊の省ける欄。KotaiNarabi.luau）。囲まれた将 shoId を中心に、
-- 半径 WaHankei の輪に WaKazu の席。2 隊で囲む行（taiKazu = 2。#665）は、ban 番目の隊が 1 つおきの席を半分ずつ使う
function Kyuchi.narabiOf(shoId: string, params: Params?, ban: number?, taiKazu: number?): KotaiNarabi.Narabi
	local p = params or Config.Kyuchi
	local tai = math.max(taiKazu or 1, 1)
	return {
		shurui = "Wa",
		jonin = shoId,
		hankei = p.WaHankei,
		kazu = math.ceil(p.WaKazu / tai),
		tobi = if tai > 1 then tai else nil,
		hajime = if tai > 1 then (ban or 1) - 1 else nil,
	}
end

-- 囲んでいる間、囲む部隊に付ける枠の優先（#356。部隊の省ける欄。その部隊の個体を先に出す数 = 輪の席の数。GeninKotai.luau の
-- 「先に出す数」）。taiKazu 隊で囲む行は、席と同じく隊ごとに分ける（#665）
function Kyuchi.wakuSakiOf(params: Params?, taiKazu: number?): number
	local p = params or Config.Kyuchi
	return math.ceil(p.WaKazu / math.max(taiKazu or 1, 1))
end

-- 名前を 1 本にまとめる（「令・紫苑」。知らせと同じまとめ方。長ければ「カルマら3人」）
function Kyuchi.matomeNameOf(names: { string }): string
	return GundanNotice.matomeNameOf(names)
end

-- 目標の文の符号（文字の表の Mokuhyo.Kyuchi「{name}を救え！」。#462）。サーバーが目標の文の Attribute（Dankai.MOKUHYO_ATTRIBUTE）
-- に書き、読む画面が Dankai.hyojiBunOf で今の言語の文に解く。names は将の名前の符号（上忍のデータの displayFugo）で、まとめ方は
-- 知らせと同じ（GundanNotice.matomeNameFugoOf。長さは日本語の文で決める）。誰もいなければ nil
function Kyuchi.mokuhyoFugoOf(names: { string }): string?
	if #names == 0 then
		return nil
	end
	return Moji.fugo(MOKUHYO_KEY, { name = GundanNotice.matomeNameFugoOf(names) })
end

-- 目標の文（「令・紫苑を救え！」）を今の言語で組んだもの（mokuhyoFugoOf を解いた文）。誰もいなければ nil
function Kyuchi.mokuhyoTextOf(names: { string }): string?
	local fugo = Kyuchi.mokuhyoFugoOf(names)
	return if fugo then Moji.toku(fugo) else nil
end

-- 今、囲まれている将の罠（表の順。予兆の間は入れない。目標の文と光は、このうち「救え」を出してよい罠 = sukueListOf）
function Kyuchi.kakomiListOf(state: State): { Wana }
	local list: { Wana } = {}
	for _, wana in state.list do
		if wana.jotai == "Kakomi" then
			table.insert(list, wana)
		end
	end
	return list
end

-- 台詞を出せなかった行 id（SerifuService が断った）の台詞の出だしを忘れる（#365。台詞なしで「救え」を待たせない。
-- 囲んだらすぐ出る）
function Kyuchi.serifuWasureru(state: State, id: string)
	local wana = Kyuchi.find(state, id)
	if wana then
		wana.serifuAt = nil
	end
end

-- 罠 wana の「救え」（目標の文・目標の光と、知らせ「囲まれた！」）を、時刻 now に出してよいか（#365）。囲んでいる行だけ。
-- 不覚の台詞を言う行は、その行の台詞の出だし serifuAt から SukueMaByo 秒を過ぎてから、台詞を持たない行は囲んだらすぐ。
-- 予兆の間と、片付いた行（救えた・倒された・消えた・待ちへ戻った）は、その時刻の前でも後でも false
function Kyuchi.sukueDeruKa(wana: Wana, now: number, params: Params?): boolean
	if wana.jotai ~= "Kakomi" then
		return false
	end
	local p = params or Config.Kyuchi
	local serifuAt = wana.serifuAt
	return serifuAt == nil or now >= serifuAt + p.SukueMaByo
end

-- 時刻 now に「救え」を出してよい罠（表の順。目標の文と光はこの並びから作る）
function Kyuchi.sukueListOf(state: State, now: number, params: Params?): { Wana }
	local list: { Wana } = {}
	for _, wana in state.list do
		if Kyuchi.sukueDeruKa(wana, now, params) then
			table.insert(list, wana)
		end
	end
	return list
end

-- 罠 wana の知らせを今出してよいか（まだ出していない・伏兵を出せた・「救え」を出してよい）
local function shiraseDeruKa(wana: Wana, now: number, deta: { [string]: boolean }, params: Params?): boolean
	return wana.shiraseAt == nil and deta[wana.teigi.id] == true and Kyuchi.sukueDeruKa(wana, now, params)
end

-- 罠 wana と同じ組（同じ呼び出しで予兆に入った = 予兆の時刻 yochoAt が同じ行。#372）に、まだ知らせを出していなくて、今は
-- 出せない行（予兆の間・台詞の出だしから SukueMaByo 秒の前・伏兵が見えない）が残っているか。片付いた行（救えた・倒された・
-- 消えた・待ちへ戻った）は待たない
local function kumiMachiKa(state: State, wana: Wana, now: number, deta: { [string]: boolean }, params: Params?): boolean
	local yochoAt = wana.yochoAt
	if yochoAt == nil then
		return false
	end
	for _, hoka in state.list do
		if
			hoka ~= wana
			and hoka.yochoAt == yochoAt
			and hoka.shiraseAt == nil
			and (hoka.jotai == "Yocho" or hoka.jotai == "Kakomi")
			and not shiraseDeruKa(hoka, now, deta, params)
		then
			return true
		end
	end
	return false
end

-- 知らせ（「囲まれた！」か弱体。#339・#372）を今の見回りで出す罠を取り出す（表の順。動かす側が shiraseMatomeOf で 1 本に
-- まとめて送る）。「救え」を出してよく（sukueDeruKa）、まだ知らせを出していない罠で、伏兵を出せた罠（deta。罠の ID → true。
-- 出せなかった罠は次の見回りで消えるので知らせない）。同じ呼び出しで予兆に入った組（#365 の不覚の台詞を順に言う組）は、
-- 組の全員が出せるようになるまで待って一緒に取り出す（#372。1 人ずつ出すと台詞の後ろに並んで待ちの上限で外れた。#365 の
-- side 1）。組の行が片付けば、その行は待たない。取り出した罠には出した時刻を覚えて、次からは返さない
function Kyuchi.shiraseToru(state: State, now: number, deta: { [string]: boolean }, params: Params?): { Wana }
	local list: { Wana } = {}
	for _, wana in state.list do
		if shiraseDeruKa(wana, now, deta, params) and not kumiMachiKa(state, wana, now, deta, params) then
			table.insert(list, wana)
		end
	end
	for _, wana in list do
		wana.shiraseAt = now
	end
	return list
end

-- 取り出した知らせの罠 list（shiraseToru）を、知らせ 1 本ずつの中身にまとめる（#372）。弱体（jakutaiOf）が同じ行どうしを
-- 1 本にし（弱体の無い行は「囲まれた！」の 1 本）、本は最初に出てくる行の順、将は行の順。窮地の種類・ステージでは分けない
export type ShiraseMatome = { jakutai: string?, sho: { string } }

function Kyuchi.shiraseMatomeOf(list: { Wana }, params: Params?): { ShiraseMatome }
	local matome: { ShiraseMatome } = {}
	for _, wana in list do
		local sho = wana.sho
		if not sho then
			continue
		end
		local jakutai = Kyuchi.jakutaiOf(wana.teigi, params)
		local hon: ShiraseMatome? = nil
		for _, each in matome do
			if each.jakutai == jakutai then
				hon = each
				break
			end
		end
		if hon then
			table.insert(hon.sho, sho)
		else
			table.insert(matome, { jakutai = jakutai, sho = { sho } })
		end
	end
	return matome
end

-- 囲まれた将が倒された時に、窮地が足す士気の上下（味方軍を下げる量、敵軍を上げる量）。組 shiki の Utareta・UtaretaTeki は
-- 合計なので、将が倒れた時の共通の上下（gekihaGun = Shiki 節の Dekigoto の JoninGekiha の Gun。倒した側が上がり、倒された側が
-- 下がる）を引く。0 より小さくはしない
function Kyuchi.utaretaTashiOf(shiki: Config.KyuchiShiki, gekihaGun: number): (number, number)
	return math.max(shiki.Utareta - gekihaGun, 0), math.max(shiki.UtaretaTeki - gekihaGun, 0)
end

-- 見た目の種類 mitame の、予兆と伏兵の頭の現れの演出の種類（Aura 節の Araware の名前）。無ければ nil
function Kyuchi.arawareOf(mitame: string, params: Params?): string?
	local p = params or Config.Kyuchi
	local row = p.Mitame[mitame]
	return if row then row.Araware else nil
end

-- 行 teigi に囲まれた将に掛ける弱体（#372。見た目の種類の欄 Jakutai。Config.luau の Jakutai 節の Teigi の名前）。無ければ nil
function Kyuchi.jakutaiOf(teigi: Dankai.Kyuchi, params: Params?): string?
	local p = params or Config.Kyuchi
	local row = p.Mitame[teigi.mitame]
	return if row then row.Jakutai else nil
end

-- 罠の表 list の検査。問題の文の並びを返す（無ければ空）
-- - danIds は同じステージの段の ID、kyotenOf は配置の拠点か、machi は待つ部隊の ID → 率いる上忍、mikataSho は味方軍の
--   部隊の将か、heisuOf は部隊の開始時の兵数、serifu は台詞の ID があるか
function Kyuchi.kensa(
	list: { Dankai.Kyuchi },
	danIds: { string },
	kyotenOf: (id: string) -> boolean,
	machi: { [string]: string },
	mikataSho: (id: string) -> boolean,
	heisuOf: (butaiId: string) -> number?,
	serifu: (id: string) -> boolean,
	params: Params?
): { string }
	local p = params or Config.Kyuchi
	local mondai: { string } = {}
	local ids: { [string]: boolean } = {}
	local fukuhei: { [string]: string } = {}
	for _, teigi in list do
		local id = teigi.id
		if ids[id] then
			table.insert(mondai, `窮地 {id} が重なっている`)
		end
		ids[id] = true
		if not table.find(danIds, teigi.dan) then
			table.insert(mondai, `窮地 {id} の段 {teigi.dan} は段の表に無い`)
		end
		if not kyotenOf(teigi.chiiki.kyoten) then
			table.insert(mondai, `窮地 {id} の地域の拠点 {teigi.chiiki.kyoten} が配置に無い`)
		end
		if teigi.chiiki.size.x <= 0 or teigi.chiiki.size.z <= 0 then
			table.insert(mondai, `窮地 {id} の地域の大きさが 0 以下`)
		end
		for _, tai in Kyuchi.fukuheiListOf(teigi) do
			if machi[tai] == nil then
				table.insert(mondai, `窮地 {id} の伏兵 {tai} が、将の率いる待つ部隊に無い`)
			elseif (heisuOf(tai) or 0) <= 0 then
				table.insert(mondai, `窮地 {id} の伏兵 {tai} の兵数が Butai 節の Heisu に無い`)
			end
			if fukuhei[tai] then
				table.insert(mondai, `窮地 {id} の伏兵 {tai} は {fukuhei[tai]} も使う`)
			end
			fukuhei[tai] = id
		end
		local kaifuku = teigi.kaifuku
		if kaifuku ~= nil and not (kaifuku > 0 and kaifuku <= 1) then
			table.insert(
				mondai,
				`窮地 {id} の戻す体力の割合（kaifuku）は 0 より大きく 1 以下にする`
			)
		end
		local hikei = teigi.hikei
		if hikei ~= nil and hikei.shurui ~= "Rakuseki" and hikei.shurui ~= "Daikakei" then
			table.insert(mondai, `窮地 {id} の秘計 {tostring(hikei.shurui)} は、落石か大火計にする`)
		end
		-- 罠の主（#343）は、将の率いる待つ部隊で、兵数がある（何行でも同じ主を書ける。伏兵の頭の部隊とは別の部隊）
		local nushi = teigi.nushi
		if nushi ~= nil then
			if machi[nushi] == nil then
				table.insert(mondai, `窮地 {id} の罠の主 {nushi} が、将の率いる待つ部隊に無い`)
			elseif (heisuOf(nushi) or 0) <= 0 then
				table.insert(mondai, `窮地 {id} の罠の主 {nushi} の兵数が Butai 節の Heisu に無い`)
			end
		else
			if teigi.nushiSoba then
				table.insert(mondai, `窮地 {id} の nushiSoba は、罠の主 nushi が要る`)
			end
			local matsu = teigi.matsuByo
			if matsu ~= nil and not (matsu > 0) then
				table.insert(mondai, `窮地 {id} の待つ秒（matsuByo）は 0 より大きい数にする`)
			end
			if teigi.nushiDanOwari then
				table.insert(mondai, `窮地 {id} の nushiDanOwari は、罠の主 nushi が要る`)
			end
		end
		if teigi.aite.kimekata ~= "Saisho" then
			table.insert(mondai, `窮地 {id} の相手の決め方 {tostring(teigi.aite.kimekata)} は無い`)
		end
		for _, sho in teigi.aite.kouho or {} do
			if not mikataSho(sho) then
				table.insert(mondai, `窮地 {id} の相手 {sho} が味方軍の部隊の将に無い`)
			end
			-- お礼を出さない行（oreiNashi。#665）は、お礼の台詞が無くてよい
			local orei = if teigi.oreiNashi then nil else Kyuchi.oreiOf(sho)
			if not orei and not teigi.oreiNashi then
				table.insert(mondai, `窮地 {id} の相手 {sho} のお礼の台詞が無い`)
			elseif orei and not serifu(orei.id) then
				table.insert(
					mondai,
					`窮地 {id} の相手 {sho} のお礼の台詞 {orei.id} が台詞の表に無い`
				)
			end
			-- 不覚の台詞（#365）は、行の見た目の種類ごとに持つ
			local fukaku = Kyuchi.fukakuOf(sho, teigi.mitame)
			if not fukaku then
				table.insert(
					mondai,
					`窮地 {id} の相手 {sho} の不覚の台詞（見た目 {teigi.mitame}）が無い`
				)
			elseif not serifu(fukaku.id) then
				table.insert(
					mondai,
					`窮地 {id} の相手 {sho} の不覚の台詞 {fukaku.id} が台詞の表に無い`
				)
			end
		end
		if p.Tsuyosa[teigi.tsuyosa] == nil then
			table.insert(mondai, `窮地 {id} の tsuyosa {teigi.tsuyosa} は Kyuchi 節の Tsuyosa に無い`)
		end
		if p.Shiki[teigi.shiki] == nil then
			table.insert(mondai, `窮地 {id} の shiki {teigi.shiki} は Kyuchi 節の Shiki に無い`)
		end
		-- 将の弱体（#372）は、見た目の種類の欄 Jakutai から引く。定義があり、罠の主が倒れた時に解ける弱体の行は主を書く
		local jakutai = Kyuchi.jakutaiOf(teigi, p)
		if jakutai ~= nil then
			local jakutaiTeigi = Config.Jakutai.Teigi[jakutai]
			if jakutaiTeigi == nil then
				table.insert(mondai, `窮地 {id} の弱体 {jakutai} は Jakutai 節の Teigi に無い`)
			elseif jakutaiTeigi.Tokeru == "Nushi" and nushi == nil then
				table.insert(
					mondai,
					`窮地 {id} の弱体 {jakutai} は罠の主で解けるが、行に罠の主 nushi が無い`
				)
			end
		end
		local araware = Kyuchi.arawareOf(teigi.mitame, p)
		if araware == nil then
			table.insert(mondai, `窮地 {id} の mitame {teigi.mitame} は Kyuchi 節の Mitame に無い`)
		elseif Config.Aura.Araware[araware] == nil then
			table.insert(
				mondai,
				`窮地 {id} の mitame {teigi.mitame} の演出 {araware} は Aura 節の Araware に無い`
			)
		end
	end
	-- 同じ主を持つ行は、主の出る所（nushiSoba）と、段が過ぎた時に出すか（nushiDanOwari。#500）をそろえる（主は最初に
	-- 発動した行・最初に消えた行の欄で出るので、ずれると順で変わる）
	local sobaOf: { [string]: boolean } = {}
	local danOwariOf: { [string]: boolean } = {}
	for _, teigi in list do
		local nushi = teigi.nushi
		if nushi ~= nil and fukuhei[nushi] then
			table.insert(
				mondai,
				`窮地 {teigi.id} の罠の主 {nushi} は、窮地 {fukuhei[nushi]} の伏兵の部隊`
			)
		end
		if nushi ~= nil then
			local soba = teigi.nushiSoba == true
			if sobaOf[nushi] == nil then
				sobaOf[nushi] = soba
			elseif sobaOf[nushi] ~= soba then
				table.insert(
					mondai,
					`窮地 {teigi.id} の nushiSoba が、同じ罠の主 {nushi} のほかの行とそろっていない`
				)
			end
			local danOwari = teigi.nushiDanOwari == true
			if danOwariOf[nushi] == nil then
				danOwariOf[nushi] = danOwari
			elseif danOwariOf[nushi] ~= danOwari then
				table.insert(
					mondai,
					`窮地 {teigi.id} の nushiDanOwari が、同じ罠の主 {nushi} のほかの行とそろっていない`
				)
			end
		end
	end
	return mondai
end

return Kyuchi
