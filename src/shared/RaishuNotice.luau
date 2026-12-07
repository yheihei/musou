--!strict
-- 増援の来襲の知らせ（#330。本人の依頼 2026-12-05「この台詞のあと、悪い場面の音をならしつつ『XX砦から増援が来襲！』と
-- 情報出して」「名前のない追手にも出すのよ」）の中身と、画面に出す文。Roblox の API は使わない。
-- 相手の軍の部隊が拠点から出撃した時に、サーバー（GundanService.raishuAizu。呼ぶのは無限の追手の OiteMugenService）が
-- 出撃メンバー全員に送る。新しい Remote は作らず、Remotes.NotifyGundan の合図（2 つ目の値が AIZU、3 つ目の値が知らせ。
-- 撃破の合図・制圧の合図と同じ道）に載せる。画面は秘計の知らせと同じ並び（HikeiNoticeController）に、出撃した軍の色の
-- 帯を付けて見出しだけで出し、札が画面に出た時に悪報の太鼓（#236。HokokuOto の Kiki。#381）を鳴らす。
--
-- - 文は「{拠点の名前}から増援が来襲！」。拠点の名前は配置の構成（Haichi.luau の拠点の name）から引く（伊賀2 の無限の
--   追手は八の砦なので「八の砦から増援が来襲！」）。ステージ・人物では分けない
-- - 送るのは、相手の軍の出撃だけ（okuruKa。自分の軍の出撃は来襲でない）
-- - 出撃に台詞が付く時（無限の追手の咲耶・狐白が出る時の狐白の一言）は、その台詞の ID を添える（serifu）。画面は、
--   その台詞が順番を待っている間は知らせを出さずに持っておき、台詞が出てから出す（matsuOf）。足元の帯を使う画面では、
--   台詞が帯に出た時に帯の待ちへ入れる（帯は 1 本・1 つずつなので、その台詞が消えた後、次の台詞の前に出る。ObiJun の
--   危機の知らせ）。帯を使わない狭い画面では、台詞が消えるまで持っておく。台詞が出ずに外れた時（順番待ちの整理・矛盾）と、
--   待ちが Config.luau の Raishu 節の SerifuMachiMax 秒を超えた時は、そこで出す
-- - 台詞の付かない出撃（名の無い上忍の追手）は、届いた時にそのまま出す

local Gun = require("./Gun")
local Haichi = require("./Haichi")
local Moji = require("./Moji")

export type Notice = {
	-- 出撃した拠点 ID（確認用の記録に書く）
	kyoten: string,
	-- 拠点の表示名
	name: string,
	-- 出撃した軍（帯の色）
	gun: Gun.Gun,
	-- この台詞（台詞 ID）の後に出す。無ければ届いた時に出す
	serifu: string?,
}

local RaishuNotice = {}

-- 来襲の合図（Remotes.NotifyGundan の 2 つ目の値。1 つ目は nil、3 つ目は知らせ）
RaishuNotice.AIZU = "Raishu"

-- 届いた値（Remotes.NotifyGundan の 2 つ目の値）が来襲の合図か
function RaishuNotice.isAizu(value: unknown): boolean
	return value == RaishuNotice.AIZU
end

-- 軍 gun の部隊が出撃したときに、軍 playerGun のプレイヤーへ来襲の知らせを送るか。相手の軍の出撃ならいつでも送る
function RaishuNotice.okuruKa(gun: string, playerGun: string): boolean
	return Gun.isGun(gun) and gun ~= playerGun
end

-- ステージ stageId の拠点 kyotenId の、画面に出す名前（配置の構成の name）。配置か拠点が無いか、名前が無ければ nil
function RaishuNotice.kyotenMeiOf(stageId: string, kyotenId: string): string?
	local haichi = Haichi.get(stageId)
	if not haichi then
		return nil
	end
	for _, kyoten in haichi.kyoten do
		if kyoten.id == kyotenId then
			return if kyoten.name and kyoten.name ~= "" then kyoten.name else nil
		end
	end
	return nil
end

-- 同じ名前の符号（Haichi.kyotenFugoOf。サーバーが知らせに載せ、受けた画面が今の言語の名前にする。#392）。名前が無ければ nil
function RaishuNotice.kyotenFugoOf(stageId: string, kyotenId: string): string?
	local haichi = Haichi.get(stageId)
	if not haichi then
		return nil
	end
	for _, kyoten in haichi.kyoten do
		if kyoten.id == kyotenId then
			return if kyoten.name and kyoten.name ~= "" then Haichi.kyotenFugoOf(kyoten) else nil
		end
	end
	return nil
end

-- ステージ stageId の拠点 kyotenId から軍 gun の部隊が出撃した知らせ。serifu は出撃に付けた台詞の ID（無ければ nil）。
-- 拠点の名前を引けなければ nil（拠点 ID を画面に出さない）。名前は名前の符号で載せる（日本語で解くと kyotenMeiOf の名前）
function RaishuNotice.of(stageId: string, kyotenId: string, gun: Gun.Gun, serifu: string?): Notice?
	local name = RaishuNotice.kyotenFugoOf(stageId, kyotenId)
	if not name then
		return nil
	end
	return { kyoten = kyotenId, name = name, gun = gun, serifu = serifu }
end

-- 見出し
function RaishuNotice.titleOf(notice: Notice): string
	return Moji.get("RaishuNotice.Title", { name = notice.name })
end

-- 台詞 serifu の後に出す知らせを、今は出さずに持っておくか。ima は会話の枠に今出している台詞の ID（無ければ nil）、
-- machi は順番を待っている台詞の ID、obi は足元の帯を使う画面か（ObiKanri.tsukau）、keika は届いてからの秒、
-- machiMax は持っておく秒数の上限
-- - 台詞が付いていない・上限を超えた: 持たない
-- - 台詞が順番を待っている: 持つ
-- - 台詞が今出ている: 帯を使う画面では持たない（帯の待ちに入れれば、その台詞の後に出る）。使わない画面では消えるまで持つ
-- - どちらにも無い（もう消えた・出ずに外れた）: 持たない
function RaishuNotice.matsuOf(
	serifu: string?,
	ima: string?,
	machi: { string },
	obi: boolean,
	keika: number,
	machiMax: number
): boolean
	if serifu == nil or keika >= machiMax then
		return false
	end
	if table.find(machi, serifu) then
		return true
	end
	return ima == serifu and not obi
end

-- 届いた値を知らせとして受け付けるか
function RaishuNotice.isNotice(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local notice = value :: { [string]: unknown }
	if type(notice.kyoten) ~= "string" or type(notice.name) ~= "string" or #(notice.name :: string) == 0 then
		return false
	end
	if not Gun.isGun(notice.gun) then
		return false
	end
	return notice.serifu == nil or type(notice.serifu) == "string"
end

-- 届いた知らせの拠点の名前（サーバーは名前の符号で送る。#392）を、今の言語の名前に解いた写しを返す
function RaishuNotice.yomu(notice: Notice): Notice
	local yonda = table.clone(notice)
	yonda.name = Moji.toku(notice.name)
	return yonda
end

return RaishuNotice
