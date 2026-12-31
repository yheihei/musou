--!strict
-- 人物の型の見た目を描く（#194 の本人の依頼 2026-11-24「岩爺・咲耶・狐白の無双に各人らしい明瞭な軌跡・飛翔体。岩爺チャージは
-- 幻術だと分かる派手な表現。通常カメラで攻撃予兆・当たりを見失わないこと、判定・ダメージは維持、既存素材優先。新規アップロード
-- 禁止」）。型の定義の Enshutsu（Config.luau の KataEnshutsuDef）のある型だけ。計算は ReplicatedStorage.Shared.KataEnshutsu。
--
-- - サーバーは、Enshutsu のある型を出し始めたときに、個体（workspace.JoninKotai の子）と付いてくる人物（workspace.Tsuiju の子。#575。KataEnshutsu.KOTAI_FOLDERS）へ型 ID・攻撃の速さ・出し始めた時刻を
--   書く（Kusari.luau の KATA・BAI・AT。分銅の型と同じ Attribute）。ここはそれを読んで、サーバーの時間軸で見た目を出す。
--   型をやめたら AT が消えるので、続いている見た目（刀の軌跡・闇・陣）を片付ける
-- - 型の速さ（#426。将の強さの組で型を速く出す時の個体の Attribute。KataHayasa.luau）があれば、サーバーの判定と同じ写しで
--   秒を引く（Kata.timelineOf の 3 つ目）。描き手は型の秒を bamen.timeline から、見た目が持つ秒を bamen.def から読めば
--   付いてくる（型の表 bamen.kata の YobiDosa・Active・Recovery・判定の Delay・Interval を直に読んで時刻を決めない）
-- - 判定はサーバーが今までどおり出す。ここは描くだけで、当たり判定・ダメージ・予兆の円には触らない。
--   見た目は判定の半径の中に収める（KataEnshutsu.hankeiOf）。地面の輪は細い線で、予兆の円を覆わない
-- - 素材は、部品の色（Neon）と、エンジンの組み込みの粒の絵（smoke_main.dds・sparkles_main.dds）だけ
-- - 種類
--   - Zangeki（狐白の無双）: 刀の先へ伸びる光の軌跡（Trail）と、当たりごとの斬撃の弧。締めは水平のひと回り
--   - Shuriken（咲耶の無双）: 当たりごとに体から放射に飛ぶ手裏剣と残光。締めは倍の枚数と花の粒
--   - Shikkoku（岩爺の無双）: 溜めの間、体にまとう闇と、判定の半径から体へ縮む輪。当たりごとに広がる闇の輪と柱。
--     締めは近くのプレイヤーの画面が一瞬暗い紫になる
--   - Genjutsu（岩爺の術）: 溜めの間、足もとに判定の半径まで広がって回る陣と、体の周りを巡る鬼火。当たりで鬼火が外へ弾け、
--     閃光の玉と輪が判定の半径まで広がり、近くのプレイヤーの画面が一瞬だけ紫に滲む（操作は変えない）
-- - 画面の色とぼかしは、当たりの中心から判定の半径の 1.3 倍以内にいるプレイヤーだけ。動きを減らす設定
--   （GuiService.ReducedMotionEnabled）では出さない。カメラの揺れは KameraYureController（同じ設定を見る）
-- - 上の 4 つのほかの種類（伊賀3 の甲賀の敵将 5 人。#294〜#298）は、人物ごとの描き手（Client の KataEgaku フォルダの
--   ModuleScript。種類 → 描き手の表を返す。形と道具は KataEgakuDogu.luau）が描く。ここは種類で引いて呼ぶだけで、
--   人物 ID の分岐は書かない
-- - 型ごとの重さの記録（#317。計算は ReplicatedStorage.Shared.Omosa、上限は Config.luau の Omosa 節）。型の見た目を
--   動かす間（描き手の hajime・atari、続いている見た目の koshin と片付け、一定の時間だけ動く見た目の koshin と kesu）だけ
--   今の型 ID を立て、その間に buhin で作った部品の数と os.clock の差を、その型の今のフレームに足す（足した時の型 ID を
--   一定の時間だけ動く見た目ごとに覚える）。フレームの終わりに閉じ、自分の画面の workspace.KataOmosa の子（名前は型 ID の
--   Configuration）の Attribute（Omosa.attributesOf）に書く。書くのは最大が変わった時と、Config.Omosa.KakuByo 秒ごと。
--   KataOmosa の Attribute の OmosaKesu を true にすると、型ごとの記録を消す。型 ID・人物 ID の分岐は書かない
-- - 敵将の技を派手にする共通の層（#506。予兆の光・発動の閃光と輪・当たりの火花・大技の揺れ・重さで変わる音）は KataHadeKaki が
--   描く。ここは型を出し始めた時に渡し、返った関数を毎フレーム呼ぶだけ（種類・人物によらない。行の無い人物は何も返らない）

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ActionState = require(ReplicatedStorage.Shared.ActionState)
local Config = require(ReplicatedStorage.Shared.Config)
local Kata = require(ReplicatedStorage.Shared.Kata)
local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KataMesh = require(ReplicatedStorage.Shared.KataMesh)
local Kusari = require(ReplicatedStorage.Shared.Kusari)
local Omosa = require(ReplicatedStorage.Shared.Omosa)
local KameraYureController = require(script.Parent.KameraYureController)
local ArashiDogu = require(script.Parent.Parent.ArashiDogu)
local Hibashira = require(script.Parent.Parent.Hibashira)
local OchiruMono = require(script.Parent.Parent.OchiruMono)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataHadeKaki = require(script.Parent.Parent.KataHadeKaki)
local KataKazari = require(script.Parent.Parent.KataKazari)
local WazaIkimono = require(script.Parent.Parent.WazaIkimono)
local MojiSho = require(script.Parent.Parent.MojiSho)

local KataEnshutsuController = {}

