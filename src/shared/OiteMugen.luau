--!strict
-- 無限の追手（#212。本人の依頼 2026-11-29「伊賀2、もう少し敵に追われる感じを出したい。1分間に一回左側の敵拠点から、追手の
-- 上忍が無限にわいて来る。1人目の岩爺が倒された後は、1分間に1回咲耶、こはくのどれかが左側の敵拠点から無限に来るように
-- したい。重複出撃はなし」）の、いつ・誰を出すかの判断と、追う先。Roblox の API は使わない。
-- どの拠点から・どの段の後から・どの枠を出すかは Dankai.luau の oiteMugen、数値は Config.luau の OiteMugen 節、
-- 戦場につなぐのは OiteMugenService。
--
-- 出撃の判断（erabu）
-- - 始まりの段が済んでから（hajimeru）、戦闘のフェーズの間だけ、間隔（Kankaku）ごとに 1 回判断する。出しても見送っても、
--   次の判断は間隔の後（「その回は出さない。次の 60 秒へ」）
-- - 出撃する拠点が枠の軍の拠点でなければ見送る（表の dareNoKyotenDemo が true なら誰の拠点でも出す）
-- - 切り替えの上忍（五の砦の岩爺）が撃破されるまでは、名の無い上忍の枠（mumei）。戦場に生きて出ている名の無い上忍が
--   上限（MumeiMax）に届いていれば見送る。届いていなければ、並びの先頭から、今すぐ出せる最初の枠（無ければ、出ていない
--   最初の枠）
-- - 撃破された後は、名のある人物の枠（namae）。前に出した枠の次から順に見て（交互）、同じ人物（Characters.honninOf が
--   同じ上忍。七の砦の 2 度目の咲耶・狐白も含む）が戦場に生きて出ていない最初の枠。全員が出ていれば見送る
-- - 選んだ枠の様子で分ける
--   - Machi（まだ出していない待つ部隊）・Aki（上忍が倒れ、部隊も無く、軍団が退場している）: 出す
--   - Nokori（上忍は倒れたが、兵の残った部隊がいる。最初の出会いの咲耶・狐白の残兵など）: その部隊を片付けて（敗走）、
--     待ち（AkiMachi）の後にもう 1 度判断する
--   - Katazuke（部隊を外したばかり）: 待ち（AkiMachi）の後にもう 1 度判断する
--
-- 退く（shirizokuOf。#212 の PM判断 2026-12-01 09:10 の ask 1「同じ人物が同時に 2 人いない」）
-- - 出撃の判断は「同じ人物が出ている間は出さない」の向きだけなので、追手が生きている間に、同じ人物の別の出会い
--   （七の砦の 2 度目の咲耶・狐白。段の効果で出る）が後から出ると 2 人並ぶ。その時は、追手の側を退かせる
-- - 退かせるのは、出ていて上忍が生きている枠のうち、同じ人物（Characters.honninOf が同じ）の上忍が枠の外にも生きて
--   出ている枠。段・門・別の出会いの側には触れない
--
-- 追う先（oisakiOf）
-- - いちばん近い出撃メンバーの今の位置。閉じた門の壁（Mon.hedateru。向きと壁の範囲は門の配置）を挟まないメンバーを先に選ぶ
-- - 全員が閉じた門の壁の向こうなら、いちばん近いメンバーへ向かう途中の、最初の閉じた門の手前（MonMae）で待つ
--   （データの上で閉じた門を抜けない。門が開いたら追う）
--
-- 道を切られた単騎の追手（tankiKouhoOf・kireHajimeOf・tankiShirizokuKa。#334 の PM判断 2026-12-05 13:20 の dec ask a）
-- - 兵を失って単騎になった追手の将は、上忍の歩きの決まり（自分の軍を止める落石の岩を越えず、相手の軍の拠点を通り抜けない）で
--   歩く。落石の岩で道を切られ、回り道の途中の拠点が相手の軍だと、どの出撃メンバーへも行けずにその場にとどまり、生きている
--   間は枠を空けないので、次の出撃が止まる
-- - 追う相手は、歩いて行ける出撃メンバーから選ぶ（岩の向こうの近い人でなく、行ける人）。誰へも行けないまま TankiKireMachi 秒
--   続いたら退かせる（将は幻として消え、枠が空いて、次の番でまた出撃する拠点から出る）
-- - 部隊を率いる追手には使わない（部隊のデータは相手の軍の拠点の中も通るので、岩を回って来る。今までどおり）
--
-- 常に決めた数だけ出しておく（表の欄 doji。#667 の本人の依頼 2026-12-27「その間3分間、敵上忍が常時3体ずつになるように無限に
-- やってきて」）。doji を書いた表だけ、間隔でなく空きの数で判断する（書かない表は上のまま）
-- - 出ている名の無い枠（段の効果で先に出した枠 sakiDashi も）が doji より少なければ、空き 1 つごとに秒を数えて出す
--   （State の aki）。始まりの分は待たずに続けて出し、その後に空いた分は akiByo 秒の後
-- - 出す拠点は kyotenList の順（kyotenOf・tsugiKyoten。1 回目から。同じ枠の 2 回目も、枠でなく順で決まる）
-- - ichidoKiri の枠は、まだ出していない（Machi）間だけ選ぶ
-- - owari の段が済んだら出さない（owaru）
-- - 部隊を外したばかり・選べる枠が無い時は、次の刻みでもう 1 度見る（記録は増やさない）
--
-- 先に狙う相手の割り当て（neraiWariate。表の欄 nerai。#667）
-- - 出ている追手の将 1 人に、並びの中の狙える将を 1 人ずつ。前の割り当ては保ち、狙えなくなった将の追手には、まだ誰も
--   付いていない将を並びの順に付け直す。余った追手には付けない（今までどおり、いちばん近い出撃メンバーを追う）

