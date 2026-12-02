# Stan portu Guake dla Windows

Stan kodu na 2 grudnia 2026, wersja 1.0.69.102. Punkt odniesienia: lokalny `../guake`, rewizja `0911ddfe25a0c4019d2516b90982854d192e91cd`, oraz [zrzuty Manjaro](visual-reference.md). [Inwentarz źródłowy](guake-contract.json) opisuje oryginał, nie zakres ukończonego portu. Pełna zgodność funkcjonalna i wizualna pozostaje do osiągnięcia.

Wersja 1.0.69.102 przenosi instalację przygotowanej aktualizacji z zamykania na uruchamianie Guake: przy włączonej opcji `general/auto-update` startująca instancja główna wyszukuje najnowszą gotową paczkę w `%LOCALAPPDATA%/Guake/Updates/` dla swojego katalogu (`TGuakeUpdater.FindPendingStage`), uruchamia instalator z parametrem `-RelaunchExecutable` i listą oryginalnych argumentów (`relaunch.json`), a sama kończy działanie przed startem GUI. Instalator czeka na zwolnienie starego procesu, podmienia pliki (z rollbackiem i znacznikiem `failed.txt` przy błędzie) i uruchamia już nową wersję Guake. Zamykanie programu nie instaluje już aktualizacji. Zaktualizowano etykiety preferencji, komunikaty i tłumaczenia `pl.po`/`pl.json`.

Wersja 1.0.68.101 dodaje opcjonalne autoupdate (`general/auto-update`, domyślnie false), kontrolkę DFM w „Ogólne” i polskie tłumaczenia. Osobny ukryty proces PowerShell sprawdza GitHub REST `releases/latest`, numerycznie porównuje stabilne wydanie i przygotowuje paczkę Win64. Sieć ma ograniczenia czasowe, a nadzorca VCL kończy sprawdzanie po trzech minutach. Weryfikowane są źródło, SHA-256 z GitHub, rozmiar, ścieżki ZIP, komplet EXE/PDB i wersje Win64. Instalator czeka na zakończenie Guake po obsłudze zapisu sesji, atomowo podmienia pojedyncze pliki i przy błędzie odtwarza kopie. Nie nadpisuje INI ani sesji i nie uruchamia ponownie aplikacji. Wyłączenie opcji anuluje pobieranie oraz oczekującą instalację; chroniony folder może wymagać UAC. Logi i kopie są w `%LOCALAPPDATA%/Guake/Updates/`. `Guake-Update.ps1` trafia do wyników IDE/MSBuild i paczki. Testy DUnitX obejmują wersje, odrzucanie źródeł i hashy, walidację ZIP, zachowanie danych, rollback oraz rzeczywiste oczekiwanie na proces. Osobna próba pobrała publiczną paczkę 1.0.67.100 i zweryfikowała ją bez uruchamiania instalacji. [Opis wydania](release-notes-1.0.68.101.md).

Weryfikacja 1.0.68.101: **217/217 DUnitX, bez wycieków**; sześć scenariuszy aktualizacji zaliczono również osobno po sprawdzeniu kolejności podmiany głównego EXE i cofania zmian przy zablokowanym pliku. Pięć projektów Debug oraz aplikację z wrapperami Release skompilowano z MAP/PDB. Walidacja XMLDoc, projektów i kodowania plików bez błędów.

Weryfikacja 1.0.67.100: **211/211 automatycznych testów DUnitX i 2/2 prób InteractiveUAC, bez wycieków**. Próby UAC potwierdzają nową kartę w tym samym HWND przy niepodniesionym oknie i zwykłej karcie oraz `sudo -s` z wysokim tokenem w istniejącym ConPTY. Osobna próba `sudo powershell.exe` potwierdza przekierowany stdout bez sekwencji czyszczenia ekranu i kod zakończenia 37. Pięć projektów Win64 Debug oraz aplikacja z oboma wrapperami Release budują się z MAP/PDB. Walidacja projektów, XMLDoc i formattera nie zgłasza błędów. W ograniczonym środowisku testowym scenariusze fokusu i autostartu wymagały powtórzenia z dostępem do pulpitu i rejestru; pełny przebieg z tym dostępem przeszedł.

## Co działa, a co jeszcze wymaga implementacji

Wersja 1.0.67.100 dodaje submenu czterech powłok „Nowa karta jako administrator” obok zwykłego wyboru powłoki oraz w popup przycisku nowej karty. UAC uruchamia pomocnika pojedynczej sesji; karta pozostaje w niepodniesionym oknie i jest oznaczona `[Administrator]`. Potoki wejścia, wyjścia i sterowania są lokalne, ograniczone do SID bieżącego konta i uwierzytelniają PID partnera; klient dodatkowo sprawdza podniesiony token pomocnika. Zamknięcie klienta kończy zadanie procesów, a odmowa UAC nie dodaje karty. Odtworzenie karty administratora ponownie wymaga UAC. Osobny wrapper `Src/Launchers/sudo.dproj` zapewnia `sudo.exe program [argumenty]` i `sudo.exe -s` w bieżącym terminalu; cytowanie Windows zachowuje pełne argv, kod zakończenia i Unicode. Błędy sudo są logowane z pierwotnym stosem. Testy automatyczne nie akceptują UAC; osobna kategoria `InteractiveUAC` sprawdza rzeczywiste podniesienie, zachowanie HWND i zwykłej karty.

`sudo` dołącza podniesione polecenie do istniejącej konsoli i zachowuje osobne przekierowania stdin/stdout/stderr; nie tworzy zagnieżdżonego ConPTY i nie czyści wcześniejszego tekstu terminala. Testy obejmują pełne argv z pustymi wartościami, Unicode, cudzysłowami, końcowymi ukośnikami i dosłownym `$*`, a także anulowanie UAC, kod zakończenia, katalog, środowisko i odrzucenie niewłaściwego PID. Nowe sesje otrzymują katalog Guake w `PATH`, dzięki czemu wrapper jest dostępny również po zmianie katalogu. [Opis wydania](release-notes-1.0.67.100.md).

Wersja 1.0.66.99 zachowuje logiczne ścieżki Bash/Zsh przy zmianie katalogu i odtwarzaniu sesji przez junction. Fizyczne ścieżki starszych zapisów są mapowane na istniejące aliasy folderów profilu, w tym `Documents`. Zapis v2 przechowuje tekst dostępnej historii i ekranu głównego; import uwzględnia aktualny limit przewijania, nie wykonuje kontrolek VT i pozostawia nowy proces z pustym ekranem. Autosave wykrywa również zmiany samego tekstu na podstawie rewizji buforów. Testy obejmują rzeczywiste Bash/Zsh, zapis `$PWD` przed i po odtworzeniu, limit historii, ekran alternatywny, Unicode, odczyt v1 i zapis v2 oraz autosave bez zmiany układu. Wynik: **201/201 DUnitX, bez wycieków**; formatter i walidacja XMLDoc oraz projektów bez błędów.

| Obszar | Zaimplementowano | Pozostało |
| --- | --- | --- |
| Terminal | Osobny proces ConPTY dla każdej sesji; asynchroniczne I/O, zmiana rozmiaru, zamykanie procesów, katalog i środowisko | Dalsze testy długich sesji i programów pełnoekranowych |
| Emulator VT | Przyrostowe UTF-8/CSI/OSC, REP, DECALN i DA3, kolory ANSI/256/RGB, kursor, historia, alternatywny ekran, region przewijania, odpowiedzi urządzenia, bracketed paste, raportowanie myszy, reflow historii, klastry ICU, programowalne tabulatory, raporty kursora względem regionu, DEC Special Graphics, zapis stanu kursora, C0 w sekwencjach, podparametry kolorów SGR, faint/conceal/strike/overline i pięć stylów podkreślenia z kolorem i miganie tekstu SGR 5/6/25 | Pełne pokrycie sekwencji VTE/xterm według [macierzy VT](vt-coverage.md), dalsze testy reflow i segmentacji grafemów |
| Powłoki | CMD, PowerShell, Bash i Zsh z Git SDK; cztery osobne skróty/menu; Zsh przez `git-zsh.exe --nomintty` | Weryfikacja szerszego zestawu konfiguracji użytkowników i instalacji SDK |
| Karty i podziały | Tworzenie, zamykanie, zmiana nazw, kolejność, wybór po identyfikatorze, podziały poziome/pionowe oraz fokus myszą i kierunkowo, przesuwanie granic podziałów, kolory paneli/kart i reset, przyciski zamykania, aktywność z okresami ignorowania | Dalsze testy potwierdzeń zamykania i rozpoznawania procesów potomnych |
| Widok terminala | Palety, font, kursor sterowany preferencjami i DECSCUSR, obrazy PNG/JPEG/BMP/animowany GIF, przezroczystość samego tła, cztery układy tła, przewijanie, zaznaczenie przeciągnięciem, słowo po dwukliku zgodnie z word-chars, wklejanie zaznaczenia kółkiem, schowek i zapis tekstu | Pełna zgodność renderowania i układu grafemów z VTE oraz dalsze porównania wizualne |
| Okno główne | Refocus widocznego okna, lazy hide 300 ms z ochroną własnych dialogów, animacja wysuwania/chowania z regulacją czasu, geometria, monitor, zawsze na wierzchu, fullscreen, tray, płaski pasek kart u góry/dołu, osobne menu kart/terminala/powłok | Testy przejść fokusu z IME i zmianą pulpitu, zestawy kart obszarów roboczych i zgodność wizualna ze wzorcem |
| Skróty | Globalne i lokalne, grave/tylda, konflikty, siedem zwijanych grup; akcje WWW/URL i kierunkowe podziały | Dalsza macierz pozostałych akcji i integracji |
| Preferencje | Dziewięć stron DFM, zapis od razu z walidacją i rollbackiem, zależności kontrolek, przewijanie myszą, edycja skrótów | Podłączenie efektów wszystkich przeniesionych ustawień; obecność pola i zapis INI nie oznaczają pełnej obsługi funkcji |
| Konfiguracja | Osobna klasa TMemIniFile, hierarchiczne rekordy, 130 kluczy Guake, cztery klucze powłok Windows i dwie opcje animacji, zachowanie nieznanych kluczy; tytuł projektu z `.guake.yml` i menu poleceń JSON | Pełny parser YAML poza obsługiwanymi skalarnymi tytułami i pozostałe efekty ustawień |
| Sesje | JSON v2 z tekstem historii i ekranu głównego; odczyt v1; zapis i przywracanie kart, aktywnej karty/panelu, profili, logicznych katalogów Git SDK, kolorów sesji i proporcji drzewa; menu ręczne, autosave także po zmianie tekstu i odtwarzanie po starcie; atomowy zapis i transakcyjne wczytanie | Procesy nie są wznawiane; migawka tekstu nie zachowuje atrybutów komórek ani trybów VT |
| Wyszukiwanie | Tekst/regex, kierunek, wielkość liter, zawijanie; kodowane zapytania WWW i URL tekstowe/OSC 8 pod kursorem | Dalsze formaty odnośników i porównania z VTE |
| Integracje systemowe | Prywatne Named Pipes, ACL bieżącego użytkownika, blokada klientów zdalnych, pojedyncza instancja na sesję logowania, CLI, autostart HKCU, hooki start/show, powiadomienia i dzwonek | Pozostałe opcje CLI oryginału, zapytania o stan i długotrwałe testy integracji |
| Quick Open | Ctrl+klik i menu zaznaczenia, istniejące pliki, traceback/pytest/GCC/Delphi/MSVC, wiersz i kolumna, ścieżki Windows/Git SDK, edytor osobno lub w bieżącej powłoce | Dalsze formaty diagnostyki i testy integracji edytorów |
| Lokalizacja | Vendor i18n, 26 źródłowych PO, odtwarzalny import i uzupełnienia polskiego PO; aplikacja ładuje polski katalog | Wybór języka w aplikacji, przegląd wszystkich komunikatów i brakujących tłumaczeń innych języków |
| Diagnostyka | Vendor stacktrace, stack frames, szczegółowe MAP i osobne PDB; logger używa Exception.StackTrace i chroni pierwotny wyjątek | Pełne scentralizowanie obsługi wyjątków we wszystkich zdarzeniach i długotrwałe testy awarii |
| O programie i dialogi | Autorzy/GPL wysuwani od dołu, zmiana nazwy, potwierdzenie zamknięcia, zapis tekstu | Dalsze porównanie wizualne i zachowania dialogów z oryginałem |

## Bieżące poprawki

Aktualizacja scrollbara najpierw zeruje poprzedni PageSize, potem zmienia zakres i przywraca nowy rozmiar strony. Eliminuje to konkretny wyjątek VCL `SScrollBarRange` po zmniejszeniu terminala/fullscreen. Test wykonuje 15 cykli i sprawdza parametry przewijania. Zgłoszony późniejszy Runtime error 231 nie został niezależnie odtworzony; poprawka usuwa źródło powtarzających się wyjątków scrollbara.

UpdateLayeredWindow składa okno z alfą dla każdego piksela. Regulacja obejmuje wyłącznie domyślne tło terminala i obraz; tekst, zaznaczenie, jawne tła SGR oraz kontrolki pozostają nieprzezroczyste. Antyaliasing tekstu wykorzystuje maskę pokrycia i premultiplikowane ARGB, bez stałej alfy całego okna. Przy ustawieniu 0% nieprzezroczystości tło zachowuje alfę 1/255, aby Windows nadal kierował kliknięcia do terminala. Przy 100% używany jest zwykły widok VCL. Testy pikseli i cykli fullscreen nie zastępują obserwacji na pulpicie użytkownika.

Pojedynczy klik tylko aktywuje terminal i usuwa stare zaznaczenie. Dopiero ruch przekraczający systemowy próg przeciągania rozpoczyna zaznaczenie; kopiowanie po zaznaczeniu nie kopiuje znaku po zwykłym kliknięciu. Dwuklik nadal zaznacza słowo.

Grupy skrótów odpowiadają HOTKEYS z `prefs.py`: Ogólne, Zarządzanie kartami, Zarządzanie podziałem, Nawigacja, Wygląd, Schowek i Dodatkowe funkcje. Klik nagłówka lub Enter/Spacja zwija/rozwija; strzałki lewo/prawo zamykają/otwierają grupę. Klik działania rozpoczyna przechwytywanie. Mapowanie wierszy zachowuje tożsamość ustawienia po zwinięciu innych kategorii.

## Wrapper Git Zsh

Projekt `Src/Launchers/git-zsh.dproj` buduje `bin/Win64/git-zsh.exe` i pasujące PDB. Bez parametrów uruchamia `usr/bin/mintty.exe` z `zsh --login -i`. `--nomintty` uruchamia Zsh w odziedziczonej konsoli/ConPTY i przekazuje kod zakończenia. Dalsze argumenty trafiają do Zsh z zachowaniem cytowania Windows.

Katalog SDK: `--git-sdk-root <katalog>`, następnie `GIT_SDK_ROOT`, katalog wrappera zawierający `usr/bin/zsh.exe`, a ostatecznie `C:/git-sdk-64`. Wrapper ustawia MSYSTEM=MINGW64, MSYS2_PATH_TYPE=inherit, CHERE_INVOKING=1, TERM=xterm-256color, COLORTERM=truecolor, PATH Git SDK oraz HOME, jeśli go brak. Nie zmienia katalogu roboczego. W Guake profil `zsh` używa wrappera obok EXE i katalogu `windows/git-sdk-root` z INI; preferencja powłoki logowania nadal działa. Wrapper i PDB są częścią pakietu.

## Mapa źródeł

