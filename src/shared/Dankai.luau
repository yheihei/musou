--!strict
-- 段階の目標（#159 の PM判断 2026-11-17 17:48。伊賀2「伊賀の城 炎上」の襲来 → 救出 → 脱出）。
-- 「敵軍の首領を討つ・本陣を落とす」で終わらないステージの、順に済ませる目標の表と、進み方の判断を持つ。
-- Roblox の API は使わない。文は Serifu.luau（ID は表の mokuhyo）、数値は Config.luau の Dankai 節。
--
-- 決まり
-- - 表のあるステージは、段を上から順に済ませ、最後の段が済んだら表の勝ちの理由（shori）で勝つ
-- - 表のあるステージでは、ふだんの勝ち（敵軍の首領の撃破・敵軍の本陣の制圧）を勝ちにしない（kachiTomeru。段を飛ばして
--   終わらないように。ShohaiService が判定の前に外す）。負けの条件はふだんどおり
-- - 段の条件
--   | shurui | 済むとき |
--   |---|---|
--   | JoninGekiha | 上忍 jonin が1度撃破された（軍団の予備兵で再起しても済んだまま。誰が倒してもよい） |
--   | Totatsu | 出撃メンバーの誰かが、拠点 kyoten の中心から TotatsuHankei スタッド以内にいる |
-- - 撃破は、その段の番が来る前に起きても覚えておく（okiru）。番が来たときに済んでいれば、すぐ次の段へ進む
--   （先に奥御殿の将を倒してから大手門の将を倒しても、救出の段は倒し直さずに済む。倒す数は変わらない）
-- - 到達は、その段の番の間にいるかだけを見る（覚えない）。脱出の段の前に搦手門を通っても、済んだことにならない
-- - 目標の指示は、段の番が来たときに1回出す（Mokuhyo と同じ知らせの並び。対象が上忍ならミニマップの丸い強調も出る）
-- - 今の段の目標の文は、戦闘の出撃メンバーの間、知らせの並びに1枠だけ残して出す（nokosuBunOf。段が進んだら同じ枠の文を
--   替える。届いた指示は効果音と丸い強調だけを足す。todokiOf）
--
-- 流れ
-- - サーバー（DankaiService）が出撃のたびに new し、上忍の撃破を okiru で覚え、間隔ごとに到達を調べて susumu を呼ぶ
-- - susumu は、済んだ段と、新しく番の来た段（目標の指示を出す段）と、全部済んだかを返す

local Config = require("./Config")
local RemoteSchema = require("./RemoteSchema")

export type Joken = {
	shurui: "JoninGekiha" | "Totatsu",
	-- JoninGekiha: 撃破する上忍のキャラクター ID
	jonin: string?,
	-- Totatsu: たどり着く拠点 ID（半径は Config.luau の Dankai 節の TotatsuHankei）
	kyoten: string?,
}

export type Dan = {
	id: string,
	-- 番が来たときに出す目標の指示の ID（Serifu.luau の表）
	mokuhyo: string,
	joken: Joken,
}

export type Teigi = {
	dan: { Dan },
	-- 最後の段が済んだときの勝ちの理由
	shori: RemoteSchema.ResultReason,
}

-- 1回の出撃の記録
export type State = {
	stageId: string,
	-- 今の段の番号（1から）。全部済んだら段の数 + 1
	ima: number,
	-- 1度撃破された上忍
	gekiha: { [string]: boolean },
	-- 目標の指示を出した段の ID
	dashita: { [string]: boolean },
}

-- susumu の結果
export type Kekka = {
	-- この呼び出しで済んだ段の ID（済んだ順）
	sunda: { string },
	-- この呼び出しで番が来て、目標の指示をまだ出していない段（無ければ nil）
	tsugi: Dan?,
	-- 全部の段が済んだか
	owari: boolean,
}

local Dankai = {}

local definitions: { [string]: Teigi } = {
	-- 伊賀2「伊賀の城 炎上」の灰箱（Stages.luau・Haichi.luau の Iga2）。台本と人選ができるまでの仮の文と条件
	Iga2 = {
		dan = {
			-- 襲来: 大手門を破って居座る狐白の仮の役を退ける
			{ id = "Shurai", mokuhyo = "DankaiIga2Shurai", joken = { shurui = "JoninGekiha", jonin = "KariKohaku" } },
			-- 救出: 奥御殿を囲む咲耶の仮の役を退けて、令・結・紫苑・餡音を救い出す
			{
				id = "Kyushutsu",
				mokuhyo = "DankaiIga2Kyushutsu",
				joken = { shurui = "JoninGekiha", jonin = "KariSakuya" },
			},
			-- 脱出: 搦手門から城を落ちのびる
			{
				id = "Dasshutsu",
				mokuhyo = "DankaiIga2Dasshutsu",
				joken = { shurui = "Totatsu", kyoten = "Karamete" },
			},
		},
		shori = "Dasshutsu",
	},
}