local Characters = require("./Characters")
local Config = require("./Config")
local DanGoto = require("./DanGoto")
local Dankai = require("./Dankai")
local Gun = require("./Gun")
local Haichi = require("./Haichi")
local Mon = require("./Mon")
local PartySize = require("./PartySize")
local RemoteSchema = require("./RemoteSchema")
local Serifu = require("./Serifu")
local Stages = require("./Stages")

export type Settei = Config.OiteMugenSection

-- 枠の様子（先頭のコメント）
export type WakuJotai = "Machi" | "Aki" | "Deteiru" | "Nokori" | "Katazuke"

-- 枠。butai は部隊 ID（軍団 ID も同じ）、jonin は率いる上忍、honnin は同じ人物かを見分ける ID、namae は名のある人物の枠か
export type Waku = { butai: string, jonin: string, honnin: string, gun: Gun.Gun, namae: boolean }

-- ステージの枠の並び
export type WakuHyo = { mumei: { Waku }, namae: { Waku } }

-- 判断に渡す今の様子
export type Jokyo = {
	-- 戦闘のフェーズか（勝ち・負けが決まった後は false）
	sentoChu: boolean,
	-- 出撃する拠点が、枠の軍の拠点か
	kyotenAri: boolean,
	-- 切り替えの上忍が撃破されたか
	kirikae: boolean,
	-- 部隊 ID から引く、枠の様子（無い枠は選ばない）
	waku: { [string]: WakuJotai },
	-- 戦場に生きて出ている上忍の、同じ人物かを見分ける ID（Characters.honninOf）の集合
	ikiteru: { [string]: boolean },
	-- 出せる拠点の全部が、出撃メンバーの近くか（kyotenOf の 2 つ目。#682）。省くと false
	chikai: boolean?,
}

-- 見送った理由。KyotenNashi は拠点が枠の軍の拠点でない、Jogen は名の無い上忍が上限、Deteiru は名のある人物が全員出ている、
-- WakuNashi は選べる枠が無い、Shippai は出そうとして出せなかった（OiteMugenService が書く）、Chikai は出せる拠点の全部が出撃メンバーの近く
export type Miokuri = "KyotenNashi" | "Jogen" | "Deteiru" | "WakuNashi" | "Shippai" | "Chikai"

-- 判断の結果（どれか 1 つ）
export type Handan = {
	-- 出す枠
	dasu: Waku?,
	-- 残った兵を片付ける枠（片付けて、待ちの後にもう 1 度判断する）
	katazuke: Waku?,
	-- 部隊を外したばかりの枠を待つ（待ちの後にもう 1 度判断する）
	matsu: Waku?,
	-- 見送った理由（次の間隔へ）
	miokuri: Miokuri?,
}

-- 1回の出撃の記録
export type State = {
	-- 始まりの段が済んだか
	hajimatta: boolean,
	-- 次の判断までの秒
	nokori: number,
	-- 名のある人物の枠の、次に先に見る番号（1 から）
	junban: number,
	-- 出した回数
	kaisu: number,
	-- 最後に出した部隊 ID
	saigo: string?,
	-- 最後の判断で見送った理由（出したら nil）と、見送った回数
	miokuri: Miokuri?,
	miokuriKaisu: number,
	-- ここから下は、欄 doji・kyotenList・owari のある表だけが使う（#667）
	-- 空き 1 つごとの、次を出すまでの秒（短い順）
	aki: { number },
	-- 始まりの分を出し終えたか（後の空きは akiByo 秒待つ）
	sorotta: boolean,
	-- 終わりの段が済んだか（もう出さない）
	owatta: boolean,
	-- 次に出す拠点の、kyotenList の番号（1 から）
	kyotenBan: number,
}

export type Ten = { x: number, z: number }

local OiteMugen = {}

local function setteiOf(settei: Settei?): Settei
	return settei or Config.OiteMugen
end

function OiteMugen.new(): State
	return {
		hajimatta = false,
		nokori = 0,
		junban = 1,
		kaisu = 0,
		saigo = nil,
		miokuri = nil,
		miokuriKaisu = 0,
		aki = {},
		sorotta = false,
		owatta = false,
		kyotenBan = 1,
	}
end

-- ステージ stageId の無限の追手の表（Dankai.luau の oiteMugen）。無ければ nil
function OiteMugen.teigiOf(stageId: string?): Dankai.OiteMugen?
	local teigi = Dankai.get(stageId)
	return if teigi then teigi.oiteMugen else nil
end

-- ステージ stageId の枠の並び。表か配置が無ければ nil。配置に無い部隊と、上忍のいない部隊の枠は入れない（check が問題にする）
function OiteMugen.wakuOf(stageId: string?): WakuHyo?
	local teigi = OiteMugen.teigiOf(stageId)
	local haichi = if stageId then Haichi.get(stageId) else nil
	if not teigi or not haichi then
		return nil
	end
	local butaiOf: { [string]: Haichi.Butai } = {}
	for _, butai in haichi.butai do
		butaiOf[butai.id] = butai
	end
	local function narabiOf(ids: { string }, namae: boolean): { Waku }
		local result: { Waku } = {}
		for _, id in ids do
			local butai = butaiOf[id]
			local jonin = if butai then butai.jonin else nil
			if butai and jonin then
				table.insert(result, {
					butai = id,
					jonin = jonin,
					honnin = Characters.honninOf(jonin),
					gun = butai.gun,
					namae = namae,
				})
			end
		end
		return result
	end
	return { mumei = narabiOf(teigi.mumei, false), namae = narabiOf(teigi.namae, true) }
end

