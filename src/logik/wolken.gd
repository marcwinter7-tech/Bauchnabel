class_name Wolken
extends RefCounted
## Rechenregeln der Wolkenwolle (Schicht 19): Blitze, Wickeln, Fliegen, Regenmühle, Wetter, Sternschnuppen, Amboss.
## Zahlen stehen in balancing.json, Block "wolkenwolle". Grundsatz: Ein Blitz sagt nur, WO die Kraft arbeitet, nie wie viel.

const SCHUEBE := 4                       # Grau platzt ab, Weiß quillt heraus: viermal
const WETTER := ["gewitter", "watteschnee", "goldregen"]
const WETTER_PLUS := 0.05                # so viel mehr bringt jedes Wetter im Schnitt, alle drei genau gleich
const GOLD_JEDE := 20                    # beim Goldregen glänzt jede zwanzigste Flocke
const ENG_M_S := 8.0                     # so schnell fliegt man in engen Schichten
const BAUSCH_RUNDEN := 5.0               # nach so vielen Umdrehungen ist der Bausch ganz groß
const NAH_LANGSAM_M := 14.0              # so nah wird eine Sternschnuppe langsamer
const SCHNUPPE_S := 14.0                 # so lange ist sie unterwegs
const WUERFE_AKKORD := 4
## Kennung: [Name, was sich an der eigenen Figur ändert]
const WUENSCHE := {
	"fussspuren": ["Leuchtende Fußspuren", "Wo du gehst, glimmt es noch eine Weile"],
	"schweif": ["Schweif beim Fliegen", "Hinter dir zieht sich ein Sternenband"],
	"singender_sauger": ["Singender Sauger", "Dein Sauger summt eine kleine Melodie"],
	"heiligenschein": ["Regenbogen am Helm", "Ein kleiner Bogen steht über deinem Kopf"],
	"konfetti": ["Konfetti beim Landen", "Jede Landung wird gefeiert"],
	"gluehwuermchen": ["Drei Glühwürmchen", "Sie begleiten dich überallhin"],
	"eigene_wolke": ["Eigene kleine Wolke", "Sie schwebt dir nach und regnet, wenn sie lacht"],
	"glitzerschuss": ["Glitzernde Schüsse", "Was du verschießt, zieht Funken hinter sich her"],
}

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["wolkenwolle"]

# ---------- Blitze ----------

## Wolken, über die ein Blitz springt: die getroffene zuerst, dann immer die nächste. Nie weiter als kette_m von der ersten.
static func kette(bal: Balancing, orte: PackedVector3Array, start: int) -> PackedInt32Array:
	var z: Dictionary = zahlen(bal)["blitz"]
	var aus := PackedInt32Array()
	if start < 0 or start >= orte.size():
		return aus
	aus.append(start)
	while aus.size() < int(z["kette_wolken"]):
		var best := -1
		var nah := INF
		for k in orte.size():
			if k in aus or orte[k].distance_to(orte[start]) > float(z["kette_m"]):
				continue
			var d := orte[k].distance_to(orte[aus[-1]])
			if d < nah:
				nah = d
				best = k
		if best < 0:
			break
		aus.append(best)
	return aus

