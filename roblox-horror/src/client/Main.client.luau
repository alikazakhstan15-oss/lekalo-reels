-- Клиент: камера, фонарик, движение, страх, атмосфера, события сервера
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local Shared = RS:WaitForChild("Shared")
local Config = require(Shared.Config)
local Audio = require(script.Parent.Audio)
local Hud = require(script.Parent.Hud)
local View = require(script.Parent.View)
local remotes = RS:WaitForChild("Remotes")
local Ev, Act = remotes:WaitForChild("Ev"), remotes:WaitForChild("Act")
local player = Players.LocalPlayer
local t = Hud.t
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
end)

------------------------------------------------------------------ картинка
local function effect(class, props)
	local e = Instance.new(class)
	for k, v in props do
		e[k] = v
	end
	e.Parent = Lighting
	return e
end
local atmo = effect("Atmosphere", { Density = 0.42, Offset = 0, Color = Color3.fromRGB(30, 34, 38), Decay = Color3.fromRGB(10, 11, 14), Glare = 0, Haze = 2 })
local cc = effect("ColorCorrectionEffect", { Contrast = 0.14, Saturation = -0.25, TintColor = Color3.fromRGB(238, 242, 232) })
effect("BloomEffect", { Intensity = 0.55, Size = 22, Threshold = 1.1 })
local blur = effect("BlurEffect", { Size = 0 })
local Mood = {
	{ Color3.fromRGB(30, 36, 34), Color3.fromRGB(240, 242, 226) },
	{ Color3.fromRGB(30, 34, 46), Color3.fromRGB(228, 234, 250) },
	{ Color3.fromRGB(40, 28, 24), Color3.fromRGB(250, 230, 214) },
}

------------------------------------------------------------------ состояние
local S = { room = 1, act = 1, kind = "lobby", fear = 0, stamina = 1, tired = false, sprint = false, crouch = false, hidden = false, dead = true, chase = false, blackout = false, bob = 0, stepN = 0, ended = false }

local lightPart = Instance.new("Part")
lightPart.Anchored, lightPart.CanCollide, lightPart.CanQuery, lightPart.Transparency, lightPart.Size = true, false, false, 1, V(0.1, 0.1, 0.1)
lightPart.Name = "Flash"
lightPart.Parent = workspace
local spot = Instance.new("SpotLight")
spot.Angle, spot.Range, spot.Brightness, spot.Shadows, spot.Face, spot.Color, spot.Enabled = 52, 58, 2.6, true, Enum.NormalId.Front, Color3.fromRGB(255, 236, 205), false
spot.Parent = lightPart
local halo = Instance.new("SpotLight")
halo.Angle, halo.Range, halo.Brightness, halo.Shadows, halo.Face, halo.Color, halo.Enabled = 105, 26, 0.7, false, Enum.NormalId.Front, Color3.fromRGB(255, 230, 200), false
halo.Parent = lightPart

local amb = {}
for i = 1, 3 do
	amb[i] = Audio.loop("amb" .. i, nil, 0)
end
local chaseSnd = Audio.loop("chase", nil, 0)
local lull = Audio.loop("lullaby", nil, 0)
local breath = Audio.loop("breath", nil, 0)

------------------------------------------------------------------ перевод и свет
local function each(tag, fn)
	for _, o in CollectionService:GetTagged(tag) do
		fn(o)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
end
each("Loc", function(o)
	local text = t(o:GetAttribute("Key"))
	o.Text = o.Text ~= "" and string.match(o.Text, "^%d+$") and (o.Text .. "\n" .. text) or text
end)
each("LocPrompt", function(o)
	o.ActionText = t(o:GetAttribute("Action"))
	o.ObjectText = o:GetAttribute("Object") ~= "" and t(o:GetAttribute("Object")) or ""
end)

