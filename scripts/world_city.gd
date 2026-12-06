extends RefCounted
## Şehir merkezi (istemci): yollar, nehir ve köprü, park, göl, plaj ve güney kıyısı, binalar ve arsalar, çiftlik ve hara,
## yarış pisti, sabit zemin katmanı ve gece pencereleri kuyruğu. Yeni Mahalle ayrıca world_town.gd'de.
## world.gd'den ayrıldı; çizimler world'ün _draw'ı içinde yapılır.

const FD = preload("res://scripts/fastdraw.gd")
const Map = preload("res://scripts/map.gd")
const U = preload("res://scripts/util.gd")
const Avatar = preload("res://scripts/avatar.gd")
const GRASS := {"spring": Color("#5d9c4a"), "summer": Color("#78a443"), "autumn": Color("#8f9645"), "winter": Color("#d6e2e6")}
const YAPI_H := {"shop": [0, 112, 128], "hotel": [0, 122, 168], "park": [0, 156]}
const YAPI_FOOT := {"shop": [0, 50, 56], "hotel": [0, 50, 62], "park": [0, 82]}
const BUILDING_TEX := {
	"hospital": preload("res://assets/buildings/hospital.svg"),
	"market": preload("res://assets/buildings/market.svg"),
	"casino": preload("res://assets/buildings/casino.svg"),
	"poker": preload("res://assets/buildings/poker.svg"),
	"realestate": preload("res://assets/buildings/realestate.svg"),
	"galeri": preload("res://assets/buildings/galeri.svg"),
	"pazar": preload("res://assets/buildings/pazar.svg"),
	"mobilya": preload("res://assets/buildings/mobilya.svg"),
	"petshop": preload("res://assets/buildings/petshop.svg"),
	"muze": preload("res://assets/buildings/muze.svg"),
	"teleferik": preload("res://assets/buildings/teleferik.svg"),
	"teleferik_dag": preload("res://assets/buildings/teleferik.svg"),
	"dagevi": preload("res://assets/buildings/dagevi.svg"),
	"hara": preload("res://assets/buildings/hara.svg"),
	"okul": preload("res://assets/buildings/okul.svg"),
	"terminal": preload("res://assets/buildings/terminal.svg"),
	"spor": preload("res://assets/buildings/spor.svg"),
	"akvaryum": preload("res://assets/buildings/akvaryum.svg"),
	"sinema": preload("res://assets/buildings/sinema.svg"),
	"muhtarlik": preload("res://assets/buildings/muhtarlik.svg"),
	"karakol": preload("res://assets/buildings/karakol.svg"),
	"banka": preload("res://assets/buildings/banka.svg"),
	"carsi": preload("res://assets/buildings/carsi.svg"),
	"fabrika": preload("res://assets/buildings/fabrika.svg"),
}
const BOAT_TEX := preload("res://assets/beach/speedboat.svg")   # sürat teknesi (kayık ayrı: _draw_kayik)
const ArtWindows = preload("res://scripts/art_windows.gd")

var w: Node2D                        # world
var _ground_mesh: ArrayMesh     # çizim komutu mesh'e başvurur: canlı tutulmalı


func _init(world: Node2D) -> void:
	w = world


## Plaj sahası: çizgiler, kaleler, skor.
func _draw_field() -> void:
	var f: Rect2 = Football.FIELD
	w.draw_rect(f, Color(0.95, 0.85, 0.6, 0.6))
	w.draw_rect(f, Color(1, 1, 1, 0.9), false, 3)
	w.draw_line(Vector2(f.get_center().x, f.position.y), Vector2(f.get_center().x, f.end.y), Color(1, 1, 1, 0.9), 2)
	w.draw_arc(f.get_center(), 34, 0, TAU, 32, Color(1, 1, 1, 0.9), 2)
	for side in [-1, 1]:
		var gx: float = f.position.x if side == -1 else f.end.x
		var gy := f.get_center().y
		var col := Color("#ef4444") if side == -1 else Color("#3b82f6")
		w.draw_rect(Rect2(gx + (-18 if side == -1 else 0), gy - Football.GOAL_HALF, 18, Football.GOAL_HALF * 2), Color(1, 1, 1, 0.35))
		for k in 5:
			var yy := gy - Football.GOAL_HALF + k * Football.GOAL_HALF / 2.0
			w.draw_line(Vector2(gx, yy), Vector2(gx + 18 * side, yy), Color(1, 1, 1, 0.6), 1)
		w.draw_line(Vector2(gx, gy - Football.GOAL_HALF), Vector2(gx, gy + Football.GOAL_HALF), col, 5)
	w._text(Vector2(f.position.x, f.position.y - 10), "KIRMIZI %d : %d MAVİ" % [int(Football.score.red), int(Football.score.blue)], 18, Color("#fde68a"), f.size.x)


func _draw_river() -> void:
	var r: Rect2 = Map.RIVER
	w.draw_rect(r.grow(6), Color("#c9b57e"))
	w.draw_rect(r, Color("#2f7fc1"))
	for k in 18:
		var y: float = fmod(k * 37.0 + w._t * 40.0, r.size.y)
		var x := r.position.x + 10 + fmod(k * 13.0, r.size.x - 20)
		w.draw_line(Vector2(x, r.position.y + y), Vector2(x, r.position.y + y + 10), Color(1, 1, 1, 0.35), 2)


func _draw_bridge() -> void:
	var b: Rect2 = Map.BRIDGE
	w.draw_rect(Rect2(b.position + Vector2(4, 6), b.size), Color(0, 0, 0, 0.25))
	w.draw_rect(b, Color("#a8a29e"))
	for y in range(int(b.position.y) + 8, int(b.end.y), 14):
		w.draw_line(Vector2(b.position.x, y), Vector2(b.end.x, y), Color("#78716c"), 1)
	for x in [b.position.x + 2, b.end.x - 6]:
		w.draw_rect(Rect2(x, b.position.y, 4, b.size.y), Color("#57534e"))
		for y in range(int(b.position.y), int(b.end.y), 22):
			w.draw_rect(Rect2(x - 2, y, 8, 8), Color("#44403c"))
	w.draw_rect(Rect2(b.position.x + 8, 390, b.size.x - 16, 110), Color("#4b5563"))   # yol kısmı


