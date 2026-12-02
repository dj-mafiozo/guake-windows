{$StackFrames On}

/// <summary>Uruchamia scenariusze DUnitX z raportem XML i kodem błędu oraz izolowane pomocniki testowe.</summary>
Program GuakeTests;

{$APPTYPE CONSOLE}
{$R *.res}

Uses
  StackTrace               In '..\Vendor\stacktrace\source\StackTrace.pas',
  Guake.IPC.Tests          In 'Guake.IPC.Tests.pas',
  Guake.Updates.Tests      In 'Guake.Updates.Tests.pas',
  Guake.Updates            In '..\Integration\Guake.Updates.pas',
  Guake.Elevation.Tests    In 'Guake.Elevation.Tests.pas',
  Guake.CommandLine        In '..\Integration\Guake.CommandLine.pas',
  Guake.IPC                In '..\Integration\Guake.IPC.pas',
  Guake.WindowsIntegration In '..\Integration\Guake.WindowsIntegration.pas',
  Guake.ProjectConfig      In '..\Integration\Guake.ProjectConfig.pas',
  Guake.Unicode            In '..\Terminal\Guake.Unicode.pas',
  Guake.Composition        In '..\Appearance\Guake.Composition.pas',
  Guake.Colors             In '..\Appearance\Guake.Colors.pas',
  Guake.AnimatedBackground In '..\Appearance\Guake.AnimatedBackground.pas',
  Guake.Links              In '..\Terminal\Guake.Links.pas',
  Guake.QuickOpen          In '..\Terminal\Guake.QuickOpen.pas',
  Guake.Resources          In '..\Resources\Guake.Resources.pas',
  Guake.ConPTY             In '..\Terminal\Guake.ConPTY.pas',
  Guake.Elevation          In '..\Integration\Guake.Elevation.pas',
  Guake.Sudo               In '..\Launchers\Guake.Sudo.pas',
  Guake.VT                 In '..\Terminal\Guake.VT.pas',
  Guake.Sessions           In '..\Terminal\Guake.Sessions.pas',
  Guake.Keybindings        In '..\Terminal\Guake.Keybindings.pas',
  fraTerminalU             In '..\Frames\fraTerminalU.pas',
  fraSplitU                In '..\Frames\fraSplitU.pas',
  Guake.Terminal.Tests     In 'Guake.Terminal.Tests.pas',
  Vcl.Forms,
  Guake.Preferences.Tests  In 'Guake.Preferences.Tests.pas',
  frmAboutU                In '..\Forms\frmAboutU.pas',
  frmSearchU               In '..\Forms\frmSearchU.pas',
  frmRenameU               In '..\Forms\frmRenameU.pas',
  frmConfirmU              In '..\Forms\frmConfirmU.pas',
  frmMainU                 In '..\Forms\frmMainU.pas',
  dmDialogsU               In '..\DataModules\dmDialogsU.pas',

  Guake.Palettes           In '..\Appearance\Guake.Palettes.pas',
  frmPreferencesU          In '..\Forms\frmPreferencesU.pas',
  System.SysUtils, System.JSON,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.XML.NUnit,
  Guake.Services.Tests     In 'Guake.Services.Tests.pas',
  Guake.Localization       In '..\Localization\Guake.Localization.pas',
  Guake.Logging            In '..\Diagnostics\Guake.Logging.pas',
  Guake.Core.Tests         In 'Guake.Core.Tests.pas',
  Guake.Settings           In '..\Settings\Guake.Settings.pas',
  Guake.Shells             In '..\Terminal\Guake.Shells.pas',
  VersionU                 In '..\Common\VersionU.pas';

Var
  /// <summary>Właściciel wykonania scenariuszy i ich loggerów.</summary>
  Runner     : ITestRunner;
/// <summary>Wyniki scenariuszy określające kod zakończenia runnera.</summary>
  Results    : IRunResults;
/// <summary>Logger oryginalnego stosu nieobsłużonego wyjątku testów.</summary>
  Log        : TGuakeLog;
/// <summary>Pełne argv programu, także dla izolowanego pomocnika transportu.</summary>
  Arguments  : TArray<String>;
/// <summary>Kod zakończenia procesu pomocnika.</summary>
  WorkerCode : Integer;
/// <summary>Własna tablica JSON argumentów odbieranych przez pomocnik testowy.</summary>
  Values     : TJSONArray;
/// <summary>Indeks argumentu kopiowanego bez zmiany jego zawartości.</summary>
  i          : Integer;

Begin
  Try
    Arguments := WindowsArguments;
    If TryRunConPtyWorker(Arguments, WorkerCode, False) Then
      Halt(WorkerCode);
    If (Length(Arguments) > 0) And (Arguments[0] = '--elevation-test-argv') Then
      Begin
        Values := TJSONArray.Create;
        For i  := 1 To High(Arguments) Do
          Values.Add(Arguments[i]);
        WriteCommandLineMessage('__ARGV__' + Values.ToJSON);
        Values.Free;
        Halt(23);
      End;
    Application.Initialize;
    TDUnitX.CheckCommandLine;
    Runner                  := TDUnitX.CreateRunner;
    Runner.UseRTTI          := True;
    Runner.FailsOnNoAsserts := True;
    Runner.AddLogger(TDUnitXConsoleLogger.Create(True));
    Runner.AddLogger(TDUnitXXMLNUnitFileLogger.Create(ExtractFilePath(ParamStr(0)) + 'test-results.xml'));
    Results := Runner.Execute;
    If Not Results.AllPassed Then
      ExitCode := 1;
  Except
    On E : Exception Do
      Begin
        Log := TGuakeLog.Create(ExtractFilePath(ParamStr(0)) + 'exceptions.log');
        Try
          Log.TryLogException(E, 'DUnitX runner');
        Finally
          Log.Free;
        End;
        Writeln(E.ClassName, ': ', E.Message);
        ExitCode := 2;
      End;
  End;
End.
