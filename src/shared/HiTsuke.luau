--!strict
-- 火をつける所（#702）。段の条件 HiTsuke（Dankai.luau）で使う、ステージごとの表を持つ。建物のそばの篝火を操作キャラが攻撃して
-- 倒すと、そこに火がつき、周りの敵がまとめて焼ける。Roblox の API は使わない。数値は Config.luau の HiTsuke 節、動かすのは
-- HiTsukeService
--
-- 決まり
-- - 篝火は出撃の時から立つ。倒せるのは、その所を条件に書いた段の番の間だけ（Dankai.hiBanKa）。番の前と後は攻撃を素通りさせる
-- - 倒すのは操作キャラのふつうの攻撃の当たり（壊せる物の口 KowasemonoService）。1 回当たれば倒れる。1 人が 1 回当てれば、
--   出撃メンバー全員の分が済む。敵も味方の隊も篝火を狙わない
-- - ついた火は、その出撃の間ずっと消えない（決着の後も）。敵は消しに来ない
-- - 火がついた時に 1 度だけ、焼ける範囲（yake）の中の敵の軍を、秘計の大火計と同じ計算と見た目で焼く
--   （DaikakeiService.yaku）。秘計の枚は使わない。操作キャラと味方は焼けない
-- - 建物が燃え上がる見た目は、燃える城の表（ShiroEnjo.luau）の行の欄 hiTsuke に、ここの ID を書いて付ける
--
-- 書き方（段の側は、条件に { shurui = "HiTsuke", hiList = { "Yagura", "Kura" } } と書く。kazu を書けばその数で済む）
--   definitions.<ステージ ID> = {
--     { id = "Yagura", name = "物見櫓", x = -160, z = 60, yake = { sizeX = 50, sizeZ = 40 } },
--     { id = "Kura", name = "蔵", x = 40, z = 160, yake = { x = 40, z = 140, sizeX = 60, sizeZ = 60 } },
--   }

local OkimonoMitame = require("./OkimonoMitame")

-- 焼ける範囲（区画の向きに沿った四角。x・z は真ん中で、区画の中心から。省くと篝火の所。大きさはスタッド）
export type Yake = { x: number?, z: number?, sizeX: number, sizeZ: number }

export type Teigi = {
	-- 目標の光とミニマップの丸が拠点・将と同じ並びで引くので、同じステージの拠点・将の ID と重ねない
	id: string,
	-- 窓口で読む名前（画面には出さない）
	name: string,
	-- 篝火を置く所（区画の中心から。x は東、z は南が +）
	x: number,
	z: number,
	yake: Yake,
	-- 篝火の見た目の種類（形の表 OkimonoMitame.luau の行。立っている姿 TATSU と倒れた姿 TAORETA のある種類）。省くと KITEI
	mitame: string?,
}

local HiTsuke = {}

-- 篝火を置くフォルダ（workspace の下）と、目標の光・ミニマップ・燃える城が読む表（ReplicatedStorage の下）の名前。どちらも
-- HiTsukeService が起動の時に作る。表は火をつける所ごとの Configuration（名前が ID）で、Attribute の Position（Vector2）・
-- Bottom（地面の高さ）・Tsuita（火がついたか）を持つ
HiTsuke.FOLDER = "HiTsuke"
HiTsuke.TSUITA_ATTRIBUTE = "Tsuita"
-- 篝火の見た目の種類を省いた時の種類と、立っている・倒れた状態（罠の置物と同じ形の表の状態の名前。OkimonoMitame）
HiTsuke.KITEI = "Kagari"
HiTsuke.TATSU = "Kakatte"
HiTsuke.TAORETA = "Hazure"

local definitions: { [string]: { Teigi } } = {
	Koga3 = {
		{
			id = "HiNishi",
			name = "西の物見櫓",
			x = -164,
			z = 79,
			yake = { x = -162, z = 81, sizeX = 60, sizeZ = 60 },
			mitame = "KagariWara",
		},
		{
			id = "HiNaka",
			name = "二重櫓",
			x = 37,
			z = 184,
			yake = { x = 37, z = 186, sizeX = 60, sizeZ = 60 },
			mitame = "KagariWara",
		},
		{
			id = "HiHigashi",
			name = "東の長屋",
			x = 292,
			z = 100,
			yake = { x = 292, z = 102, sizeX = 60, sizeZ = 60 },
			mitame = "KagariWara",
		},
	},
}

HiTsuke.definitions = definitions

-- ステージ stageId の火をつける所（表の順）。表の無いステージは空
function HiTsuke.listOf(stageId: string): { Teigi }
	return definitions[stageId] or {}
end

function HiTsuke.get(stageId: string, id: string): Teigi?
	for _, teigi in HiTsuke.listOf(stageId) do
		if teigi.id == id then
			return teigi
		end
	end
	return nil
end

function HiTsuke.mitameOf(teigi: Teigi): string
	return teigi.mitame or HiTsuke.KITEI
end

-- 焼ける範囲の真ん中（区画の中心から）と大きさ
function HiTsuke.yakeOf(teigi: Teigi): { x: number, z: number, sizeX: number, sizeZ: number }
	local yake = teigi.yake
	return { x = yake.x or teigi.x, z = yake.z or teigi.z, sizeX = yake.sizeX, sizeZ = yake.sizeZ }
end

-- ステージ stageId の表の誤りを、日本語の文で返す（無ければ空。Dankai.check が呼ぶ）。tsukau は段の条件に書いた ID、
-- kasanaruKa は同じステージの拠点か将の ID か
function HiTsuke.check(stageId: string, tsukau: { [string]: boolean }, kasanaruKa: (id: string) -> boolean): { string }
	local problems: { string } = {}
	local ids: { [string]: boolean } = {}
	for _, teigi in HiTsuke.listOf(stageId) do
		local na = `{stageId} の火をつける所 {teigi.id}`
		if ids[teigi.id] then
			table.insert(problems, `{na} が2つある`)
		end
		ids[teigi.id] = true
		-- 対象の並び（Dankai.taishoText）は「,」でつなぐ
		if teigi.id == "" or string.find(teigi.id, ",", 1, true) then
			table.insert(problems, `{na} の ID が空か、「,」がある`)
		end
		if teigi.name == "" then
			table.insert(problems, `{na} の名前が無い`)
		end
		if kasanaruKa(teigi.id) then
			table.insert(problems, `{na} の ID が、拠点か将の ID と重なっている`)
		end
		if not tsukau[teigi.id] then
			table.insert(problems, `{na} を条件に書いた段が無い（倒せる番が来ない）`)
		end
		if not (teigi.yake.sizeX > 0) or not (teigi.yake.sizeZ > 0) then
			table.insert(problems, `{na} の焼ける範囲の大きさは 0 より大きくする`)
		end
		local mitame = OkimonoMitame.get(HiTsuke.mitameOf(teigi))
		if not mitame or not mitame.sugata[HiTsuke.TATSU] or not mitame.sugata[HiTsuke.TAORETA] then
			table.insert(
				problems,
				`{na} の見た目 {HiTsuke.mitameOf(teigi)} に、立っている姿と倒れた姿が無い`
			)
		end
	end
	return problems
end

return HiTsuke
