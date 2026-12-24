# Navigation 00 · provera mesta i površine

[Prvi prolaz](../README.md#prvi-prolaz) opisuje ručnu probu. Ova verzija proverava da li lik može da stane na izdatu tačku. Iza prepreke može postojati slobodno mesto do kojeg prava linija ne vodi. Automatski obilazak ostaje za Navigation 01.

## Pravila u ovoj probi

- [Raspored](../game/walk_space.gd) prvo pokušava postojeći razmak duž Z. Zatim po potrebi proverava poprečni raspored i dve dijagonale. Pobeđuje prvi raspored sa najviše fizički mogućih odredišta. Redosled članova u družini određuje njihove strane. Promena redosleda selekcije i pogled stražara nemaju uticaja na izbor puta.
- [Najava](../game/exposure.gd) i [desni klik](../game/field.gd) koriste isto pravilo i isti izbor podloge. Oznaka K ili S je cilj člana. Znak × ukazuje na nedostupno mesto. Kartice procenjuju pogled na centar svakog cilja u trenutnom stavu. Stvarno telo može ući u vidno polje i ivicom grudi, a sprint i kretanje menjaju izloženost. Skrivanjem konusa ostaju oznake ciljeva.
- [Nalog](../game/unit.gd) pamti tačku, identitet fizičkog objekta i oblik izabrane površine u tekućoj sceni. Poređenje nivoa prethodi obradi dolaska. Hodanje je ograničeno na isti ravni oslonac. Za pravougaone podloge traži se oslonac ispod celog kružnog otiska. Slobodan prostor proverava se kapsulom prema sceni. Nema prelaska između nivoa, proizvoljnih kosina, provere putanje u vazduhu ni sudara članova međusobno.
- Vidljiva visina [zida](../game/wall.tscn) odgovara stvarnom čvrstom obliku. Zasebna prepreka samo za hod na sloju sa maskom 16 postoji ispod 0,65 m da zaobljena kapsula ne pređe nizak zid. Ista maska odvaja ograničenje za hod na litici od stvarnog terena. Na nultoj visini prepreka nestaje. Promene zida, stuba, stene i litice osvežavaju proveru podloge i aktivnog cilja. Ako je izmena stigla u samom fizičkom koraku, jedinica čeka sledeći korak da bi videla novo stanje.
- Svaki lik zadržava sopstveni red. Jedan nalog može sadržati više unutrašnjih skretanja. Provera ih zadaje programski. Zastavica, dvoklik i obaveštenje o ishodu vezani su za nalog. Zamena naloga i S prekidaju stari put. Neuspeh daje razlog samo tom liku. Probni izbor je otkazivanje njegovih preostalih Shift naloga, jer bi preskakanje tačke moglo poslati lika van zaklona. Potrebna je odluka dizajnera posle igranja.
- [F2 → Navigacija](../game/tuning_panel.gd) dodaje devet kontrola. Mogu se promeniti oznake, okretanje rasporeda, poruke, vreme prikaza poruke, dozvola hodanja za svakog lika, visina Kainove fizičke kapsule, poluprečnik saputnika i udeo visine u čučnju. Fizička kapsula u čučnju ne može biti niža od svog prečnika. Podešavanje visine za vid i dalje je zasebno.

## Relevantne provere

[Navigation](../tests/navigation.gd) koristi početnu scenu sa dva lika. Pri kliku na (10, 0, 0,4) prvobitni raspored stavlja Kainov centar 2,5 cm unutar zida. Bez automatskog okretanja Kain dobija „Nema mesta“. Sa okretanjem oba lika završavaju na Z = 0,4 m, na X = 9,275 i 10,725 m. U drugoj probi centar klika je u senci, dok je saputnikovo najavljeno mesto izloženo. Broj provera je 48 bez prozora i po 54 sa prikazom na 1280 × 720 i 1600 × 900.

Pri prvim probama izmena zida nije uvek ulazila u upit istog koraka. Na upravo uključenoj litici oslonac je privremeno bio prazan. Osvežavanje transformacija i provera posle sinhronizacije fizike rešili su oba slučaja. Dodatna provera je otkrila ustajanje pri odbijenom sprintu i povećanje otiska preko ivice mape. Završni paket zadržava čučanj za odbijeni obični i Shift dvoklik i odbija takvo povećanje poluprečnika. Prve dijagnostičke probe nalaze se lokalno u `dev-a` do `dev-e`, a `release` je raniji izvoz pre poslednje dve ispravke. Završni paket i rezultati su u `final`.

Na završnom paketu svih 20 kontrolnih putanja oko zida jednako je sačuvanim putanjama Sight 11. Šest parova simulacije i senzora na otvorenom poklapa se sa kontrolom. U 28 parova snimaka prošlo je 6.000.848 poređenja piksela senke. U svakoj od tri provere projekcije nema neslaganja na 25.454 uzorka. Panel je prošao po 256 provera sa 100 kontrola u 14 grupa, uključujući promene uživo i vraćanje početnih vrednosti. Prošli su sprint, selekcija, meni, kamera, zid, litica, geometrija, visina i udaljeno osmatranje.

## Trošak

[Provera komandi](../tests/placement_cost.gd) poziva obradu klika na istom zraku u serijama od 100 zamena naloga. Posle 20 serija zagrevanja ostaje 120 uzoraka po slučaju. Vrednosti su medijana i 95. percentil prosečnog broja mikrosekundi po nalogu u seriji. Za obrt uz zid Sight 11 služi kao kontrola bez provere mesta. Nema crtanja, kretanja ni računanja obilaska tokom serije.

| Komanda | Sight 11 (µs) | Navigation 00 (µs) |
| --- | ---: | ---: |
| Jedan lik | 7,03 / 7,49 | 25,06 / 26,55 |
| Obojica na otvorenom | 9,02 / 9,44 | 42,17 / 43,86 |
| Obojica uz kraj zida | 8,99 / 9,27 | 66,75 / 69,50 |

Za tabelu su korišćeni `*-isolated-orders.csv` i `placement.json` po završetku drugih proba. Raniji prolaz tokom drugih merenja ostaje van poređenja. Provera više rasporeda uz zid ima veći trošak od izdavanja fiksnih pomeraja. Ponovo meriti kada uvedemo traženje puta.

[Opterećenje osmatranja](../tests/benchmark_sight.py) na 1280 × 720, po 540 kadrova u `performance.json`, jedna meta i jedan prikazani konus. Sa 10 bliskih i 490 udaljenih aktivnih posmatrača medijana je 9,091 ms, a 95. percentil 10,198 ms. Uz ređe udaljeno osmatranje iznose 2,173 i 3,018 ms. Sa 100 bliskih iznose 11,521 i 16,787 ms. Ove brojke ne pokrivaju stotine jedinica u pokretu.

## Identitet i obnova

Grana `experiment/navigation-00`, početak `f42285abf8a98ef1efef88adfbbd155503c7d041`, implementacija `2202b995bd61ac1284efdd683f8d59aa2f1ab329`. Godot 4.8 stable `6b1d9928d`, Windows x64, GL Compatibility. [Kontrolne vrednosti za 72 izvora](Navigation00.sha256) uključuju [glavnu scenu](../game/wall.tscn).

Lokalni direktorijum `../Arhiva Codex/Navigation-00_2026-12-24/final/` sadrži `Isprobaj Navigation 00.cmd`, `build-b/Sight.pck` (10.365.232 bajta, SHA-256 `c116e37926d2c01058c5d1ccc965c888fe64c7626eaf6ff0424ea1755287bf96`), snimke u `nav/` i `nav-120/`, zapisnike i merenja. Za pokretač je potreban Godot 4.8 u Downloads ili promenljiva `BLISS_GODOT`. Za obnovu proveriti `SHA256SUMS.txt`, raspakovati `Bliss-Navigation-00.zip` u novu fasciklu i uporediti fajlove sa `manifest.json`. Paket, izvor i dokazi su u ZIP-u. Godot se nabavlja zasebno.

## Ponavljanje

Iz [odvojene kopije igre](Architecture03.md#ponovljiva-provera) izvezi paket profilom Solo i postavi `$godot` i `$pack` na apsolutne putanje. Sledeće komande se pokreću iz korena repozitorijuma. Svakom prolazu dati nov izlaz. Za drugu grafičku probu promeniti rezoluciju na 1600 × 900 i brzinu na 120.

```powershell
$probe = (Resolve-Path 'tests/navigation.gd').Path
$cost = (Resolve-Path 'tests/placement_cost.gd').Path
& $godot --headless --resolution 1280x720 --main-pack $pack --script $probe --fixed-fps 60
& $godot --windowed --disable-vsync --resolution 1280x720 --main-pack $pack --script $probe --fixed-fps 60 -- $out
& $godot --headless --resolution 1280x720 --main-pack $pack --script $cost --fixed-fps 60 -- $csv
```

Ponoviti poslednju komandu sa paketom Sight 11 i drugim CSV fajlom. Za prethodne provere koristiti [protokol Sight 11](Sight11.md#ponavljanje-i-obnova) sa novom verzijom panela. Za ručno prihvatanje preostaje procena čitljivosti oznaka, ponašanja grupe uz oba kraja zida i prekida Shift reda.
