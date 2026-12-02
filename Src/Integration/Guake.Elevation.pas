{$StackFrames On}
/// <summary>Łączy pojedynczą podniesioną sesję ConPTY z niepodniesionym klientem przez prywatne potoki.</summary>
Unit Guake.Elevation;

Interface

  Uses
    Winapi.Windows, System.SysUtils, System.Classes, Guake.ConPTY;

  Type
    /// <summary>Transport sesji administratora; okno i zwykłe karty nie zmieniają tokenu.</summary>
    /// <remarks>Serwery potoków należą do klienta. Obie strony sprawdzają PID i SID partnera; klient dodatkowo wymaga podniesionego tokenu pomocnika.</remarks>
    /// <threadsafety static="false" instance="false"/>
    TElevatedConPtySession = Class(TConPtySession)
      Private
        /// <summary>Własny potok sterowania rozmiarem, katalogiem i zamknięciem.</summary>
        fControl        : THandle;
        /// <summary>Ostatni katalog zwrócony przez podniesiony proces.</summary>
        fDirectory      : String;
        /// <summary>Termin kolejnego odczytu katalogu w milisekundach GetTickCount64.</summary>
        fDirectoryCheck : UInt64;
        /// <summary>Wysyła pojedyncze żądanie sterujące i odczytuje ograniczoną odpowiedź.</summary>
        /// <param name="Request">Dokument JSON protokołu; nie jest wykonywany jako polecenie powłoki.</param>
        /// <returns>Odpowiedź UTF-8 z potoku.</returns>
        Function Request(Const Request : String) : String;
      Protected
        /// <summary>Uruchamia ten sam EXE jako pomocnik przez czasownik runas i systemowe UAC.</summary>
        /// <param name="Nonce">Losowy identyfikator trzech potoków tej sesji.</param>
        /// <param name="ParentId">PID klienta sprawdzany przez pomocnika.</param>
        /// <returns>Uchwyt procesu pomocnika przejmowany przez transport.</returns>
        /// <exception cref="EAbort">Użytkownik odrzucił UAC.</exception>
        /// <exception cref="EOSError">ShellExecuteEx nie uruchomił pomocnika.</exception>
        Function LaunchWorker(Const Nonce : String; ParentId : Cardinal) : THandle; Virtual;
        /// <summary>Określa wymaganie podniesionego tokenu partnera.</summary>
        /// <returns>True w produkcji; nadpisanie służy wyłącznie izolowanym pomocnikom testowym.</returns>
        Function RequireElevatedWorker                                   : Boolean; Virtual;
      Public
        /// <summary>Żąda UAC i tworzy proces ConPTY dopiero po uwierzytelnieniu pomocnika.</summary>
        /// <param name="Executable">Program powłoki albo pojedynczego polecenia.</param>
        /// <param name="Arguments">Pełne argumenty Windows zachowane przez klienta.</param>
        /// <param name="Directory">Katalog roboczy nowego procesu.</param>
        /// <param name="Columns">Liczba kolumn w zakresie 1–32767.</param>
        /// <param name="Rows">Liczba wierszy w zakresie 1–32767.</param>
        /// <param name="Environment">Pożyczone nadpisania środowiska; nil przekazuje środowisko klienta.</param>
        /// <exception cref="EAbort">Użytkownik anulował UAC; sesja nie została dodana.</exception>
        /// <exception cref="EOSError">Nie udało się uruchomić lub uwierzytelnić pomocnika albo utworzyć powłoki.</exception>
        /// <param name="ShareConsole">True używa konsoli i przekierowań klienta zamiast nowej pseudokonsoli.</param>
        Constructor Create          (Const Executable, Arguments, Directory : String; Columns, Rows : Integer; Environment : TStrings = Nil; ShareConsole : Boolean = False);
        /// <summary>Zamyka kanał sterowania, sesję i własne uchwyty bez podnoszenia klienta.</summary>
        Destructor  Destroy; Override;
        /// <summary>Zmienia rozmiar pseudokonsoli w procesie administratora.</summary>
        /// <param name="Columns">Nowa liczba kolumn w zakresie 1–32767.</param>
        /// <param name="Rows">Nowa liczba wierszy w zakresie 1–32767.</param>
        Procedure   Resize          (Columns, Rows : Integer); Override;
        /// <summary>Żąda zakończenia pomocnika i jego zadania procesów; wielokrotne wywołanie jest dozwolone.</summary>
        Procedure   Stop; Override;
        /// <summary>Odczytuje katalog z uprawnieniami pomocnika, ograniczając częstotliwość żądań.</summary>
        /// <param name="FindZshChild">True wybiera potomka zsh.exe wrappera.</param>
        /// <returns>Ostatni poprawny katalog albo pusty ciąg przed pierwszym odczytem.</returns>
        Function    CurrentDirectory(FindZshChild : Boolean = False) : String; Override;
    End;

