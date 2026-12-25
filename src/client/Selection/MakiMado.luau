--!strict
-- 出撃前の画面（#647）の、全体の窓。「人数・シナリオ・ステージ・キャラ・忍計」の画面を 1 つずつ出す。人数の画面は、募集の組の
-- リーダーにだけある（#604）。
-- 幕で画面を覆い、人数・シナリオ・ステージの画面は藍に麻の葉、キャラと忍計の画面は選んだステージの絵を薄く敷く。中身は安全な範囲
-- （Roblox のトップバーとノッチを除いた範囲）に、基準の大きさで組んだ配置を 1 つの倍率（UIScale）で拡大・縮小して置く。
-- 配置と画面の進み方の計算は SentakuMaki。
--
-- - ステージからキャラへ進む時は、選んだステージの絵が、上の帯の右端の小さい札へ飛ぶ
-- - 知らせ（拒否の理由など）は、押した札があればその札の下の端に出して札を震わせる。無ければ見出しの下の真ん中に出す
-- - 画面が替わった直後は、透明の覆いで押す操作を受けない（続けて押した指が、次の画面の同じ場所の札を押さないように）
-- - 「公開ロビーへ戻る」（KikanSection。戦闘のサーバーのロビーに残った人にだけ出る）は、画面の下の端に帯を 1 本あけて出す。
--   着いたサーバーが出撃を中止した後（欄の Attribute の Kotei）は、画面を隠して真ん中に常設する（#190）
-- - 確認用に、根（Maki）の Attribute で読める。Kata は配置の型、Bairitsu は倍率、Dan は今の画面の番号

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Moji = require(ReplicatedStorage.Shared.Moji)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Ui = require(script.Parent.Parent.Ui)
local KikanSection = require(script.Parent.KikanSection)
local MakiAtama = require(script.Parent.MakiAtama)
local MakiChara = require(script.Parent.MakiChara)
local MakiHen = require(script.Parent.MakiHen)
local MakiKit = require(script.Parent.MakiKit)
local MakiNinkei = require(script.Parent.MakiNinkei)
local MakiNinzu = require(script.Parent.MakiNinzu)
local MakiShutsugeki = require(script.Parent.MakiShutsugeki)
local MakiStage = require(script.Parent.MakiStage)
local SectionKit = require(script.Parent.SectionKit)
local StageEyecatch = require(script.Parent.StageEyecatch)

local MakiMado = {}

local IRO = MakiKit.IRO
-- 敷くステージの絵の透け具合と、麻の葉の透け具合
local HAIKEI = 0.8
local ASANOHA = 0.8
-- 画面の右の端の外まで、出撃の帯を伸ばす余り（ノッチの側を埋める）
local HAMIDASHI = 200
-- 「公開ロビーへ戻る」のためにあける高さと幅、真ん中に常設する時の幅
local KIKAN_TAKASA = { Pc = 84, Tab = 74 }
local KIKAN_HABA = { Pc = 460, Tab = 360 }
local KIKAN_KOTEI = { Pc = 480, Tab = 420 }
-- 知らせを出しておく秒数（札に出す時と、見出しの下に出す時）
local SHIRASE_FUDA = 2.2
local SHIRASE_TIME = 4
-- 画面が替わった直後に、押す操作を受けない秒数
local OOI = 0.35
-- 選んだステージの絵が飛ぶ動き
local TOBU = TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

export type Mado = {
	screen: ScreenGui,
	modoru: TextButton,
	-- 出撃の帯のボタン
	shutsugeki: TextButton,
	-- 届いた選択と画面 dan を描く。iri はその画面に入ったところか
	egaku: (state: RemoteSchema.PartyState, dan: number, iri: boolean) -> (),
	-- 画面を隠しているか（出撃を中止した後）。画面が見えないので、進み方は動かさない
	kakushi: () -> boolean,
	-- 画面 dan で、ゲームパッドが最初に選ぶボタン
	saisho: (dan: number) -> GuiObject?,
	shirase: (text: string, seconds: number?, moto: GuiObject?) -> (),
	kesu: () -> (),
	-- 「公開ロビーへ戻る」の様子が変わった時に呼ぶ関数を入れる
	onKikanKawatta: (callback: () -> ()) -> (),
}

