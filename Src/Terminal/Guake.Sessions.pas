{$StackFrames On}
/// <summary>Zarządza procesami powłok, kartami, drzewem podziałów i odtwarzalnym zapisem sesji.</summary>
Unit Guake.Sessions;

Interface

  Uses
    System.SysUtils, System.Classes, System.Generics.Collections,
    Guake.ConPTY, Guake.VT, Guake.Shells, Guake.Settings;

  Type
    /// <summary>Zakres zmiany kolorów: wszystkie sesje, aktywna karta albo aktywny terminal.</summary>
    TTerminalColorScope = (tcsAll, tcsTab, tcsTerminal);

/// <summary>Właściciel procesu ConPTY i modelu VT pojedynczego panelu.</summary>
/// <remarks>Ustawienia są pożyczone; sesja kończy proces i zwalnia bufor podczas niszczenia.</remarks>
/// <threadsafety static="false" instance="false"/>
/// <permission cref="System.Classes.MainThreadID">Obiekt jest używany przez główny wątek VCL; nie udostępnia własnej synchronizacji zmian stanu.</permission>

    TTerminalSession = Class
      Private
        /// <summary>Indywidualny kolor tekstu sesji; -1 przywraca paletę.</summary>
        fCustomForeground : Integer;
        /// <summary>Indywidualny kolor tła sesji; -1 przywraca paletę.</summary>
        fCustomBackground : Integer;
        /// <summary>Ostatni zużyty numer dzwonka terminala.</summary>
        fLastBell         : UInt64;
        /// <summary>Stały identyfikator sesji lub karty używany przy odtwarzaniu.</summary>
        fId               : String;
        /// <summary>Bieżąca lub ostatnia poprawna lokalizacja robocza sesji.</summary>
        fDirectory        : String;
        /// <summary>Ostatnia fizyczna ścieżka procesu; ogranicza rozwiązywanie junction do zmian katalogu.</summary>
        fNativeDirectory  : String;
        /// <summary>Ostatni przetworzony katalog OSC 7; zapobiega powtarzaniu odczytu junction w każdym poll.</summary>
        fLastDirectoryURI : String;
        /// <summary>Nazwa własna sesji nadana przez użytkownika.</summary>
        fName             : String;
        /// <summary>Kopia programu, argumentów i rodzaju powłoki sesji.</summary>
        fProfile          : TShellProfile;
        /// <summary>Własna sesja procesowa ConPTY tego panelu.</summary>
        fPty              : TConPtySession;
        /// <summary>Określa, czy proces tej sesji został uruchomiony przez pośrednika UAC.</summary>
        fElevated         : Boolean;
        /// <summary>Model VT należący do sesji.</summary>
        fBuffer           : TTerminalBuffer;
        /// <summary>Zapamiętany kod zakończenia procesu powłoki.</summary>
        fExitCode         : Cardinal;
        /// <summary>Informacja o zaobserwowanym zakończeniu powłoki.</summary>
        fExited           : Boolean;
        /// <summary>Ostatni błąd procesu już udostępniony interfejsowi.</summary>
        fReportedError    : String;
        /// <summary>Pożyczony obiekt preferencji współdzielony z aplikacją.</summary>
        fSettings         : TGuakeSettings;
        /// <summary>Tytuł odczytany z konfiguracji projektu .guake.yml.</summary>
        fProjectTitle     : String;
        /// <summary>Katalog ostatniego odczytu konfiguracji projektu.</summary>
        fProjectDirectory : String;
        /// <summary>Termin ponownego sprawdzenia tytułu projektu w milisekundach.</summary>
        fProjectNextCheck : UInt64;
        /// <summary>Wyznacza tytuł z nazwy własnej, VT i konfiguracji projektu.</summary>
        /// <returns>Nazwa prezentowana w karcie.</returns>
        Function GetTitle : String;
      Public
        /// <summary>Ustawia indywidualne kolory sesji i unieważnia jej widok.</summary>
        /// <param name="Foreground">Kolor tekstu sesji; wartość domyślna przywraca wybór z palety.</param>
        /// <param name="Background">Kolor RGB domyślnego tła sesji; -1 przywraca tło ustawione w preferencjach.</param>
        /// <exception cref="EArgumentOutOfRangeException">Kolor nie jest RGB z zakresu 0–$FFFFFF ani wartością -1.</exception>
        Procedure SetCustomColors(Foreground, Background : Integer);
        /// <summary>Indywidualny kolor tekstu sesji; -1 przywraca paletę.</summary>
        /// <value>RGB z zakresu 0–$FFFFFF albo -1 dla palety z preferencji.</value>
        Property CustomForeground : Integer Read fCustomForeground;
        /// <summary>Indywidualny kolor tła sesji; -1 przywraca paletę.</summary>
        /// <value>RGB z zakresu 0–$FFFFFF albo -1 dla tła z preferencji.</value>
        Property CustomBackground : Integer Read fCustomBackground;
        /// <summary>Odbiera i zużywa zgłoszenie nowego dzwonka.</summary>
        /// <returns>True, jeżeli od poprzedniego odczytu pojawił się dzwonek.</returns>
        Function    TakeBell : Boolean;
        /// <summary>Uruchamia własny proces ConPTY i tworzy model VT dla pojedynczego panelu.</summary>
        /// <param name="Profile">Profil powłoki kopiowany do sesji wraz z programem i argumentami.</param>
        /// <param name="Directory">Katalog roboczy operacji; pusty ciąg uruchamia domyślny wybór lokalizacji.</param>
        /// <param name="Settings">Pożyczone ustawienia używane przez obiekt; muszą żyć co najmniej tak długo jak jego powiązanie.</param>
        /// <param name="Elevated">True żąda administratora wyłącznie dla tej sesji przez UAC.</param>
        Constructor Create  (Const Profile : TShellProfile; Const Directory : String; Settings : TGuakeSettings; Elevated : Boolean = False);
        /// <summary>Zamyka proces ConPTY i zwalnia własny model terminala.</summary>
        Destructor  Destroy; Override;
        /// <summary>Odbiera dane sesji i przetwarza odpowiedzi oraz stan modelu.</summary>
        /// <returns>True po zmianie wymagającej odświeżenia.</returns>
        Function    Poll     : Boolean;
        /// <summary>Zmienia geometrię terminala w kolumnach i wierszach.</summary>
        /// <param name="Columns">Liczba kolumn terminala, dodatnia; nie obejmuje historii.</param>
        /// <param name="Rows">Liczba widocznych wierszy terminala, dodatnia.</param>
        Procedure   Resize  (Columns, Rows : Integer);
        /// <summary>Koduje tekst do UTF-8 i kolejkuje go do ConPTY.</summary>
        /// <param name="Value">Tekst wejścia kodowany do UTF-8; pusty ciąg nie dodaje danych.</param>
        Procedure   SendText(Const Value : String);
        /// <summary>Stały identyfikator sesji lub karty używany przy odtwarzaniu.</summary>
        /// <value>Stały identyfikator sesji używany także w zapisie i przywracaniu układu.</value>
        Property Id       : String Read fId;
        /// <summary>Wskazuje podniesione uprawnienia procesu tej sesji.</summary>
        /// <value>True dla karty administratora; nie zmienia uprawnień innych sesji.</value>
        Property Elevated : Boolean Read fElevated;
        /// <summary>Odświeża katalog powłoki przed serializacją lub dziedziczeniem.</summary>
        /// <returns>Bieżąca albo ostatnia poprawna lokalizacja.</returns>
        Function GetDirectory : String;
        /// <summary>Bieżąca lub ostatnia poprawna lokalizacja robocza sesji.</summary>
        /// <value>Bieżący katalog powłoki albo ostatnia poprawnie odczytana ścieżka.</value>
        Property Directory     : String Read GetDirectory;
        /// <summary>Kopia programu, argumentów i rodzaju powłoki sesji.</summary>
        /// <value>Kopia profilu zawierająca rodzaj powłoki, program i argumenty.</value>
        Property Profile       : TShellProfile Read fProfile;
        /// <summary>Bieżący tytuł okna zgłoszony przez OSC.</summary>
        /// <value>Tytuł wyznaczony z nazwy własnej, tytułu VT, projektu lub katalogu zgodnie z preferencjami.</value>
        Property Title         : String Read GetTitle;
        /// <summary>Własny tytuł sesji ustawiony przez użytkownika.</summary>
        /// <value>Pusty ciąg pozwala wyznaczyć tytuł z procesu lub katalogu.</value>
        Property CustomTitle   : String Read fName Write fName;
        /// <summary>Model VT należący do sesji terminala.</summary>
        /// <value>Pożyczony obiekt; jego odczyt i modyfikacje wymagają wątku obsługującego model.</value>
        Property Buffer        : TTerminalBuffer Read fBuffer;
        /// <summary>Informacja o zaobserwowanym zakończeniu powłoki.</summary>
        /// <value>True po wykryciu zakończenia procesu i opróżnieniu jego wyjścia.</value>
        Property Exited        : Boolean Read fExited;
        /// <summary>Zapamiętany kod zakończenia procesu powłoki.</summary>
        /// <value>Kod zakończenia procesu zapisany po ustawieniu Exited.</value>
        Property ExitCode      : Cardinal Read fExitCode;
        /// <summary>Ostatni błąd procesu już udostępniony interfejsowi.</summary>
        /// <value>Opis błędu pompy zgłoszony przez sesję; pusty ciąg oznacza brak błędu.</value>
        Property ReportedError : String Read fReportedError;
    End;

