--!strict
-- 案（未採用。ゲームには入れない）: 保存のやり直しで「書けたか分からない」変更を、確かめられるときは確かめ、
-- 確かめられないときは当てずに要確認として残す（#150 の PM判断 2026-11-06 11:45）。Roblox の API は使わない。
-- 本物の PlayerStore・HozonRireki は変えていない。使うのは同じ場所の HozonKakunin.spec.luau の隔離モックだけ。
--
-- 失敗の分け方（PlayerStore の側で）
-- - 未実行: UpdateAsync の変換の関数が一度も呼ばれずに失敗した。書いていないと確か（今の未保存と同じに書き直す）
-- - 不確か: 変換の関数が呼ばれた後に失敗した。書けたかもしれない。関数が呼ばれたことは書けた証拠にしない
-- 不確かな変更は、次の書き込みの変換の関数の中で、そのとき DataStore にある値から判じる（hantei）
-- - 履歴に自分の入室がある → 当てた件数が分かる（書込成功後の応答失敗なら当て済み、書けていなければ未反映）
-- - 履歴に無い。最後に見た値と同じ系列（jun.e）で、履歴から落ちた入室の最大の番号（jun.ochi）が最後に見た番号以下 → 書けていない
-- - 履歴に無い。落ちた番号が最後に見た番号より大きい → 8 入室以上の書き込みで自分が落ちたかもしれない（Fumei ochi）
-- - 系列が消えたか変わった → jun を知らない版（旧版・今の main）か記録の削除が間に書いた（Fumei kyuhan）
-- - 最後に見た値に系列が無い（今までの記録か新規）→ 今の値に系列が無く中身も同じなら書けていない。ほかは Fumei
-- Fumei の変更は当てず、別の鍵（保留の DataStore）へ先に書いてから、本体の履歴の件数だけ進める。人が決めるまで残す

local HozonKakunin = {}

-- 本体の記録に足す項目。rireki の各入室に番号 s を足し、記録ごとの系列と番号と、落ちた番号の最大を jun に持つ
HozonKakunin.RIREKI = "rireki"
HozonKakunin.JUN = "jun"

export type Entry = { id: string, n: number, s: number }
export type Jun = { e: string, s: number, ochi: number }

export type Spec<Data, Change> = {
	new: () -> Data,
	normalize: (raw: unknown) -> Data?,
	apply: (data: Data, change: Change) -> Data,
}

-- 書き込みのときに PlayerStore が渡す、この入室の様子
export type Kakunin = {
	-- 入室の ID
	id: string,
	-- 書けたと確かな件数
	from: number,
	-- 不確かな書き込みが覆った件数の最大（不確かな分が無ければ from と同じ）
	upto: number,
	-- 不確かな書き込みの前に最後に見た系列と番号（読み込みか、書けた書き込みか、変換の関数で見た値）。系列の無い値なら nil
	mita: Jun?,
	-- mita が nil のとき、そのとき見た記録（normalize したもの）
	mitaBase: any,
	-- (from, upto] を保留の鍵へ書き終えたか
	horyuZumi: boolean,
}

export type Riyu = "rireki" | "kakujitsu" | "ochinashi" | "kawaranai" | "ochi" | "kyuhan"

export type Hantei = {
	-- Kakutei は当てた件数が分かった。Fumei は分からない
	kind: "Kakutei" | "Fumei",
	-- Kakutei のとき、DataStore の値に当たっているこの入室の件数
	atete: number,
	riyu: Riyu,
	-- 変換の関数で見た系列と記録（次に不確かになったときの mita と mitaBase）
	mitaNow: Jun?,
	baseNow: any,
}

-- 保留の鍵の 1 件。(kara, made] の変更を当てずに残した
export type Horyu = { id: string, kara: number, made: number, riyu: Riyu, henko: { any } }

