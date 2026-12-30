extends Node
## Admin-Modus zum Ausprobieren (Autoload "Admin"). Beim Einschalten wird der echte Stand gesichert und kopiert, danach
## läuft alles auf der Kopie (Platz 91). "Zurück" lädt den echten Stand wieder, genau wie er beim Einschalten war.
## Zu mehreren: Nur der Gastgeber schaltet ein und verändert den Stand, das gilt dann für alle. Fliegen und Anzeige hat jeder für sich.

signal geaendert                       # an, aus oder ein Schalter
signal meldung(text: String)

const PLATZ := 91
const ZEITEN := [0.0, 0.25, 0.5, 1.0, 2.0, 4.0]
const STEHT := 0.001                   # ganz ohne Zeit würde überall durch null geteilt
const LAGERPLATZ := Vector2(1.0, 34.0)

var an := false
var fliegt := false
var anzeige_weg := false
var haende_weg := false
var helfer_ruhen := false               # sonst räumen späte Helfer eine frühe Schicht in Sekunden leer
var zeit := 1.0
var aufgedeckt := false                # Marc will das Ende wirklich sehen
var baut := false                      # die Welt wird gerade ausgetauscht
var echt_dt := 0.0                     # wirkliche Sekunden seit dem letzten Bild, auch bei angehaltener Zeit
var echt_text := ""                    # wo das echte Spiel steht, für das Menü
var szene: Node                        # die laufende Spielszene, meldet sich selbst an

var _echter_platz := 0
var _heimweg: Dictionary = {}          # wo man beim Einschalten stand
var _uhr := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
	Netz.mitspieler_da.connect(func(id: int) -> void:
		if an and Spiel.bin_gastgeber():
			_an_setzen.rpc_id(id, true))
	Netz.getrennt.connect(func(_g: String) -> void: vergessen())

func welt() -> Welt:
	return szene.get("welt") as Welt if is_instance_valid(szene) else null

func _process(_dt: float) -> void:
	var jetzt := Time.get_ticks_usec()
	echt_dt = clampf((jetzt - _uhr) / 1e6, 0.0, 0.05)
	_uhr = jetzt
	var w := welt()
	if not an or w == null or w.ich == null:
		return
	(szene.get("anzeige") as CanvasLayer).visible = not anzeige_weg
	if haende_weg:
		w.ich.ansicht.visible = false
	if zeit != 1.0 and Netz.verbunden:
		zeit_setzen(1.0)
	# Zeitlupen des Spiels gehen vor. Danach steht das Tempo wieder auf 1, dann gilt das gewählte
	if zeit != 1.0 and not baut and not w.anfall.laeuft:
		var soll := 1.0 if _tafel_offen() else maxf(zeit, STEHT)
		if Engine.time_scale in [1.0, maxf(zeit, STEHT)]:
			Engine.time_scale = soll

## Werkstatt, Umbaubank und Karten brauchen ihre eigene Zeit, sonst ließe sich dort nichts annähen.
func _tafel_offen() -> bool:
	for name: String in ["tafel", "wurz", "umbau", "milbenkarte", "basarkarte", "ende", "pause"]:
		var t := szene.get(name) as CanvasLayer
		if t and t.visible:
			return true
	return false

func darf() -> bool:
	return an and not baut and Spiel.bin_gastgeber() and welt() != null and not welt().anfall.laeuft

func _darf_oder_sagen() -> bool:
	if darf():
		return true
	if an and not baut:
		sagen("Das kann nur, wer das Spiel geöffnet hat." if not Spiel.bin_gastgeber() else "Erst niest Bruno fertig.")
	return false

## Ins offene Menü, sonst als Hinweis ins Bild
func sagen(text: String) -> void:
	var m := szene.get("admin") as CanvasLayer if is_instance_valid(szene) else null
	if m and m.visible:
		meldung.emit(text)
	elif welt():
		welt().hinweis.emit(text)

# ---------- Ein und aus ----------

