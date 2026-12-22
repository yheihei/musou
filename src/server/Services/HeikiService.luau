--!strict
-- 攻城兵器（#244 の PM判断 2026-12-03 17:10。伊賀3 の 3 段の投石機・衝車・火矢台）を出して進める。表と状態の移り・ダメージの
-- 計算は ReplicatedStorage.Shared.Heiki、秒・耐久・士気は Config.luau の Heiki 節。ステージ ID の分岐は無い（兵器の表のある
-- ステージだけ動く）。
--
-- - 出撃（StageService.started）で、出撃したステージの兵器の表から記録を作る。置く場所は、区画の範囲の目印の中心 + 表の位置
--   （門と同じ決め方。MonService）。ロビーへ戻ったら片付ける
-- - 戦闘のフェーズの間、Interval 秒ごとに進める（Heiki.susumu）。兵器の段の番か（DankaiService.imaOf）、手前の拠点が味方軍の
--   ものか（KyotenService）、この間に受けたダメージを渡す
-- - ダメージは、敵に狙われて攻撃が当たった時だけ（#564。親 #559）。兵器を守っている間、壊せる物の的（KowasemonoService。ID は
--   Heiki:<兵器 ID>）に登録し、壊しに来る部隊（配置の heiki がこの兵器の部隊。HoshinService.heikiOf）の、近くの下忍の個体の斬り・
--   鉄砲の斉射・遠くの押す力（進める間隔ごとに KowasemonoService.tooku）で減る。隊がいなければ減らない。前の「30 以内の隊の
--   兵数 × DamagePerHei」と「護衛と交戦中は 0.5 倍」は消した
-- - 出たら、置く場所に見えない錨の箱（当たり・接触・空間クエリなし。地面の高さの計算に入らない）と頭上の帯（BillboardGui。
--   名前・耐久の帯・残り秒）を workspace.Heiki の下に置く。壊されたら「再設置まで N 秒」、出し直したら元に戻す。
--   働いたら「作動」（帯は働いた時の耐久のまま）。段の番が過ぎたら、働いていない兵器は消す（働いた兵器は残す）
-- - 壊しに来る部隊は、兵器を守っている間（と、次に進めた時に出る間。Heiki.mukauKa）だけ兵器の場所へ向かう
--   （HoshinService.setHeikiProvider に場所を返す関数を渡す）
-- - 兵器を持つ軍の、その兵器の戦線の部隊（戦線の攻める先の並びに、兵器の手前の拠点がある。Heiki.mamoruKa）は、同じ間、
--   手前の拠点で待つ代わりに兵器のそばで護衛する（HoshinService.setHeikiMachiProvider に、手前の拠点 ID → 兵器の場所と名前を
--   返す関数を渡す。#244 の PM判断 2026-12-03 20:15。護衛の交戦の扱いは #346。Hoshin.goeiOf・HoshinService.goeiTsukeru）
-- - 働いたら、表の働き（門を開ける MonService.akeru・士気を下げる ShikiService.sageru）を並べた順に起こし、味方軍の士気を
--   ShikiMamotta だけ上げ（ShikiService.ageru。「味方の士気が上昇！」の知らせ）、DankaiService.heikiHataraita で段の条件
--   （HeikiZenin）へ知らせる。門を先に開けてから段へ知らせる
-- - 門の前まで進んで打つ見た目の兵器（#312。形の表 OkimonoMitame.luau の欄 susumu。今は衝車）は、状態は今までどおりすぐ
--   働いた（Hataraita。帯は「作動」、両軍は兵器へ向かわなくなる）にして、働き（門・士気・段への知らせ・戦況の台詞の出来事
--   dekigoto の Hataraita）だけを、最後の一打の秒（OkimonoMitame.monAkeruMachiOf。兵器から門までの距離と Config.luau の
--   OkimonoMitame 節から。クライアントの描き手と同じ計算）だけ待ってから起こす。段の効果にも門を開ける行がある（3 段の
--   Kojo）ので、段への知らせも一緒に待つ。待つ間に出撃し直した・ロビーへ戻った時は起こさない。待ちの無い見た目の兵器は
--   今までどおり、働いた時に起こす（兵器 ID では分けない）
-- - 壊されたら、敵軍の士気を ShikiKowasareta だけ上げる（「敵の士気が上昇！」の知らせ）
-- - 表の行の欄 utsu を書いた兵器（#345。投石機と火矢台）は、守っている間、撃ち続ける。出た時（出し直しも）に、時刻
--   （workspace:GetServerTimeNow()）を Model の Attribute の UtsuAt に書き、行の欄から UtsuHajime・UtsuKankaku・UtsuSaki
--   （行の着弾の中心。敵がいない時に着く所で、模型が始めに向く先。ワールド。Y は地面の高さ）・UtsuChirashi を置く時に書く。
--   弧と着弾の絵は、クライアントの描き手がこの Attribute と形の表から描く（新しい Remote は作らない）
--   - 放す秒と着く秒は OkimonoMitame.utsuByoOf（描き手と同じ計算。進める間隔 Interval には乗せず、発ごとに待つ）。放す時に
--     まだ同じ出番で守っていれば、飛ぶ秒の後に着弾の当たりを出す（放した発は、状態が変わった後も着く。出撃し直した・
--     ロビーへ戻った時は出さない）
--   - 着く所の中心は、撃つたびに、放す時に決める（#345 の PM判断 2026-12-06。Heiki.yoseOf）: 兵器から Config.luau の Heiki 節の
--     UtsuYoseMin 以上・届く距離（行の欄 todoku。省くと UtsuTodoku）以内にいる敵軍の下忍の個体のうち、いちばん固まっている
--     所。いなければ行の場所（UtsuSaki と同じ）。決めた中心（0.01 に丸める。Y は地面の高さ）は、発の番号と一緒に Model の
--     Attribute の UtsuMato（「発の番号:x:y:z」。OkimonoMitame.utsuMatoTextOf）に書き、描き手は同じ値から弧と着弾を描く。
--     着弾の当たりも同じ値を使う（着くまでに敵が動いても変えない）。発ごとのずれ（OkimonoMitame.utsuZureOf）は、この
--     中心に足す。出るたびに UtsuMato は消す（前の出番の値を残さない）
--   - 着弾の当たりは Heiki.ataruOf（着弾から半径の内の、敵軍の下忍の個体を、近い順に上限まで）。倒すのは EnemyService.damage
--     （個体が倒れた時の共通の口。部隊の兵数が 1 減る。silent で渡すので、拠点の耐久には数えない）。吹き飛ぶ当たり（欄
--     futtobi）は着弾の中心から吹き飛ばす。プレイヤー・味方の体・将（上忍と首領の個体）・拠点・兵器には何もしない
--   - 撃破数は、着弾の時に、倒れていない出撃メンバーのうち兵器にいちばん近い 1 人に数える（守っている人の手柄。下忍の
--     個体は出撃メンバーの近くにしか出ないので、倒れる個体があれば近くに誰かがいる）。誰もいなければ数えない
-- - 壊された兵器を出し直した時に、壊しに来る隊（配置の heiki がこの兵器の部隊）も出し直す（#267 の PM判断 2026-12-04 09:15。
--   前は、隊が尽きていて守り直しが 60 秒待つだけになった）。入口は無限の追手（#212。OiteMugenService）と同じ出し直し:
--   GundanService.dashinaosu で帳簿を健在へ戻し、配置の拠点 + 出る場所のずれ（deruZure）に同じ部隊 ID の部隊を作り、
--   JoninService.saiki と setButai で将を体力いっぱいで戻して率いさせる。兵数は配置の兵数 × DashiNaoshiTaiRate を壊された
--   回数だけ重ねた数（Heiki.dashiNaoshiTaiHeisuOf）。出し直した隊は、将が倒れたら残りの兵が敗走する（帳簿の出し直しの決まり）
--   - 将が生きている隊は、まだ戦場にいるので出し直さない。出し直す兵数より多く残っていれば、その兵数まで減らす
--     （Heiki.taiHerasuOf。壊した隊が同じ兵数のまま残ると、動かない出撃で同じ兵器を何度でも壊して 3 段が進まなかった）
--   - 将が倒れて兵だけが残っている隊は、兵器が壊されて待つ間に、残りを敗走で外しておく（出し直す時に同じ部隊 ID を使う）
--   - 将が倒れているが、待てば自分で戦場に戻る隊（帳簿の再起待ちで予備兵がある。GundanService.modoruMachiKa。#366）は、
--     残りの兵を外さず、出し直さない（Heiki.taiHandanOf の Matsu。将は帳簿の再起で戻り、配置の heiki の方針で兵器へ向かう。
--     記録は TaiMatsu）。もう戻らない撃破の後は、上の 2 行のとおり
-- - 櫓（Heiki.luau の櫓の表。#245 の PM判断 2026-12-03 20:15）は、出撃で見えない錨の箱を置く（当たり・接触・空間クエリなし。
--   模型はクライアントの描き手が描く。#304）。兵器の働き YaguraKuzusu で崩す: Attribute の Jotai を Kuzureta に替え、
--   敵軍の軍全体の士気を YaguraShikiSage だけ下げる（ShikiService.sageru。
--   1 つにつき 1 回）。兵器の欄 yagura の櫓が全部崩れるまで、その兵器は出ない（Heiki.dekiruKa を susumu と mukauKa へ渡す）
-- - 耐久が減って危ない時（Heiki の Kiki）は、フォルダの Attribute（Heiki.KIKI_ATTRIBUTE）に連番と兵器を書く。クライアント
--   （HikeiNoticeController）が「<名前>が危ない！ 救援を」の札を出す（守る人物の瀕死と同じ形。新しい Remote は作らない）
-- - 箱の Model の Attribute に、DisplayName（名前の符号。#420）・Jotai・Taikyu・MaxTaikyu・Nokori（残り秒の切り上げ）を書く
-- - 見た目（#303）: 箱は見えない錨（Transparency 1。頭上の帯の Adornee と PrimaryPart）で、部品の模型と働く動きは
--   クライアントの描き手（OkimonoEgakuController）が、表の見た目の種類（Heiki.luau の欄 mitame。形は OkimonoMitame.luau）で
--   描く。サーバーは Model の Attribute に、Mitame（見た目の種類）・Ichi（置く場所。Y は地面の高さ）・Muki（模型の正面を
--   狙う先へ向ける yaw。度）・Nerai1・Nerai2…（狙う先。表の働きの門・櫓の場所。Y は地面の高さ。櫓は、門の壁に当てずに測った
--   足もとの地面。#311）を、置く時に 1 度だけ書く。
--   狙う先は表（配置の門の表と櫓の表）から引き、門や櫓の Instance は探さない
--
-- 窓口
-- - DumpHeiki で、兵器ごとの状態（id・jotai・taikyu・maxTaikyu・nokori・deta・kowasareta・hataraita・ban・kyotenMikata・mukau・
--   働きを起こすまでの待ち monMachi（秒。待たない兵器は 0）・進む秒 susumuByo・打つ秒 utsuByo（働いた時から。並び）・
--   働きを起こす予定 hatarakuAt と起こした時 hatarakiAt（出撃からの秒。まだなら無い。#312）・
--   撃ち続ける兵器の utsu（#345。1 発目の秒 hajime・間隔 kankaku・飛ぶ秒 tobuByo・行の着弾の中心 x, z・半径 hankei・1 発の
--   上限 kazu・寄せる時のいちばん近い距離 yoseMin と届く距離 todoku と、この出撃で放した数 hanatta・着いた数 chakudan・
--   倒した数 taoshita・寄せた発の数 yoseta・最後に放した発の着く所 mato（発の番号 n・放した時 at・中心 x, z・寄せたか
--   yoseta・数えた敵の下忍の個体の数 yose。0 なら行の場所）・最後の着弾 saigo（着いた所 x, z はずれを足した後。その発の
--   中心 matoX, matoZ と yose も）・
--   壊しに来る部隊 kogekite と、守りに来る部隊 mamorite の、部隊 ID・兵数・兵器までの距離 kyori・交戦の相手の部隊 ID kosen
--   （「,」でつなぐ。交戦していなければ false。#346）・壊せる距離の内か uchi。守りに来る部隊は、護衛の判断で動いているか
--   goei・兵器のそばにいるか soba も）と、出撃からの秒（now・段が番になった banAt・手前の拠点が味方軍のものになった
--   kyotenAt・出た detaAt。まだなら無い）・まだ出ていない兵器が待っているもの machi（Ban・Kyoten・Yagura）と、出来事の記録を
--   JSON で返す（文字は ASCII だけ）
-- - SetHeikiTaikyu <兵器 ID> <耐久> で、守っている兵器の耐久を決める（0 で、次に進めた時に壊される）
-- - SetHeikiNokori <兵器 ID> <秒> で、守っている兵器の働くまでの残り秒（壊された兵器は出し直しまでの残り秒）を決める
--   （0 で、次に進めた時に働く・出し直す。#311）
-- - DamageHeiki <兵器 ID> <量> で、守っている兵器に、次に進めた時のダメージを足す
-- - KuzusuYagura <櫓 ID か all> で、櫓を崩す（投石機を働かせずに6 段の衝車の番を確かめる）

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local Haichi = require(ReplicatedStorage.Shared.Haichi)
local Heiki = require(ReplicatedStorage.Shared.Heiki)
local Hoshin = require(ReplicatedStorage.Shared.Hoshin)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local MojiFuda = require(ReplicatedStorage.Shared.MojiFuda)
local OkimonoMitame = require(ReplicatedStorage.Shared.OkimonoMitame)
local KaseiJonin = require(ReplicatedStorage.Shared.KaseiJonin)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local ButaiService = require(script.Parent.ButaiService)
local DankaiService = require(script.Parent.DankaiService)
local EnemyService = require(script.Parent.EnemyService)
local GundanService = require(script.Parent.GundanService)
local HoshinService = require(script.Parent.HoshinService)
local JoninService = require(script.Parent.JoninService)
local KukakuService = require(script.Parent.KukakuService)
local KyotenService = require(script.Parent.KyotenService)
local KowasemonoService = require(script.Parent.KowasemonoService)
local MonService = require(script.Parent.MonService)
local ShikiService = require(script.Parent.ShikiService)
local StageService = require(script.Parent.StageService)

