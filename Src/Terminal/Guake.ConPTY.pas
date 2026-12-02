{$StackFrames On}
/// <summary>Zarządza pseudokonsolą Windows, zadaniem procesów i niezależnymi pompami wejścia oraz wyjścia.</summary>
Unit Guake.ConPTY;

Interface

  Uses
    Winapi.Windows, System.SysUtils, System.Classes, System.SyncObjs;

  Type
    /// <summary>Właściciel pseudokonsoli, zadania procesów i kolejek I/O.</summary>
    /// <remarks>Pompy chronią kolejki sekcją krytyczną; zatrzymanie kończy zadanie i opróżnia wyjście.</remarks>
    /// <threadsafety static="true" instance="false"/>
    /// <remarks><para>Pompy obsługują potoki poza wątkiem interfejsu. Send, ReadAvailable i odczyt błędu chronią kolejki blokadą.</para><para>Tworzenie, zmiana rozmiaru i niszczenie wymagają serializacji przez właściciela sesji.</para></remarks>
    TConPtySession = Class;

/// <summary>Dedykowany wątek odbioru albo wysyłania bajtów ConPTY.</summary>
/// <remarks>Sesja jest pożyczona; kończy i zwalnia pompę przed zamknięciem jej uchwytów.</remarks>

    TConPtyPump = Class(TThread)
      Private
        /// <summary>Pożyczona sesja będąca właścicielem tej pompy.</summary>
        fSession : TConPtySession;
        /// <summary>Wybór kierunku pompy: odczyt lub zapis.</summary>
        fReading : Boolean;
      Protected
        /// <summary>Uruchamia pracę dedykowanego wątku pompy ConPTY.</summary>
        Procedure Execute; Override;
      Public
        /// <summary>Tworzy pompę wejścia albo wyjścia powiązaną z sesją ConPTY.</summary>
        /// <param name="Session">Pożyczona sesja ConPTY, której kolejki i uchwyty obsługuje pompa; nie może być nil.</param>
        /// <param name="Reading">True tworzy pompę odbiorczą; False pompę wysyłającą.</param>
        Constructor Create(Session : TConPtySession; Reading : Boolean);
    End;

