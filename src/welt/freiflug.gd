class_name Freiflug
extends RefCounted
## Fliegen im Admin-Modus: dorthin, wo man hinschaut, durch alles hindurch, nur nie unter die Haut.
## Rechnet mit wirklicher Zeit, damit man auch bei angehaltener Zeit umherfliegen kann.

const LANGSAM := 2.0
const SCHNELL := 90.0
const STUFE := 1.25                   # je Raste am Mausrad
const WEIT := 85.0                    # so weit weg vom Nabel, dahinter ist der Bauch nur gemalt
const HOCH := 48.0
const VON_OBEN := 6.0                 # ab dieser Höhe läuft der Haarwald am Rand weich aus
const LUFT := 0.3                     # Abstand der Füße zum Boden

static var tempo := 14.0
static var _v := Vector3.ZERO

static func beginnen() -> void:
	_v = Vector3.ZERO

static func schritt(s: Spieler) -> void:
	var dt := Admin.echt_dt
	var st := s.steuerung
	if st.werkzeug in [3, 4]: # das Mausrad regelt hier das Tempo
		tempo = clampf(tempo * (STUFE if st.werkzeug == 4 else 1.0 / STUFE), LANGSAM, SCHNELL)
		st.werkzeug = 0
	var rechts := Vector3(cos(s.gier), 0, -sin(s.gier))
	var wunsch := s.blick() * st.laufen.y + rechts * st.laufen.x + Vector3.UP * (float(st.springen_halten) - float(st.rutschen))
	_v = _v.lerp(wunsch.limit_length(1.0) * tempo, 1.0 - exp(-dt * 9.0))
	s.ort = grenzen(s.welt, s.ort + _v * dt)
	s.welt.kulisse.von_oben(s.ort.y - s.welt.gelaende.haut(s.ort.x, s.ort.z) > VON_OBEN)
	s.tempo = Vector3.ZERO
	s.am_boden = false
	s.rutscht = false
	s.geschleudert = false
	s.tritt._alt = INF # die Kamera sitzt fest auf dem Kopf, sie muss keinen Schritten folgen

static func grenzen(w: Welt, p: Vector3) -> Vector3:
	var r := Vector2(p.x, p.z).length()
	if r > WEIT:
		p = Vector3(p.x / r * WEIT, p.y, p.z / r * WEIT)
	p = w.gelaende.wand_weg(p, 0.5)
	p.y = clampf(p.y, w.standhoehe(p.x, p.z) + LUFT, HOCH)
	return p

## Aus der Luft fällt man einfach herunter. Nur wer weit draußen ist, steht danach wieder im Lager.
static func beenden(s: Spieler) -> void:
	_v = Vector3.ZERO
	s.welt.kulisse.von_oben(false)
	var im_nabel := Vector2(s.ort.x, s.ort.z).length() < Gelaende.INNEN and s.welt.gelaende.nabel_offen
	if not im_nabel and not s.welt.gelaende.auf_spielflaeche(s.ort.x, s.ort.z, 0.7):
		Admin.zum_lager()