local HeikiService = {}

-- 兵器の出来事（Deta・Hataraita・Kowasareta など。Heiki.Dekigoto）が起きた。戦況の台詞（SenkyoSerifuService）が受ける（#252）
local dekigotoEvent = Instance.new("BindableEvent")
HeikiService.dekigoto = dekigotoEvent.Event :: RBXScriptSignal<string, string, string>

-- 兵器を持つ軍（守る側）と、壊しに来る軍
local MOCHINUSHI: Gun.Gun = "Mikatagun"

-- 見えない錨の箱の大きさ（スタッド）、頭上の帯の高さ（箱の上から）と大きさ（ピクセル）
local HAKO_SIZE = Vector3.new(10, 8, 10)
-- 帯は、兵器のそばで戦う将の名札（頭の上 2.4 + 頭の持ち上げ。Appearance.luau）より上に出す（#271。6 ではスマホ幅で
-- 名札と同じ高さに重なった）。13 ではスマホ幅でカメラが近い時（兵器の 18 南）に帯が画面の上の外へ出たので 10（#271 の
-- PM判断 2026-12-04 17:10。近い時に見えることを先にする）。10 では近い時に上の HUD（士気の帯と目標の行）に重なったので 8
local OBI_TAKASA = 8
local OBI_SIZE = Vector2.new(170, 50)
local OBI_COLOR = Color3.fromRGB(110, 190, 120)
-- 櫓の見えない錨の箱の大きさ
local YAGURA_SIZE = Vector3.new(12, 30, 12)

type Okimono = {
	teigi: Heiki.Teigi,
	-- 名前の符号（Heiki.nameFugoOf。#420）
	mei: string,
	state: Heiki.State,
	-- 置く場所（ワールド）
	x: number,
	z: number,
	model: Model?,
	-- 窓口で足した、次に進めた時のダメージ
	tashi: number,
	-- 見た目の狙う先（ワールド。表の働きの門・櫓の場所）と、模型の正面の向き（yaw。度）
	nerai: { OkimonoMitame.Ten },
	muki: number,
	-- 出撃からの秒（窓口用。#346）。段が番になった時・番の間に手前の拠点が味方軍のものだった最初の時・出た時（出し直しのたびに
	-- 書き直す）。まだなら nil
	banAt: number?,
	kyotenAt: number?,
	detaAt: number?,
	-- 働きを起こす予定の時（門の前まで進んで打つ兵器が、最後の一打を待っている。#312）と、起こした時（出撃からの秒）
	hatarakuAt: number?,
	hatarakiAt: number?,
	-- 撃ち続ける兵器（#345）の、この出撃で放した数・着いた数・倒した下忍の個体の数と、最後の着弾（窓口用）
	utsuHanatta: number,
	utsuChakudan: number,
	utsuTaoshita: number,
	utsuSaigo: { [string]: any }?,
	-- 着く所を敵へ寄せた発の数と、最後に放した発の着く所（窓口用。#345 の PM判断 2026-12-06）
	utsuYoseta: number,
	utsuMato: { [string]: any }?,
	-- 今の値の組（#405。Config.luau の Heiki 節の Kumi の行の名前。始めは表の行の欄 kumi。段の効果 HeikiKae で替わる。
	-- nil は節の値）
	kumi: string?,
}

