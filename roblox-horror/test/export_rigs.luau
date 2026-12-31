-- Выгрузка «проволочных» монстров (примитивы по костям в позе покоя) для скульптора tools/sculpt.py
local ROOT, OUT = ARGS[1], ARGS[2]
local Mock = loadsrc(readfile(ROOT .. "/test/mock.luau"), "mock")()
local Rigs = require(Mock.shared.Rigs)
local function f(n) return ("%.4f"):format(n) end
local function cf(c) local m = { f(c.p.X), f(c.p.Y), f(c.p.Z) }; for _, x in c.m do table.insert(m, f(x)) end return "[" .. table.concat(m, ",") .. "]" end
local js = {}
for _, n in { "Orderly", "Weeper", "Manikin", "Draught", "Zero" } do
	local r = Rigs[n](workspace)
	r.anim = function() end
	r:update(0.05, CFrame.new(), "idle", 0)
	local b, p = {}, {}
	for _, k in r.order do table.insert(b, ('"%s":{"cf":%s,"parent":"%s"}'):format(k, cf(r.world[k]), r.bones[k].parent or "")) end
	for _, e in r.parts do
		local o = Mock.props[e[1]]
		table.insert(p, ('{"bone":"%s","shape":"%s","size":[%s,%s,%s],"cf":%s,"col":[%s,%s,%s],"mat":"%s"}'):format(e[2], e[4], f(o.Size.X), f(o.Size.Y), f(o.Size.Z), cf(r.world[e[2]] * e[3]), f(o.Color.R), f(o.Color.G), f(o.Color.B), o.Material.Name))
	end
	table.insert(js, ('"%s":{"bones":{%s},"prims":[%s]}'):format(n, table.concat(b, ","), table.concat(p, ",")))
end
writefile(OUT, "{" .. table.concat(js, ",") .. "}")