func _draw_park() -> void:
	var p: Rect2 = Map.PARK
	w.draw_rect(p, Color(0.32, 0.6, 0.3, 0.55))
	w.draw_rect(p, Color("#4d7c0f"), false, 3)
	var cy := p.get_center().y
	w.draw_rect(Rect2(p.position.x, cy - 10, p.size.x, 20), Color("#e7d9b0"))               # yürüyüş yolu
	w.draw_rect(Rect2(Map.FOUNTAIN.x - 10, p.position.y, 20, p.size.y), Color("#e7d9b0"))
	for fx in [p.position.x + 70, p.position.x + 250, p.position.x + 600, p.position.x + 680]:
		for fy in [cy - 46, cy + 30]:
			if Map.STAGE.grow(10).intersects(Rect2(fx, fy, 70, 18)):
				continue
			w.draw_rect(Rect2(fx, fy, 70, 18), Color("#7c4a1e"))
			for k in 6:
				FD.circle(w, Vector2(fx + 7 + k * 11, fy + 9), 4, [Color("#f472b6"), Color("#facc15"), Color("#f87171"), Color("#c084fc")][(k + int(fx)) % 4])
	for bx in [p.position.x + 170, p.position.x + 380, p.position.x + 560]:
		w.draw_rect(Rect2(bx, cy + 14, 40, 8), Color("#92400e"))                            # banklar
		w.draw_rect(Rect2(bx, cy + 10, 40, 4), Color("#78350f"))
	w._text(Vector2(p.position.x, p.position.y + 20), "ŞEHİR PARKI", 16, Color(1, 1, 1, 0.85), p.size.x)
	# Şampiyonlar Duvarı
	var cw := Map.CHAMPIONS_WALL
	w.draw_rect(Rect2(cw.x - 50, cw.y - 46, 100, 46), Color("#57534e"))
	w.draw_rect(Rect2(cw.x - 44, cw.y - 40, 88, 34), Color("#78716c"))
	for k in 3:
		FD.circle(w, Vector2(cw.x - 26 + k * 26, cw.y - 23), 8, [Color("#facc15"), Color("#cbd5e1"), Color("#d97706")][k])
	w._text(Vector2(cw.x - 80, cw.y - 52), "ŞAMPİYONLAR DUVARI", 12, Color("#fde68a"), 160)
	# çeşme
	var f := Map.FOUNTAIN
	var rr := Map.FOUNTAIN_R
	w.draw_set_transform(f, 0, Vector2(1, 0.6))
	FD.circle(w, Vector2.ZERO, rr + 6, Color("#9ca3af"))
	FD.circle(w, Vector2.ZERO, rr, Color("#38bdf8"))
	for k in 3:
		var w_: float = fmod(w._t * 18.0 + k * 12.0, rr)
		w.draw_arc(Vector2.ZERO, w_, 0, TAU, 24, Color(1, 1, 1, 0.5 * (1.0 - w_ / rr)), 2)
	w.draw_set_transform(Vector2.ZERO)
	w.draw_rect(Rect2(f.x - 6, f.y - 34, 12, 30), Color("#d1d5db"))
	for k in 8:
		var a: float = TAU * k / 8.0 + w._t * 0.5
		var tip: Vector2 = f + Vector2(cos(a) * 24.0, -34.0 + sin(w._t * 6.0 + k) * 2.0)
		w.draw_line(f + Vector2(0, -36), f + Vector2(cos(a) * 12.0, -44), Color(0.75, 0.92, 1.0, 0.8), 2)
		w.draw_line(f + Vector2(cos(a) * 12.0, -44), tip + Vector2(0, 14), Color(0.75, 0.92, 1.0, 0.6), 2)


func _draw_clock_tower(c: Vector2) -> void:
	w.draw_set_transform(c + Vector2(0, 4), 0, Vector2(1, 0.35))
	FD.circle(w, Vector2.ZERO, 30, Color(0, 0, 0, 0.25))
	w.draw_set_transform(Vector2.ZERO)
	w.draw_rect(Rect2(c.x - 22, c.y - 150, 44, 150), Color("#b45309"))
	w.draw_rect(Rect2(c.x - 22, c.y - 150, 44, 150), Color("#78350f"), false, 2)
	for y in range(int(c.y) - 140, int(c.y), 20):
		w.draw_line(Vector2(c.x - 22, y), Vector2(c.x + 22, y), Color("#92400e"), 1)
	w.draw_colored_polygon(PackedVector2Array([c + Vector2(-28, -150), c + Vector2(28, -150), c + Vector2(0, -190)]), Color("#1e3a8a"))
	var cc := c + Vector2(0, -122)
	FD.circle(w, cc, 17, Color("#f8fafc"))
	w.draw_arc(cc, 17, 0, TAU, 32, Color("#1f2937"), 2)
	for k in 12:
		var a := TAU * k / 12.0
		FD.circle(w, cc + Vector2(cos(a), sin(a)) * 14.0, 1.0, Color("#1f2937"))
	var h := Env.hour
	var ha := TAU * fmod(h, 12.0) / 12.0 - PI / 2.0
	var ma := TAU * (h - floorf(h)) - PI / 2.0
	w.draw_line(cc, cc + Vector2(cos(ha), sin(ha)) * 8.0, Color("#111827"), 2.5)
	w.draw_line(cc, cc + Vector2(cos(ma), sin(ma)) * 13.0, Color("#111827"), 1.5)
	w.draw_rect(Rect2(c.x - 8, c.y - 26, 16, 26), Color("#451a03"))


func _draw_bus(p: Vector2, dir: Vector2) -> void:
	var ang := dir.angle()
	w.draw_set_transform(p + Vector2(4, 8), ang, Vector2.ONE)
	w.draw_rect(Rect2(-70, -24, 140, 48), Color(0, 0, 0, 0.25))
	w.draw_set_transform(p, ang, Vector2.ONE)
	w.draw_rect(Rect2(-72, -26, 144, 52), Color("#facc15"))
	w.draw_rect(Rect2(-72, -26, 144, 52), Color("#854d0e"), false, 3)
	for k in 5:
		w.draw_rect(Rect2(-60 + k * 26, -20, 18, 40), Color("#bae6fd"))
	w.draw_rect(Rect2(56, -22, 12, 44), Color("#1e293b"))
	w.draw_set_transform(Vector2.ZERO)
	w._text(p + Vector2(-40, -36), "OTOBÜS", 12, Color("#fde68a"), 80)


func _draw_roads() -> void:
	var view: Rect2 = w._view_rect().grow(60)
	for r in Map.ROADS:
		var sw: Rect2 = r.grow(10)
		w.draw_rect(sw, Color("#a8acb3"))   # kaldırım
		# kaldırım taşları (sadece görünen kısım)
		var vr := sw.intersection(view)
		if vr.has_area():
			for x in range(int(vr.position.x / 24.0) * 24, int(vr.end.x), 24):
				w.draw_line(Vector2(x, maxf(sw.position.y, vr.position.y)), Vector2(x, minf(sw.end.y, vr.end.y)), Color(0, 0, 0, 0.08), 1)
			for y in range(int(vr.position.y / 24.0) * 24, int(vr.end.y), 24):
				w.draw_line(Vector2(maxf(sw.position.x, vr.position.x), y), Vector2(minf(sw.end.x, vr.end.x), y), Color(0, 0, 0, 0.08), 1)
	for r in Map.ROADS:
		w.draw_rect(r.grow(2), Color("#6b7280"))   # bordür
	for r in Map.ROADS:
		w.draw_rect(r, Color("#3f4148"))
		var vr2: Rect2 = r.intersection(view)
		if vr2.has_area():
			# asfalt dokusu (sabit desen)
			for gx in range(int(vr2.position.x / 36.0) * 36, int(vr2.end.x), 36):
				for gy in range(int(vr2.position.y / 36.0) * 36, int(vr2.end.y), 36):
					var hsh := absi(gx * 92821 ^ gy * 68917)
					var sp := Vector2(gx + hsh % 31, gy + (hsh / 31) % 31)
					if r.has_point(sp):
						FD.circle(w, sp, 1.6 + float(hsh % 3) * 0.5, Color(1, 1, 1, 0.05) if hsh % 2 == 0 else Color(0, 0, 0, 0.12))
	# yaya geçitleri (kavşaklarda)
	for zr in [Rect2(962, 506, 86, 22), Rect2(1058, 792, 22, 66), Rect2(938, 392, 22, 106)]:
		var horiz: bool = zr.size.x > zr.size.y
		for k in range(0, int(zr.size.x if horiz else zr.size.y), 12):
			if horiz:
				w.draw_rect(Rect2(zr.position.x + k, zr.position.y, 7, zr.size.y), Color(1, 1, 1, 0.75))
			else:
				w.draw_rect(Rect2(zr.position.x, zr.position.y + k, zr.size.x, 7), Color(1, 1, 1, 0.75))
	var line := Color(1, 1, 1, 0.6)
	for x in range(0, int(Map.WORLD.size.x), 70):
		w.draw_rect(Rect2(x, 442, 34, 6), line)
	for y in range(520, 1600, 70):
		w.draw_rect(Rect2(1002, y, 6, 34), line)
	for x in range(1070, int(Map.WORLD.size.x), 70):
		w.draw_rect(Rect2(x, 822, 34, 6), line)


