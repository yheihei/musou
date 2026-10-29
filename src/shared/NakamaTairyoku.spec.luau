--!strict
local Config = require("./Config")
local NakamaTairyoku = require("./NakamaTairyoku")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 決め方の値。Config.luau の NakamaTairyoku 節と同じ値を写し、仮の値を見直してもテストの意図が変わらないようにする
local PARAMS: NakamaTairyoku.Params = {
	Haba = 64,
	SaishoHaba = 40,
	Takasa = 4,
	Sukima = 2,
	KinKyori = 20,
	MaxDistance = 100,
	KyoriYoyu = 5,
	ZanzoMachi = 0.5,
	ZanzoHayasa = 1,
	Temae = 2,
}

-- 自分（A）と仲間（B）の UserId
local A, B, C = 101, 202, 303

local function jokyo(extra: { [string]: any }?): NakamaTairyoku.Jokyo
	local result: NakamaTairyoku.Jokyo = {
		phase = "Battle",
		members = { { userId = A, waiting = false }, { userId = B, waiting = false } },
		jibunId = A,
		playing = false,
		jibun = false,
	}
	if extra then
		for key, value in extra do
			(result :: any)[key] = value
		end
	end
	return result
end

-- 残像を dt 秒ずつ count 回進める（残りは wariai のまま）
local function susumeru(state: NakamaTairyoku.Zanzo, wariai: number, dt: number, count: number): NakamaTairyoku.Zanzo
	local current = state
	for _ = 1, count do
		current = NakamaTairyoku.stepZanzo(current, wariai, dt, PARAMS)
	end
	return current
end

test(
	"2人で出撃した戦闘では、Aの画面にはBだけ、Bの画面にはAだけのバーを出す（自分の頭上には出さない）",
	function()
		expect(NakamaTairyoku.taishoOf(jokyo())).toEqual({ B })
		expect(NakamaTairyoku.taishoOf(jokyo({ jibunId = B }))).toEqual({ A })
	end
)

test(
	"出撃中に入ってロビーで待っている人には出さず、待っている人の画面には誰も出さない",
	function()
		local members = {
			{ userId = A, waiting = false },
			{ userId = B, waiting = false },
			{ userId = C, waiting = true },
		}
		expect(NakamaTairyoku.taishoOf(jokyo({ members = members }))).toEqual({ B })
		expect(NakamaTairyoku.taishoOf(jokyo({ members = members, jibunId = C }))).toEqual({})
	end
)

test(
	"戦闘のフェーズの外（ロビー・イベントシーン・リザルト・届く前）とイベントシーンの再生中は誰にも出さない",
	function()
		for _, phase in { "Lobby", "EventScene", "Result" } do
			expect(NakamaTairyoku.taishoOf(jokyo({ phase = phase }))).toEqual({})
		end
		expect(NakamaTairyoku.taishoOf({
			phase = nil,
			members = { { userId = A, waiting = false }, { userId = B, waiting = false } },
			jibunId = A,
			playing = false,
			jibun = false,
		})).toEqual({})
		expect(NakamaTairyoku.taishoOf(jokyo({ playing = true }))).toEqual({})
	end
)

test("パーティーにいない人（届く前に入った人など）の画面には出さない", function()
	expect(NakamaTairyoku.taishoOf(jokyo({ jibunId = C }))).toEqual({})
end)

test(
	"確認用の切り替えが入っている間だけ、自分の頭上にも出す（1人の出撃でも自分に出る）",
	function()
		local solo = { { userId = A, waiting = false } }
		expect(NakamaTairyoku.taishoOf(jokyo({ jibun = true }))).toEqual({ A, B })
		expect(NakamaTairyoku.taishoOf(jokyo({ jibun = true, members = solo }))).toEqual({ A })
		expect(NakamaTairyoku.taishoOf(jokyo({ members = solo }))).toEqual({})
		-- 切り替えが入っていても、出撃していなければ出さない
		expect(NakamaTairyoku.taishoOf(jokyo({ jibun = true, phase = "Lobby" }))).toEqual({})
	end
)

test("残りの割合は Health / MaxHealth で、倒れた人と上限が 0 の人には出さない", function()
	expect(NakamaTairyoku.wariaiOf(360, 360)).toBe(1)
	expect(NakamaTairyoku.wariaiOf(90, 360)).toBe(0.25)
	expect(NakamaTairyoku.wariaiOf(400, 360)).toBe(1)
	expect(NakamaTairyoku.wariaiOf(0, 360)).toBe(nil)
	expect(NakamaTairyoku.wariaiOf(-5, 360)).toBe(nil)
	expect(NakamaTairyoku.wariaiOf(100, 0)).toBe(nil)
	expect(NakamaTairyoku.wariaiOf(0 / 0, 360)).toBe(nil)
	expect(NakamaTairyoku.wariaiOf(100, 0 / 0)).toBe(nil)
	expect(NakamaTairyoku.wariaiOf(math.huge, math.huge)).toBe(nil)
end)

