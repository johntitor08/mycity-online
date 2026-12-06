extends RefCounted
## 1.6 istemci: Açık Okyanus (adalar, deniz feneri, tersane, kraken, okyanus kapısı) ve oyuncu adaları (ada evi, tabela, baskın gemisi).
## world.gd'den ayrıldı; world.gd'nin kancaları buraya gelir, çizimler world'ün _draw'ı içinde yapılır.

const FD = preload("res://scripts/fastdraw.gd")
const U = preload("res://scripts/util.gd")
const OM = preload("res://scripts/ocean_map.gd")
const OCEAN_WATER := Color("#12558c")
const ISLAND_TREE := {"tropik": 3, "kayalik": 1, "mangrov": 2, "volkanik": -1, "buzul": 1, "batik": 0}

var w: Node2D                        # world
var _ocean_acc := 0.0
var _ocean_flush := 0.0
var _harp_t := -10.0
var _sale_cache: Array = []
var _raid_shown := {}


func _init(world: Node2D) -> void:
	w = world


func _ocean_can_stand(p: Vector2, ride: String) -> bool:
	if ride == "boat":
		# tekne karaya ve iskeleye giremez (kıyıdan 20 px açıkta kalır)
		return OM.island_at(p, 20.0) < 0 or OM.island_at(w.my_pos, 20.0) >= 0      # karaya oturduysan kurtulabilirsin
	return OM.is_land(p) or OM.on_pier(p)


func _ocean_tick(delta: float) -> void:
	_ocean_acc += delta
	if _ocean_acc >= 0.4:
		_ocean_acc = 0.0
		Ocean.reveal_around(w.my_pos, 950.0)
	_ocean_flush += delta
	if _ocean_flush >= 2.0:
		_ocean_flush = 0.0
		Ocean.flush_seen()
	if w.my_ride() == "boat" and w.my_moving and randf() < delta * 4.0 and Ocean.storm_at(w.my_pos):
		w.add_fx("water", w.my_pos + Vector2(randf_range(-40, 40), randf_range(-20, 10)), 0.8)


## Okyanusta F: iskeleden/kıyıdan tekneye bin ya da kıyıya/iskeleye in.
func _ocean_toggle_vehicle() -> void:
	var ride: String = w.my_ride()
	if ride == "boat":
		var spot = _ocean_land_near(w.my_pos)
		if spot == null:
			w.hud.show_toast("Tekneden inmek için bir adanın kıyısına ya da iskelesine yanaş.", false)
			return
		w.my_pos = spot
		Garage.ride("")
		return
	if ride != "":
		Garage.ride("")
		return
	if not Garage.owned.has("boat"):
		w.hud.show_toast("Okyanusta kendi teknen gerekli (Galeri'den Sürat Teknesi).", false)
		return
	var w_ = _ocean_water_near(w.my_pos)
	if w_ == null:
		w.hud.show_toast("Tekneye binmek için iskelenin ucuna ya da kıyıya git.", false)
		return
	w.my_pos = w_
	Garage.ride("boat", w_)
	Sfx.play("splash_small")


func _ocean_water_near(p: Vector2) -> Variant:
	for dist in [40.0, 70.0, 100.0, 130.0]:
		for k in 12:
			var q: Vector2 = p + Vector2.RIGHT.rotated(TAU * k / 12.0) * dist
			if OM.in_ocean(q) and OM.island_at(q, 20.0) < 0:
				return q
	return null


func _ocean_land_near(p: Vector2) -> Variant:
	for dist in [20.0, 45.0, 70.0, 95.0, 120.0]:
		for k in 16:
			var q: Vector2 = p + Vector2.RIGHT.rotated(TAU * k / 16.0) * dist
			if OM.on_pier(q) or OM.is_land(q):
				return q
	return null


