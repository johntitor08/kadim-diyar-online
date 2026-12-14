extends CanvasLayer
## Ana menü: karakter oluştur, sunucu kur (host) veya bir sunucuya katıl (join).
## Tarayıcı sürümünde sunucu kurulamaz; resmi sunucunun wss adresi otomatik bulunur.

const CharacterCreator := preload("res://scripts/character_creator.gd")
const WebAddress := preload("res://scripts/web_address.gd")

@onready var name_edit: LineEdit = %NameEdit
@onready var address_edit: LineEdit = %AddressEdit
@onready var port_edit: LineEdit = %PortEdit
@onready var host_button: Button = %HostButton
@onready var join_button: Button = %JoinButton
@onready var status_label: Label = %StatusLabel
var password_edit: LineEdit
var remember_check: CheckBox


func _ready() -> void:
	name_edit.text = Network.local_name
	name_edit.placeholder_text = "Karakterinin adı"
	var creator := CharacterCreator.new()
	name_edit.add_sibling(creator)
	_build_password_row()
	name_edit.text_changed.connect(func(_t: String) -> void: _update_password_hint())
	status_label.text = ""
	var footer := Label.new()
	footer.text = "v%s  •  1–9: emoji  •  P: PvP" % Network.GAME_VERSION
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color(0.7, 0.62, 0.5, 0.8))
	status_label.add_sibling(footer)
	# game-icons.net ikonları CC BY 3.0: dağıtımda atıf zorunlu (assets/LISANSLAR.md)
	var credits := Label.new()
	credits.text = "İkonlar: Lorc, Delapouite, Zeromancer — game-icons.net (CC BY 3.0)\nGörsel ve sesler: Kenney ve OpenGameArt sanatçıları (CC0)"
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.add_theme_font_size_override("font_size", 9)
	credits.add_theme_color_override("font_color", Color(0.7, 0.62, 0.5, 0.55))
	footer.add_sibling(credits)
	if Network.is_web():
		get_node("Center/Panel/VBox/AddressCaption").text = "Sunucu (Otomatik = resmi sunucu)"
		address_edit.text = Network.WEB_AUTO_ADDRESS
		address_edit.tooltip_text = "\"Otomatik\" resmi sunucuyu bulur. Başka bir sunucu için wss:// adresi yaz."
		port_edit.visible = false
		host_button.visible = false
	else:
		address_edit.text = Network.OFFICIAL_ADDRESS
		address_edit.tooltip_text = "Katılmak için sunucu adresi. \"adres:port\" yazılırsa o port kullanılır."
		port_edit.text = str(Network.DEFAULT_PORT)
		port_edit.tooltip_text = "Sunucu kurarken kullanılacak port (adreste port yoksa katılırken de)."
	host_button.pressed.connect(_on_host)
	join_button.pressed.connect(_on_join)
	Network.game_started.connect(func() -> void: visible = false)
	Network.game_ended.connect(_on_game_ended)
	Network.join_failed.connect(_on_join_failed)


## İsmin altına: şifre kutusu + "Beni hatırla". Şifre boşsa eskisi gibi cihaz anahtarıyla oynanır.
func _build_password_row() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	password_edit = LineEdit.new()
	password_edit.secret = true
	password_edit.max_length = 64
	password_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	password_edit.tooltip_text = "Şifre girersen bu isim sana ait bir hesap olur: ilerlemen her cihazdan\n" \
		+ "aynı isim ve şifreyle gelir, başkası bu ismi kullanamaz. Boş bırakırsan misafir olarak\n" \
		+ "oynarsın (ilerleme yalnızca bu cihazda saklanır)."
	password_edit.text_submitted.connect(func(_t: String) -> void: _on_join())
	row.add_child(password_edit)
	remember_check = CheckBox.new()
	remember_check.text = "Beni hatırla"
	remember_check.button_pressed = Network.remember_password
	remember_check.tooltip_text = "Şifre bu cihazda (özet olarak) saklanır; bir dahaki girişte yazman gerekmez."
	remember_check.toggled.connect(func(on: bool) -> void:
		Network.remember_password = on
		if not on and Network.has_saved_password(name_edit.text):
			Network.forget_password()
			_update_password_hint())
	row.add_child(remember_check)
	var caption := Label.new()
	caption.text = "Şifre (isteğe bağlı: hesap için)"
	caption.add_theme_font_size_override("font_size", 13)
	name_edit.add_sibling(caption)
	caption.add_sibling(row)
	_update_password_hint()


func _update_password_hint() -> void:
	if Network.has_saved_password(name_edit.text):
		password_edit.placeholder_text = "••••••  (kayıtlı şifre kullanılacak)"
	else:
		password_edit.placeholder_text = "Boş bırakırsan misafir"


func _port() -> int:
	var p := port_edit.text.to_int()
	return p if p > 0 and p < 65536 else Network.DEFAULT_PORT


func _set_busy(busy: bool) -> void:
	host_button.disabled = busy
	join_button.disabled = busy


func _on_host() -> void:
	var err := Network.host(_port(), name_edit.text, false, password_edit.text)
	if err == ERR_UNAUTHORIZED:
		return  # giriş reddedildi: sebebi game_ended ile durum yazısına geldi
	if err != OK:
		status_label.text = "Sunucu kurulamadı (port kullanımda olabilir). Hata: %s" % error_string(err)


func _on_join() -> void:
	var address := address_edit.text.strip_edges()
	if Network.is_web() and not address.begins_with("ws"):
		status_label.text = "Sunucu adresi alınıyor..."
		_set_busy(true)
		WebAddress.fetch(self, _on_web_address, func(n: int) -> void:
			status_label.text = "Sunucu adresi alınıyor... (%d. deneme)" % n)
		return
	_join(address)


func _on_web_address(address: String) -> void:
	if address.is_empty():
		status_label.text = "Sunucu şu an kapalı görünüyor. Biraz sonra yeniden dene."
		_set_busy(false)
		return
	_join(address)


func _join(address: String) -> void:
	var err := Network.join(address, _port(), name_edit.text, password_edit.text)
	if err != OK:
		status_label.text = "Bağlanılamadı: %s" % error_string(err)
		_set_busy(false)
		return
	status_label.text = "Bağlanılıyor..."
	_set_busy(true)


func _on_join_failed(reason: String) -> void:
	status_label.text = reason
	_set_busy(false)


func _on_game_ended(reason: String) -> void:
	visible = true
	password_edit.text = ""
	_update_password_hint()
	status_label.text = reason
	_set_busy(false)
