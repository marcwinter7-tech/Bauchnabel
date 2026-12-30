class_name SaugerTeile
extends RefCounted
## Zeigt am Sauger, was gekauft wurde (Düsen, Motoren, größerer Tank) und wie voll er ist.

const BEUTEL := Transform3D(Basis(Vector3(0, -0.5, 0), Vector3(0, 0, -0.5), Vector3(0.5, 0, 0)), Vector3(0.13, 0.08, -0.02)) # links am Gehäuse, dort sieht man ihn

var _s: Spieler
var _wurzel: Node3D
var _teile: Dictionary = {}
var _fuellung: Array[Node3D] = []
var _feder := Feder.new(170.0, 9.0) # der Inhalt wackelt nach
var _zeigt := -1
var _sorte := 1                    # aus welcher Schicht der Inhalt im Glas stammt
var _fussel: Array[Array] = []     # ursprüngliches Netz und Material je Füllstück
var _hoehe := 1.0
var _maul: AnimationPlayer         # Walfischmaul mit Barten aus Kammzinken
var _maul_name := ""
var _schluckt := 0.0
var _kugel: Node3D                 # Kristalltank
var _stadt := -1
var _ofen: Node3D                  # Rostfresser: Anzeige und Glut
var _ofen_ap: AnimationPlayer

func _init(spieler: Spieler, modell: Node3D) -> void:
	_s = spieler
	_wurzel = modell
	for n: String in ["Duese_normal", "Duese_breit", "Duese_lang", "Grosses_maul", "Motor_1", "Motor_2", "Motor_3", "Motor_4", "Tank"]:
		_teile[n] = modell.find_child(n, true, false)
	for i in 24:
		var f := modell.find_child("Fuellung_%02d" % i, true, false) as Node3D
		if f:
			_fuellung.append(f)
			_fussel.append([f.mesh, f.material_override, f.scale] if f is MeshInstance3D else [])
	_s.saugen.geschluckt.connect(func(_t: Dictionary) -> void: _feder.stoss(Vector3(0, 0.9, 0)))

func schritt(dt: float) -> void:
	var st := Spiel.stand.stufen
	var breit := int(st.get("duese_breit", 0)) > 0
	var lang := int(st.get("duese_lang", 0)) > 0
	# Rüssel und Trichter schließen sich aus; wer nichts davon hat, sieht die normale Düse
	_beutel_zeigen()
	var wal := _notenfaenger() or _stachelschlucker() or _walfisch(dt)
	_sichtbar("Duese_breit", breit and not lang and not wal)
	_sichtbar("Duese_lang", lang and not wal)
	_sichtbar("Duese_normal", not breit and not lang and not wal)
	_sichtbar("Grosses_maul", int(st.get("grosses_maul", 0)) > 0 and not breit and not lang and not wal)
	for k in 4:
		_sichtbar("Motor_%d" % (k + 1), int(st.get("motor", 0)) > k)
	var tank: Node3D = _teile["Tank"]
	if tank:
		_hoehe = lerpf(_hoehe, 1.0 + 0.125 * mini(4, int(st.get("tank", 0))), 1.0 - exp(-dt * 6.0))
		var w := _feder.schritt(dt).y * 0.05
		tank.scale = Vector3(1.0 - w * 0.5, _hoehe * (1.0 + w), 1.0 - w * 0.5)
		_kugel_zeigen(tank)
	_ofen_zeigen()
	var voll := ceili(_s.saugen.fuellung() * _fuellung.size() - 0.01)
	var sorte := Tank.schicht_von(_s.tank.inhalt[-1]["art"]) if voll > 0 and not _s.tank.inhalt.is_empty() else 1
	sorte = sorte if sorte >= 3 else 1
	if voll > 0 and sorte != _sorte:
		_sorte = sorte
		_umfuellen(sorte)
	if voll != _zeigt:
		_zeigt = voll
		for i in _fuellung.size():
			_fuellung[i].visible = i < voll

