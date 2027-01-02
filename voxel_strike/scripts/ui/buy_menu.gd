class_name BuyMenu extends Control
signal closed
var arena: MatchArena
var _money: Label
var _rows: Dictionary = {}
var _refund: Button
var _closed := false

func _ready() -> void:
	Ui.full(self)
	mouse_filter = MOUSE_FILTER_STOP
	var c := PanelContainer.new()
	add_child(c)
	c.set_anchors_and_offsets_preset(PRESET_CENTER)
	c.grow_horizontal = GROW_DIRECTION_BOTH
	c.grow_vertical = GROW_DIRECTION_BOTH
	c.offset_top = 30
	c.offset_bottom = 30
	var v := Ui.vbox(10)
	c.add_child(v)
	var h := Ui.hbox(20)
	v.add_child(h)
	h.add_child(Ui.label("МАГАЗИН", 32, Ui.MILK, "head"))
	_money = Ui.label("", 24, Ui.AMBER, "medium")
	_money.size_flags_horizontal = SIZE_EXPAND_FILL
	_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(_money)
	var g := GridContainer.new()
	g.columns = 7
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	# ряды: пистолеты и броня, ПП, автоматы, точные и метательное
	for id: String in WeaponData.ORDER.slice(1, 7) + ["armor"] + WeaponData.ORDER.slice(7) + Gear.NADES + ["screen"]:
		var card := BuyCard.new()
		card.item = id
		card.pressed.connect(func() -> void:
			if arena.try_buy(id): Sfx.ui("ui_ok")
			else: Sfx.ui("ui_no")
			_refresh())
		g.add_child(card)
		_rows[id] = card
	var b := Ui.hbox(10)
	v.add_child(b)
	_refund = Ui.button("Вернуть покупку", func() -> void:
		arena.refund()
		_refresh(), false, 19, 54)
	_refund.size_flags_horizontal = SIZE_EXPAND_FILL
	b.add_child(_refund)
	var ok := Ui.button("Готово", close, true, 22, 54)
	ok.size_flags_horizontal = SIZE_EXPAND_FILL
	b.add_child(ok)
	_refresh()

func _refresh() -> void:
	var l: Loadout = arena.loadouts[arena.player]
	_money.text = tr("Баланс %d") % l.money
	for id: String in _rows:
		var c: BuyCard = _rows[id]
		c.owned = l.screen if id == "screen" else (l.armor >= 100 if id == "armor" else id in [l.primary, l.pistol] or id in l.nades)
		c.left = l.money - l.price(id)
		c.disabled = not l.can_buy(id) and not c.owned
		c.queue_redraw()
	_refund.disabled = not l.can_refund()

func close() -> void:
	if _closed: return
	_closed = true
	closed.emit()
	queue_free()
