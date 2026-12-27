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
-- | 無し | false | 戦場にいる間ずっと | 去らない（出撃が終わるまで居座る。#657。はっきり false と書いた行だけ） |
--
-- hajimekaraTaoseru = true の行は、出た時から倒せる（無敵を掛けない。#656）。去るかは byoDeSaru のまま
--
-- 無敵の掛け方（#310 の PM判断 2026-12-05 09:15。将の無敵は理由ごとの期限で持つ。Muteki.luau・JoninService.setMuteki）
-- - 強敵の理由（Kyoteki）で、現れた時に 1 回だけ掛ける。無双（大技）の理由とは別なので、大技を出し終えても外れない
--   （前は同じ枠で、乱舞を 1 回出すと残りの秒は無敵でなかった）
-- - 段の欄が無く秒で去る行（#249 のまま）は、秒 + Kyoteki 節の MutekiYoyu（去る前に切れない）
-- - ほかの行は、終わりの時刻が決まらないので切れない期限（math.huge）。倒せるようになった時に、強敵の理由だけを外す
--   （その場で倒せる。大技の途中なら、無双の理由が判定の終わりまで残る。見直しのたびの掛け直しは要らなくなった）
-- - 去る時・撃破で終えた時も、強敵の理由を外す

local Config = require("./Config")
local Dankai = require("./Dankai")
local SerifuNarabi = require("./SerifuNarabi")

local Kyoteki = {}

-- 今の判断。Taosenai は倒せない（無敵）、Taoseru は倒せる、Saru は幻として去る
export type Handan = "Taosenai" | "Taoseru" | "Saru"

-- 済んだ段の集合（段の ID → true）
export type Sunda = { [string]: boolean }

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

-- 行 teigi の強敵が、今は倒せないか。sunda は済んだ段。taoseruDan が無ければずっと倒せず、あればその段が済むまで倒せない。
-- hajimekaraTaoseru の行はいつも倒せる
function Kyoteki.taosenaiKa(teigi: Dankai.Kyoteki, sunda: Sunda): boolean
	if teigi.hajimekaraTaoseru then
		return false
	end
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

-- 戦場に出ている強敵が場から外れた時の終わり方（#415 の PM判断 2026-12-09 17:10 の side⑤）。kieta は幻として消されたか
-- （段の効果 JoninKieru・秒で去る。JoninService.kesu）、taoreta は撃破されていたか。消えたら Kieta（強敵の部隊も同時に
-- 敗走で外す。表の欄の無い行も同じ）、撃破は taosaretaKa のとおり Taosareta（部隊は残す。ふつうの将と同じ）、ほかは nil
-- （まだ戦場にいる）。消えたのが先（消された将も体力 0 で、taoreta が立つ）
export type Owari = "Kieta" | "Taosareta"
function Kyoteki.owariOf(taosenai: boolean, saruAri: boolean, taoreta: boolean, kieta: boolean): Owari?
	if kieta then
		return "Kieta"
	end
	return if Kyoteki.taosaretaKa(taosenai, saruAri, taoreta) then "Taosareta" else nil
end

-- 行 teigi の強敵が、最後まで倒せず、去りもしないか（#657。甲賀2 の大軍の先頭）。討ち取れない将なので、出撃の評価の敵将の数に
-- 入れない（JoninService.tekishoKazu）
function Kyoteki.zuttoTaosenaiKa(teigi: Dankai.Kyoteki): boolean
	return not teigi.hajimekaraTaoseru and teigi.taoseruDan == nil and not Kyoteki.byoDeSaruKa(teigi)
end

-- 現れた時に、強敵の理由で何秒の無敵を掛けるか。倒せるなら掛けない（nil）。段の欄が無く秒で去る行（#249 のまま）は
-- 秒 + yoyu（省くと Kyoteki 節の MutekiYoyu）、ほかの行は切れない期限（math.huge。倒せるようになった時に呼ぶ側が外す）
function Kyoteki.mutekiByoOf(teigi: Dankai.Kyoteki, byo: number, sunda: Sunda, yoyu: number?): number?
	if not Kyoteki.taosenaiKa(teigi, sunda) then
		return nil
	end
	if teigi.taoseruDan == nil and Kyoteki.byoDeSaruKa(teigi) then
		return byo + (yoyu or Config.Kyoteki.MutekiYoyu)
	end
	return math.huge
end

-- 行 teigi の強敵が、現れた時の味方の士気の下げ（Kyoteki 節の ShikiSage）と知らせ「強敵 {名前} 現る」を出すか（#406）。
-- 表の shizukaniDeru が true の行（開始から戦場にいる強敵）だけ出さない。省くと出す
function Kyoteki.arawareWoShiraseruKa(teigi: Dankai.Kyoteki): boolean
	return teigi.shizukaniDeru ~= true
end