/// <summary>Rodzaj węzła: terminal lub podział poziomy albo pionowy.</summary>

    TTerminalNodeKind = (tnTerminal, tnHorizontal, tnVertical);

/// <summary>Liść sesji albo węzeł podziału terminali.</summary>
/// <remarks>Węzeł jest właścicielem dzieci; liść jest właścicielem sesji. Parent nie przenosi własności.</remarks>

    TTerminalNode = Class
      Public
        /// <summary>Rodzaj węzła określający liść albo orientację podziału.</summary>
        Kind    : TTerminalNodeKind;
        /// <summary>Sesja należąca do liścia drzewa.</summary>
        /// <value>Węzeł zwalnia sesję podczas niszczenia; dla podziału jest nil.</value>
        Session : TTerminalSession;
        /// <summary>Pierwsze dziecko podziału, należące do węzła.</summary>
        First   : TTerminalNode;
        /// <summary>Drugie dziecko podziału, należące do węzła.</summary>
        Second  : TTerminalNode;
        /// <summary>Pożyczony rodzic w drzewie podziałów; nil oznacza korzeń.</summary>
        Parent  : TTerminalNode;
        /// <summary>Procent rozmiaru przeznaczony na pierwsze dziecko podziału.</summary>
        Ratio   : Integer;
        /// <summary>Tworzy liść drzewa przejmujący sesję na własność.</summary>
        /// <param name="Session">Sesja przejmowana na własność liścia drzewa; nil jest używane przy tworzeniu pustego węzła.</param>
        Constructor Create (Session : TTerminalSession);
        /// <summary>Zwalnia własne dzieci podziału i sesję liścia.</summary>
        Destructor  Destroy; Override;
        /// <summary>Wyszukuje pierwszy terminal w poddrzewie.</summary>
        /// <returns>Pierwszy liść w kolejności prezentacji.</returns>
        Function    FirstLeaf : TTerminalNode;
        /// <summary>Dopisuje sesje liści do listy bez przejmowania ich własności.</summary>
        /// <param name="List">Lista docelowa pożyczonych referencji do sesji; istniejące elementy nie są przejmowane.</param>
        Procedure   Collect(List : TList<TTerminalSession>);
    End;

/// <summary>Karta z własnym drzewem podziałów i aktywnym liściem.</summary>
/// <remarks>Jest właścicielem korzenia; aktywny liść jest pożyczoną referencją do jego potomka.</remarks>

    TTerminalTab = Class
      Public
        /// <summary>Znacznik nieprzeczytanej aktywności karty.</summary>
        HasActivity         : Boolean;
        /// <summary>Termin ignorowania aktywności sesji w milisekundach GetTickCount64.</summary>
        ActivityIgnoreUntil : UInt64;
        /// <summary>Stały identyfikator sesji lub karty używany przy odtwarzaniu.</summary>
        Id                  : String;
        /// <summary>Nazwa własna karty, polecenia lub definicji ustawienia.</summary>
        Name                : String;
        /// <summary>Korzeń drzewa podziałów należący do karty.</summary>
        Root                : TTerminalNode;
        /// <summary>Aktywny liść drzewa podziałów bieżącej karty.</summary>
        Active              : TTerminalNode;
        /// <summary>Zwalnia korzeń drzewa wraz z należącymi do niego terminalami.</summary>
        Destructor Destroy; Override;
        /// <summary>Wyznacza etykietę karty z nazwy własnej i aktywnej sesji.</summary>
        /// <returns>Nazwa na pasku kart.</returns>
        Function   Title : String;
    End;

