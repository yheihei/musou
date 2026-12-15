--!strict
-- 足元の帯に出すものの順番。Roblox の API は使わない。
-- #182 の PM判断 2026-11-29（「帯は 1 本・1 つずつ。台詞が出ている間、知らせは待たせて台詞の後に出す。出している 1 本は
-- 切らない」）。足元の会話の帯を使う画面の決まり（PC もタッチの配置も同じ帯。#182 の PM判断 2026-11-29 17:15）で、
-- 帯にできない狭い画面は今までどおり（ObiKanri.tsukau）。
--
-- - 帯に出すのは、戦闘中の台詞 1 本か、知らせ 1 件（秘計・敵の将の撃破・軍団・士気・拠点の危機・制圧・目標の指示）のどちらか 1 つ。
--   台詞を出している・台詞が順番を待っている間（serifu）と、知らせが出ている間（shirase）は、新しい知らせを出さずに
--   待たせる（dasuOf）。出ている知らせは台詞でも切らない（台詞の側が、知らせが消えるまで待つ）
-- - 待っている知らせは ShiraseMachiKazu 件まで。超えたら SUTERU_JUN の順（士気 → 軍団 → 危機）に、同じ
--   種類の中は古いものから捨てる。目標の指示・秘計の知らせ・敵の将の撃破の知らせ（「狐白を撃破！」。GundanNotice の
--   Uchitori）・敵の将の一時退避と予備兵なしの知らせ（Gekiha）・自分の軍の拠点の制圧の知らせ（「拠点制圧」）は捨てない
--   （上限を超えて待たせる。秘計は #144 の全文必須、撃破は #182 の PM判断 2026-11-29 13:10「撃破の手応えが最優先」、
--   敵の将の一時退避と予備兵なしは #382（知らせの音は札が出た時に鳴るので、捨てると撃破の歓声も消える。本人の指示
--   2026-11-30「撃破時はいかなるときも歓声」）、制圧は #225 の PM判断 2026-11-30「拠点制圧の音と札はいつも出す」。
--   前は制圧を士気の次に捨て、待ちすぎでも捨てた。sutenaiOf）
-- - 出す順は、敵の将の撃破の知らせ → 敵の将の一時退避と予備兵なし（#382）→ 策の成否の札（#472）→ 目標の指示 → 危機（拠点の危機・自分の軍の
--   上忍の退避と撤退）→ ほかは届いた順
--   （toridasu）。同じまとめの鍵（制圧・敵の将の撃破。matomeOf）の知らせは、最初の 1 件の番で一緒に取り出す（1 つの
--   知らせにまとまる）
-- - ShiraseMachiMax 秒を超えて待った知らせは、古い戦況を後から出さないよう、出さずに捨てる（目標の指示・秘計の知らせ・
--   敵の将の撃破の知らせ・敵の将の一時退避と予備兵なしの知らせ・制圧の知らせは捨てない）
-- - 台詞が続いて知らせが出られないままにしない（warikomuOf）。台詞を 1 本出し終えるたびに、待っている知らせを 1 件だけ
--   先に出すかを決める: 目標の指示はいつも（台詞の順番待ちの、その指示の番で出す）。危機は次の台詞の前に。ほかは
--   ShiraseWarikomiByo 秒より長く待っていれば。危機は「1 件だけ」に数えず、ほかの知らせにゆずった後でも次の台詞の前に出す
--   （#372）。次の台詞が一時退避・最終離脱・討ち取り（yusen。TaihiSerifu.warikomasenai）なら、
--   目標の指示のほかは割り込まない。次の台詞が討ち取りなら、目標の指示も割り込まない（下の「将を倒した時の順」）
-- - 将を倒した時の順（#213 の PM判断 2026-12-01 17:30・2026-12-02 09:55。本人 2026-11-30「歓声と同じく出す」。
--   SHO_GEKIHA_JUN）は、札「〜を撃破！」→ 討ち取りの台詞 → 倒された将の本人の台詞（一時退避・最終離脱）。ステージ・
--   人物では分けない。2026-12-01 の夜は、本人の一時退避が期限で捨てられたので 札 → 本人 → 討ち取り にしていたが、
--   討ち取りが 9.8〜25.8 秒後になったので戻し、一時退避の期限（TaihiSerifu 節の MachiMax）のほうを延ばした
--   - 撃破の札は、待っている知らせの先頭（目標の指示より前）。次の台詞が一時退避・最終離脱・討ち取りでも、その前に出す
--     （上の「割り込まない」は撃破の札だけ外す。ほかの知らせは今までどおり）。出ている 1 本（台詞も知らせも）は切らない
--   - 撃破の札は「1 件だけ先に出す」に数えない。札の後に、ほかの知らせを今までの決まりでもう 1 回だけ決める（warikomuOf の
--     sumi。目標の指示が札の分だけ 1 本後ろへずれない。先に出ていた札の後も同じ。ObiKanri.yuzuru）。先に出ていた
--     ほかの知らせが消えるのを台詞が待った後も、撃破の札が待っていれば次の台詞より先に出す（ほかの知らせはもう出さない）
--   - 札が出る前に届いた撃破は 1 枚にまとまる（まとめの鍵。制圧と同じ）。出ている札に後から届いた撃破を足すのは
--     HikeiNoticeController（文は GundanNotice.uchitoriTitleOf）
--   - 討ち取りの台詞は札の番に重ねる（#561。本人 2026-12-15「中央の情報表示や会話がたまりがち」。uchitoriDashikataOf）。
--     広い配置（PC・タブレット）は、札が出ている間に討ち取りの台詞を出し（札は台詞の帯の上に積まれる。札は切らない）、
--     札と討ち取りで 1 つの番、本人の台詞で 1 つの番の 2 件にする。帯を 2 本並べられない狭い配置（スマホ。#302）は今までどおり
--     札が消えてから出し、後ろに待ち（帯の知らせ・本人の台詞のほかの台詞）がある時だけ討ち取りを省く
--   - 討ち取りの台詞は札の直後に出す。待っている本人の台詞も、待っている目標の指示・物語の行も追い越す（台詞の順番待ちは
--     TaihiSerifu.ichi。#184 の PM判断 2026-11-12 17:48 の「追い越さない」を討ち取りだけ外した。2026-12-02 09:55）。
--     もう帯の待ちに入っている目標の指示（番が来て知らせになった）も、次の台詞が討ち取りなら先に出さない（warikomuOf の
--     uchitori。先に出すのは撃破の札だけ）。目標の指示は討ち取りの後、次の台詞の前に今までどおり出る。段を進めた撃破
--     （同じ時に次の目標の指示・台本の行が届く）は 札 → 討ち取り → 本人 → 目標 → 台本の行。本人の台詞と目標・台本の
--     間の順は変えていない（最終離脱は待っている目標・物語の行を追い越さず、一時退避は末尾）
-- - 策が済んだ時の順（#472 の PM判断 2026-12-11 10:10「結果 → 次の目標」「段が済んでから札が見えるまで 5 秒以内」）は、
--   札「物見 成功」→ 成否の台詞 → 次の策の見返りの一言 → 次の目標（見返りの一言は #477 の PM判断 2026-12-11 10:10「前の段の
--   成否の台詞の直後」「段の始めから 15 秒以内」）。ステージ・段では分けない（札の欄 sakuFuda のある段だけが札を出し、台詞の
--   種類は Serifu.sakuOf で引く）
--   - 成否の台詞と見返りの一言は、待っている一般の台詞を追い越し、続けて並ぶ（TaihiSerifu.ichi。待っている一時退避・最終離脱・
--     物語の行・目標の指示は追い越さない）。見返りの一言の前に出してよい知らせは撃破の札と強敵の知らせだけ（TaihiSerifu.fudaDake）。
--     後から届いた討ち取りと「先に出す」台詞は、今までどおりその前に入る
--   - 待っている成否の札は、次の台詞の前にいつも先に出す（ほかの知らせにゆずった後でも、次の台詞が一時退避・最終離脱でも。
--     warikomuOf）。次の台詞が討ち取りか「先に出す」台詞の時だけ、その後になる（uchitori。撃破の札の直後を崩さない）
--   - 出している一般の台詞は、札が SakuKiriageByo 秒待ったら切り上げる（sakuMachiOf。TaihiSerifu.kiriageOf）。物語の行・
--     最終離脱・討ち取り・「先に出す」台詞と、出ている知らせは切らない（その残りの秒だけ札が遅れる）
--   - サーバーは札の Attribute を成否の台詞より先に書く（DankaiService の hyoka）。届く順が入れ替わっても札が先に出るよう、
--     成否の台詞は届いてから SakuFudaMachiByo 秒は出さずに待つ（SerifuController）
-- - 残して出す今の段の目標の枠（#159）は、帯が空いていて待っている知らせが無いときだけ見せ始め、見せたら秒数まで隠さない
--   （nokoshiOf）
-- - 狭い配置で予兆つきの知らせ（罠・敵の秘計。待たせずに出す。#287）が来たら、出ている急がない知らせ（目標の枠も、ほかの
--   知らせも）は切らずに隠し、予兆つきの知らせが消えた後に残りの秒で戻す（kikenKakusuOf・kakushiOf。#302・#316）
-- - 戦闘が決着で終わった時（owari）は、待っている知らせのうち敵の将の撃破の知らせだけを残して、ほかを捨てる。残した
--   撃破の知らせは、決着の演出（勝敗の表示・勝利の会話）が画面を使う前に、届いた順に 1 件ずつ OwariUchitoriByo 秒ずつ
--   出す（owariToridasu）。戦闘の終わりから OwariMachiMax 秒までに出し切れない分は出さずに捨て、勝敗の表示は、撃破の
--   知らせが出ている・待っている間だけ、その秒数まで待つ（owariMatsuOf）。決着の演出が画面を使い始めたら、残りを捨てる
--   （owariKiru。決着・リザルトの画面の上に重ねない）
-- - 値は Config.luau の KaiwaObi 節