local lampTimer = 0
local function updateLamps(dt)
	lampTimer += dt
	if lampTimer < 0.06 then
		return
	end
	lampTimer = 0
	local now = os.clock()
	for _, tube in CollectionService:GetTagged("Lamp") do
		local base = tube:GetAttribute("Base")
		local light = tube:FindFirstChildOfClass("PointLight")
		if light and base > 0 and math.abs((tube:GetAttribute("Room") or 0) - S.room) <= 3 then
			local k = 1
			if S.blackout then
				k = math.random() < 0.05 and 0.4 or 0
			elseif tube:GetAttribute("Flicker") or View.threat > 0.35 then
				k = math.noise(now * 3, tube.Position.X, tube.Position.Z) > 0.18 and (math.random() < 0.5 and 0.1 or 0.7) or 1
			end
			light.Brightness = base * k
			tube.Transparency = 1 - math.max(0.12, k)
		end
	end
	for _, s in CollectionService:GetTagged("Static") do
		local l = s:FindFirstChildOfClass("SurfaceLight")
		if l then
			local k = 0.5 + math.random() * 0.6
			l.Brightness = 1.4 * k
			s.Color = Color3.fromRGB(120 * k + 40, 140 * k + 40, 160 * k + 40)
		end
	end
end

------------------------------------------------------------------ управление
local function setLight()
	Act:FireServer("light", not player:GetAttribute("Light"))
	Audio.play("click", nil, 0.5)
end
local function setCrouch(on)
	S.crouch = on
	Act:FireServer("crouch", on)
	Hud.lit("crouch", on)
end
UIS.InputBegan:Connect(function(input, typed)
	if typed then
		return
	end
	local k = input.KeyCode
	if k == Enum.KeyCode.F or k == Enum.KeyCode.ButtonY then
		setLight()
	elseif k == Enum.KeyCode.LeftShift or k == Enum.KeyCode.ButtonL3 then
		S.sprint = true
	elseif k == Enum.KeyCode.C or k == Enum.KeyCode.LeftControl or k == Enum.KeyCode.ButtonB then
		if S.hidden then
			Act:FireServer("leave")
		else
			setCrouch(not S.crouch)
		end
	end
end)
UIS.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.ButtonL3 then
		S.sprint = false
	end
end)
Hud.buttons.light.Activated:Connect(setLight)
Hud.buttons.crouch.Activated:Connect(function()
	setCrouch(not S.crouch)
end)
Hud.buttons.run.Activated:Connect(function() -- на телефоне бег включается касанием
	S.sprint = not S.sprint
	if S.sprint and S.crouch then
		setCrouch(false)
	end
	Hud.lit("run", S.sprint)
end)
Hud.buttons.leave.Activated:Connect(function()
	Act:FireServer("leave")
end)
player:GetAttributeChangedSignal("Light"):Connect(function()
	Hud.lit("light", player:GetAttribute("Light") == true)
end)

------------------------------------------------------------------ чужие фонарики
local otherLights = {}
local function updateOthers()
	for _, p in Players:GetPlayers() do
		if p ~= player then
			local head = p.Character and p.Character:FindFirstChild("Head")
			local l = otherLights[p]
			if head and (not l or l.Parent ~= head) then
				l = Instance.new("SpotLight")
				l.Angle, l.Range, l.Brightness, l.Face, l.Shadows = 55, 45, 2, Enum.NormalId.Front, false
				l.Parent = head
				otherLights[p] = l
			end
			if l then
				l.Enabled = p:GetAttribute("Light") == true
			end
		end
	end
end
Players.PlayerRemoving:Connect(function(p)
	otherLights[p] = nil
end)

------------------------------------------------------------------ каждый кадр
local lookTimer, heartTimer, scareTimer, otherTimer = 0, 0, 14, 0
local lightCF = CF()
local shakeSeed = 0

-- убрать прошлую тряску до того, как штатная камера посчитает новый кадр (иначе взгляд «уплывает»)
local clean = nil
RunService:BindToRenderStep("HorrorClean", Enum.RenderPriority.Camera.Value - 1, function()
	if clean and not View.scaring then
		workspace.CurrentCamera.CFrame = clean
	end
end)

