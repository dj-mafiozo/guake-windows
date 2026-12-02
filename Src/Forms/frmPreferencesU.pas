{$StackFrames On}

/// <summary>Udostępnia preferencje DFM z walidacją, tłumaczeniami i transakcyjnym zapisem.</summary>
Unit frmPreferencesU;

// Layout and behavior ported from Guake prefs.glade and prefs.py (GPL-2.0-or-later).

Interface

  Uses
    Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, System.Generics.Collections,
    Vcl.Forms, Vcl.Controls, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.Dialogs,
    Vcl.Samples.Spin, Vcl.Grids, Vcl.AppEvnts, Vcl.Graphics,
    Guake.Settings, Guake.Localization, Guake.Logging;

  Type
    /// <summary>Edytor preferencji DFM z walidacją i natychmiastowym zapisem.</summary>
    /// <threadsafety static="false" instance="false"/>
    /// <permission cref="System.Classes.MainThreadID">Obiekt jest używany przez główny wątek VCL; nie udostępnia własnej synchronizacji zmian stanu.</permission>
    TfrmPreferences = Class(TForm)
      /// <summary>Pole wyboru dla opcji: włączenie animacji wysuwania i chowania.</summary>
        ctlDropDownAnimation         : TCheckBox;
        /// <summary>Opcja pobierania aktualizacji GitHub i instalowania przy uruchamianiu Guake.</summary>
        ctlAutoUpdate                : TCheckBox;
        /// <summary>Pole liczbowe dla opcji: czas pełnej animacji okna w milisekundach.</summary>
        ctlDropDownAnimationDuration : TSpinEdit;
        /// <summary>Etykieta dla opcji: czas pełnej animacji okna w milisekundach.</summary>
        lblDropDownAnimationDuration : TLabel;
        /// <summary>Panel nagłówka okna preferencji.</summary>
        pnlHeader                    : TPanel;
        /// <summary>Ikona programu w nagłówku preferencji.</summary>
        imgHeader                    : TImage;
        /// <summary>Tytuł okna preferencji wewnątrz nagłówka.</summary>
        lblHeaderTitle               : TLabel;
        /// <summary>Opis przeznaczenia preferencji pod tytułem nagłówka.</summary>
        lblHeaderDescription         : TLabel;
        /// <summary>Lista kategorii przełączająca strony preferencji.</summary>
        navPages                     : TListBox;

        /// <summary>Panel przycisku zamknięcia preferencji.</summary>
        pnlFooter                       : TPanel;
        /// <summary>Przycisk zamknięcia bieżącego dialogu.</summary>
        btnClose                        : TButton;
        /// <summary>Kontener stron preferencji z ukrytymi nagłówkami kart.</summary>
        pages                           : TPageControl;
        /// <summary>Strona preferencji dla opcji: hierarchiczny rekord ogólnego zachowania Guake.</summary>
        tabGeneral                      : TTabSheet;
        /// <summary>Przewijany obszar ustawień ogólnych.</summary>
        scrollGeneral                   : TScrollBox;
        /// <summary>Grupa opcji uruchamiania i przywracania kart.</summary>
        grpGeneral0                     : TGroupBox;
        /// <summary>Pole wyboru dla opcji: odtwarzanie zapisanego układu przy uruchomieniu.</summary>
        ctlRestoreTabsStartup           : TCheckBox;
        /// <summary>Pole wyboru dla opcji: powiadomienie po odtworzeniu kart.</summary>
        ctlRestoreTabsNotify            : TCheckBox;
        /// <summary>Pole wyboru dla opcji: automatyczny zapis po zmianie układu sesji.</summary>
        ctlSaveTabsWhenChanged          : TCheckBox;
        /// <summary>Pole wyboru dla opcji: zezwolenie na odczyt obsługiwanej konfiguracji projektu .guake.yml.</summary>
        ctlLoadGuakeYml                 : TCheckBox;
        /// <summary>Grupa ogólnych opcji zachowania programu.</summary>
        grpGeneral1                     : TGroupBox;
        /// <summary>Pole wyboru dla opcji: włączenie powiadomień uruchomienia i zdarzeń programu.</summary>
        ctlUsePopup                     : TCheckBox;
        /// <summary>Pole wyboru dla opcji: włączenie dźwiękowego sygnału dzwonka.</summary>
        ctlUseAudibleBell               : TCheckBox;
        /// <summary>Pole wyboru dla opcji: autostart programu podczas logowania użytkownika.</summary>
        ctlStartAtLogin                 : TCheckBox;
        /// <summary>Pole wyboru dla opcji: sygnalizowanie aktywności nieaktywnej karty.</summary>
        ctlDisplayTabActivity           : TCheckBox;
        /// <summary>Etykieta dla opcji: okres ignorowania aktywności nowej karty, w sekundach.</summary>
        lblTabActivityNewTabGrace       : TLabel;
        /// <summary>Pole tekstowe dla opcji: okres ignorowania aktywności nowej karty, w sekundach.</summary>
        ctlTabActivityNewTabGrace       : TEdit;
        /// <summary>Etykieta dla opcji: okres ignorowania aktywności po utracie fokusu, w sekundach.</summary>
        lblTabActivityFocusLossGrace    : TLabel;
        /// <summary>Pole tekstowe dla opcji: okres ignorowania aktywności po utracie fokusu, w sekundach.</summary>
        ctlTabActivityFocusLossGrace    : TEdit;
        /// <summary>Etykieta dla opcji: wariant potwierdzania zamknięcia karty.</summary>
        lblPromptOnCloseTab             : TLabel;
        /// <summary>Lista wyboru dla opcji: wariant potwierdzania zamknięcia karty.</summary>
        ctlPromptOnCloseTab             : TComboBox;
        /// <summary>Pole wyboru dla opcji: potwierdzanie zakończenia całej aplikacji.</summary>
        ctlPromptOnQuit                 : TCheckBox;
        /// <summary>Pole wyboru dla opcji: widoczność ikony programu w zasobniku.</summary>
        ctlUseTrayicon                  : TCheckBox;
        /// <summary>Pole wyboru wizualnej sygnalizacji dzwonka terminala.</summary>
        ctlUseVisibleBell               : TCheckBox;
        /// <summary>Pole wyboru dla opcji: przeniesiona preferencja zestawów kart dla obszarów roboczych.</summary>
        ctlWorkspaceSpecificTabSets     : TCheckBox;
        /// <summary>Pole wyboru dla opcji: widoczność przycisków zamknięcia kart.</summary>
        ctlTabCloseButtons              : TCheckBox;
        /// <summary>Pole wyboru automatycznego kopiowania zaznaczenia.</summary>
        ctlCopyOnSelect                 : TCheckBox;
        /// <summary>Grupa ustawień poleceń i wyszukiwania internetowego.</summary>
        grpGeneral2                     : TGroupBox;
        /// <summary>Pole wyboru dla opcji: przeniesiona preferencja domyślnego motywu systemowego.</summary>
        ctlGtkUseSystemDefaultTheme     : TCheckBox;
        /// <summary>Etykieta dla opcji: przeniesiona nazwa motywu GTK przechowywana dla zgodności ustawień.</summary>
        lblGtkThemeName                 : TLabel;
        /// <summary>Lista wyboru dla opcji: przeniesiona nazwa motywu GTK przechowywana dla zgodności ustawień.</summary>
        ctlGtkThemeName                 : TComboBox;
        /// <summary>Pole wyboru dla opcji: przeniesiona preferencja ciemnego motywu GTK; efekt zależy od integracji portu Windows.</summary>
        ctlGtkPreferDarkTheme           : TCheckBox;
        /// <summary>Etykieta dla opcji: ścieżka pliku poleceń użytkownika.</summary>
        lblCustomCommandFileChooser     : TLabel;
        /// <summary>Przycisk dla opcji: ścieżka pliku poleceń użytkownika.</summary>
        browseCustomCommandFileChooser  : TButton;
        /// <summary>Pole tekstowe dla opcji: ścieżka pliku poleceń użytkownika.</summary>
        ctlCustomCommandFileChooser     : TEdit;
        /// <summary>Etykieta dla opcji: indeks wyszukiwarki internetowej.</summary>
        lblSearchEngineSelect           : TLabel;
        /// <summary>Lista wyboru dla opcji: indeks wyszukiwarki internetowej.</summary>
        ctlSearchEngineSelect           : TComboBox;
        /// <summary>Etykieta dla opcji: szablon własnej wyszukiwarki internetowej.</summary>
        lblCustomSearch                 : TLabel;
        /// <summary>Pole tekstowe dla opcji: szablon własnej wyszukiwarki internetowej.</summary>
        ctlCustomSearch                 : TEdit;
        /// <summary>Strona ustawień zachowania i geometrii okna głównego.</summary>
        tabMainWindow                   : TTabSheet;
        /// <summary>Przewijany obszar opcji okna głównego.</summary>
        scrollMainWindow                : TScrollBox;
        /// <summary>Grupa opcji widoczności okna i paska kart.</summary>
        grpMainWindow0                  : TGroupBox;
        /// <summary>Pole wyboru dla opcji: ponowna aktywacja widocznego terminala zamiast jego ukrycia.</summary>
        ctlWindowRefocus                : TCheckBox;
        /// <summary>Pole wyboru dla opcji: automatyczne ukrywanie po utracie aktywności.</summary>
        ctlWindowLosefocus              : TCheckBox;
        /// <summary>Pole wyboru dla opcji: uruchamianie terminala na pełnym ekranie.</summary>
        ctlStartFullscreen              : TCheckBox;
        /// <summary>Pole wyboru dla opcji: utrzymywanie okna nad innymi aplikacjami.</summary>
        ctlWindowOntop                  : TCheckBox;
        /// <summary>Etykieta dla opcji: sposób wyznaczania tytułu karty z katalogu roboczego.</summary>
        lblTabNameDisplay               : TLabel;
        /// <summary>Lista wyboru dla opcji: sposób wyznaczania tytułu karty z katalogu roboczego.</summary>
        ctlTabNameDisplay               : TComboBox;
        /// <summary>Etykieta dla opcji: maksymalna długość etykiety karty.</summary>
        lblMaxTabNameLength             : TLabel;
        /// <summary>Pole liczbowe dla opcji: maksymalna długość etykiety karty.</summary>
        ctlMaxTabNameLength             : TSpinEdit;
        /// <summary>Pole wyboru dla opcji: umieszczanie nowej karty za aktywną kartą.</summary>
        ctlNewTabAfter                  : TCheckBox;
        /// <summary>Pole wyboru dla opcji: ukrywanie paska kart w trybie pełnoekranowym.</summary>
        ctlFullscreenHideTabbar         : TCheckBox;
        /// <summary>Pole wyboru dla opcji: ukrywanie paska przy pojedynczej karcie.</summary>
        ctlHideTabsIfOneTab             : TCheckBox;
        /// <summary>Pole wyboru dla opcji: ustawianie tytułu okna według aktywnej karty.</summary>
        ctlSetWindowTitle               : TCheckBox;
        /// <summary>Pole wyboru dla opcji: wykorzystywanie tytułów zgłaszanych przez VT do etykiet kart.</summary>
        ctlUseVteTitles                 : TCheckBox;
        /// <summary>Pole wyboru dla opcji: włączenie paska kart.</summary>
        ctlWindowTabbar                 : TCheckBox;
        /// <summary>Pole wyboru dla opcji: opóźnione ukrywanie po utracie fokusu.</summary>
        ctlLazyLoseFocus                : TCheckBox;
        /// <summary>Grupa opcji położenia okna i wyboru monitora.</summary>
        grpMainWindow1                  : TGroupBox;
        /// <summary>Pole wyboru rozwijania okna od górnej krawędzi ekranu.</summary>
        ctlTopAlign                     : TCheckBox;
        /// <summary>Pole wyboru dla opcji: wybór monitora przy pokazaniu na podstawie położenia wskaźnika.</summary>
        ctlMouseDisplay                 : TCheckBox;
        /// <summary>Etykieta dla opcji: indeks monitora używany bez automatycznego wyboru według myszy.</summary>
        lblDisplayN                     : TLabel;
        /// <summary>Lista wyboru dla opcji: indeks monitora używany bez automatycznego wyboru według myszy.</summary>
        ctlDisplayN                     : TComboBox;
        /// <summary>Pole wyboru dla opcji: umieszczenie paska kart nad terminalem.</summary>
        ctlTabOntop                     : TCheckBox;
        /// <summary>Grupa opcji rozmiaru i wyrównania okna.</summary>
        grpMainWindow2                  : TGroupBox;
        /// <summary>Etykieta dla opcji: wysokość okna w procentach obszaru roboczego monitora.</summary>
        lblWindowHeight                 : TLabel;
        /// <summary>Etykieta aktualnej wysokości okna wyrażonej procentowo.</summary>
        valueWindowHeight               : TLabel;
        /// <summary>Suwak dla opcji: wysokość okna w procentach obszaru roboczego monitora.</summary>
        ctlWindowHeight                 : TTrackBar;
        /// <summary>Etykieta dla opcji: szerokość okna w procentach obszaru roboczego monitora.</summary>
        lblWindowWidth                  : TLabel;
        /// <summary>Etykieta aktualnej szerokości okna wyrażonej procentowo.</summary>
        valueWindowWidth                : TLabel;
        /// <summary>Suwak dla opcji: szerokość okna w procentach obszaru roboczego monitora.</summary>
        ctlWindowWidth                  : TTrackBar;
        /// <summary>Etykieta dla opcji: pionowe przesunięcie okna w pikselach.</summary>
        lblWindowVerticalDisplacement   : TLabel;
        /// <summary>Pole liczbowe dla opcji: pionowe przesunięcie okna w pikselach.</summary>
        ctlWindowVerticalDisplacement   : TSpinEdit;
        /// <summary>Etykieta dla opcji: poziome przesunięcie okna w pikselach.</summary>
        lblWindowHorizontalDisplacement : TLabel;
        /// <summary>Pole liczbowe dla opcji: poziome przesunięcie okna w pikselach.</summary>
        ctlWindowHorizontalDisplacement : TSpinEdit;
        /// <summary>Etykieta wyboru wyrównania poziomego okna.</summary>
        lblAlignment                    : TLabel;

        /// <summary>Przycisk wyboru wyrównania okna do lewej krawędzi.</summary>
        ctlAlignLeft                     : TRadioButton;
        /// <summary>Przycisk wyboru wyśrodkowania okna w poziomie.</summary>
        ctlAlignCenter                   : TRadioButton;
        /// <summary>Przycisk wyboru wyrównania okna do prawej krawędzi.</summary>
        ctlAlignRight                    : TRadioButton;
        /// <summary>Strona ustawień powłoki i katalogu nowych kart.</summary>
        tabShell                         : TTabSheet;
        /// <summary>Przewijany obszar ustawień powłoki.</summary>
        scrollShell                      : TScrollBox;
        /// <summary>Grupa wyboru powłoki i trybu jej uruchamiania.</summary>
        grpShell0                        : TGroupBox;
        /// <summary>Etykieta dla opcji: nazwa albo ścieżka domyślnej powłoki.</summary>
        lblDefaultShell                  : TLabel;
        /// <summary>Lista wyboru dla opcji: nazwa albo ścieżka domyślnej powłoki.</summary>
        ctlDefaultShell                  : TComboBox;
        /// <summary>Pole wyboru dla opcji: uruchamianie powłoki z opcją sesji logowania.</summary>
        ctlUseLoginShell                 : TCheckBox;
        /// <summary>Pole wyboru dla opcji: dziedziczenie bieżącego katalogu przez nowe karty.</summary>
        ctlOpenTabCwd                    : TCheckBox;
        /// <summary>Objaśnienie wymagań uruchamiania powłoki logowania.</summary>
        lblShellNote                     : TLabel;
        /// <summary>Strona ustawień historii i przewijania terminala.</summary>
        tabScrolling                     : TTabSheet;
        /// <summary>Przewijany obszar opcji historii terminala.</summary>
        scrollScrolling                  : TScrollBox;
        /// <summary>Grupa rozmiaru historii i widoczności paska przewijania.</summary>
        grpScrolling0                    : TGroupBox;
        /// <summary>Pole wyboru dla opcji: widoczność paska przewijania terminala.</summary>
        ctlUseScrollbar                  : TCheckBox;
        /// <summary>Etykieta dla opcji: limit fizycznych wierszy historii przy wyłączonym braku ograniczenia.</summary>
        lblHistorySize                   : TLabel;
        /// <summary>Pole liczbowe dla opcji: limit fizycznych wierszy historii przy wyłączonym braku ograniczenia.</summary>
        ctlHistorySize                   : TSpinEdit;
        /// <summary>Pole wyboru dla opcji: wyłączenie ograniczenia liczby wierszy historii.</summary>
        ctlInfiniteHistory               : TCheckBox;
        /// <summary>Grupa automatycznego przewijania po odczycie i naciśnięciu klawisza.</summary>
        grpScrolling1                    : TGroupBox;
        /// <summary>Pole wyboru dla opcji: przewijanie do końca po nowym wyjściu procesu.</summary>
        ctlScrollOutput                  : TCheckBox;
        /// <summary>Pole wyboru dla opcji: przewijanie do końca po wejściu z klawiatury.</summary>
        ctlScrollKeystroke               : TCheckBox;
        /// <summary>Strona ustawień czcionki, palety i tła terminala.</summary>
        tabAppearance                    : TTabSheet;
        /// <summary>Przewijany obszar ustawień wyglądu terminala.</summary>
        scrollAppearance                 : TScrollBox;
        /// <summary>Grupa opcji czcionki, kursora i obrazu tła.</summary>
        grpAppearance0                   : TGroupBox;
        /// <summary>Pole wyboru dla opcji: wybór systemowej czcionki o stałej szerokości.</summary>
        ctlUseDefaultFont                : TCheckBox;
        /// <summary>Etykieta wyboru czcionki terminala.</summary>
        lblFontStyle                     : TLabel;
        /// <summary>Przycisk wyboru rodziny, rozmiaru i stylu czcionki.</summary>
        ctlFontStyle                     : TButton;
        /// <summary>Etykieta dla opcji: kształt kursora wybrany w preferencjach.</summary>
        lblCursorShape                   : TLabel;
        /// <summary>Lista wyboru dla opcji: kształt kursora wybrany w preferencjach.</summary>
        ctlCursorShape                   : TComboBox;
        /// <summary>Etykieta dla opcji: wariant migania kursora z preferencji.</summary>
        lblCursorBlinkMode               : TLabel;
        /// <summary>Lista wyboru dla opcji: wariant migania kursora z preferencji.</summary>
        ctlCursorBlinkMode               : TComboBox;
        /// <summary>Pole wyboru dla opcji: zezwolenie na renderowanie pogrubionej czcionki.</summary>
        ctlAllowBold                     : TCheckBox;
        /// <summary>Pole wyboru dla opcji: rozjaśnianie kolorów tekstu po włączeniu pogrubienia.</summary>
        ctlBoldIsBright                  : TCheckBox;
        /// <summary>Etykieta dla opcji: ścieżka obrazu tła terminala.</summary>
        lblBackgroundImageFilechooser    : TLabel;
        /// <summary>Przycisk dla opcji: ścieżka obrazu tła terminala.</summary>
        browseBackgroundImageFilechooser : TButton;
        /// <summary>Przycisk usuwający wybór obrazu tła.</summary>
        clearBackground                  : TButton;
        /// <summary>Pole tekstowe dla opcji: ścieżka obrazu tła terminala.</summary>
        ctlBackgroundImageFilechooser    : TEdit;
        /// <summary>Etykieta dla opcji: wariant rozmieszczenia obrazu tła terminala.</summary>
        lblBackgroundImageLayoutMode     : TLabel;
        /// <summary>Lista wyboru dla opcji: wariant rozmieszczenia obrazu tła terminala.</summary>
        ctlBackgroundImageLayoutMode     : TComboBox;
        /// <summary>Etykieta dla opcji: mnożnik wysokości komórki względem metryk czcionki.</summary>
        lblCellHeightScale               : TLabel;
        /// <summary>Etykieta mnożnika wysokości komórki terminala.</summary>
        valueCellHeightScale             : TLabel;
        /// <summary>Suwak dla opcji: mnożnik wysokości komórki względem metryk czcionki.</summary>
        ctlCellHeightScale               : TTrackBar;
        /// <summary>Etykieta dla opcji: mnożnik szerokości komórki względem metryk czcionki.</summary>
        lblCellWidthScale                : TLabel;
        /// <summary>Etykieta mnożnika szerokości komórki terminala.</summary>
        valueCellWidthScale              : TLabel;
        /// <summary>Suwak dla opcji: mnożnik szerokości komórki względem metryk czcionki.</summary>
        ctlCellWidthScale                : TTrackBar;
        /// <summary>Grupa schematu kolorów i edytowalnej palety.</summary>
        grpAppearance1                   : TGroupBox;
        /// <summary>Etykieta dla opcji: nazwa wybranego schematu kolorów.</summary>
        lblPaletteName                   : TLabel;
        /// <summary>Lista wyboru dla opcji: nazwa wybranego schematu kolorów.</summary>
        ctlPaletteName                   : TComboBox;
        /// <summary>Etykieta o indeksie 0 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette0                      : TLabel;
        /// <summary>Wybór koloru o indeksie 0 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette0                    : TColorBox;
        /// <summary>Etykieta o indeksie 1 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette1                      : TLabel;
        /// <summary>Wybór koloru o indeksie 1 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette1                    : TColorBox;
        /// <summary>Etykieta o indeksie 2 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette2                      : TLabel;
        /// <summary>Wybór koloru o indeksie 2 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette2                    : TColorBox;
        /// <summary>Etykieta o indeksie 3 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette3                      : TLabel;
        /// <summary>Wybór koloru o indeksie 3 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette3                    : TColorBox;
        /// <summary>Etykieta o indeksie 4 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette4                      : TLabel;
        /// <summary>Wybór koloru o indeksie 4 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette4                    : TColorBox;
        /// <summary>Etykieta o indeksie 5 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette5                      : TLabel;
        /// <summary>Wybór koloru o indeksie 5 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette5                    : TColorBox;
        /// <summary>Etykieta o indeksie 6 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette6                      : TLabel;
        /// <summary>Wybór koloru o indeksie 6 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette6                    : TColorBox;
        /// <summary>Etykieta o indeksie 7 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette7                      : TLabel;
        /// <summary>Wybór koloru o indeksie 7 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette7                    : TColorBox;
        /// <summary>Etykieta o indeksie 8 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette8                      : TLabel;
        /// <summary>Wybór koloru o indeksie 8 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette8                    : TColorBox;
        /// <summary>Etykieta o indeksie 9 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette9                      : TLabel;
        /// <summary>Wybór koloru o indeksie 9 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette9                    : TColorBox;
        /// <summary>Etykieta o indeksie 10 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette10                     : TLabel;
        /// <summary>Wybór koloru o indeksie 10 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette10                   : TColorBox;
        /// <summary>Etykieta o indeksie 11 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette11                     : TLabel;
        /// <summary>Wybór koloru o indeksie 11 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette11                   : TColorBox;
        /// <summary>Etykieta o indeksie 12 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette12                     : TLabel;
        /// <summary>Wybór koloru o indeksie 12 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette12                   : TColorBox;
        /// <summary>Etykieta o indeksie 13 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette13                     : TLabel;
        /// <summary>Wybór koloru o indeksie 13 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette13                   : TColorBox;
        /// <summary>Etykieta o indeksie 14 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette14                     : TLabel;
        /// <summary>Wybór koloru o indeksie 14 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette14                   : TColorBox;
        /// <summary>Etykieta o indeksie 15 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette15                     : TLabel;
        /// <summary>Wybór koloru o indeksie 15 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette15                   : TColorBox;
        /// <summary>Etykieta o indeksie 16 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette16                     : TLabel;
        /// <summary>Wybór koloru o indeksie 16 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette16                   : TColorBox;
        /// <summary>Etykieta o indeksie 17 w palecie ANSI i kolorach domyślnych.</summary>
        lblPalette17                     : TLabel;
        /// <summary>Wybór koloru o indeksie 17 w palecie ANSI i kolorach domyślnych.</summary>
        colorPalette17                   : TColorBox;
        /// <summary>Powierzchnia podglądu bieżącej palety i czcionki.</summary>
        paletteDemo                      : TPaintBox;
        /// <summary>Grupa efektów przezroczystości tła.</summary>
        grpAppearance2                   : TGroupBox;
        /// <summary>Etykieta dla opcji: stopień przezroczystości domyślnego tła terminala.</summary>
        lblBackgroundTransparency        : TLabel;
        /// <summary>Etykieta aktualnej przezroczystości tła.</summary>
        valueBackgroundTransparency      : TLabel;
        /// <summary>Suwak dla opcji: stopień przezroczystości domyślnego tła terminala.</summary>
        ctlBackgroundTransparency        : TTrackBar;
        /// <summary>Strona przypisań skrótów klawiaturowych.</summary>
        tabKeyboard                      : TTabSheet;
        /// <summary>Przewijany obszar strony skrótów klawiaturowych.</summary>
        scrollKeyboard                   : TScrollBox;
        /// <summary>Instrukcja edycji i wyłączania skrótu klawiaturowego.</summary>
        lblShortcutHelp                  : TLabel;
        /// <summary>Tabela akcji i przypisań z rozwijanymi grupami.</summary>
        gridShortcuts                    : TStringGrid;
        /// <summary>Strona konfiguracji otwierania ścieżek z terminala.</summary>
        tabQuickOpen                     : TTabSheet;
        /// <summary>Przewijany obszar opcji Quick Open.</summary>
        scrollQuickOpen                  : TScrollBox;
        /// <summary>Grupa polecenia edytora i rozpoznawania ścieżek.</summary>
        grpQuickOpen0                    : TGroupBox;
        /// <summary>Pole wyboru dla opcji: włączenie rozpoznawania plików Quick Open.</summary>
        ctlQuickOpenEnable               : TCheckBox;
        /// <summary>Etykieta dla opcji: szablon polecenia edytora dla rozpoznanego pliku.</summary>
        lblQuickOpenCommandLine          : TLabel;
        /// <summary>Pole tekstowe dla opcji: szablon polecenia edytora dla rozpoznanego pliku.</summary>
        ctlQuickOpenCommandLine          : TEdit;
        /// <summary>Pole wyboru dla opcji: uruchamianie edytora w bieżącej powłoce zamiast osobnego procesu.</summary>
        ctlQuickOpenInCurrentTerminal    : TCheckBox;
        /// <summary>Opis działania otwierania plików przez kliknięcie ścieżki.</summary>
        lblQuickOpenHelp                 : TLabel;
        /// <summary>Opis podstawiania ścieżki i numeru wiersza w poleceniu edytora.</summary>
        lblQuickOpenArguments            : TLabel;
        /// <summary>Strona preferencji dla opcji: hierarchiczny rekord poleceń uruchomienia i pokazania.</summary>
        tabHooks                         : TTabSheet;
        /// <summary>Przewijany obszar poleceń uruchamianych przy zdarzeniach programu.</summary>
        scrollHooks                      : TScrollBox;
        /// <summary>Grupa polecenia uruchamianego po pokazaniu terminala.</summary>
        grpHooks1                        : TGroupBox;
        /// <summary>Etykieta dla opcji: polecenie wykonywane po pokazaniu okna głównego.</summary>
        lblHookShow                      : TLabel;
        /// <summary>Pole tekstowe dla opcji: polecenie wykonywane po pokazaniu okna głównego.</summary>
        ctlHookShow                      : TEdit;
        /// <summary>Etykieta dla opcji: polecenie hooka startowego.</summary>
        lblStartupScript                 : TLabel;
        /// <summary>Pole tekstowe dla opcji: polecenie hooka startowego.</summary>
        ctlStartupScript                 : TEdit;
        /// <summary>Strona ustawień sekwencji klawiszy Backspace i Delete.</summary>
        tabCompatibility                 : TTabSheet;
        /// <summary>Przewijany obszar opcji zgodności terminala.</summary>
        scrollCompatibility              : TScrollBox;
        /// <summary>Grupa wyboru kodów generowanych przez Backspace i Delete.</summary>
        grpCompatibility0                : TGroupBox;
        /// <summary>Etykieta dla opcji: sposób kodowania klawisza Backspace dla procesu powłoki.</summary>
        lblBackspaceBindingCombobox      : TLabel;
        /// <summary>Lista wyboru dla opcji: sposób kodowania klawisza Backspace dla procesu powłoki.</summary>
        ctlBackspaceBindingCombobox      : TComboBox;
        /// <summary>Etykieta dla opcji: sposób kodowania klawisza Delete dla procesu powłoki.</summary>
        lblDeleteBindingCombobox         : TLabel;
        /// <summary>Lista wyboru dla opcji: sposób kodowania klawisza Delete dla procesu powłoki.</summary>
        ctlDeleteBindingCombobox         : TComboBox;
        /// <summary>Etykieta dla opcji: dodatkowe znaki traktowane jako część słowa podczas zaznaczania.</summary>
        lblWordCharsEntry                : TLabel;
        /// <summary>Pole tekstowe dla opcji: dodatkowe znaki traktowane jako część słowa podczas zaznaczania.</summary>
        ctlWordCharsEntry                : TEdit;
        /// <summary>Przycisk przywracający domyślne kody Backspace i Delete.</summary>
        btnResetCompatibility            : TButton;
        /// <summary>Dialog wyboru pliku obrazu tła terminala.</summary>
        dlgBackground                    : TOpenDialog;
        /// <summary>Dialog wyboru pliku poleceń użytkownika.</summary>
        dlgCustomCommands                : TOpenDialog;
        /// <summary>Dialog czcionki dla opcji: hierarchiczny rekord ustawień czcionki terminala.</summary>
        dlgFont                          : TFontDialog;
        /// <summary>Odbiorca komunikatów aplikacji kierujący przewijanie do właściwej strony.</summary>
        appEvents                        : TApplicationEvents;
        /// <summary>Przekierowuje kółko myszy do strony preferencji i przechwytuje edycję skrótu.</summary>
        /// <param name="Msg">Komunikat pętli aplikacji przekazywany przez referencję.</param>
        /// <param name="Handled">Flaga przejęcia zdarzenia; ustawienie True zatrzymuje dalszą obsługę.</param>
        Procedure ApplicationMessage     (Var Msg : TMsg; Var Handled : Boolean);
        /// <summary>Przewija stronę odpowiadającą wskazanej kontrolce.</summary>
        /// <param name="Control">Kontrolka będąca źródłem wartości, obszarem przewijania albo powierzchnią rysowania.</param>
        /// <param name="Delta">Podpisana delta kółka myszy; dodatnia przewija stronę w górę.</param>
        /// <returns>True po przewinięciu; False bez pasującej strony.</returns>
        Function  ScrollPageAt           (Control : TControl; Delta : Integer) : Boolean;
        /// <summary>Przełącza stronę wskazaną przez boczną nawigację.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure NavigationClick        (Sender : TObject);
        /// <summary>Rysuje pozycję nawigacji z uwzględnieniem aktywnej strony.</summary>
        /// <param name="Control">Kontrolka będąca źródłem wartości, obszarem przewijania albo powierzchnią rysowania.</param>
        /// <param name="Index">Indeks elementu liczony od zera; musi wskazywać istniejącą pozycję kolekcji.</param>
        /// <param name="Rect">Prostokąt rysowania w pikselach układu kontrolki.</param>
        /// <param name="State">Stan rysowania komórki lub pozycji kontrolki.</param>
        Procedure NavigationDrawItem     (Control : TWinControl; Index : Integer; Rect : TRect; State : TOwnerDrawState);
        /// <summary>Synchronizuje wybraną stronę z boczną nawigacją.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure PagesChanged           (Sender : TObject);
        /// <summary>Inicjalizuje stan formularza i zdarzenia niewystawiane przez DFM.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure FormCreate             (Sender : TObject);
        /// <summary>Zwalnia obiekty formularza i kończy powiązania zdarzeń.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure FormDestroy            (Sender : TObject);
        /// <summary>Stosuje politykę ukrycia lub zakończenia zamiast domyślnego zamknięcia.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        /// <param name="Action">Polityka zamknięcia przekazana przez referencję; obsługa ustawia caNone podczas ukrywania okna.</param>
        Procedure FormClose              (Sender : TObject; Var Action : TCloseAction);
        /// <summary>Zamyka bieżące okno dialogowe.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure CloseClick             (Sender : TObject);
        /// <summary>Odczytuje i zapisuje edytowaną wartość z walidacją i wycofaniem błędu.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure SettingChanged         (Sender : TObject);
        /// <summary>Pokazuje przypisany dialog wyboru pliku lub obrazu.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure BrowseClick            (Sender : TObject);
        /// <summary>Usuwa plik tła z ustawień i odświeża podgląd.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure ClearBackgroundClick   (Sender : TObject);
        /// <summary>Pokazuje dialog wyboru czcionki terminala.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure FontClick              (Sender : TObject);
        /// <summary>Zapisuje kolor palety i odświeża demonstrację.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure PaletteColorChanged    (Sender : TObject);
        /// <summary>Rysuje demonstrację kolorów i czcionki terminala.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure DemoPaint              (Sender : TObject);
        /// <summary>Przywraca domyślne opcje zgodności.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure ResetCompatibilityClick(Sender : TObject);
        /// <summary>Wybiera skrót albo zwija grupę w tabeli działań.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        /// <param name="Button">Naciśnięty przycisk albo kod raportu myszy zgodny z typem parametru.</param>
        /// <param name="Shift">Zestaw aktywnych modyfikatorów i przycisków myszy dla tego zdarzenia.</param>
        /// <param name="x">Pozioma współrzędna w pikselach układu kontrolki.</param>
        /// <param name="y">Pionowa współrzędna w pikselach układu kontrolki.</param>
        Procedure ShortcutMouseDown      (Sender : TObject; Button : TMouseButton; Shift : TShiftState; x, y : Integer);
        /// <summary>Rysuje nagłówek grupy lub wiersz akceleratora.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        /// <param name="ACol">Numer kolumny siatki liczony od zera.</param>
        /// <param name="ARow">Numer wiersza siatki liczony od zera.</param>
        /// <param name="Rect">Prostokąt rysowania w pikselach układu kontrolki.</param>
        /// <param name="State">Stan rysowania komórki lub pozycji kontrolki.</param>
        Procedure ShortcutDrawCell       (Sender : TObject; ACol, ARow : Integer; Rect : TRect; State : TGridDrawState);
        /// <summary>Przechwytuje przypisanie klawiszy lub usuwa je po Backspace.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        /// <param name="Key">Kod klawisza lub znak; zero oznacza przejęcie zdarzenia przez obsługę.</param>
        /// <param name="Shift">Zestaw aktywnych modyfikatorów i przycisków myszy dla tego zdarzenia.</param>
        Procedure ShortcutKeyDown        (Sender : TObject; Var Key : Word; Shift : TShiftState);
        /// <summary>Rozpoczyna zmianę skrótu wskazanego działania.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure ShortcutDblClick       (Sender : TObject);
        /// <summary>Przekazuje wyjątek preferencji do loggera i odbiorcy błędów.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        /// <param name="e">Oryginalny wyjątek ze stosem przechwyconym w miejscu powstania.</param>
        Procedure ApplicationException   (Sender : TObject; e : Exception);
      Private
        /// <summary>Pożyczony odbiorca wyjątków preferencji.</summary>
        fOnError           : TExceptionEvent;
        /// <summary>Pożyczony obiekt preferencji współdzielony z aplikacją.</summary>
        fSettings          : TGuakeSettings;
        /// <summary>Pożyczona usługa tłumaczeń interfejsu.</summary>
        fLocalizer         : TGuakeLocalization;
        /// <summary>Pożyczony logger oryginalnych wyjątków.</summary>
        fLog               : TGuakeLog;
        /// <summary>Blokada zdarzeń zapisu podczas wczytywania kontrolek preferencji.</summary>
        fLoading           : Boolean;
        /// <summary>Stan przechwytywania nowego akceleratora w preferencjach.</summary>
        fCapturingShortcut : Boolean;
        /// <summary>Niezużyta podpisana delta kółka; pełny skok odpowiada 120.</summary>
        fWheelRemainder    : Integer;
        /// <summary>Pożyczona strona preferencji, do której należy reszta ruchu kółka.</summary>
        fWheelTarget       : TScrollBox;
        /// <summary>Mapowanie widocznych wierszy skrótów na klucze lub nagłówki grup.</summary>
        fShortcutRows      : TArray<Integer>;
        /// <summary>Stan zwinięcia siedmiu grup skrótów.</summary>
        fCollapsedGroups   : Array[0..6] Of Boolean;
        /// <summary>Pożyczony odbiorca zatwierdzonych zmian preferencji.</summary>
        fOnSettingsChanged : TNotifyEvent;
        /// <summary>Tłumaczy tekst z bieżącym katalogiem lokalizacji.</summary>
        /// <param name="Source">Źródło kopiowanych ustawień lub tekstu; nie jest przejmowane na własność.</param>
        /// <returns>Przekład albo tekst źródłowy bez pasującego wpisu.</returns>
        Function  Translate          (Const Source : String)                   : String;
        /// <summary>Wczytuje wartości ustawień do kontrolek bez uruchamiania zapisu.</summary>
        Procedure LoadControls;
        /// <summary>Aktualizuje dostępność kontrolek zależnych od innych opcji.</summary>
        Procedure UpdateSensitivity;
        /// <summary>Stosuje tłumaczenia podpisów i komunikatów okna.</summary>
        Procedure Localize;
        /// <summary>Zapisuje zwalidowane ustawienia i dopiero po sukcesie aktualizuje współdzielony stan.</summary>
        /// <param name="Candidate">Pożyczona kopia ustawień z formularza; po walidacji jej wartości zastępują ustawienia programu.</param>
        /// <exception cref="EInvalidOpException">Formularz nie został powiązany z ustawieniami.</exception>
        Procedure Commit             (Candidate : TGuakeSettings);
        /// <summary>Wczytuje schemat kolorów do pól i demonstracji palety.</summary>
        Procedure LoadPalette;
        /// <summary>Buduje wiersze działań i zwijane grupy skrótów.</summary>
        Procedure FillShortcuts;
        /// <summary>Zmienia rozwinięcie grupy wskazanej wierszem.</summary>
        /// <param name="Row">Pionowa współrzędna w pikselach układu kontrolki.</param>
        Procedure ToggleShortcutGroup(Row : Integer);
        /// <summary>Odczytuje wartość kontrolki odpowiadającej kluczowi ustawień.</summary>
        /// <param name="Control">Kontrolka będąca źródłem wartości, obszarem przewijania albo powierzchnią rysowania.</param>
        /// <param name="Key">Identyfikator ustawienia.</param>
        /// <returns>Tekst gotowy do walidacji i zapisu.</returns>
        /// <exception cref="EArgumentException">Nie wybrano wariantu kodowania klawisza zgodności.</exception>
        Function  ControlValue       (Control : TControl; Key : TGuakeSetting) : String;
      Public
        /// <summary>Podłącza współdzielone ustawienia i usługi bez przejmowania własności.</summary>
        /// <param name="Settings">Pożyczone ustawienia używane przez obiekt; muszą żyć co najmniej tak długo jak jego powiązanie.</param>
        /// <param name="Localizer">Pożyczony katalog tłumaczeń; nil pozostawia teksty źródłowe.</param>
        /// <param name="Log">Pożyczony logger; nil wyłącza przekazywanie wyjątków do tej usługi.</param>
        /// <exception cref="EArgumentNilException">Ustawienia są nil.</exception>
        /// <permission cref="System.Classes.MainThreadID">Wywoływać w głównym wątku VCL.</permission>
        Procedure Bind         (Settings : TGuakeSettings; Localizer : TGuakeLocalization = Nil; Log : TGuakeLog = Nil);
        /// <summary>Waliduje i zapisuje pojedynczą opcję bez częściowej zmiany stanu.</summary>
        /// <param name="Key">Identyfikator ustawienia.</param>
        /// <param name="Value">Tekst nowej wartości odczytany z kontrolki i walidowany przed zapisem.</param>
        /// <permission cref="System.Classes.MainThreadID">Wywoływać w głównym wątku VCL.</permission>
        Procedure SetPreference(Key : TGuakeSetting; Const Value : String);
        /// <summary>Sprawdza konflikt akceleratora i zapisuje przypisanie.</summary>
        /// <param name="Key">Identyfikator ustawienia.</param>
        /// <param name="Accelerator">Tekst akceleratora GTK; pusty lub disabled wyłącza przypisanie.</param>
        /// <exception cref="EArgumentException">Klucz nie jest skrótem albo akcelerator jest już przypisany innej akcji.</exception>
        /// <permission cref="System.Classes.MainThreadID">Wywoływać w głównym wątku VCL.</permission>
        Procedure SetShortcut  (Key : TGuakeSetting; Const Accelerator : String);
        /// <summary>Przywraca domyślne generowanie Backspace i Delete.</summary>
        Procedure ResetCompatibility;
        /// <summary>Pożyczony odbiorca wyjątków preferencji.</summary>
        /// <value>Opcjonalny odbiorca wyjątku preferencji, wywoływany w wątku VCL.</value>
        Property OnError           : TExceptionEvent Read fOnError Write fOnError;
        /// <summary>Pożyczony obiekt preferencji współdzielony z aplikacją.</summary>
        /// <value>Pożyczone ustawienia; formularz nie przejmuje ich własności.</value>
        Property Settings          : TGuakeSettings Read fSettings;
        /// <summary>Pożyczony odbiorca zatwierdzonych zmian preferencji.</summary>
        /// <value>Opcjonalne powiadomienie po udanym zapisie ustawień.</value>
        Property OnSettingsChanged : TNotifyEvent Read fOnSettingsChanged Write fOnSettingsChanged;
    End;