local Config = require("./Config")

local ObiJun = {}

-- Uchitori は敵の将（相手の軍の上忍）の撃破の知らせ（GundanNotice の Uchitori）。Gekiha は敵の将の撃破を伝えるほかの札
-- （相手の軍の上忍の一時退避・予備兵なし。HokokuOto.gekihaFudaKa。#382）。Gundan はほかの上忍の軍団の知らせ
-- Kyoteki は倒せない強敵が現れた知らせ（GundanNotice の Kyoteki。本人 2026-12-07「強敵の知らせは優先して表示してほしい」）
export type Shurui =
	"Mokuhyo"
	| "Kiki"
	| "Hikei"
	| "Uchitori"
	| "Gekiha"
	| "Gundan"
	| "Seiatsu"
	| "Shiki"
	| "Kyoteki"
	| "Saku"

-- 待っている知らせ 1 件
export type Ken = {
	id: number,
	shurui: Shurui,
	-- まとめの鍵（同じ鍵の知らせは一緒に取り出す。まとめなければ nil）
	matome: string?,
	-- 届いた時刻（os.clock）
	at: number,
}

export type Jotai = {
	-- 待っている知らせ（届いた順）
	machi: { Ken },
	-- 振った番号
	ban: number,
	-- 待たせた数・上限で捨てた数・待ちすぎで捨てた数・台詞の間に割り込ませた数（確認用）
	matta: number,
	suteta: number,
	kigire: number,
	warikomi: number,
	-- 戦闘の終わりに出した敵の将の撃破の知らせの数と、出さずに捨てた数（確認用）
	owari: number,
	owariKiri: number,
}

