--!strict
-- 安全な置き場所が無くて出せない秘計の知らせ（HikeiNoticeOrikaeshi.haichiOf の Hoji）を、出さずに保持する間の記録
-- （#144 の PM判断 2026-11-14 11:00 の 4）。時計は呼ぶ側が渡す（クライアントは os.clock、テストは数）
--
-- - 保持している間は、読ませる時間（Config.luau の Hikei 節の NoticeTime）を減らさない（yomuNokoriOf は見せていた間だけ引く）
-- - 件数・会話の枠・入力の配置が変わって安全な置き場所ができたら出す（dasu）。保持した秒は 1 件ごとに足していき、
--   Config.luau の TouchControls 節の HikeiNoticeHojiMax 秒に達したら捨てる（kigenOf → suteru の Kigen）。無期限に後回しにしない
-- - 並びの上限を超えて新しい知らせに押し出されたら捨てる（Afure）。決着・イベントシーン・帰還で戦闘の出撃メンバーの間から
--   外れたら、保持している知らせをぜんぶ捨てる（kecchaku の Kecchaku。古い知らせを持ち越さない）
-- - 次の判断の材料に、いちばん長い保持（秒・知らせの種類・元の幅で要る幅と高さ）と、出した数・理由ごとの捨てた数を残す
--   （kirokuOf。HikeiNoticeController が List の Attribute の SaigoHoji に書く）
local HikeiNoticeHoji = {}

export type Ken = {
	-- 知らせの種類（HikeiNotice の kind）
	shurui: string,
	-- 元の幅で全文を出すのに要る幅と高さ（実際のピクセル）と、置けない理由（Haichi の riyu）
	iruHaba: number,
	iruTakasa: number,
	riyu: string,
	-- 今までに保持した秒（今の保持は入れない）と、今の保持を始めた時刻（保持していなければ nil）
	goukei: number,
	kara: number?,
}

export type Jotai = {
	ken: { [number]: Ken },
	-- 最後の出来事（Hoji・Deta・Suteta:理由）とその知らせ・保持した秒
	saigo: string,
	saigoKen: Ken?,
	saigoJikan: number,
	-- いちばん長い保持（終わった保持）
	saicho: number,
	saichoKen: Ken?,
	-- 保持から出した数と、理由ごとの捨てた数
	deta: number,
	suteta: { [string]: number },
}

-- 捨てた理由（記録に書く順）
HikeiNoticeHoji.RIYU = { "Kigen", "Afure", "Kecchaku" }

function HikeiNoticeHoji.new(): Jotai
	return { ken = {}, saigo = "", saigoKen = nil, saigoJikan = 0, saicho = 0, saichoKen = nil, deta = 0, suteta = {} }
end

-- 知らせ id の今までに保持した秒（保持したことが無ければ 0）
function HikeiNoticeHoji.jikanOf(j: Jotai, id: number, now: number): number
	local ken = j.ken[id]
	if not ken then
		return 0
	end
	return ken.goukei + (if ken.kara then math.max(now - ken.kara, 0) else 0)
end

-- 知らせ id を保持しているか
function HikeiNoticeHoji.hojiChu(j: Jotai, id: number): boolean
	local ken = j.ken[id]
	return ken ~= nil and ken.kara ~= nil
end

-- 保持している知らせの数
function HikeiNoticeHoji.kazuOf(j: Jotai): number
	local kazu = 0
	for _, ken in j.ken do
		if ken.kara then
			kazu += 1
		end
	end
	return kazu
end

-- 知らせ id の保持を始める（もう保持していれば、理由と要る大きさだけ書き換える）
function HikeiNoticeHoji.hajimeru(
	j: Jotai,
	id: number,
	shurui: string,
	iruHaba: number,
	iruTakasa: number,
	riyu: string,
	now: number
)
	local ken = j.ken[id]
	if not ken then
		ken = { shurui = shurui, iruHaba = iruHaba, iruTakasa = iruTakasa, riyu = riyu, goukei = 0, kara = nil }
		j.ken[id] = ken
	end
	ken.iruHaba, ken.iruTakasa, ken.riyu = iruHaba, iruTakasa, riyu
	if ken.kara then
		return
	end
	ken.kara = now
	j.saigo, j.saigoKen, j.saigoJikan = "Hoji", ken, ken.goukei
end

local function owaru(j: Jotai, ken: Ken, now: number): number
	if ken.kara then
		ken.goukei += math.max(now - ken.kara, 0)
		ken.kara = nil
	end
	if ken.goukei > j.saicho then
		j.saicho, j.saichoKen = ken.goukei, ken
	end
	return ken.goukei
end

