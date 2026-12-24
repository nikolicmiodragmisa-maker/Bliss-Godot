# Sight 11 · granica čučnja prema visini

[Brza proba](../README.md#prvi-prolaz) u Godotu 4.8 koristi [wall.tscn](../game/wall.tscn). Grana `experiment/sight-11` nastavlja [Meni 01](Menu01.md) na `666a8e55`, implementacija `b5097f3a29d2a21399b43ee130f3fd817fd334d6`. Igrivi izvoz je na `33d8f97dcb39ff9984ce040314fb550e3ddd5b43` posle usklađivanja naslova prozora. [Kontrolne vrednosti](Sight11.sha256) obuhvataju 70 izvora.

## Pravilo

Na otvorenom pre potvrđenog otkrivanja visina određuje koliko blizu možeš da priđeš čučeći. Uz početne vrednosti svaki dodatni procenat visine produžava punu zonu za isti procenat osnovne granice. Veličine mogu biti proizvoljne. Nazivi Small, Medium i Large ostaju za budući dizajn likova.

| Faktor visine | Puna zona | Preostali lukovi na otvorenom |
|---:|---:|---:|
| 80% | 6 m | 9 m |
| 100% | 7,5 m | 7,5 m |
| 120% | 9 m | 6 m |
| 138% | 10,35 m | 4,65 m |
| 160% | 12 m | 3 m |

U **F2 → Percepcija** osnova je udeo dometa vida, početno 50% od 15 m. **Referentna visina** je visina za tu osnovu, početno 1,734 m. **Uticaj visine** od 0 do 100% određuje prelaz sa jednake na srazmernu granicu. Pri punom uticaju množi se osnova odnosom visine mete i referentne visine. Rezultat je ograničen spoljnim dometom. Iza niskog zaklona lukovi ostaju mogući i kada je na otvorenom cela zona puna.

[Posmatrač](../game/sentry.gd) koristi istu računicu za proveru stvarnog kontakta, oznaku uz kursor i [projekciju na podu](../game/sight.gdshader). Stabilna visina uključuje model, odmak temena i vertikalnu skalu profila. Položaj na litici i animacija glave utiču na zrake prema fizičkim preprekama. Granica ostaje ista tokom promene stava. Poređenje uz miš koristi jednu tačku, a stvarno telo može već ivicom grudi da uđe u punu zonu. Crveni uzvičnik zadržava prethodno pravilo praćenja potvrđene mete do prekida pogleda.

Prikaz za dva lika objedinjuje mesta gde se bar jedan može otkriti u čučnju. Svaki lik ima sopstvenu proveru zaklona i udaljenosti. Razmak između njihovih granica na otvorenom ne dobija zasebnu traku tačkica. Na 9 m oznaka uz kursor prikazuje da je Kain skriven, a saputnik od 138% izložen dok obojica čuče. Bez selekcije veličinu zamišljene mete zasebno određuje **Lukovi i izloženost → Visina bez selekcije**.

## Provera i ograničenja

[Proba granica](../tests/planning_cone.gd) proverava 101 vrednost od 60 do 160%, udaljenosti po 2 cm sa obe strane granice za centar i otisak, obrnut redosled izbora, promenu tokom otkrivanja, potvrđen kontakt, potpuni zaklon i pun domet bez deljenja nulom. Po 573 provere na 1280 × 720 i 1600 × 900. Na 1600 × 900 prvi prikaz dodavao je jedan piksel na prelazu u lukove pri promeni stava grupe. Razdvajanje tačkica pune površine i lukova otklonilo je razliku. Pokrivenost uzorka za Kaina ostala je 7.739 i 11.706 piksela u oba stava.

U [probi selekcije](../tests/selection_sight.gd) zid od 2,05 m skriva i visokog lika u čučnju na kontrolnoj tački. Tek po uklanjanju zida vidi se razlika zbog dometa. Prošlo je 38 provera bez prozora i po 50 sa prikazom.

Kompletna proba je izvedena na implementaciji `b5097f3a`. Po 237 provera obuhvata [panel sa 91 kontrolom](../tests/tuning_panel.gd) i povratak na početne vrednosti. Uz početnu visinu Kaina svih 20 putanja oko zida i šest parova zapisa simulacije i senzora na otvorenom poklapaju se sa Meni 01. Za 28 parova slika nije bilo proboja u 6.000.848 poređenja piksela zaklona. U tri prolaza sa po 25.454 tačke [projekcije](../tests/cover_projection.gd) nema odstupanja od fizičkih zraka na uzorkovanim mestima. Prošli su i meni, sprint, kamera, visina, litica i udaljeno osmatranje.

[Merenje opterećenja](../tests/benchmark_sight.py) na Ryzen 5 5600H i RTX 3050 Laptop koristi jednu metu, jedan prikazan konus i zid, 1280 × 720, bez vertikalne sinhronizacije. Za 540 kadrova uz 10 bliskih i 490 udaljenih aktivnih posmatrača medijana je 9,224 ms i 95. percentil 11,734 ms. Za 100 bliskih su 11,600 i 16,418 ms. Za 10 bliskih i 490 udaljenih sa ređim osmatranjem medijana je 2,104 ms. Ostaje da se izmere scene sa kretanjem više meta i borbom.

Poslednja promena pre igrivog izvoza menja samo `config/name` u [project.godot](../game/project.godot). Preostalih 69 izvora identično je prethodnom izvozu. Na novom paketu ponovljene su provere izbora, F2, izlaska preko F1 i obe rezolucije za veličinu i granice. Od 18 parova snimaka, 16 je piksel po piksel jednako. Na preostala dva uočene su razlike na jednom i četiri piksela u području saputnika izvan konusa. Kontrolni isečak u konusu je jednak na svih 18 parova.

## Ponavljanje i obnova

Koristi [odvojeni izvoz](Architecture03.md#ponovljiva-provera) sa Godotom 4.8 stable `6b1d9928d` za Windows. Ponovi [dve komande za planning_cone.gd](Sight10.md#kako-ponoviti) sa novim paketom u `$pack` i novom fasciklom u `$out`. Izostavi staru kontrolnu probu `baseline` za Sight 09. Za preostale provere vidi [protokol grupe i zaklona](Sight09.md#ponavljanje-i-obnova) i [probu menija](Menu01.md#ponavljanje).

Lokalna arhiva `../Arhiva Codex/Sight-11_2026-12-24/play/Bliss-Sight-11.zip` sadrži izvor, pokretač, snimke, merenja i `build-b/Sight.pck` (10.354.556 bajtova, SHA-256 `7f8939e3d671f83d2e3eec9eb64a42df5e7e6121c7ae2a5ec0d1f611e93c044c`). Za `Isprobaj Sight 11.cmd` potreban je Godot u Downloads ili putanja u `BLISS_GODOT`. Pre obnove proveri `SHA256SUMS.txt`, raspakuj u novu fasciklu i proveri sve fajlove preko `manifest.json`. Pod `pre-title/` u ZIP-u nalaze se odvojeni dokazi za `b5097f3a`, uključujući njegov `project.godot` i originalni paket sa SHA-256 `2e10e2f46198e9a5010db2990dad8b3837bf04e7be9ad95dbcfc672583b89f47`. Ključni snimci poslednjeg paketa su `planning/size-pair.png`, `planning/size-settings.png` i `planning-120/size-full.png`.
