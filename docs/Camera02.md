# Camera 02 · slobodan pogled i krugovi na tlu

[Prvi prolaz i komande](../README.md#prvi-prolaz) · [79 ulaznih fajlova](Camera02.sha256) · [stanje](../ProjectState.md)

Godot 4.8, [navigation.tscn](../game/navigation.tscn), grana `experiment/camera-02`. Osnova `f9500cce` iz Navigation 01, implementacija `1b256cfa`. Početni kadar, zid i pravac grupe vraćeni su na raspored iz Navigation 00. Ugao zida je 0° prema osi Z. Kamera počinje sa rotacijom 0°, nagibom 56° i zumom 100%. Promena prozora, zum i panel ne postavljaju automatski ugao. Prilaz i obilazak ostaju aktivni.

## Kamera

- Ranije je [kamera](../game/camera.gd) zavisila od maske srednjeg tastera na pojedinačnim neobrađenim pokretima. Pri prelasku preko interfejsa pokret je mogao da izostane. Sada pritisak počinje na igralištu posle obrade interfejsa. [Kontrole](../game/screen.gd) prate pokrete i otpuštanje pre interfejsa dok traje prevlačenje. Pomeranje uz ivice tada miruje. Gubitak fokusa, promena veličine prozora i otvaranje menija prekidaju zahvat.
- U samostalnoj igri podrazumevano se privremeno skriva pokazivač i koristi relativno pomeranje. Po otpuštanju se vraća na polazište. Kada isključiš **Prevlačenje bez ivice**, pomeranje prati vidljivi pokazivač i uključuje poslednju razliku položaja na otpuštanju. Početna brzina prevlačenja je 100%, pa tačka na tlu prati pokret miša dok se ne dostigne ograničenje mape.
- Alt drži pre srednjeg tastera. Smer levo/desno okreće pogled kroz 360°, a gore/dole menja nagib između 15° i 89°. Početna osetljivost je 0,32° po pikselu. Kamera se okreće oko centra vidljivog igrališta na ravni tla. Pri malom nagibu i velikom odzumiranju može da se povuče duž ose pogleda radi vidljivosti donjeg ruba.
- Strelice pomeraju pogled, Q/E okreću, Page Up/Down menjaju nagib. Točkić zumira oko pokazivača, + i − oko centra. **Home** vraća početne uglove, zum i polazni odnos kadra prema Kainu na njegovom trenutnom položaju. U [F2](../game/tuning_panel.gd) su izdvojene grupe za pogled, miš i tastaturu. Vraćanje pogleda ima sopstveno dugme.

## Otisci

[Krugovi](../game/footprint.gd) koriste isti [materijal za prikaz](../game/footprint.gdshader) na vodoravnoj ravni oko stopala i na [odredištu](../game/exposure.gd). Sredina oboda prati fizički poluprečnik kapsule. Samo je debljina linije određena u pikselima. Slova K i S ostaju uspravna radi čitljivosti i mogu se isključiti. Odredišta su blago ispunjena. Zadržana je solo najava kod korigovanog ili nedostupnog mesta i najava po članu za grupu.

U glavnoj sceni poluprečnik je 0,40 m za Kaina i 0,55 m za uvećanog saputnika. To je probni izbor i utiče na prolaz i prilaz zidu. F2 → **Krugovi na tlu** omogućava podešavanje oba poluprečnika od 0,20 do 0,65 m, debljine i ispune. Visina za vid podešava se odvojeno. Rezerva od 1,5 cm pri korekciji cilja ne uvećava nacrtani krug.

## Provere i granice

[Proba kamere](../tests/free_camera.gd) prošla je 156 provera bez prozora i po 425 na 1280 × 720, 1024 × 768 i 1680 × 720 pri 60, kao i na 1600 × 900 pri 120. Obuhvata brzo otpuštanje, promene maske dugmeta, relativne pokrete, prelazak preko panela, gubitak fokusa, tastaturu, kombinacije nagiba i rotacije, zadržavanje centra i vraćanje ugla. Na svakoj rezoluciji radila je provera 96 uzoraka sa snimaka. Za oba odredišta pri tri kombinacije nagiba i zuma tražena je očekivana boja do dva piksela od 16 projektovanih tačaka oboda. Prva proba koristila je zaokruženi položaj centra iz scene. Konačna proba uzima stvarnu tačku ispod centra pre povlačenja.

[Panel](../tests/tuning_panel.gd) je prošao po 295 provera na dve rezolucije sa 118 kontrola u 18 grupa. [Prilazak zidu](../tests/diagonal.gd) je prošao po 820 provera u dva grafička prolaza. [Provera deonica](../tests/route_sweep.gd) na jednom zidu prošla je za 4.104 putanje. Prošle su i provere kamere uz ivice, menija, selekcije, sprinta, geometrije, litice i vidljivosti. Tri para zapisa simulacije i senzora na otvorenom pri 60 poklapaju se sa Navigation 01.

Testovi šalju događaje u Godotov prozor i simuliraju relativni tok bez preuzimanja stvarnog pokazivača. Preostaje ručno proveriti zahvat u punom ekranu i prozoru, posebno brze pokrete i vraćanje pokazivača posle otpuštanja. Granice međusobnog prolaska likova i višeslojnih terena ostaju kao u [Navigation 01](Navigation01.md).

## Ponavljanje i obnova

Iz [odvojene kopije](Architecture03.md#ponovljiva-provera) izvesti paket profilom Solo. Iz korena repozitorijuma koristiti apsolutne putanje do programa, paketa i novog direktorijuma za snimke.

```powershell
$probe = (Resolve-Path 'tests/free_camera.gd').Path
& $godot --headless --main-pack $pack --script $probe --fixed-fps 60
& $godot --windowed --disable-vsync --resolution 1280x720 --main-pack $pack --script $probe --fixed-fps 60 -- $out
```

Lokalni direktorijum `../Arhiva Codex/Camera-02_2026-12-24/final/` sadrži `Isprobaj Camera 02.cmd`, `build-b/Sight.pck` od 10.382.172 bajta, snimke u `free-60`, `free-120`, `free-43` i `free-wide` i prateće zapise. SHA-256 paketa je `2c3be9149314f24d6101498bf319c5e55e49103b1ab16f6e8251514db8643020`. Proveri `SHA256SUMS.txt`, raspakuj `Bliss-Camera-02.zip` u nov direktorijum i proveri sadržaj prema `manifest.json`. Pokretač koristi lokalni Godot 4.8 stable `6b1d9928d` Win64 ili putanju iz `BLISS_GODOT`. Program se pribavlja zasebno.
