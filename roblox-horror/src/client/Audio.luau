-- Звук. Все эффекты лежат в трёх больших файлах; SoundMap знает, где какой кусок.
-- Пока файлы не загружены в Roblox, играют запасные встроенные звуки.
local SoundService = game:GetService("SoundService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ids = require(Shared.AssetIds)
local Map = require(Shared.SoundMap)
local Audio = {}

local WIND, STEP, PING, BASS, SNAP, CLICK, SWISH, HIT, SWITCH = "rbxasset://sounds/action_falling.mp3", "rbxasset://sounds/action_footsteps_plastic.mp3", "rbxasset://sounds/electronicpingshort.wav",
	"rbxasset://sounds/bass.wav", "rbxasset://sounds/snap.mp3", "rbxasset://sounds/clickfast.wav", "rbxasset://sounds/swordlunge.wav", "rbxasset://sounds/hit.wav", "rbxasset://sounds/switch.wav"
local Fallback = { -- имя = { звук, скорость }
	step1 = { STEP, 0.8 }, step2 = { STEP, 0.7 }, step3 = { STEP, 0.75 }, step4 = { STEP, 0.65 }, heavy = { BASS, 0.5 }, door = { SWISH, 0.3 }, doorMetal = { SWISH, 0.2 }, slam = { BASS, 0.7 },
	drawer = { SWITCH, 0.5 }, click = { CLICK, 1 }, key = { PING, 1.6 }, locked = { SNAP, 0.5 }, closet = { SWITCH, 0.35 }, fuse = { SWITCH, 0.7 }, alarm = { PING, 0.4 }, paper = { SNAP, 1.6 },
	howl = { WIND, 0.45 }, scareDraught = { WIND, 1.6 }, scareOrderly = { BASS, 0.35 }, scareWeeper = { PING, 0.25 }, scareManikin = { SNAP, 0.2 }, scareZero = { BASS, 0.22 }, creak = { SNAP, 0.4 },
	heart = { BASS, 0.9 }, radio = { SWITCH, 0.25 }, sting = { BASS, 0.3 }, amb_1 = { SNAP, 0.15 }, amb_2 = { BASS, 0.25 }, amb_3 = { SWISH, 0.15 }, whisper = { WIND, 1.2 }, hurt = { HIT, 0.5 }, phone = { PING, 1.1 },
	amb1 = { WIND, 0.25 }, amb2 = { WIND, 0.2 }, amb3 = { WIND, 0.14 }, wind = { WIND, 1 }, sob = { WIND, 0.6 }, keys = { STEP, 0.4 }, growl = { WIND, 0.1 }, breath = { WIND, 0.7 }, static = { WIND, 2 }, chase = { WIND, 0.5 }, lullaby = { PING, 0.12 },
}

local function setup(s, name, looped)
	local r = Map[name]
	local id = r and Ids[r[1]]
	if id and id ~= "" then
		s.SoundId = id
		s.PlaybackRegionsEnabled = true
		if looped then
			s.PlaybackRegion = NumberRange.new(r[2], r[3])
			s.LoopRegion = NumberRange.new(r[2], r[3])
		else
			s.PlaybackRegion = NumberRange.new(r[2], r[3])
		end
		return r[3] - r[2]
	end
	local f = Fallback[name] or { CLICK, 1 }
	s.SoundId = f[1]
	s.PlaybackSpeed = f[2]
	return 4
end

-- разовый звук; pos = точка в мире или nil (в голове)
function Audio.play(name, pos, volume, pitch, range)
	local s = Instance.new("Sound")
	s.Name = name
	local len = setup(s, name, false)
	s.Volume = volume or 0.6
	s.PlaybackSpeed *= pitch or 1
	local holder = s
	if pos then
		holder = Instance.new("Part")
		holder.Anchored, holder.CanCollide, holder.CanQuery, holder.Transparency = true, false, false, 1
		holder.Size = Vector3.new(0.2, 0.2, 0.2)
		holder.Position = pos
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 8
		s.RollOffMaxDistance = range or 90
		s.Parent = holder
		holder.Parent = workspace
	else
		s.Parent = SoundService
	end
	s:Play()
	task.delay(len / math.max(s.PlaybackSpeed, 0.1) + 0.3, function()
		holder:Destroy()
	end)
	return s
end

function Audio.loop(name, parent, volume, range)
	local s = Instance.new("Sound")
	s.Name = name
	setup(s, name, true)
	s.Looped = true
	s.Volume = volume or 0
	if parent then
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 10
		s.RollOffMaxDistance = range or 100
	end
	s.Parent = parent or SoundService
	s:Play()
	return s
end

return Audio