-- 届いた選択から、画面の進み方を決める様子を作る
function MakiMado.yosuOf(state: RemoteSchema.PartyState): SentakuMaki.Yosu
	local me = SectionKit.me(state)
	local leader = SectionKit.isLeader(state)
	return {
		leader = leader,
		ninzu = leader and state.jogen ~= nil,
		stage = state.stage ~= nil,
		chara = me ~= nil and me.character ~= nil,
	}
end

-- onIku は、画面の中のボタンで別の画面へ行く時（画面の番号）
function MakiMado.build(context: SectionKit.Context, onIku: (number) -> ()): Mado
	local haikei: ImageLabel = Ui.create("ImageLabel", {
		Name = "Haikei",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ImageTransparency = HAIKEI,
		ScaleType = Enum.ScaleType.Crop,
	})
	local asanoha = MakiKit.asanoha(ASANOHA)
	-- 幕。後ろのロビーと HUD を隠し、クリックとタッチを後ろへ通さない
	local maku: TextButton = Ui.create("TextButton", {
		Name = "Maku",
		AutoButtonColor = false,
		BackgroundColor3 = IRO.Ji,
		BorderSizePixel = 0,
		Selectable = false,
		Text = "",
	}, { haikei, asanoha.image })

	local kikan = KikanSection.build(context)
	local kikanWaku = MakiKit.nuri({ Name = "KikanWaku", ZIndex = 4, BackgroundTransparency = 1 }, { kikan.frame })
	kikan.frame.AnchorPoint = Vector2.new(0, 0.5)
	kikan.frame.Position = UDim2.fromScale(0, 0.5)

	local menOya = MakiKit.nuri({
		Name = "Men",
		ZIndex = 2,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	})
	local men: { Frame } = {}
	for index, name in { "Ninzu", "Hen", "Senjo", "Chara", "Ninkei" } do
		men[index] = MakiKit.nuri({
			Name = name,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
			Parent = menOya,
		})
	end
	local obiWaku = MakiKit.nuri({
		Name = "Obi",
		ZIndex = 3,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	})
	local stageMen = MakiStage.build(context, men[SentakuMaki.SENJO])
	local obi = MakiShutsugeki.build(context, obiWaku, function()
		onIku(SentakuMaki.NINKEI)
	end)
	local bubun: { MakiKit.Bubun } = {
		MakiNinzu.build(context, men[SentakuMaki.NINZU]),
		MakiHen.build(context, men[SentakuMaki.HEN]),
		stageMen,
		MakiChara.build(context, men[SentakuMaki.CHARA]),
		MakiNinkei.build(context, men[SentakuMaki.NINKEI], function()
			onIku(SentakuMaki.CHARA)
		end),
	}
	local atama = MakiAtama.build()
	atama.stage.Activated:Connect(function()
		onIku(SentakuMaki.SENJO)
	end)

	local tobuE: ImageLabel = Ui.create("ImageLabel", {
		Name = "Tobu",
		ZIndex = 6,
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Crop,
		Visible = false,
	}, { MakiKit.fuchi(4, IRO.Kin) })
	local shirase = Ui.text({
		Name = "Shirase",
		ZIndex = 7,
		BackgroundColor3 = IRO.Tomari,
		BackgroundTransparency = 0.04,
		Font = Ui.Font.Bold,
		TextColor3 = Ui.Color.HealthLow,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
	})
	Ui.create("UIPadding", {
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		Parent = shirase,
	})
	local ooi: TextButton = Ui.create("TextButton", {
		Name = "Ooi",
		ZIndex = 9,
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Selectable = false,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		Visible = false,
	})
	local scaler: UIScale = Ui.create("UIScale", { Name = "Bairitsu" })
	local root = MakiKit.nuri(
		{ Name = "Maki", BackgroundTransparency = 1 },
		{ scaler, menOya, obiWaku, atama.frame, kikanWaku, tobuE, shirase, ooi }
	)
	local screen = Ui.screenGui("Selection", Ui.Layer.Selection, { maku, root })
	-- 中身は安全な範囲に置き、幕は画面の外まで広げて全体を覆う
	Ui.useSafeArea(screen, maku, true)
	screen.Enabled = false

	-- 最後に描いた画面の番号・寸法・大きさ
	local danIma = 0
	local sunpo: SentakuMaki.Sunpo? = nil

	local token = 0
	local function kesu()
		token += 1
		shirase.Text = ""
		shirase.Visible = false
	end

	-- 選んだステージの絵を、札 moto から右上の小さい札へ飛ばす
	local tobuBan = 0
	local function tobasu(moto: GuiObject?, image: string?, s: SentakuMaki.Sunpo)
		if not moto or not image then
			return
		end
		tobuBan += 1
		local kono = tobuBan
		local r = SentakuMaki.chipOf(s)
		-- 札は真ん中を基準に置いてある
		local w, h = moto.Size.X.Offset, moto.Size.Y.Offset
		MakiKit.oku(tobuE, moto.Position.X.Offset - w / 2, moto.Position.Y.Offset - h / 2, w, h)
		tobuE.Image = image
		tobuE.Visible = true
		atama.stage.Visible = false
		local tween = TweenService:Create(tobuE, TOBU, {
			Position = UDim2.fromOffset(r.x, r.y),
			Size = UDim2.fromOffset(r.width, r.height),
		})
		tween.Completed:Once(function()
			if kono == tobuBan then
				tobuE.Visible = false
				atama.stage.Visible = danIma == SentakuMaki.CHARA
			end
		end)
		tween:Play()
	end

	local ooiBan = 0
	local function egaku(state: RemoteSchema.PartyState, dan: number, iri: boolean)
		local size = Ui.safeAreaSize()
		local h = SentakuMaki.haichiOf(size.X, size.Y, Ui.isTouchInput())
		kikan.update(state)
		local kotei = kikan.frame:GetAttribute(KikanSection.KOTEI_ATTRIBUTE) == true
		local kikanDasu = kikan.frame.Visible
		local s = SentakuMaki.sunpoOf(h, if kikanDasu and not kotei then KIKAN_TAKASA[h.kata] else 0)
		sunpo = s
		scaler.Scale = h.scale
		root.Size = UDim2.fromOffset(h.width, h.height)
		local hidari = math.floor((size.X - h.width * h.scale) / 2)
		root.Position = UDim2.fromOffset(hidari, math.floor((size.Y - h.height * h.scale) / 2))
		root:SetAttribute("Kata", h.kata)
		root:SetAttribute("Bairitsu", h.scale)
		root:SetAttribute("Dan", dan)

		local yosu = MakiMado.yosuOf(state)
		local stage = if state.stage then Stages.get(state.stage) else nil
		local image = StageEyecatch.imageOf(if stage then stage.eyecatch else nil)
		local e = dan >= SentakuMaki.CHARA or kotei
		maku.BackgroundColor3 = if e then IRO.Ji else IRO.Ai
		haikei.Visible = e
		haikei.Image = image or ""
		asanoha.image.Visible = not e
		asanoha.haba(s.a * h.scale)

		local v: MakiKit.Egaku = {
			s = s,
			eigo = Moji.gengo() == "en",
			state = state,
			me = SectionKit.me(state),
			leader = yosu.leader,
			stage = stage,
			clan = SelectionRules.shownStory(state.story, stage, state.unlockedStages),
			iri = iri,
			hamidashi = hidari / h.scale + HAMIDASHI,
		}
		menOya.Visible = not kotei
		for index, frame in men do
			frame.Visible = index == dan
		end
		bubun[dan].egaku(v)
		obiWaku.Visible = dan == SentakuMaki.CHARA and not kotei
		if obiWaku.Visible then
			obi.egaku(v)
		end
		atama.egaku(v, dan, SentakuMaki.maeOf(dan, yosu) ~= nil and not kotei)
		if kotei then
			-- 理由と帰還の入口だけにする
			atama.stage.Visible = false
			local haba = KIKAN_KOTEI[h.kata]
			MakiKit.oku(kikanWaku, (h.width - haba) / 2, 0, haba, h.height)
		else
			local haba = KIKAN_HABA[h.kata]
			MakiKit.oku(kikanWaku, (h.width - haba) / 2, s.h, haba, h.height - s.h)
		end
		local midashi = atama.frame:FindFirstChild("Midashi") :: TextLabel
		midashi.Visible = not kotei

		if iri and not kotei then
			if danIma == SentakuMaki.SENJO and dan == SentakuMaki.CHARA and stage then
				danIma = dan
				tobasu(stageMen.fudaOf(stage.id), image, s)
			end
			ooiBan += 1
			local kono = ooiBan
			ooi.Visible = true
			task.delay(OOI, function()
				if kono == ooiBan then
					ooi.Visible = false
				end
			end)
		elseif tobuE.Visible then
			atama.stage.Visible = false
		end
		danIma = dan
	end

	return {
		screen = screen,
		modoru = atama.modoru,
		shutsugeki = obi.shutsugeki,
		egaku = egaku,
		kakushi = function(): boolean
			return not menOya.Visible
		end,
		saisho = function(dan: number): GuiObject?
			-- 画面を隠している間（出撃を中止した後）に選べるのは、「公開ロビーへ戻る」だけ
			if not menOya.Visible then
				return kikan.firstButton()
			end
			-- キャラクターを選んであるリーダーは、出撃の帯から
			return (if dan == SentakuMaki.CHARA then obi.saisho() else nil) or bubun[dan].saisho()
		end,
		shirase = function(text: string, seconds: number?, moto: GuiObject?)
			local s = sunpo
			if not s or text == "" then
				return
			end
			token += 1
			local ima = token
			shirase.Text = text
			shirase.TextSize = if s.pc then 26 else 17
			local takasa = if s.pc then 54 else 36
			if moto and danIma == SentakuMaki.NINKEI then
				-- 忍計の札は小さいので、決定の左に出す
				local r = SentakuMaki.obiNarabi(s).kettei
				MakiKit.oku(shirase, s.x, r.y + (r.height - takasa) / 2, math.min(r.x - s.x - 14, 560), takasa)
			elseif moto then
				local bai = scaler.Scale
				local basho = (moto.AbsolutePosition - root.AbsolutePosition) / bai
				local okisa = moto.AbsoluteSize / bai
				MakiKit.oku(shirase, basho.X, basho.Y + okisa.Y - takasa, okisa.X, takasa)
			else
				local haba = math.min(s.w - s.x * 2, if s.pc then 820 else 520)
				MakiKit.oku(shirase, (s.w - haba) / 2, s.atama, haba, takasa)
			end
			shirase.Visible = true
			if moto then
				MakiKit.furueru(moto)
			end
			task.delay(seconds or (if moto then SHIRASE_FUDA else SHIRASE_TIME), function()
				if token == ima then
					kesu()
				end
			end)
		end,
		kesu = kesu,
		onKikanKawatta = function(callback: () -> ())
			kikan.frame:GetPropertyChangedSignal("Visible"):Connect(callback)
			kikan.frame:GetAttributeChangedSignal(KikanSection.KOTEI_ATTRIBUTE):Connect(callback)
		end,
	}
end

return MakiMado
