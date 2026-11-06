--!strict
-- 案 HozonKakunin（未採用）の隔離モック（#150 の PM判断 2026-11-06 11:45）。本物の DataStore にも PlayerStore にも触らない。
-- PlayerStoreGenkai.spec.luau と同じ履歴（応答失敗→別の入室 7・8・9 件→やり直し、旧版の書き込み、閉じる）を、
-- 今の HozonRireki と並べて流す。入室の側（PlayerStore の代わり）は下の kaku の数行だけで、1 回の書き込みを
-- ok（書けた）・mae（変換の関数が呼ばれずに失敗）・chuu（関数は呼ばれたが書けずに失敗）・ato（書けた後に応答が失敗）で起こす

local Config = require("../../src/shared/Config")
local HozonKakunin = require("./HozonKakunin")
local HozonRireki = require("../../src/shared/HozonRireki")
local Tokugi = require("../../src/shared/Tokugi")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

local SPEC = { new = Tokugi.new, normalize = Tokugi.normalize, apply = Tokugi.apply }
local KENSU = Config.PlayerStore.RirekiKensu
local YONHON = { character = "Jin", makimono = 4 }
local IPPON = { character = "Jin", makimono = 1 }

type Mode = "ok" | "mae" | "chuu" | "ato"

-- 1 人の鍵の本体（saved）と保留の鍵（horyu）
local function newWorld(saved: any)
	return { saved = saved, horyu = nil :: any }
end

local function oboeta(makimono: number): any
	return { version = Tokugi.VERSION, characters = { Jin = { makimono = makimono, tokugi = { "Goriki1" } } } }
end

local function maki(data: any): number
	return Tokugi.recordOf(Tokugi.normalize(data) :: Tokugi.Data, "Jin").makimono
end

-- 入室。読み込みで見た系列と記録を覚える。joutai は本人に見せる様子
-- hozonzumi 保存済み / mihozon 未保存（書けていないと確か） / kakuninchuu 確認中（書けたか分からない） / youkakunin 要確認（止めた）
local function nyushitsu(world: any, id: string): any
	return {
		id = id,
		from = 0,
		upto = 0,
		pending = {},
		mita = HozonKakunin.readJun(world.saved),
		mitaBase = SPEC.normalize(world.saved),
		horyuZumi = false,
		horyu = {},
		joutai = if type(world.horyu) == "table" and #world.horyu > 0 then "youkakunin" else "hozonzumi",
	}
end

