--!strict
-- 倒せない強敵（#249 の PM判断 2026-12-04 09:25。伊賀3 の 4 段の「狐白でない者」）を戦場につなぐ。誰が強敵かは
-- ReplicatedStorage.Shared.Dankai の段の表の kyoteki、秒と士気は Config.luau の Kyoteki 節。ステージ ID では分けない
-- （表のあるステージだけ動く）。
--
-- - 出るのは今ある段の効果 Shutsugen（待つ部隊を出す）。段が済んだ知らせ（DankaiService.sunda）のたびに、表の強敵が戦場に
--   出ていれば、その時から数え始める（1 出撃 1 回）
-- - 出たら: 秒が尽きるまで無敵（JoninService.setMuteki の強敵の理由。体力の帯が減らない。無双の理由とは別なので、乱舞を
--   出し終えても外れない。#310）。味方軍の軍全体の士気を ShikiSage だけ下げる
--   （ShikiService.sageru）。足止めの部隊（表の ashidome）を、強敵の今の位置へ向かわせる（HoshinService.overridePosition。
--   OiKankaku ごとに見直す）。表の台詞の並び（deru）を出撃メンバーへ送る
-- - 秒が尽きたら: 表の台詞の並び（saru）を送り始めてから（秒 0 の行は消す前に届く）、幻として消す（JoninService.kesu。撃破の札・
--   歓声・撃破数は出ない）。率いていた兵は敗走で外す（GundanService.haisoSaseru）。足止めの部隊を方針の判断へ戻す
--   （HoshinService.release）
-- - 秒より先に段の効果 JoninKieru で消されたら（#415 の side⑤。Kyoteki.owariOf の Kieta）: 消えた知らせ（JoninService.defeated）の
--   次の順番で、率いていた兵を同じく敗走で外し、足止めの部隊を戻す（去る時の台詞は送らない）。表の欄の無い行も同じ
-- - 台詞の並び（#369。表の deru・saru・taoseru。行ごとに話者・表情・ID と起点からの秒）は SerifuService.okuruNarabi に渡すだけ。
--   誰が何秒後に話すかは表にだけ書き、話者が撃破中か到着待ちの行を飛ばすのも okuruNarabi（話者の様子だけで決まる）。
--   次の出撃へ持ち越さない（出撃ごとの番 kai が変わったら残りを送らない）。行ごとの結果は記録に残す
-- - 見せ方（#331 の本人の依頼 2026-12-05「めっちゃオーラ出して素早くして、いかにも強敵みたいにして」）。どれも表から渡す
--   だけで、ここは描かない
--   - 全身のオーラ（表の aura）と現れの演出（表の araware）は、将の見た目の欄として JoninService へ渡す
--     （addMitameProvider。体に付けるのは JoninKotaiService、描くのはクライアントの AuraController）。戦場にいる間ずっと出て、
--     無敵とは結ばない
--   - 速さと攻めの手数（型の間隔の倍率）は部隊の強さの組（Haichi.luau の部隊の tsuyosa。Stats 節の TsuyosaKumi）
--   - 現れた時に、右上の知らせ「強敵 {名前} 現る」を出撃メンバーへ送る（GundanService.kyotekiShirase。今ある知らせの並びと
--     悪報の太鼓。新しい HUD は足さない）
-- - 静かに出る行（#406。表の shizukaniDeru。開始から戦場にいる伊賀4 の狐白）: 現れた時の士気の下げと「強敵 現る」の知らせを
--   出さず、記録に Shizuka を残す（Kyoteki.arawareWoShiraseruKa）。無敵・見た目・台詞・足止めはほかの行と同じ
--
-- 「この段が済むまで倒せない」（#309。表の taoseruDan・byoDeSaru・taoseru。伊賀4 の準備で、今の表に書いた行は無い）
-- - 今は倒せないか・倒せるか・去るかと、無敵を何秒掛けるかは ReplicatedStorage.Shared.Kyoteki が決める（ここは呼ぶだけ）。
--   秒は「去るまで」、段は「倒せるようになるまで」。taoseruDan の無い行は上のまま（1 つも変えない）
-- - 済んだ段は、段が済んだ知らせ（DankaiService.sunda の段 ID）を出撃ごとに覚える
-- - taoseruDan の行: 倒せない間は、現れた時に掛けた強敵の理由の無敵（切れない期限）が続く。段が済んだら（知らせの
--   その場か、次の見直しで）強敵の理由だけを外し、表の台詞（taoseru）を 1 本送る。秒で去らない行（byoDeSaru を書かない）は、
--   倒されるまで戦場にいる
-- - 倒せるようになった後に撃破されたら（ふつうの将と同じ道。撃破の札・撃破数・段の条件もふつうの将と同じ）、幻として
--   消さず、兵も敗走させず、足止めの部隊を方針の判断へ戻して終える（秒で去らない行は、倒せない間に倒れても終える）
--
-- 窓口
-- - DumpKyoteki で、強敵ごとの出たか・残り秒・体力・無敵か・去ったか・倒せないか・倒されたかと、記録を JSON で返す。
--   台詞の並びの行は、送った Serifu・送れなかった SerifuShippai・飛ばした SerifuTobashi（riyu に Gekiha 撃破中か
--   TochakuMachi 到着待ち）・残りを送らなかった SerifuYame で、id は台詞 ID
-- - SusumeKyoteki で、出ている強敵の残り秒を 0 にする（次の見直しで去る。秒で去らない行は数えない。倒せるようにするには
--   SusumeDankai で段を進める）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Kyoteki = require(ReplicatedStorage.Shared.Kyoteki)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local DankaiService = require(script.Parent.DankaiService)
local GundanService = require(script.Parent.GundanService)
local HoshinService = require(script.Parent.HoshinService)
local JoninService = require(script.Parent.JoninService)
local SerifuNarabi = require(ReplicatedStorage.Shared.SerifuNarabi)
local SerifuService = require(script.Parent.SerifuService)
local ShikiService = require(script.Parent.ShikiService)
local StageService = require(script.Parent.StageService)

