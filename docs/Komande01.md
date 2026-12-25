# Komande 01 · proba za dizajnera

Godot 4.8 stable Win64 `6b1d9928d`, grana `experiment/commands-01` od `58fafab3`, implementacija `c718b1d2aea02641fd754033098b1ed5af9694f5`. [Poligon 01](Poligon01.md) ostaje prihvaćena osnova. [Probaj komande](../README.md#probaj-komande) u [course.tscn](../game/course.tscn).

## Šta je u igri

- [Panel](../game/command_grid.gd) ima dvanaest polja. Prelazak mišem pokazuje naziv. Zelenim okvirom označeni su izbor odredišta, držanje položaja, čučanj i vidljivi konus dok su aktivni. Štit se pali kada svi izabrani drže položaj. Kod mešovitog stava ikona prati prvog izabranog, kao i ranija promena stava tasterom Space.
- [Nalozi](../game/field.gd) za D, S, C, Z i X obrađuju se istim redom kao klikovi. X zaustavlja izabrane i beleži držanje do narednog kretanja ili prekida. Još nema borbe ni automatskog gonjenja. Napad A, patrola F i magije QWER su rezervacije. Raspored je probni. [Osnovne RTS komande](https://classic.battle.net/war3/basics/unitcommands.shtml) poslužile su kao uzor za izbor radnji. Simboli se crtaju u Godotu.
- [Parametri](../game/tuning_panel.gd) imaju prikaz i veličinu polja u grupi Komande. Prikaz se prilagođava visini prozora i po potrebi se pomera iznad portreta. Panel se sklanja dok su otvoreni F1, F2 ili F3. U grupi Svetlo prekidač **Jednobojne prepreke** menja materijale zida, stuba, stene i litice bez izmene putanje ili kolizije. Za naredne objekte koristiti jednostavne probne oblike dok dizajner ne izabere izgled.
- [Prekidanje poziva u pomoć](Ideje.md#poziv-u-pomoć-koji-igrač-može-da-spreči--25-decembar-2026) je ideja za kasnije.

## Provera pogleda

[Probna putanja](../tests/moving_sight.gd) u [wall.tscn](../game/wall.tscn) koristi samo jedan zid i uspravnu metu na (5,4 m, 0 m, −0,87 m). Oči posmatrača se pomeraju po Z od −2,65 m do +2,05 m i nazad na X = 15,65 m u koracima od 5 cm, 60 puta u sekundi. Osmatranje i praćenje su isključeni. Ugao je 110°, puna zona 95%, širenje fronta 0,85 s. To su uslovi provere. Igrivi poligon zadržava dosadašnje vrednosti i posmatrača u mestu.

[Senka](../game/wall_shadow.gd) je ostajala vezana za početak putanje. U Poligonu 01 prvi pogrešan kontakt bio je u koraku 34. [Posmatrač](../game/sentry.gd) sada pri promeni položaja na tlu osvežava obe strane zida pre opažanja. Za međukadar računa posebnu projekciju iz prikazanog položaja. Opažanje i najava koriste fizičku poziciju.

| Događaj u 189 koraka, prvi je 0 | Poligon 01 | Komande 01 |
| --- | ---: | ---: |
| Prvi vidljiv deo tela | 34 | 52 |
| Front stigne do mete | 67 | 86 |
| Gubitak kontakta na povratku | 155 | 137 |
| Odstupanja od zraka u četiri prolaza | 174 | 0 |

Nezavisni zraci na sloju zida proveravaju glavu, noge i do 128 tačaka po obodu grudi. Za najavu se zasebno proverava sredina. U koraku 52 vidi se samo deo grudi, a centar se otvara u 63. Na povratku se centar ponovo zaklanja u 126. Nepomična kontrola ostala je skrivena. Trag kontakta, fronta, stanja i najave isti je sa vidljivim i skrivenim konusom i sa dijagnostičkim zracima.

- Bez prozora prošla su 72.303 zraka. Medijana i P95 po pozivu senzora su 54 i 76 µs u mestu, 65 i 88 µs u pokretu, 61 i 72 µs u pokretu sa skrivenim konusom. Merenje isključuje kontrolne zrake i iscrtavanje.
- Na 120 kadrova/s prošlo je 39.836 poređenja piksela u 24 kadra. Preskočen je pojas u kome se zraci na ±4,5 cm ne slažu. Obe granične ravni su dodatno proverene prema uglovima zida u 23 međukadra. Ovo ne meri tačan kadar promene oznaka ? i !.
- [Komande](../tests/commands.gd) su prošle 116 provera bez prozora i po 118 na 512 × 384, 800 × 600, 1280 × 720 i 1600 × 900. [Poligon](../tests/course.gd) je prošao 481 proveru bez prikaza i 490 u prozoru. Prošli su i meni, parametri, izbor putanje, prolaz, geometrija vida, visina zida, projekcija zaklona, kamera, prevlačenje i sprint. Ulaz je simuliran. Raspored i osećaj pri igranju čekaju ocenu dizajnera.

## Obnova

Lokalni direktorijum je `../Arhiva Codex/Komande-01_2026-12-25/final/`. Tu su `Isprobaj Komande 01.cmd`, `build/Sight.pck`, snimci u `commands-720/`, prvi trag u `baseline/`, novi u `moving/` i `moving-120/`. Proveriti `SHA256SUMS.txt`, raspakovati `Bliss-Komande-01.zip` u prazan direktorijum i proveriti `manifest.json`. U `source/` proveriti [88 ulaza](Komande01.sha256) pre uvoza. Lokalni Godot je spoljna zavisnost. Pokretač koristi `BLISS_GODOT` ili podrazumevani program 4.8 iz Downloads.

- Godot SHA-256 `8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c`.
- Paket od 10.426.876 bajtova ima SHA-256 `2d3a1f2faf76052dfeef18504c3d8d982b197f2235df4e4c19ac1e6177558332`. Ponovni izvoz može promeniti interne identifikatore.

Za ponavljanje iz korena izvora postaviti apsolutne putanje do programa u `BLISS_GODOT`, paketa u `$pack` i dva nova direktorijuma za rezultate. Za kontrolu Poligona 01 koristiti isti test sa starim paketom bez prozora. Očekuje se da kontrola prijavi odstupanja.

```powershell
$common = @('--audio-driver','Dummy','--main-pack',$pack,'--fixed-fps','120','--windowed','--disable-vsync','--resolution','1280x720')
& $env:BLISS_GODOT @common --script (Resolve-Path tests/commands.gd) -- $newCommands
& $env:BLISS_GODOT @common --script (Resolve-Path tests/moving_sight.gd) -- $newSight
```
