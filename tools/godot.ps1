# Windows betiklerinin ortak yardımcısı: Godot 4.6+ çalıştırılabilir dosyasını bulur.
# Kullanım (başka bir betiğin içinden):  . "$PSScriptRoot\tools\godot.ps1";  $g = Find-Godot
# Sıra: $env:GODOT  →  PATH'teki godot / godot4  →  repo klasörünün yanı, İndirilenler, Masaüstü,
# Program Files, %LOCALAPPDATA%\Programs, Scoop ve Steam içinde "Godot_v4.*_win64*.exe".
# Dönen nesnede iki yol var: Gui (pencereli oyun için) ve Console (çıktısı okunacak işler için).

$script:GodotEnAz = [version]'4.6'

function Get-GodotSurum([string]$yol) {
	# Önce dosya adından (Godot_v4.6.1-stable_win64.exe), olmazsa --version çıktısından okur.
	$ad = [IO.Path]::GetFileName($yol)
	if ($ad -match '^Godot_v(\d+)\.(\d+)(?:\.(\d+))?') {
		return [version]("{0}.{1}.{2}" -f $Matches[1], $Matches[2], $(if ($Matches[3]) { $Matches[3] } else { 0 }))
	}
	try {
		$cikti = (& $yol --version 2>$null | Select-Object -First 1)
		if ("$cikti" -match '^(\d+)\.(\d+)(?:\.(\d+))?') {
			return [version]("{0}.{1}.{2}" -f $Matches[1], $Matches[2], $(if ($Matches[3]) { $Matches[3] } else { 0 }))
		}
	} catch {}
	return $null
}

function New-GodotSecim([string]$yol, [version]$surum) {
	# Godot_vX_win64.exe ile Godot_vX_win64_console.exe çift gelir; konsol sürümü çıktıyı terminale/dosyaya verir.
	$klasor = [IO.Path]::GetDirectoryName($yol)
	$ad = [IO.Path]::GetFileNameWithoutExtension($yol)
	$gui = $yol
	$konsol = $yol
	if ($ad -like '*_console') {
		$aday = Join-Path $klasor (($ad -replace '_console$', '') + '.exe')
		if (Test-Path -LiteralPath $aday) { $gui = $aday }
	} else {
		$aday = Join-Path $klasor ($ad + '_console.exe')
		if (Test-Path -LiteralPath $aday) { $konsol = $aday }
	}
	[pscustomobject]@{ Gui = $gui; Console = $konsol; Version = $surum }
}

function Find-Godot {
	$adaylar = New-Object System.Collections.Generic.List[string]
	if ($env:GODOT) {
		if (-not (Test-Path -LiteralPath $env:GODOT)) { throw "GODOT ortam değişkeni bulunamayan bir dosyayı gösteriyor: $env:GODOT" }
		$s = Get-GodotSurum $env:GODOT
		if ($s -and $s -lt $script:GodotEnAz) { throw "GODOT ortam değişkenindeki Godot $s eski; bu proje Godot $($script:GodotEnAz) ya da üstünü ister." }
		return New-GodotSecim (Resolve-Path -LiteralPath $env:GODOT).Path $s
	}
	foreach ($komut in 'godot', 'godot4') {
		Get-Command $komut -CommandType Application -ErrorAction SilentlyContinue | ForEach-Object { $adaylar.Add($_.Source) }
	}
	$repo = Split-Path -Parent $PSScriptRoot   # tools\ → repo kökü
	$yerler = @(
		(Split-Path -Parent $repo),
		(Join-Path $env:USERPROFILE 'Downloads'),
		(Join-Path $env:USERPROFILE 'Desktop'),
		$env:ProgramFiles,
		(Join-Path $env:LOCALAPPDATA 'Programs'),
		(Join-Path $env:USERPROFILE 'scoop\apps\godot'),
		(Join-Path ${env:ProgramFiles(x86)} 'Steam\steamapps\common\Godot Engine')
	) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }
	foreach ($yer in $yerler) {
		Get-ChildItem -LiteralPath $yer -Filter 'Godot_v4.*_win64*.exe' -Recurse -Depth 2 -File -ErrorAction SilentlyContinue |
			ForEach-Object { $adaylar.Add($_.FullName) }
	}
	$uygun = $adaylar | Select-Object -Unique | ForEach-Object {
		$s = Get-GodotSurum $_
		if ($s -and $s -ge $script:GodotEnAz) { [pscustomobject]@{ Yol = $_; Surum = $s } }
	} | Sort-Object Surum -Descending | Select-Object -First 1
	if (-not $uygun) {
		$eski = $adaylar | Select-Object -Unique | ForEach-Object { "  $_ ($(Get-GodotSurum $_))" }
		$mesaj = "Godot $($script:GodotEnAz) ya da üstü bulunamadı. https://godotengine.org/download/windows/ adresinden indirip " +
			"ya İndirilenler / repo klasörünün yanına açın ya da yolunu GODOT ortam değişkenine yazın:`n" +
			"  `$env:GODOT = 'C:\yol\Godot_v4.6-stable_win64.exe'"
		if ($eski) { $mesaj += "`nBulunan ama eski kalan sürümler:`n" + ($eski -join "`n") }
		throw $mesaj
	}
	New-GodotSecim $uygun.Yol $uygun.Surum
}

function Format-GodotArgumanlari([string[]]$argumanlar) {
	# Start-Process (Windows PowerShell 5.1) argümanları tırnaklamadan birleştirir; boşluklu olanları biz tırnaklarız.
	($argumanlar | ForEach-Object { if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ } }) -join ' '
}
