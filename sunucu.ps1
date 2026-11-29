# Adanmış (ekransız) sunucuyu başlatır (Windows). Ctrl+C ile kapanır.
# Kullanım: .\sunucu.ps1 [port]   (varsayılan 7820/UDP, WebSocket port + 1 / TCP)
# Ek sunucu bayrakları da verilebilir: .\sunucu.ps1 7820 --test-modu --boss-sure=60
param([int]$Port = 7820)
. "$PSScriptRoot\tools\godot.ps1"
$ErrorActionPreference = 'Stop'
$g = Find-Godot
$ek = @($args | Where-Object { $_ -ne '--' })
& $g.Console --headless --path $PSScriptRoot '--' '--server' "--port=$Port" @ek
exit $LASTEXITCODE
