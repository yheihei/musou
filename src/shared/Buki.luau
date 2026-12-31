--!strict
-- 武器のモデルの名前と組み立ての決まり。モデルは assets/weapons にあり、Rojo が ReplicatedStorage.Weapons に置く。
-- Roblox の API は使わない。
--
-- - モデルは Part を組んだ仮のもの。M2 で本番の見た目に差し替える
-- - 見た目専用で、当たらず重さも持たない。攻撃判定はスクリプトと Config.luau が持つ
-- - どのモデルも、握りの部品 Handle と、その中の Attachment の Grip を持つ。Grip の前（-Z）が刃先、上（+Y）が峰
--   （手裏剣は前が先端の1つで、上と前で張る面に刃が並ぶ）
-- - Handle 以外の部品は Weld で Handle に溶接してある
-- - モデルの PrimaryPart は Handle にしてあるが、Rojo のライブ同期では入らないことがある。使う側は Handle を名前で引く
-- - 牛刀は全長 8.7 スタッドの幅広の鍛造の刃で、峰を柄の軸に合わせ、刃の側へ張り出す（金鬼は伝説の鍛冶職人。#141）
-- - 骨の体で武器を握る向きは boneNigiri（刀と牛刀）。骨の体の右手の骨は、+Y が指の向き、(-X, 0, -Z) の向きが親指の向き
--   （型紙の骨で、T 字の姿の親指の向きが体の前）。切っ先を親指の向きと指の向きの間へ taoshi 度だけ倒して握らせる。
--   親指の向きそのものだと、クリップの払いの間に手が腕の軸の周りに回るので切っ先が速く回りすぎ、指の向きそのものだと、腕を
--   下げた待機で刃が床へ刺さる。払いの向きは刃（指の側）が先に立つ（GLB の 5 本の斬りで、刃の側の向きと払う向きの
--   余弦 0.91〜0.99）。切っ先を肘へ向けると前腕に刺さるので、刀と牛刀の握りは手裏剣の握りと分ける（2026-11-01。#141）

local Buki = {}

-- モデルを置く ReplicatedStorage のフォルダ
Buki.FOLDER = "Weapons"
Buki.HANDLE = "Handle"
Buki.GRIP = "Grip"

-- 武器のモデルの ID。NINJAMCP の武器の英名にする（酉花の毒の手裏剣と、下忍の忍者刀と、刃のクナイは NINJAMCP に無いので、ここで決めた名前）
Buki.ids = {
	"Shuriken",
	"DokuShuriken",
	"Oodenta",
	"Gyuto",
	"Ninjato",
	"Kunai",
	"Kama",
	"Fundo",
	"Club",
	"KohakuKatana",
	"Sensu",
	"Aikuchi",
	"Kagizume",
	"Dango",
	"Makimono",
	"Gofu",
	"OiIto",
	"Teppo",
	"Kenju",
	"Shamisen",
	"Bachi",
	"NagisaMakimono",
	"Fude",
	"Kizuchi",
	"Kogatana",
	"Efude",
}

-- 下忍の体が持つ武器のモデルの ID（#142）。軍とクランによらず同じ。試験の上忍と首領も持つ（#143）。武器種（bukishuOf）は無い
Buki.GENIN = "Ninjato"

-- 左手で持つ武器の名前（モデルの名前。Appearance.attachBuki）と、カルマの鎖（Beam）の名前と両端の Attachment の名前（#108）
Buki.HIDARI = "BukiHidari"
Buki.KUSARI = "Kusari"
Buki.KUSARI_MOTO = "KusariMoto"
Buki.KUSARI_SAKI = "KusariSaki"

-- 刃が右手に持つモデルの ID（#141 の PM判断 2026-11-02 16:12）。見た目だけで、武器種と技は手裏剣のまま（武器種は無い）
Buki.KUNAI = "Kunai"