func _draw_lake() -> void:
	w.draw_colored_polygon(w._ellipse(Map.LAKE.grow(18)), Color("#d9c38c"))
	w.draw_colored_polygon(w._ellipse(Map.LAKE), Color("#2f7fc1"))
	w.draw_colored_polygon(w._ellipse(Map.LAKE.grow(-30)), Color("#2a78b8"))
	var c := Map.LAKE.get_center()
	var hs := Map.LAKE.size / 2.0 * Map.LAKE_DEEP_K
	w.draw_colored_polygon(w._ellipse(Rect2(c - hs, hs * 2.0)), Color("#1e5f99"))          # derin orta (kayıkla)
	for i in 6:
		var y := Map.LAKE.position.y + 160 + i * 90
		var x: float = Map.LAKE.position.x + 180 + sin(w._t + i) * 30.0
		w.draw_arc(Vector2(x, y), 22, PI * 1.1, PI * 1.9, 8, Color(1, 1, 1, 0.35), 2)
	for lp in [Vector2(260, 760), Vector2(300, 790), Vector2(560, 1330), Vector2(190, 1150)]:
		FD.circle(w, lp, 13, Color("#3f9142"))
		w.draw_colored_polygon(PackedVector2Array([lp, lp + Vector2(13, -4), lp + Vector2(13, 4)]), Color("#2f7fc1"))
	FD.circle(w, Vector2(300, 784), 4, Color("#f9a8d4"))
	var d := Map.DOCK
	w.draw_rect(Rect2(d.position + Vector2(4, 6), d.size), Color(0, 0, 0, 0.25))
	w.draw_rect(d, Color("#a0703c"))
	for x in range(int(d.position.x), int(d.end.x), 20):
		w.draw_line(Vector2(x, d.position.y), Vector2(x, d.end.y), Color("#6b4423"), 2)
	w.draw_rect(d, Color("#232634"), false, 3)
	for px in [d.position.x + 8, d.position.x + 70]:
		FD.circle(w, Vector2(px, d.end.y + 2), 6, Color("#6b4423"))
	w._text(d.position + Vector2(0, -10), "İSKELE", 18, Color.WHITE, d.size.x)
	w._draw_moored_kayik()


func _draw_building(b: Dictionary) -> void:
	var r: Rect2 = b.rect
	w.draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0, 0, 0, 0.22))
	w.draw_texture_rect(BUILDING_TEX[b.type], r, false)
	_shade_facade(r)
	_queue_windows(BUILDING_TEX[b.type], r)
	# Tabela SVG'de boş bırakıldı (eski binalarda y=86..118, yenilerde sign_y).
	w._text(r.position + Vector2(0, float(b.get("sign_y", 110))), U.upper_tr(b.label), 22, Color.WHITE, r.size.x)
	if b.type in ["teleferik", "teleferik_dag"]:
		w._draw_cable(r, b.type == "teleferik")


func _draw_plot(i: int) -> void:
	var r := Map.plot_rect(i)
	var p = Land.view[i] if i < Land.view.size() else {"owner": "", "level": 0, "price": Map.plot_price(i)}
	var owner: String = p.owner
	var c := r.get_center()
	if owner == "":
		w.draw_rect(r, Color("#b8a06a"))
		for k in 6:
			FD.circle(w, r.position + Vector2(30 + k * 41, 40 + (k * 53) % 110), 4, Color("#9c8655"))
		w.draw_rect(r, Color("#f5f5f4"), false, 4)
		w._text(r.position + Vector2(10, 26), "#%d" % (i + 1), 18, Color.WHITE)
		w.draw_rect(Rect2(c.x - 3, c.y - 6, 6, 46), Color("#5b3a1e"))
		w.draw_rect(Rect2(c.x - 62, c.y - 46, 124, 44), Color("#fef3c7"))
		w.draw_rect(Rect2(c.x - 62, c.y - 46, 124, 44), Color("#dc2626"), false, 3)
		w._text(Vector2(c.x - 62, c.y - 28), "SATILIK", 16, Color("#b91c1c"), 124, false)
		w._text(Vector2(c.x - 62, c.y - 9), U.money(int(p.price)), 14, Color("#111"), 124, false)
		return
	var col := U.name_color(owner)
	w.draw_rect(r, Color("#7cb55a"))
	w.draw_rect(Rect2(c.x - 14, c.y + 20, 28, r.end.y - c.y - 20), Color("#d6c7a1"))   # yürüme yolu
	w.draw_rect(r, Color("#f5f5f4"), false, 4)
	w._text(r.position + Vector2(10, 26), "#%d" % (i + 1), 18, Color.WHITE)
	var level := int(p.level)
	if Farm.is_farm(p) and p.get("farm") is Dictionary:
		_draw_farm(r, p)
		level = -1
	elif Farm.is_ranch(p):
		_draw_ranch(r, p)
		level = -1
	if Biz.is_biz(p) and level >= 1:
		var b: Dictionary = p.get("biz", {})
		var heights := [0, 116, 126, 146]
		w._draw_tex_at(w.BIZ_TEX[level], Vector2(c.x, c.y + 54), heights[level], Land.TINTS[int(p.get("tint", 0)) % Land.TINTS.size()])
		var open := int(b.get("stock", 0)) > 0
		w._text(Vector2(r.position.x, r.position.y + 26), "%s  %s" % [Biz.NAMES[level], "★%.1f" % float(b.get("rating", 3.0))], 15,
			Color("#fde68a") if open else Color("#94a3b8"), r.size.x)
		if not open:
			w._text(Vector2(r.position.x, c.y + 4), "KAPALI (malzeme yok)", 15, Color("#fca5a5"), r.size.x)
		level = -1
	if Yapilar.is_yapi(p) and level >= 1:          # 2.5: dükkân, otel, park
		var k := str(p.kind)
		var lv: int = clampi(level, 1, w.YAPI_TEX[k].size() - 1)
		w._draw_tex_at(w.YAPI_TEX[k][lv], Vector2(c.x, c.y + YAPI_FOOT[k][lv]), YAPI_H[k][lv], Land.TINTS[int(p.get("tint", 0)) % Land.TINTS.size()] if k != "park" else Color.WHITE)
		var y: Dictionary = p.get("yapi", {})
		var sub := ""
		if k == "shop":
			sub = "  stok %d" % int(y.get("stock", 0))
		w._text(Vector2(r.position.x, r.position.y + 26), Yapilar.name_of(p) + sub, 15, Color("#fde68a"), r.size.x)
		if k == "shop" and int(y.get("stock", 0)) <= 0:
			w._text(Vector2(r.position.x, c.y + 4), "KAPALI (mal yok)", 15, Color("#fca5a5"), r.size.x)
		level = -1
	match level:
		0:
			w._text(Vector2(r.position.x, c.y), "Boş arsa", 16, Color(1, 1, 1, 0.8), r.size.x)
		1:
			w._draw_tex_at(w.PLOT_TEX[1], Vector2(c.x, c.y + 42), 120, Land.TINTS[int(p.get("tint", 0)) % Land.TINTS.size()])
		2:
			w._draw_tex_at(w.PLOT_TEX[2], Vector2(c.x, c.y + 50), 130, Land.TINTS[int(p.get("tint", 0)) % Land.TINTS.size()])
		3:
			w._draw_tex_at(w.PLOT_TEX[3], Vector2(c.x, c.y + 60), 158, Land.TINTS[int(p.get("tint", 0)) % Land.TINTS.size()])
	# Sahip bayrağı
	var fp := r.position + Vector2(r.size.x - 34, 14)
	w.draw_rect(Rect2(fp, Vector2(3, 34)), Color("#374151"))
	w.draw_colored_polygon(PackedVector2Array([fp + Vector2(3, 0), fp + Vector2(26, 7), fp + Vector2(3, 14)]), col)
	w._text(Vector2(r.position.x, r.end.y - 8), owner, 16, col.lightened(0.4), r.size.x)


