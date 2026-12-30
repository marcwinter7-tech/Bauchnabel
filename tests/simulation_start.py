"""Sekundengenaue Simulation der ersten Minuten (Schicht 1).
Aufruf: python3 tests/simulation_start.py daten/balancing.json"""
import json,sys,math
def lauf(D,koennen=1.0,spieler=1,strategie="gemischt",ruhig=True):
    G=dict(D["grundwerte"]);G["schwung_bonus_max"]=D["muehle"]["schwung_bonus_max"]
    M=D["muehle"];O=D["start"]["objekte"];U={u["id"]:u for u in D["upgrades"] if u["schicht"]==1}
    st={};frei=set();wahl=set()
    boden=[[1.0,O["fussel_lose"]["anzahl"]]] # [wert je Fussel, Menge]
    K=D['koop'];mf=1+K['menge_je_zusatzspieler']*(spieler-1);pf=1+K['preis_je_zusatzspieler']*(spieler-1)
    boden[0][1]*=mf
    duenn,dick,nest=O["haar_duenn"]["anzahl"],O["haar_dick"]["anzahl"],O["fusselnest"]["anzahl"]
    duenn,dick,nest=round(duenn*mf),round(dick*mf),round(nest*mf)
    ges=sum(o["fussel"]*o["anzahl"]+o.get("laesst_fallen_fussel",0)*o["anzahl"] for o in O.values())*mf
    t=20/koennen; geld=0.;weg_ges=0;tank=[];log=[];knopf=False;dn=0;verdient=0
    log.append((t,"umgesehen, erster Fussel in der Hand"))
    n=spieler; eff=0.55*koennen
    def preis(u): return pf*u["preis"]*u["preis_faktor"]**st.get(u["id"],0)
    def kaufbar():
        r=[]
        for u in U.values():
            if st.get(u["id"],0)>=u["stufen"] or any(b not in st for b in u["braucht"]):continue
            if u.get("wahlgruppe") in wahl:continue
            r.append(u)
        return r
    def menge(b): return sum(x[1] for x in b)
    def nimm(b,m):
        r=[]
        while m>1e-9 and b:
            k=min(m,b[0][1]);r.append([b[0][0],k]);b[0][1]-=k;m-=k
            if b[0][1]<=1e-9:b.pop(0)
        return r
    prio={"gemischt":{},"sauger":{"sauger":.3},"muehle":{"muehle":.3},"werkzeuge":{"werkzeuge":.3}}[strategie]
    ev=[dict(e) for e in D['start']['ereignisse']]
    while weg_ges<ges*D["start"]["durchbruch_anteil"] and t<3600:
        if "handsauger" in frei and ev and t>=t_sauger+ev[0]["s"]:
            e=ev.pop(0);t+=e["dauer_s"]*.5;boden.append([1.,e["fussel"]*mf]);log.append((t,"EREIGNIS "+e["id"]))
        # kaufen
        while True:
            k=kaufbar()
            if not k:break
            u=min(k,key=lambda u:preis(u)*prio.get(u["zweig"],1.)*(.75 if u["art"]!="zahl" else 1))
            if preis(u)>geld:break
            geld-=preis(u);st[u["id"]]=st.get(u["id"],0)+1
            if u.get("wahlgruppe"):wahl.add(u["wahlgruppe"])
            t+=(8 if u["art"]!="zahl" else 3)/koennen/n
            if u["id"]=="handsauger":t_sauger=t
            for w in u["wirkung"]:
                if w["op"]=="frei":frei.add(w["wert"])
                elif w["op"]=="mal":G[w["wert"]]*=w["je_stufe"]
                else:G[w["wert"]]+=w["je_stufe"]
            log.append((t,f"kauft {u['name']} {st[u['id']]} ({preis(u)/u['preis_faktor']:.0f} €)"))
        ziel=G["tank"]*n if "handsauger" in frei else G["hand_tragen"]*n
        # loesen, wenn zu wenig herumliegt
        if menge(boden)<ziel or (dick>0 and "rasierer" in frei and G["loesekraft"]>9 and menge(boden)<ziel*1.5):
            r="rasierer" in frei
            if G["schluckgroesse"]>=2 and nest>0:
                k=O["fusselnest"];nest-=1;boden.append([k["wert"]/k["fussel"],k["fussel"]]);t+=2/n/koennen;continue
            kraft=G["loesekraft"]*(4 if r else 1)*koennen
            if dick>0 and (kraft>=12 or duenn==0):k=O["haar_dick"];dick-=1;dn+=1;nr=dn
            elif duenn>0:
                k=O["haar_duenn"];m=min(duenn,max(8,ziel/1.33));duenn-=m
                if r: rate=G["mahd_breite"]*G["lauftempo"]*0.75*D["start"]["feld"]["haare_je_m2"]*koennen
                else: rate=G["schnitt_haare"]/(G["schnitt_dauer_s"]+0.45)*koennen
                t+=m/rate/n;boden.append([k["wert"],m]);boden.append([1.,m*k["laesst_fallen_fussel"]]);continue
            elif nest>0:
                k=O["fusselnest"];nest-=1;boden.append([k["wert"]/k["fussel"],k["fussel"]]);t+=8/n/koennen;continue
            else:
                break
            t+=(k["schnittpunkte"]/kraft+(0.5 if r else 1.6)/koennen)/n
            boden.append([k["wert"]/k["fussel"],k["fussel"]]);boden.append([1.,k["laesst_fallen_fussel"]])
            if nr==D["start"]["knopf_rot"]["unter_haar_dick_nr"] and not knopf:
                knopf=True;G["preis"]*=1+D["start"]["knopf_rot"]["bonus_preis"];log.append((t,"findet den roten Knopf"))
            continue
        # aufnehmen
        m=min(ziel,menge(boden))
        if "handsauger" in frei: t+=m/(G["saugkraft"]*eff)/n
        else: t+=m*G["hand_aufheben_s"]/koennen/n
        tank=nimm(boden,m)
        # hin und zurueck, schiessen
        strecke=(10 if "handsauger" in frei else 9)*(1.0 if "katapult" not in frei else .75)
        t+=strecke/G["lauftempo"]/koennen
        if "handsauger" in frei:t+=m/n/G["schussrate"]
        # Schwung: waechst je Fussel, im Mittel halbe Strecke bis zum Deckel
        voll=1/M["schwung_je_fussel"]; mittel=min(1,m/voll)/2 if m<=voll else 1-voll/2/m
        w=sum(a*b for a,b in tank)*G["preis"]*(1+G["schwung_bonus_max"]*mittel)
        if not verdient:log.append((t,"erstes Geld in der Mühle"))
        geld+=w;verdient+=w;weg_ges+=m
    log.append((t,"DURCHBRUCH, Blick ins Fusseltal"))
    if not ruhig:
        for a,b in log:print(f"{int(a//60):2d}:{int(a%60):02d}  {b}")
    kz=[a for a,b in log if b.startswith("kauft")]
    lk=max(b-a for a,b in zip(kz,kz[1:]))
    return dict(t=t/60,kaeufe=len(kz),laengste_luecke=lk,verdient=verdient,rest=geld,G=G,st=st,handsauger=kz[0])
if __name__=="__main__":
    D=json.load(open(sys.argv[1]))
    lauf(D,ruhig=False)
    print()
    for name,a in [("normal",{}),("langsam",dict(koennen=.65)),("schnell",dict(koennen=1.35)),("nur Sauger zuerst",dict(strategie="sauger")),("nur Mühle zuerst",dict(strategie="muehle")),("nur Werkzeuge zuerst",dict(strategie="werkzeuge")),("zu viert",dict(spieler=4))]:
        r=lauf(D,**a);print(f"{name:22s} {r['t']:5.1f} min  Sauger ab {r['handsauger']:.0f} s  {r['kaeufe']} Käufe, längste Pause {r['laengste_luecke']:.0f} s, verdient {r['verdient']:.0f} €")
