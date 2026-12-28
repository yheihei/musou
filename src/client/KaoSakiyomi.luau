--!strict
-- 会話の顔と立ち絵の先読み（#527）。初めて出す画像は、出すように言ってから描かれるまで約 0.8〜1.0 秒かかる（2026-12-12 の
-- 実測。読んだ後は約 0.05 秒）ので、話す前に読んでおく。全部の画面（会話窓・戦闘中の台詞・イベントシーン）の共通の口。
-- - ステージが決まった時（ロビーで選んだ時と出撃した時）に、そのステージの話者（Washa.ofStage）と組の操作キャラクターを読む
-- - イベントシーンを流す時に、そのシーンと続けて流すシーンの話者を読む（EventSceneController が yomuWasha を呼ぶ）
-- - 読み終えていない画像の顔の枠は、黒い地を見せない（ji）。台詞は待たせない
-- - 出撃しているステージの将の顔は、読んだ後も 1 ピクセルで描き続ける（motsu）。読んで描くのをやめた画像は、
--   戦闘中に出し直すと、討ち取りのカットイン（UchitoriEnshutsu）の頭の約 0.3 秒、顔の枠が空になることがある（2026-12-29 の
--   甲賀2 の実測。描き続けた顔は頭から出た）

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bgm = require(ReplicatedStorage.Shared.Bgm)
local KaoGraphic = require(ReplicatedStorage.Shared.KaoGraphic)
local PartyClient = require(script.Parent.PartyClient)
local Ui = require(script.Parent.Ui)
local UchitoriMiseba = require(ReplicatedStorage.Shared.UchitoriMiseba)
local Washa = require(ReplicatedStorage.Shared.Washa)

local KaoSakiyomi = {}

-- 読んだ画像を 1 回描く時の透け具合（1 だと描かれず、読みにも行かない）と、描けるのを待つ上限（秒）
local EGAKU_TOMEI = 0.99
local EGAKU_MACHI = 10
local okiba: ScreenGui? = nil

-- 画像ごとの読み込みの様子。失敗した画像は消して、次に要る時に読み直す
local yosu: { [string]: "Yomichu" | "Yonda" } = {}
-- 画像 → 読み終えたら地を見せる枠と、見せる時の透け具合
local machi: { [string]: { [ImageLabel]: number } } = {}
-- 描き続けている画像 → その絵
local motteru: { [string]: ImageLabel } = {}

local function owatta(image: string, yonda: boolean)
	yosu[image] = if yonda then "Yonda" else nil
	local waku = machi[image]
	machi[image] = nil
	if not yonda or not waku then
		return
	end
	for label, tomei in waku do
		-- 待っている間に別の話者へ替わった枠は触らない
		if label.Image == image then
			label.BackgroundTransparency = tomei
		end
	end
end

-- 画像を 1 ピクセルで描いて、実際に出せるようになるまで待つための置き場。PreloadAsync が Success を返した後も、描き始めてから
-- 0.3〜0.5 秒かかる画像が混じる（2026-12-12 の実測。10 枚に 1 枚ほど）ので、読んだ画像はここで 1 回描いておく
local function getOkiba(): ScreenGui
	local gui = okiba
	if not gui then
		local atarashii = Ui.screenGui("KaoSakiyomi", 0)
		okiba = atarashii
		return atarashii
	end
	return gui
end

-- 画像 image を、見えない濃さの 1 ピクセルで描く絵（親は付けない）
local function chiisaiE(image: string): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Image = image
	label.BackgroundTransparency = 1
	label.ImageTransparency = EGAKU_TOMEI
	label.Size = UDim2.fromOffset(1, 1)
	return label
end

-- 将 ids の討ち取りの顔だけを描き続ける。前に描いていたほかの顔はやめる
local function motsu(ids: { string })
	local iru: { [string]: boolean } = {}
	for _, id in ids do
		local image = UchitoriMiseba.kaoOf(id)
		if image then
			iru[image] = true
			if not motteru[image] then
				local label = chiisaiE(image)
				label.Parent = getOkiba()
				motteru[image] = label
			end
		end
	end
	for image, label in motteru do
		if not iru[image] then
			motteru[image] = nil
			label:Destroy()
		end
	end
end

local function yomu(images: { string })
	local labels: { [string]: ImageLabel } = {}
	local list: { Instance } = {}
	for _, image in images do
		if not yosu[image] then
			yosu[image] = "Yomichu"
			local label = chiisaiE(image)
			labels[image] = label
			table.insert(list, label)
		end
	end
	if #list == 0 then
		return
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
		local gui = getOkiba()
		for _, label in labels do
			label.Parent = gui
		end
		local kigen = os.clock() + EGAKU_MACHI
		while next(labels) do
			for image, label in labels do
				local dekita = label.IsLoaded
				if dekita or os.clock() > kigen then
					labels[image] = nil
					label:Destroy()
					owatta(image, dekita)
				end
			end
			RunService.Heartbeat:Wait()
		end
	end)
end

-- 人物 ids の顔と立ち絵を読み始める（待たない）。登録の無い人物は何もしない
function KaoSakiyomi.yomuWasha(ids: { string })
	local images = {}
	for _, id in ids do
		for _, image in KaoGraphic.zenbuOf(id) do
			table.insert(images, image)
		end
	end
	yomu(images)
end

-- 顔の枠 label の地の透け具合を tomei にする。今の画像を読み終えていなければ、読み終えるまで地を透かす（黒い四角を見せない）
function KaoSakiyomi.ji(label: ImageLabel, tomei: number)
	local image = label.Image
	if image == "" or yosu[image] == "Yonda" then
		label.BackgroundTransparency = tomei
		return
	end
	label.BackgroundTransparency = 1
	local waku = machi[image] or {}
	waku[label] = tomei
	machi[image] = waku
	yomu({ image })
end

function KaoSakiyomi.start()
	local function refresh()
		local state = PartyClient.get()
		local shutsugeki = workspace:GetAttribute(Bgm.STAGE_ATTRIBUTE)
		local ids =
			Washa.ofStage(if type(shutsugeki) == "string" then shutsugeki elseif state then state.stage else nil)
		motsu(if type(shutsugeki) == "string" then Washa.shoOf(shutsugeki) else {})
		for _, member in if state then state.members else {} do
			if member.character then
				table.insert(ids, member.character)
			end
		end
		KaoSakiyomi.yomuWasha(ids)
	end
	PartyClient.changed:Connect(refresh)
	workspace:GetAttributeChangedSignal(Bgm.STAGE_ATTRIBUTE):Connect(refresh)
	refresh()
end

return KaoSakiyomi
