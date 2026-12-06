--!strict
-- 置物の描き手（OkimonoEgakuController）が姿を組むのを待つ行列（#317 の PM判断 2026-12-06「置物を組むのを 1 フレーム 1 つ
-- ずつに分ける。描き手の共通の待ち行列。ステージ・置物の種類で分けない」）。描き手は、組む予定をここへ入れ（ireru）、
-- 1 フレームに Config.luau の Omosa 節の OkimonoKumu 個まで、入れた順に取り出して組む（dasu）。サーバーが置物を出す時刻は
-- 変えない（描き手の画面だけの順番）
--
-- - 予定（Yotei）は、組む状態 jotai と、組んだ後に一度きりの動きを始める時刻 ichidoAt（os.clock。状態の変わり目を見た時。
--   無ければ組むだけ）。組むのが遅れても、一度きりの動きは変わり目から数える（櫓が崩れる時刻・門が開く時刻とずれない）
-- - 同じ置物を待っている間にもう一度入れたら、行列の順番はそのままで、予定を新しい方に替える。ただし同じ状態の描き直し
--   （一度きりの動きなし）は、待っている一度きりの動きを消さない
-- - 置物が消えたら、待っている予定を外す（nozoku。組む前に消えた置物は組まない）

local KumuMachi = {}

export type Yotei = { jotai: string?, ichidoAt: number? }

-- jun は入れた順の置物、yotei は置物ごとの予定（jun にある置物だけ）
export type Machi<K> = { jun: { K }, yotei: { [K]: Yotei } }

function KumuMachi.atarashii<K>(): Machi<K>
	return { jun = {}, yotei = {} }
end

-- 置物 key を、状態 jotai に組む予定を入れる。ichidoAt は組んだ後に一度きりの動きを始める時刻（無ければ組むだけ）
function KumuMachi.ireru<K>(machi: Machi<K>, key: K, jotai: string?, ichidoAt: number?)
	local mae = machi.yotei[key]
	if not mae then
		table.insert(machi.jun, key)
	elseif ichidoAt == nil and mae.jotai == jotai then
		ichidoAt = mae.ichidoAt
	end
	machi.yotei[key] = { jotai = jotai, ichidoAt = ichidoAt }
end

-- 置物 key の予定を外す（無ければ何もしない）
function KumuMachi.nozoku<K>(machi: Machi<K>, key: K)
	if machi.yotei[key] == nil then
		return
	end
	machi.yotei[key] = nil
	local index = table.find(machi.jun, key)
	if index then
		table.remove(machi.jun, index)
	end
end

-- 置物 key の待っている予定（無ければ nil）
function KumuMachi.yoteiOf<K>(machi: Machi<K>, key: K): Yotei?
	return machi.yotei[key]
end

function KumuMachi.kazu<K>(machi: Machi<K>): number
	return #machi.jun
end

-- いちばん先に入れた置物と、その予定を取り出す。空なら nil
function KumuMachi.dasu<K>(machi: Machi<K>): (K?, Yotei?)
	local key = table.remove(machi.jun, 1)
	if key == nil then
		return nil, nil
	end
	local yotei = machi.yotei[key]
	machi.yotei[key] = nil
	return key, yotei
end

return KumuMachi
