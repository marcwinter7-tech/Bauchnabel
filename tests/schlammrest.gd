extends Node
## Schicht 4: Es muss immer etwas zu tun geben. Alle Inseln, die man sieht, sind weg, und was oben schwamm, ist aufgesaugt.
## Vom Brei ist dann oft noch etwas übrig, das niemand sieht. Trotzdem muss die nächste Insel auftauchen.
## Und die Tauchpumpe darf nicht von selbst auf dem Ufer landen, wenn man sie in den Schlamm geworfen hat.
## godot --headless --path . --fixed-fps 30 res://tests/schlammrest.tscn

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	var fehler := 0
	for anteil: float in [0.1, 0.3, 0.5, 0.6, 0.7, 0.8]:
		Spiel.neues_spiel(97)
		Ausgangsstand.setzen(4)
		Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"]) * anteil
		var sz: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
		add_child(sz)
		var sw: Schichtwelt = (sz.get_node("Welt") as Welt).schichtwelt
		var b := sw.brocken
		for i in 90: # der Spiegel sinkt auf seine Höhe, was herausragt, ist abgebaut
			sw.see.masse.spiegel = sw.see._soll()
			for k in b.liste.size():
				if b.liste[k].frei:
					b.liste[k].rest = 0.0; b.liste[k].frei = false; b.liste[k].bild.visible = false
			await get_tree().process_frame
		sw.see.masse.brei = 400.0
		sw.decke.leeren()
		sw.decke.fuellen()
		while sw.decke.liegt() > 0: # aufsaugen, bis nichts mehr zu sehen ist
			sw.see.masse.brei *= 0.97
			sw.decke.leeren()
			sw.decke.fuellen()
		var rest := sw.see.masse.brei
		var s := 0.0
		while s < 12.0 and _frei(b) == 0:
			s += 1.0 / 30.0
			await get_tree().process_frame
		var gut := _frei(b) > 0
		fehler += 0 if gut else 1
		print("%s  %d %% geschafft, noch %d Brei, aber nichts davon zu sehen, nach %.1f s ragen %d Inseln heraus" % ["ok" if gut else "FEHLER", 100 * anteil, rest, s, _frei(b)])
		remove_child(sz)
		sz.free()
	fehler += await _pumpe()
	print("SCHLAMMREST: %d Fehler" % fehler)
	get_tree().quit(1 if fehler > 0 else 0)

## Viele Würfe dicht an Inseln und Ufer: Wer nass landet, muss nass bleiben.
func _pumpe() -> int:
	seed(4)
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(4)
	Spiel.stand.stufen["tauchpumpe"] = 1
	var sz: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	add_child(sz)
	var w: Welt = sz.get_node("Welt")
	var sw := w.schichtwelt
	for i in 5: await get_tree().process_frame
	var nass := 0
	var gestrandet := 0
	var enge := 0
	for v in 6000:
		var o := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 16.0
		var z := sw.hindernis_weg(Vector3(o.x, w.gelaende.hoehe(o.x, o.y), o.y), 0.8)
		if not sw.see.masse.im_schlamm(z.x, z.z):
			continue
		var t := z # hier schieben Insel und Ufer von zwei Seiten: solche Stellen alle, sonst nur ein paar zum Vergleich
		for i in 5: t = sw.hindernis_weg(Vector3(t.x, w.gelaende.hoehe(t.x, t.z), t.z), 0.7)
		var eng := not sw.see.masse.im_schlamm(t.x, t.z)
		if not eng and v % 150 > 0 or eng and enge >= 60:
			continue
		enge += 1 if eng else 0
		nass += 1
		var hier := Vector2(z.x, z.z).move_toward(Vector2.ZERO, 6.0)
		w.ich.ort = Vector3(hier.x, w.gelaende.hoehe(hier.x, hier.y), hier.y)
		sw.pumpen._wurf.rpc(z, z)
		for i in 60:
			w.ich.tempo = Vector3.ZERO
			await get_tree().process_frame
		var p: Tauchpumpe.Pumpe = sw.pumpen.pumpen[w.ich.id]
		gestrandet += 0 if p.nass else 1
		sw.pumpen._weg(p)
	print("%s  Pumpe %d mal in den Schlamm geworfen, davon %d mal in eine Enge, %d mal lag sie kurz darauf trocken" % ["ok" if gestrandet == 0 and enge > 5 else "FEHLER", nass, enge, gestrandet])
	remove_child(sz)
	sz.free()
	return 0 if gestrandet == 0 and enge > 5 else 1

func _frei(b: Brocken) -> int:
	return b.liste.filter(func(x: Variant) -> bool: return x.frei).size()
