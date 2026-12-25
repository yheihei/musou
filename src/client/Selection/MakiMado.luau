--!strict
-- 出撃前の画面（巻物。#603）の、全体の窓。左から「人数・戦場・キャラ・忍計・出撃」の面が並ぶ巻物と、下の帯。
-- 人数の面は、募集の組のリーダーにだけ出す（#604）。
-- 幕で画面を覆い、選んだ戦の絵を薄く敷く。中身は安全な範囲（Roblox のトップバーとノッチを除いた範囲）に、基準の大きさで組んだ
-- 配置を 1 つの倍率（UIScale）で拡大・縮小して置く。配置と段の進み方の計算は SentakuMaki。
--
-- - 「公開ロビーへ戻る」（KikanSection。戦闘のサーバーのロビーに残った人にだけ出る）は、下の帯の決定の左に出し、席を左へ寄せる。
--   着いたサーバーが出撃を中止した後（欄の Attribute の Kotei）は、巻物と決定を隠して真ん中に常設する（#190）
-- - 確認用に、根（Maki）の Attribute で読める。Kata は配置の型、Bairitsu は倍率、Dan は今の段、Todoku は着いたいちばん先の段

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Moji = require(ReplicatedStorage.Shared.Moji)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local Stages = require(ReplicatedStorage.Shared.Stages)
local Ui = require(script.Parent.Parent.Ui)
local KikanSection = require(script.Parent.KikanSection)
local MakiChara = require(script.Parent.MakiChara)
local MakiKit = require(script.Parent.MakiKit)
local MakiNinkei = require(script.Parent.MakiNinkei)
local MakiNinzu = require(script.Parent.MakiNinzu)
local MakiObi = require(script.Parent.MakiObi)
local MakiShutsugeki = require(script.Parent.MakiShutsugeki)
local MakiStage = require(script.Parent.MakiStage)
local SectionKit = require(script.Parent.SectionKit)
local StageEyecatch = require(script.Parent.StageEyecatch)

local MakiMado = {}

-- 敷く戦の絵の透け具合
local HAIKEI = 0.8
-- 「公開ロビーへ戻る」の幅（帯の中と、真ん中に常設する時。大きい画面と小さい画面）
local KIKAN_HABA = { Pc = 300, Tab = 230 }
local KIKAN_KOTEI = { Pc = 480, Tab = 420 }

export type Mado = {
	screen: ScreenGui,
	modoru: TextButton,
	kettei: TextButton,
	-- 届いた選択と段を描く。ugoku は段が移ったところか
	egaku: (state: RemoteSchema.PartyState, dan: SentakuMaki.Dan, ugoku: boolean) -> (),
	-- 巻物を隠しているか（出撃を中止した後）。段が見えないので、段は動かさない
	kakushi: () -> boolean,
	-- 段 dan で、ゲームパッドが最初に選ぶボタン
	saisho: (dan: number) -> GuiObject?,
	-- 段 dan で選んだ札から決定へ、フォーカスの枠を飛ばして見せる
	nerau: (dan: number) -> (),
	shirase: (text: string, seconds: number?) -> (),
	kesu: () -> (),
	-- 「公開ロビーへ戻る」の様子が変わった時に呼ぶ関数を入れる
	onKikanKawatta: (callback: () -> ()) -> (),
}

-- 届いた選択から、段の進み方を決める様子を作る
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