-- 放す時に決めた、その発の着く所の中心（ワールド。発ごとのずれを足す前）と、数えた敵の下忍の個体の数（0 なら行の場所）
type UtsuMato = { x: number, y: number, z: number, yose: number }

-- 着弾で下忍の個体に与えるダメージ（必ず倒す。1 発で倒す数は、表の行の欄 utsu の kazu で決める）
local UTSU_DAMAGE = 1e6

-- この出撃の兵器（表の順）。兵器の表の無いステージとロビーでは空
local okimonoList: { Okimono } = {}
local stageId: string? = nil
-- 危機の合図の連番（サーバーを止めるまで増やす）
local kikiKaisu = 0
-- 出来事の記録（窓口用。出撃ごとに空にする）
local kiroku: { { at: number, dekigoto: string, id: string } } = {}
local battleAt: number? = nil
-- この出撃の櫓（表の順）と、崩れた櫓の ID の集合
type YaguraOkimono = { teigi: Heiki.Yagura, x: number, z: number, model: Model? }
local yaguraList: { YaguraOkimono } = {}
local kuzureta: { [string]: boolean } = {}
-- 兵器 ID → 壊しに来る隊（配置の heiki がその兵器の、相手の軍の部隊。サービスが読む配置から）と、この出撃の人数
local taiOf: { [string]: { Haichi.Butai } } = {}
local partySize: number? = nil

-- 兵器 okimono を数える値（#405。今の値の組で上書きした Heiki 節の値。組の無い兵器は節の値そのもの）
local function paramsOf(okimono: Okimono): Heiki.Params
	return Heiki.paramsOf(okimono.kumi)
end

-- 壊せる物の的の ID（#564。将のキャラクター ID と重ならない）
local function monoIdOf(okimono: Okimono): string
	return `Heiki:{okimono.teigi.id}`
end

-- 兵器 okimono を壊せる物の的に登録する（#564。守っている間だけ狙える。壊しに来るのは配置の heiki がこの兵器の相手の軍の部隊）
local function toroku(okimono: Okimono)
	local teigi = okimono.teigi
	KowasemonoService.register({
		id = monoIdOf(okimono),
		gun = MOCHINUSHI,
		partOf = function(): BasePart?
			local model = okimono.model
			local hako = if model then model:FindFirstChild("Hako") else nil
			return if hako and hako:IsA("BasePart") then hako else nil
		end,
		hankei = HAKO_SIZE.X / 2,
		neraeru = function(): boolean
			return okimono.state.jotai == "Mamoru"
		end,
		semeteKa = function(butaiId: string): boolean
			return HoshinService.heikiOf(butaiId) == teigi.id
		end,
		ukeru = function(ryo: number)
			if okimono.state.jotai == "Mamoru" then
				okimono.tashi += ryo
			end
		end,
		taikyuOf = function(): number
			return okimono.state.taikyu
		end,
		paramsOf = function(): Heiki.Params
			return paramsOf(okimono)
		end,
	})
end

local function folderOf(): Folder
	local folder = workspace:FindFirstChild(Heiki.FOLDER)
	if folder and folder:IsA("Folder") then
		return folder
	end
	local made = Instance.new("Folder")
	made.Name = Heiki.FOLDER
	made.Parent = workspace
	return made
end

-- 出撃からの秒（戦闘のフェーズに入る前は 0）
local function keikaOf(): number
	local kara = battleAt
	return if kara then math.round((os.clock() - kara) * 10) / 10 else 0
end

local function nokosu(dekigoto: string, id: string)
	table.insert(kiroku, { at = keikaOf(), dekigoto = dekigoto, id = id })
end

local function find(id: unknown): Okimono?
	for _, okimono in okimonoList do
		if okimono.teigi.id == id then
			return okimono
		end
	end
	return nil
end

local function label(name: string, y: number, height: number, parent: Instance): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.Position = UDim2.fromOffset(0, y)
	text.Size = UDim2.new(1, 0, 0, height)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.3
	text.Text = ""
	text.Parent = parent
	return text
end

-- 置く場所に、見えない錨の箱と頭上の帯を作る。もうあれば作らない。見た目の Attribute は、クライアントが Model を受け取った
-- 時に読めるよう、親に付ける前に書く
-- 櫓の足もとの地面の高さ。門の線の壁の上に載る櫓（#311。模型は地面からの高さで組んである）の真下には門の壁があるので、
-- 門の壁と扉（MonService が置く）には光線を当てない
local function yaguraJimenOf(x: number, z: number): number?
	local mon = workspace:FindFirstChild(MonService.FOLDER)
	return Ground.heightAt(x, z, nil, if mon then { mon } else nil)
end

local function tsukuru(okimono: Okimono): Model
	local old = okimono.model
	if old and old.Parent then
		return old
	end
	local y = Ground.heightAt(okimono.x, okimono.z) or 0
	local model = Instance.new("Model")
	model.Name = okimono.teigi.id
	model:SetAttribute("DisplayName", okimono.mei)
	model:SetAttribute("Mitame", okimono.teigi.mitame)
	model:SetAttribute("Ichi", Vector3.new(okimono.x, y, okimono.z))
	model:SetAttribute("Muki", okimono.muki)
	for index, ten in okimono.nerai do
		-- 狙う先が櫓なら、櫓の足もとの地面（櫓の模型と同じ基準。門の壁の上の端に当てない）
		local jimen: number? = nil
		for _, yagura in yaguraList do
			if yagura.x == ten.x and yagura.z == ten.z then
				jimen = yaguraJimenOf(ten.x, ten.z)
			end
		end
		model:SetAttribute(`Nerai{index}`, Vector3.new(ten.x, jimen or Ground.heightAt(ten.x, ten.z) or y, ten.z))
		-- 狙う先が門なら、その門の ID（描き手が、打つたびに扉を揺らす。#312）
		model:SetAttribute(`NeraiMon{index}`, ten.mon)
	end
	-- 守っている間に撃ち続ける兵器（#345）の、1 発目の秒・間隔・行の着弾の中心・散らばり（描き手が弧と着弾を描く。出た時刻
	-- UtsuAt は、出るたびに書く。utsuHajimeru。発ごとの着く所 UtsuMato は、放すたびに書く。utsuNerau）
	local utsu = okimono.teigi.utsu
	if utsu then
		local ux, uz = okimono.x - okimono.teigi.x + utsu.x, okimono.z - okimono.teigi.z + utsu.z
		model:SetAttribute("UtsuHajime", utsu.hajime)
		model:SetAttribute("UtsuKankaku", utsu.kankaku)
		model:SetAttribute("UtsuSaki", Vector3.new(ux, Ground.heightAt(ux, uz) or y, uz))
		model:SetAttribute("UtsuChirashi", utsu.chirashi)
	end
	local hako = Instance.new("Part")
	hako.Name = "Hako"
	hako.Anchored = true
	-- 当たり・接触・空間クエリを切る（道の上に置くので、個体が箱の上に置かれたり引っ掛かったりしないように）
	hako.CanCollide = false
	hako.CanTouch = false
	hako.CanQuery = false
	hako.Transparency = 1
	hako.Size = HAKO_SIZE
	hako.CFrame = CFrame.new(okimono.x, y + HAKO_SIZE.Y / 2, okimono.z)
	hako.Parent = model
	model.PrimaryPart = hako
	local billboard = Instance.new("BillboardGui")
	billboard.Name = OkimonoMitame.OBI
	billboard.Size = UDim2.fromOffset(OBI_SIZE.X, OBI_SIZE.Y)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, HAKO_SIZE.Y / 2 + OBI_TAKASA, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 400
	-- 帯の文は符号で書き、見る画面が今の言語の文にする（#392・#420）
	MojiFuda.kaku(label("Namae", 0, 20, billboard), okimono.mei)
	local waku = Instance.new("Frame")
	waku.Name = "Waku"
	waku.Position = UDim2.fromOffset(0, 22)
	waku.Size = UDim2.new(1, 0, 0, 8)
	waku.BackgroundColor3 = Color3.new(0, 0, 0)
	waku.BackgroundTransparency = 0.35
	waku.BorderSizePixel = 0
	waku.Parent = billboard
	local nakami = Instance.new("Frame")
	nakami.Name = "Nakami"
	nakami.Size = UDim2.fromScale(1, 1)
	nakami.BackgroundColor3 = OBI_COLOR
	nakami.BorderSizePixel = 0
	nakami.Parent = waku
	label("Nokori", 32, 18, billboard)
	billboard.Adornee = hako
	billboard.Parent = model
	model.Parent = folderOf()
	okimono.model = model
	return model
