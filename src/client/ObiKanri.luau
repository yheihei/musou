--!strict
-- 足元の帯（PC の戦闘中の台詞の帯と、その場所に出す知らせ）に、今どれを出すかの取り次ぎ。#182 の PM判断 2026-11-29
-- 「帯は 1 本・1 つずつ。台詞が出ている間、知らせは待たせて台詞の後に出す。出している 1 本は切らない」。順番の決まりは
-- ReplicatedStorage.Shared.ObiJun。
--
-- - 帯を使うのは、知らせの並びを足元に積む画面（Ui.obiShiraseShita が nil でない。PC）だけ。タッチの配置と、帯にできない
--   狭い窓では、知らせを待たせずに今までどおり出す（待っている知らせも、帯を使わない配置に変わったらすぐ出す）
-- - 誰が帯を使っているかは覚えず、毎回今の様子を読む: 台詞は SerifuController が置く serifuChu（順番待ちの処理が動いて
--   いるか）、知らせは HikeiNoticeController が置く shiraseAru（見えている知らせの枠があるか。消えかけも）
-- - 知らせは shirase に「出す処理」を渡す。帯が空いていればその場で呼び、空いていなければ待たせて、空いたときに毎コマの
--   見張りが順に呼ぶ（枠は出す時に作るので、読ませる秒数は見せた時から数える）。呼んでも枠が出なかった知らせ（まとめた・
--   ゆずった）は飛ばして次を出す
-- - 台詞は、次の 1 本を出す前に yuzuru で待っている知らせを 1 件先に出すかを決めさせ、matsu で知らせが消えるまで待つ
-- - 確認用に、記録（ObiJun.kirokuOf）を HikeiNoticeController が置いた書き先（List の Attribute の ObiJun）へ書く

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local ObiJun = require(ReplicatedStorage.Shared.ObiJun)
local Ui = require(script.Parent.Ui)

local ObiKanri = {}

local jotai = ObiJun.new()
-- 待っている知らせの「出す処理」（ObiJun の番号 → 処理）
local dasuOf: { [number]: () -> () } = {}
local serifuChu: (() -> boolean)? = nil
local shiraseAru: (() -> boolean)? = nil
local kirokuSaki: ((kiroku: string) -> ())? = nil
-- 帯が空いたときに呼ぶ処理と、前のコマに帯が空いていたか
local aitaToki: { () -> () } = {}
local maeAki = true
-- 待っていた知らせの「出す処理」を呼んでいる途中か
local dashiChu = false

local function kaku()
	if kirokuSaki then
		kirokuSaki(ObiJun.kirokuOf(jotai))
	end
end

local function serifuIma(): boolean
	return serifuChu ~= nil and serifuChu()
end

-- 知らせの「出す処理」を呼ぶ。失敗しても、後の知らせと台詞を止めない
local function yobu(dasu: () -> ())
	local ok, err = pcall(dasu)
	if not ok then
		warn("ObiKanri: 知らせを出せない", err)
	end
end

-- 帯を 1 本・1 つずつで使う画面か。足元の帯を使う画面（PC）と、タッチの配置（頭上の帯。#182 の PM判断 2026-11-29 10:00
-- 「スマホ 844×390 は会話と札が縦に積まれ、札が画面の中央に来る」）。帯にできない狭い PC の窓は今までどおり
function ObiKanri.tsukau(): boolean
	return Ui.obiShiraseShita() ~= nil or Ui.touchLayout().active
end

-- 見えている知らせの枠があるか
function ObiKanri.shiraseAru(): boolean
	return shiraseAru ~= nil and shiraseAru()
end

-- SerifuController だけが呼ぶ。戦闘中の台詞の順番待ちの処理が動いているか（出している・順番を待っている）を返す処理を置く
function ObiKanri.setSerifuChu(miru: () -> boolean)
	serifuChu = miru
end

-- HikeiNoticeController だけが呼ぶ。見えている知らせの枠があるかを返す処理と、記録の書き先を置く
function ObiKanri.setShirase(miru: () -> boolean, kiroku: (kiroku: string) -> ())
	shiraseAru = miru
	kirokuSaki = kiroku
	kaku()
end

-- 帯が空いた（台詞も知らせも無くなった）ときに呼ぶ処理を足す
function ObiKanri.onAita(callback: () -> ())
	table.insert(aitaToki, callback)
end

-- 待っている知らせを、ぜんぶ今すぐ出す（帯を使わない配置に変わった）
local function zenbuDasu()
	for _ = 1, 64 do
		local narabi = ObiJun.toridasu(jotai, os.clock())
		if #narabi == 0 then
			break
		end
		for _, id in narabi do
			local dasu = dasuOf[id]
			dasuOf[id] = nil
			if dasu then
				yobu(dasu)
			end
		end
	end
	table.clear(dasuOf)
	kaku()
end

