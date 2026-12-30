extends Node
## Alles, was in Schicht 7 nebenher lebt: Laufrad am Sauger, Milbenmühle, Kitzelchor, Milbenkinder, Nachtschicht.
## godot --headless --path . --fixed-fps 30 res://tests/stadtleben.tscn

var welt: Welt
var _teil := 0
var _seit := 0.0
var _fehler := 0
var _merk := 0.0
var _haus := -1
var _rest := 0.0

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(7)
	for id: String in ["milbenpfeife", "rucksacksauger", "laufrad_motor", "milbenmuehle", "milbenkinder", "kitzelrausch", "kitzelchor", "nachtschicht"]:
		Spiel.stand.stufen[id] = 1
	Spiel.stand.milben = 60.0
	Spiel.stand.umbauten.append("milben_mineure")
	Spiel._werte_puffer.clear()
	var s := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = s.get_node("Welt")
	welt.autospieler = self
	add_child(s)

func _wahr(b: bool, was: String) -> void:
	print("%s  %s (%.1f s)" % ["ok    " if b else "FEHLER", was, _seit])
	if not b:
		_fehler += 1
	_teil += 1
	_seit = 0.0

func _process(dt: float) -> void:
	_seit += dt
	var ich := welt.ich
	var st := ich.steuerung
	st.laufen = Vector2.ZERO; st.saugen = false
	match _teil:
		0:
			if _seit < 0.2:
				ich.ort = Vector3(2.0, -96.0, 6.0)
				ich.werkzeug_waehlen(1)
			if _seit > 3.0:
				_merk = welt.kitzel.regel.anzeige
				var l := ich.find_children("*", "Laufrad", true, false)
				_wahr(l.size() == 1 and (l[0] as Laufrad).visible, "Laufrad hängt am Rucksacksauger")
		1:
			st.saugen = true
			if _seit > 2.0:
				var l := ich.find_children("*", "Laufrad", true, false)[0] as Laufrad
				_wahr(l._tempo > Laufrad.SCHNELL * 0.9 and l._milben[0].current_animation == "rennen", "beim Saugen rennen sie, Tempo %.1f" % l._tempo)
		2:
			if _seit > 1.6:
				var l := ich.find_children("*", "Laufrad", true, false)[0] as Laufrad
				_wahr(l._milben[0].current_animation == "ruhe" and l._tempo < 1.0, "danach hecheln sie")
		3:
			if _seit > 13.4:
				var plus := welt.kitzel.regel.anzeige - _merk
				_wahr(absf(plus - 4.25) < 0.3, "der Chor füllt die Anzeige um %.2f in 17 s" % plus)
		4:
			var c := welt.volk.chor
			_wahr(c.visible and c._mm.instance_count == 30 and welt.schichtwelt.stadt.wand_frei(c._winkel), "der Chor sitzt an der Wand, Winkel %.2f, Höhe %.1f" % [c._winkel, c.global_position.y])
		5:
			var k := welt.volk.kinder
			if _seit < 0.1:
				ich.ort = k._kinder[0].ort + Vector3(0.5, 0, 0)
			elif _seit > 1.2:
				var weit := k._kinder[0].ort.distance_to(ich.ort)
				var drin := k._kinder.all(func(i: Milbenkinder.Kind) -> bool: return Vector2(i.ort.x, i.ort.z).length() < Masse.rand and absf(i.ort.y - welt.gelaende.hoehe(i.ort.x, i.ort.z)) < 6.0)
				_wahr(weit > 0.8 and drin, "ein Milbenkind saust davon, %.1f m weit, alle sind auf dem Boden" % weit)
		6:
			if _seit < 0.1:
				ich.ort = Vector3(-6.0, welt.gelaende.hoehe(-6.0, 30.0), 30.0)
			elif _seit > 3.0:
				var m := welt.volk.kleine_muehle
				var o := welt.hindernisse_weg(m.position + Vector3(0.3, 0, 0), 0.4)
				_wahr(m.visible and m.schwung > 0.24 and o.distance_to(m.position) > 1.0, "die Milbenmühle mahlt, Schwung %.2f, man läuft nicht hindurch" % m.schwung)
		7:
			if _seit < 0.1:
				ich.ort = Vector3(2.0, -96.0, 6.0)
				welt.nacht._los()
			elif _seit > 13.0:
				_wahr(welt.volk._leuchtet > 0.9, "in der T-Shirt-Nacht leuchten die Milben")
		8: # Milben-Mineure auf das nächste verschüttete Haus schicken
			var kr := welt.schichtwelt.brocken as Kruste
			if _seit < 0.1:
				welt.nacht._t = 200.0
				var bei := 99.0
				for k in kr.liste.size():
					if kr.liste[k].frei and kr.ort(k).length() < 99.0 + bei and Vector2(kr.ort(k).x, kr.ort(k).z).length() < bei:
						bei = Vector2(kr.ort(k).x, kr.ort(k).z).length()
						_haus = k
				_rest = kr.liste[_haus].rest
				var o := kr.ort(_haus)
				var ab := -Vector3(o.x, 0, o.z).normalized() * 9.0
				ich.ort = Vector3(o.x + ab.x, welt.gelaende.hoehe(o.x + ab.x, o.z + ab.z), o.z + ab.z)
				ich.werkzeug_waehlen(7)
			ich.blicke_zu(kr.ort(_haus))
			if _seit > 1.0 and _seit < 1.4:
				st.saugen = true
			if _seit > 1.6 and _merk >= 0.0:
				_merk = -1.0
				var n := welt.volk.find_children("*", "Mineurtrupp", true, false).size()
				_teil -= 1
				_wahr(ich.werkzeug == "milben_mineure" and n == 1 and ich.mineure.laedt > 3.0, "fünf Milben tragen den Sack los (%s, %d Trupps, lädt noch %.1f s)" % [ich.werkzeug, n, ich.mineure.laedt])
				_seit = 1.7
			if _seit > 9.0:
				var b := kr.liste[_haus]
				_wahr(b.arbeit > 0.0 or b.rest < _rest, "FUMP löst die Kruste, Rest %.2f -> %.2f, Arbeit %.4f, Kraft %.0f, Härte %.0f, weit %.1f" % [_rest, b.rest, b.arbeit, Spiel.wert("loesekraft"), kr.haerte, kr.ort(_haus).distance_to(ich.mineure.ziel)])
		9:
			if _seit > 3.0:
				_wahr(welt.volk.find_children("*", "Mineurtrupp", true, false).is_empty() and ich.mineure.bereit(), "danach ist alles aufgeräumt und neu geladen")
		_:
			print("STADTLEBEN fertig, %d Fehler" % _fehler)
			get_tree().quit()