end

local function kesu(okimono: Okimono)
	local model = okimono.model
	okimono.model = nil
	if model then
		model:Destroy()
	end
end

-- 今の状態を、頭上の帯と Attribute に写す（模型の姿は、クライアントの描き手が Attribute の Jotai から描く）
local function utsusu(okimono: Okimono)
	local state = okimono.state
	local jotai = state.jotai
	if jotai == "Machi" or jotai == "Owari" then
		kesu(okimono)
		return
	end
	local model = tsukuru(okimono)
	model:SetAttribute("Jotai", jotai)
	model:SetAttribute("Taikyu", math.ceil(state.taikyu))
	model:SetAttribute("MaxTaikyu", paramsOf(okimono).MaxTaikyu)
	model:SetAttribute("Nokori", math.ceil(state.nokori))
	local billboard = model:FindFirstChild(OkimonoMitame.OBI)
	local waku = if billboard then billboard:FindFirstChild("Waku") else nil
	local nakami = if waku then waku:FindFirstChild("Nakami") else nil
	if nakami and nakami:IsA("Frame") then
		nakami.Size = UDim2.fromScale(Heiki.wariaiOf(state, paramsOf(okimono)), 1)
	end
	local nokori = if billboard then billboard:FindFirstChild("Nokori") else nil
	if nokori and nokori:IsA("TextLabel") then
		MojiFuda.kaku(nokori, Heiki.nokoriFugoOf(state))
	end
end

-- 兵器 okimono に関わる部隊。1 つ目は壊しに来る部隊（配置の heiki がこの兵器の、相手の軍の部隊）、2 つ目は守りに来る部隊
-- （兵器を持つ軍の、戦線の攻める先の並びに兵器の手前の拠点がある部隊。窓口用）
local function kakawariOf(okimono: Okimono): ({ Heiki.Kogekite }, { Heiki.Kogekite })
	local kogekite: { Heiki.Kogekite } = {}
	local mamorite: { Heiki.Kogekite } = {}
	local teigi = okimono.teigi
	for _, butai in ButaiService.list() do
		local kogeki = butai.gun ~= MOCHINUSHI and HoshinService.heikiOf(butai.id) == teigi.id
		local mamori = butai.gun == MOCHINUSHI and Heiki.mamoruKa(teigi, HoshinService.sensenOf(butai.id))
		if kogeki or mamori then
			local dx, dz = butai.position.x - okimono.x, butai.position.z - okimono.z
			local goei = if mamori then HoshinService.goeiOf(butai.id) else nil
			local goeiKa = goei ~= nil and goei.x == okimono.x and goei.z == okimono.z
			local aiteList = ButaiService.aiteListOf(butai.id)
			local item: Heiki.Kogekite = {
				id = butai.id,
				heisu = butai.heisu,
				kyori = math.sqrt(dx * dx + dz * dz),
				kosen = ButaiService.aiteOf(butai.id) ~= nil,
				aite = table.concat(aiteList, ","),
				-- この兵器を護衛する判断で動いているか（守りに来る部隊だけ。#346）
				goei = if mamori then goeiKa else nil,
			}
			table.insert(if kogeki then kogekite else mamorite, item)
		end
	end
	return kogekite, mamorite
end

local function kyotenMikata(okimono: Okimono): boolean
	local kyoten = KyotenService.get(okimono.teigi.kyoten)
	return kyoten ~= nil and kyoten.gun == MOCHINUSHI
end

-- 兵器が出てよいか（欄 yagura の櫓が全部崩れているか）
local function dekiruKa(okimono: Okimono): boolean
	return Heiki.dekiruKa(okimono.teigi, kuzureta)
end

-- 両軍の部隊が、今この兵器の場所へ向かうか（守っている間と、次に進めた時に出る間。Heiki.mukauKa）
local function mukauKa(okimono: Okimono): boolean
	return Heiki.mukauKa(
		okimono.state,
		DankaiService.imaOf() == okimono.teigi.dan,
		kyotenMikata(okimono),
		dekiruKa(okimono)
	)
end

-- 櫓の見えない錨の箱を置き、今の姿（立っている Tatsu か、崩れた Kuzureta）を Attribute の Jotai に写す（#304）。部品の模型
-- （城の隅櫓と同じ見た目・崩れた後の残骸と傾いた屋根）は、クライアントの描き手（OkimonoEgakuController）が、櫓の表の見た目の
-- 種類（Attribute の Mitame）で描く。崩れる変わり目をクライアントが見られるよう、Model は作り直さない
local function yaguraTsukuru(yagura: YaguraOkimono)
	local model = yagura.model
	if not model or not model.Parent then
		local y = yaguraJimenOf(yagura.x, yagura.z) or 0
		local made = Instance.new("Model")
		made.Name = yagura.teigi.id
		made:SetAttribute("DisplayName", yagura.teigi.name)
		made:SetAttribute("Mitame", yagura.teigi.mitame)
		made:SetAttribute("Ichi", Vector3.new(yagura.x, y, yagura.z))
		made:SetAttribute("Muki", 0)
		made:SetAttribute("Jotai", "Tatsu")
		local hako = Instance.new("Part")
		hako.Name = "Hako"
		hako.Anchored = true
		hako.CanCollide = false
		hako.CanTouch = false
		hako.CanQuery = false
		hako.Transparency = 1
		hako.Size = YAGURA_SIZE
		hako.CFrame = CFrame.new(yagura.x, y + YAGURA_SIZE.Y / 2, yagura.z)
		hako.Parent = made
		made.PrimaryPart = hako
		made.Parent = folderOf()
		yagura.model = made
		model = made
	end
	model:SetAttribute("Jotai", if kuzureta[yagura.teigi.id] == true then "Kuzureta" else "Tatsu")
end

-- 櫓 id を崩す。崩したら true（もう崩れているか、無ければ false）。敵軍の軍全体の士気を下げる
local function kuzusuYagura(id: string): boolean
	for _, yagura in yaguraList do
		if yagura.teigi.id == id and not kuzureta[id] then
			kuzureta[id] = true
			yaguraTsukuru(yagura)
			nokosu("YaguraKuzureta", id)
			local aite = Gun.opponentOf(MOCHINUSHI)
			local mae, ato = ShikiService.sageru(aite, Config.Heiki.YaguraShikiSage, "YaguraKuzusu")
			nokosu("ShikiSageru", `{aite}:{tostring(mae)}>{tostring(ato)}`)
			print(`[Heiki] 櫓 {id} が崩れた`)
			return true
		end
	end
	return false
end

-- 働いた兵器の働きを、表の順に起こす
local function hataraku(okimono: Okimono, stage: string)
	local teigi = okimono.teigi
	for _, hataraki in teigi.hataraki do
		if hataraki.shurui == "MonAkeru" then
			local mon = hataraki.mon :: string
			nokosu(if MonService.akeru(mon) then "MonAkeru" else "MonAkeruShippai", mon)
		elseif hataraki.shurui == "ShikiSageru" then
			local gun = hataraki.gun :: Gun.Gun
			local mae, ato = ShikiService.sageru(gun, Heiki.shikiSageOf(stage, teigi.id) or 0, "HeikiHataraita")
			nokosu("ShikiSageru", `{gun}:{tostring(mae)}>{tostring(ato)}`)
		elseif hataraki.shurui == "YaguraKuzusu" then
			for _, id in hataraki.yagura or {} do
				kuzusuYagura(id)
			end
		end
	end
	-- 守り切った時の士気（値の組で 0 にした兵器は上げず、知らせも出さない。#405）
	local shikiMamotta = paramsOf(okimono).ShikiMamotta
	local kekka = if shikiMamotta > 0 then ShikiService.ageru(MOCHINUSHI, shikiMamotta, "HeikiMamotta") else nil
	nokosu("ShikiMamotta", `{MOCHINUSHI}:{if kekka then `{kekka.mae}>{kekka.ato}` else "-"}`)
	DankaiService.heikiHataraita(teigi.id)
end

