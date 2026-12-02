{$StackFrames On}
/// <summary>Obsługuje rozwijane okno terminala, układ sesji, zasobnik i skróty Windows.</summary>
Unit frmMainU;

Interface

  Uses
    System.SysUtils, System.Classes, System.Generics.Collections, Winapi.Windows, Winapi.Messages,
    Vcl.Graphics, Vcl.Forms, Vcl.Controls, Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.Menus, Vcl.StdCtrls, Vcl.Buttons,
    Guake.QuickOpen, Guake.IPC, Guake.Settings, Guake.Localization, Guake.Logging, Guake.Sessions, Guake.Updates, fraTerminalU, frmSearchU;

  Type
    /// <summary>Polecenia okna związane z kartami, podziałami, schowkiem i wyszukiwaniem.</summary>
    TGuakeWindowCommand = (gwNewTab, gwCloseTab, gwSplitHorizontal, gwSplitVertical, gwCopy, gwPaste, gwSearch);

/// <summary>Zdarzenie przekazania tytułu i treści powiadomienia.</summary>
/// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
/// <param name="Title">Przetłumaczony nagłówek powiadomienia systemowego.</param>
/// <param name="Body">Przetłumaczona treść zależna od zdarzenia; komunikat startowy uwzględnia bieżący skrót.</param>

    TGuakeNotificationEvent = Procedure(Sender : TObject; Const Title, Body : String) Of Object;

/// <summary>Zdarzenie polecenia głównego okna terminala.</summary>
/// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
/// <param name="Command">Rodzaj akcji okna, np. nowa karta, podział lub schowek.</param>

    TGuakeCommandEvent = Procedure(Sender : TObject; Command : TGuakeWindowCommand) Of Object;

