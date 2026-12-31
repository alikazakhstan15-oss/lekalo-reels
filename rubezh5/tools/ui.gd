extends Node
## Снимки меню: OUT=папка PAGES=home,shop
func _ready() -> void:
	Game.stats.coins = 4200; Game.stats.xp = Game.xp_for(11) + 40; Game.stats.claimed = 8; Game.stats.case1 = 2
	for q in [["varan", 5], ["grifon", 9], ["knife", 12]]: Game.grant(q[0], q[1]); Game.skins[q[0]] = q[1]
	var m = load("res://main.tscn").instantiate(); add_child(m)
	for p in OS.get_environment("PAGES").split(","):
		var a := p.split(":")
		if a[0] == "case": m.open_case(int(a[1]))
		elif a[0] == "arsenal" and a.size() > 1: m.gun_id = a[1]; m.preview = int(a[2]) if a.size() > 2 else -1; m.arsenal()
		else: m.call(a[0])
		if a[0] == "settings" and a.size() > 1:
			await get_tree().process_frame
			var tb = m.find_children("*", "Button", true, false).filter(func(b): return b.text == ["Управление","Картинка","Прицел","Звук и имя"][int(a[1])])
			if tb.size(): tb[0].button_pressed = true; tb[0].pressed.emit()
			if a.size() > 2:
				for b in m.find_children("*", "Button", true, false):
					if "кнопок" in b.text or "Раскладк" in b.text or "аскладк" in b.text: b.pressed.emit(); break
		for k in (24 if a[0] != "case" else 1): await get_tree().process_frame
		if a[0] == "case":      # ждём без отрисовки, нужен --fixed-fps 60
			RenderingServer.render_loop_enabled = false
			for k in 100: await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			for k in 4: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/ui_case_open.png"); RenderingServer.render_loop_enabled = false
			for k in 520: await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			for k in 5: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/ui_%s.png" % [OS.get_environment("OUT"), p.replace(":", "_")])
	get_tree().quit()
