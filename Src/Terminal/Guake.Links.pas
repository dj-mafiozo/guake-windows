{$StackFrames On}
/// <summary>Rozpoznaje obsługiwane adresy terminala i buduje zakodowane zapytania WWW.</summary>
Unit Guake.Links;

Interface

/// <summary>Normalizuje obsługiwany odnośnik przed otwarciem.</summary>
/// <param name="Value">Adres OSC 8 lub tekstowy URL do normalizacji i sprawdzenia schematu.</param>
/// <returns>Adres albo pusty ciąg dla niedozwolonego schematu.</returns>

  Function NormalizeTerminalLink(Const Value : String) : String;
  /// <summary>Szuka adresu obejmującego wskazany indeks tekstu.</summary>
  /// <param name="Line">Tekst logicznego wiersza terminala zawierającego szukany odnośnik.</param>
  /// <param name="CharacterIndex">Indeks UTF-16 znaku w logicznym wierszu; parametr wynikowy wskazuje klikniętą komórkę.</param>
  /// <returns>Rozpoznany URL albo pusty ciąg.</returns>
  Function TerminalLinkAt(Const Line : String; CharacterIndex : Integer) : String;
  /// <summary>Buduje adres wyszukiwarki z zakodowanym zaznaczeniem.</summary>
  /// <param name="Text">Tekst Unicode przetwarzany przez operację; pusty ciąg nie zawiera znaków do przetworzenia.</param>
  /// <param name="Engine">Indeks skonfigurowanej wyszukiwarki internetowej.</param>
  /// <param name="CustomEngine">Szablon adresu własnej wyszukiwarki.</param>
  /// <returns>Adres zapytania według silnika lub szablonu użytkownika.</returns>
  Function WebSearchAddress(Const Text : String; Engine : Integer; Const CustomEngine : String) : String;

Implementation

  Uses
    System.SysUtils, System.RegularExpressions, System.NetEncoding;

  Function NormalizeTerminalLink(Const Value : String) : String;
    Var
      s : String;
    Begin
      s := Trim(Value);
      If Pos('www.', LowerCase(s)) = 1 Then
        s := 'https://' + s;
      If (Pos('https://', LowerCase(s)) = 1) Or (Pos('http://', LowerCase(s)) = 1) Or
      (Pos('ftp://', LowerCase(s)) = 1) Or (Pos('ftps://', LowerCase(s)) = 1) Or
      (Pos('mailto:', LowerCase(s)) = 1) Then
        Result := s
      Else
        Result := '';
      If (Pos(#0, Result) > 0) Or (Pos(#13, Result) > 0) Or (Pos(#10, Result) > 0) Then
        Result := '';
    End;

  Function TerminalLinkAt(Const Line : String; CharacterIndex : Integer) : String;
    Var
      Match : TMatch;
      Value : String;
    Begin
      Result := '';
      For Match In TRegEx.Matches(Line, '(?i)(?:https?://|ftps?://|mailto:|www\.)[^\s<>"'']+') Do
        Begin
          Value := Match.Value;
          While (Value <> '') And CharInSet(Value[Length(Value)], ['.', ',', ';', '!', '?', ')', ']', '}']) Do
            Delete(Value, Length(Value), 1);
          If (CharacterIndex >= Match.Index - 1) And (CharacterIndex < Match.Index - 1 + Length(Value)) Then
            Exit(NormalizeTerminalLink(Value));
        End;
    End;

  Function WebSearchAddress(Const Text : String; Engine : Integer; Const CustomEngine : String) : String;
    Var
      Query : String;
      Base  : String;
    Begin
      Result := '';
      If Trim(Text) = '' Then
        Exit;
      Query := TNetEncoding.URL.Encode(Text);
      Case Engine Of
        1 : Base := 'https://duckduckgo.com/?q=';
        2 : Base := 'https://www.bing.com/search?q=';
        3 : Base := 'https://www.yandex.com/search?text=';
        4 : Base := 'https://neeva.com/search?q=';
        5 : Base := CustomEngine;
      Else Base := 'https://www.google.com/search?q=';
      End;
      If Pos('%s', Base) > 0 Then
        Base := StringReplace(Base, '%s', Query, [rfReplaceAll])
      Else
        Base := Base + Query;
      Result := NormalizeTerminalLink(Base);
    End;

End.
