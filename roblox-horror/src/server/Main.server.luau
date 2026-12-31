-- Ход игры: забег, двери, предметы, жизни, концовки
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Kit = require(Shared.Kit)
local RoomGen = require(script.Parent.RoomGen)
local Monsters = require(script.Parent.Monsters)
local V, CF = Vector3.new, CFrame.new

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local Ev = Instance.new("RemoteEvent") -- сервер -> клиент
Ev.Name = "Ev"
Ev.Parent = remotes
local Act = Instance.new("RemoteEvent") -- клиент -> сервер
Act.Name = "Act"
Act.Parent = remotes
remotes.Parent = RS

local NOTES = { [2] = "n1", [4] = "n2", [8] = "n3", [13] = "n4", [16] = "n6", [20] = "n5", [25] = "n7", [28] = "n8", [30] = "n9" }
local VOICE = { [1] = "vera0", [5] = "vera1", [11] = "vera2", [13] = "vera3", [15] = "vera4", [25] = "vera5", [28] = "vera6", [31] = "vera7", [36] = "vera8" }
local ACTS = { [1] = "act1", [13] = "act2", [25] = "act3" }

local data = {} -- player -> {wins, best, runs}
local info = {} -- player -> {look, hide, hideT}
local Run = nil

local store
pcall(function()
	store = DataStoreService:GetDataStore(Config.StoreName)
end)

------------------------------------------------------------------ помощники
local function fire(...)
	Ev:FireAllClients(...)
end

local function snapshot(player)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local st = info[player]
	if not root or not st or player:GetAttribute("Dead") then
		return nil
	end
	local vel = root.AssemblyLinearVelocity
	return {
		player = player, character = ch, pos = root.Position, look = st.look, hidden = st.hide ~= nil,
		speed = V(vel.X, 0, vel.Z).Magnitude, crouch = player:GetAttribute("Crouch") == true, light = player:GetAttribute("Light") == true,
	}
end

local function alive()
	local t = {}
	for _, p in Players:GetPlayers() do
		local s = snapshot(p)
		if s then
			table.insert(t, s)
		end
	end
	return t
end

local function pivot(player, cf)
	local ch = player.Character
	if ch and ch:FindFirstChild("HumanoidRootPart") then
		ch.HumanoidRootPart.AssemblyLinearVelocity = V(0, 0, 0)
		ch:PivotTo(cf)
	end
end

local function unhide(player)
	local st = info[player]
	if not st or not st.hide then
		return
	end
	local h = st.hide
	st.hide = nil
	h.user = nil
	player:SetAttribute("Hidden", false)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = false
		pivot(player, h.out)
	end
	Ev:FireClient(player, "Hide", false)
end

local function oldest()
	local i = Run.latest
	while Run.rooms[i - 1] do
		i -= 1
	end
	return i
end

local function spawnCF()
	local i = math.max(oldest(), Run.latest - 1)
	if Run.latest >= Config.ChaseFirst and Run.latest <= Config.ChaseLast then
		i = Run.rooms[Config.ChaseFirst] and Config.ChaseFirst or i
	end
	if Run.latest == Config.TotalRooms then
		i = Config.TotalRooms
	end
	local r = Run.rooms[i]
	return r.cf * CF(math.random(-15, 15) / 10, 3.2, -5)
end

local function respawn(player)
	if not player.Parent then
		return
	end
	player:LoadCharacter()
	local ch = player.Character
	local root = ch and ch:WaitForChild("HumanoidRootPart", 5)
	if not root then
		return
	end
	player:SetAttribute("Dead", false)
	player:SetAttribute("Battery", math.max(player:GetAttribute("Battery") or 100, 40))
	pivot(player, spawnCF())
	Ev:FireClient(player, "Spawn", Run.latest, Run.candles)
end

local newRun

local function gameOver()
	if Run.over then
		return
	end
	Run.over = true
	fire("GameOver")
	task.delay(9, newRun)
end

