# Architecture 02 · koliko koda možemo ponovo da koristimo

**Preporuka je da zadržimo postojeće kretanje i prvo osamostalimo proračun vida od prikaza konusa.** Za drugog lika već možemo ponovo da koristimo red kretanja i geometriju selekcije. Potrebno je prilagoditi izbor likova, animacije i praćenje više meta. Nema razloga da sada prepisujemo celu igru.

Pregled od 24. decembra 2026. obuhvata 10 GDScript fajlova, dve scene, dva šejdera, oba GLB modela i arhivirane rezultate. Polazna grana je `main` na `987757b`. Svih 46 fajlova igre odgovara [spisku Sight 06](Sight06.sha256) i verziji `sight-06` na `2c411d3f`. Brojevi redova odnose se na tu verziju. Ovo je pregled koda i ranijih merenja, bez pokretanja Godota. [Odluke o igri](Architecture.md) određuju šta želimo da postignemo.

## Pre prvog zida

### 1. Smer pogleda trenutno prolazi kroz grafički čvor

[Razielovo lice](../game/idle.gd#L38-L55) određuje smer očiju. [Senzor](../game/sentry.gd#L57-L78) izračuna ugao i upiše ga u `Cone`. Potom [čita orijentaciju istog čvora](../game/sentry.gd#L109-L143) dvaput u različitim fazama.

| Faza | Šta čuvamo |
| --- | --- |
| Pre okreta | Provera u prethodnom smeru odlučuje da li meta još sme da usmerava stražara. Bez nje bi skriveni lik mogao da privuče pogled kroz zid. |
| Posle okreta | Senzor koristi novi smer lica da izračuna dodir sa otiskom, napredovanje fronta i potvrdu otkrivanja. |
| Iscrtavanje | [Prikaz](../game/sentry.gd#L145-L179) usklađuje konus i signal sa položajem tela između dva koraka simulacije. Taster V menja samo vidljivost čvora. |

**Najmanja izmena za probu.** Neka senzor čuva sopstveni horizontalni smer. Zadržati prethodni smer do provere pre okreta. Posle okreta ažurirati ga iz lica. Sačuvati poslednji važeći smer kada lice gleda vertikalno i postojeće ponašanje kada je meta u vrhu konusa. I `first_touch()` mora koristiti taj smer. Prikaz prima rezultat. Kada `Cone` nedostaje, preskaču se njegovo povezivanje, materijal, podešavanja i crtanje, a računanje vida se nastavlja.

Za ovu probu ostaju Razielov model, kostur i animacija. [Interpolacija kostiju](../game/idle.gd#L91-L99) i dalje koristi isti kostur iz kojeg čitamo lice. Uspeh bi dokazao nezavisnost od čvora konusa. Za simulaciju bez animiranog modela bila bi potrebna posebna provera.

### 2. Igra i prikaz mogu da promene stanje u različito vreme

U dva arhivirana prolaza sa fizikom na 60 Hz svih **1.440 redova simulacije je identično**. Postoji razlika između trenutka potvrde i trenutka kada je igrač vidi.

| Zapis | Korak 251 | Korak 252 |
| --- | --- | --- |
| Simulacija u oba prolaza | Otkriven, front 15 m | Otkriven |
| Prikaz sa 1.440 kadrova | `?` | `!` |
| Prikaz sa 2.880 kadrova | Prvo `?`, zatim `!` | `!` |

Na 3 od 1.440 i 4 od 2.880 kadrova prikazano stanje razlikovalo se od poslednjeg fizičkog koraka. U oba prolaza bilo je **nula odstupanja od očekivanog interpoliranog prikaza**. Ovo je očekivani prelaz. Kada uvedemo borbu, u trenutku pogotka treba čitati stanje uzbune stražara iz simulacije. Ako između zamaha i pogotka počne uzbuna, udarac je običan. U ručnoj probi proveriti da li je granica igraču dovoljno jasna.

### 3. Zid menja i vid i kretanje

[Proračun dodira](../game/sentry.gd#L80-L107) koristi krug na tlu, ugao, domet i stav. [Šejder](../game/sight.gdshader#L19-L54) računa granice sektora bez podataka o preprekama. Sam model zida ne rešava zaklanjanje. Pri prvoj probi zida proveriti zaklon pre usmeravanja, posle okreta i na prikazu. Ako Kain nestane iza zida, Raziel može kratko zadržati poslednji smer, ali ne sme pratiti njegovo dalje skriveno kretanje.

[Kretanje](../game/unit.gd#L107-L136) zadržava visinu početka deonice. Pri sudaru postavlja novi početak i ostavlja isti nalog aktivnim. Ako se ispred lika nalazi neprohodan zid, može nastaviti da pokušava, dok sledeći Shift nalog čeka. Na sadašnjem otvorenom terenu tog zida nema. Za Sight 07 birati putanju koja prolazi **iza zida** bez prolaska kroz njega. Obilazak i prekid nedostupnog naloga proveriti zasebno.

## Šta zadržati i kada proširiti

| Oblast | Šta radi danas | Prva provera kad bude potrebna |
| --- | --- | --- |
| Jedinica i nalozi | [Unit](../game/unit.gd#L14-L88) čuva odredište, stav i sopstveni red. Razlikuje dolazak, zamenu i Stop. [Ulaz](../game/field.gd#L43-L88) obrađuje zahteve redom. [Zastavice](../game/pennants.gd#L43-L53) čitaju isti red. | Dve instance istog lika dobijaju različite putanje. Promeni selekciju i zaustavi samo drugog. Prvi mora sačuvati svoj red i stav. |
| Selekcija i kamera | [Izbor po silueti](../game/marquee.gd#L8-L33) može da registruje više modela. [Scena](../game/field.gd#L8-L25) poznaje jedan `$Unit/Kain` i jednu vrednost selekcije. Zastavice su vezane za [jednu jedinicu](../game/pennants.gd#L12-L23). [Kamera](../game/camera.gd#L25-L60) čuva zrak u trenutku klika. | Razdvojiti skup izabranih od jednog aktivnog lika za Tab. Proveriti grupno kretanje i pojedinačnu sposobnost. Kod spratova proveriti izbor površine i lika na istom pikselu. |
| Zamena modela | [Animacija](../game/gait.gd#L72-L115) prati ostvareni pomeraj i okret. [Pri učitavanju](../game/gait.gd#L5-L25) traži devet klipova. Kain ih ima. Razielov GLB nema `SneakIdle`, `SneakWalk`, `SneakTurnL` i `SneakTurnR`. | Pre korišćenja drugog modela proveriti klipove, kosti i smer modela. Njegov prikaz treba da zna kako se igraju animacije. Zadržati zajednički kod kretanja. |
| Više meta | [Sentry](../game/watch.tscn#L30-L40) ima jednu metu, jedan front i jednu potvrdu. [Čučanj](../game/sentry.gd#L103-L118) zavisi od prethodne potvrde. | Ako samo promenimo metu sa otkrivenog A na skrivenog B u čučnju na 10 m, B može naslediti A-ov izuzetak. Pratiti kontakt za svaki par stražar–meta i odvojiti ga od uzbune stražara. Pravilo širenja fronta za dve mete ostaje otvoreno. |
| Borba i sposobnosti | Trenutni red čuva tačke. [Desni klik](../game/field.gd#L50-L53) gađa tlo. | Pri prvom napadu razlikovati naredbu za tačku od naredbe za jedinicu koja se kreće. Zadržati redosled komandi. Proveriti prekid pre i posle pogotka prema [beleškama o borbi](CombatTiming.md). |
| Oprema i magije | [Selekcija](../game/marquee.gd#L2-L33) pamti delove modela pri registraciji. Inventar i priprema magija još ne postoje. | Pri promeni mača osvežiti siluetu, a otisak za vid ostaviti vezan za telo. Pri odlasku saputnika proveriti povrat predmeta i oslobađanje jedinstvene magije samo jednom. |

### Kako ova pravila rade zajedno

Kada jedan stražar juri Kaina, a drugi upravo otkrije saputnika, svakom stražaru je potreban podatak o tome koga vidi. Ako saputnik nestane iza zida, njegova veza sa Kainom ponovo se troši čim ga više niko potvrđeno ne vidi. Stražar može ostati u potrazi i tada se kritični udarac i dalje ne dozvoljava. Jedna promenljiva `detected` ne može istovremeno da odgovori na oba pitanja.

Isti princip važi za opremu. Pronađena magija pripada zalihi igrača, a njena dodela određuje koji lik je trenutno može koristiti. Tab menja samo aktivnog člana selekcije. Za sada je dovoljno zabeležiti ta pravila. Kod za inventar i magije može da sačeka prvu probu razmene.

## Performanse i održavanje

- **Selekcija.** [Projekcija siluete](../game/marquee.gd#L49-L103) pokreće se pri otpuštanju levog tastera. Promašaj može zahtevati prolazak kroz celu geometriju. U izvornom Kainovom GLB-u dve mreže sa kosturom zajedno imaju 1.457 vrhova i 1.560 trouglova pre uvoza. Pri proširenju izmeriti odvojeno pogodak, promašaj i okvir sa jednim i pet likova.
- **Stražari.** [Okret](../game/pivot.gd#L33-L60), obrada kostiju i interpolacija već imaju cenu i kad je konus sakriven. Pre optimizacije uporediti istu scenu sa 1, 5 i 20 stražara. Beležiti vreme fizike, prikaza i 95. percentil trajanja kadra. Trenutni zapisi ne utvrđuju kapacitet igre.
- **Preciznost.** [Tolerancija vida](../game/sentry.gd#L4-L5) preuzeta je iz tolerancije dolaska na cilj. Pri prvom nezavisnom podešavanju razdvojiti ih uz istu početnu vrednost. Kada lik pređe dve kratke deonice u istom koraku, animacija vidi samo pomeraj između krajnjih tačaka. Pre bilo kakve izmene proveriti da li to stvara vidljivo klizanje stopala.

## Prva sledeća provera, po odobrenju

1. **Reprodukovati kontrolu.** Na posebnoj grani prvo proveriti novu evidenciju na nepromenjenoj vidljivoj verziji. Ponoviti 15 naloga za kretanje i četiri promene stava, uz istu kameru, početni položaj, veličinu prikaza i fiziku na 60 Hz. Komande se šalju posle uzorkovanja odgovarajućeg koraka. Space posle 102 prvi put menja zapis na 103.
2. **Odvojiti zapis simulacije.** Arhivirani `focus_film.gd` nasleđuje `focus_checks.gd`, zatim `scan_checks.gd` i lokalni `../squad/squad_viewport.gd`. Već `setup(false)` traži `Cone`. Kolona `ok` uključuje i konus i strelicu. Koristiti originalni raspored komandi i odvojeno beležiti simulaciju. Izlazni CSV ima zaokružene vrednosti i ne sadrži naloge.
3. **Uporediti tri varijante.** Posle male izmene ponoviti istu putanju sa vidljivim, skrivenim i uklonjenim čvorom `Cone`. Tražiti podudaranje položaja, stava, smera lica i tela, fronta i stanja na svih 1.440 koraka pri izvornoj preciznosti zapisa. U novim prolazima uporediti i smer senzora i primljene naloge. Proveriti prelaze na koracima 30, 103, 181, 251 i 1.267. Sačuvati prvu razliku, ulaz i prethodno stanje.
4. **Sačuvati vidljivu kontrolu.** Ponoviti izvorne provere slike, ugla, oznaka i obe brzine prikaza. Za skrivenu varijantu proveriti da je prikaz stvarno isključen, za uklonjenu da čvor zaista ne postoji. Tek posle podudaranja razmotriti jedan visoki zid.

**Poreklo dokaza.** U lokalnoj arhivi pod `research/standalone/solo/` nalaze se `focus_film.gd` (redovi 6–15, 47–54 i 62–85), `focus_checks.gd` (23–28, 69–105 i 182–185) i `scan_checks.gd` (28–42). Upoređeni su `focus.csv` i `frames.csv` u `runs/focus-e-film/` i `runs/focus-e-route/` prema `runs/focus-e/manifest.json`. Oba fizička traga imaju SHA-256 `4e682502dff8801c9e084c66399f28b1f039ff238c27f6c1d3756d72e186d481`. Arhivirana proba sa V koristi različite putanje. Poređenje tri varijante tek predstoji.
