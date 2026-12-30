class_name Look
# ZENTRALE STELLE FÜR DAS AUSSEHEN: Farben, Licht, Oberflächen. Nur hier ändern.
const SONNE_FARBE := "#ffe0bb"
const SONNE_STAERKE := 3.1
const SONNE_RICHTUNG := Vector3(0.74, -0.62, 0.42)
const BELICHTUNG := 0.78
const KONTRAST := 1.25
const UMGEBUNG := 1.0
const LICHT_OBEN := Color(0.68, 0.76, 0.84)
const LICHT_UNTEN := Color(0.42, 0.31, 0.28)
const HAUT := {"dunkel": "#bd8068", "mitte": "#d69d83", "hell": "#e9bfa6", "tief": "#8c3c38", "fleck": "#a9552f", "ader": "#a9788c"}
const HAUT_STRUKTUR := 0.55        # wie stark man Hautlinien und Poren sieht
const HAAR := {"wurzel": "#26100a", "mitte": "#7d3216", "spitze": "#d08a4c"}
const HAAR_DICHTE := 1.0           # 0..1, dichtes Haar ringsum; kleiner = schneller
# Grafikstufen fürs Fell: Raster in m (größer = weniger Büschel), nah = ab hier die sparsamen Netze, schatten = Fell wirft Schatten, wald = Anteil HAAR_DICHTE ringsum
const FELL_STUFEN := {"niedrig": {"deck": 0.58, "unter": 0.80, "nah": 8.0, "schatten": false, "wald": 0.45}, "mittel": {"deck": 0.44, "unter": 0.55, "nah": 12.0, "schatten": true, "wald": 0.7}, "hoch": {"deck": 0.34, "unter": 0.40, "nah": 17.0, "schatten": true, "wald": 1.0}}
const GEBAECK := {"schlot": {"toenung": Color(0.84, 0.88, 0.98), "scholle": true, "blaehen": 0.2, "rissglut": Color("#9be04a"), "rissrand": Color("#e8a03c"), "rau": 0.88, "glatt_rau": 0.5, "korn": 0.8, "glanzgrenze": 1.0, "haftet": 0.0}, "kruste": {"toenung": Color(0.74, 0.71, 0.76), "glanzkraft": 0.35, "scholle": true, "rissglut": Color("#9be04a"), "rissrand": Color("#e8a03c"), "rau": 0.86, "glatt_rau": 0.42, "korn": 0.8, "glanzgrenze": 1.2, "haftet": 0.0}, "russ": {"durchschein": 0.8, "durchfarbe": Color("#a99aa6"), "rau": 0.97, "glatt_rau": 0.9, "korn": 0.7, "glanzkraft": 0.3, "haftet": 0.0, "boden_folgen": true}, "insel": {"toenung": Color(0.96, 0.98, 0.96), "glanzgrenze": 0.8, "glanzkraft": 0.14, "schaumfarbe": Color("#ece2d2"), "glatt_rau": 0.26, "rau": 0.6, "korn": 0.2, "schmelzen": true}, "batzen": {"toenung": Color(0.96, 0.98, 0.96), "glanzgrenze": 0.8, "glanzkraft": 0.14, "schaumfarbe": Color("#ece2d2"), "glatt_rau": 0.26, "rau": 0.6, "korn": 0.2, "schmelzen": true}, "ente": {"haftet": 0.0, "eigenrand": -0.17, "toenung": Color(1.06, 1.0, 0.86), "glanzgrenze": 0.10, "durchschein": 0.35, "durchfarbe": Color("#ffb31a"), "glatt_rau": 0.50, "rau": 0.72, "korn": 0.12}, "keks": {"glatt_rau": 0.30, "toenung": Color(1.0, 0.95, 0.84)}, "zwieback": {"rau": 0.95, "toenung": Color(1.0, 0.96, 0.86)}, "chips": {"rau": 0.50, "glatt_rau": 0.34, "durchschein": 0.75, "korn": 0.5}, "kristall": {"rau": 0.2, "glatt_rau": 0.16, "durchschein": 0.55, "durchfarbe": Color("#ffe6c4"), "funkeln": 1.0, "korn": 0.15}}
const SEE := {"schlamm": {"hell": "#3a3f3c", "dunkel": "#152429", "kruste": "#8d7a6c", "himmel": "#4fa9b4", "strahlfarbe": "#d8ecea", "zelle": 5.2, "blasen": 0.42, "ruhe": 1.0, "schaumfarbe": "#ece2d2"}, "glitzer": {"hell": "#7b4a8c", "dunkel": "#241536", "kruste": "#b58ac0", "glitzer": 1.0, "schimmer": "#1c0c30"}}
const WAND := {"dunkel": "#c49c93", "mitte": "#dab8ad", "hell": "#efd8ce", "tief": "#98645f"} # Haut tief im Nabel, etwas rosiger
const BODEN := {"zimmer_boden": {"bilder": "fussel", "kachel": 5.0, "tiefe_m": 0.30, "mulden": 0.72, "woelbung": 0.9, "nassglanz": 0.0, "glatt_rau": 0.95, "weich": 0.6, "tonung": Color(0.62, 0.60, 0.63)}, "lack_boden": {"bilder": "kaugummi", "kachel": 9.0, "tiefe_m": 0.08, "mulden": 0.35, "woelbung": 0.5, "nassglanz": 1.0, "glatt_rau": 0.08, "innenlicht": Color("#7a3cff"), "tonung": Color(0.20, 0.17, 0.36)}, "schlot_decke": {"bilder": "schlot", "hoehenfeld": false, "kachel": 6.0, "tiefe_m": 0.1, "mulden": 0.6, "woelbung": 1.0, "nassglanz": 0.0, "glatt_rau": 0.9, "tonung": Color(1.05, 0.98, 1.08)}, "schlot_boden": {"kachel": 6.0, "tiefe_m": 0.16, "mulden": 0.7, "woelbung": 1.0, "nassglanz": 0.0, "glatt_rau": 0.8, "schlotboden": true, "rissglut": Color("#9be04a"), "rissrand": Color("#e8a03c")}, "milben_boden": {"bilder": "fussel", "hoehenfeld": false, "stadtboden": true, "staub": Color("#a89bab"), "kachel": 5.0, "tiefe_m": 0.12, "mulden": 0.55, "woelbung": 1.1, "weich": 0.25}, "schlamm_boden": {"kachel": 7.0, "tiefe_m": 0.2, "mulden": 0.6, "woelbung": 0.7, "nassglanz": 0.35, "tonung": Color(1.04, 0.97, 0.88), "spiegel": -38.0, "nass_bis": -38.0}, "keks_boden": {"tonung": Color(0.98, 0.90, 0.78), "kachel": 6.0, "tiefe_m": 0.22, "mulden": 0.45}, "kaugummi_boden": {"kachel": 6.0, "tiefe_m": 0.22, "mulden": 0.75, "weich": 0.55, "woelbung": 1.0, "nassglanz": 0.55, "glatt_rau": 0.26, "innenlicht": Color("#ff6cb4"), "tonung": Color(0.98, 0.98, 1.22)}, "fundgrube_boden": {"kachel": 6.0, "tiefe_m": 0.20, "mulden": 0.55, "woelbung": 1.0, "nassglanz": 1.0, "glatt_rau": 0.34, "metall": 1.0, "tonung": Color(1.0, 1.0, 1.0)}, "fussel_boden": {"kachel": 6.0, "tiefe_m": 0.45, "mulden": 0.40, "weich": 0.35, "woelbung": 1.7, "scharf": 1.0, "ballenfarben": true, "farben": ["#2b7fb5", "#3b93bd", "#24508a", "#d8552f", "#dd9f2e", "#cfc2a8"]}}
# Licht je Tiefe: Höhe des Bodens, warmer Schein von unten, Restlicht. Strahl = Lichtkegel durch das Loch oben
const TOLLE_KEIME := [Vector4(-1.73, 9.97, 7.52, 0), Vector4(1.19, 10.90, 6.83, 0), Vector4(1.15, 8.45, 7.37, 0), Vector4(-0.79, 7.97, 7.22, 0), Vector4(-0.84, 11.24, 5.11, 0), Vector4(1.83, 11.42, 4.22, 0), Vector4(0.05, 11.96, 2.41, 0), Vector4(-2.27, 10.68, 2.72, 0), Vector4(1.75, 10.74, 1.64, 0), Vector4(-0.99, 10.23, 0.97, 0), Vector4(1.47, 9.18, -0.07, 0), Vector4(-1.54, 8.42, -0.40, 0), Vector4(0.42, 4.95, -0.39, 0), Vector4(0.56, 1.28, 0.42, 0), Vector4(-1.93, 5.94, -1.22, 0), Vector4(1.71, 7.02, -1.52, 0), Vector4(-0.49, 3.14, -0.97, 0), Vector4(-2.31, 0.75, -0.51, 0), Vector4(2.21, 1.39, -1.14, 0), Vector4(-0.41, 7.63, -2.82, 0), Vector4(1.54, 3.85, -2.73, 0), Vector4(-1.61, 3.32, -2.99, 0), Vector4(-1.20, 0.42, -2.33, 0), Vector4(0.95, -0.09, -2.47, 0)] # Bruchstellen der Tolle, aus tolle.py
const TIEFEN := {1: {"boden": -27.0, "glut": "#000000", "glut_kraft": 0.0, "rest": 0.10}, 2: {"boden": -28.0, "glut": "#ffd6b0", "glut_kraft": 0.26, "rest": 0.36}, 3: {"boden": -42.0, "glut": "#ffd3a4", "glut_kraft": 0.34, "rest": 0.28}, 4: {"boden": -56.0, "glut": "#168a9c", "glut_kraft": 0.42, "rest": 0.46, "ton": "#a0dae0", "strahl": "#dcecec", "laterne": "#ffb066", "wand": Vector3(0.72, 1, 0.62)}, 5: {"boden": -70.0, "glut": "#ee82c4", "glut_kraft": 0.34, "rest": 0.40, "ton": "#ffe2f2", "strahl": "#fff2e6", "laterne": "#ffcf9a", "wand": Vector3(0.80, 1, 0.62)}, 6: {"boden": -84.0, "glut": "#ffcf6a", "glut_kraft": 0.36, "rest": 0.34, "ton": "#8fd0d4", "strahl": "#fff4d8", "laterne": "#ffd27a", "wand": Vector3(0.74, 1, 0.40)}, 7: {"boden": -98.0, "glut": "#5d6fa8", "glut_kraft": 0.15, "rest": 0.18, "ton": "#8f9fd0", "strahl": "#cfd8ee", "laterne": "#7f93c8", "wand": Vector3(0.66, 1, 0.70)}, 8: {"boden": -112.0, "glut": "#b9a184", "glut_kraft": 0.24, "rest": 0.40, "ton": "#a2a6c8", "strahl": "#ffe2b4", "laterne": "#c2f08e", "wand": Vector3(0.78, 1, 0.30)}, 9: {"boden": -126.0, "glut": "#a9c2ea", "glut_kraft": 0.24, "rest": 0.62, "ton": "#c6d6f2", "strahl": "#fbf4ff", "laterne": "#dcd2ff", "wand": Vector3(1.02, 1, 0.12)}, 10: {"boden": -140.0, "glut": "#ffb45e", "glut_kraft": 0.05, "rest": 0.085, "ton": "#b9c0d8", "strahl": "#dfe6f2", "laterne": "#ffb066", "wand": Vector3(0.62, 1, 0.5)}, 11: {"boden": -22.0, "glut": "#7a4fd0", "glut_kraft": 0.22, "rest": 0.42, "ton": "#c8b8e8", "strahl": "#ffe6f4", "laterne": "#ff5fae", "wand": Vector3(0.66, 1, 0.70)}, 12: {"boden": -38.0, "glut": "#7a35e0", "glut_kraft": 0.34, "rest": 0.36, "ton": "#b9a0f2", "strahl": "#ecdcff", "laterne": "#ff5fae", "wand": Vector3(0.80, 1, 0.42), "wandton": Vector3(0.92, 0.50, 1.42), "rotstreu": 0.0, "wandrest": Vector3(0.060, 0.022, 0.125)}, 13: {"boden": -56.0, "glut": "#b8685a", "glut_kraft": 0.32, "rest": 0.44, "ton": "#e8c6bc", "strahl": "#ffe2cc", "laterne": "#ff9a6c", "wand": Vector3(0.84, 1, 0.55), "wandton": Vector3(1.02, 0.66, 0.66), "rotstreu": 0.30, "wandrest": Vector3(0.24, 0.105, 0.110)}, 19: {"boden": -96.0, "glut": "#ffffff", "glut_kraft": 0.10, "rest": 0.80, "ton": "#eef4ff", "strahl": "#fff6e4", "laterne": "#ffe6c0", "wand": Vector3(0.86, 1, 0.78)}, 17: {"boden": -24.0, "glut": "#ffdcb8", "glut_kraft": 0.10, "rest": 0.62, "ton": "#f4ece2", "strahl": "#fff4e0", "laterne": "#ffca8c", "wand": Vector3(0.86, 1, 0.78)}, 15: {"boden": -98.0, "glut": "#ff8a5c", "glut_kraft": 0.24, "rest": 0.40, "ton": "#ffd0c0", "strahl": "#ffc890", "laterne": "#ffb066", "wand": Vector3(0.84, 1, 0.42), "wandton": Vector3(0.98, 0.64, 0.96), "rotstreu": 0.22, "wandrest": Vector3(0.095, 0.050, 0.115)}, 14: {"boden": -76.0, "glut": "#6b4aa8", "glut_kraft": 0.30, "rest": 0.36, "ton": "#c4b2dc", "strahl": "#ffe0f0", "laterne": "#ff5fae", "wand": Vector3(0.82, 1, 0.50), "wandton": Vector3(0.86, 0.60, 0.92), "rotstreu": 0.25, "wandrest": Vector3(0.085, 0.050, 0.130)}}
const WIND_STAERKE := 0.35
# Salzkristalle, Farbe 0..6: Rosa, Bernstein, Blassgelb, Mint, Eisblau, Flieder, Klar. Der Ton ist, was nach etwa zwei Metern Salz vom Licht uebrig bleibt
const PAILLETTEN := ["#ff4fae", "#34c8dc", "#ffc64a", "#9a5cff", "#e6dcf6", "#ff7a5c"] # Schicht 12: Toene der Pailletten
const SALZ_WANDTON := "#9a94b4" # Ton 7: hoch an der Wand, wo niemand hinkommt, blass wie die Salzhaut ringsum
const SALZ_TOENE := ["#f4a0ad", "#f4c05e", "#fbeea6", "#a5e3c4", "#93c9f0", "#c2a8ee", "#e6eef2"]
const FUSSEL := [["#2b7fb5", 5.0], ["#4fa3c9", 4.0], ["#2a5a94", 3.0], ["#8fc7cf", 2.4], ["#f0e4cd", 2.0], ["#f0683f", 1.1], ["#f5b93e", 0.8]]
const KEKS := ["#8a4a1e", "#c98a45", "#e2b06c", "#f1d6a0"]
const SCHLAMM := {"hell": "#7a4a22", "dunkel": "#33200f"}
# Kaugummi: tiefe = wie schnell dickes Material dunkler wird, leuchten = wie stark Lampen hindurchscheinen
const KAUGUMMI := {"farbe": "#ef7fb8", "eisfarbe": "#d6effc", "tiefe": 1.5, "leuchten": 1.0, "lampenfarbe": "#ffd3a6", "schachtfarbe": "#fff0e4"}
const KAUGUMMI_TOENE := [["#ef7fb8", 7.0], ["#f5a8cd", 4.0], ["#d44a92", 3.0], ["#8fd8bd", 1.3], ["#6fbfe0", 1.0]] # Farbe, Haeufigkeit
const HONIG := {"farbe": "#f08a12", "leuchten": 0.5}
# Name: [Farbe, Rauheit, Metall, Klarlack, Abriebfarbe, Abriebstärke, Zusatz]
const STOFFE := {
	"Rost": ["#8f4a22", 0.95, 0.0, 0.0, "#c9793f", 0.7, {}], "Rosthell": ["#b9682f", 0.95, 0.0, 0.0, "#e09a5a", 0.7, {}],
	"Creme": ["#efe3cc", 0.30, 0.0, 0.7, "#8d8378", 0.8, {}], "Petrol": ["#0f5c63", 0.30, 0.0, 0.7, "#c9b48a", 0.8, {}], "Koralle": ["#e2502f", 0.34, 0.0, 0.6, "#f2c9a5", 0.8, {}],
	"Weiss": ["#f4efe6", 0.45, 0.0, 0.2, "#b9ab98", 0.5, {}], "Gelb": ["#f0ab3c", 0.34, 0.0, 0.6, "#fbe3ae", 0.8, {}],
	"Messing": ["#c8913f", 0.26, 1.0, 0.0, "#f3cf86", 0.7, {}], "Stahl": ["#8f979c", 0.30, 1.0, 0.0, "#dfe5e8", 0.7, {}], "Gold": ["#f7b84a", 0.16, 1.0, 0.0, "#ffe3a0", 0.4, {}],
	"Brillenglas": ["#4a1c3e", 0.06, 0.2, 1.0, "#d8527e", 0.25, {}],
	"Satin": ["#a3173a", 0.36, 0.0, 0.25, "#f08a80", 0.25, {"durchschein": 0.45}], "SatinGold": ["#d9982e", 0.34, 0.25, 0.25, "#ffe2a0", 0.3, {"durchschein": 0.3}],
	"StoffSchwarz": ["#1d1a26", 0.86, 0.0, 0.15, "#4a4458", 0.4, {"weben": 0.4}], "DoseSchwarz": ["#1f1b2a", 0.24, 0.0, 0.9, "#5b5470", 0.35, {}], "Gummi": ["#23262b", 0.62, 0.0, 0.0, "#5a5d62", 0.4, {}], "Leder": ["#a9592a", 0.58, 0.0, 0.0, "#dba067", 0.75, {"narbung": 0.45}], "LederDunkel": ["#5c3420", 0.6, 0.0, 0.0, "#a06a3e", 0.75, {"narbung": 0.45}],
	"Overall": ["#d9502f", 0.86, 0.0, 0.0, "#f08a62", 0.35, {"weben": 1.0}], "OverallPetrol": ["#17616a", 0.86, 0.0, 0.0, "#5aa0a2", 0.35, {"weben": 1.0}],
	"MondHell": ["#f7dc9a", 0.85, 0.0, 0.0, "#fff6dc", 0.25, {"leuchten": 0.38}], "MondKrater": ["#d9a45c", 0.9, 0.0, 0.0, "#fff0cc", 0.15, {"leuchten": 0.22}],
	"Zuckerwatte": ["#fb8db6", 0.95, 0.0, 0.0, "#ffffff", 0.35, {"durchschein": 0.7}], "ZuckerMint": ["#9fe3c8", 0.95, 0.0, 0.0, "#ffffff", 0.35, {"durchschein": 0.7}],
	"Holz": ["#b9804a", 0.62, 0.0, 0.0, "#e2bb84", 0.6, {"maser": 1.0}], "KofferRot": ["#a3123a", 0.42, 0.0, 0.35, "#e07a90", 0.7, {}], "KofferBlau": ["#1f6f86", 0.42, 0.0, 0.35, "#8cc6d2", 0.7, {}], "Tuerkis": ["#38b6a6", 0.6, 0.0, 0.2, "#b0e6dc", 0.6, {}], "Buehnenboden": ["#1d1a22", 0.5, 0.0, 0.2, "#4a4458", 0.5, {}], "Molton": ["#4a2c52", 0.95, 0.0, 0.15, "#8a5a96", 0.4, {"weben": 0.4}], "AnzeigeGruen": ["#58e0a0", 0.25, 0.0, 0.6, "#ffffff", 0.0, {"leuchten": 1.7}], "Teebeutel": ["#f0d3a0", 0.92, 0.0, 0.0, "#ffffff", 0.15, {"leuchten": 0.30}], "Teesatz": ["#c48a4e", 0.92, 0.0, 0.0, "#ffffff", 0.1, {"leuchten": 0.24}], "Seide": ["#f7d9cb", 0.85, 0.0, 0.0, "#ffffff", 0.3, {"leuchten": 0.26}], "Zeltlicht": ["#ffb45c", 0.8, 0.0, 0.0, "#ffffff", 0.0, {"leuchten": 1.25}], "AnzeigeGelb": ["#ffd04a", 0.25, 0.0, 0.6, "#ffffff", 0.0, {"leuchten": 1.7}], "AnzeigeRot": ["#ff4a7a", 0.25, 0.0, 0.6, "#ffffff", 0.0, {"leuchten": 1.7}], "RingSilber": ["#eef1f6", 0.18, 1.0, 0.4, "#ffffff", 0.2, {}], "Hickory": ["#f6dcae", 0.6, 0.0, 0.1, "#fff0cf", 0.45, {"maser": 0.35}], "TrommelRot": ["#a3123a", 0.25, 0.0, 0.9, "#ff8fb0", 0.2, {}], "TrommelFell": ["#ece2d0", 0.7, 0.0, 0.1, "#fffaf0", 0.4, {}], "BandGelb": ["#f2c230", 0.3, 0.0, 0.6, "#fff0a8", 0.3, {}], "HolzHell": ["#dcbd8a", 0.66, 0.0, 0.0, "#f6e3bd", 0.5, {"maser": 0.55}], "HolzDunkel": ["#6d4226", 0.6, 0.0, 0.0, "#a87647", 0.6, {"maser": 1.0}], "Papier": ["#efe6d2", 0.9, 0.0, 0.0, "#fffaf0", 0.4, {"durchschein": 0.3}],
	"Kork": ["#b98a58", 0.95, 0.0, 0.0, "#d9b285", 0.5, {"poren": 1.0}], "Pappe": ["#c9a273", 0.92, 0.0, 0.0, "#ead1ac", 0.6, {"weben": 0.3}], "Kohle": ["#2a2220", 0.95, 0.0, 0.0, "#5b4a42", 0.4, {"poren": 0.6}], "Kupfer": ["#b8633a", 0.26, 1.0, 0.0, "#f0ab80", 0.7, {}],
	"PappeRot": ["#cf4a2c", 0.88, 0.0, 0.0, "#f0b48e", 0.7, {}], "PappeBlau": ["#1d6b78", 0.88, 0.0, 0.0, "#b9cfc4", 0.6, {}], "Filz": ["#4a2c3c", 0.97, 0.0, 0.0, "#6a5057", 0.3, {"weben": 0.5}], "Pflaster": ["#cf8a5a", 0.80, 0.0, 0.0, "#f6cfa9", 0.5, {"poren": 0.35}], "Mull": ["#f3ece0", 0.95, 0.0, 0.0, "#ffffff", 0.3, {"weben": 1.0, "durchschein": 0.35}], "StoffRot": ["#d9502f", 0.90, 0.0, 0.0, "#f0916a", 0.3, {"weben": 1.0, "durchschein": 0.35}], "StoffCreme": ["#f1e5cd", 0.90, 0.0, 0.0, "#ffffff", 0.3, {"weben": 1.0, "durchschein": 0.35}], "StoffPetrol": ["#1f6c74", 0.90, 0.0, 0.0, "#6cb0ae", 0.3, {"weben": 1.0, "durchschein": 0.25}], "Blau": ["#3f7fb5", 0.38, 0.0, 0.5, "#f6ead0", 0.7, {}], "Gruen": ["#5fa35a", 0.38, 0.0, 0.5, "#f6ead0", 0.7, {}], "Lila": ["#8a63b0", 0.38, 0.0, 0.5, "#f6ead0", 0.7, {}], "Rosa": ["#e88f8f", 0.38, 0.0, 0.5, "#f6ead0", 0.7, {}], "Senf": ["#d9a03a", 0.38, 0.0, 0.5, "#f6ead0", 0.7, {}],
	"Kaugummihaut": ["#ef7fb8", 0.26, 0.0, 0.6, "#ffd3e6", 0.15, {"durchschein": 0.9, "leuchten": 0.06}], "KapselRosa": ["#e65a9c", 0.2, 0.0, 0.9, "#ffd3e6", 0.3, {}], "LampionRosa": ["#ff8fc4", 0.25, 0.0, 0.6, "#ffffff", 0.0, {"leuchten": 1.7}], "LampionGelb": ["#ffc65e", 0.25, 0.0, 0.6, "#ffffff", 0.0, {"leuchten": 1.7}], "LampionMint": ["#8ff0c8", 0.25, 0.0, 0.6, "#ffffff", 0.0, {"leuchten": 1.4}],
	"Glut": ["#ff6a1e", 0.8, 0.0, 0.0, "#ffd08a", 0.6, {"leuchten": 2.2}],
	"BKoralle": ["#ff5a2c", 0.3, 0.0, 0.6, "#ffffff", 0.0, {"leuchten": 1.8}], "BSenf": ["#ffb02a", 0.3, 0.0, 0.6, "#ffffff", 0.0, {"leuchten": 1.8}], "BCreme": ["#ffecc0", 0.3, 0.0, 0.6, "#ffffff", 0.0, {"leuchten": 1.8}], "BBlau": ["#4fc0d8", 0.3, 0.0, 0.6, "#ffffff", 0.0, {"leuchten": 1.4}],
	"Handschuh": ["#e8d9b8", 0.9, 0.0, 0.0, "#fff6e0", 0.25, {"weben": 0.8}], "Griffgummi": ["#1b6a70", 0.5, 0.0, 0.15, "#6fb0ad", 0.35, {}],
	"SchrubbiDose": ["#e2502f", 0.30, 0.0, 0.7, "#f2c9a5", 0.8, {}], "SchrubbineDose": ["#7cc3a4", 0.30, 0.0, 0.7, "#e6f2df", 0.8, {}], "SchrubbiAuge": ["#f79a1c", 0.12, 0.0, 1.0, "#ffd97a", 0.0, {"leuchten": 0.55}], "SchrubbiWeiss": ["#fff4e0", 0.15, 0.0, 1.0, "#ffffff", 0.0, {"leuchten": 0.10}], "GummiRot": ["#c7331f", 0.42, 0.0, 0.25, "#ec8a6a", 0.35, {}], "Kicherhaut": ["#e8836f", 0.48, 0.0, 0.3, "#ffd6c4", 0.0, {"leuchten": 0.10, "durchschein": 0.5}], "Kicherglut": ["#ff2e12", 0.40, 0.0, 0.4, "#ffe0c0", 0.0, {"leuchten": 0.75}], "Glueckskeks": ["#e9bd78", 0.62, 0.0, 0.25, "#a4571f", 1.0, {"poren": 0.35}], "Brezel": ["#8a4316", 0.36, 0.0, 0.45, "#c98a45", 0.6, {"poren": 0.15}], "HatschiKern": ["#f2fff8", 0.20, 0.0, 0.6, "#ffffff", 0.0, {"leuchten": 1.6}], "Blatt": ["#3f7f45", 0.45, 0.0, 0.25, "#9cc06a", 0.5, {"durchschein": 0.5}], "BlattHell": ["#86b552", 0.45, 0.0, 0.25, "#d6e69a", 0.5, {"durchschein": 0.6}], "Bluete": ["#ee8496", 0.50, 0.0, 0.2, "#ffe0dc", 0.6, {"durchschein": 0.6}], "Erde": ["#43281a", 0.96, 0.0, 0.0, "#7a5238", 0.5, {"poren": 0.7}],
	"Weinrot": ["#a02a3e", 0.85, 0.0, 0.0, "#d9707a", 0.6, {}], "Himmel": ["#4a9ab6", 0.25, 0.0, 0.8, "#d8c9a8", 0.6, {}], "Schwamm": ["#efb63c", 0.92, 0.0, 0.0, "#ffdf8a", 0.5, {"durchschein": 0.4, "poren": 0.5}], "Vlies": ["#3f8f5a", 0.95, 0.0, 0.0, "#7fc08a", 0.5, {"poren": 0.6}], "Seife": ["#f0ada0", 0.30, 0.0, 0.45, "#ffe2d6", 0.5, {"durchschein": 0.7}], "Badesalz": ["#b98fd0", 0.75, 0.0, 0.1, "#e8d4f2", 0.4, {"poren": 0.5}], "Folie": ["#c8cdd0", 0.28, 0.9, 0.0, "#ffffff", 0.5, {}],
	"Daune": ["#f8efe2", 0.85, 0.0, 0.0, "#ffffff", 0.0, {"durchschein": 0.8, "leuchten": 0.16}], "DauneRosa": ["#f0a193", 0.85, 0.0, 0.0, "#ffd9cf", 0.0, {"durchschein": 0.8, "leuchten": 0.12}],
	"Nagel": ["#eeb39c", 0.22, 0.0, 0.7, "#ffe0d0", 0.2, {"durchschein": 0.5}], "NagelRand": ["#f4e7d0", 0.34, 0.0, 0.5, "#ffffff", 0.2, {"durchschein": 0.4}], "NagelMond": ["#f8d6c6", 0.22, 0.0, 0.7, "#ffffff", 0.1, {"durchschein": 0.5}],
	"Klebeband": ["#aeb5ba", 0.42, 0.25, 0.15, "#e6eaec", 0.6, {}],
	"Eisblau": ["#5fb4cc", 0.24, 0.0, 0.8, "#dfeef0", 0.7, {}],
	"Zahn": ["#f1e7d2", 0.16, 0.0, 0.9, "#ffffff", 0.3, {"durchschein": 0.7}], "Dino": ["#6fae52", 0.34, 0.0, 0.35, "#b5dc8c", 0.6, {"durchschein": 0.4}], "DinoFleck": ["#3f8448", 0.34, 0.0, 0.35, "#b5dc8c", 0.4, {}], "Spange": ["#2f8fa3", 0.10, 0.0, 1.0, "#a5dbe2", 0.5, {"durchschein": 0.7}], "Kaugummi": ["#ee7f98", 0.30, 0.0, 0.45, "#ffc9d2", 0.35, {"durchschein": 0.7}], "Watte": ["#f6eee4", 0.95, 0.0, 0.0, "#ffffff", 0.0, {"durchschein": 0.5}],
	"Nuss": ["#8a5426", 0.42, 0.0, 0.35, "#d6a266", 0.7, {"maser": 0.4}], "Erbse": ["#7db043", 0.28, 0.0, 0.6, "#c4e08a", 0.4, {"durchschein": 0.6}], "Auge": ["#f6f1e6", 0.05, 0.0, 1.0, "#ffffff", 0.0, {"leuchten": 0.12}], "Iris": ["#17707a", 0.08, 0.0, 1.0, "#3fb3b8", 0.5, {"leuchten": 0.10}],
	"Bleistift": ["#ffc02e", 0.34, 0.0, 0.6, "#dcbd8a", 0.6, {}],
	"Shampoo": ["#2f8f8a", 0.30, 0.0, 0.6, "#9fe0d2", 0.5, {"durchschein": 0.5}], "ShampooInnen": ["#cfeae0", 0.5, 0.0, 0.2, "#eafaf4", 0.3, {"durchschein": 0.15}], "Schaumweiss": ["#fbf6ee", 0.35, 0.0, 0.5, "#ffffff", 0.3, {"durchschein": 0.5}], "Etikett": ["#f6ecd8", 0.5, 0.0, 0.2, "#ffffff", 0.3, {}], "Porzellan": ["#f1ead9", 0.14, 0.0, 0.8, "#ffffff", 0.3, {}], "SeifeRosa": ["#f2a7a0", 0.4, 0.0, 0.4, "#ffd8d0", 0.4, {"durchschein": 0.6}],
	"Staub": ["#b9a99a", 1.0, 0.0, 0.0, "#e6d8c8", 0.5, {}],
	"Altgold": ["#a06d2a", 0.36, 1.0, 0.0, "#ffd98c", 0.9, {}],
	"Urhaar": ["#cfc8c0", 0.5, 0.0, 0.1, "#efe9e2", 0.3, {}],
	"Reibe": ["#6b2c22", 0.95, 0.0, 0.0, "#c98a5a", 0.6, {}], "Froschpapier": ["#7fb552", 0.9, 0.0, 0.0, "#d9efb8", 0.7, {}],
	"Nasenhaar": ["#a23a1c", 0.34, 0.0, 0.45, "#f0a060", 0.35, {}], "Spiegel": ["#e3edf1", 0.04, 1.0, 0.0, "#ffffff", 0.1, {"narbung": 0.004}], "Spiegelblind": ["#8f938c", 0.55, 0.25, 0.0, "#c9c2ad", 0.8, {}],
	"Serviette": ["#fbf8f2", 0.95, 0.0, 0.1, "#ffffff", 0.3, {"durchschein": 0.30}], "Filzstift": ["#2b5388", 0.75, 0.0, 0.1, "#3f6ea8", 0.2, {}], "Stoffcreme": ["#f1e6d2", 0.72, 0.0, 0.2, "#fffaf0", 0.4, {"durchschein": 0.25}], "Sturm": ["#93b6ca", 0.6, 0.0, 0.2, "#d3e6ee", 0.7, {}], "Schlammkruste": ["#6a4a3a", 0.92, 0.0, 0.0, "#c79a78", 0.7, {}], "Wachs": ["#b3222c", 0.28, 0.0, 0.45, "#ff9a80", 0.3, {"durchschein": 0.35}], "Goldfussel": ["#f2b340", 0.8, 0.1, 0.0, "#fff0b8", 0.9, {}], "Reis": ["#f7eedb", 0.3, 0.0, 0.4, "#ffffff", 0.4, {"durchschein": 0.5}], "Ehering": ["#ffbf57", 0.17, 1.0, 0.0, "#ffe9ae", 0.25, {}], "Meistergold": ["#ffc24a", 0.20, 1.0, 0.0, "#fff0bd", 0.55, {}], "Urfilz": ["#7d7f86", 0.97, 0.0, 0.0, "#b9bcc2", 0.4, {"weben": 0.4}],
	"Visier": ["#0b1c26", 0.08, 0.0, 1.0, "#26414d", 0.2, {}], "Perlmutt": ["#f1e4e2", 0.14, 0.25, 1.0, "#ffffff", 0.5, {}], "PerlmuttRosa": ["#f4cfcd", 0.14, 0.3, 1.0, "#ffffff", 0.5, {}], "PerlmuttGruen": ["#cbe6dc", 0.14, 0.3, 1.0, "#ffffff", 0.5, {}], "Schokolade": ["#46210f", 0.36, 0.0, 0.25, "#8a5230", 0.6, {}], "Schaum": ["#e9e2d6", 0.88, 0.0, 0.0, "#ffffff", 0.15, {"durchschein": 0.5}], "Eis": ["#c4e8ee", 0.10, 0.0, 1.0, "#ffffff", 0.6, {"durchschein": 0.6}], "Seil": ["#e9d3a2", 0.8, 0.0, 0.0, "#fff0cc", 0.4, {"weben": 1.0}], "Diamant": ["#f4fbff", 0.02, 0.6, 1.0, "#ffffff", 0.0, {}],
}
const WERKZEUG_SICHTFELD := 55.0
const SCHLEIFEN := ["ruhe", "benutzen", "halten", "laufen", "drehen", "winken", "haengen"]
const M := "res://assets/modelle/"
const T := "res://assets/texturen/"
const S := "res://assets/shader/"
# Milbenstadt: Wandfarben der Haeuser, Staub, Fensterlicht
const MILBENSTADT := {"waende": ["#e2694a", "#2f8a8f", "#efb350", "#f1dfc0", "#9ccbb0", "#e8a3a8", "#8db7cc", "#a98bc0"], "staub": "#8d8390", "fenster": "#ffbf72", "kruste": "#a79aa6"}
static var _mat := {}