-- 壊しに来る隊 entry の、兵器を出し直す時の扱い（Heiki.taiHandanOf）
local function taiHandan(entry: Haichi.Butai): Heiki.TaiHandan
	local jonin = if entry.jonin then JoninService.get(entry.jonin) else nil
	return Heiki.taiHandanOf({
		joninAru = jonin ~= nil,
		shuryo = jonin ~= nil and jonin.shuryo,
		taoreta = jonin ~= nil and Jonin.isDefeated(jonin),
		butaiAru = ButaiService.get(entry.id) ~= nil,
		taijo = GundanService.jotaiOf(entry.id) == "Taijo",
		modoru = GundanService.modoruMachiKa(entry.id),
	})
end

-- 壊されて出し直しを待つ兵器の、将が倒れて兵だけが残っている隊を、敗走で外す（出し直す時に同じ部隊 ID を使えるようにする）
local function katazukeruTai(okimono: Okimono)
	for _, entry in taiOf[okimono.teigi.id] or {} do
		if taiHandan(entry) == "Katazuke" and GundanService.haisoSaseru(entry.id) > 0 then
			nokosu("TaiKatazuke", entry.id)
		end
	end
end

-- 出し直した兵器へ、壊しに来る隊を出し直す（冒頭の説明）
local function dashinaosuTai(okimono: Okimono, stage: string)
	local kaisu = okimono.state.kowasareta
	for _, entry in taiOf[okimono.teigi.id] or {} do
		local handan = taiHandan(entry)
		local joninId = entry.jonin
		local center = ButaiService.kyotenPosition(entry.kyoten)
		local moto = Haichi.heisuOf(stage, entry.id, partySize)
		local heisu = if moto then Heiki.dashiNaoshiTaiHeisuOf(moto, kaisu) else 0
		if handan == "Iru" and moto then
			-- 将が生きて残っている隊は、出し直す兵数まで減らす（帳簿の損耗は、次の間隔に帳簿が部隊の兵数へ合わせて数える）
			local butai = ButaiService.get(entry.id)
			local herasu = if butai then Heiki.taiHerasuOf(butai.heisu, moto, kaisu) else 0
			if herasu > 0 then
				ButaiService.changeHeisu(entry.id, -herasu, true)
				nokosu("TaiHerasu", `{entry.id}:{heisu}`)
				continue
			end
		end
		if handan ~= "Dasu" or not joninId or not center or heisu <= 0 then
			nokosu(`Tai{handan}`, entry.id)
			continue
		end
		if not GundanService.dashinaosu(entry.id, heisu) then
			nokosu("TaiShippai", `{entry.id}:chobo`)
			continue
		end
		local zure = entry.deruZure
		local butai = ButaiService.add({
			id = entry.id,
			gun = entry.gun,
			heisu = heisu,
			position = { x = center.x + (if zure then zure.x else 0), z = center.z + (if zure then zure.z else 0) },
			jonin = joninId,
			kyoten = entry.kyoten,
		})
		if not butai then
			-- 同じ ID の部隊がいないことは先に確かめてあるので、起きないはず（帳簿だけ健在の軍団が残る。DumpGundan の問題に出る）
			nokosu("TaiShippai", `{entry.id}:butai`)
			warn(`[Heiki] 壊しに来る隊 {entry.id} を作れなかった`)
			continue
		end
		JoninService.saiki(joninId, entry.kyoten, { x = butai.position.x, z = butai.position.z }, 1)
		JoninService.setButai(joninId, entry.id)
		nokosu("TaiDashinaoshi", `{entry.id}:{heisu}`)
		print(
			`[Heiki] {stage} の兵器 {okimono.teigi.id} を壊しに来る隊 {entry.id} を兵 {heisu} で出し直した（{kaisu} 回目）`
		)
	end
end

-- 兵器から、見た目の 1 つ目の狙う先（門の前まで進んで打つ兵器の門。#312）までの水平の距離。狙う先が無ければ 0
local function neraiKyoriOf(okimono: Okimono): number
	local ten = okimono.nerai[1]
	if not ten then
		return 0
	end
	local dx, dz = ten.x - okimono.x, ten.z - okimono.z
	return math.sqrt(dx * dx + dz * dz)
end

-- 働いた兵器の働きを起こす（戦況の台詞の出来事 → 表の働き → 士気 → 段への知らせ）
local function hatarakiOkosu(okimono: Okimono, stage: string)
	okimono.hatarakiAt = keikaOf()
	dekigotoEvent:Fire(stage, okimono.teigi.id, "Hataraita")
	hataraku(okimono, stage)
end

-- 着弾で倒した数を数える人（#345）: 倒れていない出撃メンバーのうち、兵器にいちばん近い人。いなければ nil
local function utsuHitoOf(okimono: Okimono): Player?
	local hito: Player? = nil
	local chikai = math.huge
	for _, member in StageService.getMembers() do
		local character = member.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
			local dx, dz = root.Position.X - okimono.x, root.Position.Z - okimono.z
			local kyori = dx * dx + dz * dz
			if kyori < chikai then
				hito, chikai = member, kyori
			end
		end
	end
	return hito
end

-- 着弾と、着く所を寄せる先の候補（両軍の体。選ぶのは Heiki.ataruOf・yoseOf。味方の軍の体と将の体は選ばれない）。
-- 2 つ目は、候補と同じ並びの体
local function utsuKouhoOf(): ({ Heiki.Mato }, { Model })
	local mato: { Heiki.Mato } = {}
	local refs: { Model } = {}
	for _, gun in { MOCHINUSHI, Gun.opponentOf(MOCHINUSHI) } do
		for _, target in EnemyService.getTargets(gun) do
			local position: Vector3 = target.position
			table.insert(mato, {
				x = position.X,
				z = position.Z,
				gun = gun,
				shurui = EnemyService.kindOf(target.ref) or "",
			})
			table.insert(refs, target.ref)
		end
	end
	return mato, refs
end

-- 撃ち続ける兵器が n 発目を放す時に、着く所の中心を決めて Attribute に書く（#345 の PM判断 2026-12-06。冒頭の説明）
local function utsuNerau(okimono: Okimono, utsu: Heiki.Utsu, model: Model, n: number): UtsuMato
	-- 行の場所（ワールド。UtsuSaki と同じ）
	local tx, tz = okimono.x - okimono.teigi.x + utsu.x, okimono.z - okimono.teigi.z + utsu.z
	local kouho = utsuKouhoOf()
	local yx, yz, yose = Heiki.yoseOf(utsu, okimono.x, okimono.z, tx, tz, kouho, MOCHINUSHI)
	local x, z = OkimonoMitame.utsuMatoMarumeOf(yx), OkimonoMitame.utsuMatoMarumeOf(yz)
	local jimen = Ground.heightAt(x, z) or Ground.heightAt(okimono.x, okimono.z) or 0
	local y = OkimonoMitame.utsuMatoMarumeOf(jimen)
	model:SetAttribute(OkimonoMitame.UTSU_MATO_ATTRIBUTE, OkimonoMitame.utsuMatoTextOf(n, x, y, z))
	if yose > 0 then
		okimono.utsuYoseta += 1
	end
	okimono.utsuMato = {
		n = n,
		at = keikaOf(),
		x = math.round(x * 10) / 10,
		z = math.round(z * 10) / 10,
		yoseta = yose > 0,
		yose = yose,
	}
	return { x = x, y = y, z = z, yose = yose }
end

-- 撃ち続ける兵器の n 発目が着いた（#345）。放す時に決めた中心 chushin に、発ごとのずれを足した所へ、着弾の当たりを出す
-- （冒頭の説明）
local function utsuChakudan(okimono: Okimono, utsu: Heiki.Utsu, n: number, chushin: UtsuMato)
	local zx, zz = OkimonoMitame.utsuZureOf(n, utsu.chirashi)
	local x = chushin.x + zx
	local z = chushin.z + zz
	local mato, refs = utsuKouhoOf()
	local hito = utsuHitoOf(okimono)
	local origin = Vector3.new(x, Ground.heightAt(x, z) or 0, z)
	local taoshita = 0
	for _, index in Heiki.ataruOf(utsu, x, z, mato, MOCHINUSHI) do
		local hit = if utsu.futtobi
			then {
				reaction = "Knockback" :: Config.Reaction,
				origin = origin,
				force = Config.Heiki.UtsuKnockback,
			}
			else nil
		-- silent: 兵数の減少を拠点の耐久に数えない
		if EnemyService.damage(refs[index], UTSU_DAMAGE, hito, hit, true) then
			taoshita += 1
		end
	end
	okimono.utsuChakudan += 1
	okimono.utsuTaoshita += taoshita
	okimono.utsuSaigo = {
		n = n,
		at = keikaOf(),
		x = math.round(x * 10) / 10,
		z = math.round(z * 10) / 10,
		kouho = #mato,
		taoshita = taoshita,
		hito = if hito then hito.Name else false,
		matoX = math.round(chushin.x * 10) / 10,
		matoZ = math.round(chushin.z * 10) / 10,
		yose = chushin.yose,
	}