/// <summary>Właściciel pseudokonsoli, zadania procesów i kolejek I/O.</summary>
/// <remarks>Pompy chronią kolejki sekcją krytyczną; zatrzymanie kończy zadanie i opróżnia wyjście.</remarks>
/// <threadsafety static="true" instance="false"/>
/// <remarks><para>Pompy obsługują potoki poza wątkiem interfejsu. Send, ReadAvailable i odczyt błędu chronią kolejki blokadą.</para><para>Tworzenie, zmiana rozmiaru i niszczenie wymagają serializacji przez właściciela sesji.</para></remarks>

    TConPtySession = Class
      Private
        /// <summary>Natywny uchwyt pseudokonsoli HPCON należący do sesji.</summary>
        fPty       : THandle;
        /// <summary>Uchwyt głównego procesu powłoki.</summary>
        fProcess   : THandle;
        /// <summary>Uchwyt zadania kończącego procesy sesji po zamknięciu.</summary>
        fJob       : THandle;
        /// <summary>Uchwyt zapisu wejścia pseudokonsoli.</summary>
        fInput     : THandle;
        /// <summary>Uchwyt odczytu wyjścia pseudokonsoli.</summary>
        fOutput    : THandle;
        /// <summary>Identyfikator głównego procesu powłoki Windows.</summary>
        fProcessId : Cardinal;
        /// <summary>Własny wątek odbiorczy pseudokonsoli.</summary>
        fReader    : TConPtyPump;
        /// <summary>Własny wątek wysyłający dane pseudokonsoli.</summary>
        fWriter    : TConPtyPump;
        /// <summary>Własna sekcja krytyczna chroniąca kolejki lub zapis logu.</summary>
        fLock      : TCriticalSection;
        /// <summary>Zdarzenie budzenia wątku po zakolejkowaniu wejścia.</summary>
        fWake      : TEvent;
        /// <summary>Bufor bajtów odebranych przez wątek ConPTY.</summary>
        fReceived  : TMemoryStream;
        /// <summary>Bufor bajtów oczekujących na zapis do ConPTY.</summary>
        fPending   : TMemoryStream;
        /// <summary>Stan zatrzymywania pomp i uchwytów ConPTY.</summary>
        fStopping  : Boolean;
        /// <summary>Pierwszy zapamiętany błąd pompy ConPTY.</summary>
        fError     : String;
        /// <summary>Zapamiętuje pierwszy błąd pompy i sygnalizuje zatrzymanie.</summary>
        /// <param name="Message">Opis pierwszego błędu pompy zapamiętywany pod ochroną blokady.</param>
        Procedure Fail(Const Message : String);
        /// <summary>Odbiera bajty ConPTY do bufora chronionego blokadą.</summary>
        Procedure ReadLoop;
        /// <summary>Wysyła kolejkę bajtów w dedykowanym wątku ConPTY.</summary>
        Procedure WriteLoop;
        /// <summary>Odczytuje opis błędu pod ochroną blokady.</summary>
        /// <returns>Pierwszy zapamiętany błąd albo pusty ciąg.</returns>
        Function  GetError : String;
      Protected
        /// <summary>Przejmuje uchwyty strumieni pośrednika i uruchamia standardowe kolejki I/O.</summary>
        /// <param name="Input">Własny uchwyt zapisu wejścia pośrednika.</param>
        /// <param name="Output">Własny uchwyt odczytu wyjścia pośrednika.</param>
        /// <param name="Process">Własny uchwyt procesu pośrednika z prawem oczekiwania.</param>
        /// <param name="ProcessId">Identyfikator właściwej powłoki ConPTY.</param>
        Constructor CreateTransport(Input, Output, Process : THandle; ProcessId : Cardinal);
      Public
        /// <summary>Tworzy pseudokonsolę, uruchamia powłokę w zadaniu procesów i rozpoczyna pompy I/O.</summary>
        /// <param name="Executable">Ścieżka programu wykonywalnego uruchamianej powłoki lub aplikacji.</param>
        /// <param name="Arguments">Argumenty uruchomienia bez powtórzenia ścieżki programu.</param>
        /// <param name="Directory">Katalog roboczy operacji; pusty ciąg uruchamia domyślny wybór lokalizacji.</param>
        /// <param name="Columns">Liczba kolumn terminala, dodatnia; nie obejmuje historii.</param>
        /// <param name="Rows">Liczba widocznych wierszy terminala, dodatnia.</param>
        /// <param name="Environment">Pożyczona lista dodatkowych zmiennych środowiska; nil zachowuje środowisko odziedziczone.</param>
        /// <exception cref="ENotSupportedException">System nie udostępnia wymaganych funkcji ConPTY.</exception>
        /// <exception cref="EArgumentOutOfRangeException">Liczba kolumn lub wierszy nie mieści się w zakresie 1–32767.</exception>
        /// <exception cref="EFileNotFoundException">Plik wykonywalny powłoki nie istnieje.</exception>
        /// <exception cref="EDirectoryNotFoundException">Niepusty katalog roboczy nie istnieje.</exception>
        /// <exception cref="EArgumentException">Dodatkowe środowisko zawiera niepoprawny wpis.</exception>
        /// <exception cref="EInvalidOpException">Układ STARTUPINFOEX nie odpowiada ABI Windows.</exception>
        /// <exception cref="EOSError">Utworzenie pseudokonsoli, potoków, procesu lub zadania procesów kończy się błędem WinAPI.</exception>
        Constructor    Create          (Const Executable, Arguments, Directory : String; Columns, Rows : Integer; Environment : TStrings = Nil);
        /// <summary>Kończy zadanie procesów, zatrzymuje pompy i zwalnia uchwyty oraz kolejki ConPTY.</summary>
        Destructor     Destroy; Override;
        /// <summary>Sprawdza wymagane punkty wejścia ConPTY w kernel32.</summary>
        /// <returns>True, gdy system udostępnia wymagane funkcje.</returns>
        Class Function Supported                                        : Boolean; Static;
        /// <summary>Atomowo opróżnia kolejkę odbiorczą bez czekania na potomka.</summary>
        /// <returns>Odebrane bajty albo pusta tablica.</returns>
        /// <remarks>Kolejka lub zapis są chronione blokadą; niszczenie obiektu wymaga zakończenia wywołań z innych wątków.</remarks>
        Function       ReadAvailable                                    : TBytes;
        /// <summary>Dopisuje bajty wejścia do ograniczonej kolejki pompy ConPTY.</summary>
        /// <param name="Bytes">Bajty strumienia; pusta tablica nie dostarcza nowych danych.</param>
        /// <remarks>Nie czeka na odczyt danych przez powłokę; zapis do potoku wykonuje osobny wątek.</remarks>
        /// <exception cref="EInvalidOpException">Sesja została zakończona albo kolejka wejścia przekroczyłaby 4 MiB.</exception>
        /// <remarks>Kolejka lub zapis są chronione blokadą; niszczenie obiektu wymaga zakończenia wywołań z innych wątków.</remarks>
        Procedure      Send            (Const Bytes : TBytes);
        /// <summary>Koduje tekst do UTF-8 i kolejkuje go do ConPTY.</summary>
        /// <param name="Text">Tekst Unicode przetwarzany przez operację; pusty ciąg nie zawiera znaków do przetworzenia.</param>
        Procedure      SendText        (Const Text : String);
        /// <summary>Zmienia geometrię terminala w kolumnach i wierszach.</summary>
        /// <param name="Columns">Liczba kolumn terminala, dodatnia; nie obejmuje historii.</param>
        /// <param name="Rows">Liczba widocznych wierszy terminala, dodatnia.</param>
        /// <exception cref="EArgumentOutOfRangeException">Liczba kolumn lub wierszy nie mieści się w zakresie 1–32767.</exception>
        /// <exception cref="EOSError">ResizePseudoConsole zgłasza błąd zmiany rozmiaru.</exception>
        Procedure      Resize          (Columns, Rows : Integer); Virtual;
        /// <summary>Kończy zadanie procesów, opróżnia wyjście i zwalnia uchwyty; dopuszcza ponowne wywołanie.</summary>
        Procedure      Stop; Virtual;
        /// <summary>Po zakończeniu procesu zamyka pseudokonsolę i czeka na opróżnienie wyjścia.</summary>
        /// <exception cref="EInvalidOpException">Proces powłoki nadal działa.</exception>
        Procedure      CompleteOutput;
        /// <summary>Sprawdza uchwyt procesu bez blokującego oczekiwania.</summary>
        /// <returns>True, gdy proces potomny działa.</returns>
        Function       Running                                          : Boolean;
        /// <summary>Odczytuje kod zakończenia powłoki.</summary>
        /// <returns>Kod potomka albo status WinAPI dla działającego procesu.</returns>
        Function       ExitCode                                         : Cardinal;
        /// <summary>Odczytuje katalog powłoki Win64 lub potomka wrappera.</summary>
        /// <param name="FindZshChild">True szuka procesu zsh.exe w zadaniu wrappera zamiast ograniczać się do procesu głównego.</param>
        /// <returns>Ścieżka albo pusty ciąg przy nieudanym odczycie.</returns>
        Function       CurrentDirectory(FindZshChild : Boolean = False) : String; Virtual;
        /// <summary>Identyfikator głównego procesu powłoki Windows.</summary>
        /// <value>Identyfikator głównego procesu uruchomionego w pseudokonsoli.</value>
        Property ProcessId : Cardinal Read fProcessId;
        /// <summary>Ostatni komunikat błędu pompy wejścia lub wyjścia ConPTY.</summary>
        /// <value>Pusty ciąg oznacza brak zarejestrowanego błędu.</value>
        Property ErrorText : String Read GetError;
    End;