static func shader_material(name: String, werte := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load(S + name + ".gdshader")
	for k in werte: m.set_shader_parameter(k, werte[k])
	return m

static func _licht_werte() -> Dictionary: return {"licht_oben": Vector3(LICHT_OBEN.r, LICHT_OBEN.g, LICHT_OBEN.b), "licht_unten": Vector3(LICHT_UNTEN.r, LICHT_UNTEN.g, LICHT_UNTEN.b)}

# ---------- Riesen ----------
# Alles, was sich mit dem Riesen aendert: Haut, Licht, Zimmer im Hintergrund. Umschalten: Look.riese_setzen("rocko", Rueckgabe von licht_aufbauen)
const RIESEN := {
	"bruno": {"haut": HAUT, "wand": WAND, "licht_oben": LICHT_OBEN, "licht_unten": LICHT_UNTEN, "sonne": SONNE_FARBE, "staerke": SONNE_STAERKE, "richtung": SONNE_RICHTUNG, "himmel": "zimmer"},
	"rocko": {"haut": {"dunkel": "#8f6e5c", "mitte": "#ab8670", "hell": "#c6a58d", "tief": "#6b4140", "fleck": "#7d5640", "ader": "#84677a"}, "wand": {"dunkel": "#9c706c", "mitte": "#b58a84", "hell": "#cba8a2", "tief": "#74474c"}, "licht_oben": Color(0.60, 0.52, 0.70), "licht_unten": Color(0.42, 0.27, 0.36), "sonne": "#ffd2b4", "staerke": 2.3, "richtung": Vector3(0.62, -0.70, 0.36), "himmel": "backstage"},
	"groesster": {"haut": {"dunkel": "#a8745f", "mitte": "#c48f78", "hell": "#dcb09a", "tief": "#7d3f36", "fleck": "#94543f", "ader": "#8f7a80"}, "wand": {"dunkel": "#a87c70", "mitte": "#c09a8c", "hell": "#d8bcae", "tief": "#80544c"}, "licht_oben": Color(0.76, 0.78, 0.82), "licht_unten": Color(0.50, 0.39, 0.34), "sonne": "#fff1dc", "staerke": 2.5, "richtung": Vector3(-0.42, -0.84, 0.34), "himmel": "stoffhimmel"}}
# Taetowierungen: x, z der Mitte, Breite in m, Drehung. Herz links vom Nabel, Anker rechts, der schiefe Adler dahinter
const TATTOOS := [Vector4(-31.0, 8.0, 19.0, 0.35), Vector4(31.0, 6.0, 18.0, -0.30), Vector4(3.0, -33.0, 26.0, 0.0)]
static var riese := "bruno"
static func _haut_shader() -> Shader: # Rockos Haut ist derselbe Shader mit einem Schalter, damit Brunos Haut unveraendert schnell bleibt
	if riese != "rocko": return load(S + "haut.gdshader")
	var s := Shader.new(); s.code = (load(S + "haut.gdshader") as Shader).code.replace("render_mode ambient_light_disabled;", "render_mode ambient_light_disabled;\n#define ROCKO").replace("#include \"", "#include \"" + S); return s
static func riese_setzen(name: String, buehne := {}) -> void:
	riese = name; var e: Dictionary = RIESEN[name]; var sh := _haut_shader(); var lo: Color = e.licht_oben; var lu: Color = e.licht_unten
	for n in ["haut", "wand"]:
		var m: ShaderMaterial = material(n); m.shader = sh
		for q in e[n]: m.set_shader_parameter(q, Color(e[n][q]))
		if name == "rocko": m.set_shader_parameter("tattoos", load(T + "tattoos.webp")); m.set_shader_parameter("tattoo_ort", PackedVector4Array(TATTOOS))
	_tiefe.merge({"licht_oben": Vector3(lo.r, lo.g, lo.b), "licht_unten": Vector3(lu.r, lu.g, lu.b)}, true)
	for m in _mat.values(): if m is ShaderMaterial: m.set_shader_parameter("licht_oben", _tiefe.licht_oben); m.set_shader_parameter("licht_unten", _tiefe.licht_unten)
	if buehne.has("sonne"): var so: DirectionalLight3D = buehne.sonne; so.light_color = Color(e.sonne); so.light_energy = e.staerke; so.look_at_from_position(Vector3.ZERO, e.richtung)
	if buehne.has("umgebung"): (buehne.umgebung as Environment).sky.sky_material.set_shader_parameter("zimmer", load(T + (e.himmel if ResourceLoader.exists(T + e.himmel + ".webp") else "zimmer") + ".webp"))
# Schlag in Rockos Welt, 0..1: hebt die Farblichter auf Haut, Stachelhaaren und Boden sanft an
static func takt_setzen(wert: float) -> void:
	for n in ["haut", "wand", "stachelhaar", "lacksplitter", "tolle", "lack_boden", "jackenleder"]: if _mat.has(n): (_mat[n] as ShaderMaterial).set_shader_parameter("takt", clampf(wert, 0.0, 1.0))

# Fertige Materialien: haut, tal, fussel, nest, haar, haar_dick, flaum
static func farbwerte(d: Dictionary) -> Dictionary:
	var e := {}; for k in d: e[k] = Color(d[k]) if d[k] is String else d[k]
	return e
static func material(name: String) -> Material:
	if _mat.has(name): return _mat[name]
	var m: Material
	var faser := {"fnormal": load(T + "faser_normal.png"), "fhoehe": load(T + "faser_hoehe.png")}
	match name:
		"haut":
			m = shader_material("haut", {"fein": load(T + "haut_normal.png"), "daten": load(T + "haut_hfr.png"), "rausch": load(T + "rausch3d.res"), "struktur": HAUT_STRUKTUR})
			for k in HAUT: m.set_shader_parameter(k, Color(HAUT[k]))
		"finger":
			m = material("wand").duplicate(); m.set_shader_parameter("objekt", true); m.set_shader_parameter("kachel", 5.2); m.set_shader_parameter("furchen", 0.06); m.set_shader_parameter("struktur", 0.15); m.set_shader_parameter("dunkel", Color("#bd8068")); m.set_shader_parameter("mitte", Color("#d69d83")); m.set_shader_parameter("hell", Color("#e9bfa6")); m.set_shader_parameter("tief", Color(HAUT.tief))
		"wand":
			m = material("haut").duplicate(); m.set_shader_parameter("wand", true)
			for q in WAND: m.set_shader_parameter(q, Color(WAND[q]))
			for q in _licht_werte(): m.set_shader_parameter(q, _licht_werte()[q])
		"keks_boden", "fussel_boden", "schlamm_boden", "kaugummi_boden", "fundgrube_boden", "milben_boden", "schlot_boden", "schlot_decke", "zimmer_boden":
			var bo: Dictionary = BODEN[name]; m = shader_material("boden", _licht_werte().merged({"bild": load(T + "boden_" + bo.get("bilder", name.trim_suffix("_boden")) + "_farbe.png"), "relief": load(T + "boden_" + bo.get("bilder", name.trim_suffix("_boden")) + "_relief.png"), "rausch": load(T + "rausch3d.res")}).merged(bo).merged({"hautfein": load(T + "haut_normal.png")} if name == "schlot_boden" else {}))
			if name == "schlamm_boden": m.set_shader_parameter("risse", load(T + "haut_hfr.png"))
			if bo.has("farben"): m.set_shader_parameter("farben", PackedVector3Array(bo.farben.map(_v3)))
		"klumpen", "klumpen_fern", "kugel", "kugel_fern", "kaugummi_decke", "kaugummi_faden":
			m = shader_material("kaugummi", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}).merged(farbwerte(KAUGUMMI)))
			if name.begins_with("kaugummi_"): m.set_shader_parameter("eckdaten", true)
			else: m.set_shader_parameter("bild", load(T + "gestein_" + name + "_farbe.png")); m.set_shader_parameter("relief", load(T + "gestein_" + name + "_relief.png"))
			m.set_shader_parameter("lampen", _gummilampen)
		"kaugummi_blase": m = shader_material("kaugummiblase", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "lampen": _gummilampen})); m.render_priority = -1; m.next_pass = shader_material("kaugummiblase_vorn", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "lampen": _gummilampen}))
		"geruempel", "geruempel_fern", "kleinkram", "kleinkram_fern":
			m = shader_material("kram", _licht_werte().merged({"bild": load(T + "gestein_" + name + "_farbe.png"), "relief": load(T + "gestein_" + name + "_relief.png"), "rausch": load(T + "rausch3d.res"), "haufen": name.begins_with("geruempel"), "boden_folgen": name.begins_with("kleinkram")}).merged({"teil": load(T + "gestein_" + name + "_teil.png")} if name.begins_with("geruempel") else {}))
		"muenzweg_gold", "muenzweg_messing", "muenzweg_stahl", "muenzweg_kupfer": m = shader_material("kette", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "pflaster": true, "grund": {"gold": Color("#f2b83f"), "messing": Color("#d99c3a"), "stahl": Color("#c9ced2"), "kupfer": Color("#c47a4c")}[name.get_slice("_", 1)]}))
		"stachelhaar", "lacksplitter", "tolle": m = shader_material("lackhaar", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "art": {"stachelhaar": 0, "lacksplitter": 1, "tolle": 2}[name], "keime": PackedVector4Array(TOLLE_KEIME)})) # Schicht 11
		"glitzerklumpen", "glitzerklumpen_fern": m = shader_material("glitzerklumpen", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "bild": load(T + "gestein_%s_farbe.png" % name), "relief": load(T + "gestein_%s_relief.png" % name)}))
		"paillette": m = shader_material("paillette", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "toene": PackedVector3Array(PAILLETTEN.map(_v3))}))
		"ringmetall": m = shader_material("ringmetall", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "gravur": load(T + "gravur_laut.png")}))
		"rostplatte", "rostfels", "rostkrume", "rostschuppe": m = shader_material("rostplatte", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "mass": 1.35 if name in ["rostplatte", "rostfels"] else 0.5, "boden_folgen": name != "rostplatte"}))
		"box", "kabelkram": m = shader_material("box", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "farben_a": PackedVector3Array(BOX_TOENE.map(func(x): return _v3(x[0]))), "farben_b": PackedVector3Array(BOX_TOENE.map(func(x): return _v3(x[1])))}))
		"buehnen_boden": m = shader_material("buehnenboden", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "welle": PackedVector4Array([Vector4(0, 0, 0, -1), Vector4(0, 0, 0, -1), Vector4(0, 0, 0, -1), Vector4(0, 0, 0, -1), Vector4(0, 0, 0, -1), Vector4(0, 0, 0, -1)])}))
		"festival_fern", "festival_fern_klar": m = shader_material(name, {"rausch": load(T + "rausch3d.res")})
		"samtwiese": m = shader_material("samtwiese", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"festmuell", "festmuell_fern": m = shader_material("festmuell", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"mondlicht": m = shader_material("mondlicht", {"rausch": load(T + "rausch3d.res")})
		"seide": m = shader_material("seide", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"druckwelle", "staubrolle": m = shader_material(name, {"rausch": load(T + "rausch3d.res")}); m.render_priority = 3 if name == "druckwelle" else 2
		"rost_boden": m = shader_material("rostboden", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"rostbogen": m = shader_material("rostbogen", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"tanzplatte": m = shader_material("tanzplatte", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"glitzerwolke": m = shader_material("glitzerwolke", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"moor_boden": m = shader_material("glitzermoor", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"lack_boden": var wl := PackedVector4Array(); wl.resize(6); wl.fill(Vector4(0, 0, 0, -1)); m = shader_material("lackboden", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "welle": wl}))
		"metallstachel", "kette": m = shader_material(name, _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"milbenhaus": m = shader_material("milbenhaus", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "waende": PackedVector3Array(MILBENSTADT.waende.map(_v3)), "staub": Color(MILBENSTADT.staub), "fensterlicht": Color(MILBENSTADT.fenster)}))
		"milbe": m = stoff("Milbe")
		"milben_gewusel": m = shader_material("milben_gewusel", _licht_werte())
		"salz", "salz_fern", "salzkorn", "salzkorn_fern":
			var eb: Array = load(M + "salz_ebenen.gd").EBENEN; var ep := PackedVector4Array(); for i in range(0, eb.size(), 4): ep.append(Vector4(eb[i], eb[i + 1], eb[i + 2], eb[i + 3]))
			m = shader_material("salz", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "ebenen": ep, "toene": PackedVector3Array((SALZ_TOENE + [SALZ_WANDTON]).map(_v3)), "einfach": name.ends_with("_fern"), "boden_folgen": name.begins_with("salzkorn")}))
		"laserstrahl", "laserpunkt": m = shader_material("laserstrahl", {"rausch": load(T + "rausch3d.res"), "punkt": name == "laserpunkt"}); m.render_priority = 3
		"ringschein": m = shader_material("lichtfleck", {"rausch": load(T + "rausch3d.res"), "ringlicht": 1.0, "kraft": 0.0}); m.render_priority = 1
		"lichtfleck", "regenbogen": m = shader_material(name, {"rausch": load(T + "rausch3d.res")}); m.render_priority = 1 if name == "lichtfleck" else 2
		"salz_boden": m = shader_material("salzboden", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"fluse": m = shader_material("fussel", faser.merged(_licht_werte()).merged({"kachel": 1.3, "satt": 0.9}))
		"milbenkruste": m = shader_material("kruste", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "bild": load(T + "boden_fussel_farbe.png"), "relief": load(T + "boden_fussel_relief.png"), "staub": Color(MILBENSTADT.kruste)}))
		"roentgen_inhalt": m = shader_material("roentgen_inhalt", {})
		"eissplitter": m = shader_material("eissplitter", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "lampen": _gummilampen}))
		"schlamm_see": m = shader_material("schlammsee", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}).merged(farbwerte(SEE.schlamm)).merged({"relief": load(T + "boden_schlamm_relief.png")}))
		"glitzermoor": m = shader_material("schlammsee", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}).merged(farbwerte(SEE.glitzer)).merged({"relief": load(T + "boden_schlamm_relief.png")}))
		"schlamm_bach": m = shader_material("schlammbach", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "relief": load(T + "boden_schlamm_relief.png"), "hell": Color(SEE.schlamm.hell), "dunkel": Color(SEE.schlamm.dunkel), "himmel": Color(SEE.schlamm.himmel)}))
		"schaum_fleck": m = shader_material("schaumfleck", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"gas", "gas_saeule": m = shader_material(name, {"rausch": load(T + "rausch3d.res")}); m.render_priority = 2
		"windband": m = shader_material("windband", _licht_werte())
		"dampf": m = shader_material("dampf", {"rausch": load(T + "rausch3d.res")})
		"lichtstrahl": m = shader_material("lichtstrahl", {"rausch": load(T + "rausch3d.res")})
		"faden": m = stoff("Seil").duplicate()
		"fussel": m = shader_material("fussel", faser.merged(_licht_werte()).merged({"boden_folgen": true}))
		"nest": m = shader_material("fussel", faser.merged(_licht_werte()).merged({"boden_folgen": true, "kachel": 1.0}))
		"tal": m = shader_material("fussel", faser.merged(_licht_werte()).merged({"tal": true, "kachel": 0.5, "dicke": 0.2}))
		"schlamm": m = shader_material("schlamm", {"rausch": load(T + "rausch3d.res"), "hell": Color(SCHLAMM.hell), "dunkel": Color(SCHLAMM.dunkel)})
		"honig": m = shader_material("honig", {"rausch": load(T + "rausch3d.res"), "farbe": Color(HONIG.farbe), "leuchten": HONIG.leuchten})
		"kruemel": m = shader_material("kruemel", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"keks", "zwieback", "chips", "kristall", "keks_fern", "zwieback_fern", "chips_fern", "kristall_fern", "ente", "ente_fern", "insel", "insel_fern", "batzen", "batzen_fern", "kruste", "kruste_fern", "russ", "russ_fern", "schlot", "schlot_fern":
			var art := name.trim_suffix("_fern"); m = shader_material("brocken", _licht_werte().merged({"bild": load(T + "gestein_" + name + "_farbe.png"), "relief": load(T + "gestein_" + name + "_relief.png"), "rausch": load(T + "rausch3d.res")}).merged(GEBAECK[art]))
		"moebel", "hausrat", "hauswand": m = ShaderMaterial.new(); m.shader = load("res://src/welt/moebel.gdshader"); m.set_shader_parameter("rausch", load(T + "rausch3d.res")); for q in _licht_werte(): m.set_shader_parameter(q, _licht_werte()[q])
		"haar": m = shader_material("haar", _licht_werte())
		"haar_dick": m = shader_material("haar", _licht_werte().merged({"steif": 0.45}))
		"flaum": m = shader_material("flaum", _licht_werte())
		"kontakt": m = shader_material("kontakt", {}); m.render_priority = -5
		"schaumdecke": m = shader_material("schaumdecke", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"fell": m = shader_material("fell", _licht_werte())
		"jackenleder": m = shader_material("jackenleder", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"hemdstoff": m = shader_material("hemdstoff", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"halm_rueck": m = material("haar").duplicate()
		"nest_boden": m = shader_material("nestboden", _licht_werte().merged(faser).merged({"rausch": load(T + "rausch3d.res"), "faeden": PackedColorArray(["#ffffff", "#b5481f", "#2b7fb5", "#e2502f", "#f0e4cd", "#ef7fb8", "#2f8f86"].map(func(c): return Color(c)))}))
		"urfell": m = shader_material("urfell", _licht_werte().merged({"rausch": load(T + "rausch3d.res"), "fhoehe": load(T + "faser_hoehe.png"), "faeden": PackedColorArray(["#ffffff", "#b5481f", "#2b7fb5", "#e2502f", "#f0e4cd", "#ef7fb8", "#2f8f86"].map(func(c): return Color(c)))}))
		"unterwolle": m = shader_material("fell", _licht_werte().merged({"dunkel": 0.62, "breite": 0.0105, "glanz": 0.25}))
	if m is ShaderMaterial: for q in _tiefe: m.set_shader_parameter(q, _tiefe[q])
	_mat[name] = m; return m

static func netze(n: Node, erg: Array = []) -> Array:
	if n is MeshInstance3D: erg.append(n)
	for c in n.get_children(): netze(c, erg)
	return erg

# Ein Netz aus einer GLB nach Namen, z. B. Look.netz("fussel", "FusselNah0")
static func netz(datei: String, name: String) -> Mesh:
	var s: Node = load(M + datei + ".glb").instantiate(); var erg: Mesh = null
	for n in netze(s): if String(n.name) == name: erg = n.mesh
	s.free(); return erg

static func fussel_farbe(z: RandomNumberGenerator) -> Color:
	var g := 0.0
	for f in FUSSEL: g += f[1]
	var w := z.randf() * g; var c := Color.WHITE
	for f in FUSSEL:
		w -= f[1]
		if w <= 0.0: c = Color(f[0]); break
	c = c.srgb_to_linear() * z.randf_range(0.85, 1.15); c.a = 1.0; return c

# Bauch, Nabel und dichtes Haar ringsum. tal = Blick ins Fusseltal zeigen
static func landschaft_bauen(eltern: Node, tal := true) -> Node3D:
	var w := Node3D.new(); w.name = "Landschaft"; eltern.add_child(w)
	for d in (["bauch", "tal"] if tal else ["bauch"]):
		var t: Node = load(M + d + ".glb").instantiate(); w.add_child(t)
		for n in netze(t):
			if d == "bauch": n.material_override = material("haut")
			else: _schalen(n)
	if tal: _schlamm_bauen(w)
	if riese == "bruno": haarwald_bauen(w) # Rockos Bauch ist glatt
	return w

static func keks_farbe(x: float) -> Color:
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0]); g.colors = PackedColorArray(KEKS.map(func(c): return Color(c).srgb_to_linear())); return g.sample(x)

# Der Fusselberg im Nabel: echte Fussel in vielen Größen auf dunklem Grund
static func _berg_bauen(w: Node3D) -> void:
	var d := FileAccess.get_file_as_bytes(M + "berg.bin").to_float32_array(); var l := [[], [], [], [], []]
	for i in range(0, d.size(), 11): l[int(d[i + 10] * 4.99)].append(i)
	for s in 5:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = netz("fussel", "FusselMittel%d" % s); mm.instance_count = l[s].size()
		for k in l[s].size(): var i: int = l[s][k]; mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(d[i + 7], d[i + 8], d[i + 9]) * TAU).scaled(Vector3.ONE * d[i + 3]), Vector3(d[i], d[i + 1], d[i + 2]))); mm.set_instance_color(k, Color(d[i + 4], d[i + 5], d[i + 6])); mm.set_instance_custom_data(k, Color(1, 1, 1, 1))
		var x := MultiMeshInstance3D.new(); x.name = "Berg%d" % s; x.multimesh = mm; x.material_override = material("fussel"); w.add_child(x)

static func _schlamm_bauen(w: Node3D) -> void:
	_berg_bauen(w)
	var t: Node = load(M + "schlamm.glb").instantiate(); w.add_child(t)
	for n in netze(t): n.material_override = material("honig" if String(n.name).begins_with("Honig") else "schlamm")
	var d := FileAccess.get_file_as_bytes(M + "kruemel.bin").to_float32_array(); var l := [[], [], [], [], []]
	for i in range(0, d.size(), 8): l[int(d[i + 7])].append(i)
	for s in 5:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = netz("kruemel", "Kruemel%d" % s); mm.instance_count = l[s].size()
		for k in l[s].size(): var i: int = l[s][k]; mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(d[i + 4], d[i + 5], d[i + 6]) * TAU).scaled(Vector3.ONE * d[i + 3]), Vector3(d[i], d[i + 1], d[i + 2]))); mm.set_instance_color(k, keks_farbe(d[i + 5])); mm.set_instance_custom_data(k, Color(1, 1, 1, d[i + 6]))
		var x := MultiMeshInstance3D.new(); x.name = "Kruemel%d" % s; x.multimesh = mm; x.material_override = material("kruemel"); w.add_child(x)

static func _schalen(n: MeshInstance3D) -> void: # Faserschalen für das Tal
	var a: Array = n.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var am := ArrayMesh.new()
	for i in 6:
		var u := PackedVector2Array(); u.resize(v.size()); u.fill(Vector2(i / 5.0, 0)); a[Mesh.ARRAY_TEX_UV2] = u; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	n.mesh = am; n.material_override = material("tal")

const HAARWALD_FREI := [Vector3(20.6, 38.9, 4.0), Vector3(-21.0, 31.4, 4.2), Vector3(16.0, 48.0, 7.4), Vector3(4.6, 49.6, 8.4)] # Plaetze am Waldrand (Sternwarte, zweites Fundregal, Ringplatz, Dankesbrief): x, z, Radius
static func haarwald_bauen(eltern: Node) -> void:
	var d := FileAccess.get_file_as_bytes(M + "haarwald.bin").to_float32_array(); var n := d.size() / 10
	var nah := netz("haar", "HaarNah"); var mittel := netz("haar", "HaarFern"); var band := netz("haar", "HaarBand"); var sektoren := {}
	for i in n:
		var o := i * 10; if HAARWALD_FREI.any(func(f: Vector3) -> bool: return Vector2(d[o] - f.x, d[o + 2] - f.y).length() < f.z): continue
		var r := Vector2(d[o], d[o + 2]).length(); var ring := 0 if r < 52.0 else (1 if r < 80.0 else 2)
		var k := "%d_%d" % [ring, int((atan2(d[o + 2], d[o]) + PI) / TAU * (16 if ring < 2 else 8))]
		if not sektoren.has(k): sektoren[k] = []
		sektoren[k].append(o)
	for k in sektoren:
		var l: Array = sektoren[k]; var ring := int(k[0]); var mitte := Vector3.ZERO
		for o in l: mitte += Vector3(d[o], d[o + 1], d[o + 2])
		mitte /= l.size(); var puffer := PackedFloat32Array(); puffer.resize(l.size() * 20); var kasten := AABB(); var j := 0
		for o in l:
			var g := d[o + 3]; var nv := Vector3(d[o + 8], sqrt(maxf(0.0, 1.0 - d[o + 8] * d[o + 8] - d[o + 9] * d[o + 9])), d[o + 9]); var b := Basis(Quaternion(Vector3.UP, nv)) * g; var p := Vector3(d[o], d[o + 1] - 0.05, d[o + 2]) - mitte
			var w := [b.x.x, b.y.x, b.z.x, p.x, b.x.y, b.y.y, b.z.y, p.y, b.x.z, b.y.z, b.z.z, p.z, 1.0, 1.0, 1.0, d[o + 6], d[o + 4], d[o + 5], d[o + 7], 1.0]
			for q in 20: puffer[j + q] = w[q]
			j += 20; kasten = AABB(p, Vector3.ZERO).grow(g) if j == 20 else kasten.merge(AABB(p, Vector3.ZERO).grow(g))
		for stufe in 2:
			if ring > 0 and stufe == 1: break
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = [nah if stufe == 0 else mittel, mittel, band][ring]; mm.instance_count = l.size(); mm.buffer = puffer; mm.visible_instance_count = int(l.size() * HAAR_DICHTE)
			var x := MultiMeshInstance3D.new(); x.multimesh = mm; x.position = mitte; x.custom_aabb = kasten; x.material_override = material("flaum" if ring == 2 else "haar"); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ring < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if ring == 0: if stufe == 0: x.visibility_range_end = 32.0
			if ring == 0: if stufe == 1: x.visibility_range_begin = 32.0
			eltern.add_child(x)

# Farbkurve aus Blender (33 Lagen nebeneinander), damit Kontrast und Sättigung den Bildern entsprechen
static func farbkurve() -> Texture3D:
	var im: Image = load(T + "farbkurve.png").get_image(); im.decompress(); im.convert(Image.FORMAT_RGB8); var n := im.get_height(); var l: Array[Image] = []
	for i in n: l.append(im.get_region(Rect2i(i * n, 0, n, n)))
	var t := ImageTexture3D.new(); t.create(Image.FORMAT_RGB8, n, n, n, false, l); return t

