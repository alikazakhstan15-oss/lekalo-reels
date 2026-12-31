-- Автотест: 1) сотни карт; 2) полные прохождения с ботами на настоящем коде сервера и клиента
local ROOT = ARGS[1]
local Mock = loadsrc(readfile(ROOT .. "/test/mock.luau"), "mock")()
local P = Mock.props
local V, CF = Vector3.new, CFrame.new
local Config = require(Mock.shared.Config)
local RoomGen = require(Mock.server.RoomGen)
local Strings = require(Mock.shared.Strings)
local function check(ok, ...) if not ok then print("ОШИБКА:", ...); error("тест не пройден", 0) end end

for k in Strings.ru do check(Strings.en[k], "нет английского", k) end
for k in Strings.en do check(Strings.ru[k], "нет русского", k) end

---------------------------------------------------------------- 1. карты
local MAPS = tonumber(ARGS[2] or "60")
local partsMax, partsSum, rooms = 0, 0, 0
local function solidAt(list, x, y, z)
	for _, p in list do
		local l = p.CFrame:PointToObjectSpace(V(x, y, z))
		if math.abs(l.X) < p.Size.X / 2 + 0.9 and math.abs(l.Y) < p.Size.Y / 2 and math.abs(l.Z) < p.Size.Z / 2 + 0.9 then return p end
	end
	return nil
