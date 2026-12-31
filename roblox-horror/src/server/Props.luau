-- Мебель. У каждого предмета: спина на стене (z=0), лицо в комнату (-Z).
local Kit = require(game:GetService("ReplicatedStorage").Shared.Kit)
local C, M, part, cyl, ball = Kit.C, Kit.M, Kit.part, Kit.cyl, Kit.ball
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local Props = {}
local NC = { CanCollide = false }

-- размеры (ширина, глубина) для сетки проходимости
Props.Size = {
	bed = V(4, 0, 8), desk = V(6, 0, 5), wardrobe = V(4.4, 0, 3.4), cabinet = V(3.6, 0, 2), bench = V(6, 0, 2), sink = V(3, 0, 2), stall = V(5, 0, 6),
	shelf = V(7, 0, 2.2), radiator = V(4, 0, 0.8), wheelchair = V(3, 0, 3.6), iv = V(1.4, 0, 1.4), crib = V(3.4, 0, 5), toys = V(4, 0, 3), horse = V(2, 0, 4),
	gurney = V(3.4, 0, 7.4), tank = V(4, 0, 4), console = V(6, 0, 2.6), boiler = V(8, 0, 7), piano = V(6, 0, 3), table = V(6, 0, 6), tv = V(3, 0, 2), plant = V(2, 0, 2), pillar = V(3, 0, 3),
}

local function leg(m, cf, x, z, h, color)
	cyl(m, h, 0.22, cf * CF(x, h / 2, z), color or C.metal, M.Metal, NC)
end

function Props.bed(m, cf, r)
	for _, x in { -1.7, 1.7 } do
		leg(m, cf, x, -0.3, 3.4)
		leg(m, cf, x, -7.6, 2.8)
	end
	for i = -2, 2 do
		cyl(m, 1.6, 0.12, cf * CF(i * 0.6, 2.5, -0.3), C.metal, M.Metal, NC)
	end
	cyl(m, 3.4, 0.2, cf * CF(0, 3.35, -0.3) * A(0, 0, math.pi / 2), C.metal, M.Metal, NC)
	cyl(m, 3.4, 0.2, cf * CF(0, 2.75, -7.6) * A(0, 0, math.pi / 2), C.metal, M.Metal, NC)
	part(m, V(3.4, 0.25, 7.3), cf * CF(0, 1.4, -3.95), C.rust, M.CorrodedMetal)
	part(m, V(3.3, 0.6, 7.1), cf * CF(0, 1.8, -3.95), C.sheetDirty, M.Fabric)
	ball(m, V(2.5, 0.8, 1.5), cf * CF(0, 2.25, -1.2) * A(0, r:NextNumber(-0.3, 0.3), 0), C.sheet, M.Fabric)
	if r:NextNumber() < 0.7 then
		part(m, V(3.5, 0.25, r:NextNumber(2.5, 4.4)), cf * CF(0, 2.15, -5.2) * A(0, r:NextNumber(-0.08, 0.08), 0), Color3.fromRGB(86, 82, 92), M.Fabric)
		part(m, V(0.12, 1.3, 2.4), cf * CF(1.75, 1.6, -5), Color3.fromRGB(86, 82, 92), M.Fabric, NC)
	end
	if r:NextNumber() < 0.35 then
		ball(m, V(2, 1.1, 4.4), cf * CF(0, 2.4, -4.4), C.sheet, M.Fabric) -- силуэт под одеялом
	end
end

function Props.gurney(m, cf, r)
	part(m, V(3, 0.35, 7), cf * CF(0, 2.8, -3.7), C.leather, M.Leather)
	for _, x in { -1.3, 1.3 } do
		for _, z in { -0.8, -6.6 } do
			leg(m, cf, x, z, 2.6)
			ball(m, V(0.3, 0.6, 0.6), cf * CF(x, 0.3, z), C.black, M.Rubber)
		end
		cyl(m, 5.4, 0.14, cf * CF(x, 3.5, -3.7) * A(math.pi / 2, 0, 0), C.metal, M.Metal, NC)
	end
	for _, z in { -2, -5 } do
		part(m, V(3.2, 0.12, 0.4), cf * CF(0, 3.04, z), C.woodDark, M.Leather)
	end