-- 上限を超えたときに捨てる順（先のものから。同じ種類の中は古いものから）。目標の指示・秘計の知らせ・敵の将の撃破の
-- 知らせ・敵の将の一時退避と予備兵なしの知らせ・制圧の知らせは入れない（捨てない）
ObiJun.SUTERU_JUN = { "Shiki", "Gundan", "Kiki" } :: { Shurui }

-- 先に出す種類（先のものから）。ほかは届いた順。敵の将の撃破の知らせは目標の指示より前（#213 の PM判断 2026-12-01 17:30）。
-- 敵の将の一時退避・予備兵なし（Gekiha）は撃破の知らせの次（#382。撃破の歓声を札に付けたので、届いた順のままだと Studio の
-- 混み合った回で倒してから 25〜56 秒後に鳴った。#182 の PM判断 2026-11-29 13:10「撃破の手応えが最優先」と同じ扱い）
-- 強敵が現れた知らせ（Kyoteki）はいちばん先（本人 2026-12-07「強敵の知らせは優先して表示してほしい」。#379 の通しで、4 段の
-- 狐白でない者の知らせが待ちすぎで捨てられた）。1 出撃 1 回なので、撃破の知らせの手応えを妨げない
-- 策の成否の札（Saku。#472）は目標の指示の前（結果 → 次の目標の順）
ObiJun.SAKI_JUN = { "Kyoteki", "Uchitori", "Gekiha", "Saku", "Mokuhyo", "Kiki" } :: { Shurui }

