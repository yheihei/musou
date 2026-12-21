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
-- - 試験の上忍と首領は型紙が無いので、人選が決まるまでの仮の体として軍の下忍の型紙を借り（kariKaradaOf）、群れに紛れないよう
--   見た目を大きくする（scaleOf）。窓口 SetKaradaDaiyaku の代役が既定より優先
-- - ステージの本番の体（Stages.luau の karada。#193）は、KaradaService.setStageKarada で渡した表から KaradaService.readyBodyOf が
--   引く（代役 → ステージの体 → 自分の型紙の順）。本番の体は大きくしない（scaleOf に型紙の ID を渡す）
-- - 部隊の兵の体（Haichi.luau の heiKarada。#383 #384）の型紙をステージの体で将に着せるときは、群れの頭と分かるよう
--   Config.luau の Appearance 節の KashiraKaradaScale の倍率で大きくする（scaleOf）。その型紙を組めていない間は、今までどおり
--   下忍の型紙を借りて ShikenKaradaScale で大きくする。武器を持たない体の型紙（BukiNashiKarada）には武器を付けない（bukiNashiKa）

local Characters = require("./Characters")
local Config = require("./Config")
local Karada = require("./Karada")
local KaradaIdo = require("./KaradaIdo")
local Motions = require("./Motions")
local Stages = require("./Stages")

local JoninKarada = {}

-- 軍 gun のキャラクター characterId の個体の雛形を使い回す鍵。R15 の仮の見た目は「Tekigun/ShikenJonin1」、骨の体は組んだ体の
-- 型紙の ID karada を足した「Tekigun/ShikenJonin1:Jin」
function JoninKarada.templateKeyOf(gun: string, characterId: string, karada: string?): string
	local key = `{gun}/{characterId}`
	return if karada then `{key}:{karada}` else key
end

-- キャラクター characterId が軍 gun で自分の型紙の体の代わりに借りる型紙の ID。試験の上忍と首領と、本番の体がまだ無い仮の役
-- （Characters.luau の kari。#159）だけで、ほかは nil（#143）。仮の役は、自分のクランの行があればその下忍の型紙
-- （Config.luau の KariKaradaClan。甲賀の仮の将は甲賀の下忍）、無ければ軍の下忍の型紙
function JoninKarada.kariKaradaOf(characterId: string, gun: string): string?
	local character = Characters.get(characterId)
	if not character or not (character.shiken or character.kari) then
		return nil
	end
	local clan = if character.kari then Config.Appearance.KariKaradaClan[character.clan] else nil
	return clan or Config.Appearance.ShikenKarada[gun]
end

-- イベントシーンの役者（EventSceneService）の体の型紙の候補を、使う順に返す（#457）。戦いの中の個体と同じ体にする: ステージの
-- 本番の体（Stages.luau の karada）→ 自分の型紙 → 仮の役が借りる下忍の型紙（kariKaradaOf。役者は軍を持たないので敵軍の行）。
-- 役者の雛形はステージを問わず使い回すので、ステージの体はどのステージの karada の行からも引く（キャラクター ID はステージの
-- 出会いごとに別で、同じ ID を別の型紙に当てる行は無い。JoninKarada.spec.luau が見張る）。窓口の代役（SetKaradaDaiyaku）は
-- たどらない（#141）。同じ型紙は 1 回だけ並べる
function JoninKarada.yakushaKaradaOf(characterId: string): { string }
	local result: { string } = {}
	local function add(id: string?)
		if id and not table.find(result, id) then
			table.insert(result, id)
		end
	end
	local ids = {}
	for stageId in Stages.definitions do
		table.insert(ids, stageId)
	end
	table.sort(ids)
	for _, stageId in ids do
		add(Stages.karadaOf(stageId)[characterId])
	end
	add(characterId)
	add(JoninKarada.kariKaradaOf(characterId, "Tekigun"))
	-- 自分の型紙を持たない操作キャラクターは、同じ人物の型紙（KaradaService.bodyOf と同じ。#596）
	add(Characters.honninOf(characterId))
	return result
end

