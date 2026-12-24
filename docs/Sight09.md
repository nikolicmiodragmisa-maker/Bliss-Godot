# Sight 09 · lukovi i izloženost prema selekciji

Na grani `experiment/sight-09` implementacija `9a3dbc245922b581fdc14084634290791944ab85` nastavlja [Sight 08](Sight08.md) na `cd032b0c`. Godot 4.8 stable `6b1d9928d`, [glavna scena](../game/wall.tscn), [68 izvora](Sight09.sha256). [Kratka proba](../README.md#prvi-prolaz) počinje sa 3 i zidom od 2,05 m.

## Vid i prikaz

[Field](../game/field.gd) čuva prisutne i izabrane jedinice. Igra počinje sa Kainom. Prvi izbor 2 ili 3 dodaje saputnika iz [iste scene](../game/hero.tscn) sa plavom oznakom i skalom 1,38. Svaki lik ima svoj stav, fizičko telo, red naloga i identifikatore sprinta. Zajednička komanda postavlja ih na suprotne strane klika po osi Z sa razmakom 1,45 m. Još nema obilaženja, međusobnog izbegavanja ni sistema regrutacije.

[Posmatrač](../game/sentry.gd) meri sve prisutne likove pre nego što pošalje podatke za prikaz. Jedan narandžasti front napreduje do najbližeg vidljivog dela. Potvrdu čuva po vidljivim metama, tako da skriveni saputnik u daljoj zoni ne nasleđuje otkrivanje. Selekcija menja primaoce komandi i procenu izloženosti. Ako niko nije izabran, prikazuje se rizik za sve prisutne.

[Konus](../game/sight.gdshader) koristi 19 lukova na početnim vrednostima. Zaokružuje broj lukova da se cela šara uklopi u dalju zonu. Između njih je vidljiv teren. Ostaju pokretni front i okvir bliže površine. Tačke označavaju delimičnu izloženost, a boje i dalje prate fazu otkrivanja. [Oznaka uz kursor](../game/exposure.gd) prikazuje procenu za svakog izabranog lika zasebno.

**Granica preciznosti.** Prikaz procenjuje oba lika na istoj tački tla, sa tri visine u trenutnom stavu. Stabilne visine smiruju ivicu zaklona tokom animacije i mogu se isključiti u F2. Na samoj ivici stvarni ishod zavisi i od pomeraja glave, širine grudi i razmaka između konačnih položaja likova. [Telo](../game/sight_body.gd) za detekciju uvek prati animaciju.

[Stub i stena](../game/cover.gd) koriste iste temene tačke za mrežu, fizičko telo i ravni za presek zraka. Stub ima 16 stranica. Stena je jedan asimetričan konveksni oblik. Imaju ukupno 38 ravni od predviđenih 48. Za svaki deo tela proveravaju se zid, litica i oba nova oblika pre objedinjavanja vidljivosti. Prikaz je ograničen na dve mete, jedan zid, jednu liticu, jedan stub i jednu stenu. Osnove prepreka ostaju na početnoj visini tla. Za samostalnu probu litice isključi ostale prepreke. Šupljine i proizvoljan broj prepreka ostaju otvoreni.

## Provere na računaru dizajnera

- [Izbor i kontakt](../tests/selection_sight.gd) prošli su 36 provera bez grafike i po 48 pri 60 i 120 kadrova u sekundi. Kod zaustavljenog pogleda i zida od 2,05 m samo je viši lik otkriven i kad je selektovan Kain. U odvojenoj probi visoki zid ostavlja izložene grudi pored ivice, niski stub ostavlja glavu, a zajedno skrivaju sve. Proveren je i povratak vidljivosti dalje od podnožja zida.
- [Poređenje slike i fizičkih zraka](../tests/cover_projection.gd) na slobodnom tlu u punoj zoni preskače rubove sa nejednakim uzorcima na 5 cm. U četiri postavke 6.303 + 6.296 + 6.406 + 6.449 tačaka po prolazu, bez razlike u tri prolaza. U daljoj zoni [provera zida](../tests/check_wall.py) u prisustvu snimka `exposure/arcs.png` proverava sredinu lukova i praznine zasebno. U 28 parova slika i 6.000.848 poređenja u zaklonu nema probijanja boje.
- [Panel](../tests/tuning_panel.gd) ima 87 kontrola u 13 grupa. Prošlo je po 227 provera na 1280 × 720 i 1600 × 900. Prošle su i provere visine, litice, kamere, sprinta i udaljenog osmatranja. Sa Sight 08 poklapaju se svih 20 zapisa uz zid i šest simulacija na otvorenom od po 1.440 koraka.
- Sa dva lika, tri prepreke i prikazom uz kursor medijane tri serije od po 180 kadrova su 1,98, 1,97 i 1,90 ms. To je mala scena sa jednim posmatračem. Širi [test opterećenja](../tests/benchmark_sight.py) koristi jedan prikazani konus, jednu metu i jedan zid. Računar ima Ryzen 5 5600H i RTX 3050 Laptop. OpenGL, 1280 × 720, bez vertikalne sinhronizacije, 540 kadrova po postavci.

| Bliski i udaljeni | Sight 08 medijana | Sight 09 medijana | Sight 09 P95 |
|---|---:|---:|---:|
| 1 i 0 | 1,352 ms | 1,315 ms | 1,521 ms |
| 100 i 0 | 10,494 ms | 10,754 ms | 11,445 ms |
| 10 i 490 | 8,655 ms | 8,665 ms | 9,469 ms |

P95 je granica unutar koje se završilo 95% izmerenih kadrova. Merenja ne obuhvataju stotine bliskih parova meta i posmatrača u pokretu, borbu ili navigaciju.

## Ponavljanje i obnova

Za izvoz u praznoj fascikli koristi [postupak za Godot 4.8](Architecture03.md#ponovljiva-provera). Podesi `$g` na Godot, `$pack` na izvezeni paket i `$out` na punu putanju postojeće prazne fascikle. Iz korena repozitorijuma pokreni sledeće provere.

```powershell
& $g --headless --main-pack $pack --fixed-fps 60 --script (Resolve-Path tests/selection_sight.gd).Path | Out-Host
foreach ($name in 'selection_sight','cover_projection') {
    $where = if ($name -eq 'selection_sight') { 'exposure' } else { 'projection' }
    & $g --windowed --disable-vsync --resolution 1280x720 --fixed-fps 60 --main-pack $pack --script (Resolve-Path "tests/$name.gd").Path '--' "$out/$where" | Out-Host
    if ($LASTEXITCODE) { throw $name }
}
python tests/benchmark_sight.py "$out/performance" --engine $g --pack $pack
```

Ponovi [prethodne provere](Sight08.md#reprodukcija) sa ovim paketom, uključujući [putanje oko zida](Sight07.md#ponavljanje). Analiza slika zahteva NumPy i Pillow.

Lokalna arhiva `../Arhiva Codex/Sight-09_2026-12-24/final/Bliss-Sight-09.zip` sadrži izvor, dokaze i `build-b/Sight.pck` od 10.345.672 bajta. SHA-256 paketa je `1d622769b633781ffb84066217a2deb9e43e218cc5ede9c00c271bec5dc30c21`. Pokretač `Isprobaj Sight 09.cmd` koristi Godot iz Downloads ili promenljivu `BLISS_GODOT`. Pre obnove proveri `SHA256SUMS.txt`, raspakuj u novu fasciklu i proveri sve kontrolne vrednosti iz `manifest.json`. Snimci su u `exposure/`, očitavanja u `projection*-console.log`, `statistics.json` i `performance.json`.
