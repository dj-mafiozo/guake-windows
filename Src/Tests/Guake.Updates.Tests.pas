{$StackFrames On}
/// <summary>Sprawdza metadane aktualizacji, archiwum, odroczoną instalację i zachowanie danych użytkownika.</summary>
Unit Guake.Updates.Tests;

Interface

  Uses
    DUnitX.TestFramework;

  Type

    [TestFixture]
    /// <summary>Izolowane scenariusze aktualizacji; nie instalują plików do działającej aplikacji ani nie korzystają z sieci.</summary>
    TUpdateTests = Class
      Public
        /// <summary>Uruchamia scenariusz pomocnika w tymczasowych katalogach i sprawdza jego kod oraz potwierdzenie.</summary>
        /// <param name="Scenario">Metadata, Archive, Install, Rollback albo Wait; żaden przypadek nie dotyka instalacji użytkownika.</param>
        [TestCase('Wersje i źródło', 'Metadata')] [TestCase('SHA i archiwum', 'Archive')] [TestCase('Instalacja i dane', 'Install')] [TestCase('Odtwarzanie po błędzie', 'Rollback')] [TestCase('Oczekiwanie na zamknięcie', 'Wait')] Procedure ScriptScenario(Const Scenario : String);
        /// <summary>Sprawdza domyślne wyłączenie, zapis INI, powiązanie DFM i brak procesów przy wyłączonej opcji.</summary>
        [Test] Procedure SettingAndDisabledUpdater;
        /// <summary>Sprawdza wybór najnowszej gotowej paczki przy uruchomieniu i pomijanie zainstalowanych, błędnych oraz starszych wydań.</summary>
        [Test] Procedure PendingStageSelectionForStartup;
    End;

