extends Node
## Сеть: хост считает матч, клиенты двигают себя сами и шлют выстрелы хосту.
signal lobby_changed
signal found_changed
signal failed(why: String)
const PORT := 27515
const DISC := 27516
var on := false
var host := false
var lobby := {}          # id -> {nick, mmr, rank, team}
var opts := {}
var found := {}          # ip -> {name, mode, map, n, t}
var bc: PacketPeerUDP
var ls: PacketPeerUDP
var bt := 0.0
var roster := []
var m: Match
var ft := 0.0
var st := 0.0
var in_match := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_disconnected.connect(_gone)
	multiplayer.connected_to_server.connect(func(): hello.rpc_id(1, _info()))
	multiplayer.connection_failed.connect(func(): leave(); failed.emit("Не удалось подключиться"))
	multiplayer.server_disconnected.connect(func():
		var was := in_match; leave(); failed.emit("Хост закрыл игру")
		if was: Game.notice = "Хост закрыл игру"; Game.to_menu())

func _info() -> Dictionary: return {"nick": Game.cfg.nick, "mmr": Game.stats.mmr, "rank": Game.rank(), "team": 1}
func client() -> bool: return on and not host
func ips() -> String:
	var o := []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and (a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172.")): o.append(a)
	return ", ".join(o) if o.size() else "нет сети"

func create(o: Dictionary) -> bool:
	leave(); var p := ENetMultiplayerPeer.new()
	if p.create_server(PORT, 9) != OK: failed.emit("Порт занят: закрой другую игру"); return false
	multiplayer.multiplayer_peer = p; on = true; host = true; opts = o; lobby = {1: _info()}
	bc = PacketPeerUDP.new(); bc.set_broadcast_enabled(true); bc.set_dest_address("255.255.255.255", DISC); lobby_changed.emit(); return true

func join(ip: String) -> void:
	leave(); var p := ENetMultiplayerPeer.new()
	if not ip.is_valid_ip_address() or p.create_client(ip, PORT) != OK: failed.emit("Неверный адрес"); return
	multiplayer.multiplayer_peer = p; on = true; host = false

func search() -> void:
	if ls: return
	ls = PacketPeerUDP.new(); found.clear()
	if ls.bind(DISC) != OK: ls = null

func stop_search() -> void:
	if ls: ls.close(); ls = null

func leave() -> void:
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	on = false; host = false; lobby.clear(); in_match = false; m = null
	if bc: bc.close(); bc = null

func _process(dt: float) -> void:
	if bc and not in_match:
		bt -= dt
		if bt <= 0: bt = 1.0; bc.put_packet(JSON.stringify({"g": "vantastrike", "name": Game.cfg.nick, "mode": opts.mode, "map": opts.map, "n": lobby.size()}).to_utf8_buffer())
	if ls:
		var ch := false
		while ls.get_available_packet_count() > 0:
			var d = JSON.parse_string(ls.get_packet().get_string_from_utf8())
			if d is Dictionary and d.get("g") == "vantastrike" and Game.MODES.has(d.get("mode")) and Game.MAPS.has(d.get("map")): d.name = str(d.get("name")).left(14); d.n = int(d.get("n", 1)); d.t = Time.get_ticks_msec(); found[ls.get_packet_ip()] = d; ch = true
		for k in found.keys():
			if Time.get_ticks_msec() - found[k].t > 4000: found.erase(k); ch = true
		if ch: found_changed.emit()

@rpc("any_peer", "reliable") func hello(i: Dictionary) -> void:
	if not host: return
	var id := multiplayer.get_remote_sender_id()
	if in_match or lobby.size() >= 10: multiplayer.multiplayer_peer.disconnect_peer(id); return
	var t := [0, 0]
	for q in lobby.values(): t[q.team] += 1
	lobby[id] = {"nick": str(i.get("nick", "Игрок")).left(14), "mmr": int(i.get("mmr", 1000)), "rank": str(i.get("rank", "")).left(20), "team": 0 if t[0] < t[1] else 1}; sync_lobby()
func sync_lobby() -> void: set_lobby.rpc(lobby, opts); lobby_changed.emit()
@rpc("authority", "reliable") func set_lobby(l: Dictionary, o: Dictionary) -> void: lobby = l; opts = o; lobby_changed.emit()
func swap_team() -> void:
	if host: _swap(1)
	else: want_swap.rpc_id(1)
@rpc("any_peer", "reliable") func want_swap() -> void:
	if host: _swap(multiplayer.get_remote_sender_id())
func _swap(id: int) -> void:
	if not lobby.has(id): return
	var n := 0
	for q in lobby.values(): n += int(q.team == 1 - lobby[id].team)
	if n < 5: lobby[id].team = 1 - lobby[id].team; sync_lobby()

func launch() -> void:
	roster = make_roster(); in_match = true; begin.rpc(opts, roster)
@rpc("authority", "reliable", "call_local") func begin(o: Dictionary, r: Array) -> void:
	opts = o; roster = r; in_match = true; Game.start(o.duplicate())

## [команда, сторона, имя, peer] — боты с peer = 0
func make_roster() -> Array:
	var names := Match.BOT_NAMES.duplicate(); names.shuffle(); var out := []; var ids := lobby.keys(); var mode: String = opts.mode
	if mode in ["ffa", "race"]:
		for i in maxi(8, ids.size()): out.append([10 + i, i % 2, lobby[ids[i]].nick if i < ids.size() else names[i], ids[i] if i < ids.size() else 0])
	elif mode == "waves":
		for i in maxi(3, ids.size()): out.append([1, 1, lobby[ids[i]].nick if i < ids.size() else names[i], ids[i] if i < ids.size() else 0])
		for i in 8: out.append([0, 0, names[10 + i], 0])
	else:
		for t in 2:
			var c := 0
			for id in ids:
				if lobby[id].team == t: out.append([t, t, lobby[id].nick, id]); c += 1
			while c < 5: out.append([t, t, names[t * 5 + c], 0]); c += 1
	return out

func _gone(id: int) -> void:
	lobby.erase(id)
	if not host: return
	if in_match and is_instance_valid(m): m.peer_left(id)
	sync_lobby()

# ---------- в матче ----------
func act(id: int) -> Actor:
	if not is_instance_valid(m): return null
	for a in m.actors:
		if a.peer == id: return a
	return null
func _who() -> Puppet: return act(multiplayer.get_remote_sender_id()) as Puppet if host else null
func _ok3(v: Vector3) -> bool: return v.is_finite() and v.length() < 500

func tick(dt: float) -> void:
	if not on or not is_instance_valid(m) or not m.live_: return
	ft -= dt; st -= dt
	if host:
		if ft <= 0: ft = .05; s_fast.rpc(m.snap_fast())
		if st <= 0: st = .25; s_slow.rpc(m.snap_slow())
	elif ft <= 0:
		ft = .04; var a := m.me
		c_state.rpc_id(1, a.global_position, a.yaw, a.pitch, a.crouch, a.velocity, a.wid(), a.use_hold)

@rpc("authority", "unreliable_ordered") func s_fast(f: Array) -> void:
	if is_instance_valid(m) and m.live_: m.apply_fast(f)
@rpc("authority", "unreliable_ordered") func s_slow(f: Array) -> void:
	if is_instance_valid(m) and m.live_: m.apply_slow(f)
@rpc("authority", "reliable") func s_ev(n: String, a: Array) -> void:
	if is_instance_valid(m) and not m.actors.is_empty(): m.apply_ev(n, a)
@rpc("authority", "reliable") func s_inv(sl: Array, nd: Array, ar: float, he: bool, ki: bool, mo: int, ri: int) -> void:
	if not is_instance_valid(m) or m.me == null: return
	var p := m.me; var ch := 0
	for s in [1, 2]:
		var id: String = sl[s - 1]
		if s == 3 and id == "knife": id = Game.cfg.knife
		if id == "": p.slots[s] = null
		elif p.slots[s] == null or p.slots[s].id != id: p.slots[s] = {"id": id, "mag": Weapons.D[id].mag, "res": Weapons.D[id].res, "skin": Game.skins.get(id, 0)}; ch = s
	p.nades = nd; p.armor = ar; p.helmet = he; p.kit = ki; p.money = mo; p.race_i = ri
	if ch > 0: p.select(ch, true)
	elif p.cur != 4 and p.slots[p.cur] == null: p.best()
	if m.hud and m.hud.panel_kind == "buy": m.hud.buy_menu()
func send_inv(a: Actor) -> void:
	if on and host and a.peer > 1: s_inv.rpc_id(a.peer, [a.slots[1].id if a.slots[1] else "", a.slots[2].id if a.slots[2] else ""], a.nades, a.armor, a.helmet, a.kit, a.money, a.race_i)

@rpc("any_peer", "unreliable_ordered") func c_state(p: Vector3, y: float, pi_: float, cr: float, v: Vector3, w: String, u: bool) -> void:
	var a := _who()
	if a == null or not _ok3(p) or not _ok3(v) or not is_finite(y) or not is_finite(pi_) or not Weapons.D.has(w): return
	if a.alive and p.distance_to(a.tp) < 6.0 or a.fresh > 0: a.put(p, y, clampf(pi_, -1.5, 1.5), clampf(cr, 0, 1), v); a.set_wid(w); a.use_hold = u
@rpc("any_peer", "reliable") func c_fire(o: Vector3, d: Vector3, id: String, first: bool) -> void:
	var a := _who()
	if a == null or not a.alive or a.frozen or not a.owns(id) or not _ok3(o) or not _ok3(d) or d.length() < .5 or o.distance_to(a.eye()) > 2.5 or not a.rate_ok(id, first): return
	a.guard = 0; var df: Dictionary = Weapons.D[id]; var mz := a.muzzle_pos()
	if first: m.shot_fx(a, df, mz); a.body.rig.kick = 1.0
	m.fire_ray(a, o, d.normalized(), df, id, mz)
@rpc("any_peer", "reliable") func c_melee(y: float, p: float) -> void:
	var a := _who()
	if a and a.alive and not a.frozen and a.rate_ok("knife", true): a.yaw = y; a.pitch = p; m.melee(a)
@rpc("any_peer", "reliable") func c_throw(id: String, p: Vector3, v: Vector3) -> void:
	var a := _who()
	if a and a.alive and id in a.nades and _ok3(p) and v.length() < 25 and p.distance_to(a.eye()) < 3: a.nades.erase(id); m.throw(a, id, p, v)
@rpc("any_peer", "reliable") func c_buy(id: String) -> void:
	var a := _who()
	if a and (Weapons.D.has(id) and id != "knife" or id in ["armor", "helmet", "kit"]): m.buy(a, id); send_inv(a)