func _update_ocean_zone() -> void:
	var z := {}
	var boat: bool = w.my_ride() == "boat"
	var isl_list := OM.islands()
	for isl in isl_list:
		var c: Vector2 = isl.c
		if c.distance_to(w.my_pos) > float(isl.r) + 400.0:
			continue
		if not boat and w.my_pos.distance_to(isl.chest) < 80.0:
			var last := float(Ocean.my.chest.get(str(int(isl.id)), 0.0))
			var left := Ocean.CHEST_COOLDOWN - (Time.get_unix_time_from_system() - last)
			z = {"type": "ocean_chest", "i": int(isl.id), "label": ("%s sandığını aç" % isl.name) if left <= 0.0 else "Sandık boş (%d dk sonra dolar)" % int(ceil(left / 60.0))}
		if isl.lighthouse and not boat and w.my_pos.distance_to(Ocean.lighthouse_pos(isl)) < 100.0:
			z = {"type": "ocean_light", "i": int(isl.id), "label": "Feneri yak (çevre haritada açılır)" if not int(isl.id) in Ocean.my.lit else "Fener yanıyor ✓"}
		if (isl.fuel or isl.shipyard) and w.my_pos.distance_to(isl.dock) < 200.0:
			z = {"type": "ocean_fuel", "port": int(isl.id), "label": "Liman: yakıt ve ticaret (%s satılır)" % Cargo.GOODS[Cargo.local_good(int(isl.id))].name}
		z = _isle_zone(isl, z, boat)
		if isl.shipyard and w.my_pos.distance_to(_shipyard_pos()) < 150.0:
			z = {"type": "tersane", "label": "Tersane — yükseltme ve tamir"}
		if isl.shipyard and not boat and w.my_pos.distance_to(Airport.AIRSTRIP) < 110.0:
			z = {"type": "terminal", "label": "Pist — şehre uç"}
	if boat and w.my_pos.distance_to(OM.ARRIVE) < 240.0:
		z = {"type": "ocean_exit", "label": "Şehrin açıklarına dön"}
	if boat and not Ocean.kraken.is_empty() and w.my_pos.distance_to(_kraken_pos()) < Ocean.HARPOON_RANGE:
		z = {"type": "ocean_harpoon", "target": "kraken", "label": "ZIPKIN AT! (basılı tut)"}
	if boat:
		for o in Cargo.raids:
			if w.my_pos.distance_to(_raid_pos(o)) < Ocean.HARPOON_RANGE:
				z = {"type": "ocean_harpoon", "target": "raid", "owner": o, "label": "Korsan gemisine zıpkın! (%d/%d)" % [int(Cargo.raids[o].hits), Cargo.RAID_HITS]}
	w.zone = z
	var o: Dictionary = Ocean.my
	var st := "Yakıt %d/%d L   ·   Gövde %d%%" % [int(o.fuel), int(Ocean.max_fuel(o.up)), int(o.hp)]
	if float(o.fuel) <= 0.0:
		st += "   ·   YAKIT BİTTİ (kürek hızı)"
	if boat and Ocean.storm_at(w.my_pos):
		st += "   ·   FIRTINA!"
	if not Ocean.kraken.is_empty():
		st += "   ·   KRAKEN %d/%d" % [int(Ocean.kraken.hp), int(Ocean.kraken.max)]
	if Cargo.used() > 0:
		st += "   ·   Ambar %d/%d" % [Cargo.used(), Cargo.capacity(o.up)]
	if Cargo.raids.has(Net.my_name):
		st += "   ·   KORSANLAR PEŞİNDE!"
	var hint := st if z.is_empty() else "[%s]  %s\n%s" % [Settings.key_name("interact"), z.label, st]
	w.hud.set_hint("" if w.panel != null else hint)


func _shipyard_pos() -> Vector2:
	return OM.HOME + Vector2(-150, 60)


func _kraken_pos() -> Vector2:
	var k: Dictionary = Ocean.kraken
	return Vector2(float(k.get("x", 0.0)), float(k.get("y", 0.0))) + Vector2(sin(w._t * 0.5) * 30.0, cos(w._t * 0.4) * 18.0)


## Okyanus bölgesinin E işlemleri. true: işlendi.
func _ocean_interact() -> bool:
	match str(w.zone.get("type", "")):
		"ocean_gate":
			Ocean.enter()
			Sfx.play("splash")
		"ocean_exit":
			Ocean.leave()
			Sfx.play("splash")
		"ocean_fuel":
			if w.panel == null:
				w.panel = w.PANELS["port"].new()
				w.panel.port = int(w.zone.get("port", -1))
				w.panel.closed.connect(w._close_panel)
				w.ui_layer.add_child(w.panel)
		"ocean_chest":
			Ocean.open_chest(int(w.zone.i))
			Sfx.play("open")
		"ocean_light":
			Ocean.light(int(w.zone.i))
			Sfx.play("success", -4.0)
		"ocean_harpoon":
			_harpoon()
		"tersane":
			if w.panel == null:
				w.panel = preload("res://scripts/ui/shipyard_panel.gd").new()
				w.panel.closed.connect(w._close_panel)
				w.ui_layer.add_child(w.panel)
		_:
			return false
	return true


func _harpoon() -> void:
	if w._t - _harp_t < Ocean.HARPOON_COOLDOWN:
		return
	_harp_t = w._t
	var kp := _kraken_pos()
	if str(w.zone.get("target", "")) == "raid":
		Cargo.harpoon_raid(str(w.zone.owner))
		kp = _raid_pos(str(w.zone.owner))
	else:
		Ocean.harpoon()
	w.add_fx("harpoon", w.my_pos + Vector2(0, -20), 0.35, {"to": kp})
	w.add_fx("water", kp + Vector2(randf_range(-40, 40), randf_range(-20, 20)), 0.7)
	Sfx.play("splash_small", -4.0, 1.4)


func open_ocean_map() -> void:
	if w.panel != null:
		return
	w.panel = preload("res://scripts/ui/ocean_map_panel.gd").new()
	w.panel.world = w
	w.panel.closed.connect(w._close_panel)
	w.ui_layer.add_child(w.panel)
	Sfx.play("open", -6.0)


