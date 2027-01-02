class_name Breakwater
## Планировка «Волнорез». x: запад→восток, z: север (море) → юг. Единица — блок.
const W := 64
const D := 48
const SPAWNS := [[Vector3(6.5, 0, 24.5), -PI / 2], [Vector3(57.5, 0, 24.5), PI / 2]]   ## атака, защита
const FINAL_SPAWNS := [[Vector3(6.5, 0, 24.5), -PI / 2], [Vector3(55.4, 0, 24.5), PI / 2]]
const BEACON_R := 3.0
const TERMINALS := {"A": Vector3(46.0, 0, 7.0), "B": Vector3(47.0, 0, 41.0)}
const BEACON := Vector3(32.0, 0, 20.3)
const ZONE_R := 2.4
## Площадки «Ширмы»: позиция и ось, вдоль которой стоит стена.
const SCREENS := [[Vector3(31.5, 0, 14.0), 0], [Vector3(41.0, 0, 27.5), 1], [Vector3(37.5, 0, 9.0), 1], [Vector3(47.5, 0, 31.5), 0], [Vector3(20.0, 0, 20.5), 1], [Vector3(41.0, 0, 41.0), 1]]
## Точки интереса для ботов: подходы и удержание.
const HOLD_A := [Vector3(52, 0, 10.5), Vector3(47.5, 0, 14.5), Vector3(41, 0, 10.8), Vector3(56.5, 0, 9)]
const HOLD_B := [Vector3(52, 0, 36), Vector3(47.5, 0, 33), Vector3(42.5, 0, 43), Vector3(56.5, 0, 35)]
const HOLD_MID := [Vector3(37.5, 0, 28), Vector3(38, 0, 20.5), Vector3(26, 0, 21)]
const ROUTES := {
	"A": [[Vector3(5.5, 0, 14), Vector3(16, 0, 10), Vector3(33, 0, 10)], [Vector3(18, 0, 20.5), Vector3(28, 0, 19.5), Vector3(31.5, 0, 15), Vector3(36, 0, 9)], [Vector3(18, 0, 20.5), Vector3(28, 0, 28.5), Vector3(41, 0, 27.5), Vector3(47.5, 0, 20)]],
	"B": [[Vector3(6, 0, 33), Vector3(16, 0, 41), Vector3(33, -2, 42)], [Vector3(6, 0, 33), Vector3(20, 0, 37), Vector3(33, 0, 36.5)], [Vector3(18, 0, 20.5), Vector3(28, 0, 28.5), Vector3(41, 0, 27.5), Vector3(47.5, 0, 31)]]}

static func carve(m: VoxelMap, x0: int, z0: int, x1: int, z1: int, floor_mat: int, y := 0) -> void:
	m.fill(Vector3i(x0, y, z0), Vector3i(x1, 9, z1), 0)
	m.fill(Vector3i(x0, y - 1, z0), Vector3i(x1, y - 1, z1), floor_mat)

