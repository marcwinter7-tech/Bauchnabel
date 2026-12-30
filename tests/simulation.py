"""Rechnet das ganze Spiel durch (etwa 15 Stunden Spielzeit in Sekunden).
Aufruf: python3 tests/simulation.py daten/balancing.json"""
import json,sys,math,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import simulation_start
class Spiel:
    def __init__(s,D,koennen=1.0,spieler=1,ohne=(),nieser=True,laeufe=None,kalib=False,fokus=None):
        s.D=D;s.k=koennen;s.n=spieler;s.ohne=set(ohne);s.kalib=kalib
        s.R=D["rechenmodell"];s.L={l["nr"]:l for l in D["schichten"]}
        s.U=[u for u in D["upgrades"] if u["zweig"] not in s.ohne or u["art"]=="pflicht"]
        if s.ohne: # Grundwerkzeuge braucht jeder, sonst geht es nicht weiter
            s.U=[u for u in D["upgrades"] if u["zweig"] not in s.ohne or u.get("noetig")]
        s.st={};s.t=0.;s.geld=0.;s.lauf_geld=0.;s.H=0.;s.tief=1;s.nw=set();s.log=[];s.kaeufe=[]
        s.hoch={};s.tl=0.;s.kalib_a=False;s.nz=0;s.fokus=fokus;s.laeufe=laeufe or D["laeufe"];s.nieser=nieser;s.milben=0.;s.haeuser=0;s.ges=0.;s.helf=0.;s.neu()
    # --- Werte
    def neu(s):
        G=dict(s.D["grundwerte"]);G.update(s.D["muehle"]);G["weg"]=1.0
        for u in s.U:
            n=s.st.get(u["id"],0)
            if not n:continue
            mm=s.D["meilensteine"]
            if u.get("stufen_je_schicht") and u["id"] in mm["fuer"]:
                w=u["wirkung"][0];G[w["wert"]]*=mm["mal"]**(n//mm["alle"])
            sp=u.get("je_stufe_spaet")
            if sp: w=u["wirkung"][0];g=min(n,u["stufen"]);G[w["wert"]]*=w["je_stufe"]**g*sp**(n-g);continue
            for w in u["wirkung"]+u.get("modell",[]):
                if w["op"]=="mal":G[w["wert"]]=G.get(w["wert"],1)*w["je_stufe"]**n
                elif w["op"]=="plus":G[w["wert"]]=G.get(w["wert"],0)+w["je_stufe"]*n
        for x in s.D["nieswurz"]["knoten"]:
            if x["id"] in s.nw:
                for w in x["modell"]:
                    if w["op"]=="mal":G[w["wert"]]=G.get(w["wert"],1)*w["je_stufe"]
                    else:G[w["wert"]]=G.get(w["wert"],0)+w["je_stufe"]
        s.G=G;return G
    def rate(s,l,G=None):
        """Fusseln je Sekunde (Spieler, Helfer) und Geld je Fussel"""
        G=G or s.G;R=s.R
        g=G["groesse"];T=G["tank"]*g
        k=s.stufe(G)
        S=G["saugkraft"]*g*R["saug_nutzen"]
        a=[1/S,l["fest_anteil"]*l["haerte"]/(G["loesekraft"]*R["loese_je_kraft"]),1/(G["schussrate"]*g*1.3**k),
           (R["runde_fest_s"]+l["weg_m"]*G["weg"]/G["lauftempo"])/T,0 if "selbstpresser" in s.st or not k else R["press_s"]/T]
        f=l.get("modell_tempo",1) # im Spiel gemessen: so viel schneller als gerechnet geht alles ausser dem Loesen
        a=[a[0]/f,a[1]]+[x/f for x in a[2:]]
        s.teile=a;s.T=T;tz=sum(a)
        u=s.k*R["wirkzeit"]/tz
        voll=R["schwung_tank_anteil"]*T/max(.5,G["schwung_je_fussel"]/s.D["muehle"]["schwung_je_fussel"]); m=min(1,T/voll)/2 if T<=voll else 1-voll/2/T
        wert=l["wert"]*G["preis"]*D_f(s.D,k)*(1+G["gold_bonus"])*(1+G["funde_bonus"])*(1+s.D['nieswurz']['bonus_je_hatschi']*s.H)
        M=s.D["milben"];ro=G["helfer_anteil"]*G["helfer_tempo"]
        # Bis zur Milbenpfeife zaehlen nur die Roboter (Anteil eurer Saugkraft). Danach fahren sie die Milben: ein Volk, das langsamer waechst als euer Tank
        h=M["anteil"]*T**M["tank_hoch"]*s.milben**M["hoch"]*G["milben_leistung"]**M["leistung_hoch"]*(1+ro) if s.milben else ro*S
        zus=1+s.R["koop_nutzen"]*(s.n-1)
        r=1+G["rausch_bonus"]*G["rausch_x"]
        schw=1+G["schwung_bonus_max"]*m*G["schwung_x"]
        p=l.get("modell_leistung",1);wert*=l.get("modell_geld",1) # im Spiel gemessen: so viel weniger raeumt und verdient man dort als gerechnet
        return p*u*zus*r**.4,p*min(h*s.n**.9,3*u*zus),wert*r**.6,schw
    def stufe(s,G): return int(min(G["fusionsstufe"],max(0,math.log10(G["tank"]*G["groesse"])/2)))
    def ein(s,l,G=None):
        u,h,w,sch=s.rate(l,G);return (u*sch+h)*w
    # --- Kaufen
    def preis(s,u):
        n=s.st.get(u["id"],0);rab=s.D["nieswurz"]["rueckkauf"] if n<s.hoch.get(u["id"],0) else 1
        g=u["stufen"]-1 if "preis_faktor_spaet" in u else n
        A=s.D["angebot"]
        if u.get("stufen_je_schicht"): rab*=s.D["ueberstufen"]["preis_faktor"]**max(0,n+1-s.deckel(u))
        if u["stufen"]==1 and not u.get("stufen_je_schicht") and not s.kalib_a: rab*=0.5**max(0,(s.t-s.tl-A["wartezeit_s"])/A["halbierung_s"])
        return rab*u["preis"]*u["preis_faktor"]**min(n,g)*u.get("preis_faktor_spaet",1)**max(0,n-g)*(1+s.D["koop"]["preis_je_zusatzspieler"]*(s.n-1))
    def deckel(s,u): return u["stufen"]+u.get("stufen_je_schicht",0)*max(0,s.tief-u["schicht"])+u.get("stufen_je_nieser",0)*s.nz
    def kaufe(s,u,gratis=False):
        p=s.preis(u)
        s.geld-=0 if gratis else p
        s.st[u["id"]]=s.st.get(u["id"],0)+1
        s.hoch[u["id"]]=max(s.hoch.get(u["id"],0),s.st[u["id"]])
        einmal=not u.get("stufen_je_schicht") and u["stufen"]==1
        if einmal:s.tl=s.t
        s.t+=(5 if einmal else 0.2)/s.k/s.n
        s.kaeufe.append((s.t,u["id"],einmal,p));s.neu()
    def offen(s,einmal):
        wahl={u.get("wahlgruppe") for u in s.U if s.st.get(u["id"]) and u.get("wahlgruppe")}
        r=[]
        for u in s.U:
            e=u["stufen"]==1 and not u.get("stufen_je_schicht")
            if e!=einmal or u["schicht"]>s.tief or u.get("nach_nieser",0)>s.nz:continue
            if s.st.get(u["id"],0)>=s.deckel(u) and not u.get("stufen_je_schicht"):continue
            if e and u.get("wahlgruppe") in wahl:continue
            if any(b not in s.st for b in u["braucht"]):continue
            r.append(u)
        return r
    def wunsch(s,u): # wer einen Lieblingszweig hat, kauft dessen Knoepfe zuerst
        return (0 if u.get("noetig") else 1 if u["zweig"]==s.fokus else 2 if s.fokus else 0,s.preis(u))
    def stufen_kaufen(s,l,anteil=1.0):
        ruecklage=0
        for _ in range(400):
            alt=s.ein(l);best=None;ziel=s.offen(True)
            for u in s.offen(False):
                p=s.preis(u)
                if p>s.geld*anteil:continue
                G=dict(s.G)
                for w in u["wirkung"]:
                    if w["op"]=="mal":G[w["wert"]]=G.get(w["wert"],1)*w["je_stufe"]
                    else:G[w["wert"]]=G.get(w["wert"],0)+w["je_stufe"]
                g=s.ein(l,G)-alt; 
                if u["id"]=="milbenhaeuser":g=alt*.03
                if g<=0:continue
                z=p/g
                if z<s.R["rueckzahl_s"] and (best is None or z<best[0]):best=(z,u)
            if not best:return
            s.kaufe(best[1])
    # --- Ablauf
    def erste_schicht(s):
        r=simulation_start.lauf(s.D,koennen=s.k,spieler=s.n)
        s.st=dict(r["st"]);s.hoch=dict(s.st);s.t=r["t"]*60+s.R["durchbruch_s"];s.geld=r["rest"];s.lauf_geld=s.ges=r["verdient"]
        for x in s.st:s.kaeufe.append((s.t,x,True,0))
        s.neu();s.log.append((1,True,s.t,s.t))
    def schicht(s,nr,erst,dauer=None,slots=None):
        if nr==1 and erst:return s.erste_schicht()
        l=s.L[nr];t0=s.t
        if not erst:l=dict(l,fest_anteil=l["fest_anteil"]*s.D["nieswurz"]["alt_fest"],masse=l["masse"]*s.D["nieswurz"]["alt_menge"],wert=l["wert"]*s.D["nieswurz"]["alt_wert"])
        mf=1+s.D["koop"]["menge_je_zusatzspieler"]*(s.n-1)
        rest=(l["masse"]*mf) if dauer is None else 1e300
        if erst:s.tief=max(s.tief,nr)
        weg=0.;plan=list(slots or [])
        s.t+= (s.R["durchbruch_s"] if erst else 8)/2
        while rest>0:
            dt=1.0 if s.t-t0<60 else 2.0
            u,h,w,sch=s.rate(l)
            x=min(rest,(u+h)*dt);dt=x/(u+h) if x<(u+h)*dt else dt
            g=(u*sch+h)*w*dt;s.geld+=g;s.lauf_geld+=g;s.ges+=g;s.helf+=h*w*dt
            mu=1.0
            if dauer is None and erst and not s.offen(True): # alle Knoepfe da: Schicht wird muerbe
                Q=s.D["muerbe"];mu=2**min(12,max(0,(s.t-s.tl-Q["wartezeit_s"])/Q["verdopplung_s"]))
            rest-=x*mu;weg+=x;s.t+=dt
            if nr==7 and erst: # jedes befreite Haus gibt fuer immer etwas mehr Platz
                H=s.D["milben"]["haeuser_hoechstens"];s.haeuser=max(s.haeuser,int(H*min(1,(s.t-t0)/dauer if dauer else 1-rest/(l["masse"]*mf))))
            pl=s.G["milben_platz"]*(1+s.D["milben"]["platz_je_haus"]*s.haeuser)
            if pl: s.milben=min(pl,max(s.D["milben"]["start"],s.milben)*(1+dt/s.D["milben"]["verdopplung_s"]*s.G["milben_wachstum"]*.69))
            np=getattr(s,"nplan",None)
            if np and s.t>=np[0][0]: # Kalibrieren: Nieserknopf kostet, was man jetzt gerade hat
                v=np.pop(0)[1];v["preis"]=rund(s.geld*0.9);s.kaufe(v)
            if plan: # Kalibrieren: Preis so setzen, dass der Kauf jetzt genau passt
                s.stufen_kaufen(l,0.3)
                if s.t-t0>=plan[0][0]+90 and s.geld*0.93<s._letzt*1.05: s._letzt=s.geld*0.8 # nicht ewig warten
                if s.t-t0>=plan[0][0] and s.geld*0.93>=s._letzt*1.05:
                    _,ui=plan.pop(0);pr=max(rund(min(s.geld*(0.92 if s._letzt else 0.7),1.1*s.ein(l)*s._abstand)),rund(s._letzt*1.05) if s._letzt else 0)
                    if ui[0].get("stufen_je_schicht"):pr=rund(pr*0.25)
                    else:s._letzt=pr
                    for v in ui:v["preis"]=pr
                    s.kaufe(ui[0])
            else:
                e=sorted(s.offen(True),key=s.wunsch)
                while e and s.preis(e[0])<=s.geld:
                    s.kaufe(e[0]);e=sorted(s.offen(True),key=s.wunsch)
                s.stufen_kaufen(l,0.3 if e else 1.0)
            s.rasieren(l,erst,t0)
            if dauer is not None and s.t-t0>=dauer-s.R["durchbruch_s"]/2 and not plan:break
            if not erst and s.t-t0>s.R["wiederbesuch_max_s"]:break
            if s.t-t0>6*3600:raise SystemExit(f"Schicht {nr} dauert zu lange")
        if dauer is not None:l["masse"]=rund(weg)
        s._ende=s.ein(l)
        s.t+=(s.R["durchbruch_s"] if erst else 8)/2
        if not erst and s.t-t0<s.R["wiederbesuch_min_s"]:s.t=t0+s.R["wiederbesuch_min_s"]
        s.log.append((nr,erst,s.t-t0,s.t))
    def rasieren(s,l,erst,t0):
        """Glatte Haut: einmal je Runde den ganzen Bauch rasieren. Zahlt feste Sekunden der besten Einnahmen, die man je hatte, kostet Zeit, bringt keinen Fortschritt."""
        Q=s.D.get("glattrasur");o=getattr(s,"rasur_offen",1.0)
        if not Q or s.kalib:return
        u,h,w,sch=s.rate(l);bez=(u*sch+h)*w;s.beste=max(getattr(s,"beste",0),bez)
        if "rasierhobel" not in s.st or l["nr"]>10 or o<=0 or getattr(s,"rasur_nie",False):return
        ab=getattr(s,"rasur_ab",20)
        if (erst or getattr(s,"rasur_warten",False)) and (not erst or s.t-t0<ab):return
        z=(Q["arbeit_s"]*o+Q["weg_s"])/s.k/(1+(s.n-1)*.8);g=s.beste*(Q["sekunden_wert"]+Q["sekunden_abschluss"])*o
        s.geld+=g+h*w*z;s.lauf_geld+=g+h*w*z;s.ges+=g;s.t+=z;s.rasur_offen=0.
        s.rasurlog=getattr(s,"rasurlog",[])+[(l["nr"],round(s.t/60),z,g/bez)]
    def niesen(s):
        if hasattr(s,"rasurlog"):s.rasur_offen=s.D["glattrasur"]["nachwuchs"] # was einmal glatt war, bleibt glatt, nur ein Teil waechst nach
        N=s.D["nieswurz"]
        # Es zaehlt die beste Runde: Wer dieselbe Runde wiederholt, bekommt nur einen Hatschi
        soll=math.floor(N["basis"]*(s.lauf_geld/N["geld_basis"]/(1+s.D["koop"]["preis_je_zusatzspieler"]*(s.n-1)))**N["hoch"])
        h=max(1,soll-s.H)
        s.nz+=1;s.H+=h;s.frei=getattr(s,"frei",0)+h
        for x in sorted(N["knoten"],key=lambda x:x["preis"]):
            if x["id"] not in s.nw and x["preis"]<=s.frei:s.frei-=x["preis"];s.nw.add(x["id"])
        s.st={k:v for k,v in s.st.items() if not any(u["id"]==k and (u.get("stufen_je_schicht") is not None) for u in s.D["upgrades"])}
        s.neu();a=int(s.G.get("startstufen",0))
        for u in s.U:
            if u.get("stufen_je_schicht") and a and u["schicht"]<=s.tief:s.st[u["id"]]=min(a,s.deckel(u))
        s.nieslog=getattr(s,"nieslog",[])+[(h,s.H,len(s.nw),s.lauf_geld)];s.geld=N.get("umzugsgeld",{}).get(str(s.laeufe[min(s.nz,len(s.laeufe)-1)][0]),0) # Startgeld beim neuen Riesen, zaehlt nicht fuer Hatschis
        s.lauf_geld=0;s.milben*=.5;s.t+=s.R["nieser_s"];s.neu();s.log.append(("N",h,s.H,s.t))
    def merken(s):
        import copy
        return {k:copy.copy(v) for k,v in s.__dict__.items() if k not in("D","R","L","U","niesen")}
    def zurueck(s,m):
        import copy
        for k,v in m.items():setattr(s,k,copy.copy(v))
        s.neu()
    def alles(s,kal=None):
        s._letzt=0
        for i,(riese,ziel) in enumerate(s.laeufe):
            erste={1:1,2:11,3:17}[riese]
            if kal and i and erste<=s.tief: # alte Schichten erst mit gesetzten Nieserpreisen, dann noch einmal frei
                merk=s.merken()
                for nr in range(erste,s.tief+1):s.schicht(nr,False)
                for _,v in s.nplan:v["preis"]=rund(s.geld*0.9)
                s.zurueck(merk);s.nplan=[]
            for nr in range(erste,ziel+1):
                erst=nr>s.tief or (nr==1 and i==0)
                if kal and erst and nr>1:kal(s,nr)
                else:s.schicht(nr,erst)
            if i<len(s.laeufe)-1:s.niesen()
        return s
def D_f(D,k):return D["fusion"]["wert_faktor"]**k
def rund(x):
    if x<=0:return 0
    e=math.floor(math.log10(x));q=10**(e-1);return int(round(x/q)*q) if e>=1 else round(x)
def hms(t):return f"{int(t//3600)}:{int(t%3600//60):02d}"
# --- Auswertung
def zeile(D,name,a):
    try:s=Spiel(D,**a).alles()
    except SystemExit as e:return f"{name:24s} bricht ab: {e}"
    r=[k for k in s.kaeufe if k[2]]
    a1=s.log[0][3];ts=[a1]+[k[0] for k in s.kaeufe if k[0]>a1];lu=max(b-a for a,b in zip(ts,ts[1:]))
    tr=[a1]+[k[0] for k in r if k[0]>a1];lr=max((b-a,b) for a,b in zip(tr,tr[1:]))
    ri=[x[3] for x in s.log if x[0]=="N"]
    g=[ri[4],ri[7]-ri[4],s.t-ri[7]]
    return f"{name:24s} {s.t/3600:5.1f} h = {g[0]/3600:.1f}+{g[1]/3600:.1f}+{g[2]/3600:.1f}  1.Nieser {hms(ri[0])}  Knöpfe {len(r)}, längste Pause ab Schicht 2 {lr[0]/60:.0f} min (bei {hms(lr[1])}), irgendein Kauf {lu/60:.0f} min  Helfer {100*s.helf/s.ges:.0f} %  Geld {s.ges:.1e}"
F=[("normal, allein",{}),("langsam (65 %)",dict(koennen=.65)),("geübt (135 %)",dict(koennen=1.35))]+[(f"zu {n}",dict(spieler=n)) for n in(2,3,4)]+[("zuerst "+b,dict(fokus=b)) for b in("sauger","werkzeuge","muehle","bewegung","milben","riese","funde")]+[("ohne "+b,dict(ohne=(b,))) for b in("bewegung","milben","riese","funde")]
if __name__=="__main__":
    from multiprocessing import Pool
    D=json.load(open(sys.argv[1]))
    if len(sys.argv)>2:F=F[:int(sys.argv[2])] # nur die ersten n Spielertypen
    with Pool() as p:
        for x in p.starmap(zeile,[(D,n,a) for n,a in F]):print(x)
