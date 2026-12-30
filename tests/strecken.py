"""Macht das Spiel ab einer Schicht laenger oder kuerzer, ohne dass Preise neu abgestimmt werden muessen.
Aufruf: python3 strecken.py balancing.json 1.25 [ab_schicht=4] [ziel.json]
Menge und Teilgroesse mal f, Wert und Haerte durch f: Das Geld je Schicht bleibt gleich, nur der Weg zum Durchbruch wird laenger.
Ohne Zieldatei wird nur gerechnet, nichts geschrieben."""
import copy,json,os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from simulation import Spiel
def strecken(D,f,ab=4):
    D=copy.deepcopy(D)
    for l in D["schichten"]:
        if l["nr"]>=ab:
            l["masse"]*=f;l["flocke_fussel"]*=f;l["wert"]/=f;l["haerte"]/=f
    return D
if __name__=="__main__":
    D=json.load(open(sys.argv[1]));f=float(sys.argv[2]);ab=int(sys.argv[3]) if len(sys.argv)>3 else 4
    E=strecken(D,f,ab)
    for name,k in(("normal",1.0),("geübt",1.35),("langsam",.65)):
        s=Spiel(E,koennen=k);s.alles();print(f"{name}: {s.t/3600:.1f} Stunden")
    if len(sys.argv)>4:json.dump(E,open(sys.argv[4],"w"),ensure_ascii=False,indent=1);print("geschrieben:",sys.argv[4])