/// <summary>Sprawdza, czy token bieżącego procesu jest podniesiony.</summary>
/// <returns>True dla tokenu administratora po podniesieniu.</returns>

  Function ProcessIsElevated : Boolean;
  /// <summary>Obsługuje wewnętrzny tryb pomocnika przed startem GUI, IPC aplikacji i testów.</summary>
  /// <param name="Arguments">Pełne argumenty po nazwie EXE.</param>
  /// <param name="Code">Kod zakończenia powłoki po obsłużeniu trybu pomocnika.</param>
  /// <param name="RequireElevation">True w aplikacji i sudo; False tylko w EXE pomocnika testowego.</param>
  /// <returns>True po rozpoznaniu wewnętrznego trybu; False dla zwykłego uruchomienia.</returns>
  Function TryRunConPtyWorker(Const Arguments : TArray<String>; Out Code : Integer; RequireElevation : Boolean = True) : Boolean;

Implementation

  Uses
    Winapi.ShellAPI, System.JSON, System.Math, System.SyncObjs, Guake.IPC, Guake.Shells;

  Const
    /// <summary>Maksymalny rozmiar ramki sterującej w bajtach UTF-8.</summary>
    MaxFrame            = 1024 * 1024;
/// <summary>Czas odpowiedzi lokalnego pomocnika w milisekundach.</summary>
    ResponseTimeout     = 10000;
/// <summary>Prawo odczytu ograniczonych informacji o procesie dostępne od Windows Vista.</summary>
    ProcessQueryLimited = $1000;

/// <summary>Konwertuje DACL lokalnego potoku na deskryptor zabezpieczeń WinAPI.</summary>
/// <param name="Text">Pożyczony tekst SDDL zakończony NUL.</param>
/// <param name="Revision">Wersja SDDL; wywołujący przekazuje 1.</param>
/// <param name="Descriptor">Wynikowy deskryptor zwalniany przez LocalFree.</param>
/// <param name="Size">Opcjonalny wskaźnik rozmiaru; nil pomija wynik.</param>
/// <returns>True po konwersji; False udostępnia błąd WinAPI.</returns>

  Function ElevationSDDL(Text : PWideChar; Revision : DWORD; Out Descriptor : Pointer; Size : PDWORD) : BOOL; Stdcall; External 'advapi32.dll' Name 'ConvertStringSecurityDescriptorToSecurityDescriptorW';

  Function ProcessIsElevated : Boolean;
    Var
      Token    : THandle;
      Elevated : Cardinal;
      Size     : Cardinal;
    Begin
      Result := False;
      If Not OpenProcessToken(GetCurrentProcess, TOKEN_QUERY, Token) Then
        Exit;
      Try
        Elevated := 0;
        If GetTokenInformation(Token, TokenElevation, @Elevated, SizeOf(Elevated), Size) Then
          Result := Elevated <> 0;
      Finally
        CloseHandle(Token);
      End;
    End;

/// <summary>Odczytuje SID właściciela procesu bez podszywania się pod klienta potoku.</summary>
/// <param name="Process">Pożyczony uchwyt z prawem odczytu tokenu.</param>
/// <returns>Tekstowy SID porównywany z kontem klienta.</returns>
/// <exception cref="EOSError">Nie można odczytać ani przekonwertować tokenu użytkownika.</exception>

  Function ProcessSID(Process : THandle) : String;
    Var
      Token : THandle;
      Size  : Cardinal;
      Data  : TBytes;
      SID   : PWideChar;
    Begin
      Win32Check(OpenProcessToken(Process, TOKEN_QUERY, Token));
      Try
        GetTokenInformation(Token, TokenUser, Nil, 0, Size);
        SetLength(Data, Size);
        Win32Check(GetTokenInformation(Token, TokenUser, @Data[0], Size, Size));
        Win32Check(ConvertSidToStringSidW(PTokenUser(@Data[0]).User.SID, SID));
        Try
          Result := SID;
        Finally
          LocalFree(HLOCAL(SID));
        End;
      Finally
        CloseHandle(Token);
      End;
    End;

/// <summary>Zwalnia własny uchwyt i zeruje go; ignoruje uchwyty puste oraz INVALID_HANDLE_VALUE.</summary>
/// <param name="Handle">Uchwyt przejmowany do zamknięcia; po wywołaniu zawsze zero.</param>

  Procedure ClosePipe(Var Handle : THandle);
    Begin
      If (Handle <> 0) And (Handle <> INVALID_HANDLE_VALUE) Then
        CloseHandle(Handle);
      Handle := 0;
    End;

/// <summary>Buduje lokalną nazwę pojedynczego kanału sesji.</summary>
/// <param name="Nonce">Losowy identyfikator GUID bez nawiasów.</param>
/// <param name="Suffix">Rola kanału: in, out lub control.</param>
/// <returns>Pełna nazwa potoku w lokalnej przestrzeni WinAPI.</returns>

  Function PipeName(Const Nonce, Suffix : String) : String;
    Begin
      Result := '\\.\pipe\Guake.Elevated.' + Nonce + '.' + Suffix;
    End;

