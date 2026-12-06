# Linux/macOS betiklerinin ortak yardımcısı: Godot 4.6+ çalıştırılabilir dosyasını bulur (tools/godot.ps1'in karşılığı).
# Kullanım (başka bir sh betiğinin içinden):  . "$D/tools/godot.sh";  godot_bul "$D" || exit 1;  godot_calistir --headless --path "$D" ...
# Sıra: $GODOT  →  PATH'teki godot / godot4  →  repo klasörünün yanı, İndirilenler/Downloads, Masaüstü/Desktop,
# ~/.local/bin, ~/bin, ~/Applications, /opt içinde "Godot_v4.*_linux.*"  →  flatpak (org.godotengine.Godot).
# İlk argüman repo kökü (verilmezse çağıran betiğin klasörü). Bulunanlardan 4.6 ya da üstü olan en yeni sürüm seçilir. Sonuç: GODOT_BIN (dosya yolu) ya da GODOT_FLATPAK=1.

GODOT_EN_AZ=40600   # 4.6.0 → 4*10000 + 6*100 + 0

# "4.6.1.stable..." ya da "Godot_v4.6.1-stable_linux.x86_64" gibi bir metinden karşılaştırılabilir sayı üretir (yoksa boş).
_godot_surum_sayi() {
	printf '%s\n' "$1" | sed -n 's/^[^0-9]*\([0-9][0-9]*\)\.\([0-9][0-9]*\)\(\.\([0-9][0-9]*\)\)\{0,1\}.*/\1 \2 \4/p' | head -n 1 |
		awk 'NF >= 2 { printf "%d\n", $1 * 10000 + $2 * 100 + ($3 == "" ? 0 : $3) }'
}

# Bir dosyanın sürümünü önce adından, olmazsa --version çıktısından okur.
_godot_surum() {
	_ad=$(basename "$1")
	case "$_ad" in
		Godot_v*) _godot_surum_sayi "${_ad#Godot_v}" ;;
		*) _godot_surum_sayi "$("$1" --version 2>/dev/null | head -n 1)" ;;
	esac
}

_godot_surum_yaz() {   # 40601 → 4.6.1
	echo "$(($1 / 10000)).$(($1 / 100 % 100)).$(($1 % 100))"
}

godot_bul() {
	GODOT_BIN=""
	GODOT_FLATPAK=""
	_repo=${1:-$(cd "$(dirname "$(readlink -f "$0")")" && pwd)}
	if [ -n "$GODOT" ]; then
		if [ ! -x "$GODOT" ]; then
			echo "GODOT ortam değişkeni çalıştırılabilir olmayan/bulunamayan bir dosyayı gösteriyor: $GODOT" >&2
			return 1
		fi
		_s=$(_godot_surum "$GODOT")
		if [ -n "$_s" ] && [ "$_s" -lt "$GODOT_EN_AZ" ]; then
			echo "GODOT ortam değişkenindeki Godot $(_godot_surum_yaz "$_s") eski; bu proje Godot $(_godot_surum_yaz $GODOT_EN_AZ) ya da üstünü ister." >&2
			return 1
		fi
		GODOT_BIN=$GODOT
		return 0
	fi
	_adaylar=$(mktemp)
	for _k in godot godot4; do
		command -v "$_k" 2>/dev/null >> "$_adaylar"
	done
	for _yer in "$(dirname "$_repo")" "$HOME/İndirilenler" "$HOME/Downloads" "$HOME/Masaüstü" "$HOME/Desktop" \
		"$HOME/.local/bin" "$HOME/bin" "$HOME/Applications" /opt; do
		[ -d "$_yer" ] || continue
		find "$_yer" -maxdepth 3 -type f -name 'Godot_v4.*_linux.*' ! -name '*.zip' 2>/dev/null >> "$_adaylar"
	done
	_en_iyi=""
	_en_iyi_s=0
	_eski=""
	while IFS= read -r _yol; do
		[ -x "$_yol" ] || continue
		_s=$(_godot_surum "$_yol")
		[ -n "$_s" ] || continue
		if [ "$_s" -lt "$GODOT_EN_AZ" ]; then
			_eski="$_eski
  $_yol ($(_godot_surum_yaz "$_s"))"
		elif [ "$_s" -gt "$_en_iyi_s" ]; then
			_en_iyi=$_yol
			_en_iyi_s=$_s
		fi
	done < "$_adaylar"
	rm -f "$_adaylar"
	# Flatpak sürümü yalnızca daha yenisi bulunamadıysa (ya da hiç dosya yoksa) seçilir.
	if command -v flatpak > /dev/null 2>&1 && flatpak info org.godotengine.Godot > /dev/null 2>&1; then
		_s=$(_godot_surum_sayi "$(flatpak run org.godotengine.Godot --version 2>/dev/null | tail -n 1)")
		if [ -n "$_s" ] && [ "$_s" -ge "$GODOT_EN_AZ" ] && [ "$_s" -gt "$_en_iyi_s" ]; then
			GODOT_FLATPAK=1
			return 0
		elif [ -n "$_s" ] && [ "$_s" -lt "$GODOT_EN_AZ" ]; then
			_eski="$_eski
  flatpak org.godotengine.Godot ($(_godot_surum_yaz "$_s"))"
		fi
	fi
	if [ -n "$_en_iyi" ]; then
		GODOT_BIN=$_en_iyi
		return 0
	fi
	{
		echo "Godot $(_godot_surum_yaz $GODOT_EN_AZ) ya da üstü bulunamadı. https://godotengine.org/download/linux/ adresinden indirip"
		echo "ya İndirilenler / repo klasörünün yanına açın, ya flatpak ile kurun (flatpak install flathub org.godotengine.Godot),"
		echo "ya da yolunu GODOT ortam değişkenine yazın:"
		echo "  export GODOT=/yol/Godot_v4.6-stable_linux.x86_64"
		[ -n "$_eski" ] && echo "Bulunan ama eski kalan sürümler:$_eski"
	} >&2
	return 1
}

# Bulunan Godot'u verilen argümanlarla çalıştırır.
godot_calistir() {
	if [ -n "$GODOT_FLATPAK" ]; then
		flatpak run org.godotengine.Godot "$@"
	else
		"$GODOT_BIN" "$@"
	fi
}

godot_ad() {
	if [ -n "$GODOT_FLATPAK" ]; then echo "flatpak org.godotengine.Godot"; else echo "$GODOT_BIN"; fi
}
