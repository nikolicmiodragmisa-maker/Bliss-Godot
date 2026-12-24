# Bliss · Architecture 03

Glavni privatni repozitorijum solo prototipa za **Godot 4.8**. Igrač upravlja Kainom na otvorenom polju. Raziel osmatra prostor, okreće se u mestu i prati metu pogledom.

Prihvaćena osnova je [architecture-03](https://github.com/nikolicmiodragmisa-maker/Bliss-Godot/tree/architecture-03) na commitu `824d0493`. [Provera vida](docs/Architecture03.md) obuhvata vidljiv, skriven i uklonjen prikaz konusa. Oznaka [sight-06](https://github.com/nikolicmiodragmisa-maker/Bliss-Godot/tree/sight-06) čuva prethodnu verziju na commitu `2c411d3f`. Pre nastavka pročitaj [stanje projekta](ProjectState.md).

## Otvaranje

1. Kloniraj repozitorijum i u Godot Project Manageru izaberi **Import**.
2. Otvori [game/project.godot](game/project.godot) i sačekaj da Godot uveze modele i teksture.
3. Pritisni **F5** za glavnu scenu [watch.tscn](game/watch.tscn). Kain je već izabran.

## Prvi prolaz

Desnim klikom pošalji Kaina u šrafirani deo konusa. Dok se vidi **?**, pritisni **Space** pre nego što narandžasti front stigne do njega. Raziel bi trebalo da izgubi trag. Ustani, sačekaj crveni **!** i opet čučni. Ovog puta praćenje traje dok Kain celim otiskom ne izađe iz konusa.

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
- Kontrolne vrednosti za [Architecture 03](docs/Architecture03.sha256) i [prvobitni Sight 06](docs/Sight06.sha256) računaju se od korena repozitorijuma.

## Povratak na Sight 06

Za pregled ili poređenje preuzmi označenu verziju u nov direktorijum. Postojeća radna kopija ostaje na svojoj grani.

```sh
git clone --branch sight-06 --single-branch https://github.com/nikolicmiodragmisa-maker/Bliss-Godot.git Bliss-Sight-06
git -C Bliss-Sight-06 rev-parse HEAD
```

Očekivani commit je `2c411d3f564eb5d517eea745a2b90b0462c032e2`. Pre otvaranja projekta proveri fajlove prema spisku `docs/Sight06.sha256` iz tog klona. Oznaka vraća i tadašnju dokumentaciju. Za dalji rad koristi aktuelni dnevnik i [postupak čuvanja verzija](AGENTS.md#čuvanje-verzija) sa grane `main`.

Repozitorijum uključuje modele, teksture i uvozna podešavanja. Godot sam pravi lokalni keš. Izvezeni paketi i dokazi merenja ostaju u zasebnoj lokalnoj arhivi.