/// <summary>Odczytuje ramkę porcjami bez nieograniczonego oczekiwania na brakujące bajty.</summary>
/// <param name="Pipe">Pożyczony potok sterowania.</param>
/// <param name="Buffer">Bufor wynikowy o pojemności co najmniej Size bajtów.</param>
/// <param name="Size">Dokładna liczba bajtów do odczytu.</param>
/// <exception cref="EOSError">Partner zamknął potok albo przekroczono czas odpowiedzi.</exception>

  Procedure ReadExact(Pipe : THandle; Var Buffer; Size : Cardinal);
    Var
      Offset    : Cardinal;
      Available : Cardinal;
      Count     : Cardinal;
      Deadline  : UInt64;
    Begin
      Offset   := 0;
      Deadline := GetTickCount64 + ResponseTimeout;
      While Offset < Size Do
        Begin
          Win32Check(PeekNamedPipe(Pipe, Nil, 0, Nil, @Available, Nil));
          If Available = 0 Then
            Begin
              If GetTickCount64 >= Deadline Then
                Raise EOSError.Create('Elevated terminal response timed out');
              Sleep(1);
              Continue;
            End;
          Win32Check(ReadFile(Pipe, PByte(NativeUInt(@Buffer) + Offset)^, Min(Available, Size - Offset), Count, Nil));
          If Count = 0 Then
            Raise EOSError.Create('Elevated terminal disconnected');
          Inc(Offset, Count);
        End;
    End;

/// <summary>Wysyła długość i pełny tekst UTF-8 jednej ramki sterującej.</summary>
/// <param name="Pipe">Pożyczony lokalny potok sterowania.</param>
/// <param name="Text">Dokument JSON; maksymalnie 1 MiB UTF-8.</param>
/// <exception cref="EArgumentException">Dokument przekracza limit protokołu.</exception>
/// <exception cref="EOSError">Nie zapisano całej ramki.</exception>

  Procedure WriteFrame(Pipe : THandle; Const Text : String);
    Var
      Bytes : TBytes;
      Frame : TBytes;
      Size  : Cardinal;
      Count : Cardinal;
    Begin
      Bytes := TEncoding.UTF8.GetBytes(Text);
      Size  := Length(Bytes);
      If Size > MaxFrame Then
        Raise EArgumentException.Create('Elevated terminal frame exceeds 1 MiB');
      SetLength(Frame, Size + SizeOf(Size));
      Move(Size, Frame[0], SizeOf(Size));
      If Size > 0 Then
        Move(Bytes[0], Frame[SizeOf(Size)], Size);
      Win32Check(WriteFile(Pipe, Frame[0], Length(Frame), Count, Nil));
      If Count <> Cardinal(Length(Frame)) Then
        Raise EOSError.Create('Incomplete elevated terminal frame');
    End;

/// <summary>Odczytuje ograniczoną ramkę sterowania i dekoduje jej pełne UTF-8.</summary>
/// <param name="Pipe">Pożyczony potok uwierzytelnionego partnera.</param>
/// <returns>Tekst dokumentu bez nagłówka długości.</returns>
/// <exception cref="EArgumentException">Nagłówek deklaruje więcej niż 1 MiB danych.</exception>
/// <exception cref="EOSError">Ramka jest niekompletna albo partner nie odpowiada.</exception>

  Function ReadFrame(Pipe : THandle) : String;
    Var
      Size  : Cardinal;
      Bytes : TBytes;
    Begin
      ReadExact(Pipe, Size, SizeOf(Size));
      If Size > MaxFrame Then
        Raise EArgumentException.Create('Elevated terminal frame exceeds 1 MiB');
      SetLength(Bytes, Size);
      If Size > 0 Then
        ReadExact(Pipe, Bytes[0], Size);
      Result := TEncoding.UTF8.GetString(Bytes);
    End;

/// <summary>Weryfikuje tożsamość końca potoku na podstawie metadanych jądra i tokenu procesu.</summary>
/// <param name="Pipe">Pożyczony połączony potok.</param>
/// <param name="Expected">Oczekiwany PID partnera; nie pochodzi z przesłanej ramki.</param>
/// <param name="Server">True bada właściciela serwera, False proces połączonego klienta.</param>
/// <param name="Elevated">True wymaga także podniesionego tokenu.</param>
/// <exception cref="EOSError">PID, SID albo poziom uprawnień są niezgodne lub ich odczyt jest niemożliwy.</exception>

  Procedure CheckPeer(Pipe : THandle; Expected : Cardinal; Server : Boolean; Elevated : Boolean);
    Var
      Id      : Cardinal;
      Value   : Cardinal;
      Size    : Cardinal;
      Process : THandle;
      Token   : THandle;
    Begin
      If Server Then
        Win32Check(GetNamedPipeServerProcessId(Pipe, Id))
      Else
        Win32Check(GetNamedPipeClientProcessId(Pipe, Id));
      If Id <> Expected Then
        Raise EOSError.Create('Unexpected elevated terminal pipe peer');
      Process := OpenProcess(ProcessQueryLimited, False, Id);
      Win32Check(Process <> 0);
      Try
        If ProcessSID(Process) <> CurrentUserSID Then
          Raise EOSError.Create('Elevated terminal belongs to another user');
        If Elevated Then
          Begin
            Win32Check(OpenProcessToken(Process, TOKEN_QUERY, Token));
            Try
              Value := 0;
              Win32Check(GetTokenInformation(Token, TokenElevation, @Value, SizeOf(Value), Size));
              If Value = 0 Then
                Raise EOSError.Create('Terminal worker was not elevated');
            Finally
              CloseHandle(Token);
            End;
          End;
      Finally
        CloseHandle(Process);
      End;
    End;

