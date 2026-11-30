{$StackFrames On}

/// <summary>Zapisuje wyjątki i ich pierwotne stosy z informacją o procesie oraz wersji.</summary>
Unit Guake.Logging;

Interface

  Uses
    System.SysUtils, System.SyncObjs;

  Type
    /// <summary>Logger pierwotnych wyjątków i przechwyconych stosów.</summary>
    /// <remarks>Własna sekcja krytyczna serializuje zapis; błędy loggera nie zastępują oryginalnego wyjątku.</remarks>
    /// <threadsafety static="false" instance="true"/>
    TGuakeLog = Class
      Private
        /// <summary>Ścieżka pliku zarządzanego przez obiekt.</summary>
        fFileName : String;
        /// <summary>Własna sekcja krytyczna chroniąca kolejki lub zapis logu.</summary>
        fLock     : TCriticalSection;
      Public
        /// <summary>Przygotowuje ścieżkę dziennika i blokadę serializującą zapis wyjątków.</summary>
        /// <param name="FileName">Ścieżka pliku używanego przez operację.</param>
        Constructor Create         (Const FileName : String);
        /// <summary>Zwalnia blokadę dziennika po zakończeniu korzystania z loggera.</summary>
        Destructor  Destroy; Override;
        /// <summary>Zapisuje pierwotny wyjątek i jego przechwycony stos bez zastępowania go błędem loggera.</summary>
        /// <param name="e">Oryginalny wyjątek ze stosem przechwyconym w miejscu powstania.</param>
        /// <param name="Context">Kontekst identyfikujący komunikat lub miejsce powstania wyjątku.</param>
        /// <returns>True po zapisaniu wpisu; False po błędzie zapisu.</returns>
        /// <remarks>Kolejka lub zapis są chronione blokadą; niszczenie obiektu wymaga zakończenia wywołań z innych wątków.</remarks>
        Function    TryLogException(e : Exception; Const Context : String) : Boolean;
    End;

Implementation

  Uses
    Winapi.Windows, System.IOUtils, VersionU;

  Constructor TGuakeLog.Create(Const FileName : String);
    Begin
      Inherited Create;
      fFileName := ExpandFileName(FileName);
      fLock     := TCriticalSection.Create;
    End;

  Destructor TGuakeLog.Destroy;
    Begin
      fLock.Free;
      Inherited;
    End;

  Function TGuakeLog.TryLogException(e : Exception; Const Context : String) : Boolean;
    Var
      RecordText : String;
      Stack      : String;
      Version    : String;
      Info       : TWin32FileAttributeData;
    Begin
      Result := False;
      If e = Nil Then
        Exit;
      Try
        Stack := e.StackTrace;
        If Stack = '' Then
          Stack    := '(stack unavailable)';
        Version    := ExeVersionInfo.FileVersion;
        RecordText := FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz', Now) +
        Format(' [pid=%d thread=%d version=%s] %s: %s: %s',
        [GetCurrentProcessId, GetCurrentThreadId, Version, Context, e.ClassName, e.Message]) +
        sLineBreak + Stack + sLineBreak + sLineBreak;
        fLock.Acquire;
        Try
          If Not ForceDirectories(ExtractFileDir(fFileName)) Then
            Raise EInOutError.Create('Cannot create log directory');
          If GetFileAttributesEx(PChar(fFileName), GetFileExInfoStandard, @Info) And ((Info.nFileSizeHigh > 0) Or (Info.nFileSizeLow >= 4 * 1024 * 1024)) Then
            Begin
              If TFile.Exists(fFileName + '.old') Then
                TFile.Delete(fFileName + '.old');
              TFile.Move(fFileName, fFileName + '.old');
            End;
          TFile.AppendAllText(fFileName, RecordText, TEncoding.UTF8);
          Result := True;
        Finally
          fLock.Release;
        End;
      Except
        OutputDebugString(PChar('Guake: unable to log exception: ' + e.ClassName + ': ' + e.Message));
      End;
    End;

End.