Dankai.definitions = definitions

-- ステージ stageId の段階の目標の表。無いステージは nil
function Dankai.get(stageId: string?): Teigi?
	return if stageId then definitions[stageId] else nil
end

-- ステージ stageId で、ふだんの勝ち（敵軍の首領の撃破・敵軍の本陣の制圧）を勝ちにしないか。段階の目標の表があるステージだけ
function Dankai.kachiTomeru(stageId: string?): boolean
	return Dankai.get(stageId) ~= nil
end

-- 段の対象（目標の指示の丸い強調と、出すかの判断に使う名前）。上忍の撃破は上忍のキャラクター ID、到達は拠点 ID
function Dankai.taishoOf(dan: Dan): string
	return dan.joken.jonin or dan.joken.kyoten or dan.id
end

-- 目標の指示の ID から引く対象（全ステージ）。Mokuhyo.luau が、目標の ID かの判断と文と丸い強調に使う
function Dankai.taishoOfMokuhyo(): { [string]: string }
	local result: { [string]: string } = {}
	for _, teigi in definitions do
		for _, dan in teigi.dan do
			result[dan.mokuhyo] = Dankai.taishoOf(dan)
		end
	end
	return result
end

-- 今の段の ID と目標の文を、サーバー（DankaiService）が workspace に書く Attribute。無いステージと全部済んだ後は空
Dankai.IMA_ATTRIBUTE = "DankaiIma"
Dankai.MOKUHYO_ATTRIBUTE = "DankaiMokuhyo"

-- 今の段の目標を、知らせの並びに残して出す文（#159 の PM判断 2026-11-17 22:58。知らせが消えた後も今の目標を読めるように）。
-- attribute は workspace の MOKUHYO_ATTRIBUTE の値、active は戦闘の出撃メンバーの間か。残さないなら nil
-- （段階の目標の無いステージは Attribute が空なので、伊賀1などは今までどおり何も残らない）
function Dankai.nokosuBunOf(attribute: unknown, active: boolean): string?
	if not active or type(attribute) ~= "string" or attribute == "" then
		return nil
	end
	return attribute
end

export type Todoki = "Oto" | "Suteru" | "Ichiji"

-- 届いた目標の指示（知らせ）の出し方。dankai は段階の目標の指示か（ID が taishoOfMokuhyo にある）、text は届いた文、
-- nokoshi は今残して出している文（nokosuBunOf。無ければ nil）
-- | 返り値 | 出し方 |
-- |---|---|
-- | Oto | 残している枠と同じ文。枠は増やさず、効果音と丸い強調だけ |
-- | Suteru | 段階の目標だが今の段の文ではない（遅れて届いた前の段）。出さない |
-- | Ichiji | 段階の目標でない（伊賀1の「〜を撃破せよ！」など）。今までどおり、決まった秒数だけ出す |
function Dankai.todokiOf(dankai: boolean, text: string, nokoshi: string?): Todoki
	if not dankai then
		return "Ichiji"
	end
	return if nokoshi ~= nil and text == nokoshi then "Oto" else "Suteru"
end

-- 知らせの並びに出しておける件数の上限。目標を残して出している間は、その1枠ぶん減らす（並びの高さを今までより伸ばさない）
function Dankai.shiraseJogenOf(jogen: number, nokoshiAri: boolean): number
	return if nokoshiAri then math.max(jogen - 1, 1) else jogen
end

-- 残して出している目標の枠を、今見せるか（#159 の PM判断 2026-11-19）。
-- - タッチの配置でなければ、いつも見せる
-- - スマホの小さい画面は、並びを 1 段で使う（会話の枠の下へ寄せた並びが 2 段になると、844×390 で 2 段目がガードのボタンに
--   掛かった。2026-11-18 の Studio）。ほかの知らせか撃破の札が見えている間は隠し、消えたら戻す
-- - タブレットのタッチの配置は、残す枠ともう 1 段が操作ボタンに掛からずに入る（niDan。HikeiNoticeOrikaeshi.danAkiOf）なら
--   2 段で見せたままにする。入らない間は、ほかの知らせが見えている間だけ隠す。撃破の札では隠さない（札の側を出さない。
--   fudaNaraberuOf。連続撃破が続く間、今の目標が読めなくならないように）
-- shirase は並びに見えているほかの知らせの数（撃破の札を除く）、fuda は撃破の札が並びに見えているか
function Dankai.nokoshiMieruOf(touch: boolean, sumaho: boolean, niDan: boolean, shirase: number, fuda: boolean): boolean
	if not touch then
		return true
	end
	if sumaho then
		return shirase <= 0 and not fuda
	end
	return niDan or shirase <= 0
