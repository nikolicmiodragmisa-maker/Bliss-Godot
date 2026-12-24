# Sight 10 · pregled zaklona u čučnju

[Prva proba](../README.md#prvi-prolaz) u Godotu 4.8 koristi [wall.tscn](../game/wall.tscn). Grana `experiment/sight-10` nastavlja [Sight 09](Sight09.md) na `ac1a6e81`, implementacija `5158e5bf2c9ad7a38cb2e7d07280c1389ac7a152`. [Kontrolne vrednosti](Sight10.sha256) obuhvataju 68 izvora igre.

## Šta se vidi pre komande

U prethodnoj verziji je čučanj u [senčeru](../game/sight.gdshader) skraćivao projekciju do bliže zone. Na otvorenom je nestajalo svih 7.739 obojenih piksela u kontrolnom isečku. Sada visina posmatrača, domet, uglovi i fizičke prepreke određuju dokle se može videti uspravna meta. Čučanj ostavlja tu informaciju na tlu. Praznine između lukova su deo šare.

- **Bez selekcije** prikazan je pogled posmatrača na neutralnu uspravnu visinu od 1,734 m. Možeš je promeniti preko **F2 → Lukovi i izloženost → Visina bez selekcije**. Senke prate prepreke i pogled. Promena stava ili veličine članova družine ne menja ovaj prikaz pri istom smeru pogleda. Nema grupnih tačkica ni kartica.
- **Jedan lik** koristi sopstvenu referentnu visinu u stajanju. Dalja zona ostaje iscrtana lukovima i kada čučne. I u bližoj zoni lukovi se pojavljuju tamo gde prepreka skriva referentni čučanj, a glava uspravnog lika može da viri. Prekidač **Lukovi iza niskog zaklona** kontroliše taj dodatak.
- **Dva lika** vide zbir otvorenih područja. Lukovi u bližoj zoni označavaju da se obojica tu mogu sakriti u čučnju. Tačkice upozoravaju na razliku između članova u trenutnom stavu ili pri ustajanju. Obojica mogu da budu skrivena sada, a da pri ustajanju samo viši bude izložen. Tačkice pojačavaju delove svakog luka, a ostatak luka ostaje vidljiv.
- [Oznaka uz kursor](../game/exposure.gd) računa trenutni stav izabranog lika. **Stabilne visine uz kursor** biraju između referentnog stava i visina iz animacije za tu procenu. Oznaka se odnosi na centar iste tačke za oba lika. Na samoj ivici stvarna detekcija zavisi i od širine grudi, pomeraja glave i grupnog razmaka. [Posmatrač](../game/sentry.gd) prati i neizabrane likove. Čučanj na otvorenom i dalje ne prekida već potvrđeno otkrivanje.

## Poređenje sa Desperados III

U [razgovoru sa kreativnim direktorom Dominikom Abeom](https://www.gamedeveloper.com/design/designing-the-real-time-stealth-and-combat-of-i-desperados-iii-i-) objašnjeno je kako informacije o bezbednosti prolaza u čučnju pomažu igraču da proceni plan. [Vodič o šunjanju i vidnom polju](https://www.gamepressure.com/desperados-iii/exploration-and-sneaking/zdd045) takođe opisuje šaru iza prepreka i oznaku za proveru mesta. Bliss koristi koncentrične lukove, poređenje dva profila i oznaku uz kursor. Za više neprijatelja ostaje otvorena ranije predložena trajna oznaka na tlu. Izvori opisuju ponašanje za igrača. Tehnika preseka, referentne visine i pravila potvrde pripadaju ovoj probi.

## Provera

[Proba za čučanj](../tests/planning_cone.gd) poredi iste delove mape sa vidljivim i skrivenim konusom. U prvoj verziji provere fiksni pravougaonik na većoj rezoluciji zahvatao je i model saputnika. Korišćenjem koordinata tla isti deo terena se proverava na obe rezolucije.

| Paket i rezolucija | Pikseli u isečku | Obojeni u stajanju | Obojeni u čučnju |
|---|---:|---:|---:|
| Sight 09 · 1280 × 720 | 26.322 | 7.739 | 0 |
| Sight 10 · 1280 × 720 | 26.322 | 7.739 | 7.739 |
| Sight 10 · 1600 × 900 | 41.272 | 11.706 | 11.706 |

Prošlo je po 46 provera na obe rezolucije. Poklopili su se položaji svih osvetljenih piksela u isečku pri promeni stava jednog ili oba lika. Provereni su promena visine bez izbora, senka zida, stub, stena, oznaka uz kursor, skrivanje pre potvrde, praćenje nakon potvrde i prekid pogleda iza visokog zida. Panel ima 89 kontrola u 13 grupa. Po 231 provera panela uključuje povratak početnih vrednosti.

Na po 25.454 tačke u tri prolaza [projekcije zaklona](../tests/cover_projection.gd) nisu pronađene razlike u odnosu na Godotove fizičke zrake. Uzorkuje se otvoreno tlo u bližoj zoni i preskaču rubovi sa različitim rezultatima na 5 cm. U [proveri zida](../tests/check_wall.py) svih 28 parova slika prošlo je bez prodora boje u senku kroz 6.000.848 poređenja. Svih 20 zapisa kretanja uz zid poklapa se sa Sight 09. Šest simulacija na otvorenom od po 1.440 koraka sa prikazanim, skrivenim i uklonjenim konusom daje iste zapise simulacije i senzora. Prošle su i provere selekcije, sprinta, kamere, visine, litice i udaljenog osmatranja.

Sa dva lika, tri prepreke i procenom uz kursor medijane za tri serije od po 180 kadrova iznose 2,197, 2,202 i 2,218 ms. [Test opterećenja](../tests/benchmark_sight.py) koristi jednu metu, jedan prikazani konus i zid, Ryzen 5 5600H i RTX 3050 Laptop, OpenGL, 1280 × 720, bez vertikalne sinhronizacije, 540 kadrova po postavci. Udaljeni posmatrači u tabeli su aktivni.

| Bliski i udaljeni posmatrači | Sight 09 medijana | Sight 10 medijana | Sight 10 95. percentil |
|---|---:|---:|---:|
| 10 i 490 | 8,665 ms | 8,947 ms | 10,130 ms |
| 100 i 0 | 10,754 ms | 11,819 ms | 15,861 ms |

Razlike uključuju promene opterećenja računara između merenja. Za procenu troška kretanja i borbe stotina likova potrebna je zasebna scena.

## Kako ponoviti

Za [odvojeni izvoz](Architecture03.md#ponovljiva-provera) koristi Godot 4.8 stable `6b1d9928d`. U PowerShellu zadaj pune putanje do programa u `$g`, paketa Sight 10 u `$pack`, paketa Sight 09 u `$old` i prazne postojeće fascikle u `$out`. Komande pokreni iz korena repozitorijuma.

```powershell
$probe = (Resolve-Path tests/planning_cone.gd).Path
& $g --windowed --disable-vsync --resolution 1280x720 --fixed-fps 60 --main-pack $old --script $probe '--' "$out/control" baseline | Out-Host
& $g --windowed --disable-vsync --resolution 1280x720 --fixed-fps 60 --main-pack $pack --script $probe '--' "$out/planning" | Out-Host
& $g --windowed --disable-vsync --resolution 1600x900 --fixed-fps 120 --main-pack $pack --script $probe '--' "$out/planning-120" | Out-Host
```

Nastavi [proverama grupe i zaklona](Sight09.md#ponavljanje-i-obnova) uz paket Sight 10. Snimci su u `control/`, `planning/`, `planning-120/` i `exposure/`. Za proveru pune obojene površine [test projekcije](../tests/cover_projection.gd) privremeno isključuje šaru niskog zaklona. Tu šaru zasebno proverava `planning_cone.gd` sa uključenim prekidačem.

Lokalna arhiva `../Arhiva Codex/Sight-10_2026-12-24/final/Bliss-Sight-10.zip` sadrži izvor, pokretač, snimke, merenja i `build-b/Sight.pck` od 10.347.720 bajtova sa SHA-256 `79468a05da8f3c1593665d2a8152beadb4332a2fcd601d0434898f0e067f9725`. Pokretač `Isprobaj Sight 10.cmd` koristi Godot iz Downloads ili promenljivu `BLISS_GODOT`. Pre obnove proveri `SHA256SUMS.txt`, raspakuj u novu fasciklu i proveri sve fajlove preko `manifest.json`.
