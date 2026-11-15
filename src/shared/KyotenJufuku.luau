--!strict
-- 拠点の耐久の減りの、個体の撃破と交戦の計算の重なり（#102 の PM判断 2026-11-15 15:45「同じ拠点防衛の交戦を個体と部隊の両方で
-- 計上している区間だけ一方に寄せる比較」）。Roblox の API は使わない。値は Config.luau の Kyoten 節の Jufuku、つなぐのは
-- KyotenService（窓口の SetKyotenJufuku・DumpGensho）。既定は切で、切の間も重なりの量だけは記録する。
--
-- 何が重なるか
-- - 兵1人の減少は、個体の撃破（倒れた位置。記録の理由 Kotai）か部隊の兵数の減少（部隊の位置。Butai）のどちらか1回だけ
--   拠点の耐久に数える（Kotaisen の受け持ち。同じ兵を2回は数えない）。重なるのは兵でなく攻防。実体化圏では、攻める部隊の
--   個体と率いる将が守備の部隊の個体を倒す（Kotai）間も、同じ2部隊の交戦の計算が守備の部隊を減らし続ける（Butai）。
--   計算の損害は相手の押す力だけで決まり（一次則）、押す力は前線幅で頭打ちなので、個体戦の担当を除いてもほとんど落ちない。
--   同じ攻め手・同じ守り手・同じ拠点の攻防が、個体の速さと計算の速さの和で耐久を減らす（圏外の 1.3〜1.7 倍）
-- - 同じ攻防と見分けるもの
--   - 計算の側: 部隊どうしの交戦の計算の損害（出どころ Kosen）。相手は守備の部隊の交戦の相手
--   - 個体の側: 守備の部隊の個体が、交戦の相手の部隊の個体に個体戦で倒された撃破（Kotaisen）と、交戦の相手の部隊を率いる
--     将の型で倒された撃破（Sho）
--   - 守備の部隊と、耐久に数える拠点が同じ（帳簿を拠点と部隊で分ける）
-- - 見分けないもの（今までどおり全部数える）: プレイヤーの撃破（Player。直接の攻略効果）、単騎の将とのデータの戦い（Tanki。
--   個体が戦う間はデータで戦わないので元から重ならない。Tanki.fightsInData）、秘計・窓口などの減少（Hoka）、交戦の相手でない
--   部隊を率いる将と部隊を率いない将の型（Sho でも相手でなければ個体の側に入れない）
--
-- 寄せ方（個体側を優先）
-- - 個体の側の撃破はいつも全部数え、数えた兵数を帳簿に積む（tsumu）。積んだ分は Mado 秒で消える
-- - 計算の側の損害は、帳簿に残る分だけ数えず（sousai。古い分から使う）、残りを数える
-- - どの時点でも、数えた合計は「個体の側だけ」「計算の側だけ」のどちらよりも少なくならず、両方の和を超えない
--   （数えない量は、積んだ量も計算の損害も超えない）。個体の側が止まれば Mado 秒の内に計算の損害を全部数える形へ戻る
--   （個体が引っ込んだ後・実体化の境界で、個体もデータも数えない時間を作らない）。個体の側が無ければ切と同じ値
-- - 計算の損害が先に来て数えた後に個体の撃破が来ても、数えた分は戻さない（次の計算の損害から引く）。長く続く攻防では、
--   速いほうの速さ（max）に寄る

local Config = require("./Config")
local Gun = require("./Gun")

export type Params = Config.KyotenJufukuSection

-- 兵数の減少の出どころ。Kosen は部隊どうしの交戦の計算、Tanki は単騎の将とのデータの戦い、Kotaisen は個体戦で相手の個体に
-- 倒された撃破、Sho は将（上忍・首領）の型で倒された撃破、Player はプレイヤーの撃破、Hoka はそのほか（秘計・窓口など）
export type Shurui = "Kosen" | "Tanki" | "Kotaisen" | "Sho" | "Player" | "Hoka"

-- 兵数の減少に添える出どころ（ButaiService.heisuLost）。sho は Sho のときの将のキャラクター ID
export type Dedokoro = { shurui: Shurui, sho: string? }

-- 個体の側で数えた兵数の1件。at は数えた時刻（秒）、nokori はまだ計算の側から引いていない兵数
export type Tsumi = { at: number, nokori: number }

-- 拠点1つの帳簿。守備の部隊 ID から引く、古い順の Tsumi
export type Chobo = { [string]: { Tsumi } }

local KyotenJufuku = {}

KyotenJufuku.shuruiList = { "Kosen", "Tanki", "Kotaisen", "Sho", "Player", "Hoka" } :: { Shurui }

function KyotenJufuku.new(): Chobo
	return {}
end

