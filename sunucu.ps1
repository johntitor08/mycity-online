# Ekransız (adanmış) sunucu (Windows). Ctrl+C ile kapanır. sunucu.sh'nin karşılığıdır.
# Kullanım: .\sunucu.ps1 [port]   (varsayılan 7777/UDP; tarayıcılar için WebSocket 7778/TCP)
# Ek sunucu bayrakları da verilebilir: .\sunucu.ps1 7777 --kayit=user://baska.json --ws-port=0
param([int]$Port = 7777)
. "$PSScriptRoot\tools\godot.ps1"
$ErrorActionPreference = 'Stop'
$g = Find-Godot
$ek = @($args | Where-Object { $_ -ne '--' })
& $g.Console --headless --path $PSScriptRoot '--' '--sunucu' "--port=$Port" @ek
exit $LASTEXITCODE
