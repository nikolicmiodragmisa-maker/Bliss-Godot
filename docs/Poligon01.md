# Poligon 01 · sidro kamere i uređivanje prepreka

[Prvi prolaz](../README.md#prvi-prolaz) · [86 ulaza igre](Poligon01.sha256) · [Prethodna verzija](Navigation02.md)

Godot 4.8 stable Win64 `6b1d9928d`, grana `experiment/course-01`, osnova `4bd19d1a`, implementacija `b8f568d2679519637403361ce9d7547c0f3ac9de`. [Glavna scena](../game/course.tscn) nasleđuje [kontrolnu scenu](../game/navigation.tscn). Kain počinje na (0, 0) u ravni XZ, Raziel na (12,104, −10,156), sredina zida na (8,004, −6,056). Od Raziela gledano ulevo prema pozitivnoj osi Z, Kain je na 40°, a sredina zida na 45°. Zid je zakrenut 45° oko vertikale. Nagib kamere od 56° skraćuje vertikalne razmake na ekranu.

## Kamera

Pri starom prevlačenju igra je sakrivala kursor u centru prozora, koristila relativan pomeraj i na kraju vraćala kursor na početni piksel. To objašnjava vraćanje miša. Uzrok svih ranije prijavljenih prekida držanja nije utvrđen.

- [Upravljanje kamerom](../game/screen.gd) sada koristi apsolutni piksel. Pri pritisku pamti zrak iz trenutnog kadra. Pošto je projekcija ortografska, pomeranje može da počne odmah. Prvi fizički korak određuje tačan pogodak na tlu, litici, zidu, stubu ili steni. Bočne strane su dozvoljene. Preko lika se hvata nepokretna površina iza njega.
- [Sidro](../game/grip.gd) je nacrtano iznad interfejsa. Pokazivač je privremeno ograničen na prozor. Tokom prevlačenja nema centriranja, automatskog pomeranja uz ivicu, kartice izloženosti ni novih oznaka odredišta. Na granici mape koriguje se samo deo pomeranja koji kamera nije mogla da izvede. Promena smera deluje već na prvom pikselu.
- **F2 → Kamera · miš** podešava veličinu sidra, korišćenje tastera G i spajanje kratkih prekida. Kad otpuštanje prijave i događaj i prozor, kamera staje. Ako se pritisak u kratkom roku vrati, primenjuje se propušteni pomeraj jednom. Podrazumevani rok je 100 ms. Gubitak fokusa prekida gest. **F8** prikazuje dijagnostiku. **Bez ivice i sidra** je isključena opcija za poređenje sa prethodnim režimom.

## Poligon

[F3](../game/course_tools.gd) bira postojeću prepreku pomoću zraka na mapi ili izabranu karticu. Žuti obris tokom prevlačenja ostaje na starom mestu. Zeleni prati predlog. Pomeraj kraći od četiri piksela pri izboru ne premešta objekat. Puštanje pamti tačku čak i ako miš odmah nastavi prema panelu. Predlog se predaje kao celina na sledećem fizičkom koraku. Neuspešno postavljanje preko lika zadržava prethodnu prepreku. Izbor **Premesti na klik** koristi sredinu osnove na mestu klika.

[Zid](../game/wall.gd), [stub i stena](../game/cover.gd) koriste postojeće provere i osvežavaju kolizije, zaklon i putanje. [Litica](../game/ledge.gd) ima zasebnu karticu za visinu, stranu i X koordinatu. Podlogu krute prepreke određuje sredina njene osnove. Dugačak zid preko ivice ostaje u jednom komadu i zato može delom da viri ili da zađe u teren. Oblikovanje zida prema promeni visine ostaje otvoreno.

F2 i F3 dele [kontrole](../game/tuning_panel.gd) i imaju odvojeno vraćanje vrednosti. [Polje](../game/field.gd) čuva selekciju likova tokom uređivanja. Desni klik izdaje nalog kada nema aktivnog pomeranja prepreke. Dok se prepreka pomera, desni klik ili Esc otkazuje izmenu. Postoji po jedan primerak svake prepreke i jedna litica. Raspored se čuva tokom tekuće scene. Ponovno pokretanje vraća početni raspored.

## Provera

[Proba glavne scene](../tests/course.gd) šalje događaje kroz prikaz igre. Pokriva izbor na mapi i preko panela, hvatanje druge polovine otvorenog zida, premeštanje, otkazivanje, uklanjanje, vraćanje, zabranu preko lika, promenu zaklona posle uklanjanja stene, teren na visini, odvojeno vraćanje vrednosti, desni klik i odvojene prečice.

| Proba | Rezultat |
| --- | --- |
| Bez prikaza | 481 provera bez greške |
| 1024 × 768, 1280 × 720, 1600 × 900, 1680 × 720 i 1920 × 1061 | Po 490 provera bez greške |
| Držanje na četiri površine uz pomeranje do ivica, preko dugmeta i portreta, rotacija i zum, kratki prekidi, granica mape | Najveće izmereno odstupanje od očekivanog piksela ispod 0,001 px |
| Kontrolna scena sa izvornim rasporedom | 440 provera arhitekture, 5.130 putanja i 640 prolazaka kroz različite otvore |

Kontrolne probe koje koriste stare koordinate otvaraju izričito `navigation.tscn`. [Proba prethodnog režima držanja](../tests/drag_hold.gd) i [slobodne kamere](../tests/free_camera.gd) dopunjuju probu sidra. Stari test sa objektom koji se oslobodi pre ulaska u stablo otkrio je neoslobođen pokazivač. Kreiranje pokazivača sada čeka ulazak u stablo. Automatizovane probe ne upravljaju fizičkim mišem i ne potvrđuju kvalitet kontakta tastera. Dizajner je posle igranja potvrdio da tražene izmene rade. Ako se prekid ponovi, uporediti dugo držanje srednjeg tastera i G uz F8.

## Obnova

Prihvaćena oznaka `poligon-01` označava tačan commit igre. [Spisak ulaza](Poligon01.sha256) i ovaj dokument dodati su u narednom commitu `3b49c4b6` na putu do `main`. Izvori igre i testovi su isti. Arhiva izdanja sadrži tadašnju dokumentaciju. Za kasnije odluke vidi [primopredaju](Primopredaja.md).

Izdanje je u `../Arhiva Codex/Poligon-01_2026-12-25/release/` u odnosu na koren repozitorijuma. Proveriti `SHA256SUMS.txt`, raspakovati `Bliss-Poligon-01.zip` u prazan direktorijum, proveriti `manifest.json` i u direktorijumu `source/` proveriti [spisak ulaza](Poligon01.sha256) pre uvoza. Pokretač `Isprobaj Poligon 01.cmd` koristi `build-b/Sight.pck` i lokalni Godot iz Downloads ili promenljive `BLISS_GODOT`. Izvršni program Godota je spoljna zavisnost.

- SHA-256 za Godot je `8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c`.
- SHA-256 arhiviranog paketa od 10.415.892 bajta je `cffcb8f4deeab340656217a49cd312be48b40be0fe57cb78aeb26dca5a10b40b`. Novi izvoz može dobiti drugačije interne identifikatore. Pri ponavljanju proveriti ulaze, verziju programa i ponašanje.

Iz korena izvora postaviti `BLISS_GODOT` i `$pack` na apsolutne putanje. Za prikaz koristiti nov direktorijum za snimke i pokretati po jedan prozor.

```powershell
$common = @('--audio-driver', 'Dummy', '--main-pack', $pack, '--fixed-fps', '60')
& $env:BLISS_GODOT @common --headless --script (Resolve-Path tests/course.gd)
& $env:BLISS_GODOT @common --windowed --disable-vsync --resolution 1280x720 --script (Resolve-Path tests/course.gd) -- (Join-Path $env:TEMP 'bliss-poligon-01-new')
```