-- 出どころの種類。添えられていなければ Hoka
function KyotenJufuku.shuruiOf(dedokoro: Dedokoro?): Shurui
	return if dedokoro then dedokoro.shurui else "Hoka"
end

-- 寄せる比較を効かせる拠点か。enabled は旗（Kyoten 節の Jufuku の Enabled か窓口の値）、gun は拠点の今の所属。
-- 味方軍の拠点（防衛）だけ。敵軍の拠点はプレイヤーと味方軍が攻める側なので変えない（#102 の PM判断 2026-11-15 15:45
-- 「プレイヤー/味方の直接の攻略効果は変えない」）
function KyotenJufuku.tekiyoOf(enabled: boolean, gun: Gun.Gun): boolean
	return enabled and gun == "Mikatagun"
end

-- 守備の部隊の兵数の減少が、同じ攻防の個体の側か。aite は守備の部隊の交戦の相手の部隊 ID、shoButai は倒した将が率いる
-- 部隊 ID（Sho のとき。率いていなければ nil）。個体戦の撃破（相手は交戦の相手の部隊の個体）と、交戦の相手の部隊を率いる将の型
function KyotenJufuku.kotaiGawa(shurui: Shurui, aite: { string }, shoButai: string?): boolean
	if shurui == "Kotaisen" then
		return true
	end
	return shurui == "Sho" and shoButai ~= nil and table.find(aite, shoButai) ~= nil
end

-- 兵数の減少が、同じ攻防の計算の側か（部隊どうしの交戦の計算の損害だけ）
function KyotenJufuku.butaiGawa(shurui: Shurui): boolean
	return shurui == "Kosen"
end

-- 時刻 now に Mado 秒を過ぎた分と使い切った分を、部隊 butaiId の帳簿から外す
local function furui(chobo: Chobo, butaiId: string, now: number, params: Params)
	local list = chobo[butaiId]
	if not list then
		return
	end
	local index = 1
	while index <= #list do
		local item = list[index]
		if item.nokori <= 0 or now - item.at > params.Mado then
			table.remove(list, index)
		else
			index += 1
		end
	end
	if #list == 0 then
		chobo[butaiId] = nil
	end
end

-- 守備の部隊 butaiId の個体の側の撃破 count 人を、時刻 now に数えたことを帳簿に積む。chobo を書き換える
function KyotenJufuku.tsumu(chobo: Chobo, butaiId: string, count: number, now: number, params: Params?)
	if count <= 0 then
		return
	end
	furui(chobo, butaiId, now, params or Config.Kyoten.Jufuku)
	local list = chobo[butaiId]
	if not list then
		list = {}
		chobo[butaiId] = list
	end
	table.insert(list, { at = now, nokori = count })
end

-- 時刻 now に、守備の部隊 butaiId の帳簿に残る兵数（Mado 秒を過ぎた分は数えない）。chobo は書き換えない
function KyotenJufuku.nokoriOf(chobo: Chobo, butaiId: string, now: number, params: Params?): number
	local p = params or Config.Kyoten.Jufuku
	local sum = 0
	for _, item in chobo[butaiId] or {} do
		if item.nokori > 0 and now - item.at <= p.Mado then
			sum += item.nokori
		end
	end
	return sum
end

-- 守備の部隊 butaiId の計算の側の損害 loss 人を、時刻 now に帳簿と突き合わせ、重なり（個体の側でもう数えた分。数えない
-- 兵数）を返す。帳簿の古い分から使い、loss も残りも超えない。chobo を書き換える
function KyotenJufuku.sousai(chobo: Chobo, butaiId: string, loss: number, now: number, params: Params?): number
	if loss <= 0 then
		return 0
	end
	furui(chobo, butaiId, now, params or Config.Kyoten.Jufuku)
	local list = chobo[butaiId]
	if not list then
		return 0
	end
	local kasanari = 0
	for _, item in list do
		local use = math.min(item.nokori, loss - kasanari)
		item.nokori -= use
		kasanari += use
		if kasanari >= loss then
			break
		end
	end
	return kasanari
end

-- 計算の側の損害 loss 人のうち、耐久に数える兵数。kasanari は sousai の返した重なり、tekiyo は寄せる比較を効かせるか
-- （tekiyoOf）。効かせなければ全部（切の間は今までどおり。重なりは記録するだけ）
function KyotenJufuku.kazoeruOf(loss: number, kasanari: number, tekiyo: boolean): number
	return if tekiyo then math.max(loss - kasanari, 0) else loss
end

-- 守備の部隊 butaiId の帳簿を消す（省くと全部。拠点が制圧されたとき）
function KyotenJufuku.kesu(chobo: Chobo, butaiId: string?)
	if butaiId then
		chobo[butaiId] = nil
	else
		table.clear(chobo)
	end
end

return KyotenJufuku
