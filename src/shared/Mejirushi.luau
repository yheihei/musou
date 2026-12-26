--!strict
-- ロビーと区画の目印の置き場所・名前と、目印の検証（ADR 0006）。
-- 目印はプレースに置き、Git では管理しない。プレースから読むのはサーバーの KukakuService。
-- Roblox の API は使わない。
--
-- | 目印 | 置き場所 | 名前 |
-- |---|---|---|
-- | ロビー | Workspace.Lobby | SpawnLocation（プレースで唯一） |
-- | 区画 | Workspace.Stages の下のフォルダ | 区画名（Iga1、Test など） |
-- | 区画の範囲 | <区画>.Mejirushi.Bounds | Bounds |
-- | 出撃地点 | <区画>.Mejirushi.ShutsugekiChiten | 1〜パーティーの上限人数 |
-- | 拠点と本陣 | <区画>.Mejirushi.Kyoten | 拠点 ID |
-- | つながりの道筋 | <区画>.Mejirushi.Tsunagari の下のフォルダ（Attribute の KyotenA・KyotenB） | 経由点 1、2… |
-- | 落石地点 | <区画>.Mejirushi.RakusekiChiten（パーツに Attribute の KyotenA・KyotenB） | 地点 ID |
-- | 大火計地域 | <区画>.Mejirushi.DaikakeiChiiki（パーツの位置・大きさ・向きが範囲） | 地域 ID |
-- | 飛び道具を遮る物 | <区画>.Mejirushi.Saegiri（パーツの位置・大きさ・向きが遮る箱。竹束・土塁。#402） | 物の ID |
-- | 退避地点 | <区画>.Mejirushi.TaihiChiten（パーツに Attribute の Kyoten。位置と向きが立つ場所と向き） | 地点 ID |
-- | イベントシーンのカメラ | <区画>.Mejirushi.EventScene.<シーン ID>.Camera（パーツの位置と向き） | ショットの名前 |
-- | イベントシーンの役者 | <区画>.Mejirushi.EventScene.<シーン ID>.Yakusha（パーツの位置と向き） | キャラクター ID か Player1〜Player4 |
--
-- - 目印のパーツにはタグ Mejirushi を付け、Anchored を true、CanCollide・CanTouch・CanQuery を false にする
-- - プレースには編集しやすいよう半透明で保存し、サーバーが起動時に透明にする
-- - 出撃地点のパーツの向き（LookVector）が、出撃したプレイヤーの向きになる

local Mejirushi = {}

-- 目印のパーツに付けるタグ
Mejirushi.TAG = "Mejirushi"

-- Workspace の下のロビーと、ロビーへの出現位置
Mejirushi.LOBBY = "Lobby"
Mejirushi.LOBBY_SPAWN = "SpawnLocation"

-- Workspace の下の区画の置き場所
Mejirushi.STAGES = "Stages"

-- 区画のフォルダの下の、目印をまとめるフォルダ
Mejirushi.FOLDER = "Mejirushi"

-- 目印のフォルダの下の、区画の範囲・出撃地点・拠点・つながりの道筋
Mejirushi.BOUNDS = "Bounds"
Mejirushi.SHUTSUGEKI_CHITEN = "ShutsugekiChiten"
Mejirushi.KYOTEN = "Kyoten"
Mejirushi.TSUNAGARI = "Tsunagari"
-- 目印のフォルダの下の、落石地点と大火計地域
Mejirushi.RAKUSEKI_CHITEN = "RakusekiChiten"
Mejirushi.DAIKAKEI_CHIIKI = "DaikakeiChiiki"
-- 目印のフォルダの下の、飛び道具の射線を遮る物（竹束・土塁。#402。パーツの X の大きさが幅、Z の大きさが奥行き。高さは見ない。
-- 読むのは TobidoguService、計算は Tobidogu.luau の Hako）
Mejirushi.SAEGIRI = "Saegiri"
-- 目印のフォルダの下の、再出撃の退避地点（候補の拠点がすべて危険なときに、本陣の代わりに出る場所。#117）
Mejirushi.TAIHI_CHITEN = "TaihiChiten"
-- 目印のフォルダの下の、イベントシーンの目印と、シーンのフォルダの下のカメラと役者
Mejirushi.EVENT_SCENE = "EventScene"
Mejirushi.CAMERA = "Camera"
Mejirushi.YAKUSHA = "Yakusha"

