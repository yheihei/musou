--!strict
-- 戦闘中に橋を落とす段の効果 HashiOchi（#666）。Dankai の効果 HashiOchi を DankaiService.setKokaUke で受ける。
-- 誰をどこへ移すかの計算は ReplicatedStorage.Shared.HashiOchi、値は Config.luau の HashiOchi 節。
--
-- - 効果が起きて okure 秒の後に爆ぜる。誰がどこにいるかは、爆ぜる時に見る。順番は、岸の人を移す → 川の壁を 1 枚に替える →
--   道を塞ぐ（途中で待たない。壁の中や向こうに人を残さない）
--   1. 川を、橋の所の空きをつないだ 1 枚にする（KukakuService.setHashiOchita）
--   2. 橋の上と、味方の本陣の側の岸にいる人を移す。プレイヤー・味方の将と隊は橋向こうの陣へ、敵はその奥へ。手前の岸を守る隊は残す
--   3. 川の壁を置き直す（ShogaiService.kawaNaosu）。橋の部品の当たりを消す
--   4. 川を渡るつながりを、両軍とも通れなくする（RakusekiService.setHashiOchi。落石の岩と同じ見方で、兵站線は切らない）。倒れた
--      将の再起先からも、手前の岸の拠点を外す（GundanService.saikiDame）
-- - 橋向こうの陣は、効果の欄 kyoten、段の欄 saishutsugeki、川を渡るつながりの向こうの端の拠点、の順に決める
-- - 落ちる様子は、クライアントの HashiOchiController が、workspace の Attribute（区画の名前 HashiOchiKukaku と、爆ぜる時刻
--   HashiOchiAt。サーバーの時計）を見て、爆ぜる前の火花から出す。落ち切る頃に、サーバーでも橋を透明にする（後から読み込んだ人の
--   画面でも落ちたまま）。橋の Model の Attribute Ochita は、勝った後のシーンの Kuzusu が、もう落ちた橋を落とし直さないための印
-- - 橋の Model が無い区画（灰箱）は、見た目を飛ばして、人の移動と壁だけを替える
-- - 戦闘が終わっても落ちたまま。元へ戻すのは、待機中に戻った時と、出撃の始め
-- - 橋の封鎖（段の欄 hashiTome。#674）: 番の間、橋の口の向こう岸の縁に、出撃メンバーだけを止める板と、俵・逆茂木・縄の見た目を
--   置く（HashiTome.luau）。橋の上と手前の岸にいるメンバーは、Tome.Kankaku 秒ごとの見回りで陣へ移す（爆ぜる時と同じ移し方）。
--   移した人には、1 出撃に 1 回だけ理由を知らせる（本人の Attribute HashiOchi.SHIRASE_ATTRIBUTE。HikeiNoticeController が帯に
--   出す）。待っている橋（machi）が爆ぜるまでは、段が替わっても外さない。段が飛んだ・戦闘が終わった時は外す
-- - 見せ場（効果の欄 miseba。#674）: 爆ぜる時刻より先に workspace の MISEBA_ATTRIBUTE を書く。カメラを奪う Erabu 秒前に、生きていて
--   再出撃の保護の間でない出撃メンバーを選び、本人の UBAU_ATTRIBUTE に爆ぜる時刻を書いて、戻った HogoAto 秒後まで当たりを通さない
--   （DamageService.mamoru）。選ばれなかった人（倒れている・再出撃の直後・途中参加）は、爆発と音だけになる
-- - 見せ場の間は、サーバーの戦場も止める（#680。本人 2026-12-27。SentoTomari）: カメラを奪う Mae 秒前から、手元へ戻る Ato 秒後まで。
--   将と兵が止まり、攻撃は誰にも当たらず、段の秒も進まない。1 人もカメラを奪われなければ止めない。橋が爆ぜる時の人の移動と、封鎖の
--   見回りは、止めている間も動く。戻った後の HogoAto 秒は、出撃メンバー全員への当たりを通さない（下忍の斬りの待ちは止めている間も
--   明けるので、戻った瞬間の斬りを受けないようにする）
-- - 今の段の欄 saishutsugeki を、再出撃を絞る拠点として SaishutsugekiService へ渡す（窓口の SetShiteiSaishutsugeki で差し替え）

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Butai = require(ReplicatedStorage.Shared.Butai)
local Config = require(ReplicatedStorage.Shared.Config)
local Dankai = require(ReplicatedStorage.Shared.Dankai)
local Ground = require(ReplicatedStorage.Shared.Ground)
local Gun = require(ReplicatedStorage.Shared.Gun)
local HashiOchi = require(ReplicatedStorage.Shared.HashiOchi)
local Jonin = require(ReplicatedStorage.Shared.Jonin)
local Kawa = require(ReplicatedStorage.Shared.Kawa)
local KukakuDogu = require(ReplicatedStorage.Shared.KukakuDogu)
local StagePhase = require(ReplicatedStorage.Shared.StagePhase)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Push = require(script.Parent.Parent.Combat.Push)
local DebugCommand = require(script.Parent.Parent.DebugCommand)
local SentoTomari = require(script.Parent.Parent.SentoTomari)
local HashiTome = require(script.Parent.Parent.HashiTome)
local ButaiService = require(script.Parent.ButaiService)
local DamageService = require(script.Parent.DamageService)
local DankaiService = require(script.Parent.DankaiService)
local GeninKotaiService = require(script.Parent.GeninKotaiService)
local GundanService = require(script.Parent.GundanService)
local HoshinService = require(script.Parent.HoshinService)
local JoninKotaiService = require(script.Parent.JoninKotaiService)
local JoninService = require(script.Parent.JoninService)
local KukakuService = require(script.Parent.KukakuService)
local KyotenService = require(script.Parent.KyotenService)
local RakusekiService = require(script.Parent.RakusekiService)
local SaishutsugekiService = require(script.Parent.SaishutsugekiService)
local ShogaiService = require(script.Parent.ShogaiService)
local ShuryoIdoService = require(script.Parent.ShuryoIdoService)
local StageService = require(script.Parent.StageService)

