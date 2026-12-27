--!strict
-- 遠くに見える敵の大軍（#675）の表と計算。見た目だけで、敵の本当の隊ではない。Roblox の API は使わない。描くのは
-- TaigunController（この画面にだけ）、形と色と数の上限は Config.luau の Taigun 節。
--
-- - 列の表は hyo にステージ ID ごとに書く。段が進むたびに列を足し、大軍が寄せて来るように見せる
-- - 行 1 つが列 1 つ。x・z は区画の床の真ん中から（配置の拠点と同じ向き）、高さは描く時に地形へ下ろした線で決める
-- - dan はその列が出る段、owari は消える段（省くと、最後まで）。段の並び（Dankai.luau）に無い dan の列は出さず、検査でも
--   落とさない（段より先に書ける）
-- - 近寄ると本当の隊でないと分かるので、体が列の正面へ Config.Taigun.Chikai より近い間は出さない（みえるか）

local Config = require("./Config")
local Dankai = require("./Dankai")

local Taigun = {}

export type Retsu = {
	id: string,
	dan: string,
	owari: string?,
	x: number,
	z: number,
	-- 列の横の幅（スタッド）
	haba: number,
	-- 1 人ずつ描く兵の数。残りの人は群れの帯で見せる
	ninzu: number,
	-- Config.Taigun.Shurui の名前（帯・旗・松明・土煙の数）
	shurui: string,
	-- 列の正面の向き（度。0 が南 +z、90 が東 +x）。省くと 0
	muki: number?,
}

-- 列の中の部品 1 つ。yoko は列の横（正面から見て左右）、mae は正面の側へのずれ、shita・ue は地面からの下の端と上の端、
-- haba・oku は横と奥行き
export type Katachi = {
	kata: "Mure" | "Hei" | "Yari" | "Sao" | "Nuno" | "Taimatsu" | "Tsuchikemuri",
	yoko: number,
	mae: number,
	shita: number,
	ue: number,
	haba: number,
	oku: number,
	-- 揺れのずれと色の選び（0〜1）
	zure: number,
}

local hyo: { [string]: { Retsu } } = {
	-- 甲賀2。谷は x -230・0・230 の 3 本。罠の後は谷の奥、合流と船待ちの前半は 1 列目の陣の向こうの谷の口、船待ちの終わりは
	-- 1 列目の陣と西の尾根の上（東の尾根は夕陽の真下で、上に立たせると日を隠すので置かない）。西と東の谷は、橋向こうの陣から
	-- z 100 が尾根に隠れるので、見える z 168 へ寄せてある
	Koga2 = {
		{
			id = "OkuNishi",
			dan = "Kyushutsu",
			owari = "Funamachi3",
			x = -230,
			z = -330,
			haba = 70,
			ninzu = 8,
			shurui = "Oku",
		},
		{
			id = "OkuNaka",
			dan = "Kyushutsu",
			owari = "Funamachi3",
			x = 0,
			z = -330,
			haba = 70,
			ninzu = 8,
			shurui = "Oku",
		},
		{
			id = "OkuHigashi",
			dan = "Kyushutsu",
			owari = "Funamachi3",
			x = 230,
			z = -330,
			haba = 70,
			ninzu = 8,
			shurui = "Oku",
		},
		{
			id = "KuchiNishi",
			dan = "Goryu",
			owari = "Funamachi3",
			x = -262,
			z = 168,
			haba = 56,
			ninzu = 8,
			shurui = "Jin",
		},
		{ id = "KuchiNaka", dan = "Goryu", x = 0, z = 100, haba = 76, ninzu = 8, shurui = "Jin" },
		{
			id = "KuchiHigashi",
			dan = "Goryu",
			owari = "Funamachi3",
			x = 262,
			z = 168,
			haba = 56,
			ninzu = 8,
			shurui = "Jin",
		},
		{ id = "JinNishi", dan = "Funamachi3", x = -240, z = 232, haba = 70, ninzu = 9, shurui = "Jin" },
		{ id = "JinNaka", dan = "Funamachi3", x = 0, z = 232, haba = 80, ninzu = 10, shurui = "Jin" },
		{ id = "JinHigashi", dan = "Funamachi3", x = 240, z = 232, haba = 70, ninzu = 9, shurui = "Jin" },
		{ id = "OneNishi", dan = "Funamachi3", x = -104, z = 246, haba = 42, ninzu = 8, shurui = "One" },
	},
}

