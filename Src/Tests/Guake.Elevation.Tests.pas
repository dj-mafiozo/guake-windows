{$StackFrames On}
/// <summary>Sprawdza argv sudo, cykl życia pośrednika, potoki i statyczne menu kart administratora przez DUnitX.</summary>
Unit Guake.Elevation.Tests;

Interface

  Uses
    DUnitX.TestFramework;

  Type

    [TestFixture]
    /// <summary>Regresje UAC bez automatycznego akceptowania systemowego okna zgody.</summary>
    TElevationTests = Class
      Public
        /// <summary>Sprawdza dokładne zachowanie pustych, cytowanych i niełacińskich argumentów sudo.</summary>
        [Test] Procedure SudoPreservesEveryArgument;
        /// <summary>Sprawdza wybór interaktywnej powłoki sudo -s i przekazanie argumentów po --.</summary>
        [Test] Procedure SudoShellAndOptionBoundary;
        /// <summary>Sprawdza rzeczywiste I/O ConPTY przez pośrednika, resize, katalog i kod zakończenia.</summary>
        [Test] Procedure BrokerInputOutputDirectoryAndExitCode;
        /// <summary>Sprawdza pełne argv w procesie po drugiej stronie trzech uwierzytelnionych potoków.</summary>
        [Test] Procedure BrokerPreservesEveryArgument;
        /// <summary>Sprawdza pełne argv i przekierowany stdout sudo bez sekwencji czyszczenia ekranu.</summary>
        [Test] Procedure SharedConsolePreservesArgumentsAndOutput;
        /// <summary>Sprawdza dostępność dostarczonego sudo.exe w PATH zwykłej sesji po zmianie katalogu.</summary>
        [Test] Procedure PackagedSudoIsOnShellPath;
        /// <summary>Sprawdza sprzątanie uchwytów przy anulowaniu UAC przed utworzeniem sesji.</summary>
        [Test] Procedure CancelledElevationReleasesHandles;
        /// <summary>Sprawdza odrzucanie niepoprawnego identyfikatora pomocnika przed otwarciem potoków.</summary>
        [Test] Procedure RejectInvalidWorkerArguments;
        /// <summary>Sprawdza odrzucenie potoku o PID innym niż zadeklarowany klient.</summary>
        [Test] Procedure BrokerRejectsWrongParent;
        /// <summary>Sprawdza submenu DFM i odpowiadające sobie cztery powłoki.</summary>
        [Test] Procedure AdministratorMenusMatchNormalShells;
        [Category('InteractiveUAC')]
        /// <summary>Sprawdza prawdziwe UAC, kartę w tym samym oknie i zachowanie zwykłej sesji bez podnoszenia.</summary>
        /// <remarks>Uruchamiać osobno z kategorią InteractiveUAC; wymaga zgody użytkownika w systemowym oknie.</remarks>
        [Test] Procedure AdministratorTabUsesSameWindow;
        [Category('InteractiveUAC')]
        /// <summary>Sprawdza sudo -s w istniejącym ConPTY, rzeczywisty wysoki token i kod zakończenia.</summary>
        [Test] Procedure SudoSharesExistingConsole;
    End;

Implementation

  Uses
    Winapi.Windows, Winapi.ShellAPI, System.SysUtils, System.Classes, System.JSON, System.IOUtils,
    Guake.Elevation, Guake.Sudo, Guake.ConPTY, Guake.Shells, Guake.Settings, Guake.Sessions, Guake.VT, frmMainU;

  Type
    /// <summary>Pomocnik testowy uruchamiany zwykłym CreateProcess; produkcyjny klient zawsze używa runas.</summary>
    TTestBroker = Class(TElevatedConPtySession)
      Protected
        /// <summary>Uruchamia wewnętrzny tryb pomocnika testowego bez interaktywnego UAC.</summary>
        /// <param name="Nonce">Losowy identyfikator potoków.</param>
        /// <param name="ParentId">PID testu uwierzytelniany po stronie pomocnika.</param>
        /// <returns>Własny uchwyt procesu przekazywany klientowi.</returns>
        Function LaunchWorker(Const Nonce : String; ParentId : Cardinal) : THandle; Override;
        /// <summary>Wyłącza wymaganie podniesionego tokenu wyłącznie w tym pomocniku testowym.</summary>
        /// <returns>False; kontrola SID i PID pozostaje aktywna.</returns>
        Function RequireElevatedWorker                                   : Boolean; Override;
    End;