/// <summary>Właściciel kart, podziałów i procesów terminalowych.</summary>
/// <remarks>Tworzy procesy przed transakcyjną zmianą układu; zdarzenia zmian wywołuje w wątku interfejsu.</remarks>
/// <threadsafety static="false" instance="false"/>
/// <permission cref="System.Classes.MainThreadID">Obiekt jest używany przez główny wątek VCL; nie udostępnia własnej synchronizacji zmian stanu.</permission>

    TTerminalController = Class
      Private
        /// <summary>Własna lista kart i należących do nich drzew sesji.</summary>
        fTabs        : TObjectList<TTerminalTab>;
        /// <summary>Pożyczony obiekt preferencji współdzielony z aplikacją.</summary>
        fSettings    : TGuakeSettings;
        /// <summary>Indeks aktywnej karty; -1 oznacza brak wyboru.</summary>
        fActiveIndex : Integer;
        /// <summary>Pożyczony odbiorca zmiany kart lub układu sesji.</summary>
        fOnChanged   : TNotifyEvent;
        /// <summary>Odczytuje aktywną kartę z kontrolą indeksu.</summary>
        /// <returns>Karta albo nil bez poprawnego wyboru.</returns>
        Function  GetActiveTab                               : TTerminalTab;
        /// <summary>Odczytuje aktywny liść bieżącej karty.</summary>
        /// <returns>Sesja albo nil bez aktywnej karty.</returns>
        Function  GetActiveSession                           : TTerminalSession;
        /// <summary>Odczytuje liczbę kart kontrolera.</summary>
        /// <returns>Liczba zarządzanych kart.</returns>
        Function  GetCount                                   : Integer;
        /// <summary>Udostępnia kartę wskazaną indeksem.</summary>
        /// <param name="Index">Indeks elementu liczony od zera; musi wskazywać istniejącą pozycję kolekcji.</param>
        /// <returns>Pożyczony obiekt karty należący do kontrolera.</returns>
        Function  GetTab       (Index : Integer)             : TTerminalTab;
        /// <summary>Zmienia aktywną kartę i powiadamia interfejs.</summary>
        /// <param name="Index">Indeks elementu liczony od zera; musi wskazywać istniejącą pozycję kolekcji.</param>
        Procedure ActivateTab  (Index : Integer);
        /// <summary>Wyznacza sesje objęte zakresem operacji kolorów.</summary>
        /// <param name="Scope">Zakres działania lub izolacji instancji zależny od wywoływanej operacji.</param>
        /// <returns>Tablica pożyczonych referencji do sesji.</returns>
        Function  ColorSessions(Scope : TTerminalColorScope) : TArray<TTerminalSession>;
        /// <summary>Powiadamia odbiorcę o zmianie kontrolera.</summary>
        Procedure Changed;
      Public
        /// <summary>Tworzy pustą kolekcję kart i zapamiętuje pożyczone ustawienia.</summary>
        /// <param name="Settings">Pożyczone ustawienia używane przez obiekt; muszą żyć co najmniej tak długo jak jego powiązanie.</param>
        /// <exception cref="EArgumentNilException">Ustawienia są nil.</exception>
        Constructor Create        (Settings : TGuakeSettings);
        /// <summary>Zwalnia wszystkie karty, drzewa podziałów i ich procesy terminalowe.</summary>
        Destructor  Destroy; Override;
        /// <summary>Rozpoznaje domyślną powłokę i argumenty logowania.</summary>
        /// <returns>Profil gotowy do uruchomienia.</returns>
        Function    DefaultProfile                                                                                       : TShellProfile;
        /// <summary>Zmienia kanał koloru w wybranym zakresie kart lub paneli.</summary>
        /// <param name="Foreground">True wybiera kanał tekstu; False kanał tła.</param>
        /// <param name="Color">Kolor RGB kanału domyślnego; -1 usuwa nadpisanie sesji.</param>
        /// <param name="Scope">Zakres działania lub izolacji instancji zależny od wywoływanej operacji.</param>
        /// <exception cref="EArgumentOutOfRangeException">Kolor nie jest RGB z zakresu 0–$FFFFFF ani wartością -1.</exception>
        Procedure   SetColor      (Foreground : Boolean; Color : Integer; Scope : TTerminalColorScope = tcsTab);
        /// <summary>Przywraca domyślne kolory wskazanego zakresu sesji.</summary>
        /// <param name="Scope">Zakres działania lub izolacji instancji zależny od wywoływanej operacji.</param>
        Procedure   ResetColors   (Scope : TTerminalColorScope = tcsAll);
        /// <summary>Uruchamia powłokę przed dodaniem karty, zachowując istniejący układ po błędzie.</summary>
        /// <param name="Directory">Katalog roboczy operacji; pusty ciąg uruchamia domyślny wybór lokalizacji.</param>
        /// <param name="Shell">Powłoka używana do cytowania albo jej nazwa; pusty tekst wybiera profil domyślny.</param>
        /// <returns>Nowa karta należąca do kontrolera.</returns>
        /// <remarks>Błędy tworzenia procesów ConPTY są przekazywane wywołującemu; dotychczasowe karty pozostają własnością kontrolera.</remarks>
        /// <param name="Elevated">True żąda UAC przed dodaniem nowej karty; anulowanie zachowuje bieżący układ.</param>
        Function    NewTab        (Const Directory : String = ''; Const Shell : String = ''; Elevated : Boolean = False) : TTerminalTab;
        /// <summary>Aktywuje kartę wskazaną indeksem.</summary>
        /// <param name="Index">Indeks elementu liczony od zera; musi wskazywać istniejącą pozycję kolekcji.</param>
        /// <exception cref="EArgumentOutOfRangeException">Indeks nie wskazuje istniejącej karty.</exception>
        Procedure   SelectTab     (Index : Integer);
        /// <summary>Usuwa kartę i kończy procesy jej sesji.</summary>
        /// <param name="Index">Indeks elementu liczony od zera; musi wskazywać istniejącą pozycję kolekcji.</param>
        /// <exception cref="EArgumentOutOfRangeException">Indeks nie wskazuje istniejącej karty.</exception>
        Procedure   CloseTab      (Index : Integer);
        /// <summary>Przenosi kartę między indeksami bez zmiany jej stałego identyfikatora.</summary>
        /// <param name="FromIndex">Indeks przenoszonej karty liczony od zera.</param>
        /// <param name="ToIndex">Docelowy indeks karty liczony od zera.</param>
        /// <exception cref="EArgumentOutOfRangeException">Indeks źródłowy lub docelowy nie wskazuje istniejącej karty.</exception>
        Procedure   MoveTab       (FromIndex, ToIndex : Integer);
        /// <summary>Dzieli aktywny panel i uruchamia sesję we wskazanym katalogu.</summary>
        /// <param name="Vertical">True wybiera podział pionowy; False poziomy.</param>
        /// <param name="Directory">Katalog roboczy operacji; pusty ciąg uruchamia domyślny wybór lokalizacji.</param>
        /// <remarks>Błędy tworzenia procesów ConPTY są przekazywane wywołującemu; dotychczasowe karty pozostają własnością kontrolera.</remarks>
        Procedure   Split         (Vertical : Boolean; Const Directory : String = '');
        /// <summary>Zamyka aktywny liść i scala pozostałe drzewo.</summary>
        Procedure   CloseTerminal;
        /// <summary>Wybiera sesję jako aktywny liść karty.</summary>
        /// <param name="Session">Pożyczona sesja; jej proces i model nie stają się własnością widoku.</param>
        Procedure   FocusSession  (Session : TTerminalSession);
        /// <summary>Wybiera najbliższy panel w kierunku według geometrii drzewa.</summary>
        /// <param name="DX">Składowa kierunku poziomego: ujemna w lewo, dodatnia w prawo, zero bez ruchu poziomego.</param>
        /// <param name="DY">Składowa kierunku pionowego: ujemna w górę, dodatnia w dół, zero bez ruchu pionowego.</param>
        /// <returns>True po znalezieniu i aktywowaniu panelu.</returns>
        Function    FocusDirection(DX, DY : Integer)                                                                     : Boolean;
        /// <summary>Przesuwa granicę podziału względem aktywnego panelu.</summary>
        /// <param name="DX">Składowa kierunku poziomego: ujemna w lewo, dodatnia w prawo, zero bez ruchu poziomego.</param>
        /// <param name="DY">Składowa kierunku pionowego: ujemna w górę, dodatnia w dół, zero bez ruchu pionowego.</param>
        /// <returns>True po zmianie odpowiedniego podziału.</returns>
        Function    MoveSplit     (DX, DY : Integer)                                                                     : Boolean;
        /// <summary>Zbiera terminale wszystkich kart w kolejności prezentacji.</summary>
        /// <returns>Tablica pożyczonych referencji do sesji.</returns>
        Function    Sessions                                                                                             : TArray<TTerminalSession>;
        /// <summary>Odbiera dane sesji i przetwarza odpowiedzi oraz stan modelu.</summary>
        /// <returns>True po zmianie wymagającej odświeżenia.</returns>
        Function    Poll                                                                                                 : Boolean;
        /// <summary>Serializuje układ kart do JSON v1 albo JSON v2 z tekstem terminali.</summary>
        /// <returns>Opis bez pamięci procesów; przy IncludeText zawiera tekst historii i ekranu głównego.</returns>
        /// <exception cref="EArgumentException">Opis przekracza 64 MiB po zakodowaniu do UTF-8.</exception>
        /// <param name="IncludeText">True zapisuje także tekst buforów; False zachowuje lekki opis samego układu.</param>
        Function    SessionState  (IncludeText : Boolean = False)                                                        : String;
        /// <summary>Tworzy procesy z JSON przed transakcyjnym zastąpieniem kart.</summary>
        /// <param name="Value">Opis sesji JSON v1 lub v2 do 64 MiB w UTF-8; błędny opis nie zastępuje istniejących kart.</param>
        /// <exception cref="EArgumentException">JSON ma niewłaściwą wersję, błędne pola lub geometrię albo przekracza limity wielkości i liczby kart lub paneli.</exception>
        /// <remarks>Błędy tworzenia procesów ConPTY są przekazywane wywołującemu; dotychczasowe karty pozostają własnością kontrolera.</remarks>
        Procedure   RestoreState  (Const Value : String);
        /// <summary>Atomowo zapisuje odtwarzalny opis sesji do pliku.</summary>
        /// <param name="FileName">Ścieżka pliku używanego przez operację.</param>
        /// <exception cref="EOSError">Atomowa zamiana pliku sesji kończy się błędem WinAPI.</exception>
        /// <permission cref="System.IOUtils.TFile">Wymagane jest prawo zapisu pliku i tworzenia pliku tymczasowego w jego katalogu.</permission>
        Procedure   SaveSession   (Const FileName : String);
        /// <summary>Wczytuje UTF-8 i transakcyjnie odtwarza karty z pliku.</summary>
        /// <param name="FileName">Ścieżka pliku używanego przez operację.</param>
        /// <exception cref="EArgumentException">Plik przekracza limit 64 MiB albo zawiera niepoprawny opis sesji.</exception>
        /// <remarks>Błędy tworzenia procesów ConPTY są przekazywane wywołującemu; dotychczasowe karty pozostają własnością kontrolera.</remarks>
        Procedure   LoadSession   (Const FileName : String);
        /// <summary>Liczba kart kontrolowanych przez obiekt.</summary>
        /// <value>Wartość nieujemna; zamknięte karty nie są uwzględniane.</value>
        Property Count                 : Integer Read GetCount;
        /// <summary>Karty będące własnością kontrolera.</summary>
        /// <value>Pożyczone obiekty wskazywane indeksem od zera; nie zwalniać samodzielnie.</value>
        /// <param name="Index">Indeks elementu liczony od zera; musi wskazywać istniejącą pozycję kolekcji.</param>
        Property Tabs[Index : Integer] : TTerminalTab Read GetTab;
        /// <summary>Indeks aktywnej karty; -1 oznacza brak wyboru.</summary>
        /// <value>Indeks karty liczony od zera; -1 przy pustej kolekcji.</value>
        Property ActiveIndex           : Integer Read fActiveIndex;
        /// <summary>Bieżąca karta terminala.</summary>
        /// <value>Pożyczona referencja; nil oznacza brak aktywnej karty.</value>
        Property ActiveTab             : TTerminalTab Read GetActiveTab;
        /// <summary>Sesja aktywnego liścia bieżącej karty.</summary>
        /// <value>Pożyczona referencja; nil oznacza brak aktywnego terminala.</value>
        Property ActiveSession         : TTerminalSession Read GetActiveSession;
        /// <summary>Pożyczony odbiorca zmiany kart lub układu sesji.</summary>
        /// <value>Opcjonalne powiadomienie o zmianie układu lub aktywnego panelu.</value>
        Property OnChanged             : TNotifyEvent Read fOnChanged Write fOnChanged;
    End;

