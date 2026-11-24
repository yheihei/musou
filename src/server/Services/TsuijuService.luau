--!strict
-- 助けた人物がパーティのリーダーへ付いてくる（#159 の PM判断 2026-11-20。段の表 Dankai.luau の tsuiju）。
-- 決まりの計算は ReplicatedStorage.Shared.Tsuiju、数値は Config.luau の Tsuiju 節。挙動は仮（リーダーの切断は未定）。
--
-- - 出撃（StageService.started）で、ステージの段の表に tsuiju があれば人物の記録を作り、体を「付いてくる前の拠点」の中心の近くに
--   立たせる（同じ拠点の人物は横へずらす）。ロビーへ戻ったら片付ける。記録は出撃の中で待たずに作り、体は間隔ごとの見直しで
--   出す（拠点がまだ読めない・地面が無い・型紙を組んでいる途中なら次の見直しで試す）ので、きっかけが体より先に来ても取りこぼさない
-- - きっかけは、段が済む（DankaiService.sunda）か、拠点が味方軍に制圧される（KyotenService.seiatsu）。付いてくる状態は、体の
--   Attribute の Tsuiju（true・false）にも書く（クライアントや台詞が読む）
-- - 体は、本番の体が無い仮の役（Characters.luau の kari）なので、上忍の個体と同じく味方軍の下忍の型紙を借りる
--   （JoninKarada.kariKaradaOf・scaleOf、KaradaService.readyBodyOf・scaleBody）。武器は持たせず、頭上に表示名の名札を付ける
--   （Appearance.attachNameTag）。型紙を組めていなければ R15 の仮の見た目（Appearance.createModel）
-- - 近くの敵軍の下忍の個体を間隔ごとに攻撃する（kogeki。Config.luau の Tsuiju 節の Kogeki。#159 の PM判断 2026-11-20 の
--   「立っているだけにしない」の最初の形。上忍・首領は狙わない）。体は workspace.Tsuiju に置き、EnemyService・CombatService の
--   体の表には入れず、軍の Attribute（Gun）も付けないので、プレイヤーと味方軍の攻撃・秘計の当たり判定の対象にはならない
--   （味方の誤射なし）。衝突は味方軍の個体のグループ（CollisionGroups.MIKATAGUN）で、プレイヤーにも両軍の個体にもぶつからない
--   （落石の岩には止まる）
-- - 体力を持つ（#159 の PM判断 2026-11-21。本人「レイ、ゆい、あんね、しおんのどれかが体力ゼロになったら敗北」。Tsuiju 節の
--   Tairyoku）。付いてくる前（拠点で戦っている間）も後も、敵軍の攻撃で減る。入口は ukeru の 1 つだけ
--   - 敵軍の下忍の個体は、単騎の上忍の個体と同じ的（EnemyService.setGoeiProvider）として斬りかかる（プレイヤーも個体戦の相手も
--     持たない個体が、1 人へ Tanki 節の Kogekisha 体まで）。下忍の個体はプレイヤーの近くにしか出ないので、画面の外では減らない
--   - 敵軍の上忍と首領は、この 4 人を狙わない。プレイヤーや味方軍の下忍を狙った型の範囲に入ったときだけ当たる
--     （JoninKotaiService.setGoeiAite）
--   - 体力は記録に持ち、体には持たせない（奈落へ落ちて体を出し直しても戻らない。救出・追従の開始でも回復しない）。体の
--     Attribute の Tairyoku・TairyokuMax と、名札の下の体力バーに写す
--   - 上限の HinshiRate 以下になったら、1 人 1 回だけ、フォルダの Attribute（Tsuiju.HINSHI_ATTRIBUTE）に連番と人物を書く
--     （クライアントが「<名前>が危ない！ 救援を」を出す）
--   - 誰か 1 人が 0 になったら、その人を倒れた状態（歩かない・攻撃しない・的にならない。体の Attribute の Taoreta）にし、
--     守る人物の敗北（ShohaiService.hokoku の GoeiShibo）を、その人の ID を添えて 1 回だけ知らせる。決着の後は減らない
-- - 部隊を付けるステージ（Stages.luau の goeiButai）の人物は、自分の部隊を率いて戦う（#197。butaiSusumeru・hitoSusumeru。
--   決まりは Tsuiju.luau）。部隊が役割と行き先を選び、人物は部隊の位置を陣にして、近くの敵軍の下忍へ自分から近づく。
--   付いてくる状態を切り替えても、体力・部隊・兵数はそのまま持ち越す（部隊は 1 回だけ足す）
-- - 段ごとの目標の表（Dankai.luau の gunMokuhyo）のあるステージ（伊賀2 の新しい配置だけ）では、助けた後の人物はリーダーを
--   追わない（#197 の本人の依頼 2026-11-24「護衛兵みたいな扱いではなく、一個の軍団として、ストーリーに沿った動きをしてほしい。
--   プレイヤーに付き従う必要はない」。mokuhyoOf）。今の段の目標の拠点の自分の持ち場へ、自分の部隊と歩く。部隊は自分の近くへ
--   来た敵軍の部隊と戦い（役割は今までと同じ Kasei・Shugo）、人物はいつも部隊の位置を陣にする。リーダーの近くへ直接移さない
--   （utsushita は増えない）。落ちて出し直すときも自分の部隊の位置へ置く。リーダーから離れても交戦をやめない。
--   助けられる前（自分の拠点を守る）、体力、部隊と兵数、交戦は出撃メンバーが SentoHani 以内の間だけ、閉じた門を越えない、
--   攻撃、守る人物の敗北、首領の同行（ハヤテはリーダーに同行したまま）は変えていない
-- - 追う相手はパーティのリーダー（出撃メンバーの中にいて、生きている）。いない・倒れている間は生きている出撃メンバーの先頭。
--   誰もいなければその場で待つ。間隔ごとに、相手の後ろの人物ごとの位置へ Humanoid:MoveTo で歩く。離れすぎ・高さの違いすぎ・
--   遅れたままのときは、相手の近くへ直接移す
-- - NPC の体では Animate が動かないので、骨の体には待機と走りをサーバーが流し、歩きの加速と減速を寄せる（上忍の個体と同じ。
--   JoninKarada.idoOf・yoseSakiOf、KaradaIdo.yose）
-- - 奈落へ落ちた体は消して、次の見直しで出し直す
--
-- 窓口
-- - DumpTsuiju で、人物ごとの状態・位置・追っている相手・直接移した回数・体力と被ダメージの出どころを JSON で返す
-- - SetTsuiju で、付いてくる状態を手で切り替える
-- - DamageTsuiju で、敵の攻撃と同じ入口から体力を減らす。SetTsuijuTairyoku で、倒れていない人の体力を決まった値にする

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Appearance = require(ReplicatedStorage.Shared.Appearance)
local Characters = require(ReplicatedStorage.Shared.Characters)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Ground = require(ReplicatedStorage.Shared.Ground)
local JoninKarada = require(ReplicatedStorage.Shared.JoninKarada)
local KaradaIdo = require(ReplicatedStorage.Shared.KaradaIdo)
local MotionPlayer = require(ReplicatedStorage.Shared.MotionPlayer)
local Motions = require(ReplicatedStorage.Shared.Motions)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Tsuiju = require(ReplicatedStorage.Shared.Tsuiju)
local Ugoki = require(ReplicatedStorage.Shared.Ugoki)
local CollisionGroups = require(script.Parent.Parent.CollisionGroups)
local Kasanari = require(script.Parent.Parent.Kasanari)
local Vfx = require(script.Parent.Parent.Combat.Vfx)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local DankaiService = require(script.Parent.DankaiService)
local EnemyService = require(script.Parent.EnemyService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KaradaService = require(script.Parent.KaradaService)
local KukakuService = require(script.Parent.KukakuService)
local KyotenService = require(script.Parent.KyotenService)
local MichiShohekiService = require(script.Parent.MichiShohekiService)
local MonService = require(script.Parent.MonService)
local PartyService = require(script.Parent.PartyService)
local ShohaiService = require(script.Parent.ShohaiService)
local StageService = require(script.Parent.StageService)

local TsuijuService = {}

-- 体を置くフォルダ（workspace の下）
TsuijuService.FOLDER = Tsuiju.FOLDER
-- 体の Attribute。付いてくる状態か（true・false）
TsuijuService.ATTRIBUTE = "Tsuiju"

-- 借りる下忍の型紙の軍（付いてくる人物は味方軍）
local GUN = "Mikatagun"
-- 攻撃判定で使う体の水平の半径（スタッド。プレイヤーと同じ）
local KARADA_RADIUS = 1.5

-- 出している体
type Karada = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	-- 骨の体か（待機と走りを流し、歩きを寄せる）
	hone: boolean,
	tracks: { [string]: AnimationTrack },
	-- 流している待機と移動のモーションの項目（Idle・Run）とそのトラック
	ido: string?,
	idoTrack: AnimationTrack?,
	stillSince: number?,
}