-- 将を倒した時に帯に出すもの。Fuda は札「〜を撃破！」、Uchitori は撃破した人の討ち取りの台詞、Honnin は倒された将の
-- 本人の台詞（一時退避・最終離脱）
export type ShoGekiha = "Fuda" | "Uchitori" | "Honnin"

-- 将を倒した時に帯に出す順（先のものから。#213 の PM判断 2026-12-01 17:30・2026-12-02 09:55）
ObiJun.SHO_GEKIHA_JUN = { "Fuda", "Uchitori", "Honnin" } :: { ShoGekiha }

-- 将を倒した時の討ち取りの台詞の出し方（#561。撃破の後の 3 件を 2 件の番にする）。Kasaneru は札が出ている間に台詞を出す
-- （札の消えるのを待たない。札は台詞の帯の上に積まれる）、Habuku は出さない、Ato は今までどおり札が消えてから出す
export type UchitoriDashikata = "Kasaneru" | "Habuku" | "Ato"

-- 討ち取りの台詞をどう出すか。semai は帯を 2 本並べられない配置（スマホの小さい画面と、足元の中央の帯を使う画面。#302
-- 「真ん中の帯は 1 本まで」）か、
-- fuda は撃破の札が出ているか（消えかけも）、machi は後ろに待ちがあるか（帯で待っている知らせか、倒された将の本人の台詞の
-- ほかの台詞）。広い配置（PC・タブレット）は札に重ね、狭い配置は後ろに待ちがある時だけ省く。ステージ・人物では分けない
function ObiJun.uchitoriDashikataOf(semai: boolean, fuda: boolean, machi: boolean): UchitoriDashikata
	if semai then
		return if machi then "Habuku" else "Ato"
	end
	return if fuda then "Kasaneru" else "Ato"
end

-- 将を倒した時に、saki を ato より先に出すか（SHO_GEKIHA_JUN の順）
function ObiJun.shoGekihaSakiOf(saki: ShoGekiha, ato: ShoGekiha): boolean
	local s = table.find(ObiJun.SHO_GEKIHA_JUN, saki)
	local a = table.find(ObiJun.SHO_GEKIHA_JUN, ato)
	return s ~= nil and a ~= nil and s < a
end

-- 種類ごとのまとめの鍵（同じ鍵の待っている知らせは、一緒に取り出して 1 つの知らせにまとめる）。まとめるのは、自分の軍の
-- 拠点の制圧と、敵の将の撃破（#213 の PM判断 2026-12-01 17:30「札が出る前・出ている間に届いた撃破は 1 枚にまとめる」）と、
-- 受け手から遠い一時退避・予備兵なし（#561。tooku はその鍵 ObiTooku.kagiOf。同じ種類・同じ軍。省くとまとめない）
function ObiJun.matomeOf(shurui: Shurui, tooku: string?): string?
	if shurui == "Seiatsu" or shurui == "Uchitori" then
		return shurui
	end
	return tooku
end