static func create() -> VoxelMap:
	var m := VoxelMap.new()
	m.init_grid(Vector3i(0, -4, 0), Vector3i(W, 15, D))
	m.fill(Vector3i(0, -4, 0), Vector3i(63, -1, 47), Mats.CONCRETE)
	m.fill(Vector3i(0, 0, 3), Vector3i(63, 4, 47), Mats.PLASTER)
	m.paint(Vector3i(0, 0, 3), Vector3i(63, 0, 47), Mats.SANDSTONE)
	# дома разной высоты под черепицей
	for b: Array in [[12, 13, 29, 18, 6], [34, 13, 45, 17, 5], [50, 13, 55, 25, 7], [12, 23, 23, 34, 6], [9, 26, 23, 34, 5], [25, 31, 32, 35, 6], [37, 30, 46, 33, 5], [50, 27, 55, 32, 6], [41, 18, 45, 25, 6], [0, 12, 3, 47, 6], [60, 12, 63, 47, 6]]:
		m.fill(Vector3i(b[0], 5, b[1]), Vector3i(b[2], b[4], b[3]), Mats.PLASTER)
		m.fill(Vector3i(b[0], b[4] + 1, b[1]), Vector3i(b[2], b[4] + 1, b[3]), Mats.ROOF)
		for i in 2: m.detail(Vector3(b[0] + 0.8 + i * 0.9, b[4] + 2 + i * 0.5, b[1] + 0.8 + i * 0.9), Vector3(b[2] - b[0] - 0.6 - i * 1.8, 0.5, b[3] - b[1] - 0.6 - i * 1.8), Mats.ROOF) if b[2] - b[0] > 3 else null
	m.fill(Vector3i(0, 5, 46), Vector3i(63, 5, 47), Mats.ROOF)
	# проходы
	carve(m, 2, 4, 61, 11, Mats.PAVING)                 # набережная
	carve(m, 2, 18, 11, 31, Mats.PAVING)                # база запад
	carve(m, 52, 18, 61, 31, Mats.PAVING)               # база восток
	carve(m, 4, 12, 7, 17, Mats.PAVING)
	carve(m, 56, 12, 59, 17, Mats.PAVING)
	carve(m, 12, 19, 23, 22, Mats.PAVING)               # западный коридор
	carve(m, 24, 18, 40, 30, Mats.CONCRETE)             # двор с башней
	carve(m, 41, 26, 51, 29, Mats.PAVING)               # восточный коридор
	carve(m, 30, 12, 33, 17, Mats.PAVING)               # двор — набережная
	carve(m, 46, 12, 49, 25, Mats.PAVING)               # коридор — терминал А
	carve(m, 46, 30, 49, 34, Mats.PAVING)               # коридор — терминал Б
	carve(m, 4, 32, 8, 35, Mats.PAVING)
	carve(m, 4, 35, 25, 45, Mats.PAVING)                # рыбный рынок
	carve(m, 26, 36, 39, 45, Mats.MOSS, -2)        # сухой канал
	m.fill(Vector3i(26, -2, 36), Vector3i(39, -1, 37), Mats.MOSS)   # северный мостик
	m.paint(Vector3i(26, -1, 36), Vector3i(39, -1, 37), Mats.PAVING)
	carve(m, 33, 31, 36, 35, Mats.PAVING)               # двор — канал
	carve(m, 40, 35, 54, 45, Mats.CONCRETE)             # мастерская
	carve(m, 55, 33, 59, 37, Mats.PAVING)
	carve(m, 56, 32, 59, 33, Mats.PAVING)
	# ступени канала, четыре по полблока
	for i in 4:
		m.detail(Vector3(26 + i, -2, 38), Vector3(1, 1.5 - i * 0.5, 8), Mats.MOSS, true) if i < 3 else null
		m.detail(Vector3(39 - i, -2, 38), Vector3(1, 1.5 - i * 0.5, 8), Mats.MOSS, true) if i < 3 else null
	# знаки кварталов
	m.paint(Vector3i(42, -1, 4), Vector3i(50, -1, 10), Mats.TILE_STEP)
	m.paint(Vector3i(41, 0, 12), Vector3i(56, 2, 12), Mats.TILE_STEP)
	m.paint(Vector3i(45, 0, 13), Vector3i(50, 1, 17), Mats.TILE_STEP)
	m.paint(Vector3i(43, -1, 37), Vector3i(51, -1, 44), Mats.TILE_RING)
	m.paint(Vector3i(40, 0, 34), Vector3i(55, 2, 34), Mats.TILE_RING)
	m.paint(Vector3i(40, 0, 46), Vector3i(55, 2, 46), Mats.TILE_RING)
	# граница у моря: парапет
	m.fill(Vector3i(0, 0, 3), Vector3i(63, 0, 3), Mats.CONCRETE)
	m.fill(Vector3i(0, 1, 3), Vector3i(63, 9, 3), 0)
	m.fill(Vector3i(0, -4, 0), Vector3i(63, 9, 2), 0)
	m.fill(Vector3i(0, 0, 3), Vector3i(1, 5, 11), Mats.PLASTER)
	m.fill(Vector3i(62, 0, 3), Vector3i(63, 5, 11), Mats.PLASTER)
	_cover(m)
	_decor(m)
	return m