local KyotekiService = {}

type Kiroku = { at: number, dekigoto: string, id: string, riyu: string? }
-- made は去る時刻（秒で去らない行は nil）。taosenai は最後に見た時に倒せなかったか（倒せるようになった変わり目で台詞を
-- 1 本出す）。taosareta は撃破されて終えたか（Kyoteki.taosaretaKa）
type Jotai = {
	teigi: Dankai.Kyoteki,
	deta: number?,
	made: number?,
	satta: boolean,
	butai: string?,
	taosenai: boolean,
	taosareta: boolean,
}

local stageId: string? = nil
local list: { Jotai } = {}
-- この出撃で済んだ段（段 ID → true。DankaiService.sunda で覚える）
local sunda: Kyoteki.Sunda = {}
local kiroku: { Kiroku } = {}
local startAt = os.clock()
-- 出撃ごとの番（clear のたびに 1 足す）。送っている途中の台詞の並びを、次の出撃へ持ち越さない
local kai = 0

local function nokosu(dekigoto: string, id: string, riyu: string?)
	table.insert(
		kiroku,
		{ at = math.round((os.clock() - startAt) * 10) / 10, dekigoto = dekigoto, id = id, riyu = riyu }
	)
end

local function clear()
	stageId = nil
	table.clear(list)
	table.clear(sunda)
	table.clear(kiroku)
	kai += 1
end

local NARABI_DEKIGOTO: { [SerifuService.NarabiKekka]: string } = {
	Okutta = "Serifu",
	Shippai = "SerifuShippai",
	Tobashita = "SerifuTobashi",
	Yameta = "SerifuYame",
}

-- 表の台詞の並び（#369）を送る。秒どおりに送り、話者が話せない行を飛ばすのは SerifuService.okuruNarabi
local function serifu(narabi: SerifuNarabi.Narabi?)
	if not narabi then
		return
	end
	local ima = kai
	SerifuService.okuruNarabi(narabi, {
		tsuzukuKa = function()
			return kai == ima
		end,
		kekka = function(gyo: SerifuNarabi.Gyo, kekka: SerifuService.NarabiKekka, riyu: SerifuNarabi.Riyu?)
			if kai == ima then
				nokosu(NARABI_DEKIGOTO[kekka], gyo.id, riyu)
			end
		end,
	})
