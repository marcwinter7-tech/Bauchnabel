class_name Umschlag
extends Node3D
## Brunos Hochzeitskuvert: liegt zu Beginn jeder Runde bei Rocko auf dem Lagertisch, beim dritten Riesen eines von Rockos Mutter. E öffnet es, das Geld bucht Spiel.

const ORT := Vector2(-1.3, 33.4)
const NAH := 2.6
const TISCH_HOCH := 0.95
const SCHEINE := 26

var welt: Welt
var _brief: Node3D
var _ap: AnimationPlayer
var _uhr := 0.0
var _scheine: MultiMeshInstance3D
var _flug := -1.0

func aufbauen() -> void:
	name = "Umschlag"
	for b in 4:
		var w := TAU * (b + 0.5) / 4.0
		RockoPlatzhalter.teil(self, RockoPlatzhalter.rolle(0.05, 0.07, TISCH_HOCH), "HolzDunkel", Vector3(cos(w) * 0.55, TISCH_HOCH * 0.5 - 0.06, sin(w) * 0.55))
	RockoPlatzhalter.teil(self, RockoPlatzhalter.rolle(0.92, 0.92, 0.09, 28), "HolzHell", Vector3(0, TISCH_HOCH, 0))
	RockoPlatzhalter.teil(self, RockoPlatzhalter.rolle(0.62, 0.62, 0.02, 28), "Koralle", Vector3(0, TISCH_HOCH + 0.05, 0))
	_brief = Modelle.laden("umschlag")
	_brief.position.y = TISCH_HOCH + 0.09
	_brief.rotation.y = 0.35
	add_child(_brief)
	_ap = _brief.find_child("AnimationPlayer", true, false)
	_brief.visible = Spiel.stand.umschlag > 0.0
	Spiel.umschlag_offen.connect(_geoeffnet)

func liegt() -> bool:
	return Spiel.stand.umschlag > 0.0

func nah(ort: Vector3) -> bool:
	return liegt() and Vector2(ort.x, ort.z).distance_to(ORT) < NAH and ort.y > -4.0

func aufforderung() -> String:
	return "E: Umschlag von Rockos Mutter. „Für unterwegs. Und esst was Ordentliches.“" if Riese.bei_groesstem() else "E: Umschlag öffnen. „Für euren Neuanfang. Euer Bruno.“"

func _geoeffnet(betrag: float) -> void:
	_ap.play("oeffnen")
	_flug = 0.0
	Klang.spiele("brief_landet", global_position)
	Klang.spiele("muenze", global_position, 0.8)
	Klang.spiele_flach("fund_nehmen")
	welt.einblendung.emit("+%s Umzugsgeld" % Zahlen.geld(betrag), "Mit R kauft ihr damit eure bekannten Stufen zurück.")
	_scheine_bauen()

func _scheine_bauen() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = RockoPlatzhalter.kasten(0.34, 0.008, 0.16)
	mm.instance_count = SCHEINE
	_scheine = MultiMeshInstance3D.new()
	_scheine.multimesh = mm
	_scheine.material_override = Look.stoff("Gruen")
	_scheine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_scheine)

func _process(dt: float) -> void:
	position = Vector3(ORT.x, welt.gelaende.hoehe(ORT.x, ORT.y) + welt.gelaende.versatz(ORT.x, ORT.y), ORT.y)
	_uhr += dt
	if liegt(): # hüpft alle paar Schläge kurz, damit man ihn sieht
		_brief.visible = true
		var h := fposmod(_uhr, 2.5)
		_brief.position.y = TISCH_HOCH + 0.09 + (sin(h / 0.4 * PI) * 0.16 if h < 0.4 else 0.0)
	else:
		_brief.position.y = TISCH_HOCH + 0.09
	if _flug >= 0.0:
		_flug += dt
		for k in SCHEINE:
			var t := maxf(0.0, _flug - k * 0.035)
			var w := k * 2.399
			var weit := (0.5 + 0.11 * (k % 9)) * (1.0 - exp(-t * 1.6))
			var o := Vector3(cos(w) * weit, TISCH_HOCH + 0.1 + 3.4 * t * exp(-t * 0.75) - 0.32 * t * t * (0.7 + 0.05 * (k % 7)), sin(w) * weit)
			var gross := clampf(t * 8.0, 0.0, 1.0) * clampf((o.y + 0.4) * 3.0, 0.0, 1.0)
			_scheine.multimesh.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(sin(t * 5.0 + k), t * 2.0 + k, cos(t * 4.0 + k * 2.0))).scaled(Vector3.ONE * maxf(gross, 0.001)), o))
		if _flug > 6.0:
			_flug = -1.0
			_scheine.queue_free()
