#!/usr/bin/env python3
"""Bildet src/welt/hand.gdshader und pfropf.gdshader neu aus haut.gdshader und fussel.gdshader.
Aufrufen, wenn sich eine der beiden Vorlagen geändert hat: python3 werkzeuge/ableger.py
Die Bewegung selbst steht in den Ablegern zwischen den Marken und bleibt erhalten."""
import pathlib
W = pathlib.Path(__file__).resolve().parent.parent
ANFANG, ENDE = "// >>> Bewegung\n", "// <<< Bewegung\n"

def bewegung(ziel):
    t = (W / "src/welt" / ziel).read_text()
    return t[t.index(ANFANG):t.index(ENDE) + len(ENDE)]

def eins(t, alt, neu):
    assert t.count(alt) >= 1, "Vorlage geändert, nicht gefunden: " + alt[:60]
    return t.replace(alt, neu, 1)

def vorlage(name):
    t = (W / "assets/shader" / name).read_text().replace('#include "', '#include "res://assets/shader/')
    return eins(t, "shader_type spatial;", "shader_type spatial;\n// Ableger von assets/shader/%s, gebildet von werkzeuge/ableger.py" % name)

def hand():
    b = bewegung("hand.gdshader"); t = vorlage("haut.gdshader")
    t = t[:t.index("void vertex()")] + b + t[t.index("void fragment()"):]
    t = eins(t, "if (objekt) irr = mix(", "irr = irr * 1.3 + vec3(.20, .145, .125) * (.65 - .35 * N.y) * vc.r; if (objekt) irr = mix(")  # Widerschein vom Boden
    (W / "src/welt/hand.gdshader").write_text(t)

def pfropf():
    b = bewegung("pfropf.gdshader"); t = vorlage("fussel.gdshader")
    t = eins(t, "void vertex()", b + "void vertex()")
    t = eins(t, "\twp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; vl = COLOR.a;", "\tverforme(VERTEX, NORMAL);\n\twp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; vl = COLOR.a;")
    (W / "src/welt/pfropf.gdshader").write_text(t)

hand(); pfropf()
