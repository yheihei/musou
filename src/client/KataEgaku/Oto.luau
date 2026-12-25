--!strict
-- 於兎（甲賀・巻物・口寄せ。兎を呼ぶ。#294）の型の見た目の描き手。種類（型の Enshutsu の Kind）→ 描き手の表を返す。
-- 形と道具は KataEgakuDogu.luau。描くだけで、当たり判定・ダメージ・予兆の印には触らない。素材は部品の色と組み込みの粒だけ。
--
-- - OtoHarai（通常 1。巻物払い）: 当たりで、筆の帯が前の箱の中を左から右へ走る（右上がりの弧。頭より上）
-- - OtoKaeshi（通常 2。巻物返し）: 当たりで、筆の帯が頭の上から前の地面へ落ちる（縦の弧）。落ちた所に細かい閃光
-- - OtoKorogashi（通常 3。転がし巻）: 放した巻物が、判定の直線の上を判定の速さで跳ねながら転がり、跳ねた山なりに筆の帯を残す
-- - OtoHaneUsagi（チャージ。口寄せ・跳ね兎）: 溜めの間、足もとに筆で描いた円の小さな陣。当たりの少し前に陣から大兎が前へ弧を描いて跳び、
--   当たりの時刻に箱の中へ着地する（地面に広がる波紋の絵と、兎の奥の閃光と粒）。もうひと跳ねして箱の先で消える
-- 通常とチャージの帯・波紋・閃光は KataKazari の絵（#557。前は Neon の紙の面と輪で、白い板に見えて体を隠した）
-- - OtoUsagi（乱舞。口寄せ・百兎走）: 予兆の間、頭の上に開いた紙の輪と、足もとに判定の半径まで広がる陣（外の輪と、兎の走る
--   向きの線）。当たりの時刻から、兎の群れが波の先（半径 × 経過 / bamen.namiByo）に合わせて放射に跳ねて走り、判定の端で消える。
--   群れが走り切る頃に、大兎が於兎の後ろへ落ちて白い粒を上げる。群れと大兎の部品は、予備動作の間に数フレームに分けて
--   先に作り、見えないまま置いておく（#317。当たりのフレームに作る重さを分ける。見た目は同じ）
--
-- 色は桜色（Iro か Iro2）と白と生成りの紙。乱舞の陣・紙・輪は、将は光る部品（Neon）、操作キャラ（型の Enshutsu の Fude）は筆の輪と
-- 字の書かれた巻物の帯の絵（#634。光る部品は後ろのカメラで白い塊と線に見えた）。兎は光らせない（#308。昼の戦場で白く飛んで玉に
-- 見えた）。体・頭・耳・顔を色で分けた 12 部品で組む（下の USAGI_BUHIN）

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KataEnshutsu = require(ReplicatedStorage.Shared.KataEnshutsu)
local KataEgakuDogu = require(script.Parent.Parent.KataEgakuDogu)
local KataKazari = require(script.Parent.Parent.KataKazari)

type Dogu = KataEgakuDogu.Dogu
type Bamen = KataEgakuDogu.Bamen

-- 生成りの紙の色（乱舞の頭の上の紙の輪。通常の 3 つの紙の帯は型の Iro）
local KAMI = Color3.fromRGB(255, 244, 214)
-- 頭の上の紙の輪の、開き始める秒・開ききるまでの秒・足もとからの高さ・開く前と開いた分の半径
local KAMI_HAJIME = 0.15
local KAMI_HIRAKU = 0.3
local KAMI_TAKASA = 6.9
local KAMI_HANKEI = { 0.6, 2.8 }
-- 操作キャラの奥義の陣と紙の輪（#634）: 筆の輪（判定の半径まで広がる外と、足もとの内）の幅・内の輪の半径・薄さ・回る速さ、巻物の帯の
-- 高さ・幅と絵 1 枚の長さ・開いた半径（スタッド）・回る速さ・輪の傾き（ラジアン）
local FUDE_JIN_HABA = { 2.8, 2.2 }
local FUDE_JIN_UCHI = 5.6
local FUDE_JIN_TOUMEI = 0.1
local FUDE_JIN_MAWARU = 1.1
local MAKI_TAKASA = 7.3
local MAKI_HABA = 1.5
local MAKI_E_NAGASA = 6
local MAKI_HANKEI = 3.6
local MAKI_MAWARU = 5
local MAKI_KATAMUKI = 0.16
-- 地面の線の、地面からの高さ
local UKI = 0.22
-- 通常の筆の帯（#557。巻物から走る墨の跡。かすれた筆の絵 KASURE の帯で、面はカメラへ向く）。光の足し込みと、いちばん濃い時の
-- 透明度、操作キャラの手前に重なる帯を透かす透明度と、重なりを見る幅の半分
local FUDE_HIKARI = 0.45
local FUDE_TOUMEI = 0.1
local FUDE_TEMAE = 0.7
local FUDE_TEMAE_HABA = 2
-- 添えの筆（太い筆の少し内を、遅れて走る細い桜色の筋）。太い筆に対する半径・開き・幅の割合と、遅れ（Nobi に対する割合）
local SOE_HANKEI = 0.9
local SOE_HIRAKI = 0.8
local SOE_HABA = 0.4
local SOE_OKURE = 0.25
-- 払い（通常 1）と返し（通常 2）の筆の幅（始めと終わり。払いは右へ、返しは地面へ細る）
local HARAI_HABA0 = 2.2
local HARAI_HABA1 = 0.8
local KAESHI_HABA0 = 2.4
local KAESHI_HABA1 = 0.9
-- 返しの落ちた所と、転がし巻の届いた先の細かい閃光（大きさ・秒・カメラから見て奥へずらす長さ）
local SAKI_SENKO = 3.6
local SAKI_SENKO_BYO = 0.22
local SAKI_SENKO_OKU = 1.5
-- 転がし巻（通常 3）: 跳ねる回数と山の高さ（地面の近くから、下忍の頭より上まで）、筆の帯の幅と節の数、着く所の土煙の粒の数
local KORO_HANE = 3
local KORO_TAKASA = 3.4
local KORO_HABA = 1.5
local KORO_FUSHI = 10
local KORO_TSUCHI = 4
-- チャージの着地の波紋（地面に寝かせた波紋の絵 HAMON）: 絵の外の輪の、絵の半分に対する割合（輪が箱の幅に収まるよう札を
-- 決める）、光の足し込み、いちばん濃い時の透明度、内の白い波紋の遅れ（秒）と大きさの割合
local HAMON_FUCHI = 0.9
local HAMON_HIKARI = 0.6
local HAMON_TOUMEI = 0.05
local HAMON_OKURE = 0.08
local HAMON_UCHI = 0.62
-- チャージの陣（筆で描く円。かすれた筆の弧を地面に寝かせる）: 外の円と内の円の弧の数（1 つの帯では円を閉じられない）、
-- 筆の幅（弧の始め。終わりは半分に細る）、弧と弧の透き間（弧の開きに対する割合）、いちばん濃い時の透明度、光の足し込み、
-- 桜色へ混ぜる白の割合（赤い予兆の上でも読める明るさ）、内の円を描き始める進み（外の円を描く進みに対して）
local JIN_SOTO = 3
local JIN_UCHI = 2
local JIN_HABA = 0.8
local JIN_UCHI_HABA = 0.5
local JIN_SUKIMA = 0.08
local JIN_TOUMEI = 0.1
local JIN_HIKARI = 0.5
local JIN_SHIRO = 0.5
local JIN_UCHI_KARA = 0.4
-- 着地の閃光（太い放射の絵。兎と操作キャラの奥へ出す）: 大きさ・秒・奥へずらす長さ
local CHAKU_SENKO = 6
local CHAKU_SENKO_BYO = 0.24
local CHAKU_SENKO_OKU = 3
-- チャージの陣の半径（陣は体の前に置く。箱は体から前だけなので、後ろへはみ出さない）と、陣の中心までの前への距離、
-- 大兎が跳び始める、当たりまでの秒数。着地する所と消える所（箱の長さに対する割合）
local HANE_JIN = 2.4
local HANE_JIN_MAE = 2.7
local HANE_TOBU = 0.42
local HANE_CHAKUCHI = 0.58
local HANE_SAKI = 0.74
-- 大兎の体の中心から一番下までの長さ（大きさ 1 の時）。地面に着く時（着地と、次のひと跳ねの始め）は跳ぶ向きへいっぱいに
-- 傾いていて、水平の時の 0.75 より腹と足が下がる
local HANE_SOKO = 0.88
-- 乱舞の兎が判定の端までに跳ねる回数と、跳ねる高さ（足もとから。下と上）
local HYAKU_HANE = 3
local HYAKU_SHITA = 2.4
local HYAKU_UE = 5.4
-- 乱舞の群れの兎の大きさ（1 で体の高さが 1.3、鼻の先から尾まで 2.7 スタッド）と、判定の端の手前で止める、体の中心から
-- 鼻と耳の先までの長さ（下りで前へ傾いた耳の先が 1.45 × 大きさ）
local HYAKU_OKISA = 1.6
local HYAKU_HANASAKI = 2.4
-- 乱舞の大兎が落ち始める、走り切るまでの秒数と、落ちた後に残る秒数、於兎の後ろへ離す距離
local OUSAGI_OCHIRU = 0.4
local OUSAGI_NOKORU = 0.75
-- （#308。光らない体にしたので、3.4 だと大兎の頭（中心から 4.0 前へ出る）が於兎の体に重なって隠した。重ならない距離へ離す）
local OUSAGI_USHIRO = 5.2
-- 乱舞の大兎の大きさ
local OUSAGI_OKISA = 3
-- 着地で沈む深さ（スタッド）と前への傾き（ラジアン）、起き上がるまでの秒（操作キャラの奥義 def.ShimeBetsu だけ。#649）
local OUSAGI_SHIZUMU = 0.7
local OUSAGI_NOMERI = 0.28
local OUSAGI_SHIZUMU_BYO = 0.22
-- 乱舞の兎（群れと大兎）を予備動作の間に先に作る、1 フレームの匹数（#317。1 匹 12 部品）
local HYAKU_TSUKURU = 2