type Kiroku = {
	hito: Tsuiju.Hito,
	-- 付いてくる状態か
	tsuiju: boolean,
	-- 付いてくる状態にした理由（Dan・Seiatsu・Madoguchi）
	riyu: string?,
	karada: Karada?,
	-- 体を出せなかった時刻（間を空けて試す）
	shippaiAt: number?,
	-- 追っている相手の名前
	aite: string?,
	-- 向かう位置と、それを決めたときの相手の位置
	saki: Vector3?,
	sakiMoto: Vector3?,
	-- 向かう位置から遅れ始めた時刻
	okureSince: number?,
	-- 相手の近くへ直接移した回数と、体を出し直した回数
	utsushita: number,
	dashinaoshi: number,
	-- 前に攻撃を始めた時刻と、攻撃を始めた回数・当てた回数・とどめを刺した数
	kogekiAt: number?,
	kogekiKazu: number,
	atari: number,
	gekiha: number,
	-- 体力（体ではなくここに持つ。体を出し直しても戻らない）と、0 になって倒れたか、瀕死の合図を出したか
	health: number,
	taoreta: boolean,
	hinshi: boolean,
	-- 受けた回数と、出どころ（TekiHei 敵軍の下忍・Sho 敵軍の上忍と首領・Madoguchi 窓口）ごとの減った量
	ukeKazu: number,
	hidame: { [string]: number },
	-- 人物の部隊（Stages.luau の goeiButai。#159）。足した部隊の ID（足す前は nil）、最後に部隊へ渡した行き先、名札に書く
	-- 残りの兵数（部隊を足す前と、部隊を付けないステージでは nil。全滅したら 0）
	butai: string?,
	butaiSaki: Vector3?,
	heisu: number?,
	-- 部隊の役割（#197。Tsuiju.Yakuwari）と向かっている相手の部隊、人物の陣が部隊の位置か、敵へ近づいているか
	yakuwari: string?,
	butaiAite: string?,
	jinButai: boolean?,
	semeru: boolean?,
	-- 独立した軍団として動いている間の、今目指している拠点の ID（Dankai.luau の gunMokuhyo のステージだけ。#197 の本人の依頼
	-- 2026-11-24）。リーダーを追う間と、助けられる前は nil
	mokuhyo: string?,
}

-- 出撃した時刻（os.clock）。人物の部隊は、ButaiService が出撃の配置を読み終えてから足す（BUTAI_MACHI 秒は待つ）
local startedAt = 0
local BUTAI_MACHI = 1
local stageId: string? = nil
local kirokuList: { Kiroku } = {}
-- 瀕死の合図を出した回数（フォルダの Attribute の連番。サーバーが動いている間、戻さない）
local hinshiKaisu = 0
-- 出撃の通し番号（待つ間に次の出撃へ移った処理を捨てる）
local kai = 0
local folder: Folder? = nil

local function folderOf(): Folder
	local current = folder
	if current and current.Parent == workspace then
		return current
	end
	local created = Instance.new("Folder")
	created.Name = TsuijuService.FOLDER
	created.Parent = workspace
	folder = created
	return created
end

local function kesu(kiroku: Kiroku)
	local karada = kiroku.karada
	kiroku.karada = nil
	if karada then
		karada.model:Destroy()
	end
end

-- 全員の体を消して、記録を空にする
local function katazukeru()
	for _, kiroku in kirokuList do
		kesu(kiroku)
	end
	kirokuList = {}
	stageId = nil
end

-- 体力を体の Attribute と名札の下の体力バーに写す（体が無ければ何もしない。出したときにも呼ぶ）
local function utsusuTairyoku(kiroku: Kiroku)
	local karada = kiroku.karada
	if not karada then
		return
	end
	local max = Config.Tsuiju.Tairyoku.Max
	karada.model:SetAttribute("Tairyoku", kiroku.health)
	karada.model:SetAttribute("TairyokuMax", max)
	karada.model:SetAttribute("Taoreta", kiroku.taoreta)
	Appearance.setHealthBar(karada.model, kiroku.health / max)
end

-- 人物 kiroku が、出どころ moto の ryo のダメージを受ける（体力を減らす入口はここだけ）。戦闘のフェーズの外・倒れた後・
-- 0 以下の量では減らさず false。瀕死になったら合図を 1 回出し、0 になったら倒れた状態にして敗北を 1 回だけ知らせる
local function ukeru(kiroku: Kiroku, ryo: number, moto: string): boolean
	if StageService.getPhase() ~= "Battle" or kiroku.taoreta then
		return false
	end
	local nokori, hetta = Tsuiju.ukeru(kiroku.health, ryo)
	if hetta <= 0 then
		return false
	end
	kiroku.health = nokori
	kiroku.ukeKazu += 1
	kiroku.hidame[moto] = (kiroku.hidame[moto] or 0) + hetta
	local id = kiroku.hito.id
	if nokori <= 0 then
		kiroku.taoreta = true
		local karada = kiroku.karada
		if karada then
			-- その場で止まる（歩かない・攻撃しない・的にならない）
			karada.humanoid:MoveTo(karada.root.Position)
		end
		utsusuTairyoku(kiroku)
		print(
			`[Tsuiju] {id} の体力が 0 になった（出どころ {moto}）。守る人物の敗北を知らせる`
		)
		ShohaiService.hokoku("GoeiShibo", id)
		return true
	end
	utsusuTairyoku(kiroku)
	if not kiroku.hinshi and Tsuiju.hinshiKa(nokori) then
		kiroku.hinshi = true
		hinshiKaisu += 1
		folderOf():SetAttribute(Tsuiju.HINSHI_ATTRIBUTE, Tsuiju.hinshiTextOf(hinshiKaisu, id))
	end
	return true
end

-- 付いてくる状態を切り替え、体の Attribute に書く
local function kirikaeru(kiroku: Kiroku, tsuiju: boolean, riyu: string?)
	if kiroku.tsuiju == tsuiju then
		return
	end
	kiroku.tsuiju = tsuiju
	kiroku.riyu = if tsuiju then riyu else nil
	kiroku.saki = nil
	kiroku.sakiMoto = nil
	kiroku.okureSince = nil
	kiroku.aite = nil
	-- 部隊の行き先と向かう相手は選び直す（#197。部隊そのもの・兵数・人物の体力はそのまま持ち越す）
	kiroku.butaiSaki = nil
	kiroku.butaiAite = nil
	local karada = kiroku.karada
	if karada then
		karada.model:SetAttribute(TsuijuService.ATTRIBUTE, tsuiju)
		if not tsuiju then
			-- その場で待つ
			karada.humanoid:MoveTo(karada.root.Position)
		end
	end
end

-- 体のモデルを作る。骨の体（借りた下忍の型紙の写し）か、組めていなければ R15 の仮の見た目。R15 の作成は待つことがあり、
-- 失敗することもある（呼び出し側が pcall で包む）
local function tsukuru(id: string): (Model, boolean)
	local kari = JoninKarada.kariKaradaOf(id, GUN)
	local body = KaradaService.readyBodyOf(id) or (if kari then KaradaService.readyBodyOf(kari) else nil)
	if not body then
		-- R15 の仮の見た目にも、名札があれば体力バーを付ける
		local r15 = Appearance.createModel(id)
		Appearance.attachHealthBar(r15, Colors.Gun[GUN])
		return r15, false
	end
	local model = body:Clone()
	model.Name = id
	model:SetAttribute("CharacterId", id)
	-- 本番の体（ステージの体の表・代役）は大きくしない（#193）
	local scale = JoninKarada.scaleOf(id, body.Name)
	if scale ~= 1 then
		KaradaService.scaleBody(model, scale)
	end
	-- 名札は大きくした後に付ける（JoninKotaiService の雛形と同じ）。その下に体力バー（#159）
	Appearance.attachNameTag(model, id)
	Appearance.attachHealthBar(model, Colors.Gun[GUN])
	return model, true
end