static func crate(m: VoxelMap, x: float, z: float, w := 1.0, h := 1.0, d := 1.0, mat := Mats.CRATE) -> void:
	m.detail(Vector3(x, 0, z), Vector3(w, h, d), mat, true)

static func _cover(m: VoxelMap) -> void:
	# набережная: контейнеры ломают прямую линию
	m.fill(Vector3i(14, 0, 8), Vector3i(18, 1, 9), Mats.METAL)
	m.fill(Vector3i(23, 0, 4), Vector3i(25, 1, 6), Mats.CORRUGATED)
	m.fill(Vector3i(36, 0, 6), Vector3i(37, 1, 7), Mats.DARK)
	m.fill(Vector3i(53, 0, 8), Vector3i(54, 1, 11), Mats.METAL)
	crate(m, 19, 9); crate(m, 9, 5, 1.5, 1.0, 1.5); crate(m, 33, 10, 1, 1.25, 1)
	crate(m, 42, 9.5, 1.5, 1.25, 1); crate(m, 50, 4.5, 1, 1.25, 2); crate(m, 44, 4.2, 1, 1, 1)
	# двор: водонапорная башня и маяк
	m.fill(Vector3i(31, 0, 23), Vector3i(34, 2, 26), Mats.SANDSTONE)
	m.fill(Vector3i(31, 3, 23), Vector3i(34, 6, 26), Mats.CORRUGATED)
	m.fill(Vector3i(30, 7, 22), Vector3i(35, 7, 27), Mats.ROOF)
	m.fill(Vector3i(31, 8, 23), Vector3i(34, 8, 26), Mats.ROOF)
	crate(m, 26, 25, 2, 1.25, 1); crate(m, 38, 22, 1, 1.25, 2); crate(m, 28, 29, 1, 1, 1); crate(m, 25, 18.2, 1.5, 1, 1)
	crate(m, 36, 18.5, 1, 1.25, 1); crate(m, 17, 19, 1, 1.25, 1); crate(m, 44, 28.9, 1.2, 1.25, 1)
	# рынок: прилавки
	for p: Array in [[11, 37], [16, 42], [21, 37.5], [11, 42.5]]:
		crate(m, p[0], p[1], 3, 1, 1)
	m.fill(Vector3i(24, 0, 41), Vector3i(24, 1, 43), Mats.SANDSTONE)
	# канал
	m.detail(Vector3(32, -2, 40), Vector3(1.5, 1.25, 1.5), Mats.CRATE, true)
	m.detail(Vector3(34.5, -2, 43.5), Vector3(1, 2, 2.4), Mats.DARK, true)
	# мастерская
	m.fill(Vector3i(43, 0, 38), Vector3i(44, 1, 38), Mats.COPPER)
	m.fill(Vector3i(50, 0, 42), Vector3i(51, 1, 43), Mats.COPPER)
	crate(m, 50, 38.5, 1.5, 1.25, 1); crate(m, 44, 43.5, 1.5, 1.25, 1); crate(m, 53.2, 40, 1, 1, 1.5); crate(m, 57, 29.8, 2, 1.25, 1); crate(m, 5, 29.8, 2, 1.25, 1)
	# терминалы
	for k: String in TERMINALS:
		var p: Vector3 = TERMINALS[k]
		m.detail(p + Vector3(-0.5, 0, -0.35), Vector3(1, 1.0, 0.7), Mats.DARK, true)
		m.detail(p + Vector3(-0.42, 1.0, -0.3), Vector3(0.84, 0.5, 0.2), Mats.DARK, true)
		m.detail(p + Vector3(-0.56, 0, -0.41), Vector3(1.12, 0.12, 0.82), Mats.METAL if k == "A" else Mats.COPPER)

