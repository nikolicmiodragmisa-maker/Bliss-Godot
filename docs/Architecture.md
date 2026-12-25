# Architecture 01 · odluke o igri

**Razgovor sa dizajnerom, 23. decembar 2026.** Ovde su odluke iz pitanja 1–57, uključujući dopune 17a i 17b, sa kasnijim pojašnjenjima do Poligona 01. Cilj je jednostavna igra. [Primopredaja](Primopredaja.md) razdvaja ono što danas može da se igra od pravila za buduću probu i otvorenih ideja. Za svaki novi korak sačekati nalog dizajnera.

## Kontrola i borba

- **Šunjanje i borba.** Igrač ima dobar razlog za tihu eliminaciju jer štedi zdravlje i potrošne predmete. Kad ga otkriju, ima na raspolaganju punu borbu u realnom vremenu sa RTS komandama, pozicioniranjem, osnovnim napadima i sposobnostima.
- **Stanovnici i družina.** Svet ima neprijatelje, neutralne jedinice koje mogu biti neprijateljske ili pasivne, životinje i NPC-eve. Igrač može da pozove samo određene likove sa imenom. Običan stražar ostaje izvan sistema regrutovanja. Igrač direktno kontroliše najviše pet likova ukupno, Kaina i do četiri saputnika. Može da ih bira pojedinačno ili grupno. Pridruživanje samo po sebi ne pokreće automatsko praćenje.
- **Domet Kaina.** Važna je blizina, bez obzira na zidove i dužinu puta. Unutar dometa svet je u boji. Izvan dometa teren i likovi su crno-beli. Magla nad neistraženim prostorom je odvojena.
- **Razdvajanje družine, pravilo za probu.** Svaki saputnik izvan dometa postepeno gubi vezu sa Kainom. Igrač zadržava punu kontrolu do pražnjenja pokazivača. Povratak u domet ga obnavlja. Naziv i veza sa lojalnošću ostaju otvoreni.
- **Izuzetak pri otkrivanju.** Pražnjenje miruje samo dok bar jedan neprijatelj potvrđeno vidi i prati baš tog saputnika (`!`). Čim prestane poslednji takav kontakt, pražnjenje se nastavlja. Samo `?`, uzbuna zbog druge mete ili potraga posle gubitka kontakta nisu dovoljni.
- **Odlazak.** Pri nuli kontrola prestaje. Saputnik kratko sačeka pa polako kreće do poslednjeg posećenog Grace-a. Kain ga može sustići i povratiti kontrolu. Po dolasku na Grace saputnik vraća dobijene predmete u zajednički kovčeg i vraća se svom zadatku sa osnovnom ličnom opremom. Za ponovno pridruživanje treba ga pronaći, a za vraćanje opreme iz kovčega dovesti do Grace-a.
- **Komande.** Warcraft III je osnovna referenca za RTS ponašanje. Za prikradanje uzeti u obzir real-time tactics igre. Za prvu probu automatski napad je isključen. Skriveni saputnik zato sam ne prekida zasedu kad otkriju Kaina. Izbor režima automatskog napada ostaje za kasnije. A i klik na tlo daju selekciji nalog za kretanje uz napad na najbliže neprijatelje na putu. Običan desni klik na neprijatelja nalaže napad na tu metu.
- **Ritam borbe.** Osnovni napad je uvek izbliza. Luk, projektili i udaljeni udarci koriste se kao posebne sposobnosti. Tajming i pozicioniranje su veština igrača. Nema zasebnog režima planiranja, automatskog usklađivanja pogodaka ili čekanja na zajednički signal. Shift red ostaje. Kainovo usporavanje je posebna sposobnost. [Istraživanje prekida zamaha i magija](CombatTiming.md)
- **Kritični udarac iz prikrivenosti.** Isti desni klik koristi mogućnost kritičnog udarca kada su uslovi ispunjeni. Provera je u trenutku pogotka. Moguć je protiv svake vrste neprijatelja, čak i tokom uočavanja (`?`). Crveni `!` označava uzbunu i isključuje taj udarac za sve napadače, uključujući saputnika koga stražar nije video. Ako se `?` tokom zamaha promeni u `!`, sledi običan pogodak. Slabija meta može poginuti od jednog kritičnog udarca. Jačina tek treba da se odredi.
- **Tela.** Igrač može da pomeri telo posle eliminacije. Snaga lika utiče na način prenošenja i brzinu. Primeri su vučenje po tlu, nošenje preko ramena i trčanje sa telom u rukama.

