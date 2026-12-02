{$StackFrames On}
/// <summary>Przygotowuje pełne argv Windows dla sudo oraz przekazuje konsolę do pojedynczej sesji UAC.</summary>
Unit Guake.Sudo;

Interface

  Uses
    System.SysUtils, Guake.Shells;

/// <summary>Buduje polecenie administratora bez łączenia ani ponownego dzielenia argumentów.</summary>
/// <param name="Arguments">Pełne argv po sudo.exe; obsługuje -- i -s, również puste argumenty i Unicode.</param>
/// <param name="Shell">Powłoka dla -s; pusty ciąg wybiera SHELL, a następnie COMSPEC.</param>
/// <returns>Program i poprawnie cytowane argumenty Windows.</returns>
/// <exception cref="EArgumentException">Brakuje polecenia lub użyto nieobsługiwanej opcji.</exception>
/// <exception cref="EFileNotFoundException">Nie znaleziono programu ani powłoki.</exception>

  Function SudoCommand(Const Arguments : TArray<String>; Const Shell : String = '') : TShellProfile;
  /// <summary>Uruchamia pojedyncze polecenie przez UAC w istniejącej konsoli z zachowaniem stdin, stdout i stderr.</summary>
  /// <param name="Arguments">Pełna lista argumentów sudo; nie jest rozwijana jako tekst polecenia.</param>
  /// <returns>Kod zakończenia programu; 1223 po odrzuceniu UAC.</returns>
  Function RunSudo(Const Arguments : TArray<String>) : Integer;

Implementation

  Uses
    Winapi.Windows, System.Classes, System.IOUtils, Guake.Elevation;

/// <summary>Odnajduje program Windows, mapując ścieżki /bin i /usr Git SDK.</summary>
/// <param name="Name">Nazwa z PATH albo ścieżka; nie zawiera argumentów.</param>
/// <returns>Pełna istniejąca ścieżka programu.</returns>
/// <exception cref="EFileNotFoundException">Program nie istnieje w katalogu ani w PATH.</exception>

  Function ResolveExecutable(Const Name : String) : String;
    Var
      Buffer   : Array[0..32767] Of Char;
      Size     : Cardinal;
      FilePart : PChar;
      Root     : String;
    Begin
      Result := Name;
      If Copy(Result, 1, 5) = '/bin/' Then
        Result := '/usr' + Result;
      If Copy(Result, 1, 5) = '/usr/' Then
        Begin
          Root := GetEnvironmentVariable('GIT_SDK_ROOT');
          If Root = '' Then
            Root := 'C:\git-sdk-64';
          Result := TPath.Combine(Root, StringReplace(Copy(Result, 2, MaxInt), '/', '\', [rfReplaceAll]));
        End;
      If FileExists(Result) Then
        Exit(ExpandFileName(Result));
      FilePart := Nil;
      Size     := SearchPath(Nil, PChar(Result), '.exe', Length(Buffer), Buffer, FilePart);
      If (Size = 0) Or (Size >= Cardinal(Length(Buffer))) Then
        Raise EFileNotFoundException.Create(Name);
      Result := Buffer;
    End;

  Function SudoCommand(Const Arguments : TArray<String>; Const Shell : String) : TShellProfile;
    Var
      Index       : Integer;
      i           : Integer;
      Interactive : Boolean;
      Name        : String;
    Begin
      Result      := Default(TShellProfile);
      Index       := 0;
      Interactive := (Length(Arguments) > 0) And (Arguments[0] = '-s');
      If Interactive Then
        Inc(Index);
      If (Index < Length(Arguments)) And (Arguments[Index] = '--') Then
        Inc(Index);
      If Interactive Then
        Begin
          Name := Shell;
          If Name = '' Then
            Name := GetEnvironmentVariable('SHELL');
          If Name = '' Then
            Name            := GetEnvironmentVariable('COMSPEC');
          Result.Executable := ResolveExecutable(Name);
          Name              := LowerCase(ExtractFileName(Result.Executable));
          If (Name = 'bash.exe') Or (Name = 'zsh.exe') Then
            Begin
              If Index = Length(Arguments) Then
                Result.Arguments := '-i'
              Else
                Result.Arguments := '-c ' + QuoteProcessArgument('exec "$@"') + ' sudo-shell';
            End
          Else If (Name = 'powershell.exe') Or (Name = 'pwsh.exe') Then
            Begin
              If Index <> Length(Arguments) Then
                Raise EArgumentException.Create('Use sudo powershell.exe -Command for a PowerShell command');
              Result.Arguments := '-NoLogo';
            End
          Else If Index < Length(Arguments) Then
            Result.Arguments := '/d /c';
        End
      Else
        Begin
          If Index >= Length(Arguments) Then
            Raise EArgumentException.Create('Usage: sudo [--] program [arguments...] | sudo -s');
          If (Arguments[Index] <> '') And (Arguments[Index][1] = '-') Then
            Raise EArgumentException.Create('Unsupported sudo option: ' + Arguments[Index]);
          Result.Executable := ResolveExecutable(Arguments[Index]);
          Inc(Index);
        End;
      For i := Index To High(Arguments) Do
        Begin
          If Result.Arguments <> '' Then
            Result.Arguments := Result.Arguments + ' ';
          Result.Arguments   := Result.Arguments + QuoteProcessArgument(Arguments[i]);
        End;
    End;

/// <summary>Chroni oczekujący wrapper przed sygnałem przeznaczonym dla podniesionego polecenia.</summary>
/// <param name="Event">Kod sygnału konsoli Windows.</param>
/// <returns>True pozostawia wrapper przy życiu; potomek obsługuje własny sygnał niezależnie.</returns>

  Function IgnoreControl(Event : DWORD) : BOOL; Stdcall;
    Begin
      Result := True;
    End;

  Function RunSudo(Const Arguments : TArray<String>) : Integer;
    Var
      Command : TShellProfile;
      Session : TElevatedConPtySession;
    Begin
      Command := SudoCommand(Arguments);
      Session := Nil;
      SetConsoleCtrlHandler(@IgnoreControl, True);
      Try
        Try
          Session := TElevatedConPtySession.Create(Command.Executable, Command.Arguments, GetCurrentDir, 80, 24, Nil, True);
        Except
          On E : EAbort Do
            Exit(ERROR_CANCELLED);
        End;
        While Session.Running Do
          Sleep(10);
        Result := Integer(Session.ExitCode);
      Finally
        Session.Free;
        SetConsoleCtrlHandler(@IgnoreControl, False);
      End;
    End;

End.
