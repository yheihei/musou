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
--
-- 保留の登録と件数更新（PM判断 2026-11-06 13:45）
-- - 保留の 1 件は hid（入室の ID と kara）で 1 度だけ登録する。同じ範囲はいつも同じ hid・同じ中身（件数更新まで upto は動かない）
-- - 登録の変換の関数が呼ばれた後の失敗は書きかけ（shikou）。やり直しも同じ hid で、鍵にあれば重ねない。保留は鍵から消さないので、
--   関数の中で見えたら鍵にあると確か（zumi）。書きかけの範囲は、後で書けていないと判じても本体に当てない（当てると解決で二重になる）
-- - 本体の件数更新（(from, upto] を当てずに件数だけ進める）は、保留が鍵にあると確かになってから。失敗しても保留は重ねない
-- - サーバーが閉じたとき: 登録の前か、書きかけで書けていなければ、不確かな分の記録は残らない（今と同じ限界）。
--   登録の後なら件数更新の前後どちらでも保留が残り、次の入室に要確認が出る。本体は保留の分を足さない
-- - 上限（案の値。採るときは Config.PlayerStore に置く）: 1 人の鍵で、解決していない保留 16 件、その変更 2000 件、
--   解決済みも含めた全体 100 件。超えると登録せず確認中のまま本体を進めない（当ても捨てもしない。閉じれば失われる）
-- - 解決済みは消さないので全体 100 件はいつか埋まり、その後はこの人の判じられない入室がずっと止まる。変更の多い保留は
--   100 件の前に 1 鍵の 4,194,304 文字（https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits）に当たる
-- - 長期未解決: 寿命で消さず、自動で当ても捨てもしない。ichiran が登録から長い（例 21 日）ものと、版が消えたかもしれないものを数える
--
-- 解決（運営が記録を照合して決める。プレイヤーには選ばせない）。保留は消さず、決定と結果を足していく。どの段も何度流してもよい
-- 1. kettei: 当てる/当てないと照合の根拠を書く。根拠が空なら書かない。決まっていれば変えない（食い違いは mujun）。当てないなら解決済み
-- 2. chakushu: 付与の直前に読んだ本体の系列 mita を 1 度だけ書く。本体に系列が無ければ先に shirushi で付ける
-- 3. fuyo: 本体の UpdateAsync で、kid（k:<hid>）の入室として kaku で書く。毎回 mita から判じるので 1 回だけ入る。
--    判じられない（付与が書けた後に履歴から落ちたか、旧版が消した）ときは書かずに止め、人が照合する
-- 4. kanryo: 付与の後に見た本体の履歴に kid があるときだけ解決済みにする（結果と、付与が入った系列を残す）
-- 外してから付与しないので「外した後で付与に失敗」の欠落は起きない。付与の印は付与と同じ書き込みで本体に入るので、
-- 「付与の後で解決の記録が失敗」しても、やり直しは印を見て重ねない
--
-- 照合（本体の鍵の版の履歴。PM判断 2026-11-06 15:45。公式資料 2026-11-06 確認）
-- - 版は SetAsync・UpdateAsync・IncrementAsync で作られるが、鍵ごとに各 UTC 時の最初の書込が前の値を版に残し、同じ時の後の書込は
--   今の値を上書きする（https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching）。
--   残るのは各時の最後の値だけ。版は上書きされてから 30 日で消え、最新は消えない（同じ頁）
-- - 証拠は中身で読む（版の時刻は使わない）。不確かな試みが書けていれば、その番号は saigo.s + 1 以下で、落ちるまで履歴に残る
--   - kaita: 同じ系列の版に、この入室の項が made 以上で、番号が saigo.s + 1 以下（大きいのは判じた後の件数更新で、当てていない）
--   - kaitenai: 同じ系列の版で、番号が saigo.s より大きく、落ちた番号が mita.s 以下なのに、この入室の項が kara より先に無い
--   - どちらも無い（同じ時に RirekiKensu 件以上が続いた、30 日を過ぎた、jun の無い記録、試みの間に系列が変わった）は nashi。
--     証拠が無いことを書けていない証拠にしない（当ても捨てもせず要確認のまま）。食い違えば mujun で止める
-- - 付与（kid）は、入った証拠だけ版で読める（kid の項がある版を kanryo に渡す）。入っていない証拠は読まず、再付与の道は作らない

local HozonKakunin = {}

