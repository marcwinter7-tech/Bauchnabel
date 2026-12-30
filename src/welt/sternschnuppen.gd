class_name Sternschnuppen
extends Node3D
## Etwa alle 90 Sekunden zieht eine Sternschnuppe über den Himmel, auch am Tag. Wer sie im Flug fängt, wählt einen von drei Zetteln:
## Was darauf steht, bleibt für immer an der eigenen Figur. Acht gibt es, jede bringt allen etwas mehr Goldfusseln.

const FANG_M := 3.2
const WEIT := 46.0
const WAHL_S := 14.0

var welt: Welt
var da := false
var ort := Vector3.ZERO
var wahl: Array[String] = []          # liegt gerade zur Wahl, wie beim Glückskeks
var spruch := "Ein Wunsch, der bleibt. Welcher Zettel ist deiner?"
var wahl_uhr := 0.0
var texte := Wolken.WUENSCHE
var _saat := 0
var _t := 0.0
var _mitte := Vector3.ZERO
var _uhr := 40.0
var _bild: Node3D
var _schweif: MeshInstance3D
var _spur := PackedVector3Array()
var _melde := 0.0
var _geholt := false

func aufbauen() -> void:
	name = "Sternschnuppen"

func _process(dt: float) -> void:
	if not wahl.is_empty():
		wahl_uhr -= dt
		var z: int = welt.ich.steuerung.zahl
		if z >= 1 and z <= wahl.size():
			_waehlen(z - 1)
		elif wahl_uhr <= 0.0:
			_waehlen(0)
	if not Spiel.frei("sternschnuppe"):
		return
	if not da:
		if Spiel.bin_gastgeber() and int(Spiel.stand.himmel.get("schnuppen", 0)) < Wolken.schnuppen_alle(Spiel.bal) and Spiel.laeuft:
			_uhr -= dt
			if _uhr <= 0.0:
				_losschicken()
		return
	var nah := INF
	for s: Spieler in welt.spieler.values():
		nah = minf(nah, s.auge().distance_to(ort))
	_t += Wolken.schnuppe_schritt(dt, nah)
	ort = Wolken.schnuppe_ort(_saat, _t, _mitte, WEIT)
	_zeigen()
	if Spiel.bin_gastgeber() and Netz.verbunden:
		_melde -= dt
		if _melde <= 0.0:
			_melde = 0.25
			_lage.rpc(_t)
	if not _geholt and welt.ich.auge().distance_to(ort) < FANG_M:
		_geholt = true
		_fangen.rpc_id(1)
	if _t >= 1.0:
		_weg()

## Über der Insel, wenn dort jemand ist, sonst über dem Bauch. In einem engen Schacht sähe sie niemand.
func _losschicken() -> void:
	_uhr = 5.0
	var himmel := false
	var bauch := false
	for s: Spieler in welt.spieler.values():
		himmel = himmel or welt.schichtwelt != null and welt.schichtwelt.wolken != null and s.im_nabel() and Wolkenwolle.im_himmel(s.ort)
		bauch = bauch or not s.im_nabel()
	if not himmel and not bauch or welt.schichtwelt and welt.schichtwelt.wolken and welt.schichtwelt.wolken.amboss.laeuft():
		return
	_uhr = float(Wolken.zahlen(Spiel.bal)["sternschnuppen"]["alle_s"])
	schicken(himmel)

func schicken(himmel: bool) -> void:
	_kommt.rpc(randi() % 1000, Vector3(0, -72, 0) if himmel else Vector3(0, 9, 33))

@rpc("authority", "call_local", "reliable")
func _kommt(saat: int, mitte: Vector3) -> void:
	da = true
	_geholt = false
	_saat = saat
	_mitte = mitte
	_t = 0.0
	_spur.clear()
	ort = Wolken.schnuppe_ort(saat, 0.0, mitte, WEIT)
	if _bild == null:
		_bild = Node3D.new()
		var stern := MeshInstance3D.new()
		stern.mesh = RockoPlatzhalter.kugel(0.42)
		var s := StandardMaterial3D.new()
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.albedo_color = Color("fff3c4")
		stern.material_override = s
		stern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bild.add_child(stern)
		add_child(_bild)
		_schweif = MeshInstance3D.new()
		_schweif.material_override = WolkenPlatzhalter.flugstoff(Color(1.0, 0.86, 0.52, 0.8))
		_schweif.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_schweif)
	Klang.spiele_flach("schnuppe")

@rpc("authority", "call_remote", "unreliable_ordered")
func _lage(t: float) -> void:
	if absf(t - _t) > 0.02:
		_t = t

func _zeigen() -> void:
	_bild.visible = true
	_bild.position = ort
	_bild.rotation.y += 0.1
	_spur.insert(0, ort)
	if _spur.size() > 26:
		_spur.resize(26)
	_schweif.visible = _spur.size() > 3
	if _schweif.visible:
		_schweif.mesh = WolkenPlatzhalter.band(_spur, 0.7)

func _weg() -> void:
	da = false
	if _bild:
		_bild.visible = false
		_schweif.visible = false

@rpc("any_peer", "call_local", "reliable")
func _fangen() -> void:
	if Spiel.bin_gastgeber() and da:
		da = false # wer zuerst da ist
		Spiel.himmel_merken("schnuppen", int(Spiel.stand.himmel.get("schnuppen", 0)) + 1)
		Spiel.werte_neu_alle()
		_gefangen.rpc(welt._absender(), randi())

@rpc("authority", "call_local", "reliable")
func _gefangen(wer: int, saat: int) -> void:
	_weg()
	var n := int(Spiel.stand.himmel.get("schnuppen", 0))
	Klang.spiele_flach("wunsch_%d" % clampi(n - 1, 0, 7))
	welt.effekte.zeigen("funken", ort)
	if wer == welt.ich.id:
		wahl = Wolken.zettel(saat, wuensche(Spiel.profil))
		wahl_uhr = WAHL_S
	else:
		welt.hinweis.emit("Eine Sternschnuppe ist gefangen: %d von %d. Goldfusseln kommen jetzt öfter." % [n, Wolken.schnuppen_alle(Spiel.bal)])

static func wuensche(profil: String) -> Array:
	return (Spiel.stand.himmel.get("wuensche", {}) as Dictionary).get(profil, [])

func _waehlen(k: int) -> void:
	var id := wahl[k]
	wahl.clear()
	Spiel.himmel_wunsch("wunsch", id)
	welt.hinweis.emit("%s. Das bleibt jetzt für immer." % Wolken.WUENSCHE[id][0])
	Klang.spiele_flach("wunsch_%d" % (Wolken.WUENSCHE.keys().find(id) % 8), 1.0, 0.8)
