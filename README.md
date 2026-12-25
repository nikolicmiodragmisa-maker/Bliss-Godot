# Bliss · Komande 01

Proba za **Godot 4.8** na grani `experiment/commands-01`. [Početna scena](game/course.tscn) zadržava raspored Poligona 01. Kain je dole levo od Raziela, a između njih su zid, stub i stena. Kamera počinje na rotaciji 0°, nagibu 56° i zumu 100%.

Pre nastavka pročitaj [stanje projekta](ProjectState.md) i [primopredaju sa odlukama o igri](docs/Primopredaja.md). Prihvaćena verzija ima oznaku `poligon-01` na commitu igre `b8f568d2`. Na grani `main` su i [uputstvo za obnovu](docs/Poligon01.md#obnova) i [kontrolne vrednosti](docs/Poligon01.sha256), dodati naknadno.

## Otvaranje

1. Za probu izaberi `experiment/commands-01`, a za prihvaćenu verziju `main`. U Godot Project Manageru izaberi **Import**, otvori [game/project.godot](game/project.godot) i sačekaj uvoz modela i tekstura.
2. Pritisni **F5** za poligon. Kain je izabran. Za prethodni raspored otvori [navigation.tscn](game/navigation.tscn) i pritisni **F6**. [wall.tscn](game/wall.tscn) i [watch.tscn](game/watch.tscn) ostaju kontrolne scene.

## Probaj komande

U donjem desnom uglu pređi mišem preko ikona. Klikni na strelicu **D**, pa levim tasterom na tlo. Drži **Shift** pri izboru sledećeg odredišta da ga dodaš u red. Desni klik ostaje prečica za kretanje. Dok biraš cilj, desni klik, **C** ili **Esc** otkazuju samo izbor. **S** uvek zaustavlja izabrane likove.

Probaj **3**, zatim **X**. Štit pokazuje da obojica drže položaj. Izaberi **1** i pošalji Kaina na drugo mesto. Pritisni **2** i proveri da saputniku štit i dalje svetli. **Z** menja stav, a **V** uključuje i skriva konus. **Q W E R** čekaju magije, **A** napad i **F** patrolu. Te komande još ne izdaju naloge.

U **F2 → Komande** možeš da sakriješ panel i promeniš veličinu dugmadi. U **F2 → Svetlo** isključi **Jednobojne prepreke** za raniji izgled. Za pokret posmatrača postoji [izdvojena provera](docs/Komande01.md). U igrivom poligonu Raziel ostaje na mestu.

## Prvi prolaz

1. Drži **srednji taster** na tlu ili na strani zida. Zeleno sidro prati uhvaćenu tačku do ivice prozora. Za dalji pomak pusti taster i uhvati novu tačku. Probaj **G** uz pokret miša za isti gest. **Alt + srednji taster** i dalje menja rotaciju i nagib.
2. Pritisni **F3** ili klikni **Poligon**. Klikni stenu na mapi i vuci je levim tasterom. Žuti obris označava trenutni položaj, zeleni budući. Pusti iznad tla. Dok je panel otvoren desni klik i dalje šalje izabrane likove na odredište kada nema aktivnog pomeranja prepreke.
3. Izaberi **Zid**, **Stub** ili **Stena**. **Premesti na klik** prihvata sledeći levi klik na tlo. **Ukloni** ili **Delete** uklanja izabranu prepreku. Za povratak izaberi **Postavi na mapu** i klikni na tlo. Pomeranje otkazuješ desnim klikom ili tasterom **Esc**. Sledeći Esc zatvara panel.
4. U **F3 → Zid** namesti ugao, dimenzije, položaj i prolaz. Skroluj naniže do širine otvora i granica mape. **F4** otvara i zatvara prolaz. U **F3 → Litica** namesti stranu, visinu i položaj ivice. Svaka prepreka postoji po jednom. Izmene važe dok traje scena.
5. **F2** otvara opšte parametre. Možeš direktno da pređeš iz F2 u F3 i obrnuto. **Vrati početni poligon** menja samo teren i prepreke. **Vrati početne vrednosti** u F2 vraća opšta podešavanja. Ako lik zauzima mesto prepreke, pomeri lika pre vraćanja poligona.

### Prolaz u zidu

1. Odmah na početku pritisni **F4** ili klikni **Otvori prolaz** pored menija. Pogledaj koliko se Razielov konus pruža kroz sredinu zida.
2. Desnim klikom pošalji Kaina na tlo nekoliko polja iza prolaza. Dok još prilazi pritisni **F4**. Kain obilazi zid. Ponovi F4 dok je još ispred njega i proveri da li ponovo bira kraći put. Zatvaranje preko lika u otvoru je odbijeno.
3. Za drugu probu počni sa oba lika na istoj strani. Pritisni **3** i u **F3 → Zid → Prolaz** uključi **Otvoren prolaz** i **Zid do ivica mape**. Stavi **Širina otvora** na **0,95 m**. Zatvori panel i klikni na tlo nekoliko polja sa druge strane. Kain može da prođe, saputniku treba širi prolaz. Povećaj otvor na **1,40 m** i izdaj novu naredbu.
4. Probaj i zatvaranje dugačkog zida pre nego što lik stigne do prolaza. Ako nema obilaska, lik staje i gubi preostale naredbe iz reda Shift. Za ostale probe vrati početni poligon u F3.

### Kamera i kretanje

1. Pritisni **3**. Drži srednji taster preko Kaina i prevuci pogled kroz konus. Oznake odredišta i kartica izloženosti nestaju dok vučeš. Krugovi pod nogama ostaju. Pusti i ponovo pomeri miš da vratiš najavu. Probaj isto držeći samo **G** uz pokret miša.
2. Drži **Alt** pre pritiska srednjeg tastera. Vuci levo i desno za okretanje, gore i dole za nagib. Isti pogled možeš da namestiš preko **F2 → Kamera · pogled**. Klikni **Vrati pogled** ili pritisni **Home** da vratiš početni pravac, nagib i zum oko Kaina. Ostali parametri ostaju kako si ih podesio.
3. Pritisni **3** i pokaži na slobodno tlo. Uporedi krugove pod nogama i na odredištima **K** i **S**. U **F2 → Krugovi na tlu** promeni poluprečnik jednog lika i probaj nagibe 30° i 75°. Povećanje poluprečnika traži i više slobodnog prostora.
4. Klikni desnim tasterom na zid, zatim na vidljivo tlo sa druge strane. Za sprint klikni dvaput. Probaj oba kraja, **S** za zaustavljanje i **Shift + desni klik** za sledeće odredište. Stražar može da vidi lika tokom obilaska iako je cilj u zaklonu.
5. U **F2 → Navigacija** uključi **Raspored prati ugao zida**. Sa oba lika izabrana pokaži slobodno tlo. Položaji K i S prate početnih +45°. U **F3 → Zid** promeni ugao, pa klikni na broj da vratiš +45°. Pritisak na Home vraća samo kameru. Promena veličine prozora zadržava izabrani ugao kamere.

**F8** uključuje brojače. U samostalnoj igri pod Windowsom pogledaj poslednji red ako kamera stane dok držiš srednji taster. „Dole“ znači pritisnut, „gore“ znači otpušten. Ponovni **F8** sklanja prikaz.

U **F2 → Kamera · miš** možeš da isključiš **Drži G umesto srednjeg**. Klizač **Spoji kratke prekide** počinje na 100 ms. Kad prozor prijavi otpuštanje srednjeg tastera, kamera staje i kratko čeka pre vraćanja pokazivača. Na 0 ms vraća se odmah. Podesi **Veličinu sidra** od 60 do 180%. Opcija **Bez ivice i sidra** vraća prethodno relativno pomeranje. Njegova brzina se podešava zasebno.

### Poređenje sa Sight 11

Za ove starije kontrolne probe koristi **F6** na [navigation.tscn](game/navigation.tscn), sa zidom na +40° i prethodnim rasporedom kontrola prepreka u F2.

**Za poređenje visina** pritisni **3**, zatim **Space** da obojica čučnu. U **F2 → Visoki zid** spusti visinu na 0 m. U **Družina → Visina saputnika** pomeri klizač sa 138% na 100% pa nazad. U **Percepcija** pored klizača **Uticaj visine** videćeš granice u metrima po redosledu selekcije. Prebaci na 0% za poređenje sa prethodnom verzijom ili na 100% za srazmernu promenu.

Zatvori F2. Tasterima **1**, **2** i **3** uporedi granice pune zone. Na otvorenom, oko devet metara od Raziela, pre uzbune je Kain u čučnju skriven, a saputnik na 138% izložen. Izaberi obojicu i proveri pokazivačem. Za sledeće probe vrati početne vrednosti u F2.

**Meni** je gore levo na glavnoj sceni. Klikni ga ili pritisni **F1**. Možeš da otvoriš Parametre, vratiš kameru na Kaina, promeniš režim prozora ili oslobodiš kursor. Za izlazak izaberi **Izađi iz igre → Izađi**. U potvrdi je prvo izabrano **Otkaži**. Igra i prethodno izdate naredbe nastavljaju da teku dok je meni otvoren. **Esc** vraća iz potvrde na spisak, a sledeći **Esc** zatvara meni.

**Probaj Space** dok je Kain sam. Pritisni ga još jednom. Lukovi ostaju vidljivi van senke prepreke. Na tlu u daljoj zoni pre uzbune možeš videti oznaku **Skriven** dok Kain čuči i **Izložen** kad ustane. Crveni uzvičnik znači da potvrđenu metu neće sakriti sam čučanj na otvorenom.

**Pritisni 3** ili klikni **Obojica** u donjem levom uglu. Pojaviće se probni plavi saputnik, uvećan na 138% Kainove visine. Pritisni **1** za Kaina ili **2** za saputnika. Isti izbor možeš da napraviš klikom, dodavanjem uz Shift ili okvirom.

1. Dok Raziel gleda prema zidu, zaustavi osmatranje preko **F2 → Jedinice · Raziel → Ritam osmatranja** na nuli. U **Visoki zid** vrati ugao na **0°** za ovu kontrolnu probu, pa spusti visinu na **2,05 m**. Zatvori F2. Pomeri miš otprilike dva polja levo od sredine zida. Izmeni izbor tasterima 1, 2 i 3 dok miš ostaje na mestu.
2. **Puna zona** znači da posmatrač može da opazi bar jednog izabranog lika u čučnju. **Lukovi** označavaju daljinu ili zaklon dovoljan za čučanj pre potvrde. Razmaci među lukovima deo su šare. **Tačkice** pomažu pri razlikama u zaklonu i stavu. Za razliku između dve granice čučnja pogledaj oznaku uz miš.
3. Pritisni **Space** sa jednim likom pa izaberi obojicu. Pre potvrđenog otkrivanja lik u čučnju može da se sakrije u daljoj zoni. Proveri i kretanje grupe, sprint i zaustavljanje. Promena selekcije ne sakriva lik koji je već pred Razielom.
4. Za nepravilne zaklone skloni zid na 0 m. Uključi **F2 → Stub i stena**. Probaj različite položaje i visine, prvo zasebno pa zajedno. Za povratak na početnu solo probu klikni **Vrati početne vrednosti**.
5. Levi klik na prazno skida selekciju. Ostaje Razielov pogled sa senkama prepreka, bez grupnih tačkica i podataka o likovima. Izaberi ponovo 1, 2 ili 3.
6. U **Lukovi i izloženost** menjaj razmak i debljinu, tačkice, **Lukovi iza niskog zaklona** i **Visina bez selekcije**. Prikaz koristi referentne visine. Ako isključiš **Stabilne visine uz kursor**, oznaka uz miš prati trenutnu vertikalnu pozu. U **Družina** podešavaš saputnika i grupni razmak. Stvarna detekcija uvek uzima trenutnu pozu i širinu grudi.

### Visina i litica

1. Pre prvog pomeranja Kaina otvori **F2 → Jedinice · Raziel** i stavi **Ritam osmatranja** na nulu dok je Raziel okrenut prema zidu. Ako se već okrenuo, sačekaj da opet gleda prema zidu. U **Visina i pogled** uključi **Prikaži zrake do tela**.
2. U **Visoki zid** postavi visinu na **1,60 m**. Pošalji Kaina na tlo otprilike jedno polje levo od sredine zida. Zelena linija do glave označava da je vidljiva. Crvene linije označavaju zaklonjene delove. Pri promeni stava tasterom **Space** prati trenutak u kojem glava zađe za zid. Probaj 0,05 m pa 2,80 m.
3. Za liticu skloni zid na 0 m. U **Visina i pogled** pomeri **Ivica litice X** na 12 m pa **Visina litice** na 4 m. Drži Kaina uspravno. Pošalji ga do ivice i zatim nekoliko polja ulevo. Probaj i suprotnu stranu, sa rubom na 13 m i uključenim **Izdigni desnu stranu**. Za prelazak preko ivice spusti liticu na 0 m.

### Ostale kontrole

U samostalnoj igri pomeri pokazivač do ivice ekrana i zadrži ga tu. U uglovima kamera ide dijagonalno. **Home** vraća pogled prema Kainu. **F11** prebacuje igru u prozor ili na ceo ekran, **F10** uključuje i isključuje ograničenje kursora. **Esc** zatvara otvoreni panel, a kada je panel zatvoren oslobađa kursor. Dok podešavaš parametre, pomeranje uz ivice miruje.

Otvori **F2 → Ekran i ivice** za podešavanje brzine i odziva. U ovoj probi i dalje se hoda po ravnom delu pojedinog nivoa. Pomeranjem klizača za liticu možeš promeniti visinu podloge pod jedinicom. Penjanje i skok ostaju za kasnije.

Klikni desnim tasterom na tlo, pa brzo dvaput na drugo mesto. Dva prstena potvrđuju sprint. Pritisni **F2** ili otvori **Parametri** u gornjem desnom uglu. U grupi **Kretanje** promeni sprint sa 150% na 140% i uporedi brzine. Otvori **Percepciju** i pomeri klizač za ugao vida dok Raziel osmatra. Klik na vrednost pored klizača vraća samo taj parametar. Zatvaranje panela čuva izmene do izlaska iz igre.

### Proba zaklona u kontrolnoj sceni

1. Desnim klikom pošalji Kaina na tamno tlo između dva niza lukova, nekoliko polja levo od zida.
2. Na početnim vrednostima pomeri ga nagore među lukove. Čim se pojavi **?**, vrati ga u zaklon. Oznaka nestaje, a narandžasta zona počinje da se povlači.
3. Probaj isto s donje strane, ovaj put sačekaj crveni **!**. Čučanj na otvorenom posle potvrde ne prekida praćenje. Potpun zaklon prekida ga odmah.

Kain bira prolaz oko zida prema dužini puta. Za prilaz iz zaklona sam zadaj međutačke uz Shift. Stvarno nedostupan cilj prekida preostale naloge tog lika. Drugi član može da nastavi.

## Komande u poligonu

| Radnja | Kontrola |
| --- | --- |
| Izbor lika | Levi klik, dodavanje uz Shift ili okvir levim tasterom |
| Kain, saputnik, obojica | 1, 2, 3 ili klik na odgovarajuće polje |
| Kretanje i dodavanje tačke | Desni klik ili D pa levi klik. Shift dodaje tačku |
| Sprint i dodavanje sprint deonice | Desni dvoklik i Shift + desni dvoklik |
| Meni i izlaz iz igre | F1 ili dugme Meni, zatim Izađi iz igre i potvrda |
| Panel sa parametrima | F2 ili dugme Parametri, Esc za zatvaranje |
| Uređivanje prepreka | F3 ili dugme Poligon, prevlačenje levim tasterom |
| Otvaranje i zatvaranje prolaza | F4 |
| Brojači srednjeg tastera | F8 |
| Zaustavljanje i pražnjenje reda | S ili C dok ne biraš cilj |
| Držanje položaja do nove naredbe kretanja ili prekida | X |
| Promena stava | Z ili Space |
| Prikaz konusa | V |
| Pomeranje kamere | Drži srednji taster ili G i vuci mišem, strelice ili ivice ekrana |
| Okretanje oko centra pogleda | Alt + srednji taster ili Alt + G, vuci levo i desno. Alt + Q / E u poligonu, Q / E u kontrolnim scenama |
| Nagib kamere | Alt + srednji taster ili Alt + G, vuci gore i dole. Može i Page Up / Page Down |
| Zum | Točkić oko pokazivača ili + / − oko centra |
| Početni pogled oko Kaina | Home ili Meni → Vrati kameru |
| Ceo ekran ili prozor | F11 |
| Zadržavanje kursora u igri | F10 |

## Dokumentacija

- [Komande, senka u pokretu i obnova](docs/Komande01.md) i [kontrolne vrednosti za Komande 01](docs/Komande01.sha256).
- [Poligon, sidro, provere i obnova](docs/Poligon01.md) i [kontrolne vrednosti za Poligon 01](docs/Poligon01.sha256).
- [Prolaz, putanje, zaklon i obnova](docs/Navigation02.md) i [kontrolne vrednosti za Navigation 02](docs/Navigation02.sha256).
- [Pregled aktivnih modula, rezultati i obnova](docs/Architecture04.md) i [kontrolne vrednosti za Architecture 04](docs/Architecture04.sha256).
- [Prevlačenje bez najave na tlu](docs/Camera04.md) i [kontrolne vrednosti za Camera 04](docs/Camera04.sha256).
- [Držanje srednjeg tastera i provere](docs/Camera03.md) i [kontrolne vrednosti za Camera 03](docs/Camera03.sha256).
- [Kontrole kamere, otisci i provere](docs/Camera02.md) i [kontrolne vrednosti za Camera 02](docs/Camera02.sha256).
- [Dijagonala, prilazak i obilazak zida](docs/Navigation01.md) i [kontrolne vrednosti za Navigation 01](docs/Navigation01.sha256).
- [Odredišta i provera prostora](docs/Navigation00.md) i [kontrolne vrednosti za Navigation 00](docs/Navigation00.sha256).

- [Ideje dizajnera i Codexa](docs/Ideje.md) za buduće probe, dogovoreni smer i otvorena pitanja.
- [Granica čučnja prema visini](docs/Sight11.md) i [kontrolne vrednosti za Sight 11](docs/Sight11.sha256).
- [Meni, prečice i provera izlaska](docs/Menu01.md) i [kontrolne vrednosti za Meni 01](docs/Menu01.sha256).
- [Lukovi u čučnju i prikaz bez selekcije](docs/Sight10.md) i [kontrolne vrednosti za Sight 10](docs/Sight10.sha256).
- [Lukovi, izloženost i rezultati](docs/Sight09.md) i [kontrolne vrednosti za Sight 09](docs/Sight09.sha256).
- [Visina, pogled i rezultati](docs/Sight08.md) i [kontrolne vrednosti za Sight 08](docs/Sight08.sha256).

- [Stanje projekta](ProjectState.md) beleži granice ove verzije, rezultate provera i predlog sledećeg koraka.
- [Pregled arhitekture](docs/Architecture02.md) beleži stanje pre [prve provere visokog zida](docs/Sight07.md).
- [Pojmovnik](docs/Pojmovnik.md) objašnjava zone, uočavanje, komande i kretanje.
- [Odluke o igri](docs/Architecture.md) i [istraživanje prekida napada](docs/CombatTiming.md) opisuju planove za buduće verzije. U poligonu Raziel posmatra Kaina i probnog saputnika. Borba i okupljanje družine tek su u planu.
- Kontrolne vrednosti za [Camera 01](docs/Camera01.sha256), [Sprint 01](docs/Sprint01.sha256), [Sight 07](docs/Sight07.sha256), [Architecture 03](docs/Architecture03.sha256) i [prvobitni Sight 06](docs/Sight06.sha256) računaju se od korena repozitorijuma.

## Povratak na Sight 06

Za pregled ili poređenje preuzmi označenu verziju u nov direktorijum. Postojeća radna kopija ostaje na svojoj grani.

```sh
git clone --branch sight-06 --single-branch https://github.com/nikolicmiodragmisa-maker/Bliss-Godot.git Bliss-Sight-06
git -C Bliss-Sight-06 rev-parse HEAD
```

Očekivani commit je `2c411d3f564eb5d517eea745a2b90b0462c032e2`. Pre otvaranja projekta proveri fajlove prema spisku `docs/Sight06.sha256` iz tog klona. Oznaka vraća i tadašnju dokumentaciju. Za dalji rad koristi aktuelni dnevnik i [postupak čuvanja verzija](AGENTS.md#čuvanje-verzija) sa grane `main`.

Repozitorijum uključuje modele, teksture i uvozna podešavanja. Godot sam pravi lokalni keš. Izvezeni paketi i dokazi merenja ostaju u zasebnoj lokalnoj arhivi.