# Sonne, Umgebung, Nachbearbeitung und Schlafzimmer im Hintergrund
static func licht_aufbauen(eltern: Node) -> Dictionary:
	for k in HAAR: RenderingServer.global_shader_parameter_set("haar_" + k, Color(HAAR[k]).srgb_to_linear())
	RenderingServer.global_shader_parameter_set("wind_staerke", WIND_STAERKE)
	var so := DirectionalLight3D.new(); so.name = "Sonne"; so.light_color = Color(SONNE_FARBE); so.light_energy = SONNE_STAERKE; so.shadow_enabled = true; so.light_angular_distance = 0.0; so.shadow_blur = 1.6
	so.directional_shadow_max_distance = 110.0; so.directional_shadow_split_1 = 0.09; so.directional_shadow_split_2 = 0.24; so.directional_shadow_split_3 = 0.5; so.directional_shadow_blend_splits = true; so.shadow_normal_bias = 1.4; so.shadow_bias = 0.05; so.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	eltern.add_child(so); so.look_at_from_position(Vector3.ZERO, SONNE_RICHTUNG)
	var u := Environment.new(); var sky := Sky.new(); var hw := {}
	if ResourceLoader.exists(T + "zimmer.webp"): hw = {"zimmer": load(T + "zimmer.webp"), "bild": true, "bereich": Vector4(0, -15, 360, 90)}
	sky.sky_material = shader_material("himmel", hw); sky.radiance_size = Sky.RADIANCE_SIZE_256; sky.process_mode = Sky.PROCESS_MODE_QUALITY
	u.background_mode = Environment.BG_SKY; u.sky = sky; u.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; u.ambient_light_energy = UMGEBUNG; u.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	u.tonemap_mode = Environment.TONE_MAPPER_AGX; u.tonemap_exposure = BELICHTUNG; u.tonemap_agx_contrast = KONTRAST
	u.adjustment_enabled = true; u.adjustment_color_correction = farbkurve()
	u.ssao_enabled = true; u.ssao_radius = 1.2; u.ssao_intensity = 2.0; u.ssao_light_affect = 0.1; u.ssao_ao_channel_affect = 0.0
	u.glow_enabled = true; u.glow_intensity = 0.35; u.glow_bloom = 0.03; u.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN; u.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.name = "Umgebung"; we.environment = u; eltern.add_child(we)
	var cl := CanvasLayer.new(); cl.name = "Schliff"; cl.layer = -1; eltern.add_child(cl); var cr := ColorRect.new(); cr.set_anchors_preset(Control.PRESET_FULL_RECT); cr.mouse_filter = Control.MOUSE_FILTER_IGNORE; cr.material = shader_material("ende"); cl.add_child(cr)
	return {"sonne": so, "umgebung": u, "schliff": cr}

# Gibt importierten Modellen ihre Oberflächen nach Materialnamen. werkzeug = vor der Kamera, sticht nicht in Wände und Haare
static func einkleiden(t: Node, werkzeug := false) -> void:
	for n in netze(t):
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i); var na := m.resource_name if m else "Creme"; n.set_surface_override_material(i, stoff(na, werkzeug))
			if na.begins_with("Kontakt"): n.visibility_range_end = 60.0
			if na.begins_with("Glas") or na.begins_with("Kontakt"): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func stoff(name: String, werkzeug := false) -> Material:
	name = name.trim_prefix("X_").split(".")[0]; var k := "stoff_" + name + ("_w" if werkzeug else "")
	if _mat.has(k): return _mat[k]
	if name.begins_with("Fussel"):
		if not werkzeug: return material("fussel")
		var fm := material("fussel").duplicate() as ShaderMaterial; fm.set_shader_parameter("boden_folgen", false); fm.set_shader_parameter("werkzeug", true); fm.set_shader_parameter("dicke", 0.0026); fm.set_shader_parameter("kachel", 26.0); fm.set_shader_parameter("satt", 0.55); fm.set_shader_parameter("sichtfeld", WERKZEUG_SICHTFELD); _mat[k] = fm; return fm
	if name == "Ente" or name == "Finger" or name == "Kontakt": return material(name.to_lower())
	if name.begins_with("Garn"): var ga := shader_material("garn", {"fnormal": load(T + "faser_normal.png"), "fhoehe": load(T + "faser_hoehe.png"), "rausch": load(T + "rausch3d.res"), "werkzeug": werkzeug, "sichtfeld": WERKZEUG_SICHTFELD, "farbe": Color({"GarnRot": "#d9502f", "GarnCreme": "#efe3cc", "GarnPetrol": "#17616a"}.get(name, "#d9502f"))}); _mat[k] = ga; return ga
	if name == "Keks" or name == "Chip" or name == "Zwieback":
		var gb: Dictionary = {"Keks": {"farbe": Color("#d29a56"), "kruste": Color("#9a5522"), "hell": Color("#f0d3a0"), "skala": 1.0, "relief": 1.0, "relief_rinde": 0.9, "rinde": load(T + "rinde.png")}, "Chip": {"farbe": Color("#f2ad34"), "kruste": Color("#94450f"), "hell": Color("#fcd074"), "fleck": 0.4, "rillen": 0.4, "skala": 0.19, "relief": 0.7, "relief_rinde": 0.8, "rau_rinde": 0.42, "glanz": 0.5, "durchschein": 0.25, "rinde": load(T + "chip.png")}, "Zwieback": {"farbe": Color("#e3b877"), "kruste": Color("#9c5a26"), "hell": Color("#f6dfae"), "skala": 1.3, "relief": 1.1, "relief_rinde": 0.6, "rinde": load(T + "rinde.png")}}[name]
		var gm := shader_material("gebaeck", gb.merged({"rausch": load(T + "rausch3d.res"), "bruch": load(T + "teig.png")})); _mat[k] = gm; return gm
	if name == "Ringfeuer": var rf := shader_material("ringfeuer", {"rausch": load(T + "rausch3d.res")}); _mat[k] = rf; return rf
	if name == "Hatschi": var ht := shader_material("tropfen", {"rausch": load(T + "rausch3d.res")}); _mat[k] = ht; return ht
	if name == "Reif": var re := shader_material("reif", {"werkzeug": werkzeug, "sichtfeld": WERKZEUG_SICHTFELD}); _mat[k] = re; return re
	if name == "BonbonRosa" or name == "BonbonBlau" or name == "Kaugummiblase" or name == "Murmelglas": var bo := shader_material("bonbon", {"rausch": load(T + "rausch3d.res"), "farbe": Color({"BonbonRosa": "#f0526e", "BonbonBlau": "#3fb3c4", "Kaugummiblase": "#ff7d9c", "Murmelglas": "#a5e0e4"}[name])}.merged({"Kaugummiblase": {"klar": 0.46, "schlieren": 1.0, "zittern": 0.016, "rau": 0.16}, "Murmelglas": {"klar": 0.12, "dicht": 0.8, "rau": 0.03}}.get(name, {}))); _mat[k] = bo; return bo
	if name == "Milbenhaus": var mh: ShaderMaterial = material("milbenhaus").duplicate(); mh.set_shader_parameter("einzeln", 1.0); _mat[k] = mh; return mh
	if name == "Milbe": var mf := shader_material("milbe_fern", _licht_werte()); _mat[k] = mf; return mf
	if name == "Pelz": var pe := shader_material("pelz", {"fnormal": load(T + "faser_normal.png"), "fhoehe": load(T + "faser_hoehe.png")}.merged(_licht_werte())); _mat[k] = pe; return pe
	if name.begins_with("Nagel") and name in ["Nagel", "NagelRand", "NagelMond"]: var na := shader_material("nagel", _licht_werte().merged({"rausch": load(T + "rausch3d.res")})); _mat[k] = na; return na
	if name == "Seifenblase": var sb := shader_material("seifenblase", {}); _mat[k] = sb; return sb
	if name == "Teich": var te := shader_material("teich", _licht_werte().merged({"rausch": load(T + "rausch3d.res")})); _mat[k] = te; return te
	if name == "Riesenglas": var rg := shader_material("riesenglas", {"rausch": load(T + "rausch3d.res")}.merged(_licht_werte())); _mat[k] = rg; return rg
	if name == "Decke": return material("kaugummi_decke")
	if name == "Eissplitter": return material("eissplitter")
	if name == "Kullerauge": var ka := shader_material("kulleraugen", {}); _mat[k] = ka; return ka
	if name == "MotteFern": var mf := shader_material("motte_fern", _licht_werte()); _mat[k] = mf; return mf
	if name == "Glutkern": var gk := shader_material("glutkern", {"rausch": load(T + "rausch3d.res")}.merged(_licht_werte())); _mat[k] = gk; return gk
	if name == "Mottenfluegel": var mo := shader_material("mottenfluegel", {"fnormal": load(T + "faser_normal.png"), "fhoehe": load(T + "faser_hoehe.png")}.merged(_licht_werte())); _mat[k] = mo; return mo
	if name == "Spitze": var sz := shader_material("spitze", {"muster": load(T + "spitze.png"), "werkzeug": werkzeug, "sichtfeld": WERKZEUG_SICHTFELD}); _mat[k] = sz; return sz
	if name == "Honig": return stoff("GlasBernstein", werkzeug) # Bernstein ums Mammut in funde_10
	if name == "GlasBernstein": var gb2: StandardMaterial3D = stoff("Glas", werkzeug).duplicate(); gb2.resource_name = name; gb2.albedo_color = Color(1.0, 0.42, 0.06, 0.45); gb2.rim = 0.2; _mat[k] = gb2; return gb2
	if name == "Urhaut": var uh := shader_material("urhaut", {"rausch": load(T + "rausch3d.res")}.merged(_licht_werte())); _mat[k] = uh; return uh
	if name == "Wasserstrahl": var ws := shader_material("wasserstrahl", _licht_werte().merged({"rausch": load(T + "rausch3d.res")})); _mat[k] = ws; return ws
	if name == "Tanzplatte": return material("tanzplatte")
	if name == "Jackenleder": return material("jackenleder")
	if name == "Hemdstoff": return material("hemdstoff")
	if name == "Ehering": var er := shader_material("ehering", {"rausch": load(T + "rausch3d.res"), "gravur": load(T + "gravur.png")}.merged(_licht_werte())); _mat[k] = er; return er
	if name == "Urlid": var ul := shader_material("urlid", {"rausch": load(T + "rausch3d.res")}.merged(_licht_werte())); _mat[k] = ul; return ul
	if name == "Urauge": var ua := shader_material("urauge", {}); _mat[k] = ua; return ua
	if name == "Ballonhaut": var bh := shader_material("ballon", {"rausch": load(T + "rausch3d.res"), "werkzeug": werkzeug, "sichtfeld": WERKZEUG_SICHTFELD}); _mat[k] = bh; return bh
	if name == "Seifenhaut": var sh := shader_material("seifenhaut", {"rausch": load(T + "rausch3d.res"), "werkzeug": werkzeug, "sichtfeld": WERKZEUG_SICHTFELD}); _mat[k] = sh; return sh
	if name == "Russdiamant": var rd := shader_material("russdiamant", {"rausch": load(T + "rausch3d.res")}); _mat[k] = rd; return rd
	if name == "Lichtklinge": var lk := shader_material("lichtklinge", {"werkzeug": werkzeug, "sichtfeld": WERKZEUG_SICHTFELD}); _mat[k] = lk; return lk
	if name == "Lichtspalt": var li: StandardMaterial3D = stoff("GlasRot", werkzeug).duplicate(); li.resource_name = name; li.albedo_color = Color(1.0, 0.75, 0.6, 1.0); li.emission_enabled = true; li.emission = Color(1.0, 0.42, 0.26); li.emission_energy_multiplier = 2.2; _mat[k] = li; return li
	if name == "Salzkristall" or name == "Salzrosa": var sk := shader_material("salzglas", {"rausch": load(T + "rausch3d.res"), "dichte": 0.8, "bunt": 0.5, "werkzeug": werkzeug, "sichtfeld": WERKZEUG_SICHTFELD}.merged({"klar": Color("#ffd9dd"), "tief": Color("#e08a9c")} if name == "Salzrosa" else {})); _mat[k] = sk; return sk
	if name.begins_with("Salzbunt"): var sbt: Array = [["#d993a0", "#c9506c"], ["#dcb878", "#cf8a22"], ["#9cc6da", "#3f93bd"], ["#bba4d8", "#8059bd"], ["#c4c1d2", "#9d96b8"]][int(name.substr(8, 1))]; var sbm := shader_material("salzglas", {"rausch": load(T + "rausch3d.res"), "dichte": .66, "bunt": .22, "kern": .85, "klar": Color(sbt[0]), "tief": Color(sbt[1])}); _mat[k] = sbm; return sbm
	if name == "Salzsegel": var ss2 := shader_material("salzglas", {"rausch": load(T + "rausch3d.res"), "dichte": 0.55, "bunt": 0.75}); _mat[k] = ss2; return ss2
	if name == "Salzglas": var sg := shader_material("salzglas", {"rausch": load(T + "rausch3d.res"), "werkzeug": werkzeug, "sichtfeld": WERKZEUG_SICHTFELD}); _mat[k] = sg; return sg
	if name == "Laserlinse": var ll: StandardMaterial3D = stoff("GlasRot", werkzeug).duplicate(); ll.resource_name = name; ll.albedo_color = Color(1.0, 0.25, 0.18, 0.9); ll.emission_enabled = true; ll.emission = Color(1.0, 0.22, 0.12); ll.emission_energy_multiplier = 0.6; _mat[k] = ll; return ll
	if name == "Strick": var sr := shader_material("strick", {}); _mat[k] = sr; return sr
	if name == "Sprayflamme": var spf := shader_material("sprayflamme", {"rausch": load(T + "rausch3d.res")}); _mat[k] = spf; return spf
	if name == "Flamme": var fl := shader_material("flamme", {"rausch": load(T + "rausch3d.res")}); _mat[k] = fl; return fl
	if name == "GlasRot" or name == "GlasBlau": var gf: StandardMaterial3D = stoff("Glas", werkzeug).duplicate(); gf.resource_name = name; gf.albedo_color = Color(1.0, 0.16, 0.10, 0.55) if name == "GlasRot" else Color(0.10, 0.45, 1.0, 0.55); gf.rim = 0.2; _mat[k] = gf; return gf
	if name == "Glas" or name == "Lampe":
		var g := StandardMaterial3D.new(); g.resource_name = name
		if name == "Glas": g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.albedo_color = Color(0.85, 0.97, 0.97, 0.12); g.roughness = 0.04; g.metallic_specular = 0.9; g.rim_enabled = true; g.rim = 0.6; g.cull_mode = BaseMaterial3D.CULL_DISABLED
		else: g.emission_enabled = true; g.emission = Color("#ffdf9a"); g.emission_energy_multiplier = 9.0
		if werkzeug: g.use_z_clip_scale = true; g.z_clip_scale = 0.12; g.use_fov_override = true; g.fov_override = WERKZEUG_SICHTFELD
		_mat[k] = g; return g
	var s: Array = STOFFE.get(name, ["#ff00ff", 0.5, 0.0, 0.0, "#ffffff", 0.0, {}])
	var m := shader_material("stoff", {"rausch": load(T + "rausch3d.res"), "narbe": load(T + "haut_normal.png"), "farbe": Color(s[0]), "rau": s[1], "metall": s[2], "lack": s[3], "abrieb": Color(s[4]), "abrieb_staerke": s[5], "skala": 2.5 if werkzeug else 0.5, "werkzeug": werkzeug, "sichtfeld": WERKZEUG_SICHTFELD})
	for z in s[6]: m.set_shader_parameter(z, s[6][z])
	m.resource_name = name; _mat[k] = m; return m

# Werkzeug für die Ich-Sicht: an die Kamera hängen, ohne Versatz. Schleifen werden gesetzt, Fussel im Glas eingekleidet.
static func werkzeug_laden(name: String) -> Node3D:
	var w: Node3D = load(M + name + ".glb").instantiate(); einkleiden(w, true)
	for n in netze(w): n.layers = 3; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ap: AnimationPlayer = w.find_child("AnimationPlayer", true, false)
	if ap:
		for a in ap.get_animation_list(): ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in SCHLEIFEN else Animation.LOOP_NONE
	return w

# Fussel, den die leeren Hände tragen: unter Halt gehängt, sticht wie das Werkzeug nirgends hinein. sorte 0 bis 4.
static func fussel_in_hand(haende: Node3D, sorte: int, farbe: Color, groesse := 0.34) -> Node3D:
	if not _mat.has("fussel_hand"):
		var m := material("fussel").duplicate() as ShaderMaterial; m.set_shader_parameter("boden_folgen", false); m.set_shader_parameter("werkzeug", true); m.set_shader_parameter("sichtfeld", WERKZEUG_SICHTFELD); _mat["fussel_hand"] = m
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = netz("fussel", "FusselNah%d" % sorte); mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * groesse))); mm.set_instance_color(0, farbe)
	var x := MultiMeshInstance3D.new(); x.name = "Getragen"; x.multimesh = mm; x.material_override = _mat["fussel_hand"]; x.layers = 3; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	haende.find_child("Halt", true, false).add_child(x); return x

# Warme Lampen an allen Markern, deren Name mit Licht beginnt (Hütte, Lagerfeuer, Lichterkette)
static func lampen(t: Node, kraft := 1.0) -> void:
	for n in t.find_children("Licht*", "Node3D", true, false):
		if n is MeshInstance3D: continue
		var l := OmniLight3D.new(); l.light_color = Color("#ffc074"); l.light_energy = 2.4 * kraft; l.omni_range = 6.5; l.omni_attenuation = 1.4; l.shadow_enabled = false; n.add_child(l)

# Dichtes Fell. Ein Netz ist ein ganzes Büschel, das zusammen wächst und zusammen gemäht wird.
# art: "deck" (langes Haar), "unter" (kurze Unterwolle), jeweils auch mit "_fern" (halb so viele, breitere Halme)
static var _bueschel := {}
static func bueschel(art: String) -> ArrayMesh:
	if _bueschel.has(art): return _bueschel[art]
	var fern := art.ends_with("_fern"); var unter := art.begins_with("unter"); var n := (22 if unter else 11) / (2 if fern else 1); var teile := (3 if unter else 7) - (0 if not fern else (1 if unter else 4)); var radius := 0.44 if unter else 0.30
	var z := RandomNumberGenerator.new(); z.seed = 7; var v := PackedVector3Array(); var nn := PackedVector3Array(); var c0 := PackedFloat32Array(); var c1 := PackedFloat32Array(); var ix := PackedInt32Array()
	for h in n:
		var w := z.randf() * TAU; var r := sqrt((h + 0.5) / n) * radius; var lang := z.randf_range(0.45, 1.0) if z.randf() < 0.8 else z.randf_range(1.0, 1.35); var dreh := z.randfn(0, 0.34); var b := z.randf_range(0.65, 1.4); var br := z.randf_range(0.8, 1.25) * (1.7 if fern else 1.0); var q := z.randf(); var i0 := v.size()
		for k in teile + 1:
			for e in ([-0.5, 0.5] if k < teile else [0.0]):
				v.append(Vector3(e, float(k) / teile, 0)); nn.append(Vector3.BACK); c0.append_array([cos(w) * r, sin(w) * r, lang, q]); c1.append_array([cos(dreh), sin(dreh), b, br])
		for k in teile - 1: var a := i0 + k * 2; ix.append_array([a, a + 1, a + 3, a, a + 3, a + 2])
		var l := i0 + (teile - 1) * 2; ix.append_array([l, l + 1, l + 2])
	var f := []; f.resize(Mesh.ARRAY_MAX); f[Mesh.ARRAY_VERTEX] = v; f[Mesh.ARRAY_NORMAL] = nn; f[Mesh.ARRAY_CUSTOM0] = c0; f[Mesh.ARRAY_CUSTOM1] = c1; f[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)); m.custom_aabb = AABB(Vector3(-1, -0.2, -1), Vector3(2, 1.6, 2)); _bueschel[art] = m; return m

# Wo Fell steht, ist die Haut darunter dunkler und stoppelig. maske: 1 Bildpunkt = 0,25 m, Rot = 1 dicht, 0 frei; Fläche 100 x 100 m um den Nabel
static func fell_maske_setzen(maske: Texture2D) -> void: material("haut").set_shader_parameter("fell_maske", maske)

# ---------- Glattrasur (docs/GLATTE-HAUT.md) ----------
# Maske: RG8, 576 x 288, 0,125 m je Punkt, Rot = glatt, Gruen = Schaum, deckt x -36..36 und z 10..46 ab. null schaltet alles wieder ab, dann rechnet auch nichts mit
static var _glatt_mehr: Array[ShaderMaterial] = []
static func glatt_maske_setzen(maske: Texture2D) -> void:
	var alle: Array[ShaderMaterial] = [material("haut"), material("flaum"), material("schaumdecke")]; alle.append_array(_glatt_mehr)
	for m in alle: m.set_shader_parameter("glatt_maske", maske); m.set_shader_parameter("glatt_an", maske != null)
# Eigene Materialien mit glatthaut.gdshaderinc (zum Beispiel die Stoppeln) bekommen die Maske mit
static func glatt_anmelden(m: ShaderMaterial) -> void: _glatt_mehr.append(m)
# Lichtstreifen ueber den ganzen Bauch, 0 bis 1 in etwa 1,6 s. 0 und 1 sind aus
static func glanzlauf_setzen(wert: float) -> void: material("haut").set_shader_parameter("glanzlauf", clampf(wert, 0.0, 1.0))
# Schaumdecke 16 cm dick, liegt auf der Haut. Nur sichtbar lassen, solange Schaum da ist: visible = false spart alles
static func schaumdecke_bauen(eltern: Node) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.name = "Schaumdecke"; n.mesh = netz("schaumdecke", "Schaumdecke"); n.material_override = material("schaumdecke"); n.custom_aabb = AABB(Vector3(-37, -30, 9), Vector3(74, 40, 38)); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; eltern.add_child(n); return n

# ---------- Tiefe Schichten ----------
static var _tiefe := {}
static func _v3(c: String) -> Vector3: var l := Color(c).srgb_to_linear(); return Vector3(l.r, l.g, l.b)
# Bei jedem Schichtwechsel aufrufen (oder boden weich überblenden): stellt alle Materialien auf die neue Tiefe ein
## Wer noch keinen eigenen Eintrag hat, sieht aus wie die Schicht darüber.
static func tiefe_von(schicht: int) -> Dictionary: return TIEFEN[TIEFEN.keys().filter(func(k: int) -> bool: return k <= schicht).max()]

static func tiefe_setzen(schicht: int, boden := NAN) -> void:
	var e: Dictionary = tiefe_von(schicht); var g: Color = Color(e.glut).srgb_to_linear()
	_tiefe.merge({"nabel_boden": e.boden if is_nan(boden) else boden, "nabel_glut": Vector3(g.r, g.g, g.b) * e.glut_kraft, "nabel_rest": e.rest, "nabel_wand": e.get("wand", Vector3.ONE), "nabel_wandton": e.get("wandton", Vector3.ONE), "rotstreu": e.get("rotstreu", 1.0), "wandrest": e.get("wandrest", Vector3.ZERO), "nabel_ton": _v3(e.get("ton", "#ffffff"))}, true)
	for m in _mat.values(): if m is ShaderMaterial: for q in _tiefe: m.set_shader_parameter(q, _tiefe[q])

# Zusatzwert eines Kristalls. unten/oben_ab in Vierteln: ganzes Stueck 0, 0. Nach dem ersten Schnitt bleibt unten 0, oben_ab 1 stehen, das fallende Stueck hat unten 3, oben_ab 0
static func salz_wert(angeschnitten: float, licht: float, farbe: int, zufall: float, unten := 0, oben_ab := 0) -> Color: return Color(angeschnitten, licht, farbe + 8 * unten + 40 * oben_ab, zufall)

# Schicht 9: Boden fast eben, zur Wand hin flach ansteigend
static func salz_hoehe(x: float, y: float) -> float: var r := sqrt(x * x + y * y); return TIEFEN[9].boden + 0.55 + 0.12 * sin(x * 0.31 + 1.0) * sin(y * 0.27) + 1.5 * smoothstep(12.0, 19.5, r) * (0.75 + 0.25 * sin(atan2(y, x) * 5.0))
# Bauplan der Kathedrale: [{t = Lage, form 0..4 (Saeule, Orgel, Bogen, Nadel, Block), farbe 0..6, zufall, hoehe}]. Mitte frei, Kranz aus Boegen, hohe Saeulen, an der Wand Orgelpfeifen wie Kirchenfenster, dazwischen Nadeln und Bloecke
static func salzplan(anzahl := 155, saat := 9) -> Array:
	var z := RandomNumberGenerator.new(); z.seed = saat; var l := []; var orte := []
	var setzen := func(w: float, r: float, form: int, h: float, breit: float, dreh: float, neig := 0.0) -> void:
		var x := cos(w) * r; var y := sin(w) * r; var bs := Basis(Vector3(-sin(w), 0, cos(w)), neig) * Basis(Vector3.UP, dreh); var fa := posmod(int(floorf(w / TAU * 7.0 + 0.5 * sin(w * 3.0) + z.randf_range(-0.45, 0.45))), 7)
		l.append({"t": Transform3D(bs * Basis.from_scale(Vector3(breit, h, breit)), Vector3(x, salz_hoehe(x, y) - 0.04, y)), "form": form, "farbe": fa, "zufall": z.randf(), "hoehe": h}); orte.append(Vector3(x, y, breit * [0.24, 0.42, 0.5, 0.16, 0.42][form]))
	for i in 7: var w := TAU * (i + 0.5) / 7.0; setzen.call(w, 7.6, 2, z.randf_range(6.2, 7.6), z.randf_range(5.0, 5.8), -w + PI / 2)
	for i in 14: var w := TAU * i / 14.0 + 0.11; setzen.call(w, 11.6 + 0.8 * (i % 2), 0, z.randf_range(8.0, 11.0), z.randf_range(5.6, 7.0), z.randf() * TAU, z.randf_range(-0.03, 0.05))
	for i in 20:
		var w := TAU * i / 20.0 + z.randf_range(-0.04, 0.04); var ho := z.randf_range(6.0, 10.8); var wr := 30.0
		for q in 24: wr = minf(wr, wandradius(Vector3(cos(w + (q % 3 - 1) * 0.10), 0, sin(w + (q % 3 - 1) * 0.10)) * 18.0 + Vector3(0, TIEFEN[9].boden + 0.5 + ho * 0.12 * (q / 3), 0))) # nirgends soll eine Hautfalte durch die Pfeifen stossen
		setzen.call(w, wr - 0.62, 1, ho, z.randf_range(5.0, 6.4), -w + PI / 2, 0.0)
	var v := 0
	while l.size() < anzahl and v < 6000:
		v += 1; var w := z.randf() * TAU; var r := sqrt(z.randf_range(0.075, 1.0)) * 17.4; var form: int = [3, 3, 4, 4, 0, 0, 1][z.randi_range(0, 6)]; var h := z.randf_range(2.0, 4.6) * (1.0 if r > 9.0 else 0.8); var br: float = h * z.randf_range(0.65, 0.95) * [1.0, 0.8, 1.0, 1.3, 0.75][form]; var x := cos(w) * r; var y := sin(w) * r; var eng := false; var ra: float = br * [0.24, 0.42, 0.5, 0.16, 0.42][form]
		for o in orte: if Vector2(o.x - x, o.y - y).length() < (o.z + ra) * (0.72 if v > 1500 else 0.95): eng = true; break
		if not eng: setzen.call(w, r, form, h, br, z.randf() * TAU, z.randf_range(-0.12, 0.12))
	return l
# Karte der Kristalle fuer die Spiegelung im Boden: nach groesseren Aenderungen neu rufen (rest = Anteil, der je Kristall noch steht, leer = alles)
static func salz_karte_setzen(plan: Array, rest := []) -> void:
	var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for i in plan.size():
		var e: Dictionary = plan[i]; var h: float = e.hoehe * (float(rest[i]) if i < rest.size() else 1.0); if h < 0.2: continue
		var o: Vector3 = e.t.origin; var br: float = e.t.basis.get_scale().x; var fa := Color(SALZ_TOENE[e.farbe]); var ty: int = e.form; var ax: Vector3 = e.t.basis.x.normalized(); var halb: Vector2 = [Vector2(0.17, 0.17), Vector2(0.42, 0.10), Vector2(0.46, 0.10), Vector2(0.09, 0.09), Vector2(0.38, 0.32)][ty] * br; var m := int(halb.length() / 0.3125) + 2; var cx := int((o.x + 20.0) / 0.3125); var cy := int((o.z + 20.0) / 0.3125)
		for a in range(cx - m, cx + m + 1): for b in range(cy - m, cy + m + 1):
			if a < 0 or b < 0 or a > 127 or b > 127: continue
			var d := Vector2(a * 0.3125 + 0.156 - 20.0 - o.x, b * 0.3125 + 0.156 - 20.0 - o.z); var u := absf(d.x * ax.x + d.y * ax.z) / halb.x; var q := absf(d.x * ax.z - d.y * ax.x) / maxf(halb.y, 0.2); if maxf(u, q) > 1.15: continue
			var hh := h * (1.0 - 0.6 * minf(u, 1.0)) if ty == 1 else (h if ty != 2 else h * 0.9); if im.get_pixel(a, b).a < hh / 12.0: im.set_pixel(a, b, Color(fa.r, fa.g, fa.b, minf(hh / 12.0, 1.0)))
	im.generate_mipmaps(); material("salz_boden").set_shader_parameter("karte", ImageTexture.create_from_image(im))

# Laserstrahlen: ein MultiMesh fuer alle Teilstuecke. strahlen_bauen einmal, strahlen_setzen(m, [[von, nach, farbe, kraft, flackern], ...]) bei jeder Aenderung. Am Ende sitzt ein Lichtpunkt
static func strahlen_bauen(eltern: Node, hoechstens := 160) -> Array[MultiMeshInstance3D]:
	var l: Array[MultiMeshInstance3D] = []
	for art in ["laserstrahl", "laserpunkt"]:
		var q := PlaneMesh.new(); q.orientation = PlaneMesh.FACE_Z; q.size = Vector2.ONE; q.center_offset = Vector3(0, 0.5, 0); q.subdivide_depth = 0 if art == "laserpunkt" else 15
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = hoechstens; mm.visible_instance_count = 0
		var x := MultiMeshInstance3D.new(); x.name = art.capitalize(); x.multimesh = mm; x.material_override = material(art); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.custom_aabb = AABB(Vector3(-25, -160, -25), Vector3(50, 200, 50)); eltern.add_child(x); l.append(x)
	return l