RunService:BindToRenderStep("Horror", Enum.RenderPriority.Camera.Value + 1, function(dt)
	dt = math.min(dt, 0.1)
	local cam = workspace.CurrentCamera
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	View.update(dt, cam.CFrame.Position)
	updateLamps(dt)
	if View.scaring then
		spot.Enabled, halo.Enabled = false, false
		clean = nil
		return
	end
	local moving = 0
	if hum and root and not S.dead then
		local vel = root.AssemblyLinearVelocity
		moving = V(vel.X, 0, vel.Z).Magnitude
		-- бег и выносливость
		local run = S.sprint and not S.crouch and not S.tired and hum.MoveDirection.Magnitude > 0.1
		if run then
			S.stamina = math.max(0, S.stamina - (S.chase and 0 or dt / Config.Stamina))
			if S.stamina == 0 then
				S.tired = true
			end
		else
			S.stamina = math.min(1, S.stamina + dt / Config.Stamina * Config.StaminaRegen)
			if S.stamina > 0.35 then
				S.tired = false
			end
		end
		hum.WalkSpeed = S.crouch and Config.CrouchSpeed or run and (S.chase and Config.ChaseSpeed or Config.SprintSpeed) or Config.WalkSpeed
		hum.CameraOffset = hum.CameraOffset:Lerp(V(0, S.crouch and -1.7 or 0, 0), math.min(1, dt * 9))
		-- шаги и покачивание
		if moving > 1 and not S.hidden then
			S.bob += dt * moving * 0.62
			local n = math.floor(S.bob / math.pi)
			if n ~= S.stepN then
				S.stepN = n
				Audio.play("step" .. math.random(1, 4), nil, S.crouch and 0.08 or run and 0.5 or 0.28, 0.92 + math.random() * 0.16)
			end
		end
		Hud.stats(player:GetAttribute("Battery") or 0, S.stamina, hum.Health / hum.MaxHealth)
	end
	-- страх
	local lit = player:GetAttribute("Light") == true
	local goal = View.threat * 0.9 + ((S.blackout and 0.35) or 0) + ((not lit and S.kind ~= "safe" and S.kind ~= "lobby") and 0.22 or 0) + (S.chase and 0.4 or 0)
	goal = S.kind == "safe" and 0 or math.clamp(goal, 0, 1)
	S.fear += (goal - S.fear) * math.min(1, dt * (goal > S.fear and 0.9 or 0.35))
	local fear = S.fear
	cc.Saturation = -0.25 - fear * 0.45
	cc.Contrast = 0.14 + fear * 0.18
	blur.Size = fear > 0.6 and (fear - 0.6) * 8 or 0
	Hud.vignette(0.5 + fear * 0.45, S.chase and Color3.fromRGB(40, 0, 0) or nil)
	breath.Volume = math.clamp((fear - 0.35) * 0.7 + (S.stamina < 0.4 and 0.25 or 0), 0, 0.6)
	cam.FieldOfView += ((70 + (S.sprint and moving > 14 and 7 or 0) - fear * 5) - cam.FieldOfView) * math.min(1, dt * 6)
	heartTimer -= dt
	if fear > 0.3 and heartTimer <= 0 and not S.dead then
		heartTimer = 1.15 - fear * 0.7
		Audio.play("heart", nil, (fear - 0.2) * 0.9)
	end
	-- камера: шаг, дыхание, тряска
	shakeSeed += dt * 22
	local sh = View.shake * 0.05 + fear * 0.0035
	local bobA = math.clamp(moving / 19, 0, 1) * 0.012
	clean = cam.CFrame
	cam.CFrame *= CF(0, math.abs(math.sin(S.bob)) * bobA * 8, 0)
		* A(math.noise(shakeSeed, 1) * sh + math.sin(os.clock() * 1.4) * 0.002, math.noise(shakeSeed, 2) * sh, math.sin(S.bob) * bobA * 0.6 + math.noise(shakeSeed, 3) * sh)
	-- фонарик с инерцией
	lightCF = lightCF.Rotation:Lerp(cam.CFrame.Rotation, math.min(1, dt * 13)) + cam.CFrame.Position
	lightPart.CFrame = lightCF * CF(0.7, -0.6, 0.2) * A(0.02 + math.sin(S.bob) * 0.012, 0.02, 0)
	local weak = (player:GetAttribute("Battery") or 100) < 15
	local flick = (weak or View.threat > 0.55) and math.noise(os.clock() * 7, 4) > 0.22
	local on = lit and not S.dead and not flick
	spot.Enabled, halo.Enabled = on, on
	spot.Brightness = weak and 1.3 or 2.6
	-- серверу: куда смотрит игрок
	lookTimer += dt
	if lookTimer > 0.12 then
		lookTimer = 0
		Act:FireServer("look", cam.CFrame.LookVector)
	end
	otherTimer += dt
	if otherTimer > 0.5 then
		otherTimer = 0
		updateOthers()
	end
	-- музыка
	for i = 1, 3 do
		local want = (i == S.act and not S.chase and not S.ended) and (S.kind == "safe" and 0.12 or 0.42) or 0
		amb[i].Volume += (want - amb[i].Volume) * math.min(1, dt * 0.8)
	end
	chaseSnd.Volume += ((S.chase and 0.9 or 0) - chaseSnd.Volume) * math.min(1, dt * 2)
	local lw = (S.kind == "safe" and 0.3) or (S.kind == "finale" and not S.chase and 0.4) or (S.ended and 0.55) or 0
	lull.Volume += (lw - lull.Volume) * math.min(1, dt * 0.7)
	-- случайные шорохи: слышно, но никого нет
	scareTimer -= dt
	if scareTimer <= 0 and not S.dead and not S.chase then
		scareTimer = 13 + math.random() * 22 - fear * 9
		if S.kind ~= "safe" then
			local a = math.random() * 6.28
			local pos = cam.CFrame.Position + V(math.cos(a) * 26, 3, math.sin(a) * 26)
			local pick = math.random()
			if fear > 0.45 and pick < 0.4 then
				Audio.play("whisper", (cam.CFrame * CF(math.random() < 0.5 and -4 or 4, 0, 4)).Position, 0.5)
			elseif pick < 0.55 then
				task.spawn(function()
					for i = 1, 3 do
						Audio.play("step" .. i, pos, 0.8, 0.7)
						task.wait(0.55)
					end
				end)
			else
				Audio.play("amb_" .. math.random(1, 3), pos, 0.8)
			end
		end
	end
end)