Implementation

  Uses
    Winapi.Windows, System.SysUtils, System.IOUtils, Guake.Settings, Guake.Updates,
    Guake.ConPTY, Guake.Shells, Guake.VT, frmPreferencesU;

  Procedure TUpdateTests.ScriptScenario(Const Scenario : String);
    Var
      Script   : String;
      Main     : String;
      Args     : String;
      Session  : TConPtySession;
      Buffer   : TTerminalBuffer;
      Deadline : UInt64;
    Begin
      Script := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\Src\Tests\Test-Updates.ps1'));
      Main   := GetEnvironmentVariable('GUAKE_TEST_EXE');
      If Main = '' Then
        Main := ParamStr(0);
      Args   := '-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File ' + QuoteProcessArgument(Script) +
      ' -Scenario ' + QuoteProcessArgument(Scenario) + ' -MainExecutable ' + QuoteProcessArgument(Main);
      Session := Nil;
      Buffer  := TTerminalBuffer.Create(240, 40);
      Try
        Session  := TConPtySession.Create(TShellProfile.Resolve(gsPowerShell).Executable, Args, GetCurrentDir, 240, 40);
        Deadline := GetTickCount64 + 40000;
        While Session.Running And (GetTickCount64 < Deadline) Do
          Begin
            Buffer.Feed(Session.ReadAvailable);
            Sleep(10);
          End;
        Assert.IsFalse(Session.Running, Buffer.Text);
        Session.CompleteOutput;
        Buffer.Feed(Session.ReadAvailable);
        Assert.AreEqual(Cardinal(0), Session.ExitCode, Buffer.Text);
        Assert.IsTrue(Pos('UPDATE_TEST_OK:' + Scenario, Buffer.Text) > 0, Buffer.Text);
      Finally
        Session.Free;
        Buffer.Free;
      End;
    End;

  Procedure TUpdateTests.SettingAndDisabledUpdater;
    Var
      Settings    : TGuakeSettings;
      Preferences : TfrmPreferences;
      Updater     : TGuakeUpdater;
      FileName    : String;
      Before      : Cardinal;
      After       : Cardinal;
    Begin
      FileName    := TPath.Combine(TPath.GetTempPath, TPath.GetRandomFileName);
      Settings    := TGuakeSettings.Create(FileName);
      Preferences := Nil;
      Updater     := TGuakeUpdater.Create;
      Try
        Assert.IsFalse(Settings.General.AutoUpdate);
        Settings.SetValue(gskGeneralAutoUpdate, 'true');
        Settings.Save;
        Settings.Free;
        Settings := Nil;
        Settings := TGuakeSettings.Create(FileName);
        Settings.Reload;
        Assert.IsTrue(Settings.General.AutoUpdate);
        Preferences := TfrmPreferences.Create(Nil);
        Preferences.Bind(Settings, Nil, Nil);
        Assert.IsTrue(Ord(gskGeneralAutoUpdate) + 1 = Preferences.ctlAutoUpdate.Tag);
        Assert.IsTrue(Preferences.ctlAutoUpdate.Checked);
        GetProcessHandleCount(GetCurrentProcess, Before);
        Assert.AreEqual('', Updater.Tick(False));
        GetProcessHandleCount(GetCurrentProcess, After);
        Assert.AreEqual(Before, After);
      Finally
        Preferences.Free;
        Updater.Free;
        Settings.Free;
        If TFile.Exists(FileName) Then
          TFile.Delete(FileName);
      End;
    End;

  Procedure TUpdateTests.PendingStageSelectionForStartup;
    Var
      Root      : String;
      Target    : String;
      OtherDir  : String;
      StageOld  : String;
      StageDone : String;
      StageFail : String;
      StageNew  : String;
      StageHigh : String;
      StageDiff : String;

      Procedure WriteStage(Const Dir, Version, StageTarget : String; Installed, Failed : Boolean);
        Begin
          ForceDirectories(Dir);
          TFile.WriteAllText(TPath.Combine(Dir, 'Guake-Update.ps1'), '# stub', TEncoding.UTF8);
          TFile.WriteAllText(TPath.Combine(Dir, 'result.json'), '{"Status":"ready","Version":"' + Version + '"}', TEncoding.UTF8);
          TFile.WriteAllText(TPath.Combine(Dir, 'manifest.json'),
          '{"Version":"' + Version + '","Target":"' + StringReplace(StageTarget, '\', '\\', [rfReplaceAll]) + '","Files":[]}', TEncoding.UTF8);
          If Installed Then
            TFile.WriteAllText(TPath.Combine(Dir, 'installed.txt'), 'installed', TEncoding.UTF8);
          If Failed Then
            TFile.WriteAllText(TPath.Combine(Dir, 'failed.txt'), 'failed', TEncoding.UTF8);
        End;

    Begin
      Root      := TPath.Combine(TPath.GetTempPath, 'Guake-Stage-Test-' + TPath.GetRandomFileName);
      Target    := TPath.Combine(Root, 'app');
      OtherDir  := TPath.Combine(Root, 'other');
      StageOld  := TPath.Combine(Root, 'updates\old');
      StageDone := TPath.Combine(Root, 'updates\done');
      StageFail := TPath.Combine(Root, 'updates\fail');
      StageNew  := TPath.Combine(Root, 'updates\new');
      StageHigh := TPath.Combine(Root, 'updates\high');
      StageDiff := TPath.Combine(Root, 'updates\diff');
      Try
        ForceDirectories(Target);
        ForceDirectories(OtherDir);
        WriteStage(StageOld, '1.0.68.101', Target, False, False);
        WriteStage(StageDone, '1.0.90.100', Target, True, False);
        WriteStage(StageFail, '1.0.95.100', Target, False, True);
        WriteStage(StageDiff, '1.0.99.100', OtherDir, False, False);
        Assert.AreEqual('', TGuakeUpdater.FindPendingStage(TPath.Combine(Root, 'updates'), Target, '1.0.68.101'));
        WriteStage(StageNew, '1.0.69.102', Target, False, False);
        WriteStage(StageHigh, '1.0.70.103', Target, False, False);
        Assert.AreEqual(StageHigh, TGuakeUpdater.FindPendingStage(TPath.Combine(Root, 'updates'), Target, '1.0.68.101'));
      Finally
        If TDirectory.Exists(Root) Then
          TDirectory.Delete(Root, True);
      End;
    End;

Initialization
  TDUnitX.RegisterTestFixture(TUpdateTests);

End.