func _draw_beach() -> void:
	var b := Map.BEACH
	w.draw_rect(Rect2(b.position.x, b.position.y - 10, b.size.x, 14), Color("#c9b57e"))   # çimden kuma geçiş
	w.draw_rect(Rect2(b.position, Vector2(b.size.x, b.size.y + 40)), Color("#f0dba5"))
	for i in 160:
		var x := float((i * 397) % int(Map.WORLD.size.x))
		var y := b.position.y + 10 + float((i * 211) % int(b.size.y - 20))
		FD.circle(w, Vector2(x, y), 1.6, Color("#d8c08a"))
	# deniz
	var sea := Map.SEA
	w.draw_rect(Rect2(sea.position.x, sea.position.y - 10, sea.size.x, sea.size.y + 10), Color("#1f78b8"))
	var shallow := PackedVector2Array()
	var foam := PackedVector2Array()
	var n := int(Map.WORLD.size.x / 40.0)
	for i in n + 1:
		var x := i * 40.0
		var y: float = sea.position.y + sin(x / 60.0) * 6.0 + sin(x / 90.0 + w._t * 1.3) * 5.0
		foam.append(Vector2(x, y))
		shallow.append(Vector2(x, y))
	for i in range(n, -1, -1):
		shallow.append(Vector2(i * 40.0, sea.position.y + 70 + sin(i * 0.7 + w._t * 0.8) * 8.0))
	w.draw_colored_polygon(shallow, Color("#4fb0dd"))
	w.draw_polyline(foam, Color(1, 1, 1, 0.85), 5)
	# derin deniz (sadece tekneyle): koyu mavi, sınırda şamandıra sırası
	var deep_poly := PackedVector2Array()
	for i in n + 1:
		deep_poly.append(Vector2(i * 40.0, Map.DEEP_Y + sin(i * 0.5 + w._t * 0.6) * 10.0))
	deep_poly.append(Vector2(Map.WORLD.size.x, Map.SOUTH_COAST_Y))
	deep_poly.append(Vector2(0, Map.SOUTH_COAST_Y))
	w.draw_colored_polygon(deep_poly, Color("#165d94"))
	for x in range(60, int(Map.WORLD.size.x), 180):
		var by: float = Map.DEEP_Y + sin(w._t * 1.5 + x) * 3.0
		FD.circle(w, Vector2(x, by), 7, Color("#f97316"))
		FD.circle(w, Vector2(x, by - 3), 3, Color("#ffffff"))
	w._text(Vector2(80, Map.DEEP_Y - 18), "AÇIK DENİZ — sadece tekneyle", 14, Color(1, 1, 1, 0.8))
	for i in 70:
		var sp := Vector2(float((i * 571) % int(Map.WORLD.size.x)), sea.position.y + 100 + float((i * 137) % int(sea.size.y - 120)))
		var a: float = 0.25 + 0.25 * sin(w._t * 2.0 + i)
		w.draw_line(sp, sp + Vector2(14, 0), Color(1, 1, 1, a), 2)
	_draw_island()
	_draw_south()
	# iskeleye bağlı kiralık tekneler (dalgada sallanır) ve kiralama tabelası
	for k in Map.MOORED_BOATS.size():
		var bp: Vector2 = Map.MOORED_BOATS[k] + Vector2(0, sin(w._t * 1.2 + k) * 3.0)
		w.draw_line(bp + Vector2(-50, -6), Vector2(Map.PIER.end.x, bp.y - 10), Color("#a16207"), 2)    # halat
		w.draw_set_transform(bp, sin(w._t * 0.9 + k) * 0.04, Vector2.ONE)
		w.draw_texture_rect(BOAT_TEX, Rect2(-62, -36, 150, 64), false)
		w.draw_set_transform(Vector2.ZERO)
	var rs: Vector2 = Map.BOAT_RENT_SPOT + Vector2(-70, -10)
	w.draw_rect(Rect2(rs.x - 3, rs.y - 70, 6, 70), Color("#5b3a1e"))
	w.draw_rect(Rect2(rs.x - 64, rs.y - 110, 128, 46), Color("#0369a1"))
	w.draw_rect(Rect2(rs.x - 64, rs.y - 110, 128, 46), Color("#f8fafc"), false, 3)
	w._text(Vector2(rs.x - 64, rs.y - 92), "TEKNE KİRALAMA", 13, Color.WHITE, 128, false)
	w._text(Vector2(rs.x - 64, rs.y - 74), "%s / %d dk" % [U.money(Garage.RENT_PRICE), int(Garage.RENT_SECONDS / 60.0)], 12, Color("#fde68a"), 128, false)
	# iskele
	var pr := Map.PIER
	for y in range(int(Map.SEA.position.y) + 10, int(pr.end.y), 60):
		w.draw_rect(Rect2(pr.position.x - 6, y, 10, 22), Color("#5b3a1e"))
		w.draw_rect(Rect2(pr.end.x - 4, y, 10, 22), Color("#5b3a1e"))
	w.draw_rect(Rect2(pr.position + Vector2(5, 8), pr.size), Color(0, 0, 0, 0.2))
	w.draw_rect(pr, Color("#a0703c"))
	for y in range(int(pr.position.y), int(pr.end.y), 18):
		w.draw_line(Vector2(pr.position.x, y), Vector2(pr.end.x, y), Color("#6b4423"), 2)
	w.draw_rect(pr, Color("#232634"), false, 3)
	w._text(Vector2(pr.position.x - 60, pr.end.y + 24), "DENİZ İSKELESİ", 16, Color.WHITE, pr.size.x + 120)


