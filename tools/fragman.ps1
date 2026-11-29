# Fragmanı kaydeder (Windows): oyun --fragman kipinde Godot'nun film kaydıyla (sabit 30 fps, 1920x1080) çalışır,
# ardından üretilen müzik oyun sesleriyle karıştırılıp MP4'e (H.264 + AAC) dönüştürülür. fragman.sh'nin karşılığıdır.
# Gerekenler: ffmpeg + ffprobe (winget install Gyan.FFmpeg), Python 3 + numpy + scipy (py -m pip install numpy scipy).
# Çıktı: build\fragman\kadim-diyar-fragman.mp4
. "$PSScriptRoot\godot.ps1"
$ErrorActionPreference = 'Stop'
$D = Split-Path -Parent $PSScriptRoot
$OUT = Join-Path $D 'build\fragman'

foreach ($arac in 'ffmpeg', 'ffprobe') {
	if (-not (Get-Command $arac -ErrorAction SilentlyContinue)) { throw "$arac bulunamadı. Kurulum: winget install Gyan.FFmpeg (sonra terminali yeniden açın)" }
}
$python = @()
if (Get-Command py -ErrorAction SilentlyContinue) { $python = @('py', '-3') }
elseif (Get-Command python -ErrorAction SilentlyContinue) { $python = @('python') }
else { throw 'Python 3 bulunamadı. Kurulum: winget install Python.Python.3.12, ardından: py -m pip install numpy scipy' }
$g = Find-Godot

New-Item -ItemType Directory -Force -Path $OUT | Out-Null
Remove-Item -LiteralPath (Join-Path $OUT 'ham.avi'), (Join-Path $OUT 'ham.wav') -ErrorAction SilentlyContinue
$ham = Join-Path $OUT 'ham.avi'
$kayitLog = Join-Path $OUT 'kayit.log'
$kayitErr = Join-Path $OUT 'kayit.err'

Write-Host '== Oyun içi kayıt (birkaç dakika sürebilir)'
$arg = Format-GodotArgumanlari @('--path', $D, '--write-movie', $ham, '--fixed-fps', '30', '--resolution', '1920x1080', '--', '--fragman')
Start-Process -FilePath $g.Console -ArgumentList $arg -NoNewWindow -Wait `
	-RedirectStandardOutput $kayitLog -RedirectStandardError $kayitErr | Out-Null
$hatalar = Get-Content -LiteralPath $kayitLog, $kayitErr -Encoding UTF8 -ErrorAction SilentlyContinue |
	Where-Object { $_ -match 'SCRIPT ERROR|Parse Error' }
if ($hatalar) { $hatalar; throw 'HATA: kayıtta betik hatası' }
if (-not (Test-Path -LiteralPath $ham)) { throw "HATA: $ham oluşmadı, $kayitLog dosyasına bakın" }

$SURE = (& ffprobe -v error -show_entries format=duration -of csv=p=0 $ham | Select-Object -First 1).Trim()
Write-Host "== Ham kayıt: $SURE sn"

Write-Host '== Müzik'
$muzik = Join-Path $OUT 'muzik.wav'
$pyKomut = $python[0]
$pyArg = @($python | Select-Object -Skip 1) + @((Join-Path $PSScriptRoot 'make_music.py'), $muzik, $SURE)
& $pyKomut @pyArg
if ($LASTEXITCODE -ne 0) { throw 'HATA: müzik üretilemedi (numpy ve scipy kurulu mu? py -m pip install numpy scipy)' }

Write-Host '== Kurgu (müzik + oyun sesi, H.264)'
$mp4 = Join-Path $OUT 'kadim-diyar-fragman.mp4'
& ffmpeg -y -loglevel error -i $ham -i $muzik `
	-filter_complex '[0:a]volume=0.55[oyun];[1:a]volume=0.9[muzik];[oyun][muzik]amix=inputs=2:duration=first:normalize=0[ses]' `
	-map 0:v -map '[ses]' -c:v libx264 -preset medium -crf 19 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart `
	$mp4
if ($LASTEXITCODE -ne 0) { throw 'HATA: ffmpeg kurgusu başarısız' }
Get-Item -LiteralPath $mp4 | Select-Object FullName, @{ n = 'MB'; e = { [math]::Round($_.Length / 1MB, 1) } }
