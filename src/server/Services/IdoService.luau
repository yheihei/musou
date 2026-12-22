--!strict
-- 出撃と帰還でサーバーを移る（#185 の案2、#187）。計算は ReplicatedStorage.Shared.ShutsugekiIdo、数値は Config の Ido 節。
--
-- - ロビーのサーバーは、経路の旗（既定は本番が Config.Ido.Yukou、Studio が YukouStudio。窓口の SetYoyakuIdo で上書き）が有効なら、1人の出撃を同じ Place の
--   予約サーバーへ送る。選択（ステージ・キャラクター・秘計）は出撃の切符にして TeleportData に載せる
-- - 着いたサーバー（戦闘のサーバー）は切符を読み、記録の読み込みを待ちながら、今の選択の決まり（SelectionService）を通して
--   選び直し、同じサーバーの中で出撃する。期限までに通らなければ切符を捨て、今のロビーの画面に任せる
-- - 戦闘のサーバーでの「ロビーへ戻る」は、帰還の切符を持たせて公開サーバーへ送る。リトライは今までどおり同じサーバーの中
-- - 移動が失敗したら、出撃も帰還も同じサーバーの中の今までの動きへ落とす（呼び出しの例外、TeleportInitFailed のやり直しを
--   使い切ったとき、送ってから IdoKigen 秒たっても残っているとき）
-- - 送る前に、送る人の記録（PlayerStore）の書き込みが済むのを Config.Ido.HozonMachi 秒まで待つ。過ぎても書けていなければ
--   送らずに、移動の失敗と同じ動きへ落とす（組は残して IdoShippai を返す。#192 の PM判断 2026-11-12 01:54）
-- - 出撃は、一枚絵の幕の障子が閉まり切るまで送らない（ShutsugekiIdo.makuMachi。本人 2026-12-22「待たせる」。#606）
-- - 戦闘のサーバーかどうかと、入った人の切符は SentoHantei が決めて読む（本番は予約サーバーの印、Studio は最初に入った人の
--   出撃の切符。本番の公開サーバーは出撃の切符を読まない。帰還の切符からは、選択の控えだけを受け取る。#603）
-- - 戦闘のサーバーかどうかは workspace の Attribute（ShutsugekiIdo.SENTO_ATTRIBUTE）にも置く。切符からの出撃の進みも
--   Attribute（TOCHAKU_ATTRIBUTE）に置き、クライアント（IdoClient）が覆いを外すのに使う
-- - 募集の組（#188）の出撃は、人数を問わず同じ経路で送る（#190）。送れなかったら同じサーバーの中へは落とさず、
--   リーダーに理由を返す（ロビーのサーバーでは戦わない）。切符に組のリーダーを載せ、着いたサーバーでもリーダーにする
-- - 送っている間の進み（試行の番号・保存の待ち・接続・やり直し・失敗の理由と失敗の後にいる場所）を、送る人それぞれの
--   Player の Attribute（IdoHyoji.ATTRIBUTE）に置く。クライアント（IdoClient）が読み込み表示に使う。送る組のメンバーにだけ
--   置くので、別の組の画面には出ない。失敗の知らせは、同じサーバーの中の動きへ落とす前に置く（#187 の PM判断 2026-11-12 08:50）
-- - 経路の旗（窓口の上書きを含む）は workspace の Attribute（IdoHyoji.YUKOU_ATTRIBUTE）にも置く
-- - 着いたサーバーは、最初に着いた人の切符で試行（shiko）・ステージ・期待メンバー・リーダーを決め、後から着いた人の切符を
--   それと照らす（ShutsugekiIdo.shogo）。照合の合った期待メンバーの全員とリーダーがそろったら出撃する。
--   Config.Ido.TochakuKigen 秒でそろわなければ、着いた人だけでは始めずに中止する（Chushi。#190 の PM判断 2026-11-14）。
--   待っている間に照合の合わない人（切符なし・別の試行・中身の違う切符・期待メンバーでない人）が着いても中止する。
--   中止は戻らない。このサーバーではもう出撃を受け付けず（TochakuChushi）、着いた人はロビーのフェーズのまま残る。
--   強制の帰還、追っての送り、報酬と記録の書き込みはしない
-- - 中止の後は、着いた各人が本人だけで公開ロビーへ帰る（Remotes.KobetsuKikan。決まりは ReplicatedStorage.Shared.KobetsuKikan。
--   #190 の PM判断 2026-11-14）。リーダーかどうかも切符の照合も見ず、元リーダーの到着もほかの人の承認も待たない。
--   移すのは頼んだ本人だけで、リーダーが全員を移す帰還（ReturnToLobby）は中止の間は受け付けない。
--   送る前に本人の記録の読み込みと書き込みを見て（読み込めていない記録を保存済みとみなさない）、済まなければ移さずに理由を知らせる。
--   読み込めなかった記録は、頼まれるたびに読み直しを始める。試行・連打の抑止・結果は人ごとに持ち、ほかの人の試行に触らない
-- - 2人以上が実際に着くときの確認と、保存と読み込みの重なりは未確認（#185 の分割案 6・7）

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage.Shared.Config)
local IdoHyoji = require(ReplicatedStorage.Shared.IdoHyoji)
local KobetsuKikan = require(ReplicatedStorage.Shared.KobetsuKikan)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local PlayerStore = require(script.Parent.Parent.PlayerStore)
local SentoHantei = require(script.Parent.Parent.SentoHantei)
local PartyService = require(script.Parent.PartyService)
local SelectionService = require(script.Parent.SelectionService)
local StageService = require(script.Parent.StageService)

local IdoService = {}

-- 送っている最中の1回分。メンバーの誰かが残っている間だけ持つ
type Okuri = {
	members: { Player },
	options: TeleportOptions,
	placeId: number,
	-- 同じサーバーの中の今までの動きへ落とす
	otosu: () -> (),
	-- TeleportInitFailed でやり直した回数
	kaisu: number,
	-- 終わったか（全員が出たか、落としたか）
	owari: boolean,
	-- 試行の番号（このサーバーで 1 から増える）。クライアントが知らせを対応付ける
	ban: number,
	shurui: IdoHyoji.Shurui,
	-- 落としたときにメンバーがいる場所
	basho: IdoHyoji.Basho,
	-- 記録の書き込みを待った秒（待ちが終わってから）
	hozon: number?,
	-- 保存の待ちが済んで、移動を呼び出す段階に入ったか（入る前の初期化の失敗の知らせは、前の試行のものなので読まない）
	yonda: boolean,
	-- 中止の後の、本人だけの帰還か（members は 1 人。記録の読み込みも見て、終わりを人ごとに残す）
	kobetsu: boolean,
}

-- 中止の後の本人だけの帰還の、人ごとの記録（確認用と、連打の抑止）
type Kobetsu = {
	name: string,
	-- 受け付けた回数（新しい試行）、今の試行にまとめた回数、断った回数と最後の理由
	uketa: number,
	matometa: number,
	kotowatta: number,
	kyohi: string?,
	-- 最後の試行の番号と進み。Machi は記録の待ち、Okutta は移動を呼んだ、ほかは移れなかった理由
	ban: number?,
	kekka: string?,
	-- 最後の試行で、送る前に見た記録の様子（最初に見たもの）
	kiroku: string?,
	-- 最後の試行を受け付けたとき（読み直しを始める前）の、読み込みの世代の合計（PlayerStore.yomiSedai）
	sedai: number?,
	-- 最後の試行で、移動の呼び出しに渡した相手（名前）
	saki: string?,
	-- 最後の試行が終わった（移れなかった）時刻（os.clock）
	owatta: number?,
}