local FOLDER_NAME = "KataEnshutsu"
local KEMURI = "rbxasset://textures/particles/smoke_main.dds"
local KIRAMEKI = "rbxasset://textures/particles/sparkles_main.dds"
-- 遅れて見え始めた型の、古い当たりを出さない秒数
local OKURE = 0.3
-- 輪を作る部品の数と、地面からの高さ
local WA_KAZU = 24
local WA_UKI = 0.22
-- 岩爺の術（Genjutsu）の陣と当たりの絵の帯（#557）。陣の外の輪・内の輪・間の筋の幅、当たりで広がる輪の幅、光の足し込み、
-- 当たりの波紋の消えるまでの秒・カメラから見て奥へずらすスタッド・2 つ目の遅れ
local GEN_JIN_SOTO = 1.5
local GEN_JIN_UCHI = 1
local GEN_JIN_SEN = 0.7
local GEN_WA_HABA = 3
local GEN_HIKARI = 0.6
local GEN_HAMON_BYO = 0.55
local GEN_HAMON_OKU = 3
local GEN_HAMON_OKURE = 0.1
-- 溜めの間の縮む輪を出す間隔（秒）と、縮みきるまでの秒数
local CHIJIMU_KANKAKU = 0.55
local CHIJIMU_BYO = 0.5

type Def = Config.KataEnshutsuDef

-- 一定の時間だけ動く見た目（当たりごとの弧・手裏剣・輪・柱）
type Koka = KataEgakuDogu.Koka

-- 型を出している個体の見た目
type Jotai = KataEgakuDogu.Jotai

-- 人物ごとの描き手（種類 → 描き手。Client の KataEgaku フォルダの ModuleScript が返す表を合わせたもの）
local EGAKITE_FOLDER = "KataEgaku"
local egakiteOf: { [string]: KataEgakuDogu.Egakite } = {}
-- 描き手の無い種類を 1 回だけ知らせる
local shiraseta: { [string]: boolean } = {}

local folder: Folder? = nil
local kokaList: { Koka } = {}
local jotaiOf: { [Model]: Jotai } = {}
-- 画面の色を替えている締めの当たり
local gamenList: { { hajime: number, def: Def, kyori: number, hankei: number } } = {}
local iro: ColorCorrectionEffect? = nil
local boke: BlurEffect? = nil

-- 型ごとの重さの記録（#317）。imaKata は今動かしている見た目の型 ID（型の外では nil）。kokaKata は kokaList と同じ並びで、
-- 足した時の型 ID（型の外で足した物は ""）。kakuKata は次に Attribute へ書き直す型
local imaKata: string? = nil
local kokaKata: { string } = {}
local omosaOf: { [string]: Omosa.Kiroku } = {}
local kakuKata: { [string]: boolean } = {}
local tsugiKaku = 0
local omosaFolder: Folder? = nil

local function iroOf(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

-- 型 kata の重さの記録（無ければ作る）
local function omosaWo(kata: string): Omosa.Kiroku
	local found = omosaOf[kata]
	if found then
		return found
	end
	local made = Omosa.atarashii()
	omosaOf[kata] = made
	return made
end

-- 型 kata（nil と "" は型の外）の今のフレームに、os.clock の hajime から今までの ms を足す
local function hakaru(kata: string?, hajime: number)
	if kata and kata ~= "" then
		Omosa.tasu(omosaWo(kata), (os.clock() - hajime) * 1000, 0)
	end
end

-- 型 kata の記録を workspace.KataOmosa の子の Attribute に書く
local function omosaWoKaku(kata: string, kiroku: Omosa.Kiroku)
	local oya = omosaFolder
	if not oya then
		return
	end
	local ko = oya:FindFirstChild(kata)
	if not ko then
		local made = Instance.new("Configuration")
		made.Name = kata
		made.Parent = oya
		ko = made
	end
	for name, value in Omosa.attributesOf(kiroku) do
		(ko :: Instance):SetAttribute(name, value)
	end
end

-- フレームの終わりに、型ごとの今のフレームを閉じる。最大が変わった型はすぐ書き、ほかは Config.Omosa.KakuByo 秒ごとに書く
local function omosaWoShimeru()
	for kata, kiroku in omosaOf do
		local tojita, kawatta = Omosa.shimeru(kiroku)
		if kawatta then
			omosaWoKaku(kata, kiroku)
			kakuKata[kata] = nil
		elseif tojita then
			kakuKata[kata] = true
		end
	end
	local now = os.clock()
	if now < tsugiKaku then
		return
	end
	tsugiKaku = now + Config.Omosa.KakuByo
	for kata in kakuKata do
		local kiroku = omosaOf[kata]
		if kiroku then
			omosaWoKaku(kata, kiroku)
		end
	end
	table.clear(kakuKata)
end

local function folderOf(): Folder
	local current = folder
	if current and current.Parent == workspace then
		return current
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = workspace
	folder = created
	return created
end

-- 当たり判定を持たない、止めた光る部品
local function buhin(size: Vector3, color: Color3, toumei: number): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = toumei
	part.Size = size
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = folderOf()
	-- 今動かしている型の、このフレームに作った部品に数える（#317）
	local kata = imaKata
	if kata then
		Omosa.tasu(omosaWo(kata), 0, 1)
	end
	return part
end

-- メッシュの部品の写し（#549。元はサーバーの KataMeshService が ReplicatedStorage に置く）
local function utsusu(name: string): BasePart?
	local oki = ReplicatedStorage:FindFirstChild(KataMesh.FOLDER)
	local moto = if oki then oki:FindFirstChild(name) else nil
	if not moto or not moto:IsA("BasePart") then
		return nil
	end
	local part = moto:Clone()
	part.Transparency = 1
	part.Parent = folderOf()
	local kata = imaKata
	if kata then
		Omosa.tasu(omosaWo(kata), 0, 1)
	end
	return part
end

local function kesuAll(parts: { Instance })
	for _, part in parts do
		part:Destroy()
	end
end

-- 輪（弧）の部品を kazu 個作る
local function waWoTsukuru(kazu: number, color: Color3): { Part }
	local parts: { Part } = {}
	for index = 1, kazu do
		parts[index] = buhin(Vector3.new(1, 0.1, 0.1), color, 1)
	end
	return parts
end

-- 輪（弧）の部品 parts を、中心と向き base の水平の円の上に並べる。半径 hankei、真ん中の向き naka から開き hiraki、
-- 太さ futosa（奥行き）と厚み atsusa（高さ）。hosoru なら両端を細らせる。miseru（0〜1）までの部品だけ見せる
local function waWoOku(
	parts: { Part },
	base: CFrame,
	hankei: number,
	naka: number,
	hiraki: number,
	futosa: number,
	atsusa: number,
	toumei: number,
	hosoru: boolean,
	miseru: number
)
	local kazu = #parts
	local nagasa = math.max(hankei * hiraki / kazu * 1.12, 0.05)
	for index, part in parts do
		local u = (index - 0.5) / kazu
		if u > miseru then
			part.Transparency = 1
			continue
		end
		-- 細らせるのは高さ（縦に立った帯の両端が尖る。刃の通った跡の形）
		local takasa = if hosoru then atsusa * math.sin(math.pi * u) else atsusa
		part.Size = Vector3.new(nagasa, math.max(takasa, 0.05), futosa)
		part.CFrame = base * CFrame.Angles(0, naka + hiraki * (u - 0.5), 0) * CFrame.new(0, 0, -hankei)
		part.Transparency = toumei
	end
end

-- 濃さ kosa（1 が濃い）と、いちばん濃いときの透明度 moto から、今の透明度
local function toumeiOf(moto: number, kosa: number): number
	return 1 - (1 - moto) * math.clamp(kosa, 0, 1)
end

local function tasu(koka: Koka)
	table.insert(kokaList, koka)
	table.insert(kokaKata, imaKata or "")
end

-- 毎フレームの処理の外で作り始める見た目（サーバーの目印から描く物。#696）を、型 kata の重さとして数える。中で tasu に渡した
-- 続きも、同じ型に数える
local function kataDe(kata: string, egaku: () -> ())
	local hajime = os.clock()
	local mae = imaKata
	imaKata = kata
	egaku()
	imaKata = mae
	hakaru(kata, hajime)
end

-- 自分のキャラクターから、位置 chushin までの水平の距離。キャラクターが無ければ nil
local function jibunKyori(chushin: Vector3): number?
	local character = Players.LocalPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local sa = root.Position - chushin
	return math.sqrt(sa.X * sa.X + sa.Z * sa.Z)
end

-- 締めの当たり。近くにいれば、カメラを揺らし、画面の色を替え始める
local function shime(def: Def, chushin: Vector3, hankei: number)
	local kyori = jibunKyori(chushin)
	if not kyori then
		return
	end
	if def.Yure > 0 and kyori <= hankei * 1.5 then
		KameraYureController.yureru(def.Yure)
	end
	if def.Gamen > 0 and kyori <= hankei * 1.3 and not GuiService.ReducedMotionEnabled then
		table.insert(gamenList, { hajime = os.clock(), def = def, kyori = kyori, hankei = hankei })
	end
end

-- 地面に広がる輪（当たりの縁が判定の半径まで届く）。futosa は線の太さ
local function hirogaruWa(def: Def, base: CFrame, hankei: number, color: Color3, futosa: number, moto: number)
	local parts = waWoTsukuru(WA_KAZU, color)
	tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
			if hirogari and kosa then
				waWoOku(parts, base, hankei * hirogari, 0, math.pi * 2, futosa, 0.14, toumeiOf(moto, kosa), false, 1)
			end
		end,
		kesu = function()
			kesuAll(parts)
		end,
	})
