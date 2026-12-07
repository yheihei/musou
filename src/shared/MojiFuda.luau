--!strict
-- サーバーが作って全員に見せる札（BillboardGui の TextLabel）に、言語ごとに出す文を書く口（#392）。
--
-- サーバーは人ごとの言語を知らないので、札の Text に文を直に書かず、Attribute（Moji.FUDA_ATTRIBUTE）に符号（Moji.fugo）か
-- そのまま出す文字列（プレイヤーの名前・数）を書いて、Moji.FUDA_TAG を付ける。クライアントの GengoKanri が今の言語で解いて Text に書く。
-- Text には既定の言語（日本語）の文も書いておく（クライアントが書く前と、札を読むサーバーの処理は今までどおり）。
-- 言語のための Remote は足さない。札ごと・ステージごとに分けない。

local CollectionService = game:GetService("CollectionService")

local Moji = require("./Moji")

local MojiFuda = {}

-- 札に文を書く。bun は符号（Moji.fugo）か、そのまま出す文字列
function MojiFuda.kaku(label: TextLabel | TextButton, bun: string)
	label.AutoLocalize = false
	label.Text = Moji.toku(bun, Moji.KITEI)
	label:SetAttribute(Moji.FUDA_ATTRIBUTE, bun)
	if not CollectionService:HasTag(label, Moji.FUDA_TAG) then
		CollectionService:AddTag(label, Moji.FUDA_TAG)
	end
end

return MojiFuda
