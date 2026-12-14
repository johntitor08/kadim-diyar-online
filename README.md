# Kadim Diyar Online

Godot 4.6 ile yapılmış, 2D yukarıdan bakışlı çok oyunculu aksiyon RPG.

- **Oyun sayfası ve fragman:** https://johntitor08.github.io/kadim-diyar-online/
- **Tarayıcıda oyna:** https://johntitor08.github.io/kadim-diyar-online/oyna/ (ya da https://johntitortheprog.itch.io/kadim-diyar-online-web)
- **İndir (Windows, Linux):** https://johntitortheprog.itch.io/kadim-diyar-online

## Nasıl oynanır
- **WASD / Ok tuşları** ya da **sağ fare tuşu basılı**: hareket (sağ tıkla imlece doğru yürünür)
- **Fare**: nişan, **Sol tık / Boşluk**: kılıç saldırısı
- **E / Shift / R**: yetenekler (Kasırga, Atılma, Şifa)
- **Q**: iksir iç (azami canın %40'ı, 6 sn bekleme), **B**: kamptaki tüccardan iksir al (30 altın, en çok 5)
- **I**: çanta, **F**: Kâhin'den görev al / teslim et (Demirci'nin yanında: demirci penceresi), **N**: dünya haritası
- **Enter**: sohbet (Esc: iptal), **M**: sesi aç/kapat
- **1–9**: emoji (👋 😀 😂 😍 😢 😡 👍 🔥 🎉), karakterin üstünde balon olarak herkese görünür
- **P**: PvP aç/kapa, **L**: sıralama tablosu, **K**: başarımlar ve unvan, **H**: tuş yardımını aç/kapa
- Sohbette **/grup Ad**: oyuncuyu gruba çağır, **/kabul** / **/red**, **/ayril**, **/g mesaj**: grup sohbeti,
  **/unvan Ad**: unvan seç (**/unvan** açık unvanları listeler, **/unvan yok** kaldırır), **/yardim**: komut listesi

Kamptan uzaklaştıkça canavarlar güçlenir: Balçık → Kurt → Ork.
Bir canavar öldüğünde 600 px yakınındaki herkes XP ve altın kazanır, yani grup halinde oynamak avantajlıdır.
Her seviyede +20 maks. can ve +4 hasar kazanılır. 5 saniye hasar almazsan canın yavaşça dolar.

- **Bölgeler:** Kadim Çayır'daki yol uçlarında portallar var: doğuda **Unutulmuş Mezarlık** (Sv 5+: zombi,
  iskelet okçu, hayalet), kuzeyde **Ebedi Buzul** (Sv 9+: kar kurdu, yeti, buz golemi), güneyde **Kızıl Volkan**
  (Sv 13+: lav balçığı, ateş iblisi, lav gölleri can yakar, boss **Ejderha** ateş püskürür), batıdaki iskeleden
  **Engin Okyanus** (Sv 7+: suda tekneyle gidilir, beş ada; dev yengeç, korsan, açık denizde boss **Kraken**).
  Bölgede oyuncu yoksa canavarlar kaldırılır; bölge boss'ları oyuncu varken 3 dakikada bir uyanır.
- **Harita:** sağ üstte bulunduğun bölgenin mini haritası (engeller, portallar, canavarlar, oyuncular),
  **N** ile tüm bölgeleri gösteren dünya haritası.
- **Market (B):** tüccar iksirin yanında seviyene göre silah ve zırh satar; vitrin 10 dakikada bir yenilenir.
- **Karakter:** menüde 4 karakterden biri seçilir (Kenney Toon Characters); önizleme canlı yürür. Kılıç
  kuşanılan silahın nadirlik rengiyle elde çizilir; nadir ve efsanevi zırh karakterin arkasında hafif parıltı
  olarak görünür. Eski ten/saç/kıyafet kayıtları sabit bir karaktere eşlenir.
  Kuşanılan zırh ve kılıç karakterin üzerinde görünür (nadirliğe göre renk ve parıltı).
- **Ekipman:** canavarlar kılıç ve zırh düşürür (Sıradan / Nadir / Efsanevi). Kılıç hasarı, zırh azami canı
  artırır. Çanta 12 eşya alır; dolarken düşen eşya kendiliğinden satılır. Eşyalar kamptaki tüccara satılır.
- **Demirci:** kampın güneydoğusundaki Demirci'nin yanında **F**: kuşanılan kılıcı ve zırhı +1'den +7'ye kadar
  güçlendirir; her kademe eşyanın gücünü %15 artırır ve adında görünür ("+3 Çelik Kılıç"). Bedel eşyanın
  değeri ve kademesiyle artar; +3'ten sonra şans düşer (%90, %75, %60, %45, %30), tutmazsa yalnızca altın gider,
  eşya bozulmaz. Güçlendirilmiş eşya tüccara daha pahalıya satılır; +6 ve +7 herkese duyurulur.