end

-- 粒を 1 回だけ散らす（置いた部品は粒が消える頃に片付ける）
local function chirasu(ichi: Vector3, texture: string, color: Color3, kazu: number, okisa: number, hayasa: number)
	local moto = buhin(Vector3.new(0.2, 0.2, 0.2), color, 1)
	moto.Position = ichi
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, okisa), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(0.35, 0.6)
	emitter.Speed = NumberRange.new(hayasa * 0.5, hayasa)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = 0
	emitter.Parent = moto
	emitter:Emit(kazu)
	task.delay(0.8, function()
		moto:Destroy()
	end)
end

-- 人物ごとの描き手に渡す道具
local DOGU: KataEgakuDogu.Dogu = {
	KEMURI = KEMURI,
	KIRAMEKI = KIRAMEKI,
	iroOf = iroOf,
	buhin = buhin,
	utsusu = utsusu,
	kesuAll = kesuAll,
	waWoTsukuru = waWoTsukuru,
	waWoOku = waWoOku,
	toumeiOf = toumeiOf,
	temaeOf = function(ichi: Vector3, haba: number): number
		local camera = workspace.CurrentCamera
		local character = Players.LocalPlayer.Character
		if not camera or not character then
			return 0
		end
		local me = camera.CFrame.Position
		local chara = character:GetPivot().Position
		return KataEnshutsu.temaeOf(me.X, me.Z, chara.X, chara.Z, ichi.X, ichi.Z, haba)
	end,
	tasu = tasu,
	shime = shime,
	hirogaruWa = hirogaruWa,
	chirasu = chirasu,
}

-- 型でない技の見た目（#579。WazaEgaku の刃の爆煙と火遁）も同じ道具を使う
KataEnshutsuController.DOGU = DOGU

-- 種類 kind の人物ごとの描き手。上の 4 つの種類と、描き手の無い種類は nil（無い種類は 1 回だけ知らせる）
local function egakiteWo(kind: string): KataEgakuDogu.Egakite?
	local egakite = egakiteOf[kind]
	if egakite then
		return egakite
	end
	if
		kind ~= "Zangeki"
		and kind ~= "Shuriken"
		and kind ~= "Shikkoku"
		and kind ~= "Genjutsu"
		and not shiraseta[kind]
	then
		shiraseta[kind] = true
		warn(`KataEnshutsuController: 見た目の種類 {kind} の描き手が無い`)
	end
	return nil
end

-- プレイヤーの技の見た目（WazaEgaku/KataWaza。#596）も、同じ描き手を種類で引く
KataEnshutsuController.egakiteWo = egakiteWo

-- 型の見た目 def の上に重ねる描き手の並び（Kasane。1 つなら種類の名前、2 つ以上なら並び。#697）
local KASANE_NASHI: { KataEgakuDogu.Egakite } = {}
local function kasaneOf(def: Def): { KataEgakuDogu.Egakite }
	local kasane = def.Kasane
	if not kasane then
		return KASANE_NASHI
	end
	local list: { KataEgakuDogu.Egakite } = {}
	for _, kind in if type(kasane) == "string" then { kasane } else kasane do
		local egakite = egakiteWo(kind)
		if egakite then
			table.insert(list, egakite)
		end
	end
	return list
end

