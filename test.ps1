# Ağ testi (Windows): ekransız sunucu (test modu) + kendi kendine savaşan üç ENet botu ve bir WebSocket botu.
# Botlar görev alır, ganimet toplar, eşya kuşanır, yetenek kullanır, emoji atar; BotIki ile BotDuello
# Mezarlık'ta PvP'de dövüşür. BotBir şifreli hesap açar; yanlış şifre ve şifresiz giriş reddedilir,
# başka cihaz anahtarıyla doğru şifreyle girince ilerleme hesaptan gelir. BotBir, BotWeb'i gruba
# çağırır ve grup sohbetine yazar; botlar sıralamayı ister; gün 40 sn sürer. BotBir Demirci'de eşya
# güçlendirir ve ilk başarımının unvanını /unvan ile seçer; Hazine Goblini 12 sn'de bir belirir.
# test.sh'nin karşılığıdır.
# Kullanım: .\test.ps1   (~100 sn; başarıda 0, başarısızlıkta 1 ile çıkar)
. "$PSScriptRoot\tools\godot.ps1"
$ErrorActionPreference = 'Stop'
$D = $PSScriptRoot
$g = Find-Godot
$PORT = 7826
$WS_PORT = $PORT + 1
$RUN = "t$([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())"   # her çalıştırmada yeni kayıt anahtarları
$KAYIT_DOSYA = Join-Path $env:APPDATA "Godot\app_userdata\Kadim Diyar Online\test_kayit_$PORT.json"
$TMP = Join-Path ([IO.Path]::GetTempPath()) "kadim-test-$RUN"
New-Item -ItemType Directory -Path $TMP | Out-Null
$surecler = New-Object System.Collections.Generic.List[object]
Write-Host "Godot $($g.Version): $($g.Console)"

function Start-Godot([string]$ad, [string[]]$oyunArg) {
	# Ekransız Godot başlatır; stdout ve stderr $TMP\<ad>.log / <ad>.err dosyalarına gider.
	$arg = Format-GodotArgumanlari (@('--headless', '--path', $D, '--') + $oyunArg)
	$basla = Get-Date
	$p = Start-Process -FilePath $g.Console -ArgumentList $arg -NoNewWindow -PassThru `
		-RedirectStandardOutput (Join-Path $TMP "$ad.log") -RedirectStandardError (Join-Path $TMP "$ad.err")
	# Process.StartTime erken kapanan süreçte okunamıyor (PowerShell null döndürür); başlangıcı kendimiz tutarız.
	$p | Add-Member -NotePropertyName Basla -NotePropertyValue $basla
	$surecler.Add($p)
	$p
}

function Wait-Godot($p, [int]$saniye) {
	# test.sh'deki "timeout N" karşılığı: süre başlangıçtan sayılır, dolunca süreç öldürülür.
	$kalan = [int][Math]::Max(0, ($p.Basla.AddSeconds($saniye) - (Get-Date)).TotalMilliseconds)
	if (-not $p.WaitForExit($kalan)) {
		Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
		$p.WaitForExit()
	}
}

function Read-Log([string]$ad) {
	# Godot çıktısı UTF-8; stdout ve stderr birlikte aranır (grep'in 2>&1 ile yakaladığı gibi).
	$metin = ''
	foreach ($uz in 'log', 'err') {
		$f = Join-Path $TMP "$ad.$uz"
		if (Test-Path -LiteralPath $f) { $metin += [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8) + "`n" }
	}
	$metin
}

