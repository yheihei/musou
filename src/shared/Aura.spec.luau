--!strict
local Aura = require("./Aura")
local Config = require("./Config")
local HeitanSetsudan = require("./HeitanSetsudan")
local Sounds = require("./Sounds")
local testkit = require("@testkit")

local test, expect = testkit.test, testkit.expect

-- 体の大きさの例（足の裏から頭頂までの高さ atama と、HumanoidRootPart の中心から足の裏までの深さ ashi）
local KARADA = {
	{ atama = 5, ashi = 3 },
	{ atama = 5.5, ashi = 2.75 },
	{ atama = 3.85, ashi = 2.1 },
	-- 上限を超える体（持ち上げた武器まで測った時）は上限に収める
	{ atama = 14, ashi = 3 },
}

test(
	"兵站切断の見た目は前と同じ: 種類の表の値は、前の HeitanSetsudanController の定数と HeitanSetsudan 節の値そのまま（#101）",
	function()
		local teigi = Aura.teigiOf("HeitanSetsudan") :: Aura.Teigi
		-- タグは今までどおり（サーバーの HeitanSetsudanService・JoninKotaiService・EnemyService が付ける）
		expect(teigi.tag).toBe(HeitanSetsudan.TAG)
		expect(Aura.tagOf("HeitanSetsudan")).toBe("HeitanSetsudan")
		-- 前のコントローラの定数（HIKARI_IRO・HIKARI_FUCHI_IRO・HIKARI_TOMEI・HIKARI_FUCHI_TOMEI・OBI_IRO・OBI_MOYO・OBI_HAYASA・
		-- OBI_HIKARI・OBI_MAE_SHUYAKU・OBI_MAE_GENIN・TSUBU_RATE・TSUBU_TRANSPARENCY・TSUBU_IRO・粒の終わりの大きさ 0.2）
		expect(teigi.hikariIro).toEqual({ 84, 100, 150 })
		expect(teigi.fuchiIro).toEqual({ 178, 192, 235 })
		expect(teigi.hikariTomei).toBe(0.45)
		expect(teigi.fuchiTomei).toBe(0)
		expect(teigi.obiIro).toEqual({ 150, 165, 215 })
		expect(teigi.obiMoyo).toBe(2.2)
		expect(teigi.obiHayasa).toBe(0.9)
		expect(teigi.obiHikari).toBe(0.25)
		expect(teigi.obiMaeShuyaku).toBe(3)
		expect(teigi.obiMaeGenin).toBe(1)
		expect(teigi.tsubuTexture).toBe("rbxasset://textures/particles/smoke_main.dds")
		expect(teigi.tsubuIro).toEqual({ 165, 180, 230 })
		-- 粒の色は消えるまで同じ
		expect(teigi.tsubuIroSaki).toEqual({ 165, 180, 230 })
		expect(teigi.tsubuHikari).toBe(0.25)
		expect(teigi.tsubuRate).toBe(18)
		expect(teigi.tsubuTomei).toEqual({ { 0, 1 }, { 0.2, 0.35 }, { 0.7, 0.45 }, { 1, 1 } })
		expect(teigi.tsubuSizeSaki).toBe(0.2)
		-- 帯の幅と透明度・粒の形は HeitanSetsudan 節の値（表では省いてある）
		local k = Config.HeitanSetsudan
		expect(teigi.obiHabaUe).toBe(k.ObiHabaUe)
		expect(teigi.obiHabaShita).toBe(k.ObiHabaShita)
		expect(teigi.obiTomeiShuyaku).toBe(k.ObiTomeiShuyaku)
		expect(teigi.obiTomeiGenin).toBe(k.ObiTomeiGenin)
		expect(teigi.tsubuSize).toBe(k.TsubuSize)
		expect({ teigi.tsubuSpeedMin, teigi.tsubuSpeedMax }).toEqual({ k.TsubuSpeedMin, k.TsubuSpeedMax })
		expect({ teigi.tsubuLifeMin, teigi.tsubuLifeMax }).toEqual({ k.TsubuLifeMin, k.TsubuLifeMax })
		expect(teigi.tsubuSpread).toBe(k.TsubuSpread)
		expect(teigi.tsubuGravity).toBe(k.TsubuGravity)
		-- 向きは下（頭から足元へ流れ、粒は下へ落ちる）。頭より上に伸ばさない。枠は先に取らない
		expect(teigi.ue).toBe(false)
		expect(teigi.ueNobi).toBe(0)
		expect(teigi.saki).toBe(false)
		expect(Aura.obiHayasaOf(teigi)).toBe(0.9)
		expect(Aura.tsubuKasokuOf(teigi)).toBe(-k.TsubuGravity)
		-- 粒の数は画質で変えない（前と同じ 18）
		expect(Aura.tsubuRateOf(teigi, false)).toBe(18)
		expect(Aura.tsubuRateOf(teigi, true)).toBe(18)
		-- 形は HeitanSetsudan.auraKeiOf と同じ（頭より上に煙を立てない）
		for _, karada in KARADA do
			local kei = Aura.keiOf(teigi, karada.atama, karada.ashi)
			expect(kei).toEqual(HeitanSetsudan.auraKeiOf(karada.atama, karada.ashi))
			expect(kei.ueY).toBe(kei.takasa - karada.ashi)
		end
		-- 枠の順は体の順のまま
		for _, juni in HeitanSetsudan.JUNI do
			expect(Aura.juniOf(teigi, juni)).toBe(juni)
		end
	end
)