/// <summary>Główne rozwijane okno sesji i integracji z zasobnikiem.</summary>
/// <remarks>Statyczne kontrolki pochodzą z DFM; tylko układ kart i paneli zależny od danych jest tworzony dynamicznie.</remarks>
/// <threadsafety static="false" instance="false"/>
/// <permission cref="System.Classes.MainThreadID">Obiekt jest używany przez główny wątek VCL; nie udostępnia własnej synchronizacji zmian stanu.</permission>

    TfrmMain = Class(TForm)
      /// <summary>Pozycja zasobnika przełączająca widoczność okna terminala.</summary>
        miTrayToggle           : TMenuItem;
        /// <summary>Zegar opóźnionego wyświetlenia powiadomienia startowego.</summary>
        notificationTimer      : TTimer;
        /// <summary>Zegar sprawdzania fokusu i opóźnionego ukrywania okna.</summary>
        focusTimer             : TTimer;
        /// <summary>Podmenu poleceń użytkownika odczytanych z pliku konfiguracji.</summary>
        miCustomCommands       : TMenuItem;
        /// <summary>Zegar odroczonego automatycznego zapisu układu sesji.</summary>
        sessionTimer           : TTimer;
        /// <summary>Zegar animacji rozwijania i zwijania okna głównego.</summary>
        animationTimer         : TTimer;
        /// <summary>Zegar odbierania danych procesów i aktualizacji terminali.</summary>
        pollTimer              : TTimer;
        /// <summary>Panel zawierający drzewo widoków aktywnej karty.</summary>
        terminalHost           : TPanel;
        /// <summary>Pasek przełączania kart i obsługi menu kontekstowego.</summary>
        tabBar                 : TTabControl;
        /// <summary>Panel mieszczący pasek kart oraz przyciski nowej karty i listy kart.</summary>
        tabHost                : TPanel;
        /// <summary>Ikona Guake w systemowym obszarze powiadomień.</summary>
        trayIcon               : TTrayIcon;
        /// <summary>Menu ikony w systemowym obszarze powiadomień.</summary>
        trayMenu               : TPopupMenu;
        /// <summary>Pozycja otwierająca preferencje programu.</summary>
        miPreferences          : TMenuItem;
        /// <summary>Pozycja otwierająca informacje o programie.</summary>
        miAbout                : TMenuItem;
        /// <summary>Separator grup działań menu terminala.</summary>
        miSeparator            : TMenuItem;
        /// <summary>Pozycja menu dla opcji: akcelerator zakończenia aplikacji.</summary>
        miQuit                 : TMenuItem;
        /// <summary>Menu kontekstowe obszaru terminala.</summary>
        terminalMenu           : TPopupMenu;
        /// <summary>Pozycja menu dla opcji: akcelerator utworzenia karty z domyślną powłoką.</summary>
        miNewTab               : TMenuItem;
        /// <summary>Pozycja menu dla opcji: akcelerator zamknięcia aktywnej karty.</summary>
        miCloseTab             : TMenuItem;
        /// <summary>Pozycja tworząca poziomy podział terminala.</summary>
        miSplitHorizontal      : TMenuItem;
        /// <summary>Pozycja tworząca pionowy podział terminala.</summary>
        miSplitVertical        : TMenuItem;
        /// <summary>Pozycja kopiowania zaznaczonego tekstu do schowka.</summary>
        miCopy                 : TMenuItem;
        /// <summary>Pozycja wklejania tekstu ze schowka do procesu terminala.</summary>
        miPaste                : TMenuItem;
        /// <summary>Pozycja otwierająca wyszukiwanie w terminalu.</summary>
        miSearch               : TMenuItem;
        /// <summary>Menu kontekstowe operacji na karcie.</summary>
        tabMenu                : TPopupMenu;
        /// <summary>Pozycja przełączająca tryb pełnoekranowy.</summary>
        miFullscreen           : TMenuItem;
        /// <summary>Pozycja menu dla opcji: akcelerator zamknięcia aktywnego panelu.</summary>
        miCloseTerminal        : TMenuItem;
        /// <summary>Pozycja zapisująca tekst terminala do pliku.</summary>
        miSaveTerminal         : TMenuItem;
        /// <summary>Pozycja menu dla opcji: akcelerator przywrócenia stanu terminala.</summary>
        miResetTerminal        : TMenuItem;
        /// <summary>Separator grup działań menu terminala.</summary>
        miTerminalSeparator1   : TMenuItem;
        /// <summary>Separator grup działań menu terminala.</summary>
        miTerminalSeparator2   : TMenuItem;
        /// <summary>Separator grup działań menu terminala.</summary>
        miTerminalSeparator3   : TMenuItem;
        /// <summary>Separator grup działań menu terminala.</summary>
        miTerminalSeparator4   : TMenuItem;
        /// <summary>Separator grup działań menu terminala.</summary>
        miTerminalSeparator5   : TMenuItem;
        /// <summary>Separator grup działań menu terminala.</summary>
        miTerminalSeparator6   : TMenuItem;
        /// <summary>Pozycja otwierająca odnośnik pod kursorem terminala.</summary>
        miOpenLink             : TMenuItem;
        /// <summary>Pozycja wyszukująca zaznaczony tekst w Internecie.</summary>
        miSearchWeb            : TMenuItem;
        /// <summary>Pozycja otwierająca rozpoznany plik w skonfigurowanym edytorze.</summary>
        miQuickOpen            : TMenuItem;
        /// <summary>Pozycja preferencji w menu terminala.</summary>
        miTerminalPreferences  : TMenuItem;
        /// <summary>Pozycja informacji o programie w menu terminala.</summary>
        miTerminalAbout        : TMenuItem;
        /// <summary>Pozycja zakończenia aplikacji w menu terminala.</summary>
        miTerminalQuit         : TMenuItem;
        /// <summary>Pozycja zmiany własnego tytułu karty.</summary>
        miRenameTab            : TMenuItem;
        /// <summary>Pozycja przywracająca domyślne kolory karty.</summary>
        miRestoreTabColors     : TMenuItem;
        /// <summary>Przycisk tworzący kartę domyślnej powłoki; prawy przycisk myszy otwiera wybór powłoki.</summary>
        btnAddTab              : TSpeedButton;
        /// <summary>Przycisk rozwijający listę otwartych kart.</summary>
        btnTabList             : TSpeedButton;
        /// <summary>Menu wyboru aktywnej karty według jej tytułu.</summary>
        tabListMenu            : TPopupMenu;
        /// <summary>Pozycja tworzenia nowej karty w menu zasobnika.</summary>
        miTrayNewTab           : TMenuItem;
        /// <summary>Pozycja zapisująca bieżący układ kart i podziałów.</summary>
        miSaveTabs             : TMenuItem;
        /// <summary>Pozycja przywracająca zapisany układ kart i podziałów.</summary>
        miRestoreTabs          : TMenuItem;
        /// <summary>Separator grup działań menu terminala.</summary>
        miTraySeparator1       : TMenuItem;
        /// <summary>Separator grup działań menu terminala.</summary>
        miTraySeparator2       : TMenuItem;
        /// <summary>Podmenu tworzenia karty wskazanej powłoki.</summary>
        miNewShellTab          : TMenuItem;
        /// <summary>Submenu nowych kart wybranej powłoki z potwierdzeniem UAC.</summary>
        miNewAdminShellTab     : TMenuItem;
        /// <summary>Nowa karta Zsh jako administrator.</summary>
        miAdminZsh             : TMenuItem;
        /// <summary>Nowa karta Bash jako administrator.</summary>
        miAdminBash            : TMenuItem;
        /// <summary>Nowa karta CMD jako administrator.</summary>
        miAdminCmd             : TMenuItem;
        /// <summary>Nowa karta PowerShell jako administrator.</summary>
        miAdminPowerShell      : TMenuItem;
        /// <summary>Submenu administratora w menu przycisku nowej karty.</summary>
        miPopupAdminShell      : TMenuItem;
        /// <summary>Zsh z UAC w menu przycisku nowej karty.</summary>
        miPopupAdminZsh        : TMenuItem;
        /// <summary>Bash z UAC w menu przycisku nowej karty.</summary>
        miPopupAdminBash       : TMenuItem;
        /// <summary>CMD z UAC w menu przycisku nowej karty.</summary>
        miPopupAdminCmd        : TMenuItem;
        /// <summary>PowerShell z UAC w menu przycisku nowej karty.</summary>
        miPopupAdminPowerShell : TMenuItem;
        /// <summary>Pozycja tworząca kartę Zsh przez wrapper Git SDK.</summary>
        miNewZsh               : TMenuItem;
        /// <summary>Pozycja tworząca kartę Bash z Git SDK.</summary>
        miNewBash              : TMenuItem;
        /// <summary>Pozycja tworząca kartę interpretera CMD.</summary>
        miNewCmd               : TMenuItem;
        /// <summary>Pozycja tworząca kartę PowerShell.</summary>
        miNewPowerShell        : TMenuItem;
        /// <summary>Menu wyboru powłoki wyświetlane przez przycisk nowej karty.</summary>
        shellMenu              : TPopupMenu;
        /// <summary>Pozycja Zsh w menu przycisku nowej karty.</summary>
        miPopupZsh             : TMenuItem;
        /// <summary>Pozycja Bash w menu przycisku nowej karty.</summary>
        miPopupBash            : TMenuItem;
        /// <summary>Pozycja CMD w menu przycisku nowej karty.</summary>
        miPopupCmd             : TMenuItem;
        /// <summary>Pozycja PowerShell w menu przycisku nowej karty.</summary>
        miPopupPowerShell      : TMenuItem;
        /// <summary>Rysuje kartę terminala z jej nazwą, kolorami i stanem aktywności.</summary>
        /// <param name="Control">Kontrolka będąca źródłem wartości, obszarem przewijania albo powierzchnią rysowania.</param>
        /// <param name="TabIndex">Indeks karty liczony od zera.</param>
        /// <param name="Rect">Prostokąt rysowania w pikselach układu kontrolki.</param>
        /// <param name="Active">True oznacza aktywną kartę podczas rysowania.</param>
        Procedure DrawTerminalTab    (Control : TCustomTabControl; TabIndex : Integer; Const Rect : TRect; Active : Boolean);
        /// <summary>Przekazuje fokus z paska kart do aktywnego terminala.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure TabBarEnter        (Sender : TObject);
        /// <summary>Rozpoczyna kliknięcie karty, jej zamknięcia lub przeciąganie.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        /// <param name="Button">Naciśnięty przycisk albo kod raportu myszy zgodny z typem parametru.</param>
        /// <param name="Shift">Zestaw aktywnych modyfikatorów i przycisków myszy dla tego zdarzenia.</param>
        /// <param name="x">Pozioma współrzędna w pikselach układu kontrolki.</param>
        /// <param name="y">Pionowa współrzędna w pikselach układu kontrolki.</param>
        Procedure TabMouseDown       (Sender : TObject; Button : TMouseButton; Shift : TShiftState; x, y : Integer);
        /// <summary>Aktualizuje przeciąganie karty i wskazanie przycisku zamknięcia.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        /// <param name="Shift">Zestaw aktywnych modyfikatorów i przycisków myszy dla tego zdarzenia.</param>
        /// <param name="x">Pozioma współrzędna w pikselach układu kontrolki.</param>
        /// <param name="y">Pionowa współrzędna w pikselach układu kontrolki.</param>
        Procedure TabMouseMove       (Sender : TObject; Shift : TShiftState; x, y : Integer);
        /// <summary>Kończy operację myszy na pasku kart i wykonuje zaakceptowaną akcję.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        /// <param name="Button">Naciśnięty przycisk albo kod raportu myszy zgodny z typem parametru.</param>
        /// <param name="Shift">Zestaw aktywnych modyfikatorów i przycisków myszy dla tego zdarzenia.</param>
        /// <param name="x">Pozioma współrzędna w pikselach układu kontrolki.</param>
        /// <param name="y">Pionowa współrzędna w pikselach układu kontrolki.</param>
        Procedure TabMouseUp         (Sender : TObject; Button : TMouseButton; Shift : TShiftState; x, y : Integer);
        /// <summary>Przywraca domyślne kolory aktywnej karty.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure ResetTabColorsClick(Sender : TObject);
        /// <summary>Otwiera rozpoznany plik w skonfigurowanym edytorze.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure QuickOpenClick     (Sender : TObject);
        /// <summary>Kończy bieżące powiadomienie i uruchamia następne z kolejki.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure NotificationExpired(Sender : TObject);
        /// <summary>Uruchamia polecenie dynamicznej pozycji menu użytkownika.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure CustomCommandClick (Sender : TObject);
        /// <summary>Zapisuje karty i drzewo podziałów do pliku sesji.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure SaveTabsClick      (Sender : TObject);
        /// <summary>Odtwarza karty i podziały z pliku sesji.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure RestoreTabsClick   (Sender : TObject);
        /// <summary>Zapisuje zmienioną sesję po opóźnieniu automatycznego zapisu.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure SessionSaveTick    (Sender : TObject);
        /// <summary>Otwiera odnośnik lub wyszukuje zaznaczenie w Internecie.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure LinkActionClick    (Sender : TObject);
        /// <summary>Aktualizuje animację na podstawie czasu od poprzedniego kroku.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure AnimationTick      (Sender : TObject);
        /// <summary>Otwiera kartę z powłoką wybranej pozycji menu.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure ShellTabClick      (Sender : TObject);
        /// <summary>Tworzy kartę wskazanej powłoki przez UAC, bez zmiany uprawnień okna.</summary>
        /// <param name="Sender">Pozycja menu z tagiem 0 Zsh, 1 Bash, 2 CMD albo 3 PowerShell.</param>
        Procedure AdminShellTabClick (Sender : TObject);
        /// <summary>Otwiera kartę z domyślną powłoką z preferencji.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure AddTabClick        (Sender : TObject);
        /// <summary>Pokazuje listę kart przy przycisku paska.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure TabListClick       (Sender : TObject);
        /// <summary>Buduje listę kart z aktualnych danych i stałych identyfikatorów.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure TabListPopup       (Sender : TObject);
        /// <summary>Aktywuje kartę wskazaną identyfikatorem pozycji listy.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure SelectListedTab    (Sender : TObject);
        /// <summary>Przekazuje akcję menu do wspólnego mechanizmu poleceń terminala.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure TerminalActionClick(Sender : TObject);
        /// <summary>Aktualizuje akcje menu względem terminala i zaznaczenia.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure TerminalMenuPopup  (Sender : TObject);
        /// <summary>Aktualizuje menu karty wskazanej myszą i dostępność resetu kolorów.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure TabMenuPopup       (Sender : TObject);
        /// <summary>Inicjalizuje stan formularza i zdarzenia niewystawiane przez DFM.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure FormCreate         (Sender : TObject);
        /// <summary>Aktualizuje stan widocznego formularza i kontrolek.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure FormShow           (Sender : TObject);
        /// <summary>Otwiera preferencje ze współdzielonymi ustawieniami.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure PreferencesClick   (Sender : TObject);
        /// <summary>Pokazuje wersję, autorów i licencję programu.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure AboutClick         (Sender : TObject);
        /// <summary>Rozpoczyna zamykanie z uwzględnieniem potwierdzenia i zapisu sesji.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure QuitClick          (Sender : TObject);
        /// <summary>Wykonuje polecenie przypisane do pozycji menu.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure CommandClick       (Sender : TObject);
        /// <summary>Przełącza widoczność po dwukliku ikony zasobnika.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure TrayDblClick       (Sender : TObject);
        /// <summary>Uruchamia ocenę ukrywania po utracie aktywności.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure FormDeactivate     (Sender : TObject);
        /// <summary>Aktualizuje fokus i aktywną sesję po aktywacji okna.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure FormActivate       (Sender : TObject);
        /// <summary>Ocenia docelowe okno fokusu po opóźnieniu i respektuje własne dialogi.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure FocusLostTick      (Sender : TObject);
        /// <summary>Stosuje politykę ukrycia lub zakończenia zamiast domyślnego zamknięcia.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        /// <param name="Action">Polityka zamknięcia przekazana przez referencję; obsługa ustawia caNone podczas ukrywania okna.</param>
        Procedure FormClose          (Sender : TObject; Var Action : TCloseAction);
        /// <summary>Zwalnia obiekty formularza i kończy powiązania zdarzeń.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure FormDestroy        (Sender : TObject);
        /// <summary>Odbiera ConPTY i IPC oraz aktualizuje widoki i stan sesji.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure PollTerminal       (Sender : TObject);
        /// <summary>Aktywuje sesję wybranej karty.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure TabChanged         (Sender : TObject);
        /// <summary>Otwiera zmianę nazwy karty po dwukliku etykiety.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure TabDoubleClick     (Sender : TObject);
      Private
        /// <summary>Ostatni stan aktywności wykorzystany do odświeżenia paska kart.</summary>
        fLastTabActivity : String;
        /// <summary>Kolejka identyfikatorów kart oczekujących na bezpieczne zamknięcie.</summary>
        fPendingTabClose : TQueue<String>;
        /// <summary>Indeks karty aktualnie wskazywanej przez wskaźnik.</summary>
        fHoverTab        : Integer;
        /// <summary>Żądanie ponownego zaprezentowania kompozycji okna.</summary>
        fLayeredDirty    : Boolean;
        /// <summary>Ochrona przed rekurencyjnym składaniem obrazu okna.</summary>
        fComposing       : Boolean;
        /// <summary>Bitmapa nieprzezroczystych kontrolek i paska kart.</summary>
        fChromeSurface   : TBitmap;
        /// <summary>Własna bitmapa końcowego obrazu okna.</summary>
        fWindowSurface   : TBitmap;
        /// <summary>Bitmapa złożonych paneli terminala.</summary>
        fTerminalSurface : TBitmap;
        /// <summary>Zleca kompozycję okna po zmianie obrazu terminala.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure VisualChanged   (Sender : TObject);
        /// <summary>Rysuje kartę na wskazanym płótnie, również podczas kompozycji z alfą.</summary>
        /// <param name="Canvas">Pożyczone płótno VCL; operacja rysuje bez przejmowania jego własności.</param>
        /// <param name="Index">Indeks elementu liczony od zera; musi wskazywać istniejącą pozycję kolekcji.</param>
        /// <param name="Bounds">Granice obszaru rysowania w pikselach.</param>
        /// <param name="Active">True oznacza aktywną kartę podczas rysowania.</param>
        Procedure PaintTerminalTab(Canvas : TCanvas; Index : Integer; Const Bounds : TRect; Active : Boolean);
        /// <summary>Składa kontrolki i terminal z alfą oraz prezentuje obraz przez UpdateLayeredWindow.</summary>
        Procedure PresentLayeredWindow;
        /// <summary>Obsługuje odroczone zamknięcie karty wskazanej przyciskiem.</summary>
        /// <param name="Message">Komunikat Windows przekazywany przez referencję; obsługa może ustawić jego wynik.</param>
        Procedure WMCloseTabButton(Var Message : TMessage); Message WM_APP + 44;
      Private
        /// <summary>Cel pliku zapamiętany przy otwieraniu menu Quick Open.</summary>
        fPopupQuickOpen     : TQuickOpenTarget;
        /// <summary>Identyfikator sesji, z której pochodzi cel menu Quick Open.</summary>
        fPopupQuickSession  : String;
        /// <summary>Odnośnik zapamiętany przy otwieraniu menu terminala.</summary>
        fPopupLink          : String;
        /// <summary>Własna kolejka oczekujących komunikatów użytkownika.</summary>
        fNotificationQueue  : TQueue<String>;
        /// <summary>HWND odbierający zdarzenia powiadomień zasobnika.</summary>
        fNotificationWindow : HWND;
        /// <summary>Informacja o utworzeniu natywnej ikony powiadomień.</summary>
        fNotificationAdded  : Boolean;
        /// <summary>Pożyczony odbiorca tytułu i treści powiadomienia.</summary>
        fOnNotification     : TGuakeNotificationEvent;
        /// <summary>Ostatni stan autostartu zastosowany do rejestru.</summary>
        fAutoStartState     : Boolean;
        /// <summary>Pożyczona usługa pojedynczej instancji i poleceń IPC.</summary>
        fInstance           : TGuakeInstance;
        /// <summary>Własny kontroler kart, podziałów i procesów terminalowych.</summary>
        fController         : TTerminalController;
        /// <summary>Mapowanie pożyczonych sesji na należące do kontrolek ramki terminali.</summary>
        fViews              : TDictionary<TTerminalSession, TfraTerminal>;
        /// <summary>Pożyczona kontrolka korzenia dynamicznego drzewa terminali.</summary>
        fRootView           : TControl;
        /// <summary>Okno wyszukiwania należące do formularza głównego.</summary>
        fSearch             : TfrmSearch;
        /// <summary>Blokada rekurencyjnych zdarzeń przebudowy kart.</summary>
        fUpdatingTabs       : Boolean;
        /// <summary>Ochrona przed rekurencyjnym odpytywaniem sesji i IPC.</summary>
        fPolling            : Boolean;
        /// <summary>Opisy konfliktów i błędów rejestracji globalnych skrótów.</summary>
        fHotkeyErrors       : String;
        /// <summary>Rozpoznaje plik pod Ctrl+klik i uruchamia Quick Open.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        /// <param name="x">Pozioma współrzędna w pikselach układu kontrolki.</param>
        /// <param name="y">Pionowa współrzędna w pikselach układu kontrolki.</param>
        /// <param name="Handled">Flaga przejęcia zdarzenia; ustawienie True zatrzymuje dalszą obsługę.</param>
        Procedure TerminalCtrlClick    (Sender : TObject; x, y : Integer; Var Handled : Boolean);
        /// <summary>Szuka istniejącego pliku i współrzędnych diagnostyki w terminalu.</summary>
        /// <param name="Frame">Pożyczony widok terminala, z którego odczytywane są ścieżka i pozycja kursora.</param>
        /// <param name="x">Pozioma współrzędna w pikselach układu kontrolki.</param>
        /// <param name="y">Pionowa współrzędna w pikselach układu kontrolki.</param>
        /// <param name="Target">Rozpoznany cel Quick Open; zawiera istniejącą ścieżkę i współrzędne źródła.</param>
        /// <returns>True po rozpoznaniu celu w parametrze Target.</returns>
        Function  QuickOpenTarget      (Frame : TfraTerminal; x, y : Integer; Out Target : TQuickOpenTarget) : Boolean;
        /// <summary>Uruchamia edytor dla wcześniej rozpoznanego pliku.</summary>
        /// <param name="Frame">Pożyczony widok terminala dostarczający katalog roboczy dla polecenia edytora.</param>
        /// <param name="Target">Rozpoznany cel Quick Open; zawiera istniejącą ścieżkę i współrzędne źródła.</param>
        Procedure OpenQuickTarget      (Frame : TfraTerminal; Const Target : TQuickOpenTarget);
        /// <summary>Uruchamia polecenie zdarzenia w kontekście aktywnej sesji.</summary>
        /// <param name="Value">Polecenie hooka; pusty ciąg nie uruchamia procesu.</param>
        Procedure ExecuteConfiguredHook(Const Value : String);
        /// <summary>Kolejkuje komunikat zasobnika i zdarzenia powiadomienia.</summary>
        /// <param name="Text">Tekst Unicode przetwarzany przez operację; pusty ciąg nie zawiera znaków do przetworzenia.</param>
        Procedure ShowNotification     (Const Text : String);
        /// <summary>Wyświetla następny komunikat, gdy poprzedni jest zakończony.</summary>
        Procedure ShowNextNotification;
        /// <summary>Usuwa tymczasową ikonę powiadomienia.</summary>
        Procedure DeleteNotificationIcon;
        /// <summary>Obsługuje zakończenie lub zamknięcie powiadomienia Windows.</summary>
        /// <param name="Message">Komunikat Windows przekazywany przez referencję; obsługa może ustawić jego wynik.</param>
        Procedure WMNotification       (Var Message : TMessage); Message WM_APP + 43;
        /// <summary>Buduje komunikat uruchomienia z bieżącym skrótem bez znaczników GTK.</summary>
        /// <returns>Tekst powiadomienia o uruchomieniu.</returns>
        Function  StartupMessage                                                                             : String;
        /// <summary>Wczytuje JSON poleceń i buduje zależne od danych menu.</summary>
        Procedure LoadCustomCommands;
        /// <summary>Odłącza widoki przed zniszczeniem sesji, procesów i buforów.</summary>
        Procedure ClearTerminalViews;
        /// <summary>Przebudowuje karty i widoki po zmianie struktury sesji.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure ControllerChanged    (Sender : TObject);
        /// <summary>Buduje dynamiczne widoki terminali i podziałów z drzewa kontrolera.</summary>
        Procedure RenderTerminalTree;
        /// <summary>Odświeża etykiety kart i tytuł okna według sesji.</summary>
        Procedure UpdateTerminalTitles;
        /// <summary>Wybiera sesję aktywowanego panelu.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure TerminalActivated    (Sender : TObject);
        /// <summary>Dopasowuje skrót i odracza akcję do zakończenia KeyDown.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        /// <param name="Key">Kod klawisza lub znak; zero oznacza przejęcie zdarzenia przez obsługę.</param>
        /// <param name="Shift">Zestaw aktywnych modyfikatorów i przycisków myszy dla tego zdarzenia.</param>
        /// <param name="Handled">Flaga przejęcia zdarzenia; ustawienie True zatrzymuje dalszą obsługę.</param>
        Procedure TerminalShortcut     (Sender : TObject; Key : Word; Shift : TShiftState; Var Handled : Boolean);
        /// <summary>Rejestruje skróty i zbiera konflikty bez zatrzymywania terminala.</summary>
        Procedure RegisterGlobalHotkeys;
        /// <summary>Obsługuje globalny skrót przełączenia lub aktywacji.</summary>
        /// <param name="Message">Komunikat Windows przekazywany przez referencję; obsługa może ustawić jego wynik.</param>
        Procedure WMHotKey             (Var Message : TMessage); Message WM_HOTKEY;
        /// <summary>Wykonuje lokalny skrót przekazany komunikatem po KeyDown.</summary>
        /// <param name="Message">Komunikat Windows przekazywany przez referencję; obsługa może ustawić jego wynik.</param>
        Procedure WMTerminalAction     (Var Message : TMessage); Message WM_APP + 42;
        /// <summary>Otwiera obsługiwany adres w aplikacji systemowej.</summary>
        /// <param name="Value">Adres do normalizacji i otwarcia; nieobsługiwany schemat jest odrzucany.</param>
        Procedure OpenExternalLink     (Const Value : String);
        /// <summary>Zaznacza zakres dopasowany przez wyszukiwanie.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure SearchMatched        (Sender : TObject);
        /// <summary>Kończy aplikację według polityki potwierdzenia i zapisu.</summary>
        /// <param name="AskConfirmation">True uwzględnia wymagane potwierdzenie zamknięcia.</param>
        Procedure ExitApplication      (AskConfirmation : Boolean);
        /// <summary>Sprawdza zgodę na zamknięcie programu lub karty.</summary>
        /// <param name="Quitting">True sprawdza zamknięcie aplikacji; False aktywnej karty.</param>
        /// <returns>True po akceptacji albo bez wymaganego pytania; False po odmowie.</returns>
        Function  ConfirmClose         (Quitting : Boolean)                                                  : Boolean;
      Private
        /// <summary>Pożyczony obiekt preferencji współdzielony z aplikacją.</summary>
        fSettings            : TGuakeSettings;
        /// <summary>Pożyczona usługa tłumaczeń interfejsu.</summary>
        fLocalizer           : TGuakeLocalization;
        /// <summary>Pożyczony logger oryginalnych wyjątków.</summary>
        fLog                 : TGuakeLog;
        /// <summary>Pożyczony odbiorca poleceń głównego okna.</summary>
        fOnCommand           : TGuakeCommandEvent;
        /// <summary>Stan pełnoekranowego trybu okna.</summary>
        fFullScreen          : Boolean;
        /// <summary>Informacja o trwającej animacji rozwijania lub panelu szczegółów.</summary>
        fAnimating           : Boolean;
        /// <summary>Docelowa widoczność okna po zakończeniu animacji.</summary>
        fAnimationTarget     : Boolean;
        /// <summary>Postęp animacji okna od 0 do 1.</summary>
        fAnimationProgress   : Double;
        /// <summary>Znacznik ostatniego kroku animacji w milisekundach.</summary>
        fAnimationTick       : UInt64;
        /// <summary>Docelowa geometria rozwiniętego okna w pikselach ekranu.</summary>
        fAnimationBounds     : TRect;
        /// <summary>Ochrona istniejącego pliku sesji po nieudanym odtworzeniu.</summary>
        fSessionSaveBlocked  : Boolean;
        /// <summary>Ostatni poprawnie zapisany opis sesji JSON.</summary>
        fLastSavedState      : String;
        /// <summary>Chroni widoczny terminal przed ukryciem podczas systemowego UAC i łączenia pośrednika.</summary>
        fRequestingElevation : Boolean;
        /// <summary>Własny nadzorca pobierania aktualizacji i odroczonej instalacji.</summary>
        fUpdater             : TGuakeUpdater;
        /// <summary>Geometria okna sprzed wejścia w pełny ekran.</summary>
        fSavedBounds         : TRect;
        /// <summary>Przywraca fokus aktywnemu panelowi widocznego terminala.</summary>
        Procedure FocusTerminal;
        /// <summary>Odtwarza fokus po zakończeniu dialogu lub menu.</summary>
        Procedure RestoreTerminalFocus;
        /// <summary>Sprawdza aktywność głównego okna terminala.</summary>
        /// <returns>True, gdy główne okno terminala jest pierwszoplanowe.</returns>
        Function  HasTerminalFocus     : Boolean;
        /// <summary>Sprawdza przynależność okna pierwszoplanowego do procesu.</summary>
        /// <returns>True także dla własnych dialogów Guake.</returns>
        Function  OwnsForegroundWindow : Boolean;
        /// <summary>Dobiera kompozycję tła, zachowując nieprzezroczysty tekst i kontrolki.</summary>
        Procedure ApplyOpacity;
        /// <summary>Wyznacza ścieżkę zapisu sesji użytkownika.</summary>
        /// <returns>Pełna ścieżka pliku sesji.</returns>
        Function  SessionFileName      : String;
        /// <summary>Wyznacza lekki znacznik układu i rewizji tekstu do automatycznego zapisu sesji.</summary>
        /// <returns>Opis układu i rewizji buforów, bez serializacji pełnej historii; pusty ciąg bez kontrolera.</returns>
        Function  SessionSaveState     : String;
        /// <summary>Stosuje preferencje do okna, widoków i integracji systemowych.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure SettingsChanged(Sender : TObject);
        /// <summary>Podłącza odbiorcę poleceń okna.</summary>
        /// <param name="Value">Nowy odbiorca poleceń; nil odłącza dotychczasowy callback.</param>
        Procedure SetOnCommand   (Const Value : TGuakeCommandEvent);
      Protected
        /// <summary>Uzupełnia parametry tworzenia natywnego okna.</summary>
        /// <param name="Params">Parametry tworzenia HWND przekazywane przez referencję do uzupełnienia.</param>
        Procedure CreateParams(Var Params : TCreateParams); Override;
        /// <summary>Tworzy HWND i odtwarza ustawienia wymagające uchwytu.</summary>
        /// <permission cref="System.Classes.MainThreadID">Wywoływać w głównym wątku VCL.</permission>
        Procedure CreateWnd; Override;
        /// <summary>Obsługuje komunikaty Windows wymagane przez widok i integrację terminala.</summary>
        /// <param name="Message">Komunikat Windows przekazywany przez referencję; obsługa może ustawić jego wynik.</param>
        Procedure WndProc     (Var Message : TMessage); Override;
      Public
        /// <summary>Wykonuje zaakceptowane IPC w wątku VCL bez traktowania JSON jako kodu.</summary>
        /// <param name="Command">Zaakceptowany tekst żądania JSON odczytany z kolejki IPC.</param>
        Procedure ExecuteIPCCommand(Const Command : String);
        /// <summary>Pożyczona usługa pojedynczej instancji i poleceń IPC.</summary>
        /// <value>Pożyczona instancja transportu IPC; nil odłącza obsługę poleceń między procesami.</value>
        Property Instance : TGuakeInstance Read fInstance Write fInstance;
        /// <summary>Tworzy kontroler i uruchamia nową lub zapisaną sesję.</summary>
        Procedure StartTerminal;
        /// <summary>Odłącza widoki i zamyka procesy należące do kontrolera.</summary>
        Procedure StopTerminal;
        /// <summary>Wykonuje działanie identyfikowane kluczem skrótu.</summary>
        /// <param name="Action">Identyfikator klucza skrótu wskazujący akcję do wykonania.</param>
        Procedure ExecuteTerminalAction(Action : TGuakeSetting);
        /// <summary>Wyszukuje widok aktywnego liścia.</summary>
        /// <returns>Widok aktywnej sesji albo nil bez aktywnego panelu.</returns>
        Function  ActiveTerminalFrame : TfraTerminal;
        /// <summary>Własny kontroler kart, podziałów i procesów terminalowych.</summary>
        /// <value>Pożyczony kontroler należący do formularza; nil przed uruchomieniem terminala.</value>
        Property Controller   : TTerminalController Read fController;
        /// <summary>Opisy konfliktów i błędów rejestracji globalnych skrótów.</summary>
        /// <value>Lista konfliktów rejestracji skrótów; pusty ciąg oznacza brak błędów.</value>
        Property HotkeyErrors : String Read fHotkeyErrors;
        /// <summary>Podłącza współdzielone ustawienia i usługi bez przejmowania własności.</summary>
        /// <param name="Settings">Pożyczone ustawienia używane przez obiekt; muszą żyć co najmniej tak długo jak jego powiązanie.</param>
        /// <param name="Localizer">Pożyczony katalog tłumaczeń; nil pozostawia teksty źródłowe.</param>
        /// <param name="Log">Pożyczony logger; nil wyłącza przekazywanie wyjątków do tej usługi.</param>
        /// <permission cref="System.Classes.MainThreadID">Wywoływać w głównym wątku VCL.</permission>
        Procedure Bind              (Settings : TGuakeSettings; Localizer : TGuakeLocalization = Nil; Log : TGuakeLog = Nil);
        /// <summary>Stosuje preferencje do geometrii, wyglądu i zachowania widoku.</summary>
        /// <permission cref="System.Classes.MainThreadID">Wywoływać w głównym wątku VCL.</permission>
        Procedure ApplySettings;
        /// <summary>Rysuje bieżące okno do przekazanej bitmapy.</summary>
        /// <param name="Destination">Pożyczona bitmapa docelowa; operacja aktualizuje jej zawartość.</param>
        /// <permission cref="System.Classes.MainThreadID">Wywoływać w głównym wątku VCL.</permission>
        Procedure RenderWindow      (Destination : TBitmap);
        /// <summary>Wyznacza granice przycisku zamknięcia w układzie paska kart.</summary>
        /// <param name="Index">Indeks elementu liczony od zera; musi wskazywać istniejącą pozycję kolekcji.</param>
        /// <returns>Prostokąt przycisku wskazanej karty.</returns>
        Function  TabCloseRect      (Index : Integer) : TRect;
        /// <summary>Pokazuje lub ukrywa terminal z uwzględnieniem animacji i monitora.</summary>
        /// <param name="Value">True pokazuje terminal; False rozpoczyna jego ukrywanie.</param>
        /// <permission cref="System.Classes.MainThreadID">Wywoływać w głównym wątku VCL.</permission>
        Procedure SetTerminalVisible(Value : Boolean);
        /// <summary>Przełącza widoczność albo przywraca fokus według preferencji refocus.</summary>
        Procedure ToggleVisibility;
        /// <summary>Przełącza pełny ekran i zachowuje geometrię powrotu.</summary>
        /// <param name="Value">True przełącza na pełny ekran; False przywraca zapisany rozmiar okna.</param>
        Procedure SetFullScreen     (Value : Boolean);
        /// <summary>Pożyczony odbiorca tytułu i treści powiadomienia.</summary>
        /// <value>Opcjonalny odbiorca powiadomień; nil pozostawia obsługę systemowemu zasobnikowi.</value>
        Property OnNotification : TGuakeNotificationEvent Read fOnNotification Write fOnNotification;
        /// <summary>Pożyczony odbiorca poleceń głównego okna.</summary>
        /// <value>Opcjonalny odbiorca poleceń okna; nil wyłącza przekazywanie callbacków.</value>
        Property OnCommand      : TGuakeCommandEvent Read fOnCommand Write SetOnCommand;
    End;

