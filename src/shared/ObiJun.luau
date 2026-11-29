--!strict
-- 足元の帯に出すものの順番。Roblox の API は使わない。
-- #182 の PM判断 2026-11-29（「帯は 1 本・1 つずつ。台詞が出ている間、知らせは待たせて台詞の後に出す。出している 1 本は
-- 切らない」）。PC（足元の会話の帯を使う画面）とタッチの配置（頭上の帯）の決まりで、帯にできない狭い PC の窓は今までどおり（ObiKanri.tsukau）。
--
-- - 帯に出すのは、戦闘中の台詞 1 本か、知らせ 1 件（秘計・軍団・士気・拠点の危機・制圧・目標の指示）のどちらか 1 つ。
--   台詞を出している・台詞が順番を待っている間（serifu）と、知らせが出ている間（shirase）は、新しい知らせを出さずに
--   待たせる（dasuOf）。出ている知らせは台詞でも切らない（台詞の側が、知らせが消えるまで待つ）
-- - 待っている知らせは ShiraseMachiKazu 件まで。超えたら SUTERU_JUN の順（士気 → 制圧 → 軍団 → 危機）に、同じ
--   種類の中は古いものから捨てる。目標の指示と秘計の知らせは捨てない（上限を超えて待たせる。秘計は #144 の全文必須）
-- - 出す順は、目標の指示 → 危機（拠点の危機・自分の軍の上忍の退避と撤退）→ ほかは届いた順（toridasu）。同じまとめの鍵
--   （制圧）の知らせは、最初の 1 件の番で一緒に取り出す（1 つの知らせにまとまる）
-- - ShiraseMachiMax 秒を超えて待った知らせは、古い戦況を後から出さないよう、出さずに捨てる（目標の指示と秘計の知らせは捨てない）
-- - 台詞が続いて知らせが出られないままにしない（warikomuOf）。台詞を 1 本出し終えるたびに、待っている知らせを 1 件だけ
--   先に出すかを決める: 目標の指示はいつも（台詞の順番待ちの、その指示の番で出す）。危機は次の台詞の前に。ほかは
--   ShiraseWarikomiByo 秒より長く待っていれば。次の台詞が最終離脱か討ち取り（yusen）なら、目標の指示のほかは割り込まない
-- - 残して出す今の段の目標の枠（#159）は、帯が空いていて待っている知らせが無いときだけ見せ始め、見せたら秒数まで隠さない
--   （nokoshiOf）
-- - 値は Config.luau の KaiwaObi 節

local Config = require("./Config")

local ObiJun = {}

export type Shurui = "Mokuhyo" | "Kiki" | "Hikei" | "Gundan" | "Seiatsu" | "Shiki"

-- 待っている知らせ 1 件
export type Ken = {
	id: number,
	shurui: Shurui,
	-- まとめの鍵（同じ鍵の知らせは一緒に取り出す。まとめなければ nil）
	matome: string?,
	-- 届いた時刻（os.clock）
	at: number,
}

export type Jotai = {
	-- 待っている知らせ（届いた順）
	machi: { Ken },
	-- 振った番号
	ban: number,
	-- 待たせた数・上限で捨てた数・待ちすぎで捨てた数・台詞の間に割り込ませた数（確認用）
	matta: number,
	suteta: number,
	kigire: number,
	warikomi: number,
}

-- 上限を超えたときに捨てる順（先のものから。同じ種類の中は古いものから）。目標の指示は入れない（捨てない）
ObiJun.SUTERU_JUN = { "Shiki", "Seiatsu", "Gundan", "Kiki" } :: { Shurui }

-- 先に出す種類（先のものから）。ほかは届いた順
ObiJun.SAKI_JUN = { "Mokuhyo", "Kiki" } :: { Shurui }

function ObiJun.new(): Jotai
	return { machi = {}, ban = 0, matta = 0, suteta = 0, kigire = 0, warikomi = 0 }
end

-- 新しい知らせを、待たせずに今出してよいか。serifu は台詞を出している・台詞が順番を待っているか、shirase は知らせが
-- 出ているか（消えかけも）
function ObiJun.dasuOf(serifu: boolean, shirase: boolean): boolean
	return not serifu and not shirase
end

-- 待ちすぎか（目標の指示と秘計の知らせは待ちすぎにしない。秘計の知らせは発動・失敗・打ち消し・期限切れの文を必ず出す。
-- #144 の全文必須。2026-11-29 の Studio で、台詞と目標の指示の後ろで待った伏兵の知らせが 15 秒で出ずに消えた）
local function kigireOf(ken: Ken, now: number, p: Config.KaiwaObiSection): boolean
	return ken.shurui ~= "Mokuhyo" and ken.shurui ~= "Hikei" and now - ken.at > p.ShiraseMachiMax