static func _decor(m: VoxelMap) -> void:
	# тенты рынка
	for p: Array in [[10, 36], [15, 41], [20, 36.5], [10, 41.5]]:
		var x: float = p[0]
		var z: float = p[1]
		for c: Array in [[0, 0], [4.9, 0], [0, 2.9], [4.9, 2.9]]: m.detail(Vector3(x + c[0], 0, z + c[1]), Vector3(0.12, 2.9, 0.12), Mats.PLANKS)
		m.detail(Vector3(x - 0.3, 2.9, z - 0.3), Vector3(5.6, 0.12, 3.6), Mats.CLOTH)
		m.detail(Vector3(x - 0.3, 2.6, z + 3.24), Vector3(5.6, 0.3, 0.06), Mats.CLOTH)
	# трубы мастерской
	for z: float in [36.0, 40.5, 44.6]: m.detail(Vector3(40, 3.6, z), Vector3(15, 0.3, 0.3), Mats.COPPER)
	for x: float in [41.0, 48.0, 53.6]: m.detail(Vector3(x, 0, 45.6), Vector3(0.35, 4.6, 0.35), Mats.COPPER)
	# ставни на фасадах
	for w: Array in [[13, 12, 0], [20, 12, 0], [26, 12, 0], [36, 12, 0], [40, 12, 0]]:
		m.detail(Vector3(w[0], 2.2, 11.9 - 0.02), Vector3(0.7, 1.4, 0.12), Mats.SHUTTER)
		m.detail(Vector3(w[0] + 1.6, 2.2, 11.88), Vector3(0.7, 1.4, 0.12), Mats.SHUTTER)
		m.detail(Vector3(w[0] + 0.7, 2.2, 11.95), Vector3(0.9, 1.4, 0.06), Mats.DARK)
		m.detail(Vector3(w[0] - 0.1, 2.05, 11.8), Vector3(2.5, 0.14, 0.2), Mats.SANDSTONE)
	for z: float in [20.0, 27.0]:
		m.detail(Vector3(2.0, 2.2, z), Vector3(0.1, 1.4, 1.8), Mats.SHUTTER)
		m.detail(Vector3(61.9, 2.2, z), Vector3(0.1, 1.4, 1.8), Mats.SHUTTER)
	for w: Array in [[26, 30.88], [38, 30.88]]: m.detail(Vector3(w[0], 2.0, w[1]), Vector3(1.6, 1.4, 0.12), Mats.SHUTTER)
	# подвесной кран над набережной
	m.fill(Vector3i(28, 0, 4), Vector3i(29, 3, 5), Mats.DARK)
	m.detail(Vector3(27.6, 4, 3.6), Vector3(2.8, 0.4, 2.8), Mats.AMBER)
	for i in 4:                                            # башня сужается кверху
		var k := 0.25 * i
		for c: Array in [[0, 0], [1, 0], [0, 1], [1, 1]]: m.detail(Vector3(27.7 + k + c[0] * (2.2 - k * 2), 4.4 + i * 1.3, 3.7 + k + c[1] * (2.2 - k * 2)), Vector3(0.4, 1.3, 0.4), Mats.AMBER)
		m.detail(Vector3(27.7 + k, 5.5 + i * 1.3, 3.7 + k), Vector3(2.6 - k * 2, 0.22, 2.6 - k * 2), Mats.AMBER)
	m.detail(Vector3(27.5, 9.6, 3.5), Vector3(3.0, 0.3, 3.0), Mats.DARK)
	m.detail(Vector3(27.9, 9.9, 3.9), Vector3(2.0, 1.9, 2.0), Mats.AMBER)
	m.detail(Vector3(29.85, 10.5, 4.15), Vector3(0.1, 0.9, 1.5), Mats.DARK)
	m.detail(Vector3(25.3, 10.4, 4.0), Vector3(2.6, 1.2, 1.6), Mats.DARK)
	for i in 9:                                            # стрела поднимается к концу
		m.detail(Vector3(29.9 + i * 1.1, 11.0 + i * 0.35, 4.3), Vector3(1.2, 0.5, 1.1), Mats.AMBER)
		if i < 8: m.detail(Vector3(29.9 + i * 1.1, 11.9 + i * 0.35, 4.7), Vector3(1.2, 0.2, 0.3), Mats.AMBER)
		if i % 2 == 0: m.detail(Vector3(30.3 + i * 1.1, 11.4 + i * 0.35, 4.7), Vector3(0.25, 0.6, 0.3), Mats.AMBER)
	m.detail(Vector3(38.9, 9.4, 4.8), Vector3(0.1, 4.5, 0.1), Mats.ROPE)
	m.detail(Vector3(38.3, 8.0, 4.2), Vector3(1.4, 1.4, 1.4), Mats.CRATE)
	m.detail(Vector3(38.2, 9.4, 4.75), Vector3(1.6, 0.12, 0.2), Mats.DARK)
	# кнехты и канаты
	for x: float in [8.0, 20.0, 34.0, 48.0, 58.0]:
		m.detail(Vector3(x, 1, 3.3), Vector3(0.4, 0.5, 0.4), Mats.DARK)
	m.detail(Vector3(8.4, 1.15, 3.42), Vector3(11.6, 0.1, 0.1), Mats.ROPE)
	m.detail(Vector3(48.4, 1.15, 3.42), Vector3(9.6, 0.1, 0.1), Mats.ROPE)
	# светлый верх мастерской и балка над коридором
	m.detail(Vector3(46, 3.6, 24), Vector3(4, 0.4, 0.6), Mats.PLANKS)
	m.detail(Vector3(12, 3.6, 19), Vector3(0.6, 0.4, 4), Mats.PLANKS)
	_far(m)