-- 枠 waku の部隊を出すときの兵数。OiteMugen 節の Heisu の、ステージ stageId の表にあればその数（敵軍の倍率と、敵将の部隊の
-- 出撃人数の倍率を掛ける。Haichi.heisuOf と同じ掛け方）、無ければ配置の兵数（Haichi.heisuOf）。どちらにも無ければ nil。
-- 表はステージ ID が先なので、別のステージの同じ部隊 ID の数は引かない
function OiteMugen.heisuOf(stageId: string, waku: Waku, partySize: number?, settei: Settei?): number?
	local hyo = setteiOf(settei).Heisu[stageId]
	local base = if hyo then hyo[waku.butai] else nil
	if base == nil then
		return Haichi.heisuOf(stageId, waku.butai, partySize)
	end
	local ninzu = if partySize and waku.gun == "Tekigun" then PartySize.joninHeisuOf(partySize) else nil
	return Haichi.shokiHeiryokuOf(stageId, waku.gun, base, ninzu)
end

-- 始まりの段が済んだ。最初の判断は間隔の後（始まりの段の効果で出る追手を最初の 1 回に数える）。もう始まっていれば何もしない
function OiteMugen.hajimeru(state: State, settei: Settei?)
	if state.hajimatta then
		return
	end
	state.hajimatta = true
	state.nokori = setteiOf(settei).Kankaku
end

-- 今の段 dan の番の間の表（欄 danGoto の行の値に替えた写し。#673。oikake は行の有る無しをそのまま写す。#682）。行の無い段・全部済んだ
-- 後は teigi そのもの
function OiteMugen.danTeigiOf(teigi: Dankai.OiteMugen, dan: string?): Dankai.OiteMugen
	local gyo = DanGoto.choudo(teigi.danGoto, dan)
	if not gyo then
		return teigi
	end
	local utsushi = table.clone(teigi)
	utsushi.nerai = gyo.nerai or teigi.nerai
	utsushi.doji = gyo.doji or teigi.doji
	utsushi.kyotenList = gyo.kyotenList or teigi.kyotenList
	utsushi.oikake = gyo.oikake
	return utsushi
end

-- 終わりの段（表の欄 owari）が済んだ。もう次を出さない（#667）
function OiteMugen.owaru(state: State)
	state.owatta = true
	table.clear(state.aki)
end