func einschalten() -> bool:
	if an or baut or welt() == null or not Spiel.laeuft or not Spiel.bin_gastgeber() or welt().anfall.laeuft:
		sagen("Das geht gerade nicht. Versuch es gleich noch einmal.")
		return false
	if not Spiel.auf_kopie_wechseln(PLATZ):
		sagen("Dein Spielstand ließ sich nicht sichern, darum bleibt der Admin-Modus aus.")
		return false
	_echter_platz = Spiel.kopie_von
	echt_text = "Schicht %d, %s" % [Spiel.stand.schicht_nr, Zahlen.geld(Spiel.stand.geld)]
	_an_setzen.rpc(true)
	return true

@rpc("authority", "call_local", "reliable")
func _an_setzen(ja: bool) -> void:
	if ja == an:
		return
	if ja:
		an = true
		if welt() and welt().ich:
			_heimweg = _wo()
		if not Spiel.bin_gastgeber() and welt():
			welt().hinweis.emit("Admin-Modus ist an: Ab jetzt ist alles nur zum Ausprobieren. F1 öffnet das Menü.")
	else:
		vergessen()
	geaendert.emit()

## Alles auf Anfang, ohne etwas zu laden. Auch wenn man das Spiel verlässt oder die Verbindung weg ist.
func vergessen() -> void:
	var war := an
	if war:
		_zeigen_wie_immer()
		Engine.time_scale = 1.0
	an = false
	fliegt = false
	anzeige_weg = false
	haende_weg = false
	helfer_ruhen = false
	aufgedeckt = false
	zeit = 1.0
	if war:
		geaendert.emit()

func _zeigen_wie_immer() -> void:
	var w := welt()
	if w and w.ich:
		(szene.get("anzeige") as CanvasLayer).visible = true
		w.ich.ansicht.visible = not w.ich.gefuehrt.is_valid()

## Zurück zum echten Spiel. Von der Kopie bleibt nichts übrig.
func zurueck() -> void:
	if not _darf_oder_sagen():
		return
	var s := Speicher.laden(_echter_platz)
	if s == null:
		sagen("Dein echter Spielstand ließ sich gerade nicht öffnen. Er liegt unverändert da, bitte starte das Spiel neu.")
		return
	await _tauschen(s, {"heim": true}, _echter_platz)
	_an_setzen.rpc(false)
	sagen("Willkommen zurück. Alles ist wieder wie vor dem Admin-Modus.")

# ---------- Die Welt austauschen ----------

## Neuer Stand für alle: Vorhang zu, Welt neu bauen, Vorhang auf. wohin sagt jedem Rechner, wo er danach steht.
func _tauschen(s: Spielstand, wohin: Dictionary, platz: int) -> void:
	_vorhang.rpc(wohin)
	for i in 3: # der Vorhang muss erst zu sehen sein
		await get_tree().process_frame
	if not is_instance_valid(szene): # inzwischen ins Hauptmenü gegangen
		return
	Spiel.stand_austauschen(s, platz, Netz.mitspieler.size() if Netz.verbunden else 0)
	while baut:
		await get_tree().process_frame

@rpc("authority", "call_local", "reliable")
func _vorhang(wohin: Dictionary) -> void:
	baut = true
	Engine.time_scale = 1.0
	var da := _wo() if welt() and welt().ich else {}
	var alt := szene
	var v := Adminvorhang.new()
	get_tree().root.add_child(v)
	var bis := Time.get_ticks_msec() + 60000
	while Spiel.laeuft and (szene == alt or welt() == null or welt().ich == null) and Time.get_ticks_msec() < bis:
		await get_tree().process_frame
	if Spiel.laeuft and welt() and szene != alt:
		_hinstellen(wohin, da)
		for i in 12: # so viele Bilder darf sich die neue Welt im Verborgenen einpendeln
			await get_tree().process_frame
	baut = false
	v.aufziehen()

func _wo() -> Dictionary:
	var i := welt().ich
	return {"ort": i.ort, "gier": i.gier, "nick": i.nick, "schicht": Spiel.stand.schicht_nr}

