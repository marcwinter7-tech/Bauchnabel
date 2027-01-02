class_name Freigabe
extends Node
## Bittet den eigenen Router (UPnP), den Spielport ins Internet zu öffnen, und nimmt das hinterher zurück. Fragt nur den Router im Haus, sonst niemanden.
## Alles läuft in einem Faden daneben: Ein stummer Router lässt einen sekundenlang warten, das Spiel darf davon nichts merken.

enum {ZU, SUCHT, OFFEN, KEIN_ROUTER, ABGELEHNT, KEINE_ADRESSE}

const FRIST_S := 7200            # danach vergisst der Router die Freigabe von selbst, falls das Spiel abstürzt
const AUFFRISCHEN_S := 3000.0    # so oft verlängern, dabei fällt auch eine neue Internetadresse auf
const AUSWEICH := 3              # so viele Ports danach versucht es, wenn ein anderer Rechner im Haus den ersten hat

signal geaendert

var lage := ZU
var adresse := ""                # die zum Weitergeben, mit Port, falls es nicht der übliche ist
var daheim := ""                 # so sieht der Router diesen Rechner
var _soll := false
var _port := 0                   # dieser Port ist im Router offen
static var _zweiter := false      # auch Netz.PORT_ZWEI ist offen
var _faden: Thread
var _uhr := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UPNP.new() # Godot will beide Klassen zuerst im Hauptfaden gesehen haben
	UPNPDevice.new()

func oeffnen() -> void:
	_soll = true
	lage = SUCHT
	adresse = ""
	geaendert.emit()
	_weiter()

func schliessen() -> void:
	_soll = false
	if lage != ZU:
		lage = ZU
		adresse = ""
		geaendert.emit()
	_weiter()

func _weiter() -> void:
	if _faden != null:
		return # wenn er fertig ist, geht es von dort weiter
	if _soll and lage == SUCHT:
		_starten(_bitten.bind(_port))
	elif not _soll and _port != 0:
		_starten(_zuruecknehmen.bind(_port))

func _starten(arbeit: Callable) -> void:
	_faden = Thread.new()
	_faden.start(func() -> Dictionary:
		var e: Dictionary = arbeit.call()
		_fertig.call_deferred()
		return e)

func _fertig() -> void:
	if _faden == null:
		return
	var e: Dictionary = _faden.wait_to_finish()
	_faden = null
	_port = e["port"]
	if _soll and e.has("lage"):
		lage = e["lage"]
		adresse = e.get("adresse", "")
		daheim = e.get("daheim", daheim)
		_uhr = AUFFRISCHEN_S
		geaendert.emit()
	_weiter()

func _process(dt: float) -> void:
	if lage != OFFEN or _faden != null:
		return
	_uhr -= dt
	if _uhr <= 0.0:
		_starten(_bitten.bind(_port))

## Beim Beenden muss die Freigabe noch weg, darauf wartet das Programm.
func _exit_tree() -> void:
	_soll = false
	if _faden != null:
		_port = _faden.wait_to_finish()["port"]
		_faden = null
	if _port != 0:
		_zuruecknehmen(_port)
		_port = 0

# ---------- Ab hier im Faden ----------

static func _router() -> UPNP:
	var u := UPNP.new()
	u.discover(2000)
	if _brauchbar(u):
		return u
	for a in heimadressen(): # mehrere Netzkarten (VPN, virtuelle Rechner): jede einzeln fragen
		u = UPNP.new()
		u.discover_multicast_if = a
		u.discover(1000)
		if _brauchbar(u):
			return u
	return null

static func _brauchbar(u: UPNP) -> bool:
	return u.get_device_count() > 0 and (_hinaus(u) or u.get_device(0).igd_status == UPNPDevice.IGD_STATUS_DISCONNECTED)

static func _hinaus(u: UPNP) -> bool:
	return u.get_gateway() != null and u.get_gateway().is_valid_gateway()

