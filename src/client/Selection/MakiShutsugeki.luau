--!strict
-- 出撃前の画面（#647）の、キャラの画面の下の帯。左に忍計のボタン、右に出撃の帯。キャラクターを選ぶまでは出さない。
--
-- - 出撃の帯は、選んだところで右から滑り込む朱の斜めの帯。押すと Remotes.Shutsugeki を送る。出撃できるかはサーバーが判定する
-- - 出撃できない間は暗くして、自分では変えられない待ちだけを書く（SentakuMaki.machiOf）。リーダーが押せばそのまま送り、サーバーの
--   拒否の理由が知らせに出る。リーダーでない人と、着いたサーバーが出撃を断っている間（ShutsugekiIdo.shutsugekiTome。#190）は、
--   送らずに拒否の文を出す
-- - 忍計のボタンには持ち込む 3 つの名前を並べる。忍計を渡せない人には「忍計なし」。押すと忍計の画面へ寄り道する
-- - 確認用に、出撃の帯の Attribute で読める。NinzuFusoku は設定人数まであと何人か（検査が無効な間は無い）、Tome は着いたサーバーが
--   出撃を断っている理由（断らない間は無い）、Dekiru は帯が明るいか

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boshu = require(ReplicatedStorage.Shared.Boshu)
local Hikei = require(ReplicatedStorage.Shared.Hikei)
local Moji = require(ReplicatedStorage.Shared.Moji)
local NinzuHyoji = require(ReplicatedStorage.Shared.NinzuHyoji)
local RejectMessage = require(ReplicatedStorage.Shared.RejectMessage)
local RemoteSchema = require(ReplicatedStorage.Shared.RemoteSchema)
local SelectionRules = require(ReplicatedStorage.Shared.SelectionRules)
local SentakuMaki = require(ReplicatedStorage.Shared.SentakuMaki)
local ShutsugekiIdo = require(ReplicatedStorage.Shared.ShutsugekiIdo)
local SoundPlayer = require(ReplicatedStorage.Shared.SoundPlayer)
local Ui = require(script.Parent.Parent.Ui)
local MakiKit = require(script.Parent.MakiKit)
local SectionKit = require(script.Parent.SectionKit)

local MakiShutsugeki = {}

local IRO = MakiKit.IRO
-- 英語の出撃の字の、日本語に対する大きさ
local EIGO = 0.8
-- 帯の左端の斜め（横のずれは高さの 0.4 倍）
local KATAMUKI = 0.4
local KAKUDO = math.deg(math.atan(KATAMUKI))
-- 縞 1 組の幅（高さに対する比）と、1 組ぶん流れる秒
local SHIMA = 0.74
local SHIMA_BYO = 1.4
-- 走る光の間（秒）と、渡り切る秒
local KIRA_AIDA = 1.6
local KIRA_BYO = 0.7
-- 右から滑り込む動き
local DERU = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- 出撃するメンバー（待機中でない人）が全員キャラクターを選んでいるか
local function allReady(state: RemoteSchema.PartyState): boolean
	for _, member in state.members do
		if not member.waiting and not member.character then
			return false
		end
	end
	return true
end

-- 着いたサーバーが、このサーバーでの出撃を断っている理由（中止の後と、到着を待っている間）。断っていなければ nil
local function tomeOf(): ("TochakuChushi" | "TochakuMachi")?
	local jotai = workspace:GetAttribute(ShutsugekiIdo.TOCHAKU_ATTRIBUTE)
	return ShutsugekiIdo.shutsugekiTome(if type(jotai) == "string" then jotai else nil, false)
end

-- 斜めの板 1 枚を、帯の中の横の範囲（帯の高さの真ん中で測る。帯の左端の斜めを 0 とする）に置く
local function okuNaname(ita: Frame, takasa: number, hidari: number, migi: number)
	local haba = math.max(migi - hidari, 0)
	local rad = math.rad(KAKUDO)
	ita.Position = UDim2.fromOffset(takasa * KATAMUKI / 2 + hidari + haba / 2, takasa / 2)
	ita.Size = UDim2.fromOffset(haba * math.cos(rad), takasa * 1.3 + haba * math.sin(rad) * 2)
end
local function naname(name: string, zIndex: number, parent: Instance): Frame
	return MakiKit.nuri({
		Name = name,
		ZIndex = zIndex,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = KAKUDO,
		Parent = parent,
	})
end

export type Obi = MakiKit.Bubun & { shutsugeki: TextButton }

