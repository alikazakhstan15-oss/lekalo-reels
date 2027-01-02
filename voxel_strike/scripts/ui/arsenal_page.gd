class_name ArsenalPage extends Control
## Осмотр моделей: вращение пальцем, рука, испытание на полигоне.
var menu: MainMenu
var id := "rif"
var _btns: Dictionary = {}
var _info: Label
var _title: Label

func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_PASS
	var s := Ui.safe(self)
	var v := Ui.vbox(8)
	add_child(v)
	v.position = Vector2(maxf(s.x, 48), 110)
	v.custom_minimum_size.x = 330
	_title = Ui.label("", 56, Ui.MILK, "head")
	v.add_child(_title)
	_info = Ui.label("", 19, Ui.GREY)
	v.add_child(_info)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for w in WeaponData.ORDER:
		var b := Ui.button(WeaponData.get_by_id(w).title, func() -> void:
			id = w
			refresh(), false, 20, 54)
		b.custom_minimum_size.x = 161
		g.add_child(b)
		_btns[w] = b
	v.add_child(Ui.button("Осмотреть", func() -> void: menu.scene.inspect(), false, 20, 54))
	v.add_child(Ui.button("Испытать", func() -> void: menu.play_range.emit(id), true, 26, 64))

func refresh() -> void:
	var d := WeaponData.get_by_id(id)
	for w: String in _btns: Ui.mark_selected(_btns[w], w == id)
	_title.text = d.title
	_info.text = tr("%s   Цена %d\nУрон %d   В голову ×%s\nМагазин %d / %d\nИнтервал %d мс   Перезарядка %.2f с") % [tr(d.kind), d.price, d.damage, ("%.1f" % d.head_mult).trim_suffix(".0"), d.magazine, d.reserve, roundi(d.interval * 1000), d.reload_time]
	if menu.scene: menu.scene.show_weapon(id)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask: menu.scene.spin(e.relative)
