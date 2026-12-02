# Guake dla Windows 1.0.67.100

## Nowości

- Menu „Nowa karta jako administrator” pozwala uruchomić Zsh, Bash, CMD lub PowerShell przez UAC. Karta pozostaje w tym samym oknie i otrzymuje oznaczenie `[Administrator]`; pozostałe karty zachowują swoje uprawnienia.
- Nowy `sudo.exe` uruchamia pojedyncze polecenie jako administrator. `sudo.exe -s` otwiera interaktywną powłokę wskazaną przez `SHELL`, a przy jej braku przez `COMSPEC`.
- Katalog Guake trafia do `PATH` nowych sesji, więc dostarczony wrapper jest dostępny również po zmianie katalogu roboczego.
- Wrapper zachowuje pełne argumenty: również puste wartości, spacje, Unicode, cudzysłowy, końcowe ukośniki i dosłowne `$*`. Program potomny otrzymuje bieżący katalog, środowisko oraz osobne stdin, stdout i stderr. Kod zakończenia wraca do wywołującej powłoki; odmowa UAC zwraca `1223`.

## Działanie i dystrybucja

`sudo` korzysta z istniejącej konsoli i przekierowań, dzięki czemu nie czyści ekranu przez uruchamianie dodatkowego ConPTY. Karty administratora mają osobne ConPTY. Pomocniki komunikują się przez lokalne potoki z kontrolą SID i PID; wymagane jest podniesienie tego samego konta użytkownika. Poświadczenia innego konta administratora nie otwierają tej sesji.

Anulowanie UAC nie dodaje pustej karty. Zapis sesji zachowuje informację o uprawnieniach; ponowne otwarcie karty administratora wymaga ponownego UAC. Nie jest wznawiana pamięć ani stan procesów.

Pakiet Win64 zawiera `guake.exe`, `git-zsh.exe`, `sudo.exe`, odpowiadające im PDB, tłumaczenia i licencje. Projekty IDE oraz skrypty budują i pakują oba wrappery. Numer wersji pozostaje niezmienny podczas samej kompilacji.

Pełna zgodność z VTE i oryginalnym Guake pozostaje w realizacji; aktualny zakres opisuje [stan portu](port-status.md).
