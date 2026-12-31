extends Node
## Mitspielen übers Netz (Autoload "Netz"). Allein ist man Gastgeber ohne Verbindung.

signal mitspieler_da(id: int)
signal mitspieler_weg(id: int)
signal beigetreten
signal getrennt(grund: String)
signal sitze_neu

const PORT := 24517
const KENNUNG := "user://kennung"     # daran erkennt der Gastgeber einen Freund wieder, der ein andermal zurückkommt

var mitspieler: Array[int] = [1]
var verbunden := false
var laedt: Array[int] = []       # Mitspieler, deren Welt noch gebaut wird: Was die Welt angeht, bekommen sie erst danach
var _welt_da := false            # die eigene Welt steht
var sitze: Array = [1, 0, 0, 0]  # Netznummer je Platz, 0 = frei. Vergibt der Gastgeber, damit Farben und Plätze bei allen gleich sind
var profile: Dictionary = {}     # Netznummer -> Profil im Spielstand
var _meine := 1                  # die eigene Nummer. Ist der Gastgeber weg, weiß die Leitung sie nicht mehr
var war_gast := 0                # unter dieser Nummer spielt man allein weiter, wenn der Gastgeber weg ist

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_multiplayer(Leitung.new())
	multiplayer.peer_connected.connect(_dazu)
	multiplayer.peer_disconnected.connect(_weg)
	multiplayer.connected_to_server.connect(func() -> void:
		_meine = multiplayer.get_unique_id()
		mitspieler = [1, _meine]
		_anmelden.rpc_id(1, _kennung())
		beigetreten.emit())
	multiplayer.connection_failed.connect(func() -> void: trennen("Keine Verbindung möglich."))
	multiplayer.server_disconnected.connect(func() -> void: trennen("Der Gastgeber hat das Spiel beendet."))

func eigene_id() -> int:
	return _meine if verbunden else war_gast if war_gast != 0 else 1

func platz_von(id: int) -> int:
	return maxi(0, sitze.find(id))

func profil_von(id: int) -> String:
	return "gastgeber" if id == 1 else profile.get(id, "gast%d" % id)

## Zurück im Menü: Ab jetzt ist man wieder der Erste in seinem eigenen Spiel.
func vergessen() -> void:
	_meine = 1
	war_gast = 0
	sitze = [1, 0, 0, 0]
	profile.clear()
	Spiel.profil = "gastgeber"

func gastgeber_werden() -> Error:
	var p := ENetMultiplayerPeer.new()
	var e := p.create_server(PORT, int(Spiel.bal.roh["koop"]["max_spieler"]) - 1)
	if e != OK:
		return e
	vergessen()
	multiplayer.multiplayer_peer = p
	mitspieler = [1]
	laedt.clear()
	_welt_da = true
	verbunden = true
	return OK

func beitreten(adresse: String) -> Error:
	var p := ENetMultiplayerPeer.new()
	var e := p.create_client(adresse.strip_edges(), PORT)
	if e != OK:
		return e
	vergessen()
	multiplayer.multiplayer_peer = p
	laedt.clear()
	_welt_da = false
	verbunden = true
	return OK

func trennen(grund := "") -> void:
	var ich := eigene_id()
	var andere := mitspieler.filter(func(id: int) -> bool: return id != ich)
	if verbunden and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	verbunden = false
	war_gast = ich if ich != 1 else 0
	laedt.clear()
	mitspieler = [ich]
	for id: int in andere: # sonst stünden ihre Figuren für immer da
		mitspieler_weg.emit(id)
	if grund != "":
		getrennt.emit(grund)

func _dazu(id: int) -> void:
	if not mitspieler.has(id):
		mitspieler.append(id)
	if id != 1 and not laedt.has(id):
		laedt.append(id)
	if multiplayer.is_server():
		if not sitze.has(id) and sitze.has(0):
			sitze[sitze.find(0)] = id
		_sitze.rpc(sitze, profile)
	elif id != 1 and _welt_da: # der Neue weiß sonst nicht, dass wir schon da sind
		_steht.rpc_id(id)
	mitspieler_da.emit(id)

func _weg(id: int) -> void:
	if not mitspieler.has(id):
		return
	mitspieler.erase(id)
	laedt.erase(id)
	if multiplayer.is_server() and sitze.has(id):
		sitze[sitze.find(id)] = 0
		_sitze.rpc(sitze, profile)
	mitspieler_weg.emit(id)

## Der Mitspieler hat seine Welt gebaut und fragt nach dem Stand darin.
func welt_steht(id: int) -> void:
	laedt.erase(id)

func eigene_welt_steht() -> void:
	_welt_da = true
	_steht.rpc()

@rpc("any_peer", "call_remote", "reliable")
func _steht() -> void:
	welt_steht(multiplayer.get_remote_sender_id())

# ---------- Plätze und Profile ----------

static func _kennung() -> String:
	var k := FileAccess.get_file_as_string(KENNUNG).strip_edges() if FileAccess.file_exists(KENNUNG) else ""
	if not k.is_valid_hex_number() or k.length() != 16:
		k = Crypto.new().generate_random_bytes(8).hex_encode()
		var d := FileAccess.open(KENNUNG, FileAccess.WRITE)
		if d:
			d.store_string(k)
	return k

## Unter der Kennung findet ein Freund beim nächsten Mal seine Wahl, seine Reitmilbe und sein goldenes Werkzeug wieder.
@rpc("any_peer", "call_remote", "reliable")
func _anmelden(kennung: String) -> void:
	var wer := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not mitspieler.has(wer):
		return
	var p := "gast_" + (kennung if kennung.is_valid_hex_number() and kennung.length() == 16 else str(wer))
	while mitspieler.any(func(id: int) -> bool: return id != wer and profile.get(id, "") == p): # zwei Programme auf demselben Rechner
		p += "x"
	profile[wer] = p
	_sitze.rpc(sitze, profile)

@rpc("authority", "call_local", "reliable")
func _sitze(wer: Array, namen: Dictionary) -> void:
	sitze = wer.duplicate()
	profile = namen.duplicate()
	Spiel.profil = profil_von(eigene_id())
	sitze_neu.emit()