-- 大火計地域の目印に付ける、まだ出ていない地域の印の Attribute（true の間、地面の枠を出さず、大火計の的にもしない。#278 の
-- まだ出ていない罠の地域。HaichiService.setDaikakeiKakushi が書く）
Mejirushi.KAKUSHI = "Kakushi"
-- 大火計地域の目印に付ける、罠だけの地域の印の Attribute（true の地域は、秘計の大火計の的にせず、使える場所にも数えない。
-- 地面の枠と罠の予兆は出す。#407。配置の表の欄 wanaDake。HaichiService が読む）。落石地点にも付けられる（#665。秘計の落石の的に
-- せず、使える場所にも数えず、旗も出さない。窮地が ID で名指しして使う）
Mejirushi.WANA_DAKE = "WanaDake"
-- つながりの道筋のフォルダと落石地点に付ける、両端の拠点 ID の Attribute
Mejirushi.KYOTEN_A = "KyotenA"
Mejirushi.KYOTEN_B = "KyotenB"
-- 退避地点に付ける、退避先にする本陣の拠点 ID の Attribute
Mejirushi.TAIHI_KYOTEN = "Kyoten"

-- 目印ではない区画の装飾のうち、拠点の今の所属の軍の色で塗る部品（旗など）に付けるタグと、拠点 ID の Attribute。
-- 出撃している間、サーバーが制圧に合わせて塗り直す（KyotenService）
Mejirushi.KYOTEN_IRO = "KyotenIro"
Mejirushi.KYOTEN_IRO_KYOTEN = "Kyoten"

export type ShutsugekiCheck = {
	-- 使える出撃地点の番号（1から上限人数まで、番号の順）
	numbers: { number },
	-- 1〜上限人数のうち欠けている番号
	missing: { number },
	-- 同じ番号のパーツが2つ以上ある番号
	duplicated: { number },
	-- 1〜上限人数の番号として読めない名前（名前の順）
	unknown: { string },
}

-- 出撃地点のパーツの名前を調べる。names は ShutsugekiChiten の子の名前、count はパーティーの上限人数
function Mejirushi.checkShutsugekiChiten(names: { string }, count: number): ShutsugekiCheck
	local seen: { [number]: number } = {}
	local unknown = {}
	for _, name in names do
		local number = if string.match(name, "^[1-9]%d*$") then tonumber(name) else nil
		if number and number <= count then
			seen[number] = (seen[number] or 0) + 1
		else
			table.insert(unknown, name)
		end
	end
	local numbers, missing, duplicated = {}, {}, {}
	for number = 1, count do
		local found = seen[number]
		if found then
			table.insert(numbers, number)
			if found > 1 then
				table.insert(duplicated, number)
			end
		else
			table.insert(missing, number)
		end
	end
	table.sort(unknown)
	return { numbers = numbers, missing = missing, duplicated = duplicated, unknown = unknown }
end

-- 経由点のパーツの名前（1、2…）を番号の順に並べる。番号として読めない名前は2つ目に名前の順で返す。
-- 同じ番号の名前が2個以上あれば（Studio の複製は同じ名前のまま増える）、並べるのは1個だけにし、その名前を3つ目に番号の順で返す
function Mejirushi.sortKeiyuten(names: { string }): ({ string }, { string }, { string })
	local numbered = {}
	local unknown = {}
	local duplicated = {}
	local seen: { [string]: boolean } = {}
	for _, name in names do
		if string.match(name, "^[1-9]%d*$") then
			if not seen[name] then
				seen[name] = true
				table.insert(numbered, name)
			elseif not table.find(duplicated, name) then
				table.insert(duplicated, name)
			end
		else
			table.insert(unknown, name)
		end
	end
	local function byNumber(a: string, b: string): boolean
		return (tonumber(a) :: number) < (tonumber(b) :: number)
	end
	table.sort(numbered, byNumber)
	table.sort(duplicated, byNumber)
	table.sort(unknown)
	return numbered, unknown, duplicated
end

-- 出撃するメンバーの順番（1から）に使う出撃地点の番号。available は使える番号（番号の順）。
-- 地点がメンバーより少ないときは、1つ目の地点から順に使い回す。地点が無ければ nil
function Mejirushi.shutsugekiNumberOf(memberIndex: number, available: { number }): number?
	if #available == 0 then
		return nil
	end
	return available[(memberIndex - 1) % #available + 1]
end

-- 区画の範囲の目印の中か（水平だけを見る）。localX・localZ は範囲の目印から見た位置
-- （CFrame:PointToObjectSpace の X と Z）、sizeX・sizeZ は範囲の目印の Size の X と Z。縁の上は中に含める
function Mejirushi.insideBounds(localX: number, localZ: number, sizeX: number, sizeZ: number): boolean
	return math.abs(localX) <= sizeX / 2 and math.abs(localZ) <= sizeZ / 2
end

return Mejirushi