test(
	"幅は KinKyori までは Haba で、MaxDistance まで SaishoHaba へ短くし、それより遠い人には新しく出さない",
	function()
		expect(NakamaTairyoku.habaOf(0, false, PARAMS)).toBe(64)
		expect(NakamaTairyoku.habaOf(20, false, PARAMS)).toBe(64)
		expect(NakamaTairyoku.habaOf(60, false, PARAMS)).toBe(52)
		expect(NakamaTairyoku.habaOf(100, false, PARAMS)).toBe(40)
		expect(NakamaTairyoku.habaOf(100.5, false, PARAMS)).toBe(nil)
		expect(NakamaTairyoku.habaOf(0 / 0, false, PARAMS)).toBe(nil)
		-- 遠くなるほど短く、整数のピクセルになる
		local before = math.huge
		for kyori = 0, 100, 5 do
			local haba = NakamaTairyoku.habaOf(kyori, false, PARAMS) :: number
			expect(haba <= before).toBe(true)
			expect(haba == math.floor(haba)).toBe(true)
			before = haba
		end
	end
)

test(
	"出しているバーは MaxDistance + KyoriYoyu まで SaishoHaba で残し、縁で点滅させない",
	function()
		expect(NakamaTairyoku.habaOf(103, true, PARAMS)).toBe(40)
		expect(NakamaTairyoku.habaOf(105, true, PARAMS)).toBe(40)
		expect(NakamaTairyoku.habaOf(105.5, true, PARAMS)).toBe(nil)
		expect(NakamaTairyoku.habaOf(103, false, PARAMS)).toBe(nil)
		expect(NakamaTairyoku.habaOf(60, true, PARAMS)).toBe(52)
	end
)

test(
	"枠を名札と同じ所を中心にして下端にバーを置くと、バーの上端は名前の行の下端から Sukima 下になる",
	function()
		-- プレイヤーの名札の枠は高さ 28（Appearance.attachNameTag）で、名前の行は枠の全部
		local nafuda = 28
		local waku = NakamaTairyoku.wakuTakasaOf(nafuda, PARAMS)
		expect(waku).toBe(40)
		-- 枠の中心からの下向きのピクセル
		local barTop = waku / 2 - PARAMS.Takasa
		expect(barTop).toBe(nafuda / 2 + PARAMS.Sukima)
		expect(waku / 2).toBe(nafuda / 2 + PARAMS.Sukima + PARAMS.Takasa)
	end
)

test(
	"バーの枠はカメラの側へ Temae 寄せ、カメラの近くでは距離の半分までにする",
	function()
		expect(NakamaTairyoku.temaeOf(60, PARAMS)).toBe(2)
		expect(NakamaTairyoku.temaeOf(4, PARAMS)).toBe(2)
		expect(NakamaTairyoku.temaeOf(3, PARAMS)).toBe(1.5)
		expect(NakamaTairyoku.temaeOf(0, PARAMS)).toBe(0)
		expect(NakamaTairyoku.temaeOf(0 / 0, PARAMS)).toBe(0)
		-- 頭（大きさ約 1.2 の中心から前の面まで約 0.6）と体の前の面より手前へ出す
		expect(Config.NakamaTairyoku.Temae > 1).toBe(true)
	end
)

test(
	"減った分は ZanzoMachi 秒の残像として残してから、ZanzoHayasa で今の残りまで縮める",
	function()
		local state = NakamaTairyoku.newZanzo(1)
		expect(state).toEqual({ wariai = 1, zanzo = 1, machi = 0 })
		-- 減らないうちは残像なし
		state = susumeru(state, 1, 0.125, 3)
		expect(state).toEqual({ wariai = 1, zanzo = 1, machi = 0 })
		-- 1 → 0.7 に減った
		state = NakamaTairyoku.stepZanzo(state, 0.7, 0.125, PARAMS)
		expect(state).toEqual({ wariai = 0.7, zanzo = 1, machi = 0.5 })
		-- 待ちの 0.5 秒は残す
		state = susumeru(state, 0.7, 0.125, 4)
		expect(state).toEqual({ wariai = 0.7, zanzo = 1, machi = 0 })
		-- 待ちの後は 1 秒でバーの長さぶん縮める
		state = NakamaTairyoku.stepZanzo(state, 0.7, 0.125, PARAMS)
		expect(state.zanzo).toBe(0.875)
		state = NakamaTairyoku.stepZanzo(state, 0.7, 0.125, PARAMS)
		expect(state.zanzo).toBe(0.75)
		-- 今の残りで止まる
		state = susumeru(state, 0.7, 0.125, 3)
		expect(state).toEqual({ wariai = 0.7, zanzo = 0.7, machi = 0 })
	end
)

