"""手で作ったクリップをテストプレイへ送り、一時 ID と打つコマを Motions の Attribute Test に入れる（#141。公開の前に動きを試す）。

使い方（テストプレイを始めた後に。キャラクターを選ぶのは送った後。構えは出現のときに読む）:
    python3 -I kensho/meshy-rig/tools/ugoki/testplay.py <Studio の id> sekishusai kanaoni

StudioMCP に直接つなぐので、自分の出力で写さずに済む。止めると一時 ID も差し替えも消える。
ゲーム側（Motions.luau の ugoki の表と Config.luau のタイムライン）が同じ技を指していること。
"""

import json
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from rig import Rig
from testplay_text import clip_text

BIN = "/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP"

BUILD = r'''
local function nums(s) local t = {} for _, v in string.split(s, ",") do table.insert(t, tonumber(v)) end return t end
local function cframeOf(t) return CFrame.new(t[1], t[2], t[3], t[4], t[5], t[6], t[7]) end
local function buildClip(text)
	local ls = string.split(text, "\n")
	local s = string.split(ls[1], "\t")
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = s[2]
	sequence.Loop = s[3] == "true"
	sequence.Priority = Enum.AnimationPriority[s[4]]
	sequence.AuthoredHipHeight = 2
	local order, parentOf = {}, {}
	for _, entry in string.split(string.split(ls[2], "\t")[2], ";") do
		local p = string.split(entry, ":")
		table.insert(order, p[1])
		parentOf[p[1]] = p[2]
	end
	for i = 3, #ls do
		local k = string.split(ls[i], "\t")
		local keyframe = Instance.new("Keyframe")
		keyframe.Time = tonumber(k[2])
		local poses = {}
		for j, value in string.split(k[3], ";") do
			if value ~= "-" then
				local name = order[j]
				local pose = Instance.new("Pose")
				pose.Name = name
				pose.Weight = if name == "char1" then 0 else 1
				pose.EasingStyle = Enum.PoseEasingStyle.Linear
				pose.EasingDirection = Enum.PoseEasingDirection.In
				pose.CFrame = cframeOf(nums(value))
				pose.Parent = if parentOf[name] == "" then keyframe else poses[parentOf[name]]
				poses[name] = pose
			end
		end
		keyframe.Parent = sequence
	end
	return sequence
end
'''