func _hinstellen(wohin: Dictionary, da: Dictionary) -> void:
	var w := welt()
	if wohin.has("schicht"):
		var nr := int(wohin["schicht"])
		if nr >= 2:
			_in_den_nabel()
			if nr == 7 and w.volk.ankunft.uhr < 0.0:
				w.volk.ankunft.beginnen()
		var t := Thema.fuer(nr) if nr >= 2 else null
		w.einblendung.emit.call_deferred(t.titel if t else "Schicht 1: Der Haardschungel", t.unter if t else "Alles steht wieder wie am Anfang.")
		return
	var z := _heimweg if wohin.has("heim") else da
	if not z.is_empty() and int(z["schicht"]) == Spiel.stand.schicht_nr:
		var o: Vector3 = z["ort"]
		o.y = maxf(o.y, w.standhoehe(o.x, o.z))
		_setzen(o, z["gier"], z["nick"])

func _setzen(o: Vector3, gier: float, nick: float) -> void:
	var i := welt().ich
	i.ort = o
	i.tempo = Vector3.ZERO
	i.gier = gier
	i.nick = nick

func _in_den_nabel() -> void:
	var w := welt()
	var o := Vector3(2.0, 0.0, 10.0)
	o.y = w.standhoehe(o.x, o.z) + 7.0
	_setzen(o, 0.0, -0.45)

# ---------- Hinkommen ----------

## Nur noch einmal gefragt wird, was die Überraschung am Ende verrät.
func braucht_ja(nr: int) -> bool:
	return Adminwerk.gesperrt(Spiel.stand, nr, aufgedeckt)

func zur_schicht(nr: int) -> void:
	if not _darf_oder_sagen() or nr not in Adminwerk.gebaute() or braucht_ja(nr):
		return
	var s := Spiel.stand_kopieren()
	Adminwerk.springen(Spiel.bal, s, nr)
	helfer_ruhen = true
	await _tauschen(s, {"schicht": nr}, PLATZ)
	sagen("Schicht %d ist noch im Bau: Manche Sachen sind nur Platzhalter." % nr if Riese.baustelle(Spiel.bal, nr) else "Schicht %d ist frisch. Die Helfer ruhen, damit alles liegen bleibt." % nr)

func _steht_frei() -> bool:
	var i := welt().ich
	if baut or i.gebunden or i.sitzt or i.gefuehrt.is_valid() or welt().reitmilbe.reitet:
		sagen("Steig erst aus oder lass los, dann geht es.")
		return false
	return true

func zum_lager() -> void:
	if an and welt() and _steht_frei():
		_setzen(Vector3(LAGERPLATZ.x, welt().gelaende.hoehe(LAGERPLATZ.x, LAGERPLATZ.y), LAGERPLATZ.y), -0.5, -0.05)
		sagen("Du stehst im Lager.")

func hinunter() -> void:
	if not an or welt() == null or not _steht_frei():
		return
	if welt().schichtwelt == null:
		sagen("Der Nabel ist noch zu. Erst muss der Haarpfropf weg.")
		return
	_in_den_nabel()
	sagen("Du fällst in Schicht %d." % Spiel.stand.schicht_nr)

func fertig_raeumen() -> void:
	if not _darf_oder_sagen():
		return
	if Spiel.stand.unten_offen():
		sagen("Diese Schicht ist schon geschafft.")
	else:
		Spiel.admin_fertig()
		sagen("Schicht %d ist geräumt. Links oben steht, wie das Finale losgeht." % Spiel.stand.schicht_nr)

func durchbrechen() -> void:
	if not _darf_oder_sagen() or braucht_ja(Spiel.stand.schicht_nr + 1):
		return
	if Spiel.stand.unten_offen():
		sagen("Tiefer geht es noch nicht.")
	else:
		welt().durchbruch()
		sagen("Durchgebrochen!")

# ---------- Freischalten ----------

func _umbau_am_stand(was: Callable, text: String) -> void:
	if not _darf_oder_sagen():
		return
	Spiel.sichern() # die Welt schreibt hinein, wie es gerade aussieht
	var s := Spiel.stand_kopieren()
	was.call(s)
	await _tauschen(s, {}, PLATZ)
	sagen(text)