local function onDeath(player, by)
	if player:GetAttribute("Dead") or not Run or Run.over then
		return
	end
	unhide(player)
	player:SetAttribute("Dead", true)
	player:SetAttribute("Light", false)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = true
	end
	Run.candles -= 1
	Ev:FireClient(player, "Jumpscare", by, Config.RespawnTime)
	fire("Candles", Run.candles)
	if Run.candles <= 0 then
		task.delay(3, gameOver)
		return
	end
	local run = Run
	task.spawn(function()
		task.wait(Config.RespawnTime)
		while Run == run and run.chasing do -- погибшие ждут исхода погони
			task.wait(0.3)
		end
		if Run == run and not run.over and player.Parent then
			respawn(player)
		end
	end)
end

local function damage(player, n, by)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum or player:GetAttribute("Dead") then
		return
	end
	if hum.Health - n <= 0 then
		onDeath(player, by)
	else
		hum.Health -= n
		Ev:FireClient(player, "Hurt", by)
	end
end

Monsters.init({ alive = alive, info = snapshot, kill = onDeath, damage = damage, fire = fire })

------------------------------------------------------------------ комнаты
local openDoor

local function give(player, room, spot)
	if spot.key then
		room.keyFound = true
		fire("Toast", "got_key")
		fire("Snd", "key", spot.part.Position)
	elseif spot.loot == "battery" then
		player:SetAttribute("Battery", math.min(100, (player:GetAttribute("Battery") or 0) + Config.BatteryPickup))
		Ev:FireClient(player, "Toast", "got_battery")
		Ev:FireClient(player, "Snd", "click", spot.part.Position)
	elseif spot.loot == "pills" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Health = math.min(hum.MaxHealth, hum.Health + 50)
		end
		Ev:FireClient(player, "Calm")
		Ev:FireClient(player, "Toast", "got_pills")
	else
		Ev:FireClient(player, "Toast", "nothing")
	end
end

