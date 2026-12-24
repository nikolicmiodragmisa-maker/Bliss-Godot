# Architecture 03 · pogled bez nacrtanog konusa

**Rezultat.** Na istoj putanji od 1.440 koraka Raziel vidi Kaina jednako kada je konus prikazan, sakriven tasterom V ili potpuno uklonjen pre ulaska scene u stablo. Sva tri režima prošla su na 60 i 120 kadrova u sekundi sa fizikom na 60 Hz. Za poređenje je korišćen Godot 4.8, OpenGL Compatibility, 1280 × 720 i izvorna kamera.

## Šta se promenilo

[Senzor](../game/sentry.gd) pamti lokalnu orijentaciju prema licu i računa `sight_basis` u prostoru sveta. Pre okreta proverava da li meta još sme da usmerava pogled. Posle okreta koristi novi smer za dodir, front i potvrdu. Prikaz dobija kopiju orijentacije. Strelica i oznaka koriste podatke senzora i kada čvor `Cone` izostane.

Od 46 fajlova igre promenjen je samo `game/sentry.gd`. Ostaju potrebni animirani `Guard`, `Direction` i `Alert`. Ova proba pokriva jednog posmatrača i jednu metu na ravnom terenu. Uklanjanje kostura, zaklanjanje zidom, više meta i brzina igre pod opterećenjem nisu ispitani.

## Identitet i merenja

| Podatak | Vrednost |
| --- | --- |
| Grana i izvorni commit | `experiment/architecture-03` od `bdb431c699c2bfd6062fe2d5e1b0c14d65e062ac` |
| Implementacija | `824d0493d30522ed5ad9f2a47758c2cda5ad403b` · [izvori](Architecture03.sha256) |
| Kontrola | `sight-06` · `2c411d3f` · [izvori](Sight06.sha256) · lokalni paket `focus-e` |
| SHA-256 novog paketa | `d01adf11778fa31cd805262fd30fbfb5134a3cff58b1d015c53b98e83c410758` · 10.271.880 bajtova |
| SHA-256 uporedivog zapisa simulacije | `a20bd4f14e13228c242b44446f7b3c233a36e61b883f08985eeff99597f6d58a` |
| SHA-256 zasebnog zapisa senzora u svih šest novih prolaza | `42ec4f5f07b313911ca129c88acde772fdf5d908c3665378f5ec593310213b6b` |

[Spoljna provera](../tests/sight_route.gd) šalje 15 naloga za kretanje i četiri promene stava preko ulaza prozora. Uzima uzorak pre slanja narednog događaja. Smer lica izvodi iz kostura i matrice vezivanja glave. Za izvorni paket prvo je reprodukovala oba tempa i svih osam kolona iz starog `focus.csv` pri preciznosti tog zapisa. Kolone su `tick,x,z,low,head_deg,body_deg,front_m,state`, sa šest decimala za položaj i uglove i sedam za front.

| Provera | Ishod |
| --- | --- |
| Novi paket, 3 režima × 2 tempa | Svih 8.640 redova odgovara kontroli. Promene stanja su na koracima 30, 103, 181, 251 i 1.267. |
| Pravac senzora i nalozi | Posebno poređenje svih šest `sensor.csv` daje identične fajlove. Kontrola koristi smer lica, pa poređenje sa njom obuhvata samo naloge i ulaze iz te datoteke. |
| Izvorne vizuelne provere | 75/75 provera na standardnoj putanji pri oba tempa i na obrnutom obilasku izbliza pri 60. Svih 51 PNG snimaka i tri para zapisa `focus.csv` i `frames.csv` identični su arhivi. |
| Dodir, gubitak, bočne granice i okret | 76/76 provera. Kontakt je zadržan na svih 16 nametnutih kružnih putanja. |
| Geometrija | 20.864 slučaja kružnog otiska i 14.650 uzoraka sektora, bez greške. |
| [Namerno poremećen prikaz](../tests/sight_geometry.gd) | Osam provera uključuje okretanje crteža za 180°, uklanjanje tokom rada, promenu dometa i ugla, okret roditelja i metu u vrhu. Sve su prošle. |

**Prva odstupanja i ponavljanje.** U početnom prolazu bez grafike na originalnom paketu prvi različit zapis je ugao glave na koraku 391, −3,132660° umesto −3,132661°. Kasnije se razlikuju i pojedine koordinate. Front i stanja se poklapaju. Uzrok razlike nije utvrđen. Tačno poređenje koristi izvorni grafički režim, uz istu toleranciju i isti očekivani zapis. Prvi uvoz je prijavio grešku bezbednog upisa. Ponovljen je u drugoj svežoj kopiji bez izmene bezbednosnih podešavanja. Za probu je korišćen isključivo drugi izvoz. Pri prvom poređenju snimaka normalan prolaz sa opcijom `skin` pogrešno je uparen sa obrnutim. Ponovna provera prema odgovarajućim ulazima manifesta potvrđuje sve navedene rezultate.

## Ponovljiva provera

Koristi novu kopiju projekta i novu izlaznu fasciklu. Primer za PowerShell polazi od korena repozitorijuma. Promenljiva `BLISS_GODOT` treba da pokazuje na Godot 4.8. Testovi se nalaze van direktorijuma igre.

```powershell
$out = (New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid().ToString()))).FullName
$pack = Join-Path $out 'Sight.pck'
$script = (Resolve-Path 'tests/sight_route.gd').Path
& $env:BLISS_GODOT --headless --path game --import | Out-Host
if ($LASTEXITCODE) { throw 'Uvoz nije uspeo' }
& $env:BLISS_GODOT --headless --path game --export-pack Solo $pack | Out-Host
if ($LASTEXITCODE -or !(Test-Path -LiteralPath $pack)) { throw 'Izvoz nije uspeo' }
& $env:BLISS_GODOT --headless --main-pack $pack --fixed-fps 60 --script (Resolve-Path 'tests/sight_geometry.gd').Path | Out-Host
if ($LASTEXITCODE) { throw 'Proveri geometriju' }
foreach ($rate in 60,120) {
    foreach ($mode in 'visible','hidden','absent') {
        $dir = Join-Path $out "$mode$rate"
        & $env:BLISS_GODOT --main-pack $pack --script $script --fixed-fps $rate --audio-driver Dummy --windowed --resolution 1280x720 --disable-vsync '--' $dir $mode | Out-Host
        if ($LASTEXITCODE) { throw "Proveri $dir" }
        $sensor = (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $dir 'sensor.csv')).Hash
        if ($sensor -ne '42ec4f5f07b313911ca129c88acde772fdf5d908c3665378f5ec593310213b6b') { throw "Razlika smera ili naloga u $dir" }
    }
}
```

Za originalni paket koristi režim `control` i zaseban prazan izlaz po tempu. Za svaki prolaz zahtevaj svih 1.440 redova i proveri da log nema greške. Pri razlici uporedi prvi različit red, prethodni red i komandu. Tačan SHA-256 je referenca za korišćeno okruženje. Prenosivost rezultata na druge grafičke drajvere ostaje otvorena.

Lokalni tragovi su u `../Arhiva Codex/Architecture-03_2026-12-24/`. Arhiva izvornog Sight 06 sadrži dodatne provere slike i geometrije. GitHub čuva aktivne izvore, dve nezavisne skripte i dokumentaciju. Za sledeću odluku ostaje proba osećaja u slobodnom igranju i prihvatanje izmene pre prelaska na prvi zid.
