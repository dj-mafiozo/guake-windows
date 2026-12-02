{$StackFrames On}
/// <summary>Sprawdza i przygotowuje aktualizację poza wątkiem VCL, a instalację wykonuje przy następnym uruchomieniu Guake.</summary>
Unit Guake.Updates;

Interface

  Uses
    Winapi.Windows, System.SysUtils;

  Type
    /// <summary>Zarządza jednym asynchronicznym sprawdzeniem GitHub i zweryfikowaną paczką instalowaną przy kolejnym uruchomieniu.</summary>
    /// <remarks>Wywoływać wyłącznie w wątku VCL. Zadanie procesów kończy niedokończone pobieranie przy wyłączeniu opcji lub zamknięciu.</remarks>
    TGuakeUpdater = Class
      Private
        /// <summary>Własny uchwyt sprawdzającego procesu PowerShell.</summary>
        fProcess   : THandle;
        /// <summary>Własne zadanie zabijające proces pobierania po zamknięciu uchwytu.</summary>
        fJob       : THandle;
        /// <summary>Prywatny katalog pojedynczego sprawdzenia w LOCALAPPDATA.</summary>
        fStage     : String;
        /// <summary>Termin kolejnego sprawdzenia w milisekundach GetTickCount64.</summary>
        fNextCheck : UInt64;
        /// <summary>Ostateczny termin zakończenia pojedynczego sprawdzenia, także przy powolnym strumieniu sieciowym.</summary>
        fDeadline  : UInt64;
        /// <summary>True oznacza kompletną zweryfikowaną paczkę z manifestem.</summary>
        fReady     : Boolean;
        /// <summary>Kończy niedokończone sprawdzanie i zwalnia uchwyty bez instalacji.</summary>
        Procedure Cancel;
        /// <summary>Rozpoczyna ukryty proces przygotowania paczki, dziedziczący wyłącznie jawne argumenty.</summary>
        Procedure Start;
        /// <summary>Odczytuje wynik zakończonego procesu i zwalnia jego uchwyty.</summary>
        /// <returns>Numer przygotowanej wersji lub pusty ciąg, jeśli nie znaleziono aktualizacji.</returns>
        /// <exception cref="Exception">Pobieranie lub walidacja paczki zakończyły się błędem.</exception>
        Function  Complete : String;
      Public
        /// <summary>Anuluje pobieranie; destruktor nigdy sam nie instaluje plików.</summary>
        Destructor     Destroy; Override;
        /// <summary>Sprawdza stan bez oczekiwania na sieć; uruchamia sprawdzanie raz na dobę od włączenia opcji.</summary>
        /// <param name="Enabled">False anuluje bieżące sprawdzanie i zeruje harmonogram.</param>
        /// <returns>Nowo przygotowany numer wersji do powiadomienia użytkownika albo pusty ciąg.</returns>
        /// <exception cref="Exception">Nie udało się uruchomić pomocnika lub przygotować paczki; następna próba nastąpi po dobie.</exception>
        Function       Tick               (Enabled : Boolean)                                                                : String;
        /// <summary>Wyszukuje gotową, nowszą paczkę aktualizacji w katalogu pamięci podręcznej dla docelowej instalacji.</summary>
        /// <param name="UpdatesRoot">Katalog nadrzędny pamięci podręcznej aktualizacji.</param>
        /// <param name="TargetDirectory">Katalog docelowej instalacji Guake.</param>
        /// <param name="CurrentVersion">Aktualnie uruchomiona wersja aplikacji.</param>
        /// <returns>Ścieżka wybranego katalogu aktualizacji albo pusty ciąg.</returns>
        Class Function FindPendingStage   (Const UpdatesRoot, TargetDirectory, CurrentVersion : String)                      : String; Static;
        /// <summary>Uruchamia instalator oczekującej aktualizacji, który po zakończeniu tego procesu podmienia pliki i uruchamia nową wersję.</summary>
        /// <param name="TargetDirectory">Katalog docelowej instalacji Guake.</param>
        /// <param name="CurrentVersion">Aktualnie uruchomiona wersja aplikacji.</param>
        /// <param name="Arguments">Oryginalne argumenty wiersza poleceń przekazywane ponownie uruchamianej aplikacji.</param>
        /// <returns>True, gdy uruchomiono instalator i bieżący proces powinien natychmiast się zakończyć.</returns>
        Class Function TryInstallOnStartup(Const TargetDirectory, CurrentVersion : String; Const Arguments : TArray<String>) : Boolean; Static;
    End;