func _scaled_shape(isl: Dictionary, k: float, add: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var c: Vector2 = isl.c
	for pt in isl.shape:
		var d: Vector2 = pt - c
		out.append(c + d * k + d.normalized() * add)
	return out


func _draw_ocean_world() -> void:
	var view: Rect2 = w._view_rect().grow(200)
	w.draw_rect(view.intersection(OM.OCEAN.grow(3000)), OCEAN_WATER)
	if not OM.OCEAN.encloses(view):
		# okyanusun kenarı: sis duvarı
		var edge := Color(0.75, 0.82, 0.9, 0.85)
		for r in [Rect2(view.position.x, view.position.y, OM.OCEAN.position.x - view.position.x, view.size.y),
				Rect2(OM.OCEAN.end.x, view.position.y, view.end.x - OM.OCEAN.end.x, view.size.y),
				Rect2(view.position.x, view.position.y, view.size.x, OM.OCEAN.position.y - view.position.y),
				Rect2(view.position.x, OM.OCEAN.end.y, view.size.x, view.end.y - OM.OCEAN.end.y)]:
			if r.size.x > 0 and r.size.y > 0:
				w.draw_rect(r, edge)
	# dalga çizgileri (görünen alanda, sabit ızgaraya bağlı)
	var g := 140
	for gx in range(int(view.position.x / g) * g, int(view.end.x), g):
		for gy in range(int(view.position.y / g) * g, int(view.end.y), g):
			var hsh := absi(int(gx * 73856093) ^ int(gy * 19349663))
			if hsh % 3 != 0:
				continue
			var wp := Vector2(gx + (hsh % 97), gy + (hsh % 61))
			var a: float = 0.12 + 0.12 * sin(w._t * 1.6 + float(hsh % 100))
			w.draw_line(wp, wp + Vector2(18, 0), Color(1, 1, 1, a), 2)
			w.draw_line(wp + Vector2(18, 0), wp + Vector2(26, -3), Color(1, 1, 1, a * 0.7), 2)
	var items: Array = []
	for isl in OM.islands():
		var c: Vector2 = isl.c
		if not view.grow(float(isl.r) * 1.4).has_point(c):
			continue
		_draw_ocean_island(isl, items)
	# fırtınalar (yağmur halkası ve koyu bulut)
	for s in Ocean.storm_positions():
		var sp: Vector2 = s[0]
		var sr: float = s[1]
		if not view.grow(sr).has_point(sp):
			continue
		FD.circle(w, sp, sr, Color(0.06, 0.09, 0.16, 0.35))
		FD.circle(w, sp, sr * 0.7, Color(0.05, 0.07, 0.12, 0.25))
		for k in 40:
			var a := float(k) * 2.39
			var rr: float = sr * fmod(float(k) * 0.37 + w._t * 0.15, 1.0)
			var rp := sp + Vector2(cos(a), sin(a)) * rr
			w.draw_line(rp, rp + Vector2(-6, 18), Color(0.75, 0.85, 1.0, 0.45), 1.5)
		if fmod(w._t + sp.x * 0.001, 6.0) < 0.12:
			FD.circle(w, sp, sr, Color(1, 1, 1, 0.12))       # şimşek
	# Kraken ve korsan gemileri
	if not Ocean.kraken.is_empty():
		var kp := _kraken_pos()
		if view.grow(300).has_point(kp):
			items.append([kp.y, "kraken", kp])
	for o in Cargo.raids:
		var rp := _raid_pos(o)
		if view.grow(200).has_point(rp):
			items.append([rp.y, "raid", [rp, o]])
	# oyuncular
	for id in w.shown:
		var info = Net.roster.get(id)
		if info and OM.in_ocean(w.shown[id]):
			var a: Dictionary = w.anim.get(id, {"facing": "down", "moving": false})
			items.append([w.shown[id].y, "p", [w.shown[id], info.get("appearance", {}), w._name_of(info), false, a.facing, a.moving, str(info.get("ride", "")), info.get("color", Color.WHITE), info]])
	var mine = Net.roster.get(Net.my_id())
	if mine:
		items.append([w.my_pos.y, "p", [w.my_pos, mine.get("appearance", {}), w._name_of(mine), true, w.my_facing, w.my_moving, w.my_ride(), mine.get("color", Color.WHITE), mine]])
	for id in w.npc.pets:
		var pinfo = Net.roster.get(id)
		var pst: Dictionary = w.npc.pets[id]
		if pinfo and pinfo.get("pet") is Dictionary and not pinfo.pet.is_empty() and OM.in_ocean(pst.pos):
			items.append([pst.pos.y + (6.0 if pst.get("in_boat", false) else 0.0), "pet", [pst, pinfo.pet]])
	items.sort_custom(func(a, b): return a[0] < b[0])
	for it in items:
		match str(it[1]):
			"palm", "tree", "bush":
				w._draw_tex_at(w.PROPS[int(it[2][1])][0], it[2][0], w.PROPS[int(it[2][1])][1] * float(it[2][2]),
					Color(0.85, 0.95, 1.0) if it[2][3] == "buzul" else Color.WHITE)
			"rock":
				var rp: Vector2 = it[2][0]
				var rs: float = it[2][1]
				w.draw_colored_polygon(PackedVector2Array([rp + Vector2(-rs, 0), rp + Vector2(-rs * 0.6, -rs * 0.9), rp + Vector2(rs * 0.3, -rs * 1.1), rp + Vector2(rs, -rs * 0.2), rp + Vector2(rs * 0.8, 0)]), it[2][2])
				w.draw_line(rp + Vector2(-rs * 0.6, -rs * 0.9), rp + Vector2(rs * 0.3, -rs * 1.1), Color(1, 1, 1, 0.25), 2)
			"column":
				var cp: Vector2 = it[2][0]
				var ch: float = it[2][1]
				w.draw_rect(Rect2(cp.x - 9, cp.y - ch, 18, ch), Color("#e7e0c9"))
				w.draw_rect(Rect2(cp.x - 13, cp.y - ch - 6, 26, 7), Color("#d6cfb4"))
				w.draw_rect(Rect2(cp.x - 13, cp.y - 5, 26, 6), Color("#d6cfb4"))
				for k in 3:
					w.draw_line(Vector2(cp.x - 5 + k * 5, cp.y - ch + 2), Vector2(cp.x - 5 + k * 5, cp.y - 6), Color(0, 0, 0, 0.12), 1.5)
			"lighthouse":
				_draw_ocean_lighthouse(it[2][0], bool(it[2][1]))
			"chest":
				_draw_ocean_chest(it[2][0], bool(it[2][1]))
			"shipyard":
				_draw_shipyard(it[2])
			"pump":
				_draw_fuel_pump(it[2])
			"kraken":
				_draw_kraken(it[2])
			"raid":
				_draw_raid_ship(it[2][0], it[2][1])
			"house":
				_draw_isle_house(it[2][0], int(it[2][1]), str(it[2][2]))
			"isign":
				_draw_isle_sign(it[2])
			"pet":
				w._draw_pet(it[2][0], it[2][1])
			"p":
				var a: Array = it[2]
				w._draw_player(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8])
	for isl in OM.islands():
		var c: Vector2 = isl.c
		if view.has_point(c):
			var seen_it: bool = int(isl.id) in Ocean.my.found
			var top := c + Vector2(-140, -float(isl.r) * float(isl.sq) * 1.25 - 52)
			if Vector2(isl.dock_dir).y < -0.5:
				top = c + Vector2(-140, float(isl.r) * float(isl.sq) * 1.25 + 20)       # iskele kuzeydeyse ad güneyde
			w._text(top, str(isl.name) + ("" if seen_it else " (yeni!)"), 20, Color(1, 1, 1, 0.95), 280)
			w._text(top + Vector2(0, 20), OM.TYPES[isl.type].name + "  " + "★".repeat(int(isl.tier)), 14, Color("#fde68a"), 280)
	if view.has_point(OM.ARRIVE):
		w._text(OM.ARRIVE + Vector2(-120, 60), "← ŞEHRE DÖNÜŞ (E)", 14, Color("#fde68a"), 240)
		for k in 6:
			var bp: Vector2 = OM.ARRIVE + Vector2(-150 + k * 60, 40 + sin(w._t * 1.5 + k) * 3.0)
			FD.circle(w, bp, 7, Color("#f97316"))
			FD.circle(w, bp + Vector2(0, -3), 3, Color.WHITE)
	w._draw_fx()
	w._draw_nav()