-- 着いたサーバーの、切符からの出撃の進み
type Tochaku = {
	kippu: ShutsugekiIdo.Kippu,
	-- 最初の人が着いた時刻（os.clock）
	hajime: number,
	-- Machi は到着の待ちと選び直しの途中、Hajimeta は出撃した、Akirameta は全員そろったが選び直しが期限まで通らなかった、
	-- Yameta は先にロビー以外のフェーズになっていた、Chushi は期待メンバーがそろわずに中止した（戻らない）
	jotai: Jotai,
	-- 最後に断られた理由
	kyohi: string?,
	-- 照合の合った切符で着いた人（UserId から）
	atta: { [number]: boolean },
	-- 中止の理由。Kigen は期限までにそろわなかった、Fuitchi は待っている間に照合の合わない人が着いた
	chushi: ("Kigen" | "Fuitchi")?,
	-- 中止したときの、着いていた数
	chushiTsuita: number?,
	-- 照合の合わなかった回数と、最後の照合（UserId:結果@そのときの進み）
	fuitchi: number,
	shogo: string?,
}

type Jotai = "Machi" | "Hajimeta" | "Akirameta" | "Yameta" | "Chushi"

-- 窓口で上書きした経路の旗。nil なら Config のまま
local yukouOverride: boolean? = nil
-- 窓口で上書きした出撃の送り先の PlaceId（失敗の確認用）。nil なら今の Place
local sakiOverride: number? = nil
-- 窓口で上書きした帰還の送り先の PlaceId（失敗の確認用）。nil なら今の Place
local kikanSakiOverride: number? = nil
-- 窓口で決めた確認用の切符。Member は来ない人を足し、Stage は存在しないステージにする。nil なら選択のまま
local nise: ("Member" | "Stage")? = nil
-- 最後に送ったときに、記録の書き込みを待った秒と、その結果（Kaketa は書けて送った、Shippai・Jikangire は送らなかった）
local hozonMatta: number? = nil
local hozonKekka: ShutsugekiIdo.Hozon? = nil
-- 窓口で、移動の呼び出しを止めているか（送ったまま残ったときの時間切れ IdoKigen と、接続の表示の確認用）
local tome = false
-- 送っている最中の人（UserId から）
local idoChu: { [number]: Okuri } = {}
-- 同じサーバーの中の動きへ落とした回数と、最後の理由
local otoshita = 0
local otoshitaRiyu: string? = nil
-- 試行の数（出撃と帰還。試行の番号にも使う）。記録の待ちで送らなかった試行でも増えるので、実際に送った人数や
-- 移動の成功数ではない
local okutta = 0
-- 移動（TeleportAsync）を呼んだ回数（TeleportInitFailed からの呼び直しも、呼び出しが例外になったときも数える。
-- 人数や移動の成功数ではない）と、窓口（SetIdoTome）で止めていて呼ばなかった回数
local yondaKazu = 0
local tometaKazu = 0
-- 最後に置いた知らせ（確認用）
local saigoTsuchi: string? = nil
-- 最後に帰還の試行が終わった（送れずに落とした）時刻（os.clock）。直後のロビーからの帰還を受け付けない（IdoHyoji.modoruMachi）
local kikanOwatta: number? = nil
-- ロビーからの帰還を、前の試行が終わった直後なので受け付けなかった回数（確認用）
local modoruKotowatta = 0
local tochaku: Tochaku? = nil
-- 切符のとおりに出撃している最中か（待っている間の出撃のうち、これだけを通す）
local jidoChu = false
-- 窓口で作った確認用の到着の待ちの数（試行の名前に使う）
local mogiBan = 0
-- 入ったときに読んだ切符の種類（UserId から。確認用）
local kippuShurui: { [number]: string } = {}
-- 中止の後の本人だけの帰還の記録（UserId から。サーバーの間は残す）
local kobetsu: { [number]: Kobetsu } = {}
-- 最後に移動の呼び出しに渡した相手（試行の番号と名前。確認用。窓口で呼び出しを止めている間も残す）
local saigoSaki: string? = nil
-- 窓口の、記録の様子の見せかけを戻す予定（新しい予定で古い予定を捨てる）
local mogiKirokuToken = 0
local rejectedRemote: RemoteEvent? = nil

-- 戦闘のサーバーか（決めるのは SentoHantei）
function IdoService.isSento(): boolean
	return SentoHantei.isSento()
end

local function yukou(): boolean
	return if yukouOverride ~= nil then yukouOverride else ShutsugekiIdo.hata(RunService:IsStudio())
end

-- 経路の旗を workspace の Attribute に置く（クライアントが、押した直後から読み込み表示を出すかを決める）
local function yukouOku()
	workspace:SetAttribute(IdoHyoji.YUKOU_ATTRIBUTE, yukou())
end

-- 送っている組のメンバーに、進みを知らせる（Player の Attribute。残っている人にだけ）
local function shiraseru(okuri: Okuri, dan: IdoHyoji.TsuchiDan, riyu: IdoHyoji.Riyu?)
	local text = IdoHyoji.kaku({
		ban = okuri.ban,
		shurui = okuri.shurui,
		dan = dan,
		riyu = riyu,
		basho = if dan == "Shippai" then okuri.basho else nil,
		kaisu = okuri.kaisu,
		hozon = okuri.hozon,
	})
	saigoTsuchi = text
	for _, member in okuri.members do
		if member.Parent then
			member:SetAttribute(IdoHyoji.ATTRIBUTE, text)
		end
	end
end

-- 送るのをやめて、同じサーバーの中の今までの動きへ落とす。hyoji は画面に出す理由
local function otosu(okuri: Okuri, riyu: string, hyoji: IdoHyoji.Riyu)
	if okuri.owari then
		return
	end
	okuri.owari = true
	if okuri.kobetsu then
		-- 本人だけの帰還の終わりは、人ごとに残す（ほかの人の帰還を抑えない）
		local kiroku = kobetsu[okuri.members[1].UserId]
		if kiroku and kiroku.ban == okuri.ban then
			kiroku.kekka = hyoji
			kiroku.owatta = os.clock()
		end
	elseif okuri.shurui == "Kikan" then
		kikanOwatta = os.clock()
	end
	-- 落とした先のフェーズの変化より先に、理由と今いる場所を知らせる
	shiraseru(okuri, "Shippai", hyoji)
	for _, member in okuri.members do
		if idoChu[member.UserId] == okuri then
			idoChu[member.UserId] = nil
		end
	end
	otoshita += 1
	otoshitaRiyu = riyu
	warn(`IdoService: 移動できなかったので、同じサーバーの中で続ける（{riyu}）`)
	okuri.otosu()
end

-- 本人の記録の様子（すべての記録の読み込みと書き込みをまとめたもの）
local function kirokuOf(player: Player): KobetsuKikan.Kiroku
	return KobetsuKikan.kiroku(
		PlayerStore.yomikomi(player),
		PlayerStore.kakikomiChu(player),
		PlayerStore.mihozon(player)
	)
end

local function teleport(okuri: Okuri, players: { Player })
	local names = {}
	for _, player in players do
		table.insert(names, player.Name)
	end
	saigoSaki = `{okuri.ban}:{table.concat(names, "+")}`
	if okuri.kobetsu then
		local kiroku = kobetsu[okuri.members[1].UserId]
		if kiroku and kiroku.ban == okuri.ban then
			kiroku.kekka = "Okutta"
			kiroku.saki = table.concat(names, "+")
		end
	end
	if tome then
		-- 窓口で止めている。呼ばずに、送ったまま残ったときと同じにする
		tometaKazu += 1
		return
	end
	yondaKazu += 1
	local ok, message = pcall(function()
		TeleportService:TeleportAsync(okuri.placeId, players, okuri.options)
	end)
	if not ok then
		otosu(okuri, `TeleportAsync: {tostring(message)}`, "Teleport")
	end
