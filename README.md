# NaRyby

Aplikacja na iPhone'a dla wędkarzy: pogoda i ocena warunków do łowienia.

- Ocena warunków 0–100 z listą czynników (trend ciśnienia, wiatr, opady i burze, zachmurzenie, temperatura, świt i zmierzch, faza księżyca)
- Ciśnienie z trendem na 3 h i wykresem od wczoraj do jutra
- Wiatr z kierunkiem i porywami, temperatura odczuwalna, wilgotność, opady
- Godzinowa prognoza na 24 h i prognoza na 7 dni z najlepszymi godzinami
- Wschód i zachód słońca, faza księżyca
- Lokalizacja z GPS i zapisane łowiska z wyszukiwarką

![Warunki](screenshots/warunki.png) ![Prognoza](screenshots/prognoza.png) ![O aplikacji](screenshots/o-aplikacji.png)

## Wymagania

Xcode 26 lub nowszy, iOS 18+. Bez zewnętrznych zależności.

## Uruchomienie

Otwórz `NaRyby.xcodeproj` i uruchom schemat **NaRyby** (⌘R). Aby zainstalować na iPhonie, wybierz swój zespół w *Signing & Capabilities*.

## Dane

Pogoda i wyszukiwanie miejsc: [Open-Meteo.com](https://open-meteo.com) (CC BY 4.0). Ocena warunków to szacunek, a nie gwarancja brań.

## Autor

Filip Dąbrowski · [dabrowski.in](https://dabrowski.in)
