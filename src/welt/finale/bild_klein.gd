class_name BildKlein
extends Finalebild
## Bild 1: Ganz klein. Er sitzt im strahlenden Ring, schlottert und versucht, ihn mit seinen kurzen Armen zuzudecken.
## Es geht erst weiter, wenn ihm jemand das Mützchen aufsetzt. Bis dahin darf man in Ruhe fertig räumen.

const NAH := 3.4
const ZUDECKEN_ALLE_S := 13.0
const HINHALTEN_NAH := 7.0

var _muetze: Node3D
var _wartet := 0.0                    # so lange steht schon jemand mit der Mütze bei ihm
var _da := 0.0                        # die Mütze erscheint
var _haengt := Feder.new(90.0, 9.0)
var _hin := false                     # er zeigt selbst auf seinen Kopf

func _nest() -> Urfusselnest:
	return welt.schichtwelt.nest

func schritt(dt: float) -> void:
	var fig := _nest().figur
	if alle(0.5) and welt.ich.ort.distance_to(fig.ort) < 16.0:
		welt.volk.gasse(welt.ich.ort, fig.ort)
	if jetzt(3.0):
		fig.tut("schauen", 0.4)
		Klang.spiele("ur_quiek", fig.ort + Vector3.UP * 0.7, 1.25, 0.8)
	if jetzt(6.5):
		welt.hinweis.emit("So klein ist er also. Und er friert.")
	if f.t > 8.0 and int((f.t - 8.0) / ZUDECKEN_ALLE_S) != int((f.vorher - 8.0) / ZUDECKEN_ALLE_S) or jetzt(8.0):
		fig.tut("zudecken", 0.3)
		Klang.spiele("ur_seufzt", fig.ort + Vector3.UP * 0.7, 1.35, 0.7)
	Klang.schleife("ur_schlottert", 0.5 * clampf(1.0 - welt.ich.ort.distance_to(fig.ort) / 14.0, 0.0, 1.0))
	_muetze_zeigen(dt)

func _bereit() -> bool:
	return Spiel.ist_bereit() and f.t > 9.0

## Die Mütze hält, wer ihm am nächsten ist.
func _traeger() -> Spieler:
	var bester: Spieler = null
	for s: Spieler in welt.spieler.values():
		if bester == null or s.ort.distance_squared_to(_nest().figur.ort) < bester.ort.distance_squared_to(_nest().figur.ort):
			bester = s
	return bester

func _muetze_zeigen(dt: float) -> void:
	var fig := _nest().figur
	var s := _traeger()
	var weit := s.ort.distance_to(fig.ort) if s else INF
	var soll := _bereit() and weit < 16.0
	if soll and _muetze == null:
		_muetze = Modelle.laden("muetzchen")
		add_child(_muetze)
		Klang.spiele_flach("fund_nehmen", 1.2, 0.5)
		welt.hinweis.emit("Da ist noch etwas in der Tasche: ein Mützchen aus dem roten Garn von Schicht 2.")
	_da = move_toward(_da, 1.0 if soll else 0.0, dt / 0.5)
	if _muetze == null:
		return
	_muetze.visible = _da > 0.0 and s != null
	if not _muetze.visible:
		return
	_haengt.stoss(Vector3(-s.steuerung.dreh.x * 6.0, -s.tempo.y * dt * 0.4, 0) if s.lokal else Vector3.ZERO)
	var h := _haengt.schritt(dt)
	if s.lokal: # in der linken Hand vor dem Bild, sie nickt beim Laufen mit
		var k := s.kamera.global_transform
		var lage := Vector3(-0.27 + h.x * 0.02, -0.30 - 0.5 * (1.0 - smoothstep(0.0, 1.0, _da)) + 0.012 * sin(f.t * 2.0) + h.y * 0.02, -0.62)
		_muetze.global_transform = Transform3D(k.basis * Basis.from_euler(Vector3(0.5, 0.4 + h.x * 0.05, -0.15 + h.x * 0.05)) * Basis.from_scale(Vector3.ONE * 0.62), k * lage)
	else:
		_muetze.global_transform = Transform3D(s.global_basis, s.global_position + Vector3.UP * 1.15 + (fig.ort - s.ort).normalized() * 0.5)
	if weit < HINHALTEN_NAH:
		_wartet += dt
		if _wartet > float(Urnest.zahlen(Spiel.bal)["finale"]["muetze_wartet_s"]) and not _hin:
			_hin = true
			fig.tut("winken", 0.3)
			Klang.spiele("ur_quiek", fig.ort + Vector3.UP * 0.7, 1.4)
			welt.hinweis.emit("Er zeigt auf seinen Kopf.")

func _nah() -> bool:
	return _bereit() and _da >= 1.0 and welt.ich.ort.distance_to(_nest().figur.ort) < NAH

func aufforderung() -> String:
	return "E: Mützchen aufsetzen" if _nah() else ""

func wohin() -> Variant:
	return _nest().figur.ort if _bereit() else null

func benutzen() -> bool:
	if not _nah():
		return false
	f.sagen("muetze")
	return true

func gesagt(_wer: int, was: String, _wert: Variant) -> void:
	if was == "muetze" and Spiel.bin_gastgeber() and Spiel.ist_bereit():
		welt.durchbruch()
		f.weiter()

func enden() -> void:
	Klang.schleife("ur_schlottert", 0.0)
