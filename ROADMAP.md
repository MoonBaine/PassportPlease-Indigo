# Plan prac

## 1. Infrastruktura (najpierw)
- Push do GitHuba, publikacja webowa (GitHub Pages) po każdym pushu.
- Zapis/wczytywanie gry (localStorage przez web), przycisk „nowa gra”.
- Test w przeglądarce: rozdzielczość, skalowanie UI, mobilny ekran dotykowy.

## 2. Grafika (pixel art)
Kolejność: najpierw rzeczy widoczne w każdej sekundzie gry.
1. Styl i paleta: butelkowa zieleń, cegła, czarne rury, ciepłe żarówki. Jedna paleta ~24 kolorów, siatka 16 px.
2. Recepcja: tło (lada, ściana z cegły, klucze, monitor), światło dzień/wieczór/noc.
3. Goście: baza 8 szkieletów (kobieta/mężczyzna x 4 typy sylwetek) + warstwy: fryzura, ubranie, bagaż. Warianty z kodu losowego.
4. Postacie stałe: Jolanta, Bożena, Tadek, Wiola, Piotr, Filip, 4 portierów (portret + sprite).
5. Dokumenty: paszport, dowód, rezerwacja (już rysowane w kodzie, do przeniesienia na sprite).
6. UI: ramki, przyciski, ikony statusów pokoju, chipy, modale w jednym stylu.
7. Animacje: wejście gościa, mowa (migotanie ust), stempel, podpis. Dźwięki: stempel, telefon (muzyka lobby lo-fi i dzwonek przy zameldowaniu już są: `Music`, `Sfx`, `tools/gen_lofi.py`, `tools/gen_bell.py`; kolejne efekty dopisz do `Sfx.SOUNDS`).
8. Ekrany specjalne: Night Audit, awans, zakończenia (po jednej ilustracji).

## 3. Rozgrywka
- Balans: kary w wysokim sezonie, tydzień 2+, progi awansu (55/70), akt II.
- Akt III / tryb nieskończony (generator bloków), więcej scenariuszy, wątki: Wawel, Jet2Holiday, inwestor.
- Testy botem na każdym pushu (CI).

## 4. Pomysły po przebudowie postaci i wymeldowań
- Bożena i Tadek z pulami rozmów zależnymi od nastroju Arka (tak jak Wiola i Piotr).
- Własne wątki dla typów gościa (rodzina, konferencja, podróż poślubna) poza dopiskami przy zameldowaniu.
- Wyświetlanie budżetu dobrej woli w podsumowaniu doby (dziś tylko jako komentarz Jolanty).
- Test balansu: szanse Wioli i Piotra przy różnych nastrojach.
