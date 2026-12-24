--!strict
-- 斬る・蹴る技の手足の軌跡（#49 の PM判断 2026-10-30 15:45 の4「斬撃/蹴りは動きの方向を短い軌跡で」）。
-- 判定に見た目 Kiseki（Config.luau）が付いた技で、どの手足に軌跡を引くか（武器種・行動・段ごと）と、軌跡を出す間
-- （行動の開始からの秒。サーバーの時間軸）を決める。引くのはクライアントの KisekiController で、判定と命中は変えない。
-- 軌跡に添える手足の先の光と振り抜きの弧は Furinuki.luau。Roblox の API は使わない
--
-- - 出す間は、見た目 Kiseki の判定のうち一番早い判定の MAE 秒前（行動の開始より前にはしない）から、持続（Active）の終わりと
--   最後の判定の ATO 秒後の遅い方まで（行動の終わりは越えない）。判定の後も振り抜く手足は速く動くので（刃の1段目の右手は
--   判定の 0.07 秒後まで判定の時の 3/4 ほどの速さ）、行動を知るのが遅れたクライアント（Studio でも3段目を知ったのは判定の
--   約 0.04 秒後。docs/jin-kogeki.md の記録から換算）にも振り抜く向きを見せる。攻撃の速さで伸び縮みさせたタイムライン
--   （KogekiYotei）で求め、MAE と ATO も同じ倍率で伸び縮みさせる
-- - 手足は技の名前の動き（斬る手・蹴る足）と、刃のクリップ（~/musou-work/characters/jin/motions）の判定の前後の手足の先の
--   速さから選んだ（2026-10-30。1・2段目は右手、4段目と C2 は左足、C1 は右足、宙返りの6段目は両手、跳んで蹴る C3 は両足）
-- - 軌跡の帯は、手足の先の区間（肘から手首、膝から足首）の uchiWariai から sotoWariai の割合の間に張る（0 が肘・膝、
--   1 が手首・足首。1 を超えると手首・足首より先）。関節は R15 の体では前腕・すねの部品の関節の Attachment
--   （<関節>RigAttachment）、骨の体では関節の骨（Karada.JOINTS）
-- - 軌跡を引くのは、その体がその技で手足を動かすモーションを流すときだけ（ugokuOf）。流さない体（今は R15 の体の手裏剣セットで、
--   攻撃のモーションの ID がどれも 0。酉花と、骨の体を読めなかった刃）は手足が止まったままで、軌跡では技が見えないので、
--   クライアントは引かず、サーバーが判定の形の仮の板（Combat/Vfx.shape）を出す（#49 の PM判断 2026-10-30 17:45 の1。
--   1d8f4a1 で仮の板を止めたのが R15 の体にも及び、空振りがほぼ見えなくなっていた）。モーションが入れば自動で軌跡に替わる
-- - ガードカウンター（行動 GuardCounter。#56 の PM判断 2026-10-31 09:24）も判定に Kiseki が付き、表では段 GuardCounter.STEP で
--   引く。どの武器種も手足を置く
-- - 刀セットと斬馬刀セット（#141）は右手で斬るので、どの技も右手に引く。武器の刃が長くても軌跡は手元に短く引き、判定の届く所は
--   弧で見せる

local ActionState = require("./ActionState")
local Characters = require("./Characters")
local Config = require("./Config")
local GuardCounter = require("./GuardCounter")
local Karada = require("./Karada")
local KogekiYotei = require("./KogekiYotei")
local Motions = require("./Motions")
local Ugoki = require("./Ugoki")

local Kiseki = {}

-- 軌跡を引く判定の見た目（Config.luau の判定の Mitame）
Kiseki.MITAME = "Kiseki" :: Config.Mitame
-- 一番早い判定の何秒前から、最後の判定の何秒後まで出すか（攻撃の速さ 1 のとき）
Kiseki.MAE = 0.06
Kiseki.ATO = 0.12

export type Teashi = "RightHand" | "LeftHand" | "RightFoot" | "LeftFoot"

-- 手足の先の区間。part は R15 の体の前腕・すねの部品の名前、uchi と soto は体の側と先の関節（R15 の関節の名前。
-- HumanoidRigDescription のプロパティの名前と同じ）。uchiWariai と sotoWariai は帯を張る区間の割合
export type Kansetsu = {
	part: string,
	uchi: string,
	soto: string,
	uchiWariai: number,
	sotoWariai: number,
}

-- 軌跡を出す間（行動の開始からの秒）
export type Mado = {
	from: number,
	to: number,
}

-- 今の行動で軌跡を引く手足と、出す間
export type Yotei = {
	teashi: { Teashi },
	mado: Mado,
}