/// <summary>Czeka na połączenie klienta przez metadane potoku, bez blokującego ConnectNamedPipe.</summary>
/// <param name="Pipe">Pożyczony serwer potoku utworzony przed uruchomieniem pomocnika.</param>
/// <param name="Process">Pożyczony uchwyt pomocnika pozwalający wykryć jego przedwczesne zakończenie.</param>
/// <exception cref="EOSError">Pomocnik zakończył pracę albo nie połączył się w terminie.</exception>

  Procedure ConnectServer(Pipe, Process : THandle);
    Var
      Deadline : UInt64;
      ClientId : Cardinal;
    Begin
      Deadline := GetTickCount64 + ResponseTimeout;
      Repeat
        ClientId := 0;
        If GetNamedPipeClientProcessId(Pipe, ClientId) And (ClientId <> 0) Then
          Exit;
        If (WaitForSingleObject(Process, 0) <> WAIT_TIMEOUT) Or (GetTickCount64 >= Deadline) Then
          Raise EOSError.Create('Elevated terminal did not connect');
        Sleep(1);
      Until False;
    End;

  Function TElevatedConPtySession.LaunchWorker(Const Nonce : String; ParentId : Cardinal) : THandle;
    Var
      Info       : TShellExecuteInfo;
      Parameters : String;
      Executable : String;
    Begin
      Parameters := '--conpty-worker ' + QuoteProcessArgument(Nonce) + ' ' + UIntToStr(ParentId);
      Executable := ParamStr(0);
      FillChar(Info, SizeOf(Info), 0);
      Info.cbSize       := SizeOf(Info);
      Info.fMask        := SEE_MASK_NOCLOSEPROCESS Or SEE_MASK_NOASYNC Or SEE_MASK_FLAG_NO_UI;
      Info.Wnd          := GetActiveWindow;
      Info.lpVerb       := 'runas';
      Info.lpFile       := PChar(Executable);
      Info.lpParameters := PChar(Parameters);
      Info.nShow        := SW_HIDE;
      If Not ShellExecuteEx(@Info) Then
        Begin
          If GetLastError = ERROR_CANCELLED Then
            Abort;
          RaiseLastOSError;
        End;
      Result := Info.hProcess;
      If Result = 0 Then
        Raise EOSError.Create('UAC did not return a worker process');
    End;

  Function TElevatedConPtySession.RequireElevatedWorker : Boolean;
    Begin
      Result := True;
    End;

  Constructor TElevatedConPtySession.Create(Const Executable, Arguments, Directory : String; Columns, Rows : Integer; Environment : TStrings; ShareConsole : Boolean);
    Var
      Nonce      : String;
      GUID       : TGUID;
      Descriptor : Pointer;
      Security   : TSecurityAttributes;
      Input      : THandle;
      Output     : THandle;
      Control    : THandle;
      Helper     : THandle;
      OwnInput   : THandle;
      OwnOutput  : THandle;
      OwnHelper  : THandle;
      Config     : TJSONObject;
      Reply      : TJSONObject;
      Values     : TJSONArray;
      Env        : TStringList;
      Entry      : PChar;
      Block      : PChar;
      i          : Integer;
      ChildId    : Cardinal;
      HelperId   : Cardinal;
      Mode       : Cardinal;
      Handle     : THandle;
    Begin
      Input      := 0;
      Output     := 0;
      Control    := 0;
      Helper     := 0;
      Descriptor := Nil;
      If (Columns < 1) Or (Rows < 1) Or (Columns > 32767) Or (Rows > 32767) Then
        Raise EArgumentOutOfRangeException.Create('Invalid terminal size');
      CreateGUID(GUID);
      Nonce  := Copy(GUIDToString(GUID), 2, 36);
      Config := TJSONObject.Create;
      Env    := TStringList.Create;
      Try
        Win32Check(ElevationSDDL(PChar('D:P(A;;GA;;;' + CurrentUserSID + ')'), 1, Descriptor, Nil));
        FillChar(Security, SizeOf(Security), 0);
        Security.nLength              := SizeOf(Security);
        Security.lpSecurityDescriptor := Descriptor;
        Input                         := CreateNamedPipe(PChar(PipeName(Nonce, 'in')), PIPE_ACCESS_OUTBOUND Or $00080000,
        PIPE_TYPE_BYTE Or PIPE_WAIT Or $8, 1, 65536, 65536, 0, @Security);
        Output := CreateNamedPipe(PChar(PipeName(Nonce, 'out')), PIPE_ACCESS_INBOUND Or $00080000,
        PIPE_TYPE_BYTE Or PIPE_WAIT Or $8, 1, 65536, 65536, 0, @Security);
        Control := CreateNamedPipe(PChar(PipeName(Nonce, 'control')), PIPE_ACCESS_DUPLEX Or $00080000,
        PIPE_TYPE_BYTE Or PIPE_WAIT Or $8, 1, MaxFrame + 4, MaxFrame + 4, 0, @Security);
        Win32Check((Input <> INVALID_HANDLE_VALUE) And (Output <> INVALID_HANDLE_VALUE) And (Control <> INVALID_HANDLE_VALUE));
        Helper   := LaunchWorker(Nonce, GetCurrentProcessId);
        HelperId := GetProcessId(Helper);
        ConnectServer(Input, Helper);
        ConnectServer(Output, Helper);
        ConnectServer(Control, Helper);
        CheckPeer(Input, HelperId, False, RequireElevatedWorker);
        CheckPeer(Output, HelperId, False, RequireElevatedWorker);
        CheckPeer(Control, HelperId, False, RequireElevatedWorker);
        Config.AddPair('executable', Executable);
        Config.AddPair('arguments', Arguments);
        Config.AddPair('directory', Directory);
        Config.AddPair('columns', TJSONNumber.Create(Columns));
        Config.AddPair('rows', TJSONNumber.Create(Rows));
        Config.AddPair('share-console', TJSONBool.Create(ShareConsole));
        For i := 0 To 2 Do
          Begin
            Handle := GetStdHandle(DWORD(STD_INPUT_HANDLE - i));
            Config.AddPair('std' + IntToStr(i), UIntToStr(NativeUInt(Handle)));
            Config.AddPair('console' + IntToStr(i), TJSONBool.Create(GetConsoleMode(Handle, Mode)));
          End;
        Block := GetEnvironmentStrings;
        Win32Check(Block <> Nil);
        Try
          Entry := Block;
          While Entry^ <> #0 Do
            Begin
              If Entry^ <> '=' Then
                Env.Add(Entry);
              Inc(Entry, Length(Entry) + 1);
            End;
        Finally
          FreeEnvironmentStrings(Block);
        End;
        If Environment <> Nil Then
          For i                              := 0 To Environment.Count - 1 Do
            Env.Values[Environment.Names[i]] := Environment.ValueFromIndex[i];
        Values                               := TJSONArray.Create;
        Config.AddPair('environment', Values);
        For i := 0 To Env.Count - 1 Do
          Values.Add(Env[i]);
        WriteFrame(Control, Config.ToJSON);
        Reply := TJSONObject.ParseJSONValue(ReadFrame(Control)) As TJSONObject;
        Try
          If Reply.GetValue('error') <> Nil Then
            Raise EOSError.Create(Reply.GetValue('error').Value);
          ChildId := StrToInt(Reply.GetValue('pid').Value);
        Finally
          Reply.Free;
        End;
        fControl  := Control;
        Control   := 0;
        OwnInput  := Input;
        Input     := 0;
        OwnOutput := Output;
        Output    := 0;
        OwnHelper := Helper;
        Helper    := 0;
        Inherited CreateTransport(OwnInput, OwnOutput, OwnHelper, ChildId);
        fDirectory := Directory;
      Finally
        ClosePipe(Input);
        ClosePipe(Output);
        ClosePipe(Control);
        ClosePipe(Helper);
        If Descriptor <> Nil Then
          LocalFree(HLOCAL(Descriptor));
        Env.Free;
        Config.Free;
      End;
    End;

  Destructor TElevatedConPtySession.Destroy;
    Begin
      Stop;
      Inherited;
    End;

  Function TElevatedConPtySession.Request(Const Request : String) : String;
    Begin
      If fControl = 0 Then
        Raise EInvalidOpException.Create('Elevated terminal is closed');
      WriteFrame(fControl, Request);
      Result := ReadFrame(fControl);
    End;

  Procedure TElevatedConPtySession.Resize(Columns, Rows : Integer);
    Begin
      If (Columns < 1) Or (Rows < 1) Or (Columns > 32767) Or (Rows > 32767) Then
        Raise EArgumentOutOfRangeException.Create('Invalid terminal size');
      If fControl <> 0 Then
        Request(Format('{"action":"resize","columns":%d,"rows":%d}', [Columns, Rows]));
    End;

  Procedure TElevatedConPtySession.Stop;
    Begin
      If fControl <> 0 Then
        Begin
          Try
            WriteFrame(fControl, '{"action":"stop"}');
          Except
          End;
          ClosePipe(fControl);
        End;
      Inherited;
    End;

  Function TElevatedConPtySession.CurrentDirectory(FindZshChild : Boolean) : String;
    Var
      Reply : TJSONObject;
    Begin
      If (fControl <> 0) And Running And (GetTickCount64 >= fDirectoryCheck) Then
        Begin
          fDirectoryCheck := GetTickCount64 + 250;
          Try
            Reply := TJSONObject.ParseJSONValue(Request('{"action":"directory","zsh":' + LowerCase(BoolToStr(FindZshChild, True)) + '}')) As TJSONObject;
            Try
              fDirectory := Reply.GetValue('directory').Value;
            Finally
              Reply.Free;
            End;
          Except
            On E : EOSError Do
              Begin
              End;
          End;
        End;
      Result := fDirectory;
    End;