Implementation

  Uses
    System.Generics.Collections, System.Math, Guake.Shells;

  Function ShellProcessImageName(Process : THandle; Flags : Cardinal; Name : PChar; Var Size : Cardinal) : BOOL; Stdcall; External 'kernel32.dll' Name 'QueryFullProcessImageNameW';

/// <summary>Odczytuje katalog roboczy procesu Win64 należącego do bieżącego użytkownika.</summary>
/// <param name="Process">Pożyczony uchwyt procesu Win64 z prawem odczytu pamięci i informacji o procesie.</param>
/// <returns>Ścieżka katalogu albo pusty ciąg, gdy odczyt jest niemożliwy.</returns>

  Function ReadShellDirectory(Process : THandle) : String;
    Type
      TQueryProcess = Function(Process : THandle; InfoClass : Cardinal; Info : Pointer; Size : Cardinal; Returned : Pointer) : LongInt;
      Stdcall;
      TBasicInfo = Record
        ExitStatus : NativeUInt;
        Peb        : Pointer;
        Reserved   : Array[0..3] Of NativeUInt;
      End;
      TRemoteString = Record
        Len     : Word;
        Maximum : Word;
        Padding : Cardinal;
        Data    : Pointer;
      End;
    Var
      Query      : TQueryProcess;
      Info       : TBasicInfo;
      Parameters : Pointer;
      Directory  : TRemoteString;
      Read       : NativeUInt;
      Wow64      : BOOL;
    Begin
      Result := '';
      If Not IsWow64Process(Process, Wow64) Or Wow64 Then
        Exit;
      Query := TQueryProcess(GetProcAddress(GetModuleHandle('ntdll.dll'), 'NtQueryInformationProcess'));
      If Not Assigned(Query) Then
        Exit;
      If Query(Process, 0, @Info, SizeOf(Info), Nil) < 0 Then
        Exit;
      If Not ReadProcessMemory(Process, Pointer(NativeUInt(Info.Peb) + $20), @Parameters, SizeOf(Parameters), Read) Or (Read <> SizeOf(Parameters)) Then
        Exit;
      If Not ReadProcessMemory(Process, Pointer(NativeUInt(Parameters) + $38), @Directory, SizeOf(Directory), Read) Or (Read <> SizeOf(Directory)) Then
        Exit;
      If (Directory.Len = 0) Or Odd(Directory.Len) Or (Directory.Len > Directory.Maximum) Or (Directory.Data = Nil) Then
        Exit;
      SetLength(Result, Directory.Len Div SizeOf(Char));
      If Not ReadProcessMemory(Process, Directory.Data, PChar(Result), Directory.Len, Read) Or (Read <> Directory.Len) Then
        Result := '';
    End;