-- 武器の画面に出す名前
Buki.names = {
	-- 伊賀3 の甲賀の敵将の持ち物（#285）。部品で組んだ見た目だけのモデルで、武器種は無い（Characters.luau の teBuki）。
	-- 於兎の巻物（巻いた紙に軸と赤い紐、垂れる紙）、宇迦の護符（3 枚の札と朱の火）、おえんの笈と糸（手から下げる木の箱と光る糸）
	Makimono = "巻物",
	Gofu = "護符",
	OiIto = "笈と糸",
	-- 鉄砲の組の下忍の個体の持ち物（#403。火縄銃）。木の台・鉄の筒・真鍮のからくりの 3 つの部品で組んだ仮の見た目だけのモデルで、
	-- 握りから筒の先まで 2.1、台尻まで 0.5（全長 2.6。下忍の腕が短いので、左手が台と筒の口に届く長さ）。武器種は無い。組の姿の間だけ端末が右手に持たせる（HeiKumi.luau の BUKI）
	Teppo = "鉄砲",
	Shuriken = "手裏剣",
	-- 酉花の手裏剣。NINJAMCP の武器は手裏剣で、毒は奥義の名前で言うので、武器の名前は手裏剣のまま
	DokuShuriken = "手裏剣",
	Oodenta = "大典太",
	Gyuto = "牛刀",
	Ninjato = "忍者刀",
	Kunai = "クナイ",
	-- カルマの鎖鎌（NINJAMCP の Chain Sickle）。左手の鎌と右手の分銅を鎖でつなぐ（#108・#143）
	Kama = "鎖鎌",
	Fundo = "分銅",
	-- アトザとアウンの棍棒（NINJAMCP の Club）。公式の絵のとおり、とげの付いた太い棒で、柄の端に輪がある（#108）
	Club = "棍棒",
	-- 狐白の刀の試作（#193 の PM判断 2026-11-16）。下忍の忍者刀と同じ柄・握り・刃（長さ 1.85）に、公式の絵の鍔・金のはばき・
	-- 金の柄頭を足した見た目だけのモデル。まだどのキャラクターも持たず、武器種（bukishuOf）も無い
	KohakuKatana = "刀",
	-- 結の扇子（#208 の本人の依頼 2026-11-29「扇子をつかって花吹雪で攻撃する感じ」）。要から 7 本の骨を 120 度に開き、桜色と白の
	-- 紙を交互に張った見た目だけのモデル。右手に持たせるのは付いてくる人物の結だけ（Characters.luau の teBuki）で、武器種は無い
	Sensu = "扇子",
	-- 令の匕首（NINJAMCP の Dagger。#210 の本人の試遊 2026-11-29「何やってるか明確になるようにモーションと武器再検討して」）。
	-- 鍔の無い短刀で、黒の柄に金の縁と頭・紫の紐、明るい刃（長さ 1.5。見て分かるよう実物より大きめ）の見た目だけのモデル。
	-- 右手に逆手で持たせるのは付いてくる人物の令だけ（Characters.luau の teBuki）で、武器種は無い
	Aikuchi = "匕首",
	-- 紫苑の鉤爪（NINJAMCP の Iron Claw。#209 の本人の依頼 2026-11-29「シオンの武器は爪にして」）。手の甲に載せる黒鉄の板に紫の紐、
	-- 指の先へ伸びて先が下へ曲がる 3 本の爪（板の先から約 1.4）の見た目だけのモデル。同じモデルを両手に付けるのは付いてくる人物の
	-- 紫苑だけ（Characters.luau の teBuki と hidariBuki）で、武器種は無い
	Kagizume = "鉤爪",
	-- 餡音の団子の串（NINJAMCP の Dango。#207 の PM判断 2026-11-29 17:15「素手に見え、突き・払いが読めない」）。竹の串に、公式の絵と
	-- 同じ並びで手の側から緑・白・桃の団子 3 つ（1 つの太さ 0.62。握りから串の先まで 2.8。見て分かるよう実物より大きめ）の
	-- 見た目だけのモデル。右手に持たせるのは付いてくる人物の餡音だけ（Characters.luau の teBuki）で、武器種は無い
	Dango = "団子",
	-- 伊賀4 の雑賀の敵将の持ち物（#408・#463。本人 2026-12-10「武器とかもMeshy直接でいけたらおねがい」）。どれも Meshy の
	-- メッシュの見た目（下の mitame）で、部品のモデルは作れなかった時の握りと胴だけ。武器種は無い（Characters.luau の teBuki・hidariBuki）。
	-- 孫市の回転式の拳銃（両手に 1 丁ずつ）、弁天の三味線（左手で棹を持つ）と撥（右手）、凪紗の巻物（赤い筒に白い札。於兎の巻物とは
	-- 別の見た目で、持ち方は同じ）、イチヤの筆（白い穂に赤い墨）、瀬織の木槌
	Kenju = "拳銃",
	Shamisen = "三味線",
	Bachi = "撥",
	NagisaMakimono = "巻物",
	Fude = "筆",
	Kizuchi = "木槌",
	-- ゴコウの小刀（#589）。公式の絵の、反った刃に黒い柄の小刀を両手に 1 本ずつ。Meshy のメッシュの見た目（下の mitame）で、
	-- 武器種は無い（Characters.luau の teBuki・hidariBuki）。公式の設定に武器の名前は無いので、ここで決めた名前
	Kogatana = "小刀",
	-- ネムの絵筆（#598）。公式の絵の、虹色の穂に赤い軸の筆。Meshy のメッシュの見た目（下の mitame）。武器種は Efude（#600）
	Efude = "絵筆",
} :: { [string]: string }