func skilltree_voll() -> void:
	await _umbau_am_stand(func(s: Spielstand) -> void: Adminwerk.skilltree_voll(Spiel.bal, s, Adminwerk.grenze(s, Adminwerk.gebaute()[-1], aufgedeckt)), "Alles angenäht. Mit Tab siehst du den ganzen Skilltree.")

func skilltree_leer() -> void:
	await _umbau_am_stand(func(s: Spielstand) -> void: Adminwerk.skilltree_leer(s), "Der Skilltree ist wieder leer.")

func extras_voll() -> void:
	await _umbau_am_stand(func(s: Spielstand) -> void: Adminwerk.extras_voll(Spiel.bal, s, Adminwerk.grenze(s, Adminwerk.gebaute()[-1], aufgedeckt)), "Umbauten und Nieswurz sind da. Taste 5 nimmt den Umbau in die Hand.")

func geld_geben(betrag: float) -> void:
	if _darf_oder_sagen():
		Spiel.admin_geld(betrag)
		sagen("Du hast jetzt %s." % Zahlen.geld(Spiel.stand.geld))

func knoepfe_geben() -> void:
	if _darf_oder_sagen():
		Spiel.admin_marken(50, 50)
		sagen("50 Perlmuttknöpfe und 50 Hatschis dazu.")

# ---------- Ereignisse ----------

func niesen() -> void:
	if not _darf_oder_sagen():
		return
	if not _steht_frei():
		return
	flug_setzen(false)
	zeit_setzen(1.0)
	zum_lager()
	if Spiel.admin_niesen():
		sagen("Bruno holt Luft. E halten zum Festhalten!")

func nacht() -> void:
	if not _darf_oder_sagen():
		return
	var n := welt().nacht
	if n.laeuft() or n.dunkel() > 0.0 or n._verhindert(false):
		sagen("Gerade passt keine Nacht dazwischen. Versuch es gleich noch einmal.")
	else:
		n._los.rpc()
		sagen("Bruno zieht sein Shirt herunter.")

func lachen() -> void:
	if not _darf_oder_sagen():
		return
	var k := welt().kitzel
	if not Spiel.frei("kitzelrausch"):
		sagen("Dafür braucht es die Kitzelfeder. Schalte erst den Skilltree frei.")
	elif k.lacht() or k._verhindert():
		sagen("Gerade kann Bruno nicht lachen. Versuch es gleich noch einmal.")
	else:
		k.regel.rausch = 0.0
		k.regel.pause = 0.0
		k.regel.anzeige = 100.0
		k._ausloesen.rpc_id(1)
		sagen("Bruno lacht!")

func knurren() -> void:
	if _darf_oder_sagen():
		Spiel._ereignis.rpc("magenknurren")
		sagen("Brunos Magen knurrt.")

func gold() -> void:
	if _darf_oder_sagen():
		welt()._gold_rest = Welt.GOLD_S
		sagen("Eine Minute Goldregen über dem Lager.")

# ---------- Ansehen, jeder für sich ----------

func flug_setzen(ja: bool) -> void:
	var w := welt()
	if not an or w == null or ja == fliegt:
		return
	if ja and not _steht_frei():
		return
	fliegt = ja
	if ja:
		Freiflug.beginnen()
	else:
		Freiflug.beenden(w.ich)
	geaendert.emit()

func anzeige_setzen(weg: bool) -> void:
	if an:
		anzeige_weg = weg
		geaendert.emit()

func helfer_setzen(ruhen: bool) -> void:
	if _darf_oder_sagen():
		helfer_ruhen = ruhen
		sagen("Die Helfer machen Pause." if ruhen else "Die Helfer räumen wieder.")
		geaendert.emit()

func haende_setzen(weg: bool) -> void:
	if an:
		haende_weg = weg
		if not weg and welt() and welt().ich:
			welt().ich.ansicht.visible = not welt().ich.gefuehrt.is_valid()
		geaendert.emit()

func zeit_setzen(z: float) -> void:
	if not an:
		return
	if z != 1.0 and Netz.verbunden:
		sagen("Zu mehreren läuft die Zeit für alle gleich.")
		return
	zeit = z
	if not baut and welt() and not welt().anfall.laeuft:
		Engine.time_scale = maxf(z, STEHT)
	geaendert.emit()
