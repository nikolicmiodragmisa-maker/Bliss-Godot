# Bliss · Sight 07

Solo prototip za **Godot 4.8**. Na grani `experiment/sight-07` igrač upravlja Kainom i može da se skloni iza jednog visokog zida. Raziel osmatra prostor i prati vidljivu metu. [Sight 07](docs/Sight07.md) je spreman za probu. O prihvatanju za `main` odlučuje dizajner.

Prihvaćena osnova je [architecture-03](https://github.com/nikolicmiodragmisa-maker/Bliss-Godot/tree/architecture-03) na commitu `824d0493`. [Provera vida](docs/Architecture03.md) obuhvata vidljiv, skriven i uklonjen prikaz konusa. Oznaka [sight-06](https://github.com/nikolicmiodragmisa-maker/Bliss-Godot/tree/sight-06) čuva prethodnu verziju na commitu `2c411d3f`. Pre nastavka pročitaj [stanje projekta](ProjectState.md).

## Otvaranje

1. Kloniraj repozitorijum i u Godot Project Manageru izaberi **Import**.
2. Otvori [game/project.godot](game/project.godot) i sačekaj da Godot uveze modele i teksture.
3. Pritisni **F5** za glavnu scenu [wall.tscn](game/wall.tscn). Kain je već izabran. Za poređenje otvori [watch.tscn](game/watch.tscn) i pritisni **F6**.

## Prvi prolaz

1. Desnim klikom pošalji Kaina na tamno tlo između dva šrafirana dela, nekoliko polja levo od zida.
2. Pomeri ga nagore u šrafure. Čim se pojavi **?**, vrati ga u zaklon. Oznaka nestaje, a narandžasta zona počinje da se povlači.
3. Probaj isto s donje strane, ovaj put sačekaj crveni **!**. Čučanj na otvorenom posle potvrde ne prekida praćenje. Potpun zaklon prekida ga odmah.

Zid fizički zaustavlja Kaina. Još nema automatskog obilaženja. Ako mu put preseče zid, zadaj novu tačku pored zida ili pritisni **S**.

| Radnja | Kontrola |
| --- | --- |
| Izbor lika | Levi klik ili okvir levim tasterom |
| Kretanje i dodavanje tačke | Desni klik i Shift + desni klik |
| Zaustavljanje i pražnjenje reda | S |
| Promena stava | Space |
| Prikaz konusa | V |
| Pomeranje, zumiranje i vraćanje kamere | Srednji taster, točkić i Home |

## Dokumentacija

- [Stanje projekta](ProjectState.md) beleži granice ove verzije, rezultate provera i predlog sledećeg koraka.
- [Pregled arhitekture](docs/Architecture02.md) pokazuje koji delovi podržavaju nove likove i šta treba proveriti pre prvog zida.
- [Pojmovnik](docs/Pojmovnik.md) objašnjava zone, uočavanje, komande i kretanje.
- [Odluke o igri](docs/Architecture.md) i [istraživanje prekida napada](docs/CombatTiming.md) opisuju planove za buduće verzije. Borba i družina još nisu deo ove scene.
- Kontrolne vrednosti za [Sight 07](docs/Sight07.sha256), [Architecture 03](docs/Architecture03.sha256) i [prvobitni Sight 06](docs/Sight06.sha256) računaju se od korena repozitorijuma.

## Povratak na Sight 06

Za pregled ili poređenje preuzmi označenu verziju u nov direktorijum. Postojeća radna kopija ostaje na svojoj grani.

```sh
git clone --branch sight-06 --single-branch https://github.com/nikolicmiodragmisa-maker/Bliss-Godot.git Bliss-Sight-06
git -C Bliss-Sight-06 rev-parse HEAD
```

Očekivani commit je `2c411d3f564eb5d517eea745a2b90b0462c032e2`. Pre otvaranja projekta proveri fajlove prema spisku `docs/Sight06.sha256` iz tog klona. Oznaka vraća i tadašnju dokumentaciju. Za dalji rad koristi aktuelni dnevnik i [postupak čuvanja verzija](AGENTS.md#čuvanje-verzija) sa grane `main`.

Repozitorijum uključuje modele, teksture i uvozna podešavanja. Godot sam pravi lokalni keš. Izvezeni paketi i dokazi merenja ostaju u zasebnoj lokalnoj arhivi.
