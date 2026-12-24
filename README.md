# Bliss · Sight 08

Solo prototip za **Godot 4.8**. Grana `experiment/sight-08` nastavlja [Camera 01](docs/Camera01.md). [Sight 08](docs/Sight08.md) proverava koje delove tela posmatrač vidi preko zida ili ivice litice. Panel **Parametri** menja ponašanje igre uživo.

Pre nastavka pročitaj [stanje projekta](ProjectState.md). Grana `main` ostaje na Architecture 03.

## Otvaranje

1. Posle kloniranja izaberi granu `experiment/sight-08` i u Godot Project Manageru izaberi **Import**.
2. Otvori [game/project.godot](game/project.godot) i sačekaj da Godot uveze modele i teksture.
3. Pritisni **F5** za glavnu scenu [wall.tscn](game/wall.tscn). Kain je već izabran. Za poređenje otvori [watch.tscn](game/watch.tscn) i pritisni **F6**.

## Prvi prolaz

1. Pre prvog pomeranja Kaina otvori **F2 → Jedinice · Raziel** i stavi **Ritam osmatranja** na nulu dok je Raziel okrenut prema zidu. Ako se već okrenuo, sačekaj da opet gleda prema zidu. U **Visina i pogled** uključi **Prikaži zrake do tela**.
2. U **Visoki zid** postavi visinu na **1,60 m**. Pošalji Kaina na tlo otprilike jedno polje levo od sredine zida. Zelena linija do glave označava da je vidljiva. Crvene linije označavaju zaklonjene delove. Pri promeni stava tasterom **Space** prati trenutak u kojem glava zađe za zid. Probaj 0,05 m pa 2,80 m.
3. Za liticu skloni zid na 0 m. U **Visina i pogled** pomeri **Ivica litice X** na 12 m pa **Visina litice** na 4 m. Drži Kaina uspravno. Pošalji ga do ivice i zatim nekoliko polja ulevo. Probaj i suprotnu stranu, sa rubom na 13 m i uključenim **Izdigni desnu stranu**. Za prelazak preko ivice spusti liticu na 0 m.

### Ostale kontrole

U samostalnoj igri pomeri pokazivač do ivice ekrana i zadrži ga tu. U uglovima kamera ide dijagonalno. **Home** vraća pogled prema Kainu. **F11** prebacuje igru u prozor ili na ceo ekran, **F10** uključuje i isključuje ograničenje kursora. **Esc** zatvara otvoreni panel, a kada je panel zatvoren oslobađa kursor. Dok podešavaš parametre, pomeranje uz ivice miruje.

Otvori **F2 → Ekran i ivice** za podešavanje brzine i odziva. U ovoj probi i dalje se hoda po ravnom delu pojedinog nivoa. Pomeranjem klizača za liticu možeš promeniti visinu podloge pod jedinicom. Nema automatskog penjanja, skoka ni obilaženja prepreke.

Klikni desnim tasterom na tlo, pa brzo dvaput na drugo mesto. Dva prstena potvrđuju sprint. Pritisni **F2** ili otvori **Parametri** u gornjem desnom uglu. U grupi **Kretanje** promeni sprint sa 150% na 140% i uporedi brzine. Otvori **Percepciju** i pomeri klizač za ugao vida dok Raziel osmatra. Klik na vrednost pored klizača vraća samo taj parametar. Zatvaranje panela čuva izmene do izlaska iz igre.

### Proba zaklona

1. Desnim klikom pošalji Kaina na tamno tlo između dva šrafirana dela, nekoliko polja levo od zida.
2. Na početnim vrednostima pomeri ga nagore u šrafure. Čim se pojavi **?**, vrati ga u zaklon. Oznaka nestaje, a narandžasta zona počinje da se povlači.
3. Probaj isto s donje strane, ovaj put sačekaj crveni **!**. Čučanj na otvorenom posle potvrde ne prekida praćenje. Potpun zaklon prekida ga odmah.

Zid fizički zaustavlja Kaina. Još nema automatskog obilaženja. Ako mu put preseče zid, zadaj novu tačku pored zida ili pritisni **S**.

| Radnja | Kontrola |
| --- | --- |
| Izbor lika | Levi klik ili okvir levim tasterom |
| Kretanje i dodavanje tačke | Desni klik i Shift + desni klik |
| Sprint i dodavanje sprint deonice | Desni dvoklik i Shift + desni dvoklik |
| Panel sa parametrima | F2 ili dugme Parametri, Esc za zatvaranje |
| Zaustavljanje i pražnjenje reda | S |
| Promena stava | Space |
| Prikaz konusa | V |
| Pomeranje, zumiranje i vraćanje kamere | Ivice ili srednji taster, točkić i Home |
| Ceo ekran ili prozor | F11 |
| Zadržavanje kursora u igri | F10 |

## Dokumentacija

- [Visina, pogled i rezultati](docs/Sight08.md) i [kontrolne vrednosti za Sight 08](docs/Sight08.sha256).

- [Stanje projekta](ProjectState.md) beleži granice ove verzije, rezultate provera i predlog sledećeg koraka.
- [Pregled arhitekture](docs/Architecture02.md) pokazuje koji delovi podržavaju nove likove i šta treba proveriti pre prvog zida.
- [Pojmovnik](docs/Pojmovnik.md) objašnjava zone, uočavanje, komande i kretanje.
- [Odluke o igri](docs/Architecture.md) i [istraživanje prekida napada](docs/CombatTiming.md) opisuju planove za buduće verzije. Borba i družina još nisu deo ove scene.
- Kontrolne vrednosti za [Camera 01](docs/Camera01.sha256), [Sprint 01](docs/Sprint01.sha256), [Sight 07](docs/Sight07.sha256), [Architecture 03](docs/Architecture03.sha256) i [prvobitni Sight 06](docs/Sight06.sha256) računaju se od korena repozitorijuma.

## Povratak na Sight 06

Za pregled ili poređenje preuzmi označenu verziju u nov direktorijum. Postojeća radna kopija ostaje na svojoj grani.

```sh
git clone --branch sight-06 --single-branch https://github.com/nikolicmiodragmisa-maker/Bliss-Godot.git Bliss-Sight-06
git -C Bliss-Sight-06 rev-parse HEAD
```

Očekivani commit je `2c411d3f564eb5d517eea745a2b90b0462c032e2`. Pre otvaranja projekta proveri fajlove prema spisku `docs/Sight06.sha256` iz tog klona. Oznaka vraća i tadašnju dokumentaciju. Za dalji rad koristi aktuelni dnevnik i [postupak čuvanja verzija](AGENTS.md#čuvanje-verzija) sa grane `main`.

Repozitorijum uključuje modele, teksture i uvozna podešavanja. Godot sam pravi lokalni keš. Izvezeni paketi i dokazi merenja ostaju u zasebnoj lokalnoj arhivi.
