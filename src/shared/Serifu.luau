--!strict
-- 台詞の文と、会話窓・戦闘中の台詞の時間の計算と、戦闘中の台詞の順番待ちの扱い。Roblox の API は使わない。
--
-- - 戦闘中の台詞は Remotes.PlaySerifu で台詞 ID を送り、クライアントがこの表から文を引く
-- - 戦闘中の台詞は、戦闘のフェーズを離れたら出している1本も順番待ちも捨て、リザルト・ロビー・終了のイベントシーンへ
--   持ち越さない（leftBattle・discard。#125 の PM判断 2026-10-29 朝）。会話窓の台詞はこの順番待ちを通らない
-- - 話者（キャラクター ID）と表情は台詞とは別に送る。同じ文を別の表情で出せる
-- - 話者の名前（speakerNameOf）は、話者が今の戦場の上忍か首領なら、上忍のデータの名前（名札・ミニマップの詳細と同じ
--   「敵首領」「味方首領 ハヤテ」。#119 の PM判断 10/21 21:18）、それ以外はキャラクターの表示名。サーバーが決めて送る
-- - 戦況に合わせて出す台詞（戦況の台詞）の、きっかけ・話者・表情は SenkyoSerifu.luau の表に台詞 ID で置く
-- - 送りの速さと表示時間は Config.luau の Serifu 節にある

local Characters = require("./Characters")
local Config = require("./Config")

local Serifu = {}

