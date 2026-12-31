extends Node
## Großer Nieser mit Milbenarche und Flugpost: einsteigen, wegfliegen, neue Runde, landen, Funde auf dem Bauch einsammeln.
## godot --headless --path . --fixed-fps 30 res://tests/nieser3.tscn

var welt: Welt
var szene: Node
var _teil := 0
var _seit := 0.0
var _fehler := 0
var _vorher := 0
var _volk := 0.0
var _hin := false

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(7)
	Spiel.stand.nieser = 3
	for id: String in ["milbenpfeife", "milbenarche", "flugpost"]:
		Spiel.stand.stufen[id] = 1
	Spiel.stand.milben = 200.0
	Spiel.stand.haus_licht.assign([1, 2, 3, 4])
	Spiel._werte_puffer.clear()
	szene = (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = szene.get_node("Welt")
	welt.autospieler = self
	add_child(szene)

func _wahr(b: bool, was: String) -> void:
	print("%s  %s (%.1f s)" % ["ok    " if b else "FEHLER", was, _seit])
	if not b:
		_fehler += 1
	_teil += 1
	_seit = 0.0

func _process(dt: float) -> void:
	_seit += dt
	for k in get_children(): # nach dem Nieser steht eine neue Szene da
		if k != szene and k.has_node("Welt") and not k.is_queued_for_deletion():
			szene = k
			welt = k.get_node("Welt")
	if welt == null or not welt.is_inside_tree() or welt.ich == null:
		return
	var ich := welt.ich
	var a := welt.volk.arche
	match _teil:
		0:
			if _seit < 0.2:
				ich.ort = Vector3(-4, welt.gelaende.hoehe(-4, 36), 36)
			if _seit > 1.0:
				_wahr(a.visible and a.zustand == Milbenarche.Z.STEHT, "die Arche steht am Nabelrand")
				_volk = Spiel.stand.milben
				Spiel._nieser_beginnt()
		1:
			if _seit > 12.0:
				_wahr(a.zustand == Milbenarche.Z.FUELLT and a._milben.all(func(m: Node3D) -> bool: return m.visible), "vor dem Knall sitzen alle drin")
		2:
			if welt.anfall.t > Niesanfall.TSCHI + 1.0:
				_wahr(a.zustand == Milbenarche.Z.FLIEGT and a.position.y > 5.0, "der Knall wirft sie hoch, Höhe %.1f" % a.position.y)
		3:
			if Spiel.stand.nieser == 4 and welt.hatschis and _seit > 0.5:
				_wahr(absf(Spiel.stand.milben / _volk - 0.5) < 0.05 and Spiel.stand.haus_licht.size() == 4, "neue Runde: die halbe Schar, %.0f Milben, vier Häuser bleiben hell" % Spiel.stand.milben)
			elif _seit > 30.0:
				_wahr(false, "neue Runde")
		4:
			if a.zustand == Milbenarche.Z.SCHWEBT and a.visible:
				_wahr(a._schirm.visible and a.position.y > 10.0, "sie schwebt am Schirm herab, Höhe %.1f" % a.position.y)
			elif _seit > 30.0:
				_wahr(false, "sie schwebt am Schirm herab")
		5:
			if a.zustand == Milbenarche.Z.STEHT and a._uhr > 1.2: # der Schirm fällt erst noch zusammen
				_wahr(not a._schirm.visible and a._fusseln.visible, "gelandet, Deck voll Fusseln")
			elif _seit > 20.0:
				_wahr(false, "gelandet")
		6:
			var p := Spiel.stand.post
			_vorher = Spiel.stand.funde.size()
			_wahr(p.size() == 3 and welt.volk.post._bilder.size() == 3, "drei Funde liegen auf dem Bauch: %s" % [p])
			var t := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(Spiel.stand.als_daten())))
			if t.post.size() != 3:
				_fehler += 1
				print("FEHLER  Flugpost übersteht das Laden nicht")
		7:
			if not _hin:
				_hin = true
				ich.gebunden = false
				var f: Array = Spiel.stand.post[0]
				ich.ort = Vector3(f[1] + 1.0, welt.gelaende.hoehe(f[1] + 1.0, f[2]), f[2])
			elif _seit > 1.0:
				_wahr(Spiel.stand.post.size() == 2 and (Spiel.stand.angebote.size() == 1 or Spiel.stand.funde.size() > _vorher), "einer eingesammelt, zwei liegen noch (%d, Angebote %d, ich %s, Fund %s, unten %s)" % [Spiel.stand.post.size(), Spiel.stand.angebote.size(), ich.ort, Spiel.stand.post[0], ich.im_nabel()])
		8:
			if _seit > 9.0:
				_wahr(true, "Leuchtraketen: %d in der Luft" % welt.volk.post._raketen.size())
		_:
			print("NIESER3 fertig, %d Fehler" % _fehler)
			get_tree().quit()
