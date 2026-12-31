-- Генератор комнат: стены, свет, мебель, укрытия, путь, сетка
local RS = game:GetService("ReplicatedStorage")
local Kit = require(RS.Shared.Kit)
local Grid = require(RS.Shared.Grid)
local Config = require(RS.Shared.Config)
local Props = require(script.Parent.Props)
local C, M, part, cyl = Kit.C, Kit.M, Kit.part, Kit.cyl
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local RoomGen = {}

local DOOR_W, DOOR_H = 6, 9
local warm, cold = Color3.fromRGB(255, 206, 140), Color3.fromRGB(190, 214, 220)
local sick, redL, blue = Color3.fromRGB(170, 205, 140), Color3.fromRGB(255, 50, 34), Color3.fromRGB(120, 150, 220)

-- W, L, H, свет, наборы мебели у стен, плитка на стенах
local Kinds = {
	lobby = { 40, 42, 14, warm, { "bench", "plant", "radiator", "bench", "wardrobe" }, deco = { "window", "poster", "clock" } },
	corridor = { 14, 46, 11, sick, { "wardrobe", "bench", "gurneyS", "radiator", "iv" }, deco = { "poster", "stain", "pipes", "window" } },
	ward = { 34, 44, 12, cold, { "bed", "bed", "iv", "bed", "wardrobe", "desk" }, deco = { "window", "stain", "drawing" } },
	office = { 26, 28, 11, warm, { "desk", "shelf", "cabinet", "wardrobe", "plant", "tv" }, deco = { "clock", "poster", "window" } },
	bath = { 26, 34, 11, sick, { "sink", "stall", "sink", "wardrobe", "stall", "radiator" }, deco = { "stain", "pipes" }, tile = true },
	dining = { 40, 48, 13, warm, { "bench", "wardrobe", "radiator", "cabinet" }, deco = { "window", "poster", "clock" }, center = "table" },
	play = { 34, 38, 12, warm, { "toys", "crib", "horse", "wardrobe", "piano", "desk" }, deco = { "drawing", "drawing", "window" } },
	surgery = { 34, 38, 12, cold, { "cabinet", "console", "sink", "iv", "wardrobe", "desk" }, deco = { "clock", "stain" }, tile = true, center = "gurney" },
	archive = { 36, 44, 12, sick, { "shelf", "shelf", "wardrobe", "desk" }, deco = { "stain", "pipes" }, center = "shelf" },
	boiler = { 32, 42, 14, redL, { "boiler", "wardrobe", "shelf", "console" }, deco = { "pipes", "pipes", "stain" } },
	lab = { 36, 42, 12, cold, { "tank", "console", "tank", "wardrobe", "cabinet", "desk" }, deco = { "pipes", "poster" }, tile = true },
	safe = { 24, 26, 11, warm, { "desk", "plant", "tv", "bench", "radiator" }, deco = { "clock", "drawing" } },
	hall = { 60, 72, 16, cold, { "wardrobe", "bed", "cabinet", "desk", "bench", "wheelchair" }, deco = { "window", "stain", "poster" }, center = "hall" },
	chase = { 18, 72, 12, redL, {}, deco = { "pipes", "stain" } },
	finale = { 60, 62, 22, blue, { "tank", "console", "tank" }, deco = { "pipes", "drawing" } },
}
RoomGen.Kinds = Kinds

local Pool = {
	{ "corridor", "ward", "office", "bath", "corridor", "dining" },
	{ "corridor", "ward", "play", "bath", "corridor", "play" },
	{ "corridor", "lab", "surgery", "boiler", "archive", "corridor" },
}

function RoomGen.act(i)
	return i <= 12 and 1 or i <= 24 and 2 or 3
end

