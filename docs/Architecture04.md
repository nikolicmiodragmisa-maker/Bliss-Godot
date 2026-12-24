# Architecture 04 · pregled aktivne igre

**Igriva proba za dizajnera, 24/25. decembar 2026.** Grana `experiment/architecture-04` od [Camera 04](Camera04.md), osnova `9352cf8fdddc6235c31bf6b64c1f32d2ba066da4`, implementacija `6dfb44336f87a26a5fd98655e26658dbe1146f12`. Prethodni paket je sačuvan. Odluka o prihvatanju za `main` je otvorena.

Cilj je bio da se proveri da li postojeći sistemi izdržavaju novu orijentaciju sveta, izmene u radu i više posmatrača. Glavna [scena](../game/navigation.tscn) zadaje +40° oko Y. Pri početnoj rotaciji 0°, nagibu 56° i zumu 100% osa zida se na ekranu projektuje pod 44,65°. Ugao je deo postavke scene i ne zavisi od proporcija prozora. Sledeće građevine mogu da prate istu osu. Pomeranje cele mape ili vezivanje kamere za zid promenilo bi i putanje i kontrolne probe. Jedan zid već ima položaj X/Z i svoj ugao, pa dodatni zajednički pomak zasad nema drugog korisnika.

## Ko je odgovoran za šta

Pregled obuhvata 23 skripte, pet scena, pet šejdera, dva modela, sedam slika, uvozne postavke i izvoz. [Spisak 81 fajla](Architecture04.sha256) obuhvata i 28 jedinstvenih identifikatora. Sve statičke putanje do resursa postoje. Čist uvoz nije menjao izvore.

| Deo projekta | Odgovornost i granica |
| --- | --- |
| [field.tscn](../game/field.tscn), [hero.tscn](../game/hero.tscn), [watch.tscn](../game/watch.tscn), [wall.tscn](../game/wall.tscn), [navigation.tscn](../game/navigation.tscn) | Polje nosi kameru, tlo i lik. Sledeći nivoi dodaju posmatrača, prepreke i na kraju obilaženje. Otvoreno polje i zid na 0° ostaju ponovljive kontrole. Svaka instanca ima svoje osvetljenje. |
| [field.gd](../game/field.gd), [marquee.gd](../game/marquee.gd), [unit.gd](../game/unit.gd) | Polje uređuje ulaz, selekciju i članstvo. Okvir proverava projektovane trouglove u trenutku puštanja. Lik drži svoj red naredbi, brzine, sudar i ishod. Zajedničke brzine se prenose pri uključivanju i promeni vrednosti. |
| [walk_space.gd](../game/walk_space.gd), [walk_route.gd](../game/walk_route.gd) | Prvi bira podlogu, slobodno mesto i raspored. Drugi proverava prolaz tela i po potrebi povezuje uglove lokalnim AStar3D grafom. Promena prepreke čini staru rutu nevažećom. Vidni konusi ne utiču na izbor puta. |
| [wall.gd](../game/wall.gd), [cover.gd](../game/cover.gd), [ledge.gd](../game/ledge.gd) | Zid vodi dimenzije, ugao, sudar i nisku osnovu za hod. Na visini 0 m oba sudara su ugašena. Stub i stena daju ravni konveksnih tela. Litica menja podlogu i ivicu. Odbijene promene šalju signal čak i bez F2. |
| [sentry.gd](../game/sentry.gd), [sight_body.gd](../game/sight_body.gd), [wall_shadow.gd](../game/wall_shadow.gd) | Posmatrač vodi kontakt, front, potvrdu i podatke za prikaz. Profil meri telo. Projekcija zida rešava obim trupa i visinu. Dovoljno blizak vidljiv trup štedi obračun glave i nogu osim pri dijagnostici. Upit zraka se koristi ponovo. Provera udaljenosti uključuje visinu litice. |
| [gait.gd](../game/gait.gd), [idle.gd](../game/idle.gd), [pivot.gd](../game/pivot.gd) | Animacija koraka čita stvarni pomeraj i razmeru modela. Posmatrač vodi pogled i prelaz u mirovanje, a korak u mestu rešava oslonac nogu. Pri zadržavanju 0 s živa meta zadržava fokus. Ritam 0 završava prelaz pa zaustavlja dalje osmatranje. |
| [camera.gd](../game/camera.gd), [screen.gd](../game/screen.gd) | Kamera računa projekciju, položaj i povratak pogleda. Screen upravlja zahvatom, tasterima, rubovima i fokusom. Zadržana su pravila iz Camera 04. Otvaranje F2, otkazan klik i puštanje preko kontrole prekidaju izbor okvirom. |
| [exposure.gd](../game/exposure.gd), [footprint.gd](../game/footprint.gd), [destination.gd](../game/destination.gd), [pennants.gd](../game/pennants.gd) | Najava koristi isti raspored kao nalog. Krugovi koriste fizički poluprečnik. Odredište potvrđuje klik, zastavice čitaju red lika. Najava izloženosti procenjuje centar odredišta. Stvarna detekcija može ranije dodirnuti obim trupa. Pri pogledu preko zida deo kruga na tlu može ostati zaklonjen, a oznaka lika se vidi. |
| [game_menu.gd](../game/game_menu.gd), [tuning_ui.gd](../game/tuning_ui.gd), [tuning_panel.gd](../game/tuning_panel.gd) | Meni radi dok simulacija teče. Opšti deo panela gradi kontrole. Konkretni panel bira grupe i vezuje ih za podatke. Ostali su pristupnici za stare probe zida. Provereno je 18 grupa i 121 vrednost, uključujući reset. Prag okreta zadržava 180/7° uz precizniji klizač. |
| [sight](../game/sight.gdshader), [footprint](../game/footprint.gdshader), [stone](../game/stone.gdshader), [ledge](../game/ledge.gdshader), [floor](../game/floor.gdshader) | Šejderi crtaju konus, krugove, zidove, liticu i tlo. O kontaktu odlučuje senzor. Materijal konusa prima ravni iz posmatrača. Sakriveni konus preskače upis fronta. Složeni prizor i dalje plaća provere visine po pikselu. |
| Modeli i uvoz | Kain ima 44 zgloba, Raziel 30. Oba modela sadrže tražene klipove i kosti. Zamena rigova traži proveru stopala, glave, kičme i naziva klipova. Uvoz i Solo izvoz koriste postojeće resurse i OpenGL Compatibility. |