Implementation

  Uses
    System.Classes, System.IOUtils, System.JSON, Winapi.ShellAPI, Guake.Shells, VersionU;

/// <summary>Tworzy anonimowe zadanie Windows bez dziedziczenia uchwytu.</summary>
/// <param name="Attributes">Nil wybiera domyślne zabezpieczenia.</param>
/// <param name="Name">Nil tworzy zadanie anonimowe.</param>
/// <returns>Własny uchwyt albo zero przy błędzie WinAPI.</returns>

  Function CreateUpdateJob(Attributes : Pointer; Name : PChar) : THandle; Stdcall; External 'kernel32.dll' Name 'CreateJobObjectW';

/// <summary>Odnajduje systemowy PowerShell 64-bit bez korzystania z PATH użytkownika.</summary>
/// <returns>Pełna ścieżka PowerShell w katalogu systemowym.</returns>

  Function PowerShellPath : String;
    Var
      Buffer : Array[0..MAX_PATH] Of Char;
    Begin
      Win32Check(GetSystemDirectory(Buffer, Length(Buffer)) > 0);
      Result := TPath.Combine(String(Buffer), 'WindowsPowerShell\v1.0\powershell.exe');
    End;

/// <summary>Parsuje czteroczłonowy numer wersji do porównania numerycznego.</summary>
/// <param name="Value">Tekst wersji w formacie Major.Minor.Release.Build.</param>
/// <param name="Parts">Wyjściowe cztery składowe liczbowe.</param>
/// <returns>True dla poprawnego czteroczłonowego numeru wersji.</returns>

  Function TryParseVersion(Const Value : String; Out Parts : TArray<Integer>) : Boolean;
    Var
      Tokens : TArray<String>;
      i      : Integer;
    Begin
      Result := False;
      Tokens := Trim(Value).Split(['.']);
      If Length(Tokens) <> 4 Then
        Exit;
      SetLength(Parts, 4);
      For i := 0 To 3 Do
        If Not TryStrToInt(Tokens[i], Parts[i]) Or (Parts[i] < 0) Then
          Exit;
      Result := True;
    End;

