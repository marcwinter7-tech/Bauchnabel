class_name Wurmglas
extends Node3D
## Das Einmachglas mit dem Ohrwurm auf Rockos letzter Reise. Wo es steht, sagt das jeweilige Bild.

const WURM := 0.035                   # so klein passt er hinein

var wurm := Wurmfigur.new()
var deckel_auf := 0.0                 # 0 zu, 1 offen
var winkt := 0.0                      # Schwanz hoch und wedeln
var _deckel: AnimationPlayer
var _uhr := 0.0

func _ready() -> void:
	name = "Wurmglas"
	var g := WurmPlatzhalter.holen("einmachglas")
	add_child(g)
	_deckel = g.find_child("AnimationPlayer", true, false)
	_deckel.play("deckel")
	_deckel.pause()
	g.find_child("Wurm", true, false).add_child(wurm)
	wurm.gross = WURM
	wurm.miene = "singen"

func _process(dt: float) -> void:
	_uhr += dt
	var l := Wurmfigur.rolle_legen(0.19, 0.14)
	l[0] += Vector3(0, 0.16, 0.03) # Kopf hoch, er schaut hinaus
	l[1] += Vector3(0, 0.08, 0.02)
	for k in range(11, 16): # das Hinterteil mit den Borsten
		var u := (k - 10) / 5.0 * winkt
		l[k] = l[k].lerp(Vector3(sin(_uhr * 7.0) * 0.09 * u, l[k].y + 0.26 * u, 0.06), u)
	wurm.legen(l, dt)
	_deckel.seek((1.0 - clampf(deckel_auf, 0.0, 1.0)) * 0.399, true) # das Modell schraubt ihn zu

## Kurz hüpfen, etwa wenn es irgendwo aufsetzt
func hopp() -> void:
	var t := create_tween()
	t.tween_property(self, "scale", Vector3(1.12, 0.88, 1.12), 0.06)
	t.tween_property(self, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