## Notenfänger: fünf Notenständer als Trichter um die Düse, nur in der Höhle des Ohrwurms, wo es Noten zu fangen gibt
var _noten: AnimationPlayer

func _notenfaenger() -> bool:
	var ja := Spiel.frei("notenfaenger") and _s.welt.schichtwelt != null and _s.welt.schichtwelt.wurmhoehle != null
	if _noten == null and ja:
		var n := Modelle.laden("notenfaenger", true)
		(_wurzel.find_child("Duese", true, false) as Node3D).add_child(n)
		_noten = n.find_child("AnimationPlayer", true, false)
		_noten.get_animation("ruhe").loop_mode = Animation.LOOP_LINEAR
		_noten.play("auf")
		_noten.queue("ruhe")
	if _noten:
		(_noten.get_parent() as Node3D).visible = ja
	for a: AnimationPlayer in [_maul, _locken]:
		if a:
			(a.get_parent() as Node3D).visible = not ja
	return ja

## Eine Note ist drin: Die Notenständer schnappen kurz zu.
func note_gefangen() -> void:
	if _noten:
		_noten.stop()
		_noten.play("fangen")
		_noten.queue("ruhe")

## Beutel ohne Boden: hängt seitlich am Tank. Unter Sog steht die Klappe offen, und man sieht hinein, ohne einen Boden zu finden.
var _beutel: AnimationPlayer

func _beutel_zeigen() -> void:
	if int(Spiel.stand.stufen.get("beutel_ohne_boden", 0)) == 0:
		return
	if _beutel == null:
		var n := Modelle.laden("beutel_ohne_boden", true)
		(_wurzel.find_child("Koerper", true, false) as Node3D).add_child(n)
		n.transform = BEUTEL
		_beutel = n.find_child("AnimationPlayer", true, false)
		_beutel.play("schliessen")
	var soll := "oeffnen" if _s.saugen.an else "schliessen"
	if _beutel.assigned_animation != soll and not (_beutel.assigned_animation == "schlucken" and _beutel.is_playing()):
		_beutel.play(soll, 0.1)

## Walfischmaul und später der Schlund ersetzen jede andere Düse. Sie klappen auf, solange der Sog läuft.
func _walfisch(dt: float) -> bool:
	var st := Spiel.stand.stufen
	var name := "schlund" if int(st.get("schlund", 0)) > 0 else "walfischmaul" if int(st.get("walfischmaul", 0)) > 0 else ""
	if name != _maul_name:
		_maul_name = name
		if _maul:
			_maul.get_parent().queue_free()
			_maul = null
	if name == "":
		return false
	if _maul == null:
		var n := Modelle.laden(name, true)
		(_wurzel.find_child("Duese", true, false) as Node3D).add_child(n)
		_maul = n.find_child("AnimationPlayer", true, false)
		_maul.play("ruhe")
	_schluckt -= dt
	if _schluckt > 0.0:
		return true
	var auf := _s.saugen.an
	if auf and _maul.current_animation != "auf" and _maul.assigned_animation != "auf":
		_maul.play("auf")
	elif not auf and _maul.assigned_animation != "ruhe":
		_maul.play("ruhe", 0.25)
	return true

## Kristalltank: eine Glaskugel oben auf dem Tank. Darin wächst mit jedem Kristall eine kleine Stadt.
func _kugel_zeigen(tank: Node3D) -> void:
	if not Spiel.frei("kristalltank"):
		return
	if _kugel == null:
		_kugel = Modelle.laden("kristalltank", true)
		tank.get_parent().add_child(_kugel)
		for t: String in ["Glas", "Deckel", "Streben"]:
			var alt := tank.find_child(t, true, false) as Node3D
			if alt:
				alt.visible = false
	_kugel.transform = Transform3D(tank.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * lerpf(1.0, _hoehe, 0.5)), tank.position)
	var n := mini(12, ceili(float(Spiel.stand.salz.get("kristalle", 0)) * 0.3))
	if n != _stadt:
		_stadt = n
		for i in 12:
			(_kugel.find_child("Kristalle_%02d" % i, true, false) as Node3D).visible = i < n
