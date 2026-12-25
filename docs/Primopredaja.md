# Primopredaja · Poligon 01

**25. decembar 2026.** Dizajner je isprobao i prihvatio Poligon 01. Razgovor se nastavlja na srpskom, latinicom. Za rad koristi `Bliss-Godot`, granu `main` i [najnoviju stavku dnevnika](../ProjectState.md). Ako je dnevnik noviji od ove beleške, prednost ima dnevnik. Sačekati sledeći nalog za razvoj.

## Gde smo stali

- Godot 4.8 stable Win64 `6b1d9928d`, [projekat](../game/project.godot) i [početna scena](../game/course.tscn). Git oznaka sa opisom `poligon-01` pokazuje na implementaciju `b8f568d2679519637403361ce9d7547c0f3ac9de`. Grana `experiment/course-01` završava se na `3b49c4b6`. Taj sledeći commit dodaje [uputstvo za obnovu](Poligon01.md#obnova) i [86 kontrolnih vrednosti](Poligon01.sha256). Za izvore zajedno sa primopredajom koristi `main`.
- [Prvi prolaz](../README.md#prvi-prolaz) pokriva komande, promenu zaklona i putanje. [Rezultati](Poligon01.md#provera) odvajaju automatizovane probe od iskustva dizajnera. Arhiva izdavanja i izvršni program Godota su lokalni. [Postupak čuvanja](../AGENTS.md#čuvanje-verzija) važi i za naredne probe.
- U lokalnom radnom prostoru pokretač je `../Arhiva Codex/Poligon-01_2026-12-25/release/Isprobaj Poligon 01.cmd`. Prethodne scene su za poređenje. Za starije dokumente važe tadašnje prečice i grane. Istorijska radna kopija `Development` ostaje odvojena.

## Šta može da se igra

| Oblast | Prihvaćeno ponašanje u ovoj sceni |
| --- | --- |
| Likovi i vid | Kain i probni saputnik mogu da se biraju odvojeno ili zajedno. Raziel stoji i menja smer pogleda. V menja prikaz konusa. Dodir sa vidljivim delom tela, stav i zaklon utiču na opažanje. |
| Prikaz opasnosti | [Dalji lukovi](Sight10.md) ostaju vidljivi i u čučnju gde nema zaklona. [Visina](Sight11.md) pomera granicu pune zone. Za grupu se prikazuje gde je bar jedan lik izložen, a uz kursor se vidi procena po liku. Bez selekcije prikaz koristi podesivu visinu. |
| Kretanje | Desni klik, dvoklik za sprint, Shift za niz, S za prekid. Put zavisi od prostora za telo. Klik uz zid traži blisko slobodno mesto. Promena prolaza može izazvati obilazak ili prekinuti niz samo za lika koji ne može do cilja. K i S na tlu označavaju fizičke otiske. |
| Kamera | Srednji taster ili G zadržava uhvaćenu površinu pod pokazivačem do ivice. Tokom prevlačenja izostaju najave pod mišem. Alt uz srednji taster menja rotaciju i nagib, točkić zum, Home vraća početni pogled. |
| Poligon | F1 meni, F2 opšti parametri, F3 za liticu i po jedan zid, stub i stenu. F4 menja prolaz, F8 prikazuje dijagnostiku. Izmene traju do ponovnog učitavanja scene. |
| Raspored | Od Raziela prema Kainu je 40°, prema sredini zida 45°, a sam zid je zakrenut 45°. Kamera počinje na 0°, nagibu 56° i zumu 100%. U [kontrolnoj sceni](../game/navigation.tscn) zid ostaje na 40°. |

Pri promeni mehanike dodaj smislene klizače i prekidače odgovarajućoj grupi. Proveri primenu uživo i povratak početnih vrednosti. Odvojeno proveri prolaz, izloženost i prikaz. [Architecture 04](Architecture04.md) čuva ranija merenja troška vida i animacije. Kapacitet za stotine pokretnih likova ostaje otvoren.

## Vodič kroz odluke

Brojevi prate razgovor sa dizajnerom. Povezani odeljci čuvaju pravila i otvorena pitanja. Ponašanje opisano u prethodnoj tabeli je osnova za nastavak.

| Pitanja | Gde je dogovor i šta ostaje za kasnije |
| --- | --- |
| 1–4 | [Stanovnici i kontrola](Architecture.md#kontrola-i-borba) · Kain i do četiri imenovana saputnika pod direktnom kontrolom. |
| 5–12 | [Borba](Architecture.md#kontrola-i-borba) i [potraga](Architecture.md#vid-uzbuna-i-izviđanje) · desni klik, automatski napad početno isključen, A uz klik na tlo za kretanje uz napad. Upitnik dopušta kritični udarac, uzbuna ga isključuje za sve do kraja potrage. Prenošenje tela i reakcija na pronađeno telo ostaju za razvoj. |
| 13–18, uključujući 17a i 17b | [Vid i izviđanje](Architecture.md#vid-uzbuna-i-izviđanje) · otkriven teren ostaje poznat. Planirani su privremeno upozorenje iz magle, linija od njene ivice do proveravane tačke i veći domet izviđanja sa visine. |
| 19–25 | [Kretanje i kamera](Architecture.md#kretanje-i-kamera) · igrač sam izbegava konuse. Merdevine kao prolaz, ručni skok za sposobne likove, slojevi sveta i presek prostorije ostaju za kasnije. |
| 26–30, 32–33 | [Veza sa Kainom](Architecture.md#kontrola-i-borba) · neposredna udaljenost, svet van dometa u sivim tonovima. Pokazivač se prazni osim dok neprijatelj potvrđeno vidi i prati baš tog saputnika. Na nuli kratko čeka. Odgovor 41 precizira odlazak preko poslednjeg Grace-a. |
| 31, 34 | [Vreme](Architecture.md#razvoj-i-odmor) · Kainova sposobnost usporava i saputnike, dejstvo postepeno popušta. |
| 35–43 | [Magije i oprema](Architecture.md#razvoj-i-odmor) · jedna pronađena magija dodeljena jednom liku na Grace-u. Tab menja aktivnog lika u grupi. Pojedinačni inventari i zajednički kovčeg. Pri rastanku na Grace-u vraćaju se pozajmljeni predmeti i oslobađa magija. |
| 44–49 | [Odmor, smrt i nastavak](Architecture.md#razvoj-i-odmor) · povratak običnih protivnika, trajno poražen boss, oporavak ispuštenog resursa i ponovno okupljanje družine po smrti Kaina. Pri nastavku igre Kain zadržava nošeno telo, živi stražari nastavljaju rutine. |
| 50–52 | [Buka i tragovi](Architecture.md#buka-i-tragovi) · radnja, podloga i brzina utiču na buku. Detalji poziva u pomoć ostaju otvoreni. |
| 53–57 | [Ritam borbe](Architecture.md#kontrola-i-borba), [prekidi zamaha](CombatTiming.md) i [nevidljivost](Architecture.md#vid-uzbuna-i-izviđanje) · ručni tajming bez pauze za planiranje, osnovni napad izbliza, daljinski preko sposobnosti. Stanje mete proverava se pri pogotku. Osnovna nevidljivost tada prestaje. |

**Otvorene ideje.** [Spisak prema autoru predloga](Ideje.md) čuva pomeranje i bacanje kamena, telekinezu, zamke, mostove i privremeni led. Pomeranje stene u F3 služi izmeni scene. Sposobnosti likova tek treba odabrati i isprobati. [Moguća proširenja](Architecture.md#mogućnosti-za-kasniju-odluku) uključuju talente, dupliranje magija i pamćenje opreme.

## Predlog prve provere

**Tek po odobrenju.** Iz prihvaćenog stanja izdvojiti malu probu sa jednim zidom, nepomičnom metom i jednim posmatračem. Posmatrača provesti po zadatoj putanji tamo i nazad pored ivice zaklona, bez uvođenja patroliranja. Sačuvati kontrolu sa nepomičnim posmatračem.

**Hipoteza.** Pri kretanju bi senka mogla da ostane vezana za staru tačku. [Posmatrač](../game/sentry.gd) pri pozivu `refresh_wall()` gradi [senku](../game/wall_shadow.gd) iz tadašnjeg položaja. Proveriti da li je pri samom pomeranju ažuriraju svi korisnici pre uvođenja bilo kakve izmene. To je rizik koji još nije potvrđen.

**Merilo.** Za oba smera zabeležiti položaj očiju, vidljive delove mete i prvi korak promene kontakta. Uporediti sa nezavisnim zracima u testu. Za isti stav i visinu proveriti najavu i [prikaz zaklona](../game/sight.gdshader) sa obe strane ivice. Razlikovati geometrijski kontakt od kasnijeg dolaska fronta do mete. Ponoviti sa skrivenim konusom, uporediti trag simulacije i izmeriti trošak po koraku. Pri odstupanju sačuvati prvi različiti korak i uslove. Broj posmatrača, patrola, potraga i buka ostaju zasebne odluke.

## Poruka za novi čet

> Nastavljamo Bliss u istom radnom prostoru, na srpskom latinicom. Pročitaj AGENTS.md, Bliss-Godot/AGENTS.md, vrh Bliss-Godot/ProjectState.md i Bliss-Godot/docs/Primopredaja.md. Prihvaćen je Poligon 01. Samo preuzmi kontekst i ukratko predloži prvu proveru pogleda jednog pokretnog posmatrača. Sačekaj moj nalog pre izmena i pokretanja.
