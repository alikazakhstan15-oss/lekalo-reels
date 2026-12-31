-- Все настройки баланса в одном месте
return {
	TotalRooms = 36,
	SafeRooms = { [12] = true, [24] = true },
	HallRooms = { [11] = 3, [23] = 5 }, -- комната -> сколько предохранителей найти
	ChaseFirst = 31,
	ChaseLast = 35,
	KeepBehind = 5,
	GenerateAhead = 2,

	WalkSpeed = 11,
	SprintSpeed = 19,
	CrouchSpeed = 6,
	ChaseSpeed = 21,
	Stamina = 6, -- секунд бега
	StaminaRegen = 0.7,

	BatteryDrain = 0.55, -- % в секунду
	BatteryPickup = 45,
	Candles = 5, -- базовые жизни команды
	CandlesPerPlayer = 2,
	RespawnTime = 6,
	MaxHide = 18,

	DraughtSpeed = 78,
	DraughtFirstRoom = 5,
	OrderlyWalk = 5.5, -- медленнее, чем крадётся игрок
	OrderlyRun = 15.5,
	ManikinSpeed = 13,
	ZeroSpeed = 17.5,

	StoreName = "DontWakeHim_v1",
}
