--!strict
-- 秘計の知らせの分類の入力を、知らせの中身から決める（#144 の PM判断 2026-11-14 19:54 の 3）。Roblox の API は使わない。
--
-- - 本人の発動・失敗・打ち消し・期限切れ（dare が Honnin）は、本人の操作の結果
-- - 敵の発動は、秘計の名前だけで全員に危険と決めない。「本人に対応が要るか」を、サーバーが知らせに載せた項目
--   （HikeiNotice.Notice の dare・eikyo）で決められる秘計だけ決め、元データが無い秘計は未確定（mikakutei）を返す
--   （推測で低へ落とさない）
-- - 決めた入力を HikeiNoticeHoji.bunruiOf へ渡す。保留の容量と落とす順へ効かせるのは、Config.luau の TouchControls 節の
--   HikeiNoticeBunrui（既定は off）のときだけ（HikeiNoticeController）
--
-- 秘計ごとの、敵が発動したときに判定に使えるデータ（HYO。docs/design.md の「秘計の知らせの分類」の表と同じ内容）
-- - Hokoku: 発動した瞬間に実際に効果がかかったプレイヤーをサーバーが知っている（eikyo が Jibun なら本人が受けた結果、
--   Nashi なら種類の表のまま。範囲にいても無敵などでかからなかった人は Nashi。kakattaOf。#144 の PM判断 2026-11-15 09:45）。知らせは効果の後に届くので、回避の予告ではない（#144 の PM判断 2026-11-14 23:00 の 5）。受けた状態が
--   今も続くか（uketa）で即時性を分ける: 大喝は動揺が効果時間のあいだ続く（Tsuzuku。今も対応が要る）、大火計は受けた瞬間の
--   ダメージと吹き飛びで終わる（Owari。今から避けられる危険として扱わない）
-- - Kakushi: 置いた場所が相手に隠す情報で、効くのは後の引き金（位置から決めた値を送ると場所が漏れる。未確定）
-- - Kijun: 対象と位置はあるが、プレイヤーには直接効かず、だれに対応が要るかの基準が無い（未確定）
-- - Nashi: 対象が上忍・発動者の軍の拠点で、プレイヤーには効かない（危険でない）

local HikeiNotice = require("./HikeiNotice")
local HikeiNoticeHoji = require("./HikeiNoticeHoji")

local HikeiNoticeBunrui = {}

export type Handan = "Hokoku" | "Kakushi" | "Kijun" | "Nashi"

export type Gyo = {
	-- 敵が発動したときの判定の仕方
	teki: Handan,
	-- 判定に使えるデータと、足りないデータ（docs の表の文）
	aru: string,
	nai: string,
	-- Hokoku の秘計だけ: 本人が受けた状態が、知らせが届いた後も続くか（Tsuzuku）、受けた瞬間に終わるか（Owari）
	uketa: ("Tsuzuku" | "Owari")?,
}

HikeiNoticeBunrui.HYO = {
	Fukuhei = {
		teki = "Kakushi",
		aru = "発動者の軍・設置した位置（サーバーだけ）",
		nai = "位置は相手に隠す情報。効くのは後の奇襲で、奇襲の知らせは仕掛けた本人にしか送っていない",
	},
	Rakuseki = {
		teki = "Kijun",
		aru = "発動者の軍・落石地点の ID と位置・効果時間",
		nai = "プレイヤーは傷つかない（岩の外へ押し出すだけ）。兵站線を切られた軍のだれに対応が要るかの基準",
	},
	Daikakei = {
		teki = "Hokoku",
		aru = "発動者の軍・大火計地域の範囲・発動の瞬間に地域の中にいて傷ついたプレイヤー（eikyo）",
		nai = "予兆は無い（知らせより先に傷ついている）",
		uketa = "Owari",
	},
	Hyoroko = {
		teki = "Nashi",
		aru = "発動者の軍・対象は発動者の軍の拠点",
		nai = "",
	},
	Bakuhawana = {
		teki = "Kakushi",
		aru = "発動者の軍・仕掛けた拠点（サーバーだけ）",
		nai = "仕掛けた拠点は相手に隠す情報。効くのは後の爆発で、実発火の知らせは仕掛けた本人だけ。爆発の現地の演出は全員に届くが、だれが受けたかは載っていない",
	},
	Chohatsu = {
		teki = "Nashi",
		aru = "発動者の軍・対象は上忍（プレイヤーは対象にならない）",
		nai = "",
	},
	Kishinka = {
		teki = "Kijun",
		aru = "発動者の軍・対象は発動者自身・発動者の位置（サーバーだけ）",
		nai = "プレイヤーには直接効かない。強化された敵が本人の近くにいるか（対応が要る距離）の基準",
	},
	Daikatsu = {
		teki = "Hokoku",
		aru = "発動者の軍・半径・発動の瞬間に動揺したプレイヤー（eikyo）",
		nai = "予兆は無い（知らせより先に動揺している）",
		uketa = "Tsuzuku",
	},
	Zengunhokyu = {
		teki = "Nashi",
		aru = "発動者の軍・対象は発動者の軍の将とプレイヤー（体力を戻すだけ）",
		nai = "",
	},
} :: { [string]: Gyo }