static func strahl_lage(von: Vector3, nach: Vector3) -> Transform3D:
	var y := nach - von; if y.length() < 0.001: y = Vector3(0, 0.001, 0)
	var x := y.cross(Vector3(0.31, 0.2, 0.93) if absf(y.normalized().z) < 0.8 else Vector3.RIGHT).normalized(); return Transform3D(Basis(x, y, x.cross(y).normalized()), von)
static func strahlen_setzen(m: Array[MultiMeshInstance3D], liste: Array) -> void:
	var n := mini(liste.size(), m[0].multimesh.instance_count); for x in m: x.multimesh.visible_instance_count = n
	for i in n:
		var e: Array = liste[i]; var cu := Color(e[3], e[4] if e.size() > 4 else 0.0, fmod(i * 0.618, 1.0), 0)
		m[0].multimesh.set_instance_transform(i, strahl_lage(e[0], e[1])); m[1].multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.6 + 0.6 * e[3])), e[1]))
		for x in m: x.multimesh.set_instance_color(i, e[2]); x.multimesh.set_instance_custom_data(i, cu)
# Bis zu vier helle Stellen, die in Kristallen und Boden aufblitzen: [[ort, kraft, farbe], ...]. nacht 0..1: nur noch Strahlen und Leuchten (T-Shirt-Nacht, Batterie leer)
static func salz_lichter(liste: Array, nacht := 0.0) -> void:
	var o := PackedVector4Array(); var f := PackedVector3Array()
	for i in 4: var da := i < liste.size(); o.append(Vector4(liste[i][0].x, liste[i][0].y, liste[i][0].z, liste[i][1]) if da else Vector4.ZERO); var c: Color = (liste[i][2] if da else Color.WHITE).srgb_to_linear(); f.append(Vector3(c.r, c.g, c.b))
	for q in ["salz", "salz_fern", "salzkorn", "salzkorn_fern", "salz_boden"]: var m := material(q) as ShaderMaterial; m.set_shader_parameter("strahler", o); m.set_shader_parameter("strahlfarbe", f); m.set_shader_parameter("nacht", nacht)
# 0 = Tag, 1 = T-Shirt-Nacht (Farben ahnt man noch), 2 = stockdunkel (Durchbruch, Batterie leer). licht = Rueckgabe von nabel_licht
static func kathedrale_nacht(an: float, licht: Dictionary) -> void:
	var s := clampf(an - 1.0, 0.0, 1.0); an = minf(an, 1.0); var rest := 1.0 - 0.96 * s
	for q in ["salz", "salz_fern", "salzkorn", "salzkorn_fern", "salz_boden"]: (material(q) as ShaderMaterial).set_shader_parameter("nacht", an + 0.07 * s)
	var e: Dictionary = TIEFEN[9]; _tiefe.merge({"nabel_glut": _v3(e.glut) * e.glut_kraft * (1.0 - 0.95 * an) * rest, "nabel_rest": lerpf(e.rest, 0.035, an) * rest}, true)
	for m in _mat.values(): if m is ShaderMaterial: for q in ["nabel_glut", "nabel_rest"]: m.set_shader_parameter(q, _tiefe[q])
	var lw := _licht_werte(); var tl := (1.0 - 0.55 * an) * (1.0 - 0.98 * s) # Restlicht der Zimmerluft, das sonst auch tief unten noch ankommt
	for q in ["wand", "salz", "salz_fern", "salzkorn", "salzkorn_fern", "salz_boden"]: for w in lw: (material(q) as ShaderMaterial).set_shader_parameter(w, lw[w] * tl)
	material("wand").set_shader_parameter("reif_licht", (1.0 - 0.95 * an) * rest); licht.strahl.light_energy = lerpf(9.0, 0.25, an) * rest; for o in licht.laternen: o.light_energy = lerpf(0.9, 0.0, an)
	material("lichtstrahl").set_shader_parameter("kraft", lerpf(0.11, 0.02, an) * rest)
# Schicht 10: Kessel mit Ringwall. Innen flach (der Ring liegt dort), Wall bei etwa 11,5 m, dahinter eine Rinne zum Rodeln, dann rund in die Wand hinauf
static func nest_hoehe(x: float, y: float) -> float:
	var r := sqrt(x * x + y * y); var w := atan2(y, x); var wall := exp(-pow((r - 11.4 - 0.5 * sin(w * 3.0 + 0.6)) / 1.75, 2.0)) * (1.9 + 0.45 * sin(w * 5.0 + 1.0) + 0.25 * sin(w * 11.0))
	return TIEFEN[10].boden + 0.35 * smoothstep(0.0, 8.0, r) + wall + 6.5 * pow(smoothstep(12.5, 20.0, r), 1.6) + 0.10 * sin(x * 0.9 + 1.0) * sin(y * 0.8)
# Plattgelegenes Fell auf dem Nestboden, im Kreis gestrichen. Nur Schmuck, zaehlt nicht. Rueckgabe: [Lage, Form 0..3, Zusatz]
static func nest_filz() -> Array:
	var z := RandomNumberGenerator.new(); z.seed = 1012; var l := []
	for i in 210:
		var r := sqrt(z.randf_range(0.10, 1.0)) * 17.0; var w := i * 2.39996; if absf(r - 4.5) < 1.5 or absf(r - 11.5) < 1.0: continue
		var o := Vector3(cos(w) * r, 0, sin(w) * r); var g := z.randf_range(0.8, 1.5); o.y = nest_hoehe(o.x, o.z) - 0.10 * g; var n := Vector3(nest_hoehe(o.x - 0.5, o.z) - nest_hoehe(o.x + 0.5, o.z), 1.0, nest_hoehe(o.x, o.z - 0.5) - nest_hoehe(o.x, o.z + 0.5)).normalized(); var ta := Vector3(-sin(w), 0, cos(w)).rotated(Vector3.UP, z.randf_range(-0.5, 0.5)); ta = (ta - n * n.dot(ta)).normalized()
		l.append([Transform3D(Basis(n.cross(ta) * g * 1.25, n * g * 0.5, ta * g * 1.15), o), str(z.randi_range(0, 3)), Color(0, 0, 0, z.randf())])
	return l
# Reste aus allen Schichten, die er in seinen Ringwall geflochten hat. Rueckgabe je Art: [Datei, Netz ohne Groessenwort, Stoff, Lagen, Farben, Zusatz]. Liegen halb im Filz, nur Schmuck
static func nest_reste(anzahl := 1.0) -> Array:
	var z := RandomNumberGenerator.new(); z.seed = 1010; var l := {}
	for a in [["gestein_keks", "Keks", 4, "keks", 9, 0.42], ["gestein_ente", "Ente", 1, "ente", 3, 0.36], ["gestein_kugel", "Kugel", 4, "kugel", 9, 0.32], ["gestein_kleinkram", "Kleinkram", 6, "kleinkram", 16, 0.36], ["gestein_kruste", "Kruste", 4, "kruste", 8, 0.42], ["gestein_geruempel", "Geruempel", 4, "geruempel", 5, 0.42], ["gestein_zwieback", "Zwieback", 4, "zwieback", 5, 0.40], ["gestein_chips", "Chips", 4, "chips", 7, 0.42], ["gestein_salzkorn", "Salzkorn", 5, "salzkorn", 12, 0.42]]:
		for i in int(a[4] * anzahl):
			var w := z.randf() * TAU; var r := 11.2 + 0.5 * sin(w * 3.0 + 0.6) + z.randf_range(-1.6, 1.6); var g: float = a[5] * z.randf_range(1.2, 2.4); var o := Vector3(cos(w) * r, 0, sin(w) * r); o.y = nest_hoehe(o.x, o.z) + g * 0.45; var na: String = a[1] + "%s" + str(z.randi_range(0, int(a[2]) - 1))
			if not l.has(na): l[na] = [a[0], na, a[3], [], [], []]
			l[na][3].append(Transform3D(Basis.from_euler(Vector3(z.randf(), z.randf(), z.randf()) * TAU).scaled(Vector3.ONE * g), o)); l[na][4].append(kaugummi_farbe(z) if a[3] == "kugel" else Color(["#e58fa6", "#e8b45a", "#7fb6d8", "#a98fd6", "#d8d4e6"][z.randi_range(0, 4)]) if a[3] == "salzkorn" else Color.WHITE); l[na][5].append(Color(0, 0, 0, z.randf()))
	return l.values()
# Groesse des Urfussels in m -> Lage eines Fellbueschels an seinem Marker (y zeigt weg von ihm). Der Strich laeuft nach unten und ein wenig nach hinten
static func urfell_lage(marker: Transform3D, groesse: float, zufall: float, hinten := Vector3(0, 0, -1)) -> Transform3D:
	var n := marker.basis.y.normalized(); var hin := Vector3.DOWN + hinten * 0.35; var u := hin - n * n.dot(hin); if u.length() < 0.15: u = hinten - n * n.dot(hinten)
	u = u.normalized(); return Transform3D(Basis(n.cross(u), n, u) * Basis(Vector3.UP, (zufall - 0.5) * 0.7) * Basis.from_scale(Vector3.ONE * groesse * 0.125 * (0.92 + 0.22 * fposmod(zufall * 7.3, 1.0))), marker.origin - n * groesse * 0.012)
# Goldenes Licht vom Ring: an 0..1 ueber die drei Akte. ort = Mitte des Rings
static func nest_schein(an: float, ort: Vector3) -> void:
	var u: ShaderMaterial = material("urfell"); var b: ShaderMaterial = material("nest_boden"); u.set_shader_parameter("schein", an); u.set_shader_parameter("schein_ort", ort); b.set_shader_parameter("gold", an); b.set_shader_parameter("schein_ort", ort)
	stoff("Ehering").set_shader_parameter("warm", an); material("wand").set_shader_parameter("urfilz", 1.0); var e: Dictionary = TIEFEN[10]; _tiefe.merge({"nabel_glut": _v3(e.glut) * lerpf(e.glut_kraft, 0.42, an), "nabel_rest": lerpf(e.rest, 0.16, an)}, true)
	for m in _mat.values(): if m is ShaderMaterial: for q in ["nabel_glut", "nabel_rest"]: m.set_shader_parameter(q, _tiefe[q])
# Haarspray-Fackel (Schicht 11): zwei gemalte Schlaeuche laengs -Z ab der Duese. Danach sprayflamme_setzen(rueckgabe, ...) je Bild oder bei Aenderung
static func sprayflamme_bauen(eltern: Node, laenge := 9.0) -> Node3D:
	var w := Node3D.new(); w.name = "Sprayflamme"; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 40; var k := 44
	for i in k + 1:
		var h := float(i) / k; var r := 0.05 + 0.95 * pow(h, 0.85) * (1.0 - 0.62 * pow(h, 3.0)); var h2 := h + 0.01; var steig := (0.05 + 0.95 * pow(h2, 0.85) * (1.0 - 0.62 * pow(h2, 3.0)) - r) / (0.01 * laenge)
		for j in n: var a := TAU * j / n; st.set_normal(Vector3(cos(a), sin(a), steig).normalized()); st.add_vertex(Vector3(cos(a) * r, sin(a) * r, -h))
	for i in k:
		for j in n: var a := i * n + j; var b := i * n + (j + 1) % n; for x in [a, a + n, b, b, a + n, b + n]: st.add_index(x)
	var netz_ := st.commit()
	for l in 2:
		var m := MeshInstance3D.new(); m.name = ["Aussen", "Kern"][l]; m.mesh = netz_; var sm: ShaderMaterial = stoff("Sprayflamme").duplicate(); sm.set_shader_parameter("lage", float(l)); sm.set_shader_parameter("laenge", laenge); sm.render_priority = l; m.material_override = sm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3(-4, -4, -laenge - 1.0), Vector3(8, 8, laenge + 2.0)); w.add_child(m)
	eltern.add_child(w); return w
# an 0..1 = Anzuenden und Loslassen weich fahren; frei 0..1 = Anteil der Laenge bis zum Aufprall (1 = trifft nichts); lack 0..1 = dort wird sie blau
static func sprayflamme_setzen(flamme: Node3D, an: float, frei := 1.0, lack := 0.0) -> void:
	flamme.visible = an > 0.01
	for m: MeshInstance3D in flamme.get_children(): m.material_override.set_shader_parameter("an", an); m.material_override.set_shader_parameter("frei", frei); m.material_override.set_shader_parameter("lack", lack)
# Rundbild aus drei Ebenen (texturen/<name>_hinten, _mitte, _vorn.webp), gewoelbt, Mitte bei -Z in abstand m. name = "hochzeit" oder "rocko_band". Material: rundbild_bauen(...).material_override
static func rundbild_bauen(eltern: Node, name: String, abstand := 90.0, breite_grad := 96.0) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var b := deg_to_rad(breite_grad); var h := abstand * b * 9.0 / 16.0
	for j in 2: for i in 33: var w := (i / 32.0 - 0.5) * b; st.set_uv(Vector2(i / 32.0, 1.7 - 2.4 * j)); st.add_vertex(Vector3(sin(w) * abstand, (j - 0.5) * h * 2.4, -cos(w) * abstand)) # oben und unten laeuft das Bild weich weiter
	for i in 32: for q: int in [i, i + 33, i + 1, i + 1, i + 33, i + 34]: st.add_index(q)
	var x := MeshInstance3D.new(); x.name = "Rundbild"; x.mesh = st.commit(); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.material_override = shader_material("rundbild", {"rausch": load(T + "rausch3d.res"), "hinten": load(T + name + "_hinten.webp"), "mitte": load(T + name + "_mitte.webp"), "vorn": load(T + name + "_vorn.webp"), "nebel": 1.0 if name == "rocko_band" else 0.0}); eltern.add_child(x); return x
# ---------------------------------------------------------------- Fahrt nach oben (Finale Schicht 10)
# Schicht n liegt zwischen y = -14 n und -14 (n - 1), genau wie im Spiel. Jedes Geschoss hat in der Mitte ein Loch (Radius RUECK_LOCH), durch das der Ring faehrt.
# Rueckgabe: Node3D "Rueckblick_n" bei (0, -14 n, 0). Jedes Bild rueckblick_bewegen(knoten, t) rufen, t = 0 (Ring kommt unten an) bis 1 (oben hinaus), dazu einmal rueckblick_licht(y des Rings)
const RUECK_LOCH := 6.6
const RUECK_SCHEIN := {1: ["#ffe2b8", 1.6], 2: ["#ffd0a0", 1.3], 3: ["#ffcf8a", 1.3], 4: ["#bff0ee", 1.2], 5: ["#ffb4dc", 1.3], 6: ["#ffd98a", 1.5], 7: ["#ffc070", 1.3], 8: ["#c8f08e", 0.9], 9: ["#efe4ff", 1.7]}
static func _geschoss(eltern: Node3D, hoehe: Callable, stoff: String, haut_unten := "wand") -> void:
	var profil := PackedFloat32Array([6.6, 6.75, 7.0, 7.4, 8.0, 8.7, 9.5, 10.3, 11.1, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 19.8]); var W := 96
	for seite in 2:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var pr: Array[Vector2] = []
		for r in profil: pr.append(Vector2(r, 1.0))
		for i in pr.size():
			for j in W + 1:
				var w := TAU * (j % W) / W; var r: float = pr[i].x + (0.35 * sin(w * 3.0 + 1.0) + 0.18 * sin(w * 7.0)) * smoothstep(9.5, 6.6, pr[i].x); var x := cos(w) * r; var y := sin(w) * r; var h: float = hoehe.call(x, y) - 0.75 * pow(1.0 - smoothstep(6.6, 7.6, pr[i].x), 2.0)
				if seite == 1: h = -0.45 - 0.75 * (1.0 - pow(1.0 - smoothstep(6.6, 8.2, pr[i].x), 2.0)) - 0.35 * sin(w * 5.0 + r * 0.7) * smoothstep(7.5, 10.0, r); h = minf(h, float(hoehe.call(x, y)) - 0.75) if i == 0 else h
				st.set_uv(Vector2(x, y)); st.add_vertex(Vector3(x, h, y))
		for i in pr.size() - 1:
			for j in W:
				var a := i * (W + 1) + j; var b := a + W + 1
				for q: int in ([a, b, a + 1, a + 1, b, b + 1] if seite == 0 else [a, a + 1, b, a + 1, b + 1, b]): st.add_index(q)
		st.generate_normals(); var m := MeshInstance3D.new(); m.name = "Boden" if seite == 0 else "Unterseite"; m.mesh = st.commit(); eltern.add_child(m)
		if seite == 1: m.material_override = material(haut_unten)
		else:
			var k := "rueck_" + stoff
			if not _mat.has(k): _mat[k] = material(stoff).duplicate(); (_mat[k] as ShaderMaterial).set_shader_parameter("hoehenfeld", false)
			m.material_override = _mat[k]
static func feld_bauen(eltern: Node, datei: String, name: String, stoff: String, tr: Array, fa := [], zu := []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = netz(datei, name); mm.instance_count = tr.size()
	for i in tr.size(): mm.set_instance_transform(i, tr[i]); mm.set_instance_color(i, fa[i] if i < fa.size() else Color.WHITE); mm.set_instance_custom_data(i, zu[i] if i < zu.size() else Color(0, 0, 0, fposmod(i * 0.618, 1.0)))
	var x := MultiMeshInstance3D.new(); x.name = name; x.multimesh = mm; x.material_override = material(stoff); eltern.add_child(x); return x
static func _wahrzeichen(eltern: Node3D, datei: String, name: String, ort: Vector3, dreh: float, gross: float, anim := "") -> Node3D:
	var k := Node3D.new(); k.name = name; k.position = ort; k.rotation.y = dreh; k.scale = Vector3.ONE * gross; eltern.add_child(k); var m: Node3D = load(M + datei + ".glb").instantiate(); k.add_child(m); einkleiden(m)
	var kn := m.find_child("Kollision", true, false); if kn is Node3D: (kn as Node3D).hide()
	var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false); if ap and ap.has_animation(anim): ap.get_animation(anim).loop_mode = Animation.LOOP_PINGPONG if anim in ["quietschen", "salutieren"] else Animation.LOOP_LINEAR; ap.play(anim)
	return k
static func _streu(z: RandomNumberGenerator, n: int, innen: float, aussen: float, klein: float, gross: float, hoehe: Callable, versatz := 0.3) -> Array:
	var l := []
	for i in n: var w := z.randf() * TAU; var r := sqrt(z.randf_range(innen * innen, aussen * aussen)); var g := z.randf_range(klein, gross); var o := Vector3(cos(w) * r, 0, sin(w) * r); o.y = float(hoehe.call(o.x, o.z)) + g * versatz; l.append(Transform3D(Basis.from_euler(Vector3(z.randf(), z.randf(), z.randf()) * TAU).scaled(Vector3.ONE * g), o))
	return l
static func rueckblick(eltern: Node, n: int) -> Node3D:
	var k := Node3D.new(); k.name = "Rueckblick_%d" % n; k.position.y = -14.0 * n; k.set_meta("schicht", n); eltern.add_child(k); var z := RandomNumberGenerator.new(); z.seed = 100 + n
	var wand_alt := [material("wand").get_shader_parameter("salzreif"), material("wand").get_shader_parameter("urfilz")]; wand_bauen(k, 14.0, 0.0, n, 30 + n); material("wand").set_shader_parameter("salzreif", wand_alt[0] if wand_alt[0] != null else 0.0); material("wand").set_shader_parameter("urfilz", wand_alt[1] if wand_alt[1] != null else 0.0)
	var h := func(x: float, y: float) -> float: var r := sqrt(x * x + y * y); return 0.3 + 0.25 * sin(x * 0.5 + n) * sin(y * 0.45) + 1.6 * smoothstep(14.0, 19.5, r)
	match n:
		9:
			_geschoss(k, h, "salz_boden"); var l := [[[], []], [[], []], [[], []], [[], []], [[], []]]
			for d in 27: # Drusen: 13 grosse am Boden, 14 aus der Wand, nach innen geneigt, damit sie ueber dem Loch glitzern
				var hoch := d >= 13; var w := (TAU * d / 13.0 if not hoch else TAU * (d - 13) / 14.0) + z.randf_range(-0.12, 0.12); var r := z.randf_range(8.2, 13.0); var o := Vector3(cos(w) * r, 0, sin(w) * r); o.y = h.call(o.x, o.z) - 0.3
				if hoch: o = Vector3(cos(w), 0, sin(w)); var yh := 3.0 + 7.5 * fposmod(d * 0.618, 1.0); o = o * (wandradius(Vector3(cos(w) * 18.0, k.position.y + yh, sin(w) * 18.0)) + 0.4) + Vector3(0, yh, 0)
				for i in 7: var g := z.randf_range(2.6, 4.6) * (1.6 if i == 0 else 0.75); var ri := (Vector3(z.randfn() * 0.35, 1.0, z.randfn() * 0.35) - Vector3(cos(w), 0, sin(w)) * (2.2 if hoch else 0.25)).normalized(); var x := ri.cross(Vector3(0.3, 0.1, 0.9)).normalized(); var f := (i + d) % 5; l[f][0].append(Transform3D(Basis(x, ri, x.cross(ri)) * Basis.from_scale(Vector3(g * 0.62, g, g * 0.62)), o + Vector3(z.randfn(), 0, z.randfn()) * 0.8)); l[f][1].append(salz_wert(0.0, 1.0, (d + i / 3) % 7, z.randf(), 3, 1))
			for f in 5: feld_bauen(k, "gestein_salz", "SalzMittel%d" % f, "salz", l[f][0], [], l[f][1])
			regenbogen_bauen(k, Vector3(0, 2.0, -11.5), 9.5); salz_lichter([[k.position + Vector3(0, 5, 0), 1.0, Color("#efe4ff")]])
		8:
			_geschoss(k, h, "schlot_boden"); var li: Array[Node3D] = []
			for i in 5:
				var w := TAU * i / 5.0 + 0.3; var o := Vector3(cos(w) * 11.6, 0, sin(w) * 11.6); o.y = float(h.call(o.x, o.z)) + 1.07 * SCHLOT_GROESSE - 0.25; var s := Node3D.new(); s.name = "Schlot_%d" % i; s.position = o; k.add_child(s); li.append(s)
				for q: String in ["Nah", "Mittel", "Fern"]: var x := feld_bauen(s, "gestein_schlot", "SchlotMittel%d" % i, "schlot_fern", [Transform3D(Basis().scaled(Vector3.ONE * SCHLOT_GROESSE), Vector3.ZERO)]); x.name = q; x.visible = q == "Mittel"
				var oe := Marker3D.new(); oe.name = "Oeffnung"; oe.position.y = 1.02 * SCHLOT_GROESSE; s.add_child(oe)
			saeulen_bauen(k, li, k.position.y + 14.0, 14.0); feld_bauen(k, "gestein_russ", "RussMittel0", "russ", _streu(z, 60, 7.6, 18.0, 0.3, 0.8, h))
		7:
			var sh := func(x: float, y: float) -> float: return stadt_hoehe(x, y) + 98.0
			_geschoss(k, sh, "milben_boden"); var l := {}; var laternen := []
			for q in stadtplan():
				var t: Transform3D = q[0]; if Vector2(t.origin.x, t.origin.z).length() < 9.0 or z.randf() < 0.25: continue
				if not l.has(q[1]): l[q[1]] = [[], []]
				laternen.append([licht_vor(t), 1.0]); t.origin.y += 98.0; l[q[1]][0].append(t); l[q[1]][1].append(Color(1, 0, 0, q[2]))
			for f in l: feld_bauen(k, "milbenhaus", "HausMittel%s" % str(f), "milbenhaus", l[f][0], [], l[f][1])
			stadt_licht(laternen); (_mat.rueck_milben_boden as ShaderMaterial).set_shader_parameter("sauber", _weiss())
			var hu := ["erbse", "nuss", "party", "zylinder"]
			for a in 4: # Volk am Rand und auf den Stufen, alle schauen zur Mitte
				var tr := []; var zu := []; 
				for i in 85: var w := z.randf() * TAU; var r: float = [z.randf_range(7.3, 9.6), z.randf_range(10.2, 10.9), z.randf_range(13.9, 14.6)][i % 3]; var o := Vector3(sin(w) * r, 0, cos(w) * r); o.y = sh.call(o.x, o.z); tr.append(Transform3D(Basis(Vector3.UP, atan2(-o.x, -o.z) + z.randf_range(-0.4, 0.4)).scaled(Vector3.ONE * z.randf_range(1.1, 1.5)), o)); zu.append(Color(3.0, z.randf_range(0.7, 1.0), z.randf(), z.randf()))
				feld_bauen(k, "milbe_fern", "Fern_" + hu[a], "milbe", tr, [], zu)
			var ko := _wahrzeichen(k, "koenigin", "Koenigin", Vector3(0, 1.4, -8.6), 0.0, 3.2, "nicken"); ko.position.y = float(sh.call(0.0, -8.6)) + 1.6
		6:
			_geschoss(k, h, "fundgrube_boden"); for i in 6: feld_bauen(k, "gestein_kleinkram", "KleinkramMittel%d" % i, "kleinkram", _streu(z, 46, 7.4, 18.5, 0.35, 0.95, h))
			for i in 4: feld_bauen(k, "gestein_geruempel", "GeruempelMittel%d" % i, "geruempel", _streu(z, 7, 9.0, 18.0, 0.9, 1.9, h))
			_wahrzeichen(k, "riesenmurmel", "Murmel", Vector3(-8.2, 4.1, -9.0), 0.4, 1.0); _wahrzeichen(k, "grossfund_ritter", "Ritter", Vector3(6.8, 2.3, -9.6), -0.55, 1.0, "salutieren")
		5:
			_geschoss(k, h, "kaugummi_boden", "kaugummi_decke"); 
			for i in 8:
				var tr := _streu(z, 22, 7.6, 18.2, 0.5, 1.6, h); var fa := []; for q in tr: fa.append(kaugummi_farbe(z))
				feld_bauen(k, "gestein_kugel" if i < 4 else "gestein_klumpen", ("KugelMittel%d" if i < 4 else "KlumpenMittel%d") % (i % 4), "kugel" if i < 4 else "klumpen", tr, fa)
			for i in 11: # Faeden quer durch den Schacht, aussen um den Ring herum
				var w := TAU * i / 11.0; var a := Vector3(cos(w) * 18.6, 2.0 + 9.0 * fposmod(i * 0.37, 1.0), sin(w) * 18.6); var w2 := w + 1.25 + 0.3 * sin(i * 2.0); var b := Vector3(cos(w2) * 18.6, 4.0 + 8.0 * fposmod(i * 0.61, 1.0), sin(w2) * 18.6); var x := MeshInstance3D.new(); x.name = "Faden_%d" % i; x.mesh = faden_netz(a, b, 0.42, 1.3, 0.24, i); x.material_override = material("kaugummi_faden"); k.add_child(x); x.set_instance_shader_parameter("farbe", kaugummi_farbe(z))
		4:
			_geschoss(k, func(x: float, y: float) -> float: var r := sqrt(x * x + y * y); return 0.2 + 0.7 * smoothstep(15.0, 19.0, r), "schlamm_see"); for i in 4: feld_bauen(k, "gestein_batzen", "BatzenMittel%d" % i, "batzen", _streu(z, 12, 13.0, 18.5, 0.6, 1.6, h))
			_wahrzeichen(k, "badeente", "Ente", Vector3(-6.0, 1.0, -10.5), 0.9, 0.85, "quietschen"); var b := _wahrzeichen(k, "boot", "Boot", Vector3(7.6, 0.75, -8.2), -0.6, 1.25, "paddeln"); _wahrzeichen(b, "schrubbi", "Schrubbi", Vector3(0, 0.45, 0.3), 0.0, 1.5, "freuen")
		3:
			_geschoss(k, h, "keks_boden"); for q: Array in [["gestein_keks", "Keks", "keks", 4, 34, 1.7], ["gestein_zwieback", "Zwieback", "zwieback", 4, 9, 1.5], ["gestein_chips", "Chips", "chips", 4, 12, 1.4]]: for i in int(q[3]): feld_bauen(k, q[0], "%sMittel%d" % [q[1], i], q[2], _streu(z, q[4], 7.4, 18.5, 0.4, q[5], h))
			var tor := Node3D.new(); tor.name = "Tor"; tor.position = Vector3(0, 9.2, -8.4); k.add_child(tor); feld_bauen(tor, "gestein_chips", "ChipsNah0", "chips", [Transform3D(Basis.from_scale(Vector3(6.6, 4.4, 5.4)), Vector3(0, 0, 5.6))]) # Angel an der Wand, im Ruhestand liegt er ueber dem Loch
		2:
			h = func(x: float, y: float) -> float: var r := sqrt(x * x + y * y); return 0.6 + 1.5 * smoothstep(7.0, 12.0, r) * (0.8 + 0.8 * sin(x * 0.42 + 1.0) * sin(y * 0.38)) + 2.0 * smoothstep(13.0, 19.0, r)
			_geschoss(k, h, "fussel_boden"); 
			for i in 5:
				var tr := _streu(z, 74, 7.2, 18.6, 0.9, 2.5, h, 0.22); var fa := []; var zu := []
				for q in tr: fa.append(fussel_farbe(z)); zu.append(Color(1, 1, 1, z.randf()))
				feld_bauen(k, "fussel", "FusselMittel%d" % i, "fussel", tr, fa, zu)
			_wahrzeichen(k, "grosser_knoten", "Knoten", Vector3(0, 0, 0), 0.0, 0.42)
		1:
			var tr := []; var fa := []; var zu := []
			for i in 420: # Halme wachsen aus der Wand schraeg nach innen und oben
				var w := z.randf() * TAU; var y := 1.0 + 13.0 * pow(z.randf(), 0.8); var r := wandradius(Vector3(cos(w) * 18.0, k.position.y + y, sin(w) * 18.0)) + 0.1; var g := z.randf_range(4.5, 8.5); var ri := (-Vector3(cos(w), 0, sin(w)) * z.randf_range(0.7, 1.1) + Vector3.UP * z.randf_range(0.5, 1.2) + Vector3(z.randfn(), 0, z.randfn()) * 0.18).normalized(); var q := Quaternion(Vector3.UP, ri)
				tr.append(Transform3D(Basis(q).scaled(Vector3.ONE * g), Vector3(cos(w) * r, y, sin(w) * r))); fa.append(Color(1, 1, 1, z.randf_range(0.9, 1.5))); zu.append(Color(z.randf_range(-0.3, 0.3), z.randf_range(-0.3, 0.3), z.randf(), 1.0))
			feld_bauen(k, "haar", "HaarFern", "halm_rueck", tr, fa, zu).name = "Halme"
	var s := OmniLight3D.new(); s.name = "Schein"; s.position = Vector3(0, 9.0, 0); s.light_color = Color(RUECK_SCHEIN[n][0]); s.light_energy = RUECK_SCHEIN[n][1]; s.omni_range = 24.0; s.omni_attenuation = 0.8; s.light_specular = 0.4; k.add_child(s)
	return k