end

function Props.desk(m, cf, r, room)
	part(m, V(6, 0.3, 3), cf * CF(0, 3, -1.6), C.wood, M.Wood)
	part(m, V(0.3, 2.9, 2.8), cf * CF(-2.8, 1.45, -1.6), C.woodDark, M.Wood)
	part(m, V(5.4, 2, 0.2), cf * CF(0, 1.9, -0.4), C.woodDark, M.Wood)
	part(m, V(1.9, 2.9, 2.8), cf * CF(1.9, 1.45, -1.6), C.woodDark, M.Wood)
	for i = 0, 1 do
		local d = Kit.model(m, "Drawer")
		local front = part(d, V(1.7, 1.05, 0.2), cf * CF(1.9, 2.2 - i * 1.3, -3.08), C.wood, M.Wood)
		part(d, V(1.5, 0.8, 1.6), cf * CF(1.9, 2.2 - i * 1.3, -2.2), C.woodDark, M.Wood, NC)
		ball(d, V(0.3, 0.3, 0.3), cf * CF(1.9, 2.2 - i * 1.3, -3.25), C.brass, M.Metal)
		d.PrimaryPart = front
		if room then
			table.insert(room.search, { model = d, part = front, slide = 1.2 })
		end
	end
	for i = 1, r:NextInteger(2, 5) do
		part(m, V(0.8, 0.03, 1.1), cf * CF(r:NextNumber(-2.4, 1), 3.17 + i * 0.012, r:NextNumber(-2.4, -0.8)) * A(0, r:NextNumber(-1, 1), 0), C.paper, M.SmoothPlastic)
	end
	if r:NextNumber() < 0.5 then -- настольная лампа
		cyl(m, 0.12, 0.9, cf * CF(-2, 3.2, -1), C.black, M.Metal)
		cyl(m, 1.3, 0.12, cf * CF(-2, 3.8, -1), C.brass, M.Metal)
		ball(m, V(1.2, 0.7, 1.2), cf * CF(-2, 4.5, -1.1), C.paint, M.Metal)
	else -- телефон
		part(m, V(1, 0.4, 0.8), cf * CF(-1.8, 3.35, -1.4), C.black, M.Plastic)
		cyl(m, 1.3, 0.25, cf * CF(-1.8, 3.65, -1.4) * A(0, 0, math.pi / 2), C.black, M.Plastic)
	end
	-- стул
	part(m, V(1.8, 0.2, 1.8), cf * CF(-0.6, 1.7, -4), C.wood, M.Wood)
	part(m, V(1.8, 2, 0.2), cf * CF(-0.6, 2.8, -4.9) * A(0.1, 0, 0), C.wood, M.Wood)
	for _, x in { -1.3, 0.1 } do
		leg(m, cf, x, -3.3, 1.7, C.woodDark)
		leg(m, cf, x, -4.8, 1.7, C.woodDark)
	end
end