end

-- 撃ち続ける兵器が出た（出し直しも。#345）。出た時刻を Attribute に書き、守っている間、表の秒ごとに放す
local function utsuHajimeru(okimono: Okimono)
	local utsu = okimono.teigi.utsu
	local model = okimono.model
	if not utsu or not model then
		return
	end
	local deta = okimono.state.deta
	local at = workspace:GetServerTimeNow()
	-- 前の出番の最後の発の着く所を消してから、出た時刻を書く（描き手が、新しい出番の同じ番号の発に前の値を使わない）
	model:SetAttribute(OkimonoMitame.UTSU_MATO_ATTRIBUTE, nil)
	model:SetAttribute("UtsuAt", at)
	local ugoki = OkimonoMitame.ugokiOf(okimono.teigi.mitame)
	task.spawn(function()
		local n = 0
		while true do
			n += 1
			local hanatsu, tsuku = OkimonoMitame.utsuByoOf(ugoki, utsu.hajime, utsu.kankaku, n)
			local matsu = at + hanatsu - workspace:GetServerTimeNow()
			if matsu > 0 then
				task.wait(matsu)
			end
			-- 放す時に、まだこの出撃の同じ出番で守っているか（働いた・壊された・片付けた・出撃し直した後は放さない）
			if
				table.find(okimonoList, okimono) == nil
				or okimono.state.jotai ~= "Mamoru"
				or okimono.state.deta ~= deta
			then
				return
			end
			okimono.utsuHanatta += 1
			local ban = n
			-- 着く所は放す時に決める（着くまでに敵が動いても変えない）。決められなかった発は出さない（次の発は続ける）
			local kimatta, chushin = pcall(utsuNerau, okimono, utsu, model, ban)
			if not kimatta then
				nokosu("Shippai", `{okimono.teigi.id}:UtsuNerau`)
				warn(`[Heiki] 兵器 {okimono.teigi.id} の着く所を決められなかった: {tostring(chushin)}`)
				continue
			end
			task.delay(tsuku - hanatsu, function()
				if table.find(okimonoList, okimono) == nil then
					return
				end
				local ok, problem = pcall(utsuChakudan, okimono, utsu, ban, chushin)
				if not ok then
					nokosu("Shippai", `{okimono.teigi.id}:Utsu`)
					warn(`[Heiki] 兵器 {okimono.teigi.id} の着弾が失敗した: {problem}`)
				end
			end)
		end
	end)
end

local function okosu(okimono: Okimono, dekigoto: Heiki.Dekigoto, stage: string)
	local id = okimono.teigi.id
	nokosu(dekigoto, id)
	if dekigoto == "Hataraita" then
		print(`[Heiki] {stage} の兵器 {id} が働いた`)
		-- 門の前まで進んで打つ見た目の兵器は、最後の一打まで待ってから働きを起こす（#312。冒頭の説明）
		local machi = OkimonoMitame.monAkeruMachiOf(okimono.teigi.mitame, neraiKyoriOf(okimono))
		if machi <= 0 then
			hatarakiOkosu(okimono, stage)
			return
		end
		okimono.hatarakuAt = math.round((keikaOf() + machi) * 100) / 100
		nokosu("HatarakiMachi", `{id}:{math.round(machi * 100) / 100}`)
		task.delay(machi, function()
			-- 待つ間に出撃し直した・ロビーへ戻った（この出撃の兵器でなくなった）ら起こさない
			if table.find(okimonoList, okimono) == nil then
				return
			end
			local ok, problem = pcall(hatarakiOkosu, okimono, stage)
			if not ok then
				nokosu("Shippai", `{id}:Hataraki`)
				warn(`[Heiki] 兵器 {id} の働きが失敗した: {problem}`)
			end
		end)
		return
	end
	dekigotoEvent:Fire(stage, id, dekigoto)
	if dekigoto == "Deta" then
		utsuHajimeru(okimono)
		if okimono.state.kowasareta > 0 then
			dashinaosuTai(okimono, stage)
		end
	elseif dekigoto == "Kowasareta" then
		print(`[Heiki] {stage} の兵器 {id} が壊された（{okimono.state.kowasareta} 回目）`)
		local aite = Gun.opponentOf(MOCHINUSHI)
		-- 壊された時の士気（値の組で 0 にした兵器は上げず、知らせも出さない。#405）
		local shikiKowasareta = paramsOf(okimono).ShikiKowasareta
		local kekka = if shikiKowasareta > 0 then ShikiService.ageru(aite, shikiKowasareta, "HeikiKowashita") else nil
		nokosu("ShikiKowasareta", `{aite}:{if kekka then `{kekka.mae}>{kekka.ato}` else "-"}`)
	elseif dekigoto == "Kiki" then
		kikiKaisu += 1
		folderOf():SetAttribute(Heiki.KIKI_ATTRIBUTE, Heiki.kikiTextOf(kikiKaisu, id))
	end
end

-- dt 秒だけ進める。戦闘のフェーズの間だけ
local function susumeru(dt: number)
	local stage = stageId
	if not stage or #okimonoList == 0 or StageService.getPhase() ~= "Battle" then
		return
	end
	if not battleAt then
		battleAt = os.clock()
	end
	-- 段の番は、この回の初めに 1 度だけ読む（兵器が働いて段が進んでも、同じ回のほかの兵器は前の番のまま進める）
	local ima = DankaiService.imaOf()
	local keika = keikaOf()
	for _, okimono in okimonoList do
		local state = okimono.state
		-- 窓口用の時刻（#346。兵器が出るまでの秒を、段の番・手前の拠点のどちらを待ったかに分けて読む）
		if ima == okimono.teigi.dan then
			okimono.banAt = okimono.banAt or keika
			if kyotenMikata(okimono) then
				okimono.kyotenAt = okimono.kyotenAt or keika
			end
		end
		-- 近くの斬り・鉄砲は当たった時に tashi へ足してある。遠くの押す力はここで足す（#564）
		if state.jotai == "Mamoru" then
			KowasemonoService.tooku(monoIdOf(okimono), dt)
		end
		local damage = okimono.tashi
		okimono.tashi = 0
		if state.jotai == "Kowasareta" then
			local ok, problem = pcall(katazukeruTai, okimono)
			if not ok then
				warn(`[Heiki] 兵器 {okimono.teigi.id} の隊の片付けが失敗した: {problem}`)
			end
		end
		local dekigotoList = Heiki.susumu(state, dt, {
			ban = ima == okimono.teigi.dan,
			kyotenMikata = kyotenMikata(okimono),
			damage = damage,
			dekiru = dekiruKa(okimono),
		}, paramsOf(okimono))
		-- 見た目を先に写してから、働きと士気を起こす（1 件が失敗しても、ほかの兵器を止めない）
		utsusu(okimono)
		for _, dekigoto in dekigotoList do
			if dekigoto == "Deta" then
				okimono.detaAt = keika
			end
			local ok, problem = pcall(okosu, okimono, dekigoto, stage)
			if not ok then
				nokosu("Shippai", `{okimono.teigi.id}:{dekigoto}`)
				warn(`[Heiki] 兵器 {okimono.teigi.id} の {dekigoto} が失敗した: {problem}`)
			end
		end
	end
end

local function clear()
	for _, okimono in okimonoList do
		KowasemonoService.unregister(monoIdOf(okimono))
		kesu(okimono)
	end
	table.clear(okimonoList)
	for _, yagura in yaguraList do
		if yagura.model then
			yagura.model:Destroy()
		end
	end
	table.clear(yaguraList)
	table.clear(kuzureta)
	table.clear(kiroku)
	table.clear(taiOf)
	partySize = nil
	stageId = nil
	battleAt = nil
end