/// <summary>Łączy pomocnika z istniejącym serwerem bez przekazywania możliwości impersonacji jego podniesionego tokenu.</summary>
/// <param name="Name">Pełna nazwa jednego z trzech lokalnych potoków.</param>
/// <param name="Access">Wymagany kierunek GENERIC_READ lub GENERIC_WRITE.</param>
/// <returns>Własny uchwyt klienta z poziomem SECURITY_IDENTIFICATION.</returns>
/// <exception cref="EOSError">Nie można otworzyć potoku.</exception>

  Function OpenClient(Const Name : String; Access : Cardinal) : THandle;
    Begin
      Result := CreateFile(PChar(Name), Access, 0, Nil, OPEN_EXISTING,
      SECURITY_SQOS_PRESENT Or SECURITY_IDENTIFICATION, 0);
      Win32Check(Result <> INVALID_HANDLE_VALUE);
    End;

/// <summary>Podłącza pomocnika do konsoli wskazanego klienta.</summary>
/// <param name="ProcessId">PID klienta posiadającego konsolę.</param>
/// <returns>True po podłączeniu; False udostępnia błąd WinAPI.</returns>

  Function AttachClientConsole(ProcessId : DWORD) : BOOL; Stdcall; External 'kernel32.dll' Name 'AttachConsole';

