--!strict
-- ロビーの募集（#185 の分割案 1・2、#188）。旗と、募集エリア（四角）の計算。
-- 旗（既定は本番が Config.Boshu.Yukou、Studio が YukouStudio）が有効なロビーのサーバーでは、入室しても自動でパーティーに入らず、組（PartyDaicho）に入った人だけが
-- その組で出撃前の選択をする。戦闘のサーバー（#187）は旗が有効でも今までの1サーバー1パーティーのまま。
-- 募集エリアに入った人は、そのエリアの組（PartyDaicho）に入る。エリアの外へ出たら組を抜ける。
-- 境界の上で入ったり出たりをくり返さないよう、出るときは余白（Config.Boshu.DeruYohaku）の外まで出てから。
-- エリアはプレースの目印（Workspace.Lobby.Boshu の部品）から読む。目印が無い間は、ロビーの出現位置の前に仮のエリアを並べる。
-- 出撃前の画面を閉じて組から退出した人（#185 の PM判断 2026-11-12）は、まだ四角の中に立っているので、入り直し待ちにする。
-- 退出したときのエリアの余白の外へ一度出るまで、どのエリアの組にも入れない。
-- 設定人数（組の上限）がそろうまで出撃できない検査（SoroiYukou。既定は無効）の計算もここに置く。
-- 満員（在籍の人数が上限と同じで、これ以上は人が入れない）の札と、入ろうとして定員で断られた本人への案内（#191 の PM判断
-- 2026-11-13）もここに置く。どちらも人数そろいの検査（SoroiYukou）とは別で、検査が無効でも出す。
-- 案内は、サーバーが本人の Player の Attribute（ANNAI_ATTRIBUTE）に、断った組の上限を書く（断られている間だけ。状態なので、
-- エリアの中での入り直しのたびに知らせは増えない）。画面は src/client/Controllers/BoshuAnnaiController
-- エリアの真ん中の金色の光の柱と足元の四角の縁の明滅（#368）の、出すか・消すか（満員）と、エリアの札の文もここに置く。
-- サーバーが今のエリアの一覧を ReplicatedStorage の ICHIRAN に書き、クライアント（BoshuHikariController）が読む
-- Roblox の API は使わない。組へつなぐのは src/server/Services/BoshuService

local Config = require("./Config")
local Moji = require("./Moji")

export type Area = {
	id: string,
	-- 中心（ワールドの x と z）と、辺の半分の長さ
	x: number,
	z: number,
	hx: number,
	hz: number,
}

-- 退出した人の入り直し待ち。UserId から、退出したときにいたエリアの ID
export type Machi = { [number]: string }

-- 一覧（ICHIRAN）から読んだ 1 エリア。中心（ワールドの x と z）・X と Z の長さ・地面の高さ（目印の上の面）・満員の組がいるか
export type HikariArea = {
	id: string,
	x: number,
	z: number,
	sizeX: number,
	sizeZ: number,
	bottom: number,
	manin: boolean,
}

local Boshu = {}

-- 定員で断られた本人の Player の Attribute の名前。値は断った組の上限（数）。断られていなければ無い
Boshu.ANNAI_ATTRIBUTE = "BoshuManin"
-- 定員で断られた本人への案内と、リーダーが上限を増やせる組のときだけ添える文
-- （文は文字の表の Boshu.Annai.Manin と Boshu.Annai.Fuyaseru。annaiText が今の言語で引く）
-- 今のエリアの一覧を置くフォルダ（ReplicatedStorage の下。BoshuService が実行中に作る）。1 エリア 1 つの Configuration（名前は
-- エリアの ID）で、Attribute は Position（中心の x と z の Vector2）・Size（X と Z の長さの Vector2）・Bottom（地面の高さ）・
-- Manin（満員の組がいるか）。募集が無効なサーバー（戦闘のサーバーを含む）では空
Boshu.ICHIRAN = "BoshuArea"
-- 組のいないエリアの札の文（#368 の PM判断 2026-12-06）
Boshu.FUDA_AKI = "出陣"
-- 札の文の符号（サーバーが札の Attribute に書き、クライアントが今の言語で出す。MojiFuda）。数の札は数のまま
Boshu.FUDA_AKI_FUGO = Moji.fugo("Boshu.Fuda.Aki")

-- 募集の旗の既定。本番のサーバーと Studio のテストで別に持つ（Config.Boshu の Yukou と YukouStudio）
function Boshu.hata(isStudio: boolean): boolean
	return if isStudio then Config.Boshu.YukouStudio else Config.Boshu.Yukou
end

-- このサーバーで募集（複数の組）を使うか。hata は旗、sento は戦闘のサーバーか
function Boshu.yukou(hata: boolean, sento: boolean): boolean
	return hata and not sento
end

-- エリアの中か。yohaku は外側へ広げる幅
function Boshu.naka(area: Area, x: number, z: number, yohaku: number): boolean
	return math.abs(x - area.x) <= area.hx + yohaku and math.abs(z - area.z) <= area.hz + yohaku
end

function Boshu.get(areas: { Area }, id: string): Area?
	for _, area in areas do
		if area.id == id then
			return area
		end
	end
	return nil
end

-- 今いるエリア（ima。どこにもいなければ nil）と位置から、次にいるエリアを決める。
-- 今のエリアは余白の外へ出るまで続ける。出た後は、入っているエリアのうち並びの最初のもの
function Boshu.tsugi(areas: { Area }, ima: string?, x: number, z: number): string?
	local current = if ima then Boshu.get(areas, ima) else nil
	if current and Boshu.naka(current, x, z, Config.Boshu.DeruYohaku) then
		return current.id
	end
	for _, area in areas do
		if Boshu.naka(area, x, z, 0) then
			return area.id
		end
	end
	return nil
