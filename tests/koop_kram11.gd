class_name KoopKram11
extends RefCounted
## Haarspraywald zu zweit: Der Gast macht alles, der Gastgeber schaut zu. Beide schreiben nach jedem Schritt auf, was sie sehen.

const KNOEPFE := ["scheitelschlag", "haarspray_fackel", "lockenwickler", "foenwind", "verstaerker", "stagedive", "autogrammjaeger"]

var welt: Welt
var chef := false
var _uhr := 0.0
var _stufe := 0
var _k := 0
var _taste := 0.0

## true, sobald die Knöpfe gekauft werden sollen
func schritt(dt: float) -> bool:
	_uhr += dt
	var ich := welt.ich
	var st := ich.steuerung
	var hs := welt.schichtwelt.haarspray
	var w := welt.schichtwelt.brocken as Stachelwald
	var plan: Array[float] = [3.0, 5.0, 7.0, 10.0, 13.0, 15.0, 17.0, 20.0, 23.0, 25.0, 28.0]
	if _stufe < plan.size() and _uhr > plan[_stufe]:
		_stufe += 1
		match _stufe:
			1:
				if not chef:
					Spiel.umschlag_oeffnen()
				return true
			2:
				melde("Umschlag vom Gast geöffnet")
				if chef:
					Spiel.alles_zurueckkaufen()
			3:
				melde("zurückgekauft")
				if not chef:
					Spiel.frisur_setzen(2)
					for q in 400:
						hs.schlag_melden(_k, hs._hoechstens(25.0), true, 2)
			4:
				melde("ganze Reihe geschlagen, Irokese")
				if not chef:
					for q in 400:
						hs.feuer_melden(40, hs._hoechstens(5.0))
			5:
				melde("Feuer")
				if not chef: # aus zwölf Metern in die Menge
					ich.ort = Vector3(0.0, welt.gelaende.hoehe(0, 13) + 12.0, 13.0)
					ich.tempo = Vector3.ZERO
			6:
				melde("Stagedive")
			7:
				melde("wird getragen")
				st.springen = true
				if chef:
					welt.schichtwelt.fund_legen.rpc("autogramm_4", 3.0, 12.0)
			8:
				melde("abgestiegen, Autogramm liegt")
				if not chef:
					welt.schichtwelt.fund_nehmen.rpc()
				if chef:
					hs.finger_vorbei = true
					Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"] * 1.01
			9: melde("Fund weg")
			10:
				melde("Tolle wartet")
				ich.ort = Vector3(4.5 if chef else -4.5, welt.gelaende.hoehe(4.5, 2.0), 2.0)
	if _stufe >= 10 and not chef and hs.tolle.steht() and _uhr < 60.0: # der Gast schlägt im Takt
		_taste -= dt
		if _taste <= 0.0 and Klang.takt.treffer() == 2:
			hs.tolle._schlag.rpc_id(1, roundi(Klang.takt.schlag()))
			_taste = 0.4
	if _stufe == 11 and hs.tolle.faehrt():
		_stufe = 12
		melde("beide fahren")
	if _stufe == 12 and Spiel.stand.unten_offen():
		_stufe = 13
		melde("UNTEN")
	return false

func melde(was: String) -> void:
	var w := welt.schichtwelt.brocken as Stachelwald
	var hs := welt.schichtwelt.haarspray
	var arbeit := 0.0
	for b in w.liste:
		arbeit += b.arbeit
	print("KRAM %s: %.0fs %s | Reihe %s Feuer %.2f alles %.3f | Kuvert %.0f Rocko %s | getragen %d | Tolle %d Risse Phase %d | Takt %.1f | geschafft %d" % ["gastgeber" if welt.ich.id == 1 else "gast", _uhr, was,
		Array(w.reihe_von(_k)).map(func(k: int) -> float: return snappedf(w.liste[k].arbeit, 0.01)), w.liste[40].arbeit, arbeit, Spiel.stand.umschlag, JSON.stringify(Spiel.stand.rocko, "", true), welt.dive.getragen.size(), hs.tolle.risse, hs.tolle.phase, fposmod(Klang.takt.schlag(), 16.0), Spiel.stand.geschafft])
