--!strict
-- 部隊の交戦で上忍どうしが戦う間の、個体の見た目だけの型（#102 の PM判断 2026-11-12 22:54）。
-- 上忍どうしの損害はデータの計算（Kosen.joninSenjoStep）が数え、ここは見た目に出す型と拍子だけを決める。
-- - 出す型は、近くで振る型だけ（kohoOf）。遠くへ届く型・投げる型・分銅や空の色などの見た目を持つ型・ためる型は出さない
-- - 届くかは今までの型の間合い（型の Maai・MaaiUchi。Kata.choose）で決め、新しい距離は持たない
-- - 相手の方へ向き直さない。今の体の向きの正面（左右 ShomenKakudo 度）に相手がいるときだけ振る（shomenKa・furuKa）。体の向き
--   （HumanoidRootPart の CFrame）は敵のガードの正面の判定が読むので、見た目のために書かない（#102 の PM判断 2026-11-13 09:42）
-- - 1 動作ずつ出し、終わってから Ma〜Ma + MaRandom 秒の間を置く（tsugiOf）。最初の 1 回は 0〜Ma + MaRandom 秒ずらす（hajimeOf）
-- - 実戦の判断（敵のガードの開始・はめの見張りの用意）は、見た目だけの型を型の最中と数えない（jissenNoKata）。出すか
--   出さないかで実戦の判断を変えない（#102 の PM判断 2026-11-13）。個体の歩きの寄せも同じ jissenNoKata で、当たった音の種類は
--   jissenNoDef で決め、見た目だけの型を数えない
local Config = require("./Config")
local Kata = require("./Kata")

local KosenFuri = {}

export type Params = Config.KosenFuriSection

-- 型 def を見た目だけの型として出せるか。判定に見た目（手裏剣など）を持つ型、見通しで遮られる遠くへ届く型、
-- 分銅・目の光・体の大きさ・空の色・接地の見た目を持つ型、無双を始める型、ためる型は出さない
function KosenFuri.daseru(def: Kata.Def): boolean
	if
		def.Saegirareru
		or def.Kusari
		or def.Hitomi
		or def.Kyojin
		or def.Omagatoki
		or def.Settchi
		or def.MusouHatsudo
		or def.Charge
		-- 狙撃の型（#409）は判定を持たず、帯と撃つのは TobidoguService なので、見た目だけでは出せない
		or def.Sogeki
		-- 祝詞の型（#410）も判定を持たず、段の表の行が出す
		or def.Norito
		-- 影分身の型（#411）と置く当たりの型（#413）も判定を持たず、別のサービスが出す
		or def.Kagebunshin
		or def.Oki
	then
		return false
	end
	for _, hit in def.Hits do
		if hit.Mitame ~= nil then
			return false
		end
	end
	return true
end

-- 型の並び entries から、見た目だけの型として出せるものを同じ順で返す
function KosenFuri.kohoOf(entries: { Kata.Entry }): { Kata.Entry }
	local list: { Kata.Entry } = {}
	for _, entry in entries do
		if KosenFuri.daseru(entry.def) then
			table.insert(list, entry)
		end
	end
	return list
end

-- 型を出し終えた（やめた）時刻 owari の次に、見た目だけの型を出せる時刻。roll は 0 以上 1 未満の乱数
function KosenFuri.tsugiOf(owari: number, roll: number, params: Params?): number
	local p = params or Config.KosenFuri
	return owari + p.Ma + roll * p.MaRandom
end

-- 相手を持った時刻 now から、最初の見た目だけの型を出せる時刻。全員が同時に振らないよう 0〜Ma + MaRandom 秒ずらす
function KosenFuri.hajimeOf(now: number, roll: number, params: Params?): number
	local p = params or Config.KosenFuri
	return now + roll * (p.Ma + p.MaRandom)
end

-- 実戦の判断（敵のガードを構えられるか・はめの見張りの用意を始めるか）が、型の最中として扱うか。kataChu は型を出している
-- 最中か、kosen はその型が上忍どうしの見た目だけの型か。見た目だけの型は数えない（呼ぶ側が、構えや用意を始める時にやめる）
function KosenFuri.jissenNoKata(kataChu: boolean, kosen: boolean?): boolean
	return kataChu and kosen ~= true
end

-- 実戦の当たり（前の型の飛び道具が遅れて届いたときなど）の音の種類を決める型。def は今出している型（無ければ nil）、kosen は
-- その型が上忍どうしの見た目だけの型か。見た目だけの型は出していないのと同じに扱う（off と同じ音になる）
function KosenFuri.jissenNoDef<T>(def: T?, kosen: boolean?): T?
	if kosen == true then
		return nil
	end
	return def
end

-- 今の体の向き（lookX, lookZ。水平）の正面に、相手（自分から見た水平のずれ dx, dz）がいるか。向きの左右 ShomenKakudo 度の内。
-- 向きか相手のずれの長さが 0 なら false
function KosenFuri.shomenKa(lookX: number, lookZ: number, dx: number, dz: number, params: Params?): boolean
	local p = params or Config.KosenFuri
	local look = math.sqrt(lookX * lookX + lookZ * lookZ)
	local kyori = math.sqrt(dx * dx + dz * dz)
	if look < 1e-6 or kyori < 1e-6 then
		return false
	end
	return (lookX * dx + lookZ * dz) / (look * kyori) >= math.cos(math.rad(p.ShomenKakudo))
end

-- 時刻 now に見た目だけの型を出そうとするか。at は次に出せる時刻、shomen は相手が今の体の向きの正面にいるか（shomenKa）。
-- 正面にいなければ、間が明けていても出さない（向き直さずに待つ）
function KosenFuri.furuKa(now: number, at: number, shomen: boolean): boolean
	return shomen and now >= at
end

-- 見た目だけの型の相手がいるか。enabled は切り替え、aiteId は上忍同士の戦いの相手のキャラクター ID（最終離脱・一時退避・
-- 単騎化・部隊の解散で相手が組から外れれば nil）、tatteiru は相手の個体が出ていて倒れていないか
function KosenFuri.aiteAri(enabled: boolean, aiteId: string?, tatteiru: boolean): boolean
	return enabled and aiteId ~= nil and tatteiru
end

return KosenFuri
