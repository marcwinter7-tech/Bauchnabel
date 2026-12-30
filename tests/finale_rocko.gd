extends "res://tests/finale.gd"
## Rockos Finale wie ein Mensch: alle sieben Bilder, Speichern und Laden mittendrin (laden=1), danach die neue Runde oder das Lager.
## godot --headless --path . --fixed-fps 30 res://tests/finale_rocko.tscn -- [ab=1..7] [bis=1..7] [laden=1]
## Zu zweit: werkzeuge/koop.sh finale_rocko ab=1. Bilder wie in finale.gd: fotos=4:35,7:50 aus=/tmp/bilder

func _letztes() -> int:
	return 7

func _schicht() -> int:
	return 16

func _anstossen() -> void:
	var h := welt.schichtwelt.wurmhoehle # die Schleife ist schon aufgegangen, er sitzt im Glas
	h.schleife.stand = Wurmschleife.S.FERTIG
	h.figur.visible = false
	if _ab == 1:
		welt.durchbruch()

func _b1(b_: Finalebild) -> void:
	var b := b_ as RockoTelefon
	if _einmal("start"): _wahr(Spiel.stand.unten_offen(), "der Durchbruch ist gebucht")
	welt.ich.steuerung.benutzen = _seit > 10.0
	if _seit > 9.0 and _einmal("kippt"): _wahr(absf(welt.ich.schieflage.z) > 0.2, "die Höhle kippt (%.0f Grad)" % rad_to_deg(welt.ich.schieflage.z))
	if _seit > 11.0 and _einmal("haelt"): _wahr(b.haelt, "Festhalten geht")

var _x := 0.0
func _b2(b_: Finalebild) -> void:
	var b := b_ as RockoHinauf
	var st := welt.ich.steuerung
	st.laufen = Vector2(0.4 * sin(_seit), 1.0 if fmod(_seit, 6.0) < 4.0 else 0.0)
	st.springen = fmod(_seit, 5.0) < 0.04
	if b.x < _x - 0.01 and _einmal("rueck"): _wahr(false, "es geht rückwärts")
	_x = b.x
	if _seit > 25.0 and _einmal("mitte"): _wahr(b.x > 45.0 and b.x < 110.0, "nach der halben Zeit in der Mitte des Gangs (%.0f m)" % b.x)
	if _seit > 47.0 and _einmal("aus"): _wahr(b.x > Nabeltunnel.LANG - 14.0, "am Ende draußen (%.0f m)" % b.x)

func _b3(b_: Finalebild) -> void:
	var b := b_ as RockoNachtfahrt
	welt.ich.steuerung.benutzen = _seit > 12.0 and _seit < 30.0
	if _seit > 16.0 and _einmal("glas"): _wahr(b._halter == welt.ich.id or _rolle != "", "das Glas geht hoch")
	if _seit > 34.0 and _einmal("ab"): _wahr(b._halter == 0, "und wieder herunter")
	if _seit > 60.0 and _einmal("weg"): _wahr(b.weg > RockoNachtfahrt.TUNNEL.y, "der Tunnel liegt hinter uns")

func _b4(b_: Finalebild) -> void:
	var b := b_ as RockoMutti
	if _laden and _seit > 8.0 and _einmal("laden"):
		_speichern_und_laden()
		return
	if _seit > 35.0 and _einmal("auge"): _wahr(b._auge.visible, "Mutti schaut herein")
	if _seit > 53.0 and _einmal("kuchen"): _wahr(b._kruemel != null and b._kruemel.position.y < 4.0, "der Kuchenkrümel liegt")

func _b5(b_: Finalebild) -> void:
	var b := b_ as RockoKonzert
	var ich := welt.ich
	if not b._hat.has(ich.id):
		var k := 1 if _rolle != "gast" else 4
		if _seit > 3.0 and _geh(b.tisch.position, 3.0):
			var w := TAU * k / 6.0 + PI
			ich.blicke_zu(b.tisch.position + Vector3(sin(w) * 1.35, 1.25, cos(w) * 1.35))
			if b._nahes() >= 0: _e()
		return
	if _einmal("hat"): _wahr(true, "Instrument in der Hand: %s" % RockoKonzert.NAMEN[b._hat[ich.id]])
	ich.steuerung.saugen = fmod(_seit, 0.8) < 0.1
	if _seit > RockoKonzert.LIED + 65.0 and _einmal("wurm"): _wahr(welt.finale.glas.deckel_auf > 0.5, "der Deckel ist offen, der Wurm singt")

func _b6(b_: Finalebild) -> void:
	var b := b_ as BildAndenken
	super._b7(b)

func _b7(b_: Finalebild) -> void:
	var b := b_ as RockoPfeffer
	if b._nah(): _e()
	elif b.u < 0.0 and _seit > 8.0: _geh(b._ort, 4.0)
	welt.ich.steuerung.benutzen = welt.ich.steuerung.benutzen or b.u > 1.0
	if b.u > 1.0 and _einmal("bord"): _wahr(b._an_bord.has(welt.ich.id), "ich bin an Bord")
	if b.u > 30.0 and _einmal("oben"): _wahr(b._draussen and welt.ich.ort.distance_to(b.arche.position) < 9.0, "die Arche steigt mit mir")
	if b.u > RockoPfeffer.STILL and _einmal("schluss"): _wahr(b.ganz_ansehen(), "der letzte Blick lässt sich nicht überspringen")

## Solange es Schicht 17 noch nicht gibt, geht es danach im Lager weiter.
func _runde_pruefen() -> void:
	if Riese.gebaut(Spiel.bal, 17):
		super()
	else:
		_wahr(Spiel.stand.schicht_nr == 16 and Spiel.stand.rocko.get("wurm_im_glas", false), "zurück im Lager, der Wurm wohnt im Glas")
	_wahr(_ab > 6 or "goldenes_plektrum" in Spiel.stand.andenken or Spiel.stand.andenken.size() >= 1, "Andenken ist da: %s" % [Spiel.stand.andenken])
