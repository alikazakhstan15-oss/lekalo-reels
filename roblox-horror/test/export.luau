-- Выгрузка комнат и монстров в JSON для предпросмотра
local ROOT, OUT = ARGS[1], ARGS[2]
local Mock = loadsrc(readfile(ROOT .. "/test/mock.luau"), "mock")()
local P = Mock.props
local RoomGen = require(Mock.server.RoomGen)
local Rigs = require(Mock.shared.Rigs)
local V = Vector3.new
local function f(n) return ("%.3f"):format(n) end
local function dump(model)
	local out = {}
	for _, d in model:GetDescendants() do
		local p = P[d]
		if p.ClassName == "Part" and (p.Transparency or 0) < 0.98 then
			local c, s = p.CFrame, p.Size
			local m = {}
			for _, x in c.m do table.insert(m, f(x)) end
			local sh = d:FindFirstChildOfClass("SpecialMesh") and "ball" or p.Shape and "cyl" or "box"
			local L = ""
			for _, k in d:GetChildren() do local q = P[k]; if q.ClassName:match("Light$") then L = (',"l":[%s,%s,%s,%s,%s]'):format(f(q.Color.R), f(q.Color.G), f(q.Color.B), f(q.Brightness), f(q.Range)) end end
			table.insert(out, ('{"s":[%s,%s,%s],"p":[%s,%s,%s],"m":[%s],"c":[%s,%s,%s],"h":"%s","t":"%s","a":%s%s}'):format(f(s.X), f(s.Y), f(s.Z), f(c.p.X), f(c.p.Y), f(c.p.Z), table.concat(m, ","), f(p.Color.R), f(p.Color.G), f(p.Color.B), sh, p.Material.Name, f(p.Transparency or 0), L))
		end
	end
	return "[" .. table.concat(out, ",") .. "]"
end
local js = {}
for _, r in { { "Orderly", "walk", 7 }, { "Orderly", "attack", 0 }, { "Weeper", "idle", 0 }, { "Weeper", "run", 20 }, { "Manikin", "run", 12 }, { "Draught", "run", 60 }, { "Zero", "run", 17 }, { "Zero", "attack", 6 } } do
	local g = Rigs[r[1]](workspace)
	g.seed = 12
	for _ = 1, 47 do g:update(0.05, CFrame.new(), r[2], r[3]) end
	local h = g.world.head or g.world.f1
	table.insert(js, ('"%s_%s":{"parts":%s,"head":[%s,%s,%s]}'):format(r[1], r[2], dump(g.model), f(h.p.X), f(h.p.Y), f(h.p.Z)))
	g:destroy()
end
local idx = { lobby = 1, corridor = 4, ward = 6, office = 5, bath = 7, dining = 8, play = 16, surgery = 27, archive = 28, boiler = 29, lab = 26, safe = 12, hall = 11, chase = 32, finale = 36 }
for k, i in idx do
	local d = RoomGen.Kinds[k]
	local r = RoomGen.build(workspace, i, { kind = k, cf = CFrame.new(), turn = "S", L = d[2] }, Random.new(i * 17 + 3))
	table.insert(js, ('"room_%s":{"parts":%s,"L":%d,"H":%d,"W":%d}'):format(k, dump(r.model), d[2], d[3], d[1]))
end
writefile(OUT, "{" .. table.concat(js, ",") .. "}")