test(
	"強敵のオーラは、白の芯に浅葱の縁が足元から頭の上へ立ちのぼる。兵站切断と逆の向きで、色も別（#331）",
	function()
		local teigi = Aura.teigiOf("Kyoteki") :: Aura.Teigi
		local setsudan = Aura.teigiOf("HeitanSetsudan") :: Aura.Teigi
		-- タグは兵站切断と別
		expect(teigi.tag).toBe("AuraKyoteki")
		expect(teigi.tag ~= setsudan.tag).toBe(true)
		-- 向きは上: 帯の模様は足元から頭へ流れ、粒は足元から上へ加速する
		expect(teigi.ue).toBe(true)
		expect(Aura.obiHayasaOf(teigi) < 0).toBe(true)
		expect(Aura.tsubuKasokuOf(teigi) > 0).toBe(true)
		-- 兵站切断より速く流れ、濃く、明るい
		expect(teigi.obiHayasa > setsudan.obiHayasa).toBe(true)
		expect(teigi.obiHikari > setsudan.obiHikari).toBe(true)
		expect(teigi.tsubuRate > setsudan.tsubuRate).toBe(true)
		local function saishoTomei(oresen: { { number } }): number
			local saisho = 1
			for _, ten in oresen do
				saisho = math.min(saisho, ten[2])
			end
			return saisho
		end
		expect(saishoTomei(teigi.obiTomeiShuyaku) < saishoTomei(setsudan.obiTomeiShuyaku)).toBe(true)
		-- 芯（塗り）は白: 3 色とも明るい。縁は浅葱（青緑）: 緑と青が強く、赤が弱い
		for _, value in teigi.hikariIro do
			expect(value >= 230).toBe(true)
		end
		local aka, midori, ao = teigi.fuchiIro[1], teigi.fuchiIro[2], teigi.fuchiIro[3]
		expect(midori >= 180 and ao >= 180 and aka <= 110).toBe(true)
		expect(math.abs(midori - ao) <= 30).toBe(true)
		-- 紫（風魔の下忍・幻の煙。赤と青が強く緑が弱い）・鬼神化の赤・毒の緑・兵站切断の青灰とは別の色
		expect(aka < midori).toBe(true)
		expect(ao > 150).toBe(true)
		expect(teigi.fuchiIro[1] ~= setsudan.fuchiIro[1]).toBe(true)
		-- 粒は白く出て、浅葱になって消える
		for _, value in teigi.tsubuIro do
			expect(value >= 230).toBe(true)
		end
		expect(teigi.tsubuIroSaki).toEqual(teigi.fuchiIro)
		-- 形: 帯の上端は頭頂より上、粒は足元から出る
		for _, karada in KARADA do
			local kei = Aura.keiOf(teigi, karada.atama, karada.ashi)
			local atamaY = kei.takasa - karada.ashi
			expect(kei.ueY).toBe(atamaY + teigi.ueNobi)
			expect(kei.ueY > atamaY).toBe(true)
			expect(kei.shitaY).toBe(-karada.ashi)
			expect(kei.tsubuY < 0).toBe(true)
			expect(kei.tsubuY >= kei.shitaY).toBe(true)
			-- 上は細く、足元は広い（炎の形）
			expect(kei.habaUe < kei.habaShita).toBe(true)
		end
	end
)