| Źródło Guake | Port Delphi |
| --- | --- |
| org.guake.gschema.xml | Src/Settings/Guake.Settings.pas |
| prefs.glade, prefs.py | Src/Forms/frmPreferencesU.pas/.dfm |
| guake.glade, część guake_app.py | Src/Forms/frmMainU.pas/.dfm |
| terminal.py, boxes.py, notebook.py — część działania | Src/Terminal i Src/Frames |
| about.glade, about.py | Src/Forms/frmAboutU.pas/.dfm |
| search.glade | Src/Forms/frmSearchU.pas/.dfm |
| dialogs.py | Src/Forms/frmRenameU, frmConfirmU oraz Src/DataModules/dmDialogsU |
| palety i pixmapy | Src/Appearance, Src/Resources |

To mapa odpowiedzialności, nie deklaracja przeniesienia całych modułów Python. Bieżąca kolejność: kolejne grupy z macierzy VT, renderowanie, zachowanie okna i pozostałe efekty ustawień. Integracje wykonane w bieżącym etapie opisano poniżej.

## Budowanie i weryfikacja

Pięć projektów Win64: aplikacja, wrappery Git Zsh i sudo, DUnitX oraz podgląd formularzy. DPROJ mają Base jako wspólne opcje oraz Debug/Release. Standardowe PreBuildEvent/PostBuildEvent przygotowują niestandardowe RC, oba wrappery, PDB i lokalizacje zarówno dla IDE, jak i bezpośredniego MSBuild; brak BeforeTargets/AfterTargets i podwójnych importów CodeGear. Katalogi wyjściowe i DCU są osobne dla projektów oraz konfiguracji. VersionInfo i manifest generuje MSBuild; RES nie są śledzone. StackTrace jest pierwszy w DPR, PDB powstają bez modyfikowania EXE przez map2pdb. Check-Projects.py sprawdza konfiguracje, wspólne opcje, importy i zgodność DPR z DCCReference. Wszystkie projekty i grupa przechodzą starszy parser Microsoft.Build.BuildEngine. Bezpośredni build aplikacji do osobnego katalogu przygotował EXE, wrapper, PDB i lokalizacje bez Test.ps1. Kliknięcie Build i ponowny zapis w IDE pozostają niezweryfikowane: natywny pomocnik automatyzacji pulpitu jest niedostępny.

Wersjonowanie jest jawne: `Src/Tools/Update-Version.ps1 -Part Build` raz na przebieg prac, `-Part Release` przed commitem. Wszystkie pięć projektów ma tę samą wersję, major/minor pozostają 1.0, build nie jest resetowany. `Src/Tools/Test.ps1` i zwykły build nie zmieniają wersji. Grupa IDE oraz pre-build aplikacji budują oba wrappery; paczka zawiera trzy pary EXE/PDB.

Raport DUnitX: `bin/tests/test-results.xml`; podglądy: `bin/tests/preferences-preview/` i `bin/tests/terminal-preview.png`. Weryfikacja 1.0.10.45: 62/62 testy DUnitX, cztery projekty Win64 Debug, aplikacja i wrapper Win64 Release, osobne PDB oraz kontrola niezmienności DPROJ podczas budowania. Dodatkowa próba uruchomiła rzeczywiste mintty i potwierdziła środowisko MINGW64/xterm-256color. Sprawdzono podgląd strony skrótów. Pakiet: `bin/guake-1.0.10.45-Win64.zip`.

## Animacja, akcje i sesje — 1.0.11.46

`General.DropDownAnimation` i `General.DropDownAnimationDuration` mają kontrolki preferencji i zapis INI (`general/drop-down-animation`, `general/drop-down-animation-duration`). Domyślnie animacja trwa 180 ms; zakres 0–2000 ms, 0 wyłącza efekt. Timer przesuwa i przycina okno przy wybranej krawędzi bez zmiany rozmiaru ConPTY. Powtórny skrót odwraca ruch. Fullscreen korzysta z natychmiastowego pokazywania/chowania.

Kierunkowe przełączanie paneli wykorzystuje geometrię drzewa. Przesuwanie najbliższej granicy zmienia proporcję o 5 punktów w zakresie 10–90%. Ręczne przesunięcie splittera trafia do modelu i zapisu sesji. URL tekstowy i OSC 8 jest otwierany przez domyślną aplikację Windows; obsługiwane schematy to HTTP(S), FTP(S) i mailto. Wyszukiwanie zaznaczenia koduje zapytanie i korzysta z wybranego silnika lub adresu własnego.

Plik `.session.json` obok INI zawiera opis ponownego uruchomienia powłok, nie ich pamięć ani zadania. Od 1.0.66.99 zapis JSON v2 obejmuje też tekst historii i ekranu głównego, odtwarzany jako przewijanie świeżego procesu z bieżącą szerokością i limitem historii. Kontrolki ESC/C0/C1 nie są wykonywane podczas importu tekstu. Format v1 pozostaje czytelny. Odtwarzanie buduje osobne drzewo, więc błąd JSON lub startu procesu zachowuje dotychczasowe sesje. Limity: 64 MiB UTF-8, 64 karty, 128 paneli, głębokość 64. Autosave porównuje układ i rewizje buforów co sekundę; pełny tekst serializuje dopiero przy zmianie. Błąd zatrzymuje ponawianie do ręcznego zapisu. Uszkodzony plik przy starcie nie jest automatycznie nadpisywany.

Weryfikacja etapu: 65 testów DUnitX, w tym animacja przy obu krawędziach, odwracanie ruchu, URL/OSC 8, kodowanie WWW, geometria nawigacji oraz zapis/odtworzenie mieszanego drzewa z aktywnymi panelami. Pozostałe pozycje tabeli nadal wymagają pracy.

## Reflow i grafemy — 1.0.12.46

Zawinięcia automatyczne są odróżniane od jawnych końców linii. Zmiana rozmiaru przebudowuje logiczne linie historii i ekranu głównego, zachowując atrybuty komórek, odnośniki, szerokie znaki i położenie kursora. Ekran alternatywny zachowuje charakter siatki. Kopiowanie łączy zawinięcia automatyczne i zachowuje jawne nowe linie; odstęp pozostawiony przed szerokim znakiem na granicy wiersza nie trafia do tekstu.

`Guake.Unicode` korzysta z silnika podziału znaków systemowego `icu.dll`, ładowanego wyłącznie z katalogu Windows. Wersja reguł Unicode jest wersją ICU dostarczoną z systemem. Starszy system bez tych eksportów zachowuje uproszczoną obsługę znaków łączących; nie zapewnia wtedy pełnej segmentacji UAX #29. Klaster ma limit ochronny 4096 jednostek UTF-16. Nie jest to jeszcze potwierdzenie pełnej zgodności renderowania z VTE.

Weryfikacja: 67/67 testów DUnitX, w tym grafemy podawane po pojedynczym bajcie UTF-8 (rodzina ZWJ, flagi, keycap, odcień skóry i znak łączący), wielokrotne zwężanie/poszerzanie historii, zachowanie SGR i kursora oraz powrót z ekranu alternatywnego. Pozostałe sekwencje VTE/xterm i integracje z listy pozostają w toku.

## Integracje systemowe i tray — 1.0.13.47

Potok `\\.\pipe\Guake.Windows.<SID>.<sesja>` i mutex `Local` identyfikują użytkownika oraz sesję logowania. DACL dopuszcza tylko bieżący SID, serwer używa PIPE_REJECT_REMOTE_CLIENTS, a klient sprawdza SID procesu serwera. Protokół przenosi UTF-8 z prefiksem długości, ograniczeniem 64 KiB i kolejką 64 poleceń. Potwierdzenie oznacza przyjęcie do kolejki UI; błędy wykonania trafiają do logu i powiadomienia. Zamykanie anuluje oczekujące operacje overlapped, również przy bezczynnym kliencie. Opcja `--instance` izoluje przestrzeń poleceń, m.in. w testach; domyślna instancja pozostaje pojedyncza.

CLI obejmuje pokazywanie/chowanie/przełączanie, karty i wybór powłoki, podziały, wykonanie tekstu w aktywnej powłoce, zmianę i wybór karty, zapis/odtworzenie sesji, fullscreen, preferencje, informacje i zakończenie. `--help` podaje obsługiwany zakres; nieobsługiwana opcja zwraca błąd. Cytowanie przechodzi przez CommandLineToArgvW. Ponowne uruchomienie bez poleceń przełącza widoczność, a `--hidden` pozostawia terminal schowany. Pozostałe opcje oryginalnego CLI i zapytania zwrotne nie są jeszcze przeniesione.

Autostart jest wartością Guake w HKCU Run, z cytowaną ścieżką EXE i `--hidden`. Hook startowy i hook show są uruchamiane asynchronicznie przez CMD bez dodatkowej konsoli. Przywracanie po starcie i menu zapisu/odtworzenia są teraz objęte testem całej ścieżki startowej okna, nie tylko samego kontrolera. Uszkodzony plik sesji pozostaje nienadpisany.

Powiadomienia obejmują start z nazwą głównego skrótu, ręczne przywrócenie kart, uszkodzony plik sesji, konflikt skrótu i błąd polecenia IPC. Są lokalizowane i kolejkowane; native Shell_NotifyIcon używa ikony Guake, a klik aktywuje terminal. Zestaw kontroluje opcja powiadomień, a komunikat o odtworzeniu także osobna opcja restore-tabs-notify. Focus Assist i ustawienia Windows mogą ograniczyć ich widoczność. Dzwonek BEL jest konsumowany raz przez sesję i podlega ustawieniu dźwięku.

Menu tray „Wyświetl” jest przełącznikiem widoczności, wspólnym z głównym skrótem. Terminal oraz pomocniczy HWND aplikacji VCL mają WS_EX_TOOLWINDOW i nie mają WS_EX_APPWINDOW, także po odtworzeniu uchwytu. Aplikacja ma pozostawać wyłącznie w trayu — nigdy na pasku zadań.

`.guake.yml` dostarcza znany z tej rewizji Guake klucz title: skalary zwykłe, cytowane, blokowe i obiekt JSON. Tagi, konstruktory i aliasy nie są wykonywane; pełny ogólny parser YAML nie jest deklarowany. Odczyt UTF-8 ma limit 64 KiB i odświeża się co sekundę. Plik poleceń zachowuje schemat customcommands.py: menu/description/items/cmd; podmenu są budowane z danych, a polecenie trafia do powłoki dopiero po kliknięciu. Limit pliku to 1 MiB, 1000 pozycji i głębokość 16.

Weryfikacja: 74/74 scenariusze DUnitX obejmujące także prywatny transport, odrzucenie klienta anonimowego, limit kolejki, przerwanie bezczynnego połączenia, osobny EXE CLI z polskimi znakami i cudzysłowami, izolowany klucz HKCU, hook, BEL, tytuł YAML i faktyczne wykonanie polecenia z menu. Testy natywnych uprawnień wymagają zwykłego tokenu użytkownika; ograniczony sandbox blokuje zapis testowego klucza rejestru.

## Projekty Delphi — 1.0.13.47

Przywrócono wspólne opcje Base, dziedziczenie Debug/Release dla Win64, pojedynczy import CodeGear oraz standardowe zdarzenia budowania. Grupa zachowuje identyfikator projektu i zależność aplikacji od wrappera. Bezpośredni Build aplikacji Debug i grupy Release przygotował EXE, PDB, wrapper i katalogi lokalizacji bez skryptu testowego. Test.ps1 nie kopiuje już brakujących zależności; uruchamia kontrolę projektu i 74 scenariusze DUnitX. Potwierdzono niezmienność DPROJ oraz wersji 1.0.13.47 podczas budowania. Osobny test chroni styl TOOLWINDOW przed zmianą przez VCL. Weryfikacja graficzna Build i ponownego zapisu projektu w IDE pozostaje do wykonania z powodu niedostępnego pomocnika pulpitu.

## Tło terminala — 1.0.14.48