## 1.0: Sanayi/Liman bölgesi: rıhtım, yol, konteynerler, vinçler, liman ve feribot iskeleleri, feribot.
func _draw_south() -> void:
	var vsize: Vector2 = w.get_viewport_rect().size / w.camera.zoom
	var view: Rect2 = Rect2(w.camera.get_screen_center_position() - vsize / 2.0, vsize).grow(300)
	# feribot iskelesi (şehir) her zaman
	var fp: Rect2 = Map.FERRY_PIER
	if view.intersects(fp):
		w.draw_rect(Rect2(fp.position + Vector2(5, 6), fp.size), Color(0, 0, 0, 0.2))
		w.draw_rect(fp, Color("#78716c"))
		for y in range(int(fp.position.y), int(fp.end.y), 18):
			w.draw_line(Vector2(fp.position.x, y), Vector2(fp.end.x, y), Color("#57534e"), 2)
		w.draw_rect(fp, Color("#232634"), false, 3)
		w._text(Vector2(fp.position.x - 60, fp.end.y + 24), "FERİBOT İSKELESİ", 15, Color.WHITE, fp.size.x + 120)
	# feribot gemisi
	var fr := Map.ferry_at(Land.server_now())
	var fpos: Vector2 = fr[0]
	if view.has_point(fpos):
		var ang := Vector2(fr[1]).angle()
		var bob: float = sin(w._t * 1.4) * 2.0
		w.draw_set_transform(fpos + Vector2(6, 10 + bob), ang, Vector2.ONE)
		w.draw_rect(Rect2(-90, -30, 180, 60), Color(0, 0, 0, 0.25))
		w.draw_set_transform(fpos + Vector2(0, bob), ang, Vector2.ONE)
		w.draw_colored_polygon(PackedVector2Array([Vector2(-90, -30), Vector2(70, -30), Vector2(100, 0), Vector2(70, 30), Vector2(-90, 30)]), Color("#f8fafc"))
		w.draw_rect(Rect2(-90, -30, 190, 8), Color("#1e3a8a"))
		w.draw_rect(Rect2(-60, -18, 100, 36), Color("#e2e8f0"))
		for k in 5:
			w.draw_rect(Rect2(-54 + k * 19, -12, 12, 10), Color("#7dd3fc"))
		w.draw_rect(Rect2(-10, -26, 16, 24), Color("#dc2626"))
		w.draw_set_transform(Vector2.ZERO)
		w._text(fpos + Vector2(-60, -48), "FERİBOT", 13, Color("#bfdbfe"), 120)
	var sy := Map.SOUTH_COAST_Y
	if view.end.y < sy - 200:
		return
	# kara ve rıhtım
	var coast := PackedVector2Array()
	var n := int(Map.WORLD.size.x / 40.0)
	for i in n + 1:
		coast.append(Vector2(i * 40.0, sy + sin(i * 40.0 / 70.0) * 6.0))
	coast.append(Vector2(Map.WORLD.size.x, Map.WORLD.end.y))
	coast.append(Vector2(0, Map.WORLD.end.y))
	w.draw_colored_polygon(coast, Color("#a8a29e"))
	w.draw_rect(Rect2(0, sy + 90, Map.WORLD.size.x, Map.WORLD.end.y - sy - 90), GRASS.get(Env.season, GRASS.spring).darkened(0.1))
	w.draw_rect(Rect2(0, sy + 4, Map.WORLD.size.x, 86), Color("#9ca3af"))                   # beton rıhtım
	for x in range(0, int(Map.WORLD.size.x), 60):
		w.draw_line(Vector2(x, sy + 4), Vector2(x, sy + 90), Color("#8b949e"), 1)
	w.draw_line(Vector2(0, sy + 6), Vector2(Map.WORLD.size.x, sy + 6), Color("#facc15"), 3)
	var r: Rect2 = Map.PORT_ROAD
	w.draw_rect(r.grow(6), Color("#9ca3af"))
	w.draw_rect(r, Color("#3f4148"))
	for x in range(0, int(Map.WORLD.size.x), 70):
		w.draw_rect(Rect2(x, r.get_center().y - 3, 34, 6), Color(1, 1, 1, 0.6))
	# liman iskelesi
	var pp: Rect2 = Map.PORT_PIER
	w.draw_rect(pp, Color("#78716c"))
	for y in range(int(pp.position.y), int(pp.end.y), 18):
		w.draw_line(Vector2(pp.position.x, y), Vector2(pp.end.x, y), Color("#57534e"), 2)
	w.draw_rect(pp, Color("#232634"), false, 3)
	w._text(Vector2(pp.position.x - 70, pp.position.y - 12), "LİMAN İSKELESİ (FERİBOT)", 14, Color.WHITE, pp.size.x + 140)
	# konteyner sahası
	var cy: Rect2 = Map.CONTAINER_YARD
	var cols := [Color("#dc2626"), Color("#2563eb"), Color("#16a34a"), Color("#f59e0b"), Color("#7c3aed"), Color("#0891b2")]
	for row in 3:
		for k in 8:
			var c := Rect2(cy.position.x + k * 145, cy.position.y + row * 100, 130, 80)
			var col: Color = cols[(row * 3 + k * 5) % cols.size()]
			w.draw_rect(Rect2(c.position + Vector2(4, 6), c.size), Color(0, 0, 0, 0.25))
			w.draw_rect(c, col)
			for x in range(int(c.position.x) + 8, int(c.end.x), 12):
				w.draw_line(Vector2(x, c.position.y + 4), Vector2(x, c.end.y - 4), col.darkened(0.25), 2)
			w.draw_rect(c, col.darkened(0.45), false, 2)
	w._text(Vector2(cy.position.x, cy.position.y - 12), "KONTEYNER SAHASI", 16, Color("#fde68a"), cy.size.x)
	w._text(Vector2(0, sy + 52), "SANAYİ LİMANI", 26, Color(1, 1, 1, 0.85), Map.WORLD.size.x)