-- 狐白: 当たりごとの斬撃の弧
local function zangeki(def: Def, root: BasePart, ashimoto: number, hankei: number, ban: number, kazu: number)
	local ko = KataEnshutsu.koOf(def, ban, kazu)
	local saigo = ban >= kazu
	local here = root.Position
	local look = root.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	local chushin = Vector3.new(here.X, ashimoto + ko.takasa, here.Z)
	local base = (if muki.Magnitude > 0.01 then CFrame.lookAt(chushin, chushin + muki) else CFrame.new(chushin))
		* CFrame.Angles(0, ko.hajime, 0)
		* CFrame.Angles(0, 0, ko.katamuki)
	local soto = waWoTsukuru(if saigo then WA_KAZU else 16, iroOf(def.Iro2))
	local uchi = waWoTsukuru(if saigo then WA_KAZU else 16, iroOf(def.Iro))
	tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
			if not hirogari or not kosa then
				return
			end
			-- 刃の通った跡が、弧の端から端へ走って見えるよう、広がりながら見せる範囲を伸ばす
			local miseru = math.clamp(t / def.Nobi * 1.25, 0, 1)
			local r = hankei * hirogari * 0.97
			-- 縦に立った帯（外は淡く幅広、内は明るく細い）。通常のカメラ（斜め上から）で、人混みの頭の上に帯の面が見える
			local habaSoto = if saigo then 3.4 else 2.8
			waWoOku(soto, base, r, 0, ko.hiraki, 0.3, habaSoto, toumeiOf(0.3, kosa), not saigo, miseru)
			waWoOku(uchi, base, r - 0.2, 0, ko.hiraki, 0.36, habaSoto * 0.35, toumeiOf(0.02, kosa), not saigo, miseru)
		end,
		kesu = function()
			kesuAll(soto)
			kesuAll(uchi)
		end,
	})
	if saigo then
		chirasu(chushin, KIRAMEKI, iroOf(def.Iro2), 24, 0.9, hankei * 2)
		shime(def, here, hankei)
	end
end

-- 咲耶: 当たりごとに放射に飛ぶ手裏剣
local function shuriken(def: Def, root: BasePart, ashimoto: number, hankei: number, ban: number, kazu: number)
	local here = root.Position
	local look = root.CFrame.LookVector
	local motoKakudo = math.atan2(-look.X, -look.Z)
	-- 人混みの頭の上を飛ばす（胴の高さでは下忍の体に隠れた。2026-11-24 の Studio）
	local chushin = Vector3.new(here.X, ashimoto + 5.4, here.Z)
	local mukiList = KataEnshutsu.shurikenMukiOf(def, ban, kazu)
	local items: { { part: Part, yoko: Part, muki: Vector3 } } = {}
	for index, kakudo in mukiList do
		local a = motoKakudo + kakudo
		local muki = Vector3.new(-math.sin(a), 0, -math.cos(a))
		-- 十字の刃（2 枚の細い板を重ねて回す。四角い板 1 枚では、夜の画面で白い板に見えた。2026-11-24 の Studio）
		local part = buhin(Vector3.new(2.4, 0.14, 0.5), iroOf(def.Iro2), 0)
		local yoko = buhin(Vector3.new(0.5, 0.14, 2.4), iroOf(def.Iro2), 0)
		-- 残光を付ける前に、飛び始めの位置へ置く（置く前に付けると、原点からここまでの残光が 1 本引かれる）
		part.CFrame = CFrame.new(chushin + muki * 1.5)
		local shita = Instance.new("Attachment")
		shita.Position = Vector3.new(0, -0.16, 0)
		shita.Parent = part
		local ue = Instance.new("Attachment")
		ue.Position = Vector3.new(0, 0.16, 0)
		ue.Parent = part
		local trail = Instance.new("Trail")
		trail.Attachment0 = shita
		trail.Attachment1 = ue
		trail.FaceCamera = true
		trail.LightEmission = 1
		trail.LightInfluence = 0
		trail.Lifetime = 0.26
		trail.MinLength = 0.05
		trail.Color = ColorSequence.new(iroOf(def.Iro), iroOf(def.Iro2))
		trail.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
		trail.Parent = part
		part.CFrame = CFrame.new(chushin + muki * 1.5)
		items[index] = { part = part, yoko = yoko, muki = muki }
	end
	tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
			if not hirogari or not kosa then
				return
			end
			local kyori = math.max(hankei * hirogari * 0.96, 1.5)
			-- 飛ぶほど少し下がる（手もとの高さから、相手の胴の高さへ）
			local takasa = -1.6 * hirogari
			for _, item in items do
				local cframe = CFrame.new(chushin + item.muki * kyori + Vector3.new(0, takasa, 0))
					* CFrame.Angles(0, t * 40, 0)
				item.part.CFrame = cframe
				item.yoko.CFrame = cframe
				item.part.Transparency = toumeiOf(0, kosa)
				item.yoko.Transparency = toumeiOf(0, kosa)
			end
		end,
		kesu = function()
			for _, item in items do
				item.part:Destroy()
				item.yoko:Destroy()
			end
		end,
	})
	if ban >= kazu then
		chirasu(chushin, KIRAMEKI, iroOf(def.Iro2), 36, 1.1, hankei * 2.2)
		shime(def, here, hankei)
	end
end

-- 岩爺の無双: 当たりごとに広がる闇の輪と、立つ柱
local function shikkoku(def: Def, root: BasePart, ashimoto: number, hankei: number, ban: number, kazu: number)
	local here = root.Position
	local base = CFrame.new(here.X, ashimoto + WA_UKI, here.Z)
	local saigo = ban >= kazu
	hirogaruWa(def, base, hankei, iroOf(def.Iro), if saigo then 1.4 else 0.8, 0.1)
	local hashira: { { part: Part, ichi: Vector3, futosa: number } } = {}
	-- 上に闇の手を重ねる時（Kasane。#552）は、柱を立てない（手と操作キャラを隠す）
	for index, ichi in if def.Kasane then {} else KataEnshutsu.hashiraOf(def, ban, kazu, hankei) do
		-- 柱は暗い色だけ（明るい紫の柱は、近くに立つと通常のカメラの視界を塞いだ。2026-11-24 の Studio）
		local futosa = if saigo then 2 else 1.4
		local part = buhin(Vector3.new(0.2, futosa, futosa), iroOf(def.Iro2), 0.35)
		part.Shape = Enum.PartType.Cylinder
		hashira[index] =
			{ part = part, ichi = Vector3.new(here.X + ichi.x, ashimoto, here.Z + ichi.z), futosa = futosa }
	end
	local nagasa = KataEnshutsu.nagasaOf(def)
	tasu({
		hajime = os.clock(),
		nagasa = nagasa,
		koshin = function(t: number)
			-- 柱は 0.1 秒で立ち上がり、細りながら消える
			local nobi = math.clamp(t / 0.1, 0, 1)
			local kosa = 1 - math.clamp((t - 0.1) / math.max(nagasa - 0.1, 0.01), 0, 1)
			local takasa = math.max(9 * nobi, 0.2)
			for _, item in hashira do
				local futosa = item.futosa * (0.4 + 0.6 * kosa)
				item.part.Size = Vector3.new(takasa, futosa, futosa)
				item.part.CFrame = CFrame.new(item.ichi + Vector3.new(0, takasa / 2, 0))
					* CFrame.Angles(0, 0, math.pi / 2)
				item.part.Transparency = toumeiOf(0.35, kosa)
			end
		end,
		kesu = function()
			for _, item in hashira do
				item.part:Destroy()
			end
		end,
	})
	if saigo then
		chirasu(Vector3.new(here.X, ashimoto + 2, here.Z), KEMURI, iroOf(def.Iro2), 20, 5, hankei)
		shime(def, here, hankei)
	end