local HashiService = {}

-- workspace の Attribute（冒頭のコメント）と、橋の Model の Attribute
local KUKAKU_ATTRIBUTE = "HashiOchiKukaku"
local AT_ATTRIBUTE = "HashiOchiAt"
local OCHITA_ATTRIBUTE = "Ochita"
-- 体を立たせる時に、地面から上げる高さ（足場を選べなかった時だけ）
local TATSU_UE = 5

-- 橋の部品の、落とす前の様子
type Moto = { buhin: BasePart, transparency: number, canCollide: boolean, canQuery: boolean }
-- 爆ぜた時の記録（窓口の DumpHashi）
type Kiroku = {
	jin: string,
	kukan: { { kyotenA: string, kyotenB: string } },
	player: { string },
	jonin: { [string]: string },
	butai: { [string]: string },
	kotai: number,
	modoshi: number,
	naoshita: { string },
	shippai: { string },
}

-- 待っている橋（爆ぜる時刻は os.clock）。無ければ nil
local machi: { stageId: string, at: number, jin: string }? = nil
-- 出撃と窓口の戻しごとに進める通し番号。待っている間に替わったら、前の橋を落とさない
local kai = 0
local motoList: { Moto } = {}
local kiroku: Kiroku? = nil
-- 窓口の SetShiteiSaishutsugeki で決めた、再出撃を絞る拠点
local shiteiOverride: string? = nil

-- 橋の封鎖（#674）。kawa は 1 枚につないだ川、jin ははみ出した人を移す拠点が段に無い時の陣
type TomeIma = {
	stageId: string,
	tome: HashiOchi.Tome,
	kawa: { Kawa.Shikaku },
	kijun: Butai.Point,
	jin: string?,
	folder: Folder,
}
local tomeIma: TomeIma? = nil
-- 塞げなかったステージ（同じ警告をくり返さない）
local tomeDame: string? = nil
-- 窓口の SetHashiTome の差し替え（nil なら段の欄のまま）
local tomeOverride: boolean? = nil
-- この出撃で、移した理由を知らせた人と、移した記録
local tomeShirase: { [Player]: boolean } = {}
local tomeUtsushi: { string } = {}
-- 見せ場でカメラを奪うように選んだ人（窓口用）
local misebaKiroku: { string } = {}

local function kukakuOf(stageId: string?): string?
	local stage = Stages.get(stageId)
	return if stage then stage.kukaku else nil
end

-- 区画の橋の Model。無ければ nil
local function modelOf(stageId: string?): Instance?
	local name = kukakuOf(stageId)
	local kukaku = if name then KukakuService.get(name) else nil
	return if kukaku then kukaku:FindFirstChild(KukakuDogu.HASHI) else nil
end

-- 味方の本陣の中心（配置の始めの軍で見る。途中で取った敵の本陣は数えない）。無ければ nil
local function honjinOf(): Butai.Point?
	local haichi = KyotenService.getHaichi()
	for _, kyoten in if haichi then haichi.kyoten else {} do
		if kyoten.honjin and kyoten.gun == "Mikatagun" then
			return KyotenService.centerOf(kyoten.id)
		end
	end
	return nil
end

-- つながりを、端の拠点の中心と経由点の並びにした一覧
local function michiList(): { HashiOchi.Michi }
	local haichi = KyotenService.getHaichi()
	local list: { HashiOchi.Michi } = {}
	for _, tsunagari in if haichi then haichi.tsunagari else {} do
		local a, b = KyotenService.centerOf(tsunagari.kyotenA), KyotenService.centerOf(tsunagari.kyotenB)
		if a and b then
			local ten: { Butai.Point } = { a }
			for _, point in tsunagari.keiyuten do
				table.insert(ten, { x = point.X, z = point.Z })
			end
			table.insert(ten, b)
			table.insert(list, { kyotenA = tsunagari.kyotenA, kyotenB = tsunagari.kyotenB, ten = ten })
		end
	end
	return list
end

-- 橋の Model の、上から見た範囲（川の四角からはみ出す橋の端も、橋の上に数える）。無ければ nil
local function hashiHani(model: Instance?): Kawa.Shikaku?
	if not model or not model:IsA("Model") then
		return nil
	end
	local cframe, size = model:GetBoundingBox()
	local muki = cframe.Rotation
	local x = math.abs(muki.XVector.X) * size.X + math.abs(muki.YVector.X) * size.Y + math.abs(muki.ZVector.X) * size.Z
	local z = math.abs(muki.XVector.Z) * size.X + math.abs(muki.YVector.Z) * size.Y + math.abs(muki.ZVector.Z) * size.Z
	return { x = cframe.X, z = cframe.Z, sizeX = x, sizeZ = z }