Implementation

  Uses
    Guake.Composition, Guake.Colors, Vcl.Themes, Winapi.CommCtrl, Guake.Shells, Guake.WindowsIntegration, Guake.ProjectConfig, Guake.Links, Winapi.ShellAPI, System.NetEncoding, System.IOUtils, System.JSON, frmPreferencesU, frmAboutU, frmRenameU, frmConfirmU, dmDialogsU, fraSplitU, Guake.Keybindings, System.Math, Guake.Resources;

  Type
    TTabControlAccess = Class(TTabControl)
    End;

/// <summary>Dynamiczna pozycja listy kart przechowująca stały identyfikator karty niezależnie od etykiety.</summary>

    TTabListItem = Class(TMenuItem)
      Public
        TabId : String;
    End;

/// <summary>Dynamiczna pozycja menu utworzona na podstawie polecenia użytkownika.</summary>

    TCustomCommandItem = Class(TMenuItem)
      Public
        CommandText : String;
    End;

{$R *.dfm}

/// <summary>Inicjalizuje stan formularza i zdarzenia niewystawiane przez DFM.</summary>
/// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>

  Procedure TfrmMain.FormCreate(Sender : TObject);
    Begin
      fPendingTabClose                     := TQueue<String>.Create;
      fHoverTab                            := -1;
      TTabControlAccess(tabBar).OnDblClick := TabDoubleClick;
    End;

  Procedure TfrmMain.FormShow(Sender : TObject);
    Begin
      LoadGuakeTrayIcon(trayIcon.Icon);
      If (fController <> Nil) And (fController.Count = 0) Then
        fController.NewTab;
      ApplySettings;
      PresentLayeredWindow;
      RestoreTerminalFocus;
      If fSettings <> Nil Then
        ExecuteConfiguredHook(fSettings.Hooks.Show);
    End;

  Procedure TfrmMain.Bind(Settings : TGuakeSettings; Localizer : TGuakeLocalization; Log : TGuakeLog);
    Begin
      If Settings = Nil Then
        Raise EArgumentNilException.Create('Settings');
      fSettings       := Settings;
      fAutoStartState := Settings.General.StartAtLogin;
      fLocalizer      := Localizer;
      fLog            := Log;
      If Localizer <> Nil Then
        Begin
          miPreferences.Caption         := Localizer.Text('Preferences');
          miCopy.Caption                := Localizer.Text('Copy');
          miPaste.Caption               := Localizer.Text('Paste');
          miFullscreen.Caption          := Localizer.Text('Toggle Fullscreen');
          miSplitHorizontal.Caption     := Localizer.Text('Split ―');
          miSplitVertical.Caption       := Localizer.Text('Split |');
          miCloseTerminal.Caption       := Localizer.Text('Close terminal');
          miSaveTerminal.Caption        := Localizer.Text('Save content...');
          miResetTerminal.Caption       := Localizer.Text('Reset terminal');
          miOpenLink.Caption            := Localizer.Text('Open link...');
          miSearchWeb.Caption           := Localizer.Text('Search on Web');
          miQuickOpen.Caption           := Localizer.Text('Quick Open...');
          miTerminalPreferences.Caption := Localizer.Text('Preferences');
          miTerminalAbout.Caption       := Localizer.Text('About');
          miTerminalQuit.Caption        := Localizer.Text('Quit');
          miNewTab.Caption              := Localizer.Text('New tab');
          miNewShellTab.Caption         := Localizer.Text('New tab with shell');
          miNewAdminShellTab.Caption    := Localizer.Text('New tab as administrator');
          miPopupAdminShell.Caption     := Localizer.Text('New tab as administrator');
          miTrayNewTab.Caption          := Localizer.Text('New tab');
          miRenameTab.Caption           := Localizer.Text('Rename');
          miRestoreTabColors.Caption    := Localizer.Text('Reset custom colors');
          miCloseTab.Caption            := Localizer.Text('Close');
          miSaveTabs.Caption            := Localizer.Text('Save Tabs');
          miRestoreTabs.Caption         := Localizer.Text('Restore Tabs');

          miTrayToggle.Caption     := Localizer.Text('Show');
          miCustomCommands.Caption := Localizer.Text('Custom commands');
          miAbout.Caption          := Localizer.Text('About');
          miQuit.Caption           := Localizer.Text('Quit');
        End;
      ApplySettings;
    End;

  Procedure TfrmMain.ApplySettings;
    Var
      Monitor : TMonitor;
      r       : TRect;
      w       : Integer;
      h       : Integer;
      x       : Integer;
      y       : Integer;
      i       : Integer;
    Begin
      If fSettings = Nil Then
        Exit;
      Monitor := Screen.PrimaryMonitor;
      If Visible Then
        Monitor := Screen.MonitorFromWindow(Handle)
      Else If fSettings.General.MouseDisplay Then
        Monitor := Screen.MonitorFromPoint(Mouse.CursorPos)
      Else
        Begin
          i := fSettings.General.DisplayN;
          If (i >= 0) And (i < Screen.MonitorCount) Then
            Monitor := Screen.Monitors[i];
        End;
      r := Monitor.WorkareaRect;
      w := MulDiv(r.Right - r.Left, fSettings.General.WindowWidth, 100);
      h := MulDiv(r.Bottom - r.Top, fSettings.General.WindowHeight, 100);
      x := r.Left + (r.Right - r.Left - w) Div 2;
      If fSettings.General.WindowHalignment = 1 Then
        x := r.Left + fSettings.General.WindowHorizontalDisplacement
      Else If fSettings.General.WindowHalignment = 2 Then
        x := r.Right - w - fSettings.General.WindowHorizontalDisplacement;
      If fSettings.General.WindowValignment = 1 Then
        y := r.Bottom - h - fSettings.General.WindowVerticalDisplacement
      Else
        y := r.Top + fSettings.General.WindowVerticalDisplacement;
      If Not fFullScreen And Not fAnimating Then
        SetBounds(x, y, w, h);
      If fSettings.General.WindowOntop Then
        FormStyle := fsStayOnTop
      Else
        FormStyle := fsNormal;
      If fSettings.General.TabOntop Then
        tabHost.Align := alTop
      Else
        tabHost.Align := alBottom;
      tabHost.Visible := fSettings.General.WindowTabbar And Not(fFullScreen And fSettings.General.FullscreenHideTabbar)
      And Not(fSettings.General.HideTabsIfOneTab And (tabBar.Tabs.Count <= 1));
      If fSettings.General.TabCloseButtons Then
        SendMessage(tabBar.Handle, TCM_SETPADDING, 0, MakeLParam(MulDiv(18, PixelsPerInch, 96), 3))
      Else
        SendMessage(tabBar.Handle, TCM_SETPADDING, 0, MakeLParam(MulDiv(6, PixelsPerInch, 96), 3));
      tabBar.Invalidate;
      ApplyOpacity;
      trayIcon.Visible := (fController <> Nil) And fSettings.General.UseTrayicon;
    End;