function Props.wardrobe(m, cf, r, room)
	local w = Kit.model(m, "Wardrobe")
	local wood = r:NextNumber() < 0.5 and C.wood or Color3.fromRGB(88, 98, 92)
	part(w, V(4.2, 8, 0.2), cf * CF(0, 4, -0.15), C.woodDark, M.Wood)
	for _, x in { -2.05, 2.05 } do
		part(w, V(0.2, 8, 3.1), cf * CF(x, 4, -1.6), wood, M.Wood)
	end
	part(w, V(4.3, 0.25, 3.2), cf * CF(0, 8, -1.6), wood, M.Wood)
	part(w, V(4.2, 0.3, 3.1), cf * CF(0, 0.15, -1.6), wood, M.Wood)
	for _, s in { -1, 1 } do
		part(w, V(1.95, 3, 0.2), cf * CF(s, 1.8, -3.15), wood, M.Wood)
		part(w, V(1.95, 1.2, 0.2), cf * CF(s, 7.3, -3.15), wood, M.Wood)
		part(w, V(0.25, 3.5, 0.2), cf * CF(s * 1.85, 5, -3.15), wood, M.Wood, NC)
		part(w, V(0.25, 3.5, 0.2), cf * CF(s * 0.14, 5, -3.15), wood, M.Wood, NC)
		for i = 0, 5 do -- щели, сквозь которые видно комнату
			part(w, V(1.5, 0.1, 0.3), cf * CF(s, 3.55 + i * 0.58, -3.15) * A(0.5, 0, 0), wood, M.Wood)
		end
		ball(w, V(0.25, 0.5, 0.25), cf * CF(s * 0.35, 3, -3.35), C.brass, M.Metal)
	end
	local zone = part(w, V(3.4, 6, 0.4), cf * CF(0, 3.5, -3.2), C.black, M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, Name = "Zone" })
	if room then
		table.insert(room.hides, { zone = zone, cf = cf * CF(0, 3, -1.5), out = cf * CF(0, 3, -5.2) })
	end
end

function Props.cabinet(m, cf, r, room)
	part(m, V(3.4, 6.4, 0.2), cf * CF(0, 3.3, -0.2), C.metal, M.Metal)
	for _, x in { -1.6, 1.6 } do
		part(m, V(0.2, 6.4, 1.8), cf * CF(x, 3.3, -1), C.metal, M.Metal)
	end
	for i = 0, 3 do
		part(m, V(3.2, 0.12, 1.7), cf * CF(0, 0.7 + i * 1.9, -1), C.metal, M.Metal)
		for j = 1, 4 do
			if i < 3 and r:NextNumber() < 0.7 then
				cyl(m, 0.7, 0.4, cf * CF(-1.6 + j * 0.65, 1.1 + i * 1.9, -1 + r:NextNumber(-0.3, 0.3)), r:NextNumber() < 0.5 and Color3.fromRGB(84, 52, 24) or C.glass, M.Glass, NC)
			end
		end
	end
	local d = Kit.model(m, "Drawer")
	local front = part(d, V(1.6, 6, 0.12), cf * CF(0.8, 3.4, -1.95), C.glass, M.Glass, { Transparency = 0.55 })
	part(d, V(0.15, 0.8, 0.2), cf * CF(0.15, 3.3, -2.1), C.brass, M.Metal)
	d.PrimaryPart = front
	part(m, V(1.6, 6, 0.12), cf * CF(-0.8, 3.4, -1.95), C.glass, M.Glass, { Transparency = 0.55 })
	if room then
		table.insert(room.search, { model = d, part = front, slide = 0, hinge = true })
	end
end

function Props.bench(m, cf, r)
	for i = 0, 2 do
		part(m, V(6, 0.18, 0.5), cf * CF(0, 1.7, -0.6 - i * 0.58), C.wood, M.Wood, { CanCollide = true })
		part(m, V(6, 0.45, 0.15), cf * CF(0, 2.4 + i * 0.6, -0.25), C.wood, M.Wood)
	end
	for _, x in { -2.5, 2.5 } do
		part(m, V(0.2, 1.7, 1.7), cf * CF(x, 0.85, -1), C.black, M.Metal)
	end
end