static func _bitten(bisher: int) -> Dictionary:
	var u := _router()
	if u == null:
		return {"lage": KEIN_ROUTER, "port": bisher}
	if not _hinaus(u): # der Router ist da, hat aber keine brauchbare Internetadresse
		return {"lage": KEINE_ADRESSE, "port": bisher}
	var hier := u.get_gateway().igd_our_addr
	var aussen := u.query_external_address()
	if not oeffentlich(aussen):
		return {"lage": KEINE_ADRESSE, "port": bisher, "daheim": hier}
	for i in AUSWEICH + 1:
		var p := Netz.PORT + i if bisher == 0 else bisher
		var r := u.add_port_mapping(p, Netz.PORT, "Nabelschau", "UDP", FRIST_S)
		if r != UPNP.UPNP_RESULT_SUCCESS: # manche Router kennen keine Frist
			r = u.add_port_mapping(p, Netz.PORT, "Nabelschau", "UDP", 0)
		if r == UPNP.UPNP_RESULT_SUCCESS:
			if p == Netz.PORT: # dazu der zweite Weg. Gehört er schon jemand anderem im Haus, bleibt es beim ersten
				_zweiter = u.add_port_mapping(Netz.PORT_ZWEI, Netz.PORT, "Nabelschau", "UDP", FRIST_S) == UPNP.UPNP_RESULT_SUCCESS \
					or u.add_port_mapping(Netz.PORT_ZWEI, Netz.PORT, "Nabelschau", "UDP", 0) == UPNP.UPNP_RESULT_SUCCESS
			return {"lage": OFFEN, "port": p, "daheim": hier, "adresse": aussen if p == Netz.PORT else "%s:%d" % [aussen, p]}
		if r != UPNP.UPNP_RESULT_CONFLICT_WITH_OTHER_MAPPING and r != UPNP.UPNP_RESULT_CONFLICT_WITH_OTHER_MECHANISM:
			break
		bisher = 0
	return {"lage": ABGELEHNT, "port": 0, "daheim": hier}

static func _zuruecknehmen(p: int) -> Dictionary:
	var u := _router()
	if u != null and _hinaus(u):
		u.delete_port_mapping(p, "UDP")
		if _zweiter: # nur die eigene, nie die eines anderen
			u.delete_port_mapping(Netz.PORT_ZWEI, "UDP")
			_zweiter = false
	return {"port": 0}

# ---------- Adressen ----------

## Ist das eine eigene Adresse im Internet? Bei DS-Lite und Mobilfunk teilen sich viele Kunden eine, dann kommt von außen niemand herein.
static func oeffentlich(a: String) -> bool:
	if not a.is_valid_ip_address() or a.contains(":"):
		return false
	var t := a.split_floats(".")
	return not (t[0] in [0.0, 10.0, 127.0] or t[0] >= 224.0 or t[0] == 192.0 and t[1] == 168.0 or t[0] == 172.0 and t[1] >= 16.0 and t[1] < 32.0
		or t[0] == 169.0 and t[1] == 254.0 or t[0] == 100.0 and t[1] >= 64.0 and t[1] < 128.0 or t[0] == 192.0 and t[1] == 0.0 and t[2] == 0.0)

static func im_haus(a: String) -> bool:
	return a == "localhost" or a.contains(":") or a.is_valid_ip_address() and not oeffentlich(a)

## Die Adressen dieses Rechners im Heimnetz, echte Netzkarten zuerst
static func heimadressen() -> Array[String]:
	var echt: Array[String] = []
	var rest: Array[String] = []
	for k in IP.get_local_interfaces():
		var name := "%s %s" % [k["friendly"], k["name"]]
		var kuenstlich := ["virtual", "vmware", "vethernet", "hyper-v", "vpn", "tap", "tun", "tailscale", "hamachi", "radmin", "zerotier", "docker"].any(func(w: String) -> bool: return name.to_lower().contains(w))
		for a: String in k["addresses"]:
			if a.is_valid_ip_address() and not a.contains(":") and not oeffentlich(a) and not a.begins_with("127.") and not a.begins_with("169.254."):
				(rest if kuenstlich else echt).append(a)
	echt.sort_custom(func(a: String, b: String) -> bool: return a.begins_with("192.168.") and not b.begins_with("192.168."))
	return echt + rest

## "1.2.3.4", "1.2.3.4:24518" oder "name.de" -> [Adresse, Port], leer, wenn das keine Adresse ist
static func zerlegen(t: String) -> Array:
	t = t.strip_edges().trim_prefix("http://").trim_prefix("https://").trim_suffix("/").strip_edges()
	var port := Netz.PORT
	if t.count(":") == 1:
		var s := t.split(":")
		if not s[1].is_valid_int() or int(s[1]) < 1 or int(s[1]) > 65535:
			return []
		t = s[0]
		port = int(s[1])
	t = t.trim_prefix("[").trim_suffix("]")
	return [] if t == "" or t.contains(" ") or not t.is_valid_ip_address() and not t.contains(".") and t != "localhost" else [t, port]
