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
-- - いちばん近い出撃メンバーの今の位置。閉じた門の壁（区画を東西に端から端まで仕切る）を挟まないメンバーを先に選ぶ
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

local Characters = require("./Characters")
local Config = require("./Config")
local Dankai = require("./Dankai")
local Gun = require("./Gun")
local Haichi = require("./Haichi")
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
}

-- 見送った理由。KyotenNashi は拠点が枠の軍の拠点でない、Jogen は名の無い上忍が上限、Deteiru は名のある人物が全員出ている、
-- WakuNashi は選べる枠が無い、Shippai は出そうとして出せなかった（OiteMugenService が書く）
export type Miokuri = "KyotenNashi" | "Jogen" | "Deteiru" | "WakuNashi" | "Shippai"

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
}

export type Ten = { x: number, z: number }

local OiteMugen = {}

local function setteiOf(settei: Settei?): Settei
	return settei or Config.OiteMugen
end

function OiteMugen.new(): State
	return { hajimatta = false, nokori = 0, junban = 1, kaisu = 0, saigo = nil, miokuri = nil, miokuriKaisu = 0 }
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

-- 今、誰を出すか（先頭のコメントの「出撃の判断」）。記録は書き換えない
function OiteMugen.erabu(teigi: Dankai.OiteMugen, hyo: WakuHyo, state: State, jokyo: Jokyo, settei: Settei?): Handan
	if not jokyo.kyotenAri and not teigi.dareNoKyotenDemo then
		return { miokuri = "KyotenNashi" }
	end
	-- 選べる枠（様子が分かり、上忍が出ておらず、同じ人物も出ていない）
	local function eraberu(waku: Waku): boolean
		local jotai = jokyo.waku[waku.butai]
		return jotai ~= nil and jotai ~= "Deteiru" and not jokyo.ikiteru[waku.honnin]
	end
	if not jokyo.kirikae then
		local deteiru = 0
		for _, waku in hyo.mumei do
			if jokyo.waku[waku.butai] == "Deteiru" then
				deteiru += 1
			end
		end
		if deteiru >= setteiOf(settei).MumeiMax then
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
	if not state.hajimatta or not jokyo.sentoChu then
		return nil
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
function OiteMugen.imasugu(teigi: Dankai.OiteMugen, hyo: WakuHyo, state: State, jokyo: Jokyo, settei: Settei?): Handan?
	if not jokyo.sentoChu then
		return nil
	end
	state.hajimatta = true
	state.nokori = 0
	return OiteMugen.susumu(teigi, hyo, state, 0, jokyo, settei)
end

-- 枠 waku を出せた。回数と最後に出した部隊を覚え、名のある人物の枠なら次の番をその次の枠にする（交互）
function OiteMugen.dashita(hyo: WakuHyo, state: State, waku: Waku)
	state.kaisu += 1
	state.saigo = waku.butai
	state.miokuri = nil
	if waku.namae then
		for bango, item in hyo.namae do
			if item.butai == waku.butai then
				state.junban = bango % #hyo.namae + 1
			end
		end
	end
end

-- 出そうとして出せなかった（戦場の様子が判断と食い違った）。見送りに数える
function OiteMugen.shippai(state: State)
	state.miokuri = "Shippai"
	state.miokuriKaisu += 1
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
-- 門の口の中心（壁は z の線で区画を東西に仕切る）、monMae は門の手前で待つ位置の、壁の線からの距離。
-- メンバーがいなければ nil（今の行き先のまま）
function OiteMugen.oisakiOf(ichi: Ten, members: { Ten }, tojitaMon: { Ten }, monMae: number): Ten?
	-- ichi から saki へ向かう途中の、最初の閉じた門（壁の線が 2 点の間にあるもののうち、ichi にいちばん近いもの）
	local function saegiruMon(saki: Ten): Ten?
		local erabi: Ten? = nil
		for _, mon in tojitaMon do
			if (mon.z - ichi.z) * (mon.z - saki.z) < 0 then
				if not erabi or math.abs(mon.z - ichi.z) < math.abs(erabi.z - ichi.z) then
					erabi = mon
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
	return { x = mon.x, z = mon.z + (if ichi.z > mon.z then monMae else -monMae) }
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
}

function OiteMugen.miokuriBun(miokuri: Miokuri?): string?
	return if miokuri then MIOKURI_BUN[miokuri] else nil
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
	local stageIds = {}
	for stageId in Dankai.definitions do
		table.insert(stageIds, stageId)
	end
	table.sort(stageIds)
	-- ステージ ID → そのステージの枠の部隊 ID（表のあるステージだけ）
	local tsukatta: { [string]: { [string]: boolean } } = {}
	for _, stageId in stageIds do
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
		if not joninAru[teigi.kirikae] then
			table.insert(
				problems,
				`{stageId} の無限の追手の切り替えの上忍 {teigi.kirikae} が配置の部隊の上忍に無い`
			)
		end
		if #teigi.mumei == 0 or #teigi.namae == 0 then
			table.insert(problems, `{stageId} の無限の追手の枠が無い`)
		end
		if teigi.tsuyosa and not Config.Stats.TsuyosaKumi[teigi.tsuyosa] then
			table.insert(
				problems,
				`{stageId} の無限の追手の強さの組 {teigi.tsuyosa} が Config.Stats.TsuyosaKumi に無い`
			)
		end
		if #teigi.mumei < p.MumeiMax then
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
				if butai.jonin == teigi.kirikae then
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