/// <summary>Tworzy zadanie WinAPI zarządzające czasem życia podniesionego polecenia i jego potomków.</summary>
/// <param name="Attributes">Opcjonalne atrybuty zabezpieczeń; nil oznacza brak dziedziczenia uchwytu.</param>
/// <param name="Name">Opcjonalna nazwa; nil tworzy zadanie anonimowe.</param>
/// <returns>Własny uchwyt albo zero przy błędzie WinAPI.</returns>

  Function CreateConsoleJob(Attributes : Pointer; Name : PChar) : THandle; Stdcall; External 'kernel32.dll' Name 'CreateJobObjectW';

/// <summary>Pozostawia obsługę sygnałów konsoli programowi potomnemu zamiast przerywać pośrednika.</summary>
/// <param name="Event">Kod sygnału przekazany przez konsolę Windows.</param>
/// <returns>True zatrzymuje domyślną obsługę wyłącznie w procesie pomocnika.</returns>

  Function IgnoreConsoleControl(Event : DWORD) : BOOL; Stdcall;
    Begin
      Result := True;
    End;

/// <summary>Uruchamia polecenie sudo w konsoli klienta, zachowując osobne przekierowania i kod zakończenia.</summary>
/// <param name="Config">Uwierzytelniona konfiguracja argv, katalogu, środowiska i uchwytów.</param>
/// <param name="ParentId">PID właściciela przekazywanych uchwytów.</param>
/// <param name="Control">Pożyczony potok odpowiedzi i wykrywania rozłączenia.</param>
/// <param name="Env">Pożyczone pełne środowisko procesu potomnego.</param>
/// <returns>Kod polecenia albo ERROR_CANCELLED po utracie klienta.</returns>
/// <exception cref="EOSError">Nie udało się podłączyć konsoli, skopiować uchwytów lub uruchomić programu.</exception>

  Function ConsoleWorker(Config : TJSONObject; ParentId : Cardinal; Control : THandle; Env : TStringList) : Integer;
    Var
      Parent    : THandle;
      Job       : THandle;
      Handles   : Array[0..2] Of THandle;
      Startup   : TStartupInfo;
      Process   : TProcessInformation;
      Limits    : TJobObjectExtendedLimitInformation;
      Security  : TSecurityAttributes;
      Attached  : Boolean;
      i         : Integer;
      Source    : THandle;
      Flags     : Cardinal;
      Available : Cardinal;
      Code      : Cardinal;
      Command   : String;
      Block     : String;
      Directory : String;
    Begin
      Parent := 0;
      Job    := 0;
      FillChar(Handles, SizeOf(Handles), 0);
      FillChar(Process, SizeOf(Process), 0);
      FillChar(Security, SizeOf(Security), 0);
      Security.nLength        := SizeOf(Security);
      Security.bInheritHandle := True;
      Try
        Parent := OpenProcess(PROCESS_DUP_HANDLE Or SYNCHRONIZE, False, ParentId);
        Win32Check(Parent <> 0);
        Attached   := False;
        For i      := 0 To 2 Do
          Attached := Attached Or (Config.GetValue('console' + IntToStr(i)).Value = 'true');
        If Attached Then
          Begin
            FreeConsole;
            Win32Check(AttachClientConsole(ParentId));
          End;
        SetConsoleCtrlHandler(@IgnoreConsoleControl, True);
        For i := 0 To 2 Do
          Begin
            Source := THandle(StrToUInt64(Config.GetValue('std' + IntToStr(i)).Value));
            If Config.GetValue('console' + IntToStr(i)).Value = 'true' Then
              Win32Check(DuplicateHandle(GetCurrentProcess, GetStdHandle(DWORD(STD_INPUT_HANDLE - i)),
              GetCurrentProcess, @Handles[i], 0, True, DUPLICATE_SAME_ACCESS))
            Else If (Source <> 0) And (Source <> INVALID_HANDLE_VALUE) Then
              Win32Check(DuplicateHandle(Parent, Source, GetCurrentProcess, @Handles[i], 0, True, DUPLICATE_SAME_ACCESS))
            Else
              Begin
                Handles[i] := CreateFile('NUL', GENERIC_READ Or GENERIC_WRITE,
                FILE_SHARE_READ Or FILE_SHARE_WRITE, @Security, OPEN_EXISTING, 0, 0);
                Win32Check(Handles[i] <> INVALID_HANDLE_VALUE);
              End;
          End;
        Env.Sort;
        Block   := '';
        For i   := 0 To Env.Count - 1 Do
          Block := Block + Env[i] + #0;
        Block   := Block + #0;
        Command := QuoteProcessArgument(Config.GetValue('executable').Value);
        If Config.GetValue('arguments').Value <> '' Then
          Command := Command + ' ' + Config.GetValue('arguments').Value;
        UniqueString(Command);
        Directory := Config.GetValue('directory').Value;
        FillChar(Startup, SizeOf(Startup), 0);
        Startup.cb         := SizeOf(Startup);
        Startup.dwFlags    := STARTF_USESTDHANDLES;
        Startup.hStdInput  := Handles[0];
        Startup.hStdOutput := Handles[1];
        Startup.hStdError  := Handles[2];
        Flags              := CREATE_UNICODE_ENVIRONMENT Or CREATE_SUSPENDED;
        If Not Attached Then
          Flags := Flags Or CREATE_NO_WINDOW;
        Job     := CreateConsoleJob(Nil, Nil);
        Win32Check(Job <> 0);
        FillChar(Limits, SizeOf(Limits), 0);
        Limits.BasicLimitInformation.LimitFlags := $00002000;
        Win32Check(SetInformationJobObject(Job, JobObjectExtendedLimitInformation, @Limits, SizeOf(Limits)));
        Win32Check(CreateProcess(Nil, PChar(Command), Nil, Nil, True, Flags, PChar(Block), PChar(Directory), Startup, Process));
        Win32Check(AssignProcessToJobObject(Job, Process.hProcess));
        WriteFrame(Control, '{"pid":' + UIntToStr(Process.dwProcessId) + '}');
        Win32Check(ResumeThread(Process.hThread) <> DWORD( -1));
        Result := ERROR_CANCELLED;
        While WaitForSingleObject(Process.hProcess, 10) = WAIT_TIMEOUT Do
          Begin
            If (WaitForSingleObject(Parent, 0) <> WAIT_TIMEOUT) Or
            Not PeekNamedPipe(Control, Nil, 0, Nil, @Available, Nil) Then
              Exit;
            If Available > 0 Then
              Exit;
          End;
        Win32Check(GetExitCodeProcess(Process.hProcess, Code));
        Result := Integer(Code);
      Finally
        If Process.hProcess <> 0 Then
          TerminateProcess(Process.hProcess, ERROR_CANCELLED);
        ClosePipe(Process.hThread);
        ClosePipe(Process.hProcess);
        ClosePipe(Job);
        For i := 0 To 2 Do
          ClosePipe(Handles[i]);
        ClosePipe(Parent);
        SetConsoleCtrlHandler(@IgnoreConsoleControl, False);
      End;
    End;

