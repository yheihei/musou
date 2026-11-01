--!strict
-- 上忍と首領の個体（JoninKotaiService）を骨の体（#139。KaradaService が型紙から組む体）で出すときの決まり（#143）。
-- Roblox に依存しない部分だけを置く。
--
-- - 個体の雛形は、骨の体を組み終えたキャラクター（窓口 SetKaradaDaiyaku の代役を含む）は組んだ体の写し、ほかは R15 の仮の見た目。
--   雛形を使い回す鍵（templateKeyOf）は軍とキャラクター ID に、骨の体なら組んだ体の型紙の ID を足す（代役を替えるか外したら、
--   次に出す個体から別の雛形になる）
-- - NPC の体では Animate（LocalScript）が動かないので、骨の体の個体の待機と移動はサーバーが流す（idoOf）。R15 の仮の見た目の
--   個体は今までどおり流さない（待機の姿のまま）。骨の体は流さないと型紙の姿（腕を広げた形）のまま立つ
-- - 骨の体はモデルの縮尺で Humanoid の歩きの加速と減速が弱まる（KaradaIdo）ので、個体の水平の速さも寄せる（yoseSakiOf）

local Motions = require("./Motions")

local JoninKarada = {}

-- 軍 gun のキャラクター characterId の個体の雛形を使い回す鍵。R15 の仮の見た目は「Tekigun/ShikenJonin1」、骨の体は組んだ体の
-- 型紙の ID karada を足した「Tekigun/ShikenJonin1:Jin」
function JoninKarada.templateKeyOf(gun: string, characterId: string, karada: string?): string
	local key = `{gun}/{characterId}`
	return if karada then `{key}:{karada}` else key
end

-- 骨の体の個体に流す待機と移動のモーション（Motions.LocomotionAnimations の項目。"Idle" か "Run"）。current は今流している項目、
-- kind は攻撃を受けた反応の種類（Combat/Hanno の Kind。反応の外なら nil）、alive は倒れていないか、speed は体の水平の速さ、
-- stillFor は止まってからの秒数。反応の外の生きた体は、下忍の個体と同じく速さで選ぶ（Motions.geninLocomotionOf）。
-- 骨の体の上忍と首領には被弾の反応とダウンのモーションが無い（刀セットの骨の体の ID は 0）ので、反応の最中と倒れた体は、
-- 流すのをやめて型紙の姿にせず、待機のまま寝かせる
function JoninKarada.idoOf(
	current: string?,
	kind: string?,
	alive: boolean,
	speed: number,
	stillFor: number,
	threshold: number,
	delay: number
): string
	if not alive or kind ~= nil then
		return "Idle"
	end
	return Motions.geninLocomotionOf(current, speed, stillFor, threshold, delay)
end

-- 骨の体の個体の水平の速さを寄せる先（KaradaIdo.yose に渡す目標の速さ）。寄せないなら nil（Humanoid に任せる）。
-- mx, mz は Humanoid.MoveDirection の水平の成分、walkSpeed は歩く速さ、tomaru は動かない間か（型の最中か反応の最中）、
-- nokori は歩いて向かう先（Humanoid.WalkToPoint。MoveTo が書き、Hanno.stopWalking は今の位置にする）までの水平の距離、
-- tochaku は着いたとみなす距離。動かない間と、向かう先に着いた体は 0 へ寄せ（止まるときに滑らない）、MoveDirection があれば
-- その向きの歩く速さへ寄せる。MoveDirection が無くて向かう先が遠ければ寄せない（MoveTo で歩く NPC の MoveDirection が
-- 書かれていなくても、歩きを止めない）
function JoninKarada.yoseSakiOf(
	mx: number,
	mz: number,
	walkSpeed: number,
	tomaru: boolean,
	nokori: number,
	tochaku: number
): (number?, number?)
	if tomaru then
		return 0, 0
	end
	if mx * mx + mz * mz > 1e-6 then
		return mx * walkSpeed, mz * walkSpeed
	end
	if nokori <= tochaku then
		return 0, 0
	end
	return nil, nil
end

return JoninKarada