Implementation

  Uses
    Guake.ProjectConfig, Guake.Elevation, Winapi.Windows, System.JSON, System.Types, System.IOUtils, System.Math, System.NetEncoding;

  Function NewId : String;
    Var
      Id : TGUID;
    Begin
      CreateGUID(Id);
      Result := LowerCase(Copy(GUIDToString(Id), 2, 36));
    End;

/// <summary>Odczytuje fizyczną ścieżkę katalogu po rozwiązaniu junction i dowiązań Windows.</summary>
/// <param name="Directory">Istniejący katalog Windows; pusty ciąg nie jest rozwiązywany.</param>
/// <returns>Ścieżka bez prefiksu urządzenia albo pusty ciąg przy błędzie odczytu.</returns>

  Function PhysicalDirectory(Const Directory : String) : String;
    Var
      Handle : THandle;
      Size   : DWORD;
    Begin
      Result := '';
      If Directory = '' Then
        Exit;
      Handle := CreateFile(PChar(Directory), 0, FILE_SHARE_READ Or FILE_SHARE_WRITE Or FILE_SHARE_DELETE,
      Nil, OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, 0);
      If Handle = INVALID_HANDLE_VALUE Then
        Exit;
      Try
        SetLength(Result, 32768);
        Size := GetFinalPathNameByHandle(Handle, PChar(Result), Length(Result), 0);
        If (Size = 0) Or (Size >= DWORD(Length(Result))) Then
          Exit('');
        SetLength(Result, Size);
        If Copy(Result, 1, 8) = '\\?\UNC\' Then
          Result := '\\' + Copy(Result, 9, MaxInt)
        Else If Copy(Result, 1, 4) = '\\?\' Then
          Delete(Result, 1, 4);
        Result := ExcludeTrailingPathDelimiter(Result);
      Finally
        CloseHandle(Handle);
      End;
    End;

/// <summary>Zachowuje logiczną nazwę katalogu Git SDK zamiast fizycznego celu junction.</summary>
/// <param name="Current">Bieżący katalog Windows zgłoszony przez proces.</param>
/// <param name="Previous">Poprzednia logiczna ścieżka sesji, używana jako punkt odniesienia.</param>
/// <returns>Istniejący alias katalogu albo niezmieniona ścieżka Current.</returns>
/// <remarks>Przegląda przodków poprzedniej ścieżki. Starsze zapisy fizycznych katalogów profilu mapuje na istniejące aliasy jego folderów.</remarks>

  Function LogicalShellDirectory(Const Current, Previous : String) : String;
    Var
      Physical, Ancestor, Resolved, Candidate, Home, PhysicalHome, Prefix : String;
    Begin
      Result   := Current;
      Physical := PhysicalDirectory(Current);
      If Physical = '' Then
        Exit;
      Ancestor := ExcludeTrailingPathDelimiter(Previous);
      While Ancestor <> '' Do
        Begin
          Resolved := PhysicalDirectory(Ancestor);
          Prefix   := IncludeTrailingPathDelimiter(Resolved);
          If (Resolved <> '') And (SameText(Physical, Resolved) Or
          SameText(Copy(Physical, 1, Length(Prefix)), Prefix)) Then
            Begin
              Candidate := ExcludeTrailingPathDelimiter(Ancestor) + Copy(Physical, Length(Resolved) + 1, MaxInt);
              If DirectoryExists(Candidate) Then
                Result := Candidate;
              Break;
            End;
          Candidate := ExtractFileDir(Ancestor);
          If SameText(Candidate, Ancestor) Then
            Break;
          Ancestor := Candidate;
        End;
      Ancestor := ExcludeTrailingPathDelimiter(GetEnvironmentVariable('USERPROFILE'));
      If Ancestor = '' Then
        Exit;
      For Home In TArray<String>.Create(TPath.Combine(Ancestor, 'Documents'), TPath.Combine(Ancestor, 'Desktop'),
      TPath.Combine(Ancestor, 'Downloads'), TPath.Combine(Ancestor, 'Pictures'), TPath.Combine(Ancestor, 'Music'),
      TPath.Combine(Ancestor, 'Videos'), Ancestor) Do
        Begin
          PhysicalHome := PhysicalDirectory(Home);
          Prefix       := IncludeTrailingPathDelimiter(PhysicalHome);
          If (PhysicalHome <> '') And Not SameText(Home, PhysicalHome) And
          (SameText(Result, PhysicalHome) Or SameText(Copy(Result, 1, Length(Prefix)), Prefix)) Then
            Begin
              Candidate := Home + Copy(Result, Length(PhysicalHome) + 1, MaxInt);
              If DirectoryExists(Candidate) Then
                Exit(Candidate);
            End;
        End;
    End;

  Procedure TTerminalSession.SetCustomColors(Foreground, Background : Integer);
    Begin
      If (Foreground < -1) Or (Foreground > $FFFFFF) Or (Background < -1) Or (Background > $FFFFFF) Then
        Raise EArgumentOutOfRangeException.Create('Terminal color');
      fCustomForeground := Foreground;
      fCustomBackground := Background;
    End;

  Constructor TTerminalSession.Create(Const Profile : TShellProfile; Const Directory : String; Settings : TGuakeSettings; Elevated : Boolean);
    Var
      Env   : TStringList;
      Limit : Integer;
      Sdk   : String;
    Begin
      Inherited Create;
      SetCustomColors( -1, -1);
      fSettings  := Settings;
      fId        := NewId;
      fProfile   := Profile;
      fElevated  := Elevated;
      fDirectory := Directory;
      If fDirectory = '' Then
        fDirectory := GetEnvironmentVariable('USERPROFILE');
      If fDirectory = '' Then
        fDirectory := GetCurrentDir;
      If Profile.Kind In [gsBash, gsZsh] Then
        fDirectory := LogicalShellDirectory(fDirectory, fDirectory);
      Limit        := Settings.General.HistorySize;
      If Settings.General.InfiniteHistory Then
        Limit := -1;
      fBuffer := TTerminalBuffer.Create(80, 24, Limit);
      Env     := TStringList.Create;
      Try
        Env.Values['PATH'] := ExtractFileDir(ParamStr(0)) + ';' + GetEnvironmentVariable('PATH');
        If Profile.Kind In [gsBash, gsZsh] Then
          Begin
            Sdk := Profile.GitSdkRoot;
            If Sdk = '' Then
              Sdk                         := TPath.GetFullPath(TPath.Combine(ExtractFileDir(Profile.Executable), '..\..'));
            Env.Values['MSYSTEM']         := 'MINGW64';
            Env.Values['GIT_SDK_ROOT']    := Sdk;
            Env.Values['TERM']            := 'xterm-256color';
            Env.Values['COLORTERM']       := 'truecolor';
            Env.Values['CHERE_INVOKING']  := '1';
            Env.Values['PATH']            := TPath.Combine(Sdk, 'usr\bin') + ';' + TPath.Combine(Sdk, 'mingw64\bin') + ';' + Env.Values['PATH'];
            Env.Values['MSYS2_PATH_TYPE'] := 'inherit';
          End;
        If Elevated Then
          fPty := TElevatedConPtySession.Create(Profile.Executable, Profile.Arguments, fDirectory, 80, 24, Env)
        Else
          fPty := TConPtySession.Create(Profile.Executable, Profile.Arguments, fDirectory, 80, 24, Env);
      Finally
        Env.Free;
      End;
    End;

  Destructor TTerminalSession.Destroy;
    Begin
      fPty.Free;
      fBuffer.Free;
      Inherited;
    End;