function ObiJun.new(): Jotai
	return { machi = {}, ban = 0, matta = 0, suteta = 0, kigire = 0, warikomi = 0, owari = 0, owariKiri = 0 }
end

-- 捨てない種類か（上限を超えても、待ちすぎでも出す）。目標の指示・秘計の知らせ・敵の将の撃破の知らせ・敵の将の
-- 一時退避と予備兵なしの知らせ（#382。捨てると撃破の歓声も消える）・自分の軍の拠点の制圧の知らせ（#225 の PM判断
-- 2026-11-30「拠点制圧の音と札はいつも出す」）・策の成否の札（#472。1 出撃に策の数だけ。捨てると何が変わったかが残らない）
function ObiJun.sutenaiOf(shurui: Shurui): boolean
	return shurui == "Mokuhyo"
		or shurui == "Hikei"
		or shurui == "Uchitori"
		or shurui == "Gekiha"
		or shurui == "Seiatsu"
		or shurui == "Kyoteki"
		or shurui == "Saku"
end

-- 上忍の軍団の知らせ（GundanNotice）の種類。kiki は自分の軍の上忍の一時退避・予備兵なし・撤退か
-- （DaiEnshutsu.shiraseShuruiOfGundan が Kiki）、uchitori は敵の将の撃破（GundanNotice の種類が Uchitori）か、gekiha は
-- 敵の将の撃破を伝えるほかの札（相手の軍の上忍の一時退避・予備兵なし。HokokuOto.gekihaFudaKa。省くと false。#382）か。
-- 一時退避と予備兵なしは捨てず、撃破の知らせの次に出す（SAKI_JUN。台詞への割り込みは今までの軍団の知らせと同じ）。
-- kyoteki は倒せない強敵が現れた知らせ（GundanNotice の Kyoteki。省くと false）で、ほかより先に見る
function ObiJun.gundanShuruiOf(kiki: boolean, uchitori: boolean, gekiha: boolean?, kyoteki: boolean?): Shurui
	return if kyoteki
		then "Kyoteki"
		elseif kiki then "Kiki"
		elseif uchitori then "Uchitori"
		elseif gekiha then "Gekiha"
		else "Gundan"
end

-- 新しい知らせを、待たせずに今出してよいか。serifu は台詞を出している・台詞が順番を待っているか、shirase は知らせが
-- 出ているか（消えかけも）
function ObiJun.dasuOf(serifu: boolean, shirase: boolean): boolean
	return not serifu and not shirase
end

-- 待ちすぎか（目標の指示・秘計の知らせ・敵の将の撃破の知らせは待ちすぎにしない。秘計の知らせは発動・失敗・打ち消し・
-- 期限切れの文を必ず出す。#144 の全文必須。2026-11-29 の Studio で、台詞と目標の指示の後ろで待った伏兵の知らせが 15 秒で
-- 出ずに消えた）
local function kigireOf(ken: Ken, now: number, p: Config.KaiwaObiSection): boolean
	return not ObiJun.sutenaiOf(ken.shurui) and now - ken.at > p.ShiraseMachiMax
end

-- 知らせを待たせる。振った番号と、上限を超えて捨てた知らせの番号（今入れた知らせのこともある）を返す
function ObiJun.ireru(
	jotai: Jotai,
	shurui: Shurui,
	matome: string?,
	now: number,
	params: Config.KaiwaObiSection?
): (number, { number })
	local p = params or Config.KaiwaObi
	jotai.ban += 1
	jotai.matta += 1
	local id = jotai.ban
	table.insert(jotai.machi, { id = id, shurui = shurui, matome = matome, at = now })
	local suteta: { number } = {}
	while #jotai.machi > p.ShiraseMachiKazu do
		local index: number? = nil
		for _, each in ObiJun.SUTERU_JUN do
			for i, ken in jotai.machi do
				if ken.shurui == each then
					index = i
					break
				end
			end
			if index then
				break
			end
		end
		-- 残りが目標の指示・秘計の知らせ・敵の将の撃破の知らせだけなら、上限を超えて待たせる
		if not index then
			break
		end
		table.insert(suteta, jotai.machi[index].id)
		table.remove(jotai.machi, index)
		jotai.suteta += 1
	end
	return id, suteta