-- 種類 retsu.shurui で、列の部品の数
function Taigun.buhinOf(retsu: Retsu): number
	local shurui = Config.Taigun.Shurui[retsu.shurui]
	return shurui.Mure
		+ retsu.ninzu
		+ math.floor(retsu.ninzu * shurui.Yari)
		+ shurui.Hata * 2
		+ shurui.Taimatsu
		+ (if shurui.Tsuchikemuri then 1 else 0)
end

-- ステージの列の表。書いていなければ nil
function Taigun.of(stageId: unknown): { Retsu }?
	return if type(stageId) == "string" then hyo[stageId] else nil
end

-- ステージの段の ID から並びの番号を引く表（Dankai.luau の順。1 から）
function Taigun.danBangoOf(stageId: string): { [string]: number }
	local dankai = Dankai.get(stageId)
	local bango = {}
	for index, dan in if dankai then dankai.dan else {} do
		bango[dan.id] = index
	end
	return bango
end

-- 段の番号 ima のときに出す列。後の段の列を先に、部品の合計が jogen を超えない分だけ並べる。bango は Taigun.danBangoOf、
-- mieru はその列を今出してよいか（近すぎないか）
function Taigun.erabu(
	retsuList: { Retsu },
	bango: { [string]: number },
	ima: number,
	jogen: number,
	mieru: (Retsu) -> boolean
): { Retsu }
	local deru = {}
	for index, retsu in retsuList do
		local hajime = bango[retsu.dan]
		local owari = if retsu.owari then bango[retsu.owari] else nil
		if hajime and ima >= hajime and not (owari and ima >= owari) and mieru(retsu) then
			table.insert(deru, { retsu = retsu, hajime = hajime, index = index })
		end
	end
	table.sort(deru, function(a, b)
		if a.hajime ~= b.hajime then
			return a.hajime > b.hajime
		end
		return a.index < b.index
	end)
	local result, gokei = {}, 0
	for _, item in deru do
		local kazu = Taigun.buhinOf(item.retsu)
		if gokei + kazu <= jogen then
			gokei += kazu
			table.insert(result, item.retsu)
		end
	end
	return result
end

-- 列の中の、横 yoko・正面の側 mae の所の、区画の床の真ん中からの x と z
function Taigun.ichiOf(retsu: Retsu, yoko: number, mae: number): (number, number)
	local muki = math.rad(retsu.muki or 0)
	local s, c = math.sin(muki), math.cos(muki)
	return retsu.x + yoko * c + mae * s, retsu.z - yoko * s + mae * c
end

-- 体の場所 x・z（区画の床の真ん中から）から見て、列を出してよいか。列の正面の側へ Chikai 以上離れ、Tooi 以内のとき。
-- 境で点いたり消えたりしないよう、出ていない列（deteiru が false）は Yoyu だけ余分に離れてから出す
function Taigun.mieruKa(retsu: Retsu, x: number, z: number, deteiru: boolean): boolean
	local muki = math.rad(retsu.muki or 0)
	local dx, dz = x - retsu.x, z - retsu.z
	local mae = dx * math.sin(muki) + dz * math.cos(muki)
	local c = Config.Taigun
	return mae >= c.Chikai + (if deteiru then 0 else c.Yoyu) and dx * dx + dz * dz <= c.Tooi * c.Tooi
end