-- 分類に使う知らせの中身（HikeiNotice.Notice と同じ欄）
export type Nakami = {
	kind: string,
	hikei: string?,
	dare: string?,
	eikyo: string?,
	-- サーバーが載せた、本人が受けた効果の続き方（HikeiNotice.Notice の uketa。無ければ秘計の表）
	uketa: string?,
}

-- 知らせの中身から、分類の入力（HikeiNoticeHoji.bunruiOf へ渡す）
function HikeiNoticeBunrui.nyuryokuOf(n: Nakami): HikeiNoticeHoji.BunruiInput
	local dare: ("Honnin" | "Mikata" | "Teki")? = nil
	if n.dare == "Honnin" or n.dare == "Mikata" or n.dare == "Teki" then
		dare = n.dare
	end
	local input: HikeiNoticeHoji.BunruiInput = { shurui = n.kind, dare = dare }
	if dare == "Honnin" then
		input.sousaKekka = true
		return input
	end
	if n.kind ~= "Hatsudo" then
		-- 他人の打ち消し・期限切れ: 効果が消えた知らせで、即時の危険ではない
		input.sousaKekka = false
		input.kiken = false
		return input
	end
	if dare == "Mikata" then
		-- 味方の発動は相手の軍か味方に効く。本人への危険ではない
		input.sousaKekka = false
		input.kiken = false
		return input
	end
	local gyo = if n.hikei then HikeiNoticeBunrui.HYO[n.hikei] else nil
	-- サーバーが「効果を直接受けた」と載せた知らせは、どの秘計でも本人が受けた結果。受けた状態が続くか分からない秘計
	-- （表に無い・表に続き方が無い）は、続いている扱い（低へ落とさない）
	if n.eikyo == "Jibun" then
		if n.uketa == "Tsuzuku" or n.uketa == "Owari" then
			input.uketa = n.uketa
		else
			input.uketa = if gyo and gyo.uketa then gyo.uketa else "Tsuzuku"
		end
		return input
	end
	-- 危険でないと決められるのは、だれの発動か分かっていて、プレイヤーが対象にならない秘計か、サーバーが「受けていない」と
	-- 載せた秘計だけ。ほか（だれの発動か分からない・表に無い秘計・場所を隠す秘計・基準の無い秘計・知らせの無い秘計）は未確定
	local kikenNashi = dare ~= nil
		and gyo ~= nil
		and (gyo.teki == "Nashi" or (gyo.teki == "Hokoku" and n.eikyo == "Nashi"))
	if kikenNashi then
		input.kiken = false
	else
		input.mikakutei = true
	end
	return input
end

-- 知らせの中身の分類
function HikeiNoticeBunrui.bunruiOf(n: Nakami): HikeiNoticeHoji.Bunrui
	return HikeiNoticeHoji.bunruiOf(HikeiNoticeBunrui.nyuryokuOf(n))
end

