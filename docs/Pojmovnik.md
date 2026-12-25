# BLISS · Pojmovnik za igru

U razgovoru su dovoljni nazivi iz prve kolone. Engleski nazivi služe za pretragu koda i dokumentacije.

Zamisli da je Kain u **daljoj zoni sa lukovima**. Dok je iznad Raziela **?**, Raziel prati Kaina pogledom. Narandžasti **konus otkrivanja** širi se od stražara. Njegova svetla zakrivljena ivica je **front otkrivanja**. Ako ovde pritisneš **Space** pre nego što front stigne do Kaina, Raziel gubi trag. Kad se pojavi **!** i ceo konus pocrveni, moraš da izađeš iz vidnog polja da prekineš praćenje.

## Vid i otkrivanje

| Naš naziv | Tehnički naziv | Na šta pokazuješ |
|---|---|---|
| **Posmatrač** | Observer | Stražar koji gleda. U ovoj sceni to je Raziel. |
| **Meta** | Target | Jedinica koju stražar može da primeti. Raziel može da opazi Kaina i probnog saputnika nezavisno od selekcije. |
| **Vidni konus** | Field of view (FOV), view cone | Procena gde bi stražar video uspravnog lika. Bez selekcije prikazuje pogled na zadatu referentnu visinu. V uključuje ili skriva prikaz. Stražar u oba slučaja vidi isto. |
| **Vrh konusa** | Apex | Tačka na podu ispod stražara iz koje konus polazi. |
| **Visina očiju** | Eye height | Visina glave iz animacije, korigovana do nivoa očiju i uvećana za visinu tla ispod posmatrača. |
| **Linija pogleda** | Line of sight | Duž od visine očiju do dela tela. Zelena znači da je izložen, crvena da je zaklonjen ili van dozvoljenog ugla. |
| **Nizak zaklon** | Low cover | Prepreka koja može zakloniti različite delove tela zavisno od stava, visine i udaljenosti. |
| **Smer pogleda** | Gaze direction | Srednja osa konusa prati smer lica po tlu. Pokazuje je strelica. |
| **Osmatranje** | Scan | Stražar pogleda ulevo, udesno i opet pravo. Menja ugao i trajanje pogleda. |
| **Praćenje** | Target tracking | Čim opazi metu, stražar prekida osmatranje i usmerava sredinu konusa na nju. Praćenje počinje još dok je prikazan upitnik. |
| **Smer tela** | Body facing | Pravac u kom je stražar okrenut nogama. Pogled i ramena mogu da ga preteknu. |
| **Okret u mestu** | Turn in place | Kad meta obilazi stražara, on prenosi težinu i naizmenično premešta stopala. Ostaje na svojoj poziciji. |
| **Gubitak kontakta** | Loss of sight | Stražar više ne prati metu. Još oko pola sekunde gleda u poslednjem poznatom pravcu, vraća se u početni položaj i nastavlja osmatranje. |
| **Ugao vida** | FOV angle | Ceo ugao između dve bočne ivice. Manji ugao sužava konus. |
| **Domet vida** | Sight range | Najveće horizontalno rastojanje od vrha konusa. Veći domet produžava konus. |
| **Puna zona** | Solid zone | Mesta na kojima posmatrač može da opazi bar jednog izabranog lika i u čučnju. Na otvorenom je to prvih 7,5 m za Kaina i 10,35 m za saputnika na 138%. |
| **Dalja zona** | Far zone | Koncentrični lukovi od kraja pune zone do spoljnog dometa. Ostaju vidljivi i kada se lik čučnjem sakrije pre potvrde. |
| **Lukovi iza prepreke** | Low cover | I unutar bliže zone lukovi pokazuju mesto gde se vidi uspravna meta, a čučanj pomaže da se sakrije. |
| **Delimična izloženost grupe** | Mixed exposure | Tačkice na podlozi ili preko lukova pomažu pri različitim zaklonima i stavovima. Različita daljina čučnja sama po sebi ne dodaje tačkice. |
| **Provera tačke** | Position preview | Otvoreno oko uz pokazivač znači da je lik izložen, precrtano da je skriven. Za grupu se procenjuje svako najavljeno mesto u trenutnom stavu. Bez selekcije nema kartica. |
| **Granica zona** | Zone boundary | Na otvorenom zavisi od stabilne visine uspravne mete. Pre potvrde šunjanje štiti lika tek kad je ceo njegov otisak izvan njegove pune zone. |
| **Referentna visina** | Reference height | Visina za koju važi osnovna granica pune zone. Početna vrednost je 1,734 m. Visina bez selekcije zasebno zadaje veličinu zamišljene mete za prikaz. |
| **Konus otkrivanja** | Detection cone | Unutrašnja obojena površina koja raste i opada. |
| **Front otkrivanja** | Detection front | Pokretni luk na ivici unutrašnjeg konusa. |
| **Domet otkrivanja** | Detection radius | Trenutno rastojanje fronta od stražara. |
| **Otisak jedinice** | Footprint | Krug koji telo zauzima na podu. Veličinu određuje fizičko telo. Sredina linije kruga selekcije prati taj poluprečnik. |
| **Dodir** | Contact | Prvi presek fronta sa vidljivim delom mete. Za grudi se računa i dodir sa strane unutar otiska. |
| **Brzina širenja** | Expansion speed | Koliko metara u sekundi front napreduje dok je meta vidljiva stražaru. |
| **Brzina opadanja** | Decay speed | Koliko metara u sekundi front gubi posle izlaska. |
| **Preostali domet** | Residual radius | Koliko konusa otkrivanja je ostalo pri ponovnom ulasku. |
| **Vreme do otkrivanja** | Time to detection | Zavisi od razdaljine, kretanja i preostalog dometa. |