- **Başarımlar ve unvanlar (K):** 14 başarım (ilk av, 100/1000 canavar, Sv 10/25, beş bölgeyi gezmek,
  10 görev, Kadim Dev/Ejderha/Kraken'in yenildiği savaşta bulunmak, Hazine Goblini yakalamak, 10 PvP
  galibiyeti, +5 ve +7 eşya). Açılan her başarımın adı unvan olarak seçilebilir; unvan herkese adın üstünde
  altın renkle görünür. Büyük başarımlar sohbette duyurulur. Başarımlar ve seçili unvan kayıtta saklanır;
  eski karakterlerin hak ettiği başarımlar ilk girişte kendiliğinden açılır.
- **Hazine Goblini:** çayırda oyuncu varken ~8 dakikada bir, bir oyuncunun yakınında belirir ve duyurulur
  (mini haritada parlayan sarı nokta). Saldırmaz, oyuncudan kaçar, 60 saniye içinde yakalanmazsa kaybolur.
  Yakalayan herkes seviyesine göre bol altın ve kesin bir Nadir (bazen Efsanevi) eşya alır; tek başına
  yetişmek zordur, grupla ya da Atılma ile köşeye sıkıştırmak gerekir.
- **Görevler:** kampın batısındaki Kâhin seviyene göre görev verir ("6 Kurt avla", "Kadim Dev'i yen" gibi).
  Bitince altın, XP ve bir eşya ödülü.
- **Yetenekler:** Kasırga (Sv 3, çevredeki her canavara vurur), Atılma (Sv 5, kısa süre hasar almaz),
  Şifa (Sv 8, yakındaki herkesi iyileştirir).
- **Altın:** canavarlar altın verir (Balçık 5, Kurt 10, Ork 25); yeni karakter 30 altınla başlar.
- **Kadim Dev (boss):** her 4 dakikada bir haritanın bir köşesinde uyanır ve sohbette duyurulur.
  1200 can, vuruşu çevresindeki herkese işler; yenince yakındaki herkes 400 XP, ~300 altın ve kesin bir
  Nadir/Efsanevi eşya alır.
- **Kayıt:** seviye, XP, altın, iksir, çanta, kuşanılan eşyalar, görev ve PvP galibiyetleri sunucuda saklanır;
  aynı bilgisayardan (ya da aynı tarayıcıdan) aynı sunucuya döndüğünde kaldığın yerden devam edersin.
  Şifresiz oyunda kimlik `user://kimlik.cfg` içindeki rastgele anahtardır (isim değiştirmek kaydı etkilemez).
  Sunucu kaydı `user://kayit.json` dosyasına, oyuncu ayrılınca ve 20 saniyede bir yazar.
- **Şifreli hesap:** menüde isimle birlikte şifre girilirse isim o kişiye ait bir hesap olur: ilerleme her
  cihazdan aynı isim ve şifreyle gelir, başkası o ismi kullanamaz, aynı hesap iki kez oyuna giremez. İlk girişte
  hesap açılır ve cihazdaki mevcut ilerleme hesaba taşınır. İstemci şifrenin kendisini değil isimle tuzlanmış
  SHA-256 özetini gönderir; sunucu bunu hesaba özel rastgele tuzla 2000 tur daha özetleyip saklar. 5 yanlış
  denemede hesap 30 sn kilitlenir. "Beni hatırla" açıksa bu cihazda yalnızca özet saklanır. Not: masaüstü
  (ENet/UDP) bağlantısı şifrelenmez; tarayıcı sürümü resmi sunucuya `wss://` (TLS) ile bağlanır.
- **PvP:** **P** ile açılır. İki oyuncunun da PvP'si açıksa ve ikisi de kamp ve bölge girişleri dışındaysa
  birbirine vurabilir (kılıç ve Kasırga; oyuncuya hasar yarıya ölçeklenir). PvP'si açık oyuncunun adı kırmızı,
  ayağının altında kırmızı halka olur. Vuran ve vurulan 10 sn boyunca (güvenli alan dışında) PvP'yi kapatamaz.
  Galibiyetler duyurulur ve sayılır.
