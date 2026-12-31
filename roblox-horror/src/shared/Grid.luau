-- Сетка проходимости комнаты и поиск пути (BFS). Чистая логика, тестируется отдельно.
local Grid = {}
Grid.__index = Grid
Grid.Cell = 3

-- комната: x от -W/2 до W/2, z от 0 до -L; blocks = { {x, z, halfX, halfZ} }
function Grid.new(W, L, blocks, margin)
	local self = setmetatable({}, Grid)
	self.nx = math.floor((W - 2) / Grid.Cell)
	self.nz = math.floor((L - 2) / Grid.Cell)
	self.ox = -(self.nx * Grid.Cell) / 2
	self.oz = -(L - self.nz * Grid.Cell) / 2
	self.free = {}
	margin = margin or 0.9
	for ix = 1, self.nx do
		for iz = 1, self.nz do
			local x, z = self:pos(ix, iz)
			local ok = true
			for _, b in blocks do
				if math.abs(x - b[1]) < b[3] + margin and math.abs(z - b[2]) < b[4] + margin then
					ok = false
					break
				end
			end
			self.free[(ix - 1) * self.nz + iz] = ok
		end
	end
	return self
end

function Grid:pos(ix, iz)
	return self.ox + (ix - 0.5) * Grid.Cell, self.oz - (iz - 0.5) * Grid.Cell
end

function Grid:cell(x, z)
	local ix = math.clamp(math.floor((x - self.ox) / Grid.Cell) + 1, 1, self.nx)
	local iz = math.clamp(math.floor((self.oz - z) / Grid.Cell) + 1, 1, self.nz)
	return ix, iz
end

function Grid:isFree(ix, iz)
	return ix >= 1 and iz >= 1 and ix <= self.nx and iz <= self.nz and self.free[(ix - 1) * self.nz + iz] == true
end

function Grid:nearestFree(x, z)
	local ix, iz = self:cell(x, z)
	local best, bd = nil, math.huge
	for r = 0, math.max(self.nx, self.nz) do
		for dx = -r, r do
			for dz = -r, r do
				if math.max(math.abs(dx), math.abs(dz)) == r and self:isFree(ix + dx, iz + dz) then
					local px, pz = self:pos(ix + dx, iz + dz)
					local d = (px - x) ^ 2 + (pz - z) ^ 2
					if d < bd then
						best, bd = { ix + dx, iz + dz }, d
					end
				end
			end
		end
		if best then
			return best[1], best[2]
		end
	end
	return ix, iz
end

function Grid:path(x0, z0, x1, z1)
	local ax, az = self:nearestFree(x0, z0)
	local bx, bz = self:nearestFree(x1, z1)
	local nz = self.nz
	local function id(a, b)
		return (a - 1) * nz + b
	end
	local goal, start = id(bx, bz), id(ax, az)
	local from = { [start] = 0 }
	local queue, head = { { ax, az } }, 1
	while head <= #queue and not from[goal] do
		local c = queue[head]
		head += 1
		for dx = -1, 1 do
			for dz = -1, 1 do
				if dx ~= 0 or dz ~= 0 then
					local nx2, nz2 = c[1] + dx, c[2] + dz
					if self:isFree(nx2, nz2) and not from[id(nx2, nz2)]
						and (dx == 0 or dz == 0 or (self:isFree(c[1] + dx, c[2]) and self:isFree(c[1], c[2] + dz))) then
						from[id(nx2, nz2)] = id(c[1], c[2])
						table.insert(queue, { nx2, nz2 })
					end
				end
			end
		end
	end
	if not from[goal] then
		return nil
	end
	local out, cur = {}, goal
	while cur ~= 0 do
		local iz = (cur - 1) % nz + 1
		local ix = (cur - iz) / nz + 1
		local x, z = self:pos(ix, iz)
		table.insert(out, 1, { x, z })
		cur = from[cur]
	end
	return out
end

function Grid:randomFree(rng, minDepth)
	for _ = 1, 200 do
		local ix, iz = rng:NextInteger(1, self.nx), rng:NextInteger(1, self.nz)
		if self:isFree(ix, iz) then
			local x, z = self:pos(ix, iz)
			if -z >= (minDepth or 0) then
				return x, z
			end
		end
	end
	return self:pos(self:nearestFree(0, -(minDepth or 0)))
end

return Grid