end

-- members を options の先へ送る。失敗したら otosuFn を呼ぶ。basho は、失敗したときにメンバーがいる場所
local function okuru(
	members: { Player },
	placeId: number,
	options: TeleportOptions,
	otosuFn: () -> (),
	shurui: IdoHyoji.Shurui,
	basho: IdoHyoji.Basho,
	kobetsuKa: boolean?
): Okuri
	okutta += 1
	local okuri: Okuri = {
		members = members,
		options = options,
		placeId = placeId,
		otosu = otosuFn,
		kaisu = 0,
		owari = false,
		ban = okutta,
		shurui = shurui,
		basho = basho,
		hozon = nil,
		yonda = false,
		kobetsu = kobetsuKa == true,
	}
	for _, member in members do
		idoChu[member.UserId] = okuri
	end
	task.spawn(function()
		-- 送る人の記録の書き込みが済むのを待つ。上限が来ても書けていなければ送らない（着いた先が古い記録で始めるのを避ける。#192）
		local hajime = os.clock()
		-- 2 つ目は、送らないときに画面に出す理由
		local function hozon(): (ShutsugekiIdo.Hozon, IdoHyoji.Riyu?)
			if okuri.kobetsu then
				-- 本人だけの帰還は、記録の読み込みも見る（読み込めていない記録を保存済みとみなさない。#190）
				local machi = KobetsuKikan.matsu(kirokuOf(members[1]), os.clock() - hajime)
				if machi == "Okuru" then
					return "Kaketa", nil
				elseif machi == "Matsu" then
					return "Matsu", nil
				end
				return if machi == "HozonShippai" or machi == "YomikomiShippai" then "Shippai" else "Jikangire", machi
			end
			local chu, shippai = false, false
			for _, member in members do
				if member.Parent then
					chu = chu or PlayerStore.kakikomiChu(member)
					shippai = shippai or PlayerStore.mihozon(member)
				end
			end
			local kekka = ShutsugekiIdo.hozon(chu, shippai, os.clock() - hajime)
			return kekka,
				if kekka == "Shippai" then "HozonShippai" elseif kekka == "Jikangire" then "HozonJikangire" else nil
		end
		-- 待っている間に知らせる段階。本人だけの帰還で、記録の読み込みの途中なら読み込みの待ち、ほかは保存の待ち
		-- （覆いの文を分ける。#190 の PM判断 2026-11-14 14:54）
		local function machiDan(): IdoHyoji.TsuchiDan
			return if okuri.kobetsu and kirokuOf(members[1]) == "YomikomiChu" then "Yomikomi" else "Hozon"
		end
		local kekka, riyu = hozon()
		-- 書けたと分かった時刻（幕だけを待つ秒は、保存の待ちに数えない）
		local kimatta = os.clock()
		local shiraseta: IdoHyoji.TsuchiDan? = nil
		-- 出撃は、書けていても一枚絵の幕が閉まり切るまで待つ（#606）。待つ間に始まった書き込みも見るよう、同じ所で待つ
		while
			not okuri.owari
			and (
				kekka == "Matsu"
				or kekka == "Kaketa" and ShutsugekiIdo.makuMachi(okuri.shurui == "Shutsugeki", os.clock() - hajime)
			)
		do
			-- 待つときだけ知らせる（待たない帰還は、すぐ接続へ進む）。待つ間に読み込みと保存が入れ替わったら、知らせ直す
			local dan = machiDan()
			if dan ~= shiraseta then
				shiraseta = dan
				shiraseru(okuri, dan)
			end
			task.wait(0.1)
			local mae = kekka
			kekka, riyu = hozon()
			if mae == "Matsu" then
				kimatta = os.clock()
			end
		end
		hozonMatta = kimatta - hajime
		hozonKekka = kekka
		okuri.hozon = hozonMatta
		if okuri.owari then
			return
		end
		if kekka ~= "Kaketa" then
			otosu(okuri, if okuri.kobetsu then `Kobetsu{riyu}` else `Hozon{kekka}`, riyu or "HozonJikangire")
			return
		end
		local iru: { Player } = {}
		for _, member in members do
			if member.Parent then
				table.insert(iru, member)
			end
		end
		if okuri.owari or #iru == 0 then
			return
		end
		okuri.yonda = true
		shiraseru(okuri, "Setsuzoku")
		teleport(okuri, iru)
		-- 呼び出しが成功しても、知らせなしに残ることがある。期限が来ても残っていたら落とす
		task.wait(Config.Ido.IdoKigen)
		otosu(okuri, "IdoKigen", "IdoKigen")
	end)
	return okuri
end

local function isIdoChu(members: { Player }): boolean
	for _, member in members do
		if idoChu[member.UserId] then
			return true
		end
	end
	return false
end

-- 切符に載せる、メンバーの今の選択
local function memberListOf(members: { Player }): { ShutsugekiIdo.Member }
	local list: { ShutsugekiIdo.Member } = {}
	for _, member in members do
		table.insert(list, {
			id = member.UserId,
			chara = SelectionService.getCharacter(member),
			hikei = SelectionService.getHikei(member),
		})
	end
	return list
end

-- 帰還の切符から、その人の選択の控えを渡す（#603）。切符はクライアントが作り変えられるが、控えは次に組へ入った時に選択の決まりを
-- 通して戻すだけなので、公開サーバーでも読む
local function modosuHikae(player: Player, kippu: ShutsugekiIdo.Kippu)
	local member = ShutsugekiIdo.memberOf(kippu, player.UserId)
	if kippu.shurui == "Kikan" and member then
		SelectionService.setHikae(player, { stage = kippu.stage, chara = member.chara, hikei = member.hikei })
	end
end

-- 出撃の切符を作る。窓口で確認用の切符を決めていたら、来ない人を足すか、存在しないステージにする
local function kippuOf(stageId: string, members: { Player }, leader: number?): ShutsugekiIdo.Kippu
	local list = memberListOf(members)
	if nise == "Member" and #list < Config.Party.MaxMembers then
		table.insert(list, { id = 1, chara = nil, hikei = {} })
	end
	-- 試行の名前は送るたびに新しく作る（予約サーバーの ID とは別の値。切符はクライアントから見える）
	return ShutsugekiIdo.shutsugekiKippu(
		if nise == "Stage" then "NaiStage" else stageId,
		list,
		leader,
		HttpService:GenerateGUID(false)
	)
end

-- 出撃を予約サーバーへ送る。送ったら（送っている最中も）true、同じサーバーで始めるなら false
local function okuruShutsugeki(_player: Player, members: { Player }, stageId: string, koko: () -> ()): boolean
	if isIdoChu(members) then
		return true
	end
	if not ShutsugekiIdo.okuruBeki(yukou(), SentoHantei.isSento(), #members) then
		return false
	end
	local options = Instance.new("TeleportOptions")
	-- 予約サーバーの ID はサーバーで作る。新しい ID の最初の移動でサーバーができる
	options.ReservedServerId = HttpService:GenerateGUID(false)
	options:SetTeleportData(kippuOf(stageId, members, nil) :: any)
	okuru(members, sakiOverride or game.PlaceId, options, koko, "Shutsugeki", "Koko")
	return true
end

-- 募集の組（#188）の出撃を戦闘のサーバーへ送る。人数を問わず送り、送れなかったら shippai を呼ぶ（ロビーのサーバーでは戦わない）。
-- 組のリーダーを切符に載せ、着いたサーバーでもリーダーにする
local function okuruKumi(player: Player, members: { Player }, stageId: string, shippai: () -> ())
	if isIdoChu(members) then
		return
	end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false)
	options:SetTeleportData(kippuOf(stageId, members, player.UserId) :: any)
	okuru(members, sakiOverride or game.PlaceId, options, shippai, "Shutsugeki", "Lobby")
