# Otomatik testler (Windows), test.sh'nin karşılığıdır:
#  1) ev sahibi modu (+ ticaret için ikinci oyuncu olarak yardımcı istemci)
#  2) adanmış sunucu + istemci (gerçek ağ üzerinden, şifre testleri dahil)
# Kullanım: .\test.ps1   (başarıda 0, başarısızlıkta 1 ile çıkar)
. "$PSScriptRoot\tools\godot.ps1"
$ErrorActionPreference = 'Stop'
$D = $PSScriptRoot
$g = Find-Godot
$TMP = Join-Path ([IO.Path]::GetTempPath()) "mycity-test-$PID"
New-Item -ItemType Directory -Force -Path $TMP | Out-Null
$arkaPlan = New-Object System.Collections.Generic.List[object]
# Godot çıktısı UTF-8; PowerShell'in "SONUÇ" gibi satırları doğru okuması için konsol kodlamasını geçici değiştiririz.
$eskiKodlama = [Console]::OutputEncoding
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}

function Start-ArkaPlan([string]$ad, [string[]]$oyunArg) {
	# Çıktısı okunmayan ekransız Godot (test.sh'deki "> /dev/null 2>&1 &").
	# Arka plandaki süreçler sınırsız kare hızında bir çekirdeği doldurmasın (asıl testten CPU çalmasın).
	$arg = Format-GodotArgumanlari (@('--headless', '--max-fps', '30', '--path', $D, '--') + $oyunArg)
	$p = Start-Process -FilePath $g.Console -ArgumentList $arg -NoNewWindow -PassThru `
		-RedirectStandardOutput (Join-Path $TMP "$ad.log") -RedirectStandardError (Join-Path $TMP "$ad.err")
	$arkaPlan.Add($p)
}

function Invoke-Test([string]$desen, [string[]]$oyunArg) {
	# Ön planda çalıştırır, stdout'u test.sh'deki grep gibi süzerek canlı gösterir, çıkış kodunu döndürür.
	# 'Stop' kalırsa Windows PowerShell 5.1, Godot'nun stderr'e yazdığı ilk ERROR satırında betiği keser.
	$ErrorActionPreference = 'Continue'
	& $g.Console --headless --path $D '--' @oyunArg 2>$null | ForEach-Object { "$_" } | Where-Object { $_ -match $desen } | Out-Host
	$LASTEXITCODE
}

$sonuc = 1
try {
	Start-ArkaPlan 'yardimci' @('--test-yardimci')
	# İki aşama da her zaman çalışır (test.sh gibi); biri başarısızsa sonuç başarısızdır.
	$kod1 = Invoke-Test 'OK|HATA|SONUÇ|poker\]|atlandı' @('--test-host')
	if ($kod1 -ne 0) { Write-Host "HATA  ev sahibi testi başarısız (çıkış $kod1)" }
	# Test sunucusu ayrı portta çalışır; açık bir oyun sunucusuyla çakışmaz.
	Start-ArkaPlan 'sunucu' @('--sunucu', '--port=7795', '--kayit=user://test_srv.json', '--hizsiz', '--olaysiz')
	Start-Sleep -Seconds 3
	$kod2 = Invoke-Test 'HATA|SONUÇ' @('--test-istemci', '--port=7795')
	if ($kod2 -ne 0) { Write-Host "HATA  sunucu + istemci testi başarısız (çıkış $kod2)" }
	if ($kod1 -eq 0 -and $kod2 -eq 0) { $sonuc = 0; Write-Host 'SONUÇ: tüm testler geçti' }
} finally {
	# test.sh'deki trap: arka plandaki yardımcı istemciyi ve test sunucusunu kapat.
	foreach ($p in $arkaPlan) { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue } }
	if ($sonuc -ne 0 -and (Get-ChildItem $TMP -File -ErrorAction SilentlyContinue)) {
		$build = Join-Path $D 'build'
		New-Item -ItemType Directory -Force -Path $build | Out-Null
		Copy-Item -Path (Join-Path $TMP '*') -Destination $build -ErrorAction SilentlyContinue
		Write-Host 'Arka plan süreçlerinin logları build\ içine kopyalandı.'
	}
	Remove-Item -LiteralPath $TMP -Recurse -Force -ErrorAction SilentlyContinue
	try { [Console]::OutputEncoding = $eskiKodlama } catch {}
}
exit $sonuc