- **Grup:** sohbete `/grup Ad` yazınca o oyuncuya kabul/ret kutusu çıkar (en çok 4 kişi). Grup arkadaşları
  aynı bölgedeyse uzakta olsalar da birbirinin avından XP, altın, görev ilerlemesi ve ganimet şansı alır;
  avlayan her grup arkadaşı başına %10 fazla XP verilir. Birbirlerine PvP'de vuramazlar. İsimleri yeşil görünür,
  mini haritada yeşil nokta olurlar; sol taraftaki grup panelinde seviye, can ve başka bölgedeyse bölge yazar.
  `/g mesaj` yalnızca gruba gider (sohbette yeşil). Gruplar oturum boyunca sürer, kaydedilmez.
- **Sıralama (L):** sunucudaki tüm kayıtlı oyuncular ve çevrimiçi misafirler arasında seviye, avlanan canavar
  ve PvP galibiyeti ilk 10'ları; çevrimiçi olanlar yeşil noktalı, sen altın renkle görünürsün.
- **Gün/gece:** oyun içi bir gün 12 dakika sürer (saat sağ üstte). Saat sunucunun saatiyle eşitlendiği için
  herkes aynı anda gece yaşar. Gece 20:00–05:00 arası dünya bölgeye göre kararır (volkan kızıl, buzul mavi),
  kamp ateşi, portallar, lav gölleri ve oyuncuların çevresi ışık saçar; gece canavarlar %25 fazla XP verir.
  Gece çöküşü ve gün doğumu sohbette duyurulur.
- **Emoji:** 1–9 tuşları. Emoji yazı tipi kullanılmaz; 9 simgenin hepsi `scripts/emote_art.gd` içinde kodla
  çizilir ve hafifçe canlandırılır (el sallar, alev titrer, gözyaşı akar), her platformda aynı görünür.
- **Ses ve müzik:** müzik bölgeye, kampa ve yakındaki boss'a göre değişir; efektlerin bir kısmı hazır ses
  dosyası, kalanı kodla sentezlenir (`scripts/sfx.gd`).
- **Arayüz:** proje teması `assets/arayuz/tema.res` (`tools/make_ui_theme.gd` üretir) paneller, düğmeler,
  giriş kutuları, ipuçları ve beceri yuvalarını çizer; onay kutusu, kaydırma çubuğu ve ayraçlar
  `scripts/ui_theme.gd` ile varsayılan temaya eklenir (proje teması önce gelir). İkonlar `assets/arayuz/ikonlar/`.
- **Sprite'lar:** oyuncular, ağaç, kaya, karlı çam, ölü ağaç, kamp evleri ve çayır süsleri hazır Kenney
  sprite'ı (`scripts/look.gd`, `scripts/sprites.gd`). Balçık, Lav Balçığı, Ork, Yeti, Buz Golemi, Ateş İblisi ve
  Kadim Dev Monster Builder parçalarından birleştirilir, yürürken kol ve bacakları oynar (`scripts/monsters.gd`).
  Kurt, Kar Kurdu, Zombi, İskelet Okçu, Hayalet, Dev Yengeç, Korsan, Ejderha ve Kraken Blender'da modellenip
  sprite karesi olarak render edilir (`tools/make_monsters.py`, `scripts/blender_monsters.gd`); NPC'ler kodla çizilir.
- **Hazır assetler ve lisanslar:** `assets/LISANSLAR.md`. İkonlar game-icons.net'ten (Lorc, Delapouite,
  Zeromancer; CC BY 3.0, atıf gerekir); diğer tüm görsel ve sesler CC0 (Kenney, OpenGameArt).
- **Tuşlar** hem fiziksel konumla hem harfle tanımlıdır (farklı klavye düzenlerinde ve tuş kodunu gizleyen
  tarayıcılarda da çalışsın diye). Tarayıcıda oyuna her tıklamada klavye odağı oyun alanına alınır.

## Çok oyunculu
- Hareket sahibinde hesaplanır, sunucuya gönderilir ve sunucu herkese dağıtır (oyuncular birbirini ~0,1 sn
  gecikmeyle görür). Işınlanma ve yeniden doğmada eski konumlar yok sayılır; doğduktan sonra 2 sn hasar alınmaz.
  Çevrimiçi sayısı sunucudan gelir.
- **Bant genişliği:** sunucu bir canavarı ve bir oyuncunun konumunu yalnızca aynı bölgedeki oyunculara gönderir
  (başka bölgedeki oyuncu gizlenir), oyuncunun konumunu kendisine geri göndermez; duran oyuncu konum yollamaz.
  3 oyunculu ölçümde sunucunun gönderdiği veri 44 KB/sn'den ~25 KB/sn'ye indi (`--konum-log` 2 saniyede bir
  `[Bant]` satırı yazar).