func _draw_crane(base: Vector2) -> void:
	var swing: float = sin(w._t * 0.3 + base.x) * 30.0
	for dx in [-30, 30]:
		w.draw_line(base + Vector2(dx, 0), base + Vector2(dx * 0.4, -170), Color("#f59e0b"), 6)
	w.draw_rect(Rect2(base.x - 40, base.y - 6, 80, 12), Color("#78350f"))
	w.draw_line(base + Vector2(-70, -170), base + Vector2(150, -170), Color("#f59e0b"), 8)
	w.draw_rect(Rect2(base.x - 16, base.y - 196, 32, 26), Color("#fbbf24"))
	var hook := base + Vector2(80 + swing, -170)
	w.draw_line(hook, hook + Vector2(0, 90), Color("#374151"), 2)
	w.draw_rect(Rect2(hook.x - 30, hook.y + 90, 60, 34), Color("#2563eb"))


## Martı Adası: kumsal, çim, iskele, deniz feneri (gece döner ışık).
func _draw_island() -> void:
	var r := Map.ISLAND
	var vsize: Vector2 = w.get_viewport_rect().size / w.camera.zoom
	if not Rect2(w.camera.get_screen_center_position() - vsize / 2.0, vsize).grow(400).intersects(r.grow(200)):
		return
	w.draw_colored_polygon(w._ellipse(r.grow(26)), Color("#4fb0dd"))         # sığ su
	w.draw_colored_polygon(w._ellipse(r.grow(8)), Color(1, 1, 1, 0.5))       # köpük
	w.draw_colored_polygon(w._ellipse(r), Color("#f0dba5"))
	w.draw_colored_polygon(w._ellipse(r.grow(-60)), GRASS.get(Env.season, GRASS.spring))
	var pr := Map.ISLAND_PIER
	w.draw_rect(Rect2(pr.position + Vector2(5, 6), pr.size), Color(0, 0, 0, 0.2))
	w.draw_rect(pr, Color("#a0703c"))
	for y in range(int(pr.position.y), int(pr.end.y), 16):
		w.draw_line(Vector2(pr.position.x, y), Vector2(pr.end.x, y), Color("#6b4423"), 2)
	w.draw_rect(pr, Color("#232634"), false, 3)
	w._text(Vector2(r.position.x, r.get_center().y + 10), "MARTI ADASI", 22, Color(1, 1, 1, 0.9), r.size.x)
	# deniz feneri
	var l := Map.LIGHTHOUSE
	w.draw_set_transform(l + Vector2(0, 6), 0, Vector2(1, 0.35))
	FD.circle(w, Vector2.ZERO, 30, Color(0, 0, 0, 0.25))
	w.draw_set_transform(Vector2.ZERO)
	w.draw_colored_polygon(PackedVector2Array([l + Vector2(-24, 0), l + Vector2(24, 0), l + Vector2(14, -120), l + Vector2(-14, -120)]), Color("#f8fafc"))
	for k in 3:
		var y0 := -20.0 - k * 36.0
		var w0 := 24.0 - (k * 36.0 + 20.0) / 120.0 * 10.0
		w.draw_colored_polygon(PackedVector2Array([l + Vector2(-w0, y0), l + Vector2(w0, y0), l + Vector2(w0 - 1.5, y0 - 14), l + Vector2(-w0 + 1.5, y0 - 14)]), Color("#dc2626"))
	w.draw_rect(Rect2(l.x - 18, l.y - 140, 36, 22), Color("#334155"))
	w.draw_rect(Rect2(l.x - 12, l.y - 136, 24, 14), Color("#fde68a") if Env.darkness() > 0.2 else Color("#bae6fd"))
	w.draw_colored_polygon(PackedVector2Array([l + Vector2(-22, -140), l + Vector2(22, -140), l + Vector2(0, -160)]), Color("#991b1b"))
	if Env.darkness() > 0.2:
		var ang: float = w._t * 0.9
		var src := l + Vector2(0, -129)
		var dir := Vector2(cos(ang), sin(ang) * 0.45)
		var side := dir.orthogonal() * 0.18
		w.draw_colored_polygon(PackedVector2Array([src, src + (dir + side) * 420.0, src + (dir - side) * 420.0]), Color(1, 0.95, 0.7, 0.18 * Env.darkness()))
	w._text(l + Vector2(-80, -176), "DENİZ FENERİ", 13, Color("#fde68a"), 160)


## Tarla: çit, korkuluk ve 6 tarh (ekinler büyüme durumuna göre).
func _draw_farm(r: Rect2, p: Dictionary) -> void:
	w.draw_rect(r.grow(-6), Color("#a47148"))
	var now := Land.server_now()
	var bw := 70.0
	var bh := 52.0
	var x0 := r.position.x + (r.size.x - 3 * bw - 2 * 12.0) / 2.0
	for k in Farm.BEDS:
		var b: Dictionary = p.farm.beds[k]
		var br := Rect2(x0 + (k % 3) * (bw + 12.0), r.position.y + 42 + int(k / 3.0) * (bh + 10.0), bw, bh)
		var st: Array = Farm.bed_state(b, now)
		w.draw_rect(br, Color("#5b3a1e") if b.get("w", false) else Color("#7c4f2a"))
		for fy in range(int(br.position.y) + 9, int(br.end.y), 13):
			w.draw_line(Vector2(br.position.x + 3, fy), Vector2(br.end.x - 3, fy), Color(0, 0, 0, 0.18), 2)
		if st[0] == "empty":
			continue
		var crop: Dictionary = Farm.CROPS.get(str(b.c), {})
		var fruit := Color(crop.get("color", "#22c55e"))
		for j in 6:
			var c := br.position + Vector2(12 + (j % 3) * 23, 14 + int(j / 3.0) * 24)
			match st[0]:
				"growing":
					var g: float = st[1]
					if g < 0.35:
						FD.circle(w, c, 2.5, Color("#86efac"))
						w.draw_line(c, c + Vector2(-3, -4), Color("#4ade80"), 2)
					else:
						var leaf := Color("#65a30d") if not b.get("dmg", false) else Color("#a16207")
						FD.circle(w, c, 4.0 + 5.0 * g, leaf)
						FD.circle(w, c + Vector2(-3, -2), 2.5 + 3.0 * g, leaf.lightened(0.2))
				"ready":
					if b.c == "bugday":
						for dx in [-5, 0, 5]:
							w.draw_line(c + Vector2(dx, 6), c + Vector2(dx, -9), Color("#ca8a04"), 2)
							FD.circle(w, c + Vector2(dx, -10), 2.5, fruit)
					else:
						FD.circle(w, c, 9.0, Color("#4d7c0f"))
						var fr := 6.0 if b.c in ["kabak", "karpuz"] else 3.0
						FD.circle(w, c + Vector2(2, 2), fr, fruit)
						if fr < 5.0:
							FD.circle(w, c + Vector2(-4, -1), fr, fruit)
				"rotten":
					FD.circle(w, c, 6.0, Color("#57534e"))
		if st[0] == "ready":
			var bob: float = sin(w._t * 3.0 + k) * 2.0
			FD.circle(w, br.position + Vector2(bw - 8, 6 + bob), 5, Color("#facc15"))
	# çit
	var fence := Color("#78350f")
	w.draw_rect(r.grow(-4), fence, false, 3)
	for x in range(int(r.position.x) + 4, int(r.end.x), 26):
		w.draw_rect(Rect2(x - 2, r.position.y, 4, 10), fence)
		w.draw_rect(Rect2(x - 2, r.end.y - 10, 4, 10), fence)
	# korkuluk
	var sc := r.position + Vector2(r.size.x - 70, 22)
	w.draw_line(sc + Vector2(0, -8), sc + Vector2(0, 18), Color("#5b3a1e"), 3)
	w.draw_line(sc + Vector2(-12, 0), sc + Vector2(12, 0), Color("#5b3a1e"), 3)
	FD.circle(w, sc + Vector2(0, -10), 5, Color("#fde68a"))
	w.draw_rect(Rect2(sc.x - 7, sc.y - 18, 14, 4), Color("#92400e"))


