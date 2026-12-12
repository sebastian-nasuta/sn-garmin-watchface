# SN Minimal — Garmin Watch Face

[![SN Minimal](./assets/sn-minimal-hero-1440x720.png)](https://apps.garmin.com/apps/bfeb0b50-b037-4150-ba27-278a41132956)

**[Pobierz w Garmin Connect IQ Store](https://apps.garmin.com/apps/bfeb0b50-b037-4150-ba27-278a41132956)**

Minimalistyczna cyfrowa tarcza dla okrągłych zegarków Garmin AMOLED (`454×454`, `416×416`, `390×390`) na czystym czarnym tle (`#000000`) z logo **SN**.

## Funkcje
- **Logo SN** na górze tarczy (biały wariant z czerwonym akcentem)
- **Zegar cyfrowy** (`HH:MM`, tryb 12/24h z ustawień zegarka)
- **Data i pogoda** z animowanymi ikonami pogody (słońce, częściowe zachmurzenie, chmury, mgła, deszcz, śnieg, burza, wiatr)
- **Powiadomienia i aktywne alarmy** (lewa strona u góry)
- **Bateria** z dynamicznym kolorem poziomu i animacją ładowania (prawa strona u góry)
- **Kroki** z paskiem postępu dziennego celu
- **Tętno (HR) i poziom stresu** na dole tarczy
- **Always-On Display (AOD)** — przygaszony zegar z delikatnym przesunięciem pikseli co minutę

## Budowanie
```bash
./build.sh
```
Buduje:
- `bin/sn-watchface.prg` — symulator / sideloading (`fr970`)
- `bin/sn-watchface.iq` — produkcyjna paczka Connect IQ Store (`manifest.xml`)
- `bin/sn-watchface-beta.iq` — paczka Beta (`manifest-beta.xml`)