Implementation

  Uses
    System.TypInfo, System.Math, System.StrUtils, Vcl.Themes, Guake.Palettes, Guake.Shells, Guake.Keybindings, Guake.Resources;

{$R *.dfm}

  Procedure TfrmPreferences.Localize;
    Var
      varIndex : Integer;
    Begin
      ctlDropDownAnimation.Caption            := Translate('Drop-down animation');
      ctlAutoUpdate.Caption                   := Translate('Automatically update Guake on startup');
      lblDropDownAnimationDuration.Caption    := Translate('Animation duration (ms)');
      ctlAlignLeft.Caption                    := Translate('Left');
      ctlAlignCenter.Caption                  := Translate('Center');
      ctlAlignRight.Caption                   := Translate('Right');
      Self.Caption                            := Translate('Guake Preferences');
      btnClose.Caption                        := Translate('Close');
      tabGeneral.Caption                      := Translate('General');
      grpGeneral0.Caption                     := Translate('Startup & Tabs (Experiment)');
      ctlRestoreTabsStartup.Caption           := Translate('Restore previous session (tabs)');
      ctlRestoreTabsNotify.Caption            := Translate('Enable notification when restore tabs');
      ctlSaveTabsWhenChanged.Caption          := Translate('Automatically save session when the tabs has been modified');
      ctlLoadGuakeYml.Caption                 := Translate('Load settings from `cwd`/.guake.yml');
      grpGeneral1.Caption                     := Translate('<b>General</b>');
      ctlUsePopup.Caption                     := Translate('Enable popup notifications on startup');
      ctlUseAudibleBell.Caption               := Translate('_Play system alert sound on bell');
      ctlStartAtLogin.Caption                 := Translate('Start Guake at login');
      ctlDisplayTabActivity.Caption           := Translate('Highlight tabs with activity');
      lblTabActivityNewTabGrace.Caption       := Translate('Ignore activity on new tabs for (seconds):');
      lblTabActivityFocusLossGrace.Caption    := Translate('Ignore activity after losing focus for (seconds):');
      lblPromptOnCloseTab.Caption             := Translate('Prompt on close tab:');
      ctlPromptOnQuit.Caption                 := Translate('Always prompt on quit');
      ctlUseTrayicon.Caption                  := Translate('Show tray icon');
      ctlUseVisibleBell.Caption               := Translate('_Flash terminal on bell');
      ctlWorkspaceSpecificTabSets.Caption     := Translate('Use workspace-specific tab sets (requires restart, only work on X11)');
      ctlTabCloseButtons.Caption              := Translate('Show close buttons for tabs');
      ctlCopyOnSelect.Caption                 := Translate('Copy on select');
      ctlGtkUseSystemDefaultTheme.Caption     := Translate('Use system default theme');
      lblGtkThemeName.Caption                 := Translate('GTK Theme:');
      ctlGtkPreferDarkTheme.Caption           := Translate('Prefer dark theme');
      lblCustomCommandFileChooser.Caption     := Translate('Custom command file path:');
      lblSearchEngineSelect.Caption           := Translate('Search Engine:');
      lblCustomSearch.Caption                 := Translate('Custom Search:');
      tabMainWindow.Caption                   := Translate('Main Window');
      grpMainWindow0.Caption                  := Translate('<b>Main Window Options</b>');
      ctlWindowRefocus.Caption                := Translate('Refocus if open');
      ctlWindowLosefocus.Caption              := Translate('Hide on lose focus');
      ctlStartFullscreen.Caption              := Translate('Start fullscreen');
      ctlWindowOntop.Caption                  := Translate('Stay on top');
      lblTabNameDisplay.Caption               := Translate('Display as tab names:');
      lblMaxTabNameLength.Caption             := Translate('Max tab name length:');
      ctlNewTabAfter.Caption                  := Translate('New tabs appear after the current tab');
      ctlFullscreenHideTabbar.Caption         := Translate('Hide tabbar when fullscreen');
      ctlHideTabsIfOneTab.Caption             := Translate('Hide tab bar if there is only one tab');
      ctlSetWindowTitle.Caption               := Translate('Set window title to current tab name');
      ctlUseVteTitles.Caption                 := Translate('Use VTE titles for tab names');
      ctlWindowTabbar.Caption                 := Translate('Show tab bar');
      ctlLazyLoseFocus.Caption                := Translate('Lazy hide on lose focus');
      grpMainWindow1.Caption                  := Translate('<b>Placement</b>');
      ctlTopAlign.Caption                     := Translate('Bottom align window instead of top align');
      ctlMouseDisplay.Caption                 := Translate('Appear on mouse display');
      lblDisplayN.Caption                     := Translate('Appear on display:');
      ctlTabOntop.Caption                     := Translate('Place tabs on top');
      grpMainWindow2.Caption                  := Translate('<b>Geometry</b>');
      lblWindowHeight.Caption                 := Translate('Height:');
      lblWindowWidth.Caption                  := Translate('Width:');
      lblWindowVerticalDisplacement.Caption   := Translate('Vertical displacement in pixels:');
      lblWindowHorizontalDisplacement.Caption := Translate('Horizontal displacement in pixels:');
      lblAlignment.Caption                    := Translate('Horizontal Alignment:');
      tabShell.Caption                        := Translate('Shell');
      lblDefaultShell.Caption                 := Translate('Default interpreter:');
      ctlUseLoginShell.Caption                := Translate('_Run command as a login shell');
      ctlOpenTabCwd.Caption                   := Translate('_Open new tab in current directory');
      lblShellNote.Caption                    := Translate('This might not work on all shells, make sure that your shell supports the --login option');
      tabScrolling.Caption                    := Translate('Scrolling');
      grpScrolling0.Caption                   := Translate('<b>Scrollbar</b>');
      ctlUseScrollbar.Caption                 := Translate('Show scrollbar');
      lblHistorySize.Caption                  := Translate('Scrollback lines:');
      ctlInfiniteHistory.Caption              := Translate('Infinite scrolling');
      grpScrolling1.Caption                   := Translate('<b>Scroll to Bottom</b>');
      ctlScrollOutput.Caption                 := Translate('On output');
      ctlScrollKeystroke.Caption              := Translate('On key stroke');
      tabAppearance.Caption                   := Translate('Appearance');
      grpAppearance0.Caption                  := Translate('<b>General</b>');
      ctlUseDefaultFont.Caption               := Translate('Use the system fixed width font');
      lblFontStyle.Caption                    := Translate('Font:');
      lblCursorShape.Caption                  := Translate('Cursor shape:');
      lblCursorBlinkMode.Caption              := Translate('Cursor blink mode:');
      ctlAllowBold.Caption                    := Translate('Allow bold font');
      ctlBoldIsBright.Caption                 := Translate('Bold text is also bright (VTE >=0.52)');
      lblBackgroundImageFilechooser.Caption   := Translate('Background image:');
      lblBackgroundImageLayoutMode.Caption    := Translate('Background image layout:');
      lblCellHeightScale.Caption              := Translate('Line Height Scale (VTE >= 0.52)');
      lblCellWidthScale.Caption               := Translate('Line Width Scale (VTE >= 0.52)');
      grpAppearance1.Caption                  := Translate('<b>Palette</b>');
      lblPaletteName.Caption                  := Translate('Built-in schemes:');
      lblPalette0.Caption                     := Translate('0');
      lblPalette1.Caption                     := Translate('1');
      lblPalette2.Caption                     := Translate('2');
      lblPalette3.Caption                     := Translate('3');
      lblPalette4.Caption                     := Translate('4');
      lblPalette5.Caption                     := Translate('5');
      lblPalette6.Caption                     := Translate('6');
      lblPalette7.Caption                     := Translate('7');
      lblPalette8.Caption                     := Translate('8');
      lblPalette9.Caption                     := Translate('9');
      lblPalette10.Caption                    := Translate('10');
      lblPalette11.Caption                    := Translate('11');
      lblPalette12.Caption                    := Translate('12');
      lblPalette13.Caption                    := Translate('13');
      lblPalette14.Caption                    := Translate('14');
      lblPalette15.Caption                    := Translate('15');
      lblPalette16.Caption                    := Translate('Foreground');
      lblPalette17.Caption                    := Translate('Background');
      lblBackgroundTransparency.Caption       := Translate('Transparency:');
      tabKeyboard.Caption                     := Translate('Keyboard shortcuts');
      lblShortcutHelp.Caption                 := Translate('To change a shortcut simply click on its name.') + #13#10 + Translate('To disable a shortcut, press the "Backspace" key.');
      tabQuickOpen.Caption                    := Translate('Quick Open');
      ctlQuickOpenEnable.Caption              := Translate('Enable Quick Open when Ctrl+clicking on a filename in the terminal');
      lblQuickOpenCommandLine.Caption         := Translate('Editor command line:');
      ctlQuickOpenInCurrentTerminal.Caption   := Translate('Quick open in current terminal');
      lblQuickOpenHelp.Caption                := Translate('Quick open is a feature allowing you to open a file directly into your favorite text editor by clicking on its filename when it appears in your terminal.');
      lblQuickOpenArguments.Caption           := Translate('%(file_path)s — ścieżka pliku; %(line_number)s — numer wiersza. Przykład: code -g %(file_path)s:%(line_number)s');
      tabHooks.Caption                        := Translate('Hooks');
      lblHookShow.Caption                     := Translate('On show:');
      lblStartupScript.Caption                := Translate('On start:');
      tabCompatibility.Caption                := Translate('Compatibility');
      lblBackspaceBindingCombobox.Caption     := Translate('_Backspace key generates:');
      lblDeleteBindingCombobox.Caption        := Translate('_Delete key generates:');
      lblWordCharsEntry.Caption               := Translate('_Word characters:');
      btnResetCompatibility.Caption           := Translate('_Reset Compatibility Options to Defaults');
      ctlPromptOnCloseTab.Items[0]            := Translate('Never');
      ctlPromptOnCloseTab.Items[1]            := Translate('With process running');
      ctlPromptOnCloseTab.Items[2]            := Translate('Always');
      ctlSearchEngineSelect.Items[0]          := Translate('Google');
      ctlSearchEngineSelect.Items[1]          := Translate('DuckDuckGo');
      ctlSearchEngineSelect.Items[2]          := Translate('Bing');
      ctlSearchEngineSelect.Items[3]          := Translate('Yandex');
      ctlSearchEngineSelect.Items[4]          := Translate('Neeva');
      ctlSearchEngineSelect.Items[5]          := Translate('Custom');
      ctlTabNameDisplay.Items[0]              := Translate('Full Path');
      ctlTabNameDisplay.Items[1]              := Translate('Abbreviated Path');
      ctlTabNameDisplay.Items[2]              := Translate('Last Segment');
      ctlCursorShape.Items[0]                 := Translate('Block');
      ctlCursorShape.Items[1]                 := Translate('I-Beam');
      ctlCursorShape.Items[2]                 := Translate('Underline');
      ctlCursorBlinkMode.Items[0]             := Translate('Follow GTK+ setting');
      ctlCursorBlinkMode.Items[1]             := Translate('Blink on');
      ctlCursorBlinkMode.Items[2]             := Translate('Blink off');
      ctlBackgroundImageLayoutMode.Items[0]   := Translate('Scale');
      ctlBackgroundImageLayoutMode.Items[1]   := Translate('Tile');
      ctlBackgroundImageLayoutMode.Items[2]   := Translate('Center');
      ctlBackgroundImageLayoutMode.Items[3]   := Translate('Stretch');
      ctlBackspaceBindingCombobox.Items[0]    := Translate('ASCII DEL');
      ctlBackspaceBindingCombobox.Items[1]    := Translate('Escape sequence');
      ctlBackspaceBindingCombobox.Items[2]    := Translate('Control-H');
      ctlDeleteBindingCombobox.Items[0]       := Translate('ASCII DEL');
      ctlDeleteBindingCombobox.Items[1]       := Translate('Escape sequence');
      ctlDeleteBindingCombobox.Items[2]       := Translate('Control-H');
      lblHeaderTitle.Caption                  := Translate('<span size="18000"><b>Guake properties</b></span>');
      lblHeaderDescription.Caption            := Translate('Customize behavior and appearance of Guake!');
      navPages.Items.Clear;
      For varIndex := 0 To pages.PageCount - 1 Do
        navPages.Items.Add(pages.Pages[varIndex].Caption);
      PagesChanged(Nil);
    End;

  Function PlainCaption(Const Value : String) : String;
    Var
      i     : Integer;
      InTag : Boolean;
    Begin
      Result := '';
      InTag  := False;
      For i  := 1 To Length(Value) Do
        If Value[i] = '<' Then
          InTag := True
        Else If Value[i] = '>' Then
          InTag := False
        Else If Not InTag Then
          If Value[i] = '_' Then
            Result := Result + '&'
          Else
            Result := Result + Value[i];
    End;

  Function TfrmPreferences.Translate(Const Source : String) : String;
    Begin
      If fLocalizer <> Nil Then
        Result := fLocalizer.Text(Source)
      Else
        Result := Source;
      Result   := PlainCaption(Result);
    End;