## Četiri stanja stražara

| Stanje | Signal | Pravilo |
|---|---|---|
| **Mirno** (idle) | Zlatni vidni konus | Meta je skrivena ili van vidnog polja, a preostali domet je nula. |
| **Uočavanje** (acquiring) | Upitnik | Meta je vidljiva i front joj se približava. |
| **Potvrđeno otkrivanje** (detected) | Crveni uzvičnik i ceo crveni konus | Kad front dotakne metu, puna zona i lukovi pocrvene. Sam čučanj u daljoj zoni više ne skriva potvrđenu metu. Stvaran zaklon koji prekine sve linije pogleda prekida i potvrdu. |
| **Opadanje** (decaying) | Front se povlači | Meta se prikrila pre potvrde ili izašla iz vidnog polja. Ako opet postane vidljiva, front nastavlja od preostalog dometa. Povratak u čučnju samo kroz dalju zonu ne otkriva metu. Potraga za izgubljenom metom tek je u planu. |

Raziel ima ugao vida **44°** i domet **15 m**. Front prelazi **5 m/s**. Do granice zona stiže za **1,5 s**, a do kraja za **3 s**. Opada **1,5 m/s**, od punog dometa do nule za **10 s**. Kainov otisak ima poluprečnik **0,4 m**. Ako stoji na osi na 10,4 m od stražara, front iz mirovanja prelazi 10 m do njegovog otiska za 2 s. Ako ustane dok preostali konus već doseže njegov otisak, odmah je otkriven.

## Kontrole i putanja