/// <summary>Symuluje odrzucenie UAC bez uruchamiania pomocnika.</summary>

    TCancelledBroker = Class(TElevatedConPtySession)
      Protected
        /// <summary>Kończy żądanie przez EAbort.</summary>
        /// <param name="Nonce">Nieotwierany identyfikator kanału.</param>
        /// <param name="ParentId">Nieuruchamiany PID klienta.</param>
        /// <returns>Nie zwraca uchwytu.</returns>
        Function LaunchWorker(Const Nonce : String; ParentId : Cardinal) : THandle; Override;
    End;

  Type
    /// <summary>Pomocnik testowy z celowo błędną deklaracją PID serwera.</summary>
    TWrongParentBroker = Class(TTestBroker)
      Protected
        /// <summary>Przekazuje nieistniejący PID do uwierzytelnienia.</summary>
        /// <param name="Nonce">Losowy identyfikator testowych potoków.</param>
        /// <param name="ParentId">PID prawdziwego serwera zastępowany niepoprawną wartością.</param>
        /// <returns>Uchwyt pomocnika, który powinien odmówić połączenia.</returns>
        Function LaunchWorker(Const Nonce : String; ParentId : Cardinal) : THandle; Override;
    End;

  Function TWrongParentBroker.LaunchWorker(Const Nonce : String; ParentId : Cardinal) : THandle;
    Begin
      Result := Inherited LaunchWorker(Nonce, $7FFFFFFF);
    End;

  Procedure TElevationTests.BrokerRejectsWrongParent;
    Var
      Session : TWrongParentBroker;
    Begin
      Assert.WillRaise(Procedure
      Begin Session := TWrongParentBroker.Create(GetEnvironmentVariable('COMSPEC'), '/d', GetCurrentDir, 80, 24); Session.Free; End, EOSError);
    End;

  Function TTestBroker.LaunchWorker(Const Nonce : String; ParentId : Cardinal) : THandle;
    Var
      Command : String;
      Startup : TStartupInfo;
      Process : TProcessInformation;
    Begin
      Command := QuoteProcessArgument(ParamStr(0)) + ' --conpty-worker ' + QuoteProcessArgument(Nonce) + ' ' + UIntToStr(ParentId);
      UniqueString(Command);
      FillChar(Startup, SizeOf(Startup), 0);
      Startup.cb := SizeOf(Startup);
      Win32Check(CreateProcess(Nil, PChar(Command), Nil, Nil, False, CREATE_NO_WINDOW, Nil, Nil, Startup, Process));
      CloseHandle(Process.hThread);
      Result := Process.hProcess;
    End;

  Function TTestBroker.RequireElevatedWorker : Boolean;
    Begin
      Result := False;
    End;

  Function TCancelledBroker.LaunchWorker(Const Nonce : String; ParentId : Cardinal) : THandle;
    Begin
      Abort;
      Result := 0;
    End;

  Function SplitCommand(Const Value : String) : TArray<String>;
    Type
      TArgv = Array[0..65535] Of PWideChar;
      PArgv = ^TArgv;
    Var
      Args  : PPWideChar;
      Count : Integer;
      i     : Integer;
    Begin
      Args := CommandLineToArgvW(PChar(Value), Count);
      Win32Check(Args <> Nil);
      Try
        SetLength(Result, Count);
        For i       := 0 To Count - 1 Do
          Result[i] := PArgv(Args)^[i];
      Finally
        LocalFree(HLOCAL(Args));
      End;
    End;

  Procedure TElevationTests.SudoPreservesEveryArgument;
    Var
      Values  : TArray<String>;
      Parsed  : TArray<String>;
      Command : TShellProfile;
      i       : Integer;
    Begin
      Values  := TArray<String>.Create(ParamStr(0), '', 'a b', '"quoted"', 'C:\path with spaces\', 'ąę 世界 😀', '$*', '&|<>^%', '--flag', 'last');
      Command := SudoCommand(Values);
      Parsed  := SplitCommand(QuoteProcessArgument(Command.Executable) + ' ' + Command.Arguments);
      Assert.AreEqual(Length(Values), Length(Parsed));
      For i := 0 To High(Values) Do
        Assert.AreEqual(Values[i], Parsed[i], IntToStr(i));
    End;

  Procedure TElevationTests.SudoShellAndOptionBoundary;
    Var
      Command : TShellProfile;
      Parsed  : TArray<String>;
    Begin
      Command := SudoCommand(TArray<String>.Create('-s'), GetEnvironmentVariable('COMSPEC'));
      Assert.AreEqual(LowerCase(GetEnvironmentVariable('COMSPEC')), LowerCase(Command.Executable));
      Assert.AreEqual('', Command.Arguments);
      Command := SudoCommand(TArray<String>.Create('-s'), '/bin/bash');
      Assert.AreEqual('bash.exe', LowerCase(ExtractFileName(Command.Executable)));
      Assert.AreEqual('-i', Command.Arguments);
      Command := SudoCommand(TArray<String>.Create('--', ParamStr(0), '-s', '', 'tail'));
      Parsed  := SplitCommand(QuoteProcessArgument(Command.Executable) + ' ' + Command.Arguments);
      Assert.AreEqual<NativeInt>(4, Length(Parsed));
      Assert.AreEqual('-s', Parsed[1]);
      Assert.AreEqual('', Parsed[2]);
      Assert.AreEqual('tail', Parsed[3]);
    End;

  Procedure TElevationTests.BrokerInputOutputDirectoryAndExitCode;
    Var
      Session  : TTestBroker;
      Buffer   : TTerminalBuffer;
      Deadline : UInt64;
      Env      : TStringList;
    Begin
      Env                             := TStringList.Create;
      Env.Values['GUAKE_BROKER_TEST'] := 'full environment';
      Buffer                          := TTerminalBuffer.Create(100, 25);
      Session                         := Nil;
      Try
        Session := TTestBroker.Create(GetEnvironmentVariable('COMSPEC'), '/d /q', GetCurrentDir, 80, 24, Env);
        Session.Resize(100, 25);
        Assert.IsTrue(DirectoryExists(Session.CurrentDirectory));
        Session.SendText('echo __BROKER__%GUAKE_BROKER_TEST%' + #13);
        Deadline := GetTickCount64 + 10000;
        Repeat
          Buffer.Feed(Session.ReadAvailable);
          If Pos('__BROKER__full environment', Buffer.Text) > 0 Then
            Break;
          Sleep(10);
        Until GetTickCount64 >= Deadline;
        Assert.IsTrue(Pos('__BROKER__full environment', Buffer.Text) > 0, Buffer.Text);
        Session.SendText('exit /b 37' + #13);
        While Session.Running And (GetTickCount64 < Deadline) Do
          Sleep(10);
        Assert.IsFalse(Session.Running);
        Session.CompleteOutput;
        Assert.AreEqual(Cardinal(37), Session.ExitCode);
      Finally
        Session.Free;
        Buffer.Free;
        Env.Free;
      End;
    End;

  Procedure TElevationTests.BrokerPreservesEveryArgument;
    Var
      Values   : TArray<String>;
      Command  : TShellProfile;
      Session  : TTestBroker;
      Buffer   : TTerminalBuffer;
      Expected : TJSONArray;
      Value    : String;
      Deadline : UInt64;
    Begin
      Values   := TArray<String>.Create(ParamStr(0), '--elevation-test-argv', '', 'a b', '"quotes"', 'ąę 世界 😀', 'C:\dir with space\', '$*', 'tail');
      Command  := SudoCommand(Values);
      Expected := TJSONArray.Create;
      For Value In Copy(Values, 2, Length(Values)) Do
        Expected.Add(Value);
      Buffer  := TTerminalBuffer.Create(160, 25);
      Session := Nil;
      Try
        Session  := TTestBroker.Create(Command.Executable, Command.Arguments, GetCurrentDir, 160, 25);
        Deadline := GetTickCount64 + 10000;
        While Session.Running And (GetTickCount64 < Deadline) Do
          Begin
            Buffer.Feed(Session.ReadAvailable);
            Sleep(10);
          End;
        Assert.IsFalse(Session.Running);
        Session.CompleteOutput;
        Buffer.Feed(Session.ReadAvailable);
        Assert.AreEqual(Cardinal(23), Session.ExitCode);
        Assert.IsTrue(Pos('__ARGV__' + Expected.ToJSON, Buffer.Text) > 0, Buffer.Text);
      Finally
        Session.Free;
        Buffer.Free;
        Expected.Free;
      End;
    End;

  Procedure TElevationTests.SharedConsolePreservesArgumentsAndOutput;
    Var
      Values    : TArray<String>;
      Command   : TShellProfile;
      Expected  : TJSONArray;
      Value     : String;
      Text      : String;
      Input     : THandle;
      Output    : THandle;
      Original  : THandle;
      Session   : TTestBroker;
      Bytes     : TBytes;
      Available : Cardinal;
      Count     : Cardinal;
      Deadline  : UInt64;
    Begin
      Values   := TArray<String>.Create(ParamStr(0), '--elevation-test-argv', '', 'a b', '"quotes"', 'ąę 世界 😀', 'C:\dir with space\', '$*', 'tail');
      Command  := SudoCommand(Values);
      Expected := TJSONArray.Create;
      Input    := 0;
      Output   := 0;
      Session  := Nil;
      Original := GetStdHandle(STD_OUTPUT_HANDLE);
      Try
        For Value In Copy(Values, 2, Length(Values)) Do
          Expected.Add(Value);
        Win32Check(CreatePipe(Input, Output, Nil, 65536));
        Win32Check(SetStdHandle(STD_OUTPUT_HANDLE, Output));
        Session  := TTestBroker.Create(Command.Executable, Command.Arguments, GetCurrentDir, 80, 24, Nil, True);
        Deadline := GetTickCount64 + 10000;
        While Session.Running And (GetTickCount64 < Deadline) Do
          Sleep(10);
        Assert.IsFalse(Session.Running);
        Assert.AreEqual(Cardinal(23), Session.ExitCode);
        Win32Check(PeekNamedPipe(Input, Nil, 0, Nil, @Available, Nil));
        Assert.IsTrue(Available > 0);
        SetLength(Bytes, Available);
        Win32Check(ReadFile(Input, Bytes[0], Available, Count, Nil));
        Text := TEncoding.UTF8.GetString(Bytes, 0, Count);
        Assert.AreEqual('__ARGV__' + Expected.ToJSON, Trim(Text));
        Assert.IsTrue(Pos(#27, Text) = 0, 'Unexpected terminal control sequence');
      Finally
        SetStdHandle(STD_OUTPUT_HANDLE, Original);
        Session.Free;
        If Input <> 0 Then
          CloseHandle(Input);
        If Output <> 0 Then
          CloseHandle(Output);
        Expected.Free;
      End;
    End;

  Procedure TElevationTests.SudoSharesExistingConsole;
    Var
      Session  : TConPtySession;
      Buffer   : TTerminalBuffer;
      Env      : TStringList;
      Deadline : UInt64;
    Begin
      Assert.IsFalse(ProcessIsElevated);
      Env     := TStringList.Create;
      Buffer  := TTerminalBuffer.Create(160, 25);
      Session := Nil;
      Try
        Env.Values['SHELL'] := GetEnvironmentVariable('COMSPEC');
        Session             := TConPtySession.Create(TPath.Combine(ExtractFilePath(ParamStr(0)), 'sudo.exe'), '-s', GetCurrentDir, 160, 25, Env);
        Deadline            := GetTickCount64 + 30000;
        Repeat
          Buffer.Feed(Session.ReadAvailable);
          If Pos('>', Buffer.Text) > 0 Then
            Break;
          Sleep(10);
        Until(GetTickCount64 >= Deadline) Or Not Session.Running;
        Assert.IsTrue(Session.Running, Buffer.Text);
        Session.SendText('whoami /groups /fo csv /nh | findstr /c:"S-1-16-12288" >nul && echo __HIGH_TOKEN__' + #13);
        Session.SendText('exit /b 29' + #13);
        While Session.Running And (GetTickCount64 < Deadline) Do
          Begin
            Buffer.Feed(Session.ReadAvailable);
            Sleep(10);
          End;
        Assert.IsFalse(Session.Running, Buffer.Text);
        Session.CompleteOutput;
        Buffer.Feed(Session.ReadAvailable);
        Assert.AreEqual(Cardinal(29), Session.ExitCode);
        Assert.IsTrue(Pos(#10 + '__HIGH_TOKEN__', Buffer.Text) > 0, Buffer.Text);
      Finally
        Session.Free;
        Buffer.Free;
        Env.Free;
      End;
    End;

  Procedure TElevationTests.PackagedSudoIsOnShellPath;
    Var
      Settings : TGuakeSettings;
      Session  : TTerminalSession;
      Deadline : UInt64;
      Expected : String;
    Begin
      Settings := TGuakeSettings.Create(TPath.Combine(TPath.GetTempPath, TPath.GetRandomFileName));
      Session  := Nil;
      Try
        Session := TTerminalSession.Create(TShellProfile.Resolve(gsCmd), TPath.GetTempPath, Settings);
        Session.Resize(240, 25);
        Session.SendText('for %I in (sudo.exe) do @echo __SUDO_PATH__%~$PATH:I' + #13);
        Expected := '__SUDO_PATH__' + TPath.Combine(ExtractFilePath(ParamStr(0)), 'sudo.exe');
        Deadline := GetTickCount64 + 10000;
        Repeat
          Session.Poll;
          If Pos(LowerCase(Expected), LowerCase(Session.Buffer.Text)) > 0 Then
            Break;
          Sleep(10);
        Until GetTickCount64 >= Deadline;
        Assert.IsTrue(Pos(LowerCase(Expected), LowerCase(Session.Buffer.Text)) > 0, Session.Buffer.Text);
      Finally
        Session.Free;
        Settings.Free;
      End;
    End;

  Procedure TElevationTests.CancelledElevationReleasesHandles;
    Var
      Before  : Cardinal;
      After   : Cardinal;
      i       : Integer;
      Session : TCancelledBroker;
    Begin
      Win32Check(GetProcessHandleCount(GetCurrentProcess, Before));
      For i := 1 To 5 Do
        Assert.WillRaise(Procedure
        Begin Session := TCancelledBroker.Create(GetEnvironmentVariable('COMSPEC'), '/d', GetCurrentDir, 80, 24); Session.Free; End, EAbort);
      Win32Check(GetProcessHandleCount(GetCurrentProcess, After));
      Assert.IsTrue(After <= Before + 1, Format('Handles %d -> %d', [Before, After]));
    End;

  Procedure TElevationTests.RejectInvalidWorkerArguments;
    Var
      Code : Integer;
    Begin
      Assert.WillRaise(Procedure
      Begin TryRunConPtyWorker(TArray<String>.Create('--conpty-worker', '../other', '1'), Code); End, EArgumentException);
    End;

  Procedure TElevationTests.AdministratorMenusMatchNormalShells;
    Var
      Main     : TfrmMain;
      Settings : TGuakeSettings;
      i        : Integer;
    Begin
      Settings := TGuakeSettings.Create(TPath.Combine(TPath.GetTempPath, TPath.GetRandomFileName));
      Main     := Nil;
      Try
        Main := TfrmMain.Create(Nil);
        Main.Bind(Settings);
        Assert.AreEqual(4, Main.miNewAdminShellTab.Count);
        Assert.AreEqual(4, Main.miPopupAdminShell.Count);
        Assert.AreEqual(Main.miNewShellTab.MenuIndex + 1, Main.miNewAdminShellTab.MenuIndex);
        For i := 0 To 3 Do
          Begin
            Assert.AreEqual(Main.miNewShellTab[i].Caption, Main.miNewAdminShellTab[i].Caption);
            Assert.AreEqual(Main.miNewShellTab[i].Tag, Main.miNewAdminShellTab[i].Tag);
            Assert.IsTrue(Assigned(Main.miNewAdminShellTab[i].OnClick));
          End;
      Finally
        Main.Free;
        Settings.Free;
      End;
    End;

  Procedure TElevationTests.AdministratorTabUsesSameWindow;
    Var
      Main           : TfrmMain;
      Settings       : TGuakeSettings;
      OriginalWindow : THandle;
      Deadline       : UInt64;
    Begin
      Assert.IsFalse(ProcessIsElevated, 'Run this interactive test from a normal console');
      Settings                              := TGuakeSettings.Create(TPath.Combine(TPath.GetTempPath, TPath.GetRandomFileName));
      Settings.General.DefaultShell         := 'cmd';
      Settings.General.UseTrayicon          := False;
      Settings.General.UsePopup             := False;
      Settings.Keybindings.Global.ShowHide  := 'disabled';
      Settings.Keybindings.Global.ShowFocus := 'disabled';
      Main                                  := Nil;
      Try
        Main := TfrmMain.Create(Nil);
        Main.Bind(Settings);
        Main.StartTerminal;
        OriginalWindow := Main.Handle;
        Main.AdminShellTabClick(Main.miAdminPowerShell);
        Assert.AreEqual(2, Main.Controller.Count);
        Assert.IsTrue(OriginalWindow = THandle(Main.Handle));
        Assert.IsTrue(Main.Controller.ActiveSession.Elevated);
        Assert.IsFalse(Main.Controller.Tabs[0].Root.Session.Elevated);
        Assert.IsFalse(ProcessIsElevated);
        Deadline := GetTickCount64 + 15000;
        Repeat
          Main.Controller.Poll;
          If Pos('PS ', Main.Controller.ActiveSession.Buffer.Text) > 0 Then
            Break;
          Sleep(20);
        Until GetTickCount64 >= Deadline;
        Main.Controller.ActiveSession.SendText('[Console]::Write(''__TAB_ADMIN__'' + [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))' + #13);
        Deadline := GetTickCount64 + 15000;
        Repeat
          Main.Controller.Poll;
          If Pos('__TAB_ADMIN__True', Main.Controller.ActiveSession.Buffer.Text) > 0 Then
            Break;
          Sleep(20);
        Until GetTickCount64 >= Deadline;
        Assert.IsTrue(Pos('__TAB_ADMIN__True', Main.Controller.ActiveSession.Buffer.Text) > 0,
        Main.Controller.ActiveSession.Buffer.Text);
        Assert.IsTrue(Pos('[Administrator]', Main.Controller.ActiveTab.Title) > 0);
      Finally
        Main.Free;
        Settings.Free;
      End;
    End;

Initialization
  TDUnitX.RegisterTestFixture(TElevationTests);

End.
