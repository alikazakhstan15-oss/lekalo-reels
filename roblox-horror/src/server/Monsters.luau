-- Поведение монстров (сервер). Внешний вид и анимация — на клиенте (Rigs).
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(RS.Shared.Config)
local RoomGen = require(script.Parent.RoomGen)
local V = Vector3.new
local Monsters = {}

local folder = Instance.new("Folder")
folder.Name = "Monsters"
folder.Parent = workspace

local G -- связь с игрой: alive(), kill(), damage(), fire(), look
function Monsters.init(game_)
	G = game_
end

local function spawnMonster(kind, cf)
	local p = Instance.new("Part")
	p.Name = kind
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = V(1, 1, 1)
	p.CFrame = cf
	p:SetAttribute("Kind", kind)
	p:SetAttribute("State", "idle")
	p.Parent = folder
	return { part = p, kind = kind, pos = cf.Position, gone = false }
end

local function setState(m, s)
	if m.state ~= s then
		m.state = s
		m.part:SetAttribute("State", s)
	end
end

local function remove(m)
	if not m.gone then
		m.gone = true
		m.part:Destroy()
	end
end

local function flat(a, b)
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- шаг к точке; возвращает true, когда дошёл
local function step(m, target, speed, dt)
	local d = V(target.X - m.pos.X, 0, target.Z - m.pos.Z)
	local len = d.Magnitude
	local move = math.min(len, speed * dt)
	if len > 0.01 then
		m.pos += d / len * move
		local goal = CFrame.lookAlong(m.pos, d / len)
		local rot = m.part.CFrame.Rotation:Lerp(goal.Rotation, math.min(1, dt * 7))
		m.part.CFrame = CFrame.new(m.pos) * rot
	end
	return len - move < 0.2
end

local function face(m, target, dt)
	local d = V(target.X - m.pos.X, 0, target.Z - m.pos.Z)
	if d.Magnitude > 0.1 then
		m.part.CFrame = CFrame.new(m.pos) * m.part.CFrame.Rotation:Lerp(CFrame.lookAlong(m.pos, d.Unit).Rotation, math.min(1, dt * 7))
	end
end

local function world(room, x, z)
	return room.cf * V(x, 0, z)
end

-- идти по сетке комнаты к точке мира
local function navigate(m, room, target, speed, dt)
	m.repath = (m.repath or 0) - dt
	if m.repath <= 0 or not m.route then
		m.repath = 0.4
		local ax, az = RoomGen.toLocal(room, m.pos)
		local bx, bz = RoomGen.toLocal(room, target)
		m.route = room.grid:path(ax, az, bx, bz) or {}
		m.node = 2
	end
	local n = m.route[m.node]
	if not n then
		return true
	end
	if step(m, world(room, n[1], n[2]), speed, dt) then
		m.node += 1
	end
	return m.route[m.node] == nil
end

local function loop(m, fn)
	task.spawn(function()
		while not m.gone do
			local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
			if m.gone or not m.part.Parent then
				break
			end
			if fn(dt) then
				break
			end
		end
		remove(m)
	end)
end

local function freeCorner(room)
	-- дальний угол напротив выхода
	local s = room.turn == "R" and -1 or 1
	local ix, iz = room.grid:nearestFree(s * (room.W / 2 - 3.5), -room.L + 5)
	return room.grid:pos(ix, iz)
end

