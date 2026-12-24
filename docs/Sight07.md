# Sight 07 · jedan visok zid

**Potpuni zaklon prekida uočavanje i praćenje.** U [sceni sa zidom](../game/wall.tscn) Kain prolazi levo od prepreke dok ga Raziel posmatra zdesna. Raziel nakratko zadržava poslednji smer, a zatim nastavlja osmatranje. Na [otvorenom polju](../game/watch.tscn) isti pokreti zadržavaju kontakt.

## Granice ove probe

- Nepomični posmatrač može da okreće telo i glavu. Zid je nepomičan, neproziran, dimenzija 0,56 × 2,80 × 2,50 m, sa centrom u (10, 1,40, −1,55). [Oblik zaklona](../game/wall_shadow.gd) se računa jednom iz kutije za sudar. Zid zauzima sloj 4, tlo sloj 1. Fizička prepreka zaustavlja kretanje, dok nalog ostaje aktivan. Automatski obilazak nije deo probe.
- [Senzor](../game/sentry.gd) koristi krug poluprečnika 0,4 m na tlu. Kada zid zaklanja najbližu tačku kruga, proveravaju se izloženi delovi uz obe ivice. Prvi dodir određuje kada front može da potvrdi metu. Dodir iznutra bez izloženog dela ostaje zaklonjen. Tolerancija je 0,00001 m. Ovo je probno pravilo za ivicu. Zeleni krug za izbor je veći od fizičkog otiska.
- Isti zaklon važi pre okreta, posle okreta i za interpoliranu oznaku. [Šejder](../game/sight.gdshader) dobija iste četiri granice u odnosu na posmatrača i njima odseca linije, šrafure i boju. Uklanjanje čvora `Cone` ostavlja senzor u funkciji.
- Posle gubitka kontakta front opada brzinom 1,5 m/s. Može brzo ponovo potvrditi metu ako se ona vrati u vidno polje. Raziel pamti poslednji smer do 0,48 s. Nema posebne uzbune ni potrage. Za pokretnog posmatrača ili promenu prepreke biće potrebno ponovo izračunavati zaklon. Nisu ispitani niži zidovi, više prepreka, spratovi ili više meta.

## Merenja za 24. decembar 2026.

Grana `experiment/sight-07`, početak `ee35d6eadd136493162324d8d86caa469da2f26d`, implementacija `c5f557bee8bfe43dd9ce6f777d7dbb4099bb85b1`. Prihvaćena kontrola je [Architecture 03](Architecture03.md) na oznaci `architecture-03`. [Kontrolne vrednosti](Sight07.sha256) obuhvataju 51 fajl igre, ukupno 22.117.831 bajt. Godot 4.8, fizika 60 Hz, OpenGL Compatibility, 1280 × 720. Igra je pokrenuta i bez test skripte. Paket `build-b/Sight.pck` ima SHA-256 `d8bc0d3c16f5225c6fe29a17b230651cc59dc44a2bfa7bfd4152edf1de64484f`.

[Proba putanje](../tests/wall_route.gd) koristi komande iz prozora. Kain u čučnju prilazi tački X = 5,4 m, Z = −3,8 m ili 2,7 m, pa ustaje posle koraka 465. Uočavanje počinje na 466. Komanda za povratak na Z = −0,87 m ide posle koraka 490 ili 625. Na 770 dobija nalog da se ponovo izloži. U tabeli su koraci simulacije.

| Ivica | Povlačenje | Potvrda pre zaklona | Prvi pun zaklon | Izlazak iz zaklona | Ponovo uočen |
| --- | --- | --- | --- | --- | --- |
| Gornja | ? | — | 529 | 823 | 823 |
| Gornja | ! | 584 | 664 | 823 | 946 |
| Donja | ? | — | 529 | 837 | 992 |
| Donja | ! | 599 | 664 | 837 | 931 |