function Props.sink(m, cf, r)
	part(m, V(2.6, 0.9, 1.7), cf * CF(0, 3, -0.9), C.tile, M.Marble)
	ball(m, V(2, 0.5, 1.2), cf * CF(0, 3.35, -0.9), C.tileDark, M.Marble)
	cyl(m, 2.6, 0.35, cf * CF(0, 1.3, -0.6), C.rust, M.CorrodedMetal)
	cyl(m, 0.8, 0.18, cf * CF(0, 3.9, -0.35), C.metal, M.Metal)
	part(m, V(2.4, 3, 0.1), cf * CF(0, 6, -0.08), Color3.fromRGB(60, 70, 72), M.Glass, { Reflectance = 0.25, CanCollide = false })
	part(m, V(0.3, r:NextNumber(1, 2.6), 0.05), cf * CF(r:NextNumber(-0.8, 0.8), 1.7, -0.05), C.stain, M.SmoothPlastic)
end

function Props.stall(m, cf, r)
	for _, x in { -2.4, 2.4 } do
		part(m, V(0.2, 6.5, 6), cf * CF(x, 4, -3), C.paint2, M.Metal)
	end
	part(m, V(2, 6.3, 0.2), cf * CF(-1.4, 4, -6) * A(0, r:NextNumber(0.2, 1), 0), C.paint2, M.Metal, NC)
	cyl(m, 1.6, 1.3, cf * CF(0, 0.8, -1.8), C.tile, M.Marble)
	ball(m, V(1.9, 0.6, 2.3), cf * CF(0, 1.7, -2), C.tile, M.Marble)
	part(m, V(1.8, 1.6, 0.8), cf * CF(0, 2.8, -0.5), C.tile, M.Marble)
end

function Props.shelf(m, cf, r, room)
	for _, x in { -3.4, 3.4 } do
		part(m, V(0.2, 8.5, 2), cf * CF(x, 4.25, -1.1), C.rust, M.CorrodedMetal)
	end
	part(m, V(6.8, 8.5, 0.1), cf * CF(0, 4.25, -0.1), C.woodDark, M.Wood)
	for i = 0, 4 do
		part(m, V(6.7, 0.15, 2), cf * CF(0, 0.5 + i * 1.95, -1.1), C.rust, M.CorrodedMetal)
		if i < 4 then
			local x = -3.1
			while x < 2.8 do
				local w = r:NextNumber(0.5, 1.5)
				if r:NextNumber() < 0.78 and x + w < 3.2 then
					local shade = r:NextNumber(0.55, 1)
					local h = r:NextNumber(1, 1.6)
					part(m, V(w - 0.06, h, 1.5), cf * CF(x + w / 2, 0.58 + i * 1.95 + h / 2, -1.1), Color3.new(0.5 * shade, 0.4 * shade, 0.27 * shade), M.Cardboard, NC)
				end
				x += w
			end
		end
	end
	if room and r:NextNumber() < 0.6 then
		local d = Kit.model(m, "Drawer")
		local box = part(d, V(1.6, 1.3, 1.6), cf * CF(0, 3.2, -1.5), C.paper, M.Cardboard, NC)
		d.PrimaryPart = box
		table.insert(room.search, { model = d, part = box, slide = 0.8 })
	end
end

function Props.radiator(m, cf, r)
	for i = 0, 7 do
		part(m, V(0.4, 2.3, 0.5), cf * CF(-1.75 + i * 0.5, 1.7, -0.4), C.plasterDark, M.Metal, NC)
	end
	cyl(m, 11, 0.25, cf * CF(2.3, 5.7, -0.4), C.plasterDark, M.Metal, NC)
end

function Props.wheelchair(m, cf, r)
	local c = cf * CF(0, 0, -1.8) * A(0, r:NextNumber(-0.7, 0.7), 0)
	part(m, V(2, 0.2, 2), c * CF(0, 2, 0), C.leather, M.Leather)
	part(m, V(2, 2.4, 0.2), c * CF(0, 3.2, 1) * A(-0.12, 0, 0), C.leather, M.Leather)
	for _, x in { -1.25, 1.25 } do
		cyl(m, 0.12, 2.8, c * CF(x, 1.4, 0.5) * A(0, 0, math.pi / 2), C.black, M.Metal, NC)
		cyl(m, 0.16, 2.3, c * CF(x, 1.4, 0.5) * A(0, 0, math.pi / 2), C.metal, M.DiamondPlate, NC)
		cyl(m, 0.15, 0.8, c * CF(x * 0.85, 0.4, -1.2) * A(0, 0, math.pi / 2), C.black, M.Rubber, NC)
		part(m, V(0.2, 0.2, 1.8), c * CF(x * 0.88, 2.9, 0), C.black, M.Metal)
	end
	part(m, V(1.8, 0.12, 0.8), c * CF(0, 0.6, -1.7), C.metal, M.Metal)
