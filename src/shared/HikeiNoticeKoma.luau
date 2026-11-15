--!strict
-- 秘計の知らせの、コマ（フレーム）単位の見張りの記録（#144 の PM判断 2026-11-15 11:45「入場時の一瞬の重なりと計測漏れを先に
-- 切り分ける」）。Roblox の API は使わない。記録だけで、置き場所も表示も変えない。動かすのは比較・診断の間だけ（shindanOf。
-- #144 の PM判断 2026-11-15 13:45「毎フレームの詳細計測は比較・診断中に限る」）
--
-- - HikeiNoticeController が毎コマ、秘計の知らせ 1 件ごとの実描画（本物の枠の範囲・画面に出ているか・画素が出ているか・
--   計測の間に出している写しの範囲）と、出している固定札・会話の枠の実描画の範囲を渡す（kazoeru）
-- - 「見えていた」は、制御の控え（見せたつもりか）でなく画素で決める: 本物の枠に透明でない部品が 1 つでもあるコマか、写しを
--   出しているコマ。控えでは見せていないのに画素が出ていたコマは saki（先出し）、画面に出ているが全部透明のコマは hakari
--   （透明で測っているだけ）に分けて数える
-- - 入場: 知らせが初めて見えたコマに固定札・会話の枠と重なっていたか（saisho）と、そのコマから続けて重なっていたコマの数
--   （nyujo）。後から固定札・会話の枠が入ってきた重なりは、重なっていたコマの数（fuda・kaiwa）に入る
-- - 保持に入る直前: 受け取ってから（前の保持の後から）保持に入るまでに見えていたコマの数を、保持に入るときに残す（hojiNi）
local HikeiNoticeKoma = {}

export type Rect = { x: number, y: number, width: number, height: number }

-- 1 コマの、知らせ 1 件の実描画
export type Ken = {
	id: number,
	shurui: string,
	-- 制御が見せているつもりか（HikeiNoticeController の mieru）
	miseteiru: boolean,
	-- 本物の枠が画面に出ているか（Visible）と、そのうえで透明でない部品が 1 つでもあるか
	deteiru: boolean,
	gaso: boolean,
	-- 本物の枠の範囲と、出している写しの範囲（出していなければ nil）
	hani: Rect,
	utsushi: Rect?,
}

type Kazu = {
	shurui: string,
	-- 見えていたコマ（本物の画素か写し）、そのうち固定札・会話の枠に重なっていたコマ、写しだけが見えていたコマ
	mieta: number,
	fuda: number,
	kaiwa: number,
	utsushi: number,
	-- 見せていないのに画素が出ていたコマと、画面に出ているが全部透明だったコマ
	saki: number,
	hakari: number,
	-- 初めて見えたコマの重なり（F 固定札・K 会話の枠・FK 両方・- なし。まだ見えていなければ nil）と、そのコマから続けて
	-- 重なっていたコマの数
	saisho: string?,
	nyujoFuda: number,
	nyujoKaiwa: number,
	nyujoFudaChu: boolean,
	nyujoKaiwaChu: boolean,
	-- 受け取ってから（前の保持の後から）の mieta・saki・hakari
	maeMieta: number,
	maeSaki: number,
	maeHakari: number,
}

export type Jotai = {
	ken: { [number]: Kazu },
	-- 今までの合計のコマ: 固定札・会話の枠に重なって見えていた、見せていないのに画素が出ていた、全部透明で画面に出ていた
	fuda: number,
	kaiwa: number,
	saki: number,
	hakari: number,
	-- 初めて見えたコマに固定札・会話の枠と重なっていた知らせの数
	nyujoFuda: number,
	nyujoKaiwa: number,
	-- 保持に入った回数と、そのうち直前に先出し（saki）のコマがあった回数
	hoji: number,
	hojiSaki: number,
	-- 最後に数が動いた知らせの記録と、最後に保持に入った知らせの直前の記録
	saigo: string,
	saigoHojiMae: string,
}

