--!strict
-- 骨の体の待機の姿（#143 の PM判断 2026-11-04 07:34「待機はカルマ=すっと立つスカした雰囲気、酉花=女性の戦闘態勢、アウン/アトザ=共通で今の忍者構えより高い姿勢」）。
-- 新しいアニメの公開なしで、止まっている間だけ骨を毎コマ書いて姿を作る。描くのは TaikiController、姿の値は Config.luau の Taiki 節。
-- ここは Roblox に依存しない部分だけを置く。
--
-- - 止まっていて、行動のモーションが流れておらず、型を出しておらず、反応の最中でない体だけ待機の姿にする（mokuhyoOf）
-- - 度合いは一気に変えず、Byo 秒で寄せる（行動へ切り替えるときは型のモーションへ戻す。yoseOf）。初めて書く体だけは目標から始める（#521）

local Config = require("./Config")

local Taiki = {}

export type Jotai = {
	-- 水平の速さ（スタッド/秒）
	hayasa: number,
	-- 流れている行動のモーションの重みの合計（優先度が Action 以上）
	action: number,
	-- 型を出している（上忍と首領）か、行動（プレイヤー）の最中か
	kata: boolean,
	-- 地面に立っているか（飛んでいる・倒れている・固定されている間は false）
	tatsu: boolean,
}

-- キャラクター characterId の待機の姿。無ければ nil
function Taiki.poseOf(characterId: string): Config.TaikiPose?
	return Config.Taiki.Poses[characterId]
end

-- 体の今の状態 jotai から、待機の姿の度合いの目標（0 か 1）
function Taiki.mokuhyoOf(jotai: Jotai): number
	if jotai.kata or not jotai.tatsu then
		return 0
	end
	if jotai.action > Config.Taiki.ActionGendo or jotai.hayasa > Config.Taiki.Hayasa then
		return 0
	end
	return 1
end

-- 度合い ima を目標 mokuhyo へ haba だけ寄せる。hajime（初めて書く体。出たばかりの個体・イベントシーンの役者）は、溶かし込まずに
-- 目標から始める（#521。止まって出た体は最初のコマから立ち姿、歩いて出た体は最初から歩き）
function Taiki.yoseru(ima: number, mokuhyo: number, haba: number, hajime: boolean?): number
	if hajime then
		return mokuhyo
	end
	return ima + math.clamp(mokuhyo - ima, -haba, haba)
end

-- 度合い omomi を目標 mokuhyo へ dt 秒の分だけ寄せる。hajime は yoseru と同じ
function Taiki.yoseOf(omomi: number, mokuhyo: number, dt: number, hajime: boolean?): number
	return Taiki.yoseru(omomi, mokuhyo, dt / Config.Taiki.Byo, hajime)
end

-- 腰の骨から足首までの 2 本の骨で届く膝の位置を、根元から足首へ向かう向きの上の距離 along と、そこから膝の向きへの高さ hiza で返す。
-- nagasa は根元から足首までの距離。届かない距離は 2 本の長さの合計へ縮めて、縮めた距離も返す
function Taiki.hizaOf(momo: number, sune: number, nagasa: number): (number, number, number)
	local d = math.clamp(nagasa, math.abs(momo - sune) + 1e-3, momo + sune - 1e-3)
	local along = (momo * momo + d * d - sune * sune) / (2 * d)
	return along, math.sqrt(math.max(momo * momo - along * along, 0)), d
end

-- 息の上下（スタッド）。t は秒
function Taiki.ikiOf(t: number): number
	local iki = Config.Taiki.Iki
	return iki.Haba * math.sin(t * 2 * math.pi / iki.Shuki)
end

return Taiki
