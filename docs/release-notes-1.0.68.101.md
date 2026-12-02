# Guake dla Windows 1.0.68.101

- Nowa opcja w preferencjach „Ogólne”: **Automatycznie aktualizuj Guake po zamknięciu programu**. Domyślnie jest wyłączona; ustawienie zapisuje się w INI jako `general/auto-update`.
- Po włączeniu Guake sprawdza najnowsze stabilne [wydanie GitHub](https://github.com/dj-mafiozo/guake-windows/releases/latest) w tle przy starcie i raz na dobę. Pobieranie nie blokuje terminala. Wersje porównywane są numerycznie; starsze wydania i prerelease nie zastępują bieżącej wersji.
- Paczka Win64 jest pobierana do `%LOCALAPPDATA%\Guake\Updates\`. Sprawdzane są SHA-256 z GitHub API, komplet EXE/PDB, wersje i architektura plików oraz dozwolone ścieżki ZIP.
- Gdy aktualizacja jest gotowa, Guake wyświetla powiadomienie. Instalator czeka na zakończenie procesu aplikacji, po zapisaniu sesji. Zachowuje INI i sesje oraz tworzy kopie zastępowanych plików. Błąd podmiany uruchamia odtwarzanie poprzednich plików.
- Wyłączenie opcji anuluje pobieranie i oczekującą instalację. Zamknięcie Guake przed zakończeniem pobierania nie instaluje niepełnej paczki. Po aktualizacji Guake nie uruchamia się samoczynnie. Chroniony katalog instalacji może wymagać UAC.

Pakiet zawiera `Guake-Update.ps1`, używany również przy aktualizacjach kolejnych wersji. Logi i kopie poprzednich plików pozostają w katalogu danej aktualizacji pod `%LOCALAPPDATA%\Guake\Updates\`. Zablokowany PowerShell, brak sieci albo brak poprawnej sumy SHA-256 pozostawia dotychczasową wersję aplikacji.

Weryfikacja: **217/217 testów DUnitX, bez wycieków**, pięć projektów Win64 Debug oraz aplikacja z oboma wrapperami Release i PDB. Sześć scenariuszy aktualizacji sprawdza metadane, archiwum, instalację, rollback, oczekiwanie na proces i opcję INI/DFM. Sprawdzono także rzeczywiste pobranie paczki GitHub z SHA-256, bez instalowania jej do używanej aplikacji.
