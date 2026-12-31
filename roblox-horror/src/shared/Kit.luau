-- Конструктор деталей: всё окружение собирается из примитивов
local CollectionService = game:GetService("CollectionService")
local Kit = {}

local rgb = Color3.fromRGB
Kit.C = {
	paint = rgb(74, 98, 84), paint2 = rgb(66, 84, 104), paint3 = rgb(70, 58, 52),
	plaster = rgb(158, 152, 134), plasterDark = rgb(104, 98, 88), trim = rgb(48, 44, 38),
	tile = rgb(142, 146, 138), tileDark = rgb(70, 74, 72), wood = rgb(82, 56, 36), woodDark = rgb(48, 32, 22),
	metal = rgb(120, 124, 126), rust = rgb(106, 62, 38), sheet = rgb(176, 170, 152), sheetDirty = rgb(134, 124, 102),
	black = rgb(12, 12, 14), leather = rgb(62, 40, 32), brass = rgb(150, 116, 58), paper = rgb(206, 196, 164),
	red = rgb(120, 26, 24), glass = rgb(140, 170, 165), stain = rgb(42, 32, 24),
}
local C, M = Kit.C, Enum.Material
Kit.M = M

function Kit.part(parent, size, cf, color, material, opts)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if size.X * size.Y * size.Z < 1.5 then
		p.CastShadow = false
		p.CanCollide = false
	end
	if opts then
		for k, v in opts do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- цилиндр вдоль оси Y (len, diameter)
function Kit.cyl(parent, len, dia, cf, color, material, opts)
	local o = { Shape = Enum.PartType.Cylinder }
	if opts then
		for k, v in opts do
			o[k] = v
		end
	end
	return Kit.part(parent, Vector3.new(len, dia, dia), cf * CFrame.Angles(0, 0, math.pi / 2), color, material, o)
end

function Kit.ball(parent, size, cf, color, material, opts)
	local p = Kit.part(parent, size, cf, color, material, opts)
	p.CanCollide = false
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

function Kit.model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

function Kit.text(part, face, text, key, color, font, bg)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 1
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = bg and 0 or 1
	t.BackgroundColor3 = bg or C.paper
	t.TextColor3 = color or C.black
	t.Font = font or Enum.Font.Merriweather
	t.TextScaled = true
	t.TextWrapped = true
	t.Text = text
	t.Parent = g
	g.Parent = part
	if key then
		t:SetAttribute("Key", key)
		CollectionService:AddTag(t, "Loc")
	end
	return t
end

function Kit.prompt(part, actionKey, objectKey, hold, dist)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = actionKey
	p.ObjectText = objectKey or ""
	p:SetAttribute("Action", actionKey)
	p:SetAttribute("Object", objectKey or "")
	p.HoldDuration = hold or 0.3
	p.MaxActivationDistance = dist or 8
	p.RequiresLineOfSight = false
	p.Parent = part
	CollectionService:AddTag(p, "LocPrompt")
	return p
end

function Kit.lamp(parent, cf, color, brightness, range, shadows)
	local body = Kit.part(parent, Vector3.new(5, 0.35, 1.4), cf, C.metal, M.Metal, { CanCollide = false })
	local tube = Kit.part(parent, Vector3.new(4.4, 0.15, 0.9), cf * CFrame.new(0, -0.22, 0), color, M.Neon, { CanCollide = false, CastShadow = false, Name = "Lamp" })
	local l = Instance.new("PointLight")
	l.Color = color
	l.Brightness = brightness
	l.Range = range
	l.Shadows = shadows or false
	l.Parent = tube
	tube:SetAttribute("Base", brightness)
	CollectionService:AddTag(tube, "Lamp")
	return tube, body
end

-- плавное движение модели (дверь, ящик)
function Kit.tween(model, goal, time)
	local start = model:GetPivot()
	task.spawn(function()
		local t = 0
		while t < time and model.Parent do
			t += task.wait()
			local a = math.min(t / time, 1)
			a = a * a * (3 - 2 * a)
			model:PivotTo(start:Lerp(goal, a))
		end
	end)
end

return Kit
