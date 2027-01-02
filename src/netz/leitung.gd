class_name Leitung
extends MultiplayerAPIExtension
## Godots Netzleitung mit einer Weiche: Solange ein Mitspieler seine Welt noch baut (Netz.laedt), geht ihm nichts zu,
## was sich an Knoten der Welt richtet. Er könnte es nicht zustellen, und den ganzen Stand bekommt er danach sowieso.

var _netz := SceneMultiplayer.new()

func _init() -> void:
	_netz.peer_connected.connect(func(id: int) -> void: peer_connected.emit(id))
	_netz.peer_disconnected.connect(func(id: int) -> void: peer_disconnected.emit(id))
	_netz.connected_to_server.connect(func() -> void: connected_to_server.emit())
	_netz.connection_failed.connect(func() -> void: connection_failed.emit())
	_netz.server_disconnected.connect(func() -> void: server_disconnected.emit())

## Vor dem Mitspielen: Wer anklopft, weist sich aus und gehört erst dazu, wenn beide Seiten ihn hereinlassen.
func einlass(klopft: Callable, zeigt: Callable, gescheitert: Callable) -> void:
	_netz.auth_timeout = 8.0
	_netz.auth_callback = func(id: int, daten: PackedByteArray) -> void:
		var d: Variant = bytes_to_var(daten)
		if d is Dictionary: zeigt.call(id, d)
	_netz.peer_authenticating.connect(klopft)
	_netz.peer_authentication_failed.connect(gescheitert)

func ausweisen(id: int, d: Dictionary) -> void:
	_netz.send_auth(id, var_to_bytes(d))

func hereinlassen(id: int) -> void:
	_netz.complete_auth(id)

func _poll() -> Error:
	return _netz.poll()

func _rpc(an: int, objekt: Object, methode: StringName, werte: Array) -> Error:
	if Netz.laedt.is_empty() or not _in_der_welt(objekt):
		return _netz.rpc(an, objekt, methode, werte)
	if an > 1: # wer gerade selbst gefragt hat, kann die Antwort auch zustellen (Rockos Takt fragt schon beim Aufbauen)
		return OK if Netz.laedt.has(an) and an != _netz.get_remote_sender_id() else _netz.rpc(an, objekt, methode, werte)
	if an == 0 and Netz.laedt.size() == 1: # negativ heißt: alle außer dem
		return _netz.rpc(-Netz.laedt[0], objekt, methode, werte)
	if an == 0:
		var fehler := OK
		for id in _netz.get_peers():
			if not Netz.laedt.has(id):
				fehler = _netz.rpc(id, objekt, methode, werte)
		# bleibt der eigene Aufruf, wenn die Methode ihn vorsieht (call_local)
		var regel: Variant = _regel(objekt as Node, methode)
		if regel is Dictionary and regel.get("call_local", false):
			fehler = _netz.rpc(get_unique_id(), objekt, methode, werte)
		return fehler
	return _netz.rpc(an, objekt, methode, werte)

static func _regel(n: Node, methode: StringName) -> Variant:
	var s := n.get_script() as Script
	var alle: Variant = s.get_rpc_config() if s else null
	return alle.get(methode) if alle is Dictionary else null

static func _in_der_welt(o: Object) -> bool:
	var n := o as Node
	return n != null and n.is_inside_tree() and str(n.get_path()).begins_with("/root/Spielszene")

func _object_configuration_add(objekt: Object, werte: Variant) -> Error:
	return _netz.object_configuration_add(objekt, werte)

func _object_configuration_remove(objekt: Object, werte: Variant) -> Error:
	return _netz.object_configuration_remove(objekt, werte)

func _set_multiplayer_peer(p: MultiplayerPeer) -> void:
	_netz.multiplayer_peer = p

func _get_multiplayer_peer() -> MultiplayerPeer:
	return _netz.multiplayer_peer

func _get_unique_id() -> int:
	return _netz.get_unique_id()

func _get_remote_sender_id() -> int:
	var id := _netz.get_remote_sender_id()
	return Netz.war_gast if id == 1 and Netz.war_gast != 0 else id # allein weiter, nachdem der Gastgeber weg ist: die Welt kennt uns noch unter der alten Nummer

func _get_peer_ids() -> PackedInt32Array:
	return _netz.get_peers()
