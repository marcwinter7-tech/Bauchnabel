extends Node
## Mitspielen übers Netz (Autoload "Netz"). Allein ist man Gastgeber ohne Verbindung.

signal mitspieler_da(id: int)
signal mitspieler_weg(id: int)
signal beigetreten
signal getrennt(grund: String)
signal sitze_neu
signal neuer_versuch(nr: int, von: int)

const PORT := 24517
const PORT_ZWEI := 443                # außen am Router zusätzlich offen: Den sperrt fast kein Netz, er führt zum selben Spiel
const WARTEN_S := 7.0                 # so lange versucht ein Gast jeden Weg zum Gastgeber
const GEDULD_MS := 20000              # so lange darf ein Rechner beim Laden stillstehen, bevor er als weg gilt
const KENNUNG := "user://kennung"     # daran erkennt der Gastgeber einen Freund wieder, der ein andermal zurückkommt

var mitspieler: Array[int] = [1]
var verbunden := false
var laedt: Array[int] = []       # Mitspieler, deren Welt noch gebaut wird: Was die Welt angeht, bekommen sie erst danach
var _welt_da := false            # die eigene Welt steht
var sitze: Array = [1, 0, 0, 0]  # Netznummer je Platz, 0 = frei. Vergibt der Gastgeber, damit Farben und Plätze bei allen gleich sind
var profile: Dictionary = {}     # Netznummer -> Profil im Spielstand
var _meine := 1                  # die eigene Nummer. Ist der Gastgeber weg, weiß die Leitung sie nicht mehr
var freigabe := Freigabe.new()    # öffnet den Router für Freunde aus dem Internet
var fassung := {}                # Nummer und Name des eigenen Programms, leer beim Entwickeln
var _wege: Array = []            # was noch zu probieren ist: [Adresse, Port, nur IPv4]
var _wege_alle := 0
var _hinaus := 0             # wie viele Wege wenigstens aus dem eigenen Rechner hinausgingen
var _stand_da := true            # der Gast hat den Spielstand bekommen
var _versuch := 0.0              # läuft beim Beitreten ab, 0 = es wird nicht gewartet
var war_gast := 0                # unter dieser Nummer spielt man allein weiter, wenn der Gastgeber weg ist

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	fassung = Update.fassung()
	add_child(freigabe)
	var leitung := Leitung.new()
	leitung.einlass(_begruessen, _einlassen, func(id: int) -> void:
		if id == 1: _nicht_hinein.call_deferred("Der Gastgeber hat eine andere Fassung des Spiels. Beendet es beide und startet es neu, dann kommt das Update von selbst."))
	get_tree().set_multiplayer(leitung)
	Spiel.stand_ersetzt.connect(func() -> void: _stand_da = true)
	multiplayer.peer_connected.connect(_dazu)
	multiplayer.peer_disconnected.connect(_weg)
	multiplayer.connected_to_server.connect(func() -> void:
		_versuch = 0.0
		_wege.clear()
		_meine = multiplayer.get_unique_id()
		mitspieler = [1, _meine]
		_anmelden.rpc_id(1, _kennung())
		beigetreten.emit())
	multiplayer.connection_failed.connect(func() -> void:
		_hinaus -= int(_versuch > WARTEN_S - 1.0) # so schnell sagt nur der eigene Rechner nein
		_versuch = 0.0
		_naechster_weg.call_deferred())
	multiplayer.server_disconnected.connect(func() -> void: trennen("Der Gastgeber hat das Spiel beendet." if _stand_da else "Die Verbindung ist abgerissen, bevor der Spielstand da war. Versuch es noch einmal, am besten mit Kabel statt WLAN."))

const UNERREICHBAR := "Keine Antwort von dort. Stimmt die Adresse, und ist das Spiel bei deinem Freund noch offen? Wenn ja: Schalte ein VPN aus, erlaube Nabelschau im Virenprogramm oder probier es über den Hotspot vom Handy."
const GESPERRT := "Dein Rechner lässt die Verbindung nicht hinaus. Erlaube Nabelschau in der Windows-Firewall und im Virenprogramm und schalte ein VPN aus."

