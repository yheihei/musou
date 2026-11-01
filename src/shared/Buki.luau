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

local Buki = {}

-- モデルを置く ReplicatedStorage のフォルダ
Buki.FOLDER = "Weapons"
Buki.HANDLE = "Handle"
Buki.GRIP = "Grip"

-- 武器のモデルの ID。NINJAMCP の武器の英名にする（酉花の毒の手裏剣と、下忍の忍者刀は NINJAMCP に無いので、ここで決めた名前）
Buki.ids = { "Shuriken", "DokuShuriken", "Oodenta", "Gyuto", "Ninjato" }

-- 下忍の体が持つ武器のモデルの ID（#142）。軍とクランによらず同じ。キャラクターの武器ではないので、武器種（bukishuOf）は無い
Buki.GENIN = "Ninjato"

-- 武器の画面に出す名前
Buki.names = {
	Shuriken = "手裏剣",
	-- 酉花の手裏剣。NINJAMCP の武器は手裏剣で、毒は奥義の名前で言うので、武器の名前は手裏剣のまま
	DokuShuriken = "手裏剣",
	Oodenta = "大典太",
	Gyuto = "牛刀",
	Ninjato = "忍者刀",
} :: { [string]: string }

-- 武器の武器種。同じ武器種の武器を持つキャラクターは技を共有する
Buki.bukishuOf = {
	Shuriken = "Shuriken",
	DokuShuriken = "Doku",
	Oodenta = "Katana",
	Gyuto = "Katana",
} :: { [string]: string }

function Buki.isBuki(id: string): boolean
	return table.find(Buki.ids, id) ~= nil
end

return Buki