Pri pregledu sam koristio Godot smernice za [odnose unutar scene](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html), [resurse po instanci](https://docs.godotengine.org/en/stable/classes/class_resource.html), [redosled ulaza](https://docs.godotengine.org/en/stable/tutorials/inputs/inputevent.html), [interpolaciju](https://docs.godotengine.org/en/stable/tutorials/physics/interpolation/using_physics_interpolation.html) i [merenje uskih grla](https://docs.godotengine.org/en/stable/tutorials/performance/general_optimization.html). Za ponašanje prevlačenja upoređen je i [Godotov javni kod 3D prikaza](https://github.com/godotengine/godot/blob/master/editor/scene/3d/node_3d_editor_viewport.cpp). Rezultati ispod važe za lokalni paket.

## Šta je ponovljeno

- [Proba arhitekture](../tests/architecture.gd) prošla je 431 proveru. U lokalnom `before.json` je 40 neuspešnih očekivanja nove probe na starom paketu, uključujući ponovljene provere istog simptoma i novi podrazumevani ugao. Na staroj verziji ponovljeni su problemi sa osvetljenjem, ulaskom saputnika u zid, prelazima pogleda i razmerom koraka. Nova proba postavlja zid na X 3, Z 4,4, dužinu 8 m i debljinu 2 m. Ako je prvo mesto zauzeto, saputnik koristi suprotno. Ako su oba zauzeta, prethodni izbor ostaje, vidi se poruka i prekida se par klikova za sprint.
- Pri 80%, 100%, 138% i 160% veličine korak pri 2,56 m/s sada odgovara toj brzini po referentnoj dužini klipa. Na 160% prethodno je odgovarao 4,096 m/s. Pri prelazu u čučanj prodor najniže tačke čizme pri 138% pao je sa 11,15 na manje od 0,010 mm, pri 160% sa 17,61 na manje od 0,011 mm. To meri ravno tlo i tempo klipa. Klizanje u svakom frejmu tokom skretanja ostaje zasebno pitanje.
- [Pet uglova i tri poluprečnika](../tests/route_sweep.gd) daju 5.130 putanja od kojih je 2.470 tražilo korekciju cilja. Po uglu ima 1.026. [Dve provere glavne scene](../tests/diagonal.gd) daju po 971 proveru, uključujući 864 poređenja sa fizičkim zracima na šest uglova. Najmanji razmak od zida bio je 0,014998 m. Polazna grupa ostaje uspravna na ekranu. Uključivanje praćenja zida radi i pre prvog pomeranja klizača.
- [Visine](../tests/height_sight.gd) su prošle 47.880 parova položaja. [Geometrija zida](../tests/wall_geometry.gd) ima 25.965 provera. [Poređenje projekcije](../tests/cover_projection.gd) za oba lika, višeg lika, stenu i stub dalo je 25.454 uzorka bez razlika. Prošli su litica, sprint, navigacija, selekcija, lukovi, podešavanje i meni. Udaljeni posmatrač prošao je 6.048 provera uz najveće izmereno odstupanje ose 0.
- [Kontrolni zid na 0°](../tests/wall_route.gd) pokriva sever, jug, rano i kasno povlačenje. U 30 prolaza po 1.000 koraka gubitak kontakta u probama povlačenja iza zida nastupa na koraku 529 ili 664. [Poređenje piksela](../tests/check_wall.py) proverilo je 28 parova snimaka i po 214.316 piksela unutrašnjosti senke. Nema prodora boje. Dva dodatna prolaza Camera 04 potvrđuju isti zapis prvog severnog povlačenja. Ivica od 4 cm izuzeta je zbog poravnanja slike. Godot bez prikaza može zadržati 64 × 64 uprkos argumentu rezolucije. Time je nastalo odstupanje po jednoj osi do 0,0022 mm. Test sada postavlja 1280 × 720. Svih 20 osnovnih zapisa tada se tačno poklopilo sa svojim parovima iz prozora u lokalnom `window-check/`.
- [Otvoreno polje](../tests/sight_route.gd) ima šest proba po 1.440 koraka. Pri 60 i 120 prikazanih kadrova po sekundi simulacije, sa konusom prikazanim, sakrivenim i uklonjenim, zapisi kretanja i senzora identični su Camera 04 pri 60. Fizika ostaje na 60 Hz.
- [Držanje srednjeg tastera](../tests/drag_hold.gd) prošlo je 518 provera bez prikaza i četiri puta po 524 sa prikazom. Stvarne dimenzije prozora su 1280 × 720, 1600 × 900, 1024 × 768 i 1920 × 1061. Windows je ograničio visinu poslednjeg prozora. [Slobodna kamera](../tests/free_camera.gd) je prošla i 1680 × 720. Ulazi su simulirani. Fizički prekidač miša i njegovo očitavanje na konkretnom računaru traže ručnu potvrdu.

## Vreme rada

Godot 4.8 stable `6b1d9928d` za Windows x64, AMD Ryzen 5 5600H, NVIDIA GeForce RTX 3050 Laptop GPU, OpenGL Compatibility, 1280 × 720, bez VSync, zvuk Dummy. [Proba](../tests/sight_cost.gd) meri vreme između dovršenih kadrova pri fiksnom koraku 1/60 s. Jedan proces po slučaju, 60 kadrova zagrevanja i 180 uzoraka, po tri procesa za svaki red tabele i verziju. Svih 540 kadrova po redu uključuje 540 koraka fizike. P95 je vreme ispod kojeg je završeno najmanje 95% kadrova. Vremena su u milisekundama.

U oba paketa korišćena je glavna scena i ugao +40°. Dodatni stražari imaju sopstvenu pozu i senzor, istu metu i isti zid. Prikazan je jedan konus. Najviše deset obližnjih u prvom delu tabele. Ostalima se i dalje proverava mogućnost kontakta, a poza u mirovanju ažurira se ređe. Poslednja tri reda drže sve u kadru.

| Ukupno | U kadru | Camera 04 medijana / P95 | Architecture 04 medijana / P95 | A04 iznad 16,67 ms |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 1 | 1,36 / 1,85 | 1,36 / 1,81 | 0 |
| 5 | 5 | 1,68 / 2,30 | 1,91 / 3,07 | 0 |
| 10 | 10 | 2,09 / 3,03 | 2,17 / 3,28 | 0 |
| 25 | 10 | 2,24 / 3,20 | 2,25 / 3,15 | 0 |
| 50 | 10 | 2,61 / 3,78 | 2,46 / 3,39 | 0 |
| 100 | 10 | 3,29 / 4,32 | 3,25 / 4,41 | 0 |
| 200 | 10 | 4,84 / 7,59 | 4,94 / 7,66 | 0 |
| 500 | 10 | 9,18 / 10,25 | 9,12 / 10,75 | 0 |
| 25 | 25 | 3,65 / 4,77 | 3,95 / 6,44 | 0 |
| 50 | 50 | 6,42 / 7,94 | 6,53 / 10,93 | 0 |
| 100 | 100 | 11,29 / 13,68 | 10,94 / 14,64 | 12 |

Sa 500 posmatrača ukupno i deset u kadru, P99 je 13,58 ms, najsporiji kadar 15,86 ms i najveći zabeleženi radni skup procesa 392,45 MiB. Pri 100 u kadru P99 je 18,38 ms, a najsporiji kadar 19,90 ms. Budžet za 60 FPS je oko 16,67 ms, uključujući sav budući rad mape, borbe i navigacije. Ova proba ne pokriva 500 likova u borbi, stotine istovremenih putanja ili prikaz svakog konusa.

Dodatna proba je promenila redosled. Za svaku grupu u tri ponavljanja su naizmenično pokrenuti Camera 04 i Architecture 04 sa istim kadrom. P95 pri 5, 25, 50 i 100 bliskih posmatrača bio je redom 2,45 / 6,72 / 7,41 / 16,08 ms na staroj i 2,67 / 4,49 / 9,03 / 11,71 ms na novoj verziji. U ovoj seriji novih 540 kadrova sa 100 u kadru ostalo je ispod 16,67 ms. Pri 50 je P95 bio lošiji u obe serije uprkos sličnoj medijani. Zato nema osnova za opšte obećanje ubrzanja ili stabilnih 60 FPS. Pri narednom merenju sa 50 likova u kadru treba snimiti vreme animacije i renderovanja u istom procesu i pratiti sporije kadrove.

### Gde odlazi vreme

[Proba visine](../tests/height_cost.gd) poziva stvarnu proveru kontakta 500 puta nad jednim položajem. Prosek zraka je po pozivu. [Analitički test](../tests/sight_cost.gd) računa samo dodir sa sektorom i nije zamena za punu proveru. Za 500 takvih računanja medijana je 0,55 ms na otvorenom i 1,10 ms uz zid. U igranju posmatrač koji već prati metu može proveriti kontakt više puta u istom koraku.

| Slučaj za 500 provera visine | Medijana ms | P95 ms | Fizičkih zraka po pozivu |
| --- | ---: | ---: | ---: |
| Van dometa | 0,40 | 0,49 | 0 |
| Nezaklonjena meta | 2,46 | 4,41 | 1 |
| Visok zid | 6,55 | 7,02 | 0 |
| Izvirivanje preko zida | 8,72 | 9,29 | 1 |
| Litica | 7,12 | 7,65 | 3 |

I kada nema fizičkog zraka, izračunavanje granica senke i preseka tela ima cenu. Pet stotina istovremenih izvirivanja potrošilo bi značajan deo vremena kadra i pre animacije. Prvo treba smanjiti broj parova koji uopšte stižu do pune provere kada bude više meta.

U kontrolnoj sceni na 0°, za 50 bliskih posmatrača, medijana je 5,97 ms. Skrivanje dodatnih modela daje 4,77 ms. Kada su isključeni prikaz poze i obrada prikaza senzora za dodatne likove, rezultat je 5,10 ms. Uz to pauziranje njihovih animacija daje 2,77 ms, a gašenje njihove obrade fizike 1,67 ms. To su odvojene dijagnostičke probe sa po 180 uzoraka. Njihove razlike nisu zbir pojedinačnih troškova. Najviše smisla ima dalje meriti ažuriranje skeleta i broj punih provera.

[Prijem 100 naredbi](../tests/placement_cost.gd) na +40° u medijani traje 2,90 ms za jednog i 4,96 ms za par na otvorenom. Na 0° trošak je 2,92 i 5,00 ms. Granični cilj je isti u svetskim koordinatama i menja odnos prema uglu zida, pa nije direktno poređenje iste blizine uglu. [Odvojena proba polja](../tests/field_cost.gd) za 500 upita daje 3,24 ms za slobodan korak, 10,16 ms za blokiran, 0,91 ms za podlogu i 15,16 ms za izdavanje naloga bez obilaženja. To su serije poziva, bez čekanja da likovi stignu.

U lokalnom `performance.csv` svaki red ima veličinu uzorka, medijanu, P95, P99 i maksimum. `navigation` spaja tri ponavljanja po verziji, `paired` dopunska naizmenična merenja, a `control` pojedinačne dijagnostičke probe. Percentili koriste prvi rang koji dostiže zadati udeo. Sirovi zapisi su u CSV fajlovima. Prvi kontrolni niz `navbase` beleži broj u kadru. U ostala dva kontrolna niza i u svim novim provereno je i koliko je senzora prešlo na ređu obradu. Izvorni raspored koji je smeštao posmatrače u zid odbačen je pre poređenja.

## Zaključak i nastavak

**Arhitektura odgovara ovoj veličini probe.** Obilaženje, odredište i detekcija imaju razdvojene odgovornosti. Prvi rizik za proširenje je što položaj posmatrača ulazi u projekciju zida pri osvežavanju. Kod pokretnog stražara mora se pratiti i njegovo kretanje. Trenutni zid, litica i dodatni zakloni šalju promene jednom posmatraču. Prikaz poznaje dva profila, jedan zid, jednu ivicu i dve dodatne konveksne prepreke sa ukupno 48 ravni. Izbor, portreti i raspored su za Kaina i jednog probnog saputnika. Pravila prolaska još nisu opšti sistem za više spratova i sposobnosti. Promena visine za vid i dimenzije fizičke kapsule namerno se mogu proveravati odvojeno.

**Predlog za sledeću etapu posle dizajnerove ocene** je jedan prolaz koji se zatvara dok traje kretanje. Na početku koristiti postojeće uključivanje zida. Klik i najava moraju izabrati isto odredište. Kain i krupniji saputnik treba da provere raspoloživ prostor, iskoriste obilazak ako postoji i prijave prepreku ako ga nema. Proveriti Shift red i da li se istog koraka ažurira i vid. Pre patroliranja zatim uporediti pokretnog posmatrača sa nezavisnim zracima. Ova verzija ne dodaje kapije, patroliranje, borbu, skok ni novu vrstu jedinice.

## Ponavljanje i obnova

- [Uputstvo za probu](../README.md#prvi-prolaz). Izvor je na privatnoj grani. Lokalni paket, sirove tabele, snimci i zapisi su u `../Arhiva Codex/Architecture-04_2026-12-24/final/` u odnosu na koren repozitorijuma. `Isprobaj Architecture 04.cmd` koristi `build-b/Sight.pck` i lokalni Godot iz Downloads ili promenljive `BLISS_GODOT`. Izvršna datoteka Godota ostaje spoljna zavisnost.
- SHA-256 paketa od 10.389.556 bajtova je `5e4518017103959dcd44dc86039fef760735d73cba4afd84713090db10c2f29a`. SHA-256 korišćenog programa je `8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c`. Čist izvoz se proverava preko ulaza i proba ponašanja. Dva izvoza istog izvora mogu imati različite bajtove paketa.
- Za obnovu proveriti `SHA256SUMS.txt`, raspakovati `Bliss-Architecture-04.zip` u nov direktorijum i proveriti sve stavke iz `manifest.json`. Unutra su `source/`, pokretač, paket i dokazi. Spisak [Architecture04.sha256](Architecture04.sha256) proverava se iz korena izvora pre uvoza u Godot. Dokumentacioni commit sadrži isti kod igre i testova kao implementacija.
- Za probe postaviti `BLISS_GODOT` i `$pack` na apsolutne putanje. Iz korena repozitorijuma za svaku probu koristiti novu putanju za izlaz. Naredbe ispod daju primer za arhitekturu, putanje i 500 stražara. Za 100 u kadru zameniti `10 490` sa `100 0`. Za [proveru piksela](../tests/check_wall.py) potrebni su Python, NumPy i Pillow. `b-*` u završnoj evidenciji potiče iz provere `aligned-720` navedene u izvornim zapisima. Slike lukova su u `exposure/`.

```powershell
$common = @('--audio-driver', 'Dummy', '--main-pack', $pack, '--fixed-fps', '60')
& $env:BLISS_GODOT @common --headless --script (Resolve-Path tests/architecture.gd)
& $env:BLISS_GODOT @common --headless --script (Resolve-Path tests/route_sweep.gd)
& $env:BLISS_GODOT @common --windowed --disable-vsync --resolution 1280x720 --script (Resolve-Path tests/sight_cost.gd) -- (Join-Path $env:TEMP 'bliss-a04-500.csv') 10 490 navigation
```
