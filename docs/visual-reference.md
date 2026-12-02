# Wzorzec interfejsu Guake

Wzorzec: oryginalny Guake 3.9.1.dev0 uruchomiony na Manjaro w VirtualBox. Zrzuty przekazane przez użytkownika 14 listopada 2026 uzupełniają lokalne źródła `../guake/guake/data/prefs.glade`, `prefs.py`, `menus.py` i `dialogs.py`.

## Preferencje

Nagłówek zawiera oryginalną ikonę, tytuł właściwości Guake i opis. Po lewej znajduje się dziewięć kategorii: Ogólne, Główne okno, Powłoka, Przewijanie, Wygląd, Skróty klawiszowe, Szybkie otwieranie, Zaczepy i Zgodność. Zawartość zmienia się po prawej, a przycisk Zamknij pozostaje na dole po prawej. W porcie pasek boczny jest kontrolką VCL zdefiniowaną w DFM; istniejące strony przechowują kontrolki i powiązania ustawień.

Wnętrza stron wymagają jeszcze dalszego dopasowania odstępów, grupowania i proporcji do zrzutów. Natywne kontrolki, czcionki i kolory systemowe Windows różnią się od motywu GTK Manjaro. Przejście testów nie oznacza zgodności piksel w piksel.

## Pasek i menu kart

Jasny pasek kart ma przyciski nowej karty i listy otwartych kart po prawej. Lista powstaje z bieżących sesji, wskazuje aktywną kartę i wybiera po jej trwałym identyfikatorze. Windows używa natywnego menu zamiast popovera GTK z trójkątnym wskaźnikiem.

Menu karty: Nowa karta, Nowa karta z powłoką (rozszerzenie Windows), Zmień nazwę, Przywróć niestandardowe kolory, Zamknij. Reset indywidualnych kolorów pozostaje nieaktywny, dopóki port nie przechowuje palety dla konkretnej karty.

Menu terminala zachowuje kolejność kopiowania i wklejania, pełnego ekranu, podziałów, zamknięcia terminala, zapisu zawartości, resetu, integracji odnośników i Quick Open oraz preferencji, informacji i zakończenia programu. Zapis zawartości korzysta z dialogu DFM w `Src/DataModules`. Odnośniki i wyszukiwanie internetowe działają; Quick Open pozostaje nieaktywne.

Menu tray zawiera nową kartę, zapis i przywracanie kart, preferencje, informacje i zakończenie. Zapis i odtwarzanie sesji są widoczne jako nieaktywne polecenia; dodanie pozycji menu nie oznacza ukończenia tych funkcji.

## O programie i potwierdzenia

Okno informacji jest zwarte. Zachowuje logo, nazwę, wersję portu, opis, odnośnik i oryginalne prawa autorskie oraz wymagane wpisy portu Windows. Przyciski Zasługi i Licencja rozwijają panel od dołu. Kontrolki i timer animacji należą do DFM; animacja zmienia jedynie stan i granice istniejącego panelu. GPL i autorzy pozostają osobnymi widokami.

Zmiana nazwy karty to pojedyncze pole tekstowe z Anuluj i OK. Potwierdzenie zamknięcia pokazuje pytanie, pogrubione podsumowanie działających procesów i kart oraz przyciski Nie i Tak. Lista procesów zachowuje możliwość przewijania przy większej liczbie sesji.

## Weryfikacja

Scenariusze DUnitX sprawdzają przechodzenie między kategoriami, obecność oryginalnej ikony, stany animowanego panelu, zachowanie praw autorskich i GPL, kontekst poleceń oraz wybór karty przez jej identyfikator. Podglądy stron preferencji znajdują się w `bin/tests/preferences-preview`. Ostateczna zgodność wizualna i płynność animacji wymagają także obserwacji interaktywnej aplikacji Windows.

## Dalsze zrzuty skrótów i zmiany Windows

Zrzuty rozwiniętych i zwiniętych grup pokazują siedem sekcji: Ogólne, Zarządzanie kartami, Zarządzanie podziałem, Nawigacja, Wygląd, Schowek i Dodatkowe funkcje. Edytor portu odtwarza te grupy w tabeli z nagłówkami i znacznikami rozwinięcia. Klik nagłówka, Enter lub Spacja przełącza grupę, a strzałki lewo/prawo ją zwijają/rozwijają. Cztery skróty powłok Windows należą do zarządzania kartami.