local function deepEqual(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for key, value in a do
		if not deepEqual(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end

-- 読んだ値の系列。無い・形の違うものは nil
function HozonKakunin.readJun(raw: unknown): Jun?
	if type(raw) ~= "table" then
		return nil
	end
	local jun = (raw :: { [string]: any })[HozonKakunin.JUN]
	if type(jun) ~= "table" or type(jun.e) ~= "string" or type(jun.s) ~= "number" or type(jun.ochi) ~= "number" then
		return nil
	end
	return { e = jun.e, s = jun.s, ochi = jun.ochi }
end

-- 読んだ値の履歴（古い順）。今の main の履歴（s なし）は s = 0 として読む
function HozonKakunin.readRireki(raw: unknown): { Entry }
	local entries: { Entry } = {}
	if type(raw) ~= "table" then
		return entries
	end
	local list = (raw :: { [string]: any })[HozonKakunin.RIREKI]
	if type(list) ~= "table" then
		return entries
	end
	for _, item in list :: { any } do
		if type(item) == "table" and type(item.id) == "string" and type(item.n) == "number" then
			table.insert(entries, { id = item.id, n = item.n, s = if type(item.s) == "number" then item.s else 0 })
		end
	end
	return entries
end

-- DataStore の値 raw から、この入室の変更が何件目まで当たっているかを判じる
function HozonKakunin.hantei<Data, Change>(spec: Spec<Data, Change>, raw: unknown, k: Kakunin): Hantei
	local jun = HozonKakunin.readJun(raw)
	local base = spec.normalize(raw)
	local function kakutei(atete: number, riyu: Riyu): Hantei
		return { kind = "Kakutei", atete = atete, riyu = riyu, mitaNow = jun, baseNow = base }
	end
	local function fumei(riyu: Riyu): Hantei
		return { kind = "Fumei", atete = k.from, riyu = riyu, mitaNow = jun, baseNow = base }
	end
	for _, entry in HozonKakunin.readRireki(raw) do
		if entry.id == k.id then
			return kakutei(math.max(entry.n, k.from), "rireki")
		end
	end
	if k.upto <= k.from then
		return kakutei(k.from, "kakujitsu")
	end
	local mita = k.mita
	if mita then
		if jun and jun.e == mita.e then
			-- 不確かな書き込みが書けていれば、その番号は mita.s より大きい。それより大きい番号が落ちていなければ、書けていない
			return if jun.ochi <= mita.s then kakutei(k.from, "ochinashi") else fumei("ochi")
		end
		return fumei("kyuhan")
	end
	if jun == nil and deepEqual(base, k.mitaBase) then
		return kakutei(k.from, "kawaranai")
	end
	-- 自分が始めた系列なのに履歴に無いのは、書けた後に落ちたとき
	return fumei(if jun and jun.e == k.id then "ochi" else "kyuhan")
end

-- UpdateAsync の変換の関数の中身。changes はこの入室の from + 1 件目からの溜めた変更。
-- 返り値は、書く値（nil なら書かずに取り消す）、判じた結果、changes の前から何件を片付けたか。
-- Fumei でまだ保留を書いていなければ nil を返す（先に保留の鍵へ書かせる）。書いた後なら (from, upto] を当てずに件数だけ進め、
-- その後の変更はこの書き込みに混ぜない（次の書き込みで、新しく見た番号を元に書く）
function HozonKakunin.kaku<Data, Change>(
	spec: Spec<Data, Change>,
	raw: unknown,
	k: Kakunin,
	changes: { Change },
	limit: number
): (any, Hantei, number)
	local hantei = HozonKakunin.hantei(spec, raw, k)
	local data = spec.normalize(raw) or spec.new()
	local n: number
	local katazuke: number
	-- 保留を書いた後は、(from, upto] を当てない（自分の入室の履歴は自分しか書かないので、Fumei の後に upto より少なく戻ることはない）
	if hantei.kind == "Fumei" or (k.horyuZumi and hantei.atete < k.upto) then
		if not k.horyuZumi then
			return nil, hantei, 0
		end
		n = k.upto
		katazuke = k.upto - k.from
	else
		for index, change in changes do
			if k.from + index > hantei.atete then
				data = spec.apply(data, change)
			end
		end
		n = math.max(hantei.atete, k.from + #changes)
		katazuke = #changes
	end
	local jun = HozonKakunin.readJun(raw)
	local e, s, ochi = k.id, 1, 0
	if jun then
		e, s, ochi = jun.e, jun.s + 1, jun.ochi
	end
	local entries: { Entry } = {}
	for _, entry in HozonKakunin.readRireki(raw) do
		if entry.id ~= k.id then
			table.insert(entries, entry)
		end
	end
	table.insert(entries, { id = k.id, n = n, s = s })
	while #entries > limit do
		local dropped = table.remove(entries, 1) :: Entry
		ochi = math.max(ochi, dropped.s)
	end
	local written: any = table.clone(data :: any)
	written[HozonKakunin.RIREKI] = entries
	written[HozonKakunin.JUN] = { e = e, s = s, ochi = ochi }
	return written, hantei, katazuke
end

-- 保留の鍵の値へ 1 件足す（同じ入室の同じ kara は 1 件だけ。やり直しで重ねない）。引数は書き換えない
function HozonKakunin.horyuNi(raw: unknown, item: Horyu): { Horyu }
	local list: { Horyu } = {}
	if type(raw) == "table" then
		for _, old in raw :: { any } do
			if type(old) == "table" and type(old.id) == "string" then
				if old.id == item.id and old.kara == item.kara then
					return table.clone(raw :: { Horyu })
				end
				table.insert(list, old)
			end
		end
	end
	table.insert(list, item)
	return list
end

-- 人が決めた保留を 1 件外す。外した値と、外した 1 件（当てるなら新しい変更として書き直す）を返す
function HozonKakunin.kaiketsu(raw: unknown, id: string, kara: number): ({ Horyu }, Horyu?)
	local list: { Horyu } = {}
	local found: Horyu? = nil
	if type(raw) == "table" then
		for _, old in raw :: { any } do
			if type(old) == "table" and old.id == id and old.kara == kara and not found then
				found = old
			else
				table.insert(list, old)
			end
		end
	end
	return list, found
end

return HozonKakunin