func _draw_ocean_island(isl: Dictionary, items: Array) -> void:
	var t: String = isl.type
	var ty: Dictionary = OM.TYPES[t]
	var c: Vector2 = isl.c
	var r: float = isl.r
	var sq: float = isl.sq
	var shallow := Color("#3aa0c8") if t != "buzul" else Color("#9fd3e6")
	if t == "batik":
		shallow = Color("#3fc1c9")
	w.draw_colored_polygon(_scaled_shape(isl, 1.0, 60.0 + sin(w._t * 0.8 + c.x) * 4.0), Color(shallow, 0.55))
	w.draw_colored_polygon(_scaled_shape(isl, 1.0, 26.0), shallow)
	w.draw_colored_polygon(_scaled_shape(isl, 1.0, 6.0 + sin(w._t * 1.4 + c.y) * 2.0), Color(1, 1, 1, 0.55))
	w.draw_colored_polygon(isl.shape, ty.sand)
	w.draw_colored_polygon(_scaled_shape(isl, 0.78), ty.land)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(isl.id) * 7919 + 13
	match t:
		"volkanik":
			var cr := c + Vector2(0, -r * 0.08 * sq)
			w.draw_colored_polygon(w._ellipse(Rect2(cr - Vector2(r * 0.42, r * 0.3 * sq), Vector2(r * 0.84, r * 0.6 * sq)), 24), Color("#57483f"))
			w.draw_colored_polygon(w._ellipse(Rect2(cr - Vector2(r * 0.22, r * 0.15 * sq), Vector2(r * 0.44, r * 0.3 * sq)), 20), Color("#7f1d1d"))
			w.draw_colored_polygon(w._ellipse(Rect2(cr - Vector2(r * 0.15, r * 0.1 * sq), Vector2(r * 0.3, r * 0.2 * sq)), 20),
				Color(1.0, 0.45 + 0.15 * sin(w._t * 2.0), 0.1))
			for k in 4:
				var u: float = fmod(w._t * 0.25 + k * 0.25, 1.0)
				FD.circle(w, cr + Vector2(sin(k * 1.7 + w._t * 0.3) * 20.0, -u * 200.0), 18.0 + u * 30.0, Color(0.35, 0.33, 0.33, 0.45 * (1.0 - u)))
			for k in 6:
				var a := rng.randf() * TAU
				items.append([c.y + sin(a) * r * 0.6 * sq, "rock", [c + Vector2(cos(a) * r * 0.6, sin(a) * r * 0.6 * sq), rng.randf_range(14, 26), Color("#2b2522")]])
		"buzul":
			for k in 7:
				var a := rng.randf() * TAU
				var d := rng.randf_range(0.2, 0.65)
				var ip := c + Vector2(cos(a) * r * d, sin(a) * r * d * sq)
				items.append([ip.y, "rock", [ip, rng.randf_range(16, 30), Color("#cfe8f5")]])
			for k in 8:
				var a := rng.randf() * TAU
				var fp := c + Vector2(cos(a), sin(a) * sq) * (r + 90.0 + rng.randf() * 60.0)
				w.draw_colored_polygon(w._ellipse(Rect2(fp - Vector2(24, 10), Vector2(48, 20)), 10), Color("#f1f8fb"))   # yüzen buz
		"batik":
			for k in 7:
				var a := rng.randf() * TAU
				var d := rng.randf_range(0.15, 0.6)
				var cp := c + Vector2(cos(a) * r * d, sin(a) * r * d * sq)
				items.append([cp.y, "column", [cp, rng.randf_range(30, 70)]])
			w.draw_rect(Rect2(c + Vector2(-r * 0.3, -r * 0.2 * sq), Vector2(r * 0.6, r * 0.12)), Color("#b9ae8c"))
			for k in 6:
				var a := rng.randf() * TAU
				var wp := c + Vector2(cos(a), sin(a) * sq) * (r + 40.0)
				w.draw_rect(Rect2(wp - Vector2(10, 6), Vector2(20, 12)), Color(0.8, 0.76, 0.6, 0.6))   # sudaki harabe
		"mangrov":
			for k in 4:
				var a := rng.randf() * TAU
				var mp := c + Vector2(cos(a) * r * 0.35, sin(a) * r * 0.35 * sq)
				w.draw_colored_polygon(w._ellipse(Rect2(mp - Vector2(40, 14), Vector2(80, 28)), 12), Color("#2f6f8f"))   # bataklık gölcükleri
		"kayalik":
			for k in 6:
				var a := rng.randf() * TAU
				var d := rng.randf_range(0.2, 0.75)
				var kp := c + Vector2(cos(a) * r * d, sin(a) * r * d * sq)
				items.append([kp.y, "rock", [kp, rng.randf_range(14, 32), Color("#8b8578")]])
	var own: Dictionary = Isles.view.get(str(int(isl.id)), {})
	var spots := {}
	if int(isl.id) in _sale_ids():
		spots = Isles.spots(isl)
		items.append([spots.sign.y, "isign", isl])
		if not own.is_empty():
			_draw_isle_ground(isl, own, spots, items)
	var tree: int = ISLAND_TREE[t]
	if tree >= 0:
		for k in isl.deco.size():
			var dp: Vector2 = isl.deco[k]
			if not own.is_empty() and (dp.distance_to(spots.house) < 110.0 or dp.distance_to(spots.pool) < 80.0 or dp.distance_to(spots.garden) < 70.0):
				continue
			if dp.distance_to(isl.chest) < 50.0 or isl.lighthouse and dp.distance_to(Ocean.lighthouse_pos(isl)) < 60.0:
				continue
			if isl.shipyard and (dp.distance_to(_shipyard_pos()) < 130.0 or dp.distance_to(Airport.AIRSTRIP) < 120.0):
				continue
			if k % (2 if t == "buzul" or t == "batik" else 1) != 0:
				continue
			var kind := tree if k % 3 != 0 or t != "tropik" else 2
			items.append([dp.y, "palm", [dp, kind, 0.8 + 0.25 * float((k * 37) % 10) / 10.0, t]])
	# iskele
	var a0: Vector2 = Vector2(isl.dock) - Vector2(isl.dock_dir) * 40.0
	var b0 := OM.pier_end(isl)
	var side: Vector2 = Vector2(isl.dock_dir).orthogonal() * 16.0
	w.draw_colored_polygon(PackedVector2Array([a0 + side, b0 + side, b0 - side, a0 - side]), Color("#a0703c"))
	for k in 8:
		var pp := a0.lerp(b0, k / 7.0)
		w.draw_line(pp + side, pp - side, Color("#6b4423"), 2)
	w.draw_polyline(PackedVector2Array([a0 + side, b0 + side, b0 - side, a0 - side, a0 + side]), Color("#232634"), 2)
	if isl.fuel:
		items.append([b0.y - 10.0, "pump", b0 + side * 1.6])
	if isl.lighthouse:
		var lp := Ocean.lighthouse_pos(isl)
		items.append([lp.y, "lighthouse", [lp, int(isl.id) in Ocean.my.lit]])
	var last := float(Ocean.my.chest.get(str(int(isl.id)), 0.0))
	items.append([float(isl.chest.y), "chest", [isl.chest, Time.get_unix_time_from_system() - last >= Ocean.CHEST_COOLDOWN]])
	if isl.shipyard:
		items.append([_shipyard_pos().y, "shipyard", _shipyard_pos()])
		var ap: Vector2 = Airport.AIRSTRIP
		w.draw_rect(Rect2(ap.x - 110, ap.y - 22, 220, 44), Color("#3f4148"))
		for k in 6:
			w.draw_rect(Rect2(ap.x - 95 + k * 36, ap.y - 2, 20, 4), Color.WHITE)
		w._text(ap + Vector2(-110, -30), "PİST — şehre uçuş", 12, Color.WHITE, 220)