-- 口寄せの兎（#308）。昼の明るい地面（草・土・白い石）でも形が読めるよう、光らない素材の色で体・頭・耳・顔を分ける。
-- 頭・耳の外・尾は白、体は頭より少し暗い薄い灰、下の側に濃い灰の腹と足（輪郭の代わり）、耳の内側に桃色、目は濃い赤、鼻は桃色
local USAGI_SHIRO = Color3.fromRGB(246, 244, 240)
local USAGI_KARADA = Color3.fromRGB(224, 220, 224)
local USAGI_HARA = Color3.fromRGB(158, 146, 156)
local USAGI_ASHI = Color3.fromRGB(112, 100, 112)
local USAGI_MIMI = Color3.fromRGB(235, 105, 150)
local USAGI_ME = Color3.fromRGB(176, 22, 48)
local USAGI_HANA = Color3.fromRGB(226, 92, 132)

-- 兎の部品 1 つ。katachi は Tama（球）・Daen（楕円の球。Part と球の SpecialMesh）・Tsutsu（円柱。軸は X）。
-- okisa と ichi は兎の大きさ 1 の時の値（兎の大きさを掛ける）。ichi は体の中心から（前が -Z、上が +Y）
type UsagiBuhin = { na: string, katachi: "Tama" | "Daen" | "Tsutsu", okisa: Vector3, ichi: CFrame, iro: Color3 }

-- 耳（長さ 1.5 = 頭の 1.5 倍）。付け根は頭の上の中、後ろへ 20 度倒し、外へ 12 度開く
local function mimiNoIchi(gawa: number): CFrame
	return CFrame.new(0.26 * gawa, 0.8, -0.73)
		* CFrame.Angles(math.rad(20), 0, math.rad(-12) * gawa)
		* CFrame.new(0, 0.66, 0)
end
-- 耳の内側（耳の前の面から少し出す）
local MIMI_UCHI = CFrame.new(0, -0.04, -0.08)

-- 兎 1 匹の部品（12）。一番下（足の裏・腹の下）は体の中心から 0.75 下（水平に立たせる時は、中心を足もと + 0.75 × 大きさ に
-- 置く。傾けて着地する跳ね兎は HANE_SOKO）。
-- 一番前は鼻の先の 1.35、一番後ろは尾の 1.37。体は前後に長い楕円、頭は体の前の端に半分出た別の球、耳は頭より長い
local USAGI_BUHIN: { UsagiBuhin } = {
	{
		na = "Karada",
		katachi = "Daen",
		okisa = Vector3.new(1.4, 1.3, 1.9),
		ichi = CFrame.new(0, 0.02, 0.15),
		iro = USAGI_KARADA,
	},
	-- 腹。体より下へずらした濃い灰の楕円（体の下の 3 割と後ろの下に、濃い縁として見える）
	{
		na = "Hara",
		katachi = "Daen",
		okisa = Vector3.new(1.3, 1.18, 1.8),
		ichi = CFrame.new(0, -0.16, 0.17),
		iro = USAGI_HARA,
	},
	{
		na = "Atama",
		katachi = "Tama",
		okisa = Vector3.new(1, 1, 1),
		ichi = CFrame.new(0, 0.42, -0.8),
		iro = USAGI_SHIRO,
	},
	{
		na = "MimiHidari",
		katachi = "Daen",
		okisa = Vector3.new(0.38, 1.5, 0.2),
		ichi = mimiNoIchi(-1),
		iro = USAGI_SHIRO,
	},
	{
		na = "MimiMigi",
		katachi = "Daen",
		okisa = Vector3.new(0.38, 1.5, 0.2),
		ichi = mimiNoIchi(1),
		iro = USAGI_SHIRO,
	},
	{
		na = "MimiUchiHidari",
		katachi = "Daen",
		okisa = Vector3.new(0.22, 1.12, 0.14),
		ichi = mimiNoIchi(-1) * MIMI_UCHI,
		iro = USAGI_MIMI,
	},
	{
		na = "MimiUchiMigi",
		katachi = "Daen",
		okisa = Vector3.new(0.22, 1.12, 0.14),
		ichi = mimiNoIchi(1) * MIMI_UCHI,
		iro = USAGI_MIMI,
	},
	-- 目。頭を横に貫く 1 本の円柱の両端が、頭の左右の前寄りに出る（横からは丸、前からは頭の両脇の濃い赤）
	{
		na = "Me",
		katachi = "Tsutsu",
		okisa = Vector3.new(0.96, 0.22, 0.22),
		ichi = CFrame.new(0, 0.5, -1.05),
		iro = USAGI_ME,
	},
	{
		na = "Hana",
		katachi = "Tama",
		okisa = Vector3.new(0.16, 0.16, 0.16),
		ichi = CFrame.new(0, 0.35, -1.265),
		iro = USAGI_HANA,
	},
	{
		na = "Shippo",
		katachi = "Tama",
		okisa = Vector3.new(0.5, 0.5, 0.5),
		ichi = CFrame.new(0, 0.2, 1.12),
		iro = USAGI_SHIRO,
	},
	-- 後ろ足。腹の両脇の下に、前へ長い濃い灰の楕円
	{
		na = "AshiHidari",
		katachi = "Daen",
		okisa = Vector3.new(0.42, 0.3, 1.25),
		ichi = CFrame.new(-0.5, -0.6, -0.1),
		iro = USAGI_ASHI,
	},
	{
		na = "AshiMigi",
		katachi = "Daen",
		okisa = Vector3.new(0.42, 0.3, 1.25),
		ichi = CFrame.new(0.5, -0.6, -0.1),
		iro = USAGI_ASHI,
	},
}