-- 刃の軌跡（端末が振りの間だけ引く Trail。UgokiController）の両端にする、武器の Handle の子の Attachment の名前（刃の根元と切っ先）。
-- 後ろに同じ文字を付けた組（KisekiMoto1 と KisekiSaki1 など）も 1 本ずつ引く（鉤爪の爪ごとの線、団子の串の突きの帯）
Buki.KISEKI_MOTO = "KisekiMoto"
Buki.KISEKI_SAKI = "KisekiSaki"

-- 見た目を Meshy のメッシュに差し替える武器（#210。本人 2026-11-29「小物も fal の Meshy でやってもいい」）。
-- サーバーの BukiMitameService が起動時に、ReplicatedStorage.Weapons のモデルへ AssetService:CreateMeshPartAsync で作った
-- MeshPart（名前は MITAME）を Handle に溶接し、Handle のほかの部品を外す（握りと軌跡の Attachment は Handle のまま）。
-- メッシュを作れなかったら部品のモデルのまま。メッシュは Handle より細いので、Handle は透明にして中に収まる大きさへ縮める。
-- - mesh・texture: 上げた Model（匕首は assetId 136275283671265）を Studio に入れて読んだ MeshId・TextureID
-- - bairitsu: メッシュの大きさに掛ける倍率（縦横で変えるとゆがむので全部の軸に同じ値）
-- - mae・ue: メッシュの座標での、柄から切っ先への向きと峰の向き（単位ベクトル。直交）。Handle の -Z と +Y に合わせる
-- - nigiri: メッシュの座標での握りの中心（倍率を掛ける前）。Handle の中心に合わせる
-- 匕首の値は、メッシュの頂点を読んで決めた（2026-11-29 の Studio。全長 2.41 の斜めの刃で、柄は 0.82、切っ先は +X +Y の角、
-- 紐は峰の逆の側へ垂れる。0.955 倍で全長 2.3、切っ先は Handle の -Z 1.91）
Buki.MITAME = "Mitame"
Buki.MITAME_HANDLE = 0.08

export type Mitame = {
	mesh: string,
	texture: string,
	bairitsu: number,
	mae: vector,
	ue: vector,
	nigiri: vector,
}