test("待ちを終えたフレームの残りの秒数から縮め始める", function()
	local state = NakamaTairyoku.stepZanzo(NakamaTairyoku.newZanzo(1), 0.5, 0.125, PARAMS)
	state = susumeru(state, 0.5, 0.125, 3)
	expect(state.machi).toBe(0.125)
	-- 0.25 秒のうち 0.125 秒で待ちを終え、残りの 0.125 秒だけ縮める
	state = NakamaTairyoku.stepZanzo(state, 0.5, 0.25, PARAMS)
	expect(state).toEqual({ wariai = 0.5, zanzo = 0.875, machi = 0 })
end)

test("続けて減ったら待ちを取り直し、残像は最初に減る前の残りから縮める", function()
	local state = NakamaTairyoku.newZanzo(1)
	state = NakamaTairyoku.stepZanzo(state, 0.8, 0.125, PARAMS)
	state = susumeru(state, 0.8, 0.125, 3)
	expect(state.machi).toBe(0.125)
	state = NakamaTairyoku.stepZanzo(state, 0.5, 0.125, PARAMS)
	expect(state).toEqual({ wariai = 0.5, zanzo = 1, machi = 0.5 })
end)

test(
	"回復して残像より多くなったら残像を今の残りにそろえ、残像より少ない回復では残像を残す",
	function()
		local state = NakamaTairyoku.newZanzo(1)
		state = NakamaTairyoku.stepZanzo(state, 0.4, 0.125, PARAMS)
		state = NakamaTairyoku.stepZanzo(state, 0.6, 0.125, PARAMS)
		expect(state.wariai).toBe(0.6)
		expect(state.zanzo).toBe(1)
		state = NakamaTairyoku.stepZanzo(state, 1, 0.125, PARAMS)
		expect(state).toEqual({ wariai = 1, zanzo = 1, machi = 0 })
	end
)

test(
	"確認用の文は UserId の順に残りと残像の百分率を並べ、出していない相手は「-」",
	function()
		expect(NakamaTairyoku.describe({})).toBe("")
		expect(NakamaTairyoku.describe({
			{ userId = B, wariai = 0.75, zanzo = 0.9 },
			{ userId = A, wariai = 1, zanzo = 1 },
			{ userId = C },
		})).toBe("Player/101:100,Player/202:75/90,Player/303:-")
		-- 残像が残りと同じ百分率に丸まるなら書かない
		expect(NakamaTairyoku.describe({ { userId = A, wariai = 0.5, zanzo = 0.501 } })).toBe("Player/101:50")
		expect(NakamaTairyoku.describe({ { userId = -1, wariai = 0.333 } })).toBe("Player/-1:33")
	end
)

test(
	"窓口の切り替えは on・off（大文字と小文字は問わない）と真偽値を読み、ほかは読まない",
	function()
		expect(NakamaTairyoku.parseJibun("on")).toBe(true)
		expect(NakamaTairyoku.parseJibun("OFF")).toBe(false)
		expect(NakamaTairyoku.parseJibun(true)).toBe(true)
		expect(NakamaTairyoku.parseJibun(false)).toBe(false)
		expect(NakamaTairyoku.parseJibun("auto")).toBe(nil)
		expect(NakamaTairyoku.parseJibun(nil)).toBe(nil)
		expect(NakamaTairyoku.parseJibun(1)).toBe(nil)
	end
)

test(
	"仲間のバーは上忍と首領の個体の体力バー（幅 100・高さ 8）より細く短く、名札（見せる距離 120）より手前で消す",
	function()
		local p = Config.NakamaTairyoku
		expect(p.Takasa < 8).toBe(true)
		expect(p.Haba < 100).toBe(true)
		expect(p.SaishoHaba > 0 and p.SaishoHaba <= p.Haba).toBe(true)
		expect(p.KinKyori < p.MaxDistance).toBe(true)
		expect(p.MaxDistance + p.KyoriYoyu < 120).toBe(true)
		expect(p.ZanzoMachi >= 0 and p.ZanzoHayasa > 0).toBe(true)
	end
)

