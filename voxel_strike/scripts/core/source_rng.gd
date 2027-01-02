class_name SourceRng extends RefCounted
## Генератор Парка — Миллера с перемешиванием. По зерну оружия даёт всегда один и тот же рисунок отдачи.
var _d := 0
var _y := 0
var _v := PackedInt64Array()

func _init(rng_seed: int) -> void:
	_d = maxi(1, absi(rng_seed))
	_v.resize(32)
	for j in range(39, -1, -1):
		_step()
		if j < 32: _v[j] = _d
	_y = _v[0]

func _step() -> void:
	var k := _d / 127773
	_d = 16807 * (_d - k * 127773) - 2836 * k
	if _d < 0: _d += 2147483647

func between(a: float, b: float) -> float:
	_step()
	var j := _y / 67108864
	_y = _v[j]
	_v[j] = _d
	return minf(_y / 2147483647.0, 1.0 - 1.2e-7) * (b - a) + a