end

-- 岩爺の術: 当たりの閃光の玉と広がる輪
local function genjutsu(def: Def, root: BasePart, ashimoto: number, hankei: number)
	local here = root.Position
	local base = CFrame.new(here.X, ashimoto + WA_UKI, here.Z)
	-- 地面を広がる筆の輪（前は Neon の部品の輪と、判定の円をまるごと覆う半透明の玉。玉は体と周りを隠した。#557）
	local wa = KataKazari.wa(DOGU, GEN_WA_HABA, KataKazari.E.KASURE, iroOf(def.Iro), GEN_HIKARI)
	tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
			if hirogari and kosa then
				KataKazari.waWoOku(wa, base, hankei * hirogari)
				KataKazari.waWoMiseru(wa, toumeiOf(0.05, kosa))
			end
		end,
		kesu = function()
			wa.dai:Destroy()
		end,
	})
	-- 体の奥で広がる念の波紋（二重。遅れて 2 つ目）
	local mune = Vector3.new(here.X, ashimoto + 3, here.Z)
	KataKazari.hirogaru(
		DOGU,
		mune,
		iroOf(def.Iro),
		hankei * 0.5,
		hankei * 1.7,
		GEN_HAMON_BYO,
		GEN_HAMON_OKU,
		KataKazari.E.HAMON,
		0
	)
	KataKazari.hirogaru(
		DOGU,
		mune,
		iroOf(def.Iro2),
		hankei * 0.3,
		hankei * 1.2,
		GEN_HAMON_BYO,
		GEN_HAMON_OKU,
		KataKazari.E.HAMON,
		GEN_HAMON_OKURE
	)
	chirasu(Vector3.new(here.X, ashimoto + 3, here.Z), KIRAMEKI, iroOf(def.Iro), 40, 1.3, hankei * 2.4)
	shime(def, here, hankei)
end

-- 狐白: 刀の先へ伸びる光の軌跡を付ける（刀が無ければ付けない）
local function katanaKiseki(model: Model, def: Def, jotai: Jotai, timeline: ActionState.Timeline)
	local buki = model:FindFirstChild("Buki")
	local blade = if buki then buki:FindFirstChild("Blade") else nil
	if not blade or not blade:IsA("BasePart") then
		return
	end
	local nagasa = blade.Size.Z
	local moto = Instance.new("Attachment")
	moto.Position = Vector3.new(0, 0, nagasa / 2)
	moto.Parent = blade
	local saki = Instance.new("Attachment")
	-- 刃より先まで伸ばす（刃は細く短いので、通常のカメラの距離でも軌跡が読めるように）
	saki.Position = Vector3.new(0, 0, -nagasa / 2 - 3.2)
	saki.Parent = blade
	local trail = Instance.new("Trail")
	trail.Attachment0 = moto
	trail.Attachment1 = saki
	trail.FaceCamera = false
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Lifetime = 0.3
	trail.MinLength = 0.05
	trail.Color = ColorSequence.new(iroOf(def.Iro), iroOf(def.Iro2))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) })
	trail.Enabled = false
	trail.Parent = blade
	local hajime = timeline.Startup - 0.4
	local owari = timeline.Startup + timeline.Active + 0.15
	jotai.koshin = function(t: number)
		trail.Enabled = t >= hajime and t <= owari
	end
	table.insert(jotai.kesu, function()
		trail:Destroy()
		moto:Destroy()
		saki:Destroy()
	end)
end

-- 岩爺の無双: 体にまとう闇（溜めから判定の終わりまで）
local function yami(def: Def, jotai: Jotai, timeline: ActionState.Timeline)
	local moto = buhin(Vector3.new(3, 1, 3), iroOf(def.Iro2), 1)
	local kemuri = Instance.new("ParticleEmitter")
	kemuri.Texture = KEMURI
	kemuri.Color = ColorSequence.new(iroOf(def.Iro2), Color3.new(0, 0, 0))
	kemuri.LightEmission = 0
	kemuri.LightInfluence = 0
	kemuri.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 5) })
	kemuri.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	kemuri.Lifetime = NumberRange.new(0.7, 1.1)
	kemuri.Speed = NumberRange.new(3, 6)
	kemuri.Rotation = NumberRange.new(0, 360)
	kemuri.RotSpeed = NumberRange.new(-60, 60)
	kemuri.EmissionDirection = Enum.NormalId.Top
	kemuri.SpreadAngle = Vector2.new(25, 25)
	kemuri.Rate = 18
	kemuri.Enabled = false
	kemuri.Parent = moto
	local hikari = Instance.new("ParticleEmitter")
	hikari.Texture = KIRAMEKI
	hikari.Color = ColorSequence.new(iroOf(def.Iro))
	hikari.LightEmission = 1
	hikari.LightInfluence = 0
	hikari.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	hikari.Lifetime = NumberRange.new(0.4, 0.7)
	hikari.Speed = NumberRange.new(5, 9)
	hikari.EmissionDirection = Enum.NormalId.Top
	hikari.SpreadAngle = Vector2.new(40, 40)
	hikari.Rate = 14
	hikari.Enabled = false
	hikari.Parent = moto
	local owari = timeline.Startup + timeline.Active
	jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		moto.Position = Vector3.new(root.Position.X, ashimoto + 0.5, root.Position.Z)
		local deru = t >= 0.15 and t <= owari
		kemuri.Enabled = deru
		hikari.Enabled = deru
	end
	table.insert(jotai.kesu, function()
		kemuri.Enabled = false
		hikari.Enabled = false
		-- 出ていた粒が消えてから片付ける
		task.delay(1.2, function()
			moto:Destroy()
		end)
	end)
