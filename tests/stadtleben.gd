extends Node
## Alles, was in Schicht 7 nebenher lebt: Laufrad am Sauger, Milbenmühle, Kitzelchor, Milbenkinder, Nachtschicht.
## godot --headless --path . --fixed-fps 30 res://tests/stadtleben.tscn [-- ab=13]   (ab=13: nur die Zünfte)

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
	Spiel.stand.tiefste = 6 # die Ankunft wird gezeigt
	for id: String in ["milbenpfeife", "rucksacksauger", "laufrad_motor", "milbenmuehle", "milbenkinder", "kitzelrausch", "kitzelchor", "nachtschicht", "basar", "zunft_der_haendler", "bauchtrommel"]:
		Spiel.stand.stufen[id] = 1
	Spiel.stand.milben = 60.0
	Spiel.stand.umbauten.append("milben_mineure")
	Spiel._werte_puffer.clear()
	var s := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = s.get_node("Welt")
	welt.autospieler = self
	add_child(s)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ab="):
			_teil = int(a.trim_prefix("ab="))
			Spiel.stand.tiefste = 7

func _wahr(b: bool, was: String) -> void:
	print("%s  %s (%.1f s)" % ["ok    " if b else "FEHLER", was, _seit])
	if not b:
		_fehler += 1
	_teil += 1
	_seit = 0.0

## E meint, was man ansieht: Basar vor einem, Halm im Rücken und umgekehrt
func _blick_pruefen() -> void:
	var w := Blickwahl.new(welt)
	var gier := welt.ich.gier
	welt.autospieler = null
	var stand := welt.volk.basar.stand(welt.ich.ort)
	var hin := Vector2(stand.x - welt.ich.ort.x, stand.z - welt.ich.ort.z)
	var hinten := welt.ich.ort - Vector3(hin.x, 0, hin.y).normalized() * 2.4
	welt.schichtwelt.schlitten.da = true
	welt.schichtwelt.schlitten.ort = hinten
	welt.ich.gier = atan2(-hin.x, -hin.y)
	var vorn := w._suchen()
	welt.ich.gier += PI
	var um := w._suchen()
	welt.ich.gier += PI / 2
	var quer := w._suchen()
	welt.ich.gier = gier
	welt.schichtwelt.schlitten.da = false
	welt.autospieler = self
	_wahr(vorn == "basar" and um == "schlitten" and quer == "", "E meint, was man ansieht (vorn %s, umgedreht %s, seitlich %s)" % [vorn, um, quer])
	_teil -= 1
	var an := (welt.get_parent() as Node).get("anzeige") as Anzeige
	an.hinweis("Berta trägt dich: WASD reiten, Leertaste springen. Gegen die Wand reiten, dann klettert ihr hoch. N steigt ab.")
	var geld := an._geld_kasten.get_global_rect()
	_wahr(not geld.intersects(an._hinweis_kasten.get_global_rect()), "ein langer Hinweis lässt das Geldfeld frei (%s, %s)" % [geld, an._hinweis_kasten.get_global_rect()])
	_teil -= 1