- **ENet sıkıştırması:** masaüstü bağlantısının datagramları sıkıştırılır (range coder). Sıkıştırmasız ~1400
  baytlık tam boy datagramlar playit tünelinde yol MTU'suna takılıp sessizce düşüyor, ENet bunları sürekli yeniden
  gönderdiği için o oyuncunun güvenilir kanalı kilitleniyordu (iki oyuncu aynı anda girince sohbet, görev ve
  çağrılar gelmez oluyordu). Sıkıştırmayla en büyük datagram ~1030 bayttan ~365 bayta indi. Benzetim için
  `tools/udp_role.py` büyük datagramları düşüren bir UDP aktarıcısıdır.
- Bir oyuncu **Sunucu Kur (Host)** der, diğerleri onun IP adresini yazıp **Katıl (Join)** der.
- **Resmi sunucu:** `scooter-regs.tun.ply.gg:37826` (menüde hazır yazılı, **Katıl** demek yeter).
  Adres kutusuna `adres:port` yazılabilir; port yazılmazsa yandaki port kutusu kullanılır.
- Sunucunun çalıştığı bilgisayardan oynarken `127.0.0.1` adresine bağlan (tünel üzerinden dolaşma).
- Portlar: **7820/UDP** (ENet, masaüstü) ve **7821/TCP** (WebSocket, tarayıcı). İnternet üzerinden oynamak için
  bu portları modemden yönlendirmek ya da Tailscale/ZeroTier/Radmin VPN gibi bir sanal LAN kullanmak gerekir.
- **Tarayıcı sürümü:** tarayıcılar UDP kullanamadığı için sunucu aynı oyunu WebSocket'ten de açar
  (`scripts/dual_peer.gd`). Resmi sunucuda bu port bir Cloudflare tüneliyle `wss://` adresine açılır; adres her
  yeniden başlatmada değiştiğinden bir gist dosyasına yazılır ve tarayıcı sürümü ("Otomatik") oradan okur
  (`scripts/web_address.gd`). Adres kutusuna `ws://` ya da `wss://` adresi yazılırsa doğrudan ona bağlanılır.

### Komut satırı
```bash
godot --path . -- --host --name=Ali              # sunucu kur ve oyna
godot --path . -- --join=192.168.1.20            # sunucuya katıl
godot --path . -- --join=ws://127.0.0.1:7821     # WebSocket ile katıl (tarayıcının yolu)
godot --headless --path . -- --server            # ekransız (dedicated) sunucu
godot --path . -- --join=127.0.0.1 --bot         # kendi kendine oynayan test botu
godot --path . -- --foto                         # görsel kontrol: user://foto_*.png yazar ve kapanır
```
Sunucu için ek bayraklar: `--kayit=user://baska.json` (kayıt dosyası), `--boss-sure=60` (boss aralığı, sn),
`--bolge-boss-sure=60` (Ejderha/Kraken aralığı, sn), `--goblin-sure=120` (Hazine Goblini aralığı, sn),
`--test-modu` (ganimet şansı 6 kat, görevler 2 canavarlık), `--gun-suresi=60` (oyun içi bir günün saniyesi;
istemcilere girişte bildirilir). Her iki tarafta: `--konum-log` (oyuncu konumlarını zaman damgasıyla yazar; senkron ölçümü için). İstemci için: `--key=abc12345` (kayıt anahtarını
elle ver; diske yazılmaz), `--sifre=gizli` (hesap şifresi), `--bot-pvp` (test botu PvP açıp dövüşür), `--bot-davet=Ad`
(test botu bu oyuncuyu gruba çağırır; botlar çağrıyı kendiliğinden kabul eder), `--saat=22` (saati sabitler).

### Betikler
```bash
./oyna.sh                 # oyunu aç
./sunucu.sh [port]        # ekransız sunucu (varsayılan 7820/UDP + 7821/TCP), Ctrl+C ile kapanır
./test.sh                 # sunucu + üç ENet botu + bir WebSocket botu ile ağ testi (~100 sn)
./deploy/kur.sh           # kalıcı sunucu: systemd kullanıcı servisi "kadim-diyar-sunucu" + tarayıcı tüneli
./tools/fragman.sh        # fragman: oyun içinden 30 fps kayıt + kodla üretilen müzik → build/fragman/*.mp4
```