## Ahır: kırmızı ambar, çitli ağıl, dolaşan hayvanlar (konumlar zamana göre, herkeste aynı).
func _draw_ranch(r: Rect2, p: Dictionary) -> void:
	w.draw_rect(r.grow(-6), Color("#86a35f"))
	var bx := Rect2(r.position.x + 14, r.position.y + 34, 92, 74)
	w.draw_rect(Rect2(bx.position + Vector2(4, 6), bx.size), Color(0, 0, 0, 0.2))
	w.draw_rect(bx, Color("#b91c1c"))
	w.draw_colored_polygon(PackedVector2Array([bx.position + Vector2(-6, 0), bx.position + Vector2(bx.size.x + 6, 0), bx.position + Vector2(bx.size.x / 2, -26)]), Color("#7f1d1d"))
	w.draw_rect(Rect2(bx.position.x + 30, bx.end.y - 40, 32, 40), Color("#fef3c7"))
	w.draw_line(bx.position + Vector2(30, bx.size.y - 40), bx.position + Vector2(62, bx.size.y), Color("#b91c1c"), 3)
	w.draw_line(bx.position + Vector2(62, bx.size.y - 40), bx.position + Vector2(30, bx.size.y), Color("#b91c1c"), 3)
	var pen := Rect2(r.position.x + 120, r.position.y + 40, r.size.x - 134, r.size.y - 56)
	w.draw_rect(pen, Color("#a3b86c"))
	w.draw_rect(pen, Color("#78350f"), false, 3)
	for x in range(int(pen.position.x), int(pen.end.x), 22):
		w.draw_line(Vector2(x, pen.position.y - 6), Vector2(x, pen.position.y + 4), Color("#78350f"), 2)
	var animals: Array = p.get("ranch", {}).get("animals", [])
	var now := Land.server_now()
	for k in animals.size():
		var a: Dictionary = animals[k]
		var seed_v := float(k * 37 + int(r.position.x))
		var ap: Vector2 = pen.position + Vector2(18 + fposmod(seed_v * 13.0 + sin(w._t * 0.4 + k) * 30.0, pen.size.x - 36), 16 + fposmod(seed_v * 7.0 + cos(w._t * 0.3 + k * 2.0) * 18.0, pen.size.y - 30))
		var hungry := float(a.fed) < now
		match str(a.k):
			"chicken":
				FD.circle(w, ap, 6, Color("#f8fafc"))
				FD.circle(w, ap + Vector2(5, -5), 3.5, Color("#f8fafc"))
				FD.circle(w, ap + Vector2(6, -8), 1.6, Color("#ef4444"))
				w.draw_colored_polygon(PackedVector2Array([ap + Vector2(8, -5), ap + Vector2(11, -4), ap + Vector2(8, -3)]), Color("#f59e0b"))
			"cow":
				w.draw_rect(Rect2(ap - Vector2(13, 8), Vector2(26, 15)), Color("#f8fafc"))
				FD.circle(w, ap + Vector2(-5, -2), 4, Color("#111827"))
				FD.circle(w, ap + Vector2(6, 3), 3, Color("#111827"))
				w.draw_rect(Rect2(ap + Vector2(12, -10), Vector2(9, 9)), Color("#f8fafc"))
				FD.circle(w, ap + Vector2(18, -4), 2.5, Color("#fda4af"))
				for lx in [-10, -4, 6, 11]:
					w.draw_line(ap + Vector2(lx, 7), ap + Vector2(lx, 12), Color("#111827"), 2)
			"sheep":
				for c in [Vector2(-6, 0), Vector2(0, -3), Vector2(6, 0), Vector2(0, 3)]:
					FD.circle(w, ap + c, 6, Color("#f5f5f4"))
				FD.circle(w, ap + Vector2(10, -3), 4, Color("#44403c"))
		if hungry:
			w._text(ap + Vector2(-20, -16), "!", 14, Color("#fca5a5"), 40)
		elif Farm.animal_ready(a, now) > 0:
			FD.circle(w, ap + Vector2(0, -16 + sin(w._t * 3.0 + k) * 2.0), 3.5, Color("#facc15"))
	w._text(Vector2(r.position.x, r.position.y + 26), "AHIR", 15, Color("#fde68a"), r.size.x)


## Yarış pisti: damalı başlangıç çizgisi, hakem bayrağı; yarıştayken sıradaki kontrol noktası.
func _draw_race_track() -> void:
	var st := Map.RACE_START
	for row in 11:
		for col in 2:
			var c := Color.WHITE if (row + col) % 2 == 0 else Color("#111827")
			w.draw_rect(Rect2(st.x - 10 + col * 10, 390 + row * 10, 10, 10), c)
	var f := Map.RACE_FLAG
	w.draw_rect(Rect2(f.x - 2, f.y - 50, 4, 52), Color("#374151"))
	for row in 3:
		for col in 4:
			w.draw_rect(Rect2(f.x + 2 + col * 7, f.y - 50 + row * 7, 7, 7), Color.WHITE if (row + col) % 2 == 0 else Color("#111827"))
	w._text(f + Vector2(-80, -58), "YARIŞ PİSTİ", 15, Color("#fde68a"), 160)
	var r := Events.race
	var racing := str(r.get("state", "")) in ["countdown", "running"]
	for k in Map.RACE_CPS.size() - 1:
		var cp: Vector2 = Map.RACE_CPS[k]
		var active := racing and int(r.get("next", 0)) == k
		var a: float = 0.35 + 0.25 * sin(w._t * 5.0) if active else 0.15
		w.draw_arc(cp, Map.RACE_CP_RADIUS * (0.9 if active else 0.5), 0, TAU, 48, Color(1, 0.8, 0.1, a), 6 if active else 3)
		FD.circle(w, cp + Vector2(-26, 0), 6, Color("#f97316"))
		FD.circle(w, cp + Vector2(26, 0), 6, Color("#f97316"))
		if active:
			w._text(cp + Vector2(-80, -Map.RACE_CP_RADIUS - 6), "KONTROL %d" % (k + 1), 18, Color("#facc15"), 160)
	if racing:
		var nxt: Vector2 = Map.RACE_CPS[int(r.get("next", 0))]
		if int(r.get("next", 0)) == Map.RACE_CPS.size() - 1:
			w._text(nxt + Vector2(-80, -70), "BİTİŞ", 22, Color("#facc15"), 160)
		var dir: Vector2 = (nxt - w.my_pos)
		if dir.length() > 160.0:
			var tip: Vector2 = w.my_pos + dir.normalized() * 70.0
			var side := dir.normalized().orthogonal() * 12.0
			w.draw_colored_polygon(PackedVector2Array([tip + dir.normalized() * 20.0, tip + side, tip - side]), Color(1, 0.8, 0.1, 0.9))