end
for s = 1, MAPS do
	local rng = Random.new(s * 7919 + tonumber(ARGS[4] or 0) * 104729)
	local plan = RoomGen.plan(rng, Config.TotalRooms)
	check(#plan == Config.TotalRooms, "план короткий")
	for i = 1, #plan do for j = 1, i - 1 do
		check(not RoomGen.overlaps(RoomGen.bounds(plan[i].kind, plan[i].cf, plan[i].L), RoomGen.bounds(plan[j].kind, plan[j].cf, plan[j].L)), "комнаты пересеклись", s, i, j)
	end end
	for i = 1, #plan do
		if s <= 25 then
			local r = RoomGen.build(workspace, i, plan[i], Random.new(s * 100 + i))
			local solid, n = {}, 0
			for _, d in r.model:GetDescendants() do
				if P[d].ClassName == "Part" then n += 1; if P[d].CanCollide ~= false and d.Name ~= "Floor" and d.Parent.Name ~= "Door" then table.insert(solid, P[d]) end end
			end
			rooms += 1; partsSum += n; partsMax = math.max(partsMax, n)
			local ex, ez = RoomGen.toLocal(r, r.exit.Position)
			local path = r.grid:path(0, -2, ex, ez)
			check(path, "нет прохода", s, i, r.kind)
			if i < #plan then
				local last = path[#path]
				check((last[1] - ex) ^ 2 + (last[2] - ez) ^ 2 < 36, "выход загорожен", s, i, r.kind, r.turn)
				-- по найденному пути реально может пройти игрок
				local px, pz = 0, -1.5
				table.insert(path, { ex, ez })
				for _, q in path do
					for k = 0, 1, 0.25 do
						local w = r.cf * V(px + (q[1] - px) * k, 2.5, pz + (q[2] - pz) * k)
						local hit = solidAt(solid, w.X, w.Y, w.Z)
						if hit then
							local l = r.cf:PointToObjectSpace(w)
							check(false, "застрянет", s, i, r.kind, r.turn, ("x=%.1f z=%.1f"):format(l.X, l.Z), hit.Name, hit.Size.X, hit.Size.Y, hit.Size.Z)
						end
					end
					px, pz = q[1], q[2]
				end
			end
			for _, sp in r.search do
				local x, z = RoomGen.toLocal(r, sp.part.Position)
				local ix, iz = r.grid:nearestFree(x, z)
				local gx, gz = r.grid:pos(ix, iz)
				check((gx - x) ^ 2 + (gz - z) ^ 2 < 7 ^ 2 and r.grid:path(0, -2, gx, gz), "ящик недоступен", s, i, r.kind)
			end
			r.model:Destroy()
		end
	end
end
print(("Карты: %d забегов без пересечений; %d комнат построено, деталей в среднем %d, максимум %d"):format(MAPS, rooms, partsSum // rooms, partsMax))

---------------------------------------------------------------- 2. прохождение
local built = {}
local orig = RoomGen.build
RoomGen.build = function(...) local r = orig(...); built[r.index] = r; return r end
local pls = game:GetService("Players")
local me = Mock.addPlayer("Tester")
local bot = Mock.addPlayer("Bot")
P[pls].LocalPlayer = me
Mock.client = true
Mock.run(Mock.server, "/src/server/Main.server.luau")
Mock.run(Mock.clientFolder, "/src/client/Main.client.luau")

local function flushErrors(where)
	if #Mock.errors > 0 then print("ОШИБКИ в", where); for i = 1, math.min(3, #Mock.errors) do print(Mock.errors[i]) end error("ошибки выполнения", 0) end
end
local avoid = false
local latest, chasing, deaths, by, ended, seen, blackout, overs = 1, false, 0, {}, nil, {}, false, 0
local function drain()
	for _, e in Mock.sent do
		if e[1] == "Room" then latest = e[2] elseif e[1] == "Chase" then chasing = e[2] elseif e[1] == "Jumpscare" then deaths += 1; by[e[2]] = (by[e[2]] or 0) + 1
		elseif e[1] == "Ending" then ended = e[2] elseif e[1] == "Blackout" then blackout = e[2] elseif e[1] == "NewRun" then latest = 1 elseif e[1] == "GameOver" then overs += 1 end
		seen[e[1]] = true
	end
	table.clear(Mock.sent)
end
local kinds = {}
local cam = workspace.CurrentCamera
local function tick()
	local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if r and cam.CameraType ~= Enum.CameraType.Scriptable then P[cam].CFrame = CFrame.lookAlong(r.Position + V(0, 1.5, 0), P[r].face or V(0, 0, -1)) end
	Mock.step(1 / 20)
	for _, m in workspace.Monsters:GetChildren() do kinds[m.Name] = true end
	drain()
	flushErrors("t=" .. Mock.time)
end
local function wait_(t) for _ = 1, t * 20 do tick() end end
local function root(p) return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
local function moveTo(p, target, speed)
	local n = 0
	while n < 600 do
		n += 1
		local r = root(p)
		if not r or p:GetAttribute("Dead") then tick(); return false end
		if p:GetAttribute("Hidden") then tick(); return false end
		local d = V(target.X - r.Position.X, 0, target.Z - r.Position.Z)
		check(d.Magnitude == d.Magnitude, "NaN", target.X, target.Z, r.Position.X, r.Position.Z, latest)
		if d.Magnitude < 1 then P[r].AssemblyLinearVelocity = V(0, 0, 0); return true end
		local m = math.min(d.Magnitude, speed / 20)
		P[r].face = d.Unit
		P[r].AssemblyLinearVelocity = d.Unit * speed
		p.Character:PivotTo(CFrame.lookAlong(V(r.Position.X, 3.2, r.Position.Z) + d.Unit * m, d.Unit))
		tick()
	end
	return false
end
local function roomOf(p) local r = root(p); if r then for i = latest, 1, -1 do local b = built[i]; if b and b.model.Parent and RoomGen.inside(b, r.Position) then return b end end end return nil end
local function go(p, room, x, z, speed)
	local r = root(p)
	if not r then return false end
	if avoid and room.kind == "hall" then -- как живой игрок: обходить Санитара
		x, z = room.grid:pos(room.grid:nearestFree(x, z))
		for _ = 1, 400 do
			local r2 = root(p)
			if not r2 or p:GetAttribute("Dead") then return false end
			local ax, az = RoomGen.toLocal(room, r2.Position)
			if (ax - x) ^ 2 + (az - z) ^ 2 < 9 then return true end
			local m = workspace.Monsters:FindFirstChild("Orderly")
			local mx, mz = 999, 999
			if m then mx, mz = RoomGen.toLocal(room, m.Position) end
			local path = room.grid:path(ax, az, x, z) or {}
			local n = path[2] or path[1]
			if (ax - mx) ^ 2 + (az - mz) ^ 2 < 15 ^ 2 then
				local ix, iz = room.grid:cell(ax, az)
				local best = (ax - mx) ^ 2 + (az - mz) ^ 2
				n = nil
				for dx = -1, 1 do for dz = -1, 1 do if room.grid:isFree(ix + dx, iz + dz) then
					local qx, qz = room.grid:pos(ix + dx, iz + dz)
					local dd = (qx - mx) ^ 2 + (qz - mz) ^ 2
					if dd > best then best, n = dd, { qx, qz } end
				end end end
			end
			if n then moveTo(p, room.cf * V(n[1], 3, n[2]), speed) else tick() end
		end
		return false
	end
	local ax, az = RoomGen.toLocal(room, r.Position)
	for _, n in room.grid:path(ax, az, x, z) or {} do if not moveTo(p, room.cf * V(n[1], 3, n[2]), speed) then return false end end
	return true
end
local function trigger(part, p)
	for _, c in part:GetChildren() do if P[c].ClassName == "ProximityPrompt" and c.Enabled ~= false then
		check((root(p).Position - part.Position).Magnitude < 10.5, "подсказка далеко", part.Name, (root(p).Position - part.Position).Magnitude)
		c.Triggered:Fire(p); return true end end
	return false
end
local stats = { hides = 0, keys = 0, fuses = 0 }
local function playRun(choice, careful)
	ended = nil
	avoid = careful
	wait_(8)
	local dl = deaths
	local guard, lastSeen, stuck = 0, 0, 0
	while not ended do
		guard += 1
		if latest == lastSeen then stuck += 1 else lastSeen, stuck = latest, 0 end
		if deaths ~= dl then dl = deaths; stuck = math.min(stuck, 300) end
		check(stuck < 900, "бот застрял", latest, built[latest].kind, "locked", built[latest].locked, "key", built[latest].keyFound, "solved", built[latest].solved, "deaths", deaths, "dead", me:GetAttribute("Dead"), "hidden", me:GetAttribute("Hidden"), "room", roomOf(me) and roomOf(me).index, "blackout", blackout, "t", Mock.time, "pos", root(me) and root(me).Position.X, root(me) and root(me).Position.Z)
		local p = me
		if p:GetAttribute("Dead") or not root(p) then tick() continue end
		if p:GetAttribute("Hidden") then
			if blackout then tick() else Mock.shared.Parent.Remotes.Act:FireServer("leave"); tick() end
			continue
		end
		local room = roomOf(p)
		if not room then tick() continue end
		if blackout and careful and room.kind ~= "hall" and not chasing then
			local done = false
			for _, h in room.hides do
				local hx, hz = RoomGen.toLocal(room, h.out.Position)
				if go(p, room, hx, hz, 19) and not p:GetAttribute("Dead") and trigger(h.zone, p) then done = true; stats.hides += 1 break end
			end
			if done then while blackout and not p:GetAttribute("Dead") do tick() end tick() continue end
		end
		local sp = chasing and 21 or room.kind == "hall" and (careful and 6 or 19) or 16
		if room.kind == "hall" then Mock.shared.Parent.Remotes.Act:FireServer("crouch", careful) else Mock.shared.Parent.Remotes.Act:FireServer("crouch", false) end
		if room.index < latest then
			local ex, ez = RoomGen.toLocal(room, room.exit.Position)
			if go(p, room, ex, ez, sp) then moveTo(p, room.exit * V(0, 3, -3), sp) end
			continue
		end
		if room.kind == "finale" then
			if chasing then go(p, room, 0, -14, 21); tick() continue end
			local b = choice == "take" and room.cradle or room.burner
			local x, z = RoomGen.toLocal(room, b.Position)
			go(p, room, x, z + 3.5, 11)
			if root(p) and not p:GetAttribute("Dead") then trigger(b, p) end
			tick()
			continue
		end
		if room.fusesNeed and not room.solved then
			for n = 1, room.fusesNeed do
				local f = room.model:FindFirstChild("Fuse" .. n)
				if f then
					local part = f:GetChildren()[1]
					local x, z = RoomGen.toLocal(room, part.Position)
					if go(p, room, x, z, sp) and root(p) and not p:GetAttribute("Dead") and f.Parent then trigger(part, p); stats.fuses += 1; tick() end
					break
				end
			end
			tick()
			continue
		end
		if room.locked and not room.keyFound then
			for _, s in room.search do if not s.used then
				local x, z = RoomGen.toLocal(room, s.part.Position)
				if go(p, room, x, z, sp) and root(p) and not p:GetAttribute("Dead") then trigger(s.part, p); wait_(0.6) end
				if s.key then stats.keys += 1 end
				break
			end end
			tick()
			continue
		end
		local ex, ez = RoomGen.toLocal(room, room.exit.Position)
		go(p, room, ex, ez, sp)
		if room.locked and root(p) and not p:GetAttribute("Dead") then trigger(room.door.slab, p) end
		tick()
	end
	return ended
end
local RUNS = tonumber(ARGS[3] or "2")
local SEED = tonumber(ARGS[4] or "0")
for r = 1, RUNS do
	math.randomseed(r * 31 + SEED * 1009)
	local t0, d0 = Mock.time, deaths
	if r == 3 then Mock.leave(bot) end
	local e = playRun(r % 2 == 1 and "take" or "burn", r % 3 ~= 0)
	print(("Забег %d: концовка «%s», %d с игрового времени, смертей %d"):format(r, e, Mock.time - t0, deaths - d0))
	wait_(36)
	check(latest == 1, "новый забег не начался")
end
-- бездействие: игрок светит на Плаксу и т.п. проверено случайно; здесь — гарантированные скримеры всех видов
local View = require(Mock.clientFolder.View)
for _, k in { "Orderly", "Weeper", "Manikin", "Draught", "Zero", "Closet" } do
	local fin = false
	View.jumpscare(k, function() fin = true end)
	wait_(2)
	check(fin, "скример завис", k)
end
Mock.leave(me)
local seenKinds, causes, ev = {}, {}, {}
for k in kinds do table.insert(seenKinds, k) end
for k, n in by do table.insert(causes, k .. "=" .. n) end
for k in seen do table.insert(ev, k) end
print("Монстры в деле: " .. table.concat(seenKinds, ", ") .. " | причины смертей: " .. table.concat(causes, ", "))
print("Укрытий использовано: " .. stats.hides .. ", ключей: " .. stats.keys .. ", предохранителей: " .. stats.fuses .. ", полных поражений: " .. overs .. ", побед в сохранении: " .. tostring(Mock.db.u1 and Mock.db.u1.wins))
print("События: " .. table.concat(ev, " "))
print("ВСЕ ТЕСТЫ ПРОЙДЕНЫ")
