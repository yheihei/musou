--!strict
-- 無限の追手（#212。本人の依頼 2026-11-29「伊賀2、もう少し敵に追われる感じを出したい。1分間に一回左側の敵拠点から、追手の
-- 上忍が無限にわいて来る。1人目の岩爺が倒された後は、1分間に1回咲耶、こはくのどれかが左側の敵拠点から無限に来るように
-- したい。重複出撃はなし。出撃のときにこはくのセリフで…」）を戦場につなぐ。表は ReplicatedStorage.Shared.Dankai の
-- oiteMugen、判断は Shared.OiteMugen、数値は Config.luau の OiteMugen 節。ステージ ID では分けない（表のあるステージで動く）。
-- 敵の将は「イベント以外で再出撃しない」（Stages.luau の tekiSaikiNashi）ので、その例外のイベント。
--
-- - 表のあるステージへ出撃したら（StageService.started）記録を作り、ロビーへ戻ったら手放す
-- - 始まりの段が済んだら（DankaiService.sunda）数え始め、戦闘のフェーズの間、間隔ごとに 1 回判断する（OiteMugen.susumu）
-- - 出す枠の部隊を、出撃する拠点に出す
--   - まだ出していない待つ部隊は、段の効果 Shutsugen と同じ順（ButaiService.dasuMachi → GundanService.dasuMachi →
--     JoninService.tochaku）
--   - 上忍が倒された枠は、同じ部隊 ID・同じ上忍で出し直す（GundanService.dashinaosu で帳簿を健在へ戻し、同じ兵数の部隊を
--     作り、JoninService.saiki と setButai で上忍を体力いっぱいで戻して率いさせる。再起の仕組みをそのまま使うので、上忍の
--     個体は今までどおり出る）
--   - どちらも、表に強さの組（tsuyosa。#232 の本人の依頼 2026-12-01「敵追手のキャラは1.5倍強くして」）があれば、出す上忍に
--     その組を渡す（最初の出会いの咲耶・狐白を出し直した回だけ、追手の組になる。組は置き換えるので重ならない）
--   - どちらも、軍団に「上忍が撃破されたら残った兵が敗走する」印を付ける（GundanService.setGekihaHaiso）。倒すと軍団が
--     その場で退場して「〜を撃破！」が出て、枠が空く
-- - 上忍が倒れて兵だけ残った枠（最初の出会いの咲耶・狐白の残兵）は、番が来たら先に片付け（GundanService.haisoSaseru。
--   残りは敗走の損耗。兵が尽きた扱いで「〜を撃破！」が出る）、待ち（AkiMachi）の後に出し直す。外した判断の中では作り直さない
--   （外した部隊の下忍の個体が消える前に、同じ部隊 ID を使い直さない）
-- - 出した枠の部隊は、上忍が生きている間、いちばん近い出撃メンバーの今の位置へ向かわせる（HoshinService.overridePosition。
--   見直すのは OiKankaku ごと。道の障壁を置いている間は ButaiService が道筋を通す。落とされた落石の岩にかかる道筋は、
--   岩を除いた迂回路に替えさせる。#334）。閉じた門の向こうのメンバーへは、
--   門の手前で待つ（OiteMugen.oisakiOf）。上忍の個体は、部隊の位置の周りで近くのプレイヤーを狙う今までの動きのまま
--   （JoninKotaiService は変えていない）
-- - 兵を失って単騎になった上忍（部隊は兵が 0 になると消える）にも、同じ先を追わせる（OiteMugen 節の TankiOu）。秘計の挑発と
--   同じく、上忍の目的地を差し替える（JoninService.overrideMokutekichi。個体が出ていれば個体が、出ていなければデータが
--   歩く）。追わせないと、今までの単騎の判断で味方軍の拠点へ離れ、生きている間は枠を空けないので次の出撃が止まる。
--   プレイヤーの挑発が掛かっている間は挑発の先が効き、解けたら追う先を書き直す。ミニマップの理由は「挑発」と出る
-- - 単騎の上忍は、上忍の歩きの決まり（自分の軍を止める落石の岩を越えず、相手の軍の拠点を通り抜けない。JoninService は
--   変えていない）で歩くので、追う相手は歩いて行ける出撃メンバーから選ぶ（MichiShohekiService.tsujiru。岩が無ければ全員）。
--   落石の岩で道を切られて誰へも行けない（回り道の途中の拠点が相手の軍）まま TankiKireMachi 秒続いたら、とどまらせずに
--   退かせる（#334 の PM判断 2026-12-05 13:20 の dec ask a。OiteMugen.tankiKouhoOf・kireHajimeOf・tankiShirizokuKa）。
--   退かせ方は下の「同じ人物の別の出会い」と同じ（将は幻として消し、枠が待ち（AkiMachi）の後に空いて、次の番でまた出る。
--   記録は TankiShirizoku の後に Shirizoku）。部隊を率いる追手は、今までどおり岩を回る（道筋は ButaiService）
-- - 名のある人物の枠が出た時に、表の台詞を出撃メンバーへ 1 本送る（SerifuService.play。狐白の一言）
-- - 枠を出すたびに（名の無い上忍の枠も）、来襲の知らせを出撃メンバーへ送る（#330。GundanService.raishuAizu。画面は
--   「{出撃する拠点の名前}から増援が来襲！」と悪報の太鼓。文は Shared.RaishuNotice）。台詞を送った回は、その台詞の ID を
--   添えて台詞の後に出させる
-- - 追手が生きている間に、同じ人物の別の出会い（七の砦の 2 度目の咲耶・狐白）が出たら、追手の側を退かせる（#212 の
--   PM判断 2026-12-01 09:10 の ask 1「同じ人物が同時に 2 人いない」。OiteMugen.shirizokuOf。判断の間隔 TICK ごとに見る）。
--   将は幻として消し（JoninService.kesu。撃破の札・歓声・撃破数は出ない）、兵は敗走して、枠が空く。別の出会いが倒された
--   後の番で、同じ枠をまた出し直せる（JoninService.saiki が消えた印を外す）
-- - 段・門・勝ちの条件・砦の兵・付いてくる人物は変えない
--
-- 敵の将を常に決めた数だけ出しておく（表の欄 doji ほか。#667 の本人の依頼 2026-12-27）。欄を書いた表だけ
-- - 空きの数え方は OiteMugen.luau（始まりは続けて、後の空きは akiByo 秒の後）
-- - 出す拠点は kyotenList の順。待つ部隊の 1 回目も、配置の拠点でなくその拠点に出す（ButaiService.dasuMachi に位置を渡す）
-- - 段の効果で先に出した枠（sakiDashi）は、始まった時に生きていれば、枠から出した隊と同じに扱う（追わせる・倒されたら残った
--   兵が敗走する）
-- - 先に狙わせる将の並び（nerai。本人の ID で書き、代わりの上忍へ読み替える）があれば、出ている追手の将に 1 人ずつ割り当てる
--   （OiteMugen.neraiWariate。OiKankaku ごとと、出した時に見直す）。割り当てた追手は、体の戦いでその将を先に狙い
--   （JoninService.setNeraiSho。#651 の伏兵の頭と同じ決まり。プレイヤーに斬られたら、しばらくそちらを向く）、部隊も単騎の将も
--   その将の今の位置へ向かう。将の体が出ていない間は、近くまで行くだけ
-- - 終わりの段（owari）が済んだら次を出さず、残った追手は割り当てを外して、いちばん近い出撃メンバーを追う
-- - 拠点への直行（欄 tsukiKyoten。#673 の本人の依頼 2026-12-27）: 出した隊の将は、その拠点の範囲に 1 度入るまで、途中で戦わず・
--   止まらずに来る（ChokkoService）。その間は追う先を書かず、入ったら上の追い方になる。出し直すたびに直行し直す。終わりの段の後も、
--   着いていない隊は着くまで直行する
-- - 段ごとの差し替え（欄 danGoto。#673）: 段の番が替わるたびに、今の段の行の値（nerai・doji・kyotenList）に替え（OiteMugen.danTeigiOf）、
--   割り当てと追う先をすぐ書き直す。doji が減っても今いる将は残り、倒された後に出し足さないだけ
-- - 道をたどって追い続ける（danGoto の行の oikake。#682 の本人の依頼 2026-12-27「引き続き追ってきて。なんか追ってくるのが遅かった」）:
--   その段の間、出ている追手の全員が、逃げる道（段の表の oikakeMichi）をたどって相手を追う（ChokkoService.oikakeru。TICK ごとに決め直す）。
--   新しく出した隊も tsukiKyoten へは寄らない。出撃メンバーの近く（DeruHanare）の拠点からは出さない。行の無い段になったら、直行を今の所で
--   終えて上の追い方へ戻る
--
-- 窓口
-- - HajimeOiteMugen・OwariOiteMugen で、段を待たずに始める・終わらせる
-- - DumpOiteMugen で、次の判断までの秒・出した回数・最後に出した部隊・見送った理由・枠ごとの様子と追う先・記録を JSON で返す
-- - SusumeOiteMugen で、待たずに今すぐ判断する（出す・片付ける・待つ・見送るのどれかを起こして、その結果を返す）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local KawariJonin = require(ReplicatedStorage.Shared.KawariJonin)
local Mon = require(ReplicatedStorage.Shared.Mon)
local OiteMugen = require(ReplicatedStorage.Shared.OiteMugen)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local ButaiService = require(script.Parent.ButaiService)
local ChokkoService = require(script.Parent.ChokkoService)
local DankaiService = require(script.Parent.DankaiService)
local GundanService = require(script.Parent.GundanService)
local HoshinService = require(script.Parent.HoshinService)
local JoninService = require(script.Parent.JoninService)
local KukakuService = require(script.Parent.KukakuService)
local KyotenService = require(script.Parent.KyotenService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local MonService = require(script.Parent.MonService)
local SerifuService = require(script.Parent.SerifuService)
local StageService = require(script.Parent.StageService)

local OiteMugenService = {}

-- 判断を進める間隔（秒。間隔は実際にたった秒で数える）
local TICK = 0.5
-- 窓口に残す記録の件数（新しいものを残す。3 体が 300 秒出続ける分が入る数。#673）
local KIROKU_MAX = 240

-- この出撃の記録
type Shutsugeki = {
	stageId: string,
	partySize: number,
	-- 今の値（段ごとの差し替え danGoto を当てた表。#673）と、書いたままの表 moto・差し替えを引いた段 dan（全部済んだら nil）
	teigi: Dankai.OiteMugen,
	moto: Dankai.OiteMugen,
	dan: string?,
	-- この出撃の代わりの上忍（本人の ID → 代わり。段ごとの nerai を読み替える）
	kawari: KawariJonin.Hyo,
	hyo: OiteMugen.WakuHyo,
	state: OiteMugen.State,
	hajime: number,
	-- 出して、上忍が生きている枠（部隊 ID）。追わせる
	dashita: { [string]: boolean },
	-- 部隊 ID から引く、部隊を外した時刻（os.clock。上忍の撃破で敗走した・片付けた）
	hazushita: { [string]: number },
	-- 片付けても空かなかった枠（部隊 ID。帳簿と戦場が食い違っている。選ばない）
	fumei: { [string]: boolean },
	-- 上忍 ID から引く、単騎で追わせている上忍の追う先（OiKankaku ごとに書き直す。差し替えた目的地の関数が読む）
	tankiSaki: { [string]: OiteMugen.Ten },
	-- 上忍 ID から引く、単騎で追わせるために差し替えた目的地の関数（外す時に、ほかの差し替えを外さないために見る）
	tankiMokutekichi: { [string]: () -> OiteMugen.Ten? },
	-- 上忍 ID から引く、単騎の上忍が道を切られ始めた時刻（os.clock。どの出撃メンバーへも歩いて行けない間だけ。#334）
	tankiKireta: { [string]: number? },
	-- 出し直した数（出す位置をずらすのに使う）
	naoshi: number,
	-- 追う先を次に見直すまでの秒
	oiNokori: number,
	-- 先に狙わせる将の並び（表の nerai を代わりの上忍へ読み替えたもの。終わったら空にする。#667）
	nerai: { string },
	-- 追手の上忍 ID から引く、割り当てた狙う将
	neraiOf: { [string]: string },
	-- 部隊 ID から引く、出した時刻（os.clock。追う先の近くへ着いたら外し、かかった秒を記録に残す）
	dashitaAt: { [string]: number },
	kiroku: { { at: number, dekigoto: string, id: string } },
}

-- 表のあるステージに出撃している間の記録。無いステージとロビーでは nil
local current: Shutsugeki? = nil

local function nokosu(c: Shutsugeki, dekigoto: string, id: string)
	table.insert(c.kiroku, { at = math.round((os.clock() - c.hajime) * 10) / 10, dekigoto = dekigoto, id = id })
	while #c.kiroku > KIROKU_MAX do
		table.remove(c.kiroku, 1)
	end
end

-- 枠の全部（名の無い枠、名のある枠の順）
local function wakuList(c: Shutsugeki): { OiteMugen.Waku }
	local result = table.clone(c.hyo.mumei)
	for _, waku in c.hyo.namae do
		table.insert(result, waku)
	end
	return result
end

-- 枠の今の様子（OiteMugen.luau の WakuJotai）。分からなければ nil（選ばない）
local function wakuJotaiOf(c: Shutsugeki, waku: OiteMugen.Waku): OiteMugen.WakuJotai?
	if JoninService.isTochakuMachi(waku.jonin) then
		return "Machi"
	end
	local jonin = JoninService.get(waku.jonin)
	if not jonin or c.fumei[waku.butai] then
		return nil
	end
	if not Jonin.isDefeated(jonin) then
		return "Deteiru"
	end
	local jotai = GundanService.jotaiOf(waku.butai)
	if jotai == nil then
		return nil
	end
	-- 上忍は倒れたが、同じ ID の部隊が残っているか、軍団が退場していない（兵が残っている）
	if ButaiService.get(waku.butai) or jotai ~= "Taijo" then
		return "Nokori"
	end
	local at = c.hazushita[waku.butai]
	if at and os.clock() - at < Config.OiteMugen.AkiMachi then
		return "Katazuke"
	end
	return "Aki"
end

-- 拠点 id が軍 gun の拠点か
local function gunNoKyotenKa(id: string, gun: Gun.Gun?): boolean
	local kyoten = KyotenService.get(id)
	return kyoten ~= nil and kyoten.gun == gun
end

-- 倒れていない出撃メンバーの位置
local function memberIchi(): { OiteMugen.Ten }
	local result: { OiteMugen.Ten } = {}
	for _, member in StageService.getMembers() do
		local character = member.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
			table.insert(result, { x = root.Position.X, z = root.Position.Z })
		end
	end
	return result
end

-- 軍 gun の枠を次に出す拠点（表の kyoten か、kyotenList の次の番）。出せる拠点が無ければ nil。道をたどって追う段（oikake。#682）では、
-- 出撃メンバーの近くの拠点を外す（2 つ目は、出せる拠点の全部が近くて外したか）
local function kyotenOf(c: Shutsugeki, gun: Gun.Gun?): (string?, boolean)
	local members = if c.teigi.oikake then memberIchi() else nil
	return OiteMugen.kyotenOf(
		c.teigi,
		c.state,
		function(id: string): boolean
			return gunNoKyotenKa(id, gun)
		end,
		if members
			then function(id: string): boolean
				local center = KyotenService.centerOf(id)
				for _, member in if center then members else {} do
					if center and Butai.distance(center, member) < Config.OiteMugen.DeruHanare then
						return true
					end
				end
				return false
			end
			else nil
	)
end

-- 判断に渡す今の様子
local function jokyoOf(c: Shutsugeki): OiteMugen.Jokyo
	local waku: { [string]: OiteMugen.WakuJotai } = {}
	local gun: Gun.Gun? = nil
	for _, item in wakuList(c) do
		local jotai = wakuJotaiOf(c, item)
		if jotai then
			waku[item.butai] = jotai
		end
		gun = gun or item.gun
	end
	local ikiteru: { [string]: boolean } = {}
	for _, jonin in JoninService.list() do
		if not Jonin.isDefeated(jonin) then
			ikiteru[Characters.honninOf(jonin.id)] = true
		end
	end
	local kyoten, chikai = kyotenOf(c, gun)
	local kirikaeId = c.teigi.kirikae
	local kirikae = if kirikaeId then JoninService.get(kirikaeId) else nil
	return {
		sentoChu = StageService.getPhase() == "Battle",
		kyotenAri = kyoten ~= nil and gunNoKyotenKa(kyoten, gun),
		-- 待っている（まだ出ていない）切り替えの上忍は JoninService にいないので false
		kirikae = kirikae ~= nil and Jonin.isDefeated(kirikae) and not JoninService.isKieta(kirikae.id),
		waku = waku,
		ikiteru = ikiteru,
		chikai = chikai,
	}
end

-- 追手の上忍 joninId に割り当てた、狙う将の今の位置（#667）。割り当てが無いか、今は狙えなければ nil
local function neraiIchi(c: Shutsugeki, joninId: string): OiteMugen.Ten?
	local shoId = c.neraiOf[joninId]
	local sho = if shoId and JoninService.neraeruKa(shoId) then JoninService.get(shoId) else nil
	return if sho then { x = sho.position.x, z = sho.position.z } else nil
end

-- 先に狙う将の割り当てを見直して、体の戦いに渡す（#667）。並びの無い表では何もしない
local function neraiMinaosu(c: Shutsugeki)
	if #c.nerai == 0 and next(c.neraiOf) == nil then
		return
	end
	local oite: { string } = {}
	for _, waku in wakuList(c) do
		if c.dashita[waku.butai] then
			table.insert(oite, waku.jonin)
		end
	end
	local mae = c.neraiOf
	c.neraiOf = OiteMugen.neraiWariate(oite, mae, c.nerai, JoninService.neraeruKa)
	for id in mae do
		if not c.neraiOf[id] then
			JoninService.setNeraiSho(id, nil)
			nokosu(c, "NeraiHazusu", id)
		end
	end
	for id, sho in c.neraiOf do
		JoninService.setNeraiSho(id, sho)
		if mae[id] ~= sho then
			nokosu(c, "Nerai", `{id}:{sho}`)
		end
	end
end

-- 個体に塞がっている門（MonService.kotaiFusagaruKa）の、ワールドの壁の線（Mon.sekaiOf。TsuijuService の tojitaMon と同じ引き方）
local function tojitaMon(stageId: string): { Mon.Kabe }
	local result: { Mon.Kabe } = {}
	local stage = Stages.get(stageId)
	local haichi = Haichi.get(stageId)
	local mejirushi = if haichi then haichi.shikenMejirushi else nil
	local bounds = if stage then KukakuService.bounds(stage.kukaku) else nil
	if mejirushi and mejirushi.mon and bounds then
		for _, mon in mejirushi.mon do
			if MonService.kotaiFusagaruKa(mon.id) then
				table.insert(result, Mon.sekaiOf(mon, bounds.Position.X, bounds.Position.Z))
			end
		end
	end
	return result
end

-- 兵を失って単騎になった枠 waku の上忍 jonin に、歩いて行ける出撃メンバーのうちいちばん近い人を追わせる（先頭の
-- コメント）。追う先は覚えておき、差し替えた目的地の関数はそれを返す。ほかの差し替え（プレイヤーの挑発）が掛かっている
-- 間は、先だけを覚え直す。落石の岩で道を切られて誰へも行けないまま TankiKireMachi 秒続いたら、退かせる（#334）
local function ouTanki(
	c: Shutsugeki,
	waku: OiteMugen.Waku,
	jonin: Jonin.Jonin,
	members: { OiteMugen.Ten },
	mon: { Mon.Kabe }
)
	-- 割り当てた狙う将（#667）へ歩いて行ければ、その将だけを追う。行けなければ、今までどおり出撃メンバーを追う
	local mato = neraiIchi(c, jonin.id)
	if mato and MichiShohekiService.tsujiru(jonin.position.x, jonin.position.z, mato.x, mato.z, jonin.gun) then
		members = { mato }
	end
	-- 上忍の歩きと同じ決まり（自分の軍を止める落石の岩を越えず、相手の軍の拠点を通り抜けない）で、歩いて行けるか。
	-- 差し替えの有無より先に見る（追わせ始めた後は、下の isOverridden で毎回戻るので）
	local todoku: { boolean } = {}
	for index, member in members do
		todoku[index] = MichiShohekiService.tsujiru(jonin.position.x, jonin.position.z, member.x, member.z, jonin.gun)
	end
	local kouho, kireta = OiteMugen.tankiKouhoOf(members, todoku)
	local now = os.clock()
	local hajime = OiteMugen.kireHajimeOf(c.tankiKireta[jonin.id], kireta, now)
	c.tankiKireta[jonin.id] = hajime
	if OiteMugen.tankiShirizokuKa(hajime, now, Config.OiteMugen.TankiKireMachi) then
		-- とどまらせずに退かせる。将は幻として消し（撃破の札・歓声・撃破数は出ない）、枠は下の JoninService.defeated の
		-- 処理で、待ち（AkiMachi）の後に空く（shirizokaseru と同じ退かせ方）
		nokosu(c, "TankiShirizoku", waku.butai)
		if JoninService.kesu(jonin.id) then
			GundanService.haisoSaseru(waku.butai)
			print(
				`[OiteMugen] {waku.butai}（{waku.jonin}）は、単騎で落石の岩に道を切られたので退いた`
			)
		end
		return
	end
	local saki = OiteMugen.oisakiOf(jonin.position, kouho, mon, Config.OiteMugen.MonMae)
	if saki then
		c.tankiSaki[jonin.id] = saki
	end
	if JoninService.isOverridden(jonin.id) then
		return
	end
	local id = jonin.id
	local function mokutekichi(): OiteMugen.Ten?
		-- 出撃が替わった後に残った関数は、とどまらせる（差し替えは倒れた時と出撃のたびに外れる）
		return if current == c then c.tankiSaki[id] else nil
	end
	if JoninService.overrideMokutekichi(id, mokutekichi) then
		c.tankiMokutekichi[id] = mokutekichi
		nokosu(c, "TankiOu", id)
	end
end

-- 枠 waku の上忍に、逃げる道をたどって、割り当てた狙う将（#667）か出撃メンバーを追わせる（#682。段の行の oikake）。追わせられなければ
-- （相手がいない）false
local function oikake(c: Shutsugeki, waku: OiteMugen.Waku, members: { OiteMugen.Ten }, mon: { Mon.Kabe }): boolean
	if c.tankiSaki[waku.jonin] then
		-- 単騎で追わせていた目的地の差し替え（ouTanki）は、この先を読まないので外す（プレイヤーの挑発などの差し替えは残す）
		c.tankiSaki[waku.jonin] = nil
		c.tankiKireta[waku.jonin] = nil
		local mokutekichi = c.tankiMokutekichi[waku.jonin]
		if mokutekichi and JoninService.sashikaeKa(waku.jonin, mokutekichi) then
			JoninService.releaseMokutekichi(waku.jonin)
		end
		c.tankiMokutekichi[waku.jonin] = nil
	end
	local mato = neraiIchi(c, waku.jonin)
	local ok, kawatta =
		ChokkoService.oikakeru(c.stageId, waku.jonin, waku.butai, if mato then { mato } else members, mon)
	if kawatta then
		nokosu(c, "Oikake", `{waku.butai}:{kawatta}`)
	end
	return ok
end

-- 出して上忍が生きている枠の部隊を、割り当てた狙う将（#667）か、いちばん近い出撃メンバーへ向かわせる。sugu は、前に書いた先からの動きを見ずに書くか
local function ou(c: Shutsugeki, waku: OiteMugen.Waku, members: { OiteMugen.Ten }, mon: { Mon.Kabe }, sugu: boolean)
	local butai = ButaiService.get(waku.butai)
	local jonin = JoninService.get(waku.jonin)
	if not jonin or Jonin.isDefeated(jonin) then
		return
	end
	if c.teigi.oikake and oikake(c, waku, members, mon) then
		return
	end
	if c.moto.tsukiKyoten then
		-- 着くまでは直行のまま（追う先を書かない）。着いた後は、再編で部隊 ID が替わっていても、今率いている隊に追わせる
		if not ChokkoService.byoOf(waku.jonin) then
			return
		end
		butai = if jonin.butai then ButaiService.get(jonin.butai) else butai
	end
	local butaiId = if butai then butai.id else waku.butai
	if not butai or jonin.butai ~= butaiId then
		-- 兵を失って単騎になった上忍（率いる部隊が消えた）
		if Config.OiteMugen.TankiOu and not butai and jonin.butai == nil then
			ouTanki(c, waku, jonin, members, mon)
		end
		return
	end
	local mato = neraiIchi(c, waku.jonin)
	local saki = OiteMugen.oisakiOf(butai.position, if mato then { mato } else members, mon, Config.OiteMugen.MonMae)
	if not saki then
		return
	end
	local mae = if sugu then nil else HoshinService.overrideIchiOf(butaiId)
	if OiteMugen.naosuKa(mae, saki, Config.OiteMugen.OiNaoshi) then
		-- 落とされた落石の岩にかかる道筋は、岩を除いた迂回路に替えさせる（#334。岩の手前で止まり続けない）
		HoshinService.overridePosition(butaiId, saki, nil, true)
	end
end

-- 将 joninId（配置の部隊 butaiId）に、逃げる道をたどって、位置 mato（省くと近い出撃メンバー）を追わせる。倒せない強敵（KyotekiService の
-- 欄 ou の oikake。#682）も同じ追い方をする。返り値は ChokkoService.oikakeru
function OiteMugenService.oikakeru(
	stageId: string,
	joninId: string,
	butaiId: string,
	mato: OiteMugen.Ten?
): (boolean, string?)
	return ChokkoService.oikakeru(
		stageId,
		joninId,
		butaiId,
		if mato then { mato } else memberIchi(),
		tojitaMon(stageId)
	)
end

-- 位置 ichi の隊が追う先（近い出撃メンバーか、渡した位置 mato。閉じた門の向こうなら門の手前）。倒せない強敵（KyotekiService の
-- 欄 ou。#673）も同じ引き方をする。追う相手がいなければ nil
function OiteMugenService.oiSakiOf(stageId: string, ichi: OiteMugen.Ten, mato: OiteMugen.Ten?): OiteMugen.Ten?
	local saki = if mato then { mato } else memberIchi()
	return OiteMugen.oisakiOf(ichi, saki, tojitaMon(stageId), Config.OiteMugen.MonMae)
end

-- 出している枠の全部の追う先を見直す
local function ouZenbu(c: Shutsugeki)
	if next(c.dashita) == nil then
		return
	end
	neraiMinaosu(c)
	local members = memberIchi()
	if #members == 0 and next(c.neraiOf) == nil then
		return
	end
	local mon = tojitaMon(c.stageId)
	for _, waku in wakuList(c) do
		if c.dashita[waku.butai] then
			ou(c, waku, members, mon, false)
		end
	end
end

-- 直行している枠（表の tsukiKyoten。#673）の様子を見直し、着いた枠に追う先をすぐ書く。着くまでの秒を記録に残す。道をたどって追う段
-- （oikake。#682）では、出している枠の全部を決め直す（離れたら直行・近づいたら戦う、の替わりを OiKankaku まで待たせない）
local function chokkoMinaosu(c: Shutsugeki)
	if c.teigi.oikake then
		local members, mon = memberIchi(), tojitaMon(c.stageId)
		for _, waku in if #members > 0 or next(c.neraiOf) ~= nil then wakuList(c) else {} do
			if c.dashita[waku.butai] then
				ou(c, waku, members, mon, false)
			end
		end
		return
	end
	local kyoten = c.moto.tsukiKyoten
	if not kyoten then
		return
	end
	for _, waku in wakuList(c) do
		if c.dashita[waku.butai] and not ChokkoService.byoOf(waku.jonin) then
			if ChokkoService.susumeru(waku.jonin) == "Tsuita" then
				local byo = ChokkoService.byoOf(waku.jonin) or 0
				nokosu(c, "TsuitaKyoten", `{waku.butai}:{kyoten}:{math.round(byo * 10) / 10}`)
				ou(c, waku, memberIchi(), tojitaMon(c.stageId), true)
			end
		end
	end
end

-- 出した枠の将が、追う先（割り当てた狙う将か、いちばん近い出撃メンバー）を狙える距離（Kata 節の AggroRange）まで着いたら、
-- 出してからの秒を記録に残す（窓口の DumpOiteMugen。#667。欄 doji のある表だけ）
local function tsuitaKaku(c: Shutsugeki)
	if not c.teigi.doji or next(c.dashitaAt) == nil then
		return
	end
	local members = memberIchi()
	for _, waku in wakuList(c) do
		local at = c.dashitaAt[waku.butai]
		local jonin = if at then JoninService.get(waku.jonin) else nil
		if not at or not jonin then
			continue
		end
		local mato = neraiIchi(c, waku.jonin)
		for _, saki in if mato then { mato } else members do
			local dx, dz = saki.x - jonin.position.x, saki.z - jonin.position.z
			if math.sqrt(dx * dx + dz * dz) <= Config.Kata.AggroRange then
				c.dashitaAt[waku.butai] = nil
				nokosu(c, "Tsuita", `{waku.butai}:{math.round((os.clock() - at) * 10) / 10}`)
				break
			end
		end
	end
end

-- 出した枠として覚え、倒したら残りの兵が敗走して枠がすぐ空くようにする。ステージの値（OiteMugen 節の Yobihei）があれば、増援の
-- 元になる予備兵を足す（倒した時に残っていた分は、敗走の損耗になる）
local function oboeru(c: Shutsugeki, waku: OiteMugen.Waku)
	GundanService.setGekihaHaiso(waku.butai, true)
	GundanService.yobiheiTasu(waku.butai, Config.OiteMugen.Yobihei[c.stageId] or 0)
	c.dashita[waku.butai] = true
	c.dashitaAt[waku.butai] = os.clock()
	c.hazushita[waku.butai] = nil
	c.tankiSaki[waku.jonin] = nil
	c.tankiKireta[waku.jonin] = nil
	local tsukiKyoten = c.moto.tsukiKyoten
	if tsukiKyoten and not c.teigi.oikake then
		ChokkoService.hajimeru(waku.jonin, waku.butai, tsukiKyoten)
	end
end

-- 覚えた枠に、狙う将を割り当て、追う先をすぐ書く（方針の判断が先に別の拠点へ向かわせない）
local function suguOu(c: Shutsugeki, waku: OiteMugen.Waku)
	neraiMinaosu(c)
	ou(c, waku, memberIchi(), tojitaMon(c.stageId), true)
end

-- 段の番が替わっていたら、段ごとの差し替え（表の danGoto。#673）を引き直し、割り当てと追う先をすぐ書き直す
local function danMinaosu(c: Shutsugeki)
	local dan = DankaiService.imaOf()
	if not c.moto.danGoto or dan == c.dan then
		return
	end
	c.dan = dan
	local teigi = OiteMugen.danTeigiOf(c.moto, dan)
	if teigi == c.teigi then
		return
	end
	if c.teigi.oikake and not teigi.oikake then
		for _, waku in wakuList(c) do
			if c.dashita[waku.butai] then
				ChokkoService.oikakeOwaru(waku.jonin)
			end
		end
	end
	c.teigi = teigi
	nokosu(c, "DanGoto", if teigi == c.moto then "-" else tostring(dan))
	-- 終わった後は、先に狙う将を戻さない
	if not c.state.owatta then
		c.nerai = KawariJonin.yomikae(teigi.nerai or {}, c.kawari)
	end
	ouZenbu(c)
end

-- 段の効果で先に出した枠（表の sakiDashi）が生きていれば、枠から出した隊と同じに扱う（#667）
local function sakiDashiMukaeru(c: Shutsugeki)
	local sakiDashi = c.teigi.sakiDashi
	if not sakiDashi or not c.state.hajimatta or c.state.owatta then
		return
	end
	for _, waku in c.hyo.mumei do
		if table.find(sakiDashi, waku.butai) and not c.dashita[waku.butai] and wakuJotaiOf(c, waku) == "Deteiru" then
			oboeru(c, waku)
			nokosu(c, "SakiDashi", waku.butai)
			suguOu(c, waku)
		end
	end
end

-- 枠 waku を拠点 kyoten に出す。出せたら true
local function dasu(c: Shutsugeki, waku: OiteMugen.Waku, kyoten: string): boolean
	local machi = JoninService.isTochakuMachi(waku.jonin)
	-- 続けて出す部隊が重ならないよう、出すたびに中心から東西へ少しずらす（ButaiService.dasuMachi と同じずらし方）
	local function zurasu(center: { x: number, z: number }): OiteMugen.Ten
		local zure = Config.Dankai.ShutsugenZure
		local bango = c.naoshi % 4
		local dx = if bango == 0 then 0 else (if bango % 2 == 1 then 1 else -1) * math.ceil(bango / 2) * zure
		c.naoshi += 1
		return { x = center.x + dx, z = center.z }
	end
	if machi then
		-- まだ出していない待つ部隊: 段の効果 Shutsugen と同じ順（DankaiService の okosuKoka）。出す拠点の並び（kyotenList。#667）
		-- のある表は、配置の拠点でなく、その番の拠点に出す
		local center = if c.teigi.kyotenList then ButaiService.kyotenPosition(kyoten) else nil
		local butai = ButaiService.dasuMachi(waku.butai, if center then zurasu(center) else nil)
		if not butai then
			warn(`[OiteMugen] 待つ部隊 {waku.butai} を出せなかった`)
			return false
		end
		GundanService.dasuMachi(waku.butai, c.partySize)
		JoninService.tochaku(waku.jonin, c.teigi.tsuyosa)
	else
		-- 上忍が倒された枠: 同じ部隊 ID・同じ上忍で出し直す。帳簿を書く前に、出し直せる様子かを全部確かめる
		local jonin = JoninService.get(waku.jonin)
		local center = ButaiService.kyotenPosition(kyoten)
		local heisu = OiteMugen.heisuOf(c.stageId, waku, c.partySize)
		if
			not jonin
			or jonin.shuryo
			or not Jonin.isDefeated(jonin)
			or ButaiService.get(waku.butai)
			or not center
			or not heisu
			or heisu <= 0
		then
			warn(`[OiteMugen] 枠 {waku.butai} を出し直せる様子でない`)
			return false
		end
		if not GundanService.dashinaosu(waku.butai, heisu) then
			warn(`[OiteMugen] 軍団 {waku.butai} を帳簿に出し直せなかった`)
			return false
		end
		local butai = ButaiService.add({
			id = waku.butai,
			gun = waku.gun,
			heisu = heisu,
			position = zurasu(center),
			jonin = waku.jonin,
			kyoten = kyoten,
		})
		if not butai then
			-- 同じ ID の部隊がいないことは先に確かめてあるので、起きないはず。起きたら、この出撃ではこの枠を選ばない
			-- （帳簿だけ健在の軍団が残る。窓口の DumpGundan の問題に出る）
			c.fumei[waku.butai] = true
			warn(`[OiteMugen] 部隊 {waku.butai} を作れなかった`)
			return false
		end
		JoninService.saiki(waku.jonin, kyoten, { x = butai.position.x, z = butai.position.z }, 1, c.teigi.tsuyosa)
		JoninService.setButai(waku.jonin, waku.butai)
	end
	oboeru(c, waku)
	nokosu(c, if machi then "Dasu" else "Dashinaoshi", waku.butai)
	print(`[OiteMugen] {waku.butai}（{waku.jonin}）を {kyoten} から出した（{c.state.kaisu + 1} 回目）`)
	suguOu(c, waku)
	return true
end

-- 上忍が倒れて兵だけ残った枠の、残りの部隊を敗走で外す（枠を空ける）
local function katazukeru(c: Shutsugeki, waku: OiteMugen.Waku)
	local kazu = GundanService.haisoSaseru(waku.butai)
	c.hazushita[waku.butai] = os.clock()
	if kazu == 0 then
		-- 外す部隊が無いのに空かない枠は、帳簿と戦場が食い違っている。繰り返さずに、選ぶのをやめる
		c.fumei[waku.butai] = true
		warn(
			`[OiteMugen] 枠 {waku.butai} は片付ける部隊が無いのに空かない。この出撃では出さない`
		)
	end
	nokosu(c, "Katazuke", `{waku.butai}:{kazu}`)
end

-- 判断の結果を起こし、何をしたかの文を返す
local function okosu(c: Shutsugeki, handan: OiteMugen.Handan): string
	local waku = handan.dasu
	if waku then
		local kyoten = kyotenOf(c, waku.gun) or c.teigi.kyoten
		if not dasu(c, waku, kyoten) then
			OiteMugen.shippai(c.state)
			nokosu(c, "Shippai", waku.butai)
			return `{waku.butai} を出せなかった`
		end
		OiteMugen.dashita(c.hyo, c.state, waku)
		OiteMugen.tsugiKyoten(c.teigi, c.state, kyoten)
		local serifu = c.teigi.serifu
		local okuttaSerifu: string? = nil
		if waku.namae and serifu then
			local okutta = SerifuService.play(serifu.speaker, serifu.hyojo, serifu.id, StageService.getMembers())
			nokosu(c, if okutta then "Serifu" else "SerifuShippai", serifu.id)
			okuttaSerifu = if okutta then serifu.id else nil
		end
		if not OiteMugen.raishuKa(c.teigi, c.state) then
			return `{waku.butai}（{waku.jonin}）を出した`
		end
		-- 出撃のたびに、来襲の知らせ（「{拠点}から増援が来襲！」と悪報の太鼓。#330）を送る。台詞を送った回は台詞の後に、
		-- 台詞の無い回（名の無い上忍）は届いた時に出る
		local raishu = GundanService.raishuAizu(c.stageId, kyoten, waku.gun, okuttaSerifu)
		nokosu(c, if raishu then "Raishu" else "RaishuNashi", `{waku.butai}:{kyoten}`)
		if raishu then
			print(
				`[OiteMugen] {waku.butai} の出撃で「{raishu}」を知らせた（台詞 {okuttaSerifu or "なし"}）`
			)
		end
		return `{waku.butai}（{waku.jonin}）を出した`
	end
	local katazuke = handan.katazuke
	if katazuke then
		katazukeru(c, katazuke)
		return `{katazuke.butai} の残った兵を片付けた（{Config.OiteMugen.AkiMachi} 秒後にもう 1 度判断する）`
	end
	local matsu = handan.matsu
	if matsu then
		nokosu(c, "Matsu", matsu.butai)
		return `{matsu.butai} は部隊を外したばかりなので待つ（{Config.OiteMugen.AkiMachi} 秒後にもう 1 度判断する）`
	end
	nokosu(c, "Miokuri", tostring(handan.miokuri))
	return `見送った（{OiteMugen.miokuriBun(handan.miokuri) or "?"}）`
end

-- 追手が生きている間に、同じ人物の別の出会い（七の砦の 2 度目の咲耶・狐白。段の効果で出る）が出ていたら、追手の側を
-- 退かせる（OiteMugen.shirizokuOf。#212 の PM判断 2026-12-01 09:10 の ask 1）。将は倒されたのでなく幻として消し
-- （JoninService.kesu。撃破の札・歓声・撃破数・台詞・士気の出来事を出さず、体は煙で消える）、率いていた兵は、軍団の
-- 「上忍が撃破されたら残った兵が敗走する」印（dasu で付けた）で敗走する。枠は、倒された時と同じく、待ち（AkiMachi）の後に
-- 空く（下の JoninService.defeated の処理が、外した時刻を覚えて追わせるのをやめる）。段・門・別の出会いの側には触れない
local function shirizokaseru(c: Shutsugeki)
	if next(c.dashita) == nil then
		return
	end
	local ikiteru: { string } = {}
	for _, jonin in JoninService.list() do
		if not Jonin.isDefeated(jonin) then
			table.insert(ikiteru, jonin.id)
		end
	end
	for _, waku in OiteMugen.shirizokuOf(c.hyo, c.dashita, ikiteru) do
		if JoninService.kesu(waku.jonin) then
			-- 印が外れていて残った兵がいれば、ここで敗走させる（枠を空ける）
			GundanService.haisoSaseru(waku.butai)
			print(
				`[OiteMugen] {waku.butai}（{waku.jonin}）は、同じ人物の別の出会いが出たので退いた`
			)
		end
	end
end

-- dt 秒進める
local function step(dt: number)
	local c = current
	if not c or StageService.getPhase() ~= "Battle" then
		return
	end
	-- 見せ場で戦場を止めている間（#680）は進めない
	if SentoTomari.chuKa() then
		return
	end
	shirizokaseru(c)
	danMinaosu(c)
	sakiDashiMukaeru(c)
	chokkoMinaosu(c)
	local handan = OiteMugen.susumu(c.teigi, c.hyo, c.state, dt, jokyoOf(c))
	if handan then
		okosu(c, handan)
	end
	c.oiNokori -= dt
	if c.oiNokori <= 0 then
		c.oiNokori = Config.OiteMugen.OiKankaku
		ouZenbu(c)
	end
	tsuitaKaku(c)
end

-- 始まりの段が済んだ
local function hajimeru(c: Shutsugeki, moto: string)
	OiteMugen.hajimeru(c.state)
	nokosu(c, "Hajime", moto)
	sakiDashiMukaeru(c)
end

-- 終わりの段（表の owari。#667）が済んだ。次を出さず、残った追手は狙う将を外して、近い出撃メンバーを追う
local function owaru(c: Shutsugeki, moto: string)
	OiteMugen.owaru(c.state)
	nokosu(c, "Owari", moto)
	table.clear(c.nerai)
	ouZenbu(c)
end

-- 割り当てた狙う将を全部外して、記録を手放す
local function wasureru()
	local c = current
	current = nil
	ChokkoService.clear()
	for id in if c then c.neraiOf else {} do
		JoninService.setNeraiSho(id, nil)
	end
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpOiteMugen",
		"",
		"無限の追手（#212）の様子を JSON で返す。始まったか hajimatta・次の判断までの秒 nokori・出した回数 kaisu・最後に出した"
			.. "部隊 saigo・最後の判断で見送った理由 miokuri と文 miokuriBun と回数 miokuriKaisu・名のある枠の次の番 junban・"
			.. "切り替えの上忍が撃破されたか kirikae・出撃する拠点が枠の軍の拠点か kyotenAri・枠ごとの様子 waku（部隊 butai・"
			.. "上忍 jonin・様子 jotai（Machi まだ出していない・Aki 出し直せる・Deteiru 出ている・Nokori 兵が残っている・"
			.. "Katazuke 外したばかり）・軍団の状態 gundan・出す兵数 heisu と今の兵数 ima・追わせているか oi と部隊の今の位置 ichi と"
			.. "追う先 saki・兵を失って単騎で追わせている上忍の位置 tankiIchi と追う先 tankiSaki・単騎の上忍が落石の岩で"
			.. "道を切られて誰へも行けなくなってからの秒 tankiKire（切られていなければ無い。TankiKireMachi 秒で退く。#334））・"
			.. "記録 kiroku（出撃からの秒 at・出来事 dekigoto・ID。単騎で道を切られて退いたら TankiShirizoku の後に Shirizoku）・"
			.. "敵の将を常に決めた数だけ出しておく表（#667）の、出しておく数 doji・今出ている数 ima・空きごとの次を出すまでの秒 aki・"
			.. "次に出す拠点 tsugiKyoten・終わったか owatta・先に狙わせる将 nerai（id・狙えるか neraeru・体力 health と上限 max）と、"
			.. "枠ごとの狙う将 nerai。記録は SakiDashi・Nerai・NeraiHazusu・Owari・Tsuita（出してから追う先を狙える距離に着くまでの秒）。"
			.. "段ごとの差し替え（#673）を引いた段 dan（全部済んだら無い）・直行する拠点 tsukiKyoten と、枠ごとの直行 chokko（様子 yosu Mukau 向かって"
			.. "いる・Machi 道が無くて待っている・Tsuita 着いた、着くまでの秒 byo、今の行き先 ima、位置 ichi、追う先 saki、先に狙う将 nerai、"
			.. "体が今狙っている相手 taisho）。記録は DanGoto・TsuitaKyoten（<部隊>:<拠点>:<秒>）。道をたどって追う段（#682）か oikake と、"
			.. "枠ごとの chokko の中の oikake（動き ugoki Chokko 直行している・Ou 追って戦っている、目指す拠点 kyoten、まっすぐ追うほど近いか "
			.. "chikai、相手の位置 aite、逃げる道の始めからの道のり jibunS・aiteS、隊と兵の速さ hayasa・kotai）。記録は Oikake（<部隊>:<目指す"
			.. "拠点か Ou>。動きが替わった時）。拠点の全部が近くて出さない間の miokuri は Chikai",
		function()
			local c = current
			if not c then
				return HttpService:JSONEncode({ stage = StageService.getStage(), oiteMugen = false })
			end
			local function maru(value: number): number
				return math.round(value * 10) / 10
			end
			local jokyo = jokyoOf(c)
			local waku = {}
			local ima = 0
			for _, item in wakuList(c) do
				ima += if jokyo.waku[item.butai] == "Deteiru" then 1 else 0
				local butai = ButaiService.get(item.butai)
				local saki = HoshinService.overrideIchiOf(item.butai)
				local jonin = JoninService.get(item.jonin)
				local tankiSaki = c.tankiSaki[item.jonin]
				local tankiKireta = c.tankiKireta[item.jonin]
				table.insert(waku, {
					butai = item.butai,
					jonin = item.jonin,
					namae = item.namae,
					jotai = jokyo.waku[item.butai],
					gundan = GundanService.jotaiOf(item.butai),
					heisu = OiteMugen.heisuOf(c.stageId, item, c.partySize),
					ima = if butai then butai.heisu else nil,
					oi = c.dashita[item.butai] == true,
					ichi = if butai then { maru(butai.position.x), maru(butai.position.z) } else nil,
					saki = if saki then { maru(saki.x), maru(saki.z) } else nil,
					tankiIchi = if tankiSaki and jonin then { maru(jonin.position.x), maru(jonin.position.z) } else nil,
					tankiSaki = if tankiSaki then { maru(tankiSaki.x), maru(tankiSaki.z) } else nil,
					tankiKire = if tankiKireta then maru(os.clock() - tankiKireta) else nil,
					nerai = JoninService.neraiShoOf(item.jonin),
					chokko = if c.dashita[item.butai] then ChokkoService.describe(item.jonin) else nil,
				})
			end
			local nerai = {}
			for _, id in c.nerai do
				local sho = JoninService.get(id)
				table.insert(nerai, {
					id = id,
					neraeru = JoninService.neraeruKa(id),
					health = if sho then maru(sho.health) else nil,
					max = if sho then sho.stats.MaxHealth else nil,
				})
			end
			local aki = {}
			for _, byo in c.state.aki do
				table.insert(aki, maru(byo))
			end
			return HttpService:JSONEncode({
				stage = c.stageId,
				oiteMugen = true,
				kyoten = c.teigi.kyoten,
				hajimatta = c.state.hajimatta,
				sentoChu = jokyo.sentoChu,
				nokori = maru(c.state.nokori),
				kankaku = Config.OiteMugen.Kankaku,
				kaisu = c.state.kaisu,
				saigo = c.state.saigo,
				miokuri = c.state.miokuri,
				miokuriBun = OiteMugen.miokuriBun(c.state.miokuri),
				miokuriKaisu = c.state.miokuriKaisu,
				junban = c.state.junban,
				kirikae = jokyo.kirikae,
				kyotenAri = jokyo.kyotenAri,
				mumeiMax = Config.OiteMugen.MumeiMax,
				tankiKireMachi = Config.OiteMugen.TankiKireMachi,
				dan = DankaiService.imaOf(),
				tsukiKyoten = c.moto.tsukiKyoten,
				oikake = c.teigi.oikake == true,
				doji = c.teigi.doji,
				ima = ima,
				aki = aki,
				tsugiKyoten = (kyotenOf(c, if c.hyo.mumei[1] then c.hyo.mumei[1].gun else nil)),
				owatta = c.state.owatta,
				nerai = nerai,
				waku = waku,
				kiroku = c.kiroku,
			})
		end
	)
	DebugCommand.register(
		"SusumeOiteMugen",
		"",
		"無限の追手（#212）の次の判断を、待たずに今すぐ起こす（始まりの段の前でも始める。戦闘のフェーズの間だけ）。出した・"
			.. "残った兵を片付けた・待つ・見送ったのどれかを文で返す。次の判断は、出すか見送ったら間隔の後、片付けるか待つなら"
			.. "AkiMachi 秒後",
		function()
			local c = current
			if not c then
				return "NoOiteMugen"
			end
			local handan = OiteMugen.imasugu(c.teigi, c.hyo, c.state, jokyoOf(c))
			if not handan then
				-- 欄 doji の数がもう出ている・選べる枠が無い・終わった後は、出すものが無い
				return if StageService.getPhase() == "Battle" then "Nashi" else "NotBattle"
			end
			return okosu(c, handan)
		end
	)
	DebugCommand.register(
		"HajimeOiteMugen",
		"",
		"無限の追手（#212・#667）を、始まりの段を待たずに始める。返り値は OK・NoOiteMugen・NotBattle・Sumi（もう始まっている）",
		function()
			local c = current
			if not c then
				return "NoOiteMugen"
			elseif StageService.getPhase() ~= "Battle" then
				return "NotBattle"
			elseif c.state.hajimatta then
				return "Sumi"
			end
			hajimeru(c, "Madoguchi")
			return "OK"
		end
	)
	DebugCommand.register(
		"OwariOiteMugen",
		"",
		"無限の追手（#667）を、終わりの段を待たずに終わらせる（次を出さず、残った追手は近い出撃メンバーを追う）。返り値は OK・"
			.. "NoOiteMugen・Sumi（もう終わっている）",
		function()
			local c = current
			if not c then
				return "NoOiteMugen"
			elseif c.state.owatta then
				return "Sumi"
			end
			owaru(c, "Madoguchi")
			return "OK"
		end
	)