-- 版が上書きされてから消えるまでの秒（公式: versioned backups expire 30 days after a new write overwrites them）。
-- 最も早い上書きは試みの次の UTC 時なので、試みから HOJI 秒の間は、残った証拠の版は消えていない
HozonKakunin.HOJI = 30 * 24 * 60 * 60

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
	-- (from, upto] の保留の鍵への登録
	horyu: HoryuJoutai,
}

-- nashi 登録していない / shikou 登録の関数が呼ばれたが書けたか分からない / zumi 鍵にあると確か
export type HoryuJoutai = "nashi" | "shikou" | "zumi"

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

-- 運営の決定。ateru は本体に当てる（書けていなかったと照合した）、atenai は当てない（書けていたと照合した）
export type Kettei = {
	kind: "ateru" | "atenai",
	-- 照合の根拠（DataStore の版の履歴など）
	konkyo: string,
	dare: string,
	toki: number,
	-- 付与の書き込みの ID。本体の履歴に入室と同じ形で残る
	kid: string,
	-- 付与に着手する直前に見た本体の系列（chakushu が 1 度だけ書く）
	mita: Jun?,
}

-- 解決の結果。ateta は付与が本体に入ったのを見た（jun はそのとき見た系列）、atenai は当てないと決めた
export type Kekka = { kind: "ateta" | "atenai", dare: string, toki: number, jun: Jun? }

-- 照合の手がかり（保留と一緒に書く）。mita は最初の不確かな書込の変換の関数で見た系列、saigo は最後のそれ、
-- hajime は最初の不確かな書込の時刻（秒）。c990db4・51e82e0 の形の保留には無い
export type Tegakari = { mita: Jun?, saigo: Jun?, hajime: number? }

-- 保留の鍵の 1 件。(kara, made] の変更を当てずに残した。解決しても消さない
export type Horyu = {
	hid: string,
	id: string,
	kara: number,
	made: number,
	riyu: Riyu,
	henko: { any },
	-- 登録した時刻（秒）
	toki: number,
	joutai: "mikaiketsu" | "kettei" | "kaiketsu",
	tegakari: Tegakari?,
	kettei: Kettei?,
	kekka: Kekka?,
}

-- 本体の鍵の 1 版（ListVersionsAsync の版の番号と、GetVersionAsync で読んだ値）
export type Han = { version: string, value: any }

-- 版の履歴の照合の結果。kaita 書けていた / kaitenai 書けていない / bubun 一部だけ書けていた / mujun 版どうしが食い違う /
-- nashi 証拠が無い。version は根拠の版
export type Shogo = { kind: "kaita" | "kaitenai" | "bubun" | "mujun" | "nashi", version: string? }

-- 1 人の保留の鍵の上限。kensu・henko は解決していない保留の件数と変更の数、zentai は解決済みも含めた件数
export type Jougen = { kensu: number, henko: number, zentai: number }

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
-- Fumei で保留が鍵にあると確かでなければ（nashi・shikou）nil を返す（先に保留の鍵へ書かせる）。確かなら (from, upto] を当てずに件数だけ進め、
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
	-- 保留を書きかけた後と書いた後は、(from, upto] を当てない（自分の入室の履歴は自分しか書かないので、Fumei の後に upto より少なく戻ることはない）
	if hantei.kind == "Fumei" or (k.horyu ~= "nashi" and hantei.atete < k.upto) then
		if k.horyu ~= "zumi" then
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

function HozonKakunin.hidOf(id: string, kara: number): string
	return `{id}:{kara}`
end

-- 保留の 1 件を作る。henko は (kara, made] の変更
function HozonKakunin.horyuWoTsukuru(
	id: string,
	kara: number,
	made: number,
	riyu: Riyu,
	henko: { any },
	toki: number,
	tegakari: Tegakari?
): Horyu
	return {
		hid = HozonKakunin.hidOf(id, kara),
		id = id,
		kara = kara,
		made = made,
		riyu = riyu,
		henko = henko,
		toki = toki,
		joutai = "mikaiketsu",
		tegakari = tegakari,
	}
end

-- 保留の鍵の値の並び（写し）。形の分からない項目も書き戻すときに残す
local function narabi(raw: unknown): { any }
	if type(raw) ~= "table" then
		return {}
	end
	return table.clone(raw :: { any })
end

