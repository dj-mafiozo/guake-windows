{$StackFrames On}
/// <summary>Wyszukuje tekst lub wyrażenie regularne w terminalu z kierunkiem i zawijaniem.</summary>
Unit frmSearchU;

Interface

  Uses
    System.SysUtils, System.Classes, Winapi.Windows, Vcl.Forms, Vcl.Controls,
    Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.Dialogs, Vcl.Menus, Vcl.Graphics,
    Guake.Localization, System.RegularExpressions, System.RegularExpressionsCore;

  Type
    /// <summary>Wyszukiwanie tekstowe i regularne w zawartości terminala.</summary>
    /// <threadsafety static="false" instance="false"/>
    /// <permission cref="System.Classes.MainThreadID">Obiekt jest używany przez główny wątek VCL; nie udostępnia własnej synchronizacji zmian stanu.</permission>
    TfrmSearch = Class(TForm)
      /// <summary>Pole tekstu lub wyrażenia regularnego do wyszukania.</summary>
        edtSearch    : TEdit;
        /// <summary>Lista wyboru trybu wyszukiwania tekstowego, pełnych słów lub wyrażenia regularnego.</summary>
        cmbMode      : TComboBox;
        /// <summary>Przycisk wyszukania poprzedniego dopasowania.</summary>
        btnPrevious  : TButton;
        /// <summary>Przycisk wyszukania następnego dopasowania.</summary>
        btnNext      : TButton;
        /// <summary>Pole wyboru domyślnego kierunku wyszukiwania.</summary>
        chkForward   : TCheckBox;
        /// <summary>Pole wyboru rozróżniania wielkości liter podczas wyszukiwania.</summary>
        chkMatchCase : TCheckBox;
        /// <summary>Etykieta kierunku wyszukiwania.</summary>
        lblDirection : TLabel;
        /// <summary>Przycisk zamknięcia bieżącego dialogu.</summary>
        btnClose     : TButton;
        /// <summary>Ponawia dopasowanie po zmianie tekstu lub opcji wyszukiwania.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure SearchChanged   (Sender : TObject);
        /// <summary>Obsługuje nawigację między dopasowaniami i zamknięcie wyszukiwania.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        /// <param name="Key">Kod klawisza lub znak; zero oznacza przejęcie zdarzenia przez obsługę.</param>
        /// <param name="Shift">Zestaw aktywnych modyfikatorów i przycisków myszy dla tego zdarzenia.</param>
        Procedure SearchKeyDown   (Sender : TObject; Var Key : Word; Shift : TShiftState);
        /// <summary>Wyszukuje poprzednie dopasowanie.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure PreviousClick   (Sender : TObject);
        /// <summary>Wyszukuje następne dopasowanie.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure NextClick       (Sender : TObject);
        /// <summary>Zmienia kierunek i ponawia wyszukiwanie.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure DirectionChanged(Sender : TObject);
        /// <summary>Zamyka bieżące okno dialogowe.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure CloseClick      (Sender : TObject);
      Private
        /// <summary>Tekst terminala podłączony do wyszukiwania.</summary>
        fContent     : String;
        /// <summary>Pozycja bieżącego wyszukiwania w tekście UTF-16.</summary>
        fPosition    : Integer;
        /// <summary>Początkowy indeks dopasowania UTF-16; -1 oznacza brak.</summary>
        fMatchStart  : Integer;
        /// <summary>Długość bieżącego dopasowania w jednostkach UTF-16.</summary>
        fMatchLength : Integer;
        /// <summary>Pożyczony odbiorca zmiany dopasowania wyszukiwania.</summary>
        fOnMatch     : TNotifyEvent;
        /// <summary>Pożyczona usługa tłumaczeń interfejsu.</summary>
        fLocalizer   : TGuakeLocalization;
        /// <summary>Szuka dopasowania z uwzględnieniem kierunku, wyrażenia regularnego i zawijania.</summary>
        /// <param name="Forward">True wybiera następne dopasowanie; False poprzednie.</param>
        Procedure Find(Forward : Boolean);
      Public
        /// <summary>Podłącza tekst bufora do wyszukiwania i zeruje dopasowanie.</summary>
        /// <param name="Value">Kopia tekstu bufora stanowiąca nowy obszar wyszukiwania.</param>
        Procedure SetContent(Const Value : String);
        /// <summary>Stosuje tłumaczenia podpisów i komunikatów okna.</summary>
        /// <param name="Localizer">Pożyczony katalog tłumaczeń; nil pozostawia teksty źródłowe.</param>
        Procedure Localize  (Localizer : TGuakeLocalization);
        /// <summary>Początkowy indeks dopasowania UTF-16; -1 oznacza brak.</summary>
        /// <value>Indeks UTF-16 dopasowania liczony od zera; brak dopasowania jest sygnalizowany zerową długością.</value>
        Property MatchStart  : Integer Read fMatchStart;
        /// <summary>Długość bieżącego dopasowania w jednostkach UTF-16.</summary>
        /// <value>Długość dopasowania w jednostkach UTF-16.</value>
        Property MatchLength : Integer Read fMatchLength;
        /// <summary>Pożyczony odbiorca zmiany dopasowania wyszukiwania.</summary>
        /// <value>Opcjonalne powiadomienie o zmianie bieżącego dopasowania.</value>
        Property OnMatch     : TNotifyEvent Read fOnMatch Write fOnMatch;
    End;

