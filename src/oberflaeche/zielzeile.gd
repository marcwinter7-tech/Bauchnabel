class_name Zielzeile
extends PanelContainer
## Was als Nächstes dran ist, unter dem Geldfeld. Der nächste Kauf steht dezent da, ein Auftrag auf dunklem Filz, bei einem Ort mit großem Pfeil.

const BREIT := 330.0                   # längere Aufträge brechen um, sonst lägen sie unter den Hinweisen in der Mitte
const LINKS := 34.0

var text := ""
var auftrag := false
var pfeil := Wunschzettel.Pfeil.new()

var _dezent := Stil.schrift("", 24, Stil.CREME, false, 8)
var _gross := Stil.schrift("", 28, Stil.CREME)
var _filz := Filzkasten.neu(Stil.FILZ, 22.0)
var _leer := StyleBoxEmpty.new()

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leer.content_margin_left = 10.0
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	pfeil.gross = true
	pfeil.visible = false
	pfeil.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pfeil)
	_gross.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gross.add_theme_constant_override("line_spacing", -2)
	h.add_child(_gross)
	h.add_child(_dezent)
	_neu()

func zeigen(t: String, ist_auftrag := true) -> void:
	if t != text or ist_auftrag != auftrag:
		text = t
		auftrag = ist_auftrag
		_neu()

## Zeigt den Pfeil zu einem Ort. Ohne Ort (null) oder kurz davor braucht es keinen.
func weisen(ich: Spieler, ort: Variant) -> void:
	var da: bool = auftrag and ort != null and ich.ort.distance_to(ort) > 4.0
	if da != pfeil.visible:
		pfeil.visible = da
		reset_size()
	if da:
		pfeil.richten(ich, ort)

func _neu() -> void:
	add_theme_stylebox_override("panel", _filz if auftrag else _leer)
	_gross.visible = auftrag
	_dezent.visible = not auftrag
	pfeil.visible = pfeil.visible and auftrag
	_gross.text = Stil.umbrochen(_gross, text, BREIT)
	_dezent.text = text
	reset_size()