## Город на другом берегу: дома уступами под черепицей. Только вид, без столкновений.
static func _far(m: VoxelMap) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for row in 3:
		var base := -3.0 + row * 4.0
		m.detail(Vector3(-50, -4, -66 - row * 11), Vector3(164, base + 4.0, 12), Mats.MOSS if row == 0 else Mats.SANDSTONE)
		var x := -48.0 + row * 3.0
		while x < 108.0:
			var w := r.randf_range(5.0, 9.0)
			var h := r.randf_range(4.0, 8.0) + row * 1.5
			var z := -61.0 - row * 11 - r.randf_range(0.0, 4.0)
			m.detail(Vector3(x, base, z), Vector3(w, h, 5), Mats.PLASTER if r.randf() < 0.7 else Mats.SANDSTONE)
			m.detail(Vector3(x - 0.3, base + h, z - 0.3), Vector3(w + 0.6, 0.5, 5.6), Mats.ROOF)
			m.detail(Vector3(x + 0.7, base + h + 0.5, z + 0.7), Vector3(w - 1.4, 0.5, 3.6), Mats.ROOF)
			for i in int(w / 2.2): m.detail(Vector3(x + 0.8 + i * 2.1, base + h - 2.4, z + 4.9), Vector3(0.9, 1.3, 0.15), Mats.DARK)
			x += w + r.randf_range(0.4, 2.0)
	# дома за западной и восточной границей
	for side in 2:
		for i in 14:
			var w := r.randf_range(5.0, 8.0)
			var h := r.randf_range(7.0, 13.0)
			var q := Vector3((-16.0 - (i % 3) * 9.0) if side == 0 else (70.0 + (i % 3) * 9.0), -3, -22.0 + i * 4.6)
			m.detail(q, Vector3(7, h, w), Mats.PLASTER if i % 3 else Mats.SANDSTONE)
			m.detail(q + Vector3(-0.3, h, -0.3), Vector3(7.6, 0.5, w + 0.6), Mats.ROOF)
			m.detail(q + Vector3(0.8, h + 0.5, 0.7), Vector3(5.4, 0.5, w - 1.4), Mats.ROOF)
			for k in 2: m.detail(q + Vector3(6.95 if side == 0 else -0.1, h - 2.6, 1.0 + k * 2.2), Vector3(0.15, 1.4, 0.9), Mats.DARK)
