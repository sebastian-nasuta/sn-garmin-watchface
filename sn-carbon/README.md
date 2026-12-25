# SN Carbon — Garmin Watch Face

[![SN Carbon](./assets/sn-carbon-hero-1440x720.png)](https://apps.garmin.com/apps/05187be9-5498-4a31-a1fe-c3e2fe5d517c)

**[Pobierz w Garmin Connect IQ Store](https://apps.garmin.com/apps/05187be9-5498-4a31-a1fe-c3e2fe5d517c)**

Tarcza cyfrowa dla zegarków Garmin **AMOLED `454×454`** (m.in. `fr970`, `fr965`, `fenix847mm`, `epix2pro51mm`, `venu3`, `venu445mm`, `marq3`) z fotorealistyczną teksturą włókna węglowego zoptymalizowaną pod głęboką czerń `#000000`, szczotkowanym metalowym logo **SN** z czerwonym podświetleniem, płynnym obwodowym wskaźnikiem sekund, skrótami po przytrzymaniu palca (Complications) i trybem Always-On Display (AOD).

## Funkcje
- **Tło Carbon & X-Frame** — kontrastowy splot włókna węglowego na czystej czerni AMOLED (`#000000`), rama ze szczotkowanego tytanu oraz pełnoekranowy bezel z czerwonymi kwadransami (`12, 3, 6, 9`)
- **Logo SN + czerwone podświetlenie** — metaliczne logo SN ze szczotkowaną fakturą i czterema podświetlonymi czerwonymi prętami
- **Zegar cyfrowy (`HH:MM`)** — duże, symetryczne cyfry tabelaryczne (`102 px`) z białym dwukropkiem (tryb 12/24h z ustawień zegarka)
- **Obwodowy laser sekundowy** — czerwona głowica laserowa z płynną, 18-stopniową smugą przesuwającą się po zewnętrznym pierścieniu co sekundę
- **Alarmy i powiadomienia** (lewa góra) oraz **bateria z dynamicznym kolorem i animacją ładowania** (prawa góra)
- **Belka środkowa** — polska data z 3-literowym dniem tygodnia (np. `PIĄ 25 GRU`) oraz ikona pogody i temperatura (`°C`/`°F`)
- **Dolne panele** — kroki z poziomym paskiem postępu (czerwony `< 100%`, biały `>= 100%`), tętno z animowanym wykresem EKG oraz poziom stresu z 10-segmentowym wskaźnikiem LED
- **Skróty po przytrzymaniu palca (Complications)** — powiadomienia, bateria, kalendarz (data), pogoda, kroki, tętno i stres *(Connect IQ nie udostępnia komplikacji dla budzików)*
- **Always-On Display (AOD)** — oszczędny, ciemny tryb AMOLED z cienkim konturowym zegarem i przesunięciem pikseli co minutę chroniącym przed wypaleniem ekranu

## Obsługiwane urządzenia (`454×454` AMOLED)
`fr970`, `fr965`, `fr57047mm`, `fenix847mm`, `fenix8pro47mm`, `fenix947mm`, `fenix9pro47mm`, `epix2pro51mm`, `venu3`, `venu445mm`, `approachs7047mm`, `approachs7247mm`, `d2mach2`, `d2mach2pro`, `descentmk351mm`, `marq3`.

## Oznaczanie wersji Beta
Wersja Beta używa osobnej nazwy i czerwonej plakietki na tarczy (np. `BETA 1`, `BETA 2`, ... — numer niezależny od wersji w Connect IQ Store), definiowanych w [`resources-beta/strings/strings.xml`](./resources-beta/strings/strings.xml).

## Generowanie zasobów
```bash
python3 scripts/generate_assets.py
```

## Budowanie
```bash
./build.sh
```
Buduje:
- `bin/sn-carbon.prg` — symulator / sideloading (`fr970`)
- `bin/sn-carbon.iq` — produkcyjna paczka Connect IQ Store (`manifest.xml`)
- `bin/sn-carbon-beta.iq` — paczka Beta (`manifest-beta.xml`)

## Testy jednostkowe (Run No Evil)
Wymagają uruchomionego symulatora Connect IQ:
```bash
"$CONNECTIQ_SDK_BIN/monkeyc" -d fr970 -t -f monkey-test.jungle -o bin/sn-carbon-test.prg -y "$CONNECTIQ_DEV_KEY" -w
"$CONNECTIQ_SDK_BIN/monkeydo" bin/sn-carbon-test.prg fr970 -t
```
