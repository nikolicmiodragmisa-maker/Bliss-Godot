# Sight 08 · pogled po visini

## Šta se promenilo

Dizajner je proverio [Camera 01](Camera01.md). U ovoj probi i dalje važe horizontalni domet od 15 m, početni ugao od 44°, šrafure i front otkrivanja. Novi uslov je da do bar jednog dela tela postoji otvorena linija pogleda unutar vertikalnog ugla. Zaklon može prekinuti i potvrđen kontakt. [Uputstvo za igranje](../README.md#prvi-prolaz) objašnjava dve probe na mapi.

Kao referenca za ponašanje igrača poslužili su vodiči za [Desperados III](https://www.gamepressure.com/desperados-iii/beginners-guide-tips/zcd044) o povišenim mestima i [Shadow Tactics](https://www.gamepressure.com/shadowtactics/general-advice/z2941d) o delimičnom zaklonu i čučnju. Izvori opisuju ponašanje u igri. Metod geometrije ispod je rešenje za Bliss.

## Od očiju do mete

1. [Profil tela](../game/sight_body.gd) se vezuje za kosti glave, grudi i kukova. [Kainova animacija](../game/gait.gd) i [posmatrač](../game/sentry.gd) čitaju pozu u koraku fizike. Visina očiju polazi od glave uz korekciju od 6 cm. Početak zraka ostaje na horizontalnoj osi posmatrača. Smer prati lice. Položaj glave mete prati i horizontalni pokret unutar otiska. Teme je 12 cm iznad zgloba, grudi su vodoravan disk širine otiska, a tačka nogu je na polovini visine kukova. Ne računaju se šake, oružje i krila.
2. Ugao nagore je 50°, nadole 65°. Oba se podešavaju. Visina se računa u odnosu na stvarni nivo podloge. Dva množitelja od 60 do 160% menjaju samo visine za proveru vida. Dimenzije modela i tela za sudare ostaju iste. Ove vrednosti, položaj očiju i temena i dijagnostika nalaze se u **F2 → Visina i pogled**.
3. Pre provera prepreka senzor odbacuje mete izvan dometa i horizontalnog ugla. Limiti po visini zavise od horizontalnog rastojanja. Pri čučnju u šrafurama i dalje važi prethodno pravilo za nepotvrđenu metu. Ako je najbliži deo grudi izložen, druge tačke ne mogu biti bliže i mogu se preskočiti. Za prikaz zraka proveravaju se sve tri tačke. Zeleni zrak označava vidljiv deo, crveni zaklonjen ili ugaono nedostupan deo. Kada meta ne prođe početnu proveru nema linija.
4. [Uspravna kutija](../game/wall_shadow.gd) se obrađuje analitički. Od duži oko–meta ostaje samo interval koji je unutar visinskog pojasa prepreke. Bliže stranice određuju početak zaklona, a pri pogledu naniže i zadnje stranice određuju njegov kraj. Proveravaju se i preseci diska sa granicama senke. Tako je moguće proviriti pored ivice, videti preko zida i izaći iz zaklona udaljavanjem. Visina za vid prati mrežu zida sve do 5 cm. Staro ograničenje kapsule na sudar sa preprekom visokom bar 65 cm važi samo za kretanje.
5. Ostatak segmenta do kandidata proverava Godotov fizički upit na sloju 4 (maska 8) za liticu i dodatne neprozirne oblike. Po proceni ima najviše tri takva upita. Tokom praćenja postoje procena pre okreta i procena posle okreta. Van dometa, iza potpuno zaklonjenog visokog zida ili uz odloženu mirnu pozu nema tih upita. [Prikaz](../game/sight.gdshader) računa projekciju na obe podloge bez dodatnog slanja zraka iz renderovanja.

## Granice ove probe

[Litica](../game/ledge.gd) je vodoravna ploča na jednoj od dve strane podesive ivice. Visina je 0–6 m. Promena nivoa ispod Kaina zaustavlja trenutnu putanju. Rub privremeno blokira prelazak. Ako se zid i litica preklapaju, zid i dalje polazi od prvobitnog tla. Za čistu probu litice postaviti zid na nulu. Za penjanje, stepenice i skok još nema komandi.

Provera u tri dela je aproksimacija. Konus prikazuje vidljivost za aktuelne visine delova tela na tlu. Za tačan ishod na samoj ivici utiču i širina grudi i pomeraj glave. Generički fizički sloj utiče na detekciju, što je provereno nezavisnim cilindrom. Iscrtavanje zaklona na podlozi trenutno podržava jedan zid i jednu liticu. Pre više prepreka treba uporediti zbirnu vidljivost, posebno uske otvore. I dalje postoji jedna aktivna meta po posmatraču.

## Dokazi

- [Test visina](../tests/height_sight.gd) upoređuje 47.880 preseka sa Godotovom nezavisnom proverom. Obuhvaćeno je šest visina zida, sedam visina krajnje tačke, 19 uglova i 60 rastojanja. Svi se podudaraju. Posebne provere obuhvataju milimetar uz rub, tangenciju i delimično izložene grudi na granici vertikalnog ugla.
- Na zidu visine 5 cm izložene su sve tri tačke. Na 1,60 m u blizini zida vidi se samo glava. Na istom mestu, nakon promene stava, nema otvorene linije pogleda. U ovoj pozi oči su bile na 1,686 m, a teme mete na 1,734 m u stajanju i 1,455 m u čučnju. Na litici od 4 m vidi se glava blizu gornjeg ruba, dalje od ruba nestaje. U obrnutom smeru podnožje je skriveno, a udaljavanjem od podnožja glava ponovo postaje vidljiva.
- [Kretanje po litici](../tests/ledge_walk.gd) ima 1.893 uspešne provere. Ista putanja, stanja, front i smer zabeleženi su sa vidljivim konusom, uz dijagnostiku i posle uklanjanja konusa. [Prethodna kontrola](Camera01.md) je zadržana za poređenje. Poklopilo se svih 20 putanja bez grafike oko originalnog zida, šest zapisa na otvorenom i tri zapisa sprinta. Ponovo je prošlo 13.000 provera geometrije. U 28 parova snimaka nema probijanja boje u zaklon. Panel ima 66 kontrola u 10 grupa.

## Cena novih provera

Isti računar i [isti protokol](Camera01.md#merenja-24-decembra-2026) za obe verzije. Ryzen 5 5600H, RTX 3050 Laptop, OpenGL Compatibility na 1280 × 720, po 540 izmerenih kadrova u tri ponavljanja. P95 označava vreme unutar kog se završilo 95% kadrova. Posmatrači sa odvojenim kosturima dele jednu metu i jedan zid. Samo jedan konus je prikazan.

| U kadru | Udaljeni | Camera 01 medijana, ms | Sight 08 medijana, ms | Sight 08 P95, ms |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 0 | 1,328 | 1,352 | 3,254 |
| 10 | 0 | 2,047 | 2,119 | 4,243 |
| 100 | 0 | 9,091 | 10,494 | 11,378 |
| 10 | 90 | 2,925 | 3,111 | 4,047 |
| 10 | 240 | 4,786 | 5,275 | 6,061 |
| 10 | 490 | 8,194 | 8,655 | 9,184 |

[Posebna proba](../tests/height_cost.gd) ponavlja 500 procena na istoj pozi u seriji. Svaki rezultat je medijana 540 serija. Ovo su izolovane provere senzora. Vreme celog kadra sa toliko istovremeno bliskih posmatrača, navigacijom i borbom ostaje nepoznato.

| Položaj mete | Camera 01, ms | Sight 08, ms | Fizički zraci po proceni u Sight 08 |
| --- | ---: | ---: | ---: |
| Van dometa | 0,401 | 0,269 | 0 |
| Otvoreno | 0,406 | 2,439 | 1 |
| Potpuno skrivena iza zida | 0,863 | 6,212 | 0 |
| Vidi se glava preko zida | — | 8,057 | 1 |
| Iza ruba litice | — | 6,823 | 3 |

Projekcija i provera više delova tela koštaju i kada nema fizičkih zraka. Mešovita serija od 500 upita same geometrije sa zidom porasla je sa 0,749 na 1,115 ms. Pre povećavanja broja istovremenih posmatrača u blizini treba ispitati rano odbacivanje potpuno skrivenih otisaka, uz obaveznu kontrolu za izloženu glavu i bočne ivice.

## Reprodukcija

Grana `experiment/sight-08` polazi od `af0a8c61`, implementacija `32ad5e7b0ccbcb7ff123ae487e241f5acbc8a420`, Godot 4.8 stable `6b1d9928d`, [wall.tscn](../game/wall.tscn). [Kontrolne vrednosti](Sight08.sha256) obuhvataju 63 fajla igre. `build-b/Sight.pck` ima 10.319.872 bajta i SHA-256 `d4c5329c106d2adcaf01934263cbae9f601a22a6b0ceae5f16eedf1485ea9a51`.

Za [izvoz](Architecture03.md#ponovljiva-provera) koristi novu kopiju izvora. U PowerShellu su `$pack` i `$old` pune putanje do Sight 08 i Camera 01, a `$out` je prazna postojeća fascikla.

```powershell
$g = $env:BLISS_GODOT
foreach ($name in 'height_sight','ledge_walk','wall_height','wall_geometry') {
    & $g --headless --main-pack $pack --fixed-fps 60 --script (Resolve-Path "tests/$name.gd").Path | Out-Host
    if ($LASTEXITCODE) { throw $name }
}
& $g --windowed --disable-vsync --resolution 1280x720 --fixed-fps 60 --main-pack $pack --script (Resolve-Path tests/height_sight.gd).Path '--' "$out/height-field" | Out-Host
python tests/benchmark_sight.py "$out/baseline" --engine $g --pack $old
python tests/benchmark_sight.py "$out/performance" --engine $g --pack $pack
foreach ($i in 1,2,3) {
    $packs = @{
        camera = $old
        height = $pack
    }
    $order = if ($i -eq 2) { 'height','camera' } else { 'camera','height' }
    foreach ($key in $order) {
        & $g --headless --main-pack $packs[$key] --fixed-fps 60 --script (Resolve-Path tests/height_cost.gd).Path '--' "$out/cost-$key$i.csv" | Out-Host
        if ($LASTEXITCODE) { throw $key }
    }
}
```

U `cost-*.csv` grupisati kolonu `usec` po verziji i po `case`, pa podeliti medijanu sa 1.000. Za ranije putanje i slike koristiti [protokol zida](Sight07.md#ponavljanje), [sprinta](Sprint01.md#reprodukcija) i [kamere](Camera01.md#ponavljanje-i-obnova). Analiza slika zahteva Python 3, NumPy i Pillow.

Lokalna arhiva `../Arhiva Codex/Sight-08_2026-12-24/final/Bliss-Sight-08.zip` čuva izvor, pokretač, paket, logove i merenja, uključujući `height-field/`, `costs.json`, `baseline.json`, `performance.json` i `statistics.json`. Stari paket ostaje u prethodnoj arhivi. Proveri `SHA256SUMS.txt`, raspakuj u praznu fasciklu i proveri sve kontrolne vrednosti iz `manifest.json`. Godot se može zadati kroz `BLISS_GODOT`.
