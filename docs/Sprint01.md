# Sprint 01 · kontrole i trošak prikaza

**Desni dvoklik ubrzava jednu deonicu.** Čim prihvati prvi klik, Kain počinje da se kreće. Ako drugi klik stigne u roku od 350 ms, najviše 18 piksela od prvog i 0,75 m po tlu uz isti Shift, ubrzava se poslednji važeći nalog. Odredište ostaje na prvoj tački. Dva prstena potvrđuju sprint. Ako je lik već stigao, naredni klik je novi nalog.

| Početni režim | Brzina po pravcu | Vreme za 7,68 m |
| --- | ---: | ---: |
| Šunjanje | 1,28 m/s | 6 s po računu |
| Obično kretanje | 2,56 m/s | izmereno 3 s |
| Sprint | 3,84 m/s | izmereno 2 s |

[Ulaz](../game/field.gd) beleži vreme klika pre koraka fizike. [Jedinica](../game/unit.gd) čuva sprint uz nalog. Shift i dvoklik dodaju jednu sprint deonicu. Kada ona počne, Kain ustaje i ostaje uspravan po dolasku. Space prelazi u čučanj i otkazuje tekući sprint. Novi običan nalog, dolazak i S takođe završavaju sprint. [Animacija](../game/gait.gd) koristi postojeći klip `Run` u tempu ostvarene brzine. Sitne korekcije sudara unutar sigurnosne margine tela više ne održavaju hod uz zid. Obilazak i prekid nedostupnog naloga ostaju za zasebnu probu.

## Panel

U [glavnoj sceni](../game/wall.tscn) dugme **Parametri** i **F2** otvaraju i zatvaraju panel. Esc ga zatvara. Igra teče i dalje, a kamera oslobađa prostor sa desne strane. Klizači šalju promene dok ih vučeš. Vrednost na kraju reda vraća samo taj broj na početnu vrednost. Dugme na dnu vraća sve vrednosti. Podešavanja ostaju do izlaska iz igre, uključujući zatvaranje i ponovno otvaranje panela.

| Grupa | Broj | Šta menja |
| --- | ---: | --- |
| Kretanje | 5 | Osnovna brzina, sprint i šunjanje u procentima osnovne brzine, vreme prepolovljavanja greške pri okretu i dozvola za dvoklik. |
| Percepcija | 10 | Domet, ugao, udeo pune zone, vreme širenja i brzina opadanja fronta. Odvojeno se podešavaju otkrivanje, praćenje, vidljivost i intenzitet konusa i prikaz oznaka. |
| Jedinice · Kain | 5 | Čučanj, fizički poluprečnik za vid i sudar, prelaz stava u mestu, veličina kruga selekcije i dodatni zlatni krug stvarnog otiska. |
| Jedinice · Raziel | 8 | Ritam osmatranja, brzina i granica okreta glave, pamćenje smera, ugao i trajanje koraka, brzina i prag okreta tela. |
| Komande | 4 | Vremenska i prostorna tolerancija dvoklika i trajanje oznake odredišta. |
| Visoki zid | 6 | Uključivanje, dužina, debljina, visina prikaza i položaj na tlu po X i Z. |
| Kamera i svetlo | 6 | Zum, korak točkića, energija sunca i ambijenta, ekspozicija i senke. |

[Kontrole](../game/tuning_ui.gd) su odvojene od [veza sa modulima](../game/tuning_panel.gd). F2 ne zaustavlja simulaciju. Promena konusa odmah usklađuje detekciju i crtež. Izmena prepoznavanja klikova važi za sledeću komandu, a podešavanja već započetog okreta za sledeći par koraka. Prikaz visine zida ostaje u rasponu visokog zaklona. Senzor koristi projekciju na tlo. Kada bi zid preklopio Kaina, panel odbija preklapanje i prikazuje upozorenje. Pri vraćanju svih vrednosti zid ostaje isključen ako Kain zauzima njegovo početno mesto.

Prikazani parametri služe za probe u ovoj sceni. Referentne brzine animacionih klipova, vezivanje kostura, numeričke tolerancije geometrije i stanje simulacije ostaju u kodu. Na ekstremnim brzinama treba proveriti kako izgledaju koraci i prelazi.

## Reprodukcija

