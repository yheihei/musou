--!strict
-- カメラのすぐ手前の下忍を薄くする計算（#179。2026-11-02 の Studio の画で、囲まれると手前の大きな頭が画面を塞いだ）と、画面の上で
-- 自分の体に重なる味方を薄くする計算（#641。味方の群れの中で自分が見えなくなる）。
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

-- カメラの右・上・向きに測った位置（スタッド）
export type Ichi = { migi: number, ue: number, fukasa: number }

export type Kasanari = {
	Tomeido: number,
	Naka: number,
	Soto: number,
	Tate: number,
	Mae: number,
}

-- 画面の上で自分に重なる、手前の体の薄さの目標。自分を相手の奥行きまで引き寄せて比べ、横のずれが Naka までは Tomeido、Soto で 0。
-- 上下に Tate 以上ずれた体と、自分より Mae 以上手前でない体は薄くしない
function TemaeTomei.kasanariOf(aite: Ichi, jibun: Ichi, hyo: Kasanari): number
	if aite.fukasa <= 0 or aite.fukasa > jibun.fukasa - hyo.Mae then
		return 0
	end
	local bai = aite.fukasa / jibun.fukasa
	local yoko = math.abs(aite.migi - jibun.migi * bai)
	if yoko >= hyo.Soto or math.abs(aite.ue - jibun.ue * bai) >= hyo.Tate then
		return 0
	end
	return hyo.Tomeido * math.min((hyo.Soto - yoko) / (hyo.Soto - hyo.Naka), 1)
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
