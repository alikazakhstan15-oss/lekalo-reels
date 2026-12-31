-- Монстры: скелет + процедурная анимация. Строятся и двигаются на клиенте, сервер двигает только невидимую точку.
local Kit = require(script.Parent.Kit)
local M = Kit.M
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local sin, cos, pi, noise = math.sin, math.cos, math.pi, math.noise

local Rig = {}
Rig.__index = Rig

function Rig.new(parent, name, scale)
	local self = setmetatable({ bones = {}, order = {}, parts = {}, cfs = {}, rot = {}, world = {}, scale = scale or 1, t = 0, phase = 0, seed = math.random() * 50, blend = {} }, Rig)
	self.model = Kit.model(parent, name)
	return self
end

function Rig:bone(name, parent, cf)
	self.bones[name] = { parent = parent, c0 = CF(cf.Position * self.scale) * (cf - cf.Position) }
	table.insert(self.order, name)
	return name
end

function Rig:add(bone, shape, size, cf, color, mat, opts)
	local s = self.scale
	local fn = shape == "ball" and Kit.ball or Kit.part
	local p
	if shape == "cyl" then
		p = Kit.cyl(self.model, size.Y * s, size.X * s, CF(), color, mat, opts)
		cf = cf * A(0, 0, pi / 2)
	else
		p = fn(self.model, size * s, CF(), color, mat, opts)
	end
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.CastShadow = size.X * size.Y * size.Z > 0.6
	table.insert(self.parts, { p, bone, CF(cf.Position * s) * (cf - cf.Position), shape })
	return p
end

-- рука или нога: два сегмента с узловатыми суставами, кисть с пальцами
function Rig:limb(n, parent, cf, l1, l2, th, color, mat, fingers, fl)
	self:bone(n .. "1", parent, cf)
	self:add(n .. "1", "ball", V(th * 1.25, th * 1.25, th * 1.25), CF(), color, mat)
	self:add(n .. "1", "ball", V(th, l1 * 1.05, th * 0.95), CF(0, -l1 / 2, 0), color, mat)
	self:bone(n .. "2", n .. "1", CF(0, -l1, 0))
	self:add(n .. "2", "ball", V(th * 1.05, th * 1.15, th * 1.05), CF(), color, mat)
	self:add(n .. "2", "ball", V(th * 0.78, l2 * 1.05, th * 0.74), CF(0, -l2 / 2, 0), color, mat)
	self:bone(n .. "3", n .. "2", CF(0, -l2, 0))
	if fingers then
		self:add(n .. "3", "ball", V(th * 1.15, th * 1.3, th * 0.6), CF(0, -th * 0.45, 0), color, mat)
		for i = 1, fingers do
			local k = (i - (fingers + 1) / 2)
			local b = CF(k * th * 0.33, -th * 0.9, 0) * A(-0.15, 0, k * 0.16)
			self:add(n .. "3", "ball", V(th * 0.26, fl * 0.62, th * 0.26), b * CF(0, -fl * 0.25, 0), color, mat)
			self:add(n .. "3", "ball", V(th * 0.2, fl * 0.62, th * 0.2), b * CF(0, -fl * 0.52, 0) * A(-0.45, 0, 0) * CF(0, -fl * 0.24, 0), color, mat)
			self:add(n .. "3", "ball", V(th * 0.12, fl * 0.24, th * 0.12), b * CF(0, -fl * 0.52, 0) * A(-0.45, 0, 0) * CF(0, -fl * 0.58, 0), rgb(30, 24, 20), M.SmoothPlastic)
		end
	else
		self:add(n .. "3", "ball", V(th * 1.1, th * 0.7, th * 2.2), CF(0, -th * 0.15, -th * 0.6), color, mat)
	end
end

function Rig:set(name, cf)
	-- сглаживание между позами
	local old = self.rot[name]
	self.rot[name] = old and self.k < 1 and old:Lerp(cf, self.k) or cf
end