Kompozycja ARGB obejmuje wszystkie widoczne panele i zachowuje nieprzezroczysty pasek kart oraz scrollbar. Bitmapa jest aktualizowana po zmianie danych, zaznaczenia, kursora, geometrii lub klatki GIF-a, a nie bezwarunkowo podczas bezczynności. GIF korzysta z istniejącego timera ramki, obsługuje czasy klatek z minimum 20 ms, częściowe klatki, disposal i skończone lub nieskończone powtórzenia. Brak rozszerzenia pętli oznacza pojedyncze odtworzenie. Ukrycie okna wstrzymuje animację; zmiana obrazu lub palety odtwarza cache. Dla ochrony UI pojedynczy krok wykonuje najwyżej 32 przejścia klatek. Semantyka powtórzeń Netscape uwzględnia pierwsze odtworzenie, zgodnie z [analizą implementacji WebKit](https://bugs.webkit.org/show_bug.cgi?id=39857).

Weryfikacja etapu: 78 scenariuszy DUnitX, w tym wartości premultiplikowanej alfy, krycie tekstu i jawnego tła SGR, rysowanie natywnych zakładek, zmiana 0/40/100%, fullscreen oraz opóźnienia, disposal, przesunięcia klatek i skończone powtórzenia GIF-a. Zapisany podgląd `bin/tests/terminal-alpha-preview.png` służy do kontroli zawartości kompozycji; sama przezroczystość jest sprawdzana w bitmapie ARGB, ponieważ ten podgląd PNG zapisuje RGB. Nie deklarujemy jeszcze pełnej zgodności renderowania z VTE ani weryfikacji na pulpicie użytkownika.

## Quick Open — 1.0.15.48

Ctrl+klik rozpoznaje plik przed przekazaniem zdarzenia do programu w terminalu; obsłużony klik nie wysyła dodatkowego raportu myszy. Menu terminala korzysta z zaznaczenia lub zapamiętanego celu pod kursorem. Plik musi istnieć; względne ścieżki są rozwiązywane względem znanego katalogu sesji. Obsługiwane są cytowane ścieżki, file:line[:column], traceback Pythona, funkcje pytest oraz format path(line,column) z Delphi/MSVC. Ścieżki /c/... są mapowane na dysk Windows, a /usr/... na Git SDK.

Polecenie edytora zastępuje %(file_path)s i %(line_number)s; port dodaje %(column_number)s. Ścieżki są cytowane dla CMD, PowerShell albo Bash/Zsh i uwzględniają istniejące cudzysłowy w szablonie. Uruchomienie osobno korzysta z CMD bez dodatkowego okna konsoli; tryb bieżącego terminala wysyła polecenie do aktywnej powłoki. Należy skonfigurować edytor dostępny w Windows, np. notepad.exe %(file_path)s lub code -g %(file_path)s:%(line_number)s. Domyślna wartość gedit ze źródłowego schematu pozostaje zachowana, podobnie jak domyślne wyłączenie funkcji.

Parser ogranicza tekst do 8192 jednostek UTF-16, a odczyt źródła przy wyszukiwaniu funkcji pytest do 8 MiB. Nie otwiera nieistniejących plików i nie wznawia pracy procesów. Od wersji 1.0.24.57 rozpoznawanie pod kursorem łączy automatycznie zawinięte wiersze; jawne końce linii pozostają granicą. Ścieżki względne korzystają z bieżącego katalogu sesji; od 1.0.63.96 jest on odświeżany z procesu Win64 i przez OSC 7 PowerShella. Dodano polski komunikat błędu otwierania pliku.

Weryfikacja Quick Open: 80/80 testów DUnitX, cztery projekty Debug i grupa Release. Scenariusze sprawdzają numery wierszy i kolumn, pytest, ścieżki ze spacjami i polskimi znakami, mapowanie Git SDK, cytowanie dla czterech powłok, kliknięcie i menu zaznaczenia oraz rzeczywiste wykonanie polecenia w bieżącej powłoce i osobnym procesie. Poprawiono też granice rozpoznawania URL: indeks TMatch w Delphi 10.2 jest liczony od 1, a indeks komórki od 0. Build nie zmienił wersji 1.0.15.48.

## Reakcja terminala i karty — 1.0.16.49

Usunięto regresję kompozycji: poprzednia ścieżka rasteryzowała terminal trzykrotnie, wykonywała dzielenia dla kanałów każdego piksela i przeliczała format alfy gotowego obrazu przed jego nadpisaniem. Obecnie pobiera wskaźniki DIB raz, korzysta z tablic współczynników, pomija puste komórki, grupuje sąsiednie ASCII o tych samych atrybutach i buforuje wynik każdego panelu i odtwarza tylko zmienione wiersze. Przycinanie partii ASCII zachowuje granice komórek, a porównanie pikseli sprawdza zgodność z rysowaniem pojedynczych znaków. Niezmieniony panel nie jest ponownie rasteryzowany. Zmiana wyjścia powłoki aktualizuje widok w tym samym cyklu odczytu, zamiast czekać na dodatkowy timer 100 ms; nie odświeża też niezmienionych tytułów kart. Gorąca pętla pikseli jest optymalizowana również w Debug, ze stack frames i symbolami.

Osobny pomiar Debug, Consolas, 1920×1080: przed poprawką 492,132 ms dla krótkiego wiersza i 500,484 ms dla pełnego ekranu ASCII; po końcowej poprawce 14,701 ms i 15,356 ms. To koszt kompozycji bitmapy, nie pomiar całego czasu od klawisza do echa ConPTY. Wynik zależy od sprzętu, fontu i zawartości; pełne pokrycie renderowania Unicode i VTE nadal wymaga pracy. Raport pomiaru: bin/tests/composition-latency.txt.

Przyciski zamykania zależą od tab-close-buttons i respektują potwierdzenie zamknięcia. Obsługa odracza zmianę drzewa do zakończenia natywnego zdarzenia myszy i identyfikuje kartę po UUID. Pasek używa natywnego motywu płaskich przycisków; aktywność pogrubia tytuł. Kontroler ignoruje wyjście podczas okresu po utworzeniu karty i po utracie fokusu, czyści oznaczenie po wyborze karty i po wyłączeniu funkcji.

CLI obsługuje --bgcolor, --fgcolor, --bgcolor-current, --fgcolor-current, --reset-colors i --reset-colors-current. Kolory RGB mają 3, 6, 9 lub 12 cyfr szesnastkowych, z opcjonalnym #. Ustawienie bez -current obejmuje panele bieżącej karty; reset bez -current obejmuje wszystkie sesje, zgodnie z oryginałem. Menu karty resetuje tylko jej panele. Opcjonalne pola custom-foreground/custom-background w zapisie sesji v1 zachowują zgodność ze starszymi plikami bez tych pól; wadliwe wartości nie zastępują działających sesji.

Weryfikacja etapu obejmuje 86 scenariuszy DUnitX: zgodność pikseli ASCII, wymazanie jednego wiersza bez zmiany sąsiednich, odtwarzanie tylko zmienionego wiersza i ponowne użycie drugiego panelu, alfa i GIF, zachowanie zamykania kart, kolory i ich trwałość, okresy ignorowania aktywności oraz dotychczasowe integracje. Natywne elementy kart są jawnie uwzględniane w kompozycji WM_PRINTCLIENT; test sprawdza obecność krzyżyka w bitmapie. Osobne pakiety nadal zawierają pasujące EXE/PDB.

Końcowa weryfikacja 1.0.16.49: 86/86 testów DUnitX, projekty Win64 Debug i grupa Release, niezmienność DPROJ podczas budowania oraz kontrola zgodności DPR/DCCReference. Dodatkowe asercje obejmują ekran alternatywny po utworzeniu historii oraz widoczność napisów i krzyżyków kart w kompozycji. Sprawdzono podgląd paska kart. Pakiet: bin/guake-1.0.16.49-Win64.zip. Przed uruchomieniem nowego pakietu należy zakończyć poprzednią instancję z trayu; ponowne uruchomienie przy działającej instancji jedynie przekazuje jej polecenie przez Named Pipes.

## Tabulatory i rozróżnianie CSI — 1.0.17.50

Tabulatory mają własny stan: HT przechodzi do następnego przystanku, ESC H ustawia przystanek w bieżącej kolumnie, CSI g usuwa bieżący, CSI 3 g usuwa wszystkie, CSI I / CSI Z przesuwa w przód / wstecz o zadaną liczbę przystanków. CSI ? 5 W i reset terminala przywracają przystanki co osiem kolumn, począwszy od dziewiątej. Zwężenie nie usuwa zapamiętanych przystanków; nowe kolumny poza dotychczasowym zakresem otrzymują domyślne. Ruch zatrzymuje się na krawędzi i nie dopisuje spacji do bufora.

Parser nie utożsamia już nieobsługiwanych prefiksów i bajtów pośrednich CSI ze zwykłym ruchem lub kasowaniem. Przykładowo CSI SP A nie wykonuje CUU, a CSI ? 2 J nie kasuje całego ekranu jak zwykłe ED. Nie oznacza to implementacji selective erase ani przesuwania kolumn. CPR oraz DECXCPR zachowują różne prefiksy odpowiedzi i pozycję wiersza względem regionu w trybie origin.

[Macierz VT](vt-coverage.md) opisuje faktyczny zakres parsera i następne grupy do przeniesienia. Pozostałe obszary z tabeli nadal wymagają implementacji; przywracanie sesji pozostaje ponownym uruchomieniem powłok, bez wznowienia pamięci procesów.

Weryfikacja 1.0.17.50: formatter bez błędów, 90/90 scenariuszy DUnitX z raportem XML, cztery projekty Win64 Debug i aplikacja z wrapperem Release, zgodność DPR/DCCReference oraz niezmienność DPROJ podczas Test.ps1. Cztery nowe scenariusze obejmują tabulatory, resize/reset, odrzucanie nieobsługiwanych wariantów CSI i raporty kursora w regionie. Test autostartu używa izolowanego HKCU i wymaga uruchomienia poza ograniczonym sandboxem. Pakiet: bin/guake-1.0.17.50-Win64.zip.

## Zestawy znaków i stan kursora — 1.0.18.51

Emulator obsługuje DEC Special Graphics, ASCII i brytyjski zestaw znaków w G0–G3, wybór GL przez SI/SO i LS2/LS3 oraz pojedyncze przełączenie SS2/SS3. Ramki są przechowywane jako Unicode; mapowanie nie zmienia polskich znaków ani emoji. Sekwencje wyboru zestawu zachowują stan pomiędzy odczytami. CAN/SUB anuluje niekompletną sekwencję.

ESC 7/8, CSI s/u i 1048 współdzielą zapis i odtwarzają pozycję, przeniesione atrybuty SGR, wybór zestawów, origin, autowrap, oczekujące zawinięcie i jednorazowe przełączenie zestawu. Zapisy ekranu głównego i alternatywnego są oddzielne. 1049 wykorzystuje ten zapis przy powrocie do głównego ekranu. Przywrócenie po zmianie rozmiaru ogranicza pozycję do dostępnej geometrii. Szczegóły i pozostałe różnice opisuje [macierz VT](vt-coverage.md).

Weryfikacja 1.0.18.51: obowiązkowy formatter bez błędów, 97/97 scenariuszy DUnitX (siedem nowych), cztery projekty Win64 Debug oraz aplikacja z wrapperem Release. Test.ps1 sprawdził zgodność projektów i niezmienność DPROJ podczas budowania. Pakiet bin/guake-1.0.18.51-Win64.zip zawiera EXE/PDB, wrapper, tłumaczenia i licencje. Porównanie z VTE było źródłowe; zgodność graficzna wszystkich fontów i pełny zestaw wariantów ekranów nadal wymagają testów.

## Odzyskiwanie parsera i kolory SGR — 1.0.19.52

Kontrolki C0 wewnątrz ESC/CSI/wyboru zestawu wykonują funkcję bez utraty rozpoznawanej sekwencji. DEL i NUL nie drukują znaków, CAN/SUB anuluje, a nowy ESC umożliwia rozpoczęcie następnego polecenia również po przerwanym ciągu OSC/DCS/APC/PM/SOS. Nieobsługiwane ESC z bajtami pośrednimi nie pozostawiają końcowych znaków na ekranie.

Przekroczenie limitu CSI/OSC odrzuca całe polecenie zamiast wykonania jego obciętej treści. Przepełnione liczby CSI nie zerują pozycji kursora. SGR nie spłaszcza dwukropków: rozpoznaje paletę i RGB zapisane średnikami lub podparametrami, w tym pustą przestrzeń kolorów w 38:2::r:g:b. Wadliwe składowe nie resetują atrybutów ani nie włączają przypadkiem bold. Pozostałe atrybuty i style podkreślenia nadal czekają na implementację renderowania; szczegóły opisuje macierz VT.

Weryfikacja 1.0.19.52: formatter bez błędów, 104/104 scenariusze DUnitX z raportem XML (siedem nowych), cztery projekty Win64 Debug oraz aplikacja i wrapper Release. Test.ps1 potwierdził zgodność projektów i niezmienność DPROJ podczas budowania. Nowe testy obejmują kontrolki C0, przepełnienie CSI/OSC i liczb, przerwanie sekwencji, warianty kolorów SGR oraz każde miejsce podziału przykładowego strumienia. Pakiet: bin/guake-1.0.19.52-Win64.zip, z pasującymi EXE/PDB. Pełne renderowanie pozostałych atrybutów i dalsze różnice z VTE pozostają do wykonania.

## Renderowanie atrybutów SGR — 1.0.20.53

Działają przygaszenie, ukrywanie glifów/dekoracji, przekreślenie, linia nad tekstem i pięć stylów podkreślenia. Kolor podkreślenia 58/59 jest podłączony do renderera, nie tylko konsumowany przez parser. Reset, zapis kursora, historia i reflow zachowują nowe pola. Ukryty tekst pozostaje w modelu i może być skopiowany; conceal nie jest usuwaniem danych.

Kompozycja alfa obejmuje dekoracje jako treść pierwszoplanową, a conceal zachowuje jawne tło komórki. Faint zmienia kolor, nie alfę tekstu. Grupy ASCII nie łączą komórek o różnych nowych atrybutach; cache wykrywa zmianę samych atrybutów i odtwarza właściwy wiersz. Pozostałe różnice obejmują m.in. miganie tekstu, pełny shaping i porównanie dokładnej geometrii z VTE.

Weryfikacja 1.0.20.53: formatter bez błędów, 107/107 scenariuszy DUnitX (trzy nowe), cztery projekty Win64 Debug oraz aplikacja i wrapper Release. Test.ps1 sprawdził zgodność projektów i niezmienność DPROJ podczas budowania. Sprawdzono zapisany podgląd bin/tests/sgr-preview.png. Testy pikseli potwierdzają krycie dekoracji, ukrywanie tekstu przy tle domyślnym i jawnym, przygaszenie i odświeżenie jednego wiersza; nie zastępują porównania wszystkich fontów i DPI z VTE. Pakiet: bin/guake-1.0.20.53-Win64.zip z pasującymi EXE/PDB.

## Miganie tekstu i cache wierszy — 1.0.21.54

SGR 5/6 włącza miganie glifów i dekoracji, 25 je wyłącza; zapis kursora, historia, reflow i reset zachowują właściwy atrybut. Faza widoku zmienia się co 500 ms i jest wstrzymana przy ukrytym oknie/panelu. Tło i tekst w modelu nie znikają, a miganie kursora pozostaje niezależne.

Metadane widocznych wierszy pozwalają pominąć panel bez migającej treści i odtwarzać tylko potrzebne wiersze przy zmianie fazy. Historia poza widokiem, conceal i niedekorowane spacje nie powodują dodatkowej rasteryzacji. Końcowa kompozycja i prezentacja nadal używają bitmapy ARGB całego panelu/okna; nie jest to deklaracja częściowej prezentacji przez UpdateLayeredWindow. Systemowe preferencje migania/dostępności oraz pełna macierz polityk VTE pozostają do integracji.

Weryfikacja 1.0.21.54: formatter bez błędów, 110/110 scenariuszy DUnitX (trzy nowe), cztery projekty Win64 Debug oraz aplikacja i wrapper Release. Test.ps1 potwierdził zgodność projektów i niezmienność DPROJ podczas budowania. Nowe testy używają kontrolowanego upływu czasu, potwierdzają granice faz, krycie i tło, rasteryzację jednego wiersza oraz zachowanie cache przy conceal, spacjach, przewijaniu i ekranie alternatywnym. Pakiet: bin/guake-1.0.21.54-Win64.zip z pasującymi EXE/PDB.

## Raporty urządzenia i tryby wejścia — 1.0.22.55

Emulator odpowiada na DA2, DECRQM dla obsługiwanych trybów i CSI 18 t z bieżącym rozmiarem w znakach. Nie odpowiada ponownie na odebrane odpowiedzi DA i nie kasuje oczekującego zawinięcia przy zapytaniu. Nieznane tryby raportuje jako nieznane, bez deklarowania ich obsługi.

Tryb 1004 przekazuje zdarzenia fokusu ramki do aktywnego procesu jako CSI I/O. Tryb 20 działa dla wyjściowego LF i klawisza Enter (CR LF po włączeniu, CR po wyłączeniu). Reset wyłącza oba tryby. Pełny zakres odpowiedzi, ograniczenia identyfikacji i pozostałe tryby opisuje macierz VT; klawiaturę aplikacyjną i część DECRQSS opisuje etap 1.0.23.56.

Weryfikacja 1.0.22.55: formatter bez błędów, 114/114 scenariuszy DUnitX (cztery nowe), cztery projekty Win64 Debug oraz aplikacja i wrapper Release. Test.ps1 potwierdził zgodność projektów i niezmienność DPROJ podczas budowania. Proces testowy sam włącza fokus 1004, co dociera do modelu; jego wejście VT odbiera oczekiwane znaki odpowiedzi urządzenia, raportów fokusu i Enter. ConPTY filtruje raporty fokusu, jeżeli proces nie zażądał ich po swojej stronie; scenariusz uwzględnia ten warunek. Pakiet: bin/guake-1.0.22.55-Win64.zip z pasującymi EXE/PDB. Test zdarzeń ramki nie zastępuje dalszych prób przełączania aplikacji na pulpicie.

## Pełne zamknięcie, ikona wrappera i dalsze VT — 1.0.23.56

Parametr --exit przekazuje osobne polecenie IPC kończące proces Guake bez dialogu potwierdzenia. Korzysta ze StopTerminal, więc zapisuje aktualny układ przed zatrzymaniem procesów, gdy SaveTabsWhenChanged jest włączone i zapis nie jest zablokowany po błędzie odtwarzania. Przy wyłączonym zapisie zachowuje poprzedni plik. Gdy instancja nie działa, --exit kończy się bez tworzenia okna, startowania powłoki i zmiany pliku sesji. Nie można go łączyć z innymi poleceniami terminala; --instance może wskazać izolowaną instancję. Dotychczasowe --quit zachowuje potwierdzenie według ustawień.

Ikona git-zsh.exe pochodzi z C:/git-sdk-64/usr/bin/zsh.exe. Źródłowy ICO i metadane sum kontrolnych są w Src/Resources, a odtwarzalny importer w Src/Tools/Import-ZshIcon.py. Icon_MainIcon w DPROJ pozwala wygenerować zasób MSBuild zarówno w IDE, jak i skryptem; repo nie śledzi RES. Zwykłe budowanie nie wymaga ponownego wydobywania ikony ani obecności źródłowego EXE.

DECRQSS zwraca obsługiwane SGR i marginesy; klawiatura numeryczna aplikacyjna obsługuje cyfry, operatory, separator i osobny Enter. Odczyt zapytań DCS jest przyrostowy i ograniczony rozmiarem. Szczegóły i nadal brakujące warianty opisuje macierz VT.

Weryfikacja 1.0.23.56: formatter bez błędów, 117/117 scenariuszy DUnitX (trzy nowe i rozszerzony test wejścia), cztery projekty Win64 Debug oraz aplikacja i wrapper Release. Test --exit uruchamia osobne instancje z izolowanym APPDATA i drugi proces CLI, sprawdza zamknięcie przy włączonych potwierdzeniach, zapis dwóch kart, zachowanie pliku przy wyłączonym zapisie oraz brak startu powłoki bez działającej instancji. Natywny odbiorca ConPTY potwierdza odpowiedź DCS i sekwencje klawiatury numerycznej. Importer porównał ikony źródłowego zsh.exe, ICO oraz wrapperów Debug/Release. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Pakiet: bin/guake-1.0.23.56-Win64.zip z pasującymi EXE/PDB.

## Zaznaczanie, wklejanie i zawinięte odnośniki — 1.0.24.57

Dwuklik zaznacza słowo z uwzględnieniem ustawienia word-chars (także zakresów znaków), całych komórek grafemów i miękkich zawinięć. Drugi MouseDown VCL nie kasuje zaznaczenia. Pojedynczy klik nadal tylko ustawia fokus; zaznaczanie myszą wymaga przeciągnięcia.

Środkowy przycisk wkleja ostatnie niepuste zaznaczenie terminala do bieżącego wejścia powłoki, bez dopisywania Enter. Zaznaczenie jest wspólne dla paneli aplikacji i niezależne od schowka Windows. Copy-on-select nadal steruje kopiowaniem do schowka. Wklejanie respektuje bracketed paste. Przy aktywnym raportowaniu myszy program otrzymuje klik; Shift pozwala wkleić zaznaczenie. Poprawiono także kody przycisków środkowego i prawego w protokole VT.

Tekstowy URL i niezaznaczona ścieżka Quick Open są rozpoznawane w logicznej linii obejmującej miękkie zawinięcia. Odczyt pomija kontynuacje szerokich znaków i techniczne wypełnienie końca wiersza, mapuje pozycję kliknięcia na indeks UTF-16 i ogranicza pracę do 65536 jednostek. Parser Quick Open zachowuje własny limit 8192. To nie oznacza pełnej zgodności VTE; dalsze braki pozostają w tabeli i macierzy VT.

Weryfikacja 1.0.24.57: formatter bez błędów, 118/118 scenariuszy DUnitX bez błędów i wycieków, cztery projekty Win64 Debug oraz aplikacja i wrapper Release. Natywny odbiorca ConPTY potwierdził tekst i ramki bracketed paste, także z zaznaczenia innego panelu. Testy obejmują kolejność zdarzeń VCL, word-chars, zawinięty URL, twarde końce linii i mapowanie szerokiego znaku. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.24.57-Win64.zip z pasującymi EXE/PDB.

## Refocus i opóźnione chowanie — 1.0.25.58

`window-refocus` działa dla głównego skrótu, menu tray i polecenia toggle: jeżeli terminal jest widoczny, ale fokus należy do innej aplikacji, akcja przywraca fokus aktywnemu panelowi zamiast chować okno. Gdy terminal ma fokus, ta sama akcja chowa okno. Wyłączony refocus zachowuje zwykłe przełączanie widoczności. Jawne polecenie CLI hide nadal chowa okno. Ponowne show już widocznego terminala przywraca fokus bez ponownego uruchamiania hooka show.

`window-losefocus` sprawdza rzeczywiste okno pierwszoplanowe po zakończeniu przejścia aktywacji Windows. Przy `lazy-losefocus` czeka 300 ms, zgodnie z oryginałem. Powrót fokusu lub jawne show anuluje oczekiwanie; wyłączenie chowania przed wykonaniem callbacku zapobiega ukryciu. Własne dialogi i menu nie powodują chowania. Główny skrót nie chowa terminala za aktywnym własnym dialogiem; otwarty dialog modalny chroni okno również po przejściu do innej aplikacji. Timer jest komponentem DFM i jest zatrzymywany przy zamknięciu kontrolera; nie powstaje wątek usypiający UI.

Pozostają testy rzeczywistych przejść IME, zmiany pulpitu i długotrwałej pracy z innymi aplikacjami. Implementacja używa aktywacji i okna pierwszoplanowego WinAPI, bez przenoszenia znaczników czasu X11 oraz jego filtrów zdarzeń do Windows. Zestawy kart obszarów roboczych nadal czekają na port.

Weryfikacja 1.0.25.58: formatter bez błędów, 119/119 scenariuszy DUnitX bez błędów i wycieków, cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release. Test osobnego procesu przejmuje rzeczywisty fokus, udziela prawa do aktywacji przez AllowSetForegroundWindow i sprawdza refocus, zwykły toggle, opóźnienie 300 ms, anulowanie po powrocie, ochronę własnego dialogu, wyłączenie opcji w trakcie oczekiwania oraz zatrzymanie oczekującego timera przy StopTerminal. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.25.58-Win64.zip z pasującymi EXE/PDB.

## Sterowanie kursorem przez aplikację — 1.0.26.59

Parser obsługuje DECSCUSR 0–6, a widok rzeczywiście stosuje kształt i miganie kursora z tych sekwencji. Zero przywraca preferencje; sekwencje nie zapisują INI. Systemowy tryb migania kursora uwzględnia teraz GetCaretBlinkTime zamiast stałych 500 ms. DECRQSS odczytuje bieżący styl; test natywnego wejścia ConPTY obejmuje tę odpowiedź. Styl jest globalny dla terminala, nie należy do zapisu kursora ani konkretnego ekranu. RIS go resetuje.

Testy obejmują wszystkie wartości i podziały sekwencji, błędne parametry i CAN, oczekujące zawinięcie, widoczność, ekran alternatywny, DECSC, deterministyczne fazy migania, piksele kształtów, usuwanie poprzedniego kształtu z cache i powrót do preferencji. Pozostają różnice geometrii kursora z VTE; dawny obrys aktywnego bloku zastąpiono wypełnieniem w 1.0.35.68. Szczegóły i źródła opisuje [macierz VT](vt-coverage.md).

Weryfikacja 1.0.26.59: formatter bez błędów i sprawdzony diff, 121/121 scenariuszy DUnitX bez błędów i wycieków, cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release. Natywny odbiorca ConPTY potwierdził odpowiedź DCS ze stylem kursora; test pikseli potwierdził zmianę kształtu i usunięcie poprzedniego z cache alfy. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.26.59-Win64.zip z pasującymi EXE/PDB.

## Raportowanie ruchu myszy — 1.0.27.60

Tryb 1002 rozpoznaje teraz ruch z lewym, środkowym i prawym przyciskiem, a kod raportu odpowiada rzeczywistemu przyciskowi. Tryb 1003 wysyła ruch bez przycisku z kodem 35 (3 + flaga ruchu 32), zamiast udawać przeciąganie lewym. Ctrl i Alt są dodawane do kodu zdarzenia; Shift nadal omija raportowanie na rzecz lokalnego zaznaczania. Tryb 1000 nie wysyła ruchu. Przy kilku wciśniętych przyciskach priorytet mają lewy, środkowy, a następnie prawy.

Klasyczny raport zwolnienia zachowuje modyfikatory i zastępuje jedynie niski kod przycisku wartością 3. SGR zachowuje numer zwalnianego przycisku i kończy raport literą m. Rozszerzony test wejścia ConPTY obejmuje trzy przyciski, hover, Ctrl/Alt, pominięcie ruchu w 1000/1002, Shift oraz przełączenie formatu przez sam proces potomny na klasyczny.

Wersja 1.0.28.61 dodaje filtrowanie powtórzeń w tej samej komórce. Niezależne nakładanie trybów dodano w 1.0.46.79. Pozostają pozostałe protokoły myszy i pełny klasyczny zakres współrzędnych poza ASCII na ConPTY; 1.0.29.62 dodaje negocjowany format UTF-8 1005 i blokuje niejednoznaczne raporty klasyczne. Nie jest to deklaracja pełnej zgodności myszy z VTE/xterm. Szczegóły opisuje [macierz VT](vt-coverage.md).

Weryfikacja 1.0.27.60: formatter bez błędów i sprawdzony diff, 121/121 scenariuszy DUnitX bez błędów i wycieków, cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release. Natywny odbiorca ConPTY potwierdził dokładne kody SGR dla ruchu i przycisków oraz klasyczne zwolnienie z zachowanymi Ctrl/Alt po zmianie formatu przez proces potomny. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.27.60-Win64.zip z pasującymi EXE/PDB.

## Ograniczenie powtórzeń raportów myszy — 1.0.28.61

Ruch wewnątrz tej samej komórki nie wysyła kolejnych raportów do procesu terminala. Wciśnięcie i zwolnienie przycisku nadal jest raportowane i ustala komórkę odniesienia dla ruchu. Sama zmiana modyfikatorów bez zmiany komórki nie tworzy raportu ruchu. Po lokalnym użyciu Shift pierwszy ruch aplikacyjny jest ponownie raportowany.

Bufor ma osobną rewizję negocjacji myszy: zmiana 1000/1002/1003 lub 1006, także wyłączenie i ponowne włączenie pomiędzy zdarzeniami, unieważnia zapamiętaną pozycję. RIS, zmiana geometrii i ponowne podłączenie ramki także umożliwiają pierwszy nowy raport. Zwykły napływ tekstu i zmiana stylu kursora nie resetują filtra.

Raporty myszy trafiają bezpośrednio do wejścia sesji, bez ścieżki pisania klawiaturą. Nie kasują lokalnego zaznaczenia i nie wymuszają przewinięcia na koniec historii przy scroll-keystroke. Jest to ograniczenie zbędnych raportów i ich skutków w UI, bez deklaracji rozwiązania wszystkich przyczyn opóźnień konsoli.

Weryfikacja 1.0.28.61: formatter bez błędów i sprawdzony diff, 121/121 scenariuszy DUnitX bez błędów i wycieków, cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release. Natywny odbiorca porównał cały strumień wejścia po 200 powtórzeniach ruchu i unieważnieniach filtra; test widoku potwierdził zachowanie zaznaczenia oraz pozycji historii mimo scroll-keystroke. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.28.61-Win64.zip z pasującymi EXE/PDB.

## Negocjowane współrzędne UTF-8 myszy — 1.0.29.62

DEC mode 1005 wybiera rozszerzone współrzędne UTF-8; bufor przechowuje ten stan, raportuje go przez DECRQM i resetuje przez RIS. Negocjacja unieważnia filtr ruchu. Gdy równocześnie ustawione jest 1006, port daje pierwszeństwo SGR. Wyłączenie 1005 przywraca format klasyczny, o ile 1006 nie jest aktywne.

Klasyczny format nie wysyła już współrzędnych zamienianych przez ścieżkę Unicode/UTF-8 w dodatkowe bajty bez negocjacji. Jego obsługiwany zakres na ConPTY to indeksy komórek 0–94 (współrzędne protokołu 1–95, zakodowana wartość do 127). Przy aktywnym 1005 indeksy sięgają 2014 (współrzędna 2015, wartość 2047), z wyjątkiem pozycji kodowanych jako C1 (128–159): w testowanej ścieżce ConPTY są tracone, więc cały taki raport jest pomijany. Dotyczy to indeksów 95–126 w dowolnej osi. Poza tym zakresem raport jest pomijany. SGR zachowuje współrzędne dziesiętne i nie ma tych ograniczeń.

To świadome ograniczenie klasycznego formatu na Windows, nie pełna emulacja jego linuksowego zakresu 223. Takie ograniczenie ASCII występuje również w [implementacji wejścia Windows Terminal](https://github.com/microsoft/terminal/blob/main/src/terminal/input/mouseInput.cpp). Pełny klasyczny zakres oraz pozostałe protokoły nadal wymagają dalszej pracy. Test natywny obejmuje poprawne wartości 127, 160 i 2047, pomijanie C1 oraz pozycji poza zakresem, negocjację włączania i wyłączania 1005 przez proces potomny i SGR dla współrzędnych 96 oraz 2016. Jest to częściowa obsługa 1005, bez pełnej zgodności tego formatu na ConPTY.

Weryfikacja 1.0.29.62: formatter bez błędów i sprawdzony diff, 121/121 scenariuszy DUnitX bez błędów i wycieków, cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release. Odbiornik UTF-8 ConPTY potwierdził granice 127, 160 i 2047, pominięcie niejednoznacznych raportów oraz poprawne współrzędne SGR 96 i 2016. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.29.62-Win64.zip z pasującymi EXE/PDB.

## Stos tytułów terminala — 1.0.30.63

CSI 22;2 t zapisuje tytuł okna, a CSI 23;2 t go przywraca. Warianty bez drugiego parametru oraz z parametrem 0 obsługują część dotyczącą tytułu okna. Zagnieżdżone programy mogą więc kolejno odkładać i odzyskiwać tytuły. Pusty tytuł jest prawidłowym wpisem; odczyt pustego stosu niczego nie zmienia.

Każdy bufor terminala ma własny stos do 64 wpisów. Po przekroczeniu limitu usuwany jest najstarszy wpis, pozostawiając najnowsze. Stos jest wspólny dla ekranu głównego i alternatywnego danej sesji; zmiana rozmiaru go zachowuje, RIS czyści. Operacje nie zmieniają treści, pozycji kursora ani oczekującego zawinięcia i nie wysyłają odpowiedzi do procesu.

Przywrócony tytuł jest dostępny w istniejącej ścieżce nazw sesji/kart. Ręczne nazwy i tytuły z konfiguracji projektu nadal mają pierwszeństwo. Osobne etykiety ikon (parametr 1), indeksowane sloty stosu i pozostałe operacje okna nadal nie są obsługiwane. Szczegóły i punkt odniesienia: [macierz VT](vt-coverage.md).

Weryfikacja 1.0.30.63: formatter bez błędów i sprawdzony diff, 123/123 scenariusze DUnitX bez błędów i wycieków, cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release. Nowe scenariusze potwierdziły zagnieżdżenie, fragmentację, puste tytuły, limit 64 wpisów, reset, ekran alternatywny i niezależność terminali oraz zachowanie ekranu i oczekującego zawinięcia. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.30.63-Win64.zip z pasującymi EXE/PDB.

## Zapis wybranych trybów prywatnych — 1.0.31.64

XTSAVE (CSI ? Pm s) i XTRESTORE (CSI ? Pm r) obsługują tryby 1, 6, 7, 25, 66, 1004, 1005, 1006 i 2004: klawisze kursora aplikacyjnego, origin, autowrap, widoczność kursora, klawiaturę numeryczną, fokus, formaty myszy i bracketed paste. Każdy tryb ma jeden niezależny zapis, także wartości false. Kolejne save zastępuje poprzedni zapis tego samego trybu; restore zmienia tylko wskazane tryby. Brak zapisu oznacza brak działania.

Zapisy są osobne dla każdego bufora, wspólne dla jego ekranów i zachowywane po resize. RIS je usuwa. Nie stanowią zapisu procesu ani trwałej sesji na dysku. W tym etapie obsługiwano dziewięć kluczy, więc cache był ograniczony. Od 1.0.46.79 zapis obejmuje również niezależne tryby 1000/1002/1003, czyli łącznie dwanaście kluczy. Przełączanie ekranów, zapisy pozycji kursora i pozostałe tryby prywatne nadal nie są objęte XTSAVE/XTRESTORE.

Zwykłe DECSET/DECRST i restore korzystają ze wspólnego stosowania skutków trybu. Przywrócenie origin ustawia kursor na początku bieżącego regionu i kasuje oczekujące zawinięcie; poprawiono ten sam przypadek przy zwykłym przełączeniu origin. Test natywny ConPTY obejmuje rzeczywiste skutki odtworzonych trybów fokusu, klawiatury numerycznej i bracketed paste. Szczegóły opisuje [macierz VT](vt-coverage.md).

Weryfikacja 1.0.31.64: formatter bez błędów i sprawdzony diff, 125/125 scenariuszy DUnitX bez błędów i wycieków, cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release. Odbiorca ConPTY potwierdził raporty fokusu, klawiaturę numeryczną i bracketed paste po XTRESTORE; nowe scenariusze sprawdziły cache trybów, fragmentację, origin i reset. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.31.64-Win64.zip z pasującymi EXE/PDB.

## Miękki reset DECSTR — 1.0.32.65

CSI ! p przywraca domyślne obsługiwane tryby, atrybuty przyszłych komórek, zestawy znaków, pełny region przewijania, widoczność i styl kursora. Wyłącza aplikacyjne klawisze kursora i numeryczne, insert/newline, raportowanie myszy/fokusu oraz bracketed paste; przywraca autowrap i wyłącza origin. Zamyka aktywne hiperłącze dla kolejnych znaków i usuwa cache XTSAVE/XTRESTORE. Oczekujące odpowiedzi modelu są czyszczone.

W odróżnieniu od RIS zachowuje treść i atrybuty istniejących komórek, historię, bieżącą pozycję kursora, tabulatory, tytuł i jego stos. Pozostaje w aktywnym ekranie i nie niszczy nieaktywnego ekranu głównego. Zapisy kursora są odświeżane do bieżących pozycji z domyślnymi atrybutami. Przyjęto zachowanie VTE zachowujące oczekujące zawinięcie, również ekranu głównego po resecie w alternatywnym.

Trzy nowe scenariusze obejmują tryby, historię i atrybuty, tabulatory i tytuły, cache prywatnych trybów, oba ekrany, zapis kursora, granicę wiersza, fragmentację oraz odrzucanie nieobsługiwanych wariantów resetu. Odbiorca ConPTY sprawdza skutki resetu fokusu, klawiatury numerycznej, Enter i wklejania. To zakres istniejącego emulatora; nie oznacza obsługi niezaimplementowanych trybów, palet OSC ani grafiki SIXEL. Szczegóły i źródła opisuje [macierz VT](vt-coverage.md).

Weryfikacja 1.0.32.65: formatter bez błędów i sprawdzony diff, 128/128 scenariuszy DUnitX bez błędów i wycieków, cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release. Natywny odbiorca potwierdził reset fokusu, keypad, Enter i paste; testy modelu zachowanie historii, ekranów, tabulatorów, tytułów i oczekującego zawinięcia oraz domyślne atrybuty nowego tekstu. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.32.65-Win64.zip z pasującymi EXE/PDB.

## Ochrona komórek i selektywne kasowanie — 1.0.33.66

DECSCA (CSI Ps " q) ustawia ochronę przyszłych znaków: 1 chroni, 0/2 i brak parametru wyłączają ochronę. Jest niezależna od SGR 0 i zapisywana razem z kursorem. DECSTR wyłącza ochronę przyszłych znaków, zachowując ją w istniejących komórkach; RIS usuwa ekran. DECRQSS odczytuje aktualny atrybut ochrony.

DECSEL (CSI ? Ps K) i DECSED (CSI ? Ps J), dla parametrów 0/1/2 i domyślnego, pomijają chronione znaki. Region przewijania ich nie ogranicza. Zwykłe ED/EL nadal kasują chronione znaki, a ochrona nie blokuje ich nadpisania. Kasowanie dotykające jednej części szerokiego znaku obejmuje cały znak; chroniony szeroki znak pozostaje w całości. Ochrona przemieszcza się z komórkami przez reflow i historię. Puste komórki tworzone przez kasowanie nie dziedziczą ochrony bieżącego trybu.

Selektywne kasowanie ekranu nie usuwa historii. Rozszerzenie xterm ?3J i selektywne prostokąty nie są jeszcze obsługiwane; zwykłe 3J zachowuje dotychczasowe usuwanie historii. Trzy scenariusze DUnitX obejmują atrybut i jego odczyt, fragmentację, SGR, zapis kursora, reset, kierunki kasowania, historię i szerokie znaki po reflow. Odbiorca ConPTY sprawdza odpowiedź DECRQSS. Szczegóły i źródło semantyki xterm opisuje [macierz VT](vt-coverage.md).

Weryfikacja 1.0.33.66: formatter bez błędów i sprawdzony diff, 131/131 scenariuszy DUnitX bez błędów i wycieków, cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release. Nowe scenariusze potwierdziły ochronę, kierunki kasowania, historię, reflow i atomowe kasowanie szerokich znaków; odbiorca ConPTY potwierdził DECRQSS. Zaktualizowano starą regresję ?2J do nieobsługiwanego ?4J i ograniczono ponawianie odczytu pliku gotowości pomocnika testu fokusu. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.33.66-Win64.zip z pasującymi EXE/PDB.

## Edycja kolumn przy szerokich znakach — 1.0.34.67

ICH i DCH korzystają ze wspólnej operacji przesuwania kolumn, używanej też przy drukowaniu w trybie insert (IRM). Przecięty na początku lub końcu przesuwanego obszaru szeroki znak jest zastępowany spacjami w całości. Nie zostaje samotna komórka kontynuacji ani prowadząca część znaku uciętego na prawej krawędzi. Liczba przesuwanych kolumn jest ograniczona do pozostałej szerokości, a kursor nie zmienia pozycji po ICH/DCH.

ECH kasuje całe znaki przecięte zakresem, podobnie jak ED/EL. Operacje te nie są selektywne: ochrona DECSCA nie blokuje zwykłej edycji. Przenoszone komórki zachowują tekst, atrybuty i ochronę, a nowe puste miejsca pozostają niechronione. Metadane miękkiego zawinięcia należą do końca fizycznego wiersza i nie wędrują do środka razem z komórkami.

Cztery scenariusze DUnitX obejmują granice ICH/DCH/ECH, IRM dla wąskiego i szerokiego wstawienia, zachowanie atrybutów, parametry domyślne oraz macierz 768 układów pozycji/liczby kolumn i mieszanego tekstu. Pozostają poziome marginesy, pozostałe przypadki druku przy wyłączonym autowrap oraz szersze porównania edycji i reflow z VTE. Szczegóły opisuje [macierz VT](vt-coverage.md).

Weryfikacja 1.0.34.67: formatter bez błędów i sprawdzony diff, 135/135 scenariuszy DUnitX bez błędów i wycieków, cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release. Macierz 768 układów nie wykazała osieroconych części szerokich znaków; pozostałe nowe przypadki potwierdziły IRM, atrybuty, ochronę i położenie metadanych zawinięcia. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.34.67-Win64.zip z pasującymi EXE/PDB.

## Wypełnienie aktywnego kursora — 1.0.35.68

Aktywny blok otrzymał pełne wypełnienie kolorem tekstu i glif w kolorze tła komórki, z uwzględnieniem inverse i stylów. Kursor na drugiej części szerokiego znaku obejmuje cały znak. Maska alfy pozostaje nieprzezroczysta na całym bloku; conceal nie odsłania ukrytego tekstu. Test renderowania sprawdza wypełnienie, szeroki znak, granicę następnej komórki i usuwanie poprzedniego kształtu. Nieaktywny kursor dodano w 1.0.36.69. Pełne kształtowanie tekstu i dalsze porównania geometrii z VTE pozostają do wykonania.

Weryfikacja 1.0.35.68: formatter bez błędów, sprawdzony diff, 135/135 testów DUnitX bez błędów i wycieków, cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release. Pierwszy przebieg wykrył blokadę pliku w teście refocus; po dodaniu obsługi EInOutError do ograniczonego ponawiania odczytu pełny zestaw przeszedł. Budowanie nie zmieniło DPROJ. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.35.68-Win64.zip z EXE i PDB.

## Kursor po utracie fokusu — 1.0.36.69

Widoczny panel bez fokusu zachowuje stały kursor: obrys bloku lub wybraną kreskę/podkreślenie. DECTCEM nadal go ukrywa; ukryte panele i zakończone sesje nie rysują kursora. Zmiana fokusu unieważnia widok i jest osobnym kluczem cache alfy, także gdy widoczność przed i po zmianie pozostaje taka sama. Obrys obejmuje dwie komórki szerokiego znaku i pozostawia zwykły glif wewnątrz.

Punkt odniesienia: [paint_cursor w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vte.cc#L8935). Port rysuje obecnie obrys wewnątrz komórki. VTE rozszerza go na zewnątrz i uwzględnia wystające glify oraz kierunek tekstu; te różnice geometrii, kształtowanie i IME pozostają do zaimplementowania. Nowy scenariusz DUnitX sprawdza przejścia fokusu, szeroki obrys, stałe fazy kursora nieaktywnego, DECTCEM i ukrycie panelu.

Weryfikacja 1.0.36.69: formatter bez błędów i sprawdzony diff; 136/136 scenariuszy DUnitX bez błędów i wycieków. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.36.69-Win64.zip z wersją 1.0.36.69 obu EXE i pasującymi PDB. Testy pikseli nie zastępują porównań wizualnych z działającym VTE.

## Powtarzanie poprzedniego znaku REP — 1.0.37.70

CSI Ps b powtarza poprzedni znak drukowalny; brak parametru i zero oznaczają jedno powtórzenie. Liczba operacji jest ograniczona do pozostałych kolumn, także dla maksymalnego licznika Integer. Przy oczekującym zawinięciu na pełnym wierszu REP nic nie dopisuje i zachowuje zawinięcie dla następnego zwykłego znaku. Szeroki znak korzysta z normalnej ścieżki wstawiania i może zawinąć się w obrębie tej ograniczonej liczby operacji.

Emulator pamięta kod sprzed mapowania zestawu DEC, korzysta z bieżących atrybutów i IRM. Dołączony akcent nie zastępuje zapamiętanej litery bazowej: po e + U+0301 REP dopisuje e bez akcentu. Nie jest to kopiowanie całej komórki ani całego klastra emoji. Dalsze przypadki złożonych klastrów wymagają porównań z VTE.

Zakończone CSI, OSC/DCS, komendy ESC, oznaczenia zestawów i obsługiwane kontrolki C0 kasują pamięć REP. Samo REP również ją kasuje: kolejne REP bez nowego znaku nie powtarza poprzedniej operacji. NUL i DEL są ignorowane. Reset kasuje pamięć. Prywatne, pośrednie i dwukropkowe warianty REP oraz nadmiarowe parametry nie wykonują powtórzenia.

Punkt odniesienia: [REP w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L6414) oraz [insert_char i zakończenie komend parsera](https://github.com/GNOME/vte/blob/0.76.0/src/vte.cc#L3131). Trzy scenariusze DUnitX obejmują fragmentację, wartości domyślne, limity, oczekujące zawinięcie, Unicode, akcent, DEC Special Graphics, IRM, atrybuty, granice komend i reset. To porównanie źródłowe i testy portu, bez deklaracji pełnego pokrycia VTE/xterm.

Weryfikacja 1.0.37.70: formatter bez błędów, sprawdzony diff, 139/139 scenariuszy DUnitX bez błędów i wycieków; cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.37.70-Win64.zip z EXE i pasującymi PDB. Są to testy lokalne; nie oznaczają potwierdzenia działania na pulpicie użytkownika.

## Wzorzec wyrównania ekranu DECALN — 1.0.38.71

Dokładne ESC # 8 wypełnia aktywny ekran literami E w podstawowych atrybutach, bez hiperlinków, ochrony komórek, kontynuacji szerokich znaków i metadanych miękkiego zawinięcia. Przywraca pełne marginesy, wyłącza DECOM, ustawia kursor w lewym górnym rogu i kasuje oczekujące zawinięcie. Pamięć REP nie traktuje liter wzorca jako ostatniego drukowanego znaku.

DECALN zachowuje historię i nieaktywny ekran. Nie resetuje bieżących atrybutów przyszłego tekstu, ochrony DECSCA, trybów wejścia, IRM, tabulatorów ani zapisanego kursora. Punkt odniesienia: [DECALN w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L2335).

Parser rozróżnia teraz dokładny ciąg bajtów pośrednich ESC. Przechowuje najwyżej 256 bajtów; nadmiar konsumuje bez wykonania komendy. ESC # 7, ESC ! 8 i ESC ## 8 nie uruchamiają wzorca. CAN/SUB anuluje sekwencję, a BEL może wykonać się wewnątrz niej bez jej zakończenia. Pozostałe komendy ESC z bajtami pośrednimi nadal wymagają implementacji.

Trzy scenariusze DUnitX sprawdzają wszystkie miejsca podziału sekwencji, podstawowe komórki, marginesy, origin, kursor, zachowanie trybów i historii, ekran alternatywny, anulowanie i odrzucanie innych/za długich sekwencji. Dawny test ignorowanego ESC # 8 używa teraz nieobsługiwanego ESC # 7. Testy portu i przegląd źródeł nie oznaczają pełnej zgodności z działającym VTE.

Weryfikacja 1.0.38.71: formatter bez błędów i sprawdzony diff; 142/142 scenariusze DUnitX bez błędów i wycieków. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.38.71-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna nie zastępuje porównań na pulpicie użytkownika.

## Tertiary Device Attributes DA3 — 1.0.39.72

CSI = c i CSI = 0 c (bez spacji w strumieniu) odpowiadają DECRPTUI: DCS ! | 7E474B57 ST. Osiem cyfr szesnastkowych koduje stały identyfikator portu ~GKW. Nie jest to identyfikator komputera ani deklaracja obsługi funkcji VTE; pozostaje jednakowy pomiędzy uruchomieniami i wersjami portu. Sekwencje DA1 i DA2 zachowują dotychczasowe odpowiedzi.

Zapytanie zachowuje komórki, atrybuty, pozycję kursora i oczekujące zawinięcie. Niezerowe parametry, nadmiarowe parametry, dwukropki, bajty pośrednie i prefiks = z inną komendą są ignorowane. Odbicie odpowiedzi DCS do parsera nie wyświetla jej treści ani nie generuje kolejnej odpowiedzi.

Punkt odniesienia: [DA3 w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L2192). Dwa nowe scenariusze DUnitX obejmują wszystkie podziały zapytania, domyślny/zerowy parametr, zawinięcie, stan i odrzucanie błędnych wariantów. Rozszerzony test natywnego odbiornika ConPTY sprawdza bajty DECRPTUI przesłane do procesu. Pozostałe zapytania i pełna zgodność emulatora nadal wymagają pracy.

Weryfikacja 1.0.39.72: formatter bez błędów i sprawdzony diff; 144/144 scenariusze DUnitX bez błędów i wycieków. Pierwszy przebieg ujawnił kolizję separatora | odbiornika testowego z prefiksem DECRPTUI; po zmianie sygnału zakończenia na EOT pełny zestaw przeszedł, w tym porównanie bajtów odpowiedzi odebranych przez proces ConPTY. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie, bez zmiany DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.39.72-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Względny ruch pionowy i marginesy DECSTBM — 1.0.40.73

CUU (CSI A), CUD (CSI B), VPR (CSI e), CNL (CSI E) i CPL (CSI F) respektują marginesy także przy wyłączonym DECOM. Ruch w górę z pozycji na górnym marginesie lub poniżej niego zatrzymuje się na tym marginesie; z pozycji nad nim dochodzi do górnej krawędzi ekranu. Ruch w dół działa symetrycznie względem dolnego marginesu i dolnej krawędzi. Kursor rozpoczynający poza regionem może wejść do niego.

CNL/CPL ustawiają dodatkowo pierwszą kolumnę; pozostałe komendy zachowują kolumnę. Ruch anuluje oczekujące zawinięcie, nie przewija ekranu i nie zmienia zawartości komórek ani historii. Domyślny i zerowy licznik oznacza jeden; duże liczniki są ograniczane geometrią ekranu. DECOM nadal ogranicza pozycję do regionu, a ruchy bezwzględne zachowują swoje odrębne reguły.

Punkt odniesienia: [move_cursor_up/down w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L833). Dwa scenariusze DUnitX obejmują macierz 140 kombinacji pozycji/komend/liczników, fragmentację, DECOM, wartości domyślne, oczekujące zawinięcie i niezmienność tekstu/historii. Poziome marginesy i pozostałe różnice ruchu pozostają do wykonania.

Weryfikacja 1.0.40.73: formatter bez błędów i sprawdzony diff; 146/146 scenariuszy DUnitX bez błędów i wycieków, w tym macierz 140 przypadków kierunkowych marginesów. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie, bez zmiany DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.40.73-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna, bez deklaracji pełnej zgodności z VTE.

## IL/DL, Reverse Index i oczekujące zawinięcie — 1.0.41.74

Wstawianie/usuwanie wierszy (CSI L/M) wewnątrz regionu DECSTBM ustawia pierwszą kolumnę i kasuje oczekujące zawinięcie. Przesuwa tylko wiersze od pozycji kursora do dolnego marginesu. Poza regionem komenda pozostaje ignorowana i zachowuje kolumnę oraz oczekujące zawinięcie dla kolejnego znaku. Wcześniej kolumna nie była zerowana podczas operacji, a zawinięcie było kasowane również poza regionem.

Reverse Index (ESC M) kasuje oczekujące zawinięcie zarówno przy ruchu w górę, jak i przewijaniu w dół na górnym marginesie. Zachowuje kolumnę, również przy włączonym LNM. Wiersze poza przewijanym regionem pozostają bez zmian; RI nie dopisuje scrollbacku.

Punkt odniesienia: [IL w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L5741), [DL](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L4763) i [RI](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L6436). Trzy scenariusze DUnitX sprawdzają IL/DL na siedmiu pozycjach, zawartość wszystkich wierszy, zachowanie zawinięcia poza regionem oraz RI na siedmiu pozycjach przy każdym podziale sekwencji. Dalsze przypadki przewijania, historii i poziomych marginesów pozostają do porównania z VTE.

Weryfikacja 1.0.41.74: formatter bez błędów i sprawdzony diff; 149/149 scenariuszy DUnitX bez błędów i wycieków. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.41.74-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna, bez deklaracji pełnej zgodności z VTE.

## Nadpisywanie szerokich znaków i prawa krawędź — 1.0.42.75

Drukowanie nowego znaku usuwa fragmenty dawnych szerokich znaków przecinające lewą lub prawą granicę nadpisywanego obszaru. Obejmuje to szeroki znak pokrywający fragmenty dwóch starych znaków. Poszerzenie grafemu z jednej do dwóch komórek, np. po selektorze prezentacji emoji, usuwa również osieroconą kontynuację sąsiada.

Przy wyłączonym DECAWM szeroki znak drukowany w ostatniej kolumnie cofa się o kolumnę, aby zmieścić się w całości, także w IRM. Nie przewija ekranu ani nie tworzy paddingu zawinięcia. Jest to zachowanie VTE; xterm może taki znak pominąć. Włączony autowrap nadal przenosi cały szeroki znak do nowego wiersza.

Nadpisanie końca wcześniej zawiniętego wiersza i poszerzenie grafemu zachowują znacznik SoftWrapped w ostatniej fizycznej komórce. Nadpisany techniczny padding jest usuwany. Trzy scenariusze DUnitX obejmują obie granice, sąsiednie szerokie znaki, selektor prezentacji, IRM, DECAWM i metadane wiersza.

Punkt odniesienia: [insert_char w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vte.cc#L3024). Pełna segmentacja, kształtowanie, przypadki jednokolumnowego terminala i dalsze porównania reflow pozostają odrębnymi ograniczeniami portu.

Weryfikacja 1.0.42.75: formatter bez błędów i sprawdzony diff; 152/152 scenariusze DUnitX bez błędów i wycieków. Nowe testy potwierdziły naprawę obu granic, poszerzenie grafemu, DECAWM/IRM i zachowanie SoftWrapped; istniejące scenariusze reflow oraz renderowania również przeszły. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie, bez zmiany DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.42.75-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Historia i granice przewijania — 1.0.43.76

Przewijanie w górę na ekranie głównym dopisuje opuszczające ekran wiersze do historii zawsze, gdy region zaczyna się na górnej krawędzi, również przy dolnym marginesie przed końcem ekranu. Dotyczy wspólnej ścieżki SU, DL i przewijania po LF/IND. Limit historii i jej wyłączenie nadal obowiązują; ekran alternatywny nie dopisuje historii.

Przy przewijaniu częściowego regionu rozłączane są miękkie zawinięcia na granicach nowego układu. Ruch w górę rozłącza górną/dolną granicę przed przesunięciem; ruch w dół po przesunięciu. Nienaruszone połączenia wewnątrz przesuwanych wierszy pozostają zachowane. Pełnoekranowy ruch w górę zachowuje połączenie historii z ekranem, a ruch w dół je przerywa. Operacje ekranu alternatywnego nie zmieniają metadanych historii głównej. Techniczny padding usuniętego zawinięcia przestaje być paddingiem.

Punkt odniesienia: [scroll_text_up/down w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vte.cc#L2533). Trzy scenariusze DUnitX sprawdzają historię częściowego regionu dla SU i DL, zawartość wierszy poza regionem, granice i wnętrze zawinięć, limity historii oraz izolację alternatywnego ekranu. Poziome marginesy, dalsze przypadki reflow i długie sesje nadal wymagają pracy.

Weryfikacja 1.0.43.76: formatter bez błędów i sprawdzony diff; 155/155 scenariuszy DUnitX bez błędów i wycieków. Nowe przypadki potwierdziły historię górnego częściowego regionu, limity i granice zawinięć oraz izolację ekranu alternatywnego. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Test.ps1 potwierdził niezmienność DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.43.76-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Tabulacja i oczekujące zawinięcie — 1.0.44.77

HT (C0 TAB) i CHT (CSI I) nie kasują oczekującego zawinięcia po zapełnieniu wiersza. Nie przesuwają wtedy kursora; kolejny znak zawija się normalnie zamiast nadpisywać ostatnią kolumnę. Dotyczy również niestandardowego przystanku w ostatniej kolumnie, licznika domyślnego, zera i bardzo dużego licznika.

CBT (CSI Z) nadal kasuje oczekujące zawinięcie i przechodzi do wcześniejszego przystanku. Przy wyłączonym DECAWM tabulacja w przód nie tworzy zawinięcia; druk przy prawej krawędzi zachowuje dotychczasową regułę nadpisania.

Punkt odniesienia: [move_cursor_tab_forward/backward w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L934). Dwa scenariusze DUnitX obejmują wszystkie podziały sprawdzanych sekwencji CHT, HT, przystanki niestandardowe, CBT i DECAWM. Smart tabs VTE (kopiowanie tabulatora jako znaku zamiast spacji) oraz poziome marginesy pozostają niezaimplementowane.

Weryfikacja 1.0.44.77: formatter bez błędów i sprawdzony diff; 157/157 scenariuszy DUnitX bez błędów i wycieków. Nowe przypadki potwierdziły zachowanie oczekującego zawinięcia przez HT/CHT, ruch CBT i brak zawinięcia przy wyłączonym DECAWM. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie, bez zmiany DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.44.77-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Prywatne raporty DEC i strona kursora — 1.0.45.78

DECXCPR odpowiada teraz na CSI ? 6 n pełnym raportem CSI ? wiersz ; kolumna ; 1 R (bez spacji w strumieniu). Ostatnie pole oznacza jedyną stronę terminala. Wiersz nadal uwzględnia DECOM, a standardowe CPR (CSI 6 n) pozostaje raportem dwóch współrzędnych. Zapytania nie zmieniają pozycji ani oczekującego zawinięcia.

Dodane prywatne raporty DSR:

- CSI ? 15 n → CSI ? 13 n: terminal nie ma interfejsu drukarki.
- CSI ? 25 n → CSI ? 21 n: klawisze UDK są zablokowane; port nie obsługuje ich programowania.
- CSI ? 55 n → CSI ? 53 n: brak lokalizatora DEC.
- CSI ? 56 n → CSI ? 57 ; 0 n: typ lokalizatora DEC nieznany.

Są to informacje o funkcjach protokołu terminala, nie o drukarkach Windows ani dostępności myszy. Raportowanie myszy xterm/SGR pozostaje niezależne. Nowe zapytania przyjmują jeden parametr; inne warianty są ignorowane. Odbicie odpowiedzi nie uruchamia kolejnego raportu.

Punkt odniesienia: [DSR_DEC w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L4880). Dwa scenariusze DUnitX sprawdzają fragmentację, stronę raportu, origin, zawinięcie i odrzucanie błędnych wariantów. Rozszerzony natywny odbiornik ConPTY porównuje bajty czterech raportów statusu. Pozostałe raporty DEC i pełna zgodność emulatora wymagają dalszych prac.

Weryfikacja 1.0.45.78: formatter bez błędów i sprawdzony diff; 159/159 scenariuszy DUnitX bez błędów i wycieków. Natywny odbiornik ConPTY potwierdził bajty czterech nowych raportów. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie, bez zmiany DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.45.78-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Niezależne tryby śledzenia myszy — 1.0.46.79

Tryby 1000 (przyciski), 1002 (ruch z przyciskiem) i 1003 (dowolny ruch) mają niezależne bity DECSET/DECRST. Efektywny protokół wynika z priorytetu 1003 → 1002 → 1000. Włączenie niższego trybu nie zastępuje wyższego; wyłączenie wyższego przywraca wcześniej włączony niższy. Wyłączenie nieaktywnego trybu nie wyłącza pozostałych.

DECRQM raportuje każdy bit, a nie tylko aktywny protokół. XTSAVE/XTRESTORE zapisuje i przywraca te trzy bity niezależnie, także wartości false; w tym etapie zakres zapisu obejmował dwanaście identyfikatorów; bieżący zakres opisuje nowsza sekcja poniżej. RIS i DECSTR kasują bity i ich zapis. Negocjacja nadal unieważnia filtr raportów tej samej komórki, więc pierwszy raport po zmianie protokołu nie ginie.

Punkt odniesienia: [update_mouse_protocol w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L392). Dwa nowe scenariusze DUnitX sprawdzają osiem kombinacji bitów, ich raporty, wyłączanie, fragmentację save/restore i reset. Natywny odbiornik ConPTY weryfikuje powrót z 1003 do 1002 i 1000 wraz z rzeczywistym ruchem myszy. X10 dodano w 1.0.47.80. URXVT 1015 dodano w 1.0.49.82. SGR-Pixels 1016 dodano w 1.0.50.83. Highlight nadal wymaga implementacji.

Weryfikacja 1.0.46.79: formatter bez błędów i sprawdzony diff; 161/161 scenariuszy DUnitX bez błędów i wycieków. Natywny odbiornik ConPTY potwierdził raport ruchu po powrocie z 1003 do 1002 i jego brak po przejściu do 1000. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie, bez zmiany DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.46.79-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Tryb myszy X10 — 1.0.47.80

DECSET/DECRST 9 steruje niezależnym bitem X10. Jest to najniższy priorytet śledzenia: 1003 → 1002 → 1000 → 9. Po wyłączeniu wyższych trybów aktywny X10 zostaje przywrócony. DECRQM raportuje jego własny bit, a XTSAVE/XTRESTORE zapisuje true i false; zakres zapisu obejmował wówczas trzynaście identyfikatorów; URXVT 1015 zwiększył go do czternastu w 1.0.49.82. RIS i DECSTR kasują stan oraz zapis X10.

Widok wysyła naciśnięcia bez bitów modyfikatorów, a pomija ruch i zwolnienie przycisku. Shift nadal umożliwia lokalną obsługę terminala. Format współrzędnych pozostaje negocjowany osobno: klasyczny, częściowy UTF-8 1005 lub SGR 1006. Ograniczenia zakresu klasycznego formatu na ConPTY pozostają bez zmian.

Punkt odniesienia: [priorytet protokołów w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L392), [zdarzenia i modyfikatory](https://github.com/GNOME/vte/blob/0.76.0/src/vte.cc#L5575). Dwa scenariusze DUnitX sprawdzają stan, priorytet, save/restore, fragmentację i reset. Natywny odbiornik ConPTY porównuje naciśnięcia w klasycznym i SGR oraz brak ruchu/zwolnienia i modyfikatorów. URXVT 1015 dodano w 1.0.49.82. SGR-Pixels 1016 dodano w 1.0.50.83. Highlight i dalsze porównania protokołów nadal wymagają pracy.

Weryfikacja 1.0.47.80: formatter bez błędów i sprawdzony diff; 163/163 scenariusze DUnitX bez błędów i wycieków. Natywny odbiornik ConPTY potwierdził naciśnięcia X10 w klasycznym i SGR oraz brak raportów ruchu, zwolnienia i modyfikatorów. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie, bez zmiany DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.47.80-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Mysz na przewiniętej historii — 1.0.48.81

Zdarzenia myszy nad scrollbackiem nie są wysyłane do procesu terminala. Raporty dotyczą wyłącznie aktywnego ekranu, a numer wiersza jest liczony względem jego początku, nie początku przewiniętego widoku. Jeśli u góry widoku jest jeden wiersz historii, pierwszy widoczny wiersz aktywnego ekranu raportuje wiersz 1, a nie 2. Powrót wskaźnika z historii unieważnia filtr poprzedniej komórki.

Przy włączonym śledzeniu myszy historia nadal pozwala lokalnie kliknąć, zaznaczyć słowo dwuklikiem, przeciągnąć zaznaczenie i przewijać kółkiem. Zaznaczenie rozpoczęte w historii może zakończyć się nad aktywnym ekranem bez wysłania zwolnienia do procesu. Shift nadal wymusza lokalną obsługę także nad aktywnym ekranem.

Punkt odniesienia: [feed_mouse_event w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vte.cc#L5575). Nowy scenariusz DUnitX sprawdza lokalne zaznaczenie i kółko. Rozszerzony natywny odbiornik ConPTY potwierdza brak raportów dla historii, współrzędne pierwszego aktywnego wiersza po przewinięciu i pierwszy raport po powrocie z historii. Dalsze porównania menu i zachowania przy zmianie zawartości podczas przeciągania pozostają do wykonania.

Weryfikacja 1.0.48.81: formatter bez błędów i sprawdzony diff; 164/164 scenariusze DUnitX bez błędów i wycieków. Test widoku potwierdził zaznaczanie i kółko w historii, a natywny odbiornik ConPTY brak raportów scrollbacku i prawidłowe współrzędne aktywnego ekranu. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie, bez zmiany DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.48.81-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Format myszy URXVT 1015 — 1.0.49.82

DECSET/DECRST 1015 negocjuje dziesiętny format URXVT niezależnie od trybu śledzenia. Raport ma postać CSI Cb ; Cx ; Cy M: Cb zawiera kod przycisku powiększony o 32, a współrzędne są od 1. Zwolnienie używa kodu 3 z zachowaniem bitów modyfikatorów i końcowego M. Format nie ma limitu 95/2015 ani luk C1 istniejących w ścieżce klasycznej i częściowym 1005 portu; nadal obowiązuje geometria terminala.

Gdy 1016 jest wyłączony, przy kilku bitach kodowania włączonych jednocześnie port wybiera SGR 1006, następnie URXVT 1015, potem UTF-8 1005 i format klasyczny. Wyłączenie wyższego formatu przywraca włączony niższy. Jest to jawny priorytet tej implementacji, nie deklaracja jednakowego zachowania wszystkich terminali. Samo kodowanie nie włącza śledzenia.

DECRQM raportuje 1015, XTSAVE/XTRESTORE obsługuje true i false, a RIS/DECSTR kasują stan i zapis. Zmiana 1015 unieważnia filtr ruchu w tej samej komórce. W tym etapie zakres save/restore obejmował czternaście identyfikatorów; 1016 zwiększa go do piętnastu.

Punkt odniesienia: [URXVT w dokumentacji xterm](https://invisible-island.net/xterm/ctlseqs/ctlseqs.html#h3-Extended-coordinates). Dwa scenariusze DUnitX sprawdzają fragmentację, raporty trybów, niezależność, save/restore i reset. Natywny odbiornik ConPTY porównuje kolumnę 2016, modyfikatory, zwolnienie i priorytet/przywracanie SGR oraz URXVT. SGR-Pixels 1016 dodano w 1.0.50.83; dalsze porównania protokołów pozostają do wykonania.

Weryfikacja 1.0.49.82: formatter bez błędów i sprawdzony diff; 166/166 scenariuszy DUnitX bez błędów i wycieków. Natywny odbiornik ConPTY potwierdził dziesiętne współrzędne URXVT dla kolumny 2016, modyfikatory, zwolnienia i powrót po wyłączeniu SGR. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie, bez zmiany DPROJ podczas budowania. Oba EXE mają wersję 1.0.49.82. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.49.82-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Raporty myszy w pikselach SGR-Pixels 1016 — 1.0.50.83

DECSET/DECRST 1016 włącza pikselowe współrzędne raportów SGR, niezależnie od bitu 1006. Format używa CSI < przycisk ; x ; y M/m. Pozycje są od 1 względem obszaru komórek aktywnego ekranu, bez czteropikselowego marginesu widoku. Przy przewiniętej historii uwzględnione jest przesunięcie do aktywnego ekranu; zdarzenia historii nadal pozostają lokalne. Pozycja jest ograniczana do obszaru komórek.

Priorytet kodowania w porcie: piksele 1016 → SGR 1006 → URXVT 1015 → UTF-8 1005 → klasyczny. Sam bit kodowania nie włącza śledzenia. DECRQM raportuje 1016, save/restore zachowuje true i false, RIS/DECSTR kasują stan i zapis. W tej wersji zakres save/restore obejmował piętnaście identyfikatorów; 1007 zwiększa go do szesnastu w 1.0.51.84.

Filtr powtórzeń porównuje w tym trybie piksele, więc ruch wewnątrz jednej komórki generuje nowy raport, a powtórzenia tego samego piksela są pomijane. Po wyłączeniu 1016 wraca porównywanie komórek. Zmiana formatu unieważnia filtr.

Punkt odniesienia: [SGR-Pixels w dokumentacji xterm](https://invisible-island.net/xterm/ctlseqs/ctlseqs.html#h3-Extended-coordinates). Dwa scenariusze DUnitX obejmują negocjację, niezależne flagi, fragmentację, save/restore i reset. Natywny odbiornik ConPTY sprawdza ruch co piksel, tłumienie duplikatów, zwolnienie, priorytet i powrót do komórek oraz współrzędne przy przewiniętej historii. Dalsze testy DPI, skalowania fontów i highlight tracking pozostają do wykonania.

Weryfikacja 1.0.50.83: formatter bez błędów i sprawdzony diff; 168/168 scenariuszy DUnitX bez błędów i wycieków. Natywny odbiornik ConPTY potwierdził ruch co piksel, pomijanie duplikatów, zwolnienia, priorytet 1016 i powrót do komórek oraz piksele przy przewiniętej historii. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie, bez zmiany DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.50.83-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Alternate Scroll Mode 1007 — 1.0.51.84

Na ekranie alternatywnym włączony tryb 1007 zamienia kółko na sekwencje strzałek góra/dół, jeśli raportowanie myszy nie przejęło zdarzenia. W stanie domyślnym i po RIS/DECSTR tryb jest włączony, jak w VTE. DECSET/DECRST steruje nim niezależnie od wyboru ekranu i trybów myszy; DECRQM raportuje stan, a XTSAVE/XTRESTORE zapisuje true i false. Obsługiwany zakres zapisu obejmuje szesnaście trybów.

Sekwencje korzystają z tego samego kodowania co klawiatura: zwykłe CSI A/B, aplikacyjne SS3 A/B przy DECCKM oraz parametry Alt/Ctrl. Jeden odebrany impuls kółka wysyła ceil(liczba_wierszy/10) strzałek, co najmniej jedną. Raportowanie myszy ma pierwszeństwo. Shift zachowuje lokalne przewijanie, a zerowy WheelDelta nie powoduje wejścia. Ekran główny nadal przewija historię lokalnie.

Punkt odniesienia: [kółko na ekranie alternatywnym w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vte.cc#L9373), [domyślny tryb 1007](https://github.com/GNOME/vte/blob/0.76.0/src/modes.py#L1106) i [Alternate Scroll w xterm](https://invisible-island.net/xterm/ctlseqs/ctlseqs.html#h3-Wheel-mice). Dwa scenariusze DUnitX sprawdzają fragmentację, domyślny stan, zapis i reset. Natywny odbiornik ConPTY negocjuje DECCKM z procesu potomnego i porównuje strzałki normalne/aplikacyjne, modyfikatory, pierwszeństwo myszy i brak wejścia po wyłączeniu 1007 lub przy Shift/zerowej delcie. Akumulację częściowych delt i kilku skoków w jednym zdarzeniu dodano w 1.0.52.85 (opis poniżej).

Weryfikacja 1.0.51.84: formatter bez błędów i sprawdzony diff; 170/170 scenariuszy DUnitX bez błędów i wycieków. Natywny odbiornik ConPTY potwierdził strzałki normalne i aplikacyjne, modyfikatory, pierwszeństwo raportów myszy oraz brak wejścia po wyłączeniu 1007 i przy Shift/zerowej delcie. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie, bez zmiany DPROJ podczas budowania. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.51.84-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Częściowe ruchy kółka — 1.0.52.85

Widok sumuje dodatnie i ujemne delty zgodnie z progiem Windows `WHEEL_DELTA = 120`. Niepełny ruch pozostaje w akumulatorze; zmiana kierunku odejmuje go, a delta ±240 wykonuje dwa skoki. Dotyczy to historii, raportów myszy oraz strzałek Alternate Scroll. Każdy skok zachowuje dotychczasową liczbę przewijanych wierszy lub strzałek. Zerowa delta nie wysyła wejścia.

Akumulator jest zerowany po przypięciu sesji i zmianie rozmiaru. Zmiana odbiorcy (historia, aplikacja, Alternate Scroll), modyfikatorów, ekranu, DECCKM lub rewizji protokołu myszy odrzuca resztę przy kolejnym ruchu. Zapobiega to dokończeniu ruchu rozpoczętego w innym kontekście. To przewijanie skokowe z akumulacją precyzyjnego kółka, bez animacji przewijania pikselowego.

Test odbiornika ConPTY porównuje dokładne sekwencje dla delt częściowych, przeciwnych i wielokrotnych, a scenariusz historii sprawdza brak przewijania przed osiągnięciem progu. Punkt odniesienia: [obsługa kółka w Windows](https://learn.microsoft.com/en-us/windows/win32/learnwin32/other-mouse-operations).

Weryfikacja 1.0.52.85: formatter bez błędów, sprawdzony diff i integralność źródeł; 170/170 scenariuszy DUnitX, bez błędów i wycieków. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Budowanie nie zmieniło DPROJ. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.52.85-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Oczekujące zawinięcie ukrytego ekranu głównego — 1.0.53.86

Powrót z ekranu alternatywnego przywraca zapamiętany stan oczekującego zawinięcia ekranu głównego. Dla 47/1047 pełny ostatni wiersz nie traci tego stanu: następny znak przechodzi do nowego wiersza zamiast nadpisywać prawą komórkę. Tryb 1049 nadal przywraca pełny stan zapisany przez DECSC.

Zmiana szerokości podczas wyświetlania ekranu alternatywnego przekazuje oczekujące zawinięcie ukrytego ekranu głównego do reflow i zachowuje wynik mapowania. Testy obejmują powrót po 47/1047/1049 bez zmiany rozmiaru oraz zwężenie z 6 do 3 kolumn w 47/1047. Nie oznacza to ukończenia całej macierzy ekranów: zachowanie zawartości i czyszczenia w poszczególnych wariantach nadal wymaga osobnych prac. Mapowanie zapisu DECSC ekranu głównego, w tym powrotu z 1049, dodano w 1.0.54.87 (opis poniżej).

Weryfikacja 1.0.53.86: formatter bez błędów, sprawdzony diff i integralność źródeł; 172/172 scenariusze DUnitX, bez błędów i wycieków. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Budowanie nie zmieniło DPROJ. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.53.86-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Reflow zapisanego kursora ekranu głównego — 1.0.54.87

Reflow przelicza teraz dwie pozycje: bieżący kursor oraz zapis DECSC ekranu głównego (współdzielony z CSI s/u i 1048). Mapowanie obejmuje kolumnę, wiersz i oczekujące zawinięcie. Działa też przy ukrytym ekranie głównym, dlatego powrót przez 1049 korzysta z pozycji przeliczonej do nowej szerokości. Pozycja poza nowym widocznym ekranem jest ograniczana do jego granic.

Zapisany kolor, atrybuty, zestawy znaków i tryby nie są zastępowane stanem bieżącego kursora. Zapis w pustej części wiersza lub poniżej ostatniego tekstu uczestniczy w ustalaniu zakresu reflow. Testy sprawdzają zwężenie pełnego wiersza z 6 do 3 kolumn po DECSC i przy aktywnym 1049, a także niezależność bieżącego kursora i zachowanie koloru oraz DEC Special Graphics po DECRC.

Pozostają dalsze przypadki mapowania przy obcinaniu historii, szerokich grafemach i marginesach oraz pełna macierz ekranów alternatywnych. Ta zmiana nie dodaje reflow ekranu alternatywnego; jest on nadal przycinany lub rozszerzany jako siatka.

Weryfikacja 1.0.54.87: formatter bez błędów, sprawdzony diff i integralność źródeł; 174/174 scenariusze DUnitX, bez błędów i wycieków. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Budowanie nie zmieniło DPROJ. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.54.87-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Szerokie znaki przy przycinaniu ekranu alternatywnego — 1.0.55.88

Zwężenie siatki ekranu alternatywnego usuwa widoczną część szerokiego znaku, jeśli jego komórka kontynuacji wypada poza nową prawą krawędzią. Wcześniej pozostawał samotny początek znaku bez drugiej komórki. Ponowne poszerzenie nie odtwarza przyciętej zawartości. Znaki mieszczące się w całości zachowują tekst, kontynuację i atrybuty.

Dwa scenariusze DUnitX obejmują CJK i emoji przy szerokościach 1–4 kolumn, poszerzenie po przycięciu, zachowanie całego znaku na krawędzi i jego koloru oraz niezależność zawartości ekranu głównego. To naprawa integralności siatki; ekran alternatywny nadal nie ma reflow. Pozostają pełna macierz 47/1047/1049 i porównania renderowania z VTE. Ograniczanie zapisu kursora alternatywnego do zmienionej siatki dodano w 1.0.56.89 (opis poniżej).

Weryfikacja 1.0.55.88: formatter bez błędów, sprawdzony diff i integralność źródeł; 176/176 scenariuszy DUnitX, bez błędów i wycieków. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Budowanie nie zmieniło DPROJ. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.55.88-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Zapis kursora ekranu alternatywnego po zmianie rozmiaru — 1.0.56.89

Zmiana rozmiaru ogranicza zapisane współrzędne DECSC ekranu alternatywnego do nowej siatki. Po zwężeniu i ponownym poszerzeniu DECRC nie przywraca już pozycji z obszaru, który został przycięty. Dotyczy to również wspólnego zapisu używanego przez CSI s/u i 1048. Kolory, atrybuty i tryby zapisu pozostają zachowane.

Zapisane oczekujące zawinięcie pozostaje aktywne tylko wtedy, gdy zapisana kolumna nadal odpowiada prawej krawędzi. Zwężenie usuwa nieaktualne zawinięcie, a zmiana samej wysokości je zachowuje. Dwa scenariusze DUnitX sprawdzają zwężenie i poszerzenie obu wymiarów, pozycję odtworzenia, kolor oraz drukowanie po odtworzeniu z zawinięciem i bez niego.

Ekran alternatywny nadal jest przycinany jako siatka, bez reflow. Pełna macierz mieszanych przełączeń 47/1047/1049, czyszczenia i wielokrotnych zapisów oraz porównania z uruchomionym VTE pozostają do wykonania.

Weryfikacja 1.0.56.89: formatter bez błędów, sprawdzony diff i integralność źródeł; 178/178 scenariuszy DUnitX, bez błędów i wycieków. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Budowanie nie zmieniło DPROJ. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.56.89-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Granica historii po ED 1 — 1.0.57.90

Zwykłe `CSI 1 J` (kasowanie od początku ekranu do kursora) przerywa logiczne połączenie ostatniego wiersza historii z ekranem. Usuwa na tej granicy znaczniki miękkiego zawinięcia i wypełnienia przed szerokim znakiem. Nie usuwa tekstu historii ani nie przesuwa kursora. Nowy tekst nie jest przez to sklejany z dawnym akapitem podczas kopiowania i reflow.

Testy obejmują ASCII, zawinięcie przed CJK, podawanie sekwencji znak po znaku, odczyt logicznego wiersza i zmianę szerokości po kasowaniu. Kasowanie na ekranie alternatywnym pozostawia połączenia ukrytej historii głównej bez zmian. Selektywne DECSED `CSI ? 1 J` nie otrzymuje tej zmiany; jego dalsza macierz ochrony i granic akapitów pozostaje osobnym zadaniem.

Punkt odniesienia: [clear_above_current w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L287), gdzie kasowanie powyżej kursora zamyka miękkie zawinięcie wiersza nad obszarem zapisu. Pełne zachowanie ED 2 i pozostałych wariantów kasowania nadal wymaga dalszych porównań.

Weryfikacja 1.0.57.90: formatter bez błędów, sprawdzony diff i integralność źródeł; 180/180 scenariuszy DUnitX, bez błędów i wycieków. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Budowanie nie zmieniło DPROJ. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.57.90-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## EL 0 na pełnym wierszu — 1.0.58.91

Zwykłe `CSI K` i `CSI 0 K` zachowują oczekujące zawinięcie po zapełnieniu wiersza. Kursor logicznie znajduje się wtedy za prawą krawędzią: kasowanie nie usuwa ostatniego znaku ani jego komórki kontynuacji i nie zmienia tła tej komórki. Kolejny znak przechodzi do następnego wiersza. Zwykłe EL 0 zamyka też istniejące miękkie połączenie kasowanego wiersza z następnym, zgodnie z VTE.

To świadome zachowanie VTE, różniące się w tym przypadku od ścisłej emulacji xterm. Punkt odniesienia: [clear_to_eol w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L670). EL 1, EL 2 i selektywne DECSEL nadal anulują oczekujące zawinięcie; jawne przesunięcie kursora na ostatnią kolumnę pozwala zwykłemu EL 0 wymazać znak w tej kolumnie.

Dwa scenariusze DUnitX obejmują ASCII i CJK, sekwencje podawane znak po znaku, oba zapisy EL 0, zachowanie tła i następnego drukowanego znaku, tekst logicznego akapitu oraz pozostałe warianty kasowania. Pełne porównanie kasowania, ochrony komórek i granic akapitów pozostaje do dalszych prac.

Weryfikacja 1.0.58.91: formatter bez błędów, sprawdzony diff i integralność źródeł; 182/182 scenariusze DUnitX, bez błędów i wycieków. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Budowanie nie zmieniło DPROJ. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.58.91-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## ECH zachowuje granicę zawiniętego akapitu — 1.0.59.92

`CSI Ps X` zastępuje komórki spacjami, zachowując miękkie połączenie bieżącego wiersza z następnym. Wcześniej wymazanie ostatniej komórki usuwało także znacznik akapitu i wprowadzało dodatkowy podział podczas kopiowania oraz reflow. Ochrona integralności szerokiego znaku pozostaje aktywna: kasowanie jego kontynuacji usuwa cały znak.

Wymazanie wypełnienia przed zawiniętym CJK zamienia je w zwykłą spację, zachowując połączenie wierszy. ECH nadal nie przesuwa kursora i anuluje oczekujące zawinięcie pełnego wiersza. Testy sprawdzają ASCII, CJK, domyślny parametr, zero, duży zakres, fragmentację sekwencji, tło wymazanych komórek, kopiowany tekst i reflow.

Punkt odniesienia: [erase_characters w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L794), które wymienia komórki bez zamykania miękkiego połączenia wiersza. Dalsza macierz kasowania i selektywnej ochrony oraz pełna zgodność renderowania pozostają do wykonania.

Weryfikacja 1.0.59.92: formatter bez błędów, sprawdzony diff i integralność źródeł; 184/184 scenariusze DUnitX, bez błędów i wycieków. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Budowanie nie zmieniło DPROJ. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.59.92-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## CTC — sterowanie tabulatorami — 1.0.60.93

Zwykłe `CSI W` i `CSI 0 W` ustawiają przystanek w bieżącej kolumnie, `CSI 2 W` usuwa go, a `CSI 4 W` i `CSI 5 W` usuwają wszystkie przystanki. Współdzielą stan z HT, HTS, TBC i DECST8C. CTC nie przesuwa kursora ani nie anuluje oczekującego zawinięcia; przy pełnym wierszu korzysta z widocznej ostatniej kolumny.

Zgodnie z VTE opcje przystanków wierszowych 1/3/6 są ignorowane. Używany jest pierwszy parametr polecenia. Prywatne `CSI ? 5 W` pozostaje odrębnym DECST8C, przywracającym domyślne tabulatory co osiem kolumn. Testy sprawdzają domyślny i jawny parametr zero, fragmentację, ustawienie i usunięcie przystanku, oba warianty wyczyszczenia wszystkich oraz zachowanie zawinięcia i ignorowanie opcji wierszowych.

Punkt odniesienia: [CTC w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L1831). Smart tabs zachowujące znak tabulacji podczas kopiowania i pełna macierz tabulatorów przy zmianach geometrii pozostają do wykonania.

Weryfikacja 1.0.60.93: formatter bez błędów, sprawdzony diff i integralność źródeł; 186/186 scenariuszy DUnitX, bez błędów i wycieków. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Budowanie nie zmieniło DPROJ. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.60.93-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## DECRQSS — odczyt poziomego zakresu — 1.0.61.94

Żądanie `DCS $q s ST` otrzymuje odpowiedź `DCS 1$r 1;Ns ST`, gdzie N jest aktualną liczbą kolumn. Terminal nie obsługuje jeszcze ustawiania poziomych marginesów, więc raportuje pełną szerokość. Raport aktualizuje się po zmianie rozmiaru i działa na obu ekranach bez zmiany pozycji kursora, tekstu ani oczekującego zawinięcia.

Identyfikator musi być dokładnie `s`; parametry, prefiksy i dodatkowe bajty pośrednie otrzymują negatywną odpowiedź DECRQSS. Testy sprawdzają fragmentację, zmianę szerokości, ekran alternatywny, zachowanie zawinięcia i odrzucanie niepoprawnych żądań. Natywny odbiornik ConPTY porównuje dokładną odpowiedź dostarczoną procesowi potomnemu.

Punkt odniesienia: [DECRQSS DECSLRM w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L3531). Sam raport nie oznacza implementacji DECLRMM/DECSLRM ani przesuwania i edycji w poziomych marginesach; te funkcje pozostają do wykonania.

Weryfikacja 1.0.61.94: formatter bez błędów, sprawdzony diff i integralność źródeł; 188/188 scenariuszy DUnitX, bez błędów i wycieków. Natywny odbiornik ConPTY potwierdził dokładną odpowiedź DECRQSS dla poziomego zakresu. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Budowanie nie zmieniło DPROJ. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.61.94-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## Zapytania o tytuł okna i ikony — 1.0.62.95

`CSI 20 t` otrzymuje `OSC L ST`, a `CSI 21 t` — `OSC l ST`, bez treści tytułu. To zachowanie VTE: raport jest zawsze pusty, także gdy OSC 0/2 ustawiło tytuł zakładki. Zapytanie nie modyfikuje wyświetlanego tytułu, stosu tytułów, tekstu ani oczekującego zawinięcia.

Port przyjmuje pojedynczy parametr 20 lub 21; dodatkowe parametry, prywatne prefiksy i podparametry nie uruchamiają raportu. Testy obejmują fragmentację, niepusty tytuł, przywrócenie ze stosu, dalsze drukowanie po pełnym wierszu i nieobsługiwane postacie zapytania. Natywny odbiornik ConPTY porównuje dokładne odpowiedzi obu zapytań.

Punkt odniesienia: [raporty tytułów w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L8510). Osobny tytuł ikony, indeksowane sloty stosu i pozostałe operacje okienne nadal pozostają poza tym zakresem.

Weryfikacja 1.0.62.95: formatter bez błędów, sprawdzony diff i integralność źródeł; 190/190 scenariuszy DUnitX, bez błędów i wycieków. Natywny odbiornik ConPTY potwierdził obie puste odpowiedzi OSC na zapytania o tytuły. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie. Budowanie nie zmieniło DPROJ. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.62.95-Win64.zip z pasującymi EXE/PDB. Weryfikacja lokalna.

## DECREQTPARM — parametry terminala — 1.0.63.96

`CSI x` i `CSI 0 x` otrzymują `CSI 2;1;1;120;120;1;0 x`, a `CSI 1 x` — `CSI 3;1;1;120;120;1;0 x` (spacje przed końcowym x są tu tylko zapisem czytelnym). Są to stałe parametry emulowane zgodnie z VTE: brak parzystości, osiem bitów i historyczne kody szybkości 120. Nie opisują pomiaru przepustowości ConPTY ani ustawień fizycznego portu szeregowego.

Raport nie zmienia kursora, tekstu, atrybutów ani oczekującego zawinięcia. Odpowiedzi 2/3, pozostałe wartości, dodatkowe parametry, prefiksy i podparametry są ignorowane. Nie jest włączane samoczynne wysyłanie raportów. Wieloparametrowe polecenie WYCDIR o tym samym znaku końcowym pozostaje nieobsługiwane.

Testy sprawdzają podawanie sekwencji znak po znaku, obie odpowiedzi, pobranie odpowiedzi tylko raz, dalsze drukowanie i brak pętli po odebraniu raportu. Natywny odbiornik ConPTY porównuje obie sekwencje dostarczone procesowi potomnemu. Punkt odniesienia: [DECREQTPARM w VTE 0.76.0](https://github.com/GNOME/vte/blob/0.76.0/src/vteseq.cc#L3164). Pozostałe raporty stanu i pełne pokrycie VTE/xterm nadal wymagają dalszych prac.

## Klawiatura, bieżący katalog sesji i monitor — 1.0.63.96

- Schowek: Ctrl+Insert i Ctrl+Shift+Insert kopiują zaznaczenie; Shift+Insert wkleja. Są dodatkowymi aliasami obok konfigurowanych Ctrl+Shift+C/V. Fizyczny Insert klawiatury numerycznej nie jest przechwytywany jako alias.
- Numpad: operatory /, *, -, +, separator dziesiętny i rozszerzony Enter są kodowane jawnie. Tryb aplikacyjny zachowuje sekwencje SS3, tryb zwykły wysyła tekst; separator pochodzi z ustawień Windows. Wygenerowany WM_CHAR jest tłumiony tylko dla obsłużonego klawisza. Każdy kolejny KeyDown zeruje poprzednią flagę, co usuwa gubienie pierwszego znaku po klawiszu bez WM_CHAR.
- Katalog: przed serializacją odbierane są oczekujące dane, a właściwość Directory odświeża katalog żywego procesu Win64. Dla wrappera git-zsh odczytywany jest proces zsh.exe należący do tego samego zadania. Odczyt jest bez zapisu do pamięci procesu; niepowodzenie zachowuje ostatnią znaną lokalizację. Bash/Zsh synchronizują katalog Windows dla zwykłych ścieżek systemu plików.
- PowerShell: domyślny profil zachowuje istniejącą funkcję prompt i dołącza raport OSC 7 dla dostawcy FileSystem. Starsze sesje ze standardowym argumentem -NoLogo otrzymują tę integrację przy odtwarzaniu. Własne argumenty/powłoki i wirtualne katalogi MSYS wymagają dalszych integracji. Plik URI zachowuje znak + zamiast zamieniać go w spację.
- Odtwarzanie: zapamiętany katalog jest katalogiem startowym nowego procesu. Nie są przywracane procesy ani pamięć terminala.
- Monitor: ApplySettings wybiera monitor otwartego okna zamiast aktualnej pozycji myszy. Wybór według myszy jest ponawiany przy pokazaniu ukrytego okna, również bez animacji.

Testy obejmują rzeczywiste kopiowanie i wklejenie komendy do CMD, dokładny strumień numpada odebrany przez ConPTY, brak utraty znaku po braku WM_CHAR, odczyt katalogów CMD/PowerShell/Bash/Zsh oraz zapis i odtworzenie CMD/PowerShell w ścieżce ze spacją i +. Sprawdzenie utrzymania monitora wykonuje wariant między ekranami, jeżeli środowisko udostępnia co najmniej dwa monitory. Test przekazywania fokusu zachowuje asercje i jawnie przygotowuje kolejki wejścia Windows.

Odczyt katalogu korzysta z wewnętrznego układu PEB/parametrów procesu Win64 i jest sprawdzany na bieżącym Windows; zmiana tego układu w przyszłym systemie może wymagać dostosowania. Odnośniki: [NtQueryInformationProcess](https://learn.microsoft.com/en-us/windows/win32/api/winternl/nf-winternl-ntqueryinformationprocess), [synchronizacja CWD w Git for Windows/MSYS](https://github.com/git-for-windows/msys2-runtime/blob/main/winsup/cygwin/path.cc#L4780).

Zmienione jednostki zostały sformatowane bieżącym profilem doFormat.bat. Profil zmienił również wcięcia w tych plikach; kontrola diffu bez białych znaków oddziela te zmiany od implementacji. Pozostałych jednostek nie formatowano.

Weryfikacja końcowa 1.0.63.96 (27 listopada 2026): 196/196 scenariuszy DUnitX, bez błędów i wycieków. Sprawdzono katalogi CMD, PowerShell, Bash i Zsh, zapis/odtworzenie CMD i PowerShella, skróty schowka oraz dokładny strumień numpada w ConPTY. Środowisko udostępniało trzy monitory; test utrzymania otwartego okna na wybranym ekranie wykonał wariant między monitorami. Cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie, bez zmiany DPROJ podczas budowania. Formatter bez błędów; sprawdzony diff, w tym bez zmian białych znaków. Raport: bin/tests/test-results.xml. Pakiet: bin/guake-1.0.63.96-Win64.zip z pasującymi EXE/PDB.

## Wejście klawiatury, fokus okna i stabilność sesji — 1.0.64.97

- Tłumienie znaków po skrótach i klawiaturze numerycznej jest zerowane także na `WM_KEYUP`, `WM_SYSKEYUP`, `WM_SETFOCUS`, `WM_KILLFOCUS` i przy ponownym `Bind`, wraz z osieroconym wysokim surogatem UTF-16. Eliminuje to połykanie pierwszego znaku przekazanego bezpośrednio przez `WM_CHAR` (np. IME, Alt+Numpad, emoji) po skrócie bez `WM_CHAR`.
- `TfraTerminal.Send`, `KeyDown`, `KeyPress` oraz raportowanie fokusu odczytują najpierw oczekujące wyjście ConPTY i odpowiadają na bieżące zapytania VT (np. `CSI 6 n` / `DA`) przed wysłaniem pierwszych wpisywanych znaków; wykrywają też świeżo zakończony proces zamiast zgłaszać `EInvalidOpException`.
- Poprawiono obsługę klawiszy: `Shift+Tab` tłumi następcze `WM_CHAR(#9)` po wysłaniu `CSI Z`, `Ctrl+Space` wysyła `NUL` (`#0`), `Alt+<znak>` jest obsługiwane z `WM_SYSCHAR` (z poszanowaniem `CompatBackspace` i `NewLineMode`), a `VK_DELETE` respektuje ustawienie `compat-delete`.
- Pasek kart (`tabBar`) ma `TabStop = False` i oddaje fokus aktywnej ramce terminala (`TabBarEnter`, `TabMouseUp`). `FormShow`, `FormActivate`, `WM_HOTKEY` (`show-focus`), zamknięcie dialogów oraz `frmSearch` przywracają fokus terminala, a zabłąkane `WM_KEYDOWN`/`WM_CHAR`/`WM_SYSKEYDOWN`/`WM_SYSCHAR` trafiające bezpośrednio do `frmMain` są przekazywane do aktywnego terminala. Druga instancja CLI przekazuje głównej instancji uprawnienie `AllowSetForegroundWindow`.
- Usunięto przedwczesne `ClearTerminalViews` przed `NewTab`/`Split`/`SelectTab`, dzięki czemu nieudane uruchomienie powłoki nie zostawia pustego panelu, a aktywny widok nie znika przed utworzeniem nowej sesji. Akcja `new-tab-cwd` jawnie przekazuje bieżący katalog również przy wyłączonym `open-tab-cwd`.
- Środowisko sesji `gsZsh` używa `Profile.GitSdkRoot` zamiast ścieżki względnej od katalogu `git-zsh.exe`. `PrepareAsciiClips` obsługuje terminal o szerokości 1 kolumny, a porównywanie wierszy cache korzysta z `LinesEqual` zamiast `CompareMem` na rekordach z polami `String`.
- Dodano plik `GEMINI.md` odwołujący się do `@AGENTS.md`. Test `GitShellLiveDirectory` porównuje ścieżki kanoniczne (`GetFinalPathNameByHandleW`), co eliminuje fałszywy błąd przy katalogach pod NTFS junction.

Weryfikacja 1.0.64.97 (29 listopada 2026): formatter `doFormat.bat` bez błędów na wszystkich zmienionych jednostkach, DFM w UTF-8 z BOM; cztery projekty Win64 Debug oraz aplikacja i wrapper Win64 Release zbudowane poprawnie do katalogu izolowanego (działające `bin\Win64\git-zsh.exe` blokowało domyślny katalog wyjściowy), bez modyfikacji DPROJ podczas budowania. Testy DUnitX: 197/198 zaliczonych, 0 wycieków (w tym dwa nowe testy regresyjne dla klawiatury, zapytań DSR, fokusu i zachowania widoków); jedyne niepowodzenie dotyczy `RefocusAndLazyHideRespectForeground` w środowisku bez aktywnego okna pierwszego planu (`GetForegroundWindow = 0`).