end

-- 次に出す知らせを待ちから取り出す。出す知らせの番号（同じまとめの鍵の知らせも一緒に。届いた順。無ければ空）と、
-- 待ちすぎで捨てた知らせの番号を返す
function ObiJun.toridasu(jotai: Jotai, now: number, params: Config.KaiwaObiSection?): ({ number }, { number })
	local p = params or Config.KaiwaObi
	local kigire: { number } = {}
	for i = #jotai.machi, 1, -1 do
		if kigireOf(jotai.machi[i], now, p) then
			table.insert(kigire, 1, jotai.machi[i].id)
			table.remove(jotai.machi, i)
			jotai.kigire += 1
		end
	end
	local saki: Ken? = nil
	for _, each in ObiJun.SAKI_JUN do
		for _, ken in jotai.machi do
			if ken.shurui == each then
				saki = ken
				break
			end
		end
		if saki then
			break
		end
	end
	saki = saki or jotai.machi[1]
	local dasu: { number } = {}
	if saki then
		local erabu: Ken = saki
		for i = #jotai.machi, 1, -1 do
			local ken = jotai.machi[i]
			if ken == erabu or (erabu.matome ~= nil and ken.matome == erabu.matome) then
				table.insert(dasu, 1, ken.id)
				table.remove(jotai.machi, i)
			end
		end
	end
	return dasu, kigire
end

-- 待っている敵の将の撃破の知らせの数
function ObiJun.uchitoriKazuOf(jotai: Jotai): number
	local kazu = 0
	for _, ken in jotai.machi do
		if ken.shurui == "Uchitori" then
			kazu += 1
		end
	end
	return kazu
end

-- 待っている策の成否の札（Saku。#472）のうち、一番長く待っているものの待った秒。待っていなければ nil
function ObiJun.sakuMachiOf(jotai: Jotai, now: number): number?
	for _, ken in jotai.machi do
		if ken.shurui == "Saku" then
			return now - ken.at
		end
	end
	return nil
end

-- 台詞を 1 本出し終えて次の台詞を出す前に、待っている知らせを 1 件先に出すか。yusen は、次の台詞が一時退避・最終離脱・討ち取りか。
-- sumi は、この台詞の間で、敵の将の撃破の知らせのほかの知らせにもうゆずったか（省くと false）。敵の将の撃破の知らせが
-- 待っていれば、yusen でも sumi でも先に出す（toridasu がそれを先頭で取り出す）。sumi なら、ほかの知らせはもう出さない。
-- uchitori は、次の台詞が討ち取りの台詞か（省くと false）。討ち取りの前に出すのは撃破の札だけで、待っている目標の指示も
-- 先に出さない（討ち取りは札の直後。#213 の PM判断 2026-12-02 09:55。目標の指示は討ち取りの後、次の台詞の前に出る）。
-- 危機の札（Kiki。自分の軍の将の退避・撤退・窮地）は「1 件だけ」に数えない: sumi でも、次の台詞が yusen・uchitori でなければ
-- 先に出す（#372。段を進めた時は目標の指示が「1 件」を使い、続く台本の行の後ろで窮地の札が待ちすぎ Kigire になった）。
-- 策の成否の札（Saku）は、uchitori でなければ、yusen でも sumi でも先に出す（#472。段が済んでから 5 秒以内に見せる）
function ObiJun.warikomuOf(
	jotai: Jotai,
	now: number,
	yusen: boolean,
	params: Config.KaiwaObiSection?,
	sumi: boolean?,
	uchitori: boolean?
): boolean
	local p = params or Config.KaiwaObi
	if ObiJun.uchitoriKazuOf(jotai) > 0 then
		return true
	end
	-- 強敵が現れた知らせも、次の台詞が何でも先に出す（本人 2026-12-07「強敵の知らせは優先して表示してほしい」）
	for _, ken in jotai.machi do
		if ken.shurui == "Kyoteki" then
			return true
		end
	end
	if uchitori then
		return false
	end
	if ObiJun.sakuMachiOf(jotai, now) then
		return true
	end
	local kiki = false
	local nagai = false
	for _, ken in jotai.machi do
		if ken.shurui == "Mokuhyo" and not sumi then
			return true
		end
		if not kigireOf(ken, now, p) then
			kiki = kiki or ken.shurui == "Kiki"
			nagai = nagai or now - ken.at >= p.ShiraseWarikomiByo
		end
	end
	if sumi then
		return not yusen and kiki
	end
	return not yusen and (kiki or nagai)