-- 待っている知らせの次の 1 件を出す。serifuDemo なら、台詞の順番待ちの処理が動いていても出す（台詞の側がゆずった）。
-- 知らせの枠が出たら true
local function susumeru(serifuDemo: boolean): boolean
	if dashiChu or #jotai.machi == 0 then
		return false
	end
	if not ObiKanri.tsukau() then
		zenbuDasu()
		return false
	end
	if ObiKanri.shiraseAru() or (not serifuDemo and serifuIma()) then
		return false
	end
	local deta = false
	dashiChu = true
	for _ = 1, 16 do
		local narabi, kigire = ObiJun.toridasu(jotai, os.clock())
		for _, id in kigire do
			dasuOf[id] = nil
		end
		if #narabi == 0 then
			break
		end
		for _, id in narabi do
			local dasu = dasuOf[id]
			dasuOf[id] = nil
			if dasu then
				yobu(dasu)
			end
		end
		-- 呼んでも枠が出なかった知らせ（まとめた・ゆずった・もう出さないと決めた）は飛ばして、次を出す
		if ObiKanri.shiraseAru() then
			deta = true
			break
		end
	end
	dashiChu = false
	kaku()
	return deta
end

-- 知らせを出す。shurui は種類、matome はまとめの鍵（同じ鍵の待っている知らせと一緒に出す。まとめなければ nil）、dasu は
-- 枠を作って出す処理。帯を使わない画面と、帯が空いていて待っている知らせが無いときは、その場で呼ぶ
function ObiKanri.shirase(shurui: ObiJun.Shurui, matome: string?, dasu: () -> ())
	if not ObiKanri.tsukau() then
		dasu()
		return
	end
	if #jotai.machi == 0 and not dashiChu and ObiJun.dasuOf(serifuIma(), ObiKanri.shiraseAru()) then
		dasu()
		return
	end
	local id, suteta = ObiJun.ireru(jotai, shurui, matome, os.clock())
	dasuOf[id] = dasu
	for _, each in suteta do
		dasuOf[each] = nil
	end
	kaku()
end

-- SerifuController だけが呼ぶ。次の台詞を出す前に、帯を知らせにゆずるか。yusen は次の台詞が最終離脱か討ち取りか。
-- 知らせが出ている（今出した・先に出ていた）なら、出している台詞の帯を kakusu で隠させて true（呼んだ側は matsu で待つ）
function ObiKanri.yuzuru(yusen: boolean, kakusu: () -> ()): boolean
	if not ObiKanri.tsukau() then
		return false
	end
	if ObiKanri.shiraseAru() then
		kakusu()
		return true
	end
	if #jotai.machi == 0 or not ObiJun.warikomuOf(jotai, os.clock(), yusen) then
		return false
	end
	kakusu()
	if susumeru(true) then
		ObiJun.warikonda(jotai)
		kaku()
		return true
	end
	return false
end

-- SerifuController だけが呼ぶ。出ている知らせが消えるまで待つ（切らない）。tsuzukeru が false を返したら（順番待ちを
-- 捨てた）待つのをやめる。Config.luau の KaiwaObi 節の SerifuMachiMax 秒を過ぎたら、待つのをやめて台詞を出させる
function ObiKanri.matsu(tsuzukeru: () -> boolean)
	local kagiri = os.clock() + Config.KaiwaObi.SerifuMachiMax
	while ObiKanri.shiraseAru() and tsuzukeru() and os.clock() < kagiri and ObiKanri.tsukau() do
		task.wait()
	end
end

-- HikeiNoticeController だけが呼ぶ。残して出す今の段の目標の枠を見せるか（ObiJun.nokoshiOf）。miseteiru は今見せているか、
-- hoka は出ているほかの知らせの数。帯を使わない画面ではいつも true（今までの決まりのまま）
function ObiKanri.nokoshiYoi(miseteiru: boolean, hoka: number): boolean
	if not ObiKanri.tsukau() then
		return true
	end
	-- 待っていた目標の指示を出している途中は、その指示が今の番（台詞の順番待ちが動いていても見せる）
	if dashiChu then
		return ObiJun.nokoshiOf(miseteiru, hoka, false, 0)
	end
	return ObiJun.nokoshiOf(miseteiru, hoka, serifuIma(), #jotai.machi)
end

-- 待っている知らせをぜんぶ捨てる（戦闘の出撃メンバーの間から外れた。古い知らせを次の場面へ持ち越さない）
function ObiKanri.suteru()
	ObiJun.suteru(jotai)
	table.clear(dasuOf)
	kaku()
end

-- 毎コマ、帯が空いていれば待っている知らせの次の 1 件を出す。帯が空いた（台詞も知らせも無くなった）コマに、置かれた処理を呼ぶ
RunService.Heartbeat:Connect(function()
	if #jotai.machi > 0 then
		susumeru(false)
	end
	local aki = not serifuIma() and not ObiKanri.shiraseAru()
	if aki and not maeAki then
		for _, callback in aitaToki do
			task.spawn(callback)
		end
	end
	maeAki = aki
end)

return ObiKanri
