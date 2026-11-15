--!strict
-- 本人の操作（秘計の発動の操作）と秘計の知らせの対応づけと、古い結果の抑止（#144 の PM判断 2026-11-14 19:54 の 4）。
-- Roblox の API は使わない。時計は呼ぶ側が渡す。
--
-- - サーバー（HikeiService）が本人の発動の操作ごとに連番を振り、その操作の結果の知らせ（発動・失敗と、その発動で出た効果の
--   打ち消し・期限切れ）に載せる（HikeiNotice.Notice の sousa。bangoOf）
-- - 画面（HikeiNoticeController）は、連番を知らせの記録（ShiraseKiroku の op=）に残す。Config.luau の TouchControls 節の
--   HikeiNoticeSousaYokushi（既定は off）のときだけ、下の抑止と、集約の鍵への連番（HikeiNoticeHoji.kagiOf の sousa。種類・
--   秘計・理由が同じでも別の操作の結果をまとめない）を効かせる
-- - 抑止（uketaOf が届いた知らせ、furuiOf がまだ見せていない知らせ。#144 の PM判断 2026-11-14 23:00 の 2、2026-11-15 09:45）
--   - 対象と効果が同じだと確かめられる置き換えだけ出さない。確かめられるのは本人の失敗だけ: サーバーが本人の操作ごとに
--     振った連番で「同じ本人の同じ秘計の、もっと新しい操作の結果」と分かる（失敗には対象も効果も無い）
--   - 発動・打ち消し・期限切れは、どの知らせが届いても捨てない。知らせに対象（だれに・どの効果か）が載っていないので、
--     同じ発動者の同じ秘計でも同じ効果だとは確かめられない（大喝の 1 人ぶんの効果切れは、発動の効果がぜんぶ消えた証拠に
--     ならない。他人の発動者は軍と表示名でしか分けられない）
--   - 別の秘計の操作の結果・単位の分からない知らせ（秘計の無い失敗）・連番の無い失敗・他人の失敗も捨てない。経った秒数は
--     理由にしない
--   - FuruiSousa: 本人の失敗の知らせで、同じ秘計のもっと新しい操作の結果がもう届いている（遅れた失敗の理由を、同じ秘計の
--     新しい操作の結果の後に出さない）
--   - Okikae: まだ見せていない本人の失敗で、受け取った後に同じ秘計の、連番の新しい本人の操作の結果（発動・失敗）が届いた
--   - 抑止した知らせは、対応する連番と、置き換えた側の種類・連番を記録に残す（okikaeOf）
local HikeiNoticeSousa = {}

-- 単位ごとの、届いたいちばん新しい状態
export type Tani = {
	-- 本人の操作の結果（発動・失敗）のいちばん新しい連番（無ければ 0）と、その種類
	sousa: number,
	sousaShurui: string?,
}

export type Jotai = {
	-- 結果が届いた本人の操作のうち、いちばん新しい連番（まだ無ければ 0）と、それが届いた時刻（記録用。抑止には使わない）
	saishin: number,
	saishinJikoku: number,
	-- 単位（taniOf）ごとの状態
	tani: { [string]: Tani },
	-- 理由ごとの抑止した数
	yokushi: { [string]: number },
}

-- 知らせ 1 件（HikeiNotice.Notice の欄と、受け取った時刻、単位）
export type Ken = {
	shurui: string,
	dare: string?,
	sousa: number?,
	uketa: number,
	-- 単位（taniOf。分からなければ nil で、抑止しない）
	tani: string?,
}

-- 抑止の理由（記録に書く順）
HikeiNoticeSousa.RIYU = { "FuruiSousa", "Okikae" }

function HikeiNoticeSousa.new(): Jotai
	return { saishin = 0, saishinJikoku = 0, tani = {}, yokushi = {} }
end

-- サーバーの連番。mae は本人の前の操作の連番（無ければ nil）。次の連番を返す（1 から）
function HikeiNoticeSousa.bangoOf(mae: number?): number
	return (mae or 0) + 1
end

-- 知らせの単位（同じ発動者の同じ秘計）。本人の知らせは「Honnin|秘計」、他人の知らせは「軍:名前|秘計」（知らせに載っている
-- 欄だけで決める。発動者の ID は知らせに載っていないので、同じ軍の同じ表示名は分けられない）。秘計の無い知らせ（持ち込んで
-- いない番号の失敗）・だれの知らせか分からない知らせは nil
function HikeiNoticeSousa.taniOf(n: { hikei: string?, dare: string?, gun: string?, userName: string? }): string?
	local hikei = n.hikei
	if not hikei then
		return nil
	end
	if n.dare == "Honnin" then
		return `Honnin|{hikei}`
	end
	if n.dare == nil or not n.gun or not n.userName then
		return nil
	end
	return `{n.gun}:{n.userName}|{hikei}`
end

-- まだ見せていない知らせ ken を置き換えた、同じ単位の新しい状態（「種類#連番」。置き換えられていなければ nil）。置き換わるのは
-- 本人の失敗だけ（同じ秘計の、連番の新しい本人の操作の結果）。発動・打ち消し・期限切れは対象と効果が同じだと確かめられない
-- ので、置き換えない
function HikeiNoticeSousa.okikaeOf(j: Jotai, ken: Ken): string?
	local t = if ken.tani then j.tani[ken.tani] else nil
	if not t or ken.shurui ~= "Shippai" or ken.dare ~= "Honnin" then
		return nil
	end
	if ken.sousa and t.sousa > ken.sousa then
		return `{t.sousaShurui or "-"}#{t.sousa}`
	end
	return nil
end

-- 知らせが届いた。出さない理由を返す（出すなら nil）。単位の状態と、本人のいちばん新しい連番を進める（抑止した古い結果では
-- 進めない）。抑止した数は kazoeru で数える
function HikeiNoticeSousa.uketaOf(j: Jotai, ken: Ken): string?
	local honnin = ken.dare == "Honnin"
	local tani = ken.tani
	local t = if tani then j.tani[tani] else nil
	if ken.shurui == "Shippai" and honnin and ken.sousa and t and t.sousa > ken.sousa then
		return "FuruiSousa"
	end
	if honnin and ken.sousa and ken.sousa > j.saishin then
		j.saishin, j.saishinJikoku = ken.sousa, ken.uketa
	end
	if not tani then
		return nil
	end
	-- 単位の状態を進めるのは、本人の操作の結果（発動・失敗）だけ
	if honnin and ken.sousa and (ken.shurui == "Hatsudo" or ken.shurui == "Shippai") then
		local ima: Tani = t or { sousa = 0 }
		j.tani[tani] = ima
		if ken.sousa > ima.sousa then
			ima.sousa, ima.sousaShurui = ken.sousa, ken.shurui
		end
	end
	return nil
end

-- まだ見せていない（保持している・受け取ったばかりの）知らせ ken を、今は出さない理由（出してよければ nil）
function HikeiNoticeSousa.furuiOf(j: Jotai, ken: Ken): string?
	return if HikeiNoticeSousa.okikaeOf(j, ken) then "Okikae" else nil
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

-- 記録（List の Attribute の SousaKiroku）。「saishin=いちばん新しい連番 yokushi=FuruiSousa:数,Okikae:数」
function HikeiNoticeSousa.kirokuOf(j: Jotai): string
	local parts: { string } = {}
	for _, riyu in HikeiNoticeSousa.RIYU do
		table.insert(parts, `{riyu}:{j.yokushi[riyu] or 0}`)
	end
	return `saishin={j.saishin} yokushi={table.concat(parts, ",")}`
end

return HikeiNoticeSousa
