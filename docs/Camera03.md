# Camera 03 · srednji taster i najava na tlu

[Komande](../README.md#prvi-prolaz) · [79 ulaznih fajlova](Camera03.sha256) · [prethodna proba](Camera02.md)

Godot 4.8, [navigation.tscn](../game/navigation.tscn), `experiment/camera-03`, osnova `256af9cd`, implementacija `f6bb189a`. Cilj je da igrač može da drži srednji taster preko lika, menja smer i zastane bez gubitka zahvata i najave.

## Nalaz i postupak

Oko 49–51 s u prijavljenom snimku nestaju i vraćaju se K i S. Likovi i krugovi pod nogama ostaju. U Camera 02 je [prikaz](../game/exposure.gd) prekidao izračunavanje ciljeva pri svakom zahvatu kamere. Proba istog početnog pokreta preko Kaina na tom paketu daje nula oznaka. Pregled [selekcije](../game/field.gd) i proba preko oba lika nisu pokazali da model preuzima srednji taster. Snimak ne sadrži tok događaja, pa ostaje otvoreno zašto je zahvat povremeno prestajao.

[Screen](../game/screen.gd) sada obrađuje i početak i kraj prevlačenja. Interfejs dobija prvu priliku za pritisak. Posle početka na igralištu Screen obrađuje pokrete i otpuštanje pre interfejsa. Početak prekida nedovršen okvir selekcije ili klik na portret. Izbor likova ostaje. Tokom zahvata bez ivice najava na tlu prati početni piksel dok se svet pomera ispod njega. Provere terena, vidljivosti i rasporeda grupe i dalje važe.

- U režimu bez ivice prvi signal otpuštanja odmah zaustavlja kameru. Ako se pritisak vrati pre isteka roka uz isti Alt režim, kamera primenjuje pokret iz tog intervala jednom i zadržava zahvat. Pojedinačan pokret bez maske tastera ne prekida prevlačenje. Samostalna igra dodatno proverava stanje tastera u Godotu svakog kadra dok traje zahvat.
- Po isteku roka pokret posle otpuštanja pripada pokazivaču. Druga komanda ili promena Alt režima pri novom pritisku odmah vraća pokazivač za taj klik. Gubitak fokusa, otkazivanje, meni i Home odmah prekidaju zahvat. Vidljivi pokazivač bez zahvata radi bez čekanja.
- **F2 → Kamera · miš → Spoji kratke prekide** ima raspon 0–250 ms. Početnih 100 ms je probni izbor. Duži rok može da spoji dva namerna brza pritiska i odloži pojavu kursora. Nula isključuje spajanje.
- **F3** prikazuje stanje i broj pokreta u tekućem ili poslednjem zahvatu. Pritisci, otpuštanja i spojeni prekidi sabiraju se od učitavanja scene. Prikaz je u početku isključen. Nema beleženja u fajl.

## Poređenje s Godotom

Podela početka i nastavka prati [redosled obrade ulaza](https://docs.godotengine.org/en/stable/tutorials/inputs/inputevent.html). [Input](https://docs.godotengine.org/en/stable/classes/class_input.html) daje stanje tastera nezavisno od preuzimanja događaja u interfejsu. [Godotov 3D editor](https://github.com/godotengine/godot/blob/master/editor/scene/3d/node_3d_editor_viewport.cpp#L380-L443) takođe pamti početnu tačku i vraća kursor po završetku. Za projekciju na podlogu koristi se [relative](https://docs.godotengine.org/en/stable/classes/class_inputeventmousemotion.html) u koordinatama prikaza. Ista mera ulazi u [proračun kamere](../game/camera.gd).

U [prijavi za Windows i Godot 4.8](https://github.com/godotengine/godot/issues/126574) autor je imao bolje rezultate kada je isključio grupnu obradu sirovih događaja. [Projekat](../game/project.godot) je već u Camera 02 imao `disable_raw_event_bulk_processing=true`. Uzrok na ovom računaru ostaje za proveru.

## Provere

[Proba držanja](../tests/drag_hold.gd) prošla je 411 provera bez prozora i po 414 u četiri prozora. Stvarne dimenzije su 1280 × 720, 1600 × 900, 1024 × 768 i 1920 × 1061. Svaki prolaz obuhvata 120 koraka sa promenama maske, 12 brzih parova otpuštanja i pritiska, kontrolu svakog pomeraja, oznake K/S, preklapanje tastera, prekid fokusom, promenu režima sa Alt, prvi nalog po otpuštanju i probu kroz `Input.parse_input_event`. Grafički prolazi uključuju i brzi klik na portret. Posebna lokalna proba `timed_hold.gd` na istom paketu razdvaja parove za 12–79 ms, odnosno 6–44 kadra po prekidu. Prošlo je 1.046 provera. Sve probe koriste simulirane događaje, uz simuliran zahvat sistemskog pokazivača.

[Slobodan pogled](../tests/free_camera.gd) prošao je 156 provera bez prozora i po 425 u četiri prozora. [Panel](../tests/tuning_panel.gd) ima 120 kontrola u 18 grupa, po 299 provera na dve rezolucije. Prošli su i prilaz zidu dva puta po 820 provera, 4.104 putanje, meni, selekcija, sprint, ivice ekrana i vidljivost. Za otvoreno polje sva tri para zapisa simulacije i senzora odgovaraju Camera 02.

Za ponavljanje iz [odvojene kopije](Architecture03.md#ponovljiva-provera) izvezi paket profilom Solo. Koristi apsolutne putanje za Godot, paket i novi direktorijum za snimke.

```powershell
$probe = (Resolve-Path 'tests/drag_hold.gd').Path
& $godot --headless --main-pack $pack --script $probe --fixed-fps 60
& $godot --windowed --disable-vsync --resolution 1280x720 --main-pack $pack --script $probe --fixed-fps 60 -- $out
```

Ručno proveri F3 na pravom mišu u punom ekranu i prozoru. Ako usred držanja raste broj otpuštanja, proveri i koliko ih je spojeno. Ako broj ostaje isti, a pomeraš miš, proveri raste li broj pokreta i da li je centar kamere stigao do granice mape.

## Obnova

U `../Arhiva Codex/Camera-03_2026-12-24/final/` su `Isprobaj Camera 03.cmd`, `build-b/Sight.pck` od 10.385.436 bajtova, `hold-60/held.png`, `timed-hold-console.log` i ostali zapisi. SHA-256 paketa je `40245aa841baed1bd5cf331a71cf77ae7509c4373ea90e92db047943e0bba3d3`. Proveri `SHA256SUMS.txt`, raspakuj `Bliss-Camera-03.zip` u novi direktorijum i proveri sadržaj prema `manifest.json`. Pokretač koristi posebno instalirani Godot 4.8 stable `6b1d9928d` Win64 ili putanju iz `BLISS_GODOT`.
