--!strict
-- 乱舞で判定の円を埋め尽くす見た目（#549。わいへい 2026-12-15「伊賀4の敵キャラの無双乱舞について修正して」。釘の打ち込み・火の雨・
-- 音符の嵐・文字の嵐）の、人物によらない計算。描くのはクライアントの ArashiDogu と人物ごとの描き手（KataEgaku）。
-- 判定には関わらない（サーバーは読まない）。Roblox の API は使わない。
--
-- - 点の散らし方（tenOf）: 始めの何個を取っても円の全体にむらなく散る並び（初めの当たりから円いっぱいに出し、後から隙間を埋める）
-- - 落ちる時刻（ochiOf）: 当たりの時刻ちょうどに着く物と、次の当たりまでの間にばらけて着く物を混ぜる（当たりと見た目をそろえた
--   まま、絶え間なく降る）。締めは全部が当たりの時刻に着く

local Arashi = {}

-- 点の並びの刻み（2 次元の低い偏りの並び）
local KIZAMI_A = 0.7548776662
local KIZAMI_B = 0.5698402910

-- index 番目（1 から）の点。体の真ん中から前 mae・右 migi。半径 uchi〜hankei の輪の中に、面積でむらなく散る
function Arashi.tenOf(index: number, hankei: number, uchi: number): (number, number)
	local a = (index * KIZAMI_A) % 1
	local kakudo = ((index * KIZAMI_B) % 1) * math.pi * 2
	local r = math.sqrt(uchi * uchi + (hankei * hankei - uchi * uchi) * a)
	return r * math.cos(kakudo), r * math.sin(kakudo)
end

-- index 番目の点を、前の扇（開き kaku ラジアン・半径 uchi〜hankei）の中に面積でむらなく散らす（#553 の宇迦）。返すのは前 mae・右 migi
function Arashi.ogiTenOf(index: number, hankei: number, uchi: number, kaku: number): (number, number)
	local a = (index * KIZAMI_A) % 1
	local kakudo = ((index * KIZAMI_B) % 1 - 0.5) * kaku
	local r = math.sqrt(uchi * uchi + (hankei * hankei - uchi * uchi) * a)
	return r * math.cos(kakudo), r * math.sin(kakudo)
end

-- index 番目の点を、前の帯（前へ mae0〜nagasa・幅 haba）の中にむらなく散らす（#553 のコンガ・イズナ）。返すのは前 mae・右 migi
function Arashi.obiTenOf(index: number, mae0: number, nagasa: number, haba: number): (number, number)
	local a = (index * KIZAMI_A) % 1
	local b = (index * KIZAMI_B) % 1
	return mae0 + (nagasa - mae0) * a, (b - 0.5) * haba
end

export type Ochi = { ban: number, at: number }

-- 判定の時刻 jikoku（型を出し始めてからの秒。最後が締め）に合わせて落ちる物の並び。kazu は締めの前の当たり 1 回ぶんの数の並び
-- （足りない回は最後の数）、choudo はそのうち当たりの時刻ちょうどに着く割合、shime は締めに一斉に着く数
function Arashi.ochiOf(jikoku: { number }, kazu: { number }, choudo: number, shime: number): { Ochi }
	local list: { Ochi } = {}
	for ban = 1, #jikoku - 1 do
		local n = kazu[math.min(ban, #kazu)]
		local sorou = math.ceil(n * choudo)
		local aida = (jikoku[ban + 1] - jikoku[ban]) * 0.85
		for index = 1, n do
			local okure = if index <= sorou then 0 else aida * (index - sorou) / math.max(n - sorou, 1)
			table.insert(list, { ban = ban, at = jikoku[ban] + okure })
		end
	end
	for _ = 1, shime do
		table.insert(list, { ban = #jikoku, at = jikoku[#jikoku] })
	end
	return list
end

return Arashi
