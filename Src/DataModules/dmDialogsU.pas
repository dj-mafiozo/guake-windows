{$StackFrames On}
/// <summary>Przechowuje dialogi DFM i eksportuje zawartość terminala do UTF-8.</summary>
Unit dmDialogsU;

Interface

  Uses
    System.SysUtils, System.Classes, Vcl.Dialogs;

  Type
    /// <summary>Moduł danych dialogów plikowych zdefiniowanych w DFM.</summary>
    /// <threadsafety static="false" instance="false"/>
    /// <permission cref="System.Classes.MainThreadID">Obiekt jest używany przez główny wątek VCL; nie udostępnia własnej synchronizacji zmian stanu.</permission>
    TdmDialogs = Class(TDataModule)
      /// <summary>Dialog zapisu tekstowej zawartości terminala.</summary>
        dlgSaveTerminal : TSaveDialog;
      Public
        /// <summary>Wyświetla dialog zapisu i eksportuje zaakceptowaną zawartość w UTF-8.</summary>
        /// <param name="Content">Tekst Unicode przeznaczony do zapisu lub prezentacji.</param>
        /// <param name="OwnerHandle">Uchwyt właściciela modalnego dialogu plikowego.</param>
        /// <returns>True po zapisaniu pliku; False po anulowaniu.</returns>
        Function  SaveTerminal(Const Content : String; OwnerHandle : THandle) : Boolean;
        /// <summary>Zapisuje przekazany tekst do pliku w UTF-8.</summary>
        /// <param name="FileName">Ścieżka pliku używanego przez operację.</param>
        /// <param name="Content">Tekst Unicode przeznaczony do zapisu lub prezentacji.</param>
        Procedure SaveText    (Const FileName, Content : String);
    End;

Implementation

  Uses
    System.IOUtils;
{$R *.dfm}

  Procedure TdmDialogs.SaveText(Const FileName, Content : String);
    Begin
      TFile.WriteAllText(FileName, Trim(Content), TEncoding.UTF8);
    End;

  Function TdmDialogs.SaveTerminal(Const Content : String; OwnerHandle : THandle) : Boolean;
    Begin
      Result := False;
      If Trim(Content) = '' Then
        Exit;
      If dlgSaveTerminal.Execute(OwnerHandle) Then
        Begin
          SaveText(dlgSaveTerminal.FileName, Content);
          Result := True;
        End;
    End;

End.