end

function Props.iv(m, cf, r)
	local c = cf * CF(0, 0, -0.8)
	cyl(m, 7, 0.14, c * CF(0, 3.5, 0), C.metal, M.Metal, NC)
	cyl(m, 1.4, 0.12, c * CF(0, 7, 0) * A(0, 0, math.pi / 2), C.metal, M.Metal, NC)
	for i = 0, 2 do
		part(m, V(0.12, 0.12, 1.2), c * A(0, i * 2.09, 0) * CF(0, 0.15, -0.5), C.metal, M.Metal)
	end
	part(m, V(0.8, 1.2, 0.25), c * CF(0.6, 6.2, 0), C.glass, M.Glass, { Transparency = 0.35 })
	cyl(m, 3, 0.05, c * CF(0.6, 4.1, 0) * A(0.15, 0, 0.1), C.glass, M.Glass, NC)
end

function Props.crib(m, cf, r)
	for _, x in { -1.5, 1.5 } do
		for i = 0, 8 do
			cyl(m, 2.6, 0.13, cf * CF(x, 2.3, -0.4 - i * 0.53), C.sheet, M.Wood, NC)
		end
		part(m, V(0.2, 0.2, 4.6), cf * CF(x, 3.6, -2.5), C.sheet, M.Wood)
	end
	for _, z in { -0.3, -4.75 } do
		part(m, V(3.2, 3.8, 0.2), cf * CF(0, 1.95, z), C.sheet, M.Wood)
	end
	part(m, V(2.8, 0.5, 4.3), cf * CF(0, 1.3, -2.5), C.sheetDirty, M.Fabric)
	cyl(m, 3, 0.1, cf * CF(0, 5.3, -0.4), C.metal, M.Metal, NC)
	for i = 0, 3 do
		ball(m, V(0.4, 0.4, 0.4), cf * CF(0, 6.1 - (i % 2) * 0.5, -1.6) * A(0, i * 1.57, 0) * CF(0.8, 0, 0), ({ C.red, C.brass, C.paint2, C.sheet })[i + 1], M.Plastic)
	end
end

function Props.toys(m, cf, r)
	local cols = { C.red, C.brass, C.paint2, C.paint, C.wood }
	for i = 1, 7 do
		part(m, V(0.8, 0.8, 0.8), cf * CF(r:NextNumber(-1.8, 1.8), 0.4 + (i > 5 and 0.8 or 0), -r:NextNumber(0.6, 2.6)) * A(0, r:NextNumber(0, 3), 0), cols[r:NextInteger(1, 5)], M.Wood)
	end
	local b = cf * CF(r:NextNumber(-1, 1), 0, -1) -- мишка без одного глаза
	ball(m, V(1.3, 1.5, 1.1), b * CF(0, 0.75, 0), C.wood, M.Fabric)
	ball(m, V(1.1, 1, 1), b * CF(0, 1.8, -0.1) * A(0, 0, 0.25), C.wood, M.Fabric)
	for _, x in { -0.45, 0.45 } do
		ball(m, V(0.4, 0.4, 0.25), b * CF(x, 2.25, 0), C.woodDark, M.Fabric)
		ball(m, V(0.5, 0.5, 1), b * CF(x, 0.35, -0.7), C.wood, M.Fabric)
	end
	ball(m, V(0.18, 0.18, 0.1), b * CF(0.2, 1.9, -0.58), C.black, M.Glass)
