extends MultiplayerPeerExtension
## Sunucu için iki taşıyıcıyı tek eşte birleştirir: masaüstü oyuncular ENet (UDP), tarayıcı oyuncuları
## WebSocket (TCP) ile bağlanır; oyunun geri kalanı tek bir MultiplayerPeer görür.
## Kimlikler çakışırsa WebSocket tarafındakine yeni bir kimlik verilir (iki yönde çevrilir).

var enet: ENetMultiplayerPeer
var ws: WebSocketMultiplayerPeer

var _queue: Array = []             # [{peer, channel, mode, data}]
var _target := 0
var _mode := TRANSFER_MODE_RELIABLE
var _channel := 0
var _refuse := false
var _ws_out := {}                  # dış kimlik -> ws kimliği
var _ws_in := {}                   # ws kimliği -> dış kimlik
var _enet_ids := {}                # enet kimlikleri


func setup(enet_peer: ENetMultiplayerPeer, ws_peer: WebSocketMultiplayerPeer) -> void:
	enet = enet_peer
	ws = ws_peer
	# Lambda yerine yöntem bağlantısı: lambda bu nesneyi güçlü tutar, çıkışta sızıntı olur.
	enet.peer_connected.connect(_on_enet_connected)
	enet.peer_disconnected.connect(_on_enet_disconnected)
	ws.peer_connected.connect(_on_ws_connected)
	ws.peer_disconnected.connect(_on_ws_disconnected)


func _on_enet_connected(id: int) -> void:
	_enet_ids[id] = true
	peer_connected.emit(id)


func _on_enet_disconnected(id: int) -> void:
	_enet_ids.erase(id)
	peer_disconnected.emit(id)


func _on_ws_connected(wid: int) -> void:
	var out := wid
	while out == 1 or _enet_ids.has(out) or _ws_out.has(out):
		out = randi_range(2, 2147483647)
	_ws_out[out] = wid
	_ws_in[wid] = out
	peer_connected.emit(out)


func _on_ws_disconnected(wid: int) -> void:
	var out: int = _ws_in.get(wid, wid)
	_ws_in.erase(wid)
	_ws_out.erase(out)
	peer_disconnected.emit(out)


func is_web_peer(id: int) -> bool:
	return _ws_out.has(id)


# ------------------------------------------------------------------ MultiplayerPeerExtension

func _poll() -> void:
	enet.poll()
	ws.poll()
	while enet.get_available_packet_count() > 0:
		var pid := enet.get_packet_peer()
		var ch := enet.get_packet_channel()
		var md := enet.get_packet_mode()
		_queue.append({"peer": pid, "channel": ch, "mode": md, "data": enet.get_packet()})
	while ws.get_available_packet_count() > 0:
		var wid := ws.get_packet_peer()
		var ch2 := ws.get_packet_channel()
		var md2 := ws.get_packet_mode()
		_queue.append({"peer": _ws_in.get(wid, wid), "channel": ch2, "mode": md2, "data": ws.get_packet()})


func _get_available_packet_count() -> int:
	return _queue.size()


func _get_packet_script() -> PackedByteArray:
	if _queue.is_empty():
		return PackedByteArray()
	return _queue.pop_front().data


func _get_packet_peer() -> int:
	return _queue[0].peer if not _queue.is_empty() else 0


func _get_packet_channel() -> int:
	return _queue[0].channel if not _queue.is_empty() else 0


func _get_packet_mode() -> TransferMode:
	return _queue[0].mode if not _queue.is_empty() else TRANSFER_MODE_RELIABLE


func _get_max_packet_size() -> int:
	return 1 << 20


## ENet ve WebSocket'in kendi yayını, bağlantısı kapanmakta olan eşe de göndermeye çalışıp hata basar
## (örneğin aynı anda ayrılan iki oyuncudan birinin "ayrıldı" duyurusu ötekine). Bu yüzden yayın da
## eşlere tek tek gönderilir ve açık olmayan bağlantı atlanır; o eş zaten birazdan düşecektir.
func _put_packet_script(buf: PackedByteArray) -> Error:
	enet.transfer_mode = _mode
	enet.transfer_channel = _channel
	if _target > 0:
		if _ws_out.has(_target):
			_send_ws(int(_ws_out[_target]), buf)
		else:
			_send_enet(_target, buf)
		return OK
	var ex := -_target  # 0: herkese, <0: bu eş hariç herkese
	for id: int in _enet_ids:
		if id != ex:
			_send_enet(id, buf)
	for out: int in _ws_out:
		if out != ex:
			_send_ws(int(_ws_out[out]), buf)
	return OK


func _send_enet(id: int, buf: PackedByteArray) -> void:
	if not _enet_ids.has(id):
		return
	var p := enet.get_peer(id)
	if p != null and p.get_state() == ENetPacketPeer.STATE_CONNECTED:
		enet.set_target_peer(id)
		enet.put_packet(buf)


func _send_ws(wid: int, buf: PackedByteArray) -> void:
	if not _ws_in.has(wid):
		return
	var p := ws.get_peer(wid)
	if p != null and p.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.set_target_peer(wid)
		ws.put_packet(buf)


func _set_target_peer(peer: int) -> void:
	_target = peer


func _set_transfer_mode(mode: TransferMode) -> void:
	_mode = mode


func _get_transfer_mode() -> TransferMode:
	return _mode


func _set_transfer_channel(ch: int) -> void:
	_channel = ch


func _get_transfer_channel() -> int:
	return _channel


func _get_unique_id() -> int:
	return 1


func _is_server() -> bool:
	return true


func _is_server_relay_supported() -> bool:
	return false


func _get_connection_status() -> ConnectionStatus:
	return CONNECTION_CONNECTED


func _set_refuse_new_connections(enable: bool) -> void:
	_refuse = enable
	enet.refuse_new_connections = enable
	ws.refuse_new_connections = enable


func _is_refusing_new_connections() -> bool:
	return _refuse


func _disconnect_peer(peer: int, force: bool) -> void:
	if _ws_out.has(peer):
		ws.disconnect_peer(int(_ws_out[peer]), force)
	else:
		enet.disconnect_peer(peer, force)


func _close() -> void:
	enet.close()
	ws.close()
	_queue.clear()
	_ws_out.clear()
	_ws_in.clear()
	_enet_ids.clear()