func _draw_ocean_lighthouse(l: Vector2, lit: bool) -> void:
	w.draw_set_transform(l + Vector2(0, 6), 0, Vector2(1, 0.35))
	FD.circle(w, Vector2.ZERO, 26, Color(0, 0, 0, 0.25))
	w.draw_set_transform(Vector2.ZERO)
	w.draw_colored_polygon(PackedVector2Array([l + Vector2(-20, 0), l + Vector2(20, 0), l + Vector2(12, -100), l + Vector2(-12, -100)]), Color("#f8fafc"))
	for k in 3:
		var y0 := -16.0 - k * 30.0
		w.draw_rect(Rect2(l.x - 18 + k * 2.5, l.y + y0 - 12, 36 - k * 5.0, 12), Color("#dc2626"))
	w.draw_rect(Rect2(l.x - 15, l.y - 118, 30, 18), Color("#334155"))
	w.draw_rect(Rect2(l.x - 10, l.y - 114, 20, 11), Color("#fde68a") if lit else Color("#64748b"))
	w.draw_colored_polygon(PackedVector2Array([l + Vector2(-18, -118), l + Vector2(18, -118), l + Vector2(0, -134)]), Color("#991b1b"))
	if lit:
		var ang: float = w._t * 0.9
		var src := l + Vector2(0, -108)
		var dir := Vector2(cos(ang), sin(ang) * 0.45)
		var sd := dir.orthogonal() * 0.18
		w.draw_colored_polygon(PackedVector2Array([src, src + (dir + sd) * 520.0, src + (dir - sd) * 520.0]), Color(1, 0.95, 0.7, 0.1 + 0.15 * Env.darkness()))