local definitions: { [string]: string } = {
	-- 試験用の台詞。窓口の PlaySerifu で表示を確かめる
	ShikenTsujo = "戦の手を止めずに、この台詞を読めるか確かめる。",
	ShikenTanshuku = "参る！",
	ShikenNagai = "長い台詞が枠からはみ出さずに折り返されるか確かめるための台詞。峠を越えてきた風魔の先陣は、すでに門前の近くまで迫っている。持ちこたえろ。",

	-- 再起できない敵将の最終撃破（討ち取り）で、撃破したプレイヤーのキャラクターが言う（#138 の PM判断 2026-10-23 20:10。
	-- 本人指定の文。出すのはサーバーの UchitoriService。文字の表示だけで、音声はまだ無い）
	Uchitori = "敵将、討ち取った！！",

	-- 決着の締め台詞（#126 の PM判断 2026-11-05 21:24。表は Ketchaku.luau。文は開発の仮で、本人の確定ではない）
	KetchakuAtozaGekiha = "ぐっ…ここまでか。皆、引け！ 死ぬなよ！",
	KetchakuAtozaHaiso = "本陣を落とされたか…。全軍退け！ 一人も死なせるな！",
	KetchakuAtozaKanraku = "伊賀の本陣、確かに落としたぞ！ 風魔の勝ちだ！",
	KetchakuAtozaUchitori = "伊賀の首領、討ち取った！ 勝ち鬨を上げろ！",
	KetchakuAtozaShori = "ここまでだな、伊賀の忍。風魔の勝ちだ！",
	KetchakuAtozaJikan = "時は尽きた。この戦、風魔の勝ちだ！",

	-- 試験用ステージの戦況の台詞（SenkyoSerifu.luau の Test）。どのきっかけで出たかが分かる文にする
	ShikenKaishi = "試験の戦を始める。戦況の台詞を確かめるぞ。",
	ShikenSeiatsuTeki = "拠点を風魔に奪われた。取り返せ。",
	ShikenSeiatsuMikata = "風魔の拠点を奪ったぞ。",
	ShikenRakuseki = "落石で道を塞いでやった。",
	ShikenKoritsu = "兵站線が切れて、拠点が孤立した。救え。",
	ShikenSekkinNishi = "西の拠点はもらった！",
	ShikenTaikyuNishi = "西の拠点の耐久が半分を切った…。",
	ShikenOshi = "上忍3の部隊が交戦で押されている。助けに行け。",
	ShikenGekihaTeki = "風魔の上忍を初めて退けたか。見事だ。",
	ShikenShutsugen = "来たか。試験の首領が相手をしてやる！",
	ShikenShuryoHanbun = "首領の体力が半分を切ったか…。",
	ShikenKishinka = "鬼神化の力、見せてやる！",
	ShikenKishu = "伏兵、今だ。奇襲せよ。",
	ShikenSekkinHonjin = "本陣に敵が迫っている！",
	ShikenHayateHanbun = "体力が半分を切った…。",
	ShikenNokori10 = "残りは10分だ。",
	ShikenNokori5 = "残りは5分だ。急げ！",
	ShikenHeiryoku = "兵力が残り1になった。無理はするな。",
	ShikenGekihaJin = "刃が敵の上忍を初めて倒した。",
	ShikenGekihaTorika = "酉花が敵の上忍を初めて倒しました。",
	ShikenGekihaSekishusai = "石舟斎が敵の上忍を初めて倒した。",
	ShikenGekihaKanaOni = "金鬼が敵の上忍を初めて倒したぞ。",

	-- 伊賀第1ステージの戦況の台詞（docs/story/iga-1.md の戦闘中の台詞の下書き）。確定版（#14）で変わったら直す。
	-- ID は Iga1 と台本の ID。NPC の上忍と首領が話す台詞は、人選が決まってから足す（#117）
	Iga1B01 = "ナルカミ、空から風魔の動きを見張れ",
	Iga1B02 = "拠点を奪われたか。取り返せ、兵站線を切らせるな",
	Iga1B05 = "兵站線が切れた！ 孤立した拠点を救え",
	Iga1B12 = "兄者、すまねえ…！",
	Iga1B13 = "この目から逃れるとは…。その罪、預けておこう",
	Iga1B16 = "来たか、伊賀の忍。風魔の首領アトザが相手をしてやる！",
	Iga1B17 = "ほう、なかなかやる。だが風魔は、ここで引くわけにはいかん",
	Iga1B25 = "兄者の所へは行かせねえ。おれの棍棒が先だ！",
	Iga1B26 = "目を合わせた者から動けなくなる。さあ、こちらを見ろ",
	Iga1B15 = "風魔の上忍を退けたか。見事だ",
	Iga1B20 = "本陣に敵が迫っている！ 誰か戻れるか",
	Iga1B21 = "くっ…ナルカミ、下がっていろ",
	Iga1B22 = "時が惜しい。峠の本陣を急げ",
	Iga1B23 = "日が高くなる前に決着をつけろ！",
	Iga1B24 = "兵が尽きかけている。無理はするな",
	Iga1BJ1 = "風は止んだ。次だ",
	Iga1BT1 = "毒は静かに効くものですよ",
	Iga1BS1 = "得物を奪うまでもなかったか",
	Iga1BK1 = "なまくらな得物だな。打ち直してから出直せ",

	-- 上忍の一時退避と最終離脱（TaihiSerifu.luau。#125 の PM判断 2026-11-05 21:22 の仮案。本人の確定前）。
	-- アウンとカルマの最終離脱は上の Iga1B12・Iga1B13。名の無い上忍は所属ごとの短い汎用文で、最終離脱は死を断定しない
	TaihiAun1 = "ちっ、一度引くぞ！",
	TaihiAun2 = "兄者、まだ終わっちゃいねえ！",
	TaihiAun3 = "立て直して戻ってくる！",
	TaihiKarma1 = "今は退こう。目は逸らすな",
	TaihiKarma2 = "少し距離を置こうか",
	TaihiKarma3 = "次に目が合えば、逃がさない",
	TaihiIga1 = "不覚を取った。一度下がる",
	TaihiIga2 = "ここは退く。持ちこたえてくれ",
	TaihiIga3 = "隊を立て直して戻る",
	SaigoIga1 = "兵が尽きた…。後は頼む",
	SaigoIga2 = "もう隊を保てぬ…。戦場を離れる",
	TaihiFuma1 = "くそっ、一度引く！",
	TaihiFuma2 = "ここは退く。風魔はまだ折れん",
	TaihiFuma3 = "隊をまとめて出直す",
	SaigoFuma1 = "兵が尽きたか…。ここまでだ",
	SaigoFuma2 = "これ以上は戦えん…。戦場を離れる",
}

Serifu.definitions = definitions

-- 台詞 ID の文。表に無ければ nil
function Serifu.textOf(id: string): string?
	return definitions[id]
end

-- 戦闘中の台詞の枠に出す話者の名前。senjoName は、話者が今の戦場の上忍か首領のときの上忍のデータの名前（Jonin の
-- displayName。首領の表記はもう付いているので、ここで重ねて足さない）。戦場にいない NPC と、プレイヤーが使う
-- キャラクター（上忍と首領の顔ぶれには入らない）はキャラクターの表示名、定義に無い ID は ID のまま
function Serifu.speakerNameOf(characterId: string, senjoName: string?): string
	if senjoName and senjoName ~= "" then
		return senjoName
	end
	local character = Characters.get(characterId)
	return if character then character.displayName else characterId