end

-- 知らせを待たせる。振った番号と、上限を超えて捨てた知らせの番号（今入れた知らせのこともある）を返す
function ObiJun.ireru(
	jotai: Jotai,
	shurui: Shurui,
	matome: string?,
	now: number,
	params: Config.KaiwaObiSection?
): (number, { number })
	local p = params or Config.KaiwaObi
	jotai.ban += 1
	jotai.matta += 1
	local id = jotai.ban
	table.insert(jotai.machi, { id = id, shurui = shurui, matome = matome, at = now })
	local suteta: { number } = {}
	while #jotai.machi > p.ShiraseMachiKazu do
		local index: number? = nil
		for _, each in ObiJun.SUTERU_JUN do
			for i, ken in jotai.machi do
				if ken.shurui == each then
					index = i
					break
				end
			end
			if index then
				break
			end
		end
		-- 残りが目標の指示と秘計の知らせだけなら、上限を超えて待たせる
		if not index then
			break
		end
		table.insert(suteta, jotai.machi[index].id)
		table.remove(jotai.machi, index)
		jotai.suteta += 1
	end
	return id, suteta
end

-- 次に出す知らせを待ちから取り出す。出す知らせの番号（同じまとめの鍵の知らせも一緒に。届いた順。無ければ空）と、
-- 待ちすぎで捨てた知らせの番号を返す
function ObiJun.toridasu(jotai: Jotai, now: number, params: Config.KaiwaObiSection?): ({ number }, { number })
	local p = params or Config.KaiwaObi
	local kigire: { number } = {}
	for i = #jotai.machi, 1, -1 do
		if kigireOf(jotai.machi[i], now, p) then
			table.insert(kigire, 1, jotai.machi[i].id)
			table.remove(jotai.machi, i)
			jotai.kigire += 1
		end
	end
	local saki: Ken? = nil
	for _, each in ObiJun.SAKI_JUN do
		for _, ken in jotai.machi do
			if ken.shurui == each then
				saki = ken
				break
			end
		end
		if saki then
			break
		end
	end
	saki = saki or jotai.machi[1]
	local dasu: { number } = {}
	if saki then
		local erabu: Ken = saki
		for i = #jotai.machi, 1, -1 do
			local ken = jotai.machi[i]
			if ken == erabu or (erabu.matome ~= nil and ken.matome == erabu.matome) then
				table.insert(dasu, 1, ken.id)
				table.remove(jotai.machi, i)
			end
		end
	end
	return dasu, kigire
end

-- 台詞を 1 本出し終えて次の台詞を出す前に、待っている知らせを 1 件先に出すか。yusen は、次の台詞が最終離脱か討ち取りか
function ObiJun.warikomuOf(jotai: Jotai, now: number, yusen: boolean, params: Config.KaiwaObiSection?): boolean
	local p = params or Config.KaiwaObi
	local kiki = false
	local nagai = false
	for _, ken in jotai.machi do
		if ken.shurui == "Mokuhyo" then
			return true
		end
		if not kigireOf(ken, now, p) then
			kiki = kiki or ken.shurui == "Kiki"
			nagai = nagai or now - ken.at >= p.ShiraseWarikomiByo
		end
	end
	return not yusen and (kiki or nagai)
end

-- 割り込ませた数を数える（確認用）
function ObiJun.warikonda(jotai: Jotai)
	jotai.warikomi += 1
end

-- 待っている知らせをぜんぶ捨てて（戦闘の出撃メンバーの間から外れた）、捨てた番号を返す
function ObiJun.suteru(jotai: Jotai): { number }
	local suteta: { number } = {}
	for _, ken in jotai.machi do
		table.insert(suteta, ken.id)
	end
	table.clear(jotai.machi)
	return suteta
end

-- 残して出す今の段の目標の枠を見せるか。miseteiru は今見せているか（見せたら秒数まで隠さない）、hoka は出ているほかの
-- 知らせの数、serifu は台詞を出している・台詞が順番を待っているか、machi は待っている知らせの数
function ObiJun.nokoshiOf(miseteiru: boolean, hoka: number, serifu: boolean, machi: number): boolean
	return miseteiru or (hoka == 0 and not serifu and machi == 0)
end

-- 記録（知らせの並び List の Attribute の ObiJun）。「machi=待っている数 matta=待たせた数 suteta=上限で捨てた数
-- kigire=待ちすぎで捨てた数 warikomi=台詞の間に割り込ませた数」
function ObiJun.kirokuOf(jotai: Jotai): string
	return string.format(
		"machi=%d matta=%d suteta=%d kigire=%d warikomi=%d",
		#jotai.machi,
		jotai.matta,
		jotai.suteta,
		jotai.kigire,
		jotai.warikomi
	)
end

return ObiJun