end

-- 戦闘のサーバーから公開サーバーへ帰す。送ったら（送っている最中も）true、同じサーバーのロビーへ戻すなら false。
-- ロビーのフェーズからの帰還（帰還に失敗してこのサーバーのロビーに残った人の「公開ロビーへ戻る」。#187 の PM判断 2026-11-12）は、
-- リーダーが押したときだけ、切符からの出撃を待っている間でなければ受け付ける（IdoHyoji.modoreru）。
-- 押し直しは新しい試行（新しい番号）になり、保存の待ちからやり直す。送っている最中の重なりは今の試行にまとめる。
-- 前の帰還の試行が終わってから Config の Ido 節の ModoruMachi 秒は受け付けない（リザルトからの帰還には掛けない）
local function okuruKikan(player: Player, members: { Player }, koko: () -> ()): boolean
	if isIdoChu(members) then
		return true
	end
	if not SentoHantei.isSento() or #members == 0 then
		return false
	end
	local phase = PartyService.getPhase()
	if phase == "Lobby" then
		local current = tochaku
		local machi = current ~= nil and current.jotai == "Machi"
		-- 出撃を中止した後は、リーダーが全員を移す帰還を受け付けない（各自が本人だけで帰る。okuruKobetsu）
		local chushi = current ~= nil and KobetsuKikan.chushi(current.jotai)
		if not IdoHyoji.modoreru(true, phase, PartyService.getLeader() == player, machi, chushi) then
			return false
		end
		-- 前の帰還の試行が終わった直後は受け付けない（すぐ失敗する送り先への連打で試行を重ねない。ボタンも同じ秒だけ送らない）
		if IdoHyoji.modoruMachi(kikanOwatta, os.clock()) then
			modoruKotowatta += 1
			return false
		end
	end
	local options = Instance.new("TeleportOptions")
	options:SetTeleportData(ShutsugekiIdo.kikanKippu(StageService.tsugiStage(), memberListOf(members)) :: any)
	okuru(members, kikanSakiOverride or game.PlaceId, options, koko, "Kikan", "ImaLobby")
	return true
end

local function kobetsuOf(player: Player): Kobetsu
	local kiroku = kobetsu[player.UserId]
	if not kiroku then
		kiroku = { name = player.Name, uketa = 0, matometa = 0, kotowatta = 0 }
		kobetsu[player.UserId] = kiroku
	end
	return kiroku
end

-- 着いたサーバーが出撃を中止した後に、taisho を本人だけで公開ロビーへ帰す（#190 の PM判断 2026-11-14）。yokyu は頼んだ人で、
-- taisho と違えば断る（Remote からは、いつも同じ人）。受け付けるかは KobetsuKikan.uketsuke が決め、送る前の記録の待ちは
-- 今までの帰還と同じ okuru を通る（記録の読み込みも見る）。送っている最中の重なりは今の試行にまとめ、新しく送らない。
-- 選択・フェーズ・パーティー・報酬・記録は変えない。送れなかったら本人に理由を知らせ、本人は押し直せる
local function okuruKobetsu(yokyu: Player, taisho: Player): KobetsuKikan.Uketsuke
	local kiroku = kobetsuOf(yokyu)
	local mae = if yokyu == taisho then kiroku else kobetsu[taisho.UserId]
	local current = tochaku
	local uketsuke = KobetsuKikan.uketsuke({
		sento = SentoHantei.isSento(),
		phase = PartyService.getPhase(),
		jotai = if current then current.jotai else nil,
		yokyu = yokyu.UserId,
		taisho = taisho.UserId,
		iru = taisho.Parent ~= nil,
		soshinChu = idoChu[taisho.UserId] ~= nil,
		owatta = if mae then mae.owatta else nil,
		now = os.clock(),
	})
	if uketsuke == "Matomeru" then
		kiroku.matometa += 1
		return uketsuke
	elseif uketsuke ~= "Ukeru" then
		kiroku.kotowatta += 1
		kiroku.kyohi = uketsuke
		return uketsuke
	end
	kiroku.uketa += 1
	kiroku.kiroku = kirokuOf(taisho)
	kiroku.kekka = "Machi"
	kiroku.saki = nil
	kiroku.sedai = PlayerStore.yomiSedai(taisho)
	-- 読み込めなかった記録があれば、読み直しを始める（済むまでは読み込みの途中として待つ）
	PlayerStore.yominaosu(taisho)
	local options = Instance.new("TeleportOptions")
	-- 選び直す前に中止していれば、出撃の切符の選択をそのまま持ち帰る
	local kippu = if current then current.kippu else nil
	local erabi = if kippu then ShutsugekiIdo.memberOf(kippu, taisho.UserId) else nil
	options:SetTeleportData(
		ShutsugekiIdo.kikanKippu(
			if kippu then kippu.stage else SelectionService.getStage(),
			if erabi then { erabi } else memberListOf({ taisho })
		) :: any
	)
	-- 番号は okuru が決める（次の番号）。okuru は記録の待ちを同じ呼び出しの中で始め、すぐ終わることもあるので、先に残す
	kiroku.ban = okutta + 1
	okuru({ taisho }, kikanSakiOverride or game.PlaceId, options, function() end, "Kikan", "ImaLobby", true)
	return uketsuke
end

-- Remotes.KobetsuKikan。引数を持たない（届いた引数は読まない）。移すのは送った本人だけ
local function onKobetsuKikan(player: Player)
	local uketsuke = okuruKobetsu(player, player)
	local remote = rejectedRemote
	if remote and KobetsuKikan.kotowatta(uketsuke) then
		remote:FireClient(player, KobetsuKikan.REJECT)
	end
end

local function onTeleportInitFailed(player: Player, result: Enum.TeleportResult, message: string)
	local okuri = idoChu[player.UserId]
	-- 保存を待っている試行には当てない（終わった前の試行の遅れた知らせで、保存の待ちを飛ばして送らないように。
	-- 同じサーバーから帰還を押し直せるので起こりうる）
	if not okuri or okuri.owari or not okuri.yonda then
		return
	end
	if not ShutsugekiIdo.yarinaosu(okuri.kaisu) then
		otosu(okuri, `TeleportInitFailed: {result.Name} {message}`, "InitFailed")
		return
	end
	okuri.kaisu += 1
	shiraseru(okuri, "Setsuzoku")
	task.wait(Config.Ido.YarinaoshiMachi)
	if okuri.owari or player.Parent == nil then
		return
	end
	teleport(okuri, { player })
end

-- 切符のメンバーのうち、照合の合った切符で着いていて、待機中でない人（切符の順）
local function tsuitaMembers(current: Tochaku): { Player }
	local result = {}
	for _, member in current.kippu.members or {} do
		local player = Players:GetPlayerByUserId(member.id)
		if
			player
			and current.atta[member.id]
			and PartyService.isMember(member.id)
			and not PartyService.isWaiting(player)
		then
			table.insert(result, player)
		end
	end
	return result