## Verteilt die Arbeit eines Spielers auf alle seine Stellen. Jede Stelle (eine Kette aus Wolken) bekommt gleich viel, darin jede
## Wolke gleich viel. fehlt = Arbeit, die jede Wolke noch braucht. Was übrig bleibt, geht an die anderen, zuletzt an "sonst".
## Zusammen immer die ganze Arbeit, solange es noch etwas zu tun gibt.
static func verteilen(arbeit: float, stellen: Array, fehlt: Dictionary, sonst: PackedInt32Array) -> Dictionary:
	var aus := {}
	var teile := {}
	var n := 0
	for s: PackedInt32Array in stellen:
		n += int(Array(s).any(func(k: int) -> bool: return float(fehlt.get(k, 0.0)) > 0.0))
	for s: PackedInt32Array in stellen:
		var offen := Array(s).filter(func(k: int) -> bool: return float(fehlt.get(k, 0.0)) > 0.0)
		for k: int in offen:
			teile[k] = float(teile.get(k, 0.0)) + 1.0 / (n * offen.size())
	var rest := arbeit
	while rest > 0.0 and not teile.is_empty():
		var summe := 0.0
		for k: int in teile:
			summe += teile[k]
		var runde := rest
		var fertig := []
		for k: int in teile:
			var platz := float(fehlt[k]) - float(aus.get(k, 0.0))
			var teil := minf(platz, runde * float(teile[k]) / summe)
			aus[k] = float(aus.get(k, 0.0)) + teil
			rest -= teil
			if teil >= platz:
				fertig.append(k)
		if fertig.is_empty():
			return aus
		for k: int in fertig:
			teile.erase(k)
	for k in sonst:
		if rest <= arbeit * 1e-9:
			break
		var teil := minf(rest, float(fehlt.get(k, 0.0)) - float(aus.get(k, 0.0)))
		if teil > 0.0:
			aus[k] = float(aus.get(k, 0.0)) + teil
			rest -= teil
	return aus

## Anteil eines Gewitters, der bei dieser Arbeit schon weiß geworden ist. Erst wenig, dann immer mehr.
static func geloest(arbeit: float) -> float:
	var s := floorf(clampf(arbeit, 0.0, 1.0) * SCHUEBE + 0.0001)
	return s * (s + 3.0) / (SCHUEBE * (SCHUEBE + 3.0))

## Ein Blitz mehr im Glas? Der vierte kitzelt nur und springt zurück.
static func passt(bal: Balancing, im_glas: int) -> bool:
	return im_glas < int(zahlen(bal)["blitz"]["ladungen"])

## Welcher Ton beim Fangen: Mit jedem Wurf kommt einer dazu, nach vieren ist es ein Akkord.
static func wurfton(wuerfe: int) -> int:
	return clampi(wuerfe, 0, WUERFE_AKKORD)

# ---------- Kreise mit der Maus: Wickeln und Windhose ----------

## Erkennt, ob die Maus im Kreis geht, und zählt die Umdrehungen. Zittern und gerades Schwenken zählen nicht.
class Kreis:
	var runden := 0.0                    # ganze Umdrehungen am Stück, nie negativ
	var _hin := Vector2.ZERO
	var _still := 0.0

	func schritt(maus: Vector2, dt: float, runde_s: float) -> void:
		if maus.length() < 0.0004:
			_still += dt
			if _still > 0.35: # aufgehört: Der Bausch bleibt, nur das Zählen fängt neu an
				_hin = Vector2.ZERO
			return
		_still = 0.0
		if _hin != Vector2.ZERO:
			var w := absf(_hin.angle_to(maus))
			if w < 1.2: # ein Haken ist kein Bogen
				runden += minf(w / TAU, dt / runde_s) # schneller als eine Umdrehung in runde_s wickelt niemand
			_hin = _hin.lerp(maus.normalized(), 0.6).normalized()
		else:
			_hin = maus.normalized()

	func leeren() -> void:
		runden = 0.0
		_hin = Vector2.ZERO

## Größe des Bauschs von 0 bis 1
static func bausch(runden: float) -> float:
	return smoothstep(0.0, 1.0, clampf(runden / BAUSCH_RUNDEN, 0.0, 1.0))

# ---------- Fliegen ----------

static func flugtempo(bal: Balancing, schnell: bool, eng: bool) -> float:
	var z: Dictionary = zahlen(bal)["fliegen"]
	return ENG_M_S * (1.4 if schnell else 1.0) if eng else float(z["schnell_m_s" if schnell else "tempo_m_s"])

## Neues Tempo: weich hin, weich zurück. Loslassen heißt schweben, nach einer guten halben Sekunde steht man.
static func flugschritt(tempo: Vector3, wunsch: Vector3, dt: float) -> Vector3:
	var neu := tempo.lerp(wunsch, 1.0 - exp(-dt * (4.5 if wunsch.length_squared() > 0.01 else 3.4)))
	return Vector3.ZERO if wunsch == Vector3.ZERO and neu.length() < 0.02 else neu

# ---------- Regenmühle ----------