test(
	"粒は、低い画質の設定と重い端末で少ないほうの数にする。0 にはしない（低画質でもオーラと分かる量は残す）",
	function()
		local teigi = Aura.teigiOf("Kyoteki") :: Aura.Teigi
		expect(Aura.tsubuRateOf(teigi, false)).toBe(teigi.tsubuRate)
		expect(Aura.tsubuRateOf(teigi, true)).toBe(teigi.tsubuRateHikui)
		expect(teigi.tsubuRateHikui < teigi.tsubuRate).toBe(true)
		expect(teigi.tsubuRateHikui > 0).toBe(true)
		-- 重い端末は画質によらず少ないほう
		expect(Aura.hikuiKa(true, 0)).toBe(true)
		expect(Aura.hikuiKa(true, 10)).toBe(true)
		-- 画質の設定（1〜10。0 は自動で分からない）が HikuiGashitsu 以下なら少ないほう
		expect(Config.Aura.HikuiGashitsu).toBe(3)
		expect(Aura.hikuiKa(false, 0)).toBe(false)
		for gashitsu = 1, 10 do
			expect(Aura.hikuiKa(false, gashitsu)).toBe(gashitsu <= 3)
		end
		-- 現れの演出の粒も同じ
		local araware = Aura.arawareOf("Kitsunebi") :: Config.AuraAraware
		expect(Aura.arawareTsubuOf(araware, false)).toBe(araware.TsubuKazu)
		expect(Aura.arawareTsubuOf(araware, true)).toBe(araware.TsubuKazuHikui)
		expect(araware.TsubuKazuHikui > 0 and araware.TsubuKazuHikui < araware.TsubuKazu).toBe(true)
	end
)

test(
	"1 つの体に 2 種類が付いたら、Yusen の大きいほうだけを出す（強敵が兵站切断の区域にいても強敵のオーラ）",
	function()
		expect(Aura.erabu({})).toBe(nil)
		expect(Aura.erabu({ "HeitanSetsudan" })).toBe("HeitanSetsudan")
		expect(Aura.erabu({ "Kyoteki" })).toBe("Kyoteki")
		expect(Aura.erabu({ "HeitanSetsudan", "Kyoteki" })).toBe("Kyoteki")
		expect(Aura.erabu({ "Kyoteki", "HeitanSetsudan" })).toBe("Kyoteki")
		-- 表に無い種類は数えない
		expect(Aura.erabu({ "Inai" })).toBe(nil)
		expect(Aura.erabu({ "Inai", "HeitanSetsudan" })).toBe("HeitanSetsudan")
		expect(Aura.teigiOf("Inai")).toBe(nil)
		expect(Aura.teigiOf(nil)).toBe(nil)
		expect(Aura.tagOf("Inai")).toBe(nil)
		expect(Aura.tagOf(nil)).toBe(nil)
		-- 同じ Yusen なら名前の順で先（並びの順によらない）
		local hyo: any = table.clone(Config.Aura)
		hyo.Shurui = {
			B = table.clone(Config.Aura.Shurui.HeitanSetsudan),
			A = table.clone(Config.Aura.Shurui.HeitanSetsudan),
		}
		expect(Aura.erabu({ "B", "A" }, hyo)).toBe("A")
		expect(Aura.erabu({ "A", "B" }, hyo)).toBe("A")
		expect(Aura.shuruiList()).toEqual({ "HeitanSetsudan", "Kyoteki" })
	end
)

