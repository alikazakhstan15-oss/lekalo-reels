-- Интерфейс: кнопки для телефона, субтитры, записки, титры
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Strings = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Strings)
local player = Players.LocalPlayer
local Hud = {}
local INK, BLOOD = Color3.fromRGB(226, 218, 196), Color3.fromRGB(168, 40, 34)
local SERIF, UI = Enum.Font.Merriweather, Enum.Font.RobotoCondensed

function Hud.t(key)
	return Strings.get(player.LocaleId, key)
end
local t = Hud.t

local gui = Instance.new("ScreenGui")
gui.Name = "Horror"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent or gui
	return o
end

local function label(props, parent)
	local base = { BackgroundTransparency = 1, TextColor3 = INK, Font = UI, TextSize = 20, Text = "", TextWrapped = true, TextStrokeTransparency = 0.6 }
	for k, v in props do
		base[k] = v
	end
	return new("TextLabel", base, parent)
end

local function fade(o, prop, goal, time)
	local tw = TweenService:Create(o, TweenInfo.new(time), { [prop] = goal })
	tw:Play()
	return tw
end

-- виньетка из четырёх градиентов
local vig = {}
for i, d in { { UDim2.fromScale(1, 0.4), UDim2.fromScale(0, 0), 90 }, { UDim2.fromScale(1, 0.4), UDim2.fromScale(0, 0.6), -90 }, { UDim2.fromScale(0.35, 1), UDim2.fromScale(0, 0), 0 }, { UDim2.fromScale(0.35, 1), UDim2.fromScale(0.65, 0), 180 } } do
	local f = new("Frame", { Size = d[1], Position = d[2], BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 1 })
	new("UIGradient", { Rotation = d[3], Transparency = NumberSequence.new(0, 1) }, f)
	vig[i] = f
end
function Hud.vignette(amount, color)
	for _, f in vig do
		f.BackgroundTransparency = 1 - math.clamp(amount, 0, 1)
		f.BackgroundColor3 = color or Color3.new(0, 0, 0)
	end
end

-- батарея, выносливость, свечи
local stats = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(200, 80), Position = UDim2.new(0, 20, 0, 56), ZIndex = 3 })
local function bar(y, color)
	local back = new("Frame", { Size = UDim2.fromOffset(150, 7), Position = UDim2.fromOffset(0, y), BackgroundColor3 = Color3.fromRGB(20, 20, 22), BackgroundTransparency = 0.35, BorderSizePixel = 0 }, stats)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, back)
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0 }, back)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	return fill
end
local candle = label({ Size = UDim2.fromOffset(200, 22), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 20, Font = SERIF }, stats)
local batt = bar(30, Color3.fromRGB(230, 200, 120))
local stam = bar(43, Color3.fromRGB(130, 170, 180))
local hp = bar(56, BLOOD)
function Hud.stats(battery, stamina, health)
	batt.Size = UDim2.fromScale(battery / 100, 1)
	stam.Size = UDim2.fromScale(stamina, 1)
	hp.Size = UDim2.fromScale(health, 1)
end
function Hud.candles(n)
	candle.Text = string.format(t("candles"), math.max(0, n))
end

local objective = label({ Size = UDim2.new(0.6, 0, 0, 44), Position = UDim2.fromScale(0.2, 0.06), TextSize = 20, Font = SERIF, ZIndex = 3 })
function Hud.objective(text)
	objective.Text = text or ""
	objective.TextTransparency = 1
	fade(objective, "TextTransparency", 0.05, 0.8)
end

local toast = label({ Size = UDim2.new(0.6, 0, 0, 40), Position = UDim2.fromScale(0.2, 0.62), TextSize = 21, TextTransparency = 1, ZIndex = 3 })
local toastN = 0
function Hud.toast(text)
	toastN += 1
	local n = toastN
	toast.Text = text
	fade(toast, "TextTransparency", 0, 0.2)
	task.delay(3, function()
		if n == toastN then
			fade(toast, "TextTransparency", 1, 0.6)
		end
	end)
end

