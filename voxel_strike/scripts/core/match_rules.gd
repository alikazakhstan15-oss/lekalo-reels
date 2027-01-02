class_name MatchRules extends RefCounted
## Правила «Перехвата»: фазы, экономика, итоги. Без сцены, чтобы позже перенести на сервер.
signal phase_changed(phase: int)
signal round_ended(team: int, reason: String)
signal match_ended(team: int)
enum Phase {BUY, ACTIVE, UPLINK, ROUND_END, OVER}
const BUY_TIME := 12.0
const ACTIVE_TIME := 75.0
const UPLINK_TIME := 24.0
const FINAL_TIME := 60.0
const END_TIME := 5.0
const PLANT_TIME := 2.5
const DEFUSE_TIME := 4.0
const HOLD_TIME := 8.0
enum Mode {SHORT, LONG, SKIRMISH}      ## короткий, длинный, стычка с возрождением
const SKIRMISH_TIME := 300.0
const SKIRMISH_KILLS := 50
const START_MONEY := 1600
const FINAL_MONEY := 3000
const MAX_MONEY := 6000
const LONG_MONEY := 12000
const WIN_MONEY := 1700
const LOSS_BASE := 1100
const LOSS_STEP := 200
const LOSS_MAX := 1500

var mode := Mode.SHORT
var wins := 4                    ## раундов до победы
var half := 3                    ## после какого раунда смена ролей
var phase := Phase.BUY
var timer := BUY_TIME
var round_no := 1
var score: Array[int] = [0, 0]
var attackers := 0               ## индекс атакующей команды
var loss_streak: Array[int] = [0, 0]
var history: Array[Dictionary] = []
var final_round := false
var hold_time: Array[float] = [0.0, 0.0]   ## непрерывное удержание маяка
var hold_total: Array[float] = [0.0, 0.0]
var winner := -2                 ## -1 ничья

func setup(m: Mode) -> void:
	mode = m
	if m == Mode.LONG:
		wins = 13
		half = 12
	elif m == Mode.SKIRMISH:
		attackers = -1           # сторон нет
		timer = 5.0

func defenders() -> int: return 1 - attackers

func award(team: int) -> int:
	if final_round: return 0
	if history.back().team == team: return WIN_MONEY
	return mini(LOSS_BASE + LOSS_STEP * maxi(0, loss_streak[team] - 1), LOSS_MAX)

## alive — число живых по командам; holder — команда в зоне маяка без соперника либо -1.
func step(dt: float, alive: Array[int], holder := -1) -> void:
	if phase == Phase.OVER: return
	timer = maxf(0.0, timer - dt)
	match phase:
		Phase.BUY:
			if timer <= 0.0:
				timer = SKIRMISH_TIME if mode == Mode.SKIRMISH else (FINAL_TIME if final_round else ACTIVE_TIME)
				_set_phase(Phase.ACTIVE)
		Phase.ACTIVE:
			if mode == Mode.SKIRMISH:
				if timer <= 0.0 or score.max() >= SKIRMISH_KILLS: _finish()
			elif final_round: _step_final(dt, alive, holder)
			elif alive[attackers] <= 0: end_round(defenders(), "Атака выбыла")
			elif alive[defenders()] <= 0: end_round(attackers, "Защита выбыла")
			elif timer <= 0.0: end_round(defenders(), "Время вышло")
		Phase.UPLINK:
			if timer <= 0.0: end_round(attackers, "Передача завершена")
			elif alive[defenders()] <= 0: end_round(attackers, "Защита выбыла")
		Phase.ROUND_END:
			if timer <= 0.0: _next_round()

func _step_final(dt: float, alive: Array[int], holder: int) -> void:
	for t in 2:
		if t == holder:
			hold_time[t] += dt
			hold_total[t] += dt
		else: hold_time[t] = 0.0
	if alive[0] <= 0 and alive[1] <= 0: end_round(_by_control(), "Контроль маяка")
	elif alive[0] <= 0: end_round(1, "Соперник выбыл")
	elif alive[1] <= 0: end_round(0, "Соперник выбыл")
	elif holder >= 0 and hold_time[holder] >= HOLD_TIME: end_round(holder, "Маяк удержан")
	elif timer <= 0.0: end_round(_by_control(), "Контроль маяка")

func _by_control() -> int:
	if absf(hold_total[0] - hold_total[1]) < 0.0001: return -1
	return 0 if hold_total[0] > hold_total[1] else 1

func activate_uplink() -> bool:
	if phase != Phase.ACTIVE or final_round or timer <= 0.0: return false
	timer = UPLINK_TIME
	_set_phase(Phase.UPLINK)
	return true

## Истекающий таймер приоритетнее: при нуле отключение не засчитывается.
func disable_uplink() -> bool:
	if phase != Phase.UPLINK or timer <= 0.0: return false
	end_round(defenders(), "Передача прервана")
	return true

func end_round(team: int, reason: String) -> void:
	if phase != Phase.ACTIVE and phase != Phase.UPLINK: return
	if team >= 0:
		score[team] += 1
		loss_streak[team] = 0
		loss_streak[1 - team] += 1
	history.append({"team": team, "reason": reason, "round": round_no})
	timer = END_TIME
	_set_phase(Phase.ROUND_END)
	round_ended.emit(team, reason)

func _finish() -> void:
	winner = -1 if score[0] == score[1] else (0 if score[0] > score[1] else 1)
	_set_phase(Phase.OVER)
	match_ended.emit(winner)

func _next_round() -> void:
	if final_round or score.max() >= wins:
		_finish()
		return
	round_no += 1
	if round_no == half + 1:
		attackers = 1 - attackers
		loss_streak = [0, 0]
	final_round = score[0] == wins - 1 and score[1] == wins - 1
	hold_time = [0.0, 0.0]
	hold_total = [0.0, 0.0]
	timer = BUY_TIME
	_set_phase(Phase.BUY)

func is_reset_round() -> bool:
	return round_no == 1 or round_no == half + 1 or final_round

func _set_phase(p: Phase) -> void:
	phase = p
	phase_changed.emit(p)