## Der Takt kommt aus der Spielzeit des Gastgebers und ist bei allen gleich.
static func regnet(bal: Balancing, spielzeit: float) -> bool:
	var z: Dictionary = zahlen(bal)["regen"]
	return fposmod(spielzeit, float(z["an_s"]) + float(z["aus_s"])) < float(z["an_s"])

static func regen_mal(bal: Balancing, spielzeit: float) -> float:
	return float(zahlen(bal)["regen"]["mal"]) if regnet(bal, spielzeit) else 1.0

## Sekunden bis zum nächsten Wechsel
static func regen_rest(bal: Balancing, spielzeit: float) -> float:
	var z: Dictionary = zahlen(bal)["regen"]
	var t := fposmod(spielzeit, float(z["an_s"]) + float(z["aus_s"]))
	return float(z["an_s"]) - t if t < float(z["an_s"]) else float(z["an_s"]) + float(z["aus_s"]) - t

# ---------- Wetter ----------

## Was eine Flocke gerade mehr wert ist. los = laufende Nummer der Flocke. Im Schnitt bringen alle drei dasselbe.
static func wetter_mal(wetter: String, los: int) -> float:
	match wetter:
		"goldregen":
			return 1.0 + WETTER_PLUS * GOLD_JEDE if posmod(los, GOLD_JEDE) == 0 else 1.0
		"gewitter", "watteschnee":
			return 1.0 + WETTER_PLUS
	return 1.0

# ---------- Sternschnuppen ----------

static func schnuppen_alle(bal: Balancing) -> int:
	return int(zahlen(bal)["sternschnuppen"]["wuensche"])

## Der Knopf verspricht alle acht zusammen. Was noch fehlt, muss erst gefangen werden.
static func gold_fehlt(bal: Balancing, gefangen: int) -> float:
	return float(zahlen(bal)["sternschnuppen"]["gold_je_wunsch"]) * (schnuppen_alle(bal) - clampi(gefangen, 0, schnuppen_alle(bal)))

## Wo sie bei t = 0 bis 1 gerade ist: ein flacher Bogen quer über den Himmel, Mitte in Reichweite.
static func schnuppe_ort(saat: int, t: float, mitte: Vector3, weit: float) -> Vector3:
	var a := fposmod(saat * 2.399, TAU)
	var quer := Vector3(sin(a), 0, cos(a))
	var seite := Vector3(quer.z, 0, -quer.x) * (fposmod(saat * 0.618, 1.0) - 0.5) * weit * 0.6
	return mitte + seite + quer * lerpf(-weit, weit, t) + Vector3.UP * (6.0 + 9.0 * absf(t * 2.0 - 1.0))

## So viel der Bahn schafft sie in dt. Ist jemand nah, lässt sie sich Zeit.
static func schnuppe_schritt(dt: float, abstand: float) -> float:
	return dt / SCHNUPPE_S * lerpf(0.25, 1.0, smoothstep(2.0, NAH_LANGSAM_M, abstand))

## Drei Zettel, keiner doppelt und keiner, den man schon hat. Bei den letzten sind es weniger.
static func zettel(saat: int, schon: Array) -> Array[String]:
	var l: Array[String] = []
	var offen := WUENSCHE.keys().filter(func(w: String) -> bool: return w not in schon)
	var z := RandomNumberGenerator.new()
	z.seed = saat
	while l.size() < 3 and not offen.is_empty():
		l.append(offen.pop_at(z.randi() % offen.size()))
	return l

# ---------- Amboss ----------

static func amboss_voll(bal: Balancing) -> int:
	return int(zahlen(bal)["amboss"]["ladungen"])

## So viele Blitze haben die Schäfchenmilben inzwischen gebracht. Nach hoechstens_s regnet er auch ganz ohne Spieler.
static func amboss_hilfe(bal: Balancing, wartet: float) -> int:
	var z: Dictionary = zahlen(bal)["amboss"]
	var von := float(z["hilfe_nach_s"])
	return floori(clampf((wartet - von) / (float(z["hoechstens_s"]) - von), 0.0, 1.0) * int(z["ladungen"]) + 0.0001)