test(
	"全身の縁取りの枠は種類をまたいで 1 つの予算で、強敵 1 体を自分・将より先に取る。枠の数の上限は今のまま",
	function()
		local kyoteki = Aura.teigiOf("Kyoteki") :: Aura.Teigi
		local setsudan = Aura.teigiOf("HeitanSetsudan") :: Aura.Teigi
		expect(kyoteki.saki).toBe(true)
		local JUNI = HeitanSetsudan.JUNI
		-- 強敵は将の体でも、自分（1）より前
		expect(Aura.juniOf(kyoteki, JUNI.Sho)).toBe(0)
		expect(Aura.juniOf(kyoteki, JUNI.Sho) < JUNI.Jibun).toBe(true)
		-- 兵站切断の自分・仲間・将・下忍と、遠くの強敵。枠が 1 つでも強敵が取る
		local koho: { HeitanSetsudan.HikariKoho } = {
			{ key = "jibun", juni = Aura.juniOf(setsudan, JUNI.Jibun), kyori = 12, ima = true },
			{ key = "nakama", juni = Aura.juniOf(setsudan, JUNI.Nakama), kyori = 20, ima = true },
			{ key = "sho", juni = Aura.juniOf(setsudan, JUNI.Sho), kyori = 30, ima = true },
			{ key = "genin", juni = Aura.juniOf(setsudan, JUNI.Genin), kyori = 8, ima = true },
			{ key = "kyoteki", juni = Aura.juniOf(kyoteki, JUNI.Sho), kyori = 90, ima = false },
		}
		expect(HeitanSetsudan.hikariSentaku(koho, 1)).toEqual({ kyoteki = true })
		expect(HeitanSetsudan.hikariSentaku(koho, 2)).toEqual({ kyoteki = true, jibun = true })
		expect(HeitanSetsudan.hikariSentaku(koho, 4)).toEqual({
			kyoteki = true,
			jibun = true,
			nakama = true,
			sho = true,
		})
		-- 上限は変えていない
		expect({ Config.HeitanSetsudan.HikariMax, Config.HeitanSetsudan.HikariMaxSumaho }).toEqual({ 14, 8 })
	end
)

test(
	"体に別の光（将の予兆・構え・鬼神化・当たり）が付いている間は、縁取りを止める（予兆を見せる）",
	function()
		expect(Aura.fuchiDasuKa(true, false)).toBe(true)
		expect(Aura.fuchiDasuKa(true, true)).toBe(false)
		expect(Aura.fuchiDasuKa(false, false)).toBe(false)
		expect(Aura.fuchiDasuKa(false, true)).toBe(false)
		-- 描き手は、どの種類もこの決まりを通す（種類の名前で分けない）
		local fs = require("@lune/fs")
		local controller = fs.readFile("src/client/Controllers/AuraController.luau")
		expect(
			string.find(
				controller,
				'Aura.fuchiDasuKa(true, item.model:FindFirstChildOfClass("Highlight") ~= nil)',
				1,
				true
			) ~= nil
		).toBe(true)
	end
)

test(
	"現れの演出（狐火の柱）: 表に種類があり、音は登録表の音。画面全体の効果は使わない",
	function()
		local araware = Aura.arawareOf("Kitsunebi") :: Config.AuraAraware
		expect(araware ~= nil).toBe(true)
		expect(Aura.arawareOf("Inai")).toBe(nil)
		expect(Aura.arawareOf(nil)).toBe(nil)
		expect(Sounds.get(araware.Oto) ~= nil).toBe(true)
		-- 短い演出（1 秒ほど）で、目印の部品が消える前に終わる
		expect(araware.Byo > 0 and araware.Byo <= 1.5).toBe(true)
		expect(araware.Byo < Config.Aura.ArawareNokoru).toBe(true)
		-- 柱は体（全高 5）より高い
		expect(araware.Takasa > 5).toBe(true)
		-- 色はオーラと同じ白の芯と浅葱の外側
		local teigi = Aura.teigiOf("Kyoteki") :: Aura.Teigi
		expect(araware.SotoIro).toEqual(teigi.fuchiIro)
		expect(araware.ShinIro).toEqual(teigi.tsubuIro)
		-- 描き手は画面全体の効果（ColorCorrection・Blur・Bloom）を作らない
		local fs = require("@lune/fs")
		local controller = fs.readFile("src/client/Controllers/AuraController.luau")
		for _, kinshi in { "ColorCorrection", "BlurEffect", "BloomEffect", "ScreenGui" } do
			expect(string.find(controller, kinshi, 1, true)).toBe(nil)
		end
	end
)

