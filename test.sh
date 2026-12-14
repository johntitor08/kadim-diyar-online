#!/bin/sh
# Ağ testi: ekransız sunucu (test modu) + kendi kendine savaşan üç ENet botu ve bir WebSocket botu.
# BotIki ile BotDuello Mezarlık'ta PvP açıp birbirleriyle de dövüşür; botlar ara ara emoji atar.
# Botlar görev alır, ganimet toplar, eşya kuşanır, yetenek kullanır. BotBir şifreli hesap açar;
# sonra yanlış şifreyle ve şifresiz girişin reddedildiği, ardından başka bir cihaz anahtarıyla
# doğru şifreyle girince ilerlemenin ve çantanın hesaptan geldiği doğrulanır.
# BotBir, BotWeb'i gruba çağırır (WebSocket botu kabul eder) ve grup sohbetine yazar; botlar
# sıralama tablosunu ister. Sunucuda gün 40 sn sürer, gece/gündüz duyurusu da denetlenir.
# BotBir marketten sonra Demirci'de kuşandığı eşyayı güçlendirir; ilk başarımında /unvan ile unvanını
# seçer (kayıttan geri gelir). Hazine Goblini 12 sn'de bir çayırda belirir.
D="$(dirname "$(readlink -f "$0")")"
G="flatpak run org.godotengine.Godot --headless --path $D"
PORT=7826
WS_PORT=$((PORT + 1))
RUN="t$(date +%s)"   # her çalıştırmada yeni kayıt anahtarları
KAYIT_DOSYA="$HOME/.var/app/org.godotengine.Godot/data/godot/app_userdata/Kadim Diyar Online/test_kayit_$PORT.json"
TMP="$(mktemp -d)"
trap 'pkill -f "^/app/bin/godot-bin.*--port=$PORT"; pkill -f "^/app/bin/godot-bin.*127.0.0.1:$WS_PORT"; rm -rf "$TMP"; rm -f "$KAYIT_DOSYA"' EXIT

timeout 125 $G -- --server --port=$PORT --kayit=user://test_kayit_$PORT.json --test-modu --boss-sure=8 --bolge-boss-sure=10 --gun-suresi=40 --goblin-sure=12 --sure=84 > "$TMP/sunucu.log" 2>&1 &
PS=$!
sleep 3
timeout 55 $G -- --join=127.0.0.1 --port=$PORT --bot --bot-davet=BotWeb --name=BotBir --key=${RUN}bir --sifre=gizli123 --sure=38 > "$TMP/bot1.log" 2>&1 &
P1=$!
timeout 55 $G -- --join=127.0.0.1 --port=$PORT --bot --bot-bolge=graveyard --bot-pvp --name=BotIki --key=${RUN}iki --sure=38 > "$TMP/bot2.log" 2>&1 &
P2=$!
timeout 55 $G -- --join=127.0.0.1 --port=$PORT --bot --bot-bolge=graveyard --bot-pvp --name=BotDuello --key=${RUN}duello --sure=38 > "$TMP/bot4.log" 2>&1 &
P4=$!
timeout 55 $G -- --join=ws://127.0.0.1:$WS_PORT --bot --bot-bolge=volcano --name=BotWeb --key=${RUN}web --sure=38 > "$TMP/bot3.log" 2>&1 &
P3=$!
wait $P1 $P2 $P3 $P4
sleep 2
timeout 20 $G -- --join=127.0.0.1 --port=$PORT --bot --name=BotBir --key=${RUN}bir --sifre=yanlis --sure=4 > "$TMP/bot1c.log" 2>&1
timeout 20 $G -- --join=127.0.0.1 --port=$PORT --bot --name=botbir --key=${RUN}dort --sure=4 > "$TMP/bot1d.log" 2>&1
timeout 40 $G -- --join=127.0.0.1 --port=$PORT --bot --name=BotBir --key=${RUN}baska --sifre=gizli123 --sure=12 > "$TMP/bot1b.log" 2>&1
wait $PS