function Rig:solve(root)
	local parts, cfs = table.create(#self.parts), table.create(#self.parts)
	for _, n in self.order do
		local b = self.bones[n]
		local base = b.parent and self.world[b.parent] or root
		self.world[n] = base * b.c0 * (self.rot[n] or CF())
	end
	for i, e in self.parts do
		parts[i] = e[1]
		cfs[i] = self.world[e[2]] * e[3]
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- state: "idle" | "walk" | "run" | "attack" | свои; speed в студах/с
function Rig:update(dt, root, state, speed)
	self.t += dt
	self.phase += dt * speed
	self.k = math.min(1, dt * (self.snap or 12))
	self.anim(self, self.t, state, speed, dt)
	self:solve(root)
end

function Rig:destroy()
	self.model:Destroy()
end

local Rigs = {}

local function n1(r, t, k)
	return noise(t, r.seed + k * 7.3, 0.5)
end

-------------------------------------------------------------------- САНИТАР
function Rigs.Orderly(parent)
	local r = Rig.new(parent, "Orderly", 1)
	local coat, skin, band = rgb(126, 122, 104), rgb(112, 100, 92), rgb(156, 146, 118)
	local stain = rgb(66, 46, 34)
	r:bone("hip", nil, CF(0, 4.6, 0))
	r:add("hip", "ball", V(2, 1.7, 1.4), CF(), coat, M.Fabric)
	for i = 0, 7 do -- полы халата
		local a = i * pi / 4
		r:add("hip", "box", V(0.92, 3.3, 0.14), A(0, a, 0) * CF(0, -1.5, -0.78) * A(0.03 + (i % 3) * 0.03, 0, (i % 2) * 0.05), i % 3 == 0 and rgb(120, 112, 92) or coat, M.Fabric)
	end
	r:bone("sp1", "hip", CF(0, 0.7, 0))
	r:add("sp1", "ball", V(1.9, 1.9, 1.3), CF(0, 0.5, 0), coat, M.Fabric)
	r:bone("sp2", "sp1", CF(0, 1.2, 0))
	r:add("sp2", "ball", V(2.7, 2.3, 1.7), CF(0, 0.6, 0.1), coat, M.Fabric)
	r:add("sp2", "ball", V(1.9, 1.3, 1.5), CF(0, 1.1, 0.6), coat, M.Fabric)
	r:add("sp2", "box", V(0.08, 3, 0.06), CF(0, -0.1, -0.79), rgb(60, 56, 48), M.Fabric)
	for i = 0, 3 do
		r:add("sp2", "ball", V(0.16, 0.16, 0.1), CF(0.15, 1 - i * 0.6, -0.8), rgb(40, 36, 30), M.SmoothPlastic)
		r:add("sp2", "ball", V(0.5 + i * 0.12, 0.6, 0.08), CF(-0.6 + i * 0.33, 0.8 - i * 0.42, -0.74), stain, M.Fabric)
	end
	for i = 0, 5 do -- хребет сквозь халат
		r:add("sp2", "ball", V(0.4, 0.34, 0.5), CF(0, 1.5 - i * 0.45, 1.15 - math.abs(i - 1) * 0.08), rgb(110, 104, 90), M.Fabric)
	end
	r:bone("neck", "sp2", CF(0, 1.6, -0.25))
	r:add("neck", "ball", V(0.62, 1.5, 0.62), CF(0, 0.35, 0), skin, M.Plaster)
	r:bone("head", "neck", CF(0, 0.95, -0.1))
	r:add("head", "ball", V(1.35, 1.95, 1.5), CF(0, 0.5, 0), skin, M.Plaster)
	for i = 0, 5 do -- бинты плотно по форме черепа
		local y = 0.42 + i * 0.155
		local w = math.sqrt(math.max(0.05, 1 - ((y - 0.5) / 1.0) ^ 2))
		r:add("head", "ball", V(1.35 * w + 0.13, 0.36, 1.5 * w + 0.13), CF(0, y, 0) * A(0.05 * (i - 3), 0, 0.1 * (i % 2 == 0 and 1 or -1)), i % 2 == 0 and band or rgb(138, 126, 100), M.Fabric)
	end
	r:add("head", "ball", V(0.16, 1.5, 0.05), CF(0.55, 0.1, 0.55) * A(0, 0, 0.15), band, M.Fabric) -- свисающий конец
	for _, x in { -0.33, 0.33 } do -- тёмные пятна там, где глаза
		r:add("head", "ball", V(0.44, 0.46, 0.14), CF(x, 0.72, -0.72), rgb(30, 18, 14), M.SmoothPlastic)
		r:add("head", "box", V(0.09, 0.85, 0.04), CF(x * 1.05, 0.26, -0.69) * A(-0.2, 0, 0), rgb(34, 20, 16), M.SmoothPlastic)
	end
	r:bone("jaw", "head", CF(0, 0.15, -0.25))
	r:add("jaw", "ball", V(0.95, 1.05, 0.95), CF(0, -0.32, -0.2), skin, M.Plaster)
	r:add("jaw", "ball", V(0.6, 0.95, 0.3), CF(0, -0.2, -0.6), rgb(8, 4, 4), M.SmoothPlastic)
	for i = -2, 2 do
		r:add("jaw", "ball", V(0.1, 0.24, 0.08), CF(i * 0.11, -0.52 + math.abs(i) * 0.05, -0.72), rgb(150, 134, 92), M.SmoothPlastic)
		r:add("head", "ball", V(0.1, 0.22, 0.08), CF(i * 0.11, 0.19, -0.79), rgb(150, 134, 92), M.SmoothPlastic)
	end
	r:limb("aL", "sp2", CF(-1.4, 1.15, 0), 2.7, 2.8, 0.62, skin, M.Plaster, 4, 1.25)
	r:limb("aR", "sp2", CF(1.4, 1.15, 0), 2.7, 2.8, 0.62, skin, M.Plaster, 4, 1.25)
	for _, s in { "aL", "aR" } do
		r:add(s .. "1", "ball", V(1, 2.9, 1), CF(0, -1.2, 0), coat, M.Fabric)
		r:add(s .. "2", "ball", V(0.9, 1.1, 0.9), CF(0, -0.3, 0), coat, M.Fabric)
	end
	r:limb("lL", "hip", CF(-0.55, -0.4, 0), 2, 2.1, 0.72, rgb(58, 56, 52), M.Fabric)
	r:limb("lR", "hip", CF(0.55, -0.4, 0), 2, 2.1, 0.72, rgb(58, 56, 52), M.Fabric)
	r:bone("keys", "hip", CF(1, 0, -0.5))
	r:add("keys", "cyl", V(0.6, 0.06, 0.6), CF(0, -0.3, 0) * A(pi / 2, 0, 0), rgb(160, 130, 70), M.Metal)
	for i = -2, 2 do
		r:add("keys", "box", V(0.1, 0.6, 0.05), CF(i * 0.1, -0.8, 0) * A(0, 0, i * 0.2), rgb(170, 140, 80), M.Metal)
	end
	r.anim = function(self, t, st, speed)
		local walk = math.clamp(speed / 7, 0, 1)
		local run = st == "run" and 1 or 0
		local p = self.phase * (run == 1 and 0.62 or 0.75)
		local s, c = sin(p), cos(p)
		local br = sin(t * 1.6) * 0.03
		local amp = 0.5 * walk + 0.25 * run
		self:set("hip", CF(0, -math.abs(s) * 0.25 * walk - run * 0.3, 0) * A(0, s * 0.12 * walk, s * 0.06 * walk))
		self:set("sp1", A(-0.18 - run * 0.3, 0, -s * 0.05))
		self:set("sp2", A(-0.22 + br - run * 0.2, -s * 0.15 * walk, 0))
		self:set("neck", A(0.1 + run * 0.2, 0, 0))
		local tw = n1(self, t * 1.1, 1)
		local jerk = n1(self, t * 9, 2) > 0.42 and 0.35 or 0
		if st == "listen" then
			self:set("head", A(0.05, sin(t * 0.9) * 0.8, 0.45 + jerk))
		else
			self:set("head", A(0.12 + run * 0.25, tw * 0.7, tw * 0.5 + jerk))
		end
		self:set("jaw", A(run * -0.55 - 0.08 - math.abs(br), 0, 0))
		self:set("lL1", A(s * amp + 0.05, 0, 0))
		self:set("lR1", A(-s * amp + 0.05, 0, 0))
		self:set("lL2", A(-math.max(0, c) * amp * 1.3 - 0.05, 0, 0))
		self:set("lR2", A(-math.max(0, -c) * amp * 1.3 - 0.05, 0, 0))
		if st == "attack" then
			self:set("aL1", A(1.7 + sin(t * 24) * 0.12, 0.3, -0.25))
			self:set("aR1", A(1.7 + cos(t * 22) * 0.12, -0.3, 0.25))
			self:set("aL2", A(0.35, 0, 0))
			self:set("aR2", A(0.35, 0, 0))
			self:set("jaw", A(-0.9, 0, 0))
			self:set("head", A(sin(t * 31) * 0.1, sin(t * 27) * 0.12, sin(t * 19) * 0.25))
		else
			local reach = run * 1.25
			self:set("aL1", A(reach - s * 0.35 * walk + 0.15, 0, -0.1))
			self:set("aR1", A(reach + s * 0.35 * walk + 0.15, 0, 0.1))
			self:set("aL2", A(0.3 + run * 0.3 + br, 0, 0))
			self:set("aR2", A(0.3 + run * 0.3 + br, 0, 0))
			self:set("aL3", A(0.2 + sin(t * 2.2) * 0.18, 0, 0))
			self:set("aR3", A(0.2 + sin(t * 2.7) * 0.18, 0, 0))
		end
		self:set("keys", A(s * 0.5 * walk, 0, c * 0.3 * walk))
	end
	return r
end

-------------------------------------------------------------------- ПЛАКСА
function Rigs.Weeper(parent)
	local r = Rig.new(parent, "Weeper", 1.05)
	local gown, skin, hair = rgb(140, 142, 134), rgb(150, 144, 138), rgb(14, 12, 13)
	r:bone("hip", nil, CF(0, 1.1, 0))
	r:add("hip", "ball", V(1.5, 1.2, 1.3), CF(), gown, M.Fabric)
	r:bone("sp", "hip", CF(0, 0.4, 0))
	r:add("sp", "ball", V(1.35, 2.1, 1), CF(0, 0.85, 0), gown, M.Fabric)
	r:add("sp", "ball", V(1.6, 0.7, 0.9), CF(0, 1.6, 0), gown, M.Fabric)
	for i = 0, 4 do
		r:add("sp", "ball", V(0.22, 0.22, 0.25), CF(0, 0.3 + i * 0.32, 0.47), skin, M.SmoothPlastic)
	end
	for i = 0, 8 do -- подол рубашки
		r:add("hip", "ball", V(0.75, 2, 0.3), A(0, i * 0.7, 0) * CF(0, -0.55, -0.5) * A(0.16, 0, 0), i % 3 == 0 and rgb(116, 116, 106) or gown, M.Fabric)
	end
	r:bone("head", "sp", CF(0, 1.95, -0.05))
	r:add("head", "ball", V(0.4, 0.8, 0.4), CF(0, -0.1, 0), skin, M.SmoothPlastic)
	r:add("head", "ball", V(1.3, 1.5, 1.3), CF(0, 0.65, 0), skin, M.SmoothPlastic)
	for _, x in { -0.29, 0.29 } do
		r:add("head", "ball", V(0.46, 0.56, 0.2), CF(x, 0.72, -0.55), rgb(4, 3, 4), M.SmoothPlastic)
		r:add("head", "ball", V(0.07, 0.07, 0.06), CF(x, 0.7, -0.67), rgb(255, 255, 255), M.Neon)
		r:add("head", "box", V(0.1, 0.7, 0.04), CF(x, 0.28, -0.56) * A(-0.28, 0, 0), rgb(22, 20, 24), M.SmoothPlastic)
	end
	r:bone("jaw", "head", CF(0, 0.3, -0.3))
	r:add("jaw", "ball", V(0.55, 0.6, 0.4), CF(0, -0.12, -0.12), rgb(6, 3, 4), M.SmoothPlastic)
	r:add("jaw", "ball", V(0.7, 0.35, 0.5), CF(0, -0.45, -0.05), skin, M.SmoothPlastic)
	r:add("head", "ball", V(1.48, 1.3, 1.45), CF(0, 0.9, 0.12), hair, M.Fabric)
	r:bone("back", "head", CF(0, 0.9, 0.45))
	r:add("back", "ball", V(1.35, 3, 0.55), CF(0, -1.2, 0.05), hair, M.Fabric)
	for i = 0, 15 do -- пряди
		local a = (i < 8 and -2.6 + i * 0.27 or 0.7 + (i - 8) * 0.27)
		local side = math.abs(a) > 0.55
		r:bone("h" .. i, "head", A(0, a, 0) * CF(0, 1.05, -0.62))
		r:add("h" .. i, "ball", V(side and 0.34 or 0.26, side and 3 or 2.3, 0.16), CF(0, side and -1.25 or -0.9, side and -0.02 or -0.1), hair, M.Fabric)
	end
	r:limb("aL", "sp", CF(-0.75, 1.55, 0), 1.25, 1.3, 0.34, skin, M.SmoothPlastic, 5, 0.85)
	r:limb("aR", "sp", CF(0.75, 1.55, 0), 1.25, 1.3, 0.34, skin, M.SmoothPlastic, 5, 0.85)
	r:limb("lL", "hip", CF(-0.38, -0.2, -0.1), 1.4, 1.4, 0.42, skin, M.SmoothPlastic)
	r:limb("lR", "hip", CF(0.38, -0.2, -0.1), 1.4, 1.4, 0.42, skin, M.SmoothPlastic)
	r.anim = function(self, t, st, speed)
		local sway = n1(self, t * 0.8, 3)
		self:set("back", A(st == "idle" and 0.9 or st == "notice" and 0.2 or -0.3, 0, sway * 0.1))
		for i = 0, 15 do
			local a = (i < 8 and -2.6 + i * 0.27 or 0.7 + (i - 8) * 0.27)
			local hang = (st == "idle" and 1 or st == "notice" and 0.15 or 0)
			local wild = (st == "run" or st == "attack") and 1 or 0
			self:set("h" .. i, A(0, -a, 0) * A(hang, 0, 0) * A(0, a, 0) * A(wild * (-0.5 - 0.35 * sin(t * 9 + i)) + sway * 0.12, 0, sin(t * 1.3 + i) * 0.05 + wild * sin(t * 7 + i * 2) * 0.25))
		end
		if st == "idle" or st == "notice" then
			local sob = math.abs(sin(t * 3.4)) * 0.07 * (0.5 + 0.5 * sin(t * 0.7))
			local up = st == "notice" and 1 or 0
			self:set("hip", CF(0, -0.35, 0.2) * A(0, 0, 0))
			self:set("sp", A(-0.5 - sob + up * 0.45, 0, sway * 0.1))
			self:set("head", A(-0.55 - sob * 2 + up * 0.75, up * n1(self, t * 14, 4) * 0.4, up * 0.5 + sway * 0.2))
			self:set("jaw", A(-up * 0.25, 0, 0))
			for _, s in { "L", "R" } do
				local x = s == "L" and -1 or 1
				self:set("l" .. s .. "1", A(2.25, x * -0.1, 0))
				self:set("l" .. s .. "2", A(-2.2, 0, 0))
				self:set("l" .. s .. "3", A(0, 0, 0))
				self:set("a" .. s .. "1", A(1.35, x * 0.35, 0))
				self:set("a" .. s .. "2", A(0.9 + sob, x * 0.5, 0))
				self:set("a" .. s .. "3", A(0.5, 0, 0))
			end
		else
			local p = self.phase * 0.9
			local s1 = sin(p)
			self:set("hip", CF(0, 1.55 + math.abs(s1) * 0.12, 0) * A(-0.2, 0, s1 * 0.1))
			self:set("sp", A(-0.4, s1 * 0.2, 0))
			self:set("head", A(0.45, n1(self, t * 20, 5) * 0.4, n1(self, t * 16, 6) * 0.8))
			self:set("jaw", CF(0, -0.35, 0) * A(-0.7, 0, 0))
			self:set("lL1", A(s1 * 0.9, 0, 0))
			self:set("lR1", A(-s1 * 0.9, 0, 0))
			self:set("lL2", A(-0.5 - math.max(0, cos(p)) * 0.8, 0, 0))
			self:set("lR2", A(-0.5 - math.max(0, -cos(p)) * 0.8, 0, 0))
			self:set("aL1", A(1.9 + sin(t * 17) * 0.2, 0.2, 0))
			self:set("aR1", A(1.9 + cos(t * 15) * 0.2, -0.2, 0))
			self:set("aL2", A(0.2, 0, 0))
			self:set("aR2", A(0.2, 0, 0))
		end
	end
	return r
end

-------------------------------------------------------------------- МАНЕКЕН
function Rigs.Manikin(parent)
	local r = Rig.new(parent, "Manikin", 1.15)
	local wood, dark, joint = rgb(142, 122, 96), rgb(40, 28, 22), rgb(96, 74, 52)
	r.snap = 60
	r:bone("hip", nil, CF(0, 3.1, 0))
	r:add("hip", "ball", V(1.35, 1, 0.95), CF(), wood, M.Wood)
	r:bone("sp", "hip", CF(0, 0.5, 0))
	r:add("sp", "ball", V(0.7, 0.6, 0.7), CF(0, 0.1, 0), joint, M.Wood)
	r:add("sp", "ball", V(1.55, 1.9, 1.05), CF(0, 1, 0), wood, M.Wood)
	r:add("sp", "ball", V(1.75, 0.8, 0.95), CF(0, 1.6, 0), wood, M.Wood)
	for i = 0, 5 do -- трещины
		r:add("sp", "box", V(0.04, 0.5, 0.04), CF(-0.1 + (i % 3) * 0.13, 1.55 - i * 0.2, -0.49 + math.abs(i - 2.5) * 0.02) * A(0, 0, (i % 2 == 0 and 0.5 or -0.6)), dark, M.SmoothPlastic)
	end
	r:bone("neck", "sp", CF(0, 2, 0))
	r:add("neck", "ball", V(0.42, 0.7, 0.42), CF(0, 0.1, 0), joint, M.Wood)
	r:bone("head", "neck", CF(0, 0.4, 0))
	r:add("head", "ball", V(1.1, 1.4, 1.15), CF(0, 0.5, 0), wood, M.Wood)
	for _, x in { -0.24, 0.24 } do
		r:add("head", "ball", V(0.34, 0.36, 0.16), CF(x, 0.62, -0.5), dark, M.SmoothPlastic)
		r:add("head", "ball", V(0.2, 0.22, 0.12), CF(x, 0.62, -0.55), rgb(235, 230, 215), M.SmoothPlastic)
		r:add("head", "ball", V(0.09, 0.1, 0.08), CF(x, 0.62, -0.6), rgb(0, 0, 0), M.SmoothPlastic)
		r:add("head", "ball", V(0.24, 0.2, 0.1), CF(x * 1.45, 0.34, -0.445), rgb(118, 56, 46), M.SmoothPlastic)
	end
	r:add("head", "ball", V(0.14, 0.34, 0.2), CF(0, 0.45, -0.58), wood, M.Wood)
	for i = -5, 5 do -- слишком широкая улыбка
		local y = 0.1 + (i * i) * 0.012
		r:add("head", "box", V(0.09, 0.2, 0.05), CF(i * 0.085, y, -0.56 + (i * i) * 0.0075) * A(0, 0, i * 0.08), dark, M.SmoothPlastic)
		r:add("head", "box", V(0.066, 0.14, 0.05), CF(i * 0.085, y, -0.575 + (i * i) * 0.0075) * A(0, 0, i * 0.08), rgb(225, 215, 190), M.SmoothPlastic)
	end
	r:add("head", "box", V(0.05, 0.62, 0.05), CF(0.27, 0.93, -0.4) * A(0.75, 0, -0.35), dark, M.SmoothPlastic)
	r:limb("aL", "sp", CF(-0.98, 1.6, 0), 1.35, 1.35, 0.42, wood, M.Wood, 5, 0.8)
	r:limb("aR", "sp", CF(0.98, 1.6, 0), 1.35, 1.35, 0.42, wood, M.Wood, 5, 0.8)
	r:limb("lL", "hip", CF(-0.42, -0.25, 0), 1.35, 1.4, 0.55, wood, M.Wood)
	r:limb("lR", "hip", CF(0.42, -0.25, 0), 1.35, 1.4, 0.55, wood, M.Wood)
	for _, l in { "aL", "aR", "lL", "lR" } do
		for _, j in { "1", "2", "3" } do
			r:add(l .. j, "ball", V(0.4, 0.4, 0.48), CF(), joint, M.Wood)
		end
	end
	local names = { "sp", "neck", "head", "aL1", "aL2", "aR1", "aR2", "lL1", "lL2", "lR1", "lR2" }
	r.anim = function(self, t, st, speed)
		if st == "attack" then
			self:set("head", A(0.1 + sin(t * 40) * 0.05, 0, sin(t * 23) * 0.5))
			self:set("sp", A(-0.35, 0, 0))
			self:set("aL1", A(1.8, 0.35, 0))
			self:set("aR1", A(1.8, -0.35, 0))
			self:set("aL2", A(0.3 + sin(t * 30) * 0.2, 0, 0))
			self:set("aR2", A(0.3 + cos(t * 30) * 0.2, 0, 0))
			return
		end
		-- каждые 2.6 студа пути поза меняется рывком; стоя — абсолютно неподвижен
		local step = math.floor(self.phase / 2.6)
		if step == self.lastStep then
			return
		end
		self.lastStep = step
		local g = Random.new(step * 13 + math.floor(self.seed * 100))
		local function q(a, b)
			return g:NextNumber(a, b)
		end
		local pose = {
			sp = A(q(-0.4, 0.1), q(-0.3, 0.3), q(-0.25, 0.25)), neck = A(0, 0, q(-0.4, 0.4)), head = A(q(-0.1, 0.25), q(-0.2, 0.2), q(-0.7, 0.7)),
			aL1 = A(q(0.2, 2.3), q(-0.4, 0.4), q(-0.9, 0)), aR1 = A(q(0.2, 2.3), q(-0.4, 0.4), q(0, 0.9)), aL2 = A(q(0, 1.4), 0, 0), aR2 = A(q(0, 1.4), 0, 0),
		}
		local f = step % 2 == 0 and 1 or -1
		pose.lL1, pose.lR1 = A(f * 0.5, 0, 0), A(-f * 0.4, 0, 0)
		pose.lL2, pose.lR2 = A(f > 0 and -0.35 or -0.1, 0, 0), A(f > 0 and -0.1 or -0.35, 0, 0)
		for _, n in names do
			self.rot[n] = pose[n]
		end
		self.rot.hip = CF(0, -0.18, 0)
	end
	return r
end

-------------------------------------------------------------------- СКВОЗНЯК
function Rigs.Draught(parent)
	local r = Rig.new(parent, "Draught", 1)
	local sheet, dirty, skin = rgb(150, 146, 132), rgb(92, 86, 74), rgb(118, 110, 104)
	local g = Random.new(7)
	r:bone("core", nil, CF(0, 5, 0))
	r:add("core", "ball", V(4, 5, 4), CF(), rgb(20, 18, 20), M.Fabric)
	for i = 1, 30 do -- рваные простыни: свисают слоями, как мокрая ткань
		local n = "s" .. i
		local th = i * 2.4
		local top = i <= 12
		r:bone(n, "core", A(0, th, 0) * CF(0, top and g:NextNumber(1.6, 2.7) or g:NextNumber(-0.6, 1.4), top and -0.9 or -1.75))
		local c = i % 3 == 0 and dirty or i % 3 == 1 and sheet or rgb(140, 135, 120)
		local len = g:NextNumber(3.2, 5.6)
		r:add(n, "ball", V(g:NextNumber(1.9, 2.8), len, 0.75), CF(0, -len * 0.36, -0.15) * A(0.12, 0, g:NextNumber(-0.12, 0.12)), c, M.Fabric)
		r:add(n, "box", V(g:NextNumber(0.5, 1), len * 0.6, 0.06), CF(g:NextNumber(-0.5, 0.5), -len * 0.8, -0.35) * A(0.22, 0, g:NextNumber(-0.25, 0.25)), c, M.Fabric)
	end
	for i = 1, 12 do -- руки
		local n = "a" .. i
		local th = i * 2.4 + 0.4
		r:limb(n, "core", A(0, th, 0) * CF(0, g:NextNumber(-1.8, 2), -1.8), g:NextNumber(1.8, 2.6), g:NextNumber(2, 2.8), 0.42, skin, M.Plaster, 4, 1.1)
	end
	for i, d in { { 0, 1, 1.5 }, { -1.75, -0.9, 0.95 }, { 1.8, -0.5, 0.85 }, { -1.6, 2.2, 0.75 }, { 1.5, 2.6, 0.8 } } do -- лица, проступающие сквозь ткань
		local n = "f" .. i
		local k = d[3]
		r:bone(n, "core", CF(d[1], d[2], -2.5 + math.abs(d[1]) * 0.35) * A(0, -d[1] * 0.4, 0))
		r:add(n, "ball", V(1.7 * k, 2.4 * k, 1.1 * k), CF(), rgb(172, 166, 150), M.Fabric)
		for _, x in { -0.36, 0.36 } do
			r:add(n, "ball", V(0.44 * k, 0.6 * k, 0.3 * k), CF(x * k, 0.36 * k, -0.46 * k), rgb(8, 7, 8), M.SmoothPlastic)
		end
		r:add(n, "ball", V(0.7 * k, 1.35 * k, 0.4 * k), CF(0, -0.62 * k, -0.36 * k), rgb(8, 6, 7), M.SmoothPlastic)
	end
	r.anim = function(self, t, st)
		self:set("core", CF(n1(self, t * 2.5, 1) * 1.2, sin(t * 5) * 0.5, 0) * A(-0.15, n1(self, t * 2, 2) * 0.5, n1(self, t * 2.2, 3) * 0.5))
		for i = 1, 30 do
			self:set("s" .. i, A(0.3 + sin(t * 8 + i * 1.7) * 0.28, 0, sin(t * 6 + i) * 0.22))
		end
		for i = 1, 12 do
			local w = t * 7 + i * 1.9
			self:set("a" .. i .. "1", A(1.5 + sin(w) * 0.6, sin(w * 0.7) * 0.5, 0))
			self:set("a" .. i .. "2", A(0.5 + cos(w * 1.3) * 0.5, 0, 0))
			self:set("a" .. i .. "3", A(0.3 + sin(w * 2) * 0.4, 0, 0))
		end
		for i = 1, 5 do
			self:set("f" .. i, CF(0, 0, -math.abs(sin(t * 2.5 + i * 2)) * (st == "attack" and 0.9 or 0.45)) * A(sin(t * 9 + i) * 0.08, 0, sin(t * 11 + i * 3) * 0.2))
		end
	end
	return r
end

-------------------------------------------------------------------- НУЛЕВОЙ
function Rigs.Zero(parent)
	local r = Rig.new(parent, "Zero", 1)
	local black, bone, grey = rgb(20, 18, 22), rgb(150, 142, 130), rgb(38, 34, 40)
	r:bone("c0", nil, CF(0, 5.2, 0))
	for i = 0, 5 do -- тело-гусеница из сегментов
		if i > 0 then
			r:bone("c" .. i, "c" .. (i - 1), CF(0, 0, 2.3))
		end
		local k = 1 - i * 0.1
		r:add("c" .. i, "ball", V(5.2 * k, 4.8 * k, 4), CF(), i % 2 == 0 and black or grey, M.Fabric)
		r:add("c" .. i, "ball", V(1, 1.8 * k, 1.4), CF(0, 2.2 * k, 0) * A(0.4, 0, 0), bone, M.Plaster) -- позвонки
		for _, s in { -1, 1 } do -- рёбра
			r:add("c" .. i, "ball", V(0.42, 3.6 * k, 0.5), CF(s * 2.35 * k, 0.1, -0.4) * A(0, 0, s * 0.22), bone, M.Plaster)
		end
	end
	r:bone("neck", "c0", CF(0, 0.6, -1.6))
	r:add("neck", "ball", V(2.6, 2.6, 3.4), CF(0, 0, -0.8), black, M.Fabric)
	r:bone("head", "neck", CF(0, 0.4, -2.2))
	-- огромное детское лицо-маска; surf — глубина поверхности в точке
	local function surf(x, y)
		return -0.2 - 1.4 * math.sqrt(math.max(0.02, 1 - (x / 2.2) ^ 2 - ((y - 0.2) / 2.5) ^ 2))
	end
	r:add("head", "ball", V(5, 5.6, 3.6), CF(0, 0.3, 0.5), black, M.Fabric)
	r:add("head", "ball", V(4.4, 5, 2.8), CF(0, 0.2, -0.2), bone, M.Plaster)
	for i = 0, 6 do
		r:add("head", "box", V(0.07, 0.42, 0.1), CF(-0.4 + (i % 3) * 0.16, 2 - i * 0.3, surf(-0.3, 2 - i * 0.3)) * A((2 - i * 0.3) * 0.25, 0, i % 2 == 0 and 0.6 or -0.7), black, M.SmoothPlastic)
	end
	for i, e in { { -0.95, 0.75, 1 }, { 0.95, 0.75, 1 }, { -1.3, 1.65, 0.5 }, { 1.3, 1.65, 0.5 }, { 0.2, 1.8, 0.45 } } do
		local k = e[3]
		local z = surf(e[1], e[2]) + 0.1
		r:add("head", "ball", V(1.25 * k, 1.35 * k, 0.5), CF(e[1], e[2], z), rgb(5, 4, 6), M.SmoothPlastic)
		r:bone("e" .. i, "head", CF(e[1], e[2], z - 0.28))
		r:add("e" .. i, "ball", V(0.36 * k, 0.36 * k, 0.16), CF(), rgb(255, 236, 200), M.Neon)
	end
	r:bone("jaw", "head", CF(0, -0.9, -0.3))
	r:add("jaw", "ball", V(2.9, 2.5, 1.5), CF(0, -0.75, -0.62), rgb(5, 3, 5), M.SmoothPlastic)
	r:add("jaw", "ball", V(3.2, 1.1, 2), CF(0, -1.95, -0.3), bone, M.Plaster)
	for i = -4, 4 do -- молочные зубы
		local z = -1.42 + i * i * 0.045
		r:add("jaw", "ball", V(0.27, 0.62, 0.24), CF(i * 0.29, -1.45 + i * i * 0.022, z), rgb(214, 200, 164), M.SmoothPlastic)
		r:add("head", "ball", V(0.27, 0.56, 0.24), CF(i * 0.29, -0.78 - i * i * 0.012, z - 0.12), rgb(214, 200, 164), M.SmoothPlastic)
	end
	local arms = {}
	for i = 0, 2 do -- шесть рук
		for _, s in { -1, 1 } do
			local n = "a" .. i .. (s < 0 and "L" or "R")
			table.insert(arms, { n, s, i })
			r:limb(n, "c" .. (i * 2), CF(s * (2.3 - i * 0.2), 0.4, -0.4), 4.2, 4.6, 1.05 - i * 0.12, i == 0 and grey or black, M.Fabric, 5, 1.9)
		end
	end
	r.anim = function(self, t, st, speed)
		local p = self.phase * 0.34 + t * 0.4
		local atk = st == "attack"
		self:set("c0", CF(sin(p) * 0.4, math.abs(cos(p)) * 0.5 - 0.3, 0) * A(0, sin(p) * 0.08, sin(p) * 0.07))
		for i = 1, 5 do
			self:set("c" .. i, A(sin(p * 2 - i * 0.7) * 0.07, sin(p - i * 0.8) * 0.17, 0))
		end
		self:set("neck", A(0.1 + sin(p * 2) * 0.08, sin(p) * 0.15, 0))
		self:set("head", A((atk and 0.15 or -0.02), n1(self, t * 1.4, 1) * 0.5, n1(self, t * 1.8, 2) * 0.7 + (atk and sin(t * 26) * 0.12 or 0)))
		self:set("jaw", A(atk and -0.42 or (-0.14 - math.abs(sin(t * 2.3)) * 0.2), 0, 0))
		for i = 1, 5 do
			self:set("e" .. i, CF(n1(self, t * 3, i) * 0.25, n1(self, t * 2.6, i + 9) * 0.25, 0))
		end
		for _, a in arms do
			local ph = p * 2 + a[3] * 2.1 + (a[2] > 0 and pi or 0)
			local lift = math.max(0, cos(ph))
			if atk and a[3] == 0 then
				self:set(a[1] .. "1", A(1.75 + sin(t * 14 + a[2]) * 0.2, 0, a[2] * 0.35))
				self:set(a[1] .. "2", A(0.4, 0, 0))
			else
				self:set(a[1] .. "1", A(sin(ph) * 0.55, 0, a[2] * (1.35 + lift * 0.3)))
				self:set(a[1] .. "2", A(sin(ph) * 0.15, 0, -a[2] * (1.2 + lift * 0.35)))
				self:set(a[1] .. "3", A(0.9 - lift * 0.5, 0, -a[2] * 0.15))
			end
		end
	end
	return r
end

Rigs.Attack = { Orderly = { 7.4, -2.7 }, Weeper = { 4.9, -2.2 }, Manikin = { 6.7, -2.2 }, Draught = { 5.6, -5.4 }, Zero = { 5.6, -9 } } -- высота и дистанция камеры для скримера
return Rigs