end

-- 設定人数がそろうまで出撃できない検査の旗の既定（Config.Boshu.SoroiYukou）
function Boshu.soroiHata(): boolean
	return Config.Boshu.SoroiYukou
end

-- 募集エリアに入って作る組の設定人数（上限）の既定。soroi は設定人数がそろうまで出撃できない検査が有効か
function Boshu.kiteiJogen(soroi: boolean): number
	return if soroi then Config.Boshu.SoroiKiteiJogen else Config.Boshu.KiteiJogen
end

-- 組の人数が出撃できる数か。検査が無効ならいつも true、有効なら在籍の人数が設定人数と同じときだけ
-- （設定人数 1 なら 1 人で出撃できる。各自の準備は SelectionRules.checkShutsugeki が別に見る）
function Boshu.ninzuSorou(soroi: boolean, ninzu: number, jogen: number): boolean
	return not soroi or ninzu == jogen
end

-- 組が満員か（これ以上は人が入れない）。PartyDaicho.isFull と同じ式で、人数そろいの検査の旗は見ない
function Boshu.manin(ninzu: number, jogen: number): boolean
	return ninzu >= jogen
end

-- 組に入れなかった理由（PartyDaicho.Riyu など）から、本人に満員の案内を出すなら、断った組の上限を返す。
-- 定員で断られたとき（Manin）だけ。ほかの理由（出撃した後の組、もう組にいる、組が無い、募集が無効）は案内を出さない
function Boshu.annaiJogen(riyu: string?, jogen: number?): number?
	return if riyu == "Manin" then jogen else nil
end

-- リーダーが上限を増やせば入れる組か。saidai は設定できる最大の人数（Config.Party.MaxMembers）
function Boshu.fuyaseru(jogen: number, saidai: number): boolean
	return jogen < saidai
end

-- 定員で断られた本人への案内の文。2 つ目は添える文（上限が最大なら nil）
function Boshu.annaiText(jogen: number, saidai: number): (string, string?)
	return Moji.get("Boshu.Annai.Manin"),
		if Boshu.fuyaseru(jogen, saidai) then Moji.get("Boshu.Annai.Fuyaseru") else nil
end

-- 案内を出したエリア（annai）の境界のすぐ外にいる間、案内を残すか。断られた人は組に入っていないので、入り直しは
-- 境界の中でしか試さない。境界の上を歩くと案内が出たり消えたりするので、消すのは余白（DeruYohaku）の外へ出てから
function Boshu.annaiNokoru(areas: { Area }, annai: string?, x: number, z: number): boolean
	local area = if annai then Boshu.get(areas, annai) else nil
	return area ~= nil and Boshu.naka(area, x, z, Config.Boshu.DeruYohaku)
end

function Boshu.newMachi(): Machi
	return {}
end

-- 組から退出した人を入り直し待ちにする。ima はその人を組に入れたエリア（窓口で組に入れた人は nil）。
-- どのエリアにも立っていなければ待ちにしない。待つエリアを返す
function Boshu.taishutsu(machi: Machi, areas: { Area }, userId: number, ima: string?, x: number, z: number): string?
	local area = Boshu.tsugi(areas, ima, x, z)
	machi[userId] = area
	return area
end

-- 入り直し待ちか。退出したときのエリアの余白の外へ出ていたら（エリアが無くなっていても）待ちを解いて false を返す
function Boshu.machiChu(machi: Machi, areas: { Area }, userId: number, x: number, z: number): boolean
	local id = machi[userId]
	local area = if id then Boshu.get(areas, id) else nil
	if area and Boshu.naka(area, x, z, Config.Boshu.DeruYohaku) then
		return true
	end
	machi[userId] = nil
	return false
end

-- 退室した人の入り直し待ちを消す
function Boshu.machiKesu(machi: Machi, userId: number)
	machi[userId] = nil
end

-- 目印が無い間の仮のエリア。中心 (x, z) から、向き (dx, dz)（長さ 1）の先 Kyori に、横一列に Kazu 個並べる
function Boshu.kariAreas(x: number, z: number, dx: number, dz: number): { Area }
	local kari = Config.Boshu.Kari
	local areas: { Area } = {}
	-- 横の向き（向きを右へ 90 度）
	local yx, yz = -dz, dx
	for index = 1, kari.Kazu do
		local yoko = (index - (kari.Kazu + 1) / 2) * kari.Aida
		table.insert(areas, {
			id = `Kari{index}`,
			x = x + dx * kari.Kyori + yx * yoko,
			z = z + dz * kari.Kyori + yz * yoko,
			hx = kari.Hen / 2,
			hz = kari.Hen / 2,
		})
	end
	return areas
end

-- エリアの札の文。組がいなければ（ninzu と jogen が nil）「出陣」、いれば「人数/上限」（満員の見た目は BoshuService が足す）
function Boshu.fuda(ninzu: number?, jogen: number?): string
	if ninzu == nil or jogen == nil then
		return Boshu.FUDA_AKI
	end
	return `{ninzu}/{jogen}`
end

-- 光の柱と足元の縁の明滅を出すエリア（ID の順）。満員の組のエリアは出さない（入れない所へ誘わない。札の「満員」だけ残る）。
-- 一覧が空なら出さない（募集が無効なサーバーと戦闘のサーバー）。ステージ ID・サーバーの種類では分けない
function Boshu.hikariOf(areas: { HikariArea }): { HikariArea }
	local result: { HikariArea } = {}
	for _, area in areas do
		if not area.manin then
			table.insert(result, area)
		end
	end
	table.sort(result, function(a, b)
		return a.id < b.id
	end)
	return result
end

return Boshu
