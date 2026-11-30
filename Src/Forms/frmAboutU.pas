{$StackFrames On}
/// <summary>Prezentuje wersję portu, autorów, oryginalną grafikę i licencję.</summary>
Unit frmAboutU;

Interface

  Uses
    System.SysUtils, System.Classes, Winapi.Windows, Vcl.Forms, Vcl.Controls,
    Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.Dialogs, Vcl.Menus, Vcl.Graphics, Vcl.Imaging.pngimage,
    Guake.Localization, VersionU, Winapi.ShellAPI;

  Type
    /// <summary>Formularz informacji o wersji, autorach i GPL z wysuwanym panelem szczegółów.</summary>
    /// <threadsafety static="false" instance="false"/>
    /// <permission cref="System.Classes.MainThreadID">Obiekt jest używany przez główny wątek VCL; nie udostępnia własnej synchronizacji zmian stanu.</permission>
    TfrmAbout = Class(TForm)
      /// <summary>Logo Guake wyświetlane w oknie informacji.</summary>
        imgLogo        : TImage;
        /// <summary>Nazwa programu i numer wersji odczytany z zasobów EXE.</summary>
        lblProduct     : TLabel;
        /// <summary>Etykieta dla opcji: żądanie wypisania wersji przez CLI.</summary>
        lblVersion     : TLabel;
        /// <summary>Etykieta dla opcji: rozwinięty opis ustawienia lub polecenia.</summary>
        lblDescription : TLabel;
        /// <summary>Odnośnik do strony projektu Guake.</summary>
        btnWebsite     : TLabel;
        /// <summary>Lista autorów i współtwórców wysuwana w panelu szczegółów.</summary>
        memoCredits    : TMemo;
        /// <summary>Tekst licencji wysuwany w panelu szczegółów.</summary>
        memoLicense    : TMemo;
        /// <summary>Informacja o prawach autorskich oryginału i portu Windows.</summary>
        lblCopyright   : TLabel;
        /// <summary>Przycisk rozwijający i zwijający listę autorów.</summary>
        btnCredits     : TButton;
        /// <summary>Przycisk rozwijający i zwijający tekst licencji.</summary>
        btnLicense     : TButton;
        /// <summary>Przycisk zamknięcia bieżącego dialogu.</summary>
        btnClose       : TButton;
        /// <summary>Panel animowanej prezentacji autorów lub licencji.</summary>
        pnlDetails     : TPanel;
        /// <summary>Zegar zmieniający wysokość wysuwanego panelu szczegółów.</summary>
        animationTimer : TTimer;
        /// <summary>Aktualizuje animację na podstawie czasu od poprzedniego kroku.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure AnimationTick(Sender : TObject);
        /// <summary>Wysuwa panel autorów i współtwórców programu.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure CreditsClick (Sender : TObject);
        /// <summary>Wysuwa panel tekstu licencji.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure LicenseClick (Sender : TObject);
        /// <summary>Otwiera stronę projektu w domyślnej przeglądarce.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure WebsiteClick (Sender : TObject);
      Private
        /// <summary>Wybrany panel informacji: autorzy, licencja lub stan zwinięty.</summary>
        fDetailMode     : Integer;
        /// <summary>Znacznik rozpoczęcia animacji w milisekundach.</summary>
        fAnimationStart : UInt64;
        /// <summary>Początkowa wysokość panelu szczegółów w pikselach.</summary>
        fAnimationFrom  : Integer;
        /// <summary>Docelowa wysokość panelu szczegółów w pikselach.</summary>
        fAnimationTo    : Integer;
        /// <summary>Dolna krawędź rozwijanego panelu szczegółów w pikselach.</summary>
        fDetailsBottom  : Integer;
        /// <summary>Wybiera autorów lub licencję i rozpoczyna zmianę wysokości panelu.</summary>
        /// <param name="Mode">0 zwija szczegóły, 1 pokazuje autorów, a 2 tekst licencji.</param>
        Procedure SelectDetails(Mode : Integer);
      Public
        /// <summary>Odczytuje wersję z zasobów EXE i aktualizuje informacje o programie.</summary>
        Procedure LoadVersion;
        /// <summary>Stosuje tłumaczenia podpisów i komunikatów okna.</summary>
        /// <param name="Localizer">Pożyczony katalog tłumaczeń; nil pozostawia teksty źródłowe.</param>
        Procedure Localize(Localizer : TGuakeLocalization);
    End;

