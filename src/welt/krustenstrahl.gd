class_name Krustenstrahl
extends Node3D
## Schicht 10: der Strahl des Laserpointers auf Fell und Krusten des Urfussels, für alle Spieler. Gerechnet wird in krustenwerk.gd.

const WEIT := 22.0                    # so lang ist er, wenn er nichts trifft

var welt: Welt
var _netz: Array[MultiMeshInstance3D]
var _hell := {}                       # Spieler -> 0 bis 1, geht weich an und aus

func aufbauen(w: Welt) -> void:
	welt = w
	name = "Krustenstrahl"
	_netz = Look.strahlen_bauen(self, 4)

func _process(dt: float) -> void:
	var l := []
	for s: Spieler in welt.spieler.values():
		var an := s.werkzeug == "laserpointer" and s.im_nabel() and (s.laser.an if s.lokal else s.figur.arbeitet)
		_hell[s.id] = move_toward(float(_hell.get(s.id, 0.0)), 1.0 if an else 0.0, dt * 7.0)
		if _hell[s.id] <= 0.01:
			continue
		var von: Vector3 = s.muendung()["ort"] if s.lokal else s.auge() + s.blick() * 0.5 - Vector3.UP * 0.35
		var br := welt.schichtwelt.brocken
		var k := br.im_blick(s.auge(), s.blick(), float(Krustenwerk.WEITE["laserpointer"]))
		var bis := s.auge() + s.blick() * WEIT
		if k >= 0:
			bis = br.ort(k).move_toward(s.auge(), br.groesse(br.liste[k]) * 0.7)
		else: # bis auf den Boden
			var grund := welt.gelaende.hoehe(bis.x, bis.z)
			if bis.y < grund:
				bis = s.auge().lerp(bis, clampf((s.auge().y - grund) / maxf(s.auge().y - bis.y, 0.01), 0.05, 1.0))
		l.append([von, bis, Lichtwerk.ton(s.id), _hell[s.id], 0.0])
	Look.strahlen_setzen(_netz, l)