/// <summary>Odbiera dane sesji i przetwarza odpowiedzi oraz stan modelu.</summary>
/// <returns>True po zmianie wymagającej odświeżenia.</returns>

  Function TTerminalSession.Poll : Boolean;
    Var
      Bytes               : TBytes;
      Response, URI, Path : String;
      p                   : Integer;
    Begin
      Bytes  := fPty.ReadAvailable;
      Result := Length(Bytes) > 0;
      If Result Then
        fBuffer.Feed(Bytes);
      Response := fBuffer.TakeResponses;
      If (Response <> '') And fPty.Running Then
        fPty.SendText(Response);
      fReportedError := fPty.ErrorText;
      If Not fPty.Running And Not fExited Then
        Begin
          fExitCode := fPty.ExitCode;
          fPty.CompleteOutput;
          fBuffer.Feed(fPty.ReadAvailable);
          fExited := True;
          Result  := True;
        End;
      URI := fBuffer.DirectoryURI;
      If (Copy(URI, 1, 7) = 'file://') And (URI <> fLastDirectoryURI) Then
        Begin
          fLastDirectoryURI := URI;
          Path              := Copy(URI, 8, MaxInt);
          p                 := Pos('/', Path);
          If p > 0 Then
            Path := Copy(Path, p + 1, MaxInt);
          Path   := TNetEncoding.URL.Decode(StringReplace(Path, '+', '%2B', [rfReplaceAll]));
          If (Length(Path) > 2) And (Path[1] = '/') And (Path[3] = ':') Then
            Delete(Path, 1, 1);
          Path := StringReplace(Path, '/', '\', [rfReplaceAll]);
          If fElevated Or DirectoryExists(Path) Then
            If fProfile.Kind In [gsBash, gsZsh] Then
              fDirectory := LogicalShellDirectory(Path, fDirectory)
            Else
              fDirectory := Path;
        End;
    End;

  Function TTerminalSession.GetDirectory : String;
    Var
      Current : String;
    Begin
      If (fPty <> Nil) And Not fExited And ((fProfile.Kind <> gsPowerShell) Or (fBuffer.DirectoryURI = '')) Then
        Begin
          Current := fPty.CurrentDirectory(fProfile.Kind = gsZsh);
          If (Current <> '') And (fElevated Or DirectoryExists(Current)) Then
            If Not SameText(Current, fNativeDirectory) Then
              Begin
                If fProfile.Kind In [gsBash, gsZsh] Then
                  fDirectory := LogicalShellDirectory(Current, fDirectory)
                Else
                  fDirectory     := Current;
                fNativeDirectory := Current;
              End;
        End;
      Result := fDirectory;
    End;

  Procedure TTerminalSession.Resize(Columns, Rows : Integer);
    Begin
      If (Columns = fBuffer.Columns) And (Rows = fBuffer.Rows) Then
        Exit;
      fPty.Resize(Columns, Rows);
      fBuffer.Resize(Columns, Rows);
    End;

  Procedure TTerminalSession.SendText(Const Value : String);
    Begin
      fPty.SendText(Value);
    End;

  Function TTerminalSession.TakeBell : Boolean;
    Begin
      Result    := fBuffer.BellCount <> fLastBell;
      fLastBell := fBuffer.BellCount;
    End;

  Function TTerminalSession.GetTitle : String;
    Begin
      If fSettings.General.LoadGuakeYml Then
        Begin
          If (fProjectDirectory <> fDirectory) Or (GetTickCount64 >= fProjectNextCheck) Then
            Begin
              fProjectDirectory := fDirectory;
              fProjectNextCheck := GetTickCount64 + 1000;
              fProjectTitle     := ReadProjectTitle(fDirectory);
            End;
        End
      Else
        fProjectTitle := '';

      If fName <> '' Then
        Result := fName
      Else If fProjectTitle <> '' Then
        Result := fProjectTitle
      Else If fBuffer.Title <> '' Then
        Result := fBuffer.Title
      Else
        Result := ChangeFileExt(ExtractFileName(fProfile.Executable), '');
      If fExited Then
        Result := Result + Format(' [exit %d]', [fExitCode]);
    End;

  Constructor TTerminalNode.Create(Session : TTerminalSession);
    Begin
      Inherited Create;
      Self.Session := Session;
      Ratio        := 50;
    End;

  Destructor TTerminalNode.Destroy;
    Begin
      First.Free;
      Second.Free;
      Session.Free;
      Inherited;
    End;

  Function TTerminalNode.FirstLeaf : TTerminalNode;
    Begin
      If Kind = tnTerminal Then
        Result := Self
      Else
        Result := First.FirstLeaf;
    End;

  Procedure TTerminalNode.Collect(List : TList<TTerminalSession>);
    Begin
      If Kind = tnTerminal Then
        List.Add(Session)
      Else
        Begin
          First.Collect(List);
          Second.Collect(List);
        End;
    End;

  Destructor TTerminalTab.Destroy;
    Begin
      Root.Free;
      Inherited;
    End;

  Function TTerminalTab.Title : String;
    Begin
      If Name <> '' Then
        Result := Name
      Else
        Result := Root.FirstLeaf.Session.Title;
      If (Active <> Nil) And Active.Session.Elevated Then
        Result := Result + ' [Administrator]';
    End;

  Constructor TTerminalController.Create(Settings : TGuakeSettings);
    Begin
      Inherited Create;
      If Settings = Nil Then
        Raise EArgumentNilException.Create('Settings');
      fSettings    := Settings;
      fTabs        := TObjectList<TTerminalTab>.Create(True);
      fActiveIndex := -1;
    End;

  Destructor TTerminalController.Destroy;
    Begin
      fTabs.Free;
      Inherited;
    End;

  Procedure TTerminalController.Changed;
    Begin
      If Assigned(fOnChanged) Then
        fOnChanged(Self);
    End;

  Function TTerminalController.GetCount : Integer;
    Begin
      Result := fTabs.Count;
    End;

  Function TTerminalController.GetTab(Index : Integer) : TTerminalTab;
    Begin
      Result := fTabs[Index];
    End;

  Function TTerminalController.GetActiveTab : TTerminalTab;
    Begin
      If (fActiveIndex >= 0) And (fActiveIndex < Count) Then
        Result := fTabs[fActiveIndex]
      Else
        Result := Nil;
    End;

  Function TTerminalController.GetActiveSession : TTerminalSession;
    Begin
      If ActiveTab <> Nil Then
        Result := ActiveTab.Active.Session
      Else
        Result := Nil;
    End;

  Function TTerminalController.DefaultProfile : TShellProfile;
    Var
      Value : String;
      Kind  : TGuakeShell;
    Begin
      Value := fSettings.General.DefaultShell;
      Kind  := gsPowerShell;
      If SameText(Value, 'cmd') Then
        Kind := gsCmd
      Else If SameText(Value, 'bash') Then
        Kind := gsBash
      Else If SameText(Value, 'zsh') Then
        Kind := gsZsh;
      Result := TShellProfile.Resolve(Kind, fSettings.ReadString('windows', 'git-sdk-root', 'C:\git-sdk-64'));
      If (Value <> '') And Not SameText(Value, 'powershell') And Not SameText(Value, 'cmd') And Not SameText(Value, 'bash') And Not SameText(Value, 'zsh') Then
        Begin
          Result.Executable := Value;
          If SameText(ExtractFileName(Value), 'bash.exe') Then
            Result.Kind := gsBash
          Else If SameText(ExtractFileName(Value), 'zsh.exe') Or SameText(ExtractFileName(Value), 'git-zsh.exe') Then
            Result := TShellProfile.Resolve(gsZsh, fSettings.ReadString('windows', 'git-sdk-root', 'C:\git-sdk-64'))
          Else If SameText(ExtractFileName(Value), 'cmd.exe') Then
            Result.Kind := gsCmd
          Else
            Result.Kind := gsPowerShell;
          Case Result.Kind Of
            gsCmd        : Result.Arguments := '/D';
            gsPowerShell : Result.Arguments := '-NoLogo';
          End;
        End;
      Case Result.Kind Of
        gsBash :
          If fSettings.General.UseLoginShell Then
            Result.Arguments := '--login -i'
          Else
            Result.Arguments := '-i';
        gsZsh :
          If fSettings.General.UseLoginShell Then
            Result.Arguments := '--nomintty --git-sdk-root ' + QuoteProcessArgument(fSettings.ReadString('windows', 'git-sdk-root', 'C:\git-sdk-64')) + ' --login -i'
          Else
            Result.Arguments := '--nomintty --git-sdk-root ' + QuoteProcessArgument(fSettings.ReadString('windows', 'git-sdk-root', 'C:\git-sdk-64')) + ' -i';
      End;
    End;

  Function TTerminalController.NewTab(Const Directory, Shell : String; Elevated : Boolean) : TTerminalTab;
    Var
      Profile  : TShellProfile;
      Session  : TTerminalSession;
      Target   : String;
      InsertAt : Integer;
    Begin
      Profile := DefaultProfile;
      If Shell <> '' Then
        Begin
          If SameText(Shell, 'cmd') Then
            Profile := TShellProfile.Resolve(gsCmd, fSettings.ReadString('windows', 'git-sdk-root', 'C:\git-sdk-64'))
          Else If SameText(Shell, 'powershell') Then
            Profile := TShellProfile.Resolve(gsPowerShell, fSettings.ReadString('windows', 'git-sdk-root', 'C:\git-sdk-64'))
          Else If SameText(Shell, 'bash') Then
            Profile := TShellProfile.Resolve(gsBash, fSettings.ReadString('windows', 'git-sdk-root', 'C:\git-sdk-64'))
          Else If SameText(Shell, 'zsh') Then
            Profile := TShellProfile.Resolve(gsZsh, fSettings.ReadString('windows', 'git-sdk-root', 'C:\git-sdk-64'))
          Else
            Begin
              Profile.Executable := Shell;
              Profile.Arguments  := '';
            End;
        End;
      Case Profile.Kind Of
        gsBash :
          If fSettings.General.UseLoginShell Then
            Profile.Arguments := '--login -i'
          Else
            Profile.Arguments := '-i';
        gsZsh :
          If fSettings.General.UseLoginShell Then
            Profile.Arguments := '--nomintty --git-sdk-root ' + QuoteProcessArgument(fSettings.ReadString('windows', 'git-sdk-root', 'C:\git-sdk-64')) + ' --login -i'
          Else
            Profile.Arguments := '--nomintty --git-sdk-root ' + QuoteProcessArgument(fSettings.ReadString('windows', 'git-sdk-root', 'C:\git-sdk-64')) + ' -i';
      End;
      Target := Directory;
      If (Target = '') And fSettings.General.OpenTabCwd And (ActiveSession <> Nil) Then
        Target := ActiveSession.Directory;
      Session  := TTerminalSession.Create(Profile, Target, fSettings, Elevated);
      Result   := TTerminalTab.Create;
      Try
        Result.ActivityIgnoreUntil := GetTickCount64 + UInt64(Round(fSettings.General.TabActivityNewTabGrace * 1000));
        Result.Id                  := NewId;
        Result.Root                := TTerminalNode.Create(Session);
        Session                    := Nil;
        Result.Active              := Result.Root;
        InsertAt                   := Count;
        If fSettings.General.NewTabAfter And (fActiveIndex >= 0) Then
          InsertAt := fActiveIndex + 1;
        fTabs.Insert(InsertAt, Result);
        ActivateTab(InsertAt);
      Except
        Result.Free;
        Session.Free;
        Raise;
      End;
      Changed;
    End;

  Procedure TTerminalController.ActivateTab(Index : Integer);
    Begin
      If (fActiveIndex >= 0) And (fActiveIndex < Count) And (fActiveIndex <> Index) Then
        fTabs[fActiveIndex].ActivityIgnoreUntil := Max(fTabs[fActiveIndex].ActivityIgnoreUntil,
        GetTickCount64 + UInt64(Round(fSettings.General.TabActivityFocusLossGrace * 1000)));
      fActiveIndex := Index;
      If (Index >= 0) And (Index < Count) Then
        fTabs[Index].HasActivity := False;
    End;

  Function TTerminalController.ColorSessions(Scope : TTerminalColorScope) : TArray<TTerminalSession>;
    Var
      List : TList<TTerminalSession>;
    Begin
      If Scope = tcsAll Then
        Exit(Sessions);
      List := TList<TTerminalSession>.Create;
      Try
        If Scope = tcsTerminal Then
          Begin
            If ActiveSession <> Nil Then
              List.Add(ActiveSession);
          End
        Else If ActiveTab <> Nil Then
          ActiveTab.Root.Collect(List);
        Result := List.ToArray;
      Finally
        List.Free;
      End;
    End;

  Procedure TTerminalController.SetColor(Foreground : Boolean; Color : Integer; Scope : TTerminalColorScope);
    Var
      Session : TTerminalSession;
    Begin
      If (Color < 0) Or (Color > $FFFFFF) Then
        Raise EArgumentOutOfRangeException.Create('Terminal color');
      For Session In ColorSessions(Scope) Do
        If Foreground Then
          Session.SetCustomColors(Color, Session.CustomBackground)
        Else
          Session.SetCustomColors(Session.CustomForeground, Color);
      Changed;
    End;

  Procedure TTerminalController.ResetColors(Scope : TTerminalColorScope);
    Var
      Session : TTerminalSession;
    Begin
      For Session In ColorSessions(Scope) Do
        Session.SetCustomColors( -1, -1);
      Changed;
    End;

  Procedure TTerminalController.SelectTab(Index : Integer);
    Begin
      If (Index < 0) Or (Index >= Count) Then
        Raise EArgumentOutOfRangeException.Create('Tab index');
      ActivateTab(Index);
      Changed;
    End;

  Procedure TTerminalController.CloseTab(Index : Integer);
    Begin
      If (Index < 0) Or (Index >= Count) Then
        Raise EArgumentOutOfRangeException.Create('Tab index');
      fTabs.Delete(Index);
      If Index < fActiveIndex Then
        Dec(fActiveIndex);
      fActiveIndex := Min(fActiveIndex, Count - 1);
      If ActiveTab <> Nil Then
        ActiveTab.HasActivity := False;
      Changed;
    End;

  Procedure TTerminalController.MoveTab(FromIndex, ToIndex : Integer);
    Var
      Active : TTerminalTab;
    Begin
      If (FromIndex < 0) Or (FromIndex >= Count) Or (ToIndex < 0) Or (ToIndex >= Count) Then
        Raise EArgumentOutOfRangeException.Create('Tab index');
      Active := ActiveTab;
      fTabs.Move(FromIndex, ToIndex);
      fActiveIndex := fTabs.IndexOf(Active);
      Changed;
    End;

  Procedure TTerminalController.Split(Vertical : Boolean; Const Directory : String);
    Var
      Session               : TTerminalSession;
      NewNode, Leaf, Parent : TTerminalNode;
      Target                : String;
    Begin
      If ActiveTab = Nil Then
        Begin
          NewTab(Directory);
          Exit;
        End;
      Target := Directory;
      If Target = '' Then
        Target := ActiveSession.Directory;
      Session  := TTerminalSession.Create(ActiveSession.Profile, Target, fSettings);
      Leaf     := ActiveTab.Active;
      Parent   := Leaf.Parent;
      Try
        NewNode := TTerminalNode.Create(Nil);
      Except
        Session.Free;
        Raise;
      End;
      Try
        NewNode.Second := TTerminalNode.Create(Session);
      Except
        Session.Free;
        NewNode.Free;
        Raise;
      End;
      If Vertical Then
        NewNode.Kind := tnVertical
      Else
        NewNode.Kind        := tnHorizontal;
      NewNode.Parent        := Parent;
      NewNode.First         := Leaf;
      Leaf.Parent           := NewNode;
      NewNode.Second.Parent := NewNode;
      If Parent = Nil Then
        ActiveTab.Root := NewNode
      Else If Parent.First = Leaf Then
        Parent.First := NewNode
      Else
        Parent.Second  := NewNode;
      ActiveTab.Active := NewNode.Second;
      Changed;
    End;

  Procedure TTerminalController.CloseTerminal;
    Var
      Leaf, Parent, Sibling, Grand : TTerminalNode;
    Begin
      If ActiveTab = Nil Then
        Exit;
      Leaf   := ActiveTab.Active;
      Parent := Leaf.Parent;
      If Parent = Nil Then
        Begin
          CloseTab(fActiveIndex);
          Exit;
        End;
      Grand := Parent.Parent;
      If Parent.First = Leaf Then
        Sibling := Parent.Second
      Else
        Sibling      := Parent.First;
      Sibling.Parent := Grand;
      If Grand = Nil Then
        ActiveTab.Root := Sibling
      Else If Grand.First = Parent Then
        Grand.First := Sibling
      Else
        Grand.Second   := Sibling;
      ActiveTab.Active := Sibling.FirstLeaf;
      Parent.First     := Nil;
      Parent.Second    := Nil;
      Parent.Free;
      Leaf.Free;
      Changed;
    End;

  Procedure TTerminalController.FocusSession(Session : TTerminalSession);

      Function Find(Node : TTerminalNode) : TTerminalNode;
        Begin
          Result := Nil;
          If Node.Kind = tnTerminal Then
            Begin
              If Node.Session = Session Then
                Result := Node;
            End
          Else
            Begin
              Result := Find(Node.First);
              If Result = Nil Then
                Result := Find(Node.Second);
            End;
        End;
    Var
      i    : Integer;
      Node : TTerminalNode;

    Begin
      For i := 0 To Count - 1 Do
        Begin
          Node := Find(Tabs[i].Root);
          If Node <> Nil Then
            Begin
              fActiveIndex   := i;
              Tabs[i].Active := Node;
              Exit;
            End;
        End;
    End;

  Function TTerminalController.FocusDirection(DX, DY : Integer) : Boolean;
    Var
      Rectangles                            : TDictionary<TTerminalNode, TRect>;
      Node, Best                            : TTerminalNode;
      Source, Target                        : TRect;
      x, y, TX, TY, Forward, Cross, Overlap : Integer;
      Score, BestScore                      : Int64;

      Procedure Collect(Node : TTerminalNode; Bounds : TRect);
        Var
          a, b : TRect;
          Cut  : Integer;
        Begin
          If Node.Kind = tnTerminal Then
            Begin
              Rectangles.Add(Node, Bounds);
              Exit;
            End;
          a := Bounds;
          b := Bounds;
          If Node.Kind = tnVertical Then
            Begin
              Cut     := Bounds.Left + (Bounds.Right - Bounds.Left) * Node.Ratio Div 100;
              a.Right := Cut;
              b.Left  := Cut;
            End
          Else
            Begin
              Cut      := Bounds.Top + (Bounds.Bottom - Bounds.Top) * Node.Ratio Div 100;
              a.Bottom := Cut;
              b.Top    := Cut;
            End;
          Collect(Node.First, a);
          Collect(Node.Second, b);
        End;

    Begin
      Result := False;
      If (ActiveTab = Nil) Or (Abs(DX) + Abs(DY) <> 1) Then
        Exit;
      Rectangles := TDictionary<TTerminalNode, TRect>.Create;
      Try
        Collect(ActiveTab.Root, Rect(0, 0, 10000, 10000));
        Source    := Rectangles[ActiveTab.Active];
        x         := (Source.Left + Source.Right) Div 2;
        y         := (Source.Top + Source.Bottom) Div 2;
        Best      := Nil;
        BestScore := High(Int64);
        For Node In Rectangles.Keys Do
          Begin
            If Node = ActiveTab.Active Then
              Continue;
            Target  := Rectangles[Node];
            TX      := (Target.Left + Target.Right) Div 2;
            TY      := (Target.Top + Target.Bottom) Div 2;
            Forward := (TX - x) * DX + (TY - y) * DY;
            If Forward <= 0 Then
              Continue;
            Cross := Abs((TX - x) * DY + (TY - y) * DX);
            If DX <> 0 Then
              Overlap := Min(Source.Bottom, Target.Bottom) - Max(Source.Top, Target.Top)
            Else
              Overlap := Min(Source.Right, Target.Right) - Max(Source.Left, Target.Left);
            Score     := Int64(Forward) * 10000 + Cross;
            If Overlap <= 0 Then
              Inc(Score, Int64(1000000000));
            If Score < BestScore Then
              Begin
                BestScore := Score;
                Best      := Node;
              End;
          End;
        If Best <> Nil Then
          Begin
            ActiveTab.Active := Best;
            Result           := True;
          End;
      Finally
        Rectangles.Free;
      End;
    End;

  Function TTerminalController.MoveSplit(DX, DY : Integer) : Boolean;
    Var
      Node  : TTerminalNode;
      Kind  : TTerminalNodeKind;
      Ratio : Integer;
    Begin
      Result := False;
      If (ActiveTab = Nil) Or (Abs(DX) + Abs(DY) <> 1) Then
        Exit;
      If DX <> 0 Then
        Kind := tnVertical
      Else
        Kind := tnHorizontal;
      Node   := ActiveTab.Active.Parent;
      While (Node <> Nil) And (Node.Kind <> Kind) Do
        Node := Node.Parent;
      If Node = Nil Then
        Exit;
      Ratio := EnsureRange(Node.Ratio + 5 * (DX + DY), 10, 90);
      If Ratio = Node.Ratio Then
        Exit;
      Node.Ratio := Ratio;
      Changed;
      Result := True;
    End;

/// <summary>Serializuje układ kart do JSON v1 albo JSON v2 z tekstem terminali.</summary>
/// <param name="IncludeText">True zapisuje także tekst dostępnego przewijania i ekranu głównego.</param>
/// <returns>Opis bez pamięci procesów, opcjonalnie z tekstem terminali.</returns>
/// <exception cref="EArgumentException">Opis przekracza 64 MiB po zakodowaniu do UTF-8.</exception>

  Function TTerminalController.SessionState(IncludeText : Boolean) : String;
    Var
      Root, Item : TJSONObject;
      TabsArray  : TJSONArray;
      Tab        : TTerminalTab;

      Function NodeValue(Node : TTerminalNode) : TJSONObject;
        Var
          Profile : TShellProfile;
        Begin
          Result := TJSONObject.Create;
          Try
            Result.AddPair('kind', TJSONNumber.Create(Ord(Node.Kind)));
            Result.AddPair('ratio', TJSONNumber.Create(Node.Ratio));
            If Node.Kind = tnTerminal Then
              Begin
                Node.Session.Poll;
                Profile := Node.Session.Profile;
                Result.AddPair('id', Node.Session.Id);
                Result.AddPair('directory', Node.Session.Directory);
                Result.AddPair('title', Node.Session.CustomTitle);
                Result.AddPair('custom-foreground', TJSONNumber.Create(Node.Session.CustomForeground));
                Result.AddPair('custom-background', TJSONNumber.Create(Node.Session.CustomBackground));
                Result.AddPair('shell', TJSONNumber.Create(Ord(Profile.Kind)));
                Result.AddPair('executable', Profile.Executable);
                Result.AddPair('arguments', Profile.Arguments);
                Result.AddPair('git-sdk-root', Profile.GitSdkRoot);
                If Node.Session.Elevated Then
                  Result.AddPair('elevated', TJSONBool.Create(True));
                If IncludeText Then
                  Result.AddPair('text', Node.Session.Buffer.SavedText);
              End
            Else
              Begin
                Result.AddPair('first', NodeValue(Node.First));
                Result.AddPair('second', NodeValue(Node.Second));
              End;
          Except
            Result.Free;
            Raise;
          End;
        End;

    Begin
      Root := TJSONObject.Create;
      Try
        If IncludeText Then
          Root.AddPair('version', TJSONNumber.Create(2))
        Else
          Root.AddPair('version', TJSONNumber.Create(1));
        Root.AddPair('active-tab', TJSONNumber.Create(fActiveIndex));
        TabsArray := TJSONArray.Create;
        Root.AddPair('tabs', TabsArray);
        For Tab In fTabs Do
          Begin
            Item := TJSONObject.Create;
            TabsArray.AddElement(Item);
            Item.AddPair('id', Tab.Id);
            Item.AddPair('name', Tab.Name);
            Item.AddPair('active-session', Tab.Active.Session.Id);
            Item.AddPair('root', NodeValue(Tab.Root));
          End;
        Result := Root.ToJSON;
        If TEncoding.UTF8.GetByteCount(Result) > 64 * 1024 * 1024 Then
          Raise EArgumentException.Create('Session file exceeds 64 MiB');
      Finally
        Root.Free;
      End;
    End;

/// <summary>Tworzy procesy z JSON przed transakcyjnym zastąpieniem kart.</summary>
/// <param name="Value">Opis sesji JSON v1 lub v2 do 64 MiB w UTF-8; błędny opis nie zastępuje istniejących kart.</param>
/// <exception cref="EArgumentException">JSON ma niewłaściwą wersję, błędne pola lub geometrię albo przekracza limity wielkości i liczby kart lub paneli.</exception>
/// <remarks>Błędy tworzenia procesów ConPTY są przekazywane wywołującemu; dotychczasowe karty pozostają własnością kontrolera.</remarks>

  Procedure TTerminalController.RestoreState(Const Value : String);
    Var
      Root                : TJSONValue;
      Obj, Item           : TJSONObject;
      ArrayValue          : TJSONArray;
      NewTabs, OldTabs    : TObjectList<TTerminalTab>;
      Tab                 : TTerminalTab;
      Entry               : TJSONValue;
      ActiveIndex, Leaves : Integer;

      Function Field(Obj : TJSONObject; Const Name : String) : String;
        Var
          Value : TJSONValue;
        Begin
          Value := Obj.GetValue(Name);
          If Value = Nil Then
            Raise EArgumentException.Create('Missing session field: ' + Name);
          Result := Value.Value;
        End;

      Function ReadNode(Value : TJSONValue; Parent : TTerminalNode; Depth : Integer; Const ActiveId : String; Var Active : TTerminalNode) : TTerminalNode;
        Var
          Obj                    : TJSONObject;
          Kind, Shell, Ratio     : Integer;
          Foreground, Background : Integer;
          Profile                : TShellProfile;
          Session                : TTerminalSession;
        Begin
          If (Depth > 64) Or Not(Value Is TJSONObject) Then
            Raise EArgumentException.Create('Invalid session tree');
          Obj   := TJSONObject(Value);
          Kind  := StrToInt(Field(Obj, 'kind'));
          Ratio := StrToInt(Field(Obj, 'ratio'));
          If (Kind < Ord(Low(TTerminalNodeKind))) Or (Kind > Ord(High(TTerminalNodeKind))) Or (Ratio < 10) Or (Ratio > 90) Then
            Raise EArgumentException.Create('Invalid split geometry');
          Result := TTerminalNode.Create(Nil);
          Try
            Result.Parent := Parent;
            Result.Kind   := TTerminalNodeKind(Kind);
            Result.Ratio  := Ratio;
            If Result.Kind = tnTerminal Then
              Begin
                Inc(Leaves);
                If Leaves > 128 Then
                  Raise EArgumentException.Create('Too many session panes');
                Shell := StrToInt(Field(Obj, 'shell'));
                If (Shell < Ord(Low(TGuakeShell))) Or (Shell > Ord(High(TGuakeShell))) Then
                  Raise EArgumentException.Create('Invalid shell');
                Profile := TShellProfile.Resolve(TGuakeShell(Shell), Field(Obj, 'git-sdk-root'));
                // Built-in launchers are resolved relative to this installation. Preserve custom shell paths.
                If Not SameText(ExtractFileName(Field(Obj, 'executable')), ExtractFileName(Profile.Executable)) Then
                  Profile.Executable := Field(Obj, 'executable');
                Profile.Arguments    := Field(Obj, 'arguments');
                If (Profile.Kind = gsPowerShell) And SameText(Trim(Profile.Arguments), '-NoLogo') Then
                  Profile.Arguments := TShellProfile.Resolve(gsPowerShell).Arguments;
                Session             := TTerminalSession.Create(Profile, Field(Obj, 'directory'), fSettings,
                (Obj.GetValue('elevated') <> Nil) And (Field(Obj, 'elevated') = 'true'));
                Result.Session      := Session;
                Session.fId         := Field(Obj, 'id');
                Session.CustomTitle := Field(Obj, 'title');
                Foreground          := -1;
                Background          := -1;
                If Obj.GetValue('custom-foreground') <> Nil Then
                  Foreground := StrToInt(Field(Obj, 'custom-foreground'));
                If Obj.GetValue('custom-background') <> Nil Then
                  Background := StrToInt(Field(Obj, 'custom-background'));
                Session.SetCustomColors(Foreground, Background);
                If Obj.GetValue('text') <> Nil Then
                  Begin
                    If Not(Obj.GetValue('text') Is TJSONString) Then
                      Raise EArgumentException.Create('Invalid terminal text');
                    Session.Buffer.RestoreScrollback(Field(Obj, 'text'));
                  End;
                If Session.Id = ActiveId Then
                  Active := Result;
              End
            Else
              Begin
                Result.First  := ReadNode(Obj.GetValue('first'), Result, Depth + 1, ActiveId, Active);
                Result.Second := ReadNode(Obj.GetValue('second'), Result, Depth + 1, ActiveId, Active);
              End;
          Except
            Result.Free;
            Raise;
          End;
        End;

    Begin
      If TEncoding.UTF8.GetByteCount(Value) > 64 * 1024 * 1024 Then
        Raise EArgumentException.Create('Session file exceeds 64 MiB');
      Root    := TJSONObject.ParseJSONValue(Value);
      NewTabs := TObjectList<TTerminalTab>.Create(True);
      Try
        If Not(Root Is TJSONObject) Then
          Raise EArgumentException.Create('Invalid session JSON');
        Obj := TJSONObject(Root);
        If (Field(Obj, 'version') <> '1') And (Field(Obj, 'version') <> '2') Then
          Raise EArgumentException.Create('Unsupported session version');
        If Not(Obj.GetValue('tabs') Is TJSONArray) Then
          Raise EArgumentException.Create('Invalid tabs');
        ArrayValue := TJSONArray(Obj.GetValue('tabs'));
        If ArrayValue.Count > 64 Then
          Raise EArgumentException.Create('Too many tabs');
        ActiveIndex := StrToInt(Field(Obj, 'active-tab'));
        Leaves      := 0;
        If (ArrayValue.Count > 0) And ((ActiveIndex < 0) Or (ActiveIndex >= ArrayValue.Count)) Then
          Raise EArgumentException.Create('Invalid active tab');
        For Entry In ArrayValue Do
          Begin
            If Not(Entry Is TJSONObject) Then
              Raise EArgumentException.Create('Invalid tab');
            Item := TJSONObject(Entry);
            Tab  := TTerminalTab.Create;
            NewTabs.Add(Tab);
            Tab.ActivityIgnoreUntil := GetTickCount64 + UInt64(Round(fSettings.General.TabActivityNewTabGrace * 1000));
            Tab.Id                  := Field(Item, 'id');
            Tab.Name                := Field(Item, 'name');
            Tab.Root                := ReadNode(Item.GetValue('root'), Nil, 0, Field(Item, 'active-session'), Tab.Active);
            If Tab.Active = Nil Then
              Raise EArgumentException.Create('Invalid active session');
          End;
        OldTabs      := fTabs;
        fTabs        := NewTabs;
        NewTabs      := OldTabs;
        fActiveIndex := ActiveIndex;
        Changed;
      Finally
        NewTabs.Free;
        Root.Free;
      End;
    End;

  Procedure TTerminalController.SaveSession(Const FileName : String);
    Var
      Temporary, Text : String;
    Begin
      Text := SessionState(True);
      ForceDirectories(ExtractFilePath(ExpandFileName(FileName)));
      Temporary := FileName + '.' + NewId + '.tmp';
      Try
        TFile.WriteAllText(Temporary, Text, TEncoding.UTF8);
        Win32Check(MoveFileEx(PChar(Temporary), PChar(FileName), MOVEFILE_REPLACE_EXISTING Or MOVEFILE_WRITE_THROUGH));
      Finally
        If TFile.Exists(Temporary) Then
          TFile.Delete(Temporary);
      End;
    End;

  Procedure TTerminalController.LoadSession(Const FileName : String);
    Var
      Stream : TFileStream;
      Text   : TStreamReader;
    Begin
      Stream := TFileStream.Create(FileName, fmOpenRead Or fmShareDenyWrite);
      Try
        If Stream.Size > 64 * 1024 * 1024 Then
          Raise EArgumentException.Create('Session file exceeds 64 MiB');
        Text := TStreamReader.Create(Stream, TEncoding.UTF8, True);
        Try
          RestoreState(Text.ReadToEnd);
        Finally
          Text.Free;
        End;
      Finally
        Stream.Free;
      End;
    End;

  Function TTerminalController.Sessions : TArray<TTerminalSession>;
    Var
      List : TList<TTerminalSession>;
      Tab  : TTerminalTab;
    Begin
      List := TList<TTerminalSession>.Create;
      Try
        For Tab In fTabs Do
          Tab.Root.Collect(List);
        Result := List.ToArray;
      Finally
        List.Free;
      End;
    End;

/// <summary>Odbiera dane sesji i przetwarza odpowiedzi oraz stan modelu.</summary>
/// <returns>True po zmianie wymagającej odświeżenia.</returns>

  Function TTerminalController.Poll : Boolean;
    Var
      Session       : TTerminalSession;
      Tab           : TTerminalTab;
      List          : TList<TTerminalSession>;
      ChangedOutput : Boolean;
    Begin
      Result := False;
      List   := TList<TTerminalSession>.Create;
      Try
        For Tab In fTabs Do
          Begin
            If Not fSettings.General.DisplayTabActivity And Tab.HasActivity Then
              Begin
                Tab.HasActivity := False;
                Result          := True;
              End;
            List.Clear;
            Tab.Root.Collect(List);
            For Session In List Do
              Begin
                ChangedOutput := Session.Poll;
                Result        := Result Or ChangedOutput;
                If ChangedOutput And fSettings.General.DisplayTabActivity And (Tab <> ActiveTab) And
                (GetTickCount64 >= Tab.ActivityIgnoreUntil) Then
                  Tab.HasActivity := True;
              End;
          End;
      Finally
        List.Free;
      End;
    End;

End.