end

-- 岩爺の術: 足もとの陣（外と内の輪と放射の線）と、巡る鬼火（溜めの間）
local function jin(def: Def, jotai: Jotai, timeline: ActionState.Timeline, hankei: number)
	-- 陣は筆の輪（外）と弦の筋の輪（内）と、間をつなぐ 6 本の弦の筋（前は Neon の部品の輪と棒。#557）
	local soto = KataKazari.wa(DOGU, GEN_JIN_SOTO, KataKazari.E.KASURE, iroOf(def.Iro), GEN_HIKARI)
	local uchi = KataKazari.wa(DOGU, GEN_JIN_UCHI, KataKazari.E.GEN, iroOf(def.Iro2), GEN_HIKARI)
	local sen: { KataKazari.Obi } = {}
	for index = 1, 6 do
		sen[index] = KataKazari.jimenObi(
			DOGU,
			Vector3.zero,
			Vector3.new(0, 0, -1),
			GEN_JIN_SEN,
			GEN_JIN_SEN,
			0,
			KataKazari.E.GEN,
			iroOf(def.Iro2),
			GEN_HIKARI
		)
	end
	local onibi: { Part } = {}
	for index = 1, math.max(math.floor(def.Kazu), 1) do
		local part = buhin(Vector3.new(1.1, 1.1, 1.1), iroOf(if index % 2 == 0 then def.Iro else def.Iro2), 0.1)
		part.Shape = Enum.PartType.Ball
		local akari = Instance.new("PointLight")
		akari.Color = iroOf(def.Iro)
		akari.Range = 7
		akari.Brightness = 0.9
		akari.Parent = part
		local hikari = Instance.new("ParticleEmitter")
		hikari.Texture = KIRAMEKI
		hikari.Color = ColorSequence.new(iroOf(def.Iro))
		hikari.LightEmission = 1
		hikari.LightInfluence = 0
		hikari.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
		hikari.Lifetime = NumberRange.new(0.25, 0.4)
		hikari.Speed = NumberRange.new(0.5, 1.5)
		hikari.Rate = 22
		hikari.Parent = part
		onibi[index] = part
	end
	local yobi = timeline.Startup
	jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		local here = root.Position
		local base = CFrame.new(here.X, ashimoto + WA_UKI, here.Z)
		local state = KataEnshutsu.jinOf(yobi, t)
		-- 当たりの後は、弾けた鬼火が判定の半径まで飛び、陣は薄れて消える
		local ato = math.max(t - yobi, 0)
		local kosa = 1 - math.clamp(ato / def.Nokori, 0, 1)
		local r = math.max(hankei * state.wa, 0.1)
		KataKazari.waWoOku(soto, base * CFrame.Angles(0, state.kakudo, 0), r)
		KataKazari.waWoMiseru(soto, toumeiOf(0.1, kosa))
		KataKazari.waWoOku(uchi, base * CFrame.Angles(0, -state.kakudo * 1.6, 0), r * 0.55)
		KataKazari.waWoMiseru(uchi, toumeiOf(0.15, kosa))
		for index, obi in sen do
			-- 内の輪から外の輪まで（台は内の端で外を向く。先の Attachment は台の前へ長さぶん）
			local muki = base * CFrame.Angles(0, state.kakudo + (index - 1) * math.pi / 3, 0)
			obi.dai.CFrame = muki * CFrame.new(0, 0, -r * 0.55)
			local saki = obi.beam.Attachment1
			if saki then
				saki.Position = Vector3.new(0, 0, -r * 0.45)
			end
			KataKazari.obiWoMiseru(obi, 1, toumeiOf(0.2, kosa))
		end
		local tobu = math.clamp(ato / def.Nobi, 0, 1)
		local wariai = state.onibi + (0.96 - state.onibi) * tobu
		for index, part in onibi do
			local kakudo = state.onibiKakudo + (index - 1) * math.pi * 2 / #onibi
			local takasa = 4.6 + math.sin(t * 5 + index) * 1
			part.Position = Vector3.new(
				here.X + math.cos(kakudo) * hankei * wariai,
				ashimoto + takasa,
				here.Z + math.sin(kakudo) * hankei * wariai
			)
			part.Transparency = toumeiOf(0.1, kosa)
		end
	end
	table.insert(jotai.kesu, function()
		soto.dai:Destroy()
		uchi.dai:Destroy()
		for _, obi in sen do
			obi.dai:Destroy()
		end
		kesuAll(onibi)
	end)
end

-- 溜めの間、判定の半径から体へ縮む輪（当たる範囲を先に見せる）
local function chijimuWa(def: Def, root: BasePart, ashimoto: number, hankei: number)
	local parts = waWoTsukuru(WA_KAZU, iroOf(def.Iro))
	local here = root.Position
	local base = CFrame.new(here.X, ashimoto + WA_UKI, here.Z)
	tasu({
		hajime = os.clock(),
		nagasa = CHIJIMU_BYO,
		koshin = function(t: number)
			local a = math.clamp(t / CHIJIMU_BYO, 0, 1)
			waWoOku(parts, base, hankei * (1 - 0.85 * a), 0, math.pi * 2, 0.45, 0.12, 0.25 + 0.6 * a, false, 1)
		end,
		kesu = function()
			kesuAll(parts)
		end,
	})
end

local function katazukeru(model: Model)
	local jotai = jotaiOf[model]
	if not jotai then
		return
	end
	jotaiOf[model] = nil
	local hajime = os.clock()
	local mae = imaKata
	imaKata = jotai.kata
	for _, kesu in jotai.kesu do
		kesu()
	end
	imaKata = mae
	hakaru(jotai.kata, hajime)
end

-- 足もとの高さ（HumanoidRootPart の下端から腰の高さだけ下）
local function ashimotoOf(model: Model, root: BasePart): number
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local koshi = if humanoid then humanoid.HipHeight else 0
	return root.Position.Y - root.Size.Y / 2 - koshi
end