## Stachelschlucker: ein aufgebogener Lockenwickler als Düse, auch anstelle des Walfischmauls. Unter Sog klappt er auf und seine Bürste dreht sich.
var _locken: AnimationPlayer

func _stachelschlucker() -> bool:
	if not Spiel.frei("stachelschlucker"):
		return false
	if _maul:
		(_maul.get_parent() as Node3D).visible = false
	if _locken == null:
		var n := Look.werkzeug_laden("stachelschlucker")
		(_wurzel.find_child("Duese", true, false) as Node3D).add_child(n)
		_locken = n.find_child("AnimationPlayer", true, false)
		_locken.play("ruhe")
	var soll := "auf" if _s.saugen.an else "ruhe"
	if _locken.assigned_animation != soll and not (_locken.assigned_animation == "schlucken" and _locken.is_playing()):
		_locken.play(soll, 0.25)
	return true

## Rostfresser: ein Öfchen an der Seite. Die Nadel zeigt den Tank, unter Sog glühen die Nieten.
func _ofen_zeigen() -> void:
	if not Spiel.frei("rostfresser"):
		return
	if _ofen == null:
		_ofen = Modelle.laden("rostfresser", true)
		(_wurzel.find_child("Koerper", true, false) as Node3D).add_child(_ofen)
		_ofen_ap = _ofen.find_child("AnimationPlayer", true, false)
		var a := _ofen_ap.get_animation("schlucken")
		for i in range(a.get_track_count() - 1, -1, -1): # die Nadel stellen wir selbst
			if str(a.track_get_path(i)).ends_with("Nadel"):
				a.remove_track(i)
	(_ofen.find_child("Nadel", true, false) as Node3D).basis = Basis(Vector3(cos(0.471), 0, -sin(0.471)), 2.18 - 4.36 * _s.saugen.fuellung() + 0.05 * sin(Time.get_ticks_msec() * 0.03) * float(_s.saugen.an))
	(_ofen.find_child("Nieten_glut", true, false) as Node3D).visible = _s.saugen.an

func schlucken() -> void:
	if _beutel and _s.saugen.an:
		_beutel.stop()
		_beutel.play("schlucken")
	if _ofen_ap and not _ofen_ap.is_playing():
		_ofen_ap.play("schlucken")
	if _maul:
		_schluckt = 0.45
		_maul.stop()
		_maul.play("schlucken")
	if _locken and _locken.assigned_animation != "ruhe":
		_locken.stop()
		_locken.play("schlucken")

func _sichtbar(name: String, ja: bool) -> void:
	var n: Node3D = _teile[name]
	if n and n.visible != ja:
		n.visible = ja

## Im Glas liegt, was man wirklich gesaugt hat: Fusseln oder Kekskrümel, Zwieback, Chips und Zucker.
func _umfuellen(sorte: int) -> void:
	var t := Thema.fuer(maxi(sorte, 3))
	for i in _fuellung.size():
		var f := _fuellung[i] as MeshInstance3D
		if f == null:
			continue
		f.mesh = _fussel[i][0]
		f.material_override = _fussel[i][1]
		f.scale = _fussel[i][2]
		if sorte >= 3:
			var alt := f.mesh.get_aabb().size
			var neu := t.sorten[i % 5].netz(1)
			f.mesh = neu
			f.scale = Vector3.ONE * (_fussel[i][2] as Vector3).x * 0.95 * maxf(alt.x, alt.z) / maxf(neu.get_aabb().size.x, neu.get_aabb().size.z)
			f.material_override = Look.stoff({"gestein_kristall": "Weiss", "gestein_chips": "Gelb", "gestein_batzen": "Schokolade", "gestein_kugel": "Kaugummi"}.get(t.sorten[i % 5].datei, "Glueckskeks"), true)