-- 溜めた変更を 1 回書く（PlayerStore の save の代わり）。horyuMode は保留の鍵の書き込みの結果
local function kaku(world: any, se: any, mode: Mode?, horyuMode: Mode?): HozonKakunin.Hantei?
	local m = mode or "ok"
	if #se.pending == 0 then
		return nil
	end
	if m == "mae" then
		-- 書いていないと確か。不確かな分は増やさない
		se.joutai = if se.upto > se.from then "kakuninchuu" else "mihozon"
		return nil
	end
	local k = {
		id = se.id,
		from = se.from,
		upto = se.upto,
		mita = se.mita,
		mitaBase = se.mitaBase,
		horyuZumi = se.horyuZumi,
	}
	local written, hantei, katazuke = HozonKakunin.kaku(SPEC, world.saved, k, se.pending, KENSU)
	if written == nil then
		-- 判じられない。当てずに、先に保留の鍵へ書く（旧版はこの鍵を知らないので消さない）
		if horyuMode == "mae" then
			se.joutai = "kakuninchuu"
			return hantei
		end
		world.horyu = HozonKakunin.horyuNi(world.horyu, {
			id = se.id,
			kara = se.from,
			made = se.upto,
			riyu = hantei.riyu,
			henko = table.move(se.pending, 1, se.upto - se.from, 1, {}),
		})
		se.horyuZumi = true
		return kaku(world, se, m)
	end
	if m ~= "chuu" then
		world.saved = written
	end
	if m ~= "ok" then
		-- 変換の関数は呼ばれたが、書けたか分からない。確かだった入室は、関数で見た値を次の判じの元にする
		if se.upto <= se.from then
			se.mita, se.mitaBase = hantei.mitaNow, hantei.baseNow
		end
		se.upto = math.max(se.upto, se.from + katazuke)
		se.joutai = "kakuninchuu"
		return hantei
	end
	local held = if se.horyuZumi then se.upto - se.from else 0
	for index = 1, held do
		table.insert(se.horyu, se.pending[index])
	end
	se.from += katazuke
	se.upto = se.from
	se.pending = table.move(se.pending, katazuke + 1, #se.pending, 1, {})
	se.mita, se.mitaBase = HozonKakunin.readJun(written), SPEC.normalize(written)
	se.horyuZumi = false
	se.joutai = if #se.pending > 0 then "mihozon" elseif #se.horyu > 0 then "youkakunin" else "hozonzumi"
	return hantei
end

local function ukeru(se: any, change: any)
	table.insert(se.pending, change)
end

-- 同じ鍵へ別の入室（ほかのサーバー）が count 件、巻物を 1 本ずつ足して書いて抜ける（案の版）
local function hokaNoNyushitsu(world: any, count: number)
	for index = 1, count do
		local other = nyushitsu(world, `B{index}`)
		ukeru(other, IPPON)
		kaku(world, other)
	end
end

-- jun を知らない前の版（5e6a686 より前）が書く
local function maeNoHanGaKaku(world: any, change: any)
	world.saved = Tokugi.apply(Tokugi.normalize(world.saved) or Tokugi.new(), change)
end

-- 今の main の版（rireki だけ）の別の入室が書く。jun と各入室の s を消す
local function imaNoHanGaKaku(world: any, id: string, change: any)
	world.saved = HozonRireki.applyOnce(SPEC, world.saved, id, 0, { change }, KENSU)
end

-- A が巻物 4 本を受け、mode で失敗した世界（巻物 5 本、系列のある記録から始める）
local function fuseiKaraHajimeru(mode: Mode)
	local world = newWorld(nil)
	local first = nyushitsu(world, "Z")
	ukeru(first, { character = "Jin", makimono = 5 })
	kaku(world, first)
	local a = nyushitsu(world, "A")
	ukeru(a, YONHON)
	kaku(world, a, mode)
	return world, a
end

test(
	"未実行: 変換の関数が呼ばれずに失敗した分は確かに書けておらず、やり直しで 1 回だけ入る",
	function()
		local world, a = fuseiKaraHajimeru("mae")
		expect(a.joutai).toBe("mihozon")
		expect(a.upto).toBe(0)
		expect(maki(world.saved)).toBe(5)
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("kakujitsu")
		expect(maki(world.saved)).toBe(9)
		expect(a.joutai).toBe("hozonzumi")
	end
)

test(
	"呼ばれたが書けていない: 関数が呼ばれたことを成功にせず確認中にし、やり直しで確かめて 1 回だけ入る",
	function()
		local world, a = fuseiKaraHajimeru("chuu")
		expect(a.joutai).toBe("kakuninchuu")
		expect(maki(world.saved)).toBe(5)
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.kind).toBe("Kakutei")
		expect(hantei.riyu).toBe("ochinashi")
		expect(maki(world.saved)).toBe(9)
		expect(a.joutai).toBe("hozonzumi")
	end
)

test(
	"書込成功後の応答失敗: やり直しで履歴から当て済みと分かり、二重にしない",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		expect(a.joutai).toBe("kakuninchuu")
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("rireki")
		expect(maki(world.saved)).toBe(9)
		expect(a.joutai).toBe("hozonzumi")
		expect(world.horyu).toBe(nil)
	end
)

test(
	"応答失敗→別の入室 RirekiKensu − 1 件→やり直し: 履歴で分かり 1 回だけ（今の版と同じ）",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		hokaNoNyushitsu(world, KENSU - 1)
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("rireki")
		expect(maki(world.saved)).toBe(5 + 4 + KENSU - 1)
	end
)

