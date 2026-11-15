--!strict
-- 記録の故障試験の、試験専用の境界（#190 の PM判断 2026-11-14 21:59。docs/kiroku-koshou-shiken.md の 2 節）。
-- 故障（読み書きの失敗）を掛けてよいのは、専用のストア名と専用の鍵だけ。それ以外は、台本があっても無くても、下の保存先を
-- 呼ぶ前に理由つきで断る。Studio かどうかは見ない（Studio の判定はデータの隔離ではない）。
--
-- ここにあるのは計算と包みだけで、サーバーのコード（src/server）にはつないでいない。本物の DataStore に対して使うのは、
-- 本人の承認の後。今は Lune の作り物の保存先でだけ動かす（KoshouKyokai.spec.luau）。
-- 台本は包みごとに持つ。モジュールに共有の状態を置かないので、ほかの包みと包んでいない保存先には届かない

local KoshouKyokai = {}

-- 試験専用のストアの名前。Studio では PlayerStore の決まりで後ろに STUDIO が付く
KoshouKyokai.STORE = "KoshouShiken"
KoshouKyokai.STUDIO = "Studio"
-- 試験専用の鍵の頭。鍵は Shiken_<試行の名前（英数字）>_<番号>
KoshouKyokai.KAGI = "Shiken_"
-- 試行の名前に使わない語（小文字で持ち、大文字と小文字を区別せずに丸ごと比べる。#190 の PM判断 2026-11-15 07:45）。
-- 既存の鍵（Player_<UserId>・Probe）に似た試験の鍵を作らないための補助で、隔離の根拠は専用のストアの名前の一致
KoshouKyokai.YOYAKU = { "player", "probe" }
-- 既存の記録のストアの名前（ProgressService・TokugiService・JukurendoService が PlayerStore に渡す名前）。
-- Studio 付きも含めて、試験の対象にしない
KoshouKyokai.KIZON = { "Progress", "Tokugi", "Jukurendo" }

-- 断る理由。Ok だけが試験専用
export type Riyu =
	"Ok"
	| "KizonStore" -- 既存の記録のストア（Studio 付きも）
	| "HokaStore" -- 試験専用の名前ではないストア
	| "PlayerKagi" -- 本人の記録の鍵（Player_<UserId>）
	| "ProbeKagi" -- 開くときの確認の読みの鍵
	| "YoyakuKagi" -- 形は合うが、試行の名前が予約語（Player・Probe）
	| "HokaKagi" -- 試験専用の形ではない鍵

-- 包む相手（DataStore のうち、PlayerStore が使う 3 つの呼び出し）
export type Hozonsaki = {
	GetAsync: (self: any, key: string) -> any,
	UpdateAsync: (self: any, key: string, update: (old: any) -> any) -> any,
	RemoveAsync: (self: any, key: string) -> any,
}

-- 故障の台本。数は残りの回数で、起こすたびに 1 減り、0 で通る
-- - yomiMae: 読みを、下を呼ぶ前に失敗させる
-- - kakiMae: 書きを、下を呼ぶ前に失敗させる（値は入らない）
-- - kakiAto: 書きを、下が返った後に失敗させる（値は入っている）
-- 遅れは秒で、次の 1 回だけに効いて 0 に戻る（包みに渡した待つ関数で待つ。合成の時計で確かめるためのもの）
-- - yomiOkure: 読みを、下が返した結果を持ったまま待たせてから返す（古い読み）
-- - kakiOkure: 書きを、下を呼ぶ前に待たせる（待つ間は値が入らない）
export type Daihon = {
	yomiMae: number,
	kakiMae: number,
	kakiAto: number,
	yomiOkure: number?,
	kakiOkure: number?,
}

-- 遅れの台本で待つ関数（秒）。本物の時計には触れず、呼ぶ側が渡す
export type Matsu = (byou: number) -> ()

-- 包みが数えたもの。kotowatta は境界で断った数（下を呼んでいない）、koshou は台本で起こした失敗の数
-- okure は台本で待たせた数
export type Kazu = {
	kotowatta: number,
	koshou: number,
	okure: number,
}

function KoshouKyokai.daihon(): Daihon
	return { yomiMae = 0, kakiMae = 0, kakiAto = 0, yomiOkure = 0, kakiOkure = 0 }
end

-- ストアの名前が試験専用か。名前は丸ごと一致で見る（頭や後ろが同じだけの名前は通さない）
function KoshouKyokai.storeHantei(name: unknown): Riyu
	if type(name) ~= "string" then
		return "HokaStore"
	end
	for _, kizon in KoshouKyokai.KIZON do
		if name == kizon or name == kizon .. KoshouKyokai.STUDIO then
			return "KizonStore"
		end
	end
	if name == KoshouKyokai.STORE or name == KoshouKyokai.STORE .. KoshouKyokai.STUDIO then
		return "Ok"
	end
	return "HokaStore"
end

-- 試行の名前が予約語か（大文字と小文字を区別しない、丸ごと一致）
function KoshouKyokai.yoyaku(shikou: string): boolean
	return table.find(KoshouKyokai.YOYAKU, string.lower(shikou)) ~= nil
end

