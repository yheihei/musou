--!strict
-- 仲間の頭上の体力バー（#183 の PM判断 2026-10-24。本人の実2人プレイの後の要望）の、誰に出すか・出す距離とバーの幅・
-- 残りの割合・減った分の残像の決め方。クライアントの NakamaTairyokuController が自分の画面でだけ使う。
-- 値は Config.luau の NakamaTairyoku 節にある。Roblox の API は使わない。
--
-- - 出すのは戦況の表示を出す画面（戦闘のフェーズの出撃メンバーで、イベントシーンの再生中でない。BattleStatus.isVisible）だけ。
--   ロビー・イベントシーン・リザルトと、出撃中に入ってロビーで待っている間は、誰の頭上にも出さない
-- - 出す相手は、同じパーティー（1サーバーが1パーティー。ADR 0002）で出撃しているほかのプレイヤー（PartyState のメンバーのうち
--   待機中でない人。taishoOf）。出撃中に入ってロビーで待っている人には出さない。自分の頭上には出さない（自分の体力は左下の枠で
--   読む。ほかの人の画面には、その人のクライアントが自分のバーを出す）。確認用の切り替え（JIBUN_ATTRIBUTE。窓口の
--   SetNakamaTairyokuJibun）が入っている間だけ、自分の頭上にも出す（1人の Studio のテストプレイで見た目を確かめる用）
-- - 残りの割合は、サーバーが決めて複製した Humanoid の Health / MaxHealth を 1 以下に収めた値（wariaiOf）。表示のための体力は
--   持たない。体力が 0 の人（倒れた人）と上限が 0 の人には出さない（倒れた体にバーを残さない）
-- - カメラから相手の頭までが MaxDistance より遠い人には出さない（habaOf）。バーは名札の文字と同じく画面のピクセルの大きさなので、
--   遠い人の小さな体に大きく重ねない。出しているバーは KyoriYoyu だけ遠くまで残す（縁で点滅させない）。
--   幅は KinKyori までは Haba、そこから MaxDistance まで SaishoHaba へ短くする（それより遠くに残す間は SaishoHaba）
-- - バーの枠（BillboardGui）は名札と同じ所を中心にし、名札の名前の行の下に Sukima あけてバーを置く高さにする（wakuTakasaOf）。
--   枠の中心は、名札の中心からカメラへ向かう線の上で Temae だけカメラの側へ寄せる（temaeOf。画面の上の位置と、ピクセルで決めた
--   大きさは変わらない）。名札と同じ奥行きのままだと、遠くでバーが頭と肩の上にかかり、手前の頭・体・武器に隠れるため
-- - 減った分は、薄い色の残像として ZanzoMachi 秒残してから、ZanzoHayasa（バーの長さの割合/秒）で今の残りまで縮める
--   （stepZanzo。量と減りで読ませ、文字と数は出さない）。続けて減ったら待ちを取り直す。回復して残像より多くなったら、
--   残像を今の残りにそろえる

local BattleStatus = require("./BattleStatus")
local Config = require("./Config")
local RemoteSchema = require("./RemoteSchema")

local NakamaTairyoku = {}

export type Params = typeof(Config.NakamaTairyoku)

-- 自分の頭上にも出す確認用の切り替え（Player の Attribute。窓口の SetNakamaTairyokuJibun が true を書き、off で消す）
NakamaTairyoku.JIBUN_ATTRIBUTE = "NakamaTairyokuJibun"

-- パーティーのメンバー1人（PartyState の MemberState のうち、決めるのに使うところ）
export type Member = {
	userId: number,
	-- 出撃中に入り、ロビーで待っているか
	waiting: boolean,
}

-- 出す相手を決める材料
export type Jokyo = {
	-- PartyState のフェーズ（届く前は nil）
	phase: RemoteSchema.Phase?,
	members: { Member },
	-- 自分の UserId
	jibunId: number,
	-- イベントシーンの再生中か
	playing: boolean,
	-- 自分の頭上にも出すか（確認用の切り替え）
	jibun: boolean,
}

-- 減った分の残像の様子
export type Zanzo = {
	-- 前のフレームの残りの割合
	wariai: number,
	-- 残像の右端の割合（wariai 以上）
	zanzo: number,
	-- 残像を縮め始めるまでの残りの秒数
	machi: number,
}

-- 確認用の文にする1人ぶん。出していない相手は wariai が nil
export type Hyoji = {
	userId: number,
	wariai: number?,
	zanzo: number?,
}

-- バーを出す相手の UserId を、パーティーの並び（入った順）で返す。出す画面でなければ空
function NakamaTairyoku.taishoOf(jokyo: Jokyo): { number }
	local me: Member? = nil
	for _, member in jokyo.members do
		if member.userId == jokyo.jibunId then
			me = member
			break
		end
	end
	if not BattleStatus.isVisible(jokyo.phase, me == nil or me.waiting, jokyo.playing) then
		return {}
	end
	local result = {}
	for _, member in jokyo.members do
		if not member.waiting and (member.userId ~= jokyo.jibunId or jokyo.jibun) then
			table.insert(result, member.userId)
		end
	end
	return result
end