local function setupSearch(room, rng)
	for _, s in room.search do
		local roll = rng:NextNumber()
		s.loot = roll < 0.3 and "battery" or roll < 0.42 and "pills" or nil
	end
	if room.locked then
		room.search[rng:NextInteger(1, #room.search)].key = true
	end
	for _, s in room.search do
		local prompt = Kit.prompt(s.part, "search", "drawer", 0.5, 7)
		prompt.Triggered:Connect(function(player)
			if s.used or player:GetAttribute("Dead") or player:GetAttribute("Hidden") then
				return
			end
			s.used = true
			prompt.Enabled = false
			fire("Snd", "drawer", s.part.Position)
			local cf = s.model:GetPivot()
			if s.hinge then
				local edge = cf * CF(0.8, 0, 0)
				Kit.tween(s.model, edge * CFrame.Angles(0, -1.7, 0) * edge:Inverse() * cf, 0.6)
			elseif s.slide > 0 then
				Kit.tween(s.model, cf * CF(0, 0, -s.slide), 0.4)
			end
			task.wait(0.35)
			give(player, room, s)
		end)
	end
end

local function setupHides(room)
	for _, h in room.hides do
		local prompt = Kit.prompt(h.zone, "hide", "wardrobe", 0.15, 8)
		prompt.Triggered:Connect(function(player)
			local st = info[player]
			local s = snapshot(player)
			if not s or st.hide or h.user then
				return
			end
			h.user, st.hide, st.hideT, st.warned = player, h, 0, false
			local root = player.Character.HumanoidRootPart
			player:SetAttribute("Hidden", true)
			player:SetAttribute("Light", false)
			root.Anchored = true
			pivot(player, h.cf)
			Ev:FireClient(player, "Hide", true, h.cf)
			fire("Snd", "closet", h.zone.Position)
			local o = room.orderly -- прятаться на глазах у бегущего Санитара бесполезно
			if o and not o.gone and o.state == "run" and (o.pos - s.pos).Magnitude < 12 then
				task.wait(1)
				if st.hide == h then
					onDeath(player, "Orderly")
				end
			end
		end)
	end
end

local function addNote(room, key)
	local x, z = room.grid:randomFree(room.rng, 8)
	local ix, iz = room.grid:nearestFree(math.clamp(x, -6, 6), z)
	x, z = room.grid:pos(ix, iz)
	local cf = room.cf * CF(x, 0.12, z)
	local p = Kit.part(room.model, V(1.3, 0.05, 1.7), cf * CFrame.Angles(0, 0.5, 0), Color3.fromRGB(230, 215, 170), Enum.Material.SmoothPlastic, { Name = "Note" })
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 220, 150), 6, 0.9
	l.Parent = p
	Kit.prompt(p, "read", "note", 0.1, 8).Triggered:Connect(function(player)
		Ev:FireClient(player, "Note", key)
	end)
end

local function setupHall(room, count)
	room.fusesNeed, room.fuses = count, 0
	local used = {}
	for n = 1, count do
		local x, z
		for _ = 1, 60 do
			x, z = room.grid:randomFree(room.rng, 12)
			local ok = true
			for _, u in used do
				if (u[1] - x) ^ 2 + (u[2] - z) ^ 2 < 16 * 16 then
					ok = false
				end
			end
			if ok then
				break
			end
		end
		table.insert(used, { x, z })
		local m = Kit.model(room.model, "Fuse" .. n)
		local cf = room.cf * CF(x, 0, z)
		local base = Kit.part(m, V(1.4, 1.6, 1.4), cf * CF(0, 0.8, 0), Kit.C.wood, Enum.Material.Wood)
		Kit.cyl(m, 1, 0.45, cf * CF(0, 2.1, 0), Kit.C.glass, Enum.Material.Glass, { Transparency = 0.3 })
		local core = Kit.cyl(m, 0.8, 0.15, cf * CF(0, 2.1, 0), Color3.fromRGB(255, 170, 60), Enum.Material.Neon)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 170, 60), 10, 1.2
		l.Parent = core
		local prompt = Kit.prompt(base, "take", "fuse", 0.8, 8)
		prompt.Triggered:Connect(function(player)
			if m.Parent == nil or player:GetAttribute("Dead") then
				return
			end
			local at = base.Position
			m:Destroy()
			room.fuses += 1
			fire("Snd", "fuse", at)
			fire("Toast", "got_fuse", room.fuses, count)
			if room.fuses >= count then
				room.solved = true
				fire("Objective", "obj_exit")
				fire("Snd", "alarm", room.exit.Position + V(0, 6, 0))
				if room.orderly and not room.orderly.gone then
					room.orderly.hear(room.exit * V(0, 0, 6)) -- сирена зовёт его к выходу
				end
			else
				fire("Objective", "obj_fuse", room.fuses, count)
			end
		end)
	end
end

local function current(run)
	return function()
		return Run == run and not run.over
	end
end

local function build(i)
	local run = Run
	local p = run.plan[i]
	local rng = Random.new(run.seed + i * 977)
	local room = RoomGen.build(run.folder, i, p, rng)
	room.rng = rng
	run.rooms[i] = room
	local special = Config.HallRooms[i] or Config.SafeRooms[i] or p.kind == "chase" or p.kind == "finale" or p.kind == "lobby"
	room.special = special
	if not special and #room.search >= 3 and i > 2 and (i == 3 or rng:NextNumber() < 0.3) then
		room.locked = true
		local prompt = Kit.prompt(room.door.slab, "open", "door", 0.4, 9)
		prompt.Triggered:Connect(function(player)
			if room.keyFound then
				prompt.Enabled = false
				openDoor(i)
			else
				Ev:FireClient(player, "Toast", "need_key")
				Ev:FireClient(player, "Snd", "locked", room.door.slab.Position)
			end
		end)
	end
	setupSearch(room, rng)
	setupHides(room)
	if NOTES[i] then
		addNote(room, NOTES[i])
	end
	if Config.HallRooms[i] then
		setupHall(room, Config.HallRooms[i])
	elseif i == 15 or (i > 15 and not special and i ~= 19 and rng:NextNumber() < 0.28) then
		room.spawnKind = "weeper"
	elseif i == 19 or (i > 19 and not special and rng:NextNumber() < 0.3) then
		room.spawnKind = "manikin"
	end
	return room