def run(studio_id, calls):
    p = subprocess.Popen([BIN], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, bufsize=1)
    def send(o): p.stdin.write(json.dumps(o) + "\n"); p.stdin.flush()
    def recv(i):
        while True:
            line = p.stdout.readline()
            if not line: raise SystemExit("StudioMCP closed")
            try: m = json.loads(line)
            except Exception: continue
            if m.get("id") == i: return m
    send({"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"ugoki","version":"1"}}})
    recv(1)
    send({"jsonrpc":"2.0","method":"notifications/initialized"})
    out = []
    for n,(dm,code) in enumerate(calls):
        i = 10+n
        send({"jsonrpc":"2.0","id":i,"method":"tools/call","params":{"name":"execute_luau","arguments":{"code":code,"datamodel_type":dm,"studio_id":studio_id}}})
        m = recv(i)
        res = m.get("result",{})
        text = "".join(c.get("text","") for c in res.get("content",[]))
        out.append(text if text else json.dumps(m)[:500])
    p.terminate()
    return out


CHARAS = {
    "sekishusai": ("Katana", {"A1":"Attack 1","A2":"Attack 2","A3":"Attack 3","A4":"Attack 4","A5":"Attack 5","A6":"Attack 6","C1":"ChargeKogeki 1","C2":"ChargeKogeki 2","C3":"ChargeKogeki 3","C4":"ChargeKogeki 4","C5":"ChargeKogeki 5","C6":"ChargeKogeki 6","J":"JumpAttack","Guard":"Guard","GuardHit":"GuardHit","Kamae":"KamaeTachi","KamaeHashiri":"KamaeHashiri","KamaeKuchu":"KamaeKuchu"}),
    "kanaoni": ("Zanbato", {"A1":"Attack 1","A2":"Attack 2","A3":"Attack 3","A4":"Attack 4","A5":"Attack 5","A6":"Attack 6","C1":"ChargeKogeki 1","C2":"ChargeKogeki 2","C3":"ChargeKogeki 3","C4":"ChargeKogeki 4","C5":"ChargeKogeki 5","C6":"ChargeKogeki 6","J":"JumpAttack","Guard":"Guard","GuardHit":"GuardHit","GC":"GuardCounter","Kamae":"KamaeTachi","KamaeUe":"KamaeHashiri"}),
}
def main(studio_id, names):
    calls = []
    table = []
    for chara in names:
        group, labels = CHARAS[chara]
        rig = Rig(os.path.expanduser(f"~/musou-work/characters/{chara}/rig.rigged_character_glb.glb"))
        data = json.load(open(os.path.expanduser(f"~/musou-work/motions/ugoki/{chara}.json")))
        for name, clip in data["clips"].items():
            key = f"{chara}_{name}"
            upper = name in ("KamaeUe", "KamaeKuchu")
            stance = name.startswith("Kamae")
            text = clip_text(rig, clip, key, priority="Movement" if stance else "Action", loop=stance, upper_only=upper)
            parts = [text[i:i+28000] for i in range(0, len(text), 28000)]
            for i, part in enumerate(parts):
                calls.append(("Server", f'_G.UgokiParts = _G.UgokiParts or {{}}; _G.UgokiParts["{key}_{i+1}"] = [==[{part}]==] return #_G.UgokiParts["{key}_{i+1}"] == {len(part)}'))
            label = labels.get(name)
            utsu = json.dumps(clip["hits"]) if clip["hits"] else "[]"
            table.append(f'{{key="{key}", count={len(parts)}, label={json.dumps(group + " " + label + "@Bone") if label else "nil"}, length={clip["length"]}, utsu={utsu.replace("[","{").replace("]","}")}}}')
    server = BUILD + "\nlocal items = {" + ",".join(table) + "}\n" + r'''
_G.UgokiProg = "start"
_G.UgokiIds = _G.UgokiIds or {}
task.spawn(function()
	local rs = game:GetService("ReplicatedStorage")
	local provider = game:GetService("KeyframeSequenceProvider")
	local http = game:GetService("HttpService")
	local attr = rs.Shared.Motions:GetAttribute("Test")
	local tests = (type(attr) == "string" and attr ~= "") and http:JSONDecode(attr) or {}
	for _, item in items do
		local t = {}
		for i = 1, item.count do t[i] = _G.UgokiParts[item.key .. "_" .. i] end
		local text = table.concat(t)
		local value = rs:FindFirstChild("UgokiClip_" .. item.key) or Instance.new("StringValue")
		value.Name = "UgokiClip_" .. item.key
		value.Value = text
		value.Parent = rs
		local id = provider:RegisterKeyframeSequence(buildClip(text))
		_G.UgokiIds[item.key] = id
		if item.label then
			tests[item.label] = { id = 0, content = id, from = 0, to = item.length, utsu = (#item.utsu > 0) and item.utsu or nil }
		end
		task.wait()
	end
	rs.Shared.Motions:SetAttribute("Test", http:JSONEncode(tests))
	_G.UgokiProg = "finished"
end)
return "spawned"
'''
    calls.append(("Server", server))
    client = BUILD + r'''
_G.UgokiProg = "start"
_G.UgokiIds = _G.UgokiIds or {}
task.spawn(function()
	local rs = game:GetService("ReplicatedStorage")
	local provider = game:GetService("KeyframeSequenceProvider")
	local n = 0
	for _ = 1, 100 do
		local ok = false
		for _, value in rs:GetChildren() do
			local name = string.match(value.Name, "^UgokiClip_(.+)$")
			if name and _G.UgokiIds[name] == nil then
				_G.UgokiIds[name] = provider:RegisterKeyframeSequence(buildClip(value.Value))
				n += 1
				ok = true
				task.wait()
			end
		end
		if not ok and n > 0 then break end
		task.wait(0.1)
	end
	_G.UgokiProg = "finished " .. n
end)
return "spawned"
'''
    calls.append(("Client", client))
    results = run(studio_id, calls)
    print("本", len(calls), "bad", [i for i, r in enumerate(results) if "false" in r[:20]], results[-2][:100], results[-1][:100])
if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])