-- 1 項目を保留として読む（写し）。hid・joutai の無い前の形（c990db4）は、hid を補い未解決として読む
local function seiki(item: any): Horyu?
	if type(item) ~= "table" or type(item.id) ~= "string" or type(item.kara) ~= "number" then
		return nil
	end
	if type(item.made) ~= "number" then
		return nil
	end
	local horyu = table.clone(item)
	if type(horyu.hid) ~= "string" then
		horyu.hid = HozonKakunin.hidOf(item.id, item.kara)
	end
	if horyu.joutai ~= "kettei" and horyu.joutai ~= "kaiketsu" then
		horyu.joutai = "mikaiketsu"
	end
	if type(horyu.henko) ~= "table" then
		horyu.henko = {}
	end
	if type(horyu.toki) ~= "number" then
		horyu.toki = 0
	end
	return horyu :: Horyu
end

-- 保留の鍵の値の、形の分かる保留（登録順）
function HozonKakunin.readHoryu(raw: unknown): { Horyu }
	local list: { Horyu } = {}
	for _, item in narabi(raw) do
		local horyu = seiki(item)
		if horyu then
			table.insert(list, horyu)
		end
	end
	return list
end

-- hid の 1 件を kaeru で書き換えた並びを返す（UpdateAsync の変換の関数の中身）。kaeru は写しを受け、
-- 書き換えた 1 件（nil なら書かない）と結果を返す。hid が無ければ nil と nai
local function hitotsu(raw: unknown, hid: string, kaeru: (Horyu) -> (Horyu?, string)): ({ any }?, string)
	local list = narabi(raw)
	for index, item in list do
		local horyu = seiki(item)
		if horyu and horyu.hid == hid then
			local kaeta, kekka = kaeru(horyu)
			if kaeta == nil then
				return nil, kekka
			end
			list[index] = kaeta
			return list, kekka
		end
	end
	return nil, "nai"
end

-- 保留の鍵へ 1 件足す（UpdateAsync の変換の関数の中身。引数は書き換えない）。返り値は書く値（nil なら書かない）と結果。
-- tsuika 足した / zumi 同じ hid がもうある（書きかけのやり直し。重ねない） / ippai 上限を超えるので足さない
function HozonKakunin.horyuNi(raw: unknown, item: Horyu, jougen: Jougen): ({ any }?, string)
	local kensu, henko = 0, 0
	for _, old in HozonKakunin.readHoryu(raw) do
		if old.hid == item.hid then
			return nil, "zumi"
		end
		if old.joutai ~= "kaiketsu" then
			kensu += 1
			henko += #old.henko
		end
	end
	local list = narabi(raw)
	if kensu + 1 > jougen.kensu or henko + #item.henko > jougen.henko or #list + 1 > jougen.zentai then
		return nil, "ippai"
	end
	table.insert(list, item)
	return list, "tsuika"
end

export type Ichiran = {
	-- 決まっていない・付与を待つ・解決済み（当てた・当てない）の件数
	mikaiketsu: number,
	kettei: number,
	ateta: number,
	atenai: number,
	-- 解決していない保留の変更の数。本体に入ったか分からない量で、本体の量には足さない
	horyuHenko: number,
	-- 解決していない保留のうち、登録から nagabiki 秒以上たったもの（自動では何もしない）
	nagabiki: number,
	-- 解決していない保留のうち、版で照合できないかもしれないもの（手がかりが無いか、最初の試みから HOJI 秒以上）
	kigire: number,
	-- 全体の件数（解決済みも含む。上限の zentai と比べる）
	zentai: number,
}

-- 保留の鍵の一覧（運営が照合する順を決めるため）。ima は今の時刻（秒）
function HozonKakunin.ichiran(raw: unknown, ima: number, nagabiki: number): Ichiran
	local result =
		{ mikaiketsu = 0, kettei = 0, ateta = 0, atenai = 0, horyuHenko = 0, nagabiki = 0, kigire = 0, zentai = 0 }
	for _, item in HozonKakunin.readHoryu(raw) do
		if item.joutai == "kaiketsu" then
			local kekka = item.kekka
			if kekka and kekka.kind == "ateta" then
				result.ateta += 1
			else
				result.atenai += 1
			end
		else
			if item.joutai == "kettei" then
				result.kettei += 1
			else
				result.mikaiketsu += 1
			end
			result.horyuHenko += #item.henko
			if ima - item.toki >= nagabiki then
				result.nagabiki += 1
			end
			local tegakari = item.tegakari
			local hajime = if type(tegakari) == "table" then tegakari.hajime else nil
			if type(hajime) ~= "number" or ima - hajime >= HozonKakunin.HOJI then
				result.kigire += 1
			end
		end
		result.zentai += 1
	end
	return result