Buki.mitame = {
	Aikuchi = {
		mesh = "rbxassetid://123217258541313",
		texture = "rbxassetid://122648669917472",
		bairitsu = 0.955,
		mae = vector.create(0.77871, 0.62738, 0),
		ue = vector.create(-0.62738, 0.77871, 0),
		nigiri = vector.create(-0.5944, -0.4474, 0),
	},
	-- 伊賀4 の雑賀の敵将の持ち物（#408）。本人の Meshy（2026-12-10）で公式原画の切り抜きから画像 → 3D → 3K のリメッシュ（三味線は 10K）、
	-- Open Cloud で Model として上げて（拳銃 75137222131178・三味線 115033348383570・撥 133432849139107・巻物 120158150143340・
	-- 筆 115128003600124・木槌 97048734301941）、中の MeshPart の MeshId と SurfaceAppearance の ColorMap を texture にした。
	-- mae・ue・nigiri は Studio で EditableMesh の頂点を読んで決めた（主成分の軸と、軸に沿った太さで柄と先を見分け、柄の頂点の重心を握り）。
	-- 拳銃は銃口が +X・上が +Y、三味線は棹から胴へ・皮の面が ue、撥は柄から広い刃へ・面が Z、巻物は筒の軸、筆は軸から穂へ、
	-- 木槌は柄から頭へ・頭の筒の軸が ue。倍率は手の大きさから決めた見込み（握りから先まで 拳銃 0.98・三味線 1.56・撥 0.78・
	-- 巻物 0.57・筆 1.00・木槌 0.85）。
	-- 筆は大筆（#485。本人 2026-12-10「イチヤは筆をもっと大きくして」）: 倍率 0.55 → 1.2（2.2 倍）。握りは軸の尻へ寄せ
	-- （model.glb の主軸で、穂先から 2.21・尻まで 0.39）、握りから穂先まで 2.66、手の後ろへ出る尻は 0.47（前の 0.43 とほぼ同じ）
	Kenju = {
		mesh = "rbxassetid://126503760449885",
		texture = "rbxassetid://133271136160025",
		bairitsu = 0.65,
		mae = vector.create(1.00000, 0.00000, 0.00000),
		ue = vector.create(0.00000, 1.00000, 0.00000),
		nigiri = vector.create(-0.55, -0.27, 0.0),
	},
	Shamisen = {
		mesh = "rbxassetid://88709808626062",
		texture = "rbxassetid://77991402204598",
		bairitsu = 1.1,
		mae = vector.create(0.02200, -0.56491, -0.82486),
		ue = vector.create(-0.01000, 0.82490, -0.56520),
		nigiri = vector.create(0.0, 0.242, 0.16),
	},
	Bachi = {
		mesh = "rbxassetid://94617199981758",
		texture = "rbxassetid://105155588813669",
		bairitsu = 0.45,
		mae = vector.create(0.54590, -0.83785, 0.00000),
		ue = vector.create(0.83785, 0.54590, 0.00000),
		nigiri = vector.create(-0.642, 0.76, 0.001),
	},
	NagisaMakimono = {
		mesh = "rbxassetid://116263436669911",
		texture = "rbxassetid://90862172196332",
		bairitsu = 0.6,
		mae = vector.create(1.00000, 0.00000, 0.00000),
		ue = vector.create(0.00000, 1.00000, 0.00000),
		nigiri = vector.create(0.0, 0.0, 0.0),
	},
	Fude = {
		mesh = "rbxassetid://91434861790783",
		texture = "rbxassetid://118006756697253",
		bairitsu = 1.2,
		mae = vector.create(0.69702, -0.71702, -0.00600),
		ue = vector.create(0.00418, -0.00430, 0.99998),
		nigiri = vector.create(-0.612, 0.644, 0.001),
	},
	Kizuchi = {
		mesh = "rbxassetid://113066889482063",
		texture = "rbxassetid://117281819301373",
		bairitsu = 0.6,
		mae = vector.create(-0.25592, 0.96670, -0.00100),
		ue = vector.create(0.96670, 0.25592, -0.00000),
		nigiri = vector.create(0.239, -0.756, 0.001),
	},
	-- ゴコウの小刀（#589。2026-12-23 に Meshy で作り、Open Cloud の Model 110519398388336 として上げた）。全長 1.90 の縦の刃で、
	-- 柄は下の 0.62、反りの内（-X）が峰。握りから切っ先まで 1.51（匕首と同じ長さ）
	Kogatana = {
		mesh = "rbxassetid://103505890622801",
		texture = "rbxassetid://75906507240745",
		bairitsu = 0.95,
		mae = vector.create(0, 1, 0),
		ue = vector.create(-1, 0, 0),
		nigiri = vector.create(-0.008, -0.64, 0),
	},
	-- ネムの絵筆（#598。2026-12-23 に Meshy で作り、Open Cloud の Model 121734062026503 として上げた）。全長 1.90 の縦の筆で、穂が +Y、
	-- 穂の先は -X へ曲がる。握りから穂先まで 2.10、手の後ろへ出る尻は 0.56
	Efude = {
		mesh = "rbxassetid://88262439983654",
		texture = "rbxassetid://79245131621062",
		bairitsu = 1.4,
		mae = vector.create(0, 1, 0),
		ue = vector.create(-1, 0, 0),
		nigiri = vector.create(0.01, -0.55, 0),
	},
} :: { [string]: Mitame }