------------------------------------------------------------------ события
local On = {}
function On.Hello(room, candles, act, kind)
	On.Room(room, kind)
	Hud.candles(candles)
	S.pendingAct = act
end
function On.Spawn(room, candles)
	S.dead, S.hidden, S.sprint, S.stamina, S.ended = false, false, false, 1, false
	S.fear = 0
	Hud.lit("run", false)
	Hud.hiding(false)
	setCrouch(false)
	Hud.candles(candles)
	if S.introDone then
		Hud.caption(nil, nil)
		Hud.black(false, 1.5)
	end
end
function On.Room(i, kind)
	S.room, S.kind = i, kind
	S.act = i <= 12 and 1 or i <= 24 and 2 or 3
	local m = Mood[S.act]
	TweenService:Create(atmo, TweenInfo.new(4), { Color = m[1], Density = kind == "safe" and 0.28 or 0.42 }):Play()
	TweenService:Create(cc, TweenInfo.new(4), { TintColor = kind == "chase" and Color3.fromRGB(255, 190, 175) or m[2] }):Play()
	if kind ~= "hall" and kind ~= "finale" and kind ~= "chase" then
		Hud.objective("")
	end
end
function On.Act(key)
	if S.introDone then
		Hud.act(t(key))
		Audio.play("sting", nil, 0.7)
	else
		S.pendingAct = key
	end