### Windows (PowerShell)
Aynı betiklerin PowerShell karşılıkları. Godot 4.6+ sırayla `GODOT` ortam değişkeninde, `PATH`'te
(`godot` / `godot4`), repo klasörünün yanında, İndirilenler'de, Masaüstü'nde, Program Files'ta, Scoop'ta
ve Steam'de aranır (`tools/godot.ps1`). Bulunamazsa yolu elle verin: `$env:GODOT = 'C:\...\Godot_v4.6-stable_win64.exe'`.
```powershell
.\oyna.ps1                              # oyunu aç; argümanlar oyuna gider: .\oyna.ps1 --join=127.0.0.1 --name=Ali
.\sunucu.ps1 [port]                     # ekransız sunucu (varsayılan 7820/UDP + 7821/TCP), Ctrl+C ile kapanır
.\test.ps1                              # sunucu + üç ENet botu + bir WebSocket botu ile ağ testi (~100 sn)
.\tools\fragman.ps1                     # fragman (ffmpeg ve Python 3 + numpy + scipy gerekir)
```
Windows'ta sunucunun portlarına başka bilgisayarlardan ulaşılabilmesi için ilk açılışta çıkan Windows Güvenlik
Duvarı uyarısında izin verin. `deploy/` betikleri (systemd servisi ve Cloudflare tüneli) yalnızca Linux içindir.
Betik çalışmazsa bir kereliğine `powershell -ExecutionPolicy Bypass -File .\test.ps1` ile açılabilir.

## Mimari
| Dosya | Görev |
|---|---|
| `scripts/network.gd` (autoload `Network`) | ENet + WebSocket host/join, oyuncu kaydı, kimlik ve görünüm, sürüm denetimi (`VERSION`), sohbet |
| `scripts/dual_peer.gd` | Sunucuda ENet ve WebSocket eşlerini tek `MultiplayerPeer` olarak birleştirir |
| `scripts/web_address.gd` | Tarayıcı sürümü için güncel wss adresini gist'ten okur |
| `scripts/save.gd` | Sunucu tarafı kalıcı kayıt (JSON): oyuncu ilerlemesi ve şifreli hesaplar |
| `scripts/ui_theme.gd` | Ortak arayüz teması (düğme, giriş kutusu, kaydırma çubuğu); açılışta varsayılan temaya uygulanır |
| `scripts/world.gd` | Zemin çizimi, seed ile engel üretimi, `MultiplayerSpawner` ile oyuncu/canavar spawn, kayıt yükleme |
| `scripts/player.gd` | Hareket sahipte (`PosSync`); can/XP/altın/ekipman/görev sunucuda (`StatsSync`); yetenekler ve istekler |
| `scripts/look.gd` | Karakter seçenekleri, poz seçimi ve çizimi (oyun ve menü önizlemesi aynı kodu kullanır) |
| `scripts/monsters.gd`, `scripts/sprites.gd` | Parçalardan birleşen canavar tarifleri; engel, süs ve ev sprite seçimleri |
| `scripts/blender_monsters.gd`, `tools/make_monsters.py` | Blender'da render edilen canavarların kare seçimi ve çizimi; modelleri kuran ve render eden Blender betiği |
| `scripts/items.gd`, `scripts/quests.gd` | Eşya üretimi, değerleri ve görev tabloları |
| `scripts/zones.gd`, `scripts/zone_ground.gd`, `scripts/portal.gd`, `scripts/lava_pool.gd` | Bölgeler, adalar, zemin çizimi, portallar, lav gölleri |
| `scripts/minimap.gd`, `scripts/market_ui.gd`, `scripts/projectile.gd` | Mini harita / dünya haritası, market penceresi, mermi görüntüsü |
| `scripts/party_ui.gd`, `scripts/leaderboard_ui.gd` | Grup paneli ve çağrı kutusu, sıralama tablosu (gruplar ve sohbet komutları `network.gd`'de) |
| `scripts/smith_ui.gd`, `scripts/achievements.gd`, `scripts/achievements_ui.gd` | Demirci penceresi; başarım/unvan tablosu ve K penceresi (denetim `player.gd`'de, sunucuda) |
| `scripts/daynight.gd` | Gün/gece rengi (`CanvasModulate`) ve gece yanan ışıklar |
| `scripts/enemy.gd` | Sunucu otoriteli yapay zeka; istemciler sadece interpolasyon yapıp çizer |
| `scripts/hud.gd`, `scripts/inventory_ui.gd`, `scripts/skillbar.gd` | Oyun içi arayüz, çanta, yetenek çubuğu |
| `scripts/menu.gd`, `scripts/character_creator.gd` | Ana menü ve karakter seçimi |
| `scripts/fx.gd` (autoload `FX`), `scripts/sfx.gd` (autoload `SFX`) | Görsel efektler ve sentezlenen sesler |

NPC'ler, efektler ve emojiler `_draw()` ile kodla çizilir; sprite'lar, sesler ve kaynakları `assets/LISANSLAR.md`'de.