Godot 4.8, 60 fizičkih koraka u sekundi. U novoj kopiji izvezi paket prema [postupku za izvoz](Architecture03.md#ponovljiva-provera). Skripte u `tests` rade izvan paketa. Primer za PowerShell koristi novu praznu fasciklu `$out`, putanju paketa `$pack` i putanju do Godota `$env:BLISS_GODOT`. Za Python skripte koristi Python 3.

```powershell
$ui = (Resolve-Path tests/tuning_panel.gd).Path
$pace = (Resolve-Path tests/sprint.gd).Path
foreach ($res in '1280x720','1600x900') {
    & $env:BLISS_GODOT --main-pack $pack --windowed --resolution $res --disable-vsync --fixed-fps 60 --script $ui '--' (Join-Path $out "panel-$res") | Out-Host
    if ($LASTEXITCODE) { throw $res }
}
foreach ($rate in 60,120) {
    & $env:BLISS_GODOT --main-pack $pack --windowed --resolution 1280x720 --disable-vsync --fixed-fps $rate --script $pace '--' (Join-Path $out "pace-$rate") frames | Out-Host
    if ($LASTEXITCODE) { throw $rate }
}
python tests/benchmark_sight.py (Join-Path $out 'performance') --engine $env:BLISS_GODOT --pack $pack
```

Za ponovnu obradu već sačuvanih podataka pozvati [benchmark_sight.py](../tests/benchmark_sight.py) samo sa putanjom do fascikle `performance`. Za kontakte na obe ivice koristiti [protokol Sight 07](Sight07.md#ponavljanje). Za otvoreno polje koristiti [protokol Architecture 03](Architecture03.md#ponovljiva-provera).


## Provera 24. decembra 2026.

Grana `experiment/sprint-01` nastavlja `experiment/sight-07` sa `109279c8`. Sprint i merenja su na `4b38d34d`, panel i konačna igra na `b3b9167f92e8e34369b9f09c8e99c79e0efaca8b`. [Spisak](Sprint01.sha256) pokriva svih 55 fajlova igre. Paket `build-d/Sprint.pck` ima 10.297.276 bajtova, SHA-256 `fec07ddf7215f73ee5903b46da0d09bdc965b1a0eab61c030b4beff561caef07`. Godot 4.8 stable `6b1d9928d` za Windows ima SHA-256 `8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c`.

- [Sprint](../tests/sprint.gd) je prošao 44 provere bez grafike i po 49 na 60 i 120 kadrova po sekundi. Tri zapisa putanje su identična. Za istih 7,68 m potrebno je 120 fizičkih koraka u sprintu ili 180 običnim kretanjem.
- [Panel](../tests/tuning_panel.gd) je prošao po 126 provera na 1280 × 720 i 1600 × 900. Provereni su klik i prevlačenje, povratak vrednosti, komande igre, sudar pri pomeranju zida i ponovno otvaranje bez grafičkog konusa. Rana proba je otkrila zavisnost od čvora `Cone`. Panel sada čita stanje preko posmatrača.
- Ista putanja na otvorenom daje šest podudarnih zapisa od po 1.440 koraka, sa vidljivim, skrivenim i uklonjenim konusom na obe brzine prikaza. Na zidu je prošlo 13.000 provera, uključujući 12.963 kontrolna zraka u testu. Igra računa preseke u ravni. U 698 uparenih koraka kretanje skrivene mete nije menjalo pogled. U 28 parova slika [provera zaklona](../tests/check_wall.py) nije našla boju konusa ni u jednoj od 6.000.848 proverenih tačaka. Za analizu slika potrebni su NumPy i Pillow.

Lokalni dokazi u `../Arhiva Codex/Sprint-01_2026-12-24/final/` uključuju pokretač `Isprobaj Sprint 01.cmd`, paket, snimke `panel/` i `panel-wide/`, zapise `pace-*/pace.csv`, `statistics.json`, `performance.json` i podatke za ponavljanje analize. Za proveru arhive `Bliss-Sprint-01.zip` raspakovati u praznu fasciklu i proveriti SHA-256 iz `manifest.json` pre korišćenja.

## Trošak posmatrača

[Proba](../tests/sight_cost.gd) na Ryzen 5 5600H i RTX 3050 Laptop, OpenGL Compatibility, 1280 × 720, bez VSync. Izmereno je stvarno vreme između dva završena kadra sa po jednim fizičkim korakom. Za svaku kombinaciju tri pokretanja, po 60 kadrova zagrevanja i 180 merenih kadrova. P95 je granica ispod koje je završeno najmanje 95% uzoraka.

| Posmatrači u kadru | Van kadra | Aktivnih ukupno | Medijana, ms | P95, ms |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 0 | 1 | 1,320 | 2,749 |
| 10 | 0 | 10 | 2,007 | 3,732 |
| 100 | 0 | 100 | 8,724 | 9,298 |
| 10 | 90 | 100 | 5,825 | 6,406 |
| 10 | 240 | 250 | 13,701 | 15,005 |
| 10 | 490 | 500 | 26,859 | 28,017 |
| 10 | 240 | 10 | 2,040 | 3,892 |
| 10 | 490 | 10 | 2,007 | 3,836 |

Za izdvojenu proveru `first_touch` bez grafike korišćeno je po 1.800 mešovitih serija sa fiksnim položajem posmatrača. Medijana za 100, 250 i 500 upita iznosi 0,088 / 0,218 / 0,438 ms na otvorenom i 0,151 / 0,376 / 0,759 ms sa zidom. P95 za 500 upita sa zidom je 0,789 ms. Ove brojeve treba čitati odvojeno od vremena celog kadra.

Posmatrači stoje, imaju odvojene kosture, dele jednu metu i zid, prikazan je jedan konus. Nema navigacije ni borbe. Sam izlazak iz kadra nije dovoljan da 500 aktivnih posmatrača stane u 16,67 ms za 60 FPS. U poslednja dva reda samo za merenje sakriveni su i potpuno zaustavljeni udaljeni posmatrači. Takvo zaustavljanje bi prekinulo i važne reakcije. Igra još nema taj režim.

**Predlog sledeće probe** je da se najpre izmeri trošak animacije udaljenih likova. Zatim uporediti ređe ažuriranje udaljenih mirnih jedinica sa stalno aktivnom kontrolom. Proveriti i slučaj kada stražar van kadra otkriva Kaina, trenutak buđenja i povratak kamere. Ponoviti ista opterećenja pre uvođenja niskog zaklona.
