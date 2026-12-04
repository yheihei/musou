--!strict
-- 倒せない強敵（#249。Dankai.luau の段の表の kyoteki）の判断: 今は倒せないか・倒せるか・去るか（#309）。Roblox の API は
-- 使わない。秒と士気は Config.luau の Kyoteki 節、動かすのは KyotekiService（判断はここを呼ぶだけ）。ステージ ID・人物 ID では
-- 分けない（表の欄だけで決まる）。
--
-- 秒と段は役目を分ける
-- - 秒（Kyoteki 節の Byo）は「去るまで」。現れてから秒が尽きたら、倒せても倒せなくても幻として消える（撃破ではない）
-- - 段（表の taoseruDan）は「倒せるようになるまで」。その段が済むまで無敵で、済んだら無敵が解け、ふつうの将と同じに撃破できる
--
-- | taoseruDan | byoDeSaru | 倒せない間 | 去る時 |
-- |---|---|---|---|
-- | 無し | 省く・true | 戦場にいる間ずっと | 秒が尽きた時（#249 のまま。伊賀3 の「狐白でない者」） |
-- | 有り | 省く・false | 段が済むまで | 去らない（倒されるまでいる） |
-- | 有り | true | 段が済むまで | 秒が尽きた時（段が済む前でも後でも。倒されていなければ） |
-- | 無し | false | ずっと | 去らない（倒せず去らない。表の誤りとして kensa が拾う） |
--
-- 無敵の掛け方（JoninService.setMuteki は将の大技も同じ枠を使う。大技の終わりに解かれる）
-- - 段の欄が無く秒で去る行（#249 のまま）は、現れた時に 1 回、秒 + MUTEKI_YOYU だけ掛ける（今までと同じ呼び方。変えない）
-- - ほかの行は、倒せない間、見直しのたびに KAKE_NAOSHI 秒だけ掛け直す（終わりの時刻が決まらないので）。倒せるようになったら
--   掛け直しをやめ、残りが切れるのを待つ（nil で解かない。大技の途中の無敵を消さないため。遅れは長くて KAKE_NAOSHI 秒）

local Dankai = require("./Dankai")

local Kyoteki = {}

-- 今の判断。Taosenai は倒せない（無敵）、Taoseru は倒せる、Saru は幻として去る
export type Handan = "Taosenai" | "Taoseru" | "Saru"

-- 済んだ段の集合（段の ID → true）
export type Sunda = { [string]: boolean }

-- 段の欄が無く秒で去る行の、現れた時の無敵に足す余り（秒。去る見直しが遅れても、去る前に無敵が切れない）
Kyoteki.MUTEKI_YOYU = 10
-- 見直しのたびに掛け直す無敵の長さ（秒。見直しは 1 秒ごとなので、1 回遅れても切れない）
Kyoteki.KAKE_NAOSHI = 2

-- 行 teigi が、秒（Kyoteki 節の Byo）で幻として去るか。byoDeSaru を省くと、taoseruDan が無ければ去り、あれば去らない
function Kyoteki.byoDeSaruKa(teigi: Dankai.Kyoteki): boolean
	if teigi.byoDeSaru ~= nil then
		return teigi.byoDeSaru
	end
	return teigi.taoseruDan == nil
end

-- 行 teigi が、現れてから去るまでの秒。秒で去らない行は nil。byo は Kyoteki 節の Byo
function Kyoteki.saruByoOf(teigi: Dankai.Kyoteki, byo: number): number?
	return if Kyoteki.byoDeSaruKa(teigi) then byo else nil
end

-- 行 teigi の強敵が、今は倒せないか。sunda は済んだ段。taoseruDan が無ければずっと倒せず、あればその段が済むまで倒せない
function Kyoteki.taosenaiKa(teigi: Dankai.Kyoteki, sunda: Sunda): boolean
	local dan = teigi.taoseruDan
	return dan == nil or sunda[dan] ~= true
end

-- 戦場に出ている強敵の今の判断。nokori は去るまでの残りの秒（秒で去らない行は nil）。去るほうが先（秒が尽きていれば、
-- 段が済んでいてもいなくても Saru）
function Kyoteki.handanOf(teigi: Dankai.Kyoteki, nokori: number?, sunda: Sunda): Handan
	if nokori ~= nil and nokori <= 0 then
		return "Saru"
	end
	return if Kyoteki.taosenaiKa(teigi, sunda) then "Taosenai" else "Taoseru"
end

-- 戦場に出ている強敵が撃破されていた（taoreta）時、撃破として終えるか（幻として消さず、足止めの部隊だけ戻す）。
-- taosenai は最後に見た時に倒せなかったか、saruAri は去る時刻があるか（秒で去る行）。倒せる間の撃破と、秒で去らない行の
-- 撃破（窓口などで倒せない間に倒れても、撃破のほかに終わりが無いので終える）は true。倒せない間に倒れた秒で去る行
-- （#249 の形）は false で、今までどおり秒が尽きた時に去る道で終える
function Kyoteki.taosaretaKa(taosenai: boolean, saruAri: boolean, taoreta: boolean): boolean
	return taoreta and (not taosenai or not saruAri)
end

-- 今から何秒の無敵を掛けるか。掛けない（そのままにする）なら nil。hajime は現れた時か（false は見直しのたび）。
-- 倒せる間は掛けない。段の欄が無く秒で去る行（#249 のまま）は現れた時の 1 回だけ（秒 + MUTEKI_YOYU）、ほかの行は倒せない間
-- 毎回 KAKE_NAOSHI 秒
function Kyoteki.mutekiByoOf(teigi: Dankai.Kyoteki, byo: number, sunda: Sunda, hajime: boolean): number?
	if not Kyoteki.taosenaiKa(teigi, sunda) then
		return nil
	end
	if teigi.taoseruDan == nil and Kyoteki.byoDeSaruKa(teigi) then
		return if hajime then byo + Kyoteki.MUTEKI_YOYU else nil
	end
	return Kyoteki.KAKE_NAOSHI
end

-- 強敵の表 list の検査。danIds は同じステージの段の ID。問題の文の並びを返す（無ければ空）
-- - taoseruDan が同じステージの段に無い（書き間違えると、ずっと倒せない）
-- - taoseruDan が無いのに byoDeSaru = false（倒せず、去らない）
-- - taoseruDan があるのに taoseru の台詞が無い（倒せるようになったことが画面から分からない）
-- - taoseruDan が無いのに taoseru の台詞がある（出ない行）
function Kyoteki.kensa(list: { Dankai.Kyoteki }, danIds: { string }): { string }
	local mondai = {}
	for _, teigi in list do
		local dan = teigi.taoseruDan
		if dan ~= nil and not table.find(danIds, dan) then
			table.insert(mondai, `{teigi.jonin} の taoseruDan {dan} は段の表に無い`)
		end
		if dan == nil and teigi.byoDeSaru == false then
			table.insert(
				mondai,
				`{teigi.jonin} は倒せず、去らない（taoseruDan が無く byoDeSaru が false）`
			)
		end
		if dan ~= nil and teigi.taoseru == nil then
			table.insert(mondai, `{teigi.jonin} は taoseruDan があるのに taoseru の台詞が無い`)
		end
		if dan == nil and teigi.taoseru ~= nil then
			table.insert(mondai, `{teigi.jonin} は taoseruDan が無いのに taoseru の台詞がある`)
		end
	end
	return mondai
end

return Kyoteki