-- onNinkei は忍計のボタンを押した時
function MakiShutsugeki.build(context: SectionKit.Context, naka: Frame, onNinkei: () -> ()): Obi
	local ninkei, ninkeiStroke = MakiKit.botan({
		Name = "Ninkei",
		Text = "",
		BackgroundColor3 = IRO.Fuda,
		BackgroundTransparency = 0,
		SelectionImageObject = MakiKit.fokasu(),
		Parent = naka,
	})
	ninkeiStroke.Color = IRO.Waku
	ninkeiStroke.Thickness = 2
	local ninkeiUgoki = MakiKit.ugoki(ninkei)
	local ninkeiJi = Ui.text({
		Name = "Ji",
		Font = Ui.Font.Heavy,
		TextColor3 = IRO.Kin,
		MojiKey = "Selection.Hikei.Title",
		Parent = ninkei,
	})
	local ninkeiNa = Ui.text({
		Name = "Na",
		Font = Ui.Font.Bold,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = ninkei,
	})
	ninkei.Activated:Connect(onNinkei)

	-- 押す範囲は四角のまま、斜めの板を中に切り取って見せる
	local button, stroke = MakiKit.botan({
		Name = "Shutsugeki",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Text = "",
		-- 選んでいる印は、下の Fokasu で帯の形に合わせて出す
		SelectionImageObject = MakiKit.nuri({ Name = "SelectionFrame", BackgroundTransparency = 1 }),
		Parent = naka,
	})
	stroke.Enabled = false
	local ugoku = MakiKit.nuri({
		Name = "Ugoku",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = button,
	})
	local ita = naname("Ita", 1, ugoku)
	local shima: { Frame } = {}
	local kira = naname("Kira", 3, ugoku)
	kira.BackgroundColor3 = Color3.new(1, 1, 1)
	Ui.create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = kira,
	})
	local function ji(name: string, zIndex: number, color: Color3): TextLabel
		return MakiKit.mincho({
			Name = name,
			ZIndex = zIndex,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = ugoku,
		})
	end
	local kageJi = ji("KageJi", 4, IRO.ShuKage)
	local omoteJi = ji("Ji", 5, Color3.new(1, 1, 1))
	local machi = Ui.text({
		Name = "Machi",
		ZIndex = 5,
		Font = Ui.Font.Bold,
		TextColor3 = IRO.Usu,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = ugoku,
	})
	-- 選んでいる印（上下の線と、左の斜めの線）
	local fokasu = MakiKit.nuri({
		Name = "Fokasu",
		ZIndex = 6,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = ugoku,
	})
	local fokasuUe = MakiKit.nuri({ Name = "Ue", BackgroundColor3 = Ui.Color.Focus, Parent = fokasu })
	local fokasuShita = MakiKit.nuri({ Name = "Shita", BackgroundColor3 = Ui.Color.Focus, Parent = fokasu })
	local fokasuYoko = naname("Yoko", 1, fokasu)
	fokasuYoko.BackgroundColor3 = Ui.Color.Focus

	local isLeader = false
	button.Activated:Connect(function()
		local reject = tomeOf() or (if isLeader then nil else "NotLeader" :: RemoteSchema.RejectReason)
		if reject then
			SoundPlayer.playUi("Cancel")
			context.notify(RejectMessage.of(reject))
			return
		end
		SoundPlayer.playUi("Confirm")
		context.send("Shutsugeki")
	end)
	local function miruFokasu()
		fokasu.Visible = GuiService.SelectedObject == button
	end
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(miruFokasu)

	-- 縞を流し、光を走らせる。帯が明るく出ている間だけ動かす
	local haba, takasa = 0, 0
	local dekiru = false
	local jikan = 0
	RunService.PreRender:Connect(function(dt: number)
		if not dekiru or not button.Visible or not naka.Visible then
			return
		end
		local screen = button:FindFirstAncestorOfClass("ScreenGui")
		if not screen or not screen.Enabled then
			return
		end
		jikan += dt
		local kumi = takasa * SHIMA
		local zure = (jikan / SHIMA_BYO % 1) * kumi
		for index, bo in shima do
			-- 左端の斜めから生まれて、右へ流れる
			local hidari = zure + (index - 2) * kumi
			okuNaname(bo, takasa, math.max(hidari, 0), math.max(hidari + kumi / 2, 0))
		end
		local kiraAt = (jikan % KIRA_AIDA) / KIRA_BYO
		kira.Visible = kiraAt < 1
		local kiraHaba = takasa * 1.2
		okuNaname(kira, takasa, kiraAt * (haba + kiraHaba) - kiraHaba, kiraAt * (haba + kiraHaba))
	end)

	local deteita = false
	local mae: MakiKit.Egaku? = nil
	local function egaku(v: MakiKit.Egaku)
		mae = v
		local s = v.s
		local state = v.state
		local me = v.me
		isLeader = v.leader
		local obi = SentakuMaki.obiNarabi(s)
		local dasu = me ~= nil and me.character ~= nil
		ninkei.Visible = dasu
		button.Visible = dasu

		-- 忍計のボタン
		ninkeiUgoki.oku(obi.ninkei)
		local yoko = if s.pc then 20 else 10
		local moji = if s.pc then 26 else 18
		local gyo = moji * 1.1
		local ue = (obi.ninkei.height - gyo * 2) / 2
		ninkeiJi.TextSize = moji
		MakiKit.oku(ninkeiJi, yoko, ue, obi.ninkei.width - yoko * 2, gyo)
		local na: { string } = {}
		for _, id in if me then me.hikei else {} do
			table.insert(na, Hikei.nameOf(id))
		end
		ninkeiNa.Text = if me and me.hikeiFusoku
			then Moji.get("Selection.Shutsugeki.HikeiNashi")
			else table.concat(na, if v.eigo then ", " else "・")
		MakiKit.oku(ninkeiNa, yoko, ue + gyo, obi.ninkei.width - yoko * 2, gyo)
		Ui.osameru(ninkeiNa, obi.ninkei.width - yoko * 2, moji, 11)

		-- 出撃の帯
		local reject = SelectionRules.checkShutsugeki({
			phase = state.phase,
			isLeader = isLeader,
			waiting = me ~= nil and me.waiting,
		}, state.stage, state.unlockedStages, allReady(state))
		local fusoku: number? = nil
		if state.soroi and state.jogen then
			fusoku = NinzuHyoji.fusokuOf(#state.members, state.jogen)
			if not reject and not Boshu.ninzuSorou(true, #state.members, state.jogen) then
				reject = "NinzuFusoku"
			end
		end
		local tome = tomeOf()
		dekiru = reject == nil and tome == nil
		button:SetAttribute("NinzuFusoku", fusoku)
		button:SetAttribute("Tome", tome)
		button:SetAttribute("Dekiru", dekiru)

		local r = obi.shutsugeki
		haba, takasa = r.width + v.hamidashi, r.height
		MakiKit.oku(button, r.x, r.y, haba, takasa)
		okuNaname(ita, takasa, 0, haba)
		ita.BackgroundColor3 = if dekiru then IRO.ShuAkari else IRO.Tomari
		local kazu = math.ceil(haba / (takasa * SHIMA)) + 1
		for index = #shima + 1, kazu do
			local bo = naname(`Shima{index}`, 2, ugoku)
			bo.BackgroundColor3 = IRO.ShuKurai
			shima[index] = bo
		end
		for index, bo in shima do
			bo.Visible = dekiru and index <= kazu
		end
		kira.Visible = false

		local hokaMisentaku = false
		for _, member in state.members do
			if member.userId ~= Players.LocalPlayer.UserId and not member.waiting and not member.character then
				hokaMisentaku = true
			end
		end
		local bun = SentakuMaki.machiOf({
			tome = tome,
			leader = isLeader,
			fusoku = fusoku or 0,
			hokaMisentaku = hokaMisentaku,
		})
		machi.Visible = bun ~= nil
		machi.Text = bun or ""
		machi.TextSize = if s.pc then 30 else 19
		-- 字は、画面からはみ出した分を除いた帯の真ん中に置く
		local hidari = takasa * KATAMUKI
		MakiKit.oku(machi, hidari, 0, r.width - hidari - 12, takasa)
		for index, label in { omoteJi, kageJi } do
			label.Visible = bun == nil
			label.Text = Moji.get("Selection.Shutsugeki.Button")
			label.TextSize = math.floor(s.gf * (if v.eigo then EIGO else 1))
			MakiKit.oku(label, hidari / 2, if index == 1 then 0 else 3, r.width - hidari / 2, takasa)
		end
		omoteJi.TextColor3 = if dekiru then Color3.new(1, 1, 1) else IRO.TomariMoji
		kageJi.Visible = bun == nil and dekiru

		local futosa = if s.pc then 5 else 3
		fokasuUe.Position = UDim2.fromOffset(hidari, 0)
		fokasuUe.Size = UDim2.new(1, -hidari, 0, futosa)
		fokasuShita.Position = UDim2.new(0, 0, 1, -futosa)
		fokasuShita.Size = UDim2.new(1, 0, 0, futosa)
		okuNaname(fokasuYoko, takasa, 0, futosa * 1.2)
		miruFokasu()

		if dasu and (v.iri or not deteita) then
			-- 選んだところと、画面に入ったところで滑り込ませる
			ugoku.Position = UDim2.fromScale(1, 0)
			TweenService:Create(ugoku, DERU, { Position = UDim2.new() }):Play()
			ninkeiUgoki.iri(1)
		end
		deteita = dasu
	end
	workspace:GetAttributeChangedSignal(ShutsugekiIdo.TOCHAKU_ATTRIBUTE):Connect(function()
		if mae then
			mae.iri = false
			egaku(mae)
		end
	end)

	return {
		egaku = egaku,
		shutsugeki = button,
		saisho = function(): GuiObject?
			return if button.Visible and isLeader then button else nil
		end,
	}
end

return MakiShutsugeki