-- サーバーが知らせに載せる eikyo。hokoku は効果を直接受けたプレイヤーを処理が知らせたか（HikeiService の Context の
-- eikyo に書いたか）、uketa は受け取る本人がその中にいるか。知らせていなければ nil（分からない）
function HikeiNoticeBunrui.eikyoOf(hokoku: boolean, uketa: boolean): ("Jibun" | "Nashi")?
	if not hokoku then
		return nil
	end
	return if uketa then "Jibun" else "Nashi"
end

-- サーバーが知らせに載せる dare。hatsudosha は発動者の ID、gun は発動者の軍、ukete は受け取る本人の ID、uketeGun は
-- 受け取る本人の軍
function HikeiNoticeBunrui.dareOf(
	hatsudosha: string,
	gun: string,
	ukete: string,
	uketeGun: string
): "Honnin" | "Mikata" | "Teki"
	if hatsudosha == ukete then
		return "Honnin"
	end
	return if gun == uketeGun then "Mikata" else "Teki"
end

-- 発動した瞬間に効果を直接受けたプレイヤーの報告（HikeiService の Context の eikyo。サーバーだけが持つ）。hokoku は処理が
-- 報告したか、uketa は実際に効果がかかったプレイヤー（発動者の ID と同じ UserId の文字列）、owari はそのうち、受けた効果が
-- その瞬間に終わったプレイヤー（省くと秘計の表のまま）
export type Hokoku = {
	hokoku: boolean,
	uketa: { [string]: boolean },
	owari: { [string]: boolean }?,
	-- 発動から当たりまでの秒を載せる受け手（UserId の文字列 → 秒。#287。予兆のある発動の近くにいた人）
	yocho: { [string]: number }?,
}

-- 被ダメージの結果（DamageService.damage の返り値）から、その攻撃の効果が実際にかかったか。受けなかった（倒れている・決着の
-- 演出の間で nil）・無敵（再出撃の保護・緊急回避・ダウン中など）・体力が減らず反応も始まらなかった当たりは、かかっていない
function HikeiNoticeBunrui.kakattaOf(kekka: { result: string, amount: number, action: string? }?): boolean
	if not kekka or kekka.result == "Invulnerable" then
		return false
	end
	return kekka.amount > 0 or kekka.action ~= nil
end

-- サーバーが受け取る人 ukete へ送る知らせ（#144 の PM判断 2026-11-15 09:45）。notice は全員に共通の中身（種類・秘計・発動者の
-- 名前と軍・失敗の理由）、hatsudosha は発動者の ID、uketeGun は受け取る人の軍、sousa は本人の操作の連番、hokoku は効果を
-- 直接受けたプレイヤーの報告。受け取る人ごとに足すのは、だれの発動か（dare）・本人の操作の連番（本人の知らせだけ）・その人に
-- 効果がかかったか（eikyo。発動で、処理が報告したときだけ）・かかった効果の続き方（uketa。かかった人で、報告があるときだけ）。
-- どれも受け取る本人についての値 1 つで、対象の一覧・ほかの人の ID・位置（仕掛けの場所を含む）は入れない
function HikeiNoticeBunrui.okuruOf(
	notice: HikeiNotice.Notice,
	hatsudosha: string,
	ukete: string,
	uketeGun: string,
	sousa: number?,
	hokoku: Hokoku?
): HikeiNotice.Notice
	local okuru: HikeiNotice.Notice = {
		kind = notice.kind,
		hikei = notice.hikei,
		userName = notice.userName,
		gun = notice.gun,
		reason = notice.reason,
	}
	okuru.dare = HikeiNoticeBunrui.dareOf(hatsudosha, notice.gun, ukete, uketeGun)
	if okuru.dare == "Honnin" then
		okuru.sousa = sousa
	end
	if notice.kind == "Hatsudo" and hokoku then
		okuru.eikyo = HikeiNoticeBunrui.eikyoOf(hokoku.hokoku, hokoku.uketa[ukete] == true)
		if okuru.eikyo == "Jibun" and hokoku.owari and hokoku.owari[ukete] then
			okuru.uketa = "Owari"
		end
		if hokoku.yocho then
			okuru.yocho = hokoku.yocho[ukete]
		end
	end
	return okuru
end

return HikeiNoticeBunrui
