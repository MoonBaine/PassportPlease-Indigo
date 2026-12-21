# Passport, please! – Recepcja Old Town (Godot 4.8)

Uruchomienie:  ~/tools/godot/Godot_v4.8-stable_linux.x86_64 --path ~/passport-please-godot
(albo otwórz folder w edytorze Godota: ~/tools/godot/Godot_v4.8-stable_linux.x86_64 --editor --path ~/passport-please-godot)

Struktura:
- scripts/game.gd      rdzeń gry (autoload G): doba, sezony, ceny Jolanty, sprzątanie, płatności, opinie, Night Audit. Bez kodu UI.
- scripts/stay.gd      zameldowania (IHG One Rewards), walk-iny i negocjacje, grupy, wymeldowania
- scripts/specials.gd  silnik scenariuszy z data/specials.json (dopisywanie scenariuszy = dopisywanie JSON-a)
- scripts/chars.gd     Wiola, Tadek (awarie), Piotr, Bożena, prezes Filip (goście specjalni), awanturnicy, wracający goście
- scripts/campaign.gd  rozdroże po tygodniu i zakończenia
- scripts/ui.gd, scene_view.gd, face_view.gd, pixel.gd   warstwa wizualna (makiety pikselowe rysowane z prostokątów)
- scripts/music.gd    muzyka w tle (autoload Music); pętla lo-fi z audio/music/, generator: tools/gen_lofi.py
- scripts/bot.gd       bot testowy:  godot --headless --path . -- --bot [--smart]
- config/names.json    imiona postaci, nazwa firmy i hotelu (podmień tutaj)

Zrzuty: godot --path . --write-movie out.png --quit-after 40 -- --demo [--walkin|--outsider --piotr]
Pierwszy raz po sklonowaniu: godot --headless --path . --import

## Model doby (v2)
- 24 pokoje, 5 kategorii: Queen (mały), Standard, Superior, Superior Premium, Apartament.
- Księga rezerwacji na 5 dni do przodu (`G.S.book`), prognoza obłożenia i przyjazdów w prawym panelu i w odprawie porannej.
- Doba = RANO (07–12: wymeldowania, rozliczenia, reklamacje, usterki, wczesne przyjazdy) i POPOŁUDNIE/WIECZÓR (przyjazdy, walk-iny, no-show ok. 22:30, nocne incydenty).
- Pokój: zajęty → brudny (po wymeldowaniu) → czysty (po sprzątaniu, 2 pokojarki, tempo zależy od relacji z Wiolą; długi pobyt sprząta się 2,5× dłużej).
- Opinie gości pojawiają się dopiero przy wymeldowaniu.
- Overbooking (wysoki sezon): Jolanta wskazuje najtańszego gościa do przeniesienia, ale możesz wybrać kogoś innego i negocjować rekompensatę (`scripts/bump.gd`).
- Odmowa walk-ina nie kosztuje punktów u Jolanty; sprzedaż powyżej katalogu (ceny rosną, gdy zostają 1–2 pokoje) je daje.
- Testy: `godot --headless --path . -- --bot [--smart] [--verbose]`.

## Stan projektu (Akt I + II)
- Akt I: tydzień 1–4, awans/podwyżka, romans z Jolantą, hotele partnerskie, portierzy, ukryci goście.
- Akt II: zastępca kierownika (grafik, grupy, pojedynek z Jolantą, haki, zespół, prezes). Koniec gry = przejęcie hotelu.
- Uruchomienie: `godot --path .` (Godot 4.8). Testy botem: `godot --headless --path . -- --bot --smart [--verbose|--raise|--affair|--act2 [--clean]]`.
- Po dodaniu nowych `class_name`: `godot --headless --path . --import`.