end

-- 表の強敵が戦場に出ていれば数え始める
local function mitsukeru()
	for _, jotai in list do
		if jotai.deta then
			continue
		end
		local jonin = JoninService.get(jotai.teigi.jonin)
		if not jonin or Jonin.isDefeated(jonin) or JoninService.isTochakuMachi(jotai.teigi.jonin) then
			continue
		end
		local byo = Config.Kyoteki.Byo
		local now = os.clock()
		local saruByo = Kyoteki.saruByoOf(jotai.teigi, byo)
		jotai.deta = now
		jotai.made = if saruByo then now + saruByo else nil
		jotai.butai = jonin.butai
		jotai.taosenai = Kyoteki.taosenaiKa(jotai.teigi, sunda)
		local muteki = Kyoteki.mutekiByoOf(jotai.teigi, byo, sunda)
		if muteki then
			JoninService.setMuteki(jotai.teigi.jonin, "Kyoteki", now + muteki)
		end
		if Kyoteki.zuttoTaosenaiKa(jotai.teigi) then
			JoninService.taosenai[jotai.teigi.jonin] = true
		end
		nokosu("Deta", jotai.teigi.jonin)
		if Kyoteki.arawareWoShiraseruKa(jotai.teigi) then
			local mae, ato = ShikiService.sageru("Mikatagun", Config.Kyoteki.ShikiSage, "Kyoteki")
			nokosu("ShikiSageru", `Mikatagun:{tostring(mae)}>{tostring(ato)}`)
			local okutta = GundanService.kyotekiShirase(jotai.teigi.jonin)
			nokosu(if okutta then "Shirase" else "ShiraseShippai", jotai.teigi.jonin)
		else
			nokosu("Shizuka", jotai.teigi.jonin)
		end
		serifu(jotai.teigi.deru)
		local itsu = if saruByo then `{saruByo} 秒で去る` else "秒では去らない"
		local dan = jotai.teigi.taoseruDan
		local made = if dan then `。段 {dan} が済むまで倒せない` else ""
		print(`[Kyoteki] {jotai.teigi.jonin} が現れた（{itsu}{made}）`)
	end
end

-- 倒せるようになった変わり目なら（表の taoseruDan の段が済んだ）、強敵の理由の無敵だけを外し（Kyoteki.luau の「無敵の
-- 掛け方」。大技の途中の無敵は無双の理由で残る）、表の台詞（taoseru）を 1 本送る。taoseruDan の無い行には何も起きない
local function tokeru(jotai: Jotai)
	if not jotai.taosenai or Kyoteki.taosenaiKa(jotai.teigi, sunda) then
		return
	end
	jotai.taosenai = false
	JoninService.setMuteki(jotai.teigi.jonin, "Kyoteki", nil)
	nokosu("Taoseru", jotai.teigi.jonin)
	serifu(jotai.teigi.taoseru)
	print(
		`[Kyoteki] {jotai.teigi.jonin} が倒せるようになった（段 {tostring(jotai.teigi.taoseruDan)} が済んだ）`
	)
end

-- 撃破された（倒せるようになった後か、秒で去らない行。Kyoteki.taosaretaKa）。幻として消さず、兵も敗走させず（ふつうの将の撃破と同じ）、足止めの部隊だけ戻す
local function taosareta(jotai: Jotai)
	jotai.taosareta = true
	JoninService.setMuteki(jotai.teigi.jonin, "Kyoteki", nil)
	nokosu("Taosareta", jotai.teigi.jonin)
	local ashidome = jotai.teigi.ashidome
	if ashidome then
		HoshinService.release(ashidome, true)
	end
	print(`[Kyoteki] {jotai.teigi.jonin} が倒された`)
end

