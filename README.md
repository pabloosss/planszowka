# Planszówka 2D

**1–4 graczy na jednym urządzeniu** · jedna kostka · 228 pól · 7 rozwidleń

[Mapa](Trasa.svg) · [Działanie wszystkich pól od 1 do 228](POLA.md)

![Mapa z trasą od rodzinnego miasta do latarni morskiej](Trasa.svg)

## Jak zacząć

Otwórz `project.godot` w Godot 4.8 i naciśnij **F5**. W podglądzie możesz kliknąć dowolne pole, przeczytać opis i przejść do następnego. Przybliż mapę kółkiem myszy lub dwoma palcami. Przeciągnij, żeby ją przesunąć. Dwuklik, podwójne stuknięcie lub **R** przywraca pełny widok.

Wybierz liczbę graczy, żeby rozpocząć partię. W trybie solo sprawdzisz wynik jednej postaci. Pozostali gracze w trybie wieloosobowym kolejno korzystają z tego samego urządzenia.

## Cel i przebieg tury

Startujesz z **20 tys. zł**, bez pensji, osłony i gwiazdek. Wygra osoba z największą sumą gotówki i wartości wspomnień. Każda gwiazdka jest warta **5 tys. zł** na mecie.

1. Rzuć sześcienną kostką. Licz każde odwiedzone pole, zaczynając od pola za pionkiem. Numery służą do identyfikacji, więc po wyborze drogi mogą przeskoczyć o kilkanaście pozycji.
2. Przy wejściu na granatowe rozdroże podejmij decyzję. Otrzymujesz efekt wybranej drogi i wykorzystujesz pozostałe oczka. Jeśli skończyły się dokładnie na rozdrożu, następny rzut rozpocznie się w zapamiętanym kierunku.
3. Na każdym zielonym polu z banknotem dostajesz aktualną pensję, także gdy przechodzisz przez nie w trakcie ruchu. Każda trasa prowadzi przez wszystkie siedem wypłat.
4. Pozostałe zwykłe pola działają tylko na końcu ruchu. Gra rozlicza efekty automatyczne. Gdy pojawią się dwie propozycje, wybierz jedną.
5. Przy latarni kończysz grę, nawet jeśli zostały Ci oczka. Pozostali grają do końca. Liczy się wynik po zakończeniu wszystkich tur. Równe najwyższe wyniki oznaczają wspólną wygraną.

**Przykład.** Z pola 15 wyrzucasz 5. Mijasz 16 i wchodzisz na 17. Wybierasz pracę, dostajesz 10 tys. zł i zwiększasz pensję o 3 tys. zł. Trzy pozostałe oczka prowadzą przez 31 i 32 na 33. Dopiero tu rozstrzygasz napiwki dodatkowym rzutem.

## Co oznaczają symbole

| Symbol | Działanie |
|---|---|
| Trójkąt | Start z 20 tys. zł. |
| Rozwidlenie | Wybierz drogę i zastosuj jej efekt. |
| Banknot | Otrzymaj pensję jeden raz przy wejściu. |
| Moneta | Dodaj wskazaną kwotę do salda. |
| Minus | Zapłać podaną kwotę albo skorzystaj z osłony. |
| Kostka | Gra rzuca dodatkowo. Wynik 1–3 daje pierwszą kwotę, 4–6 drugą. Ten rzut nie przesuwa pionka. |
| Dwie karty | Wybierz jedną ofertę. Wszystkie skutki opisane w tej ofercie sumują się. |
| Gwiazda | Zachowaj wspomnienie warte 5 tys. zł przy podliczaniu wyniku. |
| Tarcza | Automatycznie pokrywa następną stratę z pola bez opcji, również z losowania. Limit to jedna osłona. Wydatki wynikające z własnej decyzji pokrywasz sam. |
| Dwie strzałki w górę | Podnieś pensję o 1 tys. zł na wszystkie pozostałe wypłaty. |
| Szachownica | Zakończ ruch i zaczekaj na podliczenie wyników. |

Saldo może spaść poniżej zera. Gracz pozostaje w grze, a przyszłe wpływy spłacają niedobór. Kwoty na planszy są umowne. Nie ma osobnej wyceny majątku. Zakup lokalu na polu 116 daje dodatkowy dochód przy każdej kolejnej wypłacie.

## Siedem decyzji po drodze

| Pole | Dylemat |
|---:|---|
| 17 | Studia kosztują 12 tys. zł i dają 6 tys. zł pensji. Praca daje 10 tys. zł od razu i 3 tys. zł pensji. Fach daje 1 tys. zł, 4 tys. zł pensji i osłonę. |
| 56 | Grań to 18 kroków z szansą na wspomnienia. Dolina daje osłonę i prowadzi do wypłaty w 8 krokach. |
| 86 | Kariera gwarantuje podwyżkę. Firma daje wyższą stawkę i ryzyko straty przy starcie. |
| 118 | Rodzina daje dwie gwiazdki. Podróże dają jedną i osłonę. |
| 150 | Targ przynosi gotówkę od ręki. Na festynie można zebrać kilka gwiazdek. |
| 171 | Inwestycje mają duży rozrzut wyników. Oszczędności dają 9 tys. zł od razu i mniej wahań. |
| 203 | Prom prowadzi do ostatniej wypłaty w 5 krokach. Regaty trwają 17 kroków i dają więcej okazji do zmiany wyniku. |

## Jak sprawdzić zmiany

Z katalogu projektu uruchom następujące polecenia. Do symulacji potrzebujesz Pythona 3.10+ z NumPy.

```sh
godot --headless --import
godot --headless -s testy/trasy.gd
godot --headless -s testy/zasady.gd
python testy/balans.py 4000
```

Plik `pola.json` zawiera położenia, opisy, warianty i efekty. Numer na mapie to `nr`, a `dalej[].pole` to indeks tablicy liczony od zera. Scena czyta dane bezpośrednio z pliku. Przy eksporcie projektu uwzględnij `*.json` w filtrze eksportowanych plików. Prototyp pionków 3D pozostał w `Pionki.tscn`.

Symulacja porównuje 192 warianty drogi po 4000 przejść. Wybory na zwykłych polach są losowe. Przy tej metodzie trasa zajmuje 120–150 kroków i średnio około 39 rzutów na gracza. Zdecydowanie większa zmienność na inwestycjach może pomóc odrobić stratę lub kosztować prowadzenie. Symulacja nie przewiduje optymalnej strategii ani czasu partii przy stole.
