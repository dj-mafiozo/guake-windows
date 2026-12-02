# Guake dla Windows

Port Guake na Windows 64-bit w Delphi/VCL z natywnym WinAPI. Celem jest zgodność funkcji i wyglądu z Guake. Dostępne są ustawienia, formularze, backend ConPTY, emulator VT oraz kontroler kart i podziałów. Działają też pojedyncza instancja i CLI przez prywatne Named Pipes; pozostałe różnice opisuje stan portu.

Główny projekt: [Src/guake.dpr](Src/guake.dpr), [Src/guake.dproj](Src/guake.dproj). Cały kod, projekty, narzędzia i dane lokalizacji znajdują się pod `Src/`. Wyniki budowania trafiają do ignorowanego `bin/`, pliki pośrednie do `.build/`.

- [Ustawienia](Src/Settings/Guake.Settings.pas): 130 kluczy z oryginalnego schematu, cztery skróty powłok dla Windows, dwie opcje animacji i autoupdate, hierarchiczne rekordy i osobna klasa z `TMemIniFile`.
- [Preferencje](Src/Forms/frmPreferencesU.pas): dziewięć kategorii z lewym paskiem nawigacji według `prefs.glade`, zapis zmian, zależności kontrolek, skróty, 169 palet i dialogi plikowe.
- [Formularze](Src/Forms): okno główne, preferencje, informacje o programie, wyszukiwanie, zmiana nazwy i potwierdzenia. [Moduły danych](Src/DataModules) zawierają komponenty dialogów plikowych.
- [Lokalizacja](Src/Localization/README.md): 26 oryginalnych PO Guake i osobne uzupełnienia portu Windows, import przez GNU msgfmt, biblioteka `Src/Vendor/i18n`.
- [Diagnostyka](Src/Diagnostics/Guake.Logging.pas): logowanie `Exception.StackTrace`, biblioteka `Src/Vendor/stacktrace`, MAP i PDB dla każdego EXE.
- [Common](Src/Common/README.md): submoduł z odczytem wersji EXE przez `VersionU.pas`.
- Widok terminala: wypełniony aktywny kursor blokowy z odwróconym glifem, obsługą szerokich znaków i nieprzezroczystą maską kursora; po utracie fokusu stały obrys bloku lub kreska/podkreślenie.
- [Emulator VT](Src/Terminal/Guake.VT.pas): przyrostowy parser, raporty stanu i tryby wejścia, szerokie znaki, atrybuty, marginesy, historia i reflow z mapowaniem kursora oraz granicami akapitów; EL 0 zachowuje zawinięcie pełnego wiersza jak w VTE. Zakres sekwencji, regresje i ograniczenia opisuje [macierz pokrycia](docs/vt-coverage.md).

Budowanie i testy dla Delphi 10.2 (z katalogu repozytorium):

```powershell
git submodule update --init --recursive
powershell -NoProfile -ExecutionPolicy Bypass -File Src/Tools/Test.ps1
```

Wymagane: Delphi Win64, Python 3 i `map2pdb.exe` w PATH. Budowanie nie zmienia wersji. Na początku kolejnego przebiegu prac zwiększ build jawnie przez `Src/Tools/Update-Version.ps1 -Part Build`; przed commitem zwiększ release przez `-Part Release`. Skrypt buduje projekt główny, wrappery Git Zsh i sudo, DUnitX oraz podgląd formularzy; generuje osobne PDB, zachowując niezmienione EXE. Raport: `bin/tests/test-results.xml`. Podglądy zakładek: `bin/tests/preferences-preview/`. Testy używają własnego katalogu tymczasowego pod `.build/`. Kategoria `InteractiveUAC` jest wyłączona w automatycznym przebiegu; można ją uruchomić osobno przez `bin/tests/GuakeTests.exe --include:InteractiveUAC`.

W menu karty obok „Nowa karta z powłoką” znajduje się „Nowa karta jako administrator” z identycznym wyborem Zsh/Bash/CMD/PowerShell. To samo submenu jest dostępne pod prawym przyciskiem nowej karty. UAC podnosi wyłącznie pomocnika danej sesji ConPTY; nowa karta pozostaje w tym samym oknie, a zwykłe karty nie zmieniają uprawnień. Karta administratora ma oznaczenie `[Administrator]`. Anulowanie UAC zachowuje dotychczasowe karty. Odtworzenie zapisanej karty administratora ponownie wymaga UAC. Transport wymaga tego samego konta użytkownika po obu stronach; poświadczenia innego konta administratora nie otwierają tej sesji.