/// <summary>Odczytuje katalog powłoki Win64 lub potomka wrappera.</summary>
/// <param name="FindZshChild">True szuka procesu zsh.exe w zadaniu wrappera zamiast ograniczać się do procesu głównego.</param>
/// <returns>Ścieżka albo pusty ciąg przy nieudanym odczycie.</returns>

  Function TConPtySession.CurrentDirectory(FindZshChild : Boolean) : String;
    Var
      Ids   : Array[0..1025] Of NativeUInt;
      Count : Integer;
      i     : Integer;
      Child : THandle;
      Name  : Array[0..32767] Of Char;
      Size  : Cardinal;
    Begin
      Result := ReadShellDirectory(fProcess);
      If Not FindZshChild Then
        Exit;
      If QueryInformationJobObject(fJob, JobObjectBasicProcessIdList, @Ids, SizeOf(Ids), Nil) Then
        Begin
          Count := Min(Integer(PCardinal(PByte(@Ids) + 4)^), 1024);
          For i := 0 To Count - 1 Do
            If Ids[i + 1] <> fProcessId Then
              Begin
                Child := OpenProcess(PROCESS_QUERY_INFORMATION Or PROCESS_VM_READ, False, Cardinal(Ids[i + 1]));
                If Child = 0 Then
                  Continue;
                Try
                  Size := Length(Name);
                  If ShellProcessImageName(Child, 0, Name, Size) And SameText(ExtractFileName(Name), 'zsh.exe') Then
                    Begin
                      Result := ReadShellDirectory(Child);
                      Exit;
                    End;
                Finally
                  CloseHandle(Child);
                End;
              End;
        End;
    End;

  Type
    TCreatePseudoConsole = Function(Size : TCoord; Input, Output : THandle; Flags : DWORD; Out Pty : THandle) : HRESULT;

    Stdcall;

    TResizePseudoConsole = Function(Pty : THandle; Size : TCoord) : HRESULT;

    Stdcall;

    TClosePseudoConsole = Procedure(Pty : THandle);

    Stdcall;

    TExtendedStartup = Record
      Info       : TStartupInfo;
      Attributes : Pointer;
    End;

  Const
    PseudoConsoleAttribute             = $00020016;
    JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE = $00002000;
    EXTENDED_STARTUPINFO_PRESENT       = $00080000;
    MaxBufferedOutput                  = 16 * 1024 * 1024;
    MaxBufferedInput                   = 4 * 1024 * 1024;

  Function StartProcess(ApplicationName, CommandLine : PChar; ProcessAttributes, ThreadAttributes : Pointer; InheritHandles : BOOL; Flags : DWORD; Environment : Pointer; Directory : PChar; Startup, ProcessInfo : Pointer) : BOOL; Stdcall; External 'kernel32.dll' Name 'CreateProcessW';

  Function InitAttributes(List : Pointer; Count, Flags : DWORD; Var Size : NativeUInt) : BOOL; Stdcall; External 'kernel32.dll' Name 'InitializeProcThreadAttributeList';

  Function UpdateAttributes(List : Pointer; Flags : DWORD; Attribute : NativeUInt; Value : Pointer; Size : NativeUInt; Previous, Returned : Pointer) : BOOL; Stdcall; External 'kernel32.dll' Name 'UpdateProcThreadAttribute';

  Procedure DeleteAttributes(List : Pointer); Stdcall; External 'kernel32.dll' Name 'DeleteProcThreadAttributeList';

  Function CreateJob(Attributes : Pointer; Name : PChar) : THandle; Stdcall; External 'kernel32.dll' Name 'CreateJobObjectW';

  Function CreateApi : TCreatePseudoConsole;
    Begin
      Result := GetProcAddress(GetModuleHandle('kernel32.dll'), 'CreatePseudoConsole');
    End;

  Function ResizeApi : TResizePseudoConsole;
    Begin
      Result := GetProcAddress(GetModuleHandle('kernel32.dll'), 'ResizePseudoConsole');
    End;

  Function CloseApi : TClosePseudoConsole;
    Begin
      Result := GetProcAddress(GetModuleHandle('kernel32.dll'), 'ClosePseudoConsole');
    End;

  Procedure CloseOwned(Var Handle : THandle);
    Begin
      If (Handle <> 0) And (Handle <> INVALID_HANDLE_VALUE) Then
        CloseHandle(Handle);
      Handle := 0;
    End;

  Function EnvironmentBlock(Overrides : TStrings) : String;
    Var
      Source : PChar;
      Cursor : PChar;
      Items  : TStringList;
      i      : Integer;
      Name   : String;
      Value  : String;
      Entry  : String;
    Begin
      Items := TStringList.Create;
      Try
        Items.CaseSensitive := False;
        Source              := GetEnvironmentStrings;
        If Source = Nil Then
          RaiseLastOSError;
        Try
          Cursor := Source;
          While Cursor^ <> #0 Do
            Begin
              Entry := Cursor;
              Items.Add(Entry);
              Inc(Cursor, Length(Entry) + 1);
            End;
        Finally
          FreeEnvironmentStrings(Source);
        End;
        If Overrides <> Nil Then
          For i := 0 To Overrides.Count - 1 Do
            Begin
              Name  := Overrides.Names[i];
              Value := Overrides.ValueFromIndex[i];
              If (Name = '') Or (Pos(#0, Value) > 0) Then
                Raise EArgumentException.Create('Invalid session environment');
              Items.Values[Name] := Value;
            End;
        Items.Values['TERM']         := 'xterm-256color';
        Items.Values['TERM_PROGRAM'] := 'guake';
        Items.Sort;
        Result   := '';
        For i    := 0 To Items.Count - 1 Do
          Result := Result + Items[i] + #0;
        Result   := Result + #0;
      Finally
        Items.Free;
      End;
    End;

  Constructor TConPtyPump.Create(Session : TConPtySession; Reading : Boolean);
    Begin
      Inherited Create(True);
      FreeOnTerminate := False;
      fSession        := Session;
      fReading        := Reading;
    End;

  Procedure TConPtyPump.Execute;
    Begin
      Try
        If fReading Then
          fSession.ReadLoop
        Else
          fSession.WriteLoop;
      Except
        On E : Exception Do
          fSession.Fail(E.ClassName + ': ' + E.Message);
      End;
    End;

    Class Function TConPtySession.Supported : Boolean;

Begin
  Result := (GetProcAddress(GetModuleHandle('kernel32.dll'), 'CreatePseudoConsole') <> Nil) And (GetProcAddress(GetModuleHandle('kernel32.dll'), 'ResizePseudoConsole') <> Nil) And (GetProcAddress(GetModuleHandle('kernel32.dll'), 'ClosePseudoConsole') <> Nil);
End;

  Constructor TConPtySession.Create(Const Executable, Arguments, Directory : String; Columns, Rows : Integer; Environment : TStrings);
    Var
      InputRead        : THandle;
      OutputWrite      : THandle;
      Size             : TCoord;
      Start            : TExtendedStartup;
      Process          : TProcessInformation;
      AttrSize         : NativeUInt;
      Attr             : Pointer;
      Limits           : TJobObjectExtendedLimitInformation;
      Command          : String;
      Block            : String;
      CreateFn         : TCreatePseudoConsole;
      HR               : HRESULT;
      DirectoryPointer : PChar;
    Begin
      Inherited Create;
      fLock       := TCriticalSection.Create;
      fWake       := TEvent.Create(Nil, False, False, '');
      fReceived   := TMemoryStream.Create;
      fPending    := TMemoryStream.Create;
      InputRead   := 0;
      OutputWrite := 0;
      Attr        := Nil;
      FillChar(Process, SizeOf(Process), 0);
      If Not Supported Then
        Raise ENotSupportedException.Create('ConPTY requires Windows 10 version 1809 or later');
      If (Columns < 1) Or (Rows < 1) Or (Columns > 32767) Or (Rows > 32767) Then
        Raise EArgumentOutOfRangeException.Create('Invalid terminal size');
      If Not FileExists(Executable) Then
        Raise EFileNotFoundException.Create(Executable);
      If (Directory <> '') And Not DirectoryExists(Directory) Then
        Raise EDirectoryNotFoundException.Create(Directory);
      Try
        If Not CreatePipe(InputRead, fInput, Nil, 0) Then
          RaiseLastOSError;
        If Not CreatePipe(fOutput, OutputWrite, Nil, 0) Then
          RaiseLastOSError;
        Size.X   := Columns;
        Size.Y   := Rows;
        CreateFn := CreateApi();
        HR       := CreateFn(Size, InputRead, OutputWrite, 0, fPty);
        If Failed(HR) Then
          Raise EOSError.CreateFmt('CreatePseudoConsole failed: %.8x', [Cardinal(HR)]);
        CloseOwned(InputRead);
        CloseOwned(OutputWrite);
        // Drain ConPTY before starting the shell. Creation and shutdown can both emit VT output.
        fReader := TConPtyPump.Create(Self, True);
        fReader.Start;
        AttrSize := 0;
        InitAttributes(Attr, 1, 0, AttrSize);
        GetMem(Attr, AttrSize);
        If Not InitAttributes(Attr, 1, 0, AttrSize) Then
          RaiseLastOSError;
        Try
          If Not UpdateAttributes(Attr, 0, PseudoConsoleAttribute, Pointer(fPty), SizeOf(fPty), Nil, Nil) Then
            RaiseLastOSError;
          If (SizeOf(Start.Info) <> 104) Or (NativeUInt(@Start.Attributes) - NativeUInt(@Start) <> 104) Then
            Raise EInvalidOpException.CreateFmt('Invalid STARTUPINFOEX layout: base=%d total=%d offset=%d', [SizeOf(Start.Info), SizeOf(Start), NativeUInt(@Start.Attributes) - NativeUInt(@Start)]);
          FillChar(Start, SizeOf(Start), 0);
          Start.Info.cb := SizeOf(Start);
          // Suppress redirected parent std handles; the console initializes the pseudoconsole handles.
          Start.Info.dwFlags := STARTF_USESTDHANDLES;
          Start.Attributes   := Attr;
          Command            := QuoteProcessArgument(Executable);
          If Arguments <> '' Then
            Command := Command + ' ' + Arguments;
          UniqueString(Command);
          Block := EnvironmentBlock(Environment);
          fJob  := CreateJob(Nil, Nil);
          If fJob = 0 Then
            RaiseLastOSError;
          FillChar(Limits, SizeOf(Limits), 0);
          Limits.BasicLimitInformation.LimitFlags := JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE;
          If Not SetInformationJobObject(fJob, JobObjectExtendedLimitInformation, @Limits, SizeOf(Limits)) Then
            RaiseLastOSError;
          DirectoryPointer := Nil;
          If Directory <> '' Then
            DirectoryPointer := PChar(Directory);
          If Not StartProcess(PChar(Executable), PChar(Command), Nil, Nil, False,
          EXTENDED_STARTUPINFO_PRESENT Or CREATE_UNICODE_ENVIRONMENT Or CREATE_SUSPENDED,
          PChar(Block), DirectoryPointer, @Start, @Process) Then
            RaiseLastOSError;
          fProcess   := Process.hProcess;
          fProcessId := Process.dwProcessId;
          If Not AssignProcessToJobObject(fJob, fProcess) Then
            RaiseLastOSError;
          If ResumeThread(Process.hThread) = DWORD( -1) Then
            RaiseLastOSError;
        Finally
          DeleteAttributes(Attr);
        End;
        fWriter := TConPtyPump.Create(Self, False);
        fWriter.Start;
      Finally
        If Attr <> Nil Then
          FreeMem(Attr);
        CloseOwned(InputRead);
        CloseOwned(OutputWrite);
        CloseOwned(Process.hThread);
      End;
    End;

  Constructor TConPtySession.CreateTransport(Input, Output, Process : THandle; ProcessId : Cardinal);
    Begin
      Inherited Create;
      fInput     := Input;
      fOutput    := Output;
      fProcess   := Process;
      fProcessId := ProcessId;
      fLock      := TCriticalSection.Create;
      fWake      := TEvent.Create(Nil, False, False, '');
      fReceived  := TMemoryStream.Create;
      fPending   := TMemoryStream.Create;
      fReader    := TConPtyPump.Create(Self, True);
      fWriter    := TConPtyPump.Create(Self, False);
      fReader.Start;
      fWriter.Start;
    End;

  Destructor TConPtySession.Destroy;
    Begin
      Stop;
      fPending.Free;
      fReceived.Free;
      fWake.Free;
      fLock.Free;
      Inherited;
    End;

  Procedure TConPtySession.Fail(Const Message : String);
    Begin
      fLock.Acquire;
      Try
        If Not fStopping And (fError = '') Then
          fError := Message;
      Finally
        fLock.Release;
      End;
    End;

  Function TConPtySession.GetError : String;
    Begin
      fLock.Acquire;
      Try
        Result := fError;
      Finally
        fLock.Release;
      End;
    End;

  Procedure TConPtySession.ReadLoop;
    Var
      Buffer   : Array[0..8191] Of Byte;
      Count    : Cardinal;
      Error    : Cardinal;
      Overflow : Boolean;
    Begin
      While ReadFile(fOutput, Buffer, SizeOf(Buffer), Count, Nil) And (Count > 0) Do
        Begin
          Overflow := False;
          fLock.Acquire;
          Try
            If Not fStopping Then
              Begin
                Overflow := fReceived.Size + Count > MaxBufferedOutput;
                If Not Overflow Then
                  Begin
                    fReceived.Position := fReceived.Size;
                    fReceived.WriteBuffer(Buffer, Count);
                  End;
              End;
          Finally
            fLock.Release;
          End;
          If Overflow Then
            Begin
              Fail('Terminal output queue exceeded 16 MiB');
              If fJob <> 0 Then
                TerminateJobObject(fJob, ERROR_BUFFER_OVERFLOW);
              // Keep draining until ConPTY closes; shutdown must never wait on a full output pipe.
            End;
        End;
      Error := GetLastError;
      If (Error <> ERROR_SUCCESS) And (Error <> ERROR_BROKEN_PIPE) And (Error <> ERROR_OPERATION_ABORTED) Then
        Fail(SysErrorMessage(Error));
    End;

  Procedure TConPtySession.WriteLoop;
    Var
      Bytes  : TBytes;
      Count  : Cardinal;
      Offset : Cardinal;
    Begin
      While True Do
        Begin
          fWake.WaitFor(INFINITE);
          fLock.Acquire;
          Try
            If fStopping Then
              Exit;
            SetLength(Bytes, fPending.Size);
            If Length(Bytes) > 0 Then
              Move(fPending.Memory^, Bytes[0], Length(Bytes));
            fPending.Clear;
          Finally
            fLock.Release;
          End;
          Offset := 0;
          While Offset < Cardinal(Length(Bytes)) Do
            Begin
              If Not WriteFile(fInput, Bytes[Offset], Min(Cardinal(4096), Cardinal(Length(Bytes)) - Offset), Count, Nil) Then
                Begin
                  Fail(SysErrorMessage(GetLastError));
                  Exit;
                End;
              If Count = 0 Then
                Exit;
              Inc(Offset, Count);
            End;
        End;
    End;

  Function TConPtySession.ReadAvailable : TBytes;
    Begin
      fLock.Acquire;
      Try
        SetLength(Result, fReceived.Size);
        If Length(Result) > 0 Then
          Move(fReceived.Memory^, Result[0], Length(Result));
        fReceived.Clear;
      Finally
        fLock.Release;
      End;
    End;

  Procedure TConPtySession.Send(Const Bytes : TBytes);
    Begin
      If Length(Bytes) = 0 Then
        Exit;
      fLock.Acquire;
      Try
        If fStopping Or Not Running Then
          Raise EInvalidOpException.Create('Terminal session has ended');
        If fPending.Size + Length(Bytes) > MaxBufferedInput Then
          Raise EInvalidOpException.Create('Terminal input queue exceeded 4 MiB');
        fPending.Position := fPending.Size;
        fPending.WriteBuffer(Bytes[0], Length(Bytes));
      Finally
        fLock.Release;
      End;
      fWake.SetEvent;
    End;

  Procedure TConPtySession.SendText(Const Text : String);
    Begin
      Send(TEncoding.UTF8.GetBytes(Text));
    End;

  Procedure TConPtySession.Resize(Columns, Rows : Integer);
    Var
      Fn   : TResizePseudoConsole;
      Size : TCoord;
      HR   : HRESULT;
    Begin
      If (Columns < 1) Or (Rows < 1) Or (Columns > 32767) Or (Rows > 32767) Then
        Raise EArgumentOutOfRangeException.Create('Invalid terminal size');
      If fPty = 0 Then
        Exit;
      Fn     := ResizeApi();
      Size.X := Columns;
      Size.Y := Rows;
      HR     := Fn(fPty, Size);
      If Failed(HR) Then
        Raise EOSError.CreateFmt('ResizePseudoConsole failed: %.8x', [Cardinal(HR)]);
    End;

  Procedure TConPtySession.CompleteOutput;
    Var
      Fn : TClosePseudoConsole;
    Begin
      If Running Then
        Raise EInvalidOpException.Create('The terminal process is still running');
      If fPty <> 0 Then
        Begin
          Fn := CloseApi();
          Fn(fPty);
          fPty := 0;
        End;
      If fReader <> Nil Then
        Begin
          fReader.WaitFor;
          FreeAndNil(fReader);
        End;
    End;

  Procedure TConPtySession.Stop;
    Var
      Fn : TClosePseudoConsole;
    Begin
      If fLock <> Nil Then
        Begin
          fLock.Acquire;
          Try
            fStopping := True;
          Finally
            fLock.Release;
          End;
        End;
      If fJob <> 0 Then
        TerminateJobObject(fJob, 0)
      Else If fProcess <> 0 Then
        TerminateProcess(fProcess, 0);
      If fWriter <> Nil Then
        Begin
          fWake.SetEvent;
          CancelSynchronousIo(fWriter.Handle);
        End;
      If fPty <> 0 Then
        Begin
          Fn := CloseApi();
          Fn(fPty);
          fPty := 0;
        End;
      If fWriter <> Nil Then
        Begin
          fWriter.WaitFor;
          FreeAndNil(fWriter);
        End;
      CloseOwned(fInput);
      If fReader <> Nil Then
        Begin
          CancelSynchronousIo(fReader.Handle);
          fReader.WaitFor;
          FreeAndNil(fReader);
        End;
      CloseOwned(fOutput);
      CloseOwned(fProcess);
      CloseOwned(fJob);
    End;

  Function TConPtySession.Running : Boolean;
    Begin
      Result := (fProcess <> 0) And (WaitForSingleObject(fProcess, 0) = WAIT_TIMEOUT);
    End;

  Function TConPtySession.ExitCode : Cardinal;
    Begin
      Result := 0;
      If fProcess <> 0 Then
        If Not GetExitCodeProcess(fProcess, Result) Then
          RaiseLastOSError;
    End;

End.
