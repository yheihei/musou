--!strict
-- 勝敗の判定。同時に起きた勝ちと負けの条件の集まりから、勝ったかと理由を決める。
-- 条件は勝敗の理由（RemoteSchema.ResultReason）と同じ値で表す（敵軍の首領の撃破なら TekigunShuryoGekiha）。
-- Roblox の API は使わない。
--
-- - 勝ちは敵軍の首領の撃破（TekigunShuryoGekiha）と、敵軍の本陣の制圧（TekigunHonjinSeiatsu）。段階の目標のあるステージ
--   （Dankai.luau。#159）は、この2つを勝ちにせず（kachiNozoku）、最後の段の脱出（Dasshutsu）で勝つ
-- - 本陣の制圧と陥落は、配置でその本陣を持っていた軍（開始時の軍）が失った時だけ数える（honjinSeiatsuOf。#232）。
--   取った相手の軍の本陣を取り返されても負けにしない
-- - 負けは味方軍の首領の撃破（MikatagunShuryoGekiha）、味方軍の本陣の陥落（MikatagunHonjinKanraku）、
--   ソロの戦いでプレイヤーが倒れたこと（SoloShibo）、守る人物の誰か 1 人の体力が 0 になったこと（GoeiShibo。#159 の
--   PM判断 2026-11-21。付いてくる人物のいるステージだけ）、兵力0の状態でプレイヤーが倒れたこと（HeiryokuZero）、時間切れ（TimeUp）
-- - 勝ちと負けが同時に起きたら負けを優先する
-- - 勝ちどうし・負けどうしが同時なら、reasonOrder の順（首領の撃破・本陣・ソロで倒れた・守る人物が倒れた・兵力0・時間切れ）で先の理由にする
--
-- ソロの初回死亡敗北（#109 の PM判断 2026-10-20）
--
-- - ソロ（出撃したメンバーが1人）の戦いで、戦闘のフェーズ中にプレイヤーが倒れたら、その場で負け（SoloShibo）にする。
--   兵力（再出撃の残り回数）を持たず、戦闘中の再出撃もしない（Saishutsugeki.fukki）
-- - 効くかは、出撃したときの人数と切り替え（Config.luau の Stage 節の SoloShiboHaiboku）で決める（isSoloShibo）。
--   2人以上で出撃したパーティーは今までどおり兵力と再出撃で、1人が倒れても全員の負けにはしない
-- - 戦闘のフェーズの外（ロビー・イベントシーン・リザルト・決着の後）で倒れたときと、出撃したメンバーでない人（待機中の人）、
--   出現し直して入れ替わった古い体は数えない（taoreOf）
-- - 倒れたら敗北になることを 1 行で知らせる文と、出す条件（soloShiboSetsumeiOf。#182 の PM判断 10/21）。前の右寄せの
--   出撃前の画面が出撃の帯に出していたが、今の出撃前の画面（全画面の配置）は出さない（本人 2026-11-13）ので、今は呼ぶ
--   画面が無い（#242）。戦闘中の画面上部には常設しない

local Gun = require("./Gun")
local RemoteSchema = require("./RemoteSchema")

-- 勝敗。勝ったかと、その理由
export type Shohai = {
	victory: boolean,
	reason: RemoteSchema.ResultReason,
}

-- プレイヤーが倒れたときの様子
export type Taore = {
	-- その戦いにソロの初回死亡敗北が効いているか（isSoloShibo）
	soloShibo: boolean,
	-- 倒れたときのフェーズ（StagePhase.Phase）
	phase: string,
	-- 出撃したメンバーで、待機中でないか
	member: boolean,
	-- 倒れた体が、そのプレイヤーの今のキャラクターか（出現し直して入れ替わった古い体なら false）
	current: boolean,
}

local Shohai = {}

-- 同じ勝ち負けの条件が同時に起きたときに、理由として選ぶ順
Shohai.reasonOrder = {
	"TekigunShuryoGekiha",
	"MikatagunShuryoGekiha",
	"TekigunHonjinSeiatsu",
	"MikatagunHonjinKanraku",
	"Dasshutsu",
	"SoloShibo",
	"GoeiShibo",
	"HeiryokuZero",
	"TimeUp",
} :: { RemoteSchema.ResultReason }

-- 勝ちの理由
local VICTORY: { [RemoteSchema.ResultReason]: boolean } = {
	TekigunShuryoGekiha = true,
	TekigunHonjinSeiatsu = true,
	Dasshutsu = true,
}