FAIL=0
kontrol() { # kontrol <açıklama> <desen> <dosya>
	if grep -q "$2" "$3"; then echo "OK    $1"; else echo "HATA  $1"; FAIL=1; fi
}
kontrol_yok() { # kontrol_yok <açıklama> <olmaması gereken desen> <dosya>
	if grep -q "$2" "$3"; then echo "HATA  $1"; FAIL=1; else echo "OK    $1"; fi
}
kontrol "sunucu açıldı (UDP)"          "Sunucu $PORT portunda" "$TMP/sunucu.log"
kontrol "sunucu açıldı (WebSocket)"    "WebSocket $WS_PORT portunda" "$TMP/sunucu.log"
kontrol "BotBir sunucuya kaydoldu"     "BotBir oyuna katıldı"  "$TMP/sunucu.log"
kontrol "BotIki sunucuya kaydoldu"     "BotIki oyuna katıldı"  "$TMP/sunucu.log"
kontrol "BotWeb WebSocket ile kaydoldu" "BotWeb kaydoldu (tarayıcı)" "$TMP/sunucu.log"
kontrol "bot1 bağlandı"                "Sunucuya bağlanıldı"   "$TMP/bot1.log"
kontrol "WebSocket botu bağlandı"      "Sunucuya bağlanıldı"   "$TMP/bot3.log"
kontrol "başka oyuncunun mesajı istemciye ulaştı" "BotIki \(oyuna katıldı\|seviye\)\|BotWeb \(oyuna katıldı\|seviye\)" "$TMP/bot1.log"
kontrol "başka oyuncunun mesajı WebSocket istemcisine ulaştı" "BotBir \(oyuna katıldı\|seviye\)\|BotIki \(oyuna katıldı\|seviye\)" "$TMP/bot3.log"
kontrol "savaş sunucuda işliyor (seviye/ölüm)" "seviye [0-9]* oldu\|yenik düştü" "$TMP/sunucu.log"
kontrol "tüccardan iksir alındı"       "\[Tüccar\] Bot.* iksir aldı" "$TMP/sunucu.log"
kontrol "görev alındı"                 "\[Görev\] Bot.* aldı"  "$TMP/sunucu.log"
kontrol "görev tamamlandı"             "\[Görev\] Bot.* tamamladı" "$TMP/sunucu.log"
kontrol "ganimet düştü"                "\[Ganimet\] Bot"       "$TMP/sunucu.log"
kontrol "eşya kuşanıldı"               "\[Kuşan\] Bot"         "$TMP/sunucu.log"
kontrol "yetenek kullanıldı (Kasırga)" "\[Yetenek\] Bot.*Kasırga" "$TMP/sunucu.log"
kontrol "diğer oyuncunun hareketi istemciye ulaştı" "\[Senkron\] Bot.* hareket ederken görüldü" "$TMP/bot1.log"
kontrol "diğer oyuncunun hareketi WebSocket istemcisine ulaştı" "\[Senkron\] Bot.* hareket ederken görüldü" "$TMP/bot3.log"
kontrol "çevrimiçi sayısı sunucudan geldi (4 oyuncu)" "\[Çevrimiçi\] 4" "$TMP/bot1.log"
kontrol "emoji diğer oyunculara ulaştı" "\[Emoji\] Bot\(Iki\|Web\|Duello\)" "$TMP/bot1.log"
kontrol "PvP açıldı"                   "\[PvP\] BotIki PvP açtı" "$TMP/sunucu.log"
kontrol "PvP düellosu sonuçlandı"      "\[PvP\] Bot\(Iki\|Duello\) yendi" "$TMP/sunucu.log"
kontrol "grup kuruldu (ENet + WebSocket)" "\[Grup\] BotWeb gruba katıldı: BotBir, BotWeb" "$TMP/sunucu.log"
kontrol "grup sohbeti grup arkadaşına ulaştı" "\[Sohbet\] \[Grup\] BotBir: Selam grup" "$TMP/bot3.log"
kontrol_yok "grup sohbeti grup dışına sızmadı" "\[Grup\] BotBir:" "$TMP/bot2.log"
kontrol "sıralama tablosu geldi"       "\[Sıralama\] 1\. " "$TMP/bot1.log"
kontrol "gece/gündüz duyurusu istemciye ulaştı" "Gece çöktü\|Gün doğdu" "$TMP/bot1.log"
kontrol "boss duyurusu istemciye ulaştı" "Kadim Dev .* uyandı" "$TMP/bot1.log"
kontrol "portal: Mezarlık'a geçildi"   "\[Bölge\] BotIki → Unutulmuş Mezarlık" "$TMP/sunucu.log"
kontrol "portal: Volkan'a geçildi (WebSocket botu)" "\[Bölge\] BotWeb → Kızıl Volkan" "$TMP/sunucu.log"
kontrol "Mezarlık'ta canavar avlandı"  "\[Av\] .*(Unutulmuş Mezarlık)" "$TMP/sunucu.log"
kontrol "Ejderha Volkan'da uyandı"     "\[Boss\] Ejderha" "$TMP/sunucu.log"
kontrol "marketten eşya alındı"        "\[Market\] Bot.* aldı" "$TMP/sunucu.log"
kontrol "Demirci'de eşya güçlendirildi" "\[Demirci\] BotBir: .* \(başarılı\|başarısız\)" "$TMP/sunucu.log"
kontrol "başarım açıldı"               "\[Başarım\] Bot.*: Çaylak" "$TMP/sunucu.log"
kontrol "başarım duyurusu istemciye ulaştı" "Başarım: Çaylak" "$TMP/bot1.log"
kontrol "unvan /unvan ile seçildi"     "\[Unvan\] BotBir: Çaylak" "$TMP/sunucu.log"
kontrol "Hazine Goblini belirdi"       "\[Goblin\] belirdi" "$TMP/sunucu.log"
kontrol "goblin duyurusu istemciye ulaştı" "Hazine Goblini kampın" "$TMP/bot1.log"
kontrol "ayrılma sunucuda görüldü"     "oyundan ayrıldı"       "$TMP/sunucu.log"
kontrol "şifreli hesap oluşturuldu"     "\[Hesap\] BotBir oluşturuldu" "$TMP/sunucu.log"
kontrol "yanlış şifre reddedildi"      "\[Hesap\] Giriş reddedildi: Şifre yanlış" "$TMP/bot1c.log"
kontrol "hesaplı isim şifresiz alınamadı" "\[Hesap\] Giriş reddedildi: .*şifreli bir hesap" "$TMP/bot1d.log"
kontrol "başka cihazdan şifreyle girildi" "\[Hesap\] BotBir giriş yaptı" "$TMP/sunucu.log"
kontrol "ilerleme ve çanta kayıttan geri yüklendi" "\[Kayıt\] BotBir yüklendi: seviye .* eşya" "$TMP/sunucu.log"
kontrol "başarım ve unvan kayıttan geri yüklendi" "\[Kayıt\] BotBir yüklendi: .*başarım [1-9].* unvan Çaylak" "$TMP/sunucu.log"
grep -h "\[Kayıt\] BotBir yüklendi" "$TMP/sunucu.log" | sed 's/^/      /'
grep -hc "\[Ganimet\]" "$TMP/sunucu.log" | sed 's/^/      ganimet sayısı: /'
grep -h "\[Demirci\]\|\[Goblin\]" "$TMP/sunucu.log" | sed 's/^/      /'
grep -h "\[Yetenek\]" "$TMP/sunucu.log" | sed 's/^\[Yetenek\] [^:]*: //' | sort | uniq -c | sed 's/^/      yetenek /'
if grep -hE "SCRIPT ERROR|Parse Error|^ERROR" "$TMP"/*.log; then
	echo "HATA  betik hatası var"
	FAIL=1
else
	echo "OK    betik hatası yok"
fi
if [ "$FAIL" -ne 0 ]; then
	cp "$TMP"/*.log "$D/build/" 2>/dev/null
	echo "SONUÇ: ağ testi başarısız (loglar build/ içine kopyalandı)"
	exit 1
fi
echo "SONUÇ: ağ testi geçti"
