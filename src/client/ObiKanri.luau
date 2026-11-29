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
-- - 戦闘が決着で終わった時（owari。#182 の PM判断 2026-11-29 13:10「撃破の手応えが最優先」）は、待っている知らせのうち
--   敵の将の撃破の知らせ（「狐白を撃破！」）だけを残し、決着の演出（勝敗の表示・勝利の会話）が画面を使う前に、1 件ずつ
--   短く出す（Config.luau の KaiwaObi 節の OwariUchitoriByo 秒ずつ。出ていた撃破の知らせも同じ秒数までに縮める）。
--   最初の 1 件は、出ているほかの知らせを消してその場で出す（戦闘中の台詞は SerifuController が同じ時に捨てる）。
--   その後に届く締め台詞は、撃破の知らせを出し切るまで待つ（yuzuru・matsu。台詞と知らせを同時に出さない）。
--   KetchakuController は、勝敗の表示の前に owariMatsu で出し切るのを待ち（戦闘の終わりから OwariMachiMax 秒まで）、
--   勝敗の表示・勝利の会話の最初の台詞・決着の演出を抜けた時に owariShimeru で残りを消させる（決着・リザルトの画面の上に
--   重ねない）。閉じた後に届いた撃破の知らせは出さない（次に戦闘の出撃メンバーの間へ入るまで。hairu）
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

-- 戦闘の終わりの敵の将の撃破の知らせを、知らせの並び（HikeiNoticeController）に扱わせる処理
export type Owari = {
	-- 撃破の知らせが出ているか（消えかけも）
	aru: () -> boolean,
	-- 出ている撃破の知らせを、残り byo 秒までに縮める
	chijimeru: (byo: number) -> (),
	-- 待っていた撃破の知らせを出す前に、出ているほかの知らせを消す
	akeru: () -> (),
	-- 出ている撃破の知らせを枠ごと消す（決着の演出が画面を使う）
	kesu: () -> (),
}
local owariSaki: Owari? = nil
-- 戦闘が決着で終わった時刻（os.clock）。撃破の知らせを出してよい間だけ入っている（閉じたら nil）
local owariAt: number? = nil
-- 決着の演出が画面を使い始めたか（次に戦闘の出撃メンバーの間へ入るまで、届いた撃破の知らせを出さない）
local owariSunda = false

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

local function owariAru(): boolean
	return owariSaki ~= nil and owariSaki.aru()
end

-- 戦闘の終わりの撃破の知らせが、帯を使っているか（出ている・待っている）
local function owariChu(): boolean
	return owariAt ~= nil and (ObiJun.uchitoriKazuOf(jotai) > 0 or owariAru())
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

-- 戦闘の終わりに待っている撃破の知らせの次の 1 件を出す。出ている撃破の知らせが消えてから出し、出ているほかの知らせは
-- 消す。serifuDemo なら、台詞の順番待ちの処理が動いていても出す（戦闘が終わった時と、台詞の側がゆずった時）
local function owariSusumeru(serifuDemo: boolean)
	local at = owariAt
	if not at or dashiChu or ObiJun.uchitoriKazuOf(jotai) == 0 then
		return
	end
	if owariAru() or (not serifuDemo and serifuIma()) then
		return
	end
	dashiChu = true
	for _ = 1, 16 do
		local id, suteta = ObiJun.owariToridasu(jotai, os.clock() - at)
		for _, each in suteta do
			dasuOf[each] = nil
		end
		if not id then
			break
		end
		if owariSaki then
			yobu(owariSaki.akeru)
		end
		local dasu = dasuOf[id]
		dasuOf[id] = nil
		if dasu then
			yobu(dasu)
		end
		if owariAru() then
			break
		end
	end
	dashiChu = false
	kaku()
end

-- 知らせを出す。shurui は種類、matome はまとめの鍵（同じ鍵の待っている知らせと一緒に出す。まとめなければ nil）、dasu は
-- 枠を作って出す処理。帯を使わない画面と、帯が空いていて待っている知らせが無いときは、その場で呼ぶ
function ObiKanri.shirase(shurui: ObiJun.Shurui, matome: string?, dasu: () -> ())
	-- 決着の演出が画面を使い始めた後に届いた敵の将の撃破の知らせは出さない（決着・リザルトの画面の上に重ねない）
	if owariSunda and shurui == "Uchitori" then
		ObiJun.owariKitta(jotai)
		kaku()
		return
	end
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