end

function Props.horse(m, cf, r)
	local c = cf * CF(0, 0, -2)
	for _, x in { -0.6, 0.6 } do
		part(m, V(0.2, 0.3, 4), c * CF(x, 0.2, 0), C.red, M.Wood)
		for _, z in { -0.9, 0.9 } do
			cyl(m, 1.6, 0.25, c * CF(x * 0.8, 1, z), C.wood, M.Wood, NC)
		end
	end
	ball(m, V(1.3, 1.2, 2.6), c * CF(0, 2, 0), C.sheet, M.Wood)
	part(m, V(0.6, 1.8, 0.8), c * CF(0, 3, -1.2) * A(0.5, 0, 0), C.sheet, M.Wood)
	ball(m, V(0.7, 0.8, 1.5), c * CF(0, 3.8, -1.8) * A(-0.35, 0, 0), C.sheet, M.Wood)
	ball(m, V(0.75, 0.15, 0.15), c * CF(0, 4, -1.8), C.black, M.Glass)
	part(m, V(0.15, 1.6, 0.9), c * CF(0, 3.4, -0.8) * A(0.5, 0, 0), C.black, M.Fabric)
end

function Props.tank(m, cf, r)
	local c = cf * CF(0, 0, -2)
	cyl(m, 1.4, 3.8, c * CF(0, 0.7, 0), C.metal, M.DiamondPlate)
	cyl(m, 6, 3.2, c * CF(0, 4.4, 0), Color3.fromRGB(70, 130, 110), M.Glass, { Transparency = 0.6 })
	cyl(m, 1, 3.8, c * CF(0, 7.9, 0), C.metal, M.Metal)
	-- вынутый кошмар
	ball(m, V(1.2, 1.6, 1.1), c * CF(0, 5.2, 0), C.black, M.Fabric)
	for i = 0, 4 do
		ball(m, V(0.25, r:NextNumber(1.6, 3), 0.25), c * A(0, i * 1.25, 0) * CF(0.35, 3.7, 0) * A(0, 0, r:NextNumber(-0.3, 0.3)), C.black, M.Fabric)
	end
	local glow = part(m, V(0.4, 0.4, 0.4), c * CF(0, 2, 0), Color3.fromRGB(90, 200, 160), M.Neon, NC)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = Color3.fromRGB(90, 200, 160), 12, 0.8
	l.Parent = glow
end

function Props.console(m, cf, r)
	part(m, V(6, 3, 2), cf * CF(0, 1.5, -1.1), C.paint, M.Metal)
	part(m, V(6, 0.2, 1.8), cf * CF(0, 3.3, -1.3) * A(-0.4, 0, 0), C.metal, M.Metal)
	part(m, V(6, 3, 0.8), cf * CF(0, 5, -0.5), C.paint, M.Metal)
	for i = 0, 3 do
		cyl(m, 0.15, 0.9, cf * CF(-2.2 + i * 1.4, 5.4, -0.95) * A(math.pi / 2, 0, 0), C.paper, M.SmoothPlastic, NC)
		part(m, V(0.05, 0.35, 0.05), cf * CF(-2.2 + i * 1.4, 5.5, -1.05) * A(0, 0, r:NextNumber(-1, 1)), C.red, M.SmoothPlastic)
	end
	for i = 0, 8 do
		ball(m, V(0.2, 0.2, 0.2), cf * CF(-2.4 + i * 0.6, 3.5, -1.4), r:NextNumber() < 0.3 and Color3.fromRGB(255, 60, 40) or C.brass, r:NextNumber() < 0.4 and M.Neon or M.Metal)
	end
end

