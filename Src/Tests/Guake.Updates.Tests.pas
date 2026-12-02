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
        Updater.InstallOnExit;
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

Initialization
  TDUnitX.RegisterTestFixture(TUpdateTests);

End.