/// <summary>Dobiera kompozycję tła, zachowując nieprzezroczysty tekst i kontrolki.</summary>

  Procedure TfrmMain.ApplyOpacity;
    Var
      Style : NativeInt;
    Begin
      If fSettings = Nil Then
        Exit;
      // VCL AlphaBlend uses constant alpha for the WHOLE window and conflicts with UpdateLayeredWindow.
      AlphaBlend := False;
      If HandleAllocated Then
        Begin
          Style := GetWindowLongPtr(Handle, GWL_EXSTYLE);
          If fSettings.Style.Background.Transparency < 100 Then
            Style := Style Or WS_EX_LAYERED
          Else
            Style := Style And Not WS_EX_LAYERED;
          SetWindowLongPtr(Handle, GWL_EXSTYLE, Style);
        End;
      fLayeredDirty := True;
      Invalidate;
    End;

  Procedure TfrmMain.VisualChanged(Sender : TObject);
    Begin
      fLayeredDirty := True;
    End;

  Procedure TfrmMain.WndProc(Var Message : TMessage);
    Var
      Frame : TfraTerminal;
    Begin
      If Not fComposing And (Application.ModalLevel = 0) And
      ((Message.Msg = WM_KEYDOWN) Or (Message.Msg = WM_CHAR) Or (Message.Msg = WM_SYSKEYDOWN) Or (Message.Msg = WM_SYSCHAR)) Then
        Begin
          Frame := ActiveTerminalFrame;
          If (Frame <> Nil) And Frame.CanFocus Then
            Begin
              RestoreTerminalFocus;
              Message.Result := Frame.Perform(Message.Msg, Message.WParam, Message.LParam);
              Exit;
            End;
        End;
      If Not fComposing And ((Message.Msg = WM_PAINT) Or (Message.Msg = WM_SIZE) Or
      (Message.Msg = WM_WINDOWPOSCHANGED) Or (Message.Msg = WM_SHOWWINDOW)) Then
        fLayeredDirty := True;
      Inherited;
      If Message.Msg = WM_ACTIVATEAPP Then
        If Message.WParam = 0 Then
          FormDeactivate(Self)
        Else
          FormActivate(Self);
    End;

  Procedure TfrmMain.RenderWindow(Destination : TBitmap);
    Var
      Frame        : TfraTerminal;
      Position     : TPoint;
      y            : Integer;
      Left         : Integer;
      Right        : Integer;
      Top          : Integer;
      Bottom       : Integer;
      SourceBase   : PByte;
      TargetBase   : PByte;
      SourceStride : NativeInt;
      TargetStride : NativeInt;
      Source       : PByte;
      Target       : PByte;
      Opacity      : Byte;

      Procedure PaintNative(Control : TWinControl);
        Var
          Origin : TPoint;
          Index  : Integer;
          Saved  : Integer;
        Begin
          Origin := ScreenToClient(Control.Parent.ClientToScreen(Point(Control.Left, Control.Top)));
          If fChromeSurface = Nil Then
            fChromeSurface           := TBitmap.Create;
          fChromeSurface.PixelFormat := pf32bit;
          fChromeSurface.SetSize(Control.Width, Control.Height);
          fChromeSurface.Canvas.Brush.Style := bsSolid;
          fChromeSurface.Canvas.Brush.Color := clBtnFace;
          fChromeSurface.Canvas.FillRect(Rect(0, 0, Control.Width, Control.Height));
          // Give native theme and owner-draw code a local DC, without the parent snapshot's viewport/clip state.
          Saved := SaveDC(fChromeSurface.Canvas.Handle);
          Try
            Control.Perform(WM_PRINTCLIENT, fChromeSurface.Canvas.Handle, PRF_CLIENT Or PRF_ERASEBKGND);
          Finally
            RestoreDC(fChromeSurface.Canvas.Handle, Saved);
            fChromeSurface.Canvas.Refresh;
          End;
          If (Control = tabBar) And tabBar.OwnerDraw Then
            For Index := 0 To tabBar.Tabs.Count - 1 Do
              PaintTerminalTab(fChromeSurface.Canvas, Index, tabBar.TabRect(Index), Index = tabBar.TabIndex);
          BitBlt(Destination.Canvas.Handle, Origin.x, Origin.y, Control.Width, Control.Height,
          fChromeSurface.Canvas.Handle, 0, 0, SRCCOPY);
        End;

    Begin
      If fComposing Or (ClientWidth <= 0) Or (ClientHeight <= 0) Then
        Exit;
      fComposing := True;
      Try
        Destination.PixelFormat := pf32bit;
        Destination.SetSize(ClientWidth, ClientHeight);
        // Keep the premultiplied flag: resetting to afIgnored unpremultiplies every old pixel only to overwrite it.
        Destination.AlphaFormat := afPremultiplied;
        If fViews <> Nil Then
          For Frame In fViews.Values Do
            Frame.CaptureBackgroundOnly := True;
        Destination.Canvas.Brush.Color  := Color;
        Destination.Canvas.FillRect(ClientRect);
        PaintTo(Destination.Canvas.Handle, 0, 0);
        // PaintTo uses WM_PAINT with a DC, which omits native common-control content.
        If tabHost.Visible Then
          Begin
            PaintNative(tabHost);
            PaintNative(tabBar);
          End;
        If fViews <> Nil Then
          For Frame In fViews.Values Do
            If Frame.Visible And Frame.scroll.Visible Then
              PaintNative(Frame.scroll);
        MakeBitmapOpaque(Destination);
        TargetBase   := Destination.ScanLine[0];
        TargetStride := 0;
        If Destination.Height > 1 Then
          TargetStride := NativeInt(Destination.ScanLine[1]) - NativeInt(TargetBase);
        If fTerminalSurface = Nil Then
          fTerminalSurface := TBitmap.Create;
        Opacity            := Max(1, MulDiv(fSettings.Style.Background.Transparency, 255, 100));
        If fViews <> Nil Then
          For Frame In fViews.Values Do
            If Frame.Visible And (Frame.surface.Width > 0) And (Frame.surface.Height > 0) Then
              Begin
                Position := ScreenToClient(Frame.surface.ClientToScreen(Point(0, 0)));
                Frame.RenderAlpha(fTerminalSurface, Opacity);
                SourceBase   := fTerminalSurface.ScanLine[0];
                SourceStride := 0;
                If fTerminalSurface.Height > 1 Then
                  SourceStride := NativeInt(fTerminalSurface.ScanLine[1]) - NativeInt(SourceBase);
                Left           := Max(0, Position.x);
                Right          := Min(Destination.Width, Position.x + fTerminalSurface.Width);
                Top            := Max(0, Position.y);
                Bottom         := Min(Destination.Height, Position.y + fTerminalSurface.Height);
                For y          := Top To Bottom - 1 Do
                  If Right > Left Then
                    Begin
                      Source := PByte(NativeInt(SourceBase) + (y - Position.y) * SourceStride);
                      Inc(Source, (Left - Position.x) * SizeOf(TRGBQuad));
                      Target := PByte(NativeInt(TargetBase) + y * TargetStride);
                      Inc(Target, Left * SizeOf(TRGBQuad));
                      Move(Source^, Target^, (Right - Left) * SizeOf(TRGBQuad));
                    End;
              End;
      Finally
        If fViews <> Nil Then
          For Frame In fViews.Values Do
            Frame.CaptureBackgroundOnly := False;
        fComposing                      := False;
      End;
    End;

/// <summary>Składa kontrolki i terminal z alfą oraz prezentuje obraz przez UpdateLayeredWindow.</summary>

  Procedure TfrmMain.PresentLayeredWindow;
    Var
      Position : TPoint;
      Origin   : TPoint;
      Size     : TSize;
      Blend    : TBlendFunction;
    Begin
      If Not Visible Or Not fLayeredDirty Or fComposing Or (fSettings = Nil) Or
      (fSettings.Style.Background.Transparency = 100) Then
        Exit;
      If fWindowSurface = Nil Then
        fWindowSurface := TBitmap.Create;
      RenderWindow(fWindowSurface);
      Position                  := Point(Left, Top);
      Origin                    := Point(0, 0);
      Size.cx                   := ClientWidth;
      Size.cy                   := ClientHeight;
      Blend.BlendOp             := AC_SRC_OVER;
      Blend.BlendFlags          := 0;
      Blend.SourceConstantAlpha := 255;
      Blend.AlphaFormat         := AC_SRC_ALPHA;
      Win32Check(UpdateLayeredWindow(Handle, 0, @Position, @Size, fWindowSurface.Canvas.Handle,
      @Origin, 0, @Blend, ULW_ALPHA));
      fLayeredDirty := False;
    End;

/// <summary>Uzupełnia parametry tworzenia natywnego okna.</summary>
/// <param name="Params">Parametry tworzenia HWND przekazywane przez referencję do uzupełnienia.</param>

  Procedure TfrmMain.CreateParams(Var Params : TCreateParams);
    Begin
      Inherited;
      Params.ExStyle   := (Params.ExStyle Or WS_EX_TOOLWINDOW) And Not WS_EX_APPWINDOW;
      Params.WndParent := Application.Handle;
    End;

  Procedure TfrmMain.CreateWnd;
    Begin
      Inherited;
      ConfigureTrayOnlyWindow(Handle);
      ConfigureTrayOnlyWindow(Application.Handle, True);
      ApplyOpacity;
    End;

  Procedure TfrmMain.SettingsChanged(Sender : TObject);
    Var
      Frame : TfraTerminal;
    Begin
      If fAutoStartState <> fSettings.General.StartAtLogin Then
        Begin
          ConfigureAutoStart(fSettings.General.StartAtLogin, ParamStr(0));
          fAutoStartState := fSettings.General.StartAtLogin;
        End;

      ApplySettings;
      If fViews <> Nil Then
        For Frame In fViews.Values Do
          Frame.ApplySettings;
      If fController <> Nil Then
        RegisterGlobalHotkeys;
      PresentLayeredWindow;
    End;

  Procedure TfrmMain.PreferencesClick(Sender : TObject);
    Var
      Dialog : TfrmPreferences;
    Begin
      If fSettings = Nil Then
        Exit;
      Dialog := TfrmPreferences.Create(Self);
      Try
        Dialog.Bind(fSettings, fLocalizer, fLog);
        Dialog.OnSettingsChanged := SettingsChanged;
        Dialog.ShowModal;
      Finally
        Dialog.Free;
      End;
      RestoreTerminalFocus;
    End;

  Procedure TfrmMain.AboutClick(Sender : TObject);
    Var
      Dialog : TfrmAbout;
    Begin
      Dialog := TfrmAbout.Create(Self);
      Try
        Dialog.Localize(fLocalizer);
        Dialog.ShowModal;
      Finally
        Dialog.Free;
      End;
      RestoreTerminalFocus;
    End;

  Procedure TfrmMain.QuitClick(Sender : TObject);
    Begin
      ExitApplication(True);
    End;

/// <summary>Kończy aplikację według polityki potwierdzenia i zapisu.</summary>
/// <param name="AskConfirmation">True uwzględnia wymagane potwierdzenie zamknięcia.</param>

  Procedure TfrmMain.ExitApplication(AskConfirmation : Boolean);
    Begin
      If AskConfirmation And Not ConfirmClose(True) Then
        Exit;
      trayIcon.Visible := False;
      StopTerminal;
      Application.Terminate;
    End;

  Procedure TfrmMain.CommandClick(Sender : TObject);
    Const
      Actions : Array[0..6] Of TGuakeSetting = (gskKeybindingsLocalNewTab, gskKeybindingsLocalCloseTab,
      gskKeybindingsLocalSplitTabHorizontal, gskKeybindingsLocalSplitTabVertical,
      gskKeybindingsLocalClipboardCopy, gskKeybindingsLocalClipboardPaste, gskKeybindingsLocalSearchTerminal);
    Begin
      If fController <> Nil Then
        ExecuteTerminalAction(Actions[TMenuItem(Sender).Tag])
      Else If Assigned(fOnCommand) Then
        fOnCommand(Self, TGuakeWindowCommand(TMenuItem(Sender).Tag));
    End;

  Procedure TfrmMain.SetOnCommand(Const Value : TGuakeCommandEvent);
    Begin
      fOnCommand                := Value;
      miNewTab.Enabled          := Assigned(Value);
      miCloseTab.Enabled        := Assigned(Value);
      miSplitHorizontal.Enabled := Assigned(Value);
      miSplitVertical.Enabled   := Assigned(Value);
      miCopy.Enabled            := Assigned(Value);
      miPaste.Enabled           := Assigned(Value);
      miSearch.Enabled          := Assigned(Value);
    End;

/// <summary>Otwiera kartę z powłoką wybranej pozycji menu.</summary>
/// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>

  Procedure TfrmMain.ShellTabClick(Sender : TObject);
    Begin
      ExecuteTerminalAction(TGuakeSetting(Ord(gskKeybindingsLocalNewTabZsh) + TMenuItem(Sender).Tag));
    End;

  Procedure TfrmMain.AdminShellTabClick(Sender : TObject);
    Const
      Shells : Array[0..3] Of String = ('zsh', 'bash', 'cmd', 'powershell');
    Var
      Index : Integer;
    Begin
      If fController = Nil Then
        Exit;
      Index := TMenuItem(Sender).Tag;
      If (Index < Low(Shells)) Or (Index > High(Shells)) Then
        Exit;
      fRequestingElevation := True;
      focusTimer.Enabled   := False;
      Try
        Try
          fController.NewTab('', Shells[Index], True);
          FocusTerminal;
        Except
          On E : EAbort Do
            RestoreTerminalFocus;
        End;
      Finally
        fRequestingElevation := False;
        focusTimer.Enabled   := False;
      End;
    End;

  Procedure TfrmMain.AddTabClick(Sender : TObject);
    Begin
      ExecuteTerminalAction(gskKeybindingsLocalNewTab);
    End;

  Procedure TfrmMain.TabListClick(Sender : TObject);
    Var
      Point : TPoint;
    Begin
      Point.x := 0;
      Point.y := btnTabList.Height;
      Point   := btnTabList.ClientToScreen(Point);
      tabListMenu.Popup(Point.x, Point.y);
    End;