-- Handle から見たメッシュの部品の置き方。ichi は部品の中心、x・y・z は部品の X・Y・Z 軸の向き（CFrame.fromMatrix の並び）
export type MitameOkiba = {
	ichi: vector,
	x: vector,
	y: vector,
	z: vector,
}

-- 武器 id のメッシュの部品を、Handle から見てどこへどの向きで置くか。差し替えない武器は nil
function Buki.mitameOkibaOf(id: string): MitameOkiba?
	local mitame = Buki.mitame[id]
	if not mitame then
		return nil
	end
	-- Handle の X・Y・Z に当たるメッシュの向き（右・峰・切っ先の逆）
	local migi = vector.cross(mitame.mae, mitame.ue)
	local function handleKara(v: vector): vector
		return vector.create(vector.dot(v, migi), vector.dot(v, mitame.ue), -vector.dot(v, mitame.mae))
	end
	return {
		ichi = handleKara(mitame.nigiri) * -mitame.bairitsu,
		x = handleKara(vector.create(1, 0, 0)),
		y = handleKara(vector.create(0, 1, 0)),
		z = handleKara(vector.create(0, 0, 1)),
	}
end

-- 武器の武器種。同じ武器種の武器を持つキャラクターは技を共有する
Buki.bukishuOf = {
	Shuriken = "Shuriken",
	DokuShuriken = "Doku",
	Oodenta = "Katana",
	Gyuto = "Zanbato",
	Makimono = "Makimono",
	Gofu = "Gofu",
} :: { [string]: string }

-- 棍棒の握り（Grip）から先までの距離（スタッド。assets/weapons/Club の Grip から Bo4 の端まで）
Buki.CLUB_SAKI = 4.82

-- 武器を握る向きの値。taoshi は切っ先を指の向きから親指の向きへ倒す角度（度）、ichi は手の骨から握る位置までの指の向きの距離
export type BoneNigiri = {
	taoshi: number,
	ichi: number,
}

-- 骨の体の握りの向きと位置（右手の骨から見た値）。migi・ue・mae は武器の右・峰・切っ先の向き（単位ベクトル）
export type BoneMount = {
	ichi: number,
	migi: vector,
	ue: vector,
	mae: vector,
}

