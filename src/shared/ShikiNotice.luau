--!strict
-- 士気の知らせ（Remotes.NotifyShiki。#184 の PM判断追記 2026-11-10・本人の「敵の士気が上昇ってメッセージも出してね」）の中身と、
-- 画面に出す文。Roblox の API は使わない。
-- 途中で着く将（伊賀1はアトザ）が戦場に着いて、その将の軍全体の士気に倍率を掛けたとき（Shiki.tochakuKobu）、サーバーの
-- ShikiService が出撃メンバー全員に1回だけ送る。画面は秘計の知らせと同じ並び（HikeiNoticeController）に、その軍の色の帯を付けて
-- 見出しだけで出す（到着の台詞の順番待ちとは別の場所）。
--
-- - 値が上がったら「敵の士気が上昇！」。上限のままで増えなければ「敵の士気は最高潮！」、0 のままなどで増えなければ
--   「敵の士気は低いまま」（上がっていないのに上昇とは書かない）
-- - 文は軍 playerGun のプレイヤーから見て書く（相手の軍は「敵」、自分の軍は「味方」）
-- - 「最高潮！」と「低いまま」の文は開発の仮（本人の指定は「敵の士気が上昇」だけ）

local Gun = require("./Gun")
local Moji = require("./Moji")
local ObiTooku = require("./ObiTooku")
local Shiki = require("./Shiki")

export type Notice = {
	-- 士気がどうなったか
	kind: Shiki.KobuYosu,
	-- 士気を上げた軍（帯の色）
	gun: Gun.Gun,
	-- 士気を動かした出来事の水平の位置（#561。士気を上げた将・窮地の場所）。受けた画面は、自分から遠ければ帯に
	-- 出さない（ObiTooku.shikiOf）。位置の無い出来事（段の効果・途中で着いた将の鼓舞・兵器）は nil で、今までどおり出す
	ichi: ObiTooku.Point?,
}

local ShikiNotice = {}

ShikiNotice.kinds = { "Josho", "Saikocho", "Kawarazu" } :: { Shiki.KobuYosu }

-- 途中で着いた将の鼓舞・段の効果で士気を足した結果から、知らせを作る。ichi は出来事の位置（無ければ nil）
function ShikiNotice.ofKobu(kobu: Shiki.Kobu, ichi: ObiTooku.Point?): Notice
	return { kind = kobu.yosu, gun = kobu.gun, ichi = if ichi then { x = ichi.x, z = ichi.z } else nil }
end

-- 見出し。軍 playerGun のプレイヤーに出す文
function ShikiNotice.titleOf(notice: Notice, playerGun: Gun.Gun): string
	-- 文は文字の表の ShikiNotice.<様子>.Title.<Mikata か Teki>（#392）
	local dare = if notice.gun == playerGun then "Mikata" else "Teki"
	local yosu = if notice.kind == "Josho" or notice.kind == "Saikocho" then notice.kind else "Kawarazu"
	return Moji.get(`ShikiNotice.{yosu}.Title.{dare}`)
end

-- 届いた値を知らせとして受け付けるか
function ShikiNotice.isNotice(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local notice = value :: { [string]: unknown }
	return table.find(ShikiNotice.kinds, notice.kind :: any) ~= nil
		and Gun.isGun(notice.gun)
		and (notice.ichi == nil or ObiTooku.isPoint(notice.ichi))
end

return ShikiNotice
