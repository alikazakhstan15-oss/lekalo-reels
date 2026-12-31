class_name TouchPad
## Раскладка сенсорных кнопок: [x, y в долях экрана, радиус]. Игрок может перетащить каждую.
const DEF := {"fire":[.862,.66,68],"fire2":[.075,.40,48],"ads":[.955,.475,38],"jump":[.948,.83,46],"crouch":[.80,.895,40],"reload":[.745,.72,34],"use":[.66,.60,44],"swapw":[.955,.355,32],"look":[.70,.90,28]}
const NAMES := {"fire":"Огонь","fire2":"Огонь","ads":"Прицел","jump":"Прыжок","crouch":"Присед","reload":"Перезар.","use":"Действие","swapw":"Смена","look":"Осмотр"}

static func pos(n: String, sz: Vector2) -> Vector2:
	var l = Game.cfg.layout.get(n); var p := Vector2(DEF[n][0], DEF[n][1])
	if l is Array and l.size() == 2: p = Vector2(l[0], l[1])
	elif Game.cfg.swap: p.x = 1 - p.x
	return p * sz
static func rad(n: String) -> float: return DEF[n][2] * Game.cfg.btn_scale

## Плитка со срезанными углами, как в меню
static func plate(c: CanvasItem, r: Rect2, cut: float, bg: Color, ln: Color, w := 1.5) -> void:
	var a := r.position; var b := r.end; var q := PackedVector2Array([a, Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), b, Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut)])
	c.draw_colored_polygon(q, bg); q.append(a); c.draw_polyline(q, ln, w, true)
const BLUE := Color(.42,.76,.95)
static func draw(c: Control, n: String, p: Vector2, r: float, down: bool, al: float, col := Color.WHITE) -> void:
	if down: r *= .95
	var s := r * .92; var R := Rect2(p - Vector2(s, s), Vector2(s, s) * 2); var big := n.begins_with("fire") or n in ["knife", "use"]
	plate(c, R, s * .34, Color(.10,.30,.42, minf(.9, al * 1.3)) if down else Color(.035,.05,.07, minf(.8, al * 1.05)), Color(BLUE if down or big else Color(.62,.74,.84), minf(1, al * (1.8 if down else 1.0))), 2.0 if down or big else 1.4)
	c.draw_rect(Rect2(R.position + Vector2(0, s * .3), Vector2(3, s * .9)), Color(BLUE, minf(1, al * 1.6)) if big or down else Color(1,1,1, al * .55))
	var w := Color(.96,.98,1, minf(1, al * 1.7)); var k := r / 48.0; var dim := Color(w, w.a * .5)
	var pl := func(a: Array, o: Vector2, ang: float, cl: Color):
		var q := PackedVector2Array()
		for v in a: q.append(p + (v + o).rotated(ang) * k)
		c.draw_colored_polygon(q, cl); q.append(q[0]); c.draw_polyline(q, cl, 1, true)
	match n:
		"fire", "fire2":      # патрон
			var g := -.72; pl.call([Vector2(0,-31),Vector2(4,-22),Vector2(7,-10),Vector2(-7,-10),Vector2(-4,-22)], Vector2.ZERO, g, w); pl.call([Vector2(-7,-7),Vector2(7,-7),Vector2(9,-2),Vector2(9,17),Vector2(-9,17),Vector2(-9,-2)], Vector2.ZERO, g, w); pl.call([Vector2(-9,20),Vector2(9,20),Vector2(9,25),Vector2(-9,25)], Vector2.ZERO, g, w)
		"knife":
			var g := -.72; pl.call([Vector2(0,-31),Vector2(5,-20),Vector2(5,7),Vector2(-5,7),Vector2(-5,-14)], Vector2.ZERO, g, w); pl.call([Vector2(-10,8),Vector2(10,8),Vector2(10,12),Vector2(-10,12)], Vector2.ZERO, g, w); pl.call([Vector2(-4,13),Vector2(4,13),Vector2(5,29),Vector2(-5,29)], Vector2.ZERO, g, w)
		"ads":
			c.draw_arc(p, 17*k, 0, TAU, 36, w, 2.6*k, true); c.draw_circle(p, 2.6*k, w)
			for a in 4: var d := Vector2.from_angle(a * PI/2); c.draw_line(p + d*9*k, p + d*25*k, w, 2.6*k, true)
		"jump": pl.call([Vector2(0,-23),Vector2(20,-3),Vector2(20,5),Vector2(0,-14),Vector2(-20,5),Vector2(-20,-3)], Vector2.ZERO, 0.0, w); pl.call([Vector2(0,-6),Vector2(12,6),Vector2(12,22),Vector2(-12,22),Vector2(-12,6)], Vector2.ZERO, 0.0, dim)
		"crouch": pl.call([Vector2(-22,-10),Vector2(-9,-10),Vector2(0,1),Vector2(9,-10),Vector2(22,-10),Vector2(0,17)], Vector2.ZERO, 0.0, w)
		"reload":      # магазин со стрелкой
			pl.call([Vector2(-9,-16),Vector2(5,-16),Vector2(7,0),Vector2(12,14),Vector2(0,19),Vector2(-6,4)], Vector2(-6,0), 0.0, w); pl.call([Vector2(13,-18),Vector2(21,-7),Vector2(5,-7)], Vector2(2,0), 0.0, w); c.draw_line(p + Vector2(15,-8)*k, p + Vector2(15,12)*k, w, 3.5*k)
		"swapw":
			for sg in [-1, 1]: c.draw_line(p + Vector2(-15,8*sg)*k, p + Vector2(15,8*sg)*k, w, 4*k); pl.call([Vector2(24*sg,8*sg),Vector2(12*sg,0),Vector2(12*sg,16*sg)], Vector2.ZERO, 0.0, w)
		"look":
			c.draw_arc(p + Vector2(0,13)*k, 23*k, -PI*.83, -PI*.17, 24, w, 3*k, true); c.draw_arc(p - Vector2(0,13)*k, 23*k, PI*.17, PI*.83, 24, w, 3*k, true); c.draw_circle(p, 6*k, w)
		"use":        # ладонь-заряд
			c.draw_rect(Rect2(p - Vector2(16,10)*k, Vector2(32,24)*k), w); c.draw_rect(Rect2(p - Vector2(10,5)*k, Vector2(20,8)*k), Color(.1,.12,.15,w.a)); for i in 3: c.draw_circle(p + Vector2(-8 + i*8, 9)*k, 2.4*k, Color(.1,.12,.15,w.a))
			c.draw_line(p + Vector2(8,-10)*k, p + Vector2(8,-22)*k, w, 3*k)
