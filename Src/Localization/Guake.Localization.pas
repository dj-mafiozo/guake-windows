{$StackFrames On}

/// <summary>Wczytuje tłumaczenia, konteksty i formy liczby mnogiej przez silnik i18n.</summary>
Unit Guake.Localization;

Interface

  Uses
    System.SysUtils, i18nCatalog, i18nPlurals;

  Type
    /// <summary>Właściciel katalogu przekładów i reguł liczby mnogiej.</summary>
    /// <remarks>Nieudane wczytanie nie zastępuje poprzedniego poprawnego języka.</remarks>
    /// <threadsafety static="false" instance="false"/>
    /// <remarks>Współdzielenie obiektu między wątkami wymaga synchronizacji zapewnionej przez wywołującego.</remarks>
    TGuakeLocalization = Class
      Private
        /// <summary>Katalog przekładów należący do obiektu lokalizacji.</summary>
        fCatalog     : TTranslationCatalog;
        /// <summary>Reguły wyboru liczby mnogiej katalogu tłumaczeń.</summary>
        fPluralForms : TPluralForms;
        /// <summary>Kod języka aktualnie wczytanego katalogu.</summary>
        fLanguage    : String;
        /// <summary>Wyszukuje przekład z kontekstem i regułą liczby mnogiej.</summary>
        /// <param name="Text">Źródłowy komunikat identyfikujący wpis w katalogu gettext.</param>
        /// <param name="Context">Kontekst gettext rozróżniający komunikaty; pusty ciąg wybiera wpis bez kontekstu.</param>
        /// <param name="Plural">True szuka wpisu liczby mnogiej; False zwykłego wpisu komunikatu.</param>
        /// <returns>Obiekt należący do katalogu albo nil bez wpisu.</returns>
        Function Translation(Const Text, Context : String; Plural : Boolean) : TTextTranslation;
      Public
        /// <summary>Tworzy pusty katalog tłumaczeń i silnik wyboru form liczby mnogiej.</summary>
        Constructor Create;
        /// <summary>Zwalnia katalog tłumaczeń oraz silnik reguł liczby mnogiej.</summary>
        Destructor  Destroy; Override;
        /// <summary>Wczytuje katalog tłumaczeń i zastępuje stan dopiero po udanym odczycie.</summary>
        /// <param name="FileName">Ścieżka pliku katalogu JSON wygenerowanego podczas importu oryginalnych PO Guake.</param>
        /// <exception cref="EConvertError">Katalog tłumaczeń ma niepoprawną strukturę.</exception>
        Procedure   Load (Const FileName : String);
        /// <summary>Wyszukuje tłumaczenie komunikatu w bieżącym katalogu gettext.</summary>
        /// <param name="Original">Źródłowy tekst komunikatu używany przy braku tłumaczenia.</param>
        /// <param name="Context">Kontekst gettext rozróżniający komunikaty; pusty ciąg wybiera wpis bez kontekstu.</param>
        /// <returns>Przetłumaczony komunikat albo tekst źródłowy przy braku tłumaczenia.</returns>
        Function    Text (Const Original : String; Const Context : String = '')                          : String;
        /// <summary>Wybiera właściwą formę liczby mnogiej przez silnik i18n.</summary>
        /// <param name="Singular">Źródłowa forma pojedyncza komunikatu.</param>
        /// <param name="Plural">Źródłowa forma mnoga używana przy braku przekładu.</param>
        /// <param name="Count">Liczebność używana do wyboru formy przez regułę liczby mnogiej bieżącego języka.</param>
        /// <param name="Context">Kontekst gettext rozróżniający komunikaty; pusty ciąg wybiera wpis bez kontekstu.</param>
        /// <returns>Przekład albo źródłowa forma zastępcza.</returns>
        Function    NText(Const Singular, Plural : String; Count : Integer; Const Context : String = '') : String;
        /// <summary>Kod języka aktualnie wczytanego katalogu.</summary>
        /// <value>Kod języka bieżącego katalogu; en przed wczytaniem przekładu.</value>
        Property Language : String Read fLanguage;
    End;