## Vid, uzbuna i izviđanje

- **Uzbuna i potraga.** Kada izgubi metu iz vida, uzbuđeni stražar je traži. Za prvu probu ponovo je ranjiv na kritični udarac iz prikrivenosti tek kad završi potragu i smiri se. Pronađeno telo izaziva uzbunu. Stražar treba da može da upozori obližnje saveznike. [Predlog dizajnera za prekid poziva u pomoć](Ideje.md#poziv-u-pomoć-koji-igrač-može-da-spreči--25-decembar-2026) ostaje za kasnije.
- **Prilazak i magije.** Očekivanje je da će stražar u običnom prilasku spreda uočiti napadača na vreme. Nevidljivost može da spreči vizuelnu detekciju, a naglo premeštanje iza stražara da omogući iznenadni udarac. Dodatni uslov ugla nije utvrđen.
- **Nevidljivost, smer za kasnije.** Osnovna traje nekoliko sekundi i prekida se pri udarcu. Jača varijanta bi mogla da dozvoli napade tokom nevidljivosti. Protivnik sa sposobnošću otkrivanja mogao bi da je vidi. Običnim magijama uzori su Warcraft III i Dota 2, a za prikradanje dodatno Desperados III, Shadow Tactics i Elden Ring. Izrada magija se odlaže.
- **Vidljivost jedinice.** Izdvojiti telo za sudar od delova po kojima se procenjuje izloženost. Prsti, mač i ukrasi se zanemaruju. U [prihvaćenoj probi](Poligon01.md) proveravaju se teme, grudi i noge iz visine očiju posmatrača. Glava prati animaciju. [Visina uspravnog lika](Sight11.md) menja granicu pune zone neprekidno, a spoljni domet ostaje na podešenoj vrednosti, početno 15 m. Small, Medium i Large mogu kasnije biti nazivi za građu likova.
- **Više meta.** U [sadašnjem proračunu](../game/sentry.gd) postoji zajednički front. Raziel prati najbliži vidljivi kontakt. Pri potvrdi beleži sve tada vidljive članove. Za budući prekid trošenja veze bitno je i koga stvarno prati. Za ponašanje dve mete na 4 i 12 m uzor je Desperados III. [Objašnjenje dizajnera](https://www.reddit.com/r/Games/comments/harscm/comment/fv4nnr6/) opisuje napredovanje fronta i proveru tačke na tlu. Podudarnost sa uzorom za te dve udaljenosti nije proverena.
- **Istraživanje mape.** Magla pokriva neistraženo. Jednom otkriven prostor ostaje vidljiv i posle odlaska svih članova družine. Visina povećava domet izviđanja. Zidovi i zatvoreni krovovi i dalje sprečavaju pogled pri izviđanju.
- **Informacije za igrača.** Za više stražara planiran je izbor konusa klikom na protivnika. Danas V uključuje ili skriva prikaz jednog konusa. Ako stražar u magli počne da uočava lika, odmah prikazati stražara, upitnik i smer opasnosti. Kada se lik skloni, taj prikaz ubrzo nestaje. Upozorenje ne otkriva trajno mapu.
- **Provera tačke.** Igrač postavlja oznaku na otkriveno tlo da vidi ko ga trenutno osmatra. Za skrivenog posmatrača isprekidana linija ide samo od ivice magle do oznake. Igrač saznaje s koje strane preti opasnost. Tačna pozicija, silueta i ostatak konusa ostaju skriveni.

## Buka i tragovi

- **Domet buke.** Svaka akcija može da ima podesiv domet do kojeg je stražar čuje. Na običnom tlu hodanje i trčanje imaju domet nula. Skok, kritični udarac iz prikrivenosti, sukob oružja i svaka magija imaju sopstvene vrednosti. Tiha eliminacija može se čuti u blizini.
- **Podloga i način kretanja.** U plitkoj vodi šunjanje se čuje malo, obično kretanje više, a sprint najdalje. Doskok u vodu čuje se dalje nego na suvom tlu. Oprema ili buduća unapređenja mogu to promeniti. U blatu jedinice mogu ostavljati otiske koje stražari istražuju.
- **Reakcija.** Stražar koji čuje nešto sumnjivo kreće ka izvoru i istražuje okolinu. Za probu potrage ostaju tačni podaci preneti pozivom u pomoć, ponašanje grupe i prikaz buke igraču.

## Kretanje i kamera

- **Putanja.** Obična navigacija vodi se prohodnošću za konkretnog lika. Ne zaobilazi vidne konuse, ni u čučnju. Igrač bira zaklon i putne tačke. Dostupne merdevine i drugi predviđeni prolazi mogu se koristiti automatski. Posebne mogućnosti penjanja mogu zavisiti od lika.
- **Skok.** Za lika koji može da skoči predviđena je zasebna komanda za namerno savladavanje prepreka, recimo skok na kutiju pa na krov tokom bekstva. Cilj je tačka kursora, do maksimalnog dometa skoka u tom smeru. Navigacija sama ne pokreće takav skok.
- **Nedostupan cilj.** Svaki izabrani lik proverava može li do cilja. Oni koji mogu idu, ostali ostaju na mestu i prijavljuju problem. Ako se put zatvori bez obilaska, prekinuti kretanje i prijaviti prepreku, po mogućstvu glasom. U [probi prolaza](Navigation02.md) obilazak čuva red Shift. Ako put do zadatog cilja nestane bez mogućnosti obilaska, preostali red tog lika se briše. Ponovno otvaranje traži novi nalog. Klik tik uz zid prvo traži najbliže mesto sa prostorom za telo na istoj podlozi.
- **Prostor.** Slobodno istraživanje, povezani delovi sveta, neprimetan ulazak u podzemlje. Krovovi, mostovi i drugi predmeti mogu biti površine za kretanje i penjanje. Koristiti jednostavna pravila koja daju uverljive rezultate. Kamera se slobodno rotira i prilagođava prikaz zaklonjenom liku ili podzemlju. Skrivanje krova pred kamerom ne uklanja prepreku u svetu.
- **Presek zgrade.** Pri ulasku otvoriti pogled na celu prostoriju uklanjanjem delova zidova i krova iz prikaza. Mali kružni otvor oko lika nije dovoljan. Ako su likovi na oba nivoa, probati postepenu providnost krova uz jasniji prikaz mesta po kojem se hoda i potpuno vidljive otkrivene jedinice na krovu. Izgled tek treba uporediti u igri.

## Razvoj i odmor

- **Vreme.** Kainova sposobnost usporava svet, uključujući saputnike. Samo se Kain kreće brže u odnosu na usporeni svet. Usporavanje postepeno popušta. Zasebno podesiti da li postoji početno zamrzavanje, koliko ono traje, jačinu i trajanje usporavanja. Predmeti ili buduća unapređenja mogu menjati pojedine vrednosti.
- **Magije.** Za svaki lik posebno igrač na tački odmora (Grace) priprema ograničen izbor magija za pohod. Samo tamo menja koje od njih može da koristi. Svaka pronađena magija je jedinstvena i u isto vreme može biti pripremljena samo jednom liku. Broj mesta i konačne prečice ostaju otvoreni.
- **Grupna selekcija.** Prvi izabrani lik je aktivan. Taster sposobnosti poziva njegovu magiju. Tab prebacuje aktivnog lika bez gubljenja selekcije cele grupe. Svako ima sopstveni raspored.
- **Inventar.** Svako ima brza mesta za potrošne predmete, ograničen prostor za nošenje i zasebnu opremu. Za broj brzih mesta razmatraju se četiri ili šest, uz moguće proširenje torbama. Prenosive predmete likovi mogu direktno razmeniti, spustiti, pokupiti i uništiti. Uslov udaljenosti za razmenu još nije utvrđen. Sve Grace tačke pristupaju istom kovčegu.
- **Oprema.** Lik može da koristi više kategorija oružja, a specijalizacije se mogu preklapati. Na primer, jedan lik može da koristi bodeže i srednje mačeve, drugi čekiće i velike čekiće. Konačna podela nije određena. Pojedini predmeti, poput Kainovog ličnog mača, ne mogu se predati. Oružje može uticati na način napada. Ostaje otvoreno da li prenosiv mač novom vlasniku daje i poseban udarac.
- **Rastanak.** Kada saputnik stigne na Grace i napusti družinu, njegova pripremljena magija odmah je slobodna za dodelu drugom liku.
- **Odmor.** Obični protivnici se po pravilu obnavljaju i nastavljaju rutine. Poraženi boss ostaje mrtav. Uzet jedinstveni predmet više se ne pojavljuje u svom originalnom kovčegu. Kada saputnik pogine, ostali mogu nastaviti. Pali saputnik zadržava svoje stvari i vraća se s njima na Grace-u.
- **Smrt Kaina.** Na aktivnom Grace-u se okuplja cela trenutna družina, uključujući pale članove. Na mestu smrti ispada resurs za napredovanje. Može ga pokupiti bilo koji član družine. Naziv resursa i posledice naredne smrti pre preuzimanja tek treba potvrditi.
- **Nastavak igre.** [Automatsko čuvanje napretka](https://www.fromsoftware.jp/manual/eldenring/win/start.html) po uzoru na Elden Ring. Kain ostaje na mestu prekida i zadržava telo ako ga je nosio. Živi stražari se vraćaju svojim rutinama. Polazno tumačenje [izuzetka za nedovršeni susret u zatvorenoj areni](https://www.gamepressure.com/elden-ring/manual-saving-is-it-available/z6f6c7) predviđa nastavak ispred arene uz obnovljeno zdravlje bossa. Taj izuzetak čeka potvrdu dizajnera.

## Mogućnosti za kasniju odluku

Trgovci su deo vizije. Najamnici, stablo talenata, tačna ograničenja specijalizacije, mogućnost dupliranja magije, pamćenje prethodne opreme za brzo ponovno opremanje saputnika i projektili koji mogu fizički da promaše ostaju predlozi. Ne uvoditi posebne sisteme samo zbog moguće kasnije upotrebe.

## Posledice po arhitekturu · predlog za pregled

| Podatak | Kome pripada | Zašto je važno |
|---|---|---|
| Potvrđen pogled na konkretnog lika | Par posmatrač i meta | Samo praćenom saputniku zaustavlja pražnjenje veze. |
| Uzbuna i potraga | Posmatrač | Gubitak pogleda ne vraća odmah mogućnost kritičnog udarca. |
| Otkriveni deo mape | Igrač | Ostaje poznat i kad poslednji izviđač ode. |
| Upozorenje iz magle, linija do oznake, prikaz konusa | Prikaz za igrača | Privremeno upozorenje ne uklanja maglu. Skrivanje prikaza ne sme menjati simulaciju. |
| Odredište, red komandi i izvođenje tekuće akcije | Pojedinačni lik | Promena selekcije zadržava naloge. Tačke obilaska odvojene su od igračevih naloga. |
| Predmeti i magije | Jedan trenutni vlasnik ili mesto čuvanja, uz zasebnu dodelu magije | Pri povratku na Grace stvari se ne gube niti umnožavaju. |

**Šta je provereno.** [Architecture 03](Architecture03.md) potvrdio je isti trag za 1.440 koraka sa vidljivim, skrivenim i uklonjenim konusom. [Sight 07](Sight07.md) proverio je prvi visoki zid. [Sledeća predložena proba](Primopredaja.md#predlog-prve-provere) polazi od prihvaćenog Poligona 01.