end

local function cleanup()
	local keep = Run.latest - Config.KeepBehind
	for i, room in Run.rooms do
		if i < keep then
			for _, h in room.hides do
				if h.user then
					unhide(h.user)
				end
			end
			for _, p in alive() do
				if RoomGen.inside(room, p.pos) then
					pivot(p.player, Run.rooms[keep].cf * CF(0, 3.2, -4))
				end
			end
			room.model:Destroy()
			Run.rooms[i] = nil
		end
	end
	local first = Run.rooms[keep]
	if first and not first.sealed then
		first.sealed = true
		RoomGen.seal(first)
	end
end

local function startChase(run)
	run.chasing = true
	fire("Objective", "obj_run")
	fire("Chase", true)
	fire("Danger", "zero")
	task.spawn(function()
		task.wait(3)
		if Run ~= run or run.over then
			return
		end
		local first = run.rooms[Config.ChaseFirst - 1] and Config.ChaseFirst - 1 or oldest()
		local z = Monsters.zero(function(i)
			return run.rooms[i]
		end, first, Config.TotalRooms, current(run))
		while Run == run and not run.over do
			task.wait(0.25)
			local any, outside = 0, 0
			local final = run.rooms[Config.TotalRooms]
			for _, p in alive() do
				any += 1
				if not (final and RoomGen.inside(final, p.pos)) then
					outside += 1
				end
			end
			if any > 0 and outside == 0 and run.latest == Config.TotalRooms then
				run.escaped = true
				break
			elseif any == 0 then
				break
			elseif z.gone then
				run.escaped = run.latest == Config.TotalRooms
				break
			end
		end
		Monsters.remove(z)
		fire("Chase", false)
		run.chasing = false
		if run.escaped and Run == run then
			local door = run.rooms[Config.TotalRooms - 1].door
			door.slab.CanCollide = true
			Kit.tween(door.model, door.closed, 0.3)
			fire("Snd", "slam", door.slab.Position)
			fire("Objective", "obj_choice")
			for _, p in alive() do -- отставших забираем внутрь
				if not RoomGen.inside(run.rooms[Config.TotalRooms], p.pos) then
					pivot(p.player, spawnCF())
				end
			end
		else
			run.chaseArmed = true -- все погибли: погоня начнётся снова
		end
	end)
end

