-- Мини-Roblox: достаточно, чтобы выполнить настоящий код сервера и клиента без Studio.
-- Имена свойств и Enum сверяются с реальной базой API (test/api.luau).
local ROOT = ARGS[1]
local API = loadsrc(readfile(ROOT .. "/test/api.luau"), "api")()
local Mock = { time = 0, errors = {}, sent = {} }

------------------------------------------------------------- математика
local VM, CM, C3M = {}, {}, {}
local function vec(x, y, z) return setmetatable({ X = x, Y = y, Z = z }, VM) end
Vector3 = { new = function(x, y, z) return vec(x or 0, y or 0, z or 0) end }
VM.__index = function(s, k)
	if k == "Magnitude" then return math.sqrt(s.X ^ 2 + s.Y ^ 2 + s.Z ^ 2) end
	if k == "Unit" then local m = s.Magnitude; if not (m > 0) then error(("Unit of zero vector %s %s %s m=%s"):format(tostring(s.X), tostring(s.Y), tostring(s.Z), tostring(m))) end; return s / m end
	if k == "Dot" then return function(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end end
	if k == "Cross" then return function(a, b) return vec(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end end
	if k == "Lerp" then return function(a, b, t) return a + (b - a) * t end end
	error("Vector3 has no member " .. tostring(k), 2)
end
VM.__add = function(a, b) return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
VM.__sub = function(a, b) return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
VM.__unm = function(a) return vec(-a.X, -a.Y, -a.Z) end
VM.__mul = function(a, b)
	if type(a) == "number" then a, b = b, a end
	if type(b) == "number" then return vec(a.X * b, a.Y * b, a.Z * b) end
	return vec(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
VM.__div = function(a, b) return vec(a.X / b, a.Y / b, a.Z / b) end
VM.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end

local function cfr(p, m) return setmetatable({ p = p, m = m }, CM) end
local ID = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function mm(a, b)
	local o = {}
	for r = 0, 2 do for c = 1, 3 do o[r * 3 + c] = a[r * 3 + 1] * b[c] + a[r * 3 + 2] * b[3 + c] + a[r * 3 + 3] * b[6 + c] end end
	return o
end
local function mv(m, v) return vec(m[1] * v.X + m[2] * v.Y + m[3] * v.Z, m[4] * v.X + m[5] * v.Y + m[6] * v.Z, m[7] * v.X + m[8] * v.Y + m[9] * v.Z) end
local function tr(m) return { m[1], m[4], m[7], m[2], m[5], m[8], m[3], m[6], m[9] } end
local function look(at, dir, up)
	local z = -dir.Unit
	up = up or vec(0, 1, 0)
	local x = up:Cross(z)
	x = x.Magnitude < 1e-6 and vec(1, 0, 0) or x.Unit
	local y = z:Cross(x)
	return cfr(at, { x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z })
end
CFrame = {
	new = function(x, y, z)
		if type(x) == "table" then assert(y == nil); return cfr(x, ID) end
		return cfr(vec(x or 0, y or 0, z or 0), ID)
	end,
	Angles = function(x, y, z)
		local cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
		return cfr(vec(0, 0, 0), mm(mm({ 1, 0, 0, 0, cx, -sx, 0, sx, cx }, { cy, 0, sy, 0, 1, 0, -sy, 0, cy }), { cz, -sz, 0, sz, cz, 0, 0, 0, 1 }))
	end,
	lookAlong = look,
	lookAt = function(a, b) return look(a, b - a) end,
}
local cfm = {
	PointToObjectSpace = function(s, v) return mv(tr(s.m), v - s.p) end,
	Inverse = function(s) local t = tr(s.m); return cfr(-mv(t, s.p), t) end,
	Lerp = function(a, b, t) -- нормализованная интерполяция осей
		local y = vec(a.m[2], a.m[5], a.m[8]):Lerp(vec(b.m[2], b.m[5], b.m[8]), t)
		local z = vec(a.m[3], a.m[6], a.m[9]):Lerp(vec(b.m[3], b.m[6], b.m[9]), t)
		if z.Magnitude < 1e-3 or y.Magnitude < 1e-3 then return b end
		z = z.Unit
		local x = y:Cross(z)
		if x.Magnitude < 1e-3 then return b end
		x = x.Unit
		y = z:Cross(x)
		return cfr(a.p:Lerp(b.p, t), { x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z })
	end,
}
CM.__index = function(s, k)
	if k == "Position" then return s.p elseif k == "X" then return s.p.X elseif k == "Y" then return s.p.Y elseif k == "Z" then return s.p.Z
	elseif k == "Rotation" then return cfr(vec(0, 0, 0), s.m) elseif k == "LookVector" then return vec(-s.m[3], -s.m[6], -s.m[9])
	elseif k == "RightVector" then return vec(s.m[1], s.m[4], s.m[7]) elseif k == "UpVector" then return vec(s.m[2], s.m[5], s.m[8]) end
	return cfm[k] or error("CFrame has no member " .. tostring(k), 2)
end
CM.__mul = function(a, b)
	if getmetatable(b) == VM then return a.p + mv(a.m, b) end
	return cfr(a.p + mv(a.m, b.p), mm(a.m, b.m))
end
CM.__add = function(a, v) return cfr(a.p + v, a.m) end
CM.__sub = function(a, v) return cfr(a.p - v, a.m) end
Color3 = { new = function(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, C3M) end }
Color3.fromRGB = function(r, g, b) return Color3.new(r / 255, g / 255, b / 255) end
C3M.__index = {}
local function plain(name) return function(...) return { __t = name, ... } end end
UDim2 = { new = plain("UDim2"), fromScale = plain("UDim2"), fromOffset = plain("UDim2") }
UDim = { new = plain("UDim") }
Vector2 = { new = plain("Vector2") }
TweenInfo = { new = plain("TweenInfo") }
NumberRange = { new = function(a, b) assert(a <= b); return { Min = a, Max = b } end }
NumberSequence = { new = plain("NumberSequence") }
ColorSequence = { new = plain("ColorSequence") }
RaycastParams = { new = function() return {} end }
local oldtypeof = typeof
function typeof(v)
	local m = type(v) == "table" and getmetatable(v)
	return m == VM and "Vector3" or m == CM and "CFrame" or m == C3M and "Color3" or oldtypeof(v)
end
Random = { new = function(seed)
	local s = (seed or math.random(1, 1e9)) % 2147483647
	if s <= 0 then s += 2147483646 end
	local function nxt() s = (s * 48271) % 2147483647; return s / 2147483647 end
	for _ = 1, 5 do nxt() end
	return { NextNumber = function(_, a, b) return a and a + (b - a) * nxt() or nxt() end,
		NextInteger = function(_, a, b) assert(a <= b, "NextInteger range"); return math.min(b, a + math.floor(nxt() * (b - a + 1))) end }
end }
Enum = setmetatable({}, { __index = function(_, e)
	local items = API.enums[e] or error("Enum." .. e .. " не существует", 2)
	local t = setmetatable({}, { __index = function(_, i)
		return error(("Enum.%s.%s не существует"):format(e, tostring(i)), 2)
	end })
	for n, v in items do rawset(t, n, { Name = n, Value = v, Enum = e }) end
	rawset(Enum, e, t)
	return t
end })

------------------------------------------------------------- планировщик
local waiting = {}
local function report(co, err)
	table.insert(Mock.errors, tostring(err) .. "\n" .. debug.traceback(co))
end
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then report(co, err) end
end
task = {
	spawn = function(f, ...) local co = coroutine.create(f); resume(co, ...); return co end,
	wait = function(t) table.insert(waiting, { Mock.time + math.max(t or 0, 1e-4), coroutine.running(), Mock.time }); return coroutine.yield() end,
	delay = function(t, f, ...) local a = { ... }; table.insert(waiting, { Mock.time + math.max(t, 1e-4), coroutine.create(function() f(table.unpack(a)) end), Mock.time }) end,
}
task.defer = task.spawn
local realclock = os.clock
os = setmetatable({ clock = function() return Mock.time end, realclock = realclock }, { __index = os })

local function signal()
	local s = { list = {} }
	function s:Connect(f)
		assert(type(f) == "function", "Connect needs function")
		local c = { f = f }
		table.insert(s.list, c)
		function c:Disconnect() local i = table.find(s.list, c); if i then table.remove(s.list, i) end end
		return c
	end
	function s:Wait() table.insert(s.list, { co = coroutine.running() }); return coroutine.yield() end
	function s:Fire(...)
		local l = table.clone(s.list)
		for i = #s.list, 1, -1 do if s.list[i].co then table.remove(s.list, i) end end
		for _, c in l do if c.co then resume(c.co, ...) else task.spawn(c.f, ...) end end
	end
	return s
end

------------------------------------------------------------- Instance
local methods, IM = {}, {}
local props = setmetatable({}, { __mode = "k" })
local tags = {}
local tagSignals = {}
local function hasProp(class, k)
	while class do
		local c = API.classes[class]
		if not c then return nil end
		if c.props[k] ~= nil then return c.props[k] end
		class = c.super
	end
	return nil
end
local EVENTS = { Triggered = 1, OnServerEvent = 1, OnClientEvent = 1, Activated = 1, ChildAdded = 1, ChildRemoved = 1, PlayerAdded = 1, PlayerRemoving = 1, CharacterAdded = 1, Died = 1, Heartbeat = 1, RenderStepped = 1, InputBegan = 1, InputEnded = 1 }
local DEF = { Transparency = 0, CanCollide = true, Enabled = true, Volume = 0.5, PlaybackSpeed = 1, Brightness = 1, FieldOfView = 70, Health = 100, MaxHealth = 100, WalkSpeed = 16, Text = "", TextTransparency = 0, Visible = true, Value = 0, LocaleId = "ru-ru", TouchEnabled = true, UserId = 1 }
local function make(class, extra)
	local o = setmetatable({}, IM)
	props[o] = { ClassName = class, Name = class, kids = {}, attrs = {}, ev = {}, attrSig = {}, dead = false }
	for k, v in extra or {} do props[o][k] = v end
	return o
end
Mock.make, Mock.props = make, props
IM.__index = function(o, k)
	local p = props[o]
	if methods[k] then return methods[k] end
	if EVENTS[k] then p.ev[k] = p.ev[k] or signal(); return p.ev[k] end
	if p[k] ~= nil then return p[k] end
	if k == "Parent" then return nil end
	if k == "Position" and p.CFrame then return p.CFrame.Position end
	if k == "AssemblyLinearVelocity" then return vec(0, 0, 0) end
	if k == "CameraOffset" or k == "MoveDirection" then return vec(0, 0, 0) end
	for _, c in p.kids do if props[c].Name == k then return c end end
	if DEF[k] ~= nil then return DEF[k] end
	if hasProp(p.ClassName, k) ~= nil or k == "Character" then return nil end
	error(("%s '%s' не имеет члена %s"):format(p.ClassName, p.Name, tostring(k)), 2)
end
local function setParent(o, new)
	local p = props[o]
	assert(not (p.dead and new), "Parent property is locked: " .. p.Name)
	if p.Parent then
		local k = props[p.Parent].kids
		local i = table.find(k, o)
		if i then table.remove(k, i) end
		if props[p.Parent].ev.ChildRemoved then props[p.Parent].ev.ChildRemoved:Fire(o) end
	end
	p.Parent = new
	if new then
		table.insert(props[new].kids, o)
		if props[new].ev.ChildAdded then props[new].ev.ChildAdded:Fire(o) end
	end
end
IM.__newindex = function(o, k, v)
	local p = props[o]
	if k == "Parent" then return setParent(o, v) end
	local w = hasProp(p.ClassName, k)
	if w == nil and API.classes[p.ClassName] then error(("нет свойства %s.%s"):format(p.ClassName, k), 2) end
	if k == "Position" then p.CFrame = cfr(v, p.CFrame and p.CFrame.m or ID); return end
	if k == "Size" and p.ClassName == "Part" then assert(getmetatable(v) == VM and v.X > 0 and v.Y > 0 and v.Z > 0, "плохой размер детали") end
	
	if type(v) == "number" then assert(v == v, "NaN в " .. k) end
	p[k] = v
end
function methods.GetChildren(o) return table.clone(props[o].kids) end
function methods.GetDescendants(o)
	local out = {}
	local function rec(x) for _, c in props[x].kids do table.insert(out, c); rec(c) end end
	rec(o)
	return out
end
function methods.FindFirstChild(o, n) for _, c in props[o].kids do if props[c].Name == n then return c end end return nil end
function methods.FindFirstChildOfClass(o, n) for _, c in props[o].kids do if props[c].ClassName == n then return c end end return nil end
function methods.WaitForChild(o, n)
	local c = methods.FindFirstChild(o, n)
	while not c do task.wait(0.05); c = methods.FindFirstChild(o, n) end
	return c
end
function methods.Destroy(o)
	for _, c in table.clone(props[o].kids) do c:Destroy() end
	setParent(o, nil)
	props[o].dead = true
	for _, set in tags do set[o] = nil end
end
function methods.ClearAllChildren(o) for _, c in table.clone(props[o].kids) do c:Destroy() end end
function methods.SetAttribute(o, k, v)
	local p = props[o]
	if p.attrs[k] ~= v then p.attrs[k] = v; if p.attrSig[k] then p.attrSig[k]:Fire() end end
end
function methods.GetAttribute(o, k) return props[o].attrs[k] end
function methods.GetAttributeChangedSignal(o, k) local p = props[o]; p.attrSig[k] = p.attrSig[k] or signal(); return p.attrSig[k] end
function methods.IsA(o, c) return props[o].ClassName == c end
function methods.GetPivot(o)
	local p = props[o]
	if p.PrimaryPart then return p.PrimaryPart.CFrame end
	return p.WorldPivot or p.CFrame or CFrame.new()
end
function methods.PivotTo(o, cf)
	local d = cf * o:GetPivot():Inverse()
	for _, x in o:GetDescendants() do local p = props[x]; if p.CFrame then local c = d * p.CFrame; p.CFrame = look(c.p, vec(-c.m[3], -c.m[6], -c.m[9]), vec(c.m[2], c.m[5], c.m[8])) end end
	props[o].WorldPivot = cf
end
function methods.Play() end
function methods.Stop() end

------------------------------------------------------------- сервисы
Instance = { new = function(c)
	assert(API.classes[c], "нет класса " .. tostring(c))
	local e = c == "Part" and { CFrame = CFrame.new() } or nil
	return make(c, e)
end }
local services = {}
workspace = make("Workspace", { Name = "Workspace" })
services.Workspace = workspace
props[workspace].CurrentCamera = make("Camera", { CFrame = CFrame.new(0, 5, 0) })
function methods.BulkMoveTo(_, parts, cfs, mode)
	assert(#parts == #cfs and mode.Enum == "BulkMoveMode")
	for i, p in parts do props[p].CFrame = cfs[i] end
end
local function obb(p, a, dir) -- пересечение отрезка с коробкой
	local c = p.CFrame
	local o, d = c:PointToObjectSpace(a), mv(tr(c.m), dir)
	local lo, hi = 0, 1
	for _, ax in { "X", "Y", "Z" } do
		local h = p.Size[ax] / 2
		if math.abs(d[ax]) < 1e-9 then if math.abs(o[ax]) > h then return false end
		else
			local t1, t2 = (-h - o[ax]) / d[ax], (h - o[ax]) / d[ax]
			lo, hi = math.max(lo, math.min(t1, t2)), math.min(hi, math.max(t1, t2))
		end
	end
	return lo <= hi
end
function methods.Raycast(_, a, dir, par)
	assert(par.FilterType and par.FilterDescendantsInstances)
	local rooms = workspace:FindFirstChild("Rooms")
	for _, x in rooms:GetDescendants() do
		local p = props[x]
		if p.ClassName == "Part" and p.CanQuery ~= false and obb(p, a, dir) then return { Instance = x } end
	end
	return nil
end
local function service(name, class) local s = make(class or name, { Name = name }); services[name] = s; return s end
service("ReplicatedStorage", "Folder"); service("Lighting"); service("SoundService"); service("ServerScriptService", "Folder")
local pl = service("Players")
local rs = {}
services.RunService = rs
rs.Heartbeat, rs.RenderStepped = signal(), signal()
Mock.render = {}
function rs:BindToRenderStep(n, _, f) Mock.render[n] = f end
local uis = { TouchEnabled = true, InputBegan = signal(), InputEnded = signal() }
services.UserInputService = uis
services.StarterGui = { SetCoreGuiEnabled = function(_, a) assert(a.Enum == "CoreGuiType") end }
services.TweenService = { Create = function(_, o, info, goal)
	assert(info.__t == "TweenInfo")
	return { Play = function() for k, v in goal do o[k] = v end end }
end }
services.CollectionService = {
	AddTag = function(_, o, t) tags[t] = tags[t] or setmetatable({}, { __mode = "k" }); tags[t][o] = true; if tagSignals[t] then tagSignals[t]:Fire(o) end end,
	GetTagged = function(_, t) local out = {}; for o in tags[t] or {} do table.insert(out, o) end return out end,
	GetInstanceAddedSignal = function(_, t) tagSignals[t] = tagSignals[t] or signal(); return tagSignals[t] end,
}
local db = {}
services.DataStoreService = { GetDataStore = function() return { GetAsync = function(_, k) return db[k] end, SetAsync = function(_, k, v) db[k] = v end } end }
Mock.db = db
game = { GetService = function(_, n) return services[n] or error("нет сервиса " .. n) end, BindToClose = function(_, f) Mock.close = f end }
methods.GetService = nil

-- игроки
local list = {}
function methods.GetPlayers() return table.clone(list) end
function Mock.addPlayer(name)
	local p = make("Player", { Name = name, UserId = #list + 1 })
	setParent(p, pl)
	local g = make("Folder", { Name = "PlayerGui" }); setParent(g, p)
	table.insert(list, p)
	return p
end
function Mock.join(p) pl.PlayerAdded:Fire(p) end
function Mock.leave(p) pl.PlayerRemoving:Fire(p); table.remove(list, table.find(list, p)); setParent(p, nil) end
function methods.LoadCharacter(p)
	if props[p].Character then props[p].Character:Destroy() end
	local c = make("Model", { Name = p.Name })
	for _, n in { "HumanoidRootPart", "Head" } do
		local r = make("Part", { Name = n, CFrame = CFrame.new(0, n == "Head" and 101.5 or 100, 0), Size = vec(2, 2, 1), Anchored = false }); setParent(r, c)
	end
	props[c].PrimaryPart = c.HumanoidRootPart
	setParent(make("Humanoid", {}), c)
	setParent(c, workspace)
	props[p].Character = c
	p.CharacterAdded:Fire(c)
end
-- сеть
function methods.FireAllClients(o, ...) table.insert(Mock.sent, { ... }); if Mock.client then o.OnClientEvent:Fire(...) end end
function methods.FireClient(o, p, ...) assert(props[p].ClassName == "Player"); table.insert(Mock.sent, { ... }); if Mock.client and p == props[pl].LocalPlayer then o.OnClientEvent:Fire(...) end end
function methods.FireServer(o, ...) o.OnServerEvent:Fire(props[pl].LocalPlayer, ...) end

------------------------------------------------------------- модули
local cache = {}
local function mountDir(parent, dir, files)
	for _, f in files do
		local m = make("ModuleScript", { Name = f }); props[m].path = dir .. "/" .. f .. ".luau"; setParent(m, parent)
	end
end
function Mock.require(m)
	if cache[m] ~= nil then return cache[m] end
	local f = loadsrc(readfile(props[m].path), props[m].path:sub(#ROOT + 2))
	setfenv(f, setmetatable({ script = m, require = Mock.require }, { __index = getfenv(0) }))
	local r = f()
	assert(r ~= nil, "module returned nothing")
	cache[m] = r
	return r
end
require = Mock.require
local shared = make("Folder", { Name = "Shared" }); setParent(shared, services.ReplicatedStorage)
mountDir(shared, ROOT .. "/src/shared", { "Config", "AssetIds", "Strings", "Kit", "Grid", "Rigs", "SoundMap" })
local server = make("Folder", { Name = "Server" }); setParent(server, services.ServerScriptService)
mountDir(server, ROOT .. "/src/server", { "Props", "RoomGen", "Monsters" })
local client = make("Folder", { Name = "Client" })
mountDir(client, ROOT .. "/src/client", { "Audio", "Hud", "View" })
Mock.shared, Mock.server, Mock.clientFolder = shared, server, client
function Mock.run(parent, path)
	local s = make("Folder", { Name = "Main" }); setParent(s, parent)
	local f = loadsrc(readfile(ROOT .. path), path)
	setfenv(f, setmetatable({ script = s, require = Mock.require }, { __index = getfenv(0) }))
	task.spawn(f)
end

function Mock.step(dt)
	Mock.time += dt
	local due, rest = {}, {}
	for _, w in waiting do table.insert(w[1] <= Mock.time and due or rest, w) end
	waiting = rest
	table.sort(due, function(a, b) return a[1] < b[1] end)
	for _, w in due do resume(w[2], Mock.time - w[3]) end
	rs.Heartbeat:Fire(dt)
	if Mock.client then
		rs.RenderStepped:Fire(dt)
		for _, f in Mock.render do task.spawn(f, dt) end
	end
end
return Mock
