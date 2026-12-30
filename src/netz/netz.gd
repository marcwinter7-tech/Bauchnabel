extends Node
## Mitspielen übers Netz (Autoload "Netz"). Allein ist man Gastgeber ohne Verbindung.

signal mitspieler_da(id: int)
signal mitspieler_weg(id: int)
signal beigetreten
signal getrennt(grund: String)

const PORT := 24517

var mitspieler: Array[int] = [1]
var verbunden := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_dazu)
	multiplayer.peer_disconnected.connect(_weg)
	multiplayer.connected_to_server.connect(func() -> void:
		mitspieler = [1, multiplayer.get_unique_id()]
		beigetreten.emit())
	multiplayer.connection_failed.connect(func() -> void: trennen("Keine Verbindung möglich."))
	multiplayer.server_disconnected.connect(func() -> void: trennen("Der Gastgeber hat das Spiel beendet."))

func eigene_id() -> int:
	return multiplayer.get_unique_id() if verbunden else 1

func gastgeber_werden() -> Error:
	var p := ENetMultiplayerPeer.new()
	var e := p.create_server(PORT, int(Spiel.bal.roh["koop"]["max_spieler"]) - 1)
	if e != OK:
		return e
	multiplayer.multiplayer_peer = p
	mitspieler = [1]
	verbunden = true
	return OK

func beitreten(adresse: String) -> Error:
	var p := ENetMultiplayerPeer.new()
	var e := p.create_client(adresse.strip_edges(), PORT)
	if e != OK:
		return e
	multiplayer.multiplayer_peer = p
	verbunden = true
	return OK

func trennen(grund := "") -> void:
	if verbunden and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	verbunden = false
	mitspieler = [1]
	if grund != "":
		getrennt.emit(grund)

func _dazu(id: int) -> void:
	if not mitspieler.has(id):
		mitspieler.append(id)
	mitspieler_da.emit(id)

func _weg(id: int) -> void:
	mitspieler.erase(id)
	mitspieler_weg.emit(id)
