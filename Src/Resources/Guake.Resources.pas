{$StackFrames On}
/// <summary>Wczytuje oryginalną grafikę Guake z niestandardowych zasobów RC.</summary>
Unit Guake.Resources;

Interface

  Uses
    System.Classes, Vcl.Graphics, Vcl.ExtCtrls;

/// <summary>Wczytuje PNG z nazwanego zasobu RCDATA bez plików tymczasowych.</summary>
/// <param name="Image">Pożyczony obiekt obrazu; jego zawartość jest odczytywana lub zastępowana przez operację.</param>
/// <param name="ResourceName">Nazwa zasobu obrazu w pliku RC aplikacji.</param>

  Procedure LoadGuakeImage(Image : TImage; Const ResourceName : String);
  /// <summary>Przypisuje oryginalną grafikę zasobnika do ikony Windows.</summary>
  /// <param name="Icon">Pożyczona ikona docelowa, której obraz zostanie zastąpiony.</param>
  Procedure LoadGuakeTrayIcon(Icon : TIcon);

Implementation

  Uses
    Vcl.Imaging.pngimage, Winapi.Windows;
{$R Guake.Images.res}

/// <summary>Wczytuje PNG z nazwanego zasobu RCDATA bez plików tymczasowych.</summary>
/// <param name="Image">Pożyczony obiekt obrazu; jego zawartość jest odczytywana lub zastępowana przez operację.</param>
/// <param name="ResourceName">Nazwa zasobu obrazu w pliku RC aplikacji.</param>

  Procedure LoadGuakeImage(Image : TImage; Const ResourceName : String);
    Var
      Stream : TResourceStream;
      Png    : TPngImage;
    Begin
      Stream := TResourceStream.Create(HInstance, ResourceName, RT_RCDATA);
      Try
        Png := TPngImage.Create;
        Try
          Png.LoadFromStream(Stream);
          Image.Picture.Assign(Png);
        Finally
          Png.Free;
        End;
      Finally
        Stream.Free;
      End;
    End;

/// <summary>Przypisuje oryginalną grafikę zasobnika do ikony Windows.</summary>
/// <param name="Icon">Pożyczona ikona docelowa, której obraz zostanie zastąpiony.</param>

  Procedure LoadGuakeTrayIcon(Icon : TIcon);
    Begin
      Icon.LoadFromResourceName(HInstance, 'GUAKE_TRAY');
    End;

End.
