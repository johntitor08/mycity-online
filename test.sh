#!/bin/sh
# Otomatik testler:
#  1) ev sahibi modu (+ ticaret için ikinci oyuncu olarak yardımcı istemci)
#  2) adanmış sunucu + istemci (gerçek ağ üzerinden, şifre testleri dahil)
# Kullanım: ./test.sh   (başarıda 0, başarısızlıkta 1 ile çıkar)
# Godot tools/godot.sh ile bulunur (GODOT ortam değişkeni, PATH, İndirilenler, flatpak ...).
D="$(dirname "$(readlink -f "$0")")"
. "$D/tools/godot.sh"
godot_bul "$D" || exit 1
echo "Godot: $(godot_ad)"
TMP=$(mktemp -d "${TMPDIR:-/tmp}/mycity-test.XXXXXX")
PIDLER=""
SONUC=1

temizle() {
	# Arka plandaki yardımcı istemciyi ve test sunucusunu kapat.
	for p in $PIDLER; do kill "$p" 2>/dev/null; done
	if [ -n "$GODOT_FLATPAK" ]; then
		pkill -f "^/app/bin/godot-bin.*test_srv[.]json"
		pkill -f "^/app/bin/godot-bin.*test-yardimci"
	fi
	if [ "$SONUC" -ne 0 ] && [ -n "$(ls -A "$TMP" 2>/dev/null)" ]; then
		mkdir -p "$D/build"
		cp "$TMP"/*.log "$D/build/" 2>/dev/null && echo "Arka plan süreçlerinin logları build/ içine kopyalandı."
	fi
	rm -rf "$TMP"
}
trap temizle EXIT
trap 'exit 1' INT TERM

G() { godot_calistir --headless --path "$D" -- "$@"; }

# Temiz bir klonda (CI gibi) .godot/ yoktur: önce varlıkları içe aktar, yoksa betikler yüklenemez.
if [ ! -d "$D/.godot/imported" ]; then
	echo "== Varlıklar içe aktarılıyor (ilk çalıştırma)"
	godot_calistir --headless --path "$D" --import > "$TMP/import.log" 2>&1
fi

# Ön planda çalıştırır, çıktıyı süzerek canlı gösterir (tamamı $TMP/<ad>.log'a); Godot'nun çıkış kodunu döndürür.
calistir() {
	ad=$1
	desen=$2
	shift 2
	{ G "$@" 2>&1; echo $? > "$TMP/kod"; } | tee "$TMP/$ad.log" | grep -E "$desen"
	return "$(cat "$TMP/kod")"
}

# Yardımcı istemci ekransız ve sınırsız kare hızında bir çekirdeği doldurur; asıl testten CPU çalmasın.
godot_calistir --headless --max-fps 30 --path "$D" -- --test-yardimci > "$TMP/yardimci.log" 2>&1 &
PIDLER="$PIDLER $!"
calistir ev_sahibi "OK|HATA|SONUÇ|poker\]|atlandı" --test-host
kod1=$?
[ "$kod1" -ne 0 ] && echo "HATA  ev sahibi testi başarısız (çıkış $kod1)"
# Test sunucusu ayrı portta çalışır; açık bir oyun sunucusuyla çakışmaz.
G --sunucu --port=7795 --kayit=user://test_srv.json --hizsiz --olaysiz > "$TMP/sunucu.log" 2>&1 &
PIDLER="$PIDLER $!"
sleep 3
calistir istemci "HATA|SONUÇ" --test-istemci --port=7795
kod2=$?
[ "$kod2" -ne 0 ] && echo "HATA  sunucu + istemci testi başarısız (çıkış $kod2)"
if [ "$kod1" -eq 0 ] && [ "$kod2" -eq 0 ]; then
	SONUC=0
	echo "SONUÇ: tüm testler geçti"
fi
exit $SONUC