end

-- 文の長さ（文字の数）。日本語の1文字を1と数える
function Serifu.length(text: string): number
	return utf8.len(text) or #text
end

-- 会話窓で、文を全部出し終えるまでの秒数
function Serifu.typingTime(text: string): number
	return Serifu.length(text) * Config.Serifu.CharInterval
end

-- 会話窓で、文を出し始めてから次の台詞へ送るまでの秒数
function Serifu.lineTime(text: string): number
	return Serifu.typingTime(text) + Config.Serifu.HoldTime + Serifu.length(text) * Config.Serifu.HoldPerChar
end

-- 戦闘中の台詞の順番待ちに台詞を足す。index を渡すとその位置へ入れ、省くと末尾へ足す（入れる位置は TaihiSerifu.ichi）。
-- 上限 max（省くと Config.luau の Serifu 節の BattleQueueMax）を超えたら古いものから捨て、捨てた数を返す。queue を書き換える
function Serifu.enqueue<T>(queue: { T }, item: T, index: number?, max: number?): number
	table.insert(queue, index or #queue + 1, item)
	local dropped = 0
	while #queue > (max or Config.Serifu.BattleQueueMax) do
		table.remove(queue, 1)
		dropped += 1
	end
	return dropped
end

-- 戦闘中の台詞の順番待ち（クライアントの SerifuController が持つ）。台詞を順に出す処理は1つだけ動かし、始めたときの
-- 番号（generation）を覚えて、台詞を1本出し終えるたびに今の番号と比べる。戦闘のフェーズを離れて順番待ちを捨てると
-- 番号が進むので、捨てる前に始めた古い処理が待ちから覚めても、古い台詞を出し直さず、次の戦闘の台詞を出している
-- 新しい処理の枠も隠さない（#125 の PM判断 2026-10-29 朝）
export type BattleQueue<T> = {
	-- 出す前の台詞（出している1本は入らない）
	items: { T },
	-- 捨てるたびに 1 進む番号
	generation: number,
	-- 台詞を順に出す処理が動いているか
	running: boolean,
}

function Serifu.newBattleQueue<T>(): BattleQueue<T>
	return { items = {}, generation = 0, running = false }
end

-- 順番待ちに台詞を足す（index の位置か末尾へ。上限を超えたら古いものから捨てる。enqueue）。台詞を順に出す処理を新しく
-- 始めるときはその処理の番号を、もう動いていれば nil を返す
function Serifu.push<T>(queue: BattleQueue<T>, item: T, index: number?, max: number?): number?
	Serifu.enqueue(queue.items, item, index, max)
	if queue.running then
		return nil
	end
	queue.running = true
	return queue.generation
end

-- 始めたときの番号が generation の処理が、まだ今の順番待ちの処理か（捨てられていないか）
function Serifu.isCurrent<T>(queue: BattleQueue<T>, generation: number): boolean
	return queue.generation == generation
end

-- 始めたときの番号が generation の処理が次に出す台詞を、順番待ちから取り出す。捨てられた後の古い処理には何も渡さず
-- nil（今の処理の台詞を横取りさせない）。順番待ちが空なら nil を返し、処理が終わったことにする
function Serifu.nextOf<T>(queue: BattleQueue<T>, generation: number): T?
	if not Serifu.isCurrent(queue, generation) then
		return nil
	end
	local item = table.remove(queue.items, 1)
	if item == nil then
		queue.running = false
	end
	return item
end

-- 順番待ちを捨てる。番号を進め、動いている処理は終わったことにする（次に届いた台詞で新しい処理を始める）。
-- 捨てた台詞の数（出している1本は入らない）を返す
function Serifu.discard<T>(queue: BattleQueue<T>): number
	local count = #queue.items
	table.clear(queue.items)
	queue.generation += 1
	queue.running = false
	return count
end

-- PartyState のフェーズが before から after に変わったとき、戦闘中の台詞を捨てるか。戦闘のフェーズを離れたとき
-- （決着で終了のイベントシーンかリザルトへ、出撃したメンバーが全員抜けてロビーへ）だけ捨てる。ロビー・イベントシーン・
-- リザルトの間に届いた台詞（窓口の PlaySerifu）は、そのフェーズの間はふだんどおり出す
function Serifu.leftBattle(before: string?, after: string?): boolean
	return before == "Battle" and after ~= "Battle"
end

return Serifu