local function los(from, to, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	return workspace:Raycast(from, to - from, params) == nil
end

------------------------------------------------------------------ СКВОЗНЯК: пролетает через все комнаты
function Monsters.draught(rooms, span, isCurrent) -- span() -> первая и последняя открытая комната
	G.fire("Blackout", true)
	G.fire("Danger", "draught")
	task.wait(5)
	if not isCurrent() then
		G.fire("Blackout", false)
		return
	end
	local first, last = span() -- за время предупреждения игроки могли уйти дальше
	local m = spawnMonster("Draught", CFrame.new(rooms[first].path[1]) * CFrame.new(0, -3, 0))
	setState(m, "run")
	local i, node = first, 1
	loop(m, function(dt)
		if not isCurrent() then
			return true
		end
		local room = rooms[i]
		local target = room and room.path[node]
		if not target then
			if i >= last or not rooms[i + 1] then
				return true
			end
			i, node = i + 1, 1
			return false
		end
		local left = Config.DraughtSpeed * dt
		while left > 0 and target do -- быстрый: проходит малыми шагами, чтобы никого не «перепрыгнуть»
			local s = math.min(left, 4)
			left -= s
			local done = step(m, target, s / dt, dt)
			for _, p in G.alive() do
				if not p.hidden and flat(p.pos, m.pos) < 22 and RoomGen.inside(room, p.pos) then
					G.kill(p.player, "Draught")
				end
			end
			if done then
				node += 1
				target = room.path[node]
			end
		end
		return false
	end)
	while not m.gone do
		task.wait(0.1)
	end
	G.fire("Blackout", false)
end

------------------------------------------------------------------ САНИТАР: слепой, идёт на шум
function Monsters.orderly(room, isCurrent)
	local x, z = room.grid:randomFree(room.rng, room.L * 0.55)
	local m = spawnMonster("Orderly", CFrame.new(world(room, x, z)))
	local heard, wait_, goal = nil, 2, nil
	room.orderly = m
	function m.hear(pos)
		heard = pos
	end
	loop(m, function(dt)
		if not isCurrent() then
			return true
		end
		local best, bd = nil, math.huge
		for _, p in G.alive() do
			if RoomGen.inside(room, p.pos) and not p.hidden then
				local d = flat(p.pos, m.pos)
				local r = p.speed < 1 and 0 or p.crouch and 5 or p.speed > 14 and 65 or 27
				if d < 4.6 then
					setState(m, "attack")
					G.kill(p.player, "Orderly")
					wait_, heard, goal = 3, nil, nil
					return false
				end
				if d < r and d < bd then
					best, bd = p, d
				end
			end
		end
		if best then
			heard = best.pos
			wait_ = 0
		end
		if wait_ > 0 then
			wait_ -= dt
			if m.state ~= "attack" or wait_ < 1.5 then
				setState(m, "listen")
			end
			return false
		end
		if heard then
			setState(m, "run")
			if navigate(m, room, heard, Config.OrderlyRun, dt) then
				heard, m.route, wait_ = nil, nil, 2.6
			end
			return false
		end
		if not goal then
			local gx, gz = room.grid:randomFree(room.rng, 8)
			goal, m.route = world(room, gx, gz), nil
		end
		setState(m, "walk")
		if navigate(m, room, goal, Config.OrderlyWalk, dt) then
			goal, wait_ = nil, room.rng:NextNumber(1, 2.5)
		end
		return false
	end)
	return m
end

------------------------------------------------------------------ ПЛАКСА: нельзя светить
function Monsters.weeper(room, isCurrent)
	local x, z = freeCorner(room)
	local pos = world(room, x, z)
	local m = spawnMonster("Weeper", CFrame.lookAlong(pos, (world(room, x * 0.2, z + 14) - pos).Unit))
	local anger, target, chase = 0, nil, 0
	loop(m, function(dt)
		if not isCurrent() then
			return true
		end
		if target then
			chase += dt
			local p = G.info(target)
			if not p or p.hidden or chase > 7 then
				return true
			end
			setState(m, "run")
			step(m, p.pos, 24, dt)
			if flat(p.pos, m.pos) < 4 then
				G.damage(target, 70, "Weeper")
				return true
			end
			return false
		end
		local lit = nil
		for _, p in G.alive() do
			if p.light and not p.hidden and flat(p.pos, m.pos) < 45 and RoomGen.inside(room, p.pos) then
				local eye = p.pos + V(0, 1.5, 0)
				local at = m.pos + V(0, 2.5, 0)
				if p.look:Dot((at - eye).Unit) > 0.93 and los(eye, at, { p.character, m.part, folder }) then
					lit = p
				end
			end
		end
		anger = math.clamp(anger + (lit and dt or -dt * 0.5), 0, 5)
		setState(m, anger > 0.35 and "notice" or "idle")
		if lit then
			face(m, lit.pos, dt * 0.5)
		end
		if anger > 1.5 and lit then
			target = lit.player
			G.fire("Danger", "weeper")
		end
		return false
	end)
	return m
end

------------------------------------------------------------------ МАНЕКЕН: двигается, когда не смотрят
function Monsters.manikin(room, isCurrent)
	local x, z = freeCorner(room)
	local pos = world(room, x, z)
	local m = spawnMonster("Manikin", CFrame.lookAlong(pos, room.cf.LookVector * -1))
	local awake, cool = 0, 0
	loop(m, function(dt)
		if not isCurrent() then
			return true
		end
		local seen, near, nd = false, nil, math.huge
		for _, p in G.alive() do
			local ins = RoomGen.inside(room, p.pos)
			local d = flat(p.pos, m.pos)
			if ins and not p.hidden and d < nd then
				near, nd = p, d
			end
			if d < 80 and not p.hidden and p.look:Dot((m.pos + V(0, 3, 0) - p.pos).Unit) > 0.5 then
				seen = seen or ins or d < 45
			end
		end
		cool -= dt
		if near then
			awake += dt
		end
		if seen or not near or awake < 2.5 or cool > 0 then
			setState(m, "idle")
			return false
		end
		setState(m, "run")
		navigate(m, room, near.pos, Config.ManikinSpeed, dt)
		if nd < 4 then
			setState(m, "attack")
			G.damage(near.player, 60, "Manikin")
			cool, awake = 5, 0
			m.pos, m.route = pos, nil -- возвращается в свой угол
			m.part.CFrame = CFrame.new(pos)
		end
		return false
	end)
	return m
end

------------------------------------------------------------------ НУЛЕВОЙ: финальная погоня
-- getRoom(i) -> комната; stopAt — индекс комнаты, в которую он не входит
function Monsters.zero(getRoom, first, stopAt, isCurrent)
	local start = getRoom(first)
	local m = spawnMonster("Zero", CFrame.lookAlong(start.path[1] * V(1, 0, 1), start.cf.LookVector))
	setState(m, "run")
	local i, node = first, 1
	loop(m, function(dt)
		if not isCurrent() then
			return true
		end
		local room = getRoom(i)
		if not room or i >= stopAt then
			return true
		end
		if not room.path[node] then
			if not room.door.isOpen then
				return false -- ждёт у закрытой двери (игроки ещё внутри)
			end
			i, node = i + 1, 1
			return false
		end
		local nd = math.huge
		for _, p in G.alive() do
			local d = flat(p.pos, m.pos)
			nd = math.min(nd, d)
			if d < 7.5 and not RoomGen.inside(getRoom(stopAt) or start, p.pos) then
				G.kill(p.player, "Zero")
			end
		end
		local speed = nd > 60 and Config.ZeroSpeed + 5 or nd < 16 and Config.ZeroSpeed - 1.5 or Config.ZeroSpeed
		if step(m, room.path[node], speed, dt) then
			node += 1
		end
		return false
	end)
	return m
end

Monsters.remove = remove
function Monsters.clear()
	folder:ClearAllChildren()
end
return Monsters
