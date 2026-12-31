-- Показ монстров: строит модели, анимирует, озвучивает; скримеры
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Rigs = require(Shared.Rigs)
local Kit = require(Shared.Kit)
local Audio = require(script.Parent.Audio)
local View = { shake = 0, threat = 0, scaring = false }
local CF, V, A = CFrame.new, Vector3.new, CFrame.Angles

local folder = workspace:WaitForChild("Monsters")
local active = {}
local Loops = { Draught = { { "wind", 1.6, 220 } }, Orderly = { { "keys", 0.7, 70 }, { "breath", 0.35, 40 } }, Weeper = { { "sob", 0.8, 70 } }, Manikin = {}, Zero = { { "growl", 1.6, 200 } } }
local Threat = { Draught = 110, Orderly = 42, Weeper = 26, Manikin = 30, Zero = 90 }

local function add(p)
	local kind = p:GetAttribute("Kind") or p.Name
	if active[p] or not Rigs[kind] then
		return
	end
	local e = { rig = Rigs[kind](workspace), kind = kind, cf = p.CFrame, speed = 0, sounds = {}, step = 0 }
	for _, l in Loops[kind] do
		table.insert(e.sounds, Audio.loop(l[1], p, l[2], l[3]))
	end
	if kind == "Zero" or kind == "Draught" then
		local l = Instance.new("PointLight")
		l.Color = kind == "Zero" and Color3.fromRGB(255, 60, 40) or Color3.fromRGB(150, 180, 200)
		l.Range, l.Brightness = 26, 1.4
		l.Parent = p
	end
	active[p] = e
end
local function drop(p)
	local e = active[p]
	if e then
		active[p] = nil
		e.rig:destroy()
	end
end
folder.ChildAdded:Connect(add)
folder.ChildRemoved:Connect(drop)
for _, p in folder:GetChildren() do
	add(p)
end

function View.update(dt, eye)
	local threat, shake = 0, 0
	for p, e in active do
		local goal = p.CFrame
		local before = e.cf.Position
		if (goal.Position - before).Magnitude > 40 then
			e.cf = goal
			before = goal.Position
		end
		e.cf = e.cf:Lerp(goal, math.min(1, dt * 14))
		local v = (e.cf.Position - before).Magnitude / math.max(dt, 1e-3)
		e.speed += (v - e.speed) * math.min(1, dt * 10)
		local st = p:GetAttribute("State")
		if e.kind == "Manikin" and st == "idle" then
			e.speed = 0
		end
		e.rig:update(dt, e.cf, st, e.speed < 0.3 and 0 or e.speed)
		local d = (e.cf.Position - eye).Magnitude
		threat = math.max(threat, 1 - d / Threat[e.kind])
		if e.kind == "Draught" or e.kind == "Zero" then
			shake = math.max(shake, (1 - d / 80) * (e.kind == "Zero" and 0.55 or 0.9))
		end
		-- шаги и скрип
		local stride = e.kind == "Orderly" and 4.2 or e.kind == "Zero" and 6.5 or e.kind == "Manikin" and 2.6
		if stride then
			local n = math.floor(e.rig.phase / stride)
			if n ~= e.step then
				e.step = n
				if e.kind == "Manikin" then
					Audio.play("creak", e.cf.Position, 0.9, 0.9 + math.random() * 0.3, 80)
				else
					Audio.play("heavy", e.cf.Position, e.kind == "Zero" and 1.4 or 0.8, 0.9 + math.random() * 0.15, 130)
					if e.kind == "Orderly" and d < 25 then
						View.shake = math.max(View.shake, 0.12)
					end
				end
			end
		end
	end
	View.threat = math.clamp(threat, 0, 1)
	View.shake = math.max(View.shake * math.exp(-dt * 6), math.max(0, shake))
end

-- скример: монстр крупно в чёрной пустоте
function View.jumpscare(kind, onDone)
	if View.scaring then
		return
	end
	View.scaring = true
	local rigKind = Rigs[kind] and kind ~= "Attack" and kind or "Weeper"
	local at = Rigs.Attack[rigKind]
	local cam = workspace.CurrentCamera
	local stage = Instance.new("Model")
	stage.Name = "Scare"
	stage.Parent = workspace
	local origin = CF(0, 3000, 0)
	Kit.part(stage, V(120, 120, 1), origin * CF(0, 0, 40), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, { CanCollide = false })
	local lp = Kit.part(stage, V(0.2, 0.2, 0.2), origin, Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, { Transparency = 1 })
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Color = 18, 3, Color3.fromRGB(255, 226, 200)
	light.Parent = lp
	local rig = Rigs[rigKind](stage)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 70
	Audio.play("scare" .. rigKind, nil, 1.6)
	local time = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		time += dt
		local k = math.min(time / 0.22, 1)
		local dist = at[2] * (2.6 - 1.6 * k * k)
		rig:update(dt, origin, "attack", 6)
		local head = V(0, at[1], 0)
		if rig.world.head then
			head = Vector3.new(0, rig.world.head.Position.Y - origin.Position.Y + 0.3, rig.world.head.Position.Z)
		elseif rig.world.f1 then
			head = rig.world.f1.Position - origin.Position
		end
		local s = 0.09 * (rigKind == "Zero" and 2.5 or 1)
		local eye = origin.Position + head + V((math.random() - 0.5) * s, (math.random() - 0.5) * s, dist)
		cam.CFrame = CFrame.lookAt(eye, origin.Position + head) * A(0, 0, math.sin(time * 38) * 0.05)
		lp.Position = eye + V(0, -0.8, 0)
		light.Brightness = (math.floor(time * 24) % 3 == 0) and 0.6 or 3
		if time > 1.5 then
			conn:Disconnect()
			rig:destroy()
			stage:Destroy()
			cam.CameraType = Enum.CameraType.Custom
			View.scaring = false
			onDone()
		end
	end)
end

return View
