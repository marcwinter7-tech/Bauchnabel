extends Node
## Spielen übers Internet, mit dem nachgebauten Router aus werkzeuge/router.py. Aufruf: werkzeuge/internet.sh
var _schlimmstes := 0.0

func _process(dt: float) -> void:
	_schlimmstes = maxf(_schlimmstes, dt)

func _ready() -> void:
	var soll := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("soll="): soll = a.substr(5)
	assert(Netz.gastgeber_werden() == OK)
	await get_tree().create_timer(0.3).timeout
	_schlimmstes = 0.0
	var ab := Time.get_ticks_msec()
	Netz.freigabe.oeffnen()
	while Netz.freigabe.lage == Freigabe.SUCHT:
		await get_tree().process_frame
	var ist: String = ["ZU", "SUCHT", "OFFEN", "KEIN_ROUTER", "ABGELEHNT", "KEINE_ADRESSE"][Netz.freigabe.lage] + "," + Netz.freigabe.adresse
	print("%s %s nach %.1f s, längstes Bild %d ms, daheim %s" % ["ok" if ist == soll and _schlimmstes < 0.1 else "FEHLER, soll %s:" % soll, ist, (Time.get_ticks_msec() - ab) / 1000.0, _schlimmstes * 1000.0, Netz.freigabe.daheim])
	if "zumenue" in OS.get_cmdline_user_args(): # Partie schließen und sofort wieder öffnen, sonst Programm beenden
		Netz.trennen()
		assert(Netz.gastgeber_werden() == OK)
		Netz.freigabe.oeffnen()
		while Netz.freigabe.lage == Freigabe.SUCHT: await get_tree().process_frame
		print("wieder offen: ", Netz.freigabe.adresse)
		Netz.trennen()
		while Netz.freigabe._faden != null: await get_tree().process_frame
	get_tree().quit()