end

-- 切符のとおりに選び直して出撃する。通ったら nil、断られたら理由を返す。選択の決まりは飛ばさない
local function erabu(kippu: ShutsugekiIdo.Kippu, tsuita: { Player }): SelectionRules.Reject?
	local leader = PartyService.getLeader()
	if not leader then
		return "NotLeader"
	end
	if SelectionService.getStage() ~= kippu.stage then
		local reject = SelectionService.selectStage(leader, kippu.stage :: string)
		if reject then
			return reject
		end
	end
	for _, player in tsuita do
		local member = ShutsugekiIdo.memberOf(kippu, player.UserId) :: ShutsugekiIdo.Member
		if member.chara and SelectionService.getCharacter(player) ~= member.chara then
			local reject = SelectionService.selectCharacter(player, member.chara)
			if reject then
				return reject
			end
		end
		local kotowari = SelectionService.sashikaeHikei(player, member.hikei)
		if kotowari then
			return kotowari
		end
	end
	-- 待っている間の出撃は、ここからの呼び出しだけを通す。例外は断られたのと同じに扱い、選び直しの期限（ErabiKigen）で
	-- あきらめる（待ちのまま止まると、出撃も「公開ロビーへ戻る」も断り続けて、着いた人の出口が無くなる）
	jidoChu = true
	local ok, reject = pcall(StageService.shutsugeki, leader, nil, nil, true)
	jidoChu = false
	if not ok then
		warn(`IdoService: 切符からの出撃で例外（{tostring(reject)}）`)
		return "NotLobby"
	end
	return reject
end

local function setJotai(current: Tochaku, jotai: Jotai)
	current.jotai = jotai
	workspace:SetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE, jotai)
end

-- 出撃を中止する（待っている間だけ。戻らない）。変えるのは進みと workspace の Attribute だけで、フェーズ・選択・記録には触らない。
-- 着いた人はロビーのフェーズのまま残り、クライアントは Attribute を見て覆いを外し、理由と今いる場所の文を出す
local function chushiSuru(current: Tochaku, riyu: "Kigen" | "Fuitchi", tsuita: number)
	if current.jotai ~= "Machi" then
		return
	end
	current.chushi = riyu
	current.chushiTsuita = tsuita
	setJotai(current, "Chushi")
	warn(
		`IdoService: 期待メンバーがそろわなかったので、出撃を中止した（{riyu}。着いた {tsuita}/{#(current.kippu.members or {})}）`
	)
end

-- 切符のリーダーが着いているか。リーダーの無い切符（1人の出撃）は true
local function leaderTsuita(current: Tochaku, tsuita: { Player }): boolean
	local leader = current.kippu.leader
	if not leader then
		return true
	end
	for _, player in tsuita do
		if player.UserId == leader then
			return true
		end
	end
	return false
end

