--!strict
-- 安全な置き場所が無くて出せない秘計の知らせ（HikeiNoticeOrikaeshi.haichiOf の Hoji）を、出さずに保持する間の記録
-- （#144 の PM判断 2026-11-14 11:00 の 4）。時計は呼ぶ側が渡す（クライアントは os.clock、テストは数）
--
-- - 保持している間は、読ませる時間（Config.luau の Hikei 節の NoticeTime）を減らさない（yomuNokoriOf は見せていた間だけ引く）
-- - 件数・会話の枠・入力の配置が変わって安全な置き場所ができたら出す（dasu）。保持した秒は 1 件ごとに足していく
-- - 決着・イベントシーン・帰還で戦闘の出撃メンバーの間から外れたら、保持している知らせをぜんぶ捨てる（kecchaku の Kecchaku。
--   古い知らせを持ち越さない）
--
-- 種類別の決まり（#144 の PM判断 2026-11-14 の 2・5。SHURUI・YUSEN）
-- - 重要な知らせ（操作の結果に関わる。失敗 Shippai・打ち消し Uchikeshi・期限切れ Kigengire）は、保持の秒で捨てない。
--   Config.luau の TouchControls 節の HikeiNoticeHojiMax 秒は「未解決を検出する目安」で、超えた保持を未解決（Mikaiketsu の
--   Jikan）に 1 回だけ数えて保持を続ける（mikaiketsuOf → mikaiketsuNi）
-- - 緊急性の低い知らせ（発動 Hatsudo）は、今までどおり HikeiNoticeHojiMax 秒で捨てる（kigenOf → suteru の Kigen）
-- - 保持（未表示）の容量は、見えている知らせの上限とは別に Config.luau の TouchControls 節の HikeiNoticeHoryuMax 件
--   （無限のキューにしない）。超えたら 1 件を落とす（afureOf → suteru の Yoryo）。落とす順は、低い知らせが先、同じなら
--   YUSEN の後ろの種類が先、同じ種類なら古い知らせが先。重要な知らせを落としたら未解決（Mikaiketsu の Yoryo）に数える
--   （黙って捨てない）
-- - 同じ操作・同じ結果の重複（種類・秘計・発動者・軍・失敗の理由がぜんぶ同じ。kagiOf）は、保持している知らせへまとめる
--   （matomeOf → matomeru。保持を増やさず、待った秒は最初の 1 件から数える）。1 つでも違えば別の知らせ
-- - 表示枠が空いたときに出す順（tsugiOf）は、YUSEN の前の種類が先、同じ種類なら古い知らせが先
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
	-- 集約の鍵（kagiOf。省くとまとめない）と、この知らせにまとめた重複の数
	kagi: string?,
	kasane: number,
	-- 保持が目安の秒を超えて、未解決（Jikan）に数えたか
	mikaiketsu: boolean,
	-- 分類（bunruiOf。分類を保留の容量と落とす順へ効かせる切り替えのときだけ。無ければ種類の表 SHURUI・YUSEN のまま）
	bunrui: Bunrui?,
}

-- 知らせの種類ごとの決まり。juyo は重要か（操作の結果に関わる。保持の秒で捨てない）
export type Shurui = {
	juyo: boolean,
}

-- 集約の鍵に使う知らせの中身（HikeiNotice.Notice と同じ欄）
export type Nakami = {
	kind: string,
	hikei: string?,
	userName: string,
	gun: string,
	reason: string?,
	-- 本人の操作の連番（本人の操作との対応づけの切り替えのときだけ渡す。違う操作の結果はまとめない）
	sousa: number?,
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
	-- 理由ごとの未解決の数（今までの合計。Jikan は保持が目安の秒を超えた、Yoryo は容量を超えて落とした重要な知らせ）と、
	-- まとめた重複の数
	mikaiketsu: { [string]: number },
	matome: number,
	-- 分類を付けて保持した知らせの、決めた理由ごとの数（Kiken・Sousa・Mikakutei・Shurui。分類を付けたことが無ければ空）
	bunrui: { [string]: number },
	-- 保持している間に効果が終わって、優先を下げた知らせの数（sageru）
	sage: number,
}