-- 安全な置き場所ができたので、知らせ id を保持から出す。保持していた秒の合計を返す（保持していなければ nil）
function HikeiNoticeHoji.dasu(j: Jotai, id: number, now: number): number?
	local ken = j.ken[id]
	if not ken or not ken.kara then
		return nil
	end
	local jikan = owaru(j, ken, now)
	j.deta += 1
	j.saigo, j.saigoKen, j.saigoJikan = "Deta", ken, jikan
	return jikan
end

-- 知らせ id が無くなった。保持したままなら捨てた数に riyu で数える（出した後に消えた知らせは数えない）。捨てたか
function HikeiNoticeHoji.suteru(j: Jotai, id: number, riyu: string, now: number): boolean
	local ken = j.ken[id]
	if not ken then
		return false
	end
	j.ken[id] = nil
	if not ken.kara then
		return false
	end
	local jikan = owaru(j, ken, now)
	j.suteta[riyu] = (j.suteta[riyu] or 0) + 1
	j.saigo, j.saigoKen, j.saigoJikan = `Suteta:{riyu}`, ken, jikan
	return true
end

-- 保持の上限 max 秒までの残り（保持していなければ nil）
function HikeiNoticeHoji.nokoriOf(j: Jotai, id: number, now: number, max: number): number?
	if not HikeiNoticeHoji.hojiChu(j, id) then
		return nil
	end
	return math.max(max - HikeiNoticeHoji.jikanOf(j, id, now), 0)
end

-- 保持の上限 max 秒に達した知らせ（id の小さい順）
function HikeiNoticeHoji.kigenOf(j: Jotai, now: number, max: number): { number }
	local ids: { number } = {}
	for id, ken in j.ken do
		if ken.kara and HikeiNoticeHoji.jikanOf(j, id, now) >= max - 1e-6 then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

-- 決着・イベントシーン・帰還。保持している知らせをぜんぶ捨てる。捨てた知らせ（id の小さい順）を返す
function HikeiNoticeHoji.kecchaku(j: Jotai, now: number): { number }
	local ids: { number } = {}
	for id, ken in j.ken do
		if ken.kara then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	for _, id in ids do
		HikeiNoticeHoji.suteru(j, id, "Kecchaku", now)
	end
	return ids
end

-- 読ませる時間の残り。nokori は見せ始めたときの残り、miseta は見せ始めた時刻。見せていた間だけ引く（保持や測定で隠していた
-- 間は引かない。隠すときにこの値を覚え、次に見せるときの残りにする）
function HikeiNoticeHoji.yomuNokoriOf(nokori: number, miseta: number, now: number): number
	return math.max(nokori - math.max(now - miseta, 0), 0)
end

local function kenOf(ken: Ken?): string
	if not ken then
		return "-"
	end
	return `{ken.shurui}:{math.round(ken.iruHaba)}x{math.round(ken.iruTakasa)}`
end

-- 記録（List の Attribute の SaigoHoji）。出来事が無ければ ""
-- 「最後の出来事 種類:要る幅x高さ t=保持した秒 riyu=絞れない理由/上に置けない理由 | ima=今保持している数 saicho=いちばん長い保持の秒
-- 種類:要る幅x高さ deta=出した数 suteta=Kigen:数,Afure:数,Kecchaku:数」（大きさは実際のピクセル。saicho は終わった保持と今の
-- 保持のうち長いほう）
function HikeiNoticeHoji.kirokuOf(j: Jotai, now: number): string
	if j.saigo == "" then
		return ""
	end
	local saicho, saichoKen = j.saicho, j.saichoKen
	local ids: { number } = {}
	for id in j.ken do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		local jikan = HikeiNoticeHoji.jikanOf(j, id, now)
		if j.ken[id].kara and jikan > saicho then
			saicho, saichoKen = jikan, j.ken[id]
		end
	end
	local suteta: { string } = {}
	for _, riyu in HikeiNoticeHoji.RIYU do
		table.insert(suteta, `{riyu}:{j.suteta[riyu] or 0}`)
	end
	local saigoKen = j.saigoKen
	local jikan = j.saigoJikan
	if j.saigo == "Hoji" and saigoKen and saigoKen.kara then
		jikan = saigoKen.goukei + math.max(now - saigoKen.kara, 0)
	end
	return string.format(
		"%s %s t=%.1f riyu=%s | ima=%d saicho=%.1f %s deta=%d suteta=%s",
		j.saigo,
		kenOf(saigoKen),
		jikan,
		if saigoKen then saigoKen.riyu else "-",
		HikeiNoticeHoji.kazuOf(j),
		saicho,
		kenOf(saichoKen),
		j.deta,
		table.concat(suteta, ",")
	)
end

return HikeiNoticeHoji