-- 将の見た目の欄（#331）。行 teigi の、全身のオーラの種類 aura と現れの演出の種類 araware。どちらも無ければ nil。
-- KyotekiService が JoninService の見た目の欄へ渡すだけで、付けるのは体を出し入れする側（JoninKotaiService）
export type Mitame = { aura: string?, araware: string? }
function Kyoteki.mitameOf(teigi: Dankai.Kyoteki): Mitame?
	if teigi.aura == nil and teigi.araware == nil then
		return nil
	end
	return { aura = teigi.aura, araware = teigi.araware }
end

-- 強敵の表 list から、将 joninId の見た目の欄を引く。表に無い将と、欄を書いていない行は nil
function Kyoteki.mitameOfJonin(list: { Dankai.Kyoteki }, joninId: string): Mitame?
	for _, teigi in list do
		if teigi.jonin == joninId then
			return Kyoteki.mitameOf(teigi)
		end
	end
	return nil
end

-- 強敵の表 list の検査。danIds は同じステージの段の ID。問題の文の並びを返す（無ければ空）
-- - aura・araware が Config.luau の Aura 節の表に無い（書き間違えると、何も出ない。#331）
-- - taoseruDan が同じステージの段に無い（書き間違えると、ずっと倒せない）
-- - taoseruDan があるのに taoseru の台詞が無い（倒せるようになったことが画面から分からない）
-- - taoseruDan が無いのに taoseru の台詞がある（出ない行）
-- - 始めから倒せる行（hajimekaraTaoseru）に taoseruDan がある（どちらのつもりか決まらない）
-- - 台詞の並び（deru・saru・taoseru。#369）の行の ID が Serifu.luau の表に無い・秒が負か前の行より小さい（SerifuNarabi.kensa）
-- - 段ごとの追い方（ou。#673）の段が段の表に無い・遅れが負。basho（そのステージの配置の拠点の ID と、味方軍の部隊の上忍・首領の
--   ID の集合）を渡すと、向かう拠点と先に狙う将も照らす
function Kyoteki.kensa(
	list: { Dankai.Kyoteki },
	danIds: { string },
	basho: { kyoten: { [string]: boolean }, mikata: { [string]: boolean } }?
): { string }
	local mondai = {}
	for _, teigi in list do
		for _, item in { { "deru", teigi.deru }, { "saru", teigi.saru }, { "taoseru", teigi.taoseru } } :: { { any } } do
			local narabi = item[2] :: SerifuNarabi.Narabi?
			if narabi then
				for _, mon in SerifuNarabi.kensa(narabi, `{teigi.jonin} の {item[1]}`) do
					table.insert(mondai, mon)
				end
			end
		end
		if teigi.aura ~= nil and Config.Aura.Shurui[teigi.aura] == nil then
			table.insert(mondai, `{teigi.jonin} の aura {teigi.aura} は Aura 節の Shurui に無い`)
		end
		if teigi.araware ~= nil and Config.Aura.Araware[teigi.araware] == nil then
			table.insert(mondai, `{teigi.jonin} の araware {teigi.araware} は Aura 節の Araware に無い`)
		end
		for ouDan, gyo in teigi.ou or {} do
			local okure = gyo.okure or 0
			if not table.find(danIds, ouDan) then
				table.insert(mondai, `{teigi.jonin} の ou の段 {ouDan} は段の表に無い`)
			end
			if not (okure >= 0) then
				table.insert(mondai, `{teigi.jonin} の ou の段 {ouDan} の遅れ（okure）は 0 以上にする`)
			end
			if basho and not basho.kyoten[gyo.kyoten] then
				table.insert(mondai, `{teigi.jonin} の ou の段 {ouDan} の拠点 {gyo.kyoten} が配置に無い`)
			end
			if basho and gyo.nerai and not basho.mikata[gyo.nerai] then
				table.insert(
					mondai,
					`{teigi.jonin} の ou の段 {ouDan} の狙う将 {gyo.nerai} が、味方軍の部隊の上忍か首領に無い`
				)
			end
		end
		local dan = teigi.taoseruDan
		if dan ~= nil and not table.find(danIds, dan) then
			table.insert(mondai, `{teigi.jonin} の taoseruDan {dan} は段の表に無い`)
		end
		if dan ~= nil and teigi.taoseru == nil then
			table.insert(mondai, `{teigi.jonin} は taoseruDan があるのに taoseru の台詞が無い`)
		end
		if dan ~= nil and teigi.hajimekaraTaoseru then
			table.insert(mondai, `{teigi.jonin} は始めから倒せるのに taoseruDan がある`)
		end
		if dan == nil and teigi.taoseru ~= nil then
			table.insert(mondai, `{teigi.jonin} は taoseruDan が無いのに taoseru の台詞がある`)
		end
	end
	return mondai
end

return Kyoteki