end

-- 版の履歴から、保留の (kara, made] を当てた書込が本体に入ったかを照合する。han は ListVersionsAsync で見えた版
-- （消えた版は無い）。手がかりが無いか、最初と最後の試みの系列が違えば nashi
function HozonKakunin.shogo(item: Horyu, han: { Han }): Shogo
	local tegakari = item.tegakari
	local mita = if type(tegakari) == "table" then tegakari.mita else nil
	local saigo = if type(tegakari) == "table" then tegakari.saigo else nil
	if mita == nil or saigo == nil or mita.e ~= saigo.e then
		return { kind = "nashi" }
	end
	local kaita: string?, bubun: string?, kaitenai: string? = nil, nil, nil
	for _, v in han do
		local jun = HozonKakunin.readJun(v.value)
		if jun and jun.e == mita.e then
			local mine: Entry? = nil
			for _, entry in HozonKakunin.readRireki(v.value) do
				if entry.id == item.id then
					mine = entry
				end
			end
			if mine and mine.n > item.kara then
				if mine.s <= saigo.s + 1 then
					if mine.n >= item.made then
						kaita = kaita or v.version
					else
						bubun = bubun or v.version
					end
				end
			elseif jun.s > saigo.s and jun.ochi <= mita.s then
				kaitenai = kaitenai or v.version
			end
		end
	end
	local ari = kaita or bubun
	if ari and kaitenai then
		return { kind = "mujun", version = `{ari},{kaitenai}` }
	end
	if kaita then
		return { kind = "kaita", version = kaita }
	end
	if bubun then
		return { kind = "bubun", version = bubun }
	end
	if kaitenai then
		return { kind = "kaitenai", version = kaitenai }
	end
	return { kind = "nashi" }
end

-- 照合の結果から決定の案（kettei に渡す種類と根拠）。書けていた・書けていないの証拠のときだけ。ほかは nil（人が決める）
function HozonKakunin.kimeNoAn(shogo: Shogo): (("ateru" | "atenai")?, string?)
	if shogo.kind == "kaita" then
		return "atenai", `han:{shogo.version} kaita`
	end
	if shogo.kind == "kaitenai" then
		return "ateru", `han:{shogo.version} kaitenai`
	end
	return nil, nil
end

-- 保留の変更を新しい記録に当てた量（本体とは別に見せ、照合に使う）。horyu は解決していない保留、ateta は解決で当てた保留
function HozonKakunin.ryou<Data, Change>(spec: Spec<Data, Change>, raw: unknown, kind: "horyu" | "ateta"): Data
	local data = spec.new()
	for _, item in HozonKakunin.readHoryu(raw) do
		local kekka = item.kekka
		local ateta = item.joutai == "kaiketsu" and kekka ~= nil and kekka.kind == "ateta"
		if (kind == "horyu" and item.joutai ~= "kaiketsu") or (kind == "ateta" and ateta) then
			for _, change in item.henko do
				data = spec.apply(data, change)
			end
		end
	end
	return data
end

-- 1. 決定を書く（保留の鍵の UpdateAsync）。kiroku 書いた / zumi 同じ決定がもうある / mujun 違う決定がもうある（変えない） /
-- konkyoNashi 根拠が空 / nai hid が無い
function HozonKakunin.kettei(
	raw: unknown,
	hid: string,
	k: { kind: "ateru" | "atenai", konkyo: string, dare: string, toki: number }
): ({ any }?, string)
	if string.match(k.konkyo, "%S") == nil then
		return nil, "konkyoNashi"
	end
	return hitotsu(raw, hid, function(horyu)
		local old = horyu.kettei
		if old then
			return nil, if old.kind == k.kind then "zumi" else "mujun"
		end
		horyu.kettei = { kind = k.kind, konkyo = k.konkyo, dare = k.dare, toki = k.toki, kid = `k:{hid}` }
		if k.kind == "atenai" then
			horyu.joutai = "kaiketsu"
			horyu.kekka = { kind = "atenai", dare = k.dare, toki = k.toki }
		else
			horyu.joutai = "kettei"
		end
		return horyu, "kiroku"
	end)