-- 独立した軍団として動く人物の、今の段の目標の持ち場（#197 の本人の依頼 2026-11-24「護衛兵みたいな扱いではなく、一個の軍団として、
-- ストーリーに沿った動きをしてほしい。プレイヤーに付き従う必要はない」）。段ごとの目標の表（Dankai.luau の gunMokuhyo）のある
-- ステージで、助けた後の人物だけ。今の段（DankaiService.imaOf）と、味方軍が 1 度落とした拠点（DankaiService.seiatsuZumi）から
-- 毎回決め（Tsuiju.mokuhyoKyotenOf）、
-- 目標の拠点の中心の周りの自分の持ち場（Tsuiju.mokuhyoIchiOf）を返す。表の無いステージと、助けられる前は nil（今までどおり
-- リーダーを追うか、自分の拠点を守る）。全部の段が済んだ後は、前の目標のまま
local function mokuhyoOf(kiroku: Kiroku): Tsuiju.Point?
	local teigi = Dankai.get(stageId)
	local hyo = if teigi then teigi.gunMokuhyo else nil
	if not hyo or not kiroku.tsuiju then
		kiroku.mokuhyo = nil
		return nil
	end
	local danId = DankaiService.imaOf()
	local kyotenId = Tsuiju.mokuhyoKyotenOf(
		if danId then hyo[danId] else nil,
		kiroku.hito.id,
		-- 済んだ拠点は、味方軍が 1 度落とした拠点（取り返されても済んだまま。2026-11-24 の Studio で、助けた後に敵軍に
		-- 取り返された四の砦へ、令が 1 人で戻って行った）
		DankaiService.seiatsuZumi
	) or kiroku.mokuhyo
	local center = if kyotenId then KyotenService.centerOf(kyotenId) else nil
	if not kyotenId or not center then
		return nil
	end
	kiroku.mokuhyo = kyotenId
	local x, z = Tsuiju.mokuhyoIchiOf(center.x, center.z, kiroku.hito.ban, #kirokuList)
	x, z = MichiShohekiService.clamp(x, z)
	return { x = x, z = z }
end

-- 人物が独立した軍団として動く間か（段ごとの目標の表のあるステージで、助けた後）。この間は、目標の持ち場が決まらないとき
-- （決着の後で拠点を片付けた後など）も、リーダーを追う決まりへ戻さない（リーダーの近くへ直接移さない。2026-11-24 の Studio で、
-- プレイヤーが倒れて戦闘が終わった後に 4 人がプレイヤーの横へ移った）
local function jiritsuKa(kiroku: Kiroku): boolean
	local teigi = Dankai.get(stageId)
	return kiroku.tsuiju and teigi ~= nil and teigi.gunMokuhyo ~= nil
end

-- 出す位置に model を置く。付いてくる人物は相手 aite の近く、ほかは拠点の中心の近く。置けなければ false。
-- 独立した軍団として動く人物（mokuhyoOf）は、リーダーの近くへは置かない。落ちて出し直すときも、自分の部隊の位置（部隊が
-- いなければ目標の持ち場）へ置く
local function oku(kiroku: Kiroku, model: Model, aite: BasePart?): boolean
	local mokuhyo = mokuhyoOf(kiroku)
	if mokuhyo then
		local butai = if kiroku.butai then ButaiService.get(kiroku.butai) else nil
		local ichi = if butai then butai.position else mokuhyo
		return Ground.placeCharacter(model, ichi.x, ichi.z) or Ground.placeCharacter(model, mokuhyo.x, mokuhyo.z)
	end
	if kiroku.tsuiju and aite and not jiritsuKa(kiroku) then
		local here = aite.Position
		local look = aite.CFrame.LookVector
		local x, z = Tsuiju.sakiOf(here.X, here.Z, look.X, look.Z, kiroku.hito.ban)
		-- 道の障壁の間は、範囲の中へ寄せる（壁の外へ出さない。#154）
		x, z = MichiShohekiService.clamp(x, z)
		-- 相手の足もとの高さの近くの地面にだけ置く（真上の門や屋根の上に置かない。再出撃の足場と同じ幅）
		local ue = Config.Stage.SaishutsugekiAshibaStep
		local shita = Config.Tsuiju.UtsusuTakasa
		return Ground.placeCharacterNear(model, x, z, here.Y, ue, shita)
			or Ground.placeCharacterNear(model, here.X, here.Z, here.Y, ue, shita)
	end
	local center = KyotenService.centerOf(kiroku.hito.teigi.kyoten)
	if not center then
		return false
	end
	local x, z = Tsuiju.tachiOf(center.x, center.z, kiroku.hito.tachiBan, kiroku.hito.tachiKazu)
	return Ground.placeCharacter(model, x, z) or Ground.placeCharacter(model, center.x, center.z)
end

-- 体が無ければ出す。出せなければ、間を空けて次の見直しで試す
local function dasu(kiroku: Kiroku, aite: BasePart?, now: number)
	if kiroku.karada then
		return
	end
	local shippaiAt = kiroku.shippaiAt
	if shippaiAt and now - shippaiAt < Config.Tsuiju.YarinaoshiMachi then
		return
	end
	local ban = kai
	local id = kiroku.hito.id
	local ok, model, hone = pcall(tsukuru, id)
	if not ok then
		warn(`TsuijuService: {id} の体を作れなかった: {model}`)
		kiroku.shippaiAt = os.clock()
		return
	end
	-- 作る間に次の出撃へ移ったか、片付けた
	if ban ~= kai or kiroku.karada or not table.find(kirokuList, kiroku) then
		model:Destroy()
		return
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") or not oku(kiroku, model, aite) then
		model:Destroy()
		kiroku.shippaiAt = os.clock()
		return
	end
	kiroku.shippaiAt = nil
	humanoid.WalkSpeed = Config.Tsuiju.WalkSpeed
	humanoid.BreakJointsOnDeath = false
	-- Humanoid の体力は使わない（体力は記録に持つ。落下などで Humanoid が倒れた状態にもしない）
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	model:SetAttribute(TsuijuService.ATTRIBUTE, kiroku.tsuiju)
	CollisionGroups.apply(model, CollisionGroups.MIKATAGUN)
	model.Parent = folderOf()
	-- 歩きと直接の移動はサーバーが決める
	root:SetNetworkOwner(nil)
	-- 歩いて向かう先を今の位置にする（決めないと WalkToPoint が原点のままで、骨の体の歩きの寄せが原点へ引く）
	humanoid:MoveTo(root.Position)
	kiroku.karada = {
		model = model,
		humanoid = humanoid,
		root = root,
		hone = hone,
		tracks = {},
		ido = nil,
		idoTrack = nil,
		stillSince = nil,
	}
	kiroku.saki = nil
	kiroku.sakiMoto = nil
	kiroku.okureSince = nil
	-- 体力は記録のまま写す（出し直しても回復しない）
	utsusuTairyoku(kiroku)
end

-- 奈落へ落ちたか、エンジンに外された体か（JoninKotaiService の ochita と同じ決まり）
local function ochita(karada: Karada): boolean
	return karada.root.Parent ~= karada.model
		or karada.humanoid.Parent ~= karada.model
		or not karada.model:IsDescendantOf(workspace)
		or karada.root.Position.Y < workspace.FallenPartsDestroyHeight
end

-- 追う相手の HumanoidRootPart と名前。リーダー（出撃メンバーの中にいて生きている）、いなければ生きている出撃メンバーの先頭
local function aiteOf(): (BasePart?, string?)
	local members = StageService.getMembers()
	local first = members[1]
	if not first then
		return nil, nil
	end
	local leader = PartyService.leaderOf(PartyService.scopeOf(first) or PartyService.MAIN)
	local kouho: { Tsuiju.Kouho } = {}
	local roots: { BasePart? } = {}
	for index, player in members do
		local character = player.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local ikiteiru = player.Parent ~= nil
			and humanoid ~= nil
			and humanoid.Health > 0
			and root ~= nil
			and root:IsA("BasePart")
		kouho[index] = { leader = player == leader, ikiteiru = ikiteiru }
		roots[index] = if ikiteiru then root :: BasePart else nil
	end
	local index = Tsuiju.aiteOf(kouho)
	if not index then
		return nil, nil
	end
	return roots[index], members[index].Name
end

-- 相手の近く（向かう位置。置けなければ相手の位置）へ直接移す
local function utsusu(kiroku: Kiroku, karada: Karada, aite: BasePart, saki: Vector3)
	local here = aite.Position
	-- 相手の足もとの高さの近くの地面にだけ置く（真上の門や屋根の上に置かない）
	local ue = Config.Stage.SaishutsugekiAshibaStep
	local shita = Config.Tsuiju.UtsusuTakasa
	local ok = Ground.placeCharacterNear(karada.model, saki.X, saki.Z, here.Y, ue, shita)
		or Ground.placeCharacterNear(karada.model, here.X, here.Z, here.Y, ue, shita)
	if not ok then
		return
	end
	karada.root.AssemblyLinearVelocity = Vector3.zero
	karada.root.AssemblyAngularVelocity = Vector3.zero
	karada.humanoid:MoveTo(karada.root.Position)
	kiroku.utsushita += 1
	kiroku.okureSince = nil
end

-- 付いてくる人物を 1 回進める。相手の後ろの位置へ歩くか、直接移す
local function ou(kiroku: Kiroku, karada: Karada, aite: BasePart?, aiteName: string?, now: number)
	kiroku.aite = aiteName
	if not aite then
		-- 追う相手がいない間はその場で待つ
		if kiroku.saki then
			karada.humanoid:MoveTo(karada.root.Position)
		end
		kiroku.saki = nil
		kiroku.sakiMoto = nil
		kiroku.okureSince = nil
		return
	end
	local there = aite.Position
	local moto = kiroku.sakiMoto
	local saki = kiroku.saki
	if not saki or not moto or Tsuiju.torinaosuka(there.X - moto.X, there.Z - moto.Z) then
		local look = aite.CFrame.LookVector
		local x, z = Tsuiju.sakiOf(there.X, there.Z, look.X, look.Z, kiroku.hito.ban)
		-- 道の障壁の間は、向かう位置を範囲の中へ寄せる（通路では並びが道の幅に収まる。#154）
		x, z = MichiShohekiService.clamp(x, z)
		saki = Vector3.new(x, there.Y, z)
		kiroku.saki = saki
		kiroku.sakiMoto = there
	end
	local here = karada.root.Position
	-- 道の障壁の範囲の外へ出た体（押し出された・壁の向こうに残った）は、相手の近くへ直接移す
	if MichiShohekiService.isOutside(here.X, here.Z) then
		utsusu(kiroku, karada, aite, saki)
		return
	end
	local dx, dz = saki.X - here.X, saki.Z - here.Z
	local okure = math.sqrt(dx * dx + dz * dz)
	if not Tsuiju.okureteiru(okure) then
		kiroku.okureSince = nil
	elseif not kiroku.okureSince then
		kiroku.okureSince = now
	end
	local okureSince = kiroku.okureSince
	local ax, az = there.X - here.X, there.Z - here.Z
	if Tsuiju.utsusuka(math.sqrt(ax * ax + az * az), there.Y - here.Y, if okureSince then now - okureSince else 0) then
		utsusu(kiroku, karada, aite, saki)
	elseif Tsuiju.arukuka(dx, dz) then
		-- 道の障壁の間は、壁を回り込む次の点へ歩く（置いていなければ向かう位置そのまま）
		local nx, nz = MichiShohekiService.nextPoint(here.X, here.Z, saki.X, saki.Z)
		karada.humanoid:MoveTo(Vector3.new(nx, here.Y, nz))
	end
end

local trackOf: (karada: Karada, content: string) -> AnimationTrack

-- 近くの敵軍の下忍の個体を攻撃する（Config.luau の Tsuiju 節の Kogeki。決まりは Tsuiju.luau）。付いてくる前（拠点に立つ間）も
-- 後も、間隔が空いていれば一番近い個体へ向き、下忍の攻撃のモーションを流して、斬る瞬間にまだ届けばダメージを与える。
-- 攻撃した人を渡さないので、プレイヤーの撃破数には数えない。歩いている間は向きを変えない（歩く向きのまま振る）
local function kogeki(kiroku: Kiroku, karada: Karada, now: number)
	if kiroku.taoreta or not Tsuiju.kogekiDekiruka(kiroku.kogekiAt, now) or StageService.getPhase() ~= "Battle" then
		return
	end
	local here = karada.root.Position
	local targets = EnemyService.getTargets("Tekigun")
	local mato: { Tsuiju.Mato } = {}
	for index, target in targets do
		mato[index] = { x = target.position.X, z = target.position.Z, radius = target.radius }
	end
	local ban = Tsuiju.kogekiAiteOf(here.X, here.Z, mato)
	if not ban then
		return
	end
	local target = targets[ban]
	kiroku.kogekiAt = now
	kiroku.kogekiKazu += 1
	if karada.humanoid.MoveDirection.Magnitude < 0.1 and not karada.root.Anchored then
		local saki = Vector3.new(target.position.X, here.Y, target.position.Z)
		if (saki - here).Magnitude > 0.1 then
			karada.root.CFrame = CFrame.lookAt(here, saki)
		end
	end
	local body: Motions.Body? = if karada.hone then "Bone" else nil
	local content = Motions.geninContentOf("Attack", body)
	local source = Motions.geninSourceOf("Attack", body)
	-- 骨の体の人物は、人物ごとの攻撃の動き（#194。Ugoki.luau。その人物のために作った骨の動き）にする。公開したクリップは
	-- 流さず、動きの名前と始めた時刻を体に書いて、全員の画面の UgokiController が骨に書く。当たりは変えない
	if karada.hone and Ugoki.kogekiWo(karada.model, kiroku.hito.id, workspace:GetServerTimeNow()) then
		content = nil
	end
	if content then
		local track = trackOf(karada, content)
		track.Priority = Enum.AnimationPriority.Action
		MotionPlayer.play(track, {
			source = source,
			fade = Config.GeninMotion.ActionFade,
			endFade = Config.GeninMotion.AttackEndFade,
			looped = false,
			hold = false,
		})
	end
	local stamp = kai
	local model = target.ref
	local radius = target.radius
	task.delay(Config.Tsuiju.Kogeki.KiruMa, function()
		if stamp ~= kai or kiroku.karada ~= karada or ochita(karada) or kiroku.taoreta then
			return
		end
		local there = EnemyService.positionOf(model)
		if not there then
			return
		end
		local now2 = karada.root.Position
		if not Tsuiju.todokuka(there.X - now2.X, there.Z - now2.Z, radius) then
			return
		end
		if EnemyService.damage(model, Config.Tsuiju.Kogeki.Damage, nil) then
			kiroku.atari += 1
			if not EnemyService.isAlive(model) then
				kiroku.gekiha += 1
			end
		end
	end)
end

-- 同行する首領（Stages.luau の shuryoDoko。#159）を 1 回進める。首領のとどまる範囲の中心を、相手 aite の後ろの並びの位置
-- （Tsuiju 節の Doko の Ban。道の障壁の範囲の中へ寄せる）へ移す。相手との間に閉じた門の壁の線がある間は動かさない
-- （門を越えて移さない。門が開くか、相手が同じ側へ来るまで、首領は今の範囲にとどまる）。回数を数える
local dokoKazu = { susunda = 0, mon = 0 }

-- ステージ id の閉じている門の壁の線（東西に区画を端から端まで仕切る。Haichi の shikenMejirushi の mon）の、ワールドの z の並び
local function tojitaKabe(id: string): { number }
	local result: { number } = {}
	local stage = Stages.get(id)
	local haichi = Haichi.get(id)
	local mejirushi = if haichi then haichi.shikenMejirushi else nil
	local bounds = if stage then KukakuService.bounds(stage.kukaku) else nil
	if mejirushi and mejirushi.mon and bounds then
		for _, mon in mejirushi.mon do
			if MonService.isAki(mon.id) == false then
				table.insert(result, bounds.Position.Z + mon.z)
			end
		end
	end
	return result
end

-- 倒れていない出撃メンバーの位置
local function memberPoints(): { { x: number, z: number } }
	local points = {}
	for _, player in StageService.getMembers() do
		local character = player.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
			table.insert(points, { x = root.Position.X, z = root.Position.Z })
		end
	end
	return points
end

-- 人物の部隊（Stages.luau の goeiButai。#159 の PM判断 2026-11-21 18:58）を 1 回進める。まだ無ければ、付いてくる前に立つ位置へ
-- 兵 Tsuiju 節の Butai の Heisu の部隊を足す（将なし・帳簿の外。1 回だけで、全滅しても足し直さない。付いてくる状態を
-- 切り替えても、同じ部隊のまま兵数を持ち越す）。出撃メンバー points の誰かが範囲にいる間だけ交戦させる（離れている間は
-- 兵が減らない）。
-- 部隊は役割と行き先を自分で選ぶ（#197。Tsuiju.butaiYakuwariOf）。付いてくる前は立つ位置の近くの敵軍の部隊へ向かい、
-- いなければ立つ位置を守る。付いてきてからは、追う相手 aite の近くの敵軍の部隊へ加勢し、いなければ相手の後ろの並びの位置へ
-- 集まる。追う相手が遠くへ離れたら、交戦をやめて追う。部隊と行き先の間に閉じた門の壁の線 kabe があれば動かさない
-- （門を越えて移さない）。門の向こう・潜んでいる伏兵・増援の部隊は相手にしない。回数を数える
local butaiKazu = { tashita = 0, susunda = 0, mon = 0, ridatsu = 0, kasei = 0 }
local function butaiSusumeru(
	kiroku: Kiroku,
	points: { { x: number, z: number } },
	kabe: { number },
	aite: BasePart?,
	now: number
)
	local params = Config.Tsuiju.Butai
	local hito = kiroku.hito
	local butaiId = kiroku.butai
	local center = KyotenService.centerOf(hito.teigi.kyoten)
	if not butaiId then
		if now - startedAt < BUTAI_MACHI or #ButaiService.list() == 0 then
			return
		end
		if not center then
			return
		end
		local x, z = Tsuiju.tachiOf(center.x, center.z, hito.tachiBan, hito.tachiKazu)
		local added = ButaiService.add({
			id = Tsuiju.butaiIdOf(hito.id),
			gun = GUN,
			heisu = params.Heisu,
			position = { x = x, z = z },
			goei = hito.id,
			speed = params.Speed,
		})
		if added then
			kiroku.butai = added.id
			kiroku.heisu = added.heisu
			butaiKazu.tashita += 1
		end
		return
	end
	local butai = ButaiService.get(butaiId)
	if not butai then
		-- 全滅して外れた（足し直さない）
		kiroku.heisu = 0
		kiroku.yakuwari = nil
		kiroku.butaiAite = nil
		return
	end
	kiroku.heisu = butai.heisu
	local ichi = butai.position
	local tatakau = not kiroku.taoreta and Tsuiju.chikaiKa(ichi.x, ichi.z, points, params.SentoHani)
	ButaiService.setKosenMachi(butaiId, not tatakau)
	if kiroku.taoreta then
		return
	end
	-- 相手を探す中心と、相手がいないときの行き先
	local moto: Tsuiju.Point
	local modori: Tsuiju.Point
	-- 独立した軍団として動く部隊（#197 の本人の依頼 2026-11-24）は、リーダーを追わない。今の段の目標の持ち場へ進み、
	-- 自分の近く（KaseiHani）へ来た敵軍の部隊と戦う。リーダーから離れても交戦をやめて追わない
	local mokuhyo = mokuhyoOf(kiroku)
	if mokuhyo then
		moto = { x = ichi.x, z = ichi.z }
		modori = mokuhyo
	elseif jiritsuKa(kiroku) then
		-- 目標の持ち場が決まらない間は動かさない（リーダーを追わない）
		return
	elseif kiroku.tsuiju then
		if not aite then
			return
		end
		local there = aite.Position
		local look = aite.CFrame.LookVector
		local x, z = Tsuiju.sakiOf(there.X, there.Z, look.X, look.Z, hito.ban)
		x, z = MichiShohekiService.clamp(x, z)
		moto = { x = there.X, z = there.Z }
		modori = { x = x, z = z }
	else
		if not center then
			return
		end
		local x, z = Tsuiju.tachiOf(center.x, center.z, hito.tachiBan, hito.tachiKazu)
		moto = { x = x, z = z }
		modori = moto
	end
	-- 交戦させている間だけ、近くの敵軍の部隊を相手にする（離れている間は、見えない所へ戦いに出ない）
	local teki: { Tsuiju.Teki } = {}
	if tatakau then
		for _, other in ButaiService.list() do
			if
				other.gun ~= GUN
				and other.heisu > 0
				and not other.fukuhei
				and ButaiService.zoenOf(other.id) == nil
				and not Tsuiju.hedateKa(moto.z, other.position.z, kabe)
				and not Tsuiju.hedateKa(ichi.z, other.position.z, kabe)
			then
				table.insert(teki, { id = other.id, x = other.position.x, z = other.position.z })
			end
		end
	end
	local yakuwari, saki, aiteId =
		Tsuiju.butaiYakuwariOf(kiroku.tsuiju, moto, modori, ichi, teki, kiroku.butaiAite, butai.heisu)
	-- 追う相手が遠くへ離れたら、交戦をやめて追う
	local hx, hz = moto.x - ichi.x, moto.z - ichi.z
	if not mokuhyo and Tsuiju.ridatsuKa(kiroku.tsuiju, math.sqrt(hx * hx + hz * hz)) then
		local kosenAite = ButaiService.aiteListOf(butaiId)
		if #kosenAite > 0 and ButaiService.ridatsu(butaiId, params.RidatsuByo, kosenAite) then
			butaiKazu.ridatsu += 1
		end
		yakuwari, saki, aiteId = "Shugo", modori, nil
	end
	if yakuwari == "Kasei" and kiroku.yakuwari ~= "Kasei" then
		butaiKazu.kasei += 1
	end
	kiroku.yakuwari = yakuwari
	kiroku.butaiAite = aiteId
	if Tsuiju.hedateKa(ichi.z, saki.z, kabe) then
		butaiKazu.mon += 1
		return
	end
	local sakiV = Vector3.new(saki.x, 0, saki.z)
	local mae = kiroku.butaiSaki
	if mae and (sakiV - mae).Magnitude <= params.Torinaoshi then
		return
	end
	if ButaiService.setMokutekichi(butaiId, saki, nil, nil, aiteId) then
		kiroku.butaiSaki = sakiV
		butaiKazu.susunda += 1
	end
end

-- 部隊を率いる人物（Stages.luau の goeiButai のステージ）を 1 回進める（#197）。人物は自分の部隊の位置を陣にして、その周りの
-- 敵軍の下忍へ自分から近づいて戦い、相手がいなければ陣の自分の位置に立つ（Tsuiju.jinOf・hitoSakiOf）。部隊が全滅・門の向こう・
-- 追う相手から遠い間は、今までどおり追う相手の後ろの並びの位置（付いてくる前は立つ位置）が陣。
-- 付いてきている間の、追う相手の近くへ直接移す決まり（離れすぎ・高さの違いすぎ・並びの位置から遅れたまま）は今までと同じ。
-- 歩く先は、ほかの将・人物・プレイヤーの体と重なった分だけよける（#196。Kasanari.luau）
local function hitoSusumeru(
	kiroku: Kiroku,
	karada: Karada,
	aite: BasePart?,
	aiteName: string?,
	kabe: { number },
	now: number
)
	local hito = kiroku.hito
	local here = karada.root.Position
	local narabi: Tsuiju.Point
	-- 独立した軍団として動く人物（#197 の本人の依頼 2026-11-24）は、リーダーを追わず、直接も移さない。今の段の目標の持ち場が
	-- 並びの位置で、いつも自分の部隊の位置を陣にして部隊と歩く（部隊が全滅していれば、持ち場へ 1 人で歩く）
	local mokuhyo = mokuhyoOf(kiroku)
	if mokuhyo then
		kiroku.aite = nil
		kiroku.saki = nil
		kiroku.sakiMoto = nil
		kiroku.okureSince = nil
		narabi = mokuhyo
	elseif jiritsuKa(kiroku) then
		-- 目標の持ち場が決まらない間はその場で待つ（リーダーを追わず、直接も移さない）
		karada.humanoid:MoveTo(here)
		kiroku.aite = nil
		kiroku.saki = nil
		kiroku.sakiMoto = nil
		kiroku.okureSince = nil
		return
	elseif kiroku.tsuiju then
		kiroku.aite = aiteName
		if not aite then
			-- 追う相手がいない間はその場で待つ
			if kiroku.saki then
				karada.humanoid:MoveTo(here)
			end
			kiroku.saki = nil
			kiroku.sakiMoto = nil
			kiroku.okureSince = nil
			return
		end
		local there = aite.Position
		local moto = kiroku.sakiMoto
		local saki = kiroku.saki
		if not saki or not moto or Tsuiju.torinaosuka(there.X - moto.X, there.Z - moto.Z) then
			local look = aite.CFrame.LookVector
			local x, z = Tsuiju.sakiOf(there.X, there.Z, look.X, look.Z, hito.ban)
			x, z = MichiShohekiService.clamp(x, z)
			saki = Vector3.new(x, there.Y, z)
			kiroku.saki = saki
			kiroku.sakiMoto = there
		end
		-- 道の障壁の範囲の外へ出た体は、相手の近くへ直接移す
		if MichiShohekiService.isOutside(here.X, here.Z) then
			utsusu(kiroku, karada, aite, saki)
			return
		end
		narabi = { x = saki.X, z = saki.Z }
	else
		local center = KyotenService.centerOf(hito.teigi.kyoten)
		if not center then
			return
		end
		local x, z = Tsuiju.tachiOf(center.x, center.z, hito.tachiBan, hito.tachiKazu)
		narabi = { x = x, z = z }
	end
	-- 付いてきていて部隊が集まり直している間（Shugo）は、人物は追う相手の後ろの並びの位置を陣にして先に立ち、部隊がそこへ
	-- 集まる（直接移された人物が、後ろの部隊へ歩いて戻らない）。加勢の間（Kasei）と付いてくる前は、部隊の位置が陣
	local butai = if kiroku.butai then ButaiService.get(kiroku.butai) else nil
	local butaiIchi: Tsuiju.Point? = if butai
			and (mokuhyo ~= nil or not (kiroku.tsuiju and kiroku.yakuwari ~= "Kasei"))
		then butai.position
		else nil
	local hedate = butaiIchi ~= nil and Tsuiju.hedateKa(butaiIchi.z, here.Z, kabe)
	local aiteKyori: number? = nil
	if butaiIchi and kiroku.tsuiju and aite and not mokuhyo then
		local dx, dz = aite.Position.X - butaiIchi.x, aite.Position.Z - butaiIchi.z
		aiteKyori = math.sqrt(dx * dx + dz * dz)
	end
	local jin, jinButai = Tsuiju.jinOf(butaiIchi, hedate, aiteKyori, narabi)
	local mato: { Tsuiju.Mato } = {}
	if StageService.getPhase() == "Battle" then
		for index, target in EnemyService.getTargets("Tekigun") do
			mato[index] = { x = target.position.X, z = target.position.Z, radius = target.radius }
		end
	end
	local saki, semeAite =
		Tsuiju.hitoSakiOf({ x = here.X, z = here.Z }, jin, jinButai, hito.ban, mato, Tsuiju.hinshiKa(kiroku.health))
	kiroku.jinButai = jinButai
	kiroku.semeru = semeAite ~= nil
	local dx, dz = saki.x - here.X, saki.z - here.Z
	if kiroku.tsuiju and aite and not mokuhyo then
		-- 遅れは、追う相手の後ろの並びの位置へ向かっている間だけ数える（陣で戦っている間は、離れすぎと高さだけを見る）
		if jinButai or semeAite or not Tsuiju.okureteiru(math.sqrt(dx * dx + dz * dz)) then
			kiroku.okureSince = nil
		elseif not kiroku.okureSince then
			kiroku.okureSince = now
		end
		local okureSince = kiroku.okureSince
		local there = aite.Position
		local ax, az = there.X - here.X, there.Z - here.Z
		local okure = if okureSince then now - okureSince else 0
		if Tsuiju.utsusuka(math.sqrt(ax * ax + az * az), there.Y - here.Y, okure) then
			utsusu(kiroku, karada, aite, kiroku.saki or there)
			return
		end
	end
	local sx, sz = MichiShohekiService.clamp(saki.x, saki.z)
	-- 道の障壁の間は、壁を回り込む次の点へ歩く
	local nx, nz = MichiShohekiService.nextPoint(here.X, here.Z, sx, sz)
	local yoke, aruku = Kasanari.shoModoriSaki(
		karada.model,
		{ x = here.X, z = here.Z },
		KARADA_RADIUS,
		{ x = sx, z = sz },
		Config.Tsuiju.Tochaku,
		{ x = nx, z = nz }
	)
	if aruku then
		if yoke.x ~= nx or yoke.z ~= nz then
			nx, nz = MichiShohekiService.clamp(yoke.x, yoke.z)
		end
		karada.humanoid:MoveTo(Vector3.new(nx, here.Y, nz))
	end
end

-- 名札の文を、表示名と部隊の残りの兵数に合わせる（体を出し直した後も。部隊を持たない人物は表示名だけ）
local function nafuda(kiroku: Kiroku, karada: Karada)
	local heisu = kiroku.heisu
	if heisu == nil then
		return
	end
	local character = Characters.get(kiroku.hito.id)
	local text = Tsuiju.nameTagOf(if character then character.displayName else kiroku.hito.id, heisu)
	if Appearance.nameTagTextOf(karada.model) ~= text then
		Appearance.setNameTagText(karada.model, text)
	end
	if karada.model:GetAttribute("Heisu") ~= heisu then
		karada.model:SetAttribute("Heisu", heisu)
	end
end

local function dokoSusumeru(aite: BasePart?)
	local id = stageId
	if not id or not aite or not Stages.shuryoDokoKa(id) or StageService.getPhase() ~= "Battle" then
		return
	end
	local stage = Stages.get(id)
	local shuryo = if stage then stage.shuryo.mikatagun else nil
	local jonin = if shuryo then JoninService.get(shuryo) else nil
	if not stage or not shuryo or not jonin then
		return
	end
	local there = aite.Position
	local look = aite.CFrame.LookVector
	local x, z = Tsuiju.sakiOf(there.X, there.Z, look.X, look.Z, Config.Tsuiju.Doko.Ban)
	x, z = MichiShohekiService.clamp(x, z)
	-- 閉じた門の壁の線が、首領と行き先の間にあるか
	if Tsuiju.hedateKa(jonin.position.z, z, tojitaKabe(id)) then
		dokoKazu.mon += 1
		return
	end
	if JoninService.setDoko(shuryo, { x = x, z = z }, Config.Tsuiju.Doko.Hani) then
		dokoKazu.susunda += 1
	end
end

-- 間隔ごとの見直し。体を出し、落ちた体を消し、付いてくる人物を進める（片付けはロビーへ戻った知らせで行う）
local function minaosu(now: number)
	local aite, aiteName = aiteOf()
	dokoSusumeru(aite)
	if #kirokuList == 0 then
		return
	end
	local id = stageId
	local butaiAri = id ~= nil and Stages.goeiButaiKa(id) and StageService.getPhase() == "Battle"
	local points = if butaiAri then memberPoints() else {}
	local kabe = if butaiAri and id then tojitaKabe(id) else {}
	for _, kiroku in kirokuList do
		local karada = kiroku.karada
		if karada and ochita(karada) then
			kesu(kiroku)
			kiroku.dashinaoshi += 1
			karada = nil
		end
		if not karada then
			dasu(kiroku, aite, now)
			karada = kiroku.karada
		end
		-- 部隊を先に進めて、人物はその位置を陣にする（#197）。部隊を付けないステージの人物は、今までどおり追う相手の後ろへ歩く
		if butaiAri then
			butaiSusumeru(kiroku, points, kabe, aite, now)
		end
		if karada and not kiroku.taoreta then
			if butaiAri then
				hitoSusumeru(kiroku, karada, aite, aiteName, kabe, now)
			elseif kiroku.tsuiju and not jiritsuKa(kiroku) then
				-- 独立した軍団として動く人物は、決着の後（部隊を進めない間）もリーダーを追わず、その場に残る（2026-11-24 の
				-- Studio で、プレイヤーが倒れた後に 4 人がプレイヤーの横へ直接移った）
				ou(kiroku, karada, aite, aiteName, now)
			end
		end
		if karada then
			kogeki(kiroku, karada, now)
		end
		if karada then
			nafuda(kiroku, karada)
		end
	end
end

function trackOf(karada: Karada, content: string): AnimationTrack
	local track = karada.tracks[content]
	if track then
		return track
	end
	local animator = karada.humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		local created = Instance.new("Animator")
		created.Parent = karada.humanoid
		animator = created
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = content
	local loaded = (animator :: Animator):LoadAnimation(animation)
	karada.tracks[content] = loaded
	return loaded
end

-- 骨の体に、待機か移動のモーション item（Idle・Run）をくり返し流す（JoninKotaiService の setIdo と同じ）
local function setIdo(karada: Karada, item: string)
	if karada.ido == item then
		return
	end
	local params = Config.Appearance.BoneKotaiIdo
	local previous = karada.idoTrack
	karada.ido = item
	karada.idoTrack = nil
	if previous then
		previous:Stop(params.Fade)
	end
	local content = Motions.locomotionContentOf(item, nil)
	if not content then
		return
	end
	local track = trackOf(karada, content)
	track.Priority = if item == "Run" then Enum.AnimationPriority.Movement else Enum.AnimationPriority.Idle
	track.Looped = true
	local speed = if item == "Run" then Motions.geninRunPlaybackOf(karada.humanoid.WalkSpeed, params.RunSpeed) else 1
	track:Play(params.Fade, 1, speed)
	karada.idoTrack = track
end

-- 骨の体を、物理を進める前に 1 フレーム進める。歩きの加速と減速を寄せ、体の水平の速さで待機と走りを選び直す
-- （JoninKotaiService の honeStep と同じ決まり。反応と型は無い）
local function honeStep(karada: Karada, dt: number, now: number)
	local humanoid, root = karada.humanoid, karada.root
	local params = Config.Appearance.BoneKotaiIdo
	local speed = 0
	if not root.Anchored then
		local velocity = root.AssemblyLinearVelocity
		if KaradaIdo.yoseruka(humanoid:GetState().Name, humanoid.Health, false) then
			local here = root.Position
			local walkTo = humanoid.WalkToPoint
			local move = humanoid.MoveDirection
			local tx, tz = JoninKarada.yoseSakiOf(
				move.X,
				move.Z,
				humanoid.WalkSpeed,
				false,
				walkTo.X - here.X,
				walkTo.Z - here.Z,
				params.Tochaku
			)
			local x, z = KaradaIdo.yose(velocity.X, velocity.Z, tx, tz, Config.Appearance.BoneIdoKasoku * dt)
			velocity = Vector3.new(x, velocity.Y, z)
			root.AssemblyLinearVelocity = velocity
		end
		speed = math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z)
	end
	if speed > params.MoveThreshold then
		karada.stillSince = nil
	elseif not karada.stillSince then
		karada.stillSince = now
	end
	local stillSince = karada.stillSince
	local stillFor = if stillSince then now - stillSince else 0
	setIdo(karada, JoninKarada.idoOf(karada.ido, nil, true, speed, stillFor, params.MoveThreshold, params.IdleDelay))