/// <summary>Przekierowuje kółko myszy do strony preferencji i przechwytuje edycję skrótu.</summary>
/// <param name="Msg">Komunikat pętli aplikacji przekazywany przez referencję.</param>
/// <param name="Handled">Flaga przejęcia zdarzenia; ustawienie True zatrzymuje dalszą obsługę.</param>

  Procedure TfrmPreferences.ApplicationMessage(Var Msg : TMsg; Var Handled : Boolean);
    Var
      Control : TWinControl;
      Point   : TPoint;
    Begin
      If Handled Or (Msg.Message <> WM_MOUSEWHEEL) Or Not Visible Then
        Exit;
      Point.x := SmallInt(LoWord(Msg.lParam));
      Point.y := SmallInt(HiWord(Msg.lParam));
      Control := FindVCLWindow(Point);
      If (Control = Nil) Or (GetParentForm(Control) <> Self) Then
        Exit;
      If (Control Is TCustomComboBox) Or (Control Is TCustomListBox) Or
      (Control Is TCustomGrid) Or (Control Is TCustomMemo) Or (Control Is TSpinEdit) Then
        Begin
          Msg.hwnd := Control.Handle;
          Exit;
        End;
      Handled := ScrollPageAt(Control, SmallInt(HiWord(Msg.wParam)));
    End;

  Function TfrmPreferences.ScrollPageAt(Control : TControl; Delta : Integer) : Boolean;
    Var
      Box      : TScrollBox;
      Lines    : Cardinal;
      Steps    : Integer;
      Distance : Integer;
    Begin
      Result := False;
      If (Control = Nil) Or (GetParentForm(Control) <> Self) Then
        Exit;
      If (Control Is TCustomComboBox) Or (Control Is TCustomListBox) Or
      (Control Is TCustomGrid) Or (Control Is TCustomMemo) Or (Control Is TSpinEdit) Then
        Exit;
      While (Control <> Nil) And Not(Control Is TScrollBox) Do
        Control := Control.Parent;
      If Control = Nil Then
        Exit;
      Box := TScrollBox(Control);
      If Box.VertScrollBar.Range <= Box.ClientHeight Then
        Exit;
      If fWheelTarget <> Box Then
        Begin
          fWheelTarget    := Box;
          fWheelRemainder := 0;
        End;
      Inc(fWheelRemainder, Delta);
      Steps           := fWheelRemainder Div WHEEL_DELTA;
      fWheelRemainder := fWheelRemainder Mod WHEEL_DELTA;
      Lines           := 3;
      SystemParametersInfo(SPI_GETWHEELSCROLLLINES, 0, @Lines, 0);
      If Lines = Cardinal( -1) Then
        Distance := Box.ClientHeight
      Else
        Distance                 := Integer(Lines) * (Abs(Font.Height) + 4);
      Box.VertScrollBar.Position := Box.VertScrollBar.Position - Steps * Distance;
      Result                     := True;
    End;

  Procedure TfrmPreferences.NavigationClick(Sender : TObject);
    Begin
      If navPages.ItemIndex >= 0 Then
        pages.ActivePageIndex := navPages.ItemIndex;
    End;

  Procedure TfrmPreferences.PagesChanged(Sender : TObject);
    Begin
      navPages.ItemIndex := pages.ActivePageIndex;
      navPages.Invalidate;
    End;

  Procedure TfrmPreferences.NavigationDrawItem(Control : TWinControl; Index : Integer; Rect : TRect; State : TOwnerDrawState);
    Begin
      If odSelected In State Then
        navPages.Canvas.Brush.Color := clWindow
      Else
        navPages.Canvas.Brush.Color := clBtnFace;
      navPages.Canvas.FillRect(Rect);
      navPages.Canvas.Font.Assign(Font);
      navPages.Canvas.Font.Color := clWindowText;
      DrawText(navPages.Canvas.Handle, PChar(navPages.Items[Index]), -1, Rect, DT_SINGLELINE Or DT_VCENTER Or DT_CENTER Or DT_END_ELLIPSIS);
    End;

  Procedure TfrmPreferences.FormCreate(Sender : TObject);
    Var
      i         : Integer;
      StyleName : String;
    Begin
      LoadGuakeImage(imgHeader, 'GUAKE_GUAKE_48');
      navPages.ItemIndex := 0;
      fLoading           := True;
      For i              := 0 To GuakePaletteCount - 1 Do
        ctlPaletteName.Items.Add(GuakePaletteName(i));
      ctlPaletteName.Items.Add('Custom');
      For StyleName In TStyleManager.StyleNames Do
        ctlGtkThemeName.Items.Add(StyleName);
      ctlDisplayN.Items.Add('Primary');
      For i := 0 To Screen.MonitorCount - 1 Do
        ctlDisplayN.Items.Add(IntToStr(i));
      fLoading := False;
    End;

  Procedure TfrmPreferences.FormDestroy(Sender : TObject);
    Begin
      fSettings  := Nil;
      fLocalizer := Nil;
      fLog       := Nil;
    End;

  Procedure TfrmPreferences.Bind(Settings : TGuakeSettings; Localizer : TGuakeLocalization; Log : TGuakeLog);
    Begin
      If Settings = Nil Then
        Raise EArgumentNilException.Create('Settings');
      fSettings  := Settings;
      fLocalizer := Localizer;
      fLog       := Log;
      Localize;
      LoadControls;
    End;

  Procedure TfrmPreferences.LoadControls;
    Var
      i       : Integer;
      j       : Integer;
      n       : Integer;
      c       : TComponent;
      k       : TGuakeSetting;
      d       : TGuakeSettingDefinition;
      Value   : String;
      Profile : TShellProfile;
      Shell   : TGuakeShell;
    Begin
      If fSettings = Nil Then
        Exit;
      fLoading := True;
      Try
        For i := 0 To ComponentCount - 1 Do
          Begin
            c := Components[i];
            If Not(c Is TControl) Or (c.Tag <= 0) Or (c.Tag > Ord(High(TGuakeSetting)) + 1) Then
              Continue;
            k                := TGuakeSetting(c.Tag - 1);
            d                := TGuakeSettings.Definition(k);
            TControl(c).Hint := Translate(d.Description);
            Value            := fSettings.GetValue(k);
            If c Is TRadioButton Then
              TRadioButton(c).Checked := StrToInt(Value) = TRadioButton(c).HelpContext
            Else If c Is TCheckBox Then
              Begin
                If d.Kind = skInteger Then
                  TCheckBox(c).Checked := Value <> '0'
                Else
                  TCheckBox(c).Checked := SameText(Value, 'true') Or (Value = '1');
              End
            Else If c Is TSpinEdit Then
              TSpinEdit(c).Value := StrToInt(Value)
            Else If c Is TTrackBar Then
              Begin
                If d.Kind = skDouble Then
                  n := Round(StrToFloat(Value, TFormatSettings.Invariant) * 100)
                Else
                  n := StrToInt(Value);
                If k = gskStyleBackgroundTransparency Then
                  n                                                              := 100 - n;
                TTrackBar(c).Position                                            := n;
                TLabel(FindComponent('value' + Copy(c.Name, 4, MaxInt))).Caption :=
                IfThen(d.Kind = skDouble, FormatFloat('0.00', n / 100, TFormatSettings.Invariant), IntToStr(n));
              End
            Else If c Is TComboBox Then
              Begin
                If d.Kind = skInteger Then
                  If k = gskGeneralDisplayN Then
                    Begin
                      j                     := ctlDisplayN.Items.IndexOf(Value);
                      ctlDisplayN.ItemIndex := j;
                      If j < 0 Then
                        ctlDisplayN.Text := Value;
                    End
                  Else
                    TComboBox(c).ItemIndex := StrToInt(Value)
                Else If (k = gskGeneralCompatBackspace) Or (k = gskGeneralCompatDelete) Then
                  Begin
                    If Value = 'ascii-delete' Then
                      j := 0
                    Else If Value = 'delete-sequence' Then
                      j := 1
                    Else If Value = 'ascii-backspace' Then
                      j := 2
                    Else
                      j                    := -1;
                    TComboBox(c).ItemIndex := j;
                  End
                Else If k = gskGeneralDefaultShell Then
                  Begin
                    ctlDefaultShell.ItemIndex := -1;
                    ctlDefaultShell.Text      := Value;
                    If Value = '' Then
                      ctlDefaultShell.ItemIndex := 0
                    Else
                      For Shell := Low(TGuakeShell) To High(TGuakeShell) Do
                        Begin
                          Profile := TShellProfile.Resolve(Shell);
                          If SameText(Profile.Executable, Value) Or
                          ((Shell = gsCmd) And SameText(Value, 'cmd')) Or
                          ((Shell = gsPowerShell) And SameText(Value, 'powershell')) Or
                          ((Shell = gsBash) And SameText(Value, 'bash')) Or
                          ((Shell = gsZsh) And SameText(Value, 'zsh')) Then
                            ctlDefaultShell.ItemIndex := Ord(Shell) + 1;
                        End;
                  End
                Else
                  Begin
                    j                      := TComboBox(c).Items.IndexOf(Value);
                    TComboBox(c).ItemIndex := j;
                    If j < 0 Then
                      TComboBox(c).Text := Value;
                  End;
              End
            Else If c Is TEdit Then
              TEdit(c).Text := Value
            Else If c = ctlFontStyle Then
              ctlFontStyle.Caption := Value;
          End;
        FillShortcuts;
        LoadPalette;
        UpdateSensitivity;
      Finally
        fLoading := False;
      End;
    End;

  Procedure TfrmPreferences.UpdateSensitivity;
    Begin
      ctlDropDownAnimationDuration.Enabled    := ctlDropDownAnimation.Checked;
      ctlPromptOnQuit.Enabled                 := ctlPromptOnCloseTab.ItemIndex <> 2;
      ctlRestoreTabsNotify.Enabled            := ctlRestoreTabsStartup.Checked;
      ctlTabActivityNewTabGrace.Enabled       := ctlDisplayTabActivity.Checked;
      ctlTabActivityFocusLossGrace.Enabled    := ctlDisplayTabActivity.Checked;
      ctlGtkThemeName.Enabled                 := Not ctlGtkUseSystemDefaultTheme.Checked;
      ctlGtkPreferDarkTheme.Enabled           := Not ctlGtkUseSystemDefaultTheme.Checked;
      ctlCustomSearch.Enabled                 := ctlSearchEngineSelect.ItemIndex = 5;
      ctlLazyLoseFocus.Enabled                := ctlWindowLosefocus.Checked;
      ctlFullscreenHideTabbar.Enabled         := ctlWindowTabbar.Checked;
      ctlHideTabsIfOneTab.Enabled             := ctlWindowTabbar.Checked;
      ctlDisplayN.Enabled                     := Not ctlMouseDisplay.Checked;
      ctlWindowHorizontalDisplacement.Enabled := Not ctlAlignCenter.Checked;
      ctlTabNameDisplay.Enabled               := ctlUseVteTitles.Checked;
      ctlMaxTabNameLength.Enabled             := ctlUseVteTitles.Checked;
      ctlHistorySize.Enabled                  := Not ctlInfiniteHistory.Checked;
      ctlFontStyle.Enabled                    := Not ctlUseDefaultFont.Checked;
      ctlQuickOpenCommandLine.Enabled         := ctlQuickOpenEnable.Checked;
      ctlQuickOpenInCurrentTerminal.Enabled   := ctlQuickOpenEnable.Checked;
    End;

  Function TfrmPreferences.ControlValue(Control : TControl; Key : TGuakeSetting) : String;
    Const
      EraseBindings : Array[0..2] Of String = ('ascii-delete', 'delete-sequence', 'ascii-backspace');
      ShellNames : Array[0..3] Of String = ('cmd', 'powershell', 'bash', 'zsh');
    Var
      d : TGuakeSettingDefinition;
      v : Double;
    Begin
      d := TGuakeSettings.Definition(Key);
      If Control Is TRadioButton Then
        Result := IntToStr(Control.HelpContext)
      Else If Control Is TCheckBox Then
        Begin
          If d.Kind = skInteger Then
            Result := IntToStr(Ord(TCheckBox(Control).Checked))
          Else
            Result := LowerCase(BoolToStr(TCheckBox(Control).Checked, True));
        End
      Else If Control Is TSpinEdit Then
        Result := TSpinEdit(Control).Text
      Else If Control Is TTrackBar Then
        Begin
          v := TTrackBar(Control).Position;
          If d.Kind = skDouble Then
            v := v / 100;
          If Key = gskStyleBackgroundTransparency Then
            v    := 100 - v;
          Result := FloatToStr(v, TFormatSettings.Invariant);
        End
      Else If Control Is TComboBox Then
        Begin
          If Key = gskGeneralDisplayN Then
            If ctlDisplayN.ItemIndex = 0 Then
              Result := '-1'
            Else
              Result := ctlDisplayN.Text
          Else If d.Kind = skInteger Then
            Result := IntToStr(TComboBox(Control).ItemIndex)
          Else If (Key = gskGeneralCompatBackspace) Or (Key = gskGeneralCompatDelete) Then
            Begin
              If (TComboBox(Control).ItemIndex < 0) Or (TComboBox(Control).ItemIndex > 2) Then
                Raise EArgumentException.Create('Select an erase binding');
              Result := EraseBindings[TComboBox(Control).ItemIndex];
            End
          Else If Key = gskGeneralDefaultShell Then
            Begin
              If ctlDefaultShell.ItemIndex = 0 Then
                Result := ''
              Else If ctlDefaultShell.ItemIndex In [1..4] Then
                Begin
                  Result := ShellNames[ctlDefaultShell.ItemIndex - 1];
                End
              Else
                Result := ctlDefaultShell.Text;
            End
          Else
            Result := TComboBox(Control).Text;
        End
      Else If Control Is TEdit Then
        Result := TEdit(Control).Text
      Else
        Result := fSettings.GetValue(Key);
    End;

  Procedure TfrmPreferences.Commit(Candidate : TGuakeSettings);
    Begin
      Candidate.Save;
      fSettings.Assign(Candidate);
      LoadControls;
      If Assigned(fOnSettingsChanged) Then
        fOnSettingsChanged(Self);
    End;

  Procedure TfrmPreferences.SetPreference(Key : TGuakeSetting; Const Value : String);
    Var
      Candidate : TGuakeSettings;
    Begin
      If fSettings = Nil Then
        Raise EInvalidOpException.Create('Preferences are not bound');
      Candidate := TGuakeSettings.Create(fSettings.FileName);
      Try
        Candidate.Assign(fSettings);
        Candidate.SetValue(Key, Value);
        Commit(Candidate);
      Finally
        Candidate.Free;
      End;
    End;

  Procedure TfrmPreferences.SettingChanged(Sender : TObject);
    Var
      c         : TControl;
      k         : TGuakeSetting;
      Value     : String;
      Candidate : TGuakeSettings;
      i         : Integer;
    Begin
      If fLoading Or (fSettings = Nil) Or Not(Sender Is TControl) Then
        Exit;
      c := TControl(Sender);
      If (c Is TRadioButton) And Not TRadioButton(c).Checked Then
        Exit;
      If (c.Tag < 1) Or (c.Tag > Ord(High(TGuakeSetting)) + 1) Then
        Exit;
      // Editable combo boxes commit a selected item immediately, and typed text on exit.
      If (c Is TComboBox) And (TComboBox(c).Style = csDropDown) And TComboBox(c).Focused And (TComboBox(c).ItemIndex < 0) Then
        Exit;
      k     := TGuakeSetting(c.Tag - 1);
      Value := ControlValue(c, k);
      If fSettings.GetValue(k) = Value Then
        Exit;
      Try
        If k = gskStyleFontPaletteName Then
          Begin
            i := ctlPaletteName.Items.IndexOf(Value);
            If (i < 0) Or (i >= GuakePaletteCount) Then
              Exit;
            Candidate := TGuakeSettings.Create(fSettings.FileName);
            Try
              Candidate.Assign(fSettings);
              Candidate.Style.Font.PaletteName := GuakePaletteName(i);
              Candidate.Style.Font.Palette     := GuakePaletteValue(i);
              Commit(Candidate);
            Finally
              Candidate.Free;
            End;
          End
        Else
          SetPreference(k, Value);
      Except
        LoadControls;
        Raise;
      End;
    End;

  Procedure TfrmPreferences.BrowseClick(Sender : TObject);
    Var
      d : TOpenDialog;
      k : TGuakeSetting;
    Begin
      If fSettings = Nil Then
        Exit;
      k := TGuakeSetting(TControl(Sender).Tag - 1);
      If k = gskGeneralBackgroundImageFile Then
        d := dlgBackground
      Else
        d        := dlgCustomCommands;
      d.FileName := fSettings.GetValue(k);
      If d.Execute(Handle) Then
        SetPreference(k, d.FileName);
    End;

  Procedure TfrmPreferences.ClearBackgroundClick(Sender : TObject);
    Begin
      SetPreference(gskGeneralBackgroundImageFile, '');
    End;

  Procedure TfrmPreferences.FontClick(Sender : TObject);
    Var
      Value : String;
      Name  : String;
      p     : Integer;
      Size  : Integer;
    Begin
      Value             := fSettings.Style.Font.Style;
      p                 := LastDelimiter(' ', Value);
      Name              := Copy(Value, 1, p - 1);
      Size              := StrToIntDef(Copy(Value, p + 1, MaxInt), 10);
      dlgFont.Font.Name := Name;
      dlgFont.Font.Size := Size;
      If dlgFont.Execute(Handle) Then
        SetPreference(gskStyleFontStyle, dlgFont.Font.Name + ' ' + IntToStr(dlgFont.Font.Size));
    End;

  Function ParsePaletteColor(Const Value : String) : TColor;
    Var
      Text : String;
      r    : Integer;
      g    : Integer;
      b    : Integer;
    Begin
      Text := Value;
      If Copy(Text, 1, 1) = '#' Then
        Delete(Text, 1, 1);
      If Length(Text) = 12 Then
        Begin
          r := StrToIntDef('$' + Copy(Text, 1, 4), 0) Div 257;
          g := StrToIntDef('$' + Copy(Text, 5, 4), 0) Div 257;
          b := StrToIntDef('$' + Copy(Text, 9, 4), 0) Div 257;
        End
      Else If Length(Text) = 6 Then
        Begin
          r := StrToIntDef('$' + Copy(Text, 1, 2), 0);
          g := StrToIntDef('$' + Copy(Text, 3, 2), 0);
          b := StrToIntDef('$' + Copy(Text, 5, 2), 0);
        End
      Else
        Begin
          r := 0;
          g := 0;
          b := 0;
        End;
      Result := RGB(r, g, b);
    End;

  Procedure TfrmPreferences.LoadPalette;
    Var
      Colors : TArray<String>;
      i      : Integer;
      Box    : TColorBox;
    Begin
      Colors := fSettings.Style.Font.Palette.Split([':']);
      For i  := 0 To Min(17, High(Colors)) Do
        Begin
          Box          := TColorBox(FindComponent('colorPalette' + IntToStr(i)));
          Box.Selected := ParsePaletteColor(Colors[i]);
        End;
      paletteDemo.Invalidate;
    End;

  Procedure TfrmPreferences.PaletteColorChanged(Sender : TObject);
    Var
      Colors    : TArray<String>;
      Index     : Integer;
      i         : Integer;
      Color     : COLORREF;
      Candidate : TGuakeSettings;
      Value     : String;
    Begin
      If fLoading Or (fSettings = Nil) Then
        Exit;
      Colors := fSettings.Style.Font.Palette.Split([':']);
      If Length(Colors) <> 18 Then
        Colors      := TGuakeSettings.Definition(gskStyleFontPalette).DefaultValue.Split([':']);
      Index         := -TControl(Sender).Tag - 100;
      Color         := ColorToRGB(TColorBox(Sender).Selected);
      Colors[Index] := Format('#%.4x%.4x%.4x', [GetRValue(Color) * 257, GetGValue(Color) * 257, GetBValue(Color) * 257]);
      Value         := '';
      For i         := 0 To High(Colors) Do
        Begin
          If i > 0 Then
            Value := Value + ':';
          Value   := Value + Colors[i];
        End;
      Candidate := TGuakeSettings.Create(fSettings.FileName);
      Try
        Candidate.Assign(fSettings);
        Candidate.Style.Font.Palette     := Value;
        Candidate.Style.Font.PaletteName := 'Custom';
        Commit(Candidate);
      Finally
        Candidate.Free;
      End;
    End;

  Procedure TfrmPreferences.DemoPaint(Sender : TObject);
    Var
      i     : Integer;
      Width : Integer;
      r     : TRect;
      Box   : TColorBox;
    Begin
      paletteDemo.Canvas.Brush.Color := colorPalette17.Selected;
      paletteDemo.Canvas.FillRect(paletteDemo.ClientRect);
      paletteDemo.Canvas.Font.Name  := 'Consolas';
      paletteDemo.Canvas.Font.Color := colorPalette16.Selected;
      paletteDemo.Canvas.TextOut(12, 8, 'Guake > CMD | PowerShell | Bash | Zsh');
      Width := (paletteDemo.Width - 24) Div 16;
      For i := 0 To 15 Do
        Begin
          Box                            := TColorBox(FindComponent('colorPalette' + IntToStr(i)));
          paletteDemo.Canvas.Brush.Color := Box.Selected;
          r                              := Rect(12 + i * Width, 38, 12 + (i + 1) * Width - 3, 64);
          paletteDemo.Canvas.FillRect(r);
        End;
    End;