-- 捨てた理由（記録に書く順）。Yoryo（保持の容量を超えた）は記録の末尾に別の欄で書く
HikeiNoticeHoji.RIYU = { "Kigen", "Afure", "Kecchaku" }
-- 未解決の理由（記録に書く順）
HikeiNoticeHoji.MIKAIKETSU = { "Jikan", "Yoryo" }

-- 知らせの種類（HikeiNotice の kind）ごとの決まり
HikeiNoticeHoji.SHURUI = {
	Shippai = { juyo = true },
	Uchikeshi = { juyo = true },
	Kigengire = { juyo = true },
	Hatsudo = { juyo = false },
} :: { [string]: Shurui }
-- 種類の優先順（前ほど先に出し、後ろほど先に落とす）。失敗は本人の今の操作の結果、打ち消し・期限切れは 1 回しか来ない
-- 効果の変化、発動は成功の知らせ
HikeiNoticeHoji.YUSEN = { "Shippai", "Uchikeshi", "Kigengire", "Hatsudo" }

function HikeiNoticeHoji.new(): Jotai
	return {
		ken = {},
		saigo = "",
		saigoKen = nil,
		saigoJikan = 0,
		saicho = 0,
		saichoKen = nil,
		deta = 0,
		suteta = {},
		mikaiketsu = {},
		matome = 0,
		bunrui = {},
		sage = 0,
	}
end

-- 重要な知らせか（表に無い種類は、落とさない側の重要として扱う）
function HikeiNoticeHoji.juyoOf(shurui: string): boolean
	local kimari = HikeiNoticeHoji.SHURUI[shurui]
	return kimari == nil or kimari.juyo
end

-- 種類の優先順の番号（小さいほど先に出し、大きいほど先に落とす。表に無い種類は 0）
function HikeiNoticeHoji.yusenOf(shurui: string): number
	return table.find(HikeiNoticeHoji.YUSEN, shurui) or 0
end

-- 知らせの分類の入力（仮。#144 の PM判断 2026-11-14 15:51「発動はすべて低、を確定しない。誰の何の結果か・現在の判断に
-- 必要かで分類し、本人の操作結果と即時の危険情報を優先」）。dare は誰の秘計か（Honnin 本人・Mikata 味方の他人・Teki 敵。
-- 省くと分からない）、sousaKekka は本人の操作の結果か、kiken は即時の危険か（敵の落石・大火計・爆破罠・伏兵など。
-- 今のデータで分からなければ省く）。shurui だけなら今までの決まり（juyoOf・yusenOf）と同じ
export type BunruiInput = {
	shurui: string,
	dare: ("Honnin" | "Mikata" | "Teki")?,
	sousaKekka: boolean?,
	kiken: boolean?,
	-- 本人に対応が要るかを決める元データが無い（HikeiNoticeBunrui.nyuryokuOf。推測で低へ落とさない）
	mikakutei: boolean?,
	-- 本人が効果を直接受けた結果か（#144 の PM判断 2026-11-14 23:00 の 5。回避の予告ではなく、受けた結果）。Tsuzuku は受けた
	-- 状態が今も続いていて対応が要る、Owari は受けた瞬間に終わった結果（今から避けられる危険として扱わない）
	uketa: ("Tsuzuku" | "Owari")?,
}

export type Bunrui = {
	-- 重要か（保持の秒の目安で捨てない・落とすと未解決に数える）、優先順（小さいほど先に出し、大きいほど先に落とす）、
	-- 決めた理由（Kiken 即時の危険・UketaIma 本人が受けて今も続いている結果・Sousa 本人の操作の結果・UketaSumi 本人が受けて
	-- もう終わった結果・Mikakutei 元データが無くて未確定・Shurui 種類の表のまま）
	juyo: boolean,
	yusen: number,
	riyu: "Kiken" | "UketaIma" | "Sousa" | "UketaSumi" | "Mikakutei" | "Shurui",
	-- 容量を超えたときに落とす順（大きいほど先に落とす。省くと yusen）。出す順と違う分類だけ持つ: 本人が受けて今も続いている
	-- 結果は、出すのは先頭でも、落とすのは本人の操作の結果より先（受けた結果が本人の操作の結果を押し出さない。#144 の
	-- PM判断 2026-11-15 09:45）
	otosu: number?,
}

