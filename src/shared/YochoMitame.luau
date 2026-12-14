--!strict
-- 足元の予兆（上忍・首領・付いてくる人物の型の範囲と、罠の地域の枠）を、画面が沈む場面で読みやすくする倍率の計算（#318。
-- 方針「派手さを出しつつ、何を避ければいいかは見失わせない」）。見た目だけで、判定と当たりには関係しない。
--
-- - 元は 2 つ: 型の間の闇（Config.luau の Kata 節の YamiMitame の Yocho。闇の濃さに合わせて掛ける。yamiOf）と、区画の景色の
--   行（Keshiki 節の行の Yocho。景色の進みに合わせて掛ける。keshikiOf）。どちらも無ければ 1 倍で、今までどおりの見た目
-- - 両方ある時は、欄ごとに大きいほうを使う（掛け合わせない。夕暮れの本丸で闇が掛かっても、上限まで一気に太らせない）。
--   その後、上限（Kata 節の YochoMitame の Jogen）で切る（awaseru）
-- - 倍率は 3 つ: futosa は線の太さ、akarusa は線の明るさ、fuchi は予兆の外周の内側に足す縁の濃さ（0〜1）
-- - 人物 ID・ステージ ID・型 ID の分岐は書かない。当てるのはクライアントの YochoMitameController（サーバーが描いた予兆の
--   部品の印 TAG を見張る）と、罠の地域の枠の点滅（HikeiMejirushiController）
-- - Studio で値を試す時は、Lighting の Attribute の TAMESHI_ATTRIBUTE に Vector3（太さ, 明るさ, 縁）を書く。ある間は景色の行の
--   値の代わりに使う（tameshiOf。闇とは大きいほうを取り、上限で切るのは同じ）
-- Roblox の API は使わない。

local Config = require("./Config")

export type Def = Config.YochoMitameDef

export type Bai = {
	futosa: number,
	akarusa: number,
	fuchi: number,
}

local YochoMitame = {}

-- サーバーが描いた予兆の範囲の部品に付ける印（CollectionService のタグ。Combat/Vfx.area）
YochoMitame.TAG = "YochoHani"
-- 予兆の部品の作り（部品の Attribute。Vfx.area が書く）。KATACHI_WA は外周の線のある円・輪、KATACHI_ITA は外周の線のある板
-- （箱・直線）、KATACHI_BO は扇の棒（線は無い）
YochoMitame.KATACHI_ATTRIBUTE = "YochoKatachi"
YochoMitame.KATACHI_WA = "Wa"
YochoMitame.KATACHI_ITA = "Ita"
YochoMitame.KATACHI_BO = "Bo"
-- 扇の最初の棒だけに、そこから最後の棒までの角度（度）を持たせる
YochoMitame.OGI_ATTRIBUTE = "YochoOgi"
-- 体の手前にも描く予兆か（部品の Attribute。敵軍の型。足す縁も体の手前に描く）
YochoMitame.TEMAE_ATTRIBUTE = "YochoTemae"
-- サーバーが予兆の部品に付けた外周の線の SurfaceGui と UIStroke の名前
YochoMitame.SEN_GUI = "YochoSenGui"
YochoMitame.SEN = "YochoSen"
-- 値を試す Lighting の Attribute（Vector3。X は太さ、Y は明るさ、Z は縁の濃さ）
YochoMitame.TAMESHI_ATTRIBUTE = "YochoBairitsuTameshi"

-- 1 倍（今までどおりの見た目）
function YochoMitame.ichi(): Bai
	return { futosa = 1, akarusa = 1, fuchi = 0 }
end

-- 倍率 bai が 1 倍（何も変えない）か
function YochoMitame.ichiKa(bai: Bai): boolean
	return bai.futosa <= 1 and bai.akarusa <= 1 and bai.fuchi <= 0
end

local function maze(saki: { Futosa: number, Akarusa: number, Fuchi: number }, w: number): Bai
	local x = math.clamp(w, 0, 1)
	return {
		futosa = 1 + (math.max(saki.Futosa, 1) - 1) * x,
		akarusa = 1 + (math.max(saki.Akarusa, 1) - 1) * x,
		fuchi = math.clamp(saki.Fuchi, 0, 1) * x,
	}
end