-- SerifuController だけが呼ぶ。次の台詞を出す前に、帯を知らせにゆずるか。yusen は次の台詞が一時退避・最終離脱・討ち取りか。
-- 知らせが出ている（今出した・先に出ていた）なら、出している台詞の帯を kakusu で隠させて true（呼んだ側は matsu で待つ）
function ObiKanri.yuzuru(yusen: boolean, kakusu: () -> ()): boolean
	if not ObiKanri.tsukau() then
		return false
	end
	if ObiKanri.shiraseAru() then
		kakusu()
		return true
	end
	-- 戦闘の終わりの撃破の知らせが待っていれば、台詞（締め台詞）より先に出す
	if owariAt and ObiJun.uchitoriKazuOf(jotai) > 0 then
		kakusu()
		owariSusumeru(true)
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
-- 捨てた）待つのをやめる。Config.luau の KaiwaObi 節の SerifuMachiMax 秒を過ぎたら、待つのをやめて台詞を出させる。
-- 戦闘の終わりの撃破の知らせが待っている間も待つ（1 件が消えてから次が出るまでの間に台詞を出さない）
function ObiKanri.matsu(tsuzukeru: () -> boolean)
	local kagiri = os.clock() + Config.KaiwaObi.SerifuMachiMax
	while (ObiKanri.shiraseAru() or owariChu()) and tsuzukeru() and os.clock() < kagiri and ObiKanri.tsukau() do
		-- 台詞の側は帯を隠して待っている。台詞の順番待ちの処理は動いたままなので、戦闘の終わりの撃破の知らせの次の 1 件は
		-- 毎コマの見張りでなくここで出す（見張りは、台詞の順番待ちが動いている間は出さない）
		owariSusumeru(true)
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

-- HikeiNoticeController だけが呼ぶ。戦闘の終わりの撃破の知らせを扱わせる処理を置く
function ObiKanri.setOwari(saki: Owari)
	owariSaki = saki
end

-- HikeiNoticeController だけが呼ぶ。戦闘の出撃メンバーの間から外れた。ketchaku は決着で外れたか（今のフェーズが決着の
-- 演出）。決着のほか（イベントシーン・帰還・待機）は、今までどおり待っている知らせをぜんぶ捨てる。決着なら、待っている
-- 敵の将の撃破の知らせだけを残して短く出し始め、出ている撃破の知らせも短くする
function ObiKanri.owari(ketchaku: boolean)
	if not ketchaku then
		ObiKanri.suteru()
		return
	end
	for _, id in ObiJun.owari(jotai) do
		dasuOf[id] = nil
	end
	owariAt = os.clock()
	owariSunda = false
	local saki = owariSaki
	if saki then
		yobu(function()
			saki.chijimeru(Config.KaiwaObi.OwariUchitoriByo)
		end)
	end
	owariSusumeru(true)
	kaku()
end

-- 戦闘の終わりの撃破の知らせを出してよい間なら、1 件を出しておく秒数（OwariUchitoriByo）。ほかは nil（ふだんの秒数）
function ObiKanri.owariByo(): number?
	return if owariAt then Config.KaiwaObi.OwariUchitoriByo else nil
end

-- 決着の演出が画面を使う（勝敗の表示・勝利の会話の最初の台詞・決着の演出を抜けた）。出ている撃破の知らせを枠ごと消し、
-- 待っている撃破の知らせを捨てて、戦闘の終わりの撃破の知らせを閉じる。開いていなければ何もしない
function ObiKanri.owariShimeru()
	if not owariAt then
		return
	end
	owariAt = nil
	owariSunda = true
	for _, id in ObiJun.owariKiru(jotai) do
		dasuOf[id] = nil
	end
	if owariSaki then
		yobu(owariSaki.kesu)
	end
	kaku()
end

-- KetchakuController だけが呼ぶ。勝敗の表示の前に、戦闘の終わりの撃破の知らせを出し切るのを待ってから閉じる
-- （ObiJun.owariMatsuOf。戦闘の終わりから OwariMachiMax 秒まで）。tsuzukeru が false を返したら（決着の演出を抜けた）
-- 待つのをやめる（閉じるのは呼んだ側の片付け）
function ObiKanri.owariMatsu(tsuzukeru: () -> boolean)
	while tsuzukeru() do
		local at = owariAt
		if not at or not ObiJun.owariMatsuOf(os.clock() - at, owariAru(), ObiJun.uchitoriKazuOf(jotai)) then
			ObiKanri.owariShimeru()
			return
		end
		task.wait()
	end
end

-- HikeiNoticeController だけが呼ぶ。戦闘の出撃メンバーの間へ入った。戦闘の終わりの撃破の知らせを閉じて、届いた撃破の
-- 知らせをまた出す
function ObiKanri.hairu()
	ObiKanri.owariShimeru()
	owariSunda = false
end

-- 毎コマ、帯が空いていれば待っている知らせの次の 1 件を出す。帯が空いた（台詞も知らせも無くなった）コマに、置かれた処理を呼ぶ。
-- 戦闘の終わりの撃破の知らせを出してよい間は、待っている撃破の知らせを先に出し、OwariMachiMax 秒を過ぎたら閉じる
RunService.Heartbeat:Connect(function()
	local at = owariAt
	if at and os.clock() - at >= Config.KaiwaObi.OwariMachiMax then
		ObiKanri.owariShimeru()
	elseif at and ObiJun.uchitoriKazuOf(jotai) > 0 then
		owariSusumeru(false)
	elseif #jotai.machi > 0 then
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