/// <summary>Buduje listę kart z aktualnych danych i stałych identyfikatorów.</summary>
/// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>

  Procedure TfrmMain.TabListPopup(Sender : TObject);
    Var
      Index : Integer;
      Item  : TTabListItem;
    Begin
      tabListMenu.Items.Clear;
      If fController = Nil Then
        Exit;
      For Index := 0 To fController.Count - 1 Do
        Begin
          Item           := TTabListItem.Create(tabListMenu);
          Item.Caption   := StringReplace(fController.Tabs[Index].Title, '&', '&&', [rfReplaceAll]);
          Item.TabId     := fController.Tabs[Index].Id;
          Item.RadioItem := True;
          Item.Checked   := Index = fController.ActiveIndex;
          Item.OnClick   := SelectListedTab;
          tabListMenu.Items.Add(Item);
        End;
    End;

  Procedure TfrmMain.SelectListedTab(Sender : TObject);
    Var
      Index : Integer;
    Begin
      If fController = Nil Then
        Exit;
      For Index := 0 To fController.Count - 1 Do
        If fController.Tabs[Index].Id = TTabListItem(Sender).TabId Then
          Begin
            fController.SelectTab(Index);
            Exit;
          End;
    End;

/// <summary>Otwiera obsługiwany adres w aplikacji systemowej.</summary>
/// <param name="Value">Adres do normalizacji i otwarcia; nieobsługiwany schemat jest odrzucany.</param>

  Procedure TfrmMain.OpenExternalLink(Const Value : String);
    Var
      Link : String;
      Code : NativeInt;
    Begin
      Link := NormalizeTerminalLink(Value);
      If Link = '' Then
        Exit;
      Code := NativeInt(ShellExecute(Handle, 'open', PChar(Link), Nil, Nil, SW_SHOWNORMAL));
      If Code <= 32 Then
        Raise EOSError.CreateFmt('Cannot open link (%d): %s', [Code, Link]);
    End;

  Procedure TfrmMain.LinkActionClick(Sender : TObject);
    Begin
      If Sender = miSearchWeb Then
        ExecuteTerminalAction(gskKeybindingsLocalSearchOnWeb)
      Else
        OpenExternalLink(fPopupLink);
    End;

