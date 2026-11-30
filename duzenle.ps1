# Projeyi Godot düzenleyicisinde açar (Windows). duzenle.sh'nin karşılığıdır.
. "$PSScriptRoot\tools\godot.ps1"
$ErrorActionPreference = 'Stop'
$g = Find-Godot
& $g.Gui --path $PSScriptRoot -e
