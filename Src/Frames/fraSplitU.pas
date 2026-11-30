{$StackFrames On}
/// <summary>Udostępnia ramkę DFM dynamicznego podziału dwóch paneli terminala.</summary>
Unit fraSplitU;

Interface

  Uses
    System.Classes, Vcl.Forms, Vcl.Controls, Vcl.ExtCtrls, Guake.Sessions;

  Type
    /// <summary>Ramka DFM dwóch paneli tworzona dla dynamicznego węzła podziału.</summary>
    /// <threadsafety static="false" instance="false"/>
    /// <permission cref="System.Classes.MainThreadID">Obiekt jest używany przez główny wątek VCL; nie udostępnia własnej synchronizacji zmian stanu.</permission>
    TfraSplit = Class(TFrame)
      /// <summary>Panel pierwszej gałęzi podziału terminala.</summary>
        firstHost  : TPanel;
        /// <summary>Panel drugiej gałęzi podziału terminala.</summary>
        secondHost : TPanel;
        /// <summary>Uchwyt zmiany proporcji dwóch gałęzi podziału.</summary>
        splitter   : TSplitter;
        /// <summary>Przenosi położenie uchwytu do proporcji w drzewie sesji.</summary>
        /// <param name="Sender">Obiekt wywołujący zdarzenie; obsługa korzystająca z kontrolki wymaga jej rzeczywistej instancji.</param>
        Procedure SplitterMoved(Sender : TObject);
      Private
        /// <summary>Pożyczony węzeł podziału konfigurowany przez ramkę.</summary>
        fNode : TTerminalNode;
      Public
        /// <summary>Pożyczony węzeł podziału konfigurowany przez ramkę.</summary>
        /// <value>Pożyczony węzeł kontrolera opisujący podział; nie jest zwalniany przez ramkę.</value>
        Property Node : TTerminalNode Read fNode Write fNode;
        /// <summary>Ustawia orientację i proporcję dynamicznego podziału.</summary>
        /// <param name="Vertical">True wybiera podział pionowy; False poziomy.</param>
        /// <param name="Ratio">Udział pierwszego panelu w rozmiarze podziału, wyrażony procentowo.</param>
        Procedure Configure(Vertical : Boolean; Ratio : Integer);
    End;

Implementation

  Uses
    System.Math, Winapi.Windows;
{$R *.dfm}

  Procedure TfraSplit.SplitterMoved(Sender : TObject);
    Begin
      If fNode = Nil Then
        Exit;
      If fNode.Kind = tnVertical Then
        fNode.Ratio := EnsureRange(MulDiv(firstHost.Width, 100, Max(1, ClientWidth)), 10, 90)
      Else
        fNode.Ratio := EnsureRange(MulDiv(firstHost.Height, 100, Max(1, ClientHeight)), 10, 90);
    End;

  Procedure TfraSplit.Configure(Vertical : Boolean; Ratio : Integer);
    Begin
      If Vertical Then
        Begin
          firstHost.Align := alLeft;
          firstHost.Width := Width * Ratio Div 100;
          splitter.Align  := alLeft;
        End
      Else
        Begin
          firstHost.Align  := alTop;
          firstHost.Height := Height * Ratio Div 100;
          splitter.Align   := alTop;
        End;
    End;

End.