-- 分類の理由（記録に書く順）
HikeiNoticeHoji.BUNRUI = { "Kiken", "UketaIma", "Sousa", "UketaSumi", "Mikakutei", "Shurui" }

-- 知らせの分類（分類を保留の容量と落とす順へ効かせる切り替えのときだけ使う）
-- - 出す順（yusen）: 即時の危険・本人が受けて今も続いている結果（対応が要る）→ 本人の操作の結果（発動でも重要）→ 未確定 →
--   本人が受けてもう終わった結果（緊急として扱わない）→ 種類の表（敵・味方の他人の発動は今までどおり低い）
-- - 落とす順（otosu。先に落とすほうから）: 種類の表 → 受けて終わった結果 → 未確定 → 受けて続いている結果 → 本人の操作の
--   結果 → 即時の危険。受けた結果は、本人の操作の結果を押し出さない（#144 の PM判断 2026-11-15 09:45）
function HikeiNoticeHoji.bunruiOf(input: BunruiInput): Bunrui
	local shurui = HikeiNoticeHoji.yusenOf(input.shurui)
	local sukoshi = shurui / (#HikeiNoticeHoji.YUSEN + 1)
	if input.kiken then
		return { juyo = true, yusen = -2 + sukoshi, riyu = "Kiken" }
	end
	-- 本人が受けて今も続いている結果は、即時の危険と同じ先頭に出す（今も対応が要る）。落とすのは、本人の操作の結果の
	-- いちばん後ろ（発動の -0.2）より先、未確定（発動は -0.1）より後
	if input.uketa == "Tsuzuku" then
		return { juyo = true, yusen = -2 + sukoshi, riyu = "UketaIma", otosu = -0.15 + sukoshi / 100 }
	end
	if input.sousaKekka or (input.sousaKekka == nil and input.dare == "Honnin" and input.shurui == "Shippai") then
		return { juyo = true, yusen = -1 + sukoshi, riyu = "Sousa" }
	end
	-- 本人が受けてもう終わった結果は、重要として残す（受けた事実を秒で捨てない）が、緊急として扱わない: 未確定（発動は -0.1）
	-- より後ろ、種類の表（0 以上）より先
	if input.uketa == "Owari" then
		return { juyo = true, yusen = -0.06 + sukoshi / 16, riyu = "UketaSumi" }
	end
	-- 未確定は低へ落とさない（重要として保持の秒で捨てず、落とすのは種類の表の知らせより後。出す順は危険・操作の結果の次）
	if input.mikakutei then
		return { juyo = true, yusen = -0.5 + sukoshi / 2, riyu = "Mikakutei" }
	end
	return { juyo = HikeiNoticeHoji.juyoOf(input.shurui), yusen = shurui, riyu = "Shurui" }
end

-- 見えている古い知らせ furui が、受け取ったばかりの知らせ shin に表示枠をゆずるか（分類が無ければ今までどおりゆずる）。
-- 本人が受けた結果（UketaIma・UketaSumi）は、見えている本人の操作の結果（Sousa）にゆずらせない（読ませる時間が終わるまで
-- 保持で待つ。受けた結果が本人の操作の結果を押し出さない）
--
-- mamoru（切り替え HikeiNoticeSousaMamoru。#144 の PM判断 2026-11-15 13:45。省くと今までどおり）なら、見えている本人の操作の
-- 結果は、出す順が本人の操作の結果より後ろの知らせ（未確定 Mikakutei・種類の表のまま Shurui。期限切れなど）にもゆずらない
-- （低い知らせは保持で待つ）。ゆずるのは、即時の危険（Kiken）と、本人の新しい操作の結果（Sousa）だけ。分類の理由で比べる
-- （優先順の数は種類の端数を含むので、本人の新しい発動が古い失敗を置き換えられなくなる）
--
-- tsuzuku（切り替え HikeiNoticeKeizokuMamoru が入っていて、見えている furui の効果が今も続いていると確かめられたときだけ
-- true。#144 の PM判断 2026-11-15 15:45「表示中で対処が必要な継続効果も、期限切れ等の低優先の新着では押し出さない」。省くと
-- 今までどおり）なら、見えている「本人が受けて今も続いている結果」（UketaIma）も、低い知らせ（未確定・受けて終わった結果・
-- 種類の表のまま）にゆずらない。ゆずるのは、即時の危険（Kiken）・新しく受けた続いている結果（UketaIma）・本人の操作の
-- 結果（Sousa。本人の操作の結果を待たせない）だけ。効果が終わった・続いているか分からない知らせは守らない（呼ぶ側が
-- tsuzuku を false にする。予約枠を作らない）
function HikeiNoticeHoji.yuzuruOf(shin: Bunrui?, furui: Bunrui?, mamoru: boolean?, tsuzuku: boolean?): boolean
	if not shin or not furui then
		return true
	end
	if tsuzuku and furui.riyu == "UketaIma" then
		return shin.riyu == "Kiken" or shin.riyu == "UketaIma" or shin.riyu == "Sousa"
	end
	if furui.riyu ~= "Sousa" then
		return true
	end
	if mamoru then
		return shin.riyu == "Kiken" or shin.riyu == "Sousa"
	end
	return not (shin.riyu == "UketaIma" or shin.riyu == "UketaSumi")
end

-- 本人が受けた効果が今も続いているかの見張り（#144 の PM判断 2026-11-15 11:45「保持中に効果が終われば優先を下げる」）。
-- mita は続いているのを 1 回でも確かめたか、ima は今の事実（true は続いている、false は続いていない、nil は分からない）。
-- 新しい mita と、終わったと分かったか（続いているのを確かめた後で、続いていないと確かめたときだけ。分からない間と、
-- 1 回も確かめていない間は終わったことにしない。経った秒数やほかの知らせからは決めない）を返す
function HikeiNoticeHoji.owariOf(mita: boolean, ima: boolean?): (boolean, boolean)
	if ima == true then
		return true, false
	end
	return mita, mita and ima == false
end

-- 見えている「本人が受けて今も続いている結果」を守るか（yuzuruOf の tsuzuku）。on は切り替え HikeiNoticeKeizokuMamoru、
-- ima は今の事実（true は続いている、false は続いていない、nil は分からない: 見張りの無い秘計・体が無い間）。続いていると
-- 確かめられた間だけ守る（分からない間・終わった後は守らない。経った秒数からは決めない）
function HikeiNoticeHoji.tsuzukuOf(on: boolean, ima: boolean?): boolean
	return on and ima == true
end

-- 置けない本人の失敗を、短い文で置けるか確かめるか（切り替え HikeiNoticeShippaiTanbun。#144 の PM判断 2026-11-15 15:45
-- 「小画面で全文が置けない時は、同じ失敗理由が分かる短文を既存の空きに出す比較から。空きがなければ保持」）
export type TanbunInput = {
	-- 切り替えが入っているか
	on: boolean,
	-- 知らせの種類と、全文が保持になった理由（HikeiNoticeOrikaeshi の Haichi の riyu。「絞れない理由/上に置けない理由」）
	shurui: string,
	riyu: string,
	-- 短い文があるか（HikeiNotice.tanbunOf）、いま短い文にしているか、短い文でも置けなかったか（実描画で入らなかった・
	-- 置いた後で置けなくなった。配置か会話の枠が変わるまで試さない）、いま見えているか（見えている知らせの文は替えない）
	ari: boolean,
	chu: boolean,
	ng: boolean,
	mieru: boolean,
}

-- 短い文を試すのは、失敗（本人にしか届かない。本人の操作の結果）で、全文が固定札に掛かって保持になるときだけ。表示枠の
-- 空き待ち（Waku・Jun）や、ほかの理由だけの保持には使わない
function HikeiNoticeHoji.tanbunNiOf(input: TanbunInput): boolean
	if not input.on or input.shurui ~= "Shippai" or not input.ari then
		return false
	end
	if input.chu or input.ng or input.mieru then
		return false
	end
	return string.find(input.riyu, "KoteiFuda", 1, true) ~= nil
end

-- 集約の鍵。種類・秘計・発動者の軍・失敗の理由・発動者の名前がぜんぶ同じ知らせだけが同じ鍵になる
-- sousa（本人の操作の連番）を渡すと鍵の後ろに付き、違う操作の結果は同じ鍵にならない
function HikeiNoticeHoji.kagiOf(n: Nakami): string
	local kagi = table.concat({ n.kind, n.hikei or "", n.gun, n.reason or "", n.userName }, "|")
	if n.sousa then
		kagi ..= `|#{n.sousa}`
	end
	return kagi
end

-- 保持している知らせが重要か・優先順（分類が付いていれば分類、無ければ種類の表）
local function juyoKen(ken: Ken): boolean
	local bunrui = ken.bunrui
	if bunrui then
		return bunrui.juyo
	end
	return HikeiNoticeHoji.juyoOf(ken.shurui)
end

local function yusenKen(ken: Ken): number
	local bunrui = ken.bunrui
	if bunrui then
		return bunrui.yusen
	end
	return HikeiNoticeHoji.yusenOf(ken.shurui)
end

-- 保持している知らせの、容量を超えたときに落とす順（分類の otosu、無ければ出す順と同じ）
local function otosuKen(ken: Ken): number
	local bunrui = ken.bunrui
	if bunrui and bunrui.otosu then
		return bunrui.otosu
	end
	return yusenKen(ken)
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

-- 知らせ id の保持を始める（もう保持していれば、理由と要る大きさだけ書き換える）。kagi は集約の鍵（最初の 1 回だけ覚える）。
-- bunrui は分類（最初の 1 回だけ覚える。省くと種類の表のまま）
function HikeiNoticeHoji.hajimeru(
	j: Jotai,
	id: number,
	shurui: string,
	iruHaba: number,
	iruTakasa: number,
	riyu: string,
	now: number,
	kagi: string?,
	bunrui: Bunrui?
)
	local ken = j.ken[id]
	if not ken then
		ken = {
			shurui = shurui,
			iruHaba = iruHaba,
			iruTakasa = iruTakasa,
			riyu = riyu,
			goukei = 0,
			kara = nil,
			kagi = kagi,
			kasane = 0,
			mikaiketsu = false,
			bunrui = bunrui,
		}
		j.ken[id] = ken
		if bunrui then
			j.bunrui[bunrui.riyu] = (j.bunrui[bunrui.riyu] or 0) + 1
		end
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
	-- 容量を超えて重要な知らせを失ったら、未解決に数える（黙って捨てない）
	if riyu == "Yoryo" and juyoKen(ken) then
		j.mikaiketsu.Yoryo = (j.mikaiketsu.Yoryo or 0) + 1
	end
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

-- 保持の上限 max 秒に達した、緊急性の低い知らせ（id の小さい順。捨てる）。重要な知らせは入れない（mikaiketsuOf）
function HikeiNoticeHoji.kigenOf(j: Jotai, now: number, max: number): { number }
	local ids: { number } = {}
	for id, ken in j.ken do
		if ken.kara and not juyoKen(ken) and HikeiNoticeHoji.jikanOf(j, id, now) >= max - 1e-6 then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

-- 保持が目安の max 秒に達した重要な知らせのうち、まだ未解決に数えていないもの（id の小さい順。捨てない）
function HikeiNoticeHoji.mikaiketsuOf(j: Jotai, now: number, max: number): { number }
	local ids: { number } = {}
	for id, ken in j.ken do
		if ken.kara and not ken.mikaiketsu and juyoKen(ken) and HikeiNoticeHoji.jikanOf(j, id, now) >= max - 1e-6 then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

-- 知らせ id を未解決（Jikan）に数える（1 件につき 1 回だけ）。数えたか
function HikeiNoticeHoji.mikaiketsuNi(j: Jotai, id: number, now: number): boolean
	local ken = j.ken[id]
	if not ken or not ken.kara or ken.mikaiketsu then
		return false
	end
	ken.mikaiketsu = true
	j.mikaiketsu.Jikan = (j.mikaiketsu.Jikan or 0) + 1
	j.saigo, j.saigoKen, j.saigoJikan = "Mikaiketsu:Jikan", ken, HikeiNoticeHoji.jikanOf(j, id, now)
	return true
end

-- 知らせ id を未解決（Jikan）に数えたか
function HikeiNoticeHoji.mikaiketsuChu(j: Jotai, id: number): boolean
	local ken = j.ken[id]
	return ken ~= nil and ken.mikaiketsu
end

-- 未解決に数えたまま、今も保持している知らせの数
function HikeiNoticeHoji.mikaiketsuKazuOf(j: Jotai): number
	local kazu = 0
	for _, ken in j.ken do
		if ken.kara and ken.mikaiketsu then
			kazu += 1
		end
	end
	return kazu
end

-- 同じ鍵（kagiOf）の保持している知らせ（いちばん古い id。無ければ nil）
function HikeiNoticeHoji.matomeOf(j: Jotai, kagi: string): number?
	local mitsuketa: number? = nil
	for id, ken in j.ken do
		if ken.kara and ken.kagi == kagi and (mitsuketa == nil or id < mitsuketa) then
			mitsuketa = id
		end
	end
	return mitsuketa
end

-- 同じ操作・同じ結果の重複を、保持している知らせ id へまとめる（保持を増やさない）。まとめたか
function HikeiNoticeHoji.matomeru(j: Jotai, id: number, now: number): boolean
	local ken = j.ken[id]
	if not ken or not ken.kara then
		return false
	end
	ken.kasane += 1
	j.matome += 1
	j.saigo, j.saigoKen, j.saigoJikan = "Matome", ken, HikeiNoticeHoji.jikanOf(j, id, now)
	return true
end

-- 知らせ id にまとめた重複の数
function HikeiNoticeHoji.kasaneOf(j: Jotai, id: number): number
	local ken = j.ken[id]
	return if ken then ken.kasane else 0
end

-- 保持している知らせ id の、本人が受けた効果が終わった。受けて今も続いている結果（UketaIma）の分類を、受けてもう終わった
-- 結果（UketaSumi）へ下げる（出す順は本人の操作の結果・未確定の後ろ、落とす順は本人の操作の結果・未確定・続いている結果より
-- 先。重要のままで、保持の秒では捨てない）。下げた後の分類を返す（呼ぶ側の控えも同じ値に書き換える）。保持していない・
-- 分類が UketaIma でない知らせは何もせず nil
function HikeiNoticeHoji.sageru(j: Jotai, id: number): Bunrui?
	local ken = j.ken[id]
	if not ken or not ken.kara then
		return nil
	end
	local mae = ken.bunrui
	if not mae or mae.riyu ~= "UketaIma" then
		return nil
	end
	local ato = HikeiNoticeHoji.bunruiOf({ shurui = ken.shurui, uketa = "Owari" })
	ken.bunrui = ato
	j.sage += 1
	return ato
end

-- 保持している間に優先を下げた知らせの数（今までの合計）
function HikeiNoticeHoji.sageKazuOf(j: Jotai): number
	return j.sage
end

-- 保持している知らせを、落とす順に並べる（低い知らせが先、同じなら落とす順（otosuKen）の大きい知らせが先、同じなら古い id が先）
local function otosuJun(j: Jotai): { number }
	local ids: { number } = {}
	for id, ken in j.ken do
		if ken.kara then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a: number, b: number): boolean
		local ka, kb = j.ken[a], j.ken[b]
		local ja, jb = juyoKen(ka), juyoKen(kb)
		if ja ~= jb then
			return not ja
		end
		local ya, yb = otosuKen(ka), otosuKen(kb)
		if ya ~= yb then
			return ya > yb
		end
		return a < b
	end)
	return ids