-- 場から消えた強敵の後始末: 率いていた部隊を同時に敗走で外し（#415 の side⑤。表の欄の無い行も同じ）、足止めの部隊を
-- 方針の判断へ戻す。秒で去る時（saru）と、段の効果 JoninKieru で消された時（kieru）の両方が通る
local function atoshimatsu(jotai: Jotai)
	if jotai.butai then
		local kazu = GundanService.haisoSaseru(jotai.butai)
		nokosu("Haiso", `{jotai.butai}:{kazu}`)
	end
	local ashidome = jotai.teigi.ashidome
	if ashidome then
		HoshinService.release(ashidome, true)
	end
end

local function saru(jotai: Jotai)
	jotai.satta = true
	local id = jotai.teigi.jonin
	-- 去る時の台詞の並びを先に送り始める（秒 0 の本人の行は、消して撃破中になる前にこの中で届く。#369）
	serifu(jotai.teigi.saru)
	JoninService.setMuteki(id, "Kyoteki", nil)
	if JoninService.kesu(id) then
		nokosu("Satta", id)
	end
	atoshimatsu(jotai)
	print(`[Kyoteki] {id} が去った`)
end

-- 秒より先に、段の効果 JoninKieru などで幻として消された（Kyoteki.owariOf の Kieta）。去る時の台詞は送らない（消した
-- 段の効果が自分の台詞を持つ）。前は秒が尽きるまで部隊が残っていた（#415 の side⑤。伊賀4 の絵巻蔵の狐白で約 100 秒）
local function kieru(jotai: Jotai)
	if jotai.satta or jotai.taosareta then
		return
	end
	-- 無敵は消した時に JoninService.kesu が理由ごと外している
	jotai.satta = true
	nokosu("Kieta", jotai.teigi.jonin)
	atoshimatsu(jotai)
	print(`[Kyoteki] {jotai.teigi.jonin} が消えた（部隊も外した）`)
end

local function susumeru()
	if not stageId or StageService.getPhase() ~= "Battle" then
		return
	end
	mitsukeru()
	for _, jotai in list do
		if not jotai.deta or jotai.satta or jotai.taosareta then
			continue
		end
		local now = os.clock()
		local jonin = JoninService.get(jotai.teigi.jonin)
		-- 倒せる間（taoseruDan の段が済んだ後）に撃破されたら終える。秒で去る倒せない行（#249 の形）はここを通らない
		local taoreta = not jonin or Jonin.isDefeated(jonin)
		local owari =
			Kyoteki.owariOf(jotai.taosenai, jotai.made ~= nil, taoreta, JoninService.isKieta(jotai.teigi.jonin))
		if owari == "Kieta" then
			kieru(jotai)
			continue
		elseif owari == "Taosareta" then
			taosareta(jotai)
			continue
		end
		if Kyoteki.handanOf(jotai.teigi, if jotai.made then jotai.made - now else nil, sunda) == "Saru" then
			saru(jotai)
			continue
		end
		tokeru(jotai)
		local ashidome = jotai.teigi.ashidome
		if jonin and ashidome then
			HoshinService.overridePosition(ashidome, jonin.position, Config.Kyoteki.OiKankaku + 1)
		end
	end
end