func _process(dt: float) -> void:
	_seit += dt
	var ich := welt.ich
	var st := ich.steuerung
	st.laufen = Vector2.ZERO; st.saugen = false
	match _teil:
		0: # man landet zum ersten Mal: Schirme, dann führt eine Milbe zum Haus
			if _seit < 0.2:
				ich.ort = Vector3(2.0, -96.0, 6.0)
			if _seit > 1.0 and _merk == 0.0:
				_merk = 1.0
				_teil -= 1
				_wahr(Spiel.stand.tiefste == 7 and welt.volk.ankunft.schirme() and welt.volk._schirme.visible_instance_count > 10, "alle Milben haben Schirme auf (%d)" % welt.volk._schirme.visible_instance_count)
				_seit = 1.1
			if _seit > 22.0:
				var a := welt.volk.ankunft
				_wahr(a._tut == 3 or a._bote and a._bote.visible, "eine Milbe führt zum Haus, Schritt %d" % a._tut)
				Spiel.stand.tiefste = 7
		1:
			if _seit < 0.2:
				ich.ort = Vector3(2.0, -96.0, 6.0)
				ich.werkzeug_waehlen(1)
			if _seit > 3.0:
				_merk = welt.kitzel.regel.anzeige
				var l := ich.find_children("*", "Laufrad", true, false)
				_wahr(l.size() == 1 and (l[0] as Laufrad).visible, "Laufrad hängt am Rucksacksauger")
		2:
			st.saugen = true
			if _seit > 2.0:
				var l := ich.find_children("*", "Laufrad", true, false)[0] as Laufrad
				_wahr(l._tempo > Laufrad.SCHNELL * 0.9 and l._milben[0].current_animation == "rennen", "beim Saugen rennen sie, Tempo %.1f" % l._tempo)
		3:
			if _seit > 1.6:
				var l := ich.find_children("*", "Laufrad", true, false)[0] as Laufrad
				_wahr(l._milben[0].current_animation == "ruhe" and l._tempo < 1.0, "danach hecheln sie")
		4:
			if _seit > 13.4:
				var plus := welt.kitzel.regel.anzeige - _merk
				_wahr(absf(plus - 4.25) < 0.3, "der Chor füllt die Anzeige um %.2f in 17 s" % plus)
		5:
			var c := welt.volk.chor
			_wahr(c.visible and c._mm.instance_count == 30 and welt.schichtwelt.stadt.wand_frei(c._winkel), "der Chor sitzt an der Wand, Winkel %.2f, Höhe %.1f" % [c._winkel, c.global_position.y])
		6:
			var k := welt.volk.kinder
			if _seit < 0.1:
				ich.ort = k._kinder[0].ort + Vector3(0.5, 0, 0)
			elif _seit > 1.2:
				var weit := k._kinder[0].ort.distance_to(ich.ort)
				var drin := k._kinder.all(func(i: Milbenkinder.Kind) -> bool: return Vector2(i.ort.x, i.ort.z).length() < Masse.rand and absf(i.ort.y - welt.gelaende.hoehe(i.ort.x, i.ort.z)) < 6.0)
				_wahr(weit > 0.8 and drin, "ein Milbenkind saust davon, %.1f m weit, alle sind auf dem Boden" % weit)
		7:
			if _seit < 0.1:
				ich.ort = Vector3(-6.0, welt.gelaende.hoehe(-6.0, 30.0), 30.0)
			elif _seit > 3.0:
				var m := welt.volk.kleine_muehle
				var o := welt.hindernisse_weg(m.position + Vector3(0.3, 0, 0), 0.4)
				_wahr(m.visible and m.schwung > 0.24 and o.distance_to(m.position) > 1.0, "die Milbenmühle mahlt, Schwung %.2f, man läuft nicht hindurch" % m.schwung)
		8:
			if _seit < 0.1:
				ich.ort = Vector3(2.0, -96.0, 6.0)
				welt.nacht._los()
			elif _seit > 13.0:
				_wahr(welt.volk._leuchtet > 0.9, "in der T-Shirt-Nacht leuchten die Milben")
		9: # Milben-Mineure auf das nächste verschüttete Haus schicken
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
		10:
			if _seit > 3.0:
				_wahr(welt.volk.find_children("*", "Mineurtrupp", true, false).is_empty() and ich.mineure.bereit(), "danach ist alles aufgeräumt und neu geladen")
		11: # Basar am Markt: tauschen, kaufen, anziehen
			var karte := (welt.get_parent() as Node).get("basarkarte") as Basarkarte
			if _seit < 0.1:
				ich.ort = Vector3(sin(1.0), 0, cos(1.0)) * 3.6 + Vector3.UP * -96.0
				Spiel.stand.funde = {"wuerfel": 12, "hemdknopf": 3}
				Spiel.stand.basar = {"nr": 0, "rest": 600.0, "angebot": {"art": "hut", "id": "zylinder"}}
			elif _seit > 0.6 and not karte.visible and _seit < 0.7:
				karte.oeffnen()
			elif _seit > 1.0:
				var vorher := Spiel.stand.perlmutt
				karte._tauschen.pressed.emit()
				karte._kaufen.pressed.emit()
				var nah := welt.volk.basar.nah(ich.ort)
				_blick_pruefen()
				karte.schliessen()
				var tr := welt.schichtwelt.trommel
				if tr._bild:
					var eng := 99.0
					for h: Array in welt.schichtwelt.stadt.sperren:
						eng = minf(eng, Vector2(tr._ort.x - h[0].x, tr._ort.z - h[0].z).length() - float(h[1]) - 1.15)
					_wahr(eng > 0.25, "die Bauchtrommel steht frei, %.1f m Luft, bei %s" % [eng, tr._ort.snappedf(0.1)])
					_teil -= 1
				_wahr(nah and Spiel.stand.perlmutt == vorher + 1 and Spiel.stand.basar.get("hut", "") == "zylinder" and Basar.doppelte(Spiel.stand) == 8, "Basar: ein Knopf getauscht, Zylinder gekauft (nah %s, übrig %d)" % [nah, Basar.doppelte(Spiel.stand)])
		12: # im Lager steht er noch einmal, Schrubbi trägt den Hut
			if _seit < 0.1:
				ich.ort = Vector3(-6.4, welt.gelaende.hoehe(-6.4, 29.8), 29.8)
			elif _seit > 1.0:
				_wahr(welt.volk.basar.nah(ich.ort) and welt.hindernisse_weg(Vector3(-8.5, 0, 29.8), 0.3).distance_to(Vector3(-8.5, 0, 29.8)) > 0.5, "Basar im Lager")
		13: # die Zünfte: Kette, Marktstände, Gräber vor einem
			var z := welt.volk.zuenfte
			if _seit < 0.1:
				ich.ort = Vector3(2.0, -96.0, 6.0)
				for id: String in ["zunft_der_traeger", "zunft_der_graeber"]:
					Spiel.stand.stufen[id] = 1
				Spiel._werte_puffer.clear()
				Spiel.stand.milben = 140.0
				_merk = 0.0
			if z._schalen and z._schalen.visible_instance_count >= 3 and z._voll():
				_merk += dt
			if _seit > 50.0:
				var handel := welt.volk.liste.filter(func(m: Milbenvolk.Milbe) -> bool: return m.tat == Milbenvolk.T.HANDELT).size()
				if _merk <= 12.0:
					print("   Kette: darf %s, Trupp %s, Trichter %s, Punkte %d, soll %d" % [z.traeger(), welt.volk.trupps[3].ort, welt.fusselfeld.trichter, z.punkte.size(), z._soll])
				_wahr(_merk > 12.0, "Eimerkette: %.0f von 50 s in vollem Gang, zuletzt %d Träger" % [_merk, z.reihe.size()])
				_teil -= 1
				if handel < 6:
					for m: Milbenvolk.Milbe in welt.volk.liste:
						if m.nr % 6 == 2:
							print("   Händler %d %s Hut %d, Ort %s, Ziel %s, seit %.1f, Trupp %s" % [m.nr, Milbenvolk.T.keys()[m.tat], welt.volk._hut(m.nr), m.ort.snappedf(0.1), m.ziel.snappedf(0.1), m.uhr, m.trupp != null])
				_wahr(handel >= 6, "%d Händler am Markt" % handel)
				_teil -= 1
				var kr := welt.schichtwelt.brocken as Kruste
				var h := welt.volk.trupps[1].haus
				_wahr(h >= 0 and kr.ort(h).distance_to(ich.ort) < 16.0, "die Gräber klopfen %.1f m vor einem" % (kr.ort(h).distance_to(ich.ort) if h >= 0 else -1.0))
		14: # eine Milbe gerät in den Sog, hängt an der Düse und schnalzt zurück
			var v := welt.volk
			if _seit < 0.1:
				ich.ort = Vector3(-6.0, welt.gelaende.hoehe(-6.0, -0.5), -0.5)
				ich.werkzeug_waehlen(1)
				_merk = 0.0
			if v.sogmilbe.haengt == null and _merk == 0.0 and v.liste.size() > 5:
				var m := v.liste[5]
				if _seit > 1.0:
					m.ort = v._auf(ich.ort + Vector3(1.6, 0, 0))
					m.hoch = 0.0
					ich.blicke_zu(m.ort + Vector3.UP * 0.2)
			st.saugen = _seit > 1.2
			if v.sogmilbe.haengt:
				_merk = maxf(_merk, v.sogmilbe.haengt.uhr)
			if _seit > 6.0 or (_merk > 0.5 and v.sogmilbe.haengt == null):
				_wahr(_merk > 1.0 and v.liste[5].tat != Milbenvolk.T.SOG and v.liste.size() > 20, "eine Milbe hing %.1f s an der Düse und ist wieder frei" % _merk)
		_:
			print("STADTLEBEN fertig, %d Fehler" % _fehler)
			get_tree().quit()