for _, count in { KENSU, 9 } do
	test(
		`応答失敗→別の入室 {count} 件→やり直し: 今の版は二重、案は当てずに要確認で残す`,
		function()
			-- 今の版。A の 4 本が履歴から落ち、もう一度入る
			local now = newWorld(oboeta(5))
			imaNoHanGaKaku(now, "A", YONHON)
			for index = 1, count do
				imaNoHanGaKaku(now, `B{index}`, IPPON)
			end
			expect(HozonRireki.appliedOf(now.saved, "A")).toBe(0)
			now.saved = HozonRireki.applyOnce(SPEC, now.saved, "A", 0, { YONHON }, KENSU)
			expect(maki(now.saved)).toBe(5 + 4 + count + 4)

			local world, a = fuseiKaraHajimeru("ato")
			hokaNoNyushitsu(world, count)
			ukeru(a, IPPON)
			local hantei = kaku(world, a) :: HozonKakunin.Hantei
			expect(hantei.kind).toBe("Fumei")
			expect(hantei.riyu).toBe("ochi")
			-- 保留の後の 1 本（確かな分）は、続く書き込みで落とさず入る
			expect(a.joutai).toBe("mihozon")
			kaku(world, a)
			expect(maki(world.saved)).toBe(5 + 4 + count + 1)
			expect(a.joutai).toBe("youkakunin")
			expect(#a.horyu).toBe(1)
			expect(#world.horyu).toBe(1)
			expect(world.horyu[1].riyu).toBe("ochi")
			expect(world.horyu[1].henko).toEqual({ YONHON })
		end
	)
end

test(
	"呼ばれたが書けていない→別の入室 9 件: 書けていないかもしれないが判じられず、要確認で残す（落とさない）",
	function()
		local world, a = fuseiKaraHajimeru("chuu")
		hokaNoNyushitsu(world, 9)
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("ochi")
		-- 本体には入っていない。保留の鍵に 4 本が残る
		expect(maki(world.saved)).toBe(5 + 9)
		expect(world.horyu[1].henko).toEqual({ YONHON })
		expect(a.joutai).toBe("youkakunin")
	end
)

test(
	"応答失敗→旧版の書き込み: 系列が消えたと分かり、二重にせず要確認で残す（今の版は二重）",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		maeNoHanGaKaku(world, IPPON)
		expect(HozonKakunin.readJun(world.saved)).toBe(nil)
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("kyuhan")
		expect(maki(world.saved)).toBe(10)
		expect(a.joutai).toBe("youkakunin")
	end
)

test(
	"応答失敗→今の main の版の書き込み: jun は消えるが rireki の A は残り、履歴で分かって 1 回だけ",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		imaNoHanGaKaku(world, "M", IPPON)
		expect(HozonKakunin.readJun(world.saved)).toBe(nil)
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("rireki")
		expect(maki(world.saved)).toBe(10)
	end
)

test(
	"応答失敗→今の main の版が 8 件書く: A が履歴から落ち、jun も無いので要確認で残す",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		for index = 1, KENSU do
			imaNoHanGaKaku(world, `M{index}`, IPPON)
		end
		local hantei = kaku(world, a) :: HozonKakunin.Hantei
		expect(hantei.riyu).toBe("kyuhan")
		expect(maki(world.saved)).toBe(5 + 4 + KENSU)
	end
)

test(
	"今までの記録（jun なし）の最初の書き込みが不確か: 誰も書いていなければ確かめられ、間に書かれたら要確認",
	function()
		-- 書けていた
		local world = newWorld(oboeta(5))
		local a = nyushitsu(world, "A")
		ukeru(a, YONHON)
		kaku(world, a, "ato")
		expect((kaku(world, a) :: HozonKakunin.Hantei).riyu).toBe("rireki")
		expect(maki(world.saved)).toBe(9)
		-- 書けていなかった
		world = newWorld(oboeta(5))
		a = nyushitsu(world, "A")
		ukeru(a, YONHON)
		kaku(world, a, "chuu")
		expect((kaku(world, a) :: HozonKakunin.Hantei).riyu).toBe("kawaranai")
		expect(maki(world.saved)).toBe(9)
		-- 書けていなかったが、間に旧版が書いた
		world = newWorld(oboeta(5))
		a = nyushitsu(world, "A")
		ukeru(a, YONHON)
		kaku(world, a, "chuu")
		maeNoHanGaKaku(world, IPPON)
		expect((kaku(world, a) :: HozonKakunin.Hantei).riyu).toBe("kyuhan")
		expect(maki(world.saved)).toBe(6)
	end
)

test(
	"要確認はやり直しを止め、旧版が本体を書いても保留の鍵に残り、次の入室でも本人に見える",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		hokaNoNyushitsu(world, 9)
		kaku(world, a)
		-- やり直しても重ねない（溜めた変更が無いので書かない）
		expect(kaku(world, a)).toBe(nil)
		expect(#world.horyu).toBe(1)
		maeNoHanGaKaku(world, IPPON)
		expect(#world.horyu).toBe(1)
		-- 次の入室は保留の鍵を読んで「要確認 1 件」を出す（寿命で捨てない）
		local tsugi = nyushitsu(world, "A2")
		expect(tsugi.joutai).toBe("youkakunin")
	end
)

test(
	"保留の鍵の書き込みが失敗したら確認中のまま当てず、書けるまで本体の件数を進めない",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		hokaNoNyushitsu(world, 9)
		local before = maki(world.saved)
		kaku(world, a, "ok", "mae")
		expect(a.joutai).toBe("kakuninchuu")
		expect(world.horyu).toBe(nil)
		expect(maki(world.saved)).toBe(before)
		kaku(world, a)
		expect(#world.horyu).toBe(1)
		expect(a.joutai).toBe("youkakunin")
	end
)

test(
	"保留の後の本体の書き込みが応答失敗でも、保留を重ねず、後の変更は別に 1 回だけ入る",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		hokaNoNyushitsu(world, 9)
		ukeru(a, IPPON)
		kaku(world, a, "ato")
		expect(#world.horyu).toBe(1)
		kaku(world, a)
		kaku(world, a)
		expect(#world.horyu).toBe(1)
		expect(maki(world.saved)).toBe(5 + 4 + 9 + 1)
		expect(a.joutai).toBe("youkakunin")
	end
)

test(
	"人が決める: 当てると決めた保留は新しい変更として 1 回だけ入り、保留の鍵から消える",
	function()
		local world, a = fuseiKaraHajimeru("chuu")
		hokaNoNyushitsu(world, 9)
		kaku(world, a)
		local list, item = HozonKakunin.kaiketsu(world.horyu, "A", 0)
		world.horyu = list
		expect(#world.horyu).toBe(0)
		local sapoto = nyushitsu(world, "S")
		for _, change in (item :: HozonKakunin.Horyu).henko do
			ukeru(sapoto, change)
		end
		kaku(world, sapoto)
		expect(maki(world.saved)).toBe(5 + 9 + 4)
	end
)

test(
	"限界: 書けないままサーバーが閉じると、確かな分も不確かな分も残せない（保留の鍵にも書けない）",
	function()
		local world, a = fuseiKaraHajimeru("ato")
		ukeru(a, IPPON)
		-- 閉じる間（TojiruMachi 秒）の書き込みが全部 DataStore の手前で失敗する
		for _ = 1, 3 do
			kaku(world, a, "mae")
		end
		expect(a.joutai).toBe("kakuninchuu")
		-- 書けていた 4 本は本体にあるが、この入室は確かめられないまま消え、後の 1 本は失われる
		expect(maki(world.saved)).toBe(9)
		expect(world.horyu).toBe(nil)
	end
)