-- 理由が勝ちか
function Shohai.isVictory(reason: RemoteSchema.ResultReason): boolean
	return VICTORY[reason] == true
end

-- 勝ち（victory が true）か負けの理由を、RemoteSchema.resultReasons の順で返す。
-- 窓口の Finish が、勝敗と食い違う理由（勝利で時間切れなど、判定では起きない組）を受け付けないのに使う
function Shohai.reasonsOf(victory: boolean): { RemoteSchema.ResultReason }
	local reasons = {}
	for _, reason in RemoteSchema.resultReasons do
		if Shohai.isVictory(reason) == victory then
			table.insert(reasons, reason)
		end
	end
	return reasons
end

-- 条件の集まりから勝ちの条件を除く（順はそのまま。表は写し）。nokosu の理由だけは勝ちでも残す。
-- 段階の目標のあるステージ（Dankai.kachiTomeru。#159）で、首領の撃破と本陣の制圧を勝ちにしないのに使う
function Shohai.kachiNozoku(
	conditions: { RemoteSchema.ResultReason },
	nokosu: RemoteSchema.ResultReason?
): { RemoteSchema.ResultReason }
	local result = {}
	for _, condition in conditions do
		if not VICTORY[condition] or condition == nokosu then
			table.insert(result, condition)
		end
	end
	return result
end

-- 首領が倒れたときの条件。gun は倒れた首領の軍
function Shohai.shuryoGekihaOf(gun: Gun.Gun): RemoteSchema.ResultReason
	return if gun == "Tekigun" then "TekigunShuryoGekiha" else "MikatagunShuryoGekiha"
end

-- 本陣が制圧されたときの条件。haichiGun は配置でその本陣を持っていた軍（開始時の軍）、previous は制圧される直前の持ち主。
-- 配置の軍が本陣を失った時だけ条件にする（敵軍の本陣なら制圧、味方軍の本陣なら陥落）。取った相手の軍の本陣を取り返された時
-- （previous が配置の軍でない）は nil で、勝ちにも負けにもしない（#232 の PM判断 2026-12-02 09:50）
function Shohai.honjinSeiatsuOf(haichiGun: Gun.Gun, previous: Gun.Gun): RemoteSchema.ResultReason?
	if previous ~= haichiGun then
		return nil
	end
	return if haichiGun == "Tekigun" then "TekigunHonjinSeiatsu" else "MikatagunHonjinKanraku"
end

-- ソロの初回死亡敗北が効く戦いか。enabled は切り替え、count は出撃したメンバーの数（途中で抜けても変えない）
function Shohai.isSoloShibo(enabled: boolean, count: number): boolean
	return enabled and count == 1
end

-- 1人で出撃するときに出すソロの初回死亡敗北の説明（今は出す画面が無い。#242）
Shohai.SOLO_SHIBO_SETSUMEI = "1人の出撃は、倒れたら敗北"

-- 出撃前の画面に出すソロの初回死亡敗北の説明。enabled は次の出撃の切り替え、count は今のロビーの出撃するメンバー
-- （待機中でない人）の数。このまま出撃したら効く（isSoloShibo）ときだけ文を返し、ほかは nil
function Shohai.soloShiboSetsumeiOf(enabled: boolean, count: number): string?
	return if Shohai.isSoloShibo(enabled, count) then Shohai.SOLO_SHIBO_SETSUMEI else nil
end

-- プレイヤーが倒れたときの条件。ソロの初回死亡敗北が効いている戦いで、戦闘のフェーズに、出撃したメンバーの
-- 今の体が倒れたときだけ SoloShibo。ほかは nil（兵力0の負けは、再出撃の手順が兵力を使えないときに決める）
function Shohai.taoreOf(taore: Taore): RemoteSchema.ResultReason?
	if taore.soloShibo and taore.phase == "Battle" and taore.member and taore.current then
		return "SoloShibo"
	end
	return nil
end

-- 同時に起きた条件の集まりから勝敗を決める。負けの条件が1つでもあれば負けにし、
-- 理由は同じ勝ち負けの条件のうち reasonOrder の順で先のもの。条件が無ければ nil
function Shohai.judge(conditions: { RemoteSchema.ResultReason }): Shohai?
	local found: Shohai? = nil
	for _, reason in Shohai.reasonOrder do
		if not table.find(conditions, reason) then
			continue
		end
		local victory = Shohai.isVictory(reason)
		if not found or (found.victory and not victory) then
			found = { victory = victory, reason = reason }
		end
	end
	return found
end

return Shohai
