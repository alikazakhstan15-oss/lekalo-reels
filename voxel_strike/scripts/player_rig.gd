class_name PlayerRig extends Node3D
## Камера, руки и перевод ввода в команды персонажа.
const FOV := 73.74                 ## вертикальный угол: 90° по горизонтали для 4:3
const TURN := 96.0                 ## градусов за ширину экрана при чувствительности 1
signal use_changed(on: bool)
signal screen_pressed
signal nade_input(what: String, on: bool)
var fighter: Fighter
var camera := Camera3D.new()
var view := ViewModel.new()
var controls: TouchControls
var crouch_on := false
var walk_on := false
var scope_on := false
var zoom2 := false
var use_held := false
var spectate: Fighter              ## за кем наблюдаем после выбывания
var active := true
var _fire_src: Dictionary = {}
var _keys_used := false
var _wall := 9.0
var _spec_pos := Vector3.ZERO
var _spec_yaw := 0.0

func _ready() -> void:
	camera.near = 0.04
	camera.far = 260.0
	camera.rotation_order = EULER_ORDER_YXZ
	add_child(camera)
	camera.add_child(view)
	camera.make_current()

func bind(f: Fighter) -> void:
	fighter = f
	f.weapon_changed.connect(_on_weapon)
	f.weapon_event.connect(_on_event)
	f.landed.connect(func(s: float) -> void: view.land(s))
	f.fired.connect(func(_s: Dictionary, _h: Dictionary) -> void:
		if f.weapon().data.unzoom_after_shot and not Settings.flag("rezoom"): scope_on = false)
	_on_weapon()

func _on_weapon() -> void:
	if fighter.weapon() == null: return
	view.equip(fighter.weapon().data)
	scope_on = false
	if controls:
		controls.set_hidden("scope", fighter.weapon().data.scope_fov <= 0.0)
		controls.queue_redraw()

func _on_event(e: Dictionary) -> void:
	match e.type:
		"reload_start":
			view.play_reload(e.empty)
			scope_on = false
		"reload_cancel": view.stop_gesture()
		"inspect": view.play_inspect()
		"dry": if Settings.flag("auto_reload"): _event({"type": "reload"})

func _event(e: Dictionary) -> void:
	if fighter and fighter.alive and active: fighter.cmd_events.append(e)

## Смещение пальца в физических пикселях экрана.
func look(rel: Vector2) -> void:
	if fighter == null or not active: return
	var deg := rel / maxf(1.0, get_window().size.x) * Settings.num("sens") * TURN
	turn(Vector2(deg.x, deg.y * Settings.num("sens_v") * (-1.0 if Settings.flag("invert_y") else 1.0)))

func turn(deg: Vector2) -> void:
	if fighter.scope_t > 0.5: deg *= (10.0 if zoom2 else 40.0) / 90.0 * Settings.num("sens_scope")
	fighter.cmd_yaw = wrapf(fighter.cmd_yaw - deg_to_rad(deg.x), -PI, PI)
	fighter.cmd_pitch = clampf(fighter.cmd_pitch - deg_to_rad(deg.y), deg_to_rad(-89), deg_to_rad(89))
	view.look(deg)

func move_input(v: Vector2) -> void:
	if fighter: fighter.cmd_move = v

func action(id: String, on: bool) -> void:
	if not active or fighter == null: return
	match id:
		"fire", "fire_l", "fire_m":
			if on:
				if _fire_src.is_empty(): _event({"type": "press", "aim": fighter.aim()})
				_fire_src[id] = true
			elif _fire_src.erase(id) and _fire_src.is_empty(): _event({"type": "release"})
		"jump": if on: fighter.cmd_jump = true
		"crouch": crouch_on = not crouch_on if Settings.flag("crouch_toggle") and on else (crouch_on if Settings.flag("crouch_toggle") else on)
		"walk": walk_on = not walk_on if Settings.flag("walk_toggle") and on else (walk_on if Settings.flag("walk_toggle") else on)
		"scope": if on and fighter.weapon().data.scope_fov > 0.0:      # выкл. → первая ступень → вторая → выкл.
			if not scope_on:
				scope_on = true
				zoom2 = false
			elif not zoom2: zoom2 = true
			else: scope_on = false
			Sfx.play("dry", -14.0, 1.5)
		"reload": if on: _event({"type": "reload"})
		"inspect": if on: _event({"type": "inspect"})
		"swap": if on and fighter.weapons[1 - fighter.slot]: _event({"type": "switch", "slot": 1 - fighter.slot})
		"slot0", "slot1": if on and int(id.right(1)) != fighter.slot and fighter.weapons[int(id.right(1))]: _event({"type": "switch", "slot": int(id.right(1))})
		"use":
			use_held = on
			use_changed.emit(on)
		"nade": nade_input.emit("throw", on)
		"nade_next": nade_input.emit("next", on)
		"screen": if on: screen_pressed.emit()

## Полный сброс удержаний: магазин, пауза, сворачивание, новый раунд.
func release_all() -> void:
	_fire_src.clear()
	crouch_on = false
	scope_on = false
	use_held = false
	if controls: controls.release_all()
	if fighter: fighter.clear_input()
	use_changed.emit(false)