static func _weiss() -> Texture2D: var i := Image.create(4, 4, false, Image.FORMAT_L8); i.fill(Color.WHITE); return ImageTexture.create_from_image(i)
# t = 0..1 Fahrt durch dieses Geschoss, zeit = laufende Sekunden
static func rueckblick_bewegen(k: Node3D, t: float, zeit: float) -> void:
	match int(k.get_meta("schicht")):
		8: saeulen_setzen(k.get_node("Saeulen"), smoothstep(0.0, 0.25, t), range(5).map(func(i): return clampf(sin(zeit * 1.9 - i * 0.5) * 0.5 + 0.75, 0.0, 1.0)))
		6: (k.get_node("Murmel") as Node3D).basis = Basis(Vector3(0.3, 1.0, 0.1).normalized(), zeit * 0.5)
		4: for n in ["Ente", "Boot"]: var x: Node3D = k.get_node(n); x.rotation.x = 0.05 * sin(zeit * 1.1 + x.position.x); x.rotation.z = 0.06 * sin(zeit * 0.9 + 1.0)
		3: var o := smoothstep(0.10, 0.62, t); (k.get_node("Tor") as Node3D).rotation.x = -1.75 * o + 0.10 * sin(o * PI * 5.0) * (1.0 - o) # schwingt nach oben auf, noch bevor der Ring da ist
		2: var x: Node3D = k.get_node("Knoten"); var w := -2.6 + 2.2 * t; x.position = Vector3(cos(w) * 10.6, 3.9, sin(w) * 10.6); x.basis = Basis(Vector3(cos(w), 0, sin(w)), -w * 10.6 / 2.0) * Basis.from_scale(Vector3.ONE * 0.42)
		1: material("halm_rueck").set_shader_parameter("beiseite", smoothstep(0.0, 0.5, t))
# Licht und Wandfarbe folgen dem Ring stufenlos von Schicht zu Schicht. y = Hoehe des Rings
static func rueckblick_licht(y: float) -> void:
	var f := clampf(-y / 14.0 + 0.5, 1.0, 10.0); var a := int(floorf(f)); var b := mini(a + 1, 10); var m := smoothstep(0.25, 0.75, f - a); var p: Dictionary = TIEFEN[a]; var q: Dictionary = TIEFEN[b]
	_tiefe.merge({"nabel_boden": -14.0 * clampf(ceilf(-y / 14.0), 1.0, 10.0), "nabel_glut": (_v3(p.glut) * float(p.glut_kraft)).lerp(_v3(q.glut) * float(q.glut_kraft), m), "nabel_rest": lerpf(p.rest, q.rest, m) + 0.10, "nabel_ton": _v3(p.get("ton", "#ffffff")).lerp(_v3(q.get("ton", "#ffffff")), m), "nabel_wand": (p.get("wand", Vector3.ONE) as Vector3).lerp(q.get("wand", Vector3.ONE), m)}, true)
	for x in _mat.values(): if x is ShaderMaterial: for g in _tiefe: x.set_shader_parameter(g, _tiefe[g])
	material("wand").set_shader_parameter("salzreif", (1.0 - m if a == 9 else 0.0) + (m if b == 9 else 0.0)); material("wand").set_shader_parameter("urfilz", m if a == 9 else 1.0 if a >= 10 else 0.0)

# Kirchenfenster: hoechstens 30 wandernde Farbflecken auf Boden und Wand. Staerke ueber material("lichtfleck") "kraft"
static func lichtflecken_bauen(eltern: Node, anzahl := 26, saat := 4) -> MultiMeshInstance3D:
	var z := RandomNumberGenerator.new(); z.seed = saat; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = BoxMesh.new(); mm.instance_count = anzahl
	for i in anzahl:
		var w := z.randf() * TAU; var fa := Color(SALZ_TOENE[i % 6]); var g := z.randf_range(2.4, 5.0); var o: Vector3; var bs: Basis; fa.s = minf(1.0, fa.s * 1.7)
		if i % 5 < 3: var r := sqrt(z.randf()) * 14.0; o = Vector3(cos(w) * r, 0, sin(w) * r); o.y = salz_hoehe(o.x, o.z); bs = Basis(Vector3.UP, z.randf() * TAU) * Basis.from_scale(Vector3(g * z.randf_range(1.0, 1.7), 2.4, g))
		else: o = Vector3(cos(w) * 18.6, TIEFEN[9].boden + z.randf_range(5.0, 17.0), sin(w) * 18.6); var y := -Vector3(cos(w), -0.25, sin(w)).normalized(); var x := y.cross(Vector3.UP).normalized(); bs = Basis(x, y, x.cross(y)) * Basis.from_scale(Vector3(g, 4.5, g * z.randf_range(1.4, 2.4)))
		mm.set_instance_transform(i, Transform3D(bs, o)); mm.set_instance_color(i, fa); mm.set_instance_custom_data(i, Color(z.randf_range(0.5, 1.0), z.randf_range(0.8, 2.4), z.randf(), 0))
	var x := MultiMeshInstance3D.new(); x.name = "Lichtflecken"; x.multimesh = mm; x.material_override = material("lichtfleck"); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.custom_aabb = AABB(Vector3(-25, TIEFEN[9].boden - 4.0, -25), Vector3(50, 34, 50)); eltern.add_child(x); return x
# Tagsueber werfen die Kristalle der Sternwarte bunte Flecken ueber das Lager. boden(x, z) liefert die Hoehe der Haut
static func lager_regenbogen(eltern: Node, mitte: Vector2, boden: Callable, anzahl := 16, saat := 11) -> MultiMeshInstance3D:
	var z := RandomNumberGenerator.new(); z.seed = saat; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = BoxMesh.new(); mm.instance_count = anzahl
	for i in anzahl:
		var w := z.randf_range(0.62, 1.42) * PI; var r := 2.8 + z.randf() * (6.0 if i % 3 else 18.0); var p := mitte + Vector2(cos(w), sin(w)) * r; var g := z.randf_range(0.6, 1.3) * (1.0 + r * 0.05); var fa := Color(SALZ_TOENE[i % 6]); fa.s = minf(1.0, fa.s * 1.9)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, z.randf() * TAU) * Basis.from_scale(Vector3(g, 5.0, g * z.randf_range(1.6, 3.0))), Vector3(p.x, float(boden.call(p.x, p.y)) + 0.8, p.y))); mm.set_instance_color(i, fa); mm.set_instance_custom_data(i, Color(z.randf_range(0.5, 1.0), z.randf_range(0.3, 0.9), z.randf(), 0))
	var x := MultiMeshInstance3D.new(); x.name = "Regenbogenflecken"; x.multimesh = mm; var m: ShaderMaterial = material("lichtfleck").duplicate(); m.set_shader_parameter("kraft", 0.6); m.set_shader_parameter("spektrum", 1.0); x.material_override = m; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.custom_aabb = AABB(Vector3(mitte.x - 26, -25, mitte.y - 26), Vector3(52, 50, 52)); eltern.add_child(x); return x
# Blick durchs Fernrohr der Sternwarte als Vollbild. Werte am Material: blick, zoom, scharf, auf, uhrzeit (Stunden)
static func fernrohr_bauen(eltern: Node, uhrzeit := 10.15) -> ColorRect:
	var c := ColorRect.new(); c.name = "Fernrohrblick"; c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://assets/shader/fernrohr.gdshader"); m.set_shader_parameter("bild", load(T + "fernrohr.webp")); m.set_shader_parameter("uhrzeit", uhrzeit); c.material = m; eltern.add_child(c)
	c.resized.connect(func() -> void: m.set_shader_parameter("seite", c.size.x / maxf(1.0, c.size.y))); return c
# Regenbogen quer durch den Raum, Fuesse auf dem Boden. Werte am Material: kraft, flaeche (Lichtvorhang darunter), schneide (weisse Glut am Boden)
static func regenbogen_bauen(eltern: Node, ort: Vector3, radius: float) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(2, 1) * radius; q.center_offset = Vector3(0, radius * 0.5, 0); var x := MeshInstance3D.new(); x.name = "Regenbogen"; x.mesh = q; x.material_override = material("regenbogen").duplicate(); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.position = ort; eltern.add_child(x); return x

# Lichtkegel von oben und warme Laternen an der Wand. Gibt {"strahl", "kegel", "laternen"} zurück, damit das Spiel sie mit dem Atmen bewegen kann
static func nabel_licht(eltern: Node, schicht: int) -> Dictionary:
	var e: Dictionary = tiefe_von(schicht); var b: float = e.boden
	var s := SpotLight3D.new(); s.position = Vector3(5, 6, 9); s.light_color = Color(e.get("strahl", "#ffe8c8")); s.light_energy = 11.0 if schicht < 3 else (7.0 if schicht < 4 else 8.5); s.spot_range = 24.0 - b * 1.4; s.spot_angle = 17.0; s.spot_angle_attenuation = 0.7; s.spot_attenuation = 0.35; s.shadow_enabled = true; s.shadow_blur = 1.4; s.shadow_bias = 0.15; s.shadow_normal_bias = 4.0; s.light_specular = 0.6; eltern.add_child(s); s.look_at(Vector3(-2.5, b, -4))
	var k := MeshInstance3D.new(); var c := CylinderMesh.new(); var weg := s.position.distance_to(Vector3(-2.5, b, -4)); c.height = weg; c.top_radius = 2.2; c.bottom_radius = weg * 0.24; c.radial_segments = 40; c.rings = 6; c.cap_top = false; c.cap_bottom = false; k.mesh = c; k.material_override = material("lichtstrahl"); material("lichtstrahl").set_shader_parameter("farbe", s.light_color); material("lichtstrahl").set_shader_parameter("kraft", 0.16 if schicht < 4 else 0.13); k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if schicht == 5: # unter der Kaugummidecke: Licht faellt durch das Abflussloch (Radius 2,2 m)
		s.position = Vector3(0.5, -55.0, 0.8); s.spot_range = 24.0; s.spot_angle = 31.0; s.light_energy = 12.0; s.look_at(Vector3(-1.5, b, -2.5)); weg = 15.0; c.height = weg; c.top_radius = 2.0; c.bottom_radius = 5.6; material("lichtstrahl").set_shader_parameter("kraft", 0.16)
	if schicht == 8: # durch die Luke der Milbenstadt
		s.position = Vector3(0.6, -96.0, 1.2); s.spot_range = 26.0; s.spot_angle = 34.0; s.light_energy = 9.0; s.look_at(Vector3(-1.5, b, -2.5)); weg = 16.0; c.height = weg; c.top_radius = 2.6; c.bottom_radius = 6.4; material("lichtstrahl").set_shader_parameter("kraft", 0.12)
	if schicht == 9: # vom Nabelhimmel durch den Schlot: ein breiter, heller Strahl mitten in die Kathedrale
		s.position = Vector3(1.6, -97.0, 3.2); s.spot_range = 40.0; s.spot_angle = 30.0; s.light_energy = 9.0; s.look_at(Vector3(-2.5, b, -4)); weg = 30.0; c.height = weg; c.top_radius = 2.4; c.bottom_radius = 6.2; material("lichtstrahl").set_shader_parameter("kraft", 0.11)
	s.add_child(k); k.rotation.x = PI / 2; k.position.z = -weg / 2; var la := []
	for i in 5:
		var w := TAU * i / 5.0 + 0.5; var o := OmniLight3D.new(); o.position = Vector3(cos(w) * 14.5, b + 6.5 + 2.0 * (i % 2), sin(w) * 14.5); o.light_color = Color(e.get("laterne", "#ffc48a")); o.light_energy = 1.7 if schicht < 4 else 0.9; o.omni_range = 15.0; o.omni_attenuation = 1.1; o.light_specular = 0.4; eltern.add_child(o); la.append(o)
	if schicht == 8: # das Leuchten kommt aus den Schloten
		for i in 5:
			la[i].light_energy = 1.25; la[i].light_color = Color("#ffd6b2"); la[i].position *= Vector3(1.08, 1, 1.08)
			var o := OmniLight3D.new(); o.position = Vector3(SCHLOTE[i][0], b + 8.0, SCHLOTE[i][1]); o.light_color = Color(e.laterne); o.light_energy = 1.6; o.omni_range = 11.0; o.omni_attenuation = 1.3; o.light_specular = 0.25; eltern.add_child(o); la.append(o)
	return {"strahl": s, "kegel": k, "laternen": la}

# Nabelwand von y_oben bis y_unten aus stapelbaren Ringen, samt klebenden Resten. schicht bestimmt, was in den Falten hängt
static func wand_bauen(eltern: Node, y_oben: float, y_unten: float, schicht: int, saat := 1) -> Node3D:
	var w := Node3D.new(); w.name = "Wand"; eltern.add_child(w); var z := RandomNumberGenerator.new(); z.seed = saat; var d := FileAccess.get_file_as_bytes(M + "wand.bin").to_float32_array(); var y := y_oben; var teile := {}
	while y > y_unten + 0.1:
		var r := MeshInstance3D.new(); r.mesh = netz("wand", "Wand"); r.material_override = material("wand"); r.position.y = y - 14.0; r.rotation.y = 0.0; w.add_child(r)
		var hw := MeshInstance3D.new(); var zy := CylinderMesh.new(); zy.top_radius = 19.5; zy.bottom_radius = 19.5; zy.height = 14.0; zy.cap_top = false; zy.cap_bottom = false; zy.radial_segments = 48; zy.flip_faces = true; hw.mesh = zy; hw.material_override = material("wand"); hw.position.y = y - 7.0; w.add_child(hw) # Rueckwand, damit an den Nahtstellen nie der Himmel durchscheint
		for i in range(0, d.size(), 8):
			var p := Vector3(d[i], d[i + 1] + y - 14.0, d[i + 2]); var n := Vector3(d[i + 3], d[i + 4], d[i + 5]); var sims := d[i + 6] > 0.5; var x := z.randf(); var haufen := sin(atan2(p.z, p.x) * 5.0 + y * 0.7) + sin(atan2(p.z, p.x) * 11.0 + p.y * 1.3 + 2.0) * 0.8 + sin(atan2(p.z, p.x) * 23.0 - p.y) * 0.4; if x > smoothstep(0.1, 1.5, haufen) * (0.62 if sims else 0.8): continue
			var art := "fussel%d" % z.randi_range(0, 4); var g := (0.2 + 1.35 * pow(z.randf(), 2.6)) * (1.0 if sims else 0.7) * smoothstep(-0.4, 1.6, haufen); var f := fussel_farbe(z); var cu := Color(1, 1, 1, z.randf())
			if schicht == 9: continue
			if schicht >= 11:
				if z.randf() < 0.5: continue
				art = "kristall" + str(z.randi_range(0, 3)); g *= 0.5; f = ([Color("#ff4fa0"), Color("#1fb5bd"), Color("#ffc93c"), Color("#3a2f4a")] if schicht != 13 else [Color("#8a3a26"), Color("#b5583a"), Color("#5a2a24"), Color("#d08a68")])[z.randi_range(0, 3)].srgb_to_linear(); cu = Color(0, 0, 0, z.randf())
			elif schicht >= 6:
				if z.randf() < 0.35 or n.y < 0.8: continue
				art = "kleinkram" + str(z.randi_range(0, 5)); g *= 0.62; f = Color.WHITE; cu = Color(0, 0, 0, z.randf())
			elif schicht >= 5 and z.randf() < 0.8: art = "kugel" + str(z.randi_range(1, 3)); g *= 0.8; f = kaugummi_farbe(z); cu = Color(0, 0, 0, z.randf())
			elif schicht >= 3 and schicht < 5 and z.randf() < 0.72: art = ["keks", "keks", "zwieback", "chips", "kristall"][z.randi_range(0, 4)] + str(z.randi_range(0, 3)); g *= 0.75; f = Color.WHITE; cu = Color(0, 0, 0, z.randf())
			elif not sims: g *= 1.1
			if not teile.has(art): teile[art] = []
			teile[art].append([Transform3D(Basis.from_euler(Vector3(z.randf(), z.randf(), z.randf()) * TAU).scaled(Vector3.ONE * g), p + n * g * 0.18), f, cu])
		_wandnaht(w, y); y -= 14.0
	for art in teile:
		var fu: bool = art.begins_with("fussel"); var na: String = art.left(-1); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = netz("fussel", "FusselMittel" + art.right(1)) if fu else netz("gestein_" + na, na.capitalize() + "Mittel" + art.right(1)); mm.instance_count = teile[art].size()
		for i in teile[art].size(): mm.set_instance_transform(i, teile[art][i][0]); mm.set_instance_color(i, teile[art][i][1]); mm.set_instance_custom_data(i, teile[art][i][2])
		var x := MultiMeshInstance3D.new(); x.multimesh = mm; x.material_override = material("fussel" if fu else na + "_fern"); x.set_meta("teile", teile[art]); x.set_meta("art", na); w.add_child(x) # die Angaben braucht Wandkram: alles davon ist einsaugbar
	material("wand").set_shader_parameter("salzreif", 1.0 if schicht == 9 else 0.0); material("wand").set_shader_parameter("urfilz", 1.0 if schicht == 10 else 0.0)
	if schicht == 9: salzdrusen(w, d, y_oben, y_unten, z); return w
	if schicht == 12: moorwand(w, d, y_oben, y_unten, z); return w
	if schicht >= 6: wandketten(w, d, y_oben, y_unten, z); return w
	for i in 26:
		var f := MeshInstance3D.new(); f.mesh = netz("wand", "Faden%d" % (i % 3)); var a := z.randf() * TAU; f.position = Vector3(cos(a) * 18.4, z.randf_range(y_unten + 5.0, y_oben - 1.0), sin(a) * 18.4); f.rotation.y = -a - PI / 2 + z.randf_range(-0.3, 0.3); f.material_override = stoff(["StoffRot", "StoffCreme", "StoffPetrol"][z.randi_range(0, 2)]); w.add_child(f)
	return w

# Schicht 9: Kristalle wachsen aus der Haut, in Drusen zu fuenf bis neun, unten gross und oben klein
static func salzdrusen(w: Node3D, d: PackedFloat32Array, y_oben: float, y_unten: float, z: RandomNumberGenerator) -> void:
	var tr := {}; var n := 0; var v := 0; var ringe := maxi(1, int(ceil((y_oben - y_unten) / 14.0)))
	while n < 60 * ringe and v < 4000:
		v += 1; var i := z.randi_range(0, d.size() / 8 - 1) * 8; var o := Vector3(d[i], d[i + 1] + y_oben - 14.0 * (1 + z.randi_range(0, ringe - 1)), d[i + 2]); var nr := Vector3(d[i + 3], d[i + 4], d[i + 5]); var h := o.y - y_unten
		if h < 0.4 or h > 7.5 or nr.y < -0.1 or z.randf() < smoothstep(1.5, 7.5, h) * 0.9: continue
		n += 1; var fa := posmod(int(floorf(atan2(o.z, o.x) / TAU * 7.0 + z.randf_range(-0.6, 0.6))), 7); var gr := lerpf(2.3, 0.7, smoothstep(1.0, 8.0, h)) * z.randf_range(0.6, 1.3); var fest := o.y >= TIEFEN[9].boden + 4.0; gr *= 0.7 if fest else 1.0 # die unteren sind einsaugbar, die oberen fest: klein, blass und tief in der Haut
		for k in z.randi_range(6, 11):
			var ri := (nr + Vector3(z.randfn(), z.randfn() + 0.5, z.randfn()) * (0.10 + 0.22 * minf(k, 3) / 3.0)).normalized(); var g := gr * z.randf_range(0.35, 1.0) * (1.0 if k else 1.3); var x := ri.cross(Vector3(0.3, 0.8, 0.5)).normalized(); var f: int = [3, 3, 0, 4][z.randi_range(0, 3)]; var br: float = g * [0.9, 1.0, 1.0, 1.5, 0.6][f]
			if fest: f = 3 if f != 0 else 0; br = g * 0.9
			var fach: int = f + (0 if fest else 10); if not tr.has(fach): tr[fach] = []
			tr[fach].append([Transform3D(Basis(x, ri, x.cross(ri)) * Basis(Vector3.UP, z.randf() * TAU) * Basis.from_scale(Vector3(br, g, br)), o - nr * (0.62 if fest else 0.50) * gr + (Vector3(z.randfn(), z.randfn() * 0.5, z.randfn()) * 0.13 * gr).slide(nr)), salz_wert(0, 0, 7 if fest else fa, z.randf())])
	for f in tr:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = netz("gestein_salz", "SalzFern%d" % (f % 10)); mm.instance_count = tr[f].size()
		for i in tr[f].size(): mm.set_instance_transform(i, tr[f][i][0]); mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, tr[f][i][1])
		var x := MultiMeshInstance3D.new(); x.name = "Drusen%d" % f; x.multimesh = mm; x.material_override = material("salz_fern"); w.add_child(x)
		if f >= 10: x.set_meta("teile", tr[f].map(func(t: Array) -> Array: return [t[0], Color(SALZ_TOENE[posmod(int(t[1].b), 7)]), t[1]])); x.set_meta("art", "salz")

# Haengen gebliebene Ketten ab Schicht 6: Girlanden von Falte zu Falte und einzelne Enden, an denen noch etwas baumelt
static func wandketten(w: Node3D, d: PackedFloat32Array, y_oben: float, y_unten: float, z: RandomNumberGenerator) -> void:
	var n := 0; var v := 0
	while n < 20 and v < 400:
		v += 1; var y := y_oben - 14.0 * z.randi_range(0, maxi(0, int(ceil((y_oben - y_unten) / 14.0)) - 1)); var i := z.randi_range(0, d.size() / 8 - 1) * 8; var a := Vector3(d[i], d[i + 1] + y - 14.0, d[i + 2])
		if a.y < y_unten + 7.0 or a.y > y_oben - 1.0 or d[i + 6] > 0.5: continue
		if n % 3 == 0: kette_bauen(w, a, a + Vector3(0, -z.randf_range(1.8, 4.2), 0) - Vector3(a.x, 0, a.z).normalized() * 0.5, 0.0, 0.42, true); n += 1; continue
		for t in 60:
			var j := z.randi_range(0, d.size() / 8 - 1) * 8; var b := Vector3(d[j], d[j + 1] + y - 14.0, d[j + 2]); var l := a.distance_to(b)
			if l > 4.5 and l < 10.0 and absf(a.y - b.y) < 2.2 and d[j + 6] < 0.5: kette_bauen(w, a, b, l * 0.22, 0.46); n += 1; break
# Schicht 12: acht alte Buehnenhaken in den Hautfalten (Knoten Haken_0..7 mit Marker Oese, dort haengt die Discokugel) und Lamettagirlanden von Haken zu Haken, ein paar sind halb heruntergefallen
static func moorwand(w: Node3D, d: PackedFloat32Array, y_oben: float, y_unten: float, z: RandomNumberGenerator) -> void:
	var orte: Array[Vector3] = []
	for k in 8:
		var wi := TAU * (k + 0.5) / 8.0 + z.randf_range(-0.12, 0.12); var y := lerpf(y_unten + 7.5, y_unten + 10.5, z.randf()); var best := Vector3.ZERO; var bn := Vector3.ZERO; var mass := 1e9
		for i in range(0, d.size(), 8): # der Punkt der Wand, der am naechsten liegt und nicht auf einem Sims
			var p := Vector3(d[i], d[i + 1] + y_oben - 14.0, d[i + 2]); while p.y > y + 7.0: p.y -= 14.0
			if d[i + 6] > 0.5: continue
			var m := absf(angle_difference(atan2(p.z, p.x), wi)) * 19.0 + absf(p.y - y) * 0.7; if m < mass: mass = m; best = p; bn = Vector3(d[i + 3], d[i + 4], d[i + 5])
		var h: Node3D = (load(M + "buehnenhaken.glb") as PackedScene).instantiate(); h.name = "Haken_%d" % k; w.add_child(h); einkleiden(h); var ri := Vector3(-best.x, 0, -best.z).normalized(); h.transform = Transform3D(Basis(Vector3.UP.cross(ri), Vector3.UP, ri).rotated(ri, z.randf_range(-0.12, 0.12)), best - ri * 0.10); orte.append(best + ri * 1.30 + Vector3(0, -0.75, 0))
	for k in 8:
		var a := orte[k]; var b := orte[(k + 1) % 8]; if k in [2, 6]: b = a + Vector3(z.randf_range(-0.5, 0.5), -5.5, z.randf_range(-0.5, 0.5)) - Vector3(a.x, 0, a.z).normalized() * 0.8 # diese beiden haengen lose herunter
		girlande_bauen(w, a, b, 0.0 if k in [2, 6] else 1.6 + z.randf(), k)
# Boden der Schicht 12. karte: r = trocken (0 nass, 1 Tanzboden), farben: rgb + a = Leuchten je Platte, beide decken -halb..halb. hoehen: Hoehenfeld wie bei den anderen Boeden (R = Meter ueber y) oder null
static func moor_bauen(eltern: Node, y: float, karte: Texture2D, farben: Texture2D = null, hoehen: Texture2D = null, halb := 20.0) -> MeshInstance3D:
	var s := MeshInstance3D.new(); s.name = "Moor"; var p := PlaneMesh.new(); p.size = Vector2(2.0 * halb, 2.0 * halb); p.subdivide_width = 175; p.subdivide_depth = 175; s.mesh = p; s.position.y = y; s.custom_aabb = AABB(Vector3(-halb, -6, -halb), Vector3(2.0 * halb, 12, 2.0 * halb)); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m: ShaderMaterial = material("moor_boden"); m.set_shader_parameter("karte", karte); m.set_shader_parameter("karte_halb", halb); m.set_shader_parameter("hoehenfeld", hoehen != null)
	if farben: m.set_shader_parameter("farben", farben)
	if hoehen: m.set_shader_parameter("hoehen", hoehen); m.set_shader_parameter("halb", halb); m.set_shader_parameter("schritt", 2.0 * halb / (hoehen.get_width() - 1))
	s.material_override = m; eltern.add_child(s); return s

const BOX_TOENE := [["#d8264f", "#f0e2c8"], ["#138a94", "#f3c33c"], ["#f1b32e", "#5a2a7a"], ["#ece3d2", "#e0407a"], ["#6a3fc0", "#8fe0d0"], ["#2f3f8f", "#f07a9a"]] # Schicht 14: Gehaeuse und Zweitfarbe je Box
const LAUT_ORTE := [0.7172, 0.7619, 0.8078, 0.8721, 0.9137, 0.9714, 0.0221, 0.0664, 0.1385, 0.1851, 0.2346, 0.2811] # Mitte der zwoelf Buchstaben von FÜR IMMER LAUT als u, dazu v = LAUT_V
const LAUT_V := 0.36
static var _ring_lampe: OmniLight3D
# Schicht 13: der Ring. Rueckgabe = Knoten in der Ringmitte (gehoert nach (0, -50, 0)), zum Riesenrad um z drehen. Karte sauber: ring_karte_setzen(Bild 512 x 128, u = Winkel um den Ring ab Scheitel im Uhrzeigersinn, v = Winkel um das Rohr, 0 aussen, 0.5 innen)
static func ring_bauen(eltern: Node, ort := Vector3(0, -50, 0)) -> Node3D:
	var k: Node3D = load(M + "piercingring.glb").instantiate(); k.name = "Piercingring"; k.position = ort; for n in netze(k): (n as MeshInstance3D).material_override = material("ringmetall"); (n as MeshInstance3D).layers = 1024 # eigene Ebene, damit das Ringlicht den Ring selbst nicht ausbleicht
	var l := OmniLight3D.new(); l.name = "Ringlicht"; l.light_color = Color("#eef0ff"); l.light_energy = 0.0; l.omni_range = 27.0; l.omni_attenuation = 0.55; l.light_specular = 0.25; l.shadow_enabled = false; l.light_cull_mask = 0xFFFFF & ~1024; l.visible = false; k.add_child(l); _ring_lampe = l
	eltern.add_child(k); return k
# Helle Boegen, die der blanke Ring an Wand und Boden wirft. Staerke kommt aus ring_silber(), Schaukeln mit ring_schwung(Meter)
static func ring_schein_bauen(eltern: Node, anzahl := 18, saat := 13) -> MultiMeshInstance3D:
	var z := RandomNumberGenerator.new(); z.seed = saat; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = BoxMesh.new(); mm.instance_count = anzahl
	for i in anzahl:
		var w := (i + z.randf_range(-0.3, 0.3)) * 2.39996; var g := z.randf_range(4.5, 8.5); var o: Vector3; var bs: Basis
		if i % 6 == 5: var r := z.randf_range(4.0, 13.0); o = Vector3(cos(w) * r, TIEFEN[13].boden, sin(w) * r); bs = Basis(Vector3.UP, z.randf() * TAU) * Basis.from_scale(Vector3(g, 1.6, g))
		else: o = Vector3(cos(w) * 18.4, TIEFEN[13].boden + 3.0 + 15.0 * fposmod(i * 0.618, 1.0), sin(w) * 18.4); var y := -Vector3(cos(w), 0.0, sin(w)); var x := y.cross(Vector3.UP).normalized().rotated(y, z.randf_range(-0.7, 0.7) + (PI if i % 3 == 0 else 0.0)); bs = Basis(x, y, x.cross(y)) * Basis.from_scale(Vector3(g * 1.3, 6.0, g))
		mm.set_instance_transform(i, Transform3D(bs, o)); mm.set_instance_color(i, Color("#fff2e6").lerp(Color("#cfe0ff"), z.randf())); mm.set_instance_custom_data(i, Color(z.randf_range(0.5, 1.0), z.randf_range(0.6, 1.6), z.randf(), 0))
	var k := MultiMeshInstance3D.new(); k.name = "Ringschein"; k.multimesh = mm; k.material_override = material("ringschein"); k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; k.custom_aabb = AABB(Vector3(-25, TIEFEN[13].boden - 4.0, -25), Vector3(50, 32, 50)); eltern.add_child(k); return k
static func ring_schwung(meter: float) -> void: material("ringschein").set_shader_parameter("schwung", meter)
static func ring_karte_setzen(karte: Texture2D) -> void: material("ringmetall").set_shader_parameter("karte", karte)
# Ort und Aufrichtung auf der Ringoberflaeche in Ringkoordinaten (u, v je 0..1): Transform mit y = weg vom Metall, x = laengs. So liegen auch die Rostplatten
static func ring_lage(u: float, v: float, hoch := 0.0) -> Transform3D:
	var s := u * TAU; var f := v * TAU; var aus := Vector3(sin(s), cos(s), 0); var y := aus * cos(f) + Vector3(0, 0, sin(f)); var x := Vector3(cos(s), -sin(s), 0); return Transform3D(Basis(x, y, x.cross(y)), aus * 12.0 + y * (2.0 + hoch))