end

-- 割り込ませた数を数える（確認用）
function ObiJun.warikonda(jotai: Jotai)
	jotai.warikomi += 1
end

-- 待っている知らせをぜんぶ捨てて（戦闘の出撃メンバーの間から外れた）、捨てた番号を返す
function ObiJun.suteru(jotai: Jotai): { number }
	local suteta: { number } = {}
	for _, ken in jotai.machi do
		table.insert(suteta, ken.id)
	end
	table.clear(jotai.machi)
	return suteta
end

-- 種類が Uchitori か（uchitori）で待っている知らせを分け、当てはまるものを待ちから外して、外した番号を届いた順に返す
local function hazusu(jotai: Jotai, uchitori: boolean): { number }
	local hazushita: { number } = {}
	for i = #jotai.machi, 1, -1 do
		if (jotai.machi[i].shurui == "Uchitori") == uchitori then
			table.insert(hazushita, 1, jotai.machi[i].id)
			table.remove(jotai.machi, i)
		end
	end
	return hazushita
end

-- 戦闘が決着で終わった。待っている知らせのうち、敵の将の撃破の知らせだけを届いた順に残し、ほかを捨てて、捨てた番号を返す
-- （古い戦況を決着の演出へ持ち越さない。撃破の知らせは owariToridasu で出す）
function ObiJun.owari(jotai: Jotai): { number }
	return hazusu(jotai, false)
end

-- 決着の演出が画面を使い始めた（勝敗の表示・勝利の会話・決着の演出を抜けた）か、もう出し切れない。待っている敵の将の
-- 撃破の知らせを捨てて、捨てた番号を返す（決着・リザルトの画面の上に重ねない。ほかの知らせは待ちに残す）
function ObiJun.owariKiru(jotai: Jotai): { number }
	local suteta = hazusu(jotai, true)
	jotai.owariKiri += #suteta
	return suteta
end

-- 戦闘の終わりに、待っている敵の将の撃破の知らせを次に 1 件出す。keika は戦闘が終わってからの秒数。出す知らせの番号
-- （届いた順。無ければ nil）と、出さずに捨てた知らせの番号を返す。OwariUchitoriByo 秒出すと OwariMachiMax 秒を超える
-- なら、待っている撃破の知らせをぜんぶ捨てる（短く切れた知らせを出さない）
function ObiJun.owariToridasu(jotai: Jotai, keika: number, params: Config.KaiwaObiSection?): (number?, { number })
	local p = params or Config.KaiwaObi
	for i, ken in jotai.machi do
		if ken.shurui == "Uchitori" then
			if keika + p.OwariUchitoriByo > p.OwariMachiMax then
				return nil, ObiJun.owariKiru(jotai)
			end
			table.remove(jotai.machi, i)
			jotai.owari += 1
			return ken.id, {}
		end
	end
	return nil, {}
end

-- 勝敗の表示（決着の演出）を、戦闘の終わりの敵の将の撃破の知らせのために待たせるか。keika は戦闘が終わってからの秒数、
-- deteiru は撃破の知らせが出ているか（消えかけも）、machi は待っている撃破の知らせの数
function ObiJun.owariMatsuOf(keika: number, deteiru: boolean, machi: number, params: Config.KaiwaObiSection?): boolean
	local p = params or Config.KaiwaObi
	return keika < p.OwariMachiMax and (deteiru or machi > 0)
end

-- 決着の演出が画面を使い始めた後に届いて出さなかった敵の将の撃破の知らせを数える（確認用）
function ObiJun.owariKitta(jotai: Jotai)
	jotai.owariKiri += 1