Implementation
{$R *.dfm}

/// <summary>Wybiera autorów lub licencję i rozpoczyna zmianę wysokości panelu.</summary>
/// <param name="Mode">0 zwija szczegóły, 1 pokazuje autorów, a 2 tekst licencji.</param>

  Procedure TfrmAbout.SelectDetails(Mode : Integer);
    Begin
      animationTimer.Enabled := False;
      fDetailsBottom         := btnClose.Top - MulDiv(16, PixelsPerInch, 96);
      If (Mode <> 0) And (Mode <> fDetailMode) Then
        pnlDetails.SetBounds(pnlDetails.Left, fDetailsBottom, pnlDetails.Width, 0);
      fDetailMode := Mode;
      If Mode <> 0 Then
        Begin
          memoCredits.Visible := Mode = 1;
          memoLicense.Visible := Mode = 2;
        End;
      If Mode <> 0 Then
        Begin
          lblVersion.Visible     := False;
          lblDescription.Visible := False;
          btnWebsite.Visible     := False;
          lblCopyright.Visible   := False;
        End;
      fAnimationFrom := pnlDetails.Height;
      If Mode = 0 Then
        fAnimationTo := 0
      Else
        fAnimationTo     := MulDiv(208, PixelsPerInch, 96);
      pnlDetails.Visible := True;
      pnlDetails.BringToFront;
      fAnimationStart        := GetTickCount64;
      animationTimer.Enabled := True;
    End;

/// <summary>Aktualizuje animację na podstawie czasu od poprzedniego kroku.</summary>
/// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>

  Procedure TfrmAbout.AnimationTick(Sender : TObject);
    Var
      Progress : Double;
      Height   : Integer;
    Begin
      Progress := (GetTickCount64 - fAnimationStart) / 180;
      If Progress > 1 Then
        Progress := 1;
      Height     := fAnimationFrom + Round((fAnimationTo - fAnimationFrom) * Progress);
      pnlDetails.SetBounds(pnlDetails.Left, fDetailsBottom - Height, pnlDetails.Width, Height);
      If Progress >= 1 Then
        Begin
          animationTimer.Enabled := False;
          If fDetailMode = 0 Then
            Begin
              pnlDetails.Visible     := False;
              memoCredits.Visible    := False;
              memoLicense.Visible    := False;
              lblVersion.Visible     := True;
              lblDescription.Visible := True;
              btnWebsite.Visible     := True;
              lblCopyright.Visible   := True;
            End;
        End;
    End;

  Procedure TfrmAbout.CreditsClick(Sender : TObject);
    Begin
      If fDetailMode = 1 Then
        SelectDetails(0)
      Else
        SelectDetails(1);
    End;

  Procedure TfrmAbout.LicenseClick(Sender : TObject);
    Begin
      If fDetailMode = 2 Then
        SelectDetails(0)
      Else
        SelectDetails(2);
    End;

  Procedure TfrmAbout.LoadVersion;
    Begin
      lblVersion.Caption := ExeVersionInfo.FileVersion;
    End;

  Procedure TfrmAbout.WebsiteClick(Sender : TObject);
    Begin
      ShellExecute(Handle, 'open', 'https://guake.github.io', Nil, Nil, SW_SHOWNORMAL);
    End;

  Procedure TfrmAbout.Localize(Localizer : TGuakeLocalization);
    Begin
      LoadVersion;
      If Localizer <> Nil Then
        Begin
          Caption                := Localizer.Text('About Guake');
          lblProduct.Caption     := 'Guake';
          lblDescription.Caption := Localizer.Text('Guake is an easy to access' + #10 + 'terminal based on FPS games terminal');
          btnClose.Caption       := Localizer.Text('Close');
          btnCredits.Caption     := Localizer.Text('Credits');
          btnLicense.Caption     := Localizer.Text('License');
        End;
    End;

End.