-- 手は前腕の半ばから拳の先まで、足はすねの下の半分から足首の少し先まで
Kiseki.KANSETSU = {
	RightHand = {
		part = "RightLowerArm",
		uchi = "RightElbow",
		soto = "RightWrist",
		uchiWariai = 0.55,
		sotoWariai = 1.3,
	},
	LeftHand = { part = "LeftLowerArm", uchi = "LeftElbow", soto = "LeftWrist", uchiWariai = 0.55, sotoWariai = 1.3 },
	RightFoot = { part = "RightLowerLeg", uchi = "RightKnee", soto = "RightAnkle", uchiWariai = 0.6, sotoWariai = 1.15 },
	LeftFoot = { part = "LeftLowerLeg", uchi = "LeftKnee", soto = "LeftAnkle", uchiWariai = 0.6, sotoWariai = 1.15 },
} :: { [Teashi]: Kansetsu }

-- 武器種・行動・段ごとの、軌跡を引く手足。ここに無い技には引かない（判定に Kiseki が付いた技と同じ並び。spec で確かめる）
Kiseki.TEASHI = {
	Shuriken = {
		Attack = {
			[1] = { "RightHand" }, -- 斬り払い
			[2] = { "RightHand" }, -- 斬り返し
			[4] = { "LeftFoot" }, -- 回し蹴り
			[6] = { "RightHand", "LeftHand" }, -- 宙返りして周りを斬る
		},
		ChargeKogeki = {
			[1] = { "RightFoot" }, -- 踏み込んで蹴り飛ばす
			[2] = { "LeftFoot" }, -- 蹴り上げる
			[3] = { "RightFoot", "LeftFoot" }, -- 蹴り上げてから跳んで追い打ち
		},
		GuardCounter = {
			[1] = { "RightHand" }, -- 受けた構えから右の拳を前へ突き出す
		},
	},
	-- 酉花（#141）。Motions.luau の Doku の手足
	Doku = {
		Attack = {
			[1] = { "RightHand" }, -- 踏み込んで突く
			[2] = { "RightHand" }, -- 腕を払って撒く
			[4] = { "RightHand" }, -- 上がりながら返す
			[6] = { "RightHand" }, -- 回りながら大きく払う
		},
		ChargeKogeki = {
			[1] = { "LeftFoot" }, -- 踏み込んで回し蹴り
			[2] = { "LeftFoot" }, -- 跳び上がって蹴り上げる
			[3] = { "RightHand", "LeftHand" }, -- 跳んで回って周りを払う
		},
		GuardCounter = {
			[1] = { "RightHand" }, -- 受けた構えから右の拳を前へ突き出す
		},
	},
	-- 巻物（#596）。技の見た目は WazaEgaku の描き手が描くので、手足の軌跡は返しだけ
	Makimono = {
		GuardCounter = {
			[1] = { "RightHand" }, -- 右から前へ払って返す
		},
	},
	-- 護符（#597）・絵筆（#600）。巻物と同じく、手の軌跡は返しだけ
	Gofu = {
		GuardCounter = {
			[1] = { "RightHand" }, -- 右から前へ払って返す
		},
	},
	Efude = {
		GuardCounter = {
			[1] = { "RightHand" }, -- 右から前へ払って返す
		},
	},
	-- 太極拳（#601）。掌の風と相棒は WazaMitame 節で描くので、軌跡は返しだけ
	Taikyoku = {
		GuardCounter = {
			[1] = { "RightHand" }, -- 右から前へ払って返す
		},
	},
	Katana = {
		Attack = {
			[1] = { "RightHand" }, -- 正面打ち
			[2] = { "RightHand" }, -- 袈裟斬り
			[3] = { "RightHand" }, -- 胴
			[4] = { "RightHand" }, -- 諸手突き
			[5] = { "RightHand" }, -- 回転斬り
			[6] = { "RightHand" }, -- 唐竹割り
		},
		ChargeKogeki = {
			[1] = { "RightHand" }, -- 脇構えに溜めて一文字に斬る
			[2] = { "RightHand" }, -- 下段から斬り上げる
			[3] = { "RightHand" }, -- 斬り上げてから、右袈裟、左袈裟、面
			[4] = { "RightHand" }, -- 回転斬り
			[5] = { "RightHand" }, -- 乱れ斬りの後に斬り払う
			[6] = { "RightHand" }, -- 大上段から斬り下ろす（衝撃波の球は地面の輪）
		},
		GuardCounter = {
			[1] = { "RightHand" }, -- 受けた構えから1段目の斬り
		},
	},
	Zanbato = {
		Attack = {
			[1] = { "RightHand" }, -- 低く大きく払う
			[2] = { "RightHand" }, -- 低く払い返す
			[3] = { "RightHand" }, -- 地面へ叩きつける
			[4] = { "RightHand" }, -- 右上へ払い上げる
			[5] = { "RightHand" }, -- 低く回って薙ぐ
			[6] = { "RightHand" }, -- 跳んで叩き下ろす
		},
		ChargeKogeki = {
			[1] = { "RightHand" }, -- 振りかぶって低く払い飛ばす
			[2] = { "RightHand" }, -- 振り上げて打ち上げる
			[3] = { "RightHand" }, -- 払って打ち上げ、跳んで追い打ち
			[4] = { "RightHand" }, -- 回って周りを吹き飛ばす
			[5] = { "RightHand" }, -- 重い連撃の後に払い飛ばす
			[6] = { "RightHand" }, -- 地面へ叩きつける（衝撃の球は地面の輪）
		},
		GuardCounter = {
			[1] = { "RightHand" }, -- 受けた構えから払い下ろす
		},
	},
} :: { [string]: { [string]: { [number]: { Teashi } } } }