end

-- 残して出す今の段の目標の枠を見せるか。miseteiru は今見せているか（見せたら秒数まで隠さない）、hoka は出ているほかの
-- 知らせの数、serifu は台詞を出している・台詞が順番を待っているか、machi は待っている知らせの数。
-- kikenSemai は、帯を並べられない狭い配置（スマホの小さい画面）で、当たりまでの予兆がある知らせ（罠・敵の秘計。待たせずに
-- その場で出す。#287）が出ているか（#302）。その間は、見せている途中でも引っ込める（急ぐものが先。狭い配置の真ん中の帯は
-- 1 本まで。2 本並ぶと操作キャラの体と足元の予兆の枠を覆う）。予兆つきの知らせが消えたら、今までの決まりで戻す（隠れて
-- いた間は見せておく秒を減らさない。Dankai.bunNokoriOf）。省くと false（広い配置は今までどおり並べる）
function ObiJun.nokoshiOf(
	miseteiru: boolean,
	hoka: number,
	serifu: boolean,
	machi: number,
	kikenSemai: boolean?
): boolean
	if kikenSemai then
		return false
	end
	return miseteiru or (hoka == 0 and not serifu and machi == 0)
end

-- 予兆つきの知らせのために隠している知らせ 1 件（#316）。nokori は戻した時に見せておく秒（消す予約の無い枠は nil）
export type Kakushi = { nokori: number? }

-- 出ている知らせ 1 件を、予兆つきの知らせのために今隠すか（#316 の PM判断）。semai は帯を並べられない狭い配置（スマホの
-- 小さい画面。足元の帯を使わない幅 700 未満の配置も）か、kikenAru は当たりまでの予兆がある知らせ（罠・敵の秘計。#287）が
-- 出ているか（当たりの後も、消えるまで）、kiken はこの知らせ自身が予兆つきか。
-- 急がない知らせ（予兆つきでない知らせ。種類では分けない。残して出す目標の枠も nokoshiOf の kikenSemai で同じ決まり）は、
-- 切らずに隠し（#182「出している 1 本は切らない」）、予兆つきの知らせが消えた後に残りの秒で戻す（kakushiOf）。
-- 予兆つきどうしは今までの決まりのまま（隠さない）。広い配置（PC・タブレット）は今までどおり（隠さない）
function ObiJun.kikenKakusuOf(semai: boolean, kikenAru: boolean, kiken: boolean): boolean
	return semai and kikenAru and not kiken
end

-- 知らせを隠す。kieru は消す予定の時刻（os.clock。消す予約が無ければ nil）、now は隠した時刻。隠している間は秒を減らさない
-- （戻した時に、隠した時の残りの秒だけ見せる）
function ObiJun.kakushiOf(kieru: number?, now: number): Kakushi
	return { nokori = if kieru then math.max(kieru - now, 0) else nil }
end

-- 隠している間に消す予約を取り直した（出ている札に次の撃破・制圧をまとめた、目標の文の秒数）。戻した時に見せておく秒を
-- byo に替える（取り直した時から数える秒数。隠している間は減らさない）
function ObiJun.kakushiNaosu(kakushi: Kakushi, byo: number)
	kakushi.nokori = byo
end

-- 記録（知らせの並び List の Attribute の ObiJun）。「machi=待っている数 matta=待たせた数 suteta=上限で捨てた数
-- kigire=待ちすぎで捨てた数 warikomi=台詞の間に割り込ませた数 owari=戦闘の終わりに出した敵の将の撃破の知らせの数
-- owariKiri=戦闘の終わりに出さずに捨てた敵の将の撃破の知らせの数」
function ObiJun.kirokuOf(jotai: Jotai): string
	return string.format(
		"machi=%d matta=%d suteta=%d kigire=%d warikomi=%d owari=%d owariKiri=%d",
		#jotai.machi,
		jotai.matta,
		jotai.suteta,
		jotai.kigire,
		jotai.warikomi,
		jotai.owari,
		jotai.owariKiri
	)
end

return ObiJun