/// <summary>Porównuje numerycznie dwie czteroczłonowe wersje.</summary>
/// <param name="Left">Pierwszy numer wersji.</param>
/// <param name="Right">Drugi numer wersji.</param>
/// <returns>Wartość dodatnia, gdy Left jest nowsza niż Right.</returns>

  Function CompareVersion(Const Left, Right : String) : Integer;
    Var
      a : TArray<Integer>;
      b : TArray<Integer>;
      i : Integer;
    Begin
      Result := 0;
      If Not TryParseVersion(Left, a) Or Not TryParseVersion(Right, b) Then
        Exit;
      For i := 0 To 3 Do
        If a[i] <> b[i] Then
          Exit(a[i] - b[i]);
    End;

  Procedure TGuakeUpdater.Cancel;
    Begin
      If fJob <> 0 Then
        CloseHandle(fJob);
      fJob := 0;
      If fProcess <> 0 Then
        CloseHandle(fProcess);
      fProcess := 0;
      fReady   := False;
    End;

  Destructor TGuakeUpdater.Destroy;
    Begin
      Cancel;
      Inherited;
    End;

  Procedure TGuakeUpdater.Start;
    Var
      Id      : TGUID;
      Command : String;
      Startup : TStartupInfo;
      Process : TProcessInformation;
      Limits  : TJobObjectExtendedLimitInformation;
    Begin
      CreateGUID(Id);
      fStage := TPath.Combine(GetEnvironmentVariable('LOCALAPPDATA'), 'Guake\Updates\' + Copy(GUIDToString(Id), 2, 36));
      ForceDirectories(fStage);
      TFile.Copy(TPath.Combine(ExtractFilePath(ParamStr(0)), 'Guake-Update.ps1'), TPath.Combine(fStage, 'Guake-Update.ps1'));
      Command := QuoteProcessArgument(PowerShellPath) + ' -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File ' +
      QuoteProcessArgument(TPath.Combine(fStage, 'Guake-Update.ps1')) + ' -Mode Check -StageDirectory ' + QuoteProcessArgument(fStage) +
      ' -TargetDirectory ' + QuoteProcessArgument(ExtractFileDir(ParamStr(0))) + ' -CurrentVersion ' + QuoteProcessArgument(ExeVersionInfo.FileVersion);
      UniqueString(Command);
      FillChar(Startup, SizeOf(Startup), 0);
      FillChar(Process, SizeOf(Process), 0);
      Startup.cb := SizeOf(Startup);
      fJob       := CreateUpdateJob(Nil, Nil);
      Win32Check(fJob <> 0);
      Try
        FillChar(Limits, SizeOf(Limits), 0);
        Limits.BasicLimitInformation.LimitFlags := $2000;
        Win32Check(SetInformationJobObject(fJob, JobObjectExtendedLimitInformation, @Limits, SizeOf(Limits)));
        Win32Check(CreateProcess(Nil, PChar(Command), Nil, Nil, False, CREATE_NO_WINDOW Or CREATE_SUSPENDED, Nil, Nil, Startup, Process));
        Win32Check(AssignProcessToJobObject(fJob, Process.hProcess));
        Win32Check(ResumeThread(Process.hThread) <> DWORD( -1));
        fProcess         := Process.hProcess;
        Process.hProcess := 0;
      Except
        If Process.hProcess <> 0 Then
          TerminateProcess(Process.hProcess, 1);
        If Process.hThread <> 0 Then
          CloseHandle(Process.hThread);
        If Process.hProcess <> 0 Then
          CloseHandle(Process.hProcess);
        Cancel;
        Raise;
      End;
      If Process.hThread <> 0 Then
        CloseHandle(Process.hThread);
      If Process.hProcess <> 0 Then
        CloseHandle(Process.hProcess);
      fDeadline := GetTickCount64 + 180000;
    End;

  Function TGuakeUpdater.Complete : String;
    Var
      Data     : TJSONObject;
      FileName : String;
      Code     : Cardinal;
      Stream   : TFileStream;
    Begin
      Result := '';
      GetExitCodeProcess(fProcess, Code);
      Cancel;
      FileName := TPath.Combine(fStage, 'result.json');
      If Not TFile.Exists(FileName) Then
        Raise Exception.Create('Update check failed; see ' + fStage);
      Stream := TFileStream.Create(FileName, fmOpenRead Or fmShareDenyWrite);
      Try
        If Stream.Size > 65536 Then
          Raise Exception.Create('Invalid update result');
      Finally
        Stream.Free;
      End;
      Data := TJSONObject.ParseJSONValue(TFile.ReadAllText(FileName)) As TJSONObject;
      Try
        If (Data = Nil) Or (Data.GetValue('Status') = Nil) Then
          Raise Exception.Create('Invalid update result');
        If (Data.GetValue('Status').Value = 'error') Or (Code <> 0) Then
          Raise Exception.Create('Update check failed; see ' + TPath.Combine(fStage, 'update.log'));
        fReady := (Data.GetValue('Status').Value = 'ready') And TFile.Exists(TPath.Combine(fStage, 'manifest.json'));
        If fReady Then
          Result := Data.GetValue('Version').Value;
      Finally
        Data.Free;
      End;
    End;

  Function TGuakeUpdater.Tick(Enabled : Boolean) : String;
    Begin
      Result := '';
      If Not Enabled Then
        Begin
          Cancel;
          fNextCheck := 0;
          Exit;
        End;
      If fProcess <> 0 Then
        Begin
          If GetTickCount64 > fDeadline Then
            Begin
              Cancel;
              Raise Exception.Create('Update check timed out');
            End;
          If WaitForSingleObject(fProcess, 0) <> WAIT_TIMEOUT Then
            Result := Complete;
          Exit;
        End;
      If Not fReady And (GetTickCount64 >= fNextCheck) Then
        Begin
          fNextCheck := GetTickCount64 + UInt64(86400000);
          Start;
        End;
    End;

    Class Function TGuakeUpdater.FindPendingStage(Const UpdatesRoot, TargetDirectory, CurrentVersion : String) : String;

  Var
    Directory        : String;
    NormalizedTarget : String;
    BestVersion      : String;
    ManifestFile     : String;
    ResultFile       : String;
    ScriptFile       : String;
    Manifest         : TJSONObject;
    ResultData       : TJSONObject;
    StageTarget      : String;
    StageVersion     : String;
    Parts            : TArray<Integer>;

Begin
  Result := '';
  If (UpdatesRoot = '') Or Not TDirectory.Exists(UpdatesRoot) Or Not TryParseVersion(CurrentVersion, Parts) Then
    Exit;
  NormalizedTarget := ExcludeTrailingPathDelimiter(ExpandFileName(TargetDirectory));
  BestVersion      := CurrentVersion;
  For Directory In TDirectory.GetDirectories(UpdatesRoot) Do
    Begin
      If TFile.Exists(TPath.Combine(Directory, 'installed.txt')) Or TFile.Exists(TPath.Combine(Directory, 'failed.txt')) Then
        Continue;
      ManifestFile := TPath.Combine(Directory, 'manifest.json');
      ResultFile   := TPath.Combine(Directory, 'result.json');
      ScriptFile   := TPath.Combine(Directory, 'Guake-Update.ps1');
      If Not TFile.Exists(ManifestFile) Or Not TFile.Exists(ResultFile) Or Not TFile.Exists(ScriptFile) Then
        Continue;
      Try
        ResultData := TJSONObject.ParseJSONValue(TFile.ReadAllText(ResultFile, TEncoding.UTF8)) As TJSONObject;
        Try
          If (ResultData = Nil) Or (ResultData.GetValue('Status') = Nil) Or (ResultData.GetValue('Status').Value <> 'ready') Then
            Continue;
        Finally
          ResultData.Free;
        End;
        Manifest := TJSONObject.ParseJSONValue(TFile.ReadAllText(ManifestFile, TEncoding.UTF8)) As TJSONObject;
        Try
          If (Manifest = Nil) Or (Manifest.GetValue('Target') = Nil) Or (Manifest.GetValue('Version') = Nil) Then
            Continue;
          StageTarget  := ExcludeTrailingPathDelimiter(ExpandFileName(Manifest.GetValue('Target').Value));
          StageVersion := Manifest.GetValue('Version').Value;
          If Not SameText(StageTarget, NormalizedTarget) Then
            Continue;
          If Not TryParseVersion(StageVersion, Parts) Then
            Continue;
          If CompareVersion(StageVersion, BestVersion) > 0 Then
            Begin
              BestVersion := StageVersion;
              Result      := Directory;
            End;
        Finally
          Manifest.Free;
        End;
      Except
        Continue;
      End;
    End;
End;

    Class Function TGuakeUpdater.TryInstallOnStartup(Const TargetDirectory, CurrentVersion : String; Const Arguments : TArray<String>) : Boolean;

  Var
    Stage        : String;
    Info         : TShellExecuteInfo;
    Parameters   : String;
    Exe          : String;
    Probe        : String;
    Stream       : TFileStream;
    Verb         : PChar;
    RelaunchData : TJSONObject;
    ArgsArray    : TJSONArray;
    Arg          : String;

Begin
  Result := False;
  Stage  := FindPendingStage(TPath.Combine(GetEnvironmentVariable('LOCALAPPDATA'), 'Guake\Updates'), TargetDirectory, CurrentVersion);
  If Stage = '' Then
    Exit;
  RelaunchData := TJSONObject.Create;
  Try
    RelaunchData.AddPair('Executable', ParamStr(0));
    ArgsArray := TJSONArray.Create;
    For Arg In Arguments Do
      ArgsArray.Add(Arg);
    RelaunchData.AddPair('Arguments', ArgsArray);
    TFile.WriteAllText(TPath.Combine(Stage, 'relaunch.json'), RelaunchData.ToJSON, TEncoding.UTF8);
  Finally
    RelaunchData.Free;
  End;
  Exe        := PowerShellPath;
  Parameters := '-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File ' +
  QuoteProcessArgument(TPath.Combine(Stage, 'Guake-Update.ps1')) + ' -Mode Install -StageDirectory ' + QuoteProcessArgument(Stage) +
  ' -TargetDirectory ' + QuoteProcessArgument(TargetDirectory) + ' -ParentId ' + UIntToStr(GetCurrentProcessId) +
  ' -RelaunchExecutable ' + QuoteProcessArgument(ParamStr(0));
  Verb  := 'open';
  Probe := TPath.Combine(TargetDirectory, '.guake-write-' + ExtractFileName(Stage));
  Try
    Stream := TFileStream.Create(Probe, fmCreate);
    Stream.Free;
    TFile.Delete(Probe);
  Except
    Verb := 'runas';
  End;
  FillChar(Info, SizeOf(Info), 0);
  Info.cbSize       := SizeOf(Info);
  Info.fMask        := SEE_MASK_NOASYNC Or SEE_MASK_FLAG_NO_UI;
  Info.lpVerb       := Verb;
  Info.lpFile       := PChar(Exe);
  Info.lpParameters := PChar(Parameters);
  Info.nShow        := SW_HIDE;
  Result            := ShellExecuteEx(@Info);
End;

End.
