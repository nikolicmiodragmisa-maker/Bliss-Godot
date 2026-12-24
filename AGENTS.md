# Rad na projektu Bliss

Ovo je glavni repozitorijum projekta. Glavna grana je `main`. U Godotu 4.8 otvara se [game/project.godot](game/project.godot). Ako postoji raniji direktorijum `Development`, služi kao lokalna arhiva.

- Razgovaraj na srpskom, latinicom. Posle promene sesije, konteksta, modela ili agenta prvo pročitaj [stanje projekta](ProjectState.md). Razlikuj provereno ponašanje od [planova](docs/Architecture.md). Predlog i primopredaja ne odobravaju razvoj.
- Proveri granu, početni commit i lokalne izmene pre rada. Sačuvaj tuđe izmene. Jedan koordinator vodi obim rada, integraciju, beleške i završni izveštaj. Najviše dva pomoćna agenta mogu paralelno da pregledaju zadate delove bez izmene fajlova i daljeg delegiranja. Svaka promena ima jednog autora.
- Za svaku odobrenu promenu zadrži prethodnu proverenu verziju za poređenje. Pravila igre i prihvatanje verzije potvrđuje dizajner. Čuvaj repozitorijum privatnim. Izostavi akreditive, lična podešavanja, keš, snimke, radne arhive i stare eksperimente.
- Za nove ili izmenjene mehanike izloži sve smislene podesive vrednosti i prekidače u odgovarajućoj grupi panela Parametri. Proveri promenu uživo i povratak početnih vrednosti.
- Kada je poznata popunjenost konteksta, do 60% radi redovno, od 60 do 80% češće beleži nalaze, od 80 do 90% završi tekuću malu proveru i pripremi primopredaju, a preko 90% sačuvaj tačno stanje pre prelaska. Inače beleži značajne etape.
- U stanju projekta navedi cilj, pretpostavku, verziju scene, granu i commit implementacije, merenja, potvrđene i odbačene pretpostavke, preostala pitanja, putanje do izvora i dokaza, sledeći korak i preostale provere. Koristi relativne putanje i izbegavaj ponavljanje završenih istraživanja.
- Za novu igrivu verziju napravi poseban spisak kontrolnih vrednosti. Zabeleži zavisnosti i proveri zasebnu arhivu paketa i podataka za obnovu. Sačuvaj prethodne arhive. Provera fajlova i provera ponašanja igre su odvojeni rezultati.

## Čuvanje verzija

1. Na početku proveri stanje radne kopije i poslednju prihvaćenu oznaku. Za eksperiment koristi zasebnu granu od poznatog commita. Odluku o prihvatanju izmene igre za `main` donosi dizajner.
2. Na kraju proverene etape ažuriraj [ProjectState.md](ProjectState.md). Pregledaj spisak fajlova, razlike i nove resurse. U commit uključi samo odobreni sadržaj te etape. Zabeleži i preostale provere.
3. Proveri da `origin` za preuzimanje i slanje vodi na `nikolicmiodragmisa-maker/Bliss-Godot` na GitHubu i da je vidljivost privatna. Pošalji samo proverenu granu. Ako odredište, pristup ili istorija nisu potvrđeni, sačuvaj lokalni commit i prijavi šta još nije poslato. Ne prepisuj udaljenu istoriju.
4. Za prihvaćenu igrivu verziju napravi Git oznaku sa opisom na tačnom commitu igre, na primer `sight-06`. Pošalji tu oznaku zajedno sa granom ako su obe spremne. Sačuvaj postojeće oznake. Izmene dokumentacije same po sebi ne menjaju verziju igre.
5. Proveri da udaljena grana pokazuje na isti commit i da se oznaka razrešava na prihvaćeni commit igre. Za igrivu verziju proveri obnovu iz svežeg klona i kontrolne vrednosti. Prijavi šta je provereno na GitHubu i šta je ostalo samo lokalno.
