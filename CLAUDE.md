# Passport, please! — notatki dla Claude

Gra w stylu „Paper, Please” na recepcji **Hotelu Indigo Kraków Old Town**. Gracz to recepcjonista **Arek** (Jolanta mówi „Panie Arku”). Godot 4.8, GDScript, cała grafika rysowana kodem (`_draw()`), UI budowane w kodzie. Pracuj po polsku, z użytkownikiem rozmawiaj po polsku.

Start: przeczytaj `ROADMAP.md` i `scripts/game.gd`.

## Zasady
- Cały tekst w grze jest po polsku, bez angielskich dopisków w nawiasach. Charakterystyczne wstawki obcojęzyczne (np. „mate”, „madre mía”, „Sí”) tylko jako krótkie interjekcje, nie tłumaczymy całych dialogów (patrz `scripts/talk.gd`).
- Stałe postacie zachowują imiona: Bożena (szefowa recepcji, nastrój jak sinusoida), Tadek (stary technik, „przecież działa”), Wiola (HSK), Piotr (sprzątanie, plotkuje), prezes Filip (właściciel; gości nie wolno odmawiać ani obciążać, faktura na SAO Investments), Jolanta Wojnarowska (dyrektor sprzedaży, chce ~100% obłożenia po najlepszej cenie), porterzy Grzegorz, Bogus, Patryk, Marcinek.
- Dane użytkownika (imię, e-mail, szczegóły projektu) nie trafiają do zewnętrznych usług.
- Commity: opis po polsku lub angielsku, na końcu `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`.

## Architektura
- Autoload `G` (`scripts/game.gd`): stan w słowniku `G.S`, kolejka wizyt (`S.queue`, `G.queue_at(it)` wstawia po czasie), spotkania `G.new_enc(kind, g)` z `menu`/`docs` jako Callable, zakończenie `G.end(e, {txt,sat,jol,rev,tags,...})`. Pozycje menu: `{label, cls, cb, dis}`.
- Klasy pomocnicze przez `class_name`: `D, U, Stay, Chars, Specials, Campaign, Bump, Hidden, Events, Hotels, Romance, Act2, Px, FaceView, SceneView, Looks, Talk, Nations (+ dane NationsA/NationsB), Crew, Checkout`.
- Wydarzenia specjalne: `Specials.build` → lista `CODED` → `Chars.build(it)` z `match it.id`.
- Pokoje: `{id,type,occ,ooo,ooo_until,ready}`. Pokój OOS nie liczy się do obłożenia (`G.nr_eff`, `G.cap_of`).
- Usterki: `Chars.breakdown` / `Chars.repair` (wynik naprawy przychodzi po czasie jako zdarzenie `repair`).
- Narodowości: 30 krajów w `nations_a.gd`/`nations_b.gd` (imiona, nazwiska, wagi: weekend `wk`, służbowi `bz`, wysoki sezon `hs`). `D.NATS` składa je `Nations.build()`. Przyrostek `~a/~s/~e/~l` przy imieniu lub nazwisku to pochodzenie (skóra przez `Looks.make(..., eth)`). Gość ma też `ptype` (typ gościa) i `temp` (temperament).
- `U.fresh(klucz, tablica, n)` losuje bez powtórzeń z ostatnich n wylosowanych.
- Nastrój Arka (ukryty, `S.mood` -10..10, `Crew.tier()`) wpływa na to, jakie odpowiedzi pojawiają się w rozmowach z Wiolą i Piotrem (`Crew.wiola`, `Crew.piotr_*`). Relacje `S.rel.*` mają zakres -10..+10.
- Wymeldowania: `Checkout.build` (spór, faktura zamiast paragonu, zwykłe, zgubione rzeczy, hałas). Zdejmowanie niepewnych pozycji liczy się do `S.today.waived` (budżet dobrej woli, rozliczany w `close_day`).
- Zdarzenia losowe `Incidents` (`medical` z karetką za oknem przez `S.amb`, `joiner_new`, `joiner_late` dla `occ.silent_joiner`). Rezerwacja ma `board` (RO/BB) i `pax`; przy BB nie ma sprzedaży śniadań.
- Mowa gości w rodzaju żeńskim poprawia `Talk.gfix` (wyświetlanie w `update_speech`). Zapis doby: `G.save_game()` / `G.load_game()` w `user://save.dat` (w przeglądarce IndexedDB, lokalnie); test `-- --savetest`.
- Zapis rozdziela wspólne słowniki na kopie, dlatego `load_game` woła `G.relink()`. Gdy dodasz do stanu nowe pole trzymające rezerwację, pokój lub grupę, dopisz je tam; `--savetest` pokazuje `broken=0`, gdy powiązania są całe.
- Pozycje kolejki porównuj z rezerwacją przez `G.is_res_item(it, res)` (zdarzenie `repair` ma w `res` napis). Statusy rezerwacji: booked, arrived, refused, bumped, cancelled, noshow, lost.
- Cenę rezerwacji ustala sprzedaż: punkty i `deepDisc` za stawkę liczą się tylko przy walk-inach. Wynik awansowy ma jedno źródło: `Campaign.score_parts()`, warunki w `Campaign.promo_ok()`.
- Tryb testowy (`G.test_mode()`): w przeglądarce dopisz `?test` do adresu, na desktopie `--test`; pokazuje przyciski skrótu do Aktu II na ekranie startowym.
- Spory i donosy między prawdziwymi gośćmi: `Incidents.noise`, `Incidents.tip` (palenie, zwierzę, dodatkowa osoba, telewizor, balkon) oraz `Hidden.dispute`. Rozmowy z Bożeną, Tadkiem i Jolantą mają opcje zależne od `Crew.tier()`.
- Hotele partnerskie (`Hotels`) odpowiadają raz na dobę; po odmowie nie można dzwonić ponownie.
- Muzyka: autoload `Music` (`scripts/music.gd`) gra pętlę z `audio/music/` (domyślnie `lobby_lofi.ogg`; kilka plików = playlista, dowolne .ogg/.mp3/.wav). Szyna „Music” z filtrem dolnoprzepustowym zależy od `S.clock`, pauzy i okien modalnych. W headless i z `--bot` jest wyłączona. Ustawienia (wł./wył., głośność) w `user://settings.cfg`, sterowanie w pasku górnym (`build_music_ctl` w `ui.gd`). Pętlę generuje `python3 tools/gen_lofi.py` (numpy + ffmpeg z libvorbis, deterministyczny seed); po zmianie uruchom import Godota.
- Efekty dźwiękowe: autoload `Sfx` (`scripts/sfx.gd`), słownik `SOUNDS` → `Sfx.play("nazwa")`. Dzwonek na ladzie (`audio/sfx/bell.ogg`, generator `tools/gen_bell.py`) gra na sygnale `G.guest_arrived(kind)` przy `checkin` i `walkin`. Wł./wył. w oknie „Muzyka” w pasku górnym (klucz `sfx_on`). W headless i z `--bot` wyłączone.
- Wygląd gości: `Looks.make`, rysowanie w `scripts/pixel.gd` (`Px.person`). Wygląd postaci stałych: `Chars.staff_look`.