func _draw_ocean_chest(p: Vector2, full: bool) -> void:
	w.draw_set_transform(p + Vector2(0, 6), 0, Vector2(1, 0.4))
	FD.circle(w, Vector2.ZERO, 20, Color(0, 0, 0, 0.25))
	w.draw_set_transform(Vector2.ZERO)
	w.draw_rect(Rect2(p.x - 18, p.y - 16, 36, 22), Color("#92400e"))
	if full:
		w.draw_rect(Rect2(p.x - 18, p.y - 24, 36, 10), Color("#b45309"))
		w.draw_rect(Rect2(p.x - 3, p.y - 16, 6, 7), Color("#facc15"))
		for k in 4:
			var a: float = w._t * 1.8 + k * TAU / 4.0
			FD.circle(w, p + Vector2(cos(a), sin(a) * 0.5) * 26.0 + Vector2(0, -10), 2.5, Color(1, 0.95, 0.4, 0.5 + 0.4 * sin(w._t * 5 + k)))
	else:
		w.draw_colored_polygon(PackedVector2Array([p + Vector2(-18, -16), p + Vector2(18, -16), p + Vector2(14, -34), p + Vector2(-14, -34)]), Color("#78350f"))
	w.draw_rect(Rect2(p.x - 18, p.y - 16, 36, 22), Color("#451a03"), false, 2)


func _draw_fuel_pump(p: Vector2) -> void:
	w.draw_rect(Rect2(p.x - 10, p.y - 40, 20, 40), Color("#dc2626"))
	w.draw_rect(Rect2(p.x - 7, p.y - 34, 14, 10), Color("#fef3c7"))
	w.draw_line(p + Vector2(10, -24), p + Vector2(18, -10), Color("#111827"), 3)
	w._text(p + Vector2(-50, -50), "YAKIT", 12, Color("#fde68a"), 100)


func _draw_shipyard(p: Vector2) -> void:
	w.draw_rect(Rect2(p.x - 80, p.y - 70, 160, 70), Color("#475569"))
	w.draw_colored_polygon(PackedVector2Array([p + Vector2(-90, -70), p + Vector2(90, -70), p + Vector2(60, -100), p + Vector2(-60, -100)]), Color("#1e293b"))
	w.draw_rect(Rect2(p.x - 30, p.y - 44, 60, 44), Color("#0f172a"))
	w.draw_line(p + Vector2(70, 0), p + Vector2(70, -150), Color("#f59e0b"), 5)       # vinç
	w.draw_line(p + Vector2(70, -150), p + Vector2(150, -150), Color("#f59e0b"), 4)
	w.draw_line(p + Vector2(140, -150), p + Vector2(140, -90 + sin(w._t) * 6.0), Color("#111827"), 2)
	w._text(p + Vector2(-90, -112), "TERSANE", 15, Color.WHITE, 180)


func _draw_kraken(p: Vector2) -> void:
	var k: Dictionary = Ocean.kraken
	FD.circle(w, p, 150, Color(0.02, 0.05, 0.1, 0.35))
	for i in 8:
		var a: float = TAU * i / 8.0 + sin(w._t * 0.6) * 0.2
		var pts := PackedVector2Array()
		for s in 9:
			var u := s / 8.0
			var wav: float = sin(w._t * 3.0 + i + u * 5.0) * 22.0 * u
			pts.append(p + Vector2(cos(a), sin(a) * 0.6) * (40.0 + u * 170.0) + Vector2(cos(a), sin(a)).orthogonal() * wav + Vector2(0, -u * 30.0 * absf(sin(w._t * 1.5 + i))))
		w.draw_polyline(pts, Color("#7e22ce"), 18.0 - 0.0)
		w.draw_polyline(pts, Color("#a855f7"), 9.0)
		for s in range(2, 9, 2):
			FD.circle(w, pts[s], 3.0, Color("#f5d0fe"))
	w.draw_colored_polygon(w._ellipse(Rect2(p + Vector2(-60, -110), Vector2(120, 130)), 24), Color("#6b21a8"))
	FD.circle(w, p + Vector2(-24, -40), 13, Color("#fef08a"))
	FD.circle(w, p + Vector2(24, -40), 13, Color("#fef08a"))
	w.draw_rect(Rect2(p.x - 26, p.y - 48, 5, 16), Color.BLACK)
	w.draw_rect(Rect2(p.x + 22, p.y - 48, 5, 16), Color.BLACK)
	var mx := float(k.get("max", 1))
	var frac := clampf(float(k.get("hp", 0)) / maxf(1.0, mx), 0.0, 1.0)
	w.draw_rect(Rect2(p.x - 100, p.y - 150, 200, 14), Color(0, 0, 0, 0.6))
	w.draw_rect(Rect2(p.x - 98, p.y - 148, 196 * frac, 10), Color("#ef4444"))
	w._text(p + Vector2(-100, -160), "KRAKEN  %d / %d" % [int(k.get("hp", 0)), int(mx)], 15, Color("#fecaca"), 200)