# Klangfiguren am Ring: [Vector4(u, v, Form 0..7, Staerke 0..1)], hoechstens 8. Am Boden: [Vector4(x, z, Form, Staerke)], hoechstens 6
static func ring_muster(liste: PackedVector4Array) -> void: var m: ShaderMaterial = material("ringmetall"); var q := liste.duplicate(); q.resize(8); m.set_shader_parameter("muster", q); m.set_shader_parameter("muster_zahl", mini(liste.size(), 8))
static func boden_figuren(liste: PackedVector4Array) -> void: var m: ShaderMaterial = material("rost_boden"); var q := liste.duplicate(); q.resize(6); m.set_shader_parameter("figur", q); m.set_shader_parameter("figuren", mini(liste.size(), 6))
# 0 = alles voller Rost, dunkel und rot. 1 = Ring blank: er ist die Lampe der Schicht, alles wird heller und kuehler
static func ring_silber(wert: float) -> void:
	var w := clampf(wert, 0.0, 1.0); var e: Dictionary = tiefe_von(13); _tiefe.merge({"nabel_glut": (_v3(e.glut) * float(e.glut_kraft)).lerp(_v3("#b9c8e6") * 0.62, w), "nabel_rest": lerpf(e.rest, 0.72, w), "nabel_ton": _v3(e.ton).lerp(_v3("#e8e2f2"), w), "nabel_wandton": (e.wandton as Vector3).lerp(Vector3(1.02, 0.80, 0.86), w), "wandrest": (e.wandrest as Vector3).lerp(Vector3(0.085, 0.070, 0.095), w)}, true)
	for m in _mat.values(): if m is ShaderMaterial: for q in ["nabel_glut", "nabel_rest", "nabel_ton", "nabel_wandton", "wandrest"]: m.set_shader_parameter(q, _tiefe[q])
	if is_instance_valid(_ring_lampe): _ring_lampe.light_energy = 3.4 * w * w; _ring_lampe.visible = w > 0.02
	material("ringmetall").set_shader_parameter("strahlen", w); material("rost_boden").set_shader_parameter("silber", w); material("ringschein").set_shader_parameter("kraft", 0.75 * smoothstep(0.0, 1.0, w))

# Durchbruch in Schicht 12: 0 = wie immer, 1 = die Scheinwerfer sind an. Waende, Moor, Klumpen und Bogen werden zusammen heller
static func moor_hell(wert: float) -> void:
	var w := clampf(wert, 0.0, 1.0); var e: Dictionary = tiefe_von(12); var g: Color = Color(e.glut).srgb_to_linear(); _tiefe.merge({"nabel_glut": Vector3(g.r, g.g, g.b) * lerpf(e.glut_kraft, e.glut_kraft * 2.6, w), "nabel_rest": lerpf(e.rest, 1.0, w)}, true)
	for m in _mat.values(): if m is ShaderMaterial: m.set_shader_parameter("nabel_glut", _tiefe.nabel_glut); m.set_shader_parameter("nabel_rest", _tiefe.nabel_rest)
	for n in ["moor_boden", "glitzerklumpen", "glitzerklumpen_fern", "rostbogen", "paillette"]: if _mat.has(n): (_mat[n] as ShaderMaterial).set_shader_parameter("hell", w)

# Glitzerwolke: Bombe (radius 8, wuchs von 0 auf 1, dicht am Ende auf 0), Glitzerregen (flach und breit, regen 1) und Niesnebel. Werte ueber set_instance_shader_parameter("dicht" | "wuchs" | "regen")
static func glitzerwolke_bauen(eltern: Node, ort: Vector3, masse: Vector3, dicht := 1.0, wuchs := 1.0, regen := 0.0) -> MeshInstance3D:
	var o := MeshInstance3D.new(); o.name = "Glitzerwolke"; var k := SphereMesh.new(); k.radius = 1.0; k.height = 2.0; k.radial_segments = 24; k.rings = 12; o.mesh = k; o.material_override = material("glitzerwolke"); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; eltern.add_child(o); o.position = ort; o.scale = masse
	o.set_instance_shader_parameter("dicht", dicht); o.set_instance_shader_parameter("wuchs", wuchs); o.set_instance_shader_parameter("regen", regen); return o

# Lichtstrahlen der Discokugel, die in jeder Glitzerwolke sichtbar werden: ziele = [Vector4(x, y, z, Staerke 0..1)], hoechstens 24
static func glitzerstrahlen(kugel: Vector3, ziele: PackedVector4Array) -> void:
	var m: ShaderMaterial = material("glitzerwolke"); var q := ziele.duplicate(); q.resize(24); m.set_shader_parameter("kugel", kugel); m.set_shader_parameter("strahl", q); m.set_shader_parameter("strahlen", mini(ziele.size(), 24))

# Lamettagirlande von a nach b (Lage im Elternknoten), durchhang in m
static func girlande_bauen(eltern: Node3D, a: Vector3, b: Vector3, durchhang := 1.5, saat := 0) -> Node3D:
	var g := Node3D.new(); g.name = "Girlande"; eltern.add_child(g); var n := maxi(3, roundi(a.distance_to(b) * 1.08)); var weg := PackedVector3Array()
	for i in n + 1: var t := float(i) / n; weg.append(a.lerp(b, t) + Vector3(0, -4.0 * durchhang * t * (1.0 - t), 0) + Vector3(0.10 * sin(i * 1.9 + saat), 0, 0.10 * cos(i * 1.3 + saat)) * sin(PI * t))
	var tr := [[], [], [], [], []]
	for i in n:
		var r := weg[i + 1] - weg[i]; var x := r.normalized(); var q := (Vector3.UP if absf(x.y) < 0.8 else Vector3.RIGHT); var zz := x.cross(q).normalized(); tr[(i + saat) % 3].append(Transform3D(Basis(x * r.length(), zz.cross(x), zz), (weg[i] + weg[i + 1]) * 0.5))
		if i % 2 == 1 and absf(x.y) < 0.8: tr[3 + (i / 2 + saat) % 2].append(Transform3D(Basis(Vector3.UP, i * 1.7 + saat).scaled(Vector3.ONE * (0.8 + 0.4 * fposmod(i * 0.37, 1.0))), weg[i]))
	for k in 5:
		if tr[k].is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = netz("lametta", "Lametta%d" % k if k < 3 else "Anhaenger%d" % (k - 3)); mm.instance_count = tr[k].size()
		for i in tr[k].size(): mm.set_instance_transform(i, tr[k][i]); mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, Color(0, 0, 0, fposmod(i * 0.618 + k * 0.23 + saat * 0.11, 1.0)))
		var x := MultiMeshInstance3D.new(); x.multimesh = mm; x.material_override = material("paillette"); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.add_child(x)
	return g
# Kette von a nach b (Lage im Elternknoten). glied = Laenge eines Glieds in m. durchhang in m. ende = unten haengt eine Muenze. Haengende Haufen: haufen_kette()
static func kette_bauen(eltern: Node3D, a: Vector3, b: Vector3, durchhang := 0.0, glied := 0.30, ende := false, oese := true) -> Node3D:
	var k := Node3D.new(); k.name = "Kette"; eltern.add_child(k); var weg := PackedVector3Array(); var lang := PackedFloat32Array(); var s := 0.0
	for i in 41:
		var t := i / 40.0; var p := a.lerp(b, t) + Vector3(0, -4.0 * durchhang * t * (1.0 - t), 0); var ra := Vector2(p.x, p.z).length()
		if ra > 15.0: var q := (wandradius(p) - glied * 0.36) / ra; if q < 1.0: p.x *= q; p.z *= q
		if i > 0: s += p.distance_to(weg[i - 1])
		weg.append(p); lang.append(s)
	var n := maxi(1, roundi(s / glied)); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = netz("kette", "Kettenglied"); mm.instance_count = n; var j := 0; var quer := (b - a).cross(Vector3.UP); quer = quer.normalized() if quer.length() > 0.3 else Vector3.RIGHT
	for i in n:
		var m := (i + 0.5) / n * s
		while j < 39 and lang[j + 1] < m: j += 1
		var p := weg[j].lerp(weg[j + 1], clampf((m - lang[j]) / maxf(lang[j + 1] - lang[j], 0.0001), 0.0, 1.0)); var r := (weg[j + 1] - weg[j]).normalized(); var x := (quer - r * quer.dot(r)).normalized(); var bs := Basis(x, r, x.cross(r)).rotated(r, (PI / 2 if i % 2 else 0.0) + 0.35 * sin(i * 1.7)); mm.set_instance_transform(i, Transform3D(bs.scaled_local(Vector3.ONE * s / n), p))
	var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.material_override = material("kette"); var ton: Color = [Color("#d9a03c"), Color("#c3cbd0"), Color("#c3cbd0"), Color("#b9764c")][int(absf(a.x * 7.0)) % 4]; g.set_instance_shader_parameter("ton", ton); k.add_child(g)
	for q in ([a] if ende or durchhang <= 0.0 else [a, b]) if oese else []:
		var o := MeshInstance3D.new(); o.mesh = netz("kette", "Wandoese"); o.material_override = g.material_override; o.set_instance_shader_parameter("ton", ton); k.add_child(o); var h := Vector3(q.x, 0, q.z).normalized(); o.transform = Transform3D(Basis(Vector3.UP.cross(-h), Vector3.UP, -h).scaled(Vector3.ONE * glied * 2.4), q - h * glied * 0.5)
	if ende: var c := MeshInstance3D.new(); c.mesh = netz("gestein_kleinkram", "KleinkramNah" + ["0", "4", "3"][int(absf(a.z * 5.0)) % 3]); c.material_override = material("kleinkram"); var hb := Vector3(b.x, 0, b.z).normalized(); var bo := b + Vector3(0, -glied * 1.55, 0); bo -= hb * maxf(0.0, Vector2(bo.x, bo.z).length() - wandradius(bo) + glied * 0.8); c.transform = Transform3D(Basis(Vector3.UP.cross(-hb), Vector3.UP, -hb) if int(absf(a.z * 5.0)) % 3 == 1 else Basis(-hb.cross(Vector3.UP), -hb, Vector3.UP), bo).scaled_local(Vector3.ONE * glied * 3.0); k.add_child(c)
	return k

# Zwei Ketten, die einen Haufen an der Wand halten: ort = Mitte des Haufens, r = sein Radius. Liefert den Knoten "Haufenkette"; loesen, wenn der Haufen faellt
static func haufen_kette(eltern: Node3D, ort: Vector3, r := 1.0) -> Node3D:
	var k := Node3D.new(); k.name = "Haufenkette"; eltern.add_child(k); var h := Vector3(ort.x, 0, ort.z).normalized(); var q := h.cross(Vector3.UP)
	for s in [-1.0, 1.0]: var o := wandstelle(ort + q * s * (1.1 + 0.5 * r) + Vector3(0, 2.6 + 0.5 * s + r, 0)); kette_bauen(k, o, ort + q * s * r * 0.55 + Vector3(0, r * 0.62, 0), 0.12, 0.46, false)
	return k
# Wie weit die Falten-Wand an dieser Stelle in die Hoehle ragt (Abstand von der Mittelachse in m); damit steckt nichts in den Hautfalten
static var _wandmass := PackedFloat32Array()
# Schliesst den feinen Spalt, wo zwei Wandstuecke uebereinander stehen: ein flacher Ring von der inneren Wandkante bis zur Rueckwand
static func _wandnaht(w: Node3D, y: float) -> void:
	if _nahtnetz == null:
		var r := PackedFloat32Array(); r.resize(240); r.fill(99.0)
		for p: Vector3 in netz("wand", "Wand").surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if minf(absf(p.y), absf(p.y - 14.0)) < 0.09: var a := int(fposmod(atan2(p.z, p.x) / TAU, 1.0) * 240.0); r[a % 240] = minf(r[a % 240], Vector2(p.x, p.z).length())
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 240:
			var ra: Array[float] = []
			for k in 2: ra.append(minf(minf(r[(i + k + 239) % 240], r[(i + k) % 240]), 19.0) + 0.015)
			var q: Array[Vector3] = []
			for k in 2: var w0 := TAU * (i + k) / 240.0; var e := Vector3(cos(w0), 0, sin(w0)); q.append(e * ra[k]); q.append(e * 19.5)
			for s in 2:
				for k: int in ([0, 1, 2, 2, 1, 3] if s else [0, 2, 1, 2, 3, 1]): st.set_normal(Vector3.UP if s else Vector3.DOWN); st.add_vertex(q[k]) # liegt flach: mit Normalen zur Mitte zog sich die Haut zu Streifen
		_nahtnetz = st.commit()
	var x := MeshInstance3D.new(); x.name = "Wandnaht"; x.mesh = _nahtnetz; x.material_override = material("wand"); x.position.y = y; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; w.add_child(x)
static var _nahtnetz: ArrayMesh
static func wandradius(ort: Vector3) -> float:
	if _wandmass.is_empty():
		_wandmass.resize(120 * 56); _wandmass.fill(18.6); var v: PackedVector3Array = netz("wand", "Wand").surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in v:
			var a := int(fposmod(atan2(p.z, p.x) / TAU, 1.0) * 120.0) % 120; var h := clampi(int(p.y * 4.0), 0, 55); var r := Vector2(p.x, p.z).length()
			for k: int in [0, 1]: var i: int = h * 120 + (a + k) % 120; _wandmass[i] = minf(_wandmass[i], r)
	return _wandmass[int(fposmod(ort.y, 14.0) * 4.0) % 56 * 120 + int(fposmod(atan2(ort.z, ort.x) / TAU, 1.0) * 120.0) % 120]
# Naechste Stelle auf der Falten-Wand zu einem Ort (die Wand wiederholt sich alle 14 m)
static func wandstelle(ort: Vector3) -> Vector3:
	var d := FileAccess.get_file_as_bytes(M + "wand.bin").to_float32_array(); var g := 1e9; var e := ort
	for i in range(0, d.size(), 8): var p := Vector3(d[i], d[i + 1], d[i + 2]); p.y += roundf((ort.y - p.y) / 14.0) * 14.0; var l := p.distance_squared_to(ort) + (9.0 if d[i + 6] > 0.5 else 0.0); if l < g: g = l; e = p
	return e

# See der Schicht 4 (oder "glitzermoor"): Platte mit feinem Netz. Spiegel senken = y des Knotens senken. Werte am Material: blasen 0 bis 1, strudel 0 bis 1, maske (Bild: r Schaum, g verflüssigt, b Rinne)
static func see_bauen(eltern: Node, y: float, art := "schlamm_see") -> MeshInstance3D:
	var s := MeshInstance3D.new(); s.name = "See"; var p := PlaneMesh.new(); p.size = Vector2(40, 40); p.subdivide_width = 199; p.subdivide_depth = 199; s.mesh = p; s.material_override = material(art); s.position.y = y; s.custom_aabb = AABB(Vector3(-20, -8, -20), Vector3(40, 12, 40)); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; eltern.add_child(s)
	s.add_child(dampf_bauen(110, 17.5)); return s

# Dampfschwaden über einer Fläche (Kreis mit Radius r). Bewegen sich von selbst, kosten wenig. Lampenlicht färbt sie warm: Look.dampf_lampen([Orte])
static func dampf_bauen(anzahl: int, r: float, saat := 4) -> MultiMeshInstance3D:
	var z := RandomNumberGenerator.new(); z.seed = saat; var mm := MultiMesh.new(); var q := QuadMesh.new(); q.size = Vector2(2, 2); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = anzahl
	for i in anzahl:
		var w := z.randf() * TAU; var l := sqrt(z.randf()) * r; mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * z.randf_range(2.0, 4.2)), Vector3(cos(w) * l, z.randf_range(0.0, 0.5), sin(w) * l))); mm.set_instance_custom_data(i, Color(z.randf(), z.randf_range(11, 20), (z.randf_range(0.5, 1.6) if i % 3 > 0 else z.randf_range(3.0, 7.0)), z.randf_range(0.5, 1.0)))
	var d := MultiMeshInstance3D.new(); d.name = "Dampf"; d.multimesh = mm; d.material_override = material("dampf"); d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; d.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 26, 40)); return d

# Legt die Schwaden auch auf den Schlammboden rund um den See. boden(x, z) = Hoehe in m. Nach jedem groesseren Senken einmal aufrufen (eltern_y = Hoehe des Knotens)
static func dampf_legen(d: MultiMeshInstance3D, y: float, boden: Callable) -> void:
	for i in d.multimesh.instance_count:
		var t := d.multimesh.get_instance_transform(i); t.origin.y = maxf(0.0, float(boden.call(t.origin.x, t.origin.z)) - y) + 0.15 + 0.4 * fposmod(i * 0.37, 1.0); var h := t.origin.y > 1.2 # auf dem Land flacher Bodennebel, ueber dem See hohe Schwaden
		if h: t.basis = Basis().scaled(Vector3.ONE * (1.5 + 0.9 * fposmod(i * 0.61, 1.0))); var c := d.multimesh.get_instance_custom_data(i); c.b = 0.7; c.a = 0.75; d.multimesh.set_instance_custom_data(i, c)
		d.multimesh.set_instance_transform(i, t)

static func kaugummi_farbe(z: RandomNumberGenerator) -> Color:
	var su := 0.0; for f in KAUGUMMI_TOENE: su += f[1]
	var w := z.randf() * su; for f in KAUGUMMI_TOENE:
		w -= f[1]; if w <= 0.0: var c := Color(f[0]); return c.srgb_to_linear() * z.randf_range(0.92, 1.05)
	return Color(KAUGUMMI_TOENE[0][0]).srgb_to_linear()
# Lichter, die durch den Kaugummi scheinen. orte: bis zu 7 Lampen (Vector3), der Lichtschacht in der Decke ist immer die erste. staerke = alle zusammen, z. B. 0.3 in der T-Shirt-Nacht
static var _gummilampen := PackedVector4Array([Vector4(0, -56, 0, 3.0), Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
static func kaugummi_licht(orte: Array, schacht := Vector3(0, -56.5, 0), staerke := 1.0) -> void:
	_gummilampen[0] = Vector4(schacht.x, schacht.y, schacht.z, 1.25 * staerke)
	for i in 7: _gummilampen[i + 1] = Vector4(orte[i].x, orte[i].y, orte[i].z, 1.15 * staerke) if i < orte.size() else Vector4.ZERO
	for n in ["klumpen", "klumpen_fern", "kugel", "kugel_fern", "kaugummi_decke", "kaugummi_faden", "kaugummi_blase", "eissplitter"]: if _mat.has(n): _mat[n].set_shader_parameter("lampen", _gummilampen)
	if _mat.has("kaugummi_blase"): _mat.kaugummi_blase.next_pass.set_shader_parameter("lampen", _gummilampen)
# Faden von a nach b (Weltlage oder Lage im Elternknoten): dick an den Enden, duenn in der Mitte. dick = Radius am Ende in m, durchhang in m. Material "kaugummi_faden".
# Je Faden: set_instance_shader_parameter("ton" | "frost" | "schwingen" | "risse", Wert)
static func faden_netz(a: Vector3, b: Vector3, dick := 0.32, durchhang := 0.6, mitte := 0.30, saat := 0) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var R := 30; var E := 10; var d := (b - a).normalized(); var s := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized(); var h := s.cross(d)
	for i in R + 1:
		var t := i / float(R); var x := absf(2.0 * t - 1.0); var k := mitte + (1.0 - mitte) * pow(x, 2.4) + 1.5 * pow(x, 14.0); var e := t * 11.0 + saat * 1.7; k *= 1.0 + 0.16 * sin(e * 1.9) * (1.0 - x) + 0.10 * sin(e * 4.3 + 1.0); var r := dick * k; var m := a.lerp(b, t) - Vector3(0, durchhang * 4.0 * t * (1.0 - t), 0) + s * 0.05 * sin(e) * (1.0 - x)
		var dk := (dick * (mitte + (1.0 - mitte) * pow(minf(absf(2.0 * (t + 0.01) - 1.0), 1.0), 2.4) + 1.5 * pow(minf(absf(2.0 * (t + 0.01) - 1.0), 1.0), 14.0)) - dick * (mitte + (1.0 - mitte) * pow(x, 2.4) + 1.5 * pow(x, 14.0))) / maxf(0.01 * a.distance_to(b), 0.001)
		for j in E + 1:
			var w := TAU * j / E; var q := s * cos(w) + h * sin(w); v.append(m + q * r); n.append((q - d * clampf(dk, -1.5, 1.5)).normalized()); u.append(Vector2(t, j / float(E))); c.append(Color(clampf(0.10 + r * 1.25, 0, 1), 0.35 + 0.35 * sin(w * 3.0 + t * 9.0), 0, lerpf(1.0, 0.55, pow(x, 9.0))))
	for i in R: for j in E: var p := i * (E + 1) + j; ix.append_array([p, p + E + 1, p + 1, p + 1, p + E + 1, p + E + 2])
	var f := []; f.resize(Mesh.ARRAY_MAX); f[Mesh.ARRAY_VERTEX] = v; f[Mesh.ARRAY_NORMAL] = n; f[Mesh.ARRAY_TEX_UV] = u; f[Mesh.ARRAY_COLOR] = c; f[Mesh.ARRAY_INDEX] = ix; var m2 := ArrayMesh.new(); m2.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f); return m2

static func dampf_lampen(orte: Array) -> void:
	var l := PackedVector4Array(); for i in 5: l.append(Vector4(orte[i].x, orte[i].y, orte[i].z, 1.0) if i < orte.size() else Vector4.ZERO)
	material("dampf").set_shader_parameter("lampen", l)

# Schwimmende Korklaternen. Ort: x, z. Gibt die Knoten zurück, das Spiel setzt je Bild y = max(Spiegel, Boden darunter) und darf sie leicht wiegen
const KORKLATERNEN := [Vector2(-9.5, 7.5), Vector2(6.0, -6.5), Vector2(-3.0, -12.5), Vector2(12.5, 4.0), Vector2(1.5, 5.5)]
static func korklaternen(eltern: Node, y: float) -> Array:
	var l := []; var orte := []
	for i in KORKLATERNEN.size():
		var k: Node3D = load(M + "korklaterne.glb").instantiate(); eltern.add_child(k); einkleiden(k); k.position = Vector3(KORKLATERNEN[i].x, y, KORKLATERNEN[i].y); k.rotation = Vector3(0.05 * sin(i * 2.1), i * 1.7, 0.06 * cos(i * 1.3)); k.scale = Vector3.ONE * (1.0 + 0.15 * sin(i * 3.0))
		var o := OmniLight3D.new(); o.name = "Schein"; o.position = Vector3(0, 0.95, 0); o.light_color = Color("#ffb066"); o.light_energy = 2.5; o.omni_range = 10.0; o.omni_attenuation = 1.25; o.light_specular = 0.5; o.shadow_enabled = i == 0; o.light_size = 0.1; k.add_child(o); l.append(k); orte.append(k.position + Vector3(0, 0.9, 0))
	dampf_lampen(orte); return l

# Nasser Schlammrand an Wand und Brocken: oben = Stand zu Beginn, jetzt = heutiger Spiegel. Beim Senken laufend aufrufen
static func schlammrand(oben: float, jetzt: float) -> void:
	_tiefe["schlamm_oben"] = oben; _tiefe["schlamm_jetzt"] = jetzt
	for m in _mat.values(): if m is ShaderMaterial: m.set_shader_parameter("schlamm_oben", oben); m.set_shader_parameter("schlamm_jetzt", jetzt)

# Grundnetz für Schaumflecken (Durchmesser 2 m), Material "schaum_fleck", am besten als MultiMesh mit Zusatzwert r = Größe, g = Alter, a = Zufall
static func schaumfleck_netz() -> PlaneMesh:
	var p := PlaneMesh.new(); p.size = Vector2(2.2, 2.2); p.subdivide_width = 30; p.subdivide_depth = 30; p.custom_aabb = AABB(Vector3(-1.2, -0.1, -1.2), Vector3(2.4, 1.0, 2.4)); return p

# Band für Bach oder Rinne entlang von Punkten. Material danach je Bach duplizieren, wenn "voll" verschieden sein soll
static func bach_netz(punkte: PackedVector3Array, breite: float, boden := Callable()) -> ArrayMesh:
	var w := PackedVector3Array(); var uv := PackedVector2Array(); var id := PackedInt32Array(); var tg := PackedFloat32Array(); var n := PackedVector3Array(); var q := 9; var l := 0.0
	for i in punkte.size():
		var r := (punkte[mini(i + 1, punkte.size() - 1)] - punkte[maxi(i - 1, 0)]).normalized(); var s := Vector3(-r.z, 0, r.x).normalized(); if i > 0: l += punkte[i].distance_to(punkte[i - 1])
		for j in q:
			var x := j / (q - 1.0); var p := punkte[i] + s * (x - 0.5) * breite; if boden.is_valid(): p.y = boden.call(p.x, p.z) + 0.12
			w.append(p); uv.append(Vector2(x, l)); n.append(s.cross(r).normalized() * signf(s.cross(r).y)); tg.append_array([s.x, s.y, s.z, 1.0])
			if i > 0 and j > 0: var a := (i - 1) * q + j - 1; id.append_array([a, a + 1, a + q, a + 1, a + q + 1, a + q])
	var st := ArrayMesh.new(); var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = w; ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_NORMAL] = n; ar[Mesh.ARRAY_TANGENT] = tg; ar[Mesh.ARRAY_INDEX] = id; st.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); return st


# Riesenblase der Kaugummihoehle: duenn 0 (dick, rosa) bis 1 (fast klar, schillert), beben 0..1 kurz vor dem Platzen. Setzt beide Seiten der Haut
static func blase_stellen(duenn: float, beben := 0.0) -> void:
	for m in [material("kaugummi_blase"), material("kaugummi_blase").next_pass]: m.set_shader_parameter("duenn", duenn); m.set_shader_parameter("beben", beben)

# T-Shirt-Nacht in der Kaugummihoehle, 0 = Tag, 1 = Nacht: alles sinkt ins Blaudunkle, nur das Eis schimmert. Nach tiefe_setzen(5) aufrufen, weich ueberblenden (rund 2 s).
# li = Rueckgabe von nabel_licht, orte = dieselben Lampen wie bei kaugummi_licht
static func hoehle_nacht(n: float, li := {}, orte := []) -> void:
	var e: Dictionary = TIEFEN[5]; var g := _v3(e.glut) * float(e.glut_kraft); var blau := Vector3(0.065, 0.085, 0.185)
	_tiefe.merge({"nabel_glut": g.lerp(blau, n), "nabel_rest": lerpf(e.rest, 0.17, n), "nabel_ton": _v3(e.ton).lerp(Vector3(0.55, 0.70, 1.25), n)}, true)
	for m in _mat.values(): if m is ShaderMaterial: for q in ["nabel_glut", "nabel_rest", "nabel_ton"]: m.set_shader_parameter(q, _tiefe[q])
	for q in ["klumpen", "klumpen_fern", "kugel", "kugel_fern", "kaugummi_decke", "kaugummi_faden"]: material(q).set_shader_parameter("nacht", n)
	var il: Color = BODEN.kaugummi_boden.innenlicht; material("kaugummi_boden").set_shader_parameter("innenlicht", il.lerp(Color(0.22, 0.13, 0.42), n)); kaugummi_licht(orte, Vector3(0, -56.2, 0), lerpf(1.0, 0.16, n))
	if li.has("strahl"):
		if not li.has("tag"): li.tag = [li.strahl.light_energy, li.laternen.map(func(o): return o.light_energy)]
		li.strahl.light_energy = li.tag[0] * lerpf(1.0, 0.07, n); li.strahl.light_color = Color(e.strahl).lerp(Color("#9fc0ff"), n); li.kegel.visible = n < 0.5
		for i in li.laternen.size(): li.laternen[i].light_energy = li.tag[1][i] * lerpf(1.0, 0.22, n)

# Dunkel in einer Schicht ohne Hoehle (Stromausfall im Boxengraben). n = 0 hell bis 1 dunkel, li = Rueckgabe von nabel_licht
static func raum_dunkel(schicht: int, n: float, li: Dictionary) -> void:
	var e: Dictionary = TIEFEN[schicht]; var w := _graben_w if schicht == 14 else 0.0; var g := (_v3(e.glut) * float(e.glut_kraft)).lerp(_v3("#c24fd0") * 0.52, w); var re := lerpf(e.rest, 0.52, w)
	_tiefe.merge({"nabel_glut": g.lerp(Vector3(0.05, 0.055, 0.10), n), "nabel_rest": lerpf(re, re * 0.35, n)}, true)
	for m in _mat.values(): if m is ShaderMaterial: for q in ["nabel_glut", "nabel_rest"]: m.set_shader_parameter(q, _tiefe[q])
	if not li.has("tag"): li.tag = [li.strahl.light_energy, li.laternen.map(func(o): return o.light_energy)]
	li.strahl.light_energy = li.tag[0] * lerpf(1.0, 0.08, n); li.kegel.visible = n < 0.5
	for i in li.laternen.size(): li.laternen[i].light_energy = li.tag[1][i] * lerpf(1.0, 0.12, n)