func set_active(on: bool) -> void:
	release_all()
	active = on
	if controls: controls.visible = on

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: release_all()

func _unhandled_input(e: InputEvent) -> void:      # мышь и клавиатура для проверки на компьютере
	if e.device == InputEvent.DEVICE_ID_EMULATION or not active or DisplayServer.is_touchscreen_available(): return
	if e is InputEventMouseButton:
		if e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif e.button_index == MOUSE_BUTTON_LEFT: action("fire_m", e.pressed)
		elif e.button_index == MOUSE_BUTTON_RIGHT: action("scope", e.pressed)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: look(e.screen_relative * 0.6)
	elif e is InputEventKey and not e.echo:
		match e.keycode:
			KEY_SPACE: action("jump", e.pressed)
			KEY_CTRL: action("crouch", e.pressed)
			KEY_SHIFT: action("walk", e.pressed)
			KEY_R: action("reload", e.pressed)
			KEY_F: action("inspect", e.pressed)
			KEY_Q: action("swap", e.pressed)
			KEY_G: action("nade", e.pressed)
			KEY_H: action("nade_next", e.pressed)
			KEY_E: action("use", e.pressed)
			KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(_dt: float) -> void:
	if fighter == null or not fighter.alive: return
	fighter.cmd_crouch = crouch_on
	fighter.cmd_walk = walk_on
	fighter.cmd_scope = scope_on
	var k := Vector2(int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)), int(Input.is_physical_key_pressed(KEY_W)) - int(Input.is_physical_key_pressed(KEY_S)))
	if active and (k != Vector2.ZERO or _keys_used):
		fighter.cmd_move = k.limit_length(1.0)
		_keys_used = k != Vector2.ZERO
	var from := fighter.eye()
	var d := Ballistics.direction(fighter.aim(), Vector2.ZERO)
	var h := Ballistics.ray(get_world_3d().direct_space_state, from, from + d * 1.2, Ballistics.MASK_WORLD)
	_wall = from.distance_to(h.position) if h else 9.0

func _gyro(dt: float) -> void:
	var mode := Settings.idx("gyro")
	if mode == 0 or not active or (mode == 2 and fighter.scope_t < 0.5): return
	var g := Input.get_gyroscope() - Vector3(Settings.num("gyro_bias_x"), Settings.num("gyro_bias_y"), Settings.num("gyro_bias_z"))
	if g.length() < 0.015: return
	# датчик в осях портретного корпуса: для альбомной ориентации вращение вокруг длинной стороны — взгляд вверх/вниз
	var flip := -1.0 if DisplayServer.screen_get_orientation() == DisplayServer.SCREEN_REVERSE_LANDSCAPE else 1.0
	turn(Vector2(-rad_to_deg(g.x) * flip * Settings.num("gyro_x"), -rad_to_deg(-g.y) * flip * Settings.num("gyro_y")) * dt)

## Поворот камеры по той же формуле, по которой летит пуля: центр экрана и есть точка попадания.
static func look_rotation(aim: Vector2, recoil: Vector2) -> Vector3:
	var d := Ballistics.direction(aim, recoil)
	return Vector3(asin(clampf(d.y, -1.0, 1.0)), atan2(-d.x, -d.z), 0)

func _process(dt: float) -> void:
	if fighter == null: return
	if fighter.alive:
		_gyro(dt)
		var f := Engine.get_physics_interpolation_fraction()
		camera.global_position = fighter.prev_pos.lerp(fighter.global_position, f) + Vector3.UP * (fighter.eye_height() + fighter.step_smooth)
		var w := fighter.weapon()
		var rc := w.camera_offset(f)
		rc.y = minf(rc.y, 89.0 - rad_to_deg(fighter.cmd_pitch))
		camera.rotation = look_rotation(Vector2(fighter.cmd_yaw, fighter.cmd_pitch), rc)
		var z := w.data.scope_fov2 if zoom2 else w.data.scope_fov
		camera.fov = lerpf(FOV, z if z > 0.0 else FOV, fighter.scope_t)
		view.update(dt, fighter.h_speed(), fighter.is_airborne(), _wall, fighter.scope_t)
		_spec_pos = camera.global_position
		_spec_yaw = fighter.cmd_yaw
	else:
		view.visible = false
		camera.fov = FOV
		if spectate and spectate.alive:
			var p := spectate.prev_pos.lerp(spectate.global_position, Engine.get_physics_interpolation_fraction()) + Vector3.UP * (spectate.eye_height() + 0.35)
			_spec_yaw = lerp_angle(_spec_yaw, spectate.cmd_yaw, 1.0 - exp(-dt * 7.0))
			var back := p + Basis(Vector3.UP, _spec_yaw) * Vector3(0.35, 0.15, 2.7)
			var h := Ballistics.ray(get_world_3d().direct_space_state, p, back, Ballistics.MASK_WORLD)
			if h: back = p.lerp(h.position, 0.85)
			_spec_pos = _spec_pos.lerp(back, 1.0 - exp(-dt * 12.0)) if _spec_pos.distance_to(back) < 6.0 else back
			camera.global_position = _spec_pos
			camera.rotation = Vector3(-0.1, _spec_yaw, 0)