-- 闇の濃さ omo（0〜1。Yami.luau）のときの倍率。濃さ 0 で 1 倍、いちばん濃い時に YamiMitame の Yocho の値。herasu は動きを
-- 減らす設定の端末か（闇を HerasuBai 倍に弱めているので、倍率も同じだけ弱める）
function YochoMitame.yamiOf(yami: Config.YamiMitameDef, omo: number, herasu: boolean): Bai
	return maze(yami.Yocho, math.clamp(omo, 0, 1) * (if herasu then yami.HerasuBai else 1))
end

-- 区画の景色の行 keshiki（無ければ nil）の、進み susumi・入れ替えの重み omomi のときの倍率。行が無い・欄が無い時は 1 倍。
-- 進みが Kara までは 1 倍、Made で欄の値（Made が Kara 以下なら、Kara から先は欄の値）
function YochoMitame.keshikiOf(keshiki: Config.KeshikiDef?, susumi: number, omomi: number): Bai
	local yocho = if keshiki then keshiki.Yocho else nil
	if not yocho then
		return YochoMitame.ichi()
	end
	local haba = yocho.Made - yocho.Kara
	local w: number
	if haba > 0 then
		w = math.clamp((susumi - yocho.Kara) / haba, 0, 1)
	else
		w = if susumi >= yocho.Kara then 1 else 0
	end
	return maze(yocho, w * math.clamp(omomi, 0, 1))
end

-- 試しの値（Lighting の Attribute の Vector3 の X・Y・Z）。数でない値は読まない（nil）。1 より小さい太さ・明るさは 1 倍に、
-- 縁は 0〜1 に丸める
function YochoMitame.tameshiOf(futosa: unknown, akarusa: unknown, fuchi: unknown): Bai?
	if type(futosa) ~= "number" or type(akarusa) ~= "number" or type(fuchi) ~= "number" then
		return nil
	end
	if futosa ~= futosa or akarusa ~= akarusa or fuchi ~= fuchi then
		return nil
	end
	return maze({ Futosa = futosa, Akarusa = akarusa, Fuchi = fuchi }, 1)
end

-- 2 つの元の倍率を合わせる。欄ごとに大きいほうを使い（掛け合わせない）、上限 def.Jogen で切る
function YochoMitame.awaseru(def: Def, a: Bai, b: Bai): Bai
	return {
		futosa = math.clamp(math.max(a.futosa, b.futosa), 1, math.max(def.Jogen.Futosa, 1)),
		akarusa = math.clamp(math.max(a.akarusa, b.akarusa), 1, math.max(def.Jogen.Akarusa, 1)),
		fuchi = math.clamp(math.max(a.fuchi, b.fuchi), 0, 1),
	}
end

-- 倍率を刻み def.Kizami（1 を何等分するか）で丸める。闇が付く間・景色が進む間、同じ刻みの中では部品を書き直さない
function YochoMitame.kizamu(def: Def, bai: Bai): Bai
	local n = math.max(math.floor(def.Kizami), 1)
	return {
		futosa = math.max(math.round(bai.futosa * n) / n, 1),
		akarusa = math.max(math.round(bai.akarusa * n) / n, 1),
		fuchi = math.clamp(math.round(bai.fuchi * n) / n, 0, 1),
	}
end

-- 2 つの倍率が同じか（刻んだ後の値を比べる）
function YochoMitame.onajiKa(a: Bai, b: Bai): boolean
	return math.abs(a.futosa - b.futosa) < 1e-6
		and math.abs(a.akarusa - b.akarusa) < 1e-6
		and math.abs(a.fuchi - b.fuchi) < 1e-6
end

-- 倍率 bai のときの、足す縁の幅（スタッド。太さの倍率も掛かる）と透明度（縁の濃さ 0 で見えない 1、1 で def.Fuchi.Tomei）
function YochoMitame.fuchiOf(def: Def, bai: Bai): (number, number)
	local w = math.clamp(bai.fuchi, 0, 1)
	return def.Fuchi.Haba * math.max(bai.futosa, 1), 1 - (1 - def.Fuchi.Tomei) * w
end

-- 倍率 bai のときの、線を持たない部品（扇の棒・罠の地域の枠）の色へ縁の色を混ぜる割合（0〜def.Fuchi.BoMaze）
function YochoMitame.boMazeOf(def: Def, bai: Bai): number
	return math.clamp(def.Fuchi.BoMaze, 0, 1) * math.clamp(bai.fuchi, 0, 1)
end

return YochoMitame