-- 鍵が試験専用の形か
function KoshouKyokai.kagiHantei(key: unknown): Riyu
	if type(key) ~= "string" then
		return "HokaKagi"
	end
	if string.match(key, "^Player_") then
		return "PlayerKagi"
	end
	if key == "Probe" then
		return "ProbeKagi"
	end
	local shikou = string.match(key, `^{KoshouKyokai.KAGI}(%w+)_%d+$`)
	if not shikou then
		return "HokaKagi"
	end
	if KoshouKyokai.yoyaku(shikou) then
		return "YoyakuKagi"
	end
	return "Ok"
end

-- ストアの名前と鍵の両方が試験専用か。ストアを先に見る
function KoshouKyokai.hantei(name: unknown, key: unknown): Riyu
	local store = KoshouKyokai.storeHantei(name)
	if store ~= "Ok" then
		return store
	end
	return KoshouKyokai.kagiHantei(key)
end

-- 試験専用の鍵を作る。試行の名前が英数字でないか、予約語か、番号が 1 以上の整数でなければ nil
function KoshouKyokai.kagi(shikou: string, ban: number): string?
	if not string.match(shikou, "^%w+$") or KoshouKyokai.yoyaku(shikou) or ban < 1 or ban % 1 ~= 0 then
		return nil
	end
	return `{KoshouKyokai.KAGI}{shikou}_{ban}`
end

local RIYU_BUN: { [Riyu]: string } = {
	Ok = "試験専用のストアと鍵",
	KizonStore = "既存の記録のストアには故障を掛けない",
	HokaStore = "試験専用の名前ではないストアには故障を掛けない",
	PlayerKagi = "本人の記録の鍵（Player_）は試験のストアでも読み書きしない",
	ProbeKagi = "確認の読みの鍵（Probe）は包む前の保存先で読む",
	YoyakuKagi = "試行の名前 Player・Probe（大文字と小文字を区別しない）は予約語で、試験の鍵に使わない",
	HokaKagi = "試験専用の形（Shiken_<英数字>_<番号>）ではない鍵は読み書きしない",
}

function KoshouKyokai.riyuBun(riyu: Riyu): string
	return RIYU_BUN[riyu]
end

local function kotowaru(kazu: Kazu, riyu: Riyu, key: unknown)
	kazu.kotowatta += 1
	error(`故障試験の境界: {RIYU_BUN[riyu]}（{riyu}。鍵 {tostring(key)}）`, 0)
end

-- 保存先を、台本のとおりに失敗する包みで包む。名前が試験専用でなければ包まずに nil と理由を返す（下は呼ばない）。
-- 包みは、鍵が試験専用の形でない読み書きを、台本を見る前・下を呼ぶ前にエラーで断る。
-- 3 つ目は数（台本は呼んだ側が持つ表をそのまま見るので、途中で書き換えられる）。
-- matsu は遅れの台本で待つ関数。渡さないまま遅れの台本を使うと、下を呼ぶ前にエラーにする（黙って遅れなしで通さない）
function KoshouKyokai.tsutsumu(
	name: unknown,
	shita: Hozonsaki,
	daihon: Daihon,
	matsu: Matsu?
): (Hozonsaki?, Riyu, Kazu?)
	local riyu = KoshouKyokai.storeHantei(name)
	if riyu ~= "Ok" then
		return nil, riyu, nil
	end
	local kazu: Kazu = { kotowatta = 0, koshou = 0, okure = 0 }
	local function kagiWoMiru(key: string)
		local kagiRiyu = KoshouKyokai.kagiHantei(key)
		if kagiRiyu ~= "Ok" then
			kotowaru(kazu, kagiRiyu, key)
		end
	end
	local function okosu(basho: "yomiMae" | "kakiMae" | "kakiAto", bun: string)
		if daihon[basho] > 0 then
			daihon[basho] -= 1
			kazu.koshou += 1
			error(`故障試験の台本: {bun}`, 0)
		end
	end
	-- 遅れの秒を取り出して 0 に戻す（次の 1 回だけ）。待つ関数が無ければエラー
	local function okureWoToru(basho: "yomiOkure" | "kakiOkure"): number
		local byou = daihon[basho] or 0
		if byou <= 0 then
			return 0
		end
		if matsu == nil then
			error(`故障試験の台本: 遅れ（{basho}）には待つ関数が要る`, 0)
		end
		daihon[basho] = 0
		kazu.okure += 1
		return byou
	end
	local tsutsumi = {}
	function tsutsumi.GetAsync(_: any, key: string): any
		kagiWoMiru(key)
		okosu("yomiMae", "読みの失敗")
		local byou = okureWoToru("yomiOkure")
		local yonda = shita:GetAsync(key)
		if byou > 0 and matsu ~= nil then
			matsu(byou)
		end
		return yonda
	end
	function tsutsumi.UpdateAsync(_: any, key: string, update: (old: any) -> any): any
		kagiWoMiru(key)
		okosu("kakiMae", "書く前の失敗")
		local byou = okureWoToru("kakiOkure")
		if byou > 0 and matsu ~= nil then
			matsu(byou)
		end
		local kaita = shita:UpdateAsync(key, update)
		okosu("kakiAto", "書いた後の応答の失敗")
		return kaita
	end
	-- 削除には故障を掛けない（境界だけ見る）
	function tsutsumi.RemoveAsync(_: any, key: string): any
		kagiWoMiru(key)
		return shita:RemoveAsync(key)
	end
	return tsutsumi, "Ok", kazu
end

return KoshouKyokai