end

local function honeStepAll(dt: number)
	local now = os.clock()
	for _, kiroku in kirokuList do
		local karada = kiroku.karada
		if karada and karada.hone and not ochita(karada) then
			honeStep(karada, dt, now)
		end
	end
end

local function find(id: unknown): Kiroku?
	for _, kiroku in kirokuList do
		if kiroku.hito.id == id then
			return kiroku
		end
	end
	return nil
end

-- 出撃。前の出撃の体を片付け、段の表の tsuiju から人物の記録を作る（待たない。体は見直しで出す）
local function onStarted(info: StageService.StartInfo)
	katazukeru()
	kai += 1
	stageId = info.stageId
	startedAt = os.clock()
	dokoKazu = { susunda = 0, mon = 0 }
	butaiKazu = { tashita = 0, susunda = 0, mon = 0, ridatsu = 0, kasei = 0 }
	local teigi = Dankai.get(info.stageId)
	for _, hito in Tsuiju.narabu(if teigi then teigi.tsuiju else nil) do
		table.insert(kirokuList, {
			hito = hito,
			tsuiju = false,
			riyu = nil,
			karada = nil,
			shippaiAt = nil,
			aite = nil,
			saki = nil,
			sakiMoto = nil,
			okureSince = nil,
			utsushita = 0,
			dashinaoshi = 0,
			kogekiAt = nil,
			kogekiKazu = 0,
			atari = 0,
			gekiha = 0,
			health = Config.Tsuiju.Tairyoku.Max,
			taoreta = false,
			hinshi = false,
			ukeKazu = 0,
			hidame = {},
			butai = nil,
			butaiSaki = nil,
			heisu = nil,
			yakuwari = nil,
			butaiAite = nil,
			jinButai = nil,
			semeru = nil,
		})
	end
	-- 前の出撃の瀕死の合図を消す（クライアントは値の変化を見る。空への変化では出さない）
	local current = folder
	if current then
		current:SetAttribute(Tsuiju.HINSHI_ATTRIBUTE, nil)
	end