local function onStarted(info: StageService.StartInfo)
	clear()
	local teigi = Dankai.kyotekiOf(info.stageId)
	if #teigi == 0 then
		return
	end
	stageId = info.stageId
	startAt = os.clock()
	for _, item in teigi do
		table.insert(list, {
			teigi = item,
			deta = nil,
			made = nil,
			satta = false,
			butai = nil,
			taosenai = true,
			taosareta = false,
		})
	end
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpKyoteki",
		"",
		"倒せない強敵（#249）ごとの、出たか deta・残り秒 nokori（秒で去らない行は無し）・体力 health・無敵か muteki・"
			.. "今残っている無敵の理由 mutekiRiyu（#310。Kyoteki 強敵・Musou 無双の判定の終わりまで）・去ったか satta・"
			.. "全身のオーラの種類 aura・現れの演出の種類 araware（#331）・"
			.. "倒せない段 taoseruDan・今は倒せないか taosenai・倒されたか taosareta（#309）・"
			.. "静かに出る行か shizukaniDeru（#406。記録は ShikiSageru・Shirase の代わりに Shizuka）と、記録を JSON で返す。"
			.. "記録の台詞の並びの行（#369）は Serifu 送った・SerifuShippai・SerifuTobashi 飛ばした（riyu Gekiha 撃破中・"
			.. "TochakuMachi 到着待ち）・SerifuYame 残りを送らなかった（id は台詞 ID）",
		function()
			local result = {}
			for _, jotai in list do
				local jonin = JoninService.get(jotai.teigi.jonin)
				table.insert(result, {
					jonin = jotai.teigi.jonin,
					deta = jotai.deta ~= nil,
					nokori = if jotai.made and not jotai.satta
						then math.max(math.ceil(jotai.made - os.clock()), 0)
						else nil,
					health = if jonin then math.round(jonin.health) else nil,
					muteki = JoninService.isMuteki(jotai.teigi.jonin),
					mutekiRiyu = JoninService.mutekiRiyuOf(jotai.teigi.jonin),
					satta = jotai.satta,
					ashidome = jotai.teigi.ashidome,
					taoseruDan = jotai.teigi.taoseruDan,
					aura = jotai.teigi.aura,
					araware = jotai.teigi.araware,
					taosenai = jotai.taosenai,
					taosareta = jotai.taosareta,
					shizukaniDeru = jotai.teigi.shizukaniDeru == true,
				})
			end
			return HttpService:JSONEncode({ stage = stageId, kyoteki = result, kiroku = kiroku })
		end
	)
	DebugCommand.register(
		"SusumeKyoteki",
		"",
		"出ている倒せない強敵（#249）の残り秒を 0 にする（次の見直しで去る。秒で去らない行は数えない）。0 にした数を返す",
		function()
			local kazu = 0
			for _, jotai in list do
				if jotai.deta and jotai.made and not jotai.satta and not jotai.taosareta then
					jotai.made = os.clock()
					kazu += 1
				end
			end
			return `{kazu}`
		end
	)
end

function KyotekiService.start()
	registerDebugCommands()
	-- 将の見た目の欄（全身のオーラと現れの演出。#331）を、今のステージの強敵の表から答える
	JoninService.addMitameProvider(function(id: string)
		for _, jotai in list do
			if jotai.teigi.jonin == id then
				return Kyoteki.mitameOf(jotai.teigi)
			end
		end
		return nil
	end)
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	-- 段の効果 JoninKieru で消された強敵は、見直し（1 秒ごと）を待たずに部隊も外す（#415 の side⑤「同時に」）。消す処理
	-- （JoninService.kesu）の知らせの中から呼ばれるので、次の順番へ送る。秒で去る時（saru）は satta を先に立てるので通らない
	JoninService.defeated:Connect(function(id: string)
		if not JoninService.isKieta(id) then
			return
		end
		for _, jotai in list do
			if jotai.teigi.jonin == id and jotai.deta and not jotai.satta and not jotai.taosareta then
				local ima = kai
				task.defer(function()
					if kai == ima then
						kieru(jotai)
					end
				end)
			end
		end
	end)
	DankaiService.sunda:Connect(function(_stage: string, danId: string)
		-- 済んだ段を覚え、出ている強敵が倒せるようになったかをその場で見る（次の見直しを待たない）
		if type(danId) == "string" then
			sunda[danId] = true
		end
		local ok, problem = pcall(function()
			mitsukeru()
			for _, jotai in list do
				if jotai.deta and not jotai.satta and not jotai.taosareta then
					tokeru(jotai)
				end
			end
		end)
		if not ok then
			warn(`[Kyoteki] 強敵を見つけるのに失敗した: {problem}`)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, problem = pcall(susumeru)
			if not ok then
				warn(`[Kyoteki] 強敵を進めるのに失敗した: {problem}`)
			end
		end
	end)
end

return KyotekiService
