# Camera 01 i Performance 01

Godot 4.8 stable `6b1d9928d` za Windows. Grana `experiment/performance-camera-01` nastavlja [Sprint 01](Sprint01.md) na `4cf61a4f`. Implementacija `c42c3f7f27d9accc237a0668c569838ec33b6263` pokreće [wall.tscn](../game/wall.tscn). [Spisak kontrolnih vrednosti](Camera01.sha256) obuhvata svih 57 fajlova igre. Paket `build-c/Bliss.pck` ima 10.304.824 bajta, SHA-256 `6cb0e6c4bcd4422025cd6033a16ffc31c7738ab5bd804d187ccd5af65b406084`. Izvorni paket za poređenje ima SHA-256 `fec07ddf7215f73ee5903b46da0d09bdc965b1a0eab61c030b4beff561caef07`.

## Kamera i zid

[Samostalni prikaz](../game/screen.gd) počinje preko celog ekrana sa vidljivim kursorom ograničenim na igru. [Prečice i prva proba](../README.md#prvi-prolaz) obuhvataju prozor, oslobađanje kursora i povratak na Kaina. Pri gubitku fokusa igra pušta kursor. Posle povratka čeka prvo pomeranje miša. Panel i prevlačenje selekcije zaustavljaju kretanje uz ivicu. Desni klik uz ivicu čuva tačku sa trenutka klika dok se kamera pomera.

[Parametri](../game/tuning_panel.gd) nude 56 kontrola u 9 grupa. U grupi **Ekran i ivice** početna širina je 12 px, brzina je 12 m/s na osnovnom zumu, vreme ubrzavanja 120 ms, vreme usporavanja 80 ms. Dijagonalno i pravolinijsko kretanje imaju istu brzinu. Pri uvećanju se brzina u metrima smanjuje radi ujednačene brzine na ekranu. Prilagođavanje zumu i ograničavanje centra na tlo mogu se isključiti. Zatvaranje igre vraća početne vrednosti.

Visina zida se menja od 0 do 12 m u koracima od 5 cm. Na nuli su prikaz, sudar i zaklon isključeni. Podizanje ili vraćanje početnih vrednosti ne sme stvoriti zid kroz Kaina. Svaka pozitivna visina zadržava dosadašnju prepreku u ravni tla. Zbog zaobljenog dna kapsule visina sudarnog tela ostaje najmanje 0,65 m. [Provera visine](../tests/wall_height.gd) je za 0,05, 2,8 i 12 m zaustavila Kaina na X ≈ 9,32 m. Na nuli je stigao do X = 12 m. Sledeći eksperiment sa niskim zidom traži posebnu odluku o visini očiju i izloženosti tela.

## Kada se poza obrađuje ređe

[Posmatrač](../game/sentry.gd) proverava udaljenost od mete svakim korakom. Samo mirna poza izvan kadra, dovoljno daleko od Kaina i bez prelaza animacije može se obrađivati ređe. Provera uključuje poluprečnik otiska, domet i podesivu rezervu od 2 m. Ako deo prikazanog konusa može ući u kadar, obrada ostaje puna. Pri sumnji, otkrivanju, opadanju fronta i povratku iz okreta obrada se takođe nastavlja punom brzinom.

Podrazumevano [animacija](../game/idle.gd) računa udaljenu pozu svaki šesti fizički korak, što daje 10 Hz pri 60 koraka u sekundi. Posmatrači su raspoređeni po različitim koracima. Vreme animacije se sabira prema trenutnom ritmu osmatranja. Na povratku se pre opažanja izračuna trenutna poza i uskladi interpolacija. Grupa **Performanse** dozvoljava isključivanje, interval 1–30 i rezervu 0–12 m.

Ovo je probna optimizacija za **jednu metu po posmatraču**. Upit za drugu tačku tokom odloženog koraka može dobiti prethodni smer. Pre dodavanja družine ili oznake na tlu treba obuhvatiti sve relevantne mete i takve upite.

## Provera ponašanja

- [Kamera](../tests/camera.gd) je prošla po 46 provera na 1280 × 720 i 1600 × 900. [Panel](../tests/tuning_panel.gd) je prošao po 159 provera. Skriptovani prozori obrađuju komande bez preuzimanja sistemskog kursora. Osećaj ubrzavanja, fizičku granicu kursora i Alt+Tab proveriti u aktivnom prozoru.
- [Udaljeni posmatrač](../tests/distant.gd) je prošao po 6.048 provera bez grafike i uz prikaz na 60 i 120 kadrova. U svakom prolazu upoređene su tri putanje od po 1.500 koraka, uz stalnu obradu i intervale 6 i 30. U dve optimizovane putanje po 583 koraka su imala ređu obradu. Uočavanje je počelo na koraku 599, potvrda na 631, gubitak na 765 i povratak u mirovanje na 1.364. Stanja i front su se uvek poklopili, a pri punoj obradi i smer. Posebno je provereno buđenje na rubu otiska uz nultu rezervu.
- U prvoj verziji testa prva scena je počinjala jedan korak ranije. Početak svih scena je poravnat sa istim fizičkim korakom. Ubrzana proba na 120 kadrova je zahtevala više od 6.000 kadrova. Završni prolaz zahteva i završni zapis provere.
- Ponovljeni su [Sprint 01](Sprint01.md), [oba kraja zida](Sight07.md) i [otvorena kontrola](Architecture03.md). Tri zapisa sprinta su identična. Na otvorenom se svih šest zapisa poklopilo sa referencom. Prošlo je 13.000 provera geometrije i 698 uparenih koraka uz zid. U 28 parova snimaka nema boje konusa u zaklonu.

## Merenja 24. decembra 2026.

Ryzen 5 5600H, GeForce RTX 3050 Laptop, OpenGL Compatibility, 1280 × 720 bez VSync. [Protokol](../tests/benchmark_sight.py) koristi stvarno proteklo vreme za po jedan fizički korak i prikaz. Tri pokretanja po kombinaciji, 60 kadrova zagrevanja i po 180 uzoraka. P95 predstavlja vreme u kojem je završeno najmanje 95% kadrova. [Scena probe](../tests/sight_cost.gd) ima jednu metu, jedan zid, jedan nacrtan konus i nepokretne posmatrače sa nezavisnim kosturima. Navigacija i borba još nisu deo ove scene.

| U kadru | Udaljenih | Medijana pre, ms | Medijana sada, ms | P95 pre, ms | P95 sada, ms |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 0 | 1,371 | 1,286 | 1,869 | 1,525 |
| 10 | 0 | 2,025 | 1,980 | 3,144 | 2,268 |
| 100 | 0 | 9,807 | 8,777 | 14,285 | 9,429 |
| 10 | 90 | 6,767 | 2,764 | 10,271 | 3,494 |
| 10 | 240 | 14,463 | 4,699 | 17,117 | 5,556 |
| 10 | 490 | 27,973 | 7,997 | 31,960 | 8,569 |

Za 500 aktivnih posmatrača sa deset u kadru medijana je niža za 71,4%. U toj kombinaciji je potvrđeno da 490 posmatrača ređe ažurira pozu. U kontroli sa potpuno isključenih 490 medijana je 1,972 ms. Male razlike kad nema udaljenih posmatrača mogu biti posledica variranja opterećenja računara. Izdvojeno, 500 upita vida uz zid ima medijanu 0,745 ms pre i 0,750 ms sada.

**Šta je koštalo vreme.** U odvojenoj seriji na starom paketu sa 10 bliskih i 490 udaljenih, polazna medijana je 27,670 ms. Za udaljene su redom isključivani interpolacija kože (23,328 ms), još i prikaz senzora (20,995 ms), zatim animacija (8,125 ms) i konačno preostala fizika posmatrača (3,176 ms). Za 100 u kadru, skrivanje 99 modela uz dalju obradu dalo je 7,045 umesto 9,461 ms. Ovo su poređenja grupa poslova u zasebnim procesima. Razlike zavise i od rada grafičkog drajvera.

[Izolovana proba komandi](../tests/field_cost.gd) meri 500 ponavljanja po seriji na jednoj kapsuli. Za tri puta po 180 serija u novom paketu medijane su 0,913 ms za pogotke poda, 3,647 ms za naloge sa prethodno izračunatim zrakom, 3,168 ms za probu slobodnog pomeranja i 9,926 ms za probu udara u zid. Na starom paketu su redom 0,906, 3,667, 3,173 i 9,905 ms. Sudari većeg broja pokretnih jedinica ostaju za proveru uz navigaciju.

## Ponavljanje i obnova

Izvoz iz nove kopije opisuje [Architecture 03](Architecture03.md#ponovljiva-provera). Primer za PowerShell pretpostavlja da su `$old` i `$pack` putanje do paketa Sprint 01 i Camera 01, a `$out` sveža prazna fascikla. Potrebni su Godot 4.8 i Python 3, za [poređenje zaklona](Sight07.md#ponavljanje) i NumPy i Pillow.

```powershell
$g = $env:BLISS_GODOT
foreach ($hz in 60,120) {
    $res = if ($hz -eq 60) { '1280x720' } else { '1600x900' }
    foreach ($name in 'camera','distant') {
        if ($name -eq 'distant') { $res = '1280x720' }
        $probe = (Resolve-Path "tests/$name.gd").Path
        & $g --windowed --disable-vsync --resolution $res --fixed-fps $hz --main-pack $pack --script $probe | Out-Host
        if ($LASTEXITCODE) { throw $name }
    }
}
& $g --headless --main-pack $pack --fixed-fps 60 --script (Resolve-Path tests/wall_height.gd).Path | Out-Host
python tests/benchmark_sight.py "$out/baseline" --engine $g --pack $old
python tests/benchmark_sight.py "$out/profile-b" --engine $g --pack $old --profile
python tests/benchmark_sight.py "$out/performance" --engine $g --pack $pack
foreach ($i in 1,2,3) {
    $inputs = @{
        old=$old
        new=$pack
    }
    $order = if ($i -eq 2) { 'new','old' } else { 'old','new' }
    foreach ($key in $order) {
        & $g --headless --resolution 1280x720 --fixed-fps 60 --main-pack $inputs[$key] --script (Resolve-Path tests/field_cost.gd).Path '--' "$out/field-$key$i.csv" | Out-Host
        if ($LASTEXITCODE) { throw $key }
    }
}
```

Za ponovno računanje iz CSV fajlova izostaviti `--engine` i `--pack`. Za grupu `profile-b` ostaviti `--profile`. Za komande grupisati kolonu `usec` po verziji i koloni `case`, pa medijanu podeliti sa 1.000. Kontrole panela i sprinta koriste [postupak Sprint 01](Sprint01.md#reprodukcija).

Lokalna arhiva `../Arhiva Codex/Performance-Camera-01_2026-12-24/final/Bliss-Camera-01.zip` uključuje izvorni kod u `source/`, paket, pokretač `Isprobaj Camera 01.cmd`, zapise testova, snimke, tri skupa merenja i rezultate. Stari paket ostaje u prethodnoj arhivi. Proveriti `SHA256SUMS.txt`, raspakovati u novu praznu fasciklu pa uporediti sve fajlove sa `manifest.json`. Za pokretanje na drugom računaru podesiti `BLISS_GODOT` na odgovarajući izvršni fajl Godota.
