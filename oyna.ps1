# Oyunu açar (Windows): menüden "Sunucu Kur ve Oyna" ya da "Sunucuya Katıl". oyna.sh'nin karşılığıdır.
# Verilen argümanlar oyuna gider, örnek: .\oyna.ps1 --test-host
. "$PSScriptRoot\tools\godot.ps1"
$ErrorActionPreference = 'Stop'
$g = Find-Godot
# PowerShell '--' işaretini kendisi yutabildiği için oyunun argümanlarından önce biz ekleriz.
$oyun = @($args | Where-Object { $_ -ne '--' })
& $g.Gui --path $PSScriptRoot '--' @oyun