## Pułapki GDScriptu
- `queue_free()` nie usuwa dziecka od razu: pętla `while get_child_count() > n` się zapętli (bot zjada pamięć). Użyj `remove_child` przed `queue_free`.
- Label z zawijaniem w kontenerze potrzebuje `custom_minimum_size.x`, inaczej liczy wysokość dla szerokości 0.
- W napisach z `%` formatowanych przez `%` pisz `%%` (np. „10%% zniżki”).
- `f.klucz` na brakującym kluczu słownika to błąd; używaj `f.get("klucz", domyślna)`.
- Brak `match` wewnątrz wielowierszowych lambd.
- `var x := wyrażenie` wymaga typowanego wyrażenia; w razie wątpliwości użyj jawnego typu.
- Stan zmieniany w lambdach trzymaj w słowniku (np. `e.flags`), bo zmienne lokalne są kopiowane.
- Po dodaniu pliku z `class_name` uruchom `godot --headless --path . --import`.

## Testy (headless)
Binarka lokalnie: `~/tools/godot/Godot_v4.8-stable_linux.x86_64` (w chmurze trzeba pobrać Godota 4.8).
- Kompilacja: `timeout 100 godot --headless --path . --quit-after 3 2>&1 | grep -E "SCRIPT|Parse|ERROR"`
- Bot losowy: `godot --headless --path . -- --bot --verbose` (28 dób, ok. 500–580 s; użyj `timeout`). Oczekiwany koniec: `ENDING ...` bez linii `SCRIPT ERROR`.
- Bot mądry: dodaj `--smart`.
- Testy pomocnicze: `-- --talk` (przykładowe otwarcia dialogów), `-- --repair` (opcje w przepływie usterek), `-- --checkout` (próbka wymeldowań i Wioli w konsoli).
- Zrzuty ekranu (potrzebują `DISPLAY`, w chmurze `xvfb-run -a`; dodatkowe flagi: `--toast`, `--piotr`): `godot --path . --write-movie /abs/name.png --fixed-fps 10 --quit-after N -- --demo [--clock=N] [--special=ID] [--cast] [--guests] [--walkin] [--piotr]`.

## Wdrożenie
Workflow GitHub Pages eksportuje preset „Web” przy pushu na `main`. Przy czerwonym buildzie sprawdź krok „Install Godot and export templates” (pobieranie z mirrora, fallback github.com).

## Stan prac
Zrobione i przetestowane botem: rezerwacje, 24 pokoje, goście powracający i IHG, porterzy, kawa, podwyżki, Day Use, spory przy wymeldowaniu, wieczór kawalerski, gość bez klucza, late checkout, romans z Jolantą, Akt II, generator wyglądu gości, rozbudowane otwarcia dialogów, przepływ usterek z pokojami OOS. Otwarte pomysły są w `ROADMAP.md`. Prawdopodobieństwa i balans ustawione „na wyczucie” i wymagają testów w grze.
