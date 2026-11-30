extends RefCounted
## Ortak yardımcılar.


static func money(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out + " TL"


static func name_color(player_name: String) -> Color:
	var h := absi(hash(player_name)) % 360
	return Color.from_hsv(h / 360.0, 0.6, 0.95)


## BBCode içine kullanıcı metni koyarken köşeli parantezleri etkisizleştirir.
## Türkçe büyük harf: i → İ, ı → I (Godot'nun to_upper'ı i'yi I yapar).
static func upper_tr(text: String) -> String:
	return text.replace("i", "İ").to_upper()


static func esc(text: String) -> String:
	return text.replace("[", "[lb]")


## 2.3: basılı tutulan işlerde (kaya, zıpkın) sunucu hız sınırı. Katı aralık yerine ortalama hıza bakar:
## en fazla 2 hak birikir, ağ gecikmesiyle üst üste gelen iki istek reddedilmez; uzun vadede `interval`'dan sık olmaz.
## st: id -> [hak, son kabul zamanı]
static func rate_ok(st: Dictionary, id: int, interval: float) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	var credit := 2.0
	var prev = st.get(id)
	if prev is Array:
		credit = minf(2.0, float(prev[0]) + (now - float(prev[1])) / interval)
	if credit < 1.0:
		return false
	st[id] = [credit - 1.0, now]
	return true


## İstemciden gelen ondalıklı sayıyı güvenle okur. clampf NaN'ı durdurmaz (NaN ile her
## karşılaştırma false döner), bu yüzden önce is_finite: NaN/INF ya da sayı olmayan değer
## yerine `def` kullanılır, sonra [lo, hi] aralığına sıkıştırılır.
static func fclamp(v, lo: float, hi: float, def: float) -> float:
	var f := def
	if v is float or v is int:
		f = float(v)
	if not is_finite(f):
		f = def
	return clampf(f, lo, hi)


## Kayda yazılacak verideki NaN/INF değerleri yerinde 0.0 yapar; JSON.stringify bunları
## geçersiz JSON olarak yazar ve kayıt açılışta okunamaz. Değiştirilen değer sayısını döner.
static func scrub_nonfinite(v) -> int:
	var n := 0
	if v is Dictionary:
		for k in v.keys():
			var x = v[k]
			if x is float:
				if not is_finite(x):
					v[k] = 0.0
					n += 1
			elif x is Dictionary or x is Array:
				n += scrub_nonfinite(x)
	elif v is Array:
		for i in v.size():
			var x = v[i]
			if x is float:
				if not is_finite(x):
					v[i] = 0.0
					n += 1
			elif x is Dictionary or x is Array:
				n += scrub_nonfinite(x)
	return n