-- コマ単位の見張りを動かすか。atai は本人の切り替え（HikeiNotice.SHIKEN_ATTRIBUTE の koma の値。"On" は動かす、"Off" は
-- 動かさない、ほかは自動）、kitei は既定（Config.luau の TouchControls 節の HikeiNoticeKomaShindan）、hikakuChu は比較用の
-- 切り替え・候補のどれかが既定と違う値で効いているか。自動のときは、既定が on か、比較中の間だけ動かす
function HikeiNoticeKoma.shindanOf(atai: unknown, kitei: boolean, hikakuChu: boolean): boolean
	if atai == "On" then
		return true
	elseif atai == "Off" then
		return false
	end
	return kitei or hikakuChu
end

function HikeiNoticeKoma.new(): Jotai
	return {
		ken = {},
		fuda = 0,
		kaiwa = 0,
		saki = 0,
		hakari = 0,
		nyujoFuda = 0,
		nyujoKaiwa = 0,
		hoji = 0,
		hojiSaki = 0,
		saigo = "",
		saigoHojiMae = "",
	}
end

-- 2 つの範囲が重なっているか（辺が接するだけ・0.5px 未満の重なりは数えない。HikeiNoticeFuda.kasanariOf と同じ決まり）
function HikeiNoticeKoma.kasanaruOf(a: Rect, b: Rect): boolean
	local yoko = math.min(a.x + a.width, b.x + b.width) - math.max(a.x, b.x)
	local tate = math.min(a.y + a.height, b.y + b.height) - math.max(a.y, b.y)
	return yoko >= 0.5 and tate >= 0.5
end

local function kazuOf(j: Jotai, id: number, shurui: string): Kazu
	local kazu = j.ken[id]
	if not kazu then
		kazu = {
			shurui = shurui,
			mieta = 0,
			fuda = 0,
			kaiwa = 0,
			utsushi = 0,
			saki = 0,
			hakari = 0,
			saisho = nil,
			nyujoFuda = 0,
			nyujoKaiwa = 0,
			nyujoFudaChu = true,
			nyujoKaiwaChu = true,
			maeMieta = 0,
			maeSaki = 0,
			maeHakari = 0,
		}
		j.ken[id] = kazu
	end
	return kazu
end

-- 「番号:種類 mieta=見えていたコマ fuda=固定札に重なっていたコマ kaiwa=会話の枠に重なっていたコマ nyujo=F初めて見えたコマから
-- 続けて固定札に重なっていたコマ,K同じく会話の枠 saisho=初めて見えたコマの重なり（F・K・FK・-。まだ見えていなければ ?）
-- utsushi=写しだけが見えていたコマ saki=見せていないのに画素が出ていたコマ hakari=全部透明で画面に出ていたコマ」
local function kenKirokuOf(id: number, kazu: Kazu): string
	return string.format(
		"%d:%s mieta=%d fuda=%d kaiwa=%d nyujo=F%d,K%d saisho=%s utsushi=%d saki=%d hakari=%d",
		id,
		kazu.shurui,
		kazu.mieta,
		kazu.fuda,
		kazu.kaiwa,
		kazu.nyujoFuda,
		kazu.nyujoKaiwa,
		kazu.saisho or "?",
		kazu.utsushi,
		kazu.saki,
		kazu.hakari
	)
end

