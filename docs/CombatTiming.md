# Kada novi nalog prekida napad

**Architecture 01 · 23. decembar 2026.** [Odluke o igri](Architecture.md). Dizajner želi da komande za prekid imaju osećaj Warcrafta III. Ovaj pregled razdvaja Blizzardova uputstva, tuđa merenja na 1.29.2 i predloge za proveru u Blissu. Igra i editor nisu pokretani. Vremena iz primera pripadaju referentnim jedinicama.

## Zamah, pogodak i sledeći napad

Nalog za napad na metu može sadržati više zamaha. Napad na tlo uz kretanje privremeno skreće jedinicu u borbu. Obično kretanje ima drugi cilj i ne podrazumeva traženje borbe. [Blizzard, komande jedinica](https://classic.battle.net/war3/basics/unitcommands.shtml)

| Radnja igrača | Posledica u referentnim primerima |
|---|---|
| Pre pogotka zada drugi cilj ili kretanje koje preuzme kontrolu | Prvi zamah može da se prekine bez štete. |
| Ponovo naredi napad na istu metu tokom zamaha | U izmerenoj probi zamah se nastavlja. Brzo ponavljanje iste komande ne sme stalno da vraća napadača na početak animacije. |
| Posle pogotka odmah zada kretanje | Preostali pokret ruke može da se skrati. Šteta ostaje, a vreme do narednog napada prati se odvojeno. |
| Posle naloga za napad doda kretanje uz Shift | Sledeća stavka čeka završetak naloga za napad. Za povlačenje baš posle prvog udarca potreban je direktan nalog u pravom trenutku. |

[Blizzard, red naloga](https://classic.battle.net/war3/basics/specialcommands.shtml) · [HIVE, prekid zamaha](https://www.hiveworkshop.com/threads/get-destructible-killer-attacker.297530/) · [Merenje promene mete u 1.29.2](https://github.com/saschb2b/open-work-work/pull/1604)

**Kontrola sa pešakom.** U [probi sa osam jedinica](https://github.com/saschb2b/open-work-work/issues/1589) trenutak udarca bio je 0,50 s, a redovni razmak početaka zamaha 1,35 s. Uz uklonjeno nasumično kašnjenje reakcije, skripta je zaustavljala napad na početku zamaha. Novi napad naređen na 0,35 s počeo je na 0,36 s. Nalozi dati od 0,50 do 1,15 s čekali su do 1,35 s. Pomeranje trenutka udarca na 0,30 s pomerilo je i granicu. Zato je za poređenje potreban i trenutak **ponovnog naloga**, uz trenutak prekida.

U [probi posle smrtonosnog udarca](https://saschb2b.github.io/open-work-work/docs/games/warcraft-3/attack-swing-rate/#after-the-last-hit) nalog se prirodno završio posle otprilike pola sekunde. Direktno kretanje zadato 0,15 s posle ubistva krenulo je odmah. Ova proba ne određuje tačan trenutak fizičkog Shift klika u Reforgedu.

## Sposobnosti

1. **Prilazak i okretanje.** Za ciljanu sposobnost izvan dometa lik prvo prilazi i okreće se. Sam prijem naloga ne dokazuje da je magija upotrebljena.
2. **Priprema.** Pre dejstva uspešan prekid standardne pripreme sprečava efekat i u izmerenim primerima čuva manu i dostupnost sposobnosti. Treba proveriti da li je igra primljeni nalog stvarno izvršila ili ga je zadržala za kasnije.
3. **Dejstvo.** Odvojiti aktiviranje, cenu, vreme do ponovne upotrebe i eventualni kasniji pogodak. Kod običnog bacanja projektil može već biti ispaljen i plaćen dok je meta još nepogođena. U jednom merenju u samom događaju dejstva još je očitano 270 mane, neposredno zatim 195 uz 8,5 s do ponovne upotrebe. Ne naplaćivati istu akciju ponovo pri pogotku.
4. **Završni pokret.** Posle oslobađanja obične magije skraćivanje animacije ne povlači već proizvedeno dejstvo. U jednom merenju dejstvo je počelo 0,47 s od početka izvođenja, a prirodan kraj bio je na 1,27 s.
5. **Održavanje.** Kod čarolije koja traži stalnu pažnju, prekid zaustavlja preostalo izvođenje. U posmatranim slučajevima prirodni kraj šalje događaje završetka i zatvaranja, a prekid samo zatvaranje. Trenutne sposobnosti mogu preskočiti pripremu.

[Merenja faza, troška i prekida u 1.29.2](https://saschb2b.github.io/open-work-work/docs/games/warcraft-3/spell-cast-phases/#measured-in-1292) · [Blizzard, vreme pripreme i trajanje](https://classic.battle.net/war3/basics/spellbasics.shtml)

### Kada kretanje čeka

- [Beleške za verziju 1.17](https://warcraft.wiki.gg/wiki/Warcraft_III/Patch_1.17) opisuju automatsko stavljanje naloga u red tokom obične magije. Za održavanje razlikuju celu selekciju i aktivnu podgrupu, uz izuzetke za Stop i Hide.
- [Blizzardov vodič za čarolije](https://classic.battle.net/war3/basics/spellbasics.shtml) opisuje kako izabrani čarobnjak može nastaviti održavanje dok ostatak grupe odlazi. Za nameran prekid izdaje se nalog njemu ili odgovarajućoj podgrupi. [Ispravka za Impale u 1.32.6](https://news.blizzard.com/en-gb/article/23445051/warcraft-iii-reforged-patch-notes-version-1-32-6) potvrđuje važnost te razlike.
- U skriptovanoj probi prekid tokom pripreme može uspeti. To ne određuje ponašanje ručnog desnog klika za svaki tip sposobnosti. Posebno uporediti običan klik, Stop, Shift i nalog celoj grupi.

## Predlog buduće provere

Koristiti jednu metu koja preživljava i drugu koja pada od prvog udarca. Za svaku radnju prvo snimiti neprekinutu kontrolu, zatim zadati nalog jedan korak simulacije pre dejstva, na granici i jedan korak posle. Za magije odvojiti običnu, trenutnu, projektil i održavanje. Proveriti posebno ponovni izbor iste mete, promenu mete, kretanje, Stop, Shift i nalog grupi.

Zabeležiti vreme unosa i prihvatanja naloga, početak radnje, izlazak projektila, stvarni pogodak, štetu, manu, sledeću dozvoljenu upotrebu, razlog prekida i prvu promenu položaja. Proveriti da prekinuta radnja ne proizvede naknadni udarac, da jedan pogodak ne naplati dve cene i da prekid završnog pokreta ne ubrza oružje. Porediti stvarni unos odvojeno od skriptovanog. Do te provere ne tvrditi identičan tajming.
