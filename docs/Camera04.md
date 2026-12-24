# Camera 04 · prevlačenje bez najava na tlu

[Komande](../README.md#prvi-prolaz) · [79 kontrolnih vrednosti](Camera04.sha256) · [Camera 03](Camera03.md)

Godot 4.8, [navigation.tscn](../game/navigation.tscn), grana `experiment/camera-04`, osnova `f83195e5`, implementacija `8d0a9e17`.

## Šta se vidi na snimku

Na 51,3 s snimka Camera 03 brojači F3 prelaze sa 94 pritiska, 94 otpuštanja i 27 spajanja na 123, 123 i 38. To daje 29 događaja svake vrste tastera i 11 spajanja. Deo pritisaka može biti nameran. Snimak ne pokazuje fizički položaj tastera.

- Oko 16,07 s i 17,07 s kartica izloženosti pojavljuje se za vreme istog prevlačenja. Prethodni prikaz je proveravao šta se nalazi pod početnom tačkom dok se teren pomerao. Dovoljno je da konus dođe pod taj piksel.
- Oko 18,40 s igra proverava otpuštanje sa brojačima 101/101. Oko 18,43 s dobija novi pritisak, zatim otpuštanje 102. Na 18,60 s zahvat je završen. Na 18,70 s kreće pritisak 103. Razmak nadmašuje probnih 100 ms. U intervalu 21,10–27,00 s vidi se i neprekinuto prevlačenje. Granica merenja je jedan kadar na 30 slika u sekundi.

## Pravilo

[Prikaz](../game/exposure.gd) odmah uklanja najavu odredišta i karticu „Izložen/Skriven“ na početku povlačenja. Provera ispod pokazivača miruje i dok traje provera otpuštanja. Sam povratak pokazivača ne aktivira karticu. Tek pomeraj veći od jednog piksela od vraćenog položaja ponovo pokreće najavu. Krugovi selekcije i stvarno osmatranje rade sve vreme.

[Kontrole](../game/screen.gd) dobijaju pritisak srednjeg tastera na igralištu posle interfejsa, a nastavak prevlačenja obrađuju pre interfejsa. Na Windowsu se pri prijavljenom otpuštanju i tokom zahvata proverava i [stanje tastera prozora u Godotu 4.8](https://github.com/godotengine/godot/blob/4.8-stable/platform/windows/display_server_windows.cpp#L1032-L1049). Ako prozor i dalje prijavljuje pritisnut taster, pokreti prolaze odmah. Ako i prozor prijavi otpuštanje, ostaje rok iz prethodne probe za brzo ponovno pritiskanje bez ivice. [GetKeyState](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getkeystate) prati poruke aplikacije. To ograničava zaključke o samom mišu.

**G** drži isti zahvat nezavisno od srednjeg tastera. **Alt + G** okreće i naginje. G se pušta bez čekanja. F2 → Kamera · miš sadrži prekidač. Gubitak fokusa, meni i Home i dalje prekidaju zahvat. **F3** u samostalnoj igri sa fokusom na Windowsu prikazuje i stanje prozora i stanje koje čuva Godot Input. Brojači pritisaka i otpuštanja i dalje se odnose na srednji taster.

## Provere i obnova

[Proba](../tests/drag_hold.gd) je prošla 518 provera bez prozora i po 524 na 1280 × 720, 1600 × 900, 1024 × 768 i 1920 × 1061 u prozoru. Koristi kontrolisane događaje i simulirano stanje prozora. Posebno proverava svaki pomeraj kroz 29 otpuštanja uz prozor koji i dalje prijavljuje pritisak i zaseban niz uz držanje G. Na istom mestu u konusu Camera 03 je tokom vučenja dala dva odredišta i dve procene izloženosti, Camera 04 nijednu. Slike su u `hold-60/before.png`, `during.png` i `after.png`. [Panel](../tests/tuning_panel.gd) sa 121 kontrolom u 18 grupa prošao je po 301 proveru na dve rezolucije.

Ponoviti [postupak izvoza i provere](Camera03.md#provere) sa trenutnom granom i novim izlaznim direktorijumom. U `../Arhiva Codex/Camera-04_2026-12-24/final/` nalaze se `Isprobaj Camera 04.cmd`, `build-b/Sight.pck` od 10.386.684 bajta i zapisi. SHA-256 paketa je `1cc08b2dd3b9182a4879cc8abc88a80f142c39e67cbe6ab09d58f6447d4c5947`. Proveri `SHA256SUMS.txt`, izdvoj `Bliss-Camera-04.zip` u nov direktorijum i uporedi fajlove sa `manifest.json`. Potreban je posebno instaliran Godot 4.8 stable `6b1d9928d` Win64 ili putanja do njega u `BLISS_GODOT`.

Preostaje provera fizičkog miša uz F3. Uporediti isto kretanje preko konusa sa srednjim tasterom i sa G. Ako oba izvora dovoljno dugo prijavljuju otpuštanje, kamera će prekinuti zahvat srednjeg tastera. Za taj slučaj ostaje nezavisno držanje G.