end

-- 保持（未表示）が容量 max 件を超えているとき、落とす知らせ（1 件。超えていなければ nil）。呼ぶ側が suteru の Yoryo で捨て、
-- 超えている間くり返す
function HikeiNoticeHoji.afureOf(j: Jotai, max: number): number?
	local ids = otosuJun(j)
	if #ids <= max then
		return nil
	end
	return ids[1]
end

-- 表示枠が kazu 件空いたときに、保持から出してみる知らせ（優先順の前の種類が先、同じ種類なら古い id が先。kazu 件まで）
function HikeiNoticeHoji.tsugiOf(j: Jotai, kazu: number): { number }
	local ids: { number } = {}
	for id, ken in j.ken do
		if ken.kara then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a: number, b: number): boolean
		local ya, yb = yusenKen(j.ken[a]), yusenKen(j.ken[b])
		if ya ~= yb then
			return ya < yb
		end
		return a < b
	end)
	local tsugi: { number } = {}
	for i = 1, math.min(math.max(kazu, 0), #ids) do
		tsugi[i] = ids[i]
	end
	return tsugi
end

-- 受け取ったばかりで、まだ保持していない知らせ（優先順で選ぶ切り替え HikeiNoticeYusenJun のときに、保持している知らせと
-- 並べて比べる。#144 の PM判断 2026-11-15 13:45「新着は空き枠を直接取らず、表示可能な保持中の通知と同じ優先順で選ぶ」）
export type Shin = {
	id: number,
	shurui: string,
	bunrui: Bunrui?,
}

local function yusenShin(shin: Shin): number
	local bunrui = shin.bunrui
	if bunrui then
		return bunrui.yusen
	end
	return HikeiNoticeHoji.yusenOf(shin.shurui)
end

-- 表示枠が kazu 件空いたときに出してみる知らせを、保持している知らせと受け取ったばかりの知らせ shin を合わせた中から選ぶ
-- （tsugiOf と同じ順: 優先順の前が先、同じ優先なら古い id が先。保持している知らせの分類は、下げた後（sageru）の今の値）。
-- nozoku は、もう試して置けなかった知らせ（とばして次の知らせを選ぶ。置けない先頭が枠を占有しない）。shin が空なら
-- tsugiOf と同じ
function HikeiNoticeHoji.junOf(j: Jotai, shin: { Shin }, kazu: number, nozoku: { [number]: boolean }?): { number }
	local yusen: { [number]: number } = {}
	local ids: { number } = {}
	for id, ken in j.ken do
		if ken.kara and not (nozoku and nozoku[id]) then
			yusen[id] = yusenKen(ken)
			table.insert(ids, id)
		end
	end
	for _, each in shin do
		if yusen[each.id] == nil and not (nozoku and nozoku[each.id]) then
			yusen[each.id] = yusenShin(each)
			table.insert(ids, each.id)
		end
	end
	table.sort(ids, function(a: number, b: number): boolean
		if yusen[a] ~= yusen[b] then
			return yusen[a] < yusen[b]
		end
		return a < b
	end)
	local tsugi: { number } = {}
	for i = 1, math.min(math.max(kazu, 0), #ids) do
		tsugi[i] = ids[i]
	end
	return tsugi
end

-- 受け取ったばかりの知らせ shin より先に出す知らせを保持しているか（優先順が前か、同じ優先で古い）。保持していれば、
-- shin は見えている知らせと入れ替わらずに保持で待つ（待っていた知らせが、後から届いた知らせに抜かれない）
function HikeiNoticeHoji.sakiAriOf(j: Jotai, shin: Shin): boolean
	local jibun = yusenShin(shin)
	for id, ken in j.ken do
		if ken.kara and id ~= shin.id then
			local yusen = yusenKen(ken)
			if yusen < jibun or (yusen == jibun and id < shin.id) then
				return true
			end
		end
	end
	return false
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
-- 種類:要る幅x高さ deta=出した数 suteta=Kigen:数,Afure:数,Kecchaku:数 yoryo=容量で落とした数 mikaiketsu=Jikan:数,Yoryo:数
-- mi=未解決のまま今保持している数 matome=まとめた重複の数」（大きさは実際のピクセル。saicho は終わった保持と今の保持のうち
-- 長いほう。最後の出来事は Hoji・Deta・Suteta:理由・Mikaiketsu:Jikan・Matome。yoryo から後ろは 2026-11-14 に末尾へ足した）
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
	if (j.saigo == "Hoji" or j.saigo == "Mikaiketsu:Jikan" or j.saigo == "Matome") and saigoKen and saigoKen.kara then
		jikan = saigoKen.goukei + math.max(now - saigoKen.kara, 0)
	end
	local mikaiketsu: { string } = {}
	for _, riyu in HikeiNoticeHoji.MIKAIKETSU do
		table.insert(mikaiketsu, `{riyu}:{j.mikaiketsu[riyu] or 0}`)
	end
	return string.format(
		"%s %s t=%.1f riyu=%s | ima=%d saicho=%.1f %s deta=%d suteta=%s yoryo=%d mikaiketsu=%s mi=%d matome=%d",
		j.saigo,
		kenOf(saigoKen),
		jikan,
		if saigoKen then saigoKen.riyu else "-",
		HikeiNoticeHoji.kazuOf(j),
		saicho,
		kenOf(saichoKen),
		j.deta,
		table.concat(suteta, ","),
		j.suteta.Yoryo or 0,
		table.concat(mikaiketsu, ","),
		HikeiNoticeHoji.mikaiketsuKazuOf(j),
		j.matome
	)
end

-- 分類の記録（List の Attribute の BunruiKiroku）。「Kiken:数,UketaIma:数,Sousa:数,UketaSumi:数,Mikakutei:数,Shurui:数」（分類を付けて保持した知らせの
-- 今までの合計。分類を付けたことが無ければ ""）
function HikeiNoticeHoji.bunruiKirokuOf(j: Jotai): string
	if next(j.bunrui) == nil then
		return ""
	end
	local parts: { string } = {}
	for _, riyu in HikeiNoticeHoji.BUNRUI do
		table.insert(parts, `{riyu}:{j.bunrui[riyu] or 0}`)
	end
	return table.concat(parts, ",")
end

-- 知らせ id の分類の理由（分類が付いていなければ nil）
function HikeiNoticeHoji.bunruiRiyuOf(j: Jotai, id: number): string?
	local ken = j.ken[id]
	return if ken and ken.bunrui then ken.bunrui.riyu else nil
end

-- 知らせ 1 件の記録（List の Attribute の SaigoMieta・ShiraseKiroku）
export type Shirase = {
	id: number,
	shurui: string,
	-- 置き場所（Moto・Ue・Shiboru。1 回も見せていなければ "-"）
	basho: string,
	-- 受け取ってから初めて見えるまでの秒（1 回も見せていなければ、受け取ってから終わるまでの秒）
	machi: number,
	-- 見えていた秒（隠していた間は入れない。まだ終わっていなければ nil）
	yomi: number?,
	-- 終わり方（Kieta は読ませる時間が終わった、Oshidashi は新しい知らせと入れ替わった、Suteta:理由 は見せずに捨てた。
	-- まだ終わっていなければ nil）
	owari: string?,
	-- 未解決に数えた理由（Jikan・Yoryo を + でつなぐ。無ければ ""）
	mikaiketsu: string,
	-- まとめた重複の数
	kasane: number,
	-- その時（見せた時・終わった時）に戦闘の出撃メンバーの間だったか（まだ有効な知らせか）
	yuko: boolean,
	-- 本人の操作の連番（サーバーが付けた知らせだけ）と、分類の理由（分類を付けた知らせだけ）
	sousa: number?,
	bunrui: string?,
	-- 短い文で見えていた秒（短い文で 1 回でも見せた知らせだけ。yomi の内数）
	tanbun: number?,
}

-- 「id:種類 basho=置き場所 machi=見えるまでの秒 [yomi=見えていた秒 owari=終わり方] mk=未解決の理由（無ければ -）
-- matome=まとめた数 yuko=1|0 [op=本人の操作の連番] [bn=分類の理由] [tb=短い文で見えていた秒]」（op・bn はあるときだけ
-- 末尾に付く。2026-11-14。tb は短い文で見せた知らせだけ。2026-11-15）
function HikeiNoticeHoji.shiraseOf(k: Shirase): string
	local owari = ""
	if k.owari then
		owari = string.format(" yomi=%.2f owari=%s", k.yomi or 0, k.owari)
	end
	local ato = ""
	if k.sousa then
		ato ..= string.format(" op=%d", k.sousa)
	end
	if k.bunrui then
		ato ..= ` bn={k.bunrui}`
	end
	if k.tanbun then
		ato ..= string.format(" tb=%.2f", k.tanbun)
	end
	return string.format(
		"%d:%s basho=%s machi=%.2f%s mk=%s matome=%d yuko=%d%s",
		k.id,
		k.shurui,
		k.basho,
		k.machi,
		owari,
		if k.mikaiketsu == "" then "-" else k.mikaiketsu,
		k.kasane,
		if k.yuko then 1 else 0,
		ato
	)
end

-- 知らせの記録を新しい順に max 件まで残して " | " でつなぐ（kiroku を書き換える）
function HikeiNoticeHoji.shiraseTasu(kiroku: { string }, shirase: string, max: number): string
	table.insert(kiroku, 1, shirase)
	while #kiroku > math.max(max, 1) do
		table.remove(kiroku)
	end
	return table.concat(kiroku, " | ")
end

return HikeiNoticeHoji