## Şehirde: okyanusa açılma şeridi (şamandıralar ve tabela).
func _draw_ocean_gate() -> void:
	var g: Rect2 = Ocean.GATE
	if not w._view_rect().grow(300).intersects(g):
		return
	for y in range(int(g.position.y), int(g.end.y), 70):
		var bp: Vector2 = Vector2(g.position.x, y + sin(w._t * 1.5 + y) * 3.0)
		FD.circle(w, bp, 7, Color("#22c55e"))
		FD.circle(w, bp + Vector2(0, -3), 3, Color.WHITE)
	var sp := Vector2(g.get_center().x, g.position.y + 40)
	w.draw_rect(Rect2(sp.x - 3, sp.y - 60, 6, 60), Color("#5b3a1e"))
	w.draw_rect(Rect2(sp.x - 80, sp.y - 104, 160, 48), Color("#0c4a6e"))
	w.draw_rect(Rect2(sp.x - 80, sp.y - 104, 160, 48), Color("#f8fafc"), false, 3)
	w._text(Vector2(sp.x - 80, sp.y - 86), "AÇIK OKYANUS →", 14, Color.WHITE, 160, false)
	w._text(Vector2(sp.x - 80, sp.y - 68), "kendi teknenle (E)", 12, Color("#fde68a"), 160, false)


func _sale_ids() -> Array:
	if _sale_cache.is_empty():
		_sale_cache = Isles.for_sale()
	return _sale_cache


func _isle_zone(isl: Dictionary, z: Dictionary, boat: bool) -> Dictionary:
	var i := int(isl.id)
	if not i in _sale_ids():
		return z
	var sp := Isles.spots(isl)
	var own: Dictionary = Isles.view.get(str(i), {})
	var mine := str(own.get("owner", "")) == Net.my_name
	if mine and int(own.b.get("iskele", 0)) > 0 and w.my_pos.distance_to(sp.pump) < 200.0:
		z = {"type": "ocean_fuel", "port": -1, "label": "Kendi iskelende yakıt al"}
	if boat:
		return z
	if w.my_pos.distance_to(sp.sign) < 80.0:
		if own.is_empty():
			z = {"type": "isle", "i": i, "label": "SATILIK ADA: %s (%s)" % [isl.name, U.money(Isles.price_of(isl))]}
		elif mine:
			z = {"type": "isle", "i": i, "label": "Adanı yönet: yapı kur, sat"}
		else:
			z = {"type": "isle", "i": i, "label": "%s'in adası%s" % [own.owner, "" if own.get("open", true) else " (özel)"]}
	if mine and int(own.b.get("ev", 0)) > 0 and w.my_pos.distance_to(sp.house) < 120.0:
		z = {"type": "isle_rest", "i": i, "label": "Evinde dinlen (enerji dolar)"}
	if mine and int(own.b.get("bahce", 0)) > 0 and w.my_pos.distance_to(sp.garden) < 140.0:
		z = {"type": "isle_harvest", "i": i, "label": "Bahçeni hasat et"}
	return z


func _isle_interact() -> bool:
	match str(w.zone.get("type", "")):
		"isle":
			if w.panel == null:
				w.panel = w.PANELS["isle"].new()
				w.panel.island = int(w.zone.get("i", Isles.for_sale()[0]))
				w.panel.closed.connect(w._close_panel)
				w.ui_layer.add_child(w.panel)
		"isle_rest":
			Isles.rest(int(w.zone.get("i", -1)))
			Sfx.play("success", -6.0)
		"isle_harvest":
			Isles.harvest(int(w.zone.get("i", -1)))
			Sfx.play("coin", -6.0)
		_:
			return false
	return true


## Sahibi olan adada yapılar (yer seviyesindekiler hemen çizilir; ev ve fener y'ye göre sıralanır).
func _draw_isle_ground(isl: Dictionary, own: Dictionary, sp: Dictionary, items: Array) -> void:
	var b: Dictionary = own.get("b", {})
	if int(b.get("bahce", 0)) > 0:
		var g: Vector2 = sp.garden
		w.draw_colored_polygon(w._ellipse(Rect2(g - Vector2(70, 34), Vector2(140, 68)), 20), Color("#6b4f2a"))
		for k in 6:
			var gp := g + Vector2(-48 + (k % 3) * 48, -14 + int(k / 3) * 28)
			FD.circle(w, gp, 10, Color("#16a34a"))
			FD.circle(w, gp + Vector2(4, -3), 3.5, Color("#facc15") if k % 2 == 0 else Color("#f97316"))
	if int(b.get("havuz", 0)) > 0:
		var pp: Vector2 = sp.pool
		w.draw_rect(Rect2(pp - Vector2(48, 24), Vector2(96, 48)), Color("#f8fafc"))
		w.draw_rect(Rect2(pp - Vector2(41, 18), Vector2(82, 36)), Color("#22d3ee"))
		for k in 2:
			var wy := pp.y - 6 + k * 12
			w.draw_line(Vector2(pp.x - 34, wy + sin(w._t * 2.0 + k) * 2.0), Vector2(pp.x + 34, wy + sin(w._t * 2.0 + k + 1) * 2.0), Color(1, 1, 1, 0.5), 2)
	if int(b.get("iskele", 0)) > 0:
		var a0: Vector2 = Vector2(isl.dock) - Vector2(isl.dock_dir) * 40.0
		var b0 := OM.pier_end(isl)
		var side: Vector2 = Vector2(isl.dock_dir).orthogonal() * 34.0
		w.draw_colored_polygon(PackedVector2Array([a0 + side, b0 + side, b0 - side, a0 - side]), Color("#8b5a2b"))
		items.append([b0.y - 10.0, "pump", b0 + side * 0.9])
	if int(b.get("ev", 0)) > 0:
		items.append([float(sp.house.y), "house", [sp.house, int(b.ev), str(own.owner)]])
	if int(b.get("fener", 0)) > 0:
		items.append([float(sp.light.y), "lighthouse", [sp.light, true]])