/// <summary>Uwierzytelnia klienta i obsługuje jedną sesję ConPTY albo polecenie we wspólnej konsoli.</summary>
/// <param name="Nonce">Zweryfikowany identyfikator trzech potoków.</param>
/// <param name="ParentId">PID klienta sprawdzany przed odczytem konfiguracji.</param>
/// <returns>Kod programu potomnego albo 1 po nieudanym starcie.</returns>
/// <remarks>Zamknięcie klienta lub potoku kończy zadanie procesów; uchwyty i wątek wejścia należą do pomocnika.</remarks>

  Function Worker(Const Nonce : String; ParentId : Cardinal) : Integer;
    Var
      Input       : THandle;
      Output      : THandle;
      Control     : THandle;
      Parent      : THandle;
      Config      : TJSONObject;
      Command     : TJSONObject;
      Reply       : TJSONObject;
      Data        : TJSONValue;
      Env         : TStringList;
      Session     : TConPtySession;
      Reader      : TThread;
      Bytes       : TBytes;
      Count       : Cardinal;
      Available   : Cardinal;
      Buffer      : Array[0..8191] Of Byte;
      Action      : String;
      InputClosed : Integer;
    Begin
      Result      := 1;
      Input       := 0;
      Output      := 0;
      Control     := 0;
      Parent      := 0;
      Session     := Nil;
      Reader      := Nil;
      Config      := Nil;
      Env         := TStringList.Create;
      InputClosed := 0;
      Try
        Input   := OpenClient(PipeName(Nonce, 'in'), GENERIC_READ);
        Output  := OpenClient(PipeName(Nonce, 'out'), GENERIC_WRITE);
        Control := OpenClient(PipeName(Nonce, 'control'), GENERIC_READ Or GENERIC_WRITE);
        CheckPeer(Input, ParentId, True, False);
        CheckPeer(Output, ParentId, True, False);
        CheckPeer(Control, ParentId, True, False);
        Parent := OpenProcess(SYNCHRONIZE, False, ParentId);
        Win32Check(Parent <> 0);
        Try
          Config := TJSONObject.ParseJSONValue(ReadFrame(Control)) As TJSONObject;
          If Not(Config.GetValue('environment') Is TJSONArray) Then
            Raise EArgumentException.Create('Invalid worker environment');
          For Data In TJSONArray(Config.GetValue('environment')) Do
            Begin
              If Not(Data Is TJSONString) Then
                Raise EArgumentException.Create('Invalid worker environment');
              Env.Add(Data.Value);
            End;
          If (Config.GetValue('share-console') <> Nil) And (Config.GetValue('share-console').Value = 'true') Then
            Exit(ConsoleWorker(Config, ParentId, Control, Env));
          Session := TConPtySession.Create(Config.GetValue('executable').Value, Config.GetValue('arguments').Value,
          Config.GetValue('directory').Value, StrToInt(Config.GetValue('columns').Value), StrToInt(Config.GetValue('rows').Value), Env);
          WriteFrame(Control, '{"pid":' + UIntToStr(Session.ProcessId) + '}');
        Except
          On E : Exception Do
            Begin
              Reply := TJSONObject.Create;
              Try
                Reply.AddPair('error', E.Message);
                WriteFrame(Control, Reply.ToJSON);
              Finally
                Reply.Free;
              End;
              Exit;
            End;
        End;
        Reader := TThread.CreateAnonymousThread(Procedure Var InputBytes : TBytes; InputBuffer : Array[0..8191] Of Byte; InputCount : Cardinal;
        Begin
        Try
        While ReadFile(Input, InputBuffer, SizeOf(InputBuffer), InputCount, Nil) And (InputCount > 0) Do
        Begin
        SetLength(InputBytes, InputCount); Move(InputBuffer[0], InputBytes[0], InputCount); Session.Send(InputBytes);
        End;
        Except End;
        TInterlocked.Exchange(InputClosed, 1);
        End);
        Reader.FreeOnTerminate := False;
        Reader.Start;
        While (WaitForSingleObject(Parent, 0) = WAIT_TIMEOUT) And (TInterlocked.CompareExchange(InputClosed, 0, 0) = 0) Do
          Begin
            Bytes := Session.ReadAvailable;
            If Length(Bytes) > 0 Then
              Win32Check(WriteFile(Output, Bytes[0], Length(Bytes), Available, Nil));
            If Not Session.Running Then
              Begin
                Session.CompleteOutput;
                Bytes := Session.ReadAvailable;
                If Length(Bytes) > 0 Then
                  Win32Check(WriteFile(Output, Bytes[0], Length(Bytes), Available, Nil));
                Exit(Integer(Session.ExitCode));
              End;
            If Not PeekNamedPipe(Control, Nil, 0, Nil, @Available, Nil) Then
              Break;
            If Available > 0 Then
              Begin
                Command := TJSONObject.ParseJSONValue(ReadFrame(Control)) As TJSONObject;
                Try
                  Action := Command.GetValue('action').Value;
                  If Action = 'stop' Then
                    Break;
                  If Action = 'resize' Then
                    Begin
                      Session.Resize(StrToInt(Command.GetValue('columns').Value), StrToInt(Command.GetValue('rows').Value));
                      WriteFrame(Control, '{}');
                    End
                  Else If Action = 'directory' Then
                    Begin
                      Reply := TJSONObject.Create;
                      Try
                        Reply.AddPair('directory', Session.CurrentDirectory(Command.GetValue('zsh').Value = 'true'));
                        WriteFrame(Control, Reply.ToJSON);
                      Finally
                        Reply.Free;
                      End;
                    End
                  Else
                    Raise EArgumentException.Create('Invalid worker action');
                Finally
                  Command.Free;
                End;
              End;
            Sleep(2);
          End;
      Finally
        If Reader <> Nil Then
          Begin
            Repeat
              CancelSynchronousIo(Reader.Handle);
            Until WaitForSingleObject(Reader.Handle, 20) <> WAIT_TIMEOUT;
            Reader.WaitFor;
            Reader.Free;
          End;
        Session.Free;
        Config.Free;
        Env.Free;
        ClosePipe(Input);
        ClosePipe(Output);
        ClosePipe(Control);
        ClosePipe(Parent);
      End;
    End;

  Function TryRunConPtyWorker(Const Arguments : TArray<String>; Out Code : Integer; RequireElevation : Boolean) : Boolean;
    Var
      Id   : Integer;
      GUID : TGUID;
    Begin
      Result := (Length(Arguments) > 0) And (Arguments[0] = '--conpty-worker');
      Code   := 0;
      If Not Result Then
        Exit;
      If (Length(Arguments) <> 3) Then
        Raise EArgumentException.Create('Invalid worker arguments');
      If Length(Arguments[1]) <> 36 Then
        Raise EArgumentException.Create('Invalid worker nonce');
      Try
        GUID := StringToGUID('{' + Arguments[1] + '}');
      Except
        On E : EConvertError Do
          Raise EArgumentException.Create('Invalid worker nonce');
      End;
      If Not TryStrToInt(Arguments[2], Id) Or (Id <= 0) Then
        Raise EArgumentException.Create('Invalid worker parent');
      If RequireElevation And Not ProcessIsElevated Then
        Raise EOSError.Create('ConPTY worker requires UAC elevation');
      Code := Worker(Arguments[1], Cardinal(Id));
    End;

End.