-- 次に出す拠点（#667）。kyotenList の無い表は、いつも kyoten。ある表は、前に出した拠点の次から順に見て、枠の軍の拠点
-- （jibun が true）か、誰の拠点でも出す表（dareNoKyotenDemo）なら出す。出せる拠点が無ければ nil。
-- yokeru（#682。出撃メンバーの近くの拠点なら true）を渡すと、その拠点を飛ばす。並びの出せる拠点を全部飛ばしたら kyoten から出し、それも
-- 近ければ nil と true を返す（離れるまで待つ）
function OiteMugen.kyotenOf(
	teigi: Dankai.OiteMugen,
	state: State,
	jibun: (kyoten: string) -> boolean,
	yokeru: ((kyoten: string) -> boolean)?
): (string?, boolean)
	local list = teigi.kyotenList
	local tobashita = list == nil
	for zure = 0, if list then #list - 1 else -1 do
		local id = (list :: { string })[(state.kyotenBan - 1 + zure) % #(list :: { string }) + 1]
		if teigi.dareNoKyotenDemo or jibun(id) then
			if not yokeru or not yokeru(id) then
				return id, false
			end
			tobashita = true
		end
	end
	if not tobashita then
		return nil, false
	elseif yokeru and yokeru(teigi.kyoten) then
		return nil, true
	end
	return teigi.kyoten, false
end

-- 拠点 kyoten から出せたので、次の番をその次の拠点にする（kyotenList の無い表は何もしない）
function OiteMugen.tsugiKyoten(teigi: Dankai.OiteMugen, state: State, kyoten: string)
	local list = teigi.kyotenList
	local bango = if list then table.find(list, kyoten) else nil
	if list and bango then
		state.kyotenBan = bango % #list + 1
	end
end

-- 今の出撃で来襲の知らせを出すか（dashita の後に見る）。知らせを始まりの 1 回だけにする表（raishuIkkai）は、最初の 1 回だけ
function OiteMugen.raishuKa(teigi: Dankai.OiteMugen, state: State): boolean
	return not teigi.raishuIkkai or state.kaisu <= 1
end

-- 並び narabi を hajime 番から 1 周して、最初に条件に合う枠と番号を返す
local function saishoOf(narabi: { Waku }, hajime: number, au: (Waku) -> boolean): (Waku?, number?)
	local kazu = #narabi
	for zure = 0, kazu - 1 do
		local bango = (hajime - 1 + zure) % kazu + 1
		local waku = narabi[bango]
		if au(waku) then
			return waku, bango
		end
	end
	return nil, nil
end

-- 選んだ枠の様子から、判断の結果を作る
local function handanOf(waku: Waku, jotai: WakuJotai?): Handan
	if jotai == "Machi" or jotai == "Aki" then
		return { dasu = waku }
	elseif jotai == "Nokori" then
		return { katazuke = waku }
	elseif jotai == "Katazuke" then
		return { matsu = waku }
	end
	return { miokuri = "WakuNashi" }
end

-- 部隊 butai が、段の効果でこれから出る枠か（表の sakiDashi で、まだ出ていない。効果の okure で遅れて出る間）
local function korekaraKa(teigi: Dankai.OiteMugen, butai: string, jotai: WakuJotai?): boolean
	return jotai == "Machi" and teigi.sakiDashi ~= nil and table.find(teigi.sakiDashi, butai) ~= nil
end

-- 様子 waku で、上忍が生きて出ている名の無い枠の数（段の効果でこれから出る枠も数える。先にほかの枠を出して、数を超えないように）
local function deteiruOf(teigi: Dankai.OiteMugen, hyo: WakuHyo, waku: { [string]: WakuJotai }): number
	local kazu = 0
	for _, item in hyo.mumei do
		local jotai = waku[item.butai]
		if jotai == "Deteiru" or korekaraKa(teigi, item.butai, jotai) then
			kazu += 1
		end
	end
	return kazu
end

-- 今、誰を出すか（先頭のコメントの「出撃の判断」）。記録は書き換えない
function OiteMugen.erabu(teigi: Dankai.OiteMugen, hyo: WakuHyo, state: State, jokyo: Jokyo, settei: Settei?): Handan
	if not jokyo.kyotenAri and not teigi.dareNoKyotenDemo then
		return { miokuri = "KyotenNashi" }
	end
	if jokyo.chikai then
		return { miokuri = "Chikai" }
	end
	local ichidoKiri = teigi.ichidoKiri
	-- 選べる枠（様子が分かり、上忍が出ておらず、同じ人物も出ていない。1 度だけの枠は、まだ出していない間だけ。段の効果でこれから出る
	-- 枠は選ばない）
	local function eraberu(waku: Waku): boolean
		local jotai = jokyo.waku[waku.butai]
		if korekaraKa(teigi, waku.butai, jotai) then
			return false
		end
		if ichidoKiri and jotai ~= "Machi" and table.find(ichidoKiri, waku.butai) then
			return false
		end
		return jotai ~= nil and jotai ~= "Deteiru" and not jokyo.ikiteru[waku.honnin]
	end
	if not jokyo.kirikae then
		if deteiruOf(teigi, hyo, jokyo.waku) >= (teigi.doji or setteiOf(settei).MumeiMax) then
			return { miokuri = "Jogen" }
		end
		-- 名の無い枠は順を問わないので、今すぐ出せる枠を先に選ぶ（片付けや待ちの要る枠は、ほかに出せる枠が無いときだけ）
		local waku = saishoOf(hyo.mumei, 1, function(item: Waku): boolean
			local jotai = jokyo.waku[item.butai]
			return eraberu(item) and (jotai == "Machi" or jotai == "Aki")
		end) or saishoOf(hyo.mumei, 1, eraberu)
		if not waku then
			return { miokuri = "WakuNashi" }
		end
		return handanOf(waku, jokyo.waku[waku.butai])
	end
	if #hyo.namae == 0 then
		return { miokuri = "WakuNashi" }
	end
	local waku = saishoOf(hyo.namae, state.junban, eraberu)
	if not waku then
		-- 様子の分かる枠が全部、本人か同じ人物が出ているなら「全員出ている」。様子の分からない枠だけなら「枠が無い」
		for _, item in hyo.namae do
			if jokyo.waku[item.butai] ~= nil then
				return { miokuri = "Deteiru" }
			end
		end
		return { miokuri = "WakuNashi" }
	end
	return handanOf(waku, jokyo.waku[waku.butai])
end

-- 判断の結果 handan を記録に書き、次の判断までの秒を決める。出す・見送るなら間隔（Kankaku）、片付ける・待つなら待ち
-- （AkiMachi）。出す枠は、出せた後に dashita で数える（出せなければ shippai）
local function kakikomu(state: State, handan: Handan, settei: Settei?)
	local p = setteiOf(settei)
	if handan.katazuke or handan.matsu then
		state.nokori = p.AkiMachi
		return
	end
	state.nokori = p.Kankaku
	local miokuri = handan.miokuri
	if miokuri then
		state.miokuri = miokuri
		state.miokuriKaisu += 1
	end
end

-- 欄 doji のある表の susumu（先頭のコメントの「常に決めた数だけ出しておく」）。空きの秒を dt 進め、空きの数にそろえてから、
-- 待ち終えた空きがあれば判断する。出す・片付ける時だけ結果を返す。空きを消すのは、出せた後の dashita
local function dojiSusumu(
	teigi: Dankai.OiteMugen,
	doji: number,
	hyo: WakuHyo,
	state: State,
	dt: number,
	jokyo: Jokyo,
	settei: Settei?
): Handan?
	local aki = state.aki
	for index in aki do
		aki[index] -= dt
	end
	local kazu = math.max(doji - deteiruOf(teigi, hyo, jokyo.waku), 0)
	while #aki < kazu do
		table.insert(aki, if state.sorotta then teigi.akiByo or 0 else 0)
	end
	table.sort(aki)
	while #aki > kazu do
		table.remove(aki)
	end
	if kazu == 0 then
		state.sorotta = true
		return nil
	end
	if aki[1] > 0 then
		return nil
	end
	local handan = OiteMugen.erabu(teigi, hyo, state, jokyo, settei)
	if handan.katazuke then
		aki[1] = setteiOf(settei).AkiMachi
	elseif not handan.dasu then
		state.miokuri = handan.miokuri
		return nil
	end
	return handan
end

-- dt 秒進める。始まっていて戦闘のフェーズの間だけ数え、番が来たら判断して結果を返す（来なければ nil）。
-- 始まっていない・戦闘のフェーズでない（勝ちの後）なら、数えずに nil
function OiteMugen.susumu(
	teigi: Dankai.OiteMugen,
	hyo: WakuHyo,
	state: State,
	dt: number,
	jokyo: Jokyo,
	settei: Settei?
): Handan?
	if not state.hajimatta or state.owatta or not jokyo.sentoChu then
		return nil
	end
	if teigi.doji then
		return dojiSusumu(teigi, teigi.doji, hyo, state, dt, jokyo, settei)
	end
	state.nokori -= dt
	if state.nokori > 0 then
		return nil
	end
	local handan = OiteMugen.erabu(teigi, hyo, state, jokyo, settei)
	kakikomu(state, handan, settei)
	return handan
end

-- 次の判断を待たずに、今すぐ判断する（窓口の SusumeOiteMugen）。始まっていなければ始める。戦闘のフェーズでなければ nil
-- （終わった後と、欄 doji の数がもう出ている時も nil）
function OiteMugen.imasugu(teigi: Dankai.OiteMugen, hyo: WakuHyo, state: State, jokyo: Jokyo, settei: Settei?): Handan?
	if not jokyo.sentoChu then
		return nil
	end
	state.hajimatta = true
	state.nokori = 0
	-- 欄 doji の表は、いちばん早く出る空き 1 つだけを今にする
	if state.aki[1] then
		state.aki[1] = 0
	end
	return OiteMugen.susumu(teigi, hyo, state, 0, jokyo, settei)
end

-- 枠 waku を出せた。回数と最後に出した部隊を覚え、名のある人物の枠なら次の番をその次の枠にする（交互）
function OiteMugen.dashita(hyo: WakuHyo, state: State, waku: Waku)
	state.kaisu += 1
	state.saigo = waku.butai
	state.miokuri = nil
	-- 埋まった空き（欄 doji の無い表では、いつも空）
	table.remove(state.aki, 1)
	if waku.namae then
		for bango, item in hyo.namae do
			if item.butai == waku.butai then
				state.junban = bango % #hyo.namae + 1
			end
		end
	end
end

-- 出そうとして出せなかった（戦場の様子が判断と食い違った）。見送りに数える。欄 doji の表は、待ち（AkiMachi）の後にもう 1 度見る
function OiteMugen.shippai(state: State, settei: Settei?)
	state.miokuri = "Shippai"
	state.miokuriKaisu += 1
	if state.aki[1] then
		state.aki[1] = setteiOf(settei).AkiMachi
	end
end

-- 先に狙う相手の割り当て（先頭のコメント）。oite は出ている追手の将の並び、mae は前の割り当て（追手の将 → 狙う将）、
-- nerai は先に狙わせる将の並び、neraeru はその将を今狙えるか。新しい割り当てを返す（付かない追手は入れない）
function OiteMugen.neraiWariate(
	oite: { string },
	mae: { [string]: string },
	nerai: { string },
	neraeru: (sho: string) -> boolean
): { [string]: string }
	local result: { [string]: string } = {}
	local tsuita: { [string]: boolean } = {}
	for _, id in oite do
		local sho = mae[id]
		if sho and not tsuita[sho] and table.find(nerai, sho) and neraeru(sho) then
			result[id] = sho
			tsuita[sho] = true
		end
	end
	for _, id in oite do
		if result[id] then
			continue
		end
		for _, sho in nerai do
			if not tsuita[sho] and neraeru(sho) then
				result[id] = sho
				tsuita[sho] = true
				break
			end
		end
	end
	return result
end

-- 出ている追手の枠のうち、退かせる枠（先頭のコメントの「退く」）。dashita は出した枠（部隊 ID の集合）、ikiteru は
-- 戦場に生きて出ている上忍の ID。枠の上忍が生きて出ていて、同じ人物（Characters.honninOf が同じ）の上忍が枠の外にも
-- 生きて出ている枠を、表の並びの順（名の無い枠、名のある枠）に返す
function OiteMugen.shirizokuOf(hyo: WakuHyo, dashita: { [string]: boolean }, ikiteru: { string }): { Waku }
	local wakuNoJonin: { [string]: boolean } = {}
	for _, narabi in { hyo.mumei, hyo.namae } do
		for _, waku in narabi do
			wakuNoJonin[waku.jonin] = true
		end
	end
	local iru: { [string]: boolean } = {}
	local soto: { [string]: boolean } = {}
	for _, id in ikiteru do
		iru[id] = true
		if not wakuNoJonin[id] then
			soto[Characters.honninOf(id)] = true
		end
	end
	local result: { Waku } = {}
	for _, narabi in { hyo.mumei, hyo.namae } do
		for _, waku in narabi do
			if dashita[waku.butai] and iru[waku.jonin] and soto[waku.honnin] then
				table.insert(result, waku)
			end
		end
	end
	return result
end

-- 位置 ichi の部隊が追う先（先頭のコメントの「追う先」）。members は倒れていない出撃メンバーの位置、tojitaMon は閉じている
-- 門の壁の線（Mon.sekaiOf）、monMae は門の手前で待つ位置の、壁の線からの距離。
-- メンバーがいなければ nil（今の行き先のまま）
function OiteMugen.oisakiOf(ichi: Ten, members: { Ten }, tojitaMon: { Mon.Kabe }, monMae: number): Ten?
	-- ichi から saki へ向かう途中の、最初の閉じた門（壁の線が 2 点の間にあるもののうち、ichi にいちばん近いもの）
	local function saegiruMon(saki: Ten): Mon.Kabe?
		local erabi: Mon.Kabe? = nil
		local erabiKyori = math.huge
		for _, mon in tojitaMon do
			if Mon.hedateru(mon, ichi.x, ichi.z, saki.x, saki.z) then
				local kyori = math.abs(Mon.senKaraOf(mon, ichi.x, ichi.z))
				if kyori < erabiKyori then
					erabi, erabiKyori = mon, kyori
				end
			end
		end
		return erabi
	end
	local chikai: Ten? = nil
	local chikaiKyori = math.huge
	local todoku: Ten? = nil
	local todokuKyori = math.huge
	for _, member in members do
		local dx, dz = member.x - ichi.x, member.z - ichi.z
		local kyori = dx * dx + dz * dz
		if kyori < chikaiKyori then
			chikai, chikaiKyori = member, kyori
		end
		if kyori < todokuKyori and not saegiruMon(member) then
			todoku, todokuKyori = member, kyori
		end
	end
	if todoku then
		return { x = todoku.x, z = todoku.z }
	end
	if not chikai then
		return nil
	end
	local mon = saegiruMon(chikai)
	if not mon then
		return { x = chikai.x, z = chikai.z }
	end
	local x, z = Mon.temaeOf(mon, ichi.x, ichi.z, monMae)
	return { x = x, z = z }
end

-- 単騎の追手が追う相手の候補と、道を切られたか（先頭のコメントの「道を切られた単騎の追手」）。members は倒れていない
-- 出撃メンバーの位置、todoku は同じ並びで、その人へ上忍の歩きの決まりで歩いて行けるか（MichiShohekiService.tsujiru。
-- 落石の岩が無ければ全員 true）。行ける人がいれば、その人たちだけを候補にする。メンバーがいるのに誰へも行けなければ、
-- 候補は全員のまま（今までの追う先）で、切られた（true）。メンバーがいなければ切られていない
function OiteMugen.tankiKouhoOf(members: { Ten }, todoku: { boolean }): ({ Ten }, boolean)
	local kouho: { Ten } = {}
	for index, member in members do
		if todoku[index] then
			table.insert(kouho, member)
		end
	end
	if #kouho > 0 then
		return kouho, false
	end
	return members, #members > 0
end

-- 単騎の追手が道を切られ始めた時刻。切られていなければ nil、切られていれば前の時刻 mae（無ければ今 now）
function OiteMugen.kireHajimeOf(mae: number?, kireta: boolean, now: number): number?
	if not kireta then
		return nil
	end
	return mae or now
end

-- 道を切られた単騎の追手を退かせるか。切られ始めた時刻 hajime（切られていなければ nil）から machi 秒（OiteMugen 節の
-- TankiKireMachi）以上、切られたままなら true
function OiteMugen.tankiShirizokuKa(hajime: number?, now: number, machi: number): boolean
	return hajime ~= nil and now - hajime >= machi
end

-- 追う先を書き直すか。前に書いた先 mae が無いか、新しい先 saki が mae から naoshi 以上離れていれば true
function OiteMugen.naosuKa(mae: Ten?, saki: Ten, naoshi: number): boolean
	if not mae then
		return true
	end
	local dx, dz = saki.x - mae.x, saki.z - mae.z
	return dx * dx + dz * dz >= naoshi * naoshi
end

-- 見送った理由の、窓口に出す文
local MIOKURI_BUN: { [Miokuri]: string } = {
	KyotenNashi = "出撃する拠点が枠の軍の拠点でない",
	Jogen = "名の無い上忍が同時に出る数の上限",
	Deteiru = "名のある人物が全員、戦場に出ている",
	WakuNashi = "選べる枠が無い",
	Shippai = "出そうとして出せなかった",
	Chikai = "出撃する拠点の全部が、出撃メンバーの近く",
}

function OiteMugen.miokuriBun(miokuri: Miokuri?): string?
	return if miokuri then MIOKURI_BUN[miokuri] else nil
end

-- 敵の将を常に決めた数だけ出しておく欄（#667）の誤りを problems に足す。haichi はそのステージの配置
local function dojiKensa(problems: { string }, stageId: string, teigi: Dankai.OiteMugen, haichi: Haichi.Haichi)
	local function dame(bun: string)
		table.insert(problems, `{stageId} の無限の追手の{bun}`)
	end
	local doji, akiByo = teigi.doji, teigi.akiByo
	local ichidoKiri, sakiDashi = teigi.ichidoKiri or {}, teigi.sakiDashi or {}
	if doji then
		if doji < 1 or doji ~= math.floor(doji) then
			dame("同時に出す数（doji）は 1 以上の整数にする")
		end
		if not akiByo or akiByo < 0 then
			dame("空いてから次を出すまでの秒（akiByo）は、doji と一緒に 0 以上で書く")
		end
		if teigi.kirikae then
			dame("doji と切り替えの上忍（kirikae）は一緒に書かない")
		end
		-- 1 度だけの枠が済んだ後も、繰り返す枠だけで数がそろう（段ごとの数のいちばん多い段でも。#673）
		local ooi = doji
		for _, gyo in teigi.danGoto or {} do
			local danDoji = gyo.doji or doji
			if danDoji < 1 or danDoji ~= math.floor(danDoji) then
				dame("段ごとの同時に出す数（danGoto の doji）は 1 以上の整数にする")
			end
			ooi = math.max(ooi, danDoji)
		end
		if #teigi.mumei - #ichidoKiri < ooi then
			dame(`名の無い枠のうち繰り返し出せる枠が、同時に出す数 {ooi} より少ない`)
		end
	elseif akiByo or #ichidoKiri > 0 or #sakiDashi > 0 then
		dame("欄 akiByo・ichidoKiri・sakiDashi は、doji と一緒に書く")
	end
	-- 段の番号と、待つ部隊を出す段
	local bangoOf: { [string]: number } = {}
	local dasuDan: { [string]: number } = {}
	for bango, dan in Dankai.definitions[stageId].dan do
		bangoOf[dan.id] = bango
		for _, koka in dan.koka or {} do
			for _, id in if koka.shurui == "Shutsugen" then koka.butai or {} else {} do
				dasuDan[id] = bango
			end
		end
	end
	local hajime = bangoOf[teigi.hajime] or 0
	if teigi.owari and (bangoOf[teigi.owari] or 0) <= hajime then
		dame(`終わりの段 {teigi.owari} が、始まりの段より後に無い`)
	end
	local machi: { [string]: boolean } = {}
	local mikata: { [string]: boolean } = {}
	for _, butai in haichi.butai do
		machi[butai.id] = butai.machi == true
		if butai.gun == "Mikatagun" and butai.jonin then
			mikata[butai.jonin] = true
		end
	end
	for _, id in ichidoKiri do
		if not table.find(teigi.mumei, id) or not machi[id] then
			dame(`1 度だけ出す枠 {id} は、名の無い枠の待つ部隊でない`)
		end
	end
	for _, id in sakiDashi do
		if not table.find(teigi.mumei, id) then
			dame(`先に出す枠 {id} が名の無い枠に無い`)
		elseif not dasuDan[id] or dasuDan[id] > hajime then
			dame(`先に出す枠 {id} を、始まりの段までの効果 Shutsugen で出していない`)
		end
	end
	local kyotenAru: { [string]: boolean } = {}
	for _, kyoten in haichi.kyoten do
		kyotenAru[kyoten.id] = true
	end
	local function kyotenListKensa(kyotenList: { string }?)
		if kyotenList and #kyotenList == 0 then
			dame("出撃する拠点の並び（kyotenList）が空")
		end
		for _, id in kyotenList or {} do
			if not kyotenAru[id] then
				dame(`出撃する拠点 {id} が配置に無い`)
			end
		end
	end
	kyotenListKensa(teigi.kyotenList)
	local tsukiKyoten = teigi.tsukiKyoten
	if tsukiKyoten and not kyotenAru[tsukiKyoten] then
		dame(`着くまで戦わない拠点（tsukiKyoten）{tsukiKyoten} が配置に無い`)
	end
	-- 先に狙わせる将は、味方軍の部隊の上忍か首領（本人の ID）
	local stage = Stages.get(stageId)
	if stage then
		mikata[stage.shuryo.mikatagun] = true
	end
	local function neraiKensa(nerai: { string }?)
		local mita: { [string]: boolean } = {}
		for _, id in nerai or {} do
			if not mikata[id] or mita[id] then
				dame(`先に狙わせる将 {id} が、味方軍の部隊の上忍か首領に無いか、2 つある`)
			end
			mita[id] = true
		end
	end
	neraiKensa(teigi.nerai)
	-- 段ごとの差し替え（#673）は、同じステージの段だけ。出す数は、いつも決めた数だけ出しておく表（doji）でだけ替えられる
	for danId, gyo in teigi.danGoto or {} do
		if not bangoOf[danId] then
			dame(`段ごとの差し替え（danGoto）の段 {danId} が段の表に無い`)
		end
		if gyo.doji and not doji then
			dame(`段 {danId} の同時に出す数は、ふだんの数（doji）と一緒に書く`)
		end
		neraiKensa(gyo.nerai)
		kyotenListKensa(gyo.kyotenList)
	end
end

-- 逃げる道（段の表の oikakeMichi。#682）の誤りを problems に足す。追手と強敵の行の oikake の、どちらかがあれば要る
local function oikakeKensa(problems: { string }, stageId: string, teigi: Dankai.Teigi, haichi: Haichi.Haichi?)
	local iru = false
	for _, gyo in if teigi.oiteMugen then teigi.oiteMugen.danGoto or {} else {} do
		iru = iru or gyo.oikake == true
	end
	for _, kyoteki in teigi.kyoteki or {} do
		for _, gyo in kyoteki.ou or {} do
			iru = iru or gyo.oikake == true
		end
	end
	if teigi.oiteMugen and teigi.oiteMugen.oikake then
		table.insert(
			problems,
			`{stageId} の無限の追手の oikake は、段ごとの行（danGoto）にだけ書く`
		)
	end
	local michi = teigi.oikakeMichi
	if not michi then
		if iru then
			table.insert(
				problems,
				`{stageId} は oikake の行があるのに、逃げる道（oikakeMichi）が無い`
			)
		end
		return
	end
	if #michi < 2 then
		table.insert(problems, `{stageId} の逃げる道（oikakeMichi）の拠点は 2 つ以上にする`)
	end
	for index = 2, #michi do
		local a, b = michi[index - 1], michi[index]
		local aru = false
		for _, tsunagari in if haichi then haichi.tsunagari else {} do
			aru = aru
				or (tsunagari.kyotenA == a and tsunagari.kyotenB == b)
				or (tsunagari.kyotenA == b and tsunagari.kyotenB == a)
		end
		if not aru then
			table.insert(
				problems,
				`{stageId} の逃げる道（oikakeMichi）の {a} と {b} が、配置のつながりに無い`
			)
		end
	end
end

-- 表（Dankai.luau の oiteMugen）と数値の誤りを日本語の文で返す
function OiteMugen.check(settei: Settei?): { string }
	local p = setteiOf(settei)
	local problems: { string } = {}
	if p.Kankaku <= 0 or p.AkiMachi <= 0 or p.AkiMachi >= p.Kankaku then
		table.insert(problems, "出撃の間隔は正の数で、待ち（AkiMachi）はそれより短い正の数")
	end
	if p.MumeiMax < 1 or p.MumeiMax ~= math.floor(p.MumeiMax) then
		table.insert(problems, "名の無い上忍が同時に出る数の上限は 1 以上の整数")
	end
	if p.OiKankaku <= 0 or p.OiNaoshi < 0 or p.MonMae <= 0 then
		table.insert(
			problems,
			"追う先を見直す間隔と門の手前の距離は正の数、書き直す距離は 0 以上"
		)
	end
	if p.TankiKireMachi < 0 then
		table.insert(problems, "道を切られた単騎の追手を退かせるまでの秒は 0 以上")
	end
	if p.OiModori <= 0 or p.OiHanare <= p.OiModori or p.KadoHanare <= 0 or p.DeruHanare < 0 then
		table.insert(
			problems,
			"道をたどる追手の、詰める距離（OiModori）は正の数で、離れる距離（OiHanare）はそれより長く、出す拠点の離れは 0 以上"
		)
	end
	local stageIds = {}
	for stageId in Dankai.definitions do
		table.insert(stageIds, stageId)
	end
	table.sort(stageIds)
	-- ステージ ID → そのステージの枠の部隊 ID（表のあるステージだけ）
	local tsukatta: { [string]: { [string]: boolean } } = {}
	for _, stageId in stageIds do
		oikakeKensa(problems, stageId, Dankai.definitions[stageId], Haichi.get(stageId))
		local teigi = Dankai.definitions[stageId].oiteMugen
		if not teigi then
			continue
		end
		local waku: { [string]: boolean } = {}
		tsukatta[stageId] = waku
		local haichi = Haichi.get(stageId)
		if not haichi then
			table.insert(problems, `{stageId} の配置の構成が無い`)
			continue
		end
		local kyotenGun: Gun.Gun? = nil
		for _, kyoten in haichi.kyoten do
			if kyoten.id == teigi.kyoten then
				kyotenGun = kyoten.gun
			end
		end
		if not kyotenGun then
			table.insert(problems, `{stageId} の無限の追手の拠点 {teigi.kyoten} が配置に無い`)
		end
		if not Dankai.danOf(stageId, teigi.hajime) then
			table.insert(problems, `{stageId} の無限の追手の始まりの段 {teigi.hajime} が無い`)
		end
		local butaiOf: { [string]: Haichi.Butai } = {}
		local joninAru: { [string]: boolean } = {}
		for _, butai in haichi.butai do
			butaiOf[butai.id] = butai
			if butai.jonin then
				joninAru[butai.jonin] = true
			end
		end
		local kirikae = teigi.kirikae
		if kirikae and not joninAru[kirikae] then
			table.insert(
				problems,
				`{stageId} の無限の追手の切り替えの上忍 {kirikae} が配置の部隊の上忍に無い`
			)
		end
		-- 名のある枠は、切り替えの上忍（kirikae）のある表だけ（省いた表では出番が無い。#667）
		if #teigi.mumei == 0 or (#teigi.namae == 0) ~= (kirikae == nil) then
			table.insert(
				problems,
				`{stageId} の無限の追手の枠が無いか、名のある枠と切り替えの上忍の片方だけがある`
			)
		end
		dojiKensa(problems, stageId, teigi, haichi)
		if teigi.tsuyosa and not Config.Stats.TsuyosaKumi[teigi.tsuyosa] then
			table.insert(
				problems,
				`{stageId} の無限の追手の強さの組 {teigi.tsuyosa} が Config.Stats.TsuyosaKumi に無い`
			)
		end
		if not teigi.doji and #teigi.mumei < p.MumeiMax then
			table.insert(
				problems,
				`{stageId} の無限の追手の名の無い枠が、同時に出る数の上限 {p.MumeiMax} より少ない`
			)
		end
		local mita: { [string]: boolean } = {}
		for _, narabi in { teigi.mumei, teigi.namae } do
			for _, id in narabi do
				local butai = butaiOf[id]
				if mita[id] then
					table.insert(problems, `{stageId} の無限の追手の枠 {id} が 2 つある`)
				end
				mita[id] = true
				waku[id] = true
				if not butai or not butai.jonin then
					table.insert(
						problems,
						`{stageId} の無限の追手の枠 {id} は、上忍の率いる配置の部隊でない`
					)
					continue
				end
				if butai.jonin == kirikae then
					table.insert(
						problems,
						`{stageId} の無限の追手の枠 {id} の上忍が、切り替えの上忍と同じ`
					)
				end
				-- 出撃する拠点は、開始時に枠の軍の拠点（既定は、枠の軍の拠点である間だけ出す）
				if kyotenGun and butai.gun ~= kyotenGun then
					table.insert(
						problems,
						`{stageId} の無限の追手の枠 {id} の軍が、出撃する拠点 {teigi.kyoten} の開始時の軍と違う`
					)
				end
				local item: Waku = {
					butai = id,
					jonin = butai.jonin,
					honnin = Characters.honninOf(butai.jonin),
					gun = butai.gun,
					namae = false,
				}
				local heisu = OiteMugen.heisuOf(stageId, item, nil, p)
				if not heisu or heisu <= 0 then
					table.insert(problems, `{stageId} の無限の追手の枠 {id} の兵数が無い`)
				end
			end
		end
		local serifu = teigi.serifu
		if serifu then
			if not Serifu.textOf(serifu.id) then
				table.insert(problems, `{stageId} の無限の追手の台詞 {serifu.id} の文が無い`)
			end
			if not Characters.get(serifu.speaker) then
				table.insert(
					problems,
					`{stageId} の無限の追手の台詞の話者 {serifu.speaker} はキャラクターの定義表に無い`
				)
			end
			if not table.find(RemoteSchema.hyojo, serifu.hyojo) then
				table.insert(
					problems,
					`{stageId} の無限の追手の台詞の表情 {tostring(serifu.hyojo)} は無い`
				)
			end
			-- ステージで黙らせる人物（Stages.luau の mugon）が話者なら、台本が書いた一言（Serifu.mugonGaIeru）だけ
			if Stages.mugonKa(stageId, serifu.speaker) and not Serifu.mugonGaIeru(serifu.id) then
				table.insert(
					problems,
					`{stageId} の無限の追手の台詞 {serifu.id} は、黙らせる人物 {serifu.speaker} の台本の一言でない`
				)
			end
		end
	end
	-- 兵数の表（OiteMugen 節の Heisu）は、無限の追手の表を持つステージの、そのステージの枠の部隊だけ
	local heisuStageIds = {}
	for stageId in p.Heisu do
		table.insert(heisuStageIds, stageId)
	end
	table.sort(heisuStageIds)
	for _, stageId in heisuStageIds do
		local waku = tsukatta[stageId]
		if not waku then
			table.insert(
				problems,
				`OiteMugen 節の Heisu のステージ {stageId} は、無限の追手の表（Dankai.luau の oiteMugen）を持たない`
			)
			continue
		end
		local heisuIds = {}
		for id in p.Heisu[stageId] do
			table.insert(heisuIds, id)
		end
		table.sort(heisuIds)
		for _, id in heisuIds do
			if not waku[id] then
				table.insert(
					problems,
					`OiteMugen 節の Heisu の {stageId} の部隊 {id} は、そのステージの枠でない`
				)
			end
		end
	end
	return problems
end

return OiteMugen
