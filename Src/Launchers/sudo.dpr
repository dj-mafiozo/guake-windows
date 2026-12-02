{$StackFrames On}
/// <summary>Uruchamia pełne polecenie albo interaktywną powłokę przez UAC, zachowując argumenty i kod zakończenia.</summary>
Program sudo;
{$APPTYPE CONSOLE}
{$R *.res}

Uses
  StackTrace        In '..\Vendor\stacktrace\source\StackTrace.pas',
  System.SysUtils, System.IOUtils,
  Guake.Logging     In '..\Diagnostics\Guake.Logging.pas',
  Guake.Sudo        In 'Guake.Sudo.pas',
  Guake.Elevation   In '..\Integration\Guake.Elevation.pas',
  Guake.ConPTY      In '..\Terminal\Guake.ConPTY.pas',
  Guake.Shells      In '..\Terminal\Guake.Shells.pas',
  Guake.IPC         In '..\Integration\Guake.IPC.pas',
  Guake.CommandLine In '..\Integration\Guake.CommandLine.pas',
  Guake.Colors      In '..\Appearance\Guake.Colors.pas',
  VersionU          In '..\Common\VersionU.pas';

Var
  /// <summary>Pełne argumenty Windows z CommandLineToArgvW.</summary>
  Arguments : TArray<String>;
/// <summary>Kod zakończenia wewnętrznego pomocnika.</summary>
  Code      : Integer;
/// <summary>Logger oryginalnego stosu błędu wrappera.</summary>
  Log       : TGuakeLog;

Begin
  Try
    Arguments := WindowsArguments;
    If TryRunConPtyWorker(Arguments, Code) Then
      ExitCode := Code
    Else If (Length(Arguments) = 1) And (Arguments[0] = '--version') Then
      Writeln('Guake sudo ' + ExeVersionInfo.FileVersion)
    Else If (Length(Arguments) = 0) Or ((Length(Arguments) = 1) And (Arguments[0] = '--help')) Then
      Writeln('sudo [--] program [arguments...] | sudo -s [command arguments...]')
    Else
      ExitCode := RunSudo(Arguments);
  Except
    On E : Exception Do
      Begin
        Try
          Log := TGuakeLog.Create(TPath.Combine(GetEnvironmentVariable('APPDATA'), 'Guake\sudo.log'));
          Try
            Log.TryLogException(E, 'sudo');
          Finally
            Log.Free;
          End;
        Except
        End;
        Writeln(ErrOutput, E.ClassName + ': ' + E.Message);
        ExitCode := 1;
      End;
  End;
End.