$FAIL = 0
try {
	$ps = Start-Godot 'sunucu' @('--server', "--port=$PORT", "--kayit=user://test_kayit_$PORT.json", '--test-modu',
		'--boss-sure=8', '--bolge-boss-sure=10', '--gun-suresi=40', '--goblin-sure=12', '--sure=84')
	Start-Sleep -Seconds 3
	$p1 = Start-Godot 'bot1' @('--join=127.0.0.1', "--port=$PORT", '--bot', '--bot-davet=BotWeb', '--name=BotBir', "--key=${RUN}bir", '--sifre=gizli123', '--sure=38')
	$p2 = Start-Godot 'bot2' @('--join=127.0.0.1', "--port=$PORT", '--bot', '--bot-bolge=graveyard', '--bot-pvp', '--name=BotIki', "--key=${RUN}iki", '--sure=38')
	$p4 = Start-Godot 'bot4' @('--join=127.0.0.1', "--port=$PORT", '--bot', '--bot-bolge=graveyard', '--bot-pvp', '--name=BotDuello', "--key=${RUN}duello", '--sure=38')
	$p3 = Start-Godot 'bot3' @("--join=ws://127.0.0.1:$WS_PORT", '--bot', '--bot-bolge=volcano', '--name=BotWeb', "--key=${RUN}web", '--sure=38')
	foreach ($p in $p1, $p2, $p3, $p4) { Wait-Godot $p 55 }
	Start-Sleep -Seconds 2
	$p1c = Start-Godot 'bot1c' @('--join=127.0.0.1', "--port=$PORT", '--bot', '--name=BotBir', "--key=${RUN}bir", '--sifre=yanlis', '--sure=4')
	Wait-Godot $p1c 20
	$p1d = Start-Godot 'bot1d' @('--join=127.0.0.1', "--port=$PORT", '--bot', '--name=botbir', "--key=${RUN}dort", '--sure=4')
	Wait-Godot $p1d 20
	$p1b = Start-Godot 'bot1b' @('--join=127.0.0.1', "--port=$PORT", '--bot', '--name=BotBir', "--key=${RUN}baska", '--sifre=gizli123', '--sure=12')
	Wait-Godot $p1b 40
	Wait-Godot $ps 125

	$log = @{}
	foreach ($ad in 'sunucu', 'bot1', 'bot2', 'bot3', 'bot4', 'bot1b', 'bot1c', 'bot1d') { $log[$ad] = Read-Log $ad }
	function Test-Kontrol([string]$aciklama, [string]$desen, [string]$ad) {
		# -cmatch: grep gibi büyük/küçük harf duyarlı
		if ($log[$ad] -cmatch $desen) { Write-Host "OK    $aciklama" } else { Write-Host "HATA  $aciklama"; $script:FAIL = 1 }
	}
	function Test-Yok([string]$aciklama, [string]$desen, [string]$ad) {
		# Desen logda OLMAMALI.
		if ($log[$ad] -cmatch $desen) { Write-Host "HATA  $aciklama"; $script:FAIL = 1 } else { Write-Host "OK    $aciklama" }
	}
	Test-Kontrol 'sunucu açıldı (UDP)'          "Sunucu $PORT portunda" 'sunucu'
	Test-Kontrol 'sunucu açıldı (WebSocket)'    "WebSocket $WS_PORT portunda" 'sunucu'
	Test-Kontrol 'BotBir sunucuya kaydoldu'     'BotBir oyuna katıldı' 'sunucu'
	Test-Kontrol 'BotIki sunucuya kaydoldu'     'BotIki oyuna katıldı' 'sunucu'
	Test-Kontrol 'BotWeb WebSocket ile kaydoldu' 'BotWeb kaydoldu \(tarayıcı\)' 'sunucu'
	Test-Kontrol 'bot1 bağlandı'                'Sunucuya bağlanıldı' 'bot1'
	Test-Kontrol 'WebSocket botu bağlandı'      'Sunucuya bağlanıldı' 'bot3'
	Test-Kontrol 'başka oyuncunun mesajı istemciye ulaştı' 'BotIki (oyuna katıldı|seviye)|BotWeb (oyuna katıldı|seviye)' 'bot1'
	Test-Kontrol 'başka oyuncunun mesajı WebSocket istemcisine ulaştı' 'BotBir (oyuna katıldı|seviye)|BotIki (oyuna katıldı|seviye)' 'bot3'
	Test-Kontrol 'savaş sunucuda işliyor (seviye/ölüm)' 'seviye [0-9]* oldu|yenik düştü' 'sunucu'
	Test-Kontrol 'tüccardan iksir alındı'       '\[Tüccar\] Bot.* iksir aldı' 'sunucu'
	Test-Kontrol 'görev alındı'                 '\[Görev\] Bot.* aldı' 'sunucu'
	Test-Kontrol 'görev tamamlandı'             '\[Görev\] Bot.* tamamladı' 'sunucu'
	Test-Kontrol 'ganimet düştü'                '\[Ganimet\] Bot' 'sunucu'
	Test-Kontrol 'eşya kuşanıldı'               '\[Kuşan\] Bot' 'sunucu'
	Test-Kontrol 'yetenek kullanıldı (Kasırga)' '\[Yetenek\] Bot.*Kasırga' 'sunucu'
	Test-Kontrol 'diğer oyuncunun hareketi istemciye ulaştı' '\[Senkron\] Bot.* hareket ederken görüldü' 'bot1'
	Test-Kontrol 'diğer oyuncunun hareketi WebSocket istemcisine ulaştı' '\[Senkron\] Bot.* hareket ederken görüldü' 'bot3'
	Test-Kontrol 'çevrimiçi sayısı sunucudan geldi (4 oyuncu)' '\[Çevrimiçi\] 4' 'bot1'
	Test-Kontrol 'emoji diğer oyunculara ulaştı' '\[Emoji\] Bot(Iki|Web|Duello)' 'bot1'
	Test-Kontrol 'PvP açıldı'                   '\[PvP\] BotIki PvP açtı' 'sunucu'
	Test-Kontrol 'PvP düellosu sonuçlandı'      '\[PvP\] Bot(Iki|Duello) yendi' 'sunucu'
	Test-Kontrol 'grup kuruldu (ENet + WebSocket)' '\[Grup\] BotWeb gruba katıldı: BotBir, BotWeb' 'sunucu'
	Test-Kontrol 'grup sohbeti grup arkadaşına ulaştı' '\[Sohbet\] \[Grup\] BotBir: Selam grup' 'bot3'
	Test-Yok 'grup sohbeti grup dışına sızmadı' '\[Grup\] BotBir:' 'bot2'
	Test-Kontrol 'sıralama tablosu geldi'       '\[Sıralama\] 1\. ' 'bot1'
	Test-Kontrol 'gece/gündüz duyurusu istemciye ulaştı' 'Gece çöktü|Gün doğdu' 'bot1'
	Test-Kontrol 'boss duyurusu istemciye ulaştı' 'Kadim Dev .* uyandı' 'bot1'
	Test-Kontrol "portal: Mezarlık'a geçildi"   '\[Bölge\] BotIki → Unutulmuş Mezarlık' 'sunucu'
	Test-Kontrol "portal: Volkan'a geçildi (WebSocket botu)" '\[Bölge\] BotWeb → Kızıl Volkan' 'sunucu'
	Test-Kontrol "Mezarlık'ta canavar avlandı"  '\[Av\] .*\(Unutulmuş Mezarlık\)' 'sunucu'
	Test-Kontrol "Ejderha Volkan'da uyandı"     '\[Boss\] Ejderha' 'sunucu'
	Test-Kontrol 'marketten eşya alındı'        '\[Market\] Bot.* aldı' 'sunucu'
	Test-Kontrol "Demirci'de eşya güçlendirildi" '\[Demirci\] BotBir: .* (başarılı|başarısız)' 'sunucu'
	Test-Kontrol 'başarım açıldı'               '\[Başarım\] Bot.*: Çaylak' 'sunucu'
	Test-Kontrol 'başarım duyurusu istemciye ulaştı' 'Başarım: Çaylak' 'bot1'
	Test-Kontrol 'unvan /unvan ile seçildi'     '\[Unvan\] BotBir: Çaylak' 'sunucu'
	Test-Kontrol 'Hazine Goblini belirdi'       '\[Goblin\] belirdi' 'sunucu'
	Test-Kontrol 'goblin duyurusu istemciye ulaştı' 'Hazine Goblini kampın' 'bot1'
	Test-Kontrol 'ayrılma sunucuda görüldü'     'oyundan ayrıldı' 'sunucu'
	Test-Kontrol 'şifreli hesap oluşturuldu'     '\[Hesap\] BotBir oluşturuldu' 'sunucu'
	Test-Kontrol 'yanlış şifre reddedildi'      '\[Hesap\] Giriş reddedildi: Şifre yanlış' 'bot1c'
	Test-Kontrol 'hesaplı isim şifresiz alınamadı' '\[Hesap\] Giriş reddedildi: .*şifreli bir hesap' 'bot1d'
	Test-Kontrol 'başka cihazdan şifreyle girildi' '\[Hesap\] BotBir giriş yaptı' 'sunucu'
	Test-Kontrol 'ilerleme ve çanta kayıttan geri yüklendi' '\[Kayıt\] BotBir yüklendi: seviye .* eşya' 'sunucu'
	Test-Kontrol 'başarım ve unvan kayıttan geri yüklendi' '\[Kayıt\] BotBir yüklendi: .*başarım [1-9].* unvan Çaylak' 'sunucu'

	$satirlar = $log['sunucu'] -split "\r?\n"
	$satirlar | Where-Object { $_ -match '\[Kayıt\] BotBir yüklendi' } | ForEach-Object { "      $_" }
	"      ganimet sayısı: $(@($satirlar | Where-Object { $_ -match '\[Ganimet\]' }).Count)"
	$satirlar | Where-Object { $_ -match '\[Demirci\]|\[Goblin\]' } | ForEach-Object { "      $_" }
	$satirlar | Where-Object { $_ -match '^\[Yetenek\]' } | ForEach-Object { $_ -replace '^\[Yetenek\] [^:]*: ', '' } |
		Group-Object | Sort-Object Name | ForEach-Object { '      yetenek {0,4} {1}' -f $_.Count, $_.Name }

	$hatalar = foreach ($ad in $log.Keys) { $log[$ad] -split "\r?\n" | Where-Object { $_ -cmatch 'SCRIPT ERROR|Parse Error|^ERROR' } }
	if ($hatalar) {
		$hatalar | ForEach-Object { $_ }
		Write-Host 'HATA  betik hatası var'
		$FAIL = 1
	} else {
		Write-Host 'OK    betik hatası yok'
	}
	if ($FAIL -ne 0) {
		$build = Join-Path $D 'build'
		New-Item -ItemType Directory -Force -Path $build | Out-Null
		Copy-Item -Path (Join-Path $TMP '*') -Destination $build -ErrorAction SilentlyContinue
		Write-Host 'SONUÇ: ağ testi başarısız (loglar build\ içine kopyalandı)'
	} else {
		Write-Host 'SONUÇ: ağ testi geçti'
	}
} finally {
	# test.sh'deki trap: kalan Godot süreçlerini kapat, geçici dosyaları ve test kaydını sil.
	foreach ($p in $surecler) { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue } }
	Remove-Item -LiteralPath $TMP -Recurse -Force -ErrorAction SilentlyContinue
	Remove-Item -LiteralPath $KAYIT_DOSYA -Force -ErrorAction SilentlyContinue
}
exit $FAIL
