# Meni 01 · prečice i izlaz iz igre

Godot 4.8 stable `6b1d9928d` za Windows, [wall.tscn](../game/wall.tscn), `experiment/menu-01`, implementacija `6d7210ad323b977361207fea8e2ea4e9c86c7de7`. Osnova je [Sight 10](Sight10.md) na `d790eaab`. [Pokretanje i komande](../README.md#prvi-prolaz) i [kontrolne vrednosti svih 70 izvora](Menu01.sha256).

[Glavni meni](../game/game_menu.gd) koristi postojeći sloj [Parametara](../game/tuning_ui.gd). F1 i F2 se međusobno smenjuju. Samo desni panel menja širinu kadra. Home, F10 i F11 koriste istu kameru i svojstva kao odgovarajuća dugmad. Otvaranje menija prekida okvir selekcije, uparivanje klikova za sprint i prijem klikova na karticama. Ranije komande i osmatranje nastavljaju se. Klik van menija zatvara ga i ne zadaje novu naredbu. Izlaz iz menija traži potvrdu i ne čuva izmene parametara. Kontrolna scena `watch.tscn` ostaje bez korisničkog interfejsa glavne probe.

## Provera

- [Meni](../tests/game_menu.gd) je prošao po 49 provera na 640 × 360, 1280 × 720 i 1600 × 900. Provereni su položaj iznad kartica, F1, prelazi sa F2, odbacivanje komandi kroz meni, kamera, prečice i povratak u igru. Otkazivanje radi klikom, tasterom Esc i tasterom Enter na početnom izboru. Potvrda izlaska zatvorila je sva tri zasebna procesa sa kodom 0 pre isteka provere. Skriptovane probe proveravaju stanje F10 i F11 bez preuzimanja sistemskog kursora ili menjanja režima prozora radne površine.
- Prvi test selekcije bez prozora pao je na četiri mesta. U prikazu od 64 × 64 piksela dugme je prekrivalo tačke za pregled i sprint. Uklanjanje dugmeta u izolovanoj proveri otklonilo je sve četiri greške. Kao i za F2, prikaz dugmeta traži širinu od bar 300 piksela. Posle ispravke prolazi svih 36 provera bez prozora i po 48 sa iscrtavanjem.
- Po 46 provera kamere i lukova u čučnju i 231 provera panela na 1280 × 720 i 1600 × 900. Prošli su i sprint i geometrija. Šest zapisa simulacije i senzora na otvorenom i svih 20 putanja uz zid poklapaju se sa prethodnim rezultatima.

## Ponavljanje

Napravi [odvojeni izvoz](Architecture03.md#ponovljiva-provera). Iz korena repozitorijuma pokreni sledeće komande uz punu putanju do paketa u `$pack` i prazne fascikle u `$out`. Svaka proba koristi nov poddirektorijum.

```powershell
$probe = (Resolve-Path tests/game_menu.gd).Path
foreach ($res in '640x360','1280x720','1600x900') {
    $fps = if ($res -eq '1600x900') { 120 } else { 60 }
    & $env:BLISS_GODOT --windowed --disable-vsync --resolution $res --fixed-fps $fps --main-pack $pack --script $probe '--' "$out/$res" | Out-Host
    if ($LASTEXITCODE) { throw "Prekinuta provera $res" }
}
```

Lokalno u `../Arhiva Codex/Menu-01_2026-12-24/release/` nalaze se snimci u `menu/`, `menu-small/` i `menu-wide/`, zapisi proba, pokretač `Isprobaj Meni 01.cmd` i `build-b/Sight.pck` (10.353.052 bajta, SHA-256 `37a8f860fb3d1a67de771ac41054bbf7bdc0974949d638c0498b0764138404b0`). Za pokretanje je potreban Godot 4.8 u Downloads ili putanja u `BLISS_GODOT`. Za obnovu proveri `SHA256SUMS.txt`, raspakuj `Bliss-Menu-01.zip` u praznu fasciklu i uporedi fajlove sa `manifest.json`. Paket, snimci i arhiva čuvaju se lokalno.