# Der Abend auf dem Milben-Festival (Schicht 15): 0 spaetes Gold, 0,35 Rosa, 0,65 Blau, 1 Nacht. aus 0..1 = alle Lichter gehen aus (Durchbruch). li = Rueckgabe von nabel_licht
const ABEND := [[0.0, "#ff8a5c", 0.30, 0.44, "#ffd0c0", 1.0, "#ffc890", Vector3(0.38, 0.17, 0.15), Vector3(1.10, 0.74, 0.86)], [0.35, "#ff5a90", 0.27, 0.34, "#f2b0d4", 0.60, "#ff9fb4", Vector3(0.30, 0.115, 0.21), Vector3(1.05, 0.62, 0.94)], [0.65, "#9050d8", 0.21, 0.27, "#aa9cec", 0.26, "#b0a4f0", Vector3(0.15, 0.080, 0.245), Vector3(0.88, 0.62, 1.10)], [1.0, "#4038a8", 0.16, 0.20, "#8a8ee0", 0.12, "#8ea6f0", Vector3(0.055, 0.045, 0.150), Vector3(0.74, 0.62, 1.16)]]
static func abend_setzen(abend: float, aus := 0.0, li := {}) -> void:
	var k := 0
	while k < ABEND.size() - 2 and abend > ABEND[k + 1][0]: k += 1
	var a: Array = ABEND[k]; var b: Array = ABEND[k + 1]; var t := clampf(inverse_lerp(a[0], b[0], abend), 0.0, 1.0)
	_tiefe.merge({"nabel_glut": (_v3(a[1]) * float(a[2])).lerp(_v3(b[1]) * float(b[2]), t) * lerpf(1.0, 0.45, aus), "nabel_rest": lerpf(a[3], b[3], t) * lerpf(1.0, 0.5, aus), "nabel_ton": _v3(a[4]).lerp(_v3(b[4]), t), "wandrest": (a[7] as Vector3).lerp(b[7], t) * lerpf(1.0, 0.22, aus), "nabel_wandton": (a[8] as Vector3).lerp(b[8], t)}, true)
	for n in ["seide", "samtwiese"]: if _mat.has(n): _mat[n].set_shader_parameter("abend", abend)
	if _mat.has("samtwiese"): _mat.samtwiese.set_shader_parameter("aus", aus)
	for m in _mat.values(): if m is ShaderMaterial: for q in ["nabel_glut", "nabel_rest", "nabel_ton", "nabel_wandton", "wandrest"]: m.set_shader_parameter(q, _tiefe[q])
	if li.has("strahl"):
		if not li.has("tag"): li.tag = [li.strahl.light_energy, li.laternen.map(func(o): return o.light_energy)]
		li.strahl.light_energy = li.tag[0] * lerpf(a[5], b[5], t) * (1.0 - 0.9 * aus); li.strahl.light_color = Color(a[6]).lerp(Color(b[6]), t); li.kegel.visible = abend < 0.55
		for i in li.laternen.size(): li.laternen[i].light_energy = li.tag[1][i] * lerpf(0.75, 1.5, abend) * (1.0 - aus)

# Schicht 14: Boxengraben. Schlucht laeuft entlang x, Buehne bei -z, Gitter bei +z. Baut Buehne, Traverse, Gitter, Anzeige, vier Scheinwerfer mit Kegel. Danach graben_pegel(0..1) und jedes Bild graben_licht(Zeit)
const GRABEN_FARBEN := ["#ff4f9e", "#3fd0e0", "#5f8cff", "#b46cff"]
static var _graben: Node3D
static var _graben_w := 0.0
static func graben_bauen(eltern: Node, ort := Vector3(0, -76, 0)) -> Node3D:
	var k: Node3D = load(M + "boxengraben.glb").instantiate(); k.name = "Boxengraben"; k.position = ort; eltern.add_child(k); einkleiden(k); _graben = k.get_node_or_null("Boxengraben") if k.has_node("Boxengraben") else k
	var bp: ShaderMaterial = material("buehnen_boden").duplicate(); bp.set_shader_parameter("hoehenfeld", false); _mat["buehnen_platte"] = bp; for n in netze(_graben.get_node("Buehnenplatte")): (n as MeshInstance3D).set_surface_override_material(0, bp)
	for i in 4:
		var h: Node3D = _graben.get_node("Kopf_%d" % i); var fa := Color(GRABEN_FARBEN[i]); var s := SpotLight3D.new(); s.name = "Licht"; s.position = Vector3(0, -1.5, 0); s.rotation.x = -PI / 2; s.light_color = fa; s.spot_range = 26.0; s.spot_angle = 15.0; s.spot_angle_attenuation = 0.7; s.spot_attenuation = 0.5; s.light_specular = 0.8; s.shadow_enabled = false; h.add_child(s)
		var c := CylinderMesh.new(); c.height = 19.0; c.top_radius = 0.42; c.bottom_radius = 4.6; c.radial_segments = 40; c.rings = 6; c.cap_top = false; c.cap_bottom = false; var x := MeshInstance3D.new(); x.name = "Kegel"; x.mesh = c; x.position = Vector3(0, -1.5 - 9.5, 0); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m: ShaderMaterial = material("lichtstrahl").duplicate(); m.set_shader_parameter("farbe", fa); x.material_override = m; h.add_child(x)
	graben_licht(0.0); graben_pegel(0.0); return k
# Die ersten Fans hinter dem Gitter, sie jubeln zur Buehne. Rein zum Ansehen
static func graben_fans(anzahl := 40) -> void:
	var z := RandomNumberGenerator.new(); z.seed = 40; var hu := ["erbse", "nuss", "party", "zylinder"]; var tr := [[], [], [], []]; var zu := [[], [], [], []]
	for i in anzahl: var x := (i % 20 - 9.5) * 1.32 + z.randf_range(-0.35, 0.35); var t := 9.3 + (i / 20) * 1.1 + z.randf_range(-0.2, 0.3); tr[i % 4].append(Transform3D(Basis(Vector3.UP, PI + z.randf_range(-0.35, 0.35)).scaled(Vector3.ONE * z.randf_range(2.3, 3.2)), Vector3(x, 0.0, t))); zu[i % 4].append(Color(3.0, z.randf_range(0.6, 1.0), z.randf(), z.randf()))
	for i in 4: feld_bauen(_graben, "milbe_fern", "Fern_" + hu[i], "milbe", tr[i], [], zu[i])
# Die Scheinwerfer wandern langsam und weich, nie im Takt blitzend. zeit in s
static func graben_licht(zeit: float) -> void:
	if not is_instance_valid(_graben): return
	for i in 4: var h: Node3D = _graben.get_node("Kopf_%d" % i); h.rotation = Vector3(-0.62 + 0.26 * sin(zeit * 0.21 + i * 1.9), 0, (0.30 if i < 2 else -0.30) + 0.34 * sin(zeit * 0.17 + i * 2.6))
# Lautstaerke 0..1: Anzeige 0 bis 10, Farben satter, Kegel und Licht kraeftiger, Boxen und Boden glaenzen mit
static func graben_pegel(wert: float) -> void:
	var w := clampf(wert, 0.0, 1.0); _graben_w = w; var e: Dictionary = tiefe_von(14); _tiefe.merge({"nabel_glut": (_v3(e.glut) * float(e.glut_kraft)).lerp(_v3("#c24fd0") * 0.52, w), "nabel_rest": lerpf(e.rest, 0.52, w), "nabel_ton": _v3(e.ton).lerp(_v3("#f0c4ea"), w), "nabel_wandton": (e.wandton as Vector3).lerp(Vector3(1.06, 0.58, 1.10), w)}, true)
	for m in _mat.values(): if m is ShaderMaterial: for q in ["nabel_glut", "nabel_rest", "nabel_ton", "nabel_wandton"]: m.set_shader_parameter(q, _tiefe[q])
	for n in ["box", "kabelkram", "buehnen_boden", "buehnen_platte"]: if _mat.has(n): (_mat[n] as ShaderMaterial).set_shader_parameter("pegel", w)
	if not is_instance_valid(_graben): return
	for i in 10: for n in netze(_graben.get_node("Stufe_%d" % (i + 1))): (n as MeshInstance3D).set_surface_override_material(0, stoff("AnzeigeGruen" if i < 5 else ("AnzeigeGelb" if i < 8 else "AnzeigeRot")) if i < roundi(w * 10.0) else stoff("DoseSchwarz"))
	for i in 4: var h := _graben.get_node("Kopf_%d" % i); (h.get_node("Licht") as SpotLight3D).light_energy = lerpf(5.0, 17.0, w); ((h.get_node("Kegel") as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("kraft", lerpf(0.10, 0.30, w))
# Druckwelle: Kegel in Blickrichtung (-z des Knotens) oder rundum (winkel_grad 360). Danach je Bild druckwelle_setzen(knoten, lauf 0..1, weite_m, kraft)
static func druckwelle_bauen(eltern: Node, winkel_grad := 60.0) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nx := 28 if winkel_grad < 200.0 else 72; var ny := 12; var wi := deg_to_rad(winkel_grad)
	for i in nx + 1: for j in ny + 1: var a := (float(i) / nx - 0.5) * wi; var h := float(j) / ny * 0.95; var p := Vector3(sin(a) * cos(h), sin(h) * 0.55, -cos(a) * cos(h)); st.set_uv(Vector2(float(i) / nx, float(j) / ny)); st.set_normal(Vector3(p.x, p.y * 2.4, p.z).normalized()); st.add_vertex(p)
	for i in nx: for j in ny: var q := i * (ny + 1) + j; for o: int in [q, q + 1, q + ny + 2, q, q + ny + 2, q + ny + 1]: st.add_index(o)
	var x := MeshInstance3D.new(); x.name = "Druckwelle"; x.mesh = st.commit(); var m: ShaderMaterial = material("druckwelle").duplicate(); m.set_shader_parameter("rundum", 1.0 if winkel_grad > 350.0 else 0.0); x.material_override = m; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; eltern.add_child(x); return x
static func druckwelle_setzen(x: MeshInstance3D, lauf: float, weite := 10.0, kraft := 1.0) -> void:
	var l := clampf(lauf, 0.0, 1.0); x.visible = l > 0.0 and l < 1.0; x.scale = Vector3.ONE * (0.6 + weite * (1.0 - pow(1.0 - l, 2.2))); var m: ShaderMaterial = x.material_override; m.set_shader_parameter("lauf", l); m.set_shader_parameter("kraft", kraft)
# Staubrolle: Wulst quer vor dem Knoten, laeuft nach -z. bogen_grad 0 = gerade, 360 = Ring um den Knoten mit Radius weite. staubrolle_setzen(knoten, alter 0..1)
static func staubrolle_bauen(eltern: Node, weite := 5.0, bogen_grad := 60.0, dicke := 1.0) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var nx := 110; var ny := 20; var wi := deg_to_rad(maxf(bogen_grad, 1.0))
	for i in nx + 1: for j in ny + 1: var a := (float(i) / nx - 0.5) * wi; var f := PI * float(j) / ny; var ri := Vector3(sin(a), 0, -cos(a)); var no := ri * cos(f) + Vector3.UP * sin(f); st.set_uv(Vector2(float(i) / nx, float(j) / ny)); st.set_normal(no); st.add_vertex(ri * weite + no * dicke)
	for i in nx: for j in ny: var q := i * (ny + 1) + j; for o: int in [q, q + 1, q + ny + 2, q, q + ny + 2, q + ny + 1]: st.add_index(o)
	var x := MeshInstance3D.new(); x.name = "Staubrolle"; x.mesh = st.commit(); var m: ShaderMaterial = material("staubrolle").duplicate(); m.set_shader_parameter("saat", randf()); m.set_shader_parameter("rundum", 1.0 if bogen_grad > 350.0 else 0.0); x.material_override = m; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; eltern.add_child(x); return x
static func staubrolle_setzen(x: MeshInstance3D, alter: float) -> void: x.visible = alter > 0.0 and alter < 1.0; (x.material_override as ShaderMaterial).set_shader_parameter("alter", clampf(alter, 0.0, 1.0))

# Durchbruch in Schicht 14: sparsamer Blick auf das Milben-Festival darunter. Erst zeigen, wenn der Boden aufreisst (membran ab .7), nach dem Fall wieder entfernen
static func _fest_stoff(art: int, durchsichtig := false) -> ShaderMaterial:
	var m: ShaderMaterial = material("festival_fern_klar" if durchsichtig else "festival_fern").duplicate(); m.set_shader_parameter("art", art); m.render_priority = 1 if durchsichtig else 0; return m
static func _fest_menge(eltern: Node, name: String, netz_: Mesh, art: int, wo: Array, farbe: Array, zu: Array) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = netz_; mm.instance_count = wo.size()
	for i in wo.size(): mm.set_instance_transform(i, wo[i]); mm.set_instance_color(i, (farbe[i] as Color).srgb_to_linear()); mm.set_instance_custom_data(i, zu[i])
	var x := MultiMeshInstance3D.new(); x.name = name; x.multimesh = mm; x.material_override = _fest_stoff(art, art > 2); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; eltern.add_child(x)
static func festivalblick(eltern: Node, boden := -98.0, koepfe := 1000) -> Node3D:
	var k := Node3D.new(); k.name = "Festivalblick"; k.position.y = boden; eltern.add_child(k); var z := RandomNumberGenerator.new(); z.seed = 15; var bunt := ["#e8486a", "#3fb8b0", "#f0b93c", "#7a5ad0", "#ee8fb4", "#d8d0c4", "#4a86c8"]
	for d: Array in [["Wiese", 0], ["Himmel", 5]]:
		var x := MeshInstance3D.new(); x.name = d[0]; x.material_override = _fest_stoff(d[1]); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; k.add_child(x)
		if d[1] == 0: var p := PlaneMesh.new(); p.size = Vector2(56, 56); x.mesh = p
		else: var c := CylinderMesh.new(); c.top_radius = 24.5; c.bottom_radius = 24.5; c.height = 1.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 48; c.rings = 1; x.mesh = c; x.scale.y = 22.0; x.position.y = 10.8
	var zelte := []; var zw := []; var zf := []; var zc := []
	for i in 15: var w := i * 2.4 + z.randf_range(-0.3, 0.3); var r := z.randf_range(8.0, 20.0); var g := z.randf_range(1.6, 3.4); zelte.append(Vector3(sin(w) * r, g, cos(w) * r)); zw.append(Transform3D(Basis.from_scale(Vector3(g, g * 1.25, g)), Vector3(sin(w) * r, g * 0.62, cos(w) * r))); zf.append(Color(bunt[i % 5])); zc.append(Color(1, 1, 1, z.randf()))
	var ke := CylinderMesh.new(); ke.top_radius = 0.04; ke.bottom_radius = 1.0; ke.height = 1.0; ke.radial_segments = 16; ke.rings = 4; ke.cap_bottom = false; _fest_menge(k, "Zelte", ke, 2, zw, zf, zc)
	var kw := [[], [], [], []]; var kc := [[], [], [], []]; var mitten := []; var n_ := 0; var sw := []; var sf := []
	for i in 22: var w := z.randf() * TAU; var r := sqrt(z.randf()) * 19.0; mitten.append(Vector3(sin(w) * r, z.randf_range(0.9, 2.2), cos(w) * r))
	while n_ < koepfe:
		var m: Vector3 = mitten[z.randi() % mitten.size()] if z.randf() < 0.65 else Vector3(0, 5.0, -9); var w := z.randf() * TAU; var r := z.randfn(0.0, 1.0) * m.y; var p := Vector3(m.x + sin(w) * r, 0, m.z + cos(w) * r)
		if Vector2(p.x, p.z).length() > 23.0 or zelte.any(func(o: Vector3) -> bool: return Vector2(o.x - p.x, o.z - p.z).length() < o.y * 1.08): continue
		sw.append(Transform3D(Basis(Vector3.RIGHT, -PI / 2).scaled(Vector3.ONE * 1.3), p + Vector3(0, 0.03, 0))); sf.append(Color.BLACK); kw[n_ % 4].append(Transform3D(Basis(Vector3.UP, atan2(-p.x, -16.0 - p.z) + z.randf_range(-0.6, 0.6)).scaled(Vector3.ONE * z.randf_range(1.2, 1.7)), p + Vector3(0, boden, 0))); kc[n_ % 4].append(Color(3.0 if z.randf() < 0.7 else 0.0, z.randf_range(0.5, 1.0), z.randf(), z.randf())); n_ += 1
	for i in 4: var f := feld_bauen(k, "milbe_fern", "Fern_" + ["erbse", "nuss", "party", "zylinder"][i], "milbe", kw[i], [], kc[i]); f.position.y = -boden; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sq := QuadMesh.new(); sq.size = Vector2.ONE; _fest_menge(k, "Schatten", sq, 6, sw, sf, sf)
	var lw := []; var lf := []; var lc := []; var lt := ["#ffc878", "#ffb070", "#ffd890", "#ff8fb0", "#8fe0d8"]
	for i in 15:
		var a: Vector3 = zelte[i] + Vector3(0, 1.6, 0); var b: Vector3 = zelte[(i * 4 + 7) % 15] + Vector3(0, 1.6, 0); var n := clampi(int(a.distance_to(b) / 0.75), 4, 40)
		for j in n: var t := float(j) / (n - 1); lw.append(Transform3D(Basis.from_scale(Vector3.ONE * z.randf_range(0.8, 1.05)), a.lerp(b, t) - Vector3(0, sin(t * PI) * minf(a.distance_to(b) * 0.09, 1.8), 0))); lf.append(Color(lt[j % 5 if i % 3 == 0 else j % 3])); lc.append(Color(1, 1, 1, z.randf()))
	var q := QuadMesh.new(); q.size = Vector2.ONE; _fest_menge(k, "Lampen", q, 3, lw, lf, lc); var rw := []; var rf := []; var rc := []
	for i in 9: var w := z.randf() * TAU; var r := z.randf_range(5.0, 19.0); rw.append(Transform3D(Basis(Vector3.UP, z.randf() * PI) * Basis.from_scale(Vector3(2.2, z.randf_range(5, 9), 1)), Vector3(sin(w) * r, 3.4, cos(w) * r))); rf.append(Color.WHITE); rc.append(Color(1, 1, 1, z.randf()))
	_fest_menge(k, "Rauch", q, 4, rw, rf, rc); return k

# Trampolin im Lager: beim Landen aufrufen. matte = Knoten "Matte" aus trampolin.glb, wucht 0..1. Tuch sinkt ein und schwingt nach
static func trampolin_federn(matte: Node3D, wucht := 1.0) -> void:
	var w := matte.create_tween(); w.tween_property(matte, "scale:y", 1.0 + 5.5 * wucht, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	w.tween_property(matte, "scale:y", 1.0, 0.95).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
# Lampions im Wind: jedes Bild aufrufen. wurzel = lampions.glb, zeit in s, wind 0..1. "Schein1" bis "Schein7" haengen am selben Punkt wie ihr Lampion
static func lampions_wiegen(wurzel: Node3D, zeit: float, wind := 0.35) -> void:
	for i in range(1, 8):
		var a := Vector3(sin(zeit * 1.7 + i * 1.9) * 0.10 + 0.06, 0.0, sin(zeit * 1.3 + i * 2.7) * 0.07) * (0.3 + wind)
		for n in ["Lampion%d" % i, "Schein%d" % i]:
			var k: Node3D = wurzel.find_child(n, true, false); if not k: continue
			if not k.has_meta("ruhe"): k.set_meta("ruhe", k.basis)
			k.basis = Basis.from_euler(a) * (k.get_meta("ruhe") as Basis)

# Weg aus Muenzen: punkte = Vector2(x, z) alle rund 2 m, boden(x, z) = Hoehe. Die Platten kippen mit dem Bauch und atmen mit
static func pflaster_legen(eltern: Node3D, punkte: Array, boden: Callable) -> Node3D:
	var w := Node3D.new(); w.name = "Muenzweg"; eltern.add_child(w); var i := 0
	for p: Vector2 in punkte:
		var k := MeshInstance3D.new(); k.mesh = netz("muenzpflaster", "Pflaster%d" % (i % 3)); w.add_child(k)
		for f in k.mesh.get_surface_count(): var n: String = k.mesh.surface_get_material(f).resource_name.to_lower(); k.set_surface_override_material(f, material("muenzweg_" + (n if n in ["gold", "messing", "stahl", "kupfer"] else "gold")))
		var nn := Vector3(float(boden.call(p.x - 1.0, p.y)) - float(boden.call(p.x + 1.0, p.y)), 2.0, float(boden.call(p.x, p.y - 1.0)) - float(boden.call(p.x, p.y + 1.0))).normalized()
		k.transform = Transform3D(Basis(Quaternion(Vector3.UP, nn)) * Basis(Vector3.UP, i * 1.7), Vector3(p.x, float(boden.call(p.x, p.y)) + 0.03, p.y)); i += 1
	return w

# ---------- Schicht 6: Fundgrube ----------
# Roentgenbrille: x von 0 (ab) bis 1 (auf), weich in rund 0,3 s. Gilt fuer Boden, Wand, Haufen, Kleinkram und die Zeichen im Haufen
static func roentgen_setzen(x: float) -> void:
	_tiefe["roentgen"] = x; for m in _mat.values(): if m is ShaderMaterial: m.set_shader_parameter("roentgen", x)
# ---------- Schicht 8: Pupsschlote ----------
const SCHLOTE := [[-6.2, -7.4], [6.9, -8.6], [11.0, 3.2], [1.6, 10.8], [-10.4, 4.6]] # x, z im unregelmaessigen Fuenfeck, tiefster Ton zuerst
const WINDFARBEN := ["#e2502f", "#f0ab3c", "#0f7c80", "#e58aa8", "#7fb069"]
# Glimmen der Risse im Boden, 0 bis 1 (Hochdruck = 1, Ruhe = 0.5)
static func glut_setzen(x: float) -> void: material("schlot_boden").set_shader_parameter("glut", x)
# Wind fuer Baender und Gas zugleich. richtung in der Ebene, staerke 0 (haengt) bis 1.4 (Sturmboe). Jedes Bild mit weich gefuehrten Werten aufrufen
static func wind_setzen(richtung: Vector3, staerke: float) -> void:
	material("windband").set_shader_parameter("wind", richtung); material("windband").set_shader_parameter("staerke", staerke); material("gas").set_shader_parameter("wind", richtung * (0.4 + staerke))
# Die fuenf Schlote an ihren Plaetzen. boden(x, z) liefert die Bodenhoehe. Je Schlot ein Knoten Schlot_0..4 mit Marker Oeffnung, drei Fernstufen und einfacher Kollision
const SCHLOT_GROESSE := 2.8
static func schlote_bauen(eltern: Node, boden: Callable, kollision := true) -> Array[Node3D]:
	var l: Array[Node3D] = []
	schlote_fern_bauen(eltern, boden)
	for i in 5:
		var k := Node3D.new(); k.name = "Schlot_%d" % i; k.position = Vector3(SCHLOTE[i][0], float(boden.call(SCHLOTE[i][0], SCHLOTE[i][1])) + 1.07 * SCHLOT_GROESSE - 0.25, SCHLOTE[i][1]); k.basis = Basis(Vector3.UP, i * 2.1); eltern.add_child(k); l.append(k)
		for s: Array in [["Nah", 0.0, 16.0], ["Mittel", 16.0, 40.0], ["Fern", 40.0, 0.0]]:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = netz("gestein_schlot", "Schlot%s%d" % [s[0], i]); mm.instance_count = 1
			mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * SCHLOT_GROESSE), Vector3.ZERO)); mm.set_instance_color(0, Color.WHITE); mm.set_instance_custom_data(0, Color(0, 0, 0, i * 0.19))
			var m := MultiMeshInstance3D.new(); m.name = s[0]; m.multimesh = mm; m.material_override = material("schlot" if s[0] == "Nah" else "schlot_fern"); m.visibility_range_begin = s[1]; m.visibility_range_end = s[2]; k.add_child(m)
		var o := Marker3D.new(); o.name = "Oeffnung"; var f := netz("gestein_schlot", "SchlotFern%d" % i).get_faces(); var h := -9.0; var su := Vector3.ZERO; var n := 0
		for p in f: h = maxf(h, p.y)
		for p in f: if p.y > h - 0.22: su += p; n += 1
		o.position = Vector3(su.x / n, h - 0.05, su.z / n) * SCHLOT_GROESSE; k.add_child(o)
		if kollision:
			for j in f.size(): f[j] *= SCHLOT_GROESSE
			var fo := ConcavePolygonShape3D.new(); fo.set_faces(f); var c := CollisionShape3D.new(); c.shape = fo; var b := StaticBody3D.new(); b.name = "Kollision"; b.add_child(c); k.add_child(b)
	return l
# Kleine Schlote am Rand geben Tiefe: reine Kulisse in Gruppen vor der Wand, ohne Kollision. Zusatzwert r = leises Glimmen
const SCHLOTE_FERN := [[0.35, 0.62], [0.52, 0.42], [0.62, 0.78], [1.18, 0.50], [1.75, 0.70], [1.90, 0.45], [2.05, 0.34], [2.62, 0.82], [2.80, 0.52], [3.38, 0.46], [3.55, 0.66], [4.28, 0.74], [4.44, 0.48], [4.58, 0.36], [5.02, 0.55], [5.62, 0.80], [5.80, 0.44]] # Winkel, Groesse gegen die fuenf grossen
static func schlote_fern_bauen(eltern: Node, boden: Callable) -> void:
	for f in 5:
		var tr: Array[Transform3D] = []
		for i in SCHLOTE_FERN.size():
			if i % 5 != f: continue
			var w: float = SCHLOTE_FERN[i][0]; var g: float = SCHLOTE_FERN[i][1] * SCHLOT_GROESSE; var r := wandradius(Vector3(cos(w) * 18.0, TIEFEN[8].boden + 2.0, sin(w) * 18.0)) - 0.55 * g - (0.9 if i % 3 == 1 else 0.0); var o := Vector3(cos(w) * r, 0, sin(w) * r)
			var eng := false
			for s in SCHLOTE: if Vector2(o.x - s[0], o.z - s[1]).length() < 3.6 + g * 0.5: eng = true
			if eng: continue
			o.y = float(boden.call(o.x, o.z)) + 1.07 * g - 0.4 * g; tr.append(Transform3D(Basis.from_euler(Vector3(sin(i * 2.3) * 0.10, i * 1.7, cos(i * 3.1) * 0.10)).scaled(Vector3.ONE * g), o))
		if tr.is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = netz("gestein_schlot", "SchlotMittel%d" % f); mm.instance_count = tr.size()
		for i in tr.size(): mm.set_instance_transform(i, tr[i]); mm.set_instance_color(i, Color(0.94, 0.92, 0.95)); mm.set_instance_custom_data(i, Color(0.30 + 0.25 * fmod(i * 0.37 + f * 0.21, 1.0), 0, 0, i * 0.23 + f * 0.11))
		var m := MultiMeshInstance3D.new(); m.name = "SchlotRand%d" % f; m.multimesh = mm; m.material_override = material("schlot_fern"); eltern.add_child(m)
# Druck 0 bis 1: der Schlot blaeht sich und glimmt staerker. Weich gefuehrte Werte uebergeben
static func schlot_druck(schlot: Node3D, druck: float) -> void:
	for n in ["Nah", "Mittel", "Fern"]: var mm: MultiMesh = (schlot.get_node(n) as MultiMeshInstance3D).multimesh; mm.set_instance_custom_data(0, Color(clampf(druck, 0.0, 1.0), 0, 0, mm.get_instance_custom_data(0).a))
# Orgelakkord: fuenf Gassaeulen aus den Oeffnungen, dazu Ballen, die sich unter der Decke stauen. Danach jedes Bild saeulen_setzen(knoten, 0..1), bei 0 unsichtbar
static func saeulen_bauen(eltern: Node, schlote: Array[Node3D], decke := -98.0, hoehe := 34.0) -> Node3D:
	var k := Node3D.new(); k.name = "Saeulen"; eltern.add_child(k); var z := RandomNumberGenerator.new(); z.seed = 8; var q := QuadMesh.new(); q.size = Vector2.ONE; var w := gaswolken(k, schlote.size() * 4); w.name = "Ballen"
	for i in schlote.size():
		var o: Vector3 = (schlote[i].get_node("Oeffnung") as Node3D).global_position; var x := MeshInstance3D.new(); x.name = "Saeule_%d" % i; x.mesh = q; x.material_override = material("gas_saeule"); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 3, 6))
		k.add_child(x); x.global_position = o - Vector3(0, 0.7, 0); x.scale = Vector3(1.9, hoehe, 1.9); x.set_instance_shader_parameter("zufall", i * 0.37)
		for j in 4: var r := z.randf_range(1.6, 2.3); var v := Vector3(cos(j * 1.57 + i), 0, sin(j * 1.57 + i)) * z.randf_range(0.9, 1.7); w.multimesh.set_instance_transform(i * 4 + j, Transform3D(Basis().scaled(Vector3.ONE * r), Vector3(o.x + v.x, decke - r * z.randf_range(0.35, 0.6), o.z + v.z))); w.multimesh.set_instance_custom_data(i * 4 + j, Color(z.randf(), 0, 0, 0))
		var li := OmniLight3D.new(); li.name = "Schein_%d" % i; li.light_color = GASLICHT; li.omni_range = 16.0; li.omni_attenuation = 1.0; li.light_specular = 0.35; k.add_child(li); li.global_position = o + Vector3(-0.12 * o.x, 1.2, -0.12 * o.z)
	saeulen_setzen(k, 0.0); return k
# kraft 0 bis 1. einzeln = Liste mit 5 Werten, wenn die Schlote nacheinander losgehen
static func saeulen_setzen(knoten: Node3D, kraft: float, einzeln: Array = []) -> void:
	knoten.visible = kraft > 0.002; if not knoten.visible: return
	material("gas_saeule").set_shader_parameter("kraft", kraft); var mm: MultiMesh = (knoten.get_node("Ballen") as MultiMeshInstance3D).multimesh
	for i in mm.instance_count / 4:
		var e: float = einzeln[i] if einzeln.size() > i else 1.0; (knoten.get_node("Saeule_%d" % i) as MeshInstance3D).set_instance_shader_parameter("einzeln", e)
		(knoten.get_node("Schein_%d" % i) as OmniLight3D).light_energy = 3.3 * kraft * e
		for j in 4: var c := mm.get_instance_custom_data(i * 4 + j); mm.set_instance_custom_data(i * 4 + j, Color(c.r, smoothstep(0.25, 0.8, kraft * e), 0, 0.25))
# Decke ueber den Schloten: Unterseite der Milbenstadt mit Luke (Radius 3,2 m), aus der es warm leuchtet. Haengende Beulen, Rand der Luke nach oben gebogen
static func schlot_decke(eltern: Node, y := -98.0) -> MeshInstance3D:
	var v := PackedVector3Array(); var ix := PackedInt32Array(); var n := PackedVector3Array(); var R := 34; var W := 120
	var h := func(x: float, z: float) -> float: var r := sqrt(x * x + z * z); return 0.9 * smoothstep(4.4, 3.1, r) - 1.1 * smoothstep(12.0, 19.5, r) + 0.55 * sin(x * 0.5 + 1.0) * sin(z * 0.45) + 0.28 * sin(x * 1.1 + z * 0.4) * cos(z * 1.2) - 0.35 * exp(-pow((r - 4.6) / 0.9, 2.0))
	for i in R + 1:
		var r := 3.2 + 16.6 * pow(float(i) / R, 1.25)
		for j in W: var w := TAU * j / W; var q := r + (0.22 * sin(w * 3.0 + 1.0) + 0.12 * sin(w * 7.0)) * smoothstep(6.0, 3.2, r); var x := cos(w) * q; var z := sin(w) * q; v.append(Vector3(x, h.call(x, z), z)); var e := 0.1; n.append(-Vector3(h.call(x - e, z) - h.call(x + e, z), 2.0 * e, h.call(x, z - e) - h.call(x, z + e)).normalized())
	for i in R: for j in W: var a := i * W + j; var b := i * W + (j + 1) % W; ix.append_array([a, b, a + W, b, b + W, a + W])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = n; ar[Mesh.ARRAY_INDEX] = ix; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var m := MeshInstance3D.new(); m.name = "SchlotDecke"; m.mesh = am; m.material_override = material("schlot_decke"); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED; m.position.y = y; eltern.add_child(m); return m
