# Tanıtım videosunu çeker (Windows): build\teaser\mycity-teaser.mp4 (1920x1080, 30 fps, oyun sesiyle).
# tools/teaser.sh'nin karşılığıdır. Gerekenler: ffmpeg (winget install Gyan.FFmpeg).
. "$PSScriptRoot\godot.ps1"
$ErrorActionPreference = 'Stop'
$D = Split-Path -Parent $PSScriptRoot
$OUT = Join-Path $D 'build\teaser'
$KARE = Join-Path $OUT 'kareler'
$inv = [Globalization.CultureInfo]::InvariantCulture

if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue)) { throw 'ffmpeg bulunamadı. Kurulum: winget install Gyan.FFmpeg (sonra terminali yeniden açın)' }
$g = Find-Godot

Remove-Item -LiteralPath $KARE -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $KARE | Out-Null
$log = Join-Path $OUT 'kayit.log'
$err = Join-Path $OUT 'kayit.err'
$arg = Format-GodotArgumanlari @('--path', $D, '--resolution', '1920x1080', '--fixed-fps', '30',
	'--write-movie', (Join-Path $KARE 'kare.png'), '--', '--teaser')
Start-Process -FilePath $g.Console -ArgumentList $arg -NoNewWindow -Wait -RedirectStandardOutput $log -RedirectStandardError $err | Out-Null
$metin = [IO.File]::ReadAllText($log, [Text.Encoding]::UTF8) + "`n" + [IO.File]::ReadAllText($err, [Text.Encoding]::UTF8)
$metin -split "\r?\n" | Where-Object { $_ -match 'TEASER|SCRIPT ERROR' }

if ($metin -notmatch 'TEASER_BASLA (\d+)') { throw "HATA: TEASER_BASLA satırı yok, $log dosyasına bakın" }
$START = [int]$Matches[1]
if ($metin -notmatch 'TEASER_BITTI (\d+)') { throw "HATA: TEASER_BITTI satırı yok, $log dosyasına bakın" }
$END = [int]$Matches[1]
$SS = ($START / 30).ToString($inv)
$DUR = ($END - $START) / 30
$FADE = ($DUR - 1.2).ToString($inv)

$mp4 = Join-Path $OUT 'mycity-teaser.mp4'
& ffmpeg -y -loglevel error -framerate 30 -start_number $START -i (Join-Path $KARE 'kare%08d.png') `
	-ss $SS -i (Join-Path $KARE 'kare.wav') -t $DUR.ToString($inv) `
	-af "afade=t=in:d=1,afade=t=out:st=${FADE}:d=1.2,loudnorm=I=-16" `
	-c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart `
	-shortest $mp4
if ($LASTEXITCODE -ne 0) { throw 'HATA: ffmpeg kurgusu başarısız' }
Remove-Item -LiteralPath $KARE -Recurse -Force
Get-Item -LiteralPath $mp4 | Select-Object FullName, @{ n = 'MB'; e = { [math]::Round($_.Length / 1MB, 1) } }