end
function On.Voice(key)
	Audio.play("radio", nil, 0.5)
	Hud.subtitle(t(key))
end
function On.Objective(key, a, b)
	Hud.objective(a and string.format(t(key), a, b) or t(key))
end
function On.Toast(key, a, b)
	Hud.toast(a and string.format(t(key), a, b) or t(key))
end
function On.Snd(name, pos)
	Audio.play(name, pos, 1, 0.95 + math.random() * 0.1, name == "alarm" and 300 or 110)
end
function On.Candles(n)
	Hud.candles(n)
end
function On.Note(key)
	Audio.play("paper", nil, 0.6)
	Hud.note(key)
end
function On.Danger(kind)
	Audio.play("sting", nil, 0.9)
	Hud.toast(t("hint_" .. kind))
	if kind == "draught" then
		Audio.play("howl", nil, 1)
	end
end
function On.Blackout(on)
	S.blackout = on
end
function On.Chase(on)
	S.chase = on
	if on then
		S.stamina, S.tired = 1, false
	else
		Hud.objective("")
	end
end
function On.Hide(on)
	S.hidden = on
	S.sprint = false
	Hud.lit("run", false)
	Hud.hiding(on)
	Audio.play("closet", nil, 0.5)
end
function On.Calm()
	S.fear *= 0.2
end
function On.Hurt(by)
	Audio.play("hurt", nil, 1)
	Audio.play("scare" .. (by == "Closet" and "Manikin" or by), nil, 0.7)
	View.shake = 3
	S.fear = 1
end
function On.Jumpscare(by, wait_)
	S.dead = true
	Hud.hiding(false)
	View.jumpscare(by, function()
		Hud.black(true, 0.05)
		task.spawn(function()
			for i = math.ceil(wait_ - 1.5), 1, -1 do
				if not S.dead or S.ended then
					return
				end
				Hud.caption(t("died") .. "\n" .. t("d_" .. string.lower(by)), string.format(t("respawn"), i) .. "\n\n" .. t("hint_" .. string.lower(by)), Color3.fromRGB(168, 40, 34))
				task.wait(1)
			end
		end)
	end)
end
function On.GameOver()
	S.dead, S.ended = true, true
	Hud.black(true, 1)
	Hud.caption(t("gameover"), t("gameover2"), Color3.fromRGB(168, 40, 34))
end
function On.Ending(kind)
	S.dead, S.ended = true, true
	Hud.black(true, 3)
	Hud.objective("")
	Audio.play("sting", nil, 0.8)
	task.wait(3.2)
	Hud.caption(t("end_" .. kind .. "_t"), t("end_" .. kind))
	task.wait(15)
	for i = 12, 1, -1 do
		if not S.ended then
			return
		end
		Hud.caption(t("title"), string.format(t("newrun"), i))
		task.wait(1)
	end
end
function On.NewRun()
	S.blackout, S.chase, S.room, S.act, S.kind = false, false, 1, 1, "lobby"
	Hud.objective("")
end
Ev.OnClientEvent:Connect(function(name, ...)
	local fn = On[name]
	if fn then
		fn(...)
	end
end)

------------------------------------------------------------------ вступление
Act:FireServer("ready")
task.spawn(function()
	Hud.caption(t("title"), t("subtitle") .. "\n\n" .. t("headphones"))
	task.wait(1.5)
	Audio.play("phone", nil, 0.6)
	task.wait(3.5)
	Hud.caption(nil, nil)
	Hud.black(false, 2)
	S.introDone = true
	task.wait(1)
	if S.pendingAct then
		Hud.act(t(S.pendingAct))
		Audio.play("sting", nil, 0.7)
	end
end)