end

-- 斬りかかられる守る人物の体の一覧（EnemyService.setGoeiProvider に渡す）。戦闘のフェーズの、体が出ていて倒れていない人だけ
local function matoList(): { EnemyService.TankiMato }
	local list: { EnemyService.TankiMato } = {}
	if StageService.getPhase() ~= "Battle" then
		return list
	end
	for _, kiroku in kirokuList do
		local karada = kiroku.karada
		if karada and not kiroku.taoreta and not ochita(karada) then
			table.insert(list, {
				id = kiroku.hito.id,
				gun = GUN,
				root = karada.root,
				radius = KARADA_RADIUS,
				ataru = function(_butaiId: string, _origin: Vector3, _model: Model): boolean
					if
						kiroku.karada ~= karada or not ukeru(kiroku, Config.Tsuiju.Tairyoku.TekiHeiDamage, "TekiHei")
					then
						return false
					end
					Vfx.hit(karada.model)
					return true
				end,
			})
		end
	end
	return list
end

-- 敵軍の上忍と首領の型の判定を当てる相手（JoninKotaiService.setGoeiAite に渡す）
local GOEI_AITE: JoninKotaiService.GoeiAite = {
	list = function()
		local targets = {}
		for _, mato in matoList() do
			local kiroku = nil
			for _, each in kirokuList do
				if each.hito.id == mato.id then
					kiroku = each
				end
			end
			local karada = if kiroku then kiroku.karada else nil
			if karada then
				table.insert(
					targets,
					{ ref = karada.model :: Instance, position = karada.root.Position, radius = mato.radius }
				)
			end
		end
		return targets
	end,
	hit = function(ref: Instance, amount: number, _sho: string): number?
		for _, kiroku in kirokuList do
			local karada = kiroku.karada
			if karada and karada.model == ref then
				if not ukeru(kiroku, Tsuiju.shoDamageOf(amount), "Sho") then
					return nil
				end
				return kiroku.health
			end
		end
		return nil
	end,
}