Obszar pod kategoriami ma ten sam kolor co pasek nawigacji. Przyciski nowej karty i listy kart są TSpeedButton; ikona nowej karty pochodzi z `Src/Resources/add_tab.png`, a jej dane bitmapowe są w DFM. Podmenu powłok i cztery osobne skróty są dodatkiem Windows do pokazanego menu oryginalnego Guake.

Pasek Windows używa stylu `tsFlatButtons`: aktywna karta jest wyróżniona jak wciśnięty przycisk. Kontener paska nadal może znajdować się u góry lub u dołu okna zgodnie z preferencjami. Menu kart działa na kartach i pustym obszarze paska. Ikona nowej karty ma osobne menu czterech powłok pod prawym przyciskiem myszy; lewy przycisk zachowuje domyślną powłokę.

Menu zapisu i przywracania kart jest aktywne i korzysta z pliku sesji JSON. Animacja wysuwania jest rozszerzeniem Windows konfigurowanym na stronie ogólnej.

Powiadomienie startowe korzysta z tytułu „Terminal Guake”, oryginalnej ikony i nazwy głównego skrótu w treści. Kolejka Windows obejmuje również odtworzenie kart i komunikaty błędów. „Wyświetl” w trayu oznacza przełączenie widoczności, nie samo pokazanie. Okno terminala i proxy VCL mają pomijać pasek zadań oraz Alt+Tab przez cały czas działania.

Przezroczystość terminala jest obecnie składana dla samego tła i obrazu; tekst, zaznaczenie, jawne tła SGR i pasek kart zachowują krycie. Dodano animowane GIF-y. Pozostaje porównanie na rzeczywistym pulpicie i dalsza zgodność renderowania z VTE.

Pozycja Quick Open w menu terminala jest aktywna dla rozpoznanego, istniejącego pliku, gdy funkcja jest włączona w preferencjach. Ctrl+klik i zaznaczenie korzystają z tego samego parsera diagnostyki.

Pasek kart rysuje płaskie przyciski przez natywny motyw Windows. Ustawienie tab-close-buttons dodaje krzyżyki; aktywność w tle pogrubia tytuł zgodnie z okresami ignorowania z oryginału. Menu przywracania kolorów jest aktywne, gdy któryś panel karty ma własny kolor. Przezroczystość nadal obejmuje wyłącznie tło, a renderer ponownie wykorzystuje niezmienione panele.

### Zaznaczanie terminala

Rozszerzenie Windows 1.0.67.100 dodaje w DFM submenu „Nowa karta jako administrator” bezpośrednio obok „Nowa karta z powłoką”. Oba zawierają Zsh, Bash, CMD i PowerShell w tej samej kolejności. Submenu administratora występuje także w popup przycisku nowej karty. Nowa karta pozostaje w tym samym oknie i ma dopisek `[Administrator]`; systemowy prompt UAC nie jest formularzem aplikacji. Utrata aktywności podczas UAC nie uruchamia automatycznego chowania terminala.

Pojedynczy klik ustawia fokus bez zaznaczania znaku. Dwuklik zaznacza słowo, przeciągnięcie zaznacza zakres. Środkowy przycisk wkleja ostatnie zaznaczenie terminala w bieżącym miejscu wejścia powłoki; nie przestawia kursora według współrzędnych myszy. Shift omija raportowanie myszy do programu terminalowego.

### Fokus i chowanie

Przy aktywnym refocus główny skrót aktywuje widoczne, nieaktywne okno; kolejne użycie w aktywnym terminalu chowa okno. Lazy hide daje 300 ms na powrót fokusu. Otwarcie własnego dialogu lub menu nie powinno powodować schowania terminala. Test osobnego procesu potwierdza podstawowe przejścia Windows; zachowanie podczas IME i zmiany pulpitów wymaga dalszych obserwacji.

## Kursor bez fokusu — 1.0.36.69

Panel bez fokusu pozostawia stały obrys kursora blokowego; kreska i podkreślenie także nie migają. Powrót fokusu przywraca wypełnienie i wybrany tryb migania. Aktualny obrys GDI mieści się wewnątrz komórki; zewnętrzny obrys, wystające glify i kierunkowość jak w VTE wymagają dalszych porównań.

Rozszerzenie Windows 1.0.68.101 dodaje na stronie „Ogólne”, poniżej opcji animacji, checkbox „Automatycznie aktualizuj Guake po zamknięciu programu”. Jest statyczną kontrolką DFM z przewijaniem istniejącej strony; nie ma odpowiednika na zrzutach Manjaro. Gotowa paczka zgłaszana jest przez istniejący mechanizm powiadomień. Instalacja nie otwiera dodatkowego okna terminala; ewentualne UAC jest systemowe.