test(
	"コントローラーの名札の既定の位置と高さは名札（Appearance.attachNameTag）と同じで、バーは壁越しに見せず、窓口と同じ切り替えを読む",
	function()
		local controller = testkit.readFile("src/client/Controllers/NakamaTairyokuController.luau") :: string
		local appearance = testkit.readFile("src/shared/Appearance.luau") :: string
		local service = testkit.readFile("src/server/Services/PlayerService.luau") :: string
		expect(controller ~= nil and appearance ~= nil and service ~= nil).toBe(true)
		local function mustFind(source: string, text: string, label: string)
			if not string.find(source, text, 1, true) then
				error(`{label} に「{text}」が無い`)
			end
		end
		-- 名札の中心の高さ（StudsOffset）と枠の高さ（28）
		mustFind(appearance, "tag.StudsOffset = Vector3.new(0, 2.4, 0)", "Appearance.luau")
		mustFind(appearance, "tag.Size = UDim2.fromOffset(160, 28)", "Appearance.luau")
		-- 上忍と首領の個体の体力バーの幅と高さ（仲間のバーはこれより細く短い。上の値の検査）
		mustFind(appearance, "local BAR_WIDTH = 100", "Appearance.luau")
		mustFind(appearance, "local BAR_HEIGHT = 8", "Appearance.luau")
		mustFind(controller, "local NAFUDA_OFFSET = Vector3.new(0, 2.4, 0)", "NakamaTairyokuController.luau")
		mustFind(controller, "local NAFUDA_TAKASA = 28", "NakamaTairyokuController.luau")
		-- 壁越しの常時の表示はしない
		mustFind(controller, "AlwaysOnTop = false", "NakamaTairyokuController.luau")
		-- 体力はサーバーが決めた Humanoid の値を読む
		mustFind(
			controller,
			"NakamaTairyoku.wariaiOf(humanoid.Health, humanoid.MaxHealth)",
			"NakamaTairyokuController.luau"
		)
		-- 窓口が書く切り替えと、コントローラーが読む切り替えは同じ Attribute
		mustFind(service, "player:SetAttribute(NakamaTairyoku.JIBUN_ATTRIBUTE", "PlayerService.luau")
		mustFind(
			controller,
			"player:GetAttribute(NakamaTairyoku.JIBUN_ATTRIBUTE) == true",
			"NakamaTairyokuController.luau"
		)
	end
)

test(
	"カメラの側へ寄せる向きは、標準のカメラの更新の後（描画の前）にも書き直し、1フレーム前のカメラの向きのまま描かない",
	function()
		local controller = testkit.readFile("src/client/Controllers/NakamaTairyokuController.luau") :: string
		expect(controller ~= nil).toBe(true)
		local function mustFind(text: string)
			if not string.find(controller, text, 1, true) then
				error(`NakamaTairyokuController.luau に「{text}」が無い`)
			end
		end
		-- Heartbeat は描画の後に回るので、そこで寄せた向きは次の描画のカメラより1フレーム古い（ガードのカメラ合わせで
		-- バーが名前の行から外れる）。標準のカメラ（RenderPriority.Camera）の後で、出しているバーをすべて寄せ直す
		mustFind("RunService:BindToRenderStep(BAR_NAME, Enum.RenderPriority.Camera.Value + 1, yoseNaoshi)")
		mustFind("yose(bar, bar.billboard.StudsOffset, worldOffset, camera)")
		-- 背面の Studio でも値を確かめられるよう、出し入れと残像は Heartbeat のまま
		mustFind("RunService.Heartbeat:Connect(update)")
	end
)

test(
	"カメラの側への寄せは頭の向きに直して書き、StudsOffsetWorldSpace が頭の向きで回ってバーが名前の行から外れないようにする",
	function()
		local controller = testkit.readFile("src/client/Controllers/NakamaTairyokuController.luau") :: string
		local appearance = testkit.readFile("src/shared/Appearance.luau") :: string
		expect(controller ~= nil and appearance ~= nil).toBe(true)
		local function mustFind(source: string, text: string, label: string)
			if not string.find(source, text, 1, true) then
				error(`{label} に「{text}」が無い`)
			end
		end
		-- StudsOffsetWorldSpace は Adornee（頭の部品・頭の骨）の向きで回してから足される（2026-10-30 の Studio。骨の体の刃は
		-- 立っているだけでバーが名前の左上へ、横を向いた R15 の酉花は右上へ外れた）。名札の中心もその向きで回して求め、
		-- ワールドで求めた寄せは頭の向きに直す
		mustFind(
			controller,
			"bar.billboard.StudsOffsetWorldSpace = worldOffset + frame:VectorToObjectSpace(temae)",
			"NakamaTairyokuController.luau"
		)
		mustFind(controller, "frame:VectorToWorldSpace(worldOffset)", "NakamaTairyokuController.luau")
		mustFind(controller, "Appearance.headCFrameOf(head)", "NakamaTairyokuController.luau")
		-- 骨は名札の位置と同じく今のモーションを当てた向き、R15 は頭の部品の CFrame
		mustFind(appearance, "return head.TransformedWorldCFrame\n", "Appearance.luau")
	end
)