-- 列の部品の並び。同じ列はいつも同じ形になる（散らしは列の ID から決める）
function Taigun.katachiOf(retsu: Retsu): { Katachi }
	local c = Config.Taigun
	local shurui = c.Shurui[retsu.shurui]
	local tane = 7
	for index = 1, #retsu.id do
		tane = (tane * 31 + string.byte(retsu.id, index)) % 2147483647
	end
	local function chirashi(): number
		tane = (tane * 16807 + 11) % 2147483647
		return tane / 2147483647
	end
	-- 幅を kazu 等分した index 番目の真ん中から、区切りの幅の割合 yure だけ散らした横の位置
	local function yokoOf(index: number, kazu: number, yure: number): number
		return retsu.haba * ((index - 0.5 + (chirashi() - 0.5) * yure) / kazu - 0.5)
	end
	local list: { Katachi } = {}
	local futosa = shurui.Futosa
	local function tasu(kata: any, yoko: number, mae: number, shita: number, ue: number, haba: number, oku: number)
		table.insert(list, {
			kata = kata,
			yoko = yoko,
			mae = mae,
			shita = shita,
			ue = ue,
			haba = haba,
			oku = oku,
			zure = chirashi(),
		})
	end

	for index = 1, shurui.Mure do
		local ue = c.Mure.Takasa * (0.94 + 0.12 * chirashi())
		tasu("Mure", yokoOf(index, shurui.Mure, 0), -c.Mure.Oku, -1, ue, retsu.haba / shurui.Mure + 0.5, c.Mure.Oku)
	end
	local yari = math.floor(retsu.ninzu * shurui.Yari)
	for index = 1, retsu.ninzu do
		local yoko, mae = yokoOf(index, retsu.ninzu, 0.8), (chirashi() - 0.5) * 6
		local ue = c.Hei.Takasa * (0.92 + 0.16 * chirashi())
		tasu("Hei", yoko, mae, 0, ue, c.Hei.Haba * futosa, c.Hei.Haba * 0.8 * futosa)
		if index <= yari then
			-- 槍は、列の端から端へ散らして持たせる
			local mochi = yokoOf(index, yari, 0.7)
			tasu("Yari", mochi, mae, 1, c.Yari.Takasa * (0.9 + 0.1 * chirashi()), c.Yari.Haba, c.Yari.Haba)
		end
	end
	for index = 1, shurui.Hata do
		local yoko, mae = yokoOf(index, shurui.Hata, 0.6), -7 * chirashi()
		local ue = c.Hata.Takasa * (0.88 + 0.12 * chirashi())
		tasu("Sao", yoko, mae, 0, ue, c.Hata.Sao, c.Hata.Sao)
		tasu("Nuno", yoko, mae, ue - c.Hata.NunoTakasa * futosa, ue, c.Hata.NunoHaba * futosa, 0.15)
	end
	for index = 1, shurui.Taimatsu do
		local ue = c.Taimatsu.Takasa
		tasu(
			"Taimatsu",
			yokoOf(index, shurui.Taimatsu, 0.7),
			3,
			ue - c.Taimatsu.Nagasa,
			ue,
			c.Taimatsu.Haba,
			c.Taimatsu.Haba
		)
	end
	if shurui.Tsuchikemuri then
		tasu("Tsuchikemuri", 0, -4, 0, 1, retsu.haba, 4)
	end
	return list
end

-- 表の書き間違い。無ければ空。段の並びに無い dan は、段が後から足されることがあるので数えない
function Taigun.check(): { string }
	local problems = {}
	local c = Config.Taigun
	for stageId, retsuList in hyo do
		local mita: { [string]: boolean } = {}
		local tsukaeru = {}
		for _, retsu in retsuList do
			local na = `{stageId} の大軍の列 {retsu.id}`
			if mita[retsu.id] then
				table.insert(problems, `{na} の ID が重なっている`)
			end
			mita[retsu.id] = true
			if not c.Shurui[retsu.shurui] then
				table.insert(problems, `{na} の種類 {retsu.shurui} が Config.Taigun.Shurui に無い`)
				continue
			end
			table.insert(tsukaeru, retsu)
			if retsu.haba <= 0 or retsu.ninzu < 1 or retsu.ninzu % 1 ~= 0 then
				table.insert(problems, `{na} の幅は 0 より大きく、人数は 1 以上の整数にする`)
			elseif Taigun.buhinOf(retsu) > c.RetsuJogen then
				table.insert(problems, `{na} の部品 {Taigun.buhinOf(retsu)} が上限 {c.RetsuJogen} を超える`)
			end
		end
		local function itsumo(): boolean
			return true
		end
		local bango = Taigun.danBangoOf(stageId)
		for danId, ima in bango do
			local zenbu = #Taigun.erabu(tsukaeru, bango, ima, math.huge, itsumo)
			if #Taigun.erabu(tsukaeru, bango, ima, c.GokeiJogen, itsumo) < zenbu then
				table.insert(
					problems,
					`{stageId} の段 {danId} の大軍の部品の合計が上限 {c.GokeiJogen} を超える`
				)
			end
		end
	end
	return problems
end

return Taigun