-- キャラクター characterId の骨の体の見た目の倍率（KaradaService.scaleBody に渡す）。下忍の型紙を借りるキャラクターだけ大きくし、
-- ほかは 1（#143）。karada は着せる体の型紙の ID。渡すと、借りる下忍の型紙（ShikenKarada・KariKaradaClan）でない体（ステージの本番の体か
-- 窓口の代役。目の高さをそろえて作ってある）は大きくしない（#193）。部隊の兵の体の型紙を着せるなら、その型紙の
-- KashiraKaradaScale（#383 #384）。省くと、キャラクターだけで決める
function JoninKarada.scaleOf(characterId: string, karada: string?): number
	local character = Characters.get(characterId)
	if not character or not (character.shiken or character.kari) then
		return 1
	end
	if karada then
		local kashira = Config.Appearance.KashiraKaradaScale[karada]
		if kashira then
			return kashira
		end
		local geninNoKarada = false
		for _, hyo in { Config.Appearance.ShikenKarada, Config.Appearance.KariKaradaClan } do
			for _, id in hyo do
				if id == karada then
					geninNoKarada = true
				end
			end
		end
		if not geninNoKarada then
			return 1
		end
	end
	return Config.Appearance.ShikenKaradaScale
end

-- 型紙 karada の体の個体に武器を付けないか（下忍の個体と同じ表。Karada.bukiNashiKa。#383 #384）。R15 の体（nil）は false
function JoninKarada.bukiNashiKa(karada: string?): boolean
	return Karada.bukiNashiKa(karada)
end

-- 型紙 karada の体の寝姿（Config.luau の EnemyReaction 節の Seni.Ne）。地面から HumanoidRootPart の中心までの高さと、仰向けの
-- 90 度に足す度を返す。決めていない型紙と R15 の体（nil）は nil で、Combat/Hanno の既定の寝姿のまま（#143）
function JoninKarada.neOf(karada: string?): (number?, number?)
	local ne = if karada then Config.EnemyReaction.Seni.Ne[karada] else nil
	if not ne then
		return nil, nil
	end
	return ne.Takasa, ne.Katamuki
end

-- 姿勢の遷移（Combat/Hanno の Seni）の高さの進み方（0〜1）。s は向きの進み方（0〜1）、kudari は下がる（倒れる）か上がる（起きる）か。
-- 倒れるときは向きより遅く下げ、起きるときは向きより早く上げて、倒れる途中と起きる途中で体が地面へ入りにくくする（#143）
function JoninKarada.seniTakasaOf(s: number, kudari: boolean): number
	local kyoku = Config.EnemyReaction.Seni.TakasaKyoku
	local t = math.clamp(s, 0, 1)
	return if kudari then t ^ kyoku else 1 - (1 - t) ^ kyoku
end

-- 骨の体の個体に流す待機と移動のモーション（Motions.LocomotionAnimations の項目。"Idle" か "Run"）。current は今流している項目、
-- kind は攻撃を受けた反応の種類（Combat/Hanno の Kind。反応の外なら nil）、alive は倒れていないか、speed は体の水平の速さ、
-- stillFor は止まってからの秒数。反応の外の生きた体は、下忍の個体と同じく速さで選ぶ（Motions.geninLocomotionOf）。
-- 反応の最中と倒れた体は、流すのをやめて型紙の姿にせず、待機のままにする（被弾の反応のモーションは、JoninKotaiService が
-- 下忍の骨の体と同じ写しを上の優先度で重ねる）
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

-- 骨の体の個体の水平の速さを寄せる先（KaradaIdo.yose に渡す目標の速さ）。
-- mx, mz は Humanoid.MoveDirection の水平の成分、walkSpeed は歩く速さ、tomaru は動かない間か（型の最中か反応の最中）、
-- dx, dz は歩いて向かう先（Humanoid.WalkToPoint。MoveTo が書き、Hanno.stopWalking は今の位置にする）までの水平の差、
-- tochaku は着いたとみなす距離。動かない間は 0 へ寄せ（止まるときに滑らない）、MoveDirection があればその向きの歩く速さへ寄せる。
-- MoveDirection が無ければ、向かう先の向きの歩く速さへ寄せ、着いた体は 0 へ寄せる（KaradaIdo.mokuhyoOf。下忍の個体と同じ）。
-- 個体は MoveTo で歩き、MoveTo は MoveDirection を変えない（2026-11-01 の Studio で、速さ 10 で歩く間も 0）ので、前の
-- 「MoveDirection が無くて遠ければ寄せない」では、歩き出しと向き替えが縮尺で弱まった加速のままだった
function JoninKarada.yoseSakiOf(
	mx: number,
	mz: number,
	walkSpeed: number,
	tomaru: boolean,
	dx: number,
	dz: number,
	tochaku: number
): (number, number)
	if tomaru then
		return 0, 0
	end
	if mx * mx + mz * mz > 1e-6 then
		return mx * walkSpeed, mz * walkSpeed
	end
	return KaradaIdo.mokuhyoOf(0, 0, dx, dz, walkSpeed, tochaku)
end

return JoninKarada