## Şehirdeki 1.4 eklentileri: servis durağı, dedektif ve açık vakanın ipuçları.
func _draw_city_extras() -> void:
	var sp: Vector2 = Map.SHUTTLE_CITY
	w.draw_rect(Rect2(sp.x - 3, sp.y - 64, 6, 64), Color("#374151"))
	w.draw_rect(Rect2(sp.x - 34, sp.y - 92, 68, 30), Color("#7c3aed"))
	w._text(Vector2(sp.x - 70, sp.y - 72), "LUNAPARK ✈", 12, Color.WHITE, 140, false)
	var d: Vector2 = Map.DETECTIVE
	w.draw_set_transform(d + Vector2(0, 10), 0, Vector2(1, 0.4))
	FD.circle(w, Vector2.ZERO, 15, Color(0, 0, 0, 0.25))
	w.draw_set_transform(Vector2.ZERO)
	Avatar.draw(w, d, {"skin": 2, "hair": 4, "hair_color": 0, "shirt": 11, "pants": 0}, w._facing_of(w.my_pos - d) if w.my_pos.distance_to(d) < 160 else "down", 0)
	w.draw_rect(Rect2(d.x - 15, d.y - 52, 30, 6), Color("#78350f"))       # şapka
	w.draw_rect(Rect2(d.x - 9, d.y - 62, 18, 11), Color("#78350f"))
	w._text(d + Vector2(-100, -76), "Dedektif Ferhat", 15, Color("#fde68a"), 200)
	if Detective.active_case().is_empty() and Detective.state.get("solved", []).size() < Detective.CASES.size():
		FD.circle(w, d + Vector2(0, -94), 11, Color("#facc15"))
		w._text(d + Vector2(-10, -86), "!", 15, Color("#111827"), 20, false)
	var cs := Detective.active_case()
	for cl in cs.get("clues", []):
		if Detective.has_clue(cl.id):
			continue
		var cp: Vector2 = cl.pos
		for k in 4:
			var a: float = w._t * 2.0 + k * TAU / 4.0
			FD.circle(w, cp + Vector2(cos(a), sin(a) * 0.5) * 16.0, 2.5, Color(1.0, 0.9, 0.3, 0.9))
		FD.circle(w, cp, 9, Color(1.0, 0.85, 0.2, 0.35 + 0.25 * sin(w._t * 4.0)))
		w._text(cp + Vector2(-10, -26), "?", 16, Color("#fde68a"), 20)


## Binanın alt kısmına yumuşak zemin gölgesi (ambient occlusion) ve sağ kenara hafif gölge: hacim verir.
func _shade_facade(r: Rect2) -> void:
	var y0 := r.position.y + r.size.y * 0.62
	var clear := Color(0, 0, 0, 0)
	var dark := Color(0, 0, 0, 0.16)
	w.draw_polygon(PackedVector2Array([Vector2(r.position.x + 4, y0), Vector2(r.end.x - 4, y0), Vector2(r.end.x - 4, r.end.y), Vector2(r.position.x + 4, r.end.y)]),
		PackedColorArray([clear, clear, dark, dark]))
	var x0 := r.end.x - r.size.x * 0.1
	w.draw_polygon(PackedVector2Array([Vector2(x0, r.position.y + r.size.y * 0.3), Vector2(r.end.x - 4, r.position.y + r.size.y * 0.3), Vector2(r.end.x - 4, r.end.y), Vector2(x0, r.end.y)]),
		PackedColorArray([clear, Color(0, 0, 0, 0.08), Color(0, 0, 0, 0.1), clear]))


func _queue_windows(tex: Texture2D, dest: Rect2) -> void:
	if Env.darkness() < 0.12 or tex == null:
		return
	var d = ArtWindows.DATA.get(tex.resource_path)
	if d == null or not w._view_rect().grow(100).intersects(dest):
		return
	w._win_queue.append([dest, d, hash(tex.resource_path) ^ int(dest.position.x * 7.0 + dest.position.y)])


## 2.5.1: sabit zemin katmanı (dünyanın arkasında): çim rengi, ton lekeleri ve çiçekler.
## Her karede yeniden kaydedilmez; yalnız mevsim değişince yeniden çizilir.
func _draw_ground_layer() -> void:
	w.ground.draw_rect(Map.WORLD, GRASS.get(Env.season, GRASS.spring))
	# Lekeler ve çiçekler tek bir üçgen ağında: yüzlerce ayrı çizim yerine tek çizim komutu.
	var vs := PackedVector2Array()
	var cs := PackedColorArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for k in 520:
		var c := Vector2(rng.randf_range(0, Map.WORLD.size.x), rng.randf_range(0, Map.BEACH.position.y))
		var sz := Vector2(rng.randf_range(40, 130), rng.randf_range(18, 50))
		var col := Color(0, 0.08, 0, 0.07) if rng.randf() < 0.55 else Color(1, 1, 0.8, 0.06)
		_mesh_ellipse(vs, cs, c, sz, col, 24)
		_mesh_ellipse(vs, cs, c + Vector2(sz.x * 0.3, 0), sz * 0.6, col, 20)
	var winter := Env.season == "winter"
	var stem := Color("#4a8a3a")
	for d in w.decor:
		if winter and d[1] < 3:
			continue      # kışın çiçek yok
		var p: Vector2 = d[0]
		match d[1]:
			0:
				_mesh_ellipse(vs, cs, p, Vector2(2.5, 2.5), Color("#fde047"), 8)
			1:
				_mesh_ellipse(vs, cs, p, Vector2(2.5, 2.5), Color("#f9a8d4"), 8)
			2:
				_mesh_ellipse(vs, cs, p, Vector2(2.5, 2.5), Color("#ffffff"), 8)
			_:
				_mesh_line(vs, cs, p, p + Vector2(-3, -7), 2.0, stem)
				_mesh_line(vs, cs, p, p + Vector2(2, -8), 2.0, stem)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_COLOR] = cs
	_ground_mesh = ArrayMesh.new()
	_ground_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	w.ground.draw_mesh(_ground_mesh, null)


func _mesh_ellipse(vs: PackedVector2Array, cs: PackedColorArray, c: Vector2, r: Vector2, col: Color, n: int) -> void:
	var prev := c + Vector2(r.x, 0)
	for k in range(1, n + 1):
		var a := TAU * k / n
		var cur := c + Vector2(cos(a) * r.x, sin(a) * r.y)
		vs.append_array([c, prev, cur])
		cs.append_array([col, col, col])
		prev = cur


func _mesh_line(vs: PackedVector2Array, cs: PackedColorArray, a: Vector2, b: Vector2, wd: float, col: Color) -> void:
	var n := (b - a).normalized().orthogonal() * wd * 0.5
	vs.append_array([a + n, b + n, b - n, a + n, b - n, a - n])
	for k in 6:
		cs.append(col)