local sub = label({ Size = UDim2.new(0.64, 0, 0, 70), Position = UDim2.fromScale(0.18, 0.76), TextSize = 23, Font = SERIF, TextTransparency = 1, ZIndex = 4 })
local subN = 0
function Hud.subtitle(text)
	subN += 1
	local n = subN
	sub.Text = text
	sub.TextTransparency = 0
	sub.MaxVisibleGraphemes = 0
	task.spawn(function()
		for i = 1, (utf8.len(text) or #text) do
			if n ~= subN then
				return
			end
			sub.MaxVisibleGraphemes = i
			task.wait(0.035)
		end
		sub.MaxVisibleGraphemes = -1
		task.wait(3.5)
		if n == subN then
			fade(sub, "TextTransparency", 1, 1)
		end
	end)
end

-- чёрный экран и крупный текст
local black = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 20 })
local big = label({ Size = UDim2.fromScale(0.8, 0.3), Position = UDim2.fromScale(0.1, 0.24), TextSize = 46, Font = SERIF, ZIndex = 22, TextTransparency = 1 })
local small = label({ Size = UDim2.fromScale(0.7, 0.42), Position = UDim2.fromScale(0.15, 0.5), TextSize = 21, Font = SERIF, ZIndex = 22, TextTransparency = 1, TextYAlignment = Enum.TextYAlignment.Top })
function Hud.black(on, time)
	fade(black, "BackgroundTransparency", on and 0 or 1, time or 0.5)
end
function Hud.caption(a, b, color)
	big.Text, small.Text = a or "", b or ""
	big.TextColor3 = color or INK
	fade(big, "TextTransparency", a and 0 or 1, 0.8)
	fade(small, "TextTransparency", b and 0 or 1, 0.8)
end
function Hud.act(text)
	Hud.caption(text, nil)
	task.delay(4, function()
		if big.Text == text then
			fade(big, "TextTransparency", 1, 1.5)
		end
	end)
end

-- записка
local note = new("TextButton", { Size = UDim2.fromScale(0.5, 0.82), Position = UDim2.fromScale(0.25, 0.09), BackgroundColor3 = Color3.fromRGB(206, 192, 156), AutoButtonColor = false, Text = "", Visible = false, ZIndex = 10, BorderSizePixel = 0, Rotation = -1 })
new("UIGradient", { Rotation = 70, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 130, 100)) }, note)
local nt = label({ Size = UDim2.fromScale(0.86, 0.14), Position = UDim2.fromScale(0.07, 0.04), TextColor3 = Color3.fromRGB(90, 24, 20), Font = SERIF, TextSize = 25, ZIndex = 11, TextStrokeTransparency = 1 }, note)
local nb = label({ Size = UDim2.fromScale(0.86, 0.66), Position = UDim2.fromScale(0.07, 0.19), TextColor3 = Color3.fromRGB(38, 28, 22), Font = SERIF, TextScaled = true, ZIndex = 11, TextStrokeTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, note)
new("UITextSizeConstraint", { MaxTextSize = 21, MinTextSize = 11 }, nb)
local nc = label({ Size = UDim2.fromScale(0.86, 0.08), Position = UDim2.fromScale(0.07, 0.89), TextColor3 = Color3.fromRGB(110, 60, 50), TextSize = 19, ZIndex = 11, TextStrokeTransparency = 1 }, note)
note.Activated:Connect(function()
	note.Visible = false
end)
function Hud.note(key)
	nt.Text, nb.Text, nc.Text = t(key .. "_t"), t(key), "[ " .. t("close") .. " ]"
	note.Visible = true
end

-- кнопки
Hud.buttons = {}
local function button(key, pos, size, icon)
	local b = new("TextButton", { Size = UDim2.fromOffset(size, size), Position = pos, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(14, 14, 18), BackgroundTransparency = 0.45, Text = t(key), TextColor3 = INK, Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 6, AutoButtonColor = false, Active = true })
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
	local s = new("UIStroke", { Color = INK, Transparency = 0.55, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	Hud.buttons[key] = b
	b.Name = key
	return b, s
end
local touch = UIS.TouchEnabled
button("run", UDim2.new(1, -74, 1, -84), 88)
button("crouch", UDim2.new(1, -172, 1, -62), 70)
button("light", UDim2.new(1, -72, 1, -186), 70)
button("leave", UDim2.new(0.5, 0, 0.84, 0), 92)
Hud.buttons.leave.Visible = false
if not touch then
	Hud.buttons.leave.Text ..= "\n(C)"
end
for _, k in { "run", "crouch", "light" } do
	Hud.buttons[k].Visible = touch
end
function Hud.lit(key, on)
	local b = Hud.buttons[key]
	b.BackgroundColor3 = on and Color3.fromRGB(120, 104, 60) or Color3.fromRGB(14, 14, 18)
end
function Hud.hiding(on)
	Hud.buttons.leave.Visible = on
	for _, k in { "run", "crouch", "light" } do
		Hud.buttons[k].Visible = touch and not on
	end
end
if not touch then
	local keys = label({ Size = UDim2.fromOffset(330, 24), Position = UDim2.new(0, 20, 1, -40), TextSize = 16, TextTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Left, Text = "Shift – " .. t("run") .. "   C – " .. t("crouch") .. "   F – " .. t("light") })
	task.delay(40, function()
		keys:Destroy()
	end)
end
return Hud