end

function OiteMugenService.start()
	registerDebugCommands()
	StageService.started:Connect(function(info: StageService.StartInfo)
		local teigi = OiteMugen.teigiOf(info.stageId)
		local hyo = OiteMugen.wakuOf(info.stageId)
		wasureru()
		if not teigi or not hyo then
			return
		end
		current = {
			stageId = info.stageId,
			partySize = info.partySize,
			teigi = teigi,
			moto = teigi,
			dan = nil,
			kawari = info.kawari,
			hyo = hyo,
			state = OiteMugen.new(),
			hajime = os.clock(),
			dashita = {},
			hazushita = {},
			fumei = {},
			tankiSaki = {},
			tankiMokutekichi = {},
			tankiKireta = {},
			naoshi = 0,
			oiNokori = Config.OiteMugen.OiKankaku,
			nerai = KawariJonin.yomikae(teigi.nerai or {}, info.kawari),
			neraiOf = {},
			dashitaAt = {},
			kiroku = {},
		}
	end)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			wasureru()
		end
	end)
	-- 始まりの段が済んだら数え始め、終わりの段が済んだら終わらせる（窓口の SusumeDankai で進めたときも）
	DankaiService.sunda:Connect(function(stageId: string, danId: string)
		local c = current
		if not c or c.stageId ~= stageId then
			return
		end
		if danId == c.teigi.hajime and not c.state.hajimatta then
			danMinaosu(c)
			hajimeru(c, danId)
			local doji = c.teigi.doji
			print(
				`[OiteMugen] {stageId} の段 {danId} が済んだので数え始めた（{if doji
					then `常に {doji} 体`
					else `{Config.OiteMugen.Kankaku} 秒ごと`}）`
			)
		elseif danId == c.teigi.owari and not c.state.owatta then
			owaru(c, danId)
			print(`[OiteMugen] {stageId} の段 {danId} が済んだので、次を出さない`)
		end
	end)
	-- 出した枠の上忍が倒された。残った兵は GundanService が敗走で外すので、外した時刻を覚え、追わせるのをやめる
	JoninService.defeated:Connect(function(id: string)
		local c = current
		if not c then
			return
		end
		for _, waku in wakuList(c) do
			if waku.jonin == id and c.dashita[waku.butai] then
				c.dashita[waku.butai] = nil
				c.dashitaAt[waku.butai] = nil
				c.hazushita[waku.butai] = os.clock()
				c.tankiSaki[waku.jonin] = nil
				c.tankiKireta[waku.jonin] = nil
				ChokkoService.wasureru(id)
				if c.neraiOf[id] then
					c.neraiOf[id] = nil
					JoninService.setNeraiSho(id, nil)
				end
				-- 同じ人物の別の出会いが出て退いた・単騎で道を切られて退いた（幻として消した）なら Shirizoku
				nokosu(c, if JoninService.isKieta(id) then "Shirizoku" else "Gekiha", waku.butai)
			end
		end
	end)
	task.spawn(function()
		local mae = os.clock()
		while true do
			task.wait(TICK)
			local now = os.clock()
			local dt = now - mae
			mae = now
			-- 1 回の失敗で、判断の繰り返しを止めない
			local ok, problem = pcall(step, dt)
			if not ok then
				warn(`[OiteMugen] 判断が失敗した: {problem}`)
			end
		end
	end)
end

return OiteMugenService