function Props.boiler(m, cf, r)
	local c = cf * CF(0, 4, -3.4)
	part(m, V(7.5, 5.6, 5.6), c, C.rust, M.CorrodedMetal, { Shape = Enum.PartType.Cylinder })
	for _, x in { -2.8, 0, 2.8 } do
		part(m, V(0.3, 5.9, 5.9), c * CF(x, 0, 0), C.black, M.Metal, { Shape = Enum.PartType.Cylinder })
	end
	part(m, V(7, 1.4, 4), cf * CF(0, 0.7, -3.4), C.trim, M.Brick)
	cyl(m, 6, 1.2, cf * CF(2, 9, -3), C.rust, M.CorrodedMetal, NC)
	part(m, V(2, 1.6, 0.3), cf * CF(-1, 3.3, -6.2), C.black, M.Metal)
	local fire = part(m, V(1.4, 0.25, 0.1), cf * CF(-1, 3.3, -6.4), Color3.fromRGB(255, 110, 30), M.Neon, NC)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 110, 40), 16, 1.2
	l.Parent = fire
end

function Props.piano(m, cf, r)
	part(m, V(6, 5, 1.8), cf * CF(0, 2.5, -1), C.woodDark, M.Wood)
	part(m, V(5.8, 0.4, 1.2), cf * CF(0, 2.8, -2.4), C.woodDark, M.Wood)
	part(m, V(5.2, 0.12, 0.9), cf * CF(0, 3.05, -2.4), C.paper, M.SmoothPlastic)
	for i = 0, 14 do
		if i % 7 ~= 2 and i % 7 ~= 6 then
			part(m, V(0.18, 0.12, 0.5), cf * CF(-2.4 + i * 0.34, 3.13, -2.2), C.black, M.SmoothPlastic)
		end
	end
end

function Props.table(m, cf, r)
	part(m, V(6, 0.25, 4), cf * CF(0, 3, -2), C.plasterDark, M.Wood)
	for _, x in { -2.7, 2.7 } do
		for _, z in { -0.4, -3.6 } do
			leg(m, cf, x, z, 3)
		end
	end
	for i = 1, 3 do
		cyl(m, 0.1, 1.1, cf * CF(-3 + i * 1.5, 3.18, -r:NextNumber(1, 3)), C.sheet, M.Marble, NC)
	end
	local s = cf * CF(r:NextNumber(-1.5, 1.5), 0, -5) * A(0, r:NextNumber(-0.6, 0.6), r:NextNumber() < 0.3 and 1.5 or 0)
	part(m, V(1.6, 0.2, 1.6), s * CF(0, 1.7, 0), C.wood, M.Wood)
	for _, x in { -0.6, 0.6 } do
		for _, z in { -0.6, 0.6 } do
			cyl(m, 1.7, 0.16, s * CF(x, 0.85, z), C.metal, M.Metal, NC)
		end
	end
end

function Props.tv(m, cf, r)
	part(m, V(2.6, 2.6, 1.8), cf * CF(0, 1.3, -1), C.woodDark, M.Wood)
	part(m, V(2.8, 2.2, 1.8), cf * CF(0, 3.7, -1), C.wood, M.Wood)
	local s = part(m, V(1.8, 1.6, 0.1), cf * CF(-0.3, 3.7, -1.95), Color3.fromRGB(150, 170, 190), M.Neon, NC)
	local l = Instance.new("SurfaceLight")
	l.Face, l.Color, l.Range, l.Brightness, l.Angle = Enum.NormalId.Front, Color3.fromRGB(150, 180, 220), 16, 1.4, 120
	l.Parent = s
	s:SetAttribute("Base", 1.4)
	game:GetService("CollectionService"):AddTag(s, "Static")
end

function Props.plant(m, cf, r)
	local c = cf * CF(0, 0, -1)
	cyl(m, 1.4, 1.5, c * CF(0, 0.7, 0), C.rust, M.Brick)
	for i = 1, 6 do
		part(m, V(0.12, r:NextNumber(1.8, 3.4), 0.3), c * A(0, i * 1.05, 0) * CF(0.4, 2.4, 0) * A(0, 0, -r:NextNumber(0.2, 0.7)), Color3.fromRGB(66, 58, 34), M.Grass)
	end