-- 1 コマを数える。ken はこのコマの秘計の知らせ、fuda は出している固定札の実描画の範囲（出していなければ nil）、kaiwa は
-- 見えている会話の枠の実描画の範囲。記録（kirokuOf・saigoOf）が変わったか（見えているだけのコマでは変わらない）
function HikeiNoticeKoma.kazoeru(j: Jotai, ken: { Ken }, fuda: Rect?, kaiwa: { Rect }): boolean
	local kawatta = false
	for _, k in ken do
		local kazu = kazuOf(j, k.id, k.shurui)
		local ugoita = false
		if k.deteiru and not k.miseteiru then
			if k.gaso then
				kazu.saki += 1
				kazu.maeSaki += 1
				j.saki += 1
			else
				kazu.hakari += 1
				kazu.maeHakari += 1
				j.hakari += 1
			end
			ugoita = true
		end
		local mieru: { Rect } = {}
		if k.deteiru and k.gaso then
			table.insert(mieru, k.hani)
		end
		if k.utsushi then
			table.insert(mieru, k.utsushi)
		end
		if #mieru > 0 then
			local f, w = false, false
			for _, r in mieru do
				if fuda and HikeiNoticeKoma.kasanaruOf(r, fuda) then
					f = true
				end
				for _, each in kaiwa do
					if HikeiNoticeKoma.kasanaruOf(r, each) then
						w = true
					end
				end
			end
			kazu.mieta += 1
			kazu.maeMieta += 1
			if not (k.deteiru and k.gaso) then
				kazu.utsushi += 1
			end
			if kazu.mieta == 1 then
				kazu.saisho = if f and w then "FK" elseif f then "F" elseif w then "K" else "-"
				if f then
					j.nyujoFuda += 1
				end
				if w then
					j.nyujoKaiwa += 1
				end
				ugoita = true
			end
			if f then
				kazu.fuda += 1
				j.fuda += 1
				if kazu.nyujoFudaChu then
					kazu.nyujoFuda += 1
				end
				ugoita = true
			else
				kazu.nyujoFudaChu = false
			end
			if w then
				kazu.kaiwa += 1
				j.kaiwa += 1
				if kazu.nyujoKaiwaChu then
					kazu.nyujoKaiwa += 1
				end
				ugoita = true
			else
				kazu.nyujoKaiwaChu = false
			end
		end
		if ugoita then
			j.saigo = kenKirokuOf(k.id, kazu)
			kawatta = true
		end
	end
	return kawatta
end

-- 知らせ id が保持に入る。受け取ってから（前の保持の後から）見えていたコマを残して、数え直す
-- 「番号:種類 mieta=見えていたコマ saki=そのうち見せていないのに画素が出ていたコマ hakari=全部透明で画面に出ていたコマ」
function HikeiNoticeKoma.hojiNi(j: Jotai, id: number, shurui: string)
	local kazu = kazuOf(j, id, shurui)
	j.hoji += 1
	if kazu.maeSaki > 0 then
		j.hojiSaki += 1
	end
	j.saigoHojiMae =
		string.format("%d:%s mieta=%d saki=%d hakari=%d", id, kazu.shurui, kazu.maeMieta, kazu.maeSaki, kazu.maeHakari)
	kazu.maeMieta, kazu.maeSaki, kazu.maeHakari = 0, 0, 0
end

-- 知らせ id が消えた。最後の記録を残して忘れる
function HikeiNoticeKoma.owaru(j: Jotai, id: number)
	local kazu = j.ken[id]
	if kazu then
		j.saigo = kenKirokuOf(id, kazu)
		j.ken[id] = nil
	end
end

-- 合計の記録（List の Attribute の KomaKiroku）。「fuda=固定札に重なって見えていたコマ kaiwa=会話の枠に重なって見えていたコマ
-- saki=見せていないのに画素が出ていたコマ hakari=全部透明で画面に出ていたコマ nyujo=F初めて見えたコマに固定札と重なっていた
-- 知らせの数,K同じく会話の枠 hoji=直前に先出しのコマがあった保持の回数/保持に入った回数」
function HikeiNoticeKoma.kirokuOf(j: Jotai): string
	return string.format(
		"fuda=%d kaiwa=%d saki=%d hakari=%d nyujo=F%d,K%d hoji=%d/%d",
		j.fuda,
		j.kaiwa,
		j.saki,
		j.hakari,
		j.nyujoFuda,
		j.nyujoKaiwa,
		j.hojiSaki,
		j.hoji
	)
end

return HikeiNoticeKoma
