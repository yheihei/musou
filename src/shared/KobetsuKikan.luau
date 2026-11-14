--!strict
-- 着いた戦闘のサーバーが出撃を中止した後（ShutsugekiIdo.TOCHAKU_ATTRIBUTE が Chushi）の、本人だけの公開ロビーへの帰還の
-- 決まり（#190 の PM判断 2026-11-14「中止後は各自の安全な帰還を用意する」）。Roblox の API は使わない。
-- 数値は Config の Ido 節（今までの帰還と同じ HozonMachi・ModoruMachi）。受け付けて送るのは IdoService。
--
-- - 受け付けるのは、戦闘のサーバーのロビーのフェーズで、中止の状態のときだけ。リーダーかどうか、切符の照合が合ったかは見ない
--   （照合の合わなかった人にも出口が要る）。元リーダーの到着もほかの人の承認も待たない
-- - 移すのは頼んだ本人だけ。頼んだ人と移す人が違う要求は断る（Remote は引数を持たないので、画面からは起こらない）
-- - 送っている最中の重なり（連打）は、今の試行にまとめる（新しい試行を作らない。断りもしない）
-- - 本人の試行が終わった直後（ModoruMachi 秒）は受け付けない。ほかの人の試行は数えない
-- - 送る前に、本人の記録の様子を見る。読み込みの途中・書いている最中・保存に失敗した変更が残っている間は HozonMachi 秒まで
--   待ち、済まなければ移さない。読み込めなかった記録があれば、待たずに移さない（読み込めていない記録を保存済みとみなさない）
-- - 通常の戦闘・リザルトの帰還（リーダーが出撃メンバーの全員を移す）には使わない

local Config = require("./Config")

local KobetsuKikan = {}

-- 本人の記録の様子（すべての記録をまとめたもの）
export type Kiroku =
	"Sumi" -- 読めていて、書いていない変更が無い
	| "Kakikomi" -- 書いていない変更があるか、書いている最中
	| "Mihozon" -- 保存に失敗した変更が残っている（書き直しを待っている）
	| "YomikomiChu" -- 読み込みの途中（読み直しの途中も）
	| "YomikomiShippai" -- 読み込めなかった

-- 要求の扱い
export type Uketsuke =
	"Ukeru" -- 新しい試行として受け付ける
	| "Matomeru" -- 送っている最中。今の試行にまとめる（新しく送らない）
	| "Hoka" -- 頼んだ人と移す人が違う
	| "Inai" -- 移す人がサーバーにいない
	| "Sento" -- 戦闘のサーバーでない
	| "Phase" -- ロビーのフェーズでない
	| "Jotai" -- 中止の状態でない
	| "Machi" -- 本人の前の試行が終わった直後

-- 送る前の待ちの判断。Okuru と Matsu のほかは、移さない理由（IdoHyoji.Riyu と同じ名前）
export type Machi = "Okuru" | "Matsu" | "HozonShippai" | "HozonJikangire" | "YomikomiShippai" | "YomikomiJikangire"

-- 断ったときに本人へ返す理由（RemoteSchema.RejectReason）
KobetsuKikan.REJECT = "KikanFuka"
-- クライアントが送る Remote の名前
KobetsuKikan.REMOTE = "KobetsuKikan"

-- 中止の状態か（jotai は workspace の Attribute の値か、IdoService の進み）
function KobetsuKikan.chushi(jotai: unknown): boolean
	return jotai == "Chushi"
end

-- 出撃前の画面に、中止の理由・今いる場所・本人だけの帰還の入口を常設するか。sento と jotai はサーバーが置いた値
-- （workspace の Attribute）、phase は PartyState のフェーズ
function KobetsuKikan.dasu(sento: boolean, phase: string, jotai: unknown): boolean
	return sento and phase == "Lobby" and KobetsuKikan.chushi(jotai)
end

-- 要求を受け付けるか。yokyu は頼んだ人、taisho は移す人（UserId）、iru は移す人がサーバーにいるか、
-- soshinChu は移す人を送っている最中か、owatta は移す人の前の試行が終わった時刻（無ければ nil）、now は今の時刻（同じ時計の秒）
function KobetsuKikan.uketsuke(input: {
	sento: boolean,
	phase: string,
	jotai: unknown,
	yokyu: number,
	taisho: number,
	iru: boolean,
	soshinChu: boolean,
	owatta: number?,
	now: number,
}): Uketsuke
	if input.yokyu ~= input.taisho then
		return "Hoka"
	elseif not input.iru then
		return "Inai"
	elseif not input.sento then
		return "Sento"
	elseif input.phase ~= "Lobby" then
		return "Phase"
	elseif not KobetsuKikan.chushi(input.jotai) then
		return "Jotai"
	elseif input.soshinChu then
		return "Matomeru"
	elseif input.owatta ~= nil and input.now - input.owatta < Config.Ido.ModoruMachi then
		return "Machi"
	end
	return "Ukeru"
end

-- 断ったか（本人へ理由を返すか）。受け付けたときと、今の試行にまとめたときは false
function KobetsuKikan.kotowatta(uketsuke: Uketsuke): boolean
	return uketsuke ~= "Ukeru" and uketsuke ~= "Matomeru"
end

-- 本人の記録の様子をまとめる。yomikomi はすべての記録の読み込みの様子（PlayerStore.yomikomi）、kakikomiChu は書いていない
-- 変更があるか（書いている最中も）、mihozon は保存に失敗した変更が残っているか。読み込みを先に見る
-- （読み込めていない記録は、書いていない変更が無くても保存済みとみなさない）
function KobetsuKikan.kiroku(yomikomi: "Chu" | "Shippai" | "Yometa", kakikomiChu: boolean, mihozon: boolean): Kiroku
	if yomikomi == "Chu" then
		return "YomikomiChu"
	elseif yomikomi == "Shippai" then
		return "YomikomiShippai"
	elseif mihozon then
		return "Mihozon"
	elseif kakikomiChu then
		return "Kakikomi"
	end
	return "Sumi"
end

-- 送る前の待ち。keika は待ち始めてからの秒。済んでいれば送り、読み込めなかった記録があれば待たずにやめる。
-- ほかは Config.Ido.HozonMachi 秒まで待ち、過ぎても済んでいなければやめる（今までの帰還の保存の待ちと同じ上限）
function KobetsuKikan.matsu(kiroku: Kiroku, keika: number): Machi
	if kiroku == "Sumi" then
		return "Okuru"
	elseif kiroku == "YomikomiShippai" then
		return "YomikomiShippai"
	elseif keika < Config.Ido.HozonMachi then
		return "Matsu"
	elseif kiroku == "YomikomiChu" then
		return "YomikomiJikangire"
	elseif kiroku == "Mihozon" then
		return "HozonShippai"
	end
	return "HozonJikangire"
end

return KobetsuKikan