end

-- 撃破の札を、知らせの並びに出してよいか（#159 の PM判断 2026-11-19）。タブレットのタッチの配置で、目標を残して出していて、
-- 残す枠ともう 1 段が操作ボタンに掛からずに入らない間は出さない（狭いときは今の目標を先に残し、連続撃破の札を見送る）。
-- スマホの小さい画面と PC は今までどおり（スマホは連続撃破の札をもともと出さない。GekihaEnshutsu.fudaDasuOf）
function Dankai.fudaNaraberuOf(touch: boolean, sumaho: boolean, niDan: boolean, nokoshiAri: boolean): boolean
	return not (touch and not sumaho and nokoshiAri and not niDan)
end

-- 上忍の軍団の知らせ（GundanNotice の kind）が、新しい目標へゆずれる退避の知らせか（#159 の PM判断 2026-11-19 09:45）。
-- 相手の軍の上忍の一時退避（予備兵がある）だけ。予備兵なしの一時退避（Fuka。見出しは同じ「一時退避」で、添える文が
-- 「予備兵なし」）はゆずらない（#159 の PM判断 2026-11-19 11:45「予備兵が無いことを会話が伝えていなければ、黙って隠さない」。
-- 退避の台詞は戻ると約束する文を外すだけで、予備兵が無いとは言わない。TaihiSerifu.erabu）。危機の知らせ（kiki。自分の軍の
-- 上忍の一時退避など）もゆずらない。再出撃・撤退・敵将の撃破・補充の帰還もゆずらない
function Dankai.taihiShiraseOf(kind: string, kiki: boolean): boolean
	return not kiki and kind == "Taihi"
end

-- 会話の枠に出している台詞が、表示名 name の上忍の一時退避を説明しているか。taihi は出している台詞が倒れた本人の
-- 一時退避の文か（TaihiSerifu.isTaihi）、washa はその話者の表示名（台詞を出していなければ nil）
function Dankai.taihiSetsumeiOf(taihi: boolean, washa: string?, name: string): boolean
	return taihi and washa ~= nil and washa == name
end

-- 退避の知らせ（taihiShiraseOf）を出す前に、ゆずるかが決まるまで少し待つか（Config.luau の Dankai 節の TaihiMachiByo 秒）。
-- 目標を残して出しているタッチの配置の間だけ（1 段しか入らないかは、退避の台詞の枠が出てから決まるので、ここでは見ない）。
-- PC と、目標を残して出していないステージは待たない
function Dankai.taihiMatsuOf(touch: boolean, nokoshiAri: boolean): boolean
	return touch and nokoshiAri
end

-- 待っている退避の知らせ（taihiMatsuOf）を、待つ秒が過ぎる前にすぐ出すか。会話の枠がその退避を説明していて（setsumei。
-- 退避の台詞の枠が置かれた後）、タブレットのタッチの配置で残す枠ともう 1 段が入る（niDan）なら、ゆずらないと決まるので
-- すぐ出す（待つと、広い画面で新しい目標が上の段に一度出てから下の段へ動いた。2026-11-19 の Studio）。
-- スマホの小さい画面と 2 段が入らない間は、段の進みが届くのを待つ
function Dankai.taihiSuguOf(sumaho: boolean, niDan: boolean, setsumei: boolean): boolean
	return setsumei and not sumaho and niDan
end

-- 待っていた退避の知らせ（taihiMatsuOf）を、出さずに終えるか。待つ間に後から出た知らせ（ato 件。目標の枠・保持・ゆずって
-- いる枠は数えない）だけで、並びに出しておける件数（jogen）が埋まっているとき。待たずに出していれば、後の知らせに押し出されて
-- いた（古い順に消す）ので、同じ結果にする（遅れて出して、後から届いた危機の知らせを押し出さない）
function Dankai.taihiOsareOf(ato: number, jogen: number): boolean
	return ato >= jogen
end