# Ein Stoffband, 18 Stufen, Knoten am Ursprung
static func band_netz(laenge: float, breite: float) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var ix := PackedInt32Array()
	for i in 19:
		for j in 3: var b := (j - 1) * 0.5 * breite * (0.55 + 0.45 * minf(1.0, i / 5.0)); v.append(Vector3(b, -laenge * i / 18.0, 0)); n.append(Vector3(0, 0, 1)); u.append(Vector2(j * 0.5, i / 18.0)); u2.append(Vector2(laenge, 0))
	for i in 18: for j in 2: var a := i * 3 + j; ix.append_array([a, a + 1, a + 3, a + 1, a + 4, a + 3])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = n; ar[Mesh.ARRAY_TEX_UV] = u; ar[Mesh.ARRAY_TEX_UV2] = u2; ar[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); m.custom_aabb = AABB(Vector3(-laenge, -laenge, -laenge), Vector3.ONE * laenge * 2.0); return m
# Vorspringende Stelle der Wand zwischen zwei Hoehen, dort haben die Baender Platz zum Wehen
static func windplatz(winkel: float, y_von: float, y_bis: float) -> Vector3:
	var e := Vector3.ZERO; var g := 99.0; var y := y_von
	while y <= y_bis: var o := Vector3(cos(winkel) * 18.0, y, sin(winkel) * 18.0); var r := wandradius(o); y += 0.25; if r < g: g = r; e = Vector3(cos(winkel) * r, o.y, sin(winkel) * r)
	return e
# Baenderbueschel an einem Ort: aus = Richtung vom Fels weg, menge Baender in verschiedenen Laengen, dazu ein Knopf als Halter
static func windbaender(eltern: Node, ort: Vector3, aus: Vector3, menge := 3, saat := 1) -> Node3D:
	var k := Node3D.new(); k.name = "Windband"; eltern.add_child(k); k.position = ort; k.basis = Basis.looking_at(-aus.normalized(), Vector3.UP if absf(aus.normalized().y) < 0.9 else Vector3.RIGHT); var z := RandomNumberGenerator.new(); z.seed = saat
	for i in menge:
		var b := MeshInstance3D.new(); b.mesh = band_netz(z.randf_range(2.6, 4.8), z.randf_range(0.36, 0.56)); b.material_override = material("windband"); b.position = Vector3(0, -0.05 * i, 1.0 - 0.10 * i); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; k.add_child(b); b.set_instance_shader_parameter("farbe", Color(WINDFARBEN[(saat + i) % 5])); b.set_instance_shader_parameter("zufall", z.randf())
	# steckt an einer Stecknadel im Fels
	var na := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.035; cy.bottom_radius = 0.035; cy.height = 1.7; cy.radial_segments = 10; cy.rings = 0; na.mesh = cy; na.material_override = stoff("Stahl"); na.rotation.x = PI / 2; na.position.z = 0.32; k.add_child(na)
	var kn := MeshInstance3D.new(); var c := SphereMesh.new(); c.radius = 0.19; c.height = 0.38; c.radial_segments = 24; c.rings = 12; kn.mesh = c; kn.material_override = stoff(["Koralle", "Gelb", "Petrol", "Creme"][saat % 4]); kn.position.z = 1.22; k.add_child(kn); return k
const GASLICHT := Color("#7fe67a") # so faerbt Gas seine Umgebung
# Schein der Wolken auf Boden, Kruste und Wand: hoechstens anzahl Lichter ohne Schatten. gasschein_setzen(lichter, [[ort, radius, dichte], ...]) alle paar Bilder, die groessten Wolken gewinnen
static func gasschein_bauen(eltern: Node, anzahl := 6) -> Array[OmniLight3D]:
	var l: Array[OmniLight3D] = []
	for i in anzahl: var o := OmniLight3D.new(); o.name = "Gasschein_%d" % i; o.light_color = GASLICHT; o.light_energy = 0.0; o.omni_attenuation = 1.0; o.light_specular = 0.2; o.visible = false; eltern.add_child(o); l.append(o)
	return l
static func gasschein_setzen(lichter: Array[OmniLight3D], wolken: Array) -> void:
	var w := wolken.duplicate(); w.sort_custom(func(a, b): return a[1] * a[2] > b[1] * b[2])
	for i in lichter.size():
		var o := lichter[i]; o.visible = i < w.size() and w[i][2] > 0.02
		if o.visible: o.position = w[i][0] + Vector3(0, 0.3 * w[i][1], 0); o.omni_range = w[i][1] * 2.6 + 1.5; o.light_energy = 3.4 * w[i][2]
# Gaswolken: ein MultiMesh fuer alle. Lage = Mitte, Groesse = Radius in m, Zusatzwert r Zufall, g Dichte, b rosa, a Glimmen
static func gaswolken(eltern: Node, anzahl: int) -> MultiMeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(2, 2); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = anzahl
	var x := MultiMeshInstance3D.new(); x.name = "Gas"; x.multimesh = mm; x.material_override = material("gas"); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; x.custom_aabb = AABB(Vector3(-24, -130, -24), Vector3(48, 200, 48)); eltern.add_child(x); return x
# Muenzen huepfen im Takt (Trommel, Magenknurren), 0 bis 1
static func huepfen_setzen(x: float) -> void: for n in ["fundgrube_boden", "kleinkram", "kleinkram_fern"]: material(n).set_shader_parameter("huepfen", x)
# Weltlage der Magnetpole, damit sich das aufgestellte Metall dorthin neigt. Ohne Magnet: Vector3(0, -999, 0)
static func magnet_setzen(ort: Vector3) -> void: material("metallstachel").set_shader_parameter("magnet", ort)
# Inhalt eines Haufens fuer INSTANCE_CUSTOM.b
const INHALT := {"krempel": 0.25, "metall": 0.5, "fund": 0.75, "feder": 1.0}
# Muenzabdruecke und wandernde Lichtflecken an der Wand, ab Schicht 6. Beim Wechsel der Schicht aufrufen
static func wand_fundgrube(an: bool) -> void: material("wand").set_shader_parameter("abdruecke", 1.0 if an else 0.0); material("wand").set_shader_parameter("lichtflecken", 0.55 if an else 0.0)

# ---------- Schicht 7: Milbenstadt ----------
# Hoehe des Stadtbodens: Marktplatz auf -98, Ringe auf -94, -90, -86. Die Haeuser stehen mit dem Ruecken an der naechsten Stufe, so sieht man vom Markt aus alle Reihen uebereinander. Neun Rampen fuer Treppen
const STADTKANTEN := [9.7, 13.4, 17.0]
const RAMPEN := [[9.7, 0.30], [9.7, 2.45], [9.7, 4.40], [13.4, 1.35], [13.4, 3.45], [13.4, 5.55], [17.0, 0.55], [17.0, 2.65], [17.0, 4.75]] # Kante (Radius), Winkel ab +Z nach +X
static func stadt_hoehe(x: float, y: float) -> float:
	var r := sqrt(x * x + y * y); var h := -98.0
	var u := r + 0.10 * sin(atan2(x, y) * 13.0) + 0.05 * sin(atan2(x, y) * 31.0)
	for k: float in STADTKANTEN: h += 4.0 * smoothstep(k - 0.35, k + 0.35, u)
	for q: Array in RAMPEN:
		var w: float = q[1]; var quer := absf(x * cos(w) - y * sin(w)); var laengs := x * sin(w) + y * cos(w); if quer > 1.3 or laengs < 0.0: continue
		var ho := -98.0 + 4.0 * STADTKANTEN.find(q[0]) + 4.0 * smoothstep(0.0, 1.0, clampf((laengs - q[0] as float + 1.9) / 3.8, 0.0, 1.0)); h = lerpf(ho, h, smoothstep(0.95, 1.3, quer)) if absf(laengs - q[0] as float) < 2.0 else h
	return h + 0.05 * sin(x * 1.3) * sin(y * 1.1)
# Alle 109 Hausplaetze: [Transform3D (Tuer zeigt zur Mitte), Hausform 0..5, Zufall 0..1, haengt an der Wand]
static func stadtplan(saat := 7) -> Array:
	var z := RandomNumberGenerator.new(); z.seed = saat; var e := []; var letzte := -1
	for ring in 4:
		var r: float = [8.15, 11.95, 15.6, 18.0][ring]; var n: int = [17, 25, 33, 35][ring]
		for i in n:
			var w := TAU * (i + 0.5 * (ring % 2)) / n; var frei := true
			for q: Array in RAMPEN: if absf(r - q[0]) < 3.0 and absf(angle_difference(w, q[1])) * r < 2.3: frei = false
			if not frei: continue
			var f := z.randi_range(0, 5); if f == letzte: f = (f + 1 + z.randi_range(0, 3)) % 6
			letzte = f; var x := sin(w) * r; var y := cos(w) * r; e.append([Transform3D(Basis(Vector3.UP, w + PI + z.randf_range(-0.16, 0.16)).scaled(Vector3.ONE * z.randf_range(0.84, 1.0) * (0.86 if ring == 3 else 1.0)), Vector3(x, -98.0 + 4.0 * ring - 0.05, y)), f, z.randf(), false])
	var fehlt := 109 - e.size()
	for i in fehlt: var w := TAU * (i + 0.5) / fehlt; var f: int = [0, 1, 4, 2, 5][z.randi_range(0, 4)]; e.append([Transform3D(Basis(Vector3.UP, w + PI).scaled(Vector3.ONE * z.randf_range(0.70, 0.85)), Vector3(sin(w) * 17.7, -81.4 + 1.1 * sin(i * 2.4) + 3.4 * (i % 2), cos(w) * 17.7)), f, z.randf(), true])
	return e
# Lichtkarte der Stadt: jedes erleuchtete Haus und jede Laterne waermt Boden, Waende und alles ringsum. Einmal mit allen Lichtern, spaeter je neuem Haus nur stadt_licht_dazu
static var _stadtbild: Image; static var _stadtkarte: ImageTexture
static func stadt_licht(orte: Array) -> void: # orte = [[Vector3, Staerke], ...]
	_stadtbild = Image.create(160, 160, false, Image.FORMAT_RGF); _stadtkarte = ImageTexture.create_from_image(_stadtbild)
	for o in orte: _lichtfleck(o[0], o[1])
	_stadtkarte.update(_stadtbild); _tiefe["stadt_karte"] = _stadtkarte
	for m in _mat.values(): if m is ShaderMaterial: m.set_shader_parameter("stadt_karte", _stadtkarte)
static func stadt_licht_dazu(ort: Vector3, staerke := 1.0) -> void: _lichtfleck(ort, staerke); _stadtkarte.update(_stadtbild)
static func _lichtfleck(o: Vector3, k: float) -> void:
	var cx := (o.x + 20.0) * 4.0; var cy := (o.z + 20.0) * 4.0
	for i in range(maxi(0, int(cx) - 17), mini(160, int(cx) + 18)):
		for j in range(maxi(0, int(cy) - 17), mini(160, int(cy) + 18)):
			var d := Vector2(i + 0.5 - cx, j + 0.5 - cy).length() * 0.25; var l := k * maxf(0.0, 1.0 - d / 4.2) / (0.75 + d * d); if l <= 0.0: continue
			var a := _stadtbild.get_pixel(i, j); var su := a.r + l; _stadtbild.set_pixel(i, j, Color(su, lerpf(a.g, o.y, l / su), 0))
static func licht_vor(t: Transform3D) -> Vector3: return t * Vector3(0.3, 0.9, 2.0) # Lichtpunkt vor der Haustuer
# 0 = begraben und kalt, 1 = warmer Weihnachtsmarkt. Weich mit dem Fortschritt der Schicht mitziehen
static func stadt_setzen(s: float, li := {}) -> void:
	var e: Dictionary = TIEFEN[7]; _tiefe.merge({"nabel_glut": (_v3(e.glut) * float(e.glut_kraft)).lerp(Vector3(0.155, 0.095, 0.125), s), "nabel_rest": lerpf(e.rest, 0.22, s), "nabel_ton": _v3(e.ton).lerp(Vector3(0.86, 0.84, 1.0), s)}, true)
	for m in _mat.values(): if m is ShaderMaterial: for q in ["nabel_glut", "nabel_rest", "nabel_ton"]: m.set_shader_parameter(q, _tiefe[q])
	if li.has("laternen"): for o: OmniLight3D in li.laternen: o.light_color = Color(e.laterne).lerp(Color("#ffb878"), s); o.light_energy = lerpf(0.45, 0.75, s)
	if li.has("strahl"): li.strahl.light_energy = lerpf(5.5, 2.1, s); li.strahl.light_color = Color(e.strahl).lerp(Color("#ffd9b0"), s)
# Der Stadtgrund als sauberes Rundnetz (Stufenkanten liegen genau auf den Punkten, keine Zacken). Stoff milben_boden, Karte "sauber" als Wert am Stoff setzen
static func stadt_grund_bauen(eltern: Node) -> MeshInstance3D:
	var rad := PackedFloat32Array(); var r := 0.0
	while r < 19.8:
		rad.append(r); var nah := 9.0; for k: float in STADTKANTEN: nah = minf(nah, absf(r - k))
		r += 0.085 if nah < 0.42 else (0.22 if nah < 2.2 else 0.5)
	var W := 420; var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array(); var e := 0.05
	for q in rad:
		for j in W:
			var w := TAU * j / W; var x := sin(w) * q; var y := cos(w) * q; v.append(Vector3(x, stadt_hoehe(x, y), y)); n.append(Vector3(stadt_hoehe(x - e, y) - stadt_hoehe(x + e, y), 2.0 * e, stadt_hoehe(x, y - e) - stadt_hoehe(x, y + e)).normalized())
	for i in rad.size() - 1:
		for j in W: var a := i * W + j; var b := i * W + (j + 1) % W; var c := a + W; var d := b + W; ix.append_array([a, b, c, b, d, c])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = n; ar[Mesh.ARRAY_INDEX] = ix; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var m := MeshInstance3D.new(); m.name = "Stadtgrund"; m.mesh = am; m.material_override = material("milben_boden"); eltern.add_child(m); return m
# Laternenplaetze: [Transform3D, Ring 0..3]. Auf dem Markt rings um den Brunnen, oben an den Stufenkanten
static func stadtlaternen() -> Array:
	var e := []
	for ring in 4:
		var r: float = [5.6, 10.45, 14.1, 17.15][ring]; var n: int = [8, 14, 18, 14][ring]
		for i in n:
			var w := TAU * (i + 0.5) / n + 0.1 * ring; var frei := true
			for q: Array in RAMPEN: if absf(r - q[0]) < 2.6 and absf(angle_difference(w, q[1])) * r < 1.75: frei = false
			if frei: var o := Vector3(sin(w) * r, 0, cos(w) * r); o.y = stadt_hoehe(o.x, o.z); e.append([Transform3D(Basis(Vector3.UP, w + PI * (0.0 if ring == 0 else 1.0)), o), ring])
	return e
# Feste Ausstattung: Laternen, Treppen, Leitern, Gelaender, Girlanden, Bretter unter den Wandhaeusern, Brunnen, Balkon, Buehne, Marktstaende.
# licht 0..1 schaltet Laternen und Birnen. Rueckgabe: je Name das MultiMeshInstance3D (Zusatzwert r = Licht, g = Staub je Stueck), dazu "laternen" = Plaetze
static func stadt_ausstatten(eltern: Node, licht := 1.0, girlanden := true, staub := 0.0) -> Dictionary:
	var l := {}; var z := RandomNumberGenerator.new(); z.seed = 12; var lat := stadtlaternen()
	var neu := func(n: String, t: Transform3D) -> void:
		if not l.has(n): l[n] = []
		l[n].append(t)
	for q in lat: neu.call("Laterne", q[0])
	for q: Array in RAMPEN: var w: float = q[1]; var r: float = q[0] - 1.9; var o := Vector3(sin(w) * r, 0, cos(w) * r); o.y = -98.0 + 4.0 * STADTKANTEN.find(q[0]); neu.call("Treppe", Transform3D(Basis(Vector3.UP, w + PI), o))
	for ring in 3:
		var k: float = STADTKANTEN[ring]; var n := int(TAU * (k + 0.55) / 2.02)
		for i in n:
			var w := TAU * i / n; var frei := true; for q: Array in RAMPEN: if q[0] == k and absf(angle_difference(w, q[1])) * k < 2.0: frei = false
			if frei: var o := Vector3(sin(w) * (k + 0.55), -94.0 + 4.0 * ring, cos(w) * (k + 0.55)); neu.call("Gelaender", Transform3D(Basis(Vector3.UP, w + PI), o))
		for i in 4: var w := TAU * i / 4.0 + 0.95 + ring * 0.4; var o := Vector3(sin(w) * (k - 0.35), -98.0 + 4.0 * ring, cos(w) * (k - 0.35)); neu.call("Leiter", Transform3D(Basis(Vector3.UP, w + PI), o))
	for h in stadtplan(): if h[3]: neu.call("Wandbrett", h[0])
	neu.call("Brunnen", Transform3D(Basis(), Vector3(0, -98, 0))); neu.call("Balkon", Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, -98, -5.4))); neu.call("Buehne", Transform3D(Basis(Vector3.UP, -1.75), Vector3(5.3, -98, -1.0)))
	for i in 3: var w: float = [1.0, 5.25, 3.9][i]; neu.call("Marktstand", Transform3D(Basis(Vector3.UP, w + PI), Vector3(sin(w) * 5.6, -98, cos(w) * 5.6)))
	if girlanden: # von Laterne zu Laterne, 3 m Stuecke gestreckt
		for i in lat.size() - 1:
			if lat[i][1] != lat[i + 1][1]: continue
			var a: Vector3 = lat[i][0] * Vector3(0, 2.0, 0); var b: Vector3 = lat[i + 1][0] * Vector3(0, 2.0, 0); var d := a.distance_to(b); if d > 6.5: continue
			var x := (b - a) / 3.0; var zz := x.cross(Vector3.UP).normalized(); neu.call("Girlande", Transform3D(Basis(x, Vector3.UP * minf(d / 3.6, 1.2), zz), (a + b) * 0.5))
	var e := {"laternen": lat}
	for n in l:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = netz("milbenstadt_teile", n); mm.instance_count = l[n].size()
		for i in l[n].size(): mm.set_instance_transform(i, l[n][i]); mm.set_instance_custom_data(i, Color(licht, staub, 0, z.randf()))
		var m := MultiMeshInstance3D.new(); m.name = "Stadt" + n; m.multimesh = mm; m.material_override = material("milbenhaus"); eltern.add_child(m); e[n] = m
	return e
# Gewusel fuer alles ueber 300 Milben: ein Band, auf dem kleine Milben in beide Richtungen stroemen. punkte = Weg, boden(x, z) = Hoehe. dichte 0..1
static func gewusel_bauen(eltern: Node, punkte: PackedVector3Array, breite := 1.4, boden := Callable(), dichte := 0.7) -> MeshInstance3D:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array(); var weg := 0.0
	for i in punkte.size():
		var t := (punkte[mini(i + 1, punkte.size() - 1)] - punkte[maxi(i - 1, 0)]); t.y = 0; var s := t.normalized().cross(Vector3.UP); if i > 0: weg += punkte[i].distance_to(punkte[i - 1])
		for k in 4: var p := punkte[i] + s * (k / 3.0 - 0.5) * breite; if boden.is_valid(): p.y = boden.call(p.x, p.z); v.append(p); n.append(Vector3.UP); u.append(Vector2(weg, k / 3.0))
		if i > 0: for k in 3: var a := (i - 1) * 4 + k; ix.append_array([a, a + 4, a + 1, a + 1, a + 4, a + 5])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = n; ar[Mesh.ARRAY_TEX_UV] = u; ar[Mesh.ARRAY_INDEX] = ix; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var m := MeshInstance3D.new(); m.mesh = am; var st: ShaderMaterial = material("milben_gewusel").duplicate(); st.set_shader_parameter("breite", breite); st.set_shader_parameter("dichte", dichte); m.material_override = st; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; eltern.add_child(m); return m
# Schicht 15: Buehnenlicht der Hauptbuehne. Ort = Fuss der Buehne. Warmes Flutlicht auf die Tanzflaeche, zwei Farbstrahler mit Lichtkegeln am Dach, ein Schein auf die Menge davor
static var _festlicht: Node3D
static func festlicht_bauen(eltern: Node, ort: Vector3) -> Node3D:
	var k := Node3D.new(); k.name = "Festlicht"; k.position = ort; eltern.add_child(k); _festlicht = k
	for d in [["Flut", Vector3(0, 5.3, 1.2), "#ffc27a", 7.5], ["Menge", Vector3(0, 4.2, 6.0), "#ff9a78", 11.0]]:
		var o := OmniLight3D.new(); o.name = d[0]; o.position = d[1]; o.light_color = Color(d[2]); o.omni_range = d[3]; o.omni_attenuation = 1.1; o.light_specular = 0.3; k.add_child(o)
	for i in 4:
		var s := SpotLight3D.new(); s.name = "Strahler_%d" % i; s.position = Vector3([-3.6, -1.3, 1.3, 3.6][i], 6.0, 2.5); s.light_color = Color(["#ff5fa8", "#ffc85a", "#54d8c8", "#a878ff"][i]); s.spot_range = 17.0; s.spot_angle = 13.0; s.spot_attenuation = 0.8; s.light_specular = 0.2; k.add_child(s)
		var c := MeshInstance3D.new(); c.name = "Kegel"; var cm := CylinderMesh.new(); cm.top_radius = 0.10; cm.bottom_radius = 2.4; cm.height = 11.0; cm.radial_segments = 28; cm.rings = 1; cm.cap_top = false; cm.cap_bottom = false; c.mesh = cm; c.position.z = -5.5; c.rotation.x = PI * 0.5
		c.material_override = shader_material("festkegel", {"farbe": s.light_color}); c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.add_child(c)
	return k
# abend und aus wie abend_setzen, takt = laufende Schlaege (die Strahler schwenken weich mit). Bei Tag kaum zu sehen, nachts kraeftig
static func festlicht_setzen(abend: float, aus: float, takt: float) -> void:
	if not is_instance_valid(_festlicht): return
	var an := 1.0 - aus; var w := smoothstep(0.05, 0.6, abend); (_festlicht.get_node("Flut") as OmniLight3D).light_energy = an * lerpf(1.6, 3.4, w); (_festlicht.get_node("Menge") as OmniLight3D).light_energy = an * lerpf(0.3, 1.4, w)
	for i in 4:
		var s := _festlicht.get_node("Strahler_%d" % i) as SpotLight3D; s.light_energy = an * lerpf(0.0, 9.0, w); s.rotation = Vector3(-0.34 + 0.16 * sin(takt * 0.39 + i * 1.7), PI + [0.35, 0.12, -0.12, -0.35][i] + 0.35 * sin(takt * 0.26 + i * 2.3), 0)
		((s.get_node("Kegel") as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("kraft", an * w)
# Der Mond: Kugel mit Schein. Danach mond_setzen(knoten, kraft 0..1)
static func mond_bauen(eltern: Node, radius := 1.5) -> Node3D:
	var k := Node3D.new(); k.name = "Mondkugel"; eltern.add_child(k); var c := MeshInstance3D.new(); c.name = "Kugel"; var s := SphereMesh.new(); s.radius = radius; s.height = radius * 2.0; s.radial_segments = 48; s.rings = 24; c.mesh = s; c.material_override = material("mondlicht"); c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; k.add_child(c)
	schein_bauen(k, radius * 9.0, Color("#ffd9a0")); return k
static func mond_setzen(k: Node3D, kraft: float) -> void:
	(material("mondlicht") as ShaderMaterial).set_shader_parameter("kraft", kraft); ((k.get_node("Schein") as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("kraft", kraft)
# Weicher Schein, schaut immer zur Kamera
static func schein_bauen(eltern: Node, breit: float, farbe: Color) -> MeshInstance3D:
	var h := MeshInstance3D.new(); h.name = "Schein"; var q := QuadMesh.new(); q.size = Vector2.ONE; h.mesh = q; h.scale = Vector3.ONE * breit; h.custom_aabb = AABB(Vector3.ONE * -0.7, Vector3.ONE * 1.4); h.material_override = shader_material("mondhof", {"farbe": farbe}); h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; eltern.add_child(h); return h
# Feuerwerk: vier Bilder (0 Milbe, 1 Herz, 2 Rocko, 3 Fussel) aus weichen Punkten mit Nachzug, ein Zeichenaufruf. knoten.position = Mitte. Je Bild feuerwerk_setzen(knoten, lauf 0..1), Dauer etwa 3.4 s
const FEUERWERK := [["#ffb25c", "#ff7a4a", "#fff0c0"], ["#ff3f7c", "#ff7fa8", "#ffc4d8"], ["#4fb8ff", "#ff5fc0", "#ffe58a"], ["#86f078", "#3fd8c4", "#ffe27a"]]
static func feuerwerk_bauen(eltern: Node, nr: int, weit := 7.5, zug := 5) -> MultiMeshInstance3D:
	var pk := feuerwerk_bild(nr); var n := pk.size(); var q := QuadMesh.new(); q.size = Vector2.ONE; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = n * zug
	for i in n: for z in zug: var j := i * zug + z; mm.set_instance_transform(j, Transform3D.IDENTITY); mm.set_instance_color(j, Color(FEUERWERK[nr][int(pk[i].z)])); mm.set_instance_custom_data(j, Color(pk[i].x, pk[i].y, float(z) / zug, fposmod(i * 0.618, 1.0)))
	var x := MultiMeshInstance3D.new(); x.name = "Feuerwerk"; x.multimesh = mm; x.material_override = shader_material("funkenblume", {"weit": weit, "punkt": weit * 0.075}); x.custom_aabb = AABB(Vector3.ONE * -weit * 1.8, Vector3.ONE * weit * 3.6); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; eltern.add_child(x); return x
static func feuerwerk_setzen(k: MultiMeshInstance3D, lauf: float) -> void: (k.material_override as ShaderMaterial).set_shader_parameter("lauf", lauf); k.visible = lauf > 0.0 and lauf < 1.0
# x, y im Bild von -1 bis 1, z = Farbe 0..2
static func feuerwerk_bild(nr: int) -> PackedVector3Array:
	var l := PackedVector3Array(); var kreis := func(m: Vector2, rx: float, ry: float, n: int, f: int, von := 0.0, bis := TAU) -> void: for q in n: var a := lerpf(von, bis, float(q) / n); l.append(Vector3(m.x + cos(a) * rx, m.y + sin(a) * ry, f))
	var zug := func(p: Array, n: int, f: int) -> void:
		var g := 0.0; for i in p.size() - 1: g += (p[i + 1] as Vector2).distance_to(p[i])
		for q in n:
			var w := g * q / maxf(1, n - 1)
			for i in p.size() - 1:
				var d: float = (p[i + 1] as Vector2).distance_to(p[i])
				if w <= d + 0.0001 or i == p.size() - 2:
					var o: Vector2 = (p[i] as Vector2).lerp(p[i + 1], minf(1.0, w / d)); l.append(Vector3(o.x, o.y, f)); break
				w -= d
	match nr:
		0:
			kreis.call(Vector2(0, -0.12), 0.62, 0.50, 46, 0); kreis.call(Vector2(0, -0.12), 0.42, 0.33, 14, 1)
			for s: float in [-1.0, 1.0]:
				kreis.call(Vector2(0.23 * s, 0.06), 0.13, 0.16, 13, 2); l.append(Vector3(0.20 * s, 0.05, 2))
				for b in 3: zug.call([Vector2(0.56 * s, -0.10 - 0.17 * b), Vector2(0.78 * s, 0.02 - 0.22 * b), Vector2(0.95 * s, -0.14 - 0.30 * b)], 7, 1)
				zug.call([Vector2(0.18 * s, 0.38), Vector2(0.28 * s, 0.64), Vector2(0.46 * s, 0.82)], 7, 1); l.append(Vector3(0.50 * s, 0.86, 2))
			kreis.call(Vector2(0, -0.14), 0.22, 0.16, 9, 2, PI * 1.12, PI * 1.92)
		1:
			for r: float in [1.0, 0.68, 0.36]: for q in int(64 * r): var a := q * TAU / int(64 * r); l.append(Vector3(16.0 * pow(sin(a), 3.0) / 17.0 * r, (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 17.0 * r, 0 if r > 0.9 else 1 if r > 0.5 else 2))
		2: # Rocko: Gesicht mit Tolle und Sonnenbrille
			kreis.call(Vector2(0, -0.22), 0.46, 0.58, 30, 2, PI * 1.0 - 0.15, PI * 2.0 + 0.15)
			zug.call([Vector2(-0.46, -0.1), Vector2(-0.52, 0.25), Vector2(-0.42, 0.52), Vector2(-0.10, 0.62), Vector2(0.20, 0.60), Vector2(0.48, 0.74), Vector2(0.72, 0.98), Vector2(0.30, 1.0), Vector2(-0.10, 0.96), Vector2(-0.48, 0.80), Vector2(-0.62, 0.50), Vector2(-0.52, 0.25)], 58, 1); zug.call([Vector2(0.46, -0.1), Vector2(0.50, 0.30), Vector2(0.40, 0.56)], 11, 1)
			for s: float in [-1.0, 1.0]: zug.call([Vector2(0.06 * s, 0.10), Vector2(0.40 * s, 0.13), Vector2(0.34 * s, -0.12), Vector2(0.12 * s, -0.12), Vector2(0.06 * s, 0.10)], 20, 0)
			zug.call([Vector2(-0.06, 0.07), Vector2(0.06, 0.07)], 3, 0); kreis.call(Vector2(0.02, -0.34), 0.24, 0.17, 13, 2, PI * 1.05, PI * 1.95)
		_:
			for q in 150: var a := q * 0.31; l.append(Vector3(cos(a) * (0.10 + 0.72 * q / 150.0) + cos(a * 5.3) * 0.12, sin(a) * (0.10 + 0.72 * q / 150.0) + sin(a * 5.3) * 0.12, q % 3))
	return l
# Warmes Licht der Spiegelbirnen in Rockos Garderobe (Knoten der geladenen garderobe.glb)
static func garderobe_licht(k: Node3D) -> void:
	for d in [[Vector3(1.2, 1.8, -1.1), "#ffc88a", 1.5, 4.2], [Vector3(-1.2, 2.3, 0.6), "#ff9f7a", 0.6, 4.0]]:
		var o := OmniLight3D.new(); o.position = d[0]; o.light_color = Color(d[1]); o.light_energy = d[2]; o.omni_range = d[3]; o.omni_attenuation = 1.2; o.light_specular = 0.25; k.add_child(o)