-- 骨の体で別の握りにする武器。無い武器（手裏剣）は Appearance.luau の握りのまま。どちらも、腕を下げたとき切っ先が床の近くに
-- 来る角度（牛刀は握りから切っ先まで 7.2 スタッドと長いので、前へ寝かせる）
Buki.boneNigiri = {
	Oodenta = { taoshi = 60, ichi = 0.2 },
	Gyuto = { taoshi = 70, ichi = 0.2 },
	-- 牛刀のクリップを流す（#108）。握る位置は手首から離す（アウンとアトザの手の中）。切っ先は牛刀より指の側へ倒し、叩きつけのコマで棍棒の先が地面に届く
	-- （牛刀より短いので、70 度では先が地面から約 0.9 上に止まった。#108 の PM判断 2026-11-04 07:34。2026-11-04 の Studio）
	Club = { taoshi = 58, ichi = 0.5 },
	-- 瀬織の木槌（#408）は棍棒と同じく柄を握り、頭（の筒の軸が峰の向き）を親指の側へ倒す
	Kizuchi = { taoshi = 60, ichi = 0.35 },
	Kogatana = { taoshi = 60, ichi = 0.42 },
} :: { [string]: BoneNigiri }

-- 骨の体の手の骨から見た、指の向きと、右手・左手の親指の向き（単位ベクトル。型紙の骨はどの体も同じ向きで、左手は右手と鏡）
local YUBI = vector.create(0, 1, 0)
local MIGI_OYAYUBI = vector.create(-math.sqrt(0.5), 0, -math.sqrt(0.5))
local HIDARI_OYAYUBI = vector.create(math.sqrt(0.5), 0, -math.sqrt(0.5))

-- boneNigiri の値から、親指が oyayubi の向きの手で握る向きを作る。刃は指の側、峰はその逆
local function nigiriNoMount(nigiri: BoneNigiri, oyayubi: vector): BoneMount
	local angle = math.rad(nigiri.taoshi)
	local mae = YUBI * math.cos(angle) + oyayubi * math.sin(angle)
	local ue = -vector.normalize(YUBI - mae * vector.dot(YUBI, mae))
	return { ichi = nigiri.ichi, migi = vector.cross(mae, ue), ue = ue, mae = mae }
end

-- 骨の体で左手に握る武器の握り（#108）。向きは下忍の型紙の骨で、待機の姿の左手から柄が上（少し前と外）へ立ち、刃が前を向くよう、
-- テストプレイで待機の左手の骨の向きを読んで決めた（本番の体の骨が違えば測り直す）
Buki.boneHidari = {
	Kama = {
		-- 手の骨の根元は手首より肘の側にあるので、手の中まで離す（#143 の PM判断 2026-11-04 07:34「手首ぐらいから生えてる」。2026-11-04 の Studio で手の中）
		ichi = 0.62,
		migi = vector.cross(vector.create(0.96, -0.18, 0.21), vector.create(0.114, -0.448, -0.887)),
		ue = vector.create(0.114, -0.448, -0.887),
		mae = vector.create(0.96, -0.18, 0.21),
	},
	-- 紫苑の左手の鉤爪（#209）。右手と同じく手の甲に載せる。左手の骨は右手と鏡で、掌の向く向きは (-X, -Z) の側
	Kagizume = {
		ichi = 0.45,
		migi = vector.cross(vector.create(0, 1, 0), vector.create(math.sqrt(0.5), 0, math.sqrt(0.5))),
		ue = vector.create(math.sqrt(0.5), 0, math.sqrt(0.5)),
		mae = vector.create(0, 1, 0),
	},
	-- 孫市の左手の拳銃（#408）。右手と鏡: 銃口（mae）が指の向き、上（ue）が左手の親指の向き（孫市の動き UgokiMagoichi は
	-- 両手とも「銃口の向き = 指の向き、掌は内」で作ってある）
	Kenju = {
		ichi = 0.4,
		migi = vector.cross(vector.create(0, 1, 0), vector.create(math.sqrt(0.5), 0, -math.sqrt(0.5))),
		ue = vector.create(math.sqrt(0.5), 0, -math.sqrt(0.5)),
		mae = vector.create(0, 1, 0),
	},
	-- 弁天の左手の三味線（#408）。棹を刀の柄のように握り、胴（mae）が小指の側（左手の親指の逆）、皮の面（ue）が掌の向く向き
	Shamisen = {
		ichi = 0.45,
		migi = vector.cross(
			vector.create(-math.sqrt(0.5), 0, math.sqrt(0.5)),
			vector.create(-math.sqrt(0.5), 0, -math.sqrt(0.5))
		),
		ue = vector.create(-math.sqrt(0.5), 0, -math.sqrt(0.5)),
		mae = vector.create(-math.sqrt(0.5), 0, math.sqrt(0.5)),
	},
	-- イベントシーンで左手に持つ巻物（#699。EventScenes の motsu）。筒を柄のように握り、筒の軸（mae）が親指の向き、札の面が手の甲の側
	NagisaMakimono = nigiriNoMount({ taoshi = 90, ichi = 0.5 }, HIDARI_OYAYUBI),
	-- ゴコウの左手の小刀（#589）。右手（boneNigiri）と鏡
	Kogatana = nigiriNoMount(Buki.boneNigiri.Kogatana, HIDARI_OYAYUBI),
} :: { [string]: BoneMount }