-- 退避の知らせ（taihiShiraseOf）を並びに出さず、進んだばかりの段の新しい目標を先に見せるか（#159 の PM判断 2026-11-19 09:45
-- 「段が進んで 1 段しか入らないときは、次にやることを先に。退避の様子は会話が説明していればゆずってよい」）。
-- - 目標を残して出していて、残す枠ともう 1 段が入らない間だけ（スマホの小さい画面はいつも 1 段。タブレットのタッチの配置は
--   niDan でない間）。PC と 2 段が入る間は、今までどおり知らせと目標を並べる
-- - 段が進んでから Config.luau の Dankai 節の TaihiYuzuriByo 秒まで（keika は進んでからの秒。この出撃でまだ進んでいなければ nil）
-- - 会話の枠がその退避を説明している間だけ（setsumei。taihiSetsumeiOf）。説明の無い退避の知らせは今までどおり出す
-- ゆずった知らせは出し直さない（効果音は今までどおり鳴る）
function Dankai.taihiYuzuruOf(
	touch: boolean,
	sumaho: boolean,
	niDan: boolean,
	nokoshiAri: boolean,
	keika: number?,
	setsumei: boolean
): boolean
	if not touch or not nokoshiAri or not setsumei then
		return false
	end
	if not sumaho and niDan then
		return false
	end
	return keika ~= nil and keika >= 0 and keika <= Config.Dankai.TaihiYuzuriByo
end

-- 待っていた退避の知らせ（taihiMatsuOf）を、待つ秒が過ぎても出さずに持っておくか（#159 の PM判断 2026-11-19 11:45
-- 「順番待ちの、重なるだけの退避の知らせが目標を隠すならゆずらせる」）。その上忍本人の一時退避の台詞が会話の枠の順番を
-- 待っている間（machiSerifu。2 人を同時に倒すと、台詞は 1 本ずつ出るので 2 人目は数秒待つ）。ほかの条件は taihiYuzuruOf と
-- 同じで、段が進んでからの秒（keika）と画面の形（touch・sumaho・niDan）は持ち始めるときに 1 回だけ見る（台詞の番が
-- 来るのが TaihiYuzuriByo 秒より後でも、持っている間に画面の形が変わっても、持っている間は出さない。持った後の
-- 決め方は taihiMotsuOwariOf）
function Dankai.taihiMotsuOf(
	touch: boolean,
	sumaho: boolean,
	niDan: boolean,
	nokoshiAri: boolean,
	keika: number?,
	machiSerifu: boolean
): boolean
	return Dankai.taihiYuzuruOf(touch, sumaho, niDan, nokoshiAri, keika, machiSerifu)
end

-- 持っている退避の知らせ（taihiMotsuOf）をどうするか
-- - Yuzuru: その上忍の一時退避の台詞の番が来て会話の枠に出た（setsumei）。知らせは出さずに終える（会話が説明している）
-- - Motsu: 台詞がまだ順番を待っている（machiSerifu）。持ったまま
-- - Suteru: 戦闘の出撃メンバーの間から外れた（sentoChu でない。決着・リザルト）。出さない
-- - Dasu: 台詞が出ないまま順番待ちから外れた（押し出し・矛盾の整理）か、待ちの期限（Config.luau の TaihiSerifu 節の
--   MachiMax 秒）を過ぎて番が来ても出ない。会話が説明しないので、知らせを出す（黙って隠さない。その時に後の知らせで
--   並びが埋まっていれば出さない。taihiOsareOf）
export type MotsuOwari = "Yuzuru" | "Motsu" | "Suteru" | "Dasu"

function Dankai.taihiMotsuOwariOf(setsumei: boolean, machiSerifu: boolean, sentoChu: boolean): MotsuOwari
	if not sentoChu then
		return "Suteru"
	elseif setsumei then
		return "Yuzuru"
	elseif machiSerifu then
		return "Motsu"
	end
	return "Dasu"
end

-- 出撃ごとの記録を新しく作る。段階の目標の無いステージは nil
function Dankai.new(stageId: string): State?
	if not definitions[stageId] then
		return nil
	end
	return { stageId = stageId, ima = 1, gekiha = {}, dashita = {} }
end

-- 今の番の段。全部済んでいれば nil
function Dankai.imaOf(state: State): Dan?
	return definitions[state.stageId].dan[state.ima]
end

-- 全部の段が済んだか
function Dankai.owatta(state: State): boolean
	return state.ima > #definitions[state.stageId].dan
end

-- 上忍 jonin が撃破されたことを覚える（今の番の段でなくても覚える）
function Dankai.okiru(state: State, jonin: string)
	state.gekiha[jonin] = true
end

