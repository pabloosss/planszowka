# Album życia

**1–4 graczy na jednym urządzeniu** · jedna kostka · 7 wyborów drogi · 228 pól

Zbierz w albumie **serce, puchar i góry**. Każda naklejka jest warta **1 punkt**, a za każdy zestaw trzech różnych dostajesz **2 punkty premii**. Komplet to razem **5 punktów**. Gra sama liczy wynik. Powtórki zostają w albumie i mogą trafić do kolejnego kompletu.

**Za 3 monety wybierasz naklejkę.** Masz już serce i puchar? Wybierz góry, a Twój wynik wzrośnie z 2 do 5 punktów.

**[Pobierz grę offline](https://github.com/pabloosss/planszowka/raw/refs/heads/main/Album_zycia.html)** · [Mapa](Trasa.svg) · [Opisy wszystkich 228 pól](POLA.md)

![Od rodzinnego miasteczka przez góry i miasto aż do latarni](Trasa.svg)

## Jedna tura

1. Rzuć kostką. Pionek rusza się o tyle pól, ile wypadło oczek.
2. Na rozwidleniu wybierz drogę. Dostajesz od razu pokazaną nagrodę i jedziesz dalej o pozostałe oczka. Jeśli ruch skończył się na rozwidleniu, gra zapamięta kierunek.
3. Na zwykłym polu zadziała tylko symbol, na którym staniesz. Zielona wypłata działa też przy przejściu.
4. Gdy uzbierasz trzy monety, od razu wybierasz dowolną naklejkę. Reszta monet i oczek zostaje.

Zaczynasz z jedną monetą. Na polu 17 możesz wybrać **studia** i zdobyć puchar, wybrać **pracę** i dostać dwie monety albo postawić na **fach** i zdobyć góry. Jeśli masz jeszcze pierwszą monetę, praca pozwoli Ci od razu wybrać dowolną naklejkę.

## Co oznaczają symbole

| Pole | Co się dzieje |
|---|---|
| Serce · Bliscy | Dodaj do albumu serce. |
| Puchar · Sukces | Dodaj do albumu puchar. |
| Góry · Przygoda | Dodaj do albumu góry. |
| Znak zapytania | Odkryj jedną losową naklejkę. |
| Złota moneta | Dostajesz jedną monetę. |
| Czerwony minus | Tracisz jedną monetę. Z pustym portfelem nic nie tracisz. |
| Zielony banknot | Dostajesz jedną monetę także przy przejściu. Każda trasa ma siedem wypłat. |
| Rozwidlenie | Wybierz drogę i odbierz jej nagrodę. |
| Szachownica | Kończysz przy latarni. Możesz dojechać z nadmiarem oczek. |

Kiedy wszyscy dojadą do mety, wygrywa gracz z największą liczbą punktów. Remis rozstrzygają pozostałe monety. Przy identycznym wyniku i liczbie monet wygrywacie razem. Na pamiątkę zostają tytuł i siedem wybranych dróg. Tytuł nie daje punktów.

## Uruchomienie

Aby zagrać bez instalacji, pobierz `Album_zycia.html` i otwórz plik w przeglądarce. Możesz od razu rzucić kostką. Dotknij **Solo**, żeby ustawić liczbę graczy. Pytajnik otwiera zasady. Przeładowanie strony rozpoczyna nową partię.

Aby uruchomić projekt, otwórz `project.godot` w Godot 4.8 i naciśnij **F5**. W podglądzie kliknij pole, żeby zobaczyć jego numer i działanie. Wybierz liczbę graczy i rozpocznij partię. Przeciągaj mapę i powiększaj ją dwoma palcami lub kółkiem myszy. Dwuklik, podwójne stuknięcie lub **R** przywraca pełny widok.

Prototyp pionków 3D jest w osobnej scenie `Pionki.tscn`. Plik `pola.json` zawiera opisy, efekty i połączenia. Numer pola `nr` liczy się od 1, a indeks `dalej[].pole` od 0. Przy eksporcie projektu uwzględnij `*.json` w filtrze eksportowanych plików.

## Testy

W katalogu projektu uruchom poniższe polecenia. Do symulacji potrzebujesz Pythona 3.10 lub nowszego i NumPy. Test offline wymaga Node.js i porównuje dane zawarte w HTML z mapą i polami używanymi w silniku. Po zmianie planszy, pól lub ikon uruchom `python narzedzia/aktualizuj_html.py`, aby odświeżyć kopię w HTML.

```sh
godot --headless --import
godot --headless -s testy/trasy.gd
godot --headless -s testy/zasady.gd
node testy/album.cjs
python testy/balans.py 2500
python testy/balans.py 2500 --random
```

Symulacja przechodzi każdą ze 192 tras 2500 razy. Domyślnie gracz wymienia monety na naklejkę, której ma najmniej. Opcja `--random` losuje zakup. W próbie z uzupełnianiem braków średni wynik wyniósł 56,6 punktu w około 39 rzutach, a przy losowych zakupach 54,4 punktu. To porównanie dwóch sposobów gry przy z góry ustalonych trasach. Nie mierzy czasu przy stole ani optymalnej strategii.
