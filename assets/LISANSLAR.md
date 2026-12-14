# Hazır assetler ve lisansları

`arayuz/ikonlar/` dışındaki tüm dosyalar **CC0 (kamu malı)** lisanslıdır: ticari kullanım dahil serbest,
atıf zorunlu değil. İndirme tarihi: 2026-12-13, kaynak: OpenGameArt.org.

**`arayuz/ikonlar/` CC BY 3.0'dır: oyun sayfasında ve dağıtımda atıf ZORUNLU** (aşağıdaki ikon tablosu).

| Klasör | Paket | Yapımcı | Kaynak |
|---|---|---|---|
| karakterler/toon_characters | Toon Characters 1 | Kenney | https://opengameart.org/content/toon-characters-1 |
| karakterler/monster_builder | Monster Builder Pack | Kenney | https://opengameart.org/content/monster-builder-pack |
| ortam/medieval_rts | Medieval RTS | Kenney | https://opengameart.org/content/medieval-rts-120 |
| ortam/foliage | Foliage Pack | Kenney | https://opengameart.org/content/foliage-pack-100x |
| ortam/tower_defense | Tower Defense (top-down) | Kenney | https://opengameart.org/content/tower-defense-top-down |
| arayuz/ui_pack | UI Pack | Kenney | https://opengameart.org/content/ui-pack |
| arayuz/ui_pack_rpg | UI Pack: RPG Extension | Kenney | https://opengameart.org/content/ui-pack-rpg-extension |
| arayuz/fantasy_borders | Fantasy UI Borders | Kenney | https://opengameart.org/content/fantasy-ui-borders |
| arayuz/game_icons | Game Icons | Kenney | https://opengameart.org/content/game-icons |
| efekt/particles | Particle Pack | Kenney | https://opengameart.org/content/particle-pack-80-sprites |
| ses/rpg_kenney | 50 RPG Sound Effects | Kenney | https://opengameart.org/content/50-rpg-sound-effects |
| ses/arayuz | Interface Sounds | Kenney | https://opengameart.org/content/interface-sounds |
| ses/jingles | 85 Short Music Jingles | Kenney | https://opengameart.org/content/85-short-music-jingles |
| ses/rpg_sound_pack | RPG Sound Pack | artisticdude | https://opengameart.org/content/rpg-sound-pack |
| muzik/kamp_town_theme.mp3 | Town Theme RPG | cynicmusic | https://opengameart.org/content/town-theme-rpg |
| muzik/cayir_field_of_dreams.mp3 | The Field Of Dreams | pauliuw | https://opengameart.org/content/the-field-of-dreams |
| muzik/mezarlik_creepy_forest.ogg | Creepy Forest (F) | haeldb | https://opengameart.org/content/creepy-forest-f |
| muzik/volkan_cave_theme.ogg | Cave Theme | haeldb | https://opengameart.org/content/cave-theme |
| muzik/boss_battle_theme_a.mp3 | Battle Theme A | cynicmusic | https://opengameart.org/content/battle-theme-a |

Ham zip'ler `assets/_indirilen/` içinde durur (`.gdignore` ile Godot'a, `.gitignore` ile git'e kapalı).
Vektör (SVG/SWF), Retina/@2x kopyaları ve Unity örnekleri ayıklanmadı.

## Oyunda kullanılan sprite'lar

Seçimler `scripts/sprites.gd`, `scripts/look.gd` ve `scripts/monsters.gd` içindedir. Kullanılan görsellerin içe aktarımında mipmap açıktır (küçültülerek çizilirler).

- `ortam/foliage/PNG/Default_size`: ağaç, kaya, ölü ağaç, karlı çam, karlı kaya, bazalt (koyulaştırılmış kaya);
  çayırdaki çalı, çiçek ve ot süsleri.
- `ortam/medieval_rts/PNG/Default_size/Structure`: kampın çevresindeki evler.
- `karakterler/toon_characters/{Female,Male}_{adventurer,person}/PNG/Poses`: oyuncu karakterleri (`scripts/look.gd`).
- `karakterler/monster_builder/PNG/Default`: parçalardan birleşen 7 canavar (`scripts/monsters.gd`).
- `karakterler/blender_canavarlar`: projenin kendi üretimi, hazır paket değil. Kurt, Kar Kurdu, Zombi, İskelet Okçu,
  Hayalet, Dev Yengeç, Korsan, Ejderha ve Kraken; `tools/make_monsters.py` Blender'da modelleyip render eder
  (`blender -b --factory-startup -P tools/make_monsters.py -- [tür ...]`).
  Kurt ve Kar Kurdu kareleri hazır bir low-poly kurt modelinden (iskeletli, animasyonlu `.blend`) render edilir.
  **Modelin kaynağı ve lisansı henüz doğrulanmadı;** model dosyası repoda değildir, betik onu git'e kapalı
  `assets/_indirilen/modeller/wolf_lowpoly.blend` yolundan okur (yoksa kodla kurulan kurdu kullanır).

Dışa aktarım (`export_presets.cfg`) yalnızca bu klasörleri alır; paketlerin geri kalanı oyuna girmez.

## Arayüz teması

`arayuz/tema.res`, Kenney "Fantasy UI Borders" maskelerinin oyunun renklerine boyanmış hâlidir (CC0).
`tools/make_ui_theme.gd` ile yeniden üretilir; renkler o dosyanın başındadır.

## İkonlar: game-icons.net (CC BY 3.0)

Kaynak: https://game-icons.net — lisans: https://creativecommons.org/licenses/by/3.0/
Siyah arka plan kaldırıldı, renk oyunda verilir.

| Dosya | İkon | Yazar |
|---|---|---|
| kasirga.svg | Whirlwind | Lorc |
| atilma.svg | Sprint | Lorc |
| sifa.svg | Heart plus | Zeromancer |
| iksir.svg | Health potion | Delapouite |
| kilic.svg | Broadsword | Lorc |
| zirh.svg | Breastplate | Lorc |
| altin.svg | Two coins | Delapouite |
| canta.svg | Knapsack | Lorc |
| gorev.svg | Scroll unfurled | Lorc |

Atıf metni (oyun sayfasına): *İkonlar: Lorc, Delapouite ve Zeromancer — game-icons.net, CC BY 3.0.*
