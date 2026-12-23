# Bliss · Sight 06

Privatna kopija solo prototipa za **Godot 4.8**. Igrač upravlja Kainom na otvorenom polju. Raziel osmatra prostor, okreće se u mestu i prati metu pogledom.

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
- [Pojmovnik](docs/Pojmovnik.md) objašnjava zone, uočavanje, komande i kretanje.
- [Odluke o igri](docs/Architecture.md) i [istraživanje prekida napada](docs/CombatTiming.md) opisuju planove za buduće verzije. Borba i družina još nisu deo ove scene.
- [Kontrolne vrednosti](docs/Sight06.sha256) pokrivaju izvorne fajlove igre u ovoj verziji. Putanje se računaju od korena repozitorijuma.

Kopija uključuje modele, teksture i uvozna podešavanja. Godot sam pravi lokalni keš. Čuvati repozitorijum privatnim.
