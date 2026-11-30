{$StackFrames On}
/// <summary>Animuje tło GIF z czasami klatek, regułami usuwania i liczbą powtórzeń.</summary>
Unit Guake.AnimatedBackground;

Interface

  Uses
    Vcl.Graphics, Vcl.Imaging.GIFImg;

  Type
    /// <summary>Renderer sekwencji klatek GIF na bitmapę tła.</summary>
    /// <remarks>Obraz źródłowy jest pożyczony i musi istnieć do zniszczenia renderera; bitmapa wynikowa należy do obiektu.</remarks>
    /// <threadsafety static="false" instance="false"/>
    /// <permission cref="System.Classes.MainThreadID">Obiekt jest używany przez główny wątek VCL; nie udostępnia własnej synchronizacji zmian stanu.</permission>
    TAnimatedBackground = Class
      Private
        /// <summary>Własny renderer klatek źródłowego GIF.</summary>
        fRenderer : TGIFRenderer;
        /// <summary>Własna bitmapa aktualnej klatki animacji.</summary>
        fBitmap   : TBitmap;
        /// <summary>Skumulowany czas bieżącej klatki GIF w milisekundach.</summary>
        fElapsed  : UInt64;
        /// <summary>Stan zakończenia skończonej animacji GIF.</summary>
        fStopped  : Boolean;
        /// <summary>Odczytuje czas wyświetlania bieżącej klatki GIF.</summary>
        /// <returns>Opóźnienie klatki w milisekundach.</returns>
        Function FrameDelay : Cardinal;
      Public
        /// <summary>Tworzy renderer GIF sterowany czasem przekazywanym przez widok.</summary>
        /// <param name="Image">Pożyczony obraz GIF; musi istnieć do zniszczenia renderera.</param>
        /// <param name="Background">Kolor wypełnienia obszarów niepokrytych klatką GIF.</param>
        /// <exception cref="EArgumentException">Obraz jest nil albo nie zawiera klatek GIF.</exception>
        Constructor Create (Image : TGIFImage; Background : TColor);
        /// <summary>Zwalnia renderer GIF i własną bitmapę klatki, pozostawiając obraz źródłowy.</summary>
        Destructor  Destroy; Override;
        /// <summary>Przesuwa GIF o podany czas, respektując usuwanie klatek i liczbę powtórzeń.</summary>
        /// <param name="ElapsedMilliseconds">Czas od poprzedniego kroku, w milisekundach.</param>
        /// <returns>True po zmianie obrazu.</returns>
        Function    Advance(ElapsedMilliseconds : Cardinal) : Boolean;
        /// <summary>Bieżąca bitmapa klatki GIF należąca do renderera.</summary>
        /// <value>Pożyczony obiekt; nie zwalniać ani nie przechowywać po zniszczeniu renderera.</value>
        Property Bitmap : TBitmap Read fBitmap;
    End;

Implementation

  Uses
    System.SysUtils, System.Types, System.Math;

  Type
    /// <summary>Renderer GIF bez własnego zegara; czas animacji dostarcza widok terminala.</summary>
    TClockedGIFRenderer = Class(TGIFRenderer)
      Public
        Procedure StartAnimation; Override;
        Procedure IncludeFirstPlayback;
    End;

  Procedure TClockedGIFRenderer.StartAnimation;
    Begin
      // Animate remains enabled so GIFImg allocates the buffers for disposal=previous/background.
      // Animating stays false, preventing TGIFRenderer.Draw from creating its internal TTimer.
    End;

  Procedure TClockedGIFRenderer.IncludeFirstPlayback;
    Var
      i         : Integer;
      j         : Integer;
      Extension : TGIFExtension;
    Begin
      // Netscape stores repetitions AFTER the first playback; GIFImg treats LoopMax as total plays.
      // https://bugs.webkit.org/show_bug.cgi?id=39857
      For i   := 0 To Image.Images.Count - 1 Do
        For j := 0 To Image.Images[i].Extensions.Count - 1 Do
          Begin
            Extension := Image.Images[i].Extensions[j];
            If Extension Is TGIFAppExtNSLoop Then
              Begin
                If TGIFAppExtNSLoop(Extension).Loops > 0 Then
                  SetLoopMax(Integer(TGIFAppExtNSLoop(Extension).Loops) + 1);
                Exit;
              End;
          End;
    End;

  Constructor TAnimatedBackground.Create(Image : TGIFImage; Background : TColor);
    Begin
      Inherited Create;
      If (Image = Nil) Or (Image.Images.Count = 0) Then
        Raise EArgumentException.Create('Empty GIF background');
      fBitmap             := TBitmap.Create;
      fBitmap.PixelFormat := pf32bit;
      fBitmap.SetSize(Image.Width, Image.Height);
      fBitmap.Canvas.Brush.Color := Background;
      fBitmap.Canvas.FillRect(Rect(0, 0, fBitmap.Width, fBitmap.Height));
      fRenderer             := TClockedGIFRenderer.Create(Image);
      fRenderer.Animate     := True;
      fRenderer.Transparent := True;
      fRenderer.Draw(fBitmap.Canvas, Rect(0, 0, fBitmap.Width, fBitmap.Height));
      TClockedGIFRenderer(fRenderer).IncludeFirstPlayback;
    End;

  Destructor TAnimatedBackground.Destroy;
    Begin
      fRenderer.Free;
      fBitmap.Free;
      Inherited;
    End;

  Function TAnimatedBackground.FrameDelay : Cardinal;
    Begin
      Result := 100;
      If (fRenderer.Frame <> Nil) And (fRenderer.Frame.GraphicControlExtension <> Nil) Then
        Result := Max(20, Integer(fRenderer.Frame.GraphicControlExtension.Delay) * 10);
    End;

  Function TAnimatedBackground.Advance(ElapsedMilliseconds : Cardinal) : Boolean;
    Var
      Delay    : Cardinal;
      Previous : Integer;
      Steps    : Integer;
    Begin
      Result := False;
      If fStopped Or (fRenderer.Image.Images.Count < 2) Then
        Exit;
      Inc(fElapsed, Min(ElapsedMilliseconds, Cardinal(60000)));
      Steps := 0;
      While Not fStopped Do
        Begin
          Delay := FrameDelay;
          If fElapsed < Delay Then
            Break;
          Dec(fElapsed, Delay);
          Previous := fRenderer.FrameIndex;
          fRenderer.NextFrame;
          If (fRenderer.FrameIndex = Previous) And (fRenderer.LoopMax > 0) And
          (fRenderer.LoopCount >= fRenderer.LoopMax) Then
            Begin
              fStopped := True;
              Break;
            End;
          fRenderer.Draw(fBitmap.Canvas, Rect(0, 0, fBitmap.Width, fBitmap.Height));
          Result := Result Or (fRenderer.FrameIndex <> Previous);
          Inc(Steps);
          If Steps >= 32 Then
            Begin
              fElapsed := 0;
              Break;
            End;
        End;
    End;

End.