/// <summary>Przyporządkowuje klucz akceleratora do kategorii z prefs.py oraz powłok Windows.</summary>
/// <param name="Key">Identyfikator ustawienia.</param>
/// <returns>Indeks kategorii skrótu.</returns>

  Function ShortcutGroup(Key : TGuakeSetting) : Integer;
    Var
      Name : String;
    Begin
      Name := ',' + TGuakeSettings.Definition(Key).Key + ',';
      If Pos(Name, ',show-hide,show-focus,toggle-fullscreen,toggle-hide-on-lose-focus,quit,reset-terminal,search-terminal,') > 0 Then
        Exit(0);
      If Pos(Name, ',new-tab,new-tab-home,new-tab-cwd,close-tab,rename-current-tab,new-tab-zsh,new-tab-bash,new-tab-cmd,new-tab-powershell,') > 0 Then
        Exit(1);
      If Pos(Name, ',split-tab-vertical,split-tab-horizontal,close-terminal,focus-terminal-up,focus-terminal-down,focus-terminal-left,focus-terminal-right,move-terminal-split-up,move-terminal-split-down,move-terminal-split-right,move-terminal-split-left,') > 0 Then
        Exit(2);
      If Pos(Name, ',previous-tab,previous-tab-alt,next-tab,next-tab-alt,move-tab-left,move-tab-right,switch-tab1,switch-tab2,switch-tab3,switch-tab4,switch-tab5,switch-tab6,switch-tab7,switch-tab8,switch-tab9,switch-tab10,switch-tab-last,') > 0 Then
        Exit(3);
      If Pos(Name, ',zoom-out,zoom-in,zoom-in-alt,increase-height,decrease-height,increase-transparency,decrease-transparency,toggle-transparency,') > 0 Then
        Exit(4);
      If Pos(Name, ',clipboard-copy,clipboard-paste,select-all,') > 0 Then
        Exit(5);
      If Pos(Name, ',search-on-web,open-link-under-terminal-cursor,') > 0 Then
        Exit(6);
      Result := 6;
    End;

  Procedure TfrmPreferences.FillShortcuts;
    Const
      GroupNames : Array[0..6] Of String = ('General', 'Tab management', 'Split management', 'Navigation', 'Appearance', 'Clipboard', 'Extra features');
    Var
      k           : TGuakeSetting;
      g           : Integer;
      n           : Integer;
      Selected    : Integer;
      NewSelected : Integer;
      d           : TGuakeSettingDefinition;

      Procedure AddRow(Value : Integer);
        Begin
          n := Length(fShortcutRows);
          SetLength(fShortcutRows, n + 1);
          fShortcutRows[n] := Value;
          If Value = Selected Then
            NewSelected := n + 1;
        End;

    Begin
      Selected := -1;
      If (gridShortcuts.Row > 0) And (gridShortcuts.Row <= Length(fShortcutRows)) Then
        Selected  := fShortcutRows[gridShortcuts.Row - 1];
      NewSelected := 1;
      SetLength(fShortcutRows, 0);
      For g := 0 To 6 Do
        Begin
          AddRow( -g - 1);
          If Not fCollapsedGroups[g] Then
            For k := Low(TGuakeSetting) To High(TGuakeSetting) Do
              If (Pos('keybindings.', TGuakeSettings.Definition(k).Section) = 1) And (ShortcutGroup(k) = g) Then
                AddRow(Ord(k));
        End;
      gridShortcuts.RowCount     := Length(fShortcutRows) + 1;
      gridShortcuts.Cells[0, 0]  := Translate('Action');
      gridShortcuts.Cells[1, 0]  := Translate('Shortcut');
      gridShortcuts.ColWidths[0] := 560;
      gridShortcuts.ColWidths[1] := 300;
      For n                      := 0 To High(fShortcutRows) Do
        Begin
          g                             := fShortcutRows[n];
          gridShortcuts.Cells[1, n + 1] := '';
          If g < 0 Then
            Begin
              g := -g - 1;
              If fCollapsedGroups[g] Then
                gridShortcuts.Cells[0, n + 1] := '▶ '
              Else
                gridShortcuts.Cells[0, n + 1] := '▼ ';
              gridShortcuts.Cells[0, n + 1]   := gridShortcuts.Cells[0, n + 1] + Translate(GroupNames[g]);
            End
          Else
            Begin
              k                             := TGuakeSetting(g);
              d                             := TGuakeSettings.Definition(k);
              gridShortcuts.Cells[0, n + 1] := '    ' + Translate(d.Summary);
              gridShortcuts.Cells[1, n + 1] := fSettings.GetValue(k);
            End;
        End;
      gridShortcuts.Row := EnsureRange(NewSelected, 1, gridShortcuts.RowCount - 1);
    End;

  Procedure TfrmPreferences.ToggleShortcutGroup(Row : Integer);
    Var
      g : Integer;
    Begin
      If (Row < 1) Or (Row > Length(fShortcutRows)) Then
        Exit;
      g := fShortcutRows[Row - 1];
      If g >= 0 Then
        Exit;
      fCapturingShortcut        := False;
      fCollapsedGroups[ -g - 1] := Not fCollapsedGroups[ -g - 1];
      FillShortcuts;
    End;

  Procedure TfrmPreferences.ShortcutMouseDown(Sender : TObject; Button : TMouseButton; Shift : TShiftState; x, y : Integer);
    Var
      Col : Integer;
      Row : Integer;
    Begin
      If Button <> mbLeft Then
        Exit;
      gridShortcuts.MouseToCell(x, y, Col, Row);
      If (Row < 1) Or (Row > Length(fShortcutRows)) Then
        Exit;
      gridShortcuts.Row := Row;
      If fShortcutRows[Row - 1] < 0 Then
        ToggleShortcutGroup(Row)
      Else
        ShortcutDblClick(Sender);
    End;

  Procedure TfrmPreferences.ShortcutDrawCell(Sender : TObject; ACol, ARow : Integer; Rect : TRect; State : TGridDrawState);
    Begin
      If (ARow < 1) Or (ARow > Length(fShortcutRows)) Or (fShortcutRows[ARow - 1] >= 0) Then
        Exit;
      With gridShortcuts.Canvas Do
        Begin
          Brush.Color := clBtnFace;
          If gdSelected In State Then
            Brush.Color := clHighlight;
          FillRect(Rect);
          Font.Assign(gridShortcuts.Font);
          Font.Style := [fsBold];
          Font.Color := clWindowText;
          If gdSelected In State Then
            Font.Color := clHighlightText;
          TextRect(Rect, Rect.Left + 3, Rect.Top + 4, gridShortcuts.Cells[ACol, ARow]);
          Font.Assign(gridShortcuts.Font);
        End;
    End;

  Function CanonicalShortcut(Const Value : String) : String;
    Var
      s         : String;
      Key       : Word;
      Modifiers : Cardinal;
    Begin
      If ParseAccelerator(Value, Key, Modifiers) Then
        Exit(Format('%d:%d', [Key, Modifiers]));
      s      := LowerCase(Value);
      Result := '';
      If (Pos('<control>', s) > 0) Or (Pos('<primary>', s) > 0) Then
        Result := '<control>';
      If Pos('<alt>', s) > 0 Then
        Result := Result + '<alt>';
      If Pos('<shift>', s) > 0 Then
        Result := Result + '<shift>';
      If Pos('<super>', s) > 0 Then
        Result := Result + '<super>';
      s        := StringReplace(s, '<control>', '', [rfReplaceAll]);
      s        := StringReplace(s, '<primary>', '', [rfReplaceAll]);
      s        := StringReplace(s, '<alt>', '', [rfReplaceAll]);
      s        := StringReplace(s, '<shift>', '', [rfReplaceAll]);
      s        := StringReplace(s, '<super>', '', [rfReplaceAll]);
      Result   := Result + s;
    End;

  Procedure TfrmPreferences.SetShortcut(Key : TGuakeSetting; Const Accelerator : String);
    Var
      Other : TGuakeSetting;
      d     : TGuakeSettingDefinition;
    Begin
      If Pos('keybindings.', TGuakeSettings.Definition(Key).Section) <> 1 Then
        Raise EArgumentException.Create('Not a shortcut setting');
      If (Accelerator <> '') And Not SameText(Accelerator, 'disabled') Then
        For Other := Low(TGuakeSetting) To High(TGuakeSetting) Do
          Begin
            d := TGuakeSettings.Definition(Other);
            If (Other <> Key) And (Pos('keybindings.', d.Section) = 1) And
            (CanonicalShortcut(fSettings.GetValue(Other)) = CanonicalShortcut(Accelerator)) Then
              Raise EArgumentException.CreateFmt('%s: %s', [Translate('Shortcut already in use'), Translate(d.Summary)]);
          End;
      SetPreference(Key, Accelerator);
    End;

  Procedure TfrmPreferences.ShortcutDblClick(Sender : TObject);
    Begin
      If (gridShortcuts.Row < 1) Or (gridShortcuts.Row > Length(fShortcutRows)) Or (fShortcutRows[gridShortcuts.Row - 1] < 0) Then
        Exit;
      fCapturingShortcut                        := True;
      gridShortcuts.Cells[1, gridShortcuts.Row] := Translate('Press a key combination');
    End;

  Procedure TfrmPreferences.ShortcutKeyDown(Sender : TObject; Var Key : Word; Shift : TShiftState);
    Var
      Accelerator : String;
      Name        : String;
    Begin
      If (gridShortcuts.Row > 0) And (gridShortcuts.Row <= Length(fShortcutRows)) And (fShortcutRows[gridShortcuts.Row - 1] < 0) Then
        Begin
          If Key In [VK_RETURN, VK_SPACE] Then
            ToggleShortcutGroup(gridShortcuts.Row)
          Else If ((Key = VK_LEFT) And Not fCollapsedGroups[ -fShortcutRows[gridShortcuts.Row - 1] - 1]) Or
          ((Key = VK_RIGHT) And fCollapsedGroups[ -fShortcutRows[gridShortcuts.Row - 1] - 1]) Then
            ToggleShortcutGroup(gridShortcuts.Row);
          If Key In [VK_RETURN, VK_SPACE, VK_LEFT, VK_RIGHT] Then
            Key := 0;
          Exit;
        End;
      If Not fCapturingShortcut Or (gridShortcuts.Row < 1) Then
        Exit;
      If Key = VK_ESCAPE Then
        Begin
          fCapturingShortcut := False;
          FillShortcuts;
          Key := 0;
          Exit;
        End;
      If Key In [VK_SHIFT, VK_CONTROL, VK_MENU, VK_LWIN, VK_RWIN] Then
        Exit;
      If Key = VK_BACK Then
        Accelerator := 'disabled'
      Else
        Begin
          Name := '';
          If (Key >= Ord('A')) And (Key <= Ord('Z')) Then
            Name := LowerCase(Char(Key))
          Else If (Key >= Ord('0')) And (Key <= Ord('9')) Then
            Name := Char(Key)
          Else If (Key >= VK_F1) And (Key <= VK_F24) Then
            Name := 'F' + IntToStr(Key - VK_F1 + 1)
          Else
            Case Key Of
              VK_RETURN :
                Name := 'Return';
              VK_TAB :
                Name := 'Tab';
              VK_SPACE :
                Name := 'space';
              VK_PRIOR :
                Name := 'Page_Up';
              VK_NEXT :
                Name := 'Page_Down';
              VK_HOME :
                Name := 'Home';
              VK_END :
                Name := 'End';
              VK_UP :
                Name := 'Up';
              VK_DOWN :
                Name := 'Down';
              VK_LEFT :
                Name := 'Left';
              VK_RIGHT :
                Name := 'Right';
              VK_INSERT :
                Name := 'Insert';
              VK_DELETE :
                Name := 'Delete';
              VK_OEM_PLUS :
                If ssShift In Shift Then
                  Name := 'plus'
                Else
                  Name := 'equal';
              VK_OEM_3 :
                If ssShift In Shift Then
                  Name := 'asciitilde'
                Else
                  Name := 'grave';
              VK_OEM_MINUS :
                Name := 'minus';
              VK_OEM_COMMA :
                Name := 'comma';
              VK_OEM_PERIOD :
                Name := 'period';
            End;
          If Name = '' Then
            Exit;
          Accelerator := '';
          If ssCtrl In Shift Then
            Accelerator := Accelerator + '<Control>';
          If ssAlt In Shift Then
            Accelerator := Accelerator + '<Alt>';
          If ssShift In Shift Then
            Accelerator := Accelerator + '<Shift>';
          If (GetKeyState(VK_LWIN) < 0) Or (GetKeyState(VK_RWIN) < 0) Then
            Accelerator := Accelerator + '<Super>';
          Accelerator   := Accelerator + Name;
        End;
      Key := 0;
      Try
        SetShortcut(TGuakeSetting(fShortcutRows[gridShortcuts.Row - 1]), Accelerator);
      Finally
        fCapturingShortcut := False;
        FillShortcuts;
      End;
    End;

  Procedure TfrmPreferences.ResetCompatibility;
    Var
      Candidate : TGuakeSettings;
    Begin
      Candidate := TGuakeSettings.Create(fSettings.FileName);
      Try
        Candidate.Assign(fSettings);
        Candidate.Reset(gskGeneralCompatBackspace);
        Candidate.Reset(gskGeneralCompatDelete);
        Candidate.Reset(gskGeneralWordChars);
        Commit(Candidate);
      Finally
        Candidate.Free;
      End;
    End;

  Procedure TfrmPreferences.ResetCompatibilityClick(Sender : TObject);
    Begin
      ResetCompatibility;
    End;

  Procedure TfrmPreferences.CloseClick(Sender : TObject);
    Begin
      If fsModal In FormState Then
        ModalResult := mrClose
      Else
        Close;
    End;

  Procedure TfrmPreferences.FormClose(Sender : TObject; Var Action : TCloseAction);
    Begin
      If (ActiveControl Is TEdit) Or (ActiveControl Is TSpinEdit) Or (ActiveControl Is TComboBox) Then
        SettingChanged(ActiveControl);
    End;

  Procedure TfrmPreferences.ApplicationException(Sender : TObject; e : Exception);
    Begin
      If e Is EAbort Then
        Exit;
      If fLog <> Nil Then
        fLog.TryLogException(e, 'Preferences');
      If Assigned(fOnError) Then
        fOnError(Sender, e)
      Else
        Application.ShowException(e);
    End;

End.
