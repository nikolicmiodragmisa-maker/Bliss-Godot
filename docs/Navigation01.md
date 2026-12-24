# Navigation 01 · dijagonala ekrana i prilaz zidu

[Prvi prolaz](../README.md#prvi-prolaz) opisuje ručnu probu. Godot 4.8 pokreće [navigation.tscn](../game/navigation.tscn). Ona nasleđuje [wall.tscn](../game/wall.tscn), koja ostaje kontrolna scena za pravolinijsko kretanje iz Navigation 00. Grana `experiment/navigation-01` polazi od `1f51af70`. Implementacija je na `7e562105`.

## Šta znači desni klik

- [Prilikom klika](../game/field.gd) igra čuva zrak iz trenutnog kadra. Udarac zraka u zid prenosi se uspravno na tlo pod pogođenim delom. Tako se može kliknuti direktno na zid. Za obilazak klikni na vidljivo tlo sa druge strane. U F2 možeš da isključiš **Klik na lice prepreke** ako želiš da ciljaš tlo iza zida.
- [Najava](../game/exposure.gd) i nalog koriste [isti raspored](../game/walk_space.gd). Slobodan cilj zadržava tačne koordinate. Kada celo telo ne staje uz zid, igra proverava normalu na stranicu i kružni luk oko ugla. Kod korekcije dodaje 1,5 cm rezerve na poluprečnik. Od validnih kandidata prednost ima najbliži traženom mestu, a pri izjednačenju onaj bliži liku. Jedan lik dobija oznaku kad se mesto promeni. Oznake K i S za par pokazuju pojedinačne ciljeve. Procena izloženosti odnosi se na ta mesta u trenutnom stavu.
- Na otvorenom par prati uzdužnu osu zida. Na klik u lice zida prvo pokušava da stane uz tu stranu. Pri kliku na tlo oko kraja zida prvo se proveravaju dozvoljeni rasporedi s punim razmakom i istim centrom. Ako treba, par se pomera unutar ruba podloge, pa se koriguju pojedinačna mesta. Kandidati udaljene prepreke izostavljeni su iz korekcije. Ranija proba uz desni rub mape pokazala je da bi bez tog ograničenja drugi član mogao da dobije cilj kod udaljenog zida.
- [Traženje puta](../game/walk_route.gd) počinje pri aktiviranju naloga. Ako nema direktnog prolaza za kapsulu, uglovi proširenih kontura daju moguća skretanja. Svaka veza prolazi fizičku proveru celog tela. A* bira kraći prolaz među proverenim vezama. Geometrija se koristi ponovo za isti poluprečnik do izmene prepreke ili rezerve. Pri pomeranju pokazivača proveravaju se mesta za stajanje. Pretraga puta se tada ne pokreće.
- [Jedinica](../game/unit.gd) čuva isti broj naloga i sprint kroz sva skretanja. S zaustavlja lika, novi nalog menja put, a Shift dodaje naredni cilj. Promena prepreke traži novu proveru aktivnog cilja i prolaza. Ako ranije izabran cilj u međuvremenu postane zauzet, ili nema prolaza, red tog lika se prekida. Promena nivoa zahteva poseban prelaz. Pogled protivnika ne utiče na cenu puta.

## Ugao i parametri

Početni smer je od gornjeg levog ka donjem desnom uglu. [Kamera](../game/camera.gd) uzima u obzir da nagib skraćuje osu Z u ortografskoj projekciji. Na osnovnom kadru ugao zida prema +Z iznosi `atan2(širina × abs(sin(nagib)), visina)`. Pri promeni proporcija prozora kamera se za razliku uglova okreće oko centra pogleda na tlu. Zid, zaklon i ciljevi ostaju na svojim koordinatama. [Pomeranje uz ivice](../game/screen.gd) prati ekran. Panel F2 menja raspoloživi prostor i zum, dok se dijagonala računa prema celom prozoru.

[Panel](../game/tuning_panel.gd) ima 107 kontrola u 14 grupa. **Visoki zid** dobija **Ugao zida** od −90° do 90°. **Kamera i svetlo** dobija **Prilagodi dijagonalu prozoru**. **Navigacija** dobija **Dijagonalu grupe**, **Najbliže slobodno mesto**, **Klik na lice prepreke**, **Obilazak prepreka** i **Rezervu uz prepreku** od 0,5 do 10 cm. Promena ugla zida utiče i na osnovni pravac grupe dok je uključena njena dijagonala. Isključivanje obilaska u toku naloga uklanja automatska skretanja. Provera preklapanja pri izmeni zida koristi lokalne ose i uključuje posmatrača.

## Šta je izmereno

[Proba kretanja](../tests/diagonal.gd) ima 814 provera bez prozora i po 826 u četiri grafička prolaza. Prošli su desni klik na vidljivu stranu, najava i dolazak oba lika, zaobljeni uglovi, tri poluprečnika, oba kraja u oba smera, zid od 10 cm, uklanjanje zida u hodu, sprint, Shift, S, zamena komande, promena parametara, rub mape i drugi nivo. Najmanji izmereni razmak tela od zida na praćenim prolascima bio je 0,014998 m. Za pet uglova zida ukupno 720 provera zaklona na visini mete 1,6 m slaže se s fizičkim zracima.

| Prozor | Ugao zida prema horizontali |
| --- | ---: |
| 1280 × 720 i 1600 × 900 | 29,358° |
| 1024 × 768 | 36,870° |
| 1680 × 720 | 23,199° |
| Posle promene na 1000 × 800 | 38,660° |

[Provera deonica](../tests/route_sweep.gd) kombinuje četiri ugla zida, tri poluprečnika, dva polazišta, 19 uzdužnih i devet poprečnih položaja. Za svih 4.104 izračunatih putanja `test_move` je proverio deonice kapsulom bez sudara. U 1.976 slučajeva cilj se promenio za više od 1 mm. Ova proba izdvaja proračun iz prikaza i animacije. Vreme u tabeli obuhvata poziv za nalaženje puta po već izabranom cilju na lokalnom računaru.

| Vrsta puta | Uzorci | Medijana | 95. percentil |
| --- | ---: | ---: | ---: |
| Prav prolaz | 2.032 | 6 µs | 13 µs |
| Obilazak | 2.072 | 152 µs | 253 µs |

[Obrada komandi](../tests/placement_cost.gd) zasebno meri serije po 100 zamena naloga, 120 uzoraka posle zagrevanja. Za solo klik na otvorenom medijana je 29,51 µs, za par 55,33 µs, a za par na koordinati (10, 0, 0,4) oko 52,15 µs. Poslednja koordinata ima drugačiji odnos prema rotiranom zidu nego u Navigation 00. Serije ne uključuju traženje puta ni kretanje.

## Provera prethodne verzije

Prvo pokretanje starog [testa geometrije](../tests/wall_geometry.gd) na novoj početnoj sceni zabeležilo je 18 grešaka u `wall-c-geometry-console.log`. Stare precizne tačke su izvedene za prednju stranu na X = 10,28 m i prekinut hod na X = 9,32 m. Na kosom zidu imaju drugačije značenje. U izmeni testova `21ad59dc` sve te provere ostaju na izvornoj sceni. Posebna provera glavne scene poredi 12.963 pravca i daljine s fizičkim zracima. Na novom zidu blokirano je 4.200 zraka, a 8.763 prolaze. Sve se slaže sa proračunom zaklona. Ukupno je na istom paketu prošlo 25.965 provera geometrije obe scene u `wall-reference-console.log`.

U [probi putanja](../tests/wall_route.gd) korišćena je prvobitna uspravna orijentacija za poređenje sa snimljenim koordinatama. Svih 20 zapisa sa po 1.000 koraka poklapa se s Navigation 00. Na otvorenom se poklopilo šest parova zapisa simulacije i senzora. U obe grafičke probe panela na glavnoj sceni prošlo je po 270 provera. Prošle su i prethodne provere menija, kamere, sprinta, izbora jedinica, zaklona, visine, litice i udaljenog osmatranja.

## Granice i nastavak

Ovo je proba jednog zida na ravnoj podlozi. Algoritam prihvata i konveksne konture dodatnih prepreka. Nije utvrđena potpunost pretrage u tesnim prolazima između više spojenih prepreka. Članovi dobijaju odvojena odredišta, ali tokom kretanja mogu da prođu jedan kroz drugog. Nema automatskog prelaska preko litice, penjanja ili skoka. Vreme jedne pretrage ne predviđa trošak stotina pokretnih jedinica. Sledeća ručna provera je da li su biranje strane i položaj para uz oba kraja zida prirodni pri ponovljenim klikovima.

## Ponavljanje i obnova

U [odvojenoj kopiji igre](Architecture03.md#ponovljiva-provera) proveri [75 kontrolnih vrednosti](Navigation01.sha256) i izvezi profil Solo. Koristi Godot 4.8 stable `6b1d9928d` Win64. Iz korena repozitorijuma postavi `$godot` i `$pack` na apsolutne putanje. Za svaku seriju snimaka koristi novu putanju `$out`.

```powershell
$diag = (Resolve-Path 'tests/diagonal.gd').Path
$sweep = (Resolve-Path 'tests/route_sweep.gd').Path
& $godot --headless --main-pack $pack --script $diag --fixed-fps 60
& $godot --headless --main-pack $pack --script $sweep --fixed-fps 60
& $godot --windowed --disable-vsync --resolution 1280x720 --main-pack $pack --script $diag --fixed-fps 60 -- $out
```

Ponovi grafičku probu na 1024 × 768 i 1680 × 720 pri 60, zatim na 1600 × 900 pri 120. [Prethodne provere](Navigation00.md#ponavljanje) koriste kontrolnu scenu, dok testovi panela i troška izdavanja komande učitavaju glavnu scenu paketa.

Lokalni direktorijum `../Arhiva Codex/Navigation-01_2026-12-24/final/` sadrži pokretač `Isprobaj Navigation 01.cmd` i paket `build-b/Sight.pck` od 10.377.212 bajtova, SHA-256 `3b9afe43f96d19e2f92ff1f5ea15c1a92c11aca6022d293de19715e0eb427266`. Pokretač koristi instalirani Godot ili putanju iz `BLISS_GODOT`. Prve radne probe ostaju u `dev-a` i `dev-b`. Snimci završne verzije su u `diagonal-60`, `diagonal-120`, `diagonal-43` i `diagonal-wide`. Za vremena koristiti `sweep-console.log` i `placement.json`. Za obnovu proveriti `SHA256SUMS.txt`, raspakovati `Bliss-Navigation-01.zip` u nov direktorijum i proveriti svaku stavku prema `manifest.json`. Program Godot se pribavlja zasebno.
