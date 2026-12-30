class_name Waescheleine
extends Node3D
## Nach dem Nieser hängen drei Taschentücher zum Trocknen im Lager, auf jedes ist eine Regel für die neue Runde gestickt.
## Eines abnehmen heißt wählen. Es bleibt danach allein auf der Leine, damit man sieht, was gilt.

const ORT := Vector2(-7.2, 36.4)
const NAH := 3.4
const TUECHER := 3

var welt: Welt
var _leine: Node3D
var _tuecher: Array[Node3D] = []
var _fahnen: Array[Node3D] = []
var _gezeigt := ""                     # welche Tücher gerade hängen, als Text
var _gesagt := false

func aufbauen() -> void:
	name = "Waescheleine"
	Spiel.nachwirkung_gewaehlt.connect(_gewaehlt)

func _haengt() -> Array[String]:
	return Spiel.stand.nachwirkung_wahl if not Spiel.stand.nachwirkung_wahl.is_empty() else Spiel.stand.nachwirkung

func _aufstellen() -> void:
	_leine = Modelle.laden("waescheleine")
	add_child(_leine)
	_leine.rotation.y = atan2(Gelaende.START.x - ORT.x, Gelaende.START.y - ORT.y)

func _haengen() -> void:
	for t in _tuecher:
		t.queue_free()
	for f in _fahnen:
		f.queue_free()
	_fahnen.clear()
	_tuecher.clear()
	var was := _haengt()
	for k in was.size():
		var m := _leine.find_child("Tuch_%d" % (k + 1 if was.size() == TUECHER else 2), true, false) as Node3D
		var t := Modelle.laden("taschentuch")
		if m == null or t == null:
			return
		for b in t.find_children("Bild_*", "", true, false):
			(b as Node3D).visible = b.name == "Bild_" + was[k]
		m.add_child(t)
		var s := t.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if s:
			s.get_animation("wehen").loop_mode = Animation.LOOP_LINEAR
			s.play("wehen")
			s.seek(k * 1.1)
		_tuecher.append(t)
	if was.size() == 1 and Riese.bei_rocko(): # links und rechts vom Tuch ist Platz für Rockos Fahnen
		for p: Array in [["Tuch_1", "Fahne_1"], ["Tuch_3", "Fahne_4"]]:
			var alle := Modelle.laden("rockofahnen")
			var f := alle.find_child(p[1], true, false) as Node3D
			f.owner = null
			f.get_parent().remove_child(f)
			alle.free()
			f.position = Vector3.ZERO
			(_leine.find_child(p[0], true, false) as Node3D).add_child(f)
			_fahnen.append(f)

func _process(_dt: float) -> void:
	var was := _haengt()
	visible = not was.is_empty()
	if not visible:
		return
	if _leine == null:
		if not Modelle.da("waescheleine"):
			return
		_aufstellen()
	var text := ",".join(was)
	if text != _gezeigt:
		_gezeigt = text
		_haengen()
	position = Vector3(ORT.x, welt.gelaende.hoehe(ORT.x, ORT.y) + welt.gelaende.versatz(ORT.x, ORT.y) - 0.05, ORT.y)
	var n := nummer()
	for k in _tuecher.size():
		var ziel := 1.16 if k == n else 1.0
		_tuecher[k].scale = _tuecher[k].scale.lerp(Vector3.ONE * ziel, 0.2)
	if not _gesagt and not Spiel.stand.nachwirkung_wahl.is_empty() and Spiel.stand.schichtzeit() > 14.0 and Spiel.stand.schicht_nr == 1:
		_gesagt = true
		welt.hinweis.emit("An der Wäscheleine hängen drei Nachwirkungen. Sucht euch eine für diese Runde aus.")

## Welches Tuch schaut der Spieler gerade an? -1, wenn keines zur Wahl steht oder er zu weit weg ist.
func nummer() -> int:
	if not visible or Spiel.stand.nachwirkung_wahl.is_empty() or Vector2(welt.ich.ort.x, welt.ich.ort.z).distance_to(ORT) > NAH + 2.0:
		return -1
	var best := 0.80
	var n := -1
	for k in _tuecher.size():
		var d := (_tuecher[k].global_position + Vector3.DOWN * 0.7 - welt.ich.auge()).normalized().dot(welt.ich.blick())
		if d > best:
			best = d
			n = k
	return n

func aufforderung() -> String:
	var n := nummer()
	if n < 0:
		return ""
	var e := Nachwirkung.eintrag(Spiel.bal, Spiel.stand.nachwirkung_wahl[n])
	var schon: String = Spiel.stimmen.get(Netz.eigene_id(), "")
	if schon == e["id"]:
		return "%s gewählt. Warten auf die anderen …" % e["name"]
	return "E: %s. %s" % [e["name"], e["text"]]

func benutzen() -> void:
	var n := nummer()
	if n < 0:
		return
	Klang.spiele("taschentuch", welt.ich.ort)
	var s := _tuecher[n].find_child("AnimationPlayer", true, false) as AnimationPlayer
	if s and Netz.mitspieler.size() == 1:
		s.play("abnehmen")
		await s.animation_finished
		if n < _tuecher.size(): # die Klammern bleiben hängen
			for g in Look.netze(_tuecher[n]):
				g.visible = "Klammer" in g.name
	if n < Spiel.stand.nachwirkung_wahl.size():
		Spiel.nachwirkung_stimmen(Spiel.stand.nachwirkung_wahl[n])

func _gewaehlt(id: String) -> void:
	var e := Nachwirkung.eintrag(Spiel.bal, id)
	welt.einblendung.emit(e["name"], e["text"])
	Klang.spiele_flach("umbau_fertig")
