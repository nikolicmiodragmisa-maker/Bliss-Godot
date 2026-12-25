# Bliss · stanje projekta

## 25. decembar 2026. · Komande 01 · proba za dizajnera

**Verzija.** Godot 4.8, [course.tscn](game/course.tscn), grana `experiment/commands-01` od `main` na `58fafab3`. Implementacija `c718b1d2`. [Proba, merenja i obnova](docs/Komande01.md), [88 ulaza](docs/Komande01.sha256), paket i dokazi u `../Arhiva Codex/Komande-01_2026-12-25/final/`. Prihvaćeni Poligon 01 ostaje na `main`.

**Cilj.** Isprobati [panel komandi](game/command_grid.gd) i jednobojne prepreke. [Komande](tests/commands.gd) su prošle po 118 provera u četiri prozora i 116 bez prikaza. U malom prozoru poruke su se preklapale, pa procena izloženosti sada ostavlja mesto i za uputstvo iznad ikona. Za proveru dizajnera ostaju [raspored i prečice](README.md#probaj-komande).

**Pokretni posmatrač.** [Jedan zid i nepomična meta](tests/moving_sight.gd) potvrdili su da se senka zadržavala na starom položaju. [Osvežavanje](game/sentry.gd) je prvi kontakt pomerilo sa koraka 34 na 52. Odstupanja su pala sa 174 na 0, uključujući povratak i skriveni konus. Prošlo je 39.836 poređenja piksela i provera ivice u 23 međukadra. Kretanje postoji samo u testu.

**Dalje, po odluci dizajnera.** Proveriti isti zid sa pokretnom metom i posmatračem u oba smera, uključujući vreme prikaza oznaka ? i !. Patrola, napad i magije imaju rezervisana mesta. [Poziv u pomoć](docs/Ideje.md) ostaje predlog.

## 25. decembar 2026. · Prihvaćen Poligon 01 · primopredaja

**Polazna tačka.** Dizajner je potvrdio da tražene izmene rade. Grana `main` je napredovala od Architecture 03 `ee35d6ea` preko vrha `experiment/course-01` na `3b49c4b6` bez prepisivanja istorije. Oznaka `poligon-01` pripada implementaciji `b8f568d2679519637403361ce9d7547c0f3ac9de`, Godot 4.8, [course.tscn](game/course.tscn). Kasniji zapisi menjaju samo dokumentaciju. [Primopredaja](docs/Primopredaja.md) povezuje prihvaćeno ponašanje, pitanja 1–57, otvorene ideje i poruku za novi čet.

**Obnova.** Provereni su [svih 86 ulaza igre](docs/Poligon01.sha256) i svih 449 fajlova raspakovane lokalne arhive. Svih 160 fajlova u `source/` odgovara commitu `3b49c4b6`. [Izdanje i merenja](docs/Poligon01.md) ostaju nepromenjeni. Tačne putanje, merenja i ograničenja su u zapisu ispod.

**Sledeće, po odobrenju.** [Proveriti pogled pri kretanju jednog posmatrača](docs/Primopredaja.md#predlog-prve-provere) pored jednog zida. Postoji rizik da se senka računa iz prethodnog položaja. Uporediti kontakt sa nezavisnim zracima, najavom i prikazom u oba smera. Patroliranje ostaje za kasniji korak.

## 25. decembar 2026. · Poligon 01 · sidro i raspored prepreka

**[Igriva proba](README.md#prvi-prolaz)** za Godot 4.8, [course.tscn](game/course.tscn), grana `experiment/course-01` od Navigation 02 `4bd19d1a`. Implementacija `b8f568d2`. [Pregled i obnova](docs/Poligon01.md), [86 ulaza](docs/Poligon01.sha256), lokalni paket i dokazi u `../Arhiva Codex/Poligon-01_2026-12-25/release/`.

**Cilj** je zadržati uhvaćenu površinu ispod miša do ivice prozora i olakšati izmenu zaklona. Prethodni režim je centrirao kursor. Sada je početni gest vezan za piksel i prvi pogodak na geometriji. F2 otvara opšte parametre, F3 uređuje po jedan zid, stub i stenu, uz liticu. F4 menja prolaz, F8 prikazuje miš. Ugao prema Kainu je 40°, prema sredini zida 45° na tlu. Ugao zida je 45°.

**Provere** su potvrdile da je za ortografsku kameru dovoljan jedan početni zrak. Prošlo je po 490 provera u pet veličina prozora i 481 bez prikaza, uz izmereno odstupanje sidra ispod 0,001 px. Izbor i otpuštanje se razlikuju od prevlačenja. Odvojeni upis dve koordinate nije pogodan za prevlačenje. Novi položaj se proverava kao celina. Podlogu određuje sredina prepreke, pa veoma dugačak zid preko ivice može delom da viri iz terena.

**Ishod.** Dizajner je prihvatio ponašanje poligona. Uzrok ranijih prekida fizičkog držanja ostaje neutvrđen. Ako se ponove, uporediti duže prevlačenje srednjim tasterom i G preko zida, portreta i ivice prozora uz F8.

## 25. decembar 2026. · Navigation 02 · prolaz tokom kretanja

**[Igriva proba](README.md#prvi-prolaz)** za Godot 4.8, [navigation.tscn](game/navigation.tscn). Grana `experiment/navigation-02` polazi od Architecture 04 `cae20ffd`, implementacija `1a401aaa`. [Pregled i obnova](docs/Navigation02.md), [81 ulaz](docs/Navigation02.sha256). Dokazi i paket su u `../Arhiva Codex/Navigation-02_2026-12-25/final/`. Na `main` ostaje Architecture 03 `ee35d6ea` do odluke dizajnera.

**Cilj** je proveriti da li jedna izmena zida može istovremeno da promeni putanju, zaklon i najavu. F4 otvara prolaz. F2 → Prolaz menja širinu i produžava zid do ivica mape. Na 0,95 m prolazi Kain, a saputniku treba obilazak. Zatvaranje preko lika je odbijeno. Uzak otvor je zahtevao dodatne prilazne tačke u sredini. Samo uglovi zida nisu bili dovoljni.

Prošlo je 640 novih i 5.130 ranijih putanja, 3.228 poređenja sa fizičkim zracima i 18.994 nova uzorka prikaza. Pri otvorenom prolazu i 100 posmatrača u kadru P95 je 13,01 ms u jednoj seriji od 180 kadrova. Sa 10 u kadru i 490 udaljenih je 9,45 ms. Jedan test srednjeg tastera imao je prekide uz više prozora. Tri zasebna ponavljanja prošla su bez greške. Uzrok i fizički miš ostaju neprovereni.

**Dalje** dizajner proverava osećaj pri zatvaranju i najavu za dva lika. Sledeća predložena proba je pomeranje jednog posmatrača duž zida uz poređenje senke sa fizičkim zracima pre patroliranja. Čeka se odluka dizajnera.

## 24/25. decembar 2026. · Architecture 04 · ugao građevina i pregled

**[Igriva proba za dizajnera](README.md#prvi-prolaz)** na Godotu 4.8, [navigation.tscn](game/navigation.tscn), grana `experiment/architecture-04` od Camera 04 `9352cf8f`, implementacija `6dfb4433`. [Pregled, merenja i obnova](docs/Architecture04.md), [81 ulaz](docs/Architecture04.sha256). Paket i dokazi u `../Arhiva Codex/Architecture-04_2026-12-24/final/`. Glavna grana ostaje na `ee35d6ea` do odluke dizajnera.

Potvrđeno je da zid na +40° može da zadrži početni pogled 0° / 56° / 100% i nezavisan raspored grupe. Pravila zida i provera prostora rade i bez F2. Ispravljeni su aktiviranje saputnika preko zida, razmera koraka i oslonca, zadržavanje pogleda na nuli, završetak prelaza pri zaustavljenom osmatranju, deljenje svetla i prekid selekcije. Završili smo 431 proveru arhitekture, 5.130 proba putanje i 28 poređenja senke na kontrolnom zidu bez greške. Šest ponavljanja na otvorenom imaju iste zapise kretanja i senzora kao Camera 04.

Na +40° sa jednim prikazanim konusom i 500 posmatrača, od kojih je deset u kadru, P95 je 10,75 ms. Sa svih 100 u kadru iznosi 14,64 ms. U glavnoj seriji 12 od 540 takvih kadrova prešlo je 16,67 ms. Broj zraka sam ne objašnjava trošak. Probe ne pokrivaju mase u borbi. Automatizovani ulazi ne potvrđuju stanje fizičkog miša.

**Sledeći korak posle ocene dizajnera** je proba zatvaranja prolaza usred kretanja za dva poluprečnika, sa obilaskom i bez njega. Pre patroliranja proveriti geometriju zaklona sa posmatračem u pokretu. Do tada nema nove mehanike.

## 24. decembar 2026. · Camera 04 · prevlačenje bez najava

**[Proba za dizajnera](README.md#prvi-prolaz).** Godot 4.8, [navigation.tscn](game/navigation.tscn), grana `experiment/camera-04`, osnova `f83195e5`, implementacija `8d0a9e17`. [79 ulaza](docs/Camera04.sha256), [nalazi, provere i obnova](docs/Camera04.md). Lokalni paket u `../Arhiva Codex/Camera-04_2026-12-24/final/`. Glavna grana ostaje na `ee35d6ea`.

Na snimku Camera 03 F3 registruje još 29 pritisaka i 29 otpuštanja, uz 11 spajanja. Kartica izloženosti pojavljivala se i tokom neprekinutog zahvata. Camera 04 skriva najave tokom prevlačenja i do novog pokreta posle povratka kursora. Srednji taster proverava se i preko stanja prozora. Držanje G omogućava nezavisnu proveru istog pokreta.

[Proba držanja](tests/drag_hold.gd) prošla je 518 provera bez prozora i četiri puta po 524 sa prikazom. U simulaciji je kamera nastavila da prati svaki pokret uprkos 29 prijavljenih otpuštanja dok stanje prozora ostaje pritisnuto. Prošli su i panel, selekcija, kretanje, vidljivost i poređenje simulacije i senzora na otvorenom sa Camera 03.

**Sledeća provera** je fizički srednji taster uz F3 i poređenje sa držanjem G. Utvrditi šta Windows i Godot prijavljuju u trenutku zastoja. Ako se oba očitavanja promene dovoljno dugo, uzrok ostaje otvoren. Čeka se ocena dizajnera.

## 24. decembar 2026. · Camera 03 · držanje srednjeg tastera

**[Proba za dizajnera](README.md#prvi-prolaz).** Godot 4.8, [navigation.tscn](game/navigation.tscn), grana `experiment/camera-03`, osnova `256af9cd`, implementacija `f6bb189a`. [79 ulaza](docs/Camera03.sha256), [izvori, merenja i obnova](docs/Camera03.md). Lokalna verzija u `../Arhiva Codex/Camera-03_2026-12-24/final/`. Glavna grana ostaje na `ee35d6ea`.

Prijava je bila prekid prevlačenja i treperenje K/S. Na Camera 02 ponovljeno je gašenje obe najave pri zahvatu. Nema dokaza da ih prekida prelazak preko modela. Camera 03 čuva najavu na početnom pikselu, prekida nedovršenu selekciju i spaja kratka otpuštanja u režimu bez ivice. Početnih 100 ms je probna vrednost. F3 prikazuje događaje koje prima igra.

[Proba](tests/drag_hold.gd) prošla je 411 provera bez prozora i četiri puta po 414 sa prikazom. Dodatna proba sa 12 simuliranih prekida od 12 do 79 ms prošla je svih 1.046 provera. Prošli su i slobodan pogled, panel, navigacija, vidljivost i poređenje sa Camera 02 na otvorenom polju.

**Sledeća provera** je držanje fizičkog tastera preko Kaina uz 3 i F3 u punom ekranu i prozoru. Utvrditi da li tokom prijavljenog zastoja raste broj otpuštanja ili izostaju pokreti. Uzrok prekida na fizičkom mišu i prihvatanje verzije ostaju otvoreni.

## 24. decembar 2026. · Camera 02 · slobodan pogled i fizički otisci

**[Proba za dizajnera](README.md#prvi-prolaz).** Grana `experiment/camera-02` polazi od Navigation 01 na `f9500cce`. Implementacija `1b256cfa`, Godot 4.8, [navigation.tscn](game/navigation.tscn), [79 fajlova](docs/Camera02.sha256). [Komande, rezultati i obnova](docs/Camera02.md) opisuju lokalni paket u `../Arhiva Codex/Camera-02_2026-12-24/final/`. Glavna grana ostaje na `ee35d6ea`.

Automatska dijagonala je uklonjena po zahtevu dizajnera. Početni kadar, pravac zida i raspored grupe ponovo su kao u Navigation 00. Ostaju korigovana odredišta i obilazak. Prevlačenje srednjim tasterom pamti pritisak do otpuštanja. Alt uz srednji taster rotira i naginje pogled. Krugovi selekcije i ciljeva koriste isti fizički poluprečnik. Za probu je saputnik na 0,55 m, Kain na 0,40 m.

Stara obrada samo nepreuzetih pokreta nije čuvala zahvat preko interfejsa. Nova obrada prošla je po 425 provera u četiri grafičke probe i 156 bez prozora. Provera 384 mesta na obodima novih oznaka na snimcima prošla je pri tri ugla i zuma. Obe grafičke provere prilaska zidu prošle su po 820 provera.

**Sledeće.** Ručno proveriti kontinuirano prevlačenje fizičkim mišem u prozoru i preko celog ekrana. Uporediti nagibe i položaje oba kruga uz zid, zatim odabrati najprijatniju osetljivost. Aktivni zahvat pokazivača u Windowsu ostaje za ručnu proveru. Dalji razvoj i prihvatanje na `main` čekaju dizajnera.

## 24. decembar 2026. · Navigation 01 · dijagonala i prilaz zidu

**[Proba za dizajnera](README.md#prvi-prolaz).** Grana `experiment/navigation-01` nastavlja `1f51af70`. Implementacija `7e562105`, Godot 4.8, glavna scena [navigation.tscn](game/navigation.tscn). [Kontrolne vrednosti](docs/Navigation01.sha256) pokrivaju 75 ulaznih fajlova. [Pravila, merenja i obnova](docs/Navigation01.md) upućuju na `../Arhiva Codex/Navigation-01_2026-12-24/final/`. Glavna grana ostaje na `ee35d6ea`.

Nalog preblizu zida ranije je odbijan iako pored klika postoji slobodno mesto. Nova proba spaja najavu i korekciju odredišta s proverom prolaza za celo telo. Zid i početna mesta para prate dijagonalu prozora. Promena proporcija okreće kameru oko tačke na tlu i ostavlja zid na mestu. Pri prilazu s obe strane Kain je obišao bliži kraj. Pogled stražara ne bira put.

Prošle su po 826 provera u četiri grafičke probe i 814 bez prozora. Na svim deonicama 4.104 proračunate putanje uz samostalan zid nije nađen sudar. Korigovano je 1.976 ciljeva. Medijana traženja obilaska je 0,152 ms, a 95. percentil 0,253 ms za jednog lika. Ranija pretpostavka da se provera zasnovana na tačnim X i Z koordinatama može primeniti na svaki početni zid je odbačena. Kontrolna scena [wall.tscn](game/wall.tscn) čuva taj raspored, dok je zaklon glavne scene posebno proveravan prema fizici.

**Sledeća provera.** Kliknuti na široku stranu zida, tlo iza oba kraja i rub mape, prvo samostalno pa sa 3. Proceniti izbor strane, stajanje para i odziv na dvoklik. Posle ručne potvrde razmotriti tesan prolaz između dve prepreke. Ostaju otvoreni međusobni sudari u kretanju i trošak istovremenih naloga. Dalji razvoj i prihvatanje na `main` čekaju odluku dizajnera.

## 24. decembar 2026. · Navigation 00 · podloga i mesta članova grupe

**[Spremno za ručnu probu](README.md#prvi-prolaz).** Grana `experiment/navigation-00` nastavlja Sight 11 na `f42285ab`. Implementacija `2202b995`, Godot 4.8, [wall.tscn](game/wall.tscn), [72 izvora](docs/Navigation00.sha256). [Rezultati i obnova](docs/Navigation00.md) upućuju na lokalni direktorijum `../Arhiva Codex/Navigation-00_2026-12-24/final/`. Glavna grana ostaje na `ee35d6ea`.

Pri grupnom kliku na 70 cm od kraja zida prvobitni raspored stavlja Kainov cilj u zid. Rotacija rasporeda omogućila je da oba lika stignu na najavljena mesta. Prošlo je po 54 provere sa prikazom i 48 bez prozora, 20 putanja uz zid i šest parova zapisa na otvorenom odgovaraju kontroli. Izdavanje grupnog naloga uz zid traje oko 0,067 ms po kliku u izolovanoj probi, bez traženja puta. Dosadašnja merenja velikog broja posmatrača ostaju ograničena na jednu metu.

**Sledeće.** Ručno uporediti K i S uz oba kraja zida, okretanje rasporeda u F2 i prekid Shift reda kada cilj postane nedostupan. Probno se preostali nalozi tog lika otkazuju. Navigation 01 po odobrenju uvodi automatski obilazak jednog zida na ravnom. Uporediti oba smera, pogled kod ugla, sprint, Stop i zamenu cilja. Igrač bira kako će izbeći konus. Prihvatanje na `main` ostaje odluka dizajnera.

## 24. decembar 2026. · Ideje pre navigacije

**Samo dokumentacija.** [Beležnica ideja](docs/Ideje.md) odvaja dogovoreni smer od predloga dizajnera i Codexa. Prohodnost se menja tokom igre. Za grupni klik predvideti mesta za pojedinačne likove i prikaz njihovih odredišta. [Sight 11](docs/Sight11.md) ostaje igriva osnova na grani `experiment/sight-11` od `669b4597`, izvoz `33d8f97d`. Nema novih merenja igre. Prethodni zapis čuva rezultate i ručnu probu.

**Predlog po odobrenju.** Pre obilaska zida u Navigation 01, u Navigation 00 proveriti odredište sa površinom, prostor za telo i razliku između jednog naloga i više deonica puta. Prvi primer je grupni klik 70 cm od kraja zida duž njegove ose. [Provera pod mišem](game/exposure.gd#L75) koristi jedno mesto, a [nalog](game/field.gd#L227) pomera svaki cilj za 72,5 cm. Po računici Kainov cilj pada 2,5 cm unutar zida. Proveriti najavljena i stvarna mesta za oba lika i sačuvati ponašanje na otvorenom. Implementacija i prihvatanje na `main` ostaju odvojene odluke dizajnera.

## 24. decembar 2026. · Sight 11 · veličina i šunjanje

**[Sight 11 je spreman za ručnu probu](README.md#prvi-prolaz).** Grana `experiment/sight-11` nastavlja Meni 01 na `666a8e55`. Pravilo `b5097f3a`, igrivi izvoz sa ispravljenim naslovom `33d8f97d`, Godot 4.8, [wall.tscn](game/wall.tscn), [70 izvora](docs/Sight11.sha256). [Rezultati i obnova](docs/Sight11.md) upućuju na lokalnu arhivu `../Arhiva Codex/Sight-11_2026-12-24/play/`. Glavna grana ostaje na `ee35d6ea`.

Granica uočavanja u čučnju prati stabilnu visinu mete, bez podele na klase. Na 9 m pre uzbune Kain može da prođe čučeći, a saputnik od 138% je izložen. Domet ostaje 15 m. Dodatna traka tačkica za razliku u veličini ometala je čitanje. Zadržana je jedna granica za grupu i pojedinačna procena uz miš. Po 573 provere na obe rezolucije uključuju visine od 60 do 160%. Uz osnovnu visinu svih 20 putanja uz zid se poklapa sa Meni 01. Sa jednom metom, deset bliskih i 490 udaljenih aktivnih posmatrača medijana iznosi 9,224 ms, sa stotinu bliskih 11,600 ms.

**Sledeći korak** je ručno uporediti 1, 2 i 3, promenu visine i uticaj od 0 do 100% u F2, prvo bez zida pa iza niskog zaklona. Trenutna proba koristi dva lika i jednog posmatrača. Sledeći predlog je Navigation 01, obilaženje jednog zida po ravnom uz očuvanje sprinta i reda komandi. Biranje bezbednog puta kroz konus ostaje igraču. Prihvatanje na `main` i novi razvoj čekaju odluku dizajnera.

## 24. decembar 2026. · Meni 01 · izlaz iz igre

**[Meni 01 je spreman za ručnu probu](README.md#prvi-prolaz).** Grana `experiment/menu-01` nastavlja Sight 10 na `d790eaab`. Implementacija `6d7210ad`, Godot 4.8, [wall.tscn](game/wall.tscn), [70 izvora](docs/Menu01.sha256). [Rezultati i obnova](docs/Menu01.md) upućuju na lokalnu arhivu `../Arhiva Codex/Menu-01_2026-12-24/release/`. Glavna grana ostaje na `ee35d6ea`.

Gornji meni na F1 koristi postojeće prečice i štiti igru od klikova kroz panel dok simulacija teče. Stalno prikazivanje dugmeta presretalo je klikove u prikazu 64 × 64. Posle usklađivanja uslova sa dugmetom F2 prolazi svih 36 provera selekcije bez prozora. Prošlo je po 49 provera menija i stvarni izlaz na tri rezolucije. Svih 20 putanja uz zid poklapa se sa Sight 10.

**Sledeći korak** je ručno probati F1, F10, F11, otkazivanje i izlaz iz paketa na radnoj površini. Za buduće likove dizajner je izdvojio tri veličine, Small, Medium i Large. Spoljni domet i granica čučnja za svaku veličinu ostaju otvoreni za odluku. Pravila detekcije su i dalje iz Sight 10. Prihvatanje na `main` i dalji razvoj čekaju odluku dizajnera.

## 24. decembar 2026. · Sight 10 · lukovi u čučnju

**[Sight 10 je spreman za ručnu probu](README.md#prvi-prolaz).** Grana `experiment/sight-10` nastavlja Sight 09 na `ac1a6e81`. Implementacija `5158e5bf`, Godot 4.8, [wall.tscn](game/wall.tscn), [68 izvora](docs/Sight10.sha256). [Postupak i rezultati](docs/Sight10.md) upućuju na lokalnu arhivu `../Arhiva Codex/Sight-10_2026-12-24/final/`. Glavna grana ostaje na `ee35d6ea`.

Igrač mora pre ustajanja da vidi dokle seže pogled. Skraćivanje projekcije u čučnju uklanjalo je svih 7.739 obojenih piksela u kontrolnom isečku. Referentna uspravna visina čuva svih 7.739 i u čučnju. Trenutni stav određuje procenu uz kursor. Bez selekcije senke zavise od prepreka, posmatrača i podesive neutralne visine. Na obe rezolucije prošlo je po 46 provera. U 20 prolaza uz zid ponašanje se poklopilo sa Sight 09. Sa jednom metom i deset bliskih i 490 udaljenih posmatrača medijana je 8,947 ms, sa stotinu bliskih 11,819 ms.

**Sledeći korak** je probati Space, zatim 3 i levi klik na prazno. Proveriti čitljivost tačkica na lukovima u mešovitom stavu i senke bez selekcije iza visokog i niskog zida. Prikaz podržava dva lika i jednog posmatrača. Trajna oznaka za više stražara ostaje predlog. Pre prihvatanja na `main` i novog razvoja sačekati odluku dizajnera.

## 24. decembar 2026. · Sight 09 · lukovi i izbor likova

**[Sight 09 je spreman za ručnu probu](README.md#prvi-prolaz).** Grana `experiment/sight-09` nastavlja Sight 08 na `cd032b0c`. Implementacija `9a3dbc24`, Godot 4.8, [wall.tscn](game/wall.tscn), [68 izvora](docs/Sight09.sha256). SHA-256 paketa je `1d622769b633781ffb84066217a2deb9e43e218cc5ede9c00c271bec5dc30c21`. [Postupak i rezultati](docs/Sight09.md) upućuju na lokalnu arhivu `../Arhiva Codex/Sight-09_2026-12-24/final/`. Glavna grana ostaje na `ee35d6ea`.

Dalja zona ima koncentrične lukove bez okvira. Selekcija menja procenu izloženosti. Posmatrač proverava i neizabranu metu. Visoki zid i niski stub zajedno su zaklonili sve delove koje bi svaki ponaosob ostavio vidljivim. Na 25.454 kontrolne tačke iza stuba i stene nema razlika između slike i provere fizičkim zracima. Sva tri prolaza su saglasna. Za deset bliskih i 490 udaljenih posmatrača sa jednom metom medijana je 8,665 ms, za stotinu bliskih 10,754 ms.

**Sledeći korak** je proba 1, 2 i 3 uz zid od 2,05 m i promena stava. Proveriti čitljivost isprekidanih lukova i razliku između procene tačke i stvarnih položaja para. Saputnik je privremen, sa istim modelom u drugoj veličini. Prikaz trenutno podržava dva lika, zid, liticu, stub i jednu konveksnu stenu. Posle potvrde predložiti Navigation 01, obilaženje jedne prepreke po ravnom terenu. Dalji razvoj i prihvatanje na `main` čekaju odluku dizajnera.

## 24. decembar 2026. · Sight 08 · visina glave i zaklona

**[Sight 08](docs/Sight08.md) je spreman za proveru dizajnera.** Posle potvrde ponašanja Camera 01 grana `experiment/sight-08` nastavlja `af0a8c61`. Implementacija `32ad5e7b`, Godot 4.8, [wall.tscn](game/wall.tscn), [63 izvora](docs/Sight08.sha256). Paket ima SHA-256 `d4c5329c106d2adcaf01934263cbae9f601a22a6b0ceae5f16eedf1485ea9a51`. Lokalni dokazi su u `../Arhiva Codex/Sight-08_2026-12-24/final/`. Glavna grana ostaje na `ee35d6ea`.

Prepreka pozitivne visine više ne zaklanja uvek celu metu. Na 1,60 m u kontrolnoj poziciji vidi se glava dok Kain stoji i ništa kad čučne. Potvrđen je pogled u oba smera preko ruba i prekid kontakta pri povlačenju. Svih 47.880 kontrolnih segmenata poklapa se sa fizikom. [Test kretanja po litici](tests/ledge_walk.gd) ima 1.893 provere. U scenariju sa 10 bliskih i 490 udaljenih medijana je porasla sa 8,19 na 8,65 ms po kadru. Za 500 istovremenih provera glave iznad zaklona samo senzor troši 8,06 ms. Ovo ostaje predmet optimizacije pre većih bliskih grupa.

**Sledeći korak** je [ručna proba](README.md#prvi-prolaz) zida, čučnja i litice uz dijagnostičke zrake. Prikaz podržava jedan zid i jednu liticu. Za Sight 09 predložiti proveru dve prepreke koje zajedno zaklanjaju različite delove tela i troška više prepreka. Za navigaciju i penjanje još nema implementacije. Dalji razvoj i prihvatanje za `main` očekuju odluku dizajnera.

## 24. decembar 2026. · Camera 01 i Performance 01

**[Kandidat za ručnu probu](README.md#prvi-prolaz)** na `experiment/performance-camera-01` nastavlja Sprint 01 (`4cf61a4f`). Implementacija `c42c3f7f` za Godot 4.8 otvara [wall.tscn](game/wall.tscn). [57 izvora](docs/Camera01.sha256) i paket SHA-256 `6cb0e6c4bcd4422025cd6033a16ffc31c7738ab5bd804d187ccd5af65b406084`. [Protokol i rezultati](docs/Camera01.md) upućuju na lokalne dokaze u `../Arhiva Codex/Performance-Camera-01_2026-12-24/final/`. Glavna grana ostaje na `ee35d6ea`.

Kamera se pomera uz ivice ekrana. F11 menja prikaz, F10 ograničenje kursora, F2 otvara 56 kontrola u devet grupa. Visina zida je 0–12 m. Pozitivna visina i dalje zaklanja pogled do tla. Na nuli nema zida. Prošlo je po 46 provera kamere i 159 provera panela na dve rezolucije, 25 provera visine i ranije provere sprinta i zaklona.

Samo skrivanje udaljenih likova nije bilo dovoljno. Ređe uzorkovanje mirne poze uz proveru dometa svakog koraka smanjilo je medijanu sa 27,97 na 8,00 ms po kadru za 10 bliskih i 490 udaljenih posmatrača. U tri testa po 6.048 provera kontakt je počeo na istom koraku. Ovo važi za jednu metu bez borbe i navigacije. Pre više meta ili provere oznake na tlu rešiti upite za smer između uzoraka.

**Sledeći korak** je ručna proba krajeva ekrana, F10, F11, Alt+Tab i visine zida. Zatim predložiti Sight 08 sa niskim zaklonom uz odvojene uslove za stajanje i čučanj. Za kasniju navigaciju ponoviti merenje sa pokretnim telima i sudarima. Prihvatanje za `main` i nove mehanike čekaju odluku dizajnera.

## 24. decembar 2026. · Sprint 01 · dvoklik i panel sa parametrima

**[Sprint 01](docs/Sprint01.md) je spreman za ručnu probu.** Dizajner je potvrdio da zaklanjanje u Sight 07 radi kako očekuje. Grana `experiment/sprint-01` polazi od `109279c8` na `experiment/sight-07`. Sprint i merenja su na `4b38d34d`, završna implementacija sa panelom na `b3b9167f`. Godot 4.8, [wall.tscn](game/wall.tscn), [55 izvora igre](docs/Sprint01.sha256). Paket ima SHA-256 `fec07ddf7215f73ee5903b46da0d09bdc965b1a0eab61c030b4beff561caef07`. [Protokol i rezultati](docs/Sprint01.md) upućuju na lokalnu arhivu `../Arhiva Codex/Sprint-01_2026-12-24/final/`.

Desni dvoklik ubrzava jednu deonicu za 50%. Izmereno je 2 s umesto 3 s na 7,68 m. F2 otvara 44 parametra u sedam grupa. Izmene traju do izlaska iz igre. Prošlo je po 126 provera panela na dve rezolucije, provere komandi i obe ivice zaklona. Za 500 izdvojenih provera vida sa zidom izmereno je 0,759 ms. Samo uklanjanje udaljenih jedinica iz kadra ne obezbeđuje 60 FPS. Medijana je 26,86 ms po kadru sa 500 aktivnih posmatrača od kojih je 10 u kadru. Potpuno mirovanje udaljenih u izolovanoj probi daje 2,01 ms uz gubitak njihove simulacije.

**Sledeći korak** je [proba komandi i klizača](README.md#prvi-prolaz). Zatim predložiti merenje animacije i učestalosti ažuriranja udaljenih mirnih jedinica uz proveru uočavanja van kadra. Niski zaklon, navigacija i patrole ostaju otvoreni. Pre prelaska na `main` traži se izričita odluka dizajnera. Automatska provera odobrenja zaustavila je slanje Sight 07 na `main` sa oznakom. Predlog prihvatanja `6e423b22` na `local/sight-07-pending` i oznaka `sight-07` na `c5f557be` postoje samo lokalno. `main` je i dalje na `ee35d6ea`.

## 24. decembar 2026. · Sight 07 · jedan visok zid

**[Sight 07](docs/Sight07.md) je spreman za probu dizajnera.** Grana `experiment/sight-07` polazi od `main` na `ee35d6ea` i prihvaćene igre `architecture-03` na `824d0493`. Implementacija `c5f557be` za Godot 4.8 pokreće [wall.tscn](game/wall.tscn). [watch.tscn](game/watch.tscn) ostaje kontrola bez zida. [Spisak izvora](docs/Sight07.sha256) obuhvata 51 fajl. Paket ima 10.279.824 bajta i SHA-256 `d8bc0d3c16f5225c6fe29a17b230651cc59dc44a2bfa7bfd4152edf1de64484f`.

Potpuni zaklon prekida uočavanje i potvrđen kontakt na obe ivice. Kretanje skrivene mete nije promenilo Razielov pogled u 698 uparenih koraka. Prošlo je 13.000 provera geometrije, stava i sudara. U 28 parova snimaka izostala je boja konusa unutar zaklona. Simulacija na otvorenom i svih 51 referentnih snimaka podudaraju se sa kontrolom. [Rezultati i granice provere](docs/Sight07.md) obuhvataju protokol i lokalnu arhivu `../Arhiva Codex/Sight-07_2026-12-24/`.

**Sledeći korak** je [ručna proba](README.md#prvi-prolaz) oba kraja zida i procena da li je početak uočavanja prirodan čim proviri deo Kainovog otiska. Pre spajanja na `main` sačekati odluku dizajnera. Kretanje kroz prepreku zaustavlja telo, a nalog ostaje aktivan do nove komande. Niski zaklon, navigacija, patrole i potraga ostaju otvoreni.

## 24. decembar 2026. · Prihvaćena Architecture 03

Dizajner je prihvatio [Architecture 03](docs/Architecture03.md) za `main` i odobrio probu Sight 07 na zasebnoj grani. Oznaka `architecture-03` čuva implementaciju `824d0493`, a završni izveštaj kandidata je na `6defa430`. Igra u [watch.tscn](game/watch.tscn) ostaje na otvorenom polju. [Kontrolne vrednosti](docs/Architecture03.sha256) i prethodna oznaka `sight-06` ostaju sačuvane.

**Sledeća proba** uvodi jedan visok, neproziran zid. Uporediti iste putanje sa zidom i bez njega, obe ivice, prekid uočavanja i gubitak potvrđenog kontakta. Proveriti prikaz i da li Kain skriven iza zida može da usmerava pogled. Navigacija i patrole ostaju za kasnije.

## 24. decembar 2026. · Architecture 03

**[Odvajanje vida od konusa](docs/Architecture03.md) prošlo je automatizovane provere.** Kandidat na `experiment/architecture-03`, implementacija `824d0493`, polazi od `main` na `bdb431c`. Godot 4.8, [watch.tscn](game/watch.tscn), paket od 10.271.880 bajtova sa SHA-256 `d01adf11778fa31cd805262fd30fbfb5134a3cff58b1d015c53b98e83c410758`. Grana `main` i oznaka `sight-06` su sačuvane.

Senzor čuva smer, a grafički čvor `Cone` je opcioni prikaz. Sva tri režima na 60 i 120 kadrova daju iste tragove kroz 1.440 koraka. Prošlo je 151 dodatnih provera i svih 51 snimaka se podudara. Bez grafike se puni zapis originalne putanje razlikovao od koraka 391. [Protokol i nalazi](docs/Architecture03.md) navode granice zaključka, kontrolne vrednosti i lokaciju dokaza.

**Pre spajanja na main** dizajner treba da potvrdi kandidata. U slobodnoj igri proveriti čučanj pre i posle potvrde, V i gubitak kontakta iza luka. Predlog za Sight 07 je jedan visoki zid na istoj putanji, sa proverom obe ivice, zaklona pre i posle potvrde i usklađenosti crteža sa detekcijom. Navigacija i patroliranje su kasnije etape.

## 24. decembar 2026. · Architecture 02

**[Pregled arhitekture](docs/Architecture02.md) je završen.** Grana `main` na početku pregleda je `987757b`. Svih 46 fajlova igre odgovara oznaci `sight-06` na `2c411d3f`. Izvorna implementacija je `6f07730e`, scena [watch.tscn](game/watch.tscn), paket `focus-e`. Pregledani su kod, modeli i postojeći zapisi. Igra i testovi nisu pokretani.

Kretanje i red naloga već pripadaju svakom liku. Izbor likova, klipovi animacije i senzor još zavise od trenutne scene. Arhivirani tragovi simulacije poklapaju se na svih 1.440 koraka. Pri potvrdi na koraku 251 prikaz je u jednom prolazu još pokazivao `?`. Predviđena interpolacija objašnjava razliku. Prikaz nije pouzdan izvor za odluke o borbi.

**Sledeći predlog čeka odobrenje.** [Prvo reprodukovati vidljivu kontrolu](docs/Architecture02.md#prva-sledeća-provera-po-odobrenju) uz beleženje simulacije nezavisno od grafičkog čvora. Zatim proveriti isti trag sa vidljivim, skrivenim i uklonjenim konusom. Zid, druga meta, navigacija i borba ostaju za kasnije. Kapacitet većeg broja jedinica još nije izmeren.

## 24. decembar 2026. · Glavni projekat

**Bliss-Godot na grani `main` je radni projekat.** [Sight 06](https://github.com/nikolicmiodragmisa-maker/Bliss-Godot/tree/sight-06) je prihvaćena polazna verzija. Oznaka `sight-06` upućuje na `2c411d3f564eb5d517eea745a2b90b0462c032e2`. Raniji `Development` služi kao arhiva. Za nastavak koristi [pravila čuvanja verzija](AGENTS.md#čuvanje-verzija).

Iz svežeg privatnog klona potvrđeno je svih 55 fajlova polaznog commita, uključujući 46 fajlova igre iz [spiska SHA-256](docs/Sight06.sha256). Lokalna arhiva `../Arhiva Codex/Sight-06_6f07730e/Bliss-Sight-06.zip` sadrži provereni paket, 100 ulaza i 145 dokaza. SHA-256 arhive je `51946f9163310f6a50bd7442764a339de90557335e96b10505ce0efe23025d9c`. Arhiva čuva i tadašnja uputstva koja pripadaju starom radnom prostoru.

Organizacija projekta je promenjena bez izmena igre. Razvoj ostaje na čekanju. Prvi predlog je [provera nezavisnosti vida od prikaza](#sledeća-provera-tek-po-odobrenju).

## 23. decembar 2026. · Izdvajanje za privatni GitHub

Izdvojena je verzija Sight 06 (`focus-e`) za Godot 4.8, sa odlukama iz razgovora o dizajnu. Igra ima jednu metu i jednog posmatrača na otvorenom polju. Cilj izdvajanja je da se sadržaj projekta može obnoviti bez stare Git istorije. Izmene iz arhive ne prenose se automatski.

| Podatak | Vrednost |
| --- | --- |
| Izvorna grana | `experiment/godot-squad` |
| Implementacija Sight 06 | `6f07730e507d8e679b2fa5bf1ca91b425c2090ec` |
| Polazni commit pri izdvajanju | `3fb90b1e4a38642b633234ee78c0d6ced8496139` |
| Dokumentacija | Odluke od 23. decembra obuhvataju i lokalne zapise nastale posle polaznog commita. |
| Izvorna scena | [watch.tscn](game/watch.tscn) i [field.tscn](game/field.tscn) |
| Sadržaj igre | [46 fajlova, 22.111.717 bajtova](docs/Sight06.sha256) |
| SHA-256 korišćenog Godota | `8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c` |
| SHA-256 proverenog lokalnog paketa | `b8b220dfb123ae308f742d6761ea42c39d1f3f2310015d3b43070cba7b4e1b5a` |

### Provereno u izvornoj verziji 22. decembra

Dva tempa prikaza dala su isti trag kroz 1.440 koraka simulacije. Prošlo je 289 provera i 20.864 geometrijska uzorka. Stalni ritam koraka gubio je metu na 1 m. Prilagođen ritam i izmene položaja ruku i krila održali su kontakt na svih 16 kružnih putanja. U 14.343 proverene poze nije pronađen ispitivani presek udova ili krila.

Snimci, dijagnostika, paket i izvorni manifest ostaju u lokalnoj arhivi. Referenca za merenja je `research/standalone/solo/runs/focus-e/manifest.json` iz polaznog projekta. Pri izdvajanju su provereni bajtovi datoteka. Igra i merenja nisu ponovo pokretani.

### Gde tražiti ponašanje

[Pogled i otkrivanje](game/sentry.gd) · [Osmatranje](game/idle.gd) · [Okret u mestu](game/pivot.gd) · [Iscrtavanje konusa](game/sight.gdshader) · [Nalozi](game/field.gd) · [Kretanje](game/unit.gd)

Za slobodnu igru ostaje procena da li posle gubitka kontakta zadržavanje poslednjeg smera od 0,48 s deluje prirodno. Otvorena pitanja su delimičan zaklon, istovremeno uočavanje više meta i odziv na ručne komande.

### Sledeća provera tek po odobrenju

Proveriti da li simulacija može da koristi smer lica nezavisno od prikaza konusa. Uporediti istih 1.440 koraka sa vidljivim, skrivenim i uklonjenim prikazom. Sačuvati prvu razliku u položaju, smeru, frontu ili stanju. Za poređenje će biti potrebna izvorna kontrolna putanja iz lokalne arhive. Detalji su u [odlukama o igri](docs/Architecture.md). Jedan visoki zid za Sight 07 dolazi kasnije.

### Poreklo materijala

Modeli i teksture u igri su adaptacije prema slikama koje je dizajner dostavio u arhivama `Kain-3D-Reference.zip` i `Raziel-Defiance.zip`. Uključene su samo datoteke Godot projekta. Originalne arhive, radni materijali za modelovanje, glasovi i istorijske verzije ostaju van ove kopije. Stariji resurs `watchman.res` je isključen iz izvoza u [podešavanjima](game/export_presets.cfg) i izostavljen ovde. Kopija je namenjena privatnom radu.
