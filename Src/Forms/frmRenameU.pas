{$StackFrames On}
/// <summary>Udostępnia modalną zmianę nazwy karty bez zmiany danych po anulowaniu.</summary>
Unit frmRenameU;

Interface

  Uses
    System.SysUtils, System.Classes, Winapi.Windows, Vcl.Forms, Vcl.Controls,
    Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.Dialogs, Vcl.Menus, Vcl.Graphics,
    Guake.Localization;

  Type
    /// <summary>Modalny edytor nazwy karty z zatwierdzeniem albo anulowaniem.</summary>
    /// <threadsafety static="false" instance="false"/>
    /// <permission cref="System.Classes.MainThreadID">Obiekt jest używany przez główny wątek VCL; nie udostępnia własnej synchronizacji zmian stanu.</permission>
    TfrmRename = Class(TForm)
      /// <summary>Pole edycji własnego tytułu karty.</summary>
        edtName   : TEdit;
        /// <summary>Przycisk anulowania zmiany tytułu karty.</summary>
        btnCancel : TButton;
        /// <summary>Przycisk zatwierdzenia zmiany tytułu karty.</summary>
        btnOK     : TButton;
      Public
        /// <summary>Otwiera modalny dialog zmiany tytułu karty i aktualizuje nazwę po zatwierdzeniu.</summary>
        /// <param name="Owner">Właściciel komponentu; nil oznacza ręczne zarządzanie jego czasem życia.</param>
        /// <param name="Name">Nazwa elementu lub klucza; parametr var jest zmieniany dopiero po zaakceptowaniu dialogu.</param>
        /// <param name="Localizer">Pożyczony katalog tłumaczeń; nil pozostawia teksty źródłowe.</param>
        /// <returns>True po zatwierdzeniu; False po anulowaniu, bez zmiany nazwy.</returns>
        /// <permission cref="System.Classes.MainThreadID">Wywoływać w głównym wątku VCL.</permission>
        Class Function Execute(Owner : TComponent; Var Name : String; Localizer : TGuakeLocalization = Nil) : Boolean; Static;
    End;

Implementation
{$R *.dfm}

    Class Function TfrmRename.Execute(Owner : TComponent; Var Name : String; Localizer : TGuakeLocalization) : Boolean;

  Var
    Dialog : TfrmRename;

Begin
  Dialog := TfrmRename.Create(Owner);
  Try
    Dialog.edtName.Text := Name;
    Dialog.edtName.SelectAll;
    If Localizer <> Nil Then
      Begin
        Dialog.Caption           := Localizer.Text('Rename tab');
        Dialog.btnCancel.Caption := Localizer.Text('Cancel');
      End;
    Result := Dialog.ShowModal = mrOk;
    If Result Then
      Name := Dialog.edtName.Text;
  Finally
    Dialog.Free;
  End;
End;

End.