Opcja **Automatycznie aktualizuj Guake przy uruchamianiu programu** znajduje się na stronie „Ogólne” preferencji, poniżej animacji. Jest domyślnie wyłączona (`general/auto-update=false`). Po włączeniu sprawdza najnowsze stabilne [wydanie GitHub](https://github.com/dj-mafiozo/guake-windows/releases/latest) w tle przy starcie i raz na dobę. Pobiera wyłącznie pasujący ZIP Win64, sprawdza SHA-256 z API, wersje EXE i dozwolone pliki, a gotową aktualizację instaluje przy kolejnym uruchomieniu Guake przed startem GUI, po czym uruchamia już nową wersję z oryginalnymi argumentami. INI i sesje pozostają zachowane; błędy podmiany uruchamiają odtwarzanie kopii poprzednich plików i oznaczają nieudaną paczkę (`failed.txt`), aby nie zapętlić restartu. Wyłączenie opcji anuluje bieżące sprawdzanie i pomija instalację przy starcie; zapis do chronionego folderu wymaga UAC. Pobieranie i kopie z logami znajdują się w `%LOCALAPPDATA%/Guake/Updates/`. Pakiet musi zawierać `Guake-Update.ps1`; skrypty budowania kopiują go obok EXE.

Katalog Guake trafia do `PATH` nowych sesji. `sudo.exe` obok Guake uruchamia pojedynczy program przez UAC w bieżącym terminalu i zwraca jego kod zakończenia. `sudo.exe -s` otwiera interaktywną powłokę z `SHELL`, a przy jej braku z `COMSPEC`. Argumenty są odczytywane przez `CommandLineToArgvW` i ponownie cytowane osobno: zachowane są puste argumenty, spacje, Unicode, cudzysłowy i końcowe ukośniki. `--` kończy opcje wrappera. Przykłady: `sudo.exe cmd.exe /d /c dir`, `sudo.exe powershell.exe -NoProfile -Command "Get-Process"`, `sudo.exe -s`. Polecenia wbudowane w powłokę należy wywoływać przez tę powłokę. Odmowa UAC zwraca kod 1223. Wyjątki wrappera trafiają do `%APPDATA%/Guake/sudo.log`. ZIP zawiera również `sudo.exe` i pasujący `sudo.pdb`. Polecenie korzysta z istniejącej konsoli; osobne przekierowania stdin/stdout/stderr są zachowane bez czyszczenia ekranu przez dodatkowe ConPTY. Dosłowne `$*` jest zwykłym argumentem, a pełna lista argumentów nie jest sklejana i ponownie dzielona przez powłokę.

Własne jednostki PAS zawierają polski XMLDoc deklaracji interfejsu i złożonych operacji wewnętrznych: parametry, wyniki, własność obiektów, ograniczenia wątkowe i warunki błędów. Kontrola składni XML, pokrycia deklaracji interfejsu oraz zgodności parametrów i wyników: `python Src/Tools/Check-XmlDoc.py`. Kontrola pomija biblioteki `Src/Vendor` i submoduł `Src/Common`; nie potwierdza kompletności funkcji portu. Po zmianach PAS należy uruchomić formatter wskazany w `AGENTS.md`, a następnie ponowić kontrolę XMLDoc.

Główny EXE: `bin/Win64/guake.exe`. Samodzielny edytor preferencji do sprawdzenia formularza: `bin/forms/GuakeFormsPreview.exe`. Edytor zapisuje ustawienia do `%APPDATA%/Guake/guake.ini`. Zbudowaną aplikację z PDB i lokalizacją można spakować przez `Src/Tools/Package.ps1`.

[Stan portu i mapa formularzy](docs/port-status.md) opisują zakres działającego kodu i braki. [Inwentarz źródłowego Guake](docs/guake-contract.json) nie oznacza implementacji wszystkich wymienionych funkcji. [AGENTS.md](AGENTS.md) określa formatowanie, zasoby i wersjonowanie.

Jeżeli uruchomiona aplikacja blokuje docelowy EXE, można zweryfikować kompilację przez `Src/Tools/Test.ps1 -MainOutput .build/verified-main`. Ten parametr zmienia katalog wyjściowy EXE i PDB aplikacji oraz wrappera, a także lokalizacji aplikacji. Paczkę z takiego katalogu tworzy `Src/Tools/Package.ps1 -OutputDirectory .build/verified-main`. `Base` w IDE przechowuje wspólne opcje; do budowania wybierz `Debug` albo `Release`.

Konflikt skrótu globalnego nie blokuje uruchomienia terminala. Szczegóły są widoczne w podpowiedzi ikony tray; zajętą kombinację można zmienić w preferencjach. Projekty używają standardowych `PreBuildEvent`/`PostBuildEvent`, tak samo przy budowaniu z IDE i MSBuild: przygotowują niestandardowe zasoby, wrapper, PDB i tłumaczenia. Otwórz `Src/Guake-Windows.groupproj` albo bezpośrednio `Src/guake.dproj`. Wymagane są Windows SDK (rc.exe), Python i map2pdb dostępne dla procesu IDE.

Skróty z klawiszem grave (U+0060) i tyldą (~) można przechwytywać w preferencjach; rozpoznawane są również te znaki zapisane bezpośrednio w INI. Sesje Bash/Zsh mają jawnie ustawiony typ terminala `xterm-256color`.

[Wzorzec interfejsu na Manjaro](docs/visual-reference.md) opisuje układ ze zrzutów oryginalnego Guake, mapowanie na formularze DFM i pozostałe różnice.

Obraz tła terminala obsługuje PNG, JPEG, BMP i animowany GIF: skalowanie z zachowaniem proporcji i kadrowaniem, kafelkowanie, wyśrodkowanie i rozciąganie. Przezroczystość dotyczy domyślnego tła i obrazu, a tekst, pasek kart, scrollbar, jawne kolory tła aplikacji terminalowych i zaznaczenie pozostają nieprzezroczyste. GIF zachowuje czasy klatek, usuwanie klatek i liczbę powtórzeń; animacja jest wstrzymywana, gdy terminal jest ukryty.

Menu karty zawiera wybór Zsh, Bash, CMD i PowerShell. Każda powłoka ma własne działanie w preferencjach skrótów; domyślnie skróty są wyłączone. Są to skróty lokalne działające w terminalu Guake. Etykiety i podpowiedzi uzupełnia polski katalog portu Windows.

Pasek kart używa płaskich przycisków (`TTabControl.Style = tsFlatButtons`). Menu karty jest dostępne również na pustej części paska. Lewy klik ikony nowej karty otwiera domyślną powłokę z preferencji; prawy pokazuje bezpośredni wybór Zsh/Bash/CMD/PowerShell. Jednorazowy wybór nie zmienia ustawienia powłoki domyślnej.

Wrapper `bin/Win64/git-zsh.exe` bez parametrów otwiera Zsh w mintty. Z `--nomintty` korzysta z bieżącej konsoli; ten wariant jest podłączony pod profil `zsh` w Guake. Katalog Git SDK można przekazać przez `--git-sdk-root`, `GIT_SDK_ROOT`, a w Guake przez `windows/git-sdk-root` w INI. Domyślny katalog to `C:/git-sdk-64`. Wrapper wymaga zainstalowanego SDK z Zsh i mintty; nie zawiera dystrybucji tych programów.

Skróty mają siedem zwijanych sekcji, obsługiwanych myszą i klawiaturą. Zaznaczenie w terminalu zaczyna się od przeciągnięcia; zwykły klik nie wybiera znaku. [Aktualna tabela stanu portu](docs/port-status.md) oddziela działające funkcje od zakresu pozostałego do przeniesienia.

Preferencje ogólne pozwalają włączyć animację wysuwania/chowania i ustawić jej czas. Działają skróty kierunkowego fokusu i przesuwania granicy podziału, otwieranie URL/OSC 8 oraz wyszukiwanie zaznaczenia w WWW. Menu tray zapisuje i przywraca karty z drzewem podziałów. Odtwarzanie po starcie i autosave korzystają z pliku `.session.json` obok INI i uruchamiają nowe powłoki w zapisanych katalogach.

Historia i ekran główny są ponownie zawijane po zmianie szerokości. Segmentacja grafemów używa systemowego ICU; nie trzeba dostarczać biblioteki wraz z aplikacją. Na starszych systemach bez odpowiednich eksportów ICU działa uproszczony wariant opisany w stanie portu.

Guake działa jako pojedyncza instancja użytkownika w sesji Windows. Kolejne uruchomienie przełącza widoczność; `guake.exe --help` pokazuje dostępne polecenia CLI. Komunikacja korzysta z prywatnego Named Pipe, nie z D-Bus. Tryb `--hidden` służy m.in. autostartowi. Menu tray „Wyświetl” przełącza widoczność jak główny skrót. Ikona nie ma pojawiać się na pasku zadań ani po aktywacji terminala.

Działają powiadomienia startowe i diagnostyczne z ikoną Guake, hooki start/show, autostart HKCU oraz dzwonek BEL. `.guake.yml` może nadawać tytuł projektu, a plik poleceń JSON tworzy menu użytkownika. Zakres parsera i ograniczenia integracji opisuje [stan portu](docs/port-status.md).

Quick Open otwiera istniejący plik z numerem wiersza przez Ctrl+klik albo menu zaznaczenia. Obsługuje diagnostykę Python/pytest/GCC/Delphi/MSVC i ścieżki Windows/Git SDK. W preferencjach włącz funkcję i ustaw polecenie edytora dostępnego w Windows, np. `notepad.exe %(file_path)s` albo `code -g %(file_path)s:%(line_number)s`. Można uruchamiać edytor osobno lub wysyłać polecenie do bieżącej powłoki.

Pasek kart obsługuje opcjonalne przyciski zamykania i pogrubienie tytułu po aktywności w tle, z okresami ignorowania po utworzeniu karty i utracie fokusu. Kolory można ustawiać przez CLI (`--bgcolor`, `--fgcolor`, warianty `-current`) i przywracać z menu karty lub `--reset-colors`. Kolory paneli są zapisywane razem z sesją.

Renderer buforuje niezmienione panele i wiersze, grupuje znaki ASCII z zachowaniem przycinania do komórek i przelicza alfę bez ponownego rysowania całego tekstu. Testy zapisują pomiar kompozycji 1920×1080 do `bin/tests/composition-latency.txt` oraz sprawdzają zgodność pikseli i ponowne użycie paneli.

Emulator obsługuje programowalne tabulatory (HT, HTS, TBC, CHT, CBT i DECST8C) oraz raporty pozycji kursora względem regionu origin. [Macierz pokrycia VT](docs/vt-coverage.md) oddziela działające grupy sekwencji od pozostałych braków.

Zestawy DEC Special Graphics, ASCII i brytyjski działają w G0–G3. Emulator obsługuje SI/SO, LS2/LS3, SS2/SS3 oraz zapis i odtwarzanie atrybutów, mapowania znaków i trybów kursora przez DECSC/DECRC, CSI s/u i 1048; 1049 przywraca je po wyjściu z ekranu alternatywnego. Pełny zakres i braki pozostają w macierzy VT.

Parser VT obsługuje kontrolki C0 wewnątrz sekwencji, odrzuca przepełnione CSI/OSC w całości i rozróżnia średniki oraz dwukropki w kolorach SGR, w tym RGB `38:2::r:g:b`. Niepełne kolory nie są interpretowane jako osobne atrybuty tekstu.

Renderer obsługuje przygaszenie, ukrywanie tekstu, przekreślenie, linię nad tekstem oraz podkreślenie pojedyncze, podwójne, faliste, kropkowane i kreskowane z osobnym kolorem SGR 58/59. Dekoracje zachowują krycie przy przezroczystym tle. Conceal ukrywa glify, ale zachowuje tekst w historii i schowku.

Miganie tekstu SGR 5/6/25 działa niezależnie od kursora. Zmiana fazy odtwarza tylko widoczne wiersze z migającymi glifami lub dekoracjami; panele bez takiej treści zachowują cache. Przy ukrytym oknie/panelu animacja jest wstrzymana.

Zapytania VT obejmują DA2, stan obsługiwanych trybów DECRQM i rozmiar terminala w znakach. Tryb 1004 przekazuje fokus do procesu, a standardowy tryb 20 steruje zachowaniem LF i Enter. Szczegóły oraz pozostałe ograniczenia opisuje macierz VT.

`guake.exe --exit` całkowicie kończy działającą instancję bez dialogu potwierdzenia, zapisując sesję przy włączonym automatycznym zapisie. Gdy Guake nie działa, polecenie nie uruchamia powłoki ani nie zmienia sesji. `--quit` zachowuje dotychczasowe potwierdzenia.

Wrapper git-zsh.exe używa ikony lokalnego Zsh z Git SDK. Emulator odpowiada na DECRQSS dla SGR i marginesów oraz obsługuje klawiaturę numeryczną aplikacyjną, w tym osobny Enter i klawisze przy wyłączonym Num Lock.

Dwuklik w terminalu zaznacza słowo według `word-chars`. Środkowy przycisk wkleja ostatnie zaznaczenie terminala w bieżącym miejscu wejścia powłoki (bez Enter). Gdy aplikacja przechwytuje mysz, użyj Shift. URL i ścieżki Quick Open mogą przechodzić przez automatycznie zawinięte wiersze.

Opcja `window-refocus` przywraca fokus widocznemu terminalowi po użyciu głównego skrótu zamiast go chować. `lazy-losefocus` opóźnia chowanie po utracie fokusu o 300 ms; powrót fokusu anuluje chowanie. Dialogi aplikacji pozostają chronione przed automatycznym ukryciem terminala.

Aplikacje terminalowe mogą wybierać kształt i miganie kursora przez `DECSCUSR 0–6` oraz odczytać styl przez `DECRQSS`. Styl 0 przywraca preferencje terminala; ustawienia aplikacji nie zmieniają INI. Systemowy tryb migania używa czasu kursora Windows.

Raportowanie myszy do aplikacji terminalowych rozróżnia przeciąganie lewym, środkowym i prawym przyciskiem oraz ruch bez przycisku w trybie 1003. Shift nadal pozwala korzystać z lokalnego zaznaczania zamiast raportowania do programu. Powtórzenia ruchu w tej samej komórce są pomijane; raporty myszy nie kasują zaznaczenia i nie wymuszają przewijania na koniec historii.

Format myszy UTF-8 `1005` jest częściowo obsługiwany (do 2015, z luką C1 w testowanej ścieżce ConPTY). Klasyczny format na ConPTY ogranicza się do współrzędnych 1–95, aby nie wysyłać niejednoznacznych danych poza ASCII. SGR `1006` zachowuje większy zakres i ma pierwszeństwo, gdy oba formaty są włączone.

Programy terminalowe mogą zapisywać i przywracać tytuł okna przez `CSI 22;2 t` / `CSI 23;2 t`. Stos jest osobny dla każdej sesji, wspiera zagnieżdżenie i mieści do 64 zapisów; nie zastępuje ręcznych nazw kart.

`XTSAVE` / `XTRESTORE` zapisują i przywracają wybrane tryby prywatne, m.in. klawiaturę aplikacyjną, fokus i bracketed paste. Zakres dziewięciu obsługiwanych trybów oraz pozostałe braki opisuje [macierz VT](docs/vt-coverage.md).

Miękki reset `DECSTR` (`CSI ! p`) przywraca obsługiwane tryby i atrybuty bez usuwania treści ani historii terminala. Zachowuje pozycję, tabulatory i stos tytułów; `RIS` pozostaje twardym resetem.

Obsługiwane są `DECSCA` oraz selektywne kasowanie `DECSEL`/`DECSED` (0–2): chronione znaki pozostają na ekranie, również po reflow. Zwykłe kasowanie i nadpisywanie nadal działają; ochrona obejmuje cały szeroki znak.

Schowek obsługuje także stałe aliasy: `Ctrl+Insert` i `Ctrl+Shift+Insert` kopiują zaznaczenie, a `Shift+Insert` wkleja. Operatory klawiatury numerycznej `/`, `*`, `-`, `+`, Enter i separator dziesiętny działają w trybie zwykłym i aplikacyjnym; separator odpowiada ustawieniom Windows (np. przecinek).

Zapis sesji pobiera bieżący katalog powłoki po `cd`/`Set-Location`, a odtwarzanie uruchamia w nim nowy proces. CMD i powłoki Git SDK korzystają z odczytu katalogu procesu, PowerShell dodatkowo zgłasza lokalizację przez OSC 7 z promptu. Bash/Zsh zachowują logiczne aliasy junction, aby zapis nie zastępował np. `C:\Users\…\Documents` fizycznym katalogiem na innym dysku. Otwarte okno zachowuje swój monitor; wybór monitora według myszy następuje przy kolejnym pokazaniu.

Sesja JSON v2 przechowuje też tekst dostępnej historii i ekranu głównego. Po odtworzeniu tekst trafia do przewijania świeżej powłoki, z uwzględnieniem bieżącej szerokości i limitu historii. Nie są odtwarzane kolory, tryby VT ani pamięć procesów. Autosave reaguje również na zmiany tekstu; podczas bezczynności porównuje lekkie rewizje buforów. Starsze sesje v1 pozostają czytelne. Limit pliku sesji wynosi 64 MiB w UTF-8; przekroczenie limitu zgłasza błąd zamiast zapisywać nieodtwarzalny plik.

Wejście terminala obsługuje `Alt+<znak>` (`WM_SYSCHAR`), `Shift+Tab` bez dodatkowego znaku tabulacji, `Ctrl+Space` (`NUL`) oraz ustawienie `compat-delete`, a przed wysłaniem wpisanych znaków odpowiada na oczekujące zapytania VT z ConPTY. Aktywacja okna, kliknięcia paska kart, zamknięcie dialogów, skrót `show-focus` oraz polecenia drugiej instancji CLI zachowują fokus na aktywnym terminalu.