test(
	"表の検査: 今の表は問題なし。タグの重なり・向きの名前・色・折れ線・粒の数の書き間違いを拾う",
	function()
		expect(Aura.kensa()).toEqual({})
		local function tameshi(kaeru: (def: any) -> ()): { string }
			local hyo: any = table.clone(Config.Aura)
			local def = table.clone(Config.Aura.Shurui.Kyoteki)
			kaeru(def)
			hyo.Shurui = { HeitanSetsudan = Config.Aura.Shurui.HeitanSetsudan, Kyoteki = def }
			return Aura.kensa(hyo)
		end
		expect(tameshi(function() end)).toEqual({})
		expect(tameshi(function(def)
			def.Tag = "HeitanSetsudan"
		end)).toEqual({ "種類 Kyoteki のタグ HeitanSetsudan が HeitanSetsudan と重なる" })
		expect(tameshi(function(def)
			def.Tag = Aura.ARAWARE_TAG
		end)).toEqual({ "種類 Kyoteki のタグ AuraAraware が使えない" })
		expect(tameshi(function(def)
			def.Muki = "Yoko"
			def.UeNobi = 0
		end)).toEqual({ "種類 Kyoteki の向き Yoko が Shita でも Ue でもない" })
		expect(tameshi(function(def)
			def.FuchiIro = { 64, 201 }
		end)).toEqual({ "種類 Kyoteki の色 FuchiIro が赤・緑・青（0〜255）の 3 つでない" })
		expect(tameshi(function(def)
			def.TsubuTomei = { { 0, 0.1 }, { 0.5, 2 }, { 1, 1 } }
		end)).toEqual({ "種類 Kyoteki の折れ線 TsubuTomei が 0 から 1 まで順に並んでいない" })
		expect(tameshi(function(def)
			def.TsubuRateHikui = 0
		end)).toEqual({ "種類 Kyoteki の少ないほうの粒の数が 0 以下か、ふつうの数より多い" })
	end
)

test(
	"オーラの共通の部品は、人物 ID・ステージ ID・種類の名前で分けない（表に行を足せば、どの将にも付く）",
	function()
		local fs = require("@lune/fs")
		-- 描き手（クライアント）と、タグを付ける側（JoninKotaiService）・渡す側（KyotekiService）に、人物・ステージの名前が無い
		local controller = fs.readFile("src/client/Controllers/AuraController.luau")
		for _, kinshi in { "KariKohaku", "Iga3", "Iga4", '"Kyoteki"', '"Kitsunebi"', "AuraKyoteki" } do
			expect(string.find(controller, kinshi, 1, true)).toBe(nil)
		end
		local kotai = fs.readFile("src/server/Services/JoninKotaiService.luau")
		for _, kinshi in { "AuraKyoteki", '"Kitsunebi"', "KariKohakuJo" } do
			expect(string.find(kotai, kinshi, 1, true)).toBe(nil)
		end
		local kyoteki = fs.readFile("src/server/Services/KyotekiService.luau")
		for _, kinshi in { "KariKohaku", "Iga3", "Iga4", "AuraKyoteki", '"Kitsunebi"' } do
			expect(string.find(kyoteki, kinshi, 1, true)).toBe(nil)
		end
		-- 種類を足す: 表に行を足すだけで、定義・タグ・選び方がそろう
		local hyo: any = table.clone(Config.Aura)
		hyo.Shurui = table.clone(Config.Aura.Shurui)
		local atarashii = table.clone(Config.Aura.Shurui.Kyoteki)
		atarashii.Tag = "AuraOni"
		atarashii.Yusen = 3
		hyo.Shurui.Oni = atarashii
		expect(Aura.kensa(hyo)).toEqual({})
		expect(Aura.shuruiList(hyo)).toEqual({ "HeitanSetsudan", "Kyoteki", "Oni" })
		expect(Aura.tagOf("Oni", hyo)).toBe("AuraOni")
		expect((Aura.teigiOf("Oni", hyo) :: Aura.Teigi).ue).toBe(true)
		expect(Aura.erabu({ "Kyoteki", "Oni", "HeitanSetsudan" }, hyo)).toBe("Oni")
	end
)