end

-- 本体に系列が無い（旧版か今の main が最後に書いた）とき、変更なしで 1 度書いて系列を付ける（UpdateAsync の変換の関数の中身）。
-- id は印の書き込みの ID。量は変えないので、書けたか分からなくてもやり直してよい
function HozonKakunin.shirushi<Data, Change>(spec: Spec<Data, Change>, raw: unknown, id: string, limit: number): any
	local k: Kakunin = { id = id, from = 0, upto = 0, mita = nil, mitaBase = nil, horyu = "nashi" }
	local written = HozonKakunin.kaku(spec, raw, k, {}, limit)
	return written
end

-- 2. 付与に着手する（保留の鍵の UpdateAsync）。mita は直前に読んだ本体の系列。もう書いてあれば変えない（付与を試したかもしれない後で
-- 新しくすると、前の付与を見落とす）。kiroku 書いた / zumi もう着手した / junNashi 本体に系列が無い（先に shirushi） /
-- mikettei 当てる決定が無い / kaiketsu 解決済み / nai hid が無い
function HozonKakunin.chakushu(raw: unknown, hid: string, mita: Jun?): ({ any }?, string)
	if mita == nil then
		return nil, "junNashi"
	end
	return hitotsu(raw, hid, function(horyu)
		local kettei = horyu.kettei
		if horyu.joutai == "kaiketsu" then
			return nil, "kaiketsu"
		end
		if horyu.joutai ~= "kettei" or kettei == nil or kettei.kind ~= "ateru" then
			return nil, "mikettei"
		end
		if kettei.mita then
			return nil, "zumi"
		end
		local kaeta = table.clone(kettei)
		kaeta.mita = mita
		horyu.kettei = kaeta
		return horyu, "kiroku"
	end)
end

-- 3. 当てると決めた保留を本体に書く（本体の UpdateAsync の変換の関数の中身）。付与を試したかどうかは覚えていなくてよい
-- （毎回、着手で書いた mita から判じる）。返り値は書く値（nil なら書かない）と結果。ateta 書く / zumi もう入っている /
-- fumei 判じられない（止めて人が照合する。当て直さない） / mikettei 決定か着手が無い / kaiketsu 解決済み
function HozonKakunin.fuyo<Data, Change>(spec: Spec<Data, Change>, raw: unknown, item: Horyu, limit: number): (any, string)
	local kettei = item.kettei
	if item.joutai == "kaiketsu" then
		return nil, "kaiketsu"
	end
	if item.joutai ~= "kettei" or kettei == nil or kettei.kind ~= "ateru" or kettei.mita == nil then
		return nil, "mikettei"
	end
	local k: Kakunin =
		{ id = kettei.kid, from = 0, upto = #item.henko, mita = kettei.mita, mitaBase = nil, horyu = "nashi" }
	local hantei = HozonKakunin.hantei(spec, raw, k)
	if hantei.kind == "Fumei" then
		return nil, "fumei"
	end
	if hantei.atete >= #item.henko then
		return nil, "zumi"
	end
	local written = HozonKakunin.kaku(spec, raw, k, item.henko, limit)
	return written, "ateta"
end

-- 4. 付与が入ったのを見てから解決済みにする（保留の鍵の UpdateAsync）。hontai は付与の後に見た本体の値（書けた値か、読んだ値）。
-- その履歴に kid が無ければ書かない。kiroku 書いた / zumi 解決済み / mikakunin 付与が見えない / mikettei 決定が無い / nai hid が無い
function HozonKakunin.kanryo(raw: unknown, hid: string, hontai: unknown, dare: string, toki: number): ({ any }?, string)
	return hitotsu(raw, hid, function(horyu)
		if horyu.joutai == "kaiketsu" then
			return nil, "zumi"
		end
		local kettei = horyu.kettei
		if horyu.joutai ~= "kettei" or kettei == nil then
			return nil, "mikettei"
		end
		local mieta = false
		for _, entry in HozonKakunin.readRireki(hontai) do
			if entry.id == kettei.kid and entry.n >= #horyu.henko then
				mieta = true
			end
		end
		if not mieta then
			return nil, "mikakunin"
		end
		horyu.joutai = "kaiketsu"
		horyu.kekka = { kind = "ateta", dare = dare, toki = toki, jun = HozonKakunin.readJun(hontai) }
		return horyu, "kiroku"
	end)
end

return HozonKakunin
