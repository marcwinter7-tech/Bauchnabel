extends Node
## Hängt jeden der zwölf Wünsche einzeln auf und lässt ihn den automatischen Spieler erfüllen.
## godot --headless --path . --fixed-fps 30 res://tests/wuensche.tscn -- [art=foto,umzug]

const FRIST_S := 150.0

var auto := Autospieler.new()
var wunsch: Wunschspieler
var welt: Welt
var _arten: Array = Auftraege.ZETTEL.keys()
var _jetzt := ""
var _uhr := 0.0
var _vorher := 0
var _fehler := 0
var _bewohnt := false
var _spur := false

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_spur = _spur or a == "spur"
		if a.begins_with("art="):
			_arten = Array(a.trim_prefix("art=").split(","))
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(7)
	for id: String in ["milbenpfeife", "auftraege"]:
		Spiel.stand.stufen[id] = 1
	Spiel.stand.milben = 60.0
	var s := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = s.get_node("Welt")
	welt.autospieler = self
	auto.welt = welt
	auto.kauft = false
	wunsch = Wunschspieler.new(auto)
	auto.wuensche = wunsch
	add_child(s)

func _process(dt: float) -> void:
	auto.schritt(dt)
	if not welt.ich.im_nabel() or welt.ich.ort.y > Brett.GRUND + 14.0:
		return
	var b := welt.schichtwelt.brett
	_uhr += dt
	if not _bewohnt: # für Schule und Umzug muss schon jemand wohnen
		_bewohnt = true
		var kr := b.kruste()
		for k in kr.liste.size():
			if kr.haus[k] % 4 == 0 and kr.haus[k] < 96:
				kr.volk_arbeitet(k, kr.liste[k].rest + 1.0)
	if _jetzt == "":
		if _uhr < 9.0:
			return
		if _arten.is_empty():
			print("WÜNSCHE fertig, %d nicht erfüllt, %d Perlmuttknöpfe" % [_fehler, Spiel.stand.perlmutt])
			get_tree().quit(mini(_fehler, 1))
			return
		_jetzt = _arten.pop_front()
		for z: Dictionary in b.zettel.duplicate():
			b._weg.rpc(int(z["nr"]), false)
		b.neu_in = 9999.0
		b.fertig = 100
		b.aufhaengen(_jetzt)
		if _jetzt == "laterne":
			print("Laternen ", welt.schichtwelt.stadt._teile["laternen"].map(func(l: Array) -> float: return snappedf((l[0] as Transform3D).origin.y, 0.1)), b.zettel[-1]["reihe"])
		wunsch.arten = [_jetzt]
		_uhr = 0.0
		_vorher = Spiel.stand.perlmutt
		return
	wunsch._uhr = minf(wunsch._uhr, 90.0)
	if Spiel.stand.perlmutt > _vorher:
		print("%-11s erfüllt in %.0f s" % [_jetzt, _uhr])
		_jetzt = ""
		_uhr = 0.0
	if _spur and Engine.get_process_frames() % 120 == 0:
		var nah: Array = []
		for q: Array in welt.schichtwelt.stadt.sperren:
			var e: float = Vector2(q[0].x - welt.ich.ort.x, q[0].z - welt.ich.ort.z).length() - q[1]
			if e < 0.9:
				nah.append([q[0].snappedf(0.1), snappedf(q[1], 0.01), snappedf(e, 0.01)])
		print("   nah %s Trommel %s Trichter %s Weg %s Blick %s Boden %s" % [nah, welt.schichtwelt.trommel._ort, welt.schichtwelt.trichter.liste.map(func(t: Variant) -> Vector2: return Vector2(t.x, t.z)), auto._tal_weg.slice(0, 3), welt.ich.blick().snappedf(0.01), welt.standhoehe(welt.ich.ort.x, welt.ich.ort.z)])
		print("  %s %s ich %s %s Modus %s laufen %s gebunden %s Tank %.0f Zettel %s" % [_jetzt, snappedf(_uhr, 0.1), welt.ich.ort.snappedf(0.1), welt.ich.tempo.snappedf(0.1), Autospieler.M.keys()[auto.modus], welt.ich.steuerung.laufen, welt.ich.gebunden, welt.ich.tank.menge, b.zettel[0] if b.zettel else {}])
	if _jetzt != "" and _uhr > FRIST_S:
		print("%-11s NICHT ERFÜLLT  %s  ich %s" % [_jetzt, b.zettel, welt.ich.ort])
		_fehler += 1
		_jetzt = ""
		_uhr = 0.0
