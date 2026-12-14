extends RefCounted
## Başarımlar ve unvanlar. Her başarım açılınca adı unvan olarak seçilebilir (K penceresi ya da
## /unvan komutu); seçilen unvan herkese oyuncunun adının üstünde görünür.
## Kontrol sunucuda yapılır (player.gd server_check_achievements / server_unlock).

## id -> [unvan, açıklama, herkese duyurulsun mu]
const LIST := {
	"ilk_kan": ["Çaylak", "İlk canavarını avla.", false],
	"avci": ["Avcı", "100 canavar avla.", false],
	"kiyici": ["Canavar Kıyıcı", "1000 canavar avla.", true],
	"seviye10": ["Kahraman", "Seviye 10'a ulaş.", false],
	"seviye25": ["Efsane", "Seviye 25'e ulaş.", true],
	"gezgin": ["Diyar Gezgini", "Beş bölgenin hepsine ayak bas.", false],
	"kahin": ["Kâhin'in Gözdesi", "Kâhin'in 10 görevini tamamla.", false],
	"dev": ["Dev Yıkan", "Kadim Dev'in yenildiği savaşta bulun.", true],
	"ejder": ["Ejderha Avcısı", "Ejderha'nın yenildiği savaşta bulun.", true],
	"kraken": ["Derinlerin Efendisi", "Kraken'in yenildiği savaşta bulun.", true],
	"goblin": ["Hazine Avcısı", "Bir Hazine Goblini yakala.", true],
	"duellocu": ["Düellocu", "PvP'de 10 kez kazan.", true],
	"demirci": ["Usta Demirci", "Bir eşyayı Demirci'de +5'e çıkar.", false],
	"kusursuz": ["Kusursuz", "Bir eşyayı +7'ye çıkar.", true],
}
const ORDER := ["ilk_kan", "avci", "kiyici", "seviye10", "seviye25", "gezgin", "kahin",
	"dev", "ejder", "kraken", "goblin", "duellocu", "demirci", "kusursuz"]
## Boss/özel canavar türü -> başarım
const BY_KILL := {"boss": "dev", "dragon": "ejder", "kraken": "kraken", "goblin": "goblin"}


static func title_of(id: String) -> String:
	return LIST[id][0] if LIST.has(id) else ""


## Unvan adından (büyük/küçük harf ve Türkçe i/ı farkı gözetmeden) başarım kimliği; yoksa "".
static func id_by_title(text: String) -> String:
	var want := _fold(text)
	for id in ORDER:
		if _fold(LIST[id][0]) == want or id == want:
			return id
	return ""


static func _fold(t: String) -> String:
	return t.strip_edges().replace("İ", "i").replace("I", "ı").to_lower().replace("ı", "i").replace("â", "a")


## Kayıttan gelen listeyi doğrular.
static func sanitize(value) -> Array:
	var out: Array = []
	if value is Array:
		for v in value:
			if v is String and LIST.has(v) and not v in out:
				out.append(v)
	return out
