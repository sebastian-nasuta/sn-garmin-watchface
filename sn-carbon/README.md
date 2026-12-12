# SN Carbon — Garmin Watch Face

Tarcza cyfrowa dla zegarka Garmin **Forerunner 970 (`fr970`, 454×454 AMOLED)** z teksturą włókna węglowego, szczotkowanym metalowym logo **SN** z podświetleniem laserowym, obwodowym wskaźnikiem sekund i trybem Always-On Display (AOD).

## Funkcje
- **Tło Carbon & X-Frame** — wielowarstwowy splot włókna węglowego 2×2 z fazowaną ramą ze szczotkowanego tytanu i obwodową podziałką sekundową
- **Logo SN + czerwone podświetlenie** — metaliczne logo SN ze szczotkowaną fakturą i czterema podświetlonymi czerwonymi prętami
- **Zegar cyfrowy (`HH:MM`)** — duże, zaokrąglone cyfry z centralnym świecącym dwukropkiem (tryb 12/24h z ustawień zegarka)
- **Obwodowy laser sekundowy** — czerwona głowica laserowa z efektem komety przesuwająca się po zewnętrznym pierścieniu co sekundę
- **Alarmy i powiadomienia** (lewa góra) oraz **poziom baterii + łuk postępu** (prawa góra, z animacją ładowania)
- **Belka środkowa** — polska data (np. `ŚR 09 GRU`) oraz ikona pogody i temperatura
- **Dolne panele** — kroki z łukiem celu dziennego, tętno z wykresem EKG oraz poziom stresu ze skalą promieniową
- **Always-On Display (AOD)** — oszczędny, ciemny tryb AMOLED z cienkim konturowym zegarem i przesunięciem pikseli co minutę chroniącym przed wypaleniem ekranu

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