-- 体の向き（水平）
local function mukiOf(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local muki = Vector3.new(look.X, 0, look.Z)
	return if muki.Magnitude > 0.01 then muki.Unit else Vector3.new(0, 0, -1)
end

-- 兎（部品）。parts は USAGI_BUHIN と同じ並び。oki は今の大きさでの部品の置き場所（体の中心から）
type Usagi = { parts: { Part }, oki: { CFrame }, okisa: number, toumei: number }

-- 兎を作る（見えないまま。usagiWoOku で置く）。dogu.buhin の光る素材（Neon）を、光らない素材に替える
local function usagiWoTsukuru(dogu: Dogu): Usagi
	local usagi: Usagi = { parts = {}, oki = {}, okisa = 0, toumei = 1 }
	for index, buhin in USAGI_BUHIN do
		local part = dogu.buhin(buhin.okisa, buhin.iro, 1)
		part.Name = "Usagi" .. buhin.na
		part.Material = Enum.Material.SmoothPlastic
		if buhin.katachi == "Tama" then
			part.Shape = Enum.PartType.Ball
		elseif buhin.katachi == "Tsutsu" then
			part.Shape = Enum.PartType.Cylinder
		else
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		usagi.parts[index] = part
		usagi.oki[index] = buhin.ichi
	end
	return usagi
end

-- 兎の大きさを okisa にする（変わった時だけ書く）
local function usagiNoOkisa(usagi: Usagi, okisa: number)
	if usagi.okisa ~= okisa then
		usagi.okisa = okisa
		for index, buhin in USAGI_BUHIN do
			usagi.parts[index].Size = buhin.okisa * okisa
			usagi.oki[index] = CFrame.new(buhin.ichi.Position * okisa) * buhin.ichi.Rotation
		end
	end
end

-- 兎を置く場所を、まとめて書く並び（parts と cframes。同じ番号が組）へ足す。cframe は体の中心と向き（前が -Z）、okisa は
-- 大きさ（1 で体の高さが 1.3、足の裏から耳の先まで 2.85、鼻の先から尾まで 2.7 スタッド）。大きさと透明度は変わった時だけ
-- 書き、見えない間は足さない（動かさない）。並びは workspace:BulkMoveTo で 1 回に書く（#317。部品ごとに CFrame を書くと、
-- 群れの約 170 部品で 1 フレーム 2 ms を超えた）
local function usagiWoAtsumeru(
	usagi: Usagi,
	cframe: CFrame,
	okisa: number,
	toumei: number,
	parts: { BasePart },
	cframes: { CFrame }
)
	if usagi.toumei ~= toumei then
		usagi.toumei = toumei
		for _, part in usagi.parts do
			part.Transparency = toumei
		end
	end
	if toumei >= 1 then
		return
	end
	usagiNoOkisa(usagi, okisa)
	for index, part in usagi.parts do
		local n = #parts + 1
		parts[n] = part
		cframes[n] = cframe * usagi.oki[index]
	end
end

-- まとめた並びを 1 回に書いて、並びを空にする（次のフレームも同じ表を使う）
local function matometeOku(parts: { BasePart }, cframes: { CFrame })
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(cframes)
	end
end

-- 1 匹の兎を置く（usagiWoAtsumeru と同じ。並びはこの関数の中だけで使い回す）
local okuParts: { BasePart } = {}
local okuCframes: { CFrame } = {}
local function usagiWoOku(usagi: Usagi, cframe: CFrame, okisa: number, toumei: number)
	usagiWoAtsumeru(usagi, cframe, okisa, toumei, okuParts, okuCframes)
	matometeOku(okuParts, okuCframes)
end

local function usagiWoKesu(usagi: Usagi)
	for _, part in usagi.parts do
		part:Destroy()
	end
end

-- 乱舞の当たりで走らせる兎（群れと大兎）。予備動作の間に先に作って隠しておき、当たりで受け取る（#317。当たりのフレームに
-- まとめて作ると、1 フレームに部品 181 で、上限の部品 120・2 ms を超えた）。型ごとの見た目（bamen.jotai）で引く
type Junbi = { mure: { Usagi }, ousagi: Usagi?, kai: number }
local junbiOf: { [KataEgakuDogu.Jotai]: Junbi } = {}

-- 先に作る兎を、1 フレームに HYAKU_TSUKURU 匹まで作る（群れ kazu 匹、次に大兎）。大きさも先に合わせておく（当たりの
-- フレームに書かない）
local function usagiWoJunbi(dogu: Dogu, junbi: Junbi, kazu: number)
	for _ = 1, HYAKU_TSUKURU do
		if #junbi.mure < kazu then
			local usagi = usagiWoTsukuru(dogu)
			usagiNoOkisa(usagi, HYAKU_OKISA)
			table.insert(junbi.mure, usagi)
		elseif not junbi.ousagi then
			local ousagi = usagiWoTsukuru(dogu)
			usagiNoOkisa(ousagi, OUSAGI_OKISA)
			junbi.ousagi = ousagi
		else
			return
		end
	end
end

local function kakusu(parts: { Part })
	for _, part in parts do
		part.Transparency = 1
	end
end

-- 操作キャラの手前に重なる帯を透かした透明度（ichi は帯の真ん中の、地面の上の位置）
local function temaeDe(dogu: Dogu, ichi: Vector3, toumei: number): number
	return toumei + math.max(FUDE_TEMAE - toumei, 0) * dogu.temaeOf(ichi, FUDE_TEMAE_HABA)
end

-- 絵の帯と、前に書いた濃さ（同じ値は書き直さない）。mannaka は帯の真ん中の位置（手前に重なるかを見る）
type Fude = { obi: KataKazari.Obi, mannaka: Vector3, made: number, toumei: number }

local function fudeNi(obi: KataKazari.Obi, mannaka: Vector3): Fude
	return { obi = obi, mannaka = mannaka, made = -1, toumei = -1 }
end

local function fudeWoMiseru(fude: Fude, made: number, toumei: number)
	if fude.made ~= made or fude.toumei ~= toumei then
		fude.made = made
		fude.toumei = toumei
		KataKazari.obiWoMiseru(fude.obi, made, toumei)
	end
end

-- 位置 ichi で、X 軸を muki へ向けた CFrame（Beam の曲がりは、Attachment の X 軸の向きへ膨らむ）
local function xMuki(ichi: Vector3, muki: Vector3): CFrame
	local ue = if math.abs(muki.Y) > muki.Magnitude * 0.999 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
	return CFrame.lookAt(ichi, ichi + muki, ue) * CFrame.Angles(0, math.pi / 2, 0)
end

-- 通常 1・2 の筆の帯。base の水平の円（base が傾いていれば、その面）の上の弧を、端から端へ走らせて見せる。太い筆
-- （生成りから桜色へ）と、少し内を遅れて走る細い添えの筆（桜色）の 2 本。面はカメラへ向ける（どの向きから見ても筆の跡に
-- 見える）。owari は帯が届き切った時に 1 回呼ぶ
local function fudeNoObi(
	dogu: Dogu,
	bamen: Bamen,
	base: CFrame,
	hankei: number,
	naka: number,
	hiraki: number,
	haba0: number,
	haba1: number,
	owari: (() -> ())?
)
	local def = bamen.def
	local kami, momo = dogu.iroOf(def.Iro), dogu.iroOf(def.Iro2)
	local futoi =
		KataKazari.koObi(dogu, base, hankei, naka, hiraki, haba0, haba1, KataKazari.E.KASURE, kami, FUDE_HIKARI)
	futoi.beam.Color = ColorSequence.new(kami, momo)
	futoi.beam.FaceCamera = true
	local soe = KataKazari.koObi(
		dogu,
		base,
		hankei * SOE_HANKEI,
		naka,
		hiraki * SOE_HIRAKI,
		haba0 * SOE_HABA,
		haba1 * SOE_HABA,
		KataKazari.E.KASURE,
		momo,
		FUDE_HIKARI
	)
	soe.beam.FaceCamera = true
	local mannaka = (base * CFrame.Angles(0, naka, 0) * CFrame.new(0, 0, -hankei)).Position
	local todoita = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def),
		koshin = function(t: number)
			local _, kosa = KataEnshutsu.hirogariOf(def, t)
			if not kosa then
				return
			end
			local susumi = t / def.Nobi
			local toumei = temaeDe(dogu, mannaka, dogu.toumeiOf(FUDE_TOUMEI, kosa))
			KataKazari.obiWoMiseru(futoi, math.clamp(susumi * 1.25, 0, 1), toumei)
			KataKazari.obiWoMiseru(soe, math.clamp((susumi - SOE_OKURE) * 1.25, 0, 1), toumei)
			if owari and not todoita and t >= def.Nobi then
				todoita = true
				owari()
			end
		end,
		kesu = function()
			futoi.dai:Destroy()
			soe.dai:Destroy()
		end,
	})