/// <summary>Buduje komunikat uruchomienia z bieżącym skrótem bez znaczników GTK.</summary>
/// <returns>Tekst powiadomienia o uruchomieniu.</returns>

  Function TfrmMain.StartupMessage : String;
    Var
      LabelText : String;
    Begin
      LabelText := fSettings.Keybindings.Global.ShowHide;
      If (LabelText = '') Or SameText(LabelText, 'disabled') Then
        Begin
          Result := 'Guake is now running. Assign an activation shortcut in Preferences.';
          If fLocalizer <> Nil Then
            Result := fLocalizer.Text(Result);
          Exit;
        End;
      LabelText := StringReplace(LabelText, '<Control>', 'Ctrl+', [rfReplaceAll, rfIgnoreCase]);
      LabelText := StringReplace(LabelText, '<Primary>', 'Ctrl+', [rfReplaceAll, rfIgnoreCase]);
      LabelText := StringReplace(LabelText, '<Alt>', 'Alt+', [rfReplaceAll, rfIgnoreCase]);
      LabelText := StringReplace(LabelText, '<Shift>', 'Shift+', [rfReplaceAll, rfIgnoreCase]);
      LabelText := StringReplace(LabelText, '<Super>', 'Win+', [rfReplaceAll, rfIgnoreCase]);
      LabelText := StringReplace(LabelText, 'grave', '`', [rfReplaceAll, rfIgnoreCase]);
      LabelText := StringReplace(LabelText, 'asciitilde', '~', [rfReplaceAll, rfIgnoreCase]);
      Result    := 'Guake is now running,' + #10 + 'press <b>{!s}</b> to use it.';
      If fLocalizer <> Nil Then
        Result := fLocalizer.Text(Result);
      Result   := StringReplace(Result, '<b>', '', [rfReplaceAll]);
      Result   := StringReplace(Result, '</b>', '', [rfReplaceAll]);
      Result   := StringReplace(Result, '{!s}', LabelText, [rfReplaceAll]);
    End;

  Procedure TfrmMain.ExecuteConfiguredHook(Const Value : String);
    Var
      Directory : String;
    Begin
      If Trim(Value) = '' Then
        Exit;
      Directory := '';
      If (fController <> Nil) And (fController.ActiveSession <> Nil) Then
        Directory := fController.ActiveSession.Directory;
      Try
        StartConfiguredCommand(Value, Directory);
      Except
        On E : Exception Do
          If fLog <> Nil Then
            fLog.TryLogException(E, 'Configured hook');
      End;
    End;

  Procedure TfrmMain.DeleteNotificationIcon;
    Var
      Data : TNotifyIconData;
    Begin
      If Not fNotificationAdded Then
        Exit;
      FillChar(Data, SizeOf(Data), 0);
      Data.cbSize := SizeOf(Data);
      Data.Wnd    := fNotificationWindow;
      Data.uID    := $4755;
      Shell_NotifyIcon(NIM_DELETE, @Data);
      fNotificationAdded := False;
    End;

  Procedure TfrmMain.ShowNotification(Const Text : String);
    Var
      Title : String;
      Body  : String;
    Begin
      If Not fSettings.General.UsePopup Then
        Exit;
      Title := 'Guake Terminal';
      Body  := Text;
      If fLocalizer <> Nil Then
        Begin
          Title := fLocalizer.Text(Title);
          Body  := fLocalizer.Text(Body);
        End;
      If Assigned(fOnNotification) Then
        Begin
          fOnNotification(Self, Title, Body);
          Exit;
        End;
      If fNotificationQueue = Nil Then
        fNotificationQueue := TQueue<String>.Create;
      If fNotificationQueue.Count >= 32 Then
        fNotificationQueue.Dequeue;
      fNotificationQueue.Enqueue(Body);
      If Not notificationTimer.Enabled Then
        ShowNextNotification;
    End;

  Procedure TfrmMain.ShowNextNotification;
    Var
      Data  : TNotifyIconData;
      Title : String;
      Body  : String;
    Begin
      If (fNotificationQueue = Nil) Or (fNotificationQueue.Count = 0) Then
        Exit;
      DeleteNotificationIcon;
      LoadGuakeTrayIcon(trayIcon.Icon);
      FillChar(Data, SizeOf(Data), 0);
      Data.cbSize           := SizeOf(Data);
      fNotificationWindow   := Handle;
      Data.Wnd              := fNotificationWindow;
      Data.uID              := $4755;
      Data.uFlags           := NIF_ICON Or NIF_MESSAGE Or NIF_TIP;
      Data.uCallbackMessage := WM_APP + 43;
      Data.hIcon            := trayIcon.Icon.Handle;
      StrPLCopy(Data.szTip, 'Guake', Length(Data.szTip) - 1);
      fNotificationAdded := Shell_NotifyIcon(NIM_ADD, @Data);
      If Not fNotificationAdded Then
        Exit;
      Title := 'Guake Terminal';
      If fLocalizer <> Nil Then
        Title     := fLocalizer.Text(Title);
      Body        := fNotificationQueue.Dequeue;
      Data.uFlags := NIF_INFO;
      StrPLCopy(Data.szInfoTitle, Title, Length(Data.szInfoTitle) - 1);
      StrPLCopy(Data.szInfo, Body, Length(Data.szInfo) - 1);
      Data.dwInfoFlags  := NIIF_USER Or $20;
      Data.hBalloonIcon := trayIcon.Icon.Handle;
      Shell_NotifyIcon(NIM_MODIFY, @Data);
      notificationTimer.Enabled := True;
    End;

  Procedure TfrmMain.NotificationExpired(Sender : TObject);
    Begin
      notificationTimer.Enabled := False;
      DeleteNotificationIcon;
      ShowNextNotification;
    End;

  Procedure TfrmMain.WMNotification(Var Message : TMessage);
    Begin
      If (LoWord(Message.LParam) = NIN_BALLOONUSERCLICK) Or (LoWord(Message.LParam) = WM_LBUTTONUP) Then
        Begin
          SetTerminalVisible(True);
          SetForegroundWindow(Handle);
        End;
    End;

  Procedure TfrmMain.LoadCustomCommands;
    Var
      Commands : TObjectList<TCustomCommand>;

      Procedure AddItems(Parent : TMenuItem; Items : TObjectList<TCustomCommand>);
        Var
          Command : TCustomCommand;
          Item    : TCustomCommandItem;
        Begin
          For Command In Items Do
            Begin
              Item := TCustomCommandItem.Create(miCustomCommands);
              Parent.Add(Item);
              Item.Caption     := StringReplace(Command.Description, '&', '&&', [rfReplaceAll]);
              Item.CommandText := Command.Command;
              If Command.IsMenu Then
                AddItems(Item, Command.Children)
              Else
                Item.OnClick := CustomCommandClick;
            End;
        End;

    Begin
      miCustomCommands.Clear;
      miCustomCommands.Visible := False;
      If fSettings.General.CustomCommandFile = '' Then
        Exit;
      Try
        Commands := ReadCustomCommands(fSettings.General.CustomCommandFile);
        Try
          AddItems(miCustomCommands, Commands);
        Finally
          Commands.Free;
        End;
        miCustomCommands.Visible := miCustomCommands.Count > 0;
      Except
        On E : Exception Do
          Begin
            miCustomCommands.Clear;
            If fLog <> Nil Then
              fLog.TryLogException(E, 'Custom command file');
          End;
      End;
    End;

  Procedure TfrmMain.CustomCommandClick(Sender : TObject);
    Begin
      If (fController = Nil) Or (fController.ActiveSession = Nil) Then
        Exit;
      fController.ActiveSession.SendText(TCustomCommandItem(Sender).CommandText + #13);
    End;

  Function TfrmMain.QuickOpenTarget(Frame : TfraTerminal; x, y : Integer; Out Target : TQuickOpenTarget) : Boolean;
    Var
      Text  : String;
      Index : Integer;
    Begin
      Result := False;
      Target := Default(TQuickOpenTarget);
      If (Frame = Nil) Or (Frame.Session = Nil) Or Not fSettings.General.QuickOpenEnable Then
        Exit;
      Text := Frame.SelectedText;
      If Text <> '' Then
        If FindQuickOpenTarget(Text, -1, Frame.Session.Directory, Frame.Session.Profile.GitSdkRoot, Target) Then
          Exit(True);
      Text := Frame.TextAt(x, y, Index);
      If Index >= 0 Then
        Result := FindQuickOpenTarget(Text, Index, Frame.Session.Directory, Frame.Session.Profile.GitSdkRoot, Target);
    End;

  Procedure TfrmMain.OpenQuickTarget(Frame : TfraTerminal; Const Target : TQuickOpenTarget);
    Var
      Command : String;
      Shell   : TGuakeShell;
    Begin
      If (Frame = Nil) Or (Frame.Session = Nil) Or (Target.FileName = '') Then
        Exit;
      Try
        If fSettings.General.QuickOpenInCurrentTerminal Then
          Shell := Frame.Session.Profile.Kind
        Else
          Shell := gsCmd;
        Command := QuickOpenCommand(fSettings.General.QuickOpenCommandLine, Target, Shell);
        If fSettings.General.QuickOpenInCurrentTerminal Then
          Frame.Session.SendText(Command + #13)
        Else
          StartConfiguredCommand(Command, Frame.Session.Directory);
      Except
        On E : Exception Do
          Begin
            If fLog <> Nil Then
              fLog.TryLogException(E, 'Quick Open');
            ShowNotification('Could not open the file. Check the editor command in preferences.');
          End;
      End;
    End;

  Procedure TfrmMain.TerminalCtrlClick(Sender : TObject; x, y : Integer; Var Handled : Boolean);
    Var
      Frame  : TfraTerminal;
      Target : TQuickOpenTarget;
      Link   : String;
    Begin
      Frame   := TfraTerminal(Sender);
      Handled := QuickOpenTarget(Frame, x, y, Target);
      If Handled Then
        OpenQuickTarget(Frame, Target)
      Else
        Begin
          Link    := Frame.LinkAt(x, y);
          Handled := Link <> '';
          If Handled Then
            OpenExternalLink(Link);
        End;
    End;

  Procedure TfrmMain.QuickOpenClick(Sender : TObject);
    Var
      Frame : TfraTerminal;
    Begin
      Frame := ActiveTerminalFrame;
      If (Frame <> Nil) And (Frame.Session.Id = fPopupQuickSession) Then
        OpenQuickTarget(Frame, fPopupQuickOpen);
    End;

  Procedure TfrmMain.TerminalMenuPopup(Sender : TObject);
    Var
      Frame : TfraTerminal;
    Begin
      LoadCustomCommands;
      fPopupQuickOpen     := Default(TQuickOpenTarget);
      fPopupQuickSession  := '';
      miQuickOpen.Enabled := False;
      fPopupLink          := '';
      Frame               := ActiveTerminalFrame;
      miSearchWeb.Enabled := (Frame <> Nil) And (Frame.SelectedText <> '');
      miOpenLink.Enabled  := False;
      If Frame <> Nil Then
        fPopupLink := Frame.LinkAt(Frame.surface.ScreenToClient(Mouse.CursorPos).x, Frame.surface.ScreenToClient(Mouse.CursorPos).y);
      If Frame <> Nil Then
        Begin
          miQuickOpen.Enabled := QuickOpenTarget(Frame, Frame.surface.ScreenToClient(Mouse.CursorPos).x,
          Frame.surface.ScreenToClient(Mouse.CursorPos).y, fPopupQuickOpen);
          fPopupQuickSession := Frame.Session.Id;
        End;
      miOpenLink.Enabled      := fPopupLink <> '';
      miCopy.Enabled          := (Frame <> Nil) And (Frame.SelectedText <> '');
      miPaste.Enabled         := (Frame <> Nil) And IsClipboardFormatAvailable(CF_UNICODETEXT);
      miFullscreen.Enabled    := fController <> Nil;
      miFullscreen.Checked    := fFullScreen;
      miCloseTerminal.Enabled := Frame <> Nil;
      miSaveTerminal.Enabled  := Frame <> Nil;
      miResetTerminal.Enabled := Frame <> Nil;
    End;

  Function TfrmMain.TabCloseRect(Index : Integer) : TRect;
    Var
      Width : Integer;
    Begin
      Result      := tabBar.TabRect(Index);
      Width       := MulDiv(18, PixelsPerInch, 96);
      Result.Left := Result.Right - Width - 2;
      InflateRect(Result, 0, -2);
    End;

  Procedure TfrmMain.DrawTerminalTab(Control : TCustomTabControl; TabIndex : Integer; Const Rect : TRect; Active : Boolean);
    Begin
      PaintTerminalTab(tabBar.Canvas, TabIndex, Rect, Active);
    End;

  Procedure TfrmMain.PaintTerminalTab(Canvas : TCanvas; Index : Integer; Const Bounds : TRect; Active : Boolean);
    Var
      Details   : TThemedElementDetails;
      TextRect  : TRect;
      CloseRect : TRect;
      x         : Integer;
      y         : Integer;
      Radius    : Integer;
      Title     : String;
    Begin
      If (Index < 0) Or (Index >= tabBar.Tabs.Count) Then
        Exit;
      Canvas.Brush.Style := bsSolid;
      Canvas.Brush.Color := clBtnFace;
      Canvas.FillRect(Bounds);
      If Active Then
        Details := StyleServices.GetElementDetails(ttbButtonChecked)
      Else If Index = fHoverTab Then
        Details := StyleServices.GetElementDetails(ttbButtonHot)
      Else
        Details := StyleServices.GetElementDetails(ttbButtonNormal);
      StyleServices.DrawElement(Canvas.Handle, Details, Bounds);
      Canvas.Font.Assign(tabBar.Font);
      If (fController <> Nil) And (Index >= 0) And (Index < fController.Count) And
      fController.Tabs[Index].HasActivity Then
        Canvas.Font.Style := [fsBold];
      Canvas.Font.Color   := clWindowText;
      TextRect            := Bounds;
      InflateRect(TextRect, -6, 0);
      If (fSettings <> Nil) And fSettings.General.TabCloseButtons Then
        Begin
          CloseRect        := TabCloseRect(Index);
          TextRect.Right   := CloseRect.Left - 2;
          x                := (CloseRect.Left + CloseRect.Right) Div 2;
          y                := (CloseRect.Top + CloseRect.Bottom) Div 2;
          Radius           := Max(3, MulDiv(3, PixelsPerInch, 96));
          Canvas.Pen.Color := clWindowText;
          Canvas.Pen.Width := Max(1, MulDiv(1, PixelsPerInch, 96));
          Canvas.MoveTo(x - Radius, y - Radius);
          Canvas.LineTo(x + Radius + 1, y + Radius + 1);
          Canvas.MoveTo(x - Radius, y + Radius);
          Canvas.LineTo(x + Radius + 1, y - Radius - 1);
        End;
      Canvas.Refresh;
      Canvas.TextWidth('M');
      SetTextAlign(Canvas.Handle, TA_LEFT Or TA_TOP Or TA_NOUPDATECP);
      SelectObject(Canvas.Handle, Canvas.Font.Handle);
      SetTextColor(Canvas.Handle, ColorToRGB(clWindowText));
      SetBkMode(Canvas.Handle, TRANSPARENT);
      Title              := tabBar.Tabs[Index];
      Canvas.Brush.Style := bsClear;
      Canvas.TextRect(TextRect, TextRect.Left, TextRect.Top + Max(0, (TextRect.Bottom - TextRect.Top - Canvas.TextHeight(Title)) Div 2), Title);
    End;

  Procedure TfrmMain.TabBarEnter(Sender : TObject);
    Begin
      RestoreTerminalFocus;
    End;

  Procedure TfrmMain.TabMouseUp(Sender : TObject; Button : TMouseButton; Shift : TShiftState; x, y : Integer);
    Begin
      RestoreTerminalFocus;
    End;

  Procedure TfrmMain.TabMouseMove(Sender : TObject; Shift : TShiftState; x, y : Integer);
    Var
      Index : Integer;
    Begin
      Index := tabBar.IndexOfTabAt(x, y);
      If Index <> fHoverTab Then
        Begin
          fHoverTab := Index;
          tabBar.Invalidate;
          VisualChanged(Self);
        End;
    End;

  Procedure TfrmMain.TabMouseDown(Sender : TObject; Button : TMouseButton; Shift : TShiftState; x, y : Integer);
    Var
      Index : Integer;
    Begin
      If (fSettings = Nil) Or (fController = Nil) Or Not fSettings.General.TabCloseButtons Or (Button <> mbLeft) Then
        Exit;
      Index := tabBar.IndexOfTabAt(x, y);
      If (Index < 0) Or (Index >= fController.Count) Then
        Exit;
      If PtInRect(TabCloseRect(Index), Point(x, y)) Then
        Begin
          fPendingTabClose.Enqueue(fController.Tabs[Index].Id);
          PostMessage(Handle, WM_APP + 44, 0, 0);
        End;
    End;

  Procedure TfrmMain.WMCloseTabButton(Var Message : TMessage);
    Var
      Id : String;
      i  : Integer;
    Begin
      If (fPendingTabClose = Nil) Or (fPendingTabClose.Count = 0) Then
        Exit;
      Id := fPendingTabClose.Dequeue;
      If fController = Nil Then
        Exit;
      For i := 0 To fController.Count - 1 Do
        If fController.Tabs[i].Id = Id Then
          Begin
            fController.SelectTab(i);
            ExecuteTerminalAction(gskKeybindingsLocalCloseTab);
            Break;
          End;
    End;

  Procedure TfrmMain.ResetTabColorsClick(Sender : TObject);
    Begin
      If fController <> Nil Then
        fController.ResetColors(tcsTab);
    End;

  Procedure TfrmMain.TabMenuPopup(Sender : TObject);
    Var
      Point : TPoint;
      Index : Integer;
    Var
      Session : TTerminalSession;
      List    : TList<TTerminalSession>;
    Begin
      miRestoreTabColors.Enabled := False;
      If (fController <> Nil) And (fController.ActiveTab <> Nil) Then
        Begin
          List := TList<TTerminalSession>.Create;
          Try
            fController.ActiveTab.Root.Collect(List);
            For Session In List Do
              If (Session.CustomForeground >= 0) Or (Session.CustomBackground >= 0) Then
                miRestoreTabColors.Enabled := True;
          Finally
            List.Free;
          End;
        End;

      If fController = Nil Then
        Exit;
      Point := tabBar.ScreenToClient(Mouse.CursorPos);
      Index := tabBar.IndexOfTabAt(Point.x, Point.y);
      If Index >= 0 Then
        fController.SelectTab(Index);
      miRenameTab.Enabled := fController.ActiveTab <> Nil;
    End;

  Procedure TfrmMain.TerminalActionClick(Sender : TObject);
    Var
      Dialogs : TdmDialogs;
    Begin
      If fController = Nil Then
        Exit;
      Case TMenuItem(Sender).Tag Of
        0 :
          ExecuteTerminalAction(gskKeybindingsLocalToggleFullscreen);
        1 :
          ExecuteTerminalAction(gskKeybindingsLocalCloseTerminal);
        2 :
          ExecuteTerminalAction(gskKeybindingsLocalResetTerminal);
        3 :
          ExecuteTerminalAction(gskKeybindingsLocalRenameCurrentTab);
        4 :
          If fController.ActiveSession <> Nil Then
            Begin
              Dialogs := TdmDialogs.Create(Self);
              Try
                Dialogs.SaveTerminal(fController.ActiveSession.Buffer.Text, Handle);
              Finally
                Dialogs.Free;
              End;
            End;
      End;
    End;

/// <summary>Pokazuje lub ukrywa terminal z uwzględnieniem animacji i monitora.</summary>
/// <param name="Value">True pokazuje terminal; False rozpoczyna jego ukrywanie.</param>
/// <permission cref="System.Classes.MainThreadID">Wywoływać w głównym wątku VCL.</permission>

  Procedure TfrmMain.SetTerminalVisible(Value : Boolean);
    Begin
      focusTimer.Enabled := False;
      If fSettings = Nil Then
        Exit;
      If Not fSettings.General.DropDownAnimation Or (fSettings.General.DropDownAnimationDuration = 0) Or fFullScreen Then
        Begin
          animationTimer.Enabled := False;
          If fAnimating Then
            Begin
              BoundsRect := fAnimationBounds;
              SetWindowRgn(Handle, 0, True);
            End;
          fAnimating := False;
          If Value Then
            Begin
              If Not Visible Then
                ApplySettings;
              Show;
              FocusTerminal;
            End
          Else
            Hide;
          Exit;
        End;
      If Not fAnimating Then
        Begin
          If Visible = Value Then
            Begin
              If Value Then
                FocusTerminal;
              Exit;
            End;
          ApplySettings;
          fAnimationBounds   := BoundsRect;
          fAnimationProgress := Ord(Visible);
          fAnimating         := True;
        End;
      fAnimationTarget := Value;
      fAnimationTick   := GetTickCount64;
      If Value Then
        Begin
          AnimationTick(Nil);
          Show;
          FocusTerminal;
        End;
      animationTimer.Enabled := True;
    End;

  Procedure TfrmMain.AnimationTick(Sender : TObject);
    Var
      NowTick : UInt64;
      Step    : Double;
      Eased   : Double;
      y       : Integer;
      Delta   : Integer;
      Clip    : TRect;
    Begin
      If Not fAnimating Then
        Exit;
      NowTick        := GetTickCount64;
      Step           := (NowTick - fAnimationTick) / Max(1, fSettings.General.DropDownAnimationDuration);
      fAnimationTick := NowTick;
      If fAnimationTarget Then
        fAnimationProgress := Min(1.0, fAnimationProgress + Step)
      Else
        fAnimationProgress := Max(0.0, fAnimationProgress - Step);
      Eased                := fAnimationProgress * fAnimationProgress * (3 - 2 * fAnimationProgress);
      Delta                := Round((fAnimationBounds.Bottom - fAnimationBounds.Top) * (1 - Eased));
      If fSettings.General.WindowValignment = 1 Then
        y := fAnimationBounds.Top + Delta
      Else
        y  := fAnimationBounds.Top - Delta;
      Top  := y;
      Clip := Rect(0, Max(0, fAnimationBounds.Top - y), Width, Min(Height, fAnimationBounds.Bottom - y));
      SetWindowRgn(Handle, CreateRectRgn(Clip.Left, Clip.Top, Clip.Right, Clip.Bottom), True);
      If (fAnimationTarget And (fAnimationProgress >= 1)) Or (Not fAnimationTarget And (fAnimationProgress <= 0)) Then
        Begin
          animationTimer.Enabled := False;
          If Not fAnimationTarget Then
            Hide;
          BoundsRect := fAnimationBounds;
          SetWindowRgn(Handle, 0, True);
          fAnimating := False;
        End;
    End;

/// <summary>Przełącza widoczność albo przywraca fokus według preferencji refocus.</summary>

  Procedure TfrmMain.ToggleVisibility;
    Begin
      If Application.ModalLevel > 0 Then
        Exit;
      If Visible And OwnsForegroundWindow And Not HasTerminalFocus Then
        Exit;
      If fAnimating Then
        SetTerminalVisible(Not fAnimationTarget)
      Else If Visible And (fSettings <> Nil) And fSettings.General.WindowRefocus And Not HasTerminalFocus Then
        FocusTerminal
      Else
        SetTerminalVisible(Not Visible);
    End;

  Function TfrmMain.HasTerminalFocus : Boolean;
    Begin
      Result := HandleAllocated And (GetAncestor(GetForegroundWindow, GA_ROOT) = Handle);
    End;

  Function TfrmMain.OwnsForegroundWindow : Boolean;
    Var
      ProcessID : Cardinal;
    Begin
      ProcessID := 0;
      GetWindowThreadProcessId(GetForegroundWindow, @ProcessID);
      Result := ProcessID = GetCurrentProcessId;
    End;

/// <summary>Przywraca fokus aktywnemu panelowi widocznego terminala.</summary>

  Procedure TfrmMain.FocusTerminal;
    Var
      Frame : TfraTerminal;
    Begin
      focusTimer.Enabled := False;
      If Not Visible Then
        Exit;
      SetForegroundWindow(Handle);
      Frame := ActiveTerminalFrame;
      If (Frame <> Nil) And Frame.CanFocus Then
        Begin
          Frame.SetFocus;
          If HasTerminalFocus And (GetFocus <> Frame.Handle) Then
            Winapi.Windows.SetFocus(Frame.Handle);
        End;
    End;

  Procedure TfrmMain.RestoreTerminalFocus;
    Var
      Frame : TfraTerminal;
    Begin
      If (csDestroying In ComponentState) Or Not Visible Or (Application.ModalLevel > 0) Then
        Exit;
      Frame := ActiveTerminalFrame;
      If (Frame <> Nil) And Frame.CanFocus Then
        Begin
          ActiveControl := Frame;
          If HasTerminalFocus And (GetFocus <> Frame.Handle) Then
            Winapi.Windows.SetFocus(Frame.Handle);
        End;
    End;

  Procedure TfrmMain.TrayDblClick(Sender : TObject);
    Begin
      ToggleVisibility;
    End;

  Procedure TfrmMain.FormActivate(Sender : TObject);
    Begin
      If focusTimer <> Nil Then
        focusTimer.Enabled := False;
      RestoreTerminalFocus;
    End;

/// <summary>Uruchamia ocenę ukrywania po utracie aktywności.</summary>
/// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>

  Procedure TfrmMain.FormDeactivate(Sender : TObject);
    Begin
      If fRequestingElevation Or (csDestroying In ComponentState) Or (fSettings = Nil) Or Not fSettings.General.WindowLosefocus Or Not Visible Then
        Exit;
      If focusTimer.Enabled Then
        Exit;
      If fSettings.General.LazyLosefocus Then
        focusTimer.Interval := 300
      Else
        focusTimer.Interval := 1;
      focusTimer.Enabled    := True;
    End;

  Procedure TfrmMain.FocusLostTick(Sender : TObject);
    Begin
      focusTimer.Enabled := False;
      If fRequestingElevation Or (csDestroying In ComponentState) Or (fSettings = Nil) Or Not Visible Or
      Not fSettings.General.WindowLosefocus Or (Application.ModalLevel > 0) Or OwnsForegroundWindow Then
        Exit;
      SetTerminalVisible(False);
    End;

  Procedure TfrmMain.FormClose(Sender : TObject; Var Action : TCloseAction);
    Begin
      Action := caNone;
      SetTerminalVisible(False);
    End;

  Procedure TfrmMain.SetFullScreen(Value : Boolean);
    Var
      r : TRect;
    Begin
      If fFullScreen = Value Then
        Exit;
      If fAnimating Then
        Begin
          animationTimer.Enabled := False;
          BoundsRect             := fAnimationBounds;
          SetWindowRgn(Handle, 0, True);
          fAnimating := False;
        End;
      fFullScreen := Value;
      If Value Then
        Begin
          fSavedBounds := BoundsRect;
          r            := Monitor.BoundsRect;
          BoundsRect   := r;
        End
      Else
        BoundsRect := fSavedBounds;
      ApplySettings;
    End;

  Procedure TfrmMain.ClearTerminalViews;
    Var
      Frame : TfraTerminal;
    Begin
      If fViews <> Nil Then
        Begin
          For Frame In fViews.Values Do
            Frame.Bind(Nil, fSettings);
          fViews.Clear;
        End;
      FreeAndNil(fRootView);
    End;

  Procedure TfrmMain.StartTerminal;
    Begin
      If fController <> Nil Then
        Exit;
      fViews                := TDictionary<TTerminalSession, TfraTerminal>.Create;
      fController           := TTerminalController.Create(fSettings);
      fController.OnChanged := ControllerChanged;
      Try
        fSessionSaveBlocked := False;
        If fSettings.General.RestoreTabsStartup And TFile.Exists(SessionFileName) Then
          Begin
            Try
              fController.LoadSession(SessionFileName);
              fLastSavedState := SessionSaveState;
            Except
              On E : Exception Do
                Begin
                  fSessionSaveBlocked := True;
                  If fLog <> Nil Then
                    fLog.TryLogException(E, 'Restore session at startup');
                  ShowNotification('Could not restore tabs. The existing session file has been preserved.');
                End;
            End;
          End;
        If fController.Count = 0 Then
          fController.NewTab;
        sessionTimer.Enabled  := Not fSessionSaveBlocked;
        miSaveTabs.Enabled    := True;
        miRestoreTabs.Enabled := TFile.Exists(SessionFileName);
        RegisterGlobalHotkeys;
        pollTimer.Enabled         := True;
        miNewTab.Enabled          := True;
        btnAddTab.Enabled         := True;
        btnTabList.Enabled        := True;
        miTrayNewTab.Enabled      := True;
        miCloseTab.Enabled        := True;
        miSplitHorizontal.Enabled := True;
        miSplitVertical.Enabled   := True;
        miCopy.Enabled            := True;
        miPaste.Enabled           := True;
        miSearch.Enabled          := True;
        ApplySettings;
        If fSettings.General.StartAtLogin Then
          Try
            ConfigureAutoStart(True, ParamStr(0));
          Except
            On E : Exception Do
              Begin
                If fLog <> Nil Then
                  fLog.TryLogException(E, 'Windows startup registration');
                ShowNotification('Could not configure Windows startup. See the log for details.');
              End;
          End;
        If Not FindCmdLineSwitch('no-startup-script') Then
          ExecuteConfiguredHook(fSettings.General.StartupScript);
        ShowNotification(StartupMessage);
        If fHotkeyErrors <> '' Then
          ShowNotification('Could not register a global shortcut. Choose another shortcut in Preferences.');
        If fSettings.General.StartFullscreen Then
          SetFullScreen(True);
      Except
        StopTerminal;
        Raise;
      End;
    End;

  Procedure TfrmMain.StopTerminal;
    Begin
      If focusTimer <> Nil Then
        focusTimer.Enabled := False;
      If sessionTimer <> Nil Then
        sessionTimer.Enabled := False;
      If (fController <> Nil) And (fSettings <> Nil) And fSettings.General.SaveTabsWhenChanged And Not fSessionSaveBlocked Then
        Begin
          Try
            fController.SaveSession(SessionFileName);
          Except
            On E : Exception Do
              If fLog <> Nil Then
                fLog.TryLogException(E, 'Save session at shutdown');
          End;
        End;
      If pollTimer <> Nil Then
        pollTimer.Enabled := False;
      If HandleAllocated Then
        Begin
          UnregisterHotKey(Handle, 1);
          UnregisterHotKey(Handle, 2);
        End;
      If btnAddTab <> Nil Then
        btnAddTab.Enabled := False;
      If btnTabList <> Nil Then
        btnTabList.Enabled := False;
      If miTrayNewTab <> Nil Then
        miTrayNewTab.Enabled := False;
      ClearTerminalViews;
      FreeAndNil(fViews);
      FreeAndNil(fController);
    End;

  Procedure TfrmMain.FormDestroy(Sender : TObject);
    Begin
      If notificationTimer <> Nil Then
        notificationTimer.Enabled := False;
      DeleteNotificationIcon;
      FreeAndNil(fNotificationQueue);
      FreeAndNil(fPendingTabClose);
      If animationTimer <> Nil Then
        animationTimer.Enabled := False;
      StopTerminal;
      If fUpdater <> Nil Then
        Begin
          Try
            If (fSettings <> Nil) And fSettings.General.AutoUpdate Then
              fUpdater.InstallOnExit;
          Except
            On E : Exception Do
              If fLog <> Nil Then
                fLog.TryLogException(E, 'Install update after exit');
          End;
          FreeAndNil(fUpdater);
        End;
      FreeAndNil(fChromeSurface);
      FreeAndNil(fWindowSurface);
      FreeAndNil(fTerminalSurface);
    End;

  Function TfrmMain.ActiveTerminalFrame : TfraTerminal;
    Begin
      Result := Nil;
      If (fController <> Nil) And (fController.ActiveSession <> Nil) And (fViews <> Nil) Then
        fViews.TryGetValue(fController.ActiveSession, Result);
    End;

  Procedure TfrmMain.RenderTerminalTree;

      Function Build(Node : TTerminalNode; Host : TWinControl) : TControl;
        Var
          Frame : TfraTerminal;
          Split : TfraSplit;
        Begin
          If Node.Kind = tnTerminal Then
            Begin
              Frame                   := TfraTerminal.Create(Host);
              Frame.Parent            := Host;
              Frame.Align             := alClient;
              Frame.PopupMenu         := terminalMenu;
              Frame.surface.PopupMenu := terminalMenu;
              Frame.OnCtrlClick       := TerminalCtrlClick;
              Frame.OnVisualChanged   := VisualChanged;
              Frame.OnActivate        := TerminalActivated;
              Frame.OnShortcut        := TerminalShortcut;
              Frame.Bind(Node.Session, fSettings);
              fViews.Add(Node.Session, Frame);
              Result := Frame;
            End
          Else
            Begin
              Split        := TfraSplit.Create(Host);
              Split.Parent := Host;
              Split.Align  := alClient;
              Split.Node   := Node;
              Split.Configure(Node.Kind = tnVertical, Node.Ratio);
              Build(Node.First, Split.firstHost);
              Build(Node.Second, Split.secondHost);
              Result := Split;
            End;
        End;
    Var
      Frame : TfraTerminal;

    Begin
      ClearTerminalViews;
      If (fController = Nil) Or (fController.ActiveTab = Nil) Then
        Exit;
      fRootView := Build(fController.ActiveTab.Root, terminalHost);
      Frame     := ActiveTerminalFrame;
      If (Frame <> Nil) And Visible And Frame.CanFocus Then
        Frame.SetFocus;
    End;

  Procedure TfrmMain.UpdateTerminalTitles;
    Var
      i           : Integer;
      Title       : String;
      Activity    : String;
      WindowTitle : String;
      Changed     : Boolean;
      ShowTabs    : Boolean;
    Begin
      If fController = Nil Then
        Exit;
      Changed       := False;
      Activity      := '';
      fUpdatingTabs := True;
      Try
        While tabBar.Tabs.Count > fController.Count Do
          Begin
            tabBar.Tabs.Delete(tabBar.Tabs.Count - 1);
            Changed := True;
          End;
        For i := 0 To fController.Count - 1 Do
          Begin
            Title := fController.Tabs[i].Title;
            If Length(Title) > fSettings.General.MaxTabNameLength Then
              Title := Copy(Title, 1, fSettings.General.MaxTabNameLength);
            If i = tabBar.Tabs.Count Then
              Begin
                tabBar.Tabs.Add(Title);
                Changed := True;
              End
            Else If tabBar.Tabs[i] <> Title Then
              Begin
                tabBar.Tabs[i] := Title;
                Changed        := True;
              End;
            Activity := Activity + BoolToStr(fController.Tabs[i].HasActivity);
          End;
        If tabBar.TabIndex <> fController.ActiveIndex Then
          Begin
            tabBar.TabIndex := fController.ActiveIndex;
            Changed         := True;
          End;
        If fSettings.General.SetWindowTitle And (fController.ActiveTab <> Nil) Then
          WindowTitle := fController.ActiveTab.Title
        Else
          WindowTitle := 'Guake!';
        If Caption <> WindowTitle Then
          Caption := WindowTitle;
        ShowTabs  := fSettings.General.WindowTabbar And Not(fFullScreen And fSettings.General.FullscreenHideTabbar)
        And Not(fSettings.General.HideTabsIfOneTab And (fController.Count <= 1));
        If tabHost.Visible <> ShowTabs Then
          Begin
            tabHost.Visible := ShowTabs;
            Changed         := True;
          End;
        If Activity <> fLastTabActivity Then
          Begin
            fLastTabActivity := Activity;
            Changed          := True;
          End;
        If Changed Then
          Begin
            tabBar.Invalidate;
            VisualChanged(Self);
          End;
      Finally
        fUpdatingTabs := False;
      End;
    End;

  Function TfrmMain.SessionFileName : String;
    Begin
      Result := ChangeFileExt(fSettings.FileName, '.session.json');
    End;

  Procedure TfrmMain.SaveTabsClick(Sender : TObject);
    Begin
      If fController = Nil Then
        Exit;
      fController.SaveSession(SessionFileName);
      fLastSavedState       := SessionSaveState;
      fSessionSaveBlocked   := False;
      sessionTimer.Enabled  := True;
      miRestoreTabs.Enabled := True;
    End;

  Procedure TfrmMain.RestoreTabsClick(Sender : TObject);
    Begin
      If fController = Nil Then
        Exit;
      Try
        fController.LoadSession(SessionFileName);
        fLastSavedState      := SessionSaveState;
        fSessionSaveBlocked  := False;
        sessionTimer.Enabled := True;
        If fSettings.General.RestoreTabsNotify Then
          ShowNotification('Your tabs has been restored!');
      Except
        On E : Exception Do
          Begin
            If fLog <> Nil Then
              fLog.TryLogException(E, 'Restore session');
            ShowNotification('Could not restore tabs. The existing session file has been preserved.');
          End;
      End;
    End;

/// <summary>Porównuje układ i rewizje buforów bez ponownego składania dużej migawki tekstowej co sekundę.</summary>
/// <returns>Znacznik stanu porównywany przez autosave; pusty ciąg bez aktywnego kontrolera.</returns>

  Function TfrmMain.SessionSaveState : String;
    Var
      Session : TTerminalSession;
      Builder : TStringBuilder;
    Begin
      Result := '';
      If fController = Nil Then
        Exit;
      Builder := TStringBuilder.Create(fController.SessionState);
      Try
        For Session In fController.Sessions Do
          Begin
            Builder.Append('|');
            Builder.Append(Session.Id);
            Builder.Append(':');
            Builder.Append(IntToStr(Session.Buffer.Revision));
          End;
        Result := Builder.ToString;
      Finally
        Builder.Free;
      End;
    End;

  Procedure TfrmMain.SessionSaveTick(Sender : TObject);
    Var
      State : String;
    Begin
      If (fController = Nil) Or fSessionSaveBlocked Or Not fSettings.General.SaveTabsWhenChanged Then
        Exit;
      State := SessionSaveState;
      If State = fLastSavedState Then
        Exit;
      Try
        fController.SaveSession(SessionFileName);
        fLastSavedState       := State;
        miRestoreTabs.Enabled := True;
      Except
        On E : Exception Do
          Begin
            sessionTimer.Enabled := False;
            fSessionSaveBlocked  := True;
            If fLog <> Nil Then
              fLog.TryLogException(E, 'Autosave session');
          End;
      End;
    End;

  Procedure TfrmMain.ControllerChanged(Sender : TObject);
    Begin
      RenderTerminalTree;
      UpdateTerminalTitles;
    End;

  Procedure TfrmMain.TerminalActivated(Sender : TObject);
    Begin
      If fController <> Nil Then
        fController.FocusSession(TfraTerminal(Sender).Session);
    End;

  Procedure TfrmMain.TabChanged(Sender : TObject);
    Begin
      If fUpdatingTabs Or (fController = Nil) Or (tabBar.TabIndex < 0) Then
        Exit;
      fController.SelectTab(tabBar.TabIndex);
    End;

  Procedure TfrmMain.TabDoubleClick(Sender : TObject);
    Var
      Name : String;
    Begin
      If (fController = Nil) Or (fController.ActiveTab = Nil) Then
        Exit;
      Name := fController.ActiveTab.Title;
      If TfrmRename.Execute(Self, Name, fLocalizer) Then
        Begin
          fController.ActiveTab.Name := Name;
          UpdateTerminalTitles;
        End;
      RestoreTerminalFocus;
    End;

/// <summary>Wykonuje zaakceptowane IPC w wątku VCL bez traktowania JSON jako kodu.</summary>
/// <param name="Command">Zaakceptowany tekst żądania JSON odczytany z kolejki IPC.</param>

  Procedure TfrmMain.ExecuteIPCCommand(Const Command : String);
    Var
      Root   : TJSONValue;
      Obj    : TJSONObject;
      Action : String;

      Function Field(Const Name : String) : String;
        Var
          Value : TJSONValue;
        Begin
          Value := Obj.GetValue(Name);
          If Value = Nil Then
            Result := ''
          Else
            Result := Value.Value;
        End;

    Begin
      If Not ValidIPCCommand(Command) Then
        Raise EArgumentException.Create('Invalid named pipe command');
      Root := TJSONObject.ParseJSONValue(Command);
      Try
        Obj    := TJSONObject(Root);
        Action := Field('action');
        If Action = 'show' Then
          SetTerminalVisible(True)
        Else If Action = 'hide' Then
          SetTerminalVisible(False)
        Else If Action = 'toggle' Then
          ToggleVisibility
        Else If Action = 'new-tab' Then
          Begin
            fController.NewTab(Field('directory'), Field('shell'));
            SetTerminalVisible(True);
          End
        Else If (Action = 'bgcolor') Or (Action = 'fgcolor') Then
          Begin
            If Field('current') = 'true' Then
              fController.SetColor(Action = 'fgcolor', ParseTerminalColor(Field('color')), tcsTerminal)
            Else
              fController.SetColor(Action = 'fgcolor', ParseTerminalColor(Field('color')), tcsTab);
          End
        Else If Action = 'reset-colors' Then
          Begin
            If Field('current') = 'true' Then
              fController.ResetColors(tcsTerminal)
            Else
              fController.ResetColors(tcsAll);
          End
        Else If Action = 'close-tab' Then
          ExecuteTerminalAction(gskKeybindingsLocalCloseTab)
        Else If Action = 'select-tab' Then
          fController.SelectTab(StrToInt(Field('index')))
        Else If Action = 'rename-tab' Then
          Begin
            If fController.ActiveTab <> Nil Then
              fController.ActiveTab.Name := Field('name');
            UpdateTerminalTitles;
          End
        Else If Action = 'split-horizontal' Then
          ExecuteTerminalAction(gskKeybindingsLocalSplitTabHorizontal)
        Else If Action = 'split-vertical' Then
          ExecuteTerminalAction(gskKeybindingsLocalSplitTabVertical)
        Else If Action = 'execute' Then
          Begin
            If fController.ActiveSession <> Nil Then
              fController.ActiveSession.SendText(Field('text') + #13);
          End
        Else If Action = 'preferences' Then
          PreferencesClick(Nil)
        Else If Action = 'about' Then
          AboutClick(Nil)
        Else If Action = 'exit' Then
          ExitApplication(False)
        Else If Action = 'quit' Then
          QuitClick(Nil)
        Else If Action = 'save-session' Then
          SaveTabsClick(Nil)
        Else If Action = 'restore-session' Then
          RestoreTabsClick(Nil)
        Else If Action = 'fullscreen' Then
          SetFullScreen(True)
        Else If Action = 'unfullscreen' Then
          SetFullScreen(False);
      Finally
        Root.Free;
      End;
    End;

  Procedure TfrmMain.PollTerminal(Sender : TObject);
    Var
      i         : Integer;
      Tab       : TTerminalTab;
      Session   : TTerminalSession;
      AllExited : Boolean;
      List      : TList<TTerminalSession>;
      Command   : String;
      Frame     : TfraTerminal;
    Begin
      If (fController = Nil) Or fPolling Then
        Exit;
      fPolling := True;
      Try
        If fUpdater = Nil Then
          fUpdater := TGuakeUpdater.Create;
        Try
          If fUpdater.Tick(fSettings.General.AutoUpdate) <> '' Then
            ShowNotification('An update is ready and will be installed after Guake exits.');
        Except
          On E : Exception Do
            If fLog <> Nil Then
              fLog.TryLogException(E, 'Check for updates');
        End;
        If fInstance <> Nil Then
          For i := 1 To 16 Do
            Begin
              If Not fInstance.TryReceive(Command) Then
                Break;
              Try
                ExecuteIPCCommand(Command);
              Except
                On E : Exception Do
                  Begin
                    If fLog <> Nil Then
                      fLog.TryLogException(E, 'Named pipe command');
                    ShowNotification('Could not execute a remote command. See the log for details.');
                  End;
              End;
            End;

        If fController.Poll Then
          Begin
            UpdateTerminalTitles;
            // Consume output and update the viewport in the same poll instead of waiting another 100 ms.
            If fViews <> Nil Then
              For Frame In fViews.Values Do
                Frame.RefreshTick(Nil);
          End;
        For Session In fController.Sessions Do
          If Session.TakeBell And fSettings.General.UseAudibleBell Then
            MessageBeep(MB_OK);

        If Not fSettings.ReadBool('windows', 'keep-exited-tabs', False) Then
          For i := fController.Count - 1 Downto 0 Do
            Begin
              Tab       := fController.Tabs[i];
              AllExited := True;
              List      := TList<TTerminalSession>.Create;
              Try
                Tab.Root.Collect(List);
                For Session In List Do
                  AllExited := AllExited And Session.Exited;
              Finally
                List.Free;
              End;
              If AllExited Then
                Begin
                  ClearTerminalViews;
                  fController.CloseTab(i);
                End;
            End;
        If fController.Count = 0 Then
          Hide;
        PresentLayeredWindow;
      Finally
        fPolling := False;
      End;
    End;

/// <summary>Rejestruje skróty i zbiera konflikty bez zatrzymywania terminala.</summary>

  Procedure TfrmMain.RegisterGlobalHotkeys;

      Procedure RegisterShortcut(Id : Integer; Const Shortcut : String);
        Var
          Key       : Word;
          Modifiers : Cardinal;
          Error     : Cardinal;
          Detail    : String;
        Begin
          If Not ParseAccelerator(Shortcut, Key, Modifiers) Then
            Exit;
          If RegisterHotKey(Handle, Id, Modifiers Or $4000, Key) Then
            Exit;
          Error  := GetLastError;
          Detail := Format('%s (%d): %s', [Shortcut, Error, SysErrorMessage(Error)]);
          If fHotkeyErrors <> '' Then
            fHotkeyErrors := fHotkeyErrors + sLineBreak;
          fHotkeyErrors   := fHotkeyErrors + Detail;
          OutputDebugString(PChar('Guake: global shortcut unavailable: ' + Detail));
        End;

    Begin
      UnregisterHotKey(Handle, 1);
      UnregisterHotKey(Handle, 2);
      fHotkeyErrors := '';
      RegisterShortcut(1, fSettings.Keybindings.Global.ShowHide);
      RegisterShortcut(2, fSettings.Keybindings.Global.ShowFocus);
      trayIcon.Hint := 'Guake Terminal';
      If fHotkeyErrors <> '' Then
        trayIcon.Hint := trayIcon.Hint + sLineBreak + fHotkeyErrors;
    End;

  Procedure TfrmMain.WMHotKey(Var Message : TMessage);
    Begin
      If Message.WParam = 1 Then
        ToggleVisibility
      Else If Message.WParam = 2 Then
        Begin
          If Not Visible Then
            SetTerminalVisible(True)
          Else
            FocusTerminal;
        End;
    End;

  Procedure TfrmMain.TerminalShortcut(Sender : TObject; Key : Word; Shift : TShiftState; Var Handled : Boolean);
    Var
      Setting    : TGuakeSetting;
      Definition : TGuakeSettingDefinition;
    Begin
      // Standard Insert aliases supplement user-configurable bindings; physical keypad navigation is excluded by the frame.
      If (Key = VK_INSERT) And Not((Sender Is TfraTerminal) And TfraTerminal(Sender).PhysicalKeypad) And ((Shift = [ssCtrl]) Or (Shift = [ssCtrl, ssShift]) Or (Shift = [ssShift])) Then
        Begin
          If Shift = [ssShift] Then
            Setting := gskKeybindingsLocalClipboardPaste
          Else
            Setting := gskKeybindingsLocalClipboardCopy;
          Handled   := True;
          PostMessage(Handle, WM_APP + 42, Ord(Setting), 0);
          Exit;
        End;
      For Setting := Low(TGuakeSetting) To High(TGuakeSetting) Do
        Begin
          Definition := TGuakeSettings.Definition(Setting);
          If (Definition.Section = 'keybindings.local') And MatchAccelerator(fSettings.GetValue(Setting), Key, Shift) Then
            Begin
              Handled := True;
              // Dispatch after KeyDown returns, since actions may destroy the sending terminal frame.
              PostMessage(Handle, WM_APP + 42, Ord(Setting), 0);
              Exit;
            End;
        End;
    End;

  Procedure TfrmMain.WMTerminalAction(Var Message : TMessage);
    Begin
      If Message.WParam <= Ord(High(TGuakeSetting)) Then
        ExecuteTerminalAction(TGuakeSetting(Message.WParam));
    End;

  Procedure TfrmMain.ExecuteTerminalAction(Action : TGuakeSetting);
    Var
      Frame : TfraTerminal;
      Index : Integer;
      Point : TPoint;
    Begin
      If fController = Nil Then
        Exit;
      Frame := ActiveTerminalFrame;
      Case Action Of
        gskKeybindingsLocalSearchOnWeb :
          If Frame <> Nil Then
            OpenExternalLink(WebSearchAddress(Frame.SelectedText, fSettings.General.SearchEngine, fSettings.General.CustomSearchEngine));
        gskKeybindingsLocalOpenLinkUnderTerminalCursor :
          If Frame <> Nil Then
            Begin
              Point := Frame.surface.ScreenToClient(Mouse.CursorPos);
              OpenExternalLink(Frame.LinkAt(Point.x, Point.y));
            End;
        gskKeybindingsLocalFocusTerminalUp :
          fController.FocusDirection(0, -1);
        gskKeybindingsLocalFocusTerminalDown :
          fController.FocusDirection(0, 1);
        gskKeybindingsLocalFocusTerminalLeft :
          fController.FocusDirection( -1, 0);
        gskKeybindingsLocalFocusTerminalRight :
          fController.FocusDirection(1, 0);
        gskKeybindingsLocalMoveTerminalSplitUp :
          fController.MoveSplit(0, -1);
        gskKeybindingsLocalMoveTerminalSplitDown :
          fController.MoveSplit(0, 1);
        gskKeybindingsLocalMoveTerminalSplitLeft :
          fController.MoveSplit( -1, 0);
        gskKeybindingsLocalMoveTerminalSplitRight :
          fController.MoveSplit(1, 0);
        gskKeybindingsLocalNewTabZsh :
          fController.NewTab('', 'zsh');
        gskKeybindingsLocalNewTabBash :
          fController.NewTab('', 'bash');
        gskKeybindingsLocalNewTabCmd :
          fController.NewTab('', 'cmd');
        gskKeybindingsLocalNewTabPowerShell :
          fController.NewTab('', 'powershell');
        gskKeybindingsLocalNewTab :
          fController.NewTab;
        gskKeybindingsLocalNewTabCwd :
          If fController.ActiveSession <> Nil Then
            fController.NewTab(fController.ActiveSession.Directory)
          Else
            fController.NewTab;
        gskKeybindingsLocalNewTabHome :
          fController.NewTab(GetEnvironmentVariable('USERPROFILE'));
        gskKeybindingsLocalCloseTab :
          If ConfirmClose(False) Then
            Begin
              ClearTerminalViews;
              fController.CloseTab(fController.ActiveIndex);
            End;
        gskKeybindingsLocalCloseTerminal :
          If ConfirmClose(False) Then
            Begin
              ClearTerminalViews;
              fController.CloseTerminal;
            End;
        gskKeybindingsLocalSplitTabHorizontal, gskKeybindingsLocalSplitTabVertical :
          fController.Split(Action = gskKeybindingsLocalSplitTabVertical);
        gskKeybindingsLocalClipboardCopy :
          If Frame <> Nil Then
            Frame.CopySelection;
        gskKeybindingsLocalClipboardPaste :
          If Frame <> Nil Then
            Frame.Paste;
        gskKeybindingsLocalSelectAll :
          If Frame <> Nil Then
            Frame.SelectAll;
        gskKeybindingsLocalPreviousTab, gskKeybindingsLocalPreviousTabAlt :
          If fController.Count > 0 Then
            fController.SelectTab((fController.ActiveIndex + fController.Count - 1) Mod fController.Count);
        gskKeybindingsLocalNextTab, gskKeybindingsLocalNextTabAlt :
          If fController.Count > 0 Then
            fController.SelectTab((fController.ActiveIndex + 1) Mod fController.Count);
        gskKeybindingsLocalSwitchTab1..gskKeybindingsLocalSwitchTab10 :
          Begin
            Index := Ord(Action) - Ord(gskKeybindingsLocalSwitchTab1);
            If Index < fController.Count Then
              fController.SelectTab(Index);
          End;
        gskKeybindingsLocalSwitchTabLast :
          If fController.Count > 0 Then
            fController.SelectTab(fController.Count - 1);
        gskKeybindingsLocalMoveTabLeft :
          If fController.ActiveIndex > 0 Then
            fController.MoveTab(fController.ActiveIndex, fController.ActiveIndex - 1);
        gskKeybindingsLocalMoveTabRight :
          If fController.ActiveIndex < fController.Count - 1 Then
            fController.MoveTab(fController.ActiveIndex, fController.ActiveIndex + 1);
        gskKeybindingsLocalRenameCurrentTab :
          TabDoubleClick(Nil);
        gskKeybindingsLocalResetTerminal :
          If fController.ActiveSession <> Nil Then
            fController.ActiveSession.Buffer.Reset;
        gskKeybindingsLocalToggleFullscreen :
          SetFullScreen(Not fFullScreen);
        gskKeybindingsLocalToggleHideOnLoseFocus :
          Begin
            fSettings.General.WindowLosefocus := Not fSettings.General.WindowLosefocus;
            fSettings.Save;
          End;
        gskKeybindingsLocalIncreaseHeight, gskKeybindingsLocalDecreaseHeight :
          Begin
            If Action = gskKeybindingsLocalIncreaseHeight Then
              Index := 2
            Else
              Index                        := -2;
            fSettings.General.WindowHeight := EnsureRange(fSettings.General.WindowHeight + Index, 1, 100);
            fSettings.Save;
            ApplySettings;
          End;
        gskKeybindingsLocalIncreaseTransparency, gskKeybindingsLocalDecreaseTransparency :
          Begin
            If Action = gskKeybindingsLocalIncreaseTransparency Then
              Index := -5
            Else
              Index                                 := 5;
            fSettings.Style.Background.Transparency := EnsureRange(fSettings.Style.Background.Transparency + Index, 0, 100);
            fSettings.Save;
            ApplySettings;
          End;
        gskKeybindingsLocalToggleTransparency :
          Begin
            If fSettings.Style.Background.Transparency = 100 Then
              fSettings.Style.Background.Transparency := 90
            Else
              fSettings.Style.Background.Transparency := 100;
            ApplySettings;
          End;
        gskKeybindingsLocalSearchTerminal :
          If fController.ActiveSession <> Nil Then
            Begin
              If fSearch = Nil Then
                fSearch := TfrmSearch.Create(Self);
              fSearch.Localize(fLocalizer);
              fSearch.SetContent(fController.ActiveSession.Buffer.Text);
              fSearch.OnMatch := SearchMatched;
              fSearch.Show;
              fSearch.edtSearch.SetFocus;
            End;
        gskKeybindingsLocalQuit :
          QuitClick(Nil);
      End;
      If Action In [gskKeybindingsLocalFocusTerminalUp, gskKeybindingsLocalFocusTerminalDown,
      gskKeybindingsLocalFocusTerminalLeft, gskKeybindingsLocalFocusTerminalRight] Then
        Begin
          Frame := ActiveTerminalFrame;
          If (Frame <> Nil) And Frame.CanFocus Then
            Frame.SetFocus;
        End;
    End;

  Procedure TfrmMain.SearchMatched(Sender : TObject);
    Var
      Frame : TfraTerminal;
    Begin
      Frame := ActiveTerminalFrame;
      If Frame <> Nil Then
        Frame.HighlightText(fSearch.MatchStart, fSearch.MatchLength);
    End;

  Function TfrmMain.ConfirmClose(Quitting : Boolean) : Boolean;
    Var
      Dialog    : TfrmConfirm;
      Processes : TStringList;
      Session   : TTerminalSession;
      TabCount  : Integer;
    Begin
      Result := True;
      If (fController = Nil) Or (fController.Count = 0) Then
        Exit;
      If Quitting Then
        Begin
          If Not fSettings.General.PromptOnQuit And (fSettings.General.PromptOnCloseTab <> 2) Then
            Exit;
          TabCount := fController.Count;
        End
      Else
        Begin
          If fSettings.General.PromptOnCloseTab = 0 Then
            Exit;
          TabCount := -1;
        End;
      Processes := TStringList.Create;
      Try
        If Quitting Then
          Begin
            For Session In fController.Sessions Do
              If Not Session.Exited Then
                Processes.Add(Session.Title);
          End
        Else If (fController.ActiveSession <> Nil) And Not fController.ActiveSession.Exited Then
          Processes.Add(fController.ActiveSession.Title);
        If (Processes.Count = 0) And Not Quitting And (fSettings.General.PromptOnCloseTab = 1) Then
          Exit;
        Dialog := TfrmConfirm.Create(Self);
        Try
          Dialog.ConfigureQuit(Processes, TabCount, 1, fLocalizer);
          Result := Dialog.ShowModal = mrYes;
        Finally
          Dialog.Free;
        End;
      Finally
        Processes.Free;
      End;
    End;

End.