local function onStarted(info: StageService.StartInfo)
	clear()
	local list = Heiki.listOf(info.stageId)
	if #list == 0 then
		return
	end
	local stage = Stages.get(info.stageId)
	local bounds = if stage then KukakuService.bounds(stage.kukaku) else nil
	if not bounds then
		warn(`HeikiService: ステージ {info.stageId} の区画の範囲が無いので、兵器を置けない`)
		return
	end
	stageId = info.stageId
	local chushin = bounds.Position
	-- 見た目の狙う先を引く表（区画の中心から。配置の門の表と、櫓の表）
	local haichiMoto = Haichi.get(info.stageId)
	local shiken = if haichiMoto then haichiMoto.shikenMejirushi else nil
	local function monOf(id: string): OkimonoMitame.Ten?
		for _, mon in if shiken then shiken.mon or {} else {} do
			if mon.id == id then
				return { x = mon.x, z = mon.z }
			end
		end
		return nil
	end
	local function yaguraOf(id: string): OkimonoMitame.Ten?
		for _, yagura in Heiki.yaguraListOf(info.stageId) do
			if yagura.id == id then
				return { x = yagura.x, z = yagura.z }
			end
		end
		return nil
	end
	for _, teigi in list do
		local nerai = OkimonoMitame.neraiOf(teigi.mitame, teigi.hataraki, monOf, yaguraOf)
		local muki = OkimonoMitame.neraiMukiOf(teigi.x, teigi.z, nerai)
		for _, ten in nerai do
			ten.x += chushin.X
			ten.z += chushin.Z
		end
		table.insert(okimonoList, {
			teigi = teigi,
			mei = Heiki.nameFugoOf(info.stageId, teigi),
			state = Heiki.new(teigi.id),
			x = chushin.X + teigi.x,
			z = chushin.Z + teigi.z,
			model = nil,
			tashi = 0,
			nerai = nerai,
			muki = muki,
			banAt = nil,
			kyotenAt = nil,
			detaAt = nil,
			hatarakuAt = nil,
			hatarakiAt = nil,
			kumi = teigi.kumi,
			utsuHanatta = 0,
			utsuChakudan = 0,
			utsuTaoshita = 0,
			utsuSaigo = nil,
			utsuYoseta = 0,
			utsuMato = nil,
		})
		toroku(okimonoList[#okimonoList])
	end
	-- 櫓は出撃の時から立っている
	for _, teigi in Heiki.yaguraListOf(info.stageId) do
		local yagura: YaguraOkimono = { teigi = teigi, x = chushin.X + teigi.x, z = chushin.Z + teigi.z, model = nil }
		table.insert(yaguraList, yagura)
		yaguraTsukuru(yagura)
	end
	-- 壊しに来る隊（HoshinService と同じ、出撃した人数ぶんの加勢の上忍を足した配置から）
	partySize = info.partySize
	local haichi = KaseiJonin.haichiOfStage(info.stageId, info.partySize, nil, info.kawari)
	for _, butai in if haichi then haichi.butai else {} do
		local heikiId = butai.heiki
		if heikiId and butai.gun ~= MOCHINUSHI then
			local tai = taiOf[heikiId] or {}
			table.insert(tai, butai)
			taiOf[heikiId] = tai
		end
	end
end

-- 兵器 heikiId が出て守られている間（と、次に進めた時に出る間）、その場所（ワールド）。ほかは nil（壊しに来る部隊の判断へ
-- 渡す。HoshinService）
function HeikiService.ichiOf(heikiId: string): Butai.Point?
	local okimono = find(heikiId)
	if not okimono or not mukauKa(okimono) then
		return nil
	end
	return { x = okimono.x, z = okimono.z }
end

-- 軍 gun の兵器のうち、出て守られている（か、次に進めた時に出る）兵器の、手前の拠点 ID → 兵器の場所（ワールド）と名前の符号
-- （部隊の詳細の「護衛 → {名前}」。#346）。兵器を持たない軍と、当てはまる兵器が無い間は nil（守りに来る部隊の判断へ渡す。
-- HoshinService）。同じ拠点が手前の兵器が 2 つあれば、表の先の兵器
function HeikiService.machiOf(gun: Gun.Gun): { [string]: Hoshin.Okimono }?
	if gun ~= MOCHINUSHI then
		return nil
	end
	local result: { [string]: Hoshin.Okimono }? = nil
	for _, okimono in okimonoList do
		local kyoten = okimono.teigi.kyoten
		if mukauKa(okimono) and not (result and result[kyoten]) then
			local hyo = result or {}
			hyo[kyoten] = { x = okimono.x, z = okimono.z, name = okimono.mei }
			result = hyo
		end
	end
	return result
end

-- 今の段の番の兵器が、手前の拠点が味方軍のものでないために出られずに待っている、その拠点の ID（#300。表の順。同じ拠点は
-- 1 回）。待っている兵器が無ければ空（段の目標を拠点を取りに行く指示に替える判断へ渡す。DankaiService）
function HeikiService.kyotenMachiOf(): { string }
	local result: { string } = {}
	local ima = DankaiService.imaOf()
	for _, okimono in okimonoList do
		local kyoten = okimono.teigi.kyoten
		if
			not table.find(result, kyoten)
			and Heiki.kyotenMachiKa(okimono.state, ima == okimono.teigi.dan, kyotenMikata(okimono), dekiruKa(okimono))
		then
			table.insert(result, kyoten)
		end
	end
	return result
end

-- 兵器 heikiId の値の組を kumi（Config.luau の Heiki 節の Kumi の行の名前）へ替える（#405。段の効果 HeikiKae）。次に出る・
-- 出し直す時から、その組の守る秒・出し直しの秒・耐久で数える。兵器が無いか、組が無ければ false
function HeikiService.setKumi(heikiId: string, kumi: string): boolean
	local okimono = find(heikiId)
	if not okimono or not Heiki.kumiAruKa(kumi) then
		return false
	end
	okimono.kumi = kumi
	nokosu("Kumi", `{heikiId}:{kumi}`)
	return true
end

local function round(value: number): number
	return math.round(value * 10) / 10
end

-- 兵器に関わる部隊の一覧を、窓口に出す形にする（距離を丸め、兵器を壊せる距離の内か uchi を添える。壊しに来る部隊は、
-- 内にいて兵が残っていれば耐久を減らしている）。kosen は交戦の相手の部隊 ID（「,」でつなぐ。交戦していなければ false。
-- #346。前は交戦しているかだけ）。守りに来る部隊（goei のある行）は、護衛の判断で動いているか goei と、兵器のそば
-- （Hoshin 節の GoeiHankei の内）にいるか soba も添える
local function marumeru(list: { Heiki.Kogekite }): { { [string]: any } }
	local result = {}
	for _, item in list do
		local aite = item.aite
		table.insert(result, {
			id = item.id,
			heisu = item.heisu,
			kyori = round(item.kyori),
			kosen = if aite and aite ~= "" then aite else false,
			uchi = item.kyori <= Config.Heiki.KogekiKyori,
			goei = item.goei,
			soba = if item.goei ~= nil then item.kyori <= Config.Hoshin.GoeiHankei else nil,
		})
	end
	return result
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpHeiki",
		"",
		"攻城兵器（#244）ごとの状態（jotai は Machi・Mamoru・Hataraita・Kowasareta・Owari）・耐久・残り秒・出た回数・壊された回数・"
			.. "働いたか・働きを起こすまでの待ち（monMachi 秒。門の前まで進んで打つ兵器だけ。進む秒 susumuByo・打つ秒 utsuByo・"
			.. "起こす予定 hatarakuAt・起こした時 hatarakiAt。#312）・撃ち続ける兵器の utsu（間隔・行の着弾の中心・この出撃で放した数 "
			.. "hanatta・着いた数 chakudan・倒した下忍の個体の数 taoshita・着く所を敵へ寄せた発の数 yoseta・最後に放した発の"
			.. "着く所 mato（中心 x, z・寄せたか yoseta・数えた敵の下忍の個体の数 yose）・最後の着弾 saigo。#345）・"
			.. "段の番か・手前の拠点が味方軍か・両軍が兵器へ向かう間か（mukau）・壊しに来る部隊 kogekite と守りに来る"
			.. "部隊 mamorite（部隊 ID・兵数・兵器までの距離 kyori・交戦の相手の部隊 ID kosen（いなければ false）・壊せる距離の"
			.. "内か uchi。守りに来る部隊は、護衛の判断か goei・兵器のそばか soba も。#346）と、出撃からの秒（now・段が番に"
			.. "なった banAt・手前の拠点が味方軍のものになった kyotenAt・出た detaAt）・まだ出ていない兵器が待っているもの"
			.. "（machi。Ban・Kyoten・Yagura）と、櫓（#245。yagura。崩れたか kuzureta）・兵器が出てよいか（dekiru。櫓が残る間は "
			.. "false）と、出来事の記録を JSON で返す",
		function()
			local ima = DankaiService.imaOf()
			local list = {}
			for _, okimono in okimonoList do
				local state = okimono.state
				local kogekite, mamorite = kakawariOf(okimono)
				-- 門の前まで進んで打つ兵器の秒（#312。働いた時から。進む動きの無い見た目は monMachi 0 で、ほかは無い）
				local mitame = OkimonoMitame.get(okimono.teigi.mitame)
				local kyori = neraiKyoriOf(okimono)
				local jikoku = if mitame
					then OkimonoMitame.susumuJikokuOf(mitame, OkimonoMitame.ugokiOf(mitame.shurui), kyori)
					else nil
				local utsuByo: { number } = {}
				for _, byo in if jikoku then jikoku.utsu else {} do
					table.insert(utsuByo, math.round(byo * 100) / 100)
				end
				-- 撃ち続ける兵器（#345）の欄と、この出撃で放した数・着いた数・倒した数・最後の着弾
				local teigiUtsu = okimono.teigi.utsu
				local utsu = if teigiUtsu
					then {
						hajime = teigiUtsu.hajime,
						kankaku = teigiUtsu.kankaku,
						tobuByo = OkimonoMitame.ugokiOf(okimono.teigi.mitame).UtsuTobuByo,
						x = round(okimono.x - okimono.teigi.x + teigiUtsu.x),
						z = round(okimono.z - okimono.teigi.z + teigiUtsu.z),
						hankei = teigiUtsu.hankei,
						kazu = teigiUtsu.kazu,
						yoseMin = Config.Heiki.UtsuYoseMin,
						todoku = Heiki.todokuOf(teigiUtsu),
						hanatta = okimono.utsuHanatta,
						chakudan = okimono.utsuChakudan,
						taoshita = okimono.utsuTaoshita,
						yoseta = okimono.utsuYoseta,
						mato = okimono.utsuMato,
						saigo = okimono.utsuSaigo,
					}
					else nil
				table.insert(list, {
					id = okimono.teigi.id,
					mitame = okimono.teigi.mitame,
					utsu = utsu,
					monMachi = math.round(OkimonoMitame.monAkeruMachiOf(okimono.teigi.mitame, kyori) * 100) / 100,
					susumuByo = if jikoku then math.round(jikoku.tomaru * 100) / 100 else nil,
					utsuByo = if jikoku then utsuByo else nil,
					hatarakuAt = okimono.hatarakuAt,
					hatarakiAt = okimono.hatarakiAt,
					jotai = state.jotai,
					taikyu = round(state.taikyu),
					maxTaikyu = paramsOf(okimono).MaxTaikyu,
					-- 今の値の組（#405。無ければ節の値）と、その組で数える守る秒・出し直しの秒
					kumi = okimono.kumi,
					mamoruByo = paramsOf(okimono).MamoruByo,
					dashiNaoshiByo = paramsOf(okimono).DashiNaoshiByo,
					nokori = round(state.nokori),
					deta = state.deta,
					kowasareta = state.kowasareta,
					hataraita = state.jotai == "Hataraita",
					kiki = state.kiki,
					dan = okimono.teigi.dan,
					ban = ima == okimono.teigi.dan,
					kyoten = okimono.teigi.kyoten,
					kyotenMikata = kyotenMikata(okimono),
					dekiru = dekiruKa(okimono),
					mukau = mukauKa(okimono),
					-- 出撃からの秒（#346。まだなら無い）と、まだ出ていない兵器が待っているもの（Ban・Kyoten・Yagura）
					banAt = okimono.banAt,
					kyotenAt = okimono.kyotenAt,
					detaAt = okimono.detaAt,
					machi = Heiki.machiRiyuOf(
						state,
						ima == okimono.teigi.dan,
						kyotenMikata(okimono),
						dekiruKa(okimono)
					),
					x = round(okimono.x),
					z = round(okimono.z),
					model = okimono.model ~= nil,
					kogekite = marumeru(kogekite),
					mamorite = marumeru(mamorite),
					-- 壊せる物の的の様子（#564。最後に減った理由と攻め手・理由ごとの合計・近くか遠くか。DumpKowasemono と同じ）
					kowasemono = KowasemonoService.yosu(monoIdOf(okimono)),
				})
			end
			local yagura = {}
			for _, item in yaguraList do
				table.insert(yagura, {
					id = item.teigi.id,
					kuzureta = kuzureta[item.teigi.id] == true,
					x = round(item.x),
					z = round(item.z),
				})
			end
			return HttpService:JSONEncode({
				stage = stageId or StageService.getStage(),
				ima = ima,
				-- 出撃からの秒（記録の at と同じ測り方。戦闘のフェーズに入る前は 0）
				now = if battleAt then round(os.clock() - battleAt) else 0,
				heiki = list,
				yagura = yagura,
				kiroku = kiroku,
			})
		end
	)
	DebugCommand.register(
		"KuzusuYagura",
		"<櫓 ID か all>",
		"櫓（#245。Heiki.luau の櫓の表）を崩す（投石機を働かせずに、6 段の衝車の番を確かめる）。崩した櫓の ID を「,」でつないで返す。"
			.. "崩せる櫓が無ければ None",
		function(id: unknown)
			local kuzushita = {}
			for _, yagura in table.clone(yaguraList) do
				if (id == "all" or id == yagura.teigi.id) and kuzusuYagura(yagura.teigi.id) then
					table.insert(kuzushita, yagura.teigi.id)
				end
			end
			return if #kuzushita > 0 then table.concat(kuzushita, ",") else "None"
		end
	)
	DebugCommand.register(
		"SetHeikiTaikyu",
		"<兵器 ID> <耐久>",
		"守っている攻城兵器（#244）の耐久を決める（0 から上限まで。0 にすると、次に進めた時に壊される）。"
			.. "決めたら Set:<耐久>、守っていなければ NotMamoru、兵器が無ければ NoHeiki を返す",
		function(id: unknown, value: unknown)
			local okimono = find(id)
			if not okimono then
				return "NoHeiki"
			end
			if not Heiki.setTaikyu(okimono.state, DebugCommand.toNumber(value, "耐久"), paramsOf(okimono)) then
				return "NotMamoru"
			end
			utsusu(okimono)
			return `Set:{okimono.state.taikyu}`
		end
	)
	DebugCommand.register(
		"SetHeikiNokori",
		"<兵器 ID> <秒>",
		"守っている攻城兵器の働くまでの残り秒か、壊された兵器の出し直しまでの残り秒を決める（0 以上。0 にすると、次に"
			.. "進めた時に働く・出し直す。60 秒待たずに働く所を見る。#311）。決めたら Set:<秒>、守っても壊されてもいなければ "
			.. "NotMamoru、兵器が無ければ NoHeiki を返す",
		function(id: unknown, value: unknown)
			local okimono = find(id)
			if not okimono then
				return "NoHeiki"
			end
			if not Heiki.setNokori(okimono.state, DebugCommand.toNumber(value, "秒")) then
				return "NotMamoru"
			end
			utsusu(okimono)
			return `Set:{okimono.state.nokori}`
		end
	)
	DebugCommand.register(
		"DamageHeiki",
		"<兵器 ID> <量>",
		"守っている攻城兵器（#244）に、次に進めた時のダメージを足す。足したら Damage:<量>、守っていなければ NotMamoru、"
			.. "兵器が無ければ NoHeiki を返す",
		function(id: unknown, value: unknown)
			local okimono = find(id)
			if not okimono then
				return "NoHeiki"
			end
			if okimono.state.jotai ~= "Mamoru" then
				return "NotMamoru"
			end
			local ryo = DebugCommand.toNumber(value, "量")
			okimono.tashi += ryo
			return `Damage:{ryo}`
		end
	)
end

function HeikiService.start()
	registerDebugCommands()
	HoshinService.setHeikiProvider(HeikiService.ichiOf)
	HoshinService.setHeikiMachiProvider(HeikiService.machiOf)
	DankaiService.setTorikaesuProvider(HeikiService.kyotenMachiOf)
	-- 段の効果 HeikiKae（#405）を受ける: 兵器の値の組を替える
	DankaiService.setKokaUke("HeikiKae", function(koka): string?
		local kaeta: { string } = {}
		for _, heikiId in koka.heiki or {} do
			if koka.kumi and HeikiService.setKumi(heikiId, koka.kumi) then
				table.insert(kaeta, heikiId)
			end
		end
		return `{tostring(koka.kumi)}:{table.concat(kaeta, ",")}`
	end)
	StageService.started:Connect(onStarted)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next == "Lobby" then
			clear()
		end
	end)
	task.spawn(function()
		local mae = os.clock()
		while true do
			task.wait(Config.Heiki.Interval)
			local now = os.clock()
			local dt = now - mae
			mae = now
			-- 1 回の失敗で、兵器を進める繰り返しを止めない
			local ok, problem = pcall(susumeru, dt)
			if not ok then
				warn(`[Heiki] 兵器を進めるのに失敗した: {problem}`)
			end
		end
	end)
end

return HeikiService
