# Oyunu açar (Windows). Verilen argümanlar oyuna gider.
# Örnek: .\oyna.ps1 --join=127.0.0.1 --name=Ali
. "$PSScriptRoot\tools\godot.ps1"
$ErrorActionPreference = 'Stop'
$g = Find-Godot
# PowerShell '--' işaretini kendisi yutabildiği için oyunun argümanlarından önce biz ekleriz.
$oyun = @($args | Where-Object { $_ -ne '--' })
& $g.Gui --path $PSScriptRoot '--' @oyun