function RoomGen.kindFor(i, rng, last)
	if i == 1 then
		return "lobby"
	elseif i == Config.TotalRooms then
		return "finale"
	elseif Config.SafeRooms[i] then
		return "safe"
	elseif Config.HallRooms[i] then
		return "hall"
	elseif i >= Config.ChaseFirst and i <= Config.ChaseLast then
		return "chase"
	end
	local pool = Pool[RoomGen.act(i)]
	local k
	repeat
		k = pool[rng:NextInteger(1, #pool)]
	until k ~= last
	return k
end

-- стена от точки a до b (локальные координаты), дверь по центру at (или nil). Лицо стены: -Z при взгляде из a в b справа
local function wall(room, ax, az, bx, bz, at)
	local m, cf, H = room.shell, room.cf, room.H
	local dx, dz = bx - ax, bz - az
	local len = math.sqrt(dx * dx + dz * dz)
	local base = CFrame.lookAlong(V(ax, 0, az), V(dx / len, 0, dz / len))
	local tile = room.def.tile
	local function seg(s, e)
		local l = e - s
		if l < 0.05 then
			return
		end
		local c = cf * base * CF(0, 0, -(s + e) / 2)
		part(m, V(1, 5, l), c * CF(0, 2.5, 0), room.paint, tile and M.CeramicTiles or M.Plaster)
		part(m, V(1, H - 5, l), c * CF(0, 5 + (H - 5) / 2, 0), tile and C.tile or C.plasterDark, tile and M.CeramicTiles or M.Plaster)
		part(m, V(1.16, 0.2, l), c * CF(0, 5, 0), C.trim, M.Wood, { CanCollide = false, CastShadow = false })
		part(m, V(1.3, 0.7, l), c * CF(0, 0.35, 0), C.trim, M.Wood, { CanCollide = false, CastShadow = false })
	end
	if at then
		seg(0, at - DOOR_W / 2)
		seg(at + DOOR_W / 2, len)
		local c = cf * base * CF(0, 0, -at)
		part(m, V(1, H - DOOR_H, DOOR_W), c * CF(0, DOOR_H + (H - DOOR_H) / 2, 0), C.plasterDark, M.Plaster)
		for _, s in { -1, 1 } do
			part(m, V(1.4, DOOR_H, 0.5), c * CF(0, DOOR_H / 2, s * (DOOR_W / 2 - 0.2)), C.trim, M.Wood, { CastShadow = false })
		end
		part(m, V(1.4, 0.5, DOOR_W), c * CF(0, DOOR_H - 0.2, 0), C.trim, M.Wood, { CastShadow = false })
	else
		seg(0, len)
	end
end

local function block(room, x, z, hx, hz)
	table.insert(room.blocks, { x, z, hx, hz })
end

local function buildDoor(room, number, sign)
	local d = Kit.model(room.model, "Door")
	local cf = room.exit -- смотрит наружу, центр проёма на полу
	local slab = part(d, V(DOOR_W - 0.7, DOOR_H - 0.6, 0.35), cf * CF(0, DOOR_H / 2 - 0.2, 0.2), room.act == 3 and C.metal or C.woodDark, room.act == 3 and M.CorrodedMetal or M.Wood, { Name = "Slab" })
	for _, y in { 2.3, 6.3 } do
		part(d, V(DOOR_W - 2, 2.9, 0.12), cf * CF(0, y, 0.42), room.act == 3 and C.rust or C.wood, room.act == 3 and M.CorrodedMetal or M.Wood)
	end
	Kit.ball(d, V(0.45, 0.45, 0.6), cf * CF(2.1, 4.2, 0.6), C.brass, M.Metal)
	local plate = part(d, V(1.5, 0.9, 0.08), cf * CF(0, 7.6, 0.52) * A(0, math.pi, 0), C.paper, M.Metal)
	Kit.text(plate, Enum.NormalId.Front, string.format("%02d", number), sign, C.red, Enum.Font.SpecialElite, C.paper)
	d.WorldPivot = cf * CF(-DOOR_W / 2 + 0.35, 0, 0.2)
	room.door = { model = d, slab = slab, closed = d:GetPivot(), isOpen = false }
end

-- opts: turn = "S"|"L"|"R"
function RoomGen.build(parent, index, plan, rng)
	local kind, cf, turn = plan.kind, plan.cf, plan.turn
	local def = Kinds[kind]
	local W, L, H = def[1], plan.L, def[3]
	local model = Kit.model(nil, "Room" .. index)
	model:SetAttribute("Index", index)
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Act", RoomGen.act(index))
	local room = {
		index = index, kind = kind, cf = cf, W = W, L = L, H = H, def = def, act = RoomGen.act(index), model = model,
		search = {}, hides = {}, blocks = {}, corners = {}, lamps = {}, paint = ({ C.paint, C.paint2, C.paint3 })[RoomGen.act(index)],
	}
	room.shell = Kit.model(model, "Shell")
	local hw = W / 2
	local ez = -(L - 7) -- глубина бокового выхода
	room.exit = RoomGen.exit(kind, cf, turn, L)
	if turn == "S" then
		room.path = { cf * V(0, 3, -1), cf * V(0, 3, -L) }
	else
		local s = turn == "L" and -1 or 1
		room.path = { cf * V(0, 3, -1), cf * V(0, 3, ez), cf * V(s * hw, 3, ez) }
	end
	room.turn = turn

	-- пол, потолок
	local floorMat = (def.tile and M.CeramicTiles) or (room.act == 3 and M.Concrete) or M.WoodPlanks
	local floorCol = def.tile and C.tileDark or (room.act == 3 and Color3.fromRGB(72, 70, 66)) or Color3.fromRGB(74, 58, 44)
	part(room.shell, V(W, 1, L), cf * CF(0, -0.5, -L / 2), floorCol, floorMat, { Name = "Floor" })
	part(room.shell, V(W, 1, L), cf * CF(0, H + 0.5, -L / 2), C.plasterDark, M.Plaster, { Name = "Ceiling" })
	-- стены: внутренняя половина толщины внутри комнаты
	wall(room, -hw + 0.5, 0, -hw + 0.5, -L, turn == "L" and -ez or nil)
	wall(room, hw - 0.5, 0, hw - 0.5, -L, turn == "R" and -ez or nil)
	wall(room, -hw + 1, -0.5, hw - 1, -0.5, hw - 1)
	wall(room, -hw + 1, -L + 0.5, hw - 1, -L + 0.5, turn == "S" and hw - 1 or nil)

	-- свет
	local dark = kind ~= "safe" and kind ~= "lobby" and kind ~= "finale" and kind ~= "chase" and rng:NextNumber() < 0.22 + index * 0.008
	model:SetAttribute("Dark", dark)
	local rows = math.max(1, math.floor(L / 20 + 0.5))
	local cols = W >= 44 and 2 or 1
	for r = 1, rows do
		for c = 1, cols do
			local x = cols == 2 and (c == 1 and -W / 4 or W / 4) or 0
			local lit = not dark and (rng:NextNumber() < 0.8 or kind == "safe")
			local l = Kit.lamp(model, cf * CF(x, H - 0.25, -L * (r - 0.5) / rows), def[4], lit and (kind == "chase" and 1.1 or 0.75) or 0, kind == "chase" and 24 or 26, r == 1 and c == 1)
			if not lit then
				l.Material = M.Glass
				l.Color = C.trim
			end
			l:SetAttribute("Flicker", rng:NextNumber() < 0.35)
			l:SetAttribute("Room", index)
			table.insert(room.lamps, l)
		end
	end
	-- балки
	if H >= 13 or room.act == 3 then
		for z = -8, -L + 6, -12 do
			part(room.shell, V(W - 2, 0.8, 0.9), cf * CF(0, H - 0.4, z), C.trim, M.Wood, { CanCollide = false })
		end
	end

	-- мебель вдоль стен
	local furn = def[5]
	local order, hidesPlaced, searchPlaced = {}, 0, 0
	local function nextKind()
		if #order == 0 then
			for _, k in furn do
				table.insert(order, k)
			end
			for i = #order, 2, -1 do
				local j = rng:NextInteger(1, i)
				order[i], order[j] = order[j], order[i]
			end
		end
		return table.remove(order)
	end
	if #furn > 0 then
		for _, side in rng:NextNumber() < 0.5 and { -1, 1 } or { 1, -1 } do
			local z = -3.5
			local first = true
			while z > -L + 5 do
				local k = nextKind()
				if first and hidesPlaced == 0 and kind ~= "safe" and kind ~= "finale" then
					k = "wardrobe"
				end
				first = false
				local name = k == "gurneyS" and "gurney" or k
				local s = Props.Size[name]
				local wid, dep = s.X, s.Z
				local sideways = k == "gurneyS" or (kind == "corridor" and name == "bed")
				if sideways then
					wid, dep = s.Z, s.X
				end
				local zc = z - wid / 2
				local doorHere = turn ~= "S" and ((turn == "L") == (side == -1)) and math.abs(zc - ez) < wid / 2 + 4.5
				if zc - wid / 2 < -L + 1.5 then
					break
				end
				-- в узком коридоре проход важнее
				if doorHere or hw - 1 - dep < 3 or (k == "wardrobe" and hidesPlaced >= 4 and kind ~= "hall") then
					z -= 3
				else
					local base = cf * CF(side * (hw - 1.05), 0, zc) * A(0, side * math.pi / 2, 0)
					if sideways then
						base = cf * CF(side * (hw - 1.05 - dep / 2), 0, z)
					end
					Props[name](model, base, rng, room)
					block(room, side * (hw - 1 - dep / 2), zc, dep / 2, wid / 2)
					if name == "wardrobe" then
						hidesPlaced += 1
					elseif #room.search > searchPlaced then
						searchPlaced = #room.search
					end
					z -= wid + rng:NextNumber(1, 4)
				end
			end
			-- украшения
			local dz = -7
			while dz > -L + 5 do
				local blocked = turn ~= "S" and ((turn == "L") == (side == -1)) and math.abs(dz - ez) < 8
				if not blocked and rng:NextNumber() < 0.75 then
					Props[def.deco[rng:NextInteger(1, #def.deco)]](model, cf * CF(side * (hw - 1.02), 0, dz) * A(0, side * math.pi / 2, 0), rng)
				end
				dz -= 9
			end
		end
	end

	-- центр комнаты
	if def.center == "table" then
		for _, x in { -9, 9 } do
			for z = -13, -L + 16, -11 do
				Props.table(model, cf * CF(x, 0, z + 2), rng)
				block(room, x, z, 3, 3)
			end
		end
	elseif def.center == "gurney" then
		Props.gurney(model, cf * CF(7.5, 0, -L / 2 + 4), rng)
		block(room, 7.5, -L / 2 + 0.3, 1.8, 3.8)
		cyl(model, 0.7, 4.4, cf * CF(7.5, H - 2.4, -L / 2), C.metal, M.Metal, { CanCollide = false })
		cyl(model, 2, 0.3, cf * CF(7.5, H - 1, -L / 2), C.metal, M.Metal, { CanCollide = false })
	elseif def.center == "shelf" then
		for _, x in { -9, 9 } do
			for z = -14, -L + 18, -10 do
				Props.shelf(model, cf * CF(x, 0, z + 1), rng, room)
				block(room, x, z, 3.5, 1.4)
			end
		end
	elseif def.center == "hall" then
		for _, x in { -19, -9.5, 9.5, 19 } do
			for z = -14, -L + 14, -12 do
				local roll = rng:NextNumber()
				if roll < 0.35 then
					Props.pillar(model, cf * CF(x, 0, z + 1.5), rng, room)
					block(room, x, z, 1.5, 1.5)
				elseif roll < 0.65 then
					Props.shelf(model, cf * CF(x, 0, z + 1), rng, room)
					block(room, x, z, 3.5, 1.4)
				elseif roll < 0.85 then
					Props.bed(model, cf * CF(x, 0, z + 4), rng)
					block(room, x, z, 2, 4)
				end
			end
		end
	end

	if kind == "chase" then
		local side = rng:NextNumber() < 0.5 and 1 or -1
		for z = -14, -L + 14, -11 do -- преграды змейкой: всегда остаётся проход
			local names = { "gurney", "shelf", "bed" }
			local n = names[rng:NextInteger(1, 3)]
			if n == "shelf" then
				Props.shelf(model, cf * CF(side * 4.3, 0, z + 1), rng)
				block(room, side * 4.3, z, 3.5, 1.1)
			else
				Props[n](model, cf * CF(side * 0.8, 0, z) * A(0, -side * math.pi / 2, 0) * CF(0, 0, 0), rng)
				block(room, side * 4.6, z, 3.8, 2)
			end
			side = -side
		end
	elseif kind == "lobby" then
		local desk = cf * CF(-11, 0, -19) * A(0, -math.pi / 2, 0)
		part(model, V(12, 4, 2), desk * CF(0, 2, 0), C.wood, M.Wood)
		part(model, V(12.6, 0.3, 2.8), desk * CF(0, 4.1, 0), C.woodDark, M.Wood)
		local sg = part(model, V(8, 1.4, 0.2), desk * CF(0, 10, 0), C.paint, M.Wood)
		Kit.text(sg, Enum.NormalId.Front, "", "sign_reception", C.paper)
		block(room, -11, -19, 1.6, 6.4)
	elseif kind == "finale" then
		local c = cf * CF(0, 0, -36)
		cyl(model, 1, 26, c * CF(0, 0.5, 0), C.metal, M.DiamondPlate)
		cyl(model, 0.6, 18, c * CF(0, 1.2, 0), C.black, M.Metal)
		for i = 0, 7 do -- рёбра Колыбели
			local b = c * A(0, i * math.pi / 4, 0)
			for k = 0, 5 do
				local a = k * 0.27
				part(model, V(0.9, 4, 0.9), b * CF(0, 3 + k * 2.6, -9.2 + math.sin(a) * a * 3.6) * A(a * 0.8, 0, 0), C.rust, M.CorrodedMetal, { CanCollide = k == 0 })
			end
		end
		Props.crib(model, c * CF(0, 1.5, 2.5), rng)
		block(room, 0, -36, 13, 13)
		local glow = part(model, V(1, 1, 1), c * CF(0, 9, 0), blue, M.Neon, { CanCollide = false, Transparency = 0.3, Name = "Core" })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = blue, 46, 2, true
		l.Parent = glow
		room.core = glow
		room.cradle = part(model, V(3, 4, 3), cf * CF(8, 2, -20), C.metal, M.DiamondPlate, { Name = "Cradle" })
		room.burner = part(model, V(3, 4, 3), cf * CF(-8, 2, -20), C.rust, M.CorrodedMetal, { Name = "Burner" })
		for _, q in { { room.cradle, blue }, { room.burner, Color3.fromRGB(255, 120, 40) } } do
			local b = part(model, V(1.4, 0.5, 1.4), q[1].CFrame * CF(0, 2.3, 0), q[2], M.Neon)
			local pl = Instance.new("PointLight")
			pl.Color, pl.Range, pl.Brightness = q[2], 14, 1.5
			pl.Parent = b
		end
		block(room, 8, -20, 1.5, 1.5)
		block(room, -8, -20, 1.5, 1.5)
	elseif kind == "safe" then
		local s = part(model, V(6, 1.2, 0.1), cf * CF(0, 9.4, -L + 1.1) * A(0, math.pi, 0), C.paint, M.Wood)
		Kit.text(s, Enum.NormalId.Front, "", "sign_safe", C.paper)
		for i = 1, 5 do -- свечи
			local p = cf * CF(-hw + 3 + i * 0.7, 0.5, -L + 2.4 + (i % 2) * 0.5)
			cyl(model, 0.5 + (i % 3) * 0.3, 0.35, p, C.paper, M.SmoothPlastic, { CanCollide = false })
			local f = Kit.ball(model, V(0.16, 0.36, 0.16), p * CF(0, 0.65, 0), Color3.fromRGB(255, 180, 80), M.Neon)
			if i == 3 then
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 160, 80), 14, 1.4
				l.Parent = f
			end
		end
	end

	-- мусор на полу
	for _ = 1, math.floor(W * L / 130) do
		part(model, V(rng:NextNumber(0.5, 1.2), 0.03, rng:NextNumber(0.6, 1.4)), cf * CF(rng:NextNumber(-hw + 2, hw - 2), 0.03, -rng:NextNumber(3, L - 3)) * A(0, rng:NextNumber(0, 6), 0),
			rng:NextNumber() < 0.6 and C.paper or C.trim, M.SmoothPlastic)
	end

	-- дверь
	if kind ~= "finale" then
		buildDoor(room, index + 1, Config.SafeRooms[index + 1] and "sign_safe" or nil)
	end
	room.grid = Grid.new(W, L, room.blocks)
	-- оставляем только те ящики и шкафы, к которым можно подойти
	local function reachable(pos)
		local x, z = RoomGen.toLocal(room, pos)
		local gx, gz = room.grid:pos(room.grid:nearestFree(x, z))
		return (gx - x) ^ 2 + (gz - z) ^ 2 < 36 and room.grid:path(0, -2, gx, gz) ~= nil
	end
	for _, list in { room.search, room.hides } do
		for i = #list, 1, -1 do
			if not reachable(list[i].part and list[i].part.Position or list[i].out.Position) then
				table.remove(list, i)
			end
		end
	end
	model.Parent = parent
	return room
end

function RoomGen.exit(kind, cf, turn, L)
	if turn == "S" then
		return cf * CF(0, 0, -L)
	end
	local s = turn == "L" and -1 or 1
	return cf * CF(s * Kinds[kind][1] / 2, 0, -(L - 7)) * A(0, -s * math.pi / 2, 0)
end

-- прямоугольник комнаты в мире для проверки пересечений
function RoomGen.bounds(kind, cf, L)
	local w = Kinds[kind][1] / 2
	local a, b = cf * V(-w, 0, 0), cf * V(w, 0, -L)
	return { math.min(a.X, b.X), math.min(a.Z, b.Z), math.max(a.X, b.X), math.max(a.Z, b.Z) }
end

-- план всего забега: виды комнат и повороты без пересечений (поиск с возвратом)
function RoomGen.plan(rng, total)
	local kinds, lens = {}, {}
	for i = 1, total do
		kinds[i] = RoomGen.kindFor(i, rng, kinds[i - 1])
		lens[i] = kinds[i] == "corridor" and rng:NextInteger(34, 54) or Kinds[kinds[i]][2]
	end
	local out, boxes, steps = {}, {}, 0
	local function place(i, cf, heading)
		steps += 1
		if steps > 6000 then
			return false
		end
		local box = RoomGen.bounds(kinds[i], cf, lens[i])
		for j = 1, i - 1 do
			if RoomGen.overlaps(box, boxes[j]) then
				return false
			end
		end
		boxes[i] = box
		if i == total then
			out[i] = { kind = kinds[i], cf = cf, turn = "S", L = lens[i] }
			return true
		end
		local turns = { "S", "L", "R" }
		if rng:NextNumber() < 0.62 then
			turns = rng:NextNumber() < 0.5 and { "L", "R", "S" } or { "R", "L", "S" }
		end
		local k = kinds[i]
		if k == "chase" or k == "lobby" or k == "hall" then
			turns = { "S", "L", "R" }
		end
		for _, t in turns do
			local h = heading + (t == "L" and 1 or t == "R" and -1 or 0)
			if math.abs(h) <= 1 and (k ~= "chase" or t == "S") then
				out[i] = { kind = k, cf = cf, turn = t, L = lens[i] }
				if place(i + 1, RoomGen.exit(k, cf, t, lens[i]), h) then
					return true
				end
			end
		end
		return false
	end
	if not place(1, CF(0, 0, 0), 0) then
		return RoomGen.plan(rng, total)
	end
	return out
end

function RoomGen.overlaps(a, b)
	return a[1] < b[3] - 0.6 and a[3] > b[1] + 0.6 and a[2] < b[4] - 0.6 and a[4] > b[2] + 0.6
end

-- заколотить вход (позади остаётся пустота)
function RoomGen.seal(room)
	local m = Kit.model(room.model, "Seal")
	part(m, V(DOOR_W, DOOR_H, 0.6), room.cf * CF(0, DOOR_H / 2, 0.3), C.woodDark, M.Wood)
	for i = 1, 5 do
		part(m, V(DOOR_W + 1.6, 0.9, 0.25), room.cf * CF(0, i * 1.6, -1.15) * A(0, 0, (i % 2 == 0 and 0.12 or -0.1)), C.wood, M.WoodPlanks, { CanCollide = false })
	end
end

function RoomGen.toLocal(room, pos)
	local p = room.cf:PointToObjectSpace(pos)
	return p.X, p.Z
end

function RoomGen.inside(room, pos)
	local x, z = RoomGen.toLocal(room, pos)
	return math.abs(x) <= room.W / 2 and z <= 0.5 and z >= -room.L - 0.5
end

return RoomGen
