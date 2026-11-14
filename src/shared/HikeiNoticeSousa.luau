--!strict
-- 本人の操作（秘計の発動の操作）と秘計の知らせの対応づけと、古い結果の抑止（#144 の PM判断 2026-11-14 19:54 の 4）。
-- Roblox の API は使わない。時計は呼ぶ側が渡す。
--
-- - サーバー（HikeiService）が本人の発動の操作ごとに連番を振り、その操作の結果の知らせ（発動・失敗と、その発動で出た効果の
--   打ち消し・期限切れ）に載せる（HikeiNotice.Notice の sousa。bangoOf）
-- - 画面（HikeiNoticeController）は、連番を知らせの記録（ShiraseKiroku の op=）に残す。Config.luau の TouchControls 節の
--   HikeiNoticeSousaYokushi（既定は off）のときだけ、下の抑止と、集約の鍵への連番（HikeiNoticeHoji.kagiOf の sousa。種類・
--   秘計・理由が同じでも別の操作の結果をまとめない）を効かせる
-- - 抑止（uketaOf が届いた知らせ、furuiOf がまだ見せていない知らせ）
--   - FuruiSousa: 本人の失敗の知らせで、もっと新しい操作の結果がもう届いている（遅れた失敗の理由を、新しい操作の結果の後に
--     出さない）
--   - FuruiKoka: 打ち消し・期限切れの知らせで、受け取った後に本人の新しい操作の結果が届いた（古い効果切れを、新しい操作の
--     結果の後に今の出来事のように出さない）。届いたばかりの打ち消し・期限切れは、連番が古くても今の出来事なので出す
--   - 発動の知らせは抑止しない
local HikeiNoticeSousa = {}

export type Jotai = {
	-- 結果が届いた本人の操作のうち、いちばん新しい連番（まだ無ければ 0）と、それが届いた時刻
	saishin: number,
	saishinJikoku: number,
	-- 理由ごとの抑止した数
	yokushi: { [string]: number },
}

-- 知らせ 1 件（HikeiNotice.Notice の欄と、受け取った時刻）
export type Ken = {
	shurui: string,
	dare: string?,
	sousa: number?,
	uketa: number,
}

-- 抑止の理由（記録に書く順）
HikeiNoticeSousa.RIYU = { "FuruiSousa", "FuruiKoka" }

function HikeiNoticeSousa.new(): Jotai
	return { saishin = 0, saishinJikoku = 0, yokushi = {} }
end

-- サーバーの連番。mae は本人の前の操作の連番（無ければ nil）。次の連番を返す（1 から）
function HikeiNoticeSousa.bangoOf(mae: number?): number
	return (mae or 0) + 1
end

-- 知らせ ken を出さない理由（出してよければ nil）。hojiChu は、受け取った後まだ見せていない知らせか（届いたばかりの知らせは
-- FuruiSousa だけを見る。まだ見せていない知らせは FuruiKoka も見る）
local function riyuOf(j: Jotai, ken: Ken, hojiChu: boolean): string?
	if ken.shurui == "Shippai" then
		if ken.dare == "Honnin" and ken.sousa and ken.sousa < j.saishin then
			return "FuruiSousa"
		end
		return nil
	end
	if (ken.shurui == "Kigengire" or ken.shurui == "Uchikeshi") and hojiChu and ken.uketa < j.saishinJikoku then
		return "FuruiKoka"
	end
	return nil
end

-- 知らせが届いた。出さない理由を返す（出すなら nil）。本人の操作の結果なら、いちばん新しい連番を進める（抑止した古い結果では
-- 進めない）。抑止した数は kazoeru で数える
function HikeiNoticeSousa.uketaOf(j: Jotai, ken: Ken): string?
	local riyu = riyuOf(j, ken, false)
	if riyu then
		return riyu
	end
	if ken.dare == "Honnin" and ken.sousa and ken.sousa > j.saishin then
		j.saishin, j.saishinJikoku = ken.sousa, ken.uketa
	end
	return nil
end

-- まだ見せていない（保持している・受け取ったばかりの）知らせ ken を、今は出さない理由（出してよければ nil）
function HikeiNoticeSousa.furuiOf(j: Jotai, ken: Ken): string?
	return riyuOf(j, ken, true)
end

-- 抑止した数に riyu で数える
function HikeiNoticeSousa.kazoeru(j: Jotai, riyu: string)
	j.yokushi[riyu] = (j.yokushi[riyu] or 0) + 1
end

-- 抑止した数の合計
function HikeiNoticeSousa.kazuOf(j: Jotai): number
	local kazu = 0
	for _, each in j.yokushi do
		kazu += each
	end
	return kazu
end

-- 記録（List の Attribute の SousaKiroku）。「saishin=いちばん新しい連番 yokushi=FuruiSousa:数,FuruiKoka:数」
function HikeiNoticeSousa.kirokuOf(j: Jotai): string
	local parts: { string } = {}
	for _, riyu in HikeiNoticeSousa.RIYU do
		table.insert(parts, `{riyu}:{j.yokushi[riyu] or 0}`)
	end
	return `saishin={j.saishin} yokushi={table.concat(parts, ",")}`
end

return HikeiNoticeSousa