end

-- 通常 1（巻物払い）。前の箱の中を、筆の帯が左から右へ右上がりに走る
local function haraiAtari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local shape = bamen.kata.Hits[1].Shape
	local haba = shape.Width or 8
	local here = bamen.root.Position
	local chushin = Vector3.new(here.X, bamen.ashimoto + 4.4, here.Z)
	local saki = bamen.hankei * 0.86
	-- 弧の両端が箱の幅の中に収まる開き
	local hiraki = 2 * math.asin(math.clamp((haba / 2 - 0.4) / saki, 0, 1))
	-- 向きの軸で裏返して左から右へ走らせ、右を少し高くする
	local base = CFrame.lookAt(chushin, chushin + mukiOf(bamen.root)) * CFrame.Angles(0, 0, math.pi + math.rad(10))
	fudeNoObi(dogu, bamen, base, saki, 0, hiraki, HARAI_HABA0, HARAI_HABA1, nil)
end

-- 通常 2（巻物返し）。筆の帯が頭の上から前の地面へ落ちる（体の向きに立てた縦の弧）
local function kaeshiAtari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local here = bamen.root.Position
	local muki = mukiOf(bamen.root)
	local chushin = Vector3.new(here.X, bamen.ashimoto + 1.2, here.Z)
	local hankei = math.min(bamen.hankei * 0.8, 7.2)
	-- 向きの軸で 90 度倒すと、円が体の向きに立つ（負の角度が上、0 が前）。真上の少し前から、前の地面の少し上まで
	local base = CFrame.lookAt(chushin, chushin + muki) * CFrame.Angles(0, 0, math.pi / 2)
	local ue, shita = math.rad(-80), math.rad(5)
	local ochiru = chushin + muki * hankei
	local momo = dogu.iroOf(def.Iro2)
	fudeNoObi(dogu, bamen, base, hankei, (ue + shita) / 2, shita - ue, KAESHI_HABA0, KAESHI_HABA1, function()
		-- 叩きつけた所に、墨の飛沫の細かい閃光と粒
		KataKazari.senko(dogu, ochiru, momo, SAKI_SENKO, SAKI_SENKO_BYO, SAKI_SENKO_OKU, KataKazari.E.SHOGEKI_HOSO)
		dogu.chirasu(ochiru, dogu.KIRAMEKI, dogu.iroOf(def.Iro), 10, 0.7, 9)
	end)
end

