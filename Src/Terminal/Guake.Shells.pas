{$StackFrames On}

/// <summary>Rozpoznaje natywne programy powłok i cytuje argumenty uruchomienia Windows.</summary>
Unit Guake.Shells;

Interface

  Uses
    System.SysUtils;

  Type
    /// <summary>Rodzaj powłoki: CMD, PowerShell, Bash albo Zsh z Git SDK.</summary>
    TGuakeShell = (gsCmd, gsPowerShell, gsBash, gsZsh);

/// <summary>Opis programu powłoki, argumentów i katalogu Git SDK.</summary>

    TShellProfile = Record
      /// <summary>Rodzaj powłoki opisanej profilem.</summary>
      Kind       : TGuakeShell;
      /// <summary>Pełna ścieżka programu powłoki.</summary>
      Executable : String;
      /// <summary>Katalog główny instalacji Git SDK.</summary>
      GitSdkRoot : String;
      /// <summary>Argumenty uruchomienia powłoki bez nazwy pliku wykonywalnego.</summary>
      Arguments  : String;
      /// <summary>Buduje wiersz Windows z cytowanym plikiem powłoki.</summary>
      /// <returns>Pełny wiersz uruchomienia profilu.</returns>
      Function CommandLine : String;
      /// <summary>Sprawdza plik programu i wymagane pliki Git SDK.</summary>
      /// <returns>True dla dostępnego profilu.</returns>
      Function Available : Boolean;
      /// <summary>Wybiera program, argumenty i SDK dla rodzaju powłoki.</summary>
      /// <param name="Kind">Rodzaj powłoki spośród CMD, PowerShell, Bash i Zsh.</param>
      /// <param name="GitSdkRoot">Katalog główny Git SDK zawierający podkatalog usr/bin.</param>
      /// <returns>Profil, którego dostępność można sprawdzić przez Available.</returns>
      Class Function Resolve(Kind : TGuakeShell; Const GitSdkRoot : String = 'C:\git-sdk-64') : TShellProfile; Static;
    End;

/// <summary>Cytuje argument zgodnie z regułami CommandLineToArgvW.</summary>
/// <param name="Value">Pojedynczy argument Windows, także pusty; cytowanie zachowuje cudzysłowy i końcowe ukośniki.</param>
/// <returns>Argument z zachowanymi cudzysłowami i ukośnikami.</returns>

  Function QuoteProcessArgument(Const Value : String) : String;

Implementation

  Uses
    System.IOUtils;

  Function QuoteProcessArgument(Const Value : String) : String;
    Var
      c       : Char;
      Slashes : Integer;
    Begin
      Result  := '"';
      Slashes := 0;
      For c In Value Do
        If c = '\' Then
          Inc(Slashes)
        Else
          Begin
            If c = '"' Then
              Result := Result + StringOfChar('\', Slashes * 2 + 1) + c
            Else
              Result := Result + StringOfChar('\', Slashes) + c;
            Slashes  := 0;
          End;
      Result := Result + StringOfChar('\', Slashes * 2) + '"';
    End;

  Function TShellProfile.Available : Boolean;
    Begin
      Result := (Executable <> '') And TFile.Exists(Executable);
      If Result And (Kind = gsZsh) Then
        Result := TFile.Exists(TPath.Combine(GitSdkRoot, 'usr\bin\zsh.exe'));
    End;

  Function TShellProfile.CommandLine : String;
    Begin
      Result := QuoteProcessArgument(Executable);
      If Arguments <> '' Then
        Result := Result + ' ' + Arguments;
    End;

    Class Function TShellProfile.Resolve(Kind : TGuakeShell; Const GitSdkRoot : String) : TShellProfile;

  Var
    WindowsRoot : String;

Begin
  Result.Kind       := Kind;
  Result.GitSdkRoot := GitSdkRoot;
  WindowsRoot       := GetEnvironmentVariable('SystemRoot');
  Case Kind Of
    gsCmd :
      Begin
        Result.Executable := TPath.Combine(WindowsRoot, 'System32\cmd.exe');
        Result.Arguments  := '/D';
      End;
    gsPowerShell :
      Begin
        Result.Executable := TPath.Combine(WindowsRoot, 'System32\WindowsPowerShell\v1.0\powershell.exe');
        // Preserve the profile-defined prompt and append an OSC 7 filesystem location report.
        Result.Arguments := '-NoLogo -NoExit -Command ' + QuoteProcessArgument(
        '$global:GuakeOriginalPrompt=$function:prompt; function global:prompt { ' +
        '$text=& $global:GuakeOriginalPrompt; if($PWD.Provider.Name -eq ''FileSystem'') { ' +
        '$uri=([System.Uri]::new($PWD.ProviderPath)).AbsoluteUri; ' +
        '[Console]::Write([char]27+'']7;''+$uri+[char]27+''\'') }; $text }');
      End;
    gsBash :
      Begin
        Result.Executable := TPath.Combine(GitSdkRoot, 'usr\bin\bash.exe');
        Result.Arguments  := '--login -i';
      End;
    gsZsh :
      Begin
        Result.Executable := TPath.Combine(ExtractFilePath(ParamStr(0)), 'git-zsh.exe');
        Result.Arguments  := '--nomintty --git-sdk-root ' + QuoteProcessArgument(GitSdkRoot) + ' --login -i';
      End;
  End;
End;

End.