-- 人物 characterId が付いてくる状態か。出撃していないか、付いてくる人物でなければ false
function TsuijuService.isTsuiju(characterId: string): boolean
	local kiroku = find(characterId)
	return kiroku ~= nil and kiroku.tsuiju
end

-- 出撃したステージの付いてくる人物の全員の、キャラクター ID から引く付いてくる状態か（付いていない人物は false）。出撃して
-- いないか、付いてくる人物のいないステージでは空。戦況の台詞が、救出の呼びかけを付いてくる状態と同じもので決めるのに読む
-- （SenkyoSerifuService。#159 の PM判断 2026-11-20 11:45）。きっかけの拠点を敵軍に取り返されても true のまま
function TsuijuService.jotaiOf(): { [string]: boolean }
	local result: { [string]: boolean } = {}
	for _, kiroku in kirokuList do
		result[kiroku.hito.id] = kiroku.tsuiju
	end
	return result
end

-- 人物 characterId の体。出ていなければ nil
function TsuijuService.modelOf(characterId: string): Model?
	local kiroku = find(characterId)
	local karada = if kiroku then kiroku.karada else nil
	return if karada then karada.model else nil
end

local function maru(value: number): number
	return math.round(value * 10) / 10
end

-- 人物の部隊（#159）の窓口用の中身。部隊を足していなければ nil。全滅した後は heisu 0 と zenmetsu だけ
local function butaiOf(kiroku: Kiroku): { [string]: any }?
	local butaiId = kiroku.butai
	if not butaiId then
		return nil
	end
	local butai = ButaiService.get(butaiId)
	if not butai then
		return { id = butaiId, heisu = 0, zenmetsu = true }
	end
	return {
		id = butaiId,
		heisu = butai.heisu,
		machi = ButaiService.kosenMachiOf(butaiId),
		kosen = ButaiService.aiteOf(butaiId),
		ichi = { x = maru(butai.position.x), z = maru(butai.position.z) },
		-- 部隊の役割と向かっている相手、人物の陣が部隊の位置か、人物が敵へ近づいているか（#197）
		yakuwari = kiroku.yakuwari,
		aite = kiroku.butaiAite,
		jin = kiroku.jinButai,
		semeru = kiroku.semeru,
	}
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpTsuiju",
		"",
		"助けた後にリーダーへ付いてくる人物（#159）を JSON で返す。ステージ stage、今の追う相手 aite、人物ごとに"
			.. "キャラクター ID id・表示名 name・付いてくる状態か tsuiju・その理由 riyu（Dan・Seiatsu・Madoguchi）・付いてくる前の"
			.. "拠点 kyoten・きっかけの段 dan か拠点 seiatsu・体の種類 karada（Bone・R15。出ていなければ無い）・位置 ichi・"
			.. "追っている相手 aite・独立した軍団として動いている間の今目指している拠点 mokuhyo（その間は aite と saki が無く、"
			.. "utsushita は増えない）・向かう位置 saki・相手までの水平の距離 kyori・流しているモーション ido・相手の近くへ直接移した"
			.. "回数 utsushita・体を出し直した回数 dashinaoshi・攻撃を始めた回数 kogeki・当てた回数 atari・とどめの数 gekiha・"
			.. "体力 health と上限 maxHealth・倒れたか taoreta・瀕死の合図を出したか hinshi・受けた回数 uke・出どころごとの"
			.. "減った量 hidame（TekiHei 敵軍の下忍・Sho 敵軍の上忍と首領・Madoguchi 窓口）・今斬りかかっている下忍の数 seme",
		function()
			local aite, aiteName = aiteOf()
			local hitobito = {}
			for _, kiroku in kirokuList do
				local karada = kiroku.karada
				local here = if karada and not ochita(karada) then karada.root.Position else nil
				local saki = kiroku.saki
				local character = Characters.get(kiroku.hito.id)
				local kyori: number? = nil
				if here and aite then
					local dx, dz = aite.Position.X - here.X, aite.Position.Z - here.Z
					kyori = maru(math.sqrt(dx * dx + dz * dz))
				end
				table.insert(hitobito, {
					id = kiroku.hito.id,
					name = if character then character.displayName else nil,
					tsuiju = kiroku.tsuiju,
					riyu = kiroku.riyu,
					kyoten = kiroku.hito.teigi.kyoten,
					dan = kiroku.hito.teigi.dan,
					seiatsu = kiroku.hito.teigi.seiatsu,
					karada = if karada then (if karada.hone then "Bone" else "R15") else nil,
					ichi = if here then { x = maru(here.X), y = maru(here.Y), z = maru(here.Z) } else nil,
					aite = kiroku.aite,
					-- 独立した軍団として動いている間の、今目指している拠点（#197 の本人の依頼 2026-11-24。その間は aite と saki は nil）
					mokuhyo = kiroku.mokuhyo,
					saki = if saki then { x = maru(saki.X), z = maru(saki.Z) } else nil,
					kyori = kyori,
					ido = if karada then karada.ido else nil,
					utsushita = kiroku.utsushita,
					dashinaoshi = kiroku.dashinaoshi,
					kogeki = kiroku.kogekiKazu,
					atari = kiroku.atari,
					gekiha = kiroku.gekiha,
					health = kiroku.health,
					maxHealth = Config.Tsuiju.Tairyoku.Max,
					taoreta = kiroku.taoreta,
					hinshi = kiroku.hinshi,
					uke = kiroku.ukeKazu,
					hidame = kiroku.hidame,
					seme = EnemyService.semeKazuOf(kiroku.hito.id),
					butai = butaiOf(kiroku),
				})
			end
			-- 同行する首領（#159）。位置・体力・個体が出ているか・範囲を動かした回数・閉じた門で止めた回数
			local doko = nil
			local stage = if stageId then Stages.get(stageId) else nil
			local shuryo = if stage and Stages.shuryoDokoKa(stageId) then stage.shuryo.mikatagun else nil
			local jonin = if shuryo then JoninService.get(shuryo) else nil
			if jonin then
				local hani = JoninService.dokoHaniOf(jonin.id)
				local kyori: number? = nil
				if aite then
					local dx, dz = aite.Position.X - jonin.position.x, aite.Position.Z - jonin.position.z
					kyori = maru(math.sqrt(dx * dx + dz * dz))
				end
				doko = {
					id = jonin.id,
					ichi = { x = maru(jonin.position.x), z = maru(jonin.position.z) },
					chushin = if hani
						then { x = maru(hani.cframe.Position.X), z = maru(hani.cframe.Position.Z) }
						else nil,
					kyori = kyori,
					health = jonin.health,
					susunda = dokoKazu.susunda,
					mon = dokoKazu.mon,
				}
			end
			return HttpService:JSONEncode({
				stage = stageId,
				aite = aiteName,
				hito = hitobito,
				doko = doko,
				butai = if Stages.goeiButaiKa(stageId) then butaiKazu else nil,
			})
		end
	)

	DebugCommand.register(
		"SetTsuiju",
		"<キャラクター ID> <true|false>",
		"助けた後にリーダーへ付いてくる人物（#159）の付いてくる状態を手で切り替える（true で付いてくる、false でその場で待つ）",
		function(characterId, value)
			local kiroku = find(characterId)
			if not kiroku then
				local ids = {}
				for _, other in kirokuList do
					table.insert(ids, other.hito.id)
				end
				error(
					`付いてくる人物 {tostring(characterId)} がいない（いるのは {table.concat(ids, "、")}）`,
					0
				)
			end
			local tsuiju: boolean
			if value == true or value == "true" then
				tsuiju = true
			elseif value == false or value == "false" then
				tsuiju = false
			else
				error(`状態は true か false で指定する（{tostring(value)}）`, 0)
			end
			kirikaeru(kiroku :: Kiroku, tsuiju, "Madoguchi")
			return `{(kiroku :: Kiroku).hito.id} を{if tsuiju then "付いてくる" else "待つ"}状態にした`
		end
	)

	-- 人物を引く。いなければ、いる人物を並べた誤りにする
	local function motomeru(characterId: unknown): Kiroku
		local kiroku = find(characterId)
		if not kiroku then
			local ids = {}
			for _, other in kirokuList do
				table.insert(ids, other.hito.id)
			end
			error(
				`付いてくる人物 {tostring(characterId)} がいない（いるのは {table.concat(ids, "、")}）`,
				0
			)
		end
		return kiroku :: Kiroku
	end

	DebugCommand.register(
		"DamageTsuiju",
		"<キャラクター ID> <量>",
		"付いてくる人物（#159）に、敵の攻撃と同じ入口からダメージを与える（出どころは Madoguchi）。戦闘のフェーズの外と、"
			.. "倒れた後は減らない。0 になると守る人物の敗北（GoeiShibo）になる",
		function(characterId, ryo)
			local kiroku = motomeru(characterId)
			local amount = tonumber(ryo)
			if not amount or amount <= 0 then
				error(`量は正の数で指定する（{tostring(ryo)}）`, 0)
			end
			local mae = kiroku.health
			if not ukeru(kiroku, amount, "Madoguchi") then
				return `{kiroku.hito.id} は減らなかった（体力 {kiroku.health}、倒れた {tostring(
					kiroku.taoreta
				)}、フェーズ {StageService.getPhase()}）`
			end
			return `{kiroku.hito.id} の体力 {mae} → {kiroku.health}（上限 {Config.Tsuiju.Tairyoku.Max}、倒れた {tostring(
				kiroku.taoreta
			)}、瀕死の合図 {tostring(kiroku.hinshi)}）`
		end
	)

	DebugCommand.register(
		"SetTsuijuTairyoku",
		"<キャラクター ID> <体力>",
		"付いてくる人物（#159）の体力を、1 から上限までの決まった値にする（確認用。倒れた人は戻さない。瀕死の合図は出さない）",
		function(characterId, value)
			local kiroku = motomeru(characterId)
			local max = Config.Tsuiju.Tairyoku.Max
			local health = tonumber(value)
			if not health or health < 1 or health > max then
				error(`体力は 1 から {max} で指定する（{tostring(value)}）`, 0)
			end
			if kiroku.taoreta then
				return `{kiroku.hito.id} は倒れているので変えない`
			end
			kiroku.health = health
			utsusuTairyoku(kiroku)
			return `{kiroku.hito.id} の体力を {health} にした（上限 {max}）`
		end
	)