Implementation

  Uses
    System.Classes, System.IOUtils, System.JSON, i18nUtils, i18nHashList, i18nZStrList;

  Constructor TGuakeLocalization.Create;
    Begin
      Inherited;
      fCatalog     := TTranslationCatalog.Create;
      fPluralForms := TPluralForms.Create('nplurals=2; plural=(n != 1);');
      fLanguage    := 'en';
    End;

  Destructor TGuakeLocalization.Destroy;
    Begin
      fPluralForms.Free;
      fCatalog.Free;
      Inherited;
    End;

  Procedure TGuakeLocalization.Load(Const FileName : String);
    Var
      Root       : TJSONObject;
      Parsed     : TJSONValue;
      Entries    : TJSONArray;
      Variants   : TJSONArray;
      Item       : TJSONValue;
      Entry      : TJSONObject;
      Catalog    : TTranslationCatalog;
      Forms      : TPluralForms;
      Domain     : TTextDomain;
      Definition : TTextDefinition;
      Value      : String;
      Original   : String;
      Plural     : String;
      Context    : String;
      Locale     : String;
      ID         : String;
      Index      : Integer;
    Begin
      Parsed := TJSONObject.ParseJSONValue(TFile.ReadAllText(FileName, TEncoding.UTF8));
      Try
        If Not(Parsed Is TJSONObject) Then
          Raise EConvertError.Create('Invalid translation catalog');
        Root    := TJSONObject(Parsed);
        Locale  := Root.GetValue<String>('language');
        Entries := Root.GetValue<TJSONArray>('entries');
        Catalog := TTranslationCatalog.Create;
        Try
          Forms := TPluralForms.Create(Root.GetValue<String>('pluralRule'));
          Try
            Domain := Catalog.TextDomains.Add('guake');
            For Item In Entries Do
              Begin
                Entry    := Item As TJSONObject;
                Original := Entry.GetValue<String>('singular');
                Plural   := Entry.GetValue<String>('plural');
                Context  := Entry.GetValue<String>('context');
                Variants := Entry.GetValue<TJSONArray>('translations');
                If Variants.Count = 0 Then
                  Continue;
                ID := GetStringIdentifier(Context + #4 + Original);
                If Plural <> '' Then
                  ID       := '#' + ID;
                Definition := Domain.Literals.Add(ID);
                If Plural <> '' Then
                  Definition.Value := Original + #0 + Plural
                Else
                  Definition.Value := Original;
                Value              := '';
                For Index          := 0 To Variants.Count - 1 Do
                  Begin
                    If Index > 0 Then
                      Value := Value + #0;
                    Value   := Value + Variants.Items[Index].Value;
                  End;
                Definition.Translations.Add(Locale).Value := Value;
              End;
            fCatalog.Free;
            fCatalog := Catalog;
            Catalog  := Nil;
            fPluralForms.Free;
            fPluralForms := Forms;
            Forms        := Nil;
            fLanguage    := Locale;
          Finally
            Forms.Free;
          End;
        Finally
          Catalog.Free;
        End;
      Finally
        Parsed.Free;
      End;
    End;

  Function TGuakeLocalization.Translation(Const Text, Context : String; Plural : Boolean) : TTextTranslation;
    Var
      Domain : TTextDomain;
      ID     : String;
    Begin
      Result := Nil;
      Domain := fCatalog.TextDomains.Find('guake');
      If Domain = Nil Then
        Exit;
      ID := GetStringIdentifier(Context + #4 + Text);
      If Plural Then
        ID   := '#' + ID;
      Result := Domain.Literals.TranslationOf(ID, fLanguage);
    End;

  Function TGuakeLocalization.Text(Const Original, Context : String) : String;
    Var
      Item : TTextTranslation;
    Begin
      Result := Original;
      Item   := Translation(Original, Context, False);
      If (Item <> Nil) And (Item.Value <> '') Then
        Result := Item.Value;
    End;

  Function TGuakeLocalization.NText(Const Singular, Plural : String; Count : Integer; Const Context : String) : String;
    Var
      Item  : TTextTranslation;
      Index : Integer;
    Begin
      If Count = 1 Then
        Result := Singular
      Else
        Result := Plural;
      Item     := Translation(Singular, Context, True);
      If Item = Nil Then
        Exit;
      Index := fPluralForms.IndexOf(Count);
      If (Index >= 0) And (Index < Item.PluralCount) And (Item.Plurals[Index] <> '') Then
        Result := Item.Plurals[Index];
    End;

End.