end

function Props.pillar(m, cf, r, room)
	local h = room and room.H or 14
	part(m, V(2.4, h, 2.4), cf * CF(0, h / 2, -1.5), C.plaster, M.Concrete)
	part(m, V(2.6, 5, 2.6), cf * CF(0, 2.5, -1.5), room and room.paint or C.paint, M.Concrete)
end

-- украшения на стену (без сетки)
function Props.clock(m, cf)
	cyl(m, 0.25, 2, cf * CF(0, 8.4, -0.15) * A(math.pi / 2, 0, 0), C.paper, M.SmoothPlastic, NC)
	cyl(m, 0.2, 2.3, cf * CF(0, 8.4, -0.1) * A(math.pi / 2, 0, 0), C.black, M.Metal, NC)
	part(m, V(0.12, 0.65, 0.05), cf * CF(0, 8.4, -0.3) * A(0, 0, 1.6) * CF(0, 0.25, 0), C.black)
	part(m, V(0.08, 0.9, 0.05), cf * CF(0, 8.4, -0.3) * A(0, 0, 0.75) * CF(0, 0.35, 0), C.black)
end

function Props.poster(m, cf, r)
	local keys = { "sign_quiet", "sign_sleep" }
	local p = part(m, V(3.4, 2.2, 0.06), cf * CF(0, 6.8, -0.05) * A(0, 0, r:NextNumber(-0.09, 0.09)), C.paper, M.SmoothPlastic)
	Kit.text(p, Enum.NormalId.Front, "", keys[r:NextInteger(1, 2)], C.red)
end

function Props.drawing(m, cf, r)
	for i = 1, 3 do
		local c = cf * CF(-3 + i * 1.5, r:NextNumber(4.6, 6.6), -0.05) * A(0, 0, r:NextNumber(-0.2, 0.2))
		part(m, V(1.2, 1.5, 0.05), c, C.paper, M.SmoothPlastic)
		for k = 0, 1 do
			local f = c * CF(-0.25 + k * 0.32, -0.25, -0.05)
			ball(m, V(0.2, 0.2, 0.04), f * CF(0, 0.25, 0), k == 0 and C.red or C.paint2)
			part(m, V(0.06, 0.35, 0.03), f, k == 0 and C.red or C.paint2)
		end
		ball(m, V(0.6, r:NextNumber(0.6, 1), 0.03), c * CF(0.2, 0.2, -0.03), C.black)
	end
end

function Props.window(m, cf, r)
	part(m, V(5, 5, 0.3), cf * CF(0, 6.4, -0.05), C.sheetDirty, M.Wood, NC)
	part(m, V(4.4, 4.4, 0.1), cf * CF(0, 6.4, -0.25), Color3.fromRGB(26, 34, 48), M.Glass, { Reflectance = 0.1, CanCollide = false })
	for i = 1, 3 do
		part(m, V(5.8, 0.8, 0.2), cf * CF(0, 4.4 + i * 1.1, -0.45) * A(0, 0, r:NextNumber(-0.25, 0.25)), C.wood, M.WoodPlanks, NC)
	end
end

function Props.stain(m, cf, r)
	for i = 1, 4 do
		part(m, V(r:NextNumber(0.3, 1.4), r:NextNumber(1, 4), 0.03), cf * CF(r:NextNumber(-2, 2), r:NextNumber(5, 9), -0.03), C.stain, M.SmoothPlastic, { Transparency = 0.55 })
	end
end

function Props.pipes(m, cf, r)
	for i = 0, 2 do
		cyl(m, 8, 0.5 + i * 0.15, cf * CF(0, 8 + i * 0.9, -0.6) * A(0, 0, math.pi / 2), i == 1 and C.rust or C.metal, M.CorrodedMetal, NC)
	end
end

return Props