- U četiri para sa otvorenom kontrolom putanja, stav i nalozi poklapaju se svih 1.000 koraka po paru. Svi zabeleženi podaci se poklapaju do potpunog zaklona. Na obe ivice front u prvom skrivenom koraku pada sa 5,25 na 5,225 m ili sa 15 na 14,975 m. Ponovni izlazak ne garantuje kontakt jer Raziel tada može gledati drugde.
- U četiri dodatna prolaza Kain staje čim se zakloni. Do koraka 770 razlika položaja dostiže 1,653 m i 2,261 m. Smer, okret tela, preostalo vreme zadržavanja pogleda, stanje i front isti su u svih 698 parova uzoraka.
- Ukupno je izvedeno 20 prolaza bez grafike i 10 sa grafikom. Za svaku putanju, trag sa prikazom, bez prikaza i bez čvora isti je do preciznosti zapisa. Prolazi posle potvrde sa vidljivim konusom podudaraju se i na 60 i 120 kadrova u sekundi.
- [Provera snimaka](../tests/check_wall.py) poredi 28 parova sa prikazanim i sakrivenim konusom pri 60 kadrova. U zaklonu je poređeno 214.316 piksela po paru, bez razlike u 6.000.848 poređenja. Izdvojen je pojas od 4 cm uz ivice zbog izglađivanja. Proverena je i vidljiva boja na otvorenom delu.
- [Provera geometrije](../tests/wall_geometry.gd) dala je 13.000 uspešnih provera. Među njima je 12.963 poređenja sa zracima fizičke scene, 4.812 blokiranih i 8.151 slobodan. Dodatne provere obuhvataju odstupanja od 1 mm, dodir, poklapanje ivica, čučanj, ponovni kontakt, sudar i Stop.
- Na otvorenom je prošlo [osam provera](../tests/sight_geometry.gd) i [šest prolaza](../tests/sight_route.gd) po 1.440 koraka sa oba očekivana SHA-256 iz Architecture 03. U tri dodatna grafička prolaza prošlo je 75 provera. Svih 51 PNG snimaka i tri para `focus.csv` i `frames.csv` identični su referencama Sight 06. Kopija stare skripte za snimanje učitava `watch.tscn` umesto glavne scene.

## Ponavljanje

U svežoj kopiji izvezi paket prema [postupku za Godot 4.8](Architecture03.md#ponovljiva-provera). Testovi otvorenog polja sada direktno biraju `watch.tscn`. Za zid koristi novu praznu fasciklu u `$out`, apsolutnu putanju paketa u `$pack` i putanju programa u `$env:BLISS_GODOT`. Primer je za PowerShell iz korena repozitorijuma.

```powershell
$geometry = (Resolve-Path 'tests/wall_geometry.gd').Path
$route = (Resolve-Path 'tests/wall_route.gd').Path
& $env:BLISS_GODOT --headless --main-pack $pack --script $geometry --fixed-fps 60 | Out-Host
if ($LASTEXITCODE) { throw 'Geometrija' }
function Invoke-WallTrial($side, $phase, $mode, $rate, $draw) {
    $options = @('--headless')
    $extra = @()
    $kind = 'b'
    if ($draw) {
        $options = @('--windowed','--disable-vsync')
        $extra = @('frames')
        $kind = 'gpu'
    }
    $dir = Join-Path $out "$kind-$side-$phase-$mode-$rate"
    & $env:BLISS_GODOT @options --audio-driver Dummy --resolution 1280x720 --main-pack $pack --script $route --fixed-fps $rate '--' $dir $mode $side $phase @extra | Out-Host
    if ($LASTEXITCODE) { throw $dir }
}
foreach ($side in 'north','south') {
    foreach ($phase in 'early','late') {
        foreach ($mode in 'open','visible','hidden','absent','stop') {
            Invoke-WallTrial $side $phase $mode 60 $false
        }
        foreach ($mode in 'visible','hidden') {
            Invoke-WallTrial $side $phase $mode 60 $true
        }
    }
    Invoke-WallTrial $side 'late' 'visible' 120 $true
}
python tests/check_wall.py $out
```

Provera parova koristi Python 3 sa NumPy i Pillow. Izmereno sa Python 3.12, NumPy 2.3.5 i Pillow 13.0.0. Za obnovu lokalna fascikla `../Arhiva Codex/Sight-07_2026-12-24/` čuva paket, pokretač, `statistics.json`, sirove tragove i proverenu arhivu `Bliss-Sight-07.zip`. Preliminarni izvoz `build-a` prethodi usklađivanju tolerancije na ivici i završnoj obradi kamena. Merodavan je `build-b`.

Za odluku dizajnera ostaje [slobodna proba](../README.md#prvi-prolaz). Posebno proceniti da li je granica jasna kada glava ili mač prelaze preko šrafure, a otisak je zaklonjen.