Implementation
{$R *.dfm}

  Procedure TfrmSearch.SetContent(Const Value : String);
    Begin
      fContent     := Value;
      fPosition    := Length(Value) + 1;
      fMatchStart  := 0;
      fMatchLength := 0;
    End;

  Procedure TfrmSearch.Find(Forward : Boolean);
    Var
      Pattern : String;
      Matches : TMatchCollection;
      m       : TMatch;
      Options : TRegExOptions;
      Index   : Integer;
      Chosen  : Integer;
    Begin
      fMatchStart  := 0;
      fMatchLength := 0;
      If edtSearch.Text = '' Then
        Exit;
      Pattern := edtSearch.Text;
      If cmbMode.ItemIndex = 0 Then
        Pattern := TRegEx.Escape(Pattern);
      Options   := [roMultiLine];
      If Not chkMatchCase.Checked Then
        Include(Options, roIgnoreCase);
      Try
        Matches := TRegEx.Matches(fContent, Pattern, Options);
        If Matches.Count > 0 Then
          Begin
            If Forward Then
              Begin
                Chosen    := 0;
                For Index := 0 To Matches.Count - 1 Do
                  If Matches.Item[Index].Index > fPosition Then
                    Begin
                      Chosen := Index;
                      Break;
                    End;
              End
            Else
              Begin
                Chosen    := Matches.Count - 1;
                For Index := Matches.Count - 1 Downto 0 Do
                  If Matches.Item[Index].Index < fPosition Then
                    Begin
                      Chosen := Index;
                      Break;
                    End;
              End;
            m            := Matches.Item[Chosen];
            fPosition    := m.Index;
            fMatchStart  := m.Index;
            fMatchLength := m.Length;
          End;
        If fMatchStart = 0 Then
          lblDirection.Caption := 'Nie znaleziono'
        Else
          DirectionChanged(Nil);
        If Assigned(fOnMatch) Then
          fOnMatch(Self);
      Except
        On E : ERegularExpressionError Do
          Begin
            lblDirection.Caption := E.Message;
          End;
      End;
    End;

  Procedure TfrmSearch.SearchChanged(Sender : TObject);
    Begin
      If chkForward.Checked Then
        fPosition := 0
      Else
        fPosition := Length(fContent) + 1;
      Find(chkForward.Checked);
    End;

  Procedure TfrmSearch.SearchKeyDown(Sender : TObject; Var Key : Word; Shift : TShiftState);
    Begin
      If Key = VK_ESCAPE Then
        Begin
          CloseClick(Self);
          Key := 0;
        End
      Else If Key = VK_RETURN Then
        Begin
          Find(chkForward.Checked Xor (ssShift In Shift));
          Key := 0;
        End;
    End;

  Procedure TfrmSearch.PreviousClick(Sender : TObject);
    Begin
      Find(False);
    End;

  Procedure TfrmSearch.NextClick(Sender : TObject);
    Begin
      Find(True);
    End;

  Procedure TfrmSearch.DirectionChanged(Sender : TObject);
    Begin
      If chkForward.Checked Then
        lblDirection.Caption := 'Current search direction: Forward'
      Else
        lblDirection.Caption := 'Current search direction: Backward';
      If fLocalizer <> Nil Then
        lblDirection.Caption := fLocalizer.Text(lblDirection.Caption);
    End;

  Procedure TfrmSearch.CloseClick(Sender : TObject);
    Begin
      Hide;
      If (Owner Is TForm) And TForm(Owner).Visible Then
        SetForegroundWindow(TForm(Owner).Handle);
    End;

  Procedure TfrmSearch.Localize(Localizer : TGuakeLocalization);
    Begin
      fLocalizer := Localizer;
      If Localizer <> Nil Then
        Begin
          btnClose.Caption     := Localizer.Text('Close');
          chkForward.Caption   := Localizer.Text('Search forward');
          chkMatchCase.Caption := Localizer.Text('Match case');
        End;
      DirectionChanged(Nil);
    End;

End.
