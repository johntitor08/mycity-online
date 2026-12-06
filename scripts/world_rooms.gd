extends RefCounted
## İç mekanlar (istemci): ev içleri, mobilya yerleştirme ve hapishane.
## Kurum iç mekanları ayrıca world_inside.gd'de. world.gd'den ayrıldı; çizimler world'ün _draw'ı içinde yapılır.

const FD = preload("res://scripts/fastdraw.gd")
const Map = preload("res://scripts/map.gd")

var w: Node2D                        # world


func _init(world: Node2D) -> void:
	w = world


## Fare altındaki karo (ev içinde, yerleştirme için).
func _mouse_tile() -> Vector2i:
	if w._room < 0:
		return Vector2i(-1, -1)
	var lvl: int = int(Land.view[w._room].level)
	var r: Rect2 = Map.interior_rect(w._room, lvl)
	var m: Vector2 = w.get_global_mouse_position() - r.position
	return Vector2i(int(floor(m.x / Map.TILE)), int(floor(m.y / Map.TILE)))


func start_placing(k: String) -> void:
	w.placing = k
	w.hud.show_toast("Sol tık: yerleştir · Sağ tık: eşyayı kaldır · Esc: bitir")


## Ekranda görünen ev içlerini çiz (oda, duvar, kapı, mobilyalar).
func _draw_interiors() -> void:
	var vsize: Vector2 = w.get_viewport_rect().size / w.camera.zoom
	var view: Rect2 = Rect2(w.camera.get_screen_center_position() - vsize / 2.0, vsize).grow(200)
	for i in Land.view.size():
		var p: Dictionary = Land.view[i]
		var lvl := int(p.level)
		if lvl < 1 or str(p.get("kind", "home")) != "home":
			continue
		var r := Map.interior_rect(i, lvl)
		if not view.intersects(r):
			continue
		w.draw_rect(r.grow(28), Color("#3f2d22"))                # duvarlar
		w.draw_rect(r, Color("#c9a271"))                         # parke
		var off := 0
		for y in range(int(r.position.y), int(r.end.y), 24):
			w.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color("#b38b5d"), 1)
			for x in range(int(r.position.x) + off, int(r.end.x), 96):
				w.draw_line(Vector2(x, y), Vector2(x, y + 24), Color("#b38b5d"), 1)
			off = 48 - off
		w.draw_rect(Rect2(r.position.x, r.position.y - 28, r.size.x, 28), Color("#e9dcc6"))   # arka duvar
		for wx in range(int(r.position.x) + 60, int(r.end.x) - 60, 200):
			w.draw_rect(Rect2(wx, r.position.y - 24, 60, 20), Color("#93c5fd") if Env.darkness() < 0.5 else Color("#1e293b"))
		var door := Map.interior_door(i, lvl)
		w.draw_rect(Rect2(door.position.x, r.end.y - 6, door.size.x, 34), Color("#7c4a1e"))
		w.draw_rect(Rect2(door.position.x + 8, r.end.y - 30, door.size.x - 16, 24), Color("#9f1239"))   # paspas
		w._text(Vector2(r.position.x, r.position.y - 36), "%s'in evi%s" % [p.owner, "  (kapı açık)" if p.get("door_open", false) else ""], 18, Color.WHITE, r.size.x)
		if Party.is_party(p, Land.server_now()):
			for k in 10:
				var lp: Vector2 = r.position + Vector2(fposmod(k * 151.0 + w._t * (60.0 + k * 9.0), r.size.x), fposmod(k * 97.0 + w._t * (45.0 + k * 7.0), r.size.y))
				FD.circle(w, lp, 34, Color.from_hsv(fmod(w._t * 0.3 + k * 0.1, 1.0), 0.8, 1.0, 0.18))
			w._text(Vector2(r.position.x, r.position.y - 58), "♪ PARTİ ♪", 18, Color("#f9a8d4"), r.size.x)
		var furn: Array = p.get("furniture", [])
		for floor_pass in [true, false]:
			for f in furn:
				if bool(Homes.FURNITURE[f.k].get("floor", false)) == floor_pass:
					w.draw_texture_rect(w.furn_tex[f.k], Homes.furniture_rect(i, lvl, f), false)


## Hapishane koğuşu (harita dışında).
func _draw_jail() -> void:
	var j := Map.JAIL
	var vsize: Vector2 = w.get_viewport_rect().size / w.camera.zoom
	if not Rect2(w.camera.get_screen_center_position() - vsize / 2.0, vsize).grow(200).intersects(j):
		return
	w.draw_rect(j.grow(28), Color("#1f2937"))
	w.draw_rect(j, Color("#6b7280"))
	for x in range(int(j.position.x), int(j.end.x), 48):
		w.draw_line(Vector2(x, j.position.y), Vector2(x, j.end.y), Color("#4b5563"), 1)
	for y in range(int(j.position.y), int(j.end.y), 48):
		w.draw_line(Vector2(j.position.x, y), Vector2(j.end.x, y), Color("#4b5563"), 1)
	for x in range(int(j.position.x) + 10, int(j.end.x), 22):
		w.draw_rect(Rect2(x, j.position.y - 28, 6, 36), Color("#9ca3af"))      # parmaklıklar
	for k in 4:
		w.draw_rect(Rect2(j.position.x + 60 + k * 200, j.end.y - 70, 120, 34), Color("#78350f"))   # sıralar
	w.draw_rect(Rect2(j.end.x - 70, j.position.y + 30, 40, 40), Color("#e5e7eb"))
	w._text(Vector2(j.position.x, j.position.y - 36), "HAPİSHANE — süren dolunca serbest kalırsın", 18, Color("#fca5a5"), j.size.x)


func _draw_placement_ghost() -> void:
	if w.placing == "" or w._room < 0:
		return
	var lvl: int = int(Land.view[w._room].level)
	var t := _mouse_tile()
	var sz: Vector2i = Homes.FURNITURE[w.placing].size
	var f: Dictionary = {"k": w.placing, "x": t.x - int(sz.x / 2.0), "y": t.y - int(sz.y / 2.0)}
	var fr: Rect2 = Homes.furniture_rect(w._room, lvl, f)
	var ok: bool = Map.interior_rect(w._room, lvl).encloses(fr)
	w.draw_texture_rect(w.furn_tex[w.placing], fr, false, Color(1, 1, 1, 0.6))
	w.draw_rect(fr, Color("#22c55e") if ok else Color("#ef4444"), false, 3)