func _draw_isle_house(p: Vector2, lvl: int, owner_name: String) -> void:
	var w_: float = [0.0, 90.0, 140.0, 200.0][lvl]
	var h: float = [0.0, 60.0, 80.0, 100.0][lvl]
	w.draw_rect(Rect2(p.x - w_ / 2.0 + 8, p.y - 4, w_, 12), Color(0, 0, 0, 0.2))
	var wall: Color = [Color.WHITE, Color("#d6b88c"), Color("#fef3c7"), Color("#f8fafc")][lvl]
	var roof: Color = [Color.WHITE, Color("#a16207"), Color("#dc2626"), Color("#1e3a8a")][lvl]
	w.draw_rect(Rect2(p.x - w_ / 2.0, p.y - h, w_, h), wall)
	w.draw_colored_polygon(PackedVector2Array([Vector2(p.x - w_ / 2.0 - 12, p.y - h), Vector2(p.x + w_ / 2.0 + 12, p.y - h), Vector2(p.x, p.y - h - h * 0.6)]), roof)
	w.draw_rect(Rect2(p.x - 12, p.y - 34, 24, 34), Color("#7c2d12"))
	for k in lvl + 1:
		var wx := p.x - w_ / 2.0 + 12 + k * (w_ - 24) / maxf(1.0, float(lvl)) - (12 if k == lvl else 0)
		if absf(wx - p.x) > 20:
			w.draw_rect(Rect2(wx, p.y - h + 14, 18, 16), Color("#7dd3fc"))
	if lvl >= 3:
		w.draw_rect(Rect2(p.x - w_ / 2.0 - 4, p.y - h - 4, w_ + 8, 6), Color("#facc15"))
	w.draw_rect(Rect2(p.x - w_ / 2.0, p.y - h, w_, h), Color("#1f2937"), false, 2)
	w._text(p + Vector2(-100, -h - h * 0.6 - 22), "%s'in %s" % [owner_name, Isles.BUILD.ev.own[lvl - 1]], 13, Color("#fde68a"), 200)


func _draw_isle_sign(isl: Dictionary) -> void:
	var sp: Vector2 = Isles.spots(isl).sign
	var own: Dictionary = Isles.view.get(str(int(isl.id)), {})
	w.draw_rect(Rect2(sp.x - 3, sp.y - 46, 6, 46), Color("#5b3a1e"))
	w.draw_rect(Rect2(sp.x - 54, sp.y - 76, 108, 34), Color("#fef3c7") if own.is_empty() else Color("#1e3a8a"))
	w.draw_rect(Rect2(sp.x - 54, sp.y - 76, 108, 34), Color("#7c2d12"), false, 2)
	if own.is_empty():
		w._text(Vector2(sp.x - 54, sp.y - 70), "SATILIK", 13, Color("#b91c1c"), 108, false)
		w._text(Vector2(sp.x - 54, sp.y - 54), U.money(Isles.price_of(isl)), 11, Color("#1f2937"), 108, false)
	else:
		w._text(Vector2(sp.x - 54, sp.y - 70), str(own.owner), 12, Color.WHITE, 108, false)
		w._text(Vector2(sp.x - 54, sp.y - 54), "ÖZEL ADA" if not own.get("open", true) else "ADASI", 10, Color("#fde68a"), 108, false)


func _raid_pos(owner_name: String) -> Vector2:
	var r: Dictionary = Cargo.raids.get(owner_name, {})
	if r.is_empty():
		return Vector2(-99999, -99999)
	var target := Vector2(float(r.x), float(r.y))
	var cur: Vector2 = _raid_shown.get(owner_name, target)
	cur = cur.lerp(target, 0.15)
	_raid_shown[owner_name] = cur
	return cur


func _draw_raid_ship(p: Vector2, owner_name: String) -> void:
	var r: Dictionary = Cargo.raids.get(owner_name, {})
	w.draw_set_transform(p + Vector2(0, 10), 0, Vector2(1, 0.4))
	FD.circle(w, Vector2.ZERO, 70, Color(0, 0, 0, 0.25))
	w.draw_set_transform(Vector2.ZERO)
	var rock: float = sin(w._t * 1.8) * 0.04
	w.draw_set_transform(p, rock, Vector2.ONE)
	w.draw_colored_polygon(PackedVector2Array([Vector2(-80, -10), Vector2(80, -10), Vector2(60, 18), Vector2(-64, 18)]), Color("#3f2a1a"))
	w.draw_rect(Rect2(-74, -16, 148, 8), Color("#5b3a1e"))
	w.draw_line(Vector2(0, -12), Vector2(0, -110), Color("#2b1a10"), 5)
	w.draw_colored_polygon(PackedVector2Array([Vector2(4, -104), Vector2(56, -96), Vector2(52, -40), Vector2(4, -34)]), Color("#1f2937"))
	FD.circle(w, Vector2(30, -72), 10, Color("#f8fafc"))
	w.draw_line(Vector2(22, -58), Vector2(38, -50), Color("#f8fafc"), 3)
	w.draw_line(Vector2(38, -58), Vector2(22, -50), Color("#f8fafc"), 3)
	w.draw_rect(Rect2(-2, -126, 26, 14), Color("#111827"))
	w.draw_set_transform(Vector2.ZERO)
	w._text(p + Vector2(-90, -150), "KORSANLAR (%d/%d)" % [int(r.get("hits", 0)), Cargo.RAID_HITS], 13, Color("#fecaca"), 180)
	if randf() < 0.1:
		w.add_fx("wake", p + Vector2(-80, 16), 1.2)