-- 画面の色とぼかしを、今の重みに合わせる
local function gamenWoAwaseru()
	local now = os.clock()
	local omo = 0
	local shurui: string? = nil
	for index = #gamenList, 1, -1 do
		local item = gamenList[index]
		local value = KataEnshutsu.gamenOf(item.def, now - item.hajime, item.kyori, item.hankei)
		if now - item.hajime >= item.def.GamenByo then
			table.remove(gamenList, index)
		elseif value > omo then
			omo = value
			shurui = item.def.Kind
		end
	end
	local effect = iro
	local blur = boke
	if not effect or not blur then
		return
	end
	if omo <= 0 or not shurui then
		effect.Enabled = false
		blur.Enabled = false
		return
	end
	effect.Enabled = true
	if shurui == "Genjutsu" then
		effect.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 170, 255), omo)
		effect.Saturation = 0.5 * omo
		effect.Contrast = 0.25 * omo
		effect.Brightness = 0.08 * omo
		blur.Size = 14 * omo
		blur.Enabled = true
	else
		effect.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(170, 150, 235), omo)
		effect.Saturation = -0.6 * omo
		effect.Contrast = 0.15 * omo
		effect.Brightness = -0.25 * omo
		blur.Enabled = false
	end
end

-- 人物ごとの見た目か当たりの形の無い型の、共通の派手さの層だけを動かす（#506。KataHadeKaki）。層を足さない型（KataHade 節に
-- 行の無い人物の型）と、型と残る時間を過ぎた型は false（呼ぶ側が片付ける）。発動の輪の半径は KataHade 節の HankeiKitei
local function hadeDake(model: Model, entry: Kata.Entry, root: BasePart, at: number, serverNow: number): boolean
	local bai = model:GetAttribute(Kusari.BAI)
	local timeline = Kata.timelineOf(entry.def, if type(bai) == "number" then bai else 1, Kata.kotaiHayasaOf(model))
	local t = serverNow - at
	local jotai = jotaiOf[model]
	if jotai and jotai.at ~= at then
		katazukeru(model)
		jotai = nil
	end
	if t > ActionState.duration(timeline) + 0.5 then
		return false
	end
	local hajime = os.clock()
	imaKata = entry.id
	if not jotai then
		local created: Jotai = { at = at, kata = entry.id, mae = t - 0.05, chijimu = 0, koshin = nil, kesu = {} }
		jotaiOf[model] = created
		jotai = created
		created.hade = KataHadeKaki.hajime(DOGU, entry.id, entry.def, timeline, Config.KataHade.HankeiKitei, created)
	end
	local current = jotai :: Jotai
	local hade = current.hade
	if not hade then
		imaKata = nil
		return false
	end
	hade(t, current.mae, root, ashimotoOf(model, root))
	current.mae = t
	imaKata = nil
	hakaru(entry.id, hajime)
	return true
end

