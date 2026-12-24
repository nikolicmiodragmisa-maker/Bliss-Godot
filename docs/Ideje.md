# Ideje za Bliss

Ovde čuvamo predloge za kasniji razgovor. Uz svaku ideju beležimo ko ju je predložio, šta bi igrač mogao da uradi i šta još treba odlučiti. Kada dizajner prihvati pravilo, preneti ga u [odluke o igri](Architecture.md) i ovde ostaviti vezu. Za igrivo ponašanje i dokaze pogledati [stanje projekta](../ProjectState.md).

## Svet koji se menja · 24. decembar 2026.

### Dogovoreni smer

- Prohodnost se menja tokom igre. Raspoloživi prolazi zavise i od trenutnih mogućnosti konkretnog lika. [Pravila kretanja i kamere](Architecture.md#kretanje-i-kamera) ostaju polazište. Ručni skok ostaje zasebna komanda. Igrač bira kako da izbegne pogled stražara.
- Pri grupnom kliku tražimo dovoljno prostora za svakog člana. Diskretno pokazati gde bi ko stao. Oblik rasporeda i izgled oznaka tek treba isprobati.
- Odredište pamti izabranu površinu i tačku na njoj. Most i staza ispod njega imaju različita odredišta. Širina tela, visina, stav, oslonac i prostor potreban za radnju utiču na prolaz. Ograničenje običnog hoda ne određuje visinu prepreke za skok.

### Ideje dizajnera

| Ideja | Primer poteza | Za kasniju odluku |
| --- | --- | --- |
| Povezani objekti | Uništiš jedan objekat i otvoriš drugi prolaz. Možeš zaključati vrata ili kapiju i spustiti most. | Šta se može vratiti u prethodno stanje i šta ostaje posle odmora? |
| Snaga i kamenje | Dovoljno snažan lik pomeri, podigne, prenese ili baci kamen. | Koliko težak kamen može da pomeri, koliko težak da podigne i dokle može da ga baci? |
| Telekineza | Drugi lik magijom pomeri isti kamen sa odstojanja. | Da li mora da vidi kamen i slobodno mesto na koje ga pomera? |
| Bacanje tela | Lik koji je dovoljno snažan može da baci telo na drugog protivnika. | Da li pogodak obara, ometa ili povređuje i koliku buku pravi? |
| Zamke | Igrač namerno aktivira zamku ili neko slučajno stane na nju. | Šta može da je okine, ko zna za nju i kako se otkriva? |
| Napad iz skoka | Sa višeg položaja skočiš na protivnika i zadaš udarac. | Kako se bira meta, kada se računa pogodak i gde lik doskače ako se meta pomeri? |
| Različiti načini prelaska | Skok sa kutije na kutiju do krova, penjanje merdevinama, plivanje ili hodanje po vodi. | Ko ima koju mogućnost i šta se menja dok nosi teret ili dok traje magija? |

### Ideje koje je predložio Codex

| Ideja | Primer za probu |
| --- | --- |
| Privremeni led | Zamrzni deo vode da i neplivač pređe reku. Proveriti otapanje dok neko stoji na ledu. |
| Otvaranje puta ostatku družine | Jedan član se popne, oslobodi merdevine ili spusti most. Ostali sada mogu da uđu. |
| Različiti prolazi prema građi i stavu | Prolazak u čučnju ispod oborenog stabla. Krupan lik mora okolo. Proveriti pokušaj ustajanja pod stablom. |
| Držanje prolaza | Jedan lik čuva uska vrata dok se ostali povlače. Ispitati blokiranje protivnika, obilaženje saveznika i broj slobodnih mesta za napad. |
| Jednosmerni putevi | Sa krova možeš da se spustiš u dvorište. Povratak zahteva drugi put. |
| Podloga i posledice | Uz [dogovorene tragove i buku](Architecture.md#buka-i-tragovi) probati drugačiji doskok na drveni krov, zaklon u visokoj travi ili klizanje po ledu. |
| Pomereni kamen kao novi zaklon | Pomeranjem kamena otvoriš prolaz, ali otkriješ saputnika koji se iza njega krio. Na novom mestu kamen zakloni drugi prilaz. |
| Zamka na pritisak | Telekinezom spustiš kamen na ploču da drži kapiju otvorenom. Isti kamen možeš poneti kao zaklon, ali tada se kapija zatvara. |

### Šta proveriti kada dođe na red

**Prva proba navigacije.** Jedan nalog može imati više skretanja. U odvojenim probama tokom obilaska zida pomeri prepreku, naredi Stop ili pošalji novi cilj. Promena prepreke traži proveru preostalog puta do istog cilja. Stop i novi klik bez Shift prekidaju stari nalog. Proveriti da se svaki nalog završi samo jednom i da obilazak ne preskoči zadatu Shift tačku. Kada obilazak ne postoji, prijaviti neuspeh i igraču i logici koja vodi NPC-a. Ostaje otvorena sudbina kasnijih Shift tačaka.

**Promena sveta.** Razlikovati promenu puta ispred lika od gubitka oslonca pod likom koji miruje. Kada kamen promeni mesto, uskladiti prolaz, sudar, vid i pogođene likove. Ako su dva lika istovremeno posegnula za istim predmetom, predmet i dalje postoji samo jednom. Ako je neko u vratima prilikom zatvaranja, odlučiti da li vrata čekaju, potiskuju ili povređuju.

**Znanje i komande.** Pregled rute koji sam zaobiđe skrivenu zamku može da oda njenu lokaciju. Predlog je da neotkrivena opasnost ne utiče na izbor puta. Istražiti kako običan klik i izbor sposobnosti razdvajaju prilazak predmetu, podizanje i bacanje. Stražar koji izgubi pogled može da traži poslednje poznato mesto bez dobijanja skrivenog položaja mete.

**Granica običnog naloga.** Predlog za probu je da klik za kretanje koristi već otvorenu kapiju ili postojeći led. Trošenje magije za stvaranje leda, razbijanje brave ili namerno okidanje zamke zahteva poseban nalog. Ako lik završi ručni skok ili promeni podlogu, ponovo proveriti odakle nastavlja sledeću radnju.

**Povratak i čuvanje.** Ako je srušen jedini most do Grace-a, [odlazak saputnika](Architecture.md#kontrola-i-borba) može da zadrži ključ, opremu i jedinstvenu magiju van domašaja. Pre uvođenja odlaska odrediti način oporavka. Proveriti nastavak igre sa nošenim predmetom, privremenim osloncem i promenjenom kapijom. Odvojeno odlučiti šta ostaje posle učitavanja, odmora i smrti. Proveriti i šta biva sa resursima posle pada na nedostupno mesto.

**Vreme.** Pri uvođenju Kainovog usporavanja proveriti trajanje privremenog mosta, putanju bačenog kamena i trenutak aktiviranja zamke. Odrediti šta prati vreme sveta, a šta prati Kaina.