-- 着いた人の切符を、最初に着いた人の切符と照らす。合えば到着に数える。待っている間に合わない人が着いたら中止する。
-- 出撃した後と中止した後は、数えるだけで何も始めない（遅れて着いた人は、今までの途中参加の待機か、ロビーのフェーズに残る）
local function ukeru(current: Tochaku, userId: number, kippu: ShutsugekiIdo.Kippu?): ShutsugekiIdo.Shogo
	local kekka = ShutsugekiIdo.shogo(current.kippu, kippu, userId)
	current.shogo = `{userId}:{kekka}@{current.jotai}`
	if kekka == "Au" then
		current.atta[userId] = true
		return kekka
	end
	current.atta[userId] = nil
	current.fuitchi += 1
	chushiSuru(current, "Fuitchi", #tsuitaMembers(current))
	return kekka
end

-- 人が押した出撃を断る理由（StageService に渡す）。中止の後と、待っている間の IdoService 以外からの出撃
local function shutsugekiTome(): SelectionRules.Reject?
	local current = tochaku
	return ShutsugekiIdo.shutsugekiTome(if current then current.jotai else nil, jidoChu)
end

-- 着いたサーバーで、切符のメンバーを待ち、選び直して出撃する
local function runTochaku(current: Tochaku)
	while true do
		if current.jotai ~= "Machi" or tochaku ~= current then
			-- 照合の合わない人が着いて中止したか、窓口で作り直した
			return
		end
		if PartyService.getPhase() ~= "Lobby" then
			setJotai(current, "Yameta")
			return
		end
		local keika = os.clock() - current.hajime
		local tsuita = tsuitaMembers(current)
		local handan =
			ShutsugekiIdo.tochaku(#(current.kippu.members or {}), #tsuita, leaderTsuita(current, tsuita), keika)
		if handan == "Chushi" then
			chushiSuru(current, "Kigen", #tsuita)
			return
		end
		if handan == "Hajimeru" then
			local reject = erabu(current.kippu, tsuita)
			if not reject then
				setJotai(current, "Hajimeta")
				return
			end
			current.kyohi = reject
			if not ShutsugekiIdo.erabinaosu(keika) then
				setJotai(current, "Akirameta")
				warn(
					`IdoService: 切符のとおりに出撃できなかった（{reject}）。ロビーの画面に任せる`
				)
				return
			end
		end
		task.wait(Config.Ido.ErabiMachi)
	end
end

-- 最初に着いた人の切符で、到着の待ちを作る。susumeru は確認用に進めておく秒、userId は切符を持って着いた人
local function hajimeru(kippu: ShutsugekiIdo.Kippu, susumeru: number, userId: number): Tochaku
	local current: Tochaku = {
		kippu = kippu,
		hajime = os.clock() - susumeru,
		jotai = "Machi",
		kyohi = nil,
		atta = {},
		chushi = nil,
		chushiTsuita = nil,
		fuitchi = 0,
		shogo = nil,
	}
	tochaku = current
	-- 送った組のリーダーを、着いた順に依らずリーダーにする（着いていなければ、着いた人の中で決まる）。
	-- リーダーの無い切符は上書きを外す
	PartyService.setLeaderOverride(kippu.leader)
	setJotai(current, "Machi")
	-- 最初の人も自分の切符で照らす（自分が期待メンバーにいない切符なら、ここで中止する）
	ukeru(current, userId, kippu)
	task.spawn(runTochaku, current)
	return current
end

local function onPlayerAdded(player: Player)
	if not SentoHantei.yomuServer() then
		-- 本番の公開サーバーは出撃の切符を読まない。帰還の切符の控えだけを受け取る
		local data = player:GetJoinData()
		local kikan = if data.SourceGameId == game.GameId then ShutsugekiIdo.yomu(data.TeleportData) else nil
		if kikan then
			modosuHikae(player, kikan)
		end
		return
	end
	local kippu = SentoHantei.miru(player)
	kippuShurui[player.UserId] = if kippu then kippu.shurui else "Nashi"
	if kippu then
		modosuHikae(player, kippu)
	end
	local current = tochaku
	if current then
		-- 最初に着いた人の切符と照らす（遅れて着いた人、入り直した人、別の切符の人）
		ukeru(current, player.UserId, kippu)
	elseif SentoHantei.isSento() and kippu and kippu.shurui == "Shutsugeki" then
		hajimeru(kippu, 0, player.UserId)
	end
end

local function onPlayerRemoving(player: Player)
	kippuShurui[player.UserId] = nil
	local current = tochaku
	if current then
		-- 入り直したら、もう一度切符を照らす
		current.atta[player.UserId] = nil
	end
	local okuri = idoChu[player.UserId]
	if not okuri then
		return
	end
	idoChu[player.UserId] = nil
	for _, member in okuri.members do
		if idoChu[member.UserId] == okuri then
			return
		end
	end
	-- 全員が出た
	okuri.owari = true
end

-- 到着の待ちの状態の 1 行（DumpIdo）
local function tochakuBun(current: Tochaku): string
	local tsuita = tsuitaMembers(current)
	return string.format(
		"%s(%s,%.1fs,kyohi=%s,tsuita=%d/%d,leader=%s,shiko=%s,chushi=%s,fuitchi=%d,shogo=%s)",
		current.jotai,
		tostring(current.kippu.stage),
		os.clock() - current.hajime,
		current.kyohi or "-",
		-- 中止した後は、中止したときの数
		current.chushiTsuita or #tsuita,
		#(current.kippu.members or {}),
		tostring(leaderTsuita(current, tsuita)),
		current.kippu.shiko or "-",
		current.chushi or "-",
		current.fuitchi,
		current.shogo or "-"
	)
end

-- 窓口の確認用の切符。今いる人と今の選択から作り、ninzu に足りない分は来ない人（UserId 1 から）で埋める
local function mogiKippu(ninzu: number, leaderHoka: boolean, shiko: string): ShutsugekiIdo.Kippu
	local list: { ShutsugekiIdo.Member } = {}
	for _, player in Players:GetPlayers() do
		if #list < ninzu then
			table.insert(list, {
				id = player.UserId,
				chara = SelectionService.getCharacter(player),
				hikei = SelectionService.getHikei(player),
			})
		end
	end
	local iru = #list
	if iru == 0 then
		error("プレイヤーがいない", 0)
	end
	for id = 1, ninzu - iru do
		table.insert(list, { id = id, chara = nil, hikei = {} })
	end
	if leaderHoka and iru >= ninzu then
		error("hoka（来ない人をリーダーにする）は、人数を今いる人より多くする", 0)
	end
	local stage = SelectionService.getStage()
	if not stage then
		error("先にステージを選ぶ（切符に載せる）", 0)
	end
	return ShutsugekiIdo.shutsugekiKippu(stage, list, if leaderHoka then 1 else list[1].id, shiko)
end

-- いる人ごとの、記録の読み込みの様子の 1 行（DumpIdo）。名前の順。名前[読み込みの世代の合計|記録ごとの様子]
local function yomiBun(): string
	local list: { string } = {}
	for _, player in Players:GetPlayers() do
		table.insert(list, `{player.Name}[{PlayerStore.yomiSedai(player)}|{PlayerStore.yomiBun(player)}]`)
	end
	table.sort(list)
	return if #list > 0 then table.concat(list, ",") else "-"
end

-- 中止の後の本人だけの帰還の、人ごとの記録の 1 行（DumpIdo）。名前の順
local function kobetsuBun(): string
	local list: { string } = {}
	for _, kiroku in kobetsu do
		table.insert(
			list,
			string.format(
				"%s(uketa=%d,matometa=%d,kotowatta=%d,kyohi=%s,ban=%s,kiroku=%s,sedai=%s,kekka=%s,saki=%s,machi=%s)",
				kiroku.name,
				kiroku.uketa,
				kiroku.matometa,
				kiroku.kotowatta,
				kiroku.kyohi or "-",
				if kiroku.ban then tostring(kiroku.ban) else "-",
				kiroku.kiroku or "-",
				if kiroku.sedai then tostring(kiroku.sedai) else "-",
				kiroku.kekka or "-",
				kiroku.saki or "-",
				tostring(kiroku.owatta ~= nil and os.clock() - kiroku.owatta < Config.Ido.ModoruMachi)
			)
		)
	end
	table.sort(list)
	return if #list > 0 then table.concat(list, ",") else "-"
end

local function registerDebugCommands()
	DebugCommand.register(
		"SetYoyakuIdo",
		"<on|off|kitei>",
		"出撃を予約サーバーへ送る経路の旗を上書きする（kitei で既定に戻す。既定は本番が Config.Ido.Yukou、Studio が YukouStudio）。上書きはこのサーバーの間だけ。Studio では移動のたびにサーバーが替わるので、帰還した後は打ち直す",
		function(value)
			if value == "on" then
				yukouOverride = true
			elseif value == "off" then
				yukouOverride = false
			elseif value == "kitei" then
				yukouOverride = nil
			else
				error(`on・off・kitei のどれかで指定する（{tostring(value)}）`, 0)
			end
			yukouOku()
			return `予約サーバーへ送る経路は {if yukou() then "有効" else "無効"}`
		end
	)
	DebugCommand.register(
		"SetIdoTome",
		"<on|off>",
		"移動の呼び出し（TeleportAsync）を止める。on の間の出撃と帰還は、接続の表示のまま残り、IdoKigen 秒で同じサーバーの中の動きへ落ちる（送ったまま残ったときの時間切れと、読み込み表示の確認用）。このサーバーの間だけ",
		function(value)
			if value ~= "on" and value ~= "off" then
				error(`on か off で指定する（{tostring(value)}）`, 0)
			end
			tome = value == "on"
			return `移動の呼び出しは {if tome then "止めている" else "止めていない"}`
		end
	)
	DebugCommand.register(
		"SetIdoSaki",
		"<PlaceId|kitei>",
		"出撃の送り先の PlaceId を上書きする（存在しない PlaceId で、移動の失敗から同じサーバーの中の出撃へ落ちるのを確かめる。kitei で今の Place に戻す）",
		function(value)
			if value == "kitei" then
				sakiOverride = nil
				return "出撃の送り先は今の Place"
			end
			sakiOverride = DebugCommand.toNumber(value, "PlaceId")
			return `出撃の送り先は PlaceId {sakiOverride}`
		end
	)
	DebugCommand.register(
		"SetKikanSaki",
		"<PlaceId|kitei>",
		"戦闘のサーバーからの帰還の送り先の PlaceId を上書きする（存在しない PlaceId で、帰還の失敗から同じサーバーのロビーへ落ちるのを確かめる。kitei で今の Place に戻す）",
		function(value)
			if value == "kitei" then
				kikanSakiOverride = nil
				return "帰還の送り先は今の Place"
			end
			kikanSakiOverride = DebugCommand.toNumber(value, "PlaceId")
			return `帰還の送り先は PlaceId {kikanSakiOverride}`
		end
	)
	DebugCommand.register(
		"SetSento",
		"<on|off>",
		"Studio のテストプレイの間、このサーバーを戦闘のサーバーとして扱うかを上書きする（移らずに、戦闘のサーバーのロビーに残った状態を作り、出撃前の画面の「公開ロビーへ戻る」を確かめる）。本番では何もしない",
		function(value)
			if value ~= "on" and value ~= "off" then
				error(`on か off で指定する（{tostring(value)}）`, 0)
			end
			if not SentoHantei.setKakunin(value == "on") then
				return "本番では戦闘のサーバーかを上書きしない"
			end
			return `戦闘のサーバーか {tostring(SentoHantei.isSento())}（Studio のテストプレイの間だけ）`
		end
	)
	DebugCommand.register(
		"SetIdoNise",
		"<Member|Stage|off>",
		"次に送る出撃の切符を確認用にする。Member は来ない人（UserId 1）を足す（着いたサーバーが TochakuKigen 秒待ってから、着いた人だけでは始めずに出撃を中止するのを確かめる）。Stage は存在しないステージにする（着いたサーバーが ErabiKigen 秒であきらめ、覆いが外れて出撃前の画面が出るのを確かめる）。off で選択のままに戻す",
		function(value)
			if value == "Member" or value == "Stage" then
				nise = value
			elseif value == "off" then
				nise = nil
			else
				error(`Member・Stage・off のどれかで指定する（{tostring(value)}）`, 0)
			end
			return `確認用の切符は {nise or "なし"}`
		end
	)
	DebugCommand.register(
		"MogiTochaku",
		"<人数 1〜4|off> [jibun|hoka] [進める秒]",
		"Studio のテストプレイの間、移らずに、着いた戦闘のサーバーの到着の待ちを作る（#190。本番では何もしない）。このサーバーを戦闘のサーバーとして扱い（SetSento on と同じ）、今いる人と今の選択から期待メンバーが <人数> の切符を作って、今いる人がその切符で着いたことにする。足りない分は来ない人（UserId 1 から）で、hoka は来ない人をリーダーにする。人数が今いる人と同じならすぐ出撃し、多ければ TochakuKigen 秒で中止する（進める秒で、最初の人が着いてからの秒を進めておける）。先にステージとキャラクターを選んでおく。off は到着の待ちを消して、戦闘のサーバーの扱いも戻す（中止の後に出撃を試し直すとき）",
		function(value, leader, susumeru)
			if not RunService:IsStudio() then
				return "本番では到着の待ちを作らない"
			end
			if value == "off" then
				tochaku = nil
				workspace:SetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE, nil)
				PartyService.setLeaderOverride(nil)
				SentoHantei.setKakunin(false)
				return "到着の待ちを消した（戦闘のサーバーの扱いも戻した）"
			end
			local ninzu = DebugCommand.toNumber(value, "人数")
			if ninzu % 1 ~= 0 or ninzu < 1 or ninzu > Config.Party.MaxMembers then
				error(`人数は 1〜{Config.Party.MaxMembers}（{tostring(value)}）`, 0)
			end
			if leader ~= nil and leader ~= "jibun" and leader ~= "hoka" then
				error(`リーダーは jibun か hoka（{tostring(leader)}）`, 0)
			end
			if PartyService.getPhase() ~= "Lobby" then
				error(`ロビーのフェーズで使う（今は {PartyService.getPhase()}）`, 0)
			end
			local byo = if susumeru ~= nil then DebugCommand.toNumber(susumeru, "進める秒") else 0
			mogiBan += 1
			local kippu = mogiKippu(ninzu, leader == "hoka", `Mogi-{mogiBan}`)
			SentoHantei.setKakunin(true)
			local saisho = Players:GetPlayers()[1]
			local current = hajimeru(kippu, byo, saisho.UserId)
			-- 今いるほかの人も、同じ切符で着いたことにする
			for _, player in Players:GetPlayers() do
				if player ~= saisho then
					ukeru(current, player.UserId, kippu)
				end
			end
			return `到着の待ちを作った tochaku={tochakuBun(current)}`
		end
	)
	DebugCommand.register(
		"MogiKippu",
		"<onaji|shiko|stage|member|leader|kikan|nashi> [UserId]",
		"MogiTochaku で作った（か、実際に着いて作られた）到着の待ちへ、後から着いた人の切符を照らす処理を通す（#190。Studio のテストプレイの間だけ）。onaji は最初の切符と同じ（遅着・入り直しの重複）、shiko は別の試行、stage は別のステージ、member は期待メンバーが違う、leader はリーダーが違う、kikan は帰還の切符、nashi は切符なし。UserId を省くと最初のプレイヤー（来ない人は 1 から）。待っている間に照合が合わなければ中止する。出撃した後と中止した後は、数えるだけで何も始めない。返すのは照合の結果と、その後の状態",
		function(value, id)
			if not RunService:IsStudio() then
				return "本番では切符を作らない"
			end
			local current = tochaku
			if not current then
				error("到着の待ちが無い（先に MogiTochaku）", 0)
			end
			local saisho = current.kippu
			local userId = if id ~= nil then DebugCommand.toNumber(id, "UserId") else Players:GetPlayers()[1].UserId
			local members = saisho.members or {}
			local kippu: ShutsugekiIdo.Kippu?
			if value == "onaji" then
				kippu = saisho
			elseif value == "shiko" then
				kippu = ShutsugekiIdo.shutsugekiKippu(saisho.stage :: string, members, saisho.leader, "Betsu")
			elseif value == "stage" then
				kippu = ShutsugekiIdo.shutsugekiKippu("NaiStage", members, saisho.leader, saisho.shiko)
			elseif value == "member" then
				local list = table.clone(members)
				table.insert(list, { id = 999, chara = nil, hikei = {} })
				kippu = ShutsugekiIdo.shutsugekiKippu(saisho.stage :: string, list, saisho.leader, saisho.shiko)
			elseif value == "leader" then
				kippu = ShutsugekiIdo.shutsugekiKippu(saisho.stage :: string, members, nil, saisho.shiko)
			elseif value == "kikan" then
				kippu = ShutsugekiIdo.kikanKippu()
			elseif value == "nashi" then
				kippu = nil
			else
				error(
					`onaji・shiko・stage・member・leader・kikan・nashi のどれかで指定する（{tostring(
						value
					)}）`,
					0
				)
			end
			local kekka = ukeru(current, userId, kippu)
			return `shogo={kekka} tochaku={tochakuBun(current)} phase={PartyService.getPhase()}`
		end
	)
	DebugCommand.register(
		"KobetsuKikan",
		"<プレイヤー名> [移す人のプレイヤー名]",
		"Remotes.KobetsuKikan と同じ処理で、着いた戦闘のサーバーが出撃を中止した後（DumpIdo の tochaku が Chushi）に、本人だけを公開ロビーへ帰す（#190。出撃前の画面の中止の欄の「公開ロビーへ戻る」と同じ）。返り値の uketsuke は Ukeru（新しい試行として受け付けた）・Matomeru（送っている最中なので今の試行にまとめた）・Hoka（頼んだ人と移す人が違う。2 つ目の名前を変えたときだけ）・Inai・Sento（戦闘のサーバーでない）・Phase（ロビーのフェーズでない）・Jotai（中止の状態でない）・Machi（本人の前の試行が終わった直後）。続きは DumpIdo の kobetsu と同じ",
		function(name, taishoName)
			local yokyu = DebugCommand.findPlayer(name)
			local taisho = if taishoName ~= nil then DebugCommand.findPlayer(taishoName) else yokyu
			local uketsuke = okuruKobetsu(yokyu, taisho)
			return `uketsuke={uketsuke} kobetsu={kobetsuBun()}`
		end
	)
	DebugCommand.register(
		"MogiKiroku",
		"<off|kakikomi|mihozon|yomikomi|yomishippai> [戻すまでの秒]",
		"Studio のテストプレイの間、サーバーを移る前の記録の検査の返事だけを見せかけにする（#190。本物の記録と保存には触らない。本番では何もしない）。kakikomi は書いている最中、mihozon は保存に失敗した変更が残っている、yomikomi は読み込みの途中、yomishippai は読み込めなかった。全員の、出撃と帰還の送る前の待ちに効く（読み込みを見るのは、中止の後の本人だけの帰還だけ）。秒を付けると、その秒の後に off に戻る（待ってから通る場合の確認）。本物の保存の失敗を作る窓口は無い（SetHozonKoshou は使用保留。docs/kiroku-koshou-shiken.md）",
		function(value, byo)
			local mogi: PlayerStore.Mogi? = nil
			if value == "kakikomi" then
				mogi = "Kakikomi"
			elseif value == "mihozon" then
				mogi = "Mihozon"
			elseif value == "yomikomi" then
				mogi = "YomikomiChu"
			elseif value == "yomishippai" then
				mogi = "YomikomiShippai"
			elseif value ~= "off" then
				error(
					`off・kakikomi・mihozon・yomikomi・yomishippai のどれかで指定する（{tostring(value)}）`,
					0
				)
			end
			local nokori = if byo ~= nil then DebugCommand.toNumber(byo, "戻すまでの秒") else nil
			if not PlayerStore.setMogi(mogi) then
				return "本番では記録の様子を見せかけにしない"
			end
			mogiKirokuToken += 1
			local token = mogiKirokuToken
			if mogi and nokori then
				task.delay(nokori, function()
					if mogiKirokuToken == token then
						PlayerStore.setMogi(nil)
					end
				end)
			end
			return `記録の様子の見せかけは {mogi or "なし"}{if mogi and nokori
				then `（{nokori} 秒で戻す）`
				else ""}`
		end
	)
	DebugCommand.register(
		"DumpIdo",
		"",
		"サーバーを移る経路の状態を返す。sento は戦闘のサーバーか、yukou は経路の旗、keika はサーバーの経過秒、okutta は試行の数（出撃と帰還の試行の番号。記録の待ちで送らなかった試行でも増える。実際に送った人数や移動の成功数ではない）、otoshita は同じサーバーの中の動きへ落とした回数（riyu は最後の理由）、idoChu は送っている最中の人数、kippu は入ったときの切符の種類、tochaku は切符からの出撃の進み（進み(ステージ,最初の人が着いてからの秒,kyohi=最後に断られた理由,tsuita=照合の合った切符で着いている数/期待メンバーの数（中止の後は中止したときの数）,leader=切符のリーダーが着いているか,shiko=試行の名前,chushi=中止の理由（Kigen は期限までにそろわなかった、Fuitchi は待っている間に照合の合わない人が着いた）,fuitchi=照合の合わなかった回数,shogo=最後の照合（UserId:結果@そのときの進み））。進みの Chushi は期待メンバーがそろわずに出撃を中止した状態で、このサーバーではもう出撃を受け付けない）、hozon は最後に送る前に記録の書き込みを待った秒と結果（Kaketa は書けて送った、Shippai は保存に失敗した変更が残って送らなかった、Jikangire は書き終わらずに送らなかった）、tsuchi は最後にメンバーの Attribute（IdoJotai）に置いた知らせ（番号|種類|段階|理由|失敗の後にいる場所|やり直した回数|保存を待った秒。やり直した回数は、その試行で TeleportInitFailed からやり直した合計で、人ごとではない。上限は Config の Ido 節の Yarinaoshi）、tome は移動の呼び出しを止めているか、modoru は最後に帰還の試行が終わってからの秒/その直後なのでロビーからの帰還を受け付けない間か（Config の Ido 節の ModoruMachi 秒）/受け付けなかった回数（試行がまだ無ければ秒は -）、han は読み込み表示の版とプレースの版。saki は最後に移動の呼び出しに渡した相手（試行の番号:名前。SetIdoTome で止めている間も残す）、mogi は記録の様子の見せかけ（MogiKiroku）、kobetsu は中止の後の本人だけの帰還の人ごとの記録（名前(uketa=受け付けた回数,matometa=送っている最中で今の試行にまとめた回数,kotowatta=断った回数,kyohi=最後に断った理由,ban=最後の試行の番号,kiroku=その試行で最初に見た記録の様子（Sumi・Kakikomi・Mihozon・YomikomiChu・YomikomiShippai）,sedai=その試行を受け付けたとき（読み直しを始める前）の読み込みの世代の合計,kekka=進み（Machi は記録の待ち、Okutta は移動を呼んだ、ほかは移れなかった理由）,saki=移動の呼び出しに渡した相手,machi=終わった直後で受け付けない間か)）、yomi はいる人ごとの本物の記録の読み込みの様子（名前[読み込みの世代の合計|記録ごとの 名前:様子/世代/捨てた結果の数/見送った読み直しの数 を + でつないだもの]。様子は Chu（途中）・Atta（読めて記録があった）・Shinki（読めて記録が無かった。正常な新規）・Kowareta（値はあるが記録として読めない）・Kari（読み込めず、仮の空の記録で続けている）・Kaita（読み込めないまま保存できた）・Keshita（窓口で消した）。世代は実際に取りに行った回数で、入室のときの読み込みが 1。見せかけ MogiKiroku は映さない）、yonda は移動（TeleportAsync）を呼んだ回数/SetIdoTome で止めていて呼ばなかった回数（記録の待ちを通って移動の呼び出しまで進んだ数。TeleportInitFailed からの呼び直しも、呼び出しが例外になったときも数える。人数や移動の成功数ではない）",
		function()
			local chu = 0
			for _ in idoChu do
				chu += 1
			end
			local kippu = {}
			for _, player in Players:GetPlayers() do
				table.insert(kippu, `{player.Name}:{kippuShurui[player.UserId] or "-"}`)
			end
			local current = tochaku
			return string.format(
				"sento=%s yukou=%s keika=%.1f okutta=%d otoshita=%d riyu=%s idoChu=%d kippu=%s tochaku=%s phase=%s hozon=%s tsuchi=%s tome=%s modoru=%s han=%d/%d saki=%s mogi=%s kobetsu=%s yomi=%s yonda=%d/%d",
				tostring(SentoHantei.isSento()),
				tostring(yukou()),
				workspace.DistributedGameTime,
				okutta,
				otoshita,
				otoshitaRiyu or "-",
				chu,
				table.concat(kippu, ","),
				if current then tochakuBun(current) else "-",
				PartyService.getPhase(),
				if hozonMatta then string.format("%.1f/%s", hozonMatta, hozonKekka or "-") else "-",
				saigoTsuchi or "-",
				tostring(tome),
				string.format(
					"%s/%s/%d",
					if kikanOwatta then string.format("%.1f", os.clock() - kikanOwatta) else "-",
					tostring(IdoHyoji.modoruMachi(kikanOwatta, os.clock())),
					modoruKotowatta
				),
				IdoHyoji.HAN,
				game.PlaceVersion,
				saigoSaki or "-",
				PlayerStore.getMogi() or "-",
				kobetsuBun(),
				yomiBun(),
				yondaKazu,
				tometaKazu
			)
		end
	)
end

function IdoService.start()
	registerDebugCommands()
	yukouOku()
	StageService.setShutsugekiOkuri(okuruShutsugeki)
	StageService.setKikanOkuri(okuruKikan)
	StageService.setShutsugekiTome(shutsugekiTome)
	StageService.setKumiOkuri(okuruKumi)
	TeleportService.TeleportInitFailed:Connect(onTeleportInitFailed)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	rejectedRemote = remotes:WaitForChild("SelectionRejected") :: RemoteEvent
	-- KobetsuKikan は default.project.json に宣言してある。動いている rojo serve は宣言の追加を拾わないので（開き直すまで
	-- プレースに無い）、無ければここで作る（PartyService の SetKumiJogen と同じ）。宣言が届いた後は何もしない
	local kobetsuRemote = remotes:FindFirstChild(KobetsuKikan.REMOTE)
	if not kobetsuRemote then
		kobetsuRemote = Instance.new("RemoteEvent")
		kobetsuRemote.Name = KobetsuKikan.REMOTE
		kobetsuRemote.Parent = remotes
	end
	(kobetsuRemote :: RemoteEvent).OnServerEvent:Connect(onKobetsuKikan)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return IdoService