-- R15 の体で、関節 joint の位置にある Attachment の名前（前腕・すねの部品の中）
function Kiseki.r15AttachmentOf(joint: string): string
	return `{joint}RigAttachment`
end

-- 骨の体で、関節 joint の位置にある骨の名前。無ければ nil
function Kiseki.boneOf(joint: string): string?
	return Karada.JOINTS[joint]
end

-- 武器種 bukishu の行動 action（段 step）で軌跡を引く手足。引かない技なら nil（ガードカウンターは段 GuardCounter.STEP で引く）
function Kiseki.teashiOf(bukishu: string?, action: string, step: number?): { Teashi }?
	local set = Kiseki.TEASHI[bukishu or "Shuriken"]
	local list = set and set[action]
	local dan = GuardCounter.stepOf(action, step)
	if not list or type(dan) ~= "number" then
		return nil
	end
	return list[dan]
end

-- 体 body のキャラクター characterId が、行動 action（段 step）で手足を動かすモーションを流すか。窓口の SetMotion の差し替え
-- tests を含め、MotionController と同じ選び方（骨の動きの表 Ugoki.actionClipOf か Motions.chooseAction）で流すものがあれば true。false の体には軌跡を引かず、
-- サーバーが仮の板を出す（サーバーの CombatService とクライアントの KisekiController が同じ値で決め、二重に出さない）。
-- 軌跡を引く手足が表 TEASHI に無い技は、モーションがあってもクライアントが何も描かないので false にして仮の板を出す
-- （2026-10-31 の読み直し。表に無い技で、板も軌跡も出なくなっていた）
function Kiseki.ugokuOf(
	tests: { [string]: Motions.MotionTest }?,
	characterId: string,
	action: string,
	step: number?,
	body: Motions.Body
): boolean
	local character = Characters.get(characterId)
	if not character or not Kiseki.teashiOf(character.bukishu, action, step) then
		return false
	end
	if body == "Bone" and Ugoki.actionClipOf(characterId, action, step) then
		return true
	end
	local content = Motions.chooseAction(tests, characterId, action, step, body)
	return content ~= nil
end

-- 伸び縮みさせたタイムライン timeline で、見た目 Kiseki の判定の軌跡を出す間。base は伸び縮みさせる前のタイムライン
-- （MAE と ATO を同じ倍率で伸び縮みさせる）。見た目 Kiseki の判定が無ければ nil
function Kiseki.madoOf(timeline: ActionState.Timeline, base: ActionState.Timeline): Mado?
	local first: number?, last: number? = nil, nil
	for _, scheduled in ActionState.hits(timeline) do
		if scheduled.hit.Mitame == Kiseki.MITAME then
			first = first or scheduled.at
			last = scheduled.at
		end
	end
	if not first or not last then
		return nil
	end
	local duration = ActionState.duration(timeline)
	local baseDuration = ActionState.duration(base)
	local ratio = if baseDuration > 0 then duration / baseDuration else 1
	return {
		from = math.max(first - Kiseki.MAE * ratio, 0),
		to = math.min(math.max(timeline.Startup + timeline.Active, last + Kiseki.ATO * ratio), duration),
	}
end

-- キャラクター characterId の今の行動（Attribute の Action・ActionStep・ActionDuration）で軌跡を引く手足と、出す間。
-- 引かない技なら nil
function Kiseki.of(characterId: string, action: string, step: number?, duration: number?): Yotei?
	local character = Characters.get(characterId)
	if not character then
		return nil
	end
	local teashi = Kiseki.teashiOf(character.bukishu, action, step)
	local base = KogekiYotei.timelineOf(characterId, action, step, duration)
	if not teashi or not base then
		return nil
	end
	local mado = Kiseki.madoOf(KogekiYotei.scaledOf(base, duration), base)
	if not mado then
		return nil
	end
	return { teashi = teashi, mado = mado }
end

-- 体の側の関節 uchi と先の関節 soto の位置から、軌跡の帯の両端（体の側、先）を返す
function Kiseki.hashiOf(uchi: vector, soto: vector, kansetsu: Kansetsu): (vector, vector)
	local along = soto - uchi
	return uchi + along * kansetsu.uchiWariai, uchi + along * kansetsu.sotoWariai
end

return Kiseki