-- 通常 3（転がし巻）。放した巻物が判定の直線の上を判定の速さで跳ねながら転がり、跳ねた山なりに筆の帯を残す
local function korogashiAtari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local shape = bamen.kata.Hits[1].Shape
	local nagasa = shape.Length or bamen.hankei
	local hayasa = shape.Speed or 60
	local haba = (shape.Width or 4) * 0.7
	local muki = mukiOf(bamen.root)
	local here = bamen.root.Position
	local moto = Vector3.new(here.X, bamen.ashimoto, here.Z)
	local kamiIro = dogu.iroOf(def.Iro)
	local momo = dogu.iroOf(def.Iro2)
	-- KORO_HANE 回跳ねる（1 回の跳ねで進む長さ hane）
	local hane = nagasa / KORO_HANE
	local function ichiOf(x: number): Vector3
		local takasa = 1 + KORO_TAKASA * math.abs(math.sin(math.pi * x / hane))
		return moto + muki * x + Vector3.new(0, takasa, 0)
	end
	-- 跳ねの山ごとに 1 本の筆の帯。両端から、跳ねの 1/3 進んで山の高さの 4/3 上がった所を制御点にすると、山なりの曲線になる
	-- （帯の上の進みは、前への進みと同じ割合）。帯は巻きが跳ねに入ったコマに作る（当たりのコマに重ねない）
	local agaru = muki * (hane / 3) + Vector3.new(0, KORO_TAKASA * 4 / 3, 0)
	local sagaru = muki * (hane / 3) - Vector3.new(0, KORO_TAKASA * 4 / 3, 0)
	local obi: { Fude } = {}
	local function obiWoTsukuru(ban: number): Fude
		local a, b = ichiOf((ban - 1) * hane), ichiOf(ban * hane)
		local made = KataKazari.obi(dogu, a, b, KORO_HABA, KORO_HABA, KataKazari.E.KASURE, kamiIro, FUDE_HIKARI)
		local beam = made.beam
		local hashi0, hashi1 = beam.Attachment0, beam.Attachment1
		if hashi0 and hashi1 then
			hashi0.WorldCFrame = xMuki(a, agaru)
			hashi1.WorldCFrame = xMuki(b, sagaru)
			beam.CurveSize0 = agaru.Magnitude
			beam.CurveSize1 = sagaru.Magnitude
			beam.Segments = KORO_FUSHI
		end
		-- 手もとの生成りから、先の桜色へ
		beam.Color = ColorSequence.new(kamiIro:Lerp(momo, (ban - 1) / KORO_HANE), kamiIro:Lerp(momo, ban / KORO_HANE))
		return fudeNi(made, moto + muki * ((ban - 0.5) * hane))
	end
	-- 巻物の巻き（円柱の軸は X = 体の横）と、真ん中の紐。光らせない（Neon だと白く飛んで、光の玉に見えた）
	local maki = dogu.buhin(Vector3.new(haba + 0.4, 1.5, 1.5), kamiIro, 1)
	maki.Shape = Enum.PartType.Cylinder
	maki.Material = Enum.Material.SmoothPlastic
	local himo = dogu.buhin(Vector3.new(0.5, 1.7, 1.7), momo, 1)
	himo.Shape = Enum.PartType.Cylinder
	himo.Material = Enum.Material.SmoothPlastic
	local todoku = nagasa / hayasa
	-- 巻きと帯は、巻きの太さの分だけ直線の先の手前で止める
	local owari = nagasa - 0.8
	local todoita = false
	local makiMieru = false
	local tsuita = 1
	dogu.tasu({
		hajime = os.clock(),
		nagasa = todoku + def.Nokori,
		koshin = function(t: number)
			local x = math.min(t * hayasa, owari)
			local kosa = if t <= todoku then 1 else 1 - (t - todoku) / def.Nokori
			if t <= todoku then
				-- 巻きは、ほどけるほど細くなる
				local futosa = 1.5 - 0.7 * x / nagasa
				local ichi = ichiOf(x)
				local muku = CFrame.lookAt(ichi, ichi + muki)
				maki.Size = Vector3.new(haba + 0.4, futosa, futosa)
				maki.CFrame = muku
				himo.Size = Vector3.new(0.5, futosa + 0.2, futosa + 0.2)
				himo.CFrame = muku
				if not makiMieru then
					makiMieru = true
					maki.Transparency = 0
					himo.Transparency = 0
				end
			elseif makiMieru then
				makiMieru = false
				maki.Transparency = 1
				himo.Transparency = 1
			end
			-- 巻きの今いる跳ね（1 から）。入った跳ねの帯を 1 コマに 1 本作り、地面に着いた所に小さな土煙
			local ima = math.min(math.floor(x / hane) + 1, KORO_HANE)
			if #obi < ima then
				table.insert(obi, obiWoTsukuru(#obi + 1))
			end
			if tsuita < ima then
				tsuita += 1
				dogu.chirasu(
					moto + muki * ((tsuita - 1) * hane) + Vector3.new(0, 0.5, 0),
					dogu.KEMURI,
					kamiIro,
					KORO_TSUCHI,
					1.2,
					5
				)
			end
			-- 帯は巻きの通った所まで見せる（通り過ぎた帯は、薄れ始めるまで書き直さない）
			for index, fude in obi do
				local made = math.clamp((x - (index - 1) * hane) / hane, 0, 1)
				fudeWoMiseru(fude, made, temaeDe(dogu, fude.mannaka, dogu.toumeiOf(FUDE_TOUMEI, kosa)))
			end
			if not todoita and t >= todoku then
				todoita = true
				local saki = ichiOf(owari)
				KataKazari.senko(
					dogu,
					saki,
					momo,
					SAKI_SENKO,
					SAKI_SENKO_BYO,
					SAKI_SENKO_OKU,
					KataKazari.E.SHOGEKI_HOSO
				)
				dogu.chirasu(saki, dogu.KIRAMEKI, momo, 16, 0.8, 10)
			end
		end,
		kesu = function()
			for _, fude in obi do
				fude.obi.dai:Destroy()
			end
			maki:Destroy()
			himo:Destroy()
		end,
	})
	dogu.shime(def, here, nagasa)
end

-- チャージ（口寄せ・跳ね兎）。溜めの間の足もとの陣と、陣から前へ跳ぶ大兎
local function haneUsagiHajime(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local nagasa = bamen.hankei
	local yobi = bamen.timeline.Startup
	local momo = dogu.iroOf(def.Iro)
	-- 陣は筆で描いた円（#557。前は Neon の輪と六角）。外の円は JIN_SOTO 本の弧、内の円は JIN_UCHI 本の弧（外と逆に回る）。
	-- 並びは外の弧、内の弧の順。弧は台ごと回して置くので、始めは体の所に作る
	local jinIro = momo:Lerp(Color3.new(1, 1, 1), JIN_SHIRO)
	local jinMoto = CFrame.new(bamen.root.Position)
	local jin: { Fude } = {}
	for index = 1, JIN_SOTO + JIN_UCHI do
		local soto = index <= JIN_SOTO
		local kazu = if soto then JIN_SOTO else JIN_UCHI
		local hiraki = math.pi * 2 / kazu
		local haba = if soto then JIN_HABA else JIN_UCHI_HABA
		jin[index] = fudeNi(
			KataKazari.koObi(
				dogu,
				jinMoto,
				if soto then HANE_JIN else HANE_JIN * 0.62,
				index * hiraki,
				hiraki * (1 - JIN_SUKIMA),
				haba,
				haba * 0.5,
				KataKazari.E.KASURE,
				jinIro,
				JIN_HIKARI
			),
			Vector3.zero
		)
	end
	local usagi = usagiWoTsukuru(dogu)
	local okisa = 2.6
	local hankeiUsagi = HANE_SOKO * okisa
	local chakuchi = nagasa * HANE_CHAKUCHI
	local saki = nagasa * HANE_SAKI
	bamen.jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		local here = root.Position
		local muki = mukiOf(root)
		local ato = math.max(t - yobi, 0)
		-- 陣は予備動作の 4 割で描ききり（外の円は弧を順に、内の円は遅れて）、当たりの後に薄れて消える
		local a = math.clamp(t / (yobi * 0.4), 0, 1)
		local kosa = 1 - math.clamp(ato / def.Nokori, 0, 1)
		if kosa <= 0 then
			for _, fude in jin do
				fudeWoMiseru(fude, 0, 1)
			end
		else
			local base = CFrame.new(Vector3.new(here.X, ashimoto + UKI, here.Z) + muki * HANE_JIN_MAE)
			local sotoBase = base * CFrame.Angles(0, t * 1.2, 0)
			local uchiBase = base * CFrame.Angles(0, -t * 2, 0)
			local toumei = dogu.toumeiOf(JIN_TOUMEI, kosa)
			for index, fude in jin do
				if index <= JIN_SOTO then
					fude.obi.dai.CFrame = sotoBase
					fudeWoMiseru(fude, math.clamp(a * JIN_SOTO - (index - 1), 0, 1), toumei)
				else
					fude.obi.dai.CFrame = uchiBase
					fudeWoMiseru(fude, math.clamp((a - JIN_UCHI_KARA) / (1 - JIN_UCHI_KARA), 0, 1), toumei)
				end
			end
		end
		-- 大兎。当たりの HANE_TOBU 秒前に陣から出て、当たりの時刻に着地する。もうひと跳ねして箱の先で消える
		local s = t - (yobi - HANE_TOBU)
		local nokoru = def.Nokori
		if s < 0 or ato > nokoru then
			usagiWoOku(usagi, CFrame.new(here), okisa, 1)
			return
		end
		local mae: number, takasa: number, noboru: number, toumei: number, bai: number
		if ato <= 0 then
			local u = s / HANE_TOBU
			mae = HANE_JIN_MAE + (chakuchi - HANE_JIN_MAE) * u
			takasa = 5.2 * 4 * u * (1 - u)
			noboru = 5.2 * 4 * (1 - 2 * u) / (chakuchi - HANE_JIN_MAE)
			toumei = 0
			-- 陣から出る間に大きくなる
			bai = 0.35 + 0.65 * math.clamp(u / 0.3, 0, 1)
		else
			local u = ato / nokoru
			mae = chakuchi + (saki - chakuchi) * u
			takasa = 2 * 4 * u * (1 - u)
			noboru = 2 * 4 * (1 - 2 * u) / (saki - chakuchi)
			toumei = u
			bai = 1
		end
		local ichi = Vector3.new(here.X, ashimoto + hankeiUsagi * bai + takasa, here.Z) + muki * mae
		-- 跳ぶ向きへ少しだけ傾ける（傾けすぎると、下りで耳が頭の前へ倒れて箱の先へ出る）
		local muku = CFrame.lookAt(ichi, ichi + muki + Vector3.new(0, math.clamp(noboru, -0.45, 0.45), 0))
		usagiWoOku(usagi, muku, okisa * bai, toumei)
	end
	table.insert(bamen.jotai.kesu, function()
		for _, fude in jin do
			fude.obi.dai:Destroy()
		end
		usagiWoKesu(usagi)
	end)
end

-- 地面に寝かせた波紋の絵の札（四角い Beam。まだ透明で、大きさは hamonWoOku が書く）。saki は奥の端の Attachment
type Hamon = { obi: KataKazari.Obi, saki: Attachment?, kieta: boolean }

local function hamonWoTsukuru(dogu: Dogu, chushin: Vector3, muki: Vector3, color: Color3): Hamon
	local obi = KataKazari.jimenObi(
		dogu,
		chushin - muki * 0.5,
		chushin + muki * 0.5,
		1,
		1,
		UKI,
		KataKazari.E.HAMON,
		color,
		HAMON_HIKARI
	)
	return { obi = obi, saki = obi.beam.Attachment1, kieta = false }
end

-- 波紋を、当たりから t 秒の大きさと濃さにする（広がりと濃さは KataEnshutsu.hirogariOf。hankei は広がりきった札の半分）
local function hamonWoOku(
	dogu: Dogu,
	def: KataEgakuDogu.Def,
	hamon: Hamon,
	chushin: Vector3,
	muki: Vector3,
	hankei: number,
	t: number
)
	local hirogari, kosa = KataEnshutsu.hirogariOf(def, t)
	local saki = hamon.saki
	if not hirogari or not kosa or not saki then
		if t > 0 and not hamon.kieta then
			hamon.kieta = true
			hamon.obi.beam.Transparency = NumberSequence.new(1)
		end
		return
	end
	local r = hankei * hirogari
	local ue = Vector3.new(0, UKI, 0)
	-- 台は手前の端で奥を向く。奥の端の Attachment は台の子なので、台を動かしてから置く
	hamon.obi.dai.CFrame = CFrame.lookAt(chushin - muki * r + ue, chushin + muki * r + ue)
	saki.Position = Vector3.new(0, 0, -r * 2)
	hamon.obi.beam.Width0 = r * 2
	hamon.obi.beam.Width1 = r * 2
	hamon.obi.beam.Transparency = NumberSequence.new(dogu.toumeiOf(HAMON_TOUMEI, kosa))
end

-- チャージの当たり。大兎の着地で、地面に桜色の波紋が広がり、遅れて内に白い波紋（箱の幅の中）。兎の奥に閃光、土煙と粒
local function haneUsagiAtari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local shape = bamen.kata.Hits[1].Shape
	local haba = shape.Width or 9
	local here = bamen.root.Position
	local muki = mukiOf(bamen.root)
	local chakuchi = Vector3.new(here.X, bamen.ashimoto, here.Z) + muki * bamen.hankei * HANE_CHAKUCHI
	local momo = dogu.iroOf(def.Iro)
	local shiro = dogu.iroOf(def.Iro2)
	-- 絵の外の輪が、箱の幅の中（前の輪と同じ半径）に収まる札の大きさ
	local hankei = haba / 2 * 0.92 / HAMON_FUCHI
	local soto = hamonWoTsukuru(dogu, chakuchi, muki, momo)
	local uchi = hamonWoTsukuru(dogu, chakuchi, muki, shiro)
	dogu.tasu({
		hajime = os.clock(),
		nagasa = KataEnshutsu.nagasaOf(def) + HAMON_OKURE,
		koshin = function(t: number)
			hamonWoOku(dogu, def, soto, chakuchi, muki, hankei, t)
			hamonWoOku(dogu, def, uchi, chakuchi, muki, hankei * HAMON_UCHI, t - HAMON_OKURE)
		end,
		kesu = function()
			soto.obi.dai:Destroy()
			uchi.obi.dai:Destroy()
		end,
	})
	KataKazari.senko(
		dogu,
		chakuchi + Vector3.new(0, 1.5, 0),
		momo,
		CHAKU_SENKO,
		CHAKU_SENKO_BYO,
		CHAKU_SENKO_OKU,
		KataKazari.E.SHOGEKI
	)
	dogu.chirasu(chakuchi + Vector3.new(0, 1.5, 0), dogu.KEMURI, shiro, 16, 3, 16)
	dogu.chirasu(chakuchi + Vector3.new(0, 3.6, 0), dogu.KIRAMEKI, momo, 20, 1, 22)
	dogu.shime(def, chakuchi, bamen.hankei)
end

-- 型の向きを、輪の角度（ラジアン）にする
local function kakudoOf(root: BasePart): number
	local muki = mukiOf(root)
	return math.atan2(-muki.X, -muki.Z)
end

-- 乱舞の予兆の見た目。jin は足もとの陣（base は中心、r は今の半径、moto は体の向き）、kami は頭の上の紙の輪（hiraku は開いた割合。
-- nil なら隠す）
type Yochou = {
	jin: (t: number, base: CFrame, r: number, moto: number, kosa: number) -> (),
	kami: (t: number, ichi: Vector3, hiraku: number?) -> (),
	jinKesu: () -> (),
	kamiKesu: () -> (),
}

-- 将の予兆: 光る部品の輪と、兎の走る向きの細い線、紙の輪
local function buhinNoYochou(dogu: Dogu, momo: Color3, kazu: number, hankei: number): Yochou
	local soto = dogu.waWoTsukuru(20, momo)
	local sen: { Part } = {}
	for index = 1, kazu do
		sen[index] = dogu.buhin(Vector3.new(0.22, 0.12, 1), momo, 1)
	end
	local kami = dogu.waWoTsukuru(12, KAMI)
	local kamiSen = dogu.waWoTsukuru(12, momo)
	local senParts: { BasePart } = {}
	local senCframes: { CFrame } = {}
	local senNagasa = -1
	local senToumei = -1
	return {
		jin = function(t: number, base: CFrame, r: number, moto: number, kosa: number)
			dogu.waWoOku(
				soto,
				base * CFrame.Angles(0, t * 0.6, 0),
				r,
				0,
				math.pi * 2,
				0.35,
				0.12,
				dogu.toumeiOf(0.1, kosa),
				false,
				1
			)
			-- 兎の走る向きの細い線（中心の近くから輪の手前まで）
			local uchi = hankei * 0.1
			local nagasa = math.max(r * 0.96 - uchi, 0.1)
			-- 長さと透明度は変わった時だけ書き、置き場所は BulkMoveTo で 1 回に書く（#317。当たりの後は群れと重なって続く）
			local senKaeru = nagasa ~= senNagasa
			senNagasa = nagasa
			local toumei = dogu.toumeiOf(0.35, kosa)
			local toumeiKaeru = toumei ~= senToumei
			senToumei = toumei
			for index, part in sen do
				if senKaeru then
					part.Size = Vector3.new(0.22, 0.12, nagasa)
				end
				if toumeiKaeru then
					part.Transparency = toumei
				end
				senParts[index] = part
				senCframes[index] = base
					* CFrame.Angles(0, moto + (index - 1) * math.pi * 2 / kazu, 0)
					* CFrame.new(0, 0, -(uchi + nagasa / 2))
			end
			matometeOku(senParts, senCframes)
		end,
		kami = function(t: number, ichi: Vector3, hiraku: number?)
			if not hiraku then
				kakusu(kami)
				kakusu(kamiSen)
				return
			end
			local base = CFrame.new(ichi) * CFrame.Angles(0, -t * 2.4, 0)
			local r = KAMI_HANKEI[1] + KAMI_HANKEI[2] * hiraku
			dogu.waWoOku(kami, base, r, 0, math.pi * 2, 0.12, 1.2, 0.08, false, 1)
			dogu.waWoOku(kamiSen, base, r, 0, math.pi * 2, 0.26, 0.2, 0, false, 1)
		end,
		jinKesu = function()
			dogu.kesuAll(soto)
			dogu.kesuAll(sen)
		end,
		kamiKesu = function()
			dogu.kesuAll(kami)
			dogu.kesuAll(kamiSen)
		end,
	}
end

-- 操作キャラの予兆（#634）: 逆に回る 2 本の筆の輪と、頭の上で回る、字の書かれた巻物の帯の輪
local function fudeNoYochou(dogu: Dogu, momo: Color3): Yochou
	local soto = KataKazari.wa(dogu, FUDE_JIN_HABA[1], KataKazari.E.OMOI, momo, FUDE_HIKARI, true)
	local uchi = KataKazari.wa(dogu, FUDE_JIN_HABA[2], KataKazari.E.KASURE, momo:Lerp(KAMI, 0.5), FUDE_HIKARI, true)
	local maki = KataKazari.wa(dogu, MAKI_HABA, KataKazari.E.KAMI, Color3.new(1, 1, 1), 0)
	for _, beam in maki.beams do
		beam.TextureMode = Enum.TextureMode.Static
		beam.TextureLength = MAKI_E_NAGASA
		beam.LightInfluence = 0.25
	end
	return {
		jin = function(t: number, base: CFrame, r: number, _moto: number, kosa: number)
			local toumei = dogu.toumeiOf(FUDE_JIN_TOUMEI, kosa)
			for index, wa in { soto, uchi } do
				local mawari = t * FUDE_JIN_MAWARU * (if index == 1 then 1 else -1.6)
				KataKazari.waWoOku(
					wa,
					base * CFrame.Angles(0, mawari, 0),
					if index == 1 then r else math.min(r, FUDE_JIN_UCHI)
				)
				KataKazari.waWoMiseru(wa, toumei)
			end
		end,
		kami = function(t: number, ichi: Vector3, hiraku: number?)
			if hiraku then
				-- 行き過ぎて戻る開き方
				local x = hiraku - 1
				local r = KAMI_HANKEI[1] + (MAKI_HANKEI - KAMI_HANKEI[1]) * (1 + 2.7 * x ^ 3 + 1.7 * x ^ 2)
				local katamuki = CFrame.Angles(MAKI_KATAMUKI * math.sin(t * 3), 0, MAKI_KATAMUKI * math.cos(t * 3))
				KataKazari.waWoOku(maki, CFrame.new(ichi) * katamuki * CFrame.Angles(0, -t * MAKI_MAWARU, 0), r)
			end
			KataKazari.waWoMiseru(maki, if hiraku then 0 else 1)
		end,
		jinKesu = function()
			soto.dai:Destroy()
			uchi.dai:Destroy()
		end,
		kamiKesu = function()
			maki.dai:Destroy()
		end,
	}
end

-- 乱舞（口寄せ・百兎走）の予兆。頭の上に開いた紙の輪と、足もとに判定の半径まで広がる陣
local function hyakuHajime(dogu: Dogu, bamen: Bamen)
	local def = bamen.def
	local hankei = bamen.hankei
	local yobi = bamen.timeline.Startup
	local momo = dogu.iroOf(def.Iro)
	local kazu = math.max(math.floor(def.Kazu), 1)
	local yochou = if def.Fude then fudeNoYochou(dogu, momo) else buhinNoYochou(dogu, momo, kazu, hankei)
	local kieta = false
	local kamiKieta = false
	-- 当たりで走らせる兎は、陣と紙を作ったフレームの次から、当たりの前までに先に作る（見えないまま。#317）
	local jotai = bamen.jotai
	local junbi: Junbi = { mure = {}, ousagi = nil, kai = 0 }
	junbiOf[jotai] = junbi
	jotai.koshin = function(t: number, root: BasePart, ashimoto: number)
		junbi.kai += 1
		if junbi.kai >= 2 and t < yobi and junbiOf[jotai] == junbi then
			usagiWoJunbi(dogu, junbi, kazu)
		end
		if kieta then
			return
		end
		local here = root.Position
		local ato = math.max(t - yobi, 0)
		local kosa = 1 - math.clamp(ato / def.Nokori, 0, 1)
		if kosa <= 0 then
			-- 群れが走り出したら、陣と紙は片付ける（部品を残さない）
			kieta = true
			yochou.jinKesu()
			return
		end
		-- 陣は予備動作の 6 割で判定の半径へ届き、当たりまでその大きさで回る
		local a = math.clamp(t / (yobi * 0.6), 0, 1)
		local hirogari = 1 - (1 - a) ^ 2
		local base = CFrame.new(here.X, ashimoto + UKI, here.Z)
		yochou.jin(t, base, math.max((hankei - 0.5) * hirogari, 0.2), kakudoOf(root), kosa)
		-- 頭の上の紙の輪（巻物を掲げた頃から開き、回る）。叩きつけた後は粒になって散る（hyakuAtari）
		if t >= yobi then
			if not kamiKieta then
				kamiKieta = true
				yochou.kamiKesu()
			end
		else
			yochou.kami(
				t,
				Vector3.new(here.X, ashimoto + (if def.Fude then MAKI_TAKASA else KAMI_TAKASA), here.Z),
				if t < KAMI_HAJIME then nil else math.clamp((t - KAMI_HAJIME) / KAMI_HIRAKU, 0, 1)
			)
		end
	end
	table.insert(jotai.kesu, function()
		if not kieta then
			kieta = true
			yochou.jinKesu()
		end
		if not kamiKieta then
			kamiKieta = true
			yochou.kamiKesu()
		end
		-- 当たりの前にやめた時は、先に作った兎を片付ける（当たりで受け取った兎は、当たりの見た目が片付ける）
		if junbiOf[jotai] == junbi then
			junbiOf[jotai] = nil
			for _, usagi in junbi.mure do
				usagiWoKesu(usagi)
			end
			local ousagi = junbi.ousagi
			if ousagi then
				usagiWoKesu(ousagi)
			end
		end
	end)
end

-- 乱舞の当たり。兎の群れが波の先に合わせて放射に走り、走り切る頃に大兎が於兎の後ろへ落ちる
local function hyakuAtari(dogu: Dogu, bamen: Bamen, _ban: number, _kazu: number)
	local def = bamen.def
	local hankei = bamen.hankei
	-- 兎の群れと大兎の落ちる秒は、判定の衝撃の輪（波）が外周へ着く秒（型の速さを掛ける前の Active。bamen.namiByo。#451）
	local active = math.max(bamen.namiByo, 0.1)
	local root = bamen.root
	local here = root.Position
	local ashimoto = bamen.ashimoto
	local muki = mukiOf(root)
	local moto = kakudoOf(root)
	local momo = dogu.iroOf(def.Iro)
	local shiro = dogu.iroOf(def.Iro2)
	local kazu = math.max(math.floor(def.Kazu), 1)
	-- 紙の輪が散る
	dogu.chirasu(Vector3.new(here.X, ashimoto + 6.6, here.Z), dogu.KIRAMEKI, KAMI, 24, 0.9, 16)
	-- 予備動作の間に先に作った兎を受け取り、足りない分だけここで作る（#317）
	local junbi = junbiOf[bamen.jotai]
	junbiOf[bamen.jotai] = nil
	local mure: { Usagi } = if junbi then junbi.mure else {}
	for index = #mure + 1, kazu do
		mure[index] = usagiWoTsukuru(dogu)
	end
	-- 群れの全部の部品の置き場所を、1 フレームに 1 回の BulkMoveTo で書く（#317）
	local mureParts: { BasePart } = {}
	local mureCframes: { CFrame } = {}
	dogu.tasu({
		hajime = os.clock(),
		nagasa = active + 0.05,
		koshin = function(t: number)
			-- 波の先 = 半径 × 経過 / namiByo。終わりの 15% で薄れて、判定の端で消える
			local susumi = math.clamp(t / active, 0, 1)
			local kyori = math.max((hankei - HYAKU_HANASAKI) * susumi, 1.2)
			local toumei = dogu.toumeiOf(0, (1 - susumi) / 0.15)
			for index, usagi in mure do
				local kakudo = moto + (index - 1) * math.pi * 2 / kazu
				local saki = Vector3.new(-math.sin(kakudo), 0, -math.cos(kakudo))
				-- 隣の兎と跳ねる拍子を半分ずらす（いつもどれかが頭の上に見える）
				local iso = math.pi * (susumi * HYAKU_HANE + (if index % 2 == 0 then 0.5 else 0))
				local nami = math.sin(iso)
				local takasa = HYAKU_SHITA + (HYAKU_UE - HYAKU_SHITA) * math.abs(nami)
				local noboru = math.cos(iso) * (if nami >= 0 then 0.7 else -0.7)
				local ichi = Vector3.new(here.X, ashimoto + takasa, here.Z) + saki * kyori
				usagiWoAtsumeru(
					usagi,
					CFrame.lookAt(ichi, ichi + saki + Vector3.new(0, noboru, 0)),
					HYAKU_OKISA,
					toumei,
					mureParts,
					mureCframes
				)
			end
			matometeOku(mureParts, mureCframes)
		end,
		kesu = function()
			for _, usagi in mure do
				usagiWoKesu(usagi)
			end
		end,
	})
	-- 大兎
	local ousagi = if junbi and junbi.ousagi then junbi.ousagi else usagiWoTsukuru(dogu)
	local okisa = OUSAGI_OKISA
	local tatsu = Vector3.new(here.X, ashimoto + 0.75 * okisa, here.Z) - muki * (def.Ushiro or OUSAGI_USHIRO)
	local ochiru = active - OUSAGI_OCHIRU
	local ochita = false
	dogu.tasu({
		hajime = os.clock(),
		nagasa = active + OUSAGI_NOKORU,
		koshin = function(t: number)
			if t < ochiru then
				usagiWoOku(ousagi, CFrame.new(tatsu), okisa, 1)
				return
			end
			local ato = t - active
			local takasa = 0
			local toumei = 0
			if ato < 0 then
				-- 速くなりながら落ちる
				local u = (t - ochiru) / OUSAGI_OCHIRU
				takasa = 14 * (1 - u * u)
				toumei = 0.6 * (1 - u)
			else
				if not ochita then
					ochita = true
					if not def.ShimeBetsu then
						dogu.chirasu(tatsu + Vector3.new(0, -0.5, 0), dogu.KEMURI, shiro, 22, 3.4, 18)
						dogu.chirasu(tatsu + Vector3.new(0, 2.5, 0), dogu.KIRAMEKI, momo, 26, 1.1, 24)
					end
				end
				-- 着地で小さく弾み、後半で薄れる
				takasa = 0.9 * math.abs(math.sin(ato * 9)) * math.max(1 - ato / 0.5, 0)
				toumei = math.clamp((ato - 0.35) / (OUSAGI_NOKORU - 0.35), 0, 1)
			end
			local ichi = tatsu + Vector3.new(0, takasa, 0)
			local cframe = CFrame.lookAt(ichi, ichi + muki)
			if def.ShimeBetsu and ato >= 0 then
				-- 着地の重さ: 前へつんのめって沈み、すぐ起き上がる
				local shizumi = math.max(1 - ato / OUSAGI_SHIZUMU_BYO, 0) ^ 2
				cframe *= CFrame.new(0, -OUSAGI_SHIZUMU * shizumi, 0) * CFrame.Angles(-OUSAGI_NOMERI * shizumi, 0, 0)
			end
			usagiWoOku(ousagi, cframe, okisa, toumei)
		end,
		kesu = function()
			usagiWoKesu(ousagi)
		end,
	})
	dogu.shime(def, here, hankei)
end

local egakite: { [string]: KataEgakuDogu.Egakite } = {
	OtoHarai = { atari = haraiAtari },
	OtoKaeshi = { atari = kaeshiAtari },
	OtoKorogashi = { atari = korogashiAtari },
	OtoHaneUsagi = { hajime = haneUsagiHajime, atari = haneUsagiAtari },
	OtoUsagi = { hajime = hyakuHajime, atari = hyakuAtari },
}

return egakite
