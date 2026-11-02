--!strict
-- カメラのすぐ手前の下忍を薄くする計算（#179。2026-11-02 の Studio の画で、囲まれると手前の大きな頭が画面を塞いだ）。
-- 値は Config.luau の TemaeTomei 節。描くのはクライアントの TemaeTomeiController。判定と当たりは変えない。
-- Roblox の API は使わない。

local TemaeTomei = {}

export type Hyo = {
	Kin: number,
	En: number,
	Mae: number,
	Tomeido: number,
	Hayasa: number,
}

-- カメラから kyori（スタッド）の下忍の薄さの目標。fukasa はカメラの向きに測った下忍の奥行き、focusFukasa は同じ向きの
-- プレイヤーの奥行き。プレイヤーより Mae 以上手前の下忍だけ、Kin で Tomeido まで、En で 0 まで、距離で比べて薄くする
function TemaeTomei.mokuhyoOf(fukasa: number, kyori: number, focusFukasa: number, hyo: Hyo): number
	if fukasa <= 0 or fukasa > focusFukasa - hyo.Mae or kyori >= hyo.En then
		return 0
	end
	if kyori <= hyo.Kin then
		return hyo.Tomeido
	end
	return hyo.Tomeido * (hyo.En - kyori) / (hyo.En - hyo.Kin)
end

-- 今の薄さ ima を、dt 秒ぶん目標 mokuhyo へ進める。Hayasa は 1 秒に変わる薄さ
function TemaeTomei.susumu(ima: number, mokuhyo: number, dt: number, hyo: Hyo): number
	local haba = hyo.Hayasa * dt
	if ima < mokuhyo then
		return math.min(ima + haba, mokuhyo)
	end
	return math.max(ima - haba, mokuhyo)
end

return TemaeTomei