-- onMen は畳んだ面を押した時（面の番号）
function MakiMado.build(context: SectionKit.Context, onMen: (number) -> ()): Mado
	local haikei: ImageLabel = Ui.create("ImageLabel", {
		Name = "Haikei",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ImageTransparency = HAIKEI,
		ScaleType = Enum.ScaleType.Crop,
	})
	-- 幕。後ろのロビーと HUD を隠し、クリックとタッチを後ろへ通さない
	local maku: TextButton = Ui.create("TextButton", {
		Name = "Maku",
		AutoButtonColor = false,
		BackgroundColor3 = MakiKit.IRO.Ji,
		BorderSizePixel = 0,
		Selectable = false,
		Text = "",
	}, { haikei })

	local kikan = KikanSection.build(context)
	local kikanWaku = MakiKit.nuri({
		Name = "KikanWaku",
		ZIndex = 4,
		BackgroundTransparency = 1,
	}, { kikan.frame })
	kikan.frame.AnchorPoint = Vector2.new(0, 0.5)
	kikan.frame.Position = UDim2.fromScale(0, 0.5)
	local men: { MakiKit.Men } = {}
	for index, item in
		{
			{ "Ninzu", "Selection.Maki.Ninzu" },
			{ "Senjo", "Selection.Maki.Senjo" },
			{ "Chara", "Selection.Maki.Chara" },
			{ "Ninkei", "Selection.Hikei.Title" },
			{ "Shutsugeki", "Selection.Shutsugeki.Button" },
		}
	do
		men[index] = MakiKit.men(item[1], item[2], function()
			onMen(index)
		end)
	end
	local bubun = {
		MakiNinzu.build(context, men[SentakuMaki.NINZU].naka),
		MakiStage.build(context, men[SentakuMaki.SENJO].naka),
		MakiChara.build(context, men[SentakuMaki.CHARA].naka),
		MakiNinkei.build(context, men[SentakuMaki.NINKEI].naka),
		MakiShutsugeki.build(context, men[SentakuMaki.SHUTSUGEKI].naka),
	}
	local makimono = MakiKit.nuri({ Name = "Men", ZIndex = 2, BackgroundTransparency = 1 })
	for _, item in men do
		item.soto.Parent = makimono
	end
	local obi = MakiObi.build()
	local scaler: UIScale = Ui.create("UIScale", { Name = "Bairitsu" })
	local root = MakiKit.nuri({ Name = "Maki", BackgroundTransparency = 1 }, { scaler, makimono, obi.frame, kikanWaku })
	local screen = Ui.screenGui("Selection", Ui.Layer.Selection, { maku, root })
	-- 中身は安全な範囲に置き、幕は画面の外まで広げて全体を覆う
	Ui.useSafeArea(screen, maku, true)
	screen.Enabled = false

	local function egaku(state: RemoteSchema.PartyState, dan: SentakuMaki.Dan, ugoku: boolean)
		local size = Ui.safeAreaSize()
		local h = SentakuMaki.haichiOf(size.X, size.Y, Ui.isTouchInput())
		local yosu = MakiMado.yosuOf(state)
		local s = SentakuMaki.sunpoOf(h, yosu.ninzu)
		scaler.Scale = h.scale
		root.Size = UDim2.fromOffset(h.width, h.height)
		root.Position = UDim2.fromOffset(
			math.floor((size.X - h.width * h.scale) / 2),
			math.floor((size.Y - h.height * h.scale) / 2)
		)
		root:SetAttribute("Kata", h.kata)
		root:SetAttribute("Bairitsu", h.scale)
		root:SetAttribute("Dan", dan.ima)
		root:SetAttribute("Todoku", dan.todoku)

		local stage = if state.stage then Stages.get(state.stage) else nil
		haikei.Image = StageEyecatch.imageOf(if stage then stage.eyecatch else nil) or ""
		kikan.update(state)
		local kotei = kikan.frame:GetAttribute(KikanSection.KOTEI_ATTRIBUTE) == true

		local shutsugeki = dan.ima == SentakuMaki.SHUTSUGEKI
		makimono.Visible = not kotei
		MakiKit.oku(makimono, s.x, s.y, s.w, s.h)
		local rects = SentakuMaki.menOf(s, dan.ima)
		local kihon: MakiKit.Egaku = {
			s = s,
			eigo = Moji.gengo() == "en",
			state = state,
			me = SectionKit.me(state),
			leader = yosu.leader,
			stage = stage,
			clan = SelectionRules.shownStory(state.story, stage, state.unlockedStages),
			mitame = "Maki",
			width = s.w,
			ugoku = ugoku,
		}
		for index, item in men do
			local v = table.clone(kihon)
			v.width = rects[index].width
			v.mitame = if shutsugeki
				then "Narabu"
				elseif index == dan.ima then "Hiraku"
				elseif index < SentakuMaki.SHUTSUGEKI and index <= dan.todoku then "Tatamu"
				else "Maki"
			bubun[index].egaku(v)
			item.egaku(v, rects[index], SentakuMaki.hirakeruKa(dan, index, yosu))
		end
		men[SentakuMaki.NINZU].soto.Visible = yosu.ninzu
		-- 出撃の段の出撃の面は、面そのものがボタン。題の札と畳んだ面を押す所は出さない
		if shutsugeki then
			men[SentakuMaki.SHUTSUGEKI].osu.Visible = false
		end
		local fuda = men[SentakuMaki.SHUTSUGEKI].soto:FindFirstChild("Fuda") :: Frame
		fuda.Visible = not shutsugeki

		MakiKit.oku(obi.frame, s.x, s.fy, s.w, s.fh)
		local kikanHaba = if kikan.frame.Visible and not kotei then KIKAN_HABA[h.kata] else 0
		obi.egaku(kihon, {
			modoreru = SentakuMaki.maeOf(dan, yosu) ~= nil and not kotei,
			ketteiDasu = not shutsugeki and not kotei,
			susumeru = SentakuMaki.tsugiOf(dan, yosu) ~= nil,
			-- 人数の面を開いている間は、同じ席を面の中に出している
			sekiDasu = not kotei and dan.ima ~= SentakuMaki.NINZU,
			kikan = kikanHaba,
		})
		if kotei then
			local haba = KIKAN_KOTEI[h.kata]
			MakiKit.oku(kikanWaku, (h.width - haba) / 2, 0, haba, s.fy)
		else
			local migi = s.x + s.w - (if shutsugeki then 0 else s.gow + 16)
			MakiKit.oku(kikanWaku, migi - kikanHaba, s.fy, kikanHaba, s.fh)
		end
	end

	return {
		screen = screen,
		modoru = obi.modoru,
		kettei = obi.kettei,
		egaku = egaku,
		kakushi = function(): boolean
			return not makimono.Visible
		end,
		saisho = function(dan: number): GuiObject?
			-- 巻物を隠している間（出撃を中止した後）に選べるのは、「公開ロビーへ戻る」だけ
			if not makimono.Visible then
				return kikan.firstButton()
			end
			-- 選べる札が無い段では決定
			local botan = bubun[dan].saisho()
			if botan and botan.Selectable then
				return botan
			end
			return if obi.kettei.Visible and obi.kettei.Selectable then obi.kettei else nil
		end,
		nerau = function(dan: number)
			obi.nerau(bubun[dan].saisho())
		end,
		shirase = obi.shirase,
		kesu = obi.kesu,
		onKikanKawatta = function(callback: () -> ())
			kikan.frame:GetPropertyChangedSignal("Visible"):Connect(callback)
			kikan.frame:GetAttributeChangedSignal(KikanSection.KOTEI_ATTRIBUTE):Connect(callback)
		end,
	}
end

return MakiMado
