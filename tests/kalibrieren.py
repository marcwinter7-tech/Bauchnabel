"""Stimmt Preise, Mengen, Werte und Haerte ab Schicht 2 neu ab, damit jede Schicht "soll_minuten" dauert.
Aufruf: python3 tests/kalibrieren.py daten/balancing.json neu.json   (danach simulation.py laufen lassen)
Noetig, sobald Upgrades dazukommen oder ihre Wirkung sich aendert. Schicht 1 bleibt unberuehrt."""
import json,sys
from simulation import *
NIESZEIT=(100,360) # Sekunden nach dem Nieser, zu denen die beiden Nieserknoepfe bezahlbar sein sollen
def kalibrieren(D):
    LL={l["nr"]:l for l in D["schichten"]}
    O=D["start"]["objekte"];ges=sum((o["fussel"]+o.get("laesst_fallen_fussel",0))*o["anzahl"] for o in O.values())
    LL[1]["masse"]=round(ges*D["start"]["durchbruch_anteil"]);LL[1]["wert"]=1.45;LL[1]["haerte"]=4.0
    U=D["upgrades"]
    def kal(s,nr):
        l=LL[nr];v=LL[nr-1]
        if l.get("gemessen"):return s.schicht(nr,True) # im Spiel abgestimmt, Werte und Preise bleiben
        neu=[u for u in U if u["schicht"]==nr and not u.get("nach_nieser")]
        gr=[];seen={}
        for u in neu:
            g=u.get("wahlgruppe")
            if g and g in seen:gr[seen[g]].append(u);continue
            if g:seen[g]=len(gr)
            gr.append([u])
        # Haerte: mit neuem Werkzeug und Stufen soll Loesen etwa so lange dauern wie Saugen
        G=dict(s.G)
        for w in gr[0][0]["wirkung"]:
            if w["op"]=="mal" and w["wert"]=="loesekraft":G["loesekraft"]*=w["je_stufe"]
        S=G["saugkraft"]*G["groesse"]*s.R["saug_nutzen"]
        rest_w=sum(1 for g in gr[1:] if any(w["wert"]=="loesekraft" for w in g[0]["wirkung"]+g[0].get("modell",[])))
        l["haerte"]=rund(max(0.01,(1.3 if rest_w>1 else .8 if rest_w else .4)/S*G["loesekraft"]*s.R["loese_je_kraft"]/l["fest_anteil"])*100)/100
        l["wert"]=v["wert"]*1.1
        if s.log and s.log[-1][0]!="N" and hasattr(s,"_ende"):
            e=s.ein(l,G);l["wert"]*=min(8,max(1,s._ende*0.9/e))
        l["wert"]=float(f"{l['wert']:.3g}")
        d=l["soll_minuten"]*60;n=len(gr)
        if nr==3: # Pfefferkanone zuletzt
            pass
        sl=[(d*(0.035+0.87*(i/(n-1))**(1.2 if n>11 else 1.05)),g) for i,g in enumerate(gr)]
        for u in neu:u["preis"]=1e200 # erst kaufbar, wenn der Preis feststeht
        s._letzt=0;s._abstand=d*0.87/(n-1)
        m=s.merken();s.kalib_a=True;s.schicht(nr,True,dauer=d,slots=sl);s.kalib_a=False;m["kalib_a"]=False
        # frei nachspielen: letzter Knopf soll bei 88 % der Schicht fallen, danach Masse messen
        ids={u["id"] for u in neu};c=1.0;roh={u["id"]:u["preis"] for u in neu};lo,hi=None,None
        for it in range(7):
            for u in neu:u["preis"]=rund(roh[u["id"]]*(1+(c-1)*min(1,1 if u is not gr[0][0] else .3)))
            s.zurueck(m);s.nplan=[];s.schicht(nr,True,dauer=d,slots=None)
            k=[x[0] for x in s.kaeufe if x[1] in ids and x[2]]
            soll=len(gr)-sum(1 for g in gr if g[0].get("stufen_je_schicht"))
            z=(max(k)-m["t"])/d if len(k)>=soll else 2
            if .88<=z<=.95:break
            if z<.88:lo=c;c=(c*(.92/max(z,.3))**1.3) if hi is None else (lo*hi)**.5
            else:hi=c;c=c*.7 if lo is None else (lo*hi)**.5
    s=Spiel(D,kalib=True)
    # erster Nieser legt die Geldbasis fest
    alt=s.niesen
    for u in U:
        if u.get("nach_nieser"):u["preis"]=1e200
    def niesen():
        if not hasattr(s,"_b"):
            D["nieswurz"]["geld_basis"]=rund(s.lauf_geld);s._b=1
        alt()
        s.nplan=[(s.t+a,u) for a,u in zip(NIESZEIT,[u for u in U if u.get("nach_nieser")==s.nz])]
    s.niesen=niesen
    s.alles(kal)
    return s
if __name__=="__main__":
    D=json.load(open(sys.argv[1]));s=kalibrieren(D)
    json.dump(D,open(sys.argv[2],"w"),ensure_ascii=False,indent=1)
    print(f"normal, allein: {s.t/3600:.2f} h")
