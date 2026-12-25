# Navigation 02 · prolaz koji se menja tokom kretanja

[Kako probati u igri](../README.md#prvi-prolaz) · [Spisak ulaza](Navigation02.sha256) · [Prethodna verzija](Architecture04.md)

Godot 4.8 stable Win64 `6b1d9928d`, [navigation.tscn](../game/navigation.tscn), grana `experiment/navigation-02`. Osnova je `cae20ffd`, implementacija `1a401aaa0684b9b8388f457848820201c0af5014`. Proba zadržava početni zid pod +40° i pogled kamere 0° / 56° / 100%.

## Šta proveravamo

Može li isti zid da promeni putanju, zaklon i najavu bez gubitka aktivne naredbe? U ovoj sceni može, sve dok je cilj i dalje dostupan. **F4** ili dugme pored menija otvara i zatvara prolaz na sredini zida. **F2 → Prolaz** daje tri kontrole. Širina počinje na 1,40 m i ide od 0,30 do 2,30 m u koracima od 0,01 m. Uključivanje zida do ivica mape privremeno zamenjuje njegovu dužinu. Vraćanje početnih vrednosti vraća kratak, zatvoren zid.

| Uslov | Ishod |
| --- | --- |
| Prolaz se zatvori ispred lika, postoji obilazak | Lik zadržava cilj, sprint i naredbe dodate sa Shift. Otvaranje tokom obilaska omogućava kraći put. |
| Zid zatvori poslednji put | Lik staje, prijavljuje prepreku i otkazuje preostale naredbe. Po otvaranju čeka novi nalog. Ako se zid podigne tačno preko ranijeg cilja, prijavljuje da nema mesta. |
| Otvor je 0,95 m, zid ide do ivica | Kain širine 0,80 m prolazi. Saputnik širine 1,10 m ostaje. Kod kratkog zida može da obiđe kraj. |
| Lik stoji u otvoru | Pokušaj zatvaranja ili sužavanja preko lika ostavlja obe strane na starom mestu. |
| Klik padne u čvrst zid | Kada je uključena korekcija cilja, bira se najbliže dostupno mesto među kandidatima. Promena prolaza razdvaja dva brza klika za sprint. |
| Zid se spusti na nulu | Oba dela prestaju da zaklanjaju i blokiraju hod. Na maloj pozitivnoj visini može se gledati preko prepreke koja i dalje sprečava hod. |

## Odgovornosti modula

- [Zid](../game/wall.gd) prvo proverava oba dela, aktivne likove i Raziela. Prihvata celu promenu odjednom. Zatvoren zid koristi jednu kutiju, a otvoren dve. Na svakom kraju otvora ostaje približno 5 cm zida ili više. Tasteri i parametri u [panelu](../game/tuning_panel.gd) koriste istu izmenu.
- [Prostor za hod](../game/walk_space.gd) deli proveru cilja između najave i naloga. Za zid do ivica proverava put do kandidata. Kod tesnog otvora udaljavanje od uglova može da izbaci oba kandidata iz slobodnog prostora. Zato zid nudi i po jednu tačku na osi prolaza sa svake strane. Proba sa širinom 0,85 m i razmakom za obilazak 0,10 m potvrđuje prolaz za telo prečnika 0,80 m.
- [Polje](../game/field.gd) registruje obe prepreke i prekida niz klikova kad se geometrija promeni. [Lik](../game/unit.gd) proverava promenu i između dve naredbe u istom fizičkom koraku. Tako sledeća naredba ne koristi putanju od pre zatvaranja.
- [Posmatrač](../game/sentry.gd) i [senka zida](../game/wall_shadow.gd) proveravaju da li druga polovina zida zaklanja deo grudi koji bi bio vidljiv pored prve. [Prikaz konusa](../game/sight.gdshader) dobija dva skupa ravni. Klikom se osvežava najava, a u narednim fizičkim koracima senzor registruje ili gubi kontakt. Provere sa velikim brojem zraka služe kao nezavisno merilo u testu.

## Provere na paketu

- [Prolaz](../tests/passage.gd) je završio 4.275 provera bez prikaza i po 4.283 pri 1280 × 720 i 1600 × 900 bez greške. Pored rada tastera, panela i reda Shift, 640 putanja pokriva pet uglova, četiri poluprečnika, četiri zadate širine po poluprečniku, oba smera, dva bočna pomaka i dve dužine zida. Ta serija koristi ručni korak motora od 0,08 s. U zasebnom prolasku sa fizičkim koracima najmanji izmereni razmak bio je oko 0,015 m.
- Za zaklon je prošlo 3.228 poređenja sa fizičkim zracima. Dodatna kontrola sa 360 uzoraka po obodu grudi našla je 17 slučajeva sa skrivenim centrom i vidljivim delom tela na +40°, kao i 81 potpuno zaklonjen slučaj na 82°. Najveće odstupanje daljine u poređenju sa tim uzorkom bilo je 5,62 mm. Preskočeni su granični slučajevi sa samo jednim ili dva vidljiva uzorka.
- [Projekcija](../tests/cover_projection.gd) je uporedila 18.994 uzorka u tri nova položaja otvora i 25.454 u prethodnim probama, bez razlika. Prošlo je 30 ranijih izvršavanja kontrolnog zida i 28 parova slika bez prodora boje u provereni deo senke. Šest proba otvorenog polja pri 60 i 120 koraka prikaza dalo je iste zapise kretanja i senzora kao Architecture 04.
- Prošlo je 5.130 prethodnih putanja, po 971 provera dijagonalnog zida u dve rezolucije, 440 provera arhitekture i po 308 provera panela. Panel ima 124 kontrole. Provereni su i skala likova, litica, sprint, kamera, meni, udaljena obrada posmatrača i preklapanje zaklona.
- **Ograničenje provere miša.** Prvi test prevlačenja na 1600 × 900 pri 120, dok je bilo otvoreno više probnih prozora, prijavio je 254 neuspeha od 524 provere. Bez izmene koda, tri zasebna ponavljanja prošla su svih 524. Gubitak fokusa je moguć uzrok. Rezultat ne dokazuje uzrok ni stanje fizičkog tastera. `drag-replay.json` sadrži sva četiri zapisa. Prvobitni fajlovi su sačuvani u susednom direktorijumu `focus-control/`.

## Vreme kadra

[Proba opterećenja](../tests/sight_cost.gd) koristi jednu metu, jedan prikazan konus, nepokretne posmatrače, AMD Ryzen 5 5600H i GeForce RTX 3050 Laptop, OpenGL Compatibility, 1280 × 720, isključen VSync i fiksan korak od 1/60 s. Svaki slučaj ima 60 kadrova zagrevanja i 180 merenih. P95 je vreme za koje je završeno najmanje 95% kadrova.

| U kadru | Udaljeni sa ređom obradom | Zatvoren P95 | Otvoren P95 | Otvoren maksimum |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 0 | 1,57 ms | 1,99 ms | 2,88 ms |
| 10 | 0 | 2,72 ms | 2,56 ms | 3,18 ms |
| 100 | 0 | 11,57 ms | 13,01 ms | 16,29 ms |
| 10 | 490 | 9,69 ms | 9,45 ms | 10,83 ms |

Nijedan od 1.440 merenih kadrova nije prešao 16,67 ms. Ovo je jedna kratka serija po slučaju. Brojevi ne određuju trajni trošak prolaza ni kapacitet scene sa pokretnim patrolama, velikim grupama ili borbom. Sirovi podaci i zbirna tabela `performance.csv` su uz paket.

## Obnova

Izvor, testovi i dokumentacija su na grani eksperimenta. Lokalni direktorijum je `../Arhiva Codex/Navigation-02_2026-12-25/final/` u odnosu na koren repozitorijuma. Uporediti `SHA256SUMS.txt`, raspakovati `Bliss-Navigation-02.zip` u prazan direktorijum, proveriti `manifest.json` i [81 ulaz](Navigation02.sha256) u `source/` pre uvoza u Godot. Sačuvani paket ima 10.394.788 bajtova. Drugi izvoz može imati različite bajtove, pa se proveravaju i ulazi i ponašanje.

- SHA-256 za `build-b/Sight.pck` je `ae03e32fe709e54e21cd4f64ee77e37bea3c66bac154d369465c6c777f10444a`.
- SHA-256 za spoljni Godot je `8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c`. Pokretač `Isprobaj Navigation 02.cmd` koristi lokalni program iz Downloads ili putanju iz `BLISS_GODOT`. Za [poređenje slika](../tests/check_wall.py) potrebni su Python, NumPy i Pillow.

Za ponavljanje iz korena izvora postaviti `BLISS_GODOT` i `$pack` na apsolutne putanje. Koristiti nov izlazni direktorijum. Pokretati po jedan prozor.

```powershell
$common = @('--audio-driver', 'Dummy', '--main-pack', $pack, '--fixed-fps', '60')
& $env:BLISS_GODOT @common --headless --script (Resolve-Path tests/passage.gd)
& $env:BLISS_GODOT @common --windowed --disable-vsync --resolution 1280x720 --script (Resolve-Path tests/passage.gd) -- (Join-Path $env:TEMP 'bliss-n02-new')
```

**Preostaje dizajnerova proba** izbora putanje i poruke kad je cilj nedostupan. Prolaz je probna promena jednog zida. Predlog za sledeću etapu je proveriti osvežavanje zaklona dok se jedan posmatrač pomera, pre uvođenja patroliranja.