-- 残りの割合（1 以下）。倒れた人（体力が 0 以下）と上限が 0 の人は nil（バーを出さない）
function NakamaTairyoku.wariaiOf(health: number, maxHealth: number): number?
	-- 数でない値（NaN）は比べると偽になるので、0 と同じく出さない
	if not (health > 0) or not (maxHealth > 0) then
		return nil
	end
	local wariai = health / maxHealth
	if wariai ~= wariai then
		return nil
	end
	return math.min(wariai, 1)
end

-- カメラから相手の頭までの距離 kyori（スタッド）で出すバーの幅（ピクセル。整数）。出さない距離なら nil。
-- dashiteiru は、前のフレームにその相手のバーを出していたか（出していれば MaxDistance + KyoriYoyu まで残す）
function NakamaTairyoku.habaOf(kyori: number, dashiteiru: boolean, params: Params?): number?
	local p = params or Config.NakamaTairyoku
	local limit = if dashiteiru then p.MaxDistance + p.KyoriYoyu else p.MaxDistance
	-- 数でない値（NaN）は比べると偽になるので、遠いのと同じく出さない
	if not (kyori <= limit) then
		return nil
	end
	if kyori <= p.KinKyori then
		return p.Haba
	end
	if kyori >= p.MaxDistance then
		return p.SaishoHaba
	end
	local t = (kyori - p.KinKyori) / (p.MaxDistance - p.KinKyori)
	return math.floor(p.Haba + (p.SaishoHaba - p.Haba) * t + 0.5)
end

-- バーの枠（BillboardGui）の高さ（ピクセル）。nafudaTakasa は名札の枠の高さで、名前の行はその真ん中にある。
-- 枠を名札と同じ所を中心にして、下端にバーを置くと、バーの上端が名前の行の下端から Sukima 下になる
function NakamaTairyoku.wakuTakasaOf(nafudaTakasa: number, params: Params?): number
	local p = params or Config.NakamaTairyoku
	return nafudaTakasa + (p.Sukima + p.Takasa) * 2
end

-- 名札の中心からカメラまでの距離 kyori（スタッド）で、バーの枠の中心をカメラの側へ寄せる距離（スタッド）。
-- カメラを越えないよう、距離の半分より多くは寄せない
function NakamaTairyoku.temaeOf(kyori: number, params: Params?): number
	local p = params or Config.NakamaTairyoku
	if not (kyori > 0) then
		return 0
	end
	return math.min(p.Temae, kyori / 2)
end

-- 出し始めたときの残像（残像なし）
function NakamaTairyoku.newZanzo(wariai: number): Zanzo
	return { wariai = wariai, zanzo = wariai, machi = 0 }
end

-- 残りの割合が wariai になったときの、dt 秒後の残像を返す（state は変えない）
function NakamaTairyoku.stepZanzo(state: Zanzo, wariai: number, dt: number, params: Params?): Zanzo
	local p = params or Config.NakamaTairyoku
	local zanzo = state.zanzo
	local machi = state.machi
	if wariai < state.wariai then
		-- 減った。減る前の残りまでを残像にし、縮め始めるまでの待ちを取り直す
		zanzo = math.max(zanzo, state.wariai)
		machi = p.ZanzoMachi
	else
		-- 待ちを先に使い、待ちを終えた後の秒数だけ縮める
		local used = math.min(machi, dt)
		machi -= used
		if machi <= 0 then
			machi = 0
			zanzo -= p.ZanzoHayasa * (dt - used)
		end
	end
	if zanzo <= wariai then
		-- 縮め終えたか、回復して残像より多くなった
		zanzo = wariai
		machi = 0
	end
	return { wariai = wariai, zanzo = zanzo, machi = machi }
end

-- 割合の百分率（四捨五入した整数）
local function hyakubunritsu(wariai: number): number
	return math.floor(wariai * 100 + 0.5)
end

-- 出している様子の短い文（確認用）。UserId の順に「Player/UserId:残りの百分率」をカンマでつなぐ。
-- 残像が残りより長ければ「/残像の百分率」を足し、出していない相手は「Player/UserId:-」
function NakamaTairyoku.describe(list: { Hyoji }): string
	local sorted = table.clone(list)
	table.sort(sorted, function(a, b)
		return a.userId < b.userId
	end)
	local parts = {}
	for _, hyoji in sorted do
		local wariai = hyoji.wariai
		local text = "-"
		if wariai ~= nil then
			local nokori = hyakubunritsu(wariai)
			local zanzo = if hyoji.zanzo ~= nil then hyakubunritsu(hyoji.zanzo) else nokori
			text = if zanzo > nokori then `{nokori}/{zanzo}` else tostring(nokori)
		end
		table.insert(parts, `Player/{hyoji.userId}:{text}`)
	end
	return table.concat(parts, ",")
end

-- 窓口の SetNakamaTairyokuJibun の値（on・off、大文字と小文字は問わない）を、自分の頭上にも出すかにする。読めなければ nil
function NakamaTairyoku.parseJibun(value: unknown): boolean?
	if type(value) == "boolean" then
		return value
	end
	if type(value) ~= "string" then
		return nil
	end
	local lower = string.lower(value)
	if lower == "on" then
		return true
	elseif lower == "off" then
		return false
	end
	return nil
end

return NakamaTairyoku