local function enter(i)
	local run = Run
	local room = run.rooms[i]
	fire("Room", i, room.kind)
	if ACTS[i] then
		fire("Act", ACTS[i])
	end
	if VOICE[i] then
		task.delay(ACTS[i] and 5 or 1.5, function()
			if Run == run then
				fire("Voice", VOICE[i])
			end
		end)
	end
	for _, p in Players:GetPlayers() do
		local d = data[p]
		if d and i > d.best then
			d.best = i
			p.leaderstats.Best.Value = i
		end
	end
	if room.kind == "safe" then
		run.candles = math.min(run.candles + 1, Config.Candles + Config.CandlesPerPlayer * #Players:GetPlayers())
		fire("Candles", run.candles)
		for _, p in alive() do
			local hum = p.character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.Health = hum.MaxHealth
			end
		end
	elseif room.kind == "hall" then
		Monsters.orderly(room, function()
			return Run == run and not run.over and run.rooms[i] == room and run.latest <= i + 1
		end)
		fire("Objective", "obj_fuse", 0, room.fusesNeed)
		fire("Danger", "orderly")
	elseif i == Config.ChaseFirst then
		run.chaseArmed = true
	elseif room.kind == "finale" then
		local function ending(kind)
			return function(player)
				if run.over or Run ~= run or player:GetAttribute("Dead") or run.chasing then
					return
				end
				run.over = true
				fire("Ending", kind)
				for _, p in Players:GetPlayers() do
					local d = data[p]
					if d then
						d.wins += 1
						p.leaderstats.Wins.Value = d.wins
					end
				end
				task.delay(32, newRun)
			end
		end
		Kit.prompt(room.cradle, "take_back", "take_obj", 2, 9).Triggered:Connect(ending("take"))
		Kit.prompt(room.burner, "burn", "burn_obj", 2, 9).Triggered:Connect(ending("burn"))
	end
	if room.spawnKind then
		Monsters[room.spawnKind](room, function()
			return Run == run and not run.over and run.rooms[i] == room and run.latest <= i + 2
		end)
		if i == 15 or i == 19 then
			fire("Danger", room.spawnKind)
		end
	end
	-- Сквозняк
	if not room.special and i > Config.DraughtFirstRoom and i < Config.ChaseFirst - 1 and not run.draught and i - run.lastDraught >= 2
		and (i == Config.DraughtFirstRoom + 1 or room.rng:NextNumber() < 0.34) and #room.hides > 0 then
		run.draught, run.lastDraught = true, i
		task.delay(room.rng:NextNumber(1.5, 6), function()
			if Run == run and not run.over and not (run.rooms[run.latest].special) then
				Monsters.draught(run.rooms, function()
					return oldest(), run.latest
				end, current(run))
			end
			run.draught = false
		end)
	end
end

function openDoor(i)
	local room = Run.rooms[i]
	local d = room and room.door
	if not d or d.isOpen then
		return
	end
	d.isOpen = true
	d.slab.CanCollide = false
	Kit.tween(d.model, d.closed * CFrame.Angles(0, room.kind == "chase" and 1.9 or 1.75, 0), room.kind == "chase" and 0.25 or 0.9)
	fire("Snd", room.act == 3 and "doorMetal" or "door", d.slab.Position)
	Run.latest = i + 1
	for k = i + 1, math.min(i + 1 + Config.GenerateAhead, Config.TotalRooms) do
		if not Run.rooms[k] then
			build(k)
		end
	end
	cleanup()
	enter(i + 1)
end

function newRun()
	if Run then
		Run.over = true
		Monsters.clear()
		for _, p in Players:GetPlayers() do
			unhide(p)
		end
		Run.folder:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Rooms"
	folder.Parent = workspace
	local seed = math.random(1, 1e7)
	Run = { seed = seed, plan = RoomGen.plan(Random.new(seed), Config.TotalRooms), rooms = {}, folder = folder, latest = 1, lastDraught = 0,
		candles = Config.Candles + Config.CandlesPerPlayer * math.max(1, #Players:GetPlayers()), over = false }
	for k = 1, 1 + Config.GenerateAhead do
		build(k)
	end
	RoomGen.seal(Run.rooms[1])
	fire("NewRun")
	for _, p in Players:GetPlayers() do
		if info[p] then
			p:SetAttribute("Battery", 100)
			respawn(p)
		end
	end
	enter(1)
end

------------------------------------------------------------------ игроки
local function save(player)
	local d = data[player]
	if store and d and d.loaded then
		pcall(function()
			store:SetAsync("u" .. player.UserId, { wins = d.wins, best = d.best, runs = d.runs })
		end)
	end
end

local function join(player)
	if info[player] then
		return
	end
	info[player] = { look = V(0, 0, -1) }
	local d = { wins = 0, best = 1, runs = 1, loaded = false }
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, n in { "Wins", "Best" } do
		local v = Instance.new("IntValue")
		v.Name = n
		v.Parent = ls
	end
	ls.Parent = player
	player:SetAttribute("Battery", 100)
	player.CharacterAdded:Connect(function(ch)
		local hum = ch:WaitForChild("Humanoid")
		hum.BreakJointsOnDeath = false
		hum.Died:Connect(function()
			onDeath(player, "Closet")
		end)
	end)
	if store then
		local ok, saved = pcall(function()
			return store:GetAsync("u" .. player.UserId)
		end)
		d.loaded = ok
		if ok and type(saved) == "table" then
			d.wins, d.best, d.runs = saved.wins or 0, saved.best or 1, (saved.runs or 0) + 1
		end
	end
	if not player.Parent then
		return
	end
	data[player] = d
	ls.Wins.Value, ls.Best.Value = d.wins, d.best
	if Run and not Run.over then
		while Run.chasing do
			task.wait(0.3)
		end
		respawn(player)
	end
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	unhide(player)
	save(player)
	info[player], data[player] = nil, nil
end)
game:BindToClose(function()
	for _, p in Players:GetPlayers() do
		save(p)
	end
end)

Act.OnServerEvent:Connect(function(player, what, value)
	local st = info[player]
	if not st or type(what) ~= "string" then
		return
	end
	if what == "look" and typeof(value) == "Vector3" and value.Magnitude > 0.5 and value.Magnitude < 1.5 then
		st.look = value.Unit
	elseif what == "light" and type(value) == "boolean" then
		player:SetAttribute("Light", value and not st.hide and not player:GetAttribute("Dead") and (player:GetAttribute("Battery") or 0) > 0)
	elseif what == "crouch" and type(value) == "boolean" then
		player:SetAttribute("Crouch", value)
	elseif what == "leave" then
		unhide(player)
	elseif what == "ready" and Run and not Run.over then
		Ev:FireClient(player, "Hello", Run.latest, Run.candles, ACTS[Run.latest] or RoomGen.act(Run.latest) == 1 and "act1" or RoomGen.act(Run.latest) == 2 and "act2" or "act3", Run.rooms[Run.latest].kind)
	end
end)

newRun()
for _, p in Players:GetPlayers() do
	task.spawn(join, p)
end

------------------------------------------------------------------ главный цикл
local slow = 0
RunService.Heartbeat:Connect(function(dt)
	if not Run or Run.over then
		return
	end
	local room = Run.rooms[Run.latest]
	local list = alive()
	if room.door and not room.door.isOpen and not room.locked and (not room.fusesNeed or room.solved) then
		local range = room.kind == "chase" and 16 or 8.5
		for _, p in list do
			if (p.pos - (room.exit.Position + V(0, 3, 0))).Magnitude < range and RoomGen.inside(room, p.pos) then
				openDoor(Run.latest)
				break
			end
		end
	end
	if Run.chaseArmed and not Run.chasing then
		local start = Run.rooms[Config.ChaseFirst]
		for _, p in list do
			if start and RoomGen.toLocal(start, p.pos) and RoomGen.inside(start, p.pos) then
				local _, z = RoomGen.toLocal(start, p.pos)
				if z < -3 then
					Run.chaseArmed = false
					for _, q in list do -- собираем команду вместе
						if q.player ~= p.player and not RoomGen.inside(start, q.pos) then
							unhide(q.player)
							pivot(q.player, start.cf * CF(0, 3.2, -8))
						end
					end
					startChase(Run)
					break
				end
			end
		end
	end
	slow += dt
	if slow >= 0.5 then
		for _, p in list do
			local pl = p.player
			if p.light then
				local b = (pl:GetAttribute("Battery") or 0) - Config.BatteryDrain * slow
				pl:SetAttribute("Battery", math.max(0, b))
				if b <= 0 then
					pl:SetAttribute("Light", false)
				end
			end
			local st = info[pl]
			if st and st.hide then
				st.hideT += slow
				if st.hideT > Config.MaxHide - 6 and not st.warned then
					st.warned = true
					Ev:FireClient(pl, "Toast", "closet_warn")
					Ev:FireClient(pl, "Danger", "closet")
				elseif st.hideT > Config.MaxHide then
					unhide(pl)
					damage(pl, 40, "Closet")
				end
			end
			if p.pos.Y < -20 then
				pivot(pl, spawnCF())
			end
		end
		slow = 0
	end
end)

task.spawn(function()
	while true do
		task.wait(120)
		for _, p in Players:GetPlayers() do
			save(p)
		end
	end
end)