end

function TsuijuService.start()
	-- 体の重なりをよける計算（#196。Kasanari.luau）に、倒れていない人物の体を渡す（下忍と上忍がよける）
	Kasanari.register("Goei", function(): { Kasanari.Karada }
		local list = {}
		for _, kiroku in kirokuList do
			local karada = kiroku.karada
			if karada and not kiroku.taoreta then
				local p = karada.root.Position
				table.insert(list, { key = karada.model, x = p.X, z = p.Z, radius = KARADA_RADIUS })
			end
		end
		return list
	end)
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			katazukeru()
		end
	end)
	DankaiService.sunda:Connect(function(sundaStage: string, danId: string)
		if sundaStage ~= stageId then
			return
		end
		for _, kiroku in kirokuList do
			if Tsuiju.danDeTsuku(kiroku.hito.teigi, danId) then
				kirikaeru(kiroku, true, "Dan")
			end
		end
	end)
	KyotenService.seiatsu:Connect(function(kyotenId: string, gun: string)
		for _, kiroku in kirokuList do
			if Tsuiju.seiatsuDeTsuku(kiroku.hito.teigi, kyotenId, gun) then
				kirikaeru(kiroku, true, "Seiatsu")
			end
		end
	end)

	-- 間隔ごとに見直す（1回の失敗で止まらないよう、失敗は警告にする）
	task.spawn(function()
		while true do
			task.wait(Config.Tsuiju.Kankaku)
			local ok, err = pcall(minaosu, os.clock())
			if not ok then
				warn(`TsuijuService: 付いてくる人物を進められなかった: {err}`)
			end
		end
	end)

	-- 骨の体の歩きの速さを、物理を進める前に毎フレーム寄せる
	RunService.PreSimulation:Connect(honeStepAll)

	-- 敵軍の攻撃の的に入れる（#159）。下忍の個体の斬りかかりと、上忍と首領の型の当たり
	EnemyService.setGoeiProvider(matoList)
	JoninKotaiService.setGoeiAite(GOEI_AITE)

	registerDebugCommands()
end

return TsuijuService