-- 今の番の段が到達の段なら、調べる拠点 ID。ほかは nil
function Dankai.totatsuOf(state: State): string?
	local dan = Dankai.imaOf(state)
	if dan and dan.joken.shurui == "Totatsu" then
		return dan.joken.kyoten
	end
	return nil
end

local function sundaKa(state: State, dan: Dan, totatsu: boolean): boolean
	local joken = dan.joken
	if joken.shurui == "JoninGekiha" then
		return joken.jonin ~= nil and state.gekiha[joken.jonin] == true
	end
	return totatsu
end

-- 済んだ段を進める。totatsu は、今の番が到達の段のときに、出撃メンバーの誰かが半径の中にいるか（totatsuOf の拠点で
-- 呼ぶ側が調べる。到達の段でなければ false でよい）。1回の呼び出しで到達を使うのは、呼んだときの番の段だけ
-- （続けて番の来た到達の段を、前の段の位置のまま済ませない）
function Dankai.susumu(state: State, totatsu: boolean): Kekka
	local teigi = definitions[state.stageId]
	local sunda = {}
	local hajime = state.ima
	while state.ima <= #teigi.dan do
		local dan = teigi.dan[state.ima]
		if not sundaKa(state, dan, totatsu and state.ima == hajime) then
			break
		end
		table.insert(sunda, dan.id)
		state.ima += 1
	end
	local ima = teigi.dan[state.ima]
	local tsugi: Dan? = nil
	if ima and not state.dashita[ima.id] then
		state.dashita[ima.id] = true
		tsugi = ima
	end
	return { sunda = sunda, tsugi = tsugi, owari = state.ima > #teigi.dan }
end

-- 点 (x, z) が、到達の段の拠点の中心 (cx, cz) から TotatsuHankei 以内か（縁を含む）
function Dankai.totatsuNai(x: number, z: number, cx: number, cz: number): boolean
	local hankei = Config.Dankai.TotatsuHankei
	local dx, dz = x - cx, z - cz
	return dx * dx + dz * dz <= hankei * hankei
end

-- 表の誤りを日本語の文で返す。jonin は stageId から引く、配置の上忍のキャラクター ID の集合、kyoten は拠点 ID の集合、
-- serifu は目標の指示の文があるか、victory は勝ちの理由か
function Dankai.check(
	joninOf: (stageId: string) -> { [string]: boolean }?,
	kyotenOf: (stageId: string) -> { [string]: boolean }?,
	serifu: (id: string) -> boolean,
	victory: (reason: RemoteSchema.ResultReason) -> boolean
): { string }
	local problems = {}
	local mokuhyoIds: { [string]: string } = {}
	local stageIds = {}
	for stageId in definitions do
		table.insert(stageIds, stageId)
	end
	table.sort(stageIds)
	for _, stageId in stageIds do
		local teigi = definitions[stageId]
		local jonin = joninOf(stageId)
		local kyoten = kyotenOf(stageId)
		if not jonin or not kyoten then
			table.insert(problems, `{stageId} の配置の構成が無い`)
			continue
		end
		if #teigi.dan == 0 then
			table.insert(problems, `{stageId} の段が無い`)
		end
		if not victory(teigi.shori) then
			table.insert(problems, `{stageId} の勝ちの理由 {teigi.shori} は勝ちの理由でない`)
		end
		local ids: { [string]: boolean } = {}
		for _, dan in teigi.dan do
			if ids[dan.id] then
				table.insert(problems, `{stageId} の段 {dan.id} が2つある`)
			end
			ids[dan.id] = true
			if mokuhyoIds[dan.mokuhyo] then
				table.insert(problems, `目標の指示 {dan.mokuhyo} が2つの段にある`)
			end
			mokuhyoIds[dan.mokuhyo] = dan.id
			if not serifu(dan.mokuhyo) then
				table.insert(problems, `{stageId} の段 {dan.id} の目標の指示 {dan.mokuhyo} の文が無い`)
			end
			local joken = dan.joken
			if joken.shurui == "JoninGekiha" then
				if not joken.jonin or not jonin[joken.jonin] then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の上忍 {tostring(joken.jonin)} が配置の部隊の上忍に無い`
					)
				end
			elseif joken.shurui == "Totatsu" then
				if not joken.kyoten or not kyoten[joken.kyoten] then
					table.insert(
						problems,
						`{stageId} の段 {dan.id} の拠点 {tostring(joken.kyoten)} が配置に無い`
					)
				end
			else
				table.insert(problems, `{stageId} の段 {dan.id} の条件 {tostring(joken.shurui)} は無い`)
			end
		end
	end
	return problems
end

return Dankai