end

-- 部隊 id が守っている拠点（防衛の方針の担当か、拠点の守備の隊）のうち、並び kochira（手前の岸の拠点）にある物。無ければ nil
local function mamoruOf(id: string, kochira: { string }): string?
	for _, kyoten in kochira do
		if ButaiService.shubiKyotenOf(id) == kyoten or HoshinService.isShubiTanto(id, kyoten) then
			return kyoten
		end
	end
	return nil
end

-- プレイヤーを陣へ移す。立つ所は、再出撃を陣に絞った時と同じ選び方。先に移した人（sumi）と同じ所になるか、立てる所が無ければ、
-- 陣の真ん中の周りに並べる
local function playerWoUtsusu(player: Player, index: number, jin: string, naka: Butai.Point, sumi: { Vector3 }): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not character or not root then
		return false
	end
	local tatsu = SaishutsugekiService.tatsuIchiOf(jin, index)
	for _, ichi in sumi do
		if tatsu and (ichi - tatsu.Position).Magnitude < Config.HashiOchi.PlayerWa / 2 then
			tatsu = nil
		end
	end
	if tatsu then
		local position = tatsu.Position
		table.insert(sumi, position)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local ue = if humanoid then humanoid.HipHeight + root.Size.Y / 2 else TATSU_UE
		character:PivotTo(CFrame.new(position.X, position.Y + ue, position.Z) * tatsu.Rotation)
	else
		local ten = HashiOchi.waOf(naka, index, #StageService.getMembers(), Config.HashiOchi.PlayerWa)
		local center = KyotenService.positionOf(jin)
		local y = Ground.heightAt(ten.x, ten.z) or (if center then center.Y else root.Position.Y)
		character:PivotTo(CFrame.new(ten.x, y + TATSU_UE, ten.z))
	end
	root.AssemblyLinearVelocity = Vector3.zero
	return true
end

-- 封鎖の板と見た目を外す
local function tomeHazusu()
	local placed = tomeIma
	if placed then
		tomeIma = nil
		placed.folder:Destroy()
	end
end

-- 封鎖の板と見た目を置く
local function tomeOku(stageId: string)
	if tomeDame == stageId then
		return
	end
	local kijun = honjinOf()
	local tome = if kijun then HashiOchi.tomeOf(KukakuService.kawaOf(stageId, false), kijun) else nil
	if not kijun or not tome then
		tomeDame = stageId
		warn(
			`[HashiOchi] {stageId} に、橋の所で分けた川か味方の本陣が無いので、橋を塞げなかった`
		)
		return
	end
	local kawa = KukakuService.kawaOf(stageId, true)
	local _, mukou = HashiOchi.wataruOf(kawa, kijun, michiList())
	tomeIma = {
		stageId = stageId,
		tome = tome,
		kawa = kawa,
		kijun = kijun,
		jin = mukou,
		folder = HashiTome.oku(tome),
	}
end

-- 橋の上と手前の岸にいるメンバーを、陣へ移す
local function tomeMimawari(placed: TomeIma)
	local jin = shiteiOverride or DankaiService.saishutsugekiOf() or placed.jin
	local naka = if jin then KyotenService.centerOf(jin) else nil
	if not jin or not naka then
		return
	end
	local sumi: { Vector3 } = {}
	for index, player in StageService.getMembers() do
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if not root or not humanoid or humanoid.Health <= 0 then
			continue
		end
		local x, z = root.Position.X, root.Position.Z
		if
			HashiOchi.okuyukiOf(placed.tome, x, z) >= -Config.HashiOchi.Tome.Yohaku
			or Kawa.doko(placed.kawa, placed.kijun, x, z) == "Mukou"
		then
			continue
		end
		Push.stop(root)
		if not playerWoUtsusu(player, index, jin, naka, sumi) then
			continue
		end
		table.insert(tomeUtsushi, `{player.Name}:{math.round(x)},{math.round(z)}`)
		if not tomeShirase[player] then
			tomeShirase[player] = true
			local mae = player:GetAttribute(HashiOchi.SHIRASE_ATTRIBUTE)
			player:SetAttribute(HashiOchi.SHIRASE_ATTRIBUTE, (if type(mae) == "number" then mae else 0) + 1)
		end
	end
end

-- 封鎖を、今の段に合わせて置く・外す・見回る（Tome.Kankaku 秒ごと）
local function tomeMinaosu()
	local stageId = StageService.getStage()
	if not stageId or StageService.getPhase() ~= "Battle" or KukakuService.hashiOchitaKa(stageId) then
		tomeHazusu()
		return
	end
	local fusagu = tomeOverride
	if fusagu == nil then
		-- 落ちる予定が済むまでは、段が替わっても外さない
		fusagu = DankaiService.hashiTomeKa() or (tomeIma ~= nil and machi ~= nil)
	end
	if not fusagu then
		tomeHazusu()
		return
	end
	if tomeIma and tomeIma.stageId ~= stageId then
		tomeHazusu()
	end
	if not tomeIma then
		tomeOku(stageId)
	end
	local placed = tomeIma
	if placed then
		tomeMimawari(placed)
	end
end

-- 橋の上と手前の岸の人を移す（冒頭のコメントの 2）。kawa はつないだ川
local function hitoWoUtsusu(
	kawa: { Kawa.Shikaku },
	kijun: Butai.Point,
	jin: string,
	naka: Butai.Point,
	model: Instance?,
	r: Kiroku
)
	local hani = hashiHani(model)
	local function dokoOf(x: number, z: number): Kawa.Doko
		return if hani and Kawa.naka({ hani }, x, z) then "Kawa" else Kawa.doko(kawa, kijun, x, z)
	end

	local sumi: { Vector3 } = {}
	for index, player in StageService.getMembers() do
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		-- 倒れている人は、再出撃で陣から出る
		if root and humanoid and humanoid.Health > 0 and dokoOf(root.Position.X, root.Position.Z) ~= "Mukou" then
			table.insert(if playerWoUtsusu(player, index, jin, naka, sumi) then r.player else r.shippai, player.Name)
		end
	end

	local kochira: { string } = {}
	for _, kyoten in KyotenService.list() do
		local center = KyotenService.centerOf(kyoten.id)
		if center and Kawa.doko(kawa, kijun, center.x, center.z) == "Kochira" then
			table.insert(kochira, kyoten.id)
		end
	end

	-- 将と隊の移す先。将が移るなら、率いる隊・合流に向かう増援も同じ所へ移す
	type Hito = { jonin: string?, butai: string?, shuryo: boolean }
	local jinList: { { Hito } } = {}
	local okuList: { { Hito } } = {}
	local kishiList: { { hito: Hito, kyoten: string } } = {}
	local kumiOf: { [string]: { Hito } } = {}
	local function kumiFor(joninId: string?, saki: HashiOchi.Saki): { Hito }
		local kumi = if joninId then kumiOf[joninId] else nil
		if not kumi then
			local atarashii: { Hito } = {}
			table.insert(if saki == "Oku" then okuList else jinList, atarashii)
			if joninId then
				kumiOf[joninId] = atarashii
			end
			return atarashii
		end
		return kumi
	end
	for _, jonin in JoninService.list() do
		if Jonin.isDefeated(jonin) then
			continue
		end
		local doko = dokoOf(jonin.position.x, jonin.position.z)
		local mamoru = if jonin.butai then mamoruOf(jonin.butai, kochira) else nil
		local saki = HashiOchi.sakiOf({ gun = jonin.gun, doko = doko, mamoru = mamoru ~= nil })
		local hito: Hito = { jonin = jonin.id, shuryo = jonin.shuryo == true }
		if saki == "Kishi" and mamoru then
			table.insert(kishiList, { hito = hito, kyoten = mamoru })
		elseif saki then
			table.insert(kumiFor(jonin.id, saki), hito)
		end
		if saki then
			r.jonin[jonin.id] = saki
		end
	end
	for _, butai in ButaiService.list() do
		local mamoru = mamoruOf(butai.id, kochira)
		local saki = HashiOchi.sakiOf({
			gun = butai.gun,
			doko = dokoOf(butai.position.x, butai.position.z),
			mamoru = mamoru ~= nil,
		})
		local hito: Hito = { butai = butai.id, shuryo = false }
		if saki == "Kishi" and mamoru then
			table.insert(kishiList, { hito = hito, kyoten = mamoru })
		elseif saki then
			table.insert(kumiFor(butai.jonin or ButaiService.zoenOf(butai.id), saki), hito)
		end
		if saki then
			r.butai[butai.id] = saki
		end
	end

	-- 1 人（か 1 隊）を点 ten へ移し、拠点 kyoten に着いたことにする。立てる所が無ければ拠点の真ん中へ
	local function utsusu(hito: Hito, kyoten: string, ten: Butai.Point)
		local id = hito.jonin or hito.butai :: string
		local ok = false
		if hito.butai then
			ok = HoshinService.utsusu(hito.butai, ten, kyoten)
		elseif hito.shuryo then
			ok = ShuryoIdoService.utsusu(id, kyoten, ten)
		else
			ok = JoninKotaiService.utsusu(id, ten.x, ten.z)
		end
		if not ok and hito.jonin then
			local center = KyotenService.centerOf(kyoten)
			ok = center ~= nil and JoninKotaiService.utsusu(id, center.x, center.z)
		end
		if not ok then
			table.insert(r.shippai, id)
		elseif hito.jonin and not hito.shuryo then
			-- 部隊を失った将だけが、着いた拠点を自分で覚えている
			HoshinService.tsuitaKotoNi(id, kyoten)
		end
	end
	local function naraberu(list: { { Hito } }, chushin: Butai.Point, hankei: number)
		for index, kumi in list do
			for _, hito in kumi do
				utsusu(hito, jin, HashiOchi.waOf(chushin, index, #list, hankei))
			end
		end
	end
	local range = KyotenService.rangeOf(jin)
	local fuchi = if range then math.max(range.sizeX, range.sizeZ) / 2 else 0
	naraberu(jinList, naka, Config.HashiOchi.ShoWa)
	naraberu(okuList, HashiOchi.okuOf(naka, kawa, fuchi + Config.HashiOchi.OkuKyori), Config.HashiOchi.TaiWa)
	for _, item in kishiList do
		local center = KyotenService.centerOf(item.kyoten)
		if center then
			utsusu(item.hito, item.kyoten, center)
		end
	end
end

-- 橋の部品の当たりを消し、落ち切る頃に透明にする。見せ場にした橋は、見せ場の秒まで待ち、残す部品（Nokosu）は透明にしない
local function buhinWoKesu(model: Instance?)
	if not model then
		return
	end
	table.clear(motoList)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(motoList, {
				buhin = item,
				transparency = item.Transparency,
				canCollide = item.CanCollide,
				canQuery = item.CanQuery,
			})
			item.CanCollide = false
			item.CanQuery = false
		end
	end
	model:SetAttribute(OCHITA_ATTRIBUTE, true)
	local def = Config.EventSceneDogu.Kuzusu
	local miseba = workspace:GetAttribute(HashiOchi.MISEBA_ATTRIBUTE) == true
	local kakusu = if miseba
		then Config.HashiOchi.Miseba.Kakusu
		else Config.HashiOchi.Kuzureru * def.Okure + math.sqrt(2 * def.Fukasa / def.Omosa)
	local ima = kai
	task.delay(kakusu, function()
		if kai ~= ima then
			return
		end
		for _, moto in motoList do
			if not (miseba and table.find(Config.HashiOchi.Miseba.Nokosu, moto.buhin.Name)) then
				moto.buhin.Transparency = 1
			end
		end
	end)
end

-- 待っている橋を爆ぜさせる。途中で待たない
local function hazeru(stageId: string, jin: string)
	machi = nil
	local kijun, naka = honjinOf(), KyotenService.centerOf(jin)
	if not kijun or not naka then
		warn(
			`[HashiOchi] 味方の本陣か、橋向こうの拠点 {jin} が無いので、橋を落とせなかった`
		)
		return
	end
	local model = modelOf(stageId)
	KukakuService.setHashiOchita(stageId)
	local kawa = KukakuService.kawaOf(stageId)
	local kukan = HashiOchi.wataruOf(kawa, kijun, michiList())
	local r: Kiroku = {
		jin = jin,
		kukan = kukan,
		player = {},
		jonin = {},
		butai = {},
		kotai = 0,
		modoshi = 0,
		naoshita = {},
		shippai = {},
	}
	kiroku = r
	hitoWoUtsusu(kawa, kijun, jin, naka, model, r)
	local zenbu: { [string]: boolean } = {}
	for id in r.butai do
		zenbu[id] = true
	end
	r.kotai, r.modoshi = GeninKotaiService.kishiNaosu(zenbu)
	r.naoshita = HoshinService.kishiNaosu()
	ShogaiService.kawaNaosu()
	-- 川の壁が 1 枚につながったので、封鎖はもう要らない
	tomeHazusu()
	buhinWoKesu(model)
	local narabi = {}
	for _, shikaku in kawa do
		table.insert(narabi, Kawa.narabiOf(shikaku))
	end
	RakusekiService.setHashiOchi(narabi, kukan)
	-- 倒れた将を、もう渡れない手前の岸へ戻さない
	for _, kyoten in KyotenService.list() do
		local center = KyotenService.centerOf(kyoten.id)
		if center and Kawa.doko(kawa, kijun, center.x, center.z) ~= "Mukou" then
			GundanService.saikiDame[kyoten.id] = true
		end
	end
	print(
		`[HashiOchi] 橋が落ちた。{jin} へ プレイヤー {#r.player} 人。個体 {r.kotai} 体を移し、{r.modoshi} 体を部隊へ戻した。`
			.. `移せなかった {if #r.shippai > 0 then table.concat(r.shippai, "、") else "なし"}`
	)
end

-- カメラと絵の置き場所の元を書く。橋の口が無ければ消す（見せ場はカメラを奪わない）
local function bashoWoKaku(stageId: string)
	local kijun = honjinOf()
	local tome = if kijun then HashiOchi.tomeOf(KukakuService.kawaOf(stageId, false), kijun) else nil
	local basho: CFrame? = nil
	if tome then
		local y = Ground.heightAt(tome.x + tome.nx, tome.z + tome.nz) or 0
		basho = CFrame.lookAlong(Vector3.new(tome.x, y, tome.z), Vector3.new(tome.nx, 0, tome.nz))
	end
	workspace:SetAttribute(HashiOchi.BASHO_ATTRIBUTE, basho)
end

-- 見せ場でカメラを奪う人を選んで知らせ、戻った少し後まで守る。at は爆ぜる時刻。選んだ人数を返す
local function misebaErabu(at: number): number
	if StageService.getPhase() ~= "Battle" then
		return 0
	end
	local def = Config.HashiOchi.Miseba
	table.clear(misebaKiroku)
	for _, player in StageService.getMembers() do
		local character = player.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if humanoid and humanoid.Health > 0 and DamageService.hogoLeft(player) <= 0 then
			player:SetAttribute(HashiOchi.UBAU_ATTRIBUTE, at)
			DamageService.mamoru(player, at + def.Ato + def.HogoAto - workspace:GetServerTimeNow())
			table.insert(misebaKiroku, player.Name)
		end
	end
	return #misebaKiroku
end

-- 見せ場を始める（カメラを奪う Erabu 秒前に呼ぶ）。奪う人を選び、奪う間だけ戦場を止める予約をする（#680。1 人も選ばれなければ
-- 止めない）。at は爆ぜる時刻、ima は呼んだ時の通し番号
local function misebaHajimeru(at: number, ima: number)
	if misebaErabu(at) == 0 then
		return
	end
	local def = Config.HashiOchi.Miseba
	task.delay(math.max(at - def.Mae - workspace:GetServerTimeNow(), 0), function()
		if kai == ima and StageService.getPhase() == "Battle" then
			SentoTomari.tomeru(at + def.Ato - workspace:GetServerTimeNow())
		end
	end)
end

-- 橋を okure 秒の後に落とす。miseba なら、爆ぜる所を見せ場にする。jinId は岸の味方を移す拠点（省くと、川を渡るつながりの向こうの端の拠点）。始めたら nil、
-- 始められなければ理由（半角の文字）
function HashiService.otosu(okure: number, jinId: string?, miseba: boolean?): string?
	local stageId = StageService.getStage()
	if not stageId or StageService.getPhase() ~= "Battle" then
		return "NotBattle"
	elseif machi or KukakuService.hashiOchitaKa(stageId) then
		return "Zumi"
	end
	local kawa = KukakuService.kawaOf(stageId, true)
	local kijun = honjinOf()
	if #kawa == 0 or not kijun then
		return "KawaNashi"
	end
	local jin = jinId
	if not jin then
		local _, mukou = HashiOchi.wataruOf(kawa, kijun, michiList())
		jin = mukou
	end
	local center = if jin then KyotenService.centerOf(jin) else nil
	if not jin or not center or Kawa.doko(kawa, kijun, center.x, center.z) ~= "Mukou" then
		return `KyotenNashi:{tostring(jin)}`
	end
	local byo = math.max(okure, 0)
	machi = { stageId = stageId, at = os.clock() + byo, jin = jin }
	local bakuhatsuAt = workspace:GetServerTimeNow() + byo
	workspace:SetAttribute(KUKAKU_ATTRIBUTE, kukakuOf(stageId))
	workspace:SetAttribute(HashiOchi.MISEBA_ATTRIBUTE, if miseba then true else nil)
	if miseba then
		bashoWoKaku(stageId)
	end
	workspace:SetAttribute(AT_ATTRIBUTE, bakuhatsuAt)
	local ima, saki = kai, jin
	if miseba then
		local def = Config.HashiOchi.Miseba
		task.delay(math.max(byo - def.Mae - def.Erabu, 0), function()
			if kai == ima then
				misebaHajimeru(bakuhatsuAt, ima)
			end
		end)
	end
	task.delay(byo, function()
		if kai == ima then
			hazeru(stageId, saki)
		end
	end)
	return nil
end

-- 橋を元へ戻す（待っている橋は取り消す）。当たりの置き直しは、出撃の始めと待機中は ShogaiService が自分で行う
function HashiService.modosu()
	kai += 1
	machi = nil
	kiroku = nil
	SentoTomari.owaru()
	tomeHazusu()
	for _, moto in motoList do
		moto.buhin.Transparency = moto.transparency
		moto.buhin.CanCollide = moto.canCollide
		moto.buhin.CanQuery = moto.canQuery
		local model = moto.buhin:FindFirstAncestor(KukakuDogu.HASHI)
		if model then
			model:SetAttribute(OCHITA_ATTRIBUTE, nil)
		end
	end
	table.clear(motoList)
	KukakuService.setHashiOchita(nil)
	RakusekiService.setHashiOchi(nil)
	table.clear(GundanService.saikiDame)
	workspace:SetAttribute(AT_ATTRIBUTE, nil)
	workspace:SetAttribute(KUKAKU_ATTRIBUTE, nil)
	workspace:SetAttribute(HashiOchi.MISEBA_ATTRIBUTE, nil)
	workspace:SetAttribute(HashiOchi.MOU_ATTRIBUTE, nil)
end

-- 見せ場だけをもう 1 度出す（窓口用。橋・川・人は変えない。本物と同じく戦場を止め、段の秒も進めない）。始めたら nil、始められなければ理由（半角の文字）
function HashiService.mouIchido(okure: number): string?
	local stageId = StageService.getStage()
	if not stageId or StageService.getPhase() ~= "Battle" then
		return "NotBattle"
	elseif machi then
		return "Machi"
	elseif not modelOf(stageId) then
		return "HashiNashi"
	end
	local def = Config.HashiOchi.Miseba
	local at = workspace:GetServerTimeNow() + okure
	workspace:SetAttribute(KUKAKU_ATTRIBUTE, kukakuOf(stageId))
	bashoWoKaku(stageId)
	workspace:SetAttribute(HashiOchi.MOU_ATTRIBUTE, at)
	local ima = kai
	task.delay(math.max(okure - def.Mae - def.Erabu, 0), function()
		if kai == ima then
			misebaHajimeru(at, ima)
		end
	end)
	return nil
end

-- 今の再出撃を絞る拠点（窓口の差し替えか、今の段の欄 saishutsugeki）。絞らなければ nil
function HashiService.shiteiOf(): string?
	return shiteiOverride or DankaiService.saishutsugekiOf()
end

local function r1(value: number): number
	return math.round(value * 10) / 10
end

local function dump(): string
	local stageId = StageService.getStage()
	local kawa = KukakuService.kawaOf(stageId, true)
	local kijun = honjinOf()
	local model = modelOf(stageId)
	local current = machi
	-- 今どちらの岸に誰がいるか。butai と jonin は味方軍と敵軍に分ける（川を渡っていないかを見る）
	local kishi: { [string]: { [string]: { string } } } = {}
	local function tasu(x: number, z: number, shurui: string, id: string)
		if not kijun or #kawa == 0 then
			return
		end
		local doko = Kawa.doko(kawa, kijun, x, z)
		kishi[doko] = kishi[doko] or {}
		kishi[doko][shurui] = kishi[doko][shurui] or {}
		table.insert(kishi[doko][shurui], id)
	end
	for _, player in StageService.getMembers() do
		local root = if player.Character then player.Character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if root then
			tasu(root.Position.X, root.Position.Z, "player", player.Name)
		end
	end
	for _, jonin in JoninService.list() do
		if not Jonin.isDefeated(jonin) then
			tasu(jonin.position.x, jonin.position.z, `jonin{jonin.gun}`, jonin.id)
		end
	end
	for _, butai in ButaiService.list() do
		tasu(butai.position.x, butai.position.z, `butai{butai.gun}`, butai.id)
	end
	local mamoru: { [string]: number } = {}
	for _, player in StageService.getMembers() do
		mamoru[player.Name] = r1(DamageService.mamoruNokori(player))
	end
	local fusagi = {}
	for _, michi in if kijun then (HashiOchi.wataruOf(kawa, kijun, michiList())) else {} do
		local blocked = RakusekiService.tsukoFukaOf(michi.kyotenA, michi.kyotenB)
		local gunList = {}
		for _, gun in Gun.list do
			if blocked[gun] then
				table.insert(gunList, gun)
			end
		end
		table.insert(fusagi, { a = michi.kyotenA, b = michi.kyotenB, tsukoFuka = gunList })
	end
	return HttpService:JSONEncode({
		stage = stageId,
		phase = StageService.getPhase(),
		ochita = KukakuService.hashiOchitaKa(stageId),
		machi = if current then { nokori = r1(current.at - os.clock()), jin = current.jin } else nil,
		model = if model then #model:GetDescendants() else nil,
		buhin = #motoList,
		kawa = KukakuService.kawaOf(stageId),
		wataru = fusagi,
		tome = {
			dan = DankaiService.hashiTomeKa(),
			override = tomeOverride,
			oita = tomeIma ~= nil,
			ichi = if tomeIma then tomeIma.tome else nil,
			buhin = if tomeIma then #tomeIma.folder:GetDescendants() else nil,
			utsushi = tomeUtsushi,
		},
		miseba = {
			ari = workspace:GetAttribute(HashiOchi.MISEBA_ATTRIBUTE) == true,
			ubau = misebaKiroku,
			mamoru = mamoru,
		},
		shitei = HashiService.shiteiOf(),
		shiteiOverride = shiteiOverride,
		kishi = kishi,
		kiroku = kiroku,
	})
end

local function registerDebugCommands()
	DebugCommand.register(
		"DumpHashi",
		"",
		"橋の様子（#666）を JSON で返す。ochita は落ちているか、machi は爆ぜるまでの残りの秒と人を移す拠点、model は区画の橋の部品の数"
			.. "（無ければ灰箱）、kawa は今の川の四角、wataru は川を渡るつながりと通れない軍、shitei は再出撃を絞る拠点、kishi は"
			.. "今どちらの岸（Kochira は味方の本陣の側・Kawa は川の上・Mukou は向こう）に誰がいるか、kiroku は爆ぜた時に移した人、"
			.. "tome は封鎖（dan は今の段の欄、oita は板があるか、ichi は塞いだ所と向き、utsushi は陣へ移した人と元の位置）、"
			.. "miseba は見せ場（ari は印、ubau はカメラを奪うように選んだ人、mamoru は当たりを通さない残りの秒）",
		dump
	)
	DebugCommand.register(
		"SetHashiTome",
		"<on|off|default>",
		"橋の封鎖（#674）を、段の欄 hashiTome の代わりに付け外しする（default で段の欄に戻す）。待機中に戻るか出撃し直すと外れる。"
			.. "様子は DumpHashi の tome",
		function(atai)
			if atai ~= "on" and atai ~= "off" and atai ~= "default" then
				return "on off default"
			end
			tomeOverride = if atai == "default" then nil else atai == "on"
			tomeDame = nil
			tomeMinaosu()
			return `Ok {atai} {tomeIma ~= nil}`
		end
	)
	DebugCommand.register(
		"OtosuHashi",
		"[秒] [拠点 ID] [Miseba]",
		"段を待たずに、区画の橋を秒（省くと 2）の後に落とす。Miseba を渡すと見せ場にする（#674。拠点 ID を省く時は - を書く。秒は 4 以上）。拠点 ID は岸の味方を移す拠点（省くと今の段の再出撃の拠点、それも無ければ"
			.. "橋の向こうの端の拠点）。返すのは Ok か、できない理由（NotBattle・Zumi・KawaNashi・KyotenNashi）",
		function(byo, kyotenId, miseba)
			local okure = if byo == nil then Config.HashiOchi.Yokoku else DebugCommand.toNumber(byo, "秒")
			local jin = if type(kyotenId) == "string" and kyotenId ~= "-" then kyotenId else HashiService.shiteiOf()
			return HashiService.otosu(okure, jin, miseba == "Miseba") or "Ok"
		end
	)
	DebugCommand.register(
		"MisebaHashi",
		"[秒]",
		"橋が爆ぜる見せ場（#674）だけを、秒（省くと 4）の後にもう 1 度出す。橋・川・人は変えない（橋は写しで見せる。落ちた後でもよい）。"
			.. "カメラを奪う間は、本物と同じく戦場を止め、段の秒も進めない（#680。様子は DumpSentoTome）。"
			.. "カメラを奪うかは本物と同じ決まり（倒れている・再出撃の保護の間は奪わない）。返すのは Ok か、できない理由（NotBattle・Machi・"
			.. "HashiNashi）。戻ったかは、クライアントの workspace.CurrentCamera.CameraType と PlayerGui.MisebaKuroobi の Attribute で見る",
		function(byo)
			return HashiService.mouIchido(if byo == nil then 4 else DebugCommand.toNumber(byo, "秒")) or "Ok"
		end
	)
	DebugCommand.register(
		"DumpSentoTome",
		"",
		"見せ場で戦場を止める様子（#680）を JSON で返す。chu は止めているか、nokori は戻るまでの秒、kaisu は止めた回数、shippai は始まりと"
			.. "終わりの処理の失敗の数（0 でなければ警告を見る）、uke は登録した処理の数、saigo は最後に止めた間（at は始めた時刻（サーバーの"
			.. "時計）、yotei は予定の秒、byo は止めていた秒（段の秒と将の型の間隔をずらした分。止めている間は無い）、owari は"
			.. "終わり方（Yotei 予約どおり・Tochu 戦闘が終わったか橋を戻した））。止まったかは MisebaHashi の間に見る",
		function()
			return HttpService:JSONEncode(SentoTomari.yosu())
		end
	)
	DebugCommand.register(
		"ModosuHashi",
		"",
		"落とした橋を元へ戻す（壁・通れる道・見た目。移した人は戻さない。続けて試す用）",
		function()
			HashiService.modosu()
			ShogaiService.kawaNaosu()
			return "Ok"
		end
	)
	DebugCommand.register(
		"SetShiteiSaishutsugeki",
		"<拠点 ID|off>",
		"戦闘中の再出撃を、段の欄（saishutsugeki）の代わりにその拠点の退避地点に絞る（off で段の欄に戻す）。待機中に戻るか出撃し直すと"
			.. "外れる。行き先は DumpHeiryoku <プレイヤー名> で見る（1 人の出撃は SetSoloShibo false の後に出撃し直す）",
		function(kyotenId)
			if kyotenId == "off" then
				shiteiOverride = nil
				return "Ok off"
			end
			if type(kyotenId) ~= "string" or not KyotenService.get(kyotenId) then
				return `KyotenNashi:{tostring(kyotenId)}`
			end
			shiteiOverride = kyotenId
			return `Ok {kyotenId}`
		end
	)
end

function HashiService.start()
	registerDebugCommands()
	DankaiService.setKokaUke("HashiOchi", function(koka: Dankai.Koka, _stageId: string, danId: string): string?
		-- 効果は段が済んだ時にも起きるので、今の段（次の段）の欄も見る
		local jin = koka.kyoten or DankaiService.saishutsugekiOf(danId) or DankaiService.saishutsugekiOf()
		local problem = HashiService.otosu(koka.okure or 0, jin, koka.miseba)
		if problem then
			warn(`[HashiOchi] 段 {danId} の橋を落とせなかった: {problem}`)
			return `Shippai:{problem}`
		end
		return `{danId}:{tostring(jin)}`
	end)
	SaishutsugekiService.setShiteiProvider(HashiService.shiteiOf)
	-- 止めていた戦場が戻ったら、少しの間、カメラを奪われていなかった人も当たりを通さない（#680）
	SentoTomari.onOwari(function(_byo: number)
		if StageService.getPhase() ~= "Battle" then
			return
		end
		for _, player in StageService.getMembers() do
			local character = player.Character
			local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
			if humanoid and humanoid.Health > 0 then
				DamageService.mamoru(player, Config.HashiOchi.Miseba.HogoAto)
			end
		end
	end)
	local function hajimeNiModosu()
		shiteiOverride = nil
		tomeOverride = nil
		tomeDame = nil
		table.clear(tomeShirase)
		table.clear(tomeUtsushi)
		table.clear(misebaKiroku)
		HashiService.modosu()
	end
	StageService.started:Connect(hajimeNiModosu)
	StageService.phaseChanged:Connect(function(next: StagePhase.Phase)
		if next ~= "Battle" then
			tomeHazusu()
		end
		if next == "Lobby" then
			hajimeNiModosu()
		elseif next ~= "Battle" and machi then
			-- 待つ間に戦闘が終わったら落とさない（勝った後のシーンの橋に任せる）
			HashiService.modosu()
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		tomeShirase[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(Config.HashiOchi.Tome.Kankaku)
			local ok, err = pcall(tomeMinaosu)
			if not ok then
				warn(`[HashiOchi] 橋の封鎖の見回りに失敗した: {err}`)
			end
		end
	end)
end

return HashiService