local function step()
	-- 前のフレームが途中で止まっても、型の外から作った部品を数えない（#317）
	imaKata = nil
	local serverNow = workspace:GetServerTimeNow()
	local kotaiFolders: { Instance } = {}
	local kotaiList: { Instance } = {}
	for _, name in KataEnshutsu.KOTAI_FOLDERS do
		local ire = workspace:FindFirstChild(name)
		if ire then
			table.insert(kotaiFolders, ire)
			for _, child in ire:GetChildren() do
				table.insert(kotaiList, child)
			end
		end
	end
	-- 型をやめた（Kusari.AT が消えた）・倒れて消えた・個体のフォルダから外れた個体の見た目は片付ける（予備動作の間に先に
	-- 作って隠した部品も、片付ける関数 jotai.kesu が消す。#317）
	for model, _ in jotaiOf do
		if
			not table.find(kotaiFolders, model.Parent :: any)
			or not model:IsDescendantOf(workspace)
			or type(model:GetAttribute(Kusari.AT)) ~= "number"
		then
			katazukeru(model)
		end
	end
	for _, child in kotaiList do
		local at = child:GetAttribute(Kusari.AT)
		local kataId = child:GetAttribute(Kusari.KATA)
		if not child:IsA("Model") or type(at) ~= "number" or type(kataId) ~= "string" then
			continue
		end
		local model = child :: Model
		local entry = Kata.get(kataId)
		local def = if entry then entry.def.Enshutsu else nil
		local root = model:FindFirstChild("HumanoidRootPart")
		local hankei = if entry then KataEnshutsu.hankeiOf(entry.def) else nil
		-- 人物ごとの見た目か当たりの形（Hits）の無い型（弾・分身・狙撃で当てる型）にも、共通の派手さの層だけは足す（#506）
		if entry and root and root:IsA("BasePart") and (not def or not hankei) then
			if not hadeDake(model, entry, root, at, serverNow) then
				katazukeru(model)
			end
			continue
		end
		if not entry or not def or not hankei or not root or not root:IsA("BasePart") then
			-- 動かせない個体（体の根が無いなど）の見た目は残さない（#317）
			katazukeru(model)
			continue
		end
		local bai = model:GetAttribute(Kusari.BAI)
		-- 型の速さ（#426。将の強さの組で型を速く出す時にサーバーが個体へ書く）も、サーバーと同じ写しで掛ける。描き手へ渡す
		-- bamen.timeline は写した後の秒で、見た目が持つ秒（Nokori・GamenByo・ShimeMachi）も同じ速さで縮めた定義を渡す
		-- （当たりから届く秒 Nobi は縮めない。飛ぶ物の速さは変えない）。衝撃の輪に合わせる飾りは bamen.namiByo（縮めない。#451）
		local hayasa = Kata.kotaiHayasaOf(model)
		local timeline = Kata.timelineOf(entry.def, if type(bai) == "number" then bai else 1, hayasa)
		def = KataEnshutsu.hayasaDe(def, hayasa)
		local t = serverNow - at
		local jotai = jotaiOf[model]
		if jotai and jotai.at ~= at then
			katazukeru(model)
			jotai = nil
		end
		-- 型と、続いている見た目の残る時間を過ぎたら片付けて、次の型を待つ
		if t > ActionState.duration(timeline) + 0.5 then
			katazukeru(model)
			continue
		end
		-- ここから current.mae を書くまでが、この型の見た目を動かす処理（#317）
		local hajime = os.clock()
		imaKata = entry.id
		local hajimeta = false
		if not jotai then
			hajimeta = true
			local created: Jotai = { at = at, kata = entry.id, mae = t - 0.05, chijimu = 0, koshin = nil, kesu = {} }
			jotaiOf[model] = created
			jotai = created
			if def.Kind == "Zangeki" then
				katanaKiseki(model, def, created, timeline)
			elseif def.Kind == "Shikkoku" then
				yami(def, created, timeline)
			elseif def.Kind == "Genjutsu" then
				jin(def, created, timeline, hankei)
			end
		end
		local current = jotai :: Jotai
		local ashimoto = ashimotoOf(model, root)
		-- 人物ごとの描き手（#294〜#298）。型を出し始めた時と、判定の時刻ごとに呼ぶ
		local egakite = egakiteWo(def.Kind)
		-- 上に重ねる見た目（#552）。Kind の見た目はそのまま描く
		local kasaneList = kasaneOf(def)
		local bamen: KataEgakuDogu.Bamen? = if egakite or #kasaneList > 0
			then {
				model = model,
				root = root,
				ashimoto = ashimoto,
				hankei = hankei,
				def = def,
				kata = entry.def,
				timeline = timeline,
				namiByo = Kata.namiByoOf(entry.def, if type(bai) == "number" then bai else 1),
				jotai = current,
			}
			else nil
		if egakite and bamen and hajimeta and egakite.hajime then
			egakite.hajime(DOGU, bamen)
		end
		for _, kasane in kasaneList do
			if not bamen or not hajimeta or not kasane.hajime then
				continue
			end
			-- 続いている見た目を動かす関数の置き場は 1 つなので、重ねる側の分と続けて呼ぶ
			local shita = current.koshin
			current.koshin = nil
			kasane.hajime(DOGU, bamen)
			local ue = current.koshin
			if shita and ue then
				current.koshin = function(byo: number, ne: BasePart, ashi: number)
					shita(byo, ne, ashi)
					ue(byo, ne, ashi)
				end
			else
				current.koshin = shita or ue
			end
		end
		local koshin = current.koshin
		if koshin then
			koshin(t, root, ashimoto)
		end
		-- 敵将の技を派手にする共通の層（#506。KataHadeKaki）。KataHade 節に行のある人物の型だけ、種類によらず足す
		if hajimeta then
			current.hade = KataHadeKaki.hajime(DOGU, entry.id, entry.def, timeline, hankei, current)
		end
		local hade = current.hade
		if hade then
			hade(t, current.mae, root, ashimoto)
		end
		-- 岩爺の無双の溜めの間は、判定の半径から縮む輪をくり返す（当たりの少し前まで）
		if def.Kind == "Shikkoku" and t < timeline.Startup - 0.2 then
			local kai = math.floor(t / CHIJIMU_KANKAKU) + 1
			if kai > current.chijimu then
				current.chijimu = kai
				chijimuWa(def, root, ashimoto, hankei)
			end
		end
		local times: { number } = {}
		for index, hit in ActionState.hits(timeline) do
			times[index] = hit.at
		end
		for _, ban in KataEnshutsu.kitaAtari(times, current.mae, t, OKURE) do
			if def.Kind == "Zangeki" then
				zangeki(def, root, ashimoto, hankei, ban, #times)
			elseif def.Kind == "Shuriken" then
				shuriken(def, root, ashimoto, hankei, ban, #times)
			elseif def.Kind == "Shikkoku" then
				shikkoku(def, root, ashimoto, hankei, ban, #times)
			elseif def.Kind == "Genjutsu" then
				genjutsu(def, root, ashimoto, hankei)
			elseif egakite and bamen and egakite.atari then
				egakite.atari(DOGU, bamen, ban, #times)
			end
			for _, kasane in kasaneList do
				if bamen and kasane.atari then
					kasane.atari(DOGU, bamen, ban, #times)
				end
			end
		end
		current.mae = t
		imaKata = nil
		hakaru(entry.id, hajime)
	end
	local now = os.clock()
	for index = #kokaList, 1, -1 do
		local koka = kokaList[index]
		-- 足した時の型の見た目として数える（#317）
		local kata = kokaKata[index]
		local hajime = os.clock()
		imaKata = if kata ~= "" then kata else nil
		local t = now - koka.hajime
		if t >= koka.nagasa then
			koka.kesu()
			table.remove(kokaList, index)
			table.remove(kokaKata, index)
		else
			koka.koshin(t)
		end
		imaKata = nil
		hakaru(kata, hajime)
	end
	gamenWoAwaseru()
	omosaWoShimeru()
end

function KataEnshutsuController.start()
	-- 人物ごとの描き手を読む（種類 → 描き手の表を返す ModuleScript）
	local oki = script.Parent.Parent:FindFirstChild(EGAKITE_FOLDER)
	for _, child in if oki then oki:GetChildren() else {} do
		if child:IsA("ModuleScript") then
			local hyo = (require :: any)(child) :: { [string]: KataEgakuDogu.Egakite }
			for kind, egakite in hyo do
				egakiteOf[kind] = egakite
			end
		end
	end
	local effect = Instance.new("ColorCorrectionEffect")
	effect.Name = "KataEnshutsu"
	effect.Enabled = false
	effect.Parent = Lighting
	iro = effect
	local blur = Instance.new("BlurEffect")
	blur.Name = "KataEnshutsuBoke"
	blur.Size = 0
	blur.Enabled = false
	blur.Parent = Lighting
	boke = blur
	-- 乱舞の粒の絵と釘のメッシュを先に読む（#549）
	task.spawn(ArashiDogu.yomu)
	task.spawn(KataKazari.yomu)
	task.spawn(WazaIkimono.yomu)
	task.spawn(MojiSho.yomu)
	-- 型ごとの重さの記録の置き場（#317。自分の画面だけ）。Attribute の OmosaKesu を true にすると、記録を消して false に戻す
	local omosa = Instance.new("Folder")
	omosa.Name = Omosa.FOLDER
	omosa.Parent = workspace
	omosaFolder = omosa
	omosa:GetAttributeChangedSignal(Omosa.KESU):Connect(function()
		if omosa:GetAttribute(Omosa.KESU) ~= true then
			return
		end
		table.clear(omosaOf)
		table.clear(kakuKata)
		omosa:ClearAllChildren()
		omosa:SetAttribute(Omosa.KESU, false)
	end)
	RunService.Heartbeat:Connect(step)
	-- 敵将の技を派手にする層の、サーバーが当てたと決めた当たりの印（#506）
	KataHadeKaki.start(DOGU)
	-- 当たりの所に立つ火柱の、サーバーの目印（判定の見た目 Hibashira。#544）
	Hibashira.start(DOGU)
	-- 続けて置く当たりの、印の所へ上から落ちる物の、サーバーの目印（型の欄 Oki.Ochiru。#696）
	OchiruMono.start(DOGU, kataDe)
end

return KataEnshutsuController