func _process(dt: float) -> void:
	if _versuch > 0.0:
		_versuch -= dt
		if _versuch <= 0.0:
			_naechster_weg()

## Im Hauptmenü doch lieber allein: Ein angefangenes Beitreten gilt nicht mehr.
func abbrechen() -> void:
	if verbunden:
		trennen()
		vergessen()

func _nicht_hinein(grund: String) -> void:
	if verbunden and not multiplayer.is_server():
		_versuch = 0.0
		trennen(grund)
		vergessen()

# ---------- Einlass: erst Fassung und Platz prüfen, dann gehört jemand dazu ----------

func _begruessen(id: int) -> void:
	var p := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id)
	if p: # Wer gerade eine Welt baut, antwortet sekundenlang nicht. Ohne das flöge er übers Internet nach 5 s hinaus
		p.set_timeout(0, GEDULD_MS, GEDULD_MS * 2)
	if id == 1:
		_versuch = 10.0 # er ist da, jetzt nicht mehr den Weg wechseln
		(multiplayer as Leitung).ausweisen(1, {"nr": int(fassung.get("nr", 0)), "name": str(fassung.get("name", ""))})

func _einlassen(id: int, d: Dictionary) -> void:
	var l := multiplayer as Leitung
	if id == 1: # die Antwort des Gastgebers
		if str(d.get("nein", "")) == "":
			l.hereinlassen(1)
		else:
			_nicht_hinein.call_deferred(str(d["nein"]).left(300))
		return
	if not multiplayer.is_server():
		return
	var nein := ""
	var nr := int(fassung.get("nr", 0))
	if int(d.get("nr", -1)) != nr:
		nein = "Der Gastgeber hat eine %s Fassung des Spiels. %s das Spiel und %s es neu, dann kommt das Update von selbst." % (["neuere", "Beende", "starte"] if int(d.get("nr", -1)) < nr else ["ältere", "Der Gastgeber beendet", "startet"])
	elif mitspieler.size() >= int(Spiel.bal.roh["koop"]["max_spieler"]):
		nein = "Hier spielen schon %d, mehr passen nicht hinein." % mitspieler.size()
	l.ausweisen(id, {"nein": nein})
	if nein == "":
		l.hereinlassen(id)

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
	var e := p.create_server(PORT, int(Spiel.bal.roh["koop"]["max_spieler"]) + 2) # wer zu viel ist, soll hören, warum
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
	var ziel := Freigabe.zerlegen(adresse)
	if ziel.is_empty():
		return ERR_INVALID_PARAMETER
	vergessen()
	laedt.clear()
	_welt_da = false
	_stand_da = false
	verbunden = true
	_wege = [[ziel[0], ziel[1], false], [ziel[0], ziel[1], true]]
	if ziel[1] == PORT and not Freigabe.im_haus(ziel[0]):
		_wege.append([ziel[0], PORT_ZWEI, true])
	_wege_alle = _wege.size()
	_hinaus = _wege_alle
	_naechster_weg()
	return OK

## Antwortet dort niemand, auf dem nächsten Weg anklopfen. Erst wenn alle stumm bleiben, ist es gescheitert.
func _naechster_weg() -> void:
	while verbunden and not _wege.is_empty():
		var w: Array = _wege.pop_front()
		if multiplayer.multiplayer_peer != null:
			multiplayer.multiplayer_peer.close()
		var p := ENetMultiplayerPeer.new()
		if w[2]: # Auf manchen Rechnern ist IPv6 halb abgeschaltet, dann verschluckt Windows auch das IPv4 auf der gemeinsamen Leitung
			p.set_bind_ip("0.0.0.0")
		if p.create_client(w[0], w[1], 0, 0, 0, randi_range(42000, 61000) if w[2] else 0) != OK:
			continue
		multiplayer.multiplayer_peer = p
		_versuch = WARTEN_S
		neuer_versuch.emit(_wege_alle - _wege.size(), _wege_alle)
		return
	if verbunden:
		trennen(UNERREICHBAR if _hinaus > 0 else GESPERRT)
		vergessen()

func trennen(grund := "") -> void:
	freigabe.schliessen()
	_versuch = 0.0
	_wege.clear()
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