-- 骨の体の右手の骨から見た、指の向きと掌の向く向き（単位ベクトル。親指の向きは上の MIGI_OYAYUBI）
local MIGI_YUBI = YUBI
local MIGI_HIRA = vector.create(math.sqrt(0.5), 0, -math.sqrt(0.5))

-- 骨の体の右手で、向きをそのまま決めて握る武器（切っ先を親指の側へ倒す boneNigiri の握りでないもの）。
-- 扇子（#208 の本人の試遊 2026-11-29「結の扇子の持ち方が角度がちょっとおかしいかも。通常攻撃した時に扇子の面が敵に当たるように」）は、
-- 開いた掌の続きに持つ: 扇の伸びる向き（mae）が指の向き、面の法線（migi。モデルの X 軸）が掌の向く向き。掌を前へ向ければ面が前を向く
Buki.boneMigi = {
	Sensu = {
		ichi = 0.5,
		migi = MIGI_HIRA,
		ue = vector.cross(MIGI_HIRA, MIGI_YUBI),
		mae = MIGI_YUBI,
	},
	-- 匕首（#210）は逆手: 切っ先（mae）が小指の側（親指の逆）へ出て、刃が指の側（峰 ue が手首の側）を向く
	Aikuchi = {
		ichi = 0.5,
		migi = vector.cross(-MIGI_OYAYUBI, -MIGI_YUBI),
		ue = -MIGI_YUBI,
		mae = -MIGI_OYAYUBI,
	},
	-- 鉤爪（#209）は手の甲に載せる: 爪の伸びる向き（mae）が指の向き、板の上（ue）が手の甲の向く向き（掌の逆）
	Kagizume = {
		ichi = 0.45,
		migi = vector.cross(MIGI_YUBI, -MIGI_HIRA),
		ue = -MIGI_HIRA,
		mae = MIGI_YUBI,
	},
	-- 団子の串（#207）は手の続きに持つ: 串の伸びる向き（mae）が指の向き。餡音の動き（UgokiAnne.luau）の右手の向きが
	-- 「指の向き = 串の先」で作ってあるのに合わせた（突きは指を前へ、払いは指を左から右へ、影縫いは指を下へ）。
	-- モデルの X 軸（migi）は掌の向く向きで、突きの帯の両端（KisekiMoto2・KisekiSaki2）がこの軸に並ぶ（突きでは掌が横を向くので帯が水平になる）
	Dango = {
		ichi = 0.5,
		migi = MIGI_HIRA,
		ue = vector.cross(MIGI_HIRA, MIGI_YUBI),
		mae = MIGI_YUBI,
	},
	-- 巻物・護符・笈と糸（#285）も手の続きに持つ（伸びる向き mae が指の向き）
	Makimono = {
		ichi = 0.5,
		migi = MIGI_HIRA,
		ue = vector.cross(MIGI_HIRA, MIGI_YUBI),
		mae = MIGI_YUBI,
	},
	Gofu = {
		ichi = 0.5,
		migi = MIGI_HIRA,
		ue = vector.cross(MIGI_HIRA, MIGI_YUBI),
		mae = MIGI_YUBI,
	},
	OiIto = {
		ichi = 0.45,
		migi = MIGI_HIRA,
		ue = vector.cross(MIGI_HIRA, MIGI_YUBI),
		mae = MIGI_YUBI,
	},
	-- 鉄砲（#403）は台の横に手を添えて持つ: 筒の先（mae）が指の向き、鉄砲の上（ue）が親指の向き、鉄砲は掌の側
	-- （モデルの右 migi が掌の逆。握りの Grip は台の右の面にある）。鉄砲の組の動き（HeiKumiTeppo.luau。キーは
	-- kensho/meshy-rig/tools/ugoki/hito_teppo.py）の右手の向きを、この握りで筒が狙う向きを向くように解いてある
	Teppo = {
		ichi = 0.4,
		migi = -MIGI_HIRA,
		ue = MIGI_OYAYUBI,
		mae = MIGI_YUBI,
	},
	-- 伊賀4 の雑賀の敵将の持ち物（#408）。向きは人物の動き（#463 の Ugoki）の手の向きの決まりに合わせた:
	-- 孫市の拳銃は鉄砲と同じく銃口（mae）が指の向き・上（ue）が親指の向き。弁天の撥は扇子と同じく掌の続き（刃の面の法線が
	-- 掌の向く向き）。凪紗の巻物は於兎の巻物と同じ持ち方。イチヤの筆は筆先が指の向き（団子の串と同じ）。大筆（#485）は
	-- 軸が太いので握りを 0.05 先へ（尻は手の骨から 0.03 先で、前と同じ所に収まる）
	Kenju = {
		ichi = 0.4,
		migi = -MIGI_HIRA,
		ue = MIGI_OYAYUBI,
		mae = MIGI_YUBI,
	},
	Bachi = {
		ichi = 0.45,
		migi = MIGI_HIRA,
		ue = vector.cross(MIGI_HIRA, MIGI_YUBI),
		mae = MIGI_YUBI,
	},
	NagisaMakimono = {
		ichi = 0.5,
		migi = MIGI_HIRA,
		ue = vector.cross(MIGI_HIRA, MIGI_YUBI),
		mae = MIGI_YUBI,
	},
	Fude = {
		ichi = 0.5,
		migi = MIGI_HIRA,
		ue = vector.cross(MIGI_HIRA, MIGI_YUBI),
		mae = MIGI_YUBI,
	},
	-- ネムの絵筆（#598）も穂先が指の向き。ネムの動き（#600）の右手の向きはこの握りで作る
	Efude = {
		ichi = 0.5,
		migi = MIGI_HIRA,
		ue = vector.cross(MIGI_HIRA, MIGI_YUBI),
		mae = MIGI_YUBI,
	},
} :: { [string]: BoneMount }

-- 武器 id の骨の体の握り。別の握りにしない武器は nil
function Buki.boneMountOf(id: string): BoneMount?
	local kimatta = Buki.boneMigi[id]
	if kimatta then
		return kimatta
	end
	local nigiri = Buki.boneNigiri[id]
	if not nigiri then
		return nil
	end
	return nigiriNoMount(nigiri, MIGI_OYAYUBI)
end

function Buki.isBuki(id: string): boolean
	return table.find(Buki.ids, id) ~= nil
end

return Buki