| Naš naziv | Tehnički naziv | Kako radi |
|---|---|---|
| **Selekcija** | Selection | Levi klik na model. Shift dodaje lika. Levi klik na prazno skida selekciju. Tasteri 1, 2 i 3 biraju Kaina, saputnika i obojicu. |
| **Silueta** | Projected silhouette | Obris modela u trenutnoj pozi iz ugla kamere. |
| **Okvir selekcije** | Box selection, marquee | Prevlačenje levim tasterom zahvata i deo modela. |
| **Krug selekcije** | Selection ring | Zelen za Kaina, plav za saputnika. Sredina linije prati fizički poluprečnik na tlu. Ugao kamere menja prividni oblik kruga. |
| **Nalog za kretanje** | Move order | Desni klik zamenjuje postojeću putanju. |
| **Najbliže slobodno mesto** | Nearest valid position | Ako telo ne staje na klik uz zid, odredište se pomera do najbližeg mesta s prostorom za telo na istoj podlozi. |
| **Obilazak** | Detour | Kad zid prepreči direktan put, lik može da skrene oko njegovog kraja. Igrač sam bira kako da izbegne pogled stražara. |
| **Oznaka klika** | Move ping | Jedan prsten za obično odredište, dva za sprint. |
| **Sprint** | Sprint | Brz desni dvoklik ubrzava jedan nalog. Na početnim podešavanjima Kain trči 3,84 m/s. Iz čučnja ustaje na početku prihvaćenog sprinta. |
| **Parametri** | Live tuning | F2 otvara opšte klizače i prekidače. Izmene važe do ponovnog učitavanja scene. |
| **Poligon** | Obstacle course | F3 uređuje zid, stub, stenu i liticu. F4 menja prolaz u zidu. Vraćanje početnog poligona odvojeno je od vraćanja parametara F2. |
| **Red komandi** | Command queue | Shift + desni klik dodaje sledeći nalog. S prekida kretanje i prazni red. |
| **Putna tačka** | Waypoint | Odredište jednog naloga. |
| **Zastavica** | Waypoint pennant | Mala numerisana oznaka putne tačke. Broj 1 je trenutno odredište. |
| **Aktivna tačka** | Current destination | Bordo zastavica sa zlatnim rubom. Kad Kain stigne, sledeća dobija broj 1. |
| **Tačke na čekanju** | Queued waypoints | Tamne zastavice sa svetlijim rubom. Broj označava mesto u preostalom redu. |
| **Deonica** | Path segment | Deo puta do sledećeg skretanja ili odredišta. Više deonica jednog naloga deli sprint i jednu zastavicu. |
| **Mesta članova grupe** | Group slots | Krugovi K i S pokazuju koliki prostor zauzima svaki lik kada stigne na cilj. Znak × označava nedostupno mesto. Oznaka ne garantuje prohodnost celog puta. |
| **Oslonac** | Support | Površina na kojoj lik stoji. Za njega mora da ima mesta i kada je centar otiska blizu ivice. |
| **Zaustavljanje** | Stop | S odmah prekida kretanje i briše sve preostale zastavice izabranog lika. |
| **Brzina kretanja** | Movement speed | Pređeni metri u sekundi. |
| **Šunjanje** | Sneak | Jedan pritisak na Space uključuje šunjanje, sledeći vraća uspravan stav. Brzina je 1,28 m/s umesto 2,56 m/s. Red komandi ostaje isti. |
| **Prikriveno mirovanje** | Sneak idle | Kad Kain u šunjanju stigne na cilj ili ga zaustaviš sa S, ostaje spušten. |
| **Promena stava** | Stance transition | Provera vida odmah koristi novi stav. Prelaz između poza u mestu traje 0,35 s, a tokom kretanja mešanje animacija traje približno 0,24 s. |
| **Okretanje** | Turning | Promena smera u koji je Kain okrenut. |
| **Animacija kretanja** | Locomotion | Mirovanje, okretanje, hod ili trčanje u zavisnosti od kretanja. |
| **Prelaz animacije** | Animation blend | Postepena promena poze pri prelasku, recimo iz hoda u trčanje. |
| **Pomeranje kamere** | Pan | Drži srednji taster ili G. Sidro prati uhvaćenu tačku do ivice prozora. F8 prikazuje brojače i stanje miša. |
| **Rotacija i nagib** | Orbit and tilt | Drži Alt pa pritisni srednji taster. Vuci levo ili desno za okretanje, gore ili dole za nagib. |
| **Zum** | Zoom | Točkić približava ili udaljava prikaz. |
| **Vraćanje kadra** | Recenter | Home vraća početni kadar oko Kaina. |

Običan desni klik ostavlja kratku oznaku klika. Kad dodaš tačku uz Shift, vidi se cela preostala putanja izabranog lika. Ako više puta klikneš isti piksel, vidi se samo sledeća poseta tom mestu. Skidanje selekcije sakriva zastavice i čuva komande.

Možeš, na primer, da kažeš „Suzi vidni konus, zadrži domet vida, uspori front i produži opadanje.“ Ili „Smanji zastavice na čekanju, aktivnu ostavi ovakvu.“
